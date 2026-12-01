#import <UIKit/UIKit.h>

#import "MHModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface MHProductStripView : UIView

@property (nonatomic, copy, nullable) void (^onProductSelected)(MHProduct *product);
@property (nonatomic, copy, nullable) void (^onSeeAll)(void);

- (instancetype)initWithTitle:(NSString *)title;
- (void)setProducts:(NSArray<MHProduct *> *)products;

@end

NS_ASSUME_NONNULL_END
