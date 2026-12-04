#import "MHAccountViewController.h"

#import "MHCardsViewController.h"
#import "MHDiagnostics.h"
#import "MHImageLoader.h"
#import "MHListingViewController.h"
#import "MHMoreViewController.h"
#import "MHSettingsViewController.h"
#import "MHStoreAdapter.h"
#import "MHStoreCatalog.h"
#import "MHStoreClient.h"
#import "MHStoreSession.h"
#import "MHTheme.h"

@interface MHAccountViewController ()

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;

@property (nonatomic, strong) UIView *profileCard;
@property (nonatomic, strong) UIImageView *avatarView;
@property (nonatomic, strong) UILabel *avatarLetterLabel;
@property (nonatomic, strong) UILabel *nameLabel;
@property (nonatomic, strong) UILabel *contactLabel;
@property (nonatomic, strong) UILabel *bonusLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *authButton;

@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, strong, nullable) MHProfile *profile;

@end

@implementation MHAccountViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.title = @"Аккаунт";

    [self setupScrollView];
    [self setupProfileCard];
    [self setupRows];

    UIActivityIndicatorView *spinner =
        [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.spinner = spinner;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:spinner];

    [self resetProfile];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadProfile];
}

#pragma mark - UI

- (void)setupScrollView {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    self.scrollView = scroll;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14.0;
    self.contentStack = stack;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:14.0],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:14.0],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-14.0],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24.0],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-28.0],
    ]];
}

- (void)setupProfileCard {
    UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor whiteColor];
    card.layer.cornerRadius = 18.0;
    card.layer.borderWidth = 0.5;
    card.layer.borderColor = MHColorSeparator().CGColor;
    self.profileCard = card;

    UIView *avatarContainer = [[UIView alloc] initWithFrame:CGRectZero];
    avatarContainer.translatesAutoresizingMaskIntoConstraints = NO;
    avatarContainer.backgroundColor = [self.store.tintColor colorWithAlphaComponent:0.14];
    avatarContainer.layer.cornerRadius = 29.0;
    avatarContainer.clipsToBounds = YES;

    UIImageView *avatar = [[UIImageView alloc] initWithFrame:CGRectZero];
    avatar.translatesAutoresizingMaskIntoConstraints = NO;
    avatar.contentMode = UIViewContentModeScaleAspectFill;
    avatar.clipsToBounds = YES;
    self.avatarView = avatar;
    [avatarContainer addSubview:avatar];

    UILabel *letter = [[UILabel alloc] initWithFrame:CGRectZero];
    letter.translatesAutoresizingMaskIntoConstraints = NO;
    letter.font = MHFont(23.0, UIFontWeightBold);
    letter.textColor = self.store.tintColor;
    letter.textAlignment = NSTextAlignmentCenter;
    self.avatarLetterLabel = letter;
    [avatarContainer addSubview:letter];

    UILabel *name = [[UILabel alloc] initWithFrame:CGRectZero];
    name.translatesAutoresizingMaskIntoConstraints = NO;
    name.font = MHFont(17.0, UIFontWeightSemibold);
    name.textColor = MHColorText();
    self.nameLabel = name;

    UILabel *contact = [[UILabel alloc] initWithFrame:CGRectZero];
    contact.translatesAutoresizingMaskIntoConstraints = NO;
    contact.font = MHFont(12.5, UIFontWeightRegular);
    contact.textColor = MHColorSecondary();
    contact.numberOfLines = 0;
    self.contactLabel = contact;

    UILabel *bonus = [[UILabel alloc] initWithFrame:CGRectZero];
    bonus.translatesAutoresizingMaskIntoConstraints = NO;
    bonus.font = MHFont(12.0, UIFontWeightSemibold);
    bonus.textColor = MHColorGreen();
    self.bonusLabel = bonus;

    UILabel *status = [[UILabel alloc] initWithFrame:CGRectZero];
    status.translatesAutoresizingMaskIntoConstraints = NO;
    status.font = MHFont(11.5, UIFontWeightRegular);
    status.textColor = MHColorSecondary();
    status.numberOfLines = 0;
    self.statusLabel = status;

    UIButton *auth = [UIButton buttonWithType:UIButtonTypeCustom];
    auth.translatesAutoresizingMaskIntoConstraints = NO;
    [auth setTitle:@"Войти в аккаунт" forState:UIControlStateNormal];
    [auth setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    auth.titleLabel.font = MHFont(14.5, UIFontWeightSemibold);
    auth.backgroundColor = self.store.tintColor;
    auth.layer.cornerRadius = 12.0;
    [auth addTarget:self action:@selector(authTapped) forControlEvents:UIControlEventTouchUpInside];
    self.authButton = auth;

    [card addSubview:avatarContainer];
    [card addSubview:name];
    [card addSubview:contact];
    [card addSubview:bonus];
    [card addSubview:status];
    [card addSubview:auth];

    [NSLayoutConstraint activateConstraints:@[
        [avatarContainer.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16.0],
        [avatarContainer.topAnchor constraintEqualToAnchor:card.topAnchor constant:16.0],
        [avatarContainer.widthAnchor constraintEqualToConstant:58.0],
        [avatarContainer.heightAnchor constraintEqualToConstant:58.0],

        [avatar.topAnchor constraintEqualToAnchor:avatarContainer.topAnchor],
        [avatar.leadingAnchor constraintEqualToAnchor:avatarContainer.leadingAnchor],
        [avatar.trailingAnchor constraintEqualToAnchor:avatarContainer.trailingAnchor],
        [avatar.bottomAnchor constraintEqualToAnchor:avatarContainer.bottomAnchor],

        [letter.centerXAnchor constraintEqualToAnchor:avatarContainer.centerXAnchor],
        [letter.centerYAnchor constraintEqualToAnchor:avatarContainer.centerYAnchor],

        [name.leadingAnchor constraintEqualToAnchor:avatarContainer.trailingAnchor constant:12.0],
        [name.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16.0],
        [name.topAnchor constraintEqualToAnchor:card.topAnchor constant:20.0],

        [contact.leadingAnchor constraintEqualToAnchor:name.leadingAnchor],
        [contact.trailingAnchor constraintEqualToAnchor:name.trailingAnchor],
        [contact.topAnchor constraintEqualToAnchor:name.bottomAnchor constant:3.0],

        [bonus.leadingAnchor constraintEqualToAnchor:name.leadingAnchor],
        [bonus.trailingAnchor constraintEqualToAnchor:name.trailingAnchor],
        [bonus.topAnchor constraintEqualToAnchor:contact.bottomAnchor constant:3.0],

        [status.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16.0],
        [status.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16.0],
        [status.topAnchor constraintEqualToAnchor:avatarContainer.bottomAnchor constant:12.0],

        [auth.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:16.0],
        [auth.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-16.0],
        [auth.topAnchor constraintEqualToAnchor:status.bottomAnchor constant:10.0],
        [auth.heightAnchor constraintEqualToConstant:44.0],
        [auth.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-16.0],
    ]];

    [self.contentStack addArrangedSubview:card];
}

