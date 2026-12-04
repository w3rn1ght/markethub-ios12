#import "MHCategoryViewController.h"

#import "MHCategoryCell.h"
#import "MHListingViewController.h"
#import "MHStoreAdapter.h"
#import "MHTheme.h"

#import <math.h>

@interface MHCategoryViewController () <UISearchBarDelegate,
                                        UICollectionViewDataSource,
                                        UICollectionViewDelegateFlowLayout>

@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIScrollView *chipsScroll;
@property (nonatomic, strong) UIStackView *chipsStack;
@property (nonatomic, strong) UILabel *sectionLabel;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, copy) NSArray<MHCategory *> *categories;
@property (nonatomic, copy) NSArray<NSString *> *popularQueries;

@end

@implementation MHCategoryViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.title = @"Каталог";
    self.popularQueries = @[ @"iPhone", @"Кроссовки", @"Наушники", @"Кофе", @"Игрушки", @"Косметика" ];
    self.categories = [MHStoreAdapter categoriesForStore:self.store];

    [self setupSearchBar];
    [self setupChips];
    [self setupSectionLabel];
    [self setupCollectionView];
    [self buildChips];
}

#pragma mark - UI

- (void)setupSearchBar {
    UISearchBar *searchBar = [[UISearchBar alloc] initWithFrame:CGRectZero];
    searchBar.translatesAutoresizingMaskIntoConstraints = NO;
    searchBar.searchBarStyle = UISearchBarStyleMinimal;
    searchBar.placeholder = @"Поиск по каталогу";
    searchBar.returnKeyType = UIReturnKeySearch;
    searchBar.delegate = self;
    self.searchBar = searchBar;
    [self.view addSubview:searchBar];

    [NSLayoutConstraint activateConstraints:@[
        [searchBar.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [searchBar.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:6.0],
        [searchBar.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-6.0],
        [searchBar.heightAnchor constraintEqualToConstant:50.0],
    ]];
}

- (void)setupChips {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.showsHorizontalScrollIndicator = NO;
    scroll.alwaysBounceHorizontal = YES;
    self.chipsScroll = scroll;

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.alignment = UIStackViewAlignmentCenter;
    stack.spacing = 8.0;
    self.chipsStack = stack;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:12.0],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-12.0],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [stack.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor],
    ]];

    [self.view addSubview:scroll];
    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.searchBar.bottomAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.heightAnchor constraintEqualToConstant:42.0],
    ]];
}

- (void)buildChips {
    for (UIView *view in [self.chipsStack.arrangedSubviews copy]) {
        [self.chipsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    for (NSInteger index = 0; index < (NSInteger)self.popularQueries.count; index++) {
        NSString *query = self.popularQueries[index];
        UIButton *chip = MHPillButton(query, self.store.tintColor, self, @selector(chipTapped:));
        chip.tag = index;
        chip.titleLabel.font = MHFont(12.5, UIFontWeightSemibold);
        [self.chipsStack addArrangedSubview:chip];
    }
}

- (void)setupSectionLabel {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = @"Категории";
    label.font = MHFont(19.0, UIFontWeightBold);
    label.textColor = MHColorText();
    self.sectionLabel = label;
    [self.view addSubview:label];

    [NSLayoutConstraint activateConstraints:@[
        [label.topAnchor constraintEqualToAnchor:self.chipsScroll.bottomAnchor constant:8.0],
        [label.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16.0],
        [label.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16.0],
    ]];
}

- (void)setupCollectionView {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.scrollDirection = UICollectionViewScrollDirectionVertical;
    layout.minimumLineSpacing = 10.0;
    layout.minimumInteritemSpacing = 10.0;
    layout.sectionInset = UIEdgeInsetsMake(8.0, 12.0, 24.0, 12.0);

    UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    collection.translatesAutoresizingMaskIntoConstraints = NO;
    collection.backgroundColor = MHColorBackground();
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:[MHCategoryCell class] forCellWithReuseIdentifier:@"MHCategoryCell"];
    self.collectionView = collection;
    [self.view addSubview:collection];

    [NSLayoutConstraint activateConstraints:@[
        [collection.topAnchor constraintEqualToAnchor:self.sectionLabel.bottomAnchor constant:6.0],
        [collection.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [collection.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [collection.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

#pragma mark - Действия

- (void)chipTapped:(UIButton *)button {
    if (button.tag < 0 || button.tag >= (NSInteger)self.popularQueries.count) {
        return;
    }
    NSString *query = self.popularQueries[button.tag];
    [self openListingWithQuery:query];
}

- (void)openListingWithQuery:(NSString *)query {
    MHListingViewController *listing = [[MHListingViewController alloc] initWithQuery:query title:query];
    [self.navigationController pushViewController:listing animated:YES];
}

- (void)storeDidChange {
    self.categories = [MHStoreAdapter categoriesForStore:self.store];
    [self.collectionView reloadData];
    [self buildChips];
}

#pragma mark - UISearchBarDelegate

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
    NSString *text = [searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) {
        return;
    }
    [self openListingWithQuery:text];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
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
    MHListingViewController *listing =
        [[MHListingViewController alloc] initWithCategory:self.categories[indexPath.item]];
    [self.navigationController pushViewController:listing animated:YES];
}

- (CGSize)collectionView:(UICollectionView *)collectionView
                    layout:(UICollectionViewLayout *)collectionViewLayout
    sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    CGFloat side = collectionView.bounds.size.width;
    NSInteger columns = (NSInteger)floor(side / 120.0);
    columns = MAX(3, MIN(6, columns));
    CGFloat spacing = 24.0 + 10.0 * (columns - 1);
    CGFloat width = floor((side - spacing) / columns);
    return CGSizeMake(width, width + 34.0);
}

@end
