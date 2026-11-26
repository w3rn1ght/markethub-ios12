#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Простой экран с текстом: используется для «Справки» и «О приложении».
@interface MHTextViewController : UIViewController

- (instancetype)initWithTitle:(NSString *)title text:(NSString *)text;

@end

NS_ASSUME_NONNULL_END
