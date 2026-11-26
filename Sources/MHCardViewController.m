#import "MHCardViewController.h"

#import "MHBarcode.h"
#import "MHCardsStore.h"
#import "MHStoreCatalog.h"
#import "MHTheme.h"

@interface MHCardViewController ()

@property (nonatomic, strong) MHCard *card;
@property (nonatomic, strong, nullable) MHStore *store;
@property (nonatomic, strong) UIImageView *imageView;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, strong) UISegmentedControl *formatControl;
@property (nonatomic, assign) MHBarcodeFormat format;
@property (nonatomic, assign) CGFloat previousBrightness;

@end

@implementation MHCardViewController

- (instancetype)initWithCard:(MHCard *)card {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _card = card;
        _store = [MHStoreCatalog storeWithIdentifier:card.storeIdentifier];
        _format = card.format;
        _previousBrightness = [UIScreen mainScreen].brightness;
        self.modalPresentationStyle = UIModalPresentationFullScreen;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = [UIColor whiteColor];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeCustom];
    close.translatesAutoresizingMaskIntoConstraints = NO;
    [close setTitle:@"Закрыть" forState:UIControlStateNormal];
    [close setTitleColor:MHColorAccent() forState:UIControlStateNormal];
    close.titleLabel.font = MHFont(16.0, UIFontWeightSemibold);
    close.contentEdgeInsets = UIEdgeInsetsMake(8.0, 12.0, 8.0, 12.0);
    [close addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];

    UILabel *storeLabel = [[UILabel alloc] init];
    storeLabel.font = MHFont(23.0, UIFontWeightBold);
    storeLabel.textColor = MHColorText();
    storeLabel.textAlignment = NSTextAlignmentCenter;
    storeLabel.text = self.store.name ?: @"Карта лояльности";

    UILabel *subtitle = [[UILabel alloc] init];
    subtitle.font = MHFont(12.0, UIFontWeightSemibold);
    subtitle.textColor = self.store.tintColor ?: MHColorSecondary();
    subtitle.textAlignment = NSTextAlignmentCenter;
    subtitle.text = @"КАРТА ЛОЯЛЬНОСТИ";

    UIImageView *image = [[UIImageView alloc] init];
    image.contentMode = UIViewContentModeScaleAspectFit;
    image.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *number = [[UILabel alloc] init];
    number.font = [UIFont monospacedDigitSystemFontOfSize:22.0 weight:UIFontWeightSemibold];
    number.textColor = MHColorText();
    number.textAlignment = NSTextAlignmentCenter;
    number.adjustsFontSizeToFitWidth = YES;
    number.minimumScaleFactor = 0.5;
    number.text = MHFormatCardNumber(self.card.number);

    UISegmentedControl *control = [[UISegmentedControl alloc] initWithItems:@[ @"Code 128", @"EAN-13", @"QR" ]];
    control.selectedSegmentIndex = [self segmentIndexForFormat:self.format];
    [control addTarget:self action:@selector(formatChanged:) forControlEvents:UIControlEventValueChanged];
    control.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *hint = [[UILabel alloc] init];
    hint.font = MHFont(13.0, UIFontWeightRegular);
    hint.textColor = MHColorSecondary();
    hint.textAlignment = NSTextAlignmentCenter;
    hint.numberOfLines = 0;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ storeLabel, subtitle, image, number, control, hint ]];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.alignment = UIStackViewAlignmentFill;
    stack.spacing = 16.0;

    [self.view addSubview:close];
    [self.view addSubview:stack];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [close.topAnchor constraintEqualToAnchor:safe.topAnchor constant:6.0],
        [close.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12.0],

        [stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:22.0],
        [stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-22.0],
        [stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],

        [image.heightAnchor constraintEqualToConstant:190.0],
    ]];

    self.imageView = image;
    self.hintLabel = hint;
    self.formatControl = control;

    [self updateCode];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];

    [UIScreen mainScreen].brightness = 1.0;
    [UIApplication sharedApplication].idleTimerDisabled = YES;

    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self
               selector:@selector(applicationDidEnterBackground:)
                   name:UIApplicationDidEnterBackgroundNotification
                 object:nil];
    [center addObserver:self
               selector:@selector(applicationWillEnterForeground:)
                   name:UIApplicationWillEnterForegroundNotification
                 object:nil];

    [self updateCode];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self restoreScreen];
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDefault;
}

#pragma mark - Экран

- (void)restoreScreen {
    [UIScreen mainScreen].brightness = self.previousBrightness;
    [UIApplication sharedApplication].idleTimerDisabled = NO;
}

- (void)applicationDidEnterBackground:(NSNotification *)notification {
    [self restoreScreen];
}

- (void)applicationWillEnterForeground:(NSNotification *)notification {
    [UIScreen mainScreen].brightness = 1.0;
    [UIApplication sharedApplication].idleTimerDisabled = YES;
}

#pragma mark - Код

- (NSInteger)segmentIndexForFormat:(MHBarcodeFormat)format {
    switch (format) {
        case MHBarcodeFormatEAN13:
            return 1;
        case MHBarcodeFormatQR:
            return 2;
        case MHBarcodeFormatCode128:
        default:
            return 0;
    }
}

- (MHBarcodeFormat)formatForSegmentIndex:(NSInteger)index {
    if (index == 1) {
        return MHBarcodeFormatEAN13;
    }
    if (index == 2) {
        return MHBarcodeFormatQR;
    }
    return MHBarcodeFormatCode128;
}

- (void)updateCode {
    UIImage *image = MHBarcodeImage(self.card.number, self.format);
    self.imageView.image = image;

    if (image) {
        self.hintLabel.textColor = MHColorSecondary();
        self.hintLabel.text = @"Яркость экрана увеличена до максимума. Покажите код сканеру на кассе.";
    } else {
        NSString *error = MHBarcodeValidationError(self.card.number, self.format);
        self.hintLabel.textColor = MHColorDanger();
        self.hintLabel.text = error ?: @"Не удалось построить код в этом формате. Попробуйте другой.";
    }
}

- (void)formatChanged:(UISegmentedControl *)control {
    self.format = [self formatForSegmentIndex:control.selectedSegmentIndex];
    [self updateCode];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
