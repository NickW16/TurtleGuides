-- quest log access for Forever (16001) clients
local TG = _G.TurtleGuides

local function asString(v)
  if type(v) == "string" and v ~= "" then
    return v
  end
  return nil
end

local function numEntries()
  if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" then
    local ok, n = pcall(C_QuestLog.GetNumQuestLogEntries)
    if ok and type(n) == "number" then
      return n
    end
  end
  if type(GetNumQuestLogEntries) == "function" then
    local ok, n = pcall(GetNumQuestLogEntries)
    if ok and type(n) == "number" then
      return n
    end
  end
  return 0
end

local function questInfo(index)
  if C_QuestLog and type(C_QuestLog.GetInfo) == "function" then
    local ok, info = pcall(C_QuestLog.GetInfo, index)
    if ok and type(info) == "table" then
      return {
        title = asString(info.title),
        level = info.level,
        isHeader = info.isHeader and true or false,
        questID = tonumber(info.questID),
      }
    end
  end
  if type(GetQuestLogTitle) == "function" then
    local ok, title, level, _, isHeader, _, isComplete, questID = pcall(GetQuestLogTitle, index)
    if ok and title then
      return {
        title = asString(title),
        level = level,
        isHeader = isHeader and true or false,
        questID = tonumber(questID),
        complete = isComplete,
      }
    end
  end
  return nil
end

local function questIdForIndex(index)
  if C_QuestLog and type(C_QuestLog.GetQuestIDForLogIndex) == "function" then
    local ok, id = pcall(C_QuestLog.GetQuestIDForLogIndex, index)
    if ok and tonumber(id) then
      return tonumber(id)
    end
  end
  local info = questInfo(index)
  return info and info.questID or nil
end

