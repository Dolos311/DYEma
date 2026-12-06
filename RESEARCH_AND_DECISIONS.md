# DYEma·核查报告与设计决策（RESEARCH & DECISIONS）

> 本文回答你提的具体问题（下载怎么触发、本地礼物在哪显示、DYYY 为什么"安全"、UI 怎么不臃肿），
> 并列出社区可参考项目与下一步改造方案。所有结论都来自源码实证（附文件:行号）。

---

## 一、你问的行为，逐条核实

### 1) 无水印保存：是不是"长按作品就显示"？
**是的。** DYYY 的做法就是长按视频 → 弹出抖音**原生长按面板**，面板里多出「**保存视频 / 保存图片 / 保存实况 / 保存所有图片**」等项。
- 实现：`DYYYLongPressPanel.xm` Hook 原生类 `AWEModernLongPressPanelTableViewController` 的 `dataArray`，往里塞 `AWELongPressPanelBaseViewModel`（图标用原生 `duxIconName=@"ic_boxarrowdownhigh_outlined"`，文案「保存视频」）。
- 点击后调用 `[DYYYManager downloadMedia:url mediaType:MediaTypeVideo audio:audioURL completion:...]`（`DYYYLongPressPanel.xm:133-160`），由 `DYYYManager` 负责下载→存相册，带进度提示。
- 换句话说：**长按视频/图集 → 原生菜单里点"保存"**，不是悬浮按钮、不是另开界面。这就是最"顺"的交互。

### 2) 本地礼物：在直播间怎么显示？
**在直播间内、用抖音原生礼物面板触发，播官方全屏大礼特效，扣的是本地虚拟钻石、不碰真钻。**
- 实现：`DAILiveLocalGift.m` 把「点击送礼」拦下来，先在本地虚拟余额 `liveLocalDiamondCurrent` 里扣（`DAILiveLocalGift.m:769` 附近 "Deduct from local virtual balance only (ZERO real diamond touch!)"）。
- 然后**伪造一条原生 `HTSLiveGiftMessage`**（`DAILiveLocalGift.m:781+`），塞进当前直播间消息管线 `gActiveLiveDispatcher addFakeMessage:`，于是抖音自己把这单礼物**当真的播**：全屏大礼动画 + 左侧连击条 + 公屏「XX 送出 XX ×N」。
- 还会按需改直播间「财富等级/钻石数」模型（`DAILiveLocalGift.m:375-377、473-476`），让礼物栏显示你设的 `Lv.1~75` / 钻石数。
- 结论：**你是在直播间里、点原生礼物面板发礼**，看到的是官方特效，只是账是本地假的，真钻不扣。

### 3) DYYY 为什么"稳/安全"？（你说的"大佬做法"）
抽查 `DYYY.xm`：
- **每个功能都被开关包裹**：`DYYYGetBool(...)` 出现 **357 次**——关掉开关就 `%orig` 走原生逻辑。
- **绝不硬改原行为**：`%orig` 透传 **467 次**，即先让抖音原生逻辑照跑，再叠加改动。
- **异常兜底**：关键处 `@try/catch`，避免一个 Hook 崩整个 App。
- **可逆**：所有改动只在"显示/数据层"，关闭即恢复默认，不污染账号真实数据。
我们做 DYEma 就照这个范式：**开关包裹 + `%orig` 透传 + try/catch + 关闭即还原**。

### 4) 设置页 UI：不要 emoji、要最简最顺
- 统计：`DYYY`、`DY778` 设置页 **0 个 emoji**；`DouyinAIHelper` 设置页有少量 emoji（/ 等）。
- DYYY 用的是抖音原生 `AWESettingItemModel` + 原生 `svgIconImageName`/`duxIconName`（如 `ic_gearsimplify_outlined_20`、`ic_tv_outlined_20`），即**系统同款线性图标**，干净。
- DYEma 方案：**统一用 SF Symbols / 原生 duxIcon 线性图标，一个 emoji 都不用**；扁平分组列表，点进去才是子页。

