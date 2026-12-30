--[[ Xnhau Hub | PHẦN 1: Logic + Khung UI ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local CollectionService = game:GetService("CollectionService")
local LP = Players.LocalPlayer

local LOGO = "rbxassetid://103851320315196"
local ACCENT = Color3.fromRGB(60, 170, 255)
local GRAY = Color3.fromRGB(65, 70, 90)

local CommF
pcall(function()
    CommF = ReplicatedStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5)
end)

local State = {
    Speed = 16, Jump = 50, TeleSpeed = 220,
    NoClip = false, ESPMob = false, ESPPlayer = false, ESPChest = false,
    AutoLevel = false, AutoCandy = false, AutoChest = false,
    ESPObjects = {}, Threads = {}
}

local function getSea()
    local id = game.PlaceId
    if id == 2753915549 or id == 85211729168715 then return 1 end
    if id == 4442272183 or id == 79091703265657 then return 2 end
    if id == 7449423635 or id == 100117331123089 then return 3 end
    return 1
end

local function getChar() return LP.Character or LP.CharacterAdded:Wait() end
local function getRoot() local c = getChar() return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = getChar() return c and c:FindFirstChildOfClass("Humanoid") end

local function getLevel()
    local ok, lvl = pcall(function() return LP.Data.Level.Value end)
    if ok and lvl then return lvl end
    return LP:GetAttribute("Level") or 1
end

local function applySpeedJump()
    local h = getHum()
    if h then
        h.WalkSpeed = State.Speed
        h.JumpPower = State.Jump
        h.UseJumpPower = true
    end
end

LP.CharacterAdded:Connect(function() task.wait(0.5) applySpeedJump() end)
task.spawn(function() while true do task.wait(0.5) applySpeedJump() end end)

local function tpTo(cf)
    local root = getRoot()
    if not root then return end
    local dist = (root.Position - cf.Position).Magnitude
    local t = math.max(dist / State.TeleSpeed, 0.01)
    local tw = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = cf + Vector3.new(0, 3, 0)})
    tw:Play()
    return tw, t
end

local function attack()
    local c = getChar()
    if not c then return end
    for _, t in pairs(c:GetChildren()) do
        if t:IsA("Tool") then pcall(function() t:Activate() end) end
    end
    pcall(function() VirtualUser:ClickButton1(Vector2.new()) end)
end

local function requestEntrance(pos)
    if CommF then pcall(function() CommF:InvokeServer("requestEntrance", pos) end) end
end

local function fixLag()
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

local noclipConn
local function setNoclip(on)
    State.NoClip = on
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if not on then
        local c = getChar()
        if c then for _, p in pairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
        return
    end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    noclipConn = RunService.Heartbeat:Connect(function()
        local char = LP.Character
        if not char then return end
        rp.FilterDescendantsInstances = {char}
        for _, p in pairs(char:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = false end end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            local res = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), rp)
            if res and root.Velocity.Y <= 0 then
                root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z)
                if root.Position.Y - res.Position.Y < 3.3 then
                    root.CFrame = CFrame.new(res.Position + Vector3.new(0, 3.3, 0))
                end
            end
        end
    end)
end

local function removeESP(key)
    local e = State.ESPObjects[key]
    if not e then return end
    for _, o in pairs(e) do if o and o.Destroy then pcall(function() o:Destroy() end) end end
    State.ESPObjects[key] = nil
end
local function clearESP()
    for k in pairs(State.ESPObjects) do removeESP(k) end
