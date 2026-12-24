[English](README.md) | **简体中文**

# BlueFizz

**合上盖子，就是飞行模式。**

BlueFizz 是一个 macOS 菜单栏工具：Mac 睡眠时自动关闭蓝牙，唤醒后自动恢复。Wi-Fi 也可以一起关。

名字由 **Blue**（Bluetooth）、**Fi**（Wi-Fi）和 **zz**（睡觉）拼成。v0.1.0 及更早的版本叫 BTSleepGuard。

## 你遇到过这些情况吗？

Mac 睡着以后，蓝牙和 Wi-Fi 还在工作，有时会添麻烦：

- **耳机被 Mac 抢走**：合上电脑，用手机接着听歌，睡着的 Mac 却自己连上耳机或音箱，把声音打断。
- **鼠标、键盘把 Mac 弄醒**：蓝牙鼠标在包里被挤到，或者桌子被碰了一下，Mac 就醒了。（用 USB 接收器的鼠标和键盘不走蓝牙，还是能唤醒 Mac。）
- **合着盖子也掉电**：从包里拿出来是热的，或者过了一晚电量少了一大截。常见的原因是蓝牙或 Wi-Fi 不断唤醒它。
- **Mac 一直占着手机热点**：盖子合上了，热点还连着，费手机的电。这一条要打开 Wi-Fi 的开关。

