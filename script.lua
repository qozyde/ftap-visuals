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
local CFG = {
    THIRD_PERSON_DISTANCE = 15,
    MENU_KEY = Enum.KeyCode.LeftAlt,
    CURSOR_KEY = Enum.KeyCode.V,
    CAMERA_KEY = Enum.KeyCode.Three,
    TELEPORT_KEY = Enum.KeyCode.Z,
    RESET_KEY = Enum.KeyCode.T,
    PALLET_KEY = Enum.KeyCode.Two,
    ZOOM_KEY = Enum.KeyCode.C,
    ZOOM_DEFAULT_FOV = 35,
    ESP_KEY = Enum.KeyCode.Unknown,
    CROSSHAIR_KEY = Enum.KeyCode.Unknown,
    FULLBRIGHT_KEY = Enum.KeyCode.Unknown,

    TELEPORT_DURATION = 0.4,
    UI_SCALE_MULT = 1.0,
    MENU_TRANSPARENCY = 0.02,
    MENU_BLUR_ENABLED = false,
    ANTI_AFK_ENABLED = false,
    ANTI_GRAB_ENABLED = false,

    CONFIG_FOLDER = "ExtazyConfigs",
    AUTOLOAD_FILE = "ExtazyConfigs/_autoload.txt",
    currentThemeIdx = 1,
    selectedConfigName = "",
    autoloadEnabled = false,
    lineMode = 0,
    hudPosId = 0,
    wsValue = 16,
    skyMode = 0,
    customSkyId = "",
    palletMode = 0,
    espEnabled = false,
    espColorId = 1,
    fullbrightEnabled = false,
    thirdPerson = false,
    cursorFree = false,
    menuOpen = true,
    activeCategory = "Visual",
}

if makefolder and isfolder and not isfolder(CFG.CONFIG_FOLDER) then
    pcall(function() makefolder(CFG.CONFIG_FOLDER) end)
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
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(240, 230, 40),
    Color3.fromRGB(0, 230, 255),   Color3.fromRGB(65, 255, 115),
    Color3.fromRGB(255, 60, 75),   Color3.fromRGB(190, 90, 255),
    Color3.fromRGB(255, 145, 40),  Color3.fromRGB(20, 20, 22),
}

-- CLEANUP PREVIOUS INSTANCE
do
    local oldGui = player:WaitForChild("PlayerGui"):FindFirstChild("VisualMenu")
    if oldGui then oldGui:Destroy() end
    local oldBlur = Lighting:FindFirstChild("VisualMenuBlur")
    if oldBlur then oldBlur:Destroy() end
    local oldCC = Lighting:FindFirstChild("VisualMenuCC")
    if oldCC then oldCC:Destroy() end
end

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

local themeListeners, connections = {}, {}
local function onThemeChange(fn) table.insert(themeListeners, fn) end
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

-- ============================================================
-- VECTOR ICON BUILDER
-- ============================================================
local function buildNavIcon(parent, catName, initialColor)
    local root = Instance.new("Frame")
    root.Name = "Icon"
    root.AnchorPoint = Vector2.new(0.5, 0.5)
    root.Position = UDim2.fromScale(0.5, 0.5)
    root.Size = UDim2.fromOffset(16, 16)
    root.BackgroundTransparency = 1
    root.ZIndex = 5
    root.Parent = parent

    local fills, strokes = {}, {}
    local function addBox(w, h, x, y, r, rot, fill, thick)
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0.5)
        f.Size = UDim2.fromOffset(w, h)
        f.Position = UDim2.fromOffset(x, y)
        f.Rotation = rot or 0
        f.BorderSizePixel = 0
        f.BackgroundColor3 = initialColor
        f.BackgroundTransparency = fill and 0 or 1
        f.ZIndex = 5
        f.Parent = root
        if r and r > 0 then round(f, r) end
        if fill then table.insert(fills, f) end
        if thick then
            local st = Instance.new("UIStroke")
            st.Color = initialColor
            st.Thickness = thick
            st.Parent = f
            table.insert(strokes, st)
        end
        return f
    end

    if catName == "Visual" then
        addBox(15, 9, 8, 8, 6, 0, false, 1.4)
        addBox(5, 5, 8, 8, 99, 0, true)
    elseif catName == "Crosshair" then
        addBox(10, 10, 8, 8, 99, 0, false, 1.3)
        addBox(2, 4, 8, 2, 1, 0, true)
        addBox(2, 4, 8, 14, 1, 0, true)
        addBox(4, 2, 2, 8, 1, 0, true)
        addBox(4, 2, 14, 8, 1, 0, true)
        addBox(2, 2, 8, 8, 99, 0, true)
    elseif catName == "World" then
        addBox(13, 13, 8, 8, 99, 0, false, 1.3)
        addBox(13, 1.3, 8, 8, 0, 0, true)
        addBox(6, 13, 8, 8, 99, 0, false, 1.2)
    elseif catName == "Player" then
        addBox(6, 6, 8, 4.5, 99, 0, true)
        addBox(12, 6, 8, 12.5, 4, 0, true)
    elseif catName == "Binds" then
        addBox(15, 11, 8, 8, 2.5, 0, false, 1.3)
        addBox(2.5, 2, 4.5, 6, 1, 0, true)
        addBox(2.5, 2, 8, 6, 1, 0, true)
        addBox(2.5, 2, 11.5, 6, 1, 0, true)
        addBox(8, 2, 8, 10, 1, 0, true)
    elseif catName == "Themes" then
        addBox(13, 13, 8, 8, 99, 0, false, 1.3)
        addBox(2.5, 2.5, 6, 6, 99, 0, true)
        addBox(2.5, 2.5, 10.5, 6.5, 99, 0, true)
        addBox(2.5, 2.5, 6.5, 10.5, 99, 0, true)
    elseif catName == "Configs" then
        addBox(6, 3, 5, 4.2, 1, 0, true)
        addBox(14, 9.5, 8, 9.5, 2, 0, false, 1.4)
        addBox(13, 1.2, 8, 6.5, 0, 0, true)
    elseif catName == "Settings" then
        addBox(10, 10, 8, 8, 99, 0, false, 1.4)
        addBox(4, 4, 8, 8, 99, 0, true)
        addBox(3, 15, 8, 8, 1, 0, true)
        addBox(3, 15, 8, 8, 1, 90, true)
        addBox(3, 15, 8, 8, 1, 45, true)
        addBox(3, 15, 8, 8, 1, -45, true)
        local centerCut = Instance.new("Frame")
        centerCut.AnchorPoint = Vector2.new(0.5, 0.5)
        centerCut.Size = UDim2.fromOffset(7, 7)
        centerCut.Position = UDim2.fromOffset(8, 8)
        centerCut.BackgroundColor3 = THEME.Card
        centerCut.BorderSizePixel = 0
        centerCut.ZIndex = 6
        centerCut.Parent = root
        round(centerCut, 99)
        local dot = Instance.new("Frame")
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.Size = UDim2.fromOffset(3, 3)
        dot.Position = UDim2.fromScale(0.5, 0.5)
        dot.BackgroundColor3 = initialColor
        dot.BorderSizePixel = 0
        dot.ZIndex = 7
        dot.Parent = centerCut
        round(dot, 99)
        table.insert(fills, dot)
    end

    return function(color, instant)
        if instant then
            for _, f in ipairs(fills) do f.BackgroundColor3 = color end
            for _, s in ipairs(strokes) do s.Color = color end
        else
            for _, f in ipairs(fills) do tween(f, 0.16, { BackgroundColor3 = color }) end
            for _, s in ipairs(strokes) do tween(s, 0.16, { Color = color }) end
        end
    end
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
menuBlur.Name = "VisualMenuBlur"; menuBlur.Size = 0; menuBlur.Enabled = false; menuBlur.Parent = Lighting

local colorCorrection = Instance.new("ColorCorrectionEffect")
colorCorrection.Name = "VisualMenuCC"; colorCorrection.Enabled = false
colorCorrection.Saturation = 0; colorCorrection.Contrast = 0; colorCorrection.Brightness = 0
colorCorrection.Parent = Lighting

-- ============================================================
-- HUD: FPS & PING
-- ============================================================
local statsHud = Instance.new("Frame")
local hudPosNames = { [0] = "Справа сверху", [1] = "Слева сверху", [2] = "Справа снизу", [3] = "Слева снизу" }
local function setHudPosition(id)
    CFG.hudPosId = id
    local anchor, pos
    if id == 0 then anchor = Vector2.new(1, 0); pos = UDim2.new(1, -14, 0, 12)
    elseif id == 1 then anchor = Vector2.new(0, 0); pos = UDim2.new(0, 14, 0, 12)
    elseif id == 2 then anchor = Vector2.new(1, 1); pos = UDim2.new(1, -14, 1, -14)
    elseif id == 3 then anchor = Vector2.new(0, 1); pos = UDim2.new(0, 14, 1, -14) end
    if anchor then
        statsHud.AnchorPoint = anchor
        tween(statsHud, 0.18, { Position = pos })
    end
end

do
    statsHud.Name = "StatsHUD"
    statsHud.AnchorPoint = Vector2.new(1, 0)
    statsHud.Size = UDim2.fromOffset(148, 24)
    statsHud.Position = UDim2.new(1, -14, 0, 12)
    statsHud.BackgroundColor3 = THEME.BG
    statsHud.BackgroundTransparency = 0.14
    statsHud.BorderSizePixel = 0
    statsHud.Parent = gui
    round(statsHud, 5); stroke(statsHud, THEME.Stroke, 1, 0.1)

    local statsDot = Instance.new("Frame")
    statsDot.Size = UDim2.fromOffset(5, 5); statsDot.Position = UDim2.fromOffset(8, 9)
    statsDot.BackgroundColor3 = THEME.Accent; statsDot.BorderSizePixel = 0; statsDot.Parent = statsHud
    round(statsDot, 5)
    onThemeChange(function() tween(statsDot, 0.18, { BackgroundColor3 = THEME.Accent }) end)

    local statsLabel = Instance.new("TextLabel")
    statsLabel.Size = UDim2.new(1, -20, 1, 0); statsLabel.Position = UDim2.fromOffset(18, 0)
    statsLabel.BackgroundTransparency = 1; statsLabel.Text = "FPS: -- | -- ms"
    statsLabel.TextColor3 = THEME.Text; statsLabel.Font = Enum.Font.GothamBold
    statsLabel.TextSize = 10; statsLabel.TextXAlignment = Enum.TextXAlignment.Left; statsLabel.Parent = statsHud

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
end

-- ============================================================
-- CROSSHAIR STATE & RENDERER
-- ============================================================
local chState = {
    enabled = true, color = CH_PALETTE[1], size = 8, gap = 4, thick = 2, alpha = 0,
    outline = true, dot = true, dotSize = 2, ring = false, ringSize = 28,
    tShape = false, dynamic = false, rotation = 0,
}
local chDynamicOffset = 0
local previewCrosshairRig = nil

local function createCrosshairRig(parent, sizePx)
    local root = Instance.new("Frame")
    root.AnchorPoint = Vector2.new(0.5, 0.5); root.Size = UDim2.fromOffset(sizePx, sizePx)
    root.Position = UDim2.fromScale(0.5, 0.5); root.BackgroundTransparency = 1; root.Parent = parent

    local lines, lineStrokes = {}, {}
    for i = 1, 4 do
        local p = Instance.new("Frame"); p.BorderSizePixel = 0; p.Parent = root
        lines[i] = p; lineStrokes[i] = stroke(p, Color3.fromRGB(0, 0, 0), 1, 0.25)
    end
    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.Position = UDim2.fromScale(0.5, 0.5)
    dot.BorderSizePixel = 0; dot.Parent = root; round(dot, 99)
    local dotStroke = stroke(dot, Color3.fromRGB(0, 0, 0), 1, 0.25)

    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5); ring.Position = UDim2.fromScale(0.5, 0.5)
    ring.BackgroundTransparency = 1; ring.Parent = root; round(ring, 999)
    local ringStroke = Instance.new("UIStroke"); ringStroke.Thickness = 1.5; ringStroke.Parent = ring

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
        p.Visible = visible; p.BackgroundColor3 = chState.color; p.BackgroundTransparency = chState.alpha
        rig.lineStrokes[i].Enabled = chState.outline and visible
        rig.lineStrokes[i].Transparency = math.clamp(chState.alpha + 0.25, 0, 1)
    end

    rig.lines[1].AnchorPoint = Vector2.new(0.5, 1); rig.lines[1].Size = UDim2.fromOffset(chState.thick, chState.size); rig.lines[1].Position = UDim2.new(0.5, 0, 0.5, -gap)
    rig.lines[2].AnchorPoint = Vector2.new(0.5, 0); rig.lines[2].Size = UDim2.fromOffset(chState.thick, chState.size); rig.lines[2].Position = UDim2.new(0.5, 0, 0.5, gap)
    rig.lines[3].AnchorPoint = Vector2.new(1, 0.5); rig.lines[3].Size = UDim2.fromOffset(chState.size, chState.thick); rig.lines[3].Position = UDim2.new(0.5, -gap, 0.5, 0)
    rig.lines[4].AnchorPoint = Vector2.new(0, 0.5); rig.lines[4].Size = UDim2.fromOffset(chState.size, chState.thick); rig.lines[4].Position = UDim2.new(0.5, gap, 0.5, 0)

    rig.dot.Visible = chState.dot; rig.dot.Size = UDim2.fromOffset(chState.dotSize, chState.dotSize)
    rig.dot.BackgroundColor3 = chState.color; rig.dot.BackgroundTransparency = chState.alpha
    rig.dotStroke.Enabled = chState.outline and chState.dot
    rig.dotStroke.Transparency = math.clamp(chState.alpha + 0.25, 0, 1)

    local ringDiam = chState.ringSize + ((not isPreview and chState.dynamic) and chDynamicOffset * 2 or 0)
    rig.ring.Visible = chState.ring; rig.ring.Size = UDim2.fromOffset(ringDiam, ringDiam)
    rig.ringStroke.Color = chState.color; rig.ringStroke.Thickness = math.clamp(chState.thick * 0.85, 1, 3)
    rig.ringStroke.Transparency = chState.alpha
