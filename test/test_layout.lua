-- Slot grids: sizes, positions and fitting on screen.
-- Run from the mod root: lua5.1 test/test_layout.lua

dofile((arg[0]:match("^(.*)/[^/]+$") or ".") .. "/support.lua")
local layouts = require("wardroberestorer/layout")

local count = 0
local failures = 0

local function assert_eq(actual, expected, label)
    count = count + 1
    if actual ~= expected then
        failures = failures + 1
        io.stderr:write(string.format("FAIL: %s (expected %s, got %s)\n",
            label, tostring(expected), tostring(actual)))
    end
end

local function assert_near(actual, expected, eps, label)
    count = count + 1
    if type(actual) ~= "number" or math.abs(actual - expected) > (eps or 1e-9) then
        failures = failures + 1
        io.stderr:write(string.format("FAIL: %s (expected ~%s, got %s)\n",
            label, tostring(expected), tostring(actual)))
    end
end

local function assert_true(value, label)
    assert_eq(value == true and true or false, true, label)
end

-- The mod configuration accepts square grids from 2x2 through 7x7, plus
-- the existing 5x4 default. Unsupported values must not create invisible
-- slots outside the selected widget geometry.
do
    local cases =
    {
        { requested = 4,  slots = 4,  cols = 2, label = "2x2" },
        { requested = 9,  slots = 9,  cols = 3, label = "3x3" },
        { requested = 16, slots = 16, cols = 4, label = "4x4" },
        { requested = 20, slots = 20, cols = 5, label = "5x4 default" },
        { requested = 25, slots = 25, cols = 5, label = "5x5" },
        { requested = 36, slots = 36, cols = 6, label = "6x6" },
        { requested = 49, slots = 49, cols = 7, label = "7x7" },
    }

    for _, case in ipairs(cases) do
        local layout = layouts.get(case.requested)
        assert_eq(layout.num_slots, case.slots, case.label .. " keeps its slot count")
        assert_eq(layout.cols, case.cols, case.label .. " uses the right column count")
        local grid = layouts.slot_points(layout)
        assert_eq(#grid, case.slots, case.label .. " builds every slot")
    end

    local fallback = layouts.get(24)
    assert_eq(fallback.num_slots, 20, "unsupported slot count falls back to 20")
    assert_eq(fallback.cols, 5, "unsupported slot count uses the 5x4 layout")
end

-- Fitting grids on screen: above the character when there is room, beside
-- it otherwise, and shrunk only when the grid cannot fit at all.
do
    local sizes = { 4, 9, 16, 20, 25, 36, 49 }
    -- HUD half heights: max HUD size (1.1), 16:9 at HUD scale 1, default
    -- HUD size (0.925), and a taller 16:10 screen. The narrowest HUD is
    -- 1280 units wide at proportional scale, so +/-640 at HUD scale 1.1.
    local narrowest_half_width = 640 / 1.1
    for _, half_height in ipairs({ 327, 360, 389, 432 }) do
        for _, n in ipairs(sizes) do
            for _, side in ipairs({ 1, -1 }) do
                local layout = layouts.get(n)
                local x, y, scale = layouts.fit(layout, half_height, side)
                local half_h = layouts.half_height(layout) * scale
                local half_w = layouts.half_width(layout) * scale
                local label = n .. " slots at +/-" .. half_height .. " side " .. side
                assert_eq(scale, 1, label .. " fits without shrinking")
                assert_true(y + half_h <= half_height - layouts.SCREEN_MARGIN + 1e-9, label .. " stays below the top edge")
                assert_true(y - half_h >= layouts.INVENTORY_BAR_HEIGHT - half_height - 1e-9, label .. " stays above the inventory bar")
                assert_true(math.abs(x) + half_w <= narrowest_half_width, label .. " stays inside the screen width")
                if x ~= 0 then
                    assert_true(x * side > 0, label .. " goes on the requested side")
                    assert_true(math.abs(x) - half_w >= layouts.CHARACTER_CLEARANCE - 1e-9, label .. " leaves the character visible")
                end
            end
        end
    end

    -- Grids that fit above the character stay centered there.
    local x, y = layouts.fit(layouts.get(20), 360, 1)
    assert_eq(x, 0, "5x4 stays centered")
    assert_eq(y, 220, "5x4 keeps the vanilla fish box position")
    x, y = layouts.fit(layouts.get(49), 432, -1)
    assert_eq(x, 0, "7x7 stays centered on a tall screen")
    assert_eq(y, 265, "7x7 keeps its preferred position on a tall screen")

    -- A grid that does not fit above the character goes beside it.
    local layout = layouts.get(49)
    x, y = layouts.fit(layout, 360, 1)
    assert_near(x, layouts.half_width(layout) + layouts.CHARACTER_CLEARANCE, 1e-9, "7x7 goes right of the character")
    assert_eq(y, layouts.BESIDE_CENTER_Y, "7x7 beside the character is centered on it")
    x = layouts.fit(layout, 360, -1)
    assert_true(x < 0, "7x7 goes left when asked")

    -- Only a screen too short for the full grid shrinks the slots.
    local scale
    x, y, scale = layouts.fit(layout, 220, 1)
    assert_true(scale < 1, "7x7 shrinks when it cannot fit at full size")
    local half = layouts.half_height(layout) * scale
    assert_near(y + half, 215, 1e-9, "shrunk grid touches the top margin")
    assert_near(y - half, layouts.INVENTORY_BAR_HEIGHT - 220, 1e-9, "shrunk grid touches the inventory bar")
    assert_near(x, layouts.half_width(layout) * scale + layouts.CHARACTER_CLEARANCE, 1e-9, "shrunk grid stays beside the character")
end

-- The square frame is scaled evenly to cover each square grid larger than 4x4.
for _, n in ipairs({ 25, 36, 49 }) do
    local layout = layouts.get(n)
    assert_eq(layout.bank, "ui_boat_ancient_4x4", n .. " slots use the square frame")
    assert_near(layout.bgscale * 4 * 80, layout.cols * layout.spacing, 1e-9, n .. " slots scale the frame to the grid width")
end
assert_eq(layouts.get(20).bgscale, nil, "vanilla-sized grids keep their frame scale")

-- Grid generator must reproduce the exact vanilla layouts.
do
    local grid = layouts.slot_points(layouts.get(9))
    assert_eq(#grid, 9, "3x3 grid has 9 slots")
    assert_eq(grid[1].x, -80, "3x3 first x is -80")
    assert_eq(grid[1].y, 80, "3x3 first y is 80 (top-left)")
    assert_eq(grid[5].x, 0, "3x3 center x is 0")
    assert_eq(grid[5].y, 0, "3x3 center y is 0")
    assert_eq(grid[9].x, 80, "3x3 last x is 80")
    assert_eq(grid[9].y, -80, "3x3 last y is -80 (bottom-right)")

    grid = layouts.slot_points(layouts.get(16))
    assert_eq(#grid, 16, "4x4 grid has 16 slots")
    assert_eq(grid[1].x, -120, "4x4 first x is -120")
    assert_eq(grid[1].y, 120, "4x4 first y is 120")

    grid = layouts.slot_points(layouts.get(20))
    assert_eq(#grid, 20, "5x4 grid has 20 slots")
    assert_eq(grid[1].x, -150, "5x4 first x is -150")
    assert_near(grid[1].y, 112.5, 1e-9, "5x4 first y is 112.5")
    assert_eq(grid[20].x, 150, "5x4 last x is 150")
    assert_near(grid[20].y, -112.5, 1e-9, "5x4 last y is -112.5")
    assert_eq(grid[2].y, grid[1].y, "grid fills rows horizontally")
    assert_true(grid[6].y < grid[5].y, "grid rows go top to bottom")
end

if failures > 0 then
    io.stderr:write(string.format("%d/%d layout tests failed\n", failures, count))
    os.exit(1)
end
print(string.format("%d/%d layout tests passed", count, count))
