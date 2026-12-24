local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local terrain = workspace.Terrain

-- ============================================================
-- CONFIG & STATE
-- ============================================================
local THIRD_PERSON_DISTANCE = 15
local MENU_KEY = Enum.KeyCode.LeftAlt
local CURSOR_KEY = Enum.KeyCode.V
local CAMERA_KEY = Enum.KeyCode.Three
local TELEPORT_KEY = Enum.KeyCode.Z
local RESET_KEY = Enum.KeyCode.T
local ESP_KEY = Enum.KeyCode.Unknown
local CROSSHAIR_KEY = Enum.KeyCode.Unknown
local FULLBRIGHT_KEY = Enum.KeyCode.Unknown

local TELEPORT_DURATION = 0.4
local UI_SCALE_MULT = 1.0
local MENU_TRANSPARENCY = 0.02
local MENU_BLUR_ENABLED = false
local ANTI_AFK_ENABLED = false

-- THEMES (первая — жёлтая как на скриншоте)
local THEME_PRESETS = {
    { Name = "Жёлтая",     Accent = Color3.fromRGB(240, 230, 40),  Dark = Color3.fromRGB(145, 138, 18), Glow = Color3.fromRGB(255, 248, 145) },
    { Name = "Фиолетовая", Accent = Color3.fromRGB(168, 72, 232),  Dark = Color3.fromRGB(92, 28, 138),  Glow = Color3.fromRGB(224, 175, 255) },
    { Name = "Красная",    Accent = Color3.fromRGB(232, 58, 78),   Dark = Color3.fromRGB(128, 20, 34),  Glow = Color3.fromRGB(255, 165, 175) },
    { Name = "Голубая",    Accent = Color3.fromRGB(0, 185, 255),   Dark = Color3.fromRGB(0, 88, 148),   Glow = Color3.fromRGB(165, 235, 255) },
    { Name = "Зелёная",    Accent = Color3.fromRGB(52, 212, 118),  Dark = Color3.fromRGB(18, 108, 56),  Glow = Color3.fromRGB(168, 255, 200) },
    { Name = "Белая",      Accent = Color3.fromRGB(225, 228, 238), Dark = Color3.fromRGB(115, 122, 140), Glow = Color3.fromRGB(255, 255, 255) },
}

local THEME = {
    BG = Color3.fromRGB(11, 11, 12),
    Sidebar = Color3.fromRGB(14, 14, 15),
    Section = Color3.fromRGB(17, 17, 19),
    Card = Color3.fromRGB(22, 22, 24),
    CardHover = Color3.fromRGB(30, 30, 34),
    Accent = THEME_PRESETS[1].Accent,
    AccentDark = THEME_PRESETS[1].Dark,
    AccentGlow = THEME_PRESETS[1].Glow,
    Stroke = Color3.fromRGB(48, 48, 52),
    Text = Color3.fromRGB(242, 242, 242),
    SubText = Color3.fromRGB(132, 132, 138),
    Off = Color3.fromRGB(36, 36, 40),
}

local COLOR_NAMES = { [0] = "Белый", [1] = "Жёлтый", [2] = "Фиол.", [3] = "Красный", [4] = "Голубой", [5] = "Зелёный" }
local COLOR_VALUES = {
    [0] = Color3.fromRGB(255, 255, 255),
    [1] = Color3.fromRGB(240, 230, 40),
    [2] = Color3.fromRGB(185, 95, 255),
    [3] = Color3.fromRGB(255, 65, 85),
    [4] = Color3.fromRGB(0, 215, 255),
    [5] = Color3.fromRGB(65, 255, 130),
}

-- CLEANUP PREVIOUS INSTANCE
local oldGui = player:WaitForChild("PlayerGui"):FindFirstChild("VisualMenu")
if oldGui then oldGui:Destroy() end
local oldBlur = Lighting:FindFirstChild("VisualMenuBlur")
if oldBlur then oldBlur:Destroy() end
local oldCC = Lighting:FindFirstChild("VisualMenuCC")
if oldCC then oldCC:Destroy() end

-- ============================================================
-- HELPERS
-- ============================================================
local function round(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
    return c
end

local function stroke(obj, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or THEME.Stroke
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

local function tween(obj, t, props, style, dir)
    local tw = TweenService:Create(
        obj,
        TweenInfo.new(t, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out),
        props
    )
    tw:Play()
    return tw
end

local themeListeners = {}
local function onThemeChange(fn)
    table.insert(themeListeners, fn)
end

local connections = {}
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

-- ============================================================
-- SCREEN GUI & EFFECTS
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "VisualMenu"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local menuBlur = Instance.new("BlurEffect")
menuBlur.Name = "VisualMenuBlur"
menuBlur.Size = 0
menuBlur.Enabled = false
menuBlur.Parent = Lighting

local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "VisualMenuCC"
colorCorrection.Enabled = false
colorCorrection.Saturation = 0
colorCorrection.Contrast = 0
colorCorrection.Brightness = 0
colorCorrection.Parent = Lighting

-- ============================================================
-- HUD: FPS & PING
-- ============================================================
local statsHud = Instance.new("Frame")
statsHud.Name = "StatsHUD"
statsHud.AnchorPoint = Vector2.new(1, 0)
statsHud.Size = UDim2.fromOffset(156, 26)
statsHud.Position = UDim2.new(1, -14, 0, 12)
statsHud.BackgroundColor3 = THEME.BG
statsHud.BackgroundTransparency = 0.14
statsHud.BorderSizePixel = 0
statsHud.Parent = gui
round(statsHud, 6)
local statsStroke = stroke(statsHud, THEME.Stroke, 1, 0.1)

local statsDot = Instance.new("Frame")
statsDot.Size = UDim2.fromOffset(6, 6)
statsDot.Position = UDim2.fromOffset(9, 10)
statsDot.BackgroundColor3 = THEME.Accent
statsDot.BorderSizePixel = 0
statsDot.Parent = statsHud
round(statsDot, 6)

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -22, 1, 0)
statsLabel.Position = UDim2.fromOffset(20, 0)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = "FPS: --  |  -- ms"
statsLabel.TextColor3 = THEME.Text
statsLabel.Font = Enum.Font.GothamBold
statsLabel.TextSize = 11
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = statsHud

onThemeChange(function()
    statsDot.BackgroundColor3 = THEME.Accent
end)

local hudPosId = 0
local hudPosNames = { [0] = "Справа сверху", [1] = "Слева сверху", [2] = "Справа снизу", [3] = "Слева снизу" }
local function setHudPosition(id)
    hudPosId = id
    if id == 0 then statsHud.AnchorPoint = Vector2.new(1, 0); statsHud.Position = UDim2.new(1, -14, 0, 12)
    elseif id == 1 then statsHud.AnchorPoint = Vector2.new(0, 0); statsHud.Position = UDim2.new(0, 14, 0, 12)
    elseif id == 2 then statsHud.AnchorPoint = Vector2.new(1, 1); statsHud.Position = UDim2.new(1, -14, 1, -14)
    elseif id == 3 then statsHud.AnchorPoint = Vector2.new(0, 1); statsHud.Position = UDim2.new(0, 14, 1, -14) end
end

local frameCount, elapsed = 0, 0
connect(RunService.RenderStepped, function(dt)
    if not statsHud.Visible then return end
    frameCount += 1; elapsed += dt
    if elapsed >= 0.4 then
        local fps = math.floor(frameCount / elapsed + 0.5)
        frameCount, elapsed = 0, 0
        local ping = 0
        pcall(function() ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5) end)
        statsLabel.Text = string.format("FPS: %d  |  %d ms", fps, ping)
    end
end)

-- ============================================================
-- HUD: ADVANCED CROSSHAIR (TRUE CENTER)
-- ============================================================
local crosshair = Instance.new("Frame")
crosshair.Name = "Crosshair"
crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
crosshair.Size = UDim2.fromOffset(120, 120)
crosshair.Position = UDim2.fromScale(0.5, 0.5)
crosshair.BackgroundTransparency = 1
crosshair.Visible = false
crosshair.Parent = gui

local chColor = COLOR_VALUES[0]
local chColorId = 0
local chSize, chGap, chThick = 8, 3, 2
local chAlpha, chOutline = 0, true
local chDotEnabled, chDotSize = true, 2
local chRingEnabled, chRingSize = false, 26
local chDynamic, chDynamicOffset = false, 0
local chPresetId = 1

local chParts, chPartStrokes = {}, {}
for i = 1, 4 do
    local p = Instance.new("Frame")
    p.BorderSizePixel = 0
    p.BackgroundColor3 = chColor
    p.Parent = crosshair
    chParts[i] = p
    chPartStrokes[i] = stroke(p, Color3.fromRGB(0, 0, 0), 1, 0.25)
