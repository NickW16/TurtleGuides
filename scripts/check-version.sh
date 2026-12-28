#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

read_version() {
  local name="$1"
  local value="$2"
  if [[ -z "$value" ]]; then
    echo "missing version in $name" >&2
    return 1
  fi
  return 0
}

toc="$(sed -n 's/^## Version: //p' TurtleGuides.toc | head -n1)"
toc_forever="$(sed -n 's/^## Version: //p' TurtleGuides-Forever.toc | head -n1)"
core_classic="$(sed -n 's/^TG.version = "\(.*\)"/\1/p' src/classic/Core.lua | head -n1)"
core_forever="$(sed -n 's/^TG.version = "\(.*\)"/\1/p' src/forever/Core.lua | head -n1)"
picker_classic="$(sed -n 's/.*version:SetText("v\(.*\)").*/\1/p' src/classic/ui/Picker.lua | head -n1)"
picker_forever="$(sed -n 's/.*version:SetText("v\(.*\)").*/\1/p' src/forever/ui/Picker.lua | head -n1)"
testv="$(sed -n 's/.*env.eq(picker.version.value, "v\(.*\)").*/\1/p' tests/docked_settings_test.lua | head -n1)"

ok=1
read_version "TurtleGuides.toc" "$toc" || ok=0
read_version "TurtleGuides-Forever.toc" "$toc_forever" || ok=0
read_version "src/classic/Core.lua" "$core_classic" || ok=0
read_version "src/forever/Core.lua" "$core_forever" || ok=0
read_version "src/classic/ui/Picker.lua" "$picker_classic" || ok=0
read_version "src/forever/ui/Picker.lua" "$picker_forever" || ok=0
read_version "tests/docked_settings_test.lua" "$testv" || ok=0

if [[ "$toc" != "$toc_forever" || "$toc" != "$core_classic" || "$toc" != "$core_forever" || "$toc" != "$picker_classic" || "$toc" != "$picker_forever" || "$toc" != "$testv" ]]; then
  echo "version mismatch: toc=$toc toc_forever=$toc_forever core_classic=$core_classic core_forever=$core_forever picker_classic=$picker_classic picker_forever=$picker_forever test=$testv" >&2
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
