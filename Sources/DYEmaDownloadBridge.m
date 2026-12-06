//
//  DYEmaDownloadBridge.m
//  「无水印保存」走 DYYY 的下载内核：
//    - 从当前作品模型取 h264URL.originURLList（DYYY 同款无水印源）+ 背景音乐源
//    - 调 [DYYYManager downloadMedia:mediaType:MediaTypeVideo audio:completion:]
//  图集/无法取到视频源时，回退到 DouyinAIHelper 的 DAIMediaSaver（保留图集保存能力）。
//
#import <UIKit/UIKit.h>
#import "DYEmaDownloadBridge.h"
#import "DAIVideoExtractor.h"
#import "DAIMediaSaver.h"
#import "DYYYManager.h"      // 同时带入 AwemeHeaders.h（MediaType / AWE 类型）
#import "DYYYToast.h"

static NSURL *DYEmaFirstOriginURL(id urlModel) {
    if (!urlModel) return nil;
    @try {
        id list = [urlModel valueForKey:@"originURLList"];
        if ([list isKindOfClass:[NSArray class]] && [(NSArray *)list count] > 0) {
            id first = [(NSArray *)list firstObject];
            if ([first isKindOfClass:[NSString class]]) return [NSURL URLWithString:first];
            if ([first respondsToSelector:@selector(absoluteString)]) return first;
        }
    } @catch (__unused NSException *e) {}
    return nil;
}

void DYEmaDownloadCurrentVideo(void) {
    @autoreleasepool {
        id model = nil;
        @try { model = [DAIVideoExtractor currentVisibleAwemeModel]; } @catch (__unused NSException *e) { model = nil; }

        NSURL *videoURL = nil;
        NSURL *audioURL = nil;
        @try {
            id video  = [model valueForKey:@"video"];
            videoURL  = DYEmaFirstOriginURL([video valueForKey:@"h264URL"]);
            if (!videoURL) videoURL = DYEmaFirstOriginURL([video valueForKey:@"playAddrH264"]);
            id music  = [model valueForKey:@"music"];
            audioURL  = DYEmaFirstOriginURL([music valueForKey:@"playURL"]);
        } @catch (__unused NSException *e) {}

        if (!videoURL) {
            // 图集或取不到视频源 → 交给 DAI 原有保存（支持图集/原声/头像）
            [DAIMediaSaver presentForCurrentVideo];
            return;
        }

        // —— 使用 DYYY 下载内核保存无水印视频（并合成原声）——
        [DYYYManager downloadMedia:videoURL
                         mediaType:MediaTypeVideo
                             audio:audioURL
                        completion:^(BOOL success) {
            if (!success) NSLog(@"[DYEma] DYYY download failed: %@", videoURL);
        }];
    }
}
