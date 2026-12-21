// SPDX-License-Identifier: GPL-3.0-only
#include "Link.h"
#include <unistd.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <sys/socket.h>
#include <string.h>
#include <fcntl.h>
#include <poll.h>
#include <errno.h>

// Set once, before starting the sensor queue, after deployment checks.
static bool permitted;
void allowVerifiedService(void) { permitted=compatible(); }
bool serviceAvailable(void) {
    if(!permitted) return false;
    struct stat st;
    return !lstat(ENDPOINT,&st) && S_ISSOCK(st.st_mode) && st.st_uid==0 && st.st_gid==20 && (st.st_mode&07777)==0660 && st.st_nlink==1;
}
static void drop(Link *l) {
    if(l->fd>=0) close(l->fd);
    l->fd=-1;
}
static int exchange(Link *l, unsigned char code) {
    struct pollfd p={.fd=l->fd,.events=POLLIN};
    unsigned char reply;
    if(l->fd>=0 && send(l->fd,&code,1,0)==1 && poll(&p,1,3300)>0 &&
       recv(l->fd,&reply,1,0)==1) return reply;
    drop(l);
    return -1;
}
int openSession(Link *l) {
    if(!permitted || !compatible()) return -2;
    if(l->fd>=0) return 'A';
    if(!serviceAvailable()) return -2;
    struct sockaddr_un addr={.sun_len=sizeof(addr),.sun_family=AF_UNIX};
    strlcpy(addr.sun_path,ENDPOINT,sizeof(addr.sun_path));
    int sock=socket(AF_UNIX,SOCK_STREAM,0),on=1;
    if(sock<0) return -1;
    uid_t uid=1; gid_t group;
    if(fcntl(sock,F_SETFD,FD_CLOEXEC)<0 ||
       setsockopt(sock,SOL_SOCKET,SO_NOSIGPIPE,&on,sizeof(on)) ||
       connect(sock,(struct sockaddr*)&addr,sizeof(addr)) ||
       getpeereid(sock,&uid,&group) || uid!=0) { close(sock);return -1; }
    l->fd=sock;
    int status=exchange(l,'A');
    if(status!='A') drop(l);
    return status;
}
int boostSession(Link *l,int percent) {
    if(percent<30 || percent>100) return -1;
    int status=openSession(l);
    if(status!='A') return status;
    int response=exchange(l,(unsigned char)(128+percent));
    if(response!='M' && response!='P') drop(l);
    return response;
}
int releaseSession(Link *l) {
    if(l->fd<0) return 'Q';
    int status=exchange(l,'Q');
    drop(l);
    return status;
}
