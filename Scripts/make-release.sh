#!/usr/bin/env bash
# Scripts/make-release.sh
# 打 Release Asset：把 GlanceBar.app 压成 zip 和 dmg（dmg 可选，需 hdiutil）
#
# 用法：
#   ./Scripts/make-release.sh [version]   # 例：./Scripts/make-release.sh 0.1.0

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

VERSION="${1:-0.1.0}"
APP_NAME="GlanceBar"
BUILD_DIR="$ROOT/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
DIST_DIR="$BUILD_DIR/dist"
ZIP_PATH="$DIST_DIR/$APP_NAME-v$VERSION.zip"
DMG_PATH="$DIST_DIR/$APP_NAME-v$VERSION.dmg"

# 1. 先建 .app
"$ROOT/Scripts/make-app.sh"

mkdir -p "$DIST_DIR"

# 2. zip（最稳的发布方式）
echo "==> 打 zip：$ZIP_PATH"
rm -f "$ZIP_PATH"
ditto -c -k --keepParent "$APP_BUNDLE" "$ZIP_PATH"

# 3. dmg（可选）
if command -v hdiutil >/dev/null 2>&1; then
    echo "==> 打 dmg：$DMG_PATH"
    rm -f "$DMG_PATH"
    hdiutil create -volname "$APP_NAME" \
        -srcfolder "$APP_BUNDLE" \
        -ov -format UDZO \
        "$DMG_PATH" >/dev/null
else
    echo "==> hdiutil 不可用，跳过 dmg"
fi

echo ""
echo "✅ Release 资源已就绪："
ls -lh "$DIST_DIR/"
