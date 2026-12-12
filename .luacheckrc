-- Luacheck config for Magic Magnat In-Site Guide (WoW / Lua 5.1)
-- Run from the repo root:  luacheck MagicMagnat_InSiteGuide
std = "lua51"
max_line_length = false
codes = true

-- The WoW API exposes thousands of globals (CreateFrame, C_QuestLog, Polestar...),
-- so reading unknown globals (113) is not reported. Writing new globals (111/112)
-- IS reported, because an accidental global can clash with other addons.
ignore = {
    "113",  -- accessing undefined global (WoW API)
    "212",  -- unused argument (event handlers often ignore args)
    "213",  -- unused loop variable
    "542",  -- empty if branch
}

-- Globals this addon is allowed to create or modify
globals = {
    "MagicMagnatDB",          -- SavedVariables
    "SlashCmdList",
    "StaticPopupDialogs",
    "UISpecialFrames",
    "SLASH_MAGICMAGNATINSITE1",
    "SLASH_MAGICMAGNATINSITE2",
    "SLASH_MAGICMAGNATINSITE3",
    "SLASH_MAGICMAGNATINSITE4",
}
