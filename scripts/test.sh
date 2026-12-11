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
xcrun swiftc Sources/Interaction.swift Sources/FloatingMic.swift Tests/Mic/main.swift -o "$testdir/mic"
"$testdir/mic"
