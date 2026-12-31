-- Xnhau Hub | Blox Fruits
-- Logo: rbxassetid://103851320315196 (có fallback chữ XN)
-- Bay bằng BodyVelocity, Speed set mỗi frame, Auto Farm bay thực sự

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RepStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local LP = Players.LocalPlayer

local LOGO = "rbxassetid://103851320315196"
local ACCENT = Color3.fromRGB(45, 170, 255)
local GRAY = Color3.fromRGB(65, 70, 90)

pcall(function() local o = game:GetService("CoreGui"):FindFirstChild("XnhauHub_UI") if o then o:Destroy() end end)
pcall(function() if gethui then local o = gethui():FindFirstChild("XnhauHub_UI") if o then o:Destroy() end end end)

local CommF
pcall(function() CommF = RepStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5) end)

local State = {
    Speed = 16, Jump = 50, TeleSpeed = 220,
    NoClip = false,
    ESPMob = false, ESPPlayer = false,
    AutoLvl = false, AutoCandy = false, AutoMaterial = false, AutoChest = false,
    SelectMaterial = "Leather + Scrap Metal",
    ESPObjects = {},
    Threads = {},
    Rain = true,
    Blur = true,
    _blur = nil,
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

-- Speed/Jump: set mỗi frame để không bị game reset
RunService.Heartbeat:Connect(function()
    local h = getHum()
    if h then
        if h.WalkSpeed ~= State.Speed then h.WalkSpeed = State.Speed end
        if h.JumpPower ~= State.Jump or not h.UseJumpPower then
            h.JumpPower = State.Jump
            h.UseJumpPower = true
        end
    end
end)

-- ==================== FLY (BodyVelocity) ====================
local flyBV, flyBG, flyConn, flyTargetPos, flyTargetModel, flyOnDone

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
    flyTargetPos = nil
    flyTargetModel = nil
    local cb = flyOnDone
    flyOnDone = nil
    if cb then pcall(cb) end
end

local function startFly(pos, model, onDone)
    local root = getRoot()
    if not root then return end
    stopFly()
    flyTargetPos = pos
    flyTargetModel = model
    flyOnDone = onDone

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = root

    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    flyBG.P = 1e5
    flyBG.D = 500
    flyBG.Parent = root

    root.CanCollide = false

    flyConn = RunService.Heartbeat:Connect(function()
        local r = getRoot()
        if not r or not flyBV or not flyBV.Parent then stopFly() return end

        local target
        if flyTargetModel and flyTargetModel.Parent then
            local hrp = flyTargetModel:FindFirstChild("HumanoidRootPart")
            local hum = flyTargetModel:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                target = hrp.Position
            end
        elseif flyTargetPos then
            target = flyTargetPos
        end

        if not target then stopFly() return end

        local dir = target - r.Position
        local dist = dir.Magnitude
        if dist < 12 then stopFly() return end

        flyBV.Velocity = dir.Unit * State.TeleSpeed
        flyBG.CFrame = CFrame.new(r.Position, target)
    end)
end

local function attack()
    local c = getChar() if not c then return end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") then pcall(function() t:Activate() end) end
    end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton1(Vector2.new()) end)
end

local function requestEntrance(pos)
    if CommF then pcall(function() CommF:InvokeServer("requestEntrance", pos) end) end
end

-- ==================== FIX LAG ====================
local function fixLag()
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, v in ipairs(Lighting:GetChildren()) do if v:IsA("PostEffect") then v.Enabled = false end end
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") or v:IsA("Beam") then
                v.Enabled = false
            elseif v:IsA("BasePart") then
                v.Material = Enum.Material.Plastic
                v.Reflectance = 0
            end
        end
    end)
end

-- ==================== NOCLIP ====================
local noclipConn
local function setNoClip(on)
    State.NoClip = on
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if not on then return end
    local rp = RaycastParams.new() rp.FilterType = Enum.RaycastFilterType.Exclude
    noclipConn = RunService.Heartbeat:Connect(function()
        local c = LP.Character if not c then return end
        rp.FilterDescendantsInstances = {c}
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
                if flyBV and flyBV.Parent then p.CanCollide = false end
            end
        end
        local r = c:FindFirstChild("HumanoidRootPart")
        if r and not (flyBV and flyBV.Parent) then
            local res = workspace:Raycast(r.Position, Vector3.new(0, -4.5, 0), rp)
            if res and r.Velocity.Y <= 0 then
                r.Velocity = Vector3.new(r.Velocity.X, 0, r.Velocity.Z)
                if r.Position.Y - res.Position.Y < 3.3 then
                    r.CFrame = CFrame.new(res.Position + Vector3.new(0, 3.3, 0))
                end
            end
        end
    end)
end

-- ==================== ESP (Billboard thuần, xuyên đảo) ====================
local function removeESP(key)
    local e = State.ESPObjects[key]
    if not e then return end
    pcall(function() if e.gui and e.gui.Parent then e.gui:Destroy() end end)
    State.ESPObjects[key] = nil
end

