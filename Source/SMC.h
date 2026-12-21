// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
typedef struct { uint32_t port; } Device;
typedef struct { uint32_t size, type; uint8_t attr; } KeyInfo;
typedef struct {
    uint32_t key;
    uint8_t version[6];
    uint8_t padding[2];
    uint8_t limits[16];
    KeyInfo info;
    uint8_t result, status, operation;
    uint32_t index;
    uint8_t payload[32];
} Request;
_Static_assert(sizeof(Request)==80 && offsetof(Request,payload)==48 && offsetof(Request,operation)==42, "SMC ABI");
#define FOUR(a,b,c,d) ((uint32_t)(uint8_t)(a)<<24 | (uint32_t)(uint8_t)(b)<<16 | (uint32_t)(uint8_t)(c)<<8 | (uint8_t)(d))
#define KEY(s) FOUR((s)[0],(s)[1],(s)[2],(s)[3])
bool smc_open(Device *);
void smc_close(Device *);
bool query(Device,Request,Request *);
bool describe(Device,uint32_t,KeyInfo *);
bool fetch(Device,uint32_t,KeyInfo,Request *);
