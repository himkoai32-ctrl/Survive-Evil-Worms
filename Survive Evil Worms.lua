local _0x4F4F = 102572017957768
if game.PlaceId ~= _0x4F4F then return end
local _0x3EB2 = {
AimSilent = false,
FOV = 50,
MaxDistance = 500,
MinAlpha = 0.5,
Priority ="nearest",
MultiTarget = false,
MaxTargets = 5,
TargetGap = 0.015,
TimeStep = 0.05,
StraightBullet = false,
ShowFOV = false,
Debug = false,
}
local _0x9E92 = game:GetService("Players")
local _0x96A0 = game:GetService("ReplicatedStorage")
local _0xA649 = game:GetService("Workspace")
local _0xC573 = _0xA649.CurrentCamera
local _0xE69A = _0x9E92.LocalPlayer
local _0x8D54 = (pcall(function() return game:GetService("CoreGui") end))
and game:GetService("CoreGui")
or _0xE69A:WaitForChild("PlayerGui")
local _0xEED1 = _0x96A0:WaitForChild("Services"):WaitForChild("CombatService")
local _0x82B4 = _0x96A0:WaitForChild("Services"):WaitForChild("ToolService")
local _0xF398 = require(_0xEED1:WaitForChild("CombatController"))
local _0xAB50 = require(_0xEED1:WaitForChild("Shared"):WaitForChild("CombatPackets"))
local _0x3C78 = require(_0x82B4:WaitForChild("WeaponKit"))
local _0x9785 = require(_0x96A0:WaitForChild("WormSwarm"):WaitForChild("ClientState"))
local _0x7F12 = {
hookedTS = false,
hookedSpread = false,
origTS = nil,
origGetSpread = nil,
counter = 0,
busy = false,
_0xC4F8 = nil,
lastTarget = nil,
_0x2DF9 = nil,
}
local function _0x5D0A()
local _0x22B1, _0x063E = _0x9785.View, _0x9785.Info
if not _0x22B1 or not _0x063E then return {} end
local _0x6D3A = _0x22B1.W or 0
local _0xE7B4 = _0x063E.beads or 7
local _0x6FD7, _0x09EF, _0xA7F6 = _0x22B1.rx, _0x22B1.ry, _0x22B1.rz
local _0x59E9, _0x8E3E, _0x79DE = _0x22B1.dx, _0x22B1.dy, _0x22B1.dz
local _0x9A04 = _0x9785.Alphas or {}
local _0x58DB = _0x9785.Dead or {}
local _0x1C60 = {}
for w = 1, _0x6D3A do
if not _0x58DB[w] and (_0x9A04[w] or 0) >= _0x3EB2.MinAlpha then
local _0x03D3 = (w - 1) * _0xE7B4
local _0xD044 = _0x9A04[w] or 1
local function _0x6E04(idx)
return Vector3.new(
_0x6FD7[idx] + ((_0x59E9[idx] or _0x6FD7[idx]) - _0x6FD7[idx]) * _0xD044,
_0x09EF[idx] + ((_0x8E3E[idx] or _0x09EF[idx]) - _0x09EF[idx]) * _0xD044,
_0xA7F6[idx] + ((_0x79DE[idx] or _0xA7F6[idx]) - _0xA7F6[idx]) * _0xD044
)
end
local _0x053D = _0x6E04(_0x03D3 + _0xE7B4)
local _0x4881 = _0x6E04(_0x03D3 + math.floor(_0xE7B4 / 2) + 1)
table.insert(_0x1C60, {
id = w,
_0x053D = _0x053D,
_0x4881 = _0x4881,
alpha = _0x9A04[w] or 0,
thick = (w % 4 == 0),
})
end
end
return _0x1C60
end
local function _0x6386(origin, _0x90C3, maxCount)
local _0x1C60 = _0x5D0A()
if #_0x1C60 == 0 then return {} end
local _0xB8AD = math.cos(math.rad(_0x3EB2.FOV * 0.5))
local _0x0D16 = {}
for _, w in ipairs(_0x1C60) do
local _0x4287 = w.head - origin
local _0x6468 = _0x4287.Magnitude
if _0x6468 > 0.01 and _0x6468 <= _0x3EB2.MaxDistance then
local _0x91D3 = _0x4287 / _0x6468
if _0x90C3:Dot(_0x91D3) >= _0xB8AD then
local _0xCF51 = _0x6468
if _0x3EB2.Priority =="thick"then
_0xCF51 = (w.thick and 0 or 1000) + _0x6468
end
table.insert(_0x0D16, {
id = w.id, _0x6E04 = w.head, _0x6468 = _0x6468, _0x91D3 = _0x91D3, _0xCF51 = _0xCF51
})
end
end
end
table.sort(_0x0D16, function(_0xD044, b) return _0xD044.score < b.score end)
local _0x5734 = {}
for i = 1, math.min(#_0x0D16, maxCount or 1) do
_0x5734[i] = _0x0D16[i]
end
return _0x5734
end
local function _0xBB8A()
local _0x76C0 = _0xAB50 and _0xAB50.Shoot
if not _0x76C0 then return nil, nil end
for _, m in ipairs({"Fire","FireServer","Send"}) do
if type(_0x76C0[m]) =="function"then return _0x76C0, m end
end
if _0x76C0.Event and type(_0x76C0.Event.FireServer) =="function"then
return _0x76C0.Event,"FireServer"end
return nil, nil
end
local function _0x4937()
if _0x7F12.hookedSpread or type(_0x3C78.GetSpread) ~="function"then return end
_0x7F12.origGetSpread = _0x3C78.GetSpread
_0x3C78.GetSpread = function(gunName, isAiming)
if _0x3EB2.StraightBullet then return 0 end
return _0x7F12.origGetSpread(gunName, isAiming)
end
_0x7F12.hookedSpread = true
end
local function _0x9296()
if _0x7F12.hookedTS or type(_0xF398.TryShoot) ~="function"then return end
_0x7F12.origTS = _0xF398.TryShoot
local _0x5FC5 = _0x7F12.origTS
_0xF398.TryShoot = function(origin, _0x91D3, gunArg, pelletSeed)
if not _0x3EB2.AimSilent and not _0x3EB2.MultiTarget then
return _0x5FC5(origin, _0x91D3, gunArg, pelletSeed)
end
if typeof(_0x91D3) ~="Vector3"or not _0xC573 then
return _0x5FC5(origin, _0x91D3, gunArg, pelletSeed)
end
local _0x90C3 = _0x91D3.Unit
local _0xA641 = _0xC573.CFrame.Position
local _0xC863 = origin
if typeof(origin) =="Vector3"and (_0xA641 - origin).Magnitude > 8 then
_0xC863 = _0xA641
end
local _0xE5F1 = _0x3EB2.MultiTarget and math.max(1, _0x3EB2.MaxTargets) or 1
local _0xF95E = _0x6386(_0xC863, _0x90C3, _0xE5F1)
if #_0xF95E == 0 then
return _0x5FC5(_0xC863, _0x91D3, gunArg, pelletSeed)
end
local _0x10CB = _0xF95E[1]
local _0x5E67 = (_0x10CB.pos - _0xC863)
if _0x5E67.Magnitude > 0.01 then
_0x5E67 = _0x5E67.Unit
else
_0x5E67 = _0x90C3
end
local _0xA63F = _0x5FC5(_0xC863, _0x5E67, gunArg, pelletSeed)
_0x7F12.lastTarget = _0x10CB.id
if _0x3EB2.Debug then
if #_0xF95E > 1 then
print(string.format("[N130] multi x%d | first=#%d", #_0xF95E, _0x10CB.id))
else
print(string.format("[N130] silent->head #%d dist=%.1f", _0x10CB.id, _0x10CB.dist))
end
end
if _0x3EB2.MultiTarget and #_0xF95E > 1 then
local _0x76C0, _0xE08A = _0xBB8A()
local _0xF235 = type(gunArg) =="number"and gunArg or nil
if _0x76C0 and _0xE08A and _0xF235 then
local _0xEB56 = type(pelletSeed) =="number"and pelletSeed or 0
local _0x1A87 = workspace:GetServerTimeNow()
local _0x91E5 = _0x7F12.counter
_0x7F12.counter = (_0x7F12.counter + #_0xF95E - 1) % 256
for i = 2, #_0xF95E do
local _0xEC35 = _0xF95E[i]
local _0x1407 = (_0xEC35.pos - _0xC863)
if _0x1407.Magnitude > 0.01 then
_0x1407 = _0x1407.Unit
else
_0x1407 = _0x5E67
end
local _0x3224 = (_0x91E5 + (i - 1)) % 256
local _0x3A9B = _0x1A87 - (i - 1) * _0x3EB2.TimeStep
task.delay((i - 1) * _0x3EB2.TargetGap, function()
if not _0x3EB2.MultiTarget then return end
pcall(function()
_0x76C0[_0xE08A](_0x76C0, _0xF235, _0xC863, _0x1407, _0x3A9B, _0xEB56, _0x3224)
end)
end)
end
end
end
return _0xA63F
end
_0x7F12.hookedTS = true
end
local function _0x01ED()
local _0x8525 = _0x8D54:FindFirstChild("N130_FOV_GUI")
if _0x8525 then _0x8525:Destroy() end
local _0xC4F8 = Instance.new("ScreenGui")
_0xC4F8.Name ="N130_FOV_GUI"_0xC4F8.ResetOnSpawn = false
_0xC4F8.IgnoreGuiInset = true
_0xC4F8.DisplayOrder = 10
_0xC4F8.Parent = _0x8D54
_0x7F12.fovGui = _0xC4F8
local _0x547F = Instance.new("Frame")
_0x547F.BackgroundTransparency = 1
_0x547F.AnchorPoint = Vector2.new(0.5, 0.5)
_0x547F.Position = UDim2.new(0.5, 0, 0.5, 0)
_0x547F.Size = UDim2.new(0, 200, 0, 200)
_0x547F.Parent = _0xC4F8
local _0x91E8 = Instance.new("UICorner"); _0x91E8.CornerRadius = UDim.new(1, 0); _0x91E8.Parent = _0x547F
local _0x6A34 = Instance.new("UIStroke")
_0x6A34.Color = Color3.fromRGB(120, 255, 120)
_0x6A34.Thickness = 1.5
_0x6A34.Transparency = 0.2
_0x6A34.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
_0x6A34.Parent = _0x547F
local _0x7B8E = Instance.new("Frame")
_0x7B8E.Size = UDim2.new(0, 4, 0, 4)
_0x7B8E.AnchorPoint = Vector2.new(0.5, 0.5)
_0x7B8E.Position = UDim2.new(0.5, 0, 0.5, 0)
_0x7B8E.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
_0x7B8E.BorderSizePixel = 0
_0x7B8E.Parent = _0xC4F8
local _0x076B = Instance.new("UICorner"); _0x076B.CornerRadius = UDim.new(1, 0); _0x076B.Parent = _0x7B8E
local function _0x2DF9()
if not _0x547F or not _0x547F.Parent then return end
local _0x19DB = _0xC573 and _0xC573.ViewportSize or Vector2.new(800, 600)
local _0xB433 = math.rad(_0x3EB2.FOV * 0.5)
local _0x6970 = math.rad(40)
local _0xF228 = math.tan(_0xB433) / math.tan(_0x6970) * (_0x19DB.Y * 0.5)
_0xF228 = math.clamp(_0xF228, 20, math.min(_0x19DB.X, _0x19DB.Y) * 0.48)
_0x547F.Size = UDim2.new(0, _0xF228 * 2, 0, _0xF228 * 2)
end
_0x2DF9()
if _0xC573 then
_0xC573:GetPropertyChangedSignal("ViewportSize"):Connect(_0x2DF9)
end
_0x7F12.updateFOV = _0x2DF9
_0xC4F8.Enabled = _0x3EB2.ShowFOV
end
local _0x1C2C ="https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"local _0xFB1A = loadstring(game:HttpGet(_0x1C2C .."Library.lua"))()
local _0xD617 = loadstring(game:HttpGet(_0x1C2C .."addons/ThemeManager.lua"))()
local _0x382B = loadstring(game:HttpGet(_0x1C2C .."addons/SaveManager.lua"))()
local _0xF8C9 = _0xFB1A.Options
local _0x1B63 = _0xFB1A.Toggles
_0xFB1A.ForceCheckbox = false
_0xFB1A.ShowToggleFrameInKeybinds = true
local _0x2B81 = _0xFB1A:CreateWindow({
Title ="N130 ALL-IN-ONE",
Footer ="version: bench",
Icon = 95816097006870,
NotifySide ="Right",
ShowCustomCursor = true,
})
local _0xAED4 = {
Main = _0x2B81:AddTab("Main","user"),
["UI Settings"] = _0x2B81:AddTab("UI Settings","settings"),
}
local _0x0729 = _0xAED4.Main:AddGroupbox({
Side ="Left",
Name ="AimSilent",
IconName ="crosshair",
})
_0x0729:AddToggle("AimSilentToggle", {
Text ="AimSilent",
Tooltip ="Bật/tắt AimSilent (aim vào đầu worm trong FOV)",
Default = _0x3EB2.AimSilent,Callback = function(Value)
_0x3EB2.AimSilent = Value
if _0x3EB2.Debug then
print("[N130] AimSilent =", Value)
end
end,
})
_0x0729:AddSlider("FOVSlider", {
Text ="FOV (độ)",
Default = _0x3EB2.FOV,
Min = 10,
Max = 180,
Rounding = 0,
Suffix ="°",
Callback = function(Value)
_0x3EB2.FOV = Value
if _0x7F12.updateFOV then _0x7F12.updateFOV() end
end,
})
_0x0729:AddSlider("MaxDistanceSlider", {
Text ="MaxDistance (studs)",
Default = _0x3EB2.MaxDistance,
Min = 50,
Max = 5000,
Rounding = 0,
Callback = function(Value)
_0x3EB2.MaxDistance = Value
end,
})
_0x0729:AddDropdown("PriorityDropdown", {
Values = {"nearest","thick"},
Default = 1,
Multi = false,
Text ="Priority",
Tooltip ="nearest = gần nhất | thick = ưu tiên worm dày",
Callback = function(Value)
_0x3EB2.Priority = Value
end,
})
local _0xD8D5 = _0xAED4.Main:AddGroupbox({
Side ="Left",
Name ="Multi-Target",
IconName ="target",
})
_0xD8D5:AddToggle("MultiTargetToggle", {
Text ="Multi-Target",
Tooltip ="Bắn tỏa nhiều đầu worm trong 1 lần bắn",
Default = _0x3EB2.MultiTarget,Callback = function(Value)
_0x3EB2.MultiTarget = Value
if _0x3EB2.Debug then
print("[N130] MultiTarget =", Value)
end
end,
})
_0xD8D5:AddSlider("MaxTargetsSlider", {
Text ="MaxTargets",
Default = _0x3EB2.MaxTargets,
Min = 1,
Max = 50,
Rounding = 0,
Callback = function(Value)
_0x3EB2.MaxTargets = Value
end,
})
_0xD8D5:AddSlider("TargetGapSlider", {
Text ="TargetGap (giây)",
Default = _0x3EB2.TargetGap,
Min = 0,
Max = 0.1,
Rounding = 3,
Callback = function(Value)
_0x3EB2.TargetGap = Value
end,
})
_0xD8D5:AddSlider("TimeStepSlider", {
Text ="TimeStep (giây)",
Default = _0x3EB2.TimeStep,
Min = 0,
Max = 0.2,
Rounding = 3,
Callback = function(Value)
_0x3EB2.TimeStep = Value
end,
})
local _0x8C27 = _0xAED4.Main:AddGroupbox({
Side ="Right",
Name ="Straight Bullet",
IconName ="zap",
})
_0x8C27:AddToggle("StraightBulletToggle", {
Text ="Straight Bullet",
Tooltip ="Ép GetSpread = 0 (đạn bay thẳng)",
Default = _0x3EB2.StraightBullet,Callback = function(Value)
_0x3EB2.StraightBullet = Value
if _0x3EB2.StraightBullet then
_0x4937()
end
if _0x3EB2.Debug then
print("[N130] StraightBullet =", Value)
end
end,
})
local _0x47BA = _0xAED4.Main:AddGroupbox({
Side ="Right",
Name ="Misc",
IconName ="settings",
})
_0x47BA:AddToggle("ShowFOVToggle", {
Text ="Show FOV Circle",
Default = _0x3EB2.ShowFOV,Callback = function(Value)
_0x3EB2.ShowFOV = Value
if _0x7F12.fovGui then _0x7F12.fovGui.Enabled = Value end
end,
})
_0x47BA:AddToggle("DebugToggle", {
Text ="Debug Log",
Default = _0x3EB2.Debug,Callback = function(Value)
_0x3EB2.Debug = Value
end,
})
_0x47BA:AddDivider()
_0x47BA:AddButton({
Text ="Start All",
Func = function()
_0x3EB2.AimSilent = true
_0x3EB2.MultiTarget = true
_0x3EB2.StraightBullet = true
_0x4937()
if _0x1B63.AimSilentToggle then _0x1B63.AimSilentToggle:SetValue(true) end
if _0x1B63.MultiTargetToggle then _0x1B63.MultiTargetToggle:SetValue(true) end
if _0x1B63.StraightBulletToggle then _0x1B63.StraightBulletToggle:SetValue(true) end
end,
DoubleClick = false,
Tooltip ="Bật tất cả (AimSilent + MultiTarget + StraightBullet)",
})
_0x47BA:AddButton({
Text ="Stop All",
Func = function()
_0x3EB2.AimSilent = false
_0x3EB2.MultiTarget = false
_0x3EB2.StraightBullet = false
if _0x1B63.AimSilentToggle then _0x1B63.AimSilentToggle:SetValue(false) end
if _0x1B63.MultiTargetToggle then _0x1B63.MultiTargetToggle:SetValue(false) end
if _0x1B63.StraightBulletToggle then _0x1B63.StraightBulletToggle:SetValue(false) end
end,
DoubleClick = false,
Tooltip ="Tắt tất cả",
})
local _0x50C0 = _0xAED4["UI Settings"]:AddGroupbox({
Side ="Left",
Name ="Menu",
IconName ="wrench",
})
_0x50C0:AddToggle("KeybindMenuOpen", {
Default = _0xFB1A.KeybindFrame.Visible,
Text ="Open Keybind Menu",
Callback = function(value)
_0xFB1A.KeybindFrame.Visible = value
end,
})
_0x50C0:AddToggle("ShowCustomCursor", {
Text ="Custom Cursor",
Default = _0xFB1A.ShowCustomCursor,
Callback = function(Value)
_0xFB1A.ShowCustomCursor = Value
end,
})
_0x50C0:AddToggle("AlwaysOnTop", {
Text ="Always On Top",
Default = false,
Callback = function(Value)
_0x2B81:SetAlwaysOnTop(Value)
end,
})
_0x50C0:AddDropdown("NotificationSide", {
Values = {"Left","Right"},
Default ="Right",
Text ="Notification Side",
Callback = function(Value)
_0xFB1A:SetNotifySide(Value)
end,
})
_0x50C0:AddDropdown("DPIDropdown", {
Values = {"50%","75%","100%","125%","150%","175%","200%"},
Default ="100%",
Text ="DPI Scale",
Callback = function(Value)
Value = Value:gsub("%%","")
local _0xF5A8 = tonumber(Value)
_0xFB1A:SetDPIScale(_0xF5A8)
end,
})
_0x50C0:AddSlider("UICornerSlider", {
Text ="Corner Radius",
Default = _0xFB1A.CornerRadius,
Min = 0,
Max = 20,
Rounding = 0,
Callback = function(value)
_0x2B81:SetCornerRadius(value)
end,
})
_0x50C0:AddDivider()
_0x50C0:AddLabel("Menu bind")
:AddKeyPicker("MenuKeybind", { Default ="RightShift", NoUI = true, Text ="Menu keybind"})
_0x50C0:AddButton({
Text ="Unload",
Func = function()
_0xFB1A:Unload()
end,
DoubleClick = false,
})
_0xFB1A.ToggleKeybind = _0xF8C9.MenuKeybind
_0xD617:SetLibrary(_0xFB1A)
_0x382B:SetLibrary(_0xFB1A)
_0x382B:IgnoreThemeSettings()
_0x382B:SetIgnoreIndexes({"MenuKeybind"})
_0xD617:SetFolder("N130Bench")
_0x382B:SetFolder("N130Bench/worm")
_0x382B:BuildConfigSection(_0xAED4["UI Settings"])
_0xD617:ApplyToTab(_0xAED4["UI Settings"])
_0x382B:LoadAutoloadConfig()
_0x4937()
_0x9296()
_0x01ED()
_G.N130_AIO = {
Config = _0x3EB2,
_0x7F12 = _0x7F12,
_0xFB1A = _0xFB1A,
Stop = function()
_0x3EB2.AimSilent = false
_0x3EB2.MultiTarget = false
_0x3EB2.StraightBullet = false
if _0x1B63.AimSilentToggle then _0x1B63.AimSilentToggle:SetValue(false) end
if _0x1B63.MultiTargetToggle then _0x1B63.MultiTargetToggle:SetValue(false) end
if _0x1B63.StraightBulletToggle then _0x1B63.StraightBulletToggle:SetValue(false) end
end,
Start = function()
_0x3EB2.AimSilent = true
_0x3EB2.MultiTarget = true
_0x3EB2.StraightBullet = true
_0x4937()
if _0x1B63.AimSilentToggle then _0x1B63.AimSilentToggle:SetValue(true) end
if _0x1B63.MultiTargetToggle then _0x1B63.MultiTargetToggle:SetValue(true) end
if _0x1B63.StraightBulletToggle then _0x1B63.StraightBulletToggle:SetValue(true) end
end,
}