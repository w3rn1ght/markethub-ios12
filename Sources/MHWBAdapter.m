#import "MHStoreAdapter.h"

#import "MHAdapterUtils.h"
#import "MHJavaScript.h"
#import "MHWBAdapter.h"

static NSString *MHWBEncodedQuery(NSString *query) {
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    return [query stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
}

static NSString *MHWBSearchURL(NSString *version, NSString *query) {
    return [NSString stringWithFormat:
            @"https://search.wb.ru/exactmatch/ru/common/%@/search"
            @"?appType=1&curr=rub&dest=-1257786&query=%@&resultset=catalog&spp=30&limit=100",
            version, MHWBEncodedQuery(query)];
}

static NSString *MHWBDetailURL(NSString *identifier) {
    return [NSString stringWithFormat:
            @"https://card.wb.ru/cards/v1/detail?appType=1&curr=rub&dest=-1257786&spp=30&nm=%@",
            identifier];
}

@implementation MHWBAdapter

- (void)loadHomeProductsWithCompletion:(MHProductsCompletion)completion {
    [self searchProductsWithQuery:@"хиты продаж" completion:completion];
}

- (void)searchProductsWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        completion(@[], MHAdapterError(@"Введите запрос"));
        return;
    }
    NSArray<NSString *> *versions = @[ @"v13", @"v9", @"v5", @"v4" ];
    [self tryVersions:versions index:0 query:trimmed completion:completion];
}

- (void)tryVersions:(NSArray<NSString *> *)versions
              index:(NSUInteger)index
              query:(NSString *)query
         completion:(MHProductsCompletion)completion {
    if (index >= versions.count) {
        [self loadSearchPageWithQuery:query completion:completion];
        return;
    }

    NSString *url = MHWBSearchURL(versions[index], query);
    [self.client fetchJSONFromURLString:url completion:^(id result, NSError *error) {
        NSArray<MHProduct *> *products = result ? MHProductsFromWBJSON(result, self.store) : @[];
        if (products.count > 0) {
            completion(products, nil);
            return;
        }
        [self tryVersions:versions index:index + 1 query:query completion:completion];
    }];
}

- (void)loadSearchPageWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    NSURL *url = [self.store searchURLForQuery:query];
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
        completion(MHProductsFromDOMJSON(result, self.store), nil);
    }];
}

- (void)loadProductsForCategory:(MHCategory *)category completion:(MHProductsCompletion)completion {
    [self searchProductsWithQuery:category.query completion:completion];
}

- (void)loadProductDetails:(MHProduct *)product completion:(MHProductCompletion)completion {
    if (product.identifier.length == 0) {
        completion(product, nil);
        return;
    }

    [self.client fetchJSONFromURLString:MHWBDetailURL(product.identifier) completion:^(id result, NSError *error) {
        NSArray<MHProduct *> *products = result ? MHProductsFromWBJSON(result, self.store) : @[];
        MHProduct *detailed = products.firstObject;
        if (detailed) {
            detailed.identifier = product.identifier;
            detailed.storeIdentifier = product.storeIdentifier;
            if (detailed.title.length == 0) detailed.title = product.title;
            if (detailed.imageURLString.length == 0) detailed.imageURLString = product.imageURLString;
            if (detailed.productURLString.length == 0) detailed.productURLString = MHWBProductURLString(product.identifier.integerValue);
            completion(detailed, nil);
            return;
        }
        [self loadProductPageForProduct:product completion:completion];
    }];
}

- (void)loadProductPageForProduct:(MHProduct *)product completion:(MHProductCompletion)completion {
    NSString *urlString = product.productURLString;
    if (urlString.length == 0) {
        urlString = MHWBProductURLString(product.identifier.integerValue);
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
                    if (detailed.ratingText.length == 0) detailed.ratingText = fromJSONLD.ratingText;
                    if (detailed.feedbackText.length == 0) detailed.feedbackText = fromJSONLD.feedbackText;
                    if (detailed.imageURLStrings.count == 0) detailed.imageURLStrings = fromJSONLD.imageURLStrings;
                }
            }
        }
        if (!detailed) {
            detailed = product;
        } else {
            detailed.identifier = product.identifier;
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
    [self.client loadPageURLString:@"https://www.wildberries.ru/lk/favorites"
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Wildberries, чтобы увидеть избранное"));
            return;
        }
        NSArray<MHProduct *> *products = MHProductsFromDOMJSON(result, self.store);
        if (products.count > 0) {
            completion(products, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Wildberries, чтобы увидеть избранное"));
        }
    }];
}

- (void)loadOrdersWithCompletion:(MHOrdersCompletion)completion {
    [self.client loadPageURLString:@"https://www.wildberries.ru/lk/myorders"
                   extractorScript:MHJSOrdersExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Wildberries, чтобы увидеть заказы"));
            return;
        }
        NSArray<MHOrder *> *orders = MHOrdersFromDOMJSON(result, self.store);
        if (orders.count > 0) {
            completion(orders, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Wildberries, чтобы увидеть заказы"));
        }
    }];
}

- (void)loadProfileWithCompletion:(MHProfileCompletion)completion {
    [self.client loadPageURLString:@"https://www.wildberries.ru/lk"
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
