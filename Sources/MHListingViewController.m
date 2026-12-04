#import "MHListingViewController.h"

#import "MHProductCell.h"
#import "MHStateViews.h"
#import "MHStoreSession.h"
#import "MHTheme.h"
#import <Foundation/Foundation.h>

#import "MHDiagnostics.h"

#import <float.h>

typedef NS_ENUM(NSInteger, MHListingSort) {
    MHListingSortPopular = 0,
    MHListingSortCheap = 1,
    MHListingSortExpensive = 2,
    MHListingSortRating = 3,
};

static double MHListingPriceValue(NSString *text) {
    if (![text isKindOfClass:[NSString class]] || text.length == 0) {
        return -1.0;
    }
    NSMutableString *cleaned = [NSMutableString string];
    for (NSUInteger index = 0; index < text.length; index++) {
        unichar character = [text characterAtIndex:index];
        if ((character >= '0' && character <= '9') || character == '.' || character == ',') {
            [cleaned appendFormat:@"%C", (unichar)(character == ',' ? '.' : character)];
        }
    }
    return cleaned.length > 0 ? cleaned.doubleValue : -1.0;
}

static double MHListingRatingValue(NSString *text) {
    if (![text isKindOfClass:[NSString class]] || text.length == 0) {
        return -1.0;
    }
    NSString *normalized = [text stringByReplacingOccurrencesOfString:@"," withString:@"."];
    NSScanner *scanner = [NSScanner scannerWithString:normalized];
    double value = -1.0;
    if ([scanner scanDouble:&value]) {
        return value;
    }
    return -1.0;
}

@interface MHListingViewController () <UISearchBarDelegate,
                                       UICollectionViewDataSource,
                                       UICollectionViewDelegateFlowLayout>

@property (nonatomic, copy, nullable) NSString *query;
@property (nonatomic, copy) NSString *headerTitle;
@property (nonatomic, copy, nullable) NSArray<MHProduct *> *preloadedProducts;

@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UISegmentedControl *sortControl;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) MHLoadingView *loadingView;
@property (nonatomic, strong, nullable) UIView *stateView;

@property (nonatomic, copy) NSArray<MHProduct *> *products;
@property (nonatomic, assign) MHListingSort sort;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;

@end

@implementation MHListingViewController

- (instancetype)initWithQuery:(NSString *)query title:(NSString *)title {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _query = [query copy];
        _headerTitle = [title copy] ?: @"Поиск";
        _products = @[];
    }
    return self;
}

- (instancetype)initWithCategory:(MHCategory *)category {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _query = [category.query copy];
        _headerTitle = [category.title copy] ?: @"Категория";
        _products = @[];
    }
    return self;
}

- (instancetype)initWithProducts:(NSArray<MHProduct *> *)products title:(NSString *)title {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _preloadedProducts = [products copy] ?: @[];
        _headerTitle = [title copy] ?: @"Товары";
        _products = _preloadedProducts;
        _loaded = YES;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.title = self.headerTitle.length > 0 ? self.headerTitle : @"Поиск";

    [self setupSearchBar];
    [self setupSortControl];
    [self setupCollectionView];
    [self setupLoadingView];

    if (self.preloadedProducts) {
        [self reloadVisibleProducts];
    } else {
        [self loadProducts];
    }
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (self.preloadedProducts == nil && self.query.length == 0) {
        [self.searchBar becomeFirstResponder];
    }
}

#pragma mark - UI

