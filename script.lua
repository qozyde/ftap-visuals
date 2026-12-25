local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local FREEZE_KEY = Enum.KeyCode.F
local ESP_KEY = Enum.KeyCode.Unknown
local CROSSHAIR_KEY = Enum.KeyCode.Unknown
local FULLBRIGHT_KEY = Enum.KeyCode.Unknown

local TELEPORT_DURATION = 0.4
local UI_SCALE_MULT = 1.0
local MENU_TRANSPARENCY = 0.02
local MENU_BLUR_ENABLED = false
local ANTI_AFK_ENABLED = false
local ANTI_GRAB_ENABLED = false
local FREEZE_HIGHLIGHT_ENABLED = true

local antiGrabConn = nil
local lineConn = nil

-- FILE CONFIG STATE
local CONFIG_FOLDER = "ExtazyConfigs"
local AUTOLOAD_FILE = CONFIG_FOLDER .. "/_autoload.txt"
local currentThemeIdx = 1
local selectedConfigName = ""
local autoloadEnabled = false

if makefolder and isfolder and not isfolder(CONFIG_FOLDER) then
    pcall(function() makefolder(CONFIG_FOLDER) end)
end

-- THEMES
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
    Section = Color3.fromRGB(16, 16, 18),
    Card = Color3.fromRGB(21, 21, 23),
    Accent = THEME_PRESETS[1].Accent,
    AccentDark = THEME_PRESETS[1].Dark,
    AccentGlow = THEME_PRESETS[1].Glow,
    Stroke = Color3.fromRGB(46, 46, 50),
    Text = Color3.fromRGB(236, 236, 238),
    SubText = Color3.fromRGB(130, 130, 136),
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

local CH_PALETTE = {
    Color3.fromRGB(255, 255, 255),
    Color3.fromRGB(240, 230, 40),
    Color3.fromRGB(0, 230, 255),
    Color3.fromRGB(65, 255, 115),
    Color3.fromRGB(255, 60, 75),
    Color3.fromRGB(190, 90, 255),
    Color3.fromRGB(255, 145, 40),
    Color3.fromRGB(20, 20, 22),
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
statsHud.Size = UDim2.fromOffset(148, 24)
statsHud.Position = UDim2.new(1, -14, 0, 12)
statsHud.BackgroundColor3 = THEME.BG
statsHud.BackgroundTransparency = 0.14
statsHud.BorderSizePixel = 0
statsHud.Parent = gui
round(statsHud, 5)
stroke(statsHud, THEME.Stroke, 1, 0.1)

local statsDot = Instance.new("Frame")
statsDot.Size = UDim2.fromOffset(5, 5)
statsDot.Position = UDim2.fromOffset(8, 9)
statsDot.BackgroundColor3 = THEME.Accent
statsDot.BorderSizePixel = 0
statsDot.Parent = statsHud
round(statsDot, 5)

local statsLabel = Instance.new("TextLabel")
statsLabel.Size = UDim2.new(1, -20, 1, 0)
statsLabel.Position = UDim2.fromOffset(18, 0)
statsLabel.BackgroundTransparency = 1
statsLabel.Text = "FPS: -- | -- ms"
statsLabel.TextColor3 = THEME.Text
statsLabel.Font = Enum.Font.GothamBold
statsLabel.TextSize = 10
statsLabel.TextXAlignment = Enum.TextXAlignment.Left
statsLabel.Parent = statsHud

onThemeChange(function() statsDot.BackgroundColor3 = THEME.Accent end)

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
        statsLabel.Text = string.format("FPS: %d | %d ms", fps, ping)
    end
end)

-- ============================================================
-- CROSSHAIR STATE & RENDERER
-- ============================================================
local chState = {
    enabled = true, color = CH_PALETTE[1], size = 8, gap = 4, thick = 2, alpha = 0,
    outline = true, dot = true, dotSize = 2, ring = false, ringSize = 28,
    tShape = false, dynamic = false, rotation = 0,
}
local chDynamicOffset = 0

local function createCrosshairRig(parent, sizePx)
    local root = Instance.new("Frame")
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Size = UDim2.fromOffset(sizePx, sizePx)
    root.Position = UDim2.fromScale(0.5, 0.5)
    root.BackgroundTransparency = 1
    root.Parent = parent

    local lines, lineStrokes = {}, {}
    for i = 1, 4 do
        local p = Instance.new("Frame")
        p.BorderSizePixel = 0
        p.Parent = root
        lines[i] = p
        lineStrokes[i] = stroke(p, Color3.fromRGB(0, 0, 0), 1, 0.25)
    end

    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.BorderSizePixel = 0
    dot.Parent = root
    round(dot, 99)
    local dotStroke = stroke(dot, Color3.fromRGB(0, 0, 0), 1, 0.25)

    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.BackgroundTransparency = 1
    ring.Parent = root
    round(ring, 999)
    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 1.5
    ringStroke.Parent = ring

    return { root = root, lines = lines, lineStrokes = lineStrokes, dot = dot, dotStroke = dotStroke, ring = ring, ringStroke = ringStroke }
end

local function renderCrosshairRig(rig, isPreview)
    local gap = chState.gap + ((not isPreview and chState.dynamic) and chDynamicOffset or 0)
    local showLines = chState.size > 0
    rig.root.Rotation = chState.rotation

    for i = 1, 4 do
        local visible = showLines
        if i == 1 and chState.tShape then visible = false end
        local p = rig.lines[i]
        p.Visible = visible
        p.BackgroundColor3 = chState.color
        p.BackgroundTransparency = chState.alpha
        rig.lineStrokes[i].Enabled = chState.outline and visible
        rig.lineStrokes[i].Transparency = math.clamp(chState.alpha + 0.25, 0, 1)
    end

    rig.lines[1].AnchorPoint = Vector2.new(0.5, 1); rig.lines[1].Size = UDim2.fromOffset(chState.thick, chState.size); rig.lines[1].Position = UDim2.new(0.5, 0, 0.5, -gap)
    rig.lines[2].AnchorPoint = Vector2.new(0.5, 0); rig.lines[2].Size = UDim2.fromOffset(chState.thick, chState.size); rig.lines[2].Position = UDim2.new(0.5, 0, 0.5, gap)
    rig.lines[3].AnchorPoint = Vector2.new(1, 0.5); rig.lines[3].Size = UDim2.fromOffset(chState.size, chState.thick); rig.lines[3].Position = UDim2.new(0.5, -gap, 0.5, 0)
    rig.lines[4].AnchorPoint = Vector2.new(0, 0.5); rig.lines[4].Size = UDim2.fromOffset(chState.size, chState.thick); rig.lines[4].Position = UDim2.new(0.5, gap, 0.5, 0)

    rig.dot.Visible = chState.dot
    rig.dot.Size = UDim2.fromOffset(chState.dotSize, chState.dotSize)
    rig.dot.BackgroundColor3 = chState.color
    rig.dot.BackgroundTransparency = chState.alpha
    rig.dotStroke.Enabled = chState.outline and chState.dot
    rig.dotStroke.Transparency = math.clamp(chState.alpha + 0.25, 0, 1)

    local ringDiam = chState.ringSize + ((not isPreview and chState.dynamic) and chDynamicOffset * 2 or 0)
    rig.ring.Visible = chState.ring
    rig.ring.Size = UDim2.fromOffset(ringDiam, ringDiam)
    rig.ringStroke.Color = chState.color
    rig.ringStroke.Thickness = math.clamp(chState.thick * 0.85, 1, 3)
    rig.ringStroke.Transparency = chState.alpha
end

local hudCrosshairRig = createCrosshairRig(gui, 140)
hudCrosshairRig.root.Visible = false
local previewCrosshairRig = nil

local function updateAllCrosshairs()
    hudCrosshairRig.root.Visible = chState.enabled
    renderCrosshairRig(hudCrosshairRig, false)
    if previewCrosshairRig then renderCrosshairRig(previewCrosshairRig, true) end
end

connect(RunService.RenderStepped, function(dt)
    if not hudCrosshairRig.root.Visible then return end
    local targetOffset = 0
    if chState.dynamic then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            targetOffset = math.clamp(hum.MoveDirection.Magnitude * (hum.WalkSpeed / 16) * 7, 0, 14)
            if hum.FloorMaterial == Enum.Material.Air then targetOffset += 5 end
        end
    end
    if math.abs(chDynamicOffset - targetOffset) > 0.05 then
        chDynamicOffset += (targetOffset - chDynamicOffset) * math.min(1, dt * 14)
        renderCrosshairRig(hudCrosshairRig, false)
    end
end)

-- ============================================================
-- MAIN WINDOW
-- ============================================================
local holder = Instance.new("Frame")
holder.Name = "Main"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Size = UDim2.fromOffset(620, 420)
holder.Position = UDim2.new(0.5, 0, 0.5, 0)
holder.BackgroundColor3 = THEME.BG
holder.BackgroundTransparency = MENU_TRANSPARENCY
holder.BorderSizePixel = 0
holder.ClipsDescendants = true
holder.Parent = gui
round(holder, 8)
stroke(holder, THEME.Stroke, 1.1, 0)

local scale = Instance.new("UIScale")
scale.Parent = holder
local motionScale = Instance.new("UIScale")
motionScale.Scale = 1
motionScale.Parent = holder
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then
        local base = math.min(1, (cam.ViewportSize.X - 20) / 640, (cam.ViewportSize.Y - 20) / 440)
        scale.Scale = math.clamp(base * UI_SCALE_MULT, 0.5, 1.35)
    end
end)

-- LEFT ICON SIDEBAR (UPGRADED)
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 52, 1, -20)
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

-- Логотип-бейдж вверху (вместо сломанного символа)
local logoBadge = Instance.new("Frame")
logoBadge.Size = UDim2.fromOffset(30, 30)
logoBadge.Position = UDim2.new(0.5, -15, 0, 8)
logoBadge.BackgroundColor3 = THEME.Card
logoBadge.BorderSizePixel = 0
logoBadge.Parent = sidebar
round(logoBadge, 8)
local logoStroke = stroke(logoBadge, THEME.Accent, 1.3, 0.25)

local logoText = Instance.new("TextLabel")
logoText.Size = UDim2.fromScale(1, 1)
logoText.BackgroundTransparency = 1
logoText.Text = "E"
logoText.TextColor3 = THEME.Accent
logoText.Font = Enum.Font.GothamBlack
logoText.TextSize = 16
logoText.Parent = logoBadge

onThemeChange(function()
    logoText.TextColor3 = THEME.Accent
    logoStroke.Color = THEME.Accent
end)

local navList = Instance.new("ScrollingFrame")
navList.Size = UDim2.new(1, 0, 1, -86)
navList.Position = UDim2.fromOffset(0, 46)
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
exitBtn.Size = UDim2.fromOffset(34, 26)
exitBtn.Position = UDim2.new(0.5, -17, 1, -32)
exitBtn.BackgroundColor3 = THEME.Card
exitBtn.BorderSizePixel = 0
exitBtn.Text = "×"
exitBtn.TextColor3 = THEME.SubText
exitBtn.Font = Enum.Font.GothamBold
exitBtn.TextSize = 16
exitBtn.AutoButtonColor = false
exitBtn.Parent = sidebar
round(exitBtn, 6)
stroke(exitBtn, THEME.Stroke, 1, 0.2)

