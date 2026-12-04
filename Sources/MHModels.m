#import "MHModels.h"

static NSString *MHStringValue(id value) {
    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    return nil;
}

static id MHValueForKeys(NSDictionary *dictionary, NSArray<NSString *> *keys) {
    if (![dictionary isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    for (NSString *key in keys) {
        id value = dictionary[key];
        if (value && value != [NSNull null]) {
            return value;
        }
    }
    // Регистр ключей у магазинов разный: sku / SKU / Sku.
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

static NSString *MHStringForKeys(NSDictionary *dictionary, NSArray<NSString *> *keys) {
    return MHStringValue(MHValueForKeys(dictionary, keys));
}

NSString *MHFormatRubles(NSNumber *value) {
    static NSNumberFormatter *formatter;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSNumberFormatter alloc] init];
        formatter.locale = [NSLocale localeWithLocaleIdentifier:@"ru_RU"];
        formatter.numberStyle = NSNumberFormatterDecimalStyle;
        formatter.maximumFractionDigits = 0;
        formatter.minimumFractionDigits = 0;
        formatter.usesGroupingSeparator = YES;
    });
    NSString *number = [formatter stringFromNumber:value] ?: [value stringValue];
    return [number stringByAppendingString:@" ₽"];
}

NSString *MHFormatRublesFromString(NSString *value) {
    NSString *trimmed = [value stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        return @"";
    }

    BOOL hasPrefix = [trimmed.lowercaseString hasPrefix:@"от "] || [trimmed.lowercaseString hasPrefix:@"от\u00a0"];
    NSString *numberPart = trimmed;
    if (hasPrefix) {
        numberPart = [trimmed substringFromIndex:3];
    }

    NSMutableString *cleaned = [numberPart mutableCopy];
    for (NSString *token in @[ @"\u00a0", @" ", @"₽", @"руб.", @"руб", @"р.", @"RUB", @"rub" ]) {
        [cleaned replaceOccurrencesOfString:token
                                 withString:@""
                                    options:NSCaseInsensitiveSearch
                                      range:NSMakeRange(0, cleaned.length)];
    }
    [cleaned replaceOccurrencesOfString:@"," withString:@"." options:0 range:NSMakeRange(0, cleaned.length)];

    static NSNumberFormatter *parser;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        parser = [[NSNumberFormatter alloc] init];
        parser.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        parser.numberStyle = NSNumberFormatterDecimalStyle;
    });

    NSNumber *number = [parser numberFromString:cleaned];
    if (!number) {
        return trimmed;
    }
    NSString *formatted = MHFormatRubles(number);
    return hasPrefix ? [@"от " stringByAppendingString:formatted] : formatted;
}

@implementation MHProduct

