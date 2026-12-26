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

-- src/compat/Forever.lua is forever-only; intentionally absent from the classic toc
local FOREVER_ONLY_FILES = { ["src/compat/Forever.lua"] = true }

return {
  test_classic_toc_lists_every_shipped_source = function()
    local listed = listedFiles("TurtleGuides.toc")
    for _, path in ipairs(sourceFiles()) do
      if not FOREVER_ONLY_FILES[path] and not listed[path] then
        error(path .. " is missing from TurtleGuides.toc", 2)
      end
    end
  end,

  test_classic_toc_excludes_forever_only_files = function()
    local listed = listedFiles("TurtleGuides.toc")
    for path in pairs(FOREVER_ONLY_FILES) do
      if listed[path] then
        error(path .. " must not be listed in TurtleGuides.toc", 2)
      end
    end
  end,

  test_forever_toc_lists_every_shipped_source = function()
    local listed = listedFiles("TurtleGuides-Forever.toc")
    for _, path in ipairs(sourceFiles()) do
      if not listed[path] then
        error(path .. " is missing from TurtleGuides-Forever.toc", 2)
      end
    end
  end,
}