end

local chDot = Instance.new("Frame")
chDot.AnchorPoint = Vector2.new(0.5, 0.5)
chDot.Size = UDim2.fromOffset(chDotSize, chDotSize)
chDot.Position = UDim2.fromScale(0.5, 0.5)
chDot.BackgroundColor3 = chColor
chDot.BorderSizePixel = 0
chDot.Parent = crosshair
round(chDot, 99)
local chDotStroke = stroke(chDot, Color3.fromRGB(0, 0, 0), 1, 0.25)

local chRing = Instance.new("Frame")
chRing.AnchorPoint = Vector2.new(0.5, 0.5)
chRing.Position = UDim2.fromScale(0.5, 0.5)
chRing.Size = UDim2.fromOffset(chRingSize, chRingSize)
chRing.BackgroundTransparency = 1
chRing.Visible = false
chRing.Parent = crosshair
round(chRing, 999)
local chRingStroke = Instance.new("UIStroke")
chRingStroke.Color = chColor
chRingStroke.Thickness = 1.6
chRingStroke.Parent = chRing

local function updateCrosshair()
    local gap = chGap + (chDynamic and chDynamicOffset or 0)
    local showLines = chSize > 0
    for i, p in ipairs(chParts) do
        p.Visible = showLines
        p.BackgroundColor3 = chColor
        p.BackgroundTransparency = chAlpha
        chPartStrokes[i].Enabled = chOutline and showLines
        chPartStrokes[i].Transparency = math.clamp(chAlpha + 0.25, 0, 1)
    end
    chParts[1].AnchorPoint = Vector2.new(0.5, 1); chParts[1].Size = UDim2.fromOffset(chThick, chSize); chParts[1].Position = UDim2.new(0.5, 0, 0.5, -gap)
    chParts[2].AnchorPoint = Vector2.new(0.5, 0); chParts[2].Size = UDim2.fromOffset(chThick, chSize); chParts[2].Position = UDim2.new(0.5, 0, 0.5, gap)
    chParts[3].AnchorPoint = Vector2.new(1, 0.5); chParts[3].Size = UDim2.fromOffset(chSize, chThick); chParts[3].Position = UDim2.new(0.5, -gap, 0.5, 0)
    chParts[4].AnchorPoint = Vector2.new(0, 0.5); chParts[4].Size = UDim2.fromOffset(chSize, chThick); chParts[4].Position = UDim2.new(0.5, gap, 0.5, 0)

    chDot.Visible = chDotEnabled; chDot.Size = UDim2.fromOffset(chDotSize, chDotSize)
    chDot.BackgroundColor3 = chColor; chDot.BackgroundTransparency = chAlpha
    chDotStroke.Enabled = chOutline and chDotEnabled; chDotStroke.Transparency = math.clamp(chAlpha + 0.25, 0, 1)

    local ringDiam = chRingSize + (chDynamic and chDynamicOffset * 2 or 0)
    chRing.Visible = chRingEnabled; chRing.Size = UDim2.fromOffset(ringDiam, ringDiam)
    chRingStroke.Color = chColor; chRingStroke.Thickness = math.clamp(chThick * 0.85, 1, 3); chRingStroke.Transparency = chAlpha
end
updateCrosshair()

connect(RunService.RenderStepped, function(dt)
    if not crosshair.Visible then return end
    local targetOffset = 0
    if chDynamic then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            targetOffset = math.clamp(hum.MoveDirection.Magnitude * (hum.WalkSpeed / 16) * 7, 0, 14)
            if hum.FloorMaterial == Enum.Material.Air then targetOffset += 5 end
        end
    end
    if math.abs(chDynamicOffset - targetOffset) > 0.05 then
        chDynamicOffset += (targetOffset - chDynamicOffset) * math.min(1, dt * 14)
        updateCrosshair()
    end
end)

-- ============================================================
-- MAIN WINDOW (EXTAZY — COMPACT ICON RAIL + DARK GRID)
-- ============================================================
local holder = Instance.new("Frame")
holder.Name = "Main"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Size = UDim2.fromOffset(650, 445)
holder.Position = UDim2.new(0.5, 0, 0.5, 0)
holder.BackgroundColor3 = THEME.BG
holder.BackgroundTransparency = MENU_TRANSPARENCY
holder.BorderSizePixel = 0
holder.ClipsDescendants = true
holder.Parent = gui
round(holder, 8)
local mainStroke = stroke(holder, THEME.Stroke, 1.2, 0)

local scale = Instance.new("UIScale")
scale.Parent = holder
local motionScale = Instance.new("UIScale")
motionScale.Scale = 1
motionScale.Parent = holder
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then
        local base = math.min(1, (cam.ViewportSize.X - 20) / 670, (cam.ViewportSize.Y - 20) / 465)
        scale.Scale = math.clamp(base * UI_SCALE_MULT, 0.5, 1.35)
    end
end)

-- LEFT ICON SIDEBAR (LIKE SCREENSHOT)
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 52, 1, -24)
sidebar.Position = UDim2.fromOffset(0, 0)
sidebar.BackgroundColor3 = THEME.Sidebar
sidebar.BackgroundTransparency = MENU_TRANSPARENCY
sidebar.BorderSizePixel = 0
sidebar.Parent = holder

local sidebarDivider = Instance.new("Frame")
sidebarDivider.Size = UDim2.new(0, 1, 1, 0)
sidebarDivider.Position = UDim2.new(1, -1, 0, 0)
sidebarDivider.BackgroundColor3 = THEME.Stroke
sidebarDivider.BorderSizePixel = 0
sidebarDivider.Parent = sidebar

local logoBtn = Instance.new("TextLabel")
logoBtn.Size = UDim2.new(1, 0, 0, 48)
logoBtn.Position = UDim2.fromOffset(0, 2)
logoBtn.BackgroundTransparency = 1
logoBtn.Text = "☾"
logoBtn.TextColor3 = THEME.Accent
logoBtn.Font = Enum.Font.GothamBlack
logoBtn.TextSize = 24
logoBtn.Parent = sidebar

onThemeChange(function()
    logoBtn.TextColor3 = THEME.Accent
end)

local navList = Instance.new("ScrollingFrame")
navList.Size = UDim2.new(1, 0, 1, -94)
navList.Position = UDim2.fromOffset(0, 54)
navList.BackgroundTransparency = 1
navList.BorderSizePixel = 0
navList.ScrollBarThickness = 0
navList.AutomaticCanvasSize = Enum.AutomaticSize.Y
navList.CanvasSize = UDim2.new(0, 0, 0, 0)
navList.Parent = sidebar

local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 4)
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = navList

local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.fromOffset(36, 30)
exitBtn.Position = UDim2.new(0.5, -18, 1, -36)
exitBtn.BackgroundColor3 = THEME.Card
exitBtn.BorderSizePixel = 0
exitBtn.Text = "⏻"
exitBtn.TextColor3 = THEME.SubText
exitBtn.Font = Enum.Font.GothamBold
exitBtn.TextSize = 14
exitBtn.AutoButtonColor = false
exitBtn.Parent = sidebar
round(exitBtn, 6)
stroke(exitBtn, THEME.Stroke, 1, 0.25)

exitBtn.MouseEnter:Connect(function() tween(exitBtn, 0.12, {BackgroundColor3 = Color3.fromRGB(165, 42, 58), TextColor3 = THEME.Text}) end)
exitBtn.MouseLeave:Connect(function() tween(exitBtn, 0.12, {BackgroundColor3 = THEME.Card, TextColor3 = THEME.SubText}) end)

-- TOP HEADER BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -52, 0, 50)
topBar.Position = UDim2.fromOffset(52, 0)
topBar.BackgroundColor3 = THEME.Sidebar
topBar.BackgroundTransparency = MENU_TRANSPARENCY
topBar.BorderSizePixel = 0
topBar.Parent = holder

local topDivider = Instance.new("Frame")
topDivider.Size = UDim2.new(1, 0, 0, 1)
topDivider.Position = UDim2.new(0, 0, 1, -1)
topDivider.BackgroundColor3 = THEME.Stroke
topDivider.BorderSizePixel = 0
topDivider.Parent = topBar

local tabTitle = Instance.new("TextLabel")
tabTitle.Size = UDim2.new(0, 220, 0, 20)
tabTitle.Position = UDim2.fromOffset(14, 9)
tabTitle.BackgroundTransparency = 1
tabTitle.Text = "Visual"
tabTitle.TextColor3 = THEME.Text
tabTitle.Font = Enum.Font.GothamBold
tabTitle.TextSize = 14
tabTitle.TextXAlignment = Enum.TextXAlignment.Left
tabTitle.Parent = topBar

