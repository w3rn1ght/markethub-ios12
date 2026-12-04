#import "MHProductViewController.h"

#import "MHFavoritesStore.h"
#import "MHImageLoader.h"
#import "MHStateViews.h"
#import "MHStoreAdapter.h"
#import "MHStoreCatalog.h"
#import "MHStoreSession.h"
#import "MHTheme.h"

#import "MHDiagnostics.h"

#import <math.h>

@interface MHGalleryCell : UICollectionViewCell
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *placeholderLabel;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@property (nonatomic, copy) NSString *currentURLString;
- (void)configureWithURLString:(NSString *)urlString letter:(NSString *)letter;
@end

@implementation MHGalleryCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.backgroundColor = MHColorChip();

        UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
        imageView.translatesAutoresizingMaskIntoConstraints = NO;
        imageView.contentMode = UIViewContentModeScaleAspectFit;
        imageView.clipsToBounds = YES;
        self.imageView = imageView;
        [self.contentView addSubview:imageView];

        UILabel *placeholder = [[UILabel alloc] initWithFrame:CGRectZero];
        placeholder.translatesAutoresizingMaskIntoConstraints = NO;
        placeholder.font = MHFont(74.0, UIFontWeightHeavy);
        placeholder.textColor = MHColorSecondary();
        placeholder.textAlignment = NSTextAlignmentCenter;
        self.placeholderLabel = placeholder;
        [self.contentView addSubview:placeholder];

        UIActivityIndicatorView *spinner =
            [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        spinner.translatesAutoresizingMaskIntoConstraints = NO;
        spinner.hidesWhenStopped = YES;
        self.spinner = spinner;
        [self.contentView addSubview:spinner];

        [NSLayoutConstraint activateConstraints:@[
            [imageView.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
            [imageView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
            [imageView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
            [imageView.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor],

            [placeholder.centerXAnchor constraintEqualToAnchor:self.contentView.centerXAnchor],
            [placeholder.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],

            [spinner.centerXAnchor constraintEqualToAnchor:self.contentView.centerXAnchor],
            [spinner.centerYAnchor constraintEqualToAnchor:self.contentView.centerYAnchor],
        ]];
    }
    return self;
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.imageView.image = nil;
    self.currentURLString = nil;
    [self.spinner stopAnimating];
}

- (void)configureWithURLString:(NSString *)urlString letter:(NSString *)letter {
    self.currentURLString = urlString ?: @"";
    self.imageView.image = nil;
    self.placeholderLabel.text = letter.length > 0 ? letter : @"•";
    self.placeholderLabel.hidden = NO;

    if (urlString.length == 0) {
        [self.spinner stopAnimating];
        return;
    }

    UIImage *cached = [[MHImageLoader sharedLoader] cachedImageForURLString:urlString];
    if (cached) {
        self.imageView.image = cached;
        self.placeholderLabel.hidden = YES;
        [self.spinner stopAnimating];
        return;
    }

    [self.spinner startAnimating];
    __weak typeof(self) weakSelf = self;
    [[MHImageLoader sharedLoader] loadImageFromURLString:urlString completion:^(UIImage *image, BOOL fromCache) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || ![strongSelf.currentURLString isEqualToString:urlString]) {
            return;
        }
        [strongSelf.spinner stopAnimating];
        if (image) {
            strongSelf.imageView.image = image;
            strongSelf.placeholderLabel.hidden = YES;
        }
    }];
}

@end

@interface MHProductViewController () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>

@property (nonatomic, strong) MHProduct *product;
@property (nonatomic, copy) NSArray<NSString *> *galleryImages;

@property (nonatomic, strong) UIScrollView *scrollView;
@property (nonatomic, strong) UIStackView *contentStack;

@property (nonatomic, strong) UICollectionView *galleryCollectionView;
@property (nonatomic, strong) UICollectionViewFlowLayout *galleryLayout;
@property (nonatomic, strong) NSLayoutConstraint *galleryHeightConstraint;
@property (nonatomic, strong) UIPageControl *pageControl;
@property (nonatomic, assign) CGFloat galleryWidth;

@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *brandLabel;
@property (nonatomic, strong) UILabel *priceLabel;
@property (nonatomic, strong) UILabel *oldPriceLabel;
@property (nonatomic, strong) UILabel *ratingLabel;
@property (nonatomic, strong) UILabel *feedbackLabel;

