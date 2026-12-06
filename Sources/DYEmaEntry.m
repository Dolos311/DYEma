//
//  DYEmaEntry.m
//  DYEma —— 由 DYYY / DY778 / DouyinAIHelper 三项目合并的抖音增强插件
//
//  设计原则：只激活「我们选中」的功能模块，其余模块不调用其 Install 入口即保持静默。
//  - DAI*  模块来自 DouyinAIHelper（基底）
//  - DY778* 模块来自 DY778（移植的直播/整理/缓存等模块）
//
#import <UIKit/UIKit.h>
#import "DYESafetyGuard.h"
#import "DY778Core.h"

// —— DAI（DouyinAIHelper 基底）选中模块 ——
#import "DAIConfig.h"
#import "DAISettingsInjector.h"
#import "DAIJokerProfile.h"
#import "DAIVideoMetaLabel.h"
#import "DAIConfirmGuard.h"
#import "DAILongPressInjector.h"
#import "DAILiveLocalGift.h"
#import "DAIAutoSpark.h"
#import "DAIVideoExtractor.h"
#import "DAIFloatingButton.h"
#import "DAINoticeView.h"

// —— 从 DY778 移植的选中模块安装入口（仅这些会被激活）——
extern void DY778InstallLiveInfoHooks(void);     // 直播实时人数 / 开播时长
extern void DY778InstallLiveLikeHooks(void);      // 直播自动点赞
extern void DY778InstallLuckyBagHooks(void);      // 福袋助手
extern void DY778InstallDisplayStats(void);       // 主页与作品数字自定义
extern void DY778InstallSpark(void);              // 聊天火花
extern void DY778InstallListClear(void);          // 列表清理
extern void DY778InstallFeedFilterHooks(void);    // 跳过疑似广告 / 首页过滤
extern void DY778InstallCacheCleanerHooks(void);  // 缓存管理（含开机自动清理）

// 说明：DY778 的「消息防撤回 / 编辑历史 / 特别关注 / 星牌 / 播放增强」等未选中模块
//      在本工程中仅编译（保证符号完整），安装入口一律不调用，因此不会生效。

static BOOL DYEmaDidInstall = NO;

static BOOL DYEmaIsTargetProcess(void) {
    NSBundle *bundle = NSBundle.mainBundle;
    if ([bundle.bundlePath.pathExtension isEqualToString:@"appex"]) return NO;
    if ([bundle objectForInfoDictionaryKey:@"NSExtension"]) return NO;
    NSString *bid = bundle.bundleIdentifier;
    if ([bid isEqualToString:@"com.ss.iphone.ugc.Aweme"] ||
        [bid isEqualToString:@"com.ss.iphone.ugc.aweme.lite"]) return YES;
    NSString *exe = bundle.executablePath.lastPathComponent;
    return [exe isEqualToString:@"Aweme"] || [exe isEqualToString:@"AwemeHM"];
}

// 首次启动种子化默认值：开箱即用 + 伪装/刷礼免责直接放行（简化交互，去掉冗长确认门禁）
static void DYEmaSeedDefaults(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d boolForKey:@"dyema.seeded"]) return;
    DAIConfig *cfg = [DAIConfig shared];
    cfg.pluginEnabled = YES;                 // 默认开启（我们的插件）
    cfg.hasAcceptedNotice = YES;             // 跳过首启冗长公告
    cfg.hasAcceptedJokerDisclaimer = YES;    // 伪装（小丑）直接可用
    cfg.hasAcceptedLiveGiftDisclaimer = YES; // 本地刷礼直接可用
    // 打开抖音自动清理缓存
    NSUserDefaults *dd = DY778Preferences();
    if (![dd objectForKey:@"dyema.cacheSeeded"]) {
        DY778Set(@"cache.enabled", @YES);
        DY778Set(@"cache.onLaunch", @YES);
        DY778Set(@"dyema.cacheSeeded", @YES);
    }
    [d setBool:YES forKey:@"dyema.seeded"];
    [d synchronize];
}

