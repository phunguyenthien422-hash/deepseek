--[[
    Xnhau Hub | Blox Fruits (PC Edition)
    Logo: rbxassetid://103851320315196
    Giao diện: Kính trong suốt + Mưa rơi
    Chức năng: Fix Lag, Speed/Jump Slider, Noclip đứng trên nền,
    ESP Mob/Player (Highlight + Drawing/Billboard xuyên đảo, HP, tên),
    Teleport theo Sea (tốc độ 220), Auto Farm Level, Auto Farm Kẹo,
    Auto Chest, Anti-AFK, TP Spawn, Reset nhân vật.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local RepStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local CoreGui = game:GetService("CoreGui")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local LOGO = "rbxassetid://103851320315196"
local ACCENT = Color3.fromRGB(45, 170, 255)
local GRAY = Color3.fromRGB(65, 70, 90)

-- Xoá UI cũ nếu chạy lại
pcall(function()
    local old = CoreGui:FindFirstChild("XnhauHub_UI")
    if old then old:Destroy() end
end)
pcall(function()
    if gethui then
        local old = gethui():FindFirstChild("XnhauHub_UI")
        if old then old:Destroy() end
    end
end)

local CommF
pcall(function()
    CommF = RepStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5)
end)

local State = {
    Speed = 16,
    Jump = 50,
    TeleSpeed = 220,
    NoClip = false,
    ESPMob = false,
    ESPPlayer = false,
    AutoLvl = false,
    AutoCandy = false,
    AutoChest = false,
    ESPObjects = {},
    Threads = {},
}

-- ==================== SEA DETECT ====================
local function getSea()
    local id = game.PlaceId
    if id == 2753915549 or id == 85211729168715 then return 1 end
    if id == 4442272183 or id == 79091703265657 then return 2 end
    if id == 7449423635 or id == 100117331123089 then return 3 end
    return 1
end

-- ==================== HELPERS ====================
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

local function applySpeedJump()
    local h = getHum()
    if h then
        h.WalkSpeed = State.Speed
        h.JumpPower = State.Jump
        h.UseJumpPower = true
    end
end

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    applySpeedJump()
end)

task.spawn(function()
    while true do
        task.wait(0.5)
        applySpeedJump()
    end
end)

local function tpTo(pos, isInstant)
    local root = getRoot()
    if not root then return end
    local cf = CFrame.new(pos) + Vector3.new(0, 3, 0)
    if isInstant then
        root.CFrame = cf
        return
    end
    local dist = (root.Position - pos).Magnitude
    local t = math.max(dist / State.TeleSpeed, 0.05)
    local tw = TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = cf })
    tw:Play()
    return tw, t
end

local function attack()
    local c = getChar()
    if not c then return end
    for _, tool in ipairs(c:GetChildren()) do
        if tool:IsA("Tool") then
            pcall(function() tool:Activate() end)
        end
    end
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton1(Vector2.new(0, 0))
    end)
end

local function requestEntrance(pos)
    if CommF then
        pcall(function() CommF:InvokeServer("requestEntrance", pos) end)
    end
end

