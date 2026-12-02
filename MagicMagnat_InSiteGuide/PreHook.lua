-- =============================================================================
-- Magic Magnat In-Site Guide // PreHook
-- Registers our official Polestar Community Guide Pack (100% standalone,
-- zero modifications to Polestar core files).
-- =============================================================================

local ADDON, MM = ...

if not Polestar or not Polestar.RegisterPack or not Polestar.RegisterGuide then
    return
end

Polestar.RegisterPack({
    addon   = ADDON,
    id      = "magicmagnat-insite",
    format  = 11,
    title   = "Magic Magnat In-Site Guide",
    author  = "Magic Magnat",
    version = "1.3.0",
    license = "GPL-3.0-only",
    notes   = "Situational zone-by-zone leveling guides (Alliance & Horde). Green & Yellow quests only, zero cross-zone travel, live quest counter (/mm), automatic client language.",
})

MM.origRegisterGuide = Polestar.RegisterGuide
MM.rawGuides = {}

-- Temporarily capture raw Alliance & Horde zone guides while Data\*.lua load
Polestar.RegisterGuide = function(def)
    if type(def) == "table" then
        MM.rawGuides[#MM.rawGuides + 1] = def
    end
    return true
end
