**English** | [简体中文](README.zh-CN.md)

# BlueFizz

**Airplane mode for a sleeping Mac.**

BlueFizz is a macOS menu bar app that turns Bluetooth off when your Mac goes to sleep and back on when it wakes up. It can do the same for Wi-Fi.

The name is **Blue**tooth, Wi-**Fi** and **zz**. Up to v0.1.0 the app was called BTSleepGuard.

## Does this happen to you?

A sleeping Mac keeps using Bluetooth and Wi-Fi, and that can get in the way:

- **Your Mac grabs your headphones.** You close the lid and carry on listening on your phone, and the sleeping Mac connects to your headphones or speaker and interrupts the sound.
- **Your mouse or keyboard wakes the Mac.** A Bluetooth mouse gets jostled in your bag, or someone bumps the desk, and the Mac is awake again. (A mouse or keyboard with a USB receiver doesn't use Bluetooth, so it can still wake the Mac.)
- **The battery drains with the lid closed.** The Mac is warm when you take it out of your bag, or has lost a lot of charge overnight. Often it's Bluetooth or Wi-Fi that keeps waking it.
- **The Mac stays on your phone's hotspot.** The lid is closed, but the Mac is still connected and uses up the phone's battery. This one needs the Wi-Fi switch.

A sleeping laptop also keeps sending out a Bluetooth signal, and [thieves have used such signals](https://www.cbsnews.com/sanfrancisco/news/thieves-using-bluetooth-locator-apps-to-find-peoples-belongings-in-cars) to find laptops in parked cars. With Bluetooth off there is nothing to pick up, but that affects Find My too, as described below.

## When it's not a good fit

- **You wake your Mac with a Bluetooth keyboard or mouse**, for example a Mac mini, an iMac, or a closed MacBook connected to a display. They can't wake it while Bluetooth is off. You'd have to press the power button, open the lid, or use a wired keyboard or mouse.
- **You unlock your Mac with an Apple Watch.** That needs Bluetooth and Wi-Fi at the very moment the Mac wakes up, and BlueFizz only starts turning them back on then. It will probably fail, but this hasn't been tested yet.
- **You want Find My to locate the Mac while it sleeps.** With Bluetooth off, an offline Mac can't send the signal that lets nearby Apple devices find it. With Wi-Fi off as well, a sleeping Mac can't be located at all.

## The two switches

Click the menu bar icon to get to them. Both start out off, and each works on its own:

- **Auto-disable Bluetooth** is the main one, and enough for most of the situations above.
- **Auto-disable Wi-Fi** costs more: the Mac is offline while it sleeps, so nothing syncs in the background and Find My can't reach it over the network. It also takes a few seconds to reconnect after wake. A Wi-Fi that was already off before sleep is left off on wake.

With both on, a sleeping Mac is in airplane mode, something macOS doesn't offer by itself.

BlueFizz goes by whether the Mac is really asleep, not by the lid. A MacBook that is plugged in and connected to an external display stays awake when you close the lid, so Bluetooth and Wi-Fi stay on and you can keep working. They go off once the Mac does go to sleep, for example when you disconnect the display or choose Sleep from the Apple menu.

The menu bar icon shows both switches: the Bluetooth sign and the Wi-Fi sign are each solid while their switch is on, and gray while it is off. Quitting BlueFizz pauses both until you open it again. If you restart the Mac without quitting, they keep working even while the icon isn't there, because a background service does the switching.

If the Mac restarts while it is asleep, for example to install a macOS update, both come back on right after you log in. Until then, a Bluetooth keyboard may not work, so on a Mac without a built-in one, connect it with its cable to log in.

## Requirements

- A Mac with Apple silicon (M1 or later); Intel Macs aren't supported
- macOS 13 (Ventura) or later. On macOS 13 you also need Xcode, because Homebrew has no ready-made `blueutil` for it and has to build it
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher` (the app installs whichever is missing on first run)

## Installation

Download the latest `.dmg` from this repo's [Releases](../../releases) page, mount it, and drag `BlueFizz.app` into `Applications`.

If you have BTSleepGuard installed, do the same and open BlueFizz once. It takes over your settings, quits the old app and moves it to the Trash.

The app is currently ad-hoc signed and not notarized by Apple, so Gatekeeper blocks the first launch with a warning that Apple cannot check it for malicious software. To allow it (only needed once):

- **macOS 15 or later:** after the warning, go to System Settings → Privacy & Security, scroll down and click "Open Anyway"
- **macOS 13 and 14:** right-click the app → "Open" → choose "Open" again in the dialog
- Or, on any version, run in Terminal:
  ```
  xattr -cr /Applications/BlueFizz.app
  ```

On first launch, click **Install** in the popover to add the helper tools. At the end, macOS asks you about `sleepwatcher`, the tool that notices when your Mac sleeps and wakes:

- **May it use Bluetooth?** Click Allow, or BlueFizz can't turn Bluetooth off.
- **May it receive keystrokes?** You can deny this. `sleepwatcher` asks because of another feature, one that BlueFizz doesn't use.

macOS also tells you that background items were added. Those are the two services described below, both listed as `sleepwatcher`.

Then turn on the switches you want. The first time you turn one on, it tells you what you give up.

## What setup adds

Clicking Install in the app adds, for your user account only:

- `blueutil` and `sleepwatcher` from Homebrew, if you don't have them yet
- three small scripts in `~/Library/Application Support/BTSleepGuard`: one for sleep, one for wake, and one that checks the Bluetooth permission
- a background service that runs the first two when your Mac sleeps and wakes: `~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.plist`
- a second one that runs only for a moment when you log in, and turns back on what was off if the Mac restarted while it was asleep: `~/Library/LaunchAgents/com.zhipengtang.btsleepguard.sleepwatcher.login.plist`

The folder and the services still go by the app's former name, so that updating keeps your settings and history.

If you already use sleepwatcher with scripts of your own, both work side by side. The app doesn't touch your `~/.sleep` and `~/.wakeup`, or Homebrew's sleepwatcher service.

v0.1.0 did keep its scripts in those two files. When you open a newer version, it moves that setup over and deletes the files if they are exactly what v0.1.0 wrote. If you had changed them, it leaves them alone and asks you to take the old script out yourself.

## If the battery still drains

On current Macs, Wi-Fi and Bluetooth share a single combo chip, and macOS reports a wake caused by either one as `wifibt`. So if the Mac keeps waking with Bluetooth already off, the Wi-Fi half is the likely source. To check, look at what woke the Mac while it was asleep:

```
pmset -g log | grep wifibt
```

Entries that end in `ARPT/` (the Wi-Fi device) — for example `E_RX_IP_PACKET` or `E_TKO_TCP_DATA` — are Wi-Fi wakes. If you still see those with Bluetooth auto-disable on, turn on the Wi-Fi switch too.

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

In the app, choose More → Uninstall Everything…. If the app won't open, download this repository (**Code → Download ZIP**), unpack it, and run this inside the folder:

```
bash Scripts/uninstall.sh
```

If you have already deleted the app from the Applications folder, nothing gets switched off any more, but the background services are still there. The script removes them, and so does opening BlueFizz again and uninstalling it from there.

Either way, only what the app added is removed. `blueutil` and `sleepwatcher` are uninstalled only if setup had installed them. v0.1.0 didn't keep track of that, so if you started out with it, they stay. If you don't need them:

```
brew uninstall blueutil sleepwatcher
```
