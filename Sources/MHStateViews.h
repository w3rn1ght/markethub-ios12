#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface MHEmptyStateView : UIView

- (instancetype)initWithTitle:(NSString *)title
                       message:(nullable NSString *)message
                   buttonTitle:(nullable NSString *)buttonTitle
                        action:(nullable void (^)(void))action;

@end

@interface MHLoadingView : UIView

- (void)start;
- (void)stop;

@end

NS_ASSUME_NONNULL_END
