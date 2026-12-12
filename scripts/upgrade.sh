#!/bin/bash
# Executed only from a verified archive, with a fixed version and parent PID.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
root="$(pwd -P)"
stage="$(dirname "$(dirname "$root")")"
[[ "$1" =~ ^[1-9][0-9]*$ && "$2" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 2
[[ "$root" == "$stage/source/neko-voice" && "$(basename "$stage")" == neko-update-????????-????-????-????-???????????? ]] || exit 2
app="$HOME/Applications/Neko Voice.app"
finish(){
  local rc=$?
  trap - EXIT
  if [[ -d "$app" ]]; then /usr/bin/open -g "$app" || echo '请重新打开 Neko Voice'; fi
  # Only the isolated staging directory created by this updater is disposable.
  cd "$HOME"
  if [[ -n "${TMPDIR:-}" && "$(dirname "$stage")" -ef "$TMPDIR" && ! -L "$stage" ]]; then rm -rf "$stage"; fi
  exit "$rc"
}
trap finish EXIT
for n in {1..150}; do
  if ! kill -0 "$1" 2>/dev/null; then break; fi
  sleep 0.1
done
if kill -0 "$1" 2>/dev/null || pgrep -u "$UID" -x NekoVoice >/dev/null;then echo '助手仍在运行，已取消更新';exit 1;fi
[[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist)" == "$2" ]]
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/usr/local/bin"
unset NEKO_TEST NEKO_SIGN_IDENTITY
if codesign -dvv "$app" 2>&1 | grep '^Authority=' >/dev/null; then
  codesign -d --extract-certificates "$stage/leaf" "$app"
  export NEKO_SIGN_IDENTITY="$(shasum -a 1 "$stage/leaf0"|awk '{print toupper($1)}')"
  security find-identity -v -p codesigning | grep -F "$NEKO_SIGN_IDENTITY" >/dev/null || { echo '原签名身份不可用，保留旧版';exit 1; }
fi
/bin/bash install.command --no-launch
