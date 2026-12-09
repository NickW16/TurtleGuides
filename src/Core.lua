-- shared namespace and state for the addon
local TG = {}
_G.TurtleGuides = TG

function TG:CreateFrame(kind, name, parent, template)
  return _G.CreateFrame(kind, name, parent, template)
end

TG.name = "TurtleGuides"
TG.version = "0.1.0"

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

function TG:GetNumQuestLogEntries()
  if _G.GetNumQuestLogEntries then
    return _G.GetNumQuestLogEntries()
  end
  return 0
end

function TG:GetQuestLogTitle(index)
  if _G.GetQuestLogTitle then
    return _G.GetQuestLogTitle(index)
  end
end

function TG:GetNumQuestLeaderBoards(index)
  if _G.GetNumQuestLeaderBoards then
    return _G.GetNumQuestLeaderBoards(index)
  end
  return 0
end

function TG:GetQuestLogLeaderBoard(objIndex, questIndex)
  if _G.GetQuestLogLeaderBoard then
    return _G.GetQuestLogLeaderBoard(objIndex, questIndex)
  end
end

function TG:GetPlayerMapPosition(unit)
  if _G.GetPlayerMapPosition then
    return _G.GetPlayerMapPosition(unit)
  end
  return 0, 0
end
