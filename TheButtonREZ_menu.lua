-- TheButtonREZ menu v3: только интерфейс (GUI). Логики ESP здесь нет.
-- Работает в Roblox Studio и в исполнителях (Delta и др.): вставь целиком и запусти.
-- Фишки: автоподбор места для GUI (gethui/CoreGui/PlayerGui), адаптация под телефон (авто-масштаб, тач), свернуть в кружок,
-- свернуть в заголовок, закрыть, слайдеры, выбор цвета, RightShift.
-- Все изменения приходят в OnChanged(name, value), туда подключается твоя логика.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

---------------------------------------------------------------- Настройки
local PALETTE = {
	Color3.fromRGB(139, 92, 246),
	Color3.fromRGB(34, 211, 238),
	Color3.fromRGB(244, 114, 182),
	Color3.fromRGB(74, 222, 128),
	Color3.fromRGB(251, 146, 60),
	Color3.fromRGB(248, 250, 252),
}

local Settings = {
	ESP = false,
	Boxes = true,
	Tracers = false,
	Names = true,
	Health = false,
	Distance = false,
	Skeleton = false,
	Arrows = false,
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false, -- вкладка Player
	MaxDistance = 1000,
	Thickness = 2,
	MenuTransparency = 0,
	Colors = {
		Boxes = PALETTE[1],
		Tracers = PALETTE[2],
		Names = PALETTE[6],
	},
}

local win -- окно (создаётся ниже)
local espCleanup = function() end -- заполняется движком ESP внизу файла

local function OnChanged(name, value)
	if name == "MenuTransparency" and win then
		win.GroupTransparency = value / 100
	end
	-- сюда подключай свою логику:
	-- print(name, value)
end

---------------------------------------------------------------- Тема и помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"
local VERSION = "2.0"

local UI_CFG = {
	name = "TheButton", subtitle = "The Button  ·  ESP", guiName = "TheButtonREZ",
	acc = Color3.fromRGB(244, 63, 94), acc2 = Color3.fromRGB(251, 113, 133),
	icon = "gameimages/thebutton.png", bubbleText = "T", displayOrder = 999, winW = 580, winH = 400,
	colors = Settings.Colors, palette = PALETTE, onChanged = OnChanged,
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

---------------------------------------------------------------- Страница ESP
local espPage = newPage("ESP")
local miscPage = newPage("Misc")

local espTab = newTab("ESP", "ESP")
newTab("Misc", "Misc")

local espDot = new("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(1, -18, 0.5, -4), BackgroundColor3 = C.off, BorderSizePixel = 0 }, espTab)
corner(espDot, 4)

-- блок опций, который гаснет при выключенном ESP
local opts = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, espPage)
local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, opts)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local cover = new("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 0.55,
	Text = "", AutoButtonColor = false, ZIndex = 10,
}, opts)
corner(cover, 12)

local function setEspEnabled(v)
	cover.Visible = not v
	TweenService:Create(espDot, TI, { BackgroundColor3 = v and C.green or C.off }):Play()
end

-- главный тумблер (LayoutOrder меньше, чем у opts)
local master = newToggle(espPage, "Включить ESP", "Главный выключатель модуля", "ESP", setEspEnabled)
master.LayoutOrder = 0
master:FindFirstChildOfClass("UIStroke").Color = C.acc
gradient(master, Color3.fromRGB(44, 30, 80), C.card, 0)

section(list, "ЭЛЕМЕНТЫ")
newToggle(list, "Боксы", "Рамка вокруг игрока", "Boxes")
newToggle(list, "Трейсеры", "Линии к игрокам", "Tracers")
newToggle(list, "Ники", "Имя над головой", "Names")
newToggle(list, "Здоровье", "Полоска HP", "Health")
newToggle(list, "Дистанция", "Расстояние до игрока", "Distance")
newToggle(list, "Скелет", "Кости, суставы и голова", "Skeleton")
newToggle(list, "Стрелки", "Указатели на игроков за экраном", "Arrows")
section(list, "НАСТРОЙКИ")
newSlider(list, "Макс. дистанция", "MaxDistance", 100, 5000, " st")
newSlider(list, "Толщина линий", "Thickness", 1, 5, " px")

setEspEnabled(Settings.ESP)

