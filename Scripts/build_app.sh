#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="BTSleepGuard"
BUILD_DIR=".build/release"
APP_BUNDLE="dist/${APP_NAME}.app"

echo "==> Building release binary"
swift build -c release

echo "==> Assembling app bundle"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"
cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
cp "Resources/MenuBarIcon.png" "${APP_BUNDLE}/Contents/Resources/MenuBarIcon.png"
chmod +x "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"

echo "==> Ad-hoc code signing"
codesign --force --sign - --timestamp=none "${APP_BUNDLE}"

echo "==> Verifying signature"
codesign --verify --strict --verbose=2 "${APP_BUNDLE}"

echo "==> Stripping any quarantine attribute (harmless if none present)"
xattr -dr com.apple.quarantine "${APP_BUNDLE}" 2>/dev/null || true

echo "Built: ${APP_BUNDLE}"
echo "Install with: cp -R '${APP_BUNDLE}' /Applications/"
