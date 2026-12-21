// SPDX-License-Identifier: GPL-3.0-only
#include <Security/Security.h>
#include <CoreFoundation/CoreFoundation.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>
#include <string.h>
#include <ctype.h>
#include <stdbool.h>

// The kernel supplies the audit token. Check the running binary against the
// digest pinned by the root-owned client file, never against a path provided by a client.
bool validClient(int fd,uid_t owner,const char *digest) {
    struct stat console;
    uid_t uid=0; gid_t gid;
    if(!digest || strlen(digest)!=40 || owner<1 ||
       stat("/dev/console",&console) || console.st_uid!=owner ||
       getpeereid(fd,&uid,&gid) || uid!=owner) return false;
    for(size_t j=0;j<40;j++) if(!isxdigit((unsigned char)digest[j])) return false;
    audit_token_t token;
    socklen_t len=sizeof(token);
    if(getsockopt(fd,SOL_LOCAL,LOCAL_PEERTOKEN,&token,&len) || len!=sizeof(token)) return false;
    CFDataRef data=CFDataCreate(NULL,(const UInt8*)&token,len);
    if(!data) return false;
    const void *key=kSecGuestAttributeAudit, *value=data;
    CFDictionaryRef attr=CFDictionaryCreate(NULL,&key,&value,1,&kCFTypeDictionaryKeyCallBacks,&kCFTypeDictionaryValueCallBacks);
    SecCodeRef code=NULL;
    SecRequirementRef req=NULL;
    CFStringRef check=CFStringCreateWithFormat(NULL,NULL,CFSTR("identifier \"local.boreal.cooling\" and cdhash H\"%s\""),digest);
    bool ok=attr && check &&
       SecCodeCopyGuestWithAttributes(NULL,attr,kSecCSDefaultFlags,&code)==errSecSuccess &&
       SecRequirementCreateWithString(check,kSecCSDefaultFlags,&req)==errSecSuccess &&
       SecCodeCheckValidity(code,kSecCSDefaultFlags,req)==errSecSuccess;
    if(req) CFRelease(req);
    if(code) CFRelease(code);
    if(check) CFRelease(check);
    if(attr) CFRelease(attr);
    CFRelease(data);
    return ok;
}
