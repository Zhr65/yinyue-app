#!/bin/bash
# 在 macOS + Xcode 上把客户端直连音源播放器打包成 IPA。
# 用法：
#   bash Scripts/build-ios-ipa.sh                 # ad-hoc IPA（可直接装真机）
#   bash Scripts/build-ios-ipa.sh development     # development IPA
#   bash Scripts/build-ios-ipa.sh app-store       # App Store IPA
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

METHOD="${1:-ad-hoc}"
BUNDLE_ID="${BUNDLE_ID:-com.yinyue.yinyue}"
TEAM_ID="${TEAM_ID:-}"
PUB_HOSTED_URL="${PUB_HOSTED_URL:-https://pub.flutter-io.cn}"
export PUB_HOSTED_URL

echo "==> flutter pub get"
flutter pub get

echo "==> flutter build ios --release --no-codesign"
flutter build ios --release --no-codesign \
  --no-tree-shake-icons \
  --dart-define=APP_NAME=Yinyue

# 生成对应分发方式的 ExportOptions
TMP_OPTIONS="$(mktemp /tmp/yinyue-export-XXXXXX.plist)"
cat > "$TMP_OPTIONS" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>${METHOD}</string>
    <key>signingStyle</key>
    <string>automatic</string>
    $( [ -n "$TEAM_ID" ] && echo "<key>teamID</key><string>${TEAM_ID}</string>" )
    <key>uploadSymbols</key>
    <false/>
    <key>uploadBitcode</key>
    <false/>
</dict>
</plist>
PLIST

OUT_DIR="$ROOT/build/ios/ipa"
mkdir -p "$OUT_DIR"

echo "==> xcode archive + export ($METHOD)"
xcodebuild -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -archivePath "$OUT_DIR/Runner.xcarchive" \
  -destination 'generic/platform=iOS' \
  -allowProvisioningUpdates \
  PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  archive

xcodebuild -exportArchive \
  -archivePath "$OUT_DIR/Runner.xcarchive" \
  -exportOptionsPlist "$TMP_OPTIONS" \
  -exportPath "$OUT_DIR" \
  -allowProvisioningUpdates

rm -f "$TMP_OPTIONS"
echo "==> IPA: $OUT_DIR/Runner.ipa"
ls -lh "$OUT_DIR/Runner.ipa"