local tabSub = Instance.new("TextLabel")
tabSub.Size = UDim2.new(0, 260, 0, 14)
tabSub.Position = UDim2.fromOffset(14, 27)
tabSub.BackgroundTransparency = 1
tabSub.Text = "Визуальные модули и камера"
tabSub.TextColor3 = THEME.SubText
tabSub.Font = Enum.Font.Gotham
tabSub.TextSize = 10
tabSub.TextXAlignment = Enum.TextXAlignment.Left
tabSub.Parent = topBar

local searchBg = Instance.new("Frame")
searchBg.Size = UDim2.new(0, 250, 0, 28)
searchBg.Position = UDim2.new(1, -296, 0.5, -14)
searchBg.BackgroundColor3 = THEME.BG
searchBg.BorderSizePixel = 0
searchBg.Parent = topBar
round(searchBg, 6)
stroke(searchBg, THEME.Stroke, 1, 0.1)

local searchIcon = Instance.new("TextLabel")
searchIcon.Size = UDim2.fromOffset(24, 28)
searchIcon.Position = UDim2.fromOffset(4, 0)
searchIcon.BackgroundTransparency = 1
searchIcon.Text = "⌕"
searchIcon.TextColor3 = THEME.SubText
searchIcon.Font = Enum.Font.GothamBold
searchIcon.TextSize = 14
searchIcon.Parent = searchBg

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -30, 1, 0)
searchBox.Position = UDim2.fromOffset(26, 0)
searchBox.BackgroundTransparency = 1
searchBox.PlaceholderText = "Search"
searchBox.PlaceholderColor3 = THEME.SubText
searchBox.Text = ""
searchBox.TextColor3 = THEME.Text
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 12
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = searchBg

local closeTopBtn = Instance.new("TextButton")
closeTopBtn.Size = UDim2.fromOffset(28, 28)
closeTopBtn.Position = UDim2.new(1, -38, 0.5, -14)
closeTopBtn.BackgroundColor3 = THEME.BG
closeTopBtn.BorderSizePixel = 0
closeTopBtn.Text = "×"
closeTopBtn.TextColor3 = THEME.SubText
closeTopBtn.Font = Enum.Font.GothamBold
closeTopBtn.TextSize = 16
closeTopBtn.AutoButtonColor = false
closeTopBtn.Parent = topBar
round(closeTopBtn, 6)
stroke(closeTopBtn, THEME.Stroke, 1, 0.1)

-- CONTENT AREA (2-COLUMN SECTIONED CARDS)
local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -68, 1, -86)
content.Position = UDim2.fromOffset(60, 56)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 2
content.ScrollBarImageColor3 = THEME.Accent
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.Parent = holder

onThemeChange(function()
    content.ScrollBarImageColor3 = THEME.Accent
end)

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -5, 0, 58)
grid.CellPadding = UDim2.fromOffset(10, 8)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = content

local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 2)
contentPad.PaddingBottom = UDim.new(0, 6)
contentPad.Parent = content

-- BOTTOM STATUS BAR (LIKE SCREENSHOT)
local bottomBar = Instance.new("Frame")
bottomBar.Size = UDim2.new(1, 0, 0, 24)
bottomBar.Position = UDim2.new(0, 0, 1, -24)
bottomBar.BackgroundColor3 = THEME.Sidebar
bottomBar.BorderSizePixel = 0
bottomBar.Parent = holder

local bottomDivider = Instance.new("Frame")
bottomDivider.Size = UDim2.new(1, 0, 0, 1)
bottomDivider.BackgroundColor3 = THEME.Stroke
bottomDivider.BorderSizePixel = 0
bottomDivider.Parent = bottomBar

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -16, 1, 0)
footer.Position = UDim2.fromOffset(8, 0)
footer.BackgroundTransparency = 1
footer.TextColor3 = THEME.SubText
footer.Font = Enum.Font.Gotham
footer.TextSize = 10
footer.TextXAlignment = Enum.TextXAlignment.Center
footer.Parent = bottomBar

local function updateFooter()
    footer.Text = string.format("Extazy v2.0 | FTAP  •  %s — меню  •  %s — курсор  •  %s — камера  •  %s — тп  •  %s — ресет", MENU_KEY.Name, CURSOR_KEY.Name, CAMERA_KEY.Name, TELEPORT_KEY.Name, RESET_KEY.Name)
end
updateFooter()

-- FLOATING SETTINGS PANEL (YELLOW SLIDERS LIKE SCREENSHOT)
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPopup"
settingsPanel.AnchorPoint = Vector2.new(0, 0.5)
settingsPanel.Size = UDim2.fromOffset(232, 240)
settingsPanel.Position = UDim2.new(0.5, 336, 0.5, 0)
settingsPanel.BackgroundColor3 = THEME.BG
settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false
settingsPanel.Parent = gui
round(settingsPanel, 8)
local setPanelStroke = stroke(settingsPanel, THEME.Stroke, 1.2, 0)

local setScale = Instance.new("UIScale")
setScale.Parent = settingsPanel
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then
        local base = math.min(1, (cam.ViewportSize.X - 20) / 670, (cam.ViewportSize.Y - 20) / 465)
        setScale.Scale = math.clamp(base * UI_SCALE_MULT, 0.5, 1.35)
    end
end)

local setHeader = Instance.new("Frame")
setHeader.Size = UDim2.new(1, 0, 0, 34)
setHeader.BackgroundColor3 = THEME.Sidebar
setHeader.BorderSizePixel = 0
setHeader.Parent = settingsPanel
round(setHeader, 8)

local setHeaderLine = Instance.new("Frame")
setHeaderLine.Size = UDim2.new(1, 0, 0, 1)
setHeaderLine.Position = UDim2.new(0, 0, 1, -1)
setHeaderLine.BackgroundColor3 = THEME.Stroke
setHeaderLine.BorderSizePixel = 0
setHeaderLine.Parent = setHeader

local setTitle = Instance.new("TextLabel")
setTitle.Size = UDim2.new(1, -40, 1, 0)
setTitle.Position = UDim2.fromOffset(12, 0)
setTitle.BackgroundTransparency = 1
setTitle.Text = "⚙  Настройки"
setTitle.TextColor3 = THEME.Accent
setTitle.Font = Enum.Font.GothamBold
setTitle.TextSize = 12
setTitle.TextXAlignment = Enum.TextXAlignment.Left
setTitle.Parent = setHeader

local setClose = Instance.new("TextButton")
setClose.Size = UDim2.fromOffset(24, 24)
setClose.Position = UDim2.new(1, -28, 0.5, -12)
setClose.BackgroundTransparency = 1
setClose.Text = "×"
setClose.TextColor3 = THEME.SubText
setClose.Font = Enum.Font.GothamBold
setClose.TextSize = 16
setClose.Parent = setHeader

local function closeSettingsPanel()
    settingsPanel.Visible = false
end
setClose.Activated:Connect(closeSettingsPanel)

local setBody = Instance.new("ScrollingFrame")
setBody.Size = UDim2.new(1, -16, 1, -44)
setBody.Position = UDim2.fromOffset(8, 38)
setBody.BackgroundTransparency = 1
setBody.BorderSizePixel = 0
setBody.ScrollBarThickness = 2
setBody.ScrollBarImageColor3 = THEME.Accent
setBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
setBody.CanvasSize = UDim2.new(0, 0, 0, 0)
setBody.Parent = settingsPanel

onThemeChange(function()
    setTitle.TextColor3 = THEME.Accent
    setBody.ScrollBarImageColor3 = THEME.Accent
end)

local setLayout = Instance.new("UIListLayout")
setLayout.Padding = UDim.new(0, 7)
setLayout.SortOrder = Enum.SortOrder.LayoutOrder
setLayout.Parent = setBody

-- DRAGGING
local function makeDraggable(dragHandle, targetFrame)
    local dragging, dragStart, startPos
    connect(dragHandle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = targetFrame.Position
        end
    end)
    connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
end
makeDraggable(topBar, holder)
makeDraggable(setHeader, settingsPanel)

