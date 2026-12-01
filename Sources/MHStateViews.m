#import "MHStateViews.h"

#import "MHTheme.h"

#import <objc/runtime.h>

static char MHStateActionKey;

@implementation MHEmptyStateView

- (instancetype)initWithTitle:(NSString *)title
                       message:(NSString *)message
                   buttonTitle:(NSString *)buttonTitle
                        action:(void (^)(void))action {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        self.backgroundColor = MHColorBackground();

        UILabel *icon = [[UILabel alloc] initWithFrame:CGRectZero];
        icon.text = @"🛍️";
        icon.font = MHFont(44.0, UIFontWeightRegular);
        icon.textAlignment = NSTextAlignmentCenter;

        UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        titleLabel.text = title;
        titleLabel.font = MHFont(18.0, UIFontWeightSemibold);
        titleLabel.textColor = MHColorText();
        titleLabel.textAlignment = NSTextAlignmentCenter;
        titleLabel.numberOfLines = 0;

        UILabel *messageLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        messageLabel.text = message;
        messageLabel.font = MHFont(13.5, UIFontWeightRegular);
        messageLabel.textColor = MHColorSecondary();
        messageLabel.textAlignment = NSTextAlignmentCenter;
        messageLabel.numberOfLines = 0;

        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[ icon, titleLabel, messageLabel ]];
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.axis = UILayoutConstraintAxisVertical;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.spacing = 8.0;
        [self addSubview:stack];

        UIButton *button = nil;
        if (buttonTitle.length > 0 && action) {
            button = MHPillButton(buttonTitle, MHColorAccent(), self, @selector(buttonTapped));
            button.contentEdgeInsets = UIEdgeInsetsMake(10.0, 20.0, 10.0, 20.0);
            button.titleLabel.font = MHFont(14.0, UIFontWeightSemibold);
            button.translatesAutoresizingMaskIntoConstraints = NO;
            objc_setAssociatedObject(button, &MHStateActionKey, [action copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
            [stack addArrangedSubview:button];
        }

        [NSLayoutConstraint activateConstraints:@[
            [stack.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [stack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [stack.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.leadingAnchor constant:28.0],
            [stack.trailingAnchor constraintLessThanOrEqualToAnchor:self.trailingAnchor constant:-28.0],
        ]];
    }
    return self;
}

- (void)buttonTapped {
    for (UIView *view in self.subviews) {
        if ([view isKindOfClass:[UIStackView class]]) {
            for (UIView *arranged in ((UIStackView *)view).arrangedSubviews) {
                if ([arranged isKindOfClass:[UIButton class]]) {
                    void (^action)(void) = (void (^)(void))objc_getAssociatedObject(arranged, &MHStateActionKey);
                    if (action) {
                        action();
                    }
                }
            }
        }
    }
}

@end

@interface MHLoadingView ()
@property (nonatomic, strong) UIActivityIndicatorView *indicator;
@property (nonatomic, strong) UILabel *label;
@end

@implementation MHLoadingView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.88];

        UIActivityIndicatorView *indicator = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        indicator.translatesAutoresizingMaskIntoConstraints = NO;

        UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
        label.translatesAutoresizingMaskIntoConstraints = NO;
        label.text = @"Загружаем…";
        label.font = MHFont(13.0, UIFontWeightMedium);
        label.textColor = MHColorSecondary();
        self.indicator = indicator;
        self.label = label;

        [self addSubview:indicator];
        [self addSubview:label];

        [NSLayoutConstraint activateConstraints:@[
            [indicator.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [indicator.centerYAnchor constraintEqualToAnchor:self.centerYAnchor constant:-12.0],
            [label.topAnchor constraintEqualToAnchor:indicator.bottomAnchor constant:8.0],
            [label.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        ]];
    }
    return self;
}

- (void)start {
    self.hidden = NO;
    [self.indicator startAnimating];
}

- (void)stop {
    [self.indicator stopAnimating];
    self.hidden = YES;
}

@end
