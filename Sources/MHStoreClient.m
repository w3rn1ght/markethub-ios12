#import "MHStoreClient.h"

#import "MHDiagnostics.h"
#import "MHTheme.h"

#import <UIKit/UIKit.h>

static NSString *const MHStoreClientErrorDomain = @"MHStoreClient";
static const NSTimeInterval MHStoreClientRequestTimeout = 14.0;
static const NSTimeInterval MHStoreClientPageTimeout = 20.0;

static NSError *MHError(NSString *message, NSInteger code) {
    return [NSError errorWithDomain:MHStoreClientErrorDomain
                               code:code
                           userInfo:@{ NSLocalizedDescriptionKey: message ?: @"Ошибка сети" }];
}

static NSString *MHStringValue(id value) {
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return nil;
}

/// Экранирует строку как JS-литерал. JSON-кодирование даёт готовые кавычки
/// и корректно переживает кириллицу, переводы строк и кавычки.
static NSString *MHJSStringLiteral(NSString *string) {
    NSString *value = string ?: @"";
    NSData *data = [NSJSONSerialization dataWithJSONObject:@[ value ] options:0 error:nil];
    NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"[\"\"]";
    if (json.length < 2) {
        return @"\"\"";
    }
    NSString *literal = [json substringWithRange:NSMakeRange(1, json.length - 2)];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2028" withString:@"\\u2028"];
    literal = [literal stringByReplacingOccurrencesOfString:@"\u2029" withString:@"\\u2029"];
    return literal;
}

static id MHParseJSONText(NSString *text) {
    if (![text isKindOfClass:[NSString class]] || text.length == 0) {
        return nil;
    }

    NSString *json = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([json hasPrefix:@"\uFEFF"]) {
        json = [json substringFromIndex:1];
    }
    for (NSString *prefix in @[ @"for(;;);", @")]}',", @"while(1);" ]) {
        if ([json hasPrefix:prefix]) {
            json = [json substringFromIndex:prefix.length];
            break;
        }
    }

    NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
    if (data) {
        id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (object) {
            return object;
        }
    }

    // Иногда перед JSON стоит служебный текст. Пробуем вырезать объект/массив.
    NSRange objectStart = [json rangeOfString:@"{"];
    NSRange arrayStart = [json rangeOfString:@"["];
    NSUInteger start = NSNotFound;
    if (objectStart.location != NSNotFound && arrayStart.location != NSNotFound) {
        start = MIN(objectStart.location, arrayStart.location);
    } else if (objectStart.location != NSNotFound) {
        start = objectStart.location;
    } else if (arrayStart.location != NSNotFound) {
        start = arrayStart.location;
    }
    if (start == NSNotFound) {
        return nil;
    }
    unichar open = [json characterAtIndex:start];
    unichar close = open == '{' ? '}' : ']';
    NSRange closeRange = [json rangeOfString:[NSString stringWithFormat:@"%C", close]
                                     options:NSBackwardsSearch];
    if (closeRange.location == NSNotFound || closeRange.location <= start) {
        return nil;
    }
    NSString *candidate = [json substringWithRange:NSMakeRange(start, closeRange.location - start + 1)];
    data = [candidate dataUsingEncoding:NSUTF8StringEncoding];
    return data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
}

@interface MHWeakScriptMessageHandler : NSObject <WKScriptMessageHandler>
@property (nonatomic, weak) id<WKScriptMessageHandler> target;
@end

@implementation MHWeakScriptMessageHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    [self.target userContentController:userContentController didReceiveScriptMessage:message];
}

@end

@interface MHJSPendingRequest : NSObject
@property (nonatomic, copy) MHStringCompletion completion;
@property (nonatomic, assign) BOOL finished;
@end

@implementation MHJSPendingRequest
@end

@interface MHPageRequest : NSObject
@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, copy, nullable) NSString *extractor;
@property (nonatomic, copy) MHStringCompletion completion;
@property (nonatomic, assign) BOOL expandProducts;
@end