- (void)setupRows {
    [self.contentStack addArrangedSubview:[self sectionLabel:@"ВХОД В АККАУНТЫ"]];
    [self.contentStack addArrangedSubview:[self accountsGroup]];

    UILabel *siteSection = [self sectionLabel:@"РАЗДЕЛЫ САЙТА"];
    [self.contentStack addArrangedSubview:siteSection];

    [self.contentStack addArrangedSubview:[self rowsGroupWithButtons:@[
        [self rowButton:@"Избранное на сайте" action:@selector(openFavoritesOnSite)],
        [self rowButton:@"Заказы на сайте" action:@selector(openOrdersOnSite)],
        [self rowButton:@"Корзина" action:@selector(openCartOnSite)],
        [self rowButton:@"Открыть сайт магазина" action:@selector(openStoreSite)],
    ]]];

    UILabel *appSection = [self sectionLabel:@"ПРИЛОЖЕНИЕ"];
    [self.contentStack addArrangedSubview:appSection];

    [self.contentStack addArrangedSubview:[self rowsGroupWithButtons:@[
        [self rowButton:@"Мои карты лояльности" action:@selector(openCards)],
        [self rowButton:@"История просмотров" action:@selector(openHistory)],
        [self rowButton:@"Настройки" action:@selector(openSettings)],
        [self rowButton:@"Справка и о приложении" action:@selector(openMore)],
    ]]];

    UILabel *dataSection = [self sectionLabel:@"ДАННЫЕ"];
    [self.contentStack addArrangedSubview:dataSection];

    [self.contentStack addArrangedSubview:[self rowsGroupWithButtons:@[
        [self rowButton:@"Очистить данные сайта" action:@selector(confirmClearData) destructive:YES],
    ]]];

    UILabel *note = [[UILabel alloc] initWithFrame:CGRectZero];
    note.text = @"Вход выполняется на настоящем сайте магазина. Приложение не хранит пароль: оно использует только сессию Safari/WebKit. Войдите отдельно в каждый магазин.";
    note.font = MHFont(11.0, UIFontWeightRegular);
    note.textColor = MHColorSecondary();
    note.numberOfLines = 0;
    [self.contentStack addArrangedSubview:note];
}

