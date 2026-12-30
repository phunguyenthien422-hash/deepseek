--[[
    Xnhau Hub | Blox Fruits
    Logo: rbxassetid://103851320315196
    Chức năng: Fix Lag, Speed/Jump Slider, Noclip (đứng trên nền),
    ESP Mob/Player xuyên đảo, Teleport theo Sea (tốc độ 220),
    Auto Farm Level, Auto Farm Kẹo, Anti-AFK.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local VirtualUser = game:GetService("VirtualUser")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local LP = Players.LocalPlayer

local LOGO = "rbxassetid://103851320315196"
local ACCENT = Color3.fromRGB(60, 170, 255)

local CommF
pcall(function()
    CommF = ReplicatedStorage:WaitForChild("Remotes", 5):WaitForChild("CommF_", 5)
end)

-- ==================== STATE ====================
local State = {
    Speed = 16,
    Jump = 50,
    TeleSpeed = 220,
    NoClip = false,
    ESPMob = false,
    ESPPlayer = false,
    AutoLevel = false,
    AutoCandy = false,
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

local function tpTo(cf)
    local root = getRoot()
    if not root then return end
    local dist = (root.Position - cf.Position).Magnitude
    local t = math.max(dist / State.TeleSpeed, 0.01)
    TweenService:Create(root, TweenInfo.new(t, Enum.EasingStyle.Linear), {CFrame = cf + Vector3.new(0, 3, 0)}):Play()
    task.wait(t + 0.03)
end

local function attack()
    local c = getChar()
    if not c then return end
    for _, t in pairs(c:GetChildren()) do
        if t:IsA("Tool") then pcall(function() t:Activate() end) end
    end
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

-- ==================== NOCLIP (ĐỨNG TRÊN NỀN) ====================
local noclipConn
local function setNoclip(on)
    State.NoClip = on
    if noclipConn then noclipConn:Disconnect() noclipConn = nil end
    if not on then
        local c = getChar()
        if c then
            for _, p in pairs(c:GetDescendants()) do
                if p:IsA("BasePart") then p.CanCollide = true end
            end
        end
        return
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude

    noclipConn = RunService.Heartbeat:Connect(function()
        local char = LP.Character
        if not char then return end
        rayParams.FilterDescendantsInstances = {char}
        for _, p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then
            local res = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), rayParams)
            if res and root.Velocity.Y <= 0 then
                root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z)
                local diff = root.Position.Y - res.Position.Y
                if diff < 3.3 then
                    root.CFrame = CFrame.new(res.Position + Vector3.new(0, 3.3, 0))
                end
            end
        end
    end)
end

-- ==================== ESP ====================
local hasDrawing = pcall(function() return Drawing end)
local function removeESP(key)
    local e = State.ESPObjects[key]
    if not e then return end
    for _, o in pairs(e) do if o and o.Remove then pcall(function() o:Remove() end) end end
    State.ESPObjects[key] = nil
end
local function clearESP()
    for k in pairs(State.ESPObjects) do removeESP(k) end
end
local function createESP(key, color)
    if not hasDrawing then return end
    removeESP(key)
    local box = Drawing.new("Square") box.Thickness = 1.5 box.Color = color box.Filled = false box.Visible = false
    local name = Drawing.new("Text") name.Size = 14 name.Color = Color3.new(1,1,1) name.Center = true name.Outline = true name.Visible = false
    local hp = Drawing.new("Text") hp.Size = 12 hp.Color = Color3.fromRGB(100,255,100) hp.Center = true hp.Outline = true hp.Visible = false
    State.ESPObjects[key] = {box = box, name = name, hp = hp}
end
local function updateESP(target, key, color, label)
    local e = State.ESPObjects[key]
    if not e then return end
    local hrp = target and (target:IsA("BasePart") and target or target:FindFirstChild("HumanoidRootPart"))
    if not hrp then e.box.Visible=false e.name.Visible=false e.hp.Visible=false return end
    local cam = workspace.CurrentCamera
    local pos, onScreen = cam:WorldToViewportPoint(hrp.Position)
    if not onScreen then e.box.Visible=false e.name.Visible=false e.hp.Visible=false return end
    local d = (hrp.Position - cam.CFrame.Position).Magnitude
    local sc = math.clamp(1 / d, 0.0018, 0.06)
    local sz = Vector2.new(1400 * sc, 2200 * sc)
    e.box.Size = sz
    e.box.Position = Vector2.new(pos.X - sz.X/2, pos.Y - sz.Y/2)
    e.box.Color = color
    e.box.Visible = true
    e.name.Text = label .. " [" .. math.floor(d) .. "m]"
    e.name.Position = Vector2.new(pos.X, pos.Y - sz.Y/2 - 18)
    e.name.Visible = true
    local hum = target and target:FindFirstChildOfClass("Humanoid")
    if hum then
        e.hp.Text = "HP: " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)
        e.hp.Position = Vector2.new(pos.X, pos.Y + sz.Y/2 + 4)
        e.hp.Visible = true
    else
        e.hp.Visible = false
    end
