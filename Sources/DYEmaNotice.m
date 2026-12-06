//
//  DYEmaNotice.m
//
#import "DYEmaNotice.h"

@implementation DYEmaNotice

+ (BOOL)hasAgreed {
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"dyema.agreed"];
}

+ (void)presentIfNeededFrom:(UIViewController *)top completion:(void (^)(BOOL))completion {
    if (!top) { if (completion) completion(NO); return; }
    if ([self hasAgreed]) { if (completion) completion(YES); return; }
    [self presentFrom:top completion:completion];
}

+ (void)presentFrom:(UIViewController *)top completion:(void (^)(BOOL))completion {
    if (!top) { if (completion) completion(NO); return; }
    NSString *msg =
        @"DYEma 完全免费开源，请勿付费购买，谨防倒卖。\n\n"
        @"1. 本插件仅供个人学习与技术研究，使用风险自负；\n"
        @"2. 伪装主页 / 数字自定义 / 本地刷礼 等均为“仅本机显示”，不修改服务器、不扣真钻、不影响他人账号；\n"
        @"3. 直播自动点赞 / 福袋 / 关注清理 / 续火花 等会真实调用抖音接口，默认关闭，请自行评估平台风控；\n"
        @"4. 若你是花钱购买的，请立即申请退款并举报卖家。\n\n"
        @"点击“我已知晓并同意”后开始使用。";
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"使用须知与免责声明"
                                                               message:msg
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [ac addAction:[UIAlertAction actionWithTitle:@"我已知晓并同意" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *a) {
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        [d setBool:YES forKey:@"dyema.agreed"];
        [d synchronize];
        if (completion) completion(YES);
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"不同意（退出）" style:UIAlertActionStyleCancel handler:^(__unused UIAlertAction *a) {
        if (completion) completion(NO);
    }]];
    dispatch_async(dispatch_get_main_queue(), ^{
        [top presentViewController:ac animated:YES completion:nil];
    });
}

@end
