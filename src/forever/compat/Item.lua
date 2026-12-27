-- bag and item lookup helpers for Forever (16001) clients
local TG = _G.TurtleGuides
local strtrim = TG.Util.strtrim
local splitLines = TG.Util.splitLines

local function containerNumSlots(bag)
  if C_Container and type(C_Container.GetContainerNumSlots) == "function" then
    local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
    if ok then
      return n
    end
  end
  if type(GetContainerNumSlots) == "function" then
    return GetContainerNumSlots(bag)
  end
  return nil
end

local function containerItemInfo(bag, slot)
  if C_Container and type(C_Container.GetContainerItemInfo) == "function" then
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if ok and type(info) == "table" then
      return info.hyperlink, info.stackCount or 1, info.itemID
    end
    if ok and info == nil then
      return nil, nil, nil
    end
  end
  if type(GetContainerItemInfo) == "function" then
    local _, count, _, _, _, _, link, _, _, itemID = GetContainerItemInfo(bag, slot)
    if link or itemID then
      return link, count or 1, itemID
    end
    local link2 = GetContainerItemLink and GetContainerItemLink(bag, slot) or nil
    if link2 then
      local _, c = GetContainerItemInfo(bag, slot)
      return link2, c or 1, nil
    end
  end
  if type(GetContainerItemLink) == "function" then
    local link = GetContainerItemLink(bag, slot)
    if link then
      local _, c = GetContainerItemInfo(bag, slot)
      return link, c or 1, nil
    end
  end
  return nil, nil, nil
end

local function itemIdFromLink(link)
  if not link then
    return nil
  end
  local _, _, id = string.find(tostring(link), "item:(%d+)")
  return tonumber(id)
end

