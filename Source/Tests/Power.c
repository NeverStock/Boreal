// SPDX-License-Identifier: GPL-3.0-only
// Only mock SMC reads. A failure on PHPC must not affect fan telemetry,
// temperature validity, or the next valid power sample.
#include "Board.h"
#include <math.h>
#include <assert.h>
#include <string.h>
#include <stdio.h>
static int scenario;
static float value;
static unsigned siteCount, cpuChecks, gpuChecks;
bool describe(Device d,uint32_t key,KeyInfo *v) {
    assert(d.port);
    if(key==KEY("PHPC") && scenario==1) return false;
    if(key==KEY("FNum") || (key&0xffff)==0x6d64) *v=(KeyInfo){1,KEY("ui8 "),0xd0};
    else *v=(KeyInfo){4,KEY("flt "),0xd4};
    if(key==KEY("PHPC")) {
        if(scenario==2) v->size=2;
        if(scenario==3) v->type=KEY("ui32");
        if(scenario==4) v->attr=0;
    }
    return true;
}
bool fetch(Device d,uint32_t key,KeyInfo info,Request *r) {
    assert(d.port);
    *r=(Request){0};
    if(key==KEY("FNum")) {r->payload[0]=2;return true;}
    if(scenario==8 && key==KEY("F0md")) {r->payload[0]=2;return true;}
    if(scenario==6 && key==KEY("F1md")) {r->payload[0]=1;return true;}
    if(scenario==7 && key==KEY("Tg3B")) return false;
    float field=0;
    if(key==KEY("PHPC")) {
        assert(info.size==4 && info.type==KEY("flt "));
        if(scenario==5) return false;
        field=value;
    } else if(key>>24=='T') {
        siteCount++;
        if(key==KEY("Tm00")) cpuChecks++;
        if(key==KEY("Tg08")) gpuChecks++;
        field=key>>16==0x5467 ? 42 : 55;
        if(scenario==9 && (key==KEY("Tm04") || key==KEY("Tg0C"))) field=56;
        if(scenario==10 && key==KEY("Tm04")) return false;
    }
    else if(key>>24=='F') {
        if((key&0xffff)==0x4d6e) field=2317;
        if((key&0xffff)==0x4d78) field=7826;
    } else assert(0 && "unexpected key");
    memcpy(r->payload,&field,4);
    return true;
}
static void check(float v, bool valid) {
    value=v;
    Snapshot s;
    assert(sample((Device){.port=1},&s));
    assert(s.cpu==55 && s.gpu==42 && s.right.max==7826 && s.left.mode==0);
    assert(valid ? s.socWatts==v : isnan(s.socWatts));
}
int main(void){
    check(3.125f,true);
    for(scenario=1;scenario<=5;scenario++) check(13,false);
    scenario=0;
    check(NAN,false);check(INFINITY,false);check(-1,false);check(600,false);
    check(0,true);check(12.75f,true);
    Device dev={.port=1};
    float w;
    check(5,true);
    siteCount=cpuChecks=gpuChecks=0;
    assert(coolProbe(dev,5,58,&w) && w==5);
    assert(siteCount==8 && cpuChecks==1 && gpuChecks==1);
    scenario=9;
    Snapshot other;
    assert(sample(dev,&other) && other.cpu==56 && other.gpu==56);
    siteCount=cpuChecks=gpuChecks=0;
    assert(coolProbe(dev,5,58,&w) && siteCount==10 && cpuChecks==1 && gpuChecks==1);
    scenario=10;
    assert(!coolProbe(dev,5,58,&w));
    scenario=0;
    check(5,true);
    puts("PASS: all unique probe locations once per poll, hottest changes and read failure");
    assert(!coolProbe(dev,5,55,&w));
    value=9;assert(!coolProbe(dev,5,58,&w));
    value=12;assert(!coolProbe(dev,9,58,&w));
    value=5;
    for(scenario=1;scenario<=7;scenario++) assert(!coolProbe(dev,5,58,&w));
    scenario=0;
    value=NAN;assert(!coolProbe(dev,5,58,&w));
    Fan fans[2];
    scenario=8;
    assert(!getFans(dev,fans));
    puts("PASS: unknown fan modes fail the control profile");
    puts("PASS: idle probe checks power rise, threshold, sensor errors and both fan modes");
    puts("PASS: PHPC units, schema, invalid samples, recovery, independent temperature and fan readings");
}
