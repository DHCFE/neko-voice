#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source scripts/env.sh
[[ $EUID != 0 ]] || fail '请使用当前桌面账号安装，无需 sudo。'
[[ "${1:-}" != --check ]] || exec /bin/bash check.command
[[ -z "${1:-}" || "$1" == --no-launch ]] || fail '可用选项为 --check 或 --no-launch。'
require_codex
dest="$HOME/Applications/Neko Voice.app"
stable="$HOME/Library/Application Support/Neko Voice/marketplace"
bundle=org.nekovoice.mac.helper

echo '1/3  检查本机环境'
registered="$(codex plugin list -m voice-local --available --json | node -e '
const o=JSON.parse(require("fs").readFileSync(0))
const entry=[...o.installed,...o.available].find(t=>t.marketplaceName==="voice-local")
if(entry)console.log(entry.marketplaceSource?.source||"unknown")
')"
market="$stable"
# Keep existing checkouts working. A first install can be extracted anywhere.
if [[ -n "$registered" && -d "$registered" && "$registered" -ef "$ROOT" ]]; then
  market="$ROOT"
elif [[ -n "$registered" && "$registered" != "$stable" && ! "$registered" -ef "$stable" ]]; then
  fail "已在其他目录注册 voice-local。请在原目录更新，未覆盖现有插件。原目录为 $registered"
fi
fingerprint="$(shasum -a 256 Info.plist NekoVoice.icns Sources/*.swift voice-note/native.cjs | shasum -a 256 | cut -d' ' -f1)"
reuse=false
if [[ -e "$dest" ]]; then
  [[ ! -L "$dest" && "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")" == "$bundle" ]] || fail '目标位置有其他程序，已停止安装。'
  old="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$dest/Contents/Info.plist")"
  new="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)"
  node -e 'let [a,b]=process.argv.slice(1);if(![a,b].every(x=>/^\d+\.\d+\.\d+$/.test(x)))process.exit(1);let d=a.split(".").map((v,i)=>Number(v)-Number(b.split(".")[i])).find(Boolean);if(d>0)process.exit(1)' "$old" "$new" || fail '不会降级或覆盖版本异常的 Neko Voice。'
  if [[ -f "$dest/Contents/Resources/build.sha256" && "$(cat "$dest/Contents/Resources/build.sha256")" == "$fingerprint" ]] && codesign --verify --strict "$dest"; then
    reuse=true
  else
    if [[ -z "${NEKO_SIGN_IDENTITY:-}" ]] && codesign -dvv "$dest" 2>&1 | grep '^Authority=' >/dev/null; then
      fail '已安装版使用证书签名。请用相同的 NEKO_SIGN_IDENTITY 更新，避免影响权限。'
    fi
    if pgrep -u "$UID" -x NekoVoice >/dev/null; then
      fail '升级前请先处理待发送的录音，再从原声菜单中退出。退出会清空暂存录音。'
    fi
  fi
fi
if ! $reuse; then require_swift; fi
mkdir -p "$HOME/Applications"
stage="$(mktemp -d "$HOME/Applications/.neko-build.XXXXXX")"
success=false
newmarket=false
newapp=false
cleanup(){
  if ! $success; then
    if $newapp && [[ -d "$dest" ]]; then mv "$dest" "$stage/rejected.app"; fi
    if [[ -d "$stage/previous.app" && ! -e "$dest" ]]; then mv "$stage/previous.app" "$dest"; fi
    if $newmarket && [[ -d "$stable" ]]; then mv "$stable" "$stage/failed-market"; fi
    if [[ -d "$stage/previous-market" ]]; then
      if [[ -e "$stable" ]]; then mv "$stable" "$stage/failed-market"; fi
      mv "$stage/previous-market" "$stable"
      codex plugin marketplace add "$stable" --json >/dev/null && codex plugin add voice-note@voice-local --json >/dev/null || echo '需重新检查插件注册'
    fi
  fi
  if [[ ! -d "$stage/previous.app" && ! -d "$stage/previous-market" ]] || $success; then
    rm -rf "$stage"
  else
    echo "保留了旧版本备份 $stage"
  fi
}
trap cleanup EXIT
app="$stage/Neko Voice.app"
if $reuse; then
  echo '2/3  已验证本机原声，保留现有签名和程序'
