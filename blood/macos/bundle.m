#import <Foundation/Foundation.h>

int64_t nanotes_macos_resources(uint8_t *out, size_t room) {
    @autoreleasepool {
        NSBundle *app = NSBundle.mainBundle;
        if (![app.bundleIdentifier isEqual:@"moe.quill.nanotes"]) return 0;
        NSData *bytes = [app.resourcePath dataUsingEncoding:NSUTF8StringEncoding];
        if (!bytes.length || bytes.length > room) return 0;
        memcpy(out, bytes.bytes, bytes.length);
        return bytes.length;
    }
}

int32_t nanotes_macos_is_arm(void) {
#if defined(__arm64__)
    return 1;
#else
    return 0;
#endif
}