exitBtn.MouseEnter:Connect(function() tween(exitBtn, 0.14, {BackgroundColor3 = Color3.fromRGB(165, 42, 58), TextColor3 = THEME.Text}) end)
exitBtn.MouseLeave:Connect(function() tween(exitBtn, 0.14, {BackgroundColor3 = THEME.Card, TextColor3 = THEME.SubText}) end)

-- TOP HEADER BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -52, 0, 44)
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
tabTitle.Size = UDim2.new(0, 220, 0, 18)
tabTitle.Position = UDim2.fromOffset(12, 7)
tabTitle.BackgroundTransparency = 1
tabTitle.Text = "Visual"
tabTitle.TextColor3 = THEME.Text
tabTitle.Font = Enum.Font.GothamBold
tabTitle.TextSize = 13
tabTitle.TextXAlignment = Enum.TextXAlignment.Left
tabTitle.Parent = topBar

local tabSub = Instance.new("TextLabel")
tabSub.Size = UDim2.new(0, 260, 0, 12)
tabSub.Position = UDim2.fromOffset(12, 24)
tabSub.BackgroundTransparency = 1
tabSub.Text = "Визуальные модули и камера"
tabSub.TextColor3 = THEME.SubText
tabSub.Font = Enum.Font.Gotham
tabSub.TextSize = 10
tabSub.TextXAlignment = Enum.TextXAlignment.Left
tabSub.Parent = topBar

local searchBg = Instance.new("Frame")
searchBg.Size = UDim2.new(0, 230, 0, 24)
searchBg.Position = UDim2.new(1, -270, 0.5, -12)
searchBg.BackgroundColor3 = THEME.BG
searchBg.BorderSizePixel = 0
searchBg.Parent = topBar
round(searchBg, 5)
stroke(searchBg, THEME.Stroke, 1, 0.1)

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -12, 1, 0)
searchBox.Position = UDim2.fromOffset(8, 0)
searchBox.BackgroundTransparency = 1
searchBox.PlaceholderText = "Search..."
searchBox.PlaceholderColor3 = THEME.SubText
searchBox.Text = ""
searchBox.TextColor3 = THEME.Text
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 11
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = searchBg

local closeTopBtn = Instance.new("TextButton")
closeTopBtn.Size = UDim2.fromOffset(24, 24)
closeTopBtn.Position = UDim2.new(1, -32, 0.5, -12)
closeTopBtn.BackgroundColor3 = THEME.BG
closeTopBtn.BorderSizePixel = 0
closeTopBtn.Text = "×"
closeTopBtn.TextColor3 = THEME.SubText
closeTopBtn.Font = Enum.Font.GothamBold
closeTopBtn.TextSize = 14
closeTopBtn.AutoButtonColor = false
closeTopBtn.Parent = topBar
round(closeTopBtn, 5)
stroke(closeTopBtn, THEME.Stroke, 1, 0.1)

-- STANDARD MODULE GRID
local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -66, 1, -74)
content.Position = UDim2.fromOffset(59, 50)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 2
content.ScrollBarImageColor3 = THEME.Accent
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.Parent = holder

onThemeChange(function() content.ScrollBarImageColor3 = THEME.Accent end)

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.5, -4, 0, 26)
grid.CellPadding = UDim2.fromOffset(8, 5)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = content

local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 2)
contentPad.PaddingBottom = UDim.new(0, 6)
contentPad.Parent = content

-- ============================================================
-- DEDICATED CROSSHAIR EDITOR PAGE
-- ============================================================
local chEditor = Instance.new("Frame")
chEditor.Name = "CrosshairEditor"
chEditor.Size = UDim2.new(1, -66, 1, -74)
chEditor.Position = UDim2.fromOffset(59, 50)
chEditor.BackgroundTransparency = 1
chEditor.Visible = false
chEditor.Parent = holder

local chLeft = Instance.new("Frame")
chLeft.Size = UDim2.new(0.42, -5, 1, 0)
chLeft.BackgroundColor3 = THEME.Section
chLeft.BorderSizePixel = 0
chLeft.Parent = chEditor
round(chLeft, 5)
stroke(chLeft, THEME.Stroke, 1, 0.1)

local prevBox = Instance.new("Frame")
prevBox.Size = UDim2.new(1, -14, 0, 134)
prevBox.Position = UDim2.fromOffset(7, 7)
prevBox.BackgroundColor3 = Color3.fromRGB(26, 28, 34)
prevBox.BorderSizePixel = 0
prevBox.ClipsDescendants = true
prevBox.Parent = chLeft
round(prevBox, 4)
stroke(prevBox, THEME.Stroke, 1, 0.15)

for i = 1, 3 do
    local hLine = Instance.new("Frame")
    hLine.Size = UDim2.new(1, 0, 0, 1); hLine.Position = UDim2.fromScale(0, i / 4)
    hLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255); hLine.BackgroundTransparency = 0.94
    hLine.BorderSizePixel = 0; hLine.Parent = prevBox
    local vLine = Instance.new("Frame")
    vLine.Size = UDim2.new(0, 1, 1, 0); vLine.Position = UDim2.fromScale(i / 4, 0)
    vLine.BackgroundColor3 = Color3.fromRGB(255, 255, 255); vLine.BackgroundTransparency = 0.94
    vLine.BorderSizePixel = 0; vLine.Parent = prevBox
end

local prevTag = Instance.new("TextLabel")
prevTag.Size = UDim2.new(1, -10, 0, 14); prevTag.Position = UDim2.fromOffset(7, 4)
prevTag.BackgroundTransparency = 1; prevTag.Text = "PREVIEW"
prevTag.TextColor3 = THEME.SubText; prevTag.Font = Enum.Font.GothamBold; prevTag.TextSize = 9
prevTag.TextXAlignment = Enum.TextXAlignment.Left; prevTag.Parent = prevBox

previewCrosshairRig = createCrosshairRig(prevBox, 110)

local presetTitle = Instance.new("TextLabel")
presetTitle.Size = UDim2.new(1, -14, 0, 14); presetTitle.Position = UDim2.fromOffset(7, 148)
presetTitle.BackgroundTransparency = 1; presetTitle.Text = "ПРЕСЕТЫ"
presetTitle.TextColor3 = THEME.SubText; presetTitle.Font = Enum.Font.GothamBold; presetTitle.TextSize = 9
presetTitle.TextXAlignment = Enum.TextXAlignment.Left; presetTitle.Parent = chLeft

local presetGrid = Instance.new("Frame")
presetGrid.Size = UDim2.new(1, -14, 0, 108); presetGrid.Position = UDim2.fromOffset(7, 164)
presetGrid.BackgroundTransparency = 1; presetGrid.Parent = chLeft

local pGridLayout = Instance.new("UIGridLayout")
pGridLayout.CellSize = UDim2.new(0.5, -3, 0, 22); pGridLayout.CellPadding = UDim2.fromOffset(5, 4)
pGridLayout.SortOrder = Enum.SortOrder.LayoutOrder; pGridLayout.Parent = presetGrid

local colorTitle = Instance.new("TextLabel")
colorTitle.Size = UDim2.new(1, -14, 0, 14); colorTitle.Position = UDim2.fromOffset(7, 282)
colorTitle.BackgroundTransparency = 1; colorTitle.Text = "ЦВЕТ"
colorTitle.TextColor3 = THEME.SubText; colorTitle.Font = Enum.Font.GothamBold; colorTitle.TextSize = 9
colorTitle.TextXAlignment = Enum.TextXAlignment.Left; colorTitle.Parent = chLeft

local colorRow = Instance.new("Frame")
colorRow.Size = UDim2.new(1, -14, 0, 22); colorRow.Position = UDim2.fromOffset(7, 298)
colorRow.BackgroundTransparency = 1; colorRow.Parent = chLeft

local colorRowLayout = Instance.new("UIListLayout")
colorRowLayout.FillDirection = Enum.FillDirection.Horizontal; colorRowLayout.Padding = UDim.new(0, 4)
colorRowLayout.SortOrder = Enum.SortOrder.LayoutOrder; colorRowLayout.Parent = colorRow

local chRight = Instance.new("ScrollingFrame")
chRight.Size = UDim2.new(0.58, -5, 1, 0); chRight.Position = UDim2.new(0.42, 5, 0, 0)
chRight.BackgroundColor3 = THEME.Section; chRight.BorderSizePixel = 0
chRight.ScrollBarThickness = 2; chRight.ScrollBarImageColor3 = THEME.Accent
chRight.AutomaticCanvasSize = Enum.AutomaticSize.Y; chRight.CanvasSize = UDim2.new(0, 0, 0, 0)
chRight.Parent = chEditor; round(chRight, 5); stroke(chRight, THEME.Stroke, 1, 0.1)

local chRightPad = Instance.new("UIPadding")
chRightPad.PaddingTop = UDim.new(0, 7); chRightPad.PaddingBottom = UDim.new(0, 7)
chRightPad.PaddingLeft = UDim.new(0, 7); chRightPad.PaddingRight = UDim.new(0, 7); chRightPad.Parent = chRight

local chRightLayout = Instance.new("UIListLayout")
chRightLayout.Padding = UDim.new(0, 4); chRightLayout.SortOrder = Enum.SortOrder.LayoutOrder; chRightLayout.Parent = chRight
onThemeChange(function() chRight.ScrollBarImageColor3 = THEME.Accent end)

local chToggleSetters, chSliderSetters, chColorStrokes = {}, {}, {}

