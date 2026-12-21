// SPDX-License-Identifier: GPL-3.0-only
#include "Link.h"
#include <unistd.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <errno.h>
#include <sys/un.h>
#include <sys/socket.h>
#include <fcntl.h>
#include <poll.h>

static bool setupFD(int fd) {
    int on=1;
    return fd>=0 && !fcntl(fd,F_SETFD,FD_CLOEXEC) && !fcntl(fd,F_SETFL,O_NONBLOCK) &&
        !setsockopt(fd,SOL_SOCKET,SO_NOSIGPIPE,&on,sizeof(on));
}
void finishLink(Link *l) {
    if(l->client>=0) close(l->client);
    if(l->listenFD>=0) close(l->listenFD);
    if(l->path[0]) unlink(l->path);
    if(l->directory[0]) rmdir(l->directory);
    *l=(Link){.listenFD=-1,.client=-1};
}
bool startLink(Link *l) {
    *l=(Link){.listenFD=-1,.client=-1};
    strlcpy(l->directory,"/private/tmp/Boreal.XXXXXXXXXX",sizeof(l->directory));
    if(!mkdtemp(l->directory)) { l->directory[0]=0; return false; }
    snprintf(l->path,sizeof(l->path),"%s/control",l->directory);
    struct sockaddr_un addr={.sun_family=AF_UNIX,.sun_len=sizeof(addr)};
    strlcpy(addr.sun_path,l->path,sizeof(addr.sun_path));
    l->listenFD=socket(AF_UNIX,SOCK_STREAM,0);
    if(!setupFD(l->listenFD) || bind(l->listenFD,(struct sockaddr *)&addr,sizeof(addr))!=0 ||
       listen(l->listenFD,1)!=0) {
        finishLink(l);
        return false;
    }
    return true;
}
const char *linkPath(const Link *l) { return l->path; }
int checkLink(Link *l) {
    int fd=accept(l->listenFD,NULL,NULL);
    if(fd<0) return errno==EAGAIN||errno==EINTR ? 0 : -1;
    uid_t uid=0; gid_t gid;
    if(!setupFD(fd)||getpeereid(fd,&uid,&gid)!=0 ||
#ifdef MOCK
        uid!=getuid()
#else
        uid!=0
#endif
        ) { close(fd); return -1; }
    l->client=fd;
    close(l->listenFD);
    l->listenFD=-1;
    unlink(l->path); l->path[0]=0;
    rmdir(l->directory); l->directory[0]=0;
    return 1;
}
bool command(Link *l,int code) {
    uint8_t c=(uint8_t)code;
    return send(l->client,&c,1,0)==1;
}
int response(Link *l) {
    uint8_t b;
    int n=(int)recv(l->client,&b,1,0);
    if(n==1) return b;
    if(n<0 && (errno==EAGAIN||errno==EINTR)) return 0;
    return -1;
}
