-- The storage window: container params for containers.lua, with a grid that
-- fits itself to the player's screen each time it opens.

local layouts = require("wardroberestorer/layout")

local M = {}

-- Half the visible screen height in container HUD units: screen pixels to
-- proportional HUD units (the same conversion vanilla screens use), divided
-- by the container root's own scale (the player's HUD size setting).
local function measure_screen_half_height(doer)
    local root = doer.HUD.controls.containerroot
    local w, h = TheSim:GetScreenSize()
    local propscale = math.max(RESOLUTION_X / w, RESOLUTION_Y / h)
    return h / 2 * propscale / root:GetScale().y
end

-- Layout must never crash the game: fall back to the 720-unit HUD at scale 1
-- if anything is missing.
local function screen_half_height(doer)
    local ok, half_height = pcall(measure_screen_half_height, doer)
    if ok and type(half_height) == "number" and half_height > 0 and half_height < math.huge then
        return half_height
    end
    return 360
end

-- 1 to place a grid right of the character, -1 for left: whichever side the
-- wardrobe is not on, so it stays visible.
local function measure_side(wardrobe, doer)
    local wardrobe_x = TheSim:GetScreenPos(wardrobe.Transform:GetWorldPosition())
    local doer_x = TheSim:GetScreenPos(doer.Transform:GetWorldPosition())
    return wardrobe_x > doer_x and -1 or 1
end

local function side_away_from(wardrobe, doer)
    local ok, side = pcall(measure_side, wardrobe, doer)
    return ok and side or 1
end

local function slot_vectors(layout)
    local vectors = {}
    for i, point in ipairs(layouts.slot_points(layout)) do
        vectors[i] = Vector3(point.x, point.y, 0)
    end
    return vectors
end

-- `can_store(item)` decides what the slots accept.
function M.container_params(layout, can_store)
    local slotpos = slot_vectors(layout)

    local function fit(wardrobe, doer)
        return layouts.fit(layout, screen_half_height(doer), side_away_from(wardrobe, doer))
    end

    local function fitted_scale(wardrobe, doer)
        local _, _, scale = fit(wardrobe, doer)
        return scale
    end

    return {
        type = "chest",
        itemtestfn = function(container, item, slot)
            return can_store(item)
        end,
        widget =
        {
            slotpos = slotpos,
            animbank = layout.bank,
            animbuild = layout.bank,
            pos = Vector3(0, layout.pos_y, 0),
            side_align_tip = 160,
            -- The functions below run when the widget opens, so the grid fits
            -- the current screen: above the character when there is room,
            -- otherwise beside it, and shrunk only if it cannot fit at all.
            posfn = function(wardrobe, doer)
                local x, y = fit(wardrobe, doer)
                return Vector3(x, y, 0)
            end,
            slotposfn = function(wardrobe, doer)
                local scale = fitted_scale(wardrobe, doer)
                if scale == 1 then
                    return slotpos
                end
                local scaled = {}
                for i, pos in ipairs(slotpos) do
                    scaled[i] = pos * scale
                end
                return scaled
            end,
            slotscalefn = fitted_scale,
            -- Stretches the frame evenly over grids larger than its art.
            bganim_visualfn = function(bganim, wardrobe, doer)
                bganim:SetScale((layout.bgscale or 1) * fitted_scale(wardrobe, doer))
            end,
        },
    }
end

return M
