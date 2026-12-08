-- =============================================================================
-- Magic Magnat In-Site Guide // Cosmic Polestar-Style UI & Minimap Button
-- 100% Standalone (zero modifications to Polestar core files)
-- =============================================================================

local ADDON, MM = ...

if not MM or not MM.GetSettings then
    return
end

local isSpanish = MM.isSpanish

-- Polestar Cosmic Palette
local COL_BG_DARK    = { 0.035, 0.055, 0.110, 0.96 } -- #090E1C cosmic indigo
local COL_HEADER     = { 0.024, 0.035, 0.078, 1.00 } -- #060914 midnight sky
local COL_CARD       = { 0.070, 0.102, 0.188, 0.90 } -- #121A30 card fill
local COL_CARD_HOVER = { 0.110, 0.165, 0.285, 0.98 } -- #1C2A49 hover glow
local COL_CARD_SAME  = { 0.085, 0.125, 0.225, 0.94 } -- same-continent highlight
local COL_GOLD       = { 0.910, 0.761, 0.345, 1.00 } -- #E8C258 champagne gold
local COL_GOLD_DIM   = { 0.550, 0.455, 0.210, 0.85 }
local COL_TEAL       = { 0.275, 0.863, 0.784, 1.00 } -- #46DCC8 arcane teal
local COL_BTN_OFF    = { 0.075, 0.105, 0.195, 0.95 }
local COL_BTN_ON     = { 0.220, 0.185, 0.085, 1.00 }
local COL_BORDER_DIM = { 0.220, 0.270, 0.390, 0.70 }

local BACKDROP_SOLID = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
    insets   = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function ApplyBox(f, bg, border)
    if not f.SetBackdrop then
        Mixin(f, BackdropTemplateMixin)
    end
    f:SetBackdrop(BACKDROP_SOLID)
    f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
    f:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

-- Helper: sleek flat button with hover & active state
local function CreatePillButton(parent, width, height, text)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, height)
    ApplyBox(btn, COL_BTN_OFF, COL_BORDER_DIM)

    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("CENTER", 0, 0)
    lbl:SetText(text)
    lbl:SetTextColor(0.85, 0.88, 0.94)
    btn.label = lbl
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_GOLD
        if active then
            self:SetBackdropColor(acc[1] * 0.26, acc[2] * 0.26, acc[3] * 0.26, 0.98)
            self:SetBackdropBorderColor(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(acc[1], acc[2], acc[3])
        else
            self:SetBackdropColor(COL_BTN_OFF[1], COL_BTN_OFF[2], COL_BTN_OFF[3], COL_BTN_OFF[4])
            self:SetBackdropBorderColor(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], COL_BORDER_DIM[4])
            self.label:SetTextColor(0.80, 0.84, 0.92)
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self:SetBackdropColor(COL_CARD_HOVER[1], COL_CARD_HOVER[2], COL_CARD_HOVER[3], 1.0)
            self:SetBackdropBorderColor(COL_GOLD_DIM[1], COL_GOLD_DIM[2], COL_GOLD_DIM[3], 1.0)
            self.label:SetTextColor(1, 1, 1)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetActiveStyle(self._active, self._accent)
    end)

    return btn
end

-- Sleek Segmented Control Button (sits inside a unified recessed track with a 2px glowing top bar)
local function CreateSegmentButton(parent, width, height, text)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)

    local bg = btn:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0)
    btn.bg = bg

    local topBar = btn:CreateTexture(nil, "ARTWORK")
    topBar:SetPoint("TOPLEFT", btn, "TOPLEFT", 2, 0)
    topBar:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, 0)
    topBar:SetHeight(2)
    topBar:SetColorTexture(0, 0, 0, 0)
    btn.topBar = topBar

    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("CENTER", 0, -1)
    lbl:SetText(text)
    lbl:SetTextColor(0.68, 0.74, 0.84)
    btn.label = lbl
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_GOLD
        self._accent = acc
        if active then
            self.bg:SetColorTexture(acc[1] * 0.22, acc[2] * 0.22, acc[3] * 0.22, 0.92)
            self.topBar:SetColorTexture(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(acc[1], acc[2], acc[3])
        else
            self.bg:SetColorTexture(0, 0, 0, 0)
            self.topBar:SetColorTexture(0, 0, 0, 0)
            self.label:SetTextColor(0.66, 0.72, 0.82)
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self.bg:SetColorTexture(0.14, 0.20, 0.34, 0.55)
            self.label:SetTextColor(0.95, 0.97, 1.0)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetActiveStyle(self._active, self._accent)
    end)

    return btn
end

-- Sleek LED Status Toggle (glowing indicator dot + crisp label, zero ON/OFF clutter)
local function CreateLedToggle(parent, width, height, text)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, height)
    ApplyBox(btn, { 0.045, 0.068, 0.132, 0.92 }, { 0.17, 0.22, 0.34, 0.65 })

    local ledBg = btn:CreateTexture(nil, "ARTWORK")
    ledBg:SetSize(9, 9)
    ledBg:SetPoint("LEFT", btn, "LEFT", 10, 0)
    ledBg:SetColorTexture(0.02, 0.03, 0.06, 0.95)

    local led = btn:CreateTexture(nil, "OVERLAY")
    led:SetSize(7, 7)
    led:SetPoint("CENTER", ledBg, "CENTER", 0, 0)
    led:SetColorTexture(0.28, 0.33, 0.44, 0.8)
    btn.led = led

    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("LEFT", ledBg, "RIGHT", 7, 0)
    lbl:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    lbl:SetJustifyH("LEFT")
    lbl:SetText(text)
    lbl:SetTextColor(0.72, 0.77, 0.86)
    btn.label = lbl
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_TEAL
        self._accent = acc
        if active then
            self:SetBackdropColor(acc[1] * 0.14, acc[2] * 0.14, acc[3] * 0.14, 0.95)
            self:SetBackdropBorderColor(acc[1], acc[2], acc[3], 0.78)
            self.led:SetColorTexture(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(0.95, 0.97, 1.0)
        else
            self:SetBackdropColor(0.045, 0.068, 0.132, 0.92)
            self:SetBackdropBorderColor(0.17, 0.22, 0.34, 0.65)
            self.led:SetColorTexture(0.26, 0.31, 0.42, 0.85)
            self.label:SetTextColor(0.64, 0.70, 0.80)
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self:SetBackdropColor(0.085, 0.125, 0.225, 0.96)
            self:SetBackdropBorderColor(0.38, 0.46, 0.64, 0.85)
            self.label:SetTextColor(0.92, 0.95, 1.0)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetActiveStyle(self._active, self._accent)
    end)

    return btn
end

-- Polestar-Style Underline Tab (borderless text with 2px luminous bottom indicator)
local function CreateUnderlineTab(parent, width, height, text)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)

    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("CENTER", 0, 2)
    lbl:SetText(text)
    lbl:SetTextColor(0.62, 0.68, 0.78)
    btn.label = lbl

    local line = btn:CreateTexture(nil, "OVERLAY")
    line:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 4, 0)
    line:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -4, 0)
    line:SetHeight(2)
    line:SetColorTexture(0, 0, 0, 0)
    btn.line = line
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_GOLD
        self._accent = acc
        if active then
            self.line:SetColorTexture(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(1.0, 0.98, 0.94)
        else
            self.line:SetColorTexture(0, 0, 0, 0)
            self.label:SetTextColor(0.60, 0.66, 0.76)
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self.label:SetTextColor(0.90, 0.93, 0.98)
            self.line:SetColorTexture(0.45, 0.52, 0.65, 0.55)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetActiveStyle(self._active, self._accent)
    end)

    return btn
end

-- Main Window
local frame = CreateFrame("Frame", "MagicMagnatUIFrame", UIParent, "BackdropTemplate")
frame:SetSize(490, 548)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
frame:SetFrameStrata("DIALOG")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")
frame:Hide()
ApplyBox(frame, COL_BG_DARK, COL_GOLD)

-- ESC closes window
if type(UISpecialFrames) == "table" then
    table.insert(UISpecialFrames, "MagicMagnatUIFrame")
end

frame:SetScript("OnDragStart", function(self)
    self:StartMoving()
end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local cfg = MM.GetSettings()
    local point, _, relPoint, x, y = self:GetPoint()
    cfg.uiPos = { point = point, relPoint = relPoint, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
end)

-- Header Bar
local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
header:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
header:SetHeight(48)
ApplyBox(header, COL_HEADER, { 0.91, 0.76, 0.34, 0.35 })

local icon = header:CreateTexture(nil, "ARTWORK")
icon:SetSize(30, 30)
icon:SetPoint("LEFT", header, "LEFT", 12, 0)
icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local titleText = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
titleText:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -1)
titleText:SetText("|cFFE8C258MAGIC MAGNAT|r")

