#import "MHJavaScript.h"

static NSString *MHLoadScript(NSString *name, NSString *fallback) {
    NSString *path = [[NSBundle mainBundle] pathForResource:name ofType:@"js"];
    if (path.length > 0) {
        NSString *script = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil];
        if (script.length > 0) {
            return script;
        }
    }
    return fallback;
}

NSString *MHJSProductListExtractor(void) {
    return MHLoadScript(@"products", @"(function(){return JSON.stringify({products:[]});})()");
}

NSString *MHJSProductDetailsExtractor(void) {
    return MHLoadScript(@"details", @"(function(){return JSON.stringify({product:{}});})()");
}

NSString *MHJSOrdersExtractor(void) {
    return MHLoadScript(@"orders", @"(function(){return JSON.stringify({orders:[]});})()");
}

NSString *MHJSProfileExtractor(void) {
    return MHLoadScript(@"profile", @"(function(){return JSON.stringify({loggedIn:'0'});})()");
}
