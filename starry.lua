local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CAS = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer

-- ===== IMAGE SETTINGS (optional) =====
local IMAGE_ASSET = ""
local IMAGE_URL = ""
-- =====================================

-- ===== THEME: purple / black / white =====
local BLACK     = Color3.fromRGB(8, 6, 16)
local DARK      = Color3.fromRGB(24, 14, 48)
local CARD      = Color3.fromRGB(32, 20, 62)
local OFF       = Color3.fromRGB(60, 55, 80)
local PURPLE    = Color3.fromRGB(124, 58, 237)
local PURPLE_LT = Color3.fromRGB(167, 120, 255)
local WHITE     = Color3.new(1, 1, 1)
-- GUI size
local W, H = 330, 300
-- ==========================================

-- ===== Settings state =====
local S = {
    aim = false, aimPart = "HumanoidRootPart", fov = 150, smooth = 4, showFov = true,
    teamCheck = true, deadCheck = true, wallCheck = true,
    esp = false, tracers = false,
    espColor = PURPLE_LT, tracerColor = WHITE,
    hover = false, hoverHeight = 10,
}

local parent = (gethui and gethui()) or game:GetService("CoreGui")
if not pcall(function() return parent.Name end) then
    parent = player:WaitForChild("PlayerGui")
end
if parent:FindFirstChild("TestGUI") then parent.TestGUI:Destroy() end

if IMAGE_ASSET == "" and IMAGE_URL ~= "" and writefile and (getcustomasset or getsynasset) then
    pcall(function()
        writefile("tapeface.png", game:HttpGet(IMAGE_URL))
        IMAGE_ASSET = (getcustomasset or getsynasset)("tapeface.png")
    end)
end

local function tween(obj, time, props, style, dir)
    local t = TweenService:Create(obj, TweenInfo.new(
        time,
        style or Enum.EasingStyle.Quad,
        dir or Enum.EasingDirection.Out
    ), props)
    t:Play()
    return t
end

local function corner(obj, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = obj
    return c
end

local function stroke(obj, color, thick, transp)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thick
    s.Transparency = transp or 0
    s.Parent = obj
    return s
end

local gui = Instance.new("ScreenGui")
gui.Name = "TestGUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = parent

-- ===== Drag helper =====
local dragId = 0
local function makeDraggable(handle, target, onTap, onDown, onUp)
    dragId += 1
    local actionName = "TestGUI_Sink_" .. dragId
    local dragging, moved = false, false
    local dragStart, startPos, lastPos, activeInput
    local lastActivity = 0

    local function v2(input)
        return Vector2.new(input.Position.X, input.Position.Y)
    end

    local function stop()
        dragging = false
        activeInput = nil
        CAS:UnbindAction(actionName)
    end

    local function finish()
        if not dragging then return end
        local wasTap = not moved
        stop()
        if onUp then onUp() end
        if wasTap and onTap then onTap() end
    end

    local function isMine(input)
        if input == activeInput then return true end
        if input.UserInputType == Enum.UserInputType.Touch and lastPos then
            return (v2(input) - lastPos).Magnitude < 70
        end
        return false
    end

    handle.InputBegan:Connect(function(input)
        local t = input.UserInputType
        if t ~= Enum.UserInputType.Touch and t ~= Enum.UserInputType.MouseButton1 then return end

        if dragging then
            if os.clock() - lastActivity < 1.5 then return end
            stop()
        end

        dragging, moved = true, false
        activeInput = input
        dragStart = v2(input)
        lastPos = dragStart
        startPos = target.Position
        lastActivity = os.clock()
        if onDown then onDown() end

        CAS:BindActionAtPriority(actionName, function()
            return Enum.ContextActionResult.Sink
        end, false, Enum.ContextActionPriority.High.Value,
            Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1)

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End and input == activeInput then
                finish()
            end
        end)
    end)

    UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.Touch then
            if not isMine(input) then return end
        elseif t ~= Enum.UserInputType.MouseMovement then
            return
        end

        local p = v2(input)
        lastPos = p
        lastActivity = os.clock()
        local delta = p - dragStart
        if delta.Magnitude > 6 then moved = true end
        if moved or not onTap then
            target.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if not dragging then return end
        local t = input.UserInputType
        if t == Enum.UserInputType.Touch then
            if isMine(input) then finish() end
        elseif t == Enum.UserInputType.MouseButton1 then
            finish()
        end
    end)

    gui.Destroying:Connect(stop)
