local GAME_ID = 102572017957768
if game.PlaceId ~= GAME_ID then return end

local CONFIG = {
    AimSilent      = false,
    FOV            = 50,
    MaxDistance    = 500,
    MinAlpha       = 0.5,
    Priority       = "nearest",
    MultiTarget    = false,
    MaxTargets     = 5,
    TargetGap      = 0.015,
    TimeStep       = 0.05,
    StraightBullet = false,
    ShowFOV        = false,
    Debug          = false,
}

local Players   = game:GetService("Players")
local RS        = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Camera    = Workspace.CurrentCamera
local LP        = Players.LocalPlayer
local CoreGui   = (pcall(function() return game:GetService("CoreGui") end))
                  and game:GetService("CoreGui")
                  or LP:WaitForChild("PlayerGui")

local CombatService = RS:WaitForChild("Services"):WaitForChild("CombatService")
local ToolService   = RS:WaitForChild("Services"):WaitForChild("ToolService")
local CombatCtrl    = require(CombatService:WaitForChild("CombatController"))
local CombatPackets = require(CombatService:WaitForChild("Shared"):WaitForChild("CombatPackets"))
local WeaponKit     = require(ToolService:WaitForChild("WeaponKit"))
local ClientState   = require(RS:WaitForChild("WormSwarm"):WaitForChild("ClientState"))

local State = {
    hookedTS      = false,
    hookedSpread  = false,
    origTS        = nil,
    origGetSpread = nil,
    counter       = 0,
    busy          = false,
    fovGui        = nil,
    lastTarget    = nil,
    updateFOV     = nil,
}

local function scanWormHeads()
    local View, Info = ClientState.View, ClientState.Info
    if not View or not Info then return {} end
    local W     = View.W or 0
    local beads = Info.beads or 7
    local rx, ry, rz = View.rx, View.ry, View.rz
    local dx, dy, dz = View.dx, View.dy, View.dz
    local alphas = ClientState.Alphas or {}
    local dead   = ClientState.Dead or {}

    local list = {}
    for w = 1, W do
        if not dead[w] and (alphas[w] or 0) >= CONFIG.MinAlpha then
            local base = (w - 1) * beads
            local a = alphas[w] or 1
            local function pos(idx)
                return Vector3.new(
                    rx[idx] + ((dx[idx] or rx[idx]) - rx[idx]) * a,
                    ry[idx] + ((dy[idx] or ry[idx]) - ry[idx]) * a,
                    rz[idx] + ((dz[idx] or rz[idx]) - rz[idx]) * a
                )
            end
            local head = pos(base + beads)
            local mid  = pos(base + math.floor(beads / 2) + 1)
            table.insert(list, {
                id    = w,
                head  = head,
                mid   = mid,
                alpha = alphas[w] or 0,
                thick = (w % 4 == 0),
            })
        end
    end
    return list
end

