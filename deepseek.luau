--[[
    phuchoigame | Blox Fruits
    Chức năng: Fix lag, Speed/Jump, ESP Mob/Player (xuyên tường, hiện máu),
    Noclip (không xuyên nền), Teleport đảo theo Sea (tốc độ 300),
    Auto Farm Kẹo, Auto Farm Level, và các tiện ích khác.
--]]

-- ==================== DỊCH VỤ ====================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

local CommF
pcall(function()
    CommF = ReplicatedStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5)
end)

-- ==================== TRẠNG THÁI ====================
local State = {
    Speed = 16,
    Jump = 50,
    NoClip = false,
    ESPMob = false,
    ESPPlayer = false,
    AutoFarmLevel = false,
    AutoCandy = false,
    TeleportSpeed = 300,
    FarmThread = nil,
    CandyThread = nil,
    ESPObjects = {},
    NoclipConn = nil,
}

-- ==================== HÀM TIỆN ÍCH ====================
local function getChar()
    return LP.Character or LP.CharacterAdded:Wait()
end

local function getRoot()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function tpTo(cf, speed)
    local root = getRoot()
    if not root then return end
    speed = speed or State.TeleportSpeed
    local dist = (root.Position - cf.Position).Magnitude
    local t = math.max(dist / speed, 0.01)
    TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = cf + Vector3.new(0, 3, 0)}):Play()
    task.wait(t + 0.05)
end

local function attack()
    local c = getChar()
    if not c then return end
    for _, t in pairs(c:GetChildren()) do
        if t:IsA("Tool") then pcall(function() t:Activate() end) end
    end
end

-- ==================== FIX LAG ====================
local function applyLagFix()
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.Brightness = 1
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") then v.Enabled = false end
        end
        for _, v in pairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
                v.Enabled = false
            elseif v:IsA("BasePart") then
                v.Material = Enum.Material.Plastic
                v.Reflectance = 0
            end
        end
    end)
end

-- ==================== ESP ====================
local hasDrawing = pcall(function() return Drawing end)

local function removeESP(key)
    local e = State.ESPObjects[key]
    if not e then return end
    for _, obj in pairs(e) do
        if obj and obj.Remove then pcall(function() obj:Remove() end) end
    end
    State.ESPObjects[key] = nil
end

local function clearESP()
    for k in pairs(State.ESPObjects) do removeESP(k) end
end

local function createESP(key, color)
    if not hasDrawing then return end
    removeESP(key)
    local box = Drawing.new("Square")
    box.Thickness = 1.5
    box.Color = color
    box.Filled = false
    box.Visible = false

    local name = Drawing.new("Text")
    name.Size = 14
    name.Color = Color3.new(1, 1, 1)
    name.Center = true
    name.Outline = true
    name.Visible = false

    local hp = Drawing.new("Text")
    hp.Size = 12
    hp.Color = Color3.fromRGB(120, 255, 120)
    hp.Center = true
    hp.Outline = true
    hp.Visible = false

    State.ESPObjects[key] = {box = box, name = name, hp = hp}
end

local function updateESP(target, key, color, label)
    local e = State.ESPObjects[key]
    if not e then return end
    local hrp = target and (target:IsA("BasePart") and target or target:FindFirstChild("HumanoidRootPart"))
    if not hrp then
        e.box.Visible = false
        e.name.Visible = false
        e.hp.Visible = false
        return
    end
    local cam = workspace.CurrentCamera
    local pos, onScreen = cam:WorldToViewportPoint(hrp.Position)
    if not onScreen then
        e.box.Visible = false
        e.name.Visible = false
        e.hp.Visible = false
        return
    end
    local d = (hrp.Position - cam.CFrame.Position).Magnitude
    local sc = math.clamp(1 / d, 0.0005, 0.05)
    local sz = Vector2.new(1500 * sc, 2500 * sc)
    e.box.Size = sz
    e.box.Position = Vector2.new(pos.X - sz.X / 2, pos.Y - sz.Y / 2)
    e.box.Visible = true
    e.box.Color = color

    e.name.Text = label
    e.name.Position = Vector2.new(pos.X, pos.Y - sz.Y / 2 - 18)
    e.name.Visible = true

    local hum = target and target:FindFirstChildOfClass("Humanoid")
    if hum then
        e.hp.Text = math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
        e.hp.Position = Vector2.new(pos.X, pos.Y + sz.Y / 2 + 4)
        e.hp.Visible = true
    else
        e.hp.Visible = false
    end
