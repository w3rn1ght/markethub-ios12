#import "MHAdapterUtils.h"

#import "MHTheme.h"

#import <math.h>

static NSError *MHErrorWithMessage(NSString *message) {
    return [NSError errorWithDomain:@"MHAdapter"
                               code:1
                           userInfo:@{ NSLocalizedDescriptionKey: message ?: @"Не удалось разобрать ответ магазина" }];
}

NSError *MHAdapterError(NSString *message) {
    return MHErrorWithMessage(message);
}

NSString *MHStringValue(id value) {
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return nil;
}

id MHFirstValue(NSDictionary *dictionary, NSArray<NSString *> *keys) {
    if (![dictionary isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    for (NSString *key in keys) {
        id value = dictionary[key];
        if (value && value != [NSNull null]) {
            return value;
        }
    }
    for (NSString *key in keys) {
        for (NSString *actualKey in dictionary) {
            if ([actualKey caseInsensitiveCompare:key] == NSOrderedSame) {
                id value = dictionary[actualKey];
                if (value && value != [NSNull null]) {
                    return value;
                }
            }
        }
    }
    return nil;
}

NSString *MHFirstString(NSDictionary *dictionary, NSArray<NSString *> *keys) {
    return MHStringValue(MHFirstValue(dictionary, keys));
}

NSString *MHJSONStringFromObject(id object) {
    if (!object) {
        return @"";
    }
    if ([object isKindOfClass:[NSString class]]) {
        return (NSString *)object;
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
    if (!data) {
        return @"";
    }
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
}

id MHJSONObjectFromText(NSString *text) {
    if (![text isKindOfClass:[NSString class]] || text.length == 0) {
        return nil;
    }
    NSString *json = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([json hasPrefix:@"\uFEFF"]) {
        json = [json substringFromIndex:1];
    }
    for (NSString *prefix in @[ @"for(;;);", @")]}',", @"while(1);" ]) {
        if ([json hasPrefix:prefix]) {
            json = [json substringFromIndex:prefix.length];
            break;
        }
    }
    NSData *data = [json dataUsingEncoding:NSUTF8StringEncoding];
    id object = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    if (object) {
        return object;
    }

    NSRange objectStart = [json rangeOfString:@"{"];
    NSRange arrayStart = [json rangeOfString:@"["];
    NSUInteger start = NSNotFound;
    if (objectStart.location != NSNotFound && arrayStart.location != NSNotFound) {
        start = MIN(objectStart.location, arrayStart.location);
    } else if (objectStart.location != NSNotFound) {
        start = objectStart.location;
    } else if (arrayStart.location != NSNotFound) {
        start = arrayStart.location;
    }
    if (start == NSNotFound) {
        return nil;
    }
    unichar open = [json characterAtIndex:start];
    unichar close = open == '{' ? '}' : ']';
    NSRange closeRange = [json rangeOfString:[NSString stringWithFormat:@"%C", close]
                                     options:NSBackwardsSearch];
    if (closeRange.location == NSNotFound || closeRange.location <= start) {
        return nil;
    }
    NSString *candidate = [json substringWithRange:NSMakeRange(start, closeRange.location - start + 1)];
    data = [candidate dataUsingEncoding:NSUTF8StringEncoding];
    return data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
}

NSString *MHAbsoluteURLString(NSString *base, NSString *value) {
    if (![value isKindOfClass:[NSString class]] || value.length == 0) {
        return @"";
    }
    NSString *trimmed = [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed.lowercaseString hasPrefix:@"http://"] || [trimmed.lowercaseString hasPrefix:@"https://"]) {
        return trimmed;
    }
    if ([trimmed hasPrefix:@"//"]) {
        return [@"https:" stringByAppendingString:trimmed];
    }
    NSURL *baseURL = [NSURL URLWithString:base ?: @""];
    NSString *origin = @"";
    if (baseURL.scheme.length > 0 && baseURL.host.length > 0) {
        origin = [NSString stringWithFormat:@"%@://%@", baseURL.scheme, baseURL.host];
    }
    if ([trimmed hasPrefix:@"/"]) {
        return [origin stringByAppendingString:trimmed];
    }
    if (origin.length == 0) {
        return trimmed;
    }
    return [origin stringByAppendingFormat:@"/%@", trimmed];
}

NSString *MHStripHTML(NSString *html) {
    if (![html isKindOfClass:[NSString class]] || html.length == 0) {
        return @"";
    }
    NSString *text = html;
    text = [text stringByReplacingOccurrencesOfString:@"<br\\s*/?>" withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0, text.length)];
    text = [text stringByReplacingOccurrencesOfString:@"</p\\s*>" withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0, text.length)];
    text = [text stringByReplacingOccurrencesOfString:@"<[^>]+>" withString:@" " options:NSRegularExpressionSearch range:NSMakeRange(0, text.length)];

    NSArray<NSArray<NSString *> *> *entities = @[
        @[ @"&nbsp;", @" " ], @[ @"&amp;", @"&" ], @[ @"&quot;", @"\"" ],
        @[ @"&#39;", @"'" ], @[ @"&apos;", @"'" ], @[ @"&lt;", @"<" ],
        @[ @"&gt;", @">" ], @[ @"&laquo;", @"«" ], @[ @"&raquo;", @"»" ],
        @[ @"&mdash;", @"—" ], @[ @"&ndash;", @"–" ], @[ @"&hellip;", @"…" ],
    ];
    for (NSArray<NSString *> *pair in entities) {
        text = [text stringByReplacingOccurrencesOfString:pair[0] withString:pair[1]];
    }

    NSArray<NSString *> *parts = [text componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSMutableArray<NSString *> *words = [NSMutableArray array];
    for (NSString *part in parts) {
        if (part.length > 0) {
            [words addObject:part];
        }
    }
    return [words componentsJoinedByString:@" "];
}

#pragma mark - Товары

static BOOL MHLooksLikeProduct(NSDictionary *dictionary) {
    if (![dictionary isKindOfClass:[NSDictionary class]] || dictionary.count == 0) {
        return NO;
    }
    NSString *title = MHFirstString(dictionary, @[ @"name", @"title", @"productName" ]);
    if (title.length < 2) {
        return NO;
    }
    id price = MHFirstValue(dictionary, @[ @"price", @"salePrice", @"finalPrice", @"priceText",
                                          @"salePriceU", @"priceU", @"cardPrice", @"priceWithCard" ]);
    id image = MHFirstValue(dictionary, @[ @"image", @"imageUrl", @"img", @"picture", @"tileImage" ]);
    id identifier = MHFirstValue(dictionary, @[ @"sku", @"id", @"nmId", @"productId", @"wareId" ]);
    if (!price && !image && !identifier) {
        return NO;
    }
    if ([dictionary[@"@type"] isKindOfClass:[NSString class]] &&
        [dictionary[@"@type"] isEqualToString:@"BreadcrumbList"]) {
        return NO;
    }
    return YES;
}

static void MHCollectProductsRecursive(id object, NSMutableArray<NSDictionary *> *result,
                                       NSUInteger depth, NSUInteger limit) {
    if (result.count >= limit || depth > 14) {
        return;
    }
    if ([object isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)object) {
            if (result.count >= limit) {
                return;
            }
            if ([item isKindOfClass:[NSDictionary class]] && MHLooksLikeProduct(item)) {
                [result addObject:item];
            } else {
                MHCollectProductsRecursive(item, result, depth + 1, limit);
            }
        }
    } else if ([object isKindOfClass:[NSDictionary class]]) {
        if (MHLooksLikeProduct(object)) {
            [result addObject:object];
            return;
        }
        for (id value in [(NSDictionary *)object allValues]) {
            MHCollectProductsRecursive(value, result, depth + 1, limit);
        }
    }
}

