#import "MHLoginViewController.h"

#import "MHLoginAutomator.h"
#import "MHTheme.h"
#import "MHWebViewController.h"

@interface MHLoginViewController () <UITextFieldDelegate>

@property (nonatomic, strong) MHStore *store;
@property (nonatomic, strong) MHLoginAutomator *automator;

@property (nonatomic, strong) UISegmentedControl *storeControl;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITextField *phoneField;
@property (nonatomic, strong) UITextField *codeField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UIButton *codeButton;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, strong) NSTimer *cooldownTimer;
@property (nonatomic, assign) NSInteger cooldownRemaining;
@property (nonatomic, assign) BOOL codeRequested;
@property (nonatomic, copy, nullable) NSString *lastPhone;

@end

@implementation MHLoginViewController

- (instancetype)initWithStore:(MHStore *)store {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _store = store;
        self.title = @"Вход";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MHColorBackground();
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Закрыть"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(closeTapped)];
    [self buildUI];
    [self selectStore:self.store];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
}

#pragma mark - UI

- (void)buildUI {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:14.0],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:16.0],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-16.0],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24.0],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-32.0],
    ]];

    NSArray<MHStore *> *stores = [MHStoreCatalog allStores];
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (MHStore *store in stores) {
        [names addObject:store.shortName];
    }
    UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:names];
    control.selectedSegmentIndex = [stores indexOfObject:self.store];
    control.tintColor = self.store.tintColor;
    [control addTarget:self action:@selector(storeChanged) forControlEvents:UIControlEventValueChanged];
    self.storeControl = control;
    [stack addArrangedSubview:control];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.font = MHFont(20.0, UIFontWeightBold);
    title.textColor = MHColorText();
    title.numberOfLines = 0;
    self.titleLabel = title;
    [stack addArrangedSubview:title];

    UILabel *hint = [[UILabel alloc] initWithFrame:CGRectZero];
    hint.text = @"Введите номер телефона, получите код из СМС и войдите. Пароль можно ввести вместо кода. Приложение не сохраняет пароль — только сессию сайта.";
    hint.font = MHFont(12.5, UIFontWeightRegular);
    hint.textColor = MHColorSecondary();
    hint.numberOfLines = 0;
    [stack addArrangedSubview:hint];

    self.phoneField = [self fieldWithPlaceholder:@"+7 999 123-45-67" secure:NO numeric:YES];
    self.phoneField.keyboardType = UIKeyboardTypePhonePad;
    [stack addArrangedSubview:self.phoneField];

    self.codeButton = [self actionButton:@"Получить код" action:@selector(getCodeTapped)];
    [stack addArrangedSubview:self.codeButton];

    self.codeField = [self fieldWithPlaceholder:@"Код из СМС" secure:NO numeric:YES];
    [stack addArrangedSubview:self.codeField];

    self.passwordField = [self fieldWithPlaceholder:@"Пароль (необязательно)" secure:YES numeric:NO];
    [stack addArrangedSubview:self.passwordField];

    UIButton *loginByCode = [self actionButton:@"Войти по коду" action:@selector(loginByCodeTapped)];
    loginByCode.backgroundColor = self.store.tintColor;
    [loginByCode setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [stack addArrangedSubview:loginByCode];

    UIButton *loginByPassword = [self actionButton:@"Войти по паролю" action:@selector(loginByPasswordTapped)];
    [stack addArrangedSubview:loginByPassword];

    UIButton *openSite = [self actionButton:@"Открыть обычную страницу входа" action:@selector(openSiteTapped)];
    [stack addArrangedSubview:openSite];

    UIActivityIndicatorView *spinner =
        [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    spinner.hidesWhenStopped = YES;
    self.spinner = spinner;
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:spinner];

    UILabel *status = [[UILabel alloc] initWithFrame:CGRectZero];
    status.font = MHFont(12.5, UIFontWeightMedium);
    status.textColor = MHColorSecondary();
    status.numberOfLines = 0;
    self.statusLabel = status;
    [stack addArrangedSubview:status];

    [self updateStoreLabels];
}

