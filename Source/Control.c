// SPDX-License-Identifier: GPL-3.0-only
// Percent requests are bounded and each target is checked against the actual fan.
// A = auto, M = maximum, Q = end session. No arbitrary keys or raw RPM.
#include "Board.h"
#include <sys/un.h>
#include <sys/socket.h>
#include <sys/file.h>
#include <sys/wait.h>
#include <spawn.h>
#include <signal.h>
#include <errno.h>
#include <time.h>
#include <unistd.h>
#include <poll.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <math.h>

static volatile sig_atomic_t stop=0;
static void stopping(int sig) { (void)sig; stop=1; }
static double now(void) { return (double)clock_gettime_nsec_np(CLOCK_MONOTONIC)/1e9; }
static int receive(int fd,int ms) {
    struct pollfd p={.fd=fd,.events=POLLIN};
    unsigned char c;
    if(poll(&p,1,ms)<=0 || !(p.revents&POLLIN) || read(fd,&c,1)!=1) return -1;
    return c;
}
static bool tell(int fd,unsigned char c) { return write(fd,&c,1)==1; }
#ifdef MOCK
static int connectApp(const char *path,uid_t uid,pid_t pid) {
    struct sockaddr_un addr={.sun_family=AF_UNIX,.sun_len=sizeof(addr)};
    if(strlcpy(addr.sun_path,path,sizeof(addr.sun_path))>=sizeof(addr.sun_path)) return -1;
    int fd=socket(AF_UNIX,SOCK_STREAM,0);
    if(fd<0) return -1;
    uid_t peer; gid_t group;
    pid_t other=0; socklen_t len=sizeof(other);
    if(connect(fd,(struct sockaddr *)&addr,sizeof(addr)) ||
       getpeereid(fd,&peer,&group)!=0 || peer!=uid ||
       getsockopt(fd,SOL_LOCAL,LOCAL_PEERPID,&other,&len)!=0 || other!=pid) {
        close(fd); return -1;
    }
    return fd;
}
#else
#include <launch.h>
#include "ClientPin.h"
#include <sys/stat.h>
#define STORE "/Library/PrivilegedHelperTools/local.boreal.cooling"
#define WORKER STORE "/BorealControl"
// Only the administrator-approved installation pins a GUI. The plist inside
// the app cannot contain the CDHash of the bundle that seals that plist.
static bool pinnedClient(int fd);
extern bool validClient(int fd,uid_t owner,const char *digest);
static bool pinnedClient(int fd) {
    int config=open(STORE "/client",O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    if(config<0) return false;
    struct stat st;
    char buf[80]={0}, digest[41]={0};
    uid_t uid=0;
    bool ok=fstat(config,&st)==0 && protectedFile(&st,0600) &&
        st.st_size>0 && st.st_size<(off_t)sizeof(buf) &&
        read(config,buf,sizeof(buf))==st.st_size &&
        parsePin(buf,(size_t)st.st_size,&uid,digest);
    close(config);
    return ok && validClient(fd,uid,digest);
}
static bool safeStore(void) {
    struct stat st;
    return lstat(STORE,&st)==0 && S_ISDIR(st.st_mode) &&
           st.st_uid==0 && st.st_gid==0 && (st.st_mode&07777)==0755 &&
           lstat(WORKER,&st)==0 && protectedFile(&st,0755);
}
static bool activeUser(int fd) {
    uid_t uid=0;gid_t gid;
    struct stat console;
    return getpeereid(fd,&uid,&gid)==0 && uid>0 &&
           stat("/dev/console",&console)==0 && uid==console.st_uid;
}
static int acceptClient(void) {
    int *fds=NULL;
    size_t count=0;
    if(launch_activate_socket("Control",&fds,&count) || count!=1) return -1;
    int listenFD=fds[0];
    free(fds);
    if(fcntl(listenFD,F_SETFL,O_NONBLOCK)<0) return -1;
    // On macOS launchd also starts the job once to finish creating the socket.
    struct pollfd request={.fd=listenFD,.events=POLLIN};
    int ready=poll(&request,1,1500);
    if(ready==0) {close(listenFD);return -2;}
    int client=accept(listenFD,NULL,NULL);
    close(listenFD);
    if(client<0) return -1;
    if(!pinnedClient(client) || fcntl(client,F_SETFD,0)<0 || fcntl(client,F_SETFL,0)<0) {
        tell(client,'D');
        close(client);
        return -1;
    }
    return client;
}
#endif
// Mark a fan as ours BEFORE attempting a write, even if it later fails halfway.
static int worker(int guard,int app) {
    if(app<0) return 1;
    Device d={0};
    unsigned owned=0;
    int result='E';
    double last=now();
    double mismatch[2]={0}, slow[2]={0};
    float commanded[2]={0}, baseline[2]={0};
    if(!smc_open(&d)) { tell(app,'E'); return 1; }
    while(!stop) {
        int request=receive(app,5000);
        if(request=='Q') { result='Q'; break; }
        int percent = request=='M' ? 100 : request-128;
        if(stop || (request!='A' && (percent<30 || percent>100)) || now()-last>5.5) break;
#ifndef MOCK
        // End an existing session if the active console changes.
        if(!activeUser(app))break;
#endif
        last=now();
        if(!tell(guard,(unsigned char)owned)) break;
        if(request=='A' || clamshellClosed()) {
            if(owned && !giveBack(d,owned)) break;
            owned=0;
            if(!tell(guard,0)) break;
            Fan f[2];
            if(!getFans(d,f)) break;
            if(f[0].mode!=0 || f[1].mode!=0) {result='B';break;}
            if(!tell(app,'A')) break;
            continue;
        }
        Fan f[2];
        if(!getFans(d,f)) break;
        bool entering=owned==0;
        if(entering && (f[0].mode!=0 || f[1].mode!=0)) { result='B'; break; }
        bool ready=!entering;
        for(int i=0;i<2;i++) {
            if(entering) {
                // Keep the system's requested speed as a floor until hand-back.
                baseline[i]=fminf(f[i].max,fmaxf(f[i].target,f[i].min));
                mismatch[i]=slow[i]=0;
            } else {
                if(f[i].mode!=1) goto done;
                // Compare the readback to the PREVIOUS command, before updating it.
                // A moving curve must not reset a stalled fan's timeout.
                if(fabsf(f[i].target-commanded[i])>150) {
                    if(!mismatch[i]) mismatch[i]=last;
                    if(last-mismatch[i]>3) goto done;
                    ready=false;
                } else mismatch[i]=0;
                if(f[i].rpm<0.85f*commanded[i]) {
                    if(!slow[i]) slow[i]=last;
                    if(last-slow[i]>=9) goto done;
                    ready=false;
                } else slow[i]=0;
            }
            float target=fminf(f[i].max,fmaxf(baseline[i],roundf(f[i].max*percent/100.f)));
            if(!entering && target==commanded[i]) continue;
            if(entering) {
                unsigned mask=owned|(1u<<i);
                if(stop || !tell(guard,(unsigned char)mask)) goto done;
                owned=mask;
            }
            if(stop || !setFanTarget(d,i,&f[i],target,entering)) goto done;
            commanded[i]=target;
            ready=false;
        }
        if(!tell(app,ready?'M':'P')) break;
    }
done:
    if(owned && !giveBack(d,owned)) result='R';
    else tell(guard,0);
    tell(app,(unsigned char)result);
    smc_close(&d);
    close(app);
    return result=='Q'?0:2;
}
extern char **environ;
static int supervise(char *path,int app) {
    int s[2];
    if(socketpair(AF_UNIX,SOCK_STREAM,0,s)) return 2;
    if(fcntl(s[0],F_SETFD,FD_CLOEXEC)<0) return 2;
    char channel[20];
    snprintf(channel,sizeof(channel),"%d",s[1]);
    char connection[20];
    snprintf(connection,sizeof(connection),"%d",app);
    char *args[]={path,"--worker",channel,connection,NULL};
    pid_t pid;
    if(posix_spawn(&pid,path,NULL,NULL,args,environ)!=0) return 2;
    close(app);
    close(s[1]);
    unsigned mask=0;
    for(;;) {
        int mark=receive(s[0],8500);
        if(mark<0 || mark>3) break;
        mask=(unsigned)mark;
        if(stop)break;
    }
    // Do not let a frozen worker resume and race the recovery.
    int code=0;
    pid_t done;
    do {done=waitpid(pid,&code,WNOHANG);} while(done<0 && errno==EINTR);
    if(done==0 && !mask) {
        usleep(12000);
        do {done=waitpid(pid,&code,WNOHANG);} while(done<0 && errno==EINTR);
    }
    if(done==0) {
        kill(pid,SIGKILL);
        while(waitpid(pid,&code,0)<0 && errno==EINTR) {}
    }
    // A shutdown signal can interrupt poll with an ownership update still
    // queued. The worker is now gone. Apply the final marks before recovery.
    unsigned char mark;
    for(;;) {
        ssize_t size=recv(s[0],&mark,1,MSG_DONTWAIT);
        if(size<0 && errno==EINTR)continue;
        if(size!=1 || mark>3)break;
        mask=mark;
    }
    close(s[0]);
    if(mask) {
        for(int i=0;i<3;i++) {
            Device d={0};
            if(smc_open(&d)) {
                bool ok=giveBack(d,mask);
                smc_close(&d);
                if(ok) return 3;
            }
            usleep(200000);
        }
        return 4;
    }
    return WIFEXITED(code)?WEXITSTATUS(code):3;
}
int main(int argc,char **argv) {
#ifndef MOCK
    if(geteuid()!=0 || !safeStore()) return 10;
#endif
    if(!compatible()) return 11;
    signal(SIGPIPE,SIG_IGN);
    signal(SIGTERM,stopping);signal(SIGINT,stopping);signal(SIGHUP,stopping);
    if(argc==4 && !strcmp(argv[1],"--worker")) return worker(atoi(argv[2]),atoi(argv[3]));
#ifdef MOCK
    if(argc!=4) return 11;
    char *path=argv[0];
    int app=connectApp(argv[1],(uid_t)atoi(argv[2]),(pid_t)atoi(argv[3]));
#else
    if(argc!=1) return 12;
    // Never use argv[0] or a writable application path to spawn a root process.
    char *path=WORKER;
    int app=acceptClient();
    if(app==-2) return 0;
    if(app<0) return 14;
    int lock=open("/private/var/run/local.boreal.control.lock",O_CREAT|O_RDWR|O_NOFOLLOW|O_NONBLOCK,0600);
    struct stat lockInfo;
    if(lock<0 || fstat(lock,&lockInfo) || !S_ISREG(lockInfo.st_mode) ||
       lockInfo.st_uid!=0 || (lockInfo.st_mode&07777)!=0600 || lockInfo.st_nlink!=1 ||
       flock(lock,LOCK_EX|LOCK_NB)!=0) { tell(app,'B'); return 13; }
#endif
    if(app<0) return 14;
    return supervise(path,app);
}