end

-- ===== Overlay (tracers + FOV circle; created first so it sits under the GUI) =====
local overlay = Instance.new("Frame")
overlay.Name = "Overlay"
overlay.Size = UDim2.new(1, 0, 1, 0)
overlay.BackgroundTransparency = 1
overlay.BorderSizePixel = 0
overlay.Parent = gui

local fovCircle = Instance.new("Frame")
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.Size = UDim2.fromOffset(S.fov * 2, S.fov * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false
fovCircle.Parent = overlay
corner(fovCircle, 999)
stroke(fovCircle, WHITE, 1.5, 0.4)

local espFolder = Instance.new("Folder")
espFolder.Name = "ESP"
espFolder.Parent = gui

-- ===== Main frame =====
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, W, 0, H)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundColor3 = WHITE
frame.BorderSizePixel = 0
frame.Active = true
frame.ClipsDescendants = true
frame.Visible = false
frame.Parent = gui
corner(frame, 10)

local bg = Instance.new("UIGradient", frame)
bg.Color = ColorSequence.new(BLACK, DARK)
bg.Rotation = 90

local frameStroke = stroke(frame, PURPLE_LT, 1.5, 0.3)

local frameScale = Instance.new("UIScale", frame)
frameScale.Scale = 0

-- ===== Starry background =====
local starHolder = Instance.new("Frame")
starHolder.Size = UDim2.new(1, 0, 1, 0)
starHolder.BackgroundTransparency = 1
starHolder.ClipsDescendants = true
starHolder.ZIndex = 1
starHolder.Parent = frame

local rng = Random.new()
local starColors = { WHITE, Color3.fromRGB(220, 200, 255), PURPLE_LT }

for i = 1, 36 do
    local size = rng:NextInteger(2, 4)
    local star = Instance.new("Frame")
    star.Size = UDim2.new(0, size, 0, size)
    star.Position = UDim2.new(rng:NextNumber(), 0, rng:NextNumber(), 0)
    star.BackgroundColor3 = starColors[rng:NextInteger(1, #starColors)]
    star.BackgroundTransparency = rng:NextNumber(0.1, 0.5)
    star.BorderSizePixel = 0
    star.Parent = starHolder
    corner(star, 999)

    TweenService:Create(star, TweenInfo.new(
        rng:NextNumber(0.8, 2.2), Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut, -1, true, rng:NextNumber(0, 1.5)
    ), {BackgroundTransparency = 0.95}):Play()

    TweenService:Create(star, TweenInfo.new(
        rng:NextNumber(3, 6), Enum.EasingStyle.Sine,
        Enum.EasingDirection.InOut, -1, true
    ), {Position = star.Position + UDim2.new(0, rng:NextInteger(-6, 6), 0, rng:NextInteger(4, 10))}):Play()
end

-- ===== Title =====
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 36)
title.BackgroundColor3 = DARK
title.BackgroundTransparency = 0.2
title.BorderSizePixel = 0
title.Active = true
title.Text = "  Starry GUI"
title.TextColor3 = WHITE
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 2
title.Parent = frame
corner(title, 10)

-- ===== Tabs + pages =====
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -16, 0, 26)
tabBar.Position = UDim2.new(0, 8, 0, 40)
tabBar.BackgroundTransparency = 1
tabBar.ZIndex = 2
tabBar.Parent = frame
local tabLayout = Instance.new("UIListLayout", tabBar)
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 6)

