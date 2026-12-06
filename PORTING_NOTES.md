# DYEma 构建与移植说明（PORTING NOTES）

## 1. 当前状态

-  已完成：三项目源码装配、统一入口 `Sources/DYEmaEntry.m`、`Makefile / control / DYEma.plist`、设置入口改名（DYEma / DYEma 增强）、缓存开机自动清理默认种子化。
- ⏳ 未完成：**实际编译**。本机为 Windows，无 Theos / iOS SDK，无法在此执行 `make`。需在 **macOS + Theos** 上编译验证。
- 预期：首次编译可能仍有少量链接/告警需按报错微调（见第 4 节），属正常移植收尾。

## 2. 编码

源码文件均为 **UTF-8**（无 BOM）。在 Windows 控制台 `Get-Content` 直接看会显示成乱码，那是终端按 GBK 渲染的问题，**文件本身是好的**。用支持 UTF-8 的编辑器（VS Code）打开即正常；clang 直接按 UTF-8 编译无碍。

## 3. 构建环境

- macOS + Xcode 命令行工具
- [Theos](https://theos.dev)（建议 roothide 分支）+ iOS SDK（建议 16.5 SDK）
- rootless 打包：`make clean package`
- 产物：`packages/com.yn.dyema_1.0.0_iphoneos-arm64.deb`

构建关键点（已在 Makefile 写好）：
- `TWEAK_NAME = DYEma`
- 编译文件：`Sources/DYEmaEntry.m` + `Sources/DAI/*.m` + `Sources/DY778/*.m`（**排除 `DY778Entry.m`**，它自带构造函数会把全部 DY778 功能都装上，与「只留选中功能」冲突）。
- 头文件搜索：`-ISources -ISources/DAI -ISources/DY778`
- 宏：`-DDAI_VERSION` `-DDAI_BUILD_TIME` `-DDY778_BUILD_TIME`
- 框架：UIKit/Foundation/CoreGraphics/QuartzCore/AVFoundation/AVFAudio/Photos/WebKit/AVKit/QuickLook/UserNotifications/ImageIO/JavaScriptCore；库：`sqlite3`

## 4. 首次编译常见收尾（按报错处理）

1. **缺失框架**：若 `DAIMusicRecognizer` 报 ShazamKit 相关，追加 `ShazamKit` 到 `DYEma_FRAMEWORKS`。
2. **重复符号/方法签名**：DAI 与 DY778 前缀不同一般无冲突；若个别 C 全局符号同名，给其中一个加 `static` 或改名前缀。
3. **私有 API 类型**：两者都对抖音私有类做 `@interface` 前置声明，分布在各自头文件，按 TU 隔离，通常不冲突；如遇 redeclaration 告警，把冲突头改为 `@class` 或用 `#pragma clang diagnostic` 局部忽略。
4. **ARC**：全工程 `-fobjc-arc`（与三个上游一致）。
5. **冷启动补装**：`DYEmaEntry` 在 [1,3,10] 秒与回前台重复调用各 install（内部幂等），若某功能在本版本抖音类名变化，需按该模块 Hook 报告（`DY778HookReport()`）调整选择器。

## 5. 物理裁剪（把“排除功能”的代码也彻底删掉，进一步瘦身）

当前策略是「编译但不激活」，好处是不会链接缺符号。若要让未选功能的代码彻底不进包：

1. 在 `Makefile` 的 `DYEma_FILES` 里用 `filter-out` 去掉对应文件，例如：
   ```make
   DYEma_FILES = Sources/DYEmaEntry.m \
     $(filter-out Sources/DY778/DY778Entry.m Sources/DY778/DY778Recall%.m Sources/DY778/DY778Edit%.m \
       Sources/DY778/DY778Radar%.m Sources/DY778/DY778Fans%.m Sources/DY778/DY778Playback%.m \
       Sources/DY778/DY778DefaultPlayback%.m Sources/DY778/DY778Message%.m Sources/DY778/DY778Comment%.m \
       Sources/DAI/DAIPlaybackEnhance.m Sources/DAI/DAIRecallGuard.m, \
       $(wildcard Sources/DAI/*.m) $(wildcard Sources/DY778/*.m))
   ```
2. 编译，按缺符号报错，逐个决定「补回文件 / 删除引用」。
3. 重点检查 `DAISettingsController.m`（设置 UI 会引用被删模块的类）与 `DY778Settings.m`（设置项的 key），删除对应设置项或改为惰性 `NSClassFromString`。

## 6. 设置入口统一（可选优化）

现状是两条入口：**DYEma**（DAI 主体）与 **DYEma 增强**（DY778）。若想合成唯一一条：
- 以 `DAISettingsController` 为主面板，在其中加一个「直播/整理增强」跳转子页，调用 `DY778SettingsController()`（已在 `DY778Core.h` 暴露）；
- 然后让 `DY778InstallSettingsHook()` 不再注入独立入口（或把其入口 identifier 指向 DYEma 子页）。

## 7. 设备验证清单

- [ ] 冷启动不闪退（重点看 DY778 各 install 的类名是否命中当前抖音版本）
- [ ] 设置里出现「DYEma」「DYEma 增强」两行，能进
- [ ] 打开抖音 → 自动清理缓存生效（设置里 cache.onLaunch 为开）
- [ ] 长按视频：作品数据 / 无水印保存 / 一键识曲 可用
- [ ] 直播间：实时人数 / 开播时长 / 双击自动点赞 / 福袋
- [ ] 数字自定义、伪装主页、聊天火花、列表清理、跳过广告
- [ ] 防误触确认、关注清理
- 出问题用 `NSLog(@"[DYEma] ...")` 或 `DY778HookReport()` 定位。

## 8. 版本

- DYEma 1.0.0（合并初版，待设备编译验证）
- 上游基线：DouyinAIHelper 1.0.4（抖音 40.6.0）、DY778 1.0-3（抖音 39.9.0）、DYYY 3.0.2

## 9. v2 实现说明（本轮）

- **编译文件集**（Makefile）：
  `$(wildcard Sources/*.m)`（DYEmaEntry / DYEmaDownloadBridge / DYEmaSettingsController）
  + `$(wildcard Sources/DAI/*.m)`
  + `$(filter-out Sources/DY778/DY778Entry.m, $(wildcard Sources/DY778/*.m))`
  + `$(wildcard Sources/DYYY/*.m)`（CityManager / DYYYManager / DYYYToast / DYYYUtils）
  头文件搜索：`-ISources -ISources/DAI -ISources/DY778 -ISources/DYYY`。
- **单入口设置**：`DYEmaSettingsController`（SF Symbols 图标、零 emoji），开关直写 `DAIConfig`（KVC→已确认会写 NSUserDefaults）或 `DY778Set`（并广播 `DY778PreferencesChangedNotification`）。
- **下载改 DYYY**：`DYEmaDownloadBridge` 取当前作品 `h264URL.originURLList` + `music.playURL.originURLList`，调 `DYYYManager downloadMedia:`；取不到视频源（图集）回退 `DAIMediaSaver`。
- **自动续火花精简**：`DYEmaEntry` 中仅 `if ([DAIConfig shared].autoSparkEnabled)` 才 `checkOnAppActive`。
- **首次编译可能的风险点**：
  1. DYYY 引擎只用纯 ObjC 方法；若链接报 `getDYYYSrcURLDownload` 等 —— 那是 `DYYY.xm` 的 `%new` 分类方法，本工程**未使用**，勿把相关调用写进来即可。
  2. `AwemeHeaders.h` 里大量私有类仅前置声明，`-w` 已关告警；若个别属性类型报错，补 `@class`/`#import <UIKit/UIKit.h>`。
  3. `DYEmaSettingsController` 通过 KVC 读写 `DAIConfig` 属性，属性名需与 `DAIConfig.h` 一致（已核对：pluginEnabled / videoMetaLabelEnabled / liveRealtimeViewerCountEnabled / liveLocalGiftEnabled / jokerEnabled / confirmFollowEnabled / confirmLikeEnabled / confirmCollectEnabled / autoSparkEnabled）。
  4. DY778 键已核对：liveInfo.duration / liveLike.enabled / lucky.enabled / displayStats.enabled / spark.enabled / listClear.enabled / experimental.skipAds / cache.enabled / cache.onLaunch。

## 10. 伪装（小丑模式）来源与优化（本轮）

- **全量核查**：三个原始项目（.m/.h/.xm/.md）里，"小丑/伪装/joker/clown/马甲"**只在 DouyinAIHelper 出现**（`DAIJokerProfile` + `DAIConfig` 的 Joker 字段）。DYYY、DY778(1.0-3) 中 0 处；`DY778Avatar.m` 只是头像/资料工具，不是伪装。
- 因此 DYEma 的伪装 = **DAI 的 `DAIJokerProfile`（小丑模式）**：别人头像主页 → 封面右上角「伪装」按钮 → 本机渲染成目标资料；**无每日/次数限制**；支持重启自动还原、下拉刷新还原（默认关）。
- **去臃肿/优化**：
  1. 原来开启伪装靠 `hasAcceptedJokerDisclaimer` 才显示按钮，走新设置页不会自动置位 → 现在在设置开关里**随开随放行**，并在 `DYEmaSeedDefaults()` 里默认接受免责，**开箱即用、去掉 10 秒阅读+逐字手输的冗长门禁**。
  2. 按钮文案去符号，纯文字「伪装」；图标风格统一线性。
- 若你有更新的 DY778（TG 版）带"小丑"，把它那版源码发我，我再做两版逐帧对比合并。

## 11. 构建体积（占存）

- 已启用体积优化：`-Os`、`-fvisibility=hidden`、`-ffunction-sections -fdata-sections`、链接 `-Wl,-dead_strip -Wl,-x`，且 `FINALPACKAGE=1` 会再 strip。
- 默认编译集保留全部 .m（保证链接完整），**靠 dead_strip/strip 剔除未引用的类与函数**，预计 `deb` 在 1MB ~ 3MB 量级（以实际编译为准）。
- 要更小：用 Makefile 末尾注释里的 **LITE 裁剪** 文件集，把防撤回/编辑历史/特别关注·星牌/播放增强/消息 UI 等整块不编，再按缺符号报错回补。

