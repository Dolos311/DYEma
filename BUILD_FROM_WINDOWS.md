# 在 Windows 上编译 DYEma（无 Mac 也能出包）

结论先说：**iOS 的 Theos 插件无法在纯 Windows 原生环境编译**。它需要 clang + iOS SDK + ld64 + ldid + Theos 工具链，Theos 官方只支持 **macOS 和 Linux**。所以有三条可行路线，任选其一：

---

## 方案 A（最省事）：GitHub Actions 云端编译 —— 已内置

本工程已带 `.github/workflows/build.yml`，用 **macOS runner** 编译，你在 Windows 上只需 push 代码。

1. 建一个 GitHub 仓库，把 `DYEma/` 整个推上去。
2. 打开仓库 **Actions → Build DYEma → Run workflow**。
3. 跑完在该次运行的 **Artifacts** 里下载 `DYEma-rootless`（含 `.deb` / `.dylib`）。

全程不占用你本地 Mac，Windows 浏览器即可。

---

## 方案 B：WSL2（Ubuntu）+ Theos —— 在 Windows 里本机 `make`

Theos 支持 Linux，所以用 WSL2 装一套 Ubuntu 就能在 Windows 里直接编译出 iOS 的 dylib/deb。

```bash
# 1) Windows 里启用 WSL2 并装 Ubuntu 22.04（管理员 PowerShell）
wsl --install -d Ubuntu-22.04

# 2) 进入 Ubuntu，装依赖
sudo apt update
sudo apt install -y git make clang file curl xz-utils libtinfo5 libncurses5 \
                    build-essential fakeroot dpkg ldid

# 3) 装 Theos
export THEOS=$HOME/theos
git clone --recursive https://github.com/theos/theos.git "$THEOS"
git clone --depth 1 https://github.com/theos/sdks.git "$THEOS/sdks"
echo 'export THEOS=$HOME/theos' >> ~/.bashrc
echo 'export PATH=$THEOS/bin:$PATH' >> ~/.bashrc

# 4) 编译（工程在 /mnt/d/Downloads/mok/DYEma）
cd /mnt/d/Downloads/mok/DYEma
make clean package FINALPACKAGE=1
# 产物：packages/com.yn.dyema_1.0.0_iphoneos-arm64.deb
```

注意：
- 在 `/mnt/d` 下编译较慢，可先 `cp -r` 到 Linux 家目录再编。
- 需要 `ldid`（对 dylib 伪签名）与 `dpkg`（打 deb），上面已装。
- 若报 SDK 版本问题，用 `theos/sdks` 里的 SDK 即可。

---

## 方案 C：真机 Mac

在 macOS 上装 Xcode 命令行工具 + Theos，`make clean package` 即可。

---

## 装到手机

- 越狱（rootless）：Sileo/Zebra 安装 `.deb`。
- 非越狱：TrollStore / 轻松签(ESign) / 全能签(SIGNFIX) 把 `.dylib` 注入砸壳抖音 IPA 后自签安装。

> 三个上游仓库本身也都带 `.github/workflows`，说明作者们就是用「GitHub Actions + macOS runner」出包的，方案 A 完全可行。
