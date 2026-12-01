#import "MHMoreViewController.h"

#import "MHCardsStore.h"
#import "MHCardsViewController.h"
#import "MHListingViewController.h"
#import "MHSettingsViewController.h"
#import "MHStoreCatalog.h"
#import "MHStoreSession.h"
#import "MHTextViewController.h"
#import "MHTheme.h"
#import "MHWebViewController.h"

@interface MHMoreViewController () <UITableViewDataSource, UITableViewDelegate>

@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) NSArray<MHStore *> *stores;

@end

@implementation MHMoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Ещё";
    self.stores = [MHStoreCatalog allStores];

    UITableView *table = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStyleGrouped];
    table.translatesAutoresizingMaskIntoConstraints = NO;
    table.backgroundColor = MHColorBackground();
    table.dataSource = self;
    table.delegate = self;
    [table registerClass:[UITableViewCell class] forCellReuseIdentifier:@"Cell"];
    self.tableView = table;
    [self.view addSubview:table];

    [NSLayoutConstraint activateConstraints:@[
        [table.topAnchor constraintEqualToAnchor:self.view.topAnchor],
        [table.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [table.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [table.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

#pragma mark - UITableView

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 3;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) {
        return 2;
    }
    if (section == 1) {
        return 3;
    }
    return self.stores.count;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    if (section == 0) {
        return @"Коллекции";
    }
    if (section == 1) {
        return @"Приложение";
    }
    return @"Магазины";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section != 2) {
        return nil;
    }
    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0";
    return [NSString stringWithFormat:@"Маркеты %@ · неофициальный клиент. Все покупки и оплата — на сайтах магазинов.", version];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"Cell" forIndexPath:indexPath];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.textLabel.textColor = MHColorText();
    cell.textLabel.font = MHFont(14.5, UIFontWeightMedium);
    cell.detailTextLabel.text = nil;

    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Мои карты";
            NSInteger count = [MHCardsStore sharedStore].cards.count;
            cell.textLabel.text = count > 0
                ? [NSString stringWithFormat:@"Мои карты (%ld)", (long)count]
                : @"Мои карты";
        } else {
            NSInteger count = [[MHStoreSession sharedSession] recentProducts].count;
            cell.textLabel.text = count > 0
                ? [NSString stringWithFormat:@"История просмотров (%ld)", (long)count]
                : @"История просмотров";
        }
    } else if (indexPath.section == 1) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Настройки";
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"О приложении";
        } else {
            cell.textLabel.text = @"Справка";
        }
    } else if (indexPath.row < (NSInteger)self.stores.count) {
        MHStore *store = self.stores[indexPath.row];
        cell.textLabel.text = store.name;
        cell.textLabel.textColor = store.tintColor;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    if (indexPath.section == 0) {
        if (indexPath.row == 0) {
            MHCardsViewController *cards = [[MHCardsViewController alloc] initWithStoreIdentifier:nil];
            [self.navigationController pushViewController:cards animated:YES];
        } else {
            NSArray<MHProduct *> *recent = [[MHStoreSession sharedSession] recentProducts];
            MHListingViewController *listing =
                [[MHListingViewController alloc] initWithProducts:recent title:@"История просмотров"];
            [self.navigationController pushViewController:listing animated:YES];
        }
        return;
    }

    if (indexPath.section == 1) {
        if (indexPath.row == 0) {
            MHSettingsViewController *settings = [[MHSettingsViewController alloc] init];
            [self.navigationController pushViewController:settings animated:YES];
        } else if (indexPath.row == 1) {
            MHTextViewController *about = [[MHTextViewController alloc] initWithTitle:@"О приложении" text:[self aboutText]];
            [self.navigationController pushViewController:about animated:YES];
        } else {
            MHTextViewController *help = [[MHTextViewController alloc] initWithTitle:@"Справка" text:[self helpText]];
            [self.navigationController pushViewController:help animated:YES];
        }
        return;
    }

    if (indexPath.row >= (NSInteger)self.stores.count) {
        return;
    }
    MHStore *store = self.stores[indexPath.row];
    [[MHStoreSession sharedSession] setActiveStore:store];
    [self presentStore:store];
}

- (void)presentStore:(MHStore *)store {
    MHWebViewController *web = [[MHWebViewController alloc] initWithStore:store];
    web.title = store.name;
    web.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Закрыть"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(dismissPresentedStore)];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:web];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:navigation animated:YES completion:nil];
}

- (void)dismissPresentedStore {
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - Тексты

- (NSString *)aboutText {
    return @"Маркеты объединяют Ozon, Wildberries и Яндекс Маркет в одном приложении.\n\n"
           @"Интерфейс — нативный: каталог, поиск, карточки товаров, избранное и заказы "
           @"показываются обычными экранами iOS, а не мобильной копией сайта. Вход, покупка "
           @"и оплата по-прежнему происходят на настоящих сайтах магазинов в безопасном "
           @"встроенном браузере.\n\n"
           @"Приложение не является официальным клиентом магазинов. Данные, товары, цены и "
           @"условия принадлежат соответствующим сервисам.";
}

- (NSString *)helpText {
    return @"Как пользоваться\n\n"
           @"1. Переключайте магазин кнопками в верхней части экрана.\n"
           @"2. Ищите товары на вкладке «Каталог» или через строку поиска на главной.\n"
           @"3. Сердечко на карточке сохраняет товар в локальное избранное — без входа в аккаунт.\n"
           @"4. «Избранное → На сайте» показывает избранное вашего аккаунта после входа.\n"
           @"5. «Заказы» загружает историю заказов из аккаунта магазина.\n\n"
           @"Вход и оплата\n\n"
           @"Нажмите «Войти» на вкладке «Аккаунт». Откроется настоящий сайт магазина: "
           @"введите логин и пароль там. Приложение не видит и не хранит пароль, оно использует "
           @"только браузерную сессию.\n\n"
           @"Если магазин показывает капчу или изменил вёрстку, нативная карточка может "
           @"не загрузиться — откройте страницу через «Купить на сайте». Это нормально: "
           @"сайты иногда меняют формат данных без предупреждения.";
}

@end
