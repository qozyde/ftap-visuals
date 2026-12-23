local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local terrain = workspace.Terrain

-- CONFIG
local THIRD_PERSON_DISTANCE = 15
local MENU_KEY = Enum.KeyCode.RightShift
local CURSOR_KEY = Enum.KeyCode.V
local CAMERA_KEY = Enum.KeyCode.Three

-- COLORS
local BG = Color3.fromRGB(18, 18, 22)
local ROW = Color3.fromRGB(33, 33, 40)
local ACTIVE_BG = Color3.fromRGB(72, 32, 128)
local PURPLE = Color3.fromRGB(165, 75, 255)
local PURPLE_GLOW = Color3.fromRGB(205, 145, 255)
local WHITE = Color3.fromRGB(245, 245, 250)
local GRAY = Color3.fromRGB(130, 130, 142)

-- REMOVE OLD GUI
local oldGui = player:WaitForChild("PlayerGui"):FindFirstChild("VisualMenu")
if oldGui then oldGui:Destroy() end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "VisualMenu"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function round(obj, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = obj
end

local function stroke(obj, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or GRAY
    s.Thickness = thickness or 1.5
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

local function setGlow(btn, borderStroke, active)
    TweenService:Create(btn, TweenInfo.new(0.18), {
        BackgroundColor3 = active and ACTIVE_BG or ROW
    }):Play()
    if borderStroke then
        TweenService:Create(borderStroke, TweenInfo.new(0.18), {
            Color = active and PURPLE or Color3.fromRGB(55, 55, 65),
            Thickness = active and 1.8 or 1
        }):Play()
    end
end

local holder = Instance.new("Frame")
holder.AnchorPoint = Vector2.new(0.5, 0)
holder.Size = UDim2.fromOffset(448, 260)
holder.Position = UDim2.new(0.5, 0, 0, -320)
holder.BackgroundTransparency = 1
holder.Parent = gui

-- Scale menu on smaller screens
local scale = Instance.new("UIScale")
scale.Parent = holder

local function updateScale()
    local camera = workspace.CurrentCamera
    if camera then
        scale.Scale = math.min(1, camera.ViewportSize.X / 468)
    end
end

RunService.RenderStepped:Connect(updateScale)

local function panel(title, x)
    local p = Instance.new("Frame")
    p.Size = UDim2.fromOffset(216, 260)
    p.Position = UDim2.fromOffset(x, 0)
    p.BackgroundColor3 = BG
    p.BorderSizePixel = 0
    p.ZIndex = 1
    p.Parent = holder
    round(p, 12)
    stroke(p, GRAY, 1.5)

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, -20, 0, 32)
    header.Position = UDim2.fromOffset(10, 4)
    header.BackgroundTransparency = 1
    header.Text = "☰   " .. title
    header.TextColor3 = WHITE
    header.Font = Enum.Font.GothamBold
    header.TextSize = 15
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Parent = p

    return p
end

local function button(parent, text, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -16, 0, 34)
    b.Position = UDim2.fromOffset(8, y)
    b.BackgroundColor3 = ROW
    b.BorderSizePixel = 0
    b.Text = text
    b.TextColor3 = WHITE
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 13
    b.AutoButtonColor = false
    b.Parent = parent
    round(b, 6)
    local s = stroke(b, Color3.fromRGB(55, 55, 65), 1)
    return b, s
end

local visual = panel("Visual", 0)
local world = panel("World", 232)

-- FOV
local fovLabel, fovStroke = button(visual, "FOV: 70", 43)

local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(16, 91)
track.Size = UDim2.new(1, -32, 0, 6)
track.BackgroundColor3 = Color3.fromRGB(55, 55, 68)
track.BorderSizePixel = 0
track.Parent = visual
round(track, 8)

local fill = Instance.new("Frame")
fill.BackgroundColor3 = PURPLE
fill.BorderSizePixel = 0
fill.Parent = track
round(fill, 8)

local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(15, 15)
knob.AnchorPoint = Vector2.new(0.5, 0.5)
knob.BackgroundColor3 = WHITE
knob.BorderSizePixel = 0
knob.Parent = track
round(knob, 20)
stroke(knob, PURPLE, 1.5)

local hit = Instance.new("TextButton")
hit.Position = UDim2.fromOffset(8, 78)
hit.Size = UDim2.new(1, -16, 0, 32)
hit.BackgroundTransparency = 1
hit.Text = ""
hit.Parent = visual

local currentFov = 70

local function setFov(value)
    currentFov = math.clamp(math.round(value), 30, 120)
    local t = (currentFov - 30) / 90

    fill.Size = UDim2.fromScale(t, 1)
    knob.Position = UDim2.fromScale(t, 0.5)
    fovLabel.Text = "FOV: " .. currentFov
    setGlow(fovLabel, fovStroke, currentFov ~= 70)

    if workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = currentFov
    end
end

local function slide(x)
    if track.AbsoluteSize.X <= 0 then return end
    local t = math.clamp(
        (x - track.AbsolutePosition.X) / track.AbsoluteSize.X,
        0, 1
    )
    setFov(30 + t * 90)
end

local drag

hit.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        drag = "mouse"
        slide(input.Position.X)
    elseif input.UserInputType == Enum.UserInputType.Touch then
        drag = input
        slide(input.Position.X)
    end
end)