end
local function createESP(key, target, color, label)
    removeESP(key)
    local hrp = target:IsA("BasePart") and target or target:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local gui = Instance.new("BillboardGui")
    gui.Name = "XnhauESP_" .. tostring(key)
    gui.Adornee = hrp
    gui.Size = UDim2.new(0, 120, 0, 44)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.Parent = hrp
    local nameL = Instance.new("TextLabel")
    nameL.BackgroundTransparency = 1
    nameL.Size = UDim2.new(1, 0, 0, 20)
    nameL.Text = label
    nameL.TextColor3 = color
    nameL.TextStrokeTransparency = 0.3
    nameL.TextScaled = true
    nameL.Font = Enum.Font.GothamBold
    nameL.Parent = gui
    local hpL = Instance.new("TextLabel")
    hpL.BackgroundTransparency = 1
    hpL.Size = UDim2.new(1, 0, 0, 18)
    hpL.Position = UDim2.new(0, 0, 0.5, 0)
    hpL.Text = ""
    hpL.TextColor3 = Color3.fromRGB(120, 255, 120)
    hpL.TextStrokeTransparency = 0.3
    hpL.TextScaled = true
    hpL.Font = Enum.Font.Gotham
    hpL.Parent = gui
    State.ESPObjects[key] = {gui = gui, name = nameL, hp = hpL, target = target}
end

task.spawn(function()
    while true do
        task.wait(0.25)
        local lpRoot = getRoot()
        if State.ESPMob then
            local found = {}
            for _, obj in pairs(workspace:GetDescendants()) do
                if obj:IsA("Model") and obj ~= getChar() then
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    local hrp = obj:FindFirstChild("HumanoidRootPart")
                    if hum and hrp and hum.Health > 0 then
                        local key = "m_" .. obj:GetFullName()
                        found[key] = true
                        if not State.ESPObjects[key] then
                            createESP(key, obj, Color3.fromRGB(255, 80, 80), obj.Name)
                        end
                        local e = State.ESPObjects[key]
                        if e then
                            local d = lpRoot and math.floor((hrp.Position - lpRoot.Position).Magnitude) or 0
                            e.name.Text = obj.Name .. " [" .. d .. "m]"
                            e.hp.Text = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
                        end
                    end
                end
            end
            for key, e in pairs(State.ESPObjects) do
                if type(key) == "string" and key:find("^m_") and not found[key] then removeESP(key) end
            end
        end
        if State.ESPPlayer then
            for _, p in pairs(Players:GetPlayers()) do
                if p ~= LP and p.Character then
                    local key = p
                    local hum = p.Character:FindFirstChildOfClass("Humanoid")
                    local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                    if hum and hrp then
                        if not State.ESPObjects[key] then
                            createESP(key, p.Character, Color3.fromRGB(80, 255, 120), p.Name)
                        end
                        local e = State.ESPObjects[key]
                        if e then
                            local d = lpRoot and math.floor((hrp.Position - lpRoot.Position).Magnitude) or 0
                            e.name.Text = p.Name .. " [" .. d .. "m]"
                            e.hp.Text = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
                        end
                    end
                end
            end
            for key, e in pairs(State.ESPObjects) do
                if type(key) == "Instance" and key:IsA("Player") then
                    if not key.Character or not key.Character:FindFirstChild("HumanoidRootPart") then removeESP(key) end
                end
            end
        end
        if State.ESPChest then
            for _, obj in pairs(CollectionService:GetTagged("_ChestTagged")) do
                local key = "c_" .. tostring(obj)
                if not State.ESPObjects[key] then
                    createESP(key, obj, Color3.fromRGB(255, 215, 0), "Chest")
                end
                local e = State.ESPObjects[key]
                if e then
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                    local d = (part and lpRoot) and math.floor((part.Position - lpRoot.Position).Magnitude) or 0
                    e.name.Text = "Chest [" .. d .. "m]"
                    e.hp.Text = ""
                end
            end
            for key, e in pairs(State.ESPObjects) do
                if type(key) == "string" and key:find("^c_") then
                    if not e.target or not e.target.Parent then removeESP(key) end
                end
            end
        end
    end
end)

local function stopThread(name)
    State[name] = false
    if State.Threads[name] then
        pcall(task.cancel, State.Threads[name])
        State.Threads[name] = nil
    end
end

