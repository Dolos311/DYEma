//
//  DYEmaSettingsController.m  （v7 全量重写，参考 DYYY 的分区/排序）
//  主页面直接分区（无“通用二级页”）：总开关在最上、安全在最后；相关项集中；密集项进二级页。
//  纯自绘原生分组列表，SF Symbols 图标，零 emoji、无黄色。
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
            return;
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

#pragma mark - 二级页 rows

static NSArray *DYEmaCommentRows(void) {
    return @[
        DRow(DRowSwitch, @"启用评论区 IP 筛选", @"仅评论区生效", @"sys", @"dyema.cif.enabled", @"", @"line.3.horizontal.decrease.circle"),
        DRow(DRowSwitch, @"黑名单模式", @"命中地区则隐藏（默认白名单）", @"sys", @"dyema.cif.blacklist", @"", @"eye.slash"),
        DRow(DRowSwitch, @"显示未知地区", @"无 IP 属地时保留", @"sys", @"dyema.cif.showUnknown", @"", @"questionmark.circle"),
        DRow(DRowAction, @"设置筛选地区", @"逗号分隔，如 广东,北京", @"", @"", @"cifregions", @"slider.horizontal.3"),
    ];
}
static NSArray *DYEmaTabRows(void) {
    return @[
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
    ];
}

#pragma mark - 根页面分区（按 DYYY 风格排序：总开关→下载保存→直播→伪装→净化→续火花→防误触→缓存→安全）

static NSArray *DYEmaRootSections(void) {
    return @[
        @{@"title": @"", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"启用 DYEma", @"总开关（关闭后所有功能不生效）", @"dai", @"pluginEnabled", @"", @"power"),
        ]},
        @{@"title": @"下载与保存", @"footer": @"长按作品在原生菜单直接显示所选保存项；保存走 DYYY 无水印内核。", @"rows": @[
            DRow(DRowSwitch, @"保存视频", @"长按面板显示", @"sys", @"dyema.save.video", @"", @"arrow.down.circle"),
            DRow(DRowSwitch, @"保存原图 / 图片", @"长按面板显示", @"sys", @"dyema.save.image", @"", @"photo"),
            DRow(DRowSwitch, @"保存原声", @"长按面板显示", @"sys", @"dyema.save.audio", @"", @"music.note"),
            DRow(DRowSwitch, @"保存封面", @"长按面板显示", @"sys", @"dyema.save.cover", @"", @"photo.on.rectangle"),
            DRow(DRowSwitch, @"保存头像", @"长按面板显示", @"sys", @"dyema.save.avatar", @"", @"person.crop.circle"),
            DRow(DRowSwitch, @"显示发布时间 / IP 属地", @"播放页展示（本机）", @"dai", @"videoMetaLabelEnabled", @"", @"clock"),
        ]},
        @{@"title": @"直播增强", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"直播实时人数", @"右上角原生人数（只读）", @"dai", @"liveRealtimeViewerCountEnabled", @"", @"person.2"),
            DRow(DRowSwitch, @"本地刷礼（虚拟）", @"仅本机、不扣真钻", @"dai", @"liveLocalGiftEnabled", @"", @"gift"),
            DRow(DRowAction, @"设置本地钻石数", @"自定义虚拟余额（仅本机）", @"", @"", @"giftdiamonds", @"number"),
            DRow(DRowSwitch, @"福袋助手", @"自动参与普通福袋", @"dy778", @"lucky.enabled", @"", @"bag"),
        ]},
        @{@"title": @"主页伪装", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"伪装主页", @"他人主页封面「伪装」按钮，本机渲染", @"dai", @"jokerEnabled", @"", @"theatermasks"),
        ]},
        @{@"title": @"净化", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"去除广告", @"信息流 / 搜索 / 启动视频", @"sys", @"dyema.sanitize.noAds", @"", @"nosign"),
            DRow(DRowAction, @"评论区 IP 筛选", @"按 IP 属地白/黑名单", @"", @"", @"page_comment", @"line.3.horizontal.decrease.circle"),
            DRow(DRowAction, @"移除顶部标签", @"关注/商城/短剧/直播…", @"", @"", @"page_tabs", @"rectangle.3.group"),
        ]},
        @{@"title": @"自动续火花", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"自动续火花", @"默认关，开启后前台运行", @"dai", @"autoSparkEnabled", @"", @"bolt"),
            DRow(DRowAction, @"选择好友 / 时段", @"选择互关好友、测试发送", @"", @"", @"sparkdetail", @"person.2"),
        ]},
        @{@"title": @"防误触（二次确认）", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"关注二次确认", @"", @"dai", @"confirmFollowEnabled", @"", @"person.badge.plus"),
            DRow(DRowSwitch, @"点赞二次确认", @"", @"dai", @"confirmLikeEnabled", @"", @"heart"),
            DRow(DRowSwitch, @"收藏二次确认", @"", @"dai", @"confirmCollectEnabled", @"", @"star"),
        ]},
        @{@"title": @"缓存", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"启用缓存清理", @"真实清理 App 缓存", @"dy778", @"cache.enabled", @"", @"externaldrive"),
            DRow(DRowSwitch, @"打开抖音时自动清理", @"", @"dy778", @"cache.onLaunch", @"", @"arrow.clockwise"),
        ]},
        @{@"title": @"安全", @"footer": @"", @"rows": @[
            DRow(DRowAction, @"安全模式", @"崩溃防护 / 退出安全模式", @"", @"", @"safemode", @"shield.lefthalf.filled"),
            DRow(DRowSwitch, @"屏蔽版本更新", @"抖音版本更新检测", @"sys", @"dyema.blockUpdate", @"", @"app.badge"),
            DRow(DRowSwitch, @"禁止热更新下发", @"阻断 ABTest 下发", @"sys", @"dyema.blockABTest", @"", @"arrow.triangle.2.circlepath"),
            DRow(DRowAction, @"使用须知 / 免责声明", @"免费开源 · 请勿付费购买", @"", @"", @"notice", @"doc.text"),
            DRow(DRowAction, @"关于 / 致谢", @"版本 · 借用开源项目与作者", @"", @"", @"about", @"info.circle"),
        ]},
    ];
}

