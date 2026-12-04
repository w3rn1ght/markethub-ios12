#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Товар в том виде, в котором его понимает нативный интерфейс.
/// Адаптеры магазинов приводят ответы сайтов к этому общему виду.
@interface MHProduct : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *storeIdentifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *brand;
@property (nonatomic, copy) NSString *priceText;
@property (nonatomic, copy, nullable) NSString *oldPriceText;
@property (nonatomic, copy, nullable) NSString *imageURLString;
@property (nonatomic, copy, nullable) NSString *productURLString;
@property (nonatomic, copy, nullable) NSString *ratingText;
@property (nonatomic, copy, nullable) NSString *feedbackText;
@property (nonatomic, copy, nullable) NSString *badgeText;
@property (nonatomic, copy, nullable) NSString *categoryName;
@property (nonatomic, copy, nullable) NSString *detailsText;
@property (nonatomic, copy, nullable) NSArray<NSString *> *imageURLStrings;
@property (nonatomic, copy, nullable) NSDictionary<NSString *, NSString *> *characteristics;
/// Отзывы: массив словарей с ключами author / rating / text / date.
@property (nonatomic, copy, nullable) NSArray<NSDictionary<NSString *, NSString *> *> *reviews;

+ (instancetype)productWithDictionary:(NSDictionary<NSString *, id> *)dictionary
                      storeIdentifier:(NSString *)storeIdentifier;

- (NSDictionary<NSString *, id> *)dictionaryRepresentation;
- (NSString *)uniqueKey;

@end

/// Категория на главной и в каталоге. Магазины не отдают дерево категорий
/// одинаково, поэтому категория хранит поисковый запрос — он работает всегда.
@interface MHCategory : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *subtitle;
@property (nonatomic, copy) NSString *query;
@property (nonatomic, copy, nullable) NSString *imageURLString;
@property (nonatomic, copy, nullable) NSString *emoji;
@property (nonatomic, strong) UIColor *color;

+ (instancetype)categoryWithTitle:(NSString *)title
                            query:(NSString *)query
                            emoji:(nullable NSString *)emoji
                            color:(UIColor *)color;

@end

@interface MHOrder : NSObject

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *statusText;
@property (nonatomic, copy, nullable) NSString *dateText;
@property (nonatomic, copy, nullable) NSString *totalText;
@property (nonatomic, copy, nullable) NSString *imageURLString;
@property (nonatomic, copy, nullable) NSString *detailsURLString;
@property (nonatomic, copy) NSArray<MHProduct *> *items;

@end

@interface MHProfile : NSObject

@property (nonatomic, copy, nullable) NSString *name;
@property (nonatomic, copy, nullable) NSString *phone;
@property (nonatomic, copy, nullable) NSString *email;
@property (nonatomic, copy, nullable) NSString *bonusText;
@property (nonatomic, copy, nullable) NSString *avatarURLString;
@property (nonatomic, assign) BOOL loggedIn;

@end

/// "1299" -> "1 299 ₽". Числа без копеек: цены магазинов приходят в рублях.
FOUNDATION_EXPORT NSString *MHFormatRubles(NSNumber *value);
FOUNDATION_EXPORT NSString *MHFormatRublesFromString(NSString *value);

NS_ASSUME_NONNULL_END