UIS.InputChanged:Connect(function(input)
    if (drag == "mouse"
        and input.UserInputType == Enum.UserInputType.MouseMovement)
        or input == drag then
        slide(input.Position.X)
    end
end)

UIS.InputEnded:Connect(function(input)
    if (drag == "mouse"
        and input.UserInputType == Enum.UserInputType.MouseButton1)
        or input == drag then
        drag = nil
    end
end)

setFov(70)

-- TOGGLES
local function toggle(parent, title, y, callback)
    local enabled = false
    local b, s = button(parent, "", y)

    local function refresh()
        b.Text = title .. (enabled and "   ●" or "   ○")
        b.TextColor3 = enabled and PURPLE_GLOW or WHITE
        setGlow(b, s, enabled)
    end

    refresh()

    b.Activated:Connect(function()
        enabled = not enabled
        callback(enabled)
        refresh()
    end)

    return b
end

-- WATER
local originalWater = {
    Transparency = terrain.WaterTransparency,
    Reflectance = terrain.WaterReflectance,
    WaveSize = terrain.WaterWaveSize,
    WaveSpeed = terrain.WaterWaveSpeed,
}

local waterParts = {}

local function hideWaterParts(on)
    if on then
        table.clear(waterParts)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") then
                local name = obj.Name:lower()
                if name:find("water") or name:find("ocean") or name:find("sea") then
                    waterParts[obj] = obj.Transparency
                    obj.Transparency = 1
                end
            end
        end
    else
        for obj, oldTrans in pairs(waterParts) do
            if obj.Parent then
                obj.Transparency = oldTrans
            end
        end
        table.clear(waterParts)
    end
end

toggle(world, "Убрать море", 43, function(on)
    if on then
        terrain.WaterTransparency = 1
        terrain.WaterReflectance = 0
        terrain.WaterWaveSize = 0
        terrain.WaterWaveSpeed = 0
    else
        terrain.WaterTransparency = originalWater.Transparency
        terrain.WaterReflectance = originalWater.Reflectance
        terrain.WaterWaveSize = originalWater.WaveSize
        terrain.WaterWaveSpeed = originalWater.WaveSpeed
    end

    hideWaterParts(on)
end)

-- FOG AND ATMOSPHERE
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")

if not atmosphere then
    atmosphere = Instance.new("Atmosphere")
    atmosphere.Density = 0
    atmosphere.Haze = 0
    atmosphere.Glare = 0
    atmosphere.Parent = Lighting
end

local originalFogStart = Lighting.FogStart
local originalFogEnd = Lighting.FogEnd
local originalDensity = atmosphere.Density
local originalHaze = atmosphere.Haze
local originalGlare = atmosphere.Glare
local originalColor = atmosphere.Color
local originalDecay = atmosphere.Decay

toggle(world, "Убрать туман", 85, function(on)
    Lighting.FogStart = on and 100000 or originalFogStart
    Lighting.FogEnd = on and 100001 or originalFogEnd

    atmosphere.Density = on and 0 or originalDensity
    atmosphere.Haze = on and 0 or originalHaze
    atmosphere.Glare = on and 0 or originalGlare
end)

local origClockTime = Lighting.ClockTime
local origBrightness = Lighting.Brightness
local origOutdoorAmbient = Lighting.OutdoorAmbient
local origAmbient = Lighting.Ambient
local origExposure = Lighting.ExposureCompensation

