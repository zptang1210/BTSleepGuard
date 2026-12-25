#!/usr/bin/env bash
# Standalone uninstall, mirrors DependencyInstaller.uninstall() in the app.
# Use this if the app itself won't launch. Safe to re-run.
#
# Removes what the app added and nothing else. ~/.sleep and ~/.wakeup may be
# your own, so they are only deleted if they are exactly what an older version
# of the app wrote there. Up to v0.2.2 the app used blueutil and sleepwatcher
# from Homebrew. Those are only uninstalled if its setup had installed them.
set -uo pipefail

BUNDLE_ID="com.zhipengtang.btsleepguard"
AGENT="$BUNDLE_ID.sleepwatcher"
AGENT_PLIST="$HOME/Library/LaunchAgents/$AGENT.plist"
LOGIN_PLIST="$HOME/Library/LaunchAgents/$AGENT.login.plist"
DATA_DIR="$HOME/Library/Application Support/BTSleepGuard"
BREW=/opt/homebrew/bin/brew
BLUEUTIL="$DATA_DIR/blueutil"
[ -x "$BLUEUTIL" ] || BLUEUTIL=/opt/homebrew/bin/blueutil

# Same as SleepWakeService.usesHomebrew in the app: either its service runs the
# tools from there, or this is v0.1.0, which had no service of its own.
USES_HOMEBREW=0
if [ -f "$AGENT_PLIST" ]; then
  if grep -q /opt/homebrew/ "$AGENT_PLIST"; then USES_HOMEBREW=1; fi
elif grep -qs "BUNDLE_ID=$BUNDLE_ID" "$HOME/.sleep" "$HOME/.wakeup"; then
  USES_HOMEBREW=1
fi

# Same list as LegacySetup.ourScripts in the app.
OLD_SCRIPT_HASHES="
1314f2a6c8e219e2c6000bc6da04b20d212ca620d0c7636e2f0910c8cb55594b
b86251f4211b57574430fa5bf246640a8eee15808332f4966ad12bbf875ed4b8
7a12bad5e5e5ba25a762301200a513030bde3b2fdf6b11cd0dea03c5231a15df
e087c2838fffdc6d9de047b6c73987b726c2ce3721daa639f742ad6c5df399f2
"
is_old_script() {
  [ -f "$1" ] && echo "$OLD_SCRIPT_HASHES" | grep -qxF "$(shasum -a 256 < "$1" | cut -d' ' -f1)"
}

echo "==> Restoring Bluetooth and Wi-Fi (if we had switched them off)"
if [ -f "$DATA_DIR/bluetooth_off_by_us" ] && [ -x "$BLUEUTIL" ]; then
  "$BLUEUTIL" -p 1 || true
fi
if [ -f "$DATA_DIR/wifi_off_by_us" ]; then
  WIFI_IF=$(/usr/sbin/networksetup -listallhardwareports 2>/dev/null | awk '/^Hardware Port: (Wi-Fi|AirPort)$/{getline; print $2; exit}')
  if [ -n "$WIFI_IF" ]; then
    /usr/sbin/networksetup -setairportpower "$WIFI_IF" on || true
  fi
fi

echo "==> Removing login item (if registered)"
# The second name is the one the app had up to v0.1.0, here and further down.
for name in "BlueFizz" "BT Sleep Guard"; do
  osascript -e "tell application \"System Events\" to if exists login item \"$name\" then delete login item \"$name\"" 2>/dev/null || true
done

echo "==> Stopping and removing the background service"
# The others are jobs that run for a moment, after logging in or now and then.
for job in "$AGENT" "$AGENT.login" "$AGENT.wakeup" "$AGENT.access"; do
  /bin/launchctl bootout "gui/$(id -u)/$job" 2>/dev/null || true
done
rm -f "$AGENT_PLIST" "$LOGIN_PLIST"

if is_old_script "$HOME/.sleep" || is_old_script "$HOME/.wakeup"; then
  echo "==> Removing scripts of an older version from ~/.sleep and ~/.wakeup"
  ONLY_OURS=1
  for f in "$HOME/.sleep" "$HOME/.wakeup"; do
    if [ -e "$f" ] && ! is_old_script "$f"; then ONLY_OURS=0; fi
  done
  # With nothing else in those two files, the older version is also what
  # started Homebrew's sleepwatcher service.
  if [ "$ONLY_OURS" = 1 ]; then "$BREW" services stop sleepwatcher 2>/dev/null || true; fi
  for f in "$HOME/.sleep" "$HOME/.wakeup"; do
    if is_old_script "$f"; then rm -f "$f"; fi
  done
  rm -f "$HOME/.bluetooth_prev_state" "$HOME/.wifi_prev_state"
fi

INSTALLED_BY_SETUP=$(defaults read "$BUNDLE_ID" packagesInstalledByApp 2>/dev/null)
REMOVE=""
KEEP=""
for package in blueutil sleepwatcher; do
  [ -e "/opt/homebrew/opt/$package" ] || continue
  if ! echo "$INSTALLED_BY_SETUP" | grep -qw "$package"; then
    if [ "$USES_HOMEBREW" = 1 ]; then KEEP="$KEEP $package"; fi
  elif [ "$package" = sleepwatcher ] && /bin/launchctl list homebrew.mxcl.sleepwatcher >/dev/null 2>&1; then
    KEEP="$KEEP $package"
  else
    REMOVE="$REMOVE $package"
  fi
done
if [ -n "$REMOVE" ]; then
  echo "==> Uninstalling from Homebrew:$REMOVE"
  # Or else it removes other packages too, if they look no longer needed.
  export HOMEBREW_NO_AUTOREMOVE=1
  # Unquoted on purpose: one argument per package.
  "$BREW" uninstall $REMOVE 2>/dev/null || true
  "$BREW" cleanup -s $REMOVE 2>/dev/null || true
fi

echo "==> Removing tools, scripts, state files, preferences and history"
rm -rf "$DATA_DIR"
defaults delete "$BUNDLE_ID" 2>/dev/null || true

echo "==> Removing the app"
rm -rf "/Applications/BlueFizz.app" "/Applications/BTSleepGuard.app" "$HOME/Applications/BlueFizz.app"

echo
echo "==> Verification (all lines below should show nothing found):"
ls -d "/Applications/BlueFizz.app" "/Applications/BTSleepGuard.app" "$HOME/Applications/BlueFizz.app" "$DATA_DIR" "$AGENT_PLIST" "$LOGIN_PLIST" 2>&1
/bin/launchctl list | grep "$AGENT"
defaults read "$BUNDLE_ID" 2>&1

if [ -n "$KEEP" ]; then
  echo
  echo "Still installed, as something else may be using it:$KEEP"
  echo "If you don't need it: brew uninstall$KEEP"
fi

echo
echo "If \"BlueFizz\" still appears in System Settings -> General ->"
echo "Login Items & Extensions, open that page and remove it manually --"
echo "this script/app can no longer do that step once uninstalled."
