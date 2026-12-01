#import <UIKit/UIKit.h>

@class MHStore;

NS_ASSUME_NONNULL_BEGIN

/// Встроенный браузер одного магазина: страница магазина, быстрые переходы по
/// разделам, поиск, прогресс загрузки и кнопка показа карты лояльности.
@interface MHWebViewController : UIViewController

- (instancetype)initWithStore:(MHStore *)store;

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;

/// Перезагружает страницу, если она уже была открыта. Нужен после очистки кук.
- (void)reloadContent;

/// Открывает конкретную страницу магазина вместо главной. Можно вызывать до
/// загрузки экрана: адрес запомнится и откроется в viewDidLoad.
- (void)loadURLString:(NSString *)urlString;

@end

NS_ASSUME_NONNULL_END
