// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <CoreFoundation/CoreFoundation.h>

// Optional undocumented, read-only IOReport API. Guard every weak symbol.
#define OPTIONAL __attribute__((weak_import))
extern CFDictionaryRef IOReportCopyChannelsInGroup(CFStringRef,CFStringRef,uint64_t,uint64_t,uint64_t) OPTIONAL;
extern CFTypeRef IOReportCreateSubscription(CFTypeRef,CFDictionaryRef,CFDictionaryRef*,uint64_t,CFTypeRef) OPTIONAL;
extern CFDictionaryRef IOReportCreateSamples(CFTypeRef,CFDictionaryRef,CFTypeRef) OPTIONAL;
extern int IOReportStateGetCount(CFDictionaryRef) OPTIONAL;
extern int IOReportStateGetCurrent(CFDictionaryRef) OPTIONAL;
extern CFStringRef IOReportStateGetNameForIndex(CFDictionaryRef,int) OPTIONAL;
extern int64_t IOReportStateGetResidency(CFDictionaryRef,int) OPTIONAL;
extern CFStringRef IOReportChannelGetChannelName(CFDictionaryRef) OPTIONAL;
extern CFStringRef IOReportChannelGetUnitLabel(CFDictionaryRef) OPTIONAL;
#undef OPTIONAL
