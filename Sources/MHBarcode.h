#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, MHBarcodeFormat) {
    MHBarcodeFormatCode128 = 0,
    MHBarcodeFormatEAN13,
    MHBarcodeFormatQR,
};

NSString *MHBarcodeFormatTitle(MHBarcodeFormat format);
NSString *MHBarcodeFormatShortTitle(MHBarcodeFormat format);
NSString *MHBarcodeFormatIdentifier(MHBarcodeFormat format);
MHBarcodeFormat MHBarcodeFormatFromIdentifier(NSString *identifier);

/// Рисует код через CoreImage. Возвращает nil, если номер не подходит под формат
/// (например, для EAN-13 нужны 12 или 13 цифр с верной контрольной суммой).
_Nullable UIImage *MHBarcodeImage(NSString *payload, MHBarcodeFormat format);

/// Текст ошибки для выбранного формата или nil, если номер корректен.
_Nullable NSString *MHBarcodeValidationError(NSString *number, MHBarcodeFormat format);

NS_ASSUME_NONNULL_END
