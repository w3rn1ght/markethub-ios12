#import "MHCardsStore.h"

NSString * const MHCardsStoreDidChangeNotification = @"MHCardsStoreDidChangeNotification";

@interface MHCard ()
@property (nonatomic, copy, readwrite) NSString *identifier;
@property (nonatomic, copy, readwrite) NSString *storeIdentifier;
@property (nonatomic, copy, readwrite) NSString *number;
@property (nonatomic, assign, readwrite) MHBarcodeFormat format;
@property (nonatomic, strong, readwrite) NSDate *createdAt;
@end

@implementation MHCard

+ (instancetype)cardWithStoreIdentifier:(NSString *)storeIdentifier
                                 number:(NSString *)number
                                 format:(MHBarcodeFormat)format {
    MHCard *card = [[MHCard alloc] init];
    card.identifier = [[NSUUID UUID] UUIDString];
    card.storeIdentifier = storeIdentifier;
    card.number = [number stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    card.format = format;
    card.createdAt = [NSDate date];
    return card;
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation {
    return @{
        @"id": self.identifier,
        @"store": self.storeIdentifier,
        @"number": self.number,
        @"format": MHBarcodeFormatIdentifier(self.format),
        @"createdAt": @([self.createdAt timeIntervalSince1970]),
    };
}

+ (nullable instancetype)cardWithDictionary:(NSDictionary<NSString *, id> *)dictionary {
    NSString *identifier = dictionary[@"id"];
    NSString *storeIdentifier = dictionary[@"store"];
    NSString *number = dictionary[@"number"];
    NSString *formatIdentifier = dictionary[@"format"];
    NSNumber *createdAt = dictionary[@"createdAt"];

    if (![identifier isKindOfClass:[NSString class]] ||
        ![storeIdentifier isKindOfClass:[NSString class]] ||
        ![number isKindOfClass:[NSString class]] ||
        number.length == 0) {
        return nil;
    }

    MHCard *card = [[MHCard alloc] init];
    card.identifier = identifier;
    card.storeIdentifier = storeIdentifier;
    card.number = number;
    card.format = [formatIdentifier isKindOfClass:[NSString class]]
        ? MHBarcodeFormatFromIdentifier(formatIdentifier)
        : MHBarcodeFormatCode128;
    card.createdAt = [createdAt isKindOfClass:[NSNumber class]]
        ? [NSDate dateWithTimeIntervalSince1970:createdAt.doubleValue]
        : [NSDate date];
    return card;
}

@end

@interface MHCardsStore ()
@property (nonatomic, copy, readwrite) NSArray<MHCard *> *cards;
@property (nonatomic, copy) NSString *storagePath;
@end

@implementation MHCardsStore

+ (instancetype)sharedStore {
    static MHCardsStore *store;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        store = [[MHCardsStore alloc] init];
    });
    return store;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _cards = @[];
        [self prepareStorage];
        [self loadCards];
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
    self.storagePath = [directory stringByAppendingPathComponent:@"cards.json"];
}

- (void)loadCards {
    NSData *data = [NSData dataWithContentsOfFile:self.storagePath];
    if (data.length == 0) {
        return;
    }
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:[NSArray class]]) {
        return;
    }

    NSMutableArray<MHCard *> *loaded = [NSMutableArray array];
    for (id item in (NSArray *)json) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        MHCard *card = [MHCard cardWithDictionary:item];
        if (card) {
            [loaded addObject:card];
        }
    }
    self.cards = [self sortedCards:loaded];
}

- (void)saveCards {
    NSMutableArray<NSDictionary<NSString *, id> *> *payload = [NSMutableArray array];
    for (MHCard *card in self.cards) {
        [payload addObject:[card dictionaryRepresentation]];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
    if (data) {
        [data writeToFile:self.storagePath atomically:YES];
    }
}

- (NSArray<MHCard *> *)sortedCards:(NSArray<MHCard *> *)cards {
    return [cards sortedArrayUsingComparator:^NSComparisonResult(MHCard *lhs, MHCard *rhs) {
        return [lhs.createdAt compare:rhs.createdAt];
    }];
}

- (NSArray<MHCard *> *)cardsForStoreIdentifier:(nullable NSString *)storeIdentifier {
    if (storeIdentifier.length == 0) {
        return self.cards;
    }
    NSMutableArray<MHCard *> *filtered = [NSMutableArray array];
    for (MHCard *card in self.cards) {
        if ([card.storeIdentifier isEqualToString:storeIdentifier]) {
            [filtered addObject:card];
        }
    }
    return filtered;
}

- (void)addCard:(MHCard *)card {
    if (!card) {
        return;
    }
    NSMutableArray<MHCard *> *updated = [self.cards mutableCopy];
    [updated addObject:card];
    self.cards = [self sortedCards:updated];
    [self saveCards];
    [[NSNotificationCenter defaultCenter] postNotificationName:MHCardsStoreDidChangeNotification object:self];
}

- (void)removeCard:(MHCard *)card {
    if (!card) {
        return;
    }
    NSMutableArray<MHCard *> *updated = [NSMutableArray array];
    for (MHCard *item in self.cards) {
        if (![item.identifier isEqualToString:card.identifier]) {
            [updated addObject:item];
        }
    }
    if (updated.count == self.cards.count) {
        return;
    }
    self.cards = updated;
    [self saveCards];
    [[NSNotificationCenter defaultCenter] postNotificationName:MHCardsStoreDidChangeNotification object:self];
}

@end
