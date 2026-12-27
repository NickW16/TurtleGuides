-- static safety lint for crash-prone patterns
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
  local out = {}
  for line in (s .. "\n"):gmatch("([^\n]*)\n") do
    out[#out + 1] = line
  end
  return out
end

local function scandir(dir, out)
  local p = io.popen("find " .. dir .. " -type f -name '*.lua' | sort")
  if not p then
    return out
  end
  for path in p:lines() do
    out[#out + 1] = path
  end
  p:close()
  return out
end

local function load_toc(path)
  local s = read(path)
  if not s then
    return {}
  end
  local out = {}
  for line in s:gmatch("[^\r\n]+") do
    line = line:gsub("^%s+", ""):gsub("%s+$", "")
    if line ~= "" and not line:match("^#") and not line:match("^##") then
      line = line:gsub("\\", "/")
      out[#out + 1] = line
    end
  end
  return out
end

local function set_from_list(list)
  local s = {}
  for _, v in ipairs(list) do
    s[v] = true
  end
  return s
end

local function has(t, k)
  return t[k] == true
end

local function is_comment(line)
  return line:match("^%s*%-%-") ~= nil
end

local function is_guide(path)
  return path:match("^src/shared/guides/") ~= nil
end

local function fail(errs, path, n, msg)
  errs[#errs + 1] = string.format("%s:%d: %s", path, n, msg)
end

local forever = set_from_list(load_toc("TurtleGuides-Forever.toc"))
local files = {}
scandir("src", files)
scandir("scripts", files)

local errs = {}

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
            -- direct CreateFrame outside allowed definitions
            if
              code:match("CreateFrame%(")
              and not code:match("TG:CreateFrame%(")
              and not code:match("function TG:CreateFrame")
            then
              local is_core = path == "src/Core.lua" or path == "src/forever/Core.lua" or path == "src/classic/Core.lua"
              local is_forever_boot = path == "src/compat/Forever.lua" or path == "src/forever/compat/Forever.lua"
              local is_event_frame = path == "src/core/Events.lua"
                or path == "src/forever/core/Events.lua"
                or path == "src/classic/core/Events.lua"
              if not is_core and not is_forever_boot and not is_event_frame and not path:match("^scripts/") then
                fail(errs, path, i, "direct CreateFrame call; use TG:CreateFrame")
              end
            end

            -- raw RegisterEvent call on frame (must go through TG:RegisterEvent/pCall guard)
            if code:match("RegisterEvent%(") and code:match("eventFrame:RegisterEvent") then
              fail(errs, path, i, "direct eventFrame:RegisterEvent; register through TG:RegisterEvent")
            end

            -- unsafe this/arg globals in code (guides contain text)
            if not is_guide(path) and path ~= "src/compat/Forever.lua" and not path:match("^scripts/") then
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
                  fail(errs, path, i, "global 'this' usage; use self parameter with fallback")
                end
              end
              if code:match("%f[%w_]arg1%f[^%w_]") then
                local fallback = code:match("or%s+arg1")
                  or code:match("or%s+tonumber%(arg1%)")
                  or code:match("arg1%s+or")
                  or code:match("=%s*arg1%s*,")
                  or code:match("arg1%s*=%s*arg1")
                  or code:match("arg1%s*~=%s*nil")
                local decl = code:match("local%s+a1")
                if
                  not fallback
                  and not decl
                  and (
                    code:match("=%s*arg1%s*$")
                    or code:match("=%s*arg1%W")
                    or code:match("%(arg1[%),]")
                    or code:match(":%w+%(arg1%)")
                  )
                then
                  fail(errs, path, i, "global 'arg1' usage; accept handler parameter with fallback")
                end
              end
            end

            -- classic quest/map globals in forever-loaded files
            local in_forever = has(forever, path) or path:match("^src/forever/")
            if in_forever and not path:match("^src/compat/") and not path:match("^src/forever/compat/") then
              local bad = {
                "GetNumQuestLogEntries%(",
                "GetQuestLogTitle%(",
                "GetQuestLogLeaderBoard%(",
                "GetQuestLogSelection%(",
                "SelectQuestLogEntry%(",
                "GetPlayerMapPosition%(",
              }
              for _, pat in ipairs(bad) do
                if
                  code:match(pat)
                  and not code:match("C_Map%.GetPlayerMapPosition")
                  and not code:match("pfMap:GetPlayerMapPosition")
                then
                  -- allow explicit classic-guarded fallback calls
                  if not code:match("type%(" .. pat:gsub("%%%(%%", "") .. "%)") then
                    fail(errs, path, i, "classic API call in Forever-loaded file: " .. pat:gsub("%%%(%%", ""))
                  end
                end
              end
            end

            -- direct C_Map.GetPlayerMapPosition usage; use TG:PlayerMapXY
            if
              code:match("C_Map%.GetPlayerMapPosition%(")
              and path ~= "src/Core.lua"
              and path ~= "src/forever/Core.lua"
              and path ~= "src/classic/Core.lua"
              and path ~= "src/waypoint/State.lua"
              and path ~= "src/waypoint/State.Forever.lua"
              and path ~= "src/forever/waypoint/State.lua"
              and path ~= "src/classic/waypoint/State.lua"
              and not path:match("^scripts/")
            then
              fail(errs, path, i, "direct C_Map.GetPlayerMapPosition call; use TG:PlayerMapXY()")
            end

            -- taint-prone global overrides of Blizzard handlers
            if
              (code:match("^%s*ContainerFrameItemButton_OnClick%s*=") or code:match("^%s*UseContainerItem%s*="))
              and path ~= "src/vendor/Hooks.lua"
              and path ~= "src/forever/vendor/Hooks.lua"
              and path ~= "src/classic/vendor/Hooks.lua"
            then
              fail(errs, path, i, "global override of protected Blizzard handler (taint risk)")
            end

            -- Lua 5.0 compatibility for classic/shared
            local lua50 = path:match("^src/classic/") or path:match("^src/shared/")
            if lua50 and code:match("function%s*%([^%)]*%.%.%.") then
              fail(errs, path, i, "Lua 5.1 vararg ('...') in Lua 5.0 tree (classic/shared)")
            end
            if lua50 and (code:match("%[=%[") or code:match("%]=%]")) then
              fail(errs, path, i, "Lua 5.1 long-string '[=[' in Lua 5.0 tree (classic/shared)")
            end
            if lua50 and code:match("math%.huge") then
              fail(errs, path, i, "Lua 5.1 math.huge in Lua 5.0 tree (classic/shared)")
            end

            -- OnUpdate dispatcher without fatal/pcall safety
            if code:match('SetScript%("OnUpdate"') and code:match("function") then
              local window = table.concat(ls, "\n", i, math.min(#ls, i + 20))
              if not window:match("pcall%(") then
                fail(errs, path, i, "OnUpdate handler without pcall guard")
              end
            end
          end
        end
      end
    end
  end
end

if #errs > 0 then
  table.sort(errs)
  for _, e in ipairs(errs) do
    io.stderr:write(e .. "\n")
  end
  io.stderr:write(string.format("safety-lint: %d issue(s)\n", #errs))
  os.exit(1)
end
print("safety-lint: ok")