end

RunService.RenderStepped:Connect(function()
    if State.ESPMob then
        for _, obj in pairs(workspace:GetChildren()) do
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") and obj ~= getChar() then
                local k = "m_" .. tostring(obj)
                if not State.ESPObjects[k] then createESP(k, Color3.fromRGB(255,80,80)) end
                updateESP(obj, k, Color3.fromRGB(255,80,80), obj.Name)
            end
        end
    end
    if State.ESPPlayer then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LP and p.Character then
                if not State.ESPObjects[p] then createESP(p, Color3.fromRGB(80,255,120)) end
                updateESP(p.Character, p, Color3.fromRGB(80,255,120), p.Name)
            end
        end
    end
end)

-- ==================== AUTO FARM LEVEL & CANDY ====================
local function stopThread(name)
    State[name] = false
    if State.Threads[name] then
        pcall(task.cancel, State.Threads[name])
        State.Threads[name] = nil
    end
end

local function startAutoLevel()
    stopThread("AutoLevel")
    State.AutoLevel = true
    State.Threads.AutoLevel = task.spawn(function()
        while State.AutoLevel do
            task.wait(0.25)
            pcall(function()
                local lvl = LP:GetAttribute("Level") or 1
                local quest, qlvl
                if lvl <= 9 then quest="BanditQuest1" qlvl=1
                elseif lvl <= 14 then quest="JungleQuest" qlvl=1
                elseif lvl <= 29 then quest="JungleQuest" qlvl=2
                elseif lvl <= 39 then quest="BuggyQuest1" qlvl=1
                elseif lvl <= 59 then quest="BuggyQuest1" qlvl=2
                elseif lvl <= 74 then quest="DesertQuest" qlvl=1
                elseif lvl <= 89 then quest="DesertQuest" qlvl=2
                elseif lvl <= 99 then quest="SnowQuest" qlvl=1
                elseif lvl <= 119 then quest="SnowQuest" qlvl=2
                else quest="MarineQuest2" qlvl=1 end
                local cur = CommF:InvokeServer("GetCurrentQuest")
                if cur ~= quest .. qlvl then
                    CommF:InvokeServer("StartQuest", quest, qlvl)
                end
                local root = getRoot()
                if root then
                    local best, bd = nil, math.huge
                    for _, m in pairs(workspace:GetChildren()) do
                        if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") and m ~= getChar() then
                            local hrp = m:FindFirstChild("HumanoidRootPart")
                            if hrp and m.Humanoid.Health > 0 then
                                local d = (hrp.Position - root.Position).Magnitude
                                if d < bd and d < 4000 then bd = d best = hrp end
                            end
                        end
                    end
                    if best then
                        tpTo(best.CFrame)
                        attack()
                    end
                end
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
                for _, obj in pairs(workspace:GetChildren()) do
                    local name = obj.Name:lower()
                    if name:find("candy") or name:find("kẹo") or name:find("halloween") then
                        local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart")
                        if part and (part.Position - root.Position).Magnitude < 5000 then
                            tpTo(part.CFrame)
                            task.wait(0.15)
                            break
                        end
                    end
                end
            end)
        end
    end)
end

-- ==================== UI ====================
local old = CoreGui:FindFirstChild("XnhauHub_Phuchoi")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "XnhauHub_Phuchoi"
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
    s.Color = color or Color3.new(1,1,1)
    s.Transparency = trans or 0.5
    s.Thickness = thick or 1.2
    s.Parent = p
    return s
end

