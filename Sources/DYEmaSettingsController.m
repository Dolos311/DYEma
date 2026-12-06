//
//  DYEmaSettingsController.m
//  单一、干净的设置主页：只列我们保留的功能，开关直写配置，动作项直接触发。
//  - DAI 功能：KVC 读写 DAIConfig 属性
//  - DY778 功能：DY778Set / DY778Bool（键与上游一致）
//
#import "DYEmaSettingsController.h"
#import "DAIConfig.h"
#import "DAIVideoExtractor.h"
#import "DAIFollowCleaner.h"
#import "DAIWorkInspector.h"
#import "DY778Core.h"
#import "DYEmaDownloadBridge.h"

typedef NS_ENUM(NSInteger, DRowType) { DRowSwitch = 0, DRowAction };

static NSDictionary *DRow(DRowType type, NSString *title, NSString *sub, NSString *src, NSString *key, NSString *action, NSString *icon) {
    return @{@"type": @(type), @"title": title ?: @"", @"sub": sub ?: @"",
             @"src": src ?: @"", @"key": key ?: @"", @"action": action ?: @"", @"icon": icon ?: @"circle"};
}

@implementation DYEmaSettingsController

+ (void)presentFromTopViewController {
    UIViewController *top = [DAIVideoExtractor topMostViewController];
    if (!top) return;
    if ([top isKindOfClass:[DYEmaSettingsController class]] ||
        ([top isKindOfClass:[UINavigationController class]] &&
         [((UINavigationController *)top).viewControllers.firstObject isKindOfClass:[DYEmaSettingsController class]])) return;
    DYEmaSettingsController *vc = [[DYEmaSettingsController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [top presentViewController:nav animated:YES completion:nil];
}

#pragma mark - Data

- (NSArray *)sections {
    return @[
        @{@"title": @"通用", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"启用 DYEma", @"总开关", @"dai", @"pluginEnabled", @"", @"power"),
        ]},
        @{@"title": @"下载与数据", @"footer": @"长按视频画面 → 「无水印保存」（DYYY 下载内核）", @"rows": @[
            DRow(DRowAction, @"保存当前视频", @"DYYY 无水印内核", @"", @"", @"download", @"arrow.down.circle"),
            DRow(DRowAction, @"查看作品数据", @"播放/点赞/属地/主页", @"", @"", @"workdata", @"chart.bar.doc.horizontal"),
            DRow(DRowSwitch, @"显示发布时间 / IP 属地", @"播放页", @"dai", @"videoMetaLabelEnabled", @"", @"clock"),
        ]},
        @{@"title": @"直播", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"直播实时人数", @"右上角原生人数", @"dai", @"liveRealtimeViewerCountEnabled", @"", @"person.2"),
            DRow(DRowSwitch, @"直播开播时长", @"直播间浮层", @"dy778", @"liveInfo.duration", @"", @"timer"),
            DRow(DRowSwitch, @"本地刷礼 / 虚拟钻石", @"仅本机、不扣真钻", @"dai", @"liveLocalGiftEnabled", @"", @"gift"),
            DRow(DRowSwitch, @"直播自动点赞", @"双击开始/停止", @"dy778", @"liveLike.enabled", @"", @"hand.thumbsup"),
            DRow(DRowSwitch, @"福袋助手", @"自动参与普通福袋", @"dy778", @"lucky.enabled", @"", @"bag"),
        ]},
        @{@"title": @"主页与内容", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"主页与作品数字自定义", @"仅本机显示", @"dy778", @"displayStats.enabled", @"", @"number"),
            DRow(DRowSwitch, @"伪装主页", @"仅本机渲染", @"dai", @"jokerEnabled", @"", @"theatermasks"),
            DRow(DRowSwitch, @"聊天火花", @"本机展示", @"dy778", @"spark.enabled", @"", @"flame"),
            DRow(DRowSwitch, @"跳过疑似广告", @"首页推荐流", @"dy778", @"experimental.skipAds", @"", @"eye.slash"),
        ]},
        @{@"title": @"互动与整理", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"关注二次确认", @"", @"dai", @"confirmFollowEnabled", @"", @"person.badge.plus"),
            DRow(DRowSwitch, @"点赞二次确认", @"", @"dai", @"confirmLikeEnabled", @"", @"heart"),
            DRow(DRowSwitch, @"收藏二次确认", @"", @"dai", @"confirmCollectEnabled", @"", @"star"),
            DRow(DRowSwitch, @"长按清空列表", @"推荐/收藏/喜欢", @"dy778", @"listClear.enabled", @"", @"trash"),
            DRow(DRowAction, @"关注清理", @"批量取关已注销/停更", @"", @"", @"followclean", @"person.crop.circle.badge.xmark"),
        ]},
        @{@"title": @"缓存", @"footer": @"打开抖音自动清理缓存已默认开启，可在上方关闭。", @"rows": @[
            DRow(DRowSwitch, @"启用缓存管理", @"", @"dy778", @"cache.enabled", @"", @"externaldrive"),
            DRow(DRowSwitch, @"打开抖音时自动清理", @"", @"dy778", @"cache.onLaunch", @"", @"arrow.clockwise"),
        ]},
        @{@"title": @"其他", @"footer": @"", @"rows": @[
            DRow(DRowSwitch, @"自动续火花（精简）", @"默认关，开启后前台才运行", @"dai", @"autoSparkEnabled", @"", @"bolt"),
        ]},
    ];
}

