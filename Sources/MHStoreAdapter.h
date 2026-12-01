#import <Foundation/Foundation.h>

#import "MHModels.h"
#import "MHStoreCatalog.h"
#import "MHStoreClient.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^MHProductsCompletion)(NSArray<MHProduct *> * _Nullable products, NSError * _Nullable error);
typedef void (^MHProductCompletion)(MHProduct * _Nullable product, NSError * _Nullable error);
typedef void (^MHOrdersCompletion)(NSArray<MHOrder *> * _Nullable orders, NSError * _Nullable error);
typedef void (^MHProfileCompletion)(MHProfile * _Nullable profile, NSError * _Nullable error);

@protocol MHStoreAdapter <NSObject>

- (void)loadHomeProductsWithCompletion:(MHProductsCompletion)completion;
- (void)searchProductsWithQuery:(NSString *)query completion:(MHProductsCompletion)completion;
- (void)loadProductsForCategory:(MHCategory *)category completion:(MHProductsCompletion)completion;
- (void)loadProductDetails:(MHProduct *)product completion:(MHProductCompletion)completion;
- (void)loadFavoritesWithCompletion:(MHProductsCompletion)completion;
- (void)loadOrdersWithCompletion:(MHOrdersCompletion)completion;
- (void)loadProfileWithCompletion:(MHProfileCompletion)completion;

@end

@interface MHStoreAdapter : NSObject <MHStoreAdapter>

@property (nonatomic, strong, readonly) MHStore *store;
@property (nonatomic, strong, readonly) MHStoreClient *client;

- (instancetype)initWithStore:(MHStore *)store;

+ (instancetype)adapterForStore:(MHStore *)store;
+ (NSArray<MHCategory *> *)categoriesForStore:(MHStore *)store;

@end

NS_ASSUME_NONNULL_END
