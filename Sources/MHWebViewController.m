#import "MHWebViewController.h"

#import "MHBarcode.h"
#import "MHCardsViewController.h"
#import "MHStoreCatalog.h"
#import "MHTheme.h"

#import <WebKit/WebKit.h>

/// Мобильный Safari UA: некоторые сайты показывают «обновите браузер», если видят
/// голый WKWebView-агент. Версия берётся из системы, чтобы не врать про iOS.
static NSString *MHMobileSafariUserAgent(void) {
    NSString *systemVersion = [[UIDevice currentDevice] systemVersion];
    NSString *underscored = [systemVersion stringByReplacingOccurrencesOfString:@"." withString:@"_"];
    NSString *major = [[systemVersion componentsSeparatedByString:@"."] firstObject] ?: @"12";
    return [NSString stringWithFormat:
            @"Mozilla/5.0 (iPhone; CPU iPhone OS %@ like Mac OS X) "
            @"AppleWebKit/605.1.15 (KHTML, like Gecko) Version/%@ Mobile/15E148 Safari/604.1",
            underscored, major];
}

static UIButton *MHChromeButton(NSString *title, id target, SEL action);

@interface MHWebViewController () <WKNavigationDelegate, WKUIDelegate>

@property (nonatomic, strong) MHStore *store;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) UIProgressView *progressView;
@property (nonatomic, strong) UIScrollView *quickScroll;
@property (nonatomic, strong) UIStackView *quickStack;
@property (nonatomic, strong) UIView *bottomBar;
@property (nonatomic, strong) UIButton *backButton;
@property (nonatomic, strong) UIButton *forwardButton;
@property (nonatomic, strong) UIRefreshControl *refreshControl;
@property (nonatomic, assign) BOOL observingWebView;

@end

@implementation MHWebViewController

- (instancetype)initWithStore:(MHStore *)store {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _store = store;
        self.title = store.name;
    }
    return self;
}

- (void)dealloc {
    if (_observingWebView) {
        [_webView removeObserver:self forKeyPath:@"estimatedProgress"];
        [_webView removeObserver:self forKeyPath:@"canGoBack"];
        [_webView removeObserver:self forKeyPath:@"canGoForward"];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = MHColorBackground();
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;

    [self setupWebView];
    [self setupQuickBar];
    [self setupBottomBar];
    [self setupLayout];

    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"•••"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(showMenu)];

    [self openURLString:self.store.homeURLString];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.navigationController setNavigationBarHidden:NO animated:animated];
}

#pragma mark - UI

- (void)setupWebView {
    WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
    // defaultDataStore — постоянное хранилище: куки и сессии живут между запусками.
    configuration.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
    configuration.preferences.javaScriptEnabled = YES;
    configuration.preferences.javaScriptCanOpenWindowsAutomatically = YES;
    configuration.allowsInlineMediaPlayback = YES;

    WKWebView *webView = [[WKWebView alloc] initWithFrame:CGRectZero configuration:configuration];
    webView.translatesAutoresizingMaskIntoConstraints = NO;
    webView.navigationDelegate = self;
    webView.uiDelegate = self;
    webView.allowsBackForwardNavigationGestures = YES;
    webView.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    webView.scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    webView.customUserAgent = MHMobileSafariUserAgent();
    webView.opaque = YES;
    webView.backgroundColor = MHColorBackground();
    webView.scrollView.backgroundColor = MHColorBackground();

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(reload) forControlEvents:UIControlEventValueChanged];
    webView.scrollView.refreshControl = refresh;
    self.refreshControl = refresh;

    self.webView = webView;

    [webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:NULL];
    [webView addObserver:self forKeyPath:@"canGoBack" options:NSKeyValueObservingOptionNew context:NULL];
    [webView addObserver:self forKeyPath:@"canGoForward" options:NSKeyValueObservingOptionNew context:NULL];
    self.observingWebView = YES;

    UIProgressView *progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    progress.translatesAutoresizingMaskIntoConstraints = NO;
    progress.progressTintColor = self.store.tintColor;
    progress.trackTintColor = MHColorSeparator();
    progress.hidden = YES;
    self.progressView = progress;
}