-- Main Frame
local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 430, 0, 290)
Main.Position = UDim2.new(0.5, -215, 0.5, -145)
Main.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
Main.BackgroundTransparency = 0.12
Main.BorderSizePixel = 0
Main.Parent = gui
corner(Main, 14)
local mainStroke = stroke(Main, ACCENT, 0.4, 1.5)

local GlassGrad = Instance.new("UIGradient")
GlassGrad.Rotation = 45
GlassGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255,255,255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210,230,255)),
    ColorSequenceKeypoint.new(1, ACCENT),
})
GlassGrad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.7),
    NumberSequenceKeypoint.new(0.5, 0.88),
    NumberSequenceKeypoint.new(1, 0.75),
})
GlassGrad.Parent = Main

-- Dragging (Mouse + Touch)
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
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startInput
            Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- Top Bar
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 42)
TopBar.BackgroundTransparency = 1
TopBar.Parent = Main

local Logo = Instance.new("ImageLabel")
Logo.Size = UDim2.new(0, 26, 0, 26)
Logo.Position = UDim2.new(0, 12, 0.5, -13)
Logo.BackgroundTransparency = 1
Logo.Image = LOGO
Logo.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 200, 1, 0)
Title.Position = UDim2.new(0, 44, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "Xnhau Hub"
Title.TextColor3 = Color3.new(1,1,1)
Title.TextSize = 17
Title.Font = Enum.Font.GothamBold
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -36, 0.5, -14)
MinBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.new(1,1,1)
MinBtn.TextSize = 16
MinBtn.Font = Enum.Font.GothamBold
MinBtn.BorderSizePixel = 0
MinBtn.Parent = TopBar
corner(MinBtn, 7)

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 46, 0, 46)
OpenBtn.Position = UDim2.new(0, 14, 0, 14)
OpenBtn.BackgroundColor3 = Color3.fromRGB(22, 24, 36)
OpenBtn.BackgroundTransparency = 0.15
OpenBtn.Text = ""
OpenBtn.BorderSizePixel = 0
OpenBtn.Visible = false
OpenBtn.Parent = gui
corner(OpenBtn, 23)
stroke(OpenBtn, ACCENT, 0.3, 1.5)

local OpenLogo = Instance.new("ImageLabel")
OpenLogo.Size = UDim2.new(0, 34, 0, 34)
OpenLogo.Position = UDim2.new(0.5, -17, 0.5, -17)
OpenLogo.BackgroundTransparency = 1
OpenLogo.Image = LOGO
OpenLogo.Parent = OpenBtn

MinBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
    OpenBtn.Visible = true
end)
OpenBtn.MouseButton1Click:Connect(function()
    Main.Visible = true
    OpenBtn.Visible = false
end)

-- Sidebar
local Side = Instance.new("Frame")
Side.Size = UDim2.new(0, 105, 1, -50)
Side.Position = UDim2.new(0, 8, 0, 44)
Side.BackgroundTransparency = 1
Side.Parent = Main

local sideLayout = Instance.new("UIListLayout")
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Padding = UDim.new(0, 5)
sideLayout.Parent = Side

-- Content
local Content = Instance.new("Frame")
Content.Size = UDim2.new(1, -124, 1, -52)
Content.Position = UDim2.new(0, 118, 0, 44)
Content.BackgroundTransparency = 1
Content.Parent = Main

-- Components
local Pages = {}
local TabBtns = {}

local function makePage(name)
    local p = Instance.new("ScrollingFrame")
    p.Size = UDim2.new(1, 0, 1, 0)
    p.BackgroundTransparency = 1
    p.BorderSizePixel = 0
    p.ScrollBarThickness = 2
    p.CanvasSize = UDim2.new(0, 0, 0, 0)
    p.AutomaticCanvasSize = Enum.AutomaticSize.Y
    p.Visible = false
    p.Parent = Content
    local l = Instance.new("UIListLayout")
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Padding = UDim.new(0, 6)
    l.Parent = p
    Pages[name] = p
    return p
end

local function makeTabBtn(name, text, order)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 34)
    b.BackgroundColor3 = Color3.fromRGB(32, 36, 54)
    b.BackgroundTransparency = 0.35
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.LayoutOrder = order
    b.Parent = Side
    corner(b, 7)
    TabBtns[name] = b
    b.MouseButton1Click:Connect(function()
        for k, page in pairs(Pages) do
            page.Visible = (k == name)
            local tb = TabBtns[k]
            if tb then tb.BackgroundColor3 = (k == name) and ACCENT or Color3.fromRGB(32,36,54) end
        end
    end)
    return b
