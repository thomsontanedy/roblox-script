local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Thom Hub",
    Icon = 0,
    LoadingTitle = "Thom Hub",
    LoadingSubtitle = "v0.1 • Clean Minimalist",
    Theme = "Default",
    DisableRayfieldPrompts = true,
    DisableBuildWarnings = true,
    ConfigurationSaving = {
        Enabled = false
    },
    KeySystem = false
})

local PlayerTab = Window:CreateTab("Player", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)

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

-- === TAB PLAYER ===
PlayerTab:CreateSection("Movement")

PlayerTab:CreateSlider({
    Name = "Walk Speed",
    Range = {16, 150},
    Increment = 1,
    Suffix = " spd",
    CurrentValue = 16,
    Flag = "WalkSpeedSlider",
    Callback = function(Value)
        targetSpeed = tonumber(Value) or 16
        applyAll()
    end
})

PlayerTab:CreateToggle({
    Name = "Lock Speed",
    CurrentValue = true,
    Flag = "LockSpeedToggle",
    Callback = function(Value)
        keepSpeed = Value
    end
})

PlayerTab:CreateSlider({
    Name = "Jump Power",
    Range = {50, 180},
    Increment = 1,
    Suffix = " jpr",
    CurrentValue = 50,
    Flag = "JumpPowerSlider",
    Callback = function(Value)
        targetJump = tonumber(Value) or 50
        applyAll()
    end
})

PlayerTab:CreateSection("Abilities")

PlayerTab:CreateToggle({
    Name = "Infinite Jump",
    CurrentValue = false,
    Flag = "InfJumpToggle",
    Callback = function(Value)
        infJumpEnabled = Value
    end
})

PlayerTab:CreateToggle({
    Name = "Noclip",
    CurrentValue = false,
    Flag = "NoclipToggle",
    Callback = function(Value)
        noclipEnabled = Value
        if not Value then
            restoreCollisions()
        end
    end
})

PlayerTab:CreateButton({
    Name = "Reset Default",
    Callback = function()
        targetSpeed = 16
        targetJump = 50
        noclipEnabled = false
        restoreCollisions()
        applyAll()
        Rayfield:Notify({
            Title = "Thom Hub",
            Content = "Pengaturan player kembali ke default.",
            Duration = 3
        })
    end
})

-- === TAB MISC ===
MiscTab:CreateSection("Session & Utility")

MiscTab:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = false,
    Flag = "AntiAfkToggle",
    Callback = function(Value)
        antiAfkEnabled = Value
        Rayfield:Notify({
            Title = "Anti-AFK",
            Content = Value and "Anti-AFK aktif." or "Anti-AFK nonaktif.",
            Duration = 2.5
        })
    end
})

MiscTab:CreateButton({
    Name = "Server Hop",
    Callback = function()
        Rayfield:Notify({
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
