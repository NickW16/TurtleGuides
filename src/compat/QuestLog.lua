-- quest log access for 1.12 and Forever (Mainline/Camelot) clients
local TG = _G.TurtleGuides
local G = _G

local function extractDbTitle(v)
  if type(v) == "string" and v ~= "" and v ~= "_" then
    return v
  end
  if type(v) == "table" then
    local t = v["T"] or v["t"] or v[1]
    if type(t) == "string" and t ~= "" and t ~= "_" then
      return t
    end
  end
  return nil
end

local function questTitleFromDb(id)
  if not pfDB or type(pfDB["quests"]) ~= "table" then
    return nil
  end
  local qdb = pfDB["quests"]
  local loc = qdb["loc"]
  local title = loc and extractDbTitle(loc[id])
  if title then
    return title
  end
  local locale = (GetLocale and GetLocale()) or "enUS"
  local tries = { locale, locale .. "-turtle", "enUS", "enUS-turtle" }
  for _, key in ipairs(tries) do
    local tbl = qdb[key]
    title = type(tbl) == "table" and extractDbTitle(tbl[id]) or nil
    if title then
      return title
    end
  end
  for key, tbl in pairs(qdb) do
    if
      type(key) == "string"
      and type(tbl) == "table"
      and (string.find(key, "enUS", 1, true) or string.find(key, locale, 1, true))
    then
      title = extractDbTitle(tbl[id])
      if title then
        return title
      end
    end
  end
  return nil
end

local titleIdCache = {}

local function questIdsByTitle(title)
  local ids, seen = {}, {}
  if not title or title == "" or not pfDB or type(pfDB["quests"]) ~= "table" then
    return ids
  end
  local want = string.lower(title)
  local cached = titleIdCache[want]
  if cached then
    return cached
  end
  for _, tbl in pairs(pfDB["quests"]) do
    if type(tbl) == "table" then
      for id, value in pairs(tbl) do
        local candidateTitle = extractDbTitle(value)
        local candidateId = tonumber(id)
        if candidateId and candidateTitle and string.lower(candidateTitle) == want and not seen[candidateId] then
          seen[candidateId] = true
          table.insert(ids, candidateId)
        end
      end
    end
  end
  table.sort(ids)
  titleIdCache[want] = ids
  return ids
end

local function parseQuestLinkId(link)
  local id = string.match(tostring(link or ""), "|Hquest:(%d+):")
  return tonumber(id)
end

local function numEntries()
  if G.C_QuestLog and type(G.C_QuestLog.GetNumQuestLogEntries) == "function" then
    local n = G.C_QuestLog.GetNumQuestLogEntries()
    if type(n) == "table" then
      return tonumber(n.numEntries) or tonumber(n[1]) or 0
    end
    return tonumber(n) or 0
  end
  if type(G.GetNumQuestLogEntries) == "function" then
    local n = G.GetNumQuestLogEntries()
    return tonumber(n) or 0
  end
  return 0
end

local function questInfo(index)
  if G.C_QuestLog and type(G.C_QuestLog.GetInfo) == "function" then
    local info = G.C_QuestLog.GetInfo(index)
    if type(info) == "table" then
      local complete = info.isComplete
      if complete == nil and info.questID and G.C_QuestLog.IsComplete then
        local ok, v = pcall(G.C_QuestLog.IsComplete, info.questID)
        if ok then
          complete = v and 1 or nil
        end
      elseif complete == true then
        complete = 1
      elseif complete == false then
        complete = nil
      end
      return {
        title = info.title,
        level = info.level,
        tag = info.tagInfo or info.frequency,
        isHeader = info.isHeader,
        isComplete = complete,
        questID = info.questID,
      }
    end
    return nil
  end
  if type(G.GetQuestLogTitle) == "function" then
    local title, level, tag, isHeader, _, isComplete, seventh, eighth = G.GetQuestLogTitle(index)
    if not title and not isHeader then
      return nil
    end
    local questID = tonumber(seventh) or tonumber(eighth) or parseQuestLinkId(eighth) or parseQuestLinkId(seventh)
    return {
      title = title,
      level = level,
      tag = tag,
      isHeader = isHeader,
      isComplete = isComplete,
      questID = questID,
    }
  end
  return nil
end

local function questObjectivesByQuestID(questID)
  local out = {}
  if not questID or not (G.C_QuestLog and type(G.C_QuestLog.GetQuestObjectives) == "function") then
    return out
  end
  local ok, list = pcall(G.C_QuestLog.GetQuestObjectives, questID)
  if not ok or type(list) ~= "table" then
    return out
  end
  for i, obj in ipairs(list) do
    out[i] = {
      text = obj.text,
      type = obj.type,
      done = obj.finished and true or false,
      numFulfilled = obj.numFulfilled,
      numRequired = obj.numRequired,
    }
  end
  return out
end

local function questObjectivesByIndex(index)
  local info = questInfo(index)
  if info and info.questID then
    local objs = questObjectivesByQuestID(info.questID)
    if table.getn(objs) > 0 then
      return objs
    end
  end
  local objectives = {}
  if type(G.GetNumQuestLeaderBoards) ~= "function" or type(G.GetQuestLogLeaderBoard) ~= "function" then
    return objectives
  end
  local num = G.GetNumQuestLeaderBoards(index)
  for j = 1, (num or 0) do
    local text, objType, finished = G.GetQuestLogLeaderBoard(j, index)
    objectives[j] = { text = text, type = objType, done = finished and true or false }
  end
  return objectives
