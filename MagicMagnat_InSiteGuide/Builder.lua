-- =============================================================================
-- Magic Magnat In-Site Guide // Builder v1.5.1 (Live Sync + Map Click-to-Focus)
-- Reads Polestar's official leveling guides LIVE at runtime (~32 KB addon,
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
    if type(MagicMagnatDB.safeMobs) ~= "boolean" then
        MagicMagnatDB.safeMobs = true
    end
    if type(MagicMagnatDB.nav3D) ~= "boolean" then
        MagicMagnatDB.nav3D = false
    end
    if type(MagicMagnatDB.hidePolestarArrow) ~= "boolean" then
        MagicMagnatDB.hidePolestarArrow = false
    end
    if type(MagicMagnatDB.hideBlizzTracker) ~= "boolean" then
        MagicMagnatDB.hideBlizzTracker = false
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

-- Filter multi-spot spawn lists (`spotsPacked`: "x,y,z,r,n,alt,lvl;...") so Polestar's
-- arrow and "While you're here" never send a player into high-level or unsafe alternative
-- spawn zones when mobs of their level exist elsewhere on the same map (e.g. STV q=605).
local function FilterSpotsByLevel(packedStr, playerLvl, mode)
    if type(packedStr) ~= "string" or not packedStr:find(";", 1, true) then
        return packedStr, nil, nil
    end
    local maxMobLvl = (mode == "normal") and (playerLvl + 2) or (playerLvl + 4)
    local kept = {}
    local firstX, firstY = nil, nil

    for spot in packedStr:gmatch("[^;]+") do
        -- Parse up to 7 comma-separated fields: x,y,z,r,n,alt,lvl
        local fields = {}
        local startPos = 1
        while true do
            local comma = spot:find(",", startPos, true)
            if comma then
                fields[#fields + 1] = spot:sub(startPos, comma - 1)
                startPos = comma + 1
            else
                fields[#fields + 1] = spot:sub(startPos)
                break
            end
        end
        local isAlt = (fields[6] == "1")
        local mobLvl = (fields[7] and fields[7] ~= "") and tonumber(fields[7]) or nil

        -- Keep:
        --  * Any primary spot (not alt) whose mob level is unknown or <= maxMobLvl
        --  * Any alt spot whose mob level is explicitly known AND <= maxMobLvl
        -- Drop:
        --  * Any spot with mobLvl > maxMobLvl
        --  * Any alt spot with unknown mobLvl (often higher-level fallback zones like STV lvl 40 crocs/basilisks)
        local isSafe = false
        if not isAlt then
            if not mobLvl or mobLvl <= maxMobLvl then
                isSafe = true
            end
        else
            if mobLvl and mobLvl <= maxMobLvl then
                isSafe = true
            end
        end

        if isSafe then
            kept[#kept + 1] = spot
            if not firstX then
                firstX = tonumber(fields[1])
                firstY = tonumber(fields[2])
            end
        end
    end

    -- Safety fallback: never strip a quest down to 0 spots
    if #kept == 0 then
        return packedStr, nil, nil
    end
    return table.concat(kept, ";"), firstX, firstY
end

local function CloneGoal(goal, includeElites, playerLvl, mode, safeMobs, onQuest)
    local copy = {}
    for k, v in pairs(goal) do
        copy[k] = v
    end
    -- When player explicitly enables Elite/Optional quests OR already has the quest in their log,
    -- clear `optional` and `group` (except `near` warnings) so Polestar never skips its kill/collect
    -- step and sends the player to an incomplete turn-in.
    if (includeElites or onQuest) and copy.optional then
        copy.optional = nil
    end
    if (includeElites or onQuest) and type(copy.group) == "table" and not copy.group.near then
        copy.group = nil
    end
    -- Level-aware spawn-spot filter (only on our cloned copy; zero Polestar core changes!)
    if safeMobs and playerLvl and type(copy.spotsPacked) == "string" then
        local newPacked, fx, fy = FilterSpotsByLevel(copy.spotsPacked, playerLvl, mode or "normal")
        if newPacked and newPacked ~= copy.spotsPacked then
            copy.spotsPacked = newPacked
            copy.spots = nil -- ensure Polestar unpacks the filtered spotsPacked cleanly
            if fx and fy then
                copy.x = fx
                copy.y = fy
            end
        end
    end
    return copy
end

local function IsGroupEliteStep(step)
    if type(step) ~= "table" then return false end
    if type(step.when) == "table" then
        for _, cond in ipairs(step.when) do
            if type(cond) == "table" and (cond.k == "group" or cond.k == "elite") then
                return true
            end
        end
    end
    return false
end

-- Helper: true ONLY when a goal is genuinely optional or a group/elite quest.
-- Note: `goal.group.near == true` is just a proximity warning ("elite patrolling nearby")
-- on a normal solo quest (e.g. Foreman's Plight in Riverglades), NOT a group quest!
local function IsGoalOptionalOrElite(goal)
    if type(goal) ~= "table" then return false end
    if goal.optional == true then return true end
    if type(goal.group) == "table" and not goal.group.near then
        return true
    end
    return false
end

-- Build live filtered steps according to active difficulty mode + elites toggle + safeMobs toggle
-- Always preserves active quests in the player's log, keeps all steps of a quest consistent
-- (never keeping accept/turnin while hiding its collect/kill objective), and drops orphaned
-- non-quest goals when every quest in a step was filtered out.
local function BuildFilteredSteps(allSteps, questLevels, playerLvl, mode, includeElites, safeMobs)
    -- Pass 1: determine which quests are genuinely optional/elite as a whole
    local eliteQuests = {}
    if not includeElites then
        for _, step in ipairs(allSteps) do
            if type(step.goals) == "table" then
                for _, goal in ipairs(step.goals) do
                    local qId = goal.quest and tonumber(goal.quest) or nil
                    if qId and IsGoalOptionalOrElite(goal) then
                        eliteQuests[qId] = true
                    end
                end
            end
        end
    end

    -- Pass 2: build filtered steps consistently
    local filtered = {}
    for _, step in ipairs(allSteps) do
        local hadQuestGoals = false
        local keptQuestGoals = 0
        local keptGoals = {}

        for _, goal in ipairs(step.goals) do
            local qId = goal.quest and tonumber(goal.quest) or nil
            local isOptOrElite = IsGoalOptionalOrElite(goal) or (qId and eliteQuests[qId] == true)
            if not qId then
                if not isOptOrElite or includeElites then
                    keptGoals[#keptGoals + 1] = CloneGoal(goal, includeElites, playerLvl, mode, safeMobs)
                end
            else
                hadQuestGoals = true
                local ql = (goal.qlvl and tonumber(goal.qlvl)) or questLevels[qId]
                local onQuest = IsOnQuestSafe(qId)
                local eliteAllowed = (not isOptOrElite) or includeElites or onQuest
                if eliteAllowed and (onQuest or IsQuestInMode(ql, playerLvl, mode)) then
                    keptQuestGoals = keptQuestGoals + 1
                    keptGoals[#keptGoals + 1] = CloneGoal(goal, includeElites, playerLvl, mode, safeMobs, onQuest)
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

    -- Pass 2: Annotate pre-farm collect steps & build a smart End-of-Zone summary
    local acceptedSeen = {}
    local turnedInInFiltered = {}
    local allZoneQuests = {}

    for _, st in ipairs(filtered) do
        for _, g in ipairs(st.goals) do
            local qId = g.quest and tonumber(g.quest) or nil
            if qId then
                allZoneQuests[qId] = g.title or allZoneQuests[qId] or ("#" .. tostring(qId))
                if g.t == "turnin" then
                    turnedInInFiltered[qId] = true
                end
            end
        end
    end

    local preFarmSeen = {}
    local preFarmList = {}
    local PREFARM_NOTE = isSpanish
        and "|cFFFFD040[Pre-farmeo]|r Guarda estos objetos en tus bolsas: la misión se acepta/entrega más adelante."
        or  "|cFFFFD040[Pre-farm]|r Keep these items in your bags — the quest is accepted/turned in later."

    for _, st in ipairs(filtered) do
        local stepHasPreFarm = false
        for _, g in ipairs(st.goals) do
            local qId = g.quest and tonumber(g.quest) or nil
            if g.t == "accept" and qId then
                acceptedSeen[qId] = true
            elseif g.t == "collect" then
                local isPreFarm = (not qId) or (not acceptedSeen[qId] and not IsOnQuestSafe(qId)) or (not turnedInInFiltered[qId])
                if isPreFarm then
                    stepHasPreFarm = true
                    if type(g.note) == "string" and g.note ~= "" then
                        if not g.note:find("Pre%-farm", 1) then
                            g.note = g.note .. " — " .. PREFARM_NOTE
                        end
                    else
                        g.note = PREFARM_NOTE
                    end
                    local label = (type(g.itemName) == "string" and g.itemName ~= "" and g.itemName)
                        or (type(g.text) == "string" and g.text ~= "" and g.text)
                        or (type(st.title) == "string" and st.title ~= "" and st.title)
                    if label and not preFarmSeen[label] then
                        preFarmSeen[label] = true
                        if #preFarmList < 5 then
                            preFarmList[#preFarmList + 1] = label
                        end
                    end
                end
            end
        end
        if stepHasPreFarm then
            if type(st.note) == "string" and st.note ~= "" then
                if not st.note:find("Pre%-farm", 1) then
                    st.note = st.note .. "\n" .. PREFARM_NOTE
                end
            else
                st.note = PREFARM_NOTE
            end
        end
    end

    -- Check for any completed active quests from this zone that haven't been turned in yet
    local readyTurnIns = {}
    for qId, qTitle in pairs(allZoneQuests) do
        if IsOnQuestSafe(qId) then
            local isComp = (C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(qId))
                or (IsQuestComplete and IsQuestComplete(qId))
            if isComp and #readyTurnIns < 5 then
                readyTurnIns[#readyTurnIns + 1] = qTitle
            end
        end
    end

    local endGoals = {
        { t = "note", text = END_NOTE },
    }
    local endNoteFull = END_NOTE

    if #readyTurnIns > 0 then
        local readyLine = (isSpanish
            and "|cFF44FF44Misiones completadas pendientes de entregar:|r "
            or  "|cFF44FF44Completed quests still ready to turn in:|r ") .. table.concat(readyTurnIns, ", ")
        endGoals[#endGoals + 1] = { t = "note", text = readyLine }
        endNoteFull = readyLine .. "\n" .. endNoteFull
    end

    if #preFarmList > 0 then
        local pfLine = (isSpanish
            and "|cFFFFD040Objetos pre-farmeados (¡no los tires ni vendas!):|r "
            or  "|cFFFFD040Pre-farmed quest items (keep in your bags!):|r ") .. table.concat(preFarmList, ", ")
        endGoals[#endGoals + 1] = { t = "note", text = pfLine }
        endNoteFull = pfLine .. "\n" .. endNoteFull
    end

    -- Always append clean Zone-Completed finish banner (no cross-zone redirect!)
    filtered[#filtered + 1] = {
        title = END_TITLE,
        note  = endNoteFull,
        goals = endGoals,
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
                            local isOptOrElite = IsGoalOptionalOrElite(goal) or IsGroupEliteStep(step)
                            if gt == "accept" and qId then
                                b.acceptCount = b.acceptCount + 1
                                if ql then
                                    b.zoneQuests[#b.zoneQuests + 1] = {
                                        q        = qId,
                                        qlvl     = ql,
                                        pre      = goal.pre,
                                        only     = goal.only or step.only,
                                        optional = isOptOrElite,
                                    }
                                end
                            end
                            local cg = CloneGoal(goal, false)
                            if isOptOrElite then
                                cg.optional = true
                            end
                            cleanGoals[#cleanGoals + 1] = cg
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
    local initSig = tostring(initLvl) .. ":" .. initCfg.mode .. ":" .. tostring(initCfg.elites) .. ":" .. tostring(initCfg.safeMobs)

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
                steps    = BuildFilteredSteps(b.allSteps, b.questLevels, initLvl, initCfg.mode, initCfg.elites, initCfg.safeMobs),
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
    local newSteps = BuildFilteredSteps(meta.allSteps, meta.questLevels, lvl, cfg.mode, cfg.elites, cfg.safeMobs)
    if newSteps and #newSteps > 0 then
        local ok = pcall(replaceSteps, meta.id, newSteps)
        if ok then
            meta.lastBuiltSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites) .. ":" .. tostring(cfg.safeMobs)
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
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites) .. ":" .. tostring(cfg.safeMobs)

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
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites) .. ":" .. tostring(cfg.safeMobs)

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
    local curSig = tostring(lvl) .. ":" .. cfg.mode .. ":" .. tostring(cfg.elites) .. ":" .. tostring(cfg.safeMobs)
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
                    local wasOpt = false
                    if not cfg.elites and type(meta.quests) == "table" then
                        for _, item in ipairs(meta.quests) do
                            if item.q == qId and item.optional then
                                wasOpt = true
                                break
                            end
                        end
                    end
                    if wasOpt or not IsQuestInMode(meta.questLevels[qId], lvl, cfg.mode) then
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

-- Helper: list Auction House buyable quest items ONLY for quests that Magic Magnat
-- actually plans for this character under current filters (active + available now),
-- subtracting items already owned in bags/bank.
local function GetZoneAuctionBuys(meta)
    if not meta or type(meta.quests) ~= "table" or type(meta.allSteps) ~= "table" then return {} end
    local AB = Polestar and Polestar.AuctionBuys
    local Q  = Polestar and Polestar.QuestDB
    if not (AB and AB.Judge and Q and Q.IsLoaded and Q.IsLoaded()) then return {} end
    if Polestar.Materials and Polestar.Materials.SelfFound and Polestar.Materials.SelfFound() then
        return {}
    end

    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local cfg = GetSettings()
    local greyMax = GetGreyMaxLevel(lvl)
    local maxLvlShown = (cfg.mode == "normal") and (lvl + 2) or (lvl + 4)
    local minLvlShown = (cfg.mode == "all") and 1 or (greyMax + 1)
    local reachable = ComputeReachableQuests(meta.quests, lvl, cfg.mode, cfg.elites)

    -- 1. Build exact set of quests Magic Magnat plans for the player right now
    local plannedQuests = {}
    for _, item in ipairs(meta.quests) do
        local q, ql = item.q, item.qlvl
        if q and not IsQuestCompletedSafe(q) then
            if IsOnQuestSafe(q) then
                plannedQuests[q] = true
            elseif MatchesPlayerOnly(item.only)
                and (not item.optional or cfg.elites)
                and ql >= minLvlShown and ql <= maxLvlShown
                and reachable[q]
            then
                plannedQuests[q] = true
            end
        end
    end
    if not next(plannedQuests) then return {} end

    -- 2. Collect vendor-bought items in this zone so they are never suggested for AH
    local buys = {}
    for _, step in ipairs(meta.allSteps) do
        if type(step.goals) == "table" then
            for _, g in ipairs(step.goals) do
                if g.t == "buy" and type(g.item) == "number" then
                    buys[g.item] = true
                end
            end
        end
    end

    local objCache = {}
    local function getQuestObj(q)
        local o = objCache[q]
        if o == nil then
            local rec = Q.QuestRecord and Q.QuestRecord(q)
            o = (rec and Q.F and Q.F.OBJ and type(rec[Q.F.OBJ]) == "table") and rec[Q.F.OBJ] or false
            objCache[q] = o
        end
        return o
    end

    local function findPlannedQuestForItem(startIdx, itemId)
        local lastIdx = math.min(#meta.allSteps, startIdx + 40)
        for t = startIdx, lastIdx do
            local gs = meta.allSteps[t] and meta.allSteps[t].goals
            if type(gs) == "table" then
                for _, g in ipairs(gs) do
                    local q = tonumber(g.quest)
                    if q and plannedQuests[q] then
                        local obj = getQuestObj(q)
                        if obj then
                            for k = 1, #obj, 3 do
                                if obj[k] == 2 and obj[k + 1] == itemId then
                                    return q
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil
    end

    -- 3. Gather item needs strictly from planned quests
    local wants, order = {}, {}
    local function addWant(itemId, q, count, goal)
        if type(itemId) ~= "number" or not q or not plannedQuests[q] then return end
        if Q.HandsOver and Q.HandsOver(q, itemId) then return end
        count = tonumber(count) or 1
        if count < 1 then count = 1 end
        local w = wants[itemId]
        if not w then
            w = { quests = {}, goal = nil, itemName = nil }
            wants[itemId] = w
            order[#order + 1] = itemId
        end
        if not w.quests[q] or count > w.quests[q] then
            w.quests[q] = count
        end
        if goal and not w.goal then
            w.goal = goal
        end
        if goal and goal.itemName and not w.itemName then
            w.itemName = goal.itemName
        end
    end

    for sIdx, step in ipairs(meta.allSteps) do
        if type(step.goals) == "table" then
            for _, g in ipairs(step.goals) do
                local t = g.t
                if t == "collect" and type(g.item) == "number" then
                    local q = tonumber(g.quest) or findPlannedQuestForItem(sIdx, g.item)
                    if q and plannedQuests[q] then
                        addWant(g.item, q, g.count or 1, g)
                    end
                elseif (t == "complete" or t == "turnin") and g.quest then
                    local q = tonumber(g.quest)
                    if q and plannedQuests[q] then
                        local obj = getQuestObj(q)
                        if obj then
                            for k = 1, #obj, 3 do
                                if obj[k] == 2 and type(obj[k + 1]) == "number" then
                                    addWant(obj[k + 1], q, obj[k + 2] or 1, nil)
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 4. Judge each item via Polestar's AH rules and subtract bags + bank
    local results = {}
    for _, itemId in ipairs(order) do
        local w = wants[itemId]
        local totalNeed = 0
        for _, cnt in pairs(w.quests) do
            totalNeed = totalNeed + cnt
        end
        local have = 0
        if C_Item and C_Item.GetItemCount then
            have = C_Item.GetItemCount(itemId, true) or 0
        elseif GetItemCount then
            have = GetItemCount(itemId, true) or 0
        end
        local short = totalNeed - have
        if short > 0 then
            local ok, why, kills = pcall(AB.Judge, itemId, totalNeed, w.goal, buys)
            if ok and why then
                local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemId))
                    or (GetItemInfo and GetItemInfo(itemId))
                    or w.itemName
                if not name and Q.ItemRecord then
                    local rec = Q.ItemRecord(itemId)
                    if rec and rec[1] then name = rec[1] end
                end
                results[#results + 1] = {
                    item  = itemId,
                    name  = name or ("Item #" .. itemId),
                    short = short,
                    have  = have,
                    need  = totalNeed,
                    why   = why,
                    kills = kills,
                }
            end
        end
    end

    return results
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

-- =============================================================================
-- Native 3D Navigation Sync (Blizzard showInGameNavigation + C_SuperTrack)
-- Automatically super-tracks the active step's QuestID (3D elevation + moving
-- mobs) or places a native UserWaypoint for non-quest / accept / vendor steps.
-- =============================================================================
local lastNav3DSig = nil

local function ClearAutoWaypoint()
    if C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() and C_Map.ClearUserWaypoint then
        pcall(C_Map.ClearUserWaypoint)
    end
end

local function SetPolestarArrowHidden(hide)
    local arrow = _G.PolestarNavArrow
    if not arrow then return end
    if not arrow._mmNav3DHooked then
        arrow._mmNav3DHooked = true
        arrow:HookScript("OnShow", function(self)
            if MagicMagnatDB and MagicMagnatDB.hidePolestarArrow then
                self:Hide()
                self:SetAlpha(0)
            end
        end)
    end
    if hide then
        arrow:SetAlpha(0)
        arrow:Hide()
    else
        arrow:SetAlpha(1)
        arrow:Show()
    end
end

local function ApplyHideArrow()
    local cfg = GetSettings()
    SetPolestarArrowHidden(cfg.hidePolestarArrow and true or false)
end

-- Optional standalone Blizzard Quest Tracker hider (zero Polestar core edits, combat-safe)
local mmTrackerHooked = {}
local mmTrackerFaded = {}
local mmTrackerManaged = false
local mmTrackerPendingShow = false

local function IsAddonLoadedSafe(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        return ok and loaded == true
    elseif IsAddOnLoaded then
        local ok, loaded = pcall(IsAddOnLoaded, name)
        return ok and loaded == true
    end
    return false
end

local KNOWN_TRACKER_ADDONS = {
    { addon = "!KalielsTracker",    label = "Kaliel's Tracker" },
    { addon = "KalielsTracker",     label = "Kaliel's Tracker" },
    { addon = "MonkeyQuest",        label = "MonkeyQuest" },
    { addon = "SorhaQuestLog",      label = "Sorha Quest Log" },
    { addon = "ButterQuestTracker", label = "Butter Quest Tracker" },
}

-- Detects if Polestar or another quest-tracker addon is already managing Blizzard's tracker
local function GetBlizzTrackerConflict()
    if type(PolestarDB) == "table" and type(PolestarDB.settings) == "table"
        and type(PolestarDB.settings.qol) == "table" and PolestarDB.settings.qol.hideQuestTracker == true then
        return "Polestar",
            "Polestar ya tiene activada la opcion 'Ocultar el rastreador de misiones del juego' (Calidad de vida -> Juego).",
            "Polestar already has 'Hide the game's quest tracker' enabled (Quality of Life -> Game)."
    end

    if IsAddonLoadedSafe("Questie") and type(_G.Questie) == "table"
        and type(_G.Questie.db) == "table" and type(_G.Questie.db.profile) == "table"
        and _G.Questie.db.profile.trackerEnabled == true then
        return "Questie",
            "El rastreador de Questie esta activo y sustituye al de Blizzard.",
            "Questie's tracker is enabled and replaces Blizzard's tracker."
    end

    for _, entry in ipairs(KNOWN_TRACKER_ADDONS) do
        if IsAddonLoadedSafe(entry.addon) then
            return entry.label,
                entry.label .. " esta activo y gestiona actualmente el rastreador de misiones.",
                entry.label .. " is enabled and currently manages the quest tracker."
        end
    end

    return nil
end

local function GetBlizzTrackerFrames()
    local list = {}
    if _G.ObjectiveTrackerFrame then
        list[#list + 1] = _G.ObjectiveTrackerFrame
    end
    if _G.QuestWatchFrame and _G.QuestWatchFrame ~= _G.ObjectiveTrackerFrame then
        list[#list + 1] = _G.QuestWatchFrame
    end
    return list
end

local function RestoreTrackerAlpha(f)
    if mmTrackerFaded[f] ~= nil then
        f:SetAlpha(mmTrackerFaded[f])
        mmTrackerFaded[f] = nil
    end
end

local function HideTrackerFrameNow(f)
    if not f or not f:IsShown() then return end
    local inCombat = InCombatLockdown and InCombatLockdown()
    if inCombat and f.IsProtected and f:IsProtected() then
        if mmTrackerFaded[f] == nil then
            mmTrackerFaded[f] = f:GetAlpha()
        end
        f:SetAlpha(0)
    else
        f:Hide()
        RestoreTrackerAlpha(f)
    end
end

local function ApplyHideBlizzTracker(showRequested)
    if GetBlizzTrackerConflict() then
        return
    end
    local cfg = GetSettings()
    local hide = cfg.hideBlizzTracker and true or false
    if not hide and not mmTrackerManaged then
        return
    end
    local inCombat = InCombatLockdown and InCombatLockdown()
    local list = GetBlizzTrackerFrames()
    for _, f in ipairs(list) do
        if not mmTrackerHooked[f] then
            mmTrackerHooked[f] = true
            hooksecurefunc(f, "Show", function(self)
                if MagicMagnatDB and MagicMagnatDB.hideBlizzTracker and not GetBlizzTrackerConflict() then
                    HideTrackerFrameNow(self)
                end
            end)
        end
        if hide then
            mmTrackerManaged = true
            HideTrackerFrameNow(f)
            if not inCombat then
                RestoreTrackerAlpha(f)
            end
        else
            RestoreTrackerAlpha(f)
            if showRequested then
                if inCombat and f.IsProtected and f:IsProtected() then
                    mmTrackerPendingShow = true
                elseif f.Update then
                    pcall(f.Update, f)
                    if not f:IsShown() then
                        pcall(f.Show, f)
                    end
                elseif not f:IsShown() then
                    pcall(f.Show, f)
                end
            end
        end
    end
    if hide or not inCombat then
        mmTrackerPendingShow = false
    end
end

local trackerEv = CreateFrame("Frame")
trackerEv:RegisterEvent("ADDON_LOADED")
trackerEv:RegisterEvent("PLAYER_REGEN_ENABLED")
trackerEv:SetScript("OnEvent", function(_, event, loadedName)
    if event == "ADDON_LOADED" then
        if loadedName == "Blizzard_ObjectiveTracker" and MagicMagnatDB and MagicMagnatDB.hideBlizzTracker then
            ApplyHideBlizzTracker(false)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if (MagicMagnatDB and MagicMagnatDB.hideBlizzTracker) or mmTrackerPendingShow then
            ApplyHideBlizzTracker(mmTrackerPendingShow)
        end
    end
end)

local function EnsureSuperTrackAlphaHook()
    local st = _G.SuperTrackedFrame
    if not st or st._mmAlphaHooked then return end
    st._mmAlphaHooked = true
    local function KeepSolidAlpha(self)
        if self._mmSettingAlpha then return end
        if MagicMagnatDB and MagicMagnatDB.nav3D then
            local hasPos = C_Navigation and C_Navigation.HasValidScreenPosition and C_Navigation.HasValidScreenPosition()
            local tracking = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything and C_SuperTrack.IsSuperTrackingAnything()
            if hasPos and tracking and self:GetAlpha() < 0.99 then
                self._mmSettingAlpha = true
                self:SetAlpha(1)
                self._mmSettingAlpha = false
            end
        end
    end
    if st.UpdateAlpha then
        hooksecurefunc(st, "UpdateAlpha", KeepSolidAlpha)
    end
    hooksecurefunc(st, "SetAlpha", KeepSolidAlpha)
end

local pendingNav3DCVar = nil
local pendingHereRadius = nil

local function GetWhileHereRadius()
    local cfg = GetSettings()
    local v = tonumber(cfg.hereRadius)
    if not v and Polestar and Polestar.Get then
        local ok, pv = pcall(Polestar.Get, "behavior.whileHereRadius")
        if ok then v = tonumber(pv) end
    end
    v = math.floor(((v or 180) + 5) / 10) * 10
    if v < 60 then v = 60 elseif v > 500 then v = 500 end
    return v
end

local function ApplyWhileHereRadius(val)
    val = tonumber(val)
    if not val then return end
    val = math.floor((val + 5) / 10) * 10
    if val < 60 then val = 60 elseif val > 500 then val = 500 end
    local cfg = GetSettings()
    cfg.hereRadius = val
    if InCombatLockdown and InCombatLockdown() then
        pendingHereRadius = val
        return
    end
    pendingHereRadius = nil
    if Polestar and Polestar.Set then
        pcall(Polestar.Set, "behavior.whileHereRadius", val)
    end
end

local function SetInGameNavCVar(enabled)
    if InCombatLockdown and InCombatLockdown() then
        pendingNav3DCVar = enabled and true or false
        return
    end
    pendingNav3DCVar = nil
    local val = enabled and "1" or "0"
    if C_CVar and C_CVar.SetCVar then
        pcall(C_CVar.SetCVar, "showInGameNavigation", val)
    elseif SetCVar then
        pcall(SetCVar, "showInGameNavigation", val)
    end
    if ConsoleExec then
        pcall(ConsoleExec, "showInGameNavigation " .. val)
    end
    EnsureSuperTrackAlphaHook()
    if _G.SuperTrackedFrame then
        if enabled then
            _G.SuperTrackedFrame:SetAlpha(1)
        elseif _G.SuperTrackedFrame.UpdateAlpha then
            pcall(_G.SuperTrackedFrame.UpdateAlpha, _G.SuperTrackedFrame)
        end
    end
end

local function SyncNav3D(force)
    local cfg = GetSettings()
    if not cfg.nav3D then return end
    if not (Polestar and Polestar.Engine) then return end

    -- Always use Blizzard's native 3D UserWaypoint at Polestar's exact active step coordinates.
    -- (In WoW Forever 16001, SetSuperTrackedQuestID clears UserWaypoint and often drops the 3D pin
    --  on Classic quests, whereas UserWaypoint + SetSuperTrackedUserWaypoint(true) stays locked in 3D!)
    local wp = nil
    if Polestar.Engine.GetWaypoint then
        local okW, resW = pcall(Polestar.Engine.GetWaypoint)
        if okW and type(resW) == "table" then wp = resW end
    end
    if not wp then return end

    local mapID = tonumber(wp.map)
    local x = tonumber(wp.x)
    local y = tonumber(wp.y)
    if not (mapID and mapID > 0 and x and y) then return end

    if x > 1 or y > 1 then
        x = x / 100
        y = y / 100
    end
    x = math.max(0.001, math.min(0.999, x))
    y = math.max(0.001, math.min(0.999, y))

    local sig = string.format("W:%d:%.3f:%.3f", mapID, x, y)
    local alreadyTrackingWp = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and C_SuperTrack.IsSuperTrackingUserWaypoint()
    local hasWp = C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint()

    if force or sig ~= lastNav3DSig or not alreadyTrackingWp or not hasWp then
        if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
            local canSet = (not C_Map.CanSetUserWaypointOnMap) or C_Map.CanSetUserWaypointOnMap(mapID)
            if canSet then
                lastNav3DSig = sig
                local pt = UiMapPoint.CreateFromCoordinates(mapID, x, y)
                pcall(C_Map.SetUserWaypoint, pt)
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                end
            end
        end
    end
end

local function ApplyNav3D()
    local cfg = GetSettings()
    SetInGameNavCVar(cfg.nav3D)
    if cfg.nav3D then
        lastNav3DSig = nil
        SyncNav3D(true)
    else
        lastNav3DSig = nil
        ClearAutoWaypoint()
    end
end

local nav3DFrame = CreateFrame("Frame")
nav3DFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
nav3DFrame:RegisterEvent("QUEST_LOG_UPDATE")
nav3DFrame:RegisterEvent("QUEST_ACCEPTED")
nav3DFrame:RegisterEvent("QUEST_TURNED_IN")
nav3DFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
nav3DFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
nav3DFrame:SetScript("OnEvent", function(_, event)
    local cfg = GetSettings()
    if event == "PLAYER_REGEN_ENABLED" then
        if pendingNav3DCVar ~= nil then
            SetInGameNavCVar(pendingNav3DCVar)
        end
        if pendingHereRadius ~= nil then
            ApplyWhileHereRadius(pendingHereRadius)
        end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(1.5, function()
            ApplyHideArrow()
            ApplyHideBlizzTracker(false)
            if cfg.hereRadius then
                ApplyWhileHereRadius(cfg.hereRadius)
            end
            if cfg.nav3D then
                SetInGameNavCVar(true)
                SyncNav3D(true)
            end
        end)
    elseif cfg.nav3D then
        C_Timer.After(0.25, function()
            SyncNav3D(false)
        end)
    end
end)

local nav3DAcc = 0
nav3DFrame:SetScript("OnUpdate", function(_, dt)
    nav3DAcc = nav3DAcc + dt
    if nav3DAcc >= 1.0 then
        nav3DAcc = 0
        if MagicMagnatDB and MagicMagnatDB.nav3D then
            SyncNav3D(false)
        end
    end
end)

-- =============================================================================
-- Pre-Farm Mob Identifier (Tooltip + Optional Plater Highlight)
-- Matches by numeric NPC ID via Polestar.QuestDB (read-only), so it works even
-- when Polestar displays an English mob name on a Spanish/non-EN client!
-- =============================================================================
local preFarmNpcs = {} -- [npcID] = { itemName, have, need, chance }

local function IsSecretVal(v)
    if _G.issecretvalue and _G.issecretvalue(v) then return true end
    if _G.canaccessvalue and not _G.canaccessvalue(v) then return true end
    return false
end

local function IsInProtectedInstance()
    return IsInInstance and select(1, IsInInstance()) or false
end

local function GetNpcIdFromUnit(unit)
    if not unit or IsSecretVal(unit) or type(unit) ~= "string" then return nil end
    local okE, exists = pcall(UnitExists, unit)
    if not okE or not exists or IsSecretVal(exists) then return nil end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or IsSecretVal(isPlayer) or isPlayer then return nil end
    local okG, guid = pcall(UnitGUID, unit)
    if not okG or not guid or IsSecretVal(guid) or type(guid) ~= "string" then return nil end
    local uType, _, _, _, _, npcId = strsplit("-", guid)
    if uType == "Creature" or uType == "Vehicle" then
        return tonumber(npcId)
    end
    return nil
end

local function IndexPreFarmGoals(goals, QDB)
    if type(goals) ~= "table" then return end
    for _, g in ipairs(goals) do
        -- Only index true pre-farm collect steps (raw guide goals with NO quest attached);
        -- quest-locked drops cannot drop until the quest is accepted.
        if type(g) == "table" and g.t == "collect" and not g.quest and not g.questID and not g.q then
            local itemID = tonumber(g.item or g.id)
            local classID = itemID and ((C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(itemID)))
                or (GetItemInfoInstant and select(6, GetItemInfoInstant(itemID))))
            local bindType = itemID and ((C_Item and C_Item.GetItemInfo and select(14, C_Item.GetItemInfo(itemID)))
                or (GetItemInfo and select(14, GetItemInfo(itemID))))
            -- Exclude Quest class (12), Bind-on-Pickup (1), and Quest-bound (4)
            if itemID and itemID > 0 and classID ~= 12 and bindType ~= 1 and bindType ~= 4 then
            local have = (
                (C_Item and C_Item.GetItemCount and C_Item.GetItemCount(itemID, true))
                or (GetItemCount and GetItemCount(itemID, true)) or 0
            ) or 0
            local need = tonumber(g.count or g.need or g.qty) or (tonumber(g.left) and (have + tonumber(g.left))) or 1
            if have < need then
                local itemName = (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID))
                    or (GetItemInfo and GetItemInfo(itemID))
                    or g.subject or g.itemName or g.text or ("Item #" .. tostring(itemID))
                    local droppers = QDB and QDB.GetItemDroppers and select(2, pcall(QDB.GetItemDroppers, itemID))
                    if type(droppers) == "table" then
                        for _, d in ipairs(droppers) do
                            local npcId = d and tonumber(d.id)
                            if npcId and npcId > 0 and not preFarmNpcs[npcId] then
                                preFarmNpcs[npcId] = {
                                    itemName = itemName,
                                    have     = have,
                                    need     = need,
                                    chance   = tonumber(d.chance),
                                }
                            end
                        end
                    end
                    -- Also check explicit npc/mobs listed directly on the goal
                    if g.npc then
                        local nid = tonumber(g.npc)
                        if nid and nid > 0 and not preFarmNpcs[nid] then
                            preFarmNpcs[nid] = { itemName = itemName, have = have, need = need }
                        end
                    end
                    if type(g.npcs) == "table" then
                        for _, rawId in ipairs(g.npcs) do
                            local nid = tonumber(rawId)
                            if nid and nid > 0 and not preFarmNpcs[nid] then
                                preFarmNpcs[nid] = { itemName = itemName, have = have, need = need }
                            end
                        end
                    end
                end
            end
        end
    end
end

local function RebuildPreFarmNpcCache()
    wipe(preFarmNpcs)
    if not (Polestar and Polestar.Engine) then return end

    local QDB = Polestar.QuestDB
    if QDB and QDB.IsLoaded and not QDB.IsLoaded() and QDB.Load then
        pcall(QDB.Load)
    end

    -- Inspect ONLY raw guide goals of current + next 3 upcoming steps
    -- (never GetWhileHereList views, whose view objects strip `goal.quest`!)
    if Polestar.Engine.GetGuide and Polestar.Engine.GetStepIndex then
        local okG, g = pcall(Polestar.Engine.GetGuide)
        local okI, stepIdx = pcall(Polestar.Engine.GetStepIndex)
        if okG and type(g) == "table" and okI and type(stepIdx) == "number" and type(g.steps) == "table" then
            for idx = stepIdx, math.min(#g.steps, stepIdx + 3) do
                if g.steps[idx] and g.steps[idx].goals then
                    IndexPreFarmGoals(g.steps[idx].goals, QDB)
                end
            end
        end
    end
end

-- Add golden Pre-Farm drop info to mouseover GameTooltip
local function AppendPreFarmTooltip(tooltip)
    if not tooltip or tooltip ~= GameTooltip then return end
    if not next(preFarmNpcs) or IsInProtectedInstance() then return end
    local okU, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not okU or IsSecretVal(unit) then unit = nil end
    if not unit then
        local okM, hasMouseover = pcall(UnitExists, "mouseover")
        if okM and hasMouseover and not IsSecretVal(hasMouseover) then
            unit = "mouseover"
        end
    end
    local npcId = GetNpcIdFromUnit(unit)
    if not npcId then return end

    local info = preFarmNpcs[npcId]
    if not info then return end

    tooltip:AddLine(" ")
    tooltip:AddLine(isSpanish
        and "|cFFFFD040[Magic Magnat — Pre-farmeo]|r"
        or  "|cFFFFD040[Magic Magnat — Pre-farm]|r")
    local chanceStr = (info.chance and info.chance > 0 and info.chance < 100)
        and string.format("  |cFFC5A059(%.0f%%)|r", info.chance) or ""
    local line = string.format(
        isSpanish and "  Dropea: %s (%d/%d)%s" or "  Drops: %s (%d/%d)%s",
        tostring(info.itemName), info.have or 0, info.need or 1, chanceStr
    )
    tooltip:AddLine(line, 0.95, 0.91, 0.82)
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, AppendPreFarmTooltip)
elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetUnit", AppendPreFarmTooltip)
end

-- Optional Plater nameplate highlight for Pre-Farm mobs (safe, no-op if Plater isn't installed)
local function TintPreFarmPlaterPlate(unit)
    if not (_G.Plater and Plater.SetNameplateColor) then return end
    if not next(preFarmNpcs) or IsInProtectedInstance() then return end
    local npcId = GetNpcIdFromUnit(unit)
    if not (npcId and preFarmNpcs[npcId]) then return end
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if plate and plate.unitFrame then
        pcall(Plater.SetNameplateColor, plate.unitFrame, { 0.93, 0.76, 0.30, 1 })
    end
end

local preFarmEvents = CreateFrame("Frame")
preFarmEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
preFarmEvents:RegisterEvent("BAG_UPDATE_DELAYED")
preFarmEvents:RegisterEvent("QUEST_LOG_UPDATE")
preFarmEvents:RegisterEvent("NAME_PLATE_UNIT_ADDED")
preFarmEvents:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        C_Timer.After(0.05, function() TintPreFarmPlaterPlate(unit) end)
    else
        C_Timer.After(0.2, RebuildPreFarmNpcCache)
    end
end)

-- Expose clean internal API to UI.lua
MM.isSpanish = isSpanish
MM.GetSettings = GetSettings
MM.ApplyNav3D = ApplyNav3D
MM.ApplyHideArrow = ApplyHideArrow
MM.ApplyHideBlizzTracker = ApplyHideBlizzTracker
MM.GetBlizzTrackerConflict = GetBlizzTrackerConflict
MM.SyncNav3D = SyncNav3D
MM.GetWhileHereRadius = GetWhileHereRadius
MM.ApplyWhileHereRadius = ApplyWhileHereRadius
MM.GetContinentKey = GetContinentKey
MM.FormatContinentTag = FormatContinentTag
MM.GetRankedZones = GetRankedZones
MM.RefreshAllZones = RefreshAllZones
MM.OpenZoneGuideInPolestar = OpenZoneGuideInPolestar
MM.ExplainHiddenQuest = ExplainHiddenQuest
MM.GetZoneHiddenBreakdown = GetZoneHiddenBreakdown
MM.GetZoneAuctionBuys = GetZoneAuctionBuys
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

    -- `/mg navdebug`
    if cmd == "navdebug" then
        local cvarVal = (C_CVar and C_CVar.GetCVar and C_CVar.GetCVar("showInGameNavigation")) or (GetCVar and GetCVar("showInGameNavigation")) or "nil"
        local hasWp = C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() or false
        local trackAny = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything and C_SuperTrack.IsSuperTrackingAnything() or false
        local trackQ = C_SuperTrack and C_SuperTrack.IsSuperTrackingQuest and C_SuperTrack.IsSuperTrackingQuest() or false
        local trackWp = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and C_SuperTrack.IsSuperTrackingUserWaypoint() or false
        local stShown = _G.SuperTrackedFrame and _G.SuperTrackedFrame:IsShown() or false
        local navValid = C_Navigation and C_Navigation.HasValidScreenPosition and C_Navigation.HasValidScreenPosition() or false
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Nav3D Debug]|r cvar=%s hasWp=%s any=%s quest=%s wp=%s stFrame=%s validPos=%s sig=%s",
            tostring(cvarVal), tostring(hasWp), tostring(trackAny), tostring(trackQ), tostring(trackWp), tostring(stShown), tostring(navValid), tostring(lastNav3DSig)
        ))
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

-- =============================================================================
-- World Map Pin Click-to-Focus (v1.5.1)
-- Uses Polestar's official taint-free `Polestar.Pins.OnWorldClick` hook
-- (zero Polestar core edits!). Left-clicking any Polestar quest pin or spawn
-- zone on the World Map while running a Magic Magnat guide jumps the guide,
-- route line, and 3D arrow straight to that quest and exact spawn zone!
-- =============================================================================
do
    local function ResolvePinCoords(pin)
        if not pin then return nil end
        if pin.map and pin.x and pin.y then
            return pin.map, pin.x, pin.y, pin.f
        end
        if pin.c and pin.wx and pin.wy and Polestar and Polestar.Compat and Polestar.Compat.WorldToMap then
            local viewMap = WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() or nil
            if viewMap then
                local ok, mx, my = pcall(Polestar.Compat.WorldToMap, pin.c, pin.wx, pin.wy, viewMap)
                if ok and type(mx) == "number" and type(my) == "number" then
                    return viewMap, mx, my, nil
                end
            end
        end
        return nil
    end

    local function ExtractPinQuests(pin)
        local out = {}
        if type(pin) ~= "table" or type(pin.refs) ~= "table" then return out end
        local seen = {}
        for i = 1, #pin.refs do
            local ref = pin.refs[i]
            local q, title
            if type(ref) == "number" then
                q = ref
                if Polestar and Polestar.QuestDB and Polestar.QuestDB.GetQuestTitle then
                    local ok, t = pcall(Polestar.QuestDB.GetQuestTitle, q)
                    if ok and type(t) == "string" and t ~= "" then title = t end
                end
            elseif type(ref) == "table" then
                q = ref.q or (ref.entry and ref.entry.q)
                title = ref.title or (ref.entry and ref.entry.title)
            end
            if type(q) == "number" and not seen[q] then
                seen[q] = true
                out[#out + 1] = { q = q, title = title }
            end
        end
        return out
    end

    local function AimExactSpot(pMap, pX, pY, pF, label)
        if not (pMap and pX and pY and Polestar and Polestar.Nav) then return end
        local Nav = Polestar.Nav
        local target = Nav.GetTarget and Nav.GetTarget() or nil

        -- If Polestar's active target has multiple spawn spots on this map, pick the closest one
        if target and target.map == pMap and type(target.spots) == "table" and #target.spots > 0 and Nav.NextSpot then
            local bestIdx, bestDistSq = nil, 999999
            for i = 1, #target.spots do
                local sp = target.spots[i]
                if sp and type(sp.x) == "number" and type(sp.y) == "number" then
                    local dx, dy = sp.x - pX, sp.y - pY
                    local d2 = dx * dx + dy * dy
                    if d2 < bestDistSq then
                        bestDistSq = d2
                        bestIdx = i
                    end
                end
            end
            if bestIdx and bestDistSq <= 16 then
                pcall(Nav.NextSpot, bestIdx)
                return
            end
        end

        -- Otherwise, if the clicked spawn zone is noticeably away from the default waypoint,
        -- set a direct temporary target right where the player clicked (auto-clears on arrival/step change)
        local needOverride = true
        if target and target.map == pMap and type(target.x) == "number" and type(target.y) == "number" then
            local dx, dy = target.x - pX, target.y - pY
            if (dx * dx + dy * dy) <= 9 then
                needOverride = false
            end
        end
        if needOverride and Nav.SetTarget then
            pcall(Nav.SetTarget, pMap, pX, pY, label, pF)
        end
    end

    local function HandleWorldMapPinClick(pin, layer, button)
        if button ~= "LeftButton" then return false end
        if IsShiftKeyDown() or IsAltKeyDown() or IsControlKeyDown() then return false end
        if not (Polestar and Polestar.Engine and Polestar.Engine.GetGuide and Polestar.Engine.Goto) then return false end
        -- Never interfere with Polestar's Free Mode
        if Polestar.Free and Polestar.Free.IsOn and Polestar.Free.IsOn() then return false end

        local guide = Polestar.Engine.GetGuide()
        if type(guide) ~= "table" or type(guide.id) ~= "string" or guide.id:sub(1, 12) ~= "magicmagnat-" then
            return false
        end

        -- 1. Upcoming numbered step pins (`nav.upcoming`)
        if layer == "nav.upcoming" and type(pin) == "table" and type(pin.steps) == "table" and type(pin.steps[1]) == "number" then
            local stepIdx = pin.steps[1]
            pcall(Polestar.Engine.Goto, stepIdx)
            local step = guide.steps and guide.steps[stepIdx]
            local label = (step and step.title) or (isSpanish and ("Paso " .. stepIdx) or ("Step " .. stepIdx))
            DEFAULT_CHAT_FRAME:AddMessage((isSpanish and "|cFFFFB020[Magic Magnat]|r Ruta cambiada a: |cFFFFFFFF" or "|cFFFFB020[Magic Magnat]|r Route focused on: |cFFFFFFFF") .. tostring(label) .. "|r")
            return true
        end

        -- 2. Quest pins & objective areas (`quests.objectives`, `quests.turnin`, `quests.available`)
        if layer ~= "quests.objectives" and layer ~= "quests.turnin" and layer ~= "quests.available" then
            return false
        end

        local quests = ExtractPinQuests(pin)
        if #quests == 0 then return false end

        local pMap, pX, pY, pF = ResolvePinCoords(pin)
        local questSet, titleByQ = {}, {}
        for _, item in ipairs(quests) do
            questSet[item.q] = true
            if item.title then titleByQ[item.q] = item.title end
        end

        -- Find the best matching step + goal in the active Magic Magnat guide
        local bestStep, bestGoal, bestScore, bestQ = nil, nil, -1, nil
        local steps = type(guide.steps) == "table" and guide.steps or nil
        if steps then
            for si = 1, #steps do
                local st = steps[si]
                if type(st) == "table" and type(st.goals) == "table" then
                    local stepOpen = true
                    if Polestar.Engine.GetStepView then
                        local ok, sv = pcall(Polestar.Engine.GetStepView, si, true)
                        if ok and type(sv) == "table" and (sv.status == "done" or sv.status == "skipped" or sv.status == "na") then
                            stepOpen = false
                        end
                    end
                    for gi = 1, #st.goals do
                        local g = st.goals[gi]
                        if type(g) == "table" and g.quest and questSet[g.quest] then
                            local score = 10
                            if stepOpen then score = score + 50 end
                            if layer == "quests.turnin" and g.t == "turnin" then
                                score = score + 100
                            elseif layer == "quests.available" and g.t == "accept" then
                                score = score + 100
                            elseif layer == "quests.objectives" and g.t ~= "accept" and g.t ~= "turnin" then
                                score = score + 100
                            end
                            if pMap and pX and pY and g.map == pMap and type(g.x) == "number" and type(g.y) == "number" then
                                local dx, dy = g.x - pX, g.y - pY
                                if (dx * dx + dy * dy) <= 25 then
                                    score = score + 20
                                end
                            end
                            if score > bestScore then
                                bestScore = score
                                bestStep = si
                                bestGoal = gi
                                bestQ = g.quest
                            end
                        end
                    end
                end
            end
        end

        local displayTitle = (bestQ and titleByQ[bestQ])
            or quests[1].title
            or (pin.header and tostring(pin.header))
            or (isSpanish and "Misión" or "Quest")

        if bestStep then
            pcall(Polestar.Engine.Goto, bestStep)
            if bestGoal and Polestar.Engine.AimGoal then
                pcall(Polestar.Engine.AimGoal, bestStep, bestGoal)
            end
            -- Point directly to the exact spawn zone clicked (when a quest has 2-3+ spawn zones!)
            AimExactSpot(pMap, pX, pY, pF, displayTitle)
            if isSpanish then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Ruta cambiada a: |cFFFFFFFF" .. tostring(displayTitle) .. "|r")
            else
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Route focused on: |cFFFFFFFF" .. tostring(displayTitle) .. "|r")
            end
            return true
        end

        -- Quest isn't in the active guide (e.g. off-route side quest or filtered level):
        -- still guide the 3D arrow directly to the clicked pin!
        if pMap and pX and pY and Polestar.Nav and Polestar.Nav.SetTarget then
            pcall(Polestar.Nav.SetTarget, pMap, pX, pY, displayTitle, pF)
            if isSpanish then
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Flecha apuntando a: |cFFFFFFFF" .. tostring(displayTitle) .. "|r |cFF9AA4B2(fuera de la guía actual)|r")
            else
                DEFAULT_CHAT_FRAME:AddMessage("|cFFFFB020[Magic Magnat]|r Arrow aimed at: |cFFFFFFFF" .. tostring(displayTitle) .. "|r |cFF9AA4B2(outside active guide)|r")
            end
            return true
        end

        return false
    end

    -- Hook 1: Official Polestar world map pin click filter (taint-free)
    if Polestar.Pins and Polestar.Pins.OnWorldClick then
        Polestar.Pins.OnWorldClick(function(pin, layer, button)
            return HandleWorldMapPinClick(pin, layer, button)
        end)
    end

    -- Hook 2: Objective shaded area/hull clicks (when clicking inside a shaded mob region)
    if hooksecurefunc and Polestar.QuestDB and type(Polestar.QuestDB.PinClick) == "function" then
        hooksecurefunc(Polestar.QuestDB, "PinClick", function(pin, button, owner)
            -- Only handle area/hull clicks here (owner == nil); icon clicks already went through OnWorldClick
            if owner == nil and pin and pin.areaOnly then
                HandleWorldMapPinClick(pin, "quests.objectives", button)
            end
        end)
    end
end
