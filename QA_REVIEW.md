# DYEma 全流程 + 逐功能 代码核查（新用户视角）

> 说明：本报告为**源码静态核查**（按调用链逐个核对：安装入口→触发方式→关键键/类→是否通）。当前环境无法真机运行，最终以真机为准。

## 一、新用户「安装 → 首次使用」流程（已实现）
1. 用证书/自签把 `DYEma.dylib` 注入抖音 IPA → 安装 → 打开抖音（首次需在 设置→通用→VPN与设备管理 信任证书；免费证书约 7 天重签）。
2. **首次启动约 1.5s 后弹出「使用须知与免责声明」**（原生 `UIAlertController`，简洁、非花哨卡片）：
   - 内容：完全免费开源、**请勿付费购买/倒卖**；伪装/数字/本地刷礼=仅本机显示不改服务器；真实操作类默认关需自评风控；**付费请退款并举报**。
   - 点「**我已知晓并同意**」→ 写 `dyema.agreed=YES` → **之后才加载功能**；下次启动不再弹。
   - 点「**不同意（退出）**」→ 不加载功能，下次再弹。
3. 进入：抖音 →「我」→ 右上菜单 → 设置 →「**DYEma**」→ 分类页 → 各二级页。
4. 设置「安全 / 防更新」里有「**查看使用须知 / 免责声明**」可随时重看。

**核查结果**：门禁已接入（`DYEmaNotice` + `DYEmaEntry` 先同意后安装 + 取窗重试）。⚠️强约束：若 15s 内始终拿不到可展示窗口，则**不加载功能**（安全默认，宁可不启）。

## 二、逐功能逻辑核查（静态）

| 功能 | 安装入口 | 触发 | 关键键/类 | 逻辑 | 备注 |
|---|---|---|---|---|---|
| 设置入口 | `DAISettingsInjector install` | 抖音设置页出现「DYEma」行 | AWESetting 模型 | 通 | 点了打开分类页 |
| 总开关 | 种子 `pluginEnabled=YES` | — | `dai` config | 通 | 多模块读它 |
| 安全模式 | `DYESafetyGuard install` | 设置→安全→安全模式 | `dyema.crashCount` | 通 | 连崩3次进安全模式 |
| 屏蔽版本更新 | `DYEmaSafetyPatch` | 常驻 | `AWEVersionUpdateManager`/`dyema.blockUpdate`(默认开) | 通 | 类名依赖版本 |
| 禁热更新 | `DYEmaSafetyPatch` | 常驻 | `AWEABTestManager`/`dyema.blockABTest`(默认开) | 通 | — |
| 下载/保存（原生面板） | `DYEmaNativeMenu` | 长按视频/图集→原生面板「保存视频/封面/原声/原图/全部原图」 | `AWEModernLongPressPanelTableViewController` + `DYYYManager` | 通 | @try 兜底；类名随版本 |
| 作品数据 | `DAIWorkInspector` | 长按菜单「作品数据」/设置「查看作品数据」 | 本地统计（TikHub 已移除） | 通 | 仅本地数据 |
| 发布时间/属地 | `DAIVideoMetaLabel install` | 播放页 | `videoMetaLabelEnabled` | 通 | 仅展示 |
| 直播实时人数 | `DAIConfirmGuard installIfNeeded` | 直播间右上角 | `liveRealtimeViewerCountEnabled` | 通 | 只读 |
| 直播开播时长 | `DY778InstallLiveInfoHooks` | 直播间浮层 | `liveInfo.duration` | 通 | 只读 |
| 本地刷礼/财富等级 | `DAILiveLocalGift installIfEnabled` | 直播间礼物面板 | `liveLocalGiftEnabled` | 通 | **默认关；开启需重启生效**；零真钻 |
| 直播自动点赞 | `DY778InstallLiveLikeHooks`(常驻) | 直播间双击 | `liveLike.enabled` | 通 | **真实点赞(默认关)** |
| 福袋助手 | `DY778InstallLuckyBagHooks`(常驻) | 前台直播间 | `lucky.enabled` | 通 | **真实参与(默认关)** |
| 主页/作品数字 | `DY778InstallDisplayStats`(常驻) | 长按本人主页数字 | `displayStats.enabled` | 通 | 仅本机 |
| 伪装主页 | `DAIJokerProfile install`(常驻) | 他人主页封面右上「伪装」按钮 | `jokerEnabled`+`hasAcceptedJokerDisclaimer`(已种子接受) | 通 | 只读GET取公开资料 |
| 聊天火花 | `DY778InstallSpark`(常驻) | 聊天信息页 | `spark.enabled` | 通 | 仅本机 |
| 跳过疑似广告 | `DY778InstallFeedFilterHooks` | 首页推荐流 | `experimental.skipAds` | 通 | **默认关；开启需重启生效**；逐条Feed |
| 关注/点赞/收藏确认 | `DAIConfirmGuard` | 操作时弹确认 | `confirm.*` | 通 | 开关实时 |
| 长按清空列表 | `DY778InstallListClear` | 长按 推荐/收藏/喜欢 | `listClear.enabled` | 通 | 真实取消(手动) |
| 关注清理 | 设置动作 | 设置→互动→关注清理 | `DAIFollowCleaner` | 通 | **真实取关(手动)** |
| 缓存/开机清理 | `DY778InstallCacheCleanerHooks` | 启动/回前台/手动 | `cache.enabled/onLaunch`(已种子开) | 通 | 仅删沙盒缓存 |
| 评论区 IP 筛选 | `DYEmaCommentFilter`(常驻) | 打开评论区 | `dyema.cif.enabled`(默认关) | 通 | 实时生效；仅评论面板 |
| 净化（去广告/青少年/模板） | `DYEmaSanitize`(常驻) | 常驻 | `dyema.sanitize.*`(默认关) | 通 | 实时 |
| 移除顶部标签 | `DYEmaSanitize` | 首页顶部频道 | `dyema.sanitize.tab.*`(默认关) | 通 | 实时；channelID 随版本 |

## 三、需要你知道的注意点（如实）
1. **需重启抖音生效**的只有两项：`跳过广告`、`本地刷礼`（它们在“启动时按开关决定是否安装”）。其余开关都**实时生效**。
2. **依赖抖音私有类名**：抖音版本不同，个别功能可能不出现/失效（保存面板、伪装、数字、净化等）。有 `DYESafetyGuard` 兜底（连崩进安全模式）。
3. **真实操作类默认全关**（自动点赞/福袋/关注清理/续火花）——会真调抖音接口，注意风控。
4. **同意门禁是强约束**：不同意就不加载功能（安全默认）。
5. 本报告是静态调用链核查，**未真机运行**；真机若某功能不出现，把现象发我按实际类名修。

## 四、安全再评估（摘要，详见 `SECURITY_REVIEW.md`）
- 无 Keychain/生物识别；无 `system/exec/fork`；无原始 socket。
- 联网仅抖音官方 + 自备 AI（AI 未启用）；**TikHub 已移除**。
- 文件删除仅 App 沙盒缓存目录，不碰用户数据。
- 本地类（刷礼/数字/人数/时长/评论筛选/净化）**0 联网**；伪装仅对你粘贴的抖音链接发**只读 GET**取公开资料，无上传。
- 真实操作类默认关；新增 Hook 全部开关包裹 + `%orig` + try/catch。

## 五、结论
新用户流程（同意→进入→逐功能）在代码层面已闭环；各功能安装与触发链完整、可用（受抖音版本类名影响）。安全上无外发/无提权/无扣费，真实操作默认关。建议真机按上表逐项点一遍，把“不出现”的功能反馈给我按实际类名修正。
