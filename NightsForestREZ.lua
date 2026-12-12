-- ============================================================
-- NightsForestREZ v2.1 — 99 Nights in the Forest
-- Main (Bring / Tree Farm) · Auto (Food / Fuel / Eat / Cook)
-- ESP · Teleport · Player · Misc
-- Родной REZ-интерфейс. Телефон + ПК. Запускать внутри игры.
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local pg = player:WaitForChild("PlayerGui")

local genv = (getgenv and getgenv()) or _G
if typeof(genv.NightsForestREZ_Unload) == "function" then pcall(genv.NightsForestREZ_Unload) end
genv.NightsForestREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"
local VERSION = "2.1"

local Settings = {
	-- Main
	BringTarget = "Meat",
	BringRadius = 500,
	TreeFarm = false,
	TreeRadius = 30,
	TreeChopDelay = 0.15,
	-- Auto
	AutoFood = false,
	AutoFuel = false,
	AutoEat = false,
	AutoCook = false,
	EatThreshold = 40,
	-- Лес
	ESPItems = false, ESPMobs = false, ESPKids = false, ESPRange = 400,
	Instant = false, AutoPickup = false, PickupRange = 20, FullBright = false,
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

local SETTINGS_FILE = "NightsForestREZ_v21_settings.json"
local SAVE_KEYS = { "ESPItems", "ESPMobs", "ESPKids", "ESPRange", "PickupRange", "EatThreshold", "FullBright",
	"SpeedValue", "JumpValue", "FlySpeed", "GravityValue", "BringTarget", "BringRadius", "TreeRadius", "TreeChopDelay" }
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if typeof(d) == "table" then
			for _, k in ipairs(SAVE_KEYS) do
				if d[k] ~= nil and typeof(d[k]) == typeof(Settings[k]) then Settings[k] = d[k] end
			end
		end
	end
end)
local saveQueued = false
local function saveSettings()
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function()
			if not writefile then return end
			local d = {}
			for _, k in ipairs(SAVE_KEYS) do d[k] = Settings[k] end
			writefile(SETTINGS_FILE, HttpService:JSONEncode(d))
		end)
	end)
end

---------------------------------------------------------------- Помощники (родной REZ-стиль)
local C = {
	bg = Color3.fromRGB(14, 14, 22), bg2 = Color3.fromRGB(24, 18, 42), card = Color3.fromRGB(23, 23, 36),
	line = Color3.fromRGB(40, 40, 62), txt = Color3.fromRGB(235, 235, 247), mut = Color3.fromRGB(128, 128, 158),
	acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(192, 132, 252), off = Color3.fromRGB(44, 44, 66),
	green = Color3.fromRGB(34, 197, 94), red = Color3.fromRGB(239, 68, 68), gold = Color3.fromRGB(250, 204, 21),
}
local TI = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local conns = {}
local function track(c) conns[#conns + 1] = c return c end
local alive = true

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, t, tr)
	return new("UIStroke", { Color = color, Thickness = t or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function label(parent, text, size, color, bold)
	return new("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color,
		Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, RichText = true }, parent)
end

local function applyAsset(img, rel, onOk)
	task.spawn(function()
		local ok, a = pcall(function()
			local path = "HubREZ_" .. rel:gsub("[/\\]", "_")
			if not (isfile and isfile(path)) then writefile(path, game:HttpGet(GITHUB_RAW .. rel)) end
			return (getcustomasset or getsynasset)(path)
		end)
		if ok and a and img.Parent then img.Image = a if onOk then onOk() end end
	end)
end

local function makeDraggable(handle, target, onTap)
	local dragging, moved, startPos, startMouse, dragInput = false, false, nil, nil, nil
	local goal, cur = Vector2.zero, Vector2.zero
	local follow = nil
	local function stopFollow() if follow then follow:Disconnect() follow = nil end end
	local function startFollow()
		if follow then return end
		follow = RunService.RenderStepped:Connect(function(dt)
			if not target.Parent then stopFollow() return end
			cur = cur:Lerp(goal, 1 - math.exp(-dt * 24))
			local settled = not dragging and (goal - cur).Magnitude < 0.5
			if settled then cur = goal end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + cur.X, startPos.Y.Scale, startPos.Y.Offset + cur.Y)
			if settled then stopFollow() end
		end)
	end
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, dragInput = true, false, input
			stopFollow()
			startMouse, startPos = input.Position, target.Position
			cur, goal = Vector2.zero, Vector2.zero
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if not moved and onTap then onTap() end
				end
			end)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(input)
		local mine = input.UserInputType == Enum.UserInputType.MouseMovement or (input.UserInputType == Enum.UserInputType.Touch and input == dragInput)
		if dragging and mine then
			local d = input.Position - startMouse
			if d.Magnitude > 6 then moved = true end
			if moved then goal = Vector2.new(d.X, d.Y) startFollow() end
		end
	end))
end

---------------------------------------------------------------- GUI
local WIN_W, WIN_H, HEADER_H = 540, 430, 50
local GUI_NAME = "NightsForestREZ"
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local order = 0
local function nextOrder() order += 1 return order end
local function gradient(obj, c1, c2, rot) return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 0 }, obj) end

local function containers()
	local list = {}
	pcall(function() if gethui then list[#list + 1] = gethui() end end)
	pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
	list[#list + 1] = pg
	return list
end
for _, c in ipairs(containers()) do pcall(function() local o = c:FindFirstChild(GUI_NAME) if o then o:Destroy() end end) end

local gui = new("ScreenGui", { Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999 }, nil)
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
do
	local ok = pcall(function() if gethui then gui.Parent = gethui() else error("x") end end)
	if not (ok and gui.Parent) then
		ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
		if not (ok and gui.Parent) then gui.Parent = pg end
	end
end

local root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundTransparency = 1 }, gui)
local uiScale = new("UIScale", {}, root)
local function updateScale()
	local vp = camera.ViewportSize
	uiScale.Scale = math.clamp(math.min(vp.X * 0.94 / WIN_W, vp.Y * 0.9 / WIN_H), 0.45, 1.15)
end
updateScale()
track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))