- (void)setupQuickBar {
    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.alwaysBounceHorizontal = YES;

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 8.0;
    [scroll addSubview:stack];

    [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:12.0].active = YES;
    [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-12.0].active = YES;
    [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor].active = YES;
    [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor].active = YES;
    [stack.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor].active = YES;

    self.quickScroll = scroll;
    self.quickStack = stack;

    [self addQuickButton:@"Каталог" action:@selector(goCatalog) emphasized:NO];
    [self addQuickButton:@"Поиск" action:@selector(askSearch) emphasized:YES];
    [self addQuickButton:@"Избранное" action:@selector(goFavorites) emphasized:NO];
    [self addQuickButton:@"Заказы" action:@selector(goOrders) emphasized:NO];
    [self addQuickButton:@"Профиль" action:@selector(goProfile) emphasized:NO];
    [self addQuickButton:@"Главная" action:@selector(goHome) emphasized:NO];
}

- (UIButton *)addQuickButton:(NSString *)title action:(SEL)action emphasized:(BOOL)emphasized {
    UIButton *button = MHPillButton(title, self.store.tintColor, self, action);
    if (emphasized) {
        button.backgroundColor = self.store.tintColor;
        [button setTitleColor:self.store.badgeTextColor forState:UIControlStateNormal];
    }
    [self.quickStack addArrangedSubview:button];
    return button;
}

- (void)setupBottomBar {
    UIView *bar = [[UIView alloc] init];
    bar.translatesAutoresizingMaskIntoConstraints = NO;
    bar.backgroundColor = MHColorChrome();

    UIView *hairline = [[UIView alloc] init];
    hairline.translatesAutoresizingMaskIntoConstraints = NO;
    hairline.backgroundColor = MHColorSeparator();
    [bar addSubview:hairline];

    UIButton *back = MHChromeButton(@"‹", self, @selector(goBack));
    UIButton *forward = MHChromeButton(@"›", self, @selector(goForward));
    UIButton *reload = MHChromeButton(@"⟳", self, @selector(reload));
    back.enabled = NO;
    forward.enabled = NO;

    UIButton *barcode = MHPillButton(@"Код", self.store.tintColor, self, @selector(showCards));
    [barcode setImage:MHCardIcon(16.0) forState:UIControlStateNormal];
    barcode.tintColor = self.store.tintColor;
    barcode.titleEdgeInsets = UIEdgeInsetsMake(0, 5, 0, -5);
    barcode.imageEdgeInsets = UIEdgeInsetsMake(0, -5, 0, 5);

    [bar addSubview:back];
    [bar addSubview:forward];
    [bar addSubview:reload];
    [bar addSubview:barcode];

    [NSLayoutConstraint activateConstraints:@[
        [hairline.topAnchor constraintEqualToAnchor:bar.topAnchor],
        [hairline.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor],
        [hairline.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor],
        [hairline.heightAnchor constraintEqualToConstant:0.5],

        [back.leadingAnchor constraintEqualToAnchor:bar.leadingAnchor constant:4.0],
        [back.centerYAnchor constraintEqualToAnchor:bar.centerYAnchor],

        [forward.leadingAnchor constraintEqualToAnchor:back.trailingAnchor],
        [forward.centerYAnchor constraintEqualToAnchor:bar.centerYAnchor],

        [reload.leadingAnchor constraintEqualToAnchor:forward.trailingAnchor],
        [reload.centerYAnchor constraintEqualToAnchor:bar.centerYAnchor],

        [barcode.trailingAnchor constraintEqualToAnchor:bar.trailingAnchor constant:-12.0],
        [barcode.centerYAnchor constraintEqualToAnchor:bar.centerYAnchor],
    ]];

    self.bottomBar = bar;
    self.backButton = back;
    self.forwardButton = forward;
}