local function addEditorToggle(labelText, getFn, setFn)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 22); row.BackgroundColor3 = THEME.Card; row.BorderSizePixel = 0
    row.Text = ""; row.AutoButtonColor = false; row.Parent = chRight; round(row, 4); stroke(row, THEME.Stroke, 1, 0.25)

    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(12, 12); box.Position = UDim2.fromOffset(6, 5)
    box.BorderSizePixel = 0; box.Parent = row; round(box, 2); local bs = stroke(box, THEME.Stroke, 1, 0)

    local check = Instance.new("TextLabel")
    check.Size = UDim2.fromScale(1, 1); check.BackgroundTransparency = 1
    check.TextColor3 = Color3.fromRGB(14, 14, 16); check.Font = Enum.Font.GothamBlack; check.TextSize = 9; check.Parent = box

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -28, 1, 0); lbl.Position = UDim2.fromOffset(24, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = labelText; lbl.TextColor3 = THEME.Text
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row

    local function sync()
        local on = getFn()
        box.BackgroundColor3 = on and THEME.Accent or THEME.BG
        bs.Color = on and THEME.Accent or THEME.Stroke
        check.Text = on and "✓" or ""
    end
    sync(); table.insert(chToggleSetters, sync); onThemeChange(sync)
    row.Activated:Connect(function() setFn(not getFn()); sync(); updateAllCrosshairs() end)
end

local function addEditorSlider(labelText, minVal, maxVal, step, getFn, setFn)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 20); frame.BackgroundColor3 = THEME.Card; frame.BorderSizePixel = 0
    frame.ClipsDescendants = true; frame.Parent = chRight; round(frame, 3); stroke(frame, THEME.Stroke, 1, 0.25)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = THEME.Accent; fill.BorderSizePixel = 0; fill.Parent = frame; round(fill, 3)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 10; lbl.ZIndex = 3; lbl.Parent = frame

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 4; hit.Parent = frame

    local function sync()
        local v = math.clamp(getFn(), minVal, maxVal)
        local t = (v - minVal) / (maxVal - minVal)
        fill.BackgroundColor3 = THEME.Accent; fill.Size = UDim2.fromScale(t, 1)
        lbl.Text = labelText .. ": " .. (step < 1 and string.format("%.2f", v) or tostring(v))
        lbl.TextColor3 = (t > 0.45) and Color3.fromRGB(16, 16, 18) or THEME.Text
    end
    sync(); table.insert(chSliderSetters, sync); onThemeChange(sync)

    local function slide(x)
        if frame.AbsoluteSize.X <= 0 then return end
        local t = math.clamp((x - frame.AbsolutePosition.X) / frame.AbsoluteSize.X, 0, 1)
        setFn(math.clamp(math.floor(((minVal + t * (maxVal - minVal)) - minVal) / step + 0.5) * step + minVal, minVal, maxVal))
        sync(); updateAllCrosshairs()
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
end

local function syncEditorUI()
    for _, fn in ipairs(chToggleSetters) do fn() end
    for _, fn in ipairs(chSliderSetters) do fn() end
    for i, s in ipairs(chColorStrokes) do
        local isAct = (CH_PALETTE[i] == chState.color)
        s.Color = isAct and THEME.Accent or THEME.Stroke
        s.Thickness = isAct and 2 or 1
    end
    updateAllCrosshairs()
end

addEditorToggle("Включить прицел", function() return chState.enabled end, function(v) chState.enabled = v end)
addEditorToggle("Центр. точка", function() return chState.dot end, function(v) chState.dot = v end)
addEditorToggle("Обводка", function() return chState.outline end, function(v) chState.outline = v end)
addEditorToggle("T-образный", function() return chState.tShape end, function(v) chState.tShape = v end)
addEditorToggle("Круг / Кольцо", function() return chState.ring end, function(v) chState.ring = v end)
addEditorToggle("Динамика", function() return chState.dynamic end, function(v) chState.dynamic = v end)

addEditorSlider("Длина", 0, 30, 1, function() return chState.size end, function(v) chState.size = v end)
addEditorSlider("Зазор", 0, 24, 1, function() return chState.gap end, function(v) chState.gap = v end)
addEditorSlider("Толщина", 1, 8, 1, function() return chState.thick end, function(v) chState.thick = v end)
addEditorSlider("Точка", 1, 12, 1, function() return chState.dotSize end, function(v) chState.dotSize = v end)
addEditorSlider("Кольцо", 10, 70, 2, function() return chState.ringSize end, function(v) chState.ringSize = v end)
addEditorSlider("Поворот (°)", 0, 45, 5, function() return chState.rotation end, function(v) chState.rotation = v end)
addEditorSlider("Прозрачность", 0, 0.9, 0.05, function() return chState.alpha end, function(v) chState.alpha = v end)

for i, col in ipairs(CH_PALETTE) do
    local sw = Instance.new("TextButton")
    sw.Size = UDim2.fromOffset(22, 20); sw.BackgroundColor3 = col; sw.Text = ""; sw.AutoButtonColor = false
    sw.Parent = colorRow; round(sw, 3)
    local ss = stroke(sw, (col == chState.color) and THEME.Accent or THEME.Stroke, (col == chState.color) and 2 or 1, 0)
    chColorStrokes[i] = ss
    sw.Activated:Connect(function() chState.color = col; syncEditorUI() end)
end

local rivalsPresets = {
    { name = "Rivals",  size = 8,  gap = 4, thick = 2, dot = true,  dotSize = 2, ring = false, ringSize = 28, tShape = false, rot = 0,  dyn = false },
    { name = "Точка",   size = 0,  gap = 0, thick = 2, dot = true,  dotSize = 4, ring = false, ringSize = 24, tShape = false, rot = 0,  dyn = false },
    { name = "Крест",   size = 12, gap = 2, thick = 2, dot = false, dotSize = 2, ring = false, ringSize = 28, tShape = false, rot = 0,  dyn = false },
    { name = "T-Shape", size = 9,  gap = 4, thick = 2, dot = true,  dotSize = 2, ring = false, ringSize = 28, tShape = true,  rot = 0,  dyn = false },
    { name = "Круг",    size = 4,  gap = 5, thick = 2, dot = true,  dotSize = 2, ring = true,  ringSize = 28, tShape = false, rot = 0,  dyn = false },
    { name = "X-Прицел",size = 9,  gap = 4, thick = 2, dot = false, dotSize = 2, ring = false, ringSize = 28, tShape = false, rot = 45, dyn = false },
    { name = "Снайпер", size = 18, gap = 6, thick = 1, dot = true,  dotSize = 2, ring = true,  ringSize = 44, tShape = false, rot = 0,  dyn = false },
    { name = "Сброс",   reset = true },
}

for _, p in ipairs(rivalsPresets) do
    local b = Instance.new("TextButton")
    b.BackgroundColor3 = p.reset and Color3.fromRGB(48, 26, 28) or THEME.Card; b.BorderSizePixel = 0
    b.Text = p.name; b.TextColor3 = p.reset and Color3.fromRGB(255, 165, 175) or THEME.Text
    b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.AutoButtonColor = false; b.Parent = presetGrid
    round(b, 3); stroke(b, p.reset and Color3.fromRGB(120, 48, 56) or THEME.Stroke, 1, 0.2)
    b.Activated:Connect(function()
        if p.reset then
            chState.color = CH_PALETTE[1]; chState.alpha = 0; chState.outline = true
            chState.size, chState.gap, chState.thick = 8, 4, 2
            chState.dot, chState.dotSize, chState.ring, chState.ringSize = true, 2, false, 28
            chState.tShape, chState.rotation, chState.dynamic = false, 0, false
        else
            chState.enabled = true; chState.size, chState.gap, chState.thick = p.size, p.gap, p.thick
            chState.dot, chState.dotSize = p.dot, p.dotSize; chState.ring, chState.ringSize = p.ring, p.ringSize
            chState.tShape, chState.rotation, chState.dynamic = p.tShape, p.rot, p.dyn
        end
        syncEditorUI()
    end)
end

-- ============================================================
-- CONFIGS TAB PAGE
-- ============================================================
local cfgPage = Instance.new("Frame")
cfgPage.Name = "ConfigsPage"
cfgPage.Size = UDim2.new(1, -66, 1, -74)
cfgPage.Position = UDim2.fromOffset(59, 50)
cfgPage.BackgroundTransparency = 1
cfgPage.Visible = false
cfgPage.Parent = holder

local cfgTop = Instance.new("Frame")
cfgTop.Size = UDim2.new(1, 0, 0, 38)
cfgTop.BackgroundColor3 = THEME.Section; cfgTop.BorderSizePixel = 0; cfgTop.Parent = cfgPage
round(cfgTop, 5); stroke(cfgTop, THEME.Stroke, 1, 0.1)

local cfgInput = Instance.new("TextBox")
cfgInput.Size = UDim2.new(1, -184, 0, 24); cfgInput.Position = UDim2.fromOffset(7, 7)
cfgInput.BackgroundColor3 = THEME.BG; cfgInput.BorderSizePixel = 0
cfgInput.PlaceholderText = "Имя конфига (lat/num)..."
cfgInput.PlaceholderColor3 = THEME.SubText; cfgInput.Text = ""; cfgInput.TextColor3 = THEME.Text
cfgInput.Font = Enum.Font.Gotham; cfgInput.TextSize = 11; cfgInput.TextXAlignment = Enum.TextXAlignment.Left
cfgInput.ClearTextOnFocus = false; cfgInput.Parent = cfgTop; round(cfgInput, 4); stroke(cfgInput, THEME.Stroke, 1, 0.15)
local cfgInputPad = Instance.new("UIPadding"); cfgInputPad.PaddingLeft = UDim.new(0, 7); cfgInputPad.Parent = cfgInput

local cfgSaveBtn = Instance.new("TextButton")
cfgSaveBtn.Size = UDim2.fromOffset(66, 24); cfgSaveBtn.Position = UDim2.new(1, -170, 0, 7)
cfgSaveBtn.BackgroundColor3 = THEME.Accent; cfgSaveBtn.BorderSizePixel = 0
cfgSaveBtn.Text = "Save"; cfgSaveBtn.TextColor3 = Color3.fromRGB(14, 14, 16)
cfgSaveBtn.Font = Enum.Font.GothamBold; cfgSaveBtn.TextSize = 10; cfgSaveBtn.AutoButtonColor = false
cfgSaveBtn.Parent = cfgTop; round(cfgSaveBtn, 4)

local cfgAutoBtn = Instance.new("TextButton")
cfgAutoBtn.Size = UDim2.fromOffset(92, 24); cfgAutoBtn.Position = UDim2.new(1, -98, 0, 7)
cfgAutoBtn.BackgroundColor3 = THEME.Card; cfgAutoBtn.BorderSizePixel = 0
cfgAutoBtn.Text = "Autoload: OFF"; cfgAutoBtn.TextColor3 = THEME.SubText
cfgAutoBtn.Font = Enum.Font.GothamBold; cfgAutoBtn.TextSize = 10; cfgAutoBtn.AutoButtonColor = false
cfgAutoBtn.Parent = cfgTop; round(cfgAutoBtn, 4)
local cfgAutoStroke = stroke(cfgAutoBtn, THEME.Stroke, 1, 0.2)

onThemeChange(function()
    cfgSaveBtn.BackgroundColor3 = THEME.Accent
    if autoloadEnabled then cfgAutoBtn.BackgroundColor3 = THEME.Accent; cfgAutoStroke.Color = THEME.Accent end
end)

local cfgStatus = Instance.new("TextLabel")
cfgStatus.Size = UDim2.new(1, 0, 0, 16); cfgStatus.Position = UDim2.fromOffset(2, 42)
cfgStatus.BackgroundTransparency = 1; cfgStatus.Text = "Папка: ExtazyConfigs/"
cfgStatus.TextColor3 = THEME.SubText; cfgStatus.Font = Enum.Font.Gotham; cfgStatus.TextSize = 10
cfgStatus.TextXAlignment = Enum.TextXAlignment.Left; cfgStatus.Parent = cfgPage