local subText = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
subText:SetPoint("TOPLEFT", titleText, "BOTTOMLEFT", 0, -2)
subText:SetText("|cFF46DCC8IN-SITE GUIDE|r  |cFF8E9BB0v1.5.10  -  Polestar Edition|r")

local playerBadge = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
playerBadge:SetPoint("RIGHT", header, "RIGHT", -40, 0)
playerBadge:SetTextColor(0.85, 0.88, 0.95)

-- Close Button
local closeBtn = CreatePillButton(header, 24, 24, "X")
closeBtn:SetPoint("RIGHT", header, "RIGHT", -10, 0)
closeBtn:SetScript("OnClick", function() frame:Hide() end)

-- Cosmic Control Deck (100% Unified Polestar Palette: Cosmic Blue = OFF, Champagne Gold = ON)
local optBox = CreateFrame("Frame", nil, frame, "BackdropTemplate")
optBox:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -10)
optBox:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -10, -10)
optBox:SetHeight(156)
ApplyBox(optBox, { 0.042, 0.064, 0.125, 0.96 }, { 0.24, 0.30, 0.44, 0.55 })

local modeTitle = optBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeTitle:SetPoint("TOPLEFT", optBox, "TOPLEFT", 11, -8)
modeTitle:SetText(isSpanish and "|cFF8E9BB0FILTRO DE DIFICULTAD|r" or "|cFF8E9BB0QUEST DIFFICULTY|r")

-- Row 1: 3 Uniform Medium Difficulty Buttons (146 x 24)
local btnModeNormal = CreateLedToggle(optBox, 146, 24, isSpanish and "Verdes + Amarillas" or "Green + Yellow")
btnModeNormal:SetPoint("TOPLEFT", optBox, "TOPLEFT", 10, -24)
btnModeNormal._accent = COL_GOLD

local btnModeOrange = CreateLedToggle(optBox, 146, 24, isSpanish and "+ Naranjas (+4)" or "+ Orange (+4)")
btnModeOrange:SetPoint("LEFT", btnModeNormal, "RIGHT", 5, 0)
btnModeOrange._accent = COL_GOLD

local btnModeAll = CreateLedToggle(optBox, 146, 24, isSpanish and "Completista (+Grises)" or "All (+Grey)")
btnModeAll:SetPoint("LEFT", btnModeOrange, "RIGHT", 5, 0)
btnModeAll._accent = COL_GOLD

-- Row 2: 3 Uniform Medium Toggle Buttons (146 x 24)
local btnAuto = CreateLedToggle(optBox, 146, 24, isSpanish and "Auto-abrir zona" or "Auto-open zone")
btnAuto:SetPoint("TOPLEFT", btnModeNormal, "BOTTOMLEFT", 0, -8)
btnAuto._accent = COL_GOLD

local btnAutoHere = CreateLedToggle(optBox, 146, 24, isSpanish and "Flecha cerca" or "Here arrow")
btnAutoHere:SetPoint("LEFT", btnAuto, "RIGHT", 5, 0)
btnAutoHere._accent = COL_GOLD

local btnElites = CreateLedToggle(optBox, 146, 24, "Opt / Elites")
btnElites:SetPoint("LEFT", btnAutoHere, "RIGHT", 5, 0)
btnElites._accent = COL_GOLD

-- Subtle hairline divider before actions
local actDiv = optBox:CreateTexture(nil, "ARTWORK")
actDiv:SetPoint("TOPLEFT", btnAuto, "BOTTOMLEFT", 0, -6)
actDiv:SetPoint("TOPRIGHT", btnElites, "BOTTOMRIGHT", 0, -6)
actDiv:SetHeight(1)
actDiv:SetColorTexture(0.24, 0.30, 0.44, 0.35)

-- Row 3: Primary Action + 3D Navigation Toggles
local btnOpenCur = CreatePillButton(optBox, 146, 24, isSpanish and "Abrir guia actual" or "Open current guide")
btnOpenCur:SetPoint("TOPLEFT", btnAuto, "BOTTOMLEFT", 0, -12)
btnOpenCur._accent = COL_GOLD
btnOpenCur:SetActiveStyle(true, COL_GOLD)

local btnNav3D = CreateLedToggle(optBox, 146, 24, isSpanish and "Navegacion 3D" or "3D Navigation")
btnNav3D:SetPoint("LEFT", btnOpenCur, "RIGHT", 5, 0)
btnNav3D._accent = COL_GOLD

local btnHideArrow = CreateLedToggle(optBox, 146, 24, isSpanish and "Ocultar flecha" or "Hide arrow")
btnHideArrow:SetPoint("LEFT", btnNav3D, "RIGHT", 5, 0)
btnHideArrow._accent = COL_GOLD

-- Row 4: My-level mobs (left) + isolated Abandon zone button (bottom-right, separated by an empty slot)
local btnSafeMobs = CreateLedToggle(optBox, 146, 24, isSpanish and "Mobs de mi nivel" or "My-level mobs")
btnSafeMobs:SetPoint("TOPLEFT", btnOpenCur, "BOTTOMLEFT", 0, -8)
btnSafeMobs._accent = COL_GOLD

local COL_DANGER = { 0.92, 0.36, 0.32, 1.00 }
local btnAbandonZone = CreatePillButton(optBox, 146, 24, isSpanish and "Abandonar zona" or "Abandon zone")
btnAbandonZone:SetPoint("TOPRIGHT", btnHideArrow, "BOTTOMRIGHT", 0, -8)
btnAbandonZone._accent = COL_DANGER
btnAbandonZone.SetActiveStyle = function(self)
    self._active = false
    self:SetBackdropColor(0.14, 0.05, 0.06, 0.92)
    self:SetBackdropBorderColor(0.62, 0.24, 0.24, 0.78)
    self.label:SetTextColor(0.92, 0.58, 0.56)
end
btnAbandonZone:SetScript("OnEnter", function(self)
    self:SetBackdropColor(0.28, 0.08, 0.09, 0.98)
    self:SetBackdropBorderColor(COL_DANGER[1], COL_DANGER[2], COL_DANGER[3], 1.0)
    self.label:SetTextColor(1.0, 0.80, 0.78)
end)
btnAbandonZone:SetActiveStyle()

-- Polestar-Style Underline Tabs Row + Sort / Turn-In Pill (Unified Polestar Gold/Blue)
local currentTab = "radar" -- "radar" | "active"

local btnTabRadar = CreateUnderlineTab(frame, 146, 24, "")
btnTabRadar:SetPoint("TOPLEFT", optBox, "BOTTOMLEFT", 0, -8)
btnTabRadar._accent = COL_GOLD

local btnTabActive = CreateUnderlineTab(frame, 152, 24, "")
btnTabActive:SetPoint("LEFT", btnTabRadar, "RIGHT", 4, 0)
btnTabActive._accent = COL_GOLD

local btnSortMode = CreatePillButton(frame, 146, 22, "")
btnSortMode:SetPoint("TOPRIGHT", optBox, "BOTTOMRIGHT", 0, -8)
btnSortMode._accent = COL_GOLD

local COL_READY = COL_GOLD
local btnTurnInReady = CreatePillButton(frame, 146, 22, "")
btnTurnInReady:SetPoint("TOPRIGHT", optBox, "BOTTOMRIGHT", 0, -8)
btnTurnInReady._accent = COL_GOLD
btnTurnInReady:Hide()

-- Scroll Container
local scrollBg = CreateFrame("Frame", nil, frame, "BackdropTemplate")
scrollBg:SetPoint("TOPLEFT", optBox, "BOTTOMLEFT", 0, -35)
scrollBg:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 40)
ApplyBox(scrollBg, { 0.028, 0.042, 0.088, 0.95 }, COL_BORDER_DIM)

local scrollFrame = CreateFrame("ScrollFrame", "MagicMagnatUIScroll", scrollBg, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", scrollBg, "TOPLEFT", 6, -6)
scrollFrame:SetPoint("BOTTOMRIGHT", scrollBg, "BOTTOMRIGHT", -26, 6)

local scrollChild = CreateFrame("Frame", nil, scrollFrame)
scrollChild:SetSize(430, 1)
scrollFrame:SetScrollChild(scrollChild)

-- Footer Bar (with hover tooltip showing hidden quest breakdown for current zone)
local footerHover = CreateFrame("Frame", nil, frame)
footerHover:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 8)
footerHover:SetSize(364, 24)
footerHover:EnableMouse(true)

