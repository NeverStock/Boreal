// SPDX-License-Identifier: GPL-3.0-only
// No driver or real service is accessed by these checks.
#include "ClientPin.h"
#include "../Link.h"
#include <assert.h>
#include <stdio.h>
#include <IOKit/IOKitLib.h>
static int calls;
static kern_return_t mockMethod(mach_port_t port,uint32_t selector,const void *in,
    size_t n, void *out,size_t *outSize) {
    (void)in;(void)out;
    assert(port==1 && selector==2 && n==80 && *outSize==80);
    calls++;
    return KERN_SUCCESS;
}
#define IOConnectCallStructMethod mockMethod
#include "../SMC.c"
#undef IOConnectCallStructMethod

int main(void) {
    const char hash[]="0123456789abcdef0123456789abcdef01234567";
    char pin[80], digest[41];
    uid_t uid;
    int n=snprintf(pin,sizeof(pin),"501 %s\n",hash);
    assert(parsePin(pin,n,&uid,digest) && uid==501 && !strcmp(hash,digest));
    for(int i=0;i<n;i++) {
        char c=pin[i];
        pin[i]='\0';
        assert(!parsePin(pin,n,&uid,digest));
        pin[i]=c;
    }
    assert(!parsePin(pin,n+1,&uid,digest));
    assert(!parsePin(pin,n-1,&uid,digest));
    n=snprintf(pin,sizeof(pin),"0 %s\n",hash);
    assert(!parsePin(pin,n,&uid,digest));
    n=snprintf(pin,sizeof(pin),"4294967296 %s\n",hash);
    assert(!parsePin(pin,n,&uid,digest));
    struct stat file={.st_mode=S_IFREG|0600,.st_nlink=1};
    assert(protectedFile(&file,0600));
    file.st_mode|=0020;
    assert(!protectedFile(&file,0600));
    file.st_mode=S_IFREG|0600;file.st_nlink=2;
    assert(!protectedFile(&file,0600));
    file.st_nlink=1;file.st_uid=501;
    assert(!protectedFile(&file,0600));
    puts("PASS: canonical client record, UID bounds, links and permissions");
    Request in={.key=KEY("F0md"),.info={.size=1},.operation=6},out;
    Device d={1};
#ifdef CONTROLLER
    assert(query(d,in,&out) && calls==1);
    in.payload[0]=2;
    assert(!query(d,in,&out));
    in.payload[0]=0;
    in.key=KEY("XXXX");
    assert(!query(d,in,&out) && calls==1);
    puts("PASS: mock controller restricts fan writes");
#else
    assert(!serviceAvailable());
    Link link={.fd=-1};
    assert(openSession(&link)<0 && boostSession(&link,50)<0);
    for(int i=0;i<256;i++){
        in.operation=(uint8_t)i;
        if(i!=5 && i!=8 && i!=9)assert(!query(d,in,&out));
    }
    assert(calls==0);
    puts("PASS: unprovisioned universal app blocks service and all SMC writes");
#endif
    in=(Request){.operation=5,.info={.size=33}};
    assert(!query(d,in,&out));
    in=(Request){.operation=8,.index=16384};
    assert(!query(d,in,&out));
    in=(Request){.operation=5,.info={.size=4}};
    assert(query(d,in,&out));
    puts("PASS: bounded SMC reads in the mock transport");
}