NSArray<NSDictionary *> *MHCollectProductDictionaries(id object, NSUInteger limit) {
    NSMutableArray<NSDictionary *> *result = [NSMutableArray array];
    MHCollectProductsRecursive(object, result, 0, MAX(limit, 1));
    return result;
}

static NSString *MHPlural(NSUInteger count, NSString *one, NSString *few, NSString *many) {
    NSUInteger lastTwo = count % 100;
    NSUInteger last = count % 10;
    if (lastTwo >= 11 && lastTwo <= 14) {
        return many;
    }
    if (last == 1) {
        return one;
    }
    if (last >= 2 && last <= 4) {
        return few;
    }
    return many;
}

static NSString *MHFeedbackText(id value) {
    if ([value isKindOfClass:[NSNumber class]]) {
        NSInteger count = [(NSNumber *)value integerValue];
        if (count <= 0) {
            return nil;
        }
        return [NSString stringWithFormat:@"%ld %@", (long)count, MHPlural((NSUInteger)count, @"отзыв", @"отзыва", @"отзывов")];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *text = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length == 0 || [text isEqualToString:@"0"]) {
            return nil;
        }
        if ([text.lowercaseString containsString:@"отзыв"]) {
            return text;
        }
        NSInteger count = text.integerValue;
        if (count > 0 && count < 1000000) {
            return [NSString stringWithFormat:@"%ld %@", (long)count, MHPlural((NSUInteger)count, @"отзыв", @"отзыва", @"отзывов")];
        }
        return text;
    }
    return nil;
}

static NSString *MHRatingText(id value) {
    if ([value isKindOfClass:[NSNumber class]]) {
        double rating = [(NSNumber *)value doubleValue];
        if (rating <= 0) {
            return nil;
        }
        return [NSString stringWithFormat:@"%.1f", rating];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *text = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length == 0 || [text isEqualToString:@"0"]) {
            return nil;
        }
        return text;
    }
    if ([value isKindOfClass:[NSDictionary class]]) {
        return MHRatingText(MHFirstValue(value, @[ @"value", @"rating", @"score" ]));
    }
    return nil;
}

static NSString *MHPriceText(id value, BOOL kopecks) {
    if (!value || value == [NSNull null]) {
        return nil;
    }
    if ([value isKindOfClass:[NSDictionary class]]) {
        return MHPriceText(MHFirstValue(value, @[ @"price", @"value", @"amount", @"text", @"product", @"basic" ]), kopecks);
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        double number = [(NSNumber *)value doubleValue];
        if (kopecks) {
            number /= 100.0;
        }
        if (number <= 0) {
            return nil;
        }
        return MHFormatRubles(@(number));
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSString *text = [(NSString *)value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (text.length == 0) {
            return nil;
        }
        if (kopecks && text.integerValue > 100000) {
            return MHFormatRubles(@(text.doubleValue / 100.0));
        }
        return MHFormatRublesFromString(text);
    }
    return nil;
}

static NSString *MHImageFromValue(id value) {
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSDictionary class]]) {
        return MHFirstString(value, @[ @"url", @"src", @"image", @"large", @"big" ]);
    }
    return nil;
}