local cfgList = Instance.new("ScrollingFrame")
cfgList.Size = UDim2.new(1, 0, 1, -62); cfgList.Position = UDim2.fromOffset(0, 61)
cfgList.BackgroundColor3 = THEME.Section; cfgList.BorderSizePixel = 0
cfgList.ScrollBarThickness = 2; cfgList.ScrollBarImageColor3 = THEME.Accent
cfgList.AutomaticCanvasSize = Enum.AutomaticSize.Y; cfgList.CanvasSize = UDim2.new(0, 0, 0, 0)
cfgList.Parent = cfgPage; round(cfgList, 5); stroke(cfgList, THEME.Stroke, 1, 0.1)

local cfgListPad = Instance.new("UIPadding")
cfgListPad.PaddingTop = UDim.new(0, 6); cfgListPad.PaddingBottom = UDim.new(0, 6)
cfgListPad.PaddingLeft = UDim.new(0, 6); cfgListPad.PaddingRight = UDim.new(0, 6); cfgListPad.Parent = cfgList

local cfgListLayout = Instance.new("UIListLayout")
cfgListLayout.Padding = UDim.new(0, 4); cfgListLayout.SortOrder = Enum.SortOrder.LayoutOrder; cfgListLayout.Parent = cfgList
onThemeChange(function() cfgList.ScrollBarImageColor3 = THEME.Accent end)

-- BOTTOM STATUS BAR
local bottomBar = Instance.new("Frame")
bottomBar.Size = UDim2.new(1, 0, 0, 20); bottomBar.Position = UDim2.new(0, 0, 1, -20)
bottomBar.BackgroundColor3 = THEME.Sidebar; bottomBar.BorderSizePixel = 0; bottomBar.Parent = holder

local bottomDivider = Instance.new("Frame")
bottomDivider.Size = UDim2.new(1, 0, 0, 1); bottomDivider.BackgroundColor3 = THEME.Stroke
bottomDivider.BorderSizePixel = 0; bottomDivider.Parent = bottomBar

local footer = Instance.new("TextLabel")
footer.Size = UDim2.new(1, -12, 1, 0); footer.Position = UDim2.fromOffset(6, 0)
footer.BackgroundTransparency = 1; footer.TextColor3 = THEME.SubText
footer.Font = Enum.Font.Gotham; footer.TextSize = 10; footer.TextXAlignment = Enum.TextXAlignment.Center; footer.Parent = bottomBar

local function updateFooter()
    footer.Text = string.format(
        "Extazy v2.2 | FTAP  •  %s — меню  •  %s — курсор  •  %s — камера  •  %s — тп  •  %s — заморозка  •  %s — ресет",
        MENU_KEY.Name, CURSOR_KEY.Name, CAMERA_KEY.Name, TELEPORT_KEY.Name, FREEZE_KEY.Name, RESET_KEY.Name
    )
end
updateFooter()

-- FLOATING SETTINGS PANEL
local settingsPanel = Instance.new("Frame")
settingsPanel.Name = "SettingsPopup"
settingsPanel.AnchorPoint = Vector2.new(0, 0.5)
settingsPanel.Size = UDim2.fromOffset(216, 220)
settingsPanel.Position = UDim2.new(0.5, 318, 0.5, 0)
settingsPanel.BackgroundColor3 = THEME.BG; settingsPanel.BorderSizePixel = 0
settingsPanel.Visible = false; settingsPanel.Parent = gui; round(settingsPanel, 6); stroke(settingsPanel, THEME.Stroke, 1.1, 0)

local setScale = Instance.new("UIScale"); setScale.Parent = settingsPanel
connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if cam then setScale.Scale = math.clamp(math.min(1, (cam.ViewportSize.X - 20) / 640, (cam.ViewportSize.Y - 20) / 440) * UI_SCALE_MULT, 0.5, 1.35) end
end)

local setHeader = Instance.new("Frame")
setHeader.Size = UDim2.new(1, 0, 0, 28); setHeader.BackgroundColor3 = THEME.Sidebar
setHeader.BorderSizePixel = 0; setHeader.Parent = settingsPanel; round(setHeader, 6)

local setHeaderLine = Instance.new("Frame")
setHeaderLine.Size = UDim2.new(1, 0, 0, 1); setHeaderLine.Position = UDim2.new(0, 0, 1, -1)
setHeaderLine.BackgroundColor3 = THEME.Stroke; setHeaderLine.BorderSizePixel = 0; setHeaderLine.Parent = setHeader

local setTitle = Instance.new("TextLabel")
setTitle.Size = UDim2.new(1, -34, 1, 0); setTitle.Position = UDim2.fromOffset(10, 0)
setTitle.BackgroundTransparency = 1; setTitle.Text = "Настройки"; setTitle.TextColor3 = THEME.Accent
setTitle.Font = Enum.Font.GothamBold; setTitle.TextSize = 11; setTitle.TextXAlignment = Enum.TextXAlignment.Left; setTitle.Parent = setHeader

local setClose = Instance.new("TextButton")
setClose.Size = UDim2.fromOffset(22, 22); setClose.Position = UDim2.new(1, -24, 0.5, -11)
setClose.BackgroundTransparency = 1; setClose.Text = "×"; setClose.TextColor3 = THEME.SubText
setClose.Font = Enum.Font.GothamBold; setClose.TextSize = 14; setClose.Parent = setHeader

local function closeSettingsPanel() settingsPanel.Visible = false end
setClose.Activated:Connect(closeSettingsPanel)

local setBody = Instance.new("ScrollingFrame")
setBody.Size = UDim2.new(1, -12, 1, -36); setBody.Position = UDim2.fromOffset(6, 32)
setBody.BackgroundTransparency = 1; setBody.BorderSizePixel = 0
setBody.ScrollBarThickness = 2; setBody.ScrollBarImageColor3 = THEME.Accent
setBody.AutomaticCanvasSize = Enum.AutomaticSize.Y; setBody.CanvasSize = UDim2.new(0, 0, 0, 0); setBody.Parent = settingsPanel
onThemeChange(function() setTitle.TextColor3 = THEME.Accent; setBody.ScrollBarImageColor3 = THEME.Accent end)

local setLayout = Instance.new("UIListLayout")
setLayout.Padding = UDim.new(0, 4); setLayout.SortOrder = Enum.SortOrder.LayoutOrder; setLayout.Parent = setBody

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

-- SETTINGS BUILDERS
local function clearSettings()
    for _, child in ipairs(setBody:GetChildren()) do if not child:IsA("UIListLayout") then child:Destroy() end end
end
local function openSettingsFor(moduleName, buildFn)
    clearSettings(); setTitle.Text = moduleName
    local totalHeight = buildFn(setBody) or 100
    settingsPanel.Size = UDim2.fromOffset(216, math.clamp(totalHeight + 42, 74, 330))
    settingsPanel.Position = UDim2.new(holder.Position.X.Scale, holder.Position.X.Offset - 318 - 224, holder.Position.Y.Scale, holder.Position.Y.Offset)
    settingsPanel.Visible = true
end
local function addSettingSlider(parent, labelText, minVal, maxVal, currentVal, step, onChange)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 20); frame.BackgroundColor3 = THEME.Card; frame.BorderSizePixel = 0
    frame.ClipsDescendants = true; frame.Parent = parent; round(frame, 3); stroke(frame, THEME.Stroke, 1, 0.25)
    local fill = Instance.new("Frame"); fill.BackgroundColor3 = THEME.Accent; fill.BorderSizePixel = 0; fill.Size = UDim2.fromScale(0, 1); fill.Parent = frame; round(fill, 3)
    local textLbl = Instance.new("TextLabel"); textLbl.Size = UDim2.fromScale(1, 1); textLbl.BackgroundTransparency = 1; textLbl.Font = Enum.Font.GothamBold; textLbl.TextSize = 10; textLbl.ZIndex = 3; textLbl.Parent = frame
    local hit = Instance.new("TextButton"); hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 4; hit.Parent = frame
    local function update(v)
        local snapped = math.clamp(math.floor((v - minVal) / step + 0.5) * step + minVal, minVal, maxVal)
        local t = (snapped - minVal) / (maxVal - minVal)
        fill.Size = UDim2.fromScale(t, 1)
        textLbl.Text = labelText .. ": " .. (step < 1 and string.format("%.2f", snapped) or tostring(snapped))
        textLbl.TextColor3 = (t > 0.45) and Color3.fromRGB(16, 16, 18) or THEME.Text
        onChange(snapped)
    end
    local function slide(x)
        if frame.AbsoluteSize.X <= 0 then return end
        update(minVal + math.clamp((x - frame.AbsolutePosition.X) / frame.AbsoluteSize.X, 0, 1) * (maxVal - minVal))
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
        b.Size = UDim2.new(1, 0, 0, 22); b.BackgroundColor3 = (i == selectedId) and THEME.Accent or THEME.Card
        b.BorderSizePixel = 0; b.Text = items[i]; b.TextColor3 = (i == selectedId) and Color3.fromRGB(14, 14, 16) or THEME.Text
        b.Font = Enum.Font.GothamSemibold; b.TextSize = 10; b.AutoButtonColor = false; b.Parent = parent
        round(b, 3); local s = stroke(b, (i == selectedId) and THEME.Accent or THEME.Stroke, 1, 0.25)
        buttons[i] = {btn = b, stroke = s}
        b.Activated:Connect(function()
            selectedId = i
            for id, data in pairs(buttons) do
                local act = (id == selectedId)
                data.btn.BackgroundColor3 = act and THEME.Accent or THEME.Card
                data.btn.TextColor3 = act and Color3.fromRGB(14, 14, 16) or THEME.Text
                data.stroke.Color = act and THEME.Accent or THEME.Stroke
            end
            onSelect(i)
        end)
    end
end
local function addSettingToggle(parent, labelText, initialState, onChange)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 22); row.BackgroundColor3 = THEME.Card; row.BorderSizePixel = 0
    row.Text = ""; row.AutoButtonColor = false; row.Parent = parent; round(row, 3); stroke(row, THEME.Stroke, 1, 0.25)
    local box = Instance.new("Frame"); box.Size = UDim2.fromOffset(12, 12); box.Position = UDim2.fromOffset(6, 5)
    box.BorderSizePixel = 0; box.Parent = row; round(box, 2); local bs = stroke(box, THEME.Stroke, 1, 0)
    local check = Instance.new("TextLabel"); check.Size = UDim2.fromScale(1, 1); check.BackgroundTransparency = 1
    check.TextColor3 = Color3.fromRGB(14, 14, 16); check.Font = Enum.Font.GothamBlack; check.TextSize = 9; check.Parent = box
    local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -28, 1, 0); lbl.Position = UDim2.fromOffset(24, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = labelText; lbl.TextColor3 = THEME.Text
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 10; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
    local state = initialState
    local function sync()
        box.BackgroundColor3 = state and THEME.Accent or THEME.BG
        bs.Color = state and THEME.Accent or THEME.Stroke
        check.Text = state and "✓" or ""
    end
    sync()
    row.Activated:Connect(function() state = not state; sync(); onChange(state) end)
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
    if on then Lighting.Brightness, Lighting.GlobalShadows = 2.5, false; Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 195), Color3.fromRGB(185, 185, 195)
    else Lighting.Brightness, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = origBrightness, origGlobalShadows, origAmbient, origOutdoorAmbient end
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
    for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then local old = p.Character:FindFirstChild("VisualESP"); if old then old:Destroy() end end end
