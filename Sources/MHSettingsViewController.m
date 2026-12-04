#import "MHSettingsViewController.h"

#import "MHCardsStore.h"
#import "MHCardsViewController.h"
#import "MHDiagnostics.h"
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

    self.title = @"Настройки";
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

- (NSInteger)numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case MHSettingsSectionCards:
        case MHSettingsSectionData:
            return 1;
        case MHSettingsSectionAbout:
        default:
            return [self lastCrashLog] ? 4 : 3;
    }
}

- (nullable NSString *)lastCrashLog {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                                                     NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *path = [[base stringByAppendingPathComponent:@"MarketHub"]
                      stringByAppendingPathComponent:@"last-crash.log"];
    NSString *text = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:NULL];
    return text.length > 0 ? text : nil;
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
    if (indexPath.row == 0) {
        cell.textLabel.text = @"Справка";
    } else if (indexPath.row == 1) {
        cell.textLabel.text = @"О приложении";
    } else if (indexPath.row == 2) {
        cell.textLabel.text = @"Журнал действий";
    } else {
        cell.textLabel.text = @"Последняя ошибка";
        cell.textLabel.textColor = MHColorDanger();
    }
    cell.textLabel.font = MHFont(16.0, UIFontWeightRegular);
    if (indexPath.row < 3) {
        cell.textLabel.textColor = MHColorText();
    }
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
            } else if (indexPath.row == 1) {
                [self pushTextControllerWithTitle:@"О приложении" text:[self aboutText]];
            } else if (indexPath.row == 2) {
                [self pushTextControllerWithTitle:@"Журнал действий" text:[MHDiagnostics logText]];
            } else {
                [self pushTextControllerWithTitle:@"Последняя ошибка" text:[self lastCrashLog] ?: @"Ошибок не найдено."];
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
            @"• Сверху каждого экрана — переключатель Ozon / WB / Маркет. Он меняет активный магазин "
            @"для всех пяти вкладок.\n\n"
            @"• «Главная» показывает поиск, категории, подборку товаров и недавно просмотренные.\n\n"
            @"• «Каталог» — поиск по магазину и сетка категорий. «Заказы» — история заказов из "
            @"аккаунта. «Аккаунт» — профиль, вход и разделы сайта.\n\n"
            @"• Вход в аккаунт: «Аккаунт» → «Войти». Откроется настоящий сайт магазина, где вы "
            @"вводите телефон/почту и код. Приложение не видит пароль: используется только "
            @"браузерная сессия WebKit.\n\n"
            @"• Сердечко на карточке сохраняет товар в локальное избранное — оно работает без входа. "
            @"«Избранное → На сайте» показывает избранное аккаунта.\n\n"
            @"• Карты лояльности: «Ещё» → «Мои карты» → «+». Code 128 подходит почти всегда, QR — "
            @"запасной вариант. При показе кода яркость поднимается до максимума.\n\n"
            @"• Если нативная карточка не загрузилась (капча, смена вёрстки), нажмите «Купить на "
            @"сайте» — откроется обычная страница товара.\n\n"
            @"• Приложение не является официальным клиентом магазинов и не связано с Ozon, "
            @"Wildberries или Яндекс Маркетом.";
}

- (NSString *)aboutText {
    NSString *version = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.0.0";
    return [NSString stringWithFormat:
            @"MarketHub %@\n\n"
             @"Ozon, Wildberries и Яндекс Маркет в одном приложении для jailbroken iOS 12.\n\n"
             @"Интерфейс нативный: каталог, поиск, карточки, избранное и заказы — это экраны UIKit. "
             @"Данные берутся из тех же страниц и внутренних JSON-ответов, которые отдают сайты "
             @"магазинов; для этого в фоне работает невидимый WKWebView с вашей сессией. Вход, "
             @"корзина и оплата остаются на настоящих сайтах.\n\n"
             @"Данные аккаунтов хранятся в sandbox приложения (куки WebKit), избранное и карты — "
             @"в Library/Application Support/MarketHub/. Приложение не использует закрытые API "
             @"и не является официальным клиентом магазинов.\n\n"
             @"Собрано с Theos, iOS 12.4 SDK, arm64.",
             version];
}

@end