toggle(world, "Тёмное небо", 127, function(on)
    if on then
        Lighting.ClockTime = 0
        Lighting.Brightness = 0.5
        Lighting.OutdoorAmbient = Color3.fromRGB(30, 30, 40)
        Lighting.Ambient = Color3.fromRGB(20, 20, 28)
        Lighting.ExposureCompensation = -0.3

        atmosphere.Color = Color3.fromRGB(35, 35, 45)
        atmosphere.Decay = Color3.fromRGB(15, 15, 22)
    else
        Lighting.ClockTime = origClockTime
        Lighting.Brightness = origBrightness
        Lighting.OutdoorAmbient = origOutdoorAmbient
        Lighting.Ambient = origAmbient
        Lighting.ExposureCompensation = origExposure

        atmosphere.Color = originalColor
        atmosphere.Decay = originalDecay
    end
end)

-- CAMERA
local thirdPerson = false
local cameraButton, cameraStroke = button(visual, "Камера: 1 лицо", 127)

local function switchCamera()
    thirdPerson = not thirdPerson

    if thirdPerson then
        player.CameraMode = Enum.CameraMode.Classic
        player.CameraMaxZoomDistance = math.max(
            THIRD_PERSON_DISTANCE, player.CameraMaxZoomDistance
        )
        player.CameraMinZoomDistance = THIRD_PERSON_DISTANCE
        player.CameraMaxZoomDistance = THIRD_PERSON_DISTANCE
        cameraButton.Text = "Камера: 3 лицо"
        cameraButton.TextColor3 = PURPLE_GLOW
        setGlow(cameraButton, cameraStroke, true)
    else
        player.CameraMinZoomDistance = 0.5
        player.CameraMaxZoomDistance = 128
        player.CameraMode = Enum.CameraMode.LockFirstPerson
        cameraButton.Text = "Камера: 1 лицо"
        cameraButton.TextColor3 = WHITE
        setGlow(cameraButton, cameraStroke, false)
    end
end

cameraButton.Activated:Connect(switchCamera)

-- PALLET TEXTURES
local mode = 0
local originals = {}
local effects = {}
local styledParts = {}
local nextSeed = 1

local modeNames = {
    [0] = "Оригинал",
    [1] = "Чёрная",
    [2] = "Молнии"
}

local function isPalletPart(item)
    if not item or not item:IsA("BasePart") then return false end

    local name = item.Name:lower()
    if name:find("palette") or name:find("pallet") then
        return true
    end

    local current = item.Parent
    while current and current ~= workspace do
        local pName = current.Name:lower()
        if pName:find("palette") or pName:find("pallet") then
            return true
        end
        current = current.Parent
    end

    return false
end

local function saveOriginal(part)
    if originals[part] then return end

    local state = {
        Color = part.Color,
        Material = part.Material,
        textures = {},
        appearances = {}
    }

    if part:IsA("MeshPart") then
        state.TextureID = part.TextureID
    end

    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then
            state.textures[item] = item.Transparency
        elseif item:IsA("SurfaceAppearance") then
            table.insert(state.appearances, item)
        end
    end

    originals[part] = state
end

local function lightningFace(part, face, seed)
    local rng = Random.new(seed)

    local sGui = Instance.new("SurfaceGui")
    sGui.Name = "PurpleLightning"
    sGui.Face = face
    sGui.CanvasSize = Vector2.new(512, 512)
    sGui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
    sGui.LightInfluence = 0
    sGui.AlwaysOnTop = false
    sGui.Parent = part

    table.insert(effects, sGui)

    local function line(x1, y1, x2, y2, width, color, transparency)
        local dx = x2 - x1
        local dy = y2 - y1
        local length = math.sqrt(dx * dx + dy * dy)

        local segment = Instance.new("Frame")
        segment.AnchorPoint = Vector2.new(0.5, 0.5)
        segment.Position = UDim2.fromOffset(
            (x1 + x2) / 2,
            (y1 + y2) / 2
        )
        segment.Size = UDim2.fromOffset(length + 1, width)
        segment.Rotation = math.deg(math.atan2(dy, dx))
        segment.BackgroundColor3 = color
        segment.BackgroundTransparency = transparency
        segment.BorderSizePixel = 0
        segment.Parent = sGui
    end

    local function bolt(x, y, steps, direction, branching)
        for _ = 1, steps do
            local nx = x + rng:NextNumber(-35, 35)
            local ny = y + direction * rng:NextNumber(14, 32)

            line(x, y, nx, ny, 12, Color3.fromRGB(110, 0, 255), 0.65)
            line(x, y, nx, ny, 5, Color3.fromRGB(165, 65, 255), 0.1)
            line(x, y, nx, ny, 1.5, Color3.fromRGB(235, 205, 255), 0)

            if branching and rng:NextNumber() < 0.18 then
                bolt(nx, ny, 3, direction, false)
            end

            x, y = nx, ny
        end
    end

    bolt(90, -10, 24, 1, true)
    bolt(260, -10, 24, 1, true)
    bolt(430, -10, 24, 1, true)
