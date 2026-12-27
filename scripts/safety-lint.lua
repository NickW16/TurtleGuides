-- static safety checks for common WoW/Lua client crash and taint patterns
local function read(path)
  local f = io.open(path, "r")
  if not f then
    return nil
  end
  local s = f:read("*a")
  f:close()
  return s
end

local function lines(s)
  local t = {}
  for line in (s .. "\n"):gmatch("(.-)\n") do
    table.insert(t, line)
  end
  return t
end

local function is_comment(line)
  return line:match("^%s*%-%-") ~= nil
end

local function scandir(dir, out)
  local p = io.popen("find " .. dir .. " -type f -name '*.lua' -print 2>/dev/null")
  if not p then
    return
  end
  for file in p:lines() do
    table.insert(out, file)
  end
  p:close()
end

local function is_guide(path)
  return path:match("^src/shared/guides/") ~= nil
end

local function has(set, key)
  return set[key] == true
end

local function parse_toc(path)
  local t = {}
  local f = io.open(path, "r")
  if not f then
    return t
  end
  for line in f:lines() do
    line = line:gsub("\r", "")
    line = line:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and not line:match("^##") and not line:match("^#") then
      table.insert(t, (line:gsub("\\", "/")))
    end
  end
  f:close()
  return t
end

local function toset(list)
  local t = {}
  for _, v in ipairs(list) do
    t[v] = true
  end
  return t
end

local forever = toset(parse_toc("TurtleGuides-Forever.toc"))
local files = {}
scandir("src", files)
scandir("scripts", files)
scandir("tests", files)
table.sort(files)

local errs = {}

local function fail(path, i, msg)
  table.insert(errs, string.format("%s:%d: %s", path, i, msg))
end

for _, path in ipairs(files) do
  local s = read(path)
  if s then
    local ls = lines(s)
    local in_block_comment = false
    for i, line in ipairs(ls) do
      if in_block_comment then
        if line:match("%]%]") then
          in_block_comment = false
        end
      else
        if line:match("^%s*%-%-%[%[") then
          in_block_comment = true
        else
          local code = line
          if not is_comment(code) then
            local strict = path:match("^src/forever/") ~= nil

            -- unsafe this/arg globals in forever code
            if strict and not is_guide(path) then
              if
                code:match("%f[%w_]this%f[^%w_]")
                and not code:match("self or this")
                and not code:match("frame or this")
                and not code:match("btn = self or this")
              then
                if
                  code:match("this[:%.]")
                  or code:match("= this%s*$")
                  or code:match("= this%W")
                  or code:match("%(this[%),]")
                then
                  fail(path, i, "global 'this' usage; use self parameter with fallback")
                end
              end
              if
                code:match("%f[%w_]arg1%f[^%w_]")
                and not code:match("elapsed or arg1")
                and not code:match("or arg1")
                and not code:match("= arg1")
                and not code:match("G%.arg1")
              then
                if not code:match("^%s*local") and not code:match("arg1%s*=%s*arg1") then
                  fail(path, i, "global 'arg1' usage; accept handler parameter with fallback")
                end
              end
            end

            -- direct CreateFrame outside allowed definitions (forever)
            if
              strict
              and code:match("CreateFrame%(")
              and not code:match("TG:CreateFrame%(")
              and not code:match("function TG:CreateFrame")
            then
              local is_core = path == "src/forever/Core.lua"
              local is_forever_boot = path == "src/forever/compat/Forever.lua"
              local is_event_frame = path == "src/forever/core/Events.lua"
              if not is_core and not is_forever_boot and not is_event_frame then
                fail(path, i, "direct CreateFrame call; use TG:CreateFrame")
              end
            end

            -- raw RegisterEvent call on frame (forever)
            if strict and code:match("RegisterEvent%(") and code:match("eventFrame:RegisterEvent") then
              fail(path, i, "direct eventFrame:RegisterEvent; register through TG:RegisterEvent")
            end

            -- classic-only globals that must not appear in Forever-loaded files
            local in_forever = has(forever, path) or path:match("^src/forever/")
            if in_forever and not path:match("^src/forever/compat/") and not path:match("^src/compat/") then
              local bad = {
                "GetQuestLogTitle%(",
                "SelectQuestLogEntry%(",
                "GetQuestLogSelection%(",
                "GetQuestLogPushable%(",
                "GetContainerNumSlots%(",
                "GetContainerItemLink%(",
                "GetContainerItemInfo%(",
                "GetContainerItemCooldown%(",
                "UseContainerItem%(",
                "PickupContainerItem%(",
                "GetPlayerMapPosition%(",
              }
              for _, pat in ipairs(bad) do
                local name = pat:match("^([%w_]+)") or pat
                if
                  code:match(pat)
                  and not code:match(":" .. name .. "%(")
                  and not code:match("TG%." .. name)
                  and not code:match("C_Map%.GetPlayerMapPosition")
                  and not code:match("pfMap:GetPlayerMapPosition")
                then
                  if not code:match("type%(" .. name .. "%)") then
                    fail(path, i, "classic API call in Forever-loaded file: " .. name)
                  end
                end
              end
            end

            -- direct C_Map.GetPlayerMapPosition usage in forever; use TG:PlayerMapXY
            if
              strict
              and code:match("C_Map%.GetPlayerMapPosition%(")
              and path ~= "src/forever/Core.lua"
              and path ~= "src/forever/waypoint/State.lua"
            then
              fail(path, i, "direct C_Map.GetPlayerMapPosition call; use TG:PlayerMapXY()")
            end

            -- taint-prone global overrides of Blizzard handlers (forbidden on forever)
            if
              strict
              and (code:match("^%s*ContainerFrameItemButton_OnClick%s*=") or code:match("^%s*UseContainerItem%s*="))
              and path ~= "src/forever/vendor/Hooks.lua"
            then
              fail(path, i, "global override of protected Blizzard handler (taint risk)")
            end

            -- note: classic (1.12.1) and Forever (16001) runtimes are both treated as Lua 5.1-capable here

            -- OnUpdate dispatcher without fatal/pcall safety (forever)
            if strict and code:match('SetScript%("OnUpdate"') and code:match("function%(") then
              local block = table.concat(ls, "\n", i, math.min(i + 30, #ls))
              if not block:match("pcall%(") then
                fail(path, i, "OnUpdate handler without pcall guard")
              end
              if path == "src/forever/core/Events.lua" and not block:match("_fatal") then
                fail(path, i, "event dispatcher OnUpdate missing fatal guard")
              end
            end
          end
        end
      end
    end
  end
end

if #errs > 0 then
  for _, e in ipairs(errs) do
    io.stderr:write(e .. "\n")
  end
  io.stderr:write(string.format("safety-lint: %d issue(s)\n", #errs))
  os.exit(1)
end

print("safety-lint: ok")
