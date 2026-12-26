-- quest prerequisite hints for Forever (16001) clients
local TG = _G.TurtleGuides
local Prereqs = {}
TG.Engine.Prereqs = Prereqs

local function questTitle(self, id)
  if not id then
    return nil
  end
  local title = self.GetQuestTitleById and self:GetQuestTitleById(id)
  if title and title ~= "" then
    return title
  end
  return "#" .. tostring(id)
end

function Prereqs.missing(self, id)
  local numeric = tonumber(id)
  if not numeric then
    return {}
  end
  -- no native prerequisite data source on Forever yet
  return {}
end

function TG:GetMissingPrerequisites(id)
  return Prereqs.missing(self, id)
end

function TG:WarnStepPrerequisites(step)
  if not step then
    return
  end
  self._prereqWarned = self._prereqWarned or {}
  for _, el in ipairs(step.elements or {}) do
    if el.t == "cmd" and (el.tag == "accept" or el.tag == "turnin" or el.tag == "complete") then
      for _, id in ipairs(TG.GetElementQuestIds and TG:GetElementQuestIds(el) or {}) do
        local key = tostring(step) .. ":" .. tostring(id)
        if not self._prereqWarned[key] then
          local missing = Prereqs.missing(self, id)
          if table.getn(missing) > 0 then
            self._prereqWarned[key] = true
            local parts = {}
            for _, item in ipairs(missing) do
              if item.level then
                table.insert(parts, "level " .. tostring(item.level))
              else
                table.insert(parts, item.title or ("#" .. tostring(item.id)))
              end
            end
            self:Print(
              "Missing prerequisites for "
                .. (questTitle(self, id) or ("#" .. tostring(id)))
                .. ": "
                .. table.concat(parts, ", ")
            )
          end
        end
      end
    end
  end
end