+ (instancetype)productWithDictionary:(NSDictionary<NSString *, id> *)dictionary
                      storeIdentifier:(NSString *)storeIdentifier {
    MHProduct *product = [[MHProduct alloc] init];
    product.storeIdentifier = storeIdentifier ?: @"";

    product.identifier = MHStringForKeys(dictionary, @[ @"identifier", @"id", @"sku", @"nmId", @"productId", @"wareId" ]) ?: @"";
    product.title = MHStringForKeys(dictionary, @[ @"title", @"name", @"productName" ]) ?: @"Товар";
    product.brand = MHStringForKeys(dictionary, @[ @"brand", @"brandName", @"vendor" ]) ?: @"";
    product.priceText = MHStringForKeys(dictionary, @[ @"priceText", @"price", @"salePrice", @"finalPrice", @"currentPrice" ]) ?: @"";
    product.oldPriceText = MHStringForKeys(dictionary, @[ @"oldPriceText", @"oldPrice", @"originalPrice", @"priceU" ]);
    product.imageURLString = MHStringForKeys(dictionary, @[ @"imageURLString", @"image", @"imageUrl", @"img", @"picture", @"thumbnail" ]);
    product.productURLString = MHStringForKeys(dictionary, @[ @"productURLString", @"url", @"link", @"productURL" ]);
    product.ratingText = MHStringForKeys(dictionary, @[ @"ratingText", @"rating", @"reviewRating" ]);
    product.feedbackText = MHStringForKeys(dictionary, @[ @"feedbackText", @"feedbacks", @"feedbackCount", @"reviewsCount", @"reviewCount" ]);
    product.badgeText = MHStringForKeys(dictionary, @[ @"badgeText", @"badge", @"label", @"tag" ]);
    product.categoryName = MHStringForKeys(dictionary, @[ @"categoryName", @"category" ]);
    product.detailsText = MHStringForKeys(dictionary, @[ @"detailsText", @"description", @"details" ]);

    if (product.priceText.length == 0) {
        product.priceText = @"Цена на сайте";
    }
    if (product.identifier.length == 0) {
        // Иногда ссылка есть, а id — нет. Достаём цифры из URL.
        NSString *source = product.productURLString ?: product.imageURLString ?: @"";
        NSMutableString *digits = [NSMutableString string];
        for (NSUInteger index = 0; index < source.length; index++) {
            unichar character = [source characterAtIndex:index];
            if (character >= '0' && character <= '9') {
                [digits appendFormat:@"%C", character];
            } else if (digits.length > 0) {
                break;
            }
        }
        product.identifier = digits.length > 0 ? digits : product.title;
    }

    id images = MHValueForKeys(dictionary, @[ @"imageURLStrings", @"images", @"pictures" ]);
    NSMutableArray<NSString *> *imageList = [NSMutableArray array];
    if ([images isKindOfClass:[NSArray class]]) {
        for (id item in (NSArray *)images) {
            NSString *string = nil;
            if ([item isKindOfClass:[NSString class]]) {
                string = item;
            } else if ([item isKindOfClass:[NSDictionary class]]) {
                string = MHStringForKeys(item, @[ @"url", @"image", @"src", @"large" ]);
            }
            if (string.length > 0 && ![imageList containsObject:string]) {
                [imageList addObject:string];
            }
        }
    }
    if (product.imageURLString.length > 0 && ![imageList containsObject:product.imageURLString]) {
        [imageList insertObject:product.imageURLString atIndex:0];
    }
    product.imageURLStrings = imageList;

    id characteristics = MHValueForKeys(dictionary, @[ @"characteristics", @"specs", @"options" ]);
    if ([characteristics isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary<NSString *, NSString *> *normalized = [NSMutableDictionary dictionary];
        [(NSDictionary *)characteristics enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
            NSString *name = MHStringValue(key);
            NSString *text = MHStringValue(value);
            if (name.length > 0 && text.length > 0) {
                normalized[name] = text;
            }
        }];
        product.characteristics = normalized;
    }

    id reviews = MHValueForKeys(dictionary, @[ @"reviews", @"reviewList" ]);
    if ([reviews isKindOfClass:[NSArray class]]) {
        NSMutableArray<NSDictionary<NSString *, NSString *> *> *normalized = [NSMutableArray array];
        for (id item in (NSArray *)reviews) {
            if (![item isKindOfClass:[NSDictionary class]]) {
                continue;
            }
            NSDictionary *raw = (NSDictionary *)item;
            NSString *text = MHStringForKeys(raw, @[ @"text", @"reviewBody", @"body", @"comment" ]);
            if (text.length == 0) {
                continue;
            }
            NSMutableDictionary<NSString *, NSString *> *review = [NSMutableDictionary dictionary];
            review[@"text"] = text;

            id authorValue = MHValueForKeys(raw, @[ @"author", @"userName", @"name" ]);
            NSString *author = MHStringValue(authorValue);
            if (author.length == 0 && [authorValue isKindOfClass:[NSDictionary class]]) {
                author = MHStringForKeys(authorValue, @[ @"name", @"displayName", @"userName" ]);
            }
            if (author.length > 0) review[@"author"] = author;

            id ratingValue = MHValueForKeys(raw, @[ @"rating", @"ratingValue", @"score", @"reviewRating" ]);
            NSString *rating = MHStringValue(ratingValue);
            if (rating.length == 0 && [ratingValue isKindOfClass:[NSDictionary class]]) {
                rating = MHStringForKeys(ratingValue, @[ @"ratingValue", @"value", @"score" ]);
            }
            if (rating.length > 0) review[@"rating"] = rating;

            NSString *date = MHStringForKeys(raw, @[ @"date", @"datePublished", @"createdAt" ]);
            if (date.length > 0) review[@"date"] = date;

            [normalized addObject:review];
            if (normalized.count >= 10) {
                break;
            }
        }
        if (normalized.count > 0) {
            product.reviews = normalized;
        }
    }

    return product;
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation {
    NSMutableDictionary<NSString *, id> *dictionary = [NSMutableDictionary dictionary];
    dictionary[@"identifier"] = self.identifier ?: @"";
    dictionary[@"storeIdentifier"] = self.storeIdentifier ?: @"";
    dictionary[@"title"] = self.title ?: @"";
    dictionary[@"brand"] = self.brand ?: @"";
    dictionary[@"priceText"] = self.priceText ?: @"";
    if (self.oldPriceText) dictionary[@"oldPriceText"] = self.oldPriceText;
    if (self.imageURLString) dictionary[@"imageURLString"] = self.imageURLString;
    if (self.productURLString) dictionary[@"productURLString"] = self.productURLString;
    if (self.ratingText) dictionary[@"ratingText"] = self.ratingText;
    if (self.feedbackText) dictionary[@"feedbackText"] = self.feedbackText;
    if (self.badgeText) dictionary[@"badgeText"] = self.badgeText;
    if (self.categoryName) dictionary[@"categoryName"] = self.categoryName;
    if (self.detailsText) dictionary[@"detailsText"] = self.detailsText;
    if (self.imageURLStrings) dictionary[@"imageURLStrings"] = self.imageURLStrings;
    if (self.characteristics) dictionary[@"characteristics"] = self.characteristics;
    if (self.reviews) dictionary[@"reviews"] = self.reviews;
    return dictionary;
}

- (NSString *)uniqueKey {
    return [NSString stringWithFormat:@"%@:%@", self.storeIdentifier ?: @"", self.identifier ?: self.title ?: @""];
}

@end

@implementation MHCategory

+ (instancetype)categoryWithTitle:(NSString *)title
                            query:(NSString *)query
                            emoji:(nullable NSString *)emoji
                            color:(UIColor *)color {
    MHCategory *category = [[MHCategory alloc] init];
    category.title = title;
    category.query = query.length > 0 ? query : title;
    category.identifier = category.query;
    category.emoji = emoji;
    category.color = color ?: [UIColor colorWithRed:0.0 green:0.478 blue:1.0 alpha:1.0];
    return category;
}

@end

@implementation MHOrder

- (instancetype)init {
    self = [super init];
    if (self) {
        _items = @[];
    }
    return self;
}

@end

@implementation MHProfile

- (instancetype)init {
    self = [super init];
    if (self) {
        _loggedIn = NO;
    }
    return self;
}

@end