local pages, tabButtons = {}, {}

local function selectTab(name)
    for n, p in pairs(pages) do p.Visible = (n == name) end
    for n, b in pairs(tabButtons) do
        tween(b, 0.15, {BackgroundColor3 = (n == name) and PURPLE or CARD})
    end
end

local function makePage(name)
    local p = Instance.new("ScrollingFrame")
    p.Size = UDim2.new(1, 0, 1, -72)
    p.Position = UDim2.new(0, 0, 0, 72)
    p.BackgroundTransparency = 1
    p.BorderSizePixel = 0
    p.ScrollBarThickness = 3
    p.ScrollBarImageColor3 = PURPLE_LT
    p.CanvasSize = UDim2.new(0, 0, 0, 0)
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.ScrollingDirection = Enum.ScrollingDirection.Y
    p.ZIndex = 2
    p.Visible = false
    p.Parent = frame

    local l = Instance.new("UIListLayout", p)
    l.Padding = UDim.new(0, 6)
    l.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local pad = Instance.new("UIPadding", p)
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 10)

    local tb = Instance.new("TextButton")
    tb.Size = UDim2.new(1/4, -5, 1, 0)
    tb.BackgroundColor3 = CARD
    tb.Text = name
    tb.TextColor3 = WHITE
    tb.Font = Enum.Font.GothamBold
    tb.TextSize = 12
    tb.BorderSizePixel = 0
    tb.AutoButtonColor = false
    tb.ZIndex = 3
    tb.Parent = tabBar
    corner(tb, 8)
    tb.MouseButton1Click:Connect(function() selectTab(name) end)

    pages[name] = p
    tabButtons[name] = tb
    return p
end

-- ===== UI components =====
local function makeButton(page, text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.94, 0, 0, 36)
    b.BackgroundColor3 = PURPLE
    b.Text = text
    b.TextColor3 = WHITE
    b.Font = Enum.Font.Gotham
    b.TextSize = 14
    b.BorderSizePixel = 0
    b.AutoButtonColor = false
    b.ZIndex = 3
    b.Parent = page
    corner(b, 8)
    stroke(b, PURPLE_LT, 1, 0.5)

    local s = Instance.new("UIScale", b)
    b.MouseButton1Down:Connect(function()
        tween(s, 0.08, {Scale = 0.95})
        tween(b, 0.08, {BackgroundColor3 = PURPLE_LT})
    end)
    local function release()
        tween(s, 0.15, {Scale = 1}, Enum.EasingStyle.Back)
        tween(b, 0.15, {BackgroundColor3 = PURPLE})
    end
    b.MouseButton1Up:Connect(release)
    b.MouseLeave:Connect(release)
    b.MouseButton1Click:Connect(function() callback(b) end)
    return b
end

local function makeLabel(page, text)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0.94, 0, 0, 18)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = PURPLE_LT
    l.Font = Enum.Font.GothamBold
    l.TextSize = 12
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.ZIndex = 3
    l.Parent = page
    return l
end

local function makeCard(page, height)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(0.94, 0, 0, height)
    f.BackgroundColor3 = CARD
    f.BackgroundTransparency = 0.1
    f.BorderSizePixel = 0
    f.ZIndex = 3
    f.Parent = page
    corner(f, 8)
    stroke(f, PURPLE_LT, 1, 0.6)
    return f
end