@implementation MHPageRequest
@end

@interface MHStoreClient () <WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler>

@property (nonatomic, strong) MHStore *store;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) MHWeakScriptMessageHandler *messageProxy;
@property (nonatomic, copy) NSString *userAgent;

@property (nonatomic, assign) BOOL pageReady;
@property (nonatomic, assign) BOOL initialLoading;
@property (nonatomic, strong) NSMutableArray<void (^)(BOOL)> *readyBlocks;

@property (nonatomic, strong) NSMutableDictionary<NSString *, MHJSPendingRequest *> *pending;
@property (nonatomic, strong, nullable) MHPageRequest *pageRequest;

@property (nonatomic, strong) NSMutableArray<void (^)(void)> *operationQueue;
@property (nonatomic, assign) BOOL operationRunning;

+ (WKContentRuleList *)sharedImageBlockList;

@end

static WKContentRuleList *MHSharedImageBlockList = nil;

@implementation MHStoreClient

+ (void)prepareImageBlocking {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *json = @"[{\"trigger\":{\"url-filter\":\"^https?://\",\"resource-type\":[\"image\"]},"
                          "\"action\":{\"type\":\"block\"}}]";
        [[WKContentRuleListStore defaultStore] compileContentRuleListForIdentifier:@"MHBlockImages"
                                                         encodedContentRuleList:json
                                                               completionHandler:^(WKContentRuleList *ruleList, NSError *error) {
            if (ruleList) {
                MHSharedImageBlockList = ruleList;
            }
        }];
    });
}

+ (WKContentRuleList *)sharedImageBlockList {
    return MHSharedImageBlockList;
}

- (instancetype)initWithStore:(MHStore *)store {
    self = [super init];
    if (self) {
        _store = store;
        _userAgent = MHMobileSafariUserAgent();
        _readyBlocks = [NSMutableArray array];
        _pending = [NSMutableDictionary dictionary];
        _operationQueue = [NSMutableArray array];

        WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
        configuration.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
        configuration.preferences.javaScriptEnabled = YES;
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = YES;
        configuration.allowsInlineMediaPlayback = YES;

        MHWeakScriptMessageHandler *proxy = [[MHWeakScriptMessageHandler alloc] init];
        proxy.target = self;
        _messageProxy = proxy;
        [configuration.userContentController addScriptMessageHandler:proxy name:@"mhBridge"];

        // Картинки в скрытом браузере не нужны: их грузит нативный загрузчик.
        // Блокировка экономит память и не даёт старым устройствам падать.
        WKContentRuleList *imageBlockList = [MHStoreClient sharedImageBlockList];
        if (imageBlockList) {
            [configuration.userContentController addContentRuleList:imageBlockList];
        }

        WKWebView *webView = [[WKWebView alloc] initWithFrame:CGRectMake(-8, -8, 4, 4)
                                                configuration:configuration];
        webView.navigationDelegate = self;
        webView.UIDelegate = self;
        webView.customUserAgent = _userAgent;
        webView.allowsBackForwardNavigationGestures = NO;
        webView.userInteractionEnabled = NO;
        webView.alpha = 0.01;
        webView.opaque = NO;
        webView.backgroundColor = [UIColor clearColor];
        webView.scrollView.backgroundColor = [UIColor clearColor];
        _webView = webView;
    }
    return self;
}

- (void)dealloc {
    _webView.navigationDelegate = nil;
    _webView.UIDelegate = nil;
    [_webView stopLoading];
    [_webView removeFromSuperview];
}

#pragma mark - Очередь

/// Один WKWebView не любит параллельные навигации, поэтому все операции
/// магазина идут строго по очереди: prepare -> fetch/navigate -> готово.
- (void)enqueueOperation:(void (^)(void))operation {
    [self.operationQueue addObject:[operation copy]];
    [self runNextOperation];
}