end

-- ==================== NOCLIP ====================
local function setNoclip(on)
    State.NoClip = on
    if State.NoclipConn then
        State.NoclipConn:Disconnect()
        State.NoclipConn = nil
    end
    if on then
        State.NoclipConn = RunService.Stepped:Connect(function()
            local char = getChar()
            if not char then return end
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end)
    else
        local char = getChar()
        if char then
            for _, part in pairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                end
            end
        end
    end
end

-- ==================== AUTO FARM LEVEL ====================
local function stopFarmLevel()
    State.AutoFarmLevel = false
    if State.FarmThread then
        task.cancel(State.FarmThread)
        State.FarmThread = nil
    end
end

local function startFarmLevel()
    stopFarmLevel()
    State.AutoFarmLevel = true
    State.FarmThread = task.spawn(function()
        while State.AutoFarmLevel do
            task.wait(0.2)
            pcall(function()
                local lvl = LP:GetAttribute("Level") or 1
                local nameQuest, levelQuest
                if lvl <= 9 then nameQuest = "BanditQuest1"; levelQuest = 1
                elseif lvl <= 14 then nameQuest = "JungleQuest"; levelQuest = 1
                elseif lvl <= 29 then nameQuest = "JungleQuest"; levelQuest = 2
                elseif lvl <= 39 then nameQuest = "BuggyQuest1"; levelQuest = 1
                elseif lvl <= 59 then nameQuest = "BuggyQuest1"; levelQuest = 2
                elseif lvl <= 74 then nameQuest = "DesertQuest"; levelQuest = 1
                elseif lvl <= 89 then nameQuest = "DesertQuest"; levelQuest = 2
                elseif lvl <= 99 then nameQuest = "SnowQuest"; levelQuest = 1
                elseif lvl <= 119 then nameQuest = "SnowQuest"; levelQuest = 2
                else nameQuest = "MarineQuest2"; levelQuest = 1
                end
                local cur = CommF:InvokeServer("GetCurrentQuest")
                if cur ~= nameQuest .. levelQuest then
                    CommF:InvokeServer("StartQuest", nameQuest, levelQuest)
                end
                for _, m in pairs(workspace:GetChildren()) do
                    if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m ~= getChar() then
                        local hrp = m:FindFirstChild("HumanoidRootPart")
                        if hrp and m.Humanoid.Health > 0 then
                            tpTo(hrp.CFrame, State.TeleportSpeed)
                            attack()
                            break
                        end
                    end
                end
            end)
        end
    end)
end

-- ==================== AUTO CANDY ====================
local function stopCandy()
    State.AutoCandy = false
    if State.CandyThread then
        task.cancel(State.CandyThread)
        State.CandyThread = nil
    end
end

local function startCandy()
    stopCandy()
    State.AutoCandy = true
    State.CandyThread = task.spawn(function()
        while State.AutoCandy do
            task.wait(0.5)
            pcall(function()
                for _, obj in pairs(workspace:GetChildren()) do
                    if obj:IsA("Model") and obj.Name:lower():find("candy") then
                        local part = obj:FindFirstChildWhichIsA("BasePart")
                        if part then
                            tpTo(part.CFrame, State.TeleportSpeed)
                            task.wait(0.1)
                        end
                    elseif obj:IsA("BasePart") and obj.Name:lower():find("candy") then
                        tpTo(obj.CFrame, State.TeleportSpeed)
                        task.wait(0.1)
                    end
                end
            end)
        end
    end)
end

