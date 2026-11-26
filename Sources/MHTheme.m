#import "MHTheme.h"

#import <math.h>

UIColor *MHColorBackground(void) {
    return [UIColor whiteColor];
}

UIColor *MHColorChrome(void) {
    return [UIColor colorWithRed:0.973 green:0.973 blue:0.980 alpha:1.0];
}

UIColor *MHColorText(void) {
    return [UIColor colorWithRed:0.067 green:0.071 blue:0.098 alpha:1.0];
}

UIColor *MHColorSecondary(void) {
    return [UIColor colorWithRed:0.420 green:0.420 blue:0.447 alpha:1.0];
}

UIColor *MHColorSeparator(void) {
    return [UIColor colorWithRed:0.898 green:0.898 blue:0.918 alpha:1.0];
}

UIColor *MHColorAccent(void) {
    return [UIColor colorWithRed:0.357 green:0.204 blue:0.859 alpha:1.0];
}

UIColor *MHColorDanger(void) {
    return [UIColor colorWithRed:0.878 green:0.196 blue:0.216 alpha:1.0];
}

UIFont *MHFont(CGFloat size, UIFontWeight weight) {
    return [UIFont systemFontOfSize:size weight:weight];
}

NSString *MHFormatCardNumber(NSString *number) {
    NSString *trimmed = [number stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSMutableString *digits = [NSMutableString string];
    for (NSUInteger index = 0; index < trimmed.length; index++) {
        unichar character = [trimmed characterAtIndex:index];
        if (character >= '0' && character <= '9') {
            [digits appendFormat:@"%C", character];
        }
    }
    if (digits.length != trimmed.length || digits.length <= 4) {
        return trimmed;
    }

    NSMutableString *result = [NSMutableString string];
    for (NSUInteger index = 0; index < digits.length; index++) {
        if (index > 0 && index % 4 == 0) {
            [result appendString:@" "];
        }
        [result appendFormat:@"%C", [digits characterAtIndex:index]];
    }
    return result;
}

UIImage *MHBadgeIcon(NSString *text, CGFloat size) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef ctx = context.CGContext;
        [[UIColor blackColor] setFill];
        CGContextFillEllipseInRect(ctx, CGRectMake(0.5, 0.5, size - 1.0, size - 1.0));

        UIFont *font = MHFont(size * 0.60, UIFontWeightHeavy);
        NSDictionary<NSAttributedStringKey, id> *attributes = @{ NSFontAttributeName: font };
        CGSize textSize = [text sizeWithAttributes:attributes];

        CGContextSetBlendMode(ctx, kCGBlendModeClear);
        [text drawAtPoint:CGPointMake((size - textSize.width) / 2.0, (size - textSize.height) / 2.0)
           withAttributes:attributes];
        CGContextSetBlendMode(ctx, kCGBlendModeNormal);
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

UIImage *MHCardIcon(CGFloat size) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef ctx = context.CGContext;
        CGRect rect = CGRectMake(size * 0.10, size * 0.22, size * 0.80, size * 0.56);

        UIBezierPath *outline = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:size * 0.10];
        outline.lineWidth = MAX(1.0, size * 0.075);
        [[UIColor blackColor] setStroke];
        [outline stroke];

        [[UIColor blackColor] setFill];
        CGContextFillRect(ctx, CGRectMake(rect.origin.x, rect.origin.y + size * 0.13, rect.size.width, size * 0.09));

        UIBezierPath *chip = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(rect.origin.x + size * 0.10,
                                                                              rect.origin.y + size * 0.33,
                                                                              size * 0.22,
                                                                              size * 0.13)
                                                           cornerRadius:size * 0.03];
        [chip fill];
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

UIImage *MHSlidersIcon(CGFloat size) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef ctx = context.CGContext;
        CGFloat lineWidth = MAX(1.0, size * 0.070);
        CGFloat knobRadius = size * 0.125;
        CGFloat knobPositions[3] = { 0.36, 0.64, 0.44 };

        for (NSInteger index = 0; index < 3; index++) {
            CGFloat y = size * (0.28 + index * 0.22);
            CGFloat knobX = size * knobPositions[index];

            [[UIColor blackColor] setStroke];
            UIBezierPath *line = [UIBezierPath bezierPath];
            line.lineWidth = lineWidth;
            line.lineCapStyle = kCGLineCapRound;
            [line moveToPoint:CGPointMake(size * 0.14, y)];
            [line addLineToPoint:CGPointMake(size * 0.86, y)];
            [line stroke];

            CGContextSetBlendMode(ctx, kCGBlendModeClear);
            CGContextFillEllipseInRect(ctx, CGRectMake(knobX - knobRadius - lineWidth,
                                                       y - knobRadius - lineWidth,
                                                       (knobRadius + lineWidth) * 2.0,
                                                       (knobRadius + lineWidth) * 2.0));
            CGContextSetBlendMode(ctx, kCGBlendModeNormal);

            UIBezierPath *knob = [UIBezierPath bezierPathWithArcCenter:CGPointMake(knobX, y)
                                                               radius:knobRadius
                                                           startAngle:0
                                                             endAngle:M_PI * 2.0
                                                            clockwise:YES];
            knob.lineWidth = lineWidth;
            [[UIColor blackColor] setStroke];
            [knob stroke];
        }
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

UIButton *MHPillButton(NSString *title, UIColor *tint, id target, SEL action) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];

    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:tint forState:UIControlStateNormal];
    button.titleLabel.font = MHFont(14.0, UIFontWeightMedium);
    button.contentEdgeInsets = UIEdgeInsetsMake(7.0, 13.0, 7.0, 13.0);
    button.backgroundColor = [tint colorWithAlphaComponent:0.12];
    button.layer.cornerRadius = 15.0;
    button.clipsToBounds = YES;
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}
