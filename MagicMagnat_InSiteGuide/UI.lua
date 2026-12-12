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
local COL_TEXT_MAIN  = { 0.940, 0.945, 0.960, 1.00 }
local COL_TEXT_DIM   = { 0.620, 0.680, 0.780, 1.00 }

local function SetCol(dst, r, g, b, a)
    dst[1], dst[2], dst[3], dst[4] = r, g, b, a or 1
end

local function BlendOver(fg, bg, minA)
    local fa = (fg and fg[4]) or 1
    local br, bgc, bb = (bg and bg[1]) or 0.05, (bg and bg[2]) or 0.06, (bg and bg[3]) or 0.10
    local fr, fgc, fb = (fg and fg[1]) or br, (fg and fg[2]) or bgc, (fg and fg[3]) or bb
    local r = fr * fa + br * (1 - fa)
    local g = fgc * fa + bgc * (1 - fa)
    local b = fb * fa + bb * (1 - fa)
    return r, g, b, math.max(minA or 0.94, fa)
end

local function RgbToHex(c)
    local r = math.floor(math.max(0, math.min(1, (c and c[1]) or 1)) * 255 + 0.5)
    local g = math.floor(math.max(0, math.min(1, (c and c[2]) or 1)) * 255 + 0.5)
    local b = math.floor(math.max(0, math.min(1, (c and c[3]) or 1)) * 255 + 0.5)
    return string.format("%02X%02X%02X", r, g, b)
end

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
    lbl:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
    btn.label = lbl
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_GOLD
        self._accent = acc
        if active then
            self.bg:SetColorTexture(
                COL_BTN_OFF[1] * 0.55 + acc[1] * 0.24,
                COL_BTN_OFF[2] * 0.55 + acc[2] * 0.24,
                COL_BTN_OFF[3] * 0.55 + acc[3] * 0.24,
                0.96
            )
            self.topBar:SetColorTexture(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(acc[1], acc[2], acc[3])
        else
            self.bg:SetColorTexture(0, 0, 0, 0)
            self.topBar:SetColorTexture(0, 0, 0, 0)
            self.label:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self.bg:SetColorTexture(COL_CARD_HOVER[1], COL_CARD_HOVER[2], COL_CARD_HOVER[3], 0.65)
            self.label:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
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
    ApplyBox(btn, COL_BTN_OFF, COL_BORDER_DIM)

    local ledBg = btn:CreateTexture(nil, "ARTWORK")
    ledBg:SetSize(9, 9)
    ledBg:SetPoint("LEFT", btn, "LEFT", 10, 0)
    ledBg:SetColorTexture(0.02, 0.02, 0.03, 0.85)

    local led = btn:CreateTexture(nil, "OVERLAY")
    led:SetSize(7, 7)
    led:SetPoint("CENTER", ledBg, "CENTER", 0, 0)
    led:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.85)
    btn.led = led

    local lbl = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lbl:SetPoint("LEFT", ledBg, "RIGHT", 7, 0)
    lbl:SetPoint("RIGHT", btn, "RIGHT", -6, 0)
    lbl:SetJustifyH("LEFT")
    lbl:SetText(text)
    lbl:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
    btn.label = lbl
    btn._active = false

    btn.SetActiveStyle = function(self, active, accentColor)
        self._active = active
        local acc = accentColor or COL_GOLD
        self._accent = acc
        if active then
            self:SetBackdropColor(
                COL_BTN_OFF[1] * 0.65 + acc[1] * 0.22,
                COL_BTN_OFF[2] * 0.65 + acc[2] * 0.22,
                COL_BTN_OFF[3] * 0.65 + acc[3] * 0.22,
                0.96
            )
            self:SetBackdropBorderColor(acc[1], acc[2], acc[3], 0.82)
            self.led:SetColorTexture(acc[1], acc[2], acc[3], 1.0)
            self.label:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
        else
            self:SetBackdropColor(COL_BTN_OFF[1], COL_BTN_OFF[2], COL_BTN_OFF[3], COL_BTN_OFF[4])
            self:SetBackdropBorderColor(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.72)
            self.led:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.85)
            self.label:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self:SetBackdropColor(COL_CARD_HOVER[1], COL_CARD_HOVER[2], COL_CARD_HOVER[3], 0.98)
            self:SetBackdropBorderColor(COL_GOLD_DIM[1], COL_GOLD_DIM[2], COL_GOLD_DIM[3], 0.95)
            self.label:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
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
    lbl:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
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
            self.label:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
        else
            self.line:SetColorTexture(0, 0, 0, 0)
            self.label:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])
        end
    end

    btn:SetScript("OnEnter", function(self)
        if not self._active then
            self.label:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
            self.line:SetColorTexture(COL_GOLD_DIM[1], COL_GOLD_DIM[2], COL_GOLD_DIM[3], 0.65)
        end
    end)
    btn:SetScript("OnLeave", function(self)
        self:SetActiveStyle(self._active, self._accent)
    end)

    return btn
