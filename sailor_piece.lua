--[[
    Sailor Piece Hub | Rayfield UI
    Auto Farm (Mobs/Quests/Bosses) / Fruit ESP + Auto Grab / Auto Raid / Island Teleports / Stat Auto-Farm
    Game ID: 5299571073
]]

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Sailor Piece Hub",
    LoadingTitle = "NightmareHub",
    LoadingSubtitle = "Enjoy!",
    Theme = "Default",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings = false,
})

local State = {
    AutoFarm = false,
    AutoQuest = false,
    AutoBoss = false,
    AutoRaid = false,
    FruitESP = false,
    AutoGrabFruit = false,
    AutoStat = false,
    SelectedStat = "Melee",
    FarmDistance = 15,
    GrabRange = 250,
}

-- ================= Helpers =================
local function getCharacter()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function getRoot()
    local char = getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local char = getCharacter()
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function safeTeleport(cframe)
    local root = getRoot()
    if root then
        pcall(function()
            root.CFrame = cframe
        end)
    end
end

local function fireRemote(path, ...)
    local args = { ... }
    pcall(function()
        local remote = ReplicatedStorage
        for _, name in ipairs(path) do
            remote = remote:FindFirstChild(name)
            if not remote then return end
        end
        if remote:IsA("RemoteEvent") then
            remote:FireServer(unpack(args))
        elseif remote:IsA("RemoteFunction") then
            remote:InvokeServer(unpack(args))
        end
    end)
end

-- Find mob/boss folders (common layouts)
local function getEnemyContainer()
    return Workspace:FindFirstChild("Enemies")
        or Workspace:FindFirstChild("Mobs")
        or Workspace:FindFirstChild("NPCs")
        or Workspace
end

local function isBossName(name)
    local lowered = name:lower()
    return lowered:find("boss") or lowered:find("admiral") or lowered:find("captain") or lowered:find("warlord")
end

local function getNearestEnemy(bossOnly)
    local root = getRoot()
    if not root then return nil end
    local nearest, dist = nil, math.huge
    for _, mob in ipairs(getEnemyContainer():GetChildren()) do
        local hum = mob:FindFirstChildOfClass("Humanoid")
        local part = mob:FindFirstChild("HumanoidRootPart")
        if hum and part and hum.Health > 0 then
            if not bossOnly or isBossName(mob.Name) then
                local d = (part.Position - root.Position).Magnitude
                if d < dist then
                    nearest, dist = mob, d
                end
            end
        end
    end
    return nearest
end

local function attack()
    -- try common attack remotes, fall back to tool activation
    fireRemote({ "Remotes", "Combat" })
    fireRemote({ "Remotes", "Attack" })
    pcall(function()
        local char = getCharacter()
        local tool = char and char:FindFirstChildOfClass("Tool")
        if tool then
            tool:Activate()
        end
    end)
end

