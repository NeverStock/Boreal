// SPDX-License-Identifier: GPL-3.0-only
#include "Link.h"
#include <unistd.h>
#include <sys/wait.h>
#include <string.h>
#include <stdio.h>
#include <assert.h>
#include <spawn.h>
#include <stdlib.h>
#include <signal.h>
#include <fcntl.h>
extern char **environ;
static int ask(Link *l, int value) {
    assert(command(l,value));
    for (int i=0;i<1200;i++) {
        int responseByte=response(l);
        if(responseByte!=0) return responseByte;
        usleep(10000);
    }
    abort();
}
int main(int argc,char **argv) {
    assert(argc==3);
    const char *name=argv[2];
    setenv("SIM",name,1);
    Link link;
    assert(startLink(&link));
    char owner[30],process[30];
    snprintf(owner,sizeof(owner),"%u",getuid());
    snprintf(process,sizeof(process),"%d",getpid());
    char *args[]={argv[1],link.path,owner,process,NULL};
    pid_t pid;
    assert(!posix_spawn(&pid,argv[1],NULL,NULL,args,environ));
    for(int i=0;i<300 && link.client<0;i++) {
        assert(checkLink(&link)>=0);
        usleep(10000);
    }
    assert(link.client>=0);
    if(!strcmp(name,"busy")) {assert(ask(&link,'A')=='B');}
    else {
        assert(ask(&link,'A')=='A');
        if(!strcmp(name,"closed")) {
            assert(ask(&link,'M')=='A');
            assert(ask(&link,128+65)=='A');
            assert(ask(&link,'Q')=='Q');
        }
        else if(!strcmp(name,"partial")) {assert(ask(&link,'M')=='E');}
        else if(!strcmp(name,"crash")||!strcmp(name,"hang")) { assert(ask(&link,'M')==-1); }
        else if(!strcmp(name,"bad")) {assert(ask(&link,'X')=='E');}
        else if(!strcmp(name,"low")) {assert(ask(&link,128+29)=='E');}
        else if(!strcmp(name,"high")) {assert(ask(&link,128+101)=='E');}
        else if(!strcmp(name,"curve")||!strcmp(name,"floor")||!strcmp(name,"updatefail")) {
            assert(ask(&link,128+40)=='P');
            assert(ask(&link,128+40)=='M');
            if(!strcmp(name,"updatefail")) assert(ask(&link,128+65)=='E');
            else {
                assert(ask(&link,128+65)=='P');
                assert(ask(&link,128+100)=='P');
                assert(ask(&link,128+100)=='M');
                assert(ask(&link,128+35)=='P');
                assert(ask(&link,'Q')=='Q');
            }
        }
        else {
            assert(ask(&link,'M')=='P');
            if(!strcmp(name,"stall")) {
                int code=0;
                for(int i=0;i<12;i++) {
                    usleep(1000000);
                    code=ask(&link,'M');
                    if(code!='P')break;
                }
                assert(code=='E');
            } else {
                assert(ask(&link,'M')=='M');
                if(!strcmp(name,"regular")) {
                    assert(ask(&link,'A')=='A');
                    assert(ask(&link,'Q')=='Q');
                }
                if(!strcmp(name,"timeout")) {
                    sleep(6);
                    assert(response(&link)=='E');
                }
                if(!strcmp(name,"quit")) assert(ask(&link,'Q')=='Q');
            }
        }
    }
    finishLink(&link);
    int status;
    assert(waitpid(pid,&status,0)==pid);
    printf("PASS: %s\n",name);
}
