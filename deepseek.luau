--[[
    Xnhau Hub | Blox Fruits
    Logo: rbxassetid://103851320315196
    Sửa: UI hiện chắc chắn, bay thực sự bằng BodyVelocity,
    Auto Farm/ESP/Speed hoạt động, nút TP xám->xanh->xám.
--]]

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
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local LOGO = "rbxassetid://103851320315196"
local ACCENT = Color3.fromRGB(45, 170, 255)
local GRAY = Color3.fromRGB(70, 75, 95)

local CommF
pcall(function()
    CommF = RepStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5)
end)

-- Xoá UI cũ nếu chạy lại
pcall(function() local o = CoreGui:FindFirstChild("XnhauHub_UI") if o then o:Destroy() end end)
pcall(function() if gethui then local o = gethui():FindFirstChild("XnhauHub_UI") if o then o:Destroy() end end end)

-- ==================== STATE ====================
local State = {
    Speed = 16,
    Jump = 50,
    TeleSpeed = 220,
    NoClip = false,
    ESPMob = false,
    ESPPlayer = false,
    AutoLvl = false,
    AutoCandy = false,
    AutoMaterial = false,
    AutoChest = false,
    SelectMaterial = "Leather + Scrap Metal",
    Rain = true,
    Blur = true,
    ESP = {},
    Threads = {},
    FlyBV = nil,
    FlyBG = nil,
    FlyConn = nil,
    FlyTargetPos = nil,
    FlyTargetModel = nil,
    FlyOnDone = nil,
    _blur = nil,
}

-- ==================== SEA ====================
local function getSea()
    local id = game.PlaceId
    if id == 2753915549 or id == 85211729168715 then return 1 end
    if id == 4442272183 or id == 79091703265657 then return 2 end
    if id == 7449423635 or id == 100117331123089 then return 3 end
    return 1
end

-- ==================== HELPERS ====================
local function getChar() return LP.Character or LP.CharacterAdded:Wait() end
local function getRoot() local c = LP.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum() local c = LP.Character return c and c:FindFirstChildOfClass("Humanoid") end

local function requestEntrance(pos)
    if CommF then pcall(function() CommF:InvokeServer("requestEntrance", pos) end) end
end

local function attack()
    local c = LP.Character if not c then return end
    for _, t in ipairs(c:GetChildren()) do
        if t:IsA("Tool") then pcall(function() t:Activate() end) end
    end
    pcall(function() VirtualUser:CaptureController() VirtualUser:ClickButton1(Vector2.new()) end)
end

-- ==================== SPEED/JUMP MỖI FRAME ====================
RunService.Heartbeat:Connect(function()
    local h = getHum()
    if h then
        if h.WalkSpeed ~= State.Speed then h.WalkSpeed = State.Speed end
        if h.JumpPower ~= State.Jump then h.JumpPower = State.Jump end
        if not h.UseJumpPower then h.UseJumpPower = true end
    end
end)

-- ==================== FLY BẰNG BODYVELOCITY ====================
local function stopFly()
    if State.FlyConn then State.FlyConn:Disconnect() State.FlyConn = nil end
    if State.FlyBV then pcall(function() State.FlyBV:Destroy() end) State.FlyBV = nil end
    if State.FlyBG then pcall(function() State.FlyBG:Destroy() end) State.FlyBG = nil end
    State.FlyTargetPos = nil
    State.FlyTargetModel = nil
    local cb = State.FlyOnDone
    State.FlyOnDone = nil
    if cb then pcall(cb) end
end

local function startFly(pos, model, onDone)
    local root = getRoot()
    if not root then return end
    stopFly()
    State.FlyTargetPos = pos
    State.FlyTargetModel = model
    State.FlyOnDone = onDone

    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
    bv.Velocity = Vector3.zero
    bv.Parent = root
    State.FlyBV = bv

    local bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
    bg.P = 1e5
    bg.D = 500
    bg.Parent = root
    State.FlyBG = bg

    State.FlyConn = RunService.Heartbeat:Connect(function()
        local r = getRoot()
        if not r or not State.FlyBV then stopFly() return end

        local target
        if State.FlyTargetModel and State.FlyTargetModel.Parent then
            local hrp = State.FlyTargetModel:FindFirstChild("HumanoidRootPart")
            local hum = State.FlyTargetModel:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                target = hrp.Position
            end
        elseif State.FlyTargetPos then
            target = State.FlyTargetPos
        end

        if not target then stopFly() return end

        local dir = target - r.Position
        local dist = dir.Magnitude
        if dist < 12 then stopFly() return end

        State.FlyBV.Velocity = dir.Unit * State.TeleSpeed
        State.FlyBG.CFrame = CFrame.new(r.Position, target)
    end)
