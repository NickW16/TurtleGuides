local env = dofile("tests/env.lua")

local function fresh()
  env.reset()
  -- simulate modern client: no 1.12 quest log globals
  _G.GetNumQuestLogEntries = nil
  _G.GetQuestLogTitle = nil
  _G.GetNumQuestLeaderBoards = nil
  _G.GetQuestLogLeaderBoard = nil
  _G.GetPlayerMapPosition = nil
  _G.GetBuildInfo = function()
    return "1.0.0", "70334", "Jan 1 2026", 16001
  end
  _G.C_QuestLog = {
    GetNumQuestLogEntries = function()
      return 3
    end,
    GetInfo = function(i)
      local entries = {
        { title = "Header", level = 0, isHeader = true },
        { title = "First Quest", level = 10, isHeader = false, questID = 101, isComplete = false },
        { title = "Second Quest", level = 12, isHeader = false, questID = 102, isComplete = true },
      }
      return entries[i]
    end,
    GetQuestIDForLogIndex = function(i)
      local ids = { nil, 101, 102 }
      return ids[i]
    end,
    IsComplete = function(id)
      return id == 102
    end,
    GetQuestObjectives = function(id)
      if id == 101 then
        return {
          { text = "Kill 3 boars", type = "monster", finished = false, numFulfilled = 1, numRequired = 3 },
          { text = "Return home", type = "event", finished = true, numFulfilled = 1, numRequired = 1 },
        }
      end
      return {}
    end,
  }
  _G.C_Map = {
    GetBestMapForUnit = function()
      return 1411
    end,
    GetPlayerMapPosition = function()
      return {
        GetXY = function()
          return 0.25, 0.5
        end,
      }
    end,
  }
  return env.load("src/Core.lua", "src/compat/Forever.lua", "src/compat/Text.lua", "src/compat/QuestLog.lua")
end

return {
  test_detects_forever_client = function()
    local TG = fresh()
    env.eq(TG.isForever, true)
    env.eq(TG.isVanilla, false)
  end,

  test_quest_log_shims_work = function()
    local TG = fresh()
    env.eq(_G.GetNumQuestLogEntries, nil)
    env.eq(_G.GetQuestLogTitle, nil)
    env.eq(TG:GetNumQuestLogEntries(), 3)
    local title, _, _, isHeader, _, complete, questID = TG:GetQuestLogTitle(2)
    env.eq(title, "First Quest")
    env.eq(isHeader, false)
    env.eq(complete, nil)
    env.eq(questID, 101)

    local t2, _, _, _, _, c2 = TG:GetQuestLogTitle(3)
    env.eq(t2, "Second Quest")
    env.eq(c2, 1)
  end,

  test_quest_objective_shims_work = function()
    local TG = fresh()
    env.eq(TG:GetNumQuestLeaderBoards(2), 2)
    local text, objType, done = TG:GetQuestLogLeaderBoard(1, 2)
    env.eq(text, "Kill 3 boars")
    env.eq(objType, "monster")
    env.eq(done, nil)
    local _, _, done2 = TG:GetQuestLogLeaderBoard(2, 2)
    env.eq(done2, 1)
  end,

  test_compat_questlog_reads_c_questlog = function()
    local TG = fresh()
    local titles = {}
    for _, title in TG:IterateQuestLog() do
      table.insert(titles, title)
    end
    env.eq(table.concat(titles, ","), "First Quest,Second Quest")
    env.eq(TG:GetQuestLogIndexById(101), 2)
    env.eq(TG:GetQuestTitleById(101), "First Quest")
    env.eq(TG:IsQuestComplete("Second Quest"), 1)

    local objs = TG:GetQuestObjectives("First Quest")
    env.eq(objs[1].text, "Kill 3 boars")
    env.eq(objs[1].done, false)
    env.eq(objs[2].done, true)
  end,

  test_map_position_shim_returns_112_style_coords = function()
    local TG = fresh()
    env.eq(_G.GetPlayerMapPosition, nil)
    local x, y = TG:GetPlayerMapPosition("player")
    env.eq(x, 0.25)
    env.eq(y, 0.5)
  end,

  test_container_use_does_not_taint_global = function()
    env.reset()
    _G.GetNumQuestLogEntries = nil
    _G.GetQuestLogTitle = nil
    _G.GetNumQuestLeaderBoards = nil
    _G.GetQuestLogLeaderBoard = nil
    _G.GetPlayerMapPosition = nil
    _G.UseContainerItem = nil
    _G.PickupContainerItem = nil
    _G.GetContainerNumSlots = nil
    _G.GetContainerItemLink = nil
    _G.GetContainerItemInfo = nil
    _G.GetBuildInfo = function()
      return "1.0.0", "70334", "Jan 1 2026", 16001
    end
    _G.C_QuestLog = nil
    _G.C_Map = nil
    local called = {}
    _G.C_Container = {
      GetContainerNumSlots = function()
        return 2
      end,
      GetContainerItemLink = function(bag, slot)
        return "link:" .. bag .. ":" .. slot
      end,
      GetContainerItemInfo = function()
        return { iconFileID = 1, stackCount = 3, isLocked = false }
      end,
      UseContainerItem = function(bag, slot)
        table.insert(called, { bag = bag, slot = slot })
        return "ok"
      end,
      PickupContainerItem = function() end,
    }

    local TG = env.load("src/Core.lua", "src/compat/Forever.lua")

    -- must not create secure-tainting globals on modern clients
    env.eq(_G.UseContainerItem, nil)
    env.eq(_G.PickupContainerItem, nil)
    env.eq(_G.GetContainerNumSlots, nil)
    env.eq(_G.GetContainerItemLink, nil)
    env.eq(_G.GetContainerItemInfo, nil)

    -- addon code uses TG helpers instead
    local r = TG:UseContainerItem(2, 5)
    env.eq(r, "ok")
    env.eq(called[1].bag, 2)
    env.eq(called[1].slot, 5)

    -- read helpers still work
    env.eq(TG:GetContainerNumSlots(1), 2)
    env.eq(TG:GetContainerItemLink(1, 2), "link:1:2")
    local _, count = TG:GetContainerItemInfo(1, 2)
    env.eq(count, 3)
  end,
}
