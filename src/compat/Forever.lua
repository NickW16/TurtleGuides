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

-- NOTE: No global function overrides for Forever clients.
-- The Forever client (16001+) provides native C_QuestLog, C_Map, C_Container APIs.
-- Code should use those directly instead of the 1.12 globals.
-- If static data gaps exist (prereqs, NPC name->id/coords, zone center/name fallback),
-- optional pfDB reads may be used but core logic must remain native.