local footerText = footerHover:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
footerText:SetPoint("LEFT", footerHover, "LEFT", 2, 0)
footerText:SetWidth(360)
footerText:SetJustifyH("LEFT")
footerText:SetWordWrap(false)
footerText:SetTextColor(0.60, 0.67, 0.78)

-- Helper: append Auction House buyable quest items for the player's planned quests in this zone
local function AppendZoneAuctionTooltip(tt, meta)
    if not meta or not MM.GetZoneAuctionBuys then return end
    local ahList = MM.GetZoneAuctionBuys(meta)
    if not ahList or #ahList == 0 then return end

    tt:AddLine(" ")
    if isSpanish then
        tt:AddLine("|cFFFFD040Subasta recomendada (tus misiones):|r")
    else
        tt:AddLine("|cFFFFD040Suggested AH buys (your quests):|r")
    end

    local maxShow = 6
    for i = 1, math.min(#ahList, maxShow) do
        local e = ahList[i]
        local tag = ""
        if e.why == "made" then
            tag = isSpanish and " |cFF9AA4B2(Fabricado)|r" or " |cFF9AA4B2(Crafted)|r"
        elseif e.why == "gather" then
            tag = isSpanish and " |cFF9AA4B2(Recoleccion)|r" or " |cFF9AA4B2(Gathering)|r"
        elseif e.why == "farm" and e.kills and e.kills > 0 then
            tag = string.format(isSpanish and " |cFF9AA4B2(~%d muertes)|r" or " |cFF9AA4B2(~%d kills)|r", e.kills)
        end
        local prog = ""
        if e.have and e.have > 0 then
            prog = string.format(" |cFF46DCC8(%d/%d)|r", e.have, e.need)
        end
        tt:AddLine(string.format("  |cFFFFFFFF%dx %s|r%s%s", e.short, e.name, prog, tag), 0.92, 0.92, 0.92)
    end
    if #ahList > maxShow then
        local rem = #ahList - maxShow
        tt:AddLine(string.format(isSpanish and "  |cFF9AA4B2... y %d mas|r" or "  |cFF9AA4B2... and %d more|r", rem))
    end
end

footerHover:SetScript("OnEnter", function(self)
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMeta = MM.GetZoneMetaByFacMap(myFac, curMap)
    local bd = curMeta and MM.GetZoneHiddenBreakdown and MM.GetZoneHiddenBreakdown(curMeta) or nil
    if not bd then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:AddLine("|cFFE8C258" .. curMeta.zoneName .. "|r")
    if isSpanish then
        GameTooltip:AddLine(string.format("Completadas: %d  |  En registro: %d  |  Disponibles: |cFF44FF44%d|r", bd.done, bd.active, bd.avail), 0.9, 0.9, 0.9)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cFFE8C258Ocultas por tus filtros actuales:|r")
        GameTooltip:AddLine(string.format("  Opt / Elites: |cFFBB88FF%d|r", bd.opt), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  Nivel alto (Naranjas/Rojas): |cFFFF8020%d|r", bd.high), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  Nivel bajo (Grises): |cFF999999%d|r", bd.grey), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  Requieren cadena previa: |cFFFFAA00%d|r", bd.pre), 0.85, 0.85, 0.85)
    else
        GameTooltip:AddLine(string.format("Done: %d  |  Active: %d  |  Available: |cFF44FF44%d|r", bd.done, bd.active, bd.avail), 0.9, 0.9, 0.9)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cFFE8C258Hidden by your current filters:|r")
        GameTooltip:AddLine(string.format("  Opt / Elites: |cFFBB88FF%d|r", bd.opt), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  High-level (Orange/Red): |cFFFF8020%d|r", bd.high), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  Low-level (Grey): |cFF999999%d|r", bd.grey), 0.85, 0.85, 0.85)
        GameTooltip:AddLine(string.format("  Missing prerequisite: |cFFFFAA00%d|r", bd.pre), 0.85, 0.85, 0.85)
    end
    AppendZoneAuctionTooltip(GameTooltip, curMeta)
    GameTooltip:Show()
end)
footerHover:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

local btnRefresh = CreatePillButton(frame, 88, 24, isSpanish and "Refrescar" or "Refresh")
btnRefresh:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 9)

-- Pool of reusable zone row cards
local rowPool = {}
local function GetOrCreateRow(index)
    local row = rowPool[index]
    if row then return row end

    row = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
    row:SetSize(428, 34)
    ApplyBox(row, COL_CARD, { 0.16, 0.22, 0.34, 0.65 })

    local contTag = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    contTag:SetPoint("LEFT", row, "LEFT", 8, 0)
    contTag:SetWidth(38)
    contTag:SetJustifyH("CENTER")
    row.contTag = contTag

    local nameLbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nameLbl:SetPoint("LEFT", contTag, "RIGHT", 4, 0)
    nameLbl:SetWidth(164)
    nameLbl:SetJustifyH("LEFT")
    nameLbl:SetWordWrap(false)
    row.nameLbl = nameLbl

    local lvlLbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lvlLbl:SetPoint("LEFT", nameLbl, "RIGHT", 2, 0)
    lvlLbl:SetWidth(48)
    lvlLbl:SetJustifyH("CENTER")
    lvlLbl:SetTextColor(0.58, 0.65, 0.74)
    row.lvlLbl = lvlLbl

    local openBtn = CreatePillButton(row, 54, 22, isSpanish and "Abrir" or "Open")
    openBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    openBtn._accent = COL_GOLD
    openBtn:SetActiveStyle(true, COL_GOLD)
    row.openBtn = openBtn

    local countLbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    countLbl:SetPoint("RIGHT", openBtn, "LEFT", -14, 0)
    countLbl:SetWidth(90)
    countLbl:SetJustifyH("RIGHT")
    row.countLbl = countLbl

    row:SetScript("OnEnter", function(self)
        self:SetBackdropColor(COL_CARD_HOVER[1], COL_CARD_HOVER[2], COL_CARD_HOVER[3], COL_CARD_HOVER[4])
        self:SetBackdropBorderColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.90)
        local meta = self._meta
        local bd = meta and MM.GetZoneHiddenBreakdown and MM.GetZoneHiddenBreakdown(meta) or nil
        if meta and bd then
            local totalQ = #meta.quests
            local pct = (totalQ > 0) and math.floor((bd.done / totalQ) * 100 + 0.5) or 0
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(string.format("|cFFE8C258%s|r  |cFF9AA4B2[%d-%d]|r", meta.zoneName, meta.minLevel, meta.maxLevel))
            if isSpanish then
                GameTooltip:AddLine(string.format("Progreso: |cFFFFFFFF%d / %d|r (%d%%)", bd.done, totalQ, pct), 0.9, 0.9, 0.9)
                if bd.active > 0 then
                    GameTooltip:AddLine(string.format("|cFF46DCC8Ya tienes %d misiones activas en esta zona!|r", bd.active))
                end
                GameTooltip:AddLine(string.format("Disponibles ahora: |cFF44FF44%d|r", bd.avail), 0.9, 0.9, 0.9)
                if (bd.opt + bd.high + bd.grey + bd.pre) > 0 then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("|cFFE8C258Ocultas por tus filtros:|r")
                    if bd.opt > 0  then GameTooltip:AddLine(string.format("  Opt / Elites: |cFFBB88FF%d|r", bd.opt), 0.85, 0.85, 0.85) end
                    if bd.high > 0 then GameTooltip:AddLine(string.format("  Nivel alto: |cFFFF8020%d|r", bd.high), 0.85, 0.85, 0.85) end
                    if bd.grey > 0 then GameTooltip:AddLine(string.format("  Grises: |cFF999999%d|r", bd.grey), 0.85, 0.85, 0.85) end
                    if bd.pre > 0  then GameTooltip:AddLine(string.format("  Cadena previa: |cFFFFAA00%d|r", bd.pre), 0.85, 0.85, 0.85) end
                end
                AppendZoneAuctionTooltip(GameTooltip, meta)
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cFF46DCC8Pulsa Abrir|r para cargar esta zona en Polestar", 0.75, 0.85, 0.95)
            else
                GameTooltip:AddLine(string.format("Progress: |cFFFFFFFF%d / %d|r (%d%%)", bd.done, totalQ, pct), 0.9, 0.9, 0.9)
                if bd.active > 0 then
                    GameTooltip:AddLine(string.format("|cFF46DCC8You already have %d active quests in this zone!|r", bd.active))
                end
                GameTooltip:AddLine(string.format("Available now: |cFF44FF44%d|r", bd.avail), 0.9, 0.9, 0.9)
                if (bd.opt + bd.high + bd.grey + bd.pre) > 0 then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("|cFFE8C258Hidden by your filters:|r")
                    if bd.opt > 0  then GameTooltip:AddLine(string.format("  Opt / Elites: |cFFBB88FF%d|r", bd.opt), 0.85, 0.85, 0.85) end
                    if bd.high > 0 then GameTooltip:AddLine(string.format("  High-level: |cFFFF8020%d|r", bd.high), 0.85, 0.85, 0.85) end
                    if bd.grey > 0 then GameTooltip:AddLine(string.format("  Grey: |cFF999999%d|r", bd.grey), 0.85, 0.85, 0.85) end
                    if bd.pre > 0  then GameTooltip:AddLine(string.format("  Missing pre: |cFFFFAA00%d|r", bd.pre), 0.85, 0.85, 0.85) end
                end
                AppendZoneAuctionTooltip(GameTooltip, meta)
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("|cFF46DCC8Click Open|r to load this zone in Polestar", 0.75, 0.85, 0.95)
            end
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        local bg = self._isSame and COL_CARD_SAME or COL_CARD
        self:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
        local br = self._isSame and { 0.91, 0.76, 0.34, 0.45 } or { 0.16, 0.22, 0.34, 0.65 }
        self:SetBackdropBorderColor(br[1], br[2], br[3], br[4])
        GameTooltip:Hide()
    end)

    rowPool[index] = row
    return row
