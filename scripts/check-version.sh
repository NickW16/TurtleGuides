#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

toc="$(sed -n 's/^## Version: //p' TurtleGuides.toc | head -n1)"
core="$(sed -n 's/^TG.version = "\(.*\)"/\1/p' src/Core.lua | head -n1)"
picker="$(sed -n 's/.*version:SetText("v\(.*\)").*/\1/p' src/ui/Picker.lua | head -n1)"
testv="$(sed -n 's/.*env.eq(picker.version.value, "v\(.*\)").*/\1/p' tests/docked_settings_test.lua | head -n1)"

ok=1
for pair in "TurtleGuides.toc:$toc" "src/Core.lua:$core" "src/ui/Picker.lua:$picker" "tests/docked_settings_test.lua:$testv"; do
  name="${pair%%:*}"
  value="${pair#*:}"
  if [[ -z "$value" ]]; then
    echo "missing version in $name" >&2
    ok=0
  fi
done

if [[ "$toc" != "$core" || "$toc" != "$picker" || "$toc" != "$testv" ]]; then
  echo "version mismatch: toc=$toc core=$core picker=$picker test=$testv" >&2
  ok=0
fi

tag="${1:-}"
if [[ -n "$tag" ]]; then
  want="${tag#v}"
  if [[ "$toc" != "$want" ]]; then
    echo "tag/version mismatch: tag=$tag version=$toc" >&2
    ok=0
  fi
fi

if [[ "$ok" -ne 1 ]]; then
  exit 1
fi

echo "version ok: $toc"
