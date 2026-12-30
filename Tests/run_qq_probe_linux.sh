#!/bin/bash
set -eu
cd /tmp/ios-app
mkdir -p build/qqprobe
sed 's/\r$//' Sources/QQMusicAppLogin.swift | sed '1i import FoundationNetworking' > build/qqprobe/QQ.swift
sed 's/\r$//' Tests/QQLoginProbe.swift | sed '1i import FoundationNetworking' > build/qqprobe/Probe.swift
if [ -z "${SWIFT:-}" ]; then
  SWIFT="$(command -v swiftc || true)"
  if [ -z "$SWIFT" ] && [ -x /opt/swift/usr/bin/swiftc ]; then SWIFT=/opt/swift/usr/bin/swiftc; fi
fi
"$SWIFT" -parse-as-library -O build/qqprobe/QQ.swift build/qqprobe/Probe.swift -o build/qqprobe/probe
timeout 40 ./build/qqprobe/probe
