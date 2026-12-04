#import "MHStoreSession.h"

#import "MHDiagnostics.h"

NSString * const MHActiveStoreDidChangeNotification = @"MHActiveStoreDidChangeNotification";

static NSString * const MHActiveStoreKey = @"MHActiveStoreIdentifier";
static NSString * const MHRecentProductsKey = @"MHRecentProducts";

@interface MHStoreSession ()
@property (nonatomic, strong, readwrite) MHStore *activeStore;
@property (nonatomic, strong) NSMutableDictionary<NSString *, id<MHStoreAdapter>> *adapters;
@end

@implementation MHStoreSession

+ (instancetype)sharedSession {
    static MHStoreSession *session;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        session = [[MHStoreSession alloc] init];
    });
    return session;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _adapters = [NSMutableDictionary dictionary];
        NSString *identifier = [[NSUserDefaults standardUserDefaults] stringForKey:MHActiveStoreKey];
        MHStore *store = [MHStoreCatalog storeWithIdentifier:identifier ?: @""];
        _activeStore = store ?: [MHStoreCatalog allStores].firstObject;
    }
    return self;
}

- (id<MHStoreAdapter>)adapter {
    return [self adapterForStore:self.activeStore];
}

- (id<MHStoreAdapter>)adapterForStore:(MHStore *)store {
    if (!store) {
        return nil;
    }
    id<MHStoreAdapter> adapter = self.adapters[store.identifier];
    if (!adapter) {
        @try {
            adapter = [MHStoreAdapter adapterForStore:store];
            MHLog(@"adapter created for %@", store.identifier);
        } @catch (NSException *exception) {
            MHLog(@"adapter for %@ failed: %@", store.identifier, exception.reason);
            adapter = nil;
        }
        if (adapter) {
            self.adapters[store.identifier] = adapter;
        }
    }
    return adapter;
}

- (void)setActiveStore:(MHStore *)store {
    if (!store || [store.identifier isEqualToString:self.activeStore.identifier]) {
        return;
    }
    self.activeStore = store;
    MHLog(@"switch store -> %@", store.identifier);
    [[NSUserDefaults standardUserDefaults] setObject:store.identifier forKey:MHActiveStoreKey];
    [[NSUserDefaults standardUserDefaults] synchronize];

    // Держим только адаптер активного магазина: невидимые WKWebView тяжёлые,
    // и на iOS 12 три загруженных сайта легко переполняют память.
    NSArray<NSString *> *inactiveKeys = self.adapters.allKeys;
    for (NSString *key in inactiveKeys) {
        if (![key isEqualToString:store.identifier]) {
            [self.adapters removeObjectForKey:key];
        }
    }

    // Уведомляем экраны на следующем цикле runloop: смена магазина приходит
    // из обработчика кнопки, и перезагрузка коллекций прямо в этот момент
    // может пересечься с анимацией/лейаутом.
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:MHActiveStoreDidChangeNotification
                                                            object:self];
    });
}

- (NSArray<MHProduct *> *)recentProducts {
    NSArray *stored = [[NSUserDefaults standardUserDefaults] arrayForKey:MHRecentProductsKey];
    if (![stored isKindOfClass:[NSArray class]]) {
        return @[];
    }
    NSMutableArray<MHProduct *> *products = [NSMutableArray array];
    for (id item in stored) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *dictionary = (NSDictionary *)item;
        NSDictionary *payload = dictionary[@"product"];
        if (![payload isKindOfClass:[NSDictionary class]]) {
            payload = dictionary;
        }
        MHProduct *product = [MHProduct productWithDictionary:payload
                                              storeIdentifier:payload[@"storeIdentifier"] ?: dictionary[@"storeIdentifier"] ?: @""];
        if (product.identifier.length > 0) {
            [products addObject:product];
        }
    }
    return products;
}

- (void)addRecentProduct:(MHProduct *)product {
    if (!product || product.identifier.length == 0) {
        return;
    }
    NSMutableArray<NSDictionary<NSString *, id> *> *stored = [NSMutableArray array];
    NSString *key = [product uniqueKey];
    [stored addObject:@{ @"storeIdentifier": product.storeIdentifier ?: @"",
                         @"product": [product dictionaryRepresentation] }];

    for (id item in [[NSUserDefaults standardUserDefaults] arrayForKey:MHRecentProductsKey] ?: @[]) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *dictionary = (NSDictionary *)item;
        NSDictionary *payload = dictionary[@"product"];
        NSString *identifier = payload[@"identifier"] ?: dictionary[@"identifier"];
        NSString *storeIdentifier = payload[@"storeIdentifier"] ?: dictionary[@"storeIdentifier"];
        NSString *itemKey = [NSString stringWithFormat:@"%@:%@", storeIdentifier ?: @"", identifier ?: @""];
        if ([itemKey isEqualToString:key]) {
            continue;
        }
        [stored addObject:dictionary];
        if (stored.count >= 20) {
            break;
        }
    }

    [[NSUserDefaults standardUserDefaults] setObject:stored forKey:MHRecentProductsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)clearRecentProducts {
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:MHRecentProductsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

@end
