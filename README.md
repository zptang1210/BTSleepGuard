**English** | [简体中文](README.zh-CN.md)

# BlueFizz

**Your Mac sleeps. So do Bluetooth and Wi-Fi.**

A macOS menu bar app: automatically turns Bluetooth off when your Mac sleeps, and restores it on wake. It can optionally do the same for Wi-Fi.

The name is **Blue**tooth, Wi-**Fi** and **zz**. Up to v0.1.0 the app was called BTSleepGuard.

## Bluetooth, and optionally Wi-Fi

The popover has two independent switches:

- **Auto-disable Bluetooth** — the main one. Bluetooth activity while the lid is closed is the most commonly reported cause of sleep battery drain.
- **Auto-disable Wi-Fi** — off by default. On current Macs, Wi-Fi and Bluetooth share a single combo chip, and macOS reports a wake caused by either one as `wifibt`. So if the Mac keeps waking with Bluetooth already off, the Wi-Fi half is the likely source.

To check, look at what woke the Mac while it was asleep:

```
pmset -g log | grep wifibt
```

Entries that end in `ARPT/` (the Wi-Fi device) — for example `E_RX_IP_PACKET` or `E_TKO_TCP_DATA` — are Wi-Fi wakes. If you still see those with Bluetooth auto-disable on, turn on the Wi-Fi switch too.

Wi-Fi is a separate opt-in because it costs more: with Wi-Fi off, a sleeping Mac is offline, so nothing syncs in the background and Find My can't reach it over the network. Wi-Fi also takes a few seconds to reconnect after wake. A Wi-Fi that was already off before sleep is left off on wake.

The menu bar icon shows both switches: the Bluetooth sign and the Wi-Fi sign are each solid while their switch is on, and gray while it is off.

## Requirements

- macOS 13 (Ventura) or later
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher` (the app installs whichever is missing on first run)

## What setup adds

Clicking Install in the app adds, for your user account only:

- `blueutil` and `sleepwatcher` from Homebrew, if you don't have them yet
- two scripts in `~/Library/Application Support/BTSleepGuard`
- a background service that runs them on sleep and wake: `~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.plist`

The folder and the service still go by the app's former name, so that updating keeps your settings and history.

If you already use sleepwatcher with scripts of your own, both work side by side. The app doesn't touch your `~/.sleep` and `~/.wakeup`, or Homebrew's sleepwatcher service.

v0.1.0 did keep its scripts in those two files. When you open a newer version, it moves that setup over and deletes the files if they are exactly what v0.1.0 wrote. If you had changed them, it leaves them alone and asks you to take the old script out yourself.

## Installation

Download the latest `.dmg` from this repo's [Releases](../../releases) page, mount it, and drag `BlueFizz.app` into `Applications`.

If you have BTSleepGuard installed, do the same and open BlueFizz once. It takes over your settings, quits the old app and moves it to the Trash.

The app is currently ad-hoc signed and not notarized by Apple, so the first launch will be blocked by Gatekeeper with "can't be opened because Apple cannot check it for malicious software." Two ways around this:

- Right-click the app → "Open" → choose "Open" again in the dialog (only needed once)
- Or run in Terminal:
  ```
  xattr -cr /Applications/BlueFizz.app
  ```

## Building from source

```
swift build -c release
```

Or use the script to produce a signed `.app` bundle:

```
./Scripts/build_app.sh
cp -R dist/BlueFizz.app /Applications/
```

## Uninstalling

In the app, choose More → Uninstall Everything…. If the app won't open, run:

```
./Scripts/uninstall.sh
```

Either way, only what the app added is removed. `blueutil` and `sleepwatcher` are uninstalled only if setup had installed them. v0.1.0 didn't keep track of that, so if you started out with it, they stay. If you don't need them:

```
brew uninstall blueutil sleepwatcher
```