end

local hudCrosshairRig = createCrosshairRig(gui, 140)
hudCrosshairRig.root.Visible = false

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
holder.Name = "Main"; holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Size = UDim2.fromOffset(620, 420); holder.Position = UDim2.new(0.5, 0, 0.5, 0)
holder.BackgroundColor3 = THEME.BG; holder.BackgroundTransparency = CFG.MENU_TRANSPARENCY
holder.BorderSizePixel = 0; holder.ClipsDescendants = true; holder.Parent = gui
round(holder, 8); stroke(holder, THEME.Stroke, 1.1, 0)

local motionScale = Instance.new("UIScale"); motionScale.Scale = 1; motionScale.Parent = holder
do
    local scale = Instance.new("UIScale"); scale.Parent = holder
    connect(RunService.RenderStepped, function()
        local cam = workspace.CurrentCamera
        if cam then
            local base = math.min(1, (cam.ViewportSize.X - 20) / 640, (cam.ViewportSize.Y - 20) / 440)
            scale.Scale = math.clamp(base * CFG.UI_SCALE_MULT, 0.5, 1.35)
        end
    end)
end

-- SIDEBAR
local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 52, 1, -20); sidebar.BackgroundColor3 = THEME.Sidebar
sidebar.BackgroundTransparency = CFG.MENU_TRANSPARENCY; sidebar.BorderSizePixel = 0; sidebar.Parent = holder

local navList = Instance.new("ScrollingFrame")
local exitBtn = Instance.new("TextButton")
do
    local sidebarDivider = Instance.new("Frame")
    sidebarDivider.Size = UDim2.new(0, 1, 1, 0); sidebarDivider.Position = UDim2.new(1, -1, 0, 0)
    sidebarDivider.BackgroundColor3 = THEME.Stroke; sidebarDivider.BorderSizePixel = 0; sidebarDivider.Parent = sidebar

    local logoBadge = Instance.new("Frame")
    logoBadge.Size = UDim2.fromOffset(30, 30); logoBadge.Position = UDim2.new(0.5, -15, 0, 8)
    logoBadge.BackgroundColor3 = THEME.Card; logoBadge.BorderSizePixel = 0; logoBadge.Parent = sidebar
    round(logoBadge, 8)
    local logoStroke = stroke(logoBadge, THEME.Accent, 1.3, 0.25)

    local logoText = Instance.new("TextLabel")
    logoText.Size = UDim2.fromScale(1, 1); logoText.BackgroundTransparency = 1
    logoText.Text = "E"; logoText.TextColor3 = THEME.Accent
    logoText.Font = Enum.Font.GothamBlack; logoText.TextSize = 16; logoText.Parent = logoBadge
    onThemeChange(function()
        tween(logoText, 0.18, { TextColor3 = THEME.Accent })
        tween(logoStroke, 0.18, { Color = THEME.Accent })
    end)

    navList.Size = UDim2.new(1, 0, 1, -86); navList.Position = UDim2.fromOffset(0, 46)
    navList.BackgroundTransparency = 1; navList.BorderSizePixel = 0; navList.ScrollBarThickness = 0
    navList.AutomaticCanvasSize = Enum.AutomaticSize.Y; navList.CanvasSize = UDim2.new(0, 0, 0, 0)
    navList.ZIndex = 2; navList.Parent = sidebar
    local navLayout = Instance.new("UIListLayout")
    navLayout.Padding = UDim.new(0, 4); navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    navLayout.SortOrder = Enum.SortOrder.LayoutOrder; navLayout.Parent = navList

    exitBtn.Size = UDim2.fromOffset(34, 26); exitBtn.Position = UDim2.new(0.5, -17, 1, -32)
    exitBtn.BackgroundColor3 = THEME.Card; exitBtn.BorderSizePixel = 0; exitBtn.Text = "×"
    exitBtn.TextColor3 = THEME.SubText; exitBtn.Font = Enum.Font.GothamBold; exitBtn.TextSize = 16
    exitBtn.AutoButtonColor = false; exitBtn.Parent = sidebar; round(exitBtn, 6); stroke(exitBtn, THEME.Stroke, 1, 0.2)
    exitBtn.MouseEnter:Connect(function() tween(exitBtn, 0.14, {BackgroundColor3 = Color3.fromRGB(165, 42, 58), TextColor3 = THEME.Text}) end)
    exitBtn.MouseLeave:Connect(function() tween(exitBtn, 0.14, {BackgroundColor3 = THEME.Card, TextColor3 = THEME.SubText}) end)
end

-- TOP BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -52, 0, 44); topBar.Position = UDim2.fromOffset(52, 0)
topBar.BackgroundColor3 = THEME.Sidebar; topBar.BackgroundTransparency = CFG.MENU_TRANSPARENCY
topBar.BorderSizePixel = 0; topBar.Parent = holder

local tabTitle = Instance.new("TextLabel")
local tabSub = Instance.new("TextLabel")
local searchBox = Instance.new("TextBox")
local closeTopBtn = Instance.new("TextButton")
do
    local topDivider = Instance.new("Frame")
    topDivider.Size = UDim2.new(1, 0, 0, 1); topDivider.Position = UDim2.new(0, 0, 1, -1)
    topDivider.BackgroundColor3 = THEME.Stroke; topDivider.BorderSizePixel = 0; topDivider.Parent = topBar

    tabTitle.Size = UDim2.new(0, 220, 0, 18); tabTitle.Position = UDim2.fromOffset(12, 7)
    tabTitle.BackgroundTransparency = 1; tabTitle.Text = "Visual"; tabTitle.TextColor3 = THEME.Text
    tabTitle.Font = Enum.Font.GothamBold; tabTitle.TextSize = 13; tabTitle.TextXAlignment = Enum.TextXAlignment.Left; tabTitle.Parent = topBar

    tabSub.Size = UDim2.new(0, 260, 0, 12); tabSub.Position = UDim2.fromOffset(12, 24)
    tabSub.BackgroundTransparency = 1; tabSub.Text = "Визуальные модули, линия и камера"
    tabSub.TextColor3 = THEME.SubText; tabSub.Font = Enum.Font.Gotham; tabSub.TextSize = 10
    tabSub.TextXAlignment = Enum.TextXAlignment.Left; tabSub.Parent = topBar

    local searchBg = Instance.new("Frame")
    searchBg.Size = UDim2.new(0, 230, 0, 24); searchBg.Position = UDim2.new(1, -270, 0.5, -12)
    searchBg.BackgroundColor3 = THEME.BG; searchBg.BorderSizePixel = 0; searchBg.Parent = topBar
    round(searchBg, 5); stroke(searchBg, THEME.Stroke, 1, 0.1)

    searchBox.Size = UDim2.new(1, -12, 1, 0); searchBox.Position = UDim2.fromOffset(8, 0)
    searchBox.BackgroundTransparency = 1; searchBox.PlaceholderText = "Search..."; searchBox.PlaceholderColor3 = THEME.SubText
    searchBox.Text = ""; searchBox.TextColor3 = THEME.Text; searchBox.Font = Enum.Font.Gotham
    searchBox.TextSize = 11; searchBox.TextXAlignment = Enum.TextXAlignment.Left; searchBox.ClearTextOnFocus = false; searchBox.Parent = searchBg

    closeTopBtn.Size = UDim2.fromOffset(24, 24); closeTopBtn.Position = UDim2.new(1, -32, 0.5, -12)
    closeTopBtn.BackgroundColor3 = THEME.BG; closeTopBtn.BorderSizePixel = 0; closeTopBtn.Text = "×"
    closeTopBtn.TextColor3 = THEME.SubText; closeTopBtn.Font = Enum.Font.GothamBold; closeTopBtn.TextSize = 14
    closeTopBtn.AutoButtonColor = false; closeTopBtn.Parent = topBar; round(closeTopBtn, 5); stroke(closeTopBtn, THEME.Stroke, 1, 0.1)
    closeTopBtn.MouseEnter:Connect(function() tween(closeTopBtn, 0.14, {BackgroundColor3 = Color3.fromRGB(165, 42, 58), TextColor3 = THEME.Text}) end)
    closeTopBtn.MouseLeave:Connect(function() tween(closeTopBtn, 0.14, {BackgroundColor3 = THEME.BG, TextColor3 = THEME.SubText}) end)
end

-- MODULE GRID
local content = Instance.new("ScrollingFrame")
do
    content.Size = UDim2.new(1, -66, 1, -74); content.Position = UDim2.fromOffset(59, 50)
    content.BackgroundTransparency = 1; content.BorderSizePixel = 0; content.ScrollBarThickness = 2
    content.ScrollBarImageColor3 = THEME.Accent; content.AutomaticCanvasSize = Enum.AutomaticSize.Y
    content.CanvasSize = UDim2.new(0, 0, 0, 0); content.Parent = holder
    onThemeChange(function() tween(content, 0.18, { ScrollBarImageColor3 = THEME.Accent }) end)

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0.5, -4, 0, 26); grid.CellPadding = UDim2.fromOffset(8, 5)
    grid.SortOrder = Enum.SortOrder.LayoutOrder; grid.Parent = content

    local contentPad = Instance.new("UIPadding")
    contentPad.PaddingTop = UDim.new(0, 2); contentPad.PaddingBottom = UDim.new(0, 6); contentPad.Parent = content
end

-- ============================================================
-- CROSSHAIR EDITOR PAGE
-- ============================================================
local chEditor = Instance.new("Frame")
chEditor.Name = "CrosshairEditor"; chEditor.Size = UDim2.new(1, -66, 1, -74)
chEditor.Position = UDim2.fromOffset(59, 50); chEditor.BackgroundTransparency = 1
chEditor.Visible = false; chEditor.Parent = holder

local chToggleSetters, chSliderSetters, chColorStrokes = {}, {}, {}
local function syncEditorUI()
    for _, fn in ipairs(chToggleSetters) do fn() end
    for _, fn in ipairs(chSliderSetters) do fn() end
    for i, s in ipairs(chColorStrokes) do
        local isAct = (CH_PALETTE[i] == chState.color)
        tween(s, 0.14, { Color = isAct and THEME.Accent or THEME.Stroke, Thickness = isAct and 2 or 1 })
    end
    updateAllCrosshairs()
end

