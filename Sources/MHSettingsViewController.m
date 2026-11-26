#import "MHSettingsViewController.h"

#import "MHCardsStore.h"
#import "MHCardsViewController.h"
#import "MHTextViewController.h"
#import "MHTheme.h"
#import "MHWebViewController.h"

#import <WebKit/WebKit.h>

typedef NS_ENUM(NSInteger, MHSettingsSection) {
    MHSettingsSectionCards = 0,
    MHSettingsSectionData,
    MHSettingsSectionAbout,
    MHSettingsSectionCount
};

@implementation MHSettingsViewController

- (instancetype)init {
    return [super initWithStyle:UITableViewStyleGrouped];
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Ещё";
    self.tableView.backgroundColor = MHColorBackground();
    self.tableView.tableFooterView = [[UIView alloc] init];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return MHSettingsSectionCount;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case MHSettingsSectionCards:
        case MHSettingsSectionData:
            return 1;
        case MHSettingsSectionAbout:
        default:
            return 2;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case MHSettingsSectionCards:
            return @"Карты лояльности";
        case MHSettingsSectionData:
            return @"Данные";
        case MHSettingsSectionAbout:
        default:
            return @"Приложение";
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    switch (section) {
        case MHSettingsSectionCards:
            return @"Номера карт хранятся только на этом устройстве.";
        case MHSettingsSectionData:
            return @"После очистки нужно заново войти в аккаунты магазинов.";
        case MHSettingsSectionAbout:
        default:
            return nil;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section == MHSettingsSectionCards) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MHValueCell"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:@"MHValueCell"];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
        cell.textLabel.text = @"Все карты";
        cell.textLabel.font = MHFont(16.0, UIFontWeightRegular);
        cell.textLabel.textColor = MHColorText();
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu",
                                     (unsigned long)[[[MHCardsStore sharedStore] cards] count]];
        cell.detailTextLabel.textColor = MHColorSecondary();
        return cell;
    }

    if (indexPath.section == MHSettingsSectionData) {
        UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MHActionCell"];
        if (!cell) {
            cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"MHActionCell"];
        }
        cell.textLabel.text = @"Очистить куки и данные сайтов";
        cell.textLabel.font = MHFont(16.0, UIFontWeightRegular);
        cell.textLabel.textColor = MHColorDanger();
        return cell;
    }

    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"MHAboutCell"];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"MHAboutCell"];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    cell.textLabel.text = indexPath.row == 0 ? @"Справка" : @"О приложении";
    cell.textLabel.font = MHFont(16.0, UIFontWeightRegular);
    cell.textLabel.textColor = MHColorText();
    return cell;
}

#pragma mark - UITableViewDelegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    switch (indexPath.section) {
        case MHSettingsSectionCards: {
            MHCardsViewController *cards = [[MHCardsViewController alloc] initWithStoreIdentifier:nil];
            [self.navigationController pushViewController:cards animated:YES];
            break;
        }
        case MHSettingsSectionData:
            [self confirmClearWebsiteData];
            break;
        case MHSettingsSectionAbout:
        default:
            if (indexPath.row == 0) {
                [self pushTextControllerWithTitle:@"Справка" text:[self helpText]];
            } else {
                [self pushTextControllerWithTitle:@"О приложении" text:[self aboutText]];
            }
            break;
    }
}

- (void)pushTextControllerWithTitle:(NSString *)title text:(NSString *)text {
    MHTextViewController *controller = [[MHTextViewController alloc] initWithTitle:title text:text];
    [self.navigationController pushViewController:controller animated:YES];
}

#pragma mark - Очистка данных

- (void)confirmClearWebsiteData {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:@"Очистить данные сайтов?"
                                            message:@"Будут удалены куки, кэш и локальное хранилище магазинов. "
                                                    @"Придётся войти в аккаунты заново. Карты лояльности останутся."
                                     preferredStyle:UIAlertControllerStyleAlert];

    __weak typeof(self) weakSelf = self;
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Очистить"
                                              style:UIAlertActionStyleDestructive
                                            handler:^(UIAlertAction *action) {
        [weakSelf performClearWebsiteData];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)performClearWebsiteData {
    WKWebsiteDataStore *dataStore = [WKWebsiteDataStore defaultDataStore];
    NSSet<NSString *> *types = [WKWebsiteDataStore allWebsiteDataTypes];
    __weak typeof(self) weakSelf = self;

    [dataStore removeDataOfTypes:types
                   modifiedSince:[NSDate distantPast]
               completionHandler:^{
        [[NSHTTPCookieStorage sharedHTTPCookieStorage] removeCookiesSinceDate:[NSDate distantPast]];
        [[NSURLCache sharedURLCache] removeAllCachedResponses];

        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf reloadWebScreens];

            UIAlertController *done = [UIAlertController alertControllerWithTitle:@"Готово"
                                                                          message:@"Данные сайтов очищены."
                                                                   preferredStyle:UIAlertControllerStyleAlert];
            [done addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [weakSelf presentViewController:done animated:YES completion:nil];
        });
    }];
}

- (void)reloadWebScreens {
    for (UIViewController *controller in self.tabBarController.viewControllers) {
        if (![controller isKindOfClass:[UINavigationController class]]) {
            continue;
        }
        UIViewController *root = ((UINavigationController *)controller).viewControllers.firstObject;
        if ([root isKindOfClass:[MHWebViewController class]]) {
            [(MHWebViewController *)root reloadContent];
        }
    }
}

#pragma mark - Тексты

- (NSString *)helpText {
    return @"Как это работает\n\n"
            "• Приложение открывает мобильные версии Ozon, Wildberries и Яндекс Маркета внутри себя. "
            "Переключение между магазинами — вкладки внизу.\n\n"
            "• Вход в аккаунт: откройте «Профиль» и войдите как обычно (телефон или почта плюс код). "
            "Сессия сохраняется, повторно входить после перезапуска не нужно.\n\n"
            "• Каталог, избранное и заказы — кнопки быстрого перехода над страницей. Если магазин "
            "поменял адрес раздела и открылась ошибка, нажмите «Главная» и перейдите вручную.\n\n"
            "• Штрихкод карты лояльности: вкладка «Карты» → «+» → номер карты → формат. "
            "Code 128 подходит почти всегда, QR-код — запасной вариант, если сканер не читает штрихкод.\n\n"
            "• При показе кода яркость экрана поднимается до максимума, а автоблокировка отключается.\n\n"
            "• Данные сайтов (куки, кэш) очищаются в разделе «Данные». Номера карт при этом остаются.\n\n"
            "• Приложение не является официальным клиентом магазинов и не связано с Ozon, "
            "Wildberries или Яндекс Маркетом.";
}

- (NSString *)aboutText {
    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0";
    return [NSString stringWithFormat:
            @"MarketHub %@\n\n"
             "Ozon, Wildberries и Яндекс Маркет в одном приложении для jailbroken iOS 12.\n\n"
             "Приложение не использует закрытые API магазинов: это оболочка над их мобильными сайтами "
             "плюс локальное хранилище карт лояльности. Данные аккаунтов остаются в sandbox приложения "
             "(куки WebKit), номера карт — в Library/Application Support/MarketHub/cards.json.\n\n"
             "Собрано с Theos, iOS 12.4 SDK, arm64.",
             version];
}

@end
