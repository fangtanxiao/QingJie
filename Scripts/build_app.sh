#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="轻截"
EXECUTABLE="QingJie"
VERSION="0.1.0"

if [[ ! -f Resources/AppIcon.icns ]]; then
    echo "缺少 Resources/AppIcon.icns；请先运行：python3 Scripts/make_icon.py" >&2
    exit 1
fi

echo "==> Building release binary"
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
BUILD_DIR="$PWD/build"
APP="$BUILD_DIR/$APP_NAME.app"

echo "==> Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

ditto "$BIN_DIR/$EXECUTABLE" "$APP/Contents/MacOS/$EXECUTABLE"
ditto Resources/Info.plist "$APP/Contents/Info.plist"
ditto Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"
chmod +x "$APP/Contents/MacOS/$EXECUTABLE"

echo "==> Ad-hoc signing"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

echo "==> Creating distributable zip"
mkdir -p dist
ARCH="$(uname -m)"
ZIP="$PWD/dist/QingJie-$VERSION-macOS-$ARCH.zip"
rm -f "$ZIP"
( cd "$BUILD_DIR" && /usr/bin/zip -r -X -q "$ZIP" "$APP_NAME.app" )

echo
echo "App: $APP"
echo "Zip: $ZIP"
echo "Install: ditto \"$APP\" \"/Applications/$APP_NAME.app\""