#pragma mark - 二级页控制器

@interface DYEmaSectionController : UITableViewController
- (instancetype)initWithTitle:(NSString *)title rows:(NSArray *)rows;
@end

@interface DYEmaSparkController : UITableViewController
@end

@interface DYEmaAboutController : UITableViewController
@end

#pragma mark - 根页面

@implementation DYEmaSettingsController

+ (void)presentFromTopViewController {
    UIViewController *top = [DAIVideoExtractor topMostViewController];
    if (!top) return;
    if ([top isKindOfClass:[DYEmaSettingsController class]] ||
        ([top isKindOfClass:[UINavigationController class]] &&
         [((UINavigationController *)top).viewControllers.firstObject isKindOfClass:[DYEmaSettingsController class]])) return;
    DYEmaSettingsController *vc = [[DYEmaSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFullScreen;   // 全屏，防“一滑就退”
    [top presentViewController:nav animated:YES completion:nil];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"DYEma";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(close)];
}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return DYEmaRootSections().count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [DYEmaRootSections()[s][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { NSString *t = DYEmaRootSections()[s][@"title"]; return t.length ? t : nil; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { NSString *f = DYEmaRootSections()[s][@"footer"]; return f.length ? f : nil; }

- (NSDictionary *)rowAt:(NSIndexPath *)ip { return DYEmaRootSections()[ip.section][@"rows"][ip.row]; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = [self rowAt:ip];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"c"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"c"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.imageView.image = DYEmaIcon(row[@"icon"]);
    cell.accessoryView = nil; cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if ([row[@"type"] integerValue] == DRowSwitch) {
        UISwitch *sw = [[UISwitch alloc] init];
        sw.tag = ip.section * 1000 + ip.row;
        sw.on = DYEmaRowValue(row);
        [sw addTarget:self action:@selector(swChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw; cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}
- (void)swChanged:(UISwitch *)sw {
    NSInteger s = sw.tag / 1000, r = sw.tag % 1000;
    DYEmaRowSet([self rowAt:[NSIndexPath indexPathForRow:r inSection:s]], sw.isOn);
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = [self rowAt:ip];
    if ([row[@"type"] integerValue] != DRowAction) return;
    NSString *a = row[@"action"];
    if ([a isEqualToString:@"giftdiamonds"])       { [self editGiftDiamonds]; }
    else if ([a isEqualToString:@"page_comment"])  { [self pushTitle:@"评论区 IP 筛选" rows:DYEmaCommentRows()]; }
    else if ([a isEqualToString:@"page_tabs"])     { [self pushTitle:@"移除顶部标签" rows:DYEmaTabRows()]; }
    else if ([a isEqualToString:@"sparkdetail"])   { [self.navigationController pushViewController:[[DYEmaSparkController alloc] initWithStyle:UITableViewStyleInsetGrouped] animated:YES]; }
    else if ([a isEqualToString:@"safemode"])      { [self showSafeMode]; }
    else if ([a isEqualToString:@"notice"])        { [DYEmaNotice presentFrom:self completion:^(BOOL agreed) {}]; }
    else if ([a isEqualToString:@"about"])         { [self.navigationController pushViewController:[[DYEmaAboutController alloc] initWithStyle:UITableViewStyleInsetGrouped] animated:YES]; }
}
- (void)pushTitle:(NSString *)title rows:(NSArray *)rows {
    DYEmaSectionController *vc = [[DYEmaSectionController alloc] initWithTitle:title rows:rows];
    [self.navigationController pushViewController:vc animated:YES];
}
- (void)pushVC:(UIViewController *)vc {
    if (!vc) return;
    if (self.navigationController) [self.navigationController pushViewController:vc animated:YES];
    else [self presentViewController:vc animated:YES completion:nil];
}
- (void)editGiftDiamonds {
    DAIConfig *cfg = [DAIConfig shared];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"本地虚拟钻石" message:@"自定义本机显示的钻石余额（仅本机，不扣真钻）" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.keyboardType = UIKeyboardTypeNumberPad; tf.text = [NSString stringWithFormat:@"%lld", cfg.liveLocalDiamondConfigured]; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        long long v = [ac.textFields.firstObject.text longLongValue]; if (v < 0) v = 0;
        cfg.liveLocalDiamondConfigured = v; cfg.liveLocalDiamondCurrent = v;
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)showSafeMode {
    BOOL safe = [DYESafetyGuard isSafeMode];
    NSUInteger cnt = [DYESafetyGuard consecutiveCrashCount];
    NSString *msg = [NSString stringWithFormat:@"状态：%@\n连续失败计数：%lu / 3\n\n连续 3 次启动失败会自动进入安全模式，稳定 5 分钟自动清零。", safe ? @"安全模式" : @"正常", (unsigned long)cnt];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"安全模式" message:msg preferredStyle:UIAlertControllerStyleAlert];
    if (safe) [ac addAction:[UIAlertAction actionWithTitle:@"退出安全模式" style:UIAlertActionStyleDestructive handler:^(__unused UIAlertAction *a){ [DYESafetyGuard exitSafeMode]; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"关闭" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

#pragma mark - 二级页实现（开关/动作）

@implementation DYEmaSectionController {
    NSArray *_rows;
}
- (instancetype)initWithTitle:(NSString *)title rows:(NSArray *)rows {
    if (self = [super initWithStyle:UITableViewStyleInsetGrouped]) { self.title = title; _rows = rows ?: @[]; }
    return self;
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return 1; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return _rows.count; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = _rows[ip.row];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"r"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"r"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.imageView.image = DYEmaIcon(row[@"icon"]);
    cell.accessoryView = nil; cell.accessoryType = UITableViewCellAccessoryNone;
    if ([row[@"type"] integerValue] == DRowSwitch) {
        UISwitch *sw = [[UISwitch alloc] init]; sw.tag = ip.row; sw.on = DYEmaRowValue(row);
        [sw addTarget:self action:@selector(swChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw; cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}
- (void)swChanged:(UISwitch *)sw { if (sw.tag >= 0 && sw.tag < (NSInteger)_rows.count) DYEmaRowSet(_rows[sw.tag], sw.isOn); }
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = _rows[ip.row];
    if ([row[@"type"] integerValue] != DRowAction) return;
    if ([row[@"action"] isEqualToString:@"cifregions"]) [self editCIFRegions];
}
- (void)editCIFRegions {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSString *cur = [d stringForKey:@"dyema.cif.regions"] ?: @"";
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"筛选地区" message:@"逗号分隔，如：广东,北京（白名单只留这些；开黑名单则隐藏这些）" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = cur; tf.placeholder = @"广东,北京"; }];
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        [d setObject:(ac.textFields.firstObject.text ?: @"") forKey:@"dyema.cif.regions"]; [d synchronize];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

#pragma mark - 自动续火花（自研简洁中性页面）

@implementation DYEmaSparkController

- (void)viewDidLoad { [super viewDidLoad]; self.title = @"自动续火花"; }

- (NSString *)hm:(NSInteger)m { if (m < 0) m = 0; if (m > 1439) m = 1439; return [NSString stringWithFormat:@"%02ld:%02ld", (long)(m / 60), (long)(m % 60)]; }

- (NSArray *)sections {
    DAIConfig *c = [DAIConfig shared];
    return @[
        @{@"title": @"", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"自动续火花", @"默认关，开启后前台运行", @"dai", @"autoSparkEnabled", @"", @"bolt"),
        ]},
        @{@"title": @"发送时段", @"footer": @"仅在该时段内发送；关闭则全天可发。", @"rows": @[
            DRow(DRowSwitch, @"仅时段内发送", @"", @"dai", @"autoSparkTimeWindowEnabled", @"", @"clock"),
            DRow(DRowAction, @"开始时间", [self hm:c.autoSparkStartMinute], @"", @"", @"sparkstart", @"play.circle"),
            DRow(DRowAction, @"结束时间", [self hm:c.autoSparkEndMinute], @"", @"", @"sparkend", @"stop.circle"),
        ]},
        @{@"title": @"文案", @"footer": @"", @"rows": @[
            DRow(DRowAction, @"续火花文案", (c.autoSparkMessageText.length ? c.autoSparkMessageText : @"（默认文案）"), @"", @"", @"sparktext", @"text.bubble"),
        ]},
        @{@"title": @"好友", @"footer": @"扫描并勾选互关好友（本机记住）。", @"rows": @[
            DRow(DRowAction, @"扫描 / 选择互关好友", @"点此打开选择", @"", @"", @"sparkpick", @"person.2"),
        ]},
        @{@"title": @"", @"footer": @"", @"rows": @[
            DRow(DRowAction, @"立即扫描并发送", @"按当前配置执行一次", @"", @"", @"sparkrun", @"paperplane"),
        ]},
    ];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { NSString *t = self.sections[s][@"title"]; return t.length ? t : nil; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { NSString *f = self.sections[s][@"footer"]; return f.length ? f : nil; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = self.sections[ip.section][@"rows"][ip.row];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"s"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"s"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.imageView.image = DYEmaIcon(row[@"icon"]);
    cell.accessoryView = nil; cell.accessoryType = UITableViewCellAccessoryNone;
    if ([row[@"type"] integerValue] == DRowSwitch) {
        UISwitch *sw = [[UISwitch alloc] init]; sw.tag = ip.section * 1000 + ip.row; sw.on = DYEmaRowValue(row);
        [sw addTarget:self action:@selector(swChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw; cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else { cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator; }
    return cell;
}
- (void)swChanged:(UISwitch *)sw { NSInteger s = sw.tag / 1000, r = sw.tag % 1000; DYEmaRowSet(self.sections[s][@"rows"][r], sw.isOn); }
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = self.sections[ip.section][@"rows"][ip.row];
    if ([row[@"type"] integerValue] != DRowAction) return;
    NSString *a = row[@"action"];
    if ([a isEqualToString:@"sparkstart"])       [self editTime:YES];
    else if ([a isEqualToString:@"sparkend"])    [self editTime:NO];
    else if ([a isEqualToString:@"sparktext"])   [self editText];
    else if ([a isEqualToString:@"sparkpick"])   { UIViewController *vc = [DAIAutoSpark createSettingsViewController]; if (vc) [self.navigationController pushViewController:vc animated:YES]; }
    else if ([a isEqualToString:@"sparkrun"])    { [DAIAutoSpark checkAndSendNowForce:YES]; }
}
- (void)editTime:(BOOL)isStart {
    DAIConfig *c = [DAIConfig shared];
    NSInteger cur = isStart ? c.autoSparkStartMinute : c.autoSparkEndMinute;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:(isStart ? @"开始时间" : @"结束时间") message:@"24 小时制 HH:MM，如 08:00" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.keyboardType = UIKeyboardTypeNumbersAndPunctuation; tf.text = [self hm:cur]; }];
    __weak typeof(self) weakSelf = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        NSString *s = ac.textFields.firstObject.text ?: @"";
        NSArray *p = [s componentsSeparatedByString:@":"];
        NSInteger h = p.count > 0 ? [p[0] integerValue] : 0;
        NSInteger m = p.count > 1 ? [p[1] integerValue] : 0;
        if (h < 0) h = 0; if (h > 23) h = 23; if (m < 0) m = 0; if (m > 59) m = 59;
        if (isStart) c.autoSparkStartMinute = h * 60 + m; else c.autoSparkEndMinute = h * 60 + m;
        [weakSelf.tableView reloadData];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
- (void)editText {
    DAIConfig *c = [DAIConfig shared];
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"续火花文案" message:@"发送给好友的文字" preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.text = c.autoSparkMessageText ?: @""; }];
    __weak typeof(self) weakSelf = self;
    [ac addAction:[UIAlertAction actionWithTitle:@"保存" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        c.autoSparkMessageText = ac.textFields.firstObject.text ?: @"";
        [weakSelf.tableView reloadData];
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}
@end

#pragma mark - 关于 / 致谢

@implementation DYEmaAboutController

- (void)viewDidLoad { [super viewDidLoad]; self.title = @"关于"; }

- (NSArray *)sections {
    return @[
        @{@"title": @"版本", @"footer": @"", @"rows": @[
            @{@"title": @"DYEma", @"sub": @"v1.0.0（合并 DYYY / DY778 / DouyinAIHelper）", @"url": @""},
            @{@"title": @"上游基线", @"sub": @"DYYY 3.0.2 · DY778 1.0-3 · DouyinAIHelper 1.0.4", @"url": @""},
            @{@"title": @"仓库", @"sub": @"github.com/Dolos311/DYEma", @"url": @"https://github.com/Dolos311/DYEma"},
        ]},
        @{@"title": @"借用开源项目 · 致谢作者", @"footer": @"本插件基于下列开源项目整合/参考，感谢各位作者开源。", @"rows": @[
            @{@"title": @"DYYY", @"sub": @"作者 huami · huami1314/DYYY", @"url": @"https://github.com/huami1314/DYYY"},
            @{@"title": @"DY778", @"sub": @"作者 jijiang2333 · jijiang2333/DY778", @"url": @"https://github.com/jijiang2333/DY778"},
            @{@"title": @"DouyinAIHelper（虎渐渐抖音助手）", @"sub": @"hujj33-stack/DouyinAIHelper", @"url": @"https://github.com/hujj33-stack/DouyinAIHelper"},
            @{@"title": @"AWeme（DYYY 定制）", @"sub": @"wocaoniubi123/AWeme", @"url": @"https://github.com/wocaoniubi123/AWeme"},
            @{@"title": @"AwemeBypassTweak", @"sub": @"louiswon563-prog/AwemeBypassTweak", @"url": @"https://github.com/louiswon563-prog/AwemeBypassTweak"},
            @{@"title": @"CommentIPFilter", @"sub": @"w12384802-wq/CommentIPFilter", @"url": @"https://github.com/w12384802-wq/CommentIPFilter"},
            @{@"title": @"dyyy-ipad-gestures", @"sub": @"gehbfarr5/dyyy-ipad-gestures", @"url": @"https://github.com/gehbfarr5/dyyy-ipad-gestures"},
        ]},
        @{@"title": @"声明", @"footer": @"DYEma 完全免费开源，请勿付费购买或倒卖；仅供个人学习与技术研究，使用风险自负。若你是花钱购买的，请立即退款并举报卖家。", @"rows": @[]},
    ];
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"rows"] count]; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"title"]; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { NSString *f = self.sections[s][@"footer"]; return f.length ? f : nil; }
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = self.sections[ip.section][@"rows"][ip.row];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"a"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"a"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];
    cell.detailTextLabel.numberOfLines = 0;
    cell.accessoryType = [(NSString *)row[@"url"] length] ? UITableViewCellAccessoryDisclosureIndicator : UITableViewCellAccessoryNone;
    cell.selectionStyle = [(NSString *)row[@"url"] length] ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    return cell;
}
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSString *u = self.sections[ip.section][@"rows"][ip.row][@"url"];
    if (!u.length) return;
    NSURL *url = [NSURL URLWithString:u];
    if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
}
@end
