-- npc name and spawn lookup for Forever (16001) clients
local TG = _G.TurtleGuides

local nameCache = {}

local function cleanName(name)
  if not name then
    return nil
  end
  name = string.gsub(name, "|c%x%x%x%x%x%x%x%x", "")
  name = string.gsub(name, "|r", "")
  name = string.gsub(name, "^%s*(.-)%s*$", "%1")
  name = string.gsub(name, "^%+%s*", "")
  if name == "" then
    return nil
  end
  return string.lower(name)
end

function TG:NpcIdByName(name)
  local key = cleanName(name)
  if not key then
    return nil
  end
  if nameCache[key] ~= nil then
    return nameCache[key] or nil
  end
  nameCache[key] = false
  return nil
end

function TG:NpcLocation()
  return nil
end

function TG:StepNpcLocation()
  return nil
end
