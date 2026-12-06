//
//  DYESafetyGuard.m
//
#import "DYESafetyGuard.h"

static NSString *const kDYESGCountKey = @"dyema.crashCount";
static NSString *const kDYESGSafeKey  = @"dyema.safeMode";
static NSString *const kDYESGLastKey  = @"dyema.lastCrash";

// NSSetUncaughtExceptionHandler 只接受 C 函数指针（不能传 block）
static void DYESGUncaughtExceptionHandler(NSException *e) {
    NSString *desc = [NSString stringWithFormat:@"%@: %@", e.name ?: @"Exception", e.reason ?: @""];
    [[NSUserDefaults standardUserDefaults] setObject:desc forKey:kDYESGLastKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
    NSInteger c = [[NSUserDefaults standardUserDefaults] integerForKey:kDYESGCountKey];
    NSLog(@"[DYEma][Safety] uncaught exception: %@ (launchCount=%ld)", desc, (long)c);
}

@implementation DYESafetyGuard

+ (void)install {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];

    // 上一次运行是否稳定收尾；未稳定收尾（崩溃/被杀）则计数已在下面累加
    NSInteger count = [d integerForKey:kDYESGCountKey];
    count += 1;
    [d setInteger:count forKey:kDYESGCountKey];
    BOOL safe = count >= 3;
    [d setBool:safe forKey:kDYESGSafeKey];
    [d synchronize];

    // 未捕获异常：记录描述（不吞异常，交给系统）
    NSSetUncaughtExceptionHandler(DYESGUncaughtExceptionHandler);

    // 稳定 5 分钟 → 清零计数、退出安全模式
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(300 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        NSUserDefaults *dd = [NSUserDefaults standardUserDefaults];
        [dd setInteger:0 forKey:kDYESGCountKey];
        [dd setBool:NO forKey:kDYESGSafeKey];
        [dd synchronize];
        NSLog(@"[DYEma][Safety] stable 5min → reset crash counter, safe mode off");
    });

    NSLog(@"[DYEma][Safety] launchCount=%ld safeMode=%@", (long)count, safe ? @"ON" : @"OFF");
}

+ (BOOL)isSafeMode { return [[NSUserDefaults standardUserDefaults] boolForKey:kDYESGSafeKey]; }
+ (NSUInteger)consecutiveCrashCount { return (NSUInteger)[[NSUserDefaults standardUserDefaults] integerForKey:kDYESGCountKey]; }
+ (void)exitSafeMode {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setInteger:0 forKey:kDYESGCountKey];
    [d setBool:NO forKey:kDYESGSafeKey];
    [d synchronize];
}
+ (nullable NSString *)lastCrashDescription {
    return [[NSUserDefaults standardUserDefaults] objectForKey:kDYESGLastKey];
}

@end

void DYESafeRun(NSString *name, dispatch_block_t block) {
    if (!block) return;
    @try {
        block();
    } @catch (NSException *e) {
        NSLog(@"[DYEma][Safety] install '%@' failed: %@: %@", name, e.name, e.reason);
    }
}