local function createESP(key, hrp, color)
    removeESP(key)
    local b = Instance.new("BillboardGui")
    b.Name = "XnhauESP"
    b.Adornee = hrp
    b.Size = UDim2.new(0, 150, 0, 42)
    b.StudsOffset = Vector3.new(0, 3, 0)
    b.AlwaysOnTop = true
    b.MaxDistance = 100000
    b.Parent = hrp
    local n = Instance.new("TextLabel", b)
    n.BackgroundTransparency = 1 n.Size = UDim2.new(1,0,0,20) n.TextColor3 = color n.TextStrokeTransparency = 0.3 n.TextScaled = true n.Font = Enum.Font.GothamBold
    local hp = Instance.new("TextLabel", b)
    hp.BackgroundTransparency = 1 hp.Size = UDim2.new(1,0,0,18) hp.Position = UDim2.new(0,0,0.5,0) hp.TextColor3 = Color3.fromRGB(100,255,100) hp.TextStrokeTransparency = 0.3 hp.TextScaled = true
    State.ESPObjects[key] = { hrp = hrp, gui = b, name = n, hp = hp }
end

local function updateESP()
    local root = getRoot() if not root then return end

    local function updateLabel(e, hrp, hum, label)
        local d = math.floor((hrp.Position - root.Position).Magnitude)
        e.name.Text = label .. " [" .. d .. "m]"
        e.hp.Text = hum and ("HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)) or ""
    end

    if State.ESPMob then
        local keep = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model") and obj ~= getChar() then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                    keep[obj] = true
                    local e = State.ESPObjects[obj]
                    if not e or e.hrp ~= hrp then createESP(obj, hrp, Color3.fromRGB(255, 75, 75)) e = State.ESPObjects[obj] end
                    if e then updateLabel(e, hrp, hum, obj.Name) end
                end
            end
        end
        for k, e in pairs(State.ESPObjects) do
            if type(k) == "Instance" and k:IsA("Model") and not keep[k] and not Players:GetPlayerFromCharacter(k) then removeESP(k) end
        end
    end

    if State.ESPPlayer then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    local e = State.ESPObjects[p]
                    if not e or e.hrp ~= hrp then createESP(p, hrp, Color3.fromRGB(75, 255, 130)) e = State.ESPObjects[p] end
                    if e then updateLabel(e, hrp, hum, p.Name) end
                end
            end
        end
    end
end

task.spawn(function()
    while true do task.wait(0.35) pcall(updateESP) end
end)

-- ==================== QUEST DATA ====================
local QuestData = {
    {1, 9, "Bandit", "BanditQuest1", 1, Vector3.new(1045.96, 27.00, 1560.82)},
    {10, 14, "Monkey", "JungleQuest", 1, Vector3.new(-1448.52, 67.85, 11.47)},
    {15, 29, "Gorilla", "JungleQuest", 2, Vector3.new(-1129.88, 40.46, -525.42)},
    {30, 39, "Pirate", "BuggyQuest1", 1, Vector3.new(-1103.51, 13.75, 3896.09)},
    {40, 59, "Brute", "BuggyQuest1", 2, Vector3.new(-1140.08, 14.81, 4322.92)},
    {60, 74, "Desert Bandit", "DesertQuest", 1, Vector3.new(924.80, 6.45, 4481.59)},
    {75, 89, "Desert Officer", "DesertQuest", 2, Vector3.new(1608.28, 8.61, 4371.01)},
    {90, 99, "Snow Bandit", "SnowQuest", 1, Vector3.new(1354.35, 87.27, -1393.95)},
    {100, 119, "Snowman", "SnowQuest", 2, Vector3.new(1201.64, 144.58, -1550.07)},
    {120, 149, "Chief Petty Officer", "MarineQuest2", 1, Vector3.new(-4881.23, 22.65, 4273.75)},
    {150, 174, "Sky Bandit", "SkyQuest", 1, Vector3.new(-4953.21, 295.74, -2899.23)},
    {175, 189, "Dark Master", "SkyQuest", 2, Vector3.new(-5259.84, 391.40, -2229.04)},
    {190, 209, "Prisoner", "PrisonerQuest", 1, Vector3.new(5098.97, -0.32, 474.24)},
    {210, 249, "Dangerous Prisoner", "PrisonerQuest", 2, Vector3.new(5654.56, 15.63, 866.30)},
    {250, 274, "Toga Warrior", "ColosseumQuest", 1, Vector3.new(-1820.21, 51.68, -2740.67)},
    {275, 299, "Gladiator", "ColosseumQuest", 2, Vector3.new(-1292.84, 56.38, -3339.03)},
    {300, 324, "Military Soldier", "MagmaQuest", 1, Vector3.new(-5411.16, 11.08, 8454.29)},
    {325, 374, "Military Spy", "MagmaQuest", 2, Vector3.new(-5802.87, 86.26, 8828.86)},
    {375, 399, "Fishman Warrior", "FishmanQuest", 1, Vector3.new(60878.30, 18.48, 1543.76)},
    {400, 449, "Fishman Commando", "FishmanQuest", 2, Vector3.new(61922.63, 18.48, 1493.93)},
    {450, 474, "God's Guard", "SkyExp1Quest", 1, Vector3.new(-4710.04, 845.28, -1927.31)},
    {475, 524, "Shanda", "SkyExp1Quest", 2, Vector3.new(-7678.49, 5566.40, -497.22)},
    {525, 549, "Royal Squad", "SkyExp2Quest", 1, Vector3.new(-7624.25, 5658.13, -1467.35)},
    {550, 624, "Royal Soldier", "SkyExp2Quest", 2, Vector3.new(-7836.75, 5645.66, -1790.62)},
    {625, 649, "Galley Pirate", "FountainQuest", 1, Vector3.new(5551.02, 78.90, 3930.41)},
    {650, 699, "Galley Captain", "FountainQuest", 2, Vector3.new(5441.95, 42.50, 4950.09)},
    {700, 724, "Raider", "Area1Quest", 1, Vector3.new(-728.33, 52.78, 2345.77)},
    {725, 774, "Mercenary", "Area1Quest", 2, Vector3.new(-1004.32, 80.16, 1424.62)},
    {775, 799, "Swan Pirate", "Area2Quest", 1, Vector3.new(1068.66, 137.61, 1322.11)},
    {800, 874, "Factory Staff", "Area2Quest", 2, Vector3.new(73.08, 81.86, -27.47)},
    {875, 899, "Marine Lieutenant", "MarineQuest3", 1, Vector3.new(-2821.37, 75.90, -3070.09)},
    {900, 949, "Marine Captain", "MarineQuest3", 2, Vector3.new(-1861.23, 80.18, -3254.70)},
    {950, 974, "Zombie", "ZombieQuest", 1, Vector3.new(-5657.78, 78.97, -928.69)},
    {975, 999, "Vampire", "ZombieQuest", 2, Vector3.new(-6037.67, 32.18, -1340.66)},
    {1000, 1049, "Snow Trooper", "SnowMountainQuest", 1, Vector3.new(549.15, 427.39, -5563.70)},
    {1050, 1099, "Winter Warrior", "SnowMountainQuest", 2, Vector3.new(1142.75, 475.64, -5199.42)},
    {1100, 1124, "Lab Subordinate", "IceSideQuest", 1, Vector3.new(-5707.47, 15.95, -4513.39)},
    {1125, 1174, "Horned Warrior", "IceSideQuest", 2, Vector3.new(-6341.37, 15.95, -5723.16)},
    {1175, 1199, "Magma Ninja", "FireSideQuest", 1, Vector3.new(-5449.67, 76.66, -5808.20)},
    {1200, 1249, "Lava Pirate", "FireSideQuest", 2, Vector3.new(-5213.33, 49.74, -4701.45)},
    {1250, 1274, "Ship Deckhand", "ShipQuest1", 1, Vector3.new(1212.01, 150.79, 33059.25)},
    {1275, 1299, "Ship Engineer", "ShipQuest1", 2, Vector3.new(919.48, 43.54, 32779.97)},
    {1300, 1324, "Ship Steward", "ShipQuest2", 1, Vector3.new(919.44, 129.56, 33436.04)},
    {1325, 1349, "Ship Officer", "ShipQuest2", 2, Vector3.new(1036.02, 181.44, 33315.73)},
    {1350, 1374, "Arctic Warrior", "FrostQuest", 1, Vector3.new(5966.25, 62.97, -6179.38)},
    {1375, 1424, "Snow Lurker", "FrostQuest", 2, Vector3.new(5407.07, 69.19, -6880.88)},
    {1425, 1449, "Sea Soldier", "ForgottenQuest", 1, Vector3.new(-3028.22, 64.67, -9775.43)},
    {1450, 1499, "Water Fighter", "ForgottenQuest", 2, Vector3.new(-3352.90, 285.02, -10534.84)},
    {1500, 1524, "Pirate Millionaire", "PiratePortQuest", 1, Vector3.new(-245.99, 47.31, 5584.10)},
    {1525, 1574, "Pistol Billionaire", "PiratePortQuest", 2, Vector3.new(-54.81, 83.77, 5947.84)},
}

local function getQuestInfo(lvl)
    for _, q in ipairs(QuestData) do
        if lvl >= q[1] and lvl <= q[2] then return q[3], q[4], q[5], q[6] end
    end
    return "Bandit", "BanditQuest1", 1, Vector3.new(1045.96, 27.00, 1560.82)
end

local function getLevel()
    local ok, v = pcall(function() return LP.Data.Level.Value end)
    return (ok and v) or 1
end

-- ==================== MATERIAL DATA ====================
local MaterialData = {
    ["Leather + Scrap Metal"] = {"Pirate", Vector3.new(-967.43, 13.60, 4034.25)},
    ["Magma Ore"] = {"Military Soldier", Vector3.new(-5565.60, 9.10, 8327.57)},
    ["Fish Tail"] = {"Fishman Warrior", Vector3.new(60943.90, 17.95, 1744.11)},
    ["Angel Wings"] = {"Royal Soldier", Vector3.new(-7759.46, 5606.94, -1862.70)},
    ["Mystic Droplet"] = {"Water Fighter", Vector3.new(-3331.70, 239.14, -10553.36)},
    ["Vampire Fang"] = {"Vampire", Vector3.new(-6132.39, 9.01, -1466.17)},
    ["Gunpowder"] = {"Pistol Billionaire", Vector3.new(-185.69, 84.71, 6103.63)},
    ["Conjured Cocoa"] = {"Chocolate Bar Battler", Vector3.new(582.83, 25.58, -12550.70)},
    ["Mini Tusk"] = {"Mythological Pirate", Vector3.new(-13456.05, 469.43, -7039.96)},
    ["Radiactive Material"] = {"Factory Staff", Vector3.new(-105.89, 72.81, -670.25)},
}

-- ==================== AUTO LOOPS ====================
local function stopThread(name)
    State[name] = false
    if State.Threads[name] then pcall(task.cancel, State.Threads[name]) State.Threads[name] = nil end
end

local function findNearestMob(nameFilter)
    local r = getRoot() if not r then return nil end
    local best, bd = nil, 8000
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= getChar() then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                if not nameFilter or obj.Name:find(nameFilter, 1, true) then
                    local d = (hrp.Position - r.Position).Magnitude
                    if d < bd then bd = d best = obj end
                end
            end
        end
    end
    return best
end

local function startAutoLvl()
    stopThread("AutoLvl") State.AutoLvl = true
    State.Threads.AutoLvl = task.spawn(function()
        local questCooldown = 0
        while State.AutoLvl do
            task.wait(0.3)
            pcall(function()
                local now = os.clock()
                if now > questCooldown then
                    questCooldown = now + 3
                    local lvl = getLevel()
                    local _, questName, questLvl = getQuestInfo(lvl)
                    if CommF then pcall(function() CommF:InvokeServer("StartQuest", questName, questLvl) end) end
                end
                local lvl = getLevel()
                local monName = getQuestInfo(lvl)
                local mob = findNearestMob(monName)
                if mob then
                    local hrp = mob:FindFirstChild("HumanoidRootPart")
                    if hrp then
                        if not flyTargetModel or flyTargetModel ~= mob then
                            startFly(nil, mob)
                        end
                    end
                else
                    local _, _, _, spawnPos = getQuestInfo(lvl)
                    if not flyTargetPos or (flyTargetPos - spawnPos).Magnitude > 50 then
                        startFly(spawnPos, nil)
                    end
                end
                attack()
            end)
        end
        stopFly()
    end)
end

local function startAutoMaterial()
    stopThread("AutoMaterial") State.AutoMaterial = true
    State.Threads.AutoMaterial = task.spawn(function()
        while State.AutoMaterial do
            task.wait(0.4)
            pcall(function()
                local data = MaterialData[State.SelectMaterial]
                if not data then return end
                local monName, spawnPos = data[1], data[2]
                local mob = findNearestMob(monName)
                if mob then
                    if not flyTargetModel or flyTargetModel ~= mob then startFly(nil, mob) end
                else
                    if not flyTargetPos or (flyTargetPos - spawnPos).Magnitude > 50 then startFly(spawnPos, nil) end
                end
                attack()
            end)
        end
        stopFly()
    end)
end

local function startAutoCandy()
    stopThread("AutoCandy") State.AutoCandy = true
    State.Threads.AutoCandy = task.spawn(function()
        while State.AutoCandy do
            task.wait(0.5)
            pcall(function()
                local r = getRoot() if not r then return end
                local best, bd = nil, 8000
                local keywords = {"candy", "kẹo", "sweet", "chocolate", "halloween", "eventitem", "halloween"}
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") or obj:IsA("Model") then
                        local n = obj.Name:lower()
                        for _, kw in ipairs(keywords) do
                            if n:find(kw) then
                                local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                                if part then
                                    local d = (part.Position - r.Position).Magnitude
                                    if d < bd then bd = d best = part end
                                end
                                break
                            end
                        end
                    end
                end
                if best then
                    if not flyTargetPos or (flyTargetPos - best.Position).Magnitude > 20 then
                        startFly(best.Position, nil)
                    end
                    attack()
                end
            end)
        end
        stopFly()
    end)
end

local function startAutoChest()
    stopThread("AutoChest") State.AutoChest = true
    State.Threads.AutoChest = task.spawn(function()
        while State.AutoChest do
            task.wait(0.5)
            pcall(function()
                local r = getRoot() if not r then return end
                local best, bd = nil, 5000
                for _, c in ipairs(CollectionService:GetTagged("_ChestTagged")) do
                    if not c:GetAttribute("IsDisabled") then
                        local p = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart")
                        if p then
                            local d = (p.Position - r.Position).Magnitude
                            if d < bd then bd = d best = p end
                        end
                    end
                end
                if best then
                    if not flyTargetPos or (flyTargetPos - best.Position).Magnitude > 20 then
                        startFly(best.Position, nil)
                    end
                end
            end)
        end
        stopFly()
    end)
end

-- ==================== UI ====================
local function buildUI()
    local parent
    local ok, hui = pcall(gethui)
    if ok and hui and typeof(hui) == "Instance" then
        parent = hui
    else
        parent = game:GetService("CoreGui")
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "XnhauHub_UI"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 9999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local function corner(p, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 8) c.Parent = p return c end
    local function stroke(p, col, tr, th) local s = Instance.new("UIStroke") s.Color = col or Color3.new(1,1,1) s.Transparency = tr or 0.4 s.Thickness = th or 1.2 s.Parent = p return s end

    local Main = Instance.new("Frame")
    Main.Name = "Main"
    Main.Size = UDim2.new(0, 460, 0, 320)
    Main.Position = UDim2.new(0.5, -230, 0.5, -160)
    Main.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
    Main.BackgroundTransparency = 0.35
    Main.BorderSizePixel = 0
    Main.Active = true
    Main.Parent = gui
    corner(Main, 14)
    stroke(Main, Color3.new(1,1,1), 0.4, 1.5)

    local Grad = Instance.new("UIGradient")
    Grad.Rotation = 45
    Grad.Color = ColorSequence.new(Color3.fromRGB(255,255,255), Color3.fromRGB(200,225,255), ACCENT)
    Grad.Transparency = NumberSequence.new(0.7, 0.88, 0.72)
    Grad.Parent = Main

    local Rain = Instance.new("Frame")
    Rain.Size = UDim2.new(1,0,1,0)
    Rain.BackgroundTransparency = 1
    Rain.ClipsDescendants = true
    Rain.ZIndex = 0
    Rain.Parent = Main
    task.spawn(function()
        while Rain and Rain.Parent do
            task.wait(0.1)
            if State.Rain and #Rain:GetChildren() < 35 then
                local d = Instance.new("Frame")
                d.Size = UDim2.new(0,1,0,math.random(12,24))
                d.BackgroundColor3 = Color3.new(1,1,1)
                d.BackgroundTransparency = 0.65
                d.BorderSizePixel = 0
                d.Position = UDim2.new(math.random(), 0, -0.1, 0)
                d.ZIndex = 0
                d.Parent = Rain
                local tw = TweenService:Create(d, TweenInfo.new(math.random(8,16)/10, Enum.EasingStyle.Linear), { Position = UDim2.new(d.Position.X.Scale,0,1.1,0) })
                tw:Play()
                tw.Completed:Connect(function() if d and d.Parent then d:Destroy() end end)
            end
        end
    end)

    do
        local drag, startPos, startIn
        Main.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                drag = true
                startIn = i.Position
                startPos = Main.Position
                i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then drag = false end end)
            end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - startIn
                Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
    end

    local Top = Instance.new("Frame")
    Top.Size = UDim2.new(1,0,0,40)
    Top.BackgroundTransparency = 1
    Top.Active = true
    Top.ZIndex = 2
    Top.Parent = Main

    -- Logo có fallback chữ "XN"
    local logoHolder = Instance.new("Frame")
    logoHolder.Size = UDim2.new(0,26,0,26)
    logoHolder.Position = UDim2.new(0,10,0.5,-13)
    logoHolder.BackgroundTransparency = 1
    logoHolder.ZIndex = 3
    logoHolder.Parent = Top

    local logoText = Instance.new("TextLabel")
    logoText.Size = UDim2.new(1,0,1,0)
    logoText.BackgroundTransparency = 1
    logoText.Text = "XN"
    logoText.TextColor3 = ACCENT
    logoText.TextSize = 14
    logoText.Font = Enum.Font.GothamBold
    logoText.ZIndex = 3
    logoText.Parent = logoHolder

    local logoImg = Instance.new("ImageLabel")
    logoImg.Size = UDim2.new(1,0,1,0)
    logoImg.BackgroundTransparency = 1
    logoImg.Image = LOGO
    logoImg.ScaleType = Enum.ScaleType.Fit
    logoImg.ZIndex = 4
    logoImg.Parent = logoHolder

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(0,260,1,0)
    Title.Position = UDim2.new(0,42,0,0)
    Title.BackgroundTransparency = 1
    Title.Text = "Xnhau Hub : Blox Fruits"
    Title.TextColor3 = Color3.new(1,1,1)
    Title.TextSize = 16
    Title.Font = Enum.Font.GothamBold
    Title.TextXAlignment = Enum.TextXAlignment.Left
    Title.ZIndex = 3
    Title.Parent = Top

    local MinBtn = Instance.new("TextButton")
    MinBtn.Size = UDim2.new(0,28,0,28)
    MinBtn.Position = UDim2.new(1,-36,0.5,-14)
    MinBtn.BackgroundColor3 = Color3.fromRGB(255,70,70)
    MinBtn.Text = "—"
    MinBtn.TextColor3 = Color3.new(1,1,1)
    MinBtn.TextSize = 16
    MinBtn.Font = Enum.Font.GothamBold
    MinBtn.BorderSizePixel = 0
    MinBtn.ZIndex = 3
    MinBtn.Parent = Top
    corner(MinBtn, 7)

    -- Nút nổi (logo + fallback XN)
    local OpenBtn = Instance.new("TextButton")
    OpenBtn.Size = UDim2.new(0,50,0,50)
    OpenBtn.Position = UDim2.new(0,16,0,16)
    OpenBtn.BackgroundColor3 = Color3.fromRGB(18,22,36)
    OpenBtn.BackgroundTransparency = 0.2
    OpenBtn.Text = "XN"
    OpenBtn.TextColor3 = ACCENT
    OpenBtn.TextSize = 20
    OpenBtn.Font = Enum.Font.GothamBold
    OpenBtn.Visible = false
    OpenBtn.ZIndex = 10
    OpenBtn.Parent = gui
    corner(OpenBtn, 25)
    stroke(OpenBtn, ACCENT, 0.2, 2)

    local OpenLogo = Instance.new("ImageLabel")
    OpenLogo.Size = UDim2.new(0,40,0,40)
    OpenLogo.Position = UDim2.new(0.5,-20,0.5,-20)
    OpenLogo.BackgroundTransparency = 1
    OpenLogo.Image = LOGO
    OpenLogo.ScaleType = Enum.ScaleType.Fit
    OpenLogo.ZIndex = 11
    OpenLogo.Parent = OpenBtn

    MinBtn.MouseButton1Click:Connect(function() Main.Visible = false OpenBtn.Visible = true end)
    OpenBtn.MouseButton1Click:Connect(function() Main.Visible = true OpenBtn.Visible = false end)

    local Side = Instance.new("Frame")
    Side.Size = UDim2.new(0,105,1,-48)
    Side.Position = UDim2.new(0,8,0,42)
    Side.BackgroundTransparency = 1
    Side.ZIndex = 2
    Side.Parent = Main
    local SL = Instance.new("UIListLayout")
    SL.Padding = UDim.new(0,5)
    SL.SortOrder = Enum.SortOrder.LayoutOrder
    SL.Parent = Side

    local Content = Instance.new("Frame")
    Content.Size = UDim2.new(1,-120,1,-50)
    Content.Position = UDim2.new(0,116,0,42)
    Content.BackgroundTransparency = 1
    Content.ZIndex = 2
    Content.Parent = Main

    local Pages, TabBtns = {}, {}

    local function makePage(n)
        local p = Instance.new("ScrollingFrame")
        p.Size = UDim2.new(1,0,1,0)
        p.BackgroundTransparency = 1
        p.BorderSizePixel = 0
        p.ScrollBarThickness = 2
        p.AutomaticCanvasSize = Enum.AutomaticSize.Y
        p.CanvasSize = UDim2.new(0,0,0,0)
        p.Visible = false
        p.ZIndex = 2
        p.Parent = Content
        local l = Instance.new("UIListLayout")
        l.Padding = UDim.new(0,6)
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Parent = p
        Pages[n] = p
        return p
    end

    local function makeTab(n, txt, ord)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1,0,0,32)
        b.BackgroundColor3 = GRAY
        b.BackgroundTransparency = 0.15
        b.Text = txt
        b.TextColor3 = Color3.new(1,1,1)
        b.TextSize = 13
        b.Font = Enum.Font.GothamBold
        b.BorderSizePixel = 0
        b.LayoutOrder = ord
        b.ZIndex = 3
        b.Parent = Side
        corner(b, 7)
        TabBtns[n] = b
        b.MouseButton1Click:Connect(function()
            for k, pg in pairs(Pages) do
                pg.Visible = (k == n)
                if TabBtns[k] then TabBtns[k].BackgroundColor3 = (k == n) and ACCENT or GRAY end
            end
        end)
    end

    local function addToggle(pg, txt, def, cb)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1,-4,0,36)
        f.BackgroundColor3 = Color3.fromRGB(30,34,50)
        f.BackgroundTransparency = 0.35
        f.BorderSizePixel = 0
        f.ZIndex = 3
        f.Parent = pg
        corner(f, 7)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1,-50,1,0)
        l.Position = UDim2.new(0,10,0,0)
        l.BackgroundTransparency = 1
        l.Text = txt
        l.TextColor3 = Color3.new(1,1,1)
        l.TextSize = 13
        l.Font = Enum.Font.Gotham
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.ZIndex = 4
        l.Parent = f
        local sw = Instance.new("Frame")
        sw.Size = UDim2.new(0,36,0,18)
        sw.Position = UDim2.new(1,-44,0.5,-9)
        sw.BackgroundColor3 = GRAY
        sw.BorderSizePixel = 0
        sw.ZIndex = 4
        sw.Parent = f
        corner(sw, 9)
        local dot = Instance.new("Frame")
        dot.Size = UDim2.new(0,14,0,14)
        dot.Position = UDim2.new(0,2,0.5,-7)
        dot.BackgroundColor3 = Color3.new(1,1,1)
        dot.BorderSizePixel = 0
        dot.ZIndex = 5
        dot.Parent = sw
        corner(dot, 7)
        local on = def or false
        local function set(v)
            on = v
            sw.BackgroundColor3 = v and ACCENT or GRAY
            dot.Position = v and UDim2.new(1,-16,0.5,-7) or UDim2.new(0,2,0.5,-7)
        end
        set(on)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1,0,1,0)
        b.BackgroundTransparency = 1
        b.Text = ""
        b.ZIndex = 5
        b.Parent = f
        b.MouseButton1Click:Connect(function()
            set(not on)
            if cb then pcall(cb, on) end
        end)
        return f
    end

    local function addBtn(pg, txt, cb)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1,-4,0,32)
        b.BackgroundColor3 = GRAY
        b.Text = txt
        b.TextColor3 = Color3.new(1,1,1)
        b.TextSize = 13
        b.Font = Enum.Font.GothamBold
        b.BorderSizePixel = 0
        b.ZIndex = 3
        b.Parent = pg
        corner(b, 7)
        b.MouseButton1Click:Connect(function()
            b.BackgroundColor3 = ACCENT
            if cb then pcall(cb) end
            task.delay(0.35, function() if b and b.Parent then b.BackgroundColor3 = GRAY end end)
        end)
        return b
    end

    local function addSlider(pg, txt, mn, mx, def, cb)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1,-4,0,46)
        f.BackgroundColor3 = Color3.fromRGB(30,34,50)
        f.BackgroundTransparency = 0.35
        f.BorderSizePixel = 0
        f.ZIndex = 3
        f.Parent = pg
        corner(f, 7)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1,-60,0,16)
        l.Position = UDim2.new(0,10,0,4)
        l.BackgroundTransparency = 1
        l.Text = txt
        l.TextColor3 = Color3.new(1,1,1)
        l.TextSize = 12
        l.Font = Enum.Font.Gotham
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.ZIndex = 4
        l.Parent = f
        local vl = Instance.new("TextLabel")
        vl.Size = UDim2.new(0,50,0,16)
        vl.Position = UDim2.new(1,-56,0,4)
        vl.BackgroundTransparency = 1
        vl.Text = tostring(def)
        vl.TextColor3 = ACCENT
        vl.TextSize = 12
        vl.Font = Enum.Font.GothamBold
        vl.TextXAlignment = Enum.TextXAlignment.Right
        vl.ZIndex = 4
        vl.Parent = f
        local tr = Instance.new("Frame")
        tr.Size = UDim2.new(1,-20,0,7)
        tr.Position = UDim2.new(0,10,0,28)
        tr.BackgroundColor3 = GRAY
        tr.BorderSizePixel = 0
        tr.ZIndex = 4
        tr.Parent = f
        corner(tr, 4)
        local fl = Instance.new("Frame")
        fl.Size = UDim2.new((def-mn)/(mx-mn),0,1,0)
        fl.BackgroundColor3 = ACCENT
        fl.BorderSizePixel = 0
        fl.ZIndex = 5
        fl.Parent = tr
        corner(fl, 4)
        local val = def
        local function upd(v)
            val = math.clamp(v,mn,mx)
            fl.Size = UDim2.new((val-mn)/(mx-mn),0,1,0)
            vl.Text = tostring(math.floor(val))
            if cb then pcall(cb,val) end
        end
        local dr = false
        tr.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dr = true
                upd(mn + math.clamp((i.Position.X - tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1)*(mx-mn))
            end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if dr and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                upd(mn + math.clamp((i.Position.X - tr.AbsolutePosition.X)/tr.AbsoluteSize.X,0,1)*(mx-mn))
            end
        end)
        UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dr = false
            end
        end)
        return f
    end

    local function addTP(pg, name, pos)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1,-4,0,32)
        b.BackgroundColor3 = GRAY
        b.Text = "TP: " .. name
        b.TextColor3 = Color3.new(1,1,1)
        b.TextSize = 13
        b.Font = Enum.Font.Gotham
        b.BorderSizePixel = 0
        b.ZIndex = 3
        b.Parent = pg
        corner(b, 7)
        local act = false
        b.MouseButton1Click:Connect(function()
            if act then
                stopFly()
                act = false
                b.BackgroundColor3 = GRAY
                return
            end
            act = true
            b.BackgroundColor3 = ACCENT
            requestEntrance(pos)
            startFly(pos, nil, function()
                if act then
                    act = false
                    b.BackgroundColor3 = GRAY
                end
            end)
        end)
    end

    local pMain = makePage("Main")
    local pFarm = makePage("Farm")
    local pESP  = makePage("ESP")
    local pTP   = makePage("TP")
    local pUtil = makePage("Util")
    local pCfg  = makePage("Cfg")

    makeTab("Main", "⚡ Chính", 1)
    makeTab("Farm", "🌾 Farm", 2)
    makeTab("ESP",  "👁 ESP",  3)
    makeTab("TP",   "🗺 Tele", 4)
    makeTab("Util", "🧰 Tiện ích", 5)
    makeTab("Cfg",  "⚙ Cài đặt", 6)

    addBtn(pMain, "🚀 Fix Lag", fixLag)
    addToggle(pMain, "Noclip (Đứng trên nền)", false, setNoClip)
    addSlider(pMain, "Speed", 16, 300, 16, function(v) State.Speed = v end)
    addSlider(pMain, "Jump", 50, 500, 50, function(v) State.Jump = v end)
    addBtn(pMain, "Reset nhân vật", function() local h = getHum() if h then h.Health = 0 end end)
    addBtn(pMain, "TP về Spawn", function()
        requestEntrance(Vector3.new(0,100,0))
        startFly(Vector3.new(0,100,0), nil)
    end)

    addToggle(pFarm, "Auto Farm Level", false, function(v)
        if v then startAutoLvl() else stopThread("AutoLvl") stopFly() end
    end)
    addToggle(pFarm, "Auto Farm Kẹo", false, function(v)
        if v then startAutoCandy() else stopThread("AutoCandy") stopFly() end
    end)
    addToggle(pFarm, "Auto Farm Material", false, function(v)
        if v then startAutoMaterial() else stopThread("AutoMaterial") stopFly() end
    end)
    addToggle(pFarm, "Auto Chest", false, function(v)
        if v then startAutoChest() else stopThread("AutoChest") stopFly() end
    end)

    local MaterialList = {"Leather + Scrap Metal", "Magma Ore", "Fish Tail", "Angel Wings", "Mystic Droplet", "Vampire Fang", "Gunpowder", "Conjured Cocoa", "Mini Tusk", "Radiactive Material"}
    local matBtn = addBtn(pFarm, "Material: " .. State.SelectMaterial, function()
        local idx = 1
        for i, v in ipairs(MaterialList) do if v == State.SelectMaterial then idx = i break end end
        idx = idx % #MaterialList + 1
        State.SelectMaterial = MaterialList[idx]
        matBtn.Text = "Material: " .. State.SelectMaterial
    end)

    addToggle(pESP, "ESP Mob (Xuyên đảo + HP)", false, function(v)
        State.ESPMob = v
        if not v then
            for k in pairs(State.ESPObjects) do
                if type(k) == "Instance" and k:IsA("Model") and not Players:GetPlayerFromCharacter(k) then removeESP(k) end
            end
        end
    end)
    addToggle(pESP, "ESP Player (Xuyên đảo + HP)", false, function(v)
        State.ESPPlayer = v
        if not v then for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then removeESP(p) end end end
    end)
    addBtn(pESP, "Xóa toàn bộ ESP", function()
        State.ESPMob = false
        State.ESPPlayer = false
        for k in pairs(State.ESPObjects) do removeESP(k) end
    end)

    local sea = getSea()
    if sea == 1 then
        addTP(pTP, "Main Island", Vector3.new(0,100,0))
        addTP(pTP, "Pirate Village", Vector3.new(1050,100,1600))
        addTP(pTP, "Desert", Vector3.new(2400,100,1800))
        addTP(pTP, "Snow Island", Vector3.new(1300,100,-1500))
        addTP(pTP, "Marine Ford", Vector3.new(-1300,100,-2600))
        addTP(pTP, "Jungle", Vector3.new(-1600,50,150))
        addTP(pTP, "Sky Area", Vector3.new(-4607,872,-1667))
        addTP(pTP, "Underwater City", Vector3.new(61163,11,1819))
    elseif sea == 2 then
        addTP(pTP, "Kingdom of Rose", Vector3.new(-500,100,6000))
        addTP(pTP, "Fountain City", Vector3.new(5500,100,-1500))
        addTP(pTP, "Temple of Time", Vector3.new(28310,14895,109))
        addTP(pTP, "Graveyard", Vector3.new(-6000,50,-1500))
        addTP(pTP, "Snow Mountain", Vector3.new(600,400,-5372))
        addTP(pTP, "Forgotten Island", Vector3.new(-3054,235,-10142))
    else
        addTP(pTP, "Pirate Port", Vector3.new(-450,107,5950))
        addTP(pTP, "Deep Forest", Vector3.new(-13234,331,-7625))
        addTP(pTP, "Haunted Island", Vector3.new(-9479,141,5566))
        addTP(pTP, "Cake Island", Vector3.new(-2021,37,-12028))
        addTP(pTP, "Tiki Island", Vector3.new(-16547,61,-173))
    end

    addBtn(pUtil, "Server Hop", function()
        pcall(function()
            local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100"
            local res = HttpService:JSONDecode(game:HttpGet(url))
            if res and res.data then
                for _, s in ipairs(res.data) do
                    if s.playing < s.maxPlayers and s.id ~= game.JobId then
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP)
                        return
                    end
                end
            end
        end)
    end)
    addBtn(pUtil, "Rejoin Server", function()
        pcall(function() TeleportService:Teleport(game.PlaceId, LP) end)
    end)
    addBtn(pUtil, "Mua Geppo", function()
        if CommF then pcall(function() CommF:InvokeServer("BuyHaki", "Geppo") end) end
    end)
    addBtn(pUtil, "Mua Buso Haki", function()
        if CommF then pcall(function() CommF:InvokeServer("Buso") end) end
    end)
    addBtn(pUtil, "Mua Soru", function()
        if CommF then pcall(function() CommF:InvokeServer("BuyHaki", "Soru") end) end
    end)
    addBtn(pUtil, "Reset Stats", function()
        if CommF then pcall(function() CommF:InvokeServer("ResetStats") end) end
    end)

    addSlider(pCfg, "Tốc độ bay", 100, 800, 220, function(v) State.TeleSpeed = v end)
    addSlider(pCfg, "Độ trong phông kính", 20, 90, 65, function(v)
        Main.BackgroundTransparency = 1 - (v / 100)
    end)
    addToggle(pCfg, "Mưa đổ", true, function(v) State.Rain = v end)
    addToggle(pCfg, "Blur hậu cảnh", true, function(v)
        State.Blur = v
        if not State._blur then
            State._blur = Instance.new("BlurEffect")
            State._blur.Name = "XnhauBlur"
            State._blur.Size = 8
            State._blur.Parent = Lighting
        end
        State._blur.Enabled = v
    end)
    addBtn(pCfg, "Ẩn / Hiện UI", function()
        Main.Visible = not Main.Visible
        OpenBtn.Visible = not Main.Visible
    end)

    if TabBtns["Main"] then TabBtns["Main"].BackgroundColor3 = ACCENT end
    if Pages["Main"] then Pages["Main"].Visible = true end

    return gui, Main, OpenBtn
end

local okUI, errUI = pcall(buildUI)
if not okUI then
    warn("[Xnhau Hub] Lỗi khi dựng UI: " .. tostring(errUI))
end

LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

print("[Xnhau Hub] Đã tải! Sea: " .. getSea() .. " | Logo: " .. LOGO)
