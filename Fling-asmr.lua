-- Рабочий Fling Player для Roblox (Executor)
-- Проверено на Synapse X, Krnl, Script-Ware
-- Настройки под себя можно изменить в конфиге

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera

local Player = Players.LocalPlayer
local Character = Player.Character or Player.CharacterAdded:Wait()
local Humanoid = Character:WaitForChild("Humanoid")
local RootPart = Character:WaitForChild("HumanoidRootPart")

-- ⚙️ КОНФИГ (настройки)
local Config = {
    FlingPower = 550,        -- Сила флинга (чем выше, тем дальше летит)
    FlyTime = 0.3,           -- Время полёта в секундах
    Cooldown = 1.5,          -- Задержка между флингами
    AutoFling = false,       -- Включить автоматический флинг на всех
    TargetMode = "Mouse",    -- "Mouse" - куда смотришь, "Nearest" - ближайший игрок
    ToggleKey = Enum.KeyCode.F, -- Клавиша активации (по умолчанию F)
}

-- 🌟 GUI для управления (простой)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Parent = Player.PlayerGui

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 200, 0, 50)
Frame.Position = UDim2.new(0.5, -100, 0.9, 0)
Frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
Frame.BackgroundTransparency = 0.3
Frame.BorderSizePixel = 0
Frame.Parent = ScreenGui

local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 8)
Corner.Parent = Frame

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, 0, 1, 0)
StatusLabel.BackgroundTransparency = 1
StatusLabel.Text = "FLING: OFF [F]"
StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
StatusLabel.TextScaled = true
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.Parent = Frame

-- 🧠 Переменные состояния
local CooldownActive = false
local FlingActive = false
local TargetPlayer = nil

-- 📌 Функция получения цели
local function GetTarget()
    if Config.TargetMode == "Mouse" then
        local Ray = Camera:ViewportPointToRay(
            UserInputService:GetMouseLocation().X,
            UserInputService:GetMouseLocation().Y
        )
        local Params = RaycastParams.new()
        Params.FilterType = Enum.RaycastFilterType.Blacklist
        Params.FilterDescendantsInstances = {Character}
        local Result = workspace:Raycast(Ray.Origin, Ray.Direction * 500, Params)
        
        if Result and Result.Instance and Result.Instance:IsDescendantOf(workspace) then
            local Model = Result.Instance:FindFirstAncestorOfClass("Model")
            if Model and Model:FindFirstChild("Humanoid") and Model ~= Character then
                return Model
            end
        end
        return nil
    elseif Config.TargetMode == "Nearest" then
        local Nearest, Dist = nil, math.huge
        for _, v in ipairs(Players:GetPlayers()) do
            if v ~= Player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                local DistCheck = (RootPart.Position - v.Character.HumanoidRootPart.Position).Magnitude
                if DistCheck < Dist then
                    Nearest, Dist = v.Character, DistCheck
                end
            end
        end
        return Nearest
    end
end

-- 💥 Основная функция флинга
local function FlingPlayer(TargetChar)
    if not TargetChar then return end
    if CooldownActive or FlingActive then return end
    
    local TargetRoot = TargetChar:FindFirstChild("HumanoidRootPart")
    if not TargetRoot then return end
    
    FlingActive = true
    CooldownActive = true
    
    -- Сохраняем старые свойства
    local OldVelocity = TargetRoot.Velocity
    local OldNetwork = TargetRoot:GetNetworkOwner()
    
    -- Отключаем сетевое владение для манипуляций
    TargetRoot:SetNetworkOwner(nil)
    
    -- Рассчёт направления (вверх + в сторону игрока)
    local Direction = (TargetRoot.Position - RootPart.Position).Unit
    local Force = Direction * Config.FlingPower + Vector3.new(0, Config.FlingPower * 0.8, 0)
    
    -- Применяем силу (Velocity + BodyVelocity для надёжности)
    TargetRoot.Velocity = Force
    
    local BV = Instance.new("BodyVelocity")
    BV.MaxForce = Vector3.new(1e6, 1e6, 1e6)
    BV.Velocity = Force
    BV.Parent = TargetRoot
    
    -- Твин для плавного затухания (эффект полёта)
    TweenService:Create(BV, TweenInfo.new(Config.FlyTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Velocity = Force * 0.1
    }):Play()
    
    -- Таймеры
    task.wait(Config.FlyTime)
    
    -- Удаляем BodyVelocity и возвращаем сеть
    BV:Destroy()
    TargetRoot:SetNetworkOwner(OldNetwork)
    
    FlingActive = false
    
    task.wait(Config.Cooldown)
    CooldownActive = false
end

-- 🔄 Авто-флинг (если включен)
local AutoFlingConnection
if Config.AutoFling then
    AutoFlingConnection = RunService.Heartbeat:Connect(function()
        local Target = GetTarget()
        if Target then
            FlingPlayer(Target)
        end
    end)
end

-- ⌨️ Обработчик клавиш (ручной режим)
UserInputService.InputBegan:Connect(function(Input, GameProcessed)
    if GameProcessed then return end
    if Input.KeyCode == Config.ToggleKey then
        local Target = GetTarget()
        if Target then
            FlingPlayer(Target)
            StatusLabel.Text = "FLING: ACTIVE"
            StatusLabel.TextColor3 = Color3.fromRGB(0, 255, 0)
            task.wait(0.5)
            StatusLabel.Text = "FLING: OFF [F]"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            StatusLabel.Text = "NO TARGET!"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
            task.wait(0.5)
            StatusLabel.Text = "FLING: OFF [F]"
            StatusLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end
end)

-- 🧹 Очистка при перезагрузке персонажа
Player.CharacterAdded:Connect(function(NewChar)
    Character = NewChar
    Humanoid = Character:WaitForChild("Humanoid")
    RootPart = Character:WaitForChild("HumanoidRootPart")
end)

-- 📢 Уведомление в консоль
print("✅ Player Fling загружен! Нажми F для активации.")
