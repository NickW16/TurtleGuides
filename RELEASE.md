## Highlights

- Split the addon into Classic and Turtle WoW Forever builds in one repository. Releases now ship **separate zip files**: one for **Classic** and one for **Forever** (each with its own package/checksum).

## Features

- Add "Elite (group) quests" and "Enable Dungeons" guide toggles (enabled by default).

## Fixes

- Detect already-completed quests via the client quest-completion API (Classic), so pre-tracked turn-ins are recognized.
- Improve waypoint arrow behavior in wrong zones: avoid stale/wrong directions, use travel handoffs (and defensive pfQuest route fallback) when traveling between zones.
- Show "In area" for radius/area objectives and use area-aware goto radius handling.
- Follow multi-goto route chains in order instead of jumping to the nearest straight-line goto.
- Improve waypoint selection by preferring pfQuest NPC, quest giver, and kill-objective locations when available.
- Prevent goto proximity from auto-advancing steps while quest objectives are still incomplete.
- Ignore stale turned-in quest state when the quest is still in the quest log with incomplete objectives.
- Hide the waypoint arrow when the guide UI is toggled off.
