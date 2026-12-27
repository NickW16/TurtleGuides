# Dependencies

TurtleGuides ships two client packages from the same repo: Classic (1.12.1 / 11200) and Forever (OctoWoW 16001). The runtime uses native client APIs where available.

## Classic (1.12.1)

pfQuest is required for full behavior. It supplies game data that the stock 1.12.1 client does not expose.

- Quest titles, ids, and prerequisites come from `pfDB.quests` and `pfDatabase` in [`src/compat/QuestLog.lua`](../src/compat/QuestLog.lua) and [`src/engine/Prereqs.lua`](../src/engine/Prereqs.lua).
- Zone ids, zone names, and zone centers come from `pfDB.zones` in [`src/compat/Zone.lua`](../src/compat/Zone.lua).
- Item names come from `pfDB.items` in [`src/compat/Item.lua`](../src/compat/Item.lua).
- NPC names and spawn coordinates come from `pfDB.units` and `pfDatabase.GetIDByName` in [`src/compat/Npc.lua`](../src/compat/Npc.lua).
- Account quest history comes from `pfQuest_history` in [`src/engine/Quests.lua`](../src/engine/Quests.lua). It is a weak signal because it can include other characters.
- The player zone and map position prefer `pfMap:GetPlayerMapID()`, `pfMap.minimapPlayerX`, and `pfMap.minimapPlayerY` in [`src/waypoint/State.lua`](../src/waypoint/State.lua).

ClassicAPI is required for full waypoint and marker behavior on 1.12.1.

- `UnitPosition` supplies unit world positions in [`src/compat/Zone.lua`](../src/compat/Zone.lua).
- `C_Map.GetWorldPosFromMapPos` converts guide map coordinates to world coordinates in [`src/compat/Zone.lua`](../src/compat/Zone.lua).
- `C_Map.GetPlayerMapPosition` and `C_Map.GetBestMapForUnit` are map-position fallbacks in [`src/waypoint/State.lua`](../src/waypoint/State.lua).
- `CreateVector2D` is used for those map conversions when present in [`src/compat/Zone.lua`](../src/compat/Zone.lua).
- `C_NamePlate.GetNamePlates` supplies visible nameplate tokens for NPC markers in [`src/engine/TargetMarker.lua`](../src/engine/TargetMarker.lua).
- `GetPlayerFacing` drives the arrow sprite in [`src/ui/Arrow.lua`](../src/ui/Arrow.lua).
- `GetItemStats` adds weapon DPS under `ITEM_MOD_DAMAGE_PER_SECOND_SHORT` in [`src/engine/Conditions.lua`](../src/engine/Conditions.lua). Stock 1.12.1 has `GetItemStats` but not that key, so gear gates treat a missing stat as unknown and keep the step rather than skipping it.

Lua 5.1 helpers such as `string.match`, `string.gmatch`, and `table.wipe` are used throughout the parser and engine. [`src/compat/Runtime.lua`](../src/compat/Runtime.lua) installs the small set of shims the stock client needs.

Several calls are guarded so the add-on still loads without ClassicAPI, but waypoint direction, unit markers, and world positions are reduced or unavailable. See [`docs/WAYPOINTS.md`](WAYPOINTS.md) for the coordinate caveats and `/tg waypoint` for live diagnostics.

## Forever (OctoWoW 16001)

The Forever package uses native APIs for core runtime behavior:

- Quest log, quest state, objectives, and completion come from `C_QuestLog` in [`src/compat/QuestLog.Forever.lua`](../src/compat/QuestLog.Forever.lua) and [`src/compat/Forever.lua`](../src/compat/Forever.lua).
- Player/map position comes from `C_Map` in [`src/waypoint/State.Forever.lua`](../src/waypoint/State.Forever.lua).
- Item lookup/count uses `C_Item`/`C_Container` in [`src/compat/Item.Forever.lua`](../src/compat/Item.Forever.lua).
- Native quest waypoints (`C_QuestLog.GetNextWaypoint` / `GetNextWaypointForMap`) are used as a coordinate fallback in [`src/engine/Goto.lua`](../src/engine/Goto.lua).

Static game data gaps (quest prerequisites, NPC name/id to coordinates, and some zone center/name fallbacks) are not native Lua APIs. For those gaps the Forever build can optionally read pfQuest data (`pfDB`/`pfQuest_history`) when a pfQuest-forever + pfQuest-turtle install is present. Core runtime does not depend on pfQuest code.

## Version links

- [pfQuest source](https://github.com/shagu/pfQuest)
- [pfQuest Forever build](https://octowow.st/git/praxis/pfQuest)
- [pfQuest-turtle data](https://octowow.st/git/praxis/pfQuest-turtle)
- [ClassicAPI source](https://github.com/brues-code/ClassicAPI)
