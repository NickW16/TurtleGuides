-- compatibility shims for the Forever (Mainline/Camelot, 16001) client
local TG = _G.TurtleGuides
local G = _G

-- client detection
local build = 0
if G.GetBuildInfo then
  local _, _, _, b = G.GetBuildInfo()
  build = tonumber(b) or 0
end
TG.isForever = build >= 16000 or (G.C_QuestLog ~= nil and G.C_Map ~= nil and G.GetQuestLogTitle == nil)
TG.isVanilla = not TG.isForever

-- lua 5.0 name present on 1.12; keep it available on modern lua too
if not table.getn then
  table.getn = function(t)
    return #t
  end
end

-- backdrop template for 9.0+/12.x clients
TG.backdropTemplate = (G.BackdropTemplateMixin and "BackdropTemplate") or nil

local BACKDROP_KINDS = {
  Frame = true,
  Button = true,
  EditBox = true,
  CheckButton = true,
  ScrollFrame = true,
  Slider = true,
  StatusBar = true,
}

function TG:CreateFrame(kind, name, parent, template)
  if self.backdropTemplate and (template == nil or template == "") and BACKDROP_KINDS[kind] then
    template = self.backdropTemplate
  end
  return G.CreateFrame(kind, name, parent, template)
end

-- normalize script handlers so code can use (self, ...) on both clients
function TG:WrapScript(frame, script, fn)
  frame:SetScript(script, fn)
end

function TG:FrameEventArgs(frame, eventArg, ...)
  local ev = eventArg or G.event
  if select("#", ...) > 0 then
    return frame, ev, ...
  end
  return frame, ev, G.arg1, G.arg2, G.arg3, G.arg4, G.arg5
end

function TG:FrameElapsed(_frame, elapsedArg)
  if elapsedArg ~= nil then
    return elapsedArg
  end
  return G.arg1 or 0
end

function TG:FrameSelf(selfArg)
  return selfArg or G.this
end

function TG:ApplyBackdrop(frame, backdrop)
  if frame and frame.SetBackdrop then
    frame:SetBackdrop(backdrop)
  end
end

function TG:SetBackdropColor(frame, ...)
  if frame and frame.SetBackdropColor then
    frame:SetBackdropColor(...)
  end
end

function TG:SetBackdropBorderColor(frame, ...)
  if frame and frame.SetBackdropBorderColor then
    frame:SetBackdropBorderColor(...)
  end
end

function TG:GetAddOnMetadata(name, field)
  if G.C_AddOns and G.C_AddOns.GetAddOnMetadata then
    return G.C_AddOns.GetAddOnMetadata(name, field)
  end
  if G.GetAddOnMetadata then
    return G.GetAddOnMetadata(name, field)
  end
  return nil
end

-- 1.12 quest log globals for Forever clients (so existing code paths keep working)
if G.C_QuestLog and type(G.GetQuestLogTitle) ~= "function" then
  local QL = G.C_QuestLog

  function G.GetNumQuestLogEntries()
    local n = QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries() or 0
-- quest log compat for Forever clients (no global taint)
function TG:GetNumQuestLogEntries()
  local QL = G.C_QuestLog
  if QL and QL.GetNumQuestLogEntries then
    local n = QL.GetNumQuestLogEntries()
    if type(n) == "table" then
      return tonumber(n.numEntries) or tonumber(n[1]) or 0
    end
    return tonumber(n) or 0
  end

  function G.GetQuestLogTitle(index)
    if not QL.GetInfo then
      return nil
    end
  if G.GetNumQuestLogEntries then
    return G.GetNumQuestLogEntries()
  end
  return 0
end

