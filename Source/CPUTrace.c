// SPDX-License-Identifier: GPL-3.0-only
#include "Limits.h"
#include <stdlib.h>
#if defined(__arm64__) || defined(CPU_TRACE_TEST)
#include "Report.h"
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <sys/sysctl.h>
#include <time.h>

// Mac17,9 only. Match channels by name, never array order. Unknown layouts
// disable this source, without changing other telemetry or cooling.
enum { groups=3, triggers=9, cores=5, rows=triggers+cores, maxStates=22 };
typedef struct {
    double time;
    int64_t ticks[groups][rows][maxStates];
} Frame;
struct CPUTrace {
    CFTypeRef subscription;
    CFDictionaryRef channels;
    Frame last;
};
static int rowIndex(const char *name,int *cluster) {
    static const char *const prefixes[]={"PCPU","MCPU0","MCPU1"};
    static const char *const suffixes[]={"ADCLK_TRIG","SW_TRIG","HW_TRIG","DITHER_TRIG",
        "PPT_TRIG","EXT_TRIG0","EXT_TRIG1","EXT_TRIG2","EXT_TRIG3"};
    for(int g=0;g<groups;g++){
        size_t len=strlen(prefixes[g]);
        if(strncmp(name,prefixes[g],len)) continue;
        *cluster=g;
        const char *tail=name+len;
        if(*tail>='0' && *tail<'0'+cores && !tail[1]) return triggers+(*tail-'0');
        if(strncmp(tail,"_THROTTLE_",10)) return -1;
        for(int j=0;j<triggers;j++) if(!strcmp(tail+10,suffixes[j]))return j;
        return -1;
    }
    return -1;
}

static int stateCount(int g,int r){return r<triggers?2:(g==0?22:17);}

// IOReportStateGetCurrent returned ACT even for counters that never
// incremented. Only differences between two complete snapshots are used.
static bool difference(const Frame *a,const Frame *b,CPUCluster out[groups]) {
    double dt=b->time-a->time;
    if(!isfinite(dt)||dt<0.5||dt>8)return false;
    const double expected=dt*24000000.0;
    for(int g=0;g<groups;g++){
        double busy=0,rank=0,elapsed=0,signal=0;
        for(int r=0;r<rows;r++){
            double total=0,active=0;
            int n=stateCount(g,r);
            for(int j=0;j<n;j++){
                int64_t x=a->ticks[g][r][j], y=b->ticks[g][r][j];
                if(x<0 || y<x)return false;
                double delta=(double)(y-x);
                total+=delta;
                if(r<triggers){ if(j==1)active=delta; }
                else if(j>=2){
                    busy+=delta;
                    rank+=delta*(j-2)/(n-3);
                }
            }
            // Reject frozen, reset or discontinuous counters, including sleep.
            if(fabs(total-expected)>expected*0.15)return false;
            if(r<triggers) signal=fmax(signal,active/total); // simultaneous triggers overlap
            else elapsed+=total;
        }
        out[g]=(CPUCluster){busy/elapsed,busy>0?rank/busy:0,signal};
    }
    return true;
}
#endif

