#!/usr/bin/env bash
# Scripts/make-app.sh
# 把 swift build -c release 产物打成 GlanceBar.app 包结构
#
# 用法：
#   ./Scripts/make-app.sh
# 产物：
#   ./build/GlanceBar.app

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

APP_NAME="GlanceBar"
BUILD_DIR="$ROOT/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS/MacOS"
RESOURCES_DIR="$CONTENTS/Resources"

echo "==> 清理 $APP_BUNDLE"
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "==> swift build -c release"
swift build -c release --arch arm64 --arch x86_64 || swift build -c release

# 找到二进制
BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
if [ ! -f "$BIN_PATH" ]; then
    echo "ERROR: binary not found at $BIN_PATH"
    exit 1
fi

echo "==> 复制二进制 -> $MACOS_DIR/$APP_NAME"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

echo "==> 复制 Info.plist"
cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"

# Ad-hoc 签名（macOS 10.15+ 必需，否则 Gatekeeper 直接拒）
echo "==> ad-hoc 代码签名"
codesign --force --deep --sign - "$APP_BUNDLE" || {
    echo "WARN: codesign 失败，.app 仍可在本机运行（首次需右键打开）"
}

echo ""
echo "✅ 完成：$APP_BUNDLE"
echo "运行：open '$APP_BUNDLE'"