static NSString *MHNormalizedImageURL(NSString *image, NSDictionary *dictionary, MHStore *store) {
    NSString *url = image ?: @"";
    if (url.length == 0) {
        id images = MHFirstValue(dictionary, @[ @"images", @"pictures", @"photos", @"gallery" ]);
        if ([images isKindOfClass:[NSArray class]] && [(NSArray *)images count] > 0) {
            id first = [(NSArray *)images firstObject];
            url = MHImageFromValue(first) ?: @"";
        }
    }
    if (url.length == 0 && [store.identifier isEqualToString:@"wb"]) {
        NSString *identifier = MHFirstString(dictionary, @[ @"id", @"nmId", @"root" ]);
        if (identifier.length > 0) {
            url = MHWBImageURLString(identifier.integerValue);
        }
    }
    if (url.length == 0) {
        return nil;
    }

    url = [url stringByReplacingOccurrencesOfString:@"{width}" withString:@"600"];
    url = [url stringByReplacingOccurrencesOfString:@"%7Bwidth%7D" withString:@"600"];
    NSString *base = store.homeURLString;
    if ([store.identifier isEqualToString:@"ozon"]) {
        base = @"https://www.ozon.ru";
    } else if ([store.identifier isEqualToString:@"wb"]) {
        base = @"https://www.wildberries.ru";
    } else if ([store.identifier isEqualToString:@"yandex"]) {
        base = @"https://m.market.yandex.ru";
    }
    url = MHAbsoluteURLString(base, url);
    if ([store.identifier isEqualToString:@"wb"]) {
        url = [url stringByReplacingOccurrencesOfString:@".webp" withString:@".jpg"];
    }
    return url;
}

static NSString *MHNormalizedProductURL(NSString *url, NSDictionary *dictionary, MHStore *store) {
    NSString *value = url ?: @"";
    if (value.length == 0) {
        id action = MHFirstValue(dictionary, @[ @"action", @"actions" ]);
        if ([action isKindOfClass:[NSDictionary class]]) {
            value = MHFirstString(action, @[ @"link", @"url" ]);
        }
    }
    if (value.length == 0) {
        NSString *identifier = MHFirstString(dictionary, @[ @"sku", @"id", @"nmId", @"productId", @"wareId", @"marketSku" ]);
        if (identifier.length > 0) {
            if ([store.identifier isEqualToString:@"wb"]) {
                value = MHWBProductURLString(identifier.integerValue);
            } else if ([store.identifier isEqualToString:@"ozon"]) {
                value = [NSString stringWithFormat:@"/product/%@/", identifier];
            } else {
                value = [NSString stringWithFormat:@"/product/%@", identifier];
            }
        }
    }
    if (value.length == 0) {
        return nil;
    }
    NSString *base = @"https://www.ozon.ru";
    if ([store.identifier isEqualToString:@"wb"]) {
        base = @"https://www.wildberries.ru";
    } else if ([store.identifier isEqualToString:@"yandex"]) {
        base = @"https://m.market.yandex.ru";
    }
    return MHAbsoluteURLString(base, value);
}

static NSDictionary<NSString *, NSString *> *MHCharacteristicsFromValue(id value) {
    NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary dictionary];
    if ([value isKindOfClass:[NSDictionary class]]) {
        [(NSDictionary *)value enumerateKeysAndObjectsUsingBlock:^(id key, id object, BOOL *stop) {
            NSString *name = MHStringValue(key);
            NSString *text = MHStringValue(object);
            if (name.length > 0 && text.length > 0 && result.count < 40) {
                result[ MHStripHTML(name) ] = MHStripHTML(text);
            }
        }];
    } else if ([value isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)value) {
            if (![item isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSString *name = MHFirstString(item, @[ @"name", @"title", @"label", @"key" ]);
            NSString *text = MHFirstString(item, @[ @"value", @"text", @"description" ]);
            if (name.length > 0 && text.length > 0 && result.count < 40) {
                result[ MHStripHTML(name) ] = MHStripHTML(text);
            }
            if (result.count >= 40) {
                break;
            }
        }
    }
    return result.count > 0 ? result : nil;
}

