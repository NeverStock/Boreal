// SPDX-License-Identifier: GPL-3.0-only
#include <CoreFoundation/CoreFoundation.h>
#include "Board.h"
#include <sys/sysctl.h>
#include <string.h>
#include <math.h>
#include <unistd.h>
#include <IOKit/IOKitLib.h>

bool compatible(void) {
#if !defined(__arm64__)
    return false;
#endif
    char model[64]={0};
    size_t len=sizeof(model);
    return sysctlbyname("hw.model",model,&len,NULL,0)==0 && !strcmp(model,"Mac17,9");
}
bool clamshellClosed(void) {
    io_registry_entry_t node=IORegistryEntryFromPath(kIOMainPortDefault,"IOService:/IOResources/IOPMrootDomain");
    if(!node) node=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOPMrootDomain"));
    if(!node) return true;
    CFTypeRef value=IORegistryEntryCreateCFProperty(node,CFSTR("AppleClamshellState"),kCFAllocatorDefault,0);
    IOObjectRelease(node);
    bool closed=!value || !CFEqual(value,kCFBooleanFalse);
    if(value) CFRelease(value);
    return closed;
}

static uint32_t fanKey(int i,char x,char y) { return FOUR('F','0'+i,x,y); }
static bool byteValue(Device d,uint32_t k,int *v,bool rw) {
    KeyInfo t; Request r;
    if(!describe(d,k,&t) || t.type!=KEY("ui8 ") || t.size!=1 ||
       (rw && (t.attr&0xc0)!=0xc0) || !fetch(d,k,t,&r)) return false;
    *v=r.payload[0];
    return true;
}
static bool rpmValue(Device d,int i,char a,char b,float *v) {
    uint32_t k=fanKey(i,a,b);
    KeyInfo t; Request r;
    if(!describe(d,k,&t) || t.type!=KEY("flt ") || t.size!=4 ||
       (a=='T' && (t.attr&0xc0)!=0xc0) || !fetch(d,k,t,&r)) return false;
    memcpy(v,r.payload,4);
    return isfinite(*v) && *v>=0 && *v<12000;
}
bool getFans(Device d,Fan fan[2]) {
    int n=0;
    if(!byteValue(d,KEY("FNum"),&n,false) || n!=2) return false;
    for(int i=0;i<n;i++) {
        Fan *f=&fan[i];
        if(!byteValue(d,fanKey(i,'m','d'),&f->mode,true) ||
           !rpmValue(d,i,'A','c',&f->rpm) || !rpmValue(d,i,'M','n',&f->min) ||
           !rpmValue(d,i,'M','x',&f->max) || !rpmValue(d,i,'T','g',&f->target) ||
           f->mode>1 || f->min<1000 || f->min>=f->max || f->max<6500 || f->max>9000 ||
           f->rpm>f->max+800 || f->target>f->max+100) return false;
    }
    return true;
}

#ifndef CONTROLLER
// Owned by one serial Engine. Retain only the registry entry, never the lid
// state. The separate controller still looks up the lid independently.
void releaseLid(uint32_t *node) {
    if(*node) IOObjectRelease(*node);
    *node=0;
}
bool lidClosedCached(uint32_t *node) {
    if(!*node) {
        *node=IORegistryEntryFromPath(kIOMainPortDefault,"IOService:/IOResources/IOPMrootDomain");
        if(!*node) *node=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("IOPMrootDomain"));
        if(!*node) return true;
    }
    CFTypeRef value=IORegistryEntryCreateCFProperty(*node,CFSTR("AppleClamshellState"),kCFAllocatorDefault,0);
    bool closed=!value || !CFEqual(value,kCFBooleanFalse);
    if(value) CFRelease(value);
    if(closed) releaseLid(node);
    return closed;
}

