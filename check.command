#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source scripts/env.sh
require_codex
dest="$HOME/Applications/Neko Voice.app"
[[ -d "$dest" ]] || fail '尚未安装，请先双击 install.command。'
codesign --verify --strict "$dest" || fail '应用签名校验失败，请重新安装。'
echo "✓ 原声 $(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$dest/Contents/Info.plist") 签名完整"
node scripts/doctor.cjs
if [[ "${1:-}" == --composer ]]; then
  "$dest/Contents/MacOS/NekoVoice" --check-composer
elif [[ "${1:-}" == --empty ]]; then
  "$dest/Contents/MacOS/NekoVoice" --check-empty
fi
