// SPDX-License-Identifier: GPL-3.0-only
// Gate a simulated read or connection. No real service or AppleSMC access.
#include "Interrupt.h"
#include <stdatomic.h>
#define sample stubSample
#define boostSession stubBoost
#define releaseSession stubRelease
#define openSession stubOpen
#include "Stub.c"
#undef sample
#undef boostSession
#undef releaseSession
#undef openSession
static atomic_int entered, allow, writes, reads, scenario;
void resetFixture(int value){
    scenario=value;
    entered=0; allow=0; writes=0; reads=0;
}
int pendingRead(void){return entered;}
int commands(void){return writes;}
int samples(void){return reads;}
void unblockRead(void){allow=1;}
static void hold(void) {
    entered=1;
    for (int i=0; i<3000 && !allow; i++) usleep(1000);
    if(!allow) abort();
}
bool sample(Device d,Snapshot *s) {
    ++reads;
    if (scenario==1 && !allow) hold();
    if (!stubSample(d,s)) return false;
    s->cpu=86;
    return true;
}
int openSession(Link *l) {
    if (scenario==2 && !allow) hold();
    return stubOpen(l);
}
int boostSession(Link *l, int percent) {
    ++writes;
    return stubBoost(l,percent);
}
int releaseSession(Link *l) {
    int live=l->fd>=0;
    int result=stubRelease(l);
    if(scenario==3 && live)return 'R';
    return result;
}
