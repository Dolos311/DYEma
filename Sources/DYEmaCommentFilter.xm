//
//  DYEmaCommentFilter.xm  —— 评论区按 IP 地区筛选（精简自写，参考 CommentIPFilter 思路）
//  仅在“评论区面板打开 + 用户开启”时，才过滤评论 JSON 数组；刷视频/播放零开销。
//  默认关闭。键：dyema.cif.enabled / dyema.cif.regions / dyema.cif.blacklist / dyema.cif.showUnknown
//
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

static BOOL DYEmaCIFEnabled(void) {
    // 缓存开启状态：避免每次 JSON 解析都读 NSUserDefaults（降发热）。开启/关闭需重启生效。
    static BOOL ready = NO, on = NO;
    if (!ready) { on = [[NSUserDefaults standardUserDefaults] boolForKey:@"dyema.cif.enabled"]; ready = YES; }
    return on;
}
static BOOL DYEmaCIFBlacklist(void){ return [[NSUserDefaults standardUserDefaults] boolForKey:@"dyema.cif.blacklist"]; }
static BOOL DYEmaCIFShowUnknown(void){ return [[NSUserDefaults standardUserDefaults] boolForKey:@"dyema.cif.showUnknown"]; }
static BOOL gDYEmaCIFPanelActive = NO;

static NSArray<NSString *> *DYEmaCIFRegions(void) {
    NSString *s = [[NSUserDefaults standardUserDefaults] stringForKey:@"dyema.cif.regions"];
    if (!s.length) return @[];
    NSMutableArray *a = [NSMutableArray array];
    NSCharacterSet *sep = [NSCharacterSet characterSetWithCharactersInString:@",，、;； "];
    for (NSString *p in [s componentsSeparatedByCharactersInSet:sep]) {
        NSString *t = [p stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (t.length) [a addObject:t];
    }
    return a;
}

static NSString *DYEmaCIFIP(NSDictionary *d) {
    id v = d[@"ip_label"] ?: d[@"ipLabel"] ?: d[@"ipAttribution"];
    if (![v isKindOfClass:[NSString class]]) return nil;
    NSString *t = [(NSString *)v stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return t.length ? t : nil;
}

static BOOL DYEmaCIFIsCommentItem(NSDictionary *d) {
    if (![d isKindOfClass:[NSDictionary class]]) return NO;
    id cid = d[@"cid"] ?: d[@"comment_id"] ?: d[@"commentId"];
    id text = d[@"text"] ?: d[@"content"];
    if (!cid && !text) return NO;
    return DYEmaCIFIP(d) != nil || d[@"user"] != nil || d[@"digg_count"] != nil;
}

static BOOL DYEmaCIFLooksLikeCommentResponse(NSDictionary *d) {
    static NSSet *keys;
    static dispatch_once_t once; dispatch_once(&once, ^{
        keys = [NSSet setWithArray:@[@"comments", @"comment_list", @"commentList", @"hot_comments", @"hotComments",
                                     @"reply_list", @"reply_comments", @"replyComments"]];
    });
    for (NSString *k in keys) { id v = d[k]; if ([v isKindOfClass:[NSArray class]] && [(NSArray *)v count]) return YES; }
    id data = d[@"data"];
    if ([data isKindOfClass:[NSDictionary class]]) return DYEmaCIFLooksLikeCommentResponse(data);
    return NO;
}

static NSArray *DYEmaCIFFilterArray(NSArray *arr) {
    if (![arr isKindOfClass:[NSArray class]] || !arr.count) return arr;
    NSInteger probe = MIN((NSInteger)arr.count, 5), hits = 0;
    for (NSInteger i = 0; i < probe; i++) if ([arr[i] isKindOfClass:[NSDictionary class]] && DYEmaCIFIsCommentItem(arr[i])) hits++;
    if (!hits) return arr;
    NSArray *regions = DYEmaCIFRegions();
    BOOL black = DYEmaCIFBlacklist(), showUnknown = DYEmaCIFShowUnknown();
    NSMutableArray *out = [NSMutableArray arrayWithCapacity:arr.count];
    for (id item in arr) {
        if (![item isKindOfClass:[NSDictionary class]] || !DYEmaCIFIsCommentItem(item)) { [out addObject:item]; continue; }
        NSString *ip = DYEmaCIFIP((NSDictionary *)item);
        if (!ip.length) { if (showUnknown) [out addObject:item]; continue; }
        BOOL match = NO;
        for (NSString *r in regions) { if ([ip containsString:r]) { match = YES; break; } }
        if (black) { if (!match) [out addObject:item]; }
        else { if (regions.count == 0 || match) [out addObject:item]; }
    }
    return out;
}

static id DYEmaCIFFilterObj(id obj, NSInteger depth) {
    if (!obj || depth > 6) return obj;
    if ([obj isKindOfClass:[NSDictionary class]]) {
        NSDictionary *d = (NSDictionary *)obj;
        if (depth == 0 && !DYEmaCIFLooksLikeCommentResponse(d)) return d;
        NSMutableDictionary *md = nil;
        static NSSet *ck; static dispatch_once_t once; dispatch_once(&once, ^{
            ck = [NSSet setWithArray:@[@"comments", @"comment_list", @"commentList", @"reply_list",
                                       @"reply_comment", @"reply_comments", @"replyComments", @"hot_comments", @"hotComments"]];
        });
        for (NSString *k in d) {
            id v = d[k], rep = v;
            if ([ck containsObject:k] && [v isKindOfClass:[NSArray class]]) {
                NSArray *f = DYEmaCIFFilterArray((NSArray *)v);
                if (f != v) { if (!md) md = [d mutableCopy]; md[k] = f;
                    if (md[@"has_more"]) md[@"has_more"] = @YES;
                    if (md[@"hasMore"]) md[@"hasMore"] = @YES;
                }
            } else if ([v isKindOfClass:[NSDictionary class]] || [v isKindOfClass:[NSArray class]]) {
                rep = DYEmaCIFFilterObj(v, depth + 1);
                if (rep != v) { if (!md) md = [d mutableCopy]; md[k] = rep; }
            }
        }
        return md ?: d;
    }
    if ([obj isKindOfClass:[NSArray class]]) {
        NSArray *a = (NSArray *)obj; NSMutableArray *m = nil;
        for (NSUInteger i = 0; i < a.count; i++) {
            id rep = DYEmaCIFFilterObj(a[i], depth + 1);
            if (rep != a[i]) { if (!m) m = [a mutableCopy]; m[i] = rep ?: [NSNull null]; }
        }
        return m ?: a;
    }
    return obj;
}

// 评论区面板激活跟踪（仅此时才过滤）
%hook AWECommentContainerViewController
- (void)viewDidAppear:(BOOL)animated { %orig; gDYEmaCIFPanelActive = YES; }
- (void)viewDidDisappear:(BOOL)animated { gDYEmaCIFPanelActive = NO; %orig; }
%end

%hook NSJSONSerialization
+ (id)JSONObjectWithData:(NSData *)data options:(NSJSONReadingOptions)opt error:(NSError **)error {
    id o = %orig(data, opt, error);
    if (!o || !DYEmaCIFEnabled() || !gDYEmaCIFPanelActive) return o;
    return DYEmaCIFFilterObj(o, 0);
}
+ (id)JSONObjectWithStream:(NSInputStream *)stream options:(NSJSONReadingOptions)opt error:(NSError **)error {
    id o = %orig(stream, opt, error);
    if (!o || !DYEmaCIFEnabled() || !gDYEmaCIFPanelActive) return o;
    return DYEmaCIFFilterObj(o, 0);
}
%end
