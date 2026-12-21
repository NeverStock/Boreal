// SPDX-License-Identifier: GPL-3.0-only
// Portable telemetry fixtures. The only permitted index query is an SMC read.
#include "Survey.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static int n=2;
static bool indexed=true,partial=false,absent=false;
static unsigned scans;
static const char *list[]={"Te07","Tp09","Tm01","Tg04","TC0D","TG0D","TCGC","TB0T"};
static int id(uint32_t k){
    if(k>>24!='F')return -1;
    unsigned c=k>>16&255;
    return c>='0'&&c<='9'?(int)c-'0':c>='A'&&c<='F'?(int)c-'A'+10:-1;
}
bool smc_open(Device *d){d->port=1;return !absent;}
void smc_close(Device *d){d->port=0;}
bool query(Device d,Request r,Request *out){
    assert(d.port && r.operation==8 && r.index<8);
    scans++;
    out->key=KEY(list[r.index]);return true;
}
bool describe(Device d,uint32_t k,KeyInfo *v){
    assert(d.port);
    if(k==KEY("#KEY")){*v=(KeyInfo){4,KEY("ui32"),0};return indexed;}
    if(k==KEY("FNum")){*v=(KeyInfo){1,KEY("ui8 "),0};return n!=-1;}
    if(k==KEY("PHPC")){*v=(KeyInfo){4,KEY("flt "),0};return true;}
    if(id(k)>=0){
        *v=(KeyInfo){2,KEY("fpe2"),0};
        return n>0 ? id(k)<n : n==-1 && id(k)==0;
    }
    for(int i=0;i<8;i++)if(k==KEY(list[i])){
        *v=i<4?(KeyInfo){4,KEY("flt "),0}:(KeyInfo){2,KEY("sp78"),0};return true;
    }
    return false;
}
bool fetch(Device d,uint32_t k,KeyInfo t,Request *r){
    assert(d.port);
    *r=(Request){0};
    if(k==KEY("#KEY"))r->payload[3]=8;
    else if(k==KEY("FNum"))r->payload[0]=n;
    else if(id(k)>=0) {
        if(partial && k==KEY("F1Ac"))return false;
        int rpm=(k&65535)==0x4163 ? id(k)*1300 : (k&65535)==0x4d78 ? 6000+100*id(k) : 1050+10*id(k);
        int fixed=4*rpm;
        r->payload[0]=fixed>>8;r->payload[1]=fixed&255;
    }else if(t.size==2){
        r->payload[0]=k==KEY("TC0D") ? 73 : k==KEY("TG0D") ? 47 : 42;r->payload[1]=128;
    }else{
        float val=k==KEY("Tg04") ? 41.5f:k==KEY("Te07") ? 65.5f:k==KEY("Tm01") ? 900:
                  k==KEY("PHPC") ? 7.2f:54;
        if(partial && (k==KEY("Tg04")||k==KEY("PHPC")))val=NAN;
        memcpy(r->payload,&val,4);
    }
    return true;
}
int main(void){
    Tachometer f[16];
    Survey *s=surveyOpen(true);
    Measurements m=surveyRead(s,f,16);
    assert(m.cpu==65.5 && m.gpu==41.5 && fabs(m.watts-7.2)<0.01 && m.fans==2);
    assert(f[0].rpm==0 && f[1].rpm==1300 && f[0].minimum==1050 && f[1].maximum==6100);
    partial=true;
    m=surveyRead(s,f,16);
    assert(scans==8 && m.cpu==65.5 && isnan(m.gpu) && isnan(m.watts) && isnan(f[1].rpm) && f[0].rpm==0);
    surveyClose(s);partial=false;
    puts("PASS: sensor discovery, cached inventory, invalid values and independent sensor loss");
    s=surveyOpen(false);
    m=surveyRead(s,f,16);
    assert(m.cpu==73.5 && m.gpu==47.5 && isnan(m.watts) && f[1].rpm==1300);
    surveyClose(s);
    puts("PASS: Intel sp78, fpe2, independent fan ranges and no synthetic power");
    for(n=0;n<=16;n++) {
        s=surveyOpen(true);m=surveyRead(s,f,16);
        assert(m.fans==n);
        if(n>0)assert(f[n-1].index==n-1);
        surveyClose(s);
    }
    puts("PASS: 0, 1, 2 and multiple fans up to 16");
    indexed=false;n=-1;
    s=surveyOpen(true);m=surveyRead(s,f,16);
    assert(m.fans==1 && f[0].rpm==0 && m.cpu==54 && m.gpu==41.5);surveyClose(s);
    n=255;s=surveyOpen(true);assert(surveyRead(s,f,16).fans<=16);surveyClose(s);
    absent=true;
    s=surveyOpen(true);m=surveyRead(s,f,16);
    assert(!s && m.fans==-1 && isnan(m.cpu) && isnan(m.gpu) && isnan(m.watts));
    surveyClose(s);
    puts("PASS: direct keys without index, missing or excessive count and no SMC");
}
