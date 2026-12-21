// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <stdbool.h>

// Optional diagnostic channels. Never used by the fan controller.
typedef struct LimitReader LimitReader;
typedef struct {
    int speed, scheduler;   // CPU ceilings in percent, -1 when unavailable
    int gpu;                // 1 = CLTM cap, 0 = NO_CLTM, -1 = unknown
} PowerLimits;
LimitReader *limitsOpen(void);
PowerLimits limitsRead(LimitReader *reader);
void limitsClose(LimitReader *reader);

// Optional native CPU diagnostics. Each result describes one elapsed window.
// activity = busy fraction, level = normalized ordinal, signal = largest
// individual trigger duty cycle. None of these measure percentage slowdown.
typedef struct CPUTrace CPUTrace;
typedef struct { double activity, level, signal; } CPUCluster;
bool cpuTraceSupported(void);
CPUTrace *cpuTraceOpen(void);
void cpuTraceClose(CPUTrace *reader);
// Three clusters. Returns 1 for a valid interval, 0 for baseline, -1 on error.
int cpuTraceRead(CPUTrace *reader, CPUCluster out[3], bool reset);
