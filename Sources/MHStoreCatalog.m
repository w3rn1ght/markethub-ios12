#import "MHStoreCatalog.h"

@interface MHStore ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *name;
@property (nonatomic, copy, readwrite) NSString *shortName;
@property (nonatomic, copy, readwrite) NSString *badgeLetter;
@property (nonatomic, strong, readwrite) UIColor *tintColor;
@property (nonatomic, strong, readwrite) UIColor *badgeTextColor;
@property (nonatomic, copy, readwrite) NSString *homeURLString;
@property (nonatomic, copy, readwrite) NSString *catalogURLString;
@property (nonatomic, copy, readwrite) NSString *favoritesURLString;
@property (nonatomic, copy, readwrite) NSString *ordersURLString;
@property (nonatomic, copy, readwrite) NSString *profileURLString;
@property (nonatomic, copy, readwrite) NSString *loginURLString;
@property (nonatomic, copy, readwrite) NSString *cartURLString;
@property (nonatomic, copy, readwrite) NSString *searchURLTemplate;
@property (nonatomic, copy, readwrite) NSArray<NSString *> *cookieDomains;
@end

@implementation MHStore

- (nullable NSURL *)searchURLForQuery:(NSString *)query {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return nil;
    }

    // Только ASCII: кириллица должна уйти в percent-encoding, поэтому
    // alphanumericCharacterSet (он юникодный) здесь не подходит.
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    NSString *encoded = [trimmed stringByAddingPercentEncodingWithAllowedCharacters:allowed];
    if (encoded.length == 0) {
        return nil;
    }

    NSString *string = [self.searchURLTemplate stringByReplacingOccurrencesOfString:@"{query}" withString:encoded];
    return [NSURL URLWithString:string];
}

- (BOOL)ownsHost:(nullable NSString *)host {
    if (host.length == 0) {
        return NO;
    }
    NSString *lowercaseHost = host.lowercaseString;
    for (NSString *domain in self.cookieDomains) {
        if ([lowercaseHost isEqualToString:domain] ||
            [lowercaseHost hasSuffix:[@"." stringByAppendingString:domain]]) {
            return YES;
        }
    }
    return NO;
}

@end

static UIColor *MHStoreColor(uint32_t rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

static MHStore *MHMakeStore(NSString *identifier,
                            NSString *name,
                            NSString *shortName,
                            NSString *badgeLetter,
                            uint32_t tintRGB,
                            BOOL lightBadgeText,
                            NSString *home,
                            NSString *catalog,
                            NSString *favorites,
                            NSString *orders,
                            NSString *profile,
                            NSString *login,
                            NSString *cart,
                            NSString *searchTemplate,
                            NSArray<NSString *> *domains) {
    MHStore *store = [[MHStore alloc] init];
    store.identifier = identifier;
    store.name = name;
    store.shortName = shortName;
    store.badgeLetter = badgeLetter;
    store.tintColor = MHStoreColor(tintRGB);
    store.badgeTextColor = lightBadgeText ? [UIColor whiteColor] : [UIColor blackColor];
    store.homeURLString = home;
    store.catalogURLString = catalog;
    store.favoritesURLString = favorites;
    store.ordersURLString = orders;
    store.profileURLString = profile;
    store.loginURLString = login;
    store.cartURLString = cart;
    store.searchURLTemplate = searchTemplate;
    store.cookieDomains = domains;
    return store;
}

@implementation MHStoreCatalog

+ (NSArray<MHStore *> *)allStores {
    static NSArray<MHStore *> *stores;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        MHStore *ozon = MHMakeStore(@"ozon",
                                    @"Ozon",
                                    @"Ozon",
                                    @"O",
                                    0x005BFF,
                                    YES,
                                    @"https://www.ozon.ru/",
                                    @"https://www.ozon.ru/category/",
                                    @"https://www.ozon.ru/my/favorites",
                                    @"https://www.ozon.ru/my/orderlist",
                                    @"https://www.ozon.ru/my/",
                                    @"https://id.ozon.ru/",
                                    @"https://www.ozon.ru/cart",
                                    @"https://www.ozon.ru/search/?text={query}",
                                    @[ @"ozon.ru" ]);

        MHStore *wildberries = MHMakeStore(@"wb",
                                           @"Wildberries",
                                           @"WB",
                                           @"W",
                                           0xCB11AB,
                                           YES,
                                           @"https://www.wildberries.ru/",
                                           @"https://www.wildberries.ru/catalog",
                                           @"https://www.wildberries.ru/lk/favorites",
                                           @"https://www.wildberries.ru/lk/myorders",
                                           @"https://www.wildberries.ru/lk",
                                           @"https://www.wildberries.ru/security/login",
                                           @"https://www.wildberries.ru/lk/basket",
                                           @"https://www.wildberries.ru/catalog/0/search.aspx?search={query}",
                                           @[ @"wildberries.ru", @"wb.ru", @"wbbasket.ru" ]);

        MHStore *yandexMarket = MHMakeStore(@"yandex",
                                            @"Яндекс Маркет",
                                            @"Маркет",
                                            @"Я",
                                            0xE8A200,
                                            NO,
                                            @"https://m.market.yandex.ru/",
                                            @"https://m.market.yandex.ru/catalog",
                                            @"https://m.market.yandex.ru/my/favorites",
                                            @"https://m.market.yandex.ru/my/orders",
                                            @"https://m.market.yandex.ru/my",
                                            @"https://passport.yandex.ru/auth?retpath=https%3A%2F%2Fmarket.yandex.ru",
                                            @"https://m.market.yandex.ru/cart",
                                            @"https://m.market.yandex.ru/search?text={query}",
                                            @[ @"market.yandex.ru", @"yandex.ru", @"yandex.net", @"yastatic.net" ]);

        stores = @[ ozon, wildberries, yandexMarket ];
    });
    return stores;
}

+ (nullable MHStore *)storeWithIdentifier:(NSString *)identifier {
    if (identifier.length == 0) {
        return nil;
    }
    for (MHStore *store in [self allStores]) {
        if ([store.identifier isEqualToString:identifier]) {
            return store;
        }
    }
    return nil;
}

@end