end

-- Helper: get rich active quests for the current zone (with level, completion state, and live objectives)
local function GetCurrentZoneActiveQuestsDetailed()
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMeta = MM.GetZoneMetaByFacMap(myFac, curMap)
    local curZoneName = (curMeta and curMeta.zoneName) or (GetRealZoneText and GetRealZoneText()) or ""
    local metaQuests = (curMeta and curMeta.questLevels) or {}

    local list = {}
    local seen = {}

    local function readObjectives(qId)
        local objs = {}
        local doneCount, totalCount = 0, 0
        if C_QuestLog and C_QuestLog.GetQuestObjectives then
            local ok, res = pcall(C_QuestLog.GetQuestObjectives, qId)
            if ok and type(res) == "table" then
                for _, o in ipairs(res) do
                    if o and o.text then
                        objs[#objs + 1] = { text = o.text, finished = o.finished == true }
                        if o.numRequired and o.numRequired > 0 then
                            doneCount = doneCount + (o.numFulfilled or 0)
                            totalCount = totalCount + o.numRequired
                        end
                    end
                end
            end
        end
        return objs, doneCount, totalCount
    end

    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local num = C_QuestLog.GetNumQuestLogEntries() or 0
        local currentHeader = ""
        for i = 1, num do
            local info = C_QuestLog.GetInfo(i)
            if info then
                if info.isHeader then
                    currentHeader = info.title or ""
                elseif info.questID and info.questID > 0 and not info.isHidden then
                    local qId = info.questID
                    if not seen[qId] and (metaQuests[qId] or (curZoneName ~= "" and currentHeader == curZoneName)) then
                        seen[qId] = true
                        local isComplete = C_QuestLog.IsComplete and C_QuestLog.IsComplete(qId) == true
                        local objs, dCnt, tCnt = readObjectives(qId)
                        list[#list + 1] = {
                            id         = qId,
                            title      = info.title or tostring(qId),
                            level      = info.level or metaQuests[qId] or 0,
                            isComplete = isComplete,
                            objs       = objs,
                            doneCount  = dCnt,
                            totalCount = tCnt,
                        }
                    end
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local num = GetNumQuestLogEntries() or 0
        local currentHeader = ""
        for i = 1, num do
            local title, level, _, isHeader, _, isComplete, _, qId = GetQuestLogTitle(i)
            if isHeader then
                currentHeader = title or ""
            elseif qId and qId > 0 then
                if not seen[qId] and (metaQuests[qId] or (curZoneName ~= "" and currentHeader == curZoneName)) then
                    seen[qId] = true
                    local objs, dCnt, tCnt = readObjectives(qId)
                    list[#list + 1] = {
                        id         = qId,
                        title      = title or tostring(qId),
                        level      = level or metaQuests[qId] or 0,
                        isComplete = (isComplete == 1 or isComplete == true),
                        objs       = objs,
                        doneCount  = dCnt,
                        totalCount = tCnt,
                    }
                end
            end
        end
    end

    -- Ready-to-turn-in quests first, then by title
    table.sort(list, function(a, b)
        if a.isComplete ~= b.isComplete then return a.isComplete end
        return a.title < b.title
    end)
    return list, curZoneName
end

local function GetQuestLevelColorHex(qlvl, playerLvl)
    if not qlvl or qlvl <= 0 then return "FF9AA4B2" end
    local greyMax = MM.GetGreyMaxLevel and MM.GetGreyMaxLevel(playerLvl) or 0
    if qlvl <= greyMax then return "FF888888"
    elseif qlvl <= (playerLvl - 3) then return "FF44FF44"
    elseif qlvl <= (playerLvl + 2) then return "FFFFFF00"
    elseif qlvl <= (playerLvl + 4) then return "FFFF8020"
    else return "FFFF4444" end
end

local emptyActiveText = scrollChild:CreateFontString(nil, "OVERLAY", "GameFontNormal")
emptyActiveText:SetPoint("TOP", scrollChild, "TOP", 0, -40)
emptyActiveText:SetWidth(380)
emptyActiveText:SetJustifyH("CENTER")
emptyActiveText:SetTextColor(0.58, 0.65, 0.75)
emptyActiveText:Hide()

-- Pool of reusable active-quest row cards (Tab 2: Active Here)
local activeRowPool = {}
local function GetOrCreateActiveRow(index)
    local row = activeRowPool[index]
    if row then return row end

    row = CreateFrame("Button", nil, scrollChild, "BackdropTemplate")
    row:SetSize(428, 36)
    ApplyBox(row, COL_CARD, { 0.16, 0.22, 0.34, 0.65 })

    local lvlTag = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lvlTag:SetPoint("LEFT", row, "LEFT", 8, 0)
    lvlTag:SetWidth(32)
    lvlTag:SetJustifyH("CENTER")
    row.lvlTag = lvlTag

    local titleLbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titleLbl:SetPoint("LEFT", lvlTag, "RIGHT", 4, 0)
    titleLbl:SetWidth(205)
    titleLbl:SetJustifyH("LEFT")
    titleLbl:SetWordWrap(false)
    row.titleLbl = titleLbl

    local delBtn = CreatePillButton(row, 24, 22, "X")
    delBtn:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    delBtn._accent = COL_DANGER
    delBtn:SetActiveStyle(true, COL_DANGER)
    row.delBtn = delBtn

    local goBtn = CreatePillButton(row, 44, 22, isSpanish and "Ir" or "Go")
    goBtn:SetPoint("RIGHT", delBtn, "LEFT", -5, 0)
    goBtn._accent = COL_GOLD
    goBtn:SetActiveStyle(true, COL_GOLD)
    row.goBtn = goBtn

    local statusLbl = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    statusLbl:SetPoint("RIGHT", goBtn, "LEFT", -10, 0)
    statusLbl:SetWidth(86)
    statusLbl:SetJustifyH("RIGHT")
    row.statusLbl = statusLbl

    row:SetScript("OnEnter", function(self)
        self:SetBackdropColor(COL_CARD_HOVER[1], COL_CARD_HOVER[2], COL_CARD_HOVER[3], COL_CARD_HOVER[4])
        self:SetBackdropBorderColor(COL_TEAL[1], COL_TEAL[2], COL_TEAL[3], 0.90)
        local q = self._qData
        if q then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine("|cFFE8C258" .. q.title .. "|r  |cFF9AA4B2(Lv. " .. tostring(q.level) .. ")|r")
            if q.isComplete then
                GameTooltip:AddLine(isSpanish and "|cFF44FF44Lista para entregar!|r" or "|cFF44FF44Ready to turn in!|r")
            end
            if type(q.objs) == "table" and #q.objs > 0 then
                for _, o in ipairs(q.objs) do
                    if o.finished then
                        GameTooltip:AddLine("  |cFF44FF44[OK]|r " .. o.text, 0.7, 0.95, 0.7, true)
                    else
                        GameTooltip:AddLine("  - " .. o.text, 0.9, 0.9, 0.9, true)
                    end
                end
            end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(isSpanish and "|cFF46DCC8Clic o 'Ir':|r apunta la flecha de Polestar a esta mision" or "|cFF46DCC8Click or 'Go':|r jump Polestar's arrow to this quest", 0.75, 0.85, 0.95)
            GameTooltip:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        local bg = self._isDone and { 0.06, 0.14, 0.10, 0.92 } or COL_CARD
        local br = self._isDone and { 0.27, 0.86, 0.55, 0.55 } or { 0.16, 0.22, 0.34, 0.65 }
        self:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
        self:SetBackdropBorderColor(br[1], br[2], br[3], br[4])
        GameTooltip:Hide()
    end)

    activeRowPool[index] = row
    return row
end

-- Refresh entire UI state + zone list
local function RefreshUI()
    local cfg = MM.GetSettings()
    local lvl = (UnitLevel and UnitLevel("player")) or 1
    if not lvl or lvl < 1 then lvl = 1 end
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local facLabel = isSpanish and (myFac == "Alliance" and "Alianza" or "Horda") or myFac

    playerBadge:SetText(string.format("%s %d  |  %s", isSpanish and "Nv." or "Lv.", lvl, facLabel))

    -- Update Mode buttons (Unified Polestar Gold = active, Polestar Blue = inactive)
    btnModeNormal:SetActiveStyle(cfg.mode == "normal", COL_GOLD)
    btnModeOrange:SetActiveStyle(cfg.mode == "orange", COL_GOLD)
    btnModeAll:SetActiveStyle(cfg.mode == "all", COL_GOLD)

    -- Update LED Toggle buttons (Unified Polestar Gold = ON, Polestar Blue = OFF)
    btnAuto:SetActiveStyle(cfg.autoOpen, COL_GOLD)
    btnAutoHere:SetActiveStyle(cfg.autoAimHere, COL_GOLD)
    btnElites:SetActiveStyle(cfg.elites, COL_GOLD)
    btnSafeMobs:SetActiveStyle(cfg.safeMobs, COL_GOLD)
    btnNav3D:SetActiveStyle(cfg.nav3D, COL_GOLD)
    btnHideArrow:SetActiveStyle(cfg.hidePolestarArrow, COL_GOLD)

    -- Update Sort Mode pill (Unified Polestar Gold / Blue)
    if cfg.sameContFirst then
        btnSortMode.label:SetText(isSpanish and "Orden: Mi continente" or "Sort: My continent")
        btnSortMode._accent = COL_GOLD
        btnSortMode:SetActiveStyle(true, COL_GOLD)
    else
        btnSortMode.label:SetText(isSpanish and "Orden: Mas misiones" or "Sort: Most quests")
        btnSortMode._accent = COL_GOLD
        btnSortMode:SetActiveStyle(false, COL_GOLD)
    end

    -- Refresh live quest counts
    MM.RefreshAllZones(false)

    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local curCont = MM.GetContinentKey(curMap)
    local ranked = MM.GetRankedZones(myFac, curCont, cfg.sameContFirst)
    local activeHere, curZoneName = GetCurrentZoneActiveQuestsDetailed()

    local readyCount = 0
    local firstReadyQuest = nil
    for _, q in ipairs(activeHere) do
        if q.isComplete then
            readyCount = readyCount + 1
            if not firstReadyQuest then firstReadyQuest = q end
        end
    end

    -- Update Tab pills
    btnTabRadar.label:SetText(string.format(isSpanish and "Radar de Mapas (%d)" or "Map Radar (%d)", #ranked))
    btnTabRadar:SetActiveStyle(currentTab == "radar", COL_GOLD)

    if readyCount > 0 then
        btnTabActive.label:SetText(string.format(
            isSpanish and "Mis Misiones (%d | |cFF44FF44%d!|r)" or "Active Here (%d | |cFF44FF44%d!|r)",
            #activeHere, readyCount
        ))
    else
        btnTabActive.label:SetText(string.format(isSpanish and "Mis Misiones (%d)" or "Active Here (%d)", #activeHere))
    end
    btnTabActive:SetActiveStyle(currentTab == "active", COL_GOLD)

    -- Hide all pooled rows first
    for _, r in ipairs(rowPool) do r:Hide() end
    for _, r in ipairs(activeRowPool) do r:Hide() end
    emptyActiveText:Hide()

    local yOffset = 0
    if currentTab == "radar" then
        btnSortMode:Show()
        btnTurnInReady:Hide()
        for i, m in ipairs(ranked) do
            local row = GetOrCreateRow(i)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, -yOffset)

            local isSame = (curCont ~= nil and m.continent == curCont)
            row._isSame = isSame
            row._meta = m
            local bg = isSame and COL_CARD_SAME or COL_CARD
            local br = isSame and { 0.91, 0.76, 0.34, 0.45 } or { 0.16, 0.22, 0.34, 0.65 }
            row:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
            row:SetBackdropBorderColor(br[1], br[2], br[3], br[4])

            local cTag = MM.FormatContinentTag(m.continent) or "--"
            if isSame then
                row.contTag:SetText("|cFFE8C258[" .. cTag .. "]|r")
            else
                row.contTag:SetText("|cFF6F7E99[" .. cTag .. "]|r")
            end

            if m.zone == curMap then
                row.nameLbl:SetText("|cFF46DCC8" .. m.zoneName .. "|r")
            else
                row.nameLbl:SetText("|cFFFFFFFF" .. m.zoneName .. "|r")
            end

            row.lvlLbl:SetText(string.format("[%d-%d]", m.minLevel, m.maxLevel))

            local parts = {}
            if (m.lastOrange or 0) > 0 then parts[#parts + 1] = "|cFFFF8020" .. m.lastOrange .. "|r" end
            if (m.lastYellow or 0) > 0 then parts[#parts + 1] = "|cFFFFFF00" .. m.lastYellow .. "|r" end
            if (m.lastGreen or 0) > 0 then parts[#parts + 1] = "|cFF44FF44" .. m.lastGreen .. "|r" end
            if (m.lastGrey or 0) > 0 then parts[#parts + 1] = "|cFF999999" .. m.lastGrey .. "|r" end
            row.countLbl:SetText(string.format("|cFFFFD040%d|r (%s)", m.lastTotal or 0, table.concat(parts, "/")))

            local metaRef = m
            local function openThis()
                local ok = MM.OpenZoneGuideInPolestar(metaRef)
                if ok then
                    DEFAULT_CHAT_FRAME:AddMessage((isSpanish and "|cFFFFB020[Magic Magnat]|r Guia abierta: |cFFFFFFFF" or "|cFFFFB020[Magic Magnat]|r Opened guide: |cFFFFFFFF") .. metaRef.zoneName .. "|r")
                end
            end
            row:SetScript("OnClick", nil)
            row.openBtn:SetScript("OnClick", openThis)

            row:Show()
            yOffset = yOffset + 38
        end
    else
        btnSortMode:Hide()
        if readyCount > 0 and firstReadyQuest then
            btnTurnInReady.label:SetText(string.format(
                isSpanish and "Entregar listas (%d)" or "Turn in ready (%d)",
                readyCount
            ))
            btnTurnInReady:SetActiveStyle(true, COL_READY)
            btnTurnInReady:SetScript("OnClick", function()
                local ok = MM.JumpToQuestInCurrentZone(firstReadyQuest.id, true)
                if ok then
                    DEFAULT_CHAT_FRAME:AddMessage(string.format(
                        isSpanish and "|cFFFFB020[Magic Magnat]|r Yendo a entregar: |cFF44FF44%s|r" or "|cFFFFB020[Magic Magnat]|r Heading to turn in: |cFF44FF44%s|r",
                        firstReadyQuest.title
                    ))
                end
            end)
            btnTurnInReady:Show()
        else
            btnTurnInReady:Hide()
        end
        if #activeHere == 0 then
            emptyActiveText:SetText(isSpanish
                and ("No tienes misiones activas en " .. (curZoneName ~= "" and curZoneName or "este mapa") .. ".")
                or  ("You have no active quests in " .. (curZoneName ~= "" and curZoneName or "this zone") .. "."))
            emptyActiveText:Show()
            yOffset = 80
        else
            for i, q in ipairs(activeHere) do
                local row = GetOrCreateActiveRow(i)
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, -yOffset)

                row._qData = q
                row._isDone = q.isComplete
                local bg = q.isComplete and { 0.06, 0.14, 0.10, 0.92 } or COL_CARD
                local br = q.isComplete and { 0.27, 0.86, 0.55, 0.55 } or { 0.16, 0.22, 0.34, 0.65 }
                row:SetBackdropColor(bg[1], bg[2], bg[3], bg[4])
                row:SetBackdropBorderColor(br[1], br[2], br[3], br[4])

                local hex = GetQuestLevelColorHex(q.level, lvl)
                row.lvlTag:SetText("|c" .. hex .. "[" .. tostring(q.level) .. "]|r")
                row.titleLbl:SetText("|cFFFFFFFF" .. q.title .. "|r")

                if q.isComplete then
                    row.statusLbl:SetText(isSpanish and "|cFF44FF44Lista!|r" or "|cFF44FF44Ready!|r")
                elseif q.totalCount and q.totalCount > 0 then
                    row.statusLbl:SetText(string.format("|cFFFFD040%d/%d|r", q.doneCount or 0, q.totalCount))
                else
                    row.statusLbl:SetText(isSpanish and "|cFF9AA4B2En curso|r" or "|cFF9AA4B2Active|r")
                end

                local qRef = q
                local function goThis()
                    local ok, reason = MM.JumpToQuestInCurrentZone(qRef.id, qRef.isComplete)
                    if ok then
                        DEFAULT_CHAT_FRAME:AddMessage(string.format(
                            isSpanish and "|cFFFFB020[Magic Magnat]|r Saltando a: |cFFFFFFFF%s|r" or "|cFFFFB020[Magic Magnat]|r Jumping to: |cFFFFFFFF%s|r",
                            qRef.title
                        ))
                    else
                        DEFAULT_CHAT_FRAME:AddMessage(string.format(
                            isSpanish and "|cFFFFB020[Magic Magnat]|r '%s' es una mision fuera de ruta de Polestar (usa Free Mode si quieres guiarla)."
                                      or  "|cFFFFB020[Magic Magnat]|r '%s' is outside Polestar's route data (use Free Mode to route it).",
                            qRef.title
                        ))
                    end
                end
                row:SetScript("OnClick", goThis)
                row.goBtn:SetScript("OnClick", goThis)

                row.delBtn:SetScript("OnClick", function()
                    local popup = StaticPopup_Show("MAGICMAGNAT_ABANDON_ONE", qRef.title)
                    if popup then
                        popup.data = { id = qRef.id, title = qRef.title }
                    end
                end)

                row:Show()
                yOffset = yOffset + 40
            end
        end
    end

    scrollChild:SetHeight(math.max(1, yOffset))

    local curMeta = MM.GetZoneMetaByFacMap(myFac, curMap)
    if curMeta then
        footerText:SetText(string.format(
            isSpanish and "Mapa actual: |cFF46DCC8%s|r (%d misiones)" or "Current map: |cFF46DCC8%s|r (%d quests)",
            curMeta.zoneName, curMeta.lastTotal or 0
        ))
    else
        footerText:SetText(isSpanish and "Pulsa Abrir en cualquier mapa para cargar su guia en Polestar." or "Click Open on any map to load its guide in Polestar.")
    end
end

-- Wire Option Buttons
btnModeNormal:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.mode = "normal"
    MM.RefreshAllZones(true, true)
    RefreshUI()
end)

btnModeOrange:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.mode = "orange"
    MM.RefreshAllZones(true, true)
    RefreshUI()
end)

btnModeAll:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.mode = "all"
    MM.RefreshAllZones(true, true)
    RefreshUI()
end)

btnAuto:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.autoOpen = not cfg.autoOpen
    RefreshUI()
end)

btnAutoHere:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.autoAimHere = not cfg.autoAimHere
    if cfg.autoAimHere and Polestar and Polestar.Engine and Polestar.Engine.GetWhileHere and Polestar.Engine.AimWhileHere then
        local ok, h = pcall(Polestar.Engine.GetWhileHere)
        if ok and type(h) == "table" and not h.aimed then
            pcall(Polestar.Engine.AimWhileHere, 1)
        end
    end
    RefreshUI()
end)

btnAutoHere:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Auto-flecha 'Ya que estas aqui'|r" or "|cFFE8C258Auto-aim 'While you're here'|r")
    GameTooltip:AddLine(isSpanish
        and "Apunta automaticamente la flecha 3D de Polestar al objetivo emergente de 'Ya que estas aqui...' y vuelve a tu paso principal al terminarlo."
        or  "Automatically aims Polestar's 3D arrow to emerging 'While you're here...' objectives and returns to your main step once done.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnAutoHere:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

btnElites:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.elites = not cfg.elites
    MM.RefreshAllZones(true, true)
    RefreshUI()
end)

btnElites:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFBB88FFMisiones Opcionales y Elites|r" or "|cFFBB88FFOptional & Elite Quests|r")
    GameTooltip:AddLine(isSpanish
        and "Activalo para incluir cadenas opcionales, de grupo o elites que Polestar oculta por defecto."
        or  "Enable to include optional side chains, group quests, and elite quests that Polestar skips by default.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnElites:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

btnSafeMobs:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.safeMobs = not cfg.safeMobs
    MM.RefreshAllZones(true, true)
    RefreshUI()
end)

btnSafeMobs:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Solo monstruos de mi nivel|r" or "|cFFE8C258My-Level Mobs Only|r")
    GameTooltip:AddLine(isSpanish
        and "En misiones con varias zonas de spawn, oculta zonas con bichos muy altos o alternativas peligrosas para que la flecha y 'Ya que estas aqui' te manden siempre a bichos de tu nivel."
        or  "For quests with multiple spawn zones, filters out higher-level or unsafe alternative spots so the arrow and 'While you're here' always send you to mobs around your level.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnSafeMobs:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

btnNav3D:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.nav3D = not cfg.nav3D
    if MM.ApplyNav3D then MM.ApplyNav3D(true) end
    RefreshUI()
end)

btnNav3D:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Navegacion 3D nativa (Blizzard)|r" or "|cFFE8C258Native 3D Navigation (Blizzard)|r")
    GameTooltip:AddLine(isSpanish
        and "Activa el pin 3D nativo de Blizzard (showInGameNavigation) y lo sincroniza automaticamente con el paso actual de la guia (mision activa o waypoint).\nTe guia con altura, cuevas y bichos en movimiento. Puedes ocultar la flecha de Polestar si quieres."
        or  "Enables Blizzard's native 3D pin (showInGameNavigation) and auto-syncs it to your current guide step (active quest or waypoint).\nTracks elevation, caves, and moving mobs.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnNav3D:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

btnHideArrow:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.hidePolestarArrow = not cfg.hidePolestarArrow
    if MM.ApplyHideArrow then MM.ApplyHideArrow() end
    RefreshUI()
end)

btnHideArrow:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Ocultar flecha de Polestar|r" or "|cFFE8C258Hide Polestar Arrow|r")
    GameTooltip:AddLine(isSpanish
        and "Oculta o vuelve a mostrar la flecha de Polestar de forma independiente, para usar solo el rombo 3D de Blizzard o ambos a la vez."
        or  "Independently hides or restores Polestar's arrow so you can use only Blizzard's 3D pin or both together.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnHideArrow:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

btnOpenCur:SetScript("OnClick", function()
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local meta = MM.GetZoneMetaByFacMap(myFac, curMap)
    if meta then
        MM.OpenZoneGuideInPolestar(meta)
        DEFAULT_CHAT_FRAME:AddMessage((isSpanish and "|cFFFFB020[Magic Magnat]|r Guia abierta: |cFFFFFFFF" or "|cFFFFB020[Magic Magnat]|r Opened guide: |cFFFFFFFF") .. meta.zoneName .. "|r")
    else
        DEFAULT_CHAT_FRAME:AddMessage(isSpanish
            and "|cFFFFB020[Magic Magnat]|r No hay guia In-Site para tu mapa actual."
            or  "|cFFFFB020[Magic Magnat]|r No In-Site guide for your current map.")
    end
end)

btnRefresh:SetScript("OnClick", function()
    RefreshUI()
end)

btnTabRadar:SetScript("OnClick", function()
    currentTab = "radar"
    scrollFrame:SetVerticalScroll(0)
    RefreshUI()
end)

btnTabActive:SetScript("OnClick", function()
    currentTab = "active"
    scrollFrame:SetVerticalScroll(0)
    RefreshUI()
end)

StaticPopupDialogs["MAGICMAGNAT_ABANDON_ONE"] = {
    text = isSpanish
        and "Abandonar la mision:\n%s?"
        or  "Abandon quest:\n%s?",
    button1 = isSpanish and "Abandonar" or "Abandon",
    button2 = isSpanish and "Cancelar" or "Cancel",
    OnAccept = function(_, data)
        if type(data) == "table" and data.id then
            AbandonQuestList({ data }, data.title or "")
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Auto-refresh UI live if Quest Log updates while the window is open
local uiLiveEv = CreateFrame("Frame")
uiLiveEv:RegisterEvent("QUEST_LOG_UPDATE")
uiLiveEv:RegisterEvent("ZONE_CHANGED_NEW_AREA")
uiLiveEv:SetScript("OnEvent", function()
    if frame:IsShown() then
        RefreshUI()
    end
end)

btnSortMode:SetScript("OnClick", function()
    local cfg = MM.GetSettings()
    cfg.sameContFirst = not cfg.sameContFirst
    RefreshUI()
end)

btnSortMode:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Orden del Radar|r" or "|cFFE8C258Map Radar Sort|r")
    GameTooltip:AddLine(isSpanish
        and "Cambia entre:\n- Mi continente: primero tu continente (de mas a menos misiones).\n- Mas misiones: todo Azeroth ordenado de mas a menos misiones."
        or  "Switch between:\n- My continent: your current continent first (most to fewest quests).\n- Most quests: all of Azeroth sorted strictly from most to fewest quests.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnSortMode:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- Collect active quests in Quest Log belonging to the current map (by guide quest list OR Quest Log zone header)
local function CollectCurrentZoneActiveQuests()
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local curMeta = MM.GetZoneMetaByFacMap(myFac, curMap)
    local curZoneName = (curMeta and curMeta.zoneName) or (GetRealZoneText and GetRealZoneText()) or ""
    local metaQuests = (curMeta and curMeta.questLevels) or {}

    local toAbandon = {}
    local seen = {}

    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        local num = C_QuestLog.GetNumQuestLogEntries() or 0
        local currentHeader = ""
        for i = 1, num do
            local info = C_QuestLog.GetInfo(i)
            if info then
                if info.isHeader then
                    currentHeader = info.title or ""
                elseif info.questID and info.questID > 0 and not info.isHidden then
                    local qId = info.questID
                    if not seen[qId] and (metaQuests[qId] or (curZoneName ~= "" and currentHeader == curZoneName)) then
                        seen[qId] = true
                        toAbandon[#toAbandon + 1] = { id = qId, title = info.title or tostring(qId) }
                    end
                end
            end
        end
    elseif GetNumQuestLogEntries and GetQuestLogTitle then
        local num = GetNumQuestLogEntries() or 0
        local currentHeader = ""
        for i = 1, num do
            local title, _, _, isHeader, _, _, _, qId = GetQuestLogTitle(i)
            if isHeader then
                currentHeader = title or ""
            elseif qId and qId > 0 then
                if not seen[qId] and (metaQuests[qId] or (curZoneName ~= "" and currentHeader == curZoneName)) then
                    seen[qId] = true
                    toAbandon[#toAbandon + 1] = { id = qId, title = title or tostring(qId) }
                end
            end
        end
    end

    return toAbandon, curZoneName
end

local function AbandonQuestList(list, zoneName)
    local abandoned = 0
    for _, item in ipairs(list) do
        local qId = item.id
        if C_QuestLog and C_QuestLog.SetSelectedQuest and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest then
            pcall(function()
                C_QuestLog.SetSelectedQuest(qId)
                C_QuestLog.SetAbandonQuest()
                C_QuestLog.AbandonQuest()
                abandoned = abandoned + 1
            end)
        elseif GetNumQuestLogEntries and SelectQuestLogEntry and SetAbandonQuest and AbandonQuest then
            local num = GetNumQuestLogEntries() or 0
            for i = 1, num do
                local _, _, _, isHeader, _, _, _, entryId = GetQuestLogTitle(i)
                if not isHeader and entryId == qId then
                    pcall(function()
                        SelectQuestLogEntry(i)
                        SetAbandonQuest()
                        AbandonQuest()
                        abandoned = abandoned + 1
                    end)
                    break
                end
            end
        end
    end
    if isSpanish then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Magic Magnat]|r Abandonadas |cFFFF6666%d|r misiones activas de |cFFFFFFFF%s|r.",
            abandoned, zoneName or ""
        ))
    else
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cFFFFB020[Magic Magnat]|r Abandoned |cFFFF6666%d|r active quests for |cFFFFFFFF%s|r.",
            abandoned, zoneName or ""
        ))
    end
    C_Timer.After(0.35, function()
        MM.RefreshAllZones(false)
        if frame:IsShown() then RefreshUI() end
    end)
end

StaticPopupDialogs["MAGICMAGNAT_ABANDON_ZONE"] = {
    text = isSpanish
        and "Abandonar las %d misiones activas de %s?\n\nEsta accion no se puede deshacer."
        or  "Abandon all %d active quests for %s?\n\nThis action cannot be undone.",
    button1 = isSpanish and "Abandonar todas" or "Abandon all",
    button2 = isSpanish and "Cancelar" or "Cancel",
    OnAccept = function(_, data)
        if type(data) == "table" and type(data.list) == "table" then
            AbandonQuestList(data.list, data.zoneName)
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

btnAbandonZone:SetScript("OnClick", function()
    local list, zoneName = CollectCurrentZoneActiveQuests()
    if #list == 0 then
        DEFAULT_CHAT_FRAME:AddMessage(isSpanish
            and ("|cFFFFB020[Magic Magnat]|r No tienes misiones activas de " .. (zoneName ~= "" and zoneName or "esta zona") .. " para abandonar.")
            or  ("|cFFFFB020[Magic Magnat]|r You have no active quests for " .. (zoneName ~= "" and zoneName or "this zone") .. " to abandon."))
        return
    end
    local popup = StaticPopup_Show("MAGICMAGNAT_ABANDON_ZONE", #list, zoneName)
    if popup then
        popup.data = { list = list, zoneName = zoneName }
    end
end)

btnAbandonZone:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFFF6666Abandonar misiones de este mapa|r" or "|cFFFF6666Abandon current zone quests|r")
    GameTooltip:AddLine(isSpanish
        and "Abandona solo las misiones activas de tu mapa actual.\nPide confirmacion antes de borrar nada."
        or  "Abandons only active quests belonging to your current map.\nAsks confirmation before abandoning.", 0.85, 0.85, 0.85, true)
    GameTooltip:Show()
end)
btnAbandonZone:HookScript("OnLeave", function()
    GameTooltip:Hide()
end)

frame:SetScript("OnShow", function()
    local cfg = MM.GetSettings()
    if type(cfg.uiPos) == "table" and cfg.uiPos.point then
        frame:ClearAllPoints()
        frame:SetPoint(cfg.uiPos.point, UIParent, cfg.uiPos.relPoint or cfg.uiPos.point, cfg.uiPos.x or 0, cfg.uiPos.y or 0)
    end
    RefreshUI()
end)

MM.ToggleUI = function()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

-- =============================================================================
-- Minimap Button (LibDataBroker-1.1 + LibDBIcon-1.0 with Shape-Aware Fallback)
-- Supports round, square, corner-shaped, resized minimaps & button collectors!
-- =============================================================================
local function PopulateMinimapTooltip(tt)
    tt:AddLine("|cFFE8C258Magic Magnat|r |cFF46DCC8In-Site Guide|r")
    local curMap = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local myFac = (UnitFactionGroup and UnitFactionGroup("player")) or "Alliance"
    local meta = MM.GetZoneMetaByFacMap(myFac, curMap)
    if meta then
        tt:AddLine(string.format(
            isSpanish and "%s: |cFFFFD040%d|r misiones disponibles" or "%s: |cFFFFD040%d|r quests available",
            meta.zoneName, meta.lastTotal or 0
        ), 0.9, 0.9, 0.9)
    end
    local activeList = GetCurrentZoneActiveQuestsDetailed()
    local rdy = 0
    for _, q in ipairs(activeList) do
        if q.isComplete then rdy = rdy + 1 end
    end
    if rdy > 0 then
        tt:AddLine(string.format(
            isSpanish and "|cFF44FF44%d misiones listas para entregar aqui!|r" or "|cFF44FF44%d quests ready to turn in here!|r",
            rdy
        ))
    end
    tt:AddLine(" ")
    if isSpanish then
        tt:AddLine("|cFF46DCC8Clic Izq:|r Abrir panel de mapas y opciones", 0.85, 0.85, 0.85)
        tt:AddLine("|cFF46DCC8Clic Der:|r Abrir guia del mapa actual", 0.85, 0.85, 0.85)
        tt:AddLine("|cFF9AA4B2Arrastrar:|r Mover boton alrededor del minimapa", 0.7, 0.7, 0.7)
    else
        tt:AddLine("|cFF46DCC8Left-Click:|r Toggle map radar & options", 0.85, 0.85, 0.85)
        tt:AddLine("|cFF46DCC8Right-Click:|r Open current zone guide", 0.85, 0.85, 0.85)
        tt:AddLine("|cFF9AA4B2Drag:|r Reposition around minimap", 0.7, 0.7, 0.7)
    end
end

-- Standard quadrant shape table (matches LibDBIcon-1.0 for GetMinimapShape())
local MINIMAP_SHAPES = {
    ["ROUND"]                 = { true,  true,  true,  true  },
    ["SQUARE"]                = { false, false, false, false },
    ["CORNER-TOPLEFT"]        = { false, false, false, true  },
    ["CORNER-TOPRIGHT"]       = { false, false, true,  false },
    ["CORNER-BOTTOMLEFT"]     = { false, true,  false, false },
    ["CORNER-BOTTOMRIGHT"]    = { true,  false, false, false },
    ["SIDE-LEFT"]             = { false, true,  false, true  },
    ["SIDE-RIGHT"]            = { true,  false, true,  false },
    ["SIDE-TOP"]              = { false, false, true,  true  },
    ["SIDE-BOTTOM"]           = { true,  true,  false, false },
    ["TRICORNER-TOPLEFT"]     = { false, true,  true,  true  },
    ["TRICORNER-TOPRIGHT"]    = { true,  false, true,  true  },
    ["TRICORNER-BOTTOMLEFT"]  = { true,  true,  false, true  },
    ["TRICORNER-BOTTOMRIGHT"] = { true,  true,  true,  false },
}

local ldbIconLib = nil
local fallbackBtn = nil

local function UpdateFallbackMinimapPos(angle)
    if not fallbackBtn or not Minimap then return end
    local rad = math.rad(angle or 220)
    local x, y = math.cos(rad), math.sin(rad)
    local q = 1
    if x < 0 then q = q + 1 end
    if y > 0 then q = q + 2 end

    local shape = (GetMinimapShape and GetMinimapShape()) or "ROUND"
    local quadTable = MINIMAP_SHAPES[shape] or MINIMAP_SHAPES["ROUND"]

    local w = (Minimap:GetWidth() / 2) + 5
    local h = (Minimap:GetHeight() / 2) + 5
    if quadTable[q] then
        x, y = x * w, y * h
    else
        local diagW = math.sqrt(2 * (w * w)) - 10
        local diagH = math.sqrt(2 * (h * h)) - 10
        x = math.max(-w, math.min(x * diagW, w))
        y = math.max(-h, math.min(y * diagH, h))
    end

    fallbackBtn:ClearAllPoints()
    fallbackBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function CreateFallbackMinimapButton()
    if fallbackBtn then return end
    local btn = CreateFrame("Button", "MagicMagnatMinimapBtn", Minimap)
    btn:SetSize(31, 31)
    btn:SetFrameStrata("MEDIUM")
    btn:SetFrameLevel(8)
    btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    btn:RegisterForDrag("LeftButton")

    local miniBg = btn:CreateTexture(nil, "BACKGROUND")
    miniBg:SetSize(21, 21)
    miniBg:SetPoint("CENTER", 0, 1)
    miniBg:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    miniBg:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local miniBorder = btn:CreateTexture(nil, "OVERLAY")
    miniBorder:SetSize(53, 53)
    miniBorder:SetPoint("TOPLEFT", 0, 0)
    miniBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    btn:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            local cfg = MM.GetSettings()
            cfg.minimapAngle = angle
            UpdateFallbackMinimapPos(angle)
        end)
    end)

    btn:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    btn:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            btnOpenCur:Click()
        else
            MM.ToggleUI()
        end
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        PopulateMinimapTooltip(GameTooltip)
        GameTooltip:Show()
    end)

    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    if Minimap and Minimap.HookScript then
        Minimap:HookScript("OnSizeChanged", function()
            local cfg = MM.GetSettings()
            UpdateFallbackMinimapPos(cfg.minimapAngle or 220)
        end)
    end

    fallbackBtn = btn