/// Ряд кнопок «магазин → войти». У каждого магазина своя сессия, поэтому
/// входов ровно столько же, сколько магазинов.
- (UIView *)accountsGroup {
    NSArray<MHStore *> *stores = [MHStoreCatalog allStores];
    NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
    for (NSInteger index = 0; index < (NSInteger)stores.count; index++) {
        MHStore *store = stores[index];
        UIButton *button = [self rowButton:[NSString stringWithFormat:@"Войти в %@", store.name]
                                    action:@selector(storeLoginTapped:)];
        button.tag = index;
        [button setTitleColor:store.tintColor forState:UIControlStateNormal];
        [buttons addObject:button];
    }
    return [self rowsGroupWithButtons:buttons];
}

- (UILabel *)sectionLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = text;
    label.font = MHFont(11.0, UIFontWeightHeavy);
    label.textColor = MHColorSecondary();
    return label;
}

- (UIView *)rowsGroupWithButtons:(NSArray<UIButton *> *)buttons {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.backgroundColor = MHColorSeparator();
    container.layer.cornerRadius = 14.0;
    container.clipsToBounds = YES;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:buttons];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 0.5;
    [container addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:container.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
    ]];
    return container;
}

- (UIButton *)rowButton:(NSString *)title action:(SEL)action {
    return [self rowButton:title action:action destructive:NO];
}

- (UIButton *)rowButton:(NSString *)title action:(SEL)action destructive:(BOOL)destructive {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:destructive ? MHColorDanger() : MHColorText() forState:UIControlStateNormal];
    button.titleLabel.font = MHFont(14.5, UIFontWeightMedium);
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    button.contentEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 40);
    button.backgroundColor = [UIColor whiteColor];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintEqualToConstant:50.0].active = YES;

    if (!destructive) {
        UIImageView *chevron = [[UIImageView alloc] initWithFrame:CGRectZero];
        chevron.translatesAutoresizingMaskIntoConstraints = NO;
        chevron.image = MHChevronIcon(13.0);
        chevron.tintColor = MHColorSecondary();
        chevron.contentMode = UIViewContentModeCenter;
        chevron.userInteractionEnabled = NO;
        [button addSubview:chevron];
        [NSLayoutConstraint activateConstraints:@[
            [chevron.trailingAnchor constraintEqualToAnchor:button.trailingAnchor constant:-14.0],
            [chevron.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
            [chevron.widthAnchor constraintEqualToConstant:14.0],
            [chevron.heightAnchor constraintEqualToConstant:20.0],
        ]];
    }
    return button;
}

#pragma mark - Профиль

- (void)resetProfile {
    self.profile = nil;
    self.nameLabel.text = @"Гость";
    self.contactLabel.text = [NSString stringWithFormat:@"Войдите в %@, чтобы синхронизировать данные.", self.store.name];
    self.bonusLabel.text = @"";
    self.statusLabel.text = @"Не выполнен вход";
    self.avatarLetterLabel.text = @"?";
    self.avatarLetterLabel.hidden = NO;
    self.avatarView.image = nil;
    [self.authButton setTitle:@"Войти в аккаунт" forState:UIControlStateNormal];
    self.authButton.backgroundColor = self.store.tintColor;
    self.profileCard.backgroundColor = [UIColor whiteColor];
    self.avatarLetterLabel.textColor = self.store.tintColor;
}

- (void)loadProfile {
    if (self.loading) {
        return;
    }
    self.loading = YES;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:self.spinner];
    [self.spinner startAnimating];

    __weak typeof(self) weakSelf = self;
    NSString *storeIdentifier = self.store.identifier;
    MHLog(@"profile begin %@", storeIdentifier);
    [[self adapter] loadProfileWithCompletion:^(MHProfile *profile, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (![[MHStoreSession sharedSession].activeStore.identifier isEqualToString:storeIdentifier]) {
                return;
            }
            MHLog(@"profile done %@ loggedIn=%d err=%@", storeIdentifier, profile.loggedIn, error.localizedDescription ?: @"-");
            strongSelf.loading = NO;
            [strongSelf.spinner stopAnimating];
            strongSelf.navigationItem.rightBarButtonItem = nil;

            if (!profile) {
                strongSelf.statusLabel.text = error.localizedDescription ?: @"Не удалось загрузить профиль.";
                return;
            }
            strongSelf.profile = profile;
            [strongSelf applyProfile:profile];
        });
    }];
}

