#import <UIKit/UIKit.h>

#import "MHModels.h"
#import "MHStoreAdapter.h"
#import "MHStoreCatalog.h"
#import "MHStoreSwitcher.h"

NS_ASSUME_NONNULL_BEGIN

/// База для экранов с переключателем магазина. Держит общий заголовок,
/// подписку на смену магазина и переходы в веб-режим для входа/оплаты.
@interface MHStoreViewController : UIViewController

@property (nonatomic, strong, readonly) MHStoreSwitcher *storeSwitcher;

- (void)installStoreSwitcher;

/// Вызывается после смены магазина. Переопределите, чтобы перезагрузить данные.
- (void)storeDidChange;

- (MHStore *)store;
- (id<MHStoreAdapter>)adapter;

- (void)openProduct:(MHProduct *)product;
- (void)presentStoreWeb:(nullable NSString *)urlString title:(nullable NSString *)title;
- (void)presentAuth;
- (void)showMessage:(NSString *)message title:(nullable NSString *)title;

@end

NS_ASSUME_NONNULL_END