end

MM.UpdateMinimapVisibility = function()
    local cfg = MM.GetSettings()
    if ldbIconLib then
        cfg.minimap = cfg.minimap or {}
        cfg.minimap.hide = cfg.hideMinimap and true or false
        if cfg.hideMinimap then
            ldbIconLib:Hide("MagicMagnat")
        else
            ldbIconLib:Show("MagicMagnat")
        end
    elseif fallbackBtn then
        if cfg.hideMinimap then
            fallbackBtn:Hide()
        else
            fallbackBtn:Show()
        end
    end
end

local function InitMinimapButton()
    local cfg = MM.GetSettings()
    cfg.minimap = cfg.minimap or {}
    if cfg.minimap.minimapPos == nil then
        cfg.minimap.minimapPos = cfg.minimapAngle or 220
    end
    cfg.minimap.hide = cfg.hideMinimap and true or false

    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    local LDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)

    if LDB and LDBIcon then
        local dataObj = LDB:GetDataObjectByName("MagicMagnat") or LDB:NewDataObject("MagicMagnat", {
            type = "launcher",
            text = "Magic Magnat",
            icon = "Interface\\Icons\\INV_Misc_Map_01",
            OnClick = function(_, button)
                if button == "RightButton" then
                    btnOpenCur:Click()
                else
                    MM.ToggleUI()
                end
            end,
            OnTooltipShow = function(tt)
                PopulateMinimapTooltip(tt)
            end,
        })
        if not LDBIcon:IsRegistered("MagicMagnat") then
            LDBIcon:Register("MagicMagnat", dataObj, cfg.minimap)
        end
        ldbIconLib = LDBIcon
        MM.UpdateMinimapVisibility()
    else
        CreateFallbackMinimapButton()
        UpdateFallbackMinimapPos(cfg.minimapAngle or 220)
        MM.UpdateMinimapVisibility()
        C_Timer.After(1.0, function()
            UpdateFallbackMinimapPos(cfg.minimapAngle or 220)
        end)
    end
