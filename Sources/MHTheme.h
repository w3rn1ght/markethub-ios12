#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

UIColor *MHColorBackground(void);
UIColor *MHColorChrome(void);
UIColor *MHColorText(void);
UIColor *MHColorSecondary(void);
UIColor *MHColorSeparator(void);
UIColor *MHColorAccent(void);
UIColor *MHColorDanger(void);

UIFont *MHFont(CGFloat size, UIFontWeight weight);

/// "123456789012" -> "1234 5678 9012" (группы по 4 цифры). Нецифровые номера
/// возвращаются как есть.
NSString *MHFormatCardNumber(NSString *number);

/// Иконки вкладок: буква в круге, банковская карта, ползунки настроек.
/// Все изображения отдаются в режиме template и красятся tintColor таб-бара.
UIImage *MHBadgeIcon(NSString *text, CGFloat size);
UIImage *MHCardIcon(CGFloat size);
UIImage *MHSlidersIcon(CGFloat size);

/// «Пилюля» для строки быстрых переходов.
UIButton *MHPillButton(NSString *title, UIColor *tint, id target, SEL action);

NS_ASSUME_NONNULL_END