do
    local chLeft = Instance.new("Frame")
    chLeft.Size = UDim2.new(0.42, -5, 1, 0); chLeft.BackgroundColor3 = THEME.Section
    chLeft.BorderSizePixel = 0; chLeft.Parent = chEditor; round(chLeft, 5); stroke(chLeft, THEME.Stroke, 1, 0.1)

    local prevBox = Instance.new("Frame")
    prevBox.Size = UDim2.new(1, -14, 0, 134); prevBox.Position = UDim2.fromOffset(7, 7)
    prevBox.BackgroundColor3 = Color3.fromRGB(26, 28, 34); prevBox.BorderSizePixel = 0
    prevBox.ClipsDescendants = true; prevBox.Parent = chLeft; round(prevBox, 4); stroke(prevBox, THEME.Stroke, 1, 0.15)
    for i = 1, 3 do
        local h = Instance.new("Frame"); h.Size = UDim2.new(1, 0, 0, 1); h.Position = UDim2.fromScale(0, i/4)
        h.BackgroundColor3 = Color3.new(1,1,1); h.BackgroundTransparency = 0.94; h.BorderSizePixel = 0; h.Parent = prevBox
        local v = Instance.new("Frame"); v.Size = UDim2.new(0, 1, 1, 0); v.Position = UDim2.fromScale(i/4, 0)
        v.BackgroundColor3 = Color3.new(1,1,1); v.BackgroundTransparency = 0.94; v.BorderSizePixel = 0; v.Parent = prevBox
    end
    local prevTag = Instance.new("TextLabel")
    prevTag.Size = UDim2.new(1, -10, 0, 14); prevTag.Position = UDim2.fromOffset(7, 4)
    prevTag.BackgroundTransparency = 1; prevTag.Text = "PREVIEW"; prevTag.TextColor3 = THEME.SubText
    prevTag.Font = Enum.Font.GothamBold; prevTag.TextSize = 9; prevTag.TextXAlignment = Enum.TextXAlignment.Left; prevTag.Parent = prevBox
    previewCrosshairRig = createCrosshairRig(prevBox, 110)

    local presetTitle = Instance.new("TextLabel")
    presetTitle.Size = UDim2.new(1, -14, 0, 14); presetTitle.Position = UDim2.fromOffset(7, 148)
    presetTitle.BackgroundTransparency = 1; presetTitle.Text = "ПРЕСЕТЫ"; presetTitle.TextColor3 = THEME.SubText
    presetTitle.Font = Enum.Font.GothamBold; presetTitle.TextSize = 9; presetTitle.TextXAlignment = Enum.TextXAlignment.Left; presetTitle.Parent = chLeft

    local presetGrid = Instance.new("Frame")
    presetGrid.Size = UDim2.new(1, -14, 0, 108); presetGrid.Position = UDim2.fromOffset(7, 164)
    presetGrid.BackgroundTransparency = 1; presetGrid.Parent = chLeft
    local pGridLayout = Instance.new("UIGridLayout")
    pGridLayout.CellSize = UDim2.new(0.5, -3, 0, 22); pGridLayout.CellPadding = UDim2.fromOffset(5, 4)
    pGridLayout.SortOrder = Enum.SortOrder.LayoutOrder; pGridLayout.Parent = presetGrid

    local colorTitle = Instance.new("TextLabel")
    colorTitle.Size = UDim2.new(1, -14, 0, 14); colorTitle.Position = UDim2.fromOffset(7, 282)
    colorTitle.BackgroundTransparency = 1; colorTitle.Text = "ЦВЕТ"; colorTitle.TextColor3 = THEME.SubText
    colorTitle.Font = Enum.Font.GothamBold; colorTitle.TextSize = 9; colorTitle.TextXAlignment = Enum.TextXAlignment.Left; colorTitle.Parent = chLeft

    local colorRow = Instance.new("Frame")
    colorRow.Size = UDim2.new(1, -14, 0, 22); colorRow.Position = UDim2.fromOffset(7, 298)
    colorRow.BackgroundTransparency = 1; colorRow.Parent = chLeft
    local crLayout = Instance.new("UIListLayout")
    crLayout.FillDirection = Enum.FillDirection.Horizontal; crLayout.Padding = UDim.new(0, 4)
    crLayout.SortOrder = Enum.SortOrder.LayoutOrder; crLayout.Parent = colorRow

    for i, col in ipairs(CH_PALETTE) do
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.fromOffset(22, 20); sw.BackgroundColor3 = col; sw.Text = ""; sw.AutoButtonColor = false
        sw.Parent = colorRow; round(sw, 3)
        chColorStrokes[i] = stroke(sw, (col == chState.color) and THEME.Accent or THEME.Stroke, (col == chState.color) and 2 or 1, 0)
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
        local baseCol = p.reset and Color3.fromRGB(48, 26, 28) or THEME.Card
        local hoverCol = p.reset and Color3.fromRGB(72, 34, 38) or Color3.fromRGB(30, 30, 34)
        b.BackgroundColor3 = baseCol; b.BorderSizePixel = 0
        b.Text = p.name; b.TextColor3 = p.reset and Color3.fromRGB(255, 165, 175) or THEME.Text
        b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.AutoButtonColor = false; b.Parent = presetGrid
        round(b, 3); stroke(b, p.reset and Color3.fromRGB(120, 48, 56) or THEME.Stroke, 1, 0.2)
        b.MouseEnter:Connect(function() tween(b, 0.12, { BackgroundColor3 = hoverCol }) end)
        b.MouseLeave:Connect(function() tween(b, 0.12, { BackgroundColor3 = baseCol }) end)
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

    local chRight = Instance.new("ScrollingFrame")
    chRight.Size = UDim2.new(0.58, -5, 1, 0); chRight.Position = UDim2.new(0.42, 5, 0, 0)
    chRight.BackgroundColor3 = THEME.Section; chRight.BorderSizePixel = 0
    chRight.ScrollBarThickness = 2; chRight.ScrollBarImageColor3 = THEME.Accent
    chRight.AutomaticCanvasSize = Enum.AutomaticSize.Y; chRight.CanvasSize = UDim2.new(0, 0, 0, 0)
    chRight.Parent = chEditor; round(chRight, 5); stroke(chRight, THEME.Stroke, 1, 0.1)
    onThemeChange(function() tween(chRight, 0.18, { ScrollBarImageColor3 = THEME.Accent }) end)

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 7); pad.PaddingBottom = UDim.new(0, 7); pad.PaddingLeft = UDim.new(0, 7); pad.PaddingRight = UDim.new(0, 7); pad.Parent = chRight
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 4); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = chRight

    local function addEditorToggle(labelText, getFn, setFn)
        local row = Instance.new("TextButton")
        row.Size = UDim2.new(1, 0, 0, 22); row.BackgroundColor3 = THEME.Card; row.BorderSizePixel = 0
        row.Text = ""; row.AutoButtonColor = false; row.Parent = chRight; round(row, 4); stroke(row, THEME.Stroke, 1, 0.25)
        local box = Instance.new("Frame"); box.Size = UDim2.fromOffset(12, 12); box.Position = UDim2.fromOffset(6, 5)
        box.BorderSizePixel = 0; box.Parent = row; round(box, 2); local bs = stroke(box, THEME.Stroke, 1, 0)
        local check = Instance.new("TextLabel"); check.Size = UDim2.fromScale(1, 1); check.BackgroundTransparency = 1
        check.TextColor3 = Color3.fromRGB(14, 14, 16); check.Font = Enum.Font.GothamBlack; check.TextSize = 9; check.Parent = box
        local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -28, 1, 0); lbl.Position = UDim2.fromOffset(24, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = labelText; lbl.TextColor3 = THEME.Text
        lbl.Font = Enum.Font.Gotham; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local function sync()
            local on = getFn()
            tween(box, 0.14, { BackgroundColor3 = on and THEME.Accent or THEME.BG })
            tween(bs, 0.14, { Color = on and THEME.Accent or THEME.Stroke })
            check.Text = on and "✓" or ""
        end
        sync(); table.insert(chToggleSetters, sync); onThemeChange(sync)
        row.MouseEnter:Connect(function() tween(row, 0.12, { BackgroundColor3 = Color3.fromRGB(27, 27, 31) }) end)
        row.MouseLeave:Connect(function() tween(row, 0.12, { BackgroundColor3 = THEME.Card }) end)
        row.Activated:Connect(function() setFn(not getFn()); sync(); updateAllCrosshairs() end)
    end

    local function addEditorSlider(labelText, minVal, maxVal, step, getFn, setFn)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, 0, 0, 20); frame.BackgroundColor3 = THEME.Card; frame.BorderSizePixel = 0
        frame.ClipsDescendants = true; frame.Parent = chRight; round(frame, 3); stroke(frame, THEME.Stroke, 1, 0.25)
        local fill = Instance.new("Frame"); fill.BackgroundColor3 = THEME.Accent; fill.BorderSizePixel = 0; fill.Parent = frame; round(fill, 3)
        local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.fromScale(1, 1); lbl.BackgroundTransparency = 1; lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 10; lbl.ZIndex = 3; lbl.Parent = frame
        local hit = Instance.new("TextButton"); hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 4; hit.Parent = frame
        local function sync()
            local v = math.clamp(getFn(), minVal, maxVal); local t = (v - minVal) / (maxVal - minVal)
            tween(fill, 0.1, { BackgroundColor3 = THEME.Accent, Size = UDim2.fromScale(t, 1) })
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
end

-- ============================================================
-- CONFIGS TAB PAGE
-- ============================================================
local cfgPage = Instance.new("Frame")
local cfgInput = Instance.new("TextBox")
local cfgSaveBtn = Instance.new("TextButton")
local cfgAutoBtn = Instance.new("TextButton")
local cfgAutoStroke
local cfgStatus = Instance.new("TextLabel")
local cfgList = Instance.new("ScrollingFrame")

do
    cfgPage.Name = "ConfigsPage"; cfgPage.Size = UDim2.new(1, -66, 1, -74)
    cfgPage.Position = UDim2.fromOffset(59, 50); cfgPage.BackgroundTransparency = 1
    cfgPage.Visible = false; cfgPage.Parent = holder

    local cfgTop = Instance.new("Frame")
    cfgTop.Size = UDim2.new(1, 0, 0, 38); cfgTop.BackgroundColor3 = THEME.Section
    cfgTop.BorderSizePixel = 0; cfgTop.Parent = cfgPage; round(cfgTop, 5); stroke(cfgTop, THEME.Stroke, 1, 0.1)

    cfgInput.Size = UDim2.new(1, -184, 0, 24); cfgInput.Position = UDim2.fromOffset(7, 7)
    cfgInput.BackgroundColor3 = THEME.BG; cfgInput.BorderSizePixel = 0; cfgInput.PlaceholderText = "Имя конфига (lat/num)..."
    cfgInput.PlaceholderColor3 = THEME.SubText; cfgInput.Text = ""; cfgInput.TextColor3 = THEME.Text
    cfgInput.Font = Enum.Font.Gotham; cfgInput.TextSize = 11; cfgInput.TextXAlignment = Enum.TextXAlignment.Left
    cfgInput.ClearTextOnFocus = false; cfgInput.Parent = cfgTop; round(cfgInput, 4); stroke(cfgInput, THEME.Stroke, 1, 0.15)
    local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 7); p.Parent = cfgInput

    cfgSaveBtn.Size = UDim2.fromOffset(66, 24); cfgSaveBtn.Position = UDim2.new(1, -170, 0, 7)
    cfgSaveBtn.BackgroundColor3 = THEME.Accent; cfgSaveBtn.BorderSizePixel = 0; cfgSaveBtn.Text = "Save"
    cfgSaveBtn.TextColor3 = Color3.fromRGB(14, 14, 16); cfgSaveBtn.Font = Enum.Font.GothamBold
    cfgSaveBtn.TextSize = 10; cfgSaveBtn.AutoButtonColor = false; cfgSaveBtn.Parent = cfgTop; round(cfgSaveBtn, 4)

    cfgAutoBtn.Size = UDim2.fromOffset(92, 24); cfgAutoBtn.Position = UDim2.new(1, -98, 0, 7)
    cfgAutoBtn.BackgroundColor3 = THEME.Card; cfgAutoBtn.BorderSizePixel = 0; cfgAutoBtn.Text = "Autoload: OFF"
    cfgAutoBtn.TextColor3 = THEME.SubText; cfgAutoBtn.Font = Enum.Font.GothamBold
    cfgAutoBtn.TextSize = 10; cfgAutoBtn.AutoButtonColor = false; cfgAutoBtn.Parent = cfgTop; round(cfgAutoBtn, 4)
    cfgAutoStroke = stroke(cfgAutoBtn, THEME.Stroke, 1, 0.2)

    onThemeChange(function()
        tween(cfgSaveBtn, 0.18, { BackgroundColor3 = THEME.Accent })
        if CFG.autoloadEnabled then
            tween(cfgAutoBtn, 0.18, { BackgroundColor3 = THEME.Accent })
            tween(cfgAutoStroke, 0.18, { Color = THEME.Accent })
        end
    end)

    cfgStatus.Size = UDim2.new(1, 0, 0, 16); cfgStatus.Position = UDim2.fromOffset(2, 42)
    cfgStatus.BackgroundTransparency = 1; cfgStatus.Text = "Папка: ExtazyConfigs/"
    cfgStatus.TextColor3 = THEME.SubText; cfgStatus.Font = Enum.Font.Gotham; cfgStatus.TextSize = 10
    cfgStatus.TextXAlignment = Enum.TextXAlignment.Left; cfgStatus.Parent = cfgPage

    cfgList.Size = UDim2.new(1, 0, 1, -62); cfgList.Position = UDim2.fromOffset(0, 61)
    cfgList.BackgroundColor3 = THEME.Section; cfgList.BorderSizePixel = 0; cfgList.ScrollBarThickness = 2
    cfgList.ScrollBarImageColor3 = THEME.Accent; cfgList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    cfgList.CanvasSize = UDim2.new(0, 0, 0, 0); cfgList.Parent = cfgPage; round(cfgList, 5); stroke(cfgList, THEME.Stroke, 1, 0.1)
    local lp = Instance.new("UIPadding"); lp.PaddingTop = UDim.new(0, 6); lp.PaddingBottom = UDim.new(0, 6); lp.PaddingLeft = UDim.new(0, 6); lp.PaddingRight = UDim.new(0, 6); lp.Parent = cfgList
    local ll = Instance.new("UIListLayout"); ll.Padding = UDim.new(0, 4); ll.SortOrder = Enum.SortOrder.LayoutOrder; ll.Parent = cfgList
    onThemeChange(function() tween(cfgList, 0.18, { ScrollBarImageColor3 = THEME.Accent }) end)
end

-- BOTTOM STATUS BAR
local footer = Instance.new("TextLabel")
local function updateFooter()
    footer.Text = string.format(
        "Extazy v2.8 | %s меню • %s курсор • %s камера • %s тп • %s доска • %s зум • %s ресет",
        CFG.MENU_KEY.Name, CFG.CURSOR_KEY.Name, CFG.CAMERA_KEY.Name, CFG.TELEPORT_KEY.Name, CFG.PALLET_KEY.Name, CFG.ZOOM_KEY.Name, CFG.RESET_KEY.Name
    )
end
do
    local bottomBar = Instance.new("Frame")
    bottomBar.Size = UDim2.new(1, 0, 0, 20); bottomBar.Position = UDim2.new(0, 0, 1, -20)
    bottomBar.BackgroundColor3 = THEME.Sidebar; bottomBar.BorderSizePixel = 0; bottomBar.Parent = holder
    local bottomDivider = Instance.new("Frame")
    bottomDivider.Size = UDim2.new(1, 0, 0, 1); bottomDivider.BackgroundColor3 = THEME.Stroke
    bottomDivider.BorderSizePixel = 0; bottomDivider.Parent = bottomBar
    footer.Size = UDim2.new(1, -12, 1, 0); footer.Position = UDim2.fromOffset(6, 0)
    footer.BackgroundTransparency = 1; footer.TextColor3 = THEME.SubText
    footer.Font = Enum.Font.Gotham; footer.TextSize = 10; footer.TextXAlignment = Enum.TextXAlignment.Center; footer.Parent = bottomBar
    updateFooter()