static MHProduct *MHNormalizedProduct(NSDictionary *dictionary, MHStore *store) {
    NSMutableDictionary<NSString *, id> *normalized = [NSMutableDictionary dictionary];

    NSString *identifier = MHFirstString(dictionary, @[ @"sku", @"id", @"nmId", @"productId", @"wareId", @"marketSku" ]);
    if (identifier.length > 0) {
        normalized[@"identifier"] = identifier;
    }

    NSString *title = MHFirstString(dictionary, @[ @"name", @"title", @"productName" ]);
    title = MHStripHTML(title);
    if (title.length > 240) {
        title = [title substringToIndex:240];
    }
    normalized[@"title"] = title.length > 0 ? title : @"Товар";

    normalized[@"brand"] = MHStripHTML(MHFirstString(dictionary, @[ @"brand", @"brandName", @"vendor", @"supplier", @"shopName" ]) ?: @"");

    id priceValue = MHFirstValue(dictionary, @[ @"priceText", @"price", @"salePrice", @"finalPrice",
                                                @"currentPrice", @"cardPrice", @"priceWithCard",
                                                @"salePriceU", @"priceU" ]);
    BOOL priceIsKopecks = NO;
    if (priceValue) {
        for (NSString *key in dictionary) {
            if ([dictionary[key] isEqual:priceValue] &&
                ([key isEqualToString:@"salePriceU"] || [key isEqualToString:@"priceU"] ||
                 [key isEqualToString:@"basicPriceU"] || [key isEqualToString:@"productPriceU"])) {
                priceIsKopecks = YES;
                break;
            }
        }
    }
    NSString *price = MHPriceText(priceValue, priceIsKopecks);
    if (price.length > 0) {
        normalized[@"priceText"] = price;
    }

    id oldPriceValue = MHFirstValue(dictionary, @[ @"oldPriceText", @"oldPrice", @"originalPrice",
                                                   @"basicPrice", @"priceU", @"basicPriceU" ]);
    NSString *oldPrice = MHPriceText(oldPriceValue, priceIsKopecks ||
                                     (oldPriceValue && [oldPriceValue isKindOfClass:[NSNumber class]] &&
                                      [oldPriceValue doubleValue] > 100000));
    if (oldPrice.length > 0 && ![oldPrice isEqualToString:price]) {
        normalized[@"oldPriceText"] = oldPrice;
    }

    NSString *image = MHNormalizedImageURL(MHImageFromValue(MHFirstValue(dictionary, @[ @"image", @"imageUrl", @"img", @"picture", @"tileImage", @"preview", @"thumbnail" ])), dictionary, store);
    if (image.length > 0) {
        normalized[@"image"] = image;
    }

    NSString *url = MHNormalizedProductURL(MHFirstString(dictionary, @[ @"url", @"link", @"productUrl", @"webUrl", @"href" ]), dictionary, store);
    if (url.length > 0) {
        normalized[@"url"] = url;
    }

    NSString *rating = MHRatingText(MHFirstValue(dictionary, @[ @"rating", @"reviewRating", @"ratingValue", @"score" ]));
    if (rating.length > 0) {
        normalized[@"rating"] = rating;
    }

    NSString *feedback = MHFeedbackText(MHFirstValue(dictionary, @[ @"feedbacks", @"feedbackCount", @"reviewsCount",
                                                                    @"reviewCount", @"numReviews", @"opinions" ]));
    if (feedback.length > 0) {
        normalized[@"feedbacks"] = feedback;
    }

    id badgeValue = MHFirstValue(dictionary, @[ @"badge", @"label", @"tag", @"promo", @"discount" ]);
    if ([badgeValue isKindOfClass:[NSNumber class]]) {
        NSInteger discount = [(NSNumber *)badgeValue integerValue];
        if (discount > 0 && discount < 100) {
            normalized[@"badge"] = [NSString stringWithFormat:@"−%ld%%", (long)discount];
        }
    } else {
        NSString *badge = MHStripHTML(MHStringValue(badgeValue));
        if (badge.length > 0 && badge.length < 40) {
            normalized[@"badge"] = badge;
        }
    }

    id descriptionValue = MHFirstValue(dictionary, @[ @"description", @"annotation", @"details", @"richAnnotation" ]);
    NSString *description = MHStripHTML(MHStringValue(descriptionValue));
    if (description.length > 20) {
        normalized[@"description"] = description.length > 1600 ? [description substringToIndex:1600] : description;
    }

    NSDictionary<NSString *, NSString *> *characteristics = MHCharacteristicsFromValue(MHFirstValue(dictionary, @[ @"characteristics", @"specs", @"options", @"features" ]));
    if (characteristics) {
        normalized[@"characteristics"] = characteristics;
    }

    NSMutableArray<NSString *> *images = [NSMutableArray array];
    id imagesValue = MHFirstValue(dictionary, @[ @"images", @"pictures", @"photos", @"gallery" ]);
    if ([imagesValue isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)imagesValue) {
            NSString *imageURL = MHImageFromValue(item);
            if (imageURL.length > 0) {
                imageURL = MHNormalizedImageURL(imageURL, dictionary, store);
                if (imageURL.length > 0 && ![images containsObject:imageURL]) {
                    [images addObject:imageURL];
                }
            }
            if (images.count >= 12) {
                break;
            }
        }
    }
    if (image.length > 0 && ![images containsObject:image]) {
        [images insertObject:image atIndex:0];
    }
    if (images.count > 0) {
        normalized[@"images"] = images;
    }

    id reviews = MHFirstValue(dictionary, @[ @"reviews", @"reviewList", @"opinions" ]);
    if ([reviews isKindOfClass:[NSArray class]] && [(NSArray *)reviews count] > 0) {
        normalized[@"reviews"] = reviews;
    }

    return [MHProduct productWithDictionary:normalized storeIdentifier:store.identifier];
}

static BOOL MHProductPriceHasDigits(NSString *priceText) {
    for (NSUInteger index = 0; index < priceText.length; index++) {
        unichar character = [priceText characterAtIndex:index];
        if (character >= '0' && character <= '9') {
            return YES;
        }
    }
    return NO;
}

/// Отсекает служебные узлы страниц (shell.navBar, rtb.advBanner и т. п.),
/// которые иногда выглядят как «товар» без цены.
static BOOL MHIsPlausibleProduct(MHProduct *product) {
    if (!product) {
        return NO;
    }
    NSString *title = product.title ?: @"";
    if (title.length < 5) {
        return NO;
    }
    if (product.priceText.length == 0 || [product.priceText isEqualToString:@"Цена на сайте"]) {
        return NO;
    }
    if (!MHProductPriceHasDigits(product.priceText)) {
        return NO;
    }
    NSString *lowercase = title.lowercaseString;
    for (NSString *junk in @[ @"navbar", @"advbanner", @"shell.", @"rtb.", @"css-", @"widgetstate" ]) {
        if ([lowercase containsString:junk]) {
            return NO;
        }
    }
    if ([title containsString:@"."] && ![title containsString:@" "]) {
        return NO;
    }
    unichar first = [title characterAtIndex:0];
    if (first >= 'a' && first <= 'z' && [title rangeOfString:@" "].location == NSNotFound) {
        return NO;
    }
    return YES;
}

static NSArray<MHProduct *> *MHProductsFromRawDictionaries(NSArray<NSDictionary *> *dictionaries, MHStore *store) {
    NSMutableArray<MHProduct *> *products = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (NSDictionary *dictionary in dictionaries) {
        MHProduct *product = MHNormalizedProduct(dictionary, store);
        if (!MHIsPlausibleProduct(product)) {
            continue;
        }
        NSString *key = product.uniqueKey;
        if ([seen containsObject:key]) {
            continue;
        }
        [seen addObject:key];
        [products addObject:product];
        if (products.count >= 80) {
            break;
        }
    }
    return products;
}

