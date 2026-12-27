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

local function isForeverVariant(path)
  return path == "src/compat/Forever.lua" or path:match("%.Forever%.lua$") ~= nil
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

local function isOldMixedPath(path)
  return path:match("^src/") and not inClassicTree(path) and not inForeverTree(path) and not inSharedGuides(path)
end

return {
  test_classic_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides.toc")
    local files = findFiles('find src -name "*.lua" -print | sort')

    for _, path in ipairs(files) do
      if inForeverTree(path) or isForeverVariant(path) then
        if listed[path] then
          error(path .. " must not be listed in TurtleGuides.toc", 2)
        end
      elseif inSharedGuides(path) then
        if not listed[path] then
          error(path .. " is missing from TurtleGuides.toc", 2)
        end
      elseif inClassicTree(path) then
        if not listed[path] then
          error(path .. " is missing from TurtleGuides.toc", 2)
        end
      elseif isOldMixedPath(path) then
        -- legacy mixed layout allowed until Phase 3/4 completes
        if not listed[path] and not isForeverVariant(path) then
          -- old mixed files should still be listed by classic toc
          local hasClassicTree = #findFiles('find src/classic -name "*.lua" -print 2>/dev/null | sort') > 0
          if not hasClassicTree then
            error(path .. " is missing from TurtleGuides.toc", 2)
          end
        end
      end
    end

    for path in pairs(listed) do
      if inForeverTree(path) or isForeverVariant(path) then
        error(path .. " must not be listed in TurtleGuides.toc", 2)
      end
    end
  end,

  test_forever_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides-Forever.toc")
    local foreverFiles = findFiles('find src/forever -name "*.lua" -print | sort')
    local sharedGuides = findFiles('find src/shared/guides -name "*.lua" -print | sort')

    for _, path in ipairs(foreverFiles) do
      if not listed[path] then
        error(path .. " is missing from TurtleGuides-Forever.toc", 2)
      end
    end
    for _, path in ipairs(sharedGuides) do
      if not listed[path] then
        error(path .. " is missing from TurtleGuides-Forever.toc", 2)
      end
    end
    for path in pairs(listed) do
      if inClassicTree(path) then
        error(path .. " must not be listed in TurtleGuides-Forever.toc", 2)
      end
      if isOldMixedPath(path) then
        error(path .. " old mixed path must not be listed in TurtleGuides-Forever.toc", 2)
      end
    end
  end,
}
