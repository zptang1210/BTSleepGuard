#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="BlueFizz"
BUILD_DIR=".build/release"
APP_BUNDLE="dist/${APP_NAME}.app"

# Without Xcode, Apple's command line tools can't compile SwiftUI code against
# the macOS 27 SDK: the macro behind @State only comes with Xcode. They bring the
# macOS 26 SDK along as well, where @State isn't a macro yet.
DEVELOPER="$(xcode-select -p)"
if [ -z "${SDKROOT:-}" ] && [ "${DEVELOPER##*/}" = "CommandLineTools" ]; then
    for sdk in "${DEVELOPER}"/SDKs/MacOSX26.*.sdk; do
        if [ -d "${sdk}" ]; then export SDKROOT="${sdk}"; fi
    done
fi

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

# blueutil and sleepwatcher go in exactly as they are in ThirdParty. Building or
# signing them again here could change them, and then macOS would ask every user
# about Bluetooth once more (see ThirdParty/build.sh). Their licenses and their
# source code have to come along, too.
echo "==> Adding blueutil and sleepwatcher"
mkdir -p "${APP_BUNDLE}/Contents/Helpers"
cp ThirdParty/blueutil/blueutil ThirdParty/sleepwatcher/sleepwatcher "${APP_BUNDLE}/Contents/Helpers/"
cp -R ThirdParty "${APP_BUNDLE}/Contents/Resources/ThirdParty"
rm "${APP_BUNDLE}/Contents/Resources/ThirdParty/blueutil/blueutil" \
    "${APP_BUNDLE}/Contents/Resources/ThirdParty/sleepwatcher/sleepwatcher"

# macOS decides which generation of AppKit/SwiftUI behavior an app gets from
# the SDK version recorded in its binary. SwiftPM's "swiftbuild" backend (the
# default since Swift 6.4) records the deployment target (13.0) there instead
# of the SDK the code was actually compiled against, and an app claiming the
# macOS 13 SDK gets the old MenuBarExtra window sizing: the popover stops
# following its content (it stays tall after a confirmation panel, then clips
# the "More" section) and controls use the old metrics. Verified on macOS 26
# with Swift 6.4; `swift build --build-system native` records it correctly.
# So: check what got recorded, and put the real SDK version back if it's wrong.
echo "==> Checking SDK version recorded in the binary"
BINARY="${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
ACTUAL_SDK="$(xcrun --show-sdk-version)"
RECORDED_SDK="$(xcrun vtool -show-build "${BINARY}" | awk '$1 == "sdk" { print $2; exit }')"
MIN_OS="$(xcrun vtool -show-build "${BINARY}" | awk '$1 == "minos" { print $2; exit }')"
if [ "${RECORDED_SDK%%.*}" != "${ACTUAL_SDK%%.*}" ]; then
    echo "    recorded ${RECORDED_SDK}, built against ${ACTUAL_SDK} -- correcting"
    xcrun vtool -set-build-version macos "${MIN_OS}" "${ACTUAL_SDK}" -replace \
        -output "${BINARY}.restamped" "${BINARY}"
    mv "${BINARY}.restamped" "${BINARY}"
    chmod +x "${BINARY}"
else
    echo "    ${RECORDED_SDK} (ok)"
fi

echo "==> Ad-hoc code signing"
codesign --force --sign - --timestamp=none "${APP_BUNDLE}"

echo "==> Verifying signature"
codesign --verify --strict --deep --verbose=2 "${APP_BUNDLE}"
for tool in blueutil sleepwatcher; do
    cmp "ThirdParty/${tool}/${tool}" "${APP_BUNDLE}/Contents/Helpers/${tool}"
done

echo "==> Stripping any quarantine attribute (harmless if none present)"
xattr -dr com.apple.quarantine "${APP_BUNDLE}" 2>/dev/null || true

echo "Built: ${APP_BUNDLE}"
echo "Install with: cp -R '${APP_BUNDLE}' /Applications/"
