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

-- global shim so existing UI code gets BackdropTemplate and 1.12-style script globals on modern clients
if TG.isForever then
  local origCreateFrame = G.CreateFrame
  local function wrapScript(frame)
    if not frame or frame.__tgScriptWrapped then
      return frame
    end
    frame.__tgScriptWrapped = true
    local origSetScript = frame.SetScript
    if not origSetScript then
      return frame
    end
    frame.SetScript = function(self, script, handler)
      if type(handler) ~= "function" then
        return origSetScript(self, script, handler)
      end
      return origSetScript(self, script, function(f, ...)
        local ot, oe, o1 = G.this, G.event, G.arg1
        G.this = f
        if script == "OnEvent" then
          G.event = select(1, ...)
          G.arg1 = select(2, ...)
        else
          G.arg1 = select(1, ...)
        end
        local ok, err = pcall(handler, f, ...)
        G.this, G.event, G.arg1 = ot, oe, o1
        if not ok then
          error(err)
        end
      end)
    end
    return frame
  end

  G.CreateFrame = function(kind, name, parent, template)
    if TG.backdropTemplate and (template == nil or template == "") and BACKDROP_KINDS[kind] then
      template = TG.backdropTemplate
    end
    local frame = origCreateFrame(kind, name, parent, template)
    return wrapScript(frame)
  end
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
    if type(n) == "table" then
      return tonumber(n.numEntries) or tonumber(n[1]) or 0
    end
    return tonumber(n) or 0
  end

  function G.GetQuestLogTitle(index)
    if not QL.GetInfo then
      return nil
    end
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
  end
end