else
  echo '2/3  正在为这台 Mac 编译原声'
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
  cp Info.plist "$app/Contents/"
  cp NekoVoice.icns voice-note/native.cjs "$app/Contents/Resources/"
  echo "$fingerprint" > "$app/Contents/Resources/build.sha256"
  xcrun swiftc -O -whole-module-optimization -module-name NekoVoice Sources/*.swift -o "$app/Contents/MacOS/NekoVoice"
  codesign --force --sign "${NEKO_SIGN_IDENTITY:--}" --identifier "$bundle" "$app"
  codesign --verify --strict "$app"
  if [[ -d "$dest" ]] && codesign -dvv "$dest" 2>&1 | grep '^Authority=' >/dev/null; then
    req="$(codesign -d -r- "$dest" 2>&1 | sed -n 's/^designated => //p')"
    [[ -n "$req" ]] && codesign --verify -R="$req" "$app" || fail '签名身份不一致，未替换现有程序。'
  fi
fi
echo '3/3  安装并检查 Codex 原声插件'
if [[ "$market" == "$stable" && "$ROOT" != "$stable" ]]; then
  mkdir -p "$(dirname "$stable")" "$stage/market/.agents/plugins"
  cp .agents/plugins/marketplace.json "$stage/market/.agents/plugins/"
  cp -R voice-note "$stage/market/"
  touch "$stage/market/.neko-managed"
  if [[ -e "$stable" ]]; then
    [[ ! -L "$stable" && -f "$stable/.neko-managed" ]] || fail "该文件夹并非安装器创建，未覆盖 $stable"
    mv "$stable" "$stage/previous-market"
  fi
  mv "$stage/market" "$stable"
  newmarket=true
fi
codex plugin marketplace add "$market" --json > "$stage/source.json"
node - "$market" "$stage/source.json" <<'JS'
const fs=require('fs'),info=JSON.parse(fs.readFileSync(process.argv[3]))
if(info.marketplaceName!=='voice-local'||fs.realpathSync(info.installedRoot)!==fs.realpathSync(process.argv[2]))throw Error('voice-local 注册位置不同，未覆盖原配置。')
JS
codex plugin add voice-note@voice-local --json > "$stage/plugin.json"
installed="$(node -p 'require(process.argv[1]).installedPath' "$stage/plugin.json")"
for file in index.html native.cjs server.cjs batch.cjs skills/voice-note/SKILL.md; do
  cmp -s "voice-note/$file" "$installed/$file" || fail "插件缓存中的 $file 与项目版本不同，请检查安装目录。"
done
node scripts/doctor.cjs "$installed" --offline
if ! $reuse; then
  if [[ -d "$dest" ]]; then mv "$dest" "$stage/previous.app"; fi
  mv "$app" "$dest"
  newapp=true
  codesign --verify --strict "$dest" || fail '校验失败，恢复原版。'
fi
success=true
echo "✓ 已安装 $dest"
if [[ "${1:-}" != --no-launch ]]; then
  if ! $reuse || ! pgrep -u "$UID" -x NekoVoice >/dev/null; then open "$dest"; fi
  node scripts/doctor.cjs "$installed" || { code=$?; [[ "$code" == 2 ]] || exit "$code"; }
fi

echo '在 Codex 里说话，已有文字也可以继续录。'
echo '  ① 按住 Control + 空格说话，松开只在草稿末尾追加，最后自己点发送。若有冲突，以原声窗口的键帽为准。'
echo '  ② 轻点或按住桌面录音键。两种图标都只填入草稿，可连录多段再点发送。'
echo '右键图标可检查更新或切换外观。录音时按 Esc 取消。'
echo 'AI 安装助手可在你授权后用 Computer Use 帮你设置这款应用的麦克风和辅助功能。'