-- SETTINGS BUILDERS (FULL-FILL ACCENT SLIDERS LIKE SCREENSHOT)
local function clearSettings()
    for _, child in ipairs(setBody:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end
end

local function openSettingsFor(moduleName, buildFn)
    clearSettings()
    setTitle.Text = "⚙  " .. moduleName
    local totalHeight = buildFn(setBody) or 140
    settingsPanel.Size = UDim2.fromOffset(232, math.clamp(totalHeight + 48, 96, 360))
    settingsPanel.Position = UDim2.new(
        holder.Position.X.Scale, holder.Position.X.Offset - 336 - 242,
        holder.Position.Y.Scale, holder.Position.Y.Offset
    )
    settingsPanel.Visible = true
end

local function addSettingSlider(parent, labelText, minVal, maxVal, currentVal, step, onChange)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 26)
    frame.BackgroundColor3 = THEME.Card
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = true
    frame.Parent = parent
    round(frame, 4)
    stroke(frame, THEME.Stroke, 1, 0.25)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Size = UDim2.fromScale(0, 1)
    fill.Parent = frame
    round(fill, 4)

    local textLbl = Instance.new("TextLabel")
    textLbl.Size = UDim2.fromScale(1, 1)
    textLbl.BackgroundTransparency = 1
    textLbl.Text = labelText .. ": " .. tostring(currentVal)
    textLbl.TextColor3 = Color3.fromRGB(16, 16, 18)
    textLbl.TextStrokeTransparency = 0.78
    textLbl.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
    textLbl.Font = Enum.Font.GothamBold
    textLbl.TextSize = 11
    textLbl.ZIndex = 3
    textLbl.Parent = frame

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.fromScale(1, 1)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.ZIndex = 4
    hit.Parent = frame

    local function update(v)
        local snapped = math.floor((v - minVal) / step + 0.5) * step + minVal
        snapped = math.clamp(snapped, minVal, maxVal)
        local t = (snapped - minVal) / (maxVal - minVal)
        fill.Size = UDim2.fromScale(t, 1)
        local valStr = step < 1 and string.format("%.2f", snapped) or tostring(snapped)
        textLbl.Text = labelText .. ": " .. valStr
        textLbl.TextColor3 = (t > 0.45) and Color3.fromRGB(16, 16, 18) or THEME.Text
        textLbl.TextStrokeTransparency = (t > 0.45) and 0.85 or 1
        onChange(snapped)
    end

    local function slide(x)
        if frame.AbsoluteSize.X <= 0 then return end
        local t = math.clamp((x - frame.AbsolutePosition.X) / frame.AbsoluteSize.X, 0, 1)
        update(minVal + t * (maxVal - minVal))
    end

    local drag
    connect(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then drag = "mouse"; slide(input.Position.X)
        elseif input.UserInputType == Enum.UserInputType.Touch then drag = input; slide(input.Position.X) end
    end)
    connect(UIS.InputChanged, function(input)
        if (drag == "mouse" and input.UserInputType == Enum.UserInputType.MouseMovement) or input == drag then slide(input.Position.X) end
    end)
    connect(UIS.InputEnded, function(input)
        if (drag == "mouse" and input.UserInputType == Enum.UserInputType.MouseButton1) or input == drag then drag = nil end
    end)
    update(currentVal)
end

local function addSettingModeList(parent, items, selectedId, onSelect)
    local buttons = {}
    for i = 0, #items do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 26)
        b.BackgroundColor3 = (i == selectedId) and THEME.Accent or THEME.Card
        b.BorderSizePixel = 0
        b.Text = items[i]
        b.TextColor3 = (i == selectedId) and Color3.fromRGB(14, 14, 16) or THEME.Text
        b.Font = Enum.Font.GothamSemibold
        b.TextSize = 11
        b.AutoButtonColor = false
        b.Parent = parent
        round(b, 4)
        local s = stroke(b, (i == selectedId) and THEME.Accent or THEME.Stroke, 1, 0.25)

        buttons[i] = {btn = b, stroke = s}
        b.Activated:Connect(function()
            selectedId = i
            for id, data in pairs(buttons) do
                local active = (id == selectedId)
                data.btn.BackgroundColor3 = active and THEME.Accent or THEME.Card
                data.btn.TextColor3 = active and Color3.fromRGB(14, 14, 16) or THEME.Text
                data.stroke.Color = active and THEME.Accent or THEME.Stroke
            end
            onSelect(i)
        end)
    end
end

-- ============================================================
-- FEATURE LOGIC
-- ============================================================
local originalFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local currentFov = originalFov
local function setFov(value)
    currentFov = math.clamp(math.round(value), 30, 120)
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = currentFov end
end

local thirdPerson = false
local originalCameraMode, originalCameraMinZoom, originalCameraMaxZoom = player.CameraMode, player.CameraMinZoomDistance, player.CameraMaxZoomDistance
local switchCameraCallback = nil
local function switchCamera()
    thirdPerson = not thirdPerson
    if thirdPerson then
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance, player.CameraMaxZoomDistance = THIRD_PERSON_DISTANCE, THIRD_PERSON_DISTANCE
    else
        player.CameraMinZoomDistance, player.CameraMaxZoomDistance, player.CameraMode = originalCameraMinZoom, originalCameraMaxZoom, originalCameraMode
    end
    if switchCameraCallback then switchCameraCallback(thirdPerson) end
end

local origBrightness, origClockTime, origGlobalShadows, origAmbient, origOutdoorAmbient = Lighting.Brightness, Lighting.ClockTime, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient
local fullbrightEnabled = false
local function setFullbright(on)
    fullbrightEnabled = on
    if on then
        Lighting.Brightness, Lighting.GlobalShadows = 2.5, false
        Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 195), Color3.fromRGB(185, 185, 195)
    else
        Lighting.Brightness, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = origBrightness, origGlobalShadows, origAmbient, origOutdoorAmbient
    end
end

local espEnabled, espColorId, espColor, espHighlights = false, 1, COLOR_VALUES[1], {}
local function applyHighlight(char)
    if not espEnabled or not char then return end
    local old = char:FindFirstChild("VisualESP")
    if old then old.OutlineColor = espColor; old.FillColor = espColor; return end
    local hl = Instance.new("Highlight")
    hl.Name, hl.Adornee, hl.FillColor, hl.FillTransparency = "VisualESP", char, espColor, 0.78
    hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = espColor, 0.1, Enum.HighlightDepthMode.AlwaysOnTop, char
    table.insert(espHighlights, hl)
end
local function clearESP()
    for _, hl in ipairs(espHighlights) do if hl and hl.Parent then hl:Destroy() end end
    table.clear(espHighlights)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then local old = p.Character:FindFirstChild("VisualESP"); if old then old:Destroy() end end
    end
end
local function setESP(on)
    espEnabled = on; clearESP()
    if on then for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then applyHighlight(p.Character) end end end
end
for _, p in ipairs(Players:GetPlayers()) do if p ~= player then connect(p.CharacterAdded, function(c) if espEnabled then applyHighlight(c) end end) end end
connect(Players.PlayerAdded, function(p) if p ~= player then connect(p.CharacterAdded, function(c) if espEnabled then applyHighlight(c) end end) end end)

local originalWater = { Transparency = terrain.WaterTransparency, Reflectance = terrain.WaterReflectance, WaveSize = terrain.WaterWaveSize, WaveSpeed = terrain.WaterWaveSpeed }
local waterParts = {}
local function setNoWater(on)
    if on then
        terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed = 1, 0, 0, 0
        table.clear(waterParts)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local n = obj.Name:lower()
                if n:find("water", 1, true) or n:find("ocean", 1, true) or n:find("sea", 1, true) then waterParts[obj] = obj.Transparency; obj.Transparency = 1 end
            end
        end
    else
        terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed = originalWater.Transparency, originalWater.Reflectance, originalWater.WaveSize, originalWater.WaveSpeed
        for obj, oldTrans in pairs(waterParts) do if obj.Parent then obj.Transparency = oldTrans end end
        table.clear(waterParts)
    end
end

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local originalFogStart, originalFogEnd = Lighting.FogStart, Lighting.FogEnd
local originalDensity, originalHaze, originalGlare = atmosphere and atmosphere.Density or 0, atmosphere and atmosphere.Haze or 0, atmosphere and atmosphere.Glare or 0
local function setNoFog(on)
    Lighting.FogStart, Lighting.FogEnd = on and 100000 or originalFogStart, on and 100001 or originalFogEnd
    if atmosphere then atmosphere.Density, atmosphere.Haze, atmosphere.Glare = on and 0 or originalDensity, on and 0 or originalHaze, on and 0 or originalGlare end
end

