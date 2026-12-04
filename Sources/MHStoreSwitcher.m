#import "MHStoreSwitcher.h"

#import "MHTheme.h"

@interface MHStoreSwitcher ()
@property (nonatomic, strong) UIStackView *stackView;
@property (nonatomic, strong) NSArray<MHStore *> *stores;
@property (nonatomic, strong) NSMutableArray<UIButton *> *buttons;
@property (nonatomic, strong, readwrite) MHStore *selectedStore;
@end

@implementation MHStoreSwitcher

- (instancetype)initWithStore:(MHStore *)store {
    self = [super initWithFrame:CGRectMake(0, 0, 264, 34)];
    if (self) {
        _stores = [MHStoreCatalog allStores];
        _buttons = [NSMutableArray array];
        _selectedStore = store ?: _stores.firstObject;

        self.backgroundColor = MHColorChip();
        self.layer.cornerRadius = 10.0;
        self.clipsToBounds = YES;

        UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.distribution = UIStackViewDistributionFillEqually;
        stack.spacing = 3.0;
        self.stackView = stack;
        [self addSubview:stack];

        [NSLayoutConstraint activateConstraints:@[
            [stack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:3.0],
            [stack.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-3.0],
            [stack.topAnchor constraintEqualToAnchor:self.topAnchor constant:3.0],
            [stack.bottomAnchor constraintEqualToAnchor:self.bottomAnchor constant:-3.0],
        ]];

        for (NSInteger index = 0; index < (NSInteger)_stores.count; index++) {
            MHStore *item = _stores[index];
            UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
            button.tag = index;
            button.titleLabel.font = MHFont(12.5, UIFontWeightSemibold);
            button.layer.cornerRadius = 7.0;
            button.clipsToBounds = YES;
            [button setTitle:item.shortName forState:UIControlStateNormal];
            [button addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
            [stack addArrangedSubview:button];
            [_buttons addObject:button];
        }

        [self updateSelectionAnimated:NO];
    }
    return self;
}

- (void)buttonTapped:(UIButton *)button {
    if (button.tag < 0 || button.tag >= (NSInteger)self.stores.count) {
        return;
    }
    @try {
        MHStore *store = self.stores[button.tag];
        [self selectStore:store animated:YES];
        if (self.onStoreChanged) {
            self.onStoreChanged(store);
        }
    } @catch (NSException *exception) {
        NSLog(@"[MarketHub] store switch failed: %@", exception.reason);
    }
}

- (void)selectStore:(MHStore *)store animated:(BOOL)animated {
    if (!store) {
        return;
    }
    self.selectedStore = store;
    [self updateSelectionAnimated:animated];
}

- (void)updateSelectionAnimated:(BOOL)animated {
    void (^updates)(void) = ^{
        for (NSInteger index = 0; index < (NSInteger)self.buttons.count; index++) {
            UIButton *button = self.buttons[index];
            MHStore *store = self.stores[index];
            BOOL selected = [store.identifier isEqualToString:self.selectedStore.identifier];
            button.backgroundColor = selected ? store.tintColor : [UIColor clearColor];
            [button setTitleColor:selected ? store.badgeTextColor : MHColorSecondary()
                         forState:UIControlStateNormal];
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:updates];
    } else {
        updates();
    }
}

@end
