local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

if playerGui:FindFirstChild("ThomHubUI") then
    playerGui.ThomHubUI:Destroy()
end

-- State
local targetSpeed = 16
local targetJump = 50
local keepSpeed = true
local infJumpEnabled = false
local noclipEnabled = false
local antiAfkEnabled = false
local lastJumpTime = 0
local savedCollisions = {}

local function getCharParts()
    local char = player.Character
    if not char then return nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    return hum, root
end

local function applyJump(hum)
    if not hum then return end
    pcall(function()
        hum.UseJumpPower = true
        hum.JumpPower = targetJump
    end)
    pcall(function()
        hum.JumpHeight = math.clamp((targetJump / 50) * 7.2, 7.2, 100)
    end)
end

local function applyAll()
    local hum = select(1, getCharParts())
    if not hum then return end
    hum.WalkSpeed = targetSpeed
    applyJump(hum)
end

local function restoreCollisions()
    for part, canCollide in pairs(savedCollisions) do
        if part and part.Parent then
            part.CanCollide = canCollide
        end
    end
    table.clear(savedCollisions)
end

-- UI Helpers (Clean Minimalist)
local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 9)
    c.Parent = parent
    return c
end

local function stroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(38, 38, 48)
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function padding(parent, top, bottom, left, right)
    local p = Instance.new("UIPadding")
    p.PaddingTop = UDim.new(0, top or 0)
    p.PaddingBottom = UDim.new(0, bottom or 0)
    p.PaddingLeft = UDim.new(0, left or 0)
    p.PaddingRight = UDim.new(0, right or 0)
    p.Parent = parent
    return p
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ThomHubUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Toast Notifikasi Minimalist
local toast = Instance.new("Frame")
toast.Size = UDim2.new(0, 270, 0, 42)
toast.Position = UDim2.new(1, -290, 1, -62)
toast.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
toast.Visible = false
toast.Parent = screenGui
corner(toast, 10)
stroke(toast, Color3.fromRGB(99, 102, 241), 1)

local toastLabel = Instance.new("TextLabel")
toastLabel.Size = UDim2.new(1, -20, 1, 0)
toastLabel.Position = UDim2.new(0, 10, 0, 0)
toastLabel.BackgroundTransparency = 1
toastLabel.TextColor3 = Color3.fromRGB(242, 242, 250)
toastLabel.Font = Enum.Font.GothamMedium
toastLabel.TextSize = 12
toastLabel.TextXAlignment = Enum.TextXAlignment.Left
toastLabel.TextTruncate = Enum.TextTruncate.AtEnd
toastLabel.Parent = toast

local function notify(msg)
    toastLabel.Text = msg
    toast.Visible = true
    task.spawn(function()
        task.wait(2.2)
        if toast and toast.Parent then
            toast.Visible = false
        end
    end)
end

-- Ukuran Window (Diperbesar sedikit)
local FULL_WIDTH = 520
local FULL_HEIGHT = 365
local MINI_SIZE = 42

local main = Instance.new("Frame")
main.Name = "MainWindow"
main.Size = UDim2.new(0, FULL_WIDTH, 0, FULL_HEIGHT)
main.Position = UDim2.new(0.5, -FULL_WIDTH / 2, 0.5, -FULL_HEIGHT / 2)
main.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
main.Active = true
main.Parent = screenGui
corner(main, 12)
stroke(main, Color3.fromRGB(38, 38, 48), 1)

-- Topbar (Draggable)
local topbar = Instance.new("Frame")
topbar.Size = UDim2.new(1, 0, 0, 42)
topbar.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
topbar.BorderSizePixel = 0
topbar.Parent = main
corner(topbar, 12)

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(0.5, 0, 1, 0)
titleLbl.Position = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "THOM HUB"
titleLbl.TextColor3 = Color3.fromRGB(246, 246, 252)
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 14
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = topbar

