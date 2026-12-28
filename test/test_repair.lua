-- Repair speed: how much durability an item recovers over time.
-- Run from the mod root: lua5.1 test/test_repair.lua

dofile((arg[0]:match("^(.*)/[^/]+$") or ".") .. "/support.lua")
local repair = require("wardroberestorer/repair")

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

-- 5%/day over one full day on a 100-use item recovers 5 uses.
assert_near(repair.recovery_delta(100, 5, 480), 5, 1e-9, "5%/day over one day adds 5 uses")
assert_near(repair.recovery_delta(100, 5, 1), 5 / 480, 1e-12, "a 1s step is proportional")
assert_near(repair.recovery_delta(100, 5, 480 * 20), 100, 1e-9, "5%/day fills a 100-use item in 20 days")

-- Degenerate inputs produce zero delta instead of errors.
assert_eq(repair.recovery_delta(0, 5, 480), 0, "zero max gives zero delta")
assert_eq(repair.recovery_delta(nil, 5, 480), 0, "nil max gives zero delta")
assert_eq(repair.recovery_delta(100, 0, 480), 0, "zero rate gives zero delta")
assert_eq(repair.recovery_delta(100, nil, 480), 0, "nil rate gives zero delta")
assert_eq(repair.recovery_delta(100, 5, 0), 0, "zero dt gives zero delta")
assert_eq(repair.recovery_delta(100, 5, -10), 0, "negative dt gives zero delta")

-- One step per segment adds up to the daily rate.
do
    local steps_per_day = repair.DAY_SECONDS / repair.SEGMENT_SECONDS
    assert_eq(steps_per_day, 16, "a day has 16 segments")
    local recovered = 0
    for _ = 1, 20 * steps_per_day do
        recovered = recovered + repair.recovery_delta(100, 5, repair.SEGMENT_SECONDS)
    end
    assert_near(recovered, 100, 1e-6, "20 days of per-segment steps fill the item")
end

if failures > 0 then
    io.stderr:write(string.format("%d/%d repair tests failed\n", failures, count))
    os.exit(1)
end
print(string.format("%d/%d repair tests passed", count, count))