// 安装选中模块：核心稳定模块始终装；实验性/高风险模块在“安全模式”下跳过。
// 每个安装都被 DYESafeRun 包住（@try/@catch），单个模块崩不会拖死 App。
static void DYEmaInstallModules(void) {
    BOOL safe = [DYESafetyGuard isSafeMode];

    // ===== 核心稳定（安全模式下也保留）=====
    DYESafeRun(@"DAI.SettingsInjector", ^{ [DAISettingsInjector install]; });     // 统一设置入口
    DYESafeRun(@"DAI.JokerProfile",     ^{ [DAIJokerProfile install]; });         // 伪装主页（点头像→点图标）
    DYESafeRun(@"DAI.VideoMetaLabel",   ^{ [DAIVideoMetaLabel install]; });       // 发布时间 / IP 属地
    DYESafeRun(@"DAI.ConfirmGuard",     ^{ [DAIConfirmGuard installIfNeeded]; }); // 防误触 + 直播实时人数
    DYESafeRun(@"DAI.LongPress",        ^{ [DAILongPressInjector install]; });    // 长按菜单（下载/作品数据/识曲）
    DYESafeRun(@"DAI.LiveLocalGift",    ^{ [DAILiveLocalGift installIfEnabled]; });// 本地刷礼 / 财富等级
    DYESafeRun(@"DY778.Core",           ^{ DY778InstallCoreHooks(); });
    DYESafeRun(@"DY778.LiveInfo",       ^{ DY778InstallLiveInfoHooks(); });        // 实时人数 / 开播时长
    DYESafeRun(@"DY778.ListClear",      ^{ DY778InstallListClear(); });            // 列表清理
    DYESafeRun(@"DY778.Cache",          ^{ DY778InstallCacheCleanerHooks(); });    // 缓存管理 + 开机自动清理

    // ===== 实验性 / 高风险（安全模式下跳过）=====
    if (!safe) {
        DYESafeRun(@"DY778.LiveLike",   ^{ DY778InstallLiveLikeHooks(); });        // 直播自动点赞
        DYESafeRun(@"DY778.LuckyBag",   ^{ DY778InstallLuckyBagHooks(); });        // 福袋助手
        DYESafeRun(@"DY778.DisplayStats",^{ DY778InstallDisplayStats(); });        // 数字自定义
        DYESafeRun(@"DY778.Spark",      ^{ DY778InstallSpark(); });                // 聊天火花
        DYESafeRun(@"DY778.FeedFilter", ^{ DY778InstallFeedFilterHooks(); });      // 跳过疑似广告
    } else {
        NSLog(@"[DYEma][Safety] 安全模式启用：跳过高风险 Hook（自动点赞/福袋/数字/火花/跳过广告）");
    }
}

__attribute__((constructor)) static void DYEmaStart(void) {
    @autoreleasepool {
        if (!DYEmaIsTargetProcess()) return;

        // 崩溃防护 / 安全模式：务必最先安装
        [DYESafetyGuard install];

        // 注册 DY778 默认值 + 种子化默认配置（主线程外也可安全执行）
        DY778RegisterDefaults();
        DYEmaSeedDefaults();

        dispatch_async(dispatch_get_main_queue(), ^{
            if (DYEmaDidInstall) return;
            DYEmaDidInstall = YES;

            DYEmaInstallModules();
            // 抖音冷启动时部分类较晚就绪，延迟多次补装（幂等）
            for (NSNumber *delay in @[@1, @3, @10]) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ DYEmaInstallModules(); });
            }

            // 回到前台：同步悬浮球 / 首启通知 / 自动续火花
            [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                              object:nil
                                                               queue:[NSOperationQueue mainQueue]
                                                          usingBlock:^(__unused NSNotification *note) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{
                    DYEmaInstallModules();
                    UIWindow *win = [DAIVideoExtractor activeKeyWindow];
                    if (!win) return;
                    [DAIFloatingButton syncVisibilityWithConfig];
                    [DAINoticeView showFirstLaunchNoticeIfNeededInWindow:win];
                    if ([DAIConfig shared].autoSparkEnabled) [DAIAutoSpark checkOnAppActive];   // 精简：仅开启后前台才运行
                });
            }];
        });
    }
}
