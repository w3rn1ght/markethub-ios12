#import <Foundation/Foundation.h>

#import "MHModels.h"
#import "MHStoreAdapter.h"
#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

extern NSString * const MHActiveStoreDidChangeNotification;

/// Общее состояние приложения: выбранный магазин, его адаптер и история
/// просмотров. Экраны не создают адаптеры сами — иначе на каждый переход
/// появлялся бы новый невидимый WKWebView.
@interface MHStoreSession : NSObject

+ (instancetype)sharedSession;

@property (nonatomic, strong, readonly) MHStore *activeStore;
@property (nonatomic, strong, readonly) id<MHStoreAdapter> adapter;

- (void)setActiveStore:(MHStore *)store;
- (id<MHStoreAdapter>)adapterForStore:(MHStore *)store;

- (void)addRecentProduct:(MHProduct *)product;
- (NSArray<MHProduct *> *)recentProducts;
- (void)clearRecentProducts;

@end

NS_ASSUME_NONNULL_END
