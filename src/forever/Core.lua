-- shared namespace and state for the addon
local TG = {}
_G.TurtleGuides = TG

TG.name = "TurtleGuides"
TG.version = "0.2.0"

function TG:CreateFrame(kind, name, parent, template)
  return CreateFrame(kind, name, parent, template)
end

function TG:PlayerMapXY(mapID)
  if C_Map and type(C_Map.GetPlayerMapPosition) == "function" then
    mapID = mapID or (type(C_Map.GetBestMapForUnit) == "function" and C_Map.GetBestMapForUnit("player") or nil)
    if not mapID then
      return nil
    end
    local ok, a, b = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not ok or a == nil then
      return nil
    end
    if type(a) == "table" then
      if type(a.GetXY) == "function" then
        local ok2, x, y = pcall(a.GetXY, a)
        if ok2 and type(x) == "number" and type(y) == "number" then
          return x, y
        end
      end
      if type(a.x) == "number" and type(a.y) == "number" then
        return a.x, a.y
      end
      return nil
    end
    if type(a) == "number" and type(b) == "number" then
      return a, b
    end
    return nil
  end
  if type(GetPlayerMapPosition) == "function" then
    local ok, x, y = pcall(GetPlayerMapPosition, "player")
    if ok and type(x) == "number" and type(y) == "number" then
      return x, y
    end
  end
  return nil
end

TG._fatal = false
TG._fatalReported = false

function TG:Fatal(err)
  if self._fatalReported then
    return
  end
  self._fatal = true
  self._fatalReported = true
  local msg = tostring(err or "unknown error")
  if self.Print then
    self:Print("disabled after error: " .. msg)
  elseif DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage("|cffff4040TurtleGuides disabled:|r " .. msg)
  end
end

TG.C = {
  gold = "|cffffd100",
  grey = "|cff9d9d9d",
  white = "|cffffffff",
  red = "|cffff4040",
  green = "|cff40ff40",
  orange = "|cffff8000",
  blue = "|cff00ccff",
  reset = "|r",
}

TG.guides = {}
TG.guideByKey = {}
TG.groups = {}
TG.currentGuide = nil
TG.currentStepIndex = 1
