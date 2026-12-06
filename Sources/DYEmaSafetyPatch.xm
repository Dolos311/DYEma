//
//  DYEmaSafetyPatch.xm
//  安全/防更新（参考 DYYY 的 屏蔽版本更新 + 禁止下发配置）：
//   —— 开关由 NSUserDefaults 控制，默认开启，可在设置「安全」里关。
//   1) 屏蔽抖音检测/提示版本更新（AWEVersionUpdateManager）
//   2) 禁止远端配置 / ABTest 热更新下发（AWEABTestManager）
//
#import <UIKit/UIKit.h>

static BOOL DYEmaSysOn(NSString *key) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:key];
}

// —— 1) 屏蔽版本更新检测/提示 ——
%hook AWEVersionUpdateManager

- (void)startVersionUpdateWorkflow:(id)arg1 completion:(id)arg2 {
    if (DYEmaSysOn(@"dyema.blockUpdate")) {
        if (arg2) { void (^cb)(void) = arg2; cb(); }   // 直接回调完成，不起更新流程
        return;
    }
    %orig;
}

- (id)workflow {
    return DYEmaSysOn(@"dyema.blockUpdate") ? nil : %orig;
}

- (id)badgeModule {
    return DYEmaSysOn(@"dyema.blockUpdate") ? nil : %orig;
}

%end

// —— 2) 禁止远端配置 / ABTest 热更新下发 ——
%hook AWEABTestManager

- (void)setAbTestData:(id)data {
    if (DYEmaSysOn(@"dyema.blockABTest")) return;
    %orig;
}
- (void)incrementalUpdateData:(id)data unchangedKeyList:(id)keyList {
    if (DYEmaSysOn(@"dyema.blockABTest")) return;
    %orig;
}
- (void)overrideABTestData:(id)data needCleanCache:(BOOL)cleanCache {
    if (DYEmaSysOn(@"dyema.blockABTest")) return;
    %orig;
}
- (void)_saveABTestData:(id)data {
    if (DYEmaSysOn(@"dyema.blockABTest")) return;
    %orig;
}
- (void)fetchConfiguration:(id)arg1 {
    if (DYEmaSysOn(@"dyema.blockABTest")) return;
    %orig;
}

%end
