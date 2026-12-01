#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

UIColor *MHColorBackground(void);
UIColor *MHColorChrome(void);
UIColor *MHColorText(void);
UIColor *MHColorSecondary(void);
UIColor *MHColorSeparator(void);
UIColor *MHColorAccent(void);
UIColor *MHColorDanger(void);
UIColor *MHColorCard(void);
UIColor *MHColorChip(void);
UIColor *MHColorGreen(void);
UIColor *MHColorOrange(void);

UIFont *MHFont(CGFloat size, UIFontWeight weight);

/// Мобильный Safari UA: сайты охотнее отдают мобильную версию и не показывают
/// «обновите браузер», если видят обычный WKWebView-агент.
NSString *MHMobileSafariUserAgent(void);

/// "123456789012" -> "1234 5678 9012" (группы по 4 цифры). Нецифровые номера
/// возвращаются как есть.
NSString *MHFormatCardNumber(NSString *number);

/// Иконки вкладок: буква в круге, банковская карта, ползунки настроек.
/// Все изображения отдаются в режиме template и красятся tintColor таб-бара.
UIImage *MHBadgeIcon(NSString *text, CGFloat size);
UIImage *MHCardIcon(CGFloat size);
UIImage *MHSlidersIcon(CGFloat size);
UIImage *MHHomeIcon(CGFloat size);
UIImage *MHGridIcon(CGFloat size);
UIImage *MHHeartIcon(CGFloat size);
UIImage *MHBoxIcon(CGFloat size);
UIImage *MHUserIcon(CGFloat size);
UIImage *MHStarIcon(CGFloat size);
UIImage *MHShareIcon(CGFloat size);
UIImage *MHChevronIcon(CGFloat size);
UIImage *MHSearchIcon(CGFloat size);

/// «Пилюля» для строки быстрых переходов.
UIButton *MHPillButton(NSString *title, UIColor *tint, id target, SEL action);

NS_ASSUME_NONNULL_END