local win = new("CanvasGroup", { Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundColor3 = C.bg, BorderSizePixel = 0, GroupTransparency = 1 }, root)
corner(win, 16)
local winBg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, win)
gradient(winBg, C.bg2, C.bg, 55)
local winStroke = stroke(win, C.acc, 1.5, 0.35)
gradient(winStroke, C.acc2, C.acc, 90)
TweenService:Create(win, TweenInfo.new(0.4), { GroupTransparency = 0 }):Play()

-- Заголовок
local header = new("Frame", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1 }, win)
local title = label(header, '<font color="#c084fc">NightsForest</font>REZ', 18, C.txt, true)
title.Position, title.Size = UDim2.fromOffset(54, 6), UDim2.new(0.6, 0, 0, 24)
local logo = new("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(12, 8), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit }, header)
applyAsset(logo, "gameimages/logo.png")
local sub = label(header, "99 Nights in the Forest  ·  v" .. VERSION .. "  ·  mobile + PC", 11, C.mut, false)
sub.Position, sub.Size = UDim2.fromOffset(54, 28), UDim2.new(0.6, 0, 0, 16)
new("Frame", { Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = C.line, BorderSizePixel = 0 }, header)

local function headerBtn(text, index, hover)
	local b = new("TextButton", { Text = text, TextSize = 16, Font = Enum.Font.GothamBold, TextColor3 = C.txt, BackgroundColor3 = C.card, AutoButtonColor = false,
		Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -(12 + 38 * index + 32), 0.5, -16) }, header)
	corner(b, 9) stroke(b, C.line, 1)
	b.MouseEnter:Connect(function() TweenService:Create(b, TI, { BackgroundColor3 = hover }):Play() end)
	b.MouseLeave:Connect(function() TweenService:Create(b, TI, { BackgroundColor3 = C.card }):Play() end)
	return b
end
local closeBtn = headerBtn("×", 0, C.red)
local bubbleBtn = headerBtn("–", 1, C.acc)
local rollBtn = headerBtn("^", 2, C.acc)
makeDraggable(header, root)

-- Тело
local body = new("Frame", { Position = UDim2.fromOffset(0, HEADER_H), Size = UDim2.new(1, 0, 1, -HEADER_H), BackgroundTransparency = 1 }, win)
local side = new("Frame", { Size = UDim2.new(0, 132, 1, 0), BackgroundTransparency = 1 }, body)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, side)
new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, side)
new("Frame", { Position = UDim2.new(0, 132, 0, 8), Size = UDim2.new(0, 1, 1, -16), BackgroundColor3 = C.line, BorderSizePixel = 0 }, body)
local content = new("Frame", { Position = UDim2.fromOffset(133, 0), Size = UDim2.new(1, -133, 1, 0), BackgroundTransparency = 1 }, body)

-- профиль игрока внизу сайдбара
do
	local pc = new("Frame", { Position = UDim2.new(0, 10, 1, -58), Size = UDim2.fromOffset(112, 48), BackgroundColor3 = C.card, BorderSizePixel = 0 }, body)
	corner(pc, 12) stroke(pc, C.line, 1)
	local av = new("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(7, 7), BackgroundColor3 = C.bg, BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150" }, pc)
	corner(av, 17)
	local nm = label(pc, player.DisplayName, 12, C.txt, true)
	nm.Position, nm.Size, nm.TextTruncate = UDim2.fromOffset(46, 8), UDim2.new(1, -50, 0, 16), Enum.TextTruncate.AtEnd
	local un = label(pc, "@" .. player.Name, 10, C.mut, false)
	un.Position, un.Size, un.TextTruncate = UDim2.fromOffset(46, 25), UDim2.new(1, -50, 0, 14), Enum.TextTruncate.AtEnd
end

-- Страницы / вкладки
local pages, tabs = {}, {}
local function newPage(name)
	local p = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.acc,
		AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, ScrollingDirection = Enum.ScrollingDirection.Y }, content)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, p)
	new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, p)
	pages[name] = p
	return p
end
local function selectTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, t in pairs(tabs) do
		local on = (n == name)
		TweenService:Create(t.btn, TI, { BackgroundTransparency = on and 0.75 or 1, TextColor3 = on and C.txt or C.mut }):Play()
		t.bar.Visible = on
	end
end
local function newTab(name, text)
	local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = C.acc, BackgroundTransparency = 1, Text = text, TextColor3 = C.mut, TextSize = 14,
		Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false, LayoutOrder = nextOrder() }, side)
	corner(b, 10)
	new("UIPadding", { PaddingLeft = UDim.new(0, 16) }, b)
	local bar = new("Frame", { Size = UDim2.new(0, 3, 0.6, 0), Position = UDim2.new(0, -10, 0.2, 0), BackgroundColor3 = C.acc2, BorderSizePixel = 0, Visible = false }, b)
	corner(bar, 2)
	b.MouseButton1Click:Connect(function() selectTab(name) end)
	tabs[name] = { btn = b, bar = bar }
end

-- Компоненты
local function section(parent, text)
	local l = label(parent, text, 11, C.mut, true)
	l.Size, l.LayoutOrder = UDim2.new(1, 0, 0, 18), nextOrder()
	return l
end
local function card(parent, h)
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.card, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
	corner(f, 12)
	local st = stroke(f, C.line, 1)
	f.MouseEnter:Connect(function() TweenService:Create(st, TI, { Color = C.acc }):Play() end)
	f.MouseLeave:Connect(function() TweenService:Create(st, TI, { Color = C.line }):Play() end)
	return f
end

local function newToggle(parent, text, subtext, key, onChange)
	local row = card(parent, 54)
	local t = label(row, text, 14, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -76, 0, 18)
	local s = label(row, subtext, 12, C.mut, false)
	s.Position, s.Size = UDim2.fromOffset(14, 28), UDim2.new(1, -76, 0, 16)
	local sw = new("TextButton", { Size = UDim2.fromOffset(46, 26), Position = UDim2.new(1, -60, 0.5, -13), Text = "", AutoButtonColor = false, BackgroundColor3 = C.off }, row)
	corner(sw, 13)
	local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(154, 154, 181), BorderSizePixel = 0 }, sw)
	corner(knob, 10)
	local state = Settings[key]
	local function render(anim)
		local info = anim and TI or TweenInfo.new(0)
		TweenService:Create(sw, info, { BackgroundColor3 = state and C.acc or C.off }):Play()
		TweenService:Create(knob, info, { Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
			BackgroundColor3 = state and Color3.new(1, 1, 1) or Color3.fromRGB(154, 154, 181) }):Play()
	end
	render(false)
	sw.MouseButton1Click:Connect(function() state = not state Settings[key] = state render(true) saveSettings() if onChange then onChange(state) end end)
	return row
