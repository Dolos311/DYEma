//
//  DYEmaSanitize.xm  —— 净化（参考 DYYY 的实现，全部默认关闭）
//  键：dyema.sanitize.noAds / dyema.sanitize.hideTemplateLabel / dyema.sanitize.hideTeen
//
#import <UIKit/UIKit.h>

static BOOL DYEmaSz(NSString *k) { return [[NSUserDefaults standardUserDefaults] boolForKey:k]; }

// —— 去广告（信息流/搜索广告卡/启动视频广告）——
%hook AWEOriginalAdModel
- (instancetype)init { return DYEmaSz(@"dyema.sanitize.noAds") ? nil : %orig; }
- (instancetype)initWithDictionary:(id)dict error:(NSError **)error { return DYEmaSz(@"dyema.sanitize.noAds") ? nil : %orig; }
%end

%hook AWEGeneralSearchModel
- (instancetype)initWithDictionary:(id)dict error:(NSError **)error {
    id orig = %orig;
    if (DYEmaSz(@"dyema.sanitize.noAds") && orig &&
        [[orig valueForKeyPath:@"commonDynamicPatchModel.is_ad"] integerValue] == 1) return nil;
    return orig;
}
%end

%hook AWEAwesomeSplashFeedCellOldAccessoryView
- (id)ddExtraView { return DYEmaSz(@"dyema.sanitize.noAds") ? NULL : %orig; }
%end

// —— 屏蔽精选 / 模板标签 ——
%hook AWETemplateStaticLabelInfoModel
- (NSArray *)containers { return DYEmaSz(@"dyema.sanitize.hideTemplateLabel") ? @[] : %orig; }
- (void)setContainers:(NSArray *)containers { if (DYEmaSz(@"dyema.sanitize.hideTemplateLabel")) { %orig(@[]); return; } %orig; }
%end

// —— 屏蔽青少年模式弹窗 ——
%hook AWETeenModeAlertView
- (BOOL)show { return DYEmaSz(@"dyema.sanitize.hideTeen") ? NO : %orig; }
%end
%hook AWETeenModeSimpleAlertView
- (BOOL)show { return DYEmaSz(@"dyema.sanitize.hideTeen") ? NO : %orig; }
%end

// —— 移除顶部频道标签（参考 DYYY 的 AWEFeedChannelManager 过滤，按 channelID，覆盖全部频道）——
%hook AWEFeedChannelManager
- (void)reloadChannelWithChannelModels:(id)arg1 currentChannelIDList:(id)arg2 reloadType:(id)arg3 selectedChannelID:(id)arg4 {
    NSArray *models = arg1;
    NSArray *ids = arg2;
    if (![models isKindOfClass:[NSArray class]] || ![ids isKindOfClass:[NSArray class]] || !models.count) { %orig; return; }

    static NSDictionary *map; static dispatch_once_t once; dispatch_once(&once, ^{
        map = @{
            @"homepage_follow":         @"dyema.sanitize.tab.follow",      // 关注
            @"homepage_hot_container":  @"dyema.sanitize.tab.hot",         // 热点/精选
            @"homepage_mall":           @"dyema.sanitize.tab.mall",        // 商城
            @"homepage_nearby":         @"dyema.sanitize.tab.nearby",      // 附近
            @"homepage_groupon":        @"dyema.sanitize.tab.groupon",     // 团购
            @"homepage_tablive":        @"dyema.sanitize.tab.tablive",     // 直播
            @"homepage_hangout":        @"dyema.sanitize.tab.hangout",     // 交友
            @"homepage_familiar":       @"dyema.sanitize.tab.friend",      // 朋友/熟人
            @"homepage_playlet_stream": @"dyema.sanitize.tab.playlet",     // 短剧
            @"homepage_mediumvideo":    @"dyema.sanitize.tab.mediumvideo", // 中视频
            @"homepage_pad_hot":        @"dyema.sanitize.tab.padhot",      // 热点(iPad)
            @"homepage_pad_cinema":     @"dyema.sanitize.tab.padcinema",   // 影视(iPad)
            @"homepage_pad_kids_v2":    @"dyema.sanitize.tab.padkids",     // 儿童(iPad)
            @"homepage_pad_game":       @"dyema.sanitize.tab.padgame",     // 游戏(iPad)
        };
    });

    BOOL anyOn = NO;
    for (NSString *k in map.allValues) { if (DYEmaSz(k)) { anyOn = YES; break; } }
    if (!anyOn) { %orig; return; }

    NSMutableArray *keep = [NSMutableArray array];
    NSMutableArray *newIds = [NSMutableArray arrayWithArray:ids];
    for (id m in models) {
        NSString *cid = nil;
        @try { cid = [m valueForKey:@"channelID"]; } @catch (__unused NSException *e) { cid = nil; }
        NSString *key = [cid isKindOfClass:[NSString class]] ? map[cid] : nil;
        BOOL hide = (key && DYEmaSz(key));
        if (hide) { if (cid) [newIds removeObject:cid]; }
        else { [keep addObject:m]; }
    }
    %orig(keep, newIds, arg3, arg4);
}
%end