// Mac17,9: include both Super and Performance sensor families. No single-core attribution.
static const char cpuKeys[][5]={
"Tm00","Tm04","Tm08","Tm0C","Tm0G","Tm0K","Tm0O","Tm0R",
"Tm0U","Tm0X","Tm0a","Tm0d","Tm0g","Tm0j","Tm0m","Tm0p",
"Tm0u","Tm0y","Tm1E","Tm1I","Tm1M","Tm1Q","Tm1U","Tm1Y",
"Tm1c","Tm1g","Tm1k","Tm1o","Tm1s","Tm1x","Tm21","Tm25",
"Tm29","Tm2D","Tm2H","Tm2L","Tm2P","Tm2T","Tm2j","Tm2n",
"Tp00","Tp04","Tp08","Tp0C","Tp0G","Tp0K","Tp0O","Tp0R",
"Tp0U","Tp0X","Tp0a","Tp0d","Tp0g","Tp0j","Tp0m","Tp0p",
"Tp0u","Tp0y","Tp1E","Tp1I","Tp1Q","Tp1U","Tp1g",
};
static const char gpuKeys[][5]={
"Tg08","Tg0C","Tg0O","Tg0R","Tg0U","Tg0X","Tg0a","Tg0d",
"Tg0g","Tg0j","Tg12","Tg16","Tg1I","Tg1M","Tg1Q","Tg1U",
"Tg1Y","Tg1c","Tg1k","Tg1o","Tg1x","Tg29","Tg2D","Tg2P",
"Tg2T","Tg2X","Tg2b","Tg2f","Tg2j","Tg2n","Tg2r","Tg3B",
"Tg3F","Tg3R","Tg3V","Tg3Z","Tg3d","Tg3h","Tg3l","Tg3t",
"Tg3x","Tg43",
};
static uint32_t hottest[2];
static bool peak(Device d,const char keys[][5],int count,float *v,int *valid,uint32_t *location) {
    float peak=0;
    *valid=0;
    for(int i=0;i<count;i++) {
        Request r;
        if(!fetch(d,KEY(keys[i]),(KeyInfo){.size=4},&r)) continue;
        float f;
        memcpy(&f,r.payload,4);
        if(!isfinite(f) || f<5 || f>130) continue;
        if(f>peak) {peak=f; *location=KEY(keys[i]);}
        ++*valid;
    }
    *v=peak;
    return *valid==count;
}
// Validate the complete fan schema on first use and periodically. Between
// validations sample only the four changing fields used in the UI. The
// privileged controller still verifies hardware limits before every write.
static bool liveFans(Device d,Fan f[2]) {
    static uint32_t port;
    static int remaining;
    static Fan cache[2];
    if(port!=d.port || remaining<=0) {
        if(!getFans(d,cache)) {remaining=0;return false;}
        port=d.port;
        remaining=30;
    } else {
        --remaining;
        for(int i=0;i<2;i++) {
            Request r;
            if(!fetch(d,fanKey(i,'A','c'),(KeyInfo){.size=4},&r)) {remaining=0;return false;}
            memcpy(&cache[i].rpm,r.payload,4);
            if(!isfinite(cache[i].rpm) || cache[i].rpm<0 || cache[i].rpm>cache[i].max+800 ||
               !fetch(d,fanKey(i,'m','d'),(KeyInfo){.size=1},&r)) {remaining=0;return false;}
            cache[i].mode=r.payload[0];
        }
    }
    memcpy(f,cache,sizeof(cache));
    return true;
}
// Optional, read-only SMC estimate of SoC heat output. Never substitute
// whole-machine power (PSTR) or a zero when this key is unavailable.
static float socHeat(Device d) {
    const uint32_t key=KEY("PHPC");
    KeyInfo info;
    Request r;
    if(!describe(d,key,&info) || info.type!=KEY("flt ") || info.size!=4 ||
       !(info.attr&0x80) || !fetch(d,key,info,&r)) return NAN;
    float watts;
    memcpy(&watts,r.payload,sizeof(watts));
    return isfinite(watts) && watts>=0 && watts<=500 ? watts : NAN;
}
// Only the serial sampling queue may call this, and only after a valid full
// scan with automatic control. A probe is never used to command the fans or
// as a substitute for a temperature in the history or menu.
bool coolProbe(Device d,float previousWatts,float ceiling,float *watts) {
    float w=socHeat(d);
    if(!isfinite(w) || w>=12 || w>=previousWatts+4) return false;
    for(int i=0;i<2;i++) {
        Request r;
        if(!fetch(d,fanKey(i,'m','d'),(KeyInfo){.size=1},&r) || r.payload[0]) return false;
    }
    // Include the hottest sensors from the last full scan in addition to
    // fixed locations in all three families. Any anomaly requires a full scan.
    uint32_t keys[]={hottest[0],hottest[1],KEY("Tm00"),KEY("Tm1E"),KEY("Tm2D"),
                     KEY("Tp00"),KEY("Tp1E"),KEY("Tg08"),KEY("Tg1Y"),KEY("Tg3B")};
    for(size_t j=0;j<sizeof(keys)/sizeof(*keys);j++) {
        // A hottest location can also be one of the eight fixed sites.
        // Use only values validated in this probe. No samples cross polls.
        if(j>=2 && (keys[j]==keys[0] || keys[j]==keys[1])) continue;
        Request r;float temp;
        if(!keys[j] || !fetch(d,keys[j],(KeyInfo){.size=4},&r)) return false;
        memcpy(&temp,r.payload,sizeof(temp));
        if(!isfinite(temp) || temp<5 || temp>=ceiling) return false;
    }
    *watts=w;
    return true;
}
bool sample(Device d,Snapshot *s) {
    *s=(Snapshot){0};
    Fan f[2];
    if(!liveFans(d,f)) return false;
    s->left=f[0]; s->right=f[1];
    s->socWatts=socHeat(d);
    return peak(d,cpuKeys,sizeof(cpuKeys)/sizeof(*cpuKeys),&s->cpu,&s->cpuCount,&hottest[0]) &&
           peak(d,gpuKeys,sizeof(gpuKeys)/sizeof(*gpuKeys),&s->gpu,&s->gpuCount,&hottest[1]);
}
#else
// Private write primitives exist only in the short-lived privileged binary.
static bool mode(Device d,int i,uint8_t value) {
    Request r, in={.key=fanKey(i,'m','d'),.info={.size=1},.operation=6};
    in.payload[0]=value;
    return query(d,in,&r);
}
bool setFanTarget(Device d,int i,const Fan *fan,float target,bool entering) {
    if((i!=0 && i!=1) || !fan || !isfinite(target) || !isfinite(fan->min) ||
       !isfinite(fan->max) || fan->min<1000 || fan->max<6500 || fan->max>9000 ||
       target<fan->min || target>fan->max || fan->mode!=(entering ? 0 : 1)) return false;
    if(entering && !mode(d,i,1)) return false;
    Request r, in={.key=fanKey(i,'T','g'),.info={.size=4},.operation=6};
    memcpy(in.payload,&target,4);
    for(int j=0;j<4;j++) {
        if(query(d,in,&r)) return true;
        usleep(40000);
    }
    return false;
}
// Reset by mode only. Never write a zero RPM target. Verify both mode bytes.
bool giveBack(Device d,unsigned mask) {
    for(int attempt=0;attempt<12 && mask;attempt++) {
        for(int i=0;i<2;i++) {
            if(!(mask & (1u<<i))) continue;
            int current=-1;
            if(byteValue(d,fanKey(i,'m','d'),&current,true) && current==0 && attempt>0) {
                mask &= ~(1u<<i);
            } else if(attempt==0 || attempt%3==0) {
                mode(d,i,0);
            }
        }
        if(mask) usleep(100000);
    }
    return !mask;
}
#endif