end

local function addToggle(page, text, default, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 38)
    f.BackgroundColor3 = Color3.fromRGB(32, 36, 54)
    f.BackgroundTransparency = 0.35
    f.BorderSizePixel = 0
    f.Parent = page
    corner(f, 7)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -56, 1, 0)
    l.Position = UDim2.new(0, 10, 0, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.new(1,1,1)
    l.TextSize = 13
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 38, 0, 20)
    sw.Position = UDim2.new(1, -46, 0.5, -10)
    sw.BackgroundColor3 = Color3.fromRGB(70, 75, 95)
    sw.BorderSizePixel = 0
    sw.Parent = f
    corner(sw, 10)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 16, 0, 16)
    dot.Position = UDim2.new(0, 2, 0.5, -8)
    dot.BackgroundColor3 = Color3.new(1,1,1)
    dot.BorderSizePixel = 0
    dot.Parent = sw
    corner(dot, 8)

    local on = default or false
    local function setState(v)
        on = v
        sw.BackgroundColor3 = v and ACCENT or Color3.fromRGB(70,75,95)
        TweenService:Create(dot, TweenInfo.new(0.15), {Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}):Play()
    end
    setState(on)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = f
    btn.MouseButton1Click:Connect(function()
        setState(not on)
        if cb then pcall(cb, on) end
    end)
    return f
end

local function addButton(page, text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 34)
    b.BackgroundColor3 = ACCENT
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.Parent = page
    corner(b, 7)
    b.MouseButton1Click:Connect(function() if cb then pcall(cb) end end)
    return b
end

local function addSlider(page, text, min, max, default, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 48)
    f.BackgroundColor3 = Color3.fromRGB(32, 36, 54)
    f.BackgroundTransparency = 0.35
    f.BorderSizePixel = 0
    f.Parent = page
    corner(f, 7)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -60, 0, 18)
    l.Position = UDim2.new(0, 10, 0, 4)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.new(1,1,1)
    l.TextSize = 13
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local sw = Instance.new("Frame")
    sw.Size = UDim2.new(0, 38, 0, 20)
    sw.Position = UDim2.new(1, -46, 0.5, -10)
    sw.BackgroundColor3 = Color3.fromRGB(70, 75, 95)
    sw.BorderSizePixel = 0
    sw.Parent = f
    corner(sw, 10)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 16, 0, 16)
    dot.Position = UDim2.new(0, 2, 0.5, -8)
    dot.BackgroundColor3 = Color3.new(1,1,1)
    dot.BorderSizePixel = 0
    dot.Parent = sw
    corner(dot, 8)

    local on = default or false
    local function setState(v)
        on = v
        sw.BackgroundColor3 = v and ACCENT or Color3.fromRGB(70,75,95)
        TweenService:Create(dot, TweenInfo.new(0.15), {Position = v and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8)}):Play()
    end
    setState(on)

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = f
    btn.MouseButton1Click:Connect(function()
        setState(not on)
        if cb then pcall(cb, on) end
    end)
    return f
end

local function addButton(page, text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 34)
    b.BackgroundColor3 = ACCENT
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.TextSize = 13
    b.Font = Enum.Font.GothamBold
    b.BorderSizePixel = 0
    b.Parent = page
    corner(b, 7)
    b.MouseButton1Click:Connect(function() if cb then pcall(cb) end end)
    return b
end

local function addSlider(page, text, min, max, default, cb)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, 48)
    f.BackgroundColor3 = Color3.fromRGB(32, 36, 54)
    f.BackgroundTransparency = 0.35
    f.BorderSizePixel = 0
    f.Parent = page
    corner(f, 7)

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -60, 0, 18)
    l.Position = UDim2.new(0, 10, 0, 4)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.new(1,1,1)
    l.TextSize = 13
    l.Font = Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f

    local valL = Instance.new("TextLabel")
    valL.Size = UDim2.new(0, 50, 0, 18)
    valL.Position = UDim2.new(1, -56, 0, 4)
    valL.BackgroundTransparency = 1
    valL.Text = tostring(default)
    valL.TextColor3 = ACCENT
    valL.TextSize = 13
    valL.Font = Enum.Font.GothamBold
    valL.TextXAlignment = Enum.TextXAlignment.Right
    valL.Parent = f

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -20, 0, 7)
    track.Position = UDim2.new(0, 10, 0, 30)
    track.BackgroundColor3 = Color3.fromRGB(70, 75, 95)
    track.BorderSizePixel = 0
    track.Parent = f
    corner(track, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = ACCENT
    fill.BorderSizePixel = 0
    fill.Parent = track
    corner(fill, 4)

    local val = default
    local function update(v)
        val = math.clamp(v, min, max)
        local pct = (val - min) / (max - min)
        fill.Size = UDim2.new(pct, 0, 1, 0)
        valL.Text = tostring(math.floor(val))
        if cb then pcall(cb, val) end
    end
    update(default)

    local drag = false
    local function setFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        update(min + rel * (max - min))
    end

    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
            setFromX(i.Position.X)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            setFromX(i.Position.X)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)

    return f
