-- verifies every shipped lua file is registered in the expected toc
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

local function sourceFiles()
  local files = {}
  local handle = assert(io.popen('find src -name "*.lua" -print | sort'))
  for line in handle:lines() do
    table.insert(files, line)
  end
  handle:close()
  return files
end

local FOREVER_ONLY_FILES = { ["src/compat/Forever.lua"] = true }

local function isForeverVariant(path)
  return FOREVER_ONLY_FILES[path] or path:match("%.Forever%.lua$") ~= nil
end

local function hasForeverVariant(path)
  local alt = path:gsub("%.lua$", ".Forever.lua")
  if alt == path then
    return false
  end
  local f = io.open(alt, "r")
  if f then
    f:close()
    return true
  end
  return false
end

return {
  test_classic_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides.toc")
    for _, path in ipairs(sourceFiles()) do
      if isForeverVariant(path) then
        if listed[path] then
          error(path .. " must not be listed in TurtleGuides.toc", 2)
        end
      elseif not listed[path] then
        error(path .. " is missing from TurtleGuides.toc", 2)
      end
    end
  end,

  test_forever_toc_lists_expected_sources = function()
    local listed = listedFiles("TurtleGuides-Forever.toc")
    for _, path in ipairs(sourceFiles()) do
      if isForeverVariant(path) then
        if not listed[path] then
          error(path .. " is missing from TurtleGuides-Forever.toc", 2)
        end
      elseif hasForeverVariant(path) then
        if listed[path] then
          error(path .. " has a Forever variant and must not be listed in TurtleGuides-Forever.toc", 2)
        end
      elseif not listed[path] then
        error(path .. " is missing from TurtleGuides-Forever.toc", 2)
      end
    end
  end,
}
