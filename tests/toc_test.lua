-- verifies every shipped lua file is registered in the toc
local function listedFiles()
  local file = assert(io.open("TurtleGuides.toc", "r"))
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
  local handle = assert(io.popen('find src -name "*.lua" -print'))
  for line in handle:lines() do
    table.insert(files, line)
  end
  handle:close()
  return files
end

-- src/compat/Forever.lua is forever-only; intentionally absent from the classic toc
local FORVER_ONLY_FILES = { "src/compat/Forever.lua" }

return {
  test_toc_lists_every_shipped_source = function()
    local listed = listedFiles()
    for _, path in ipairs(sourceFiles()) do
      -- Skip files that are intentionally version-specific
      local isForeverOnly = false
      for _, f in ipairs(FORVER_ONLY_FILES) do
        if path:match("^" .. f:gsub("/", "%%%/") .. "$") then
          isForeverOnly = true
          break
        end
      end
      if not isForeverOnly and not listed[path] then
        error(path .. " is missing from TurtleGuides.toc", 2)
      end
    end
  end,
}
