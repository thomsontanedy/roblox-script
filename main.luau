local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer

local Window = Fluent:CreateWindow({
    Title = "Thom Hub",
    SubTitle = "v0.1",
    TabWidth = 150,
    Size = UDim2.fromOffset(550, 420),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Player = Window:AddTab({ Title = "Player", Icon = "user" }),
    Misc = Window:AddTab({ Title = "Misc", Icon = "settings" })
}

-- State Player & Misc
local targetSpeed = 16
local targetJump = 50
local keepSpeed = true
local infJumpEnabled = false
local noclipEnabled = false
local antiAfkEnabled = true -- Auto nyala sejak awal
local lastJumpTime = 0
local savedCollisions = {}

local function triggerAntiAfk()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end

local function getCharParts()
    local char = player.Character
    if not char then return nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    return hum, root
end

local function setWalkSpeedSafe(hum, speed)
    if not hum or not hum.Parent then return end
    local numSpeed = tonumber(speed)
    if not numSpeed then return end

    pcall(function()
        hum.WalkSpeed = numSpeed
    end)
end

local function applyWalkSpeed(speedValue)
    local numSpeed = tonumber(speedValue)
    if not numSpeed then return end
    targetSpeed = numSpeed

    local hum = select(1, getCharParts())
    setWalkSpeedSafe(hum, targetSpeed)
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
    setWalkSpeedSafe(hum, targetSpeed)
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

-- === TAB PLAYER ===
local SpeedSlider = Tabs.Player:AddSlider("SpeedSlider", {
    Title = "Walk Speed",
    Description = "Atur kecepatan jalan (16 = normal)",
    Default = 16,
    Min = 16,
    Max = 150,
    Rounding = 0,
    Callback = function(Value)
        applyWalkSpeed(Value)
    end
})

if SpeedSlider and SpeedSlider.OnChanged then
    SpeedSlider:OnChanged(function(Value)
        applyWalkSpeed(Value)
    end)
end

Tabs.Player:AddToggle("KeepSpeedToggle", {
    Title = "Lock Speed",
    Description = "Paksa WalkSpeed tetap sesuai slider",
    Default = true,
    Callback = function(state)
        keepSpeed = state
    end
})

Tabs.Player:AddSlider("JumpSlider", {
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

Tabs.Player:AddToggle("InfJumpToggle", {
    Title = "Infinite Jump",
    Description = "Lompat berulang di udara",
    Default = false,
    Callback = function(state)
        infJumpEnabled = state
    end
})

Tabs.Player:AddToggle("NoclipToggle", {
    Title = "Noclip",
    Description = "Tembus tembok dan objek di sekitar",
    Default = false,
    Callback = function(state)
        noclipEnabled = state
        if not state then
            restoreCollisions()
        end
    end
})

Tabs.Player:AddButton({
    Title = "Reset Default",
    Description = "Kembalikan speed ke 16, jump ke 50, dan matikan noclip",
    Callback = function()
        targetSpeed = 16
        targetJump = 50
        noclipEnabled = false
        restoreCollisions()
        if SpeedSlider and SpeedSlider.SetValue then
            pcall(function()
                SpeedSlider:SetValue(16)
            end)
        end
        applyAll()
        Fluent:Notify({
            Title = "Thom Hub",
            Content = "Pengaturan player dikembalikan ke default.",
            Duration = 3
        })
    end
})

-- === TAB MISC ===
Tabs.Misc:AddToggle("AntiAfkToggle", {
    Title = "Anti-AFK",
    Description = "Otomatis aktif saat script jalan",
    Default = true,
    Callback = function(state)
        antiAfkEnabled = state
        Fluent:Notify({
            Title = "Anti-AFK",
            Content = state and "Anti-AFK aktif." or "Anti-AFK nonaktif.",
            Duration = 2.5
        })
    end
})

Tabs.Misc:AddButton({
    Title = "Server Hop",
    Description = "Pindah ke server publik lain di game ini",
    Callback = function()
        Fluent:Notify({
            Title = "Server Hop",
            Content = "Mencari server lain...",
            Duration = 3
        })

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
    end
})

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
    if not keepSpeed then return end
    local hum = select(1, getCharParts())
    if hum and hum.Parent then
        local ok, currentSpeed = pcall(function()
            return hum.WalkSpeed
        end)
        if ok and currentSpeed ~= targetSpeed then
            setWalkSpeedSafe(hum, targetSpeed)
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
        triggerAntiAfk()
    end
end)

task.spawn(function()
    task.wait(0.5)
    if antiAfkEnabled then
        triggerAntiAfk()
    end
end)

player.CharacterAdded:Connect(function(char)
    table.clear(savedCollisions)
    char:WaitForChild("Humanoid")
    task.wait(0.25)
    applyAll()
end)

Window:SelectTab(1)
