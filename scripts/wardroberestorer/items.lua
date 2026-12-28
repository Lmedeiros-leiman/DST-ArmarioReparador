-- Reads real items: which category they are in and whether they may be
-- stored. The server reads components. Clients have no components, so they
-- read replicas and networked tags, like the vanilla fish box does.

local categories = require("wardroberestorer/categories")

local M = {}

-- Fuel types only lights use. Catches modded lights by their fuel.
local LIGHT_FUELTYPES =
{
    CAVE = true,
    WORMLIGHT = true,
    LIGHTER = true,
}

-- Items accepted although they are not equippable.
local STORABLE_EXTRAS =
{
    panflute = true,
}

local function server_traits(item)
    local comps = item.components
    local fueltype = comps.fueled ~= nil and comps.fueled.fueltype or nil
    return {
        fillable = comps.fillable ~= nil,
        kit = comps.forgerepairable ~= nil,
        light_fuel = fueltype ~= nil and LIGHT_FUELTYPES[fueltype] == true,
        sewable = fueltype == FUELTYPE.USAGE,
    }
end

local function has_forge_tag(item)
    for _, material in pairs(FORGEMATERIALS) do
        if item:HasTag("forgerepairable_" .. material) then
            return true
        end
    end
    return false
end

local function has_light_fuel_tag(item)
    for fueltype in pairs(LIGHT_FUELTYPES) do
        if item:HasTag(fueltype .. "_fueled") then
            return true
        end
    end
    return false
end

-- The tags those components network. "forgerepairable_<material>" and
-- "needssewing" are only there while the item is damaged, and
-- "<FUELTYPE>_fueled" only on fuel that accepts refueling.
local function client_traits(item)
    return {
        fillable = item:HasTag("fillable"),
        kit = has_forge_tag(item),
        light_fuel = has_light_fuel_tag(item),
        sewable = item:HasTag("needssewing"),
    }
end

function M.server_category(item)
    return categories.classify(item.prefab, server_traits(item))
end

local function client_category(item)
    return categories.classify(item.prefab, client_traits(item))
end

-- Equipment (plus the listed extras) that does not rot.
local function is_storable(prefab, is_equippable, is_perishable)
    return (is_equippable or STORABLE_EXTRAS[prefab] == true) and not is_perishable
end

local function server_can_store(item, settings)
    local comps = item.components
    return is_storable(item.prefab, comps.equippable ~= nil, comps.perishable ~= nil)
        and settings[M.server_category(item)].store
end

local function client_can_store(item, settings)
    local is_equippable = item.replica ~= nil and item.replica.equippable ~= nil
    if not is_storable(item.prefab, is_equippable, item:HasTag("show_spoilage")) then
        return false
    end
    local category = client_category(item)
    -- Full-durability clothing carries no fuel tag, so a client sees it as a
    -- tool. Accept a "tool" if either category is stored and let the server
    -- refuse it: a refused move just bounces back, while a client refusing
    -- what the server allows would block the item.
    if category == "tools" then
        return settings.tools.store or settings.clothing.store
    end
    return settings[category].store
end

-- Whether the wardrobe accepts the item. The server's answer is final.
function M.can_store(item, settings)
    if TheWorld.ismastersim then
        return server_can_store(item, settings)
    end
    return client_can_store(item, settings)
end

return M
