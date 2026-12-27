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
    "src/shared/guides/Registry.lua",
    "src/shared/guides/Suggestions.lua"
  )
end

return {
  test_high_elf_guide_registers = function()
    local TG = fresh()
    TG:BuildGuideIndex()
    env.eq(table.getn(TG.guides), 1)
    local guide = TG.guides[1]
    env.eq(guide.name, "1-10 High Elf (A)")
    env.eq(guide.category, "Turtle Survival")
    env.eq(guide.faction, "Alliance")
    env.eq(guide.defaultFor, "HighElf")
  end,

  test_high_elf_ends_at_level_ten = function()
    local TG = fresh()
    TG:BuildGuideIndex()
    local guide = TG.guides[1]
    local lastStep = guide.steps[table.getn(guide.steps)]
    local lastElement = lastStep.elements[table.getn(lastStep.elements)]
    env.eq(lastElement.tag, "xp")
    env.eq(lastElement.args[1], "10")
  end,
}
