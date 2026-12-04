#import "MHLoginAutomator.h"

#import "MHDiagnostics.h"
#import "MHTheme.h"

// Общие JS-помощники: ищут только видимые элементы, чтобы не тыкать в скрытые
// шаблоны React/Next.
static NSString *MHLoginJSHelpers(void) {
    return @"function __mhVis(el){if(!el)return false;var r=el.getBoundingClientRect();"
            "var s=getComputedStyle(el);return r.width>1&&r.height>1&&s.display!=='none'&&s.visibility!=='hidden'&&s.opacity!=='0';}"
            "function __mhFirst(sel){try{var l=document.querySelectorAll(sel);"
            "for(var i=0;i<l.length;i++){if(__mhVis(l[i]))return l[i];}}catch(e){}return null;}"
            "function __mhText(el){return ((el&&(el.innerText||el.textContent||''))||'').replace(/\\s+/g,' ').trim();}"
            "function __mhSet(el,value){if(!el)return false;el.focus();"
            "var proto=el.tagName==='TEXTAREA'?window.HTMLTextAreaElement.prototype:window.HTMLInputElement.prototype;"
            "var setter=Object.getOwnPropertyDescriptor(proto,'value');"
            "if(setter&&setter.set){setter.set.call(el,value);}else{el.value=value;}"
            "el.dispatchEvent(new Event('input',{bubbles:true}));"
            "el.dispatchEvent(new Event('change',{bubbles:true}));"
            "el.dispatchEvent(new KeyboardEvent('keyup',{key:'End',bubbles:true}));return true;}"
            "function __mhFill(el,value){if(!el)return false;el.focus();"
            "try{el.select&&el.select();document.execCommand('delete');}catch(e){}"
            "var done=false;try{for(var i=0;i<value.length;i++){document.execCommand('insertText',false,value.charAt(i));}"
            "var want=String(value).replace(/\\D/g,'');var got=String(el.value||'').replace(/\\D/g,'');"
            "done=want.length===0||got.indexOf(want)>=0;}catch(e){done=false;}"
            "if(!done){__mhSet(el,value);}else{el.dispatchEvent(new Event('input',{bubbles:true}));el.dispatchEvent(new Event('change',{bubbles:true}));}return true;}"
            "function __mhClick(re){var list=[].slice.call(document.querySelectorAll('button,[role=button],input[type=submit],a[role=button]'));"
            "for(var i=0;i<list.length;i++){var b=list[i];if(!__mhVis(b))continue;"
            "var t=__mhText(b)||b.getAttribute('aria-label')||b.value||'';"
            "if(re.test(t)){try{var r=b.getBoundingClientRect();var o={bubbles:true,cancelable:true,view:window,clientX:r.left+r.width/2,clientY:r.top+r.height/2};"
            "b.focus&&b.focus();"
            "['mousedown','mouseup','click'].forEach(function(n){b.dispatchEvent(new MouseEvent(n,o));});"
            "if(typeof b.click==='function'){b.click();}"
            "return true;}catch(e){}}}return false;}"
            "function __mhSubmit(input){if(input&&input.form){try{if(input.form.requestSubmit){input.form.requestSubmit();return true;}input.form.submit();return true;}catch(e){}}"
            "if(input){input.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',code:'Enter',keyCode:13,which:13,bubbles:true}));}"
            "return false;}";
}

static NSString *MHLoginJSONLiteral(NSString *string) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:@[ string ?: @"" ] options:0 error:nil];
    NSString *json = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"[\"\"]";
    if (json.length < 2) {
        return @"\"\"";
    }
    return [json substringWithRange:NSMakeRange(1, json.length - 2)];
}

@interface MHLoginAutomator () <WKNavigationDelegate>

@property (nonatomic, strong) MHStore *store;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, assign) BOOL pageLoaded;
@property (nonatomic, assign) BOOL polling;

@end

@implementation MHLoginAutomator