- (void)runNextOperation {
    if (self.operationRunning || self.operationQueue.count == 0) {
        return;
    }
    self.operationRunning = YES;
    void (^operation)(void) = self.operationQueue.firstObject;
    [self.operationQueue removeObjectAtIndex:0];
    operation();
}

- (void)finishOperation {
    self.operationRunning = NO;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self runNextOperation];
    });
}

#pragma mark - Подготовка

- (void)attachToWindowIfNeeded {
    if (self.webView.superview) {
        return;
    }
    UIWindow *window = [UIApplication sharedApplication].keyWindow;
    if (!window) {
        for (UIWindow *candidate in [UIApplication sharedApplication].windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
                break;
            }
        }
    }
    if (window) {
        // Полноразмерный, но прозрачный и некликабельный web view: так сайт
        // считает, что открыт в обычном браузере, и не сворачивает рендеринг.
        self.webView.frame = window.bounds;
        [window insertSubview:self.webView atIndex:0];
        MHLog(@"%@ webview attached", self.store.identifier);
    }
}

- (void)prepareWithCompletion:(void (^)(BOOL ok))completion {
    if (self.pageReady) {
        completion(YES);
        return;
    }
    [self.readyBlocks addObject:[completion copy]];
    if (self.initialLoading) {
        return;
    }

    self.initialLoading = YES;
    [self attachToWindowIfNeeded];

    NSURL *url = [NSURL URLWithString:self.store.homeURLString];
    if (!url) {
        [self finishInitialLoadWithOK:NO error:MHError(@"Некорректный адрес магазина", 1)];
        return;
    }
    NSURLRequest *request = [NSURLRequest requestWithURL:url
                                             cachePolicy:NSURLRequestUseProtocolCachePolicy
                                         timeoutInterval:MHStoreClientRequestTimeout];
    [self.webView loadRequest:request];
}

- (void)finishInitialLoadWithOK:(BOOL)ok error:(nullable NSError *)error {
    self.initialLoading = NO;
    if (ok) {
        self.pageReady = YES;
    }
    NSArray<void (^)(BOOL)> *blocks = [self.readyBlocks copy];
    [self.readyBlocks removeAllObjects];
    for (void (^block)(BOOL) in blocks) {
        block(ok);
    }
    if (!ok && error) {
        NSLog(@"[MarketHub] %@: не удалось открыть сайт: %@", self.store.name, error.localizedDescription);
    }
}

#pragma mark - Запросы

- (void)fetchTextFromURLString:(NSString *)urlString completion:(MHStringCompletion)completion {
    [self enqueueOperation:^{
        [self performFetchTextFromURLString:urlString completion:completion];
    }];
}

- (void)performFetchTextFromURLString:(NSString *)urlString completion:(MHStringCompletion)completion {
    if (urlString.length == 0) {
        completion(nil, MHError(@"Пустой адрес запроса", 2));
        [self finishOperation];
        return;
    }

    [self prepareWithCompletion:^(BOOL ok) {
        if (!ok) {
            completion(nil, MHError(@"Не удалось открыть сайт магазина", 3));
            [self finishOperation];
            return;
        }

        NSString *requestID = [NSUUID UUID].UUIDString;
        MHJSPendingRequest *pending = [[MHJSPendingRequest alloc] init];
        pending.completion = completion;
        self.pending[requestID] = pending;

        NSString *script = [NSString stringWithFormat:
            @"(function(){var id=%@;var raw=%@;"
            @"try{var u=new URL(raw,location.href);var parts=location.hostname.split('.');"
            @"var base=parts.slice(-2).join('.');"
            @"if(u.hostname===location.hostname||(base.length>0&&u.hostname.slice(-base.length)===base)){"
            @"u.protocol=location.protocol;u.host=location.host;raw=u.href;}}catch(e){}"
            @"fetch(raw,{credentials:'include',cache:'no-store',"
            @"headers:{'Accept':'application/json, text/plain, */*',"
            @"'Accept-Language':'ru-RU,ru;q=0.9'}}).then(function(r){return r.text().then(function(t){"
            @"window.webkit.messageHandlers.mhBridge.postMessage({id:id,status:r.status,body:t});});})"
            @".catch(function(e){window.webkit.messageHandlers.mhBridge.postMessage("
            @"{id:id,error:String(e)});});})();",
            MHJSStringLiteral(requestID), MHJSStringLiteral(urlString)];

        [self.webView evaluateJavaScript:script completionHandler:^(id result, NSError *error) {
            if (error) {
                [self finishPending:requestID body:nil status:0 error:error];
            }
        }];

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(MHStoreClientRequestTimeout * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [self finishPending:requestID body:nil status:0
                          error:MHError(@"Магазин не ответил вовремя", 4)];
        });
    }];
}

