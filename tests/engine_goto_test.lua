local env, loadEngine = dofile("tests/engine_base.lua")

return {
  test_goto_reached_does_not_skip_incomplete_objectives = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "50", "60" } },
        { t = "cmd", tag = "complete", args = { "7", "1" }, questIds = { 7 } },
      },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG._questLogSeeded = true
    TG.ShouldAutoSkipStep = function()
      return false
    end
    TG.IsManualNavHeld = function()
      return false
    end
    TG.WorldDistanceToWaypoint = function()
      return 0
    end
    local objectiveDone = false
    TG.IsElementDone = function(_, el)
      return el.tag == "complete" and objectiveDone or el.tag == "goto"
    end
    TG.SetWaypoint = function() end
    TG.ClearWaypoint = function() end
    local advances = 0
    TG.NextStep = function()
      advances = advances + 1
      TG.currentStepIndex = TG.currentStepIndex + 1
    end

    TG:CheckAdvance()
    TG:CheckAdvance()
    env.eq(advances, 0)

    objectiveDone = true
    TG:CheckAdvance()
    env.eq(advances, 1)
  end,

  test_parse_step_gotos = function()
    local TG = loadEngine()
    local step =
      { elements = { { t = "cmd", tag = "goto", args = { "Dun Morogh", "50", "60", "5" }, text = "Go north" } } }
    local gotos = TG:GetStepGotos(step)
    env.eq(table.getn(gotos), 1)
    env.eq(gotos[1].zone, "Dun Morogh")
    env.eq(gotos[1].radius, 5)
    env.eq(gotos[1].range, 5)
    env.eq(gotos[1].text, "Go north")
  end,

  test_stormwind_classic_goto_uses_current_map_coords = function()
    local TG = loadEngine()
    local step = { elements = { { t = "cmd", tag = "goto", args = { "StormwindClassic", "61.609", "15.269" } } } }
    local gotos = TG:GetStepGotos(step)
    env.eq(gotos[1].zone, "Stormwind City")
    env.eq(math.abs(gotos[1].x - 67.345) < 0.01, true)
    env.eq(math.abs(gotos[1].y - 36.244) < 0.01, true)
  end,

  test_goto_index_selects_waypoint = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "goto", args = { "Loch Modan", "30", "40" } },
      },
    }
    TG._gotoIndex = { [tostring(step)] = 2 }
    local zone, x, y = TG:GetStepGoto(step)
    env.eq(zone, "Loch Modan")
    env.eq(x, 30)
    env.eq(y, 40)
  end,

  test_update_waypoint_sets_target = function()
    local TG = loadEngine()
    local step = { elements = { { t = "cmd", tag = "goto", args = { "Dun Morogh", "50", "60" } } } }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y, title)
      target = { zone = zone, x = x, y = y, title = title }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target.zone, "Dun Morogh")
    env.eq(target.title, "Dun Morogh (50.0, 60.0)")
  end,

  test_update_waypoint_falls_back_to_next_goto = function()
    local TG = loadEngine()
    local current = { elements = { { t = "text", text = "talk" } } }
    local upcoming = { elements = { { t = "cmd", tag = "goto", args = { "Darkshore", "40", "50" } } } }
    TG.currentGuide = { steps = { current, upcoming } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target ~= nil, true)
    env.eq(target.zone, "Darkshore")
    env.eq(target.x, 40)
  end,

  test_waypoint_falls_back_to_step_npc_location = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Stormwind City"
    end
    _G.pfDB = {
      zones = { loc = { [12] = "Stormwind City" } },
      units = {
        loc = { [1234] = "Eniris Brightspear" },
        data = { [1234] = { coords = { { 40.5, 60.5, 12, 0 } } } },
      },
    }
    local step = {
      elements = { { t = "text", text = "Talk to |cRXP_FRIENDLY_Eniris Brightspear|r" } },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target ~= nil, true)
    env.eq(target.zone, "Stormwind City")
    env.eq(target.x, 40.5)
  end,

  test_waypoint_matches_plain_trainer_text = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Stormwind City"
    end
    _G.pfDB = {
      zones = { loc = { [1519] = "Stormwind City" } },
      units = {
        loc = { [5515] = "Einris Brightspear" },
        data = { [5515] = { coords = { { 61.6, 15.3, 1519, 490 } } } },
      },
    }
    local step = {
      elements = {
        { t = "text", text = "Talk to Eniris Brightspear" },
        { t = "cmd", tag = "train", args = { "589" }, text = "Train your class spells" },
      },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target ~= nil, true)
    env.eq(target.zone, "Stormwind City")
    env.eq(target.x, 61.6)
  end,

  test_waypoint_matches_misspelled_npc_name = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Stormwind City"
    end
    _G.pfDB = {
      zones = { loc = { [1519] = "Stormwind City" } },
      units = {
        loc = { [5515] = "Einris Brightspear" },
        data = { [5515] = { coords = { { 61.6, 15.3, 1519, 490 } } } },
      },
    }
    local step = { elements = { { t = "text", text = "Talk to |cRXP_FRIENDLY_Eniris Brightspear|r" } } }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target ~= nil, true)
    env.eq(target.zone, "Stormwind City")
    env.eq(target.x, 61.6)
  end,

  test_waypoint_falls_back_to_zone_element = function()
    local TG = loadEngine()
    local step = { elements = { { t = "cmd", tag = "zone", args = { "Redridge" } } } }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function()
      target = nil
    end
    TG:UpdateStepWaypoint()
    env.eq(target ~= nil, true)
    env.eq(target.zone, "Redridge")
    env.eq(target.x, 50)
  end,

  test_disable_auto_skip_still_allows_goto_advance = function()
    local TG = loadEngine()
    local step = { elements = { { t = "cmd", tag = "goto", args = { "Dun Morogh", "50", "60" } } } }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = { disableAutoSkip = true }
    TG.StepSkipState = function()
      return true
    end
    TG.WorldDistanceToWaypoint = function()
      return 0
    end
    local advanced = false
    TG.NextStep = function()
      advanced = true
    end
    TG:CheckGotoAdvance()
    env.eq(advanced, true)
  end,

  test_auto_skip_holds_skipped_goto_step = function()
    local TG = loadEngine()
    local step = { elements = { { t = "cmd", tag = "goto", args = { "Dun Morogh", "50", "60" } } } }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG.StepSkipState = function()
      return true
    end
    TG.WorldDistanceToWaypoint = function()
      return 0
    end
    local advanced
    TG.NextStep = function()
      advanced = true
    end
    TG:CheckGotoAdvance()
    env.eq(advanced, nil)
  end,

  test_zoneless_goto_uses_parsed_zone = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "goto", args = { "30", "40" }, gotoZone = "Dun Morogh" },
      },
    }
    local gotos = TG:GetStepGotos(step)
    env.eq(gotos[2].zone, "Dun Morogh")
    env.eq(gotos[2].x, 30)
    env.eq(gotos[2].y, 40)
  end,

  test_goto_distance_does_not_fallback_across_instances = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Dun Morogh"
    end
    _G.GetPlayerMapPosition = function()
      return 0.5, 0.5
    end
    TG.WorldDistanceToWaypoint = function()
      return nil, "travel"
    end
    local dist = TG.Engine.Goto.gotoDistance({ zone = "Dun Morogh", x = 60, y = 60 })
    env.eq(dist, nil)
  end,

  test_check_goto_advance_keeps_route_chain_order = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "80", "80" } },
      },
    }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG.WorldDistanceToWaypoint = function(_, _, x)
      if x == 10 then
        return 120
      end
      return 15
    end
    TG.SetWaypoint = function() end
    TG.ClearWaypoint = function() end
    TG.NextStep = function() end
    TG:CheckGotoAdvance()
    local _, x = TG:GetStepGoto(step)
    env.eq(x, 10)
    env.eq(TG._gotoIndex[tostring(step)] or 1, 1)
  end,

  test_goto_advance_marks_previous_waypoint_reached = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "80", "80" } },
      },
    }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG.WorldDistanceToWaypoint = function()
      return 0
    end
    TG.SetWaypoint = function() end
    TG.ClearWaypoint = function() end
    TG.NextStep = function() end
    TG:CheckGotoAdvance()
    env.eq(TG._gotoIndex[tostring(step)], 2)
    env.eq(TG._gotoReached[tostring(step)][1], true)
  end,

  test_dynamic_goto_does_not_advance = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20", "-1" } },
      },
    }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG.WorldDistanceToWaypoint = function()
      return 0
    end
    TG.SetWaypoint = function() end
    TG.ClearWaypoint = function() end
    local advanced = false
    TG.NextStep = function()
      advanced = true
    end
    TG:CheckGotoAdvance()
    env.eq(advanced, false)
  end,

  test_pending_objective_overrides_cached_goto = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "accept", id = 1 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "accept", id = 2 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "80", "80" } },
      },
    }
    TG.IsElementDone = function(_, el)
      return el.id == 2
    end
    TG._gotoIndex = { [tostring(step)] = 2 }
    local _, x = TG:GetStepGoto(step)
    env.eq(x, 10)
  end,

  test_nearby_later_goto_does_not_skip_pending_objective = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "accept", id = 1 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "accept", id = 2 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "80", "80" } },
      },
    }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    TG.IsElementDone = function(_, el)
      return el.id == 2
    end
    TG.WorldDistanceToWaypoint = function(_, _, x)
      if x == 80 then
        return 2
      end
      return 60
    end
    local waypointX
    TG.SetWaypoint = function(_, _, x)
      waypointX = x
    end
    TG.ClearWaypoint = function() end
    TG:CheckGotoAdvance()
    local _, x = TG:GetStepGoto(step)
    env.eq(x, 10)
    env.eq(waypointX, 10)
    env.eq(TG._gotoIndex[tostring(step)], 1)
    env.eq(TG._gotoReached[tostring(step)][1], nil)
  end,

  test_completed_goto_advances_to_next_pending_objective = function()
    local TG = loadEngine()
    local step = {
      elements = {
        { t = "cmd", tag = "accept", id = 1 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
        { t = "cmd", tag = "accept", id = 2 },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "80", "80" } },
      },
    }
    TG.currentGuide = { steps = { step } }
    TG.currentStepIndex = 1
    TG.db = {}
    local done = { [1] = true, [2] = false }
    TG.IsElementDone = function(_, el)
      return done[el.id] == true
    end
    TG.WorldDistanceToWaypoint = function()
      return 2
    end
    TG.SetWaypoint = function() end
    TG.ClearWaypoint = function() end
    TG.NextStep = function() end
    TG:CheckGotoAdvance()
    local _, x = TG:GetStepGoto(step)
    env.eq(x, 80)
    env.eq(TG._gotoReached[tostring(step)][1], true)
  end,

  test_step_npc_location_uses_pfquest_quest_start = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Dun Morogh"
    end
    _G.pfDB = {
      zones = { loc = { [12] = "Dun Morogh" } },
      units = {
        loc = { [1234] = "Marshal Dughan" },
        data = { [1234] = { coords = { { 42.5, 67.5, 12, 0 } } } },
      },
      quests = {
        data = { [7] = { start = { U = { 1234 } } } },
      },
    }
    local step = { elements = { { t = "cmd", tag = "accept", args = { "7" }, questIds = { 7 } } } }
    local location = TG:StepNpcLocation(step)
    env.eq(location ~= nil, true)
    env.eq(location.zone, "Dun Morogh")
    env.eq(location.x, 42.5)
    env.eq(location.y, 67.5)
  end,

  test_step_npc_location_uses_pfquest_quest_end = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Elwynn Forest"
    end
    _G.pfDB = {
      zones = { loc = { [12] = "Elwynn Forest" } },
      units = {
        loc = { [5678] = "Marshal McBride" },
        data = { [5678] = { coords = { { 48.9, 41.6, 12, 0 } } } },
      },
      quests = {
        data = { [783] = { ["end"] = { U = { 5678 } } } },
      },
    }
    local step = { elements = { { t = "cmd", tag = "turnin", args = { "783" }, questIds = { 783 } } } }
    local location = TG:StepNpcLocation(step)
    env.eq(location ~= nil, true)
    env.eq(location.x, 48.9)
    env.eq(location.y, 41.6)
  end,

  test_step_npc_location_strips_plus_from_target_name = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Stormwind City"
    end
    _G.pfDB = {
      zones = { loc = { [1519] = "Stormwind City" } },
      units = {
        loc = { [914] = "Master Mathias Shaw" },
        data = { [914] = { coords = { { 75.7, 59.8, 1519, 0 } } } },
      },
    }
    local step = {
      elements = { { t = "cmd", tag = "mob", sourceTag = "target", args = { "+Master Mathias Shaw" } } },
    }
    local location = TG:StepNpcLocation(step)
    env.eq(location ~= nil, true)
    env.eq(location.x, 75.7)
    env.eq(location.y, 59.8)
  end,

  test_complete_kill_only_objective_uses_pfquest_mob_location = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Durotar"
    end
    _G.pfDB = {
      zones = { loc = { [14] = "Durotar" } },
      units = {
        loc = { [3098] = "Mottled Boar" },
        data = { [3098] = { coords = { { 43.7, 38.2, 14, 0 } } } },
      },
      quests = { data = { [788] = { obj = { U = { 3098 } } } } },
    }
    local step = {
      elements = {
        { t = "cmd", tag = "complete", args = { "788", "1" }, questIds = { 788 }, objectiveText = "Mottled Boar (10)" },
        { t = "cmd", tag = "goto", args = { "Durotar", "10", "20" } },
      },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function() end
    TG:UpdateStepWaypoint()
    env.eq(target.x, 43.7)
    env.eq(target.y, 38.2)
  end,

  test_complete_mixed_objectives_do_not_guess_mob_from_objnum = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Durotar"
    end
    _G.pfDB = {
      zones = { loc = { [14] = "Durotar" } },
      units = {
        loc = { [3098] = "Mottled Boar" },
        data = { [3098] = { coords = { { 43.7, 38.2, 14, 0 } } } },
      },
      quests = { data = { [789] = { obj = { U = { 3098 }, I = { 4862 } } } } },
    }
    local step = {
      elements = {
        { t = "cmd", tag = "complete", args = { "789", "1" }, questIds = { 789 } },
        { t = "cmd", tag = "goto", args = { "Durotar", "10", "20" } },
      },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function() end
    TG:UpdateStepWaypoint()
    env.eq(target.x, 10)
    env.eq(target.y, 20)
  end,

  test_pfquest_npc_location_wins_over_guide_goto = function()
    local TG = loadEngine()
    _G.GetZoneText = function()
      return "Dun Morogh"
    end
    _G.pfDB = {
      zones = { loc = { [12] = "Dun Morogh" } },
      units = {
        loc = { [1234] = "Marshal Dughan" },
        data = { [1234] = { coords = { { 42.5, 67.5, 12, 0 } } } },
      },
      quests = { data = { [7] = { start = { U = { 1234 } } } } },
    }
    local step = {
      elements = {
        { t = "cmd", tag = "accept", args = { "7" }, questIds = { 7 } },
        { t = "cmd", tag = "goto", args = { "Dun Morogh", "10", "20" } },
      },
    }
    TG.currentGuide = { key = "k", steps = { step } }
    TG.currentStepIndex = 1
    local target
    TG.SetWaypoint = function(_, zone, x, y)
      target = { zone = zone, x = x, y = y }
    end
    TG.ClearWaypoint = function() end
    TG:UpdateStepWaypoint()
    env.eq(target.x, 42.5)
    env.eq(target.y, 67.5)
  end,
}
