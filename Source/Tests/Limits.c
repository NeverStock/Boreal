// SPDX-License-Identifier: GPL-3.0-only
// Pure decoders only. Never subscribe to hardware in the test suite.
#define LIMITS_TEST
#include "../Limits.c"
#include <assert.h>
#include <stdio.h>

int main(void) {
    PowerLimits out={-1,-1,-1};
    CFMutableDictionaryRef d=CFDictionaryCreateMutable(NULL,0,&kCFTypeDictionaryKeyCallBacks,&kCFTypeDictionaryValueCallBacks);
    CFStringRef speed=CFSTR(kIOPMCPUPowerLimitProcessorSpeedKey);
    CFStringRef scheduler=CFSTR(kIOPMCPUPowerLimitSchedulerTimeKey);
    assert(d);
    readCPU(&out,NULL);
    assert(out.speed==-1 && out.scheduler==-1);
    CFDictionarySetValue(d,speed,kCFBooleanFalse);
    CFDictionarySetValue(d,scheduler,CFSTR("50"));
    readCPU(&out,d);
    assert(out.speed==-1 && out.scheduler==-1);
    const int inputs[]={-5,0,50,99,100,101,INT32_MAX};
    for (unsigned i=0;i<sizeof(inputs)/sizeof(inputs[0]);i++) {
        int v=inputs[i];
        CFNumberRef num=CFNumberCreate(NULL,kCFNumberIntType,&v);
        CFDictionarySetValue(d,speed,num);
        CFDictionarySetValue(d,scheduler,num);
        CFRelease(num);
        readCPU(&out,d);
        assert(out.speed==(v>=0 && v<=100?v:-1) && out.scheduler==out.speed);
    }
    CFRelease(d);
    puts("PASS: missing, malformed and out-of-range CPU ceilings remain unknown");
    assert(gpuCap(NULL)==-1 && gpuCap(CFSTR("OFF"))==-1 && gpuCap(CFSTR("unknown"))==-1);
    assert(gpuCap(CFSTR("P-1"))==-1 && gpuCap(CFSTR("P"))==-1 && gpuCap(CFSTR("P1x"))==-1);
    assert(gpuCap(CFSTR("NO_CLTM"))==0 && gpuCap(CFSTR("P1"))==1 && gpuCap(CFSTR("P15"))==1);
    puts("PASS: GPU distinguishes explicit NO_CLTM, thermal P-states and unknown labels");
    return 0;
}
