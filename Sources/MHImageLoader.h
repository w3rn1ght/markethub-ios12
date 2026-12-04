#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^MHImageCompletion)(UIImage * _Nullable image, BOOL fromCache);

/// Асинхронная загрузка картинок товаров: память + диск + сеть.
/// iOS 12 не умеет WebP, поэтому URL Wildberries заранее переводятся на .jpg.
@interface MHImageLoader : NSObject

+ (instancetype)sharedLoader;

- (void)loadImageFromURLString:(NSString *)urlString completion:(MHImageCompletion)completion;
- (void)loadImageFromURLStrings:(NSArray<NSString *> *)urlStrings completion:(MHImageCompletion)completion;
- (nullable UIImage *)cachedImageForURLString:(NSString *)urlString;
- (void)clearMemoryCache;

@end

NS_ASSUME_NONNULL_END