end
local function setESP(on)
    espEnabled = on; clearESP()
    if on then for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then applyHighlight(p.Character) end end end
end
for _, p in ipairs(Players:GetPlayers()) do if p ~= player then connect(p.CharacterAdded, function(c) if espEnabled then applyHighlight(c) end end) end end
connect(Players.PlayerAdded, function(p) if p ~= player then connect(p.CharacterAdded, function(c) if espEnabled then applyHighlight(c) end end) end end)

-- CUSTOM GRAB LINE (BEAM CHANGER)
local lineMode = 0
local lineNames = {
    [0] = "Оригинал",
    [1] = "Цепи",
    [2] = "Верёвка",
    [3] = "Лазер (Красный)",
    [4] = "Молния (Голубая)",
    [5] = "Неон (Жёлтый)",
    [6] = "Неон (Фиол.)",
    [7] = "Невидимая",
}
local LINE_PRESETS = {
    [1] = { Texture = "rbxassetid://28308294",  Width = 0.45, TextureLength = 1.8, Color = Color3.fromRGB(205, 210, 220), LightEmission = 0.1,  Transparency = 0,   Speed = 0 },
    [2] = { Texture = "rbxassetid://160830519", Width = 0.28, TextureLength = 2.0, Color = Color3.fromRGB(190, 150, 95),  LightEmission = 0.0,  Transparency = 0,   Speed = 0 },
    [3] = { Texture = "",                         Width = 0.16, TextureLength = 1.0, Color = Color3.fromRGB(255, 45, 70),   LightEmission = 1.0,  Transparency = 0.1, Speed = 0 },
    [4] = { Texture = "rbxassetid://446111271", Width = 0.55, TextureLength = 3.0, Color = Color3.fromRGB(0, 225, 255),   LightEmission = 1.0,  Transparency = 0,   Speed = 2.5 },
    [5] = { Texture = "",                         Width = 0.22, TextureLength = 1.0, Color = Color3.fromRGB(240, 230, 40),  LightEmission = 1.0,  Transparency = 0.15,Speed = 0 },
    [6] = { Texture = "",                         Width = 0.22, TextureLength = 1.0, Color = Color3.fromRGB(175, 75, 255),  LightEmission = 1.0,  Transparency = 0.15,Speed = 0 },
    [7] = { Hide = true },
}
local savedBeams = setmetatable({}, { __mode = "k" })

local function restoreGrabBeams()
    for beam, orig in pairs(savedBeams) do
        if beam and beam.Parent then
            beam.Enabled = orig.Enabled
            beam.Texture = orig.Texture
            beam.TextureLength = orig.TextureLength
            beam.TextureMode = orig.TextureMode
            beam.TextureSpeed = orig.TextureSpeed
            beam.Width0 = orig.Width0
            beam.Width1 = orig.Width1
            beam.Color = orig.Color
            beam.LightEmission = orig.LightEmission
            beam.Transparency = orig.Transparency
        end
    end
    table.clear(savedBeams)
end

local function styleGrabBeam(beam, mode)
    if not beam or not beam:IsA("Beam") then return end
    if not savedBeams[beam] then
        savedBeams[beam] = {
            Enabled = beam.Enabled,
            Texture = beam.Texture,
            TextureLength = beam.TextureLength,
            TextureMode = beam.TextureMode,
            TextureSpeed = beam.TextureSpeed,
            Width0 = beam.Width0,
            Width1 = beam.Width1,
            Color = beam.Color,
            LightEmission = beam.LightEmission,
            Transparency = beam.Transparency,
        }
    end
    local p = LINE_PRESETS[mode]
    if not p then return end
    if p.Hide then
        beam.Enabled = false
        return
    end
    beam.Enabled = true
    beam.Texture = p.Texture
    beam.TextureLength = p.TextureLength
    beam.TextureMode = Enum.TextureMode.Wrap
    beam.TextureSpeed = p.Speed or 0
    beam.Width0 = p.Width
    beam.Width1 = p.Width
    beam.Color = ColorSequence.new(p.Color)
    beam.LightEmission = p.LightEmission
    beam.Transparency = NumberSequence.new(p.Transparency)
end

local function scanAndStyleGrabBeams(mode)
    if mode == 0 then return end
    local containers = { workspace:FindFirstChild("GrabParts"), player.Character }
    for _, container in ipairs(containers) do
        if container then
            for _, obj in ipairs(container:GetDescendants()) do
                if obj:IsA("Beam") then
                    styleGrabBeam(obj, mode)
                end
            end
        end
    end
end

local function applyLineMode(mode)
    lineMode = mode
    if lineConn then lineConn:Disconnect(); lineConn = nil end
    restoreGrabBeams()
    if mode == 0 then return end
    scanAndStyleGrabBeams(mode)
    lineConn = RunService.Heartbeat:Connect(function()
        if lineMode == 0 then return end
        scanAndStyleGrabBeams(lineMode)
    end)
end

-- FREEZE / ANCHOR OBJECTS IN AIR
local freezeEnabled = true
local frozenObjects = {}

local function isCharacterPart(part)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and part:IsDescendantOf(p.Character) then return true end
    end
    return false
end

local function getFreezeRoot(target)
    if not target or not target:IsA("BasePart") or isCharacterPart(target) then return nil end
    local model = target:FindFirstAncestorOfClass("Model")
    if model and model ~= workspace and not model:FindFirstChildOfClass("Humanoid") then return model end
    return target
end

local function unfreezeAll()
    for obj, data in pairs(frozenObjects) do
        if obj and obj.Parent and obj:IsA("BasePart") then obj.Anchored = data.origAnchored end
        if data.hl and data.hl.Parent then data.hl:Destroy() end
    end
    table.clear(frozenObjects)
end

local function toggleFreezeTarget(target)
    local root = getFreezeRoot(target)
    if not root then return end
    local parts = {}
    if root:IsA("Model") then
        for _, d in ipairs(root:GetDescendants()) do
            if d:IsA("BasePart") and not isCharacterPart(d) then table.insert(parts, d) end
        end
    elseif root:IsA("BasePart") then
        table.insert(parts, root)
    end
    if #parts == 0 then return end

    local alreadyFrozen = false
    for _, p in ipairs(parts) do if frozenObjects[p] then alreadyFrozen = true; break end end

    if alreadyFrozen then
        for _, p in ipairs(parts) do
            local data = frozenObjects[p]
            if data then
                if p.Parent then p.Anchored = data.origAnchored end
                if data.hl and data.hl.Parent then data.hl:Destroy() end
                frozenObjects[p] = nil
            end
        end
    else
        local hl = nil
        if FREEZE_HIGHLIGHT_ENABLED then
            hl = Instance.new("Highlight")
            hl.Name = "ExtazyFreezeHL"; hl.Adornee = root
            hl.FillColor = Color3.fromRGB(0, 215, 255); hl.FillTransparency = 0.82
            hl.OutlineColor = Color3.fromRGB(0, 235, 255); hl.OutlineTransparency = 0.15
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = root
        end
        for _, p in ipairs(parts) do
            frozenObjects[p] = { origAnchored = p.Anchored, hl = hl }
            p.AssemblyLinearVelocity = Vector3.zero
            p.AssemblyAngularVelocity = Vector3.zero
            p.Anchored = true
        end
    end
end

-- ANTI-GRAB
local function setAntiGrab(on)
    ANTI_GRAB_ENABLED = on
    if antiGrabConn then antiGrabConn:Disconnect(); antiGrabConn = nil end
    if not on then return end

    antiGrabConn = RunService.Heartbeat:Connect(function()
        if not ANTI_GRAB_ENABLED then return end
        local char = player.Character
        if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        local isHeld = player:FindFirstChild("IsHeld")

        if isHeld and isHeld.Value then
            pcall(function()
                local ce = ReplicatedStorage:FindFirstChild("CharacterEvents")
                local struggle = ce and ce:FindFirstChild("Struggle")
                if struggle and struggle:IsA("RemoteEvent") then struggle:FireServer() end
            end)
            if hum then hum.PlatformStand = false; hum.Sit = false end
            if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
        end
    end)
end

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
-- MODULE & CATEGORY SYSTEM (FIXED ICONS)
-- ============================================================
local categories = {"Visual", "Crosshair", "World", "Player", "Binds", "Themes", "Configs", "Settings"}
local categoryShort = {
    Visual = "VS", Crosshair = "+", World = "WD", Player = "PL",
    Binds = "KB", Themes = "TH", Configs = "CF", Settings = "ST",
}
local categorySubs = {
    Visual = "Визуальные модули, линия и камера",
    Crosshair = "Редактор прицела в стиле Rivals",
    World = "Мир, небо, туман и оптимизация",
    Player = "Защита, движение, телепорт и HUD",
    Binds = "Назначение горячих клавиш",
    Themes = "Цветовые акценты Extazy",
    Configs = "Сохранение, загрузка и автозагрузка",
    Settings = "Прозрачность, масштаб и сброс",
}
local activeCategory = "Visual"
local navButtons, modules = {}, {}

local refreshConfigList

local function refreshModules()
    local q = searchBox.Text:lower()
    if activeCategory == "Crosshair" and q == "" then
        content.Visible = false; cfgPage.Visible = false; chEditor.Visible = true; return
    elseif activeCategory == "Configs" and q == "" then
        content.Visible = false; chEditor.Visible = false; cfgPage.Visible = true; refreshConfigList(); return
    end
    chEditor.Visible = false; cfgPage.Visible = false; content.Visible = true
    for _, m in ipairs(modules) do
        local matchCat = (q ~= "") or (m.category == activeCategory)
        local matchSearch = (q == "") or m.name:lower():find(q, 1, true)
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
        tween(data.btn, 0.14, {
            BackgroundColor3 = isAct and THEME.Card or THEME.Sidebar,
            BackgroundTransparency = isAct and 0 or 1,
            TextColor3 = isAct and THEME.Accent or THEME.SubText,
        })
        data.stroke.Color = isAct and THEME.Accent or THEME.Stroke
        data.stroke.Transparency = isAct and 0.4 or 1
    end
end
onThemeChange(refreshNav)

