#import <UIKit/UIKit.h>

#import "MHModels.h"

NS_ASSUME_NONNULL_BEGIN

@interface MHProductCell : UICollectionViewCell

@property (nonatomic, copy, nullable) void (^onFavoriteTapped)(MHProduct *product);

- (void)configureWithProduct:(MHProduct *)product;

@end

NS_ASSUME_NONNULL_END