local function pickTargets(origin, lookDir, maxCount)
    local list = scanWormHeads()
    if #list == 0 then return {} end

    local fovCos = math.cos(math.rad(CONFIG.FOV * 0.5))
    local candidates = {}

    for _, w in ipairs(list) do
        local delta = w.head - origin
        local dist  = delta.Magnitude
        if dist > 0.01 and dist <= CONFIG.MaxDistance then
            local dir = delta / dist
            if lookDir:Dot(dir) >= fovCos then
                local score = dist
                if CONFIG.Priority == "thick" then
                    score = (w.thick and 0 or 1000) + dist
                end
                table.insert(candidates, {
                    id = w.id, pos = w.head, dist = dist, dir = dir, score = score
                })
            end
        end
    end

    table.sort(candidates, function(a, b) return a.score < b.score end)

    local out = {}
    for i = 1, math.min(#candidates, maxCount or 1) do
        out[i] = candidates[i]
    end
    return out
end

local function getShootPacket()
    local pkt = CombatPackets and CombatPackets.Shoot
    if not pkt then return nil, nil end
    for _, m in ipairs({ "Fire", "FireServer", "Send" }) do
        if type(pkt[m]) == "function" then return pkt, m end
    end
    if pkt.Event and type(pkt.Event.FireServer) == "function" then
        return pkt.Event, "FireServer"
    end
    return nil, nil
end

local function hookSpread()
    if State.hookedSpread or type(WeaponKit.GetSpread) ~= "function" then return end
    State.origGetSpread = WeaponKit.GetSpread
    WeaponKit.GetSpread = function(gunName, isAiming)
        if CONFIG.StraightBullet then return 0 end
        return State.origGetSpread(gunName, isAiming)
    end
    State.hookedSpread = true
end

local function hookTryShoot()
    if State.hookedTS or type(CombatCtrl.TryShoot) ~= "function" then return end
    State.origTS = CombatCtrl.TryShoot
    local orig = State.origTS

    CombatCtrl.TryShoot = function(origin, dir, gunArg, pelletSeed)
        if not CONFIG.AimSilent and not CONFIG.MultiTarget then
            return orig(origin, dir, gunArg, pelletSeed)
        end
        if typeof(dir) ~= "Vector3" or not Camera then
            return orig(origin, dir, gunArg, pelletSeed)
        end

        local lookDir = dir.Unit
        local camPos  = Camera.CFrame.Position
        local useOrigin = origin
        if typeof(origin) == "Vector3" and (camPos - origin).Magnitude > 8 then
            useOrigin = camPos
        end

        local count = CONFIG.MultiTarget and math.max(1, CONFIG.MaxTargets) or 1
        local targets = pickTargets(useOrigin, lookDir, count)

        if #targets == 0 then
            return orig(useOrigin, dir, gunArg, pelletSeed)
        end

        local first = targets[1]
        local firstDir = (first.pos - useOrigin)
        if firstDir.Magnitude > 0.01 then
            firstDir = firstDir.Unit
        else
            firstDir = lookDir
        end

        local res = orig(useOrigin, firstDir, gunArg, pelletSeed)
        State.lastTarget = first.id

        if CONFIG.Debug then
            if #targets > 1 then
                print(string.format("[N130] multi x%d | first=#%d", #targets, first.id))
            else
                print(string.format("[N130] silent->head #%d dist=%.1f", first.id, first.dist))
            end
        end

        if CONFIG.MultiTarget and #targets > 1 then
            local pkt, method = getShootPacket()
            local gunId = type(gunArg) == "number" and gunArg or nil
            if pkt and method and gunId then
                local seed = type(pelletSeed) == "number" and pelletSeed or 0
                local baseTime = workspace:GetServerTimeNow()
                local baseCtr  = State.counter
                State.counter = (State.counter + #targets - 1) % 256

                for i = 2, #targets do
                    local t = targets[i]
                    local d = (t.pos - useOrigin)
                    if d.Magnitude > 0.01 then
                        d = d.Unit
                    else
                        d = firstDir
                    end
                    local ctr = (baseCtr + (i - 1)) % 256
                    local st  = baseTime - (i - 1) * CONFIG.TimeStep

                    task.delay((i - 1) * CONFIG.TargetGap, function()
                        if not CONFIG.MultiTarget then return end
                        pcall(function()
                            pkt[method](pkt, gunId, useOrigin, d, st, seed, ctr)
                        end)
                    end)
                end
            end
        end

        return res
    end

    State.hookedTS = true
end

local function buildFOVCircle()
    local old = CoreGui:FindFirstChild("N130_FOV_GUI")
    if old then old:Destroy() end
    local fovGui = Instance.new("ScreenGui")
    fovGui.Name = "N130_FOV_GUI"
    fovGui.ResetOnSpawn = false
    fovGui.IgnoreGuiInset = true
    fovGui.DisplayOrder = 10
    fovGui.Parent = CoreGui
    State.fovGui = fovGui

    local ring = Instance.new("Frame")
    ring.BackgroundTransparency = 1
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.new(0.5, 0, 0.5, 0)
    ring.Size = UDim2.new(0, 200, 0, 200)
    ring.Parent = fovGui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(1, 0); corner.Parent = ring
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(120, 255, 120)
    stroke.Thickness = 1.5
    stroke.Transparency = 0.2
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = ring

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 4, 0, 4)
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Position = UDim2.new(0.5, 0, 0.5, 0)
    dot.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
    dot.BorderSizePixel = 0
    dot.Parent = fovGui
    local dc = Instance.new("UICorner"); dc.CornerRadius = UDim.new(1, 0); dc.Parent = dot

    local function updateFOV()
        if not ring or not ring.Parent then return end
        local vp = Camera and Camera.ViewportSize or Vector2.new(800, 600)
        local halfFov = math.rad(CONFIG.FOV * 0.5)
        local refFov  = math.rad(40)
        local radius = math.tan(halfFov) / math.tan(refFov) * (vp.Y * 0.5)
        radius = math.clamp(radius, 20, math.min(vp.X, vp.Y) * 0.48)
        ring.Size = UDim2.new(0, radius * 2, 0, radius * 2)
    end
    updateFOV()
    if Camera then
        Camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateFOV)
    end
    State.updateFOV = updateFOV
    fovGui.Enabled = CONFIG.ShowFOV
end

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

Library.ForceCheckbox = false
Library.ShowToggleFrameInKeybinds = true

local Window = Library:CreateWindow({
    Title = "N130 ALL-IN-ONE",
    Footer = "version: bench",
    Icon = 95816097006870,
    NotifySide = "Right",
    ShowCustomCursor = true,
})

local Tabs = {
    Main = Window:AddTab("Main", "user"),
    ["UI Settings"] = Window:AddTab("UI Settings", "settings"),
}

local AimGroup = Tabs.Main:AddGroupbox({
    Side = "Left",
    Name = "AimSilent",
    IconName = "crosshair",
})

AimGroup:AddToggle("AimSilentToggle", {
    Text = "AimSilent",
    Tooltip = "Toggle AimSilent (aim at worm head inside FOV)",
    Default = CONFIG.AimSilent,
    Callback = function(Value)
        CONFIG.AimSilent = Value
        if CONFIG.Debug then
            print("[N130] AimSilent =", Value)
        end
    end,
})

AimGroup:AddSlider("FOVSlider", {
    Text = "FOV (deg)",
    Default = CONFIG.FOV,
    Min = 10,
    Max = 180,
    Rounding = 0,
    Suffix = "°",
    Callback = function(Value)
        CONFIG.FOV = Value
        if State.updateFOV then State.updateFOV() end
    end,
})

AimGroup:AddSlider("MaxDistanceSlider", {
    Text = "MaxDistance (studs)",
    Default = CONFIG.MaxDistance,
    Min = 50,
    Max = 5000,
    Rounding = 0,
    Callback = function(Value)
        CONFIG.MaxDistance = Value
    end,
})

AimGroup:AddDropdown("PriorityDropdown", {
    Values = { "nearest", "thick" },
    Default = 1,
    Multi = false,
    Text = "Priority",
    Tooltip = "nearest = closest | thick = prioritize thick worm",
    Callback = function(Value)
        CONFIG.Priority = Value
    end,
})

local MultiGroup = Tabs.Main:AddGroupbox({
    Side = "Left",
    Name = "Multi-Target",
    IconName = "target",
})

MultiGroup:AddToggle("MultiTargetToggle", {
    Text = "Multi-Target",
    Tooltip = "Spread shots across multiple worm heads per shot",
    Default = CONFIG.MultiTarget,
    Callback = function(Value)
        CONFIG.MultiTarget = Value
        if CONFIG.Debug then
            print("[N130] MultiTarget =", Value)
        end
    end,
})

MultiGroup:AddSlider("MaxTargetsSlider", {
    Text = "MaxTargets",
    Default = CONFIG.MaxTargets,
    Min = 1,
    Max = 50,
    Rounding = 0,
    Callback = function(Value)
        CONFIG.MaxTargets = Value
    end,
})

MultiGroup:AddSlider("TargetGapSlider", {
    Text = "TargetGap (s)",
    Default = CONFIG.TargetGap,
    Min = 0,
    Max = 0.1,
    Rounding = 3,
    Callback = function(Value)
        CONFIG.TargetGap = Value
    end,
})

MultiGroup:AddSlider("TimeStepSlider", {
    Text = "TimeStep (s)",
    Default = CONFIG.TimeStep,
    Min = 0,
    Max = 0.2,
    Rounding = 3,
    Callback = function(Value)
        CONFIG.TimeStep = Value
    end,
})

local StraightGroup = Tabs.Main:AddGroupbox({
    Side = "Right",
    Name = "Straight Bullet",
    IconName = "zap",
})

StraightGroup:AddToggle("StraightBulletToggle", {
    Text = "Straight Bullet",
    Tooltip = "Force GetSpread = 0 (straight bullets)",
    Default = CONFIG.StraightBullet,
    Callback = function(Value)
        CONFIG.StraightBullet = Value
        if CONFIG.StraightBullet then
            hookSpread()
        end
        if CONFIG.Debug then
            print("[N130] StraightBullet =", Value)
        end
    end,
})

local MiscGroup = Tabs.Main:AddGroupbox({
    Side = "Right",
    Name = "Misc",
    IconName = "settings",
})

MiscGroup:AddToggle("ShowFOVToggle", {
    Text = "Show FOV Circle",
    Default = CONFIG.ShowFOV,
    Callback = function(Value)
        CONFIG.ShowFOV = Value
        if State.fovGui then State.fovGui.Enabled = Value end
    end,
})

MiscGroup:AddToggle("DebugToggle", {
    Text = "Debug Log",
    Default = CONFIG.Debug,
    Callback = function(Value)
        CONFIG.Debug = Value
    end,
})

MiscGroup:AddDivider()

MiscGroup:AddButton({
    Text = "Start All",
    Func = function()
        CONFIG.AimSilent = true
        CONFIG.MultiTarget = true
        CONFIG.StraightBullet = true
        hookSpread()
        if Toggles.AimSilentToggle then Toggles.AimSilentToggle:SetValue(true) end
        if Toggles.MultiTargetToggle then Toggles.MultiTargetToggle:SetValue(true) end
        if Toggles.StraightBulletToggle then Toggles.StraightBulletToggle:SetValue(true) end
    end,
    DoubleClick = false,
    Tooltip = "Enable all (AimSilent + MultiTarget + StraightBullet)",
})

MiscGroup:AddButton({
    Text = "Stop All",
    Func = function()
        CONFIG.AimSilent = false
        CONFIG.MultiTarget = false
        CONFIG.StraightBullet = false
        if Toggles.AimSilentToggle then Toggles.AimSilentToggle:SetValue(false) end
        if Toggles.MultiTargetToggle then Toggles.MultiTargetToggle:SetValue(false) end
        if Toggles.StraightBulletToggle then Toggles.StraightBulletToggle:SetValue(false) end
    end,
    DoubleClick = false,
    Tooltip = "Disable all",
})

local MenuGroup = Tabs["UI Settings"]:AddGroupbox({
    Side = "Left",
    Name = "Menu",
    IconName = "wrench",
})

MenuGroup:AddToggle("KeybindMenuOpen", {
    Default = Library.KeybindFrame.Visible,
    Text = "Open Keybind Menu",
    Callback = function(value)
        Library.KeybindFrame.Visible = value
    end,
})

MenuGroup:AddToggle("ShowCustomCursor", {
    Text = "Custom Cursor",
    Default = Library.ShowCustomCursor,
    Callback = function(Value)
        Library.ShowCustomCursor = Value
    end,
})

MenuGroup:AddToggle("AlwaysOnTop", {
    Text = "Always On Top",
    Default = false,
    Callback = function(Value)
        Window:SetAlwaysOnTop(Value)
    end,
})

MenuGroup:AddDropdown("NotificationSide", {
    Values = { "Left", "Right" },
    Default = "Right",
    Text = "Notification Side",
    Callback = function(Value)
        Library:SetNotifySide(Value)
    end,
})

MenuGroup:AddDropdown("DPIDropdown", {
    Values = { "50%", "75%", "100%", "125%", "150%", "175%", "200%" },
    Default = "100%",
    Text = "DPI Scale",
    Callback = function(Value)
        Value = Value:gsub("%%", "")
        local DPI = tonumber(Value)
        Library:SetDPIScale(DPI)
    end,
})

MenuGroup:AddSlider("UICornerSlider", {
    Text = "Corner Radius",
    Default = Library.CornerRadius,
    Min = 0,
    Max = 20,
    Rounding = 0,
    Callback = function(value)
        Window:SetCornerRadius(value)
    end,
})

MenuGroup:AddDivider()
MenuGroup:AddLabel("Menu bind")
    :AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = "Menu keybind" })