NSArray<MHProduct *> *MHProductsFromGenericJSON(id json, MHStore *store) {
    NSArray<NSDictionary *> *dictionaries = MHCollectProductDictionaries(json, 100);
    return MHProductsFromRawDictionaries(dictionaries, store);
}

MHProduct *MHProductFromDictionary(NSDictionary *dictionary, MHStore *store) {
    if (![dictionary isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    return MHNormalizedProduct(dictionary, store);
}

NSArray<MHProduct *> *MHProductsFromOzonJSON(id json, MHStore *store) {
    NSMutableArray<id> *sources = [NSMutableArray array];
    if ([json isKindOfClass:[NSDictionary class]]) {
        id widgetStates = ((NSDictionary *)json)[@"widgetStates"];
        if ([widgetStates isKindOfClass:[NSDictionary class]]) {
            for (id value in [(NSDictionary *)widgetStates allValues]) {
                if ([value isKindOfClass:[NSString class]]) {
                    id parsed = MHJSONObjectFromText((NSString *)value);
                    if (parsed) {
                        [sources addObject:parsed];
                    }
                } else if (value) {
                    [sources addObject:value];
                }
            }
        }
    }
    [sources insertObject:json atIndex:0];

    NSMutableArray<NSDictionary *> *dictionaries = [NSMutableArray array];
    for (id source in sources) {
        [dictionaries addObjectsFromArray:MHCollectProductDictionaries(source, 100)];
    }
    return MHProductsFromRawDictionaries(dictionaries, store);
}

NSArray<MHProduct *> *MHProductsFromWBJSON(id json, MHStore *store) {
    id collection = json;
    if ([json isKindOfClass:[NSDictionary class]]) {
        id data = ((NSDictionary *)json)[@"data"];
        if ([data isKindOfClass:[NSDictionary class]]) {
            id products = ((NSDictionary *)data)[@"products"];
            if (products) {
                collection = products;
            } else {
                collection = data;
            }
        } else if (((NSDictionary *)json)[@"products"]) {
            collection = ((NSDictionary *)json)[@"products"];
        }
    }
    if (![collection isKindOfClass:[NSArray class]]) {
        return @[];
    }

    NSMutableArray<MHProduct *> *products = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (id item in (NSArray *)collection) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *raw = (NSDictionary *)item;
        NSMutableDictionary<NSString *, id> *dictionary = [raw mutableCopy];

        NSNumber *sale = nil;
        NSNumber *basic = nil;
        id sizes = raw[@"sizes"];
        if ([sizes isKindOfClass:[NSArray class]] && [(NSArray *)sizes count] > 0) {
            id firstSize = [(NSArray *)sizes firstObject];
            if ([firstSize isKindOfClass:[NSDictionary class]]) {
                id price = ((NSDictionary *)firstSize)[@"price"];
                if ([price isKindOfClass:[NSDictionary class]]) {
                    sale = ((NSDictionary *)price)[@"product"] ?: ((NSDictionary *)price)[@"sale"];
                    basic = ((NSDictionary *)price)[@"basic"];
                }
            }
        }
        if (!sale) {
            sale = raw[@"salePriceU"] ?: raw[@"priceU"];
        }
        if (!basic) {
            basic = raw[@"priceU"];
        }
        if (sale) {
            dictionary[@"priceText"] = MHFormatRubles(@([sale doubleValue] / 100.0));
        }
        if (basic) {
            dictionary[@"oldPriceText"] = MHFormatRubles(@([basic doubleValue] / 100.0));
        }

        NSString *identifier = MHFirstString(raw, @[ @"id", @"nmId", @"root" ]);
        if (identifier.length == 0) {
            continue;
        }
        dictionary[@"image"] = MHWBImageURLString(identifier.integerValue);
        dictionary[@"url"] = MHWBProductURLString(identifier.integerValue);

        id salePercent = raw[@"sale"];
        if ([salePercent isKindOfClass:[NSNumber class]] && [salePercent integerValue] > 0) {
            dictionary[@"badge"] = [NSString stringWithFormat:@"−%ld%%", (long)[salePercent integerValue]];
        }

        MHProduct *product = MHNormalizedProduct(dictionary, store);
        if (!MHIsPlausibleProduct(product)) {
            continue;
        }
        if ([seen containsObject:product.uniqueKey]) {
            continue;
        }
        [seen addObject:product.uniqueKey];
        [products addObject:product];
        if (products.count >= 80) {
            break;
        }
    }
    return products;
}

NSArray<MHProduct *> *MHProductsFromDOMJSON(NSString *jsonString, MHStore *store) {
    id object = MHJSONObjectFromText(jsonString);
    if (!object) {
        return @[];
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        id products = ((NSDictionary *)object)[@"products"];
        if (products) {
            object = products;
        }
    }
    if (![object isKindOfClass:[NSArray class]]) {
        return @[];
    }

    NSMutableArray<MHProduct *> *products = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (id item in (NSArray *)object) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        MHProduct *product = MHNormalizedProduct(item, store);
        if (!MHIsPlausibleProduct(product)) {
            continue;
        }
        if ([seen containsObject:product.uniqueKey]) {
            continue;
        }
        [seen addObject:product.uniqueKey];
        [products addObject:product];
        if (products.count >= 80) {
            break;
        }
    }
    return products;
}