-- ==================== FIX LAG ====================
local function fixLag()
    pcall(function()
        settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        Lighting.GlobalShadows = false
        Lighting.FogEnd = 1e9
        Lighting.Brightness = 1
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

-- ==================== NOCLIP (ĐỨNG TRÊN NỀN) ====================
local noclipConn
local function setNoClip(on)
    State.NoClip = on
    if noclipConn then
        noclipConn:Disconnect()
        noclipConn = nil
    end
    if not on then
        local c = getChar()
        if c then
            for _, p in ipairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
        return
    end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    noclipConn = RunService.Heartbeat:Connect(function()
        local char = LP.Character
        if not char then return end
        rp.FilterDescendantsInstances = { char }
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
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

-- ==================== ESP (HIGHLIGHT + DRAWING / BILLBOARD) ====================
local hasDrawing = pcall(function() return Drawing ~= nil end)

local function removeESP(key)
    local e = State.ESPObjects[key]
    if not e then return end
    pcall(function()
        if e.highlight and e.highlight.Parent then e.highlight:Destroy() end
        if e.gui and e.gui.Parent then e.gui:Destroy() end
        if e.box and e.box.Remove then e.box:Remove() end
        if e.name and e.name.Remove then e.name:Remove() end
        if e.hp and e.hp.Remove then e.hp:Remove() end
        if e.dist and e.dist.Remove then e.dist:Remove() end
    end)
    State.ESPObjects[key] = nil
end

local function clearAllESP()
    for k in pairs(State.ESPObjects) do
        removeESP(k)
    end
end

local function createESP(key, model, hrp, color, label)
    removeESP(key)

    -- Highlight tô màu xuyên tường (nhìn qua đảo)
    local hl
    pcall(function()
        hl = Instance.new("Highlight")
        hl.Name = "XnhauHL"
        hl.Adornee = model
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillColor = color
        hl.FillTransparency = 0.55
        hl.OutlineColor = color
        hl.OutlineTransparency = 0
        hl.Parent = model
    end)

    local data = { target = model, hrp = hrp, highlight = hl, label = label, color = color }

    if hasDrawing then
        local box = Drawing.new("Square")
        box.Thickness = 1.5
        box.Color = color
        box.Filled = false
        box.Visible = false

        local name = Drawing.new("Text")
        name.Size = 13
        name.Color = Color3.new(1, 1, 1)
        name.Center = true
        name.Outline = true
        name.Visible = false

        local hp = Drawing.new("Text")
        hp.Size = 12
        hp.Color = Color3.fromRGB(100, 255, 100)
        hp.Center = true
        hp.Outline = true
        hp.Visible = false

        local dist = Drawing.new("Text")
        dist.Size = 11
        dist.Color = Color3.fromRGB(210, 210, 210)
        dist.Center = true
        dist.Outline = true
        dist.Visible = false

        data.box = box
        data.name = name
        data.hp = hp
        data.dist = dist
    else
        local gui = Instance.new("BillboardGui")
        gui.Name = "XnhauESP"
        gui.Adornee = hrp
        gui.Size = UDim2.new(0, 150, 0, 42)
        gui.StudsOffset = Vector3.new(0, 3, 0)
        gui.AlwaysOnTop = true
        gui.Parent = hrp

        local n = Instance.new("TextLabel", gui)
        n.BackgroundTransparency = 1
        n.Size = UDim2.new(1, 0, 0, 20)
        n.TextColor3 = color
        n.TextStrokeTransparency = 0.3
        n.TextScaled = true
        n.Font = Enum.Font.GothamBold

        local h = Instance.new("TextLabel", gui)
        h.BackgroundTransparency = 1
        h.Size = UDim2.new(1, 0, 0, 18)
        h.Position = UDim2.new(0, 0, 0.5, 0)
        h.TextColor3 = Color3.fromRGB(100, 255, 100)
        h.TextStrokeTransparency = 0.3
        h.TextScaled = true

        data.gui = gui
        data.name = n
        data.hp = h
    end

    State.ESPObjects[key] = data
end

local function updateESP()
    local lpRoot = getRoot()
    if not lpRoot then return end

    -- ESP Mob
    if State.ESPMob then
        local keep = {}
        for _, obj in pairs(workspace:GetDescendants()) do
            if obj:IsA("Model") and obj ~= getChar() then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                local hrp = obj:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
                    keep[obj] = true
                    local e = State.ESPObjects[obj]
                    if not e or not e.hrp or e.hrp ~= hrp then
                        createESP(obj, obj, hrp, Color3.fromRGB(255, 75, 75), obj.Name)
                        e = State.ESPObjects[obj]
                    end
                    if e then
                        local d = math.floor((hrp.Position - lpRoot.Position).Magnitude)
                        local textName = obj.Name .. " [" .. d .. "m]"
                        local textHp = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)

                        if e.box and e.box.Visible ~= nil then
                            local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                            if onScreen then
                                local sc = math.clamp(1 / math.max(d, 1), 0.002, 0.06)
                                local sz = Vector2.new(1400 * sc, 2200 * sc)
                                e.box.Size = sz
                                e.box.Position = Vector2.new(pos.X - sz.X / 2, pos.Y - sz.Y / 2)
                                e.box.Color = Color3.fromRGB(255, 75, 75)
                                e.box.Visible = true

                                e.name.Text = textName
                                e.name.Position = Vector2.new(pos.X, pos.Y - sz.Y / 2 - 18)
                                e.name.Visible = true

                                e.hp.Text = textHp
                                e.hp.Position = Vector2.new(pos.X, pos.Y + sz.Y / 2 + 2)
                                e.hp.Visible = true

                                e.dist.Text = d .. "m"
                                e.dist.Position = Vector2.new(pos.X, pos.Y + sz.Y / 2 + 16)
                                e.dist.Visible = true
                            else
                                e.box.Visible = false
                                e.name.Visible = false
                                e.hp.Visible = false
                                e.dist.Visible = false
                            end
                        else
                            if e.name then e.name.Text = textName end
                            if e.hp then e.hp.Text = textHp end
                        end
                    end
                end
            end
        end
        for k, _ in pairs(State.ESPObjects) do
            if type(k) == "Instance" and k:IsA("Model") and not keep[k] and not Players:GetPlayerFromCharacter(k) then
                removeESP(k)
            end
        end
    end

    -- ESP Player
    if State.ESPPlayer then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                local hrp = p.Character:FindFirstChild("HumanoidRootPart")
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hrp and hum then
                    local e = State.ESPObjects[p]
                    if not e or not e.hrp or e.hrp ~= hrp then
                        createESP(p, p.Character, hrp, Color3.fromRGB(75, 255, 130), p.Name)
                        e = State.ESPObjects[p]
                    end
                    if e then
                        local d = math.floor((hrp.Position - lpRoot.Position).Magnitude)
                        local textName = p.Name .. " [" .. d .. "m]"
                        local textHp = "HP " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)

                        if e.box and e.box.Visible ~= nil then
                            local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                            if onScreen then
                                local sc = math.clamp(1 / math.max(d, 1), 0.002, 0.06)
                                local sz = Vector2.new(1400 * sc, 2200 * sc)
                                e.box.Size = sz
                                e.box.Position = Vector2.new(pos.X - sz.X / 2, pos.Y - sz.Y / 2)
                                e.box.Color = Color3.fromRGB(75, 255, 130)
                                e.box.Visible = true

                                e.name.Text = textName
                                e.name.Position = Vector2.new(pos.X, pos.Y - sz.Y / 2 - 18)
                                e.name.Visible = true

                                e.hp.Text = textHp
                                e.hp.Position = Vector2.new(pos.X, pos.Y + sz.Y / 2 + 2)
                                e.hp.Visible = true

                                e.dist.Text = d .. "m"
                                e.dist.Position = Vector2.new(pos.X, pos.Y + sz.Y / 2 + 16)
                                e.dist.Visible = true
                            else
                                e.box.Visible = false
                                e.name.Visible = false
                                e.hp.Visible = false
                                e.dist.Visible = false
                            end
                        else
                            if e.name then e.name.Text = textName end
                            if e.hp then e.hp.Text = textHp end
                        end
                    end
                end
            end
        end
    end
