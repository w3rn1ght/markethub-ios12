#import <Foundation/Foundation.h>
#import <WebKit/WebKit.h>

#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^MHJSONCompletion)(id _Nullable result, NSError * _Nullable error);
typedef void (^MHStringCompletion)(NSString * _Nullable result, NSError * _Nullable error);

/// Невидимый WKWebView одного магазина. Он держит куки и сессию, а запросы
/// выполняет через fetch() со страницы магазина: так работают и relative-URL
/// внутренних API, и CORS, и авторизация — всё в одном источнике.
@interface MHStoreClient : NSObject

@property (nonatomic, strong, readonly) MHStore *store;
@property (nonatomic, strong, readonly) WKWebView *webView;
@property (nonatomic, copy, readonly) NSString *userAgent;

- (instancetype)initWithStore:(MHStore *)store;

/// Заранее компилирует правило блокировки картинок в скрытом браузере.
+ (void)prepareImageBlocking;

/// Загружает главную магазина, чтобы у fetch() был правильный origin.
- (void)prepareWithCompletion:(void (^)(BOOL ok))completion;

/// GET и разбор JSON. Возвращает NSDictionary/NSArray.
- (void)fetchJSONFromURLString:(NSString *)urlString completion:(MHJSONCompletion)completion;

/// GET и текст ответа (HTML, JSON-строка, что угодно).
- (void)fetchTextFromURLString:(NSString *)urlString completion:(MHStringCompletion)completion;

/// Открывает URL как обычную страницу (без fetch и CORS) и возвращает текст
/// документа. Подходит для JSON-эндпоинтов: WebKit покажет ответ, а мы прочитаем его.
- (void)loadTextFromURLString:(NSString *)urlString completion:(MHStringCompletion)completion;

/// Открывает URL и разбирает ответ как JSON (для JSON-эндпоинтов магазинов).
- (void)loadJSONFromURLString:(NSString *)urlString completion:(MHJSONCompletion)completion;

/// Переходит на страницу и выполняет на ней JS-экстрактор. Экстрактор должен
/// вернуть строку (обычно JSON.stringify). Результат приходит в completion.
- (void)loadPageURLString:(NSString *)urlString
          extractorScript:(NSString *)script
               completion:(MHStringCompletion)completion;

/// Как loadPageURLString:, но перед разбором прокручивает страницу, чтобы
/// подгрузились карточки бесконечной ленты. Для каталога и поиска.
- (void)loadProductsPageURLString:(NSString *)urlString
                  extractorScript:(NSString *)script
                       completion:(MHStringCompletion)completion;

/// Переходит на страницу и отдаёт outerHTML.
- (void)loadPageURLString:(NSString *)urlString completion:(MHStringCompletion)completion;

- (void)evaluateJavaScript:(NSString *)script completion:(MHStringCompletion)completion;

- (void)clearDataWithCompletion:(void (^)(void))completion;

@end

NS_ASSUME_NONNULL_END
