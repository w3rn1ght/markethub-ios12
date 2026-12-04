#import <Foundation/Foundation.h>
#import <WebKit/WebKit.h>

#import "MHStoreCatalog.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, MHLoginStage) {
    MHLoginStageLoading = 0,
    MHLoginStagePhone,
    MHLoginStageCode,
    MHLoginStagePassword,
    MHLoginStageDone,
    MHLoginStageFailed,
};

/// Управляет входом на настоящем сайте магазина: открывает страницу входа в
/// скрытом WKWebView и заполняет её поля по шагам. Куки остаются в общем
/// хранилище WebKit, поэтому после входа их видят все экраны приложения.
@interface MHLoginAutomator : NSObject

@property (nonatomic, strong, readonly) WKWebView *webView;
@property (nonatomic, strong, readonly) MHStore *store;
@property (nonatomic, copy, nullable) void (^onStage)(MHLoginStage stage, NSString * _Nullable message);

- (instancetype)initWithStore:(MHStore *)store;

- (void)start;
- (void)submitPhone:(NSString *)phone;
- (void)resendCode;
- (void)submitCode:(NSString *)code;
- (void)submitPassword:(NSString *)password;
- (void)reload;

@end

NS_ASSUME_NONNULL_END