- (void)setupLayout {
    UIView *separator = [[UIView alloc] init];
    separator.translatesAutoresizingMaskIntoConstraints = NO;
    separator.backgroundColor = MHColorSeparator();

    [self.view addSubview:self.progressView];
    [self.view addSubview:self.quickScroll];
    [self.view addSubview:separator];
    [self.view addSubview:self.webView];
    [self.view addSubview:self.bottomBar];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    NSLayoutConstraint *progressHeight = [self.progressView.heightAnchor constraintEqualToConstant:2.0];
    progressHeight.priority = 999.0;

    [NSLayoutConstraint activateConstraints:@[
        [self.progressView.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [self.progressView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.progressView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        progressHeight,

        [self.quickScroll.topAnchor constraintEqualToAnchor:self.progressView.bottomAnchor],
        [self.quickScroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.quickScroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.quickScroll.heightAnchor constraintEqualToConstant:46.0],

        [separator.topAnchor constraintEqualToAnchor:self.quickScroll.bottomAnchor],
        [separator.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [separator.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [separator.heightAnchor constraintEqualToConstant:0.5],

        [self.webView.topAnchor constraintEqualToAnchor:separator.bottomAnchor],
        [self.webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.webView.bottomAnchor constraintEqualToAnchor:self.bottomBar.topAnchor],

        [self.bottomBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.bottomBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.bottomBar.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor],
        [self.bottomBar.heightAnchor constraintEqualToConstant:50.0],
    ]];
}

static UIButton *MHChromeButton(NSString *title, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:MHColorAccent() forState:UIControlStateNormal];
    [button setTitleColor:MHColorSeparator() forState:UIControlStateDisabled];
    button.titleLabel.font = MHFont(26.0, UIFontWeightRegular);
    button.contentEdgeInsets = UIEdgeInsetsMake(0, 12.0, 0, 12.0);
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

#pragma mark - Навигация

- (void)openURLString:(NSString *)string {
    if (string.length == 0) {
        return;
    }
    NSURL *url = [NSURL URLWithString:string];
    if (!url) {
        return;
    }
    [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
}

- (void)reloadContent {
    if (self.isViewLoaded) {
        [self.webView reload];
    }
}

- (void)goBack {
    if (self.webView.canGoBack) {
        [self.webView goBack];
    }
}

- (void)goForward {
    if (self.webView.canGoForward) {
        [self.webView goForward];
    }
}

- (void)reload {
    [self.webView reload];
}

- (void)goHome {
    [self openURLString:self.store.homeURLString];
}

- (void)goCatalog {
    [self openURLString:self.store.catalogURLString];
}

- (void)goFavorites {
    [self openURLString:self.store.favoritesURLString];
}

- (void)goOrders {
    [self openURLString:self.store.ordersURLString];
}

- (void)goProfile {
    [self openURLString:self.store.profileURLString];
}

- (void)askSearch {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Поиск на %@", self.store.name]
                                            message:nil
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"Что найти?";
        textField.returnKeyType = UIReturnKeySearch;
        textField.autocapitalizationType = UITextAutocapitalizationTypeNone;
        textField.autocorrectionType = UITextAutocorrectionTypeNo;
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];

    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Найти" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *text = weakAlert.textFields.firstObject.text ?: @"";
        NSURL *url = [weakSelf.store searchURLForQuery:text];
        if (url) {
            [weakSelf.webView loadRequest:[NSURLRequest requestWithURL:url]];
        }
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)showCards {
    MHCardsViewController *cards =
        [[MHCardsViewController alloc] initWithStoreIdentifier:self.store.identifier];
    [self.navigationController pushViewController:cards animated:YES];
}

- (void)showMenu {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:nil
                                            message:nil
                                     preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;

    [sheet addAction:[UIAlertAction actionWithTitle:@"Открыть в Safari" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSURL *url = weakSelf.webView.URL ?: [NSURL URLWithString:weakSelf.store.homeURLString];
        if (url) {
            [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
        }
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Обновить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf.webView reload];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Очистить данные сайта" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [weakSelf clearStoreData];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];

    sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)clearStoreData {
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
            dispatch_async(dispatch_get_main_queue(), ^{
                [weakSelf.webView reload];
            });
        }];
    }];
}

#pragma mark - KVO

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary<NSKeyValueChangeKey, id> *)change
                       context:(void *)context {
    if ([keyPath isEqualToString:@"estimatedProgress"]) {
        float progress = (float)self.webView.estimatedProgress;
        [self.progressView setProgress:progress animated:YES];
        self.progressView.hidden = progress >= 1.0;
    } else if ([keyPath isEqualToString:@"canGoBack"]) {
        self.backButton.enabled = self.webView.canGoBack;
    } else if ([keyPath isEqualToString:@"canGoForward"]) {
        self.forwardButton.enabled = self.webView.canGoForward;
    } else {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
    }
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView
    decidePolicyForNavigationAction:(WKNavigationAction *)navigationAction
                    decisionHandler:(void (^)(WKNavigationActionPolicy))decisionHandler {
    NSURL *url = navigationAction.request.URL;
    if (!url) {
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }

    NSString *scheme = url.scheme.lowercaseString;
    if ([scheme isEqualToString:@"http"] ||
        [scheme isEqualToString:@"https"] ||
        [scheme isEqualToString:@"about"] ||
        [scheme isEqualToString:@"data"] ||
        [scheme isEqualToString:@"blob"] ||
        [scheme isEqualToString:@"javascript"]) {
        decisionHandler(WKNavigationActionPolicyAllow);
        return;
    }

    // Магазины любят подсовывать ссылки на свой App Store-клиент — остаёмся в приложении.
    if ([scheme hasPrefix:@"itms"]) {
        decisionHandler(WKNavigationActionPolicyCancel);
        return;
    }

    decisionHandler(WKNavigationActionPolicyCancel);
    if ([[UIApplication sharedApplication] canOpenURL:url]) {
        [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)webView:(WKWebView *)webView didStartProvisionalNavigation:(WKNavigation *)navigation {
    self.progressView.hidden = NO;
    [self.progressView setProgress:0.0 animated:NO];
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self.refreshControl endRefreshing];
    [self.progressView setProgress:1.0 animated:NO];
    self.progressView.hidden = YES;
}

- (void)webView:(WKWebView *)webView
    didFailProvisionalNavigation:(WKNavigation *)navigation
                       withError:(NSError *)error {
    [self.refreshControl endRefreshing];
    self.progressView.hidden = YES;
    [self presentLoadError:error];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self.refreshControl endRefreshing];
    self.progressView.hidden = YES;
    [self presentLoadError:error];
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    [webView reload];
}

- (void)presentLoadError:(NSError *)error {
    if (error.code == NSURLErrorCancelled) {
        return;
    }
    if (!self.view.window || self.presentedViewController) {
        return;
    }

    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"Не удалось открыть страницу"
                                            message:error.localizedDescription
                                     preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Повторить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf.webView reload];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"На главную" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf openURLString:weakSelf.store.homeURLString];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - WKUIDelegate

- (nullable WKWebView *)webView:(WKWebView *)webView
    createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
               forNavigationAction:(WKNavigationAction *)navigationAction
                    windowFeatures:(WKWindowFeatures *)windowFeatures {
    // target="_blank" и window.open(): открываем в этом же экране.
    if (!navigationAction.targetFrame.isMainFrame) {
        [webView loadRequest:navigationAction.request];
    }
    return nil;
}

- (void)webView:(WKWebView *)webView
    runJavaScriptAlertPanelWithMessage:(NSString *)message
                      initiatedByFrame:(WKFrameInfo *)frame
                     completionHandler:(void (^)(void))completionHandler {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler();
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView
    runJavaScriptConfirmPanelWithMessage:(NSString *)message
                        initiatedByFrame:(WKFrameInfo *)frame
                       completionHandler:(void (^)(BOOL))completionHandler {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        completionHandler(NO);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler(YES);
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)webView:(WKWebView *)webView
    runJavaScriptTextInputPanelWithPrompt:(NSString *)prompt
                              defaultText:(nullable NSString *)defaultText
                         initiatedByFrame:(WKFrameInfo *)frame
                        completionHandler:(void (^)(NSString * _Nullable))completionHandler {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:nil
                                                                   message:prompt
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.text = defaultText;
    }];
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action) {
        completionHandler(nil);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        completionHandler(weakAlert.textFields.firstObject.text);
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
