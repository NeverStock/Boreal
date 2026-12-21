// SPDX-License-Identifier: GPL-3.0-only
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <assert.h>
#include <stdio.h>
#include <stdbool.h>
#include <string.h>
#include <stdlib.h>
extern bool validClient(int fd,uid_t owner,const char *digest);
int main(int argc,char **argv) {
    assert(argc==2);
    struct sockaddr_un addr={.sun_len=sizeof(addr),.sun_family=AF_UNIX};
    char dir[]="/private/tmp/Boreal.test.XXXXXXXX";
    assert(mkdtemp(dir));
    snprintf(addr.sun_path,sizeof(addr.sun_path),"%s/s",dir);
    int listener=socket(AF_UNIX,SOCK_STREAM,0);
    assert(bind(listener,(struct sockaddr*)&addr,sizeof(addr))==0&&listen(listener,1)==0);
    int client=socket(AF_UNIX,SOCK_STREAM,0);
    assert(connect(client,(struct sockaddr*)&addr,sizeof(addr))==0);
    int fd=accept(listener,NULL,NULL);
    unlink(addr.sun_path);rmdir(dir);
    assert(fd>=0);
    assert(!validClient(fd,getuid()+1,argv[1]));
    assert(!validClient(fd,getuid(),"0000000000000000000000000000000000000000"));
    assert(validClient(fd,getuid(),argv[1]));
    puts("PASS: socket audit token, code requirement, wrong digest and wrong user");
}
