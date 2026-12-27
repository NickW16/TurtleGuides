-- static cross-zone handoff points for wrong-zone arrow direction
local TG = _G.TurtleGuides
local Travel = {}
TG.Travel = Travel

local function norm(s)
  s = string.lower(tostring(s or ""))
  return string.gsub(s, "[^%w]", "")
end

local function key(zone)
  if TG and TG.ZoneKey then
    return TG:ZoneKey(zone)
  end
  return norm(zone)
end

-- handoff points are coordinates in the "from" zone pointing toward "to" zone
local EDGES = {
  { from = "Durotar", to = "The Barrens", x = 50.8, y = 77.6 },
  { from = "The Barrens", to = "Durotar", x = 62.6, y = 16.6 },
  { from = "Durotar", to = "Orgrimmar", x = 45.5, y = 12.1 },
  { from = "Orgrimmar", to = "Durotar", x = 51.0, y = 85.0 },
  { from = "The Barrens", to = "Mulgore", x = 44.5, y = 78.2 },
  { from = "Mulgore", to = "The Barrens", x = 69.0, y = 60.0 },
  { from = "The Barrens", to = "Stonetalon Mountains", x = 34.5, y = 27.1 },
  { from = "Stonetalon Mountains", to = "The Barrens", x = 77.2, y = 77.2 },
  { from = "The Barrens", to = "Ashenvale", x = 49.6, y = 5.3 },
  { from = "Ashenvale", to = "The Barrens", x = 71.8, y = 85.0 },
  { from = "The Barrens", to = "Thousand Needles", x = 43.0, y = 91.3 },
  { from = "Thousand Needles", to = "The Barrens", x = 67.0, y = 8.0 },
  { from = "Mulgore", to = "Thunder Bluff", x = 36.8, y = 28.2 },
  { from = "Thunder Bluff", to = "Mulgore", x = 50.0, y = 70.0 },

  { from = "Tirisfal Glades", to = "Undercity", x = 61.9, y = 65.0 },
  { from = "Undercity", to = "Tirisfal Glades", x = 66.2, y = 5.0 },
  { from = "Tirisfal Glades", to = "Silverpine Forest", x = 53.1, y = 77.5 },
  { from = "Silverpine Forest", to = "Tirisfal Glades", x = 67.9, y = 8.2 },
  { from = "Tirisfal Glades", to = "Western Plaguelands", x = 83.0, y = 69.0 },
  { from = "Western Plaguelands", to = "Tirisfal Glades", x = 27.0, y = 57.0 },
  { from = "Silverpine Forest", to = "Hillsbrad Foothills", x = 54.0, y = 80.0 },
  { from = "Hillsbrad Foothills", to = "Silverpine Forest", x = 45.0, y = 20.0 },
  { from = "The Barrens", to = "Dustwallow Marsh", x = 51.0, y = 78.0 },
  { from = "Dustwallow Marsh", to = "The Barrens", x = 29.0, y = 48.0 },
  { from = "Durotar", to = "Azshara", x = 55.0, y = 10.0 },
  { from = "Azshara", to = "Durotar", x = 10.0, y = 77.0 },

  { from = "Dun Morogh", to = "Ironforge", x = 53.5, y = 35.0 },
  { from = "Ironforge", to = "Dun Morogh", x = 18.1, y = 84.0 },
  { from = "Dun Morogh", to = "Loch Modan", x = 86.3, y = 51.3 },
  { from = "Loch Modan", to = "Dun Morogh", x = 22.9, y = 70.6 },
  { from = "Elwynn Forest", to = "Stormwind City", x = 32.3, y = 49.5 },
  { from = "Stormwind City", to = "Elwynn Forest", x = 73.0, y = 92.0 },
}

local graph

local function build()
  if graph then
    return
  end
  graph = {}
  for _, e in ipairs(EDGES) do
    local a, b = key(e.from), key(e.to)
    graph[a] = graph[a] or {}
    table.insert(graph[a], { to = b, toName = e.to, x = e.x, y = e.y })
  end
end

function Travel.Handoff(fromZone, toZone)
  build()
  local from = key(fromZone)
  local to = key(toZone)
  if from == "" or to == "" or from == to then
    return nil
  end
  -- direct edge
  local edges = graph[from]
  if edges then
    for _, e in ipairs(edges) do
      if e.to == to then
        return { zone = fromZone, x = e.x, y = e.y, nextZone = e.toName, hops = 1 }
      end
    end
  end
  -- BFS for multi-hop route
  local queue = {}
  local prev = {}
  local seen = { [from] = true }
  table.insert(queue, from)
  local head = 1
  while queue[head] do
    local cur = queue[head]
    head = head + 1
    local list = graph[cur]
    if list then
      for _, e in ipairs(list) do
        if not seen[e.to] then
          seen[e.to] = true
          prev[e.to] = { from = cur, edge = e }
          if e.to == to then
            local step = prev[e.to]
            local hopCount = 1
            while step and step.from ~= from do
              step = prev[step.from]
              hopCount = hopCount + 1
            end
            -- return first hop from current zone
            local first = prev[e.to]
            while first and first.from ~= from do
              first = prev[first.from]
            end
            if first and first.edge then
              return {
                zone = fromZone,
                x = first.edge.x,
                y = first.edge.y,
                nextZone = first.edge.toName,
                hops = hopCount,
              }
            end
            return nil
          end
          table.insert(queue, e.to)
        end
      end
    end
  end
  return nil
end

function Travel.PfQuestHandoff(currentZone)
  local route = _G.pfQuest and _G.pfQuest.route
  if not (route and route.coords) then
    return nil
  end
  local node = route.coords[1]
  if type(node) ~= "table" then
    return nil
  end
  local x, y = tonumber(node[1]), tonumber(node[2])
  if not x or not y then
    return nil
  end
  local meta = node[3]
  local nodeZone = meta and meta.zone or nil
  if nodeZone and TG.ZoneMatches and TG:ZoneMatches(nodeZone, currentZone) then
    return { zone = currentZone, x = x, y = y, nextZone = nodeZone, hops = 1 }
  end
  return nil
end
