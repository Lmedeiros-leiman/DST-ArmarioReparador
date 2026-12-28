-- Item categories and their Store / Repair / Half rate settings. Plain data
-- and lookups, no game calls; items.lua reads the traits from real items.

local M = {}

-- Precedence order: an item belongs to the first category that matches, by
-- prefab name or by trait. Traits say what the name cannot, and also catch
-- modded items:
--   fillable    refills, like a watering can
--   kit         repaired with a forge kit
--   light_fuel  burns a fuel only lights use
--   sewable     runs on usage fuel
-- half_rate is the default of the category's Half rate setting: on for magic
-- and the strongest gear.
-- Names must match the "store_<name>", "repair_<name>" and "halfrate_<name>"
-- options in modinfo.lua.
M.CATEGORIES =
{
    {
        name = "refillable",
        trait = "fillable",
    },
    {
        -- Gear fixed with a repair kit, plus Dreadstone, which has no kit but
        -- heals itself. Listed by name because the game only tags
        -- forgerepairable_<material> while an item is damaged, so clients
        -- could not tell undamaged kit gear apart.
        name = "kit",
        trait = "kit",
        half_rate = true,
        prefabs =
        {
            -- Brightshade
            armor_lunarplant = true,
            lunarplanthat = true,
            sword_lunarplant = true,
            pickaxe_lunarplant = true,
            shovel_lunarplant = true,
            staff_lunarplant = true,
            -- Void cloth
            armor_voidcloth = true,
            voidclothhat = true,
            voidcloth_scythe = true,
            voidcloth_boomerang = true,
            voidcloth_umbrella = true,
            shadow_battleaxe = true,
            -- W.A.R.B.I.S.
            armorwagpunk = true,
            wagpunkhat = true,
            -- Dreadstone
            armordreadstone = true,
            dreadstonehat = true,
        },
    },
    {
        -- Dropped by a boss or crafted from a boss drop.
        name = "boss",
        half_rate = true,
        prefabs =
        {
            armorskeleton = true,    -- Ancient Fuelweaver
            skeletonhat = true,      -- Ancient Fuelweaver
            shieldofterror = true,   -- Eye of Terror
            eyemaskhat = true,       -- Eye of Terror
            armordragonfly = true,   -- Dragonfly
            beargervest = true,      -- Bearger
            eyebrellahat = true,     -- Deerclops
            hivehat = true,          -- Bee Queen
            antlionhat = true,       -- Antlion
            staff_tornado = true,    -- Moose/Goose
            spiderhat = true,        -- Spider Queen
            alterguardianhat = true, -- Celestial Champion
        },
    },
    {
        -- Thulecite armor and weapons.
        name = "ancient",
        prefabs =
        {
            ruinshat = true,
            armorruins = true,
            ruins_bat = true,
        },
    },
    {
        -- Staffs and amulets from the Ancient tab.
        name = "ancient_magic",
        half_rate = true,
        prefabs =
        {
            greenstaff = true,
            orangestaff = true,
            yellowstaff = true,
            opalstaff = true,
            greenamulet = true,
            yellowamulet = true,
            orangeamulet = true,
        },
    },
    {
        name = "magical",
        half_rate = true,
        prefabs =
        {
            panflute = true,
            onemanband = true,
            nightsword = true,
            armor_sanity = true,
            batbat = true,
            armorslurper = true,
            pocketwatch_weapon = true,
            amulet = true,
            blueamulet = true,
            purpleamulet = true,
            firestaff = true,
            icestaff = true,
            telestaff = true,
        },
    },
    {
        -- Listed by name because the torch and Morning Star burn the default
        -- fuel type, which compasses and fans share.
        name = "light",
        trait = "light_fuel",
        prefabs =
        {
            torch = true,
            nightstick = true,
            lighter = true,
            lantern = true,
            minerhat = true,
            molehat = true,
            redlantern = true,
            yots_redlantern = true,
        },
    },
    {
        name = "clothing",
        trait = "sewable",
    },
    {
        -- Everything else: tools, weapons and armor.
        name = "tools",
    },
}

local FALLBACK = "tools"

-- Categories set to half rate recover at this fraction of the configured rate.
local HALF_RATE_MULTIPLIER = 0.5

-- Name of the first category that matches the item.
function M.classify(prefab, traits)
    for _, category in ipairs(M.CATEGORIES) do
        if traits[category.trait] or (category.prefabs ~= nil and category.prefabs[prefab]) then
            return category.name
        end
    end
    return FALLBACK
end

-- Reads the per-category settings through `get` (GetModConfigData) into
-- { [name] = { store, repair, half } }. A missing store or repair setting
-- means Yes; a missing half rate uses the category's default.
function M.read_settings(get)
    local settings = {}
    for _, category in ipairs(M.CATEGORIES) do
        local half = get("halfrate_" .. category.name)
        if half == nil then
            half = category.half_rate
        end
        settings[category.name] =
        {
            store = get("store_" .. category.name) ~= false,
            repair = get("repair_" .. category.name) ~= false,
            half = half == true,
        }
    end
    return settings
end

-- Percent per day a category recovers at, given the global recovery rate:
-- 0 when the category is not stored or not repaired.
function M.recovery_rate(settings, name, base_rate)
    local setting = settings[name]
    if not (setting.store and setting.repair) then
        return 0
    end
    return setting.half and base_rate * HALF_RATE_MULTIPLIER or base_rate
end

return M