local function questTitleForId(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  if C_QuestLog and type(C_QuestLog.GetTitleForQuestID) == "function" then
    local ok, title = pcall(C_QuestLog.GetTitleForQuestID, id)
    if ok and asString(title) then
      return title
    end
  end
  if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
    local ok, idx = pcall(C_QuestLog.GetLogIndexForQuestID, id)
    if ok and tonumber(idx) then
      local info = questInfo(tonumber(idx))
      if info and info.title then
        return info.title
      end
    end
  end
  return nil
end

function TG:ModernQuestCompleted(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  if C_QuestLog and type(C_QuestLog.IsQuestFlaggedCompleted) == "function" then
    local ok, value = pcall(C_QuestLog.IsQuestFlaggedCompleted, id)
    if ok then
      return value == true
    end
  end
  local flagged = _G.IsQuestFlaggedCompleted
  if type(flagged) == "function" then
    local ok, value = pcall(flagged, id)
    if ok then
      return value == true
    end
  end
  return nil
end

function TG:IterateQuestLog()
  local i = 0
  local n = numEntries()
  return function()
    i = i + 1
    while i <= n do
      local info = questInfo(i)
      if info and not info.isHeader then
        local title = info.title
        local complete = nil
        local qid = info.questID
        if qid and C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
          local ok, done = pcall(C_QuestLog.IsComplete, qid)
          if ok then
            complete = done and 1 or nil
          end
        end
        return i, title, info.level, nil, complete
      end
      i = i + 1
    end
    return nil
  end
end

function TG:GetQuestLogIndexByTitle(name)
  if not name then
    return nil
  end
  local want = self.stripCodes(name)
  local n = numEntries()
  for i = 1, n do
    local info = questInfo(i)
    if info and not info.isHeader and info.title == want then
      return i
    end
  end
  local lwant = string.lower(want)
  for i = 1, n do
    local info = questInfo(i)
    if info and not info.isHeader and info.title and string.lower(info.title) == lwant then
      return i
    end
  end
  return nil
end

function TG:IsQuestInLog(title)
  return self:GetQuestLogIndexByTitle(title) ~= nil
end

function TG:IsQuestComplete(title)
  local idx = self:GetQuestLogIndexByTitle(title)
  if not idx then
    return nil
  end
  local info = questInfo(idx)
  local qid = info and info.questID or questIdForIndex(idx)
  if qid and C_QuestLog and type(C_QuestLog.IsComplete) == "function" then
    local ok, done = pcall(C_QuestLog.IsComplete, qid)
    if ok then
      return done == true
    end
  end
  if info and info.complete ~= nil then
    return info.complete == 1 or info.complete == true
  end
  return nil
end

local function objectivesForIndex(index)
  index = tonumber(index)
  if not index then
    return nil
  end
  local qid = questIdForIndex(index)
  if qid and C_QuestLog and type(C_QuestLog.GetQuestObjectives) == "function" then
    local ok, list = pcall(C_QuestLog.GetQuestObjectives, qid)
    if ok and type(list) == "table" then
      local objectives = {}
      for j, obj in ipairs(list) do
        if type(obj) == "table" then
          objectives[j] = {
            text = asString(obj.text),
            type = obj.type,
            done = obj.finished == true or obj.done == true or obj.complete == true,
          }
        else
          objectives[j] = { text = asString(obj), type = nil, done = false }
        end
      end
      return objectives
    end
  end
  if type(GetNumQuestLeaderBoards) == "function" and type(GetQuestLogLeaderBoard) == "function" then
    local objectives = {}
    local n = GetNumQuestLeaderBoards(index)
    for j = 1, (tonumber(n) or 0) do
      local text, objType, finished = GetQuestLogLeaderBoard(j, index)
      objectives[j] = { text = text, type = objType, done = finished and true or false }
    end
    return objectives
  end
  return nil
end

local OBJECTIVE_STOP_WORDS = {
  ["and"] = true,
  bring = true,
  collect = true,
  complete = true,
  explore = true,
  find = true,
  gather = true,
  kill = true,
  killed = true,
  loot = true,
  slain = true,
  speak = true,
  talk = true,
  use = true,
}

local function objectiveWords(text)
  local clean = TG.stripCodes and TG.stripCodes(text) or tostring(text or "")
  clean = string.gsub(clean, "%(%s*[xX]?%d+[xX]?%s*%)", " ")
  clean = string.gsub(clean, "%d+%s*/%s*%d+", " ")
  clean = string.gsub(clean, "%d+", " ")
  local words = {}
  for word in string.gmatch(string.lower(clean), "[%a]+") do
    if string.len(word) > 2 and not OBJECTIVE_STOP_WORDS[word] then
      local stem = string.gsub(word, "s$", "")
      table.insert(words, stem)
    end
  end
  return words
end

local function objectiveMatchScore(el, objective)
  local wanted = objectiveWords(el and el.objectiveText)
  if table.getn(wanted) == 0 then
    return 0
  end
  local actual = objectiveWords(objective and objective.text)
  local seen, score = {}, 0
  for _, word in ipairs(wanted) do
    if not seen[word] then
      seen[word] = true
      for _, candidate in ipairs(actual) do
        if candidate == word then
          score = score + 1
          break
        end
      end
    end
  end
  return score
end

function TG:FindQuestObjective(el, objectives, fallbackIndex)
  local fallback = tonumber(fallbackIndex)
  if type(objectives) ~= "table" or not fallback then
    return nil, nil
  end
  local declared = objectives[fallback]
  local bestIndex, bestScore = fallback, objectiveMatchScore(el, declared)
  for index, objective in ipairs(objectives) do
    local score = objectiveMatchScore(el, objective)
    if score > bestScore or (score == bestScore and index == fallback) then
      bestIndex, bestScore = index, score
    end
  end
  if bestScore == 0 then
    return fallback, declared
  end
  return bestIndex, objectives[bestIndex]
end

function TG:GetQuestObjectives(title)
  return objectivesForIndex(self:GetQuestLogIndexByTitle(title))
end

function TG:GetQuestObjectivesById(id)
  return objectivesForIndex(self:GetQuestLogIndexById(id))
end

function TG:GetObjectiveDone(title, objNum)
  local objectives = self:GetQuestObjectives(title)
  if not objectives or not objectives[objNum] then
    return nil
  end
  return objectives[objNum].done
end

function TG:GetQuestIdsForLogIndex(index)
  index = tonumber(index)
  if not index then
    return nil
  end
  local id = questIdForIndex(index)
  if id then
    return { id }
  end
  return nil
end

function TG:GetQuestIdForLogIndex(index)
  local ids = self:GetQuestIdsForLogIndex(index)
  return ids and ids[1] or nil
end

function TG:GetQuestLogIndexById(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  local ledger = type(self.GetQuestLedger) == "function" and self:GetQuestLedger() or nil
  if ledger then
    local rec = ledger.byId[id]
    if rec and rec.logIndex then
      return rec.logIndex
    end
  end
  if C_QuestLog and type(C_QuestLog.GetLogIndexForQuestID) == "function" then
    local ok, idx = pcall(C_QuestLog.GetLogIndexForQuestID, id)
    if ok and tonumber(idx) and tonumber(idx) > 0 then
      return tonumber(idx)
    end
  end
  local n = numEntries()
  for i = 1, n do
    local qid = questIdForIndex(i)
    if qid == id then
      return i
    end
  end
  return nil
end

function TG:GetQuestTitleById(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  local ledger = type(self.GetQuestLedger) == "function" and self:GetQuestLedger() or nil
  if ledger then
    local rec = ledger.byId[id]
    if rec and rec.title then
      return rec.title
    end
  end
  local title = questTitleForId(id)
  if title then
    return title
  end
  local idx = self:GetQuestLogIndexById(id)
  if idx then
    local info = questInfo(idx)
    return info and info.title or nil
  end
  return nil
end

function TG:ResolveQuestId(index, explicitId)
  index = tonumber(index)
  explicitId = tonumber(explicitId)
  if index then
    local id = self:GetQuestIdForLogIndex(index)
    if id then
      return id
    end
  end
  return explicitId
end