MenuGroup:AddButton({
    Text = "Unload",
    Func = function()
        Library:Unload()
    end,
    DoubleClick = false,
})

Library.ToggleKeybind = Options.MenuKeybind

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("N130Bench")
SaveManager:SetFolder("N130Bench/worm")
SaveManager:BuildConfigSection(Tabs["UI Settings"])
ThemeManager:ApplyToTab(Tabs["UI Settings"])
SaveManager:LoadAutoloadConfig()

hookSpread()
hookTryShoot()
buildFOVCircle()

_G.N130_AIO = {
    Config = CONFIG,
    State  = State,
    Library = Library,
    Stop  = function()
        CONFIG.AimSilent = false
        CONFIG.MultiTarget = false
        CONFIG.StraightBullet = false
        if Toggles.AimSilentToggle then Toggles.AimSilentToggle:SetValue(false) end
        if Toggles.MultiTargetToggle then Toggles.MultiTargetToggle:SetValue(false) end
        if Toggles.StraightBulletToggle then Toggles.StraightBulletToggle:SetValue(false) end
    end,
    Start = function()
        CONFIG.AimSilent = true
        CONFIG.MultiTarget = true
        CONFIG.StraightBullet = true
        hookSpread()
        if Toggles.AimSilentToggle then Toggles.AimSilentToggle:SetValue(true) end
        if Toggles.MultiTargetToggle then Toggles.MultiTargetToggle:SetValue(true) end
        if Toggles.StraightBulletToggle then Toggles.StraightBulletToggle:SetValue(true) end
    end,
}

print("[N130] Obsidian UI loaded. AimSilent=" .. tostring(CONFIG.AimSilent) ..
      " MultiTarget=" .. tostring(CONFIG.MultiTarget) ..
      " Straight=" .. tostring(CONFIG.StraightBullet))