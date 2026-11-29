local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Window = Fluent:CreateWindow({
    Title = "My Custom Hub",
    SubTitle = "Movement v1.2",
    TabWidth = 150,
    Size = UDim2.fromOffset(550, 420),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local PlayerTab = Window:AddTab({ Title = "Player", Icon = "user" })

local targetSpeed = 16
local targetJump = 50
local keepSpeed = true
local infJumpEnabled = false
local lastJumpTime = 0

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

PlayerTab:AddSlider("SpeedSlider", {
    Title = "Walk Speed",
    Description = "Atur kecepatan jalan (16 = normal)",
    Default = 16,
    Min = 16,
    Max = 150,
    Rounding = 0,
    Callback = function(Value)
        targetSpeed = tonumber(Value) or 16
        applyAll()
    end
})

PlayerTab:AddToggle("KeepSpeedToggle", {
    Title = "Lock Speed",
    Description = "Paksa WalkSpeed tetap sesuai slider",
    Default = true,
    Callback = function(state)
        keepSpeed = state
    end
})

PlayerTab:AddSlider("JumpSlider", {
    Title = "Jump Power",
    Description = "Atur kekuatan lompat (50 = normal)",
    Default = 50,
    Min = 50,
    Max = 180,
    Rounding = 0,
    Callback = function(Value)
        targetJump = tonumber(Value) or 50
        applyAll()
    end
})

PlayerTab:AddToggle("InfJumpToggle", {
    Title = "Infinite Jump",
    Description = "Lompat berulang di udara",
    Default = false,
    Callback = function(state)
        infJumpEnabled = state
    end
})

PlayerTab:AddButton({
    Title = "Reset Default",
    Description = "Kembalikan speed ke 16 dan jump ke 50",
    Callback = function()
        targetSpeed = 16
        targetJump = 50
        applyAll()
    end
})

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

player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid")
    task.wait(0.25)
    applyAll()
end)

Window:SelectTab(1)
