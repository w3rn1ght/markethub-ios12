#import "MHProductCell.h"

#import "MHFavoritesStore.h"
#import "MHImageLoader.h"
#import "MHStoreCatalog.h"
#import "MHTheme.h"

@interface MHProductCell ()
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *placeholderLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *priceLabel;
@property (nonatomic, strong) UILabel *oldPriceLabel;
@property (nonatomic, strong) UILabel *ratingLabel;
@property (nonatomic, strong) UILabel *badgeLabel;
@property (nonatomic, strong) UIButton *favoriteButton;
@property (nonatomic, strong) MHProduct *product;
@property (nonatomic, assign) NSUInteger imageRequestID;
@end

@implementation MHProductCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupViews];
    }
    return self;
}

- (void)setupViews {
    self.contentView.backgroundColor = [UIColor whiteColor];
    self.contentView.layer.cornerRadius = 14.0;
    self.contentView.layer.borderWidth = 0.5;
    self.contentView.layer.borderColor = MHColorSeparator().CGColor;
    self.contentView.clipsToBounds = YES;

    UIImageView *imageView = [[UIImageView alloc] initWithFrame:CGRectZero];
    imageView.translatesAutoresizingMaskIntoConstraints = NO;
    imageView.contentMode = UIViewContentModeScaleAspectFill;
    imageView.clipsToBounds = YES;
    imageView.backgroundColor = MHColorChip();
    self.imageView = imageView;
    [self.contentView addSubview:imageView];

    UILabel *placeholder = [[UILabel alloc] initWithFrame:CGRectZero];
    placeholder.translatesAutoresizingMaskIntoConstraints = NO;
    placeholder.font = MHFont(28.0, UIFontWeightHeavy);
    placeholder.textColor = MHColorSecondary();
    placeholder.textAlignment = NSTextAlignmentCenter;
    self.placeholderLabel = placeholder;
    [self.contentView addSubview:placeholder];

    UILabel *badge = [[UILabel alloc] initWithFrame:CGRectZero];
    badge.translatesAutoresizingMaskIntoConstraints = NO;
    badge.font = MHFont(10.5, UIFontWeightBold);
    badge.textColor = [UIColor whiteColor];
    badge.backgroundColor = MHColorDanger();
    badge.textAlignment = NSTextAlignmentCenter;
    badge.layer.cornerRadius = 7.0;
    badge.clipsToBounds = YES;
    badge.hidden = YES;
    self.badgeLabel = badge;
    [self.contentView addSubview:badge];

    UIButton *favorite = [UIButton buttonWithType:UIButtonTypeCustom];
    favorite.translatesAutoresizingMaskIntoConstraints = NO;
    favorite.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.94];
    favorite.layer.cornerRadius = 15.0;
    favorite.tintColor = MHColorSecondary();
    [favorite setImage:MHHeartIcon(16.0) forState:UIControlStateNormal];
    [favorite addTarget:self action:@selector(favoriteTapped) forControlEvents:UIControlEventTouchUpInside];
    self.favoriteButton = favorite;
    [self.contentView addSubview:favorite];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
    title.translatesAutoresizingMaskIntoConstraints = NO;
    title.font = MHFont(13.0, UIFontWeightMedium);
    title.textColor = MHColorText();
    title.numberOfLines = 2;
    self.titleLabel = title;
    [self.contentView addSubview:title];

    UILabel *price = [[UILabel alloc] initWithFrame:CGRectZero];
    price.translatesAutoresizingMaskIntoConstraints = NO;
    price.font = MHFont(16.0, UIFontWeightBold);
    price.textColor = MHColorText();
    self.priceLabel = price;
    [self.contentView addSubview:price];

    UILabel *oldPrice = [[UILabel alloc] initWithFrame:CGRectZero];
    oldPrice.translatesAutoresizingMaskIntoConstraints = NO;
    oldPrice.font = MHFont(11.0, UIFontWeightRegular);
    oldPrice.textColor = MHColorSecondary();
    self.oldPriceLabel = oldPrice;
    [self.contentView addSubview:oldPrice];

    UILabel *rating = [[UILabel alloc] initWithFrame:CGRectZero];
    rating.translatesAutoresizingMaskIntoConstraints = NO;
    rating.font = MHFont(11.0, UIFontWeightSemibold);
    rating.textColor = MHColorOrange();
    self.ratingLabel = rating;
    [self.contentView addSubview:rating];

    [NSLayoutConstraint activateConstraints:@[
        [imageView.topAnchor constraintEqualToAnchor:self.contentView.topAnchor],
        [imageView.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor],
        [imageView.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor],
        [imageView.heightAnchor constraintEqualToAnchor:imageView.widthAnchor],

        [placeholder.centerXAnchor constraintEqualToAnchor:imageView.centerXAnchor],
        [placeholder.centerYAnchor constraintEqualToAnchor:imageView.centerYAnchor],

        [badge.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:8.0],
        [badge.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:8.0],
        [badge.heightAnchor constraintEqualToConstant:18.0],
        [badge.widthAnchor constraintGreaterThanOrEqualToConstant:34.0],

        [favorite.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-7.0],
        [favorite.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:7.0],
        [favorite.widthAnchor constraintEqualToConstant:30.0],
        [favorite.heightAnchor constraintEqualToConstant:30.0],

        [title.topAnchor constraintEqualToAnchor:imageView.bottomAnchor constant:8.0],
        [title.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:9.0],
        [title.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-9.0],

        [price.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:5.0],
        [price.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:9.0],
        [price.bottomAnchor constraintLessThanOrEqualToAnchor:self.contentView.bottomAnchor constant:-8.0],

        [oldPrice.leadingAnchor constraintEqualToAnchor:price.trailingAnchor constant:5.0],
        [oldPrice.centerYAnchor constraintEqualToAnchor:price.centerYAnchor],
        [oldPrice.trailingAnchor constraintLessThanOrEqualToAnchor:self.contentView.trailingAnchor constant:-6.0],

        [rating.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-9.0],
        [rating.centerYAnchor constraintEqualToAnchor:price.centerYAnchor],
        [rating.leadingAnchor constraintGreaterThanOrEqualToAnchor:oldPrice.trailingAnchor constant:3.0],
    ]];
}

