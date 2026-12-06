//
//  DYEmaSettingsController.m
//  设置页（v4 重构）：主页面 = 分类卡片；每个分类进入“二级页面”，相关的放一起，干净不杂乱。
//  - 只用 SF Symbols 线性图标，零 emoji
//  - 开关直写 DAIConfig(KVC) / DY778Set；复杂项给“详细”二级入口
//
#import "DYEmaSettingsController.h"
#import "DAIConfig.h"
#import "DAIVideoExtractor.h"
#import "DAIFollowCleaner.h"
#import "DAIWorkInspector.h"
#import "DAIAutoSpark.h"
#import "DAILiveLocalGift.h"
#import "DAIConfirmGuard.h"
#import "DAIVideoMetaLabel.h"
#import "DY778Core.h"
#import "DYESafetyGuard.h"
#import "DYEmaNotice.h"
#import "DYEmaDownloadBridge.h"

typedef NS_ENUM(NSInteger, DRowType) { DRowSwitch = 0, DRowAction };

static NSDictionary *DRow(DRowType type, NSString *title, NSString *sub, NSString *src, NSString *key, NSString *action, NSString *icon) {
    return @{@"type": @(type), @"title": title ?: @"", @"sub": sub ?: @"",
             @"src": src ?: @"", @"key": key ?: @"", @"action": action ?: @"", @"icon": icon ?: @"circle"};
}

static BOOL DYEmaRowValue(NSDictionary *row) {
    NSString *src = row[@"src"]; NSString *key = row[@"key"];
    @try {
        if ([src isEqualToString:@"dai"]) return [[[DAIConfig shared] valueForKey:key] boolValue];
        if ([src isEqualToString:@"dy778"]) return DY778Bool(key);
        if ([src isEqualToString:@"sys"]) return [[NSUserDefaults standardUserDefaults] boolForKey:key];
    } @catch (__unused NSException *e) {}
    return NO;
}

static void DYEmaRowSet(NSDictionary *row, BOOL on) {
    NSString *src = row[@"src"]; NSString *key = row[@"key"];
    @try {
        if ([src isEqualToString:@"dai"]) {
            [[DAIConfig shared] setValue:@(on) forKey:key];
            if (on && [key isEqualToString:@"jokerEnabled"])         [[DAIConfig shared] setValue:@YES forKey:@"hasAcceptedJokerDisclaimer"];
            if (on && [key isEqualToString:@"liveLocalGiftEnabled"]) [[DAIConfig shared] setValue:@YES forKey:@"hasAcceptedLiveGiftDisclaimer"];
            return;
        }
        if ([src isEqualToString:@"dy778"]) {
            DY778Set(key, @(on));
            [[NSNotificationCenter defaultCenter] postNotificationName:DY778PreferencesChangedNotification object:nil];
        }
        if ([src isEqualToString:@"sys"]) { [[NSUserDefaults standardUserDefaults] setBool:on forKey:key]; return; }
    } @catch (__unused NSException *e) {}
}

static UIImage *DYEmaIcon(NSString *name) {
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:16 weight:UIImageSymbolWeightRegular];
        return [UIImage systemImageNamed:name withConfiguration:cfg];
    }
    return nil;
}

#pragma mark - 分类数据

