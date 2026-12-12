#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
require_swift
testdir="$(mktemp -d)"
trap 'rm -rf "$testdir"' EXIT
xcrun swiftc -typecheck Sources/*.swift
xcrun swiftc Sources/Interaction.swift Sources/Voice.swift Tests/main.swift -o "$testdir/fixture"
node Tests/integration.cjs "$testdir/fixture"
xcrun swiftc Sources/Interaction.swift Sources/Shortcut.swift Sources/Composer.swift Sources/Delivery.swift Sources/Voice.swift Tests/Delivery/main.swift -o "$testdir/delivery"
"$testdir/delivery"
xcrun swiftc Sources/Interaction.swift Sources/Composer.swift Sources/Delivery.swift Sources/Voice.swift Tests/Draft/main.swift -o "$testdir/draft"
node Tests/Draft/mixed.cjs "$testdir/draft"
xcrun swiftc Sources/Interaction.swift Sources/FloatingMic.swift Tests/Mic/main.swift -o "$testdir/mic"
"$testdir/mic"
xcrun swiftc Sources/Updates.swift Tests/Update/main.swift -o "$testdir/updates"
"$testdir/updates"
node Tests/readme.cjs
if grep -nE 'kVK_Return|kVK_ANSI_KeypadEnter|AXPress|sendsAutomatically|autoSubmit' Sources/*.swift || grep -n 'ui/message' voice-note/index.html; then
  echo "A recording route may initiate a chat message." >&2
  exit 1
fi