local QuestMap = {
    {1, 9, "BanditQuest1", 1, "Bandit", Vector3.new(1045, 27, 1560)},
    {10, 14, "JungleQuest", 1, "Monkey", Vector3.new(-1448, 67, 11)},
    {15, 29, "JungleQuest", 2, "Gorilla", Vector3.new(-1129, 40, -525)},
    {30, 39, "BuggyQuest1", 1, "Pirate", Vector3.new(-1103, 13, 3896)},
    {40, 59, "BuggyQuest1", 2, "Brute", Vector3.new(-1140, 14, 4322)},
    {60, 74, "DesertQuest", 1, "Desert Bandit", Vector3.new(924, 6, 4481)},
    {75, 89, "DesertQuest", 2, "Desert Officer", Vector3.new(1608, 8, 4371)},
    {90, 99, "SnowQuest", 1, "Snow Bandit", Vector3.new(1354, 87, -1393)},
    {100, 119, "SnowQuest", 2, "Snowman", Vector3.new(1201, 144, -1550)},
    {120, 149, "MarineQuest2", 1, "Chief Petty Officer", Vector3.new(-4881, 22, 4273)},
    {150, 174, "SkyQuest", 1, "Sky Bandit", Vector3.new(-4953, 295, -2899)},
    {175, 189, "SkyQuest", 2, "Dark Master", Vector3.new(-5259, 391, -2229)},
    {190, 209, "PrisonerQuest", 1, "Prisoner", Vector3.new(5098, -0.3, 474)},
    {210, 249, "PrisonerQuest", 2, "Dangerous Prisoner", Vector3.new(5654, 15, 866)},
    {250, 274, "ColosseumQuest", 1, "Toga Warrior", Vector3.new(-1820, 51, -2740)},
    {275, 299, "ColosseumQuest", 2, "Gladiator", Vector3.new(-1292, 56, -3339)},
    {300, 324, "MagmaQuest", 1, "Military Soldier", Vector3.new(-5411, 11, 8454)},
    {325, 374, "MagmaQuest", 2, "Military Spy", Vector3.new(-5802, 86, 8828)},
    {375, 399, "FishmanQuest", 1, "Fishman Warrior", Vector3.new(60878, 18, 1543)},
    {400, 449, "FishmanQuest", 2, "Fishman Commando", Vector3.new(61922, 18, 1493)},
    {450, 474, "SkyExp1Quest", 1, "God's Guard", Vector3.new(-4710, 845, -1927)},
    {475, 524, "SkyExp1Quest", 2, "Shanda", Vector3.new(-7678, 5566, -497)},
    {525, 549, "SkyExp2Quest", 1, "Royal Squad", Vector3.new(-7624, 5658, -1467)},
    {550, 624, "SkyExp2Quest", 2, "Royal Soldier", Vector3.new(-7836, 5645, -1790)},
    {625, 649, "FountainQuest", 1, "Galley Pirate", Vector3.new(5551, 78, 3930)},
    {650, 699, "FountainQuest", 2, "Galley Captain", Vector3.new(5441, 42, 4950)},
    {700, 724, "Area1Quest", 1, "Raider", Vector3.new(-728, 52, 2345)},
    {725, 774, "Area1Quest", 2, "Mercenary", Vector3.new(-1004, 80, 1424)},
    {775, 799, "Area2Quest", 1, "Swan Pirate", Vector3.new(1068, 137, 1322)},
    {800, 874, "Area2Quest", 2, "Factory Staff", Vector3.new(73, 81, -27)},
    {875, 899, "MarineQuest3", 1, "Marine Lieutenant", Vector3.new(-2821, 75, -3070)},
    {900, 949, "MarineQuest3", 2, "Marine Captain", Vector3.new(-1861, 80, -3254)},
    {950, 974, "ZombieQuest", 1, "Zombie", Vector3.new(-5657, 78, -928)},
    {975, 999, "ZombieQuest", 2, "Vampire", Vector3.new(-6037, 32, -1340)},
    {1000, 1049, "SnowMountainQuest", 1, "Snow Trooper", Vector3.new(549, 427, -5563)},
    {1050, 1099, "SnowMountainQuest", 2, "Winter Warrior", Vector3.new(1142, 475, -5199)},
    {1100, 1124, "IceSideQuest", 1, "Lab Subordinate", Vector3.new(-5707, 15, -4513)},
    {1125, 1174, "IceSideQuest", 2, "Horned Warrior", Vector3.new(-6341, 15, -5723)},
    {1175, 1199, "FireSideQuest", 1, "Magma Ninja", Vector3.new(-5449, 76, -5808)},
    {1200, 1249, "FireSideQuest", 2, "Lava Pirate", Vector3.new(-5213, 49, -4701)},
    {1250, 1274, "ShipQuest1", 1, "Ship Deckhand", Vector3.new(1212, 150, 33059)},
    {1275, 1299, "ShipQuest1", 2, "Ship Engineer", Vector3.new(919, 43, 32779)},
    {1300, 1324, "ShipQuest2", 1, "Ship Steward", Vector3.new(919, 129, 33436)},
    {1325, 1349, "ShipQuest2", 2, "Ship Officer", Vector3.new(1036, 181, 33315)},
    {1350, 1374, "FrostQuest", 1, "Arctic Warrior", Vector3.new(5966, 62, -6179)},
    {1375, 1424, "FrostQuest", 2, "Snow Lurker", Vector3.new(5407, 69, -6880)},
    {1425, 1449, "ForgottenQuest", 1, "Sea Soldier", Vector3.new(-3028, 64, -9775)},
    {1450, 1499, "ForgottenQuest", 2, "Water Fighter", Vector3.new(-3352, 285, -10534)},
    {1500, 1524, "PiratePortQuest", 1, "Pirate Millionaire", Vector3.new(-245, 47, 5584)},
    {1525, 1574, "PiratePortQuest", 2, "Pistol Billionaire", Vector3.new(-54, 83, 5947)},
}