static NSArray *DYEmaCategories(void) {
    return @[
        @{@"title": @"通用", @"sub": @"总开关", @"icon": @"gearshape", @"rows": @[
            DRow(DRowSwitch, @"启用 DYEma", @"总开关", @"dai", @"pluginEnabled", @"", @"power"),
        ]},
        @{@"title": @"安全 / 防更新", @"sub": @"崩溃防护 · 屏蔽更新 · 禁止热更新", @"icon": @"lock.shield", @"rows": @[
            DRow(DRowAction, @"安全模式", @"崩溃防护 / 退出安全模式", @"", @"", @"safemode", @"shield.lefthalf.filled"),
            DRow(DRowSwitch, @"屏蔽版本更新提示", @"抖音版本更新检测", @"sys", @"dyema.blockUpdate", @"", @"app.badge"),
            DRow(DRowSwitch, @"禁止远端配置 / 热更新下发", @"阻断 ABTest 下发（防热更新）", @"sys", @"dyema.blockABTest", @"", @"arrow.triangle.2.circlepath"),
            DRow(DRowAction, @"查看使用须知 / 免责声明", @"免费开源 · 请勿付费购买", @"", @"", @"notice", @"doc.text"),
        ]},
        @{@"title": @"下载与保存", @"sub": @"原生长按面板 · DYYY 内核", @"icon": @"arrow.down.circle", @"rows": @[
            DRow(DRowAction, @"保存当前视频", @"DYYY 无水印内核", @"", @"", @"download", @"arrow.down.circle"),
            DRow(DRowAction, @"查看作品数据", @"播放 / 点赞 / 属地 / 主页", @"", @"", @"workdata", @"chart.bar.doc.horizontal"),
            DRow(DRowSwitch, @"显示发布时间 / IP 属地", @"播放页", @"dai", @"videoMetaLabelEnabled", @"", @"clock"),
        ]},
        @{@"title": @"直播增强", @"sub": @"人数 · 时长 · 刷礼 · 点赞 · 福袋", @"icon": @"dot.radiowaves.left.and.right", @"rows": @[
            DRow(DRowSwitch, @"直播实时人数", @"右上角原生人数", @"dai", @"liveRealtimeViewerCountEnabled", @"", @"person.2"),
            DRow(DRowSwitch, @"直播开播时长", @"直播间浮层", @"dy778", @"liveInfo.duration", @"", @"timer"),
            DRow(DRowSwitch, @"本地刷礼 / 虚拟钻石", @"仅本机、不扣真钻", @"dai", @"liveLocalGiftEnabled", @"", @"gift"),
            DRow(DRowAction, @"设置本地钻石数", @"自定义虚拟余额（仅本机）", @"", @"", @"giftdiamonds", @"slider.horizontal.3"),
            DRow(DRowSwitch, @"直播自动点赞", @"双击开始 / 停止", @"dy778", @"liveLike.enabled", @"", @"hand.thumbsup"),
            DRow(DRowSwitch, @"福袋助手", @"自动参与普通福袋", @"dy778", @"lucky.enabled", @"", @"bag"),
        ]},
        @{@"title": @"主页与内容", @"sub": @"数字 · 伪装 · 火花 · 净化", @"icon": @"person.crop.rectangle", @"rows": @[
            DRow(DRowSwitch, @"主页与作品数字自定义", @"仅本机显示", @"dy778", @"displayStats.enabled", @"", @"number"),
            DRow(DRowSwitch, @"伪装主页", @"仅本机渲染", @"dai", @"jokerEnabled", @"", @"theatermasks"),
            DRow(DRowAction, @"伪装 · 说明 / 效果", @"他人主页「伪装」按钮", @"", @"", @"jokerdetail", @"info.circle"),
            DRow(DRowSwitch, @"聊天火花", @"本机展示", @"dy778", @"spark.enabled", @"", @"flame"),
            DRow(DRowSwitch, @"跳过疑似广告", @"首页推荐流", @"dy778", @"experimental.skipAds", @"", @"eye.slash"),
        ]},
        @{@"title": @"互动与整理", @"sub": @"二次确认 · 清理", @"icon": @"checkmark.circle", @"rows": @[
            DRow(DRowSwitch, @"关注二次确认", @"", @"dai", @"confirmFollowEnabled", @"", @"person.badge.plus"),
            DRow(DRowSwitch, @"点赞二次确认", @"", @"dai", @"confirmLikeEnabled", @"", @"heart"),
            DRow(DRowSwitch, @"收藏二次确认", @"", @"dai", @"confirmCollectEnabled", @"", @"star"),
            DRow(DRowSwitch, @"长按清空列表", @"推荐 / 收藏 / 喜欢", @"dy778", @"listClear.enabled", @"", @"trash"),
            DRow(DRowAction, @"关注清理", @"批量取关已注销 / 停更", @"", @"", @"followclean", @"person.crop.circle.badge.xmark"),
        ]},
        @{@"title": @"净化 / 评论区", @"sub": @"去广告 · 精选标签 · 评论IP筛选(默认关)", @"icon": @"sparkles", @"rows": @[
            DRow(DRowSwitch, @"评论区按 IP 地区筛选", @"仅评论区生效，默认关", @"sys", @"dyema.cif.enabled", @"", @"line.3.horizontal.decrease.circle"),
            DRow(DRowSwitch, @"评论区：黑名单模式", @"命中地区则隐藏（默认白名单）", @"sys", @"dyema.cif.blacklist", @"", @"eye.slash"),
            DRow(DRowSwitch, @"评论区：显示未知地区", @"无 IP 属地时保留", @"sys", @"dyema.cif.showUnknown", @"", @"questionmark.circle"),
            DRow(DRowAction, @"设置筛选地区", @"逗号分隔，如 广东,北京", @"", @"", @"cifregions", @"slider.horizontal.3"),
            DRow(DRowSwitch, @"去除广告", @"信息流 / 搜索 / 启动视频", @"sys", @"dyema.sanitize.noAds", @"", @"nosign"),
            DRow(DRowSwitch, @"屏蔽精选 / 模板标签", @"", @"sys", @"dyema.sanitize.hideTemplateLabel", @"", @"tag.slash"),
            DRow(DRowSwitch, @"屏蔽青少年模式弹窗", @"", @"sys", @"dyema.sanitize.hideTeen", @"", @"person.badge.minus"),
        ]},
        @{@"title": @"移除顶部标签", @"sub": @"按频道移除首页顶部标签（默认关；副标题为频道ID）", @"icon": @"rectangle.3.group", @"rows": @[
            DRow(DRowSwitch, @"关注", @"homepage_follow", @"sys", @"dyema.sanitize.tab.follow", @"", @"person.2"),
            DRow(DRowSwitch, @"热点 / 精选", @"homepage_hot_container", @"sys", @"dyema.sanitize.tab.hot", @"", @"flame"),
            DRow(DRowSwitch, @"商城", @"homepage_mall", @"sys", @"dyema.sanitize.tab.mall", @"", @"cart"),
            DRow(DRowSwitch, @"附近", @"homepage_nearby", @"sys", @"dyema.sanitize.tab.nearby", @"", @"location"),
            DRow(DRowSwitch, @"团购", @"homepage_groupon", @"sys", @"dyema.sanitize.tab.groupon", @"", @"tag"),
            DRow(DRowSwitch, @"直播", @"homepage_tablive", @"sys", @"dyema.sanitize.tab.tablive", @"", @"dot.radiowaves.left.and.right"),
            DRow(DRowSwitch, @"交友", @"homepage_hangout", @"sys", @"dyema.sanitize.tab.hangout", @"", @"bubble.left.and.bubble.right"),
            DRow(DRowSwitch, @"朋友", @"homepage_familiar", @"sys", @"dyema.sanitize.tab.friend", @"", @"person.3"),
            DRow(DRowSwitch, @"短剧", @"homepage_playlet_stream", @"sys", @"dyema.sanitize.tab.playlet", @"", @"film"),
            DRow(DRowSwitch, @"中视频", @"homepage_mediumvideo", @"sys", @"dyema.sanitize.tab.mediumvideo", @"", @"play.rectangle"),
            DRow(DRowSwitch, @"热点 (iPad)", @"homepage_pad_hot", @"sys", @"dyema.sanitize.tab.padhot", @"", @"flame"),
            DRow(DRowSwitch, @"影视 (iPad)", @"homepage_pad_cinema", @"sys", @"dyema.sanitize.tab.padcinema", @"", @"film"),
            DRow(DRowSwitch, @"儿童 (iPad)", @"homepage_pad_kids_v2", @"sys", @"dyema.sanitize.tab.padkids", @"", @"figure.child"),
            DRow(DRowSwitch, @"游戏 (iPad)", @"homepage_pad_game", @"sys", @"dyema.sanitize.tab.padgame", @"", @"gamecontroller"),
        ]},
        @{@"title": @"缓存", @"sub": @"自动清理", @"icon": @"externaldrive", @"rows": @[
            DRow(DRowSwitch, @"启用缓存管理", @"", @"dy778", @"cache.enabled", @"", @"externaldrive"),
            DRow(DRowSwitch, @"打开抖音时自动清理", @"", @"dy778", @"cache.onLaunch", @"", @"arrow.clockwise"),
        ]},
        @{@"title": @"其他", @"sub": @"自动续火花", @"icon": @"bolt", @"rows": @[
            DRow(DRowSwitch, @"自动续火花", @"默认关，开启后前台运行", @"dai", @"autoSparkEnabled", @"", @"bolt"),
        ]},
    ];
}