-- ==================== UI ====================
local old = CoreGui:FindFirstChild("phuchoigame_UI")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "phuchoigame_UI"
gui.ResetOnSpawn = false
gui.Parent = CoreGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 280, 0, 400)
frame.Position = UDim2.new(0, 20, 0, 20)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
frame.BackgroundTransparency = 0.2
frame.BorderSizePixel = 0
frame.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundTransparency = 1
title.Text = "phuchoigame"
title.TextColor3 = Color3.fromRGB(80, 200, 255)
title.TextSize = 18
title.Font = Enum.Font.GothamBold
title.Parent = frame

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -20, 1, -40)
scroll.Position = UDim2.new(0, 10, 0, 34)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 2
scroll.CanvasSize = UDim2.new(0, 0, 0, 800)
scroll.Parent = frame

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 5)
layout.Parent = scroll

local y = 0
local function addButton(text, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 36)
    btn.Position = UDim2.new(0, 0, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    btn.Text = text
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 14
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.Parent = scroll
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn
    btn.MouseButton1Click:Connect(callback)
    y = y + 41
    return btn
end

local function addToggle(text, default, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 36)
    btn.Position = UDim2.new(0, 0, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
    btn.Text = text .. " : " .. (default and "ON" or "OFF")
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.TextSize = 14
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.Parent = scroll
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn
    local state = default
    btn.MouseButton1Click:Connect(function()
        state = not state
        btn.Text = text .. " : " .. (state and "ON" or "OFF")
        callback(state)
    end)
    y = y + 41
    return btn
end

-- Các nút chức năng
addButton("Fix Lag (Xóa đồ họa)", function() applyLagFix() end)

addToggle("Speed", false, function(v)
    local h = getHum()
    if h then h.WalkSpeed = v and 100 or 16 end
end)
addToggle("Jump", false, function(v)
    local h = getHum()
    if h then h.JumpPower = v and 150 or 50; h.UseJumpPower = true end
end)

addToggle("Noclip", false, function(v) setNoclip(v) end)

addToggle("ESP Mob", false, function(v)
    State.ESPMob = v
    if not v then clearESP() end
end)
addToggle("ESP Player", false, function(v)
    State.ESPPlayer = v
    if not v then clearESP() end
end)

addToggle("Auto Farm Level", false, function(v)
    if v then startFarmLevel() else stopFarmLevel() end
end)
addToggle("Auto Candy", false, function(v)
    if v then startCandy() else stopCandy() end
end)

-- Teleport theo Sea
addButton("TP: Main Island (Sea 1)", function() tpTo(CFrame.new(0, 100, 0)) end)
addButton("TP: Pirate Village (Sea 1)", function() tpTo(CFrame.new(1050, 100, 1600)) end)
addButton("TP: Desert (Sea 1)", function() tpTo(CFrame.new(2400, 100, 1800)) end)
addButton("TP: Snow Island (Sea 1)", function() tpTo(CFrame.new(1300, 100, -1500)) end)
addButton("TP: Marine Ford (Sea 1)", function() tpTo(CFrame.new(-1300, 100, -2600)) end)
addButton("TP: Kingdom of Rose (Sea 2)", function() tpTo(CFrame.new(-500, 100, 6000)) end)
addButton("TP: Fountain City (Sea 2)", function() tpTo(CFrame.new(5500, 100, -1500)) end)
addButton("TP: Temple of Time (Sea 2)", function() tpTo(CFrame.new(28310, 14895, 109)) end)
addButton("TP: Underwater City (Sea 2)", function() tpTo(CFrame.new(-171000, 50000, -190000)) end)

scroll.CanvasSize = UDim2.new(0, 0, 0, y + 10)

-- ==================== VÒNG LẶP ESP ====================
RunService.RenderStepped:Connect(function()
    if State.ESPMob then
        for _, obj in pairs(workspace:GetChildren()) do
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and obj ~= getChar() then
                local key = "m_" .. tostring(obj)
                if not State.ESPObjects[key] then createESP(key, Color3.fromRGB(255, 80, 80)) end
                updateESP(obj, key, Color3.fromRGB(255, 80, 80), obj.Name)
            end
        end
    end
    if State.ESPPlayer then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                if not State.ESPObjects[p] then createESP(p, Color3.fromRGB(80, 255, 80)) end
                updateESP(p.Character, p, Color3.fromRGB(80, 255, 80), p.Name)
            end
        end
    end
end)

-- ==================== ANTI-AFK ====================
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

print("[phuchoigame] Đã tải thành công!")