end

-- ==================== FIX LAG ====================
local function fixLag()
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.EnvironmentDiffuseScale = 0
        Lighting.EnvironmentSpecularScale = 0
        for _, v in ipairs(Lighting:GetChildren()) do
            if v:IsA("PostEffect") then v.Enabled = false end
        end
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
    if not on then
        local c = LP.Character
        if c then for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") then p.CanCollide = true end end end
        return
    end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    noclipConn = RunService.Heartbeat:Connect(function()
        local c = LP.Character if not c then return end
        rp.FilterDescendantsInstances = {c}
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
        local r = c:FindFirstChild("HumanoidRootPart")
        if r and not State.FlyBV then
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

-- ==================== ESP ====================
local function removeESP(key)
    local e = State.ESP[key]
    if not e then return end
    pcall(function() if e.gui and e.gui.Parent then e.gui:Destroy() end end)
    State.ESP[key] = nil
end

local function createESP(key, hrp, color)
    removeESP(key)
    local gui = Instance.new("BillboardGui")
    gui.Name = "XnhauESP"
    gui.Adornee = hrp
    gui.Size = UDim2.new(0, 150, 0, 42)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 100000
    gui.Parent = hrp

    local n = Instance.new("TextLabel", gui)
    n.BackgroundTransparency = 1
    n.Size = UDim2.new(1, 0, 0, 20)
    n.TextColor3 = color
    n.TextStrokeTransparency = 0.3
    n.TextScaled = true
    n.Font = Enum.Font.GothamBold

    local hp = Instance.new("TextLabel", gui)
    hp.BackgroundTransparency = 1
    hp.Size = UDim2.new(1, 0, 0, 18)
    hp.Position = UDim2.new(0, 0, 0.5, 0)
    hp.TextColor3 = Color3.fromRGB(100, 255, 100)
    hp.TextStrokeTransparency = 0.3
    hp.TextScaled = true

    State.ESP[key] = { gui = gui, name = n, hp = hp, hrp = hrp }
end

local function updateESP()
    local root = getRoot()
    if not root then return end

    if State.ESPMob then
        local keep = {}
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Model") and obj ~= LP.Character then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                    keep[obj] = true
                    local e = State.ESP[obj]
                    if not e or e.hrp ~= hrp then
                        createESP(obj, hrp, Color3.fromRGB(255, 75, 75))
                        e = State.ESP[obj]
                    end
                    if e then
                        local d = math.floor((hrp.Position - root.Position).Magnitude)
                        e.name.Text = obj.Name .. " [" .. d .. "m]"
                        e.hp.Text = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
                    end
                end
            end
        end
        for k, e in pairs(State.ESP) do
            if type(k) == "Instance" and k:IsA("Model") and not keep[k] and not Players:GetPlayerFromCharacter(k) then
                removeESP(k)
            end
        end
    end

    if State.ESPPlayer then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    local e = State.ESP[p]
                    if not e or e.hrp ~= hrp then
                        createESP(p, hrp, Color3.fromRGB(75, 255, 130))
                        e = State.ESP[p]
                    end
                    if e then
                        local d = math.floor((hrp.Position - root.Position).Magnitude)
                        e.name.Text = p.Name .. " [" .. d .. "m]"
                        e.hp.Text = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
                    end
                end
            end
        end
    end
end

task.spawn(function()
    while true do task.wait(0.35) pcall(updateESP) end
end)

-- ==================== QUEST & MATERIAL ====================
local QuestData = {
    {1,9,"Bandit","BanditQuest1",1,Vector3.new(1045.96,27.00,1560.82)},
    {10,14,"Monkey","JungleQuest",1,Vector3.new(-1448.52,67.85,11.47)},
    {15,29,"Gorilla","JungleQuest",2,Vector3.new(-1129.88,40.46,-525.42)},
    {30,39,"Pirate","BuggyQuest1",1,Vector3.new(-1103.51,13.75,3896.09)},
    {40,59,"Brute","BuggyQuest1",2,Vector3.new(-1140.08,14.81,4322.92)},
    {60,74,"Desert Bandit","DesertQuest",1,Vector3.new(924.80,6.45,4481.59)},
    {75,89,"Desert Officer","DesertQuest",2,Vector3.new(1608.28,8.61,4371.01)},
    {90,99,"Snow Bandit","SnowQuest",1,Vector3.new(1354.35,87.27,-1393.95)},
    {100,119,"Snowman","SnowQuest",2,Vector3.new(1201.64,144.58,-1550.07)},
    {120,149,"Chief Petty Officer","MarineQuest2",1,Vector3.new(-4881.23,22.65,4273.75)},
    {150,174,"Sky Bandit","SkyQuest",1,Vector3.new(-4953.21,295.74,-2899.23)},
    {175,189,"Dark Master","SkyQuest",2,Vector3.new(-5259.84,391.40,-2229.04)},
    {190,209,"Prisoner","PrisonerQuest",1,Vector3.new(5098.97,-0.32,474.24)},
    {210,249,"Dangerous Prisoner","PrisonerQuest",2,Vector3.new(5654.56,15.63,866.30)},
    {250,274,"Toga Warrior","ColosseumQuest",1,Vector3.new(-1820.21,51.68,-2740.67)},
    {275,299,"Gladiator","ColosseumQuest",2,Vector3.new(-1292.84,56.38,-3339.03)},
    {300,324,"Military Soldier","MagmaQuest",1,Vector3.new(-5411.16,11.08,8454.29)},
    {325,374,"Military Spy","MagmaQuest",2,Vector3.new(-5802.87,86.26,8828.86)},
    {375,399,"Fishman Warrior","FishmanQuest",1,Vector3.new(60878.30,18.48,1543.76)},
    {400,449,"Fishman Commando","FishmanQuest",2,Vector3.new(61922.63,18.48,1493.93)},
    {450,474,"God's Guard","SkyExp1Quest",1,Vector3.new(-4710.04,845.28,-1927.31)},
    {475,524,"Shanda","SkyExp1Quest",2,Vector3.new(-7678.49,5566.40,-497.22)},
    {525,549,"Royal Squad","SkyExp2Quest",1,Vector3.new(-7624.25,5658.13,-1467.35)},
    {550,624,"Royal Soldier","SkyExp2Quest",2,Vector3.new(-7836.75,5645.66,-1790.62)},
    {625,649,"Galley Pirate","FountainQuest",1,Vector3.new(5551.02,78.90,3930.41)},
    {650,699,"Galley Captain","FountainQuest",2,Vector3.new(5441.95,42.50,4950.09)},
    {700,724,"Raider","Area1Quest",1,Vector3.new(-728.33,52.78,2345.77)},
    {725,774,"Mercenary","Area1Quest",2,Vector3.new(-1004.32,80.16,1424.62)},
    {775,799,"Swan Pirate","Area2Quest",1,Vector3.new(1068.66,137.61,1322.11)},
    {800,874,"Factory Staff","Area2Quest",2,Vector3.new(73.08,81.86,-27.47)},
    {875,899,"Marine Lieutenant","MarineQuest3",1,Vector3.new(-2821.37,75.90,-3070.09)},
    {900,949,"Marine Captain","MarineQuest3",2,Vector3.new(-1861.23,80.18,-3254.70)},
    {950,974,"Zombie","ZombieQuest",1,Vector3.new(-5657.78,78.97,-928.69)},
    {975,999,"Vampire","ZombieQuest",2,Vector3.new(-6037.67,32.18,-1340.66)},
    {1000,1049,"Snow Trooper","SnowMountainQuest",1,Vector3.new(549.15,427.39,-5563.70)},
    {1050,1099,"Winter Warrior","SnowMountainQuest",2,Vector3.new(1142.75,475.64,-5199.42)},
    {1100,1124,"Lab Subordinate","IceSideQuest",1,Vector3.new(-5707.47,15.95,-4513.39)},
    {1125,1174,"Horned Warrior","IceSideQuest",2,Vector3.new(-6341.37,15.95,-5723.16)},
    {1175,1199,"Magma Ninja","FireSideQuest",1,Vector3.new(-5449.67,76.66,-5808.20)},
    {1200,1249,"Lava Pirate","FireSideQuest",2,Vector3.new(-5213.33,49.74,-4701.45)},
    {1250,1274,"Ship Deckhand","ShipQuest1",1,Vector3.new(1212.01,150.79,33059.25)},
    {1275,1299,"Ship Engineer","ShipQuest1",2,Vector3.new(919.48,43.54,32779.97)},
    {1300,1324,"Ship Steward","ShipQuest2",1,Vector3.new(919.44,129.56,33436.04)},
    {1325,1349,"Ship Officer","ShipQuest2",2,Vector3.new(1036.02,181.44,33315.73)},
    {1350,1374,"Arctic Warrior","FrostQuest",1,Vector3.new(5966.25,62.97,-6179.38)},
    {1375,1424,"Snow Lurker","FrostQuest",2,Vector3.new(5407.07,69.19,-6880.88)},
    {1425,1449,"Sea Soldier","ForgottenQuest",1,Vector3.new(-3028.22,64.67,-9775.43)},
    {1450,1499,"Water Fighter","ForgottenQuest",2,Vector3.new(-3352.90,285.02,-10534.84)},
    {1500,1524,"Pirate Millionaire","PiratePortQuest",1,Vector3.new(-245.99,47.31,5584.10)},
    {1525,1574,"Pistol Billionaire","PiratePortQuest",2,Vector3.new(-54.81,83.77,5947.84)},
}

local MaterialData = {
    ["Leather + Scrap Metal"] = {"Pirate", Vector3.new(-967.43,13.60,4034.25)},
    ["Magma Ore"] = {"Military Soldier", Vector3.new(-5565.60,9.10,8327.57)},
    ["Fish Tail"] = {"Fishman Warrior", Vector3.new(60943.90,17.95,1744.11)},
    ["Angel Wings"] = {"Royal Soldier", Vector3.new(-7759.46,5606.94,-1862.70)},
    ["Mystic Droplet"] = {"Water Fighter", Vector3.new(-3331.70,239.14,-10553.36)},
    ["Vampire Fang"] = {"Vampire", Vector3.new(-6132.39,9.01,-1466.17)},
    ["Gunpowder"] = {"Pistol Billionaire", Vector3.new(-185.69,84.71,6103.63)},
    ["Conjured Cocoa"] = {"Chocolate Bar Battler", Vector3.new(582.83,25.58,-12550.70)},
    ["Mini Tusk"] = {"Mythological Pirate", Vector3.new(-13456.05,469.43,-7039.96)},
    ["Radiactive Material"] = {"Factory Staff", Vector3.new(-105.89,72.81,-670.25)},
}

local function getLevel()
    local ok, v = pcall(function() return LP.Data.Level.Value end)
    return (ok and v) or 1
end

local function getQuestInfo(lvl)
    for _, q in ipairs(QuestData) do
        if lvl >= q[1] and lvl <= q[2] then return q[3], q[4], q[5], q[6] end
    end
    return "Bandit", "BanditQuest1", 1, Vector3.new(1045.96, 27.00, 1560.82)
end

local function findNearestMob(nameFilter)
    local r = getRoot()
    if not r then return nil end
    local best, bd = nil, 8000
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and obj ~= LP.Character then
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

local function stopThread(name)
    State[name] = false
    if State.Threads[name] then
        pcall(task.cancel, State.Threads[name])
        State.Threads[name] = nil
    end
end

local function startAutoLvl()
    stopThread("AutoLvl")
    State.AutoLvl = true
    State.Threads.AutoLvl = task.spawn(function()
        local cd = 0
        while State.AutoLvl do
            task.wait(0.3)
            pcall(function()
                local now = os.clock()
                if now > cd then
                    cd = now + 3
                    local lvl = getLevel()
                    local _, qName, qLvl = getQuestInfo(lvl)
                    if CommF then pcall(function() CommF:InvokeServer("StartQuest", qName, qLvl) end) end
                end
                local lvl = getLevel()
                local monName = getQuestInfo(lvl)
                local mob = findNearestMob(monName)
                if mob then
                    if not State.FlyTargetModel or State.FlyTargetModel ~= mob then
                        startFly(nil, mob)
                    end
                else
                    local _, _, _, pos = getQuestInfo(lvl)
                    if not State.FlyTargetPos or (State.FlyTargetPos - pos).Magnitude > 50 then
                        startFly(pos, nil)
                    end
                end
                attack()
            end)
        end
        stopFly()
    end)
end

local function startAutoMaterial()
    stopThread("AutoMaterial")
    State.AutoMaterial = true
    State.Threads.AutoMaterial = task.spawn(function()
        while State.AutoMaterial do
            task.wait(0.4)
            pcall(function()
                local data = MaterialData[State.SelectMaterial]
                if not data then return end
                local monName, spawnPos = data[1], data[2]
                local mob = findNearestMob(monName)
                if mob then
                    if not State.FlyTargetModel or State.FlyTargetModel ~= mob then
                        startFly(nil, mob)
                    end
                else
                    if not State.FlyTargetPos or (State.FlyTargetPos - spawnPos).Magnitude > 50 then
                        startFly(spawnPos, nil)
                    end
                end
                attack()
            end)
        end
        stopFly()
    end)
end

local function startAutoCandy()
    stopThread("AutoCandy")
    State.AutoCandy = true
    State.Threads.AutoCandy = task.spawn(function()
        while State.AutoCandy do
            task.wait(0.5)
            pcall(function()
                local r = getRoot()
                if not r then return end
                local best, bd = nil, 8000
                local kws = {"candy", "kẹo", "sweet", "chocolate", "halloween", "eventitem"}
                for _, obj in ipairs(workspace:GetDescendants()) do
                    if obj:IsA("BasePart") or obj:IsA("Model") then
                        local n = obj.Name:lower()
                        for _, kw in ipairs(kws) do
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
                    if not State.FlyTargetPos or (State.FlyTargetPos - best.Position).Magnitude > 20 then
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
    stopThread("AutoChest")
    State.AutoChest = true
    State.Threads.AutoChest = task.spawn(function()
        while State.AutoChest do
            task.wait(0.5)
            pcall(function()
                local r = getRoot()
                if not r then return end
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
                    if not State.FlyTargetPos or (State.FlyTargetPos - best.Position).Magnitude > 20 then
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
        parent = CoreGui
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = "XnhauHub_UI"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 9999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local function corner(p, r)
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, r or 8)
        c.Parent = p
        return c
    end
    local function stroke(p, col, tr, th)
        local s = Instance.new("UIStroke")
        s.Color = col or Color3.new(1, 1, 1)
        s.Transparency = tr or 0.4
        s.Thickness = th or 1.2
        s.Parent = p
        return s
    end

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
    stroke(Main, Color3.new(1, 1, 1), 0.4, 1.5)

    local Grad = Instance.new("UIGradient")
    Grad.Rotation = 45
    Grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 225, 255), ACCENT)
    Grad.Transparency = NumberSequence.new(0.7, 0.88, 0.72)
    Grad.Parent = Main

    -- Mưa
    local Rain = Instance.new("Frame")
    Rain.Size = UDim2.new(1, 0, 1, 0)
    Rain.BackgroundTransparency = 1
    Rain.ClipsDescendants = true
    Rain.ZIndex = 0
    Rain.Parent = Main
    task.spawn(function()
        while Rain and Rain.Parent do
            task.wait(0.1)
            if State.Rain and #Rain:GetChildren() < 35 then
                local d = Instance.new("Frame")
                d.Size = UDim2.new(0, 1, 0, math.random(12, 24))
                d.BackgroundColor3 = Color3.new(1, 1, 1)
                d.BackgroundTransparency = 0.65
                d.BorderSizePixel = 0
                d.Position = UDim2.new(math.random(), 0, -0.1, 0)
                d.ZIndex = 0
                d.Parent = Rain
                local tw = TweenService:Create(d, TweenInfo.new(math.random(8, 16) / 10, Enum.EasingStyle.Linear), {
                    Position = UDim2.new(d.Position.X.Scale, 0, 1.1, 0),
                })
                tw:Play()
                tw.Completed:Connect(function() if d and d.Parent then d:Destroy() end end)
            end
        end
    end)

    -- Kéo thả
    do
        local drag, startPos, startIn
        Main.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                drag = true
                startIn = i.Position
                startPos = Main.Position
                i.Changed:Connect(function()
                    if i.UserInputState == Enum.UserInputState.End then drag = false end
                end)
            end
        end)
        UserInputService.InputChanged:Connect(function(i)
            if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                local d = i.Position - startIn
                Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end)
    end

    -- TopBar
    local Top = Instance.new("Frame")
    Top.Size = UDim2.new(1, 0, 0, 40)
    Top.BackgroundTransparency = 1
    Top.Active = true
    Top.ZIndex = 2
    Top.Parent = Main

    local logoHolder = Instance.new("Frame")
    logoHolder.Size = UDim2.new(0, 26, 0, 26)
    logoHolder.Position = UDim2.new(0, 10, 0.5, -13)
    logoHolder.BackgroundTransparency = 1
    logoHolder.ZIndex = 3
    logoHolder.Parent = Top

    local logoText = Instance.new("TextLabel")
    logoText.Size = UDim2.new(1, 0, 1, 0)
    logoText.BackgroundTransparency = 1
    logoText.Text = "XN"
    logoText.TextColor3 = ACCENT
    logoText.TextSize = 14
    logoText.Font = Enum.Font.GothamBold
    logoText.ZIndex = 3
    logoText.Parent = logoHolder

    local logoImg = Instance.new("ImageLabel")
    logoImg.Size = UDim2.new(1, 0, 1, 0)
    logoImg.BackgroundTransparency = 1
    logoImg.Image = LOGO
    logoImg.ScaleType = Enum.ScaleType.Fit
    logoImg.ZIndex = 4
    logoImg.Parent = logoHolder

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(0, 260, 1, 0)
    Title.Position
