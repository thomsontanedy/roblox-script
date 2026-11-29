local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer

local Window = Fluent:CreateWindow({
    Title = "My Custom Hub",
    SubTitle = "Movement Gacor v1.1",
    TabWidth = 150,
    Size = UDim2.fromOffset(550, 420),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local PlayerTab = Window:AddTab({ Title = "Player", Icon = "user" })

-- State / konfigurasi gerakan
local targetSpeed = 16
local targetJump = 50
local keepSpeed = true
local infJumpEnabled = false

local function getHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function applyMovement()
    local hum = getHumanoid()
    if not hum then return end

    hum.WalkSpeed = targetSpeed

    if hum.UseJumpPower then
        hum.JumpPower = targetJump
    else
        -- Konversi kira-kira jika game memakai JumpHeight
        local ratio = targetJump / 50
        hum.JumpHeight = 7.2 * ratio
    end
end

-- Slider WalkSpeed
PlayerTab:AddSlider("SpeedSlider", {
    Title = "Walk Speed",
    Description = "Atur kecepatan jalan (16 = normal)",
    Default = 16,
    Min = 16,
    Max = 150,
    Rounding = 0,
    Callback = function(Value)
        targetSpeed = Value
        applyMovement()
    end
})

-- Toggle Lock / Keep Speed
PlayerTab:AddToggle("KeepSpeedToggle", {
    Title = "Lock Speed",
    Description = "Cegah game mereset WalkSpeed ke default",
    Default = true,
    Callback = function(state)
        keepSpeed = state
    end
})

-- Slider Jump Power
PlayerTab:AddSlider("JumpSlider", {
    Title = "Jump Power",
    Description = "Atur tinggi lompatan (50 = normal)",
    Default = 50,
    Min = 50,
    Max = 180,
    Rounding = 0,
    Callback = function(Value)
        targetJump = Value
        applyMovement()
    end
})

-- Toggle Infinite Jump
PlayerTab:AddToggle("InfJumpToggle", {
    Title = "Infinite Jump",
    Description = "Lompat berkali-kali di udara",
    Default = false,
    Callback = function(state)
        infJumpEnabled = state
    end
})

-- Tombol Reset ke Normal
PlayerTab:AddButton({
    Title = "Reset Normal Movement",
    Description = "Balikin WalkSpeed ke 16 dan Jump ke 50",
    Callback = function()
        targetSpeed = 16
        targetJump = 50
        applyMovement()
        Fluent:Notify({
            Title = "Movement Reset",
            Content = "Kecepatan dan lompatan dikembalikan ke normal.",
            Duration = 3
        })
    end
})

-- Jaga agar WalkSpeed tetap sesuai target jika Lock Speed aktif
RunService.Heartbeat:Connect(function()
    if keepSpeed then
        local hum = getHumanoid()
        if hum and hum.WalkSpeed ~= targetSpeed then
            hum.WalkSpeed = targetSpeed
        end
    end
end)

-- Infinite Jump handler
UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled then
        local hum = getHumanoid()
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

-- Terapkan ulang saat respawn / karakter baru muncul
player.CharacterAdded:Connect(function(char)
    char:WaitForChild("Humanoid")
    task.wait(0.2)
    applyMovement()
end)

Window:SelectTab(1)
