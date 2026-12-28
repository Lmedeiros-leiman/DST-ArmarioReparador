-- Changes to the wardrobe itself: storage, shared animations, repairs and
-- the hammer. modmain.lua runs these from the prefab's postinit.

local categories = require("wardroberestorer/categories")
local items = require("wardroberestorer/items")
local repair = require("wardroberestorer/repair")

local M = {}

-- Runs on server and clients.
function M.add_tags(inst)
    inst:AddTag("wardrobe_restorer")
    -- Vanilla's wardrobe collector offers CHANGEIN on "dressable" targets on
    -- right click only, so left click resolves to the container's RUMMAGE.
    -- Nothing outside the wardrobe gets a collector, so other containers
    -- (crock pots) are left alone.
    inst:AddTag("dressable")
end

-- The hover for CHANGEIN on a "dressable" target would read "Dress Up",
-- which does not say what opens. Names the skin menu on this wardrobe only;
-- other targets keep the vanilla label (mannequins still read "Dress Up").
function M.label_skin_menu()
    STRINGS.ACTIONS.CHANGEIN.WARDROBE_SKINS = "Change Skins"
    local vanilla_strfn = ACTIONS.CHANGEIN.strfn
    ACTIONS.CHANGEIN.strfn = function(act)
        if act.target ~= nil and act.target:HasTag("wardrobe_restorer") then
            return "WARDROBE_SKINS"
        end
        return vanilla_strfn ~= nil and vanilla_strfn(act) or nil
    end
end

function M.add_storage(inst)
    inst:AddComponent("container")
    -- Also sets the slot count from the widget's slot positions.
    inst.components.container:WidgetSetup("wardrobe")
end

-- Storage and the skin menu share the wardrobe's open/close animation: each
-- side plays it only while the other is not in use, so one player closing
-- storage does not close the wardrobe on someone changing skins.
function M.share_animations(inst)
    local container = inst.components.container
    local wardrobe = inst.components.wardrobe
    local vanilla_open, vanilla_close = wardrobe.onopenfn, wardrobe.onclosefn

    local function skins_in_use()
        return next(wardrobe.changers) ~= nil
    end
    local function storage_in_use()
        return container:IsOpen()
    end
    local function play_unless(in_use, play)
        return function(...)
            if play ~= nil and not in_use() then
                play(...)
            end
        end
    end

    container.onopenfn = play_unless(skins_in_use, vanilla_open)
    container.onclosefn = play_unless(skins_in_use, vanilla_close)
    wardrobe.onopenfn = play_unless(storage_in_use, vanilla_open)
    wardrobe.onclosefn = play_unless(storage_in_use, vanilla_close)
end

-- Repairs the stored items at `base_rate` percent per day, adjusted by each
-- category's settings.
function M.start_repairs(inst, settings, base_rate)
    local function repair_stored_items(inst, dt)
        local container = inst.components.container
        -- Burning removes the container, which also ends the repairs.
        if container == nil then
            return
        end
        for _, item in pairs(container.slots) do
            local rate = categories.recovery_rate(settings, items.server_category(item), base_rate)
            repair.repair_item(item, rate, dt)
        end
    end

    -- One step per day segment (16 per day) rather than every second.
    inst:DoPeriodicTask(repair.SEGMENT_SECONDS, repair_stored_items, nil, repair.SEGMENT_SECONDS)
    inst.OnLongUpdate = repair_stored_items
end

-- The vanilla hammer callback only drops the recipe loot, which would delete
-- everything stored inside.
function M.drop_items_when_hammered(inst)
    local workable = inst.components.workable
    if workable == nil then
        return
    end
    local vanilla_onfinish = workable.onfinish
    workable:SetOnFinishCallback(function(inst, worker)
        if inst.components.container ~= nil then
            inst.components.container:DropEverything()
        end
        if vanilla_onfinish ~= nil then
            vanilla_onfinish(inst, worker)
        end
    end)
end

return M