end

RunService.RenderStepped:Connect(function()
    pcall(updateESP)
end)

task.spawn(function()
    while true do
        task.wait(0.6)
        if not State.ESPMob and not State.ESPPlayer then
            clearAllESP()
        end
    end
end)

-- ==================== AUTO FARM LEVEL / CANDY / CHEST ====================
local Q = {
    {1,9,"BanditQuest1",1,"Bandit",Vector3.new(1045,27,1560)},
    {10,14,"JungleQuest",1,"Monkey",Vector3.new(-1448,67,11)},
    {15,29,"JungleQuest",2,"Gorilla",Vector3.new(-1129,40,-525)},
    {30,39,"BuggyQuest1",1,"Pirate",Vector3.new(-1103,13,3896)},
    {40,59,"BuggyQuest1",2,"Brute",Vector3.new(-1140,14,4322)},
    {60,74,"DesertQuest",1,"Desert Bandit",Vector3.new(924,6,4481)},
    {75,89,"DesertQuest",2,"Desert Officer",Vector3.new(1608,8,4371)},
    {90,99,"SnowQuest",1,"Snow Bandit",Vector3.new(1354,87,-1393)},
    {100,119,"SnowQuest",2,"Snowman",Vector3.new(1201,144,-1550)},
    {120,149,"MarineQuest2",1,"Chief Petty Officer",Vector3.new(-4881,22,4273)},
    {150,174,"SkyQuest",1,"Sky Bandit",Vector3.new(-4953,295,-2899)},
    {175,189,"SkyQuest",2,"Dark Master",Vector3.new(-5259,391,-2229)},
    {190,209,"PrisonerQuest",1,"Prisoner",Vector3.new(5098,-0.3,474)},
    {210,249,"PrisonerQuest",2,"Dangerous Prisoner",Vector3.new(5654,15,866)},
    {250,274,"ColosseumQuest",1,"Toga Warrior",Vector3.new(-1820,51,-2740)},
    {275,299,"ColosseumQuest",2,"Gladiator",Vector3.new(-1292,56,-3339)},
    {300,324,"MagmaQuest",1,"Military Soldier",Vector3.new(-5411,11,8454)},
    {325,374,"MagmaQuest",2,"Military Spy",Vector3.new(-5802,86,8828)},
    {375,399,"FishmanQuest",1,"Fishman Warrior",Vector3.new(60878,18,1543)},
    {400,449,"FishmanQuest",2,"Fishman Commando",Vector3.new(61922,18,1493)},
    {450,474,"SkyExp1Quest",1,"God's Guard",Vector3.new(-4710,845,-1927)},
    {475,524,"SkyExp1Quest",2,"Shanda",Vector3.new(-7678,5566,-497)},
    {525,549,"SkyExp2Quest",1,"Royal Squad",Vector3.new(-7624,5658,-1467)},
    {550,624,"SkyExp2Quest",2,"Royal Soldier",Vector3.new(-7836,5645,-1790)},
    {625,649,"FountainQuest",1,"Galley Pirate",Vector3.new(5551,78,3930)},
    {650,699,"FountainQuest",2,"Galley Captain",Vector3.new(5441,42,4950)},
    {700,724,"Area1Quest",1,"Raider",Vector3.new(-728,52,2345)},
    {725,774,"Area1Quest",2,"Mercenary",Vector3.new(-1004,80,1424)},
    {775,799,"Area2Quest",1,"Swan Pirate",Vector3.new(1068,137,1322)},
    {800,874,"Area2Quest",2,"Factory Staff",Vector3.new(73,81,-27)},
    {875,899,"MarineQuest3",1,"Marine Lieutenant",Vector3.new(-2821,75,-3070)},
    {900,949,"MarineQuest3",2,"Marine Captain",Vector3.new(-1861,80,-3254)},
    {950,974,"ZombieQuest",1,"Zombie",Vector3.new(-5657,78,-928)},
    {975,999,"ZombieQuest",2,"Vampire",Vector3.new(-6037,32,-1340)},
    {1000,1049,"SnowMountainQuest",1,"Snow Trooper",Vector3.new(549,427,-5563)},
    {1050,1099,"SnowMountainQuest",2,"Winter Warrior",Vector3.new(1142,475,-5199)},
    {1100,1124,"IceSideQuest",1,"Lab Subordinate",Vector3.new(-5707,15,-4513)},
    {1125,1174,"IceSideQuest",2,"Horned Warrior",Vector3.new(-6341,15,-5723)},
    {1175,1199,"FireSideQuest",1,"Magma Ninja",Vector3.new(-5449,76,-5808)},
    {1200,1249,"FireSideQuest",2,"Lava Pirate",Vector3.new(-5213,49,-4701)},
    {1250,1274,"ShipQuest1",1,"Ship Deckhand",Vector3.new(1212,150,33059)},
    {1275,1299,"ShipQuest1",2,"Ship Engineer",Vector3.new(919,43,32779)},
    {1300,1324,"ShipQuest2",1,"Ship Steward",Vector3.new(919,129,33436)},
    {1325,1349,"ShipQuest2",2,"Ship Officer",Vector3.new(1036,181,33315)},
    {1350,1374,"FrostQuest",1,"Arctic Warrior",Vector3.new(5966,62,-6179)},
    {1375,1424,"FrostQuest",2,"Snow Lurker",Vector3.new(5407,69,-6880)},
    {1425,1449,"ForgottenQuest",1,"Sea Soldier",Vector3.new(-3028,64,-9775)},
    {1450,1499,"ForgottenQuest",2,"Water Fighter",Vector3.new(-3352,285,-10534)},
    {1500,1524,"PiratePortQuest",1,"Pirate Millionaire",Vector3.new(-245,47,5584)},
    {1525,1574,"PiratePortQuest",2,"Pistol Billionaire",Vector3.new(-54,83,5947)}
}

