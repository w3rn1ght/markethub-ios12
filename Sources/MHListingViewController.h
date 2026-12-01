#import "MHStoreViewController.h"

NS_ASSUME_NONNULL_BEGIN

/// Список товаров: поиск, категория или готовый набор. Внутри — сетка 2×N,
/// сортировка по цене/рейтингу и понятные состояния загрузки и ошибки.
@interface MHListingViewController : MHStoreViewController

- (instancetype)initWithQuery:(nullable NSString *)query title:(nullable NSString *)title;
- (instancetype)initWithCategory:(MHCategory *)category;
- (instancetype)initWithProducts:(NSArray<MHProduct *> *)products title:(NSString *)title;

@end

NS_ASSUME_NONNULL_END