#pragma mark - 二级页面接口

@interface DYEmaSectionController : UITableViewController
- (instancetype)initWithTitle:(NSString *)title rows:(NSArray *)rows;
@end

#pragma mark - 根页面（分类卡片）

@implementation DYEmaSettingsController

+ (void)presentFromTopViewController {
    UIViewController *top = [DAIVideoExtractor topMostViewController];
    if (!top) return;
    if ([top isKindOfClass:[DYEmaSettingsController class]] ||
        ([top isKindOfClass:[UINavigationController class]] &&
         [((UINavigationController *)top).viewControllers.firstObject isKindOfClass:[DYEmaSettingsController class]])) return;
    DYEmaSettingsController *vc = [[DYEmaSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;   // 全屏，避免 pageSheet 下滑手势导致“一滑就退回”
    [top presentViewController:nav animated:YES completion:nil];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"DYEma";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self action:@selector(close)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 1; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return DYEmaCategories().count; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return @"设置"; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { return @"点分类进入二级页面，相关项集中在一起。"; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *cat = DYEmaCategories()[ip.row];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"cat"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cat"];
    cell.textLabel.text = cat[@"title"];
    cell.detailTextLabel.text = cat[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.imageView.image = DYEmaIcon(cat[@"icon"]);
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    return cell;
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *cat = DYEmaCategories()[ip.row];
    DYEmaSectionController *vc = [[DYEmaSectionController alloc] initWithTitle:cat[@"title"] rows:cat[@"rows"]];
    [self.navigationController pushViewController:vc animated:YES];
}

@end

#pragma mark - 二级页面（某分类的开关/动作）

@implementation DYEmaSectionController {
    NSArray *_rows;
}

- (instancetype)initWithTitle:(NSString *)title rows:(NSArray *)rows {
    if (self = [super initWithStyle:UITableViewStyleInsetGrouped]) {
        self.title = title; _rows = rows ?: @[];
    }
    return self;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 1; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return _rows.count; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = _rows[ip.row];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"row"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"row"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.imageView.image = DYEmaIcon(row[@"icon"]);
    cell.accessoryView = nil; cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if ([row[@"type"] integerValue] == DRowSwitch) {
        UISwitch *sw = [[UISwitch alloc] init];
        sw.tag = ip.row;
        sw.on = DYEmaRowValue(row);
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}

- (void)switchChanged:(UISwitch *)sw {
    if (sw.tag < 0 || sw.tag >= (NSInteger)_rows.count) return;
    DYEmaRowSet(_rows[sw.tag], sw.isOn);
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = _rows[ip.row];
    if ([row[@"type"] integerValue] != DRowAction) return;
    NSString *a = row[@"action"];
    if ([a isEqualToString:@"download"]) {
        [self dismissViewControllerAnimated:YES completion:^{ DYEmaDownloadCurrentVideo(); }];
    } else if ([a isEqualToString:@"workdata"]) {
        [self dismissViewControllerAnimated:YES completion:^{ [DAIWorkInspector presentForCurrentVideo]; }];
    } else if ([a isEqualToString:@"followclean"]) {
        UIViewController *top = [DAIVideoExtractor topMostViewController];
        [self dismissViewControllerAnimated:YES completion:^{ [DAIFollowCleanerViewController presentFromViewController:top]; }];
    } else if ([a isEqualToString:@"sparkdetail"]) {
        [self pushVC:[DAIAutoSpark createSettingsViewController]];
    } else if ([a isEqualToString:@"giftdetail"]) {
        [self pushVC:[DAILiveLocalGift createSettingsViewController]];
    } else if ([a isEqualToString:@"confirmdetail"]) {
        [self pushVC:[DAIConfirmGuard createSettingsViewController]];
    } else if ([a isEqualToString:@"videometadetail"]) {
        [self pushVC:[DAIVideoMetaLabel createSettingsViewController]];
    } else if ([a isEqualToString:@"jokerdetail"]) {
        [self showJokerHelp];
    } else if ([a isEqualToString:@"safemode"]) {
        [self showSafeMode];
    } else if ([a isEqualToString:@"notice"]) {
        [DYEmaNotice presentFrom:self completion:^(BOOL agreed) {}];
    } else if ([a isEqualToString:@"giftdiamonds"]) {
        [self editGiftDiamonds];
    } else if ([a isEqualToString:@"cifregions"]) {
        [self editCIFRegions];
    }
}

- (void)editGiftDiamonds {
    DAIConfig *cfg = [DAIConfig shared];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"本地虚拟钻石"
        message:@"自定义本机显示的钻石余额（仅本机，不扣真钻）" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.keyboardType = UIKeyboardTypeNumberPad;
        tf.text = [NSString stringWithFormat:@"%lld", cfg.liveLocalDiamondConfigured];
    }];
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        long long v = [ac.textFields.firstObject.text longLongValue];
        if (v < 0) v = 0;
        cfg.liveLocalDiamondConfigured = v;
        cfg.liveLocalDiamondCurrent = v;
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)editCIFRegions {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *cur = [d stringForKey:@"dyema.cif.regions"] ?: @"";
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"筛选地区"
        message:@"逗号分隔，如：广东,北京,浙江（白名单默认只留这些；开黑名单则隐藏这些）"
        preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = cur; tf.placeholder = @"广东,北京"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        [d setObject:(ac.textFields.firstObject.text ?: @"") forKey:@"dyema.cif.regions"];
        [d synchronize];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)pushVC:(UIViewController *)vc {
    if (!vc) return;
    if (self.navigationController) [self.navigationController pushViewController:vc animated:YES];
    else [self presentViewController:vc animated:YES completion:nil];
}

- (void)showJokerHelp {
    [[DAIConfig shared] setValue:@YES forKey:@"jokerEnabled"];
    [[DAIConfig shared] setValue:@YES forKey:@"hasAcceptedJokerDisclaimer"];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"伪装主页"
        message:@"已开启。去任意他人主页，点封面右上角「伪装」按钮，即可在本机渲染成对方资料；再次点击或到「我」下拉可恢复。无每日次数限制。"
        preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"知道了" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)showSafeMode {
    BOOL safe = [DYESafetyGuard isSafeMode];
    NSUInteger cnt = [DYESafetyGuard consecutiveCrashCount];
    NSString *state = safe ? @"已进入安全模式（已自动跳过高风险 Hook）" : @"正常";
    NSString *msg = [NSString stringWithFormat:@"状态：%@\n连续失败计数：%lu / 3\n\n说明：连续 3 次启动失败会自动进入安全模式，稳定运行 5 分钟自动清零。", state, (unsigned long)cnt];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"安全模式" message:msg preferredStyle:UIAlertControllerStyleAlert];
    if (safe) [ac addAction:[UIAlertAction actionWithTitle:@"退出安全模式" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *a){ [DYESafetyGuard exitSafeMode]; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

@end
