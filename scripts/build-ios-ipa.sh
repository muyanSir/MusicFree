#!/usr/bin/env bash
# 在 macOS 上构建未签名的 Release IPA，供 SideInstaller / SideStore 等工具自行签名安装。
# 用法：bash scripts/build-ios-ipa.sh
# 可选环境变量：CONFIGURATION（默认 Release）、BUILD_DIR、DIST_DIR。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCHEME="${SCHEME:-MusicFree}"
CONFIGURATION="${CONFIGURATION:-Release}"
BUILD_DIR="${BUILD_DIR:-$ROOT/build/ios}"
DIST_DIR="${DIST_DIR:-$BUILD_DIR/dist}"
VERSION="$(node -p "require('$ROOT/package.json').version")"

if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "xcodebuild 不存在：此脚本只能在安装了 Xcode 的 macOS 上运行。" >&2
    exit 1
fi

if [ ! -d "$ROOT/ios/Pods" ]; then
    echo "未找到 ios/Pods，请先在 ios 目录执行 pod install。" >&2
    exit 1
fi

mkdir -p "$BUILD_DIR" "$DIST_DIR"
ARCHIVE_PATH="$BUILD_DIR/MusicFree.xcarchive"
APP_PATH="$ARCHIVE_PATH/Products/Applications/MusicFree.app"
IPA_PATH="$DIST_DIR/MusicFree-v${VERSION}-unsigned.ipa"

rm -rf "$ARCHIVE_PATH" "$BUILD_DIR/Payload"
rm -f "$IPA_PATH"

xcodebuild \
    -workspace "$ROOT/ios/MusicFree.xcworkspace" \
    -scheme "$SCHEME" \
    -configuration "$CONFIGURATION" \
    -sdk iphoneos \
    -destination "generic/platform=iOS" \
    -archivePath "$ARCHIVE_PATH" \
    -derivedDataPath "$BUILD_DIR/DerivedData" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    DEVELOPMENT_TEAM="" \
    archive

if [ ! -d "$APP_PATH" ]; then
    echo "构建产物不存在：$APP_PATH" >&2
    exit 1
fi
if [ ! -f "$APP_PATH/main.jsbundle" ]; then
    echo "未找到 main.jsbundle，Release JS 打包阶段可能未执行。" >&2
    exit 1
fi

mkdir -p "$BUILD_DIR/Payload"
cp -R "$APP_PATH" "$BUILD_DIR/Payload/MusicFree.app"
(cd "$BUILD_DIR" && /usr/bin/zip -qry "$IPA_PATH" Payload)
(cd "$DIST_DIR" && shasum -a 256 "$(basename "$IPA_PATH")" > SHA256SUMS.txt)

echo "未签名 IPA：$IPA_PATH"
ls -lh "$IPA_PATH"
cat "$DIST_DIR/SHA256SUMS.txt"