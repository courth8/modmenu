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

+ (void)tocar {
    UIViewController *vc = [self janela].rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Mod menu"
        message:@"Funcionou!" preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

@end

__attribute__((constructor))
static void iniciar(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [ModBotao instalar];
    });
}
