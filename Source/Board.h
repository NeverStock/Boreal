// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "SMC.h"

typedef struct {
    float rpm, target, min, max;
    int mode;
} Fan;
typedef struct {
    float cpu, gpu;
    float socWatts; // PHPC thermal power estimate, NaN when unavailable
    Fan left, right;
    int cpuCount, gpuCount;
} Snapshot;
bool compatible(void);
bool getFans(Device, Fan [2]);
bool sample(Device, Snapshot *);
bool clamshellClosed(void);
#ifndef CONTROLLER
bool lidClosedCached(uint32_t *node);
void releaseLid(uint32_t *node);
bool coolProbe(Device,float,float,float *);
#else
bool setFanTarget(Device,int,const Fan *,float,bool);
bool giveBack(Device,unsigned);
#endif
