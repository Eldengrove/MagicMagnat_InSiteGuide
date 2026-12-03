-- =============================================================================
-- Magic Magnat In-Site Guide // Builder v1.5.0 (Live Polestar_Guides Sync!)
-- Reads Polestar's official leveling guides LIVE at runtime (~15 KB addon,
-- auto-updates forever whenever Polestar updates its routes, zero core edits!):
--  * Zero cross-zone travel (strips fly, boat, hearth, portal, train, goto, etc.)
--  * Same-continent quest cohesion (accept -> work -> turnin stay together)
--  * Dynamic difficulty modes + Opt/Elites + Auto-Open + Auto-Aim + Active Here
-- =============================================================================

local ADDON, MM = ...

if not Polestar or not Polestar.RegisterGuide or not Polestar.Guides then
    return
end

local RegisterGuide = Polestar.RegisterGuide

-- Persistent settings (SavedVariables: MagicMagnatDB)
local function GetSettings()
    if type(MagicMagnatDB) ~= "table" then
        MagicMagnatDB = {}
    end
    if MagicMagnatDB.mode ~= "normal" and MagicMagnatDB.mode ~= "orange" and MagicMagnatDB.mode ~= "all" then
        MagicMagnatDB.mode = "normal"
    end
    if type(MagicMagnatDB.elites) ~= "boolean" then
        MagicMagnatDB.elites = false
    end
    if type(MagicMagnatDB.autoOpen) ~= "boolean" then
        MagicMagnatDB.autoOpen = false
    end
    if type(MagicMagnatDB.autoAimHere) ~= "boolean" then
        MagicMagnatDB.autoAimHere = true
    end
    if type(MagicMagnatDB.sameContFirst) ~= "boolean" then
        MagicMagnatDB.sameContFirst = true
    end
    if type(MagicMagnatDB.hideMinimap) ~= "boolean" then
        MagicMagnatDB.hideMinimap = false
    end
    return MagicMagnatDB
end

-- Travel/cross-zone goal types that must never appear in an In-Site zone guide
local BLOCKED_GOAL_TYPES = {
    fly      = true,
    hearth   = true,
    boat     = true,
    zeppelin = true,
    tram     = true,
    portal   = true,
    die      = true,
    hs       = true,
    home     = true,
    sethome  = true,
    train    = true,
    ["goto"] = true, -- 100% of Polestar goto goals (0 with quest) are boat/flight-master/portal/zone-exit travel stops
    enter    = true, -- dungeon/city/portal entrances
    note     = true, -- standalone travel/route notes (per-quest hints live on goal.note and stay intact)
    level    = true, -- grind-to-level stops
    auction  = true,
    abandon  = true,
}

-- Detect Spanish vs English for chat messages & finish banner
local locale = (GetLocale and GetLocale()) or "enUS"
local isSpanish = (locale == "esES" or locale == "esMX")

local END_TITLE = isSpanish
    and "Mapa completado"
    or  "Zone Completed"

local END_NOTE = isSpanish
    and "No quedan más misiones disponibles en este mapa. Abre el menú de Magic Magnat In-Site Guide ('+') o escribe /mg (o /magnat) para elegir tu siguiente mapa."
    or  "No more available quests remain in this zone. Open the Magic Magnat In-Site Guide menu ('+') or type /mg (or /magnat) to pick your next map."

-- Helper: resolve steps whether inline (`g.steps`) or deferred Lua source (`g.stepsSrc`)
local function ResolveSteps(g)
    if type(g.steps) == "table" then
        return g.steps
    end
    if type(g.stepsSrc) == "string" and g.stepsSrc ~= "" then
        local loader = loadstring or load
        if loader then
            local fn = loader(g.stepsSrc)
            if fn then
                local ok, res = pcall(fn)
                if ok and type(res) == "table" then
                    return res
                end
            end
        end
    end
    return nil
end

-- Helper: exact localized zone name directly from WoW's C_Map API (100% automatic client language)
local function GetLocalizedZoneName(zoneId, fallbackName)
    if C_Map and C_Map.GetMapInfo and zoneId then
        local ok, info = pcall(C_Map.GetMapInfo, zoneId)
        if ok and info and type(info.name) == "string" and info.name ~= "" then
            return info.name
        end
    end
    return fallbackName or ("Zone " .. tostring(zoneId))
end

-- Static continent fallback + dynamic C_Map parent lookup (handles custom WoW Forever zones too!)
local STATIC_CONTINENT = {
    -- Eastern Kingdoms (1415)
    [1415] = "EK",
    [1416] = "EK", [1417] = "EK", [1418] = "EK", [1419] = "EK", [1420] = "EK",
    [1421] = "EK", [1422] = "EK", [1423] = "EK", [1424] = "EK", [1425] = "EK",
    [1426] = "EK", [1427] = "EK", [1428] = "EK", [1429] = "EK", [1430] = "EK",
    [1431] = "EK", [1432] = "EK", [1433] = "EK", [1434] = "EK", [1435] = "EK",
    [1436] = "EK", [1437] = "EK", [1453] = "EK", [1455] = "EK", [1458] = "EK",
    -- Kalimdor (1414)
    [1414] = "KAL",
    [1411] = "KAL", [1412] = "KAL", [1413] = "KAL", [1438] = "KAL", [1439] = "KAL",
    [1440] = "KAL", [1441] = "KAL", [1442] = "KAL", [1443] = "KAL", [1444] = "KAL",
    [1445] = "KAL", [1446] = "KAL", [1447] = "KAL", [1448] = "KAL", [1449] = "KAL",
    [1450] = "KAL", [1451] = "KAL", [1452] = "KAL", [1454] = "KAL", [1456] = "KAL",
    [1457] = "KAL",
}

local continentCache = {}
local function GetContinentKey(mapId)
    if not mapId then return nil end
    local cached = continentCache[mapId]
    if cached ~= nil then
        return cached or nil
    end
    if STATIC_CONTINENT[mapId] then
        continentCache[mapId] = STATIC_CONTINENT[mapId]
        return STATIC_CONTINENT[mapId]
    end
    -- Dynamic lookup via C_Map parent chain (catches custom WoW Forever zones automatically)
    if C_Map and C_Map.GetMapInfo then
        local cur = mapId
        for _ = 1, 6 do
            local ok, info = pcall(C_Map.GetMapInfo, cur)
            if not ok or not info then break end
            if STATIC_CONTINENT[cur] then
                continentCache[mapId] = STATIC_CONTINENT[cur]
                return STATIC_CONTINENT[cur]
            end
            if info.mapType == 2 then
                local tag = (cur == 1415 and "EK") or (cur == 1414 and "KAL") or ("C" .. tostring(cur))
                continentCache[mapId] = tag
                return tag
            end
            if not info.parentMapID or info.parentMapID == cur or info.parentMapID == 0 then break end
            cur = info.parentMapID
        end
    end
    continentCache[mapId] = false
    return nil
end

local function SameContinent(m1, m2)
    if not m1 or not m2 then return true end
    if m1 == m2 then return true end
    local c1, c2 = GetContinentKey(m1), GetContinentKey(m2)
    if not c1 or not c2 then return true end
    return c1 == c2
end

local function FormatContinentTag(cKey)
    if cKey == "EK" then
        return isSpanish and "RE" or "EK"
    elseif cKey == "KAL" then
        return "KAL"
    elseif cKey then
        return cKey
    end
    return nil
end

local function IsQuestCompletedSafe(qId)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, res = pcall(C_QuestLog.IsQuestFlaggedCompleted, qId)
        if ok then return res == true end
    end
    if IsQuestFlaggedCompleted then
        local ok, res = pcall(IsQuestFlaggedCompleted, qId)
        if ok then return res == true or res == 1 end
    end
    return false
end

local function IsOnQuestSafe(qId)
    if C_QuestLog and C_QuestLog.IsOnQuest then
        local ok, res = pcall(C_QuestLog.IsOnQuest, qId)
        if ok then return res == true end
    end
    return false
end

-- Classic / WoW Forever grey cutoff (matches Blizzard quest difficulty colors)
local function GetGreyMaxLevel(playerLvl)
    if playerLvl <= 5 then return 0
    elseif playerLvl <= 39 then return playerLvl - math.floor(playerLvl / 10) - 5
    elseif playerLvl <= 59 then return playerLvl - math.floor(playerLvl / 5) - 1
    else return 51 end
end

local function IsQuestInMode(qlvl, playerLvl, mode)
    if not qlvl then return true end
    local greyMax = GetGreyMaxLevel(playerLvl)
    if mode == "all" then
        return qlvl <= (playerLvl + 4)
    elseif mode == "orange" then
        return (qlvl > greyMax) and (qlvl <= (playerLvl + 4))
    else
        -- "normal": strictly Green & Yellow
        return (qlvl > greyMax) and (qlvl <= (playerLvl + 2))
    end
end