local function getQuest(lvl)
    for _, q in ipairs(Q) do
        if lvl >= q[1] and lvl <= q[2] then
            return q[3], q[4], q[5], q[6]
        end
    end
    return "MarineQuest2", 1, "Chief Petty Officer", Vector3.new(-4881, 22, 4273)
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
        while State.AutoLvl do
            task.wait(0.25)
            pcall(function()
                local ok, v = pcall(function() return LP.Data.Level.Value end)
                local lvl = (ok and v) or LP:GetAttribute("Level") or 1
                local qName, qLvl, monName, monPos = getQuest(lvl)
                local cur = CommF and CommF:InvokeServer("GetCurrentQuest")
                if CommF and cur ~= qName .. qLvl then
                    CommF:InvokeServer("StartQuest", qName, qLvl)
                end
                local r = getRoot()
                if not r then return end
                local best, bd = nil, 5000
                for _, obj in pairs(workspace:GetDescendants()) do
                    if obj:IsA("Model") and obj ~= getChar() and obj.Name:find(monName) then
                        local h = obj:FindFirstChildOfClass("Humanoid")
                        local hrp = obj:FindFirstChild("HumanoidRootPart")
                        if h and hrp and h.Health > 0 then
                            local d = (hrp.Position - r.Position).Magnitude
                            if d < bd then bd = d best = hrp.Position end
                        end
                    end
                end
                tpTo(best or monPos, true)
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
            task.wait(0.35)
            pcall(function()
                local r = getRoot()
                if not r then return end
                for _, obj in pairs(workspace:GetDescendants()) do
                    local n = obj.Name:lower()
                    if n:find("candy") or n:find("kẹo") or n:find("halloween") or n:find("event") then
                        local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                        if p and (p.Position - r.Position).Magnitude < 6000 then
                            tpTo(p.Position, true)
                            task.wait(0.1)
                            attack()
                            break
                        end
                    end
                end
            end)
        end
    end)
