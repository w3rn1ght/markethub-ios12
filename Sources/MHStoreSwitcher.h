#import <UIKit/UIKit.h>

#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

/// Переключатель Ozon / WB / Маркет в заголовке экрана.
@interface MHStoreSwitcher : UIView

@property (nonatomic, copy, nullable) void (^onStoreChanged)(MHStore *store);
@property (nonatomic, strong, readonly) MHStore *selectedStore;

- (instancetype)initWithStore:(MHStore *)store;
- (void)selectStore:(MHStore *)store animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
