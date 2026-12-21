// SPDX-License-Identifier: GPL-3.0-only
// Test the client path with a disposable, counted registry entry.
#include <IOKit/IOKitLib.h>
#include <CoreFoundation/CoreFoundation.h>
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static unsigned lookups,reads,releases;
static CFTypeRef state;
static io_registry_entry_t lookup(void){return 700+(++lookups);}
static CFTypeRef property(io_registry_entry_t v,CFStringRef key) {
    assert(v==700+lookups && CFEqual(key,CFSTR("AppleClamshellState")));
    ++reads;
    return state ? CFRetain(state):NULL;
}
static void drop(io_object_t v) {assert(v==700+lookups);++releases;}
#define IORegistryEntryFromPath(port,path) lookup()
#define IOServiceGetMatchingService(port,matching) lookup()
#define IORegistryEntryCreateCFProperty(entry,key,allocator,options) property(entry,key)
#define IOObjectRelease(entry) drop(entry)
#include "../Board.c"
bool describe(Device d,uint32_t key,KeyInfo *v){abort();}
bool fetch(Device d,uint32_t key,KeyInfo info,Request *r){abort();}
int main(void) {
    uint32_t entry=0;
    state=kCFBooleanFalse;
    for(int i=0;i<50;i++) assert(!lidClosedCached(&entry));
    assert(lookups==1 && reads==50 && releases==0);
    state=kCFBooleanTrue;
    assert(lidClosedCached(&entry) && !entry && reads==51 && releases==1);
    state=NULL;
    assert(lidClosedCached(&entry) && !entry && releases==2);
    state=CFSTR("invalid");
    assert(lidClosedCached(&entry) && !entry && releases==3);
    state=kCFBooleanFalse;
    assert(!lidClosedCached(&entry) && lookups==4);
    releaseLid(&entry);
    releaseLid(&entry);
    assert(releases==4 && !entry);
    assert(!lidClosedCached(&entry) && lookups==5);
    releaseLid(&entry);
    assert(releases==5);
    puts("PASS: reuse registry entry only, read current lid on every cycle, drop on close, error or suspension");
}
