#import "MHProductStripView.h"

#import "MHProductCell.h"
#import "MHTheme.h"

@interface MHProductStripView () <UICollectionViewDataSource, UICollectionViewDelegateFlowLayout>
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *seeAllButton;
@property (nonatomic, strong) UICollectionView *collectionView;
@property (nonatomic, strong) NSArray<MHProduct *> *products;
@end

@implementation MHProductStripView

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _products = @[];

        UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.translatesAutoresizingMaskIntoConstraints = NO;
        label.text = title;
        label.font = MHFont(19.0, UIFontWeightBold);
        label.textColor = MHColorText();
        self.titleLabel = label;
        [self addSubview:label];

        UIButton *seeAll = [UIButton buttonWithType:UIButtonTypeCustom];
        seeAll.translatesAutoresizingMaskIntoConstraints = NO;
        [seeAll setTitle:@"Все" forState:UIControlStateNormal];
        [seeAll setTitleColor:MHColorAccent() forState:UIControlStateNormal];
        seeAll.titleLabel.font = MHFont(13.0, UIFontWeightSemibold);
        [seeAll addTarget:self action:@selector(seeAllTapped) forControlEvents:UIControlEventTouchUpInside];
        self.seeAllButton = seeAll;
        [self addSubview:seeAll];

        UICollectionViewFlowLayout *layout = [[UICollectionViewFlowLayout alloc] init];
        layout.scrollDirection = UICollectionViewScrollDirectionHorizontal;
        layout.itemSize = CGSizeMake(158.0, 236.0);
        layout.minimumLineSpacing = 10.0;
        layout.sectionInset = UIEdgeInsetsMake(0, 16, 0, 16);

        UICollectionView *collection = [[UICollectionView alloc] initWithFrame:CGRectZero collectionViewLayout:layout];
        collection.translatesAutoresizingMaskIntoConstraints = NO;
        collection.backgroundColor = [UIColor clearColor];
        collection.showsHorizontalScrollIndicator = NO;
        collection.alwaysBounceHorizontal = YES;
        collection.dataSource = self;
        collection.delegate = self;
        [collection registerClass:[MHProductCell class] forCellWithReuseIdentifier:@"MHProductCell"];
        self.collectionView = collection;
        [self addSubview:collection];

        [NSLayoutConstraint activateConstraints:@[
            [label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:16.0],
            [label.topAnchor constraintEqualToAnchor:self.topAnchor],

            [seeAll.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-16.0],
            [seeAll.centerYAnchor constraintEqualToAnchor:label.centerYAnchor],

            [collection.topAnchor constraintEqualToAnchor:label.bottomAnchor constant:10.0],
            [collection.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [collection.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [collection.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [collection.heightAnchor constraintEqualToConstant:236.0],
        ]];
    }
    return self;
}

- (void)setProducts:(NSArray<MHProduct *> *)products {
    _products = products ?: @[];
    [self.collectionView reloadData];
}

- (void)seeAllTapped {
    if (self.onSeeAll) {
        self.onSeeAll();
    }
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    return self.products.count;
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView
                  cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    MHProductCell *cell = [collectionView dequeueReusableCellWithReuseIdentifier:@"MHProductCell"
                                                                    forIndexPath:indexPath];
    [cell configureWithProduct:self.products[indexPath.item]];
    return cell;
}

- (void)collectionView:(UICollectionView *)collectionView didSelectItemAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.item < (NSInteger)self.products.count && self.onProductSelected) {
        self.onProductSelected(self.products[indexPath.item]);
    }
}

@end