end

-- Main Window
local frame = CreateFrame("Frame", "MagicMagnatUIFrame", UIParent, "BackdropTemplate")
frame:SetSize(490, 564)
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
subText:SetText("|cFF46DCC8IN-SITE GUIDE|r  |cFF8E9BB0v1.5.15  -  Polestar Edition|r")

local playerBadge = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
playerBadge:SetPoint("RIGHT", header, "RIGHT", -40, 0)
playerBadge:SetTextColor(0.85, 0.88, 0.95)

-- Close Button
local closeBtn = CreatePillButton(header, 24, 24, "X")
closeBtn:SetPoint("RIGHT", header, "RIGHT", -10, 0)
closeBtn:SetScript("OnClick", function() frame:Hide() end)

-- Cosmic Control Deck (100% Unified Polestar Palette: Auto-Synced Theme)
local optBox = CreateFrame("Frame", nil, frame, "BackdropTemplate")
optBox:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -10)
optBox:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -10, -10)
optBox:SetHeight(210)
ApplyBox(optBox, { 0.042, 0.064, 0.125, 0.96 }, { 0.24, 0.30, 0.44, 0.55 })

-- Section 1: Quest Filters (Mutually-Exclusive Segmented Control + 3 Behavior Toggles)
local modeTitle = optBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
modeTitle:SetPoint("TOPLEFT", optBox, "TOPLEFT", 11, -7)
modeTitle:SetText(isSpanish and "|cFF8E9BB0FILTRO DE MISIONES|r" or "|cFF8E9BB0QUEST FILTERS|r")

local modeTrack = CreateFrame("Frame", nil, optBox, "BackdropTemplate")
modeTrack:SetPoint("TOPLEFT", optBox, "TOPLEFT", 10, -21)
modeTrack:SetSize(448, 24)
ApplyBox(modeTrack, { 0.025, 0.038, 0.080, 0.95 }, COL_BORDER_DIM)

local btnModeNormal = CreateSegmentButton(modeTrack, 148, 22, isSpanish and "Verdes + Amarillas" or "Green + Yellow")
btnModeNormal:SetPoint("LEFT", modeTrack, "LEFT", 1, 0)
btnModeNormal._accent = COL_GOLD

local modeSep1 = modeTrack:CreateTexture(nil, "ARTWORK")
modeSep1:SetPoint("LEFT", btnModeNormal, "RIGHT", 0, 0)
modeSep1:SetSize(1, 16)
modeSep1:SetColorTexture(0.24, 0.30, 0.44, 0.45)

local btnModeOrange = CreateSegmentButton(modeTrack, 148, 22, isSpanish and "+ Naranjas (+4)" or "+ Orange (+4)")
btnModeOrange:SetPoint("LEFT", modeSep1, "RIGHT", 0, 0)
btnModeOrange._accent = COL_GOLD

local modeSep2 = modeTrack:CreateTexture(nil, "ARTWORK")
modeSep2:SetPoint("LEFT", btnModeOrange, "RIGHT", 0, 0)
modeSep2:SetSize(1, 16)
modeSep2:SetColorTexture(0.24, 0.30, 0.44, 0.45)

local btnModeAll = CreateSegmentButton(modeTrack, 148, 22, isSpanish and "Completista (+Grises)" or "All (+Grey)")
btnModeAll:SetPoint("LEFT", modeSep2, "RIGHT", 0, 0)
btnModeAll._accent = COL_GOLD

-- Row 2: 3 Compact Quest/Guide Filter Toggles (146 x 22, gap 5)
local btnElites = CreateLedToggle(optBox, 146, 22, "Opt / Elites")
btnElites:SetPoint("TOPLEFT", modeTrack, "BOTTOMLEFT", 0, -5)
btnElites._accent = COL_GOLD

local btnSafeMobs = CreateLedToggle(optBox, 146, 22, isSpanish and "Mobs de mi nivel" or "My-level mobs")
btnSafeMobs:SetPoint("LEFT", btnElites, "RIGHT", 5, 0)
btnSafeMobs._accent = COL_GOLD

