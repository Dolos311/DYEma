//
//  DYEmaNativeMenu.xm
//  精简·原生：只往抖音「原生长按面板」注入本插件需要的几项，保存全部走 DYYY 下载内核。
//  —— 不使用悬浮球、不弹自绘卡片，轻量、省电、原生观感。
//
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import "AwemeHeaders.h"
#import "DYYYManager.h"
#import "DYYYToast.h"
#import "DYYYUtils.h"
#import "DAIWorkInspector.h"
#import "DAIMusicRecognizer.h"

static void DYEmaDismissPanel(void) {
    Class mgr = NSClassFromString(@"AWELongPressPanelManager");
    if (mgr && [mgr respondsToSelector:NSSelectorFromString(@"shareInstance")]) {
        id inst = ((id (*)(id, SEL))objc_msgSend)(mgr, NSSelectorFromString(@"shareInstance"));
        if (inst && [inst respondsToSelector:NSSelectorFromString(@"dismissWithAnimation:completion:")]) {
            ((void (*)(id, SEL, BOOL, id))objc_msgSend)(inst, NSSelectorFromString(@"dismissWithAnimation:completion:"), YES, nil);
        }
    }
}

static NSArray<NSString *> *DYEmaURLs(id urlModel) {
    if (!urlModel) return @[];
    for (NSString *k in @[@"originURLList", @"urlList", @"URLList", @"url_list"]) {
        id v = [urlModel valueForKey:k];
        if ([v isKindOfClass:[NSArray class]] && [(NSArray *)v count]) return v;
    }
    return @[];
}

static NSString *DYEmaFirstBestURL(id urlModel) {
    NSArray *urls = DYEmaURLs(urlModel);
    for (NSString *s in urls) {
        if (![s isKindOfClass:[NSString class]]) continue;
        NSString *ext = [[[NSURL URLWithString:s].path lowercaseString] pathExtension];
        if (![ext isEqualToString:@"image"]) return s;   // 跳过占位 .image
    }
    return urls.count ? urls.firstObject : nil;
}

static AWELongPressPanelBaseViewModel *DYEmaItem(id model, NSInteger actionType, NSString *icon, NSString *title, dispatch_block_t run) {
    Class cls = NSClassFromString(@"AWELongPressPanelBaseViewModel");
    AWELongPressPanelBaseViewModel *vm = [[cls alloc] init];
    vm.awemeModel = model;
    vm.actionType = actionType;
    vm.duxIconName = icon;
    vm.describeString = title;
    vm.action = ^{ if (run) run(); DYEmaDismissPanel(); };
    return vm;
}

%hook AWEModernLongPressPanelTableViewController

- (NSArray *)dataArray {
    NSArray *orig = %orig ?: @[];
    @try {
        id model = [self valueForKey:@"awemeModel"];
        if (!model) return orig;

        NSInteger awemeType = [[model valueForKey:@"awemeType"] integerValue];
        id video = [model valueForKey:@"video"];
        id music = [model valueForKey:@"music"];
        id albumImages = [model valueForKey:@"albumImages"];
        if (![albumImages isKindOfClass:[NSArray class]]) albumImages = nil;

        NSMutableArray *items = [NSMutableArray array];

        // —— 视频：保存视频 / 封面 / 原声（DYYY 内核）——
        if (awemeType != 68 && video) {
            NSString *vURL = DYEmaFirstBestURL([video valueForKey:@"h264URL"]);
            if (!vURL) vURL = DYEmaFirstBestURL([video valueForKey:@"playURL"]);
            NSString *aURL = DYEmaFirstBestURL([music valueForKey:@"playURL"]);
            NSString *cURL = DYEmaFirstBestURL([video valueForKey:@"coverURL"]);
            if (!cURL) cURL = DYEmaFirstBestURL([video valueForKey:@"cover"]);

            if (vURL.length) {
                [items addObject:DYEmaItem(model, 666, @"ic_boxarrowdownhigh_outlined", @"保存视频", ^{
                    [DYYYManager downloadMedia:[NSURL URLWithString:vURL]
                                     mediaType:MediaTypeVideo
                                         audio:aURL.length ? [NSURL URLWithString:aURL] : nil
                                    completion:^(BOOL success) {}];
                })];
            }
            if (cURL.length) {
                [items addObject:DYEmaItem(model, 667, @"ic_image_outlined_20", @"保存封面", ^{
                    [DYYYManager downloadMedia:[NSURL URLWithString:cURL] mediaType:MediaTypeImage audio:nil completion:^(BOOL success) {}];
                })];
            }
            if (aURL.length) {
                [items addObject:DYEmaItem(model, 668, @"ic_music_outlined_20", @"保存原声", ^{
                    [DYYYManager downloadMedia:[NSURL URLWithString:aURL] mediaType:MediaTypeAudio audio:nil completion:^(BOOL success) {}];
                })];
            }
        }

        // —— 图集：保存当前原图 / 全部原图（DYYY 内核）——
        if (awemeType == 68 && [albumImages count]) {
            NSInteger idx = [[model valueForKey:@"currentImageIndex"] integerValue];
            id cur = (idx > 0 && idx <= (NSInteger)[albumImages count]) ? albumImages[idx - 1] : [albumImages firstObject];
            NSString *curURL = DYEmaFirstBestURL(cur);
            NSString *curTitle = ([albumImages count] == 1) ? @"保存原图" : @"保存当前原图";
            [items addObject:DYEmaItem(model, 669, @"ic_boxarrowdownhigh_outlined", curTitle, ^{
                if (curURL.length) [DYYYManager downloadMedia:[NSURL URLWithString:curURL] mediaType:MediaTypeImage audio:nil completion:^(BOOL success) {}];
                else [DYYYUtils showToast:@"未找到图片"];
            })];
            if ([albumImages count] > 1) {
                [items addObject:DYEmaItem(model, 670, @"ic_boxarrowdownhigh_outlined", @"保存全部原图", ^{
                    NSMutableArray *urls = [NSMutableArray array];
                    for (id im in albumImages) { NSString *u = DYEmaFirstBestURL(im); if (u.length) [urls addObject:u]; }
                    if (urls.count) [DYYYManager downloadAllImages:urls];
                    else [DYYYUtils showToast:@"未找到图片"];
                })];
            }
        }

        // —— 作品数据 ——
        [items addObject:DYEmaItem(model, 690, @"ic_chartbar_outlined_20", @"作品数据", ^{
            [DAIWorkInspector presentForCurrentVideo];
        })];

        // —— 一键识曲 ——
        [items addObject:DYEmaItem(model, 691, @"ic_musicnote_outlined_20", @"一键识曲", ^{
            [DAIMusicRecognizer recognizeCurrentVideoMusic];
        })];

        if (!items.count) return orig;

        AWELongPressPanelViewGroupModel *group = [[%c(AWELongPressPanelViewGroupModel) alloc] init];
        group.groupType = (items.count <= 3) ? 11 : 12;   // 与原生按钮组一致的布局类型
        group.isModern = YES;
        group.groupArr = items;

        NSMutableArray *out = [orig mutableCopy];
        [out insertObject:group atIndex:0];   // 放到原生面板最上方
        return out;
    } @catch (NSException *e) {
        NSLog(@"[DYEma] native menu build failed: %@", e.reason);
        return orig;
    }
}

%end