for _, cat in ipairs(categories) do
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 34)
    wrap.BackgroundTransparency = 1
    wrap.Parent = navList

    local indicator = Instance.new("Frame")
    indicator.Size = UDim2.fromOffset(3, 18)
    indicator.Position = UDim2.new(0, 0, 0.5, -9)
    indicator.BackgroundColor3 = THEME.Accent
    indicator.BorderSizePixel = 0
    indicator.Visible = (cat == activeCategory)
    indicator.Parent = wrap
    round(indicator, 2)

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(34, 28)
    b.Position = UDim2.new(0.5, -17, 0.5, -14)
    b.BackgroundColor3 = (cat == activeCategory) and THEME.Card or THEME.Sidebar
    b.BackgroundTransparency = (cat == activeCategory) and 0 or 1
    b.BorderSizePixel = 0
    b.Text = categoryShort[cat]
    b.TextColor3 = (cat == activeCategory) and THEME.Accent or THEME.SubText
    b.Font = Enum.Font.GothamBlack
    b.TextSize = 11
    b.AutoButtonColor = false
    b.Parent = wrap
    round(b, 6)
    local bs = stroke(b, (cat == activeCategory) and THEME.Accent or THEME.Stroke, 1, (cat == activeCategory) and 0.4 or 1)

    b.MouseEnter:Connect(function()
        if activeCategory ~= cat then
            tween(b, 0.12, { BackgroundColor3 = THEME.Card, BackgroundTransparency = 0.35, TextColor3 = THEME.Text })
        end
    end)
    b.MouseLeave:Connect(function()
        if activeCategory ~= cat then
            tween(b, 0.12, { BackgroundColor3 = THEME.Sidebar, BackgroundTransparency = 1, TextColor3 = THEME.SubText })
        end
    end)

    navButtons[cat] = { btn = b, indicator = indicator, stroke = bs }
    b.Activated:Connect(function() activeCategory = cat; searchBox.Text = ""; refreshNav(); refreshModules() end)
end

searchBox:GetPropertyChangedSignal("Text"):Connect(refreshModules)

-- COMPACT CHECKBOX ROW MODULE
local function addModule(opts)
    local enabled = opts.defaultEnabled or false
    local card = Instance.new("TextButton")
    card.BackgroundColor3 = THEME.Section; card.BorderSizePixel = 0; card.Text = ""; card.AutoButtonColor = false; card.Parent = content
    round(card, 4); local s = stroke(card, enabled and THEME.Accent or THEME.Stroke, 1, enabled and 0.25 or 0.15)

    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(12, 12); box.Position = UDim2.new(0, 7, 0.5, -6)
    box.BackgroundColor3 = enabled and THEME.Accent or THEME.BG; box.BorderSizePixel = 0; box.Parent = card
    round(box, 2); local boxStroke = stroke(box, enabled and THEME.Accent or THEME.Stroke, 1, 0)

    local check = Instance.new("TextLabel")
    check.Size = UDim2.fromScale(1, 1); check.BackgroundTransparency = 1; check.Text = enabled and "✓" or ""
    check.TextColor3 = Color3.fromRGB(14, 14, 16); check.Font = Enum.Font.GothamBlack; check.TextSize = 9; check.Parent = box

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, opts.settings and -50 or -28, 1, 0); nameLbl.Position = UDim2.fromOffset(25, 0); nameLbl.BackgroundTransparency = 1
    nameLbl.Text = opts.name; nameLbl.TextColor3 = THEME.Text; nameLbl.Font = Enum.Font.Gotham; nameLbl.TextSize = 11
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left; nameLbl.TextTruncate = Enum.TextTruncate.AtEnd; nameLbl.Parent = card

    local function setState(on, skipCallback)
        enabled = on
        box.BackgroundColor3 = on and THEME.Accent or THEME.BG; boxStroke.Color = on and THEME.Accent or THEME.Stroke
        check.Text = on and "✓" or ""; s.Color = on and THEME.Accent or THEME.Stroke; s.Transparency = on and 0.25 or 0.15
        if not skipCallback and opts.onToggle then opts.onToggle(on) end
    end
    onThemeChange(function() if enabled then box.BackgroundColor3 = THEME.Accent; boxStroke.Color = THEME.Accent; s.Color = THEME.Accent end end)

    if opts.settings then
        local gear = Instance.new("TextButton")
        gear.Size = UDim2.fromOffset(20, 20); gear.Position = UDim2.new(1, -22, 0.5, -10); gear.BackgroundTransparency = 1
        gear.Text = "›"; gear.TextColor3 = THEME.SubText; gear.Font = Enum.Font.GothamBold; gear.TextSize = 14; gear.Parent = card
        gear.Activated:Connect(function() openSettingsFor(opts.name, opts.settings) end)
        card.MouseButton2Click:Connect(function() openSettingsFor(opts.name, opts.settings) end)
    end
    card.Activated:Connect(function()
        if opts.customClick then opts.customClick()
        elseif opts.settings and not opts.onToggle then openSettingsFor(opts.name, opts.settings)
        else setState(not enabled) end
    end)

    local mod = {
        name = opts.name, category = opts.category, card = card,
        setState = setState,
        setDesc = function(t) nameLbl.Text = t end,
        getState = function() return enabled end
    }
    table.insert(modules, mod)
    return mod
end

