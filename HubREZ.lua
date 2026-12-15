-- ============================================================
-- HubREZ — хаб скриптов (Games / Favorites / Execute / About)
-- Запускать в исполнителе (Delta и др.). Телефон + ПК.
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

-- если хаб уже запущен, сначала полностью выгружаем старую копию (иначе её циклы, например Fly, продолжат работать)
local genv = (getgenv and getgenv()) or _G
if typeof(genv.HubREZ_Unload) == "function" then pcall(genv.HubREZ_Unload) end
genv.HubREZ_Unload = nil

---------------------------------------------------------------- НАСТРОЙКИ ХАБА
-- 1) Залей скрипты на GitHub и впиши СВОЙ ник и репозиторий:
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"

-- 2) (по желанию) ссылка на файл со списком игр, чтобы добавлять игры без правки хаба.
--    Файл должен возвращать такую же таблицу, как GAMES ниже: return { {...}, {...} }
local GAMES_LIST_URL = GITHUB_RAW .. "games.lua"  -- список игр лежит в репозитории

-- 3) Запасной список игр (копия games.lua). Основной список хаб берёт из games.lua в репозитории.
local GAMES = {
	{
		name = "The Button",
		sub = "TheButtonREZ  ·  ESP",
		file = "TheButtonREZ_menu.lua",
		icon = "gameimages/thebutton.png",
		guiName = "TheButtonREZ",
		status = "ok", -- "ok" = работает, "updating" = временно обновляется
		placeId = 107828406309109,
		about = "TheButtonREZ — меню для игры The Button.\n\nЧто умеет:\n• ESP: боксы, трейсеры, ники, здоровье, дистанция, скелет\n• Стрелки-указатели на игроков за экраном\n• Настройка цветов, толщины линий и дальности\n• Player: скорость, прыжок, Fly, Noclip\n• Работает на телефоне и ПК, сворачивается в кружок\n\nМеню открывается после нажатия Execute.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Build A Boat For Treasure",
		sub = "BabftREZ  ·  Auto Farm",
		file = "BabftREZ.lua",
		icon = "gameimages/babft.png",
		guiName = "BabftREZ",
		status = "ok",
		placeId = 537413528,
		about = "BabftREZ — меню для Build A Boat For Treasure.\n\nЧто умеет:\n• Auto Farm: проходит этапы, забирает золото и сундук, сам сбрасывает персонажа и начинает новый круг\n• Счётчик золота и таймер: сколько намайнено за время работы фарма\n• Защита от зависаний и смены карты\n• Quests: выполняет квесты\n• Auto Build: копирование баз других игроков и постройка у себя\n• Player: скорость, прыжок, Fly, Noclip\n• Anti-AFK включён автоматически\n\nЗапускай внутри игры, на старте забега.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Word Game [RU]",
		sub = "WordGameREZ  ·  Auto-Win",
		file = "WordGameREZ.lua",
		icon = "gameimages/wordgame.png",
		guiName = "WordGameREZ",
		status = "ok",
		placeId = 71106427459865,
		about = "WordGameREZ — меню для Word Game [RU].\n\nЧто умеет:\n• Auto-Win: сам выбирает букву и отвечает словом — нажимает клавиши на экране, стирает и жмёт «Ввод»\n• Подсказка: на твоём ходу показывает одно слово — тап меняет его, ▶ печатает за тебя\n• Режимы слов: умный (трудные окончания), короткие, случайные\n• Запоминает названные слова и слова, которых нет в игре, — больше их не предлагает\n• Настройка скорости и пауз, «живые» паузы, настройки сохраняются\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Tower of Hell",
		sub = "TowerOfHellREZ  ·  Utility",
		file = "TowerOfHellREZ.lua",
		icon = "gameimages/towerofhell.png",
		guiName = "TowerOfHellREZ",
		status = "ok",
		placeId = 1962086868,
		about = "TowerOfHellREZ — меню для Tower of Hell.\n\nЧто умеет:\n• Телепорт к финишу и Авто-финиш: каждый раунд сам доходит до победы\n• Защита от кика античита\n• Без опасных блоков: красные блоки не убивают\n• Заморозка конвейеров и движущихся блоков\n• Мульти-прыжок, страховка от падения, сохранение точки\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "99 Nights in the Forest",
		sub = "NightsForestREZ  ·  Survival",
		file = "NightsForestREZ.lua",
		icon = "gameimages/99nights.png",
		guiName = "NightsForestREZ",
		status = "ok",
		placeId = 79546208627805,
		about = "NightsForestREZ — меню для 99 Nights in the Forest.\n\nЧто умеет:\n• ESP предметов, врагов и потерянных детей — с расстоянием и цветом\n• Телепорты: к костру, ближайшему ребёнку, сундуку и алмазу\n• Мгновенные действия: подбор и открытие без удержания\n• Авто-подбор предметов рядом\n• Яркость: без темноты и тумана\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Казанский Феномен",
		sub = "KazanREZ  ·  Auto",
		file = "KazanREZ.lua",
		icon = "gameimages/kazan.png",
		guiName = "KazanREZ",
		status = "ok",
		placeId = 104251237484335,
		about = "KazanREZ — меню для Казанского Феномена.\n\nЧто умеет:\n• Auto: сам собирает новогодние шарики (по умолчанию 30) и возвращает на место, откуда запущен фарм\n• Настраиваемое количество шариков, стоп в любой момент — тоже с возвратом\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
}

-- уникальный параметр, чтобы GitHub отдавал свежий файл, а не кэш
local function nocache(u) return u .. (u:find("?", 1, true) and "&" or "?") .. "t=" .. os.time() end

if GAMES_LIST_URL then
	local ok, res = pcall(function() return loadstring(game:HttpGet(nocache(GAMES_LIST_URL)))() end)
	if ok and typeof(res) == "table" then GAMES = res end
end

-- игра, в которой ты сейчас находишься (по PlaceId), встаёт в списке первой
do
	local here, rest = {}, {}
	for _, g in ipairs(GAMES) do
		if g.placeId and g.placeId == game.PlaceId then here[#here + 1] = g else rest[#rest + 1] = g end
	end
	for _, g in ipairs(rest) do here[#here + 1] = g end
	GAMES = here
end

---------------------------------------------------------------- Избранное (сохраняется в файл, если исполнитель умеет)
local FAV_FILE = "HubREZ_favorites.json"
local Favs = {}
pcall(function()
	if isfile and isfile(FAV_FILE) then
		local data = HttpService:JSONDecode(readfile(FAV_FILE))
		if typeof(data) == "table" then Favs = data end
	end
end)
local function saveFavs()
	pcall(function()
		if writefile then writefile(FAV_FILE, HttpService:JSONEncode(Favs)) end
	end)
end

---------------------------------------------------------------- Конфиг хаба, ассеты
local VERSION = "1.7"
local hubCfg = { Watermark = true, Transparency = 0 }
local closeHub = function() end -- задаётся ниже
local playerCleanup = function() end -- задаётся во вкладке Player

---------------------------------------------------------------- Оформление (общая библиотека REZ UI)
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local UI_CFG = {
	name = "Hub", subtitle = "script hub  ·  mobile + PC", guiName = "HubREZ",
	acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(192, 132, 252),
	icon = "gameimages/logo.png", bubbleText = "H", displayOrder = 998, winW = 600, winH = 410,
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
		bg = baseC, bg2 = baseC:Lerp(accC, 0.34), card = Color3.fromRGB(22, 22, 35), line = Color3.fromRGB(46, 46, 70),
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

	win = new("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.bg, BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 1 }, root)
	corner(win, 18)
	local animScale = new("UIScale", { Scale = 0.92 }, win)
	local winBg = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, BorderSizePixel = 0 }, win)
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
		local sf = new("Frame", { Position = UDim2.fromOffset(12, 10), Size = UDim2.new(1, -20, 0, 36), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0 }, side)
		corner(sf, 18)
		local sst = stroke(sf, C.acc2, 1.2, 1)
		local mag = new("Frame", { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1 }, sf)
		local circ = new("Frame", { Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, mag)
		corner(circ, 5)
		stroke(circ, C.mut, 1.6)
		local handle = new("Frame", { Position = UDim2.fromOffset(9, 11), Size = UDim2.fromOffset(6, 2), BackgroundColor3 = C.mut, BorderSizePixel = 0, Rotation = 45 }, mag)
		corner(handle, 1)
		searchBox = new("TextBox", { Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Поиск…",
			PlaceholderColor3 = C.mut, TextColor3 = C.txt, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false }, sf)
		searchBox.Focused:Connect(function() tween(sst, TI_FAST, { Color = C.acc, Transparency = 0 }) end)
		searchBox.FocusLost:Connect(function() tween(sst, TI_FAST, { Transparency = 1 }) end)
	end
	local tabList = new("ScrollingFrame", { Position = UDim2.fromOffset(12, 58), Size = UDim2.new(1, -20, 1, -126), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, side)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
	do
		local pc = new("Frame", { Position = UDim2.new(0, 12, 1, -62), Size = UDim2.new(1, -20, 0, 52), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.92, BorderSizePixel = 0 }, side)
		corner(pc, 16)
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
	local panel = new("Frame", { Position = UDim2.fromOffset(SIDE_W, 6), Size = UDim2.new(1, -SIDE_W - 12, 1, -16), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.94, BorderSizePixel = 0, ClipsDescendants = true }, body)
	corner(panel, 18)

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
			tween(t.btn, TI_FAST, { BackgroundTransparency = on and 0.86 or 1 })
			tween(t.text, TI_FAST, { TextColor3 = on and C.txt or C.mut })
			tween(t.iconBg, TI_FAST, { BackgroundColor3 = on and C.acc or C.card })
			tween(t.iconLbl, TI_FAST, { TextColor3 = on and Color3.new(1, 1, 1) or C.mut })
		end
		refresh(target)
	end
	newTab = function(name, text, icon)
		local b = new("TextButton", { Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = nextOrder() }, tabList)
		corner(b, 13)
		local iconBg = new("Frame", { Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(8, 6), BackgroundColor3 = C.card, BorderSizePixel = 0 }, b)
		corner(iconBg, 8)
		local iconLbl = label(iconBg, icon or string.upper(string.sub(text or name, 1, 1)), 13, C.mut, true)
		iconLbl.Size, iconLbl.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
		local tl = label(b, text or name, 13, C.mut, true)
		tl.Position, tl.Size, tl.TextTruncate = UDim2.fromOffset(42, 0), UDim2.new(1, -48, 1, 0), Enum.TextTruncate.AtEnd
		local bar = new("Frame", { Size = UDim2.fromOffset(3, 18), Position = UDim2.fromOffset(0, 10), BackgroundColor3 = C.acc2, BorderSizePixel = 0, Visible = false }, b)
		corner(bar, 2)
		local rec = { btn = b, text = tl, iconBg = iconBg, iconLbl = iconLbl, bar = bar, on = false }
		b.MouseEnter:Connect(function() if not rec.on then tween(b, TI_FAST, { BackgroundTransparency = 0.95 }) end end)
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
		local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.92, BorderSizePixel = 0, LayoutOrder = nextOrder() }, parent)
		corner(f, 14)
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
	bubble = new("TextButton", { Size = UDim2.fromOffset(56, 56), Position = UDim2.new(0, 16, 0.5, -28), Text = "H", TextSize = 22, Font = Enum.Font.GothamBold,
		TextColor3 = Color3.new(1, 1, 1), BackgroundColor3 = C.acc, AutoButtonColor = false, Visible = false, ZIndex = 50 }, gui)
	corner(bubble, 28)
	stroke(bubble, Color3.new(1, 1, 1), 1.8, 0.55)
	local bubbleScale = new("UIScale", {}, bubble)
	do
		local bi = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "", ScaleType = Enum.ScaleType.Crop, ZIndex = 51 }, bubble)
		corner(bi, 28)
		applyAsset(bi, "gameimages/logo.png", function() bubble.Text = "" bubble.BackgroundTransparency = 1 end)
	end
	local function showWin()
		root.Visible = true
		win.GroupTransparency = 1
		animScale.Scale = 0.92
		tween(win, TI, { GroupTransparency = ui.trans / 100 })
		tween(animScale, TI_POP, { Scale = 1 })
	end
	local function hideWin(after)
		tween(win, TI, { GroupTransparency = 1 })
		tween(animScale, TI, { Scale = 0.92 })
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


local function showToast(text, color, title) notify(text, color, title) end

local gamesPage = newPage("Games")
local favPage = newPage("Favorites")
local playerPage = newPage("Player")
local updatesPage = newPage("Updates")
local settingsPage = newPage("Settings")
local aboutPage = newPage("About")
newTab("Games", "Games", "▶")
newTab("Favorites", "Favorites", "★")
newTab("Player", "Player", "◆")
newTab("Updates", "Updates", "↑")
newTab("Settings", "Settings", "S")
newTab("About", "About the Hub", "i")

local function reportError(where, err)
	warn("[HubREZ] " .. where .. ": " .. tostring(err))
	local l = label(gamesPage, "⚠ " .. where .. ": " .. tostring(err), 12, C.red, false)
	l.Size, l.TextWrapped, l.TextYAlignment, l.LayoutOrder = UDim2.new(1, 0, 0, 44), true, Enum.TextYAlignment.Top, nextOrder()
end

local function infoBox(page, key)
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card, BackgroundTransparency = 0.15,
		BorderSizePixel = 0, LayoutOrder = nextOrder() }, page)
	corner(box, 13)
	stroke(box, C.line, 1, 0.25)
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, box)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	ui.register(page, box, key or "")
	return box
