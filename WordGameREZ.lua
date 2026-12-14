-- WordGameREZ v2.0 — меню для Word Game [RU]: Auto-Win + чистые подсказки (одно слово) + режимы слов + самообучение.
-- Запускать в исполнителе (Delta и др.) внутри игры. Телефон + ПК.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

local genv = (getgenv and getgenv()) or _G
if typeof(genv.WordGameREZ_Unload) == "function" then pcall(genv.WordGameREZ_Unload) end
genv.WordGameREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"
local WORDS_FILE = "words/ru_words.txt" -- словарь: одно слово в строке, русские существительные/слова

local VERSION = "2.0"
local Settings = {
	AutoWin = false,
	Delay = 150,       -- пауза между нажатиями клавиш (мс)
	ThinkTime = 800,   -- пауза перед началом ответа (мс)
	Hints = false,     -- подсказка с одним словом для игрока
	WatchWorld = true, -- читать слова противника с экрана и из мира
	Mode = 1,          -- режим слов: 1 умный, 2 короткие, 3 случайные
	Humanize = true,   -- «живые» паузы: небольшой случайный разброс
}

-- настройки запоминаются между запусками (AutoWin сознательно не сохраняется)
local SETTINGS_FILE = "WordGameREZ_settings.json"
local SAVE_KEYS = { "Delay", "ThinkTime", "Hints", "WatchWorld", "Mode", "Humanize" }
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
if Settings.Mode < 1 or Settings.Mode > 3 then Settings.Mode = 1 end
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

---------------------------------------------------------------- Помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end

