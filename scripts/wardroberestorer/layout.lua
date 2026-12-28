-- Slot grids and where they go on screen. Plain math, no game calls.

local M = {}

-- The game ships backgrounds through 5x4 only. The square grids above that
-- reuse the square ancient 4x4 frame, scaled evenly to the grid's width
-- (the art spans 4 slots of 80 units).
-- pos_y is the preferred position, just above the character's head.
-- M.fit moves or shrinks a grid that does not fit there.
local LAYOUTS =
{
    [4]  = { num_slots = 4,  cols = 2, spacing = 80, bank = "ui_chest_3x3",        pos_y = 200 },
    [9]  = { num_slots = 9,  cols = 3, spacing = 80, bank = "ui_chest_3x3",        pos_y = 200 },
    [16] = { num_slots = 16, cols = 4, spacing = 80, bank = "ui_boat_ancient_4x4", pos_y = 200 },
    [20] = { num_slots = 20, cols = 5, spacing = 75, bank = "ui_fish_box_5x4",     pos_y = 220 },
    [25] = { num_slots = 25, cols = 5, spacing = 75, bank = "ui_boat_ancient_4x4", pos_y = 230, bgscale = 5 * 75 / 320 },
    [36] = { num_slots = 36, cols = 6, spacing = 75, bank = "ui_boat_ancient_4x4", pos_y = 243, bgscale = 6 * 75 / 320 },
    [49] = { num_slots = 49, cols = 7, spacing = 75, bank = "ui_boat_ancient_4x4", pos_y = 265, bgscale = 7 * 75 / 320 },
}
local DEFAULT_SLOTS = 20

-- ContainerWidget draws at this scale inside the HUD container root.
local WIDGET_SCALE = 0.6
-- Width of an inventory slot in widget units at slot scale 1.
local SLOT_SIZE = 68
-- Gap kept between the grid and the top edge of the screen, in HUD units.
M.SCREEN_MARGIN = 5
-- Room kept free at the bottom of the screen for the inventory bar.
M.INVENTORY_BAR_HEIGHT = 150
-- A grid placed beside the character is centered at this height (about the
-- character's middle) and keeps this horizontal gap from screen center.
M.BESIDE_CENTER_Y = 50
M.CHARACTER_CLEARANCE = 80

-- The layout for a "num_slots" setting; unsupported values get the default.
function M.get(num_slots)
    return LAYOUTS[num_slots] or LAYOUTS[DEFAULT_SLOTS]
end

local function row_count(layout)
    return math.ceil(layout.num_slots / layout.cols)
end

-- Slot coordinates, row by row from the top left, centered on (0, 0).
-- Reproduces the vanilla chest (3x3), ancient 4x4 and fish box (5x4) grids.
function M.slot_points(layout)
    local rows, cols, spacing = row_count(layout), layout.cols, layout.spacing
    local points = {}
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            table.insert(points, {
                x = spacing * (col - (cols - 1) / 2),
                y = spacing * ((rows - 1) / 2 - row),
            })
        end
    end
    return points
end

-- Half the on-screen size of a layout's slots along one axis, in HUD units.
local function half_extent(count, spacing)
    return WIDGET_SCALE * ((count - 1) / 2 * spacing + SLOT_SIZE / 2)
end

function M.half_height(layout)
    return half_extent(row_count(layout), layout.spacing)
end

function M.half_width(layout)
    return half_extent(layout.cols, layout.spacing)
end

-- Fits a layout into a HUD whose visible area spans +/-screen_half_height
-- units. Keeps the preferred spot above the character when the grid fits
-- there. Otherwise the grid goes beside the character, on `side` (1 right,
-- -1 left), and only shrinks when it is taller than the room between the top
-- edge and the inventory bar. Returns the widget's x, y and the slot scale.
function M.fit(layout, screen_half_height, side)
    local top = screen_half_height - M.SCREEN_MARGIN
    local bottom = M.INVENTORY_BAR_HEIGHT - screen_half_height
    local half_height = M.half_height(layout)
    if layout.pos_y + half_height <= top then
        return 0, layout.pos_y, 1
    end
    local scale = math.min(1, (top - bottom) / (2 * half_height))
    half_height = half_height * scale
    local y = math.max(bottom + half_height, math.min(M.BESIDE_CENTER_Y, top - half_height))
    local x = side * (M.half_width(layout) * scale + M.CHARACTER_CLEARANCE)
    return x, y, scale
end

return M
