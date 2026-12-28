#!/usr/bin/env bash
set -euo pipefail

version="${1:-}"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "usage: $0 X.Y.Z" >&2
  exit 1
fi

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

sed -i "s/^## Version: .*/## Version: ${version}/" TurtleGuides.toc TurtleGuides-Forever.toc
sed -i "s/^TG.version = \".*\"/TG.version = \"${version}\"/" src/classic/Core.lua src/forever/Core.lua
sed -i "s/version:SetText(\"v.*\")/version:SetText(\"v${version}\")/" src/classic/ui/Picker.lua src/forever/ui/Picker.lua
sed -i "s/env.eq(picker.version.value, \"v.*\")/env.eq(picker.version.value, \"v${version}\")/" tests/docked_settings_test.lua

echo "version set to ${version}"
