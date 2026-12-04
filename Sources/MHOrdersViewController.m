#import "MHOrdersViewController.h"

#import "MHImageLoader.h"
#import "MHStateViews.h"
#import "MHStoreAdapter.h"
#import "MHStoreSession.h"
#import "MHTheme.h"

#import "MHDiagnostics.h"

@interface MHOrderCell : UITableViewCell

@property (nonatomic, strong) UIView *cardView;
@property (nonatomic, strong) UIImageView *previewView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *metaLabel;
@property (nonatomic, strong) UILabel *totalLabel;
@property (nonatomic, strong) UIImageView *chevronView;

- (void)configureWithOrder:(MHOrder *)order store:(MHStore *)store;

@end

@implementation MHOrderCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.backgroundColor = MHColorBackground();
        self.selectionStyle = UITableViewCellSelectionStyleNone;

        UIView *card = [[UIView alloc] initWithFrame:CGRectZero];
        card.translatesAutoresizingMaskIntoConstraints = NO;
        card.backgroundColor = [UIColor whiteColor];
        card.layer.cornerRadius = 14.0;
        card.layer.borderWidth = 0.5;
        card.layer.borderColor = MHColorSeparator().CGColor;
        self.cardView = card;
        [self.contentView addSubview:card];

        UIImageView *preview = [[UIImageView alloc] initWithFrame:CGRectZero];
        preview.translatesAutoresizingMaskIntoConstraints = NO;
        preview.backgroundColor = MHColorChip();
        preview.contentMode = UIViewContentModeScaleAspectFill;
        preview.clipsToBounds = YES;
        preview.layer.cornerRadius = 10.0;
        self.previewView = preview;
        [card addSubview:preview];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
        title.translatesAutoresizingMaskIntoConstraints = NO;
        title.font = MHFont(15.0, UIFontWeightSemibold);
        title.textColor = MHColorText();
        title.numberOfLines = 1;
        self.titleLabel = title;
        [card addSubview:title];

        UILabel *status = [[UILabel alloc] initWithFrame:CGRectZero];
        status.translatesAutoresizingMaskIntoConstraints = NO;
        status.font = MHFont(12.0, UIFontWeightSemibold);
        self.statusLabel = status;
        [card addSubview:status];

        UILabel *meta = [[UILabel alloc] initWithFrame:CGRectZero];
        meta.translatesAutoresizingMaskIntoConstraints = NO;
        meta.font = MHFont(11.5, UIFontWeightRegular);
        meta.textColor = MHColorSecondary();
        meta.numberOfLines = 1;
        self.metaLabel = meta;
        [card addSubview:meta];

        UILabel *total = [[UILabel alloc] initWithFrame:CGRectZero];
        total.translatesAutoresizingMaskIntoConstraints = NO;
        total.font = MHFont(14.0, UIFontWeightBold);
        total.textColor = MHColorText();
        total.textAlignment = NSTextAlignmentRight;
        self.totalLabel = total;
        [card addSubview:total];

        UIImageView *chevron = [[UIImageView alloc] initWithFrame:CGRectZero];
        chevron.translatesAutoresizingMaskIntoConstraints = NO;
        chevron.image = MHChevronIcon(13.0);
        chevron.tintColor = MHColorSecondary();
        chevron.contentMode = UIViewContentModeCenter;
        self.chevronView = chevron;
        [card addSubview:chevron];

        [NSLayoutConstraint activateConstraints:@[
            [card.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:5.0],
            [card.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:12.0],
            [card.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-12.0],
            [card.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-5.0],

            [preview.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:11.0],
            [preview.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [preview.widthAnchor constraintEqualToConstant:56.0],
            [preview.heightAnchor constraintEqualToConstant:56.0],

            [title.leadingAnchor constraintEqualToAnchor:preview.trailingAnchor constant:11.0],
            [title.topAnchor constraintEqualToAnchor:card.topAnchor constant:12.0],
            [title.trailingAnchor constraintLessThanOrEqualToAnchor:self.totalLabel.leadingAnchor constant:-6.0],

            [status.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
            [status.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:2.0],
            [status.trailingAnchor constraintLessThanOrEqualToAnchor:chevron.leadingAnchor constant:-4.0],

            [meta.leadingAnchor constraintEqualToAnchor:title.leadingAnchor],
            [meta.topAnchor constraintEqualToAnchor:status.bottomAnchor constant:2.0],
            [meta.trailingAnchor constraintLessThanOrEqualToAnchor:chevron.leadingAnchor constant:-4.0],
            [meta.bottomAnchor constraintLessThanOrEqualToAnchor:card.bottomAnchor constant:-10.0],

            [total.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],
            [total.trailingAnchor constraintEqualToAnchor:chevron.leadingAnchor constant:-6.0],
            [total.widthAnchor constraintGreaterThanOrEqualToConstant:0.0],

            [chevron.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-10.0],
            [chevron.centerYAnchor constraintEqualToAnchor:card.centerYAnchor],
            [chevron.widthAnchor constraintEqualToConstant:14.0],
            [chevron.heightAnchor constraintEqualToConstant:20.0],
        ]];
    }
    return self;
}

