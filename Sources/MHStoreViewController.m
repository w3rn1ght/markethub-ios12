#import "MHStoreViewController.h"

#import "MHDiagnostics.h"
#import "MHLoginViewController.h"
#import "MHProductViewController.h"
#import "MHStoreSession.h"
#import "MHTheme.h"
#import "MHWebViewController.h"

@interface MHStoreViewController ()
@property (nonatomic, strong, readwrite) MHStoreSwitcher *storeSwitcher;
@end

@implementation MHStoreViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = MHColorBackground();
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(activeStoreChanged)
                                                 name:MHActiveStoreDidChangeNotification
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.storeSwitcher selectStore:[MHStoreSession sharedSession].activeStore animated:NO];
}

- (void)installStoreSwitcher {
    MHStoreSwitcher *switcher = [[MHStoreSwitcher alloc] initWithStore:[MHStoreSession sharedSession].activeStore];
    switcher.onStoreChanged = ^(MHStore *store) {
        // Уведомление о смене магазина само вызовет storeDidChange.
        [[MHStoreSession sharedSession] setActiveStore:store];
    };
    self.storeSwitcher = switcher;
    self.navigationItem.titleView = switcher;
}

- (void)activeStoreChanged {
    if (!self.isViewLoaded) {
        return;
    }
    [self.storeSwitcher selectStore:[MHStoreSession sharedSession].activeStore animated:YES];
    MHLog(@"%@ storeDidChange begin", NSStringFromClass([self class]));
    @try {
        [self storeDidChange];
    } @catch (NSException *exception) {
        MHLog(@"%@ storeDidChange failed: %@", NSStringFromClass([self class]), exception.reason);
    }
    MHLog(@"%@ storeDidChange end", NSStringFromClass([self class]));
}

- (void)storeDidChange {
    // Переопределяется наследниками.
}

- (MHStore *)store {
    return [MHStoreSession sharedSession].activeStore;
}

- (id<MHStoreAdapter>)adapter {
    return [MHStoreSession sharedSession].adapter;
}

- (void)openProduct:(MHProduct *)product {
    if (!product) {
        return;
    }
    MHProductViewController *controller = [[MHProductViewController alloc] initWithProduct:product];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)presentStoreWeb:(NSString *)urlString title:(NSString *)title {
    MHStore *store = self.store;
    MHWebViewController *web = [[MHWebViewController alloc] initWithStore:store];
    web.title = title.length > 0 ? title : store.name;
    if (urlString.length > 0) {
        [web loadURLString:urlString];
    }
    web.navigationItem.leftBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Закрыть"
                                         style:UIBarButtonItemStylePlain
                                        target:self
                                        action:@selector(dismissPresentedController)];

    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:web];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:navigation animated:YES completion:nil];
}

- (void)dismissPresentedController {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)presentAuth {
    MHLoginViewController *login = [[MHLoginViewController alloc] initWithStore:self.store];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:login];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    [self presentViewController:navigation animated:YES completion:nil];
}

- (void)showMessage:(NSString *)message title:(NSString *)title {
    UIAlertController *alert =
        [UIAlertController alertControllerWithTitle:title
                                            message:message
                                     preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