MHProduct *MHProductFromJSONLD(NSDictionary *jsonld, MHStore *store) {
    if (![jsonld isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    id type = jsonld[@"@type"];
    BOOL isProduct = NO;
    if ([type isKindOfClass:[NSString class]] && [type isEqualToString:@"Product"]) {
        isProduct = YES;
    } else if ([type isKindOfClass:[NSArray class]] && [(NSArray *)type containsObject:@"Product"]) {
        isProduct = YES;
    }
    if (!isProduct) {
        return nil;
    }

    NSMutableDictionary<NSString *, id> *dictionary = [NSMutableDictionary dictionary];
    NSString *name = MHStringValue(jsonld[@"name"]);
    if (name.length > 0) {
        dictionary[@"title"] = name;
    }
    dictionary[@"identifier"] = MHStringValue(jsonld[@"sku"] ?: jsonld[@"productID"]);
    dictionary[@"url"] = MHStringValue(jsonld[@"url"]);

    id brand = jsonld[@"brand"];
    if ([brand isKindOfClass:[NSDictionary class]]) {
        dictionary[@"brand"] = MHStringValue(((NSDictionary *)brand)[@"name"]);
    } else {
        dictionary[@"brand"] = MHStringValue(brand);
    }

    id image = jsonld[@"image"];
    if ([image isKindOfClass:[NSArray class]]) {
        dictionary[@"images"] = image;
        dictionary[@"image"] = [(NSArray *)image firstObject];
    } else {
        dictionary[@"image"] = image;
    }

    id offers = jsonld[@"offers"];
    if ([offers isKindOfClass:[NSArray class]]) {
        offers = [(NSArray *)offers firstObject];
    }
    if ([offers isKindOfClass:[NSDictionary class]]) {
        id price = ((NSDictionary *)offers)[@"price"] ?: ((NSDictionary *)offers)[@"lowPrice"];
        NSString *currency = MHStringValue(((NSDictionary *)offers)[@"priceCurrency"]);
        NSString *priceText = MHPriceText(price, NO);
        if (priceText.length > 0) {
            dictionary[@"priceText"] = priceText;
        } else if (currency.length > 0) {
            dictionary[@"priceText"] = [NSString stringWithFormat:@"%@ %@", MHStringValue(price) ?: @"", currency];
        }
    }

    id rating = jsonld[@"aggregateRating"];
    if ([rating isKindOfClass:[NSDictionary class]]) {
        dictionary[@"rating"] = MHRatingText(((NSDictionary *)rating)[@"ratingValue"]);
        dictionary[@"feedbacks"] = MHFeedbackText(((NSDictionary *)rating)[@"reviewCount"] ?: ((NSDictionary *)rating)[@"ratingCount"]);
    }
    dictionary[@"description"] = jsonld[@"description"];

    id reviewValue = jsonld[@"review"];
    if (reviewValue) {
        dictionary[@"reviews"] = [reviewValue isKindOfClass:[NSArray class]] ? reviewValue : @[ reviewValue ];
    }

    MHProduct *product = MHNormalizedProduct(dictionary, store);
    if (product.title.length == 0) {
        return nil;
    }
    return product;
}

NSArray<MHProduct *> *MHProductsFromJSONLDArray(NSArray *jsonldArray, MHStore *store) {
    NSMutableArray<MHProduct *> *products = [NSMutableArray array];
    for (id item in jsonldArray) {
        if ([item isKindOfClass:[NSDictionary class]]) {
            MHProduct *product = MHProductFromJSONLD(item, store);
            if (product) {
                [products addObject:product];
            }
        }
    }
    return products;
}

#pragma mark - Детали товара Ozon

static void MHCollectStringsRecursive(id object, NSString *needle, NSMutableArray<NSString *> *result,
                                      NSUInteger depth, NSUInteger limit) {
    if (result.count >= limit || depth > 12) {
        return;
    }
    if ([object isKindOfClass:[NSString class]]) {
        NSString *string = (NSString *)object;
        if ([string containsString:needle] && string.length < 600) {
            [result addObject:string];
        }
        return;
    }
    if ([object isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)object) {
            MHCollectStringsRecursive(item, needle, result, depth + 1, limit);
            if (result.count >= limit) {
                return;
            }
        }
        return;
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        for (id value in [(NSDictionary *)object allValues]) {
            MHCollectStringsRecursive(value, needle, result, depth + 1, limit);
            if (result.count >= limit) {
                return;
            }
        }
    }
}

static void MHCollectCharacteristicsRecursive(id object, NSMutableDictionary<NSString *, NSString *> *result,
                                              NSUInteger depth, NSUInteger limit) {
    if (result.count >= limit || depth > 14) {
        return;
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        NSString *name = MHFirstString(object, @[ @"name", @"title", @"label" ]);
        NSString *value = MHFirstString(object, @[ @"value", @"text" ]);
        if (name.length > 0 && value.length > 0 && name.length < 80 && value.length < 300 &&
            !MHLooksLikeProduct(object)) {
            result[ MHStripHTML(name) ] = MHStripHTML(value);
        }
        for (id nested in [(NSDictionary *)object allValues]) {
            MHCollectCharacteristicsRecursive(nested, result, depth + 1, limit);
            if (result.count >= limit) {
                return;
            }
        }
    } else if ([object isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)object) {
            MHCollectCharacteristicsRecursive(item, result, depth + 1, limit);
            if (result.count >= limit) {
                return;
            }
        }
    }
}