local fpsBoostSaved = {}
local function setFpsBoost(on)
    if on then
        Lighting.GlobalShadows = false; table.clear(fpsBoostSaved)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                if obj.Enabled then fpsBoostSaved[obj] = { type = "effect", val = true }; obj.Enabled = false end
            elseif obj:IsA("BasePart") and not obj:IsDescendantOf(player.Character or gui) then
                fpsBoostSaved[obj] = { type = "part", mat = obj.Material, cast = obj.CastShadow }
                obj.Material, obj.CastShadow = Enum.Material.SmoothPlastic, false
            end
        end
    else
        if not fullbrightEnabled then Lighting.GlobalShadows = origGlobalShadows end
        for obj, data in pairs(fpsBoostSaved) do
            if obj and obj.Parent then
                if data.type == "effect" then obj.Enabled = data.val
                elseif data.type == "part" then obj.Material, obj.CastShadow = data.mat, data.cast end
            end
        end
        table.clear(fpsBoostSaved)
    end
end

local skyMode = 0
local skyModes = { [0] = "Оригинал", [1] = "Космос", [2] = "Луна", [3] = "Серые облака" }
local originalSky, customSky = Lighting:FindFirstChildOfClass("Sky"), nil
local skyPresets = {
    [1] = { Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296", Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454286", Rt = "rbxassetid://159454300", Up = "rbxassetid://159454288" },
    [2] = { Bk = "rbxassetid://12064107", Dn = "rbxassetid://12064152", Ft = "rbxassetid://12064121", Lf = "rbxassetid://12063984", Rt = "rbxassetid://12064115", Up = "rbxassetid://12064131" },
    [3] = { Bk = "rbxassetid://4498828382", Dn = "rbxassetid://4498828382", Ft = "rbxassetid://4498828382", Lf = "rbxassetid://4498828382", Rt = "rbxassetid://4498828382", Up = "rbxassetid://4498828382" },
}
local function applySky(id)
    skyMode = id
    if customSky then customSky:Destroy(); customSky = nil end
    if id == 0 then if originalSky then originalSky.Parent = Lighting end; return end
    if originalSky then originalSky.Parent = nil end
    local preset = skyPresets[id]
    customSky = Instance.new("Sky"); customSky.Name = "CustomSkybox"
    customSky.SkyboxBk, customSky.SkyboxDn, customSky.SkyboxFt = preset.Bk, preset.Dn, preset.Ft
    customSky.SkyboxLf, customSky.SkyboxRt, customSky.SkyboxUp = preset.Lf, preset.Rt, preset.Up
    customSky.SunTextureId, customSky.MoonTextureId, customSky.StarCount = "", "", 0
    customSky.Parent = Lighting
end

local palletMode = 0
local weakMeta = { __mode = "k" }
local originals, styledParts = setmetatable({}, weakMeta), setmetatable({}, weakMeta)
local palletNames = { [0] = "Оригинал", [1] = "Чёрная", [2] = "Неон-жёлт.", [3] = "Неон-фиол.", [4] = "Неон-красный", [5] = "Неон-голубой", [6] = "Неон-зелёный", [7] = "Золото", [8] = "Стекло" }
local palletStyles = {
    [1] = { Color = Color3.fromRGB(0, 0, 0),       Material = Enum.Material.SmoothPlastic, Reflectance = 0 },
    [2] = { Color = Color3.fromRGB(240, 230, 40),  Material = Enum.Material.Neon,          Reflectance = 0 },
    [3] = { Color = Color3.fromRGB(165, 65, 255),  Material = Enum.Material.Neon,          Reflectance = 0 },
    [4] = { Color = Color3.fromRGB(255, 45, 70),   Material = Enum.Material.Neon,          Reflectance = 0 },
    [5] = { Color = Color3.fromRGB(0, 210, 255),   Material = Enum.Material.Neon,          Reflectance = 0 },
    [6] = { Color = Color3.fromRGB(65, 255, 110),  Material = Enum.Material.Neon,          Reflectance = 0 },
    [7] = { Color = Color3.fromRGB(255, 200, 65),  Material = Enum.Material.Metal,         Reflectance = 0.35 },
    [8] = { Color = Color3.fromRGB(165, 220, 255), Material = Enum.Material.Glass,         Reflectance = 0.2, Transparency = 0.45 },
}
local function isPalletName(name) local l = name:lower(); return l:find("palette", 1, true) ~= nil or l:find("pallet", 1, true) ~= nil end
local function isPalletPart(item)
    if not item or not item:IsA("BasePart") then return false end
    if isPalletName(item.Name) then return true end
    local cur = item.Parent
    while cur and cur ~= workspace do if isPalletName(cur.Name) then return true end; cur = cur.Parent end
    return false
end
local function saveOriginal(part)
    if originals[part] then return originals[part] end
    local st = { Color = part.Color, Material = part.Material, Transparency = part.Transparency, Reflectance = part.Reflectance, textures = {}, appearances = {} }
    if part:IsA("MeshPart") then st.TextureID = part.TextureID end
    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then st.textures[item] = item.Transparency
        elseif item:IsA("SurfaceAppearance") then table.insert(st.appearances, item) end
    end
    originals[part] = st; return st
end
local function hideSurfaceTextures(part, st)
    if part:IsA("MeshPart") then part.TextureID = "" end
    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then st.textures[item] = st.textures[item] or item.Transparency; item.Transparency = 1
        elseif item:IsA("SurfaceAppearance") then if not table.find(st.appearances, item) then table.insert(st.appearances, item) end; item.Parent = nil end
    end
end
local function stylePart(part, targetMode)
    local style = palletStyles[targetMode]
    if not style or styledParts[part] == targetMode then return end
    styledParts[part] = targetMode
    local st = saveOriginal(part); hideSurfaceTextures(part, st)
    part.Color, part.Material, part.Reflectance, part.Transparency = style.Color, style.Material, style.Reflectance, style.Transparency or st.Transparency
end
local function restorePallet()
    table.clear(styledParts)
    for part, st in pairs(originals) do
        if part.Parent then
            part.Color, part.Material, part.Transparency, part.Reflectance = st.Color, st.Material, st.Transparency, st.Reflectance
            if st.TextureID ~= nil then part.TextureID = st.TextureID end
            for t, tr in pairs(st.textures) do if t.Parent then t.Transparency = tr end end
            for _, a in ipairs(st.appearances) do a.Parent = part end
        end
    end
end
local function applyPallet(newMode)
    palletMode = newMode; restorePallet()
    if newMode == 0 then return end
    for _, item in ipairs(workspace:GetDescendants()) do if isPalletPart(item) then stylePart(item, newMode) end end
end
connect(workspace.DescendantAdded, function(item)
    if palletMode == 0 then return end
    if item:IsA("BasePart") then if isPalletPart(item) then stylePart(item, palletMode) end
    elseif item:IsA("Decal") or item:IsA("Texture") or item:IsA("SurfaceAppearance") then
        local part = item.Parent
        if isPalletPart(part) then
            local st = saveOriginal(part)
            if item:IsA("SurfaceAppearance") then if not table.find(st.appearances, item) then table.insert(st.appearances, item) end; item.Parent = nil
            else st.textures[item] = st.textures[item] or item.Transparency; item.Transparency = 1 end
        end
    end
end)

local cursorFree, previousBehavior, previousIcon, cursorCallback = false, nil, nil, nil
local function setCursor(free)
    if cursorFree == free then return end
    cursorFree = free
    if free then previousBehavior, previousIcon = UIS.MouseBehavior, UIS.MouseIconEnabled; UIS.MouseBehavior, UIS.MouseIconEnabled = Enum.MouseBehavior.Default, true
    else UIS.MouseBehavior, UIS.MouseIconEnabled = previousBehavior or Enum.MouseBehavior.Default, previousIcon ~= false end
    if cursorCallback then cursorCallback(free) end
end
connect(player.Idled, function() if ANTI_AFK_ENABLED then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end end)

-- ============================================================
-- MODULE & CATEGORY SYSTEM (ICON RAIL)
-- ============================================================
local categories = {"Visual", "Crosshair", "World", "Player", "Binds", "Themes", "Settings"}
local categoryIcons = { Visual = "👁", Crosshair = "⊕", World = "◎", Player = "웃", Binds = "⌨", Themes = "✦", Settings = "⚙" }
local categorySubs = {
    Visual = "Визуальные модули и камера",
    Crosshair = "Формы и настройки прицела",
    World = "Мир, небо, туман и оптимизация",
    Player = "Движение, телепорт и HUD",
    Binds = "Назначение горячих клавиш",
    Themes = "Цветовые акценты Extazy",
    Settings = "Прозрачность, масштаб и сброс",
}
local activeCategory = "Visual"
local navButtons = {}
local modules = {}

local function refreshModules()
    local q = searchBox.Text:lower()
    for _, m in ipairs(modules) do
        local matchCat = (q ~= "") or (m.category == activeCategory)
        local matchSearch = (q == "") or m.name:lower():find(q, 1, true) or m.desc:lower():find(q, 1, true)
        m.card.Visible = matchCat and matchSearch
    end
