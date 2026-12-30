#!/bin/bash
# 用 Swift 6.1 + 最小 SwiftUI/Apple SDK 桩件对 iOS 源码做类型检查（Linux / CI 可用）。
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1
if [ -z "${SWIFT:-}" ]; then
  SWIFT="$(command -v swiftc || true)"
  if [ -z "$SWIFT" ] && [ -x /opt/swift/usr/bin/swiftc ]; then SWIFT=/opt/swift/usr/bin/swiftc; fi
fi
OUT=build/tc
rm -rf "$OUT"
mkdir -p "$OUT"
for f in $(find Sources -name '*.swift'); do
  b=$(basename "$f")
  { echo 'import FoundationNetworking'; tr -d '\r' < "$f" | sed -E '/^import (SwiftUI|UIKit|CoreImage|CommonCrypto|AVFoundation|CoreGraphics|Combine)$/d'; } > "$OUT/src_$b"
done
cp Tests/Stubs/*.swift "$OUT/"
LOG="$OUT/typecheck.log"
if "$SWIFT" -typecheck -swift-version 5 "$OUT"/*.swift > "$LOG" 2>&1; then
  echo "TYPE CHECK OK"
  exit 0
else
  head -120 "$LOG"
  echo "TYPE CHECK FAILED"
  exit 1
fi