另外，睡着的笔记本还会往外发蓝牙信号，[有小偷靠这种信号](https://www.cbsnews.com/sanfrancisco/news/thieves-using-bluetooth-locator-apps-to-find-peoples-belongings-in-cars)找停着的车里有没有电脑。关掉蓝牙就没有信号可找了，但「查找」也会受影响，见下面的说明。

## 哪些情况不适合用

- **靠蓝牙键盘或鼠标唤醒 Mac**：比如 Mac mini、iMac，或者合着盖子外接显示器的 MacBook。蓝牙关着时它们叫不醒 Mac，要按电源键、打开盖子，或者用有线的键盘鼠标。
- **用 Apple Watch 解锁 Mac**：Mac 唤醒的那一刻就要用到蓝牙和 Wi-Fi，而 BlueFizz 这时才开始恢复它们，所以很可能解锁不了。这一点还没有实际测试过。
- **需要用「查找」定位睡眠中的 Mac**：关掉蓝牙后，离线的 Mac 发不出信号，附近的苹果设备也就找不到它。如果 Wi-Fi 也关掉，睡眠中的 Mac 完全无法定位。

## 两个开关

点菜单栏图标就能看到。两个开关一开始都是关的，互相独立：

- **自动关闭蓝牙**：主开关，上面大部分情况开它就够了。
- **自动关闭 Wi-Fi**：代价更大。Mac 睡眠时会离线，后台不再同步，「查找」也无法通过网络联系到它；唤醒后还要几秒钟重新连接。如果睡眠前 Wi-Fi 本来就是关的，唤醒后会保持关闭。

两个都打开，睡着的 Mac 就相当于进了飞行模式，macOS 自己没有这个功能。

BlueFizz 看的是 Mac 有没有真的睡着，而不是盖子有没有合上。插着电源、连着外接显示器的 MacBook，合上盖子也不会睡眠，所以蓝牙和 Wi-Fi 会保持打开，不影响你继续使用。等它真的睡眠了才会关，比如断开显示器，或者点苹果菜单里的「睡眠」。

菜单栏图标会显示这两个开关的状态：开着时，对应的蓝牙或 Wi-Fi 标志是实色；关着时是灰色。退出 BlueFizz 后，两个开关都会暂停，下次打开时恢复。如果没有退出就重启了电脑，即使菜单栏里还没有图标，它们也照常工作，因为负责开关的是一个后台服务。

如果 Mac 在睡眠时重启了，比如自动安装 macOS 更新，你一登录，两者就会自动恢复。登录之前蓝牙键盘可能用不了，所以没有内置键盘的 Mac 请先用线连上键盘再登录。

## 依赖

- 使用 Apple 芯片的 Mac（M1 或更新），不支持 Intel Mac
- macOS 13 (Ventura) 或更新版本。macOS 13 上还需要 Xcode，因为 Homebrew 没有为它准备现成的 `blueutil`，要当场编译
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher`（首次运行时，应用会补装缺少的）

## 安装

去本仓库的 [Releases](../../releases) 页面下载最新的 `.dmg`，双击挂载后把 `BlueFizz.app` 拖进 `Applications` 文件夹。

如果你装的是 BTSleepGuard，也是同样的步骤，然后打开一次 BlueFizz：它会沿用你的设置，让旧应用退出并移到废纸篓。

因为目前是 ad-hoc 签名、未经过 Apple 公证，第一次打开时会被 Gatekeeper 拦截，提示 Apple 无法检查它是否包含恶意软件。放行方法（只需一次）：

- **macOS 15 及更新版本**：看到提示后，打开“系统设置 → 隐私与安全性”，往下滚动，点“仍要打开”
- **macOS 13 和 14**：右键 app → “打开” → 弹窗里再次选择“打开”
- 任何版本也可以在终端执行：
  ```
  xattr -cr /Applications/BlueFizz.app
  ```

第一次打开时，在面板里点“一键安装”，装好需要的小工具。安装结束时，macOS 会就 `sleepwatcher`（负责检测睡眠和唤醒的小工具）问你：

- **能不能使用蓝牙**：请点“允许”，否则 BlueFizz 关不掉蓝牙。
- **能不能接收按键**：可以拒绝。这是 `sleepwatcher` 的另一项功能要用的，BlueFizz 用不到。

macOS 还会提示添加了后台项目，那就是下面说的两个后台服务，名字都显示为 `sleepwatcher`。

然后打开你想用的开关。每个开关第一次打开时，都会先说明有什么代价。

## 安装时会添加什么

在应用里点“一键安装”后，会为当前用户添加：

- Homebrew 的 `blueutil` 和 `sleepwatcher`（已经有的不会重复安装）
- 放在 `~/Library/Application Support/BTSleepGuard` 里的三个小脚本：睡眠时一个，唤醒时一个，还有一个用来检查蓝牙权限
- 一个在睡眠和唤醒时运行前两个脚本的后台服务：`~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.plist`
- 另一个只在登录时运行一下的服务：如果 Mac 在睡眠时重启过，它会把当时关掉的重新打开：`~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.login.plist`

这个文件夹和服务沿用了应用以前的名字，这样升级后你的设置和历史记录都还在。

如果你本来就在用 sleepwatcher 跑自己的脚本，两者可以同时工作。应用不会改动你的 `~/.sleep`、`~/.wakeup`，也不会动 Homebrew 的 sleepwatcher 服务。

v0.1.0 曾经把脚本放在这两个文件里。打开新版本时会自动迁移：如果文件内容与 v0.1.0 写入的完全一致，就删除；如果你改过，就原样保留，并提醒你自己删掉旧脚本那一段。

## 如果还是掉电

现在的 Mac 上 Wi-Fi 和蓝牙共用一颗芯片，无论哪一边唤醒了电脑，macOS 记录的唤醒原因都是 `wifibt`。所以如果蓝牙已经关了、电脑还是频繁被唤醒，多半是 Wi-Fi 那一半在起作用。可以这样查看睡眠期间是什么唤醒了电脑：

```
pmset -g log | grep wifibt
```

以 `ARPT/`（Wi-Fi 设备）结尾的记录，例如 `E_RX_IP_PACKET`、`E_TKO_TCP_DATA`，就是 Wi-Fi 引起的唤醒。如果开着自动关闭蓝牙后仍能看到这类记录，就把 Wi-Fi 的开关也打开。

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

在应用里选择“更多 → 完全卸载…”。如果应用打不开，就下载本仓库（**Code → Download ZIP**），解压后在文件夹里运行：

```
bash Scripts/uninstall.sh
```

如果你已经直接从“应用程序”文件夹里把应用删了，就不会再自动关闭任何东西，但那两个后台服务还留着。运行上面的脚本可以清理掉，重新打开 BlueFizz 再从里面卸载也可以。

两种方式都只移除应用自己添加的东西。`blueutil` 和 `sleepwatcher` 只有在当初是由应用安装的情况下才会被卸载。v0.1.0 没有记录这一点，所以从 v0.1.0 升级上来的会保留。如果不需要它们，可以运行：

```
brew uninstall blueutil sleepwatcher
```
