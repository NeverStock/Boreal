// SPDX-License-Identifier: GPL-3.0-only
#include "Limits.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/pwr_mgt/IOPMLib.h>
#include <IOKit/pwr_mgt/IOPM.h>
#include <stdlib.h>
#include <string.h>

struct LimitReader {
    CFTypeRef subscription;
    CFDictionaryRef channels;
};

static int percentage(CFDictionaryRef dict, CFStringRef key) {
    CFTypeRef v=CFDictionaryGetValue(dict,key);
    int n;
    if (!v || CFGetTypeID(v)!=CFNumberGetTypeID() ||
        !CFNumberGetValue(v,kCFNumberIntType,&n) || n<0 || n>100) return -1;
    return n;
}

static void readCPU(PowerLimits *result, CFDictionaryRef data) {
    if (!data || CFGetTypeID(data)!=CFDictionaryGetTypeID()) return;
    result->speed=percentage(data,CFSTR(kIOPMCPUPowerLimitProcessorSpeedKey));
    result->scheduler=percentage(data,CFSTR(kIOPMCPUPowerLimitSchedulerTimeKey));
}

#if defined(__arm64__) || defined(LIMITS_TEST)
// A P-state has meaning only in this one channel, with an explicit NO_CLTM
// sentinel. OFF, mixed schemas and missing values are not proof either way.
static int gpuCap(CFStringRef name) {
    if (!name || CFGetTypeID(name)!=CFStringGetTypeID()) return -1;
    if (CFEqual(name,CFSTR("NO_CLTM"))) return 0;
    char code[5];
    if (!CFStringGetCString(name,code,sizeof code,kCFStringEncodingASCII) ||
        code[0]!='P' || !code[1] || (CFIndex)strlen(code)!=CFStringGetLength(name)) return -1;
    for (int i=1;code[i];i++) if (code[i]<'0' || code[i]>'9') return -1;
    return 1;
}
#endif

#if defined(__arm64__)
#include "Report.h"
#define GPU_GROUP CFSTR("GPU Stats")
#define THERMAL_CHANNEL CFSTR("CLTM-induced GPU Performance States")

static CFDictionaryRef channel(CFDictionaryRef data) {
    if (!data || CFGetTypeID(data)!=CFDictionaryGetTypeID()) return NULL;
    CFArrayRef list=CFDictionaryGetValue(data,CFSTR("IOReportChannels"));
    if (!list || CFGetTypeID(list)!=CFArrayGetTypeID() || CFArrayGetCount(list)!=1) return NULL;
    CFDictionaryRef item=CFArrayGetValueAtIndex(list,0);
    if (!item || CFGetTypeID(item)!=CFDictionaryGetTypeID()) return NULL;
    CFTypeRef group=CFDictionaryGetValue(item,CFSTR("IOReportGroupName"));
    CFTypeRef sub=CFDictionaryGetValue(item,CFSTR("IOReportSubGroupName"));
    return group && sub && CFEqual(group,GPU_GROUP) && CFEqual(sub,THERMAL_CHANNEL) ? item : NULL;
}

static int readGPU(CFDictionaryRef data) {
    CFDictionaryRef row=channel(data);
    if (!row) return -1;
    int count=IOReportStateGetCount(row), current=IOReportStateGetCurrent(row);
    if (count<2 || count>128 || current<0 || current>=count) return -1;
    int state=gpuCap(IOReportStateGetNameForIndex(row,current));
    if (state!=1) return state;
    for (int i=0;i<count;i++) if (gpuCap(IOReportStateGetNameForIndex(row,i))==0) return 1;
    return -1;
}
#endif

LimitReader *limitsOpen(void) {
#if defined(__arm64__)
    if (!IOReportCopyChannelsInGroup || !IOReportCreateSubscription || !IOReportCreateSamples ||
        !IOReportStateGetCount || !IOReportStateGetCurrent || !IOReportStateGetNameForIndex) return NULL;
    CFDictionaryRef requests=IOReportCopyChannelsInGroup(GPU_GROUP,THERMAL_CHANNEL,0,0,0);
    if (!requests) return NULL;
    LimitReader *s=channel(requests) ? calloc(1,sizeof(*s)) : NULL;
    if (s) {
        s->subscription=IOReportCreateSubscription(NULL,requests,&s->channels,0,NULL);
        if (!s->subscription || !channel(s->channels)) { limitsClose(s); s=NULL; }
    }
    CFRelease(requests);
    return s;
#else
    return NULL;
#endif
}

PowerLimits limitsRead(LimitReader *reader) {
    PowerLimits result={-1,-1,-1};
    CFDictionaryRef cpu=NULL;
    if (IOPMCopyCPUPowerStatus(&cpu)==kIOReturnSuccess) readCPU(&result,cpu);
    if (cpu) CFRelease(cpu);
#if defined(__arm64__)
    if (reader) {
        CFDictionaryRef snap=IOReportCreateSamples(reader->subscription,reader->channels,NULL);
        if (snap) {result.gpu=readGPU(snap); CFRelease(snap);}
    }
#else
    (void)reader;
#endif
    return result;
}

void limitsClose(LimitReader *reader) {
    if (!reader) return;
    if (reader->subscription) CFRelease(reader->subscription);
    if (reader->channels) CFRelease(reader->channels);
    free(reader);
}
