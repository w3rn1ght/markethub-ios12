#import "MHTextViewController.h"

#import "MHTheme.h"

@interface MHTextViewController ()

@property (nonatomic, copy) NSString *text;

@end

@implementation MHTextViewController

- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        self.title = title;
        _text = [text copy];
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];

    self.view.backgroundColor = MHColorBackground();

    UITextView *textView = [[UITextView alloc] initWithFrame:CGRectZero];
    textView.translatesAutoresizingMaskIntoConstraints = NO;
    textView.editable = NO;
    textView.selectable = YES;
    textView.alwaysBounceVertical = YES;
    textView.backgroundColor = MHColorBackground();
    textView.textColor = MHColorText();
    textView.font = MHFont(15.0, UIFontWeightRegular);
    textView.textContainerInset = UIEdgeInsetsMake(16.0, 16.0, 28.0, 16.0);
    textView.text = self.text;

    [self.view addSubview:textView];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [textView.topAnchor constraintEqualToAnchor:safe.topAnchor],
        [textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [textView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];
}

@end