@property (nonatomic, strong) UIView *characteristicsContainer;
@property (nonatomic, strong) UIStackView *characteristicsStack;

@property (nonatomic, strong) UIView *descriptionContainer;
@property (nonatomic, strong) UILabel *descriptionLabel;

@property (nonatomic, strong) UIView *reviewsContainer;
@property (nonatomic, strong) UIStackView *reviewsStack;
@property (nonatomic, strong) UIButton *allReviewsButton;

@property (nonatomic, strong) UIButton *favoriteButton;
@property (nonatomic, strong) UIActivityIndicatorView *detailsSpinner;

@end

@implementation MHProductViewController

- (instancetype)initWithProduct:(MHProduct *)product {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _product = product;
        _galleryImages = product.imageURLStrings.count > 0
            ? product.imageURLStrings
            : (product.imageURLString.length > 0 ? @[ product.imageURLString ] : @[]);
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = [self store].shortName;

    UIActivityIndicatorView *spinner =
        [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    [spinner startAnimating];
    self.detailsSpinner = spinner;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithCustomView:spinner];

    [self setupScrollView];
    [self setupGallery];
    [self setupMainInfo];
    [self setupActions];
    [self setupCharacteristics];
    [self setupDescription];
    [self setupReviews];
    [self setupFooter];
    [self applyProduct:self.product];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(favoritesChanged)
                                                 name:MHFavoritesStoreDidChangeNotification
                                               object:nil];

    [[MHStoreSession sharedSession] addRecentProduct:self.product];
    [self loadDetails];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = self.view.bounds.size.width;
    if (width <= 0) {
        return;
    }
    // В портрете — квадрат по ширине, в ландшафте — не выше 60 % экрана.
    CGFloat minSide = 170.0;
    CGFloat maxSide = MAX(minSide, self.view.bounds.size.height * 0.6);
    CGFloat side = MIN(width, maxSide);
    if (side < minSide) side = MIN(width, minSide);
    if (fabs(width - self.galleryWidth) > 0.5 || fabs(side - self.galleryLayout.itemSize.height) > 0.5) {
        self.galleryWidth = width;
        self.galleryLayout.itemSize = CGSizeMake(width, side);
        self.galleryHeightConstraint.constant = side;
        [self.galleryLayout invalidateLayout];
    }
}

#pragma mark - Store

- (MHStore *)store {
    MHStore *store = [MHStoreCatalog storeWithIdentifier:self.product.storeIdentifier];
    return store ?: [super store];
}

- (id<MHStoreAdapter>)adapter {
    return [[MHStoreSession sharedSession] adapterForStore:[self store]];
}

#pragma mark - UI

- (void)setupScrollView {
    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.showsVerticalScrollIndicator = NO;
    self.scrollView = scroll;
    [self.view addSubview:scroll];

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 16.0;
    self.contentStack = stack;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24.0],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor],
    ]];
}

- (void)setupGallery {
    UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
    layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
    layout.minimumLineSpacing = 0.0;
    layout.minimumInteritemSpacing = 0.0;
    layout.itemSize = CGSizeMake(self.view.bounds.size.width, self.view.bounds.size.width);
    self.galleryLayout = layout;

    UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
    collection.translatesAutoresizingMaskIntoConstraints = NO;
    collection.backgroundColor = MHColorChip();
    collection.pagingEnabled = YES;
    collection.showsHorizontalScrollIndicator = NO;
    collection.dataSource = self;
    collection.delegate = self;
    [collection registerClass:[MHGalleryCell class] forCellWithReuseIdentifier:@"MHGalleryCell"];
    self.galleryCollectionView = collection;
    [self.contentStack addArrangedSubview:collection];

    CGFloat initialSide = self.view.bounds.size.width > 0 ? self.view.bounds.size.width : 300.0;
    self.galleryHeightConstraint = [collection.heightAnchor constraintEqualToConstant:initialSide];
    self.galleryHeightConstraint.active = YES;

    UIPageControl *page = [[UIPageControl alloc] initWithFrame:CGRectZero];
    page.translatesAutoresizingMaskIntoConstraints = NO;
    page.currentPageIndicatorTintColor = self.store.tintColor;
    page.pageIndicatorTintColor = MHColorSeparator();
    page.hidesForSinglePage = YES;
    page.userInteractionEnabled = NO;
    self.pageControl = page;
    [self.contentStack addArrangedSubview:page];
}