end

local function newSlider(parent, text, key, min, max, suffix, step)
	step = step or 10
	local row = card(parent, 62)
	local t = label(row, text, 14, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 8), UDim2.new(0.6, 0, 0, 18)
	local v = label(row, "", 13, C.acc2, true)
	v.TextXAlignment = Enum.TextXAlignment.Right
	v.Position, v.Size = UDim2.new(0.5, 0, 0, 8), UDim2.new(0.5, -14, 0, 18)
	local trackF = new("Frame", { Position = UDim2.new(0, 14, 0, 42), Size = UDim2.new(1, -28, 0, 6), BackgroundColor3 = C.off, BorderSizePixel = 0 }, row)
	corner(trackF, 3)
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.acc, BorderSizePixel = 0 }, trackF)
	corner(fill, 3)
	gradient(fill, C.acc, C.acc2)
	local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2 }, trackF)
	corner(knob, 9)
	stroke(knob, C.acc, 2)
	local hit = new("TextButton", { Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, Text = "", ZIndex = 3 }, row)
	local function render()
		local a = (Settings[key] - min) / (max - min)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		v.Text = tostring(Settings[key]) .. suffix
	end
	local dragging, dragInput = false, nil
	local sf = parent:FindFirstAncestorOfClass("ScrollingFrame") or parent
	local function setX(x)
		local a = math.clamp((x - trackF.AbsolutePosition.X) / trackF.AbsoluteSize.X, 0, 1)
		Settings[key] = math.floor((min + (max - min) * a) / step + 0.5) * step
		render()
		saveSettings()
	end
	hit.InputBegan:Connect(function(i)
		if isPress(i) then
			dragging, dragInput = true, i
			if sf:IsA("ScrollingFrame") then sf.ScrollingEnabled = false end
			setX(i.Position.X)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or (i.UserInputType == Enum.UserInputType.Touch and i == dragInput)) then setX(i.Position.X) end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if dragging and isPress(i) and (i.UserInputType ~= Enum.UserInputType.Touch or i == dragInput) then
			dragging = false
			if sf:IsA("ScrollingFrame") then sf.ScrollingEnabled = true end
		end
	end))
	render()
	return row
end

local function newButton(parent, text, subtext, btnText, onClick)
	local row = card(parent, 54)
	local t = label(row, text, 14, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -124, 0, 18)
	local s = label(row, subtext, 12, C.mut, false)
	s.Position, s.Size, s.TextTruncate = UDim2.fromOffset(14, 28), UDim2.new(1, -124, 0, 16), Enum.TextTruncate.AtEnd
	local b = new("TextButton", { Size = UDim2.fromOffset(96, 30), Position = UDim2.new(1, -110, 0.5, -15), Text = btnText, TextColor3 = Color3.new(1, 1, 1),
		Font = Enum.Font.GothamBold, TextSize = 12, BackgroundColor3 = C.acc, AutoButtonColor = false }, row)
	corner(b, 9)
	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end
local function flash(btn, text)
	local old = btn:GetAttribute("t") or btn.Text
	btn:SetAttribute("t", old)
	btn.Text = text
	task.delay(1.6, function() if btn.Parent and btn.Text == text then btn.Text = old end end)
end

---------------------------------------------------------------- Движок: персонаж и Player
local P = Settings
local origGravity = workspace.Gravity
local weak = { __mode = "k" }
local origWalk, origJump, origUse, origCollide = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
local upHeld, downHeld = false, false
local flyBV, flyBG, controls
local flyBtns = {}

local function getChar()
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	return ch, hum, hrp
end

local function findControls()
	if controls then return end
	pcall(function()
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then controls = require(pm):GetControls() end
	end)
end
local function getMoveVector(hum)
	if controls then
		local ok, v = pcall(function() return controls:GetMoveVector() end)
		if ok and typeof(v) == "Vector3" then return v end
	end
	local cam = workspace.CurrentCamera
	if cam and hum then
		local v = cam.CFrame:VectorToObjectSpace(hum.MoveDirection)
		return Vector3.new(v.X, 0, v.Z)
	end
	return Vector3.zero
end

local function restoreSpeed()
	local _, hum = getChar()
	if hum and origWalk[hum] then hum.WalkSpeed = origWalk[hum] end
end
local function restoreJump()
	local _, hum = getChar()
	if hum and origJump[hum] then
		hum.UseJumpPower = origUse[hum]
		hum.JumpPower = origJump[hum]
	end
end
local function restoreCollide()
	local ch = player.Character
	if not ch then return end
	for _, p in ipairs(ch:GetDescendants()) do
		if p:IsA("BasePart") and origCollide[p] ~= nil then p.CanCollide = origCollide[p] end
	end
end
local function restoreGravity() workspace.Gravity = origGravity end
local function flyStop()
	if flyBV then flyBV:Destroy() end
	if flyBG then flyBG:Destroy() end
	flyBV, flyBG = nil, nil
	local _, hum = getChar()
	if hum then
		hum.PlatformStand = false
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
	end
end

