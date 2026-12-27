local env = dofile("tests/env.lua")

return {
  test_context_uses_player_info = function()
    env.reset()
    local TG = env.load(
      "src/classic/Core.lua",
      "src/classic/core/Util.lua",
      "src/classic/core/Output.lua",
      "src/classic/core/State.lua",
      "src/classic/parser/Applies.lua",
      "src/classic/parser/Context.lua"
    )
    local ctx = TG.Parser.Context.player()
    env.eq(ctx.class, "MAGE")
    env.eq(ctx.race, "Undead")
    env.eq(ctx.race2, "Scourge")
    env.eq(ctx.faction, "Horde")
    env.eq(ctx.level, 42)
    env.eq(ctx.sex, 2)
  end,
}