- (UIView *)paddedContainerWithSubviews:(NSArray<UIView *> *)subviews spacing:(CGFloat)spacing {
    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:subviews];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = spacing;
    [container addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.topAnchor constraintEqualToAnchor:container.topAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16.0],
        [stack.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16.0],
        [stack.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
    ]];
    return container;
}

- (void)setupMainInfo {
    UILabel *badge = [[UILabel alloc] initWithFrame:CGRectZero];
    badge.font = MHFont(11.0, UIFontWeightBold);
    badge.textColor = MHColorDanger();
    badge.hidden = YES;
    self.badgeLabel = badge;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.font = MHFont(20.0, UIFontWeightBold);
    title.textColor = MHColorText();
    title.numberOfLines = 0;
    self.titleLabel = title;

    UILabel *brand = [[UILabel alloc] initWithFrame:CGRectZero];
    brand.font = MHFont(11.5, UIFontWeightSemibold);
    brand.textColor = MHColorSecondary();
    self.brandLabel = brand;

    UILabel *price = [[UILabel alloc] initWithFrame:CGRectZero];
    price.font = MHFont(26.0, UIFontWeightHeavy);
    price.textColor = MHColorText();
    self.priceLabel = price;

    UILabel *oldPrice = [[UILabel alloc] initWithFrame:CGRectZero];
    oldPrice.font = MHFont(14.0, UIFontWeightRegular);
    oldPrice.textColor = MHColorSecondary();
    oldPrice.hidden = YES;
    self.oldPriceLabel = oldPrice;

    UIStackView *priceRow = [[UIStackView alloc] initWithArrangedSubviews:@[ price, oldPrice ]];
    priceRow.axis = UILayoutConstraintAxisHorizontal;
    priceRow.alignment = UIStackViewAlignmentFirstBaseline;
    priceRow.spacing = 8.0;

    UILabel *rating = [[UILabel alloc] initWithFrame:CGRectZero];
    rating.font = MHFont(13.0, UIFontWeightSemibold);
    rating.textColor = MHColorOrange();
    self.ratingLabel = rating;

    UILabel *feedback = [[UILabel alloc] initWithFrame:CGRectZero];
    feedback.font = MHFont(12.5, UIFontWeightRegular);
    feedback.textColor = MHColorSecondary();
    self.feedbackLabel = feedback;

    UIStackView *ratingRow = [[UIStackView alloc] initWithArrangedSubviews:@[ rating, feedback ]];
    ratingRow.axis = UILayoutConstraintAxisHorizontal;
    ratingRow.alignment = UIStackViewAlignmentCenter;
    ratingRow.spacing = 6.0;

    UIView *container = [self paddedContainerWithSubviews:@[ badge, title, brand, priceRow, ratingRow ]
                                                  spacing:7.0];
    [self.contentStack addArrangedSubview:container];
}

- (void)setupActions {
    UIButton *buy = [UIButton buttonWithType:UIButtonTypeCustom];
    buy.translatesAutoresizingMaskIntoConstraints = NO;
    [buy setTitle:@"Купить на сайте" forState:UIControlStateNormal];
    [buy setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    buy.titleLabel.font = MHFont(15.0, UIFontWeightSemibold);
    buy.backgroundColor = self.store.tintColor;
    buy.layer.cornerRadius = 13.0;
    buy.contentEdgeInsets = UIEdgeInsetsMake(0, 16, 0, 16);
    [buy addTarget:self action:@selector(openStorePage) forControlEvents:UIControlEventTouchUpInside];
    [buy.heightAnchor constraintEqualToConstant:48.0].active = YES;

    UIButton *favorite = [UIButton buttonWithType:UIButtonTypeCustom];
    favorite.translatesAutoresizingMaskIntoConstraints = NO;
    favorite.backgroundColor = MHColorChip();
    favorite.layer.cornerRadius = 13.0;
    [favorite setImage:MHHeartIcon(20.0) forState:UIControlStateNormal];
    [favorite addTarget:self action:@selector(toggleFavorite) forControlEvents:UIControlEventTouchUpInside];
    [favorite.widthAnchor constraintEqualToConstant:48.0].active = YES;
    [favorite.heightAnchor constraintEqualToConstant:48.0].active = YES;
    self.favoriteButton = favorite;

    UIButton *share = [UIButton buttonWithType:UIButtonTypeCustom];
    share.translatesAutoresizingMaskIntoConstraints = NO;
    share.backgroundColor = MHColorChip();
    share.layer.cornerRadius = 13.0;
    share.tintColor = MHColorText();
    [share setImage:MHShareIcon(20.0) forState:UIControlStateNormal];
    [share addTarget:self action:@selector(shareProduct) forControlEvents:UIControlEventTouchUpInside];
    [share.widthAnchor constraintEqualToConstant:48.0].active = YES;
    [share.heightAnchor constraintEqualToConstant:48.0].active = YES;

    UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[ buy, favorite, share ]];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    row.axis = UILayoutConstraintAxisHorizontal;
    row.alignment = UIStackViewAlignmentFill;
    row.spacing = 10.0;

    UIView *container = [[UIView alloc] initWithFrame:CGRectZero];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:row];
    [NSLayoutConstraint activateConstraints:@[
        [row.topAnchor constraintEqualToAnchor:container.topAnchor],
        [row.leadingAnchor constraintEqualToAnchor:container.leadingAnchor constant:16.0],
        [row.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-16.0],
        [row.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
    ]];
    [self.contentStack addArrangedSubview:container];
    [self updateFavoriteButton];
}

