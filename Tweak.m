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

+ (void)mostrar:(NSString *)texto {
    UIViewController *vc = [self janela].rootViewController;
    while (vc.presentedViewController) vc = vc.presentedViewController;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Dinheiro no banco"
        message:texto preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [vc presentViewController:a animated:YES completion:nil];
}

// Só LÊ o banco do jogo. Não altera nada.
+ (NSArray *)consulta:(NSString *)sql banco:(sqlite3 *)db {
    NSMutableArray *linhas = [NSMutableArray array];
    sqlite3_stmt *st = NULL;
    if (sqlite3_prepare_v2(db, sql.UTF8String, -1, &st, NULL) != SQLITE_OK) return linhas;
    while (sqlite3_step(st) == SQLITE_ROW) {
        const char *v = (const char *)sqlite3_column_text(st, 0);
        [linhas addObject:v ? @(v) : @"(vazio)"];
    }
    sqlite3_finalize(st);
    return linhas;
}

+ (NSString *)buscar {
    NSString *caminho = [NSHomeDirectory() stringByAppendingPathComponent:@"Documents/SQLite/stagestar.db"];
    sqlite3 *db = NULL;
    if (sqlite3_open_v2(caminho.UTF8String, &db, SQLITE_OPEN_READONLY, NULL) != SQLITE_OK) {
        sqlite3_close(db);
        return @"Não consegui abrir o banco.";
    }
    NSMutableString *r = [NSMutableString string];
    for (NSString *tab in [self consulta:@"SELECT name FROM sqlite_master WHERE type='table'" banco:db]) {
        NSString *sql = [NSString stringWithFormat:@"SELECT name FROM pragma_table_info('%@') WHERE name LIKE '%%money%%' OR name LIKE '%%cash%%' OR name LIKE '%%balance%%' OR name LIKE '%%funds%%'", tab];
        for (NSString *col in [self consulta:sql banco:db]) {
            NSArray *v = [self consulta:[NSString stringWithFormat:@"SELECT \"%@\" FROM \"%@\" LIMIT 5", col, tab] banco:db];
            [r appendFormat:@"%@.%@ = %@\n", tab, col, [v componentsJoinedByString:@", "]];
        }
    }
    sqlite3_close(db);
    return r.length ? r : @"Nenhuma coluna de dinheiro encontrada.";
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
