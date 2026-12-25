<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="BlueFizz">
</p>

<h1 align="center">BlueFizz</h1>

<p align="center"><b>合上盖子，就是飞行模式</b></p>

<p align="center">
  BlueFizz 是一个 macOS 菜单栏工具：<br>
  Mac 睡眠时自动关闭蓝牙和 Wi-Fi，唤醒后自动恢复。
</p>

> [!NOTE]
> **这是 BlueFizz 的实验版。** 需要的工具它都自带了，不用先装 [Homebrew](https://brew.sh)。目前只在一台 Mac 上试过，还需要更多测试，尤其是在没装过 Homebrew 的 Mac 上。遇到问题，欢迎[提 issue](https://github.com/zptang1210/BlueFizz/issues)。
>
> 只是想正常使用的话，请用[正式版](https://github.com/zptang1210/BlueFizz/blob/main/README.zh-CN.md)。

<p align="center">
  <a href="https://github.com/zptang1210/BlueFizz/releases/download/v0.3.0-beta.1/BlueFizz.dmg"><img src="docs/images/download-zh.png" width="212" height="46" alt="下载 macOS 版"></a>
</p>

<p align="center">
  需要 macOS 13 或更新版本，Apple 芯片<br>
  <a href="README.md">English</a> | <b>简体中文</b>
</p>

<p align="center">
  <img src="docs/images/demo-zh.gif" width="640" alt="动图：点菜单栏图标打开 BlueFizz，依次打开“自动关闭蓝牙”和“自动关闭 Wi-Fi”。合上盖子，两个都自动关闭；打开盖子，自动恢复。">
</p>

名字由 **Blue**（Bluetooth）、**Fi**（Wi-Fi）和 **zz**（睡觉）拼成。

## 你遇到过这些情况吗？

Mac 睡着以后，蓝牙和 Wi-Fi 还在工作，有时会添麻烦：

- **耳机被 Mac 抢走**：合上电脑，用手机接着听歌，睡着的 Mac 却自己连上耳机，把声音打断。
- **鼠标把 Mac 弄醒**：蓝牙鼠标在包里被挤到，或者桌子被碰了一下，Mac 就醒了。
- **合着盖子也掉电**：从包里拿出来是热的，或者过了一晚电量少了一大截。
- **Mac 一直占着手机热点**：盖子合上了，热点还连着，费手机的电。
- **电脑留在车里不放心**：睡着的笔记本还在往外发蓝牙信号，[有小偷靠这种信号](https://www.cbsnews.com/sanfrancisco/news/thieves-using-bluetooth-locator-apps-to-find-peoples-belongings-in-cars)找车里有没有电脑。

## 两个开关

点菜单栏图标就能看到，可以只开一个，也可以都开：

- **自动关闭蓝牙**：Mac 睡眠时关掉蓝牙，唤醒后恢复。耳机不会被抢走，碰到鼠标也不会把 Mac 弄醒。
- **自动关闭 Wi-Fi**：Mac 睡眠时关掉 Wi-Fi，唤醒后恢复。网络不会把 Mac 唤醒，也不会占着手机热点。唤醒后可能要几秒钟才能重新连上。

两个都开，睡着的 Mac 就是飞行模式。看菜单栏图标就知道开了哪个：

<div align="center">
<table>
  <tr>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-both-dark.png"><img src="docs/images/menubar-both.png" width="60" height="60" alt="蓝牙和 Wi-Fi 标志都是实色"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-bluetooth-dark.png"><img src="docs/images/menubar-bluetooth.png" width="60" height="60" alt="Wi-Fi 标志是灰色"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-wifi-dark.png"><img src="docs/images/menubar-wifi.png" width="60" height="60" alt="蓝牙标志是灰色"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-off-dark.png"><img src="docs/images/menubar-off.png" width="60" height="60" alt="两个标志都是灰色"></picture></td>
  </tr>
  <tr>
    <td align="center"><small>两个都开</small></td>
    <td align="center"><small>只开蓝牙</small></td>
    <td align="center"><small>只开 Wi&#8209;Fi</small></td>
    <td align="center"><small>两个都关</small></td>
  </tr>
</table>
</div>

## 安装

1. [下载实验版](https://github.com/zptang1210/BlueFizz/releases/download/v0.3.0-beta.1/BlueFizz.dmg)，打开下载好的文件，把里面的 BlueFizz 拖到旁边的 Applications 文件夹里。
2. 打开 BlueFizz。第一次会被 macOS 拦下：点“完成”，再到“系统设置 → 隐私与安全性”，在靠下的位置点“仍要打开”。
3. 点菜单栏里的 <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-off-dark.png"><img src="docs/images/menubar-off.png" width="22" height="22" align="absmiddle" alt="BlueFizz"></picture> 图标，点“一键安装”。macOS 问能不能用蓝牙，点“允许”；问能不能接收按键，拒绝就行。
4. 打开你想用的开关，就好了。想让 BlueFizz 每次开机都自动运行，再打开“更多”里的“开机自动启动”。

## 常见问题

<details>
<summary><b>和正式版有什么不同？</b></summary>

BlueFizz 要用到两个别人写的小工具：`blueutil` 和 `sleepwatcher`。正式版通过 Homebrew 安装它们，所以要先装 Homebrew；实验版直接自带。

如果你已经装好了正式版，换成实验版后，BlueFizz 会继续用 Homebrew 的工具。想试自带的，先选“更多 → 完全卸载…”，再装实验版。

</details>

<details>
<summary><b>合上盖子后，耳机为什么还会自动连上 Mac？</b></summary>

因为 Mac 睡着时蓝牙还开着，随时可能又连上你的耳机。macOS 没有“睡眠时关闭蓝牙”的设置，打开 BlueFizz 的“自动关闭蓝牙”就行。

</details>

<details>
<summary><b>合着盖子，一晚上掉很多电怎么办？</b></summary>

常常是蓝牙或 Wi-Fi 在不断唤醒电脑。把两个开关都打开，它们就唤醒不了了。

想确认是不是这个原因，可以在“终端”里运行：

```
pmset -g log | grep wifibt
```

`wifibt` 是蓝牙和 Wi-Fi 共用的芯片。显示很多行，多半就是它；几乎没有，那就是别的原因，BlueFizz 帮不上忙。

</details>

<details>
<summary><b>合上盖子用外接显示器时，蓝牙会断开吗？</b></summary>

不会。这时 Mac 没有睡着，蓝牙和 Wi-Fi 都还开着。等它真的睡了才会关。

</details>

<details>
<summary><b>哪些情况不适合用？</b></summary>

- **靠蓝牙键盘或鼠标唤醒 Mac**，比如 Mac mini 和 iMac：蓝牙关着时叫不醒，要按电源键，最好备一个有线键盘。
- **要用「查找」定位睡着的 Mac**：关掉蓝牙或 Wi-Fi 后，可能就找不到它了。
- **希望 Mac 睡着时还收邮件、同步 iCloud**：关掉 Wi-Fi 后，要等唤醒才会继续。
- **鼠标或键盘用的是 USB 接收器**：它们不走蓝牙，BlueFizz 管不到，还是会唤醒 Mac。

</details>

<details>
<summary><b>需要什么样的 Mac？</b></summary>

- Apple 芯片（M1 或更新），不支持 Intel
- macOS 13 或更新版本

</details>

<details>
<summary><b>第一次打开，为什么会被拦下？</b></summary>

因为 BlueFizz 还没有经过苹果的公证，macOS 会先拦下这样的应用，要你自己放行。每个版本只需要一次。

macOS 13 和 14 上，可以右键点 BlueFizz，选“打开”，再点一次“打开”。

习惯用“终端”的话，也可以运行这一行来放行：

```
xattr -cr /Applications/BlueFizz.app
```

</details>

<details>
<summary><b>安装时 macOS 问的两个权限是什么？</b></summary>

- **使用蓝牙**：要允许，不然关不掉蓝牙。不小心点了“不允许”，可以在“系统设置 → 隐私与安全性 → 蓝牙”里打开“BlueFizz Helper”。
- **接收按键**：BlueFizz 用不到，拒绝就行。

提问的“BlueFizz Helper”是 BlueFizz 的后台程序，负责检测睡眠和唤醒。

</details>

<details>
<summary><b>安装时会往电脑里加什么？</b></summary>

- 两个小工具：`blueutil`（开关蓝牙）和 `sleepwatcher`（检测睡眠和唤醒，macOS 里显示为“BlueFizz Helper”）
- 几个小脚本和两个后台服务。macOS 提示添加了后台项目“BlueFizz Helper”，说的就是它们

卸载时会一起清掉。如果你自己也装了 `sleepwatcher` 跑脚本，不受影响。

</details>

<details>
<summary><b>退出 BlueFizz 或重启电脑后，还会自动关吗？</b></summary>

不会。BlueFizz 只在运行时起作用，也就是菜单栏里有它的图标的时候。退出后，或者重启后还没打开它时，蓝牙和 Wi-Fi 都不会被关掉。

想让它每次开机都自动运行，在“更多”里打开“开机自动启动”。

</details>

<details>
<summary><b>怎么更新？</b></summary>

先退出 BlueFizz（更多 → 退出），再按上面的第 1、2 步装新版本，问到时点“替换”。你的设置都会保留。

</details>

<details>
<summary><b>怎么卸载？</b></summary>

点菜单栏图标，选择“更多 → 完全卸载…”。

不要直接把应用拖进废纸篓，那样后台服务会留下来。已经拖了也没关系：重新下载并打开 BlueFizz，再选“完全卸载…”。

应用打不开的话，可以下载本仓库，在文件夹里运行 `bash Scripts/uninstall.sh`。

</details>

<details>
<summary><b>怎么从源码构建？</b></summary>

```
git clone -b experimental https://github.com/zptang1210/BlueFizz.git
cd BlueFizz
./Scripts/build_app.sh
cp -R dist/BlueFizz.app /Applications/
```

</details>

## 许可证

[MIT](LICENSE)。BlueFizz 自带的 [blueutil](https://github.com/toy/blueutil)（MIT）和 [sleepwatcher](https://www.bernhard-baehr.de)（GPL-3.0 或更新版本）是别人写的独立程序，它们的许可证和源代码在 [ThirdParty](ThirdParty) 文件夹里。