if UserInputService.TouchEnabled then
	local function holdBtn(text, yOff, setter)
		local b = new("TextButton", { Size = UDim2.fromOffset(64, 44), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, yOff),
			Text = text, TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc,
			BackgroundTransparency = 0.25, AutoButtonColor = false, Visible = false, ZIndex = 40 }, gui)
		corner(b, 14)
		stroke(b, Color3.new(1, 1, 1), 1.5, 0.6)
		b.InputBegan:Connect(function(i)
			if isPress(i) then
				setter(true)
				i.Changed:Connect(function()
					if i.UserInputState == Enum.UserInputState.End then setter(false) end
				end)
			end
		end)
		flyBtns[#flyBtns + 1] = b
	end
	holdBtn("Вверх", -28, function(v) upHeld = v end)
	holdBtn("Вниз", 28, function(v) downHeld = v end)
end
local function showFlyBtns(v)
	for _, b in ipairs(flyBtns) do b.Visible = v end
end

---------------------------------------------------------------- Движок: лес (ESP, телепорты, предметы)
local function partOf(o)
	if o:IsA("BasePart") then return o end
	if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end
local function isPlayerChar(o) return Players:GetPlayerFromCharacter(o) ~= nil end
local function lname(o) return o.Name:lower() end
local function isKid(o)
	local n = lname(o)
	return n:find("child", 1, true) ~= nil or n:find("kid", 1, true) ~= nil
end
local function rootPart() local _, _, hrp = getChar() return hrp end

-- === СПИСКИ ИМЁН ===
local FOOD_NAMES = { "Meat", "Morsel", "Steak", "Berry", "Carrot", "Fish", "CookedMeat", "RawMeat", "Chilli", "Apple", "Cake", "Stew", "Sandwich" }
local FUEL_NAMES = { "Log", "Coal", "Biofuel", "Fuel Canister", "Oil Barrel" }
local COOK_NAMES = { "Morsel", "RawMeat", "Meat" }
local BRING_OPTIONS = {
	{ name = "Мясо", keywords = { "Meat", "Morsel", "Steak", "RawMeat", "CookedMeat" } },
	{ name = "Брёвна", keywords = { "Log" } },
	{ name = "Гайки / Scrap", keywords = { "Scrap", "Bolt", "Gear", "Screw" } },
	{ name = "Уголь", keywords = { "Coal" } },
	{ name = "Ягоды", keywords = { "Berry" } },
	{ name = "Морковь", keywords = { "Carrot" } },
	{ name = "Рыба", keywords = { "Fish" } },
	{ name = "Аптечка", keywords = { "Medkit", "Bandage" } },
	{ name = "Патроны", keywords = { "Ammo", "Revolver Ammo", "Rifle Ammo" } },
}

-- === ПОИСК КОСТРА ===
local campCache = nil
local function findCampfire()
	if campCache and campCache.Parent then return campCache end
	for _, name in ipairs({ "Campfire", "Fire", "Firepit", "Bonfire", "MainFire" }) do
		local f = workspace:FindFirstChild(name)
		if f then campCache = f return f end
	end
	local map = workspace:FindFirstChild("Map")
	if map then
		for _, d in ipairs(map:GetDescendants()) do
			if d:IsA("Model") or d:IsA("BasePart") then
				local n = lname(d)
				if n == "mainfire" or n:find("campfire", 1, true) then campCache = d return d end
			end
		end
	end
	return nil
end

-- === ПЛАВНАЯ ДОСТАВКА ПРЕДМЕТА К КОСТРУ ===
local activeTweens = {}
local function smoothDeliverToCamp(part, campPart)
	if not part or not campPart then return end
	if activeTweens[part] then return end
	activeTweens[part] = true
	local targetPos = campPart.Position + Vector3.new(0, 3, 0)
	local startPos = part.Position
	-- Поднимаем над костром и плавно опускаем сверху
	local midPos = Vector3.new(targetPos.X, math.max(startPos.Y, targetPos.Y) + 8, targetPos.Z)
	local tween1 = TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(midPos) })
	tween1:Play()
	tween1.Completed:Connect(function()
		if part.Parent then
			local tween2 = TweenService:Create(part, TweenInfo.new(0.4, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = CFrame.new(targetPos) })
			tween2:Play()
			tween2.Completed:Connect(function() activeTweens[part] = nil end)
		else
			activeTweens[part] = nil
		end
	end)
end

-- === AUTO FOOD (плавно) ===
local autoFoodConn
local function startAutoFood()
	if autoFoodConn then return end
	autoFoodConn = RunService.Heartbeat:Connect(function()
		if not P.AutoFood then return end
		local camp = findCampfire()
		local items = workspace:FindFirstChild("Items")
		if not camp or not items then return end
		local campPart = partOf(camp)
		if not campPart then return end
		for _, item in ipairs(items:GetChildren()) do
			if (item:IsA("Model") or item:IsA("BasePart")) and not isPlayerChar(item) then
				for _, foodName in ipairs(FOOD_NAMES) do
					if lname(item):find(foodName:lower(), 1, true) then
						local p = partOf(item)
						if p then smoothDeliverToCamp(p, campPart) end
						break
					end
				end
			end
		end
	end)
end
local function stopAutoFood()
	if autoFoodConn then autoFoodConn:Disconnect(); autoFoodConn = nil end
end

-- === AUTO FUEL (плавно) ===
local autoFuelConn
local function startAutoFuel()
	if autoFuelConn then return end
	autoFuelConn = RunService.Heartbeat:Connect(function()
		if not P.AutoFuel then return end
		local camp = findCampfire()
		local items = workspace:FindFirstChild("Items")
		if not camp or not items then return end
		local campPart = partOf(camp)
		if not campPart then return end
		for _, item in ipairs(items:GetChildren()) do
			if (item:IsA("Model") or item:IsA("BasePart")) and not isPlayerChar(item) then
				for _, fuelName in ipairs(FUEL_NAMES) do
					if lname(item):find(fuelName:lower(), 1, true) then
						local p = partOf(item)
						if p then smoothDeliverToCamp(p, campPart) end
						break
					end
				end
			end
		end
	end)
end
local function stopAutoFuel()
	if autoFuelConn then autoFuelConn:Disconnect(); autoFuelConn = nil end
end

-- === AUTO EAT ===
local function getHungerPercent()
	local ok, v = pcall(function()
		local bar = player.PlayerGui.Interface.StatBars.HungerBar.Bar
		return math.floor(bar.Size.X.Scale * 100)
	end)
	return ok and v or nil
end
local autoEatConn
local function startAutoEat()
	if autoEatConn then return end
	autoEatConn = RunService.Heartbeat:Connect(function()
		if not P.AutoEat then return end
		local hunger = getHungerPercent()
		if not hunger or hunger > P.EatThreshold then return end
		local backpack = player:FindFirstChild("Backpack")
		local char = player.Character
		if not backpack or not char then return end
		for _, tool in ipairs(backpack:GetChildren()) do
			if tool:IsA("Tool") then
				for _, foodName in ipairs(FOOD_NAMES) do
					if lname(tool):find(foodName:lower(), 1, true) then
						local hum = char:FindFirstChildOfClass("Humanoid")
						if hum then hum:EquipTool(tool) end
						return
					end
				end
			end
		end
	end)