end

local function startAutoChest()
    stopThread("AutoChest")
    State.AutoChest = true
    State.Threads.AutoChest = task.spawn(function()
        while State.AutoChest do
            task.wait(0.4)
            pcall(function()
                local r = getRoot()
                if not r then return end
                for _, c in pairs(CollectionService:GetTagged("_ChestTagged")) do
                    if not c:GetAttribute("IsDisabled") then
                        local part = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart")
                        if part and (part.Position - r.Position).Magnitude < 4000 then
                            tpTo(part.Position, true)
                            task.wait(0.2)
                            break
                        end
                    end
                end
            end)
        end
    end)
end

-- ==================== UI BUILD ====================
local function getParent()
    local ok, hui = pcall(gethui)
    if ok and typeof(hui) == "Instance" then return hui end
    local ok2, cg = pcall(function() return CoreGui end)
    if ok2 and cg then return cg end
    return LP:WaitForChild("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "XnhauHub_UI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = getParent()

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

-- Main Frame (Kính)
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 450, 0, 300)
Main.Position = UDim2.new(0.5, -225, 0.5, -150)
Main.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
Main.BackgroundTransparency = 0.32
Main.BorderSizePixel = 0
Main.Active = true
Main.Parent = gui
corner(Main, 14)
stroke(Main, Color3.new(1, 1, 1), 0.4, 1.5)

local Grad = Instance.new("UIGradient")
Grad.Rotation = 45
Grad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 225, 255)),
    ColorSequenceKeypoint.new(1, ACCENT),
})
Grad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.7),
    NumberSequenceKeypoint.new(0.5, 0.88),
    NumberSequenceKeypoint.new(1, 0.72),
})
Grad.Parent = Main

-- Mưa trong UI
local Rain = Instance.new("Frame")
Rain.Name = "Rain"
Rain.Size = UDim2.new(1, 0, 1, 0)
Rain.BackgroundTransparency = 1
Rain.ClipsDescendants = true
Rain.ZIndex = 0
Rain.Parent = Main

task.spawn(function()
    while Rain and Rain.Parent do
        task.wait(0.1)
        if #Rain:GetChildren() < 35 then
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
            tw.Completed:Connect(function()
                if d and d.Parent then d:Destroy() end
            end)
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

local Logo = Instance.new("ImageLabel")
Logo.Size = UDim2.new(0, 26, 0, 26)
Logo.Position = UDim2.new(0, 10, 0.5, -13)
Logo.BackgroundTransparency = 1
Logo.Image = LOGO
Logo.ScaleType = Enum.ScaleType.Fit
Logo.ZIndex = 3
Logo.Parent = Top

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 240, 1, 0)
Title.Position = UDim2.new(0, 42, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Xnhau Hub"
Title.TextColor3 = Color3.new(1, 1, 1)
Title.TextSize = 17
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 3
Title.Parent = Top

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -36, 0.5, -14)
MinBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.new(1, 1, 1)
MinBtn.TextSize = 16
MinBtn.Font = Enum.Font.GothamBold
MinBtn.BorderSizePixel = 0
MinBtn.ZIndex = 3
MinBtn.Parent = Top
corner(MinBtn, 7)

