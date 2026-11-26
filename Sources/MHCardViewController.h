#import <UIKit/UIKit.h>

@class MHCard;

NS_ASSUME_NONNULL_BEGIN

/// Полноэкранный показ кода карты: поднимает яркость, отключает автоблокировку
/// и позволяет на ходу переключить формат (Code 128 / EAN-13 / QR).
@interface MHCardViewController : UIViewController

- (instancetype)initWithCard:(MHCard *)card;

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
