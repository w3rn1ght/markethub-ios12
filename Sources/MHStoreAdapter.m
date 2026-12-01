#import "MHStoreAdapter.h"

#import "MHAdapterUtils.h"
#import "MHOzonAdapter.h"
#import "MHWBAdapter.h"
#import "MHYandexAdapter.h"

@implementation MHStoreAdapter

- (instancetype)initWithStore:(MHStore *)store {
    self = [super init];
    if (self) {
        _store = store;
        _client = [[MHStoreClient alloc] initWithStore:store];
    }
    return self;
}

+ (instancetype)adapterForStore:(MHStore *)store {
    if ([store.identifier isEqualToString:@"ozon"]) {
        return [[MHOzonAdapter alloc] initWithStore:store];
    }
    if ([store.identifier isEqualToString:@"wb"]) {
        return [[MHWBAdapter alloc] initWithStore:store];
    }
    if ([store.identifier isEqualToString:@"yandex"]) {
        return [[MHYandexAdapter alloc] initWithStore:store];
    }
    return [[MHStoreAdapter alloc] initWithStore:store];
}

+ (NSArray<MHCategory *> *)categoriesForStore:(MHStore *)store {
    return MHCategoriesForStore(store);
}

- (void)loadHomeProductsWithCompletion:(MHProductsCompletion)completion {
    completion(@[], MHAdapterError(@"Раздел пока не поддерживается"));
}

- (void)searchProductsWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    completion(@[], MHAdapterError(@"Поиск пока не поддерживается"));
}

- (void)loadProductsForCategory:(MHCategory *)category completion:(MHProductsCompletion)completion {
    completion(@[], MHAdapterError(@"Категория пока не поддерживается"));
}

- (void)loadProductDetails:(MHProduct *)product completion:(MHProductCompletion)completion {
    completion(nil, MHAdapterError(@"Карточка товара пока не поддерживается"));
}

- (void)loadFavoritesWithCompletion:(MHProductsCompletion)completion {
    completion(@[], MHAdapterError(@"Избранное пока не поддерживается"));
}

- (void)loadOrdersWithCompletion:(MHOrdersCompletion)completion {
    completion(@[], MHAdapterError(@"Заказы пока не поддерживаются"));
}

- (void)loadProfileWithCompletion:(MHProfileCompletion)completion {
    MHProfile *profile = [[MHProfile alloc] init];
    completion(profile, nil);
}

@end
