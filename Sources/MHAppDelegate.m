#import "MHAppDelegate.h"

#import "MHCardsStore.h"
#import "MHStoreClient.h"
#import "MHTabBarController.h"
#import "MHTheme.h"

/// Пишет причину падения в файл, чтобы её можно было посмотреть в «Настройки →
/// Последняя ошибка». Без этого на jailbroken-устройстве краш уходит в системный лог.
static void MHUncaughtExceptionHandler(NSException *exception) {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                                                     NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *directory = [base stringByAppendingPathComponent:@"MarketHub"];
    [[NSFileManager defaultManager] createDirectoryAtPath:directory
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    NSString *text = [NSString stringWithFormat:@"%@\n%@\n\n%@",
                      exception.name ?: @"Exception",
                      exception.reason ?: @"",
                      [exception.callStackSymbols componentsJoinedByString:@"\n"] ?: @""];
    [text writeToFile:[directory stringByAppendingPathComponent:@"last-crash.log"]
           atomically:YES
             encoding:NSUTF8StringEncoding
                error:NULL];
}

@implementation MHAppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    NSSetUncaughtExceptionHandler(&MHUncaughtExceptionHandler);
    [MHStoreClient prepareImageBlocking];
    // Прогреваем хранилище карт: при первом запуске создаётся каталог и пустой список.
    [MHCardsStore sharedStore];
    [self configureAppearance];

    self.window = [[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
    self.window.backgroundColor = MHColorBackground();
    self.window.tintColor = MHColorAccent();
    self.window.rootViewController = [[MHTabBarController alloc] init];
    [self.window makeKeyAndVisible];

    return YES;
}

- (void)configureAppearance {
    UINavigationBar *navigationBar = [UINavigationBar appearance];
    navigationBar.barTintColor = MHColorChrome();
    navigationBar.translucent = NO;
    navigationBar.tintColor = MHColorAccent();
    navigationBar.titleTextAttributes = @{
        NSForegroundColorAttributeName: MHColorText(),
        NSFontAttributeName: MHFont(17.0, UIFontWeightSemibold),
    };

    UITabBar *tabBar = [UITabBar appearance];
    tabBar.barTintColor = MHColorChrome();
    tabBar.translucent = NO;

    [UITableView appearance].backgroundColor = MHColorBackground();
}

- (UIInterfaceOrientationMask)application:(UIApplication *)application
    supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
        return UIInterfaceOrientationMaskAll;
    }
    return UIInterfaceOrientationMaskAllButUpsideDown;
}

@end