end
local function bodyText(parent, text, order)
	local l = label(parent, text, 13, Color3.fromRGB(208, 208, 228), false)
	l.Size, l.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
	l.TextWrapped, l.TextYAlignment, l.LayoutOrder = true, Enum.TextYAlignment.Top, order or 2
	return l
end

---------------------------------------------------------------- Запуск скрипта
local suspended = false
local setSuspended = function(v) suspended = v ui.suspend(v) end
local function findGui(name)
	local list = {}
	pcall(function() if gethui then list[#list + 1] = gethui() end end)
	pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
	pcall(function() list[#list + 1] = player:FindFirstChildOfClass("PlayerGui") end)
	for _, c in ipairs(list) do
		local ok, g = pcall(function() return c:FindFirstChild(name) end)
		if ok and g then return g end
	end
end
local function runGame(g, btn)
	if btn:GetAttribute("busy") then return end
	if g.status == "updating" then showToast("Скрипт сейчас обновляется", C.gold) return end
	local url = g.url or (g.file and (GITHUB_RAW .. g.file))
	if not url or string.find(url, "YOUR_NAME", 1, true) then showToast("Не указана ссылка на скрипт", C.gold) return end
	if g.placeId and game.PlaceId ~= g.placeId then showToast("Ты не в этой игре — запускаю всё равно", C.gold) end
	btn:SetAttribute("busy", true)
	btn.Text = "Loading…"
	task.spawn(function()
		local ok, err = pcall(function()
			local fn, e = loadstring(game:HttpGet(nocache(url)))
			assert(fn, e)
			fn()
		end)
		if ok then
			btn.Text = "Executed"
			showToast(g.name .. " запущен", C.green, "Готово")
			if g.guiName then
				task.spawn(function()
					local t0, found = tick(), nil
					repeat task.wait(0.2) found = findGui(g.guiName) until found or tick() - t0 > 8 or not gui.Parent
					if not gui.Parent then return end
					if not found then showToast("Окно скрипта не появилось", C.red) return end
					setSuspended(true)
					repeat task.wait(0.4) until not found.Parent or not gui.Parent
					if gui.Parent then setSuspended(false) end
				end)
			end
		else
			btn.Text = "Error"
			showToast("Ошибка запуска: " .. tostring(err):sub(1, 60), C.red, "Не удалось")
		end
		task.wait(2)
		btn.Text = "Execute"
		btn:SetAttribute("busy", false)
	end)
end

---------------------------------------------------------------- Карточка игры
local CARD_H = 74
local starUpdaters = {}
local rebuildFavorites
local function favText(on)
	return '<font color="' .. (on and "#facc15" or "#80809c") .. '">★</font>  ' .. (on and "Saved" or "Favorite")
end
local function buildCard(parent, g)
	local cardF = card(parent, CARD_H, g.name .. " " .. (g.sub or ""))
	cardF.ClipsDescendants = true
	local head = new("TextButton", { Size = UDim2.new(1, 0, 0, CARD_H), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, cardF)
	local icon = new("ImageLabel", { Size = UDim2.fromOffset(52, 52), Position = UDim2.fromOffset(12, 11), BackgroundColor3 = C.bg, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "" }, head)
	corner(icon, 14)
	stroke(icon, C.acc, 1.2, 0.55)
	local ph = label(icon, string.upper(string.sub(g.name, 1, 1)), 20, C.acc2, true)
	ph.Size, ph.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
	if g.icon then applyAsset(icon, g.icon, function() ph.Visible = false end) end
	local nameL = label(head, g.name, 15, C.txt, true)
	nameL.Position, nameL.Size, nameL.TextTruncate = UDim2.fromOffset(76, 13), UDim2.new(1, -150, 0, 20), Enum.TextTruncate.AtEnd
	local dot = (g.status == "updating") and "#facc15" or "#22c55e"
	local here = g.placeId ~= nil and g.placeId == game.PlaceId
	local subL = label(head, '<font color="' .. dot .. '">●</font>  ' .. (g.sub or "") .. (here and '  ·  <font color="#c084fc">Вы здесь</font>' or ""), 12, C.mut, false)
	subL.Position, subL.Size, subL.TextTruncate = UDim2.fromOffset(76, 38), UDim2.new(1, -150, 0, 16), Enum.TextTruncate.AtEnd
	local star = label(head, "★", 18, C.gold, true)
	star.TextXAlignment = Enum.TextXAlignment.Center
	star.Position, star.Size = UDim2.new(1, -66, 0.5, -12), UDim2.fromOffset(24, 24)
	local arrow = label(head, ">", 16, C.mut, true)
	arrow.TextXAlignment, arrow.AnchorPoint = Enum.TextXAlignment.Center, Vector2.new(0.5, 0.5)
	arrow.Position, arrow.Size = UDim2.new(1, -26, 0.5, 0), UDim2.fromOffset(24, 24)

	local row = new("Frame", { Position = UDim2.fromOffset(12, CARD_H), Size = UDim2.new(1, -24, 0, 40), BackgroundTransparency = 1 }, cardF)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	local function actionBtn(text, bg, w, idx)
		local b = new("TextButton", { Size = UDim2.new(w, -6, 1, 0), BackgroundColor3 = bg, AutoButtonColor = false, Text = text, TextColor3 = C.txt,
			Font = Enum.Font.GothamBold, TextSize = 13, RichText = true, LayoutOrder = idx }, row)
		corner(b, 11)
		return b
	end
	local execBtn = actionBtn("Execute", C.acc, 0.5, 1)
	local favBtn = actionBtn(favText(false), C.off, 0.25, 2)
	local aboutBtn = actionBtn("About", C.off, 0.25, 3)
	execBtn.MouseEnter:Connect(function() TweenService:Create(execBtn, TI, { BackgroundColor3 = C.acc2 }):Play() end)
	execBtn.MouseLeave:Connect(function() TweenService:Create(execBtn, TI, { BackgroundColor3 = C.acc }):Play() end)

	local aboutBox = new("Frame", { Position = UDim2.fromOffset(12, CARD_H + 48), Size = UDim2.new(1, -24, 0, 10), BackgroundColor3 = C.bg, BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false }, cardF)
	corner(aboutBox, 11)
	local aboutL = label(aboutBox, g.about or "Описание пока не добавлено.", 13, Color3.fromRGB(208, 208, 228), false)
	aboutL.TextWrapped, aboutL.TextYAlignment = true, Enum.TextYAlignment.Top
	aboutL.Position, aboutL.Size = UDim2.fromOffset(12, 10), UDim2.new(1, -24, 1, -20)

	local open, aboutOpen, aboutH = false, false, 60
	local function resize()
		local h = CARD_H
		if open then h = CARD_H + 56 + (aboutOpen and (aboutH + 8) or 0) end
		TweenService:Create(cardF, TI, { Size = UDim2.new(1, 0, 0, h) }):Play()
	end
	head.MouseButton1Click:Connect(function()
		open = not open
		if not open then aboutOpen = false aboutBox.Visible = false end
		TweenService:Create(arrow, TI, { Rotation = open and 90 or 0 }):Play()
		resize()
	end)
	aboutBtn.MouseButton1Click:Connect(function()
		aboutOpen = not aboutOpen
		if aboutOpen then
			local width = math.max(200, cardF.AbsoluteSize.X / uiScale.Scale - 48)
			local ok, sz = pcall(function() return TextService:GetTextSize((aboutL.Text:gsub("<[^>]+>", "")), 13, Enum.Font.Gotham, Vector2.new(width, 10000)) end)
			aboutH = (ok and sz.Y or 120) + 22
			aboutBox.Size = UDim2.new(1, -24, 0, aboutH)
			aboutBox.Visible = true
		end
		TweenService:Create(aboutBtn, TI, { BackgroundColor3 = aboutOpen and C.acc or C.off }):Play()
		resize()
		if not aboutOpen then task.delay(0.28, function() if not aboutOpen then aboutBox.Visible = false end end) end
	end)
	execBtn.MouseButton1Click:Connect(function() runGame(g, execBtn) end)

	local function updateStar()
		local on = Favs[g.name] == true
		star.Visible = on
		favBtn.Text = favText(on)
		TweenService:Create(favBtn, TI, { BackgroundColor3 = on and Color3.fromRGB(70, 58, 18) or C.off }):Play()
	end
	updateStar()
	starUpdaters[#starUpdaters + 1] = { card = cardF, fn = updateStar }
	favBtn.MouseButton1Click:Connect(function()
		if Favs[g.name] then Favs[g.name] = nil else Favs[g.name] = true end
		saveFavs()
		for i = #starUpdaters, 1, -1 do
			local u = starUpdaters[i]
			if u.card.Parent then u.fn() else table.remove(starUpdaters, i) end
		end
		showToast(Favs[g.name] and "Добавлено в избранное" or "Убрано из избранного", Favs[g.name] and C.gold or C.mut)
		task.delay(0.15, rebuildFavorites)
	end)
	return cardF
end

---------------------------------------------------------------- Games / Favorites
section(gamesPage, "ДОСТУПНЫЕ ИГРЫ  —  " .. #GAMES)
for _, g in ipairs(GAMES) do
	local ok, err = pcall(buildCard, gamesPage, g)
	if not ok then reportError("Карточка «" .. tostring(g.name) .. "»", err) end
end
rebuildFavorites = function()
	ui.clearPage(favPage)
	section(favPage, "ИЗБРАННОЕ")
	local any = false
	for _, g in ipairs(GAMES) do
		if Favs[g.name] then
			any = true
			local ok, err = pcall(buildCard, favPage, g)
			if not ok then warn("[HubREZ] Избранное, карточка «" .. tostring(g.name) .. "»: " .. tostring(err)) end
		end
	end
	if not any then
		local e = label(favPage, "Пока пусто.\nОткрой игру в Games и нажми Favorite.", 13, C.mut, false)
		e.Size, e.TextWrapped, e.TextXAlignment, e.LayoutOrder = UDim2.new(1, 0, 0, 50), true, Enum.TextXAlignment.Center, nextOrder()
	end
end
do
	local ok, err = pcall(rebuildFavorites)
	if not ok then reportError("Избранное", err) end
end

---------------------------------------------------------------- About the Hub
do
	local ok, err = pcall(function()
		local ABOUT_TEXT = "HubREZ — коллекция скриптов для Roblox, созданная в 2026 году.\n\n"
			.. "Возможности:\n"
			.. "• Отдельные скрипты для каждой поддерживаемой игры, у каждого своё меню\n"
			.. "• Избранное для быстрого доступа к нужным играм\n"
			.. "• Вкладка Player: скорость, прыжок, полёт и ноуклип в любой игре\n"
			.. "• Работа на мобильных устройствах и ПК, сворачиваемое окно\n"
			.. "• Регулярные обновления и расширение списка игр\n\n"
			.. "Скрипты регулярно проходят проверку и обновляются при изменениях в играх. "
			.. "Использование осуществляется на ваш страх и риск: защита от блокировки аккаунта не гарантируется."
		section(aboutPage, "О ХАБЕ")
		local box = infoBox(aboutPage, "о хабе about hub")
		local t = label(box, '<font color="#c084fc">Hub</font>REZ  <font color="#80809c" size="12">v' .. VERSION .. '</font>', 22, C.txt, true)
		t.Size, t.LayoutOrder = UDim2.new(1, 0, 0, 28), 1
		bodyText(box, ABOUT_TEXT, 2)
	end)
	if not ok then reportError("About the Hub", err) end
end

---------------------------------------------------------------- Updates
local CHANGELOG = {
	{ v = "v1.7", date = "Декабрь 2026", items = {
		"Новый дизайн хаба и всех игр",
		"Новая игра: Казанский Феномен",
		"Поиск по вкладке, сворачиваемые разделы, уведомления",
	} },
	{ v = "v1.6", date = "Декабрь 2026", items = {
		"Новые игры: Tower of Hell, 99 Nights in the Forest",
		"Word Game: подсказка одним словом, режимы слов",
		"Исправлены мелкие баги",
	} },
	{ v = "v1.5", date = "Ноябрь 2026", items = {
		"Вкладка Player (скорость, прыжок, Fly, Noclip) теперь есть и в TheButtonREZ, и в BabftREZ",
	} },
	{ v = "v1.4", date = "Ноябрь 2026", items = {
		"Новая вкладка Player: скорость бега и сила прыжка с ползунками",
		"Fly: полёт со своей скоростью, на телефоне есть кнопки «Вверх» и «Вниз»",
		"Noclip: проход сквозь стены",
		"Кнопки вкладок в сайдбаре стали чуть ниже, чтобы поместилась новая",
	} },
	{ v = "v1.3", date = "Ноябрь 2026", items = {
		"BabftREZ: автофарм с фиксированными быстрыми настройками, остался только выбор «забирать сундук»",
		"BabftREZ: счётчик намайненного золота, таймер и оценка золота в час",
		"BabftREZ: исправлен сундук после смены карты (пути ищутся заново на каждом шаге)",
	} },
	{ v = "v1.2", date = "Ноябрь 2026", items = {
		"Игра, в которой ты находишься, показывается первой с меткой «Вы здесь»",
		"Запасной список игр синхронизирован с основным",
		"Стабильность: сбой одной карточки не ломает избранное",
		"BabftREZ: переписан автофарм (авто-сброс, защита от зависаний), убраны Fun, ESP и Troll",
		"The Button: добавлен PlaceId для метки «Вы здесь»",
	} },
	{ v = "v1.1", date = "Ноябрь 2026", items = {
		"Новый логотип и обновлённый интерфейс",
		"Профиль игрока, поиск по списку игр",
		"Вкладки Updates и Settings",
		"Метки состояния скриптов",
	} },
	{ v = "v1.0", date = "Ноябрь 2026", items = {
		"Запуск хаба",
		"Игры: The Button, Build A Boat For Treasure",
		"Избранное, описание игр, сворачивание в кружок",
	} },
}

do
	local ok, err = pcall(function()
		section(updatesPage, "ИСТОРИЯ ОБНОВЛЕНИЙ")
		for idx, e in ipairs(CHANGELOG) do
			local box = infoBox(updatesPage, e.v .. " " .. e.date)
			local t = label(box, '<font color="' .. (idx == 1 and "#c084fc" or "#9a9ab8") .. '">' .. e.v .. '</font>  <font color="#80809c" size="12">' .. e.date .. '</font>'
				.. (idx == 1 and '  <font color="#22c55e" size="11">NEW</font>' or ""), 15, C.txt, true)
			t.Size, t.LayoutOrder = UDim2.new(1, 0, 0, 20), 1
			local lines = {}
			for _, it in ipairs(e.items) do lines[#lines + 1] = "•  " .. it end
			bodyText(box, table.concat(lines, "\n"), 2)
		end
	end)
	if not ok then reportError("Updates", err) end
end

---------------------------------------------------------------- Settings / водяной знак
local watermark = new("TextLabel", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -10, 1, -8), Size = UDim2.fromOffset(320, 16), BackgroundTransparency = 1,
	Text = string.format("HubREZ v%s  ·  %s", VERSION, player.DisplayName), TextColor3 = Color3.new(1, 1, 1), TextTransparency = 0.5, Font = Enum.Font.Gotham, TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3, Visible = hubCfg.Watermark }, gui)
do
	local ok, err = pcall(function()
		section(settingsPage, "ИНТЕРФЕЙС")
		Toggle(settingsPage, "Водяной знак", "Название хаба в углу экрана", hubCfg.Watermark, function(v) hubCfg.Watermark = v watermark.Visible = v end)
		Slider(settingsPage, "Прозрачность меню", 0, 60, hubCfg.Transparency, "%", function(v) hubCfg.Transparency = v ui.setTransparency(v) end)
		section(settingsPage, "ХАБ")
		Button(settingsPage, "Копировать загрузчик", "Строка запуска хаба в буфер обмена", "Copy", function()
			if setclipboard then
				setclipboard('loadstring(game:HttpGet("' .. GITHUB_RAW .. 'HubREZ.lua"))()')
				showToast("Строка скопирована", C.green)
			else
				showToast("Буфер обмена не поддерживается", C.gold)
			end
		end)
		Button(settingsPage, "Выгрузить хаб", "Полностью закрыть HubREZ", "Unload", function() closeHub() end)
	end)
	if not ok then reportError("Settings", err) end
end

---------------------------------------------------------------- Player (скорость, прыжок, полёт, ноуклип)
do
	local ok, err = pcall(function()
		local P = { Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false }
		local weak = { __mode = "k" }
		local origWalk, origJump, origUse, origCollide = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
		local upHeld, downHeld = false, false
		local flyBV, flyBG, controls

		local function getChar()
			local ch = player.Character
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
			return ch, hum, hrp
		end

		-- вектор движения игрока в системе камеры (x вправо, z назад): работает и с WASD, и с джойстиком на телефоне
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
		local flyBtns = {}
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
		track(RunService.Heartbeat:Connect(function()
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
					flyBV = new("BodyVelocity", { Name = "HubREZ_FlyBV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
					flyBG = new("BodyGyro", { Name = "HubREZ_FlyBG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, D = 500, CFrame = cam.CFrame }, hrp)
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

		-- ноуклип: перед каждым шагом физики отключаем столкновения частей персонажа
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

		playerCleanup = function()
			local wasSpeed, wasJump, wasFly, wasNoclip = P.Speed, P.Jump, P.Fly or flyBV ~= nil, P.Noclip
			P.Speed, P.Jump, P.Fly, P.Noclip = false, false, false, false
			if wasSpeed then pcall(restoreSpeed) end
			if wasJump then pcall(restoreJump) end
			if wasFly then pcall(flyStop) end
			if wasNoclip then pcall(restoreCollide) end
			pcall(showFlyBtns, false)
		end

		-- остатки полёта от старой копии хаба (если она была запущена до обновления)
		do
			local ch0, hum0 = getChar()
			if ch0 then
				local found = false
				for _, d in ipairs(ch0:GetDescendants()) do
					if d.Name == "HubREZ_FlyBV" or d.Name == "HubREZ_FlyBG" then found = true; d:Destroy() end
				end
				if found and hum0 then hum0.PlatformStand = false end
			end
		end

		section(playerPage, "БЕГ И ПРЫЖОК")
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

		section(playerPage, "ПОЛЁТ И СТЕНЫ")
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
			.. "Чтобы лететь сквозь стены, включи ещё и Noclip. Использование на свой риск.", 12, C.mut, false)
		hint.Size, hint.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
		hint.TextWrapped, hint.TextYAlignment, hint.LayoutOrder = true, Enum.TextYAlignment.Top, nextOrder()
	end)
	if not ok then reportError("Player", err) end
end


task.delay(0.9, function()
	if gui.Parent then
		local cur = GAMES[1] and GAMES[1].placeId == game.PlaceId and GAMES[1] or nil
		if cur then showToast(cur.name .. " поддерживается — открой её в списке и нажми Execute", C.acc2, "Ты в игре")
		else showToast("Игр в списке: " .. #GAMES, C.acc2, "Привет, " .. player.DisplayName .. "!") end
	end
end)
selectTab("Games")

---------------------------------------------------------------- Закрытие
closeHub = function()
	genv.HubREZ_Unload = nil
	pcall(playerCleanup)
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	ui.playClose(function() pcall(function() gui:Destroy() end) end)
end
closeBtn.MouseButton1Click:Connect(function() closeHub() end)
genv.HubREZ_Unload = function()
	pcall(playerCleanup)
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
