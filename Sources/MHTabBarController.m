#import "MHTabBarController.h"

#import "MHCardsViewController.h"
#import "MHSettingsViewController.h"
#import "MHStoreCatalog.h"
#import "MHTheme.h"
#import "MHWebViewController.h"

@implementation MHTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = MHColorBackground();
    self.tabBar.tintColor = MHColorAccent();
    self.tabBar.unselectedItemTintColor = MHColorSecondary();

    NSMutableArray<UIViewController *> *controllers = [NSMutableArray array];

    for (MHStore *store in [MHStoreCatalog allStores]) {
        MHWebViewController *web = [[MHWebViewController alloc] initWithStore:store];
        UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:web];
        navigation.tabBarItem = [[UITabBarItem alloc] initWithTitle:store.shortName
                                                             image:MHBadgeIcon(store.badgeLetter, 26.0)
                                                               tag:(NSInteger)controllers.count];
        [controllers addObject:navigation];
    }

    MHCardsViewController *cards = [[MHCardsViewController alloc] initWithStoreIdentifier:nil];
    UINavigationController *cardsNavigation = [[UINavigationController alloc] initWithRootViewController:cards];
    cardsNavigation.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Карты"
                                                               image:MHCardIcon(26.0)
                                                                 tag:(NSInteger)controllers.count];
    [controllers addObject:cardsNavigation];

    MHSettingsViewController *settings = [[MHSettingsViewController alloc] init];
    UINavigationController *settingsNavigation = [[UINavigationController alloc] initWithRootViewController:settings];
    settingsNavigation.tabBarItem = [[UITabBarItem alloc] initWithTitle:@"Ещё"
                                                                  image:MHSlidersIcon(26.0)
                                                                    tag:(NSInteger)controllers.count];
    [controllers addObject:settingsNavigation];

    self.viewControllers = controllers;
}

@end