end

-- FLOATING SETTINGS PANEL
local settingsPanel = Instance.new("Frame")
local setMotionScale = Instance.new("UIScale")
setMotionScale.Scale = 1
setMotionScale.Parent = settingsPanel
local setTitle = Instance.new("TextLabel")
local setBody = Instance.new("ScrollingFrame")
local settingsOpenToken = 0

local function closeSettingsPanel()
    if not settingsPanel.Visible then return end
    settingsOpenToken += 1
    local tok = settingsOpenToken
    tween(setMotionScale, 0.13, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    task.delay(0.13, function()
        if settingsOpenToken == tok then
            settingsPanel.Visible = false
            setMotionScale.Scale = 1
        end
    end)
end

local makeDraggable
do
    makeDraggable = function(dragHandle, targetFrame)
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

    settingsPanel.Name = "SettingsPopup"; settingsPanel.AnchorPoint = Vector2.new(0, 0.5)
    settingsPanel.Size = UDim2.fromOffset(216, 220); settingsPanel.Position = UDim2.new(0.5, 318, 0.5, 0)
    settingsPanel.BackgroundColor3 = THEME.BG; settingsPanel.BorderSizePixel = 0
    settingsPanel.Visible = false; settingsPanel.Parent = gui; round(settingsPanel, 6); stroke(settingsPanel, THEME.Stroke, 1.1, 0)

    local setScale = Instance.new("UIScale"); setScale.Parent = settingsPanel
    connect(RunService.RenderStepped, function()
        local cam = workspace.CurrentCamera
        if cam then setScale.Scale = math.clamp(math.min(1, (cam.ViewportSize.X - 20) / 640, (cam.ViewportSize.Y - 20) / 440) * CFG.UI_SCALE_MULT, 0.5, 1.35) end
    end)

    local setHeader = Instance.new("Frame")
    setHeader.Size = UDim2.new(1, 0, 0, 28); setHeader.BackgroundColor3 = THEME.Sidebar
    setHeader.BorderSizePixel = 0; setHeader.Parent = settingsPanel; round(setHeader, 6)
    local hl = Instance.new("Frame"); hl.Size = UDim2.new(1, 0, 0, 1); hl.Position = UDim2.new(0, 0, 1, -1)
    hl.BackgroundColor3 = THEME.Stroke; hl.BorderSizePixel = 0; hl.Parent = setHeader

    setTitle.Size = UDim2.new(1, -34, 1, 0); setTitle.Position = UDim2.fromOffset(10, 0)
    setTitle.BackgroundTransparency = 1; setTitle.Text = "Настройки"; setTitle.TextColor3 = THEME.Accent
    setTitle.Font = Enum.Font.GothamBold; setTitle.TextSize = 11; setTitle.TextXAlignment = Enum.TextXAlignment.Left; setTitle.Parent = setHeader

    local setClose = Instance.new("TextButton")
    setClose.Size = UDim2.fromOffset(22, 22); setClose.Position = UDim2.new(1, -24, 0.5, -11)
    setClose.BackgroundTransparency = 1; setClose.Text = "×"; setClose.TextColor3 = THEME.SubText
    setClose.Font = Enum.Font.GothamBold; setClose.TextSize = 14; setClose.Parent = setHeader
    setClose.Activated:Connect(closeSettingsPanel)

    setBody.Size = UDim2.new(1, -12, 1, -36); setBody.Position = UDim2.fromOffset(6, 32)
    setBody.BackgroundTransparency = 1; setBody.BorderSizePixel = 0; setBody.ScrollBarThickness = 2
    setBody.ScrollBarImageColor3 = THEME.Accent; setBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
    setBody.CanvasSize = UDim2.new(0, 0, 0, 0); setBody.Parent = settingsPanel
    onThemeChange(function()
        tween(setTitle, 0.18, { TextColor3 = THEME.Accent })
        tween(setBody, 0.18, { ScrollBarImageColor3 = THEME.Accent })
    end)
    local lay = Instance.new("UIListLayout"); lay.Padding = UDim.new(0, 4); lay.SortOrder = Enum.SortOrder.LayoutOrder; lay.Parent = setBody

    makeDraggable(topBar, holder)
    makeDraggable(setHeader, settingsPanel)
end

-- SETTINGS BUILDERS
local function openSettingsFor(moduleName, buildFn)
    settingsOpenToken += 1
    for _, child in ipairs(setBody:GetChildren()) do if not child:IsA("UIListLayout") then child:Destroy() end end
    setTitle.Text = moduleName
    local totalHeight = buildFn(setBody) or 100
    settingsPanel.Size = UDim2.fromOffset(216, math.clamp(totalHeight + 42, 74, 330))
    settingsPanel.Position = UDim2.new(holder.Position.X.Scale, holder.Position.X.Offset - 318 - 224, holder.Position.Y.Scale, holder.Position.Y.Offset)
    settingsPanel.Visible = true
    setMotionScale.Scale = 0.94
    tween(setMotionScale, 0.16, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
end

local function addSettingSlider(parent, labelText, minVal, maxVal, currentVal, step, onChange)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 20); frame.BackgroundColor3 = THEME.Card; frame.BorderSizePixel = 0
    frame.ClipsDescendants = true; frame.Parent = parent; round(frame, 3); stroke(frame, THEME.Stroke, 1, 0.25)
    local fill = Instance.new("Frame"); fill.BackgroundColor3 = THEME.Accent; fill.BorderSizePixel = 0; fill.Size = UDim2.fromScale(0, 1); fill.Parent = frame; round(fill, 3)
    local textLbl = Instance.new("TextLabel"); textLbl.Size = UDim2.fromScale(1, 1); textLbl.BackgroundTransparency = 1; textLbl.Font = Enum.Font.GothamBold; textLbl.TextSize = 10; textLbl.ZIndex = 3; textLbl.Parent = frame
    local hit = Instance.new("TextButton"); hit.Size = UDim2.fromScale(1, 1); hit.BackgroundTransparency = 1; hit.Text = ""; hit.ZIndex = 4; hit.Parent = frame
    local function update(v, instant)
        local snapped = math.clamp(math.floor((v - minVal) / step + 0.5) * step + minVal, minVal, maxVal)
        local t = (snapped - minVal) / (maxVal - minVal)
        if instant then
            fill.Size = UDim2.fromScale(t, 1)
        else
            tween(fill, 0.08, { Size = UDim2.fromScale(t, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        end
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
    update(currentVal, true)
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
        b.MouseEnter:Connect(function()
            if selectedId ~= i then tween(b, 0.12, { BackgroundColor3 = Color3.fromRGB(28, 28, 32) }) end
        end)
        b.MouseLeave:Connect(function()
            if selectedId ~= i then tween(b, 0.12, { BackgroundColor3 = THEME.Card }) end
        end)
        b.Activated:Connect(function()
            selectedId = i
            for id, data in pairs(buttons) do
                local act = (id == selectedId)
                tween(data.btn, 0.14, {
                    BackgroundColor3 = act and THEME.Accent or THEME.Card,
                    TextColor3 = act and Color3.fromRGB(14, 14, 16) or THEME.Text,
                })
                tween(data.stroke, 0.14, { Color = act and THEME.Accent or THEME.Stroke })
            end
            onSelect(i)
        end)
    end
end

-- ============================================================
-- FEATURE LOGIC
-- ============================================================
local ORIG = {
    Fov = (workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView) or 70,
    CameraMode = player.CameraMode,
    CameraMinZoom = player.CameraMinZoomDistance,
    CameraMaxZoom = player.CameraMaxZoomDistance,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    WaterTrans = terrain.WaterTransparency,
    WaterRefl = terrain.WaterReflectance,
    WaterWaveSize = terrain.WaterWaveSize,
    WaterWaveSpeed = terrain.WaterWaveSpeed,
    FogStart = Lighting.FogStart,
    FogEnd = Lighting.FogEnd,
    Sky = Lighting:FindFirstChildOfClass("Sky"),
}
local currentFov = ORIG.Fov
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
ORIG.AtmDensity = atmosphere and atmosphere.Density or 0
ORIG.AtmHaze = atmosphere and atmosphere.Haze or 0
ORIG.AtmGlare = atmosphere and atmosphere.Glare or 0

local function setFov(value)
    currentFov = math.clamp(math.round(value), 30, 120)
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = currentFov end
end

-- SMOOTH ZOOM (OptiFine style: hold C + MouseWheel)
local zoomState = {
    active = false,
    targetFov = CFG.ZOOM_DEFAULT_FOV,
    currentFov = currentFov,
    prevMinZoom = nil,
    prevMaxZoom = nil,
}

connect(RunService.RenderStepped, function(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local goal = zoomState.active and zoomState.targetFov or currentFov
    if math.abs(zoomState.currentFov - goal) > 0.05 then
        zoomState.currentFov += (goal - zoomState.currentFov) * math.min(1, dt * 12)
        cam.FieldOfView = zoomState.currentFov
    end
end)

connect(UIS.InputChanged, function(input)
    if zoomState.active and input.UserInputType == Enum.UserInputType.MouseWheel then
        zoomState.targetFov = math.clamp(zoomState.targetFov - input.Position.Z * 5, 5, 65)
    end
end)

connect(UIS.InputEnded, function(input)
    if input.KeyCode == CFG.ZOOM_KEY and zoomState.active then
        zoomState.active = false
        if zoomState.prevMinZoom then
            player.CameraMinZoomDistance = zoomState.prevMinZoom
            player.CameraMaxZoomDistance = zoomState.prevMaxZoom
            zoomState.prevMinZoom, zoomState.prevMaxZoom = nil, nil
        end
    end
end)

-- 3RD PERSON (RECOCNANCE STYLE: always zoomed out & character visible even after rotating on R)
local switchCameraCallback
local function switchCamera()
    CFG.thirdPerson = not CFG.thirdPerson
    if CFG.thirdPerson then
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMinZoomDistance = CFG.THIRD_PERSON_DISTANCE
        player.CameraMaxZoomDistance = CFG.THIRD_PERSON_DISTANCE
    else
        player.CameraMinZoomDistance = ORIG.CameraMinZoom
        player.CameraMaxZoomDistance = ORIG.CameraMaxZoom
        player.CameraMode = ORIG.CameraMode
    end
    if switchCameraCallback then switchCameraCallback(CFG.thirdPerson) end
end

connect(RunService.RenderStepped, function()
    if not CFG.thirdPerson then return end
    if player.CameraMode ~= Enum.CameraMode.Classic then
        player.CameraMode = Enum.CameraMode.Classic
    end
    if not zoomState.active then
        player.CameraMinZoomDistance = CFG.THIRD_PERSON_DISTANCE
        player.CameraMaxZoomDistance = CFG.THIRD_PERSON_DISTANCE
    end
    local char = player.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("Decal") then
                if part.LocalTransparencyModifier ~= 0 then
                    part.LocalTransparencyModifier = 0
                end
            end
        end
    end
end)

local function setFullbright(on)
    CFG.fullbrightEnabled = on
    if on then
        Lighting.Brightness, Lighting.GlobalShadows = 2.5, false
        Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromRGB(185, 185, 195), Color3.fromRGB(185, 185, 195)
    else
        Lighting.Brightness, Lighting.GlobalShadows, Lighting.Ambient, Lighting.OutdoorAmbient = ORIG.Brightness, ORIG.GlobalShadows, ORIG.Ambient, ORIG.OutdoorAmbient
    end
end

-- SPAWN PALLET (ДОСКА)
local spawningPallet = false
local function spawnPallet()
    if spawningPallet then return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local menuToys = ReplicatedStorage:FindFirstChild("MenuToys")
    local spawnRemote = menuToys and menuToys:FindFirstChild("SpawnToyRemoteFunction")
    if not spawnRemote then return end

    spawningPallet = true
    local spawnCF = hrp.CFrame * CFrame.new(0, 2, -6)
    local rot = Vector3.new(0, 0, 0)
    task.spawn(function()
        local ok = pcall(function() spawnRemote:InvokeServer("Pallet", spawnCF, rot) end)
        if not ok then pcall(function() spawnRemote:InvokeServer("Palette", spawnCF, rot) end) end
        task.wait(0.25)
        spawningPallet = false
    end)
end

-- FIXED ESP
local espColor = COLOR_VALUES[1]
local espLoopThread = nil

local function clearAllESP()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Highlight") and obj.Name == "VisualESP" then
            obj:Destroy()
        end
    end
end

local function applyHighlight(char)
    if not CFG.espEnabled or not char then return end
    local old = char:FindFirstChild("VisualESP")
    if old then
        old.OutlineColor = espColor
        old.FillColor = espColor
        old.Adornee = char
        return
    end
    local hl = Instance.new("Highlight")
    hl.Name = "VisualESP"
    hl.Adornee = char
    hl.FillColor = espColor
    hl.FillTransparency = 0.72
    hl.OutlineColor = espColor
    hl.OutlineTransparency = 0.05
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Parent = char
end

local function setESP(on)
    CFG.espEnabled = on
    clearAllESP()
    if not on then return end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player and p.Character then
            applyHighlight(p.Character)
        end
    end

    if not espLoopThread then
        espLoopThread = task.spawn(function()
            while CFG.espEnabled do
                for _, p in ipairs(Players:GetPlayers()) do
                    if p ~= player and p.Character then
                        applyHighlight(p.Character)
                    end
                end
                task.wait(1)
            end
            espLoopThread = nil
        end)
    end
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= player then
        connect(p.CharacterAdded, function(c)
            if CFG.espEnabled then task.wait(0.2); applyHighlight(c) end
        end)
    end
end
connect(Players.PlayerAdded, function(p)
    if p ~= player then
        connect(p.CharacterAdded, function(c)
            if CFG.espEnabled then task.wait(0.2); applyHighlight(c) end
        end)
    end
end)

-- CUSTOM GRAB LINE (FIXED)
local lineNames = {
    [0] = "Оригинал", [1] = "Цепи", [2] = "Верёвка", [3] = "Лазер (Красный)",
    [4] = "Молния (Голубая)", [5] = "Неон (Жёлтый)", [6] = "Неон (Фиол.)", [7] = "Невидимая",
}
local applyLineMode
do
    local LINE_PRESETS = {
        [1] = { Texture = "rbxassetid://28308294",  Width = 0.45, TextureLength = 1.8, Color = Color3.fromRGB(205, 210, 220), LightEmission = 0.1,  Transparency = 0,    Speed = 0 },
        [2] = { Texture = "rbxassetid://160830519", Width = 0.28, TextureLength = 2.0, Color = Color3.fromRGB(190, 150, 95),  LightEmission = 0.0,  Transparency = 0,    Speed = 0 },
        [3] = { Texture = "",                         Width = 0.16, TextureLength = 1.0, Color = Color3.fromRGB(255, 45, 70),   LightEmission = 1.0,  Transparency = 0.1,  Speed = 0 },
        [4] = { Texture = "rbxassetid://446111271", Width = 0.55, TextureLength = 3.0, Color = Color3.fromRGB(0, 225, 255),   LightEmission = 1.0,  Transparency = 0,    Speed = 2.5 },
        [5] = { Texture = "",                         Width = 0.22, TextureLength = 1.0, Color = Color3.fromRGB(240, 230, 40),  LightEmission = 1.0,  Transparency = 0.15, Speed = 0 },
        [6] = { Texture = "",                         Width = 0.22, TextureLength = 1.0, Color = Color3.fromRGB(175, 75, 255),  LightEmission = 1.0,  Transparency = 0.15, Speed = 0 },
        [7] = { Hide = true },
    }
    local savedBeams = setmetatable({}, { __mode = "k" })
    local lineConn = nil
    local descConn = nil

    local function styleSingleBeam(obj, mode)
        if not obj or not obj:IsA("Beam") then return end
        if not savedBeams[obj] then
            savedBeams[obj] = {
                Enabled = obj.Enabled, Texture = obj.Texture, TextureLength = obj.TextureLength,
                TextureMode = obj.TextureMode, TextureSpeed = obj.TextureSpeed,
                Width0 = obj.Width0, Width1 = obj.Width1, Color = obj.Color,
                LightEmission = obj.LightEmission, Transparency = obj.Transparency,
                FaceCamera = obj.FaceCamera, Segments = obj.Segments,
            }
        end
        local p = LINE_PRESETS[mode]
        if not p then return end
        if p.Hide then
            obj.Enabled = false
        else
            obj.Enabled = true
            obj.FaceCamera = true
            obj.Segments = 10
            obj.Texture = p.Texture
            obj.TextureLength = p.TextureLength
            obj.TextureMode = Enum.TextureMode.Wrap
            obj.TextureSpeed = p.Speed or 0
            obj.Width0 = p.Width
            obj.Width1 = p.Width
            obj.Color = ColorSequence.new(p.Color)
            obj.LightEmission = p.LightEmission
            obj.Transparency = NumberSequence.new(p.Transparency)
        end
    end

    local function scanAndStyle(mode)
        local grabParts = workspace:FindFirstChild("GrabParts")
        if grabParts then
            for _, obj in ipairs(grabParts:GetDescendants()) do
                styleSingleBeam(obj, mode)
            end
        end
        local char = player.Character
        if char then
            for _, obj in ipairs(char:GetDescendants()) do
                styleSingleBeam(obj, mode)
            end
        end
    end

    applyLineMode = function(mode)
        CFG.lineMode = mode
        if lineConn then lineConn:Disconnect(); lineConn = nil end
        if descConn then descConn:Disconnect(); descConn = nil end
        for beam, orig in pairs(savedBeams) do
            if beam and beam.Parent then
                beam.Enabled = orig.Enabled; beam.Texture = orig.Texture; beam.TextureLength = orig.TextureLength
                beam.TextureMode = orig.TextureMode; beam.TextureSpeed = orig.TextureSpeed
                beam.Width0 = orig.Width0; beam.Width1 = orig.Width1; beam.Color = orig.Color
                beam.LightEmission = orig.LightEmission; beam.Transparency = orig.Transparency
                beam.FaceCamera = orig.FaceCamera; beam.Segments = orig.Segments
            end
        end
        table.clear(savedBeams)
        if mode == 0 then return end
        scanAndStyle(mode)
        descConn = workspace.DescendantAdded:Connect(function(obj)
            if CFG.lineMode ~= 0 and obj:IsA("Beam") then
                local gp = workspace:FindFirstChild("GrabParts")
                if (gp and obj:IsDescendantOf(gp)) or (player.Character and obj:IsDescendantOf(player.Character)) then
                    styleSingleBeam(obj, CFG.lineMode)
                end
            end
        end)
        lineConn = RunService.Heartbeat:Connect(function()
            if CFG.lineMode ~= 0 then scanAndStyle(CFG.lineMode) end
        end)
    end
end

-- ANTI-GRAB
local antiGrabConn = nil
local function setAntiGrab(on)
    CFG.ANTI_GRAB_ENABLED = on
    if antiGrabConn then antiGrabConn:Disconnect(); antiGrabConn = nil end
    if not on then return end
    antiGrabConn = RunService.Heartbeat:Connect(function()
        if not CFG.ANTI_GRAB_ENABLED then return end
        local char = player.Character; if not char then return end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        local isHeld = player:FindFirstChild("IsHeld")
        if isHeld and isHeld.Value then
            pcall(function()
                local ce = ReplicatedStorage:FindFirstChild("CharacterEvents")
                local s = ce and ce:FindFirstChild("Struggle")
                if s and s:IsA("RemoteEvent") then s:FireServer() end
            end)
            if hum then hum.PlatformStand = false; hum.Sit = false end
            if hrp then hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end
        end
    end)
end

-- WORLD EFFECTS
local waterParts, fpsBoostSaved = {}, {}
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
        terrain.WaterTransparency, terrain.WaterReflectance, terrain.WaterWaveSize, terrain.WaterWaveSpeed = ORIG.WaterTrans, ORIG.WaterRefl, ORIG.WaterWaveSize, ORIG.WaterWaveSpeed
        for obj, tr in pairs(waterParts) do if obj.Parent then obj.Transparency = tr end end
        table.clear(waterParts)
    end
end

local function setNoFog(on)
    Lighting.FogStart, Lighting.FogEnd = on and 100000 or ORIG.FogStart, on and 100001 or ORIG.FogEnd
    if atmosphere then atmosphere.Density, atmosphere.Haze, atmosphere.Glare = on and 0 or ORIG.AtmDensity, on and 0 or ORIG.AtmHaze, on and 0 or ORIG.AtmGlare end
end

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
        if not CFG.fullbrightEnabled then Lighting.GlobalShadows = ORIG.GlobalShadows end
        for obj, data in pairs(fpsBoostSaved) do
            if obj and obj.Parent then
                if data.type == "effect" then obj.Enabled = data.val
                elseif data.type == "part" then obj.Material, obj.CastShadow = data.mat, data.cast end
            end
        end
        table.clear(fpsBoostSaved)
    end
end

local skyModes = { [0] = "Оригинал", [1] = "Космос", [2] = "Луна", [3] = "Серые облака", [4] = "Свой ID" }
local customSky = nil
local function formatSkyId(raw)
    local digits = tostring(raw or ""):match("%d+")
    if digits and #digits > 0 then
        return "rbxassetid://" .. digits
    end
    return nil
end

local function applySky(id)
    local presets = {
        [1] = { Bk = "rbxassetid://159454299", Dn = "rbxassetid://159454296", Ft = "rbxassetid://159454293", Lf = "rbxassetid://159454286", Rt = "rbxassetid://159454300", Up = "rbxassetid://159454288" },
        [2] = { Bk = "rbxassetid://12064107", Dn = "rbxassetid://12064152", Ft = "rbxassetid://12064121", Lf = "rbxassetid://12063984", Rt = "rbxassetid://12064115", Up = "rbxassetid://12064131" },
        [3] = { Bk = "rbxassetid://4498828382", Dn = "rbxassetid://4498828382", Ft = "rbxassetid://4498828382", Lf = "rbxassetid://4498828382", Rt = "rbxassetid://4498828382", Up = "rbxassetid://4498828382" },
    }
    CFG.skyMode = id
    if customSky then customSky:Destroy(); customSky = nil end
    if id == 0 then
        if ORIG.Sky then ORIG.Sky.Parent = Lighting end
        return
    end
    if ORIG.Sky then ORIG.Sky.Parent = nil end
    customSky = Instance.new("Sky")
    customSky.Name = "CustomSkybox"
    if id == 4 then
        local asset = formatSkyId(CFG.customSkyId)
        if not asset then return end
        customSky.SkyboxBk, customSky.SkyboxDn, customSky.SkyboxFt = asset, asset, asset
        customSky.SkyboxLf, customSky.SkyboxRt, customSky.SkyboxUp = asset, asset, asset
    else
        local p = presets[id]
        if not p then return end
        customSky.SkyboxBk, customSky.SkyboxDn, customSky.SkyboxFt = p.Bk, p.Dn, p.Ft
        customSky.SkyboxLf, customSky.SkyboxRt, customSky.SkyboxUp = p.Lf, p.Rt, p.Up
    end
    customSky.SunTextureId, customSky.MoonTextureId, customSky.StarCount = "", "", 0
    customSky.Parent = Lighting
end

local palletNames = { [0] = "Оригинал", [1] = "Чёрная", [2] = "Неон-жёлт.", [3] = "Неон-фиол.", [4] = "Неон-красный", [5] = "Неон-голубой", [6] = "Неон-зелёный", [7] = "Золото", [8] = "Стекло" }
local applyPallet
do
    local wm = { __mode = "k" }
    local originals, styledParts = setmetatable({}, wm), setmetatable({}, wm)
    local styles = {
        [1] = { Color = Color3.fromRGB(0, 0, 0),       Material = Enum.Material.SmoothPlastic, Reflectance = 0 },
        [2] = { Color = Color3.fromRGB(240, 230, 40),  Material = Enum.Material.Neon,          Reflectance = 0 },
        [3] = { Color = Color3.fromRGB(165, 65, 255),  Material = Enum.Material.Neon,          Reflectance = 0 },
        [4] = { Color = Color3.fromRGB(255, 45, 70),   Material = Enum.Material.Neon,          Reflectance = 0 },
        [5] = { Color = Color3.fromRGB(0, 210, 255),   Material = Enum.Material.Neon,          Reflectance = 0 },
        [6] = { Color = Color3.fromRGB(65, 255, 110),  Material = Enum.Material.Neon,          Reflectance = 0 },
        [7] = { Color = Color3.fromRGB(255, 200, 65),  Material = Enum.Material.Metal,         Reflectance = 0.35 },
        [8] = { Color = Color3.fromRGB(165, 220, 255), Material = Enum.Material.Glass,         Reflectance = 0.2, Transparency = 0.45 },
    }
    local function isPalletName(n) local l = n:lower(); return l:find("palette", 1, true) ~= nil or l:find("pallet", 1, true) ~= nil end
    local function isPalletPart(item)
        if not item or not item:IsA("BasePart") then return false end
        if isPalletName(item.Name) then return true end
        local cur = item.Parent
        while cur and cur ~= workspace do if isPalletName(cur.Name) then return true end; cur = cur.Parent end
        return false
    end
    local function saveOrig(part)
        if originals[part] then return originals[part] end
        local st = { Color = part.Color, Material = part.Material, Transparency = part.Transparency, Reflectance = part.Reflectance, textures = {}, appearances = {} }
        if part:IsA("MeshPart") then st.TextureID = part.TextureID end
        for _, item in ipairs(part:GetChildren()) do
            if item:IsA("Decal") or item:IsA("Texture") then st.textures[item] = item.Transparency
            elseif item:IsA("SurfaceAppearance") then table.insert(st.appearances, item) end
        end
        originals[part] = st; return st
    end
    local function stylePart(part, mode)
        local s = styles[mode]; if not s or styledParts[part] == mode then return end
        styledParts[part] = mode; local st = saveOrig(part)
        if part:IsA("MeshPart") then part.TextureID = "" end
        for _, item in ipairs(part:GetChildren()) do
            if item:IsA("Decal") or item:IsA("Texture") then st.textures[item] = st.textures[item] or item.Transparency; item.Transparency = 1
            elseif item:IsA("SurfaceAppearance") then if not table.find(st.appearances, item) then table.insert(st.appearances, item) end; item.Parent = nil end
        end
        part.Color, part.Material, part.Reflectance, part.Transparency = s.Color, s.Material, s.Reflectance, s.Transparency or st.Transparency
    end
    applyPallet = function(newMode)
        CFG.palletMode = newMode; table.clear(styledParts)
        for part, st in pairs(originals) do
            if part.Parent then
                part.Color, part.Material, part.Transparency, part.Reflectance = st.Color, st.Material, st.Transparency, st.Reflectance
                if st.TextureID ~= nil then part.TextureID = st.TextureID end
                for t, tr in pairs(st.textures) do if t.Parent then t.Transparency = tr end end
                for _, a in ipairs(st.appearances) do a.Parent = part end
            end
        end
        if newMode == 0 then return end
        for _, item in ipairs(workspace:GetDescendants()) do if isPalletPart(item) then stylePart(item, newMode) end end
    end
    connect(workspace.DescendantAdded, function(item)
        if CFG.palletMode == 0 then return end
        if item:IsA("BasePart") and isPalletPart(item) then stylePart(item, CFG.palletMode) end
    end)
end

local prevBehavior, prevIcon, cursorCallback
local function setCursor(free)
    if CFG.cursorFree == free then return end
    CFG.cursorFree = free
    if free then prevBehavior, prevIcon = UIS.MouseBehavior, UIS.MouseIconEnabled; UIS.MouseBehavior, UIS.MouseIconEnabled = Enum.MouseBehavior.Default, true
    else UIS.MouseBehavior, UIS.MouseIconEnabled = prevBehavior or Enum.MouseBehavior.Default, prevIcon ~= false end
    if cursorCallback then cursorCallback(free) end
end
connect(player.Idled, function() if CFG.ANTI_AFK_ENABLED then pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end) end end)

-- ============================================================
-- MODULE & CATEGORY SYSTEM (WITH FIXED SLIDING INDICATOR)
-- ============================================================
local navButtons, modules = {}, {}
local refreshConfigList

local function refreshModules()
    local q = searchBox.Text:lower()
    if CFG.activeCategory == "Crosshair" and q == "" then content.Visible = false; cfgPage.Visible = false; chEditor.Visible = true; return
    elseif CFG.activeCategory == "Configs" and q == "" then content.Visible = false; chEditor.Visible = false; cfgPage.Visible = true; refreshConfigList(); return end
    chEditor.Visible = false; cfgPage.Visible = false; content.Visible = true
    for _, m in ipairs(modules) do
        m.card.Visible = ((q ~= "") or (m.category == CFG.activeCategory)) and ((q == "") or m.name:lower():find(q, 1, true))
    end
end

do
    local categories = {"Visual", "Crosshair", "World", "Player", "Binds", "Themes", "Configs", "Settings"}
    local categorySubs = {
        Visual = "Визуальные модули, линия и камера", Crosshair = "Редактор прицела в стиле Rivals",
        World = "Мир, небо, туман и оптимизация", Player = "Защита, движение, спавн и HUD",
        Binds = "Назначение горячих клавиш", Themes = "Цветовые акценты Extazy",
        Configs = "Сохранение, загрузка и автозагрузка", Settings = "Прозрачность, масштаб и сброс",
    }

    local navIndicator = Instance.new("Frame")
    navIndicator.Name = "SlidingNavIndicator"
    navIndicator.Size = UDim2.fromOffset(3, 18)
    navIndicator.Position = UDim2.fromOffset(0, 54)
    navIndicator.BackgroundColor3 = THEME.Accent
    navIndicator.BorderSizePixel = 0
    navIndicator.ZIndex = 6
    navIndicator.Parent = sidebar
    round(navIndicator, 2)

    local navPill = Instance.new("Frame")
    navPill.Name = "SlidingNavPill"
    navPill.Size = UDim2.fromOffset(34, 28)
    navPill.Position = UDim2.fromOffset(9, 49)
    navPill.BackgroundColor3 = THEME.Card
    navPill.BackgroundTransparency = 0.15
    navPill.BorderSizePixel = 0
    navPill.ZIndex = 1
    navPill.Parent = sidebar
    round(navPill, 6)
    local navPillStroke = stroke(navPill, THEME.Accent, 1, 0.35)

    local function moveIndicatorTo(catName, instant)
        local data = navButtons[catName]
        if not data then return end
        local idx = data.index
        local targetY = (idx - 1) * 38
        local indPos = UDim2.fromOffset(0, 46 + targetY + 8)
        local pillPos = UDim2.fromOffset(9, 46 + targetY + 3)
        if instant then
            navIndicator.Position = indPos
            navPill.Position = pillPos
            navIndicator.BackgroundColor3 = THEME.Accent
            navPillStroke.Color = THEME.Accent
        else
            tween(navIndicator, 0.19, { Position = indPos, BackgroundColor3 = THEME.Accent }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            tween(navPill, 0.19, { Position = pillPos }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
            tween(navPillStroke, 0.19, { Color = THEME.Accent })
        end
    end

    local function refreshNav(instant)
        tabTitle.Text = CFG.activeCategory
        tabSub.Text = categorySubs[CFG.activeCategory] or ""
        moveIndicatorTo(CFG.activeCategory, instant)
        for name, data in pairs(navButtons) do
            local isAct = (name == CFG.activeCategory)
            data.setIconColor(isAct and THEME.Accent or THEME.SubText, instant)
        end
    end
    onThemeChange(function() refreshNav(false) end)

    for idx, cat in ipairs(categories) do
        local wrap = Instance.new("Frame")
        wrap.Size = UDim2.new(1, 0, 0, 34)
        wrap.BackgroundTransparency = 1
        wrap.LayoutOrder = idx
        wrap.ZIndex = 3
        wrap.Parent = navList

        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(34, 28)
        b.Position = UDim2.new(0.5, -17, 0.5, -14)
        b.BackgroundColor3 = THEME.Card
        b.BackgroundTransparency = 1
        b.BorderSizePixel = 0
        b.Text = ""
        b.AutoButtonColor = false
        b.ZIndex = 4
        b.Parent = wrap
        round(b, 6)

        local setIconColor = buildNavIcon(b, cat, (cat == CFG.activeCategory) and THEME.Accent or THEME.SubText)

        b.MouseEnter:Connect(function()
            if CFG.activeCategory ~= cat then
                tween(b, 0.13, { BackgroundTransparency = 0.55 })
                setIconColor(THEME.Text, false)
            end
        end)
        b.MouseLeave:Connect(function()
            if CFG.activeCategory ~= cat then
                tween(b, 0.13, { BackgroundTransparency = 1 })
                setIconColor(THEME.SubText, false)
            end
        end)

        navButtons[cat] = { btn = b, index = idx, setIconColor = setIconColor }
        b.Activated:Connect(function()
            if CFG.activeCategory == cat then return end
            CFG.activeCategory = cat
            searchBox.Text = ""
            tween(b, 0.1, { BackgroundTransparency = 1 })
            refreshNav(false)
            refreshModules()
        end)
    end
    refreshNav(true)
end
searchBox:GetPropertyChangedSignal("Text"):Connect(refreshModules)

local function addModule(opts)
    local enabled = opts.defaultEnabled or false
    local card = Instance.new("TextButton")
    card.BackgroundColor3 = THEME.Section; card.BorderSizePixel = 0; card.Text = ""; card.AutoButtonColor = false; card.Parent = content
    round(card, 4); local s = stroke(card, enabled and THEME.Accent or THEME.Stroke, 1, enabled and 0.25 or 0.15)
    local box = Instance.new("Frame"); box.Size = UDim2.fromOffset(12, 12); box.Position = UDim2.new(0, 7, 0.5, -6)
    box.BackgroundColor3 = enabled and THEME.Accent or THEME.BG; box.BorderSizePixel = 0; box.Parent = card
    round(box, 2); local boxStroke = stroke(box, enabled and THEME.Accent or THEME.Stroke, 1, 0)
    local check = Instance.new("TextLabel"); check.Size = UDim2.fromScale(1, 1); check.BackgroundTransparency = 1
    check.Text = enabled and "✓" or ""; check.TextColor3 = Color3.fromRGB(14, 14, 16); check.Font = Enum.Font.GothamBlack; check.TextSize = 9; check.Parent = box
    local nameLbl = Instance.new("TextLabel"); nameLbl.Size = UDim2.new(1, opts.settings and -50 or -28, 1, 0)
    nameLbl.Position = UDim2.fromOffset(25, 0); nameLbl.BackgroundTransparency = 1; nameLbl.Text = opts.name
    nameLbl.TextColor3 = THEME.Text; nameLbl.Font = Enum.Font.Gotham; nameLbl.TextSize = 11
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left; nameLbl.TextTruncate = Enum.TextTruncate.AtEnd; nameLbl.Parent = card

    local function setState(on, skipCallback)
        enabled = on
        tween(box, 0.14, { BackgroundColor3 = on and THEME.Accent or THEME.BG })
        tween(boxStroke, 0.14, { Color = on and THEME.Accent or THEME.Stroke })
        check.Text = on and "✓" or ""
        tween(s, 0.14, { Color = on and THEME.Accent or THEME.Stroke, Transparency = on and 0.25 or 0.15 })
        if not skipCallback and opts.onToggle then opts.onToggle(on) end
    end

    card.MouseEnter:Connect(function()
        tween(card, 0.12, { BackgroundColor3 = Color3.fromRGB(23, 23, 27) })
    end)
    card.MouseLeave:Connect(function()
        tween(card, 0.12, { BackgroundColor3 = THEME.Section })
    end)

    onThemeChange(function()
        if enabled then
            tween(box, 0.18, { BackgroundColor3 = THEME.Accent })
            tween(boxStroke, 0.18, { Color = THEME.Accent })
            tween(s, 0.18, { Color = THEME.Accent })
        end
    end)

    if opts.settings then
        local gear = Instance.new("TextButton"); gear.Size = UDim2.fromOffset(20, 20); gear.Position = UDim2.new(1, -22, 0.5, -10)
        gear.BackgroundTransparency = 1; gear.Text = "›"; gear.TextColor3 = THEME.SubText; gear.Font = Enum.Font.GothamBold; gear.TextSize = 14; gear.Parent = card
        gear.MouseEnter:Connect(function() tween(gear, 0.12, { TextColor3 = THEME.Accent }) end)
        gear.MouseLeave:Connect(function() tween(gear, 0.12, { TextColor3 = THEME.SubText }) end)
        gear.Activated:Connect(function() openSettingsFor(opts.name, opts.settings) end)
        card.MouseButton2Click:Connect(function() openSettingsFor(opts.name, opts.settings) end)
    end
    card.Activated:Connect(function()
        if opts.customClick then opts.customClick()
        elseif opts.settings and not opts.onToggle then openSettingsFor(opts.name, opts.settings)
        else setState(not enabled) end
    end)
    local mod = { name = opts.name, category = opts.category, card = card, setState = setState, setDesc = function(t) nameLbl.Text = t end, getState = function() return enabled end }
    table.insert(modules, mod)
    return mod
end

-- ============================================================
-- MODULES
-- ============================================================
local M = {}
M.fov = addModule({ name = "FOV: 70", category = "Visual",
    onToggle = function(on) setFov(on and (currentFov == ORIG.Fov and 90 or currentFov) or ORIG.Fov); M.fov.setDesc("FOV: " .. tostring(currentFov)) end,
    settings = function(parent) addSettingSlider(parent, "FOV", 30, 120, currentFov, 1, function(v) setFov(v); M.fov.setDesc("FOV: " .. tostring(currentFov)); M.fov.setState(v ~= ORIG.Fov, true) end); return 28 end
})
M.pallet = addModule({ name = "Паллета: Оригинал", category = "Visual",
    onToggle = function(on) applyPallet(on and (CFG.palletMode == 0 and 1 or CFG.palletMode) or 0); M.pallet.setDesc("Паллета: " .. palletNames[CFG.palletMode]) end,
    settings = function(parent) addSettingModeList(parent, palletNames, CFG.palletMode, function(id) applyPallet(id); M.pallet.setDesc("Паллета: " .. palletNames[id]); M.pallet.setState(id ~= 0, true) end); return (#palletNames + 1) * 26 end
})
M.line = addModule({ name = "Линия: Оригинал", category = "Visual",
    onToggle = function(on) applyLineMode(on and (CFG.lineMode == 0 and 1 or CFG.lineMode) or 0); M.line.setDesc("Линия: " .. lineNames[CFG.lineMode]) end,
    settings = function(parent) addSettingModeList(parent, lineNames, CFG.lineMode, function(id) applyLineMode(id); M.line.setDesc("Линия: " .. lineNames[id]); M.line.setState(id ~= 0, true) end); return (#lineNames + 1) * 26 end
})
M.esp = addModule({ name = "ESP: " .. COLOR_NAMES[CFG.espColorId], category = "Visual",
    onToggle = function(on) setESP(on) end,
    settings = function(parent) addSettingModeList(parent, COLOR_NAMES, CFG.espColorId, function(id) CFG.espColorId = id; espColor = COLOR_VALUES[id]; M.esp.setDesc("ESP: " .. COLOR_NAMES[id]); if CFG.espEnabled then setESP(true) end end); return (#COLOR_NAMES + 1) * 26 end
})
M.fb = addModule({ name = "Fullbright", category = "Visual", onToggle = function(on) setFullbright(on) end })
M.cc = addModule({ name = "Цветокоррекция", category = "Visual",
    onToggle = function(on) colorCorrection.Enabled = on end,
    settings = function(parent)
        addSettingSlider(parent, "Saturation", -1, 2, colorCorrection.Saturation, 0.1, function(v) colorCorrection.Saturation = v; colorCorrection.Enabled = true; M.cc.setState(true, true) end)
        addSettingSlider(parent, "Contrast", -0.5, 1, colorCorrection.Contrast, 0.05, function(v) colorCorrection.Contrast = v; colorCorrection.Enabled = true; M.cc.setState(true, true) end)
        return 52
    end
})
M.cam = addModule({ name = "3-е лицо (3)", category = "Visual", onToggle = function(on) if on ~= CFG.thirdPerson then switchCamera() end end })
switchCameraCallback = function(isThird) M.cam.setState(isThird, true) end

M.water = addModule({ name = "Убрать море", category = "World", onToggle = function(on) setNoWater(on) end })
M.fog = addModule({ name = "Убрать туман", category = "World", onToggle = function(on) setNoFog(on) end })
M.fpsBoost = addModule({ name = "FPS Boost", category = "World", onToggle = function(on) setFpsBoost(on) end })
M.time = addModule({ name = string.format("Время: %.1f", Lighting.ClockTime), category = "World",
    onToggle = function(on) if not on then Lighting.ClockTime = ORIG.ClockTime; M.time.setDesc(string.format("Время: %.1f", ORIG.ClockTime)) end end,
    settings = function(parent) addSettingSlider(parent, "Time", 0, 24, Lighting.ClockTime, 0.5, function(v) Lighting.ClockTime = v; M.time.setDesc(string.format("Время: %.1f", v)); M.time.setState(true, true) end); return 28 end
})
M.sky = addModule({ name = "Небо: Оригинал", category = "World",
    onToggle = function(on) applySky(on and (CFG.skyMode == 0 and 1 or CFG.skyMode) or 0); M.sky.setDesc("Небо: " .. skyModes[CFG.skyMode]) end,
    settings = function(parent)
        addSettingModeList(parent, skyModes, CFG.skyMode, function(id)
            applySky(id)
            M.sky.setDesc("Небо: " .. skyModes[id])
            M.sky.setState(id ~= 0, true)
        end)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, 0, 0, 22)
        box.BackgroundColor3 = THEME.BG
        box.BorderSizePixel = 0
        box.PlaceholderText = "Свой Skybox ID (цифры)..."
        box.PlaceholderColor3 = THEME.SubText
        box.Text = CFG.customSkyId or ""
        box.TextColor3 = THEME.Text
        box.Font = Enum.Font.Gotham
        box.TextSize = 10
        box.ClearTextOnFocus = false
        box.Parent = parent
        round(box, 3)
        stroke(box, THEME.Stroke, 1, 0.25)
        box.FocusLost:Connect(function()
            CFG.customSkyId = box.Text:match("%d+") or ""
            box.Text = CFG.customSkyId
            if CFG.customSkyId ~= "" then
                applySky(4)
                M.sky.setDesc("Небо: " .. skyModes[4])
                M.sky.setState(true, true)
            end
        end)
        return (#skyModes + 1) * 26 + 28
    end
})

addModule({ name = "FPS / Ping HUD", category = "Player", defaultEnabled = true, onToggle = function(on) statsHud.Visible = on end })
M.cursor = addModule({ name = "Курсор (V)", category = "Player", onToggle = function(on) setCursor(on) end })
cursorCallback = function(isFree) M.cursor.setState(isFree, true) end
M.antiGrab = addModule({ name = "Anti-Grab", category = "Player", onToggle = function(on) setAntiGrab(on) end })
M.tp = addModule({ name = string.format("Телепорт (%s)", CFG.TELEPORT_KEY.Name), category = "Player",
    settings = function(parent) addSettingSlider(parent, "Duration", 0.1, 1.5, CFG.TELEPORT_DURATION, 0.05, function(v) CFG.TELEPORT_DURATION = v end); return 28 end
})
M.spawnPallet = addModule({ name = string.format("Спавн доски (%s)", CFG.PALLET_KEY.Name), category = "Player", customClick = spawnPallet })
addModule({ name = "Anti-AFK", category = "Player", onToggle = function(on) CFG.ANTI_AFK_ENABLED = on end })
M.ws = addModule({ name = "WalkSpeed: 16", category = "Player",
    onToggle = function(on) local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = on and CFG.wsValue or 16 end end,
    settings = function(parent) addSettingSlider(parent, "WalkSpeed", 16, 120, CFG.wsValue, 2, function(v) CFG.wsValue = v; M.ws.setDesc("WalkSpeed: " .. v); local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and M.ws.getState() then h.WalkSpeed = v end end); return 28 end
})
local function resetCharacter() local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h and h.Health > 0 then h.Health = 0 end end
M.reset = addModule({ name = "Ресет (T)", category = "Player", customClick = resetCharacter })

-- BINDS
local waitingForBind = nil
do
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
    registerBind("Меню", function() return CFG.MENU_KEY end, function(k) CFG.MENU_KEY = k end, updateFooter)
    registerBind("Курсор", function() return CFG.CURSOR_KEY end, function(k) CFG.CURSOR_KEY = k end, function() M.cursor.setDesc("Курсор (" .. CFG.CURSOR_KEY.Name .. ")"); updateFooter() end)
    registerBind("3-е лицо", function() return CFG.CAMERA_KEY end, function(k) CFG.CAMERA_KEY = k end, function() M.cam.setDesc("3-е лицо (" .. CFG.CAMERA_KEY.Name .. ")"); updateFooter() end)
    registerBind("Телепорт", function() return CFG.TELEPORT_KEY end, function(k) CFG.TELEPORT_KEY = k end, function() M.tp.setDesc("Телепорт (" .. CFG.TELEPORT_KEY.Name .. ")"); updateFooter() end)
    registerBind("Спавн доски", function() return CFG.PALLET_KEY end, function(k) CFG.PALLET_KEY = k end, function() M.spawnPallet.setDesc("Спавн доски (" .. CFG.PALLET_KEY.Name .. ")"); updateFooter() end)
    registerBind("Зум", function() return CFG.ZOOM_KEY end, function(k) CFG.ZOOM_KEY = k end, updateFooter)
    registerBind("Ресет", function() return CFG.RESET_KEY end, function(k) CFG.RESET_KEY = k end, function() M.reset.setDesc("Ресет (" .. CFG.RESET_KEY.Name .. ")"); updateFooter() end)
    registerBind("ESP", function() return CFG.ESP_KEY end, function(k) CFG.ESP_KEY = k end)
    registerBind("Прицел", function() return CFG.CROSSHAIR_KEY end, function(k) CFG.CROSSHAIR_KEY = k end)
    registerBind("Fullbright", function() return CFG.FULLBRIGHT_KEY end, function(k) CFG.FULLBRIGHT_KEY = k end)
end

-- THEMES
local themeMods = {}
local function applyTheme(idx)
    CFG.currentThemeIdx = idx
    local p = THEME_PRESETS[idx]
    THEME.Accent, THEME.AccentDark, THEME.AccentGlow = p.Accent, p.Dark, p.Glow
    for i, m in ipairs(themeMods) do m.setState(i == idx, true) end
    for _, fn in ipairs(themeListeners) do fn() end
end
for idx, p in ipairs(THEME_PRESETS) do
    themeMods[idx] = addModule({ name = p.Name, category = "Themes", defaultEnabled = (idx == 1), customClick = function() applyTheme(idx) end })
end

-- RESET & UNLOAD
local function resetAllFeatures()
    setFov(ORIG.Fov); M.fov.setState(false, true); M.fov.setDesc("FOV: " .. tostring(ORIG.Fov))
    if CFG.thirdPerson then switchCamera() end
    applyPallet(0); M.pallet.setState(false, true); M.pallet.setDesc("Паллета: Оригинал")
    applyLineMode(0); M.line.setState(false, true); M.line.setDesc("Линия: Оригинал")
    chState.enabled = false; syncEditorUI()
    setESP(false); M.esp.setState(false, true)
    setFullbright(false); M.fb.setState(false, true)
    colorCorrection.Enabled = false; M.cc.setState(false, true)
    setNoWater(false); M.water.setState(false, true)
    setNoFog(false); M.fog.setState(false, true)
    setFpsBoost(false); M.fpsBoost.setState(false, true)
    applySky(0); M.sky.setState(false, true); M.sky.setDesc("Небо: Оригинал")
    Lighting.ClockTime = ORIG.ClockTime; M.time.setState(false, true); M.time.setDesc(string.format("Время: %.1f", ORIG.ClockTime))
    local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed = 16 end
    M.ws.setState(false, true); CFG.ANTI_AFK_ENABLED = false
    setAntiGrab(false); M.antiGrab.setState(false, true)
end

local function unloadScript()
    resetAllFeatures(); setCursor(false)
    if CFG.thirdPerson then CFG.thirdPerson = false; player.CameraMode, player.CameraMinZoomDistance, player.CameraMaxZoomDistance = ORIG.CameraMode, ORIG.CameraMinZoom, ORIG.CameraMaxZoom end
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = ORIG.Fov end
    pcall(function() RunService:UnbindFromRenderStep("VisualMenuCursor") end)
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    if menuBlur then menuBlur:Destroy() end; if colorCorrection then colorCorrection:Destroy() end; if gui then gui:Destroy() end
end

addModule({ name = "Размытие фона", category = "Settings", onToggle = function(on)
    CFG.MENU_BLUR_ENABLED = on
    if on and holder.Visible then
        menuBlur.Enabled = true
        tween(menuBlur, 0.18, { Size = 10 })
    else
        tween(menuBlur, 0.16, { Size = 0 })
        task.delay(0.16, function() if not (CFG.MENU_BLUR_ENABLED and holder.Visible) then menuBlur.Enabled = false end end)
    end
end })
addModule({ name = "Прозрачность меню", category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Alpha", 0, 0.5, CFG.MENU_TRANSPARENCY, 0.05, function(v) CFG.MENU_TRANSPARENCY = v; holder.BackgroundTransparency, sidebar.BackgroundTransparency, topBar.BackgroundTransparency = v, v, v end); return 28
end })
addModule({ name = "Масштаб GUI", category = "Settings", settings = function(parent)
    addSettingSlider(parent, "Scale", 0.7, 1.3, CFG.UI_SCALE_MULT, 0.05, function(v) CFG.UI_SCALE_MULT = v end); return 28
end })
addModule({ name = "Позиция HUD", category = "Settings", settings = function(parent)
    addSettingModeList(parent, hudPosNames, CFG.hudPosId, function(id) setHudPosition(id) end); return (#hudPosNames + 1) * 26
end })
addModule({ name = "Сбросить всё", category = "Settings", customClick = resetAllFeatures })
addModule({ name = "Выгрузить GUI", category = "Settings", customClick = unloadScript })

-- ============================================================
-- CONFIG SERIALIZATION & FILE OPS
-- ============================================================
do
    local function serializeConfig()
        return {
            themeIdx = CFG.currentThemeIdx, fov = currentFov, palletMode = CFG.palletMode, lineMode = CFG.lineMode,
            espEnabled = CFG.espEnabled, espColorId = CFG.espColorId, fullbright = CFG.fullbrightEnabled,
            ccEnabled = colorCorrection.Enabled, ccSat = colorCorrection.Saturation, ccCon = colorCorrection.Contrast,

            -- World tab
            noWater = M.water.getState(),
            noFog = M.fog.getState(),
            fpsBoost = M.fpsBoost.getState(),
            timeEnabled = M.time.getState(),
            clockTime = Lighting.ClockTime,
            skyMode = CFG.skyMode,
            customSkyId = CFG.customSkyId,

            walkSpeed = CFG.wsValue, antiAfk = CFG.ANTI_AFK_ENABLED,
            antiGrab = CFG.ANTI_GRAB_ENABLED, hudVisible = statsHud.Visible, hudPosId = CFG.hudPosId,
            menuTrans = CFG.MENU_TRANSPARENCY, uiScale = CFG.UI_SCALE_MULT, menuBlur = CFG.MENU_BLUR_ENABLED,
            tpDuration = CFG.TELEPORT_DURATION,
            binds = {
                menu = CFG.MENU_KEY.Name, cursor = CFG.CURSOR_KEY.Name, camera = CFG.CAMERA_KEY.Name, teleport = CFG.TELEPORT_KEY.Name,
                pallet = CFG.PALLET_KEY.Name, zoom = CFG.ZOOM_KEY.Name, reset = CFG.RESET_KEY.Name, esp = CFG.ESP_KEY.Name,
                crosshair = CFG.CROSSHAIR_KEY.Name, fullbright = CFG.FULLBRIGHT_KEY.Name,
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
        if d.fov then setFov(d.fov); M.fov.setDesc("FOV: " .. tostring(currentFov)); M.fov.setState(d.fov ~= ORIG.Fov, true) end
        if d.palletMode ~= nil then applyPallet(d.palletMode); M.pallet.setDesc("Паллета: " .. palletNames[CFG.palletMode]); M.pallet.setState(d.palletMode ~= 0, true) end
        if d.lineMode ~= nil then applyLineMode(d.lineMode); M.line.setDesc("Линия: " .. lineNames[CFG.lineMode]); M.line.setState(d.lineMode ~= 0, true) end
        if d.espColorId ~= nil and COLOR_VALUES[d.espColorId] then CFG.espColorId = d.espColorId; espColor = COLOR_VALUES[CFG.espColorId]; M.esp.setDesc("ESP: " .. COLOR_NAMES[CFG.espColorId]) end
        if d.espEnabled ~= nil then setESP(d.espEnabled); M.esp.setState(d.espEnabled, true) end
        if d.fullbright ~= nil then setFullbright(d.fullbright); M.fb.setState(d.fullbright, true) end
        if d.ccSat ~= nil then colorCorrection.Saturation = d.ccSat end
        if d.ccCon ~= nil then colorCorrection.Contrast = d.ccCon end
        if d.ccEnabled ~= nil then colorCorrection.Enabled = d.ccEnabled; M.cc.setState(d.ccEnabled, true) end

        -- World tab
        if d.noWater ~= nil then setNoWater(d.noWater); M.water.setState(d.noWater, true) end
        if d.noFog ~= nil then setNoFog(d.noFog); M.fog.setState(d.noFog, true) end
        if d.fpsBoost ~= nil then setFpsBoost(d.fpsBoost); M.fpsBoost.setState(d.fpsBoost, true) end
        if d.customSkyId ~= nil then CFG.customSkyId = tostring(d.customSkyId) end
        if d.skyMode ~= nil then applySky(d.skyMode); M.sky.setDesc("Небо: " .. (skyModes[CFG.skyMode] or "Оригинал")); M.sky.setState(d.skyMode ~= 0, true) end
        if d.clockTime ~= nil then
            Lighting.ClockTime = d.clockTime
            M.time.setDesc(string.format("Время: %.1f", d.clockTime))
            if d.timeEnabled ~= nil then
                M.time.setState(d.timeEnabled, true)
            else
                M.time.setState(d.clockTime ~= ORIG.ClockTime, true)
            end
        end

        if d.walkSpeed ~= nil then CFG.wsValue = d.walkSpeed; M.ws.setDesc("WalkSpeed: " .. CFG.wsValue) end
        if d.antiAfk ~= nil then CFG.ANTI_AFK_ENABLED = d.antiAfk end
        if d.antiGrab ~= nil then setAntiGrab(d.antiGrab); M.antiGrab.setState(d.antiGrab, true) end
        if d.hudVisible ~= nil then statsHud.Visible = d.hudVisible end
        if d.hudPosId ~= nil then setHudPosition(d.hudPosId) end
        if d.menuTrans ~= nil then CFG.MENU_TRANSPARENCY = d.menuTrans; holder.BackgroundTransparency, sidebar.BackgroundTransparency, topBar.BackgroundTransparency = d.menuTrans, d.menuTrans, d.menuTrans end
        if d.uiScale ~= nil then CFG.UI_SCALE_MULT = d.uiScale end
        if d.menuBlur ~= nil then CFG.MENU_BLUR_ENABLED = d.menuBlur; menuBlur.Enabled = d.menuBlur and holder.Visible; menuBlur.Size = (d.menuBlur and holder.Visible) and 10 or 0 end
        if d.tpDuration ~= nil then CFG.TELEPORT_DURATION = d.tpDuration end
        if d.binds then
            local function k(name, fb) return (name and Enum.KeyCode[name]) or fb end
            CFG.MENU_KEY = k(d.binds.menu, CFG.MENU_KEY); CFG.CURSOR_KEY = k(d.binds.cursor, CFG.CURSOR_KEY)
            CFG.CAMERA_KEY = k(d.binds.camera, CFG.CAMERA_KEY); CFG.TELEPORT_KEY = k(d.binds.teleport, CFG.TELEPORT_KEY)
            CFG.PALLET_KEY = k(d.binds.pallet, CFG.PALLET_KEY); CFG.ZOOM_KEY = k(d.binds.zoom, CFG.ZOOM_KEY)
            CFG.RESET_KEY = k(d.binds.reset, CFG.RESET_KEY); CFG.ESP_KEY = k(d.binds.esp, CFG.ESP_KEY)
            CFG.CROSSHAIR_KEY = k(d.binds.crosshair, CFG.CROSSHAIR_KEY); CFG.FULLBRIGHT_KEY = k(d.binds.fullbright, CFG.FULLBRIGHT_KEY)
            M.spawnPallet.setDesc("Спавн доски (" .. CFG.PALLET_KEY.Name .. ")")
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
        cfgAutoBtn.Text = CFG.autoloadEnabled and "Autoload: ON" or "Autoload: OFF"
        tween(cfgAutoBtn, 0.14, {
            BackgroundColor3 = CFG.autoloadEnabled and THEME.Accent or THEME.Card,
            TextColor3 = CFG.autoloadEnabled and Color3.fromRGB(14, 14, 16) or THEME.SubText,
        })
        tween(cfgAutoStroke, 0.14, { Color = CFG.autoloadEnabled and THEME.Accent or THEME.Stroke })
    end
    local function saveAutoloadState()
        if not writefile then return end
        pcall(function()
            if CFG.autoloadEnabled and CFG.selectedConfigName ~= "" then writefile(CFG.AUTOLOAD_FILE, CFG.selectedConfigName)
            elseif delfile and isfile and isfile(CFG.AUTOLOAD_FILE) then delfile(CFG.AUTOLOAD_FILE) end
        end)
    end
    refreshConfigList = function()
        for _, ch in ipairs(cfgList:GetChildren()) do if not ch:IsA("UIListLayout") and not ch:IsA("UIPadding") then ch:Destroy() end end
        local names = {}
        if listfiles and isfolder and isfolder(CFG.CONFIG_FOLDER) then
            local ok, files = pcall(function() return listfiles(CFG.CONFIG_FOLDER) end)
            if ok and files then for _, path in ipairs(files) do local n = path:match("([^/\\]+)%.json$"); if n then table.insert(names, n) end end end
            table.sort(names)
        end
        if #names == 0 then
            local e = Instance.new("TextLabel"); e.Size = UDim2.new(1, 0, 0, 26); e.BackgroundTransparency = 1
            e.Text = "Конфигов нет — введи имя и нажми Save"; e.TextColor3 = THEME.SubText; e.Font = Enum.Font.Gotham; e.TextSize = 10; e.Parent = cfgList; return
        end
        for _, name in ipairs(names) do
            local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 28); row.BackgroundColor3 = THEME.Card; row.BorderSizePixel = 0
            row.Parent = cfgList; round(row, 4); stroke(row, (name == CFG.selectedConfigName) and THEME.Accent or THEME.Stroke, 1, 0.2)
            local lbl = Instance.new("TextLabel"); lbl.Size = UDim2.new(1, -124, 1, 0); lbl.Position = UDim2.fromOffset(8, 0); lbl.BackgroundTransparency = 1
            lbl.Text = name .. ".json"; lbl.TextColor3 = THEME.Text; lbl.Font = Enum.Font.Gotham; lbl.TextSize = 11; lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
            local lb = Instance.new("TextButton"); lb.Size = UDim2.fromOffset(50, 20); lb.Position = UDim2.new(1, -108, 0.5, -10)
            lb.BackgroundColor3 = THEME.Accent; lb.BorderSizePixel = 0; lb.Text = "Load"; lb.TextColor3 = Color3.fromRGB(14, 14, 16)
            lb.Font = Enum.Font.GothamBold; lb.TextSize = 10; lb.AutoButtonColor = false; lb.Parent = row; round(lb, 3)
            local db = Instance.new("TextButton"); db.Size = UDim2.fromOffset(48, 20); db.Position = UDim2.new(1, -54, 0.5, -10)
            db.BackgroundColor3 = Color3.fromRGB(68, 28, 34); db.BorderSizePixel = 0; db.Text = "Del"; db.TextColor3 = Color3.fromRGB(255, 165, 175)
            db.Font = Enum.Font.GothamBold; db.TextSize = 10; db.AutoButtonColor = false; db.Parent = row; round(db, 3)
            lb.Activated:Connect(function()
                if not (isfile and readfile) then return end
                local path = CFG.CONFIG_FOLDER .. "/" .. name .. ".json"
                if isfile(path) then
                    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
                    if ok and data then CFG.selectedConfigName = name; cfgInput.Text = name; applyConfigData(data); if CFG.autoloadEnabled then saveAutoloadState() end; cfgStatus.Text = "Загружен: " .. name .. ".json"; refreshConfigList() end
                end
            end)
            db.Activated:Connect(function()
                if isfile and delfile then local p = CFG.CONFIG_FOLDER .. "/" .. name .. ".json"; if isfile(p) then pcall(function() delfile(p) end) end end
                if CFG.selectedConfigName == name then CFG.selectedConfigName = "" end; cfgStatus.Text = "Удалён: " .. name .. ".json"; refreshConfigList()
            end)
        end
    end
    cfgSaveBtn.Activated:Connect(function()
        if not writefile then cfgStatus.Text = "Экзекутор не поддерживает writefile"; return end
        local safe = cfgInput.Text:gsub("[^%w_%-]", "")
        if safe == "" then cfgStatus.Text = "Введи имя (латиница/цифры)!"; return end
        local ok = pcall(function() writefile(CFG.CONFIG_FOLDER .. "/" .. safe .. ".json", HttpService:JSONEncode(serializeConfig())) end)
        if ok then CFG.selectedConfigName = safe; if CFG.autoloadEnabled then saveAutoloadState() end; cfgStatus.Text = "Сохранён: " .. safe .. ".json"; refreshConfigList() end
    end)
    cfgAutoBtn.Activated:Connect(function()
        CFG.autoloadEnabled = not CFG.autoloadEnabled; updateAutoloadBtn(); saveAutoloadState()
        cfgStatus.Text = CFG.autoloadEnabled and ("Автозагрузка: " .. (CFG.selectedConfigName ~= "" and CFG.selectedConfigName or "выбери конфиг")) or "Автозагрузка выключена"
    end)

    if isfile and readfile and isfile(CFG.AUTOLOAD_FILE) then
        local name = readfile(CFG.AUTOLOAD_FILE):gsub("%s+", "")
        local path = CFG.CONFIG_FOLDER .. "/" .. name .. ".json"
        if name ~= "" and isfile(path) then
            local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
            if ok and data then CFG.selectedConfigName = name; cfgInput.Text = name; CFG.autoloadEnabled = true; updateAutoloadBtn(); applyConfigData(data); cfgStatus.Text = "Автозагружен: " .. name .. ".json" end
        end
    end
end

-- ============================================================
-- MENU TOGGLE & INPUT
-- ============================================================
local menuToggleToken = 0
local function setMenu(open)
    CFG.menuOpen = open
    menuToggleToken += 1
    local tok = menuToggleToken
    if open then
        holder.Visible = true
        motionScale.Scale = 0.94
        tween(motionScale, 0.17, { Scale = 1 }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        if CFG.MENU_BLUR_ENABLED then
            menuBlur.Enabled = true
            tween(menuBlur, 0.18, { Size = 10 })
        end
    else
        closeSettingsPanel()
        tween(motionScale, 0.13, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        if CFG.MENU_BLUR_ENABLED then
            tween(menuBlur, 0.14, { Size = 0 })
        end
        task.delay(0.14, function()
            if menuToggleToken == tok then
                holder.Visible = false
                motionScale.Scale = 1
                if not CFG.menuOpen then menuBlur.Enabled = false end
            end
        end)
    end
    setCursor(open)
    if not open and waitingForBind then
        waitingForBind.mod.setState(false, true)
        waitingForBind.mod.setDesc(waitingForBind.label .. ": " .. waitingForBind.getKey().Name)
        waitingForBind = nil
    end
end

exitBtn.Activated:Connect(function() setMenu(false) end)
closeTopBtn.Activated:Connect(function() setMenu(false) end)

RunService:BindToRenderStep("VisualMenuCursor", Enum.RenderPriority.Camera.Value + 1, function()
    if CFG.cursorFree then UIS.MouseBehavior = Enum.MouseBehavior.Default; UIS.MouseIconEnabled = true end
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

    if input.KeyCode == CFG.MENU_KEY then setMenu(not CFG.menuOpen)
    elseif input.KeyCode == CFG.CURSOR_KEY then setCursor(not CFG.cursorFree)
    elseif input.KeyCode == CFG.CAMERA_KEY then switchCamera()
    elseif CFG.PALLET_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.PALLET_KEY then spawnPallet()
    elseif CFG.ZOOM_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.ZOOM_KEY then
        if not zoomState.active then
            zoomState.active = true
            zoomState.targetFov = CFG.ZOOM_DEFAULT_FOV
            zoomState.prevMinZoom = player.CameraMinZoomDistance
            zoomState.prevMaxZoom = player.CameraMaxZoomDistance
            local head = player.Character and player.Character:FindFirstChild("Head")
            local dist = (workspace.CurrentCamera.CFrame.Position - (head and head.Position or workspace.CurrentCamera.CFrame.Position)).Magnitude
            player.CameraMinZoomDistance = dist
            player.CameraMaxZoomDistance = dist
        end
    elseif CFG.ESP_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.ESP_KEY then M.esp.setState(not CFG.espEnabled, false)
    elseif CFG.CROSSHAIR_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.CROSSHAIR_KEY then chState.enabled = not chState.enabled; syncEditorUI()
    elseif CFG.FULLBRIGHT_KEY ~= Enum.KeyCode.Unknown and input.KeyCode == CFG.FULLBRIGHT_KEY then M.fb.setState(not CFG.fullbrightEnabled)
    elseif input.KeyCode == CFG.RESET_KEY then resetCharacter()
    elseif input.KeyCode == CFG.TELEPORT_KEY and not teleporting then
        local character = player.Character; if not character or not mouse.Target then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then return end
        teleporting = true
        local target = mouse.Hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
        local tw = TweenService:Create(root, TweenInfo.new(CFG.TELEPORT_DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { CFrame = CFrame.new(target) * root.CFrame.Rotation })
        local velConn = RunService.Heartbeat:Connect(function() if root and root.Parent then root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero end end)
        tw:Play()
        task.delay(CFG.TELEPORT_DURATION + 0.05, function()
            if velConn then velConn:Disconnect() end
            if root and root.Parent then root.Anchored = false; root.AssemblyLinearVelocity = Vector3.zero; root.AssemblyAngularVelocity = Vector3.zero end
            teleporting = false
        end)
    end
end)

connect(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = currentFov end
end)

syncEditorUI()
refreshModules()
setMenu(true)