local function getQuestInfo(lvl)
    for _, q in ipairs(QuestMap) do
        if lvl >= q[1] and lvl <= q[2] then
            return q[3], q[4], q[5], CFrame.new(q[6])
        end
    end
    return "MarineQuest2", 1, "Chief Petty Officer", CFrame.new(-4881, 22, 4273)
end

local function startAutoLevel()
    stopThread("AutoLevel")
    State.AutoLevel = true
    State.Threads.AutoLevel = task.spawn(function()
        while State.AutoLevel do
            task.wait(0.3)
            pcall(function()
                local lvl = getLevel()
                local qName, qLvl, monName, cfMon = getQuestInfo(lvl)
                local cur = CommF:InvokeServer("GetCurrentQuest")
                if cur ~= qName .. qLvl then
                    CommF:InvokeServer("StartQuest", qName, qLvl)
                end
                local root = getRoot()
                if not root then return end
                local best, bd = nil, math.huge
                for _, obj in pairs(workspace:GetDescendants()) do
                    if obj:IsA("Model") and obj ~= getChar() then
                        local hum = obj:FindFirstChildOfClass("Humanoid")
                        local hrp = obj:FindFirstChild("HumanoidRootPart")
                        if hum and hrp and hum.Health > 0 and obj.Name:find(monName) then
                            local d = (hrp.Position - root.Position).Magnitude
                            if d < bd and d < 4000 then bd = d best = hrp end
                        end
                    end
                end
                local targetCf = best and best.CFrame or cfMon
                tpTo(targetCf)
                task.wait(0.05)
                attack()
            end)
        end
    end)
end

local function startAutoCandy()
    stopThread("AutoCandy")
    State.AutoCandy = true
    State.Threads.AutoCandy = task.spawn(function()
        while State.AutoCandy do
            task.wait(0.4)
            pcall(function()
                local root = getRoot()
                if not root then return end
                local best, bd = nil, math.huge
                for _, obj in pairs(workspace:GetDescendants()) do
                    local n = obj.Name:lower()
                    if n:find("candy") or n:find("kẹo") or n:find("halloween") or n:find("event") then
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                        if part then
                            local d = (part.Position - root.Position).Magnitude
                            if d < bd and d < 5000 then bd = d best = part end
                        end
                    end
                end
                if best then tpTo(best.CFrame) task.wait(0.15) end
            end)
        end
    end)