end

function TG:ModernQuestCompleted(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  if G.C_QuestLog and type(G.C_QuestLog.IsQuestFlaggedCompleted) == "function" then
    local ok, value = pcall(G.C_QuestLog.IsQuestFlaggedCompleted, id)
    if ok then
      return value == true
    end
  end
  local flagged = G.IsQuestFlaggedCompleted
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
        return i, info.title, info.level, info.tag, info.isComplete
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
  return info and info.isComplete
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

-- finds the live leaderboard objective that matches a guide's comment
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
  local idx = self:GetQuestLogIndexByTitle(title)
  if not idx then
    return nil
  end
  return questObjectivesByIndex(idx)
end

function TG:GetQuestObjectivesById(id)
  local idx = self:GetQuestLogIndexById(id)
  if not idx then
    return nil
  end
  return questObjectivesByIndex(idx)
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
  local info = questInfo(index)
  if not info or info.isHeader then
    return nil
  end
  local title = info.title
  local logId = tonumber(info.questID)
  if not logId and G.C_QuestLog and type(G.C_QuestLog.GetQuestIDForLogIndex) == "function" then
    local okId, id = pcall(G.C_QuestLog.GetQuestIDForLogIndex, index)
    if okId then
      logId = tonumber(id)
    end
  end
  if not logId and type(G.GetQuestLogTitle) == "function" then
    local _, _, _, _, _, _, seventh, eighth = G.GetQuestLogTitle(index)
    logId = tonumber(seventh) or tonumber(eighth) or parseQuestLinkId(eighth) or parseQuestLinkId(seventh)
  end
  if not logId then
    local getQuestLink = G.GetQuestLinkForLogIndex
    if not getQuestLink and type(G.GetQuestLink) == "function" then
      getQuestLink = function(logIndex)
        return G.GetQuestLink(logIndex)
      end
    end
    if getQuestLink then
      local okLink, link = pcall(getQuestLink, index)
      if okLink then
        local id = parseQuestLinkId(link)
        if id and (not questTitleFromDb(id) or not title or questTitleFromDb(id) == title) then
          logId = id
        end
      end
    end
  end
  local byTitle = questIdsByTitle(title)

  local exact = {}
  if logId and logId > 0 then
    table.insert(exact, logId)
  end
  if pfDatabase and type(pfDatabase.GetQuestIDs) == "function" then
    local okIds, candidates = pcall(pfDatabase.GetQuestIDs, index)
    if okIds and type(candidates) == "table" then
      for _, id in pairs(candidates) do
        id = tonumber(id)
        if id and id > 0 then
          local t = questTitleFromDb(id)
          if not t or not title or t == title then
            local exists = false
            for _, v in ipairs(exact) do
              if v == id then
                exists = true
                break
              end
            end
            if not exists then
              table.insert(exact, id)
            end
          end
        end
      end
    end
  end
  if table.getn(exact) > 0 then
    table.sort(exact)
    return exact
  end

  if title and title ~= "" then
    local out, seen = {}, {}
    local function addIds(ids)
      for _, id in ipairs(ids or {}) do
        if not seen[id] then
          seen[id] = true
          table.insert(out, id)
        end
      end
    end
    addIds(byTitle)
    if pfDB and type(pfDB["quests"]) == "table" then
      local seenDataId = {}
      for _, tbl in pairs(pfDB["quests"]) do
        local data = type(tbl) == "table" and tbl["data"] or nil
        if type(data) == "table" then
          for id, qdata in pairs(data) do
            id = tonumber(id)
            if id and qdata and not seenDataId[id] then
              seenDataId[id] = true
              local questTitle = questTitleFromDb(id)
              if questTitle == title and not seen[id] then
                seen[id] = true
                table.insert(out, id)
              end
            end
          end
        end
      end
    end
    if table.getn(out) == 1 then
      return out
    end
    return nil
  end

  if table.getn(byTitle) == 1 then
    return byTitle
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
  local n = numEntries()
  for i = 1, n do
    local info = questInfo(i)
    if info and not info.isHeader then
      local ids = self:GetQuestIdsForLogIndex(i)
      if ids then
        for _, candidate in ipairs(ids) do
          if candidate == id then
            return i
          end
        end
      end
      if not ids or table.getn(ids) == 0 then
        local t = questTitleFromDb(id)
        if t and info.title == t then
          return i
        end
      end
    end
  end
  return nil
end

function TG:GetQuestTitleById(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  local idx = self:GetQuestLogIndexById(id)
  if idx then
    local info = questInfo(idx)
    return info and info.title or nil
  end
  return questTitleFromDb(id)
end

function TG:GetQuestLogTitleById(id)
  return self:GetQuestTitleById(id)
end

function TG:GuideTracksQuestTitle(guide, title)
  if not guide or not guide.steps or not title or title == "" then
    return false
  end
  local want = self.stripCodes(title)
  for _, step in ipairs(guide.steps) do
    for _, el in ipairs(step.elements or {}) do
      if el and el.title and self.stripCodes(el.title) == want then
        return true
      end
    end
  end
  return false
end