end
local function stopAutoEat()
	if autoEatConn then autoEatConn:Disconnect(); autoEatConn = nil end
end

-- === AUTO COOK ===
local autoCookConn
local function startAutoCook()
	if autoCookConn then return end
	autoCookConn = RunService.Heartbeat:Connect(function()
		if not P.AutoCook then return end
		local camp = findCampfire()
		local items = workspace:FindFirstChild("Items")
		if not camp or not items then return end
		local campPart = partOf(camp)
		if not campPart then return end
		for _, item in ipairs(items:GetChildren()) do
			if (item:IsA("Model") or item:IsA("BasePart")) and not isPlayerChar(item) then
				for _, cookName in ipairs(COOK_NAMES) do
					if lname(item):find(cookName:lower(), 1, true) then
						local p = partOf(item)
						if p then smoothDeliverToCamp(p, campPart) end
						break
					end
				end
			end
		end
	end)
end
local function stopAutoCook()
	if autoCookConn then autoCookConn:Disconnect(); autoCookConn = nil end
end

-- === MAIN: BRING (телепорт выбранного предмета к игроку) ===
local function bringItemToPlayer(keywords)
	local hrp = rootPart()
	if not hrp then return false end
	local items = workspace:FindFirstChild("Items")
	if not items then return false end
	local brought = false
	for _, item in ipairs(items:GetChildren()) do
		if (item:IsA("Model") or item:IsA("BasePart")) and not isPlayerChar(item) then
			local matched = false
			for _, kw in ipairs(keywords) do
				if lname(item):find(kw:lower(), 1, true) then matched = true break end
			end
			if matched then
				local p = partOf(item)
				if p then
					p.CFrame = hrp.CFrame * CFrame.new(0, 3, 0)
					brought = true
				end
			end
		end
	end
	return brought
end

-- === MAIN: TREE FARM ===
local treeFarmConn = nil
local function getEquippedTool()
	local ch = getChar()
	if not ch then return nil end
	local tool = ch:FindFirstChildWhichIsA("Tool")
	if tool and lname(tool):find("axe", 1, true) then return tool end
	return nil
end
local function equipAxe()
	local ch, hum = getChar()
	if not ch or not hum then return false end
	local backpack = player:FindFirstChild("Backpack")
	if not backpack then return false end
	for _, tool in ipairs(backpack:GetChildren()) do
		if tool:IsA("Tool") and lname(tool):find("axe", 1, true) then
			hum:EquipTool(tool)
			return true
		end
	end
	return false
end
local function getTreesInRadius(radius)
	local hrp = rootPart()
	if not hrp then return {} end
	local trees = {}
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Model") and obj.PrimaryPart then
			local n = lname(obj)
			if (n:find("tree", 1, true) or n:find("trunk", 1, true) or n:find("sapling", 1, true)) and not isPlayerChar(obj) then
				local d = (obj.PrimaryPart.Position - hrp.Position).Magnitude
				if d <= radius then
					trees[#trees + 1] = obj
				end
			end
		end
	end
	return trees
end
local function chopTree(tree, axe)
	local toolDamage = ReplicatedStorage:FindFirstChild("RemoteEvents") and ReplicatedStorage.RemoteEvents:FindFirstChild("ToolDamageObject")
	if toolDamage and tree.PrimaryPart then
		pcall(function()
			toolDamage:InvokeServer(tree, axe, 999, rootPart().CFrame)
		end)
	end
end
local function startTreeFarm()
	if treeFarmConn then return end
	treeFarmConn = task.spawn(function()
		while alive and P.TreeFarm do
			local axe = getEquippedTool()
			if not axe then
				equipAxe()
				task.wait(0.3)
				axe = getEquippedTool()
			end
			if axe then
				local trees = getTreesInRadius(P.TreeRadius)
				for _, tree in ipairs(trees) do
					if not P.TreeFarm then break end
					chopTree(tree, axe)
					task.wait(P.TreeChopDelay)
				end
			end
			task.wait(0.5)
		end
	end)
end
local function stopTreeFarm()
	if treeFarmConn then
		task.cancel(treeFarmConn)
		treeFarmConn = nil
	end
end

-- === ESP ===
local KIND_FLAG = { items = "ESPItems", mobs = "ESPMobs", kids = "ESPKids" }
local esp, espN = {}, 0
local function espColor(kind, name)
	local n = name:lower()
	if kind == "kids" then return C.green end
	if kind == "mobs" then return C.red end
	if n:find("diamond", 1, true) or n:find("gem", 1, true) then return Color3.fromRGB(80, 220, 255) end
	if n:find("chest", 1, true) then return C.gold end
	return Color3.fromRGB(235, 235, 247)
end
local function dropTag(o)
	local e = esp[o]
	if e then
		pcall(function() e.bb:Destroy() end)
		pcall(function() e.hl:Destroy() end)
		esp[o] = nil
		espN -= 1
	end
end
local function clearEsp(kind)
	for o, e in pairs(esp) do
		if not kind or e.kind == kind then dropTag(o) end
	end
end
local function addTag(o, kind)
	if esp[o] or espN >= 300 then return end
	local part = partOf(o)
	if not part then return end
	local ok, bb = pcall(function()
		return new("BillboardGui", { Adornee = part, AlwaysOnTop = true, Size = UDim2.fromOffset(150, 18), StudsOffset = Vector3.new(0, 2.5, 0),
			LightInfluence = 0, ResetOnSpawn = false }, gui)
	end)
	if not ok or not bb then return end
	local lb = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
		TextColor3 = espColor(kind, o.Name), TextStrokeTransparency = 0.35, Text = o.Name }, bb)
	local hl = new("Highlight", { Name = "NightsForestHL", FillColor = espColor(kind, o.Name), OutlineColor = Color3.new(1, 1, 1),
		FillTransparency = 0.7, OutlineTransparency = 0, Adornee = o, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Parent = o })
	esp[o] = { bb = bb, lb = lb, hl = hl, kind = kind, part = part, name = o.Name }
	espN += 1
