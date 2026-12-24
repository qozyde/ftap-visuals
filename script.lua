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
local MENU_TRANSPARENCY = 0.0
local MENU_BLUR_ENABLED = false
local ANTI_AFK_ENABLED = false

-- THEMES
local THEME_PRESETS = {
    { Name = "Фиолетовая", Accent = Color3.fromRGB(168, 72, 232),  Dark = Color3.fromRGB(108, 36, 152), Glow = Color3.fromRGB(224, 175, 255) },
    { Name = "Красная",    Accent = Color3.fromRGB(232, 58, 78),   Dark = Color3.fromRGB(145, 26, 40),  Glow = Color3.fromRGB(255, 165, 175) },
    { Name = "Голубая",    Accent = Color3.fromRGB(0, 185, 255),   Dark = Color3.fromRGB(0, 102, 168),  Glow = Color3.fromRGB(165, 235, 255) },
    { Name = "Зелёная",    Accent = Color3.fromRGB(52, 212, 118),  Dark = Color3.fromRGB(22, 128, 66),  Glow = Color3.fromRGB(168, 255, 200) },
    { Name = "Оранжевая",  Accent = Color3.fromRGB(255, 145, 45),  Dark = Color3.fromRGB(178, 82, 15),  Glow = Color3.fromRGB(255, 215, 165) },
    { Name = "Белая",      Accent = Color3.fromRGB(225, 228, 238), Dark = Color3.fromRGB(130, 136, 154), Glow = Color3.fromRGB(255, 255, 255) },
}

local THEME = {
    BG = Color3.fromRGB(10, 10, 14),
    Sidebar = Color3.fromRGB(14, 14, 20),
    Card = Color3.fromRGB(18, 18, 25),
    CardHover = Color3.fromRGB(25, 25, 34),
    Accent = THEME_PRESETS[1].Accent,
    AccentDark = THEME_PRESETS[1].Dark,
    AccentGlow = THEME_PRESETS[1].Glow,
    Stroke = Color3.fromRGB(38, 38, 50),
    Text = Color3.fromRGB(246, 246, 252),
    SubText = Color3.fromRGB(132, 132, 154),
    Off = Color3.fromRGB(48, 48, 62),
}

local COLOR_NAMES = { [0] = "Белый", [1] = "Фиол.", [2] = "Красный", [3] = "Голубой", [4] = "Зелёный", [5] = "Жёлтый" }
local COLOR_VALUES = {
    [0] = Color3.fromRGB(255, 255, 255),
    [1] = Color3.fromRGB(185, 95, 255),
    [2] = Color3.fromRGB(255, 65, 85),
    [3] = Color3.fromRGB(0, 215, 255),
    [4] = Color3.fromRGB(65, 255, 130),
    [5] = Color3.fromRGB(255, 225, 65),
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

local function makeGradient(parent, c1, c2, rotation)
    local g = Instance.new("UIGradient")
    g.Color = ColorSequence.new(c1, c2)
    g.Rotation = rotation or 90
    g.Parent = parent
    return g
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
statsHud.Size = UDim2.fromOffset(150, 28)
statsHud.Position = UDim2.new(1, -14, 0, 12)
statsHud.BackgroundColor3 = THEME.BG
statsHud.BackgroundTransparency = 0.2
statsHud.BorderSizePixel = 0
statsHud.Parent = gui
round(statsHud, 8)
stroke(statsHud, THEME.Stroke, 1.2, 0.25)

local statsDot = Instance.new("Frame")
statsDot.Size = UDim2.fromOffset(6, 6)
statsDot.Position = UDim2.fromOffset(10, 11)
statsDot.BackgroundColor3 = THEME.Accent
statsDot.BorderSizePixel = 0
statsDot.Parent = statsHud
round(statsDot, 6)

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -24, 1, 0)
statsLabel.Position = UDim2.fromOffset(22, 0)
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
    if id == 0 then
        statsHud.AnchorPoint = Vector2.new(1, 0)
        statsHud.Position = UDim2.new(1, -14, 0, 12)
    elseif id == 1 then
        statsHud.AnchorPoint = Vector2.new(0, 0)
        statsHud.Position = UDim2.new(0, 14, 0, 12)
    elseif id == 2 then
        statsHud.AnchorPoint = Vector2.new(1, 1)
        statsHud.Position = UDim2.new(1, -14, 1, -14)
    elseif id == 3 then
        statsHud.AnchorPoint = Vector2.new(0, 1)
        statsHud.Position = UDim2.new(0, 14, 1, -14)
    end
end

local frameCount, elapsed = 0, 0
connect(RunService.RenderStepped, function(dt)
    if not statsHud.Visible then return end
    frameCount += 1
    elapsed += dt
    if elapsed >= 0.4 then
        local fps = math.floor(frameCount / elapsed + 0.5)
        frameCount, elapsed = 0, 0
        local ping = 0
        pcall(function()
            ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)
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
local chSize = 8
local chGap = 3
local chThick = 2
local chAlpha = 0
local chOutline = true
local chDotEnabled = true
local chDotSize = 2
local chRingEnabled = false
local chRingSize = 26
local chDynamic = false
local chDynamicOffset = 0
local chPresetId = 1

local chParts = {}
local chPartStrokes = {}
for i = 1, 4 do
    local p = Instance.new("Frame")
    p.BorderSizePixel = 0
    p.BackgroundColor3 = chColor
    p.Parent = crosshair
    local ps = stroke(p, Color3.fromRGB(0, 0, 0), 1, 0.25)
    chParts[i] = p
    chPartStrokes[i] = ps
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
chRingStroke.Transparency = 0
chRingStroke.Parent = chRing

local function updateCrosshair()
    local gap = chGap + (chDynamic and chDynamicOffset or 0)
    local showLines = chSize > 0
    for i, p in ipairs(chParts) do
        p.Visible = showLines
        p.BackgroundColor3 = chColor
        p.BackgroundTransparency = chAlpha
        local ps = chPartStrokes[i]
        ps.Enabled = chOutline and showLines
        ps.Transparency = math.clamp(chAlpha + 0.25, 0, 1)
    end

    chParts[1].AnchorPoint = Vector2.new(0.5, 1)
    chParts[1].Size = UDim2.fromOffset(chThick, chSize)
    chParts[1].Position = UDim2.new(0.5, 0, 0.5, -gap)

    chParts[2].AnchorPoint = Vector2.new(0.5, 0)
    chParts[2].Size = UDim2.fromOffset(chThick, chSize)
    chParts[2].Position = UDim2.new(0.5, 0, 0.5, gap)

    chParts[3].AnchorPoint = Vector2.new(1, 0.5)
    chParts[3].Size = UDim2.fromOffset(chSize, chThick)
    chParts[3].Position = UDim2.new(0.5, -gap, 0.5, 0)

    chParts[4].AnchorPoint = Vector2.new(0, 0.5)
    chParts[4].Size = UDim2.fromOffset(chSize, chThick)
    chParts[4].Position = UDim2.new(0.5, gap, 0.5, 0)

    chDot.Visible = chDotEnabled
    chDot.Size = UDim2.fromOffset(chDotSize, chDotSize)
    chDot.BackgroundColor3 = chColor
    chDot.BackgroundTransparency = chAlpha
    chDotStroke.Enabled = chOutline and chDotEnabled
    chDotStroke.Transparency = math.clamp(chAlpha + 0.25, 0, 1)

    local ringDiam = chRingSize + (chDynamic and chDynamicOffset * 2 or 0)
    chRing.Visible = chRingEnabled
    chRing.Size = UDim2.fromOffset(ringDiam, ringDiam)
    chRingStroke.Color = chColor
    chRingStroke.Thickness = math.clamp(chThick * 0.85, 1, 3)
    chRingStroke.Transparency = chAlpha
end
updateCrosshair()

connect(RunService.RenderStepped, function(dt)
    if not crosshair.Visible then return end
    local targetOffset = 0
    if chDynamic then
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            local speed = hum.MoveDirection.Magnitude * (hum.WalkSpeed / 16)
            targetOffset = math.clamp(speed * 7, 0, 14)
            if hum.FloorMaterial == Enum.Material.Air then
                targetOffset += 5
            end
        end
    end
    if math.abs(chDynamicOffset - targetOffset) > 0.05 then
        chDynamicOffset += (targetOffset - chDynamicOffset) * math.min(1, dt * 14)
        updateCrosshair()
    end
end)

-- ============================================================
-- MAIN WINDOW (CELESTIAL STYLE)
-- ============================================================
local holder = Instance.new("Frame")
holder.Name = "Main"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Size = UDim2.fromOffset(660, 410)
holder.Position = UDim2.new(0.5, 0, 0.5, 0)
holder.BackgroundColor3 = THEME.BG
holder.BackgroundTransparency = MENU_TRANSPARENCY
holder.BorderSizePixel = 0
holder.Parent = gui
round(holder, 12)
stroke(holder, THEME.Stroke, 1.4, 0.15)

local scale = Instance.new("UIScale")
scale.Parent = holder
local motionScale = Instance.new("UIScale")
motionScale.Scale = 1
motionScale.Parent = holder
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then
        local base = math.min(1, (cam.ViewportSize.X - 20) / 680, (cam.ViewportSize.Y - 20) / 430)
        scale.Scale = math.clamp(base * UI_SCALE_MULT, 0.5, 1.35)
    end
end)