-- Nút nổi hiện logo
local OpenBtn = Instance.new("ImageButton")
OpenBtn.Name = "XnhauOpen"
OpenBtn.Size = UDim2.new(0, 50, 0, 50)
OpenBtn.Position = UDim2.new(0, 16, 0, 16)
OpenBtn.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
OpenBtn.BackgroundTransparency = 0.2
OpenBtn.Image = LOGO
OpenBtn.ImageTransparency = 0
OpenBtn.ScaleType = Enum.ScaleType.Fit
OpenBtn.Visible = false
OpenBtn.ZIndex = 10
OpenBtn.Parent = gui
corner(OpenBtn, 25)
stroke(OpenBtn, ACCENT, 0.2, 2)

MinBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
    OpenBtn.Visible = true
end)

OpenBtn.MouseButton1Click:Connect(function()
    Main.Visible = true
    OpenBtn.Visible = false
end)

-- Sidebar & Content
local Side = Instance.new("Frame")
Side.Size = UDim2.new(0, 105, 1, -48)
Side.Position = UDim2.new(0, 8, 0, 42)
Side.BackgroundTransparency = 1
Side.ZIndex = 2
Side.Parent = Main
local SL = Instance.new("UIListLayout")
SL.Padding = UDim.new(0, 5)
SL.SortOrder = Enum.SortOrder.LayoutOrder
SL.Parent = Side

local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -120, 1, -50)
Content.Position = UDim2.new(0, 116, 0, 42)
Content.BackgroundTransparency = 1
Content.ZIndex = 2
Content.Parent = Main

local Pages, TabBtns = {}, {}

local function makePage(n)
    local p = Instance.new("ScrollingFrame")
    p.Size = UDim2.new(1, 0, 1, 0)
    p.BackgroundTransparency = 1
    p.BorderSizePixel = 0
    p.ScrollBarThickness = 2
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.CanvasSize = UDim2.new(0, 0, 0, 0)
    p.Visible = false
    p.ZIndex = 2
    p.Parent = Content
    local l = Instance.new("UIListLayout")
    l.Padding = UDim.new(0, 6)
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Parent = p
    Pages[n] = p
    return p
end

local function makeTab(n, txt, ord)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 32)
    b.BackgroundColor3 = GRAY
    b.BackgroundTransparency = 0.15
    b.Text = txt
    b.TextColor3 = Color3.new(1, 1, 1)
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
            TabBtns[k].BackgroundColor3 = (k == n) and ACCENT or GRAY
        end
    end)
end

local function addToggle(pg, txt, def, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 36)
    f.BackgroundColor3 = Color3.fromRGB(30, 34, 50)
    f.BackgroundTransparency = 0.35
    f.BorderSizePixel = 0
    f.ZIndex = 3
    f.Parent = pg
    corner(f, 7)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -50, 1, 0)
    l.Position = UDim2.new(0, 10, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.new(1, 1, 1)
    l.TextSize = 13
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.ZIndex = 4
    l.Parent = f

    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 36, 0, 18)
    sw.Position = UDim2.new(1, -44, 0.5, -9)
    sw.BackgroundColor3 = GRAY
    sw.BorderSizePixel = 0
    sw.ZIndex = 4
    sw.Parent = f
    corner(sw, 9)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 14, 0, 14)
    dot.Position = UDim2.new(0, 2, 0.5, -7)
    dot.BackgroundColor3 = Color3.new(1, 1, 1)
    dot.BorderSizePixel = 0
    dot.ZIndex = 5
    dot.Parent = sw
    corner(dot, 7)

    local on = def or false
    local function set(v)
        on = v
        sw.BackgroundColor3 = v and ACCENT or GRAY
        TweenService:Create(dot, TweenInfo.new(0.15), {
            Position = v and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
        }):Play()
    end
    set(on)

    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 1, 0)
    b.BackgroundTransparency = 1
    b.Text = ""
    b.ZIndex = 5
    b.Parent = f
    b.MouseButton1Click:Connect(function()
        set(not on)
        if cb then pcall(cb, on) end
    end)
