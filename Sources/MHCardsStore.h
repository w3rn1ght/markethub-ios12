#import "MHBarcode.h"

NS_ASSUME_NONNULL_BEGIN

@interface MHCard : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *storeIdentifier;
@property (nonatomic, copy, readonly) NSString *number;
@property (nonatomic, assign, readonly) MHBarcodeFormat format;
@property (nonatomic, strong, readonly) NSDate *createdAt;

+ (instancetype)cardWithStoreIdentifier:(NSString *)storeIdentifier
                                 number:(NSString *)number
                                 format:(MHBarcodeFormat)format;

- (NSDictionary<NSString *, id> *)dictionaryRepresentation;
+ (nullable instancetype)cardWithDictionary:(NSDictionary<NSString *, id> *)dictionary;

@end

extern NSString * const MHCardsStoreDidChangeNotification;

@interface MHCardsStore : NSObject

+ (instancetype)sharedStore;

@property (nonatomic, copy, readonly) NSArray<MHCard *> *cards;

- (NSArray<MHCard *> *)cardsForStoreIdentifier:(nullable NSString *)storeIdentifier;
- (void)addCard:(MHCard *)card;
- (void)removeCard:(MHCard *)card;

@end

NS_ASSUME_NONNULL_END