- (void)setupCharacteristics {
    UILabel *header = [[UILabel alloc] initWithFrame:CGRectZero];
    header.text = @"Характеристики";
    header.font = MHFont(18.0, UIFontWeightBold);
    header.textColor = MHColorText();

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 9.0;
    self.characteristicsStack = stack;

    UIView *container = [self paddedContainerWithSubviews:@[ header, stack ] spacing:12.0];
    container.hidden = YES;
    self.characteristicsContainer = container;
    [self.contentStack addArrangedSubview:container];
}

- (void)setupDescription {
    UILabel *header = [[UILabel alloc] initWithFrame:CGRectZero];
    header.text = @"Описание";
    header.font = MHFont(18.0, UIFontWeightBold);
    header.textColor = MHColorText();

    UILabel *text = [[UILabel alloc] initWithFrame:CGRectZero];
    text.font = MHFont(14.0, UIFontWeightRegular);
    text.textColor = MHColorText();
    text.numberOfLines = 0;
    self.descriptionLabel = text;

    UIView *container = [self paddedContainerWithSubviews:@[ header, text ] spacing:9.0];
    container.hidden = YES;
    self.descriptionContainer = container;
    [self.contentStack addArrangedSubview:container];
}

- (void)setupReviews {
    UILabel *header = [[UILabel alloc] initWithFrame:CGRectZero];
    header.text = @"Отзывы";
    header.font = MHFont(18.0, UIFontWeightBold);
    header.textColor = MHColorText();

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    self.reviewsStack = stack;

    UIButton *all = [UIButton buttonWithType:UIButtonTypeCustom];
    [all setTitle:@"Все отзывы на сайте" forState:UIControlStateNormal];
    [all setTitleColor:MHColorAccent() forState:UIControlStateNormal];
    all.titleLabel.font = MHFont(13.5, UIFontWeightSemibold);
    all.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    [all addTarget:self action:@selector(openStorePage) forControlEvents:UIControlEventTouchUpInside];
    self.allReviewsButton = all;

    UIView *container = [self paddedContainerWithSubviews:@[ header, stack, all ] spacing:10.0];
    container.hidden = YES;
    self.reviewsContainer = container;
    [self.contentStack addArrangedSubview:container];
}

