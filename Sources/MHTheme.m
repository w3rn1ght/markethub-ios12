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

UIColor *MHColorCard(void) {
    return [UIColor colorWithRed:0.957 green:0.961 blue:0.973 alpha:1.0];
}

UIColor *MHColorChip(void) {
    return [UIColor colorWithRed:0.941 green:0.945 blue:0.961 alpha:1.0];
}

UIColor *MHColorGreen(void) {
    return [UIColor colorWithRed:0.043 green:0.702 blue:0.361 alpha:1.0];
}

UIColor *MHColorOrange(void) {
    return [UIColor colorWithRed:1.0 green:0.420 blue:0.0 alpha:1.0];
}

NSString *MHMobileSafariUserAgent(void) {
    NSString *systemVersion = [[UIDevice currentDevice] systemVersion];
    NSString *underscored = [systemVersion stringByReplacingOccurrencesOfString:@"." withString:@"_"];
    NSString *major = [[systemVersion componentsSeparatedByString:@"."] firstObject] ?: @"12";
    return [NSString stringWithFormat:
            @"Mozilla/5.0 (iPhone; CPU iPhone OS %@ like Mac OS X) "
            @"AppleWebKit/605.1.15 (KHTML, like Gecko) Version/%@ Mobile/15E148 Safari/604.1",
            underscored, major];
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

static UIImage *MHTemplateIcon(CGFloat size, void (^draw)(CGContextRef ctx, CGRect rect)) {
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(size, size)];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        draw(context.CGContext, CGRectMake(0, 0, size, size));
    }];
    return [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

UIImage *MHHomeIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.5, size * 0.085);
        [[UIColor blackColor] setStroke];
        UIBezierPath *roof = [UIBezierPath bezierPath];
        roof.lineWidth = width;
        roof.lineCapStyle = kCGLineCapRound;
        roof.lineJoinStyle = kCGLineJoinRound;
        [roof moveToPoint:CGPointMake(size * 0.10, size * 0.48)];
        [roof addLineToPoint:CGPointMake(size * 0.50, size * 0.12)];
        [roof addLineToPoint:CGPointMake(size * 0.90, size * 0.48)];
        [roof stroke];

        UIBezierPath *body = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(size * 0.18,
                                                                              size * 0.44,
                                                                              size * 0.64,
                                                                              size * 0.42)
                                                          cornerRadius:size * 0.07];
        body.lineWidth = width;
        [body stroke];

        [[UIColor blackColor] setFill];
        UIBezierPath *door = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(size * 0.42,
                                                                              size * 0.60,
                                                                              size * 0.16,
                                                                              size * 0.26)
                                                          cornerRadius:size * 0.025];
        [door fill];
    });
}

UIImage *MHGridIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        [[UIColor blackColor] setFill];
        CGFloat side = size * 0.35;
        CGFloat radius = size * 0.09;
        for (NSInteger row = 0; row < 2; row++) {
            for (NSInteger column = 0; column < 2; column++) {
                CGRect square = CGRectMake(size * 0.10 + column * (side + size * 0.10),
                                           size * 0.10 + row * (side + size * 0.10),
                                           side, side);
                UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:square cornerRadius:radius];
                [path fill];
            }
        }
    });
}

UIImage *MHHeartIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        UIBezierPath *path = [UIBezierPath bezierPath];
        [path moveToPoint:CGPointMake(size * 0.50, size * 0.84)];
        [path addCurveToPoint:CGPointMake(size * 0.08, size * 0.34)
                controlPoint1:CGPointMake(size * 0.36, size * 0.72)
                controlPoint2:CGPointMake(size * 0.08, size * 0.57)];
        [path addCurveToPoint:CGPointMake(size * 0.30, size * 0.10)
                controlPoint1:CGPointMake(size * 0.08, size * 0.18)
                controlPoint2:CGPointMake(size * 0.19, size * 0.10)];
        [path addCurveToPoint:CGPointMake(size * 0.50, size * 0.24)
                controlPoint1:CGPointMake(size * 0.40, size * 0.10)
                controlPoint2:CGPointMake(size * 0.46, size * 0.16)];
        [path addCurveToPoint:CGPointMake(size * 0.70, size * 0.10)
                controlPoint1:CGPointMake(size * 0.54, size * 0.16)
                controlPoint2:CGPointMake(size * 0.60, size * 0.10)];
        [path addCurveToPoint:CGPointMake(size * 0.92, size * 0.34)
                controlPoint1:CGPointMake(size * 0.81, size * 0.10)
                controlPoint2:CGPointMake(size * 0.92, size * 0.18)];
        [path addCurveToPoint:CGPointMake(size * 0.50, size * 0.84)
                controlPoint1:CGPointMake(size * 0.92, size * 0.57)
                controlPoint2:CGPointMake(size * 0.64, size * 0.72)];
        [path closePath];
        [[UIColor blackColor] setFill];
        [path fill];
    });
}