local function CloneGoal(goal, includeElites)
    local copy = {}
    for k, v in pairs(goal) do
        copy[k] = v
    end
    -- When player explicitly enables Elite/Optional quests, clear `optional` so Polestar guides them
    if includeElites and copy.optional then
        copy.optional = nil
    end
    return copy
end

-- Build live filtered steps according to active difficulty mode + elites toggle
-- Always preserves active quests in the player's log, and drops orphaned non-quest goals
-- when every quest in a step was filtered out.
local function BuildFilteredSteps(allSteps, questLevels, playerLvl, mode, includeElites)
    local filtered = {}
    for _, step in ipairs(allSteps) do
        local hadQuestGoals = false
        local keptQuestGoals = 0
        local keptGoals = {}

        for _, goal in ipairs(step.goals) do
            local qId = goal.quest and tonumber(goal.quest) or nil
            if not qId then
                keptGoals[#keptGoals + 1] = CloneGoal(goal, includeElites)
            else
                hadQuestGoals = true
                local ql = (goal.qlvl and tonumber(goal.qlvl)) or questLevels[qId]
                if IsOnQuestSafe(qId) or IsQuestInMode(ql, playerLvl, mode) then
                    keptQuestGoals = keptQuestGoals + 1
                    keptGoals[#keptGoals + 1] = CloneGoal(goal, includeElites)
                end
            end
        end

        -- Fix: if the step had quests and ALL of them were filtered out, drop orphan vendor/buy/getfp goals too
        if #keptGoals > 0 and (not hadQuestGoals or keptQuestGoals > 0) then
            filtered[#filtered + 1] = {
                title = step.title,
                note  = step.note,
                only  = step.only,
                goals = keptGoals,
            }
        end
    end

    -- Always append clean Zone-Completed finish banner (no cross-zone redirect!)
    filtered[#filtered + 1] = {
        title = END_TITLE,
        note  = END_NOTE,
        goals = {
            { t = "note", text = END_NOTE },
        },
    }
    return filtered
end

local function MatchesPlayerOnly(only)
    if type(only) ~= "table" then return true end
    if type(only.classes) == "table" and #only.classes > 0 and UnitClass then
        local _, pClass = UnitClass("player")
        if pClass then
            local ok = false
            for _, c in ipairs(only.classes) do
                if c == pClass then ok = true; break end
            end
            if not ok then return false end
        end
    end
    if type(only.races) == "table" and #only.races > 0 and UnitRace then
        local _, pRace = UnitRace("player")
        if pRace then
            local ok = false
            for _, r in ipairs(only.races) do
                if r == pRace then ok = true; break end
            end
            if not ok then return false end
        end
    end
    return true
end

-- Computes which uncompleted, unaccepted quests in this zone are ACTUALLY reachable
-- (respects class/race `only`, mode difficulty window, optional/elite toggle, and `pre` chains).
local function ComputeReachableQuests(quests, playerLvl, mode, includeElites)
    local candidates = {}
    for _, item in ipairs(quests) do
        local q, ql = item.q, item.qlvl
        local optBlocked = (item.optional and not includeElites)
        if q and ql and not IsQuestCompletedSafe(q) and not IsOnQuestSafe(q) and not optBlocked and MatchesPlayerOnly(item.only) then
            if IsQuestInMode(ql, playerLvl, mode) then
                candidates[#candidates + 1] = item
            end
        end
    end

    local reachable = {}
    local changed = true
    while changed do
        changed = false
        for _, item in ipairs(candidates) do
            local q = item.q
            if not reachable[q] then
                local preOk = true
                if type(item.pre) == "table" and #item.pre > 0 then
                    for _, preId in ipairs(item.pre) do
                        local pid = tonumber(preId)
                        if pid and not (IsQuestCompletedSafe(pid) or IsOnQuestSafe(pid) or reachable[pid]) then
                            preOk = false
                            break
                        end
                    end
                end
                if preOk then
                    reachable[q] = item
                    changed = true
                end
            end
        end
    end
    return reachable
end

local function FormatZonePitch(quests, playerLvl, mode, includeElites)
    local greyMax = GetGreyMaxLevel(playerLvl)
    local reachable = ComputeReachableQuests(quests, playerLvl, mode, includeElites)
    local orangeCount, yellowCount, greenCount, greyCount = 0, 0, 0, 0
    for _, item in pairs(reachable) do
        local ql = item.qlvl
        if ql > (playerLvl + 2) then
            orangeCount = orangeCount + 1
        elseif ql >= (playerLvl - 2) then
            yellowCount = yellowCount + 1
        elseif ql > greyMax then
            greenCount = greenCount + 1
        else
            greyCount = greyCount + 1
        end
    end
    local total = orangeCount + yellowCount + greenCount + greyCount
    local text
    if total > 0 then
        local parts = {}
        if orangeCount > 0 then
            parts[#parts + 1] = orangeCount .. (isSpanish and " naranjas" or " orange")
        end
        if yellowCount > 0 or (orangeCount == 0 and greyCount == 0) then
            parts[#parts + 1] = yellowCount .. (isSpanish and " amarillas" or " yellow")
        end
        if greenCount > 0 or (orangeCount == 0 and greyCount == 0) then
            parts[#parts + 1] = greenCount .. (isSpanish and " verdes" or " green")
        end
        if greyCount > 0 then
            parts[#parts + 1] = greyCount .. (isSpanish and " grises" or " grey")
        end
        if isSpanish then
            text = string.format("%d misiones disponibles para tu nivel %d (%s).", total, playerLvl, table.concat(parts, ", "))
        else
            text = string.format("%d quests available for level %d (%s).", total, playerLvl, table.concat(parts, ", "))
        end
    else
        text = isSpanish
            and ("0 misiones disponibles para nivel " .. playerLvl .. ".")
            or  ("0 quests remaining for level " .. playerLvl .. ".")
    end
    return text, total, yellowCount, greenCount, orangeCount, greyCount
end

-- Capital cities are excluded from becoming standalone leveling zones (their quests are cross-zone breadcrumbs)
local EXCLUDED_CITY_MAPS = {
    [1453] = true, -- Stormwind City
    [1454] = true, -- Orgrimmar
    [1455] = true, -- Ironforge
    [1456] = true, -- Thunder Bluff
    [1457] = true, -- Darnassus
    [1458] = true, -- Undercity
}

local WORK_GOAL_TYPES = {
    kill     = true,
    collect  = true,
    complete = true,
    interact = true,
    talk     = true,
    use      = true,
}

local zoneMeta = {}
local zoneMetaByFacMap = {}
local liveBuilt = false
local isBuildingLive = false

-- Live-Sync Builder: reads Polestar's official leveling guides directly from Polestar.Guides
-- (zero bundled data files, auto-updates whenever Polestar updates its routes!)
local function TryBuildZonesFromPolestar()
    if liveBuilt or isBuildingLive then return liveBuilt end
    if not (Polestar and Polestar.Guides and Polestar.Guides.List and Polestar.Guides.Get) then
        return false
    end

    local okList, headers = pcall(Polestar.Guides.List)
    if not okList or type(headers) ~= "table" or #headers == 0 then
        return false
    end

    -- Collect official Polestar leveling guides (pack == "guides")
    local rawDefs = {}
    for idx, h in ipairs(headers) do
        if h and h.pack == "guides" and (h.category == nil or h.category == "Leveling") then
            local fac = h.faction
            if fac == "Alliance" or fac == "Horde" then
                local okG, def = pcall(Polestar.Guides.Get, h.id)
                if okG and type(def) == "table" then
                    rawDefs[#rawDefs + 1] = {
                        id          = h.id,
                        def         = def,
                        minLevel    = def.minLevel or h.minLevel or 1,
                        origIdx     = idx,
                        wasDeferred = (rawget(def, "steps") == nil and type(rawget(def, "stepsSrc")) == "string"),
                    }
                end
            end
        end
    end

    if #rawDefs == 0 then
        return false
    end

    isBuildingLive = true

    table.sort(rawDefs, function(a, b)
        if a.minLevel ~= b.minLevel then return a.minLevel < b.minLevel end
        return a.origIdx < b.origIdx
    end)

    local levelingGuides = {}
    for _, item in ipairs(rawDefs) do
        local def = item.def
        local steps = nil
        if Polestar.Guides.Steps then
            local okS, resS = pcall(Polestar.Guides.Steps, def)
            if okS and type(resS) == "table" then steps = resS end
        end
        if not steps then
            steps = ResolveSteps(def)
        end
        if type(steps) == "table" and #steps > 0 then
            levelingGuides[#levelingGuides + 1] = {
                id          = item.id,
                def         = def,
                steps       = steps,
                wasDeferred = item.wasDeferred,
            }
        end
    end

    if #levelingGuides == 0 then
        isBuildingLive = false
        return false
    end

    local buckets = {}
    local bucketOrder = {}

    local function GetOrCreateBucket(fac, mapId, fallbackName)
        local key = fac .. ":" .. tostring(mapId)
        local b = buckets[key]
        if not b then
            b = {
                faction         = fac,
                zone            = mapId,
                zoneName        = GetLocalizedZoneName(mapId, fallbackName),
                minLevel        = 99,
                maxLevel        = 0,
                names           = {},
                written         = {},
                mergedGuides    = {},
                allSteps        = {},
                seenQuestAction = {},
                zoneQuests      = {},
                questLevels     = {},
                acceptCount     = 0,
            }
            buckets[key] = b
            bucketOrder[#bucketOrder + 1] = key
        end
        return b
    end

    -- Pre-pass: record each quest's home zone (the non-city map where it is accepted)
    local questHomeMap = {}
    for _, entry in ipairs(levelingGuides) do
        local g = entry.def
        local fac = g.faction
        local guideZone = tonumber(g.zone)
        for _, step in ipairs(entry.steps) do
            if type(step.goals) == "table" then
                for _, goal in ipairs(step.goals) do
                    if goal.t == "accept" and goal.quest then
                        local qId = tonumber(goal.quest)
                        local gm = tonumber(goal.map) or guideZone
                        if qId and gm and gm > 0 and not EXCLUDED_CITY_MAPS[gm] then
                            local qKey = fac .. ":" .. tostring(qId)
                            if not questHomeMap[qKey] then
                                questHomeMap[qKey] = gm
                            end
                        end
                    end
                end
            end
        end
    end

    -- Main extraction pass: clone every goal cleanly so we never mutate Polestar's live tables
    for _, entry in ipairs(levelingGuides) do
        local g = entry.def
        local fac = g.faction
        local guideZone = tonumber(g.zone)

        for _, step in ipairs(entry.steps) do
            if type(step.goals) == "table" and #step.goals > 0 then
                local stepFallbackMap = nil
                for _, goal in ipairs(step.goals) do
                    local gt = goal.t
                    if not (gt and BLOCKED_GOAL_TYPES[gt]) then
                        local gm = tonumber(goal.map)
                        if gm and gm > 0 and not EXCLUDED_CITY_MAPS[gm] then
                            stepFallbackMap = gm
                            break
                        end
                    end
                end
                if not stepFallbackMap and guideZone and guideZone > 0 and not EXCLUDED_CITY_MAPS[guideZone] then
                    stepFallbackMap = guideZone
                end

                local mapOrder = {}
                local goalsByMap = {}
                for _, goal in ipairs(step.goals) do
                    local gt = goal.t
                    local blockedType = (gt and BLOCKED_GOAL_TYPES[gt]) or false
                    if not blockedType then
                        local targetMap = tonumber(goal.map) or stepFallbackMap
                        if gt and WORK_GOAL_TYPES[gt] and goal.quest then
                            local qId = tonumber(goal.quest)
                            local home = qId and questHomeMap[fac .. ":" .. tostring(qId)] or nil
                            if home and SameContinent(home, targetMap) then
                                targetMap = home
                            end
                        end
                        if targetMap and targetMap > 0 and not EXCLUDED_CITY_MAPS[targetMap] then
                            local list = goalsByMap[targetMap]
                            if not list then
                                list = {}
                                goalsByMap[targetMap] = list
                                mapOrder[#mapOrder + 1] = targetMap
                            end
                            list[#list + 1] = goal
                        end
                    end
                end

                for _, targetMap in ipairs(mapOrder) do
                    local fallbackName = (targetMap == guideZone) and g.zoneName or nil
                    local b = GetOrCreateBucket(fac, targetMap, fallbackName)

                    if not b.mergedGuides[g] then
                        b.mergedGuides[g] = true
                        if type(g.names) == "table" then
                            for k, v in pairs(g.names) do
                                if b.names[k] == nil then b.names[k] = v end
                            end
                        end
                        if type(g.written) == "table" then
                            for k, v in pairs(g.written) do
                                if b.written[k] == nil then b.written[k] = v end
                            end
                        end
                    end

                    local cleanGoals = {}
                    for _, goal in ipairs(goalsByMap[targetMap]) do
                        local gt = goal.t
                        local qId = goal.quest and tonumber(goal.quest) or nil
                        local skipPremature = false
                        if qId and gt ~= "accept" then
                            local home = questHomeMap[fac .. ":" .. tostring(qId)]
                            if home == targetMap and not b.seenQuestAction["accept:" .. tostring(qId)] then
                                skipPremature = true
                            end
                        end
                        local dupKey = nil
                        if qId and (gt == "accept" or gt == "turnin") then
                            dupKey = gt .. ":" .. tostring(qId)
                        elseif qId and gt and WORK_GOAL_TYPES[gt] then
                            dupKey = gt .. ":" .. tostring(qId) .. ":" .. tostring(goal.oi or 0) .. ":" .. tostring(goal.npc or goal.item or goal.object or 0)
                        end
                        if not skipPremature and (not dupKey or not b.seenQuestAction[dupKey]) then
                            if dupKey then b.seenQuestAction[dupKey] = true end
                            local ql = goal.qlvl and tonumber(goal.qlvl) or nil
                            if qId and ql then
                                b.questLevels[qId] = ql
                                if ql < b.minLevel then b.minLevel = ql end
                                if ql > b.maxLevel then b.maxLevel = ql end
                            end
                            if gt == "accept" and qId then
                                b.acceptCount = b.acceptCount + 1
                                if ql then
                                    b.zoneQuests[#b.zoneQuests + 1] = {
                                        q        = qId,
                                        qlvl     = ql,
                                        pre      = goal.pre,
                                        only     = goal.only or step.only,
                                        optional = goal.optional == true,
                                    }
                                end
                            end
                            cleanGoals[#cleanGoals + 1] = CloneGoal(goal, false)
                        end
                    end

                    if #cleanGoals > 0 then
                        b.allSteps[#b.allSteps + 1] = {
                            title = step.title,
                            note  = step.note,
                            only  = step.only,
                            goals = cleanGoals,
                        }
                    end
                end
            end
        end

        -- Release deferred Polestar guide steps right away to keep RAM tiny
        if entry.wasDeferred and Polestar.Guides.Release then
            pcall(Polestar.Guides.Release, entry.id)
        end
    end

    -- Register 1 unified, zero-travel guide per (faction, zone)
    local initLvl = (UnitLevel and UnitLevel("player")) or 1
    if not initLvl or initLvl < 1 then initLvl = 1 end
    local initCfg = GetSettings()
    local initSig = tostring(initLvl) .. ":" .. initCfg.mode .. ":" .. tostring(initCfg.elites)

    for _, key in ipairs(bucketOrder) do
        local b = buckets[key]
        if #b.allSteps > 0 and b.acceptCount > 0 then
            local zoneId = b.zone
            local realZoneName = b.zoneName
            local finalMin = (b.minLevel < 99) and math.max(1, b.minLevel - 2) or 1
            local finalMax = (b.maxLevel > 0) and math.min(60, b.maxLevel + 3) or 60
            if finalMin > finalMax then finalMin, finalMax = 1, 60 end

            b.names["zone:" .. tostring(zoneId)] = realZoneName

            local initPitch, initTot, initY, initG, initO, initGr = FormatZonePitch(b.zoneQuests, initLvl, initCfg.mode, initCfg.elites)
            local gId = "magicmagnat-insite/" .. b.faction:lower() .. "/zone-" .. tostring(zoneId)
            local guideDef = {
                id       = gId,
                pack     = "magicmagnat-insite",
                title    = realZoneName,
                pitch    = initPitch,
                faction  = b.faction,
                minLevel = finalMin,
                maxLevel = finalMax,
                category = "Leveling",
                zone     = zoneId,
                zoneName = realZoneName,
                next     = nil,
                author   = "Magic Magnat",
                version  = 1,
                names    = b.names,
                written  = b.written,
                steps    = BuildFilteredSteps(b.allSteps, b.questLevels, initLvl, initCfg.mode, initCfg.elites),
            }

            local ok = RegisterGuide(guideDef)
            if ok then
                local meta = {
                    id           = gId,
                    zone         = zoneId,
                    continent    = GetContinentKey(zoneId),
                    guide        = guideDef,
                    allSteps     = b.allSteps,
                    questLevels  = b.questLevels,
                    zoneName     = realZoneName,
                    faction      = b.faction,
                    minLevel     = finalMin,
                    maxLevel     = finalMax,
                    quests       = b.zoneQuests,
                    lastTotal    = initTot,
                    lastYellow   = initY,
                    lastGreen    = initG,
                    lastOrange   = initO,
                    lastGrey     = initGr,
                    lastBuiltSig = initSig,
                }
                zoneMeta[#zoneMeta + 1] = meta
                zoneMetaByFacMap[b.faction .. ":" .. tostring(zoneId)] = meta
            end
        end
    end

    liveBuilt = (#zoneMeta > 0)
    isBuildingLive = false

    if liveBuilt and Polestar.Fire then
        pcall(Polestar.Fire, "GUIDES_REGISTERED")
    end
    return liveBuilt
end

-- Attempt immediate build (works if Polestar_Guides already loaded before us)
TryBuildZonesFromPolestar()
if Polestar and Polestar.On then
    Polestar.On("GUIDES_REGISTERED", function()
        if not liveBuilt then
            C_Timer.After(0.05, TryBuildZonesFromPolestar)
        end
    end)
end

-- Helper: rebuild a single zone's steps cleanly via Polestar.API.ReplaceSteps
local function RebuildSingleZone(meta, lvl, cfg)
    local replaceSteps = Polestar and Polestar.API and Polestar.API.ReplaceSteps
    if not replaceSteps or not meta then return end
    local newSteps = BuildFilteredSteps(meta.allSteps, meta.questLevels, lvl, cfg.mode, cfg.elites)
    if newSteps and #newSteps > 0 then
        local ok = pcall(replaceSteps, meta.id, newSteps)
        if ok then
            meta.lastBuiltSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites)
        end
    end
end

-- Helper: get ranked list of zones with available quests (always highest -> lowest quest count;
-- optionally groups player's current continent first when `sameContFirst` is enabled)
local function GetRankedZones(myFac, curCont, sameContFirst)
    if sameContFirst == nil then
        sameContFirst = GetSettings().sameContFirst
    end
    local list = {}
    for _, meta in ipairs(zoneMeta) do
        if meta.faction == myFac and (meta.lastTotal or 0) > 0 then
            list[#list + 1] = meta
        end
    end
    table.sort(list, function(a, b)
        if sameContFirst then
            local aSame = (curCont ~= nil and a.continent == curCont)
            local bSame = (curCont ~= nil and b.continent == curCont)
            if aSame ~= bSame then
                return aSame
            end
        end
        if (a.lastTotal or 0) ~= (b.lastTotal or 0) then
            return (a.lastTotal or 0) > (b.lastTotal or 0)
        end
        return a.zoneName < b.zoneName
    end)
    return list
end

-- Helper: format compact color breakdown for chat
local function FormatCountBreakdown(m)
    local parts = {}
    if (m.lastOrange or 0) > 0 then
        parts[#parts + 1] = "|cFFFF8020" .. m.lastOrange .. "|r"
    end
    if (m.lastYellow or 0) > 0 or ((m.lastOrange or 0) == 0 and (m.lastGrey or 0) == 0) then
        parts[#parts + 1] = "|cFFFFFF00" .. (m.lastYellow or 0) .. "|r"
    end
    if (m.lastGreen or 0) > 0 or ((m.lastOrange or 0) == 0 and (m.lastGrey or 0) == 0) then
        parts[#parts + 1] = "|cFF44FF44" .. (m.lastGreen or 0) .. "|r"
    end
    if (m.lastGrey or 0) > 0 then
        parts[#parts + 1] = "|cFF999999" .. m.lastGrey .. "|r"
    end
    return table.concat(parts, " / ")
end

-- Staggered background queue so rebuilding ~38 zones NEVER causes a frame stutter!
local pendingRebuildQueue = {}
local rebuildPumpRunning = false

local function PumpRebuildQueue()
    if #pendingRebuildQueue == 0 then
        rebuildPumpRunning = false
        return
    end
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local cfg = GetSettings()
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites)

    local batch = 0
    while #pendingRebuildQueue > 0 and batch < 5 do
        local meta = table.remove(pendingRebuildQueue, 1)
        if meta and meta.lastBuiltSig ~= curSig then
            RebuildSingleZone(meta, lvl, cfg)
            batch = batch + 1
        end
    end

    if #pendingRebuildQueue > 0 then
        C_Timer.After(0.05, PumpRebuildQueue)
    else
        rebuildPumpRunning = false
    end
end

-- Live refresh: updates live quest counts + smart zero-stutter step rebuild
local function RefreshAllZones(rebuildSteps, forceRebuildAll)
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or nil
    local cfg = GetSettings()
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites)

    local headersById = {}
    if Polestar and Polestar.Guides and Polestar.Guides.List then
        local ok, list = pcall(Polestar.Guides.List)
        if ok and type(list) == "table" then
            for _, h in ipairs(list) do
                if h and h.id then headersById[h.id] = h end
            end
        end
    end

    local openTabs = {}
    if Polestar and Polestar.Engine and Polestar.Engine.TabIds then
        local ok, tabs = pcall(Polestar.Engine.TabIds)
        if ok and type(tabs) == "table" then openTabs = tabs end
    end
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")

    for _, meta in ipairs(zoneMeta) do
        local text, total, yCnt, gCnt, oCnt, grCnt = FormatZonePitch(meta.quests, lvl, cfg.mode, cfg.elites)
        meta.lastTotal = total
        meta.lastYellow = yCnt
        meta.lastGreen = gCnt
        meta.lastOrange = oCnt
        meta.lastGrey = grCnt

        local hdr = headersById[meta.id]
        if hdr then
            hdr.pitch = text
        end

        if rebuildSteps and (not myFac or meta.faction == myFac) then
            if forceRebuildAll or meta.lastBuiltSig ~= curSig then
                -- Open tabs & current map rebuild immediately; rest stagger cleanly (0 stutter!)
                if openTabs[meta.id] or meta.zone == curMap then
                    RebuildSingleZone(meta, lvl, cfg)
                else
                    pendingRebuildQueue[#pendingRebuildQueue + 1] = meta
                end
            end
        end
    end

    if #pendingRebuildQueue > 0 and not rebuildPumpRunning then
        rebuildPumpRunning = true
        C_Timer.After(0.05, PumpRebuildQueue)
    end
end

-- Helper: open a zone's Magic Magnat guide tab in Polestar
local function OpenZoneGuideInPolestar(meta)
    if not meta then return false end
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local cfg = GetSettings()
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites)
    if meta.lastBuiltSig ~= curSig then
        RebuildSingleZone(meta, lvl, cfg)
    end
    if Polestar and Polestar.Engine and Polestar.Engine.OpenTab then
        local ok, res = pcall(Polestar.Engine.OpenTab, meta.id, true, false)
        return ok and res ~= nil
    end
    return false
end

-- Feature #2: Auto-Zone Detection & Optional Auto-Open
local lastNotifiedMap = nil
local function HandleZoneEntered()
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not curMap or curMap == lastNotifiedMap then return end
    lastNotifiedMap = curMap

    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or nil
    if not myFac then return end
    local meta = zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)]
    if not meta then return end

    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local cfg = GetSettings()
    local text, total, yCnt, gCnt, oCnt, grCnt = FormatZonePitch(meta.quests, lvl, cfg.mode, cfg.elites)
    meta.lastTotal, meta.lastYellow, meta.lastGreen, meta.lastOrange, meta.lastGrey = total, yCnt, gCnt, oCnt, grCnt

    if total <= 0 then return end

    if cfg.autoOpen then
        local opened = OpenZoneGuideInPolestar(meta)
        if opened then
            if isSpanish then
                DEFAULT_CHAT_FRAME:AddMessage(string.format(
                    "|cFFFFB020[Magic Magnat]|r Guia abierta automaticamente: |cFFFFFFFF%s|r - |cFFFFD040%d|r misiones (%s).",
                    meta.zoneName, total, FormatCountBreakdown(meta)
                ))
            else
                DEFAULT_CHAT_FRAME:AddMessage(string.format(
                    "|cFFFFB020[Magic Magnat]|r Auto-opened guide: |cFFFFFFFF%s|r - |cFFFFD040%d|r quests (%s).",
                    meta.zoneName, total, FormatCountBreakdown(meta)
                ))
            end
        end
    else
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage(string.format(
                "|cFFFFB020[Magic Magnat]|r Has entrado en |cFFFFFFFF%s|r - |cFFFFD040%d|r misiones disponibles (%s). Escribe |cFF46DCC8/mg|r para abrir el panel.",
                meta.zoneName, total, FormatCountBreakdown(meta)
            ))
        else
            DEFAULT_CHAT_FRAME:AddMessage(string.format(
                "|cFFFFB020[Magic Magnat]|r Entered |cFFFFFFFF%s|r - |cFFFFD040%d|r quests available (%s). Type |cFF46DCC8/mg|r to open the panel.",
                meta.zoneName, total, FormatCountBreakdown(meta)
            ))
        end
    end
end

-- Feature #3: Zone Completion Celebration + Top-3 Same-Continent Next Map Recommender
local function CheckZoneCompletionCelebration()
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or nil
    if not curMap or not myFac then return end
    local meta = zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)]
    if not meta then return end

    local prevTotal = meta.lastTotal or 0
    RefreshAllZones(false)
    local newTotal = meta.lastTotal or 0

    if prevTotal > 0 and newTotal == 0 then
        local curCont = GetContinentKey(curMap)
        local ranked = GetRankedZones(myFac, curCont)
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r |cFF44FF44¡Mapa completado!|r No quedan misiones disponibles en |cFFFFFFFF" .. meta.zoneName .. "|r.")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r |cFF44FF44Zone Completed!|r No more available quests in |cFFFFFFFF" .. meta.zoneName .. "|r.")
        end
        if #ranked > 0 then
            local recs = {}
            for i = 1, math.min(3, #ranked) do
                local r = ranked[i]
                local cTag = FormatContinentTag(r.continent)
                local tagStr = cTag and (" [" .. cTag .. "]") or ""
                recs[#recs + 1] = string.format("|cFFFFFFFF%s|r%s (|cFFFFD040%d|r)", r.zoneName, tagStr, r.lastTotal or 0)
            end
            if isSpanish then
                DEFAULT_CHAT_FRAME:AddMessage("  Mejores siguientes mapas: " .. table.concat(recs, "  |  "))
            else
                DEFAULT_CHAT_FRAME:AddMessage("  Best next maps: " .. table.concat(recs, "  |  "))
            end
        end
    end
end

local evFrame = CreateFrame("Frame")
evFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
evFrame:RegisterEvent("PLAYER_LEVEL_UP")
evFrame:RegisterEvent("QUEST_TURNED_IN")
evFrame:RegisterEvent("QUEST_ACCEPTED")
evFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
evFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(0.5, function()
            if not liveBuilt then TryBuildZonesFromPolestar() end
            RefreshAllZones(true, false)
            local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            if curMap then lastNotifiedMap = curMap end
        end)
    elseif event == "PLAYER_LEVEL_UP" then
        C_Timer.After(0.5, function() RefreshAllZones(true, false) end)
    elseif event == "QUEST_TURNED_IN" then
        C_Timer.After(0.4, CheckZoneCompletionCelebration)
    elseif event == "QUEST_ACCEPTED" then
        -- Refresh live counts immediately; if accepted quest belongs to current zone and was filtered out, rebuild current zone
        local qId = tonumber(arg2) or tonumber(arg1)
        C_Timer.After(0.3, function()
            RefreshAllZones(false)
            if qId then
                local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
                local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or nil
                local meta = (curMap and myFac) and zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)] or nil
                if meta and meta.questLevels[qId] then
                    local lvl = (UnitLevel and UnitLevel("player")) or 1
                    local cfg = GetSettings()
                    if not IsQuestInMode(meta.questLevels[qId], lvl, cfg.mode) then
                        RebuildSingleZone(meta, lvl, cfg)
                    end
                end
            end
        end)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        C_Timer.After(0.6, HandleZoneEntered)
    end
end)

-- Auto-Aim Polestar's 3D arrow to "While you're here..." popups (zero Polestar core edits!)
if Polestar and Polestar.On and Polestar.Engine and Polestar.Engine.GetWhileHere and Polestar.Engine.AimWhileHere then
    local lastAutoAimSig = nil
    local autoAimPending = false
    Polestar.On("WHILE_HERE_CHANGED", function()
        local cfg = GetSettings()
        if not cfg.autoAimHere then
            lastAutoAimSig = nil
            return
        end
        if autoAimPending then return end
        autoAimPending = true
        C_Timer.After(0.05, function()
            autoAimPending = false
            local c = GetSettings()
            if not c.autoAimHere then return end
            local ok, h = pcall(Polestar.Engine.GetWhileHere)
            if not ok or type(h) ~= "table" then
                lastAutoAimSig = nil
                return
            end
            local sig = tostring(h.quest or h.text or "") .. ":" .. tostring(h.kind or "") .. ":" .. tostring(h.step or "") .. ":" .. tostring(h.index or "")
            if sig ~= lastAutoAimSig and not h.aimed then
                lastAutoAimSig = sig
                pcall(Polestar.Engine.AimWhileHere, 1)
            end
        end)
    end)
end

-- Helper: explain why a quest is currently hidden (nil if it IS already shown/reachable!)
local function ExplainHiddenQuest(qId)
    qId = tonumber(qId)
    if not qId or qId <= 0 then return nil end
    if IsQuestCompletedSafe(qId) or IsOnQuestSafe(qId) then return nil end

    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local curMeta = curMap and zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)] or nil
    if not curMeta then return nil end

    local cfg = GetSettings()
    local greyMax = GetGreyMaxLevel(lvl)
    local maxLvlShown = (cfg.mode == "normal") and (lvl + 2) or (lvl + 4)
    local minLvlShown = (cfg.mode == "all") and 1 or (greyMax + 1)

    local foundItem = nil
    for _, item in ipairs(curMeta.quests) do
        if item.q == qId then
            foundItem = item
            break
        end
    end

    if not foundItem then
        -- Quest is not in Polestar's leveling route data for this zone
        return "offroute", isSpanish
            and "Mision secundaria fuera de ruta de Polestar (usa Free Mode si quieres que te la guie)."
            or  "Side quest outside Polestar's leveling route (use Free Mode if you want it routed)."
    end

    if not MatchesPlayerOnly(foundItem.only) then
        return nil
    end

    if foundItem.optional and not cfg.elites then
        return "optional", isSpanish
            and "Oculta por filtro Opt/Elites. Aceptala para anadirla a tu guia o activa Opt/Elites en /mg."
            or  "Hidden by Opt/Elites filter. Accept it to add it to your guide, or enable Opt/Elites in /mg."
    end

    local ql = foundItem.qlvl
    if ql and ql < minLvlShown then
        return "grey", isSpanish
            and ("Oculta por ser Gris (Nv. " .. ql .. "). Aceptala para anadirla o activa Completista en /mg.")
            or  ("Hidden as Grey (Lv. " .. ql .. "). Accept it to add it, or switch to All (+Grey) in /mg.")
    end

    if ql and ql > maxLvlShown then
        local colorLbl = (ql <= (lvl + 4))
            and (isSpanish and "Naranja" or "Orange")
            or  (isSpanish and "Roja" or "Red")
        return "high", isSpanish
            and ("Oculta por nivel alto (" .. colorLbl .. ", Nv. " .. ql .. "). Aceptala o activa +Naranjas en /mg.")
            or  ("Hidden as high-level (" .. colorLbl .. ", Lv. " .. ql .. "). Accept it or switch to +Orange (+4) in /mg.")
    end

    return nil
end

-- Helper: count hidden quests in a zone by reason (for the UI footer hover tooltip)
local function GetZoneHiddenBreakdown(meta)
    if not meta then return nil end
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local cfg = GetSettings()
    local greyMax = GetGreyMaxLevel(lvl)
    local maxLvlShown = (cfg.mode == "normal") and (lvl + 2) or (lvl + 4)
    local minLvlShown = (cfg.mode == "all") and 1 or (greyMax + 1)
    local reachable = ComputeReachableQuests(meta.quests, lvl, cfg.mode, cfg.elites)

    local done, active, avail, opt, pre, grey, high = 0, 0, 0, 0, 0, 0, 0
    for _, item in ipairs(meta.quests) do
        local q, ql = item.q, item.qlvl
        if IsQuestCompletedSafe(q) then
            done = done + 1
        elseif IsOnQuestSafe(q) then
            active = active + 1
        elseif not MatchesPlayerOnly(item.only) then
            -- ignore other class/race
        elseif item.optional and not cfg.elites then
            opt = opt + 1
        elseif ql < minLvlShown then
            grey = grey + 1
        elseif ql > maxLvlShown then
            high = high + 1
        elseif reachable[q] then
            avail = avail + 1
        else
            pre = pre + 1
        end
    end
    return { done = done, active = active, avail = avail, opt = opt, pre = pre, grey = grey, high = high }
end

-- Helper: jump Polestar's active zone guide & 3D arrow straight to a specific quest's step
local function JumpToQuestInCurrentZone(qId, isComplete)
    qId = tonumber(qId)
    if not qId then return false, "invalid" end
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMeta = curMap and zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)] or nil
    if not curMeta then return false, "nozone" end

    OpenZoneGuideInPolestar(curMeta)
    if not (Polestar and Polestar.Engine and Polestar.Engine.GetGuide and Polestar.Engine.Goto) then
        return false, "noapi"
    end
    local ok, g = pcall(Polestar.Engine.GetGuide)
    if not ok or type(g) ~= "table" or type(g.steps) ~= "table" then
        return false, "noguide"
    end

    local turninStep, workStep, anyStep = nil, nil, nil
    for sIdx, step in ipairs(g.steps) do
        if type(step.goals) == "table" then
            for _, goal in ipairs(step.goals) do
                if tonumber(goal.quest) == qId then
                    if not anyStep then anyStep = sIdx end
                    if goal.t == "turnin" and not turninStep then
                        turninStep = sIdx
                    elseif goal.t and WORK_GOAL_TYPES[goal.t] and not workStep then
                        workStep = sIdx
                    end
                end
            end
        end
    end

    local targetStep = isComplete and (turninStep or workStep or anyStep) or (workStep or turninStep or anyStep)
    if not targetStep then
        return false, "notinguide"
    end
    pcall(Polestar.Engine.Goto, targetStep)
    return true, targetStep
end

-- Helper: dynamically explain WHY Polestar is currently on this step (works for any map, any step!)
local function ExplainCurrentStep()
    if not (Polestar and Polestar.Engine and Polestar.Engine.GetGuide and Polestar.Engine.GetStepIndex) then
        return nil
    end
    local okG, g = pcall(Polestar.Engine.GetGuide)
    local okI, stepIdx = pcall(Polestar.Engine.GetStepIndex)
    if not okG or type(g) ~= "table" or not okI or type(stepIdx) ~= "number" or not g.steps or not g.steps[stepIdx] then
        return {
            title = isSpanish and "Sin guia activa" or "No active guide",
            lines = {
                isSpanish
                    and "Abre cualquier mapa desde el Radar de Mapas o pulsa 'Abrir guia actual' para empezar."
                    or  "Open any map from the Map Radar or click 'Open current guide' to get started."
            }
        }
    end

    local step = g.steps[stepIdx]
    local totalSteps = #g.steps
    local guideZoneId = tonumber(g.zone)
    local guideZoneName = GetLocalizedZoneName(guideZoneId, g.zoneName or g.title)
    local wp = nil
    if Polestar.Engine.GetWaypoint then
        local okW, resW = pcall(Polestar.Engine.GetWaypoint)
        if okW and type(resW) == "table" then wp = resW end
    end

    local lines = {}
    local headerTitle = string.format("%s (%d / %d)", guideZoneName, stepIdx, totalSteps)

    -- Detect Zone Completed final banner
    if stepIdx == totalSteps and type(step.goals) == "table" and #step.goals == 1 and step.goals[1].t == "note" then
        lines[#lines + 1] = isSpanish
            and "No quedan mas misiones disponibles en este mapa con tus filtros actuales."
            or  "No more available quests remain in this map under your current filters."
        lines[#lines + 1] = isSpanish
            and "Elige tu siguiente mapa en el Radar de Mapas o activa +Naranjas / Opt-Elites si quieres exprimir mas esta zona."
            or  "Pick your next map in the Map Radar, or enable +Orange / Opt-Elites to unlock more quests here."
        return { title = headerTitle, lines = lines }
    end

    -- Count goal kinds & check cross-border objectives
    local nAccept, nWork, nTurnin = 0, 0, 0
    local crossMapId = nil
    local minQ, maxQ = 99, 0
    local questTitles = {}
    local seenQ = {}

    for _, goal in ipairs(step.goals or {}) do
        local gt = goal.t
        local gm = tonumber(goal.map)
        local ql = tonumber(goal.qlvl)
        if ql then
            if ql < minQ then minQ = ql end
            if ql > maxQ then maxQ = ql end
        end
        if gt == "accept" then
            nAccept = nAccept + 1
        elseif gt == "turnin" then
            nTurnin = nTurnin + 1
        elseif gt and WORK_GOAL_TYPES[gt] then
            nWork = nWork + 1
            if gm and guideZoneId and gm ~= guideZoneId and not crossMapId then
                crossMapId = gm
            end
        end
        if goal.quest and goal.title and not seenQ[goal.quest] and #questTitles < 3 then
            seenQ[goal.quest] = true
            questTitles[#questTitles + 1] = goal.title
        end
    end

    -- 1. Check if Polestar's travel router is currently suggesting a flight/boat shortcut via another zone!
    local wpMap = wp and tonumber(wp.map) or nil
    if wp and (wp.travel or (wpMap and guideZoneId and wpMap ~= guideZoneId and not crossMapId)) then
        local viaName = wpMap and GetLocalizedZoneName(wpMap, nil) or nil
        if isSpanish then
            lines[#lines + 1] = "|cFFFFD040Atajo de viaje de Polestar:|r NO es una mision de otro mapa."
            if viaName and viaName ~= guideZoneName then
                lines[#lines + 1] = string.format(
                    "Polestar calcula que pasar por %s es mas rapido para llegar al siguiente campamento de %s. Si prefieres, puedes ir montado sin salir del mapa.",
                    viaName, guideZoneName
                )
            else
                lines[#lines + 1] = string.format(
                    "Polestar sugiere un atajo rapido para llegar al siguiente punto de %s. Puedes ir montado si prefieres.",
                    guideZoneName
                )
            end
        else
            lines[#lines + 1] = "|cFFFFD040Polestar Travel Shortcut:|r This is NOT a quest in another zone."
            if viaName and viaName ~= guideZoneName then
                lines[#lines + 1] = string.format(
                    "Polestar calculates that traveling via %s is faster to reach the next hub in %s. You can simply ride there inside the zone if you prefer.",
                    viaName, guideZoneName
                )
            else
                lines[#lines + 1] = string.format(
                    "Polestar is suggesting a faster travel shortcut to the next hub in %s. You can ride there on your mount if you prefer.",
                    guideZoneName
                )
            end
        end
    end

    -- 2. Check cross-border work objective (e.g. Hillsbrad quest whose mobs are across the border in Alterac)
    if crossMapId then
        local otherName = GetLocalizedZoneName(crossMapId, nil)
        if isSpanish then
            lines[#lines + 1] = string.format(
                "|cFF46DCC8Objetivo fronterizo:|r esta mision se acepto en %s, pero sus objetivos estan justo cruzando la frontera en %s. Luego volveras a entregarla en %s.",
                guideZoneName, otherName, guideZoneName
            )
        else
            lines[#lines + 1] = string.format(
                "|cFF46DCC8Cross-border objective:|r this quest was accepted in %s, while its mobs/items sit just across the border in %s. You will turn it back in at %s.",
                guideZoneName, otherName, guideZoneName
            )
        end
    end

    -- 3. Summarize what this step is actually doing
    local actions = {}
    if nAccept > 0 then
        actions[#actions + 1] = isSpanish and ("aceptar " .. nAccept) or ("pick up " .. nAccept)
    end
    if nWork > 0 then
        actions[#actions + 1] = isSpanish and ("completar " .. nWork .. " obj.") or ("complete " .. nWork .. " obj.")
    end
    if nTurnin > 0 then
        actions[#actions + 1] = isSpanish and ("entregar " .. nTurnin) or ("turn in " .. nTurnin)
    end
    if #actions > 0 then
        local lvlRange = (minQ <= maxQ) and (minQ == maxQ and (" (Nv. " .. minQ .. ")") or (" (Nv. " .. minQ .. "-" .. maxQ .. ")")) or ""
        if not isSpanish and lvlRange ~= "" then
            lvlRange = lvlRange:gsub("Nv%.", "Lv.")
        end
        lines[#lines + 1] = (isSpanish and "Paso actual: " or "Current step: ") .. table.concat(actions, ", ") .. lvlRange .. "."
    end

    if #questTitles > 0 then
        lines[#lines + 1] = (isSpanish and "Misiones: " or "Quests: ") .. table.concat(questTitles, ", ") .. "."
    end

    -- 4. Helpful reminder when picking up quests in a hub
    if nAccept > 0 and #lines < 4 then
        lines[#lines + 1] = isSpanish
            and "Si ves otros '!' en este campamento, estan ocultos por nivel (Naranja/Gris) o por Opt/Elites. Habla con el NPC para ver el motivo exacto."
            or  "If you see other '!' marks in this hub, they are filtered by level (Orange/Grey) or Opt/Elites. Talk to the NPC to see the exact reason."
    end

    return { title = headerTitle, lines = lines }
end

-- Helper: dynamically explain a SINGLE quest goal row inside Polestar's tracker
local function ExplainGoal(goal)
    if type(goal) ~= "table" then return nil end
    local okG, g = pcall(function() return Polestar and Polestar.Engine and Polestar.Engine.GetGuide and Polestar.Engine.GetGuide() end)
    local guideZoneId = (okG and type(g) == "table") and tonumber(g.zone) or nil
    local guideZoneName = (okG and type(g) == "table") and GetLocalizedZoneName(guideZoneId, g.zoneName or g.title) or ""

    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local greyMax = GetGreyMaxLevel(lvl)

    local qId = goal.quest and tonumber(goal.quest) or nil
    local ql = goal.qlvl and tonumber(goal.qlvl) or nil
    if not ql and qId and guideZoneId then
        local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
        local curMeta = zoneMetaByFacMap[myFac .. ":" .. tostring(guideZoneId)]
        if curMeta and curMeta.questLevels then ql = curMeta.questLevels[qId] end
    end

    local title = goal.title or (qId and ("Quest #" .. tostring(qId))) or (isSpanish and "Objetivo actual" or "Current objective")
    local lines = {}

    -- Difficulty color label
    if ql then
        local diffLbl
        if ql <= greyMax then
            diffLbl = isSpanish and "|cFF888888Gris|r" or "|cFF888888Grey|r"
        elseif ql <= (lvl - 3) then
            diffLbl = isSpanish and "|cFF44FF44Verde|r" or "|cFF44FF44Green|r"
        elseif ql <= (lvl + 2) then
            diffLbl = isSpanish and "|cFFFFFF00Amarilla|r" or "|cFFFFFF00Yellow|r"
        elseif ql <= (lvl + 4) then
            diffLbl = isSpanish and "|cFFFF8020Naranja|r" or "|cFFFF8020Orange|r"
        else
            diffLbl = isSpanish and "|cFFFF4444Roja|r" or "|cFFFF4444Red|r"
        end
        lines[#lines + 1] = string.format(
            isSpanish and "Nivel de mision: |cFFFFFFFF%d|r (%s)" or "Quest level: |cFFFFFFFF%d|r (%s)",
            ql, diffLbl
        )
    end

    -- Exact action explanation
    local gt = goal.t
    local npc = goal.npcName or goal.target or goal.objName
    if gt == "accept" then
        lines[#lines + 1] = isSpanish
            and ("Accion: Aceptar mision" .. (npc and (" con " .. npc) or "") .. " en " .. guideZoneName .. ".")
            or  ("Action: Pick up quest" .. (npc and (" from " .. npc) or "") .. " in " .. guideZoneName .. ".")
    elseif gt == "turnin" then
        lines[#lines + 1] = isSpanish
            and ("Accion: Entregar mision completada" .. (npc and (" a " .. npc) or "") .. ".")
            or  ("Action: Turn in completed quest" .. (npc and (" to " .. npc) or "") .. ".")
    elseif gt == "kill" then
        lines[#lines + 1] = isSpanish
            and ("Accion: Matar objetivo" .. (npc and (" (" .. npc .. ")") or "") .. " para avanzar la mision.")
            or  ("Action: Kill target" .. (npc and (" (" .. npc .. ")") or "") .. " to progress this quest.")
    elseif gt == "collect" then
        local itemN = goal.itemName or npc
        lines[#lines + 1] = isSpanish
            and ("Accion: Recoger objeto" .. (itemN and (" (" .. itemN .. ")") or "") .. ".")
            or  ("Action: Collect item" .. (itemN and (" (" .. itemN .. ")") or "") .. ".")
    elseif gt then
        lines[#lines + 1] = (isSpanish and "Accion: Completar objetivo (" or "Action: Complete objective (") .. tostring(gt) .. ")."
    end

    -- Cross-border objective check
    local gMap = tonumber(goal.map)
    if gMap and guideZoneId and gMap ~= guideZoneId then
        local otherName = GetLocalizedZoneName(gMap, nil)
        if isSpanish then
            lines[#lines + 1] = string.format(
                "|cFF46DCC8Objetivo fronterizo:|r esta mision pertenece a %s, pero este paso se hace justo en %s. Luego volveras a %s.",
                guideZoneName, otherName, guideZoneName
            )
        else
            lines[#lines + 1] = string.format(
                "|cFF46DCC8Cross-border objective:|r this quest belongs to %s, while this step takes place just across the border in %s.",
                guideZoneName, otherName
            )
        end
    end

    -- Active Polestar travel shortcut check
    local wp = nil
    if Polestar and Polestar.Engine and Polestar.Engine.GetWaypoint then
        local okW, resW = pcall(Polestar.Engine.GetWaypoint)
        if okW and type(resW) == "table" then wp = resW end
    end
    local wpMap = wp and tonumber(wp.map) or nil
    if wp and (wp.travel or (wpMap and guideZoneId and wpMap ~= guideZoneId and wpMap ~= gMap)) then
        local viaName = wpMap and GetLocalizedZoneName(wpMap, nil) or nil
        if isSpanish then
            lines[#lines + 1] = "|cFFFFD040Atajo de vuelo de Polestar:|r " .. (viaName
                and ("Polestar sugiere pasar por " .. viaName .. " para llegar antes; puedes ir montado dentro de " .. guideZoneName .. ".")
                or  ("Polestar sugiere un atajo rapido; puedes ir montado si prefieres."))
        else
            lines[#lines + 1] = "|cFFFFD040Polestar Travel Shortcut:|r " .. (viaName
                and ("Polestar suggests flying via " .. viaName .. " to arrive faster; you can simply ride inside " .. guideZoneName .. ".")
                or  ("Polestar suggests a faster travel route; you can ride there if you prefer."))
        end
    end

    -- Chain prerequisite info
    if type(goal.pre) == "table" and #goal.pre > 0 then
        lines[#lines + 1] = isSpanish
            and "Parte de una cadena de misiones (prerrequisito completado)."
            or  "Part of a quest chain (prerequisite completed)."
    end

    -- Optional / Manually adopted note
    if goal.optional then
        lines[#lines + 1] = isSpanish
            and "|cFFBB88FFMision Opcional / Elite.|r"
            or  "|cFFBB88FFOptional / Elite quest.|r"
    elseif qId and ql and IsOnQuestSafe(qId) and not IsQuestInMode(ql, lvl, GetSettings().mode) then
        lines[#lines + 1] = isSpanish
            and "|cFF46DCC8Adoptada automaticamente:|r esta fuera de tu filtro de nivel pero la llevas activa en el registro."
            or  "|cFF46DCC8Auto-adopted:|r outside your level filter, kept active because it is in your Quest Log."
    end

    return { title = title, lines = lines }
end

-- Expose clean internal API to UI.lua
MM.isSpanish = isSpanish
MM.GetSettings = GetSettings
MM.GetContinentKey = GetContinentKey
MM.FormatContinentTag = FormatContinentTag
MM.GetRankedZones = GetRankedZones
MM.RefreshAllZones = RefreshAllZones
MM.OpenZoneGuideInPolestar = OpenZoneGuideInPolestar
MM.ExplainHiddenQuest = ExplainHiddenQuest
MM.GetZoneHiddenBreakdown = GetZoneHiddenBreakdown
MM.JumpToQuestInCurrentZone = JumpToQuestInCurrentZone
MM.ExplainCurrentStep = ExplainCurrentStep
MM.ExplainGoal = ExplainGoal
MM.GetGreyMaxLevel = GetGreyMaxLevel
MM.GetZoneMetaByFacMap = function(fac, mapId)
    return (fac and mapId) and zoneMetaByFacMap[fac .. ":" .. tostring(mapId)] or nil
end

-- Slash commands: `/mg`, `/magnat`, `/insite`
SLASH_MAGICMAGNATINSITE1 = "/mg"
SLASH_MAGICMAGNATINSITE2 = "/magnat"
SLASH_MAGICMAGNATINSITE3 = "/insite"
SLASH_MAGICMAGNATINSITE4 = "/mm"
SlashCmdList["MAGICMAGNATINSITE"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local cmd, arg = msg:match("^(%S+)%s*(.*)$")
    cmd = cmd or ""
    arg = arg or ""

    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local cfg = GetSettings()

    -- Default `/mg` (no args) or `/mg ui`: toggle the visual panel!
    if (cmd == "" or cmd == "ui") and MM.ToggleUI then
        MM.ToggleUI()
        return
    end

    -- `/mg help`
    if cmd == "help" or cmd == "?" then
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat In-Site v1.2]|r Comandos disponibles (alias: |cFF46DCC8/magnat|r):")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg|r - Abre o cierra el panel visual de mapas y opciones")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg list|r - Muestra el ranking de mapas en el chat")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg open|r - Abre en Polestar la guia de tu mapa actual")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg auto|r - Apertura automatica al cambiar de mapa [" .. (cfg.autoOpen and "|cFF44FF44ON|r" or "|cFFFF6666OFF|r") .. "]")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg mode [normal|orange|all]|r - Dificultad: |cFFFFD040" .. cfg.mode .. "|r")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg elites|r - Incluir misiones elite/opcionales [" .. (cfg.elites and "|cFF44FF44ON|r" or "|cFFFF6666OFF|r") .. "]")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg debug|r - Desglose tecnico de tu mapa actual")
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat In-Site v1.2]|r Available commands (alias: |cFF46DCC8/magnat|r):")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg|r - Toggle the visual map radar & options panel")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg list|r - Print ranked maps in chat")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg open|r - Open your current zone's guide in Polestar")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg auto|r - Toggle auto-open guide on zone change [" .. (cfg.autoOpen and "|cFF44FF44ON|r" or "|cFFFF6666OFF|r") .. "]")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg mode [normal|orange|all]|r - Mode: |cFFFFD040" .. cfg.mode .. "|r")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg elites|r - Toggle optional elite/group quests [" .. (cfg.elites and "|cFF44FF44ON|r" or "|cFFFF6666OFF|r") .. "]")
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF46DCC8/mg debug|r - Detailed quest breakdown for your current zone")
        end
        return
    end

    -- `/mg minimap`
    if cmd == "minimap" or cmd == "mini" then
        cfg.hideMinimap = not cfg.hideMinimap
        if MM.UpdateMinimapVisibility then MM.UpdateMinimapVisibility() end
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Boton del minimapa: " .. (cfg.hideMinimap and "|cFFFF6666OCULTO|r (usa /mg para abrir)" or "|cFF44FF44VISIBLE|r"))
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Minimap button: " .. (cfg.hideMinimap and "|cFFFF6666HIDDEN|r (use /mg to open)" or "|cFF44FF44SHOWN|r"))
        end
        return
    end

    -- `/mg why`
    if cmd == "why" or cmd == "porque" then
        local info = ExplainCurrentStep()
        if info then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat ?]|r |cFFFFFFFF" .. info.title .. "|r")
            for _, ln in ipairs(info.lines) do
                DEFAULT_CHAT_FRAME:AddMessage("  " .. ln)
            end
        end
        return
    end

    -- `/mm open`
    if cmd == "open" then
        local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local meta = curMap and zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)] or nil
        if not meta then
            DEFAULT_CHAT_FRAME:AddMessage(isSpanish
                and "|cFFFFB020[Magic Magnat]|r No hay guía In-Site para tu mapa actual."
                or  "|cFFFFB020[Magic Magnat]|r No In-Site guide for your current map.")
            return
        end
        local opened = OpenZoneGuideInPolestar(meta)
        if opened then
            DEFAULT_CHAT_FRAME:AddMessage((isSpanish and "|cFFFFB020[Magic Magnat]|r Guía abierta: |cFFFFFFFF" or "|cFFFFB020[Magic Magnat]|r Opened guide: |cFFFFFFFF") .. meta.zoneName .. "|r")
        else
            DEFAULT_CHAT_FRAME:AddMessage(isSpanish
                and "|cFFFFB020[Magic Magnat]|r No se pudo abrir la pestaña (cierra alguna pestaña abierta en Polestar si tienes el máximo)."
                or  "|cFFFFB020[Magic Magnat]|r Could not open tab (close an existing Polestar tab if at max tabs).")
        end
        return
    end

    -- `/mm auto`
    if cmd == "auto" then
        cfg.autoOpen = not cfg.autoOpen
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Apertura automática al cambiar de mapa: " .. (cfg.autoOpen and "|cFF44FF44ACTIVADA|r" or "|cFFFF6666DESACTIVADA|r"))
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Auto-open guide on zone change: " .. (cfg.autoOpen and "|cFF44FF44ON|r" or "|cFFFF6666OFF|r"))
        end
        return
    end

    -- `/mm mode [normal|orange|all]`
    if cmd == "mode" then
        local nextMode
        if arg == "normal" or arg == "orange" or arg == "all" then
            nextMode = arg
        else
            nextMode = (cfg.mode == "normal" and "orange") or (cfg.mode == "orange" and "all") or "normal"
        end
        cfg.mode = nextMode
        RefreshAllZones(true, true)
        local desc
        if isSpanish then
            desc = (nextMode == "normal" and "Normal (Verdes + Amarillas)")
                or (nextMode == "orange" and "Desafío (Verdes + Amarillas + Naranjas)")
                or "Completista (Grises + Verdes + Amarillas + Naranjas)"
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Modo de dificultad cambiado a: |cFFFFD040" .. desc .. "|r")
        else
            desc = (nextMode == "normal" and "Normal (Green + Yellow)")
                or (nextMode == "orange" and "Challenge (Green + Yellow + Orange)")
                or "Completionist (Grey + Green + Yellow + Orange)"
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Difficulty mode set to: |cFFFFD040" .. desc .. "|r")
        end
        return
    end

    -- `/mm elites`
    if cmd == "elites" or cmd == "elite" then
        cfg.elites = not cfg.elites
        RefreshAllZones(true, true)
        if isSpanish then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Misiones élite/opcionales: " .. (cfg.elites and "|cFF44FF44INCLUIDAS|r" or "|cFFFF6666OCULTAS|r"))
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Optional elite/group quests: " .. (cfg.elites and "|cFF44FF44INCLUDED|r" or "|cFFFF6666HIDDEN|r"))
        end
        return
    end

    -- `/mm debug`
    if cmd == "debug" then
        local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        local found = curMap and zoneMetaByFacMap[myFac .. ":" .. tostring(curMap)] or nil
        if not found then
            DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat Debug]|r No guide for current mapID=" .. tostring(curMap) .. " (" .. myFac .. ").")
            return
        end
        local greyMax = GetGreyMaxLevel(lvl)
        local maxLvlShown = (cfg.mode == "normal") and (lvl + 2) or (lvl + 4)
        local minLvlShown = (cfg.mode == "all") and 1 or (greyMax + 1)
        local reachable = ComputeReachableQuests(found.quests, lvl, cfg.mode, cfg.elites)
        local doneCnt, activeCnt = 0, 0
        local availList, optList, preBlockedList, greyList, highList = {}, {}, {}, {}, {}
        for _, item in ipairs(found.quests) do
            local q, ql = item.q, item.qlvl
            if IsQuestCompletedSafe(q) then
                doneCnt = doneCnt + 1
            elseif IsOnQuestSafe(q) then
                activeCnt = activeCnt + 1
            elseif not MatchesPlayerOnly(item.only) then
                -- other class/race
            elseif item.optional and not cfg.elites then
                optList[#optList + 1] = q .. "(L" .. ql .. ")"
            elseif ql < minLvlShown then
                greyList[#greyList + 1] = q .. "(L" .. ql .. ")"
            elseif ql > maxLvlShown then
                highList[#highList + 1] = q .. "(L" .. ql .. ")"
            elseif reachable[q] then
                availList[#availList + 1] = q .. "(L" .. ql .. ")"
            else
                preBlockedList[#preBlockedList + 1] = q .. "(L" .. ql .. ")"
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Magic Magnat Debug]|r %s (map %d, %s) | Lv %d | Mode=%s | Elites=%s | Shown=%d..%d | Total=%d",
            found.zoneName, found.zone, tostring(found.continent or "?"), lvl, cfg.mode, tostring(cfg.elites), minLvlShown, maxLvlShown, #found.quests
        ))
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "  Done: %d | Active: %d | |cFF44FF44Avail: %d|r | |cFFBB88FFOpt/Elite: %d|r | |cFFFFAA00Missing Pre: %d|r | |cFF888888Grey: %d|r | |cFFFF6600High: %d|r",
            doneCnt, activeCnt, #availList, #optList, #preBlockedList, #greyList, #highList
        ))
        if #availList > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF44FF44Avail:|r " .. table.concat(availList, ", "))
        end
        if #optList > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFFBB88FFOpt/Elite:|r " .. table.concat(optList, ", "))
        end
        if #preBlockedList > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFFFFAA00Missing Pre:|r " .. table.concat(preBlockedList, ", "))
        end
        if #greyList > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFF888888Grey:|r " .. table.concat(greyList, ", "))
        end
        if #highList > 0 then
            DEFAULT_CHAT_FRAME:AddMessage("  |cFFFF6600High:|r " .. table.concat(highList, ", "))
        end
        return
    end

    -- Default `/mm`: Ranked maps with same-continent priority + continent tags
    RefreshAllZones(false)
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local curCont = GetContinentKey(curMap)
    local list = GetRankedZones(myFac, curCont)

    local modeLabel = (cfg.mode == "normal" and (isSpanish and "Normal" or "Normal"))
        or (cfg.mode == "orange" and (isSpanish and "+Naranjas" or "+Orange"))
        or (isSpanish and "Completista" or "All")
    local eliteTag = cfg.elites and (isSpanish and " +Élites" or " +Elites") or ""

    if isSpanish then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Magic Magnat In-Site]|r Mapas disponibles (Nv. %d | %s%s) - |cFFFFD040*|r = tu continente  |cFF9AA4B2(/mg help)|r:",
            lvl, modeLabel, eliteTag
        ))
    else
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Magic Magnat In-Site]|r Available maps (Lv. %d | %s%s) - |cFFFFD040*|r = your continent  |cFF9AA4B2(/mg help)|r:",
            lvl, modeLabel, eliteTag
        ))
    end
    if #list == 0 then
        DEFAULT_CHAT_FRAME:AddMessage("  (0)")
        return
    end
    for _, m in ipairs(list) do
        local isSame = (curCont ~= nil and m.continent == curCont)
        local star = isSame and "|cFFFFD040* |r" or "  "
        local cTag = FormatContinentTag(m.continent)
        local cStr = cTag and ("|cFF46DCC8[" .. cTag .. "]|r ") or ""
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "%s%s|cFFFFFFFF%s|r - |cFFFFD040%d|r %s (%s)  |cFF9AA4B2[%s %d-%d]|r",
            star,
            cStr,
            m.zoneName,
            m.lastTotal or 0,
            isSpanish and "misiones" or "quests",
            FormatCountBreakdown(m),
            isSpanish and "Nv." or "Lv.",
            m.minLevel,
            m.maxLevel
        ))
    end
end