end

local uiInit = CreateFrame("Frame")
uiInit:RegisterEvent("PLAYER_LOGIN")
uiInit:SetScript("OnEvent", function()
    InitMinimapButton()
end)

-- =============================================================================
-- Smart QuestFrame Cosmic Info Strip (explains why an offered quest was hidden)
-- =============================================================================
if QuestFrame and MM.ExplainHiddenQuest then
    local qHint = CreateFrame("Frame", "MagicMagnatQuestHintFrame", QuestFrame, "BackdropTemplate")
    qHint:SetPoint("TOPLEFT", QuestFrame, "BOTTOMLEFT", 6, -4)
    qHint:SetPoint("TOPRIGHT", QuestFrame, "BOTTOMRIGHT", -6, -4)
    qHint:SetHeight(42)
    qHint:SetFrameStrata("DIALOG")
    ApplyBox(qHint, COL_BG_DARK, COL_GOLD)
    qHint:Hide()

    local qHintIcon = qHint:CreateTexture(nil, "ARTWORK")
    qHintIcon:SetSize(22, 22)
    qHintIcon:SetPoint("LEFT", qHint, "LEFT", 10, 0)
    qHintIcon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    qHintIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local qHintText = qHint:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    qHintText:SetPoint("LEFT", qHintIcon, "RIGHT", 8, 0)
    qHintText:SetPoint("RIGHT", qHint, "RIGHT", -10, 0)
    qHintText:SetJustifyH("LEFT")
    qHintText:SetWordWrap(true)

    local HINT_COLORS = {
        optional = { 0.74, 0.55, 1.00, 1.00 },
        high     = { 1.00, 0.55, 0.18, 1.00 },
        grey     = { 0.62, 0.66, 0.74, 1.00 },
        offroute = { 0.275, 0.863, 0.784, 0.90 },
    }

    local qEv = CreateFrame("Frame")
    qEv:RegisterEvent("QUEST_DETAIL")
    qEv:RegisterEvent("QUEST_FINISHED")
    qEv:RegisterEvent("QUEST_COMPLETE")
    qEv:RegisterEvent("QUEST_GREETING")
    qEv:RegisterEvent("GOSSIP_SHOW")
    qEv:SetScript("OnEvent", function(_, event)
        if event ~= "QUEST_DETAIL" then
            qHint:Hide()
            return
        end
        local qId = GetQuestID and GetQuestID()
        local kind, msg = MM.ExplainHiddenQuest(qId)
        if kind and msg then
            local col = HINT_COLORS[kind] or COL_GOLD
            qHint:SetBackdropBorderColor(col[1], col[2], col[3], col[4])
            qHintText:SetText("|cFFE8C258Magic Magnat:|r " .. msg)
            qHint:Show()
        else
            qHint:Hide()
        end
    end)

    QuestFrame:HookScript("OnHide", function()
        qHint:Hide()
    end)
end
