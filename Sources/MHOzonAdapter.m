#import "MHStoreAdapter.h"

#import "MHAdapterUtils.h"
#import "MHJavaScript.h"
#import "MHOzonAdapter.h"

static NSString *MHOzonAPIURL(NSString *path) {
    // Значение url= кодируется целиком: ?, =, & и кириллица должны уйти в
    // percent-encoding, иначе Ozon примет только первую часть пути.
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~/"];
    NSString *encoded = [path stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
    return [@"https://www.ozon.ru/api/composer-api.bx/page/json/v2?url=" stringByAppendingString:encoded];
}

static NSString *MHOzonSearchPath(NSString *query) {
    return [NSString stringWithFormat:@"/search/?text=%@&from_global=true", query ?: @""];
}

static void MHMergeProduct(MHProduct *target, MHProduct *source) {
    if (!target || !source) {
        return;
    }
    if (target.title.length == 0) target.title = source.title;
    if (target.brand.length == 0) target.brand = source.brand;
    if (target.priceText.length == 0) target.priceText = source.priceText;
    if (target.oldPriceText.length == 0) target.oldPriceText = source.oldPriceText;
    if (target.imageURLString.length == 0) target.imageURLString = source.imageURLString;
    if (target.productURLString.length == 0) target.productURLString = source.productURLString;
    if (target.ratingText.length == 0) target.ratingText = source.ratingText;
    if (target.feedbackText.length == 0) target.feedbackText = source.feedbackText;
    if (target.badgeText.length == 0) target.badgeText = source.badgeText;
    if (target.detailsText.length == 0) target.detailsText = source.detailsText;
    if (target.imageURLStrings.count == 0) target.imageURLStrings = source.imageURLStrings;
    if (target.characteristics.count == 0) target.characteristics = source.characteristics;
    if (target.reviews.count == 0) target.reviews = source.reviews;
}

@implementation MHOzonAdapter

- (void)loadHomeProductsWithCompletion:(MHProductsCompletion)completion {
    [self.client loadJSONFromURLString:MHOzonAPIURL(@"/") completion:^(id result, NSError *error) {
        NSArray<MHProduct *> *products = result ? MHProductsFromOzonJSON(result, self.store) : @[];
        if (products.count > 0) {
            completion(products, nil);
            return;
        }
        [self loadPageProductsFromURLString:@"https://www.ozon.ru/"
                                  completion:^(NSArray<MHProduct *> *pageProducts, NSError *pageError) {
            if (pageProducts.count > 0) {
                completion(pageProducts, nil);
                return;
            }
            [self searchProductsWithQuery:@"хиты продаж" completion:completion];
        }];
    }];
}

- (void)searchProductsWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        completion(@[], MHAdapterError(@"Введите запрос"));
        return;
    }

    [self.client loadJSONFromURLString:MHOzonAPIURL(MHOzonSearchPath(trimmed))
                            completion:^(id result, NSError *error) {
        NSArray<MHProduct *> *products = result ? MHProductsFromOzonJSON(result, self.store) : @[];
        if (products.count > 0) {
            completion(products, nil);
            return;
        }
        [self loadSearchPageWithQuery:trimmed completion:completion];
    }];
}

- (void)loadSearchPageWithQuery:(NSString *)query completion:(MHProductsCompletion)completion {
    NSURL *url = [self.store searchURLForQuery:query];
    if (!url) {
        completion(@[], MHAdapterError(@"Не удалось построить поисковый запрос"));
        return;
    }
    [self loadPageProductsFromURLString:url.absoluteString completion:completion];
}

- (void)loadPageProductsFromURLString:(NSString *)urlString completion:(MHProductsCompletion)completion {
    [self.client loadPageURLString:urlString
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], error);
            return;
        }
        NSArray<MHProduct *> *products = MHProductsFromDOMJSON(result, self.store);
        NSString *challenge = products.count > 0 ? nil : MHChallengeMessageForPage(result);
        completion(products, challenge ? MHAdapterError(challenge) : nil);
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

    NSString *path = [NSString stringWithFormat:@"/product/%@/", product.identifier];
    [self.client loadJSONFromURLString:MHOzonAPIURL(path) completion:^(id result, NSError *error) {
        MHProduct *detailed = result ? MHProductFromOzonProductJSON(result, product, self.store) : nil;
        BOOL hasDetails = detailed.imageURLString.length > 0 ||
                          detailed.detailsText.length > 0 ||
                          detailed.characteristics.count > 0 ||
                          detailed.imageURLStrings.count > 1;
        if (detailed && hasDetails && detailed.detailsText.length > 0 && detailed.characteristics.count > 0) {
            completion(detailed, nil);
            return;
        }
        [self loadProductPageForProduct:product base:detailed completion:completion];
    }];
}

- (void)loadProductPageForProduct:(MHProduct *)product
                             base:(MHProduct *)base
                       completion:(MHProductCompletion)completion {
    NSString *urlString = product.productURLString;
    if (urlString.length == 0) {
        urlString = [NSString stringWithFormat:@"https://www.ozon.ru/product/%@/", product.identifier];
    }

    [self.client loadPageURLString:urlString
                   extractorScript:MHJSProductDetailsExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(base ?: product, nil);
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
                    MHMergeProduct(detailed, fromJSONLD);
                }
            }
        }

        if (!detailed) {
            detailed = base ?: product;
        } else {
            if (base) MHMergeProduct(detailed, base);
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
    [self.client loadPageURLString:@"https://www.ozon.ru/my/favorites"
                   extractorScript:MHJSProductListExtractor()
                        completion:^(NSString *pageResult, NSError *pageError) {
        NSArray<MHProduct *> *fromPage = pageError ? @[] : MHProductsFromDOMJSON(pageResult, self.store);
        if (fromPage.count > 0) {
            completion(fromPage, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Ozon, чтобы увидеть избранное"));
        }
    }];
}

- (void)loadOrdersWithCompletion:(MHOrdersCompletion)completion {
    [self.client loadPageURLString:@"https://www.ozon.ru/my/orderlist"
                   extractorScript:MHJSOrdersExtractor()
                        completion:^(NSString *result, NSError *error) {
        if (error) {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Ozon, чтобы увидеть заказы"));
            return;
        }
        NSArray<MHOrder *> *orders = MHOrdersFromDOMJSON(result, self.store);
        if (orders.count > 0) {
            completion(orders, nil);
        } else {
            completion(@[], MHAdapterError(@"Войдите в аккаунт Ozon, чтобы увидеть заказы"));
        }
    }];
}

- (void)loadProfileWithCompletion:(MHProfileCompletion)completion {
    [self.client loadPageURLString:@"https://www.ozon.ru/my/"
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
