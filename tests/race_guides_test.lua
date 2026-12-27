local env = dofile("tests/env.lua")

local function fresh()
  env.reset()
  _G.UnitFactionGroup = function()
    return "Alliance"
  end
  return env.load(
    "src/classic/Core.lua",
    "src/classic/core/Util.lua",
    "src/classic/compat/Text.lua",
    "src/classic/core/Output.lua",
    "src/classic/core/State.lua",
    "src/classic/parser/Applies.lua",
    "src/classic/parser/Context.lua",
    "src/classic/parser/Elements.lua",
    "src/classic/parser/Guide.lua",
    "src/classic/parser/Registry.lua",
    "src/shared/guides/HighElf-1-10.lua",
    "src/shared/guides/Human-1-10.lua",
    "src/shared/guides/Registry.lua",
    "src/shared/guides/Suggestions.lua"
  )
end

return {
  test_human_guide_registers = function()
    local TG = fresh()
    TG:BuildGuideIndex()
    env.eq(table.getn(TG.guides), 2)
    local guide = TG.guideByKey["Turtle Guides (A)||1-10 Elwynn Forest"]
    env.eq(guide ~= nil, true)
    env.eq(guide.defaultFor, "Human")
    env.eq(guide.next, "10-16 Westfall")
  end,

  test_human_guide_ends_at_level_ten = function()
    local TG = fresh()
    TG:BuildGuideIndex()
    local guide = TG.guideByKey["Turtle Guides (A)||1-10 Elwynn Forest"]
    local lastStep = guide.steps[table.getn(guide.steps)]
    local lastElement = lastStep.elements[table.getn(lastStep.elements)]
    env.eq(lastElement.tag, "xp")
    env.eq(lastElement.args[1], "10")
  end,
}
