-- Slowly restores the durability of an item, whichever component holds it.

local M = {}

-- A full day cycle is 16 segments of 30 seconds.
M.SEGMENT_SECONDS = 30
M.DAY_SECONDS = 480

local function is_positive(value)
    return type(value) == "number" and value > 0
end

-- Durability recovered by an item with `max_amount` total durability, at
-- `rate` percent per day, over `dt` seconds.
function M.recovery_delta(max_amount, rate, dt)
    if not (is_positive(max_amount) and is_positive(rate) and is_positive(dt)) then
        return 0
    end
    return max_amount * (rate / 100) * (dt / M.DAY_SECONDS)
end

-- Each component clamps at its maximum. Full items are skipped so they do
-- not push percentusedchange on every step.

local function repair_uses(finiteuses, rate, dt)
    if finiteuses.current < finiteuses.total then
        finiteuses:Repair(M.recovery_delta(finiteuses.total, rate, dt))
    end
end

-- SetCondition ignores indestructible armor.
local function repair_armor(armor, rate, dt)
    if armor.condition < armor.maxcondition then
        armor:SetCondition(armor.condition + M.recovery_delta(armor.maxcondition, rate, dt))
    end
end

-- Covers fueled amulets and clothing. Items the game marks as unrepairable
-- (no_sewing) keep that rule.
local function repair_fuel(fueled, rate, dt)
    if not fueled.no_sewing and fueled.maxfuel > 0 and fueled.currentfuel < fueled.maxfuel then
        fueled:DoDelta(M.recovery_delta(fueled.maxfuel, rate, dt))
    end
end

-- Repairs an item for `dt` seconds at `rate` percent per day. Items that rot
-- never recover.
function M.repair_item(item, rate, dt)
    local comps = item.components
    if rate <= 0 or comps.perishable ~= nil then
        return
    end
    if comps.finiteuses ~= nil then
        repair_uses(comps.finiteuses, rate, dt)
    end
    if comps.armor ~= nil then
        repair_armor(comps.armor, rate, dt)
    end
    if comps.fueled ~= nil then
        repair_fuel(comps.fueled, rate, dt)
    end
end

return M