- (instancetype)initWithStore:(MHStore *)store {
    self = [super init];
    if (self) {
        _store = store;

        WKWebViewConfiguration *configuration = [[WKWebViewConfiguration alloc] init];
        configuration.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
        configuration.preferences.javaScriptEnabled = YES;

        _webView = [[WKWebView alloc] initWithFrame:CGRectMake(0, 0, 4, 4) configuration:configuration];
        _webView.navigationDelegate = self;
        _webView.customUserAgent = MHMobileSafariUserAgent();
        _webView.userInteractionEnabled = NO;
    }
    return self;
}

- (void)start {
    [self emit:MHLoginStageLoading message:nil];
    NSURL *url = [NSURL URLWithString:self.store.loginURLString.length > 0 ? self.store.loginURLString : self.store.profileURLString];
    if (!url) {
        [self emit:MHLoginStageFailed message:@"Не удалось открыть страницу входа."];
        return;
    }
    self.pageLoaded = NO;
    [self.webView loadRequest:[NSURLRequest requestWithURL:url
                                               cachePolicy:NSURLRequestUseProtocolCachePolicy
                                           timeoutInterval:30.0]];
}

- (void)reload {
    [self start];
}

- (void)submitPhone:(NSString *)phone {
    NSString *digits = [self digitsFromString:phone];
    if (digits.length < 6) {
        [self emit:MHLoginStagePhone message:@"Введите номер телефона полностью."];
        return;
    }
    [self emit:MHLoginStageLoading message:nil];
    NSString *script = [NSString stringWithFormat:
        @"(function(){%@"
         "var input=__mhFirst(\"input[type='tel'],input[inputmode='tel'],input[autocomplete='tel'],input[name*='phone'],input[name*='Phone'],input[placeholder*='телефон'],input[placeholder*='Телефон'],input[placeholder*='номер'],input[placeholder*='Номер']\");"
         "if(!input)input=document.querySelector(\"input[type='tel']\");"
         "if(!input)return 'no-input';"
         "__mhFill(input,%@);"
         "if(__mhClick(/войти|получить код|продолжить|далее|отправить|next|continue|sign in|получить/i))return 'clicked';"
         "if(__mhSubmit(input))return 'submitted';"
         "return 'filled';})()",
        MHLoginJSHelpers(), MHLoginJSONLiteral(digits)];
    [self runScript:script completion:^(NSString *result, NSError *error) {
        if ([result isEqualToString:@"no-input"]) {
            [self emit:MHLoginStageFailed message:@"На странице входа не нашлось поля телефона. Откройте сайт вручную."];
            return;
        }
        if ([result isEqualToString:@"filled"]) {
            [self emit:MHLoginStageFailed message:@"На сайте не нашлась кнопка «Получить код». Откройте страницу входа вручную."];
            return;
        }
        [self pollForDeadline:26.0 awaiting:MHLoginStageCode];
    }];
}

- (void)resendCode {
    [self emit:MHLoginStageLoading message:@"Отправляем код ещё раз…"];
    NSString *script = [NSString stringWithFormat:
        @"(function(){%@"
         "if(__mhClick(/отправить.*код|код.*(повторно|снова)|повторить|resend|получить новый/i))return 'clicked';"
         "if(__mhClick(/получить код|отправить|войти/i))return 'clicked';"
         "return 'none';})()",
        MHLoginJSHelpers()];
    [self runScript:script completion:^(NSString *result, NSError *error) {
        if ([result isEqualToString:@"none"]) {
            [self emit:MHLoginStageFailed message:@"Не нашли кнопку повторной отправки. Откройте страницу входа вручную."];
            return;
        }
        [self pollForDeadline:26.0 awaiting:MHLoginStageCode];
    }];
}

