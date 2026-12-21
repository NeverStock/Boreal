// SPDX-License-Identifier: GPL-3.0-only
// Link in place of SMC.c. No IOConnect calls or hardware writes.
#include "SMC.h"
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>
#include <assert.h>
#include <signal.h>
bool compatible(void) {return true;} // Simulated profile on every test host.
static int manual[2];
static float speed[2];
static int scenario(const char *name) { return getenv("SIM") && !strcmp(getenv("SIM"),name); }
// A desktop or VM has no laptop lid. Model it explicitly in the test device.
bool clamshellClosed(void) { return scenario("closed"); }
bool smc_open(Device *d) { d->port=1; return true; }
void smc_close(Device *d) { d->port=0; }
bool describe(Device d,uint32_t k,KeyInfo *v) {
    assert(d.port);
    if(k==KEY("FNum") || (k&0xffff)==0x6d64) *v=(KeyInfo){1,KEY("ui8 "),0xd0};
    else *v=(KeyInfo){4,KEY("flt "),0xd4};
    return true;
}
bool fetch(Device d,uint32_t k,KeyInfo v,Request *r) {
    assert(d.port);
    if(k==KEY("FNum")) { r->payload[0]=2; return true; }
    int i=((k>>16)&255)-'0';
    assert(i==0||i==1);
    if(v.size==1) { r->payload[0]=scenario("busy") ? 1 : manual[i]; return true; }
    float f=0;
    switch(k&0xffff) {
        case 0x4d6e: f=2317;break;
        case 0x4d78: f=7826;break;
        case 0x4163: f=scenario("stall")?0:speed[i];break;
        case 0x5467: f=(!manual[i] && scenario("floor")) ? 4300 : speed[i];break;
        default: abort();
    }
    memcpy(r->payload,&f,4);
    return true;
}
bool query(Device d,Request r,Request *result) {
    assert(d.port && r.operation==6);
    *result=(Request){0};
    int i=((r.key>>16)&255)-'0';
    assert(i==0||i==1);
    if(r.key==KEY("F0md")||r.key==KEY("F1md")) {
        assert(r.info.size==1 && r.payload[0]<=1);
        dprintf(2,"%s%d\n",r.payload[0]?"manual":"auto",i);
        manual[i]=r.payload[0];
        if(!manual[i]) {speed[i]=0;}
        if(i && manual[i] && scenario("crash")) _exit(55);
        if(i && manual[i] && scenario("hang")) raise(SIGSTOP);
        return true;
    }
    assert(r.key==KEY("F0Tg")||r.key==KEY("F1Tg"));
    float target;
    memcpy(&target,r.payload,4);
    assert(r.info.size==4 && target>=2317 && target<=7826 && manual[i]);
    if(scenario("floor")) assert(target>=4300);
    if(scenario("updatefail") && i && speed[i]>0) return false;
    dprintf(2,"target%d=%.0f\n",i,target);
    if(i && scenario("partial")) return false;
    dprintf(2,"max%d\n",i);
    speed[i]=target;
    return true;
}
