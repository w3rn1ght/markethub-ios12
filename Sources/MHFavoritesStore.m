#import "MHFavoritesStore.h"

NSString * const MHFavoritesStoreDidChangeNotification = @"MHFavoritesStoreDidChangeNotification";

@interface MHFavoritesStore ()
@property (nonatomic, copy, readwrite) NSArray<MHProduct *> *products;
@property (nonatomic, copy) NSString *storagePath;
@end

@implementation MHFavoritesStore

+ (instancetype)sharedStore {
    static MHFavoritesStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[MHFavoritesStore alloc] init];
    });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _products = @[];
        [self prepareStorage];
        [self loadProducts];
    }
    return self;
}

- (void)prepareStorage {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                                                     NSUserDomainMask,
                                                                     YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *directory = [base stringByAppendingPathComponent:@"MarketHub"];
    [[NSFileManager defaultManager] createDirectoryAtPath:directory
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    self.storagePath = [directory stringByAppendingPathComponent:@"favorites.json"];
}

- (void)loadProducts {
    NSData *data = [NSData dataWithContentsOfFile:self.storagePath];
    if (data.length == 0) {
        return;
    }
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:[NSArray class]]) {
        return;
    }
    NSMutableArray<MHProduct *> *loaded = [NSMutableArray array];
    for (id item in (NSArray *)json) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *dictionary = (NSDictionary *)item;
        MHProduct *product = [MHProduct productWithDictionary:dictionary
                                              storeIdentifier:dictionary[@"storeIdentifier"] ?: @""];
        if (product.identifier.length > 0) {
            [loaded addObject:product];
        }
    }
    self.products = loaded;
}

- (void)saveProducts {
    NSMutableArray<NSDictionary<NSString *, id> *> *payload = [NSMutableArray array];
    for (MHProduct *product in self.products) {
        [payload addObject:[product dictionaryRepresentation]];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
    if (data) {
        [data writeToFile:self.storagePath atomically:YES];
    }
}

- (NSArray<MHProduct *> *)productsForStoreIdentifier:(nullable NSString *)storeIdentifier {
    if (storeIdentifier.length == 0) {
        return self.products;
    }
    NSMutableArray<MHProduct *> *filtered = [NSMutableArray array];
    for (MHProduct *product in self.products) {
        if ([product.storeIdentifier isEqualToString:storeIdentifier]) {
            [filtered addObject:product];
        }
    }
    return filtered;
}

- (BOOL)isFavoriteProduct:(MHProduct *)product {
    if (!product) {
        return NO;
    }
    NSString *key = [product uniqueKey];
    for (MHProduct *item in self.products) {
        if ([[item uniqueKey] isEqualToString:key]) {
            return YES;
        }
    }
    return NO;
}

- (void)toggleProduct:(MHProduct *)product {
    if (!product) {
        return;
    }
    if ([self isFavoriteProduct:product]) {
        [self removeProduct:product];
        return;
    }
    NSMutableArray<MHProduct *> *updated = [self.products mutableCopy];
    [updated insertObject:product atIndex:0];
    self.products = updated;
    [self saveProducts];
    [[NSNotificationCenter defaultCenter] postNotificationName:MHFavoritesStoreDidChangeNotification object:self];
}

- (void)removeProduct:(MHProduct *)product {
    if (!product) {
        return;
    }
    NSString *key = [product uniqueKey];
    NSMutableArray<MHProduct *> *updated = [NSMutableArray array];
    for (MHProduct *item in self.products) {
        if (![[item uniqueKey] isEqualToString:key]) {
            [updated addObject:item];
        }
    }
    if (updated.count == self.products.count) {
        return;
    }
    self.products = updated;
    [self saveProducts];
    [[NSNotificationCenter defaultCenter] postNotificationName:MHFavoritesStoreDidChangeNotification object:self];
}

@end
