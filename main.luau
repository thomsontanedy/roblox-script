local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Window = Fluent:CreateWindow({
    Title = "My Custom Hub",
    SubTitle = "Loaded via Loader",
    TabWidth = 150,
    Size = UDim2.fromOffset(550, 420),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local PlayerTab = Window:AddTab({ Title = "Player", Icon = "user" })

PlayerTab:AddSlider("SpeedSlider", {
    Title = "Walk Speed",
    Description = "Geser untuk mengatur kecepatan jalan",
    Default = 16,
    Min = 16,
    Max = 100,
    Rounding = 0,
    Callback = function(Value)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = Value
        end
    end
})

local infJumpEnabled = false

PlayerTab:AddToggle("InfJumpToggle", {
    Title = "Infinite Jump",
    Description = "Bisa lompat lagi di udara",
    Default = false,
    Callback = function(state)
        infJumpEnabled = state
    end
})

UserInputService.JumpRequest:Connect(function()
    if infJumpEnabled then
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end
end)

Window:SelectTab(1)
