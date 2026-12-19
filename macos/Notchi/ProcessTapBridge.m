#import "ProcessTapBridge.h"

#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <string.h>

static NSMutableDictionary<NSNumber *, id> *NotchiTaps(void) {
    static NSMutableDictionary<NSNumber *, id> *taps;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        taps = [NSMutableDictionary dictionary];
    });
    return taps;
}

int NotchiProcessTapSupported(void) {
    return (dlsym(RTLD_DEFAULT, "AudioHardwareCreateProcessTap") != NULL &&
            NSClassFromString(@"CATapDescription") != Nil)
               ? 1
               : 0;
}

int NotchiCreateProcessTap(int32_t pid, int mute_when_tapped, uint32_t *out_tap_id, char *uid_buf, int uid_len) {
    if (out_tap_id == NULL || uid_buf == NULL || uid_len < 8) {
        return -10;
    }
    Class cls = NSClassFromString(@"CATapDescription");
    if (cls == Nil) {
        return -1;
    }
    SEL selector = NSSelectorFromString(@"initStereoMixdownOfProcesses:");
    id allocated = [cls alloc];
    if (![allocated respondsToSelector:selector]) {
        return -2;
    }
    NSArray *pids = @[ @(pid) ];
    id tap = ((id (*)(id, SEL, id))objc_msgSend)(allocated, selector, pids);
    if (tap == nil) {
        return -3;
    }
    @try {
        [tap setValue:@"Notchi Tap" forKey:@"name"];
    } @catch (__unused NSException *exception) {
    }
    if (mute_when_tapped) {
        @try {
            [tap setValue:@2 forKey:@"muteBehavior"];
        } @catch (__unused NSException *exception) {
        }
    }
    NSString *uid = nil;
    @try {
        id uuid = [tap valueForKey:@"UUID"];
        if ([uuid respondsToSelector:@selector(UUIDString)]) {
            uid = [uuid UUIDString];
        }
    } @catch (__unused NSException *exception) {
    }
    if (uid.length == 0) {
        return -4;
    }
    typedef int (*CreateFunction)(id, uint32_t *);
    CreateFunction create = (CreateFunction)dlsym(RTLD_DEFAULT, "AudioHardwareCreateProcessTap");
    if (create == NULL) {
        return -5;
    }
    uint32_t tapID = 0;
    int error = create(tap, &tapID);
    if (error != 0) {
        return error;
    }
    NotchiTaps()[@(tapID)] = tap;
    *out_tap_id = tapID;
    strlcpy(uid_buf, uid.UTF8String, (size_t)uid_len);
    return 0;
}

void NotchiDestroyProcessTap(uint32_t tap_id) {
    typedef int (*DestroyFunction)(uint32_t);
    DestroyFunction destroy = (DestroyFunction)dlsym(RTLD_DEFAULT, "AudioHardwareDestroyProcessTap");
    if (destroy != NULL) {
        destroy(tap_id);
    }
    [NotchiTaps() removeObjectForKey:@(tap_id)];
}
