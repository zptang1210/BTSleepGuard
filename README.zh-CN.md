[English](README.md) | **简体中文**

# BlueFizz

**Mac 睡了，蓝牙和 Wi-Fi 也睡。**

一个 macOS 菜单栏工具：Mac 进入睡眠时自动关闭蓝牙，唤醒时自动恢复。也可以选择对 Wi-Fi 做同样的处理。

名字由 **Blue**（Bluetooth）、**Fi**（Wi-Fi）和 **zz**（睡觉）拼成。v0.1.0 及更早的版本叫 BTSleepGuard。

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

菜单栏图标会显示这两个开关的状态：开着时，对应的蓝牙或 Wi-Fi 标志是实色；关着时是灰色。

## 依赖

- macOS 13 (Ventura) 或更新版本
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher`（首次运行时，应用会补装缺少的）

## 安装时会添加什么

在应用里点“一键安装”后，会为当前用户添加：

- Homebrew 的 `blueutil` 和 `sleepwatcher`（已经有的不会重复安装）
- 放在 `~/Library/Application Support/BTSleepGuard` 里的两个脚本
- 一个在睡眠和唤醒时运行这两个脚本的后台服务：`~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.plist`

这个文件夹和服务沿用了应用以前的名字，这样升级后你的设置和历史记录都还在。

如果你本来就在用 sleepwatcher 跑自己的脚本，两者可以同时工作。应用不会改动你的 `~/.sleep`、`~/.wakeup`，也不会动 Homebrew 的 sleepwatcher 服务。

v0.1.0 曾经把脚本放在这两个文件里。打开新版本时会自动迁移：如果文件内容与 v0.1.0 写入的完全一致，就删除；如果你改过，就原样保留，并提醒你自己删掉旧脚本那一段。

## 安装

去本仓库的 [Releases](../../releases) 页面下载最新的 `.dmg`，双击挂载后把 `BlueFizz.app` 拖进 `Applications` 文件夹。

如果你装的是 BTSleepGuard，也是同样的步骤，然后打开一次 BlueFizz：它会沿用你的设置，让旧应用退出并移到废纸篓。

因为目前是 ad-hoc 签名、未经过 Apple 公证，首次双击会被 Gatekeeper 拦截，提示"无法打开，因为 Apple 无法检查其是否包含恶意软件"。解决办法二选一：

- 右键 app → "打开" → 弹窗里再次选择"打开"（只需第一次）
- 或终端执行：
  ```
  xattr -cr /Applications/BlueFizz.app
  ```

## 从源码构建

```
swift build -c release
```

或者用脚本生成签名过的 `.app` bundle：

```
./Scripts/build_app.sh
cp -R dist/BlueFizz.app /Applications/
```

## 卸载

在应用里选择“更多 → 完全卸载…”。如果应用打不开，就运行：

```
./Scripts/uninstall.sh
```

两种方式都只移除应用自己添加的东西。`blueutil` 和 `sleepwatcher` 只有在当初是由应用安装的情况下才会被卸载。v0.1.0 没有记录这一点，所以从 v0.1.0 升级上来的会保留。如果不需要它们，可以运行：

```
brew uninstall blueutil sleepwatcher
```