local function cardText(card, text, widthOffset)
    local lbl = Instance.new("TextLabel")
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.Size = UDim2.new(1, widthOffset, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = WHITE
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 14
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.ZIndex = 4
    lbl.Parent = card
    return lbl
end

local function makeToggle(page, text, default, callback)
    local card = makeCard(page, 36)
    cardText(card, text, -70)

    local hit = Instance.new("TextButton")
    hit.Size = UDim2.new(1, 0, 1, 0)
    hit.BackgroundTransparency = 1
    hit.Text = ""
    hit.ZIndex = 6
    hit.Parent = card

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 38, 0, 20)
    pill.AnchorPoint = Vector2.new(1, 0.5)
    pill.Position = UDim2.new(1, -10, 0.5, 0)
    pill.BorderSizePixel = 0
    pill.ZIndex = 4
    pill.Parent = card
    corner(pill, 999)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.AnchorPoint = Vector2.new(0, 0.5)
    knob.BackgroundColor3 = WHITE
    knob.BorderSizePixel = 0
    knob.ZIndex = 5
    knob.Parent = pill
    corner(knob, 999)

    local state = default
    local function render(anim)
        local pc = state and PURPLE or OFF
        local kp = state and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
        if anim then
            tween(pill, 0.15, {BackgroundColor3 = pc})
            tween(knob, 0.15, {Position = kp}, Enum.EasingStyle.Back)
        else
            pill.BackgroundColor3 = pc
            knob.Position = kp
        end
    end
    render(false)
    callback(state)

    hit.MouseButton1Click:Connect(function()
        state = not state
        render(true)
        callback(state)
    end)

    -- lets other code (like the quick AIM button) flip this switch
    return function(v)
        state = v
        render(true)
        callback(v)
    end
end

local function makeStepper(page, text, min, max, step, default, callback)
    local card = makeCard(page, 36)
    local lbl = cardText(card, text .. ": " .. default, -96)
    local value = default

    local function stepBtn(txt, xOff, delta)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 28, 0, 24)
        b.AnchorPoint = Vector2.new(1, 0.5)
        b.Position = UDim2.new(1, xOff, 0.5, 0)
        b.BackgroundColor3 = PURPLE
        b.Text = txt
        b.TextColor3 = WHITE
        b.Font = Enum.Font.GothamBold
        b.TextSize = 16
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.ZIndex = 5
        b.Parent = card
        corner(b, 6)
        b.MouseButton1Click:Connect(function()
            value = math.clamp(value + delta, min, max)
            lbl.Text = text .. ": " .. value
            callback(value)
        end)
    end
    stepBtn("-", -42, -step)
    stepBtn("+", -8, step)
    callback(value)
end

local swatchColors = {
    PURPLE_LT, WHITE,
    Color3.fromRGB(255, 60, 90), Color3.fromRGB(60, 255, 130),
    Color3.fromRGB(70, 170, 255), Color3.fromRGB(255, 230, 60),
    Color3.fromRGB(0, 240, 240), Color3.fromRGB(255, 110, 210),
}

local function makeColorRow(page, text, default, callback)
    local card = makeCard(page, 62)
    local lbl = cardText(card, text, -24)
    lbl.Size = UDim2.new(1, -24, 0, 22)
    lbl.Position = UDim2.new(0, 12, 0, 4)

    local row = Instance.new("Frame")
    row.Position = UDim2.new(0, 12, 0, 30)
    row.Size = UDim2.new(1, -24, 0, 26)
    row.BackgroundTransparency = 1
    row.ZIndex = 4
    row.Parent = card
    local rl = Instance.new("UIListLayout", row)
    rl.FillDirection = Enum.FillDirection.Horizontal
    rl.Padding = UDim.new(0, 8)

    local strokes = {}
    for i, col in ipairs(swatchColors) do
        local sw = Instance.new("TextButton")
        sw.Size = UDim2.new(0, 24, 0, 24)
        sw.BackgroundColor3 = col
        sw.Text = ""
        sw.BorderSizePixel = 0
        sw.AutoButtonColor = false
        sw.ZIndex = 5
        sw.Parent = row
        corner(sw, 999)
        local st = stroke(sw, WHITE, 2, col == default and 0 or 1)
        strokes[i] = st
        sw.MouseButton1Click:Connect(function()
            for j, s2 in ipairs(strokes) do s2.Transparency = (j == i) and 0 or 1 end
            callback(col)
        end)
    end