- (void)setupSearchBar {
    UISearchBar *searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    searchBar.translatesAutoresizingMaskIntoConstraints = NO;
    searchBar.searchBarStyle = UISearchBarStyleMinimal;
    searchBar.placeholder = @"Что найти?";
    searchBar.returnKeyType = UIReturnKeySearch;
    searchBar.autocapitalizationType = UITextAutocapitalizationTypeNone;
    searchBar.autocorrectionType = UITextAutocorrectionTypeNo;
    searchBar.delegate = self;
    searchBar.text = self.query;
    self.searchBar = searchBar;
    [self.view addSubview:searchBar];

    [NSLayoutConstraint activateConstraints:@[
        [searchBar.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [searchBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:6.0],
        [searchBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-6.0],
        [searchBar.heightAnchor constraintEqualToConstant:50.0],
    ]];
}

- (void)setupSortControl {
    UISegmentedControl *control =
        [[UISegmentedControl alloc] initWithItems:@[ @"Популярные", @"Дешевле", @"Дороже", @"Рейтинг" ]];
    control.translatesAutoresizingMaskIntoConstraints = NO;
    control.selectedSegmentIndex = 0;
    control.tintColor = self.store.tintColor;
    control.hidden = self.preloadedProducts != nil;
    [control addTarget:self action:@selector(sortChanged) forControlEvents:UIControlEventValueChanged];

    UIFont *font = MHFont(11.5, UIFontWeightSemibold);
    [control setTitleTextAttributes:@{ NSFontAttributeName: font } forState:UIControlStateNormal];

    self.sortControl = control;
    [self.view addSubview:control];

    [NSLayoutConstraint activateConstraints:@[
        [control.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor constant:2.0],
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
    collection.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:[MHProductCell class] forCellWithReuseIdentifier:@"MHProductCell"];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(pullToRefresh) forControlEvents:UIControlEventValueChanged];
    [collection addSubview:refresh];

    self.collectionView = collection;
    [self.view addSubview:collection];

    [NSLayoutConstraint activateConstraints:@[
        [collection.topAnchor constraintEqualToAnchor:self.sortControl.bottomAnchor constant:2.0],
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
        [loading.topAnchor constraintEqualToAnchor:self.sortControl.bottomAnchor],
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
        [state.topAnchor constraintEqualToAnchor:self.sortControl.bottomAnchor],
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

#pragma mark - Данные

- (void)loadProducts {
    if (self.loading || self.preloadedProducts) {
        return;
    }
    self.loading = YES;
    [self.loadingView start];
    [self hideState];

    __weak typeof(self) weakSelf = self;
    NSString *storeIdentifier = self.store.identifier;
    void (^completion)(NSArray<MHProduct *> *, NSError *) = ^(NSArray<MHProduct *> *products, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (![[MHStoreSession sharedSession].activeStore.identifier isEqualToString:storeIdentifier]) {
                return;
            }
            MHLog(@"listing done %@ count=%lu", storeIdentifier, (unsigned long)products.count);
            strongSelf.loading = NO;
            strongSelf.loaded = YES;
            [strongSelf.loadingView stop];
            [strongSelf endRefreshing];

            if (products.count > 0) {
                strongSelf.products = products;
                [strongSelf reloadVisibleProducts];
                return;
            }

            strongSelf.products = @[];
            [strongSelf.collectionView reloadData];
            NSString *message = error.localizedDescription;
            if (message.length == 0) {
                message = strongSelf.query.length > 0
                    ? [NSString stringWithFormat:@"По запросу «%@» ничего не нашлось. Попробуйте сформулировать иначе.", strongSelf.query]
                    : @"Магазин не вернул товары. Попробуйте обновить позже.";
            }
            [strongSelf showStateTitle:@"Товары не нашлись"
                               message:message
                           buttonTitle:@"Повторить"
                                action:^{
                [strongSelf loadProducts];
            }];
        });
    };

    id<MHStoreAdapter> adapter = self.adapter;
    MHLog(@"listing begin %@ query=%@", storeIdentifier, self.query ?: @"-");
    if (self.query.length > 0) {
        [adapter searchProductsWithQuery:self.query completion:completion];
    } else {
        [adapter loadHomeProductsWithCompletion:completion];
    }
}

- (void)pullToRefresh {
    if (self.preloadedProducts) {
        [self reloadVisibleProducts];
        [self endRefreshing];
        return;
    }
    self.loading = NO;
    [self loadProducts];
}

- (void)endRefreshing {
    for (UIView *view in self.collectionView.subviews) {
        if ([view isKindOfClass:[UIRefreshControl class]]) {
            [(UIRefreshControl *)view endRefreshing];
        }
    }
}

- (NSArray<MHProduct *> *)sortedProducts {
    NSArray<MHProduct *> *source = self.products ?: @[];
    if (self.sort == MHListingSortPopular || source.count < 2) {
        return source;
    }

    return [source sortedArrayUsingComparator:^NSComparisonResult(MHProduct *left, MHProduct *right) {
        if (self.sort == MHListingSortRating) {
            double leftRating = MHListingRatingValue(left.ratingText);
            double rightRating = MHListingRatingValue(right.ratingText);
            if (leftRating == rightRating) {
                return NSOrderedSame;
            }
            return leftRating > rightRating ? NSOrderedAscending : NSOrderedDescending;
        }
        double leftPrice = MHListingPriceValue(left.priceText);
        double rightPrice = MHListingPriceValue(right.priceText);
        if (leftPrice < 0) leftPrice = DBL_MAX;
        if (rightPrice < 0) rightPrice = DBL_MAX;
        if (leftPrice == rightPrice) {
            return NSOrderedSame;
        }
        BOOL ascending = self.sort == MHListingSortCheap;
        if (ascending) {
            return leftPrice < rightPrice ? NSOrderedAscending : NSOrderedDescending;
        }
        return leftPrice > rightPrice ? NSOrderedAscending : NSOrderedDescending;
    }];
}

- (void)reloadVisibleProducts {
    [self hideState];
    [self.collectionView reloadData];
    if (self.products.count == 0 && self.loaded) {
        [self showStateTitle:@"Здесь пока пусто"
                     message:@"Попробуйте другой запрос или откройте категорию."
                 buttonTitle:nil
                      action:nil];
    }
}

#pragma mark - Действия

- (void)sortChanged {
    self.sort = (MHListingSort)self.sortControl.selectedSegmentIndex;
    [self reloadVisibleProducts];
}

- (void)storeDidChange {
    self.sortControl.tintColor = self.store.tintColor;
    if (self.preloadedProducts) {
        return;
    }
    self.loading = NO;
    [self loadProducts];
}

#pragma mark - UISearchBarDelegate

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *text = [searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
        return;
    }
    self.query = text;
    self.headerTitle = text;
    self.title = text;
    self.loaded = NO;
    self.loading = NO;
    [self loadProducts];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}

#pragma mark - UICollectionView

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.sortedProducts.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MHProductCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MHProductCell"
                                                                    forIndexPath:indexPath];
    NSArray<MHProduct *> *items = self.sortedProducts;
    if (indexPath.item < (NSInteger)items.count) {
        [cell configureWithProduct:items[indexPath.item]];
    }
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    NSArray<MHProduct *> *items = self.sortedProducts;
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