---------------------------------------------------------------- Aim / Misc
section(miscPage, "ИНТЕРФЕЙС")
newSlider(miscPage, "Прозрачность меню", "MenuTransparency", 0, 60, "%")
local hint = label(miscPage, "RightShift — скрыть/показать меню.\nНа телефоне: кружок — открыть, – — свернуть.", 12, C.mut, false)
hint.Size = UDim2.new(1, 0, 0, 40)
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top
hint.LayoutOrder = nextOrder()

---------------------------------------------------------------- Player (скорость, прыжок, полёт, ноуклип)
local playerCleanup = function() end -- заполняется ниже
do
	local ok, err = pcall(function()
		local P = Settings
		local genv = (getgenv and getgenv()) or _G
		if typeof(genv["TheButtonREZ_PlayerUnload"]) == "function" then pcall(genv["TheButtonREZ_PlayerUnload"]) end
		genv["TheButtonREZ_PlayerUnload"] = nil

		local RunService = game:GetService("RunService")
		local weak = { __mode = "k" }
		local origWalk, origJump, origUse, origCollide = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
		local upHeld, downHeld = false, false
		local flyBV, flyBG, controls
		local pconns, flyBtns = {}, {}

		local function getChar()
			local ch = player.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			return ch, hum, hrp
		end

		-- вектор движения игрока в системе камеры: работает и с WASD, и с джойстиком на телефоне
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
				local ok2, v = pcall(function() return controls:GetMoveVector() end)
				if ok2 and typeof(v) == "Vector3" then return v end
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

		-- кнопки «Вверх» / «Вниз» для телефона (видны только пока включён Fly)
		if UserInputService.TouchEnabled then
			local function holdBtn(text, yOff, setter)
				local b = new("TextButton", { Size = UDim2.fromOffset(64, 44), AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -16, 0.5, yOff), Text = text, TextSize = 13, Font = Enum.Font.GothamBold,
					TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc, BackgroundTransparency = 0.25,
					AutoButtonColor = false, Visible = false, ZIndex = 40 }, gui)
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

		-- основной цикл: скорость, прыжок, полёт
		pconns[#pconns + 1] = RunService.Heartbeat:Connect(function()
			local ch, hum, hrp = getChar()
			if not hum then return end
			if P.Speed then
				if origWalk[hum] == nil then origWalk[hum] = hum.WalkSpeed end
				hum.WalkSpeed = P.SpeedValue
			end
			if P.Jump then
				if origJump[hum] == nil then origJump[hum], origUse[hum] = hum.JumpPower, hum.UseJumpPower end
				hum.UseJumpPower = true
				hum.JumpPower = P.JumpValue
			end
			if P.Fly and hrp and hum.Health > 0 then
				local cam = workspace.CurrentCamera
				if not cam then return end
				if not flyBV or flyBV.Parent ~= hrp then
					if flyBV then flyBV:Destroy() end
					if flyBG then flyBG:Destroy() end
					flyBV = new("BodyVelocity", { Name = "TheButtonREZ_FlyBV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
					flyBG = new("BodyGyro", { Name = "TheButtonREZ_FlyBG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, D = 500, CFrame = cam.CFrame }, hrp)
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
		end)

		-- ноуклип: перед каждым шагом физики отключаем столкновения частей персонажа
		pconns[#pconns + 1] = RunService.Stepped:Connect(function()
			if not P.Noclip then return end
			local ch = player.Character
			if not ch then return end
			for _, p in ipairs(ch:GetDescendants()) do
				if p:IsA("BasePart") then
					if origCollide[p] == nil then origCollide[p] = p.CanCollide end
					if p.CanCollide then p.CanCollide = false end
				end
			end
		end)

		playerCleanup = function()
			local wasSpeed, wasJump, wasFly, wasNoclip = P.Speed, P.Jump, P.Fly or flyBV ~= nil, P.Noclip
			P.Speed, P.Jump, P.Fly, P.Noclip = false, false, false, false
			upHeld, downHeld = false, false
			if wasSpeed then pcall(restoreSpeed) end
			if wasJump then pcall(restoreJump) end
			if wasFly then pcall(flyStop) end
			if wasNoclip then pcall(restoreCollide) end
			for _, b in ipairs(flyBtns) do pcall(function() b:Destroy() end) end
			for _, c in ipairs(pconns) do pcall(function() c:Disconnect() end) end
			pconns = {}
			if genv["TheButtonREZ_PlayerUnload"] == playerCleanup then genv["TheButtonREZ_PlayerUnload"] = nil end
		end
		genv["TheButtonREZ_PlayerUnload"] = playerCleanup

		-- остатки полёта от прошлой копии этого скрипта
		do
			local ch0, hum0 = getChar()
			if ch0 then
				local found = false
				for _, d in ipairs(ch0:GetDescendants()) do
					if d.Name == "TheButtonREZ_FlyBV" or d.Name == "TheButtonREZ_FlyBG" then found = true; d:Destroy() end
				end
				if found and hum0 then hum0.PlatformStand = false end
			end
		end
		local playerPage = newPage("Player")
		newTab("Player", "Player")
		section(playerPage, "БЕГ И ПРЫЖОК")
		newToggle(playerPage, "Скорость", "Быстрый бег по земле", "Speed", function(v)
			if not v then restoreSpeed() end
		end)
		newSlider(playerPage, "Скорость бега", "SpeedValue", 16, 200, "")
		newToggle(playerPage, "Прыжок", "Высокий прыжок", "Jump", function(v)
			if not v then restoreJump() end
		end)
		newSlider(playerPage, "Сила прыжка", "JumpValue", 50, 300, "")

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
		newSlider(playerPage, "Скорость полёта", "FlySpeed", 10, 250, "")
		newToggle(playerPage, "Noclip", "Проход сквозь стены", "Noclip", function(v)
			if not v then restoreCollide() end
		end)

		local hint = label(playerPage, "Fly: вперёд — туда, куда смотрит камера. Вверх и вниз: Space и Shift на ПК, кнопки справа на телефоне. "
			.. "Чтобы лететь сквозь стены, включи ещё и Noclip. Использование на свой риск.", 12, C.mut, false)
		hint.Size, hint.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
		hint.TextWrapped, hint.TextYAlignment, hint.LayoutOrder = true, Enum.TextYAlignment.Top, nextOrder()
	end)
	if not ok then warn("[TheButtonREZ] Player: " .. tostring(err)) end
end

selectTab("ESP")

---------------------------------------------------------------- Закрытие
closeBtn.MouseButton1Click:Connect(function()
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	espCleanup()
	playerCleanup()
	ui.playClose(function() gui:Destroy() end)
end)
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))

---------------------------------------------------------------- ESP (на Frame-ах: Drawing API не нужен, работает в любом исполнителе)
do
	local RunService = game:GetService("RunService")
	local TextService = game:GetService("TextService")
	local espLayer = new("Frame", { Name = "ESPLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, gui)
	local objs = {}
	local BLACK = Color3.new(0, 0, 0)
	local WHITE = Color3.new(1, 1, 1)
	local STEP = "TheButtonREZ_ESP"

	-- скелет: точки (часть, доля высоты части) и рёбра между ними
	local R15 = {
		names = { "neck", "pelvis", "lsh", "lel", "lwr", "lhd", "rsh", "rel", "rwr", "rhd", "lhip", "lkn", "lan", "lft", "rhip", "rkn", "ran", "rft" },
		pts = {
			neck = { "UpperTorso", 0.9 }, pelvis = { "LowerTorso", 0 },
			lsh = { "LeftUpperArm", 0.85 }, lel = { "LeftLowerArm", 0.85 }, lwr = { "LeftHand", 0.7 }, lhd = { "LeftHand", -0.6 },
			rsh = { "RightUpperArm", 0.85 }, rel = { "RightLowerArm", 0.85 }, rwr = { "RightHand", 0.7 }, rhd = { "RightHand", -0.6 },
			lhip = { "LeftUpperLeg", 0.85 }, lkn = { "LeftLowerLeg", 0.85 }, lan = { "LeftFoot", 0.7 }, lft = { "LeftFoot", -0.6 },
			rhip = { "RightUpperLeg", 0.85 }, rkn = { "RightLowerLeg", 0.85 }, ran = { "RightFoot", 0.7 }, rft = { "RightFoot", -0.6 },
		},
		edges = {
			{ "neck", "pelvis" }, { "neck", "lsh" }, { "lsh", "lel" }, { "lel", "lwr" }, { "lwr", "lhd" },
			{ "neck", "rsh" }, { "rsh", "rel" }, { "rel", "rwr" }, { "rwr", "rhd" },
			{ "pelvis", "lhip" }, { "lhip", "lkn" }, { "lkn", "lan" }, { "lan", "lft" },
			{ "pelvis", "rhip" }, { "rhip", "rkn" }, { "rkn", "ran" }, { "ran", "rft" },
		},
	}
	local R6 = {
		names = { "neck", "pelvis", "lsh", "lhd", "rsh", "rhd", "lhip", "lft", "rhip", "rft" },
		pts = {
			neck = { "Torso", 0.9 }, pelvis = { "Torso", -0.9 },
			lsh = { "Left Arm", 0.9 }, lhd = { "Left Arm", -0.9 }, rsh = { "Right Arm", 0.9 }, rhd = { "Right Arm", -0.9 },
			lhip = { "Left Leg", 0.9 }, lft = { "Left Leg", -0.9 }, rhip = { "Right Leg", 0.9 }, rft = { "Right Leg", -0.9 },
		},
		edges = {
			{ "neck", "pelvis" }, { "neck", "lsh" }, { "lsh", "lhd" }, { "neck", "rsh" }, { "rsh", "rhd" },
			{ "pelvis", "lhip" }, { "lhip", "lft" }, { "pelvis", "rhip" }, { "rhip", "rft" },
		},
	}
	local MAXB, MAXJ = 18, 18

	-- примитивы
	local function rect(z)
		return new("Frame", { BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z or 2, Visible = false }, espLayer)
	end
	local function lineFrame(z)
		local f = rect(z)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		corner(f, 3)
		return f
	end
	local function circle(size, z)
		local f = new("Frame", { BorderSizePixel = 0, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size), ZIndex = z or 3, Visible = false }, espLayer)
		corner(f, 999)
		return f
	end
	local function pill(size)
		local l = new("TextLabel", { BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Font = Enum.Font.GothamBold,
			TextSize = size, TextStrokeTransparency = 1, ZIndex = 4, Visible = false }, espLayer)
		corner(l, 5)
		return l
	end
	local function setPill(l, text, color, cx, y, tr)
		local sz = TextService:GetTextSize(text, l.TextSize, l.Font, Vector2.new(400, 50))
		l.Text, l.TextColor3 = text, color
		l.Size = UDim2.fromOffset(sz.X + 10, sz.Y + 2)
		l.Position = UDim2.fromOffset(cx - (sz.X + 10) / 2, y)
		l.TextTransparency = tr
		l.BackgroundTransparency = 0.45 + tr * 0.55
		l.Visible = true
	end
	local function setLine(f, ax, ay, bx, by, thick)
		local dx, dy = bx - ax, by - ay
		f.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
		f.Size = UDim2.fromOffset(math.max(1, thick), math.sqrt(dx * dx + dy * dy))
		f.Rotation = math.deg(math.atan2(dy, dx)) + 90
		f.Visible = true
	end

	local function makeObj(plr)
		local t = {}
		t.fill = rect(1)
		t.boxOut = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Visible = false }, espLayer)
		new("UIStroke", { Color = BLACK, Thickness = 3, Transparency = 0.25 }, t.boxOut)
		t.box = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Visible = false }, espLayer)
		new("UIStroke", { Color = WHITE, Thickness = 1 }, t.box)
		t.tracer = lineFrame(2)
		t.tdot = circle(6, 3)
		t.tdot.BackgroundTransparency = 0
		t.name = pill(13)
		t.dist = pill(11)
		t.hpBg = rect(2)
		corner(t.hpBg, 3)
		t.hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
		new("UIStroke", { Color = BLACK, Thickness = 1 }, t.hpBg)
		t.hp = rect(3)
		corner(t.hp, 3)
		t.hpText = pill(10)
		t.head = circle(10, 3)
		new("UIStroke", { Color = WHITE, Thickness = 1.5 }, t.head)
		t.bones, t.joints = {}, {}
		for i = 1, MAXB do t.bones[i] = lineFrame(2) end
		for i = 1, MAXJ do
			local j = circle(5, 3)
			j.BackgroundTransparency = 0
			t.joints[i] = j
		end
		t.arrow = { lineFrame(5), lineFrame(5) }
		t.arrowText = pill(11)
		objs[plr] = t
		return t
	end

	local function destroyObj(plr)
		local t = objs[plr]
		if not t then return end
		for _, o in pairs(t) do
			if typeof(o) == "table" then
				for _, x in pairs(o) do x:Destroy() end
			else
				o:Destroy()
			end
		end
		objs[plr] = nil
	end

	local function hide(t)
		for _, o in pairs(t) do
			if typeof(o) == "table" then
				for _, x in pairs(o) do x.Visible = false end
			else
				o.Visible = false
			end
		end
	end

	-- стрелка к игроку, когда он вышел за экран или за спиной
	local function drawArrow(t, cam, vp, hrp, dist, col, name)
		local rel = cam.CFrame:PointToObjectSpace(hrp.Position)
		local dir = Vector2.new(rel.X, -rel.Y)
		if dir.Magnitude < 1e-3 then dir = Vector2.new(0, 1) end
		dir = dir.Unit
		local mx, my = vp.X / 2 - 46, vp.Y / 2 - 46
		local sx = math.abs(dir.X) > 1e-4 and mx / math.abs(dir.X) or math.huge
		local sy = math.abs(dir.Y) > 1e-4 and my / math.abs(dir.Y) or math.huge
		local p = Vector2.new(vp.X / 2, vp.Y / 2) + dir * math.min(sx, sy)
		local perp = Vector2.new(-dir.Y, dir.X)
		local tip, base = p + dir * 12, p - dir * 6
		local l, r = base + perp * 10, base - perp * 10
		for i, e in ipairs({ l, r }) do
			t.arrow[i].BackgroundColor3 = col
			t.arrow[i].BackgroundTransparency = 0
			setLine(t.arrow[i], tip.X, tip.Y, e.X, e.Y, 3)
		end
		local tp = p - dir * 30
		setPill(t.arrowText, name .. "  " .. math.floor(dist), col, tp.X, tp.Y - 8, 0)
	end

	local function skelPoint(ch, cam, def)
		local part = ch:FindFirstChild(def[1])
		if not part or not part:IsA("BasePart") then return nil end
		local w = part.CFrame:PointToWorldSpace(Vector3.new(0, part.Size.Y / 2 * def[2], 0))
		local p = cam:WorldToViewportPoint(w)
		if p.Z <= 0 then return nil end
		return p
	end

	local function update(plr, t, cam)
		if not Settings.ESP then return hide(t) end
		local ch = plr.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum and hum.Health > 0) then return hide(t) end

		local myChar = player.Character
		local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local dist = myHrp and (myHrp.Position - hrp.Position).Magnitude or (cam.CFrame.Position - hrp.Position).Magnitude
		if dist > Settings.MaxDistance then return hide(t) end

		local vp = cam.ViewportSize
		local head = ch:FindFirstChild("Head")
		local feetOff = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + hrp.Size.Y / 2) or 3
		local topW = (head and head.Position or hrp.Position + Vector3.new(0, 1.5, 0)) + Vector3.new(0, (head and head.Size.Y / 2 or 0) + 0.25, 0)
		local botW = hrp.Position - Vector3.new(0, feetOff, 0)
		local pos = cam:WorldToViewportPoint(hrp.Position)
		local top = cam:WorldToViewportPoint(topW)
		local bot = cam:WorldToViewportPoint(botW)
		local front = pos.Z > 0 and top.Z > 0 and bot.Z > 0

		local h = math.max(math.abs(bot.Y - top.Y), 10)
		local w = h * 0.55
		local x, y = pos.X - w / 2, math.min(top.Y, bot.Y)
		local boxCol = Settings.Colors.Boxes
		local outside = (not front) or x + w < 0 or x > vp.X or y + h < 0 or y > vp.Y

		hide(t)
		if outside then
			if Settings.Arrows then
				drawArrow(t, cam, vp, hrp, dist, boxCol, plr.DisplayName)
			end
			return
		end

		local th = Settings.Thickness
		local fade = math.clamp((dist / Settings.MaxDistance - 0.6) / 0.4, 0, 1) * 0.7

		-- боксы (чистая рамка с чёрной обводкой + лёгкая заливка)
		if Settings.Boxes then
			local bx, by, bw, bh = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
			t.fill.Position, t.fill.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(bw, bh)
			t.fill.BackgroundColor3 = boxCol
			t.fill.BackgroundTransparency = 0.9 + fade * 0.1
			t.fill.Visible = true
			for _, f in ipairs({ t.box, t.boxOut }) do
				f.Position, f.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(bw, bh)
				f.Visible = true
			end
			local st = t.box:FindFirstChildOfClass("UIStroke")
			st.Color, st.Thickness, st.Transparency = boxCol, th, fade
			t.boxOut:FindFirstChildOfClass("UIStroke").Thickness = th + 2
		end

		-- трейсер
		if Settings.Tracers then
			local tc = Settings.Colors.Tracers
			t.tracer.BackgroundColor3, t.tracer.BackgroundTransparency = tc, fade
			setLine(t.tracer, vp.X / 2, vp.Y, pos.X, y + h, th)
			t.tdot.BackgroundColor3, t.tdot.BackgroundTransparency = tc, fade
			t.tdot.Position = UDim2.fromOffset(pos.X, y + h)
			t.tdot.Visible = true
		end

		-- ник
		if Settings.Names then
			setPill(t.name, plr.DisplayName, Settings.Colors.Names, pos.X, y - 20, fade)
		end

		-- здоровье
		if Settings.Health then
			local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			local bw = math.max(4, th + 2)
			local bx = x - bw - 4
			t.hpBg.Position, t.hpBg.Size = UDim2.fromOffset(bx, y), UDim2.fromOffset(bw, h)
			t.hp.Position = UDim2.fromOffset(bx, y + h * (1 - ratio))
			t.hp.Size = UDim2.fromOffset(bw, h * ratio)
			local col = ratio > 0.5 and C.green:Lerp(Color3.fromRGB(250, 204, 21), (1 - ratio) * 2)
				or Color3.fromRGB(250, 204, 21):Lerp(C.red, (0.5 - ratio) * 2)
			t.hp.BackgroundColor3 = col
			t.hpBg.Visible, t.hp.Visible = true, true
			if ratio < 1 then
				setPill(t.hpText, tostring(math.floor(hum.Health)), col, bx - 12, y + h * (1 - ratio) - 7, 0)
			end
		end

		-- дистанция
		if Settings.Distance then
			setPill(t.dist, math.floor(dist) .. " st", Color3.fromRGB(210, 210, 235), pos.X, y + h + 3, fade)
		end

		-- скелет + кольцо на голове
		if Settings.Skeleton then
			local rig = hum.RigType == Enum.HumanoidRigType.R15 and R15 or R6
			local pts = {}
			for _, n in ipairs(rig.names) do pts[n] = skelPoint(ch, cam, rig.pts[n]) end
			local skCol = boxCol:Lerp(WHITE, 0.5)
			local lw = math.max(1, th - 0.5)
			for i, e in ipairs(rig.edges) do
				local pa, pb = pts[e[1]], pts[e[2]]
				if pa and pb then
					local l = t.bones[i]
					l.BackgroundColor3, l.BackgroundTransparency = skCol, fade
					setLine(l, pa.X, pa.Y, pb.X, pb.Y, lw)
				end
			end
			for i, n in ipairs(rig.names) do
				local p = pts[n]
				if p then
					local j = t.joints[i]
					local d = lw + 3
					j.Size, j.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(p.X, p.Y)
					j.BackgroundColor3, j.BackgroundTransparency = WHITE, fade
					j.Visible = true
				end
			end
			if head then
				local hp = cam:WorldToViewportPoint(head.Position)
				local hpTop = cam:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2, 0))
				if hp.Z > 0 and hpTop.Z > 0 then
					local d = math.max(6, math.abs(hpTop.Y - hp.Y) * 2)
					t.head.Size, t.head.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(hp.X, hp.Y)
					local st = t.head:FindFirstChildOfClass("UIStroke")
					st.Color, st.Thickness, st.Transparency = skCol, math.max(1, lw), fade
					t.head.Visible = true
					-- линия шеи от низа головы к шее
					local neck = pts.neck
					if neck then
						local l = t.bones[MAXB]
						l.BackgroundColor3, l.BackgroundTransparency = skCol, fade
						setLine(l, hp.X, hp.Y + d / 2, neck.X, neck.Y, lw)
					end
				end
			end
		end
	end

	-- обновляем ПОСЛЕ камеры, чтобы ESP не отставал и не дрожал
	pcall(function() RunService:UnbindFromRenderStep(STEP) end)
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local cam = workspace.CurrentCamera
		if not cam then return end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local t = objs[plr] or makeObj(plr)
				local ok = pcall(update, plr, t, cam)
				if not ok then hide(t) end
			end
		end
	end)

	track(Players.PlayerRemoving:Connect(destroyObj))

	espCleanup = function()
		pcall(function() RunService:UnbindFromRenderStep(STEP) end)
		for plr in pairs(objs) do destroyObj(plr) end
		espLayer:Destroy()
	end
end

-- Плавное появление
TweenService:Create(win, TweenInfo.new(0.4), { GroupTransparency = Settings.MenuTransparency / 100 }):Play()
