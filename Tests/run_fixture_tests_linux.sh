#!/bin/bash
# 离线夹具测试：验证 QQ 搜索 / vkey 解析与字段映射（不依赖外网）。
set -eu
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if [ -z "${SWIFT:-}" ]; then
  SWIFT="$(command -v swiftc || true)"
  if [ -z "$SWIFT" ] && [ -x /opt/swift/usr/bin/swiftc ]; then SWIFT=/opt/swift/usr/bin/swiftc; fi
fi
OUT=build/fixture
rm -rf "$OUT"; mkdir -p "$OUT"
tr -d '\r' < Sources/Models.swift > "$OUT/Models.swift"
{ echo 'import FoundationNetworking'; tr -d '\r' < Sources/MusicSources.swift; } > "$OUT/MusicSources.swift"
tr -d '\r' < Sources/Crypto.swift | sed -E '/^import (SwiftUI|UIKit|CoreImage|CommonCrypto|AVFoundation|CoreGraphics|Combine)$/d' | sed '1i import CCommonCrypto' > "$OUT/Crypto.swift"
tr -d '\r' < Tests/FixtureRunner.swift > "$OUT/FixtureRunner.swift"
gcc -c Tests/CShim/shim.c -I Tests/CShim/include -O2 -o "$OUT/shim.o"
"$SWIFT" -O -I Tests/CShim "$OUT/Models.swift" "$OUT/MusicSources.swift" "$OUT/Crypto.swift" "$OUT/FixtureRunner.swift" "$OUT/shim.o" -lcrypto -o "$OUT/fixture"
"$OUT/fixture"