- (void)submitCode:(NSString *)code {
    NSString *trimmed = [code stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) {
        [self emit:MHLoginStageCode message:@"Введите код из СМС."];
        return;
    }
    [self emit:MHLoginStageLoading message:nil];
    NSString *script = [NSString stringWithFormat:
        @"(function(){%@"
         "var inputs=[].slice.call(document.querySelectorAll(\"input[maxlength='1'],input[autocomplete='one-time-code'],input[inputmode='numeric'],input[name*='code'],input[name*='Code']\")).filter(__mhVis);"
         "if(inputs.length===0){var single=__mhFirst(\"input[placeholder*='код'],input[placeholder*='Код']\");if(single)inputs=[single];}"
         "if(inputs.length===0)return 'no-input';"
         "var value=%@;"
         "if(inputs.length>1&&inputs.length>=value.length){for(var i=0;i<value.length;i++){__mhFill(inputs[i],value.charAt(i));}__mhFill(inputs[inputs.length-1],value.charAt(value.length-1));}"
         "else{__mhFill(inputs[0],value);}"
         "if(__mhClick(/войти|подтвердить|продолжить|готово|отправить|далее|sign in|continue|verify/i))return 'clicked';"
         "if(__mhSubmit(inputs[0]))return 'submitted';"
         "return 'filled';})()",
        MHLoginJSHelpers(), MHLoginJSONLiteral(trimmed)];
    [self runScript:script completion:^(NSString *result, NSError *error) {
        if ([result isEqualToString:@"no-input"]) {
            [self emit:MHLoginStageFailed message:@"Поле для кода не найдено. Откройте сайт вручную."];
            return;
        }
        [self pollForDeadline:26.0 awaiting:MHLoginStageDone];
    }];
}

- (void)submitPassword:(NSString *)password {
    if (password.length == 0) {
        [self emit:MHLoginStagePassword message:@"Введите пароль."];
        return;
    }
    [self emit:MHLoginStageLoading message:nil];
    NSString *script = [NSString stringWithFormat:
        @"(function(){%@"
         "var input=__mhFirst(\"input[type='password']\");"
         "if(!input)return 'no-input';"
         "__mhFill(input,%@);"
         "if(__mhClick(/войти|продолжить|отправить|sign in|continue/i))return 'clicked';"
         "if(__mhSubmit(input))return 'submitted';"
         "return 'filled';})()",
        MHLoginJSHelpers(), MHLoginJSONLiteral(password)];
    [self runScript:script completion:^(NSString *result, NSError *error) {
        [self pollForDeadline:26.0 awaiting:MHLoginStageDone];
    }];
}

#pragma mark - Опрос страницы

- (void)pollForDeadline:(NSTimeInterval)seconds awaiting:(MHLoginStage)awaited {
    self.polling = YES;
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
    [self pollWithDeadline:deadline awaiting:awaited attempts:0];
}