- (void)applyProfile:(MHProfile *)profile {
    BOOL loggedIn = profile.loggedIn;
    self.nameLabel.text = profile.name.length > 0 ? profile.name : (loggedIn ? @"Профиль" : @"Гость");

    NSMutableArray<NSString *> *contacts = [NSMutableArray array];
    if (profile.phone.length > 0) {
        [contacts addObject:profile.phone];
    }
    if (profile.email.length > 0) {
        [contacts addObject:profile.email];
    }
    if (contacts.count > 0) {
        self.contactLabel.text = [contacts componentsJoinedByString:@" · "];
    } else {
        self.contactLabel.text = loggedIn
            ? @"Контакты скрыты настройками сайта"
            : [NSString stringWithFormat:@"Войдите в %@, чтобы синхронизировать данные.", self.store.name];
    }

    self.bonusLabel.text = profile.bonusText.length > 0
        ? [NSString stringWithFormat:@"Бонусы: %@", profile.bonusText]
        : @"";

    self.statusLabel.text = loggedIn
        ? @"Вы вошли. Избранное и заказы загружаются из аккаунта."
        : @"Сейчас используется локальное избранное. Войдите, чтобы видеть заказы и данные сайта.";
    [self.authButton setTitle:(loggedIn ? @"Сменить аккаунт" : @"Войти в аккаунт") forState:UIControlStateNormal];

    NSString *letter = profile.name.length > 0 ? [profile.name substringToIndex:1] : @"?";
    self.avatarLetterLabel.text = [letter uppercaseString];
    self.avatarLetterLabel.hidden = NO;

    self.avatarView.image = nil;
    if (profile.avatarURLString.length > 0) {
        __weak typeof(self) weakSelf = self;
        [[MHImageLoader sharedLoader] loadImageFromURLString:profile.avatarURLString
                                                  completion:^(UIImage *image, BOOL fromCache) {
            if (image) {
                weakSelf.avatarView.image = image;
                weakSelf.avatarLetterLabel.hidden = YES;
            }
        }];
    }
}

#pragma mark - Действия

- (void)storeLoginTapped:(UIButton *)button {
    NSArray<MHStore *> *stores = [MHStoreCatalog allStores];
    if (button.tag < 0 || button.tag >= (NSInteger)stores.count) {
        return;
    }
    MHStore *store = stores[button.tag];
    [[MHStoreSession sharedSession] setActiveStore:store];
    [self presentAuth];
}

- (void)openCards {
    MHCardsViewController *cards = [[MHCardsViewController alloc] initWithStoreIdentifier:nil];
    [self.navigationController pushViewController:cards animated:YES];
}

- (void)openHistory {
    NSArray<MHProduct *> *recent = [[MHStoreSession sharedSession] recentProducts];
    MHListingViewController *listing =
        [[MHListingViewController alloc] initWithProducts:recent title:@"История просмотров"];
    [self.navigationController pushViewController:listing animated:YES];
}

- (void)openSettings {
    MHSettingsViewController *settings = [[MHSettingsViewController alloc] init];
    [self.navigationController pushViewController:settings animated:YES];
}

- (void)openMore {
    MHMoreViewController *more = [[MHMoreViewController alloc] init];
    [self.navigationController pushViewController:more animated:YES];
}

- (void)authTapped {
    [self presentAuth];
}

- (void)openFavoritesOnSite {
    [self presentStoreWeb:self.store.favoritesURLString title:@"Избранное на сайте"];
}

- (void)openOrdersOnSite {
    [self presentStoreWeb:self.store.ordersURLString title:@"Заказы на сайте"];
}

- (void)openCartOnSite {
    [self presentStoreWeb:self.store.cartURLString title:@"Корзина"];
}

- (void)openStoreSite {
    [self presentStoreWeb:self.store.homeURLString title:self.store.name];
}

- (void)confirmClearData {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"Очистить данные сайта?"
                                            message:[NSString stringWithFormat:@"Куки и сессия %@ будут удалены. Придётся войти заново.", self.store.name]
                                     preferredStyle:UIAlertControllerStyleAlert];
    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Очистить" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [weakSelf clearStoreData];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)clearStoreData {
    MHStoreAdapter *adapter = (MHStoreAdapter *)self.adapter;
    [adapter.client clearDataWithCompletion:^{
        dispatch_async(dispatch_get_main_queue(), ^{
            [self resetProfile];
            [self loadProfile];
            [self showMessage:@"Данные сайта удалены. Войдите заново, если это нужно." title:@"Готово"];
        });
    }];
}

- (void)storeDidChange {
    [self resetProfile];
    [self loadProfile];
}

@end
