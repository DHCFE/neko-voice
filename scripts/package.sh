#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$#" -ne 1 || -z "$1" ]];then echo 'Usage: bash scripts/package.sh /absolute/empty/output-dir' >&2;exit 2;fi
mkdir -p "$1"
out="$(cd "$1" && pwd -P)"
[[ -z "$(ls -A "$out")" && -z "$(git status --porcelain)" ]] || { echo 'Expected a clean checkout and an empty output directory.' >&2;exit 1; }
version="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"
archive=Neko-Voice-macOS.zip
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
git archive --format=zip --prefix=neko-voice/ --output="$out/$archive" HEAD
xcrun swift scripts/sign-release.swift "v$version" "$out/$archive"
xcrun swiftc Sources/Updates.swift Tests/Update/main.swift -o "$temp/test"
"$temp/test" "$out/$archive" "$temp" "v$version"
(cd "$out"; shasum -a 256 "$archive" "$archive.sig" > SHA256SUMS; shasum -a 256 -c SHA256SUMS)