end
local function scanEsp()
	local items = workspace:FindFirstChild("Items")
	local chars = workspace:FindFirstChild("Characters")
	if items then
		for _, o in ipairs(items:GetChildren()) do
			if not esp[o] and (o:IsA("Model") or o:IsA("BasePart")) then
				if isKid(o) then
					if P.ESPKids then addTag(o, "kids") end
				elseif P.ESPItems then
					addTag(o, "items")
				end
			end
		end
	end
	if chars then
		for _, o in ipairs(chars:GetChildren()) do
			if not esp[o] and (o:IsA("Model") or o:IsA("BasePart")) and not isPlayerChar(o) then
				if isKid(o) then
					if P.ESPKids then addTag(o, "kids") end
				elseif P.ESPMobs then
					addTag(o, "mobs")
				end
			end
		end
	end
end
task.spawn(function()
	local tick = 0
	while alive do
		if P.ESPItems or P.ESPMobs or P.ESPKids then
			tick += 1
			if tick % 6 == 1 then pcall(scanEsp) end
			local hrp = rootPart()
			for o, e in pairs(esp) do
				if not o.Parent or not e.part.Parent then
					dropTag(o)
				else
					local show = P[KIND_FLAG[e.kind]]
					if show and hrp then
						local d = (e.part.Position - hrp.Position).Magnitude
						show = d <= P.ESPRange
						if show then e.lb.Text = e.name .. "  " .. math.floor(d) end
					end
					e.bb.Enabled = show and true or false
					e.hl.Enabled = show and true or false
				end
			end
		end
		task.wait(0.25)
	end
end)

