#import "MHStoreAdapter.h"

#import "MHAdapterUtils.h"
#import "MHJavaScript.h"
#import "MHYandexAdapter.h"

@implementation MHYandexAdapter

- (void)loadHomeProductsWithCompletion:(MHProductsCompletion)completion {
    [self.client loadPageURLString:self.store.homeURLString
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *result, NSError *error) {
        NSArray<MHProduct *> *products = result ? MHProductsFromDOMJSON(result, self.store) : @[];
        if (products.count > 0) {
            completion(products, nil);
            return;
        }
        NSString *challenge = MHChallengeMessageForPage(result);
        if (challenge) {
            completion(@[], MHAdapterError(challenge));
            return;
        }
        [self searchProductsWithQuery:@"хиты продаж" completion:completion];
    }];
}

- (void)searchProductsWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        completion(@[], MHAdapterError(@"Введите запрос"));
        return;
    }
    NSURL *url = [self.store searchURLForQuery:trimmed];
    if (!url) {
        completion(@[], MHAdapterError(@"Не удалось построить поисковый запрос"));
        return;
    }
    [self.client loadPageURLString:url.absoluteString
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        NSArray<MHProduct *> *products = MHProductsFromDOMJSON(result, self.store);
        if (products.count > 0) {
            completion(products, nil);
            return;
        }
        NSString *challenge = MHChallengeMessageForPage(result);
        completion(@[], challenge ? MHAdapterError(challenge) : nil);
    }];
}

- (void)loadProductsForCategory:(MHCategory *)category completion:(MHProductsCompletion)completion {
    [self searchProductsWithQuery:category.query completion:completion];
}

- (void)loadProductDetails:(MHProduct *)product completion:(MHProductCompletion)completion {
    NSString *urlString = product.productURLString;
    if (urlString.length == 0) {
        urlString = [NSString stringWithFormat:@"https://m.market.yandex.ru/product/%@", product.identifier];
    }

    [self.client loadPageURLString:urlString
                   extractorScript:MHJSProductDetailsExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(product, nil);
            return;
        }
        id object = MHJSONObjectFromText(result);
        NSDictionary *payload = [object isKindOfClass:[NSDictionary class]] ? (NSDictionary *)object : nil;
        NSDictionary *raw = payload[@"product"];
        MHProduct *detailed = raw ? MHProductFromDictionary(raw, self.store) : nil;
        id jsonld = payload[@"jsonld"];
        if ([jsonld isKindOfClass:[NSDictionary class]]) {
            MHProduct *fromJSONLD = MHProductFromJSONLD((NSDictionary *)jsonld, self.store);
            if (fromJSONLD) {
                if (!detailed) {
                    detailed = fromJSONLD;
                } else {
                    if (detailed.detailsText.length == 0) detailed.detailsText = fromJSONLD.detailsText;
                    if (detailed.priceText.length == 0) detailed.priceText = fromJSONLD.priceText;
                    if (detailed.ratingText.length == 0) detailed.ratingText = fromJSONLD.ratingText;
                    if (detailed.feedbackText.length == 0) detailed.feedbackText = fromJSONLD.feedbackText;
                    if (detailed.imageURLStrings.count == 0) detailed.imageURLStrings = fromJSONLD.imageURLStrings;
                }
            }
        }
        if (!detailed) {
            detailed = product;
        } else {
            detailed.identifier = product.identifier.length > 0 ? product.identifier : detailed.identifier;
            detailed.storeIdentifier = product.storeIdentifier;
            if (detailed.productURLString.length == 0) detailed.productURLString = urlString;
            if (detailed.title.length == 0) detailed.title = product.title;
            if (detailed.priceText.length == 0) detailed.priceText = product.priceText;
            if (detailed.imageURLString.length == 0) detailed.imageURLString = product.imageURLString;
        }
        completion(detailed, nil);
    }];
}

- (void)loadFavoritesWithCompletion:(MHProductsCompletion)completion {
    [self.client loadPageURLString:@"https://m.market.yandex.ru/my/favorites"
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Яндекса, чтобы увидеть избранное"));
            return;
        }
        NSArray<MHProduct *> *products = MHProductsFromDOMJSON(result, self.store);
        if (products.count > 0) {
            completion(products, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Яндекса, чтобы увидеть избранное"));
        }
    }];
}

- (void)loadOrdersWithCompletion:(MHOrdersCompletion)completion {
    [self.client loadPageURLString:@"https://m.market.yandex.ru/my/orders"
                   extractorScript:MHJSOrdersExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Яндекса, чтобы увидеть заказы"));
            return;
        }
        NSArray<MHOrder *> *orders = MHOrdersFromDOMJSON(result, self.store);
        if (orders.count > 0) {
            completion(orders, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Яндекса, чтобы увидеть заказы"));
        }
    }];
}

- (void)loadProfileWithCompletion:(MHProfileCompletion)completion {
    [self.client loadPageURLString:@"https://m.market.yandex.ru/my"
                   extractorScript:MHJSProfileExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        completion(MHProfileFromDOMJSON(result, self.store), nil);
    }];
}

@end