- (void)fetchJSONFromURLString:(NSString *)urlString completion:(MHJSONCompletion)completion {
    [self fetchTextFromURLString:urlString completion:^(NSString *text, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        id object = MHParseJSONText(text);
        if (!object) {
            NSString *preview = text.length > 120 ? [text substringToIndex:120] : text;
            completion(nil, MHError([NSString stringWithFormat:@"Ответ не похож на JSON: %@", preview], 5));
            return;
        }
        completion(object, nil);
    }];
}

- (void)finishPending:(NSString *)requestID
                 body:(nullable NSString *)body
               status:(NSInteger)status
                error:(nullable NSError *)error {
    MHJSPendingRequest *pending = self.pending[requestID];
    if (!pending || pending.finished) {
        return;
    }
    pending.finished = YES;
    [self.pending removeObjectForKey:requestID];

    if (error) {
        pending.completion(nil, error);
        [self finishOperation];
        return;
    }
    if (status >= 400) {
        pending.completion(nil, MHError([NSString stringWithFormat:@"Магазин ответил кодом %ld", (long)status], status));
        [self finishOperation];
        return;
    }
    pending.completion(body ?: @"", nil);
    [self finishOperation];
}

#pragma mark - Страницы и JS

- (void)loadPageURLString:(NSString *)urlString
               completion:(MHStringCompletion)completion {
    [self loadPageURLString:urlString
            extractorScript:@"document.documentElement.outerHTML"
                 completion:completion];
}

- (void)loadPageURLString:(NSString *)urlString
          extractorScript:(NSString *)script
               completion:(MHStringCompletion)completion {
    [self enqueueOperation:^{
        [self performLoadPageURLString:urlString extractorScript:script expandProducts:NO completion:completion];
    }];
}

- (void)loadProductsPageURLString:(NSString *)urlString
                  extractorScript:(NSString *)script
                       completion:(MHStringCompletion)completion {
    [self enqueueOperation:^{
        [self performLoadPageURLString:urlString extractorScript:script expandProducts:YES completion:completion];
    }];
}

- (void)performLoadPageURLString:(NSString *)urlString
                 extractorScript:(NSString *)script
                  expandProducts:(BOOL)expandProducts
                      completion:(MHStringCompletion)completion {
    if (urlString.length == 0) {
        completion(nil, MHError(@"Пустой адрес страницы", 6));
        [self finishOperation];
        return;
    }

    // Открываем страницу напрямую, без предварительной загрузки главной:
    // навигация использует настоящий браузерный стек и не боится CORS.
    MHLog(@"%@ load page %@", self.store.identifier, urlString);
    [self attachToWindowIfNeeded];

    dispatch_async(dispatch_get_main_queue(), ^{
        MHPageRequest *request = [[MHPageRequest alloc] init];
        request.urlString = urlString;
        request.extractor = script;
        request.completion = completion;
        request.expandProducts = expandProducts;
        self.pageRequest = request;
        self.pageReady = NO;

        NSURL *url = [NSURL URLWithString:urlString];
        if (!url) {
            self.pageRequest = nil;
            completion(nil, MHError(@"Некорректный адрес страницы", 8));
            [self finishOperation];
            return;
        }
        NSURLRequest *urlRequest = [NSURLRequest requestWithURL:url
                                                    cachePolicy:NSURLRequestUseProtocolCachePolicy
                                                timeoutInterval:MHStoreClientPageTimeout];
        [self.webView loadRequest:urlRequest];

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(MHStoreClientPageTimeout * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            if (self.pageRequest == request) {
                self.pageRequest = nil;
                MHLog(@"%@ page timeout %@", self.store.identifier, urlString);
                request.completion(nil, MHError(@"Страница магазина не загрузилась вовремя", 9));
                [self finishOperation];
            }
        });
    });
}

