**English** | [简体中文](README.zh-CN.md)

# BTSleepGuard

A macOS menu bar app: automatically turns Bluetooth off when your Mac sleeps, and restores it on wake. It can optionally do the same for Wi-Fi.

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

## Requirements

- macOS 13 (Ventura) or later
- [Homebrew](https://brew.sh)
- `blueutil` + `sleepwatcher` (the app bootstraps these automatically on first run)

## Installation

Download the latest `.dmg` from this repo's [Releases](../../releases) page, mount it, and drag `BTSleepGuard.app` into `Applications`.

The app is currently ad-hoc signed and not notarized by Apple, so the first launch will be blocked by Gatekeeper with "can't be opened because Apple cannot check it for malicious software." Two ways around this:

- Right-click the app → "Open" → choose "Open" again in the dialog (only needed once)
- Or run in Terminal:
  ```
  xattr -cr /Applications/BTSleepGuard.app
  ```

## Building from source

```
swift build -c release
```

Or use the script to produce a signed `.app` bundle:

```
./Scripts/build_app.sh
cp -R dist/BTSleepGuard.app /Applications/
```

## Uninstalling

```
./Scripts/uninstall.sh
```
