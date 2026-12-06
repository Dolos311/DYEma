#
#  DYEma  ——  DYYY / DY778 / DouyinAIHelper 三项目合并版
#  构建：macOS + Theos（rootless 方案），iOS 14.0+
#    make clean package
#  安装到设备（已配置 THEOS_DEVICE_IP）：make package INSTALL=1
#
ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:14.0
THEOS ?= $(HOME)/theos

export THEOS_PACKAGE_SCHEME = rootless
export DEBUG = 0
FINALPACKAGE = 1
PACKAGE_VERSION = 1.0.0
INSTALL_TARGET_PROCESSES = Aweme

DYEma_BUILD_TIME := $(shell TZ=Asia/Shanghai date '+%Y-%m-%d_%H:%M')

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = DYEma

# 统一入口 + 设置页 + 下载桥 + DAI 全部模块 + DY778 全部模块（排除自带构造函数的 DY778Entry.m）+ DYYY 下载内核
DYEma_FILES = $(wildcard Sources/*.m) $(wildcard Sources/*.xm) \
	$(wildcard Sources/DAI/*.m) \
	$(filter-out Sources/DY778/DY778Entry.m,$(wildcard Sources/DY778/*.m)) \
	$(wildcard Sources/DYYY/*.m)

DYEma_CFLAGS = -fobjc-arc -w -Os -fvisibility=hidden -ffunction-sections -fdata-sections \
	-ISources -ISources/DAI -ISources/DY778 -ISources/DYYY \
	-DDAI_VERSION=\"1.0.0\" \
	-DDAI_BUILD_TIME=\"$(DYEma_BUILD_TIME)\" \
	-DDY778_BUILD_TIME=\"$(DYEma_BUILD_TIME)\"

DYEma_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore \
	AVFoundation AVFAudio Photos WebKit AVKit QuickLook \
	UserNotifications ImageIO JavaScriptCore \
	CoreMedia CoreAudio MobileCoreServices

DYEma_LIBRARIES = sqlite3
# -Os 体积优先；dead_strip 去掉未引用代码/类；-x 去掉本地符号（FINALPACKAGE=1 还会再 strip 一次）
DYEma_LDFLAGS = -lobjc -weak_framework AVFAudio -Wl,-dead_strip -Wl,-x
DYEma_LOGOS_DEFAULT_GENERATOR = internal

export THEOS_STRICT_LOGOS = 0
export ERROR_ON_WARNINGS = 0

include $(THEOS_MAKE_PATH)/tweak.mk

after-install::
	install.exec "killall -9 Aweme 2>/dev/null || true"

# ---------------------------------------------------------------------------
# 【体积更小 · 可选 LITE 裁剪】默认保留全部 .m 以保证链接完整 + 靠 -Os/dead_strip/strip 去死代码。
# 若要把未用模块的代码彻底剔除（dylib 更小），把上面 DYEma_FILES 换成下面这份，然后编译，
# 按缺符号报错逐个决定“补回文件 / 去掉引用”（重点看 DY778Settings.m 与 DAISettingsController.m）。
#
# DYEma_FILES = $(wildcard Sources/*.m) \
#   $(filter-out \
#     Sources/DAI/DAIPlaybackEnhance.m Sources/DAI/DAIRecallGuard.m Sources/DAI/DAIApiClient.m Sources/DAI/DAIVoiceForwarder.m \
#     Sources/DY778/DY778Entry.m Sources/DY778/DY778Recall%.m Sources/DY778/DY778Edit%.m \
#     Sources/DY778/DY778Message%.m Sources/DY778/DY778CommentBridge.m Sources/DY778/DY778Playback%.m \
#     Sources/DY778/DY778DefaultPlayback.m Sources/DY778/DY778Radar%.m Sources/DY778/DY778Fans%.m \
#     Sources/DY778/DY778LivePreview.m Sources/DY778/DY778Avatar.m Sources/DY778/DY778Confirm%.m \
#     , $(wildcard Sources/DAI/*.m) $(wildcard Sources/DY778/*.m)) \
#   $(wildcard Sources/DYYY/*.m)
# ---------------------------------------------------------------------------

