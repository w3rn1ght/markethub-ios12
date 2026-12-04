#import "MHHomeViewController.h"

#import "MHAccountViewController.h"
#import "MHCategoryCell.h"
#import "MHDiagnostics.h"
#import "MHCategoryViewController.h"
#import "MHListingViewController.h"
#import "MHProductStripView.h"
#import "MHStateViews.h"
#import "MHStoreSession.h"
#import "MHTheme.h"

@interface MHHomeViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;
@property (nonatomic, strong) UIRefreshControl *refreshControl;

@property (nonatomic, strong) UIView *heroView;
@property (nonatomic, strong) CAGradientLayer *heroGradient;
@property (nonatomic, strong) UILabel *heroStoreLabel;
@property (nonatomic, strong) UIButton *heroSearchButton;
@property (nonatomic, strong) UIButton *heroLoginButton;

@property (nonatomic, strong) UICollectionView *categoriesCollection;
@property (nonatomic, strong) NSArray<MHCategory *> *categories;
@property (nonatomic, strong) MHProductStripView *hitsStrip;
@property (nonatomic, strong) MHProductStripView *recentStrip;

@property (nonatomic, strong) UIView *errorCard;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UIButton *errorWebButton;
@property (nonatomic, strong) MHLoadingView *loadingView;

@property (nonatomic, strong) NSArray<MHProduct *> *homeProducts;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;

@end

@implementation MHHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.categories = [MHStoreAdapter categoriesForStore:self.store];
    self.homeProducts = @[];

    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"•••"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(showMenu)];

    [self setupScrollView];
    [self setupHero];
    [self setupCategories];
    [self setupProductStrips];
    [self setupFooter];
    [self setupLoadingView];
    [self updateHero];

    [self reloadHome];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self updateHero];
    [self reloadRecentProducts];
    if (!self.loaded) {
        [self reloadHome];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    self.heroGradient.frame = self.heroView.bounds;
}

#pragma mark - UI

- (void)setupScrollView {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.showsVerticalScrollIndicator = NO;
    self.scrollView = scroll;
    [self.view addSubview:scroll];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(pullToRefresh) forControlEvents:UIControlEventValueChanged];
    [scroll addSubview:refresh];
    self.refreshControl = refresh;

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 22.0;
    self.contentStack = stack;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:14.0],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:12.0],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-12.0],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-26.0],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-24.0],
    ]];
}

