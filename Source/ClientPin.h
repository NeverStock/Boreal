// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <sys/stat.h>
#include <unistd.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

// The installer writes one canonical "decimal-uid space 40-hex LF" record.
// Reject a malformed record in its entirety, including embedded NUL bytes.
static inline bool parsePin(const char *data,size_t n,uid_t *uid,char digest[41]) {
    if (!data || !uid || !digest || n<43 || n>52 || data[n-1]!='\n' ||
        data[n-42]!=' ' || data[0]=='0') return false;
    uint64_t number=0;
    for(size_t i=0;i<n-42;i++){
        if(data[i]<'0' || data[i]>'9')return false;
        number=number*10+(unsigned)(data[i]-'0');
    }
    if(!number || number>=UINT32_MAX)return false;
    for(size_t i=n-41;i<n-1;i++){
        char c=data[i];
        if(!((c>='0' && c<='9') || (c>='a' && c<='f')))return false;
    }
    *uid=(uid_t)number;
    memcpy(digest,data+n-41,40);
    digest[40]=0;
    return true;
}

static inline bool protectedFile(const struct stat *s,mode_t permissions) {
    return S_ISREG(s->st_mode) && s->st_uid==0 && s->st_gid==0 &&
           (s->st_mode&07777)==permissions && s->st_nlink==1;
}
