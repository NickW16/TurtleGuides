#!/usr/bin/env bash
set -euo pipefail

version="${LUA50_VERSION:-5.0.3}"
prefix="${MISE_DATA_DIR:-$HOME/.local/share/mise}/installs/lua/$version"
luac="$prefix/bin/luac"

if [ ! -x "$luac" ]; then
  echo "lua $version not found; run: mise run setup:lua50" >&2
  exit 1
fi

fail=0
while IFS= read -r -d '' f; do
  if ! "$luac" -p "$f" >/dev/null 2>&1; then
    echo "lua5.0 parse failed: $f" >&2
    "$luac" -p "$f" || true
    fail=1
  fi
done < <(find src/classic src/shared -name '*.lua' -print0 | sort -z)

if [ "$fail" -ne 0 ]; then
  exit 1
fi
echo "lua5.0 parse check: ok"
