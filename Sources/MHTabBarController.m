#import "MHTabBarController.h"

#import "MHAccountViewController.h"
#import "MHCategoryViewController.h"
#import "MHFavoritesViewController.h"
#import "MHHomeViewController.h"
#import "MHMoreViewController.h"
#import "MHOrdersViewController.h"
#import "MHTheme.h"

@implementation MHTabBarController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = MHColorBackground();
    self.tabBar.tintColor = MHColorAccent();
    self.tabBar.unselectedItemTintColor = MHColorSecondary();

    UIViewController *home = [self navigationWithController:[[MHHomeViewController alloc] init]
                                                      title:@"Главная"
                                                      image:MHHomeIcon(26.0)
                                                        tag:0];
    UIViewController *catalog = [self navigationWithController:[[MHCategoryViewController alloc] init]
                                                         title:@"Каталог"
                                                         image:MHGridIcon(26.0)
                                                           tag:1];
    UIViewController *favorites = [self navigationWithController:[[MHFavoritesViewController alloc] init]
                                                           title:@"Избранное"
                                                           image:MHHeartIcon(26.0)
                                                             tag:2];
    UIViewController *orders = [self navigationWithController:[[MHOrdersViewController alloc] init]
                                                        title:@"Заказы"
                                                        image:MHBoxIcon(26.0)
                                                          tag:3];
    UIViewController *more = [self navigationWithController:[[MHMoreViewController alloc] init]
                                                      title:@"Ещё"
                                                      image:MHSlidersIcon(26.0)
                                                        tag:4];

    self.viewControllers = @[ home, catalog, favorites, orders, more ];
}

- (UIViewController *)navigationWithController:(UIViewController *)controller
                                         title:(NSString *)title
                                         image:(UIImage *)image
                                           tag:(NSInteger)tag {
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:controller];
    navigation.navigationBar.prefersLargeTitles = NO;
    navigation.tabBarItem = [[UITabBarItem alloc] initWithTitle:title image:image tag:tag];
    return navigation;
}

@end