function TG:GetQuestLogTitle(index)
  local QL = G.C_QuestLog
  if QL and QL.GetInfo then
    local info = QL.GetInfo(index)
    if not info then
      return nil
    end
    local complete = info.isComplete
    if complete == nil and info.questID and QL.IsComplete then
      local ok, v = pcall(QL.IsComplete, info.questID)
      if ok then
        complete = v and 1 or nil
      end
    elseif complete == true then
      complete = 1
    elseif complete == false then
      complete = nil
    end
    return info.title, info.level, info.tagInfo, info.isHeader, info.isCollapsed, complete, info.questID
  end

  function G.GetNumQuestLeaderBoards(index)
  if G.GetQuestLogTitle then
    return G.GetQuestLogTitle(index)
  end
end

function TG:GetNumQuestLeaderBoards(index)
  local QL = G.C_QuestLog
  if QL then
    local info = QL.GetInfo and QL.GetInfo(index)
    local questID = info and info.questID
    if not questID and QL.GetQuestIDForLogIndex then
      local ok, id = pcall(QL.GetQuestIDForLogIndex, index)
      if ok then
        questID = id
      end
    end
    if not questID or not QL.GetQuestObjectives then
      return 0
    end
    local ok, objs = pcall(QL.GetQuestObjectives, questID)
    if not ok or type(objs) ~= "table" then
      return 0
    end
    return #objs
  end

  function G.GetQuestLogLeaderBoard(objIndex, questIndex)
    if questID and QL.GetQuestObjectives then
      local ok, objs = pcall(QL.GetQuestObjectives, questID)
      if ok and type(objs) == "table" then
        return #objs
      end
    end
    if not G.GetNumQuestLeaderBoards then
      return 0
    end
  end
  if G.GetNumQuestLeaderBoards then
    return G.GetNumQuestLeaderBoards(index)
  end
  return 0
end

function TG:GetQuestLogLeaderBoard(objIndex, questIndex)
  local QL = G.C_QuestLog
  if QL then
    local info = QL.GetInfo and QL.GetInfo(questIndex)
    local questID = info and info.questID
    if not questID and QL.GetQuestIDForLogIndex then
      local ok, id = pcall(QL.GetQuestIDForLogIndex, questIndex)
      if ok then
        questID = id
      end
    end
    if not questID or not QL.GetQuestObjectives then
      return nil
    end
    local ok, objs = pcall(QL.GetQuestObjectives, questID)
    if not ok or type(objs) ~= "table" then
      return nil
    end
    local obj = objs[objIndex]
    if not obj then
      return nil
    end
    local text = obj.text
    if (not text or text == "") and obj.numFulfilled and obj.numRequired then
      text = tostring(obj.numFulfilled) .. "/" .. tostring(obj.numRequired)
    end
    return text, obj.type, obj.finished and 1 or nil
  end
end

-- 1.12 map position global for Forever clients
if type(G.GetPlayerMapPosition) ~= "function" and G.C_Map then
  function G.GetPlayerMapPosition(unit)
    local mapID = G.C_Map.GetBestMapForUnit and G.C_Map.GetBestMapForUnit(unit or "player")
    if not mapID then
      return 0, 0
    end
    local pos = G.C_Map.GetPlayerMapPosition and G.C_Map.GetPlayerMapPosition(mapID, unit or "player")
    if not pos then
      return 0, 0
    end
    if pos.GetXY then
      return pos:GetXY()
    end
    if pos.x and pos.y then
      return pos.x, pos.y
    end
    return 0, 0
  end
end