-- === ТЕЛЕПОРТЫ ===
local function tpToObject(o)
	local ch, _, hrp = getChar()
	local part = o and partOf(o)
	if not ch or not hrp or not part then return false end
	ch:PivotTo(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end
local function nearestIn(containers, match)
	local hrp = rootPart()
	if not hrp then return nil end
	local best, bd = nil, math.huge
	for _, c in ipairs(containers) do
		for _, o in ipairs(c:GetChildren()) do
			if (o:IsA("Model") or o:IsA("BasePart")) and not isPlayerChar(o) and match(o) then
				local p = partOf(o)
				if p then
					local d = (p.Position - hrp.Position).Magnitude
					if d < bd then best, bd = o, d end
				end
			end
		end
	end
	return best
end
local function containers()
	local out = {}
	for _, n in ipairs({ "Items", "Characters" }) do
		local c = workspace:FindFirstChild(n)
		if c then out[#out + 1] = c end
	end
	return out
end

-- === МГНОВЕННЫЕ ДЕЙСТВИЯ ===
local promptOrig = setmetatable({}, weak)
local function instantize(p)
	if p:IsA("ProximityPrompt") then
		if promptOrig[p] == nil then promptOrig[p] = p.HoldDuration end
		p.HoldDuration = 0
	end
end
local function setInstant(on)
	if on then
		for _, d in ipairs(workspace:GetDescendants()) do pcall(instantize, d) end
	else
		for p, v in pairs(promptOrig) do
			if p.Parent then pcall(function() p.HoldDuration = v end) end
			promptOrig[p] = nil
		end
	end
end
track(workspace.DescendantAdded:Connect(function(d)
	if P.Instant and d:IsA("ProximityPrompt") then pcall(instantize, d) end
end))

-- === АВТО-ПОДБОР ===
local firedAt = setmetatable({}, weak)
task.spawn(function()
	while alive do
		if P.AutoPickup and fireproximityprompt then
			local hrp = rootPart()
			local items = workspace:FindFirstChild("Items")
			if hrp and items then
				local n = 0
				for _, o in ipairs(items:GetChildren()) do
					if n >= 6 then break end
					local pr = o:FindFirstChildWhichIsA("ProximityPrompt", true)
					local part = pr and pr.Enabled and partOf(o)
					if part and (part.Position - hrp.Position).Magnitude <= P.PickupRange then
						if not firedAt[pr] or os.clock() - firedAt[pr] > 1.5 then
							firedAt[pr] = os.clock()
							n += 1
							pcall(fireproximityprompt, pr)
						end
					end
				end
			end
		end
		task.wait(0.35)
	end
end)

-- === ЯРКОСТЬ ===
local lightOrig, atmOrig = nil, {}
local function saveLight()
	lightOrig = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
		Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows }
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("Atmosphere") then atmOrig[e] = e.Density end
	end
end
local function applyBright()
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.FogStart = 1e6
	Lighting.FogEnd = 1e6
	Lighting.GlobalShadows = false
	Lighting.Ambient = Color3.fromRGB(170, 170, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("Atmosphere") then e.Density = 0 end
	end
end
local function restoreLight()
	if not lightOrig then return end
	for k, v in pairs(lightOrig) do pcall(function() Lighting[k] = v end) end
	for e, d in pairs(atmOrig) do
		if e.Parent then pcall(function() e.Density = d end) end
		atmOrig[e] = nil
	end
	lightOrig = nil
end
task.spawn(function()
	while alive do
		if P.FullBright then
			if not lightOrig then saveLight() end
			pcall(applyBright)
		end
		task.wait(0.3)
	end
end)

---------------------------------------------------------------- Главный цикл (Player)
track(RunService.Heartbeat:Connect(function(dt)
	local ch, hum, hrp = getChar()
	if not hum or not hrp then return end

	if P.Speed then
		if origWalk[hum] == nil then origWalk[hum] = hum.WalkSpeed end
		hum.WalkSpeed = P.SpeedValue
	end
	if P.Jump then
		if origJump[hum] == nil then origJump[hum], origUse[hum] = hum.JumpPower, hum.UseJumpPower end
		hum.UseJumpPower = true
		hum.JumpPower = P.JumpValue
	end
	if P.Gravity then workspace.Gravity = P.GravityValue end

	if P.Fly and hum.Health > 0 then
		local cam = workspace.CurrentCamera
		if not cam then return end
		if not flyBV or flyBV.Parent ~= hrp then
			if flyBV then flyBV:Destroy() end
			if flyBG then flyBG:Destroy() end
			flyBV = new("BodyVelocity", { Name = "NightsForestREZ_FlyBV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
			flyBG = new("BodyGyro", { Name = "NightsForestREZ_FlyBG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, D = 500, CFrame = cam.CFrame }, hrp)
		end
		hum.PlatformStand = true
		local mv = getMoveVector(hum)
		local cf = cam.CFrame
		local dir = cf.LookVector * -mv.Z + cf.RightVector * mv.X
		local up = (upHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space)) and 1 or 0
		local down = (downHeld or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)) and 1 or 0
		dir = dir + Vector3.new(0, up - down, 0)
		if dir.Magnitude > 0 then dir = dir.Unit end
		flyBV.Velocity = dir * P.FlySpeed
		flyBG.CFrame = cf
	end
end))

track(RunService.Stepped:Connect(function()
	if not P.Noclip then return end
	local ch = player.Character
	if not ch then return end
	for _, p in ipairs(ch:GetDescendants()) do
		if p:IsA("BasePart") then
			if origCollide[p] == nil then origCollide[p] = p.CanCollide end
			if p.CanCollide then p.CanCollide = false end
		end
	end
end))

track(UserInputService.JumpRequest:Connect(function()
	if not P.InfJump then return end
	local _, hum = getChar()
	if hum and hum.Health > 0 then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
end))

pcall(function()
	track(player.Idled:Connect(function()
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end))
end)

---------------------------------------------------------------- Страницы
local mainPage = newPage("Main")
local autoPage = newPage("Auto")
local forestPage = newPage("Forest")
local playerPage = newPage("Player")
newTab("Main", "Main")
newTab("Auto", "Auto")
newTab("Forest", "Forest")
newTab("Player", "Player")

-- === MAIN ===
section(mainPage, "BRING — ТЕЛЕПОРТ ПРЕДМЕТОВ К СЕБЕ")
do
	local row = card(mainPage, 54)
	local t = label(row, "Что принести", 14, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -124, 0, 18)
	local s = label(row, "Выбери предмет из списка", 12, C.mut, false)
	s.Position, s.Size = UDim2.fromOffset(14, 28), UDim2.new(1, -124, 0, 16)
	local current = label(row, "Мясо", 13, C.acc2, true)
	current.TextXAlignment = Enum.TextXAlignment.Right
	current.Position, current.Size = UDim2.new(0.5, 0, 0, 9), UDim2.new(0.5, -14, 0, 18)
	local b = new("TextButton", { Size = UDim2.fromOffset(80, 30), Position = UDim2.new(1, -94, 0.5, -15), Text = "Сменить", TextColor3 = C.txt,
		Font = Enum.Font.GothamBold, TextSize = 12, BackgroundColor3 = C.acc, AutoButtonColor = false }, row)
	corner(b, 9)
	b.MouseButton1Click:Connect(function()
		-- Циклический перебор вариантов
		for i, opt in ipairs(BRING_OPTIONS) do
			if opt.name == Settings.BringTarget then
				local nextOpt = BRING_OPTIONS[i + 1] or BRING_OPTIONS[1]
				Settings.BringTarget = nextOpt.name
				current.Text = nextOpt.name
				saveSettings()
				return
			end
		end
		Settings.BringTarget = BRING_OPTIONS[1].name
		current.Text = BRING_OPTIONS[1].name
	end)
end
newSlider(mainPage, "Радиус поиска (Bring)", "BringRadius", 100, 2000, " ст.", 50)
newButton(mainPage, "Bring выбранное", "Телепортирует все совпадения к тебе", "Bring", function(b)
	local opt
	for _, o in ipairs(BRING_OPTIONS) do if o.name == Settings.BringTarget then opt = o break end end
	if not opt then flash(b, "Не выбрано") return end
	if bringItemToPlayer(opt.keywords) then
		flash(b, "Готово")
	else
		flash(b, "Не найдено")
	end
end)

section(mainPage, "TREE FARM — АВТО-РУБКА ДЕРЕВЬЕВ")
newToggle(mainPage, "Tree Farm", "Автоматически рубит деревья в радиусе", "TreeFarm", function(on)
	if on then startTreeFarm() else stopTreeFarm() end
end)
newSlider(mainPage, "Радиус рубки", "TreeRadius", 10, 100, " ст.", 5)
newSlider(mainPage, "Задержка между ударами", "TreeChopDelay", 0.05, 1, " сек", 0.05)

-- === AUTO ===
section(autoPage, "АВТО-СБОР")
newToggle(autoPage, "Auto Food Collection", "Авто собирание еды — плавно летит к костру", "AutoFood", function(on)
	if on then startAutoFood() else stopAutoFood() end
end)
newToggle(autoPage, "Auto Fuel Campfire", "Дрова/уголь плавно летят к костру", "AutoFuel", function(on)
	if on then startAutoFuel() else stopAutoFuel() end
end)
section(autoPage, "АВТО-ВЫЖИВАНИЕ")
newToggle(autoPage, "Auto Eat", "Ест при голоде ниже порога", "AutoEat", function(on)
	if on then startAutoEat() else stopAutoEat() end
end)
newSlider(autoPage, "Порог голода", "EatThreshold", 10, 90, "%", 5)
newToggle(autoPage, "Auto Cook", "Кидает сырое мясо на костёр (плавно)", "AutoCook", function(on)
	if on then startAutoCook() else stopAutoCook() end
end)

-- === FOREST ===
section(forestPage, "ВИДЕТЬ")
newToggle(forestPage, "ESP предметов", "Названия и расстояние, алмазы и сундуки цветные", "ESPItems", function(on) if not on then clearEsp("items") end end)
newToggle(forestPage, "ESP врагов", "Звери и враги видны сквозь стены", "ESPMobs", function(on) if not on then clearEsp("mobs") end end)
newToggle(forestPage, "ESP детей", "Потерянные дети на карте", "ESPKids", function(on) if not on then clearEsp("kids") end end)
newSlider(forestPage, "Дальность ESP", "ESPRange", 100, 1000, " ст.", 50)
newToggle(forestPage, "Яркость", "Без темноты и тумана", "FullBright", function(on) if not on then restoreLight() end end)

section(forestPage, "ТЕЛЕПОРТЫ")
newButton(forestPage, "К костру", "Лагерь с главным огнём", "Go", function(b)
	local c = findCampfire()
	if not c or not tpToObject(c) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему ребёнку", "Ближайший потерянный ребёнок", "Go", function(b)
	if not tpToObject(nearestIn(containers(), isKid)) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему сундуку", "Сундуки среди предметов", "Go", function(b)
	local o = nearestIn(containers(), function(x) return lname(x):find("chest", 1, true) ~= nil end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему алмазу", "Алмазы среди предметов", "Go", function(b)
	local o = nearestIn(containers(), function(x) return lname(x):find("diamond", 1, true) ~= nil end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшей еде", "Любая еда из списка", "Go", function(b)
	local o = nearestIn(containers(), function(x)
		for _, foodName in ipairs(FOOD_NAMES) do
			if lname(x):find(foodName:lower(), 1, true) then return true end
		end
		return false
	end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему топливу", "Log / Coal / Biofuel", "Go", function(b)
	local o = nearestIn(containers(), function(x)
		for _, fuelName in ipairs(FUEL_NAMES) do
			if lname(x):find(fuelName:lower(), 1, true) then return true end
		end
		return false
	end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)

section(forestPage, "СБОР")
newToggle(forestPage, "Мгновенные действия", "Подбор и открытие без удержания", "Instant", function(on)
	task.spawn(function() setInstant(on) end)
end)
newToggle(forestPage, "Авто-подбор рядом", "Сам подбирает предметы возле тебя", "AutoPickup")
newSlider(forestPage, "Радиус подбора", "PickupRange", 10, 40, " ст.", 5)

-- === PLAYER ===
section(playerPage, "БЕГ И ПРЫЖОК")
newToggle(playerPage, "Скорость", "Быстрый бег по земле", "Speed", function(v) if not v then restoreSpeed() end end)
newSlider(playerPage, "Скорость бега", "SpeedValue", 20, 200, "", 10)
newToggle(playerPage, "Прыжок", "Высокий прыжок", "Jump", function(v) if not v then restoreJump() end end)
newSlider(playerPage, "Сила прыжка", "JumpValue", 50, 300, "", 10)
newToggle(playerPage, "Бесконечный прыжок", "Прыжок прямо в воздухе", "InfJump")
newToggle(playerPage, "Низкая гравитация", "Мягкие прыжки и падения", "Gravity", function(v) if not v then restoreGravity() end end)
newSlider(playerPage, "Гравитация", "GravityValue", 20, 190, "", 10)

section(playerPage, "ПОЛЁТ И СТЕНЫ")
newToggle(playerPage, "Fly", "Полёт в сторону камеры", "Fly", function(v)
	if v then
		task.spawn(findControls)
		showFlyBtns(true)
	else
		upHeld, downHeld = false, false
		showFlyBtns(false)
		flyStop()
	end
end)
newSlider(playerPage, "Скорость полёта", "FlySpeed", 10, 250, "", 10)
newToggle(playerPage, "Noclip", "Проход сквозь стены", "Noclip", function(v) if not v then restoreCollide() end end)
do
	local hint = label(playerPage, "Fly: вверх и вниз — Space и Shift на ПК, кнопки справа на телефоне. Использование на свой риск.", 12, C.mut, false)
	hint.Size, hint.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
	hint.TextWrapped, hint.TextYAlignment, hint.LayoutOrder = true, Enum.TextYAlignment.Top, nextOrder()
end

selectTab("Main")

---------------------------------------------------------------- Свернуть / закрыть
local rolled, hidden = false, false
local function setRolled(v)
	rolled = v
	rollBtn.Text = v and "v" or "^"
	if v then
		TweenService:Create(win, TI, { Size = UDim2.fromOffset(WIN_W, HEADER_H) }):Play()
		task.delay(0.25, function() if rolled then body.Visible = false end end)
	else
		body.Visible = true
		TweenService:Create(win, TI, { Size = UDim2.fromOffset(WIN_W, WIN_H) }):Play()
	end
end
rollBtn.MouseButton1Click:Connect(function() setRolled(not rolled) end)

local bubble = new("TextButton", { Size = UDim2.fromOffset(54, 54), Position = UDim2.new(0, 16, 0.5, -27), Text = "99", TextSize = 24, Font = Enum.Font.GothamBold,
	TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc, AutoButtonColor = false, Visible = false, ZIndex = 50 }, gui)
corner(bubble, 27)
stroke(bubble, Color3.new(1, 1, 1), 1.5, 0.6)
do
	local bi = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Fit, ZIndex = 51 }, bubble)
	corner(bi, 27)
	applyAsset(bi, "gameimages/logo.png", function() bubble.Text = "" bubble.BackgroundTransparency = 1 end)
end

local function setHidden(v)
	hidden = v
	if v then
		TweenService:Create(win, TI, { GroupTransparency = 1 }):Play()
		task.delay(0.25, function() if hidden then root.Visible = false bubble.Visible = true end end)
	else
		bubble.Visible = false
		root.Visible = true
		TweenService:Create(win, TI, { GroupTransparency = 0 }):Play()
	end
end
makeDraggable(bubble, bubble, function() setHidden(false) end)
bubbleBtn.MouseButton1Click:Connect(function() setHidden(true) end)

local function unload()
	alive = false
	if genv.NightsForestREZ_Unload == unload then genv.NightsForestREZ_Unload = nil end
	local wasFly = P.Fly or flyBV ~= nil
	P.Speed, P.Jump, P.Fly, P.Noclip, P.Gravity, P.InfJump = false, false, false, false, false, false
	P.Instant, P.AutoPickup, P.FullBright = false, false, false
	P.ESPItems, P.ESPMobs, P.ESPKids = false, false, false
	P.AutoFood, P.AutoFuel, P.AutoEat, P.AutoCook = false, false, false, false
	P.TreeFarm = false
	pcall(stopAutoFood); pcall(stopAutoFuel); pcall(stopAutoEat); pcall(stopAutoCook); pcall(stopTreeFarm)
	pcall(setInstant, false)
	pcall(restoreLight)
	pcall(clearEsp)
	pcall(restoreSpeed)
	pcall(restoreJump)
	pcall(restoreCollide)
	pcall(restoreGravity)
	if wasFly then pcall(flyStop) end
	for _, b in ipairs(flyBtns) do pcall(function() b:Destroy() end) end
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function()
	TweenService:Create(win, TI, { GroupTransparency = 1 }):Play()
	bubble.Visible = false
	task.delay(0.3, unload)
end)
genv.NightsForestREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not hidden) end
end))