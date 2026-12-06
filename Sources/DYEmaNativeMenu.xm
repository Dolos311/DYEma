//
//  DYEmaNativeMenu.xm
//  照 DYYY：把“保存项”直接列在抖音原生「长按面板」上（不是单入口再弹子面板）。
//  只列保存相关：保存视频 / 保存当前原图 / 保存全部原图 / 保存原声 / 保存封面 / 保存头像。
//  自定义组 isDYYYCustomGroup=YES + groupType 11/12 + isModern=YES + 行拆分 + 73 尺寸，和 DYYY 一致。
//  保存全部走 DYYY 下载内核；全程 @try/@catch 防崩。
//
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import "AwemeHeaders.h"
#import "DYYYManager.h"
#import "DYYYToast.h"
#import "DYYYUtils.h"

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
        if (![ext isEqualToString:@"image"]) return s;
    }
    return urls.count ? urls.firstObject : nil;
}
static BOOL DYEmaSaveOn(NSString *k) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d objectForKey:k] == nil) return YES;   // 未设置=默认开
    return [d boolForKey:k];
}
static AWELongPressPanelBaseViewModel *DYEmaItem(id model, NSInteger actionType, NSString *icon, NSString *title, dispatch_block_t run) {
    AWELongPressPanelBaseViewModel *vm = [[NSClassFromString(@"AWELongPressPanelBaseViewModel") alloc] init];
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
        NSString *avatarURL = nil;
        @try {
            id author = [model valueForKey:@"author"];
            for (NSString *k in @[@"avatarLarger", @"avatarMedium", @"avatarThumb", @"avatar168", @"avatarURL"]) {
                avatarURL = DYEmaFirstBestURL([author valueForKey:k]);
                if (avatarURL.length) break;
            }
        } @catch (__unused NSException *e) {}

        NSMutableArray *viewModels = [NSMutableArray array];

        // 视频：保存视频 / 封面 / 原声
        if (awemeType != 68 && video) {
            NSString *vURL = DYEmaFirstBestURL([video valueForKey:@"h264URL"]);
            if (!vURL) vURL = DYEmaFirstBestURL([video valueForKey:@"playURL"]);
            NSString *aURL = DYEmaFirstBestURL([music valueForKey:@"playURL"]);
            NSString *cURL = DYEmaFirstBestURL([video valueForKey:@"coverURL"]);
            if (!cURL) cURL = DYEmaFirstBestURL([video valueForKey:@"cover"]);
            if (vURL.length && DYEmaSaveOn(@"dyema.save.video")) [viewModels addObject:DYEmaItem(model, 666, @"ic_boxarrowdownhigh_outlined", @"保存视频", ^{
                [DYYYManager downloadMedia:[NSURL URLWithString:vURL] mediaType:MediaTypeVideo
                                     audio:aURL.length ? [NSURL URLWithString:aURL] : nil completion:^(BOOL s) {}];
            })];
            if (cURL.length && DYEmaSaveOn(@"dyema.save.cover")) [viewModels addObject:DYEmaItem(model, 667, @"ic_image_outlined_20", @"保存封面", ^{
                [DYYYManager downloadMedia:[NSURL URLWithString:cURL] mediaType:MediaTypeImage audio:nil completion:^(BOOL s) {}];
            })];
            if (aURL.length && DYEmaSaveOn(@"dyema.save.audio")) [viewModels addObject:DYEmaItem(model, 668, @"ic_music_outlined_20", @"保存原声", ^{
                [DYYYManager downloadMedia:[NSURL URLWithString:aURL] mediaType:MediaTypeAudio audio:nil completion:^(BOOL s) {}];
            })];
        }

        // 图集：保存当前原图 / 全部原图
        if (awemeType == 68 && [albumImages count] && DYEmaSaveOn(@"dyema.save.image")) {
            NSInteger idx = [[model valueForKey:@"currentImageIndex"] integerValue];
            id cur = (idx > 0 && idx <= (NSInteger)[albumImages count]) ? albumImages[idx - 1] : [albumImages firstObject];
            NSString *curURL = DYEmaFirstBestURL(cur);
            [viewModels addObject:DYEmaItem(model, 669, @"ic_boxarrowdownhigh_outlined", ([albumImages count] == 1 ? @"保存原图" : @"保存当前原图"), ^{
                if (curURL.length) [DYYYManager downloadMedia:[NSURL URLWithString:curURL] mediaType:MediaTypeImage audio:nil completion:^(BOOL s) {}];
                else [DYYYUtils showToast:@"未找到图片"];
            })];
            if ([albumImages count] > 1) [viewModels addObject:DYEmaItem(model, 670, @"ic_boxarrowdownhigh_outlined", @"保存全部原图", ^{
                NSMutableArray *urls = [NSMutableArray array];
                for (id im in albumImages) { NSString *u = DYEmaFirstBestURL(im); if (u.length) [urls addObject:u]; }
                if (urls.count) [DYYYManager downloadAllImages:urls]; else [DYYYUtils showToast:@"未找到图片"];
            })];
        }

        // 保存头像
        if (avatarURL.length && DYEmaSaveOn(@"dyema.save.avatar")) [viewModels addObject:DYEmaItem(model, 671, @"ic_user_outlined_20", @"保存头像", ^{
            [DYYYManager downloadMedia:[NSURL URLWithString:avatarURL] mediaType:MediaTypeImage audio:nil completion:^(BOOL s) {}];
        })];

        if (!viewModels.count) return orig;

        // —— 与 DYYY 一致：按行拆分 + isDYYYCustomGroup + 11/12 + isModern ——
        NSMutableArray *customGroups = [NSMutableArray array];
        NSInteger total = viewModels.count, first = 0, second = 0;
        if (total <= 2) { first = total; }
        else if (total <= 4) { first = total / 2; second = total - first; }
        else if (total <= 5) { first = 3; second = total - first; }
        else if (total <= 6) { first = 4; second = total - first; }
        else if (total <= 8) { first = 4; second = total - first; }
        else { first = 5; second = total - first; }

        if (first > 0) {
            AWELongPressPanelViewGroupModel *g = [[NSClassFromString(@"AWELongPressPanelViewGroupModel") alloc] init];
            g.isDYYYCustomGroup = YES; g.groupType = (first <= 3) ? 11 : 12; g.isModern = YES;
            g.groupArr = [viewModels subarrayWithRange:NSMakeRange(0, first)];
            [customGroups addObject:g];
        }
        if (second > 0) {
            AWELongPressPanelViewGroupModel *g = [[NSClassFromString(@"AWELongPressPanelViewGroupModel") alloc] init];
            g.isDYYYCustomGroup = YES; g.groupType = (second <= 3) ? 11 : 12; g.isModern = YES;
            g.groupArr = [viewModels subarrayWithRange:NSMakeRange(first, second)];
            [customGroups addObject:g];
        }
        return [customGroups arrayByAddingObjectsFromArray:orig];
    } @catch (NSException *e) {
        NSLog(@"[DYEma] native menu build failed: %@", e.reason);
        return orig;
    }
}
%end

%hook AWEModernLongPressHorizontalSettingCell
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (self.longPressViewGroupModel && [self.longPressViewGroupModel isDYYYCustomGroup]) {
        if (self.dataArray && indexPath.item < self.dataArray.count) return CGSizeMake(collectionView.bounds.size.width / self.dataArray.count, 73);
        return CGSizeMake(73, 73);
    }
    return %orig;
}
%end
%hook AWEModernLongPressInteractiveCell
- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)layout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    if (self.longPressViewGroupModel && [self.longPressViewGroupModel isDYYYCustomGroup]) {
        if (self.dataArray && indexPath.item < self.dataArray.count) {
            NSInteger n = self.dataArray.count;
            return CGSizeMake((collectionView.bounds.size.width - 12 * (n - 1)) / n, 73);
        }
        return CGSizeMake(73, 73);
    }
    return %orig;
}
%end
