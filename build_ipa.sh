#!/bin/bash
# 在任意装有 Xcode 15+ 的 Mac 上生成未签名 IPA。
# 用法: ./build_ipa.sh
# 产物: C3Pool-unsigned.ipa（用 Sideloadly / AltStore 签名安装到 iPhone）

set -euo pipefail
cd "$(dirname "$0")"

echo "==> Xcode 版本"
xcodebuild -version

echo "==> 清理旧产物"
rm -rf build Payload C3Pool-unsigned.ipa

echo "==> 编译（Release / 真机 / 不签名）"
xcodebuild \
  -project C3Pool.xcodeproj \
  -scheme C3Pool \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  build

APP="build/Build/Products/Release-iphoneos/C3Pool.app"
[ -d "$APP" ] || { echo "构建产物不存在"; exit 1; }

echo "==> 打包 ipa"
mkdir -p Payload
cp -R "$APP" Payload/
chmod +x Payload/C3Pool.app/C3Pool || true
zip -qry C3Pool-unsigned.ipa Payload
rm -rf Payload

ls -lh C3Pool-unsigned.ipa
shasum -a 256 C3Pool-unsigned.ipa
echo "完成。下一步：用 Sideloadly 拖入这个 ipa，填 Apple ID 安装。"
