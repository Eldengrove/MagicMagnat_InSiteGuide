-- =============================================================================
-- Magic Magnat In-Site Guide // PreHook (v1.5.0)
-- Registers our official Polestar Community Guide Pack (100% standalone,
-- zero modifications to Polestar core files, live-synced with Polestar_Guides).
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
    version = "1.5.0",
    license = "GPL-3.0-only",
    notes   = "Situational zone-by-zone leveling guides live-synced from Polestar_Guides (Alliance & Horde 1-60). Dynamic difficulty modes, zero cross-zone travel, Map Radar UI (/mg).",
})
