#import "MHStoreViewController.h"

NS_ASSUME_NONNULL_BEGIN

/// Карточка товара: галерея, цена, рейтинг, характеристики, описание и
/// кнопки «купить на сайте», «в избранное» и «поделиться».
@interface MHProductViewController : MHStoreViewController

- (instancetype)initWithProduct:(MHProduct *)product;

@end

NS_ASSUME_NONNULL_END