- (NSDictionary *)rowAtIndexPath:(NSIndexPath *)ip { return [self sections][ip.section][@"rows"][ip.row]; }

- (BOOL)valueForRow:(NSDictionary *)row {
    NSString *src = row[@"src"]; NSString *key = row[@"key"];
    @try {
        if ([src isEqualToString:@"dai"]) return [[[DAIConfig shared] valueForKey:key] boolValue];
        if ([src isEqualToString:@"dy778"]) return DY778Bool(key);
    } @catch (__unused NSException *e) {}
    return NO;
}

- (void)setValue:(BOOL)on forRow:(NSDictionary *)row {
    NSString *src = row[@"src"]; NSString *key = row[@"key"];
    @try {
        if ([src isEqualToString:@"dai"]) {
            [[DAIConfig shared] setValue:@(on) forKey:key];
            // 伪装(小丑) / 本地刷礼 需要先“接受免责”才会显示对应入口，这里随开关一并放行（简化交互）
            if (on && [key isEqualToString:@"jokerEnabled"])          [[DAIConfig shared] setValue:@YES forKey:@"hasAcceptedJokerDisclaimer"];
            if (on && [key isEqualToString:@"liveLocalGiftEnabled"])  [[DAIConfig shared] setValue:@YES forKey:@"hasAcceptedLiveGiftDisclaimer"];
            return;
        }
        if ([src isEqualToString:@"dy778"]) {
            DY778Set(key, @(on));
            [[NSNotificationCenter defaultCenter] postNotificationName:DY778PreferencesChangedNotification object:nil];
        }
    } @catch (__unused NSException *e) {}
}

#pragma mark - Table

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tv { return self.sections.count; }
- (NSString *)tableView:(UITableView *)tv titleForHeaderInSection:(NSInteger)s { return self.sections[s][@"title"]; }
- (NSString *)tableView:(UITableView *)tv titleForFooterInSection:(NSInteger)s { NSString *f = self.sections[s][@"footer"]; return f.length ? f : nil; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)s { return [self.sections[s][@"rows"] count]; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    NSDictionary *row = [self rowAtIndexPath:ip];
    UITableViewCell *cell = [tv dequeueReusableCellWithIdentifier:@"cell"];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:@"cell"];
    cell.textLabel.text = row[@"title"];
    cell.detailTextLabel.text = row[@"sub"];
    cell.detailTextLabel.textColor = [UIColor secondaryLabelColor];

    NSString *icon = row[@"icon"];
    if (@available(iOS 13.0, *)) {
        UIImageSymbolConfiguration *cfg = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular];
        cell.imageView.image = [UIImage systemImageNamed:icon withConfiguration:cfg];
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;

    if ([row[@"type"] integerValue] == DRowSwitch) {
        UISwitch *sw = [[UISwitch alloc] init];
        sw.tag = ip.section * 1000 + ip.row;
        sw.on = [self valueForRow:row];
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    } else {
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return cell;
}

- (void)switchChanged:(UISwitch *)sw {
    NSInteger sec = sw.tag / 1000, r = sw.tag % 1000;
    NSIndexPath *ip = [NSIndexPath indexPathForRow:r inSection:sec];
    [self setValue:sw.isOn forRow:[self rowAtIndexPath:ip]];
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];
    NSDictionary *row = [self rowAtIndexPath:ip];
    if ([row[@"type"] integerValue] != DRowAction) return;
    NSString *a = row[@"action"];
    if ([a isEqualToString:@"download"]) {
        [self dismissViewControllerAnimated:YES completion:^{ DYEmaDownloadCurrentVideo(); }];
    } else if ([a isEqualToString:@"workdata"]) {
        [self dismissViewControllerAnimated:YES completion:^{ [DAIWorkInspector presentForCurrentVideo]; }];
    } else if ([a isEqualToString:@"followclean"]) {
        UIViewController *top = [DAIVideoExtractor topMostViewController];
        [self dismissViewControllerAnimated:YES completion:^{
            [DAIFollowCleanerViewController presentFromViewController:top];
        }];
    }
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"DYEma";
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                                                           target:self action:@selector(close)];
}

- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }

@end
