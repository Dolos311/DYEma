# DYEma 合并清单（MERGE MANIFEST）

> 说明：功能 → 源码文件 → 安装入口 对照。所有 DAI 与 DY778 的 `.m` 都参与编译（保证符号完整）；
> 但只有下表「安装入口」被 `Sources/DYEmaEntry.m` 调用，其余功能处于静默（不生效）。

## A. DAI（来自 DouyinAIHelper，基底）

| 功能 | 关键源码文件 | 激活方式 |
|---|---|---|
| 设置入口 / 总控 | DAISettingsInjector.m, DAISettingsController.m, DAIConfig.m, DAITheme.m | `[DAISettingsInjector install]` |
| 无水印下载/媒体保存 | DAIMediaSaver.m, DAIVideoExtractor.m | 长按菜单 / 设置调用 `presentForCurrentVideo` |
| 作品数据 + TikHub + 发布时间属地 | DAIWorkInspector.m, DAIVideoExtractor.m, DAIApiClient.m, DAIVideoMetaLabel.m | `[DAIVideoMetaLabel install]`；数据面板走长按菜单 |
| 直播实时人数 | DAIConfirmGuard.m（`DAICGInstallLiveCountHooks`） | `[DAIConfirmGuard installIfNeeded]` |
| 防误触二次确认（关注/点赞/收藏） | DAIConfirmGuard.m | `[DAIConfirmGuard installIfNeeded]` |
| 本地刷礼 / 虚拟钻石 / 财富等级 | DAILiveLocalGift.m | `[DAILiveLocalGift installIfEnabled]` |
| 一键识曲(Shazam) | DAIMusicRecognizer.m | 长按菜单 / 设置调用 |
| 自动续火花 | DAIAutoSpark.m | `[DAIAutoSpark checkOnAppActive]`（回前台触发） |
| 伪装主页 | DAIJokerProfile.m | `[DAIJokerProfile install]` |
| 关注清理 | DAIFollowCleaner.m | 设置内进入（UI 驱动） |
| 快捷入口（悬浮球/长按） | DAIFloatingButton.m, DAIFloatingCard.m, DAILongPressInjector.m, DAINoticeView.m | `[DAILongPressInjector install]` + 回前台同步悬浮球 |
| 支撑 | DAISafeHook.m, DAIVoiceForwarder.m | 被其它模块引用 |

## B. DY778（移植的选中模块）

| 功能 | 关键源码文件 | 激活方式 |
|---|---|---|
| 基础运行时 / 设置入口 | DY778Core.m, DY778Settings.m, DY778Toast.m, DY778Notices.m, DY778MenuIcon.m | `DY778InstallCoreHooks()` + `DY778InstallSettingsHook()` |
| 直播实时人数 / 开播时长 | DY778LiveClock.m, DY778LiveInfo.m, DY778LiveInfoPolicy.h | `DY778InstallLiveInfoHooks()` |
| 直播自动点赞 | DY778LiveLike.m, DY778LiveLikePolicy.h | `DY778InstallLiveLikeHooks()` |
| 福袋助手 | DY778LuckyBag.m, DY778LuckyClock.m, DY778LuckyPolicy.h | `DY778InstallLuckyBagHooks()` |
| 主页与作品数字自定义 | DY778DisplayStats.m, DY778DisplayStatsPolicy.h（依赖 DY778RadarUI） | `DY778InstallDisplayStats()` |
| 聊天火花 | DY778Spark.m, DY778SparkMenu.m, DY778SparkProjection.m, DY778SparkPolicy.h | `DY778InstallSpark()`（内部联动 SparkMenu） |
| 列表清理 | DY778ListClear.m, DY778ListClearPolicy.h | `DY778InstallListClear()` |
| 缓存管理 + 开机自动清理 | DY778CacheCleaner.m, DY778CachePolicy.h, DY778ArchiveNative.m, DY778ArchiveStorage.m, DY778ArchivePolicy.h | `DY778InstallCacheCleanerHooks()` + 种子化 `cache.enabled/onLaunch` |
| 跳过疑似广告 / 首页过滤 | DY778FeedFilter.m, DY778FeedFilterPolicy.h | `DY778InstallFeedFilterHooks()` |

## C. 已排除（编译但不激活）

| 功能 | 源码仍在 | 为何不生效 |
|---|---|---|
| 播放增强 | DAIPlaybackEnhance.m, DY778Playback.m, DY778DefaultPlayback.m | 不调用其 install |
| 消息防撤回 | DAIRecallGuard.m, DY778Recall*.m | 不调用其 install |
| 编辑历史 | DY778EditHistory.m, DY778EditContent.m | 不调用其 install |
| 特别关注 / 星牌 | DY778Radar*.m, DY778Fans*.m | 不调用其 install（DisplayStats 仅借用其 UI 辅助） |
| AI 助手 | DAIApiClient.m（仅作为接口层保留） | 设置内不开放 AI 面板调用 |
| DY778 消息 UI | DY778MessageUI.m, DY778MessageLayout.m, DY778CommentBridge.m | 不调用其 install |

> 若后续想「只保留我们喜欢」更彻底（把排除模块的 .m 也从编译里剔除、缩小体积），见 `PORTING_NOTES.md` 的“物理裁剪”章节。

## D. DYYY（血统存档）

`Vendor/DYYY-reference/` 仅保存 DYYY 的 README 与 AGENTS 文档作为来源记录，**不参与编译**。DYYY 的能力已被 DAI（下载/长按/工具层）与 DY778（直播/整理）覆盖。

## E. v2 更新：DYYY 下载内核已编入（`Sources/DYYY/`）

| 文件 | 作用 |
|---|---|
| `AwemeHeaders.h` | 抖音私有类声明 + `DYYYGetBool/String/Float` 宏 + `MediaType` 枚举 |
| `DYYYManager.h/.m` | **无水印下载内核**：`downloadMedia:mediaType:audio:completion:`（DYYY 同款源与合成） |
| `DYYYUtils.h/.m`, `DYYYToast.h/.m`, `CityManager.h/.m`, `DYYYConstants.h` | 其依赖（工具/提示/城市映射/常量），均纯 ObjC、无 Logos |

- 通过 `Sources/DYEmaDownloadBridge.m` 的 `DYEmaDownloadCurrentVideo()` 调用；DAI 长按菜单的「无水印保存」已由 `[DAIMediaSaver presentForCurrentVideo]` 改为调用它。
- **设置**：`DYEmaSettingsController` 为唯一入口（单条「DYEma」），`DAISettingsInjector` 的两处打开动作已重定向到它；`DY778InstallSettingsHook` 不再调用（不再出现「DYEma 增强」）。