- (UITextField *)fieldWithPlaceholder:(NSString *)placeholder secure:(BOOL)secure numeric:(BOOL)numeric {
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectZero];
    field.translatesAutoresizingMaskIntoConstraints = NO;
    field.placeholder = placeholder;
    field.secureTextEntry = secure;
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.font = MHFont(16.0, UIFontWeightRegular);
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.clearButtonMode = UITextFieldViewModeWhileEditing;
    field.delegate = self;
    if (numeric) {
        field.keyboardType = UIKeyboardTypeNumberPad;
    }
    [field.heightAnchor constraintEqualToConstant:46.0].active = YES;
    return field;
}

- (UIButton *)actionButton:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:self.store.tintColor forState:UIControlStateNormal];
    button.titleLabel.font = MHFont(15.0, UIFontWeightSemibold);
    button.backgroundColor = [self.store.tintColor colorWithAlphaComponent:0.12];
    button.layer.cornerRadius = 12.0;
    button.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 14);
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintEqualToConstant:48.0].active = YES;
    return button;
}

#pragma mark - Store

- (void)storeChanged {
    NSArray<MHStore *> *stores = [MHStoreCatalog allStores];
    NSInteger index = self.storeControl.selectedSegmentIndex;
    if (index < 0 || index >= (NSInteger)stores.count) {
        return;
    }
    [self selectStore:stores[index]];
}

- (void)selectStore:(MHStore *)store {
    self.store = store ?: self.store;
    [self updateStoreLabels];
    [self startAutomator];
}

- (void)updateStoreLabels {
    self.storeControl.tintColor = self.store.tintColor;
    self.titleLabel.text = [NSString stringWithFormat:@"Вход в %@", self.store.name];
    self.codeButton.backgroundColor = [self.store.tintColor colorWithAlphaComponent:0.12];
    [self.codeButton setTitleColor:self.store.tintColor forState:UIControlStateNormal];
    self.codeButton.enabled = YES;
    self.codeRequested = NO;
    self.lastPhone = nil;
    [self.cooldownTimer invalidate];
    self.cooldownTimer = nil;
    self.cooldownRemaining = 0;
    [self.codeButton setTitle:@"Получить код" forState:UIControlStateNormal];
    self.codeField.text = @"";
    self.passwordField.text = @"";
    self.statusLabel.text = @"Загружаем страницу входа…";
}

