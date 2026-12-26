-- event frame, event registry, and update dispatcher
local TG = _G.TurtleGuides
local eventFrame = CreateFrame("Frame")
TG.eventFrame = eventFrame
TG.events = {}

function TG:RegisterEvent(ev, fn)
  if not self.events[ev] then
    self.events[ev] = {}
    local ok = pcall(eventFrame.RegisterEvent, eventFrame, ev)
    if not ok then
      -- unknown/unsupported event on this client; skip registration
      self.events[ev] = nil
      return
    end
  end
  if fn then
    table.insert(self.events[ev], fn)
  end
end

function TG:UnregisterEvent(ev)
  self.events[ev] = nil
  eventFrame:UnregisterEvent(ev)
end

eventFrame:SetScript("OnEvent", function(self, ev, ...)
  if TG._fatal then
    return
  end
  local a1, a2, a3, a4, a5 = ...
  if ev == nil then
    ev = event
  end
  if a1 == nil and a2 == nil and a3 == nil and a4 == nil and a5 == nil then
    a1, a2, a3, a4, a5 = arg1, arg2, arg3, arg4, arg5
  end
  local handlers = TG.events[ev]
  if handlers then
    for _, fn in ipairs(handlers) do
      local ok, err = pcall(fn, ev, a1, a2, a3, a4, a5)
      if not ok then
        TG:Fatal(err)
        return
      end
    end
  end
  if TG.OnEvent then
    local ok, err = pcall(TG.OnEvent, TG, ev, a1, a2, a3, a4, a5)
    if not ok then
      TG:Fatal(err)
      return
    end
  end
end)

TG.updaters = {}
TG._updaterErrors = TG._updaterErrors or {}

function TG:AddUpdater(name, interval, fn)
  self.updaters[name] = { interval = interval, elapsed = 0, fn = fn }
end

function TG:RemoveUpdater(name)
  self.updaters[name] = nil
end

function TG:MarkUIDirty()
  self._uiDirty = true
end

TG:AddUpdater("uiFlush", 0, function()
  if not TG._uiDirty then
    return
  end
  TG._uiDirty = nil
  if TG.UpdateUI then
    TG:UpdateUI()
  end
end)

eventFrame:SetScript("OnUpdate", function(self, elapsed)
  if TG._fatal then
    return
  end
  local ok, err = pcall(function()
    local dt = tonumber(elapsed) or tonumber(arg1) or 0
    local due = {}
    for name, updater in pairs(TG.updaters) do
      updater.elapsed = (tonumber(updater.elapsed) or 0) + dt
      if updater.elapsed >= (tonumber(updater.interval) or 0) then
        updater.elapsed = 0
        table.insert(due, { name = name, fn = updater.fn, interval = updater.interval })
      end
    end
    for _, item in ipairs(due) do
      local ran, uerr = pcall(item.fn, item.interval)
      if not ran and not TG._updaterErrors[item.name] then
        TG._updaterErrors[item.name] = true
        if TG.Print then
          TG:Print("updater " .. tostring(item.name) .. " failed: " .. tostring(uerr))
        end
      end
    end
  end)
  if not ok then
    TG:Fatal(err)
  end
end)