- (void)rebuildReviews:(NSArray<NSDictionary<NSString *, NSString *> *> *)reviews {
    for (UIView *view in [self.reviewsStack.arrangedSubviews copy]) {
        [self.reviewsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    if (reviews.count == 0) {
        self.reviewsContainer.hidden = YES;
        return;
    }

    NSInteger limit = MIN((NSInteger)reviews.count, 6);
    for (NSInteger index = 0; index < limit; index++) {
        NSDictionary<NSString *, NSString *> *review = reviews[index];

        NSMutableArray<NSString *> *meta = [NSMutableArray array];
        if (review[@"author"].length > 0) [meta addObject:review[@"author"]];
        if (review[@"rating"].length > 0) [meta addObject:[NSString stringWithFormat:@"★ %@", review[@"rating"]]];
        if (review[@"date"].length > 0) [meta addObject:review[@"date"]];

        UILabel *metaLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        metaLabel.text = [meta componentsJoinedByString:@" · "];
        metaLabel.font = MHFont(12.0, UIFontWeightSemibold);
        metaLabel.textColor = MHColorOrange();

        UILabel *textLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        textLabel.text = review[@"text"];
        textLabel.font = MHFont(13.0, UIFontWeightRegular);
        textLabel.textColor = MHColorText();
        textLabel.numberOfLines = 0;

        UIStackView *card = [[UIStackView alloc] initWithArrangedSubviews:@[ metaLabel, textLabel ]];
        card.axis = UILayoutConstraintAxisVertical;
        card.spacing = 4.0;
        card.layoutMargins = UIEdgeInsetsMake(9.0, 11.0, 9.0, 11.0);
        card.layoutMarginsRelativeArrangement = YES;
        card.backgroundColor = MHColorChip();
        card.layer.cornerRadius = 10.0;

        [self.reviewsStack addArrangedSubview:card];
    }
    self.reviewsContainer.hidden = NO;
}

- (void)setupFooter {
    UILabel *footer = [[UILabel alloc] initWithFrame:CGRectZero];
    footer.text = @"Цена и наличие указаны магазином и могут измениться. Покупка и оплата происходят на сайте магазина.";
    footer.font = MHFont(10.5, UIFontWeightRegular);
    footer.textColor = MHColorSecondary();
    footer.textAlignment = NSTextAlignmentCenter;
    footer.numberOfLines = 0;

    UIView *container = [self paddedContainerWithSubviews:@[ footer ] spacing:0.0];
    [self.contentStack addArrangedSubview:container];
}

#pragma mark - Данные

- (void)loadDetails {
    __weak typeof(self) weakSelf = self;
    MHLog(@"product details begin %@ id=%@", self.product.storeIdentifier, self.product.identifier);
    [[self adapter] loadProductDetails:self.product completion:^(MHProduct *detailed, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            MHLog(@"product details done id=%@ err=%@", strongSelf.product.identifier, error.localizedDescription ?: @"-");
            [strongSelf.detailsSpinner stopAnimating];
            strongSelf.navigationItem.rightBarButtonItem = nil;
            if (detailed) {
                strongSelf.product = detailed;
                [strongSelf applyProduct:detailed];
                [[MHStoreSession sharedSession] addRecentProduct:detailed];
            }
        });
    }];
}

- (void)applyProduct:(MHProduct *)product {
    self.titleLabel.text = product.title;
    self.brandLabel.text = [product.brand uppercaseString];
    self.brandLabel.hidden = product.brand.length == 0;

    self.priceLabel.text = product.priceText;
    if (product.oldPriceText.length > 0 && ![product.oldPriceText isEqualToString:product.priceText]) {
        NSMutableAttributedString *old = [[NSMutableAttributedString alloc] initWithString:product.oldPriceText];
        [old addAttribute:NSStrikethroughStyleAttributeName
                    value:@(NSUnderlineStyleSingle)
                    range:NSMakeRange(0, old.length)];
        self.oldPriceLabel.attributedText = old;
        self.oldPriceLabel.hidden = NO;
    } else {
        self.oldPriceLabel.attributedText = nil;
        self.oldPriceLabel.hidden = YES;
    }

    if (product.badgeText.length > 0) {
        self.badgeLabel.text = [product.badgeText uppercaseString];
        self.badgeLabel.hidden = NO;
    } else {
        self.badgeLabel.hidden = YES;
    }

    if (product.ratingText.length > 0) {
        self.ratingLabel.text = [NSString stringWithFormat:@"★ %@", product.ratingText];
        self.ratingLabel.hidden = NO;
    } else {
        self.ratingLabel.text = @"";
        self.ratingLabel.hidden = YES;
    }
    self.feedbackLabel.text = product.feedbackText ?: @"";
    self.feedbackLabel.hidden = product.feedbackText.length == 0;

    NSArray<NSString *> *images = product.imageURLStrings.count > 0
        ? product.imageURLStrings
        : (product.imageURLString.length > 0 ? @[ product.imageURLString ] : @[]);
    self.galleryImages = images;
    self.pageControl.numberOfPages = MAX(images.count, 1);
    self.pageControl.currentPage = 0;
    [self.galleryCollectionView reloadData];

    [self rebuildCharacteristics:product.characteristics];
    [self rebuildReviews:product.reviews];
    if (product.detailsText.length > 0) {
        NSMutableParagraphStyle *style = [[NSMutableParagraphStyle alloc] init];
        style.lineSpacing = 3.0;
        self.descriptionLabel.attributedText =
            [[NSAttributedString alloc] initWithString:product.detailsText
                                            attributes:@{ NSParagraphStyleAttributeName: style }];
        self.descriptionContainer.hidden = NO;
    } else {
        self.descriptionContainer.hidden = YES;
    }

    [self updateFavoriteButton];
}