end

-- Pages & Tabs
local pageMain = makePage("Main")
local pageFarm = makePage("Farm")
local pageESP  = makePage("ESP")
local pageTP   = makePage("TP")
local pageCfg  = makePage("Cfg")

makeTabBtn("Main", "⚡ Chính", 1)
makeTabBtn("Farm", "🌾 Farm", 2)
makeTabBtn("ESP",  "👁 ESP",  3)
makeTabBtn("TP",   "🗺 Tele", 4)
makeTabBtn("Cfg",  "⚙ Cài đặt", 5)

-- Main page
addButton(pageMain, "🚀 Fix Lag (Tối ưu đồ họa)", fixLag)
addToggle(pageMain, "Noclip (xuyên tường)", false, function(v) setNoclip(v) end)
addSlider(pageMain, "Speed", 16, 300, 16, function(v)
    State.Speed = v
    applySpeedJump()
end)
addSlider(pageMain, "Jump", 50, 500, 50, function(v)
    State.Jump = v
    applySpeedJump()
end)

-- Farm page
addToggle(pageFarm, "Auto Farm Level", false, function(v)
    if v then startAutoLevel() else stopThread("AutoLevel") end
end)
addToggle(pageFarm, "Auto Farm Kẹo", false, function(v)
    if v then startAutoCandy() else stopThread("AutoCandy") end
end)

-- ESP page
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

-- Teleport page theo Sea
local function addTP(name, pos)
    addButton(pageTP, "TP: " .. name, function()
        requestEntrance(pos)
        tpTo(CFrame.new(pos))
    end)
end

local sea = getSea()
if sea == 1 then
    addTP("Main Island", Vector3.new(0, 100, 0))
    addTP("Pirate Village", Vector3.new(1050, 100, 1600))
    addTP("Desert", Vector3.new(2400, 100, 1800))
    addTP("Snow Island", Vector3.new(1300, 100, -1500))
    addTP("Marine Ford", Vector3.new(-1300, 100, -2600))
    addTP("Jungle", Vector3.new(-1600, 50, 150))
    addTP("Sky Area", Vector3.new(-4607, 872, -1667))
    addTP("Underwater City", Vector3.new(61163, 11, 1819))
elseif sea == 2 then
    addTP("Kingdom of Rose", Vector3.new(-500, 100, 6000))
    addTP("Fountain City", Vector3.new(5500, 100, -1500))
    addTP("Temple of Time", Vector3.new(28310, 14895, 109))
    addTP("Graveyard", Vector3.new(-6000, 50, -1500))
    addTP("Snow Mountain", Vector3.new(600, 400, -5372))
    addTP("Forgotten Island", Vector3.new(-3054, 235, -10142))
else
    addTP("Pirate Port", Vector3.new(-450, 107, 5950))
    addTP("Deep Forest", Vector3.new(-13234, 331, -7625))
    addTP("Haunted Island", Vector3.new(-9479, 141, 5566))
    addTP("Cake Island", Vector3.new(-2021, 37, -12028))
    addTP("Tiki Island", Vector3.new(-16547, 61, -173))
end

-- Cfg page
addSlider(pageCfg, "Tốc độ Teleport (Bay)", 100, 500, 220, function(v)
    State.TeleSpeed = v
end)
addButton(pageCfg, "Ẩn / Hiện UI (Thu nhỏ)", function()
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

-- Anti-AFK
LP.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

print("[Xnhau Hub] Đã tải! Logo: " .. LOGO .. " | Sea: " .. sea)