end

local function stylePart(part, targetMode)
    if targetMode == 0 or styledParts[part] == targetMode then return end
    styledParts[part] = targetMode

    saveOriginal(part)
    local state = originals[part]

    part.Color = Color3.fromRGB(0, 0, 0)
    part.Material = Enum.Material.SmoothPlastic

    if part:IsA("MeshPart") then
        part.TextureID = ""
    end

    for _, item in ipairs(part:GetChildren()) do
        if item:IsA("Decal") or item:IsA("Texture") then
            state.textures[item] = state.textures[item] or item.Transparency
            item.Transparency = 1
        elseif item:IsA("SurfaceAppearance") then
            if not table.find(state.appearances, item) then
                table.insert(state.appearances, item)
            end
            item.Parent = nil
        end
    end

    if targetMode == 2 then
        local seed = nextSeed
        nextSeed += 1
        lightningFace(part, Enum.NormalId.Top, seed * 17)
        lightningFace(part, Enum.NormalId.Front, seed * 23)
        lightningFace(part, Enum.NormalId.Back, seed * 31)
    end
end

local function restorePallet()
    for _, effect in ipairs(effects) do
        if effect.Parent then
            effect:Destroy()
        end
    end

    table.clear(effects)
    table.clear(styledParts)

    for part, state in pairs(originals) do
        if part.Parent then
            part.Color = state.Color
            part.Material = state.Material

            if state.TextureID ~= nil then
                part.TextureID = state.TextureID
            end

            for texture, transparency in pairs(state.textures) do
                if texture.Parent then
                    texture.Transparency = transparency
                end
            end

            for _, appearance in ipairs(state.appearances) do
                appearance.Parent = part
            end
        end
    end
end

local function applyPallet(newMode)
    restorePallet()

    if newMode == 0 then return end

    for _, item in ipairs(workspace:GetDescendants()) do
        if isPalletPart(item) then
            stylePart(item, newMode)
        end
    end
end

workspace.DescendantAdded:Connect(function(item)
    if mode == 0 then return end

    task.defer(function()
        if mode == 0 or not item.Parent then return end

        if isPalletPart(item) then
            stylePart(item, mode)
        elseif (item:IsA("Decal") or item:IsA("Texture") or item:IsA("SurfaceAppearance"))
            and isPalletPart(item.Parent) then
            local part = item.Parent
            saveOriginal(part)
            local state = originals[part]

            if item:IsA("SurfaceAppearance") then
                if not table.find(state.appearances, item) then
                    table.insert(state.appearances, item)
                end
                item.Parent = nil
            else
                state.textures[item] = state.textures[item] or item.Transparency
                item.Transparency = 1
            end
        end
    end)
end)

-- PALLET DROPDOWN MENU
local dropdownOpen = false
local palletButton, palletStroke = button(visual, "Паллета: Оригинал  ▼", 168)
palletButton.ZIndex = 2

local dropdown = Instance.new("Frame")
dropdown.Position = UDim2.fromOffset(8, 206)
dropdown.Size = UDim2.new(1, -16, 0, 0)
dropdown.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
dropdown.BorderSizePixel = 0
dropdown.ClipsDescendants = true
dropdown.Visible = false
dropdown.ZIndex = 10
dropdown.Parent = visual
round(dropdown, 6)
stroke(dropdown, PURPLE, 1.2)

local dropLayout = Instance.new("UIListLayout")
dropLayout.Padding = UDim.new(0, 4)
dropLayout.SortOrder = Enum.SortOrder.LayoutOrder
dropLayout.Parent = dropdown

local dropPad = Instance.new("UIPadding")
dropPad.PaddingTop = UDim.new(0, 4)
dropPad.PaddingBottom = UDim.new(0, 4)
dropPad.PaddingLeft = UDim.new(0, 4)
dropPad.PaddingRight = UDim.new(0, 4)
dropPad.Parent = dropdown

local optionButtons = {}

local function updatePalletUI()
    local arrow = dropdownOpen and "▲" or "▼"
    palletButton.Text = "Паллета: " .. modeNames[mode] .. "  " .. arrow
    palletButton.TextColor3 = (mode ~= 0) and PURPLE_GLOW or WHITE
    setGlow(palletButton, palletStroke, mode ~= 0)

    for id, data in pairs(optionButtons) do
        local isSelected = (id == mode)
        data.btn.TextColor3 = isSelected and PURPLE_GLOW or WHITE
        setGlow(data.btn, data.stroke, isSelected)
    end