-- ================= Anti AFK =================
pcall(function()
    LocalPlayer.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

-- ================= Tabs =================
local FarmTab = Window:CreateTab("Auto Farm", 4483362458)
local FruitTab = Window:CreateTab("Fruits", 4483362458)
local RaidTab = Window:CreateTab("Raids & Bosses", 4483362458)
local TeleportTab = Window:CreateTab("Teleports", 4483362458)
local StatTab = Window:CreateTab("Stats", 4483362458)

-- ================= Auto Farm =================
FarmTab:CreateSection("Mob Farm")

FarmTab:CreateToggle({
    Name = "Auto Farm Mobs",
    CurrentValue = false,
    Flag = "AutoFarm",
    Callback = function(value)
        State.AutoFarm = value
        task.spawn(function()
            while State.AutoFarm do
                pcall(function()
                    local mob = getNearestEnemy(false)
                    local root = getRoot()
                    if mob and root then
                        local part = mob:FindFirstChild("HumanoidRootPart")
                        safeTeleport(part.CFrame * CFrame.new(0, State.FarmDistance / 3, State.FarmDistance / 3))
                        attack()
                    end
                end)
                task.wait(0.15)
            end
        end)
    end,
})

FarmTab:CreateSlider({
    Name = "Farm Hover Distance",
    Range = { 5, 30 },
    Increment = 1,
    Suffix = " studs",
    CurrentValue = 15,
    Flag = "FarmDistance",
    Callback = function(value)
        State.FarmDistance = value
    end,
})

FarmTab:CreateSection("Quests")

FarmTab:CreateToggle({
    Name = "Auto Accept Quest",
    CurrentValue = false,
    Flag = "AutoQuest",
    Callback = function(value)
        State.AutoQuest = value
        task.spawn(function()
            while State.AutoQuest do
                fireRemote({ "Remotes", "StartQuest" })
                fireRemote({ "Remotes", "AcceptQuest" })
                task.wait(2)
            end
        end)
    end,
})

FarmTab:CreateButton({
    Name = "Abandon Current Quest",
    Callback = function()
        fireRemote({ "Remotes", "AbandonQuest" })
        Rayfield:Notify({ Title = "Quest", Content = "Abandon request sent.", Duration = 3 })
    end,
})

-- ================= Fruits =================
FruitTab:CreateSection("Devil Fruit ESP")

local fruitHighlights = {}

local function isFruit(obj)
    local lowered = obj.Name:lower()
    return lowered:find("fruit") and (obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("BasePart"))
end

local function clearFruitESP()
    for _, h in ipairs(fruitHighlights) do
        pcall(function() h:Destroy() end)
    end
    fruitHighlights = {}
end

FruitTab:CreateToggle({
    Name = "Fruit ESP",
    CurrentValue = false,
    Flag = "FruitESP",
    Callback = function(value)
        State.FruitESP = value
        task.spawn(function()
            while State.FruitESP do
                clearFruitESP()
                pcall(function()
                    for _, obj in ipairs(Workspace:GetChildren()) do
                        if isFruit(obj) then
                            local adornee = obj:IsA("BasePart") and obj
                                or obj:FindFirstChildWhichIsA("BasePart", true)
                            if adornee then
                                local billboard = Instance.new("BillboardGui")
                                billboard.Size = UDim2.new(0, 120, 0, 30)
                                billboard.AlwaysOnTop = true
                                billboard.Adornee = adornee
                                local label = Instance.new("TextLabel", billboard)
                                label.Size = UDim2.new(1, 0, 1, 0)
                                label.BackgroundTransparency = 1
                                label.TextColor3 = Color3.fromRGB(255, 90, 255)
                                label.TextStrokeTransparency = 0.3
                                label.Text = obj.Name
                                billboard.Parent = adornee
                                table.insert(fruitHighlights, billboard)

                                local highlight = Instance.new("Highlight")
                                highlight.FillColor = Color3.fromRGB(255, 90, 255)
                                highlight.FillTransparency = 0.6
                                highlight.Parent = obj
                                table.insert(fruitHighlights, highlight)
                            end
                        end
                    end
                end)
                task.wait(3)
            end
            clearFruitESP()
        end)
    end,
})

FruitTab:CreateSection("Auto Grab")

FruitTab:CreateToggle({
    Name = "Auto Grab Fruits",
    CurrentValue = false,
    Flag = "AutoGrabFruit",
    Callback = function(value)
        State.AutoGrabFruit = value
        task.spawn(function()
            while State.AutoGrabFruit do
                pcall(function()
                    local root = getRoot()
                    if not root then return end
                    for _, obj in ipairs(Workspace:GetChildren()) do
                        if isFruit(obj) then
                            local part = obj:IsA("BasePart") and obj
                                or obj:FindFirstChildWhichIsA("BasePart", true)
                            if part and (part.Position - root.Position).Magnitude <= State.GrabRange then
                                local old = root.CFrame
                                safeTeleport(part.CFrame)
                                task.wait(0.4)
                                fireRemote({ "Remotes", "PickupFruit" }, obj)
                                safeTeleport(old)
                            end
                        end
                    end
                end)
                task.wait(2)
            end
        end)
    end,
})

FruitTab:CreateSlider({
    Name = "Grab Range",
    Range = { 50, 1000 },
    Increment = 50,
    Suffix = " studs",
    CurrentValue = 250,
    Flag = "GrabRange",
    Callback = function(value)
        State.GrabRange = value
    end,
})

-- ================= Raids & Bosses =================
RaidTab:CreateSection("Bosses")

RaidTab:CreateToggle({
    Name = "Auto Boss Farm",
    CurrentValue = false,
    Flag = "AutoBoss",
    Callback = function(value)
        State.AutoBoss = value
        task.spawn(function()
            while State.AutoBoss do
                pcall(function()
                    local boss = getNearestEnemy(true)
                    if boss then
                        local part = boss:FindFirstChild("HumanoidRootPart")
                        safeTeleport(part.CFrame * CFrame.new(0, 8, 8))
                        attack()
                    end
                end)
                task.wait(0.15)
            end
        end)
    end,
})

RaidTab:CreateSection("Raids")

RaidTab:CreateToggle({
    Name = "Auto Join Raid",
    CurrentValue = false,
    Flag = "AutoRaid",
    Callback = function(value)
        State.AutoRaid = value
        task.spawn(function()
            while State.AutoRaid do
                fireRemote({ "Remotes", "JoinRaid" })
                fireRemote({ "Remotes", "StartRaid" })
                task.wait(5)
            end
        end)
    end,
})

RaidTab:CreateButton({
    Name = "Leave Raid",
    Callback = function()
        fireRemote({ "Remotes", "LeaveRaid" })
    end,
})

-- ================= Teleports =================
TeleportTab:CreateSection("Islands")

-- Scan for spawn/island markers, fall back to preset coordinates
local Islands = {
    ["Starter Island"] = CFrame.new(0, 50, 0),
    ["Marine Base"] = CFrame.new(-2500, 50, 2000),
    ["Jungle Island"] = CFrame.new(-1600, 40, 3800),
    ["Desert Island"] = CFrame.new(950, 30, 4400),
    ["Snow Island"] = CFrame.new(1200, 100, -1300),
    ["Sky Island"] = CFrame.new(-4900, 800, -1900),
    ["Volcano Island"] = CFrame.new(-5300, 80, 8500),
}

pcall(function()
    local islandsFolder = Workspace:FindFirstChild("Islands") or Workspace:FindFirstChild("Map")
    if islandsFolder then
        for _, island in ipairs(islandsFolder:GetChildren()) do
            local part = island:FindFirstChild("Spawn") or island:FindFirstChildWhichIsA("BasePart")
            if part then
                Islands[island.Name] = part.CFrame + Vector3.new(0, 10, 0)
            end
        end
    end
end)

local islandNames = {}
for name in pairs(Islands) do
    table.insert(islandNames, name)
end
table.sort(islandNames)

local selectedIsland = islandNames[1]

TeleportTab:CreateDropdown({
    Name = "Select Island",
    Options = islandNames,
    CurrentOption = { selectedIsland },
    Flag = "IslandSelect",
    Callback = function(option)
        selectedIsland = type(option) == "table" and option[1] or option
    end,
})

TeleportTab:CreateButton({
    Name = "Teleport to Island",
    Callback = function()
        local cf = Islands[selectedIsland]
        if cf then
            safeTeleport(cf)
            Rayfield:Notify({ Title = "Teleport", Content = "Teleported to " .. selectedIsland, Duration = 3 })
        end
    end,
})

TeleportTab:CreateSection("Players")

TeleportTab:CreateButton({
    Name = "Teleport to Nearest Player",
    Callback = function()
        pcall(function()
            local root = getRoot()
            local nearest, dist = nil, math.huge
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LocalPlayer and plr.Character then
                    local part = plr.Character:FindFirstChild("HumanoidRootPart")
                    if part then
                        local d = (part.Position - root.Position).Magnitude
                        if d < dist then
                            nearest, dist = part, d
                        end
                    end
                end
            end
            if nearest then
                safeTeleport(nearest.CFrame * CFrame.new(0, 0, 4))
            end
        end)
    end,
})

-- ================= Stats =================
StatTab:CreateSection("Stat Auto-Farm")

StatTab:CreateDropdown({
    Name = "Stat to Train",
    Options = { "Melee", "Defense", "Sword", "Gun", "Fruit" },
    CurrentOption = { "Melee" },
    Flag = "StatSelect",
    Callback = function(option)
        State.SelectedStat = type(option) == "table" and option[1] or option
    end,
})

StatTab:CreateToggle({
    Name = "Auto Add Stat Points",
    CurrentValue = false,
    Flag = "AutoStat",
    Callback = function(value)
        State.AutoStat = value
        task.spawn(function()
            while State.AutoStat do
                fireRemote({ "Remotes", "AddPoint" }, State.SelectedStat, 1)
                fireRemote({ "Remotes", "AddStat" }, State.SelectedStat, 1)
                task.wait(1)
            end
        end)
    end,
})

StatTab:CreateButton({
    Name = "Add 10 Points Now",
    Callback = function()
        for _ = 1, 10 do
            fireRemote({ "Remotes", "AddPoint" }, State.SelectedStat, 1)
            fireRemote({ "Remotes", "AddStat" }, State.SelectedStat, 1)
        end
        Rayfield:Notify({ Title = "Stats", Content = "10 points sent to " .. State.SelectedStat, Duration = 3 })
    end,
})

Rayfield:Notify({
    Title = "Sailor Piece Hub",
    Content = "Loaded successfully. Enjoy!",
    Duration = 5,
})