---

## 二、社区可参考项目（GitHub 实搜，附用途）

> 说明：本次用 GitHub API 直接检索；`web_search` 通道当前额度不足，故以 GitHub 结果为准。

**抖音/中国版同类（直接可借鉴）**
- `hujj33-stack/DouyinAIHelper` — 我们基底，40.6.0，零 Substrate。
- `sleep1234/DYYY-for-Douyin-39-9-0` — **DYYY 的 39.9.0 移植版**，选择器/类名适配可对照，改 DYYY 下载到新版本时看它。
- `gehbfarr5/dyyy-ipad-gestures` — DYYY 的 **iPad 手势扩展**（单指划评论、双指划作者主页），想在 iPad 上更顺手可直接参考。
- `Netskao/AwemeAlwaysShowTime` — 极简"始终显示发布时间"tweak，我们"发布时间/IP属地"可参考其轻量写法。
- `5488-ux/DouyinDeepSeek` — 抖音 DeepSeek 上下文自动回复，以后要 AI 能力可参考。
- `Mac-XK/douyin-qr-login` — 抖音扫码登录（Tweak+PHP），了解登录态/安全边界的参考。

**TikTok 国际版同类（Theos 同构，交互/下载/隐私设计可直接抄思路）**
- `haoict/tiktok-god`（老牌开源 TikTok tweak，下载/去水印/UI 组织）
- `asjrx/ASJTok`（隐私+下载+播放，53 语言，设置页组织很干净）
- `opa334/Downloadally`（TrollStore 作者写的 TikTok 下载按钮，极简典范）
- `maxasix/tiktokmax`（rootless iOS15 TikTok，结构小好读）

**后端解析（做"接口保存"时可接自己服务器）**
- `Evil0ctal/Douyin_TikTok_Download_API`、`JoeanAmier/TikTokDownloader`、`putyy/res-downloader`
  —— 自托管的去水印解析 API，可给 DYEma 的"接口保存/精确播放量"当后端。

**可落地到 DYEma 的点**：① `AwemeAlwaysShowTime` 的轻量时间显示；② `dyyy-ipad-gestures` 的 iPad 手势；③ `ASJTok/Downloadally` 的极简设置与下载交互；④ 后端解析接"接口保存"。

---

## 三、Windows 能不能直接编译？

**纯 Windows 原生：不能。** iOS Tweak 需要 clang+iOS SDK+ld64+ldid+Theos，Theos 官方只支持 macOS/Linux。
**可行替代（详见 `BUILD_FROM_WINDOWS.md`）**：
- **A. GitHub Actions（macOS runner，已内置 workflow）— 最省事，Windows 上 push 即出包。**
- B. WSL2 Ubuntu + Theos（在 Windows 本机 `make`）。
- C. 真机 Mac。

---

## 四、DYEma v2 改造方案（按你的要求，待你拍板后落地）

1. **单一设置入口**：设置里只出现 **一条 "DYEma"**；直播/整理/缓存等作为它内部子页，不再出现"DYEma 增强"第二条。列表扁平、原生线性图标、**零 emoji**。
2. **无水印保存换成 DYYY 的**：用 `DYYYManager` + 原生长按面板逻辑（长按作品→"保存视频/图片/实况"），移除 DouyinAIHelper(DAI) 那套自带 MediaSaver 保存入口，避免两套 UI。
3. **精简、不臃肿（尤其自动续火花）**：默认关闭、平时不轮询、不扫好友；只有用户手动开启并在前台时才工作（或按你意见直接去掉——见下方待确认）。
4. **安全对齐 DYYY**：所有 Hook 用开关包裹 + `%orig` 透传 + try/catch，关闭即还原。
5. 去掉未选功能（播放增强、防撤回、编辑历史、AI、特别关注/星牌）的安装入口，保持"只用我们要的"。

---

## 五、待你拍板的 1 个点

