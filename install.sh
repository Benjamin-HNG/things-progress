#!/bin/sh
# Builds Things Progress on this Mac, puts it in ~/Applications and starts it.
set -e
cd "$(dirname "$0")"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Apple's Command Line Tools are missing. Install them first with:"
  echo "  xcode-select --install"
  exit 1
fi

APP="$HOME/Applications/Things Progress.app"
pkill -x ThingsProgress 2>/dev/null || true
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
echo "Building..."
swiftc -O -swift-version 5 -target "$(uname -m)-apple-macosx13.0" main.swift -o "$APP/Contents/MacOS/ThingsProgress"
codesign --force --sign - "$APP" 2>/dev/null
open "$APP"
echo "Done. Things Progress is in $APP"
echo "It appears in the menu bar whenever Things is open."
