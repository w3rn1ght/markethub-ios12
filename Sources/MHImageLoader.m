#import "MHImageLoader.h"

#import "MHTheme.h"

#import <CommonCrypto/CommonDigest.h>

static NSString *MHImageCacheKey(NSString *string) {
    NSData *data = [string dataUsingEncoding:NSUTF8StringEncoding];
    unsigned char digest[CC_SHA1_DIGEST_LENGTH];
    CC_SHA1(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *result = [NSMutableString stringWithCapacity:CC_SHA1_DIGEST_LENGTH * 2];
    for (NSInteger index = 0; index < CC_SHA1_DIGEST_LENGTH; index++) {
        [result appendFormat:@"%02x", digest[index]];
    }
    return result;
}

@interface MHImageLoader ()
@property (nonatomic, strong) NSCache<NSString *, UIImage *> *memoryCache;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong) dispatch_queue_t ioQueue;
@property (nonatomic, copy) NSString *cacheDirectory;
@end

@implementation MHImageLoader

+ (instancetype)sharedLoader {
    static MHImageLoader *loader;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        loader = [[MHImageLoader alloc] init];
    });
    return loader;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _memoryCache = [[NSCache alloc] init];
        _memoryCache.countLimit = 160;
        _memoryCache.totalCostLimit = 24 * 1024 * 1024;
        _ioQueue = dispatch_queue_create("com.w3rn1ght.markethub.images", DISPATCH_QUEUE_SERIAL);

        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
        configuration.timeoutIntervalForRequest = 24.0;
        configuration.timeoutIntervalForResource = 40.0;
        configuration.HTTPMaximumConnectionsPerHost = 6;
        configuration.requestCachePolicy = NSURLRequestReturnCacheDataElseLoad;
        configuration.URLCache = [[NSURLCache alloc] initWithMemoryCapacity:8 * 1024 * 1024
                                                               diskCapacity:128 * 1024 * 1024
                                                                   diskPath:@"MarketHubURLCache"];
        _session = [NSURLSession sessionWithConfiguration:configuration];

        NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSCachesDirectory,
                                                                         NSUserDomainMask,
                                                                         YES);
        NSString *base = paths.firstObject ?: NSTemporaryDirectory();
        _cacheDirectory = [base stringByAppendingPathComponent:@"MarketHubImages"];
        [[NSFileManager defaultManager] createDirectoryAtPath:_cacheDirectory
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:NULL];
    }
    return self;
}

- (NSString *)diskPathForURLString:(NSString *)urlString {
    return [self.cacheDirectory stringByAppendingPathComponent:MHImageCacheKey(urlString)];
}

- (UIImage *)cachedImageForURLString:(NSString *)urlString {
    if (urlString.length == 0) {
        return nil;
    }
    return [self.memoryCache objectForKey:urlString];
}

- (void)clearMemoryCache {
    [self.memoryCache removeAllObjects];
}

- (void)loadImageFromURLStrings:(NSArray<NSString *> *)urlStrings completion:(MHImageCompletion)completion {
    NSMutableArray<NSString *> *unique = [NSMutableArray array];
    for (NSString *url in urlStrings) {
        if (url.length > 0 && ![unique containsObject:url]) {
            [unique addObject:url];
        }
    }
    [self tryURLStrings:unique index:0 completion:completion];
}

- (void)tryURLStrings:(NSArray<NSString *> *)urlStrings
                 index:(NSUInteger)index
            completion:(MHImageCompletion)completion {
    if (index >= urlStrings.count) {
        completion(nil, NO);
        return;
    }
    NSString *urlString = urlStrings[index];
    [self loadImageFromURLString:urlString completion:^(UIImage *image, BOOL fromCache) {
        if (image) {
            completion(image, fromCache);
        } else {
            [self tryURLStrings:urlStrings index:index + 1 completion:completion];
        }
    }];
}

- (void)loadImageFromURLString:(NSString *)urlString completion:(MHImageCompletion)completion {
    if (urlString.length == 0) {
        completion(nil, NO);
        return;
    }

    UIImage *cached = [self.memoryCache objectForKey:urlString];
    if (cached) {
        completion(cached, YES);
        return;
    }

    dispatch_async(self.ioQueue, ^{
        NSString *path = [self diskPathForURLString:urlString];
        NSData *data = [NSData dataWithContentsOfFile:path];
        UIImage *image = data.length > 0 ? [UIImage imageWithData:data] : nil;
        if (image) {
            NSUInteger cost = (NSUInteger)(image.size.width * image.size.height * image.scale * 4.0);
            [self.memoryCache setObject:image forKey:urlString cost:cost];
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(image, YES);
            });
            return;
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            [self downloadImageFromURLString:urlString completion:completion];
        });
    });
}

- (void)downloadImageFromURLString:(NSString *)urlString completion:(MHImageCompletion)completion {
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        completion(nil, NO);
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url
                                                           cachePolicy:NSURLRequestReturnCacheDataElseLoad
                                                       timeoutInterval:24.0];
    [request setValue:MHMobileSafariUserAgent() forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"image/avif,image/webp,image/apng,image/*,*/*;q=0.8" forHTTPHeaderField:@"Accept"];

    NSString *host = url.host.lowercaseString;
    NSString *referer = nil;
    if ([host containsString:@"wbbasket"] || [host containsString:@"wbstatic"] || [host containsString:@"wildberries"]) {
        referer = @"https://www.wildberries.ru/";
    } else if ([host containsString:@"ozone"] || [host containsString:@"ozon"]) {
        referer = @"https://www.ozon.ru/";
    } else if ([host containsString:@"yandex"] || [host containsString:@"yastatic"]) {
        referer = @"https://market.yandex.ru/";
    }
    if (referer) {
        [request setValue:referer forHTTPHeaderField:@"Referer"];
    }

    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request
                                                 completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        UIImage *image = data.length > 0 ? [UIImage imageWithData:data] : nil;
        if (image) {
            NSUInteger cost = (NSUInteger)(image.size.width * image.size.height * image.scale * 4.0);
            [self.memoryCache setObject:image forKey:urlString cost:cost];
            NSString *path = [self diskPathForURLString:urlString];
            [data writeToFile:path atomically:YES];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(image, NO);
        });
    }];
    [task resume];
}

@end