- (void)setupHero {
    UIView *hero = [[UIView alloc] initWithFrame:CGRectZero];
    hero.translatesAutoresizingMaskIntoConstraints = NO;
    hero.layer.cornerRadius = 20.0;
    hero.clipsToBounds = YES;
    self.heroView = hero;

    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.startPoint = CGPointMake(0.0, 0.0);
    gradient.endPoint = CGPointMake(1.0, 1.0);
    [hero.layer insertSublayer:gradient atIndex:0];
    self.heroGradient = gradient;

    UILabel *kicker = [[UILabel alloc] initWithFrame:CGRectZero];
    kicker.translatesAutoresizingMaskIntoConstraints = NO;
    kicker.text = @"МАРКЕТЫ";
    kicker.font = MHFont(11.0, UIFontWeightHeavy);
    kicker.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"Три магазина — один поиск";
    title.font = MHFont(22.0, UIFontWeightBold);
    title.textColor = [UIColor whiteColor];
    title.numberOfLines = 2;

    UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectZero];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    subtitle.text = @"Ozon · Wildberries · Яндекс Маркет";
    subtitle.font = MHFont(12.0, UIFontWeightMedium);
    subtitle.textColor = [UIColor colorWithWhite:1.0 alpha:0.86];

    UILabel *storeLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    storeLabel.translatesAutoresizingMaskIntoConstraints = NO;
    storeLabel.font = MHFont(11.5, UIFontWeightSemibold);
    storeLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.9];
    self.heroStoreLabel = storeLabel;

    UIButton *search = [UIButton buttonWithType:UIButtonTypeCustom];
    search.translatesAutoresizingMaskIntoConstraints = NO;
    search.backgroundColor = [UIColor whiteColor];
    search.layer.cornerRadius = 17.0;
    search.titleLabel.font = MHFont(13.0, UIFontWeightSemibold);
    search.contentEdgeInsets = UIEdgeInsetsMake(0, 13, 0, 15);
    [search setImage:MHSearchIcon(15.0) forState:UIControlStateNormal];
    search.imageEdgeInsets = UIEdgeInsetsMake(0, -5, 0, 5);
    search.titleEdgeInsets = UIEdgeInsetsMake(0, 5, 0, -5);
    [search addTarget:self action:@selector(startSearch) forControlEvents:UIControlEventTouchUpInside];
    self.heroSearchButton = search;

    UIButton *login = [UIButton buttonWithType:UIButtonTypeCustom];
    login.translatesAutoresizingMaskIntoConstraints = NO;
    login.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.22];
    login.layer.cornerRadius = 17.0;
    login.titleLabel.font = MHFont(13.0, UIFontWeightSemibold);
    login.contentEdgeInsets = UIEdgeInsetsMake(0, 13, 0, 13);
    [login setTitle:@"Войти" forState:UIControlStateNormal];
    [login setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [login addTarget:self action:@selector(openAccount) forControlEvents:UIControlEventTouchUpInside];
    self.heroLoginButton = login;

    [hero addSubview:kicker];
    [hero addSubview:title];
    [hero addSubview:subtitle];
    [hero addSubview:storeLabel];
    [hero addSubview:search];
    [hero addSubview:login];

    [NSLayoutConstraint activateConstraints:@[
        [hero.heightAnchor constraintEqualToConstant:158.0],

        [kicker.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18.0],
        [kicker.topAnchor constraintEqualToAnchor:hero.topAnchor constant:18.0],

        [title.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18.0],
        [title.trailingAnchor constraintEqualToAnchor:hero.trailingAnchor constant:-18.0],
        [title.topAnchor constraintEqualToAnchor:kicker.bottomAnchor constant:5.0],

        [subtitle.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18.0],
        [subtitle.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:5.0],

        [storeLabel.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18.0],
        [storeLabel.topAnchor constraintEqualToAnchor:subtitle.bottomAnchor constant:2.0],

        [search.leadingAnchor constraintEqualToAnchor:hero.leadingAnchor constant:18.0],
        [search.bottomAnchor constraintEqualToAnchor:hero.bottomAnchor constant:-16.0],
        [search.heightAnchor constraintEqualToConstant:34.0],

        [login.leadingAnchor constraintEqualToAnchor:search.trailingAnchor constant:8.0],
        [login.trailingAnchor constraintLessThanOrEqualToAnchor:hero.trailingAnchor constant:-18.0],
        [login.centerYAnchor constraintEqualToAnchor:search.centerYAnchor],
        [login.heightAnchor constraintEqualToConstant:34.0],
    ]];

    [self.contentStack addArrangedSubview:hero];
}

- (void)setupCategories {
    UIView *section = [[UIView alloc] initWithFrame:CGRectZero];
    section.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.text = @"Категории";
    title.font = MHFont(19.0, UIFontWeightBold);
    title.textColor = MHColorText();

    UIButton *all = [UIButton buttonWithType:UIButtonTypeCustom];
    all.translatesAutoresizingMaskIntoConstraints = NO;
    [all setTitle:@"Все" forState:UIControlStateNormal];
    [all setTitleColor:MHColorAccent() forState:UIControlStateNormal];
    all.titleLabel.font = MHFont(13.0, UIFontWeightSemibold);
    [all addTarget:self action:@selector(showAllCategories) forControlEvents:UIControlEventTouchUpInside];

    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    layout.itemSize = CGSizeMake(82.0, 98.0);
    layout.minimumLineSpacing = 9.0;
    layout.sectionInset = UIEdgeInsetsMake(0, 12, 0, 12);

    UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    collection.translatesAutoresizingMaskIntoConstraints = NO;
    collection.backgroundColor = [UIColor clearColor];
    collection.showsHorizontalScrollIndicator = NO;
    collection.alwaysBounceHorizontal = YES;
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:[MHCategoryCell class] forCellWithReuseIdentifier:@"MHCategoryCell"];
    self.categoriesCollection = collection;

    [section addSubview:title];
    [section addSubview:all];
    [section addSubview:collection];

    [NSLayoutConstraint activateConstraints:@[
        [title.leadingAnchor constraintEqualToAnchor:section.leadingAnchor constant:16.0],
        [title.topAnchor constraintEqualToAnchor:section.topAnchor],

        [all.trailingAnchor constraintEqualToAnchor:section.trailingAnchor constant:-16.0],
        [all.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],

        [collection.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:10.0],
        [collection.leadingAnchor constraintEqualToAnchor:section.leadingAnchor constant:-12.0],
        [collection.trailingAnchor constraintEqualToAnchor:section.trailingAnchor constant:12.0],
        [collection.bottomAnchor constraintEqualToAnchor:section.bottomAnchor],
        [collection.heightAnchor constraintEqualToConstant:98.0],
    ]];

    [self.contentStack addArrangedSubview:section];
}

