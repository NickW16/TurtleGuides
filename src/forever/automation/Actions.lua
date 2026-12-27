-- automatic quest, vendor, flight, and item actions
local TG = _G.TurtleGuides
local strtrim = TG.Util.strtrim
local Actions = {}
TG.Automation = TG.Automation or {}
TG.Automation.Actions = Actions

TG._lastAutoTurnin = TG._lastAutoTurnin or 0
TG._lastAutoTurninQuest = TG._lastAutoTurninQuest or nil
TG._autoTurninCooldown = 3

local function autoOn()
  return TG.db and TG.db.autoTurnIn
end

local function canAutoTurnin(questId)
  local now = GetTime and GetTime() or 0
  if TG._lastAutoTurninQuest == questId and (now - TG._lastAutoTurnin) < TG._autoTurninCooldown then
    return false
  end
  return true
end

local function recordAutoTurnin(questId)
  TG._lastAutoTurnin = GetTime and GetTime() or 0
  TG._lastAutoTurninQuest = questId
end

local function hasBagSpace()
  for bag = 0, 4 do
    local slots = TG:GetContainerNumSlots(bag) or 0
    for slot = 1, slots do
      local _, count = TG:GetContainerItemInfoCompat(bag, slot)
      if not count then
        return true
      end
    end
  end
  return false
end

local function safeCall(fn, ...)
  if type(fn) ~= "function" then
    return nil
  end
  local ok, a, b, c, d = pcall(fn, ...)
  if ok then
    return a, b, c, d
  end
  return nil
end

function TG:OnQuestDetail()
  if not autoOn() then
    return
  end
  local now = GetTime and GetTime() or 0
  if (now - (self._lastAutoAccept or 0)) < 1 then
    return
  end
  self._lastAutoAccept = now
  if type(AcceptQuest) == "function" then
    pcall(AcceptQuest)
  end
end

function TG:OnQuestProgress()
  if not autoOn() then
    return
  end
  local now = GetTime and GetTime() or 0
  if (now - (self._lastAutoProgress or 0)) < 1 then
    return
  end
  self._lastAutoProgress = now
  local completable = safeCall(IsQuestCompletable)
  if completable and type(CompleteQuest) == "function" then
    pcall(CompleteQuest)
  end
end

function TG:OnQuestComplete()
  if not autoOn() then
    return
  end
  local choices = safeCall(GetNumQuestChoices) or 0
  local questTitle = safeCall(GetTitleText)
  if choices <= 1 then
    if choices == 1 then
      local link = safeCall(GetQuestItemLink, "reward", 1)
      if link and not hasBagSpace() then
        self:Print("Bag full - cannot auto-turnin quest reward. Free up space.")
        return
      end
    end
    if questTitle and not canAutoTurnin(questTitle) then
      self:Print("Auto-turnin on cooldown for: " .. tostring(questTitle))
      return
    end
    if type(GetQuestReward) == "function" then
      pcall(GetQuestReward, choices == 1 and 1 or 1)
      if questTitle then
        recordAutoTurnin(questTitle)
      end
    end
  else
    self:Print("Multiple quest rewards - please choose manually.")
  end
end

function TG:OnGossipShow()
  if self:AutoSelectTaxiGossip() then
    return
  end
  if not autoOn() then
    return
  end
  -- gossip auto-select is disabled on Forever until native flow is confirmed safe
  if TG.isForever then
    return
  end
  local now = GetTime and GetTime() or 0
  if (now - (self._lastAutoGossip or 0)) < 1 then
    return
  end
  self._lastAutoGossip = now
  -- modern C_GossipInfo path (best effort; disabled by default on Forever until confirmed safe)
  if (not TG.isForever) and C_GossipInfo then
    if type(C_GossipInfo.GetActiveQuests) == "function" and type(C_GossipInfo.SelectActiveQuest) == "function" then
      local ok, quests = pcall(C_GossipInfo.GetActiveQuests)
      if ok and type(quests) == "table" then
        for index, q in ipairs(quests) do
          local complete = q.isComplete or q.isCompleteQuest or q.complete
          local title = q.title
          local qid = q.questID or q.questId
          if complete and not (title and not canAutoTurnin(title)) then
            pcall(C_GossipInfo.SelectActiveQuest, qid or index)
            if title then
              recordAutoTurnin(title)
            end
            return
          end
        end
      end
    end
    if
      type(C_GossipInfo.GetAvailableQuests) == "function" and type(C_GossipInfo.SelectAvailableQuest) == "function"
    then
      local ok, quests = pcall(C_GossipInfo.GetAvailableQuests)
      if ok and type(quests) == "table" then
        local q = quests[1]
        if q then
          local qid = q.questID or q.questId
          pcall(C_GossipInfo.SelectAvailableQuest, qid or 1)
          return
        end
      end
    end
  end
  -- classic fallback
  local active = {}
  if type(GetGossipActiveQuests) == "function" then
    active = { GetGossipActiveQuests() }
  end
  local i, idx = 1, 1
  while active[i] do
    local title = active[i]
    local isComplete = active[i + 3]
    if isComplete then
      if not (title and not canAutoTurnin(title)) and type(SelectGossipActiveQuest) == "function" then
        pcall(SelectGossipActiveQuest, idx)
        if title then
          recordAutoTurnin(title)
        end
        return
      end
    end
    i = i + 5
    idx = idx + 1
  end
  local available = {}
  if type(GetGossipAvailableQuests) == "function" then
    available = { GetGossipAvailableQuests() }
  end
  i, idx = 1, 1
  while available[i] do
    if type(SelectGossipAvailableQuest) == "function" then
      pcall(SelectGossipAvailableQuest, idx)
      return
    end
    i = i + 6
    idx = idx + 1
  end