local UI_CFG = {
	name = "WordGame", subtitle = "Word Game [RU]", guiName = "WordGameREZ",
	acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(192, 132, 252),
	icon = "gameimages/wordgame.png", bubbleText = "W", displayOrder = 999, winW = 580, winH = 400,
}
---------------------------------------------------------------- REZ UI (общая библиотека интерфейса)
-- Ожидает до себя: Players, TweenService, UserInputService, RunService, player, camera, track(), GITHUB_RAW, VERSION, UI_CFG
local C, TI, new, corner, stroke, gradient, label, isPress, nextOrder, makeDraggable, applyAsset
local gui, root, win, uiScale, closeBtn, bubble, setHidden, isHidden
local notify, flash, section, card, newPage, newTab, selectTab, newToggle, newSlider, newButton
local Tab, Section, Toggle, Slider, Button, Status, Progress, Dropdown
local ui = { trans = 0 }
do
	local CFG = UI_CFG or {}
	local WIN_W, WIN_H = CFG.winW or 580, CFG.winH or 400
	local HEADER_H, SIDE_W = 60, 158
	local TextService = game:GetService("TextService")
	local accC = CFG.acc or Color3.fromRGB(139, 92, 246)
	local acc2C = CFG.acc2 or Color3.fromRGB(192, 132, 252)
	local baseC = Color3.fromRGB(11, 11, 19)
	C = {
		bg = baseC, bg2 = baseC:Lerp(accC, 0.2), card = Color3.fromRGB(22, 22, 35), line = Color3.fromRGB(46, 46, 70),
		txt = Color3.fromRGB(240, 240, 250), mut = Color3.fromRGB(134, 134, 166), acc = accC, acc2 = acc2C, off = Color3.fromRGB(48, 48, 72),
		green = Color3.fromRGB(34, 197, 94), red = Color3.fromRGB(239, 68, 68), gold = Color3.fromRGB(250, 204, 21),
	}
	TI = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	local TI_FAST = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local TI_POP = TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
	local function tween(o, info, props) local t = TweenService:Create(o, info, props) t:Play() return t end

	local order = 0
	nextOrder = function() order += 1 return order end
	new = function(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	corner = function(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
	stroke = function(o, color, t, tr)
		return new("UIStroke", { Color = color, Thickness = t or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	end
	gradient = function(o, c1, c2, rot) return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 0 }, o) end
	label = function(parent, text, size, color, bold)
		return new("TextLabel", { BackgroundTransparency = 1, Text = text, TextSize = size, TextColor3 = color,
			Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, RichText = true }, parent)
	end
	isPress = function(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end

	local assetCache = {}
	applyAsset = function(img, rel, onOk)
		task.spawn(function()
			local ok, a = pcall(function()
				if assetCache[rel] then return assetCache[rel] end
				local path = "HubREZ_" .. rel:gsub("[/\\]", "_")
				if not (isfile and isfile(path)) then writefile(path, game:HttpGet(GITHUB_RAW .. rel)) end
				local asset = (getcustomasset or getsynasset)(path)
				assetCache[rel] = asset
				return asset
			end)
			if ok and a and img.Parent then img.Image = a if onOk then onOk() end end
		end)
	end

	makeDraggable = function(handle, target, onTap)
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
			if isPress(input) then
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

	------------------------------------------------------------ окно
	local GUI_NAME = CFG.guiName or "REZ"
	local function getContainers()
		local list = {}
		pcall(function() if gethui then list[#list + 1] = gethui() end end)
		pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
		pcall(function() list[#list + 1] = player:FindFirstChildOfClass("PlayerGui") end)
		return list
	end
	for _, c in ipairs(getContainers()) do
		pcall(function() local old = c:FindFirstChild(GUI_NAME) if old then old:Destroy() end end)
	end
	gui = new("ScreenGui", { Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = CFG.displayOrder or 999 }, nil)
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	do
		local ok = pcall(function() if gethui then gui.Parent = gethui() else error("no gethui") end end)
		if not (ok and gui.Parent) then
			ok = pcall(function() gui.Parent = game:GetService("CoreGui") end)
			if not (ok and gui.Parent) then gui.Parent = player:WaitForChild("PlayerGui") end
		end
	end

	root = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundTransparency = 1 }, gui)
	uiScale = new("UIScale", {}, root)
	local function updateScale()
		local vp = camera.ViewportSize
		uiScale.Scale = math.clamp(math.min(vp.X * 0.94 / WIN_W, vp.Y * 0.9 / WIN_H), 0.45, 1.15)
	end
	updateScale()
	track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))

	local shadow = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 26, 1, 26),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, root)
	corner(shadow, 28)
	win = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.bg, BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1 }, root)
	corner(win, 18)
	local animScale = new("UIScale", { Scale = 0.92 }, win)
	local winBg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, win)
	gradient(winBg, C.bg2, C.bg, 62)
	local glow = new("Frame", { Size = UDim2.new(1, 0, 0, 170), BackgroundColor3 = C.acc, BorderSizePixel = 0 }, win)
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.84), NumberSequenceKeypoint.new(1, 1) }) }, glow)
	local winStroke = stroke(win, C.acc, 1.5, 0.4)
	gradient(winStroke, C.acc2, C.acc, 90)

	------------------------------------------------------------ шапка
	local header = new("Frame", { Size = UDim2.new(1, 0, 0, HEADER_H), BackgroundTransparency = 1 }, win)
	local logo = new("ImageLabel", { Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(16, 11), BackgroundColor3 = C.card, BorderSizePixel = 0, Image = "", ScaleType = Enum.ScaleType.Fit }, header)
	corner(logo, 11)
	stroke(logo, C.line, 1, 0.3)
	local logoPh = label(logo, string.upper(string.sub(CFG.name or "R", 1, 1)), 18, C.acc2, true)
	logoPh.Size, logoPh.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
	applyAsset(logo, CFG.icon or "gameimages/logo.png", function() logoPh.Visible = false logo.BackgroundTransparency = 1 end)
	local title = label(header, '<font color="' .. hex(C.acc2) .. '">' .. (CFG.name or "REZ") .. '</font>REZ', 19, C.txt, true)
	title.Position, title.Size = UDim2.fromOffset(64, 10), UDim2.fromOffset(240, 24)
	local sub = label(header, CFG.subtitle or "", 11, C.mut, false)
	sub.Position, sub.Size, sub.TextTruncate = UDim2.fromOffset(64, 34), UDim2.new(1, -200, 0, 14), Enum.TextTruncate.AtEnd
	do
		local w = 90
		pcall(function() w = TextService:GetTextSize((CFG.name or "REZ") .. "REZ", 19, Enum.Font.GothamBold, Vector2.new(400, 30)).X end)
		local pill = new("Frame", { Position = UDim2.fromOffset(64 + w + 8, 14), Size = UDim2.fromOffset(40, 17), BackgroundColor3 = C.acc, BackgroundTransparency = 0.78, BorderSizePixel = 0 }, header)
		corner(pill, 8)
		local pl = label(pill, "v" .. tostring(VERSION or "1.0"), 10, C.acc2, true)
		pl.Size, pl.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
	end
	local function headerBtn(text, index, hoverColor)
		local b = new("TextButton", { Text = text, TextSize = 17, Font = Enum.Font.GothamBold, TextColor3 = C.txt, BackgroundColor3 = C.card, BackgroundTransparency = 0.2,
			AutoButtonColor = false, Size = UDim2.fromOffset(32, 32), Position = UDim2.new(1, -(16 + 38 * index + 32), 0.5, -16) }, header)
		corner(b, 16)
		stroke(b, C.line, 1, 0.3)
		b.MouseEnter:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = hoverColor, BackgroundTransparency = 0 }) end)
		b.MouseLeave:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = C.card, BackgroundTransparency = 0.2 }) end)
		return b
	end
	closeBtn = headerBtn("×", 0, C.red)
	local minBtn = headerBtn("–", 1, C.acc)
	makeDraggable(header, root)
	new("Frame", { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), BackgroundColor3 = C.line, BackgroundTransparency = 0.4, BorderSizePixel = 0 }, header)

	------------------------------------------------------------ сайдбар и панель
	local body = new("Frame", { Position = UDim2.fromOffset(0, HEADER_H), Size = UDim2.new(1, 0, 1, -HEADER_H), BackgroundTransparency = 1 }, win)
	local side = new("Frame", { Size = UDim2.new(0, SIDE_W, 1, 0), BackgroundTransparency = 1 }, body)
	local searchBox
	do
		local sf = new("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -20, 0, 34), BackgroundColor3 = C.card, BackgroundTransparency = 0.2, BorderSizePixel = 0 }, side)
		corner(sf, 10)
		local sst = stroke(sf, C.line, 1, 0.3)
		local mag = new("Frame", { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, sf)
		local circ = new("Frame", { Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, mag)
		corner(circ, 5)
		stroke(circ, C.mut, 1.6)
		local handle = new("Frame", { Position = UDim2.fromOffset(9, 11), Size = UDim2.fromOffset(6, 2), BackgroundColor3 = C.mut, BorderSizePixel = 0, Rotation = 45 }, mag)
		corner(handle, 1)
		searchBox = new("TextBox", { Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Поиск…",
			PlaceholderColor3 = C.mut, TextColor3 = C.txt, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, sf)
		searchBox.Focused:Connect(function() tween(sst, TI_FAST, { Color = C.acc, Transparency = 0 }) end)
		searchBox.FocusLost:Connect(function() tween(sst, TI_FAST, { Color = C.line, Transparency = 0.3 }) end)
	end
	local tabList = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 54), Size = UDim2.new(1, -20, 1, -122), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, side)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
	do
		local pc = new("Frame", { Position = UDim2.new(0, 12, 1, -62), Size = UDim2.new(1, -20, 0, 52), BackgroundColor3 = C.card, BackgroundTransparency = 0.2, BorderSizePixel = 0 }, side)
		corner(pc, 14)
		stroke(pc, C.line, 1, 0.3)
		local av = new("ImageLabel", { Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = C.bg, BorderSizePixel = 0,
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150" }, pc)
		corner(av, 18)
		local dot = new("Frame", { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(34, 34), BackgroundColor3 = C.green, BorderSizePixel = 0, ZIndex = 3 }, pc)
		corner(dot, 5)
		stroke(dot, C.card, 2)
		local nm = label(pc, player.DisplayName, 12, C.txt, true)
		nm.Position, nm.Size, nm.TextTruncate = UDim2.fromOffset(52, 9), UDim2.new(1, -58, 0, 16), Enum.TextTruncate.AtEnd
		local un = label(pc, "@" .. player.Name, 10, C.mut, false)
		un.Position, un.Size, un.TextTruncate = UDim2.fromOffset(52, 27), UDim2.new(1, -58, 0, 14), Enum.TextTruncate.AtEnd
	end
	local panel = new("Frame", { Position = UDim2.fromOffset(SIDE_W, 6), Size = UDim2.new(1, -SIDE_W - 12, 1, -16), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.5, BorderSizePixel = 0, ClipsDescendants = true }, body)
	corner(panel, 16)
	stroke(panel, C.line, 1, 0.45)

	------------------------------------------------------------ страницы, вкладки, поиск
	local pages, tabs, pageData = {}, {}, {}
	local current = nil
	local function refresh(page)
		local pd = pageData[page]
		if not pd then return end
		local q = string.lower(searchBox.Text or "")
		for i = #pd.items, 1, -1 do
			local it = pd.items[i]
			if not it.frame.Parent then
				table.remove(pd.items, i)
			else
				local matches = q == "" or (it.key ~= "" and string.find(it.key, q, 1, true) ~= nil)
				local open = (it.group == nil) or it.group.open or q ~= ""
				it.frame.Visible = matches and open
			end
		end
		for _, g in ipairs(pd.groups) do g.header.Visible = (q == "") end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(function() if current then refresh(pages[current]) end end)

	newPage = function(name)
		local p = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.acc,
			ScrollBarImageTransparency = 0.3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), Visible = false, ScrollingDirection = Enum.ScrollingDirection.Y }, panel)
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, p)
		new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14) }, p)
		pages[name] = p
		pageData[p] = { items = {}, groups = {}, cur = nil }
		return p
	end
	selectTab = function(name)
		local target = pages[name]
		if not target then return end
		local was = current
		current = name
		for n, p in pairs(pages) do p.Visible = (n == name) end
		if was ~= name then
			target.Position = UDim2.fromOffset(0, 14)
			tween(target, TI, { Position = UDim2.new() })
		end
		for n, t in pairs(tabs) do
			local on = (n == name)
			t.on = on
			tween(t.btn, TI_FAST, { BackgroundTransparency = on and 0.8 or 1 })
			tween(t.text, TI_FAST, { TextColor3 = on and C.txt or C.mut })
			tween(t.iconBg, TI_FAST, { BackgroundColor3 = on and C.acc or C.card })
			tween(t.iconLbl, TI_FAST, { TextColor3 = on and Color3.new(1, 1, 1) or C.mut })
			t.bar.Visible = on
		end
		refresh(target)
	end
	newTab = function(name, text, icon)
		local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C.acc, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = nextOrder() }, tabList)
		corner(b, 11)
		local iconBg = new("Frame", { Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.card, BorderSizePixel = 0 }, b)
		corner(iconBg, 8)
		local iconLbl = label(iconBg, icon or string.upper(string.sub(text or name, 1, 1)), 13, C.mut, true)
		iconLbl.Size, iconLbl.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
		local tl = label(b, text or name, 13, C.mut, true)
		tl.Position, tl.Size, tl.TextTruncate = UDim2.fromOffset(42, 0), UDim2.new(1, -48, 1, 0), Enum.TextTruncate.AtEnd
		local bar = new("Frame", { Size = UDim2.fromOffset(3, 18), Position = UDim2.fromOffset(0, 10), BackgroundColor3 = C.acc2, BorderSizePixel = 0, Visible = false }, b)
		corner(bar, 2)
		local rec = { btn = b, text = tl, iconBg = iconBg, iconLbl = iconLbl, bar = bar, on = false }
		b.MouseEnter:Connect(function() if not rec.on then tween(b, TI_FAST, { BackgroundTransparency = 0.92 }) end end)
		b.MouseLeave:Connect(function() if not rec.on then tween(b, TI_FAST, { BackgroundTransparency = 1 }) end end)
		b.MouseButton1Click:Connect(function() selectTab(name) end)
		tabs[name] = rec
		return b
	end

	local function register(parent, frame, key)
		local pd = pageData[parent]
		if not pd then return end
		pd.items[#pd.items + 1] = { frame = frame, key = string.lower(key or ""), group = pd.cur }
		if pd.cur and not pd.cur.open then frame.Visible = false end
	end
	ui.register = register
	ui.refresh = refresh
	ui.clearPage = function(page)
		for _, ch in ipairs(page:GetChildren()) do if ch:IsA("GuiObject") then ch:Destroy() end end
		local pd = pageData[page]
		if pd then pd.items, pd.groups, pd.cur = {}, {}, nil end
	end

	section = function(parent, text)
		local pd = pageData[parent]
		local h = new("TextButton", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = nextOrder() }, parent)
		local bar = new("Frame", { Size = UDim2.fromOffset(3, 13), Position = UDim2.fromOffset(2, 8), BackgroundColor3 = C.acc, BorderSizePixel = 0 }, h)
		corner(bar, 2)
		local l = label(h, text, 11, C.mut, true)
		l.Position, l.Size, l.TextTruncate = UDim2.fromOffset(14, 0), UDim2.new(1, -44, 1, 0), Enum.TextTruncate.AtEnd
		if not pd then return h end
		local arrow = label(h, ">", 15, C.mut, true)
		arrow.AnchorPoint, arrow.Position, arrow.Size = Vector2.new(1, 0.5), UDim2.new(1, -6, 0.5, 0), UDim2.fromOffset(20, 20)
		arrow.TextXAlignment, arrow.Rotation = Enum.TextXAlignment.Center, 90
		local g = { open = true, header = h, arrow = arrow }
		pd.groups[#pd.groups + 1] = g
		pd.cur = g
		h.MouseButton1Click:Connect(function()
			g.open = not g.open
			tween(arrow, TI, { Rotation = g.open and 90 or 0 })
			refresh(parent)
		end)
		return h
	end
	card = function(parent, h, key)
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.card, BackgroundTransparency = 0.15, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
		corner(f, 13)
		local st = stroke(f, C.line, 1, 0.25)
		f.MouseEnter:Connect(function() tween(st, TI_FAST, { Color = C.acc, Transparency = 0.1 }) end)
		f.MouseLeave:Connect(function() tween(st, TI_FAST, { Color = C.line, Transparency = 0.25 }) end)
		register(parent, f, key)
		return f
	end

	------------------------------------------------------------ компоненты
	local function titles(row, text, subtext, rightPad)
		local t = label(row, text, 14, C.txt, true)
		t.Position, t.Size, t.TextTruncate = UDim2.fromOffset(16, 10), UDim2.new(1, -rightPad, 0, 18), Enum.TextTruncate.AtEnd
		if subtext and subtext ~= "" then
			local s = label(row, subtext, 12, C.mut, false)
			s.Position, s.Size, s.TextTruncate = UDim2.fromOffset(16, 30), UDim2.new(1, -rightPad, 0, 16), Enum.TextTruncate.AtEnd
		else
			t.Position, t.Size = UDim2.fromOffset(16, 0), UDim2.new(1, -rightPad, 1, 0)
		end
		return t
	end
	local function toggleCore(parent, text, subtext, initial, apply, rightPad)
		local row = card(parent, 58, text .. " " .. (subtext or ""))
		titles(row, text, subtext, rightPad or 92)
		local trackF = new("Frame", { Size = UDim2.fromOffset(46, 26), Position = UDim2.new(1, -62, 0.5, -13), BackgroundColor3 = C.off, BorderSizePixel = 0 }, row)
		corner(trackF, 13)
		local tst = stroke(trackF, C.acc2, 1.2, 1)
		local knob = new("Frame", { Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.fromRGB(160, 160, 186), BorderSizePixel = 0 }, trackF)
		corner(knob, 10)
		local state = initial and true or false
		local function render(anim)
			local info = anim and TI or TweenInfo.new(0)
			tween(trackF, info, { BackgroundColor3 = state and C.acc or C.off })
			tween(tst, info, { Transparency = state and 0.45 or 1 })
			tween(knob, info, { Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = state and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 186) })
		end
		render(false)
		local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3 }, row)
		hit.MouseButton1Click:Connect(function() state = not state render(true) apply(state) end)
		return row, function(v) state = v and true or false render(true) end
	end
	newToggle = function(parent, text, subtext, key, onChange)
		local hasColor = CFG.colors ~= nil and CFG.colors[key] ~= nil
		local row, setter = toggleCore(parent, text, subtext, Settings[key], function(s)
			Settings[key] = s
			if saveSettings then saveSettings() end
			if CFG.onChanged then CFG.onChanged(key, s) end
			if onChange then onChange(s) end
		end, hasColor and 130 or 92)
		if hasColor then
			local palette = CFG.palette or {}
			local idx = 1
			for i, c in ipairs(palette) do if c == CFG.colors[key] then idx = i end end
			local sq = new("TextButton", { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -104, 0.5, -13), Text = "", AutoButtonColor = false, BackgroundColor3 = palette[idx] or C.acc, ZIndex = 5 }, row)
			corner(sq, 8)
			stroke(sq, Color3.new(1, 1, 1), 1, 0.6)
			sq.MouseButton1Click:Connect(function()
				if #palette == 0 then return end
				idx = idx % #palette + 1
				CFG.colors[key] = palette[idx]
				tween(sq, TI, { BackgroundColor3 = palette[idx] })
				if CFG.onChanged then CFG.onChanged(key .. "Color", palette[idx]) end
			end)
		end
		return row, setter
	end
	Toggle = function(page, text, subtext, default, cb) return toggleCore(page, text, subtext, default, cb) end

	local function sliderCore(parent, text, min, max, initial, suffix, step, apply)
		local row = card(parent, 66, text)
		local t = label(row, text, 14, C.txt, true)
		t.Position, t.Size, t.TextTruncate = UDim2.fromOffset(16, 9), UDim2.new(1, -110, 0, 18), Enum.TextTruncate.AtEnd
		local pill = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 8), Size = UDim2.fromOffset(72, 22), BackgroundColor3 = C.acc, BackgroundTransparency = 0.82, BorderSizePixel = 0 }, row)
		corner(pill, 8)
		local v = label(pill, "", 12, C.acc2, true)
		v.Size, v.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
		local trackF = new("Frame", { Position = UDim2.new(0, 16, 0, 47), Size = UDim2.new(1, -32, 0, 6), BackgroundColor3 = C.off, BorderSizePixel = 0 }, row)
		corner(trackF, 3)
		local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, trackF)
		corner(fill, 3)
		gradient(fill, C.acc, C.acc2)
		local knob = new("Frame", { Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2 }, trackF)
		corner(knob, 9)
		stroke(knob, C.acc, 2.5)
		local hit = new("TextButton", { Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, Text = "", ZIndex = 4 }, row)
		local value = math.clamp(initial or min, min, max)
		local function render()
			local a = (max > min) and (value - min) / (max - min) or 0
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			v.Text = tostring(value) .. (suffix or "")
		end
		local dragging, dragInput = false, nil
		local sf = parent:FindFirstAncestorOfClass("ScrollingFrame") or parent
		local function setX(x)
			local a = math.clamp((x - trackF.AbsolutePosition.X) / math.max(trackF.AbsoluteSize.X, 1), 0, 1)
			value = math.clamp(math.floor((min + (max - min) * a) / step + 0.5) * step, min, max)
			render()
			apply(value)
		end
		hit.InputBegan:Connect(function(i)
			if isPress(i) then
				dragging, dragInput = true, i
				if sf:IsA("ScrollingFrame") then sf.ScrollingEnabled = false end
				tween(knob, TI_FAST, { Size = UDim2.fromOffset(22, 22) })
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
				tween(knob, TI_FAST, { Size = UDim2.fromOffset(18, 18) })
			end
		end))
		render()
		return row, function(nv) value = math.clamp(nv, min, max) render() end
	end
	newSlider = function(parent, text, key, min, max, suffix, step)
		step = step or ((max - min) >= 200 and 10 or 1)
		return sliderCore(parent, text, min, max, Settings[key], suffix or "", step, function(v)
			Settings[key] = v
			if saveSettings then saveSettings() end
			if CFG.onChanged then CFG.onChanged(key, v) end
			if key == "MenuTransparency" then ui.setTransparency(v) end
		end)
	end
	Slider = function(page, text, min, max, default, suffix, cb) return sliderCore(page, text, min, max, default, suffix, 1, cb) end

	local function buttonCore(parent, text, subtext, btnText, onClick)
		local row = card(parent, 58, text .. " " .. (subtext or ""))
		titles(row, text, subtext, 132)
		local b = new("TextButton", { Size = UDim2.fromOffset(100, 32), Position = UDim2.new(1, -114, 0.5, -16), Text = btnText, TextColor3 = Color3.new(1, 1, 1),
			Font = Enum.Font.GothamBold, TextSize = 12, BackgroundColor3 = C.acc, AutoButtonColor = false }, row)
		corner(b, 10)
		local bs = new("UIScale", {}, b)
		b.MouseEnter:Connect(function() tween(bs, TI_FAST, { Scale = 1.04 }) tween(b, TI_FAST, { BackgroundColor3 = C.acc2 }) end)
		b.MouseLeave:Connect(function() tween(bs, TI_FAST, { Scale = 1 }) tween(b, TI_FAST, { BackgroundColor3 = C.acc }) end)
		b.MouseButton1Down:Connect(function() tween(bs, TI_FAST, { Scale = 0.94 }) end)
		b.MouseButton1Up:Connect(function() tween(bs, TI_FAST, { Scale = 1.04 }) end)
		b.MouseButton1Click:Connect(function() onClick(b) end)
		return b
	end
	newButton = buttonCore
	Button = buttonCore
	flash = function(btn, text)
		local old = btn:GetAttribute("t") or btn.Text
		btn:SetAttribute("t", old)
		btn.Text = text
		task.delay(1.6, function() if btn.Parent and btn.Text == text then btn.Text = old end end)
	end
	Status = function(page, text)
		local row = card(page, 44, "")
		local l = label(row, text, 13, C.acc2, true)
		l.Position, l.Size, l.TextTruncate = UDim2.fromOffset(16, 0), UDim2.new(1, -32, 1, 0), Enum.TextTruncate.AtEnd
		return function(t) l.Text = t end
	end
	Progress = function(page, text)
		local row = card(page, 58, text)
		local t = label(row, text, 14, C.txt, true)
		t.Position, t.Size = UDim2.fromOffset(16, 9), UDim2.new(1, -90, 0, 18)
		local pct = label(row, "0%", 13, C.acc2, true)
		pct.TextXAlignment = Enum.TextXAlignment.Right
		pct.Position, pct.Size = UDim2.new(1, -76, 0, 9), UDim2.fromOffset(60, 18)
		local tr = new("Frame", { Position = UDim2.new(0, 16, 0, 38), Size = UDim2.new(1, -32, 0, 8), BackgroundColor3 = C.off, BorderSizePixel = 0 }, row)
		corner(tr, 4)
		local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, tr)
		corner(fill, 4)
		gradient(fill, C.acc, C.acc2)
		return function(p)
			p = math.clamp(p, 0, 100)
			tween(fill, TI_FAST, { Size = UDim2.new(p / 100, 0, 1, 0) })
			pct.Text = math.floor(p) .. "%"
		end
	end
	Dropdown = function(page, text, getOptions, cb)
		local HEAD = 58
		local box = card(page, HEAD, text)
		box.ClipsDescendants = true
		local head = new("TextButton", { Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, box)
		local t = label(head, text, 14, C.txt, true)
		t.Position, t.Size = UDim2.fromOffset(16, 10), UDim2.new(1, -60, 0, 18)
		local valueL = label(head, "Не выбрано", 12, C.acc2, false)
		valueL.Position, valueL.Size = UDim2.fromOffset(16, 30), UDim2.new(1, -60, 0, 16)
		local arrow = label(head, ">", 16, C.mut, true)
		arrow.TextXAlignment = Enum.TextXAlignment.Center
		arrow.AnchorPoint = Vector2.new(0.5, 0.5)
		arrow.Position, arrow.Size = UDim2.new(1, -26, 0.5, 0), UDim2.fromOffset(24, 24)
		local list = new("ScrollingFrame", { Position = UDim2.fromOffset(10, HEAD), Size = UDim2.new(1, -20, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, ScrollBarImageColor3 = C.acc, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, box)
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
		local open = false
		local function setOpen(v)
			open = v
			local n = 0
			if v then
				for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
				local opts = getOptions()
				for i, o in ipairs(opts) do
					local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = C.bg, BackgroundTransparency = 0.2, Text = o.label, TextColor3 = C.txt,
						Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, LayoutOrder = i }, list)
					corner(b, 9)
					b.MouseEnter:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = C.acc, BackgroundTransparency = 0.6 }) end)
					b.MouseLeave:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = C.bg, BackgroundTransparency = 0.2 }) end)
					b.MouseButton1Click:Connect(function() valueL.Text = o.label cb(o.value) setOpen(false) end)
				end
				n = #opts
			end
			local listH = math.min(n * 36, 144)
			list.Size = UDim2.new(1, -20, 0, listH)
			tween(box, TI, { Size = UDim2.new(1, 0, 0, v and (HEAD + listH + 10) or HEAD) })
			tween(arrow, TI, { Rotation = v and 90 or 0 })
		end
		head.MouseButton1Click:Connect(function() setOpen(not open) end)
		return function(txt) valueL.Text = txt end
	end
	Section = function(page, text) return section(page, text) end
	Tab = function(name, icon)
		local p = newPage(name)
		newTab(name, name, icon)
		return p
	end

	------------------------------------------------------------ уведомления
	local toastHost = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(290, 500), BackgroundTransparency = 1, ZIndex = 60 }, gui)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right }, toastHost)
	local toastN = 0
	notify = function(text, color, title)
		toastN += 1
		local col = color or C.acc2
		local th = 18
		pcall(function() th = TextService:GetTextSize((tostring(text):gsub("<[^>]+>", "")), 13, Enum.Font.GothamMedium, Vector2.new(214, 1000)).Y end)
		local top = title and 20 or 0
		local t = new("CanvasGroup", { Size = UDim2.fromOffset(270, math.max(46, th + 22 + top)), BackgroundColor3 = C.card, BorderSizePixel = 0, GroupTransparency = 1, LayoutOrder = toastN }, toastHost)
		corner(t, 12)
		stroke(t, col, 1.2, 0.5)
		local sc = new("UIScale", { Scale = 0.9 }, t)
		local bar = new("Frame", { Size = UDim2.new(0, 4, 1, -16), Position = UDim2.fromOffset(8, 8), BackgroundColor3 = col, BorderSizePixel = 0 }, t)
		corner(bar, 2)
		if title then
			local tl = label(t, title, 13, col, true)
			tl.Position, tl.Size = UDim2.fromOffset(24, 8), UDim2.new(1, -36, 0, 16)
		end
		new("TextLabel", { BackgroundTransparency = 1, Text = tostring(text), TextSize = 13, TextColor3 = C.txt, Font = Enum.Font.GothamMedium, TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, RichText = true, Position = UDim2.fromOffset(24, 8 + top), Size = UDim2.new(1, -36, 1, -16 - top) }, t)
		tween(t, TI, { GroupTransparency = 0 })
		tween(sc, TI_POP, { Scale = 1 })
		task.delay(3.2, function()
			if t.Parent then
				tween(t, TI, { GroupTransparency = 1 })
				tween(sc, TI, { Scale = 0.92 })
				task.delay(0.3, function() if t.Parent then t:Destroy() end end)
			end
		end)
		local kids = {}
		for _, c in ipairs(toastHost:GetChildren()) do if c:IsA("CanvasGroup") then kids[#kids + 1] = c end end
		if #kids > 4 then table.sort(kids, function(a, b) return a.LayoutOrder < b.LayoutOrder end) kids[1]:Destroy() end
	end

	------------------------------------------------------------ свернуть / закрыть
	local hidden, suspended = false, false
	bubble = new("TextButton", { Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0, 16, 0.5, -28), Text = CFG.bubbleText or "R", TextSize = 22, Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc, AutoButtonColor = false, Visible = false, ZIndex = 50 }, gui)
	corner(bubble, 28)
	stroke(bubble, Color3.new(1, 1, 1), 1.8, 0.55)
	local bubbleScale = new("UIScale", {}, bubble)
	do
		local bi = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 51 }, bubble)
		corner(bi, 28)
		applyAsset(bi, CFG.icon or "gameimages/logo.png", function() bubble.Text = "" bubble.BackgroundTransparency = 1 end)
	end
	local function showWin()
		root.Visible = true
		win.GroupTransparency = 1
		animScale.Scale = 0.92
		tween(win, TI, { GroupTransparency = ui.trans / 100 })
		tween(animScale, TI_POP, { Scale = 1 })
		tween(shadow, TI, { BackgroundTransparency = 0.72 })
	end
	local function hideWin(after)
		tween(win, TI, { GroupTransparency = 1 })
		tween(animScale, TI, { Scale = 0.92 })
		tween(shadow, TI, { BackgroundTransparency = 1 })
		task.delay(0.26, function() if after then after() end end)
	end
	setHidden = function(v)
		if suspended then return end
		hidden = v
		if v then
			hideWin(function()
				if hidden then
					root.Visible = false
					bubble.Visible = true
					bubbleScale.Scale = 0.6
					tween(bubbleScale, TI_POP, { Scale = 1 })
				end
			end)
		else
			bubble.Visible = false
			showWin()
		end
	end
	isHidden = function() return hidden end
	ui.suspend = function(v)
		suspended = v
		bubble.Visible = false
		if v then hideWin(function() if suspended then root.Visible = false end end) else hidden = false showWin() end
	end
	ui.setTransparency = function(v) ui.trans = v win.GroupTransparency = v / 100 end
	ui.playClose = function(after) bubble.Visible = false hideWin(after) end
	makeDraggable(bubble, bubble, function() setHidden(false) end)
	minBtn.MouseButton1Click:Connect(function() setHidden(true) end)
	if typeof(Settings) == "table" and typeof(Settings.MenuTransparency) == "number" then ui.trans = Settings.MenuTransparency end
	showWin()