end

local function addBtn(pg, txt, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 32)
    b.BackgroundColor3 = GRAY
    b.Text = txt
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.ZIndex = 3
    b.Parent = pg
    corner(b, 7)
    b.MouseButton1Click:Connect(function()
        b.BackgroundColor3 = ACCENT
        if cb then pcall(cb) end
        task.delay(0.35, function()
            if b and b.Parent then b.BackgroundColor3 = GRAY end
        end)
    end)
end

local function addSlider(pg, txt, mn, mx, def, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 46)
    f.BackgroundColor3 = Color3.fromRGB(30, 34, 50)
    f.BackgroundTransparency = 0.35
    f.BorderSizePixel = 0
    f.ZIndex = 3
    f.Parent = pg
    corner(f, 7)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -60, 0, 16)
    l.Position = UDim2.new(0, 10, 0, 4)
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = Color3.new(1, 1, 1)
    l.TextSize = 12
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.ZIndex = 4
    l.Parent = f

    local vl = Instance.new("TextLabel")
    vl.Size = UDim2.new(0, 50, 0, 16)
    vl.Position = UDim2.new(1, -56, 0, 4)
    vl.BackgroundTransparency = 1
    vl.Text = tostring(def)
    vl.TextColor3 = ACCENT
    vl.TextSize = 12
    vl.Font = Enum.Font.GothamBold
    vl.TextXAlignment = Enum.TextXAlignment.Right
    vl.ZIndex = 4
    vl.Parent = f

    local tr = Instance.new("Frame")
    tr.Size = UDim2.new(1, -20, 0, 7)
    tr.Position = UDim2.new(0, 10, 0, 28)
    tr.BackgroundColor3 = GRAY
    tr.BorderSizePixel = 0
    tr.ZIndex = 4
    tr.Parent = f
    corner(tr, 4)

    local fl = Instance.new("Frame")
    fl.Size = UDim2.new((def - mn) / (mx - mn), 0, 1, 0)
    fl.BackgroundColor3 = ACCENT
    fl.BorderSizePixel = 0
    fl.ZIndex = 5
    fl.Parent = tr
    corner(fl, 4)

    local val = def
    local function upd(v)
        val = math.clamp(v, mn, mx)
        fl.Size = UDim2.new((val - mn) / (mx - mn), 0, 1, 0)
        vl.Text = tostring(math.floor(val))
        if cb then pcall(cb, val) end
    end

    local dr = false
    tr.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dr = true
            upd(mn + math.clamp((i.Position.X - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1) * (mx - mn))
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dr and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            upd(mn + math.clamp((i.Position.X - tr.AbsolutePosition.X) / tr.AbsoluteSize.X, 0, 1) * (mx - mn))
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dr = false
        end
    end)
end

local function addTP(pg, name, pos)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 32)
    b.BackgroundColor3 = GRAY
    b.Text = "TP: " .. name
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextSize = 13
    b.Font = Enum.Font.Gotham
    b.BorderSizePixel = 0
    b.ZIndex = 3
    b.Parent = pg
    corner(b, 7)

    local act, tw = false, nil
    b.MouseButton1Click:Connect(function()
        if act then
            if tw then pcall(function() tw:Cancel() end) tw = nil end
            act = false
            b.BackgroundColor3 = GRAY
            return
        end
        act = true
        b.BackgroundColor3 = ACCENT
        requestEntrance(pos)
        tw = tpTo(pos)
        if tw then
            tw.Completed:Connect(function()
                if act then
                    act = false
                    b.BackgroundColor3 = GRAY
                end
                tw = nil
            end)
        end
    end)
end

-- ==================== TẠO TABS & CHỨC NĂNG ====================
local pMain = makePage("Main")
local pFarm = makePage("Farm")
local pESP  = makePage("ESP")
local pTP   = makePage("TP")
local pCfg  = makePage("Cfg")

makeTab("Main", "⚡ Chính", 1)
makeTab("Farm", "🌾 Farm", 2)
makeTab("ESP",  "👁 ESP",  3)
makeTab("TP",   "🗺 Tele", 4)
makeTab("Cfg",  "⚙ Cài đặt", 5)

