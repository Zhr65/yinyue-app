#!/bin/bash
# 在 Linux（含 GitHub Actions）上用真实 Swift 运行时编译并运行核心单元测试。
# AES / MD5 由 OpenSSL 垫片提供，验证 BigInt / RSA / weapi / eapi / Cookie 解析。
set -eu
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if [ -z "${SWIFT:-}" ]; then
  SWIFT="$(command -v swiftc || true)"
  if [ -z "$SWIFT" ] && [ -x /opt/swift/usr/bin/swiftc ]; then SWIFT=/opt/swift/usr/bin/swiftc; fi
fi
OUT=build/ut
rm -rf "$OUT"
mkdir -p "$OUT"

copy() {
  local src="$1" name="$2"
  { echo 'import FoundationNetworking'; tr -d '\r' < "$src" | sed -E '/^import (SwiftUI|UIKit|CoreImage|CommonCrypto|AVFoundation|CoreGraphics|Combine)$/d'; } > "$OUT/$name"
}
copy Sources/Models.swift Models.swift
copy Sources/AccountStore.swift AccountStore.swift
tr -d '\r' < Sources/Crypto.swift | sed -E '/^import (SwiftUI|UIKit|CoreImage|CommonCrypto|AVFoundation|CoreGraphics|Combine)$/d' | sed '1i import CCommonCrypto' > "$OUT/Crypto.swift"
copy Tests/CoreTests.swift CoreTests.swift
cp Tests/main.swift "$OUT/main.swift"
cp Tests/Stubs/SwiftUI.swift "$OUT/SwiftUI.swift"

gcc -c Tests/CShim/shim.c -I Tests/CShim/include -O2 -o "$OUT/shim.o"
if ! "$SWIFT" -O -I Tests/CShim \
  "$OUT/Models.swift" "$OUT/AccountStore.swift" "$OUT/Crypto.swift" \
  "$OUT/CoreTests.swift" "$OUT/main.swift" "$OUT/SwiftUI.swift" \
  "$OUT/shim.o" -lcrypto -o "$OUT/coretests" > "$OUT/swiftc.log" 2>&1; then
  head -80 "$OUT/swiftc.log"
  echo "CORE TEST BUILD FAILED"
  exit 1
fi
"$OUT/coretests"
