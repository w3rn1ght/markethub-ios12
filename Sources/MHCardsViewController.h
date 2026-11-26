#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Список карт лояльности. Если storeIdentifier == nil — показываются карты всех
/// магазинов, сгруппированные по магазину.
@interface MHCardsViewController : UITableViewController

- (instancetype)initWithStoreIdentifier:(nullable NSString *)storeIdentifier;

@end

NS_ASSUME_NONNULL_END
