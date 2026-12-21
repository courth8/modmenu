#import <UIKit/UIKit.h>

@interface ModBotao : NSObject
@end

@implementation ModBotao

+ (UIWindow *)janela {
    for (UIScene *s in UIApplication.sharedApplication.connectedScenes) {
        if (![s isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *w in ((UIWindowScene *)s).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return nil;
}

+ (void)instalar {
    UIWindow *w = [self janela];
    if (!w) {   // o jogo ainda não abriu a tela: tenta de novo
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            [self instalar];
        });
        return;
    }
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = CGRectMake(20, 100, 60, 60);
    b.backgroundColor = UIColor.systemBlueColor;
    b.layer.cornerRadius = 30;
    [b setTitle:@"MOD" forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [b addTarget:self action:@selector(tocar) forControlEvents:UIControlEventTouchUpInside];
    [w addSubview:b];
}

+ (void)mostrar:(NSString *)texto {
    UIViewController *vc = [self janela].rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Busca do 250"
        message:texto preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

// Só LÊ os arquivos do jogo. Não altera nem envia nada.
+ (NSString *)buscar {
    NSString *raiz = NSHomeDirectory();
    NSMutableArray *fortes = [NSMutableArray array], *fracos = [NSMutableArray array];
    NSRegularExpression *num = [NSRegularExpression regularExpressionWithPattern:@"(?<![0-9.])250(?![0-9])" options:0 error:nil];
    NSRegularExpression *nome = [NSRegularExpression regularExpressionWithPattern:@"money|cash|balance|funds|dinheiro" options:NSRegularExpressionCaseInsensitive error:nil];
    NSDirectoryEnumerator *e = [NSFileManager.defaultManager enumeratorAtPath:raiz];
    for (NSString *p in e) {
        @autoreleasepool {
            if (![e.fileAttributes.fileType isEqual:NSFileTypeRegular] || e.fileAttributes.fileSize > 20000000) continue;
            NSData *d = [NSData dataWithContentsOfFile:[raiz stringByAppendingPathComponent:p]];
            if (!d.length) continue;
            NSString *t = nil;
            if (d.length > 6 && memcmp(d.bytes, "bplist", 6) == 0)
                t = [[NSPropertyListSerialization propertyListWithData:d options:0 format:nil error:nil] description];
            if (!t) t = [[NSString alloc] initWithData:d encoding:NSISOLatin1StringEncoding];
            t = [t stringByReplacingOccurrencesOfString:@"\0" withString:@""];  // texto UTF-16
            NSString *fraca = nil;
            for (NSTextCheckingResult *m in [num matchesInString:t options:0 range:NSMakeRange(0, t.length)]) {
                NSUInteger ini = m.range.location > 40 ? m.range.location - 40 : 0;
                NSString *trecho = [t substringWithRange:NSMakeRange(ini, MIN((NSUInteger)60, t.length - ini))];
                BOOL forte = [nome firstMatchInString:trecho options:0 range:NSMakeRange(0, trecho.length)] != nil;
                NSString *linha = [NSString stringWithFormat:@"%@\n…%@…", p, trecho];
                if (forte) { [fortes addObject:linha]; break; }
                if (!fraca) fraca = linha;
            }
            if (fraca && fracos.count < 6 && (!fortes.count || ![fortes.lastObject hasPrefix:p])) [fracos addObject:fraca];
        }
    }
    [fortes addObjectsFromArray:fracos];
    if (!fortes.count) return @"Nada encontrado.";
    return [[fortes subarrayWithRange:NSMakeRange(0, MIN((NSUInteger)6, fortes.count))] componentsJoinedByString:@"\n\n"];
}

+ (void)tocar {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSString *r = [self buscar];
        dispatch_async(dispatch_get_main_queue(), ^{ [self mostrar:r]; });
    });
}

@end

__attribute__((constructor))
static void iniciar(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [ModBotao instalar];
    });
}