end

local function refreshNav()
    tabTitle.Text = activeCategory
    tabSub.Text = categorySubs[activeCategory] or ""
    for name, data in pairs(navButtons) do
        local isAct = (name == activeCategory)
        data.indicator.Visible = isAct
        data.indicator.BackgroundColor3 = THEME.Accent
        data.btn.TextColor3 = isAct and THEME.Accent or THEME.SubText
        data.btn.BackgroundColor3 = isAct and THEME.Card or THEME.Sidebar
        data.btn.BackgroundTransparency = isAct and 0 or 1
    end
end
onThemeChange(refreshNav)

for _, cat in ipairs(categories) do
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 38)
    wrap.BackgroundTransparency = 1
    wrap.Parent = navList

    local indicator = Instance.new("Frame")
    indicator.Size = UDim2.fromOffset(3, 22)
    indicator.Position = UDim2.new(0, 0, 0.5, -11)
    indicator.BackgroundColor3 = THEME.Accent
    indicator.BorderSizePixel = 0
    indicator.Visible = (cat == activeCategory)
    indicator.Parent = wrap
    round(indicator, 3)

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(36, 34)
    b.Position = UDim2.new(0.5, -18, 0.5, -17)
    b.BackgroundColor3 = (cat == activeCategory) and THEME.Card or THEME.Sidebar
    b.BackgroundTransparency = (cat == activeCategory) and 0 or 1
    b.BorderSizePixel = 0
    b.Text = categoryIcons[cat]
    b.TextColor3 = (cat == activeCategory) and THEME.Accent or THEME.SubText
    b.Font = Enum.Font.GothamBold
    b.TextSize = 16
    b.AutoButtonColor = false
    b.Parent = wrap
    round(b, 6)

    navButtons[cat] = { btn = b, indicator = indicator }
    b.Activated:Connect(function()
        activeCategory = cat; searchBox.Text = ""
        refreshNav(); refreshModules()
    end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refreshModules)

-- SECTION-STYLE CHECKBOX CARD (LIKE SCREENSHOT)
local function addModule(opts)
    local enabled = opts.defaultEnabled or false

    local card = Instance.new("TextButton")
    card.BackgroundColor3 = THEME.Section
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = false
    card.Parent = content
    round(card, 6)
    local s = stroke(card, enabled and THEME.Accent or THEME.Stroke, 1, enabled and 0.25 or 0.1)

    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(14, 14)
    box.Position = UDim2.fromOffset(10, 11)
    box.BackgroundColor3 = enabled and THEME.Accent or THEME.BG
    box.BorderSizePixel = 0
    box.Parent = card
    round(box, 3)
    local boxStroke = stroke(box, enabled and THEME.Accent or THEME.Stroke, 1, 0)

    local check = Instance.new("TextLabel")
    check.Size = UDim2.fromScale(1, 1)
    check.BackgroundTransparency = 1
    check.Text = enabled and "✓" or ""
    check.TextColor3 = Color3.fromRGB(14, 14, 16)
    check.Font = Enum.Font.GothamBlack
    check.TextSize = 11
    check.Parent = box

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -60, 0, 18)
    nameLbl.Position = UDim2.fromOffset(30, 9)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = opts.name
    nameLbl.TextColor3 = THEME.Text
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 12
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Parent = card

    local descLbl = Instance.new("TextLabel")
    descLbl.Size = UDim2.new(1, -20, 0, 16)
    descLbl.Position = UDim2.fromOffset(10, 32)
    descLbl.BackgroundTransparency = 1
    descLbl.Text = opts.desc
    descLbl.TextColor3 = THEME.SubText
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextSize = 10
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.TextTruncate = Enum.TextTruncate.AtEnd
    descLbl.Parent = card

    local function setState(on, skipCallback)
        enabled = on
        box.BackgroundColor3 = on and THEME.Accent or THEME.BG
        boxStroke.Color = on and THEME.Accent or THEME.Stroke
        check.Text = on and "✓" or ""
        s.Color = on and THEME.Accent or THEME.Stroke
        s.Transparency = on and 0.25 or 0.1
        if not skipCallback and opts.onToggle then opts.onToggle(on) end
    end

    onThemeChange(function()
        if enabled then
            box.BackgroundColor3 = THEME.Accent
            boxStroke.Color = THEME.Accent
            s.Color = THEME.Accent
        end
    end)

    if opts.settings then
        local gear = Instance.new("TextButton")
        gear.Size = UDim2.fromOffset(22, 22)
        gear.Position = UDim2.new(1, -26, 0, 7)
        gear.BackgroundTransparency = 1
        gear.Text = "▾"
        gear.TextColor3 = THEME.SubText
        gear.Font = Enum.Font.GothamBold
        gear.TextSize = 13
        gear.Parent = card
        gear.Activated:Connect(function() openSettingsFor(opts.name, opts.settings) end)
        card.MouseButton2Click:Connect(function() openSettingsFor(opts.name, opts.settings) end)
    end

    card.Activated:Connect(function()
        if opts.customClick then opts.customClick()
        elseif opts.settings and not opts.onToggle then openSettingsFor(opts.name, opts.settings)
        else setState(not enabled) end
    end)

    local mod = { name = opts.name, desc = opts.desc, category = opts.category, card = card, setState = setState, setDesc = function(t) descLbl.Text = t end, getState = function() return enabled end }
    table.insert(modules, mod)
    return mod
end

