local env = dofile("tests/env.lua")

local function fresh()
  env.reset()
  _G.GetContainerNumSlots = nil
  _G.GetContainerItemInfo = nil
  _G.GetContainerItemLink = nil
  _G.GetInventoryItemID = nil
  _G.GetInventoryItemLink = nil
  _G.GetItemInfo = nil
  _G.C_Container = {
    GetContainerNumSlots = function(bag)
      if bag == 0 then
        return 1
      end
      return 0
    end,
    GetContainerItemInfo = function(bag, slot)
      if bag == 0 and slot == 1 then
        return { hyperlink = "item:765", stackCount = 3, itemID = 765 }
      end
      return nil
    end,
  }
  _G.C_Item = {
    GetItemNameByID = function(id)
      if id == 765 then
        return "Silverleaf"
      end
      return nil
    end,
    GetItemInfo = function(id)
      if id == 765 then
        return "Silverleaf"
      end
      return nil
    end,
  }
  return env.load(
    "src/forever/Core.lua",
    "src/forever/core/Util.lua",
    "src/forever/compat/Text.lua",
    "src/forever/compat/Item.lua"
  )
end

return {
  test_item_count_uses_container_api = function()
    local TG = fresh()
    env.eq(TG:GetItemCount(765), 3)
  end,
  test_item_name_uses_c_item = function()
    local TG = fresh()
    env.eq(TG:GetItemNameById(765), "Silverleaf")
  end,
}
