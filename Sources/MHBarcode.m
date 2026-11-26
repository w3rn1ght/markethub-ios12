#import "MHBarcode.h"

#import <CoreImage/CoreImage.h>

static CIContext *MHBarcodeContext(void) {
    static CIContext *context;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        context = [CIContext contextWithOptions:nil];
    });
    return context;
}

static NSString *MHTrimmedNumber(NSString *number) {
    return [number stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

NSString *MHBarcodeFormatTitle(MHBarcodeFormat format) {
    switch (format) {
        case MHBarcodeFormatEAN13:
            return @"EAN-13 (12–13 цифр)";
        case MHBarcodeFormatQR:
            return @"QR-код";
        case MHBarcodeFormatCode128:
        default:
            return @"Code 128 (универсальный)";
    }
}

NSString *MHBarcodeFormatShortTitle(MHBarcodeFormat format) {
    switch (format) {
        case MHBarcodeFormatEAN13:
            return @"EAN-13";
        case MHBarcodeFormatQR:
            return @"QR-код";
        case MHBarcodeFormatCode128:
        default:
            return @"Code 128";
    }
}

NSString *MHBarcodeFormatIdentifier(MHBarcodeFormat format) {
    switch (format) {
        case MHBarcodeFormatEAN13:
            return @"ean13";
        case MHBarcodeFormatQR:
            return @"qr";
        case MHBarcodeFormatCode128:
        default:
            return @"code128";
    }
}

MHBarcodeFormat MHBarcodeFormatFromIdentifier(NSString *identifier) {
    if ([identifier isEqualToString:@"ean13"]) {
        return MHBarcodeFormatEAN13;
    }
    if ([identifier isEqualToString:@"qr"]) {
        return MHBarcodeFormatQR;
    }
    return MHBarcodeFormatCode128;
}

NSString *MHBarcodeValidationError(NSString *number, MHBarcodeFormat format) {
    NSString *trimmed = MHTrimmedNumber(number ?: @"");
    if (trimmed.length == 0) {
        return @"Введите номер карты";
    }

    switch (format) {
        case MHBarcodeFormatEAN13: {
            NSMutableString *digits = [NSMutableString string];
            for (NSUInteger index = 0; index < trimmed.length; index++) {
                unichar character = [trimmed characterAtIndex:index];
                if (character >= '0' && character <= '9') {
                    [digits appendFormat:@"%C", character];
                }
            }
            if (digits.length != trimmed.length) {
                return @"EAN-13 состоит только из цифр";
            }
            if (digits.length != 12 && digits.length != 13) {
                return @"Для EAN-13 нужен номер из 12 или 13 цифр";
            }
            if (digits.length == 13) {
                NSInteger sum = 0;
                for (NSInteger index = 0; index < 12; index++) {
                    NSInteger digit = [digits characterAtIndex:index] - '0';
                    sum += (index % 2 == 0) ? digit : digit * 3;
                }
                NSInteger expected = (10 - (sum % 10)) % 10;
                NSInteger actual = [digits characterAtIndex:12] - '0';
                if (expected != actual) {
                    return @"Контрольная цифра EAN-13 не сходится — проверьте номер";
                }
            }
            return nil;
        }
        case MHBarcodeFormatCode128: {
            NSData *data = [trimmed dataUsingEncoding:NSASCIIStringEncoding allowLossyConversion:NO];
            if (data.length == 0) {
                return @"Code 128 поддерживает только латиницу, цифры и знаки";
            }
            return nil;
        }
        case MHBarcodeFormatQR:
        default:
            return nil;
    }
}

UIImage *MHBarcodeImage(NSString *payload, MHBarcodeFormat format) {
    NSString *trimmed = MHTrimmedNumber(payload ?: @"");
    if (MHBarcodeValidationError(trimmed, format) != nil) {
        return nil;
    }

    NSString *filterName = @"CICode128BarcodeGenerator";
    if (format == MHBarcodeFormatEAN13) {
        filterName = @"CIEAN13BarcodeGenerator";
    } else if (format == MHBarcodeFormatQR) {
        filterName = @"CIQRCodeGenerator";
    }

    CIFilter *filter = [CIFilter filterWithName:filterName];
    if (!filter) {
        return nil;
    }

    NSData *message = [trimmed dataUsingEncoding:NSISOLatin1StringEncoding];
    if (message.length == 0) {
        message = [trimmed dataUsingEncoding:NSUTF8StringEncoding];
    }
    if (message.length == 0) {
        return nil;
    }
    [filter setValue:message forKey:@"inputMessage"];

    if (format == MHBarcodeFormatQR) {
        [filter setValue:@"M" forKey:@"inputCorrectionLevel"];
    } else {
        [filter setValue:@(8) forKey:@"inputQuietSpace"];
    }

    CIImage *output = filter.outputImage;
    if (!output) {
        return nil;
    }

    CGRect extent = output.extent;
    if (extent.size.width < 1.0 || extent.size.height < 1.0) {
        return nil;
    }

    // Целый масштаб, чтобы модули кода остались «квадратными» и не мылились.
    CGFloat maxDimension = 1400.0;
    CGFloat scale = floor(maxDimension / MAX(extent.size.width, extent.size.height));
    scale = MAX(1.0, MIN(scale, 40.0));

    CIImage *scaled = [output imageByApplyingTransform:CGAffineTransformMakeScale(scale, scale)];
    CGImageRef cgImage = [MHBarcodeContext() createCGImage:scaled fromRect:scaled.extent];
    if (!cgImage) {
        return nil;
    }

    UIImage *image = [UIImage imageWithCGImage:cgImage scale:1.0 orientation:UIImageOrientationUp];
    CGImageRelease(cgImage);
    return image;
}
