[English](README.md) | **简体中文**

# BTSleepGuard

一个 macOS 菜单栏工具：Mac 进入睡眠时自动关闭蓝牙，唤醒时自动恢复。也可以选择对 Wi-Fi 做同样的处理。

## 蓝牙，以及可选的 Wi-Fi

弹出面板里有两个互相独立的开关：

- **自动关闭蓝牙** —— 主开关。合盖后蓝牙仍在后台活动，是最常被提到的睡眠掉电原因。
- **自动关闭 Wi-Fi** —— 默认关闭。现在的 Mac 上 Wi-Fi 和蓝牙共用一颗芯片，无论哪一边唤醒了电脑，macOS 记录的唤醒原因都是 `wifibt`。所以如果蓝牙已经关了、电脑还是频繁被唤醒，多半是 Wi-Fi 那一半在起作用。

可以这样查看睡眠期间是什么唤醒了电脑：

```
pmset -g log | grep wifibt
```

以 `ARPT/`（Wi-Fi 设备）结尾的记录，例如 `E_RX_IP_PACKET`、`E_TKO_TCP_DATA`，就是 Wi-Fi 引起的唤醒。如果开着自动关闭蓝牙后仍能看到这类记录，就把 Wi-Fi 的开关也打开。

Wi-Fi 之所以需要单独开启，是因为代价更大：关掉 Wi-Fi 后，睡眠中的 Mac 处于离线状态，后台不再同步，「查找」也无法通过网络联系到它；唤醒后 Wi-Fi 还需要几秒钟重新连接。如果睡眠前 Wi-Fi 本来就是关的，唤醒后会保持关闭。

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
