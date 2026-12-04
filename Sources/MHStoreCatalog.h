#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Один магазин: адреса разделов, брендовый цвет и домены для очистки кук.
///
/// Адреса разделов взяты из мобильных версий сайтов и могут меняться самими
/// магазинами. Если кнопка быстрого перехода открывает 404 — поправьте строку
/// в MHStoreCatalog.m, остальной код трогать не нужно.
@interface MHStore : NSObject

@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, copy, readonly) NSString *shortName;
@property (nonatomic, copy, readonly) NSString *badgeLetter;
@property (nonatomic, strong, readonly) UIColor *tintColor;
@property (nonatomic, strong, readonly) UIColor *badgeTextColor;

@property (nonatomic, copy, readonly) NSString *homeURLString;
@property (nonatomic, copy, readonly) NSString *catalogURLString;
@property (nonatomic, copy, readonly) NSString *favoritesURLString;
@property (nonatomic, copy, readonly) NSString *ordersURLString;
@property (nonatomic, copy, readonly) NSString *profileURLString;
/// Адрес страницы входа. Открывается во встроенном браузере при нажатии «Войти».
@property (nonatomic, copy, readonly) NSString *loginURLString;
@property (nonatomic, copy, readonly) NSString *cartURLString;
/// Шаблон поиска, в котором {query} заменяется на запрос пользователя.
@property (nonatomic, copy, readonly) NSString *searchURLTemplate;

@property (nonatomic, copy, readonly) NSArray<NSString *> *cookieDomains;

- (nullable NSURL *)searchURLForQuery:(NSString *)query;
- (BOOL)ownsHost:(nullable NSString *)host;

@end

@interface MHStoreCatalog : NSObject

+ (NSArray<MHStore *> *)allStores;
+ (nullable MHStore *)storeWithIdentifier:(NSString *)identifier;

@end

NS_ASSUME_NONNULL_END
