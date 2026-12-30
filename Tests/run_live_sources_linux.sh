#!/bin/bash
# 在 Linux 上用真实网络运行 Swift 版内置音源，验证搜索 / 播放字节流 / 歌词。
set -eu
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
if [ -z "${SWIFT:-}" ]; then
  SWIFT="$(command -v swiftc || true)"
  if [ -z "$SWIFT" ] && [ -x /opt/swift/usr/bin/swiftc ]; then SWIFT=/opt/swift/usr/bin/swiftc; fi
fi
OUT=build/live
rm -rf "$OUT"; mkdir -p "$OUT"
tr -d '\r' < Sources/Models.swift > "$OUT/Models.swift"
tr -d '\r' < Sources/Crypto.swift | sed -E '/^import (SwiftUI|UIKit|CoreImage|CommonCrypto|AVFoundation|CoreGraphics|Combine)$/d' | sed '1i import CCommonCrypto' > "$OUT/Crypto.swift"
{ echo 'import FoundationNetworking'; tr -d '\r' < Sources/MusicSources.swift; } > "$OUT/MusicSources.swift"
{ echo 'import FoundationNetworking'; tr -d '\r' < Sources/QQMusicAppLogin.swift; } > "$OUT/QQMusicAppLogin.swift"
tr -d '\r' < Tests/LiveRunner.swift > "$OUT/LiveRunner.swift"
gcc -c Tests/CShim/shim.c -I Tests/CShim/include -O2 -o "$OUT/shim.o"
"$SWIFT" -O -I Tests/CShim "$OUT/Models.swift" "$OUT/MusicSources.swift" "$OUT/QQMusicAppLogin.swift" "$OUT/Crypto.swift" "$OUT/LiveRunner.swift" "$OUT/shim.o" -lcrypto -o "$OUT/live"
"$OUT/live"