local btnAuto = CreateLedToggle(optBox, 146, 22, isSpanish and "Auto-abrir zona" or "Auto-open zone")
btnAuto:SetPoint("LEFT", btnSafeMobs, "RIGHT", 5, 0)
btnAuto._accent = COL_GOLD

-- Subtle hairline divider before Navigation & HUD
local navDiv = optBox:CreateTexture(nil, "ARTWORK")
navDiv:SetPoint("TOPLEFT", btnElites, "BOTTOMLEFT", 0, -6)
navDiv:SetPoint("TOPRIGHT", btnAuto, "BOTTOMRIGHT", 0, -6)
navDiv:SetHeight(1)
navDiv:SetColorTexture(0.24, 0.30, 0.44, 0.35)

-- Section 2: Navigation & HUD (Balanced 2x2 Grid + Live Radius Slider)
local navTitle = optBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
navTitle:SetPoint("TOPLEFT", navDiv, "BOTTOMLEFT", 1, -5)
navTitle:SetText(isSpanish and "|cFF8E9BB0NAVEGACION E INTERFAZ|r" or "|cFF8E9BB0NAVIGATION & HUD|r")

-- Row 3a: Navigation Pair (221 x 22, gap 6)
local btnNav3D = CreateLedToggle(optBox, 221, 22, isSpanish and "Navegacion 3D" or "3D Navigation")
btnNav3D:SetPoint("TOPLEFT", navDiv, "BOTTOMLEFT", 0, -19)
btnNav3D._accent = COL_GOLD

local btnAutoHere = CreateLedToggle(optBox, 221, 22, isSpanish and "Auto-flecha 'Cerca'" or "Auto-aim 'Here'")
btnAutoHere:SetPoint("LEFT", btnNav3D, "RIGHT", 6, 0)
btnAutoHere._accent = COL_GOLD

-- Row 3b: HUD Visibility Pair (221 x 22, gap 6)
local btnHideArrow = CreateLedToggle(optBox, 221, 22, isSpanish and "Ocultar flecha Polestar" or "Hide Polestar arrow")
btnHideArrow:SetPoint("TOPLEFT", btnNav3D, "BOTTOMLEFT", 0, -5)
btnHideArrow._accent = COL_GOLD

local COL_WARN = { 0.96, 0.68, 0.22, 1.00 }
local btnHideTracker = CreateLedToggle(optBox, 221, 22, isSpanish and "Ocultar rastreador Blizz" or "Hide Blizz tracker")
btnHideTracker:SetPoint("LEFT", btnHideArrow, "RIGHT", 6, 0)
btnHideTracker._accent = COL_GOLD

local function ApplyHideTrackerVisual(active, hasConflict)
    btnHideTracker._conflict = hasConflict and true or false
    if hasConflict then
        btnHideTracker:SetActiveStyle(false, COL_WARN)
        btnHideTracker:SetBackdropBorderColor(COL_WARN[1], COL_WARN[2], COL_WARN[3], 0.58)
        btnHideTracker.led:SetColorTexture(COL_WARN[1], COL_WARN[2], COL_WARN[3], 0.95)
    else
        btnHideTracker:SetActiveStyle(active, COL_GOLD)
    end
end

btnHideTracker:HookScript("OnLeave", function(self)
    if self._conflict then
        ApplyHideTrackerVisual(false, true)
    end
end)

-- Row 4: Live "While you're here" Radius Slider (60 - 500 yd) with Recommended Zone Band (240 - 340 yd)
local radLabel = optBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
radLabel:SetPoint("TOPLEFT", btnHideArrow, "BOTTOMLEFT", 1, -8)
radLabel:SetText(isSpanish and "|cFF9AA4B2Radio 'Cerca':|r" or "|cFF9AA4B2Here radius:|r")

local SLIDER_MIN, SLIDER_MAX, SLIDER_W = 60, 500, 210
local radSlider = CreateFrame("Slider", "MagicMagnatHereRadiusSlider", optBox, "BackdropTemplate")
radSlider:SetPoint("LEFT", radLabel, "RIGHT", 10, 0)
radSlider:SetSize(SLIDER_W, 14)
radSlider:SetOrientation("HORIZONTAL")
radSlider:SetMinMaxValues(SLIDER_MIN, SLIDER_MAX)
radSlider:SetValueStep(10)
radSlider:SetObeyStepOnDrag(true)
radSlider:EnableMouse(true)

-- Modern rounded capsule track (recessed pill with rounded end-caps)
local radTrack = CreateFrame("Frame", nil, radSlider)
radTrack:SetPoint("LEFT", radSlider, "LEFT", 0, 0)
radTrack:SetPoint("RIGHT", radSlider, "RIGHT", 0, 0)
radTrack:SetHeight(6)

