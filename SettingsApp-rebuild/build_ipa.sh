#!/bin/bash
# 在 macOS 上把本工程编译成 .app，再打包成可侧载的 .ipa。
#   用法： ./build_ipa.sh [签名证书名]
#   例：   ./build_ipa.sh "Apple Development: your name (TEAMID)"
#   不传证书名 → 只出未签名的 .app，自己用轻松签/Sideloadly 重签。
set -euo pipefail

cd "$(dirname "$0")"
CERT="${1:-}"
CONFIG=Release
BUILD_DIR=build
APP="$BUILD_DIR/$CONFIG-iphoneos/SettingsApp.app"

echo "==> 1/4 编译"
if [ -n "$CERT" ]; then
  xcodebuild -project SettingsApp.xcodeproj -scheme SettingsApp -configuration "$CONFIG" \
    -sdk iphoneos -derivedDataPath "$BUILD_DIR" \
    CODE_SIGN_IDENTITY="$CERT" CODE_SIGNING_REQUIRED=YES CODE_SIGNING_ALLOWED=YES \
    build
else
  xcodebuild -project SettingsApp.xcodeproj -scheme SettingsApp -configuration "$CONFIG" \
    -sdk iphoneos -derivedDataPath "$BUILD_DIR" \
    CODE_SIGNING_ALLOWED=NO build
  echo "    （未签名构建，安装前需重签）"
fi

echo "==> 2/4 检查产物"
test -d "$APP" || { echo "找不到 $APP"; exit 1; }

echo "==> 3/4 打成 ipa（必须是 Payload/SettingsApp.app 结构）"
rm -rf Payload SettingsApp.ipa
mkdir -p Payload
cp -R "$APP" Payload/
zip -qry SettingsApp.ipa Payload
ls -l SettingsApp.ipa

echo "==> 4/4 完成"
echo "产物： $(pwd)/SettingsApp.ipa"
if [ -n "$CERT" ]; then
  echo "自检： codesign -dvvv Payload/SettingsApp.app"
fi