end

-- ===== Check helpers =====
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
pcall(function() rayParams.RespectCanCollide = true end)

local function isVisible(part, char)
    local cam = workspace.CurrentCamera
    rayParams.FilterDescendantsInstances = { player.Character, cam }
    local origin = cam.CFrame.Position
    local result = workspace:Raycast(origin, part.Position - origin, rayParams)
    if not result then return true end
    return result.Instance:IsDescendantOf(char)
end

local function isEnemy(plr)
    if not S.teamCheck then return true end
    if player.Team and plr.Team and plr.Team == player.Team then return false end
    return true
end

-- returns the character if this player passes the team + dead checks
local function validTarget(plr)
    if plr == player then return nil end
    local char = plr.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    if S.deadCheck and hum.Health <= 0 then return nil end
    if not isEnemy(plr) then return nil end
    return char
end

local function getPart(char, name)
    if name == "Torso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    end
    return char:FindFirstChild(name)
end

-- ===== MAIN PAGE =====
local mainPage = makePage("Main")
makeLabel(mainPage, "  CHECKS (wall check = Aim only)")
makeToggle(mainPage, "Team check", S.teamCheck, function(v) S.teamCheck = v end)
makeToggle(mainPage, "Dead player check", S.deadCheck, function(v) S.deadCheck = v end)
makeToggle(mainPage, "Wall check", S.wallCheck, function(v) S.wallCheck = v end)
makeLabel(mainPage, "  PLAYER")
makeButton(mainPage, "Speed: Normal", function(b)
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    if hum.WalkSpeed == 16 then
        hum.WalkSpeed = 40
        b.Text = "Speed: Fast"
    else
        hum.WalkSpeed = 16
        b.Text = "Speed: Normal"
    end
end)
makeButton(mainPage, "Jump Power: Normal", function(b)
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    hum.UseJumpPower = true
    if hum.JumpPower == 50 then
        hum.JumpPower = 100
        b.Text = "Jump Power: High"
    else
        hum.JumpPower = 50
        b.Text = "Jump Power: Normal"
    end
end)
makeButton(mainPage, "Print Hello", function() print("Hello from the GUI!") end)

-- ===== AIM PAGE =====
local aimPage = makePage("Aim")
makeLabel(aimPage, "  CAMERA LOCK")

local updateQuick = function() end -- replaced further down by the quick button
local setAim = makeToggle(aimPage, "Camera lock", S.aim, function(v)
    S.aim = v
    updateQuick()
end)

local aimParts = { "HumanoidRootPart", "Head", "Torso" }
local aimIndex = 1
makeButton(aimPage, "Target: HumanoidRootPart", function(b)
    aimIndex = aimIndex % #aimParts + 1
    S.aimPart = aimParts[aimIndex]
    b.Text = "Target: " .. S.aimPart
end)

makeStepper(aimPage, "FOV", 50, 500, 25, S.fov, function(v) S.fov = v end)
makeStepper(aimPage, "Smoothness", 1, 10, 1, S.smooth, function(v) S.smooth = v end)
makeToggle(aimPage, "Show FOV circle", S.showFov, function(v) S.showFov = v end)
local lockLabel = makeLabel(aimPage, "  Locked: none")

-- ===== ESP PAGE =====
local espPage = makePage("ESP")
makeLabel(espPage, "  BODY ESP")
makeToggle(espPage, "Highlight body parts", S.esp, function(v) S.esp = v end)
makeColorRow(espPage, "Body color", S.espColor, function(c) S.espColor = c end)
makeLabel(espPage, "  TRACERS")
makeToggle(espPage, "Line tracers", S.tracers, function(v) S.tracers = v end)
makeColorRow(espPage, "Tracer color", S.tracerColor, function(c) S.tracerColor = c end)

-- ===== HOVER PAGE =====
local hoverPage = makePage("Hover")
makeLabel(hoverPage, "  
