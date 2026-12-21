// SPDX-License-Identifier: GPL-3.0-only
// Counter fixtures only. No hardware, subscription, privilege or stress test.
#define CPU_TRACE_TEST
#include "../CPUTrace.c"
#include <assert.h>
#include <stdio.h>
int main(void) {
    int g=-1;
    assert(rowIndex("PCPU_THROTTLE_PPT_TRIG",&g)==4 && g==0);
    assert(rowIndex("MCPU0_THROTTLE_SW_TRIG",&g)==1 && g==1);
    assert(rowIndex("MCPU14",&g)==13 && g==2);
    assert(rowIndex("PCPU5",&g)<0 && rowIndex("MCPU00x",&g)<0);
    assert(rowIndex("GPU_THROTTLE_HW_TRIG",&g)<0 && rowIndex("MCPU0_THROTTLE_UNKNOWN",&g)<0);
    puts("PASS: CPU trigger and core names map to distinct cluster slots");

    Frame a={.time=10},b={.time=12};
    CPUCluster out[groups];
    int64_t dt=48000000;
    for(int i=0;i<groups;i++)for(int r=0;r<rows;r++) {
        a.ticks[i][r][1]=1000000000000LL;
        b.ticks[i][r][1]=a.ticks[i][r][1];
        b.ticks[i][r][r<triggers ? 0:stateCount(i,r)-1]=dt;
    }
    assert(difference(&a,&b,out));
    for(int i=0;i<groups;i++) assert(out[i].activity==1 && out[i].level==1 && out[i].signal==0);
    for(int r=0;r<2;r++){
        b.ticks[1][r][0]-=dt/4;
        b.ticks[1][r][1]+=dt/4;
    }
    assert(difference(&a,&b,out) && out[1].signal==0.25 && out[2].signal==0);
    puts("PASS: historical ACT time excluded, overlapping triggers never added together");
    b.ticks[2][triggers][16]=0;b.ticks[2][triggers][0]=dt;
    assert(difference(&a,&b,out) && out[2].activity==0.8 && out[2].level==1);
    b.time=40;assert(!difference(&a,&b,out));
    b.time=10;assert(!difference(&a,&b,out));
    b.time=12;b.ticks[1][0][1]=0;assert(!difference(&a,&b,out));
    b.ticks[1][0][1]=a.ticks[1][0][1];b.ticks[1][0][0]=0;
    assert(!difference(&a,&b,out));
    b.ticks[1][0][0]=INT64_MAX;assert(!difference(&a,&b,out));
    puts("PASS: reject gaps, frozen, rolled back and discontinuous CPU counters");
}