**自动续火花**怎么处理？（其余我按上面 1/2/4/5 直接做）
- A. 精简保留：默认关闭，仅开启后前台运行（推荐）
- B. 彻底移除，不要这个功能
- C. 保留原样

---

## 六、当前在维护的抖音相关项目（本轮 GitHub 实搜，按更新时间）

- **xingyou9/DYAll**（2026-09，抖音聚合，**含 `DYYYSafetyGuard` / `DYYYHookManager` / `DYYYCompatibility` / `DYYYPerfMonitor`——安全范式，强烈参考**）
- bozer666/DouyinGlassTweak（2026-10，液态玻璃风格）
- w12384802-wq/CommentIPFilter（2026-08，评论 IP 属地过滤）
- gehbfarr5/dyyy-ipad-gestures（2026-08，DYYY 的 iPad 手势）
- 5488-ux/DouyinDeepSeek（2026-08，DeepSeek 自动回复）
- Harveyxtc/TikTok-Sideload-Login-Fix-KFC（2026-12，非越狱注入登录修复，sideload/安全相关）
- Mac-XK/douyin-qr-login（扫码登录，登录态边界参考）
- 旧项目如 `tuxi/DouYinTweak`（2018）视为过时，未采纳。

## 七、从"在维护项目"学到的安全实践 & 本轮已落地

1. **崩溃防护 + 安全模式**（对齐 DYAll 的 `DYYYSafetyGuard`）：连续 3 次启动失败 → 自动进入安全模式，跳过高风险 Hook；稳定运行 5 分钟清零。
   → DYEma 新增 `Sources/DYESafetyGuard.h/.m`：启动计数 + 未捕获异常记录 + 安全模式门控 + 稳定清零。
2. **模块隔离**：每个模块 install 用 `DYESafeRun()`（`@try/@catch`）包裹，一个模块崩不影响其它、不拖死抖音。
   → `DYEmaEntry.m` 已全部改为该方式；安全模式下自动跳过"自动点赞/福袋/数字自定义/聊天火花/跳过广告"等高风险 Hook。
3. **ABI 校验后再 swizzle**：DAI 的 `DAISafeHook`（源码标注 strict ABI-verified DAISafeSwizzle），DYEma 沿用。
4. **开关可逆 + `%orig` 透传 + try/catch**：DYYY 范式，DYEma 沿用。
5. **仅本机展示、不碰真实账号数据**：伪装主页 / 数字自定义 / 本地礼物均为本机渲染。

## 八、伪装（本轮核实结论）

- **DY778 无伪装功能**（0 处）。
- 伪装在 DouyinAIHelper 的 `DAIJokerProfile`：**别人头像主页 → 封面右上角「伪装」按钮 → 本机渲染成目标资料**；**无每日/次数/冷却限制**（源码无 每天/限制/次数/cooldown）。DYEma 已采用它并保留。
- 按钮文案已去 emoji（原「 伪装」→「伪装」）。

## 九、v3：改回原生轻量（针对发热/花哨/悬浮球）

- 反馈：悬浮球+自绘卡片+花哨弹窗太重、发烫；保存要像 DYYY 那样在抖音原生长按面板里点。
- 处置：
  1. 停装 DAIFloatingButton / DAINoticeView / DAILongPressInjector（去掉悬浮球、首启弹窗、自绘卡片）。
  2. 新增 Sources/DYEmaNativeMenu.xm：Hook 原生 AWEModernLongPressPanelTableViewController -dataArray，增量注入「保存视频/封面/原声/当前原图/全部原图/作品数据/一键识曲」，保存走 DYYY 内核，图标用原生 duxIconName。
  3. 续火花/刷礼/确认/时间样式 增加“细节子页”入口（DAI 各自 createSettingsViewController，续火花可**选互关好友**）。
- 伪装核查结论不变：三个原始项目仅 DouyinAIHelper 有“小丑/伪装”；DY778(1.0-3) 0 处。若提供更新版 DY778 可再合并。