local verLbl = Instance.new("TextLabel")
verLbl.Size = UDim2.new(0, 48, 1, 0)
verLbl.Position = UDim2.new(0, 96, 0, 0)
verLbl.BackgroundTransparency = 1
verLbl.Text = "v0.1"
verLbl.TextColor3 = Color3.fromRGB(129, 140, 248)
verLbl.Font = Enum.Font.GothamMedium
verLbl.TextSize = 12
verLbl.TextXAlignment = Enum.TextXAlignment.Left
verLbl.Parent = topbar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.Position = UDim2.new(1, -68, 0.5, -14)
minBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 39)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(225, 225, 238)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 14
minBtn.Parent = topbar
corner(minBtn, 7)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -34, 0.5, -14)
closeBtn.BackgroundColor3 = Color3.fromRGB(44, 24, 30)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.fromRGB(248, 113, 113)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 15
closeBtn.Parent = topbar
corner(closeBtn, 7)

-- Drag Topbar
do
    local dragging = false
    local dragInput, dragStart, startPos

    topbar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    topbar.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- Sidebar Tab
local sidebar = Instance.new("Frame")
sidebar.Name = "Sidebar"
sidebar.Size = UDim2.new(0, 128, 1, -54)
sidebar.Position = UDim2.new(0, 8, 0, 46)
sidebar.BackgroundColor3 = Color3.fromRGB(19, 19, 25)
sidebar.Parent = main
corner(sidebar, 10)
stroke(sidebar, Color3.fromRGB(32, 32, 42), 1)

-- Content Area
local contentArea = Instance.new("Frame")
contentArea.Name = "ContentArea"
contentArea.Size = UDim2.new(1, -152, 1, -54)
contentArea.Position = UDim2.new(0, 144, 0, 46)
contentArea.BackgroundTransparency = 1
contentArea.Parent = main

local playerPage = Instance.new("ScrollingFrame")
playerPage.Size = UDim2.new(1, 0, 1, 0)
playerPage.BackgroundTransparency = 1
playerPage.ScrollBarThickness = 3
playerPage.CanvasSize = UDim2.new(0, 0, 0, 350)
playerPage.Parent = contentArea
padding(playerPage, 2, 4, 0, 4)

local playerList = Instance.new("UIListLayout")
playerList.Padding = UDim.new(0, 8)
playerList.Parent = playerPage

local miscPage = Instance.new("ScrollingFrame")
miscPage.Size = UDim2.new(1, 0, 1, 0)
miscPage.BackgroundTransparency = 1
miscPage.ScrollBarThickness = 3
miscPage.CanvasSize = UDim2.new(0, 0, 0, 120)
miscPage.Visible = false
miscPage.Parent = contentArea
padding(miscPage, 2, 4, 0, 4)

local miscList = Instance.new("UIListLayout")
miscList.Padding = UDim.new(0, 8)
miscList.Parent = miscPage

local function createTabBtn(text, yPos, active, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -12, 0, 35)
    btn.Position = UDim2.new(0, 6, 0, yPos)
    btn.BackgroundColor3 = active and Color3.fromRGB(99, 102, 241) or Color3.fromRGB(25, 25, 33)
    btn.Text = text
    btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(165, 165, 182)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.Parent = sidebar
    corner(btn, 8)
    btn.MouseButton1Click:Connect(function()
        onClick(btn)
    end)
    return btn
end

local playerTabBtn, miscTabBtn
playerTabBtn = createTabBtn("Player", 8, true, function()
    playerPage.Visible = true
    miscPage.Visible = false
    playerTabBtn.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
    playerTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    miscTabBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 33)
    miscTabBtn.TextColor3 = Color3.fromRGB(165, 165, 182)
end)

miscTabBtn = createTabBtn("Misc", 49, false, function()
    playerPage.Visible = false
    miscPage.Visible = true
    miscTabBtn.BackgroundColor3 = Color3.fromRGB(99, 102, 241)
    miscTabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    playerTabBtn.BackgroundColor3 = Color3.fromRGB(25, 25, 33)
    playerTabBtn.TextColor3 = Color3.fromRGB(165, 165, 182)
end)