MHProduct *MHProductFromOzonProductJSON(id json, MHProduct *base, MHStore *store) {
    NSArray<NSDictionary *> *dictionaries = MHCollectProductDictionaries(json, 30);
    NSDictionary *best = nil;
    if (base.identifier.length > 0) {
        for (NSDictionary *dictionary in dictionaries) {
            NSString *identifier = MHFirstString(dictionary, @[ @"sku", @"id", @"productId" ]);
            if ([identifier isEqualToString:base.identifier]) {
                best = dictionary;
                break;
            }
        }
    }
    if (!best) {
        best = dictionaries.firstObject;
    }

    MHProduct *product = best ? MHNormalizedProduct(best, store) : nil;
    if (!product) {
        product = base;
    }
    if (!product) {
        return nil;
    }

    if (base) {
        product.identifier = base.identifier.length > 0 ? base.identifier : product.identifier;
        product.storeIdentifier = base.storeIdentifier;
        product.productURLString = base.productURLString ?: product.productURLString;
        if (product.title.length == 0 && base.title.length > 0) {
            product.title = base.title;
        }
        if (product.priceText.length == 0 && base.priceText.length > 0) {
            product.priceText = base.priceText;
        }
        if (product.imageURLString.length == 0) {
            product.imageURLString = base.imageURLString;
        }
    }

    NSMutableArray<NSString *> *images = [NSMutableArray array];
    if (product.imageURLString.length > 0) {
        [images addObject:product.imageURLString];
    }
    if (product.imageURLStrings.count > 0) {
        for (NSString *url in product.imageURLStrings) {
            if (![images containsObject:url]) {
                [images addObject:url];
            }
        }
    }

    NSMutableArray<NSString *> *found = [NSMutableArray array];
    MHCollectStringsRecursive(json, @"ozone.ru", found, 0, 60);
    for (NSString *string in found) {
        NSString *url = string;
        if (![url.lowercaseString hasPrefix:@"http"] && ![url hasPrefix:@"//"]) {
            continue;
        }
        url = MHAbsoluteURLString(@"https://www.ozon.ru", url);
        if (url.length > 0 && ![images containsObject:url] && images.count < 12) {
            [images addObject:url];
        }
    }
    if (images.count > 0) {
        product.imageURLString = images.firstObject;
        product.imageURLStrings = images;
    }

    NSMutableDictionary<NSString *, NSString *> *characteristics = [NSMutableDictionary dictionary];
    if (product.characteristics) {
        [characteristics addEntriesFromDictionary:product.characteristics];
    }
    MHCollectCharacteristicsRecursive(json, characteristics, 0, 24);
    if (characteristics.count > 0) {
        product.characteristics = characteristics;
    }

    if (product.detailsText.length < 20) {
        NSMutableArray<NSString *> *descriptions = [NSMutableArray array];
        MHCollectStringsRecursive(json, @"описан", descriptions, 0, 6);
        for (NSString *text in descriptions) {
            NSString *cleaned = MHStripHTML(text);
            if (cleaned.length > 60) {
                product.detailsText = cleaned.length > 1600 ? [cleaned substringToIndex:1600] : cleaned;
                break;
            }
        }
    }

    return product;
}

#pragma mark - Заказы и профиль

NSArray<MHOrder *> *MHOrdersFromDOMJSON(NSString *jsonString, MHStore *store) {
    id object = MHJSONObjectFromText(jsonString);
    if (!object) {
        return @[];
    }
    if ([object isKindOfClass:[NSDictionary class]]) {
        id orders = ((NSDictionary *)object)[@"orders"];
        if (orders) {
            object = orders;
        }
    }
    if (![object isKindOfClass:[NSArray class]]) {
        return @[];
    }

    NSMutableArray<MHOrder *> *orders = [NSMutableArray array];
    for (id item in (NSArray *)object) {
        if (![item isKindOfClass:[NSDictionary class]]) {
            continue;
        }
        NSDictionary *raw = (NSDictionary *)item;
        MHOrder *order = [[MHOrder alloc] init];
        order.identifier = MHFirstString(raw, @[ @"id", @"number", @"orderNumber", @"orderId" ]) ?: @"";
        NSString *title = MHStripHTML(MHFirstString(raw, @[ @"title", @"name", @"orderTitle" ]));
        if (title.length == 0) {
            title = order.identifier.length > 0 ? [NSString stringWithFormat:@"Заказ №%@", order.identifier] : @"Заказ";
        }
        order.title = title;
        order.statusText = MHStripHTML(MHFirstString(raw, @[ @"status", @"statusText", @"state" ]) ?: @"");
        order.dateText = MHStripHTML(MHFirstString(raw, @[ @"date", @"dateText", @"created", @"createdAt" ]));
        order.totalText = MHPriceText(MHFirstValue(raw, @[ @"total", @"totalText", @"sum", @"price", @"amount" ]), NO);
        order.imageURLString = MHNormalizedImageURL(MHImageFromValue(MHFirstValue(raw, @[ @"image", @"imageUrl", @"img" ])), raw, store);
        order.detailsURLString = MHNormalizedProductURL(MHFirstString(raw, @[ @"url", @"link", @"detailsURLString" ]), raw, store);

        id items = MHFirstValue(raw, @[ @"items", @"products", @"goods" ]);
        if ([items isKindOfClass:[NSArray class]]) {
            NSMutableArray<MHProduct *> *products = [NSMutableArray array];
            for (id productItem in (NSArray *)items) {
                if ([productItem isKindOfClass:[NSDictionary class]]) {
                    [products addObject:MHNormalizedProduct(productItem, store)];
                }
            }
            order.items = products;
        }

        if (order.identifier.length > 0 || order.title.length > 0) {
            [orders addObject:order];
        }
        if (orders.count >= 60) {
            break;
        }
    }
    return orders;
}

