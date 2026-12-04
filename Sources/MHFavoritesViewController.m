#import "MHFavoritesViewController.h"

#import "MHFavoritesStore.h"
#import "MHProductCell.h"
#import "MHStateViews.h"
#import "MHStoreAdapter.h"
#import "MHStoreSession.h"
#import "MHTheme.h"

#import "MHDiagnostics.h"

typedef NS_ENUM(NSInteger, MHFavoritesMode) {
    MHFavoritesModeLocal = 0,
    MHFavoritesModeSite = 1,
};

@interface MHFavoritesViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>

@property (nonatomic, strong) UISegmentedControl *segmentedControl;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) MHLoadingView *loadingView;
@property (nonatomic, strong, nullable) UIView *stateView;

@property (nonatomic, copy) NSArray<MHProduct *> *localProducts;
@property (nonatomic, copy) NSArray<MHProduct *> *siteProducts;
@property (nonatomic, assign) MHFavoritesMode mode;
@property (nonatomic, assign) BOOL siteLoaded;
@property (nonatomic, assign) BOOL loading;

@end

@implementation MHFavoritesViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.title = @"Избранное";
    self.mode = MHFavoritesModeLocal;
    self.localProducts = @[];
    self.siteProducts = @[];

    [self setupSegmentedControl];
    [self setupCollectionView];
    [self setupLoadingView];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(favoritesChanged)
                                                 name:MHFavoritesStoreDidChangeNotification
                                               object:nil];

    [self reloadLocalProducts];
}

#pragma mark - UI

