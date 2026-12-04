#import <UIKit/UIKit.h>

#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

/// Кастомный экран входа: номер телефона, код из СМС или пароль. Поля
/// заполняются в настоящей странице входа магазина автоматически, а куки
/// остаются в общем хранилище WebKit.
@interface MHLoginViewController : UIViewController

- (instancetype)initWithStore:(MHStore *)store;

@end

NS_ASSUME_NONNULL_END
