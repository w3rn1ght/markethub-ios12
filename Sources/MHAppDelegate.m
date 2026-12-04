#import "MHAppDelegate.h"

#import "MHCardsStore.h"
#import "MHDiagnostics.h"
#import "MHImageLoader.h"
#import "MHStoreClient.h"
#import "MHTabBarController.h"
#import "MHTheme.h"

@implementation MHAppDelegate

- (BOOL)application:(UIApplication *)application
    didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [MHDiagnostics installHandlers];
    [MHStoreClient prepareImageBlocking];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(memoryWarning)
                                                 name:UIApplicationDidReceiveMemoryWarningNotification
                                               object:nil];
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

- (void)memoryWarning {
    MHLog(@"memory warning");
    [[MHImageLoader sharedLoader] clearMemoryCache];
    [[NSURLCache sharedURLCache] removeAllCachedResponses];
}

- (UIInterfaceOrientationMask)application:(UIApplication *)application
    supportedInterfaceOrientationsForWindow:(UIWindow *)window {
    if (UI_USER_INTERFACE_IDIOM() == UIUserInterfaceIdiomPad) {
        return UIInterfaceOrientationMaskAll;
    }
    return UIInterfaceOrientationMaskAllButUpsideDown;
}

@end