local function itemNameById(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  if C_Item and type(C_Item.GetItemNameByID) == "function" then
    local ok, name = pcall(C_Item.GetItemNameByID, id)
    if ok and type(name) == "string" and name ~= "" then
      return name
    end
  end
  if C_Item and type(C_Item.GetItemInfo) == "function" then
    local ok, name = pcall(C_Item.GetItemInfo, id)
    if ok and type(name) == "string" and name ~= "" then
      return name
    end
  end
  if type(GetItemInfo) == "function" then
    local ok, name = pcall(GetItemInfo, id)
    if ok and type(name) == "string" and name ~= "" then
      return name
    end
  end
  return nil
end

function TG:GetItemCount(itemId)
  itemId = tonumber(itemId)
  if not itemId then
    return 0
  end
  local count = 0
  for bag = 0, 4 do
    local slots = containerNumSlots(bag)
    if slots then
      for slot = 1, slots do
        local link, c, foundId = containerItemInfo(bag, slot)
        local id = foundId or itemIdFromLink(link)
        if tonumber(id) == itemId then
          count = count + (tonumber(c) or 1)
        end
      end
    end
  end
  if count == 0 and GetInventoryItemID then
    local last = INVSLOT_LAST_EQUIPPED or 19
    for slot = 1, last do
      local id = GetInventoryItemID("player", slot)
      if tonumber(id) == itemId then
        count = count + 1
        break
      end
    end
  end
  return count
end

function TG:GetItemIdFromLink(link)
  return itemIdFromLink(link)
end

function TG:GetContainerNumSlots(bag)
  return containerNumSlots(bag)
end

function TG:GetContainerItemInfoCompat(bag, slot)
  return containerItemInfo(bag, slot)
end

function TG:GetContainerItemCooldownCompat(bag, slot)
  if C_Container and type(C_Container.GetContainerItemCooldown) == "function" then
    local ok, start, duration, enable = pcall(C_Container.GetContainerItemCooldown, bag, slot)
    if ok then
      return start, duration, enable
    end
  end
  if type(GetContainerItemCooldown) == "function" then
    local ok, start, duration, enable = pcall(GetContainerItemCooldown, bag, slot)
    if ok then
      return start, duration, enable
    end
  end
  return nil, nil, nil
end

function TG:GetContainerItemIDCompat(bag, slot)
  if C_Container and type(C_Container.GetContainerItemID) == "function" then
    local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
    if ok and id then
      return id
    end
  end
  local link, _, itemID = containerItemInfo(bag, slot)
  return itemID or itemIdFromLink(link)
end

function TG:UseContainerItemCompat(bag, slot)
  if C_Container and type(C_Container.UseContainerItem) == "function" then
    return pcall(C_Container.UseContainerItem, bag, slot)
  end
  if type(UseContainerItem) == "function" then
    return pcall(UseContainerItem, bag, slot)
  end
  return false
end

local ITEM_ID_BY_NAME = {
  ["thick bear fur"] = 6952,
}

local itemIdByNameCache = {}
local guideItemIdByName = nil
local guideItemNameById = nil

local function displayItemName(text)
  text = TG.cleanRxpColors and TG.cleanRxpColors(text or "") or (text or "")
  text = string.gsub(text, "|T.-|t", "")
  text = string.gsub(text, "%s*<<.*$", "")
  text = string.gsub(text, "^%s*[Cc]ollect%s+", "")
  text = string.gsub(text, "^%s*[Ll]oot%s+", "")
  text = string.gsub(text, "%s*%(%s*[xX]?%d+[xX]?%s*%)%s*$", "")
  text = string.gsub(text, "^%[(.-)%]$", "%1")
  return strtrim(text)
end

local function normalizeItemName(text)
  text = TG.cleanRxpColors and TG.cleanRxpColors(text or "") or (text or "")
  text = string.gsub(text, "|T.-|t", "")
  text = string.gsub(text, "%s*<<.*$", "")
  text = string.gsub(text, "^[Cc]ollect%s+", "")
  text = string.gsub(text, "^[Ll]oot%s+", "")
  text = string.gsub(text, "%s*%(%s*[xX]?%d+[xX]?%s*%)%s*$", "")
  text = string.gsub(text, "^%[(.-)%]$", "%1")
  return strtrim(string.lower(text))
end

function TG:GetObjectiveItemProgress(el)
  if not el or not el.objectiveText then
    return nil
  end
  local raw = TG.stripCodes and TG.stripCodes(el.objectiveText) or tostring(el.objectiveText)
  local need = tonumber(string.match(raw, "%(x(%d+)%)"))
  local name = normalizeItemName(raw)
  if name == "" then
    return nil
  end
  local id = TG.GetItemIdByName and TG:GetItemIdByName(name)
  if not id then
    return nil
  end
  return TG:GetItemCount(id), need, id
end

local function addGuideItemName(text, id)
  id = tonumber(id)
  local name = normalizeItemName(text)
  if id and name ~= "" then
    if not guideItemIdByName[name] then
      guideItemIdByName[name] = id
    end
    local display = displayItemName(text)
    if display ~= "" and not guideItemNameById[id] then
      guideItemNameById[id] = display
    end
  end
end

local function buildGuideItemIdMap()
  if guideItemIdByName then
    return
  end
  local hasGuides = TG.guides and table.getn(TG.guides) > 0
  local hasRaw = TG.rawGuides and table.getn(TG.rawGuides) > 0
  if not hasGuides and not hasRaw then
    return
  end
  guideItemIdByName = {}
  guideItemNameById = {}

  for _, guide in ipairs(TG.guides or {}) do
    for _, step in ipairs(guide.steps or {}) do
      for _, el in ipairs(step.elements or {}) do
        if (el.tag == "collect" or el.tag == "itemcount") and el.objectiveText and el.args then
          addGuideItemName(el.objectiveText, el.args[1])
        end
      end
    end
  end

  if next(guideItemIdByName) == nil and hasRaw then
    for _, entry in ipairs(TG.rawGuides) do
      for _, raw in ipairs(splitLines(entry.text or "")) do
        local line = strtrim(raw)
        local tag, idStr = string.match(line, "^%.(%w+)%s+(%d+)")
        if tag == "collect" or tag == "itemcount" then
          local cpos = string.find(line, "--", 1, true)
          if cpos then
            addGuideItemName(string.sub(line, cpos + 2), idStr)
          end
        end
      end
    end
  end
end

function TG:GetItemIdByName(name)
  name = strtrim(name or "")
  if name == "" then
    return nil
  end
  local key = string.lower(name)
  if ITEM_ID_BY_NAME[key] then
    return ITEM_ID_BY_NAME[key]
  end
  buildGuideItemIdMap()
  if guideItemIdByName and guideItemIdByName[key] then
    return guideItemIdByName[key]
  end
  if itemIdByNameCache[key] ~= nil then
    if itemIdByNameCache[key] == false then
      return nil
    end
    return itemIdByNameCache[key]
  end
  local found = nil
  if C_Item and type(C_Item.GetItemInfoInstant) == "function" then
    local ok, id = pcall(C_Item.GetItemInfoInstant, name)
    if ok and tonumber(id) then
      found = tonumber(id)
    end
  end
  itemIdByNameCache[key] = found or false
  if found then
    return found
  end
  return nil
end

function TG:GetItemCountByName(name)
  name = strtrim(name or "")
  if name == "" then
    return nil
  end
  local id = TG.GetItemIdByName and TG:GetItemIdByName(name)
  if id then
    return TG:GetItemCount(id)
  end
  local count = 0
  local found = false
  for bag = 0, 4 do
    local slots = containerNumSlots(bag)
    if slots then
      for slot = 1, slots do
        local link, c = containerItemInfo(bag, slot)
        if link then
          local iname = itemNameById(itemIdFromLink(link))
          if iname and string.lower(iname) == string.lower(name) then
            count = count + (tonumber(c) or 1)
            found = true
          end
        end
      end
    end
  end
  if not found and GetInventoryItemID and GetInventoryItemLink then
    local last = INVSLOT_LAST_EQUIPPED or 19
    for slot = 1, last do
      local link = GetInventoryItemLink("player", slot)
      if link then
        local iname = itemNameById(itemIdFromLink(link))
        if iname and string.lower(iname) == string.lower(name) then
          count = count + 1
          found = true
          break
        end
      end
    end
  end
  if found then
    return count
  end
  return nil
end

function TG:GetItemNameById(id)
  id = tonumber(id)
  if not id then
    return nil
  end
  local name = itemNameById(id)
  if name then
    return name
  end
  buildGuideItemIdMap()
  if guideItemNameById and guideItemNameById[id] then
    return guideItemNameById[id]
  end
  return nil
end