- (void)startAutomator {
    [self.automator.webView removeFromSuperview];
    self.automator = [[MHLoginAutomator alloc] initWithStore:self.store];

    WKWebView *webView = self.automator.webView;
    webView.translatesAutoresizingMaskIntoConstraints = NO;
    webView.alpha = 0.01;
    [self.view insertSubview:webView atIndex:0];
    [NSLayoutConstraint activateConstraints:@[
        [webView.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [webView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [webView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [webView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    __weak typeof(self) weakSelf = self;
    self.automator.onStage = ^(MHLoginStage stage, NSString *message) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf handleStage:stage message:message];
        });
    };
    [self.automator start];
}

- (void)handleStage:(MHLoginStage)stage message:(NSString *)message {
    switch (stage) {
        case MHLoginStageLoading:
            [self.spinner startAnimating];
            if (message.length > 0) self.statusLabel.text = message;
            break;
        case MHLoginStagePhone:
            [self.spinner stopAnimating];
            self.statusLabel.text = message ?: @"Введите номер телефона.";
            break;
        case MHLoginStageCode:
            [self.spinner stopAnimating];
            self.statusLabel.text = message ?: @"Код отправлен. Введите его из СМС.";
            if (!self.cooldownTimer) {
                [self startCooldown:60];
            }
            [self.codeField becomeFirstResponder];
            break;
        case MHLoginStagePassword:
            [self.spinner stopAnimating];
            self.statusLabel.text = message ?: @"Введите пароль.";
            [self stopCooldown];
            [self.passwordField becomeFirstResponder];
            break;
        case MHLoginStageDone:
            [self.spinner stopAnimating];
            self.statusLabel.text = @"Готово! Вы вошли.";
            [self stopCooldown];
            [self showDone];
            break;
        case MHLoginStageFailed:
            [self.spinner stopAnimating];
            self.statusLabel.text = message ?: @"Не удалось войти.";
            [self stopCooldown];
            break;
    }
}

- (void)showDone {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"Готово"
                                            message:[NSString stringWithFormat:@"Вы вошли в %@.", self.store.name]
                                     preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf dismissViewControllerAnimated:YES completion:nil];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Действия

- (void)getCodeTapped {
    [self.view endEditing:YES];
    if (!self.codeButton.enabled) {
        return;
    }
    NSString *phone = self.phoneField.text ?: @"";
    if (phone.length < 6) {
        self.statusLabel.text = @"Введите номер телефона.";
        return;
    }
    BOOL resend = self.codeRequested && self.lastPhone && [self.lastPhone isEqualToString:phone];
    self.lastPhone = phone;
    [self startCooldown:60];
    self.statusLabel.text = resend ? @"Отправляем код ещё раз…" : @"Отправляем код…";
    if (resend) {
        [self.automator resendCode];
    } else {
        [self.automator submitPhone:phone];
    }
}

- (void)startCooldown:(NSInteger)seconds {
    self.codeRequested = YES;
    self.cooldownRemaining = seconds;
    [self.cooldownTimer invalidate];
    self.codeButton.enabled = NO;
    [self updateCooldownTitle];
    self.cooldownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                          target:self
                                                        selector:@selector(cooldownTick)
                                                        userInfo:nil
                                                         repeats:YES];
}

- (void)cooldownTick {
    self.cooldownRemaining -= 1;
    if (self.cooldownRemaining <= 0) {
        [self.cooldownTimer invalidate];
        self.cooldownTimer = nil;
        self.codeButton.enabled = YES;
        [self.codeButton setTitle:@"Отправить код снова" forState:UIControlStateNormal];
        return;
    }
    [self updateCooldownTitle];
}

- (void)updateCooldownTitle {
    NSString *title = [NSString stringWithFormat:@"Отправить код через %ld с", (long)self.cooldownRemaining];
    [self.codeButton setTitle:title forState:UIControlStateDisabled];
}

- (void)stopCooldown {
    [self.cooldownTimer invalidate];
    self.cooldownTimer = nil;
    self.cooldownRemaining = 0;
    self.codeButton.enabled = YES;
    [self.codeButton setTitle:(self.codeRequested ? @"Отправить код снова" : @"Получить код")
                     forState:UIControlStateNormal];
}

- (void)loginByCodeTapped {
    [self.view endEditing:YES];
    if ((self.codeField.text ?: @"").length > 0) {
        [self.automator submitCode:self.codeField.text];
    } else {
        [self.automator submitPhone:self.phoneField.text ?: @""];
    }
}

- (void)loginByPasswordTapped {
    [self.view endEditing:YES];
    if ((self.passwordField.text ?: @"").length > 0) {
        [self.automator submitPassword:self.passwordField.text];
    } else {
        self.statusLabel.text = @"Введите пароль или используйте код из СМС.";
    }
}

- (void)openSiteTapped {
    MHWebViewController *web = [[MHWebViewController alloc] initWithStore:self.store];
    web.title = [NSString stringWithFormat:@"Вход в %@", self.store.name];
    [web loadURLString:self.store.loginURLString.length > 0 ? self.store.loginURLString : self.store.profileURLString];
    web.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Закрыть"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(dismissPresentedController)];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:web];
    [self presentViewController:navigation animated:YES completion:nil];
}

- (void)dismissPresentedController {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - UITextFieldDelegate

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    if (textField == self.codeField) {
        [self loginByCodeTapped];
    }
    return YES;
}

@end