local radTrackBg = radTrack:CreateTexture(nil, "BACKGROUND")
radTrackBg:SetPoint("LEFT", radTrack, "LEFT", 3, 0)
radTrackBg:SetPoint("RIGHT", radTrack, "RIGHT", -3, 0)
radTrackBg:SetHeight(6)
radTrackBg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
radTrackBg:SetVertexColor(0.03, 0.04, 0.09, 0.92)

local radCapL = radTrack:CreateTexture(nil, "BACKGROUND")
radCapL:SetSize(6, 6)
radCapL:SetPoint("LEFT", radTrack, "LEFT", 0, 0)
radCapL:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radCapL:SetVertexColor(0.03, 0.04, 0.09, 0.92)

local radCapR = radTrack:CreateTexture(nil, "BACKGROUND")
radCapR:SetSize(6, 6)
radCapR:SetPoint("RIGHT", radTrack, "RIGHT", 0, 0)
radCapR:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radCapR:SetVertexColor(0.03, 0.04, 0.09, 0.92)

-- Subtle top & bottom track rim for depth
local radRimTop = radTrack:CreateTexture(nil, "BORDER")
radRimTop:SetPoint("TOPLEFT", radTrack, "TOPLEFT", 3, 0)
radRimTop:SetPoint("TOPRIGHT", radTrack, "TOPRIGHT", -3, 0)
radRimTop:SetHeight(1)
radRimTop:SetColorTexture(0.24, 0.30, 0.44, 0.45)

local radRimBot = radTrack:CreateTexture(nil, "BORDER")
radRimBot:SetPoint("BOTTOMLEFT", radTrack, "BOTTOMLEFT", 3, 0)
radRimBot:SetPoint("BOTTOMRIGHT", radTrack, "BOTTOMRIGHT", -3, 0)
radRimBot:SetHeight(1)
radRimBot:SetColorTexture(0.24, 0.30, 0.44, 0.25)

-- Active smooth gradient fill + rounded left cap up to thumb
local radFillCap = radTrack:CreateTexture(nil, "ARTWORK")
radFillCap:SetSize(6, 6)
radFillCap:SetPoint("LEFT", radTrack, "LEFT", 0, 0)
radFillCap:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radFillCap:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)

local radFill = radTrack:CreateTexture(nil, "ARTWORK")
radFill:SetPoint("LEFT", radTrack, "LEFT", 3, 0)
radFill:SetHeight(6)
radFill:SetWidth(4)
radFill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
radFill:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)

-- Subtle "Recommended" band (240 - 340 yd) with delicate tick markers
local recStartFrac = (240 - SLIDER_MIN) / (SLIDER_MAX - SLIDER_MIN)
local recEndFrac   = (340 - SLIDER_MIN) / (SLIDER_MAX - SLIDER_MIN)
local recBand = radTrack:CreateTexture(nil, "OVERLAY")
recBand:SetPoint("LEFT", radTrack, "LEFT", math.floor(SLIDER_W * recStartFrac), 0)
recBand:SetWidth(math.max(4, math.floor(SLIDER_W * (recEndFrac - recStartFrac))))
recBand:SetHeight(2)
recBand:SetColorTexture(0.30, 0.90, 0.60, 0.65)

local recTickL = radTrack:CreateTexture(nil, "OVERLAY")
recTickL:SetSize(1, 8)
recTickL:SetPoint("CENTER", recBand, "LEFT", 0, 0)
recTickL:SetColorTexture(0.30, 0.90, 0.60, 0.70)

local recTickR = radTrack:CreateTexture(nil, "OVERLAY")
recTickR:SetSize(1, 8)
recTickR:SetPoint("CENTER", recBand, "RIGHT", 0, 0)
recTickR:SetColorTexture(0.30, 0.90, 0.60, 0.70)

-- Modern circular glowing thumb orb (with hover halo & bright inner core)
local radThumb = radSlider:CreateTexture(nil, "OVERLAY")
radThumb:SetSize(14, 14)
radThumb:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radThumb:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1.0)
radSlider:SetThumbTexture(radThumb)

local radThumbHalo = radSlider:CreateTexture(nil, "ARTWORK")
radThumbHalo:SetSize(22, 22)
radThumbHalo:SetPoint("CENTER", radThumb, "CENTER", 0, 0)
radThumbHalo:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radThumbHalo:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.18)

