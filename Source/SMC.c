// SPDX-License-Identifier: GPL-3.0-only
#include "SMC.h"
#include <IOKit/IOKitLib.h>
bool smc_open(Device *d) {
    io_service_t svc = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"));
    if (!svc) return false;
    kern_return_t kr = IOServiceOpen(svc,mach_task_self(),0,&d->port);
    IOObjectRelease(svc);
    return kr == KERN_SUCCESS;
}
void smc_close(Device *d) { if (d->port) IOServiceClose(d->port); d->port=0; }
bool query(Device d,Request in,Request *out) {
    if(!d.port || !out || in.info.size>sizeof(in.payload)) return false;
    // Only the dedicated helper can write, and only to the four fan keys.
    switch(in.operation) {
        case 5: if(!in.info.size)return false; break;
        case 8: if(in.index>=16384)return false; break;
        case 9: break;
#ifdef CONTROLLER
        case 6:
            if(in.key==KEY("F0md") || in.key==KEY("F1md")) {
                if(in.info.size!=1 || in.payload[0]>1) return false;
            } else if(in.key==KEY("F0Tg") || in.key==KEY("F1Tg")) {
                if(in.info.size!=4) return false;
            } else return false;
            break;
#endif
        default: return false;
    }
    size_t n=sizeof(*out);
    *out=(Request){0};
    kern_return_t r=IOConnectCallStructMethod(d.port,2,&in,sizeof(in),out,&n);
    return r==KERN_SUCCESS && n==sizeof(*out) && out->result==0;
}
bool describe(Device d,uint32_t k,KeyInfo *info) {
    Request r;
    if(!query(d,(Request){.key=k,.operation=9},&r) || !r.info.size || r.info.size>32) return false;
    *info=r.info;
    return true;
}
bool fetch(Device d,uint32_t k,KeyInfo t,Request *out) {
    return query(d,(Request){.key=k,.info={.size=t.size},.operation=5},out);
}