-- ============================================================
-- VISUAL TAB
-- ============================================================
local fovMod
fovMod = addModule({
    name = "FOV", desc = "Поле зрения: 70", category = "Visual",
    onToggle = function(on) setFov(on and (currentFov == originalFov and 90 or currentFov) or originalFov); fovMod.setDesc("Поле зрения: " .. tostring(currentFov)) end,
    settings = function(parent)
        addSettingSlider(parent, "FOV", 30, 120, currentFov, 1, function(v) setFov(v); fovMod.setDesc("Поле зрения: " .. tostring(currentFov)); fovMod.setState(v ~= originalFov, true) end)
        return 36
    end
})
local palletMod
palletMod = addModule({
    name = "Паллета", desc = "Стиль: Оригинал", category = "Visual",
    onToggle = function(on) applyPallet(on and (palletMode == 0 and 1 or palletMode) or 0); palletMod.setDesc("Стиль: " .. palletNames[palletMode]) end,
    settings = function(parent)
        addSettingModeList(parent, palletNames, palletMode, function(id) applyPallet(id); palletMod.setDesc("Стиль: " .. palletNames[id]); palletMod.setState(id ~= 0, true) end)
        return (#palletNames + 1) * 34
    end
})
local espMod
espMod = addModule({
    name = "ESP", desc = "Обводка: " .. COLOR_NAMES[espColorId], category = "Visual",
    onToggle = function(on) setESP(on) end,
    settings = function(parent)
        addSettingModeList(parent, COLOR_NAMES, espColorId, function(id) espColorId = id; espColor = COLOR_VALUES[id]; espMod.setDesc("Обводка: " .. COLOR_NAMES[id]); if espEnabled then setESP(true) end end)
        return (#COLOR_NAMES + 1) * 34
    end
})
local fbMod = addModule({ name = "Fullbright", desc = "Убирает темноту и тени", category = "Visual", onToggle = function(on) setFullbright(on) end })
local ccMod
ccMod = addModule({
    name = "Цветокоррекция", desc = "Насыщ. и контраст", category = "Visual",
    onToggle = function(on) colorCorrection.Enabled = on end,
    settings = function(parent)
        addSettingSlider(parent, "Saturation", -1, 2, colorCorrection.Saturation, 0.1, function(v) colorCorrection.Saturation = v; colorCorrection.Enabled = true; ccMod.setState(true, true) end)
        addSettingSlider(parent, "Contrast", -0.5, 1, colorCorrection.Contrast, 0.05, function(v) colorCorrection.Contrast = v; colorCorrection.Enabled = true; ccMod.setState(true, true) end)
        return 70
    end
})
local camMod = addModule({ name = "3-е лицо", desc = "Переключение камеры (3)", category = "Visual", onToggle = function(on) if on ~= thirdPerson then switchCamera() end end })
switchCameraCallback = function(isThird) camMod.setState(isThird, true) end

-- ============================================================
-- CROSSHAIR TAB
-- ============================================================
local chToggleMod
local chPresetMods = {}
local chPresets = {
    { id = 1, name = "Классический", desc = "Лучи + точка",       size = 8,  gap = 3, thick = 2, dot = true,  dotSize = 2, ring = false, ringSize = 26, dyn = false },
    { id = 2, name = "Точка",        desc = "Минимум для аима",     size = 0,  gap = 0, thick = 2, dot = true,  dotSize = 4, ring = false, ringSize = 20, dyn = false },
    { id = 3, name = "Крест",        desc = "Длинные лучи",        size = 14, gap = 2, thick = 2, dot = false, dotSize = 2, ring = false, ringSize = 26, dyn = false },
    { id = 4, name = "Круг",         desc = "Кольцо + центр",       size = 5,  gap = 4, thick = 2, dot = true,  dotSize = 2, ring = true,  ringSize = 26, dyn = false },
    { id = 5, name = "Снайпер",       desc = "Тонкое перекрестие",   size = 18, gap = 6, thick = 1, dot = true,  dotSize = 2, ring = true,  ringSize = 42, dyn = false },
    { id = 6, name = "Динамика",     desc = "Разброс в движении",   size = 9,  gap = 4, thick = 2, dot = true,  dotSize = 2, ring = true,  ringSize = 28, dyn = true  },
}
local function syncCrosshairDesc()
    if not chToggleMod then return end
    local preset = chPresets[chPresetId] or chPresets[1]
    chToggleMod.setDesc(string.format("%s • %s", preset.name, COLOR_NAMES[chColorId]))
end
local function applyCrosshairPreset(presetId, autoEnable)
    local p = chPresets[presetId]; if not p then return end
    chPresetId, chSize, chGap, chThick = p.id, p.size, p.gap, p.thick
    chDotEnabled, chDotSize, chRingEnabled, chRingSize, chDynamic = p.dot, p.dotSize, p.ring, p.ringSize, p.dyn
    updateCrosshair(); syncCrosshairDesc()
    for i, m in ipairs(chPresetMods) do m.setState(i == presetId, true) end
    if autoEnable and not crosshair.Visible and chToggleMod then chToggleMod.setState(true) end
end

chToggleMod = addModule({
    name = "Включить прицел", desc = "Классический • Белый", category = "Crosshair",
    onToggle = function(on) crosshair.Visible = on end,
    settings = function(parent)
        addSettingSlider(parent, "Size", 0, 26, chSize, 1, function(v) chSize = v; updateCrosshair() end)
        addSettingSlider(parent, "Gap", 0, 18, chGap, 1, function(v) chGap = v; updateCrosshair() end)
        addSettingSlider(parent, "Thick", 1, 6, chThick, 1, function(v) chThick = v; updateCrosshair() end)
        addSettingSlider(parent, "Ring", 12, 64, chRingSize, 2, function(v) chRingSize = v; chRingEnabled = true; updateCrosshair() end)
        addSettingSlider(parent, "Dot", 1, 10, chDotSize, 1, function(v) chDotSize = v; chDotEnabled = true; updateCrosshair() end)
        addSettingSlider(parent, "Alpha", 0, 0.85, chAlpha, 0.05, function(v) chAlpha = v; updateCrosshair() end)
        addSettingModeList(parent, COLOR_NAMES, chColorId, function(id) chColorId = id; chColor = COLOR_VALUES[id]; updateCrosshair(); syncCrosshairDesc() end)
        return 204 + (#COLOR_NAMES + 1) * 34
    end
})
for _, preset in ipairs(chPresets) do
    chPresetMods[preset.id] = addModule({ name = preset.name, desc = preset.desc, category = "Crosshair", defaultEnabled = (preset.id == chPresetId), customClick = function() applyCrosshairPreset(preset.id, true) end })
end
local chRingMod = addModule({ name = "Круг / Кольцо", desc = "Внешнее кольцо", category = "Crosshair", defaultEnabled = chRingEnabled, onToggle = function(on) chRingEnabled = on; updateCrosshair() end })
local chDotMod = addModule({ name = "Центр. точка", desc = "Точка по центру", category = "Crosshair", defaultEnabled = chDotEnabled, onToggle = function(on) chDotEnabled = on; updateCrosshair() end })
local chOutlineMod = addModule({ name = "Обводка", desc = "Контур для читаемости", category = "Crosshair", defaultEnabled = chOutline, onToggle = function(on) chOutline = on; updateCrosshair() end })
local chDynMod = addModule({ name = "Динамика", desc = "Разброс при беге и прыжке", category = "Crosshair", defaultEnabled = chDynamic, onToggle = function(on) chDynamic = on; updateCrosshair() end })
addModule({
    name = "Сброс прицела", desc = "Вернуть стандартный вид", category = "Crosshair",
    customClick = function()
        chColorId, chColor, chAlpha, chOutline = 0, COLOR_VALUES[0], 0, true
        chOutlineMod.setState(true, true); applyCrosshairPreset(1, false)
        chRingMod.setState(chRingEnabled, true); chDotMod.setState(chDotEnabled, true); chDynMod.setState(chDynamic, true)
    end
})

-- ============================================================
-- WORLD TAB
-- ============================================================
local waterMod = addModule({ name = "Убрать море", desc = "Скрывает воду и волны", category = "World", onToggle = function(on) setNoWater(on) end })
local fogMod = addModule({ name = "Убрать туман", desc = "Чистая видимость вдали", category = "World", onToggle = function(on) setNoFog(on) end })
local fpsBoostMod = addModule({ name = "FPS Boost", desc = "Меньше лагов и теней", category = "World", onToggle = function(on) setFpsBoost(on) end })
local timeMod
timeMod = addModule({
    name = "Время суток", desc = string.format("Час: %.1f", Lighting.ClockTime), category = "World",
    onToggle = function(on) if not on then Lighting.ClockTime = origClockTime; timeMod.setDesc(string.format("Час: %.1f", origClockTime)) end end,
    settings = function(parent)
        addSettingSlider(parent, "Time", 0, 24, Lighting.ClockTime, 0.5, function(v) Lighting.ClockTime = v; timeMod.setDesc(string.format("Час: %.1f", v)); timeMod.setState(true, true) end)
        return 36
    end
})
local skyMod
skyMod = addModule({
    name = "Небо", desc = "Режим: Оригинал", category = "World",
    onToggle = function(on) applySky(on and (skyMode == 0 and 1 or skyMode) or 0); skyMod.setDesc("Режим: " .. skyModes[skyMode]) end,
    settings = function(parent)
        addSettingModeList(parent, skyModes, skyMode, function(id) applySky(id); skyMod.setDesc("Режим: " .. skyModes[id]); skyMod.setState(id ~= 0, true) end)
        return (#skyModes + 1) * 34
    end
})

-- ============================================================
-- PLAYER TAB
-- ============================================================
addModule({ name = "FPS / Ping", desc = "Счётчик в углу экрана", category = "Player", defaultEnabled = true, onToggle = function(on) statsHud.Visible = on end })
local cursorMod = addModule({ name = "Курсор", desc = "Свободный курсор (V)", category = "Player", onToggle = function(on) setCursor(on) end })
cursorCallback = function(isFree) cursorMod.setState(isFree, true) end
local tpMod
tpMod = addModule({
    name = "Телепорт", desc = string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, TELEPORT_DURATION), category = "Player",
    settings = function(parent)
        addSettingSlider(parent, "Duration", 0.1, 1.5, TELEPORT_DURATION, 0.05, function(v) TELEPORT_DURATION = v; tpMod.setDesc(string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, v)) end)
        return 36
    end
})
addModule({ name = "Anti-AFK", desc = "Защита от кика за АФК", category = "Player", onToggle = function(on) ANTI_AFK_ENABLED = on end })
local wsValue = 16
local wsMod
wsMod = addModule({
    name = "Скорость", desc = "WalkSpeed: 16", category = "Player",
    onToggle = function(on) local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = on and wsValue or 16 end end,
    settings = function(parent)
        addSettingSlider(parent, "WalkSpeed", 16, 120, wsValue, 2, function(v) wsValue = v; wsMod.setDesc("WalkSpeed: " .. v); local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and wsMod.getState() then h.WalkSpeed = v end end)
        return 36
    end
})
local function resetCharacter() local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then h.Health = 0 end end
local resetMod = addModule({ name = "Ресет", desc = "Быстрый респавн (T)", category = "Player", customClick = resetCharacter })

-- ============================================================
-- BINDS TAB
-- ============================================================
local waitingForBind = nil
local function registerBind(name, getKey, setKey, onUpdate)
    local bMod
    bMod = addModule({
        name = name, desc = "Клавиша: " .. getKey().Name, category = "Binds",
        customClick = function()
            if waitingForBind then
                waitingForBind.mod.setState(false, true); waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name)
                if waitingForBind.mod == bMod then waitingForBind = nil; return end
            end
            waitingForBind = { mod = bMod, getKey = getKey, setKey = setKey, onUpdate = onUpdate }
            bMod.setState(true, true); bMod.setDesc("Нажми клавишу... (Esc — отмена)")
        end
    })
end
registerBind("Меню", function() return MENU_KEY end, function(k) MENU_KEY = k end, updateFooter)
registerBind("Курсор", function() return CURSOR_KEY end, function(k) CURSOR_KEY = k end, function() cursorMod.setDesc("Свободный курсор (" .. CURSOR_KEY.Name .. ")"); updateFooter() end)
registerBind("3-е лицо", function() return CAMERA_KEY end, function(k) CAMERA_KEY = k end, function() camMod.setDesc("Переключение камеры (" .. CAMERA_KEY.Name .. ")"); updateFooter() end)
registerBind("Телепорт", function() return TELEPORT_KEY end, function(k) TELEPORT_KEY = k end, function() tpMod.setDesc(string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, TELEPORT_DURATION)); updateFooter() end)
registerBind("Ресет", function() return RESET_KEY end, function(k) RESET_KEY = k end, function() resetMod.setDesc("Быстрый респавн (" .. RESET_KEY.Name .. ")"); updateFooter() end)
registerBind("ESP", function() return ESP_KEY end, function(k) ESP_KEY = k end)
registerBind("Прицел", function() return CROSSHAIR_KEY end, function(k) CROSSHAIR_KEY = k end)
registerBind("Fullbright", function() return FULLBRIGHT_KEY end, function(k) FULLBRIGHT_KEY = k end)

