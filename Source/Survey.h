// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "Board.h"

// Optional, read-only telemetry. This API deliberately has no Snapshot or Link output.
typedef struct Survey Survey;
typedef struct { int index; float rpm, minimum, maximum; } Tachometer;
typedef struct { float cpu, gpu, watts; int fans; } Measurements;
Survey *surveyOpen(bool silicon);
void surveyClose(Survey *reader);
Measurements surveyRead(Survey *reader, Tachometer *fans, int capacity);
float systemLoad(uint32_t previous[4]);