- (void)configureWithOrder:(MHOrder *)order store:(MHStore *)store {
    self.titleLabel.text = order.title.length > 0 ? order.title : @"Заказ";
    self.statusLabel.text = order.statusText.length > 0 ? order.statusText : @"Статус на сайте";
    self.statusLabel.textColor = [self statusColorForText:order.statusText];

    NSMutableArray<NSString *> *meta = [NSMutableArray array];
    if (order.dateText.length > 0) {
        [meta addObject:order.dateText];
    }
    if (order.items.count > 0) {
        [meta addObject:[NSString stringWithFormat:@"товаров: %ld", (long)order.items.count]];
    }
    if (meta.count == 0) {
        [meta addObject:@"Подробности на сайте"];
    }
    self.metaLabel.text = [meta componentsJoinedByString:@" · "];
    self.totalLabel.text = order.totalText ?: @"";

    NSString *imageURL = order.imageURLString;
    if (imageURL.length == 0 && order.items.count > 0) {
        imageURL = order.items.firstObject.imageURLString;
    }
    self.previewView.image = nil;
    if (imageURL.length > 0) {
        __weak typeof(self) weakSelf = self;
        [[MHImageLoader sharedLoader] loadImageFromURLString:imageURL completion:^(UIImage *image, BOOL fromCache) {
            if (image) {
                weakSelf.previewView.image = image;
            }
        }];
    }
    self.chevronView.tintColor = store.tintColor;
}

- (UIColor *)statusColorForText:(NSString *)text {
    NSString *lowercase = [text lowercaseString];
    if ([lowercase containsString:@"достав"] || [lowercase containsString:@"получ"] ||
        [lowercase containsString:@"готов"]) {
        return MHColorGreen();
    }
    if ([lowercase containsString:@"отмен"] || [lowercase containsString:@"возврат"]) {
        return MHColorDanger();
    }
    if ([lowercase containsString:@"пути"] || [lowercase containsString:@"собира"] ||
        [lowercase containsString:@"ожида"]) {
        return MHColorOrange();
    }
    return MHColorSecondary();
}

@end

@interface MHOrdersViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) MHLoadingView *loadingView;
@property (nonatomic, strong, nullable) UIView *stateView;
@property (nonatomic, copy) NSArray<MHOrder *> *orders;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL loaded;

@end

@implementation MHOrdersViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    [self installStoreSwitcher];
    self.title = @"Заказы";
    self.orders = @[];

    [self setupTableView];
    [self setupLoadingView];
    [self loadOrders];
}

#pragma mark - UI

- (void)setupTableView {
    UITableView *table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    table.translatesAutoresizingMaskIntoConstraints = NO;
    table.backgroundColor = MHColorBackground();
    table.separatorStyle = UITableViewCellSeparatorStyleNone;
    table.rowHeight = 90.0;
    table.dataSource = self;
    table.delegate = self;
    [table registerClass:[MHOrderCell class] forCellReuseIdentifier:@"MHOrderCell"];

    UIRefreshControl *refresh = [[UIRefreshControl alloc] init];
    [refresh addTarget:self action:@selector(loadOrders) forControlEvents:UIControlEventValueChanged];
    table.refreshControl = refresh;

    self.tableView = table;
    [self.view addSubview:table];

    [NSLayoutConstraint activateConstraints:@[
        [table.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [table.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [table.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [table.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)setupLoadingView {
    MHLoadingView *loading = [[MHLoadingView alloc] initWithFrame:CGRectZero];
    loading.translatesAutoresizingMaskIntoConstraints = NO;
    loading.hidden = YES;
    self.loadingView = loading;
    [self.view addSubview:loading];

    [NSLayoutConstraint activateConstraints:@[
        [loading.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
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
        [state.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [state.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [state.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [state.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
    self.tableView.hidden = YES;
}

- (void)hideState {
    [self.stateView removeFromSuperview];
    self.stateView = nil;
    self.tableView.hidden = NO;
}

#pragma mark - Данные

- (void)loadOrders {
    if (self.loading) {
        return;
    }
    self.loading = YES;
    [self.loadingView start];
    [self hideState];

    __weak typeof(self) weakSelf = self;
    NSString *storeIdentifier = self.store.identifier;
    MHLog(@"orders begin %@", storeIdentifier);
    [[self adapter] loadOrdersWithCompletion:^(NSArray<MHOrder *> *orders, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) strongSelf = weakSelf;
            if (!strongSelf) {
                return;
            }
            if (![[MHStoreSession sharedSession].activeStore.identifier isEqualToString:storeIdentifier]) {
                return;
            }
            MHLog(@"orders done %@ count=%lu", storeIdentifier, (unsigned long)orders.count);
            strongSelf.loading = NO;
            strongSelf.loaded = YES;
            [strongSelf.loadingView stop];
            [strongSelf.tableView.refreshControl endRefreshing];

            if (orders.count > 0) {
                strongSelf.orders = orders;
                [strongSelf.tableView reloadData];
                return;
            }

            strongSelf.orders = @[];
            [strongSelf.tableView reloadData];
            NSString *message = error.localizedDescription;
            if (message.length == 0) {
                message = [NSString stringWithFormat:@"Войдите в аккаунт %@, чтобы увидеть заказы.", strongSelf.store.name];
            }
            [strongSelf showStateTitle:@"Заказов пока нет"
                               message:message
                           buttonTitle:@"Войти"
                                action:^{
                [strongSelf presentAuth];
            }];
        });
    }];
}

- (void)storeDidChange {
    self.orders = @[];
    [self.tableView reloadData];
    self.loading = NO;
    [self loadOrders];
}

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return self.orders.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    MHOrderCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MHOrderCell" forIndexPath:indexPath];
    if (indexPath.row < (NSInteger)self.orders.count) {
        [cell configureWithOrder:self.orders[indexPath.row] store:self.store];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.row >= (NSInteger)self.orders.count) {
        return;
    }
    MHOrder *order = self.orders[indexPath.row];
    NSString *urlString = order.detailsURLString.length > 0 ? order.detailsURLString : self.store.ordersURLString;
    [self presentStoreWeb:urlString title:order.title];
}

@end
