-- Shared by the tests: loads the mod's modules, alone or through modmain.lua
-- against a stubbed DST environment.

local M = {}

M.mod_root = arg[0]:match("^(.*)/test/[^/]+%.lua$") or "."

-- Lets tests require the modules that make no game calls.
package.path = M.mod_root .. "/scripts/?.lua;" .. package.path

-- Vanilla containers.lua sizes MAXITEMSLOTS to its largest container.
M.VANILLA_MAXITEMSLOTS = 20

-- Enough of DST's Vector3 for the widget code: construction and scaling.
local vector3_mt = {}
local function Vector3(x, y, z)
    return setmetatable({ x = x, y = y, z = z }, vector3_mt)
end
vector3_mt.__mul = function(v, k) return Vector3(v.x * k, v.y * k, v.z * k) end

-- The game's global table. Reading an undeclared global is an error, as in
-- DST (strict.lua).
local function make_game_globals(containers)
    local G = {
        next = next, pcall = pcall,
        pairs = pairs, ipairs = ipairs, type = type, tostring = tostring,
        math = math, table = table, string = string,
        Vector3 = Vector3,
        RESOLUTION_X = 1280,
        RESOLUTION_Y = 720,
        TheSim = {
            GetScreenSize = function() return 1920, 1080 end,
            GetScreenPos = function(_, x) return x, 540 end,
        },
        TheWorld = { ismastersim = true },
        FUELTYPE = {
            BURNABLE = "BURNABLE", USAGE = "USAGE", MAGIC = "MAGIC", CAVE = "CAVE",
            NIGHTMARE = "NIGHTMARE", ONEMANBAND = "ONEMANBAND", PIGTORCH = "PIGTORCH",
            CHEMICAL = "CHEMICAL", WORMLIGHT = "WORMLIGHT", LIGHTER = "LIGHTER",
        },
        FORGEMATERIALS = { LUNARPLANT = "lunarplant", VOIDCLOTH = "voidcloth", WAGPUNKBITS = "wagpunk_bits" },
        -- CHANGEIN keeps vanilla's strfn so the hover label can be checked.
        ACTIONS = { CHANGEIN = { strfn = function(act)
            return act.target ~= nil and act.target:HasTag("dressable") and "DRESSUP" or nil
        end } },
        STRINGS = { ACTIONS = { CHANGEIN = { GENERIC = "Use", DRESSUP = "Dress Up" } } },
    }
    local loaded = { containers = containers }
    G.require = function(name)
        if loaded[name] == nil then
            local chunk = assert(loadfile(M.mod_root .. "/scripts/" .. name .. ".lua"))
            loaded[name] = setfenv(chunk, G)()
        end
        return loaded[name]
    end
    return setmetatable(G, { __index = function(_, name)
        error("variable '" .. tostring(name) .. "' is not declared", 2)
    end })
end

-- Runs modmain.lua with the given settings. Returns the vanilla containers
-- module, the prefab postinits, the component action collectors and the
-- game's globals.
function M.load_modmain(config)
    local containers = { MAXITEMSLOTS = M.VANILLA_MAXITEMSLOTS, params = {} }
    local postinits, collectors = {}, {}
    local G = make_game_globals(containers)
    -- Same Lua globals as DST's mod environment (mods.lua CreateEnvironment):
    -- no `next` or `pcall`, so modmain must reach them through GLOBAL.
    local env = {
        pairs = pairs, ipairs = ipairs, print = function() end,
        math = math, table = table, type = type, string = string, tostring = tostring,
        GLOBAL = G,
        GetModConfigData = function(name) return config[name] end,
        AddComponentAction = function(actiontype, component, fn)
            collectors[actiontype .. "/" .. component] = fn
        end,
        AddPrefabPostInit = function(prefab, fn) postinits[prefab] = fn end,
    }
    setfenv(assert(loadfile(M.mod_root .. "/modmain.lua")), env)()
    return containers, postinits, collectors, G
end

return M
