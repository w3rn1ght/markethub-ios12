#import <Foundation/Foundation.h>

#import "MHModels.h"
#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

/// Общие нормализаторы ответов магазинов. Всё, что не удалось распознать,
/// превращается в пустой массив — экран покажет понятное пустое состояние,
/// а не упадёт.

NSString * _Nullable MHStringValue(id _Nullable value);
NSString * _Nullable MHFirstString(NSDictionary *dictionary, NSArray<NSString *> *keys);
id _Nullable MHFirstValue(NSDictionary *dictionary, NSArray<NSString *> *keys);
NSString *MHJSONStringFromObject(id object);
id _Nullable MHJSONObjectFromText(NSString * _Nullable text);
NSString *MHAbsoluteURLString(NSString *base, NSString * _Nullable value);
NSString *MHStripHTML(NSString * _Nullable html);

NSArray<NSDictionary *> *MHCollectProductDictionaries(id object, NSUInteger limit);
NSArray<MHProduct *> *MHProductsFromGenericJSON(id json, MHStore *store);
NSArray<MHProduct *> *MHProductsFromOzonJSON(id json, MHStore *store);
NSArray<MHProduct *> *MHProductsFromWBJSON(id json, MHStore *store);
NSArray<MHProduct *> *MHProductsFromDOMJSON(NSString * _Nullable jsonString, MHStore *store);
NSArray<MHProduct *> *MHProductsFromJSONLDArray(NSArray *jsonldArray, MHStore *store);
MHProduct *MHProductFromDictionary(NSDictionary *dictionary, MHStore *store);

MHProduct * _Nullable MHProductFromJSONLD(NSDictionary *jsonld, MHStore *store);
MHProduct *MHProductFromOzonProductJSON(id json, MHProduct *base, MHStore *store);

NSArray<MHOrder *> *MHOrdersFromDOMJSON(NSString * _Nullable jsonString, MHStore *store);
MHProfile *MHProfileFromDOMJSON(NSString * _Nullable jsonString, MHStore *store);
NSArray<MHCategory *> *MHCategoriesForStore(MHStore *store);

NSString *MHWBImageURLString(NSInteger identifier);
NSString *MHWBProductURLString(NSInteger identifier);
NSError *MHAdapterError(NSString *message);
/// Если страница магазина оказалась капчей/антибот-заглушкой, возвращает
/// понятное пользователю объяснение. Иначе nil.
NSString * _Nullable MHChallengeMessageForPage(NSString * _Nullable htmlOrText);

NS_ASSUME_NONNULL_END
