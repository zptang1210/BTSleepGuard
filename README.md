<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="BlueFizz">
</p>

<h1 align="center">BlueFizz</h1>

<p align="center"><b>Airplane mode for a sleeping Mac</b></p>

<p align="center">
  BlueFizz is a macOS menu bar app that turns off Bluetooth and Wi-Fi when your Mac goes to sleep, and turns them back on when it wakes up.
</p>

> [!NOTE]
> **This is the experimental version of BlueFizz.** It brings along the tools it needs, so you don't have to install [Homebrew](https://brew.sh) first. So far it has only been tried on one Mac, so it needs more testing, especially on Macs without Homebrew. If something doesn't work, please [open an issue](https://github.com/zptang1210/BlueFizz/issues).
>
> If you just want to use BlueFizz, take the [regular version](https://github.com/zptang1210/BlueFizz#readme).

<p align="center">
  <a href="https://github.com/zptang1210/BlueFizz/releases/download/v0.3.0-beta.1/BlueFizz.dmg"><img src="docs/images/download-en.png" width="212" height="46" alt="Download for macOS"></a>
</p>

<p align="center">
  macOS 13 or later, Apple silicon<br>
  <b>English</b> | <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <img src="docs/images/demo-en.gif" width="640" alt="Animation: click the menu bar icon to open BlueFizz, then turn on Auto-disable Bluetooth and Auto-disable Wi-Fi. Close the lid and both go off, open it and both come back on.">
</p>

The name is **Blue**tooth, Wi-**Fi** and **zz**.

## Does this happen to you?

A sleeping Mac keeps using Bluetooth and Wi-Fi, and that can get in the way:

- **Your Mac grabs your headphones.** You close the lid and carry on listening on your phone, and the sleeping Mac connects to your headphones and interrupts the sound.
- **Your mouse wakes the Mac.** A Bluetooth mouse gets jostled in your bag, or someone bumps the desk, and the Mac is awake again.
- **The battery drains with the lid closed.** The Mac is warm when you take it out of your bag, or has lost a lot of charge overnight.
- **The Mac stays on your phone's hotspot.** The lid is closed, but it's still connected and uses up the phone's battery.
- **You leave your laptop in the car.** Even asleep, it keeps sending out a Bluetooth signal, and [thieves have used such signals](https://www.cbsnews.com/sanfrancisco/news/thieves-using-bluetooth-locator-apps-to-find-peoples-belongings-in-cars) to find laptops in parked cars.

## Two switches

Click the menu bar icon to see them. Turn on one, or both:

- **Auto-disable Bluetooth** turns Bluetooth off when your Mac sleeps and back on when it wakes. Your Mac won't grab your headphones, and a bumped mouse won't wake it.
- **Auto-disable Wi-Fi** turns Wi-Fi off when your Mac sleeps and back on when it wakes. The network won't wake your Mac, and your phone's hotspot is free. After waking, it may take a few seconds to reconnect.

With both on, your Mac sleeps in airplane mode. The menu bar icon shows which ones are on:

<div align="center">
<table>
  <tr>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-both-dark.png"><img src="docs/images/menubar-both.png" width="60" height="60" alt="Laptop with a solid Bluetooth sign and a solid Wi-Fi sign"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-bluetooth-dark.png"><img src="docs/images/menubar-bluetooth.png" width="60" height="60" alt="The Wi-Fi sign is gray"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-wifi-dark.png"><img src="docs/images/menubar-wifi.png" width="60" height="60" alt="The Bluetooth sign is gray"></picture></td>
    <td align="center" width="130"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-off-dark.png"><img src="docs/images/menubar-off.png" width="60" height="60" alt="Both signs are gray"></picture></td>
  </tr>
  <tr>
    <td align="center"><small>Both on</small></td>
    <td align="center"><small>Only Bluetooth</small></td>
    <td align="center"><small>Only Wi-Fi</small></td>
    <td align="center"><small>Both off</small></td>
  </tr>
</table>
</div>

## Installation

1. [Download the experimental version](https://github.com/zptang1210/BlueFizz/releases/download/v0.3.0-beta.1/BlueFizz.dmg), open the file, and drag BlueFizz onto the Applications folder next to it.
2. Open BlueFizz. The first time, macOS blocks it: click **Done**, then go to System Settings → Privacy & Security and click **Open Anyway** further down.
3. Click the <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/menubar-off-dark.png"><img src="docs/images/menubar-off.png" width="22" height="22" align="absmiddle" alt="BlueFizz"></picture> icon in the menu bar, then click **Install**. When macOS asks about Bluetooth, click **Allow**. When it asks about keystrokes, you can deny it.
4. Turn on the switches you want. That's it. If you want BlueFizz to start by itself after a restart, also turn on **Launch at Login** under **More**.

## FAQ

<details>
<summary><b>What's different from the regular version?</b></summary>

BlueFizz needs two small tools that others wrote, `blueutil` and `sleepwatcher`. The regular version gets them from Homebrew, so you have to install that first. The experimental version brings them along.

If you've already set up the regular version, BlueFizz goes on using the tools from Homebrew. To try the ones it brings along, choose More → Uninstall Everything… first, and then install the experimental version.

</details>

<details>
<summary><b>Why does my Mac keep connecting to my headphones while it's asleep?</b></summary>

Because Bluetooth stays on while the Mac sleeps, so it can connect to your headphones again at any time. macOS has no setting that turns Bluetooth off during sleep. Turn on Auto-disable Bluetooth in BlueFizz, and it won't happen again.

</details>

<details>
<summary><b>My MacBook loses a lot of battery overnight with the lid closed. What can I do?</b></summary>

Often it's Bluetooth or Wi-Fi that keeps waking the Mac. Turn on both switches, and they can't.

To see whether that's the reason, run this in Terminal:

```
pmset -g log | grep wifibt
```

`wifibt` is the chip that handles both Wi-Fi and Bluetooth. If you see many lines, that's probably it. If there are hardly any, it's something else, and BlueFizz won't help.

</details>

<details>
<summary><b>Does Bluetooth go off when I use my MacBook closed with an external display?</b></summary>

No. The Mac isn't asleep then, so Bluetooth and Wi-Fi stay on. They go off only when it really goes to sleep.

</details>

<details>
<summary><b>When is BlueFizz not a good fit?</b></summary>

- **You wake your Mac with a Bluetooth keyboard or mouse**, as on a Mac mini or an iMac. They can't wake it while Bluetooth is off. You'd have to press the power button, and it's good to have a wired keyboard at hand.
- **You want Find My to locate the Mac while it sleeps.** With Bluetooth or Wi-Fi off, it may not find it.
- **You want mail and iCloud to sync while the Mac sleeps.** With Wi-Fi off, that waits until it wakes up.
- **Your mouse or keyboard uses a USB receiver.** That isn't Bluetooth, so it can still wake the Mac.

</details>

<details>
<summary><b>What do I need?</b></summary>

- A Mac with Apple silicon (M1 or later); Intel Macs aren't supported
- macOS 13 or later

</details>

<details>
<summary><b>Why does macOS block it the first time?</b></summary>

Because BlueFizz hasn't been notarized by Apple yet. macOS blocks apps like that until you allow them. You only need to do this once for each version.

On macOS 13 and 14, you can right-click BlueFizz, choose **Open**, and click **Open** again.

If you prefer Terminal, this line does the same:

```
xattr -cr /Applications/BlueFizz.app
```

</details>

<details>
<summary><b>What are the two permissions macOS asks about?</b></summary>

- **Bluetooth:** please allow it, or BlueFizz can't turn Bluetooth off. If you clicked Don't Allow by mistake, turn on BlueFizz Helper in System Settings → Privacy & Security → Bluetooth.
- **Keystrokes:** BlueFizz doesn't need this, so you can deny it.

BlueFizz Helper, the one that is asking, is BlueFizz's background program. It notices when your Mac sleeps and wakes.

</details>

<details>
<summary><b>What does the installation add to my Mac?</b></summary>

- two small tools: `blueutil` (turns Bluetooth on and off) and `sleepwatcher` (notices sleep and wake; macOS shows it as BlueFizz Helper)
- a few small scripts and two background services; when macOS says that background items called BlueFizz Helper were added, that's them

Uninstalling removes all of it. If you use a `sleepwatcher` of your own to run scripts, it isn't affected.

</details>

<details>
<summary><b>Does it still work after I quit BlueFizz or restart my Mac?</b></summary>

No. BlueFizz only works while it's running, which is when its icon is in the menu bar. After you quit it, or restart your Mac without opening it again, it doesn't turn anything off.

To have it start by itself whenever you log in, turn on Launch at Login under More.

</details>

<details>
<summary><b>How do I update it?</b></summary>

Quit BlueFizz (More → Quit), then do steps 1 and 2 above with the new version, and click **Replace** when asked. Your settings stay as they are.

</details>

<details>
<summary><b>How do I uninstall it?</b></summary>

Click the menu bar icon and choose More → Uninstall Everything….

Don't just drag the app to the Trash, because the background services would stay behind. If you already did, download and open BlueFizz again, then choose Uninstall Everything….

If the app won't open, download this repository and run `bash Scripts/uninstall.sh` inside the folder.

</details>

<details>
<summary><b>How do I build it from source?</b></summary>

```
git clone -b experimental https://github.com/zptang1210/BlueFizz.git
cd BlueFizz
./Scripts/build_app.sh
cp -R dist/BlueFizz.app /Applications/
```

</details>

## License

[MIT](LICENSE). BlueFizz comes with [blueutil](https://github.com/toy/blueutil) (MIT) and [sleepwatcher](https://www.bernhard-baehr.de) (GPL-3.0 or later), two separate programs that others wrote. Their licenses and source code are in the [ThirdParty](ThirdParty) folder.