- (void)evaluateExtractorForRequest:(MHPageRequest *)request {
    if (self.pageRequest == request) {
        self.pageRequest = nil;
    }
    NSString *script = request.extractor.length > 0 ? request.extractor : @"document.documentElement.outerHTML";
    [self.webView evaluateJavaScript:script completionHandler:^(id result, NSError *error) {
        if (error) {
            request.completion(nil, error);
        } else {
            request.completion([self stringFromJavaScriptResult:result], nil);
        }
        [self finishOperation];
    }];
}

/// Прокручивает страницу, чтобы подгрузились ленивые карточки бесконечной
/// ленты, затем один раз запускает экстрактор.
- (void)expandPageThenExtract:(MHPageRequest *)request steps:(NSInteger)steps {
    if (steps <= 0) {
        [self evaluateExtractorForRequest:request];
        return;
    }
    NSString *scroll = @"(function(){var h=Math.max(document.body.scrollHeight,document.documentElement.scrollHeight);"
                        "window.scrollTo(0,h);return h;})()";
    __weak typeof(self) weakSelf = self;
    [self.webView evaluateJavaScript:scroll completionHandler:^(id result, NSError *error) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.4 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            [strongSelf expandPageThenExtract:request steps:steps - 1];
        });
    }];
}

- (void)loadTextFromURLString:(NSString *)urlString completion:(MHStringCompletion)completion {
    NSString *script = @"(function(){try{var t=document.body?document.body.innerText:'';"
                        "if(!t){t=document.documentElement?document.documentElement.textContent:'';}"
                        "return t||'';}catch(e){return '';}})()";
    [self loadPageURLString:urlString extractorScript:script completion:completion];
}

- (void)loadJSONFromURLString:(NSString *)urlString completion:(MHJSONCompletion)completion {
    [self loadTextFromURLString:urlString completion:^(NSString *text, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        id object = MHParseJSONText(text);
        if (!object) {
            completion(nil, MHError(@"Ответ магазина не является JSON", 12));
            return;
        }
        completion(object, nil);
    }];
}

- (void)evaluateJavaScript:(NSString *)script completion:(MHStringCompletion)completion {
    [self enqueueOperation:^{
        [self prepareWithCompletion:^(BOOL ok) {
            if (!ok) {
                completion(nil, MHError(@"Не удалось открыть сайт магазина", 10));
                [self finishOperation];
                return;
            }
            [self.webView evaluateJavaScript:script completionHandler:^(id result, NSError *error) {
                if (error) {
                    completion(nil, error);
                } else if ([result isKindOfClass:[NSString class]]) {
                    completion((NSString *)result, nil);
                } else if (result && result != [NSNull null]) {
                    completion([result description], nil);
                } else {
                    completion(@"", nil);
                }
                [self finishOperation];
            }];
        }];
    }];
}

- (NSString *)stringFromJavaScriptResult:(id)result {
    if ([result isKindOfClass:[NSString class]]) {
        return (NSString *)result;
    }
    if (result && result != [NSNull null]) {
        return [result description];
    }
    return @"";
}

#pragma mark - Очистка