-- Chính
addBtn(pMain, "🚀 Fix Lag (Xóa đồ họa)", fixLag)
addToggle(pMain, "Noclip (Đứng trên nền)", false, setNoClip)
addSlider(pMain, "Speed", 16, 300, 16, function(v)
    State.Speed = v
    applySpeedJump()
end)
addSlider(pMain, "Jump", 50, 500, 50, function(v)
    State.Jump = v
    applySpeedJump()
end)

-- Farm
addToggle(pFarm, "Auto Farm Level", false, function(v)
    if v then startAutoLvl() else stopThread("AutoLvl") end
end)
addToggle(pFarm, "Auto Farm Kẹo (Event)", false, function(v)
    if v then startAutoCandy() else stopThread("AutoCandy") end
end)
addToggle(pFarm, "Auto Chest", false, function(v)
    if v then startAutoChest() else stopThread("AutoChest") end
end)

-- ESP
addToggle(pESP, "ESP Mob (Xuyên đảo + HP)", false, function(v)
    State.ESPMob = v
    if not v then
        for k in pairs(State.ESPObjects) do
            if type(k) == "Instance" and k:IsA("Model") and not Players:GetPlayerFromCharacter(k) then
                removeESP(k)
            end
        end
    end
end)
addToggle(pESP, "ESP Player (Xuyên đảo + HP)", false, function(v)
    State.ESPPlayer = v
    if not v then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LP then removeESP(p) end
        end
    end
end)
addBtn(pESP, "Xóa toàn bộ ESP", function()
    clearAllESP()
    State.ESPMob = false
    State.ESPPlayer = false
end)

-- Teleport theo Sea
local sea = getSea()
if sea == 1 then
    addTP(pTP, "Main Island", Vector3.new(0, 100, 0))
    addTP(pTP, "Pirate Village", Vector3.new(1050, 100, 1600))
    addTP(pTP, "Desert", Vector3.new(2400, 100, 1800))
    addTP(pTP, "Snow Island", Vector3.new(1300, 100, -1500))
    addTP(pTP, "Marine Ford", Vector3.new(-1300, 100, -2600))
    addTP(pTP, "Sky Area", Vector3.new(-4607, 872, -1667))
    addTP(pTP, "Underwater City", Vector3.new(61163, 11, 1819))
elseif sea == 2 then
    addTP(pTP, "Kingdom of Rose", Vector3.new(-500, 100, 6000))
    addTP(pTP, "Fountain City", Vector3.new(5500, 100, -1500))
    addTP(pTP, "Temple of Time", Vector3.new(28310, 14895, 109))
    addTP(pTP, "Graveyard", Vector3.new(-6000, 50, -1500))
    addTP(pTP, "Snow Mountain", Vector3.new(600, 400, -5372))
    addTP(pTP, "Forgotten Island", Vector3.new(-3054, 235, -10142))
else
    addTP(pTP, "Pirate Port", Vector3.new(-450, 107, 5950))
    addTP(pTP, "Deep Forest", Vector3.new(-13234, 331, -7625))
    addTP(pTP, "Haunted Island", Vector3.new(-9479, 141, 5566))
    addTP(pTP, "Cake Island", Vector3.new(-2021, 37, -12028))
    addTP(pTP, "Tiki Island", Vector3.new(-16547, 61, -173))
end

-- Cài đặt
addSlider(pCfg, "Tốc độ Teleport (Bay)", 100, 500, 220, function(v)
    State.TeleSpeed = v
end)
addBtn(pCfg, "TP về Spawn", function()
    requestEntrance(Vector3.new(0, 100, 0))
    tpTo(Vector3.new(0, 100, 0))
end)
addBtn(pCfg, "Reset nhân vật", function()
    local h = getHum()
    if h then h.Health = 0 end
end)
addBtn(pCfg, "Bật Buso Haki", function()
    if CommF then pcall(function() CommF:InvokeServer("Buso") end) end
end)
addBtn(pCfg, "Ẩn / Hiện UI", function()
    Main.Visible = not Main.Visible
    OpenBtn.Visible = not Main.Visible
end)

-- Mặc định mở tab Main
TabBtns["Main"].BackgroundColor3 = ACCENT
Pages["Main"].Visible = true

-- Anti-AFK
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

print("[Xnhau Hub] Đã mở thành công! Sea: " .. sea .. " | Logo: " .. LOGO)