-- Komponen Toggle
local function addToggle(parent, labelText, initial, onToggle)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 44)
    card.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    card.Parent = parent
    corner(card, 9)
    stroke(card, Color3.fromRGB(34, 34, 44), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.68, 0, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(236, 236, 245)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local state = initial
    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 48, 0, 24)
    pill.Position = UDim2.new(1, -60, 0.5, -12)
    pill.BackgroundColor3 = state and Color3.fromRGB(99, 102, 241) or Color3.fromRGB(44, 44, 56)
    pill.Text = state and "ON" or "OFF"
    pill.TextColor3 = Color3.fromRGB(255, 255, 255)
    pill.Font = Enum.Font.GothamBold
    pill.TextSize = 10
    pill.Parent = card
    corner(pill, 12)

    local function setVisual(val)
        state = val
        pill.BackgroundColor3 = state and Color3.fromRGB(99, 102, 241) or Color3.fromRGB(44, 44, 56)
        pill.Text = state and "ON" or "OFF"
    end

    pill.MouseButton1Click:Connect(function()
        setVisual(not state)
        onToggle(state)
    end)

    return setVisual
end

-- Komponen Stepper (- / Value / +)
local function addStepper(parent, labelText, minVal, maxVal, step, initial, onChange)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 46)
    card.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    card.Parent = parent
    corner(card, 9)
    stroke(card, Color3.fromRGB(34, 34, 44), 1)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.45, 0, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = labelText
    lbl.TextColor3 = Color3.fromRGB(236, 236, 245)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = card

    local val = initial
    local valLbl = Instance.new("TextLabel")
    valLbl.Size = UDim2.new(0, 44, 1, 0)
    valLbl.Position = UDim2.new(1, -108, 0, 0)
    valLbl.BackgroundTransparency = 1
    valLbl.Text = tostring(val)
    valLbl.TextColor3 = Color3.fromRGB(165, 180, 252)
    valLbl.Font = Enum.Font.GothamBold
    valLbl.TextSize = 12
    valLbl.Parent = card

    local minusBtn = Instance.new("TextButton")
    minusBtn.Size = UDim2.new(0, 28, 0, 28)
    minusBtn.Position = UDim2.new(1, -138, 0.5, -14)
    minusBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
    minusBtn.Text = "-"
    minusBtn.TextColor3 = Color3.fromRGB(240, 240, 250)
    minusBtn.Font = Enum.Font.GothamBold
    minusBtn.TextSize = 14
    minusBtn.Parent = card
    corner(minusBtn, 7)

    local plusBtn = Instance.new("TextButton")
    plusBtn.Size = UDim2.new(0, 28, 0, 28)
    plusBtn.Position = UDim2.new(1, -38, 0.5, -14)
    plusBtn.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
    plusBtn.Text = "+"
    plusBtn.TextColor3 = Color3.fromRGB(240, 240, 250)
    plusBtn.Font = Enum.Font.GothamBold
    plusBtn.TextSize = 14
    plusBtn.Parent = card
    corner(plusBtn, 7)

    local function updateVal(newV)
        val = math.clamp(newV, minVal, maxVal)
        valLbl.Text = tostring(val)
        onChange(val)
    end

    minusBtn.MouseButton1Click:Connect(function()
        updateVal(val - step)
    end)

    plusBtn.MouseButton1Click:Connect(function()
        updateVal(val + step)
    end)

    return updateVal
end

local function addActionBtn(parent, labelText, onClick)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 40)
    btn.BackgroundColor3 = Color3.fromRGB(28, 28, 37)
    btn.Text = labelText
    btn.TextColor3 = Color3.fromRGB(238, 238, 248)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.Parent = parent
    corner(btn, 9)
    stroke(btn, Color3.fromRGB(44, 44, 56), 1)
    btn.MouseButton1Click:Connect(onClick)
    return btn
end

-- Isi Tab Player
local setSpeedVisual = addStepper(playerPage, "Walk Speed", 16, 150, 8, 16, function(v)
    targetSpeed = v
    applyAll()
end)

addToggle(playerPage, "Lock Speed", true, function(v)
    keepSpeed = v
end)

local setJumpVisual = addStepper(playerPage, "Jump Power", 50, 180, 15, 50, function(v)
    targetJump = v
    applyAll()
end)

addToggle(playerPage, "Infinite Jump", false, function(v)
    infJumpEnabled = v
end)

local setNoclipVisual = addToggle(playerPage, "Noclip", false, function(v)
    noclipEnabled = v
    if not v then
        restoreCollisions()
    end
end)

