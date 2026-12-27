-- shared engine stack loading for tests
local env = dofile("tests/env.lua")

local function loadEngine()
  env.reset()
  env.load(
    "src/classic/Core.lua",
    "src/classic/compat/Runtime.lua",
    "src/classic/core/Util.lua",
    "src/classic/compat/Text.lua",
    "src/classic/compat/ZoneData.lua",
    "src/classic/compat/Zone.lua",
    "src/classic/compat/Npc.lua",
    "src/classic/compat/QuestLog.lua",
    "src/classic/compat/Item.lua",
    "src/classic/core/Output.lua",
    "src/classic/core/State.lua",
    "src/classic/core/Events.lua",
    "src/classic/engine/State.lua",
    "src/classic/engine/QuestDiff.lua",
    "src/classic/engine/Quests.lua",
    "src/classic/engine/Conditions.lua",
    "src/classic/engine/Manual.lua",
    "src/classic/engine/Completion.lua",
    "src/classic/engine/Resume.lua",
    "src/classic/engine/Prereqs.lua",
    "src/classic/engine/Orphans.lua",
    "src/classic/engine/Goto.lua",
    "src/classic/engine/Navigation.lua",
    "src/classic/engine/Advance.lua",
    "src/classic/engine/Debug.lua"
  )
  local TG = _G.TurtleGuides
  TG._questLogSeeded = true
  return TG
end

return env, loadEngine
