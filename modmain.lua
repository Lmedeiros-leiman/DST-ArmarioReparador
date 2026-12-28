-- Wardrobe Storage and Repair
-- Adds chest storage to the vanilla wardrobe and slowly restores the
-- durability of items stored inside. Left click opens the storage, right
-- click opens the skin-change menu.
--
-- This file reads the settings and connects the modules, which live in
-- scripts/wardroberestorer:
--   layout      slot grids and where they fit on screen
--   categories  item categories and their settings
--   items       which category an item is in, and whether it may be stored
--   repair      restores an item's durability
--   widget      the storage window
--   wardrobe    changes to the wardrobe itself

local require = GLOBAL.require
local containers = require("containers")
local categories = require("wardroberestorer/categories")
local items = require("wardroberestorer/items")
local layouts = require("wardroberestorer/layout")
local wardrobe = require("wardroberestorer/wardrobe")
local widget = require("wardroberestorer/widget")

local layout = layouts.get(GetModConfigData("num_slots"))
local settings = categories.read_settings(GetModConfigData)
-- Missing (configs saved before the toggle existed) means enabled.
local repair_enabled = GetModConfigData("enable_repair") ~= false
local recovery_rate = GetModConfigData("recovery_rate") or 5

-- Clients set up the widget from the prefab name, so the params must be
-- keyed by "wardrobe" or the client gets no widget and crashes on open.
containers.params.wardrobe = widget.container_params(layout, function(item)
    return items.can_store(item, settings)
end)

-- container_classified preallocates MAXITEMSLOTS slot netvars, sized at load
-- time to the largest vanilla container (20). Grids above that would run out
-- of netvars and crash when a wardrobe spawns.
containers.MAXITEMSLOTS = math.max(containers.MAXITEMSLOTS, layout.num_slots)

wardrobe.label_skin_menu()

AddPrefabPostInit("wardrobe", function(inst)
    wardrobe.add_tags(inst)
    if not GLOBAL.TheWorld.ismastersim then
        return
    end
    wardrobe.add_storage(inst)
    wardrobe.share_animations(inst)
    if repair_enabled then
        wardrobe.start_repairs(inst, settings, recovery_rate)
    end
    wardrobe.drop_items_when_hammered(inst)
end)
