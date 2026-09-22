#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h}"
WORK_DIR="$PROJECT_DIR/build"
OUTPUT_DIR="${PROJECT_DIR:h:h}/outputs"
APP_DIR="$OUTPUT_DIR/BidiFix RTL.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
SIGNING_IDENTITY="${BIDIFIX_SIGN_IDENTITY:--}"
ENTITLEMENTS_FILE="$PROJECT_DIR/BidiFix.entitlements"

mkdir -p "$WORK_DIR" "$OUTPUT_DIR"
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$CONTENTS_DIR/Resources"

for ARCH in arm64 x86_64; do
  clang \
    -arch "$ARCH" \
    -mmacosx-version-min=14.0 \
    -O2 \
    -c "$PROJECT_DIR/Native/PipeLauncher.c" \
    -o "$WORK_DIR/PipeLauncher-$ARCH.o"

  swiftc \
    -O \
    -target "$ARCH-apple-macos14.0" \
    -module-cache-path "/private/tmp/bidifix-module-cache-$ARCH" \
    -import-objc-header "$PROJECT_DIR/Native/PipeLauncher.h" \
    -framework AppKit \
    -framework Foundation \
    -framework ServiceManagement \
    "$PROJECT_DIR/Sources/DirectionScript.swift" \
    "$PROJECT_DIR/Sources/DiagnosticLog.swift" \
    "$PROJECT_DIR/Sources/SingleInstanceGuard.swift" \
    "$PROJECT_DIR/Sources/CDPPipeController.swift" \
    "$PROJECT_DIR/Sources/AppDelegate.swift" \
    "$PROJECT_DIR/Sources/main.swift" \
    "$WORK_DIR/PipeLauncher-$ARCH.o" \
    -o "$WORK_DIR/BidiFix-$ARCH"
done

lipo -create "$WORK_DIR/BidiFix-arm64" "$WORK_DIR/BidiFix-x86_64" -output "$MACOS_DIR/BidiFix"
cp "$PROJECT_DIR/Info.plist" "$CONTENTS_DIR/Info.plist"
cp "$PROJECT_DIR/Assets/AppIcon.icns" "$CONTENTS_DIR/Resources/AppIcon.icns"
cp "$PROJECT_DIR/Assets/Fonts/Vazirmatn-Regular.woff2" "$CONTENTS_DIR/Resources/Vazirmatn-Regular.woff2"
cp "$PROJECT_DIR/Assets/Fonts/Vazirmatn-OFL.txt" "$CONTENTS_DIR/Resources/Vazirmatn-OFL.txt"
chmod +x "$MACOS_DIR/BidiFix"

if [[ "$SIGNING_IDENTITY" == "-" ]]; then
  codesign --force --options runtime --timestamp=none --entitlements "$ENTITLEMENTS_FILE" --sign - "$APP_DIR"
else
  codesign --force --options runtime --timestamp --entitlements "$ENTITLEMENTS_FILE" --sign "$SIGNING_IDENTITY" "$APP_DIR"
fi

codesign --verify --strict --verbose=2 "$APP_DIR"
echo "$APP_DIR"
