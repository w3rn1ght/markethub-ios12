#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Пишет короткий журнал действий в Library/Application Support/MarketHub/diag.log.
/// Переживает падение и SIGKILL (строки сбрасываются на диск сразу), поэтому по
/// нему видно, на каком шаге приложение упало.
FOUNDATION_EXPORT void MHLog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);

@interface MHDiagnostics : NSObject

+ (void)installHandlers;
+ (NSString *)logText;
+ (void)clear;

@end

NS_ASSUME_NONNULL_END
