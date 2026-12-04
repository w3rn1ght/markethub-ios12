#import "MHDiagnostics.h"

#import <execinfo.h>
#import <fcntl.h>
#import <limits.h>
#import <signal.h>
#import <stdio.h>
#import <string.h>
#import <unistd.h>

static NSString *MHDiagnosticsPath(void) {
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory,
                                                                     NSUserDomainMask, YES);
    NSString *base = paths.firstObject ?: NSTemporaryDirectory();
    NSString *directory = [base stringByAppendingPathComponent:@"MarketHub"];
    [[NSFileManager defaultManager] createDirectoryAtPath:directory
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    return [directory stringByAppendingPathComponent:@"diag.log"];
}

static NSFileHandle *MHDiagnosticsHandle(void) {
    static NSFileHandle *handle;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSString *path = MHDiagnosticsPath();
        if (![[NSFileManager defaultManager] fileExistsAtPath:path]) {
            [[NSFileManager defaultManager] createFileAtPath:path contents:[NSData data] attributes:nil];
        }
        handle = [NSFileHandle fileHandleForWritingAtPath:path];
        [handle seekToEndOfFile];
    });
    return handle;
}

static NSDateFormatter *MHDiagnosticsFormatter(void) {
    static NSDateFormatter *formatter;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"HH:mm:ss.SSS";
    });
    return formatter;
}

void MHLog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *message = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    if (message.length == 0) {
        return;
    }
    static dispatch_queue_t queue;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        queue = dispatch_queue_create("com.w3rn1ght.markethub.log", DISPATCH_QUEUE_SERIAL);
    });
    NSString *line = [NSString stringWithFormat:@"%@ %@\n", [MHDiagnosticsFormatter() stringFromDate:[NSDate date]], message];
    dispatch_async(queue, ^{
        NSFileHandle *handle = MHDiagnosticsHandle();
        if (!handle) {
            return;
        }
        @try {
            unsigned long long size = [handle seekToEndOfFile];
            if (size > 200 * 1024) {
                [handle closeFile];
                NSString *path = MHDiagnosticsPath();
                [[NSFileManager defaultManager] removeItemAtPath:path error:NULL];
                [[NSFileManager defaultManager] createFileAtPath:path contents:[NSData data] attributes:nil];
                handle = [NSFileHandle fileHandleForWritingAtPath:path];
            }
            [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
            [handle synchronizeFile];
        } @catch (NSException *exception) {
            // Журнал не должен ломать приложение.
        }
    });
}

static char MHLogPathC[PATH_MAX];

static void MHSignalHandler(int signalNumber) {
    // Обработчик сигнала: пишем как можно меньше и только async-signal-safe.
    int fd = open(MHLogPathC, O_WRONLY | O_APPEND | O_CREAT, 0644);
    if (fd >= 0) {
        char header[64];
        int length = snprintf(header, sizeof(header), "\nSIGNAL %d\n", signalNumber);
        if (length > 0) {
            ssize_t ignored = write(fd, header, (size_t)length);
            (void)ignored;
        }
        void *frames[48];
        int count = backtrace(frames, 48);
        backtrace_symbols_fd(frames, count, fd);
        close(fd);
    }
    signal(signalNumber, SIG_DFL);
    raise(signalNumber);
}

static void MHExceptionHandler(NSException *exception) {
    MHLog(@"UNCAUGHT %@: %@", exception.name, exception.reason);
    MHLog(@"%@", [exception.callStackSymbols componentsJoinedByString:@"\n"]);
}

@implementation MHDiagnostics

+ (void)installHandlers {
    NSString *path = MHDiagnosticsPath();
    strncpy(MHLogPathC, path.fileSystemRepresentation, sizeof(MHLogPathC) - 1);
    MHLogPathC[sizeof(MHLogPathC) - 1] = '\0';
    for (int signalNumber = 1; signalNumber < NSIG; signalNumber++) {
        if (signalNumber == SIGKILL || signalNumber == SIGSTOP || signalNumber == SIGCONT) {
            continue;
        }
        signal(signalNumber, MHSignalHandler);
    }
    NSSetUncaughtExceptionHandler(&MHExceptionHandler);
    MHLog(@"=== запуск %@ ===", [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"?");
}

+ (NSString *)logText {
    NSString *text = [NSString stringWithContentsOfFile:MHDiagnosticsPath() encoding:NSUTF8StringEncoding error:NULL];
    if (text.length > 20000) {
        return [text substringFromIndex:text.length - 20000];
    }
    return text ?: @"Журнал пуст.";
}

+ (void)clear {
    [[NSFileManager defaultManager] removeItemAtPath:MHDiagnosticsPath() error:NULL];
    MHLog(@"журнал очищен");
}

@end