-- LEFT SIDEBAR
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 168, 1, 0)
sidebar.BackgroundColor3 = THEME.Sidebar
sidebar.BackgroundTransparency = MENU_TRANSPARENCY
sidebar.BorderSizePixel = 0
sidebar.Parent = holder
round(sidebar, 12)

local sidebarFix = Instance.new("Frame")
sidebarFix.Size = UDim2.new(0, 14, 1, 0)
sidebarFix.Position = UDim2.new(1, -14, 0, 0)
sidebarFix.BackgroundColor3 = THEME.Sidebar
sidebarFix.BackgroundTransparency = MENU_TRANSPARENCY
sidebarFix.BorderSizePixel = 0
sidebarFix.Parent = sidebar

local sidebarDivider = Instance.new("Frame")
sidebarDivider.Size = UDim2.new(0, 1, 1, 0)
sidebarDivider.Position = UDim2.new(1, 0, 0, 0)
sidebarDivider.BackgroundColor3 = THEME.Stroke
sidebarDivider.BorderSizePixel = 0
sidebarDivider.Parent = sidebar

local brandArea = Instance.new("Frame")
brandArea.Size = UDim2.new(1, 0, 0, 56)
brandArea.BackgroundTransparency = 1
brandArea.Parent = sidebar

local logoBg = Instance.new("Frame")
logoBg.Size = UDim2.fromOffset(32, 32)
logoBg.Position = UDim2.fromOffset(14, 12)
logoBg.BackgroundColor3 = THEME.Accent
logoBg.BorderSizePixel = 0
logoBg.Parent = brandArea
round(logoBg, 8)
local logoGrad = makeGradient(logoBg, THEME.Accent, THEME.AccentDark, 45)

local logoText = Instance.new("TextLabel")
logoText.Size = UDim2.fromScale(1, 1)
logoText.BackgroundTransparency = 1
logoText.Text = "✦"
logoText.TextColor3 = THEME.Text
logoText.Font = Enum.Font.GothamBlack
logoText.TextSize = 18
logoText.Parent = logoBg

local brandTitle = Instance.new("TextLabel")
brandTitle.Size = UDim2.new(1, -56, 0, 20)
brandTitle.Position = UDim2.fromOffset(54, 12)
brandTitle.BackgroundTransparency = 1
brandTitle.Text = "FTAP"
brandTitle.TextColor3 = THEME.Text
brandTitle.Font = Enum.Font.GothamBlack
brandTitle.TextSize = 16
brandTitle.TextXAlignment = Enum.TextXAlignment.Left
brandTitle.Parent = brandArea

local brandSub = Instance.new("TextLabel")
brandSub.Size = UDim2.new(1, -56, 0, 14)
brandSub.Position = UDim2.fromOffset(54, 30)
brandSub.BackgroundTransparency = 1
brandSub.Text = "VISUALS v4.0"
brandSub.TextColor3 = THEME.AccentGlow
brandSub.Font = Enum.Font.GothamBold
brandSub.TextSize = 9
brandSub.TextXAlignment = Enum.TextXAlignment.Left
brandSub.Parent = brandArea

onThemeChange(function()
    logoBg.BackgroundColor3 = THEME.Accent
    logoGrad.Color = ColorSequence.new(THEME.Accent, THEME.AccentDark)
    brandSub.TextColor3 = THEME.AccentGlow
end)

local navLabel = Instance.new("TextLabel")
navLabel.Size = UDim2.new(1, -24, 0, 16)
navLabel.Position = UDim2.fromOffset(14, 62)
navLabel.BackgroundTransparency = 1
navLabel.Text = "Категории"
navLabel.TextColor3 = THEME.SubText
navLabel.Font = Enum.Font.GothamSemibold
navLabel.TextSize = 10
navLabel.TextXAlignment = Enum.TextXAlignment.Left
navLabel.Parent = sidebar

local navList = Instance.new("ScrollingFrame")
navList.Size = UDim2.new(1, -16, 1, -134)
navList.Position = UDim2.fromOffset(8, 82)
navList.BackgroundTransparency = 1
navList.BorderSizePixel = 0
navList.ScrollBarThickness = 0
navList.AutomaticCanvasSize = Enum.AutomaticSize.Y
navList.CanvasSize = UDim2.new(0, 0, 0, 0)
navList.Parent = sidebar

local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 4)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = navList

local exitBtn = Instance.new("TextButton")
exitBtn.Size = UDim2.new(1, -16, 0, 34)
exitBtn.Position = UDim2.new(0, 8, 1, -42)
exitBtn.BackgroundColor3 = THEME.Card
exitBtn.BackgroundTransparency = 0.5
exitBtn.Text = "  ⏻   Скрыть"
exitBtn.TextColor3 = THEME.SubText
exitBtn.Font = Enum.Font.GothamSemibold
exitBtn.TextSize = 12
exitBtn.TextXAlignment = Enum.TextXAlignment.Left
exitBtn.AutoButtonColor = false
exitBtn.Parent = sidebar
round(exitBtn, 8)

exitBtn.MouseEnter:Connect(function()
    tween(exitBtn, 0.14, {BackgroundColor3 = Color3.fromRGB(165, 42, 58), BackgroundTransparency = 0, TextColor3 = THEME.Text})
end)
exitBtn.MouseLeave:Connect(function()
    tween(exitBtn, 0.14, {BackgroundColor3 = THEME.Card, BackgroundTransparency = 0.5, TextColor3 = THEME.SubText})
end)

-- TOP BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -169, 0, 50)
topBar.Position = UDim2.fromOffset(169, 0)
topBar.BackgroundTransparency = 1
topBar.Parent = holder

local searchBg = Instance.new("Frame")
searchBg.Size = UDim2.new(1, -24, 0, 32)
searchBg.Position = UDim2.fromOffset(12, 10)
searchBg.BackgroundColor3 = THEME.Card
searchBg.BorderSizePixel = 0
searchBg.Parent = topBar
round(searchBg, 8)
stroke(searchBg, THEME.Stroke, 1, 0.3)

local searchIcon = Instance.new("TextLabel")
searchIcon.Size = UDim2.fromOffset(26, 32)
searchIcon.Position = UDim2.fromOffset(4, 0)
searchIcon.BackgroundTransparency = 1
searchIcon.Text = "⌕"
searchIcon.TextColor3 = THEME.SubText
searchIcon.Font = Enum.Font.GothamBold
searchIcon.TextSize = 16
searchIcon.Parent = searchBg

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -34, 1, 0)
searchBox.Position = UDim2.fromOffset(30, 0)
searchBox.BackgroundTransparency = 1
searchBox.PlaceholderText = "Поиск функций..."
searchBox.PlaceholderColor3 = THEME.SubText
searchBox.Text = ""
searchBox.TextColor3 = THEME.Text
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 12
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = searchBg

-- CONTENT AREA
local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -193, 1, -76)
content.Position = UDim2.fromOffset(181, 52)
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
grid.CellSize = UDim2.new(0.5, -5, 0, 62)
grid.CellPadding = UDim2.fromOffset(10, 10)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = content

local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 2)
contentPad.PaddingBottom = UDim.new(0, 6)
contentPad.Parent = content

-- FOOTER HINTS
local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -193, 0, 18)
footer.Position = UDim2.new(0, 181, 1, -22)
footer.BackgroundTransparency = 1
footer.TextColor3 = THEME.SubText
footer.Font = Enum.Font.Gotham
footer.TextSize = 10
footer.TextXAlignment = Enum.TextXAlignment.Left
footer.Parent = holder

local function updateFooter()
    footer.Text = string.format(
        "%s — меню  •  %s — курсор  •  %s — камера  •  %s — телепорт  •  %s — ресет",
        MENU_KEY.Name, CURSOR_KEY.Name, CAMERA_KEY.Name, TELEPORT_KEY.Name, RESET_KEY.Name
    )