MHProfile *MHProfileFromDOMJSON(NSString *jsonString, MHStore *store) {
    MHProfile *profile = [[MHProfile alloc] init];
    id object = MHJSONObjectFromText(jsonString);
    if ([object isKindOfClass:[NSArray class]]) {
        object = [(NSArray *)object firstObject];
    }
    if (![object isKindOfClass:[NSDictionary class]]) {
        return profile;
    }
    NSDictionary *raw = (NSDictionary *)object;

    profile.name = MHStripHTML(MHFirstString(raw, @[ @"name", @"userName", @"displayName", @"firstName" ]));
    profile.phone = MHStripHTML(MHFirstString(raw, @[ @"phone", @"phoneNumber", @"tel" ]));
    profile.email = MHStripHTML(MHFirstString(raw, @[ @"email", @"mail" ]));
    profile.bonusText = MHStripHTML(MHFirstString(raw, @[ @"bonus", @"bonusText", @"points", @"cashback", @"balance" ]));
    profile.avatarURLString = MHNormalizedImageURL(MHImageFromValue(MHFirstValue(raw, @[ @"avatar", @"avatarUrl", @"image" ])), raw, store);

    id loggedIn = MHFirstValue(raw, @[ @"loggedIn", @"authorized", @"isLoggedIn" ]);
    if ([loggedIn isKindOfClass:[NSNumber class]]) {
        profile.loggedIn = [loggedIn boolValue];
    } else if ([loggedIn isKindOfClass:[NSString class]]) {
        profile.loggedIn = [loggedIn boolValue] || [loggedIn isEqualToString:@"1"];
    } else {
        profile.loggedIn = profile.name.length > 0 || profile.phone.length > 0;
    }
    if (profile.loggedIn && profile.name.length == 0) {
        profile.name = @"Профиль";
    }
    return profile;
}

#pragma mark - Категории

static UIColor *MHCategoryColor(uint32_t rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

static MHCategory *MHMakeCategory(NSString *title, NSString *query, NSString *emoji, uint32_t rgb) {
    return [MHCategory categoryWithTitle:title query:query emoji:emoji color:MHCategoryColor(rgb)];
}

NSArray<MHCategory *> *MHCategoriesForStore(MHStore *store) {
    NSMutableArray<MHCategory *> *categories = [NSMutableArray array];
    [categories addObject:MHMakeCategory(@"Электроника", @"электроника", @"📱", 0x2F6BFF)];
    [categories addObject:MHMakeCategory(@"Одежда", @"одежда", @"👕", 0x8B5CF6)];
    [categories addObject:MHMakeCategory(@"Обувь", @"обувь", @"👟", 0xEC4899)];
    [categories addObject:MHMakeCategory(@"Дом и сад", @"товары для дома", @"🏠", 0xF97316)];
    [categories addObject:MHMakeCategory(@"Красота", @"косметика", @"💄", 0xEF4444)];
    [categories addObject:MHMakeCategory(@"Детям", @"детские товары", @"🧸", 0xEAB308)];
    [categories addObject:MHMakeCategory(@"Спорт", @"спортивные товары", @"🏋️", 0x10B981)];
    [categories addObject:MHMakeCategory(@"Продукты", @"продукты", @"🛒", 0x14B8A6)];
    [categories addObject:MHMakeCategory(@"Книги", @"книги", @"📚", 0x6366F1)];
    [categories addObject:MHMakeCategory(@"Зоотовары", @"зоотовары", @"🐾", 0x06B6D4)];

    if ([store.identifier isEqualToString:@"yandex"]) {
        [categories insertObject:MHMakeCategory(@"Авто", @"автотовары", @"🚗", 0x64748B) atIndex:6];
    }
    return categories;
}

#pragma mark - Wildberries URL

NSString *MHWBProductURLString(NSInteger identifier) {
    if (identifier <= 0) {
        return @"";
    }
    return [NSString stringWithFormat:@"https://www.wildberries.ru/catalog/%ld/detail.aspx", (long)identifier];
}

NSString * _Nullable MHChallengeMessageForPage(NSString * _Nullable htmlOrText) {
    if (![htmlOrText isKindOfClass:[NSString class]] || htmlOrText.length == 0) {
        return nil;
    }
    NSString *lowercase = htmlOrText.lowercaseString;
    if (lowercase.length > 60000) {
        lowercase = [lowercase substringToIndex:60000];
    }

    if ([lowercase containsString:@"smartcaptcha"] ||
        [lowercase containsString:@"showcaptcha"] ||
        [lowercase containsString:@"captcha"] ||
        [lowercase containsString:@"я не робот"] ||
        [lowercase containsString:@"подтвердите, что запросы"] ||
        [lowercase containsString:@"похожи на автоматические"]) {
        return @"Магазин просит подтвердить, что вы не робот. Откройте сайт и решите капчу — дальше данные подтянутся.";
    }
    if ([lowercase containsString:@"подозрительная активность"]) {
        return @"Магазин временно блокирует автоматические запросы. Подождите минуту и обновите — или откройте сайт.";
    }
    if ([lowercase containsString:@"похоже, нет соединения"] ||
        [lowercase containsString:@"выключите vpn"] ||
        [lowercase containsString:@"не удалось установить соединение"]) {
        return @"Магазин недоступен с этого соединения (часто из-за VPN). Откройте сайт или смените сеть.";
    }
    return nil;
}

NSString *MHWBImageURLString(NSInteger identifier) {
    if (identifier <= 0) {
        return @"";
    }
    static const NSInteger starts[] = {
        0, 144, 288, 432, 720, 1008, 1062, 1116, 1170, 1314,
        1602, 1656, 1920, 2046, 2190, 2406, 2622, 2838, 3054, 3270,
        3486, 3702, 3918, 4134, 4350, 4566, 4878, 5190, 5502, 5814
    };
    NSInteger volume = identifier / 100000;
    NSInteger part = identifier / 10000;
    NSInteger basket = 1;
    for (NSInteger index = 0; index < 30; index++) {
        if (volume >= starts[index]) {
            basket = index + 1;
        } else {
            break;
        }
    }
    if (basket > 30) {
        basket = 30;
    }
    NSString *host = [NSString stringWithFormat:@"basket-%02ld.wbbasket.ru", (long)basket];
    return [NSString stringWithFormat:@"https://%@/vol%ld/part%ld/%ld/images/c516x688/1.jpg",
            host, (long)volume, (long)part, (long)identifier];
}
