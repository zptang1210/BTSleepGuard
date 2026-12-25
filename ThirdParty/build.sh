#!/usr/bin/env bash
# Builds blueutil and sleepwatcher from their authors' unchanged source code.
#
# This isn't part of building the app, which takes the two programs from this
# folder as they are. macOS ties the permission to use Bluetooth to the exact
# content of a program, and another version of the compiler may well produce
# something slightly different. With that in an update, macOS would ask every
# user again. So run this only to move to a new version of a tool.
set -euo pipefail

cd "$(dirname "$0")"

echo "==> Checking the source archives"
# The checksums are the ones Homebrew uses, see https://formulae.brew.sh
shasum -a 256 -c - <<'SUMS'
8749883d52be4630c0b557656a487432050cc6e5d125f60d5b1efe646797d152  blueutil/blueutil-2.14.0.tar.gz
4bf1656702167871141fbc119a844d1363d89994e1a67027f0e773023ae9643e  sleepwatcher/sleepwatcher_2.2.1.tgz
SUMS

SOURCES="$(mktemp -d)"
trap 'rm -rf "$SOURCES"' EXIT
tar -xzf blueutil/blueutil-2.14.0.tar.gz -C "$SOURCES"
tar -xzf sleepwatcher/sleepwatcher_2.2.1.tgz -C "$SOURCES"

# The same Macs that the app itself runs on, see Package.swift.
COMPILE=(xcrun clang -arch arm64 -mmacosx-version-min=13.0 -O2)

echo "==> Building blueutil"
"${COMPILE[@]}" -o blueutil/blueutil "$SOURCES/blueutil-2.14.0/blueutil.m" \
    -framework Foundation -framework IOBluetooth

echo "==> Building sleepwatcher"
"${COMPILE[@]}" -Wno-deprecated-declarations \
    -o sleepwatcher/sleepwatcher "$SOURCES/sleepwatcher_2.2.1/sources/sleepwatcher.c" \
    -framework IOKit -framework CoreFoundation

shasum -a 256 blueutil/blueutil sleepwatcher/sleepwatcher
