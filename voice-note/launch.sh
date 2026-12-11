#!/bin/sh
set -eu
cd "$(dirname "$0")"
for node in /Applications/ChatGPT.app/Contents/Resources/node /Applications/Codex.app/Contents/Resources/node "$HOME/Applications/ChatGPT.app/Contents/Resources/node" "$HOME/Applications/Codex.app/Contents/Resources/node" "$(command -v node || true)" /opt/homebrew/bin/node /usr/local/bin/node; do
  if [ -x "$node" ] && "$node" -e 'process.exit(+process.versions.node.split(".")[0]<18?1:0)' 2>/dev/null; then exec "$node" ./server.cjs; fi
done
echo "Neko Voice requires Node.js 18+" >&2
exit 1
