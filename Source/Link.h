// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "Board.h"
#define ENDPOINT "/private/var/run/local.boreal.fans.sock"
typedef struct { int fd; } Link;
void allowVerifiedService(void);
bool serviceAvailable(void);
int openSession(Link *l);
int boostSession(Link *l,int percent);
int releaseSession(Link *l);
#include "Survey.h"
#include "Limits.h"
