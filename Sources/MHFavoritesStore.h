#import <Foundation/Foundation.h>

#import "MHModels.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString * const MHFavoritesStoreDidChangeNotification;

/// Локальное избранное. Оно не зависит от входа в аккаунт: сердце на карточке
/// работает всегда, а избранное самого магазина открывается отдельной кнопкой.
@interface MHFavoritesStore : NSObject

+ (instancetype)sharedStore;

@property (nonatomic, copy, readonly) NSArray<MHProduct *> *products;

- (NSArray<MHProduct *> *)productsForStoreIdentifier:(nullable NSString *)storeIdentifier;
- (BOOL)isFavoriteProduct:(MHProduct *)product;
- (void)toggleProduct:(MHProduct *)product;
- (void)removeProduct:(MHProduct *)product;

@end

NS_ASSUME_NONNULL_END
