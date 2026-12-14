-- ============================================================
-- BabftREZ — Build A Boat For Treasure
-- Auto Farm / Quests / Auto Build (копирование баз) / Player
-- Телефон + ПК. Запускать из HubREZ или напрямую в исполнителе.
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

local cfg = { AutoFarm = false, ClaimChest = true }

-- повторный запуск: полностью выгружаем старую копию (иначе её автофарм продолжит работать)
local genv0 = (getgenv and getgenv()) or _G
if typeof(genv0["BabftREZ_Unload"]) == "function" then pcall(genv0["BabftREZ_Unload"]) end
genv0["BabftREZ_Unload"] = nil

---------------------------------------------------------------- Тема и помощники
local conns, cleanups = {}, {}
local function track(cn) conns[#conns + 1] = cn return cn end
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"
local VERSION = "2.0"

local UI_CFG = {
	name = "Babft", subtitle = "Build A Boat For Treasure", guiName = "BabftREZ",
	acc = Color3.fromRGB(56, 189, 248), acc2 = Color3.fromRGB(125, 211, 252),
	icon = "gameimages/babft.png", bubbleText = "B", displayOrder = 999, winW = 580, winH = 400,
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

---------------------------------------------------------------- Пути игры и персонаж
local blockData, blocksFolder, OtherData, Stages, ChestTrigger, ClaimRemote, StartQuest
local function refreshPaths()
	blockData = player:FindFirstChild("Data")
	blocksFolder = workspace:FindFirstChild("Blocks")
	OtherData = player:FindFirstChild("OtherData")
	local bs = workspace:FindFirstChild("BoatStages")
	Stages = bs and bs:FindFirstChild("NormalStages")
	local te = Stages and Stages:FindFirstChild("TheEnd")
	local gc = te and te:FindFirstChild("GoldenChest")
	ChestTrigger = gc and gc:FindFirstChild("Trigger")
	ClaimRemote = workspace:FindFirstChild("ClaimRiverResultsGold")
	StartQuest = workspace:FindFirstChild("QuestMakerEvent")
	return (blockData and blocksFolder and OtherData and Stages and ChestTrigger and ClaimRemote and StartQuest) and true or false
end
local function needGame()
	if refreshPaths() then return true end
	notify("Ты не в BABFT или игра изменилась", C.red)
	return false
end

local character, humanoid, HRP
local function bindChar(c)
	character = c
	humanoid = c and c:FindFirstChildOfClass("Humanoid")
	HRP = c and c:FindFirstChild("HumanoidRootPart")
end
bindChar(player.Character)

---------------------------------------------------------------- AUTO FARM (улучшенная версия)
-- Параметры зафиксированы (самые быстрые из проверенных): игрок только включает/выключает фарм
-- и решает, забирать ли сундук. Один главный цикл: не бывает двух фармов сразу и «зависшего» состояния.
-- Каждый этап с таймаутом: при зависании — повтор, затем сброс персонажа и новый круг.
-- Все пути (этапы, сундук, награда) ищутся заново на каждом шаге, поэтому смена карты их не ломает.
local FARM = { StartStage = 2, ChestStage = 5, ChestDelay = 1, StageTimeout = 3 }
local setStatus = function() end
local setStats = function() end
local farmId = 0
local Heartbeat = RunService.Heartbeat

local function isAlive(hum) return hum ~= nil and hum.Parent ~= nil and hum.Health > 0 end
local function active(id) return cfg.AutoFarm and farmId == id end

---------------------------------------------------------------- Счётчик золота и таймер
local session = { gained = 0, last = nil, startT = 0, endT = 0, running = false }
local goldObj, goldTry = nil, 0

local function findGoldObj()
	local best
	local function check(o)
		if o:IsA("IntValue") or o:IsA("NumberValue") then
			local n = string.lower(o.Name)
			if n == "gold" then return o end
			if not best and string.find(n, "gold", 1, true) then best = o end
		end
	end
	for _, o in ipairs(player:GetChildren()) do
		local r = check(o)
		if r then return r end
	end
	for _, name in ipairs({ "Data", "leaderstats", "OtherData" }) do
		local root = player:FindFirstChild(name)
		if root then
			for _, o in ipairs(root:GetDescendants()) do
				local r = check(o)
				if r then return r end
			end
		end
	end
	return best
end

local function readGold()
	if not (goldObj and goldObj.Parent) then
		if os.clock() - goldTry < 3 then return nil end
		goldTry = os.clock()
		goldObj = findGoldObj()
	end
	return goldObj and goldObj.Value or nil
end

local function fmtTime(sec)
	sec = math.floor(sec)
	local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

local function statsText()
	local t = (session.running and os.clock() or session.endT) - session.startT
	if t < 0 then t = 0 end
	local gold = goldObj and ("+" .. session.gained) or "счётчик не найден"
	local rate = (goldObj and t >= 30) and ("  ·  ~" .. math.floor(session.gained / t * 3600) .. "/час") or ""
	return "Золото: " .. gold .. "  ·  Время: " .. fmtTime(t) .. rate
end

---------------------------------------------------------------- Пути (всегда свежие)
local function farmRefs()
	refreshPaths()
	return Stages ~= nil and OtherData ~= nil
end

local chestCache
local function findChestTrigger()
	refreshPaths()
	if ChestTrigger and ChestTrigger.Parent then return ChestTrigger end
	if chestCache and chestCache.Parent then return chestCache end
	local bs = workspace:FindFirstChild("BoatStages")
	if bs then
		for _, o in ipairs(bs:GetDescendants()) do
			if o.Name == "GoldenChest" then
				local tr = o:FindFirstChild("Trigger")
				if tr and tr:IsA("BasePart") then chestCache = tr return tr end
			end
		end
	end
end

local function fireClaim()
	pcall(function()
		local r = workspace:FindFirstChild("ClaimRiverResultsGold")
		if r then r:FireServer() end
	end)
end

local function zeroVelocity(char)
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

-- ждёт живого персонажа (после респавна)
local function waitCharacter(id)
	while active(id) do
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if c and c.Parent and h and r and h.Health > 0 then return c, h end
		Heartbeat:Wait()
	end
end

-- надёжный сброс: Health = 0 + BreakJoints, с проверкой и повтором
local function resetCharacter(char, hum)
	for _ = 1, 4 do
		if not isAlive(hum) then return true end
		hum.Health = 0
		pcall(function() char:BreakJoints() end)
		local t0 = os.clock()
		while os.clock() - t0 < 1.5 do
			if not isAlive(hum) then return true end
			Heartbeat:Wait()
		end
	end
	return not isAlive(hum)
end

-- проход одного этапа. Возвращает: "ok" | "missing" | "timeout" | "dead" | "stopped"
local function collectStage(n, id, char, hum)
	farmRefs()
	local stage = Stages and Stages:FindFirstChild("CaveStage" .. n)
	local collect = stage and stage:FindFirstChild("DarknessPart")
	if not collect then return "missing" end
	local data = OtherData and OtherData:FindFirstChild("Stage" .. (n - 1))
	local t0 = os.clock()
	while true do
		Heartbeat:Wait()
		if not active(id) then return "stopped" end
		if not isAlive(hum) or not char.Parent then return "dead" end
		char:PivotTo(collect.CFrame * CFrame.new(0, 0, -20))
		zeroVelocity(char)
		data = data or (OtherData and OtherData:FindFirstChild("Stage" .. (n - 1)))
		local t = os.clock() - t0
		if data then
			if data.Value ~= "" then return "ok" end
		elseif t > 0.5 then
			return "ok" -- значения этапа нет в игре: не зависаем, идём дальше
		end
		if t > FARM.StageTimeout then return "timeout" end
	end
end

-- забор сундука: триггер каждый кадр ищется заново (после смены карты старый объект пропадает)
local chestBusy = false
local function touchChest(id, char, hum)
	local t0, frames = os.clock(), 0
	pcall(function()
		repeat
			local trig = findChestTrigger()
			if trig and char.Parent then
				local old = trig.CFrame
				trig.CFrame = char:GetPivot()
				local root = char:FindFirstChild("HumanoidRootPart")
				if root and firetouchinterest then
					pcall(firetouchinterest, root, trig, 0)
					Heartbeat:Wait()
					pcall(firetouchinterest, root, trig, 1)
				else
					Heartbeat:Wait()
				end
				pcall(function() trig.CFrame = old end)
			else
				Heartbeat:Wait()
			end
			frames += 1
			local od = player:FindFirstChild("OtherData")
			local e = od and od:FindFirstChild("End")
			if frames >= 6 and e and e.Value ~= "" then break end
		until not isAlive(hum) or not active(id) or os.clock() - t0 > 5
	end)
end

-- один круг. Возвращает true, если персонажа нужно сбросить (круг пройден или завис)
local function runCycle(id, char, hum)
	if not farmRefs() then
		setStatus("Жду загрузки игры…")
		task.wait(1)
		return false
	end
	chestBusy = false
	local stuck, n = 0, FARM.StartStage
	while n <= 10 do
		if not active(id) or not isAlive(hum) then return false end
		setStatus("Этап " .. n .. " / 10")
		local res = collectStage(n, id, char, hum)
		if res == "stopped" or res == "dead" then return false end
		if res == "timeout" then
			stuck += 1
			if stuck >= 3 then
				setStatus("Этап завис — перезапуск круга")
				return true
			end
			setStatus("Этап " .. n .. " завис, повтор " .. stuck)
		else
			stuck = 0
			if n ~= FARM.ChestStage then
				fireClaim()
			elseif cfg.ClaimChest then
				chestBusy = true
				task.spawn(function()
					task.wait(FARM.ChestDelay)
					if active(id) and isAlive(hum) then touchChest(id, char, hum) end
					chestBusy = false
				end)
			end
			n += 1
		end
	end
	-- круг пройден: дожидаемся сундука, удерживая персонажа на месте (чтобы не упал в воду)
	local hold, t0 = char:GetPivot(), os.clock()
	while chestBusy and active(id) and isAlive(hum) and os.clock() - t0 < 6 do
		Heartbeat:Wait()
		char:PivotTo(hold)
		zeroVelocity(char)
	end
	return true
end

local function farmLoop(id)
	while active(id) do
		local ok, err = pcall(function()
			local char, hum = waitCharacter(id)
			if not char then return end
			local needReset = runCycle(id, char, hum)
			if needReset and active(id) and isAlive(hum) then
				setStatus("Сброс персонажа…")
				resetCharacter(char, hum)
			end
			if active(id) then setStatus("Ждём респавн…") end
		end)
		if not ok then
			warn("[BabftREZ] AutoFarm: " .. tostring(err))
			setStatus("Ошибка, перезапуск…")
			task.wait(1)
		end
	end
end

local function setAutoFarm(v)
	cfg.AutoFarm = v
	farmId += 1
	if v then
		session.gained, session.last = 0, readGold()
		session.startT, session.running = os.clock(), true
		setStatus("Запуск…")
		if not refreshPaths() then notify("Ты не в BABFT или игра изменилась", C.red) end
		task.spawn(farmLoop, farmId)
	else
		if session.running then session.running, session.endT = false, os.clock() end
		setStatus("Выключен")
	end
	setStats(statsText())
end
cleanups[#cleanups + 1] = function()
	cfg.AutoFarm = false
	farmId += 1
	session.running = false
end

---------------------------------------------------------------- QUESTS
local function GetZone() return workspace[player.TeamColor.Name .. "Zone"] end
local function GetQuest() return GetZone():WaitForChild("Quest") end

local function Place(Name, Pos)
	local BTool = player.Backpack:FindFirstChild("BuildingTool") or player.Character:FindFirstChild("BuildingTool")
	if not BTool then return end
	if BTool.Parent ~= player.Character then BTool.Parent = player.Character end
	task.spawn(function()
		BTool.RF:InvokeServer(Name, player.Data[Name].Value, nil, nil, false, Pos, false)
	end)
end

local Quests = {
	function()
		local Quest = GetQuest()
		Quest:WaitForChild("Cloud"):WaitForChild("Part1").CFrame = player.Character:GetPivot()
	end,
	function()
		local Quest = GetQuest()
		local Target = Quest:WaitForChild("Target")
		local Done = false
		repeat
			for _, Part in Target:GetChildren() do
				if Part.Name == "Part" and Part:FindFirstChildOfClass("Script") then
					Done = true
					Part.CFrame = player.Character:GetPivot()
					break
				end
			end
			task.wait()
		until Done
	end,
	function()
		local Quest = GetQuest()
		local Ramp = Quest:WaitForChild("Ramp")
		local Done = false
		repeat
			for _, Part in Ramp:GetChildren() do
				if Part.Name == "Part" and Part:FindFirstChildOfClass("TouchTransmitter") then
					Done = true
					Part.CFrame = player.Character:GetPivot()
					break
				end
			end
			task.wait()
		until Done
	end,
	function()
		local Quest = GetQuest()
		local Zone = GetZone()
		repeat
			task.wait()
			if not Quest then break end
			local Butter = Quest:FindFirstChild("Butter")
			if not Butter then continue end
			local Part = Butter:FindFirstChild("PPart")
			if not Part then continue end
			local Click = Part:FindFirstChildOfClass("ClickDetector")
			if not Click then continue end
			fireclickdetector(Click)
		until not Zone:FindFirstChild("Quest")
	end,
	function() end,
	function()
		local Zone = GetZone()
		local Quest = GetQuest()
		local MBox = Quest:WaitForChild("MBox")
		if not MBox then return end
		local PPart = MBox:WaitForChild("PPart")
		if not PPart then return end
		Place("Seat", PPart.CFrame * CFrame.new(2, 0, 0))
		local Finished = false
		blocksFolder[player.Name].ChildAdded:Once(function(SeatModel)
			local Char = player.Character
			local Hum = Char.Humanoid
			SeatModel:WaitForChild("Seat"):Sit(Hum)
			repeat task.wait() until Hum.Sit
			Zone.VoteLaunchRE:FireServer()
			task.wait(.5)
			Char:PivotTo(ChestTrigger.CFrame * CFrame.new(0, 0, 0))
			task.wait(5)
			Finished = true
		end)
		repeat task.wait() until Finished
	end,
	function() end,
	function() end,
	function()
		local Collect = Stages.CaveStage1.DarknessPart
		local StageData = OtherData.Stage0
		local Char = player.Character
		if not Char then return end
		local Hum = Char:FindFirstChildOfClass("Humanoid")
		if not Hum then return end
		repeat
			task.wait()
			if not Char then continue end
			Char:PivotTo(Collect.CFrame * CFrame.new(0, -60, -10))
			zeroVelocity(Char)
		until StageData.Value ~= "" or not Char or not Hum or Hum.Health <= 0
		player.Character:PivotTo(ChestTrigger.CFrame)
	end,
}

local Questing = false
local function completeQuests()
	local Zone = GetZone()
	if Zone:FindFirstChild("Quest") then
		StartQuest:FireServer(0)
		repeat task.wait() until not Zone:FindFirstChild("Quest")
		task.wait(1)
	end
	for Num, Callback in pairs(Quests) do
		if Num == 7 then Num = 8 end
		if OtherData:FindFirstChild("Q" .. Num) or Num == 5 or Num == 8 then continue end
		StartQuest:FireServer(Num)
		Callback()
		local Z = GetZone()
		repeat task.wait() until not Z:FindFirstChild("Quest")
		task.wait(1)
	end
end

---------------------------------------------------------------- BUILDING: копирование баз
local usedList = {}
local ignoreAnchored = true
local clipboard, selectedBase = nil, nil
local pastePercent = 0
local pasting = false

local function getBlockID(name)
	return blockData:FindFirstChild(name) and blockData:FindFirstChild(name).Value or 9
end

local function setTransparency(transparencyWanted, block)
	if not block then return end
	if block.PPart.Transparency == transparencyWanted then return end
	local calls = transparencyWanted / 0.25
	local tool = character:FindFirstChild("PropertiesTool") or player.Backpack:FindFirstChild("PropertiesTool")
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	local args = { "Transparency", { block } }
	task.spawn(function()
		for i = 1, calls do tool.SetPropertieRF:InvokeServer(unpack(args)) end
	end)
end

local function rescaleBlock(block, newPos, newSize)
	if not block then return end
	local tool = character:FindFirstChild("ScalingTool") or player.Backpack:FindFirstChild("ScalingTool")
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	task.spawn(function() tool.RF:InvokeServer(block, newSize, newPos) end)
end

local function getPlayerZone(p)
	local teamColor = p.TeamColor
	for _, v in pairs(workspace:GetChildren()) do
		if v:FindFirstChild("TeamColor") and v.TeamColor.Value == teamColor then return v end
	end
end

local function placeBlock(name, pos, relativeTo, Anchored)
	local tool = character:FindFirstChild("BuildingTool") or player.Backpack:FindFirstChild("BuildingTool")
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	if not relativeTo then relativeTo = getPlayerZone(player) end
	local args = { name, getBlockID(name), relativeTo,
		relativeTo and relativeTo.CFrame:ToObjectSpace(pos) or CFrame.new(),
		ignoreAnchored and true or Anchored, pos, false }
	task.spawn(function() tool.RF:InvokeServer(unpack(args)) end)
end

local function paintBlock(block, color)
	if not block or not block:FindFirstChild("PPart") then return end
	if block.PPart.Color == color then return end
	local tool = character:FindFirstChild("PaintingTool") or player.Backpack:FindFirstChild("PaintingTool")
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	task.spawn(function() tool.RF:InvokeServer({ { block, color } }) end)
end

local function getJoint(model)
	for _, v in pairs(model.PPart:GetChildren()) do
		if v:IsA("Snap") or v:IsA("Weld") then
			if v.Part1 and not (v.Part1.Parent == model) then return v.Part1 end
		end
	end
	return getPlayerZone(player)
end

local function getNewBlockPos(hisBase, block, myBase)
	if not block or not block:FindFirstChild("PPart") then return CFrame.new() end
	if not hisBase or not myBase then return block.PPart.CFrame end
	return myBase.CFrame * hisBase.CFrame:ToObjectSpace(block.PPart.CFrame)
end

local function copyBuild(blocks)
	usedList = {} -- сброс счётчика блоков перед каждым копированием
	local t = {}
	local myBase = getPlayerZone(player)
	local hisBase = getPlayerZone(Players:FindFirstChild(blocks.Name))
	for _, block in ipairs(blocks:GetChildren()) do
		if block:FindFirstChild("PPart") then
			if not (getBlockID(block.Name) == 0 or (usedList[block.Name] or 0) > getBlockID(block.Name)) then
				local relative = getJoint(block)
				relative = relative == hisBase and myBase or relative
				usedList[block.Name] = (usedList[block.Name] or 0) + 1
				table.insert(t, {
					Name = block.Name,
					Pos = getNewBlockPos(hisBase, block, myBase),
					Relative = getPlayerZone(player),
					Transparency = block.PPart.Transparency,
					Anchored = block.PPart.Anchored,
					Size = block.PPart.Size,
					Color = block.PPart.Color,
				})
			end
		end
	end
	return t
end

local function getBlock(expected, createdList)
	local best, bestDist = nil, math.huge
	for _, b in ipairs(createdList) do
		if b and b:FindFirstChild("PPart") and b.Name == expected.Name then
			local dist = (b.PPart.Position - expected.Pos.Position).Magnitude
			if dist < bestDist then bestDist = dist; best = b end
		end
	end
	return best
end

local function getPlayerBase()
	for _, child in pairs(blocksFolder:GetChildren()) do
		if child.Name == player.Name then return child end
	end
end

local function pasteBuild(t, folder)
	pastePercent = 0
	local c
	local tCount = math.max(#t, 1)
	local lastPlaced = tick()
	c = folder.ChildAdded:Connect(function() lastPlaced = tick() end)
	for i, v in ipairs(t) do
		placeBlock(v.Name, v.Pos, v.Relative, v.Anchored)
		pastePercent += 50 / tCount
		if i % 20 == 0 then task.wait(0.05) end
	end
	repeat task.wait(0.1) until tick() - lastPlaced > 5
	local playerBaseList = folder:GetChildren()
	for i, v in ipairs(t) do
		local b = getBlock(v, playerBaseList)
		rescaleBlock(b, v.Pos, v.Size)
		paintBlock(b, v.Color)
		setTransparency(v.Transparency, b)
		if i % 20 == 0 then task.wait(0.05) end
		pastePercent += 50 / tCount
	end
	c:Disconnect()
	pastePercent = 0
end

local function playerOptions()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		out[#out + 1] = { label = p.DisplayName .. "  (@" .. p.Name .. ")", value = p.Name }
	end
	return out
end

---------------------------------------------------------------- Персонаж и Anti-AFK
track(player.CharacterAdded:Connect(function(c)
	c:WaitForChild("Humanoid")
	c:WaitForChild("HumanoidRootPart")
	bindChar(c)
end))

-- Anti-AFK всегда включён: фарм не кикает за бездействие
track(player.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end))

---------------------------------------------------------------- Вкладки
-- Auto Farm
local farmPage = Tab("Auto Farm")
Section(farmPage, "АВТОФАРМ ЗОЛОТА")
setStatus = Status(farmPage, "Выключен")
setStats = Status(farmPage, statsText())
Toggle(farmPage, "Auto Farm", "Проходит этапы и забирает золото", false, setAutoFarm)
Toggle(farmPage, "Claim Chest", "Забирать сундук в конце", true, function(v) cfg.ClaimChest = v end)
task.spawn(function()
	while gui.Parent do
		if session.running then
			local g = readGold()
			if g then
				if session.last and g > session.last then session.gained += g - session.last end
				session.last = g
			end
		end
		pcall(setStats, statsText())
		task.wait(0.25)
	end
end)

-- Quests
local questPage = Tab("Quests")
Section(questPage, "КВЕСТЫ")
Button(questPage, "Complete Quests", "Выполняет все доступные квесты", "Start", function(b)
	if Questing then return end
	if not needGame() then return end
	Questing = true
	b.Text = "Running…"
	task.spawn(function()
		local ok = pcall(completeQuests)
		Questing = false
		b.Text = "Start"
		notify(ok and "Квесты выполнены" or "Ошибка при выполнении квестов", ok and C.green or C.red)
	end)
end)

-- Building
local buildPage = Tab("Auto Build")
Section(buildPage, "AUTO BUILD — КОПИРОВАНИЕ БАЗ")
Dropdown(buildPage, "Выбрать игрока", playerOptions, function(name)
	selectedBase = nil
	refreshPaths()
	if blocksFolder then
		for _, folder in ipairs(blocksFolder:GetChildren()) do
			if folder.Name == name then selectedBase = folder end
		end
	end
	if not selectedBase then notify("У игрока нет базы", C.gold) end
end)
Button(buildPage, "Copy Base", "Скопировать базу выбранного игрока", "Copy", function()
	if not needGame() then return end
	if not selectedBase then notify("Сначала выбери игрока", C.gold) return end
	local ok, res = pcall(copyBuild, selectedBase)
	if ok then
		clipboard = res
		notify("Скопировано блоков: " .. #res, C.green)
	else
		notify("Ошибка копирования", C.red)
	end
end)
Button(buildPage, "Paste Base", "Построить скопированную базу у себя", "Paste", function()
	if not needGame() then return end
	if not clipboard then notify("Сначала скопируй базу", C.gold) return end
	if pasting then notify("Уже строится…", C.gold) return end
	pasting = true
	task.spawn(function()
		local ok = pcall(function() pasteBuild(clipboard, getPlayerBase()) end)
		pasting = false
		pastePercent = 0
		notify(ok and "База построена" or "Ошибка постройки", ok and C.green or C.red)
	end)
end)
local setProgress = Progress(buildPage, "Auto Build Progress")
task.spawn(function()
	while gui.Parent do
		setProgress(pastePercent)
		task.wait(0.2)
	end
end)
Section(buildPage, "AUTO BUILD SETTINGS")
Button(buildPage, "Place Wood Block", "Поставить деревянный блок под собой", "Place", function()
	if not needGame() then return end
	pcall(placeBlock, "WoodBlock", HRP.CFrame, nil, true)
end)
local rescaleClick = false
Toggle(buildPage, "Rescale Block (click)", "Клик по блоку — размер 4×4×4", false, function(v) rescaleClick = v end)
do
	local mouse = player:GetMouse()
	track(mouse.Button1Down:Connect(function()
		if rescaleClick and mouse.Target then
			pcall(rescaleBlock, mouse.Target.Parent, mouse.Target.CFrame, Vector3.new(4, 4, 4))
		end
	end))
end
Toggle(buildPage, "Ignore Anchored State", "Не учитывать закрепление блоков", true, function(v) ignoreAnchored = v end)

---------------------------------------------------------------- Player (скорость, прыжок, полёт, ноуклип)
do
	local ok, err = pcall(function()
		local P = { Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false }
		local playerCleanup
		local genv = (getgenv and getgenv()) or _G
		if typeof(genv["BabftREZ_PlayerUnload"]) == "function" then pcall(genv["BabftREZ_PlayerUnload"]) end
		genv["BabftREZ_PlayerUnload"] = nil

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
					flyBV = new("BodyVelocity", { Name = "BabftREZ_FlyBV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
					flyBG = new("BodyGyro", { Name = "BabftREZ_FlyBG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, D = 500, CFrame = cam.CFrame }, hrp)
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
			if genv["BabftREZ_PlayerUnload"] == playerCleanup then genv["BabftREZ_PlayerUnload"] = nil end
		end
		genv["BabftREZ_PlayerUnload"] = playerCleanup

		-- остатки полёта от прошлой копии этого скрипта
		do
			local ch0, hum0 = getChar()
			if ch0 then
				local found = false
				for _, d in ipairs(ch0:GetDescendants()) do
					if d.Name == "BabftREZ_FlyBV" or d.Name == "BabftREZ_FlyBG" then found = true; d:Destroy() end
				end
				if found and hum0 then hum0.PlatformStand = false end
			end
		end
		local playerPage = Tab("Player")
		Section(playerPage, "БЕГ И ПРЫЖОК")
		Toggle(playerPage, "Скорость", "Быстрый бег по земле", false, function(v)
			P.Speed = v
			if not v then restoreSpeed() end
		end)
		Slider(playerPage, "Скорость бега", 16, 200, P.SpeedValue, "", function(v) P.SpeedValue = v end)
		Toggle(playerPage, "Прыжок", "Высокий прыжок", false, function(v)
			P.Jump = v
			if not v then restoreJump() end
		end)
		Slider(playerPage, "Сила прыжка", 50, 300, P.JumpValue, "", function(v) P.JumpValue = v end)

		Section(playerPage, "ПОЛЁТ И СТЕНЫ")
		Toggle(playerPage, "Fly", "Полёт в сторону камеры", false, function(v)
			P.Fly = v
			if v then
				task.spawn(findControls)
				showFlyBtns(true)
			else
				upHeld, downHeld = false, false
				showFlyBtns(false)
				flyStop()
			end
		end)
		Slider(playerPage, "Скорость полёта", 10, 250, P.FlySpeed, "", function(v) P.FlySpeed = v end)
		Toggle(playerPage, "Noclip", "Проход сквозь стены", false, function(v)
			P.Noclip = v
			if not v then restoreCollide() end
		end)

		local hint = label(playerPage, "Fly: вперёд — туда, куда смотрит камера. Вверх и вниз: Space и Shift на ПК, кнопки справа на телефоне. "
			.. "Чтобы лететь сквозь стены, включи ещё и Noclip. Не включай Fly во время Auto Farm. Использование на свой риск.", 12, C.mut, false)
		hint.Size, hint.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
		hint.TextWrapped, hint.TextYAlignment, hint.LayoutOrder = true, Enum.TextYAlignment.Top, nextOrder()
		cleanups[#cleanups + 1] = function() playerCleanup() end
	end)
	if not ok then
		warn("[BabftREZ] Player: " .. tostring(err))
		pcall(notify, "Player: ошибка, см. консоль", C.red)
	end
end

selectTab("Auto Farm")

---------------------------------------------------------------- Закрытие
local function unloadAll()
	for _, f in ipairs(cleanups) do pcall(f) end
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
genv0["BabftREZ_Unload"] = unloadAll
closeBtn.MouseButton1Click:Connect(function()
	genv0["BabftREZ_Unload"] = nil
	for _, f in ipairs(cleanups) do pcall(f) end
	ui.playClose(function()
		for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
		pcall(function() gui:Destroy() end)
	end)
end)
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
