#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
[[ -z "${1:-}" || "$1" == --with-plugin ]] || { echo '可用选项为 --with-plugin'; exit 1; }
if pgrep -u "$UID" -x NekoVoice >/dev/null; then echo '请先处理待取的录音，再从原声窗口右上角菜单退出。'; exit 1; fi
dest="$HOME/Applications/Neko Voice.app"
if [[ -e "$dest" ]]; then
  [[ ! -L "$dest" && "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")" == org.nekovoice.mac.helper ]] || exit 1
fi
if [[ "${1:-}" == --with-plugin ]]; then
  source scripts/env.sh
  stable="$HOME/Library/Application Support/Neko Voice/marketplace"
  sourcePath="$(codex plugin list -m voice-local --json | node -e 'const x=JSON.parse(require("fs").readFileSync(0)); console.log(x.installed.find(p=>p.pluginId==="voice-note@voice-local")?.marketplaceSource?.source||"")')"
  [[ -n "$sourcePath" && ("$sourcePath" -ef "$stable" || "$sourcePath" -ef "$ROOT") ]] || fail '未确认原声市场目录，未移除其他注册。'
  codex plugin remove voice-note@voice-local
  codex plugin marketplace remove voice-local
  if [[ "$sourcePath" -ef "$stable" && ! -L "$stable" && -f "$stable/.neko-managed" ]]; then
    mv "$stable" "$HOME/.Trash/Neko Voice marketplace $(date +%s)"
  fi
fi
if [[ -d "$dest" ]]; then mv "$dest" "$HOME/.Trash/Neko Voice $(date +%s).app"; fi
echo '已卸载原声助手。聊天历史和原始源码未更改。'