-- ============================================================
-- THEMES TAB
-- ============================================================
local themeMods = {}
local function applyTheme(idx)
    local preset = THEME_PRESETS[idx]
    THEME.Accent, THEME.AccentDark, THEME.AccentGlow = preset.Accent, preset.Dark, preset.Glow
    for i, m in ipairs(themeMods) do m.setState(i == idx, true) end
    for _, fn in ipairs(themeListeners) do fn() end
end
for idx, preset in ipairs(THEME_PRESETS) do
    themeMods[idx] = addModule({ name = preset.Name, desc = "Акцент меню", category = "Themes", defaultEnabled = (idx == 1), customClick = function() applyTheme(idx) end })
end

-- ============================================================
-- SETTINGS TAB
-- ============================================================
local function resetAllFeatures()
    setFov(originalFov); fovMod.setState(false, true); fovMod.setDesc("Поле зрения: " .. tostring(originalFov))
    if thirdPerson then switchCamera() end
    applyPallet(0); palletMod.setState(false, true); palletMod.setDesc("Стиль: Оригинал")
    crosshair.Visible = false; chToggleMod.setState(false, true)
    setESP(false); espMod.setState(false, true)
    setFullbright(false); fbMod.setState(false, true)
    colorCorrection.Enabled = false; ccMod.setState(false, true)
    setNoWater(false); waterMod.setState(false, true)
    setNoFog(false); fogMod.setState(false, true)
    setFpsBoost(false); fpsBoostMod.setState(false, true)
    applySky(0); skyMod.setState(false, true); skyMod.setDesc("Режим: Оригинал")
    Lighting.ClockTime = origClockTime; timeMod.setState(false, true); timeMod.setDesc(string.format("Час: %.1f", origClockTime))
    local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = 16 end
    wsMod.setState(false, true); ANTI_AFK_ENABLED = false
end
local function unloadScript()
    resetAllFeatures(); setCursor(false)
    if thirdPerson then thirdPerson = false; player.CameraMode, player.CameraMinZoomDistance, player.CameraMaxZoomDistance = originalCameraMode, originalCameraMinZoom, originalCameraMaxZoom end
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = originalFov end
    pcall(function() RunService:UnbindFromRenderStep("VisualMenuCursor") end)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if menuBlur then menuBlur:Destroy() end; if colorCorrection then colorCorrection:Destroy() end; if gui then gui:Destroy() end
end

addModule({ name = "Размытие фона", desc = "Blur при открытом меню", category = "Settings", onToggle = function(on) MENU_BLUR_ENABLED = on; menuBlur.Enabled = on and holder.Visible; menuBlur.Size = (on and holder.Visible) and 10 or 0 end })
local transMod
transMod = addModule({ name = "Прозрачность", desc = string.format("Прозрачность меню: %d%%", math.floor(MENU_TRANSPARENCY * 100 + 0.5)), category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Alpha", 0, 0.5, MENU_TRANSPARENCY, 0.05, function(v) MENU_TRANSPARENCY = v; holder.BackgroundTransparency, sidebar.BackgroundTransparency, topBar.BackgroundTransparency = v, v, v; transMod.setDesc(string.format("Прозрачность меню: %d%%", math.floor(v * 100 + 0.5))) end)
    return 36
end })
local scaleMod
scaleMod = addModule({ name = "Масштаб GUI", desc = "Размер окна: 1.00x", category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Scale", 0.7, 1.3, UI_SCALE_MULT, 0.05, function(v) UI_SCALE_MULT = v; scaleMod.setDesc(string.format("Размер окна: %.2fx", v)) end)
    return 36
end })
local hudPosMod
hudPosMod = addModule({ name = "Позиция HUD", desc = "FPS/Ping: " .. hudPosNames[hudPosId], category = "Settings", settings = function(parent)
    addSettingModeList(parent, hudPosNames, hudPosId, function(id) setHudPosition(id); hudPosMod.setDesc("FPS/Ping: " .. hudPosNames[id]) end)
    return (#hudPosNames + 1) * 34
end })
addModule({ name = "Сбросить всё", desc = "Вернуть стандартный вид", category = "Settings", customClick = resetAllFeatures })
addModule({ name = "Выгрузить GUI", desc = "Полностью удалить скрипт", category = "Settings", customClick = unloadScript })

-- ============================================================
-- MENU TOGGLE & INPUT
-- ============================================================
local menuOpen = true
local function setMenu(open)
    menuOpen = open
    if open then
        holder.Visible = true
        motionScale.Scale = 0.97
        tween(motionScale, 0.14, {Scale = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    else
        motionScale.Scale = 1
        holder.Visible = false
    end
    setCursor(open)
    menuBlur.Enabled = MENU_BLUR_ENABLED and open
    menuBlur.Size = (MENU_BLUR_ENABLED and open) and 10 or 0
    if not open then
        closeSettingsPanel()
        if waitingForBind then waitingForBind.mod.setState(false, true); waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name); waitingForBind = nil end
    end
end

exitBtn.Activated:Connect(function() setMenu(false) end)
closeTopBtn.Activated:Connect(function() setMenu(false) end)

RunService:BindToRenderStep("VisualMenuCursor", Enum.RenderPriority.Camera.Value + 1, function()
    if cursorFree then UIS.MouseBehavior = Enum.MouseBehavior.Default; UIS.MouseIconEnabled = true end
end)

local teleporting = false
connect(UIS.InputBegan, function(input, processed)
    if waitingForBind then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode ~= Enum.KeyCode.Escape then waitingForBind.setKey(input.KeyCode); if waitingForBind.onUpdate then waitingForBind.onUpdate() end end
            waitingForBind.mod.setState(false, true); waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name); waitingForBind = nil
        end
        return
    end
    if processed or UIS:GetFocusedTextBox() then return end

    if input.KeyCode == MENU_KEY then setMenu(not menuOpen)
    elseif input.KeyCode == CURSOR_KEY then setCursor(not cursorFree)
    elseif input.KeyCode == CAMERA_KEY then switchCamera()
    elseif ESP_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == ESP_KEY then espMod.setState(not espEnabled)
    elseif CROSSHAIR_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CROSSHAIR_KEY then chToggleMod.setState(not crosshair.Visible)
    elseif FULLBRIGHT_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == FULLBRIGHT_KEY then fbMod.setState(not fullbrightEnabled)
    elseif input.KeyCode == RESET_KEY then resetCharacter()
    elseif input.KeyCode == TELEPORT_KEY and not teleporting then
        local character = player.Character
        if not character or not mouse.Target then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then return end
        teleporting = true
        local target = mouse.Hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
        local rotation = root.CFrame.Rotation
        local wasAnchored = root.Anchored
        root.Anchored = true
        local tw = TweenService:Create(root, TweenInfo.new(TELEPORT_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = CFrame.new(target) * rotation})
        tw:Play(); tw.Completed:Wait()
        if root.Parent then root.Anchored = wasAnchored; root.AssemblyLinearVelocity = Vector3.zero end
        teleporting = false
    end
end)

connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = currentFov end
end)

refreshModules()
setMenu(true)
