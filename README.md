# DYEma

> 由 **DYYY / DY778 / DouyinAIHelper** 三个开源抖音 iOS 插件合并而成的自选功能增强插件。
> 只保留我们自己要的功能，其余模块仅保留编译符号、不激活。

- 目标 App：抖音 `Aweme`（`com.ss.iphone.ugc.Aweme`），兼容极速版 `com.ss.iphone.ugc.aweme.lite` / `AwemeHM`
- 系统：iOS 14.0+
- 方案：**rootless 越狱 / 自签注入 / TrollStore**
- 工程：Theos + Logos + Objective-C，零 `CydiaSubstrate` 依赖（沿用 DouyinAIHelper 的 Runtime Hook 体系）

---

## 一、功能集（按我们的选择，只做这些）

| # | 功能 | 说明 |
|---|------|------|
| 1 | **无水印下载 / 媒体保存** | 视频、图集、背景原声、高清头像一键保存，实时进度 |
| 2 | **直播实时人数 + 开播时长** | 直播间右上角实时在线人数；推荐页/直播间显示开播时长 |
| 3 | **本地刷礼 / 虚拟钻石 / 财富等级** | 仅本机界面渲染，官方大礼特效，零扣真钻 |
| 4 | **作品数据面板 + TikHub 播放量 + 发布时间/IP属地** | 作品卡展示播放/点赞/评论等，可配 TikHub Key 查真实播放量；播放页显示精确发布时间与属地 |
| 5 | **主页与作品数字自定义 + 伪装主页** | 本机显示的自定义数字；伪装主页仅本机渲染 |
| 6 | **一键识曲 + 自动续火花 + 聊天火花** | Shazam 识曲；自动续火花（时段控制）；聊天火花本地展示 |
| 7 | **防误触二次确认** | 关注 / 点赞 / 收藏二次确认弹窗 |
| 8 | **跳过疑似广告 + 首页推荐过滤** | 首页推荐流按广告标记过滤 |
| 9 | **关注清理 + 列表清理 + 缓存管理（打开抖音自动清理）** | 批量取关；长按清空推荐/收藏/喜欢；缓存管理，**默认开启启动自动清理** |
| 10 | **直播自动点赞 + 福袋助手** | 直播间双击开始自动点赞；自动参与普通福袋 |

> 「打开抖音自动清理缓存」：入口首次启动即写入默认值 `cache.enabled=YES`、`cache.onLaunch=YES`，即开即自动清理；用户可在设置里关掉。

**已排除（不激活）**：播放增强、消息防撤回、编辑历史、特别关注/星牌、AI 助手。这些模块的源码仍在工程里（为保证符号完整），但统一入口不调用其 Install，故不生效。

---

## 二、合并来源与目录

```
DYEma/
├─ Makefile              # Theos 工程，TWEAK_NAME=DYEma
├─ control               # 包信息（com.yn.dyema）
├─ DYEma.plist           # 注入过滤（Aweme / AwemeLite / AwemeHM）
├─ Sources/
│  ├─ DYEmaEntry.m       #  统一入口：只激活选中模块 + 种子化缓存开关
│  ├─ DAI/               # 来自 DouyinAIHelper（基底，DAI* 类）
│  └─ DY778/             # 来自 DY778（DY778* 类，移植直播/整理/缓存等）
├─ Vendor/
│  └─ DYYY-reference/    # DYYY 原始说明存档（三方血统，不参与编译）
├─ MERGE_MANIFEST.md     # 功能 → 源码文件 → 安装入口 对照表
└─ PORTING_NOTES.md      # 构建环境、编码、已知待办
```

三项目类前缀互不相同（`DYYY / DY778 / DAI`）、彼此零代码依赖，所以可安全编进同一个二进制，不冲突。