UIImage *MHBoxIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.4, size * 0.075);
        [[UIColor blackColor] setStroke];
        UIBezierPath *front = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(size * 0.14,
                                                                                size * 0.34,
                                                                                size * 0.72,
                                                                                size * 0.50)
                                                           cornerRadius:size * 0.06];
        front.lineWidth = width;
        [front stroke];

        UIBezierPath *fold = [UIBezierPath bezierPath];
        fold.lineWidth = width;
        [fold moveToPoint:CGPointMake(size * 0.14, size * 0.44)];
        [fold addLineToPoint:CGPointMake(size * 0.50, size * 0.58)];
        [fold addLineToPoint:CGPointMake(size * 0.86, size * 0.44)];
        [fold stroke];

        UIBezierPath *middle = [UIBezierPath bezierPath];
        middle.lineWidth = width;
        [middle moveToPoint:CGPointMake(size * 0.50, size * 0.58)];
        [middle addLineToPoint:CGPointMake(size * 0.50, size * 0.84)];
        [middle stroke];
    });
}

UIImage *MHUserIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.4, size * 0.075);
        [[UIColor blackColor] setStroke];
        UIBezierPath *head = [UIBezierPath bezierPathWithArcCenter:CGPointMake(size * 0.5, size * 0.34)
                                                           radius:size * 0.18
                                                       startAngle:0
                                                         endAngle:M_PI * 2.0
                                                        clockwise:YES];
        head.lineWidth = width;
        [head stroke];

        UIBezierPath *shoulders = [UIBezierPath bezierPathWithArcCenter:CGPointMake(size * 0.5, size * 0.90)
                                                               radius:size * 0.32
                                                           startAngle:M_PI
                                                             endAngle:M_PI * 2.0
                                                            clockwise:YES];
        shoulders.lineWidth = width;
        [shoulders stroke];
    });
}

UIImage *MHStarIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        UIBezierPath *path = [UIBezierPath bezierPath];
        CGFloat centerX = size * 0.5;
        CGFloat centerY = size * 0.52;
        CGFloat outer = size * 0.40;
        CGFloat inner = size * 0.17;
        for (NSInteger index = 0; index < 10; index++) {
            CGFloat radius = index % 2 == 0 ? outer : inner;
            CGFloat angle = -M_PI_2 + index * M_PI / 5.0;
            CGPoint point = CGPointMake(centerX + cos(angle) * radius,
                                        centerY + sin(angle) * radius);
            if (index == 0) {
                [path moveToPoint:point];
            } else {
                [path addLineToPoint:point];
            }
        }
        [path closePath];
        [[UIColor blackColor] setFill];
        [path fill];
    });
}

UIImage *MHShareIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.4, size * 0.075);
        [[UIColor blackColor] setStroke];
        UIBezierPath *box = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(size * 0.16,
                                                                              size * 0.38,
                                                                              size * 0.68,
                                                                              size * 0.46)
                                                          cornerRadius:size * 0.08];
        box.lineWidth = width;
        [box stroke];

        UIBezierPath *arrow = [UIBezierPath bezierPath];
        arrow.lineWidth = width;
        arrow.lineCapStyle = kCGLineCapRound;
        [arrow moveToPoint:CGPointMake(size * 0.50, size * 0.66)];
        [arrow addLineToPoint:CGPointMake(size * 0.50, size * 0.14)];
        [arrow moveToPoint:CGPointMake(size * 0.34, size * 0.29)];
        [arrow addLineToPoint:CGPointMake(size * 0.50, size * 0.13)];
        [arrow addLineToPoint:CGPointMake(size * 0.66, size * 0.29)];
        [arrow stroke];
    });
}

UIImage *MHChevronIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.6, size * 0.11);
        [[UIColor blackColor] setStroke];
        UIBezierPath *path = [UIBezierPath bezierPath];
        path.lineWidth = width;
        path.lineCapStyle = kCGLineCapRound;
        path.lineJoinStyle = kCGLineJoinRound;
        [path moveToPoint:CGPointMake(size * 0.36, size * 0.20)];
        [path addLineToPoint:CGPointMake(size * 0.64, size * 0.50)];
        [path addLineToPoint:CGPointMake(size * 0.36, size * 0.80)];
        [path stroke];
    });
}

UIImage *MHSearchIcon(CGFloat size) {
    return MHTemplateIcon(size, ^(CGContextRef ctx, CGRect rect) {
        CGFloat width = MAX(1.5, size * 0.085);
        [[UIColor blackColor] setStroke];
        UIBezierPath *circle = [UIBezierPath bezierPathWithArcCenter:CGPointMake(size * 0.44, size * 0.44)
                                                             radius:size * 0.26
                                                         startAngle:0
                                                           endAngle:M_PI * 2.0
                                                          clockwise:YES];
        circle.lineWidth = width;
        [circle stroke];

        UIBezierPath *handle = [UIBezierPath bezierPath];
        handle.lineWidth = width;
        handle.lineCapStyle = kCGLineCapRound;
        [handle moveToPoint:CGPointMake(size * 0.64, size * 0.64)];
        [handle addLineToPoint:CGPointMake(size * 0.84, size * 0.84)];
        [handle stroke];
    });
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
