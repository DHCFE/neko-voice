#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$ROOT"
fail(){ printf '原声 · %s\n' "$*" >&2; exit 1; }
[[ "$(uname -s)" == Darwin && "$(sw_vers -productVersion | cut -d. -f1)" -ge 13 ]] || fail '需要 macOS 13 或更新版本。'
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
desktop=""
for bundle in "/Applications/ChatGPT.app" "/Applications/Codex.app" "$HOME/Applications/ChatGPT.app" "$HOME/Applications/Codex.app"; do
  if [[ -f "$bundle/Contents/Info.plist" ]] && [[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$bundle/Contents/Info.plist" 2>/dev/null || :)" == com.openai.codex ]]; then
    desktop="$bundle"
    res="$bundle/Contents/Resources"
    if [[ -x "$res/node" ]] && "$res/node" -e 'process.exit(+process.versions.node.split(".")[0]<18?1:0)' 2>/dev/null; then
      export PATH="$res:$PATH"
    fi
    if [[ -x "$res/codex-cli/bin/codex" ]] && "$res/codex-cli/bin/codex" plugin add --help >/dev/null 2>&1; then
      export PATH="$res/codex-cli/bin:$PATH"
    fi
    break
  fi
done
command -v node >/dev/null && node -e 'process.exit(+process.versions.node.split(".")[0]<18?1:0)' 2>/dev/null || fail '未找到 Node.js 18+。请更新 Codex 桌面应用或安装 Node.js 18+。'
require_swift(){
  xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1 || fail '首次编译需要 Apple 命令行工具。请运行 xcode-select --install，完成后再次双击 install.command。'
}
require_codex(){
  [[ -n "$desktop" ]] || fail '请先将带 Codex 的桌面应用放到“应用程序”文件夹。'
  command -v codex >/dev/null && codex plugin add --help >/dev/null 2>&1 || fail '找不到支持本地插件的 Codex CLI，请更新桌面应用或安装 Codex CLI。'
}
export MACOSX_DEPLOYMENT_TARGET=13.0