addActionBtn(playerPage, "Reset Default", function()
    targetSpeed = 16
    targetJump = 50
    noclipEnabled = false
    restoreCollisions()
    setSpeedVisual(16)
    setJumpVisual(50)
    setNoclipVisual(false)
    applyAll()
    notify("Thom Hub: Pengaturan di-reset.")
end)

-- Isi Tab Misc
addToggle(miscPage, "Anti-AFK", false, function(v)
    antiAfkEnabled = v
    notify(v and "Anti-AFK aktif." or "Anti-AFK nonaktif.")
end)

addActionBtn(miscPage, "Server Hop", function()
    notify("Mencari server lain...")
    local ok, result = pcall(function()
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
            game.PlaceId
        )
        local raw = game:HttpGet(url)
        return HttpService:JSONDecode(raw)
    end)

    if ok and result and result.data then
        for _, server in ipairs(result.data) do
            if tostring(server.id) ~= tostring(game.JobId) and tonumber(server.playing) < tonumber(server.maxPlayers) then
                pcall(function()
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, player)
                end)
                return
            end
        end
    end

    pcall(function()
        TeleportService:Teleport(game.PlaceId, player)
    end)
end)

-- Minimize (sembunyikan tulisan & isi, sisakan tombol +) & LeftControl toggle
local minimized = false
local savedPos = main.Position

local function setMinimized(state)
    minimized = state
    if minimized then
        savedPos = main.Position
        titleLbl.Visible = false
        verLbl.Visible = false
        closeBtn.Visible = false
        sidebar.Visible = false
        contentArea.Visible = false
        topbar.Size = UDim2.new(1, 0, 1, 0)
        minBtn.Size = UDim2.new(1, 0, 1, 0)
        minBtn.Position = UDim2.new(0, 0, 0, 0)
        minBtn.Text = "+"
        main.Size = UDim2.new(0, MINI_SIZE, 0, MINI_SIZE)
    else
        main.Size = UDim2.new(0, FULL_WIDTH, 0, FULL_HEIGHT)
        main.Position = savedPos
        topbar.Size = UDim2.new(1, 0, 0, 42)
        minBtn.Size = UDim2.new(0, 28, 0, 28)
        minBtn.Position = UDim2.new(1, -68, 0.5, -14)
        minBtn.Text = "-"
        titleLbl.Visible = true
        verLbl.Visible = true
        closeBtn.Visible = true
        sidebar.Visible = true
        contentArea.Visible = true
        main.Visible = true
    end
end

minBtn.MouseButton1Click:Connect(function()
    setMinimized(not minimized)
end)

closeBtn.MouseButton1Click:Connect(function()
    restoreCollisions()
    screenGui:Destroy()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.LeftControl and screenGui and screenGui.Parent then
        if minimized then
            setMinimized(false)
        else
            main.Visible = not main.Visible
        end
    end
end)

-- Loops & Events
RunService.Stepped:Connect(function()
    if noclipEnabled and player.Character then
        for _, obj in ipairs(player.Character:GetDescendants()) do
            if obj:IsA("BasePart") then
                if savedCollisions[obj] == nil then
                    savedCollisions[obj] = obj.CanCollide
                end
                obj.CanCollide = false
            end
        end
    end
end)

RunService.Heartbeat:Connect(function()
    if keepSpeed then
        local hum = select(1, getCharParts())
        if hum and hum.WalkSpeed ~= targetSpeed then
            hum.WalkSpeed = targetSpeed
        end
    end
end)

UserInputService.JumpRequest:Connect(function()
    if not infJumpEnabled then return end
    local now = os.clock()
    if now - lastJumpTime < 0.15 then return end
    lastJumpTime = now

    local hum, root = getCharParts()
    if hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
    if root then
        local vel = root.AssemblyLinearVelocity
        local boostY = math.clamp(targetJump, 45, 120)
        root.AssemblyLinearVelocity = Vector3.new(vel.X, boostY, vel.Z)
    end
end)

player.Idled:Connect(function()
    if antiAfkEnabled then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

player.CharacterAdded:Connect(function(char)
    table.clear(savedCollisions)
    char:WaitForChild("Humanoid")
    task.wait(0.25)
    applyAll()
end)

notify("THOM HUB v0.1 siap dipakai.")
