//
//  DYEmaSafetyPatch.xm
//  安全 / 防更新（综合 DYYY「屏蔽抖音检测更新」+ AWeme + AwemeBypassTweak 的完整覆盖）：
//   1) 屏蔽版本检测/更新弹窗（AWEVersionUpdateManager / Alert / Popup / Workflow / Teen / CheckVersionTask / NewVersionAlertUtils）
//   2) 禁止远端配置 / ABTest 热更新下发（AWEABTestManager）
//  开关：dyema.blockUpdate / dyema.blockABTest（默认开，可在设置「安全/防更新」关）
//
#import <UIKit/UIKit.h>

static BOOL DYEmaSysOn(NSString *key) { return [[NSUserDefaults standardUserDefaults] boolForKey:key]; }
static void DYEmaInvokeClose(id cb) { if (cb) { void (^b)(void) = cb; b(); } }

// ===================== 1) 屏蔽版本检测 / 更新 =====================
%hook AWEVersionUpdateManager
- (void)startVersionUpdateWorkflow:(id)arg1 completion:(id)arg2 {
    if (DYEmaSysOn(@"dyema.blockUpdate")) { DYEmaInvokeClose(arg2); return; }
    %orig;
}
- (id)workflow { return DYEmaSysOn(@"dyema.blockUpdate") ? nil : %orig; }
- (id)badgeModule { return DYEmaSysOn(@"dyema.blockUpdate") ? nil : %orig; }
- (BOOL)canShow { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (void)_showUpgradeIfNeeded { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)_showUpgradeModal { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

%hook AWECheckVersionTask
+ (void)execute { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

%hook AWENewVersionAlertUtils
+ (BOOL)appShouldRemindNewVersion { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
%end

%hook AWENewVersionAlertManager
- (BOOL)canShow { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
%end

%hook AWEVersionUpdateAlert
- (BOOL)canShow { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (BOOL)canShowWithUpgradeStatus { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (BOOL)isUpgradeStatusVersionValid { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (BOOL)versionCompareForNeedUpgrade { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (void)showWithCloseCallback:(id)cb { if (DYEmaSysOn(@"dyema.blockUpdate")) { DYEmaInvokeClose(cb); return; } %orig; }
- (void)_showUpgradeModal { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)showDialog { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)requestNewVersion { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

%hook AWEVersionUpdatePopup
- (BOOL)isShowing { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (void)showDialog { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)showInfoPanel { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)p_showDialog { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)p_showInfoPanel { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

%hook AWEVersionUpdateWorkflow
- (void)startVersionUpdateWorkflow:(id)request completion:(id)completion {
    if (DYEmaSysOn(@"dyema.blockUpdate")) { DYEmaInvokeClose(completion); return; }
    %orig;
}
- (void)openAppStore { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (void)showLoadingView { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

%hook AWETeenVersionUpdateManager
- (BOOL)canShow { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (void)showWithCloseCallback:(id)cb { if (DYEmaSysOn(@"dyema.blockUpdate")) { DYEmaInvokeClose(cb); return; } %orig; }
- (void)p_showUpgradeAlert { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
- (BOOL)versionCompareForUpgrade { return DYEmaSysOn(@"dyema.blockUpdate") ? NO : %orig; }
- (void)requestNewVersion { if (DYEmaSysOn(@"dyema.blockUpdate")) return; %orig; }
%end

// ===================== 兜底：拦截“版本过低/强制更新”类弹窗并自动关闭 =====================
%hook UIAlertController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (!DYEmaSysOn(@"dyema.blockUpdate")) return;
    NSString *title = self.title ?: @"";
    NSString *message = self.message ?: @"";
    NSArray *kw = @[@"版本过低", @"强制更新", @"请升级", @"升级到最新", @"发现新版本", @"检测到新版本", @"版本更新"];
    BOOL hit = NO;
    for (NSString *k in kw) {
        if ([title containsString:k] || [message containsString:k]) { hit = YES; break; }
    }
    if (hit) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ [self dismissViewControllerAnimated:YES completion:nil]; });
    }
}
%end

// ===================== 2) 禁止远端配置 / ABTest 热更新下发 =====================
%hook AWEABTestManager
- (void)setAbTestData:(id)data { if (DYEmaSysOn(@"dyema.blockABTest")) return; %orig; }
- (void)incrementalUpdateData:(id)data unchangedKeyList:(id)keyList { if (DYEmaSysOn(@"dyema.blockABTest")) return; %orig; }
- (void)overrideABTestData:(id)data needCleanCache:(BOOL)cleanCache { if (DYEmaSysOn(@"dyema.blockABTest")) return; %orig; }
- (void)_saveABTestData:(id)data { if (DYEmaSysOn(@"dyema.blockABTest")) return; %orig; }
- (void)fetchConfiguration:(id)arg1 { if (DYEmaSysOn(@"dyema.blockABTest")) return; %orig; }
%end
