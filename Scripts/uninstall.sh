#!/usr/bin/env bash
# Standalone uninstall, mirrors DependencyInstaller.uninstall() in the app.
# Use this if the app itself won't launch. Safe to re-run.
set -uo pipefail

BUNDLE_ID="com.zhipengtang.btsleepguard"
BLUEUTIL=/opt/homebrew/bin/blueutil

echo "==> Restoring Bluetooth to its prior state (if we had forced it off)"
if [ -f "$HOME/.bluetooth_prev_state" ]; then
  PREV=$(cat "$HOME/.bluetooth_prev_state" | tr -d '[:space:]')
  if [ "$PREV" = "0" ] || [ "$PREV" = "1" ] && [ -x "$BLUEUTIL" ]; then
    "$BLUEUTIL" -p "$PREV" || true
  fi
fi

echo "==> Restoring Wi-Fi (if we had forced it off)"
if [ -f "$HOME/.wifi_prev_state" ]; then
  WIFI_IF=$(/usr/sbin/networksetup -listallhardwareports 2>/dev/null | awk '/^Hardware Port: (Wi-Fi|AirPort)$/{getline; print $2; exit}')
  if [ -n "$WIFI_IF" ]; then
    /usr/sbin/networksetup -setairportpower "$WIFI_IF" on || true
  fi
fi

echo "==> Removing login item (if registered)"
osascript -e 'tell application "System Events" to if exists login item "BT Sleep Guard" then delete login item "BT Sleep Guard"' 2>/dev/null || true

echo "==> Stopping sleepwatcher service"
/opt/homebrew/bin/brew services stop sleepwatcher 2>/dev/null || true

echo "==> Uninstalling blueutil and sleepwatcher"
/opt/homebrew/bin/brew uninstall sleepwatcher blueutil 2>/dev/null || true

echo "==> Removing scripts and state files"
rm -f "$HOME/.sleep" "$HOME/.wakeup" "$HOME/.bluetooth_prev_state" "$HOME/.wifi_prev_state"

echo "==> Clearing app preferences and history"
defaults delete "$BUNDLE_ID" 2>/dev/null || true
rm -rf "$HOME/Library/Application Support/BTSleepGuard"

echo "==> Cleaning up Homebrew download cache (only for these two formulae)"
/opt/homebrew/bin/brew cleanup -s blueutil sleepwatcher 2>/dev/null || true

echo "==> Removing the app"
rm -rf "/Applications/BTSleepGuard.app"

echo
echo "==> Verification (all lines below should show nothing found):"
command -v blueutil sleepwatcher
ls "$HOME/.sleep" "$HOME/.wakeup" "$HOME/.bluetooth_prev_state" "$HOME/.wifi_prev_state" 2>&1
/opt/homebrew/bin/brew services list 2>/dev/null | grep sleepwatcher
defaults read "$BUNDLE_ID" 2>&1

echo
echo "If \"BT Sleep Guard\" still appears in System Settings -> General ->"
echo "Login Items & Extensions, open that page and remove it manually --"
echo "this script/app can no longer do that step once uninstalled."