- (void)setupProductStrips {
    UIView *errorCard = [[UIView alloc] initWithFrame:CGRectZero];
    errorCard.translatesAutoresizingMaskIntoConstraints = NO;
    errorCard.backgroundColor = MHColorChip();
    errorCard.layer.cornerRadius = 16.0;
    errorCard.hidden = YES;
    self.errorCard = errorCard;

    UILabel *errorLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    errorLabel.translatesAutoresizingMaskIntoConstraints = NO;
    errorLabel.font = MHFont(13.0, UIFontWeightRegular);
    errorLabel.textColor = MHColorSecondary();
    errorLabel.numberOfLines = 3;
    self.errorLabel = errorLabel;

    UIButton *retry = MHPillButton(@"Повторить", MHColorAccent(), self, @selector(reloadHome));
    retry.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *openSite = MHPillButton(@"Открыть сайт", MHColorSecondary(), self, @selector(openStoreSite));
    openSite.translatesAutoresizingMaskIntoConstraints = NO;
    self.errorWebButton = openSite;

    [errorCard addSubview:errorLabel];
    [errorCard addSubview:retry];
    [errorCard addSubview:openSite];
    [NSLayoutConstraint activateConstraints:@[
        [errorLabel.leadingAnchor constraintEqualToAnchor:errorCard.leadingAnchor constant:14.0],
        [errorLabel.topAnchor constraintEqualToAnchor:errorCard.topAnchor constant:13.0],
        [errorLabel.trailingAnchor constraintEqualToAnchor:errorCard.trailingAnchor constant:-14.0],

        [retry.leadingAnchor constraintEqualToAnchor:errorCard.leadingAnchor constant:14.0],
        [retry.topAnchor constraintEqualToAnchor:errorLabel.bottomAnchor constant:9.0],
        [retry.bottomAnchor constraintEqualToAnchor:errorCard.bottomAnchor constant:-12.0],

        [openSite.leadingAnchor constraintEqualToAnchor:retry.trailingAnchor constant:8.0],
        [openSite.centerYAnchor constraintEqualToAnchor:retry.centerYAnchor],
        [openSite.trailingAnchor constraintLessThanOrEqualToAnchor:errorCard.trailingAnchor constant:-14.0],
    ]];
    [self.contentStack addArrangedSubview:errorCard];

    MHProductStripView *hits = [[MHProductStripView alloc] initWithTitle:@"Хиты и скидки"];
    hits.hidden = YES;
    hits.onProductSelected = ^(MHProduct *product) {
        [self openProduct:product];
    };
    hits.onSeeAll = ^{
        [self openListingWithQuery:@"хиты продаж" title:@"Хиты и скидки"];
    };
    self.hitsStrip = hits;
    [self.contentStack addArrangedSubview:hits];

    MHProductStripView *recent = [[MHProductStripView alloc] initWithTitle:@"Недавно смотрели"];
    recent.hidden = YES;
    recent.onProductSelected = ^(MHProduct *product) {
        [self openProduct:product];
    };
    self.recentStrip = recent;
    [self.contentStack addArrangedSubview:recent];
}

- (void)setupFooter {
    UILabel *footer = [[UILabel alloc] initWithFrame:CGRectZero];
    footer.translatesAutoresizingMaskIntoConstraints = NO;
    footer.text = @"Цены и наличие — с сайтов магазинов. Приложение не является официальным клиентом Ozon, Wildberries или Яндекса.";
    footer.font = MHFont(10.5, UIFontWeightRegular);
    footer.textColor = MHColorSecondary();
    footer.textAlignment = NSTextAlignmentCenter;
    footer.numberOfLines = 0;
    [self.contentStack addArrangedSubview:footer];
}