end

local function setDropdown(open)
    dropdownOpen = open
    updatePalletUI()

    if open then
        dropdown.Visible = true
        TweenService:Create(dropdown, TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -16, 0, 106)
        }):Play()
    else
        local tw = TweenService:Create(dropdown, TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
            Size = UDim2.new(1, -16, 0, 0)
        })
        tw:Play()
        tw.Completed:Connect(function()
            if not dropdownOpen then dropdown.Visible = false end
        end)
    end
end

for i = 0, 2 do
    local opt = Instance.new("TextButton")
    opt.Size = UDim2.new(1, 0, 0, 30)
    opt.BackgroundColor3 = ROW
    opt.BorderSizePixel = 0
    opt.Text = modeNames[i]
    opt.TextColor3 = WHITE
    opt.Font = Enum.Font.GothamMedium
    opt.TextSize = 12
    opt.AutoButtonColor = false
    opt.LayoutOrder = i
    opt.ZIndex = 11
    opt.Parent = dropdown
    round(opt, 5)
    local optStroke = stroke(opt, Color3.fromRGB(55, 55, 65), 1)

    optionButtons[i] = {btn = opt, stroke = optStroke}

    opt.Activated:Connect(function()
        mode = i
        applyPallet(mode)
        setDropdown(false)
    end)
end

updatePalletUI()

palletButton.Activated:Connect(function()
    setDropdown(not dropdownOpen)
end)

-- MENU ANIMATION
local menuOpen = false
local cursorFree = false
local currentTween
local previousBehavior
local previousIcon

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
end

local function setMenu(open)
    menuOpen = open

    if currentTween then
        currentTween:Cancel()
    end

    if not open then
        setCursor(false)
        setDropdown(false)
    end

    currentTween = TweenService:Create(
        holder,
        TweenInfo.new(0.35, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        {
            Position = open
                and UDim2.new(0.5, 0, 0, 20)
                or UDim2.new(0.5, 0, 0, -320)
        }
    )

    currentTween:Play()
end

RunService:BindToRenderStep(
    "VisualMenuCursor",
    Enum.RenderPriority.Camera.Value + 1,
    function()
        if cursorFree then
            UIS.MouseBehavior = Enum.MouseBehavior.Default
            UIS.MouseIconEnabled = true
        end
    end
)

-- HELP
local hint = Instance.new("TextLabel")
hint.Position = UDim2.fromOffset(8, 208)
hint.Size = UDim2.new(1, -16, 0, 44)
hint.BackgroundTransparency = 1
hint.Text = "3 — камера\nV — курсор"
hint.TextColor3 = GRAY
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.ZIndex = 1
hint.Parent = visual

local worldHint = Instance.new("TextLabel")
worldHint.Position = UDim2.fromOffset(8, 208)
worldHint.Size = UDim2.new(1, -16, 0, 44)
worldHint.BackgroundTransparency = 1
worldHint.Text = "Right Shift — меню\nZ — телепорт"
worldHint.TextColor3 = GRAY
worldHint.Font = Enum.Font.Gotham
worldHint.TextSize = 12
worldHint.Parent = world

-- KEYBINDS & TELEPORT
local teleporting = false
local DURATION = 0.4

UIS.InputBegan:Connect(function(input, processed)
    if processed or UIS:GetFocusedTextBox() then return end

    if input.KeyCode == MENU_KEY then
        setMenu(not menuOpen)

    elseif input.KeyCode == CURSOR_KEY then
        setCursor(not cursorFree)

    elseif input.KeyCode == CAMERA_KEY then
        switchCamera()

    elseif input.KeyCode == Enum.KeyCode.Z and not teleporting then
        local character = player.Character
        if not character or not mouse.Target then return end

        local root = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then return end

        teleporting = true

        local target = mouse.Hit.Position + Vector3.new(
            0, humanoid.HipHeight + root.Size.Y / 2, 0
        )

        local rotation = root.CFrame.Rotation
        local wasAnchored = root.Anchored
        root.Anchored = true

        local tween = TweenService:Create(
            root,
            TweenInfo.new(DURATION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
            {CFrame = CFrame.new(target) * rotation}
        )

        tween:Play()
        tween.Completed:Wait()

        if root.Parent then
            root.Anchored = wasAnchored
            root.AssemblyLinearVelocity = Vector3.zero
        end

        teleporting = false
    end
end)

-- Reapply FOV after camera replacement
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    if workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = currentFov
    end
end)

-- Open menu on startup
setMenu(true)