-- ============================================================
-- VISUAL / WORLD / PLAYER / BINDS / THEMES / SETTINGS
-- ============================================================
local fovMod
fovMod = addModule({ name = "FOV: 70", category = "Visual",
    onToggle = function(on) setFov(on and (currentFov == originalFov and 90 or currentFov) or originalFov); fovMod.setDesc("FOV: " .. tostring(currentFov)) end,
    settings = function(parent) addSettingSlider(parent, "FOV", 30, 120, currentFov, 1, function(v) setFov(v); fovMod.setDesc("FOV: " .. tostring(currentFov)); fovMod.setState(v ~= originalFov, true) end); return 28 end
})
local palletMod
palletMod = addModule({ name = "Паллета: Оригинал", category = "Visual",
    onToggle = function(on) applyPallet(on and (palletMode == 0 and 1 or palletMode) or 0); palletMod.setDesc("Паллета: " .. palletNames[palletMode]) end,
    settings = function(parent) addSettingModeList(parent, palletNames, palletMode, function(id) applyPallet(id); palletMod.setDesc("Паллета: " .. palletNames[id]); palletMod.setState(id ~= 0, true) end); return (#palletNames + 1) * 26 end
})
local lineMod
lineMod = addModule({ name = "Линия: Оригинал", category = "Visual",
    onToggle = function(on) applyLineMode(on and (lineMode == 0 and 1 or lineMode) or 0); lineMod.setDesc("Линия: " .. lineNames[lineMode]) end,
    settings = function(parent) addSettingModeList(parent, lineNames, lineMode, function(id) applyLineMode(id); lineMod.setDesc("Линия: " .. lineNames[id]); lineMod.setState(id ~= 0, true) end); return (#lineNames + 1) * 26 end
})
local espMod
espMod = addModule({ name = "ESP: " .. COLOR_NAMES[espColorId], category = "Visual",
    onToggle = function(on) setESP(on) end,
    settings = function(parent) addSettingModeList(parent, COLOR_NAMES, espColorId, function(id) espColorId = id; espColor = COLOR_VALUES[id]; espMod.setDesc("ESP: " .. COLOR_NAMES[id]); if espEnabled then setESP(true) end end); return (#COLOR_NAMES + 1) * 26 end
})
local fbMod = addModule({ name = "Fullbright", category = "Visual", onToggle = function(on) setFullbright(on) end })
local ccMod
ccMod = addModule({ name = "Цветокоррекция", category = "Visual",
    onToggle = function(on) colorCorrection.Enabled = on end,
    settings = function(parent)
        addSettingSlider(parent, "Saturation", -1, 2, colorCorrection.Saturation, 0.1, function(v) colorCorrection.Saturation = v; colorCorrection.Enabled = true; ccMod.setState(true, true) end)
        addSettingSlider(parent, "Contrast", -0.5, 1, colorCorrection.Contrast, 0.05, function(v) colorCorrection.Contrast = v; colorCorrection.Enabled = true; ccMod.setState(true, true) end)
        return 52
    end
})
local camMod = addModule({ name = "3-е лицо (3)", category = "Visual", onToggle = function(on) if on ~= thirdPerson then switchCamera() end end })
switchCameraCallback = function(isThird) camMod.setState(isThird, true) end

local waterMod = addModule({ name = "Убрать море", category = "World", onToggle = function(on) setNoWater(on) end })
local fogMod = addModule({ name = "Убрать туман", category = "World", onToggle = function(on) setNoFog(on) end })
local fpsBoostMod = addModule({ name = "FPS Boost", category = "World", onToggle = function(on) setFpsBoost(on) end })
local timeMod
timeMod = addModule({ name = string.format("Время: %.1f", Lighting.ClockTime), category = "World",
    onToggle = function(on) if not on then Lighting.ClockTime = origClockTime; timeMod.setDesc(string.format("Время: %.1f", origClockTime)) end end,
    settings = function(parent) addSettingSlider(parent, "Time", 0, 24, Lighting.ClockTime, 0.5, function(v) Lighting.ClockTime = v; timeMod.setDesc(string.format("Время: %.1f", v)); timeMod.setState(true, true) end); return 28 end
})
local skyMod
skyMod = addModule({ name = "Небо: Оригинал", category = "World",
    onToggle = function(on) applySky(on and (skyMode == 0 and 1 or skyMode) or 0); skyMod.setDesc("Небо: " .. skyModes[skyMode]) end,
    settings = function(parent) addSettingModeList(parent, skyModes, skyMode, function(id) applySky(id); skyMod.setDesc("Небо: " .. skyModes[id]); skyMod.setState(id ~= 0, true) end); return (#skyModes + 1) * 26 end
})

addModule({ name = "FPS / Ping HUD", category = "Player", defaultEnabled = true, onToggle = function(on) statsHud.Visible = on end })
local cursorMod = addModule({ name = "Курсор (V)", category = "Player", onToggle = function(on) setCursor(on) end })
cursorCallback = function(isFree) cursorMod.setState(isFree, true) end
local antiGrabMod = addModule({ name = "Anti-Grab", category = "Player", onToggle = function(on) setAntiGrab(on) end })
local tpMod
tpMod = addModule({ name = string.format("Телепорт (%s)", TELEPORT_KEY.Name), category = "Player",
    settings = function(parent) addSettingSlider(parent, "Duration", 0.1, 1.5, TELEPORT_DURATION, 0.05, function(v) TELEPORT_DURATION = v end); return 28 end
})
local freezeMod
freezeMod = addModule({ name = string.format("Заморозка (%s)", FREEZE_KEY.Name), category = "Player", defaultEnabled = true,
    onToggle = function(on) freezeEnabled = on; if not on then unfreezeAll() end end,
    settings = function(parent)
        addSettingToggle(parent, "Подсветка", FREEZE_HIGHLIGHT_ENABLED, function(v) FREEZE_HIGHLIGHT_ENABLED = v end)
        local unBtn = Instance.new("TextButton")
        unBtn.Size = UDim2.new(1, 0, 0, 22); unBtn.BackgroundColor3 = Color3.fromRGB(68, 28, 34); unBtn.BorderSizePixel = 0
        unBtn.Text = "Разморозить всё"; unBtn.TextColor3 = Color3.fromRGB(255, 165, 175)
        unBtn.Font = Enum.Font.GothamBold; unBtn.TextSize = 10; unBtn.AutoButtonColor = false; unBtn.Parent = parent
        round(unBtn, 3); stroke(unBtn, Color3.fromRGB(120, 48, 56), 1, 0.2)
        unBtn.Activated:Connect(unfreezeAll)
        return 52
    end
})
addModule({ name = "Anti-AFK", category = "Player", onToggle = function(on) ANTI_AFK_ENABLED = on end })
local wsValue = 16
local wsMod
wsMod = addModule({ name = "WalkSpeed: 16", category = "Player",
    onToggle = function(on) local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = on and wsValue or 16 end end,
    settings = function(parent) addSettingSlider(parent, "WalkSpeed", 16, 120, wsValue, 2, function(v) wsValue = v; wsMod.setDesc("WalkSpeed: " .. v); local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and wsMod.getState() then h.WalkSpeed = v end end); return 28 end
})
local function resetCharacter() local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then h.Health = 0 end end
local resetMod = addModule({ name = "Ресет (T)", category = "Player", customClick = resetCharacter })

local waitingForBind = nil
local function registerBind(label, getKey, setKey, onUpdate)
    local bMod
    bMod = addModule({ name = label .. ": " .. getKey().Name, category = "Binds",
        customClick = function()
            if waitingForBind then
                waitingForBind.mod.setState(false, true); waitingForBind.mod.setDesc(waitingForBind.label .. ": " .. waitingForBind.getKey().Name)
                if waitingForBind.mod == bMod then waitingForBind = nil; return end
            end
            waitingForBind = { mod = bMod, label = label, getKey = getKey, setKey = setKey, onUpdate = onUpdate }
            bMod.setState(true, true); bMod.setDesc(label .. ": ...")
        end
    })
end
registerBind("Меню", function() return MENU_KEY end, function(k) MENU_KEY = k end, updateFooter)
registerBind("Курсор", function() return CURSOR_KEY end, function(k) CURSOR_KEY = k end, function() cursorMod.setDesc("Курсор (" .. CURSOR_KEY.Name .. ")"); updateFooter() end)
registerBind("3-е лицо", function() return CAMERA_KEY end, function(k) CAMERA_KEY = k end, function() camMod.setDesc("3-е лицо (" .. CAMERA_KEY.Name .. ")"); updateFooter() end)
registerBind("Телепорт", function() return TELEPORT_KEY end, function(k) TELEPORT_KEY = k end, function() tpMod.setDesc("Телепорт (" .. TELEPORT_KEY.Name .. ")"); updateFooter() end)
registerBind("Заморозка", function() return FREEZE_KEY end, function(k) FREEZE_KEY = k end, function() freezeMod.setDesc("Заморозка (" .. FREEZE_KEY.Name .. ")"); updateFooter() end)
registerBind("Ресет", function() return RESET_KEY end, function(k) RESET_KEY = k end, function() resetMod.setDesc("Ресет (" .. RESET_KEY.Name .. ")"); updateFooter() end)
registerBind("ESP", function() return ESP_KEY end, function(k) ESP_KEY = k end)
registerBind("Прицел", function() return CROSSHAIR_KEY end, function(k) CROSSHAIR_KEY = k end)
registerBind("Fullbright", function() return FULLBRIGHT_KEY end, function(k) FULLBRIGHT_KEY = k end)

local themeMods = {}
local function applyTheme(idx)
    currentThemeIdx = idx
    local preset = THEME_PRESETS[idx]
    THEME.Accent, THEME.AccentDark, THEME.AccentGlow = preset.Accent, preset.Dark, preset.Glow
    for i, m in ipairs(themeMods) do m.setState(i == idx, true) end
    for _, fn in ipairs(themeListeners) do fn() end
end
for idx, preset in ipairs(THEME_PRESETS) do
    themeMods[idx] = addModule({ name = preset.Name, category = "Themes", defaultEnabled = (idx == 1), customClick = function() applyTheme(idx) end })
end

local function resetAllFeatures()
    setFov(originalFov); fovMod.setState(false, true); fovMod.setDesc("FOV: " .. tostring(originalFov))
    if thirdPerson then switchCamera() end
    applyPallet(0); palletMod.setState(false, true); palletMod.setDesc("Паллета: Оригинал")
    applyLineMode(0); lineMod.setState(false, true); lineMod.setDesc("Линия: Оригинал")
    chState.enabled = false; syncEditorUI()
    setESP(false); espMod.setState(false, true)
    setFullbright(false); fbMod.setState(false, true)
    colorCorrection.Enabled = false; ccMod.setState(false, true)
    setNoWater(false); waterMod.setState(false, true)
    setNoFog(false); fogMod.setState(false, true)
    setFpsBoost(false); fpsBoostMod.setState(false, true)
    applySky(0); skyMod.setState(false, true); skyMod.setDesc("Небо: Оригинал")
    Lighting.ClockTime = origClockTime; timeMod.setState(false, true); timeMod.setDesc(string.format("Время: %.1f", origClockTime))
    local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = 16 end
    wsMod.setState(false, true); ANTI_AFK_ENABLED = false
    setAntiGrab(false); antiGrabMod.setState(false, true)
    unfreezeAll()
end
local function unloadScript()
    resetAllFeatures(); setCursor(false)
    if thirdPerson then thirdPerson = false; player.CameraMode, player.CameraMinZoomDistance, player.CameraMaxZoomDistance = originalCameraMode, originalCameraMinZoom, originalCameraMaxZoom end
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = originalFov end
    pcall(function() RunService:UnbindFromRenderStep("VisualMenuCursor") end)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if menuBlur then menuBlur:Destroy() end; if colorCorrection then colorCorrection:Destroy() end; if gui then gui:Destroy() end
end

addModule({ name = "Размытие фона", category = "Settings", onToggle = function(on) MENU_BLUR_ENABLED = on; menuBlur.Enabled = on and holder.Visible; menuBlur.Size = (on and holder.Visible) and 10 or 0 end })
addModule({ name = "Прозрачность меню", category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Alpha", 0, 0.5, MENU_TRANSPARENCY, 0.05, function(v) MENU_TRANSPARENCY = v; holder.BackgroundTransparency, sidebar.BackgroundTransparency, topBar.BackgroundTransparency = v, v, v end); return 28
end })
addModule({ name = "Масштаб GUI", category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Scale", 0.7, 1.3, UI_SCALE_MULT, 0.05, function(v) UI_SCALE_MULT = v end); return 28
end })
addModule({ name = "Позиция HUD", category = "Settings", settings = function(parent)
    addSettingModeList(parent, hudPosNames, hudPosId, function(id) setHudPosition(id) end); return (#hudPosNames + 1) * 26
end })
addModule({ name = "Сбросить всё", category = "Settings", customClick = resetAllFeatures })
addModule({ name = "Выгрузить GUI", category = "Settings", customClick = unloadScript })

-- ============================================================
-- CONFIG SERIALIZATION & FILE OPS
-- ============================================================
local function serializeConfig()
    return {
        themeIdx = currentThemeIdx, fov = currentFov, palletMode = palletMode, lineMode = lineMode,
        espEnabled = espEnabled, espColorId = espColorId, fullbright = fullbrightEnabled,
        ccEnabled = colorCorrection.Enabled, ccSat = colorCorrection.Saturation, ccCon = colorCorrection.Contrast,
        skyMode = skyMode, clockTime = Lighting.ClockTime, walkSpeed = wsValue, antiAfk = ANTI_AFK_ENABLED,
        antiGrab = ANTI_GRAB_ENABLED, hudVisible = statsHud.Visible, hudPosId = hudPosId,
        menuTrans = MENU_TRANSPARENCY, uiScale = UI_SCALE_MULT, menuBlur = MENU_BLUR_ENABLED, tpDuration = TELEPORT_DURATION,
        freezeEnabled = freezeEnabled, freezeHL = FREEZE_HIGHLIGHT_ENABLED,
        binds = {
            menu = MENU_KEY.Name, cursor = CURSOR_KEY.Name, camera = CAMERA_KEY.Name, teleport = TELEPORT_KEY.Name,
            freeze = FREEZE_KEY.Name, reset = RESET_KEY.Name, esp = ESP_KEY.Name, crosshair = CROSSHAIR_KEY.Name, fullbright = FULLBRIGHT_KEY.Name,
        },
        crosshair = {
            enabled = chState.enabled, size = chState.size, gap = chState.gap, thick = chState.thick,
            alpha = chState.alpha, outline = chState.outline, dot = chState.dot, dotSize = chState.dotSize,
            ring = chState.ring, ringSize = chState.ringSize, tShape = chState.tShape, dynamic = chState.dynamic,
            rotation = chState.rotation, color = { chState.color.R, chState.color.G, chState.color.B },
        },
    }
end

local function applyConfigData(d)
    if type(d) ~= "table" then return end
    if d.themeIdx and THEME_PRESETS[d.themeIdx] then applyTheme(d.themeIdx) end
    if d.fov then setFov(d.fov); fovMod.setDesc("FOV: " .. tostring(currentFov)); fovMod.setState(d.fov ~= originalFov, true) end
    if d.palletMode ~= nil then applyPallet(d.palletMode); palletMod.setDesc("Паллета: " .. palletNames[palletMode]); palletMod.setState(palletMode ~= 0, true) end
    if d.lineMode ~= nil then applyLineMode(d.lineMode); lineMod.setDesc("Линия: " .. lineNames[lineMode]); lineMod.setState(lineMode ~= 0, true) end
    if d.espColorId ~= nil and COLOR_VALUES[d.espColorId] then espColorId = d.espColorId; espColor = COLOR_VALUES[espColorId]; espMod.setDesc("ESP: " .. COLOR_NAMES[espColorId]) end
    if d.espEnabled ~= nil then setESP(d.espEnabled); espMod.setState(d.espEnabled, true) end
    if d.fullbright ~= nil then setFullbright(d.fullbright); fbMod.setState(d.fullbright, true) end
    if d.ccSat ~= nil then colorCorrection.Saturation = d.ccSat end
    if d.ccCon ~= nil then colorCorrection.Contrast = d.ccCon end
    if d.ccEnabled ~= nil then colorCorrection.Enabled = d.ccEnabled; ccMod.setState(d.ccEnabled, true) end
    if d.skyMode ~= nil then applySky(d.skyMode); skyMod.setDesc("Небо: " .. skyModes[skyMode]); skyMod.setState(skyMode ~= 0, true) end
    if d.clockTime ~= nil then Lighting.ClockTime = d.clockTime; timeMod.setDesc(string.format("Время: %.1f", d.clockTime)) end
    if d.walkSpeed ~= nil then wsValue = d.walkSpeed; wsMod.setDesc("WalkSpeed: " .. wsValue) end
    if d.antiAfk ~= nil then ANTI_AFK_ENABLED = d.antiAfk end
    if d.antiGrab ~= nil then setAntiGrab(d.antiGrab); antiGrabMod.setState(d.antiGrab, true) end
    if d.hudVisible ~= nil then statsHud.Visible = d.hudVisible end
    if d.hudPosId ~= nil then setHudPosition(d.hudPosId) end
    if d.freezeEnabled ~= nil then freezeEnabled = d.freezeEnabled; freezeMod.setState(d.freezeEnabled, true) end
    if d.freezeHL ~= nil then FREEZE_HIGHLIGHT_ENABLED = d.freezeHL end
    if d.menuTrans ~= nil then
        MENU_TRANSPARENCY = d.menuTrans
        holder.BackgroundTransparency, sidebar.BackgroundTransparency, topBar.BackgroundTransparency = d.menuTrans, d.menuTrans, d.menuTrans
    end
    if d.uiScale ~= nil then UI_SCALE_MULT = d.uiScale end
    if d.menuBlur ~= nil then MENU_BLUR_ENABLED = d.menuBlur; menuBlur.Enabled = d.menuBlur and holder.Visible; menuBlur.Size = (d.menuBlur and holder.Visible) and 10 or 0 end
    if d.tpDuration ~= nil then TELEPORT_DURATION = d.tpDuration end
    if d.binds then
        local function k(name, fb) return (name and Enum.KeyCode[name]) or fb end
        MENU_KEY = k(d.binds.menu, MENU_KEY); CURSOR_KEY = k(d.binds.cursor, CURSOR_KEY)
        CAMERA_KEY = k(d.binds.camera, CAMERA_KEY); TELEPORT_KEY = k(d.binds.teleport, TELEPORT_KEY)
        FREEZE_KEY = k(d.binds.freeze, FREEZE_KEY); RESET_KEY = k(d.binds.reset, RESET_KEY)
        ESP_KEY = k(d.binds.esp, ESP_KEY); CROSSHAIR_KEY = k(d.binds.crosshair, CROSSHAIR_KEY)
        FULLBRIGHT_KEY = k(d.binds.fullbright, FULLBRIGHT_KEY)
        freezeMod.setDesc("Заморозка (" .. FREEZE_KEY.Name .. ")")
        updateFooter()
    end
    if d.crosshair then
        for key, val in pairs(d.crosshair) do
            if key == "color" and type(val) == "table" then chState.color = Color3.new(val[1], val[2], val[3])
            elseif chState[key] ~= nil then chState[key] = val end
        end
        syncEditorUI()
    end
end

local function updateAutoloadBtn()
    cfgAutoBtn.Text = autoloadEnabled and "Autoload: ON" or "Autoload: OFF"
    cfgAutoBtn.BackgroundColor3 = autoloadEnabled and THEME.Accent or THEME.Card
    cfgAutoBtn.TextColor3 = autoloadEnabled and Color3.fromRGB(14, 14, 16) or THEME.SubText
    cfgAutoStroke.Color = autoloadEnabled and THEME.Accent or THEME.Stroke
end
local function saveAutoloadState()
    if not writefile then return end
    pcall(function()
        if autoloadEnabled and selectedConfigName ~= "" then writefile(AUTOLOAD_FILE, selectedConfigName)
        elseif delfile and isfile and isfile(AUTOLOAD_FILE) then delfile(AUTOLOAD_FILE) end
    end)
end
local function listConfigs()
    if not (listfiles and isfolder and isfolder(CONFIG_FOLDER)) then return {} end
    local res = {}
    local ok, files = pcall(function() return listfiles(CONFIG_FOLDER) end)
    if ok and files then
        for _, path in ipairs(files) do
            local name = path:match("([^/\\]+)%.json$")
            if name then table.insert(res, name) end
        end
    end
    table.sort(res)
    return res
end

refreshConfigList = function()
    for _, ch in ipairs(cfgList:GetChildren()) do
        if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end
    end
    local names = listConfigs()
    if #names == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 26); empty.BackgroundTransparency = 1
        empty.Text = "Конфигов нет — введи имя и нажми Save"
        empty.TextColor3 = THEME.SubText; empty.Font = Enum.Font.Gotham; empty.TextSize = 10; empty.Parent = cfgList
        return
    end
    for _, name in ipairs(names) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28); row.BackgroundColor3 = THEME.Card; row.BorderSizePixel = 0
        row.Parent = cfgList; round(row, 4); stroke(row, (name == selectedConfigName) and THEME.Accent or THEME.Stroke, 1, 0.2)

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -124, 1, 0); lbl.Position = UDim2.fromOffset(8, 0); lbl.BackgroundTransparency = 1
        lbl.Text = name .. ".json"; lbl.TextColor3 = THEME.Text; lbl.Font = Enum.Font.Gotham; lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row

        local loadBtn = Instance.new("TextButton")
        loadBtn.Size = UDim2.fromOffset(50, 20); loadBtn.Position = UDim2.new(1, -108, 0.5, -10)
        loadBtn.BackgroundColor3 = THEME.Accent; loadBtn.BorderSizePixel = 0; loadBtn.Text = "Load"
        loadBtn.TextColor3 = Color3.fromRGB(14, 14, 16); loadBtn.Font = Enum.Font.GothamBold; loadBtn.TextSize = 10
        loadBtn.AutoButtonColor = false; loadBtn.Parent = row; round(loadBtn, 3)

        local delBtn = Instance.new("TextButton")
        delBtn.Size = UDim2.fromOffset(48, 20); delBtn.Position = UDim2.new(1, -54, 0.5, -10)
        delBtn.BackgroundColor3 = Color3.fromRGB(68, 28, 34); delBtn.BorderSizePixel = 0; delBtn.Text = "Del"
        delBtn.TextColor3 = Color3.fromRGB(255, 165, 175); delBtn.Font = Enum.Font.GothamBold; delBtn.TextSize = 10
        delBtn.AutoButtonColor = false; delBtn.Parent = row; round(delBtn, 3)

        loadBtn.Activated:Connect(function()
            if not (isfile and readfile) then return end
            local path = CONFIG_FOLDER .. "/" .. name .. ".json"
            if isfile(path) then
                local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
                if ok and data then
                    selectedConfigName = name; cfgInput.Text = name; applyConfigData(data)
                    if autoloadEnabled then saveAutoloadState() end
                    cfgStatus.Text = "Загружен: " .. name .. ".json"; refreshConfigList()
                end
            end
        end)
        delBtn.Activated:Connect(function()
            if isfile and delfile then
                local path = CONFIG_FOLDER .. "/" .. name .. ".json"
                if isfile(path) then pcall(function() delfile(path) end) end
            end
            if selectedConfigName == name then selectedConfigName = "" end
            cfgStatus.Text = "Удалён: " .. name .. ".json"; refreshConfigList()
        end)
    end
end

cfgSaveBtn.Activated:Connect(function()
    if not writefile then cfgStatus.Text = "Экзекутор не поддерживает writefile"; return end
    local safe = cfgInput.Text:gsub("[^%w_%-]", "")
    if safe == "" then cfgStatus.Text = "Введи имя (латиница/цифры)!"; return end
    local ok = pcall(function() writefile(CONFIG_FOLDER .. "/" .. safe .. ".json", HttpService:JSONEncode(serializeConfig())) end)
    if ok then
        selectedConfigName = safe
        if autoloadEnabled then saveAutoloadState() end
        cfgStatus.Text = "Сохранён: " .. safe .. ".json"; refreshConfigList()
    end
end)
cfgAutoBtn.Activated:Connect(function()
    autoloadEnabled = not autoloadEnabled; updateAutoloadBtn(); saveAutoloadState()
    cfgStatus.Text = autoloadEnabled and ("Автозагрузка: " .. (selectedConfigName ~= "" and selectedConfigName or "выбери конфиг")) or "Автозагрузка выключена"
end)

-- ============================================================
-- MENU TOGGLE & INPUT
-- ============================================================
local menuOpen = true
local function setMenu(open)
    menuOpen = open
    if open then
        holder.Visible = true; motionScale.Scale = 0.97
        tween(motionScale, 0.14, {Scale = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    else
        motionScale.Scale = 1; holder.Visible = false
    end
    setCursor(open)
    menuBlur.Enabled = MENU_BLUR_ENABLED and open
    menuBlur.Size = (MENU_BLUR_ENABLED and open) and 10 or 0
    if not open then
        closeSettingsPanel()
        if waitingForBind then
            waitingForBind.mod.setState(false, true)
            waitingForBind.mod.setDesc(waitingForBind.label .. ": " .. waitingForBind.getKey().Name)
            waitingForBind = nil
        end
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
            waitingForBind.mod.setState(false, true); waitingForBind.mod.setDesc(waitingForBind.label .. ": " .. waitingForBind.getKey().Name); waitingForBind = nil
        end
        return
    end
    if processed or UIS:GetFocusedTextBox() then return end

    if input.KeyCode == MENU_KEY then setMenu(not menuOpen)
    elseif input.KeyCode == CURSOR_KEY then setCursor(not cursorFree)
    elseif input.KeyCode == CAMERA_KEY then switchCamera()
    elseif ESP_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == ESP_KEY then espMod.setState(not espEnabled)
    elseif CROSSHAIR_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CROSSHAIR_KEY then chState.enabled = not chState.enabled; syncEditorUI()
    elseif FULLBRIGHT_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == FULLBRIGHT_KEY then fbMod.setState(not fullbrightEnabled)
    elseif input.KeyCode == RESET_KEY then resetCharacter()
    elseif input.KeyCode == FREEZE_KEY and freezeEnabled then
        if mouse.Target then toggleFreezeTarget(mouse.Target) end
    elseif input.KeyCode == TELEPORT_KEY and not teleporting then
        local character = player.Character
        if not character or not mouse.Target then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then return end

        teleporting = true
        local target = mouse.Hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
        local rotation = root.CFrame.Rotation

        local tw = TweenService:Create(
            root,
            TweenInfo.new(TELEPORT_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            { CFrame = CFrame.new(target) * rotation }
        )

        local velConn
        velConn = RunService.Heartbeat:Connect(function()
            if root and root.Parent then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
        end)

        tw:Play()
        task.delay(TELEPORT_DURATION + 0.05, function()
            if velConn then velConn:Disconnect() end
            if root and root.Parent then
                root.Anchored = false
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
            end
            teleporting = false
        end)
    end
end)

connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = currentFov end
end)

-- AUTOLOAD CONFIG
if isfile and readfile and isfile(AUTOLOAD_FILE) then
    local name = readfile(AUTOLOAD_FILE):gsub("%s+", "")
    local path = CONFIG_FOLDER .. "/" .. name .. ".json"
    if name ~= "" and isfile(path) then
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
        if ok and data then
            selectedConfigName = name; cfgInput.Text = name; autoloadEnabled = true
            updateAutoloadBtn(); applyConfigData(data)
            cfgStatus.Text = "Автозагружен: " .. name .. ".json"
        end
    end
end

syncEditorUI()
refreshModules()
setMenu(true)