**设置入口**：抖音「我 → 右上角菜单 → 设置」里会出现两行，均属本插件：
- **DYEma** —— 主体（下载 / 作品数据 / 本地刷礼 / 伪装主页 / 识曲 / 防误触 / 关注清理 …，来自 DAI）
- **DYEma 增强** —— 直播/整理/缓存（实时人数·开播时长 / 自动点赞 / 福袋 / 数字自定义 / 聊天火花 / 列表清理 / 跳过广告 / 缓存管理，来自 DY778）

（长按视频画面还有快捷菜单：作品数据 / 无水印保存 / 一键识曲 / 打开 DYEma。）

---

## 三、构建（需 macOS + Theos）

> 本工程在 Windows 上已完成源码级装配；最终编译需 macOS + Theos（含 iOS SDK）。

```bash
# 1) 进入工程
cd DYEma

# 2) 打包（rootless）
make clean package
# 产物在 packages/ 下：com.yn.dyema_1.0.0_iphoneos-arm64.deb

# 3) 直接装到设备（先配置 THEOS_DEVICE_IP 与 SSH）
make package INSTALL=1
```

- 未装 Theos：参考 https://theos.dev 。建议用 roothide/theos 分支。
- 无越狱设备：用 TrollStore / 轻松签(ESign) / 全能签(SIGNFIX) 把生成的 `.dylib` 注入砸壳 IPA 后自签安装。
- 详细环境、编码与已知待办见 `PORTING_NOTES.md`。

---

## 四、说明与致谢

- 本工程仅为个人学习与本地娱乐用途整理，严禁倒卖或违法违规使用。
- 功能代码来自三个开源项目，版权与免责声明归各原作者：
  - **DYYY** — huami（`github.com/huami1314/DYYY`）
  - **DY778** — jijiang2333（`github.com/jijiang2333/DY778`，后续更新见 TG `@JiJiang_778`）
  - **DouyinAIHelper（虎渐渐抖音助手）** — hujj33-stack（`github.com/hujj33-stack/DouyinAIHelper`，基于 DYYY 二次开发）
- 合并工程 **DYEma** 由上述三者整合而来，仅作自用。

---

## 六、v2 变更（本轮已落地代码）

- **单一设置入口**：设置里只保留一条「DYEma」，点开是自绘的**干净分组列表**（SF Symbols 线性图标，**零 emoji**）；不再有第二条「DYEma 增强」。
- **无水印保存改用 DYYY 下载内核**：长按视频 → 「无水印保存」，走 `DYYYManager downloadMedia:`（取 `h264URL.originURLList` 无水印源 + 原声），图集回退 DAI 保存。内核文件在 `Sources/DYYY/`（纯 ObjC，无 Logos，不会自动 Hook 整个 App）。
- **自动续火花精简**：默认关闭；仅用户开启且在前台时才 `checkOnAppActive`，不后台轮询。
- **排除功能不激活**：播放增强 / 防撤回 / 编辑历史 / AI / 特别关注·星牌 均不安装入口（源码在但静默）。
- **Windows 也能出包**：见 `BUILD_FROM_WINDOWS.md`（GitHub Actions 一键 / WSL2+Theos / Mac）。
- 设置入口 → `Sources/DYEmaSettingsController.m`；下载桥 → `Sources/DYEmaDownloadBridge.m`；统一启动 → `Sources/DYEmaEntry.m`。
- **安全性（本轮新增）**：新增 `Sources/DYESafetyGuard.m` —— 崩溃防护 + 安全模式（连续崩 3 次自动跳过高风险 Hook，稳定 5 分钟清零）；所有模块安装用 `@try/@catch` 隔离。对齐当前在维护项目 `xingyou9/DYAll` 的 `DYYYSafetyGuard` 做法。
- **全项目去 emoji**：源码内 emoji / 装饰符号已清零（图标统一用 SF Symbols / 原生线性图标），界面从简。
- **伪装主页**：用 DAI 的"点别人头像 → 点图标伪装"，**无每日次数限制**（DY778/DYYY 无此功能）。
- **体积优化**：`-Os` + dead_strip + strip，默认靠链接期去死代码压体积；要更小可用 Makefile 里的 LITE 裁剪方案。