- (void)setupSegmentedControl {
    UISegmentedControl *control =
        [[UISegmentedControl alloc] initWithItems:@[ @"В приложении", @"На сайте" ]];
    control.translatesAutoresizingMaskIntoConstraints = NO;
    control.selectedSegmentIndex = 0;
    control.tintColor = self.store.tintColor;
    [control addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    [control setTitleTextAttributes:@{ NSFontAttributeName: MHFont(12.5, UIFontWeightSemibold) }
                           forState:UIControlStateNormal];
    self.segmentedControl = control;
    [self.view addSubview:control];

    [NSLayoutConstraint activateConstraints:@[
        [control.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:10.0],
        [control.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:12.0],
        [control.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12.0],
        [control.heightAnchor constraintEqualToConstant:32.0],
    ]];
}

- (void)setupCollectionView {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.scrollDirection = UICollectionViewScrollDirectionVertical;
    layout.minimumLineSpacing = 12.0;
    layout.minimumInteritemSpacing = 10.0;
    layout.sectionInset = UIEdgeInsetsMake(12.0, 12.0, 26.0, 12.0);

    UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    collection.translatesAutoresizingMaskIntoConstraints = NO;
    collection.backgroundColor = MHColorBackground();
    collection.alwaysBounceVertical = YES;
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:[MHProductCell class] forCellWithReuseIdentifier:@"MHProductCell"];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(pullToRefresh) forControlEvents:UIControlEventValueChanged];
    [collection addSubview:refresh];

    self.collectionView = collection;
    [self.view addSubview:collection];

    [NSLayoutConstraint activateConstraints:@[
        [collection.topAnchor constraintEqualToAnchor:self.segmentedControl.bottomAnchor constant:4.0],
        [collection.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [collection.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [collection.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)setupLoadingView {
    MHLoadingView *loading = [[MHLoadingView alloc] initWithFrame:CGRectZero];
    loading.translatesAutoresizingMaskIntoConstraints = NO;
    loading.hidden = YES;
    self.loadingView = loading;
    [self.view addSubview:loading];

    [NSLayoutConstraint activateConstraints:@[
        [loading.topAnchor constraintEqualToAnchor:self.segmentedControl.bottomAnchor],
        [loading.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [loading.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [loading.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

#pragma mark - Состояния

- (void)showStateTitle:(NSString *)title
               message:(NSString *)message
           buttonTitle:(nullable NSString *)buttonTitle
                action:(nullable void (^)(void))action {
    [self hideState];
    MHEmptyStateView *state = [[MHEmptyStateView alloc] initWithTitle:title
                                                              message:message
                                                          buttonTitle:buttonTitle
                                                               action:action];
    state.translatesAutoresizingMaskIntoConstraints = NO;
    self.stateView = state;
    [self.view insertSubview:state belowSubview:self.loadingView];
    [NSLayoutConstraint activateConstraints:@[
        [state.topAnchor constraintEqualToAnchor:self.segmentedControl.bottomAnchor],
        [state.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [state.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [state.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
    self.collectionView.hidden = YES;
}

- (void)hideState {
    [self.stateView removeFromSuperview];
    self.stateView = nil;
    self.collectionView.hidden = NO;
}

- (void)endRefreshing {
    for (UIView *view in self.collectionView.subviews) {
        if ([view isKindOfClass:[UIRefreshControl class]]) {
            [(UIRefreshControl *)view endRefreshing];
        }
    }
}

#pragma mark - Данные

- (NSArray<MHProduct *> *)visibleProducts {
    return self.mode == MHFavoritesModeLocal ? self.localProducts : self.siteProducts;
}

- (void)reloadLocalProducts {
    self.localProducts = [[MHFavoritesStore sharedStore] productsForStoreIdentifier:self.store.identifier];
    if (self.mode == MHFavoritesModeLocal) {
        [self refreshVisible];
    }
}

- (void)loadSiteFavorites {
    if (self.loading) {
        return;
    }
    self.loading = YES;
    [self.loadingView start];
    [self hideState];

    __weak typeof(self) weakSelf = self;
    NSString *storeIdentifier = self.store.identifier;
    MHLog(@"favorites begin %@", storeIdentifier);
    [[self adapter] loadFavoritesWithCompletion:^(NSArray<MHProduct *> *products, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (![[MHStoreSession sharedSession].activeStore.identifier isEqualToString:storeIdentifier]) {
                return;
            }
            MHLog(@"favorites done %@ count=%lu", storeIdentifier, (unsigned long)products.count);
            strongSelf.loading = NO;
            strongSelf.siteLoaded = YES;
            [strongSelf.loadingView stop];
            [strongSelf endRefreshing];

            if (products.count > 0) {
                strongSelf.siteProducts = products;
                if (strongSelf.mode == MHFavoritesModeSite) {
                    [strongSelf refreshVisible];
                }
                return;
            }

            strongSelf.siteProducts = @[];
            [strongSelf.collectionView reloadData];
            if (strongSelf.mode == MHFavoritesModeSite) {
                NSString *message = error.localizedDescription;
                if (message.length == 0) {
                    message = [NSString stringWithFormat:@"Войдите в аккаунт %@, чтобы увидеть избранное на сайте.", strongSelf.store.name];
                }
                [strongSelf showStateTitle:@"Нужен вход в аккаунт"
                                   message:message
                               buttonTitle:@"Войти"
                                    action:^{
                    [strongSelf presentAuth];
                }];
            }
        });
    }];
}

- (void)refreshVisible {
    [self hideState];
    [self.collectionView reloadData];
    if ([self visibleProducts].count > 0) {
        return;
    }
    if (self.mode == MHFavoritesModeLocal) {
        [self showStateTitle:@"В избранном пусто"
                     message:@"Нажимайте сердечко на карточках товаров — они появятся здесь и будут доступны без входа в аккаунт."
                 buttonTitle:nil
                      action:nil];
    } else if (self.siteLoaded) {
        [self showStateTitle:@"Пусто на сайте"
                     message:[NSString stringWithFormat:@"В избранном %@ пока нет товаров.", self.store.name]
                 buttonTitle:@"Обновить"
                      action:^{
            [self loadSiteFavorites];
        }];
    } else {
        [self showStateTitle:@"Избранное на сайте"
                     message:@"Загружаем избранное из вашего аккаунта."
                 buttonTitle:@"Загрузить"
                      action:^{
            [self loadSiteFavorites];
        }];
    }
}

- (void)pullToRefresh {
    if (self.mode == MHFavoritesModeLocal) {
        [self reloadLocalProducts];
        [self endRefreshing];
    } else {
        [self loadSiteFavorites];
    }
}

#pragma mark - Действия

- (void)modeChanged {
    self.mode = (MHFavoritesMode)self.segmentedControl.selectedSegmentIndex;
    [self hideState];
    [self.collectionView reloadData];
    if (self.mode == MHFavoritesModeLocal) {
        [self reloadLocalProducts];
        [self refreshVisible];
    } else if (self.siteLoaded) {
        [self refreshVisible];
    } else {
        [self loadSiteFavorites];
    }
}

- (void)favoritesChanged {
    [self reloadLocalProducts];
}

- (void)storeDidChange {
    self.segmentedControl.tintColor = self.store.tintColor;
    self.siteLoaded = NO;
    self.siteProducts = @[];
    self.localProducts = @[];
    [self reloadLocalProducts];
    if (self.mode == MHFavoritesModeSite) {
        [self loadSiteFavorites];
    }
}

#pragma mark - UICollectionView

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return [self visibleProducts].count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MHProductCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MHProductCell"
                                                                    forIndexPath:indexPath];
    NSArray<MHProduct *> *items = [self visibleProducts];
    if (indexPath.item < (NSInteger)items.count) {
        [cell configureWithProduct:items[indexPath.item]];
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSArray<MHProduct *> *items = [self visibleProducts];
    if (indexPath.item < (NSInteger)items.count) {
        [self openProduct:items[indexPath.item]];
    }
}

- (CGSize)collectionView:(UICollectionView *)collectionView
                    layout:(UICollectionViewLayout *)collectionViewLayout
    sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat side = collectionView.bounds.size.width;
    NSInteger columns = (NSInteger)floor(side / 190.0);
    columns = MAX(2, MIN(4, columns));
    CGFloat spacing = 24.0 + 10.0 * (columns - 1);
    CGFloat width = floor((side - spacing) / columns);
    if (width < 120.0) {
        width = MAX(side - 24.0, 120.0);
    }
    return CGSizeMake(width, width + 96.0);
}

@end
