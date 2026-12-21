// SPDX-License-Identifier: GPL-3.0-only
#include "../Link.h"
#include <stdlib.h>
#include <string.h>

// A foreign board, no generic sensor access. Any attempt to run the
// model-specific scanner, .closed test or an IPC operation fails the test.
bool compatible(void){return false;}
bool smc_open(Device *d){return false;}
void smc_close(Device *d){abort();}
bool describe(Device d,uint32_t k,KeyInfo *p){abort();}
bool fetch(Device d,uint32_t k,KeyInfo t,Request *r){abort();}
bool query(Device d,Request in,Request *r){abort();}
bool sample(Device d,Snapshot *s){abort();}
bool coolProbe(Device d,float p,float g,float *v){abort();}
bool clamshellClosed(void){abort();}
bool lidClosedCached(uint32_t *node){(void)node;return clamshellClosed();}
void releaseLid(uint32_t *node){*node=0;}
bool serviceAvailable(void){abort();}
int openSession(Link *l){abort();}
int releaseSession(Link *l){abort();}
int boostSession(Link *l,int percent){abort();}