- (void)rebuildCharacteristics:(NSDictionary<NSString *, NSString *> *)characteristics {
    for (UIView *view in [self.characteristicsStack.arrangedSubviews copy]) {
        [self.characteristicsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    if (characteristics.count == 0) {
        self.characteristicsContainer.hidden = YES;
        return;
    }

    NSArray<NSString *> *keys = [[characteristics allKeys] sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
    for (NSString *key in keys) {
        UILabel *name = [[UILabel alloc] initWithFrame:CGRectZero];
        name.text = key;
        name.font = MHFont(13.0, UIFontWeightRegular);
        name.textColor = MHColorSecondary();
        name.numberOfLines = 0;

        UILabel *value = [[UILabel alloc] initWithFrame:CGRectZero];
        value.text = characteristics[key];
        value.font = MHFont(13.0, UIFontWeightMedium);
        value.textColor = MHColorText();
        value.numberOfLines = 0;

        UIStackView *row = [[UIStackView alloc] initWithArrangedSubviews:@[ name, value ]];
        row.axis = UILayoutConstraintAxisHorizontal;
        row.alignment = UIStackViewAlignmentTop;
        row.spacing = 12.0;
        [name.widthAnchor constraintEqualToAnchor:row.widthAnchor multiplier:0.42].active = YES;
        [self.characteristicsStack addArrangedSubview:row];
    }
    self.characteristicsContainer.hidden = NO;
}

#pragma mark - Избранное

- (void)favoritesChanged {
    [self updateFavoriteButton];
}

- (void)updateFavoriteButton {
    BOOL favorite = [[MHFavoritesStore sharedStore] isFavoriteProduct:self.product];
    self.favoriteButton.tintColor = favorite ? MHColorDanger() : MHColorText();
}

- (void)toggleFavorite {
    [[MHFavoritesStore sharedStore] toggleProduct:self.product];
    [self updateFavoriteButton];
}

#pragma mark - Действия

- (void)openStorePage {
    NSString *urlString = self.product.productURLString.length > 0
        ? self.product.productURLString
        : self.store.homeURLString;
    [self presentStoreWeb:urlString title:@"Купить"];
}

- (void)shareProduct {
    NSString *text = self.product.title ?: @"Товар";
    NSURL *url = self.product.productURLString.length > 0
        ? [NSURL URLWithString:self.product.productURLString]
        : nil;
    NSMutableArray *items = [NSMutableArray arrayWithObject:text];
    if (url) {
        [items addObject:url];
    }

    UIActivityViewController *controller = [[UIActivityViewController alloc] initWithActivityItems:items
                                                                             applicationActivities:nil];
    controller.popoverPresentationController.sourceView = self.favoriteButton;
    controller.popoverPresentationController.sourceRect = self.favoriteButton.bounds;
    [self presentViewController:controller animated:YES completion:nil];
}

#pragma mark - UICollectionView

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return MAX((NSInteger)self.galleryImages.count, 1);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MHGalleryCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MHGalleryCell"
                                                                    forIndexPath:indexPath];
    NSString *url = indexPath.item < (NSInteger)self.galleryImages.count ? self.galleryImages[indexPath.item] : @"";
    [cell configureWithURLString:url letter:self.store.badgeLetter];
    return cell;
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (scrollView != self.galleryCollectionView) {
        return;
    }
    CGFloat width = scrollView.bounds.size.width;
    if (width <= 0) {
        return;
    }
    NSInteger page = (NSInteger)floor((scrollView.contentOffset.x + width / 2.0) / width);
    self.pageControl.currentPage = MAX(0, MIN(page, (NSInteger)self.pageControl.numberOfPages - 1));
}

@end
