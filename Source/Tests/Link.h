// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include "Board.h"

typedef struct {
    char directory[80], path[104];
    int listenFD, client;
} Link;
bool startLink(Link *);
const char *linkPath(const Link *);
int checkLink(Link *);
bool command(Link *,int);
int response(Link *);
void finishLink(Link *);