-- 1.12 container globals for Forever clients
if G.C_Container then
  local C = G.C_Container

  if type(G.GetContainerNumSlots) ~= "function" and type(C.GetContainerNumSlots) == "function" then
    function G.GetContainerNumSlots(bag)
      return C.GetContainerNumSlots(bag)
    end
  end

  if type(G.GetContainerItemLink) ~= "function" and type(C.GetContainerItemLink) == "function" then
    function G.GetContainerItemLink(bag, slot)
      return C.GetContainerItemLink(bag, slot)
    end
  end

  if type(G.GetContainerItemInfo) ~= "function" and type(C.GetContainerItemInfo) == "function" then
    function G.GetContainerItemInfo(bag, slot)
      local info = C.GetContainerItemInfo(bag, slot)
      if type(info) == "table" then
        return info.iconFileID,
          info.stackCount,
          info.isLocked,
          info.quality,
          info.isReadable,
          info.hasLoot,
          info.hyperlink
      end
      return nil
    end
  end

  if type(G.UseContainerItem) ~= "function" and type(C.UseContainerItem) == "function" then
    function G.UseContainerItem(bag, slot, ...)
      return C.UseContainerItem(bag, slot, ...)
    end
  end

  if type(G.PickupContainerItem) ~= "function" and type(C.PickupContainerItem) == "function" then
    function G.PickupContainerItem(bag, slot)
      return C.PickupContainerItem(bag, slot)
    end
    if questID and QL.GetQuestObjectives then
      local ok, objs = pcall(QL.GetQuestObjectives, questID)
      if ok and type(objs) == "table" then
        local obj = objs[objIndex]
        if not obj then
          return nil
        end
        local text = obj.text
        if (not text or text == "") and obj.numFulfilled and obj.numRequired then
          text = tostring(obj.numFulfilled) .. "/" .. tostring(obj.numRequired)
        end
        return text, obj.type, obj.finished and 1 or nil
      end
    end
    if not G.GetQuestLogLeaderBoard then
      return nil
    end
  end
  if G.GetQuestLogLeaderBoard then
    return G.GetQuestLogLeaderBoard(objIndex, questIndex)
  end
end

-- map position compat for Forever clients (no global taint)
function TG:GetPlayerMapPosition(unit)
  if G.C_Map then
    local mapID = G.C_Map.GetBestMapForUnit and G.C_Map.GetBestMapForUnit(unit or "player")
    if mapID then
      local pos = G.C_Map.GetPlayerMapPosition and G.C_Map.GetPlayerMapPosition(mapID, unit or "player")
      if pos then
        if pos.GetXY then
          return pos:GetXY()
        end
        if pos.x and pos.y then
          return pos.x, pos.y
        end
      end
    end
    if not G.GetPlayerMapPosition then
      return 0, 0
    end
  end
  if G.GetPlayerMapPosition then
    return G.GetPlayerMapPosition(unit)
  end
  return 0, 0
end

-- container compat (avoid tainting Blizzard globals on modern clients)
function TG:GetContainerNumSlots(bag)
  local C = G.C_Container
  if C and type(C.GetContainerNumSlots) == "function" then
    return C.GetContainerNumSlots(bag)
  end
  if type(G.GetContainerNumSlots) == "function" then
    return G.GetContainerNumSlots(bag)
  end
  return 0
end

function TG:GetContainerItemLink(bag, slot)
  local C = G.C_Container
  if C and type(C.GetContainerItemLink) == "function" then
    return C.GetContainerItemLink(bag, slot)
  end
  if type(G.GetContainerItemLink) == "function" then
    return G.GetContainerItemLink(bag, slot)
  end
end

function TG:GetContainerItemInfo(bag, slot)
  local C = G.C_Container
  if C and type(C.GetContainerItemInfo) == "function" then
    local info = C.GetContainerItemInfo(bag, slot)
    if type(info) == "table" then
      return info.iconFileID,
        info.stackCount,
        info.isLocked,
        info.quality,
        info.isReadable,
        info.hasLoot,
        info.hyperlink
    end
    if info ~= nil then
      return C.GetContainerItemInfo(bag, slot)
    end
    return nil
  end
  if type(G.GetContainerItemInfo) == "function" then
    return G.GetContainerItemInfo(bag, slot)
  end
end

function TG:UseContainerItem(bag, slot, ...)
  local C = G.C_Container
  if C and type(C.UseContainerItem) == "function" then
    return C.UseContainerItem(bag, slot, ...)
  end
  if type(G.UseContainerItem) == "function" then
    return G.UseContainerItem(bag, slot, ...)
  end
end