#if defined(__arm64__)
static bool equalName(CFTypeRef name,CFStringRef expected){
    return name && CFGetTypeID(name)==CFStringGetTypeID() && CFEqual(name,expected);
}
static CFArrayRef channelList(CFDictionaryRef d){
    if(!d||CFGetTypeID(d)!=CFDictionaryGetTypeID())return NULL;
    CFArrayRef a=CFDictionaryGetValue(d,CFSTR("IOReportChannels"));
    if(!a||CFGetTypeID(a)!=CFArrayGetTypeID()||CFArrayGetCount(a)>1024)return NULL;
    return a;
}
static bool collect(CFDictionaryRef data,CFMutableArrayRef selected,Frame *frame){
    CFArrayRef a=channelList(data);
    if(!a)return false;
    bool seen[groups][rows]={{false}};
    int count=0;
    for(CFIndex i=0;i<CFArrayGetCount(a);i++){
        CFDictionaryRef d=CFArrayGetValueAtIndex(a,i);
        if(!d || CFGetTypeID(d)!=CFDictionaryGetTypeID())return false;
        CFStringRef name=IOReportChannelGetChannelName(d);
        char buf[80];int g=0;
        if(!name || CFGetTypeID(name)!=CFStringGetTypeID() ||
           !CFStringGetCString(name,buf,sizeof buf,kCFStringEncodingASCII) ||
           (CFIndex)strlen(buf)!=CFStringGetLength(name))return false;
        int r=rowIndex(buf,&g);
        if(r<0){
            if(frame||strstr(buf,"CPU_THROTTLE_")||strstr(buf,"CPU0_THROTTLE_")||strstr(buf,"CPU1_THROTTLE_"))return false;
            continue;
        }
        bool event=r<triggers;
        if(seen[g][r] ||
           !equalName(CFDictionaryGetValue(d,CFSTR("IOReportGroupName")),event?CFSTR("SoC Stats"):CFSTR("CPU Stats")) ||
           !equalName(CFDictionaryGetValue(d,CFSTR("IOReportSubGroupName")),event?CFSTR("Events"):CFSTR("CPU Core Performance States")))return false;
        seen[g][r]=true;
        count++;
        if(selected){CFArrayAppendValue(selected,d);continue;}
        int n=stateCount(g,r);
        if(!equalName(IOReportChannelGetUnitLabel(d),CFSTR("24Mticks")) || IOReportStateGetCount(d)!=n)return false;
        for(int j=0;j<n;j++){
            CFStringRef label=IOReportStateGetNameForIndex(d,j);
            if(event){
                if(!equalName(label,j==0?CFSTR("INACT"):CFSTR("ACT")))return false;
            }else if(j<2){
                if(!equalName(label,j==0?CFSTR("DOWN"):CFSTR("IDLE")))return false;
            }else{
                char key[16],actual[16];
                int len=snprintf(key,sizeof key,"V%dP%d",j-2,n-1-j);
                if(!label||CFGetTypeID(label)!=CFStringGetTypeID()||CFStringGetLength(label)!=len||
                   !CFStringGetCString(label,actual,sizeof actual,kCFStringEncodingASCII)||strcmp(key,actual))return false;
            }
            int64_t t=IOReportStateGetResidency(d,j);
            if(t<0)return false;
            frame->ticks[g][r][j]=t;
        }
    }
    return selected ? count==groups*triggers || count==groups*cores : count==groups*rows;
}
bool cpuTraceSupported(void){
    char model[64]={0};size_t n=sizeof(model);
    return IOReportCopyChannelsInGroup && IOReportCreateSubscription && IOReportCreateSamples &&
           IOReportChannelGetChannelName && IOReportStateGetCount && IOReportStateGetNameForIndex &&
           IOReportStateGetResidency && IOReportChannelGetUnitLabel &&
           sysctlbyname("hw.model",model,&n,NULL,0)==0 && n==sizeof("Mac17,9") && !memcmp(model,"Mac17,9",n);
}
CPUTrace *cpuTraceOpen(void){
    if(!cpuTraceSupported())return NULL;
    CFDictionaryRef ev=IOReportCopyChannelsInGroup(CFSTR("SoC Stats"),CFSTR("Events"),0,0,0);
    CFDictionaryRef cpu=IOReportCopyChannelsInGroup(CFSTR("CPU Stats"),CFSTR("CPU Core Performance States"),0,0,0);
    CFMutableArrayRef items=CFArrayCreateMutable(NULL,0,&kCFTypeArrayCallBacks);
    CPUTrace *s=NULL;
    if(items && collect(ev,items,NULL) && collect(cpu,items,NULL) && CFArrayGetCount(items)==groups*rows){
        CFMutableDictionaryRef req=CFDictionaryCreateMutableCopy(NULL,0,ev);
        if(req){
            CFDictionarySetValue(req,CFSTR("IOReportChannels"),items);
            s=calloc(1,sizeof(*s));
            if(s){
                s->subscription=IOReportCreateSubscription(NULL,req,&s->channels,0,NULL);
                CFArrayRef live=channelList(s->channels);
                if(!s->subscription||!live||CFArrayGetCount(live)!=groups*rows){cpuTraceClose(s);s=NULL;}
            }
            CFRelease(req);
        }
    }
    if(items)CFRelease(items);
    if(ev)CFRelease(ev);
    if(cpu)CFRelease(cpu);
    return s;
}
int cpuTraceRead(CPUTrace *s,CPUCluster out[3],bool reset){
    if(!s||!out)return -1;
    Frame cur={0};
    CFDictionaryRef d=IOReportCreateSamples(s->subscription,s->channels,NULL);
    cur.time=clock_gettime_nsec_np(CLOCK_UPTIME_RAW)*1e-9;
    bool ok=collect(d,NULL,&cur);
    if(d)CFRelease(d);
    if(!ok){s->last.time=0;return -1;}
    bool valid=!reset && s->last.time>0 && difference(&s->last,&cur,out);
    s->last=cur;
    return valid?1:0;
}
void cpuTraceClose(CPUTrace *s){
    if(!s)return;
    if(s->subscription)CFRelease(s->subscription);
    if(s->channels)CFRelease(s->channels);
    free(s);
}
#else
bool cpuTraceSupported(void){return false;}
CPUTrace *cpuTraceOpen(void){return NULL;}
int cpuTraceRead(CPUTrace *s,CPUCluster out[3],bool reset){(void)s;(void)out;(void)reset;return -1;}
void cpuTraceClose(CPUTrace *s){(void)s;}
#endif