- (void)clearDataWithCompletion:(void (^)(void))completion {
    [self enqueueOperation:^{
        WKWebsiteDataStore *dataStore = [WKWebsiteDataStore defaultDataStore];
        NSSet<NSString *> *types = [WKWebsiteDataStore allWebsiteDataTypes];
        __weak typeof(self) weakSelf = self;

        [dataStore fetchDataRecordsOfTypes:types completionHandler:^(NSArray<WKWebsiteDataRecord *> *records) {
            NSMutableArray<WKWebsiteDataRecord *> *matching = [NSMutableArray array];
            for (WKWebsiteDataRecord *record in records) {
                if ([weakSelf.store ownsHost:record.displayName]) {
                    [matching addObject:record];
                }
            }
            [dataStore removeDataOfTypes:types forDataRecords:matching completionHandler:^{
                [[NSURLCache sharedURLCache] removeAllCachedResponses];
                dispatch_async(dispatch_get_main_queue(), ^{
                    weakSelf.pageReady = NO;
                    if (completion) {
                        completion();
                    }
                    [weakSelf finishOperation];
                });
            }];
        }];
    }];
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    if (self.initialLoading) {
        [self finishInitialLoadWithOK:YES error:nil];
        return;
    }

    if (self.pageRequest) {
        MHPageRequest *request = self.pageRequest;
        self.pageRequest = nil;
        self.pageReady = YES;
        MHLog(@"%@ page finished %@", self.store.identifier, request.urlString);
        __weak typeof(self) weakSelf = self;
        // Даём одностраничным приложениям время отрисовать карточки.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (request.expandProducts) {
                [strongSelf expandPageThenExtract:request steps:4];
            } else {
                [strongSelf evaluateExtractorForRequest:request];
            }
        });
        return;
    }

    self.pageReady = YES;
}

- (void)webView:(WKWebView *)webView
    didFailProvisionalNavigation:(WKNavigation *)navigation
                       withError:(NSError *)error {
    [self handleNavigationFailure:error];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self handleNavigationFailure:error];
}

- (void)handleNavigationFailure:(NSError *)error {
    if (error.code == NSURLErrorCancelled) {
        return;
    }
    MHLog(@"%@ nav fail: %@", self.store.identifier, error.localizedDescription);
    if (self.initialLoading) {
        [self finishInitialLoadWithOK:NO error:error];
        return;
    }
    if (self.pageRequest) {
        MHPageRequest *request = self.pageRequest;
        self.pageRequest = nil;
        request.completion(nil, error);
        [self finishOperation];
    }
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    self.pageReady = NO;
    [webView reload];
}

- (void)webView:(WKWebView *)webView
    decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    if (!url) {
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }
    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"http"] || [scheme isEqualToString:@"https"] ||
        [scheme isEqualToString:@"about"] || [scheme isEqualToString:@"data"] ||
        [scheme isEqualToString:@"blob"]) {
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }
    decisionHandler(WKNavigationActionPolicyCancel);
}

#pragma mark - WKUIDelegate

- (nullable WKWebView *)webView:(WKWebView *)webView
    createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
               forNavigationAction:(WKNavigationAction *)navigationAction
                    windowFeatures:(WKWindowFeatures *)windowFeatures {
    if (!navigationAction.targetFrame.isMainFrame) {
        [webView loadRequest:navigationAction.request];
    }
    return nil;
}

#pragma mark - WKScriptMessageHandler

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if (![message.name isEqualToString:@"mhBridge"]) {
        return;
    }
    if (![message.body isKindOfClass:[NSDictionary class]]) {
        return;
    }
    NSDictionary *body = (NSDictionary *)message.body;
    NSString *requestID = MHStringValue(body[@"id"]);
    if (requestID.length == 0) {
        return;
    }

    NSString *errorText = MHStringValue(body[@"error"]);
    if (errorText.length > 0) {
        [self finishPending:requestID body:nil status:0 error:MHError(errorText, 11)];
        return;
    }

    NSInteger status = [body[@"status"] integerValue];
    NSString *text = MHStringValue(body[@"body"]);
    [self finishPending:requestID body:text status:status error:nil];
}

@end
