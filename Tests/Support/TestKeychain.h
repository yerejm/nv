#import <Security/Security.h>

OSStatus NVTestSecItemCopyMatching(CFDictionaryRef query, CFTypeRef *result);
OSStatus NVTestSecItemAdd(CFDictionaryRef attributes, CFTypeRef *result);
OSStatus NVTestSecItemUpdate(CFDictionaryRef query, CFDictionaryRef attributes);
OSStatus NVTestSecItemDelete(CFDictionaryRef query);
void NVResetTestKeychain(void);