- (void)setupLoadingView {
    MHLoadingView *loading = [[MHLoadingView alloc] initWithFrame:CGRectZero];
    loading.translatesAutoresizingMaskIntoConstraints = NO;
    loading.hidden = YES;
    self.loadingView = loading;
    [self.view addSubview:loading];
    [NSLayoutConstraint activateConstraints:@[
        [loading.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [loading.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [loading.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [loading.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

#pragma mark - Данные

- (void)reloadHome {
    if (self.loading) {
        return;
    }
    self.loading = YES;
    if (!self.loaded) {
        [self.loadingView start];
    }
    self.errorCard.hidden = YES;

    __weak typeof(self) weakSelf = self;
    NSString *storeIdentifier = self.store.identifier;
    MHLog(@"home load begin %@", storeIdentifier);
    [[self adapter] loadHomeProductsWithCompletion:^(NSArray<MHProduct *> *products, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (![[MHStoreSession sharedSession].activeStore.identifier isEqualToString:storeIdentifier]) {
                return;
            }
            MHLog(@"home load done %@ count=%lu err=%@", storeIdentifier, (unsigned long)products.count, error.localizedDescription ?: @"-");
            strongSelf.loading = NO;
            strongSelf.loaded = YES;
            [strongSelf.loadingView stop];
            [strongSelf.refreshControl endRefreshing];

            if (products.count > 0) {
                strongSelf.homeProducts = products;
                [strongSelf.hitsStrip setProducts:products];
                strongSelf.hitsStrip.hidden = NO;
                strongSelf.errorCard.hidden = YES;
            } else {
                strongSelf.homeProducts = @[];
                [strongSelf.hitsStrip setProducts:@[]];
                strongSelf.hitsStrip.hidden = YES;
                strongSelf.errorCard.hidden = NO;
                strongSelf.errorLabel.text = error.localizedDescription ?: @"Не удалось загрузить подборку. Проверьте подключение и попробуйте ещё раз.";
            }
        });
    }];
}

- (void)reloadRecentProducts {
    NSArray<MHProduct *> *all = [[MHStoreSession sharedSession] recentProducts];
    NSMutableArray<MHProduct *> *filtered = [NSMutableArray array];
    for (MHProduct *product in all) {
        if ([product.storeIdentifier isEqualToString:self.store.identifier]) {
            [filtered addObject:product];
        }
    }
    [self.recentStrip setProducts:filtered];
    self.recentStrip.hidden = filtered.count == 0;
}

- (void)pullToRefresh {
    [self reloadHome];
}

#pragma mark - Действия

- (void)updateHero {
    MHStore *store = self.store;
    self.heroGradient.colors = @[ (id)store.tintColor.CGColor, (id)[self darkerColor:store.tintColor].CGColor ];
    self.heroStoreLabel.text = [NSString stringWithFormat:@"Сейчас: %@", store.name];
    [self.heroSearchButton setTitle:[NSString stringWithFormat:@"Искать на %@", store.shortName] forState:UIControlStateNormal];
    [self.heroSearchButton setTitleColor:store.tintColor forState:UIControlStateNormal];
    self.heroSearchButton.tintColor = store.tintColor;
}

- (UIColor *)darkerColor:(UIColor *)color {
    CGFloat red = 0.0, green = 0.0, blue = 0.0, alpha = 1.0;
    if (![color getRed:&red green:&green blue:&blue alpha:&alpha]) {
        return color;
    }
    return [UIColor colorWithRed:red * 0.62 green:green * 0.62 blue:blue * 0.62 alpha:1.0];
}

- (void)startSearch {
    [self openListingWithQuery:nil title:@"Поиск"];
}

- (void)openStoreSite {
    [self presentStoreWeb:self.store.homeURLString title:self.store.name];
}

- (void)openAccount {
    if (self.tabBarController) {
        self.tabBarController.selectedIndex = 4;
        return;
    }
    MHAccountViewController *account = [[MHAccountViewController alloc] init];
    [self.navigationController pushViewController:account animated:YES];
}

- (void)openListingWithQuery:(NSString *)query title:(NSString *)title {
    MHListingViewController *listing = [[MHListingViewController alloc] initWithQuery:query title:title];
    [self.navigationController pushViewController:listing animated:YES];
}

- (void)showAllCategories {
    MHCategoryViewController *controller = [[MHCategoryViewController alloc] init];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)showMenu {
    MHStore *store = self.store;
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:nil
                                            message:nil
                                     preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;

    [sheet addAction:[UIAlertAction actionWithTitle:@"Поиск" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf startSearch];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Избранное на сайте" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf presentStoreWeb:store.favoritesURLString title:@"Избранное на сайте"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Заказы на сайте" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf presentStoreWeb:store.ordersURLString title:@"Заказы на сайте"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Корзина" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf presentStoreWeb:store.cartURLString title:@"Корзина"];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Открыть сайт магазина" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf presentStoreWeb:store.homeURLString title:store.name];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Войти" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf presentAuth];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Обновить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        [weakSelf reloadHome];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:sheet animated:YES completion:nil];
}

- (void)storeDidChange {
    self.categories = [MHStoreAdapter categoriesForStore:self.store];
    [self.categoriesCollection reloadData];
    [self updateHero];
    [self reloadRecentProducts];
    [self reloadHome];
}

#pragma mark - UICollectionView

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.categories.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MHCategoryCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MHCategoryCell"
                                                                    forIndexPath:indexPath];
    [cell configureWithCategory:self.categories[indexPath.item]];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.item >= (NSInteger)self.categories.count) {
        return;
    }
    MHCategory *category = self.categories[indexPath.item];
    MHListingViewController *listing = [[MHListingViewController alloc] initWithCategory:category];
    [self.navigationController pushViewController:listing animated:YES];
}

@end