end

local old = CoreGui:FindFirstChild("XnhauHub_UI")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "XnhauHub_UI"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = CoreGui

local function corner(p, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = p
    return c
end
local function stroke(p, color, trans, thick)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.new(1, 1, 1)
    s.Transparency = trans or 0.5
    s.Thickness = thick or 1.2
    s.Parent = p
    return s
end

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 440, 0, 300)
Main.Position = UDim2.new(0.5, -220, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
Main.BackgroundTransparency = 0.35
Main.BorderSizePixel = 0
Main.Parent = gui
corner(Main, 14)
stroke(Main, Color3.new(1, 1, 1), 0.45, 1.5)

local Grad = Instance.new("UIGradient")
Grad.Rotation = 45
Grad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 220, 255)),
    ColorSequenceKeypoint.new(1, ACCENT),
})
Grad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.7),
    NumberSequenceKeypoint.new(0.5, 0.88),
    NumberSequenceKeypoint.new(1, 0.75),
})
Grad.Parent = Main

local RainLayer = Instance.new("Frame")
RainLayer.Name = "RainLayer"
RainLayer.Size = UDim2.new(1, 0, 1, 0)
RainLayer.BackgroundTransparency = 1
RainLayer.ClipsDescendants = true
RainLayer.ZIndex = 0
RainLayer.Parent = Main
task.spawn(function()
    while RainLayer and RainLayer.Parent do
        task.wait(0.12)
        if #RainLayer:GetChildren() < 35 then
            local d = Instance.new("Frame")
            d.Size = UDim2.new(0, 1, 0, math.random(12, 24))
            d.BackgroundColor3 = Color3.new(1, 1, 1)
            d.BackgroundTransparency = 0.6
            d.BorderSizePixel = 0
            d.Position = UDim2.new(math.random(), 0, -0.1, 0)
            d.ZIndex = 0
            d.Parent = RainLayer
            local tw = TweenService:Create(d, TweenInfo.new(math.random(10, 22) / 10, Enum.EasingStyle.Linear), {
                Position = UDim2.new(d.Position.X.Scale, 0, 1.1, 0)
            })
            tw:Play()
            tw.Completed:Connect(function()
                if d and d.Parent then d:Destroy() end
            end)
        end
    end
end)

do
    local dragging, startPos, startInput
    Main.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInput = input.Position
            startPos = Main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
   -- === PHẦN 2: Tabs + Chức năng ===
local pageMain = makePage("Main")
local pageFarm = makePage("Farm")
local pageESP = makePage("ESP")
local pageTP = makePage("TP")
local pageCfg = makePage("Cfg")

makeTabBtn("Main", "⚡ Chính", 1)
makeTabBtn("Farm", "🌾 Farm", 2)
makeTabBtn("ESP", "👁 ESP", 3)
makeTabBtn("TP", "🗺 Tele", 4)
makeTabBtn("Cfg", "⚙ Cài đặt", 5)

-- Main
addButton(pageMain, "🚀 Fix Lag (Tối ưu đồ họa)", fixLag)
addToggle(pageMain, "Noclip (xuyên tường)", false, function(v) setNoclip(v) end)
addSlider(pageMain, "Speed", 16, 300, 16, function(v) State.Speed = v applySpeedJump() end)
addSlider(pageMain, "Jump", 50, 500, 50, function(v) State.Jump = v applySpeedJump() end)

-- Farm
addToggle(pageFarm, "Auto Farm Level", false, function(v)
    if v then startAutoLevel() else stopThread("AutoLevel") end
end)
addToggle(pageFarm, "Auto Farm Kẹo", false, function(v)
    if v then startAutoCandy() else stopThread("AutoCandy") end
end)
addToggle(pageFarm, "Auto Chest", false, function(v)
    State.AutoChest = v
    if v then
        task.spawn(function()
            while State.AutoChest do
                task.wait(0.5)
                local root = getRoot()
                if root then
                    for _, c in pairs(CollectionService:GetTagged("_ChestTagged")) do
                        if not c:GetAttribute("IsDisabled") then
                            local part = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart")
                            if part and (part.Position - root.Position).Magnitude < 3000 then
                                tpTo(part.CFrame)
                                task.wait(0.2)
                                break
                            end
                        end
                    end
                end
            end
        end)
    end
end)