- (void)pollWithDeadline:(NSDate *)deadline awaiting:(MHLoginStage)awaited attempts:(NSInteger)attempts {
    if (!self.polling) {
        return;
    }
    if ([deadline timeIntervalSinceNow] <= 0 || attempts > 40) {
        self.polling = NO;
        if ([deadline timeIntervalSinceNow] <= 0) {
            [self emit:MHLoginStageFailed message:@"Магазин не ответил. Попробуйте ещё раз или откройте сайт вручную."];
        }
        return;
    }
    NSString *script = [NSString stringWithFormat:
        @"(function(){%@"
         "var body=__mhText(document.body).slice(0,4000);"
         "var err=__mhFirst(\"[class*='error'],[class*='Error'],[role='alert'],[class*='ErrorText'],[class*='errorText']\");"
         "return JSON.stringify({"
         "url:location.href,"
         "phone:!!__mhFirst(\"input[type='tel'],input[inputmode='tel'],input[name*='phone'],input[placeholder*='телефон']\"),"
         "code:!!__mhFirst(\"input[autocomplete='one-time-code'],input[name*='code'],input[inputmode='numeric'],input[placeholder*='код'],input[placeholder*='Код']\"),"
         "password:!!__mhFirst(\"input[type='password']\"),"
         "captcha:/не робот|smartcaptcha|captcha|подозрительная активность|нет соединения/i.test(body),"
         "logout:/(выйти|мои заказы|личный кабинет|корзина|профиль)/i.test(body),"
         "sent:/код\\s*(отправлен|выслан)|отправили|смс|код подтверждения|введите код/i.test(body),"
         "loggedIn:/(выйти|мои заказы|личный кабинет|корзина|профиль)/i.test(body)&&!/введите номер телефона|код из смс/i.test(body),"
         "error:err?__mhText(err).slice(0,160):''"
         "});})()",
        MHLoginJSHelpers()];
    __weak typeof(self) weakSelf = self;
    [self runScript:script completion:^(NSString *result, NSError *error) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.polling) {
            return;
        }
        NSDictionary *state = nil;
        if (result.length > 0) {
            id object = [NSJSONSerialization JSONObjectWithData:[result dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
            if ([object isKindOfClass:[NSDictionary class]]) {
                state = object;
            }
        }

        if (state) {
            NSString *errorText = state[@"error"];
            if (errorText.length > 0) {
                strongSelf.polling = NO;
                [strongSelf emit:MHLoginStageFailed message:errorText];
                return;
            }
            if ([state[@"captcha"] boolValue]) {
                strongSelf.polling = NO;
                [strongSelf emit:MHLoginStageFailed message:@"Магазин просит подтвердить, что вы не робот. Откройте страницу вручную."];
                return;
            }
            if ([state[@"loggedIn"] boolValue] && ![state[@"phone"] boolValue] && ![state[@"code"] boolValue]) {
                strongSelf.polling = NO;
                [strongSelf emit:MHLoginStageDone message:nil];
                return;
            }
            if (awaited == MHLoginStageCode && ([state[@"code"] boolValue] || [state[@"sent"] boolValue])) {
                strongSelf.polling = NO;
                [strongSelf emit:MHLoginStageCode message:@"Код отправлен. Введите его из СМС."];
                return;
            }
            if (awaited == MHLoginStageCode && [state[@"password"] boolValue]) {
                strongSelf.polling = NO;
                [strongSelf emit:MHLoginStagePassword message:@"Введите пароль от аккаунта."];
                return;
            }
        }

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [strongSelf pollWithDeadline:deadline awaiting:awaited attempts:attempts + 1];
        });
    }];
}

#pragma mark - Помощники

- (void)runScript:(NSString *)script completion:(void (^)(NSString *result, NSError *error))completion {
    void (^run)(void) = ^{
        [self.webView evaluateJavaScript:script completionHandler:^(id result, NSError *error) {
            NSString *text = nil;
            if ([result isKindOfClass:[NSString class]]) {
                text = (NSString *)result;
            } else if (result && result != [NSNull null]) {
                text = [result description];
            }
            completion(text ?: @"", error);
        }];
    };
    if (self.pageLoaded) {
        run();
        return;
    }
    [self emit:MHLoginStageLoading message:nil];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (self.pageLoaded) {
            run();
        } else {
            completion(@"", nil);
        }
    });
}

- (void)emit:(MHLoginStage)stage message:(NSString *)message {
    MHLog(@"login[%@] stage %ld %@", self.store.identifier, (long)stage, message ?: @"");
    if (self.onStage) {
        self.onStage(stage, message);
    }
}

- (NSString *)digitsFromString:(NSString *)string {
    NSMutableString *digits = [NSMutableString string];
    for (NSUInteger index = 0; index < string.length; index++) {
        unichar character = [string characterAtIndex:index];
        if (character >= '0' && character <= '9') {
            [digits appendFormat:@"%C", character];
        }
    }
    return digits;
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    self.pageLoaded = YES;
    if (self.onStage) {
        self.onStage(MHLoginStagePhone, @"Введите номер телефона и нажмите «Получить код».");
    }
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (error.code == NSURLErrorCancelled) {
        return;
    }
    [self emit:MHLoginStageFailed message:@"Страница входа не открылась. Проверьте интернет или откройте сайт вручную."];
}

@end