end

---------------------------------------------------------------- Русские буквы (Luau не умеет lower() для UTF-8)
local function lowerRu(s)
	local out = {}
	for _, cp in utf8.codes(s) do
		if cp >= 0x410 and cp <= 0x42F then cp += 32 elseif cp == 0x401 then cp = 0x451 end
		out[#out + 1] = utf8.char(cp)
	end
	return table.concat(out)
end
local function upperRu(s)
	local out = {}
	for _, cp in utf8.codes(s) do
		if cp >= 0x430 and cp <= 0x44F then cp -= 32 elseif cp == 0x451 then cp = 0x401 end
		out[#out + 1] = utf8.char(cp)
	end
	return table.concat(out)
end
local function isCyr(cp) return (cp >= 0x430 and cp <= 0x44F) or cp == 0x451 end
local function firstLetter(w) return utf8.char(utf8.codepoint(w, 1)) end
local function chars(w) local t = {} for _, cp in utf8.codes(w) do t[#t + 1] = utf8.char(cp) end return t end

---------------------------------------------------------------- Словарь
local byLetter, wordCount = {}, 0
local seenW = {}
local tierOf, endOf = {}, {}
-- 0 = принято, 1 = не только русские буквы, 2 = длина не 3–20, 3 = повтор
local function addWord(w)
	w = lowerRu((w:gsub("[%s%c]", "")))
	local n = utf8.len(w)
	if not n then return 1 end
	for _, cp in utf8.codes(w) do if not isCyr(cp) then return 1 end end
	if n < 3 or n > 20 then return 2 end
	if seenW[w] then return 3 end
	seenW[w] = true
	endOf[w] = utf8.char(utf8.codepoint(w, utf8.offset(w, -1)))
	local l = firstLetter(w)
	byLetter[l] = byLetter[l] or {}
	table.insert(byLetter[l], w)
	wordCount += 1
	return 0
end
-- чем меньше слов начинается на букву, тем «сложнее» окончание на неё: уровень 1 — самые трудные, 3 — обычные (ь, ъ, ы всегда обычные)
local NEUTRAL = { ["ь"] = true, ["ъ"] = true, ["ы"] = true }
local function computeTiers()
	local arr = {}
	tierOf = {}
	local function add(cp)
		local l = utf8.char(cp)
		if NEUTRAL[l] then tierOf[l] = 3 else arr[#arr + 1] = { l = l, n = byLetter[l] and #byLetter[l] or 0 } end
	end
	for cp = 0x430, 0x44F do add(cp) end
	add(0x451)
	table.sort(arr, function(a, b) if a.n ~= b.n then return a.n < b.n end return a.l < b.l end)
	for i, it in ipairs(arr) do tierOf[it.l] = (i <= 8) and 1 or ((i <= 16) and 2 or 3) end
end
local FALLBACK = "дом море енот тигр рыба аист торт тоннель лиса арбуз зебра апельсин нос слон нора ананас сок кот табурет тюлень нитка автобус сад дождь ёж жираф финик конь ёлка автомат тетрадь дерево облако окно ножницы собака арка аквариум мяч человек конфета ананас стол лимон носорог хлеб бабочка"
local function loadWords()
	local st = { source = "нет", lines = 0, ok = 0, badChars = 0, badLen = 0, dup = 0 }
	local path = "HubREZ_" .. (WORDS_FILE:gsub("[/\\]", "_"))
	local txt
	-- 1) свой файл в папке исполнителя (приоритет), 2) свежий с GitHub, 3) кэш прошлого запуска
	pcall(function() if isfile and isfile("WordGameREZ_words.txt") then txt = readfile("WordGameREZ_words.txt") st.source = "локальный файл" end end)
	if not txt then
		local okNet, fresh = pcall(function() return game:HttpGet(GITHUB_RAW .. WORDS_FILE .. "?t=" .. os.time()) end)
		if okNet and type(fresh) == "string" and #fresh > 100 then
			txt, st.source = fresh, "GitHub"
			pcall(function() writefile(path, fresh) end)
		else
			pcall(function() if isfile and isfile(path) then txt = readfile(path) st.source = "кэш" end end)
		end
	end
	if txt and #txt > 100 then
		for w in txt:gmatch("[^\r\n]+") do
			st.lines += 1
			local r = addWord(w)
			if r == 0 then st.ok += 1 elseif r == 1 then st.badChars += 1 elseif r == 2 then st.badLen += 1 else st.dup += 1 end
		end
	end
	if wordCount < 500 then for w in FALLBACK:gmatch("%S+") do addWord(w) end st.source = st.source .. " + мини-список" end
	computeTiers()
	return st
end

---------------------------------------------------------------- Журнал
local logLines = {}
local onLog = function() end
local function log(msg)
	logLines[#logLines + 1] = os.date("%H:%M:%S") .. "  " .. msg
	if #logLines > 14 then table.remove(logLines, 1) end
	onLog()
end

---------------------------------------------------------------- Память слов
local used, bad = {}, {}
local usedN, seenCount = 0, 0
local lastResetText = "ещё не сбрасывалась"
local onReset = function() end

-- слова, которые игра сама назвала несуществующими: запоминаются навсегда (файл), чтобы больше не предлагать
local permBad, permBadN = {}, 0
local BAD_FILE = "WordGameREZ_bad.txt"
pcall(function()
	if isfile and isfile(BAD_FILE) then
		for w in readfile(BAD_FILE):gmatch("[^\r\n]+") do
			if not permBad[w] then permBad[w] = true permBadN += 1 end
		end
	end
end)
local function savePermBad()
	pcall(function()
		if not writefile then return end
		local t = {}
		for w in pairs(permBad) do t[#t + 1] = w end
		writefile(BAD_FILE, table.concat(t, "\n"))
	end)
end
local stats = { ok = 0, fail = 0 }
local function jit(ms) -- «живая» пауза: разброс ±30%
	if Settings.Humanize then return ms * (0.7 + math.random() * 0.6) end
	return ms
end

local function mk(w) return (w:gsub("ё", "е")) end -- е и ё считаем одной буквой
local function addPermBad(w)
	local k = mk(w)
	if not permBad[k] then permBad[k] = true permBadN += 1 savePermBad() end
end
local function markUsed(w)
	local k = mk(w)
	if used[k] then return false end
	used[k] = true
	usedN += 1
	return true
end
local function isUsed(w) local k = mk(w) return used[k] or bad[k] or permBad[k] end
local function resetMemory(reason)
	used, bad, usedN, seenCount = {}, {}, 0, 0
	lastResetText = os.date("%H:%M:%S") .. " — " .. reason
	log("память сброшена: " .. reason)
	onReset(lastResetText)
end

local function commitWord(w)
	if not Settings.WatchWorld then return end
	if markUsed(w) then seenCount += 1 log("запомнил слово: " .. w) end
end

-- следит за строками из букв-квадратиков (слова противника): слово считается названным,
-- когда оно простояло ≥1 сек, было заменено другим или исчезло
local function makeTracker()
	local st = {}
	return function(rows)
		local now = tick()
		local seen = {}
		for _, r in ipairs(rows) do
			if r.opp then
				seen[r.key] = true
				local e, t = st[r.key], r.text
				if not e then
					e = { text = t, since = now, done = false }
					st[r.key] = e
				elseif e.text ~= t then
					if not e.done and (utf8.len(e.text) or 0) >= 3 and t:sub(1, #e.text) ~= e.text then commitWord(e.text) end
					e.text, e.since, e.done = t, now, false
				end
				if not e.done and (utf8.len(e.text) or 0) >= 3 and now - e.since >= 1.0 then commitWord(e.text) e.done = true end
			end
		end
		for k, e in pairs(st) do
			if not seen[k] then
				if not e.done and (utf8.len(e.text) or 0) >= 3 then commitWord(e.text) end
				st[k] = nil
			end
		end
	end
end

---------------------------------------------------------------- Поиск элементов игры на экране
local pg = player:WaitForChild("PlayerGui")
local selfGui = nil -- наше меню (чтобы не читать его тексты)

local function visible(o)
	local cur = o
	while cur and cur ~= pg do
		if cur:IsA("GuiObject") and not cur.Visible then return false end
		if cur:IsA("ScreenGui") and not cur.Enabled then return false end
		cur = cur.Parent
	end
	return o.AbsoluteSize.X > 2 and o.AbsoluteSize.Y > 2
end

-- текст без тегов, лишних пробелов, в нижнем регистре
local function norm(t)
	t = tostring(t or ""):gsub("<[^>]->", ""):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return lowerRu(t)
end

-- по чему тапать: ближайшая кнопка (или сам объект: тап идёт по координатам)
local function tapTarget(o)
	local cur = o
	while cur and cur ~= pg do
		if cur:IsA("GuiButton") then return cur end
		cur = cur.Parent
	end
	return o
end

local function pathOf(o)
	return (o:GetFullName():gsub("^.-PlayerGui%.", ""))
end

-- строка букв над головой другого игрока рядом со мной (≤25 стадов) = слово противника
local function billboardOwnerNear(bb)
	local part = bb.Adornee
	if not part and bb.Parent and bb.Parent:IsA("BasePart") then part = bb.Parent end
	if not part then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	local plr = model and Players:GetPlayerFromCharacter(model)
	if not plr or plr == player then return false end
	local me = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not me then return false end
	return (part.Position - me.Position).Magnitude <= 25
end

local function isWordLike(clean)
	local n = utf8.len(clean)
	if not n or n < 3 or n > 16 then return false end
	for _, cp in utf8.codes(clean) do if not isCyr(cp) then return false end end
	return true
end

local function isPickText(clean)
	return clean:find("выбер", 1, true) ~= nil or clean:find("какой букв", 1, true) ~= nil or clean:find("начать с", 1, true) ~= nil or clean:find("начни с", 1, true) ~= nil
end

-- Один проход по экрану: клавиатура (одинаковые по размеру кнопки-буквы), «Ввод/Стереть», поле со словом (буквы в строку), слова на экране
local function scan()
	local singles, words, texts = {}, {}, {}
	local enter, erase, eraseAll
	local pickPrompt = false
	local stat = { texts = 0, single = 0, hidden = 0, hiddenSamples = {}, stray = 0 }
	for _, o in ipairs(pg:GetDescendants()) do
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and not (selfGui and o:IsDescendantOf(selfGui)) then
			local ok, clean = pcall(norm, o.Text)
			if ok and clean ~= "" then
				stat.texts += 1
				local isVis = visible(o)
				local n = utf8.len(clean)
				if isVis then
					if stat.texts < 400 and n and n <= 40 then texts[clean] = true end
					if n and n <= 60 and isPickText(clean) then pickPrompt = true end
					if clean == "ввод" then enter = tapTarget(o)
					elseif clean == "стереть всё" or clean == "стереть все" then eraseAll = tapTarget(o)
					elseif clean == "стереть" then erase = tapTarget(o)
					elseif isWordLike(clean) then words[#words + 1] = clean end
				end
				if n and n <= 3 then
					local letter, cnt = nil, 0
					for _, cp in utf8.codes(clean) do if isCyr(cp) then cnt += 1 letter = utf8.char(cp) end end
					if cnt == 1 then
						stat.single += 1
						if isVis then singles[#singles + 1] = { obj = o, letter = letter, isKey = false }
						else
							stat.hidden += 1
							if #stat.hiddenSamples < 5 then stat.hiddenSamples[#stat.hiddenSamples + 1] = letter .. " @ " .. pathOf(o) end
						end
					end
				end
			end
		end
	end

	-- клавиатура = самая большая группа букв одного размера (≥20 штук)
	local bestN, bestSz = 0, nil
	for _, a in ipairs(singles) do
		local c, sa = 0, a.obj.AbsoluteSize
		for _, b in ipairs(singles) do
			local sb = b.obj.AbsoluteSize
			if math.abs(sa.X - sb.X) <= 5 and math.abs(sa.Y - sb.Y) <= 5 then c += 1 end
		end
		if c > bestN then bestN, bestSz = c, sa end
	end
	local keys, nKeys, keyParent = {}, 0, nil
	if bestN >= 20 then
		for _, s in ipairs(singles) do
			local sz = s.obj.AbsoluteSize
			if math.abs(sz.X - bestSz.X) <= 5 and math.abs(sz.Y - bestSz.Y) <= 5 then
				s.isKey = true
				if not keys[s.letter] then keys[s.letter] = tapTarget(s.obj) nKeys += 1 keyParent = keyParent or s.obj.Parent end
			end
		end
	end

	-- строки из букв-квадратиков: по BillboardGui (над головой игрока) или по высоте на экране
	local char = player.Character
	local groups, byKey = {}, {}
	for _, s in ipairs(singles) do
		if not s.isKey then
			local bb = s.obj:FindFirstAncestorOfClass("BillboardGui")
			local key = bb or ("y" .. math.floor(s.obj.AbsolutePosition.Y / 25 + 0.5))
			local g = byKey[key]
			if not g then g = { key = key, bb = bb, items = {} } byKey[key] = g groups[#groups + 1] = g end
			g.items[#g.items + 1] = s
		end
	end
	local rows, mineRow, plainBest, anyBest = {}, nil, nil, nil
	for _, g in ipairs(groups) do
		table.sort(g.items, function(a, b) return a.obj.AbsolutePosition.X < b.obj.AbsolutePosition.X end)
		local t, lastX, lastL = {}, -1e9, nil
		for _, s in ipairs(g.items) do
			local x = s.obj.AbsolutePosition.X
			if not (lastL == s.letter and math.abs(x - lastX) < 4) then t[#t + 1] = s.letter end -- дубль-обводка на том же месте
			lastX, lastL = x, s.letter
		end
		g.text, g.n = table.concat(t), #t
		g.mine = g.bb ~= nil and char ~= nil and ((g.bb.Adornee ~= nil and g.bb.Adornee:IsDescendantOf(char)) or g.bb:IsDescendantOf(char))
		rows[#rows + 1] = { key = g.key, text = g.text, mine = g.mine, opp = g.bb ~= nil and not g.mine and billboardOwnerNear(g.bb) }
		if g.mine and not mineRow then mineRow = g end
		if not g.bb and (not plainBest or g.n > plainBest.n) then plainBest = g end
		if not anyBest or g.n > anyBest.n then anyBest = g end
	end
	local rg = mineRow or plainBest or anyBest
	local row = rg and rg.text or ""

	-- окно «выбери стартовую букву»: есть текст-подсказка и ≥5 кнопок-букв
	local picker = nil
	local cand, seenL = {}, {}
	if nKeys >= 20 and not enter then
		for l, b in pairs(keys) do cand[#cand + 1] = { letter = l, btn = b } end
	else
		for _, s in ipairs(singles) do
			if not s.isKey and not seenL[s.letter] then
				local t = tapTarget(s.obj)
				if t:IsA("GuiButton") then seenL[s.letter] = true cand[#cand + 1] = { letter = s.letter, btn = t } end
			end
		end
		stat.stray = #cand
	end
	if pickPrompt and #cand >= 5 then picker = cand end

	return { keys = keys, nKeys = nKeys, enter = enter, erase = erase, eraseAll = eraseAll, row = row, rows = rows, words = words, texts = texts,
		stat = stat, keyParent = keyParent, picker = picker, pickPrompt = pickPrompt }
end

---------------------------------------------------------------- Нажатие на кнопку (сам подбирает рабочий способ)
local VIM = nil
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local METHODS = { "vim_auto", "signal", "vim_raw", "vim_inset", "touch" }
local method, methodOk = 1, false

local function center(btn, mode)
	local pos, size = btn.AbsolutePosition, btn.AbsoluteSize
	local inset = Vector2.zero
	if mode == "inset" then
		inset = GuiService:GetGuiInset()
	elseif mode == "auto" then
		local sg = btn:FindFirstAncestorOfClass("ScreenGui")
		if not (sg and sg.IgnoreGuiInset) then inset = GuiService:GetGuiInset() end
	end
	return pos.X + size.X / 2 + inset.X, pos.Y + size.Y / 2 + inset.Y
end

local function tapWith(btn, m)
	if not btn or not btn.Parent then return false end
	local name = METHODS[m]
	local ok = pcall(function()
		if name == "signal" then
			assert(btn:IsA("GuiButton"), "not a button")
			local fired = false
			for _, sig in ipairs({ "MouseButton1Down", "MouseButton1Click", "Activated", "MouseButton1Up" }) do
				if getconnections then
					for _, c in ipairs(getconnections(btn[sig])) do pcall(function() c:Fire() end) fired = true end
				elseif firesignal then
					firesignal(btn[sig]) fired = true
				end
			end
			assert(fired, "no connections")
		elseif name == "touch" then
			local x, y = center(btn, "auto")
			VIM:SendTouchEvent(1, 0, x, y)
			task.wait(0.03)
			VIM:SendTouchEvent(1, 2, x, y)
		else
			local mode = name == "vim_auto" and "auto" or (name == "vim_inset" and "inset" or "raw")
			local x, y = center(btn, mode)
			VIM:SendMouseButtonEvent(x, y, 0, true, game, 0)
			task.wait(0.03)
			VIM:SendMouseButtonEvent(x, y, 0, false, game, 0)
		end
	end)
	return ok
end

---------------------------------------------------------------- Логика Auto-Win
local status = function() end
local onScan = function() end
local onHint = function() end
local alive = true
local busy = false

local function freeCount(letter)
	local n = 0
	local list = byLetter[letter]
	if list then for _, w in ipairs(list) do if not isUsed(w) then n += 1 end end end
	return n
end

-- сначала слова с самыми трудными окончаниями (разными), когда они кончились — следующий уровень, потом любые
local MODES = { "Умный", "Короткие", "Случайные" }
local MODE_DESC = { "Трудные окончания в приоритете", "Быстрее набирать", "Любые слова наугад" }
local function chooseWords(L, n)
	local res, list = {}, byLetter[L]
	if not list then return res end
	if Settings.Mode ~= 1 then
		local pool = {}
		local short = Settings.Mode == 2
		for _, w in ipairs(list) do
			if not isUsed(w) then pool[#pool + 1] = { w = w, k = short and ((utf8.len(w) or 0) + math.random()) or math.random() } end
		end
		for _ = 1, n do
			local bi
			for i, it in ipairs(pool) do if not bi or it.k < pool[bi].k then bi = i end end
			if not bi then break end
			res[#res + 1] = pool[bi].w
			table.remove(pool, bi)
		end
		return res
	end
	local buckets, tierEnds = {}, { {}, {}, {} }
	for _, w in ipairs(list) do
		if not isUsed(w) then
			local e = endOf[w]
			local b = buckets[e]
			if not b then
				b = {}
				buckets[e] = b
				local tr = tierOf[e] or 3
				tierEnds[tr][#tierEnds[tr] + 1] = e
			end
			b[#b + 1] = w
		end
	end
	for _ = 1, n do
		local picked
		for tr = 1, 3 do
			local live = {}
			for _, e in ipairs(tierEnds[tr]) do if #buckets[e] > 0 then live[#live + 1] = e end end
			if #live > 0 then
				local b = buckets[live[math.random(1, #live)]]
				local idx = math.random(1, #b)
				picked = b[idx]
				table.remove(b, idx)
				break
			end
		end
		if not picked then break end
		res[#res + 1] = picked
	end
	return res
end
local function pickWord(L) return chooseWords(L, 1)[1] end

local function lcp(a, b)
	local i = 0
	while i < #a and i < #b and a[i + 1] == b[i + 1] do i += 1 end
	return i
end

local function waitRowChange(prevRow, timeout)
	local t0 = tick()
	while tick() - t0 < timeout do
		task.wait(0.07)
		local ok, s = pcall(scan)
		if ok and s.row ~= prevRow then return s end
	end
	return nil
end

-- набирает слово, глядя на поле: сверяет каждую букву, лишнее стирает, неверный способ нажатия меняет
local function typeWord(w, s0)
	local target = chars(w)
	local s = s0
	local fails, rotations, guard = 0, 0, 0
	while alive do
		guard += 1
		if guard > 70 then return false, "слишком много шагов" end
		if s.nKeys < 20 then return false, "клавиатура пропала" end
		local rc = chars(s.row)
		local p = lcp(rc, target)
		if #rc == #target and p == #target then return true, s end
		local btn, ch
		if #rc > p then
			if (#rc - p) >= 3 and s.eraseAll then btn = s.eraseAll else btn = s.erase or s.eraseAll end
			if not btn then return false, "нет кнопки «Стереть»" end
		else
			ch = target[p + 1]
			btn = s.keys[ch]
			if not btn then return false, "нет клавиши «" .. ch .. "»" end
		end
		tapWith(btn, method)
		local ns = waitRowChange(s.row, 0.7)
		local good = false
		if ns then
			local nrc = chars(ns.row)
			if ch then good = (lcp(nrc, target) > p and #nrc == #rc + 1) else good = (#nrc < #rc) end
			s = ns
		end
		if good then
			if not methodOk then log("способ нажатия: " .. METHODS[method]) end
			methodOk, fails = true, 0
			task.wait(jit(Settings.Delay) / 1000)
		else
			fails += 1
			if not methodOk then
				method = method % #METHODS + 1
				rotations += 1
				if rotations >= #METHODS * 2 then return false, "нажатия не срабатывают" end
			elseif fails >= 3 then
				return false, "нет реакции (не мой ход?)"
			end
		end
	end
	return false, "остановлено"
end

local ERR = { "нет такого", "не найден", "не существует", "уже был", "уже назван", "уже использ", "повтор", "ошибк", "неверн", "не принят", "не подход" }
local function isErrText(t)
	for _, p in ipairs(ERR) do if t:find(p, 1, true) then return true end end
	return false
end
-- «слова нет в словаре игры» (а не «уже было»): такое слово можно выкинуть навсегда
local UNKNOWN = { "нет такого", "не найден", "не существует", "нет в словаре", "неизвестн" }
local function isUnknownText(t)
	for _, p in ipairs(UNKNOWN) do if t:find(p, 1, true) then return true end end
	return false
end

-- один ход: слово → Ввод → если не засчитали, другое слово на ту же букву
-- first — слово, с которого начать (из подсказки); manual — ход по кнопке ▶, а не Auto-Win
local function playTurn(L, s, first, manual)
	for attempt = 1, 6 do
		if not alive or (not manual and not Settings.AutoWin) then return "stopped" end
		local w = (attempt == 1 and first and not isUsed(first)) and first or pickWord(L)
		if not w then
			status("Нет подходящих слов на «" .. L .. "»", C.red)
			log("нет слов на «" .. L .. "»")
			return "nowords"
		end
		markUsed(w)
		status("Пишу: " .. w)
		log("пишу: " .. w)
		local ok, res = typeWord(w, s)
		if not ok then
			log("не набрал «" .. w .. "»: " .. tostring(res))
			status("Не смог набрать: " .. tostring(res), C.red)
			return "typefail"
		end
		s = res
		local before = s.texts
		tapWith(s.enter, method)
		local t0, rejected, changed, last, errTxt = tick(), false, false, nil, nil
		while tick() - t0 < 2.6 do
			task.wait(0.15)
			local sk, ns = pcall(scan)
			if sk then
				last = ns
				for t in pairs(ns.texts) do
					if not before[t] then
						if isErrText(t) then rejected, errTxt = true, t log("ошибка: " .. t)
						elseif #t < 60 and not t:find("%d") then log("новый текст: " .. t) end
					end
				end
				if rejected then break end
				if ns.row ~= w then changed = true break end
			end
		end
		if changed and not rejected then
			stats.ok += 1
			log("засчитано: " .. w)
			status("Засчитано: " .. w .. ". Жду противника…", C.green)
			return "ok"
		end
		stats.fail += 1
		bad[mk(w)] = true
		if rejected and errTxt and isUnknownText(errTxt) then
			addPermBad(w)
			log("слова «" .. w .. "» нет в игре — выучил, больше не предложу")
		end
		log("не засчитано: " .. w)
		status("Не засчитано: " .. w .. " — пробую другое", C.gold)
		s = last or scan()
		if s.nKeys < 20 then return "typefail" end
	end
	return "failed"
end

-- сброс памяти: герой погиб / возродился / встал из-за стола
local function hookChar(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then return end
	track(hum.Died:Connect(function() resetMemory("герой погиб") end))
	local wasSit = hum.Sit
	track(hum:GetPropertyChangedSignal("Sit"):Connect(function()
		if wasSit and not hum.Sit then resetMemory("герой встал") end
		wasSit = hum.Sit
	end))
end
if player.Character then task.spawn(hookChar, player.Character) end
track(player.CharacterAdded:Connect(function(c) resetMemory("респавн") task.spawn(hookChar, c) end))

-- подсказка: ОДНО слово (тап по плашке — следующее, ▶ — напечатать его самому)
local hintLetter, hintList, hintIdx, hintWordCur = nil, {}, 0, nil
local hintShown = nil
local function nextHint(L)
	hintIdx += 1
	if hintIdx > #hintList then hintList, hintIdx = chooseWords(L, 6), 1 end
	return hintList[hintIdx]
end
local function updateHints(s, kb)
	local text, kind = "", ""
	if Settings.Hints then
		if s.picker then
			local best, bn = nil, -1
			for _, c in ipairs(s.picker) do
				local n = freeCount(c.letter)
				if n > bn then best, bn = c.letter, n end
			end
			if best then text, kind = upperRu(best), "letter" end
			hintLetter, hintWordCur = nil, nil
		elseif kb and (utf8.len(s.row) or 0) == 1 then
			local L = s.row
			if L ~= hintLetter then
				hintLetter, hintList, hintIdx = L, chooseWords(L, 6), 0
				hintWordCur = nextHint(L)
			elseif not hintWordCur or isUsed(hintWordCur) then
				hintWordCur = nextHint(L)
			end
			if hintWordCur then text, kind = hintWordCur, "word" else text, kind = "слов нет", "none" end
		else
			hintLetter, hintWordCur = nil, nil
		end
	end
	local sig = kind .. "|" .. text
	if sig ~= hintShown then hintShown = sig onHint(text, kind) end
end
local function hintNext()
	if not hintLetter then return end
	hintWordCur = nextHint(hintLetter)
	hintShown = nil
	if hintWordCur then hintShown = "word|" .. hintWordCur onHint(hintWordCur, "word") end
end
-- напечатать подсказанное слово самому (без Auto-Win)
local function typeHint()
	local w, L = hintWordCur, hintLetter
	if busy or not w or not L then return end
	busy = true
	task.spawn(function()
		local ok, err = pcall(function()
			local s = scan()
			if s.nKeys < 20 or not s.enter then status("Нет клавиатуры — сядь за стол", C.gold) return end
			playTurn(L, s, w, true)
		end)
		if not ok then status("Ошибка: " .. tostring(err):sub(1, 60), C.red) end
		busy = false
	end)
end

-- выбор стартовой буквы: одна из букв, на которые больше всего неиспользованных слов
local function chooseStartLetter(s)
	local avail = {}
	for _, c in ipairs(s.picker) do avail[#avail + 1] = { c = c, n = freeCount(c.letter) } end
	table.sort(avail, function(a, b) return a.n > b.n end)
	return avail[math.random(1, math.min(5, #avail))].c
end

task.spawn(function()
	local turn = { waitChange = false, lastL = nil, lastDone = 0 }
	local hadKb, kbLostAt = false, nil
	local pickerActive, lastPick = false, 0
	local trackPG = makeTracker()
	while alive do
		task.wait((Settings.AutoWin or Settings.Hints) and 0.35 or 0.8)
		local ok, err = pcall(function()
			local s = scan()
			if Settings.WatchWorld then trackPG(s.rows) end
			local kb = s.nKeys >= 20 and s.enter ~= nil
			onScan(s, kb)
			updateHints(s, kb)

			-- запасной сброс: клавиатуры нет больше минуты (противник мог просто думать — поэтому не раньше)
			if kb then
				hadKb, kbLostAt = true, nil
			elseif hadKb then
				kbLostAt = kbLostAt or tick()
				if tick() - kbLostAt >= 60 then
					hadKb, kbLostAt = false, nil
					resetMemory("клавиатуры нет больше минуты")
				end
			end

			-- начало игры: окно выбора буквы → новая игра, память чистим
			if s.picker then
				if not pickerActive then
					pickerActive = true
					resetMemory("новая игра (выбор буквы)")
					log("вижу выбор буквы: " .. #s.picker .. " кнопок")
				end
				if Settings.AutoWin and not busy and tick() - lastPick > 3 then
					busy = true
					lastPick = tick()
					status("Выбираю стартовую букву…")
					task.wait(jit(Settings.ThinkTime) / 1000)
					local c = chooseStartLetter(s)
					log("выбираю стартовую букву «" .. c.letter .. "»")
					for _ = 1, 5 do
						if not alive then break end
						tapWith(c.btn, method)
						task.wait(0.8)
						local ok2, ns = pcall(scan)
						if ok2 and not ns.picker then methodOk = true break end
						if not methodOk then method = method % #METHODS + 1 end
					end
					busy = false
				end
				return
			end
			pickerActive = false

			if not Settings.AutoWin or busy then return end
			if not kb then
				status("Жду клавиатуру — сядь за стол к игроку")
				turn.waitChange = false
				return
			end
			local rowN = utf8.len(s.row) or 0
			if rowN ~= 1 then
				turn.waitChange = false
				status("Жду свой ход…")
				return
			end
			local L = s.row
			if turn.waitChange and L == turn.lastL and tick() - turn.lastDone < 8 then return end
			busy = true
			status("Моя буква «" .. L .. "» — отвечаю…")
			log("мой ход, буква «" .. L .. "»")
			task.wait(jit(Settings.ThinkTime) / 1000)
			local res = playTurn(L, scan())
			turn.lastL, turn.lastDone, turn.waitChange = L, tick(), (res ~= "stopped")
			busy = false
		end)
		if not ok then busy = false status("Ошибка: " .. tostring(err):sub(1, 60), C.red) log("ошибка: " .. tostring(err):sub(1, 80)) end
	end
end)

-- слова противника в мире: строки букв-квадратиков над головой другого игрока рядом (BillboardGui в workspace), раз в пару секунд
task.spawn(function()
	local trackW = makeTracker()
	while alive do
		task.wait(2.5)
		if Settings.WatchWorld then
			pcall(function()
				local groups, i = {}, 0
				for _, o in ipairs(workspace:GetDescendants()) do
					i += 1
					if i % 2500 == 0 then task.wait() end
					if o:IsA("TextLabel") and o.Visible then
						local g0 = o:FindFirstAncestorOfClass("BillboardGui")
						if g0 and g0.Enabled then
							local ok, clean = pcall(norm, o.Text)
							if ok and utf8.len(clean) == 1 and isCyr(utf8.codepoint(clean, 1)) then
								local g = groups[g0]
								if not g then g = {} groups[g0] = g end
								g[#g + 1] = { x = o.AbsolutePosition.X, l = clean }
							end
						end
					end
				end
				local rows = {}
				for key, g in pairs(groups) do
					table.sort(g, function(a, b) return a.x < b.x end)
					local t = {}
					for _, it in ipairs(g) do t[#t + 1] = it.l end
					rows[#rows + 1] = { key = key, text = table.concat(t), opp = billboardOwnerNear(key) }
				end
				trackW(rows)
			end)
		end
	end
end)

selfGui = gui

---------------------------------------------------------------- Страницы
local mainPage = newPage("Main")
newTab("Main", "Main")

-- плавающая плашка с подсказкой: только слово. Тап — другое слово, ▶ — напечатать, тянуть — переместить
local hudFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 64), Size = UDim2.fromOffset(200, 44),
	BackgroundColor3 = C.bg, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, ZIndex = 20 }, gui)
corner(hudFrame, 22) stroke(hudFrame, C.acc, 1.5, 0.25)
local hudWord = new("TextButton", { Size = UDim2.new(1, -50, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21 }, hudFrame)
local hudLabel = label(hudWord, "", 20, C.txt, true)
hudLabel.Size, hudLabel.TextXAlignment, hudLabel.ZIndex = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center, 22
hudLabel.TextTruncate = Enum.TextTruncate.AtEnd
local hudGo = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(34, 34), Text = "▶",
	TextSize = 14, Font = Enum.Font.GothamBold, TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc, AutoButtonColor = false, ZIndex = 22 }, hudFrame)
corner(hudGo, 17)
hudGo.MouseButton1Click:Connect(function() typeHint() end)
makeDraggable(hudWord, hudFrame, function() hintNext() end)
local hudScale = new("UIScale", {}, hudFrame)
local function updHud() hudScale.Scale = math.clamp(camera.ViewportSize.X * 0.92 / 400, 0.6, 1) end
updHud()
track(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updHud))
local function setHud(text, kind)
	if not Settings.Hints or text == "" then hudFrame.Visible = false return end
	local rich
	if kind == "word" then
		local f = firstLetter(text)
		rich = '<font color="#c084fc">' .. f .. '</font>' .. text:sub(#f + 1)
	elseif kind == "letter" then
		rich = '<font color="#80809c" size="13">начни с  </font>' .. text
	else
		rich = '<font color="#ef4444">' .. text .. '</font>'
	end
	hudLabel.Text = rich
	hudGo.Visible = (kind == "word")
	local w = 120
	pcall(function() w = TextService:GetTextSize(kind == "letter" and ("начни с  " .. text) or text, 20, Enum.Font.GothamBold, Vector2.new(1000, 50)).X end)
	local total = math.clamp(w + 28 + (kind == "word" and 50 or 0), 120, 400)
	hudWord.Size = UDim2.new(1, kind == "word" and -50 or 0, 1, 0)
	local was = hudFrame.Visible
	hudFrame.Visible = true
	if was then TweenService:Create(hudFrame, TI, { Size = UDim2.fromOffset(total, 44) }):Play() else hudFrame.Size = UDim2.fromOffset(total, 44) end
end

-- MAIN
section(mainPage, "MAIN")
newToggle(mainPage, "Подсказка", "Одно слово на твоём ходу: тап — другое, ▶ — напечатать", "Hints", function(on)
	hintShown = nil
	if not on then hudFrame.Visible = false end
end)
onHint = function(text, kind) setHud(text, kind) end

-- AUTO-WIN
section(mainPage, "AUTO-WIN")
newToggle(mainPage, "Auto-Win", "Сам выбирает букву и отвечает словами", "AutoWin")
do
	local mc = card(mainPage, 54)
	local mT = label(mc, "Режим слов", 14, C.txt, true)
	mT.Position, mT.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -130, 0, 18)
	local mS = label(mc, MODE_DESC[Settings.Mode], 12, C.mut, false)
	mS.Position, mS.Size, mS.TextTruncate = UDim2.fromOffset(14, 28), UDim2.new(1, -130, 0, 16), Enum.TextTruncate.AtEnd
	local mB = new("TextButton", { Size = UDim2.fromOffset(104, 30), Position = UDim2.new(1, -118, 0.5, -15), Text = MODES[Settings.Mode], TextColor3 = C.txt,
		Font = Enum.Font.GothamBold, TextSize = 12, BackgroundColor3 = C.acc, AutoButtonColor = false }, mc)
	corner(mB, 9)
	mB.MouseButton1Click:Connect(function()
		Settings.Mode = Settings.Mode % #MODES + 1
		mB.Text, mS.Text = MODES[Settings.Mode], MODE_DESC[Settings.Mode]
		hintLetter, hintShown = nil, nil -- подсказка пересчитается под новый режим
		saveSettings()
	end)
end
newSlider(mainPage, "Скорость нажатий (пауза)", "Delay", 20, 600, " мс")
newSlider(mainPage, "Пауза перед ответом", "ThinkTime", 0, 4000, " мс")
newToggle(mainPage, "Живые паузы", "Небольшой случайный разброс времени", "Humanize")
newToggle(mainPage, "Следить за словами", "Не повторять уже названные слова", "WatchWorld")
task.spawn(function()
	local st = loadWords()
	log(string.format("словарь: %d слов, источник: %s", wordCount, st.source))
end)

selectTab("Main")

local function unload()
	alive = false
	Settings.AutoWin = false
	if genv.WordGameREZ_Unload == unload then genv.WordGameREZ_Unload = nil end
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function() ui.playClose(unload) end)
genv.WordGameREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
