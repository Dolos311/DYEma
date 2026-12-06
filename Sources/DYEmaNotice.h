//
//  DYEmaNotice.h  —— 首次使用「免责/免费声明」同意门禁（原生 UIAlertController，简洁）
//
#import <UIKit/UIKit.h>
NS_ASSUME_NONNULL_BEGIN
@interface DYEmaNotice : NSObject
+ (BOOL)hasAgreed;
/// 未同意则弹窗；同意后 completion(YES)；已同意直接 completion(YES)；无可用 top 时 completion(NO)
+ (void)presentIfNeededFrom:(UIViewController *)top completion:(void (^)(BOOL agreed))completion;
/// 强制展示（用于设置里“查看使用须知”）
+ (void)presentFrom:(UIViewController *)top completion:(void (^)(BOOL agreed))completion;
@end
NS_ASSUME_NONNULL_END
