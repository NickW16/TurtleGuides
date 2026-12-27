local env = dofile("tests/env.lua")

local function fresh()
  env.reset()
  return env.load("src/forever/Core.lua", "src/forever/compat/Text.lua", "src/forever/compat/QuestLog.lua")
end

local function withForeverLog(TG)
  local entries = {
    { title = "Header", level = 0, isHeader = true, questID = 0 },
    { title = "First Quest", level = 10, isHeader = false, questID = 101 },
    { title = "Second Quest", level = 12, isHeader = false, questID = 102 },
  }
  _G.C_QuestLog = {
    GetNumQuestLogEntries = function()
      return table.getn(entries)
    end,
    GetInfo = function(i)
      local e = entries[i]
      if not e then
        return nil
      end
      return {
        title = e.title,
        level = e.level,
        isHeader = e.isHeader,
        questID = e.questID,
      }
    end,
    GetQuestIDForLogIndex = function(i)
      local e = entries[i]
      return e and e.questID or nil
    end,
    GetLogIndexForQuestID = function(id)
      for i, e in ipairs(entries) do
        if e.questID == id then
          return i
        end
      end
      return nil
    end,
    GetTitleForQuestID = function(id)
      for _, e in ipairs(entries) do
        if e.questID == id then
          return e.title
        end
      end
      return nil
    end,
    IsComplete = function(id)
      return id == 102
    end,
    IsQuestFlaggedCompleted = function(id)
      return id == 999
    end,
    GetQuestObjectives = function(id)
      if id == 101 then
        return {
          { text = "Kill 3 boars", type = "monster", finished = false },
          { text = "Return home", type = "event", finished = true },
        }
      end
      return {}
    end,
  }
  return TG
end

return {
  test_iterate_skips_headers = function()
    local TG = withForeverLog(fresh())
    local titles = {}
    for _, title in TG:IterateQuestLog() do
      table.insert(titles, title)
    end
    env.eq(table.concat(titles, ","), "First Quest,Second Quest")
  end,

  test_lookup_strips_color_codes = function()
    local TG = withForeverLog(fresh())
    env.eq(TG:GetQuestLogIndexByTitle("|cffff0000First Quest|r"), 2)
    env.eq(TG:GetQuestLogIndexByTitle("first quest"), 2)
  end,

  test_quest_lookup_by_id = function()
    local TG = withForeverLog(fresh())
    env.eq(TG:GetQuestLogIndexById(101), 2)
    env.eq(TG:GetQuestTitleById(101), "First Quest")
  end,

  test_resolve_quest_id_uses_native_index = function()
    local TG = withForeverLog(fresh())
    env.eq(TG:GetQuestIdForLogIndex(2), 101)
    env.eq(TG:ResolveQuestId(3, nil), 102)
  end,

  test_complete_status_comes_from_native_api = function()
    local TG = withForeverLog(fresh())
    env.eq(TG:IsQuestComplete("Second Quest"), true)
    env.eq(TG:ModernQuestCompleted(999), true)
  end,

  test_objectives_are_read_from_native_api = function()
    local TG = withForeverLog(fresh())
    local objectives = TG:GetQuestObjectives("First Quest")
    env.eq(objectives[1].text, "Kill 3 boars")
    env.eq(objectives[1].done, false)
    env.eq(objectives[2].done, true)
  end,
}