local radThumbCore = radSlider:CreateTexture(nil, "OVERLAY", nil, 2)
radThumbCore:SetSize(6, 6)
radThumbCore:SetPoint("CENTER", radThumb, "CENTER", 0, 0)
radThumbCore:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
radThumbCore:SetVertexColor(1.0, 0.97, 0.88, 0.92)

local radValText = optBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
radValText:SetPoint("LEFT", radSlider, "RIGHT", 10, 0)
radValText:SetPoint("RIGHT", optBox, "RIGHT", -10, 0)
radValText:SetJustifyH("RIGHT")

local radSyncing = false
local function UpdateRadiusVisuals(v)
    v = math.floor(((tonumber(v) or 180) + 5) / 10) * 10
    if v < SLIDER_MIN then v = SLIDER_MIN elseif v > SLIDER_MAX then v = SLIDER_MAX end
    local frac = (v - SLIDER_MIN) / (SLIDER_MAX - SLIDER_MIN)
    radFill:SetWidth(math.max(1, math.floor((SLIDER_W - 6) * frac)))
    local tag
    if v <= 140 then
        tag = isSpanish and "|cFF8E9BB0(Corto)|r" or "|cFF8E9BB0(Short)|r"
    elseif v <= 230 then
        tag = isSpanish and "|cFFD0D8E4(Estandar)|r" or "|cFFD0D8E4(Default)|r"
    elseif v <= 340 then
        tag = isSpanish and "|cFF44DD88(Recomendado)|r" or "|cFF44DD88(Recommended)|r"
    else
        tag = isSpanish and "|cFFFFA844(Amplio)|r" or "|cFFFFA844(Wide)|r"
    end
    radValText:SetText(string.format("|cFF%s%d yd|r %s", RgbToHex(COL_GOLD), v, tag))
end

radSlider:SetScript("OnValueChanged", function(_, value)
    local v = math.floor((value + 5) / 10) * 10
    UpdateRadiusVisuals(v)
    if not radSyncing and MM.ApplyWhileHereRadius then
        MM.ApplyWhileHereRadius(v)
    end
end)

