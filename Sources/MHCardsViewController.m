#import "MHCardsViewController.h"

#import "MHBarcode.h"
#import "MHCardViewController.h"
#import "MHCardsStore.h"
#import "MHStoreCatalog.h"
#import "MHTheme.h"

@interface MHCardsViewController ()

@property (nonatomic, copy, nullable) NSString *storeIdentifier;
@property (nonatomic, copy) NSArray<MHStore *> *sectionStores;
@property (nonatomic, copy) NSArray<NSArray<MHCard *> *> *sectionCards;

@end

/// UIAlertController вызывает handler до конца анимации закрытия. Если в нём
/// сразу показать следующий экран, iOS может проглотить презентацию, поэтому
/// ждём, пока алерт/шит действительно закроется.
static void MHRunAfterAlertDismissal(dispatch_block_t block) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(),
                   block);
}

@implementation MHCardsViewController

- (instancetype)initWithStoreIdentifier:(nullable NSString *)storeIdentifier {
    self = [super initWithStyle:UITableViewStyleGrouped];
    if (self) {
        _storeIdentifier = [storeIdentifier copy];
        _sectionStores = @[];
        _sectionCards = @[];
        self.title = storeIdentifier.length > 0 ? @"Штрихкоды" : @"Карты";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.tableView.backgroundColor = MHColorBackground();
    self.tableView.tableFooterView = [[UIView alloc] init];

    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
                                                      target:self
                                                      action:@selector(addTapped)];
    self.navigationItem.rightBarButtonItem.accessibilityLabel = @"Добавить карту";

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(cardsDidChange:)
                                                 name:MHCardsStoreDidChangeNotification
                                               object:nil];

    [self reloadCards];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadCards];
}

- (void)cardsDidChange:(NSNotification *)notification {
    [self reloadCards];
}

#pragma mark - Данные

- (void)reloadCards {
    NSArray<MHCard *> *allCards = [[MHCardsStore sharedStore] cardsForStoreIdentifier:self.storeIdentifier];

    NSMutableArray<MHStore *> *stores = [NSMutableArray array];
    NSMutableArray<NSArray<MHCard *> *> *groups = [NSMutableArray array];

    if (self.storeIdentifier.length > 0) {
        MHStore *store = [MHStoreCatalog storeWithIdentifier:self.storeIdentifier];
        if (store && allCards.count > 0) {
            [stores addObject:store];
            [groups addObject:allCards];
        }
    } else {
        for (MHStore *store in [MHStoreCatalog allStores]) {
            NSMutableArray<MHCard *> *items = [NSMutableArray array];
            for (MHCard *card in allCards) {
                if ([card.storeIdentifier isEqualToString:store.identifier]) {
                    [items addObject:card];
                }
            }
            if (items.count > 0) {
                [stores addObject:store];
                [groups addObject:items];
            }
        }
    }

    self.sectionStores = stores;
    self.sectionCards = groups;

    [self.tableView reloadData];
    [self updateBackgroundView];
}

- (void)updateBackgroundView {
    if (self.sectionCards.count > 0) {
        self.tableView.backgroundView = nil;
        return;
    }

    UIView *container = [[UIView alloc] init];

    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.numberOfLines = 0;
    label.textAlignment = NSTextAlignmentCenter;
    label.textColor = MHColorSecondary();
    label.font = MHFont(15.0, UIFontWeightRegular);
    label.text = @"Пока нет карт.\nДобавьте номер карты лояльности — приложение покажет "
                 @"штрих-код для сканера на кассе.";

    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    [button setTitle:@"Добавить карту" forState:UIControlStateNormal];
    [button setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    button.titleLabel.font = MHFont(15.0, UIFontWeightSemibold);
    button.backgroundColor = MHColorAccent();
    button.contentEdgeInsets = UIEdgeInsetsMake(11.0, 20.0, 11.0, 20.0);
    button.layer.cornerRadius = 12.0;
    [button addTarget:self action:@selector(addTapped) forControlEvents:UIControlEventTouchUpInside];

    [container addSubview:label];
    [container addSubview:button];

    [NSLayoutConstraint activateConstraints:@[
        [label.centerXAnchor constraintEqualToAnchor:container.centerXAnchor],
        [label.centerYAnchor constraintEqualToAnchor:container.centerYAnchor constant:-36.0],
        [label.leadingAnchor constraintGreaterThanOrEqualToAnchor:container.leadingAnchor constant:32.0],
        [label.trailingAnchor constraintLessThanOrEqualToAnchor:container.trailingAnchor constant:-32.0],

        [button.centerXAnchor constraintEqualToAnchor:container.centerXAnchor],
        [button.topAnchor constraintEqualToAnchor:label.bottomAnchor constant:20.0],
    ]];

    self.tableView.backgroundView = container;
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return (NSInteger)self.sectionCards.count;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.sectionCards[section].count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return self.sectionStores[section].name;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (self.storeIdentifier.length > 0) {
        return @"Номер карты есть в приложении магазина: «Профиль» → «Карта лояльности». "
               @"На кассе покажите код — яркость экрана поднимется автоматически.";
    }
    return @"Номера карт хранятся только на этом устройстве.";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const identifier = @"MHCardCell";

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
        cell.textLabel.font = [UIFont monospacedDigitSystemFontOfSize:17.0 weight:UIFontWeightMedium];
        cell.detailTextLabel.textColor = MHColorSecondary();
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.backgroundColor = MHColorBackground();
    }

    MHCard *card = self.sectionCards[indexPath.section][indexPath.row];
    cell.textLabel.text = MHFormatCardNumber(card.number);
    cell.detailTextLabel.text = MHBarcodeFormatShortTitle(card.format);
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    MHCard *card = self.sectionCards[indexPath.section][indexPath.row];
    MHCardViewController *display = [[MHCardViewController alloc] initWithCard:card];
    [self presentViewController:display animated:YES completion:nil];
}

- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView
    trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    MHCard *card = self.sectionCards[indexPath.section][indexPath.row];
    __weak typeof(self) weakSelf = self;

    UIContextualAction *action =
        [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                title:@"Удалить"
                                              handler:^(UIContextualAction *contextualAction,
                                                        UIView *sourceView,
                                                        void (^completionHandler)(BOOL)) {
        [[MHCardsStore sharedStore] removeCard:card];
        [weakSelf reloadCards];
        completionHandler(YES);
    }];

    return [UISwipeActionsConfiguration configurationWithActions:@[ action ]];
}

#pragma mark - Добавление

- (void)addTapped {
    if (self.storeIdentifier.length > 0) {
        MHStore *store = [MHStoreCatalog storeWithIdentifier:self.storeIdentifier];
        if (store) {
            [self askNumberForStore:store];
        }
        return;
    }

    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"Магазин"
                                            message:nil
                                     preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    for (MHStore *store in [MHStoreCatalog allStores]) {
        [sheet addAction:[UIAlertAction actionWithTitle:store.name
                                                  style:UIAlertActionStyleDefault
                                                handler:^(UIAlertAction *action) {
            MHRunAfterAlertDismissal(^{
                [weakSelf askNumberForStore:store];
            });
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [self presentSheet:sheet];
}

- (void)askNumberForStore:(MHStore *)store {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:store.name
                                            message:@"Номер карты лояльности — он же штрихкод в приложении магазина"
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *textField) {
        textField.placeholder = @"Номер карты";
        textField.keyboardType = UIKeyboardTypeNumbersAndPunctuation;
        textField.autocorrectionType = UITextAutocorrectionTypeNo;
        textField.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];

    __weak typeof(self) weakSelf = self;
    __weak UIAlertController *weakAlert = alert;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Далее" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSString *text = weakAlert.textFields.firstObject.text ?: @"";
        NSString *number = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (number.length == 0) {
            return;
        }
        MHRunAfterAlertDismissal(^{
            [weakSelf askFormatForStore:store number:number];
        });
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)askFormatForStore:(MHStore *)store number:(NSString *)number {
    UIAlertController *sheet =
        [UIAlertController alertControllerWithTitle:@"Формат кода"
                                            message:@"Если сканер не читает Code 128, попробуйте QR-код."
                                     preferredStyle:UIAlertControllerStyleActionSheet];

    __weak typeof(self) weakSelf = self;
    NSArray<NSNumber *> *formats = @[ @(MHBarcodeFormatCode128),
                                      @(MHBarcodeFormatEAN13),
                                      @(MHBarcodeFormatQR) ];
    for (NSNumber *boxed in formats) {
        MHBarcodeFormat format = (MHBarcodeFormat)boxed.integerValue;
        [sheet addAction:[UIAlertAction actionWithTitle:MHBarcodeFormatTitle(format)
                                                  style:UIAlertActionStyleDefault
                                                handler:^(UIAlertAction *action) {
            MHRunAfterAlertDismissal(^{
                [weakSelf saveCardForStore:store number:number format:format];
            });
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [self presentSheet:sheet];
}

- (void)saveCardForStore:(MHStore *)store number:(NSString *)number format:(MHBarcodeFormat)format {
    NSString *error = MHBarcodeValidationError(number, format);
    if (error) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Не получится"
                                                                       message:error
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }

    MHCard *card = [MHCard cardWithStoreIdentifier:store.identifier number:number format:format];
    [[MHCardsStore sharedStore] addCard:card];

    MHCardViewController *display = [[MHCardViewController alloc] initWithCard:card];
    [self presentViewController:display animated:YES completion:nil];
}

- (void)presentSheet:(UIAlertController *)sheet {
    if (sheet.popoverPresentationController) {
        sheet.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    }
    [self presentViewController:sheet animated:YES completion:nil];
}

@end