end
updateFooter()

-- FLOATING SETTINGS PANEL
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPopup"
settingsPanel.AnchorPoint = Vector2.new(0, 0.5)
settingsPanel.Size = UDim2.fromOffset(228, 240)
settingsPanel.Position = UDim2.new(0.5, 342, 0.5, 0)
settingsPanel.BackgroundColor3 = THEME.BG
settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false
settingsPanel.Parent = gui
round(settingsPanel, 12)
local setPanelStroke = stroke(settingsPanel, THEME.Accent, 1.3, 0.25)

local setScale = Instance.new("UIScale")
setScale.Parent = settingsPanel
local settingsMotionScale = Instance.new("UIScale")
settingsMotionScale.Scale = 1
settingsMotionScale.Parent = settingsPanel
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then
        local base = math.min(1, (cam.ViewportSize.X - 20) / 680, (cam.ViewportSize.Y - 20) / 430)
        setScale.Scale = math.clamp(base * UI_SCALE_MULT, 0.5, 1.35)
    end
end)

local setHeader = Instance.new("Frame")
setHeader.Size = UDim2.new(1, 0, 0, 38)
setHeader.BackgroundColor3 = THEME.Accent
setHeader.BorderSizePixel = 0
setHeader.Parent = settingsPanel
round(setHeader, 12)
local setHeaderGrad = makeGradient(setHeader, THEME.Accent, THEME.AccentDark, 90)

local setHeaderFix = Instance.new("Frame")
setHeaderFix.Size = UDim2.new(1, 0, 0, 12)
setHeaderFix.Position = UDim2.new(0, 0, 1, -12)
setHeaderFix.BackgroundColor3 = THEME.AccentDark
setHeaderFix.BorderSizePixel = 0
setHeaderFix.Parent = setHeader

local setTitle = Instance.new("TextLabel")
setTitle.Size = UDim2.new(1, -46, 1, 0)
setTitle.Position = UDim2.fromOffset(14, 0)
setTitle.BackgroundTransparency = 1
setTitle.Text = "⚙  Настройки"
setTitle.TextColor3 = THEME.Text
setTitle.Font = Enum.Font.GothamBold
setTitle.TextSize = 13
setTitle.TextXAlignment = Enum.TextXAlignment.Left
setTitle.Parent = setHeader

local setClose = Instance.new("TextButton")
setClose.Size = UDim2.fromOffset(26, 26)
setClose.Position = UDim2.new(1, -32, 0.5, -13)
setClose.BackgroundTransparency = 1
setClose.Text = "×"
setClose.TextColor3 = THEME.Text
setClose.Font = Enum.Font.GothamBold
setClose.TextSize = 18
setClose.Parent = setHeader
setClose.MouseEnter:Connect(function()
    tween(setClose, 0.12, {TextColor3 = THEME.AccentGlow}, Enum.EasingStyle.Quad)
end)
setClose.MouseLeave:Connect(function()
    tween(setClose, 0.12, {TextColor3 = THEME.Text}, Enum.EasingStyle.Quad)
end)

local function closeSettingsPanel()
    settingsMotionScale.Scale = 1
    settingsPanel.Visible = false
end

setClose.Activated:Connect(closeSettingsPanel)

local setBody = Instance.new("ScrollingFrame")
setBody.Size = UDim2.new(1, -16, 1, -50)
setBody.Position = UDim2.fromOffset(8, 44)
setBody.BackgroundTransparency = 1
setBody.BorderSizePixel = 0
setBody.ScrollBarThickness = 2
setBody.ScrollBarImageColor3 = THEME.Accent
setBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
setBody.CanvasSize = UDim2.new(0, 0, 0, 0)
setBody.Parent = settingsPanel

onThemeChange(function()
    setPanelStroke.Color = THEME.Accent
    setHeader.BackgroundColor3 = THEME.Accent
    setHeaderGrad.Color = ColorSequence.new(THEME.Accent, THEME.AccentDark)
    setHeaderFix.BackgroundColor3 = THEME.AccentDark
    setBody.ScrollBarImageColor3 = THEME.Accent
end)

local setLayout = Instance.new("UIListLayout")
setLayout.Padding = UDim.new(0, 8)
setLayout.SortOrder = Enum.SortOrder.LayoutOrder
setLayout.Parent = setBody