end

function TG:OnQuestGreeting()
  if not autoOn() then
    return
  end
  if TG.isForever then
    return
  end
  local numActive = GetNumActiveQuests and GetNumActiveQuests() or 0
  local numAvailable = GetNumAvailableQuests and GetNumAvailableQuests() or 0
  for i = 1, numActive do
    local title, isComplete = GetActiveTitle(i)
    if isComplete and type(SelectActiveQuest) == "function" then
      if not (title and not canAutoTurnin(title)) then
        pcall(SelectActiveQuest, i)
        if title then
          recordAutoTurnin(title)
        end
        return
      end
    end
  end
  for i = 1, numAvailable do
    if type(SelectAvailableQuest) == "function" then
      pcall(SelectAvailableQuest, i)
      return
    end
  end
end

local function cleanFlightText(text)
  if not text then
    return ""
  end
  if TG.cleanRxpColors then
    text = TG.cleanRxpColors(text)
  end
  text = string.gsub(text, "|T.-|t", "")
  text = string.gsub(text, "%s+", " ")
  return strtrim(text)
end

local function flightDestination(el)
  local dest = cleanFlightText(el.args and el.args[1] or "")
  if dest ~= "" then
    return dest
  end
  local text = cleanFlightText(el.text or "")
  local parsed = string.match(text, "^[Ff]ly%s+to%s+(.+)$")
  return parsed and strtrim(parsed) or text
end

TG.FlightDestination = flightDestination

local function currentFlightElements()
  local step = TG.CurrentStep and TG:CurrentStep()
  if not step then
    return nil, nil, nil
  end
  local flyEl, fpEl
  for _, el in ipairs(step.elements or {}) do
    if el.t == "cmd" and (el.tag == "fly" or el.tag == "f") then
      flyEl = flyEl or el
    elseif el.t == "cmd" and el.tag == "fp" then
      fpEl = fpEl or el
    end
  end
  return step, flyEl, fpEl
end

local function currentStepWantsTaxi()
  local step, flyEl, fpEl = currentFlightElements()
  if flyEl or fpEl then
    return step
  end
  return nil
end

function TG:CurrentFlightStep()
  return currentStepWantsTaxi()
end

function TG:CurrentFlyElement()
  local _, flyEl = currentFlightElements()
  return flyEl
end

function TG:StepHasFlightPathElement(step)
  for _, el in ipairs(step and step.elements or {}) do
    if el.t == "cmd" and el.tag == "fp" then
      return true
    end
  end
  return false
end

function TG:ClearAutoFlight()
  self._autoFlightStep = nil
  self._autoFlightElement = nil
  self._autoFlightStarted = nil
  self._autoFlightTried = nil
end

function TG:AutoSelectTaxiGossip()
  -- no native/safe taxi-gossip automation on Forever yet
  return false
end

function TG:AutoTakeFlight(_step, _el)
  -- no native/safe taxi automation on Forever yet
  return false
end

local function currentStepUseItemIds()
  local ids = {}
  local step = TG.CurrentStep and TG:CurrentStep()
  if not step then
    return ids
  end
  for _, el in ipairs(step.elements or {}) do
    if el.t == "cmd" and el.tag == "use" then
      local args = table.concat(el.args or {}, " ")
      local id = tonumber(string.match(args, "%d+"))
      if id then
        ids[id] = true
      end
    end
  end
  return ids
end

function TG:AutoUseQuestItems()
  if not (TG.db and TG.db.autoUseQuestItems) then
    return
  end
  -- disabled on Forever: secure/protected item use cannot be triggered safely from addon code
  if TG.isForever then
    return
  end
  local ids = currentStepUseItemIds()
  if not next(ids) then
    return
  end
  for bag = 0, 4 do
    local slots = TG:GetContainerNumSlots(bag) or 0
    for slot = 1, slots do
      local link = select(1, TG:GetContainerItemInfoCompat(bag, slot))
      if link then
        local id = tonumber(string.match(link, "item:(%d+)"))
        if id and ids[id] then
          if TG._autoUseStep == TG.currentStepIndex and TG._autoUseItem == id then
            return
          end
          TG._autoUseStep = TG.currentStepIndex
          TG._autoUseItem = id
          TG:UseContainerItemCompat(bag, slot)
          if TG.SignalManualAction then
            TG:SignalManualAction("use")
          end
          return
        end
      end
    end
  end
end

function TG:AutoBuyVendor()
  -- no native/safe merchant automation on Forever yet
  return
end

Actions.canAutoTurnin = canAutoTurnin
Actions.hasBagSpace = hasBagSpace
Actions.currentStepUseItemIds = currentStepUseItemIds
