-- verifies toc file lists match the source tree layout
local function listedFiles(path)
  local file = assert(io.open(path, "r"))
  local listed = {}
  for line in file:lines() do
    if line ~= "" and line:sub(1, 2) ~= "##" then
      listed[line:gsub("\\", "/")] = true
    end
  end
  file:close()
  return listed
end

local function findFiles(pattern)
  local files = {}
  local handle = assert(io.popen(pattern))
  for line in handle:lines() do
    table.insert(files, line)
  end
  handle:close()
  table.sort(files)
  return files
end

local function inClassicTree(path)
  return path:match("^src/classic/") ~= nil
end

local function inForeverTree(path)
  return path:match("^src/forever/") ~= nil
end

local function inSharedGuides(path)
  return path:match("^src/shared/guides/") ~= nil
end

-- classic-only shared data (not needed on Forever)
local CLASSIC_ONLY_SHARED = {
  ["src/shared/guides/ItemIcons.lua"] = true,
  ["src/shared/guides/OctoWowIcons.lua"] = true,
}

local function isOldMixedPath(path)
  return path:match("^src/") and not inClassicTree(path) and not inForeverTree(path) and not inSharedGuides(path)
end

return {
  test_classic_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides.toc")
    local files = findFiles('find src -name "*.lua" -print | sort')
    for _, path in ipairs(files) do
      if inForeverTree(path) then
        if listed[path] then
          error(path .. " must not be listed in TurtleGuides.toc", 2)
        end
      elseif inSharedGuides(path) or inClassicTree(path) then
        if not listed[path] then
          error(path .. " is missing from TurtleGuides.toc", 2)
        end
      end
    end
    for path in pairs(listed) do
      if inForeverTree(path) then
        error(path .. " must not be listed in TurtleGuides.toc", 2)
      end
    end
  end,

  test_forever_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides-Forever.toc")
    local files = findFiles('find src -name "*.lua" -print | sort')
    for _, path in ipairs(files) do
      if inClassicTree(path) then
        if listed[path] then
          error(path .. " must not be listed in TurtleGuides-Forever.toc", 2)
        end
      elseif inSharedGuides(path) or inForeverTree(path) then
        if CLASSIC_ONLY_SHARED[path] then
          if listed[path] then
            error(path .. " must not be listed in TurtleGuides-Forever.toc", 2)
          end
        elseif not listed[path] then
          error(path .. " is missing from TurtleGuides-Forever.toc", 2)
        end
      end
    end
    for path in pairs(listed) do
      if inClassicTree(path) or CLASSIC_ONLY_SHARED[path] then
        error(path .. " must not be listed in TurtleGuides-Forever.toc", 2)
      end
    end
  end,

  test_no_old_mixed_source_paths = function()
    local files = findFiles('find src -name "*.lua" -print | sort')
    for _, path in ipairs(files) do
      if isOldMixedPath(path) then
        error(path .. " is outside src/classic, src/forever, or src/shared/guides", 2)
      end
    end
  end,
}
