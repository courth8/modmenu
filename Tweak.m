#import <UIKit/UIKit.h>
#import <sqlite3.h>
__asm__(".linker_option \"-lsqlite3\"");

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

+ (NSString *)caminho:(NSString *)nome {
    return [[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/SQLite"] stringByAppendingPathComponent:nome];
}

+ (void)mostrar:(NSString *)texto {
    UIViewController *vc = [self janela].rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Mod menu" message:texto preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

// Guarda uma cópia do banco original (só na primeira vez)
+ (BOOL)backup:(sqlite3 *)db {
    NSString *destino = [self caminho:@"stagestar-backup.db"];
    if ([NSFileManager.defaultManager fileExistsAtPath:destino]) return YES;
    sqlite3 *copia = NULL;
    BOOL ok = NO;
    if (sqlite3_open(destino.UTF8String, &copia) == SQLITE_OK) {
        sqlite3_backup *b = sqlite3_backup_init(copia, "main", db, "main");
        if (b) {
            ok = sqlite3_backup_step(b, -1) == SQLITE_DONE;
            sqlite3_backup_finish(b);
        }
    }
    sqlite3_close(copia);
    if (!ok) [NSFileManager.defaultManager removeItemAtPath:destino error:nil];
    return ok;
}

+ (NSString *)definirDinheiro:(long long)valor {
    sqlite3 *db = NULL;
    NSString *r = @"Não consegui abrir o banco.";
    if (sqlite3_open_v2([self caminho:@"stagestar.db"].UTF8String, &db, SQLITE_OPEN_READWRITE, NULL) == SQLITE_OK) {
        sqlite3_busy_timeout(db, 3000);
        if (![self backup:db]) {
            r = @"O backup falhou, então não alterei nada.";
        } else {
            NSString *sql = [NSString stringWithFormat:@"UPDATE career_state SET money = %lld", valor];
            r = sqlite3_exec(db, sql.UTF8String, NULL, NULL, NULL) == SQLITE_OK
                ? @"Feito! Feche o jogo por completo e abra de novo."
                : [NSString stringWithFormat:@"Erro: %s", sqlite3_errmsg(db)];
        }
    }
    sqlite3_close(db);
    return r;
}

+ (void)tocar {
    UIViewController *vc = [self janela].rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Dinheiro"
        message:@"Digite o novo valor" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t) {
        t.keyboardType = UIKeyboardTypeNumberPad;
        t.placeholder = @"10000";
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancelar" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Aplicar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        long long valor = a.textFields.firstObject.text.longLongValue;
        if (valor <= 0) return;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC / 2), dispatch_get_main_queue(), ^{
            [self mostrar:[self definirDinheiro:valor]];
        });
    }]];
    [vc presentViewController:a animated:YES completion:nil];
}

@end

__attribute__((constructor))
static void iniciar(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [ModBotao instalar];
    });
}
