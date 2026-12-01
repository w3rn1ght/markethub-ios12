#import "MHCategoryCell.h"

#import "MHTheme.h"

@interface MHCategoryCell ()
@property (nonatomic, strong) UIView *circleView;
@property (nonatomic, strong) UILabel *emojiLabel;
@property (nonatomic, strong) UILabel *titleLabel;
@end

@implementation MHCategoryCell

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.contentView.backgroundColor = MHColorChip();
        self.contentView.layer.cornerRadius = 16.0;
        self.contentView.clipsToBounds = YES;

        UIView *circle = [[UIView alloc] initWithFrame:CGRectZero];
        circle.translatesAutoresizingMaskIntoConstraints = NO;
        circle.layer.cornerRadius = 24.0;
        self.circleView = circle;
        [self.contentView addSubview:circle];

        UILabel *emoji = [[UILabel alloc] initWithFrame:CGRectZero];
        emoji.translatesAutoresizingMaskIntoConstraints = NO;
        emoji.font = MHFont(24.0, UIFontWeightRegular);
        emoji.textAlignment = NSTextAlignmentCenter;
        self.emojiLabel = emoji;
        [circle addSubview:emoji];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectZero];
        title.translatesAutoresizingMaskIntoConstraints = NO;
        title.font = MHFont(11.5, UIFontWeightSemibold);
        title.textColor = MHColorText();
        title.textAlignment = NSTextAlignmentCenter;
        title.numberOfLines = 2;
        self.titleLabel = title;
        [self.contentView addSubview:title];

        [NSLayoutConstraint activateConstraints:@[
            [circle.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:10.0],
            [circle.centerXAnchor constraintEqualToAnchor:self.contentView.centerXAnchor],
            [circle.widthAnchor constraintEqualToConstant:48.0],
            [circle.heightAnchor constraintEqualToConstant:48.0],

            [emoji.centerXAnchor constraintEqualToAnchor:circle.centerXAnchor],
            [emoji.centerYAnchor constraintEqualToAnchor:circle.centerYAnchor],

            [title.topAnchor constraintEqualToAnchor:circle.bottomAnchor constant:6.0],
            [title.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:5.0],
            [title.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-5.0],
        ]];
    }
    return self;
}

- (void)configureWithCategory:(MHCategory *)category {
    self.emojiLabel.text = category.emoji ?: @"•";
    self.titleLabel.text = category.title;
    self.circleView.backgroundColor = [category.color colorWithAlphaComponent:0.14];
}

@end