- (void)prepareForReuse {
    [super prepareForReuse];
    self.imageRequestID++;
    self.imageView.image = nil;
    self.product = nil;
    self.onFavoriteTapped = nil;
}

- (void)configureWithProduct:(MHProduct *)product {
    self.product = product;
    self.imageRequestID++;
    NSUInteger requestID = self.imageRequestID;
    self.titleLabel.text = product.title;
    self.priceLabel.text = product.priceText;
    self.ratingLabel.text = product.ratingText.length > 0 ? [NSString stringWithFormat:@"★ %@", product.ratingText] : @"";

    if (product.oldPriceText.length > 0) {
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
        self.badgeLabel.text = [NSString stringWithFormat:@" %@ ", product.badgeText];
        self.badgeLabel.hidden = NO;
    } else {
        self.badgeLabel.hidden = YES;
    }

    MHStore *store = [MHStoreCatalog storeWithIdentifier:product.storeIdentifier];
    self.placeholderLabel.text = store.badgeLetter ?: @"•";
    self.placeholderLabel.hidden = NO;
    self.imageView.image = nil;

    NSArray<NSString *> *urls = product.imageURLStrings;
    if (urls.count == 0 && product.imageURLString.length > 0) {
        urls = @[ product.imageURLString ];
    }
    NSString *first = urls.firstObject;
    UIImage *cached = [[MHImageLoader sharedLoader] cachedImageForURLString:first];
    if (cached) {
        self.imageView.image = cached;
        self.placeholderLabel.hidden = YES;
    } else if (urls.count > 0) {
        __weak typeof(self) weakSelf = self;
        [[MHImageLoader sharedLoader] loadImageFromURLStrings:urls completion:^(UIImage *image, BOOL fromCache) {
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf || strongSelf.imageRequestID != requestID || ![strongSelf.product.uniqueKey isEqualToString:product.uniqueKey]) {
                return;
            }
            if (image) {
                strongSelf.imageView.image = image;
                strongSelf.placeholderLabel.hidden = YES;
            }
        }];
    }

    [self updateFavoriteState];
}

- (void)updateFavoriteState {
    BOOL favorite = self.product && [[MHFavoritesStore sharedStore] isFavoriteProduct:self.product];
    self.favoriteButton.tintColor = favorite ? MHColorDanger() : MHColorSecondary();
}

- (void)favoriteTapped {
    if (!self.product) {
        return;
    }
    [[MHFavoritesStore sharedStore] toggleProduct:self.product];
    [self updateFavoriteState];
    if (self.onFavoriteTapped) {
        self.onFavoriteTapped(self.product);
    }
}

@end
