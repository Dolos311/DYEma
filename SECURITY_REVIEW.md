# DYEma 安全核查报告（全量源码扫描）

> 范围：`Sources/` 全部 `.m/.h/.xm`（DAI + DY778 + DYYY 内核 + 本工程新增）。基于静态扫描 + 关键代码人工核对。

## 一、结论速览（总体风险低，以本地渲染为主）
- **不碰敏感凭据**：Keychain（SecItem）/ 生物识别 API 命中 **0**。
- **不提权、不起进程**：`system/popen/exec/fork` 命中 **0**；仅 `dlopen(ShazamKit.framework)`（系统框架，用于识曲，正常）。
- **无原始 socket**；联网仅 `NSURLSession`，域名=**抖音官方** + **用户自配的 AI/TikHub/识曲/GeoIP 接口**（不填 Key 不联网）。
- **文件删除只在缓存清理**，限定 App 沙盒内 5 个缓存根目录，保留插件配置，不越权删用户数据。
- **本地刷礼 / 数字自定义 / 伪装 = 纯本机渲染**：零真钻、零真实账号改动。
- **真实账号操作类（默认关）**：直播自动点赞、福袋、关注清理、列表清理、自动续火花 —— 会真调抖音接口，**只有你开启才执行**。

## 二、明细

### 1) 联网 / 数据外发
- `NSURLSession` 引用 176 处；无原始 socket。
- 出现的域名（去重）：
  - 抖音官方：`www.douyin.com` / `aweme.snssdk.com` / `*.douyinpic.com` / `v.douyin.com` / `www.iesdouyin.com`
  - 用户自配（不填 Key 不发）：`generativelanguage.googleapis.com`(Gemini) / `api.openai.com` / `api.deepseek.com` / `openrouter.ai` / `api.siliconflow.cn`(AI 中转)、`api.tikhub.io`/`api.tikhub.dev`(TikHub 播放量)、`api.audd.io`/Shazam(识曲)、`secure.geonames.org`(IP 属地)
  - 代码里 `xxx.com`/`your-proxy.com` 为占位示例，非真实请求。
- **判定**：AI/TikHub 等接口无 Key 时直接返回错误提示（代码校验 `ApiKey.length==0`），不会偷偷上传。**风险低**；但填 Key 后对话/链接会发往对应服务商（这是功能本身，需你知情）。

> **【已移除】TikHub / 自定义解析接口**：DYEma 已把「作品数据」的外部播放量解析停用（`DAIConfig` 的 `workParserEndpoint/workParserApiKey` 恒为空、不再接受设置），**作品数据只用本地数据，不再需要任何 Key、不再请求 api.tikhub.io**。上表中 `api.tikhub.*` 仅历史代码残留，运行时不会触发。

### 2) 凭据 / 隐私
- Keychain / 生物识别：**0**。不读取通讯录/相册外内容；媒体保存走系统 `PHPhotoLibrary` 授权。

### 3) 文件系统 / 删除
- `removeItemAtPath` 60 处、`NSFileManager remove` 40 处、`unlinkat` 3 处。
- 集中在：DY778 缓存清理（允许根目录仅 `Library/Caches`、`tmp`、`Library/Application Support/gurd_cache`、`Library/BDByteCast`、`Library/kitelog`，且跳过插件配置/设置类文件）+ DAI 下载临时文件清理。
- **判定**：范围限定在抖音 App 沙盒内的缓存与自建临时文件，不触碰系统/其他 App/用户文稿。**风险低**。

### 4) 真实账号操作 vs 纯本地
| 功能 | 性质 | 默认 |
|---|---|---|
| 本地刷礼/虚拟钻石/财富等级 | 纯本地渲染，零真钻 | 开(展示项) |
| 数字自定义 / 伪装主页 | 仅本机显示 | 开(展示项) |
| 直播实时人数 / 开播时长 | 只读展示 | 开(展示项) |
| 直播自动点赞 | **真实点赞(联网)** | **关** |
| 福袋助手 | **真实参与(联网)** | **关** |
| 关注清理 / 列表清理 | **真实取关/取消(联网)** | 需手动触发 |
| 自动续火花 | **真实发消息(联网)** | **关** |

### 5) 本轮新增 Hook 的安全性（全部开关包裹 + `%orig` 透传 + try/catch）
- `NSJSONSerialization`（评论区 IP 过滤）：**仅"开启 + 评论面板激活"** 才过滤，其它时刻原样返回。
- `AWEFeedChannelManager`（移除顶部标签）：**全关时直接 %orig**，不改变任何东西。
- `AWEVersionUpdateManager` / `AWEABTestManager`（屏蔽更新 / 禁热更新）：安全增强，默认开，可在设置关。
- `AWEOriginalAdModel` / 青少年弹窗 / 模板标签（净化）：默认关。
- `AWEModernLongPressPanelTableViewController`（原生保存/数据/识曲）：整段 `@try/@catch`，失败返回原生面板。

### 6) 编译但未安装（惰性、无运行影响）
- DY778 的 防撤回 / 编辑历史 / 特别关注·星牌 / 播放增强 / 消息 UI 等：源码在（保证链接完整），但安装入口未调用 → **运行时不生效**。

## 三、建议
1. 真实操作类（自动点赞/福袋/关注清理/续火花）**按需再开**，别常开，降风控。
2. AI/TikHub 的 Key 属个人凭据，仅本机 `NSUserDefaults` 保存，别外传。
3. 若某版本抖音类名变化导致闪退，`DYESafetyGuard` 连续 3 次会进安全模式自动跳过；也可在设置「安全」里手动退出/查看。
