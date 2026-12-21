// SPDX-License-Identifier: GPL-3.0-only
#include "../Link.h"
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
bool smc_open(Device *d) {d->port=10;return true;}
void smc_close(Device *d) {d->port=0;}
bool clamshellClosed(void){return false;}
bool lidClosedCached(uint32_t *node){(void)node;return clamshellClosed();}
void releaseLid(uint32_t *node){*node=0;}
bool compatible(void){return true;}
bool coolProbe(Device d,float baseline,float limit,float *watts) {
    if(getenv("MOCK_PROBE_FAIL")) return false;
    *watts=getenv("MOCK_WATTS")?(float)atof(getenv("MOCK_WATTS")):0;
    return d.port==10 && *watts<12 && *watts<baseline+4 && (!getenv("MOCK_GPU") || atof(getenv("MOCK_GPU"))<limit);
}
bool sample(Device d, Snapshot *s) {
    if(d.port!=10) return false;
    Fan fan={.rpm=2400,.min=2317,.max=7826};
    const char *v=getenv("MOCK_GPU");
    *s=(Snapshot){.cpu=50,.gpu=v ? (float)atof(v) : 45,.left=fan,.right=fan};
    if(getenv("MOCK_WATTS")) s->socWatts=(float)atof(getenv("MOCK_WATTS"));
    if(getenv("MOCK_SPINUP")) s->right.rpm=0;
    return true;
}
bool serviceAvailable(void){return true;}
int openSession(Link *l){if(getenv("MOCK_SLOW")) sleep(2);l->fd=7;return 'A';}
int releaseSession(Link *l){l->fd=-1;return 'Q';}
int boostSession(Link *l,int percent){l->fd=7;return percent>=30 && percent<=100 ? 'M' : 'E';}

// The control path must not call the portable survey.
bool describe(Device d,uint32_t key,KeyInfo *info){abort();}
bool query(Device d,Request input,Request *out){abort();}
bool fetch(Device d,uint32_t key,KeyInfo t,Request *out){abort();}
