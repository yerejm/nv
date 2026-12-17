#import <Foundation/Foundation.h>
#import "TestKeychain.h"

// The GUI process exits between saving the encrypted collection and reopening it.
#ifdef NV_ACCEPTANCE_KEYCHAIN
static NSURL *StoreURL(void) {
    NSString *root = NSProcessInfo.processInfo.environment[@"NV_ISOLATED_ROOT"];
    if (!root.isAbsolutePath || !getenv("NV_AUTOMATED_ACCEPTANCE")) return nil;
    return [[NSURL fileURLWithPath:root isDirectory:YES] URLByAppendingPathComponent:@"test-keychain.plist"];
}

static NSMutableDictionary *ReadItems(void) {
    NSURL *url = StoreURL();
    if (!url) return nil;
    NSError *error = nil;
    NSDictionary *items = [NSDictionary dictionaryWithContentsOfURL:url error:&error];
    if ([error.domain isEqualToString:NSCocoaErrorDomain] && error.code == NSFileReadNoSuchFileError)
        return [NSMutableDictionary dictionary];
    return [items mutableCopy];
}

static OSStatus SaveItems(NSDictionary *items) {
    NSURL *url = StoreURL();
    if (!url) return errSecNotAvailable;
    BOOL saved = items.count ? [items writeToURL:url error:NULL] :
        [NSFileManager.defaultManager removeItemAtURL:url error:NULL];
    return saved ? errSecSuccess : errSecIO;
}
#else
static NSMutableDictionary *memoryItems;

void NVResetTestKeychain(void) {
    memoryItems = nil;
}

static NSMutableDictionary *ReadItems(void) {
    if (!memoryItems) memoryItems = [NSMutableDictionary dictionary];
    return memoryItems;
}

static OSStatus SaveItems(NSDictionary *items) {
    return errSecSuccess;
}
#endif

static NSString *ItemKey(NSDictionary *query) {
    if (![query[(__bridge id)kSecClass] isEqual:(__bridge id)kSecClassGenericPassword]) return nil;
    NSString *service = query[(__bridge id)kSecAttrService];
    NSString *account = query[(__bridge id)kSecAttrAccount];
    if (![service isKindOfClass:NSString.class] || !service.length ||
        ![account isKindOfClass:NSString.class] || !account.length) return nil;
    return [NSString stringWithFormat:@"%lu:%@%@", (unsigned long)service.length, service, account];
}

OSStatus NVTestSecItemCopyMatching(CFDictionaryRef rawQuery, CFTypeRef *result) {
    NSDictionary *query = (__bridge NSDictionary *)rawQuery;
    NSString *key = ItemKey(query);
    BOOL data = [query[(__bridge id)kSecReturnData] boolValue];
    BOOL reference = [query[(__bridge id)kSecReturnRef] boolValue];
    if (!key || !result || data == reference) return errSecParam;
    NSDictionary *items = ReadItems();
    if (!items) return errSecNotAvailable;
    NSData *value = items[key];
    if (!value) return errSecItemNotFound;
    if (![value isKindOfClass:NSData.class]) return errSecDecode;
    // The app only checks presence and releases the opaque item reference.
    *result = CFBridgingRetain(data ? value : [NSObject new]);
    return errSecSuccess;
}

static OSStatus StoreItem(NSDictionary *query, NSDictionary *attributes, BOOL add) {
    NSString *key = ItemKey(query);
    NSData *value = attributes[(__bridge id)kSecValueData];
    if (!key || ![value isKindOfClass:NSData.class]) return errSecParam;
    NSMutableDictionary *items = ReadItems();
    if (!items) return errSecNotAvailable;
    if (add && items[key]) return errSecDuplicateItem;
    if (!add && !items[key]) return errSecItemNotFound;
    items[key] = [value copy];
    return SaveItems(items);
}

OSStatus NVTestSecItemAdd(CFDictionaryRef attributes, CFTypeRef *result) {
    if (result) return errSecParam;
    return StoreItem((__bridge NSDictionary *)attributes, (__bridge NSDictionary *)attributes, YES);
}

OSStatus NVTestSecItemUpdate(CFDictionaryRef query, CFDictionaryRef attributes) {
    return StoreItem((__bridge NSDictionary *)query, (__bridge NSDictionary *)attributes, NO);
}

OSStatus NVTestSecItemDelete(CFDictionaryRef query) {
    NSString *key = ItemKey((__bridge NSDictionary *)query);
    if (!key) return errSecParam;
    NSMutableDictionary *items = ReadItems();
    if (!items) return errSecNotAvailable;
    if (!items[key]) return errSecItemNotFound;
    [items removeObjectForKey:key];
    return SaveItems(items);
}