-- ESP
addToggle(pageESP, "ESP Mob (Xuyên đảo + HP)", false, function(v)
    State.ESPMob = v
    if not v then
        for k in pairs(State.ESPObjects) do
            if type(k) == "string" and k:find("^m_") then removeESP(k) end
        end
    end
end)
addToggle(pageESP, "ESP Player (Xuyên đảo + HP)", false, function(v)
    State.ESPPlayer = v
    if not v then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LP then removeESP(p) end
        end
    end
end)
addToggle(pageESP, "ESP Chest", false, function(v)
    State.ESPChest = v
    if not v then
        for k in pairs(State.ESPObjects) do
            if type(k) == "string" and k:find("^c_") then removeESP(k) end
        end
    end
end)

-- TP theo Sea
local sea = getSea()
if sea == 1 then
    makeTPButton(pageTP, "Main Island", Vector3.new(0, 100, 0))
    makeTPButton(pageTP, "Pirate Village", Vector3.new(1050, 100, 1600))
    makeTPButton(pageTP, "Desert", Vector3.new(2400, 100, 1800))
    makeTPButton(pageTP, "Snow Island", Vector3.new(1300, 100, -1500))
    makeTPButton(pageTP, "Marine Ford", Vector3.new(-1300, 100, -2600))
    makeTPButton(pageTP, "Jungle", Vector3.new(-1600, 50, 150))
    makeTPButton(pageTP, "Sky Area", Vector3.new(-4607, 872, -1667))
    makeTPButton(pageTP, "Underwater City", Vector3.new(61163, 11, 1819))
elseif sea == 2 then
    makeTPButton(pageTP, "Kingdom of Rose", Vector3.new(-500, 100, 6000))
    makeTPButton(pageTP, "Fountain City", Vector3.new(5500, 100, -1500))
    makeTPButton(pageTP, "Temple of Time", Vector3.new(28310, 14895, 109))
    makeTPButton(pageTP, "Graveyard", Vector3.new(-6000, 50, -1500))
    makeTPButton(pageTP, "Snow Mountain", Vector3.new(600, 400, -5372))
    makeTPButton(pageTP, "Forgotten Island", Vector3.new(-3054, 235, -10142))
else
    makeTPButton(pageTP, "Pirate Port", Vector3.new(-450, 107, 5950))
    makeTPButton(pageTP, "Deep Forest", Vector3.new(-13234, 331, -7625))
    makeTPButton(pageTP, "Haunted Island", Vector3.new(-9479, 141, 5566))
    makeTPButton(pageTP, "Cake Island", Vector3.new(-2021, 37, -12028))
    makeTPButton(pageTP, "Tiki Island", Vector3.new(-16547, 61, -173))
end

-- Cfg
addSlider(pageCfg, "Tốc độ Teleport (Bay)", 100, 500, 220, function(v) State.TeleSpeed = v end)
addButton(pageCfg, "TP về Spawn", function() tpTo(CFrame.new(0, 100, 0)) end)
addButton(pageCfg, "Reset nhân vật", function() local h = getHum() if h then h.Health = 0 end end)
addButton(pageCfg, "Bật/Tắt Buso Haki", function() if CommF then pcall(function() CommF:InvokeServer("Buso") end) end end)
addButton(pageCfg, "Ẩn / Hiện UI", function()
    Main.Visible = not Main.Visible
    OpenBtn.Visible = not Main.Visible
end)
addButton(pageCfg, "Anti-AFK", function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- Mặc định mở tab Main
TabBtns["Main"].BackgroundColor3 = ACCENT
Pages["Main"].Visible = true

-- Anti-AFK tự động
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

print("[Xnhau Hub] Đã tải! Logo: " .. LOGO .. " | Sea: " .. sea)
