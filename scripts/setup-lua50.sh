#!/usr/bin/env bash
set -euo pipefail

version="${1:-5.0.3}"
prefix="${MISE_DATA_DIR:-$HOME/.local/share/mise}/installs/lua/$version"
bin="$prefix/bin/lua"

if [ -x "$bin" ]; then
  echo "lua $version already installed at $bin"
  exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
curl -fsSL "https://www.lua.org/ftp/lua-$version.tar.gz" -o lua.tar.gz
tar xzf lua.tar.gz
cd "lua-$version"
make >/dev/null
mkdir -p "$prefix/bin"
cp "bin/lua" "bin/luac" "$prefix/bin/"
echo "lua $version installed at $prefix/bin"
