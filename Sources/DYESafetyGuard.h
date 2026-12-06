//
//  DYESafetyGuard.h
//  DYEma 安全层（参考当前在维护的 xingyou9/DYAll 的 DYYYSafetyGuard 设计）
//
//  目标：一个功能崩了，不能拖死整个抖音。
//  做法（轻量版，不接管信号，避免引入新风险）：
//   1. 每次启动 crashCount+1；连续 3 次在“稳定 5 分钟内”启动都失败 → 判定崩溃循环 → 进入安全模式
//   2. 安全模式：只装核心稳定模块，跳过实验性/高风险 Hook（自动点赞/福袋/数字自定义/聊天火花/跳过广告等）
//   3. 稳定运行 5 分钟 → crashCount 自动清零，退出安全模式
//   4. 记录最近一次未捕获异常描述，便于排查
//
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DYESafetyGuard : NSObject
+ (void)install;                       // 在 %ctor 最前面调用
+ (BOOL)isSafeMode;                    // 当前是否安全模式
+ (NSUInteger)consecutiveCrashCount;   // 当前连续启动计数
+ (void)exitSafeMode;                  // 手动退出安全模式
+ (nullable NSString *)lastCrashDescription;
@end

/// 安全地执行一个模块安装块：@try/@catch，异常只记录、绝不冒泡崩溃整个 App
FOUNDATION_EXPORT void DYESafeRun(NSString *name, dispatch_block_t block);

NS_ASSUME_NONNULL_END