radSlider:SetScript("OnEnter", function(self)
    radThumbHalo:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.36)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Radio de 'Mientras estas aqui' (Polestar)|r" or "|cFFE8C258'While you're here' Radius (Polestar)|r")
    if isSpanish then
        GameTooltip:AddLine("Ajusta en tiempo real a cuantas yardas detecta Polestar entregas, reparadores y objetivos cercanos (sin /reload).", 0.85, 0.85, 0.85, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("  |cFF8E9BB060-140 yd:|r Corto (solo muy cerca)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFFD0D8E4150-230 yd:|r Estandar (180 por defecto)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFF44DD88240-340 yd:|r Recomendado (cubre un pueblo entero)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFFFFA844350-500 yd:|r Amplio (zonas grandes)", 0.85, 0.85, 0.85)
    else
        GameTooltip:AddLine("Live-adjusts how close Polestar detects nearby turn-ins, repair NPCs, and objectives (no /reload needed).", 0.85, 0.85, 0.85, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("  |cFF8E9BB060-140 yd:|r Short (very close only)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFFD0D8E4150-230 yd:|r Default (180 default)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFF44DD88240-340 yd:|r Recommended (covers a full town)", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("  |cFFFFA844350-500 yd:|r Wide (large areas)", 0.85, 0.85, 0.85)
    end
    GameTooltip:Show()
end)
radSlider:SetScript("OnLeave", function()
    radThumbHalo:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.18)
    GameTooltip:Hide()
end)

-- Subtle hairline divider before Primary / Destructive Actions
local actDiv = optBox:CreateTexture(nil, "ARTWORK")
actDiv:SetPoint("TOPLEFT", btnHideArrow, "BOTTOMLEFT", 0, -26)
actDiv:SetPoint("TOPRIGHT", btnHideTracker, "BOTTOMRIGHT", 0, -26)
actDiv:SetHeight(1)
actDiv:SetColorTexture(0.24, 0.30, 0.44, 0.35)

-- Row 5: Primary Action (left) + safely isolated Destructive Action (right)
local btnOpenCur = CreatePillButton(optBox, 221, 24, isSpanish and "Abrir guia de esta zona" or "Open current zone guide")
btnOpenCur:SetPoint("TOPLEFT", actDiv, "BOTTOMLEFT", 0, -6)
btnOpenCur._accent = COL_GOLD
btnOpenCur:SetActiveStyle(true, COL_GOLD)

local COL_DANGER = { 0.92, 0.36, 0.32, 1.00 }
local btnAbandonZone = CreatePillButton(optBox, 146, 24, isSpanish and "Abandonar zona" or "Abandon zone")
btnAbandonZone:SetPoint("TOPRIGHT", actDiv, "BOTTOMRIGHT", 0, -6)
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
    ApplyBox(row, COL_CARD, COL_BORDER_DIM)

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
        local br = self._isSame and { COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.48 } or COL_BORDER_DIM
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
    ApplyBox(row, COL_CARD, COL_BORDER_DIM)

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
        local br = self._isDone and { 0.27, 0.86, 0.55, 0.55 } or COL_BORDER_DIM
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
    local trackerConflict = MM.GetBlizzTrackerConflict and MM.GetBlizzTrackerConflict() or nil
    ApplyHideTrackerVisual(cfg.hideBlizzTracker, trackerConflict ~= nil)
    if MM.GetWhileHereRadius then
        local curRad = MM.GetWhileHereRadius()
        radSyncing = true
        radSlider:SetValue(curRad)
        UpdateRadiusVisuals(curRad)
        radSyncing = false
    end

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
            local br = isSame and { COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.48 } or COL_BORDER_DIM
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
                local br = q.isComplete and { 0.27, 0.86, 0.55, 0.55 } or COL_BORDER_DIM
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

StaticPopupDialogs["MAGICMAGNAT_TRACKER_CONFLICT"] = {
    text = isSpanish
        and "El rastreador de misiones de Blizzard ya esta gestionado por |cFFFFD040%s|r.\n\n%s\n\nDesactiva primero esa opcion alli para evitar conflictos y poder usar el boton de Magic Magnat."
        or  "Blizzard's quest tracker is already managed by |cFFFFD040%s|r.\n\n%s\n\nPlease disable that option there first to avoid conflicts before using Magic Magnat's toggle.",
    button1 = isSpanish and "Entendido" or "Got it",
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

-- Reads all 3 return values (name, Spanish detail, English detail).
-- NOTE: `MM.Fn and MM.Fn()` would truncate the multiple returns to one value in Lua.
local function GetTrackerConflictInfo()
    if not MM.GetBlizzTrackerConflict then return nil end
    local name, detailEs, detailEn = MM.GetBlizzTrackerConflict()
    if not name then return nil end
    local detail = isSpanish and detailEs or detailEn
    if type(detail) ~= "string" or detail == "" then
        detail = isSpanish
            and (tostring(name) .. " esta gestionando el rastreador de misiones.")
            or  (tostring(name) .. " is managing the quest tracker.")
    end
    return tostring(name), detail
end

btnHideTracker:SetScript("OnClick", function()
    local conflictName, detail = GetTrackerConflictInfo()
    if conflictName then
        StaticPopup_Show("MAGICMAGNAT_TRACKER_CONFLICT", conflictName, detail)
        RefreshUI()
        return
    end
    local cfg = MM.GetSettings()
    cfg.hideBlizzTracker = not cfg.hideBlizzTracker
    if MM.ApplyHideBlizzTracker then MM.ApplyHideBlizzTracker(not cfg.hideBlizzTracker) end
    RefreshUI()
end)

btnHideTracker:HookScript("OnEnter", function(self)
    local conflictName, conflictDetail = GetTrackerConflictInfo()
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(isSpanish and "|cFFE8C258Ocultar rastreador de Blizzard|r" or "|cFFE8C258Hide Blizzard Quest Tracker|r")
    if conflictName then
        GameTooltip:AddLine(string.format(
            isSpanish and "|cFFFFAA33Gestionado actualmente por: %s|r" or "|cFFFFAA33Currently managed by: %s|r",
            conflictName
        ))
        GameTooltip:AddLine(conflictDetail, 0.90, 0.85, 0.72, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(isSpanish
            and "Desactivalo primero en ese addon para usar esta opcion sin conflictos."
            or  "Disable it in that addon first to use this toggle without conflicts.", 0.75, 0.82, 0.92, true)
    else
        GameTooltip:AddLine(isSpanish
            and "Oculta o vuelve a mostrar el rastreador de misiones de Blizzard en el lado derecho (compatible en combate).\n100% opcional e independiente de Polestar."
            or  "Independently hides or restores Blizzard's right-side quest tracker (combat-safe).\n100% optional and standalone from Polestar.", 0.85, 0.85, 0.85, true)
    end
    GameTooltip:Show()
end)
btnHideTracker:HookScript("OnLeave", function()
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

-- =============================================================================
-- Live Polestar Theme & Font Auto-Sync (100% Standalone, Zero Polestar Edits!)
-- Automatically mirrors Polestar's active skin (Hearth, Halo, Polestar, Classic,
-- Forever, Class Color, Custom Accent, EllesmereUI) & font live with no /reload.
-- =============================================================================
local function ApplyFontRecursive(obj, fontPath)
    if not obj or not fontPath then return end
    if obj.GetRegions then
        for _, reg in ipairs({ obj:GetRegions() }) do
            if reg and reg:IsObjectType("FontString") and reg.GetFont and reg.SetFont then
                local curFont, size, flags = reg:GetFont()
                if size and size > 0 and curFont ~= fontPath then
                    pcall(reg.SetFont, reg, fontPath, size, flags or "")
                end
            end
        end
    end
    if obj.GetChildren then
        for _, child in ipairs({ obj:GetChildren() }) do
            ApplyFontRecursive(child, fontPath)
        end
    end
end

local function ApplyPolestarThemeToUI()
    local T = Polestar and Polestar.Theme
    if not (T and T.Palette) then return end
    local ok, pal = pcall(T.Palette)
    if not ok or type(pal) ~= "table" then return end

    local bg = pal.bg or { 0.035, 0.055, 0.110, 0.96 }
    local bgR, bgG, bgB = bg[1] or 0.04, bg[2] or 0.06, bg[3] or 0.11
    local bgA = math.max(0.92, bg[4] or 0.95)
    SetCol(COL_BG_DARK, bgR, bgG, bgB, bgA)

    -- Header surface (use sky when opaque, else darkened panel/bg)
    local sky = pal.sky
    if sky and (sky[4] or 1) >= 0.45 then
        local hr, hg, hb = BlendOver(sky, bg, 0.98)
        SetCol(COL_HEADER, hr, hg, hb, 0.98)
    else
        local panel = pal.panel or bg
        SetCol(COL_HEADER, (panel[1] or bgR) * 0.82, (panel[2] or bgG) * 0.82, (panel[3] or bgB) * 0.82, 0.98)
    end

    -- Cards, hover, same-continent & buttons
    local cardR, cardG, cardB = BlendOver(pal.panelAlt or pal.panel or bg, bg, 0.92)
    SetCol(COL_CARD, cardR, cardG, cardB, 0.92)

    local acc = pal.accent or { 0.91, 0.76, 0.34, 1 }
    local accR, accG, accB = acc[1] or 0.91, acc[2] or 0.76, acc[3] or 0.34
    SetCol(COL_GOLD, accR, accG, accB, 1.0)
    SetCol(COL_GOLD_DIM, accR * 0.65, accG * 0.65, accB * 0.65, 0.88)

    local hovR, hovG, hovB = BlendOver(pal.hover or { 1, 1, 1, 0.09 }, COL_CARD, 0.98)
    SetCol(COL_CARD_HOVER, math.min(1, hovR + accR * 0.06), math.min(1, hovG + accG * 0.06), math.min(1, hovB + accB * 0.06), 0.98)
    SetCol(COL_CARD_SAME, math.min(1, cardR + accR * 0.07), math.min(1, cardG + accG * 0.07), math.min(1, cardB + accB * 0.07), 0.95)

    SetCol(COL_BTN_OFF, cardR * 0.88, cardG * 0.88, cardB * 0.88, 0.96)
    SetCol(COL_BTN_ON, accR * 0.24, accG * 0.24, accB * 0.24, 1.0)

    local link = pal.link or pal.skipped or { 0.275, 0.863, 0.784, 1 }
    SetCol(COL_TEAL, link[1] or 0.275, link[2] or 0.863, link[3] or 0.784, 1.0)

    local brd = pal.border or { 0.22, 0.27, 0.39, 0.7 }
    local brdR, brdG, brdB = BlendOver(brd, bg, 0.75)
    SetCol(COL_BORDER_DIM, math.min(1, brdR + 0.10), math.min(1, brdG + 0.10), math.min(1, brdB + 0.10), 0.78)

    local txt = pal.text or { 0.94, 0.95, 0.96, 1 }
    local dim = pal.textDim or pal.textMuted or { 0.62, 0.68, 0.78, 1 }
    SetCol(COL_TEXT_MAIN, txt[1] or 0.94, txt[2] or 0.95, txt[3] or 0.96, 1.0)
    SetCol(COL_TEXT_DIM, dim[1] or 0.62, dim[2] or 0.68, dim[3] or 0.78, 1.0)

    -- Repaint main window & containers
    frame:SetBackdropColor(COL_BG_DARK[1], COL_BG_DARK[2], COL_BG_DARK[3], COL_BG_DARK[4])
    frame:SetBackdropBorderColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)

    header:SetBackdropColor(COL_HEADER[1], COL_HEADER[2], COL_HEADER[3], COL_HEADER[4])
    header:SetBackdropBorderColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.45)

    local optR, optG, optB = BlendOver(pal.panel or bg, bg, 0.96)
    optBox:SetBackdropColor(optR, optG, optB, 0.96)
    optBox:SetBackdropBorderColor(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.65)

    modeTrack:SetBackdropColor(bgR * 0.68, bgG * 0.68, bgB * 0.68, 0.96)
    modeTrack:SetBackdropBorderColor(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.72)
    modeSep1:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.45)
    modeSep2:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.45)

    navDiv:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.40)
    actDiv:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.40)

    local trkR, trkG, trkB = bgR * 0.62, bgG * 0.62, bgB * 0.62
    radTrackBg:SetVertexColor(trkR, trkG, trkB, 0.94)
    radCapL:SetVertexColor(trkR, trkG, trkB, 0.94)
    radCapR:SetVertexColor(trkR, trkG, trkB, 0.94)
    radRimTop:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.50)
    radRimBot:SetColorTexture(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.25)
    radFillCap:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)
    radFill:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)
    radThumb:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1.0)
    radThumbHalo:SetVertexColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.18)

    scrollBg:SetBackdropColor(bgR * 0.78, bgG * 0.78, bgB * 0.78, 0.96)
    scrollBg:SetBackdropBorderColor(COL_BORDER_DIM[1], COL_BORDER_DIM[2], COL_BORDER_DIM[3], 0.75)

    -- Repaint header & section text in active theme colors
    local accHex  = RgbToHex(COL_GOLD)
    local linkHex = RgbToHex(COL_TEAL)
    local dimHex  = RgbToHex(COL_TEXT_DIM)

    titleText:SetText("|cFF" .. accHex .. "MAGIC MAGNAT|r")
    subText:SetText("|cFF" .. linkHex .. "IN-SITE GUIDE|r  |cFF" .. dimHex .. "v1.5.15  -  Polestar Edition|r")
    playerBadge:SetTextColor(COL_TEXT_MAIN[1], COL_TEXT_MAIN[2], COL_TEXT_MAIN[3])
    modeTitle:SetText(isSpanish and ("|cFF" .. dimHex .. "FILTRO DE MISIONES|r") or ("|cFF" .. dimHex .. "QUEST FILTERS|r"))
    navTitle:SetText(isSpanish and ("|cFF" .. dimHex .. "NAVEGACION E INTERFAZ|r") or ("|cFF" .. dimHex .. "NAVIGATION & HUD|r"))
    radLabel:SetText(isSpanish and ("|cFF" .. dimHex .. "Radio 'Cerca':|r") or ("|cFF" .. dimHex .. "Here radius:|r"))
    footerText:SetTextColor(COL_TEXT_DIM[1], COL_TEXT_DIM[2], COL_TEXT_DIM[3])

    closeBtn:SetActiveStyle(false, COL_GOLD)
    btnOpenCur:SetActiveStyle(true, COL_GOLD)
    if btnRefresh and btnRefresh.SetActiveStyle then
        btnRefresh:SetActiveStyle(false, COL_GOLD)
    end
    if _G.MagicMagnatQuestHintFrame then
        _G.MagicMagnatQuestHintFrame:SetBackdropColor(COL_BG_DARK[1], COL_BG_DARK[2], COL_BG_DARK[3], COL_BG_DARK[4])
        _G.MagicMagnatQuestHintFrame:SetBackdropBorderColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.85)
    end

    -- Sync Polestar's active font family cleanly across all FontStrings
    if T.FontSpec then
        local okF, fontPath = pcall(T.FontSpec, "body")
        if okF and type(fontPath) == "string" and fontPath ~= "" then
            ApplyFontRecursive(frame, fontPath)
            if _G.MagicMagnatQuestHintFrame then
                ApplyFontRecursive(_G.MagicMagnatQuestHintFrame, fontPath)
            end
        end
    end

    if RefreshUI then RefreshUI() end
end

if Polestar and Polestar.Theme and Polestar.Theme.OnChanged then
    pcall(Polestar.Theme.OnChanged, ApplyPolestarThemeToUI)
end

uiInit:SetScript("OnEvent", function()
    InitMinimapButton()
    ApplyPolestarThemeToUI()
    C_Timer.After(0.5, ApplyPolestarThemeToUI)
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