-- DRAGGING
local function makeDraggable(dragHandle, targetFrame)
    local dragging, dragStart, startPos
    connect(dragHandle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = targetFrame.Position
        end
    end)
    connect(UIS.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    connect(UIS.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

makeDraggable(brandArea, holder)
makeDraggable(topBar, holder)
makeDraggable(setHeader, settingsPanel)

-- SETTINGS BUILDERS
local function clearSettings()
    for _, child in ipairs(setBody:GetChildren()) do
        if not child:IsA("UIListLayout") then child:Destroy() end
    end
end

local function openSettingsFor(moduleName, buildFn)
    clearSettings()
    setTitle.Text = "⚙  " .. moduleName
    local totalHeight = buildFn(setBody) or 140
    settingsPanel.Size = UDim2.fromOffset(228, math.clamp(totalHeight + 54, 100, 350))
    settingsPanel.Position = UDim2.new(
        holder.Position.X.Scale, holder.Position.X.Offset - 342 - 240,
        holder.Position.Y.Scale, holder.Position.Y.Offset
    )
    settingsMotionScale.Scale = 0.94
    settingsPanel.Visible = true
    tween(settingsMotionScale, 0.2, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
end

local function addSettingSlider(parent, labelText, minVal, maxVal, currentVal, step, onChange)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 50)
    frame.BackgroundColor3 = THEME.Card
    frame.BorderSizePixel = 0
    frame.Parent = parent
    round(frame, 8)
    stroke(frame, THEME.Stroke, 1, 0.45)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.65, 0, 0, 18)
    lbl.Position = UDim2.fromOffset(10, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = THEME.Text
    lbl.Font = Enum.Font.GothamSemibold
    lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0.35, -10, 0, 18)
    valLbl.Position = UDim2.new(0.65, 0, 0, 6)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(currentVal)
    valLbl.TextColor3 = THEME.AccentGlow
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 11
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = frame

    local track = Instance.new("Frame")
    track.Position = UDim2.fromOffset(10, 33)
    track.Size = UDim2.new(1, -20, 0, 5)
    track.BackgroundColor3 = THEME.Off
    track.BorderSizePixel = 0
    track.Parent = frame
    round(track, 5)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = THEME.Accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    round(fill, 5)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(12, 12)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.BackgroundColor3 = THEME.Text
    knob.BorderSizePixel = 0
    knob.Parent = track
    round(knob, 10)
    stroke(knob, THEME.Accent, 1.5)

    local hit = Instance.new("TextButton")
    hit.Position = UDim2.fromOffset(4, 24)
    hit.Size = UDim2.new(1, -8, 0, 22)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.Parent = frame
    hit.MouseEnter:Connect(function()
        tween(track, 0.12, {BackgroundColor3 = THEME.Stroke}, Enum.EasingStyle.Quad)
    end)
    hit.MouseLeave:Connect(function()
        tween(track, 0.12, {BackgroundColor3 = THEME.Off}, Enum.EasingStyle.Quad)
    end)

    local function update(v)
        local snapped = math.floor((v - minVal) / step + 0.5) * step + minVal
        snapped = math.clamp(snapped, minVal, maxVal)
        local t = (snapped - minVal) / (maxVal - minVal)
        fill.Size = UDim2.fromScale(t, 1)
        knob.Position = UDim2.fromScale(t, 0.5)
        valLbl.Text = step < 1 and string.format("%.2f", snapped) or tostring(snapped)
        onChange(snapped)
    end

    local function slide(x)
        if track.AbsoluteSize.X <= 0 then return end
        local t = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        update(minVal + t * (maxVal - minVal))
    end

    local drag
    connect(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            drag = "mouse"
            slide(input.Position.X)
        elseif input.UserInputType == Enum.UserInputType.Touch then
            drag = input
            slide(input.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(input)
        if (drag == "mouse" and input.UserInputType == Enum.UserInputType.MouseMovement) or input == drag then
            slide(input.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(input)
        if (drag == "mouse" and input.UserInputType == Enum.UserInputType.MouseButton1) or input == drag then
            drag = nil
        end
    end)
    update(currentVal)
end

local function addSettingModeList(parent, items, selectedId, onSelect)
    local buttons = {}
    for i = 0, #items do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 28)
        b.BackgroundColor3 = (i == selectedId) and THEME.Accent or THEME.Card
        b.BorderSizePixel = 0
        b.Text = items[i]
        b.TextColor3 = THEME.Text
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 11
        b.AutoButtonColor = false
        b.Parent = parent
        round(b, 6)
        local s = stroke(b, (i == selectedId) and THEME.AccentGlow or THEME.Stroke, 1, (i == selectedId) and 0.2 or 0.5)

        buttons[i] = {btn = b, stroke = s}
        b.MouseEnter:Connect(function()
            if i ~= selectedId then
                tween(b, 0.12, {BackgroundColor3 = THEME.CardHover}, Enum.EasingStyle.Quad)
                tween(s, 0.12, {Color = THEME.AccentGlow, Transparency = 0.18}, Enum.EasingStyle.Quad)
            end
        end)
        b.MouseLeave:Connect(function()
            if i ~= selectedId then
                tween(b, 0.12, {BackgroundColor3 = THEME.Card}, Enum.EasingStyle.Quad)
                tween(s, 0.12, {Color = THEME.Stroke, Transparency = 0.5}, Enum.EasingStyle.Quad)
            end
        end)
        b.Activated:Connect(function()
            selectedId = i
            for id, data in pairs(buttons) do
                local active = (id == selectedId)
                tween(data.btn, 0.14, {BackgroundColor3 = active and THEME.Accent or THEME.Card})
                tween(data.stroke, 0.14, {Color = active and THEME.AccentGlow or THEME.Stroke, Transparency = active and 0.2 or 0.5})
            end
            onSelect(i)
        end)
    end
end

-- ============================================================
-- FEATURE LOGIC
-- ============================================================

-- 1. FOV
local originalFov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70
local currentFov = originalFov
local function setFov(value)
    currentFov = math.clamp(math.round(value), 30, 120)
    if workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = currentFov
    end
end

-- 2. CAMERA (3RD PERSON)
local thirdPerson = false
local originalCameraMode = player.CameraMode
local originalCameraMinZoom = player.CameraMinZoomDistance
local originalCameraMaxZoom = player.CameraMaxZoomDistance
local switchCameraCallback = nil
local function switchCamera()
    thirdPerson = not thirdPerson
    if thirdPerson then
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = THIRD_PERSON_DISTANCE
        player.CameraMaxZoomDistance = THIRD_PERSON_DISTANCE
    else
        player.CameraMinZoomDistance = originalCameraMinZoom
        player.CameraMaxZoomDistance = originalCameraMaxZoom
        player.CameraMode = originalCameraMode
    end
    if switchCameraCallback then switchCameraCallback(thirdPerson) end
end

-- 3. FULLBRIGHT
local origBrightness = Lighting.Brightness
local origClockTime = Lighting.ClockTime
local origGlobalShadows = Lighting.GlobalShadows
local origAmbient = Lighting.Ambient
local origOutdoorAmbient = Lighting.OutdoorAmbient
local fullbrightEnabled = false

local function setFullbright(on)
    fullbrightEnabled = on
    if on then
        Lighting.Brightness = 2.5
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(185, 185, 195)
        Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 195)
    else
        Lighting.Brightness = origBrightness
        Lighting.GlobalShadows = origGlobalShadows
        Lighting.Ambient = origAmbient
        Lighting.OutdoorAmbient = origOutdoorAmbient
    end
end

-- 4. ESP
local espEnabled = false
local espColorId = 1
local espColor = COLOR_VALUES[1]
local espHighlights = {}

local function applyHighlight(char)
    if not espEnabled or not char then return end
    local old = char:FindFirstChild("VisualESP")
    if old then
        old.OutlineColor = espColor
        old.FillColor = espColor
        return
    end
    local hl = Instance.new("Highlight")
    hl.Name = "VisualESP"
    hl.Adornee = char
    hl.FillColor = espColor
    hl.FillTransparency = 0.78
    hl.OutlineColor = espColor
    hl.OutlineTransparency = 0.1
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = char
    table.insert(espHighlights, hl)
end

local function clearESP()
    for _, hl in ipairs(espHighlights) do
        if hl and hl.Parent then hl:Destroy() end
    end
    table.clear(espHighlights)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            local old = p.Character:FindFirstChild("VisualESP")
            if old then old:Destroy() end
        end
    end
end

local function setESP(on)
    espEnabled = on
    clearESP()
    if on then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                applyHighlight(p.Character)
            end
        end
    end
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= player then
        connect(p.CharacterAdded, function(char)
            if espEnabled then applyHighlight(char) end
        end)
    end
end
connect(Players.PlayerAdded, function(p)
    if p ~= player then
        connect(p.CharacterAdded, function(char)
            if espEnabled then applyHighlight(char) end
        end)
    end
end)

-- 5. WATER
local originalWater = {
    Transparency = terrain.WaterTransparency,
    Reflectance = terrain.WaterReflectance,
    WaveSize = terrain.WaterWaveSize,
    WaveSpeed = terrain.WaterWaveSpeed,
}
local waterParts = {}
local function setNoWater(on)
    if on then
        terrain.WaterTransparency = 1
        terrain.WaterReflectance = 0
        terrain.WaterWaveSize = 0
        terrain.WaterWaveSpeed = 0
        table.clear(waterParts)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local name = obj.Name:lower()
                if name:find("water", 1, true) or name:find("ocean", 1, true) or name:find("sea", 1, true) then
                    waterParts[obj] = obj.Transparency
                    obj.Transparency = 1
                end
            end
        end
    else
        terrain.WaterTransparency = originalWater.Transparency
        terrain.WaterReflectance = originalWater.Reflectance
        terrain.WaterWaveSize = originalWater.WaveSize
        terrain.WaterWaveSpeed = originalWater.WaveSpeed
        for obj, oldTrans in pairs(waterParts) do
            if obj.Parent then obj.Transparency = oldTrans end
        end
        table.clear(waterParts)
    end
end

-- 6. FOG & ATMOSPHERE
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local originalFogStart = Lighting.FogStart
local originalFogEnd = Lighting.FogEnd
local originalDensity = atmosphere and atmosphere.Density or 0
local originalHaze = atmosphere and atmosphere.Haze or 0
local originalGlare = atmosphere and atmosphere.Glare or 0

local function setNoFog(on)
    Lighting.FogStart = on and 100000 or originalFogStart
    Lighting.FogEnd = on and 100001 or originalFogEnd
    if atmosphere then
        atmosphere.Density = on and 0 or originalDensity
        atmosphere.Haze = on and 0 or originalHaze
        atmosphere.Glare = on and 0 or originalGlare
    end
end

-- 7. FPS BOOST
local fpsBoostSaved = {}
local function setFpsBoost(on)
    if on then
        Lighting.GlobalShadows = false
        table.clear(fpsBoostSaved)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Smoke") or obj:IsA("Fire") or obj:IsA("Sparkles") then
                if obj.Enabled then
                    fpsBoostSaved[obj] = { type = "effect", val = true }
                    obj.Enabled = false
                end
            elseif obj:IsA("BasePart") and not obj:IsDescendantOf(player.Character or gui) then
                fpsBoostSaved[obj] = { type = "part", mat = obj.Material, cast = obj.CastShadow }
                obj.Material = Enum.Material.SmoothPlastic
                obj.CastShadow = false
            end
        end
    else
        if not fullbrightEnabled then Lighting.GlobalShadows = origGlobalShadows end
        for obj, data in pairs(fpsBoostSaved) do
            if obj and obj.Parent then
                if data.type == "effect" then
                    obj.Enabled = data.val
                elseif data.type == "part" then
                    obj.Material = data.mat
                    obj.CastShadow = data.cast
                end
            end
        end
        table.clear(fpsBoostSaved)
    end
end

-- 8. SKYBOX
local skyMode = 0
local skyModes = { [0] = "Оригинал", [1] = "Космос", [2] = "Луна", [3] = "Серые облака" }
local originalSky = Lighting:FindFirstChildOfClass("Sky")
local customSky = nil
local skyPresets = {
    [1] = {
        Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296", Ft = "rbxassetid://159454293",
        Lf = "rbxassetid://159454286", Rt = "rbxassetid://159454300", Up = "rbxassetid://159454288",
    },
    [2] = {
        Bk = "rbxassetid://12064107", Dn = "rbxassetid://12064152", Ft = "rbxassetid://12064121",
        Lf = "rbxassetid://12063984", Rt = "rbxassetid://12064115", Up = "rbxassetid://12064131",
    },
    [3] = {
        Bk = "rbxassetid://4498828382", Dn = "rbxassetid://4498828382", Ft = "rbxassetid://4498828382",
        Lf = "rbxassetid://4498828382", Rt = "rbxassetid://4498828382", Up = "rbxassetid://4498828382",
    },
}

local function applySky(id)
    skyMode = id
    if customSky then customSky:Destroy(); customSky = nil end
    if id == 0 then
        if originalSky then originalSky.Parent = Lighting end
        return
    end
    if originalSky then originalSky.Parent = nil end
    local preset = skyPresets[id]
    customSky = Instance.new("Sky")
    customSky.Name = "CustomSkybox"
    customSky.SkyboxBk = preset.Bk
    customSky.SkyboxDn = preset.Dn
    customSky.SkyboxFt = preset.Ft
    customSky.SkyboxLf = preset.Lf
    customSky.SkyboxRt = preset.Rt
    customSky.SkyboxUp = preset.Up
    customSky.SunTextureId = ""
    customSky.MoonTextureId = ""
    customSky.StarCount = 0
    customSky.Parent = Lighting
end

-- 9. PALLET TEXTURES
local palletMode = 0
local weakMeta = { __mode = "k" }
local originals = setmetatable({}, weakMeta)
local styledParts = setmetatable({}, weakMeta)

local palletNames = {
    [0] = "Оригинал", [1] = "Чёрная", [2] = "Неон-фиол.", [3] = "Неон-красный",
    [4] = "Неон-голубой", [5] = "Неон-зелёный", [6] = "Неон-белый", [7] = "Золото", [8] = "Стекло"
}
local palletStyles = {
    [1] = { Color = Color3.fromRGB(0, 0, 0),       Material = Enum.Material.SmoothPlastic, Reflectance = 0 },
    [2] = { Color = Color3.fromRGB(165, 65, 255),  Material = Enum.Material.Neon,          Reflectance = 0 },
    [3] = { Color = Color3.fromRGB(255, 45, 70),   Material = Enum.Material.Neon,          Reflectance = 0 },
    [4] = { Color = Color3.fromRGB(0, 210, 255),   Material = Enum.Material.Neon,          Reflectance = 0 },
    [5] = { Color = Color3.fromRGB(65, 255, 110),  Material = Enum.Material.Neon,          Reflectance = 0 },
    [6] = { Color = Color3.fromRGB(245, 245, 255), Material = Enum.Material.Neon,          Reflectance = 0 },
    [7] = { Color = Color3.fromRGB(255, 200, 65),  Material = Enum.Material.Metal,         Reflectance = 0.35 },
    [8] = { Color = Color3.fromRGB(165, 220, 255), Material = Enum.Material.Glass,         Reflectance = 0.2, Transparency = 0.45 },
}

local function isPalletName(name)
    local lower = name:lower()
    return lower:find("palette", 1, true) ~= nil or lower:find("pallet", 1, true) ~= nil
end

local function isPalletPart(item)
    if not item or not item:IsA("BasePart") then return false end
    if isPalletName(item.Name) then return true end
    local current = item.Parent
    while current and current ~= workspace do
        if isPalletName(current.Name) then return true end
        current = current.Parent
    end
    return false
end

local function saveOriginal(part)
    if originals[part] then return originals[part] end
    local state = { Color = part.Color, Material = part.Material, Transparency = part.Transparency, Reflectance = part.Reflectance, textures = {}, appearances = {} }
    if part:IsA("MeshPart") then state.TextureID = part.TextureID end
    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then
            state.textures[item] = item.Transparency
        elseif item:IsA("SurfaceAppearance") then
            table.insert(state.appearances, item)
        end
    end
    originals[part] = state
    return state
end

local function hideSurfaceTextures(part, state)
    if part:IsA("MeshPart") then part.TextureID = "" end
    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then
            state.textures[item] = state.textures[item] or item.Transparency
            item.Transparency = 1
        elseif item:IsA("SurfaceAppearance") then
            if not table.find(state.appearances, item) then table.insert(state.appearances, item) end
            item.Parent = nil
        end
    end
end

local function stylePart(part, targetMode)
    local style = palletStyles[targetMode]
    if not style or styledParts[part] == targetMode then return end
    styledParts[part] = targetMode
    local state = saveOriginal(part)
    hideSurfaceTextures(part, state)
    part.Color = style.Color
    part.Material = style.Material
    part.Reflectance = style.Reflectance
    part.Transparency = style.Transparency or state.Transparency
end

local function restorePallet()
    table.clear(styledParts)
    for part, state in pairs(originals) do
        if part.Parent then
            part.Color = state.Color
            part.Material = state.Material
            part.Transparency = state.Transparency
            part.Reflectance = state.Reflectance
            if state.TextureID ~= nil then part.TextureID = state.TextureID end
            for texture, transparency in pairs(state.textures) do
                if texture.Parent then texture.Transparency = transparency end
            end
            for _, appearance in ipairs(state.appearances) do appearance.Parent = part end
        end
    end
end

local function applyPallet(newMode)
    palletMode = newMode
    restorePallet()
    if newMode == 0 then return end
    for _, item in ipairs(workspace:GetDescendants()) do
        if isPalletPart(item) then stylePart(item, newMode) end
    end
end

connect(workspace.DescendantAdded, function(item)
    if palletMode == 0 then return end
    if item:IsA("BasePart") then
        if isPalletPart(item) then stylePart(item, palletMode) end
    elseif item:IsA("Decal") or item:IsA("Texture") or item:IsA("SurfaceAppearance") then
        local part = item.Parent
        if isPalletPart(part) then
            local state = saveOriginal(part)
            if item:IsA("SurfaceAppearance") then
                if not table.find(state.appearances, item) then table.insert(state.appearances, item) end
                item.Parent = nil
            else
                state.textures[item] = state.textures[item] or item.Transparency
                item.Transparency = 1
            end
        end
    end
end)

-- 10. CURSOR
local cursorFree = false
local previousBehavior, previousIcon
local cursorCallback = nil
local function setCursor(free)
    if cursorFree == free then return end
    cursorFree = free
    if free then
        previousBehavior = UIS.MouseBehavior
        previousIcon = UIS.MouseIconEnabled
        UIS.MouseBehavior = Enum.MouseBehavior.Default
        UIS.MouseIconEnabled = true
    else
        UIS.MouseBehavior = previousBehavior or Enum.MouseBehavior.Default
        UIS.MouseIconEnabled = previousIcon ~= false
    end
    if cursorCallback then cursorCallback(free) end
end

-- 11. ANTI-AFK
connect(player.Idled, function()
    if ANTI_AFK_ENABLED then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- ============================================================
-- MODULE & CATEGORY SYSTEM
-- ============================================================
local categories = {"Visual", "Crosshair", "World", "Player", "Binds", "Themes", "Settings"}
local categoryIcons = {
    Visual = "◈", Crosshair = "⊕", World = "◎", Player = "◉",
    Binds = "⌨", Themes = "✦", Settings = "⚙"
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
    for name, data in pairs(navButtons) do
        local isAct = (name == activeCategory)
        data.grad.Color = ColorSequence.new(THEME.Accent, THEME.AccentDark)
        data.grad.Enabled = isAct
        data.btn.BackgroundColor3 = isAct and THEME.Accent or THEME.Card
        data.btn.BackgroundTransparency = isAct and 0 or 1
        data.btn.TextColor3 = isAct and THEME.Text or THEME.SubText
    end
end

onThemeChange(refreshNav)

for _, cat in ipairs(categories) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = THEME.Card
    b.BackgroundTransparency = (cat == activeCategory) and 0 or 1
    b.BorderSizePixel = 0
    b.Text = "  " .. categoryIcons[cat] .. "   " .. cat
    b.TextColor3 = (cat == activeCategory) and THEME.Text or THEME.SubText
    b.Font = Enum.Font.GothamSemibold
    b.TextSize = 12
    b.TextXAlignment = Enum.TextXAlignment.Left
    b.AutoButtonColor = false
    b.Parent = navList
    round(b, 8)

    local grad = makeGradient(b, THEME.Accent, THEME.AccentDark, 90)
    grad.Enabled = (cat == activeCategory)

    navButtons[cat] = {btn = b, grad = grad}
    b.MouseEnter:Connect(function()
        if cat ~= activeCategory then
            tween(b, 0.12, {BackgroundColor3 = THEME.CardHover, BackgroundTransparency = 0.15, TextColor3 = THEME.Text}, Enum.EasingStyle.Quad)
        end
    end)
    b.MouseLeave:Connect(function()
        if cat ~= activeCategory then
            tween(b, 0.12, {BackgroundTransparency = 1, TextColor3 = THEME.SubText}, Enum.EasingStyle.Quad)
        end
    end)
    b.Activated:Connect(function()
        activeCategory = cat
        searchBox.Text = ""
        refreshNav()
        refreshModules()
    end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refreshModules)

local function addModule(opts)
    local enabled = opts.defaultEnabled or false

    local card = Instance.new("TextButton")
    card.BackgroundColor3 = enabled and THEME.Accent or THEME.Card
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = false
    card.Parent = content
    round(card, 10)
    local s = stroke(card, enabled and THEME.AccentGlow or THEME.Stroke, 1, enabled and 0.25 or 0.35)
    local grad = makeGradient(card, THEME.Accent, THEME.AccentDark, 90)
    grad.Enabled = enabled

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -44, 0, 20)
    nameLbl.Position = UDim2.fromOffset(12, 11)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = opts.name
    nameLbl.TextColor3 = THEME.Text
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 13
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.Parent = card

    local descLbl = Instance.new("TextLabel")
    descLbl.Size = UDim2.new(1, -24, 0, 18)
    descLbl.Position = UDim2.fromOffset(12, 32)
    descLbl.BackgroundTransparency = 1
    descLbl.Text = opts.desc
    descLbl.TextColor3 = enabled and Color3.fromRGB(235, 220, 250) or THEME.SubText
    descLbl.Font = Enum.Font.Gotham
    descLbl.TextSize = 10
    descLbl.TextXAlignment = Enum.TextXAlignment.Left
    descLbl.TextTruncate = Enum.TextTruncate.AtEnd
    descLbl.Parent = card

    local function setState(on, skipCallback)
        enabled = on
        grad.Color = ColorSequence.new(THEME.Accent, THEME.AccentDark)
        grad.Enabled = on
        tween(card, 0.16, {BackgroundColor3 = on and THEME.Accent or THEME.Card})
        tween(s, 0.16, {Color = on and THEME.AccentGlow or THEME.Stroke, Transparency = on and 0.25 or 0.35})
        tween(descLbl, 0.16, {TextColor3 = on and Color3.fromRGB(235, 220, 250) or THEME.SubText})
        if not skipCallback and opts.onToggle then opts.onToggle(on) end
    end

    card.MouseEnter:Connect(function()
        tween(card, 0.12, {BackgroundColor3 = enabled and THEME.Accent or THEME.CardHover}, Enum.EasingStyle.Quad)
        tween(s, 0.12, {Transparency = 0.05}, Enum.EasingStyle.Quad)
    end)
    card.MouseLeave:Connect(function()
        tween(card, 0.14, {BackgroundColor3 = enabled and THEME.Accent or THEME.Card}, Enum.EasingStyle.Quad)
        tween(s, 0.14, {Transparency = enabled and 0.25 or 0.35}, Enum.EasingStyle.Quad)
    end)

    onThemeChange(function()
        grad.Color = ColorSequence.new(THEME.Accent, THEME.AccentDark)
        if enabled then
            card.BackgroundColor3 = THEME.Accent
            s.Color = THEME.AccentGlow
        end
    end)

    if opts.settings then
        local gear = Instance.new("TextButton")
        gear.Size = UDim2.fromOffset(24, 24)
        gear.Position = UDim2.new(1, -30, 0, 9)
        gear.BackgroundTransparency = 1
        gear.Text = "⚙"
        gear.TextColor3 = THEME.Text
        gear.Font = Enum.Font.GothamBold
        gear.TextSize = 14
        gear.Parent = card
        local gearScale = Instance.new("UIScale")
        gearScale.Parent = gear
        gear.MouseEnter:Connect(function()
            tween(gearScale, 0.12, {Scale = 1.15}, Enum.EasingStyle.Back)
            tween(gear, 0.12, {TextColor3 = THEME.AccentGlow}, Enum.EasingStyle.Quad)
        end)
        gear.MouseLeave:Connect(function()
            tween(gearScale, 0.12, {Scale = 1}, Enum.EasingStyle.Quad)
            tween(gear, 0.12, {TextColor3 = THEME.Text}, Enum.EasingStyle.Quad)
        end)
        gear.Activated:Connect(function() openSettingsFor(opts.name, opts.settings) end)
        card.MouseButton2Click:Connect(function() openSettingsFor(opts.name, opts.settings) end)
        connect(UIS.InputBegan, function(input, processed)
            if processed or input.UserInputType ~= Enum.UserInputType.MouseButton3 then return end
            if not holder.Visible or not card.Visible then return end
            local pos = input.Position
            local topLeft = card.AbsolutePosition
            local size = card.AbsoluteSize
            if pos.X >= topLeft.X and pos.X <= topLeft.X + size.X
                and pos.Y >= topLeft.Y and pos.Y <= topLeft.Y + size.Y then
                openSettingsFor(opts.name, opts.settings)
            end
        end)
    end

    card.Activated:Connect(function()
        if opts.customClick then
            opts.customClick()
        elseif opts.settings and not opts.onToggle then
            openSettingsFor(opts.name, opts.settings)
        else
            setState(not enabled)
        end
    end)

    local mod = {
        name = opts.name, desc = opts.desc, category = opts.category,
        card = card, setState = setState, setDesc = function(t) descLbl.Text = t end,
        getState = function() return enabled end
    }
    table.insert(modules, mod)
    return mod
end

-- ============================================================
-- VISUAL TAB
-- ============================================================
local fovMod
fovMod = addModule({
    name = "FOV", desc = "Поле зрения: 70", category = "Visual",
    onToggle = function(on)
        setFov(on and (currentFov == originalFov and 90 or currentFov) or originalFov)
        fovMod.setDesc("Поле зрения: " .. tostring(currentFov))
    end,
    settings = function(parent)
        addSettingSlider(parent, "Значение FOV", 30, 120, currentFov, 1, function(v)
            setFov(v); fovMod.setDesc("Поле зрения: " .. tostring(currentFov)); fovMod.setState(v ~= originalFov, true)
        end)
        return 60
    end
})

local palletMod
palletMod = addModule({
    name = "Паллета", desc = "Стиль: Оригинал", category = "Visual",
    onToggle = function(on)
        applyPallet(on and (palletMode == 0 and 1 or palletMode) or 0)
        palletMod.setDesc("Стиль: " .. palletNames[palletMode])
    end,
    settings = function(parent)
        addSettingModeList(parent, palletNames, palletMode, function(id)
            applyPallet(id); palletMod.setDesc("Стиль: " .. palletNames[id]); palletMod.setState(id ~= 0, true)
        end)
        return (#palletNames + 1) * 36
    end
})

local espMod
espMod = addModule({
    name = "ESP", desc = "Обводка: Фиол.", category = "Visual",
    onToggle = function(on) setESP(on) end,
    settings = function(parent)
        addSettingModeList(parent, COLOR_NAMES, espColorId, function(id)
            espColorId = id; espColor = COLOR_VALUES[id]; espMod.setDesc("Обводка: " .. COLOR_NAMES[id])
            if espEnabled then setESP(true) end
        end)
        return (#COLOR_NAMES + 1) * 36
    end
})

local fbMod = addModule({
    name = "Fullbright", desc = "Убирает темноту и тени", category = "Visual",
    onToggle = function(on) setFullbright(on) end
})

local ccMod
ccMod = addModule({
    name = "Цветокоррекция", desc = "Насыщ. и контраст", category = "Visual",
    onToggle = function(on) colorCorrection.Enabled = on end,
    settings = function(parent)
        addSettingSlider(parent, "Насыщенность", -1, 2, colorCorrection.Saturation, 0.1, function(v)
            colorCorrection.Saturation = v; colorCorrection.Enabled = true; ccMod.setState(true, true)
        end)
        addSettingSlider(parent, "Контраст", -0.5, 1, colorCorrection.Contrast, 0.05, function(v)
            colorCorrection.Contrast = v; colorCorrection.Enabled = true; ccMod.setState(true, true)
        end)
        return 120
    end
})

local camMod = addModule({
    name = "3-е лицо", desc = "Переключение камеры (3)", category = "Visual",
    onToggle = function(on) if on ~= thirdPerson then switchCamera() end end
})
switchCameraCallback = function(isThird) camMod.setState(isThird, true) end

-- ============================================================
-- CROSSHAIR TAB
-- ============================================================
local chToggleMod
local chPresetMods = {}

local chPresets = {
    { id = 1, name = "Классический", desc = "Лучи + точка",        size = 8,  gap = 3, thick = 2, dot = true,  dotSize = 2, ring = false, ringSize = 26, dyn = false },
    { id = 2, name = "Точка",        desc = "Минимум для аима",      size = 0,  gap = 0, thick = 2, dot = true,  dotSize = 4, ring = false, ringSize = 20, dyn = false },
    { id = 3, name = "Крест",        desc = "Длинные лучи",         size = 14, gap = 2, thick = 2, dot = false, dotSize = 2, ring = false, ringSize = 26, dyn = false },
    { id = 4, name = "Круг",         desc = "Кольцо + центр",        size = 5,  gap = 4, thick = 2, dot = true,  dotSize = 2, ring = true,  ringSize = 26, dyn = false },
    { id = 5, name = "Снайпер",       desc = "Тонкое перекрестие",    size = 18, gap = 6, thick = 1, dot = true,  dotSize = 2, ring = true,  ringSize = 42, dyn = false },
    { id = 6, name = "Динамика",     desc = "Расширяется в движении", size = 9, gap = 4, thick = 2, dot = true,  dotSize = 2, ring = true,  ringSize = 28, dyn = true  },
}

local function syncCrosshairDesc()
    if not chToggleMod then return end
    local preset = chPresets[chPresetId] or chPresets[1]
    chToggleMod.setDesc(string.format("%s • %s", preset.name, COLOR_NAMES[chColorId]))
end

local function applyCrosshairPreset(presetId, autoEnable)
    local p = chPresets[presetId]
    if not p then return end
    chPresetId = presetId
    chSize = p.size
    chGap = p.gap
    chThick = p.thick
    chDotEnabled = p.dot
    chDotSize = p.dotSize
    chRingEnabled = p.ring
    chRingSize = p.ringSize
    chDynamic = p.dyn
    updateCrosshair()
    syncCrosshairDesc()
    for i, m in ipairs(chPresetMods) do
        m.setState(i == presetId, true)
    end
    if autoEnable and not crosshair.Visible and chToggleMod then
        chToggleMod.setState(true)
    end
end

chToggleMod = addModule({
    name = "Включить прицел", desc = "Классический • Белый", category = "Crosshair",
    onToggle = function(on) crosshair.Visible = on end,
    settings = function(parent)
        addSettingSlider(parent, "Размер лучей", 0, 26, chSize, 1, function(v)
            chSize = v; updateCrosshair()
        end)
        addSettingSlider(parent, "Зазор (Gap)", 0, 18, chGap, 1, function(v)
            chGap = v; updateCrosshair()
        end)
        addSettingSlider(parent, "Толщина", 1, 6, chThick, 1, function(v)
            chThick = v; updateCrosshair()
        end)
        addSettingSlider(parent, "Размер кольца", 12, 64, chRingSize, 2, function(v)
            chRingSize = v; chRingEnabled = true; updateCrosshair()
        end)
        addSettingSlider(parent, "Размер точки", 1, 10, chDotSize, 1, function(v)
            chDotSize = v; chDotEnabled = true; updateCrosshair()
        end)
        addSettingSlider(parent, "Прозрачность", 0, 0.85, chAlpha, 0.05, function(v)
            chAlpha = v; updateCrosshair()
        end)
        addSettingModeList(parent, COLOR_NAMES, chColorId, function(id)
            chColorId = id; chColor = COLOR_VALUES[id]; updateCrosshair(); syncCrosshairDesc()
        end)
        return 360 + (#COLOR_NAMES + 1) * 36
    end
})

for _, preset in ipairs(chPresets) do
    local pm = addModule({
        name = preset.name, desc = preset.desc, category = "Crosshair",
        defaultEnabled = (preset.id == chPresetId),
        customClick = function() applyCrosshairPreset(preset.id, true) end
    })
    chPresetMods[preset.id] = pm
end

local chRingMod = addModule({
    name = "Круг / Кольцо", desc = "Внешнее кольцо", category = "Crosshair",
    defaultEnabled = chRingEnabled,
    onToggle = function(on) chRingEnabled = on; updateCrosshair() end
})

local chDotMod = addModule({
    name = "Центр. точка", desc = "Точка по центру", category = "Crosshair",
    defaultEnabled = chDotEnabled,
    onToggle = function(on) chDotEnabled = on; updateCrosshair() end
})

local chOutlineMod = addModule({
    name = "Обводка", desc = "Контур для читаемости", category = "Crosshair",
    defaultEnabled = chOutline,
    onToggle = function(on) chOutline = on; updateCrosshair() end
})

local chDynMod = addModule({
    name = "Динамика", desc = "Разброс при беге и прыжке", category = "Crosshair",
    defaultEnabled = chDynamic,
    onToggle = function(on) chDynamic = on; updateCrosshair() end
})

addModule({
    name = "Сброс прицела", desc = "Вернуть стандартный вид", category = "Crosshair",
    customClick = function()
        chColorId = 0
        chColor = COLOR_VALUES[0]
        chAlpha = 0
        chOutline = true
        chOutlineMod.setState(true, true)
        applyCrosshairPreset(1, false)
        chRingMod.setState(chRingEnabled, true)
        chDotMod.setState(chDotEnabled, true)
        chDynMod.setState(chDynamic, true)
    end
})

-- ============================================================
-- WORLD TAB
-- ============================================================
local waterMod = addModule({
    name = "Убрать море", desc = "Скрывает воду и волны", category = "World",
    onToggle = function(on) setNoWater(on) end
})

local fogMod = addModule({
    name = "Убрать туман", desc = "Чистая видимость вдали", category = "World",
    onToggle = function(on) setNoFog(on) end
})

local fpsBoostMod = addModule({
    name = "FPS Boost", desc = "Меньше лагов и теней", category = "World",
    onToggle = function(on) setFpsBoost(on) end
})

local timeMod
timeMod = addModule({
    name = "Время суток", desc = string.format("Час: %.1f", Lighting.ClockTime), category = "World",
    onToggle = function(on)
        if not on then Lighting.ClockTime = origClockTime; timeMod.setDesc(string.format("Час: %.1f", origClockTime)) end
    end,
    settings = function(parent)
        addSettingSlider(parent, "Время (0 - 24)", 0, 24, Lighting.ClockTime, 0.5, function(v)
            Lighting.ClockTime = v; timeMod.setDesc(string.format("Час: %.1f", v)); timeMod.setState(true, true)
        end)
        return 60
    end
})

local skyMod
skyMod = addModule({
    name = "Небо", desc = "Режим: Оригинал", category = "World",
    onToggle = function(on)
        applySky(on and (skyMode == 0 and 1 or skyMode) or 0)
        skyMod.setDesc("Режим: " .. skyModes[skyMode])
    end,
    settings = function(parent)
        addSettingModeList(parent, skyModes, skyMode, function(id)
            applySky(id); skyMod.setDesc("Режим: " .. skyModes[id]); skyMod.setState(id ~= 0, true)
        end)
        return (#skyModes + 1) * 36
    end
})

-- ============================================================
-- PLAYER TAB
-- ============================================================
local statsMod = addModule({
    name = "FPS / Ping", desc = "Счётчик в углу экрана", category = "Player",
    defaultEnabled = true,
    onToggle = function(on) statsHud.Visible = on end
})

local cursorMod = addModule({
    name = "Курсор", desc = "Свободный курсор (V)", category = "Player",
    onToggle = function(on) setCursor(on) end
})
cursorCallback = function(isFree) cursorMod.setState(isFree, true) end

local tpMod
tpMod = addModule({
    name = "Телепорт", desc = string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, TELEPORT_DURATION), category = "Player",
    settings = function(parent)
        addSettingSlider(parent, "Скорость (сек)", 0.1, 1.5, TELEPORT_DURATION, 0.05, function(v)
            TELEPORT_DURATION = v; tpMod.setDesc(string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, v))
        end)
        return 60
    end
})

addModule({
    name = "Anti-AFK", desc = "Защита от кика за АФК", category = "Player",
    onToggle = function(on) ANTI_AFK_ENABLED = on end
})

local wsValue = 16
local wsMod
wsMod = addModule({
    name = "Скорость", desc = "WalkSpeed: 16", category = "Player",
    onToggle = function(on)
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = on and wsValue or 16 end
    end,
    settings = function(parent)
        addSettingSlider(parent, "WalkSpeed", 16, 120, wsValue, 2, function(v)
            wsValue = v; wsMod.setDesc("WalkSpeed: " .. v)
            local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if hum and wsMod.getState() then hum.WalkSpeed = v end
        end)
        return 60
    end
})

local function resetCharacter()
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then hum.Health = 0 end
end

local resetMod
resetMod = addModule({
    name = "Ресет", desc = "Быстрый респавн (T)", category = "Player",
    customClick = resetCharacter
})

-- ============================================================
-- BINDS TAB
-- ============================================================
local waitingForBind = nil

local function registerBind(name, getKey, setKey, onUpdate)
    local bMod
    bMod = addModule({
        name = name,
        desc = "Клавиша: " .. getKey().Name,
        category = "Binds",
        customClick = function()
            if waitingForBind then
                waitingForBind.mod.setState(false, true)
                waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name)
                if waitingForBind.mod == bMod then waitingForBind = nil; return end
            end
            waitingForBind = { mod = bMod, getKey = getKey, setKey = setKey, onUpdate = onUpdate }
            bMod.setState(true, true)
            bMod.setDesc("Нажми клавишу... (Esc — отмена)")
        end
    })
end

registerBind("Меню", function() return MENU_KEY end, function(k) MENU_KEY = k end, updateFooter)
registerBind("Курсор", function() return CURSOR_KEY end, function(k) CURSOR_KEY = k end, function()
    cursorMod.setDesc("Свободный курсор (" .. CURSOR_KEY.Name .. ")"); updateFooter()
end)
registerBind("3-е лицо", function() return CAMERA_KEY end, function(k) CAMERA_KEY = k end, function()
    camMod.setDesc("Переключение камеры (" .. CAMERA_KEY.Name .. ")"); updateFooter()
end)
registerBind("Телепорт", function() return TELEPORT_KEY end, function(k) TELEPORT_KEY = k end, function()
    tpMod.setDesc(string.format("Клавиша %s  •  %.2fs", TELEPORT_KEY.Name, TELEPORT_DURATION)); updateFooter()
end)
registerBind("Ресет", function() return RESET_KEY end, function(k) RESET_KEY = k end, function()
    resetMod.setDesc("Быстрый респавн (" .. RESET_KEY.Name .. ")")
    updateFooter()
end)
registerBind("ESP", function() return ESP_KEY end, function(k) ESP_KEY = k end)
registerBind("Прицел", function() return CROSSHAIR_KEY end, function(k) CROSSHAIR_KEY = k end)
registerBind("Fullbright", function() return FULLBRIGHT_KEY end, function(k) FULLBRIGHT_KEY = k end)

-- ============================================================
-- THEMES TAB
-- ============================================================
local themeMods = {}
local function applyTheme(idx)
    local preset = THEME_PRESETS[idx]
    THEME.Accent = preset.Accent
    THEME.AccentDark = preset.Dark
    THEME.AccentGlow = preset.Glow
    for i, m in ipairs(themeMods) do m.setState(i == idx, true) end
    for _, fn in ipairs(themeListeners) do fn() end
end

for idx, preset in ipairs(THEME_PRESETS) do
    local tm = addModule({
        name = preset.Name, desc = "Акцент меню", category = "Themes",
        defaultEnabled = (idx == 1),
        customClick = function() applyTheme(idx) end
    })
    themeMods[idx] = tm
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
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.WalkSpeed = 16 end
    wsMod.setState(false, true)
    ANTI_AFK_ENABLED = false
end

local function unloadScript()
    resetAllFeatures()
    setCursor(false)
    if thirdPerson then
        thirdPerson = false
        player.CameraMode = originalCameraMode
        player.CameraMinZoomDistance = originalCameraMinZoom
        player.CameraMaxZoomDistance = originalCameraMaxZoom
    end
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = originalFov end
    pcall(function() RunService:UnbindFromRenderStep("VisualMenuCursor") end)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if menuBlur then menuBlur:Destroy() end
    if colorCorrection then colorCorrection:Destroy() end
    if gui then gui:Destroy() end
end

local blurMod = addModule({
    name = "Размытие фона", desc = "Blur при открытом меню", category = "Settings",
    onToggle = function(on)
        MENU_BLUR_ENABLED = on
        menuBlur.Enabled = on and holder.Visible
        menuBlur.Size = (on and holder.Visible) and 10 or 0
    end
})

local transMod
transMod = addModule({
    name = "Прозрачность", desc = "Прозрачность меню: 0%", category = "Settings",
    settings = function(parent)
        addSettingSlider(parent, "Прозрачность", 0, 0.5, MENU_TRANSPARENCY, 0.05, function(v)
            MENU_TRANSPARENCY = v
            holder.BackgroundTransparency = v
            sidebar.BackgroundTransparency = v
            sidebarFix.BackgroundTransparency = v
            transMod.setDesc(string.format("Прозрачность меню: %d%%", math.floor(v * 100 + 0.5)))
        end)
        return 60
    end
})

local scaleMod
scaleMod = addModule({
    name = "Масштаб GUI", desc = "Размер окна: 1.00x", category = "Settings",
    settings = function(parent)
        addSettingSlider(parent, "UI Scale", 0.7, 1.3, UI_SCALE_MULT, 0.05, function(v)
            UI_SCALE_MULT = v
            scaleMod.setDesc(string.format("Размер окна: %.2fx", v))
        end)
        return 60
    end
})

local hudPosMod
hudPosMod = addModule({
    name = "Позиция HUD", desc = "FPS/Ping: " .. hudPosNames[hudPosId], category = "Settings",
    settings = function(parent)
        addSettingModeList(parent, hudPosNames, hudPosId, function(id)
            setHudPosition(id)
            hudPosMod.setDesc("FPS/Ping: " .. hudPosNames[id])
        end)
        return (#hudPosNames + 1) * 36
    end
})

addModule({
    name = "Сбросить всё", desc = "Вернуть стандартный вид", category = "Settings",
    customClick = resetAllFeatures
})

addModule({
    name = "Выгрузить GUI", desc = "Полностью удалить скрипт", category = "Settings",
    customClick = unloadScript
})

-- ============================================================
-- MENU TOGGLE & INPUT
-- ============================================================
local menuOpen = true
local function setMenu(open)
    menuOpen = open
    if open then
        holder.Visible = true
        motionScale.Scale = 0.94
        tween(motionScale, 0.22, {Scale = 1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    else
        motionScale.Scale = 1
        holder.Visible = false
    end
    setCursor(open)
    menuBlur.Enabled = MENU_BLUR_ENABLED and open
    menuBlur.Size = (MENU_BLUR_ENABLED and open) and 10 or 0
    if not open then
        closeSettingsPanel()
        if waitingForBind then
            waitingForBind.mod.setState(false, true)
            waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name)
            waitingForBind = nil
        end
    end
end

exitBtn.Activated:Connect(function() setMenu(false) end)

RunService:BindToRenderStep("VisualMenuCursor", Enum.RenderPriority.Camera.Value + 1, function()
    if cursorFree then
        UIS.MouseBehavior = Enum.MouseBehavior.Default
        UIS.MouseIconEnabled = true
    end
end)

local teleporting = false
connect(UIS.InputBegan, function(input, processed)
    if waitingForBind then
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            if input.KeyCode ~= Enum.KeyCode.Escape then
                waitingForBind.setKey(input.KeyCode)
                if waitingForBind.onUpdate then waitingForBind.onUpdate() end
            end
            waitingForBind.mod.setState(false, true)
            waitingForBind.mod.setDesc("Клавиша: " .. waitingForBind.getKey().Name)
            waitingForBind = nil
        end
        return
    end

    if processed or UIS:GetFocusedTextBox() then return end

    if input.KeyCode == MENU_KEY then
        setMenu(not menuOpen)
    elseif input.KeyCode == CURSOR_KEY then
        setCursor(not cursorFree)
    elseif input.KeyCode == CAMERA_KEY then
        switchCamera()
    elseif ESP_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == ESP_KEY then
        espMod.setState(not espEnabled)
    elseif CROSSHAIR_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CROSSHAIR_KEY then
        chToggleMod.setState(not crosshair.Visible)
    elseif FULLBRIGHT_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == FULLBRIGHT_KEY then
        fbMod.setState(not fullbrightEnabled)
    elseif input.KeyCode == RESET_KEY then
        resetCharacter()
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

        local tw = TweenService:Create(
            root,
            TweenInfo.new(TELEPORT_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            {CFrame = CFrame.new(target) * rotation}
        )
        tw:Play()
        tw.Completed:Wait()

        if root.Parent then
            root.Anchored = wasAnchored
            root.AssemblyLinearVelocity = Vector3.zero
        end
        teleporting = false
    end
end)

connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = currentFov
    end
end)

refreshModules()
setMenu(true)
