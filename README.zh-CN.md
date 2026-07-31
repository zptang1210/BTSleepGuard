[English](README.md) | **简体中文**

# BTSleepGuard

一个 macOS 菜单栏工具：Mac 进入睡眠时自动关闭蓝牙，唤醒时自动恢复。

## 依赖

- macOS 13 (Ventura) 或更新版本
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher`（首次运行时应用会自动引导安装）

## 安装

去本仓库的 [Releases](../../releases) 页面下载最新的 `.dmg`，双击挂载后把 `BTSleepGuard.app` 拖进 `Applications` 文件夹。

因为目前是 ad-hoc 签名、未经过 Apple 公证，首次双击会被 Gatekeeper 拦截，提示"无法打开，因为 Apple 无法检查其是否包含恶意软件"。解决办法二选一：

- 右键 app → "打开" → 弹窗里再次选择"打开"（只需第一次）
- 或终端执行：
  ```
  xattr -cr /Applications/BTSleepGuard.app
  ```

## 从源码构建

```
swift build -c release
```

或者用脚本生成签名过的 `.app` bundle：

```
./Scripts/build_app.sh
cp -R dist/BTSleepGuard.app /Applications/
```

## 卸载

```
./Scripts/uninstall.sh
```
