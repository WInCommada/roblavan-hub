-- LocalScript (1 файл — Roblavan HUB, оптимизирован под лимит регистров Luau)

local S = {
	Players = game:GetService("Players"),
	UIS = game:GetService("UserInputService"),
	Tween = game:GetService("TweenService"),
	Run = game:GetService("RunService"),
	Sound = game:GetService("SoundService"),
	Lighting = game:GetService("Lighting"),
	Content = game:GetService("ContentProvider"),
	VIM = nil
}

do
	local ok, vim = pcall(function()
		return game:GetService("VirtualInputManager")
	end)
	if ok then
		S.VIM = vim
	end
end

local LocalPlayer = S.Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Доступ к режиму MM2 временно отключён.
if game.PlaceId == 142823291 then
	LocalPlayer:Kick("MM2 временно заблокирован: некоторые сайты отклоняли скрипт, поэтому режим отключён для публикации. Надеемся исправить это в ближайшее время.\n\nMM2 is temporarily locked: some publishing sites rejected the script, so this mode was disabled for publication. We hope to resolve this soon.")
	return
end

-- Очистка старых экземпляров при перезапуске скрипта
do
	pcall(function() S.Run:UnbindFromRenderStep("CombatAssistCursorUnlock") end)
	pcall(function() S.Run:UnbindFromRenderStep("RoblavanCursorUnlock") end)
	pcall(function() S.Run:UnbindFromRenderStep("RoblavanFreecam") end)
	pcall(function() S.Run:UnbindFromRenderStep("RoblavanModeCursor") end)

	for _, name in ipairs({ "CombatAssistGUI", "RoblavanGUI", "RoblavanModeSelector" }) do
		local old = PlayerGui:FindFirstChild(name)
		if old then old:Destroy() end
	end

	for _, name in ipairs({
		"CombatAssistMenuBlur",
		"RoblavanMenuBlur",
		"RoblavanAnimatedSky",
		"RoblavanAnimatedAtmosphere",
		"RoblavanAnimatedBloom"
	}) do
		local old = S.Lighting:FindFirstChild(name)
		if old then old:Destroy() end
	end

	local t = workspace:FindFirstChildOfClass("Terrain")
	if t then
		local oldClouds = t:FindFirstChild("RoblavanAnimatedClouds")
		if oldClouds then oldClouds:Destroy() end
	end

	local oldFx = workspace:FindFirstChild("RoblavanWorldFX")
	if oldFx then oldFx:Destroy() end
	local oldMusic = S.Sound:FindFirstChild("RoblavanMenuMusic")
	if oldMusic then oldMusic:Destroy() end
end

-- Выбор набора функций перед созданием меню.
local Mode = "Kit"
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoblavanModeSelector"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147483647
	gui.Parent = PlayerGui
	local backdrop = Instance.new("Frame")
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	backdrop.BackgroundTransparency = 0.25
	backdrop.Parent = gui
	local modal = Instance.new("TextButton")
	modal.Size = UDim2.fromScale(1, 1)
	modal.BackgroundTransparency = 1
	modal.Text = ""
	modal.Modal = true
	modal.ZIndex = 1
	modal.Parent = backdrop
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(420, 290)
	box.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	box.BorderSizePixel = 0
	box.ZIndex = 2
	box.Parent = backdrop
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 12); corner.Parent = box
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -24, 0, 48)
	title.Position = UDim2.fromOffset(12, 10)
	title.BackgroundTransparency = 1
	title.Text = "Roblavan HUB • Choose mode"
	title.TextColor3 = Color3.fromRGB(238, 238, 244)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.ZIndex = 3
	title.Parent = box
	local selectorLanguage = "en"
	local hint = Instance.new("TextLabel")
	hint.Position = UDim2.fromOffset(20, 172)
	hint.Size = UDim2.new(1, -40, 0, 76)
	hint.BackgroundTransparency = 1
	hint.TextColor3 = Color3.fromRGB(190, 190, 203)
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 11
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.TextYAlignment = Enum.TextYAlignment.Top
	hint.ZIndex = 3
	hint.Parent = box
	local langButton = Instance.new("TextButton")
	langButton.Position = UDim2.new(1, -76, 1, -32)
	langButton.Size = UDim2.fromOffset(60, 24)
	langButton.BackgroundColor3 = Color3.fromRGB(45, 45, 54)
	langButton.TextColor3 = Color3.new(1, 1, 1)
	langButton.Font = Enum.Font.GothamBold
	langButton.TextSize = 11
	langButton.ZIndex = 3
	langButton.Parent = box
	local langCorner = Instance.new("UICorner"); langCorner.CornerRadius = UDim.new(0, 5); langCorner.Parent = langButton
	local function refreshSelectorLanguage()
		local russian = selectorLanguage == "ru"
		title.Text = russian and "Roblavan HUB • Выберите режим" or "Roblavan HUB • Choose mode"
		hint.Text = russian
			and "🔒 MM2 временно заблокирован. Некоторые сайты не доверяли скрипту и отклоняли его, поэтому режим отключён для публикации. Надеемся исправить это в ближайшее время."
			or "🔒 MM2 is temporarily locked. Some publishing sites did not trust the script and rejected it, so this mode was disabled for publication. We hope to resolve this soon."
		langButton.Text = russian and "RU / EN" or "EN / RU"
	end
	langButton.MouseButton1Click:Connect(function()
		selectorLanguage = selectorLanguage == "en" and "ru" or "en"
		refreshSelectorLanguage()
	end)
	refreshSelectorLanguage()
	local selected = Instance.new("BindableEvent")
	local previousBehavior, previousIcon = S.UIS.MouseBehavior, S.UIS.MouseIconEnabled
	S.Run:BindToRenderStep("RoblavanModeCursor", Enum.RenderPriority.Last.Value, function()
		S.UIS.MouseBehavior = Enum.MouseBehavior.Default
		S.UIS.MouseIconEnabled = true
	end)
	for i, entry in ipairs({ { "Kit", "Kit PVP FFA" }, { "MM2", "MM2" } }) do
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(20, 58 + (i - 1) * 55)
		b.Size = UDim2.new(1, -40, 0, 42)
		b.BackgroundColor3 = entry[1] == "MM2" and Color3.fromRGB(43, 43, 50) or Color3.fromRGB(75, 46, 100)
		b.Text = entry[1] == "MM2" and "🔒  MM2" or entry[2]
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 14
		b.ZIndex = 3
		b.Parent = box
		local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 8); c.Parent = b
		b.MouseButton1Click:Connect(function()
			if entry[1] ~= "MM2" then selected:Fire(entry[1]) end
		end)
	end
	Mode = selected.Event:Wait()
	-- MM2 заблокирован независимо от состояния кнопки выбора.
	if Mode ~= "Kit" then Mode = "Kit" end
	S.Run:UnbindFromRenderStep("RoblavanModeCursor")
	S.UIS.MouseBehavior, S.UIS.MouseIconEnabled = previousBehavior, previousIcon
	selected:Destroy()
	gui:Destroy()
end

-- === НАСТРОЙКИ ===
local Settings = {
	Sounds = {
		ToggleOn = "78456742583226",
		ToggleOff = "110059957735733",
		MenuOpen = "130728161299004",
		Volume = 0.8
	},

	-- Комбат
	AttackEnabled = false,
	WallCheck = false,          -- Не пытаться наводиться через стены
	Distance = 20,
	MinDistance = 5,
	MaxDistance = 100,
	TargetWait = 5,
	PursuitSpeed = 21,
	MinTargetWait = 0,
	MaxTargetWait = 30,

	WaitAndJumpEnabled = false,
	JumpDelay = 0.30,
	MinJumpDelay = 0.00,
	MaxJumpDelay = 3.00,

	AutoEatEnabled = false,
	AutoEatHP = 50,
	MinAutoEatHP = 1,
	MaxAutoEatHP = 100,
	AutoEatSlot = 1,
	AutoTotemEnabled = false,
	AutoTotemHP = 30,
	AutoTotemDuration = 5,
	AutoTotemCooldown = 15,
	InfoHudEnabled = false,
	ChineseHatEnabled = false,
	MenuCursorParticlesEnabled = false,
	FakePingEnabled = false,
	FreecamEnabled = false,

	AutoMaceEnabled = false,    -- Авто булава (Wind Charge -> ПКМ вниз -> Breach Mace -> удар)
	AutoCrystalEnabled = false,
	AIAttackEnabled = false,
	CrystalCooldown = 0.12,
	CrystalPlaceDistance = 10,
	CrystalReplaceDistance = 10,
	CoinFarmSpeed = 18,
	MaceDistance = 14,          -- Дистанция сближения для срабатывания и удара булавой
	MinMaceDistance = 5,
	MaxMaceDistance = 40,
	MaceStrikeDistance = 14,
	MinMaceStrikeDistance = 1,
	MaxMaceStrikeDistance = 40,
	MaceOneShot = false,        -- Ван шот: телепорт на X/Z цели (+высота вверх) без Wind Charge
	MaceOneShotHeight = 50,     -- Высота телепорта вверх (м / studs)
	MinMaceOneShotHeight = 50,
	MaxMaceOneShotHeight = 250,
	MaceCooldown = 0.85,

	-- Визуалы
	ShowTargetHP = false,
	HpTagsEnabled = false,
	ShowTargetParticles = false,
	ParticleSize = 0.40,
	MinParticleSize = 0.10,
	MaxParticleSize = 2.00,

	AnimatedSkyEnabled = false,
	SkySpeed = 1.00,
	SkyColor = nil,
	MinSkySpeed = 0.20,
	MaxSkySpeed = 4.00,

	-- Частицы в мире
	WorldParticlesEnabled = false,
	WorldParticleShapes = {
		Star = true,
		Circle = true,
		Ring = false,
		Diamond = false,
		Spark = false,
		Heart = false,
		Snow = false
	},
	WorldParticleCount = 60,
	MinWorldParticleCount = 10,
	MaxWorldParticleCount = 150,
	WorldParticleSize = 0.60,
	MinWorldParticleSize = 0.15,
	MaxWorldParticleSize = 2.50,
	WorldParticleSpeed = 1.00,
	MinWorldParticleSpeed = 0.20,
	MaxWorldParticleSpeed = 4.00,

	-- Интерфейс и тайминги
	NotificationDuration = 2.6,
	MaxNotifications = 5,
	AttackCooldown = 0.35,
	FlickDuration = 0.05,
	MenuVisible = true,
	CompactCards = false
}

-- === ПАЛИТРА ПО СКРИНШОТУ (DARK CHARCOAL + VIOLET ACCENT) ===
local THEME = {
	BackdropBg = Color3.fromRGB(10, 10, 12),
	CardBg = Color3.fromRGB(20, 20, 24),
	CardHoverBg = Color3.fromRGB(24, 24, 29),
	CardBorder = Color3.fromRGB(36, 36, 43),
	CardDivider = Color3.fromRGB(33, 33, 40),
	PillBg = Color3.fromRGB(31, 31, 37),
	PillBorder = Color3.fromRGB(45, 45, 54),
	DockBg = Color3.fromRGB(18, 18, 22),
	DockBorder = Color3.fromRGB(36, 36, 44),
	CheckboxOff = Color3.fromRGB(29, 29, 35),
	SliderTrack = Color3.fromRGB(41, 41, 49),
	Accent = Color3.fromRGB(182, 108, 242),
	AccentSoft = Color3.fromRGB(132, 78, 174),
	AccentBright = Color3.fromRGB(210, 148, 255),
	TextPrimary = Color3.fromRGB(238, 238, 244),
	TextSecondary = Color3.fromRGB(165, 165, 178),
	TextMuted = Color3.fromRGB(110, 110, 124),
	IconIdle = Color3.fromRGB(104, 104, 118),
	IconHover = Color3.fromRGB(188, 188, 202),
	Danger = Color3.fromRGB(224, 72, 88)
}

local SLOT_ORDER = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 0 }
local SLOT_TO_KEYCODE = {
	[1] = Enum.KeyCode.One,
	[2] = Enum.KeyCode.Two,
	[3] = Enum.KeyCode.Three,
	[4] = Enum.KeyCode.Four,
	[5] = Enum.KeyCode.Five,
	[6] = Enum.KeyCode.Six,
	[7] = Enum.KeyCode.Seven,
	[8] = Enum.KeyCode.Eight,
	[9] = Enum.KeyCode.Nine,
	[0] = Enum.KeyCode.Zero
}
local SLOT_TO_VK = {
	[1] = 0x31, [2] = 0x32, [3] = 0x33, [4] = 0x34, [5] = 0x35,
	[6] = 0x36, [7] = 0x37, [8] = 0x38, [9] = 0x39, [0] = 0x30
}
local KEYCODE_TO_SLOT = {}
for slotNum, kc in pairs(SLOT_TO_KEYCODE) do
	KEYCODE_TO_SLOT[kc] = slotNum
end

local KEY_SHORT_NAMES = {
	LeftShift = "LSHIFT",
	LeftControl = "LCTRL",
	RightControl = "RCTRL",
	LeftAlt = "LALT",
	RightAlt = "RALT",
	Return = "ENTER",
	Space = "SPACE",
	CapsLock = "CAPS",
	Tab = "TAB",
	Backquote = "`",
	Minus = "-",
	Equals = "=",
	LeftBracket = "[",
	RightBracket = "]",
	Semicolon = ";",
	Quote = "'",
	Comma = ",",
	Period = ".",
	Slash = "/",
	BackSlash = "\\",
	Zero = "0",
	One = "1",
	Two = "2",
	Three = "3",
	Four = "4",
	Five = "5",
	Six = "6",
	Seven = "7",
	Eight = "8",
	Nine = "9"
}

-- === СОСТОЯНИЕ И МОДУЛИ ===
local State = {
	isDestroyed = false,
	connections = {},
	activeSounds = {},
	activeNotifications = {},
	notificationOrder = 0,
	activeTab = "Combat",

	activeSlider = nil,
	sliderUpdaters = {},
	configControls = {},
	chineseHats = {},
	featureRegistry = {},
	featureCards = {},
	listeningFeature = nil,

	draggingFrame = nil,
	dragStart = nil,
	dragStartPos = nil,

	animatedOrbs = {},
	animatedSparks = {},
	menuCursorParticles = {},
	fxTime = 0,

	savedMouseBehavior = nil,
	savedMouseIconEnabled = nil,
	savedCamCFrame = nil,
	savedCamType = nil,

	lockedTargetModel = nil,
	targetOutSince = nil,
	pursuingTarget = false,
	lastPursuitTime = 0,
	lastLoggedTarget = nil,
	isAttacking = false,
	lastAttackTime = 0,
	isMacing = false,
	isCrystalling = false,
	lastCrystalTime = 0,
	lastMaceTime = 0,
	lastMaceWarnTime = 0,

	activeParticleEmitter = nil,
	activeParticleModel = nil,

	skyActive = false,
	skyTime = 0,
	savedLightingProps = nil,
	savedLightingObjects = {},
	savedTerrainClouds = {},
	customSky = nil,
	customAtmosphere = nil,
	customBloom = nil,
	customClouds = nil,

	hotbarTools = {},
	isAutoEating = false,
	isAutoTotem = false,
	totemLastEnd = -math.huge,
	totemPrevious = nil,
	totemCharacter = nil,
	maceAimModel = nil,
	maceCameraOffset = nil,
	isHoldingRMB = false,
	rmbPressedVIM = false,
	rmbPressedOS = false,
	lastEatPulseTime = 0,
	isSwitchingSlot = false,
	lastManualSlot = nil,
	prevToolBeforeEat = nil,
	prevSlotBeforeEat = nil,
	hadToolBeforeEat = false,

	avatarCache = {},
	currentHudUserId = nil,
	logEntries = {},
	logOrder = 0,

	-- Click Friend: [UserId] = Name
	friends = {},

	-- Частицы в мире
	worldParticles = {},
	worldAnchor = nil,
	worldTime = 0,
	worldDirty = false,
	worldLastSize = nil
}

local UI = {}
local Mod = {}
local Icons = {}

-- === УТИЛИТЫ ===
local function trackConn(conn)
	if conn then
		table.insert(State.connections, conn)
	end
	return conn
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness, transparency)
	local st = Instance.new("UIStroke")
	st.Color = color
	st.Thickness = thickness or 1
	st.Transparency = transparency or 0
	st.Parent = parent
	return st
end

local function formatKeyName(keyCode)
	if not keyCode then return "NONE" end
	if keyCode == Enum.UserInputType.MouseButton3 then return "MOUSE3" end
	return KEY_SHORT_NAMES[keyCode.Name] or string.upper(keyCode.Name)
end

local function getTimestamp()
	local ok, str = pcall(function()
		return os.date("%H:%M:%S")
	end)
	return ok and str or "00:00:00"
end

function Mod.getClickCoords()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	if S.UIS.MouseBehavior == Enum.MouseBehavior.LockCenter or S.UIS.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition then
		return math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)
	end
	local ok, loc = pcall(function() return S.UIS:GetMouseLocation() end)
	if ok and loc then
		return math.floor(loc.X), math.floor(loc.Y)
	end
	return math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)
end

function Mod.loadAvatar(userId, imageLabel)
	if not userId or userId <= 0 then
		imageLabel.Image = ""
		return
	end
	if State.avatarCache[userId] then
		imageLabel.Image = State.avatarCache[userId]
		return
	end
	task.spawn(function()
		local ok, content = pcall(function()
			return S.Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
		end)
		if ok and content and not State.isDestroyed then
			State.avatarCache[userId] = content
			if imageLabel and imageLabel.Parent then
				imageLabel.Image = content
			end
		end
	end)
end

-- === ОТСЛЕЖИВАНИЕ ПОРЯДКА ПРЕДМЕТОВ В ХОТБАРЕ (1-9, 0) ===
do
	local function registerTool(tool)
		if not tool or not tool:IsA("Tool") then return end
		for _, existing in ipairs(State.hotbarTools) do
			if existing == tool then return end
		end
		table.insert(State.hotbarTools, tool)
	end

	function Mod.refreshHotbarTools()
		local char = LocalPlayer.Character
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")

		for i = #State.hotbarTools, 1, -1 do
			local t = State.hotbarTools[i]
			if not t or not t.Parent or (t.Parent ~= char and t.Parent ~= bp) then
				table.remove(State.hotbarTools, i)
			end
		end

		if bp then
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") then registerTool(item) end
			end
		end
		if char then
			for _, item in ipairs(char:GetChildren()) do
				if item:IsA("Tool") then registerTool(item) end
			end
		end
	end

	local function bindCharacterTools(char)
		table.clear(State.hotbarTools)
		Mod.refreshHotbarTools()
		trackConn(char.ChildAdded:Connect(function(ch)
			if ch:IsA("Tool") then registerTool(ch) end
		end))
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		if bp then
			trackConn(bp.ChildAdded:Connect(function(ch)
				if ch:IsA("Tool") then registerTool(ch) end
			end))
		end
	end

	if LocalPlayer.Character then
		bindCharacterTools(LocalPlayer.Character)
	end
	trackConn(LocalPlayer.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		if not State.isDestroyed then
			bindCharacterTools(char)
		end
	end))
end

-- === ВЕКТОРНЫЕ ИКОНКИ ===
do
	local function makePart(parent, size, pos, rot, color, radius, zIndex)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = size
		f.Position = pos
		f.Rotation = rot or 0
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.ZIndex = zIndex or 34
		f.Parent = parent
		if radius then addCorner(f, radius) end
		return f
	end

	function Icons.Brand(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local p1 = makePart(holder, UDim2.fromOffset(11, 3), UDim2.fromScale(0.52, 0.27), -32, color, UDim.new(1, 0), z)
		local p2 = makePart(holder, UDim2.fromOffset(11, 3), UDim2.fromScale(0.50, 0.72), 26, color, UDim.new(1, 0), z)
		local p3 = makePart(holder, UDim2.fromOffset(3, 11), UDim2.fromScale(0.28, 0.50), 12, color, UDim.new(1, 0), z)
		local p4 = makePart(holder, UDim2.fromOffset(6, 3), UDim2.fromScale(0.64, 0.50), -18, color, UDim.new(1, 0), z)
		local parts = { p1, p2, p3, p4 }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	function Icons.Sword(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local blade = makePart(holder, UDim2.fromOffset(14, 3), UDim2.fromScale(0.56, 0.44), -45, color, UDim.new(0, 2), z)
		local guard = makePart(holder, UDim2.fromOffset(9, 2), UDim2.fromScale(0.35, 0.65), 45, color, UDim.new(1, 0), z)
		local hilt = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.24, 0.76), -45, color, UDim.new(1, 0), z)
		local parts = { blade, guard, hilt }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	function Icons.Pistol(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent
		local parts = {
			makePart(holder, UDim2.fromOffset(16, 5), UDim2.fromScale(0.5, 0.32), 0, color, UDim.new(0, 2), z),
			makePart(holder, UDim2.fromOffset(5, 9), UDim2.fromScale(0.34, 0.66), 12, color, UDim.new(0, 2), z),
			makePart(holder, UDim2.fromOffset(5, 2), UDim2.fromScale(0.63, 0.53), 0, color, UDim.new(1, 0), z)
		}
		return function(newColor)
			for _, p in ipairs(parts) do S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play() end
		end
	end

	function Icons.Sparkles(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local v1 = makePart(holder, UDim2.fromOffset(3, 14), UDim2.fromScale(0.45, 0.52), 0, color, UDim.new(1, 0), z)
		local h1 = makePart(holder, UDim2.fromOffset(14, 3), UDim2.fromScale(0.45, 0.52), 0, color, UDim.new(1, 0), z)
		local v2 = makePart(holder, UDim2.fromOffset(2, 6), UDim2.fromScale(0.78, 0.25), 0, color, UDim.new(1, 0), z)
		local h2 = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.78, 0.25), 0, color, UDim.new(1, 0), z)
		local parts = { v1, h1, v2, h2 }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	-- Иконка "Плагины" (штекер/разъём)
	function Icons.Plugin(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local prongL = makePart(holder, UDim2.fromOffset(3, 6), UDim2.fromScale(0.36, 0.20), 0, color, UDim.new(1, 0), z)
		local prongR = makePart(holder, UDim2.fromOffset(3, 6), UDim2.fromScale(0.64, 0.20), 0, color, UDim.new(1, 0), z)
		local body = makePart(holder, UDim2.fromOffset(14, 8), UDim2.fromScale(0.5, 0.50), 0, color, UDim.new(0, 4), z)
		local stem = makePart(holder, UDim2.fromOffset(3, 6), UDim2.fromScale(0.5, 0.84), 0, color, UDim.new(1, 0), z)
		local parts = { prongL, prongR, body, stem }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	function Icons.MoreCircle(parent, color, z)
		local circle = makePart(parent, UDim2.fromOffset(16, 16), UDim2.fromScale(0.5, 0.5), 0, color, UDim.new(1, 0), z)
		makePart(circle, UDim2.fromOffset(2, 2), UDim2.fromScale(0.28, 0.5), 0, THEME.DockBg, UDim.new(1, 0), (z or 34) + 1)
		makePart(circle, UDim2.fromOffset(2, 2), UDim2.fromScale(0.50, 0.5), 0, THEME.DockBg, UDim.new(1, 0), (z or 34) + 1)
		makePart(circle, UDim2.fromOffset(2, 2), UDim2.fromScale(0.72, 0.5), 0, THEME.DockBg, UDim.new(1, 0), (z or 34) + 1)

		return function(newColor)
			S.Tween:Create(circle, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
		end
	end

	function Icons.Folder(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(20, 20)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local tab = makePart(holder, UDim2.fromOffset(7, 4), UDim2.fromScale(0.32, 0.30), 0, color, UDim.new(0, 2), z)
		local body = makePart(holder, UDim2.fromOffset(15, 10), UDim2.fromScale(0.50, 0.58), 0, color, UDim.new(0, 3), z)
		local line = makePart(body, UDim2.fromOffset(9, 1.5), UDim2.fromScale(0.5, 0.5), 0, THEME.DockBg, UDim.new(1, 0), (z or 34) + 1)
		line.BackgroundTransparency = 0.25
		local parts = { tab, body }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	function Icons.Chevrons(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromOffset(18, 18)
		holder.AnchorPoint = Vector2.new(0.5, 0.5)
		holder.Position = UDim2.fromScale(0.5, 0.5)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 34
		holder.Parent = parent

		local u1 = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.39, 0.33), -42, color, UDim.new(1, 0), z)
		local u2 = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.61, 0.33), 42, color, UDim.new(1, 0), z)
		local d1 = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.39, 0.67), 42, color, UDim.new(1, 0), z)
		local d2 = makePart(holder, UDim2.fromOffset(6, 2), UDim2.fromScale(0.61, 0.67), -42, color, UDim.new(1, 0), z)
		local parts = { u1, u2, d1, d2 }

		return function(newColor)
			for _, p in ipairs(parts) do
				S.Tween:Create(p, TweenInfo.new(0.18), { BackgroundColor3 = newColor }):Play()
			end
		end
	end

	function Icons.MiniKey(parent, color, z)
		local box = Instance.new("Frame")
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Size = UDim2.fromOffset(11, 8)
		box.Position = UDim2.new(1, -10, 0.5, 0)
		box.BackgroundColor3 = color
		box.BackgroundTransparency = 0.75
		box.BorderSizePixel = 0
		box.ZIndex = z or 27
		box.Parent = parent
		addCorner(box, UDim.new(0, 2))
		local st = addStroke(box, color, 1, 0.15)
		local bar = makePart(box, UDim2.fromOffset(5, 1.5), UDim2.fromScale(0.5, 0.68), 0, color, UDim.new(1, 0), (z or 27) + 1)

		return function(newColor)
			S.Tween:Create(box, TweenInfo.new(0.15), { BackgroundColor3 = newColor }):Play()
			S.Tween:Create(st, TweenInfo.new(0.15), { Color = newColor }):Play()
			S.Tween:Create(bar, TweenInfo.new(0.15), { BackgroundColor3 = newColor }):Play()
		end
	end

	function Icons.Checkmark(parent, color, z)
		local holder = Instance.new("Frame")
		holder.Size = UDim2.fromScale(1, 1)
		holder.BackgroundTransparency = 1
		holder.ZIndex = z or 28
		holder.Parent = parent

		local p1 = makePart(holder, UDim2.fromOffset(5, 2), UDim2.fromScale(0.36, 0.58), 45, color, UDim.new(1, 0), z)
		local p2 = makePart(holder, UDim2.fromOffset(9, 2), UDim2.fromScale(0.60, 0.48), -45, color, UDim.new(1, 0), z)
		return holder, { p1, p2 }
	end
end

-- === ЗВУКОВАЯ СИСТЕМА ===
function Mod.playSound(soundId, volumeOverride)
	if State.isDestroyed or not soundId or tostring(soundId) == "" then return end

	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. tostring(soundId)
	sound.Volume = volumeOverride or Settings.Sounds.Volume
	sound.Parent = S.Sound
	State.activeSounds[sound] = true
	sound:Play()

	local cleaned = false
	local function cleanup()
		if cleaned then return end
		cleaned = true
		State.activeSounds[sound] = nil
		if sound and sound.Parent then
			sound:Destroy()
		end
	end

	sound.Ended:Connect(cleanup)
	task.delay(6, cleanup)
end

task.spawn(function()
	local list = {}
	for _, id in ipairs({ Settings.Sounds.ToggleOn, Settings.Sounds.ToggleOff, Settings.Sounds.MenuOpen }) do
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring(id)
		table.insert(list, s)
	end
	pcall(function() S.Content:PreloadAsync(list) end)
	for _, s in ipairs(list) do s:Destroy() end
end)

-- === ЖУРНАЛ ЛОГОВ ===
do
	local LOG_COLORS = {
		on = Color3.fromRGB(108, 226, 152),
		off = Color3.fromRGB(238, 102, 114),
		info = THEME.AccentBright,
		combat = Color3.fromRGB(246, 198, 92)
	}

	function Mod.clearLogs()
		table.clear(State.logEntries)
		if UI.LogsScroll then
			for _, child in ipairs(UI.LogsScroll:GetChildren()) do
				if child:IsA("Frame") then child:Destroy() end
			end
		end
	end

	function Mod.addLog(tag, message, kind)
		if State.isDestroyed then return end
		State.logOrder += 1
		local color = LOG_COLORS[kind] or THEME.TextSecondary
		local entryData = { time = getTimestamp(), tag = tag, msg = message, color = color, order = State.logOrder }
		table.insert(State.logEntries, entryData)

		while #State.logEntries > 60 do
			table.remove(State.logEntries, 1)
		end

		if not UI.LogsScroll then return end

		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 26)
		row.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
		row.BackgroundTransparency = 0.25
		row.BorderSizePixel = 0
		row.LayoutOrder = -State.logOrder
		row.ZIndex = 26
		row.Parent = UI.LogsScroll
		addCorner(row, UDim.new(0, 6))

		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(6, 6)
		dot.Position = UDim2.new(0, 10, 0.5, -3)
		dot.BackgroundColor3 = color
		dot.BorderSizePixel = 0
		dot.ZIndex = 27
		dot.Parent = row
		addCorner(dot, UDim.new(1, 0))

		local timeLbl = Instance.new("TextLabel")
		timeLbl.Size = UDim2.fromOffset(58, 26)
		timeLbl.Position = UDim2.new(0, 22, 0, 0)
		timeLbl.BackgroundTransparency = 1
		timeLbl.Text = entryData.time
		timeLbl.TextColor3 = THEME.TextMuted
		timeLbl.Font = Enum.Font.Code
		timeLbl.TextSize = 11
		timeLbl.TextXAlignment = Enum.TextXAlignment.Left
		timeLbl.ZIndex = 27
		timeLbl.Parent = row

		local tagLbl = Instance.new("TextLabel")
		tagLbl.Size = UDim2.fromOffset(82, 26)
		tagLbl.Position = UDim2.new(0, 82, 0, 0)
		tagLbl.BackgroundTransparency = 1
		tagLbl.Text = "[" .. tag .. "]"
		tagLbl.TextColor3 = color
		tagLbl.Font = Enum.Font.GothamBold
		tagLbl.TextSize = 11
		tagLbl.TextXAlignment = Enum.TextXAlignment.Left
		tagLbl.TextTruncate = Enum.TextTruncate.AtEnd
		tagLbl.ZIndex = 27
		tagLbl.Parent = row

		local msgLbl = Instance.new("TextLabel")
		msgLbl.Size = UDim2.new(1, -174, 1, 0)
		msgLbl.Position = UDim2.new(0, 168, 0, 0)
		msgLbl.BackgroundTransparency = 1
		msgLbl.Text = message
		msgLbl.TextColor3 = THEME.TextPrimary
		msgLbl.Font = Enum.Font.Gotham
		msgLbl.TextSize = 11
		msgLbl.TextXAlignment = Enum.TextXAlignment.Left
		msgLbl.TextTruncate = Enum.TextTruncate.AtEnd
		msgLbl.ZIndex = 27
		msgLbl.Parent = row

		local rows = {}
		for _, child in ipairs(UI.LogsScroll:GetChildren()) do
			if child:IsA("Frame") then table.insert(rows, child) end
		end
		if #rows > 60 then
			table.sort(rows, function(a, b) return a.LayoutOrder > b.LayoutOrder end)
			for i = 61, #rows do
				rows[i]:Destroy()
			end
		end
	end
end

-- === УВЕДОМЛЕНИЯ (TOAST) ===
do
	local STYLES = {
		on = { accent = Color3.fromRGB(108, 226, 152), badgeBg = Color3.fromRGB(22, 42, 32), badgeText = "ON" },
		off = { accent = Color3.fromRGB(238, 92, 106), badgeBg = Color3.fromRGB(48, 22, 28), badgeText = "OFF" },
		info = { accent = THEME.Accent, badgeBg = Color3.fromRGB(38, 26, 52), badgeText = "INFO" }
	}

	function Mod.dismissNotification(entry)
		if entry.dismissed then return end
		entry.dismissed = true

		for i, item in ipairs(State.activeNotifications) do
			if item == entry then
				table.remove(State.activeNotifications, i)
				break
			end
		end

		if not entry.wrapper or not entry.wrapper.Parent then return end

		S.Tween:Create(
			entry.card,
			TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.new(1, 36, 0, 0), BackgroundTransparency = 0.65 }
		):Play()

		local shrink = S.Tween:Create(
			entry.wrapper,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.new(1, 0, 0, 0) }
		)
		shrink:Play()

		local conn
		conn = shrink.Completed:Connect(function()
			conn:Disconnect()
			if entry.wrapper then entry.wrapper:Destroy() end
		end)
	end

	function Mod.notify(titleText, subtitleText, notifType)
		if State.isDestroyed or not UI.NotifContainer then return end
		local style = STYLES[notifType] or STYLES.info
		State.notificationOrder += 1

		while #State.activeNotifications >= Settings.MaxNotifications do
			Mod.dismissNotification(State.activeNotifications[1])
		end

		local wrapper = Instance.new("Frame")
		wrapper.Name = "Notif_" .. tostring(State.notificationOrder)
		wrapper.Size = UDim2.new(1, 0, 0, 58)
		wrapper.BackgroundTransparency = 1
		wrapper.LayoutOrder = State.notificationOrder
		wrapper.ZIndex = 91
		wrapper.Parent = UI.NotifContainer

		local card = Instance.new("Frame")
		card.Size = UDim2.fromScale(1, 1)
		card.Position = UDim2.new(1, 40, 0, 0)
		card.BackgroundColor3 = THEME.CardBg
		card.BackgroundTransparency = 0.04
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.ZIndex = 92
		card.Parent = wrapper
		addCorner(card, UDim.new(0, 10))
		addStroke(card, THEME.CardBorder, 1, 0.1)

		local accentBar = Instance.new("Frame")
		accentBar.Size = UDim2.new(0, 3, 1, -16)
		accentBar.Position = UDim2.new(0, 7, 0, 8)
		accentBar.BackgroundColor3 = style.accent
		accentBar.BorderSizePixel = 0
		accentBar.ZIndex = 93
		accentBar.Parent = card
		addCorner(accentBar, UDim.new(1, 0))

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(38, 18)
		badge.Position = UDim2.new(1, -48, 0, 10)
		badge.BackgroundColor3 = style.badgeBg
		badge.Text = style.badgeText
		badge.TextColor3 = style.accent
		badge.Font = Enum.Font.GothamBold
		badge.TextSize = 10
		badge.ZIndex = 93
		badge.Parent = card
		addCorner(badge, UDim.new(0, 5))

		local nTitle = Instance.new("TextLabel")
		nTitle.Size = UDim2.new(1, -74, 0, 18)
		nTitle.Position = UDim2.new(0, 18, 0, 10)
		nTitle.BackgroundTransparency = 1
		nTitle.Text = titleText
		nTitle.TextColor3 = THEME.TextPrimary
		nTitle.Font = Enum.Font.GothamBold
		nTitle.TextSize = 13
		nTitle.TextXAlignment = Enum.TextXAlignment.Left
		nTitle.TextTruncate = Enum.TextTruncate.AtEnd
		nTitle.ZIndex = 93
		nTitle.Parent = card

		local nSub = Instance.new("TextLabel")
		nSub.Size = UDim2.new(1, -28, 0, 15)
		nSub.Position = UDim2.new(0, 18, 0, 30)
		nSub.BackgroundTransparency = 1
		nSub.Text = subtitleText
		nSub.TextColor3 = THEME.TextSecondary
		nSub.Font = Enum.Font.Gotham
		nSub.TextSize = 11
		nSub.TextXAlignment = Enum.TextXAlignment.Left
		nSub.TextTruncate = Enum.TextTruncate.AtEnd
		nSub.ZIndex = 93
		nSub.Parent = card

		local timerBg = Instance.new("Frame")
		timerBg.Size = UDim2.new(1, -24, 0, 2)
		timerBg.Position = UDim2.new(0, 18, 1, -6)
		timerBg.BackgroundColor3 = THEME.SliderTrack
		timerBg.BorderSizePixel = 0
		timerBg.ZIndex = 93
		timerBg.Parent = card
		addCorner(timerBg, UDim.new(1, 0))

		local timerFill = Instance.new("Frame")
		timerFill.Size = UDim2.fromScale(1, 1)
		timerFill.BackgroundColor3 = style.accent
		timerFill.BorderSizePixel = 0
		timerFill.ZIndex = 94
		timerFill.Parent = timerBg
		addCorner(timerFill, UDim.new(1, 0))

		local entry = { wrapper = wrapper, card = card, dismissed = false }
		table.insert(State.activeNotifications, entry)

		S.Tween:Create(
			card,
			TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Position = UDim2.fromOffset(0, 0) }
		):Play()

		S.Tween:Create(
			timerFill,
			TweenInfo.new(Settings.NotificationDuration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, 0, 1, 0) }
		):Play()

		task.delay(Settings.NotificationDuration, function()
			if not State.isDestroyed then
				Mod.dismissNotification(entry)
			end
		end)
	end
end

-- === АНИМИРОВАННОЕ НЕБО ===
do
	local PALETTE = {
		{ atmo = Color3.fromRGB(162, 102, 255), decay = Color3.fromRGB(48, 18, 92), cloud = Color3.fromRGB(204, 152, 255), amb = Color3.fromRGB(78, 56, 118), top = Color3.fromRGB(178, 118, 255) },
		{ atmo = Color3.fromRGB(82, 198, 255), decay = Color3.fromRGB(18, 56, 112), cloud = Color3.fromRGB(154, 232, 255), amb = Color3.fromRGB(54, 92, 126), top = Color3.fromRGB(102, 212, 255) },
		{ atmo = Color3.fromRGB(255, 116, 182), decay = Color3.fromRGB(104, 28, 78), cloud = Color3.fromRGB(255, 178, 214), amb = Color3.fromRGB(114, 66, 98), top = Color3.fromRGB(255, 138, 194) },
		{ atmo = Color3.fromRGB(98, 116, 248), decay = Color3.fromRGB(20, 24, 72), cloud = Color3.fromRGB(148, 168, 255), amb = Color3.fromRGB(52, 62, 114), top = Color3.fromRGB(112, 132, 255) }
	}

	local function samplePalette(t)
		local n = #PALETTE
		local scaled = t % n
		local iA = math.floor(scaled) + 1
		local iB = (iA % n) + 1
		local alpha = (1 - math.cos((scaled - math.floor(scaled)) * math.pi)) * 0.5
		local a, b = PALETTE[iA], PALETTE[iB]
		return {
			atmo = a.atmo:Lerp(b.atmo, alpha),
			decay = a.decay:Lerp(b.decay, alpha),
			cloud = a.cloud:Lerp(b.cloud, alpha),
			amb = a.amb:Lerp(b.amb, alpha),
			top = a.top:Lerp(b.top, alpha)
		}
	end

	function Mod.disableSky()
		if not State.skyActive then return end
		State.skyActive = false

		for _, key in ipairs({ "customSky", "customAtmosphere", "customBloom", "customClouds" }) do
			if State[key] then
				State[key]:Destroy()
				State[key] = nil
			end
		end

		for _, obj in ipairs(State.savedLightingObjects) do
			if obj then pcall(function() obj.Parent = S.Lighting end) end
		end
		table.clear(State.savedLightingObjects)

		for _, entry in ipairs(State.savedTerrainClouds) do
			if entry.obj and entry.obj.Parent then
				pcall(function() entry.obj.Enabled = entry.wasEnabled end)
			end
		end
		table.clear(State.savedTerrainClouds)

		if State.savedLightingProps then
			local p = State.savedLightingProps
			S.Lighting.ClockTime = p.ClockTime
			S.Lighting.GeographicLatitude = p.GeographicLatitude
			S.Lighting.Brightness = p.Brightness
			S.Lighting.Ambient = p.Ambient
			S.Lighting.OutdoorAmbient = p.OutdoorAmbient
			S.Lighting.ColorShift_Top = p.ColorShift_Top
			S.Lighting.ColorShift_Bottom = p.ColorShift_Bottom
			State.savedLightingProps = nil
		end
	end

	function Mod.enableSky()
		if State.skyActive or State.isDestroyed then return end
		State.skyActive = true

		State.savedLightingProps = {
			ClockTime = S.Lighting.ClockTime,
			GeographicLatitude = S.Lighting.GeographicLatitude,
			Brightness = S.Lighting.Brightness,
			Ambient = S.Lighting.Ambient,
			OutdoorAmbient = S.Lighting.OutdoorAmbient,
			ColorShift_Top = S.Lighting.ColorShift_Top,
			ColorShift_Bottom = S.Lighting.ColorShift_Bottom
		}

		for _, child in ipairs(S.Lighting:GetChildren()) do
			if child:IsA("Sky") or child:IsA("Atmosphere") then
				table.insert(State.savedLightingObjects, child)
				child.Parent = nil
			end
		end

		local sky = Instance.new("Sky")
		sky.Name = "RoblavanAnimatedSky"
		sky.StarCount = 5000
		sky.CelestialBodiesShown = true
		sky.SunAngularSize = 18
		sky.MoonAngularSize = 14
		sky.Parent = S.Lighting
		State.customSky = sky

		local atmo = Instance.new("Atmosphere")
		atmo.Name = "RoblavanAnimatedAtmosphere"
		atmo.Density = 0.34
		atmo.Offset = 0.25
		atmo.Glare = 0.45
		atmo.Haze = 2.1
		atmo.Parent = S.Lighting
		State.customAtmosphere = atmo

		local bloom = Instance.new("BloomEffect")
		bloom.Name = "RoblavanAnimatedBloom"
		bloom.Intensity = 0.42
		bloom.Size = 24
		bloom.Threshold = 1.15
		bloom.Parent = S.Lighting
		State.customBloom = bloom

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			for _, child in ipairs(terrain:GetChildren()) do
				if child:IsA("Clouds") then
					table.insert(State.savedTerrainClouds, { obj = child, wasEnabled = child.Enabled })
					child.Enabled = false
				end
			end

			local clouds = Instance.new("Clouds")
			clouds.Name = "RoblavanAnimatedClouds"
			clouds.Cover = 0.54
			clouds.Density = 0.58
			clouds.Enabled = true
			clouds.Parent = terrain
			State.customClouds = clouds
		end
	end

	function Mod.updateSky(dt)
		if not State.skyActive or State.isDestroyed then return end
		State.skyTime += dt * Settings.SkySpeed
		local t = State.skyTime
		local c = samplePalette(t * 0.22)
		if Settings.SkyColor then
			local color = Settings.SkyColor
			c = {
				atmo = color:Lerp(Color3.new(1, 1, 1), 0.12),
				decay = color:Lerp(Color3.new(0, 0, 0), 0.68),
				cloud = color:Lerp(Color3.new(1, 1, 1), 0.38),
				amb = color:Lerp(Color3.new(0, 0, 0), 0.50),
				top = color
			}
		end

		S.Lighting.ClockTime = (24 + math.sin(t * 0.16) * 5.6) % 24
		S.Lighting.GeographicLatitude = 22 + math.cos(t * 0.11) * 28
		S.Lighting.Brightness = 1.35 + math.sin(t * 0.32) * 0.25
		S.Lighting.OutdoorAmbient = c.amb
		S.Lighting.ColorShift_Top = c.top
		S.Lighting.ColorShift_Bottom = c.decay

		if State.customAtmosphere and State.customAtmosphere.Parent then
			State.customAtmosphere.Color = c.atmo
			State.customAtmosphere.Decay = c.decay
			State.customAtmosphere.Density = 0.32 + math.sin(t * 0.45) * 0.05
			State.customAtmosphere.Haze = 1.95 + math.cos(t * 0.35) * 0.45
			State.customAtmosphere.Glare = 0.35 + (math.sin(t * 0.5) * 0.5 + 0.5) * 0.35
		end

		if State.customClouds and State.customClouds.Parent then
			State.customClouds.Color = c.cloud
			State.customClouds.Cover = 0.50 + math.sin(t * 0.24) * 0.14
			State.customClouds.Density = 0.55 + math.cos(t * 0.30) * 0.14
		end

		if State.customSky and State.customSky.Parent then
			pcall(function()
				State.customSky.SkyboxOrientation = Vector3.new(
					math.sin(t * 0.14) * 14,
					(t * 7.5) % 360,
					math.cos(t * 0.12) * 10
				)
			end)
		end
	end
end

-- === ЧАСТИЦЫ ВОКРУГ ЦЕЛИ ===
do
	local function buildSizeSeq(base)
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, base),
			NumberSequenceKeypoint.new(0.55, base * 0.72),
			NumberSequenceKeypoint.new(1, 0)
		})
	end

	function Mod.applyParticleSize()
		if State.activeParticleEmitter and State.activeParticleEmitter.Parent then
			State.activeParticleEmitter.Size = buildSizeSeq(Settings.ParticleSize)
		end
	end

	function Mod.clearParticles()
		if State.activeParticleEmitter then
			State.activeParticleEmitter:Destroy()
			State.activeParticleEmitter = nil
		end
		State.activeParticleModel = nil
	end

	function Mod.updateParticles(target)
		if State.isDestroyed or not Settings.ShowTargetParticles or not target or not target.Part or not target.Part.Parent then
			Mod.clearParticles()
			return
		end

		if State.activeParticleModel == target.Model and State.activeParticleEmitter and State.activeParticleEmitter.Parent then
			return
		end

		Mod.clearParticles()

		local emitter = Instance.new("ParticleEmitter")
		emitter.Name = "RoblavanTargetParticles"
		emitter.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, THEME.Accent),
			ColorSequenceKeypoint.new(0.5, THEME.AccentBright),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 235, 255))
		})
		emitter.Size = buildSizeSeq(Settings.ParticleSize)
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.75, 0.28),
			NumberSequenceKeypoint.new(1, 1)
		})
		emitter.LightEmission = 1
		emitter.LightInfluence = 0
		emitter.Rate = 32
		emitter.Lifetime = NumberRange.new(0.55, 1.05)
		emitter.Speed = NumberRange.new(2.4, 5.2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Drag = 3.5
		emitter.Acceleration = Vector3.new(0, 3.8, 0)
		emitter.RotSpeed = NumberRange.new(-140, 140)
		emitter.ZOffset = 0.5
		emitter.Parent = target.Part

		State.activeParticleEmitter = emitter
		State.activeParticleModel = target.Model
	end
end

-- === ЧАСТИЦЫ В МИРЕ (ЗВЁЗДЫ, КРУЖКИ И Т.Д. ЛЕТАЮТ В ВОЗДУХЕ) ===
do
	local SHAPES = {
		{ key = "Star", label = "Звёзды", kind = "text", glyph = "★" },
		{ key = "Circle", label = "Кружки", kind = "circle" },
		{ key = "Ring", label = "Кольца", kind = "ring" },
		{ key = "Diamond", label = "Ромбы", kind = "diamond" },
		{ key = "Spark", label = "Искры", kind = "text", glyph = "✦" },
		{ key = "Heart", label = "Сердечки", kind = "text", glyph = "♥" },
		{ key = "Snow", label = "Снежинки", kind = "text", glyph = "❄" }
	}
	Mod.WorldShapes = SHAPES

	local COLORS = {
		THEME.Accent,
		THEME.AccentBright,
		Color3.fromRGB(245, 235, 255),
		Color3.fromRGB(130, 205, 255),
		Color3.fromRGB(255, 170, 220)
	}

	local RADIUS = 70
	local BASE_TRANS = 0.12

	local function randomOffset()
		local v = Vector3.new(math.random() * 2 - 1, math.random() * 2 - 1, math.random() * 2 - 1)
		if v.Magnitude < 0.05 then v = Vector3.new(0, 1, 0) end
		return v.Unit * RADIUS * (0.12 + 0.88 * (math.random() ^ (1 / 3)))
	end

	local function getSelectedShapes()
		local list = {}
		for _, def in ipairs(SHAPES) do
			if Settings.WorldParticleShapes[def.key] then
				table.insert(list, def)
			end
		end
		return list
	end

	local function ensureAnchor()
		if State.worldAnchor and State.worldAnchor.Parent then
			return State.worldAnchor
		end
		local a = Instance.new("Part")
		a.Name = "RoblavanWorldFX"
		a.Anchored = true
		a.CanCollide = false
		a.CanQuery = false
		a.CanTouch = false
		a.Transparency = 1
		a.Size = Vector3.new(0.2, 0.2, 0.2)
		a.CastShadow = false
		a.Parent = workspace
		State.worldAnchor = a
		return a
	end

	local function createParticle(def, anchor, camPos)
		local size = Settings.WorldParticleSize * (0.6 + math.random() * 0.8)

		local bb = Instance.new("BillboardGui")
		bb.Adornee = anchor
		bb.Size = UDim2.fromScale(size, size)
		bb.AlwaysOnTop = false
		bb.LightInfluence = 0
		bb.MaxDistance = RADIUS + 30
		bb.Active = false
		bb.ClipsDescendants = false
		bb.Parent = anchor

		local colorIndex = math.random(1, #COLORS)
		local color = colorIndex == 1 and THEME.Accent or (colorIndex == 2 and THEME.AccentBright or COLORS[colorIndex])
		local obj, setTrans
		local spin = false

		if def.kind == "text" then
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.AnchorPoint = Vector2.new(0.5, 0.5)
			lbl.Position = UDim2.fromScale(0.5, 0.5)
			lbl.BackgroundTransparency = 1
			lbl.Text = def.glyph
			lbl.TextColor3 = color
			lbl.TextScaled = true
			lbl.Font = Enum.Font.GothamBold
			lbl.Parent = bb
			obj = lbl
			spin = true
			setTrans = function(t) lbl.TextTransparency = t end
		elseif def.kind == "circle" then
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(0.7, 0.7)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.Parent = bb
			addCorner(f, UDim.new(1, 0))
			obj = f
			setTrans = function(t) f.BackgroundTransparency = t end
		elseif def.kind == "ring" then
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(0.8, 0.8)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.BackgroundTransparency = 1
			f.BorderSizePixel = 0
			f.Parent = bb
			addCorner(f, UDim.new(1, 0))
			local st = addStroke(f, color, 2.2, 0)
			obj = f
			setTrans = function(t) st.Transparency = t end
		else -- diamond
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(0.62, 0.62)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(0.5, 0.5)
			f.Rotation = 45
			f.BackgroundColor3 = color
			f.BorderSizePixel = 0
			f.Parent = bb
			addCorner(f, UDim.new(0, 3))
			obj = f
			spin = true
			setTrans = function(t) f.BackgroundTransparency = t end
		end

		setTrans(1)

		return {
			bb = bb,
			obj = obj,
			setTrans = setTrans,
			spin = spin,
			sizeMul = size / math.max(Settings.WorldParticleSize, 0.01),
			pos = camPos + randomOffset(),
			vel = Vector3.new(math.random() * 2 - 1, 0.1 + math.random() * 0.9, math.random() * 2 - 1) * 1.6,
			phase = math.random() * math.pi * 2,
			freq = 0.4 + math.random() * 0.9,
			rot0 = math.random() * 360,
			rotSpeed = (math.random() - 0.5) * 120,
			age = 0
		}
	end

	function Mod.clearWorldParticles()
		for _, p in ipairs(State.worldParticles) do
			if p.bb then p.bb:Destroy() end
		end
		table.clear(State.worldParticles)
		if State.worldAnchor then
			State.worldAnchor:Destroy()
			State.worldAnchor = nil
		end
	end

	local function rebuild(camPos)
		for _, p in ipairs(State.worldParticles) do
			if p.bb then p.bb:Destroy() end
		end
		table.clear(State.worldParticles)

		local shapes = getSelectedShapes()
		if #shapes == 0 then return end

		local anchor = ensureAnchor()
		for i = 1, Settings.WorldParticleCount do
			local def = shapes[((i - 1) % #shapes) + 1]
			table.insert(State.worldParticles, createParticle(def, anchor, camPos))
		end
		State.worldLastSize = Settings.WorldParticleSize
	end

	function Mod.updateWorldParticles(dt)
		if State.isDestroyed then return end

		if not Settings.WorldParticlesEnabled then
			if #State.worldParticles > 0 or State.worldAnchor then
				Mod.clearWorldParticles()
			end
			return
		end

		local cam = workspace.CurrentCamera
		if not cam then return end
		local camPos = cam.CFrame.Position

		if State.worldDirty then
			State.worldDirty = false
			rebuild(camPos)
		end

		if #State.worldParticles == 0 then return end

		local anchor = ensureAnchor()
		anchor.CFrame = CFrame.new(camPos)

		State.worldTime += dt
		local t = State.worldTime
		local speed = Settings.WorldParticleSpeed
		local sizeChanged = State.worldLastSize ~= Settings.WorldParticleSize
		if sizeChanged then State.worldLastSize = Settings.WorldParticleSize end

		for _, p in ipairs(State.worldParticles) do
			p.age += dt

			local wobble = Vector3.new(
				math.sin(t * p.freq + p.phase),
				math.cos(t * p.freq * 0.8 + p.phase),
				math.sin(t * p.freq * 0.6 + p.phase * 2)
			) * 0.9
			p.pos += (p.vel + wobble) * dt * speed

			local offset = p.pos - camPos
			local dist = offset.Magnitude

			if dist > RADIUS then
				-- Улетела далеко — появляется заново рядом (на невидимом краю плавно проявится)
				p.pos = camPos + randomOffset()
				p.age = 0
				offset = p.pos - camPos
				dist = offset.Magnitude
			end

			local edgeFade = math.clamp((RADIUS - dist) / (RADIUS * 0.3), 0, 1)
			local nearFade = math.clamp((dist - 2) / 6, 0, 1)
			local ageFade = math.clamp(p.age / 1.2, 0, 1)
			local vis = edgeFade * nearFade * ageFade

			p.setTrans(1 - (1 - BASE_TRANS) * vis)
			p.bb.StudsOffsetWorldSpace = offset

			if p.spin then
				p.obj.Rotation = (p.rot0 + t * p.rotSpeed) % 360
			end

			if sizeChanged then
				local s = Settings.WorldParticleSize * p.sizeMul
				p.bb.Size = UDim2.fromScale(s, s)
			end
		end
	end
end

-- === ЭКИПИРОВКА СЛОТОВ, ПРЕДМЕТОВ ПО ИМЕНИ И УПРАВЛЕНИЕ МЫШЬЮ ===
do
	function Mod.pressSlotKey(slotNum, useOSKey)
		local keyCode = SLOT_TO_KEYCODE[slotNum]
		if not keyCode then return false end

		if useOSKey and type(keypress) == "function" and type(keyrelease) == "function" then
			local vk = SLOT_TO_VK[slotNum]
			if vk then
				local ok = pcall(function()
					keypress(vk)
					task.wait(0.04)
					keyrelease(vk)
				end)
				if ok then return true end
			end
		end

		if S.VIM then
			local ok = pcall(function()
				S.VIM:SendKeyEvent(true, keyCode, false, game)
				task.wait(0.04)
				S.VIM:SendKeyEvent(false, keyCode, false, game)
			end)
			if ok then return true end
		end

		return false
	end

	function Mod.equipSlotItem(slotNum)
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return false end

		Mod.refreshHotbarTools()
		local slotIdx = (slotNum == 0) and 10 or slotNum
		local targetTool = State.hotbarTools[slotIdx]
		local toolBefore = char:FindFirstChildOfClass("Tool")

		if targetTool and targetTool == toolBefore then
			return true
		end

		Mod.pressSlotKey(slotNum, false)
		task.wait(0.06)

		local toolAfter = char:FindFirstChildOfClass("Tool")
		if toolAfter ~= toolBefore then
			return true
		end

		if targetTool and targetTool.Parent then
			pcall(function() hum:EquipTool(targetTool) end)
			task.wait(0.04)
			if char:FindFirstChildOfClass("Tool") == targetTool then
				return true
			end
		end

		if Mod.pressSlotKey(slotNum, true) then
			task.wait(0.05)
			return true
		end

		return false
	end

	function Mod.findToolByName(nameQuery)
		local query = string.lower(tostring(nameQuery or ""))
		if query == "" then return nil end

		local char = LocalPlayer.Character
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
		local containers = {}
		if char then table.insert(containers, char) end
		if bp then table.insert(containers, bp) end

		local partialMatch = nil

		for _, container in ipairs(containers) do
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") then
					local lowerName = string.lower(item.Name)
					if lowerName == query then
						return item
					elseif not partialMatch and string.find(lowerName, query, 1, true) then
						partialMatch = item
					end
				end
			end
		end

		return partialMatch
	end

	function Mod.equipItemByName(nameQuery)
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then return false end

		local tool = Mod.findToolByName(nameQuery)
		if tool then
			if tool.Parent == char then
				return true
			end
			pcall(function() hum:EquipTool(tool) end)
			task.wait(0.04)
			if char:FindFirstChildOfClass("Tool") == tool then
				return true
			end
		end

		local query = string.lower(tostring(nameQuery or ""))
		for _, gui in ipairs(PlayerGui:GetChildren()) do
			if gui.Name ~= "RoblavanGUI" then
				for _, desc in ipairs(gui:GetDescendants()) do
					if (desc:IsA("TextLabel") or desc:IsA("TextButton")) and desc.Text then
						if string.find(string.lower(desc.Text), query, 1, true) then
							local parent = desc.Parent
							if parent then
								local digit = string.match(parent.Name, "(%d)")
								if not digit then
									for _, sib in ipairs(parent:GetChildren()) do
										if sib ~= desc and sib:IsA("TextLabel") and string.match(sib.Text, "^%d$") then
											digit = sib.Text
											break
										end
									end
								end
								if digit then
									local slotNum = tonumber(digit)
									if slotNum ~= nil and SLOT_TO_KEYCODE[slotNum] then
										Mod.pressSlotKey(slotNum, false)
										task.wait(0.04)
										return true
									end
								end
							end
						end
					end
				end
			end
		end

		return false
	end

	function Mod.holdRMB()
		if State.isDestroyed then return end
		State.isHoldingRMB = true

		if S.VIM and not State.rmbPressedVIM then
			local cx, cy = Mod.getClickCoords()
			local ok = pcall(function()
				S.VIM:SendMouseButtonEvent(cx, cy, 1, true, game, 0)
			end)
			if ok then
				State.rmbPressedVIM = true
			end
		end

		if not State.rmbPressedOS and type(mouse2press) == "function" and type(mouse2release) == "function" then
			local ok = pcall(mouse2press)
			if ok then
				State.rmbPressedOS = true
			end
		end

		if not State.rmbPressedVIM and not State.rmbPressedOS then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then
				pcall(function() tool:Activate() end)
			end
		end
	end

	function Mod.releaseRMB()
		local wasHolding = State.isHoldingRMB or State.rmbPressedVIM or State.rmbPressedOS
		State.isHoldingRMB = false

		if State.rmbPressedVIM and S.VIM then
			local cx, cy = Mod.getClickCoords()
			pcall(function()
				S.VIM:SendMouseButtonEvent(cx, cy, 1, false, game, 0)
			end)
		end
		State.rmbPressedVIM = false

		if State.rmbPressedOS and type(mouse2release) == "function" then
			pcall(mouse2release)
		end
		State.rmbPressedOS = false

		return wasHolding
	end

	function Mod.clickRMB(holdTime)
		if State.isDestroyed then return end
		local originalMouseBehavior = S.UIS.MouseBehavior
		local originalMouseIcon = S.UIS.MouseIconEnabled
		local usedVIM = false
		local usedOS = false

		if S.VIM then
			local cx, cy = Mod.getClickCoords()
			local ok = pcall(function()
				S.VIM:SendMouseButtonEvent(cx, cy, 1, true, game, 0)
			end)
			if ok then usedVIM = true end
		end

		if not usedVIM and type(mouse2press) == "function" and type(mouse2release) == "function" then
			if pcall(mouse2press) then usedOS = true end
		elseif not usedVIM and type(mouse2click) == "function" then
			pcall(mouse2click)
			task.wait(holdTime or 0.05)
			if Mode == "MM2" and not State.isDestroyed and not Settings.MenuVisible then
				S.UIS.MouseBehavior = originalMouseBehavior
				S.UIS.MouseIconEnabled = originalMouseIcon
			end
			return
		end

		task.wait(holdTime or 0.05)

		if usedVIM and S.VIM then
			local cx, cy = Mod.getClickCoords()
			pcall(function()
				S.VIM:SendMouseButtonEvent(cx, cy, 1, false, game, 0)
			end)
		end
		if usedOS and type(mouse2release) == "function" then
			pcall(mouse2release)
		end

		if not usedVIM and not usedOS then
			local char = LocalPlayer.Character
			local tool = char and char:FindFirstChildOfClass("Tool")
			if tool then pcall(function() tool:Activate() end) end
		end
		if Mode == "MM2" and not State.isDestroyed and not Settings.MenuVisible then
			S.UIS.MouseBehavior = originalMouseBehavior
			S.UIS.MouseIconEnabled = originalMouseIcon
		end
	end

	function Mod.pressLMB(holdTime)
		if State.isDestroyed then return end

		if type(mouse1press) == "function" and type(mouse1release) == "function" then
			mouse1press()
			task.wait(holdTime)
			mouse1release()
			return
		elseif type(mouse1click) == "function" then
			mouse1click()
			task.wait(holdTime)
			return
		end

		if S.VIM then
			local cx, cy = Mod.getClickCoords()
			local ok = pcall(function()
				S.VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 0)
				task.wait(holdTime)
				S.VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 0)
			end)
			if ok then return end
		end

		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then tool:Activate() end
		task.wait(holdTime)
	end
end

-- === АВТО ПОЕДАНИЕ ===
do
	function Mod.restorePreviousItem()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local bp = LocalPlayer:FindFirstChildOfClass("Backpack")

		local prevTool = State.prevToolBeforeEat
		local prevSlot = State.prevSlotBeforeEat
		local hadTool = State.hadToolBeforeEat

		State.prevToolBeforeEat = nil
		State.prevSlotBeforeEat = nil
		State.hadToolBeforeEat = false

		if not char or not hum or hum.Health <= 0 then return end

		if prevTool and prevTool.Parent then
			if prevTool.Parent == bp then
				pcall(function() hum:EquipTool(prevTool) end)
				task.wait(0.03)
				if char:FindFirstChildOfClass("Tool") == prevTool then return end
			elseif prevTool.Parent == char then
				return
			end
		end

		if prevSlot ~= nil and prevSlot ~= Settings.AutoEatSlot then
			Mod.equipSlotItem(prevSlot)
			return
		end

		if not hadTool then
			pcall(function() hum:UnequipTools() end)
		end
	end

	function Mod.stopAutoEat(shouldRestore)
		if not State.isAutoEating and not State.isHoldingRMB then return end
		State.isAutoEating = false
		State.isSwitchingSlot = false
		Mod.releaseRMB()

		if shouldRestore and not State.isDestroyed then
			Mod.addLog("Еда", "HP выше порога — возврат предмета", "on")
			task.spawn(function()
				task.wait(0.05)
				if not State.isAutoEating and not State.isDestroyed then
					Mod.restorePreviousItem()
				end
			end)
		else
			State.prevToolBeforeEat = nil
			State.prevSlotBeforeEat = nil
			State.hadToolBeforeEat = false
		end
	end

	function Mod.startAutoEat(currentHp, maxHp)
		if State.isAutoEating or State.isSwitchingSlot or State.isDestroyed then return end
		State.isAutoEating = true
		State.isSwitchingSlot = true

		local char = LocalPlayer.Character
		local curTool = char and char:FindFirstChildOfClass("Tool")
		State.prevToolBeforeEat = curTool
		State.hadToolBeforeEat = (curTool ~= nil)
		State.prevSlotBeforeEat = State.lastManualSlot

		Mod.addLog(
			"Еда",
			string.format("HP %d/%d ≤ %d -> слот %d (ПКМ)", math.floor(currentHp + 0.5), math.floor(maxHp + 0.5), Settings.AutoEatHP, Settings.AutoEatSlot),
			"combat"
		)

		task.spawn(function()
			local ok = pcall(function()
				local waitAttack = os.clock()
				while State.isAttacking and os.clock() - waitAttack < 0.25 do
					task.wait(0.02)
				end

				if State.isDestroyed or not State.isAutoEating or not Settings.AutoEatEnabled then
					return
				end

				Mod.equipSlotItem(Settings.AutoEatSlot)
				task.wait(0.12)

				if State.isDestroyed or not State.isAutoEating or not Settings.AutoEatEnabled then
					return
				end

				local c = LocalPlayer.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 or h.Health > Settings.AutoEatHP then
					return
				end

				State.lastEatPulseTime = os.clock()
				Mod.holdRMB()
			end)

			State.isSwitchingSlot = false

			if not ok or State.isDestroyed or not Settings.AutoEatEnabled then
				Mod.stopAutoEat(true)
			else
				local c = LocalPlayer.Character
				local h = c and c:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 or h.Health > Settings.AutoEatHP then
					Mod.stopAutoEat(true)
				end
			end
		end)
	end

	function Mod.updateAutoEat()
		if State.isClickPearl or State.isElytraAction then return end
		if State.isAutoTotem then
			if State.isAutoEating then Mod.stopAutoEat(false) end
			return
		end
		if not Settings.AutoEatEnabled or State.isDestroyed then
			if State.isAutoEating or State.isHoldingRMB then
				Mod.stopAutoEat(true)
			end
			return
		end

		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		if not hum or hum.Health <= 0 then
			if State.isAutoEating or State.isHoldingRMB then
				Mod.stopAutoEat(false)
			end
			return
		end

		if hum.Health <= Settings.AutoEatHP then
			if not State.isAutoEating then
				Mod.startAutoEat(hum.Health, hum.MaxHealth)
			elseif not State.isSwitchingSlot then
				if not State.isHoldingRMB then
					Mod.holdRMB()
					State.lastEatPulseTime = os.clock()
				elseif os.clock() - State.lastEatPulseTime > 2.2 then
					State.lastEatPulseTime = os.clock()
					task.spawn(function()
						if State.isDestroyed or not State.isAutoEating or not Settings.AutoEatEnabled then return end
						Mod.releaseRMB()
						Mod.equipSlotItem(Settings.AutoEatSlot)
						task.wait(0.08)
						if not State.isDestroyed and State.isAutoEating and Settings.AutoEatEnabled then
							Mod.holdRMB()
						end
					end)
				end
			end
		else
			if State.isAutoEating or State.isHoldingRMB then
				Mod.stopAutoEat(true)
			end
		end
	end
end

-- === БОЕВАЯ ЛОГИКА, ПРОВЕРКА СТЕН И АВТО БУЛАВА (С РЕЖИМОМ ВАН ШОТ) ===
do
	local function isAirborne(hum, root)
		if not hum or not root then return false end
		local st = hum:GetState()
		return st == Enum.HumanoidStateType.Jumping
			or st == Enum.HumanoidStateType.Freefall
			or math.abs(root.AssemblyLinearVelocity.Y) > 2
	end

	local function reliableJump()
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then return false end
		hum.Jump = false
		hum.Jump = true
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
		-- Дополнительный сигнал штатному управлению игры, если оно игнорирует Humanoid.Jump.
		if not S.UIS:IsKeyDown(Enum.KeyCode.Space) then
			task.spawn(function()
				if S.VIM then
					local pressed = pcall(function() S.VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game) end)
					if pressed then
						task.wait(0.08)
						pcall(function() S.VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game) end)
						return
					end
				end
				if type(keypress) == "function" and type(keyrelease) == "function" and pcall(keypress, 0x20) then
					task.wait(0.08)
					pcall(keyrelease, 0x20)
				end
			end)
		end

		task.spawn(function()
			for _ = 1, 4 do
				if State.isDestroyed then return end
				S.Run.Heartbeat:Wait()
				if hum and hum.Parent and hum.Health > 0 then
					hum.Jump = true
				end
			end
		end)
		return true
	end

	local function waitUntilLanding(checkWaitJumpFlag, isOneShotDrop, targetModel)
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not root then return false end

		local rayParams = RaycastParams.new()
		rayParams.FilterDescendantsInstances = { char }
		rayParams.FilterType = Enum.RaycastFilterType.Exclude

		local hip = (hum.HipHeight > 0) and hum.HipHeight or 2
		local baseRayLen = hip + (root.Size.Y * 0.5) + 1.8

		local leftGround = isOneShotDrop == true
		if not isOneShotDrop then
			local t0 = os.clock()
			while os.clock() - t0 < 0.35 do
				if State.isDestroyed or not Settings.AttackEnabled or State.isAutoEating or State.isHoldingRMB or State.isAutoTotem then
					return false
				end
				if checkWaitJumpFlag and not Settings.WaitAndJumpEnabled then
					return false
				end
				if isAirborne(hum, root) then
					leftGround = true
					break
				end
				S.Run.Heartbeat:Wait()
			end
		else
			S.Run.Heartbeat:Wait()
		end
		if not leftGround then return false end

		local maxFallTime = isOneShotDrop and 6.0 or 1.50
		local t1 = os.clock()
		local falling = false
		local lastFollowTime = t1

		while os.clock() - t1 < maxFallTime do
			if State.isDestroyed or not Settings.AttackEnabled or State.isAutoEating or State.isHoldingRMB or State.isAutoTotem then
				return false
			end
			if checkWaitJumpFlag and not Settings.WaitAndJumpEnabled then
				return false
			end
			if isOneShotDrop and not Settings.AutoMaceEnabled then
				return false
			end
			if not hum.Parent or hum.Health <= 0 or not root.Parent then
				return false
			end

			-- Ван шот: пока падаем, держим X/Z над целью (высоту не трогаем).
			-- После приземления цикл завершается — координаты снова обычные, можно ходить.
			if isOneShotDrop and targetModel and targetModel.Parent and not Mod.isFriendModel(targetModel) then
				local now = os.clock()
				local followDt = math.clamp(now - lastFollowTime, 0, 0.1)
				lastFollowTime = now
				local trk = targetModel:FindFirstChild("HumanoidRootPart") or targetModel:FindFirstChild("Head")
				if trk then
					local p = root.Position
					-- Корректируем только горизонтальную скорость: CFrame каждый кадр
					-- сбрасывал физику и мог удерживать персонажа в воздухе.
					local delta = trk.Position - p
					local horizontal = Vector3.new(delta.X, 0, delta.Z)
					if horizontal.Magnitude > 0.05 then
						-- Перемещаемся к цели ограниченными шагами, сохраняя скорость падения.
						local step = math.min(horizontal.Magnitude, 80 * followDt)
						local velocity = root.AssemblyLinearVelocity
						root.CFrame += horizontal.Unit * step
						root.AssemblyLinearVelocity = velocity
					end
				end
			end

			local velY = root.AssemblyLinearVelocity.Y
			local st = hum:GetState()
			if velY < -1.5 then
				falling = true
			end

			if falling then
				if st == Enum.HumanoidStateType.Landed or st == Enum.HumanoidStateType.Running then
					return true
				end

				-- Увеличиваем длину луча пропорционально скорости падения, чтобы успеть ударить перед касанием земли
				local dynamicRayLen = isOneShotDrop
					and math.clamp(baseRayLen + math.abs(velY) * 0.065, baseRayLen, 24)
					or baseRayLen

				if not isOneShotDrop and workspace:Raycast(root.Position, Vector3.new(0, -dynamicRayLen, 0), rayParams) then
					return true
				end

				-- Если при падении в режиме Ван шот уже долетели в радиус удара по цели
				if isOneShotDrop and targetModel and targetModel.Parent then
					local tRoot = targetModel:FindFirstChild("HumanoidRootPart") or targetModel:FindFirstChild("Head")
					if tRoot then
						local strikeReach = Settings.MaceStrikeDistance
						local dist3D = (tRoot.Position - root.Position).Magnitude
						if dist3D <= strikeReach then
							return true
						end
					end
				end
			elseif leftGround and (st == Enum.HumanoidStateType.Landed or st == Enum.HumanoidStateType.Running) then
				return true
			end

			S.Run.Heartbeat:Wait()
		end
		return false
	end

	local function rayClear(origin, targetPos, ignoreList)
		local filter = {}
		for _, inst in ipairs(ignoreList) do
			table.insert(filter, inst)
		end

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = true

		local curOrigin = origin
		for _ = 1, 6 do
			local dir = targetPos - curOrigin
			if dir.Magnitude < 0.2 then
				return true
			end
			params.FilterDescendantsInstances = filter
			local res = workspace:Raycast(curOrigin, dir, params)
			if not res then
				return true
			end
			local hit = res.Instance
			if hit and (not hit.CanCollide or hit.Transparency >= 0.95) then
				table.insert(filter, hit)
				curOrigin = res.Position + dir.Unit * 0.05
			else
				return false
			end
		end

		return false
	end

	function Mod.hasLineOfSight(target)
		if not Settings.WallCheck then return true end
		if not target or not target.Model or not target.Part then return false end

		local char = LocalPlayer.Character
		if not char then return false end

		local myOriginPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
		if not myOriginPart then return false end

		local ignore = { char, target.Model }
		local origin = myOriginPart.Position

		if rayClear(origin, target.Part.Position, ignore) then
			return true
		end

		local targetHead = target.Model:FindFirstChild("Head")
		if targetHead and targetHead ~= target.Part then
			if rayClear(origin, targetHead.Position, ignore) then
				return true
			end
		end

		return false
	end

	-- Проверка: модель принадлежит игроку из списка друзей (Click Friend)
	function Mod.isFriendModel(model)
		if not model then return false end
		local plr = S.Players:GetPlayerFromCharacter(model)
		return plr ~= nil and State.friends[plr.UserId] ~= nil
	end

	function Mod.validateTarget(model, maxDist)
		local char = LocalPlayer.Character
		if not char or not model or model == char or not model.Parent then return nil end

		-- Друзья полностью исключены из любых целей (атака, булава, HUD, частицы)
		local plr = S.Players:GetPlayerFromCharacter(model)
		if plr and State.friends[plr.UserId] then return nil end

		local myRoot = char:FindFirstChild("HumanoidRootPart")
		local myHum = char:FindFirstChildOfClass("Humanoid")
		if not myRoot or not myHum or myHum.Health <= 0 then return nil end

		local hum = model:FindFirstChildOfClass("Humanoid")
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
		if not hum or hum.Health <= 0 or not root then return nil end

		local dist = (root.Position - myRoot.Position).Magnitude
		if dist > maxDist then return nil end

		return {
			Part = root,
			Model = model,
			Humanoid = hum,
			Name = plr and plr.Name or model.Name,
			UserId = plr and plr.UserId or 0,
			Distance = dist
		}
	end

	function Mod.stopPursuit()
		Mod.setPursuitSprint(false)
		State.pursuitProgressPosition = nil
		State.pursuitProgressTime = nil
		State.pursuitModel = nil
		if not State.pursuingTarget then return end
		State.pursuingTarget = false
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if hum and root then
			hum:Move(Vector3.zero, false)
			hum:MoveTo(root.Position)
		end
	end
	function Mod.setPursuitSprint(enabled)
		if enabled then
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if not hum or hum.Health <= 0 then return end
			if State.pursuitSpeedHumanoid ~= hum then
				Mod.setPursuitSprint(false)
				State.pursuitSpeedHumanoid = hum
				State.pursuitSavedSpeed = hum.WalkSpeed
			end
			local speed = Settings.PursuitSpeed
			if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
			State.pursuitAppliedSpeed = speed
		else
			local hum, speed, applied = State.pursuitSpeedHumanoid, State.pursuitSavedSpeed, State.pursuitAppliedSpeed
			State.pursuitSpeedHumanoid, State.pursuitSavedSpeed = nil, nil
			State.pursuitAppliedSpeed = nil
			if hum and hum.Parent and speed and hum.WalkSpeed == applied then hum.WalkSpeed = speed end
		end
	end
	function Mod.jumpForPursuit()
		return reliableJump()
	end

	function Mod.getLockedOrNearestTarget(maxDist)
		if State.lockedTargetModel then
			local alive = Mod.validateTarget(State.lockedTargetModel, math.huge)
			if alive and alive.Distance > maxDist and not State.isMacing then
				State.targetOutSince = State.targetOutSince or os.clock()
				if os.clock() - State.targetOutSince >= Settings.TargetWait then
					alive = nil
				end
			elseif alive and alive.Distance <= maxDist then
				State.targetOutSince = nil
			end
			if alive then
				if Settings.AutoMaceEnabled then
					local reach = math.min(Settings.MaceDistance, maxDist)
					if alive.Distance > reach and not State.isAutoEating and not State.isHoldingRMB and not State.isAutoTotem and not Settings.FreecamEnabled and not Settings.FakePingEnabled then
						State.pursuitModel = alive.Model
						State.pursuingTarget = true
						local char = LocalPlayer.Character
						local hum = char and char:FindFirstChildOfClass("Humanoid")
						if hum and os.clock() - State.lastPursuitTime >= 0.25 then
							State.lastPursuitTime = os.clock()
							State.pursuingTarget = true
							hum:MoveTo(alive.Part.Position)
						end
					else
						Mod.stopPursuit()
					end
					return alive.Distance <= maxDist and alive or nil
				end
				if alive.Distance > 4 and not Settings.AutoCrystalEnabled and not State.isCrystalling and not State.isAutoEating and not State.isHoldingRMB and not State.isAutoTotem and not Settings.FreecamEnabled and not Settings.FakePingEnabled then
					State.pursuitModel = alive.Model
					State.pursuingTarget = true
					local char = LocalPlayer.Character
					local hum = char and char:FindFirstChildOfClass("Humanoid")
					if hum and os.clock() - State.lastPursuitTime >= 0.25 then
						State.lastPursuitTime = os.clock()
						State.pursuingTarget = true
						hum:MoveTo(alive.Part.Position)
					end
				else
					Mod.stopPursuit()
				end
				if alive.Distance <= maxDist then
					State.targetOutSince = nil
					return alive
				end
				State.targetOutSince = State.targetOutSince or os.clock()
				if os.clock() - State.targetOutSince < Settings.TargetWait then return nil end
			end
			Mod.stopPursuit()
			State.lockedTargetModel = nil
			State.targetOutSince = nil
		end

		if not LocalPlayer.Character then return nil end

		local best = nil
		local shortest = maxDist
		local seen = {}

		local function consider(model)
			if not model or seen[model] then return end
			seen[model] = true
			local info = Mod.validateTarget(model, shortest)
			if info then
				shortest = info.Distance
				best = info
			end
		end

		for _, plr in ipairs(S.Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				consider(plr.Character)
			end
		end
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Model") then
				consider(obj)
			end
		end

		if best then
			State.lockedTargetModel = best.Model
			-- Сразу запускаем преследование, если цель вне дистанции булавы.
			return Mod.getLockedOrNearestTarget(maxDist)
		end
		return best
	end

	local function flickHitTarget(target)
		local cam = workspace.CurrentCamera
		local savedCF = cam.CFrame
		local savedType = cam.CameraType
		State.savedCamCFrame = savedCF
		State.savedCamType = savedType

		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(savedCF.Position, target.Part.Position)

		S.Run.RenderStepped:Wait()
		if State.isDestroyed then return end

		Mod.pressLMB(Settings.FlickDuration)

		if not State.isDestroyed then
			cam.CFrame = savedCF
			cam.CameraType = savedType
			State.savedCamCFrame = nil
			State.savedCamType = nil
		end
	end

	function Mod.performFlickAttack(initialTarget)
		if State.isDestroyed then return end
		State.isAttacking = true
		State.lastAttackTime = os.clock()

		local ok = pcall(function()
			local target = initialTarget
			if State.isDestroyed or not Settings.AttackEnabled or Settings.AutoMaceEnabled or Settings.AutoCrystalEnabled or State.isAutoEating or State.isAutoTotem then return end
			if not Mod.equipItemByName("Netherite Sword") then
				if os.clock() - (State.lastSwordWarnTime or -math.huge) >= 3 then
					State.lastSwordWarnTime = os.clock()
					Mod.addLog("Атака", "Netherite Sword не найден или не экипирован", "off")
				end
				return
			end
			if State.isDestroyed or not Settings.AttackEnabled or Settings.AutoMaceEnabled or Settings.AutoCrystalEnabled or State.isAutoEating or State.isAutoTotem then return end
			target = Mod.validateTarget(initialTarget.Model, Settings.Distance)
			if not target then return end

			if Settings.WallCheck and not Mod.hasLineOfSight(target) then
				return
			end

			if Settings.WaitAndJumpEnabled then
				local char = LocalPlayer.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not hum or not root then return end
				-- После предыдущего критического удара сначала дожидаемся земли,
				-- иначе повторная попытка воспринимает оставшееся падение как новый прыжок.
				local groundParams = RaycastParams.new()
				groundParams.FilterType = Enum.RaycastFilterType.Exclude
				groundParams.FilterDescendantsInstances = { char }
				local function onGround()
					if hum.FloorMaterial ~= Enum.Material.Air then return true end
					local length = math.max(hum.HipHeight, 2) + root.Size.Y * 0.5 + 1
					return workspace:Raycast(root.Position, Vector3.new(0, -length, 0), groundParams) ~= nil
						and math.abs(root.AssemblyLinearVelocity.Y) < 3
				end
				local landingDeadline = os.clock() + 2
				while not onGround() and os.clock() < landingDeadline do
					if State.isDestroyed or not Settings.AttackEnabled or not Settings.WaitAndJumpEnabled or State.isAutoTotem or State.isAutoEating or not hum.Parent or hum.Health <= 0 then return end
					S.Run.Heartbeat:Wait()
				end
				if not onGround() then return end
				S.Run.Heartbeat:Wait()

				do
					if Settings.JumpDelay > 0 then
						local w0 = os.clock()
						while os.clock() - w0 < Settings.JumpDelay do
							if State.isDestroyed or not Settings.AttackEnabled or not Settings.WaitAndJumpEnabled or Settings.AutoMaceEnabled or State.isAutoEating or State.isHoldingRMB then
								return
							end
							local chk = Mod.validateTarget(State.lockedTargetModel, Settings.Distance)
							if not chk or (Settings.WallCheck and not Mod.hasLineOfSight(chk)) then
								return
							end
							task.wait(0.03)
						end
					end

					target = Mod.validateTarget(State.lockedTargetModel, Settings.Distance)
					if State.isDestroyed or not Settings.AttackEnabled or Settings.AutoMaceEnabled or State.isAutoEating or State.isHoldingRMB or not target then
						return
					end
					if Settings.WallCheck and not Mod.hasLineOfSight(target) then
						return
					end
					reliableJump()
				end

				if not waitUntilLanding(true, false, nil) or State.isDestroyed or Settings.AutoMaceEnabled or State.isAutoEating or State.isHoldingRMB then
					return
				end

				target = Mod.validateTarget(State.lockedTargetModel, Settings.Distance)
				if State.isDestroyed or not Settings.AttackEnabled or Settings.AutoMaceEnabled or State.isAutoEating or State.isHoldingRMB or not target or not target.Part or not target.Part.Parent then
					return
				end
			end

			if State.isDestroyed or State.isAutoEating or State.isHoldingRMB or State.isAutoTotem then return end
			if Settings.WallCheck and not Mod.hasLineOfSight(target) then return end

			State.lastAttackTime = os.clock()
			flickHitTarget(target)
		end)

		if not ok and not State.isDestroyed then
			local cam = workspace.CurrentCamera
			if cam then cam.CameraType = Enum.CameraType.Custom end
			State.savedCamCFrame = nil
			State.savedCamType = nil
		end

		State.isAttacking = false
	end

	-- === АВТО БУЛАВА (ОБЫЧНЫЙ РЕЖИМ С WIND CHARGE И РЕЖИМ ВАН ШОТ С ТЕЛЕПОРТОМ НА КООРДИНАТЫ ЦЕЛИ) ===
	function Mod.performAutoMace(initialTarget)
		if State.isDestroyed then return end
		State.isMacing = true
		State.isAttacking = true

		local ok = pcall(function()
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local myRoot = char and char:FindFirstChild("HumanoidRootPart")
			if not char or not hum or not myRoot or hum.Health <= 0 then return end

			local triggerDist = math.min(Settings.MaceDistance, Settings.Distance)
			local target = Mod.validateTarget(State.lockedTargetModel, triggerDist) or initialTarget
			if not target or target.Distance > triggerDist then return end
			if Settings.WallCheck and not Mod.hasLineOfSight(target) then return end

			local lockedModel = target.Model
			local useOneShot = Settings.MaceOneShot
			local function startAim()
				local cam = workspace.CurrentCamera
				if not cam then return end
				State.savedCamCFrame = cam.CFrame
				State.savedCamType = cam.CameraType
				State.maceCameraOffset = cam.CFrame.Position - myRoot.Position
				State.maceAimModel = lockedModel
				cam.CameraType = Enum.CameraType.Scriptable
			end

			if useOneShot then
				-- === РЕЖИМ ВАН ШОТ (БЕЗ WIND CHARGE) ===
				local gotMace = Mod.equipItemByName("Breach Mace")
				if not gotMace then
					if os.clock() - State.lastMaceWarnTime > 3 then
						State.lastMaceWarnTime = os.clock()
						Mod.addLog("Булава", "Предмет «Breach Mace» не найден в инвентаре", "off")
					end
					return
				end

				task.wait(0.04)
				if State.isDestroyed or not Settings.AttackEnabled or not Settings.AutoMaceEnabled or State.isAutoEating or State.isAutoTotem then
					return
				end

				startAim()
				-- Телепорт на X/Z цели. Высота: текущая своя + выбранная высота (под цель не подгоняется)
				local fresh = Mod.validateTarget(lockedModel, triggerDist + 5) or target
				local tPos = fresh.Part.Position
				local height = math.clamp(Settings.MaceOneShotHeight, Settings.MinMaceOneShotHeight, Settings.MaxMaceOneShotHeight)
				local rotOnly = myRoot.CFrame - myRoot.CFrame.Position
				myRoot.AssemblyLinearVelocity = Vector3.zero
				myRoot.CFrame = CFrame.new(tPos.X, myRoot.Position.Y + height, tPos.Z) * rotOnly

				Mod.addLog("Булава", string.format("Ван шот: на координаты %s, высота +%dм", target.Name, height), "combat")

				local readyToStrike = waitUntilLanding(false, true, lockedModel)
				if not readyToStrike or State.isDestroyed or not Settings.AttackEnabled or not Settings.AutoMaceEnabled or State.isAutoEating or State.isAutoTotem then
					return
				end
			else
				-- === ОБЫЧНЫЙ РЕЖИМ С WIND CHARGE ===
				local gotWind = Mod.equipItemByName("Wind Charge")
				if not gotWind then
					if os.clock() - State.lastMaceWarnTime > 3 then
						State.lastMaceWarnTime = os.clock()
						Mod.addLog("Булава", "Предмет «Wind Charge» не найден в инвентаре", "off")
					end
					return
				end

				task.wait(0.06)
				if State.isDestroyed or not Settings.AttackEnabled or not Settings.AutoMaceEnabled or State.isAutoEating or State.isAutoTotem then
					return
				end

				local cam = workspace.CurrentCamera
				local savedCF = cam.CFrame
				local savedType = cam.CameraType
				State.savedCamCFrame = savedCF
				State.savedCamType = savedType

				cam.CameraType = Enum.CameraType.Scriptable
				cam.CFrame = CFrame.lookAt(savedCF.Position, myRoot.Position + Vector3.new(0.05, -18, 0))
				S.Run.RenderStepped:Wait()

				if State.isDestroyed then return end

				Mod.clickRMB(0.06)
				task.wait(0.03)

				if not State.isDestroyed then
					cam.CFrame = savedCF
					cam.CameraType = savedType
					State.savedCamCFrame = nil
					State.savedCamType = nil
				end
				if State.isAutoTotem or State.isDestroyed or not Settings.AutoMaceEnabled or not Settings.AttackEnabled then return end
				startAim()

				local gotMace = Mod.equipItemByName("Breach Mace")
				if not gotMace then
					if os.clock() - State.lastMaceWarnTime > 3 then
						State.lastMaceWarnTime = os.clock()
						Mod.addLog("Булава", "Предмет «Breach Mace» не найден в инвентаре", "off")
					end
					return
				end

				Mod.addLog("Булава", "Wind Charge -> Breach Mace (" .. target.Name .. ")", "combat")

				local readyToStrike = waitUntilLanding(false, false, lockedModel)
				if not readyToStrike or State.isDestroyed or not Settings.AttackEnabled or not Settings.AutoMaceEnabled or State.isAutoEating or State.isAutoTotem then
					return
				end
			end

			-- Проверяем, что та же цель осталась рядом перед ударом (и не стала другом)
			local finalTarget = Mod.validateTarget(lockedModel, Settings.MaceStrikeDistance)
			if not finalTarget or not finalTarget.Part or not finalTarget.Part.Parent then
				Mod.addLog("Булава", "Игрок отошёл далеко — удар отменён", "info")
				return
			end

			if Settings.WallCheck and not Mod.hasLineOfSight(finalTarget) then
				Mod.addLog("Булава", "Игрок за стеной — удар отменён", "info")
				return
			end

			Mod.equipItemByName("Breach Mace")

			State.lastMaceTime = os.clock()
			State.lastAttackTime = os.clock()
			if not State.isAutoTotem then Mod.pressLMB(Settings.FlickDuration) end
			Mod.addLog("Булава", (useOneShot and "Ван шот удар по " or "Удар Breach Mace по ") .. finalTarget.Name, "on")
		end)

		State.maceAimModel = nil
		State.maceCameraOffset = nil
		if not State.isDestroyed and State.savedCamType ~= nil then
			local cam = workspace.CurrentCamera
			if cam then
				if State.savedCamCFrame then
					cam.CFrame = CFrame.new(cam.CFrame.Position) * (State.savedCamCFrame - State.savedCamCFrame.Position)
				end
				cam.CameraType = State.savedCamType
			end
			State.savedCamCFrame = nil
			State.savedCamType = nil
		end

		State.lastMaceTime = os.clock()
		State.isMacing = false
		State.isAttacking = false
	end
end

-- === АВТО КРИСТАЛЛЫ ===
function Mod.releaseCrystalFreeze()
	local freeze = State.crystalFreeze
	State.crystalFreeze = nil
	if not freeze then return end
	if freeze.root and freeze.root.Parent then
		freeze.root.Anchored = freeze.anchored
	end
	if freeze.controls then pcall(function() freeze.controls:Enable() end) end
end

function Mod.performAutoCrystal()
	if State.isDestroyed then State.isAttacking, State.isCrystalling = false, false; return end
	State.isAttacking, State.isCrystalling = true, true
	local cam = workspace.CurrentCamera
	local savedCF, savedType = cam and cam.CFrame, cam and cam.CameraType
	local function valid()
		if State.isDestroyed or not Settings.AutoCrystalEnabled or Settings.AutoMaceEnabled
			or State.isAutoTotem or State.isAutoEating or State.isHoldingRMB or Settings.FreecamEnabled or Settings.FakePingEnabled then return nil end
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		return hum and hum.Health > 0 and char:FindFirstChild("HumanoidRootPart") ~= nil
	end
	local ok, err = pcall(function()
		if not cam then return end
		if not valid() then return end
		Mod.stopPursuit()
		State.savedCamCFrame, State.savedCamType = savedCF, savedType
		cam.CameraType = Enum.CameraType.Scriptable
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		local controls
		pcall(function()
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local module = scripts and scripts:FindFirstChild("PlayerModule")
			if module and module:IsA("ModuleScript") then controls = require(module):GetControls() end
		end)
		if not valid() or LocalPlayer.Character ~= char or not root.Parent then return end
		State.crystalFreeze = { root = root, anchored = root.Anchored, controls = controls }
		if controls then pcall(function() controls:Disable() end) end
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { char }
		local top = State.crystalObsidianTop
		if State.crystalObsidianCharacter ~= char or not top or not State.crystalPlacementOrigin or (root.Position - State.crystalPlacementOrigin).Magnitude >= Settings.CrystalReplaceDistance then
		State.crystalObsidianTop = nil
		State.crystalObsidianCharacter = nil
		State.crystalPlacementOrigin = nil
		if not Mod.equipItemByName("Obsidian") then
			Mod.addLog("Кристаллы", "Obsidian не найден", "off")
			return
		end
		if not valid() then return end
		local look = savedCF.LookVector
		local horizontal = Vector3.new(look.X, 0, look.Z)
		if horizontal.Magnitude < 0.1 then horizontal = Vector3.new(1, 0, 0) end
		local castPos = root.Position + horizontal.Unit * Settings.CrystalPlaceDistance
		local ground = workspace:Raycast(castPos + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
		if not ground then Mod.addLog("Кристаллы", "Поверхность рядом не найдена", "info"); return end
		local place = ground.Position
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		local characters = {}
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player.Character then table.insert(characters, player.Character) end
		end
		overlap.FilterDescendantsInstances = characters
		if #workspace:GetPartBoundsInBox(CFrame.new(place + Vector3.new(0, 2, 0)), Vector3.new(3, 4, 3), overlap) > 0 then
			Mod.addLog("Кристаллы", "Место занято игроком — попытка отменена", "info")
			return
		end
		if (place - cam.CFrame.Position).Magnitude < 0.1 then return end
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, place)
		S.Run.RenderStepped:Wait()
		if not valid() then return end
		Mod.clickRMB(0.05)
		task.wait(0.08)
		if not valid() then return end
		local placed = workspace:Raycast(castPos + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), params)
		top = (placed and placed.Position.Y > place.Y + 0.3) and placed.Position or (place + Vector3.new(0, 3, 0))
		State.crystalObsidianTop = top
		State.crystalObsidianCharacter = char
		State.crystalPlacementOrigin = root.Position
		end
		local container = workspace:FindFirstChild("EndCrystals")
		if not container then Mod.addLog("Кристаллы", "Workspace.EndCrystals не найден", "info"); return end
		local function findCrystal()
			local best, bestDistance = nil, 8
			for _, object in ipairs(container:GetDescendants()) do
				if object:IsA("BasePart") then
					local dist = (object.Position - top).Magnitude
					if dist < bestDistance then best, bestDistance = object, dist end
				end
			end
			return best
		end
		local crystalPart = findCrystal()
		if not crystalPart and not Mod.equipItemByName("End Crystal") then
			Mod.addLog("Кристаллы", "End Crystal не найден", "off")
			return
		end
		if not valid() then return end
		if not crystalPart then
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, top - Vector3.new(0, 0.05, 0))
			S.Run.RenderStepped:Wait()
			if not valid() then return end
			Mod.clickRMB(0.03)
			local deadline = os.clock() + 1.5
			repeat
				if not valid() then return end
				crystalPart = findCrystal()
				if not crystalPart then S.Run.Heartbeat:Wait() end
			until crystalPart or os.clock() >= deadline
		end
		if not crystalPart then
			Mod.addLog("Кристаллы", "Кристалл не обнаружен — удар отменён", "info")
			return
		end
		local deadline = os.clock() + 1.5
		repeat
			if not valid() or not crystalPart:IsDescendantOf(container) then break end
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, crystalPart.Position)
			S.Run.RenderStepped:Wait()
			if valid() and crystalPart:IsDescendantOf(container) then
				local clicked = false
				if S.VIM then
					local viewport = cam.ViewportSize
					local x, y = math.floor(viewport.X / 2), math.floor(viewport.Y / 2)
					local pressed = pcall(function() S.VIM:SendMouseButtonEvent(x, y, 0, true, game, 0) end)
					if pressed then
						task.wait(0.03)
						pcall(function() S.VIM:SendMouseButtonEvent(x, y, 0, false, game, 0) end)
						clicked = true
					end
				end
				if not clicked then Mod.pressLMB(0.03) end
			end
			S.Run.Heartbeat:Wait()
		until not crystalPart:IsDescendantOf(container) or os.clock() >= deadline
	end)
	Mod.releaseCrystalFreeze()
	if not State.isDestroyed and cam and workspace.CurrentCamera == cam and State.savedCamType ~= nil then
		cam.CFrame, cam.CameraType = savedCF, savedType
		State.savedCamCFrame, State.savedCamType = nil, nil
	end
	if not ok and not State.isDestroyed then Mod.addLog("Кристаллы", tostring(err), "off") end
	State.lastCrystalTime = os.clock()
	State.isAttacking, State.isCrystalling = false, false
end

-- === ПЛАГИН: CLICK FRIEND (ЛОГИКА) ===
do
	-- Определяем игрока, на которого наведена мышь/камера
	function Mod.getAimedPlayer()
		local cam = workspace.CurrentCamera
		if not cam then return nil end

		local vp = cam.ViewportSize
		local x, y = vp.X * 0.5, vp.Y * 0.5
		local mb = S.UIS.MouseBehavior
		if mb ~= Enum.MouseBehavior.LockCenter and mb ~= Enum.MouseBehavior.LockCurrentPosition then
			local ok, loc = pcall(function() return S.UIS:GetMouseLocation() end)
			if ok and loc then
				x, y = loc.X, loc.Y
			end
		end

		local ray = cam:ViewportPointToRay(x, y)
		local origin, dir = ray.Origin, ray.Direction.Unit

		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.IgnoreWater = true
		if LocalPlayer.Character then
			params.FilterDescendantsInstances = { LocalPlayer.Character }
		end

		-- 1) Прямое попадание лучом по персонажу игрока
		local res = workspace:Raycast(origin, dir * 1000, params)
		if res and res.Instance then
			local inst = res.Instance
			while inst and inst ~= workspace do
				local plr = S.Players:GetPlayerFromCharacter(inst)
				if plr and plr ~= LocalPlayer then
					return plr
				end
				inst = inst.Parent
			end
		end

		-- 2) Запасной вариант: игрок, ближе всего к линии прицела (~7°)
		local bestPlr, bestDot = nil, math.cos(math.rad(7))
		for _, plr in ipairs(S.Players:GetPlayers()) do
			if plr ~= LocalPlayer and plr.Character then
				local root = plr.Character:FindFirstChild("HumanoidRootPart") or plr.Character:FindFirstChild("Head")
				if root then
					local v = root.Position - origin
					local dist = v.Magnitude
					if dist > 0.5 and dist <= 600 then
						local d = dir:Dot(v.Unit)
						if d > bestDot then
							bestDot = d
							bestPlr = plr
						end
					end
				end
			end
		end

		return bestPlr
	end

	function Mod.removeFriend(userId)
		local name = State.friends[userId]
		if not name then return end
		State.friends[userId] = nil
		if Mod.refreshFriendList then Mod.refreshFriendList() end
		if not State.isDestroyed then
			Mod.playSound(Settings.Sounds.ToggleOff)
			Mod.notify("Click Friend", name .. " удалён из друзей", "off")
			Mod.addLog("Click Friend", "Удалён: " .. name, "off")
		end
	end

	function Mod.addFriend(plr)
		if not plr then return end
		State.friends[plr.UserId] = plr.Name

		-- Сбрасываем цель, если это был он
		if State.lockedTargetModel and State.lockedTargetModel == plr.Character then
			State.lockedTargetModel = nil
		end
		Mod.clearParticles()

		if Mod.refreshFriendList then Mod.refreshFriendList() end
		Mod.playSound(Settings.Sounds.ToggleOn)
		Mod.notify("Click Friend", plr.Name .. " добавлен в друзья", "on")
		Mod.addLog("Click Friend", "Добавлен: " .. plr.Name, "on")
	end

	function Mod.clickFriendPress()
		if State.isDestroyed then return end
		local plr = Mod.getAimedPlayer()
		if not plr then
			Mod.notify("Click Friend", "Игрок не найден — наведитесь на него", "info")
			return
		end
		if State.friends[plr.UserId] then
			Mod.removeFriend(plr.UserId)
		else
			Mod.addFriend(plr)
		end
	end
end

-- === АВТО ТОТЕМ ===
function Mod.stopAutoTotem(restore)
	if not State.isAutoTotem then return end
	State.isAutoTotem = false
	State.totemGeneration = (State.totemGeneration or 0) + 1
	State.totemLastEnd = os.clock()
	local char, previous = State.totemCharacter, State.totemPrevious
	State.totemCharacter, State.totemPrevious = nil, nil
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
	if restore and char == LocalPlayer.Character and hum and hum.Health > 0 then
		if previous and (previous.Parent == bp or previous.Parent == char) then
			pcall(function() hum:EquipTool(previous) end)
		elseif not previous then
			pcall(function() hum:UnequipTools() end)
		end
	end
end

function Mod.updateAutoTotem()
	if State.isAutoTotem or State.isClickPearl or State.isElytraAction or not Settings.AutoTotemEnabled or State.isDestroyed then return end
	if os.clock() - State.totemLastEnd < Settings.AutoTotemCooldown then return end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.Health > Settings.AutoTotemHP then return end
	local totem = Mod.findToolByName("Totem of Undying")
	if not totem then
		State.totemLastEnd = os.clock()
		Mod.addLog("Тотем", "Totem of Undying не найден в Backpack или персонаже", "off")
		return
	end
	local previous = State.isAutoEating and State.prevToolBeforeEat or char:FindFirstChildOfClass("Tool")
	if State.isAutoEating then Mod.stopAutoEat(false) end
	State.isAutoTotem = true
	State.totemGeneration = (State.totemGeneration or 0) + 1
	local generation = State.totemGeneration
	State.totemCharacter = char
	State.totemPrevious = previous
	task.spawn(function()
		-- Дожидаемся завершения текущего переключения булавы или еды.
		local started = os.clock()
		while (State.isAttacking or State.isSwitchingSlot) and os.clock() - started < 2 do
			if not State.isAutoTotem or State.isDestroyed or State.totemGeneration ~= generation then return end
			task.wait(0.03)
		end
		if State.totemGeneration ~= generation then return end
		if not State.isAutoTotem or State.isDestroyed or LocalPlayer.Character ~= char then
			Mod.stopAutoTotem(false)
			return
		end
		pcall(function() hum:EquipTool(totem) end)
		task.wait(0.1)
		if not State.isAutoTotem or State.totemGeneration ~= generation then return end
		if totem.Parent ~= char then
			Mod.addLog("Тотем", "Не удалось экипировать тотем", "off")
			Mod.stopAutoTotem(true)
			return
		end
		Mod.addLog("Тотем", "Тотем экипирован", "on")
		local untilTime = os.clock() + Settings.AutoTotemDuration
		while State.isAutoTotem and State.totemGeneration == generation and not State.isDestroyed and Settings.AutoTotemEnabled
			and LocalPlayer.Character == char and hum.Health > 0
			and totem.Parent == char and os.clock() < untilTime do
			task.wait(0.05)
		end
		if State.isAutoTotem and State.totemGeneration == generation then Mod.stopAutoTotem(true) end
	end)
end

-- === ПЛАГИНЫ: ЛОКАЛЬНАЯ ЗАМОРОЗКА И СВОБОДНАЯ КАМЕРА ===
function Mod.setFakePing(enabled)
	Settings.FakePingEnabled = enabled
	if enabled then
		Mod.stopPursuit()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			Mod.notify("Фейк пинг", "Персонаж не найден", "info")
			return
		end
		State.fakePingRoot = root
		State.fakePingWasAnchored = root.Anchored
		root.Anchored = true
	else
		local root = State.fakePingRoot
		if root and root.Parent then
			if State.freecamRoot == root then
				State.freecamRootAnchored = State.fakePingWasAnchored
			else
				root.Anchored = State.fakePingWasAnchored
			end
		end
		State.fakePingRoot, State.fakePingWasAnchored = nil, nil
	end
end

function Mod.setFreecam(enabled)
	Settings.FreecamEnabled = enabled
	if enabled then
		Mod.stopPursuit()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local ok, controls = pcall(function()
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local module = scripts and scripts:FindFirstChild("PlayerModule")
			if not module or not module:IsA("ModuleScript") then return nil end
			return require(module):GetControls()
		end)
		if ok and controls then
			controls:Disable()
			State.freecamControls = controls
		end
		local character = LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid then humanoid:Move(Vector3.zero, false) end
		if root then
			State.freecamRoot = root
			State.freecamRootAnchored = root.Anchored
			root.Anchored = true
		end
		game:GetService("ContextActionService"):BindActionAtPriority("RoblavanFreecamMovement", function()
			return Enum.ContextActionResult.Sink
		end, false, 3000, Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D, Enum.KeyCode.Space, Enum.KeyCode.Up, Enum.KeyCode.Down, Enum.KeyCode.Left, Enum.KeyCode.Right)
		local _, yaw = cam.CFrame:ToOrientation()
		local look = cam.CFrame.LookVector
		State.freecam = {
			camera = cam, cameraType = cam.CameraType, cameraSubject = cam.CameraSubject,
			mouseBehavior = S.UIS.MouseBehavior, mouseIcon = S.UIS.MouseIconEnabled,
			position = cam.CFrame.Position, yaw = yaw, pitch = math.asin(math.clamp(look.Y, -1, 1))
		}
		cam.CameraType = Enum.CameraType.Scriptable
		S.Run:BindToRenderStep("RoblavanFreecam", Enum.RenderPriority.Camera.Value + 1, function(dt)
			Mod.updateFreecam(dt)
		end)
	else
		S.Run:UnbindFromRenderStep("RoblavanFreecam")
		if State.freecamRoot and State.freecamRoot.Parent then
			if State.fakePingRoot == State.freecamRoot then
				State.fakePingWasAnchored = State.freecamRootAnchored
			else
				State.freecamRoot.Anchored = State.freecamRootAnchored
			end
		end
		State.freecamRoot, State.freecamRootAnchored = nil, nil
		game:GetService("ContextActionService"):UnbindAction("RoblavanFreecamMovement")
		if State.freecamControls then
			pcall(function() State.freecamControls:Enable() end)
			State.freecamControls = nil
		end
		local f = State.freecam
		State.freecam = nil
		if f then
			if f.camera and f.camera.Parent then
				f.camera.CameraType = f.cameraType
				f.camera.CameraSubject = f.cameraSubject
			end
			if not Settings.MenuVisible then
				S.UIS.MouseBehavior = f.mouseBehavior
				S.UIS.MouseIconEnabled = f.mouseIcon
			end
		end
	end
end

function Mod.updateFreecam(dt)
	local f = State.freecam
	if not Settings.FreecamEnabled or not f or not f.camera.Parent then return end
	local cam = f.camera
	cam.CameraType = Enum.CameraType.Scriptable
	if not Settings.MenuVisible then
		S.UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
		S.UIS.MouseIconEnabled = false
		local delta = S.UIS:GetMouseDelta()
		f.yaw -= delta.X * 0.003
		f.pitch = math.clamp(f.pitch - delta.Y * 0.003, -1.55, 1.55)
		local rotation = CFrame.fromOrientation(f.pitch, f.yaw, 0)
		local move = Vector3.new(
			(S.UIS:IsKeyDown(Enum.KeyCode.D) and 1 or 0) - (S.UIS:IsKeyDown(Enum.KeyCode.A) and 1 or 0),
			(S.UIS:IsKeyDown(Enum.KeyCode.E) and 1 or 0) - (S.UIS:IsKeyDown(Enum.KeyCode.Q) and 1 or 0),
			(S.UIS:IsKeyDown(Enum.KeyCode.S) and 1 or 0) - (S.UIS:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		)
		if move.Magnitude > 0 then
			local speed = S.UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 90 or 35
			f.position += rotation:VectorToWorldSpace(move.Unit) * speed * math.min(dt, 0.1)
		end
	end
	cam.CFrame = CFrame.new(f.position) * CFrame.fromOrientation(f.pitch, f.yaw, 0)
end

-- Локальные метки здоровья других игроков.
do
	local tags = {}
	local function destroyEntry(entry)
		entry.destroyed = true
		if entry.connections then for _, conn in ipairs(entry.connections) do conn:Disconnect() end end
		entry.gui:Destroy()
	end
	local function bindInventory(entry, player, char, backpack)
		if entry.connections then for _, conn in ipairs(entry.connections) do conn:Disconnect() end end
		entry.connections = {}
		entry.backpack = backpack
		local function refresh()
			if entry.destroyed then return end
			local playerGui = player:FindFirstChildOfClass("PlayerGui")
			local voxelHud = playerGui and playerGui:FindFirstChild("VoxelPackHUD", true)
			if voxelHud then
				local found = false
				for i, slot in ipairs(entry.slots) do
					local source = voxelHud:FindFirstChild("Slot" .. tostring(i), true)
					local icon = source and source:FindFirstChild("SwordIcon", true)
					local image = source and (source:IsA("ImageButton") or source:IsA("ImageLabel")) and source.Image or ""
					if image == "" and source then
						local nested = source:FindFirstChildWhichIsA("ImageLabel", true) or source:FindFirstChildWhichIsA("ImageButton", true)
						if nested then image = nested.Image end
					end
					if slot.pixelClone then slot.pixelClone:Destroy(); slot.pixelClone = nil end
					if icon and icon:IsA("GuiObject") and icon.Visible then
						local ok, clone = pcall(function() return icon:Clone() end)
						if ok and clone then
							for _, child in ipairs(clone:GetDescendants()) do
								if child:IsA("LuaSourceContainer") then child:Destroy() end
							end
							local originalSize = icon.AbsoluteSize
							clone.AnchorPoint = Vector2.new(0.5, 0.5)
							clone.Position = UDim2.fromScale(0.5, 0.5)
							clone.Size = UDim2.fromOffset(math.max(originalSize.X, 1), math.max(originalSize.Y, 1))
							clone.Parent = slot.frame
							local scale = Instance.new("UIScale")
							scale.Scale = 18 / math.max(originalSize.X, originalSize.Y, 1)
							scale.Parent = clone
							slot.pixelClone = clone
						end
					end
					slot.frame.Visible = image ~= "" or slot.pixelClone ~= nil
					slot.image.Image = image
					slot.image.Visible = image ~= ""
					slot.viewport.Visible = false
					slot.fallback.Visible = false
					slot.stroke.Color = THEME.CardBorder
					slot.stroke.Thickness = 1
					slot.item, slot.texture = nil, nil
					if image ~= "" or slot.pixelClone then found = true end
				end
				if found then return end
			end
			local tools = {}
			for _, container in ipairs(backpack and { char, backpack } or { char }) do
				for _, item in ipairs(container:GetChildren()) do
					if item:IsA("Tool") then table.insert(tools, item) end
				end
			end
			table.sort(tools, function(a, b)
				if (a.Parent == char) ~= (b.Parent == char) then return a.Parent == char end
				return a.Name < b.Name
			end)
			for i, slot in ipairs(entry.slots) do
				if slot.pixelClone then slot.pixelClone:Destroy(); slot.pixelClone = nil end
				local item = tools[i]
				slot.frame.Visible = item ~= nil
				if item then
					slot.image.Image = item.TextureId
					if slot.item ~= item or slot.texture ~= item.TextureId then
						slot.item, slot.texture = item, item.TextureId
						slot.world:ClearAllChildren()
						slot.viewport.Visible = false
						slot.fallback.Visible = false
						if item.TextureId == "" then
							local parts = {}
							for _, desc in ipairs(item:GetDescendants()) do
								if desc:IsA("BasePart") then table.insert(parts, desc) end
							end
							if #parts > 0 then
								local model = Instance.new("Model")
								model.Parent = slot.world
								for _, part in ipairs(parts) do
									local ok, clone = pcall(function() return part:Clone() end)
									if ok and clone then
										for _, child in ipairs(clone:GetDescendants()) do
											if child:IsA("LuaSourceContainer") or child:IsA("Constraint") or child:IsA("JointInstance") then child:Destroy() end
										end
										clone.Anchored = true
										clone.Transparency = 0
										clone.Parent = model
									end
								end
								if #model:GetChildren() > 0 then
									local cf, size = model:GetBoundingBox()
									local distance = math.max(size.X, size.Y, size.Z, 0.5) * 3.5
									slot.camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(distance, distance * 0.7, distance), cf.Position)
									slot.viewport.Visible = true
								else slot.fallback.Visible = true end
							else slot.fallback.Visible = true end
						end
					end
					slot.image.Visible = item.TextureId ~= ""
					slot.stroke.Color = item.Parent == char and THEME.AccentBright or THEME.CardBorder
					slot.stroke.Thickness = item.Parent == char and 2 or 1
				end
			end
		end
		for _, container in ipairs(backpack and { char, backpack } or { char }) do
			table.insert(entry.connections, container.ChildAdded:Connect(function(item) if item:IsA("Tool") then refresh() end end))
			table.insert(entry.connections, container.ChildRemoved:Connect(function(item) if item:IsA("Tool") then task.defer(refresh) end end))
		end
		entry.refreshInventory = refresh
		refresh()
	end
	function Mod.clearHpTags()
		for player, entry in pairs(tags) do
			destroyEntry(entry)
			tags[player] = nil
		end
	end
	function Mod.updateHpTags()
		if not Settings.HpTagsEnabled or State.isDestroyed then return end
		local active = {}
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local char = player.Character
				local head = char and char:FindFirstChild("Head")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if head and head:IsA("BasePart") and hum and hum.Health > 0 then
					active[player] = true
					local entry = tags[player]
					if entry and (entry.head ~= head or not entry.gui.Parent) then
						destroyEntry(entry)
						entry = nil
					end
					if not entry then
						local gui = Instance.new("BillboardGui")
						gui.Name = "RoblavanHPTag"
						gui.Adornee = head
						gui.Size = UDim2.fromOffset(180, 46)
						gui.StudsOffset = Vector3.new(0, 2.5, 0)
						gui.AlwaysOnTop = true
						gui.MaxDistance = 200
						gui.Parent = head
						local label = Instance.new("TextLabel")
						label.Size = UDim2.new(1, 0, 0, 23)
						label.BackgroundColor3 = THEME.CardBg
						label.BackgroundTransparency = 0.2
						label.BorderSizePixel = 0
						label.Font = Enum.Font.GothamBold
						label.TextSize = 13
						label.Parent = gui
						addCorner(label, UDim.new(0, 7))
						local nameLabel = Instance.new("TextLabel")
						nameLabel.Position = UDim2.fromOffset(0, 23)
						nameLabel.Size = UDim2.new(1, 0, 0, 21)
						nameLabel.BackgroundColor3 = THEME.CardBg
						nameLabel.BackgroundTransparency = 0.2
						nameLabel.BorderSizePixel = 0
						nameLabel.Text = player.Name
						nameLabel.TextColor3 = THEME.TextPrimary
						nameLabel.Font = Enum.Font.GothamMedium
						nameLabel.TextSize = 11
						nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
						nameLabel.Parent = gui
						addCorner(nameLabel, UDim.new(0, 7))
						if false then -- Инвентарь временно отключён.
						local inventory = Instance.new("Frame")
						inventory.Position = UDim2.fromOffset(0, 23)
						inventory.Size = UDim2.new(1, 0, 0, 23)
						inventory.BackgroundColor3 = THEME.CardBg
						inventory.BackgroundTransparency = 0.2
						inventory.BorderSizePixel = 0
						inventory.Parent = gui
						addCorner(inventory, UDim.new(0, 7))
						local layout = Instance.new("UIListLayout")
						layout.FillDirection = Enum.FillDirection.Horizontal
						layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
						layout.VerticalAlignment = Enum.VerticalAlignment.Center
						layout.Padding = UDim.new(0, 3)
						layout.Parent = inventory
						local slots = {}
						for i = 1, 9 do
							local frame = Instance.new("Frame")
							frame.Size = UDim2.fromOffset(20, 20)
							frame.BackgroundColor3 = THEME.PillBg
							frame.BorderSizePixel = 0
							frame.LayoutOrder = i
							frame.Visible = false
							frame.Parent = inventory
							addCorner(frame, UDim.new(0, 4))
							local stroke = addStroke(frame, THEME.CardBorder, 1, 0)
							local image = Instance.new("ImageLabel")
							image.Size = UDim2.new(1, -2, 1, -2)
							image.Position = UDim2.fromOffset(1, 1)
							image.BackgroundTransparency = 1
							image.Parent = frame
							local viewport = Instance.new("ViewportFrame")
							viewport.Size = UDim2.fromScale(1, 1)
							viewport.BackgroundTransparency = 1
							viewport.Visible = false
							viewport.Parent = frame
							local world = Instance.new("WorldModel")
							world.Parent = viewport
							local camera = Instance.new("Camera")
							camera.FieldOfView = 40
							camera.Parent = viewport
							viewport.CurrentCamera = camera
							local fallback = Instance.new("TextLabel")
							fallback.Size = UDim2.fromScale(1, 1)
							fallback.BackgroundTransparency = 1
							fallback.Text = "?"
							fallback.TextColor3 = THEME.TextMuted
							fallback.Font = Enum.Font.GothamBold
							fallback.TextSize = 12
							fallback.Parent = frame
							table.insert(slots, { frame = frame, image = image, fallback = fallback, stroke = stroke, viewport = viewport, world = world, camera = camera })
						end
						end
						entry = { gui = gui, label = label, head = head }
						tags[player] = entry
					end
					local maxHP = math.max(hum.MaxHealth, 1)
					local ratio = math.clamp(hum.Health / maxHP, 0, 1)
					entry.label.Text = string.format("%d / %d HP", math.floor(hum.Health + 0.5), math.floor(maxHP + 0.5))
					entry.label.TextColor3 = ratio > 0.6 and Color3.fromRGB(106, 224, 152) or (ratio > 0.3 and Color3.fromRGB(245, 200, 86) or Color3.fromRGB(240, 88, 98))
				end
			end
		end
		for player, entry in pairs(tags) do
			if not active[player] then destroyEntry(entry); tags[player] = nil end
		end
	end
end

-- Локальные конические шляпы для своего персонажа и Click Friend.
do
	function Mod.clearChineseHats()
		for player, entry in pairs(State.chineseHats) do
			if entry.model then entry.model:Destroy() end
			State.chineseHats[player] = nil
		end
	end
	function Mod.updateChineseHats()
		if not Settings.ChineseHatEnabled or State.isDestroyed then return end
		local wanted = {}
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player == LocalPlayer or State.friends[player.UserId] then
				local char = player.Character
				local head = char and char:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					wanted[player] = true
					local old = State.chineseHats[player]
					if old and (old.head ~= head or not old.model.Parent) then
						old.model:Destroy()
						State.chineseHats[player] = nil
					end
					if not State.chineseHats[player] then
						local model = Instance.new("Model")
						model.Name = "RoblavanChineseHat"
						local segments, radius, height = 16, 2.2, 1.15
						for i = 0, segments - 1 do
							local angle = i * math.pi * 2 / segments
							local panel = Instance.new("Part")
							panel.Name = "Panel"
							panel.Size = Vector3.new(2 * radius * math.tan(math.pi / segments) + 0.05, 0.07, math.sqrt(radius * radius + height * height))
							panel.Color = THEME.Accent
							panel.Material = Enum.Material.Neon
							panel.CanCollide, panel.CanTouch, panel.CanQuery = false, false, false
							panel.Massless = true
							local localCF = CFrame.new(0, head.Size.Y * 0.5 + 0.15, 0)
								* CFrame.Angles(0, angle, 0)
								* CFrame.new(0, height * 0.5, -radius * 0.5)
								* CFrame.Angles(-math.atan2(height, radius), 0, 0)
							panel.CFrame = head.CFrame * localCF
							panel.Parent = model
							local weld = Instance.new("WeldConstraint")
							weld.Part0, weld.Part1 = head, panel
							weld.Parent = panel
						end
						model.Parent = char
						State.chineseHats[player] = { model = model, head = head }
					end
				end
			end
		end
		for player, entry in pairs(State.chineseHats) do
			if not wanted[player] then
				if entry.model then entry.model:Destroy() end
				State.chineseHats[player] = nil
			end
		end
	end
end

-- === ПОСТРОЕНИЕ ИНТЕРФЕЙСА ===
function Mod.stopKeybindListening()
	if State.listeningFeature then
		State.listeningFeature.SetListening(false)
		State.listeningFeature = nil
	end
end

function Mod.makeDraggable(handle, targetFrame)
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			State.draggingFrame = targetFrame
			State.dragStart = input.Position
			State.dragStartPos = targetFrame.Position
		end
	end)
end

-- 1. ScreenGui, полноэкранный фон, фоновые эффекты и область карточек
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "RoblavanGUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 2147483647
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = PlayerGui
	UI.ScreenGui = gui

	local blur = Instance.new("BlurEffect")
	blur.Name = "RoblavanMenuBlur"
	blur.Size = 0
	blur.Enabled = true
	blur.Parent = S.Lighting
	UI.MenuBlur = blur

	local layer = Instance.new("Frame")
	layer.Name = "MenuLayer"
	layer.Size = UDim2.fromScale(1, 1)
	layer.BackgroundTransparency = 1
	layer.ZIndex = 10
	layer.Visible = true
	layer.Parent = gui
	UI.MenuLayer = layer

	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = THEME.BackdropBg
	backdrop.BackgroundTransparency = 1
	backdrop.BorderSizePixel = 0
	backdrop.ClipsDescendants = true
	backdrop.ZIndex = 10
	backdrop.Parent = layer
	local backgroundImage = Instance.new("ImageLabel")
	backgroundImage.Name = "MenuBackgroundImage"
	backgroundImage.Size = UDim2.fromScale(1, 1)
	backgroundImage.BackgroundTransparency = 1
	backgroundImage.Image = "rbxassetid://126819095626536"
	backgroundImage.ImageTransparency = 0.6
	backgroundImage.ScaleType = Enum.ScaleType.Stretch
	backgroundImage.ZIndex = 11
	backgroundImage.Parent = backdrop
	UI.MenuBackgroundImage = backgroundImage
	local music = Instance.new("Sound")
	music.Name = "RoblavanMenuMusic"
	music.SoundId = "rbxassetid://1838667764"
	music.Volume = 0.18
	music.Looped = true
	music.Parent = S.Sound
	UI.MenuMusic = music
	UI.Backdrop = backdrop

	local modal = Instance.new("TextButton")
	modal.Name = "ModalUnlocker"
	modal.Size = UDim2.fromScale(1, 1)
	modal.BackgroundTransparency = 1
	modal.Text = ""
	modal.AutoButtonColor = false
	modal.Modal = true
	modal.Active = true
	modal.ZIndex = 11
	modal.Parent = backdrop
	UI.ModalUnlocker = modal

	local fxLayer = Instance.new("Frame")
	fxLayer.Size = UDim2.fromScale(1, 1)
	fxLayer.BackgroundTransparency = 1
	fxLayer.ClipsDescendants = true
	fxLayer.ZIndex = 12
	fxLayer.Parent = backdrop
	local weatherLayer = Instance.new("Frame")
	weatherLayer.Name = "MenuWeather"
	weatherLayer.Size = UDim2.fromScale(1, 1)
	weatherLayer.BackgroundTransparency = 1
	weatherLayer.ClipsDescendants = true
	weatherLayer.Active = false
	weatherLayer.ZIndex = 14
	weatherLayer.Parent = backdrop
	UI.MenuWeather = weatherLayer
	State.menuWeather = {}
	for i = 1, 85 do
		local flake = Instance.new("Frame")
		local size = math.random(2, 5)
		flake.Size = UDim2.fromOffset(size, size)
		flake.BackgroundColor3 = Color3.fromRGB(240, 245, 255)
		flake.BackgroundTransparency = 0.15 + math.random() * 0.4
		flake.BorderSizePixel = 0
		flake.Visible = false
		flake.ZIndex = 15
		flake.Parent = weatherLayer
		addCorner(flake, UDim.new(1, 0))
		table.insert(State.menuWeather, { obj = flake, x = math.random(), y = math.random(), speed = 0.08 + math.random() * 0.14, phase = math.random() * 6.28 })
	end
	local spaceLayer = Instance.new("Frame")
	spaceLayer.Name = "SpaceBackground"
	spaceLayer.Size = UDim2.fromScale(1, 1)
	spaceLayer.BackgroundColor3 = Color3.fromRGB(3, 5, 24)
	spaceLayer.BackgroundTransparency = 0.68
	spaceLayer.BorderSizePixel = 0
	spaceLayer.Visible = false
	spaceLayer.ZIndex = 12
	spaceLayer.Parent = backdrop
	UI.SpaceBackground = spaceLayer
	State.spaceStars = {}
	for i = 1, 85 do
		local star = Instance.new("Frame")
		local size = i % 12 == 0 and 4 or (i % 3 == 0 and 2 or 1)
		star.Size = UDim2.fromOffset(size, size)
		star.Position = UDim2.fromScale(math.random(), math.random())
		star.BackgroundColor3 = i % 4 == 0 and Color3.fromRGB(133, 183, 255) or Color3.fromRGB(240, 241, 255)
		star.BorderSizePixel = 0
		star.ZIndex = 13
		star.Parent = spaceLayer
		addCorner(star, UDim.new(1, 0))
		table.insert(State.spaceStars, { obj = star, phase = math.random() * 6.28 })
	end
	for i, color in ipairs({ Color3.fromRGB(55, 35, 140), Color3.fromRGB(28, 92, 155), Color3.fromRGB(124, 42, 135) }) do
		local nebula = Instance.new("Frame")
		nebula.AnchorPoint = Vector2.new(0.5, 0.5)
		nebula.Position = UDim2.fromScale(0.18 + (i - 1) * 0.31, 0.25 + (i % 2) * 0.45)
		nebula.Size = UDim2.fromOffset(360, 360)
		nebula.BackgroundColor3 = color
		nebula.BackgroundTransparency = 0.88
		nebula.BorderSizePixel = 0
		nebula.ZIndex = 12
		nebula.Parent = spaceLayer
		addCorner(nebula, UDim.new(1, 0))
	end
	for i = 1, 16 do
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(i % 3 + 3, i % 3 + 3)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(0.5, 0.5)
		dot.BackgroundColor3 = i % 2 == 0 and THEME.Accent or THEME.AccentBright
		dot.BackgroundTransparency = 0.25
		dot.BorderSizePixel = 0
		dot.Visible = false
		dot.ZIndex = 13
		dot.Parent = fxLayer
		addCorner(dot, UDim.new(1, 0))
		table.insert(State.menuCursorParticles, { obj = dot, position = nil, phase = i * math.pi * 2 / 16 })
	end

	local function addOrb(color, sz, x, y, sx, sy, tr)
		local orb = Instance.new("Frame")
		orb.AnchorPoint = Vector2.new(0.5, 0.5)
		orb.Size = UDim2.fromOffset(sz, sz)
		orb.Position = UDim2.fromScale(x, y)
		orb.BackgroundColor3 = color
		orb.BackgroundTransparency = tr
		orb.BorderSizePixel = 0
		orb.ZIndex = 12
		orb.Parent = fxLayer
		addCorner(orb, UDim.new(1, 0))
		table.insert(State.animatedOrbs, {
			obj = orb, baseX = x, baseY = y, speedX = sx, speedY = sy,
			phase = math.random() * math.pi * 2, baseSize = sz
		})
	end

	addOrb(Color3.fromRGB(142, 78, 212), 420, 0.16, 0.22, 0.26, 0.22, 0.94)
	addOrb(Color3.fromRGB(182, 108, 242), 380, 0.82, 0.72, -0.22, 0.25, 0.95)
	addOrb(Color3.fromRGB(108, 72, 198), 300, 0.52, 0.88, 0.20, -0.18, 0.95)

	local sparkColors = { THEME.Accent, THEME.AccentBright, Color3.fromRGB(160, 145, 210), Color3.fromRGB(220, 220, 232) }
	for _ = 1, 28 do
		local sz = math.random(2, 4)
		local sp = Instance.new("Frame")
		sp.AnchorPoint = Vector2.new(0.5, 0.5)
		sp.Size = UDim2.fromOffset(sz, sz)
		local x, y = math.random(), math.random()
		sp.Position = UDim2.fromScale(x, y)
		sp.BackgroundColor3 = sparkColors[math.random(1, #sparkColors)]
		sp.BackgroundTransparency = math.random(48, 82) / 100
		sp.BorderSizePixel = 0
		sp.ZIndex = 13
		sp.Parent = fxLayer
		addCorner(sp, UDim.new(1, 0))
		table.insert(State.animatedSparks, {
			obj = sp, x = x, y = y,
			vy = -(0.018 + math.random() * 0.036),
			vx = (math.random() - 0.5) * 0.018,
			phase = math.random() * math.pi * 2,
			baseTrans = sp.BackgroundTransparency
		})
	end

	local workspaceHost = Instance.new("Frame")
	workspaceHost.Name = "CardsWorkspace"
	workspaceHost.Size = UDim2.new(1, -56, 1, -164)
	workspaceHost.Position = UDim2.new(0, 28, 0, 68)
	workspaceHost.BackgroundTransparency = 1
	workspaceHost.ZIndex = 20
	workspaceHost.Parent = layer
	UI.WorkspaceHost = workspaceHost

	local wsScale = Instance.new("UIScale")
	wsScale.Scale = 1
	wsScale.Parent = workspaceHost
	UI.WorkspaceScale = wsScale

	local function createGridPage(name)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Name = name .. "Page"
		scroll.Size = UDim2.fromScale(1, 1)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 3
		scroll.ScrollBarImageColor3 = THEME.Accent
		scroll.ScrollBarImageTransparency = 0.45
		scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scroll.Visible = false
		scroll.ZIndex = 20
		scroll.Parent = workspaceHost

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 4)
		pad.PaddingLeft = UDim.new(0, 4)
		pad.PaddingRight = UDim.new(0, 8)
		pad.PaddingBottom = UDim.new(0, 14)
		pad.Parent = scroll

		local layout = Instance.new("UIListLayout")
		layout.FillDirection = Enum.FillDirection.Horizontal
		layout.Wraps = true
		layout.Padding = UDim.new(0, 16)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Left
		layout.VerticalAlignment = Enum.VerticalAlignment.Top
		layout.Parent = scroll

		return scroll
	end

	UI.Pages = {
		Combat = createGridPage("Combat"),
		Murder = createGridPage("Murder"),
		Innocent = createGridPage("Innocent"),
		Sheriff = createGridPage("Sheriff"),
		Visuals = createGridPage("Visuals"),
		Plugins = createGridPage("Plugins"),
		Settings = createGridPage("Settings"),
		Logs = createGridPage("Logs"),
		Config = createGridPage("Config")
	}

	local nCont = Instance.new("Frame")
	nCont.Name = "NotificationContainer"
	nCont.Size = UDim2.new(0, 276, 1, -40)
	nCont.Position = UDim2.new(1, -292, 0, 20)
	nCont.BackgroundTransparency = 1
	nCont.ZIndex = 90
	nCont.Parent = gui
	UI.NotifContainer = nCont

	local nLayout = Instance.new("UIListLayout")
	nLayout.Padding = UDim.new(0, 8)
	nLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	nLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	nLayout.SortOrder = Enum.SortOrder.LayoutOrder
	nLayout.Parent = nCont
end

-- HUD расположен ниже системного интерфейса Roblox.
do
	local function panel(name, size, position, anchor)
		local f = Instance.new("Frame")
		f.Name = name
		f.Size = size
		f.Position = position
		f.AnchorPoint = anchor or Vector2.zero
		f.BackgroundColor3 = THEME.CardBg
		f.BackgroundTransparency = 0.1
		f.BorderSizePixel = 0
		f.Visible = false
		f.ZIndex = 4
		f.Parent = UI.ScreenGui
		addCorner(f, UDim.new(0, 10))
		addStroke(f, THEME.CardBorder, 1, 0.1)
		return f
	end
	local function label(parent, pos, size, text, color, font, textSize)
		local l = Instance.new("TextLabel")
		l.Position, l.Size = pos, size
		l.BackgroundTransparency = 1
		l.Text, l.TextColor3 = text, color
		l.Font, l.TextSize = font, textSize
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.ZIndex = 6
		l.Parent = parent
		return l
	end
	local hud = panel("InfoHUD", UDim2.fromOffset(250, 88), UDim2.fromOffset(12, 62))
	UI.InfoHud = hud
	hud.Active = true
	Mod.makeDraggable(hud, hud)
	local logo = Instance.new("Frame")
	logo.Size = UDim2.fromOffset(25, 25)
	logo.Position = UDim2.fromOffset(9, 8)
	logo.BackgroundColor3 = THEME.PillBg
	logo.BorderSizePixel = 0
	logo.ZIndex = 5
	logo.Parent = hud
	addCorner(logo, UDim.new(0, 7))
	Icons.Brand(logo, THEME.Accent, 6)
	local hat = Instance.new("ImageLabel")
	hat.AnchorPoint = Vector2.new(0.5, 0.5)
	hat.Position = UDim2.fromOffset(18, 8)
	hat.Size = UDim2.fromOffset(34, 27)
	hat.BackgroundTransparency = 1
	hat.Image = "rbxassetid://15407501497"
	hat.ScaleType = Enum.ScaleType.Fit
	hat.ZIndex = 35
	hat.Visible = false
	hat.Parent = hud
	UI.HatPreview = hat
	task.spawn(function()
		local function load(id)
			hat.Image = "rbxassetid://" .. id
			pcall(function() S.Content:PreloadAsync({ hat }) end)
			return hat.IsLoaded
		end
		local loaded = load("15407501497")
		if loaded then
			pcall(function()
				local size = hat.ContentImageSize
				if size.X > 0 and size.Y > 0 then
					hat.ImageRectOffset = Vector2.new(size.X, 0)
					hat.ImageRectSize = Vector2.new(-size.X, size.Y)
				end
			end)
		end
		State.hatPreviewLoaded = loaded
	end)
	label(hud, UDim2.fromOffset(40, 8), UDim2.fromOffset(145, 24), "Roblavan HUB", THEME.TextPrimary, Enum.Font.GothamBold, 14)
	local avatar = Instance.new("ImageLabel")
	avatar.Size = UDim2.fromOffset(27, 27)
	avatar.Position = UDim2.fromOffset(10, 49)
	avatar.BackgroundColor3 = THEME.PillBg
	avatar.BorderSizePixel = 0
	avatar.ZIndex = 6
	avatar.Parent = hud
	addCorner(avatar, UDim.new(1, 0))
	Mod.loadAvatar(LocalPlayer.UserId, avatar)
	label(hud, UDim2.fromOffset(44, 49), UDim2.fromOffset(145, 14), LocalPlayer.Name, THEME.TextPrimary, Enum.Font.GothamBold, 11)
	local coords = label(hud, UDim2.fromOffset(40, 30), UDim2.fromOffset(200, 16), "XYZ: —", THEME.TextSecondary, Enum.Font.Gotham, 11)
	local ping = label(hud, UDim2.fromOffset(44, 64), UDim2.fromOffset(100, 14), "Пинг: —", THEME.TextSecondary, Enum.Font.Gotham, 11)
	local fps = label(hud, UDim2.fromOffset(190, 49), UDim2.fromOffset(58, 14), "FPS: —", THEME.TextSecondary, Enum.Font.Gotham, 11)
	local tpsPanel = panel("ServerTPS", UDim2.fromOffset(125, 34), UDim2.new(1, -12, 0, 62), Vector2.new(1, 0))
	UI.TpsHud = tpsPanel
	tpsPanel.Active = true
	Mod.makeDraggable(tpsPanel, tpsPanel)
	local tps = label(tpsPanel, UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, 0), "TPS: —", THEME.AccentBright, Enum.Font.GothamBold, 12)
	local binds = panel("KeybindHUD", UDim2.fromOffset(250, 54), UDim2.fromOffset(12, 160))
	UI.KeybindHud = binds
	binds.Active = true
	Mod.makeDraggable(binds, binds)
	label(binds, UDim2.fromOffset(10, 5), UDim2.new(1, -20, 0, 22), "Горячие клавиши", THEME.TextPrimary, Enum.Font.GothamBold, 12)
	local bindRows = {}
	local function refreshBinds()
		local features = {}
		for _, feature in pairs(State.featureRegistry) do
			if feature.GetKeybind() then table.insert(features, feature) end
		end
		table.sort(features, function(a, b) return a.Title < b.Title end)
		for i, feature in ipairs(features) do
			local row = bindRows[i]
			if not row then
				row = label(binds, UDim2.fromOffset(10, 27 + (i - 1) * 19), UDim2.new(1, -20, 0, 19), "", THEME.TextSecondary, Enum.Font.Gotham, 11)
				bindRows[i] = row
			end
			row.Visible = true
			local english = State.language ~= "ru"
			local status = feature.OnPress and (english and "ACTION" or "ДЕЙСТВИЕ") or (feature.GetState() and (english and "ON" or "ВКЛ") or (english and "OFF" or "ВЫКЛ"))
			local title = Mod.translateText and Mod.translateText(feature.Title) or feature.Title
			row.Text = string.format("%s  [%s]  •  %s", title, formatKeyName(feature.GetKeybind()), status)
			row.TextColor3 = feature.OnPress and THEME.TextSecondary or (feature.GetState() and Color3.fromRGB(108, 226, 152) or THEME.TextMuted)
		end
		for i = #features + 1, #bindRows do bindRows[i].Visible = false end
		if #features == 0 then
			local row = bindRows[1]
			if not row then row = label(binds, UDim2.fromOffset(10, 27), UDim2.new(1, -20, 0, 19), "", THEME.TextMuted, Enum.Font.Gotham, 11); bindRows[1] = row end
			row.Visible, row.Text, row.TextColor3 = true, "Нет назначенных клавиш", THEME.TextMuted
		end
		binds.Size = UDim2.fromOffset(250, 33 + math.max(#features, 1) * 19)
	end
	function Mod.updateInfoHud()
		if not Settings.InfoHudEnabled then return end
		refreshBinds()
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			coords.Text = string.format("XYZ: %.0f, %.0f, %.0f", p.X, p.Y, p.Z)
		else coords.Text = "XYZ: —" end
		local ok, value = pcall(function() return LocalPlayer:GetNetworkPing() end)
		local english = State.language ~= "ru"
		ping.Text = ok and string.format(english and "Ping: %d ms" or "Пинг: %d мс", math.floor(value * 1000 + 0.5)) or (english and "Ping: —" or "Пинг: —")
		fps.Text = State.hudFps and string.format("FPS: %d", State.hudFps) or "FPS: —"
		-- Сервер может опубликовать свой TPS атрибутом ServerTPS в Workspace.
		local serverTPS = workspace:GetAttribute("ServerTPS")
		tps.Text = type(serverTPS) == "number" and string.format("TPS: %.1f", serverTPS) or "TPS: —"
	end
end

-- 2. Нижний плавающий док
do
	local dock = Instance.new("Frame")
	dock.Name = "BottomDock"
	dock.AnchorPoint = Vector2.new(0.5, 1)
	dock.Size = UDim2.fromOffset(Mode == "MM2" and 530 or 486, 48)
	dock.Position = UDim2.new(0.5, 0, 1, -22)
	dock.BackgroundColor3 = THEME.DockBg
	dock.BackgroundTransparency = 0.04
	dock.BorderSizePixel = 0
	dock.Active = true
	dock.ZIndex = 30
	dock.Parent = UI.MenuLayer
	addCorner(dock, UDim.new(0, 12))
	addStroke(dock, THEME.DockBorder, 1, 0.15)
	UI.BottomDock = dock

	local dockScale = Instance.new("UIScale")
	dockScale.Scale = 1
	dockScale.Parent = dock
	UI.DockScale = dockScale

	local tooltip = Instance.new("TextLabel")
	tooltip.AnchorPoint = Vector2.new(0.5, 1)
	tooltip.Size = UDim2.fromOffset(128, 24)
	tooltip.Position = UDim2.new(0.5, 0, 0, -10)
	tooltip.BackgroundColor3 = THEME.CardBg
	tooltip.BackgroundTransparency = 1
	tooltip.Text = "Roblavan HUB"
	tooltip.TextColor3 = THEME.TextPrimary
	tooltip.TextTransparency = 1
	tooltip.Font = Enum.Font.GothamMedium
	tooltip.TextSize = 11
	tooltip.Visible = false
	tooltip.ZIndex = 40
	tooltip.Parent = dock
	addCorner(tooltip, UDim.new(0, 6))
	local tipStroke = addStroke(tooltip, THEME.CardBorder, 1, 1)

	local function showTooltip(text, xOffset)
		tooltip.Text = text
		tooltip.Visible = true
		tooltip.Position = UDim2.new(0, xOffset, 0, -8)
		S.Tween:Create(tooltip, TweenInfo.new(0.14), { BackgroundTransparency = 0.06, TextTransparency = 0 }):Play()
		S.Tween:Create(tipStroke, TweenInfo.new(0.14), { Transparency = 0.15 }):Play()
	end

	local function hideTooltip()
		S.Tween:Create(tooltip, TweenInfo.new(0.12), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		S.Tween:Create(tipStroke, TweenInfo.new(0.12), { Transparency = 1 }):Play()
	end

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -16, 1, 0)
	row.Position = UDim2.new(0, 8, 0, 0)
	row.BackgroundTransparency = 1
	row.ZIndex = 31
	row.Parent = dock

	local rl = Instance.new("UIListLayout")
	rl.FillDirection = Enum.FillDirection.Horizontal
	rl.VerticalAlignment = Enum.VerticalAlignment.Center
	rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rl.Padding = UDim.new(0, 8)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = row

	local function addDivider(order)
		local d = Instance.new("Frame")
		d.Size = UDim2.fromOffset(1, 18)
		d.BackgroundColor3 = Color3.fromRGB(48, 48, 58)
		d.BorderSizePixel = 0
		d.LayoutOrder = order
		d.ZIndex = 32
		d.Parent = row
	end

	local brandBtn = Instance.new("TextButton")
	brandBtn.Size = UDim2.fromOffset(36, 36)
	brandBtn.BackgroundTransparency = 1
	brandBtn.Text = ""
	brandBtn.AutoButtonColor = false
	brandBtn.LayoutOrder = 1
	brandBtn.ZIndex = 32
	brandBtn.Parent = row

	local setBrandColor = Icons.Brand(brandBtn, THEME.TextPrimary, 34)
	brandBtn.MouseEnter:Connect(function()
		setBrandColor(THEME.AccentBright)
		showTooltip("Roblavan HUB", brandBtn.AbsolutePosition.X - dock.AbsolutePosition.X + 18)
	end)
	brandBtn.MouseLeave:Connect(function()
		setBrandColor(THEME.TextPrimary)
		hideTooltip()
	end)
	Mod.makeDraggable(brandBtn, dock)

	addDivider(2)

	local dockTabs = {}
	local function createDockTab(key, tipText, iconBuilder, order)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(38, 38)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.AutoButtonColor = false
		btn.LayoutOrder = order
		btn.ZIndex = 32
		btn.Parent = row

		local setIconColor = iconBuilder(btn, THEME.IconIdle, 34)

		local underline = Instance.new("Frame")
		underline.AnchorPoint = Vector2.new(0.5, 1)
		underline.Size = UDim2.fromOffset(0, 3)
		underline.Position = UDim2.new(0.5, 0, 1, 2)
		underline.BackgroundColor3 = THEME.Accent
		underline.BackgroundTransparency = 1
		underline.BorderSizePixel = 0
		underline.ZIndex = 35
		underline.Parent = btn
		addCorner(underline, UDim.new(1, 0))

		btn.MouseEnter:Connect(function()
			if State.activeTab ~= key then
				setIconColor(THEME.IconHover)
			end
			showTooltip(tipText, btn.AbsolutePosition.X - dock.AbsolutePosition.X + 19)
		end)
		btn.MouseLeave:Connect(function()
			if State.activeTab ~= key then
				setIconColor(THEME.IconIdle)
			end
			hideTooltip()
		end)

		dockTabs[key] = { btn = btn, setColor = setIconColor, underline = underline }
		return btn
	end

	if Mode == "MM2" then
		createDockTab("Murder", "Мардер", Icons.Sword, 3)
		createDockTab("Innocent", "Мирный", Icons.Plugin, 4)
		createDockTab("Sheriff", "Шериф", Icons.Pistol, 5)
	else
		createDockTab("Combat", "Комбат", Icons.Sword, 3)
	end
	createDockTab("Visuals", "Визуалы", Icons.Sparkles, Mode == "MM2" and 6 or 4)
	if Mode ~= "MM2" then createDockTab("Plugins", "Плагины", Icons.Plugin, 5) end
	createDockTab("Logs", "Логи", Icons.Folder, Mode == "MM2" and 7 or 6)
	createDockTab("Config", "Конфиги", Icons.Folder, Mode == "MM2" and 8 or 7)
	createDockTab("Settings", "Настройки", Icons.MoreCircle, Mode == "MM2" and 9 or 8)

	addDivider(10)

	local compactBtn = Instance.new("TextButton")
	compactBtn.Size = UDim2.fromOffset(34, 34)
	compactBtn.BackgroundTransparency = 1
	compactBtn.Text = ""
	compactBtn.AutoButtonColor = false
	compactBtn.LayoutOrder = 11
	compactBtn.ZIndex = 32
	compactBtn.Parent = row

	local setChevColor = Icons.MoreCircle(compactBtn, THEME.IconIdle, 34)
	local searchBox = Instance.new("TextBox")
	searchBox.Name = "FeatureSearch"
	searchBox.AnchorPoint = Vector2.new(0.5, 1)
	searchBox.Position = UDim2.new(0.5, 0, 0, -12)
	searchBox.Size = UDim2.fromOffset(240, 34)
	searchBox.BackgroundColor3 = THEME.CardBg
	searchBox.TextColor3 = THEME.TextPrimary
	searchBox.PlaceholderText = "Search functions..."
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.Font = Enum.Font.Gotham
	searchBox.TextSize = 12
	searchBox.Visible = false
	searchBox.ZIndex = 40
	searchBox.Parent = dock
	addCorner(searchBox, UDim.new(0, 7))
	addStroke(searchBox, THEME.CardBorder, 1, 0.1)
	local function applySearch()
		local query = string.lower(searchBox.Text)
		for _, feature in ipairs(State.featureCards) do
			local translated = Mod.translateText and Mod.translateText(feature.Title) or feature.Title
			feature.Card.Visible = query == "" or string.find(string.lower(feature.Title), query, 1, true) ~= nil or string.find(string.lower(translated), query, 1, true) ~= nil
		end
	end
	searchBox:GetPropertyChangedSignal("Text"):Connect(applySearch)
	compactBtn.MouseEnter:Connect(function()
		setChevColor(Settings.CompactCards and THEME.AccentBright or THEME.IconHover)
		showTooltip("Search", compactBtn.AbsolutePosition.X - dock.AbsolutePosition.X + 17)
	end)
	compactBtn.MouseLeave:Connect(function()
		setChevColor(Settings.CompactCards and THEME.Accent or THEME.IconIdle)
		hideTooltip()
	end)
	compactBtn.MouseButton1Click:Connect(function()
		searchBox.Visible = not searchBox.Visible
		if searchBox.Visible then searchBox:CaptureFocus() else searchBox.Text = ""; searchBox:ReleaseFocus() end
	end)

	local avatarBtn = Instance.new("TextButton")
	avatarBtn.Size = UDim2.fromOffset(34, 34)
	avatarBtn.BackgroundTransparency = 1
	avatarBtn.Text = ""
	avatarBtn.AutoButtonColor = false
	avatarBtn.LayoutOrder = 12
	avatarBtn.ZIndex = 32
	avatarBtn.Parent = row

	local avatarRing = Instance.new("Frame")
	avatarRing.AnchorPoint = Vector2.new(0.5, 0.5)
	avatarRing.Size = UDim2.fromOffset(26, 26)
	avatarRing.Position = UDim2.fromScale(0.5, 0.5)
	avatarRing.BackgroundColor3 = THEME.CardBg
	avatarRing.BorderSizePixel = 0
	avatarRing.ZIndex = 33
	avatarRing.Parent = avatarBtn
	addCorner(avatarRing, UDim.new(1, 0))

	local ringStroke = addStroke(avatarRing, Color3.fromRGB(255, 255, 255), 1.8, 0.05)
	local ringGrad = Instance.new("UIGradient")
	ringGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, THEME.AccentBright),
		ColorSequenceKeypoint.new(0.45, THEME.Accent),
		ColorSequenceKeypoint.new(0.65, THEME.CardBorder),
		ColorSequenceKeypoint.new(1, THEME.CardBorder)
	})
	ringGrad.Rotation = -45
	ringGrad.Parent = ringStroke
	UI.DockAvatarGrad = ringGrad

	local avatarImg = Instance.new("ImageLabel")
	avatarImg.Size = UDim2.new(1, -2, 1, -2)
	avatarImg.Position = UDim2.fromOffset(1, 1)
	avatarImg.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	avatarImg.BorderSizePixel = 0
	avatarImg.ZIndex = 34
	avatarImg.Parent = avatarRing
	addCorner(avatarImg, UDim.new(1, 0))
	Mod.loadAvatar(LocalPlayer.UserId, avatarImg)

	avatarBtn.MouseEnter:Connect(function()
		showTooltip(LocalPlayer.Name, avatarBtn.AbsolutePosition.X - dock.AbsolutePosition.X + 17)
	end)
	avatarBtn.MouseLeave:Connect(hideTooltip)
	avatarBtn.MouseButton1Click:Connect(function()
		Mod.notify("Профиль", "Игрок: " .. LocalPlayer.Name .. "  •  Roblavan HUB", "info")
	end)

	function Mod.selectTab(tabName)
		State.activeTab = tabName
		local ti = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

		for key, item in pairs(dockTabs) do
			local active = (key == tabName)
			item.setColor(active and THEME.Accent or THEME.IconIdle)
			S.Tween:Create(item.underline, ti, {
				Size = active and UDim2.fromOffset(14, 3) or UDim2.fromOffset(0, 3),
				BackgroundTransparency = active and 0 or 1
			}):Play()
		end

		for key, page in pairs(UI.Pages) do
			if key == tabName then
				page.Visible = true
				page.Position = UDim2.fromOffset(0, 12)
				S.Tween:Create(page, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(0, 0)
				}):Play()
			else
				page.Visible = false
			end
		end
	end

	for key, item in pairs(dockTabs) do
		item.btn.MouseButton1Click:Connect(function()
			Mod.selectTab(key)
		end)
	end

	Mod.selectTab(Mode == "MM2" and "Murder" or "Combat")
end

-- 3. Виджет HP цели
do
	local hud = Instance.new("Frame")
	hud.Name = "TargetHPHud"
	hud.Size = UDim2.fromOffset(294, 82)
	hud.Position = UDim2.new(0.5, -147, 0.72, 0)
	hud.BackgroundColor3 = THEME.CardBg
	hud.BackgroundTransparency = 0.05
	hud.BorderSizePixel = 0
	hud.ClipsDescendants = true
	hud.Visible = false
	hud.Active = true
	hud.ZIndex = 5
	hud.Parent = UI.ScreenGui
	UI.TargetHPHud = hud
	addCorner(hud, UDim.new(0, 12))
	addStroke(hud, THEME.CardBorder, 1.2, 0.1)
	Mod.makeDraggable(hud, hud)

	local avFrame = Instance.new("Frame")
	avFrame.Size = UDim2.fromOffset(48, 48)
	avFrame.Position = UDim2.new(0, 14, 0.5, -24)
	avFrame.BackgroundColor3 = THEME.PillBg
	avFrame.BorderSizePixel = 0
	avFrame.ZIndex = 6
	avFrame.Parent = hud
	addCorner(avFrame, UDim.new(1, 0))
	local avStroke = addStroke(avFrame, THEME.Accent, 1.5, 0.25)

	local avImg = Instance.new("ImageLabel")
	avImg.Size = UDim2.new(1, -2, 1, -2)
	avImg.Position = UDim2.fromOffset(1, 1)
	avImg.BackgroundTransparency = 1
	avImg.Image = ""
	avImg.ZIndex = 7
	avImg.Parent = avFrame
	addCorner(avImg, UDim.new(1, 0))

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -134, 0, 20)
	nameLbl.Position = UDim2.new(0, 74, 0, 14)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = "Нет цели"
	nameLbl.TextColor3 = THEME.TextPrimary
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.ZIndex = 6
	nameLbl.Parent = hud

	local pctPill = Instance.new("TextLabel")
	pctPill.Size = UDim2.fromOffset(46, 20)
	pctPill.Position = UDim2.new(1, -60, 0, 14)
	pctPill.BackgroundColor3 = THEME.PillBg
	pctPill.Text = "0%"
	pctPill.TextColor3 = THEME.AccentBright
	pctPill.Font = Enum.Font.GothamBold
	pctPill.TextSize = 11
	pctPill.ZIndex = 6
	pctPill.Parent = hud
	addCorner(pctPill, UDim.new(0, 5))

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1, -88, 0, 14)
	subLbl.Position = UDim2.new(0, 74, 0, 36)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "Включите «Атаку»..."
	subLbl.TextColor3 = THEME.TextMuted
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 11
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextTruncate = Enum.TextTruncate.AtEnd
	subLbl.ZIndex = 6
	subLbl.Parent = hud

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -88, 0, 6)
	barBg.Position = UDim2.new(0, 74, 0, 58)
	barBg.BackgroundColor3 = THEME.SliderTrack
	barBg.BorderSizePixel = 0
	barBg.ClipsDescendants = true
	barBg.ZIndex = 6
	barBg.Parent = hud
	addCorner(barBg, UDim.new(1, 0))

	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.new(0, 0, 1, 0)
	barFill.BackgroundColor3 = THEME.Accent
	barFill.BorderSizePixel = 0
	barFill.ZIndex = 7
	barFill.Parent = barBg
	addCorner(barFill, UDim.new(1, 0))

	function Mod.setTargetHudVisible(show)
		if show then
			hud.Visible = true
			hud.Size = UDim2.fromOffset(264, 68)
			S.Tween:Create(
				hud,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Size = UDim2.fromOffset(294, 82) }
			):Play()
		else
			local t = S.Tween:Create(
				hud,
				TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Size = UDim2.fromOffset(264, 0) }
			)
			t:Play()
			local conn
			conn = t.Completed:Connect(function()
				conn:Disconnect()
				if not Settings.ShowTargetHP and hud.Parent then
					hud.Visible = false
				end
			end)
		end
	end

	function Mod.updateTargetHud(target, isVisible)
		if State.isDestroyed or not Settings.ShowTargetHP then return end

		if target and target.Humanoid and target.Humanoid.Parent and target.Humanoid.Health > 0 then
			local maxHp = math.max(target.Humanoid.MaxHealth, 1)
			local hp = math.clamp(target.Humanoid.Health, 0, maxHp)
			local ratio = hp / maxHp
			local pct = math.floor(ratio * 100 + 0.5)
			local col = ratio > 0.6 and Color3.fromRGB(106, 224, 152)
				or (ratio > 0.3 and Color3.fromRGB(245, 200, 86) or Color3.fromRGB(240, 88, 98))

			if State.currentHudUserId ~= target.UserId then
				State.currentHudUserId = target.UserId
				Mod.loadAvatar(target.UserId, avImg)
			end

			local statusSuffix = ""
			if Settings.WallCheck and isVisible == false then
				statusSuffix = State.language ~= "ru" and "  •  Behind wall" or "  •  За стеной"
			elseif Settings.AutoMaceEnabled then
				statusSuffix = State.language ~= "ru" and (Settings.MaceOneShot and "  •  One shot" or "  •  Mace") or (Settings.MaceOneShot and "  •  Ван шот" or "  •  Булава")
			end

			avStroke.Color = col
			nameLbl.Text = target.Name
			pctPill.Text = tostring(pct) .. "%"
			pctPill.TextColor3 = col
			subLbl.Text = string.format("%d/%d HP • %d studs%s", math.floor(hp + 0.5), math.floor(maxHp + 0.5), math.floor(target.Distance + 0.5), statusSuffix)

			S.Tween:Create(barFill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.new(ratio, 0, 1, 0),
				BackgroundColor3 = col
			}):Play()
		else
			if State.currentHudUserId ~= nil then
				State.currentHudUserId = nil
				avImg.Image = ""
			end
			avStroke.Color = THEME.CardBorder
			nameLbl.Text = "Нет цели"
			pctPill.Text = "0%"
			pctPill.TextColor3 = THEME.TextMuted
			subLbl.Text = State.language ~= "ru" and (Settings.AttackEnabled and "Waiting for a target..." or "Enable Attack...") or (Settings.AttackEnabled and "Ожидание цели в радиусе..." or "Включите «Атаку»...")

			S.Tween:Create(barFill, TweenInfo.new(0.15), {
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundColor3 = THEME.Accent
			}):Play()
		end
	end
end

-- 4. Модальное окно подтверждения выхода
do
	local overlay = Instance.new("Frame")
	overlay.Name = "ConfirmExitOverlay"
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.BackgroundColor3 = Color3.fromRGB(4, 4, 6)
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Visible = false
	overlay.Active = true
	overlay.ZIndex = 60
	overlay.Parent = UI.ScreenGui
	UI.ConfirmOverlay = overlay

	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Size = UDim2.fromOffset(336, 170)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.BackgroundColor3 = THEME.CardBg
	box.BorderSizePixel = 0
	box.ZIndex = 61
	box.Parent = overlay
	addCorner(box, UDim.new(0, 12))
	addStroke(box, THEME.CardBorder, 1.2, 0.1)

	local cScale = Instance.new("UIScale")
	cScale.Scale = 0.9
	cScale.Parent = box

	local cTitle = Instance.new("TextLabel")
	cTitle.Size = UDim2.new(1, -36, 0, 24)
	cTitle.Position = UDim2.new(0, 18, 0, 20)
	cTitle.BackgroundTransparency = 1
	cTitle.Text = "Вы точно хотите выйти?"
	cTitle.TextColor3 = THEME.TextPrimary
	cTitle.Font = Enum.Font.GothamBold
	cTitle.TextSize = 17
	cTitle.ZIndex = 62
	cTitle.Parent = box

	local cDesc = Instance.new("TextLabel")
	cDesc.Size = UDim2.new(1, -36, 0, 42)
	cDesc.Position = UDim2.new(0, 18, 0, 50)
	cDesc.BackgroundTransparency = 1
	cDesc.Text = "Все функции будут отключены, эффекты и небо восстановлены, а скрипт полностью удалит себя."
	cDesc.TextColor3 = THEME.TextSecondary
	cDesc.Font = Enum.Font.Gotham
	cDesc.TextSize = 12
	cDesc.TextWrapped = true
	cDesc.ZIndex = 62
	cDesc.Parent = box

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -36, 0, 38)
	row.Position = UDim2.new(0, 18, 1, -54)
	row.BackgroundTransparency = 1
	row.ZIndex = 62
	row.Parent = box

	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.5, -6, 1, 0)
	cancelBtn.BackgroundColor3 = THEME.PillBg
	cancelBtn.Text = "Отмена"
	cancelBtn.TextColor3 = THEME.TextPrimary
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 13
	cancelBtn.AutoButtonColor = false
	cancelBtn.BorderSizePixel = 0
	cancelBtn.ZIndex = 63
	cancelBtn.Parent = row
	addCorner(cancelBtn, UDim.new(0, 8))

	local yesBtn = Instance.new("TextButton")
	yesBtn.Size = UDim2.new(0.5, -6, 1, 0)
	yesBtn.Position = UDim2.new(0.5, 6, 0, 0)
	yesBtn.BackgroundColor3 = THEME.Danger
	yesBtn.Text = "Да"
	yesBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	yesBtn.Font = Enum.Font.GothamBold
	yesBtn.TextSize = 13
	yesBtn.AutoButtonColor = false
	yesBtn.BorderSizePixel = 0
	yesBtn.ZIndex = 63
	yesBtn.Parent = row
	addCorner(yesBtn, UDim.new(0, 8))

	function Mod.setConfirmVisible(show)
		if State.isDestroyed then return end
		if show then
			Mod.stopKeybindListening()
			overlay.Visible = true
			overlay.BackgroundTransparency = 1
			cScale.Scale = 0.88
			S.Tween:Create(overlay, TweenInfo.new(0.2), { BackgroundTransparency = 0.3 }):Play()
			S.Tween:Create(cScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		else
			S.Tween:Create(cScale, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.88 }):Play()
			local fade = S.Tween:Create(overlay, TweenInfo.new(0.16), { BackgroundTransparency = 1 })
			fade:Play()
			local conn
			conn = fade.Completed:Connect(function()
				conn:Disconnect()
				if overlay.Parent then overlay.Visible = false end
			end)
		end
	end

	cancelBtn.MouseEnter:Connect(function()
		S.Tween:Create(cancelBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(44, 44, 54) }):Play()
	end)
	cancelBtn.MouseLeave:Connect(function()
		S.Tween:Create(cancelBtn, TweenInfo.new(0.14), { BackgroundColor3 = THEME.PillBg }):Play()
	end)
	yesBtn.MouseEnter:Connect(function()
		S.Tween:Create(yesBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(246, 86, 102) }):Play()
	end)
	yesBtn.MouseLeave:Connect(function()
		S.Tween:Create(yesBtn, TweenInfo.new(0.14), { BackgroundColor3 = THEME.Danger }):Play()
	end)

	cancelBtn.MouseButton1Click:Connect(function() Mod.setConfirmVisible(false) end)
	yesBtn.MouseButton1Click:Connect(function() Mod.shutdown() end)
end

-- 5. Фабрика модульных карточек
do
	local CARD_WIDTH = 316
	local HEADER_HEIGHT = 44

	function Mod.createFeatureCard(page, id, titleText, initialState, order, onChanged)
		local card = Instance.new("Frame")
		card.Name = "Card_" .. id
		card.Size = UDim2.fromOffset(CARD_WIDTH, HEADER_HEIGHT + 24)
		card.BackgroundColor3 = THEME.CardBg
		card.BackgroundTransparency = 0.02
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.LayoutOrder = order
		card.ZIndex = 22
		card.Parent = page
		addCorner(card, UDim.new(0, 11))
		local cardStroke = addStroke(card, THEME.CardBorder, 1, 0.08)

		local header = Instance.new("Frame")
		header.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
		header.BackgroundTransparency = 1
		header.Active = true
		header.ZIndex = 23
		header.Parent = card

		local titleLbl = Instance.new("TextLabel")
		titleLbl.Size = UDim2.new(1, -138, 1, 0)
		titleLbl.Position = UDim2.new(0, 16, 0, 0)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Text = titleText
		titleLbl.TextColor3 = THEME.TextSecondary
		titleLbl.Font = Enum.Font.GothamMedium
		titleLbl.TextSize = 15
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.ZIndex = 24
		titleLbl.Parent = header

		local bindBtn = Instance.new("TextButton")
		bindBtn.Size = UDim2.fromOffset(74, 22)
		bindBtn.Position = UDim2.new(1, -118, 0.5, -11)
		bindBtn.BackgroundColor3 = THEME.PillBg
		bindBtn.Text = ""
		bindBtn.AutoButtonColor = false
		bindBtn.BorderSizePixel = 0
		bindBtn.ZIndex = 24
		bindBtn.Parent = header
		addCorner(bindBtn, UDim.new(0, 6))
		local bindStroke = addStroke(bindBtn, THEME.PillBorder, 1, 0.35)

		local bindText = Instance.new("TextLabel")
		bindText.Size = UDim2.new(1, -22, 1, 0)
		bindText.Position = UDim2.new(0, 7, 0, 0)
		bindText.BackgroundTransparency = 1
		bindText.Text = "NONE"
		bindText.TextColor3 = THEME.TextMuted
		bindText.Font = Enum.Font.GothamBold
		bindText.TextSize = 10
		bindText.TextXAlignment = Enum.TextXAlignment.Left
		bindText.ZIndex = 25
		bindText.Parent = bindBtn

		local setMiniKeyColor = Icons.MiniKey(bindBtn, THEME.TextMuted, 26)

		local checkBtn = Instance.new("TextButton")
		checkBtn.Size = UDim2.fromOffset(20, 20)
		checkBtn.Position = UDim2.new(1, -34, 0.5, -10)
		checkBtn.BackgroundColor3 = THEME.CheckboxOff
		checkBtn.Text = ""
		checkBtn.AutoButtonColor = false
		checkBtn.BorderSizePixel = 0
		checkBtn.ZIndex = 24
		checkBtn.Parent = header
		addCorner(checkBtn, UDim.new(0, 5))
		local checkStroke = addStroke(checkBtn, THEME.PillBorder, 1, 0.3)

		local checkMarkHolder = Icons.Checkmark(checkBtn, Color3.fromRGB(255, 255, 255), 26)
		checkMarkHolder.Visible = false

		local divider = Instance.new("Frame")
		divider.Size = UDim2.new(1, 0, 0, 1)
		divider.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
		divider.BackgroundColor3 = THEME.CardDivider
		divider.BorderSizePixel = 0
		divider.ZIndex = 23
		divider.Parent = card

		local body = Instance.new("Frame")
		body.Size = UDim2.new(1, -32, 0, 10)
		body.Position = UDim2.new(0, 16, 0, HEADER_HEIGHT + 14)
		body.BackgroundTransparency = 1
		body.ZIndex = 23
		body.Parent = card

		local bodyLayout = Instance.new("UIListLayout")
		bodyLayout.Padding = UDim.new(0, 14)
		bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
		bodyLayout.Parent = body

		local state, assignedKey, listening = initialState, nil, false
		local fullHeight = HEADER_HEIGHT + 18
		local isCompact = false
		local itemOrder = 0

		local function recalcHeight()
			local contentH = bodyLayout.AbsoluteContentSize.Y
			if contentH <= 0 then
				fullHeight = HEADER_HEIGHT + 14
			else
				fullHeight = HEADER_HEIGHT + 14 + contentH + 18
			end
			body.Size = UDim2.new(1, -32, 0, contentH)
			if not isCompact then
				card.Size = UDim2.fromOffset(CARD_WIDTH, fullHeight)
			end
		end

		bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(recalcHeight)

		card.MouseEnter:Connect(function()
			S.Tween:Create(card, TweenInfo.new(0.16), { BackgroundColor3 = THEME.CardHoverBg }):Play()
			if not state then
				S.Tween:Create(cardStroke, TweenInfo.new(0.16), { Color = Color3.fromRGB(54, 54, 66) }):Play()
			end
		end)
		card.MouseLeave:Connect(function()
			S.Tween:Create(card, TweenInfo.new(0.16), { BackgroundColor3 = THEME.CardBg }):Play()
			if not state then
				S.Tween:Create(cardStroke, TweenInfo.new(0.16), { Color = THEME.CardBorder }):Play()
			end
		end)

		local function refreshVisual()
			local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			if state then
				checkMarkHolder.Visible = true
				S.Tween:Create(checkBtn, ti, { BackgroundColor3 = THEME.Accent }):Play()
				S.Tween:Create(checkStroke, ti, { Color = THEME.AccentBright, Transparency = 0.1 }):Play()
				S.Tween:Create(titleLbl, ti, { TextColor3 = THEME.TextPrimary }):Play()
				S.Tween:Create(cardStroke, ti, { Color = THEME.AccentSoft, Transparency = 0.1 }):Play()
			else
				checkMarkHolder.Visible = false
				S.Tween:Create(checkBtn, ti, { BackgroundColor3 = THEME.CheckboxOff }):Play()
				S.Tween:Create(checkStroke, ti, { Color = THEME.PillBorder, Transparency = 0.3 }):Play()
				S.Tween:Create(titleLbl, ti, { TextColor3 = THEME.TextSecondary }):Play()
				S.Tween:Create(cardStroke, ti, { Color = THEME.CardBorder, Transparency = 0.08 }):Play()
			end
		end

		local function refreshBind()
			local ti = TweenInfo.new(0.15)
			if listening then
				bindText.Text = "..."
				S.Tween:Create(bindBtn, ti, { BackgroundColor3 = Color3.fromRGB(58, 34, 82) }):Play()
				S.Tween:Create(bindText, ti, { TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
				S.Tween:Create(bindStroke, ti, { Color = THEME.Accent, Transparency = 0.05 }):Play()
				setMiniKeyColor(THEME.AccentBright)
			else
				bindText.Text = formatKeyName(assignedKey)
				local hasKey = (assignedKey ~= nil)
				S.Tween:Create(bindBtn, ti, { BackgroundColor3 = hasKey and Color3.fromRGB(40, 28, 54) or THEME.PillBg }):Play()
				S.Tween:Create(bindText, ti, { TextColor3 = hasKey and THEME.AccentBright or THEME.TextMuted }):Play()
				S.Tween:Create(bindStroke, ti, { Color = hasKey and THEME.AccentSoft or THEME.PillBorder, Transparency = hasKey and 0.15 or 0.35 }):Play()
				setMiniKeyColor(hasKey and THEME.AccentBright or THEME.TextMuted)
			end
		end

		local api = { Id = id, Title = titleText, Card = card }

		function api.GetKeybind() return assignedKey end
		function api.GetState() return state end
		function api.SetKeybind(k) assignedKey = k; listening = false; refreshBind() end
		function api.SetListening(f) listening = f; refreshBind() end

		-- Для карточек "только бинд" (без галочки включения)
		function api.HideCheckbox()
			checkBtn.Visible = false
			bindBtn.Position = UDim2.new(1, -90, 0.5, -11)
			titleLbl.Size = UDim2.new(1, -112, 1, 0)
			titleLbl.TextColor3 = THEME.TextPrimary
		end
		function api.AddActionBind(actionId, actionTitle, callback)
			itemOrder += 1
			local button = Instance.new("TextButton")
			button.Size = UDim2.new(1, 0, 0, 32)
			button.BackgroundColor3 = THEME.PillBg
			button.BorderSizePixel = 0
			button.TextColor3 = THEME.TextPrimary
			button.Font = Enum.Font.GothamMedium
			button.TextSize = 12
			button.LayoutOrder = itemOrder
			button.ZIndex = 25
			button.Parent = body
			addCorner(button, UDim.new(0, 6))
			local key, listening = nil, false
			local action = { Id = actionId, Title = actionTitle }
			local function refresh() button.Text = actionTitle .. "  [" .. (listening and "..." or formatKeyName(key)) .. "]" end
			function action.GetKeybind() return key end
			function action.SetKeybind(value) key = value; listening = false; refresh() end
			function action.SetListening(value) listening = value; refresh() end
			function action.GetState() return state end
			action.OnPress = function()
				if state then callback() else Mod.notify(titleText, "Сначала включите функцию", "info") end
			end
			button.MouseButton1Click:Connect(function()
				if State.listeningFeature == action then Mod.stopKeybindListening(); return end
				Mod.stopKeybindListening()
				State.listeningFeature = action
				action.SetListening(true)
				Mod.notify(actionTitle, "Нажмите клавишу (Esc — сброс)", "info")
			end)
			State.featureRegistry[actionId] = action
			refresh()
			recalcHeight()
		end

		function api.SetCompact(flag)
			isCompact = flag
			local targetH = flag and HEADER_HEIGHT or fullHeight
			divider.Visible = not flag
			S.Tween:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(CARD_WIDTH, targetH)
			}):Play()
		end

		function api.SetState(newState, notify)
			if state == newState then return end
			if newState and Settings.AIAttackEnabled and (id == "attack" or id == "autoMace" or id == "autoCrystal" or id == "waitAndJump" or id == "autoEat" or id == "autoTotem") then
				Mod.notify(titleText, "Сначала выключите ИИ атаку", "info")
				return
			end
			if newState and ((id == "autoMace" and Settings.AutoCrystalEnabled) or (id == "autoCrystal" and Settings.AutoMaceEnabled)) then
				Mod.notify(titleText, id == "autoMace" and "Сначала выключите авто кристаллы" or "Сначала выключите авто булаву", "info")
				return
			end
			state = newState
			refreshVisual()
			onChanged(state)

			if notify and not State.isDestroyed then
				Mod.playSound(state and Settings.Sounds.ToggleOn or Settings.Sounds.ToggleOff)
				local txt = state and "Функция активирована" or "Функция выключена"
				if assignedKey then txt = txt .. "  [" .. formatKeyName(assignedKey) .. "]" end
				Mod.notify(titleText, txt, state and "on" or "off")
				Mod.addLog(titleText, state and "Включено" or "Выключено", state and "on" or "off")
			end
		end

		function api.Toggle(notify) api.SetState(not state, notify) end

		function api.AddCheckbox(labelText, initVal, onToggle)
			itemOrder += 1
			local rowBtn = Instance.new("TextButton")
			rowBtn.Size = UDim2.new(1, 0, 0, 32)
			rowBtn.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
			rowBtn.BackgroundTransparency = 0.55
			rowBtn.Text = ""
			rowBtn.AutoButtonColor = false
			rowBtn.BorderSizePixel = 0
			rowBtn.LayoutOrder = itemOrder
			rowBtn.ZIndex = 24
			rowBtn.Parent = body
			addCorner(rowBtn, UDim.new(0, 7))
			local rowStroke = addStroke(rowBtn, THEME.CardBorder, 1, 0.55)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -40, 1, 0)
			lbl.Position = UDim2.new(0, 10, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text = labelText
			lbl.TextColor3 = THEME.TextSecondary
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 12
			lbl.TextWrapped = true
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.ZIndex = 25
			lbl.Parent = rowBtn

			local box = Instance.new("Frame")
			box.AnchorPoint = Vector2.new(1, 0.5)
			box.Size = UDim2.fromOffset(18, 18)
			box.Position = UDim2.new(1, -8, 0.5, 0)
			box.BackgroundColor3 = THEME.CheckboxOff
			box.BorderSizePixel = 0
			box.ZIndex = 25
			box.Parent = rowBtn
			addCorner(box, UDim.new(0, 5))
			local boxStroke = addStroke(box, THEME.PillBorder, 1, 0.25)

			local boxScale = Instance.new("UIScale")
			boxScale.Scale = 1
			boxScale.Parent = box

			local mark = Icons.Checkmark(box, Color3.fromRGB(255, 255, 255), 27)
			mark.Visible = initVal

			local checked = initVal

			local function refreshSubCheck(animate)
				local ti = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				mark.Visible = checked
				if checked then
					S.Tween:Create(box, ti, { BackgroundColor3 = THEME.Accent }):Play()
					S.Tween:Create(boxStroke, ti, { Color = THEME.AccentBright, Transparency = 0.08 }):Play()
					S.Tween:Create(lbl, ti, { TextColor3 = THEME.TextPrimary }):Play()
					S.Tween:Create(rowStroke, ti, { Color = THEME.AccentSoft, Transparency = 0.35 }):Play()
					if animate then
						boxScale.Scale = 0.78
						S.Tween:Create(boxScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
					end
				else
					S.Tween:Create(box, ti, { BackgroundColor3 = THEME.CheckboxOff }):Play()
					S.Tween:Create(boxStroke, ti, { Color = THEME.PillBorder, Transparency = 0.25 }):Play()
					S.Tween:Create(lbl, ti, { TextColor3 = THEME.TextSecondary }):Play()
					S.Tween:Create(rowStroke, ti, { Color = THEME.CardBorder, Transparency = 0.55 }):Play()
				end
			end

			State.configControls["check:" .. id .. ":" .. labelText] = {
				get = function() return checked end,
				set = function(v)
					if type(v) ~= "boolean" then return end
					checked = v
					refreshSubCheck(false)
					onToggle(v)
				end
			}
			rowBtn.MouseEnter:Connect(function()
				S.Tween:Create(rowBtn, TweenInfo.new(0.14), { BackgroundTransparency = 0.25 }):Play()
			end)
			rowBtn.MouseLeave:Connect(function()
				S.Tween:Create(rowBtn, TweenInfo.new(0.14), { BackgroundTransparency = 0.55 }):Play()
			end)

			rowBtn.MouseButton1Click:Connect(function()
				checked = not checked
				refreshSubCheck(true)
				onToggle(checked)
				Mod.playSound(checked and Settings.Sounds.ToggleOn or Settings.Sounds.ToggleOff, Settings.Sounds.Volume * 0.75)
				Mod.addLog(titleText, labelText .. ": " .. (checked and "Да" or "Нет"), checked and "on" or "off")
			end)

			refreshSubCheck(false)
			recalcHeight()
		end

		function api.AddSlider(sliderId, labelText, minVal, maxVal, initVal, step, fmtFn, onSlide)
			itemOrder += 1
			local block = Instance.new("Frame")
			block.Size = UDim2.new(1, 0, 0, 44)
			block.BackgroundTransparency = 1
			block.LayoutOrder = itemOrder
			block.ZIndex = 24
			block.Parent = body

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -68, 0, 20)
			lbl.BackgroundTransparency = 1
			lbl.Text = labelText
			lbl.TextColor3 = THEME.TextPrimary
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 14
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 25
			lbl.Parent = block

			local valPill = Instance.new("TextLabel")
			valPill.Size = UDim2.fromOffset(56, 20)
			valPill.Position = UDim2.new(1, -56, 0, 0)
			valPill.BackgroundColor3 = THEME.PillBg
			valPill.Text = fmtFn(initVal)
			valPill.TextColor3 = THEME.TextSecondary
			valPill.Font = Enum.Font.GothamBold
			valPill.TextSize = 11
			valPill.ZIndex = 25
			valPill.Parent = block
			addCorner(valPill, UDim.new(0, 5))

			local hitArea = Instance.new("Frame")
			hitArea.Size = UDim2.new(1, 0, 0, 20)
			hitArea.Position = UDim2.new(0, 0, 0, 22)
			hitArea.BackgroundTransparency = 1
			hitArea.ZIndex = 25
			hitArea.Parent = block

			local track = Instance.new("Frame")
			track.AnchorPoint = Vector2.new(0, 0.5)
			track.Size = UDim2.new(1, 0, 0, 3)
			track.Position = UDim2.fromScale(0, 0.5)
			track.BackgroundColor3 = THEME.SliderTrack
			track.BorderSizePixel = 0
			track.ZIndex = 26
			track.Parent = hitArea
			addCorner(track, UDim.new(1, 0))

			local alpha0 = math.clamp((initVal - minVal) / (maxVal - minVal), 0, 1)

			local fill = Instance.new("Frame")
			fill.Size = UDim2.new(alpha0, 0, 1, 0)
			fill.BackgroundColor3 = THEME.AccentSoft
			fill.BorderSizePixel = 0
			fill.ZIndex = 27
			fill.Parent = track
			addCorner(fill, UDim.new(1, 0))

			local thumb = Instance.new("Frame")
			thumb.AnchorPoint = Vector2.new(0.5, 0.5)
			thumb.Size = UDim2.fromOffset(5, 13)
			thumb.Position = UDim2.new(alpha0, 0, 0.5, 0)
			thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			thumb.BorderSizePixel = 0
			thumb.ZIndex = 28
			thumb.Parent = track
			addCorner(thumb, UDim.new(1, 0))

			local currentValue = initVal
			local function setValue(val)
				if type(val) ~= "number" or val ~= val then return end
				val = math.clamp(math.floor(val / step + 0.5) * step, minVal, maxVal)
				currentValue = val
				local a = (val - minVal) / (maxVal - minVal)
				valPill.Text = fmtFn(val)
				fill.Size = UDim2.new(a, 0, 1, 0)
				thumb.Position = UDim2.new(a, 0, 0.5, 0)
				onSlide(val)
			end
			State.configControls["slider:" .. sliderId] = { get = function() return currentValue end, set = setValue }
			local function updateFromX(mx)
				local w = track.AbsoluteSize.X
				if w <= 0 then return end
				local rawA = math.clamp((mx - track.AbsolutePosition.X) / w, 0, 1)
				setValue(minVal + rawA * (maxVal - minVal))
			end

			State.sliderUpdaters[sliderId] = updateFromX

			hitArea.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					State.activeSlider = sliderId
					updateFromX(inp.Position.X)
				end
			end)
			thumb.InputBegan:Connect(function(inp)
				if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
					State.activeSlider = sliderId
				end
			end)

			recalcHeight()
		end

		function api.AddSlotSelector(labelText, initSlot, onSelect)
			itemOrder += 1
			local block = Instance.new("Frame")
			block.Size = UDim2.new(1, 0, 0, 56)
			block.BackgroundTransparency = 1
			block.LayoutOrder = itemOrder
			block.ZIndex = 24
			block.Parent = body

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, -56, 0, 20)
			lbl.BackgroundTransparency = 1
			lbl.Text = labelText
			lbl.TextColor3 = THEME.TextPrimary
			lbl.Font = Enum.Font.GothamMedium
			lbl.TextSize = 13
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.ZIndex = 25
			lbl.Parent = block

			local valPill = Instance.new("TextLabel")
			valPill.Size = UDim2.fromOffset(48, 20)
			valPill.Position = UDim2.new(1, -48, 0, 0)
			valPill.BackgroundColor3 = THEME.PillBg
			valPill.Text = tostring(initSlot)
			valPill.TextColor3 = THEME.AccentBright
			valPill.Font = Enum.Font.GothamBold
			valPill.TextSize = 11
			valPill.ZIndex = 25
			valPill.Parent = block
			addCorner(valPill, UDim.new(0, 5))

			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 26)
			row.Position = UDim2.new(0, 0, 0, 28)
			row.BackgroundTransparency = 1
			row.ZIndex = 25
			row.Parent = block

			local rl = Instance.new("UIListLayout")
			rl.FillDirection = Enum.FillDirection.Horizontal
			rl.Padding = UDim.new(0, 4)
			rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
			rl.VerticalAlignment = Enum.VerticalAlignment.Center
			rl.SortOrder = Enum.SortOrder.LayoutOrder
			rl.Parent = row

			local cur = initSlot
			local btns = {}

			local function refreshSlots()
				valPill.Text = tostring(cur)
				local ti = TweenInfo.new(0.15)
				for sNum, it in pairs(btns) do
					local sel = (sNum == cur)
					S.Tween:Create(it.b, ti, {
						BackgroundColor3 = sel and THEME.Accent or THEME.PillBg,
						TextColor3 = sel and Color3.fromRGB(255, 255, 255) or THEME.TextMuted
					}):Play()
				end
			end

			State.configControls["slot:" .. id .. ":" .. labelText] = {
				get = function() return cur end,
				set = function(v)
					if SLOT_TO_KEYCODE[v] then cur = v; refreshSlots(); onSelect(v) end
				end
			}
			for i, sNum in ipairs(SLOT_ORDER) do
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(0.1, -3.6, 1, 0)
				b.BackgroundColor3 = THEME.PillBg
				b.Text = tostring(sNum)
				b.TextColor3 = THEME.TextMuted
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.AutoButtonColor = false
				b.BorderSizePixel = 0
				b.LayoutOrder = i
				b.ZIndex = 26
				b.Parent = row
				addCorner(b, UDim.new(0, 5))

				btns[sNum] = { b = b }
				b.MouseButton1Click:Connect(function()
					if cur == sNum then return end
					cur = sNum
					refreshSlots()
					onSelect(sNum)
					Mod.notify("Авто поедание", "Слот еды: " .. tostring(sNum), "info")
					Mod.addLog("Еда", "Выбран слот еды: " .. tostring(sNum), "info")
				end)
			end

			refreshSlots()
			recalcHeight()
		end

		function api.AddNote(text)
			itemOrder += 1
			local note = Instance.new("TextLabel")
			note.Size = UDim2.new(1, 0, 0, 38)
			note.BackgroundTransparency = 1
			note.Text = text
			note.TextColor3 = THEME.TextMuted
			note.Font = Enum.Font.Gotham
			note.TextSize = 11
			note.TextWrapped = true
			note.TextXAlignment = Enum.TextXAlignment.Left
			note.TextYAlignment = Enum.TextYAlignment.Top
			note.LayoutOrder = itemOrder
			note.ZIndex = 25
			note.Parent = body
			recalcHeight()
		end

		-- Контейнер с автоматической высотой (для динамических списков)
		function api.AddContainer()
			itemOrder += 1
			local f = Instance.new("Frame")
			f.Size = UDim2.new(1, 0, 0, 0)
			f.AutomaticSize = Enum.AutomaticSize.Y
			f.BackgroundTransparency = 1
			f.LayoutOrder = itemOrder
			f.ZIndex = 24
			f.Parent = body

			local l = Instance.new("UIListLayout")
			l.Padding = UDim.new(0, 5)
			l.SortOrder = Enum.SortOrder.LayoutOrder
			l.Parent = f
			l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(recalcHeight)

			recalcHeight()
			return f
		end

		refreshVisual()
		refreshBind()
		recalcHeight()

		checkBtn.MouseButton1Click:Connect(function() api.Toggle(true) end)
		bindBtn.MouseButton1Click:Connect(function()
			if State.listeningFeature == api then
				Mod.stopKeybindListening()
			else
				Mod.stopKeybindListening()
				State.listeningFeature = api
				api.SetListening(true)
				Mod.notify(titleText, "Нажмите клавишу (Esc / Backspace — сброс)", "info")
			end
		end)

		State.featureRegistry[id] = api
		table.insert(State.featureCards, api)
		return api
	end
end

-- 6. Наполнение вкладок Комбат, Визуалы и Плагины
if Mode == "Kit" then
	-- Комбат
	local attackCard = Mod.createFeatureCard(UI.Pages.Combat, "attack", "Атака", Settings.AttackEnabled, 1, function(en)
		Settings.AttackEnabled = en
		if not en then
			Mod.stopPursuit()
			State.lockedTargetModel = nil
			State.targetOutSince = nil
			State.lastLoggedTarget = nil
			Mod.clearParticles()
		end
	end)
	attackCard.AddSlider("distance", "Дистанция", Settings.MinDistance, Settings.MaxDistance, Settings.Distance, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.Distance = v end)
	attackCard.AddSlider("pursuitSpeed", "Скорость преследования", 8, 50, Settings.PursuitSpeed, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.PursuitSpeed = v end)
	attackCard.AddSlider("targetWait", "Ожидание цели", Settings.MinTargetWait, Settings.MaxTargetWait, Settings.TargetWait, 1,
		function(v) return string.format("%d сек", v) end,
		function(v) Settings.TargetWait = v end)
	attackCard.AddCheckbox("Не пытаться наводиться через стены", Settings.WallCheck, function(v)
		Settings.WallCheck = v
	end)
	attackCard.AddNote("Быстро наводится на зафиксированную цель, кликает ЛКМ и возвращает камеру. Друзья из Click Friend не трогаются.")

	local maceCard = Mod.createFeatureCard(UI.Pages.Combat, "autoMace", "Авто булава", Settings.AutoMaceEnabled, 2, function(en)
		Settings.AutoMaceEnabled = en
		if not en then Mod.stopPursuit() end
	end)
	maceCard.AddSlider("maceDistance", "Дистанция запуска", Settings.MinMaceDistance, Settings.MaxMaceDistance, Settings.MaceDistance, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.MaceDistance = v end)
	maceCard.AddSlider("maceStrikeDistance", "Дистанция удара", Settings.MinMaceStrikeDistance, Settings.MaxMaceStrikeDistance, Settings.MaceStrikeDistance, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.MaceStrikeDistance = v end)
	maceCard.AddCheckbox("Ван шот", Settings.MaceOneShot, function(v)
		Settings.MaceOneShot = v
	end)
	maceCard.AddSlider("maceOneShotHeight", "Высота телепорта", Settings.MinMaceOneShotHeight, Settings.MaxMaceOneShotHeight, Settings.MaceOneShotHeight, 5,
		function(v) return string.format("%dм", v) end,
		function(v) Settings.MaceOneShotHeight = v end)
	maceCard.AddNote("Обычный режим: Wind Charge вниз -> Breach Mace. Ван шот: ты телепортируешься на X/Z координаты цели (высота остаётся твоя + высота телепорта), падаешь и бьёшь Breach Mace. После приземления координаты снова обычные.")

	local jumpCard = Mod.createFeatureCard(UI.Pages.Combat, "waitAndJump", "Ждать и прыгнуть", Settings.WaitAndJumpEnabled, 3, function(en)
		Settings.WaitAndJumpEnabled = en
	end)
	jumpCard.AddSlider("jumpDelay", "Ожидание прыжка", Settings.MinJumpDelay, Settings.MaxJumpDelay, Settings.JumpDelay, 0.05,
		function(v) return string.format("%.2fs", v) end,
		function(v) Settings.JumpDelay = v end)
	jumpCard.AddNote("Ставит атаку на паузу во время прыжка и бьёт в момент приземления.")

	local eatCard = Mod.createFeatureCard(UI.Pages.Combat, "autoEat", "Авто поедание", Settings.AutoEatEnabled, 4, function(en)
		Settings.AutoEatEnabled = en
		if not en then Mod.stopAutoEat(true) end
	end)
	eatCard.AddSlider("autoEatHp", "Порог HP", Settings.MinAutoEatHP, Settings.MaxAutoEatHP, Settings.AutoEatHP, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.AutoEatHP = v end)
	eatCard.AddSlotSelector("Где лежит ваша еда в слоте?", Settings.AutoEatSlot, function(slot)
		Settings.AutoEatSlot = slot
	end)
	local crystalCard = Mod.createFeatureCard(UI.Pages.Combat, "autoCrystal", "Авто кристаллы", Settings.AutoCrystalEnabled, 6, function(en)
		Settings.AutoCrystalEnabled = en
		if en then Mod.stopPursuit() end
	end)
	crystalCard.AddNote("Нужны Obsidian и End Crystal. Ставит их перед вами без цели атаки.")
	crystalCard.AddSlider("crystalPlaceDistance", "Дистанция установки", 3, 20, Settings.CrystalPlaceDistance, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.CrystalPlaceDistance = v end)
	crystalCard.AddSlider("crystalReplaceDistance", "Отойти для установки", 3, 40, Settings.CrystalReplaceDistance, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.CrystalReplaceDistance = v end)
	local totemCard = Mod.createFeatureCard(UI.Pages.Combat, "autoTotem", "Авто тотем", false, 5, function(en)
		Settings.AutoTotemEnabled = en
		if not en then Mod.stopAutoTotem(true) end
	end)
	totemCard.AddSlider("totemHP", "Порог HP", 1, 100, Settings.AutoTotemHP, 1,
		function(v) return string.format("%d HP", v) end, function(v) Settings.AutoTotemHP = v end)
	totemCard.AddSlider("totemDuration", "Время в руках", 1, 30, Settings.AutoTotemDuration, 1,
		function(v) return string.format("%d сек", v) end, function(v) Settings.AutoTotemDuration = v end)
	totemCard.AddSlider("totemCooldown", "Перезарядка", 0, 120, Settings.AutoTotemCooldown, 1,
		function(v) return string.format("%d сек", v) end, function(v) Settings.AutoTotemCooldown = v end)
	totemCard.AddNote("Ищет Totem of Undying в Backpack и персонаже; затем возвращает предыдущий предмет.")
	local elytraCard = Mod.createFeatureCard(UI.Pages.Combat, "elytraSwap", "Элитра свап", false, 8, function(en)
		Settings.ElytraSwapEnabled = en
	end)
	local function useElytraItem(query)
		if State.isElytraAction or State.isClickPearl or State.isAttacking or State.isAutoEating or State.isAutoTotem or State.isHoldingRMB then
			Mod.notify("Элитра свап", "Другое действие уже выполняется", "info")
			return
		end
		header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton2 then api.SetCompact(not isCompact) end
		end)
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local previous = char:FindFirstChildOfClass("Tool")
		State.isElytraAction = true
		task.spawn(function()
			local ok, err = pcall(function()
				if not Mod.equipItemByName(query) then Mod.notify("Элитра свап", query .. " не найден", "info"); return end
				if State.isDestroyed or not Settings.ElytraSwapEnabled or LocalPlayer.Character ~= char or hum.Health <= 0 then return end
				Mod.clickRMB(0.05)
				if query == "Elytra Wings" or query == "Netherite Chestplate" then State.elytraLastUsed = query end
			end)
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			if not State.isDestroyed and LocalPlayer.Character == char and hum.Parent and hum.Health > 0 then
				if previous and (previous.Parent == bp or previous.Parent == char) then pcall(function() hum:EquipTool(previous) end)
				elseif not previous then pcall(function() hum:UnequipTools() end) end
			end
			State.isElytraAction = false
			if not ok and not State.isDestroyed then Mod.addLog("Элитра свап", tostring(err), "off") end
		end)
	end
	elytraCard.AddActionBind("elytraChange", "Поменять элитру / нагрудник", function()
		local wings = Mod.findToolByName("Elytra Wings")
		local chest = Mod.findToolByName("Netherite Chestplate")
		local nextItem
		if State.elytraLastUsed == "Elytra Wings" then nextItem = chest and "Netherite Chestplate" or nil
		elseif State.elytraLastUsed == "Netherite Chestplate" then nextItem = wings and "Elytra Wings" or nil
		else nextItem = wings and "Elytra Wings" or (chest and "Netherite Chestplate" or nil) end
		if not nextItem then Mod.notify("Элитра свап", "Нужный предмет не найден в Backpack", "info"); return end
		useElytraItem(nextItem)
	end)
	elytraCard.AddActionBind("elytraFirework", "Фейерверк", function() useElytraItem("Firework Rocket") end)
	elytraCard.AddNote("Первый обмен выбирает элитру, затем предметы чередуются; фактическая броня зависит от игры.")
	local aiCard = Mod.createFeatureCard(UI.Pages.Combat, "aiAttack", "Бета · ИИ атака", false, 7, function(en)
		local ids = { "attack", "autoMace", "autoCrystal", "waitAndJump", "autoEat", "autoTotem" }
		if en then
			State.aiSavedFeatures = {}
			for _, id in ipairs(ids) do
				local feature = State.featureRegistry[id]
				if feature then
					State.aiSavedFeatures[id] = feature.GetState()
					feature.SetState(false, false)
				end
			end
			Settings.AIAttackEnabled = true
			Settings.AttackEnabled = true
			Settings.WaitAndJumpEnabled = true
			State.aiMode = "critical"
		else
			Settings.AIAttackEnabled = false
			Settings.AttackEnabled = false
			Settings.WaitAndJumpEnabled = false
			Settings.AutoMaceEnabled = false
			Settings.AutoCrystalEnabled = false
			Mod.stopPursuit()
			State.lockedTargetModel = nil
			local saved = State.aiSavedFeatures or {}
			State.aiSavedFeatures = nil
			for _, id in ipairs(ids) do
				local feature = State.featureRegistry[id]
				if feature and saved[id] then feature.SetState(true, false) end
			end
		end
	end)
	aiCard.AddNote("Правила: при высоком HP цели и наличии ресурсов — булава или кристалл, иначе критический удар. Прежние функции восстановятся при отключении.")
	local infoHudCard = Mod.createFeatureCard(UI.Pages.Visuals, "infoHud", "HUD", false, 5, function(en)
		Settings.InfoHudEnabled = en
		if UI.InfoHud then UI.InfoHud.Visible = en end
		if UI.TpsHud then UI.TpsHud.Visible = en end
		if UI.KeybindHud then UI.KeybindHud.Visible = en end
		if UI.HatPreview then UI.HatPreview.Visible = en end
	end)
	infoHudCard.AddNote("Координаты, профиль, пинг и серверный TPS (если доступен).")
	local hatCard = Mod.createFeatureCard(UI.Pages.Visuals, "chineseHat", "Китайская шляпа", false, 4, function(en)
		Settings.ChineseHatEnabled = en
		if en then Mod.updateChineseHats() else Mod.clearChineseHats() end
	end)
	hatCard.AddNote("Шляпы для вас и игроков из Click Friend. Видны только на вашем клиенте.")
	local cursorCard = Mod.createFeatureCard(UI.Pages.Settings, "menuCursorParticles", "Частицы курсора в меню", false, 4, function(en)
		Settings.MenuCursorParticlesEnabled = en
		for _, particle in ipairs(State.menuCursorParticles) do
			particle.obj.Visible = en
			particle.position = nil
		end
	end)
	cursorCard.AddNote("Отдельные светящиеся частицы следуют за курсором, пока меню открыто.")

	-- Визуалы
	local hpCard = Mod.createFeatureCard(UI.Pages.Visuals, "targetHp", "HP", Settings.ShowTargetHP, 1, function(en)
		Settings.ShowTargetHP = en
		Mod.setTargetHudVisible(en)
	end)
	hpCard.AddNote("Перетаскиваемый виджет с аватаркой, никнеймом, полосой здоровья и процентами цели.")
	local hpTagCard = Mod.createFeatureCard(UI.Pages.Visuals, "hpTags", "HP Tag", false, 8, function(en)
		Settings.HpTagsEnabled = en
		if en then Mod.updateHpTags() else Mod.clearHpTags() end
	end)
	hpTagCard.AddNote("Показывает здоровье над другими игроками; видно только вам.")

	local partCard = Mod.createFeatureCard(UI.Pages.Visuals, "particles", "Частицы", Settings.ShowTargetParticles, 2, function(en)
		Settings.ShowTargetParticles = en
		if not en then Mod.clearParticles() end
	end)
	partCard.AddSlider("particleSize", "Размер частиц", Settings.MinParticleSize, Settings.MaxParticleSize, Settings.ParticleSize, 0.05,
		function(v) return string.format("%.2f", v) end,
		function(v)
			Settings.ParticleSize = v
			Mod.applyParticleSize()
		end)

	local skyCard = Mod.createFeatureCard(UI.Pages.Visuals, "animatedSky", "Анимированное небо", Settings.AnimatedSkyEnabled, 3, function(en)
		Settings.AnimatedSkyEnabled = en
		if en then Mod.enableSky() else Mod.disableSky() end
	end)
	skyCard.AddSlider("skySpeed", "Скорость неба", Settings.MinSkySpeed, Settings.MaxSkySpeed, Settings.SkySpeed, 0.10,
		function(v) return string.format("%.1fx", v) end,
		function(v) Settings.SkySpeed = v end)

	-- Частицы в мире (можно выбрать одну или несколько форм)
	local worldCard = Mod.createFeatureCard(UI.Pages.Visuals, "worldParticles", "Частицы в мире", Settings.WorldParticlesEnabled, 7, function(en)
		Settings.WorldParticlesEnabled = en
		if en then
			State.worldDirty = true
		else
			Mod.clearWorldParticles()
		end
	end)
	worldCard.AddNote("Звёзды, кружки и другие фигуры летают в воздухе вокруг вас. Отметьте одну или несколько форм:")
	for _, def in ipairs(Mod.WorldShapes) do
		worldCard.AddCheckbox(def.label, Settings.WorldParticleShapes[def.key], function(v)
			Settings.WorldParticleShapes[def.key] = v
			State.worldDirty = true
		end)
	end
	worldCard.AddSlider("worldCount", "Количество", Settings.MinWorldParticleCount, Settings.MaxWorldParticleCount, Settings.WorldParticleCount, 5,
		function(v) return string.format("%d", v) end,
		function(v)
			if Settings.WorldParticleCount ~= v then
				Settings.WorldParticleCount = v
				State.worldDirty = true
			end
		end)
	worldCard.AddSlider("worldSize", "Размер", Settings.MinWorldParticleSize, Settings.MaxWorldParticleSize, Settings.WorldParticleSize, 0.05,
		function(v) return string.format("%.2f", v) end,
		function(v) Settings.WorldParticleSize = v end)
	worldCard.AddSlider("worldSpeed", "Скорость", Settings.MinWorldParticleSpeed, Settings.MaxWorldParticleSpeed, Settings.WorldParticleSpeed, 0.10,
		function(v) return string.format("%.1fx", v) end,
		function(v) Settings.WorldParticleSpeed = v end)

	-- Плагины: Click Friend (только бинд)
	local fakePingCard = Mod.createFeatureCard(UI.Pages.Plugins, "fakePing", "Фейк пинг", false, 2, function(en)
		Mod.setFakePing(en)
	end)
	fakePingCard.AddNote("Локально закрепляет персонажа, камера остаётся под управлением. Это не изменение сетевого пинга.")
	local freecamCard = Mod.createFeatureCard(UI.Pages.Plugins, "freecam", "Фри кам", false, 3, function(en)
		Mod.setFreecam(en)
	end)
	freecamCard.AddNote("Закройте меню: мышь — обзор, WASD — движение, Q/E — вниз/вверх, Shift — быстрее.")
	local pearlCard = Mod.createFeatureCard(UI.Pages.Plugins, "clickPearl", "Click Pearl", false, 2, function() end)
	pearlCard.HideCheckbox()
	pearlCard.AddNote("По бинду берёт Ender Pearl, нажимает ПКМ и сразу возвращает прежний предмет.")
	pearlCard.OnPress = function()
		if State.isClickPearl or State.isElytraAction or State.isAttacking or State.isAutoEating or State.isAutoTotem or State.isHoldingRMB then return end
		local char = LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local previous = char:FindFirstChildOfClass("Tool")
		State.isClickPearl = true
		task.spawn(function()
			local ok, err = pcall(function()
				if not Mod.equipItemByName("Ender Pearl") then
					Mod.notify("Click Pearl", "Ender Pearl не найден", "info")
					return
				end
				if State.isDestroyed or LocalPlayer.Character ~= char or hum.Health <= 0 then return end
				Mod.clickRMB(0.05)
			end)
			local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
			if not State.isDestroyed and LocalPlayer.Character == char and hum.Parent and hum.Health > 0 then
				if previous and (previous.Parent == bp or previous.Parent == char) then
					pcall(function() hum:EquipTool(previous) end)
				elseif not previous then
					pcall(function() hum:UnequipTools() end)
				end
			end
			State.isClickPearl = false
			if not ok and not State.isDestroyed then Mod.addLog("Click Pearl", tostring(err), "off") end
		end)
	end
	local friendCard = Mod.createFeatureCard(UI.Pages.Plugins, "clickFriend", "Click Friend", false, 1, function() end)
	friendCard.HideCheckbox()
	friendCard.OnPress = function()
		Mod.clickFriendPress()
	end
	friendCard.AddNote("Назначьте клавишу, наведите камеру или мышь на игрока и нажмите её — игрок станет другом. Повторное нажатие на него убирает из друзей. Друзья исключены из атаки, булавы, HP-виджета и частиц.")

	local friendList = friendCard.AddContainer()

	function Mod.refreshFriendList()
		for _, child in ipairs(friendList:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end

		local count = 0
		for userId, name in pairs(State.friends) do
			count += 1

			local rowF = Instance.new("Frame")
			rowF.Size = UDim2.new(1, 0, 0, 28)
			rowF.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
			rowF.BackgroundTransparency = 0.4
			rowF.BorderSizePixel = 0
			rowF.LayoutOrder = count
			rowF.ZIndex = 25
			rowF.Parent = friendList
			addCorner(rowF, UDim.new(0, 7))
			addStroke(rowF, THEME.AccentSoft, 1, 0.55)

			local nameL = Instance.new("TextLabel")
			nameL.Size = UDim2.new(1, -44, 1, 0)
			nameL.Position = UDim2.new(0, 10, 0, 0)
			nameL.BackgroundTransparency = 1
			nameL.Text = name
			nameL.TextColor3 = THEME.TextPrimary
			nameL.Font = Enum.Font.GothamMedium
			nameL.TextSize = 12
			nameL.TextXAlignment = Enum.TextXAlignment.Left
			nameL.TextTruncate = Enum.TextTruncate.AtEnd
			nameL.ZIndex = 26
			nameL.Parent = rowF

			local delBtn = Instance.new("TextButton")
			delBtn.AnchorPoint = Vector2.new(1, 0.5)
			delBtn.Size = UDim2.fromOffset(22, 20)
			delBtn.Position = UDim2.new(1, -6, 0.5, 0)
			delBtn.BackgroundColor3 = THEME.PillBg
			delBtn.Text = "✕"
			delBtn.TextColor3 = THEME.TextSecondary
			delBtn.Font = Enum.Font.GothamBold
			delBtn.TextSize = 11
			delBtn.AutoButtonColor = false
			delBtn.BorderSizePixel = 0
			delBtn.ZIndex = 26
			delBtn.Parent = rowF
			addCorner(delBtn, UDim.new(0, 5))

			delBtn.MouseEnter:Connect(function()
				S.Tween:Create(delBtn, TweenInfo.new(0.12), { BackgroundColor3 = THEME.Danger, TextColor3 = Color3.fromRGB(255, 255, 255) }):Play()
			end)
			delBtn.MouseLeave:Connect(function()
				S.Tween:Create(delBtn, TweenInfo.new(0.12), { BackgroundColor3 = THEME.PillBg, TextColor3 = THEME.TextSecondary }):Play()
			end)
			delBtn.MouseButton1Click:Connect(function()
				Mod.removeFriend(userId)
			end)
		end

		if count == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 22)
			empty.BackgroundTransparency = 1
			empty.Text = "Список друзей пуст"
			empty.TextColor3 = THEME.TextMuted
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 11
			empty.TextXAlignment = Enum.TextXAlignment.Left
			empty.ZIndex = 25
			empty.Parent = friendList
		end
	end

	Mod.refreshFriendList()
end

-- MM2: локальное определение видимых клиенту предметов и подсветка.
if Mode == "MM2" and false then -- MM2 отключён до официального восстановления.
	State.mm2Highlights = {}
	function Mod.clearMM2Highlights()
		for player, highlight in pairs(State.mm2Highlights) do
			highlight:Destroy()
			State.mm2Highlights[player] = nil
		end
	end
	function Mod.updateMM2Highlights()
		if not Settings.MM2RevealEnabled or State.isDestroyed then return end
		local alive = {}
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local char = player.Character
				if char and char.Parent then
					alive[player] = true
					local highlight = State.mm2Highlights[player]
					if not highlight or not highlight.Parent or highlight.Adornee ~= char then
						if highlight then highlight:Destroy() end
						highlight = Instance.new("Highlight")
						highlight.Name = "RoblavanMM2Reveal"
						highlight.Adornee = char
						highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						highlight.FillTransparency = 0.55
						highlight.OutlineTransparency = 0.05
						highlight.Parent = UI.ScreenGui
						State.mm2Highlights[player] = highlight
					end
					local backpack = player:FindFirstChildOfClass("Backpack")
					local knife = (backpack and backpack:FindFirstChild("Knife")) or char:FindFirstChild("Knife")
					local gun = (backpack and backpack:FindFirstChild("Gun")) or char:FindFirstChild("Gun")
					local color = knife and Color3.fromRGB(245, 65, 75) or (gun and Color3.fromRGB(70, 145, 255) or Color3.fromRGB(80, 225, 120))
					highlight.FillColor, highlight.OutlineColor = color, color
				end
			end
		end
		for player, highlight in pairs(State.mm2Highlights) do
			if not alive[player] then highlight:Destroy(); State.mm2Highlights[player] = nil end
		end
	end
	local reveal = Mod.createFeatureCard(UI.Pages.Visuals, "mm2Reveal", "Знать всех", false, 1, function(en)
		Settings.MM2RevealEnabled = en
		if en then Mod.updateMM2Highlights() else Mod.clearMM2Highlights() end
	end)
	reveal.AddNote("Подсветка сквозь стены: Knife — красный, Gun — синий, остальные — зелёный. Видны только предметы, доступные клиенту.")
	local infoHud = Mod.createFeatureCard(UI.Pages.Visuals, "infoHud", "HUD", false, 2, function(en)
		Settings.InfoHudEnabled = en
		if UI.InfoHud then UI.InfoHud.Visible = en end
		if UI.TpsHud then UI.TpsHud.Visible = en end
		if UI.KeybindHud then UI.KeybindHud.Visible = en end
	end)
	infoHud.AddNote("Координаты, профиль, FPS, пинг, TPS и назначенные клавиши.")
	local kill = Mod.createFeatureCard(UI.Pages.Murder, "mm2KillAll", "Убить всех", false, 1, function() end)
	kill.HideCheckbox()
	kill.AddNote("Нажмите бинд: игроки временно перемещаются к вам без кликов мыши.")
	kill.OnPress = function()
		if State.mm2KillRunning then return end
		State.mm2KillRunning = true
		task.spawn(function()
			local ok, err = pcall(function()
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not root then return end
				local untilTime = os.clock() + 1.35
				local moving = true
				task.spawn(function()
					while moving and not State.isDestroyed and root.Parent and os.clock() < untilTime do
						for _, player in ipairs(S.Players:GetPlayers()) do
							if player ~= LocalPlayer and player.Character then
								local targetRoot = player.Character:FindFirstChild("HumanoidRootPart")
								local hum = player.Character:FindFirstChildOfClass("Humanoid")
								if targetRoot and hum and hum.Health > 0 then
									targetRoot.CFrame = root.CFrame * CFrame.new(0, 0, -3)
								end
							end
						end
						S.Run.Heartbeat:Wait()
					end
				end)
				S.Run.Heartbeat:Wait()
				task.wait(1)
				moving = false
			end)
			State.mm2KillRunning = false
			if not ok and not State.isDestroyed then Mod.notify("Убить всех", tostring(err), "info") end
		end)
	end
	local pickup = Mod.createFeatureCard(UI.Pages.Innocent, "mm2PickupGun", "Подобрать пистолет", false, 2, function() end)
	pickup.HideCheckbox()
	pickup.AddNote("Ищет GunDrop в Workspace: сначала пытается переместить его к вам, затем при необходимости телепортируется к нему и обратно.")
	pickup.OnPress = function()
		if State.mm2PickupRunning then return end
		State.mm2PickupRunning = true
		task.spawn(function()
			local ok, err = pcall(function()
				local bank = workspace:FindFirstChild("Bank2", true)
				local workplace = workspace:FindFirstChild("Workplace", true)
				local house = workspace:FindFirstChild("House2", true)
				local gun = (bank and bank:FindFirstChild("GunDrop", true))
					or (workplace and workplace:FindFirstChild("GunDrop", true))
					or (house and house:FindFirstChild("GunDrop", true))
					or workspace:FindFirstChild("GunDrop", true)
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not gun or not root then Mod.notify("Пистолет", "GunDrop в Workspace не найден", "info"); return end
				local part = gun:IsA("BasePart") and gun or gun:FindFirstChildWhichIsA("BasePart", true)
				if not part then Mod.notify("Пистолет", "У GunDrop нет детали", "info"); return end
				local gunPosition = part.Position
				pcall(function()
					if gun:IsA("Model") then gun:PivotTo(root.CFrame) else part.CFrame = root.CFrame end
				end)
				task.wait(1)
				if State.isDestroyed or LocalPlayer.Character ~= char or not root.Parent then return end
				local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
				if (bp and bp:FindFirstChild("Gun")) or char:FindFirstChild("Gun") or not gun:IsDescendantOf(workspace) then return end
				local saved = root.CFrame
				local destination = part.Parent and part.Position or gunPosition
				root.CFrame = CFrame.new(destination + Vector3.new(0, 2, 0)) * (saved - saved.Position)
				task.wait(0.3)
				if not State.isDestroyed and LocalPlayer.Character == char and root.Parent then root.CFrame = saved end
			end)
			State.mm2PickupRunning = false
			if not ok and not State.isDestroyed then Mod.notify("Пистолет", tostring(err), "info") end
		end)
	end
	function Mod.restoreCoinCollisions()
		local saved = State.coinCollisions
		State.coinCollisions = nil
		if saved then
			for part, canCollide in pairs(saved) do
				if part.Parent then part.CanCollide = canCollide end
			end
		end
	end
	local coinCard = Mod.createFeatureCard(UI.Pages.Innocent, "mm2Coins", "Авто фарм монет", false, 1, function(en)
		State.mm2CoinsEnabled = en
		State.mm2CoinsGeneration = (State.mm2CoinsGeneration or 0) + 1
		if not en then Mod.restoreCoinCollisions(); return end
		local generation = State.mm2CoinsGeneration
		task.spawn(function()
			local attempted = {}
			while State.mm2CoinsEnabled and State.mm2CoinsGeneration == generation and not State.isDestroyed do
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local coin, part, nearest = nil, nil, math.huge
				if root and hum and hum.Health > 0 then
					for _, obj in ipairs(workspace:GetDescendants()) do
						if obj.Name == "Coin_Server" and (not attempted[obj] or os.clock() - attempted[obj] > 5) then
							local p = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
							if p then
								local distance = (p.Position - root.Position).Magnitude
								if distance < nearest then coin, part, nearest = obj, p, distance end
							end
						end
					end
				end
				if coin and part and root then
					attempted[coin] = os.clock()
					local original = part.Position
					pcall(function()
						if coin:IsA("Model") then coin:PivotTo(root.CFrame) else part.CFrame = root.CFrame end
					end)
					task.wait(0.3)
					if State.mm2CoinsEnabled and State.mm2CoinsGeneration == generation and not State.isDestroyed and LocalPlayer.Character == char and root.Parent and coin:IsDescendantOf(workspace) then
						local pos = part.Parent and part.Position or original
						-- Локальное перемещение не доказывает подбор: возвращаемся к исходной точке монеты.
						if (pos - root.Position).Magnitude < 3 then pos = original end
						local destination = pos + Vector3.new(0, 1.5, 0)
						local deadline = os.clock() + 8
						Mod.restoreCoinCollisions()
						local saved = {}
						State.coinCollisions = saved
						while State.mm2CoinsEnabled and State.mm2CoinsGeneration == generation and not State.isDestroyed and LocalPlayer.Character == char and root.Parent and hum.Health > 0 and coin:IsDescendantOf(workspace) and os.clock() < deadline do
							for _, bodyPart in ipairs(char:GetDescendants()) do
								if bodyPart:IsA("BasePart") then
									if saved[bodyPart] == nil then saved[bodyPart] = bodyPart.CanCollide end
									bodyPart.CanCollide = false
								end
							end
							local delta = destination - root.Position
							if delta.Magnitude < 1 then break end
							local dt = S.Run.Heartbeat:Wait()
							if not State.mm2CoinsEnabled or State.mm2CoinsGeneration ~= generation or State.isDestroyed or LocalPlayer.Character ~= char or not root.Parent then break end
							local step = math.min(delta.Magnitude, Settings.CoinFarmSpeed * math.min(dt, 0.1))
							root.CFrame = root.CFrame + delta.Unit * step
							root.AssemblyLinearVelocity = Vector3.zero
						end
						if State.coinCollisions == saved then Mod.restoreCoinCollisions() end
					end
				else
					task.wait(1)
				end
				for obj, time in pairs(attempted) do if not obj.Parent or os.clock() - time > 10 then attempted[obj] = nil end end
				if coin then task.wait(0.1) end
			end
		end)
	end)
	coinCard.AddNote("Ищет Coin_Server: сначала перемещает монету к вам, затем плавно перемещается к ней.")
	coinCard.AddSlider("mm2CoinSpeed", "Скорость перемещения", 5, 100, Settings.CoinFarmSpeed, 1,
		function(v) return string.format("%d", v) end,
		function(v) Settings.CoinFarmSpeed = v end)
	local selectedPlayer
	function Mod.stopMM2Space()
		local session = State.mm2SpaceSession
		State.mm2SpaceSession = nil
		if not session then return end
		if session.bodyVelocity then session.bodyVelocity:Destroy() end
		if session.savedDestroyHeight ~= nil then
			pcall(function() workspace.FallenPartsDestroyHeight = session.savedDestroyHeight end)
		end
		if session.camera and session.camera.Parent and session.camera.CameraSubject == session.cameraTarget then
			session.camera.CameraSubject = session.cameraSubject
		end
		if session.humanoid and session.humanoid.Parent then
			pcall(function() session.humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, session.seatedEnabled) end)
			session.humanoid.AutoRotate = session.autoRotate
			session.humanoid.PlatformStand = session.platformStand
			if not session.platformStand and session.humanoid.Health > 0 then
				pcall(function() session.humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
			end
		end
		if session.root and session.root.Parent and LocalPlayer.Character == session.character then
			for _, part in ipairs(session.character:GetDescendants()) do
				if part:IsA("BasePart") then part.AssemblyAngularVelocity = Vector3.zero; part.AssemblyLinearVelocity = Vector3.zero end
			end
			session.root.CFrame = session.origin
		end
	end
	local spaceCard = Mod.createFeatureCard(UI.Pages.Innocent, "mm2Space", "Отправить игрока в космос", false, 3, function(en)
		if not en then Mod.stopMM2Space(); return end
		local character = LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not selectedPlayer or not selectedPlayer.Parent or not root or not humanoid then
			Mod.notify("Космос", "Выберите игрока и дождитесь персонажа", "info")
			task.defer(function() State.featureRegistry.mm2Space.SetState(false, false) end)
			return
		end
		local session = { root = root, character = character, origin = root.CFrame, target = selectedPlayer, started = os.clock(), humanoid = humanoid, autoRotate = humanoid.AutoRotate, platformStand = humanoid.PlatformStand, seatedEnabled = humanoid:GetStateEnabled(Enum.HumanoidStateType.Seated) }
		session.savedDestroyHeight = workspace.FallenPartsDestroyHeight
		pcall(function() workspace.FallenPartsDestroyHeight = 0 / 0 end)
		pcall(function() humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
		local velocity = Instance.new("BodyVelocity")
		velocity.Velocity = Vector3.zero
		velocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
		velocity.Parent = root
		session.bodyVelocity = velocity
		State.mm2SpaceSession = session
		task.spawn(function()
			local ok, err = pcall(function()
				while State.mm2SpaceSession == session and not State.isDestroyed and session.target.Parent do
					local targetChar = session.target.Character
					local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
					local targetRoot = targetHum and targetHum.RootPart
					local head = targetChar and targetChar:FindFirstChild("Head")
					local accessory = targetChar and targetChar:FindFirstChildOfClass("Accessory")
					local handle = accessory and accessory:FindFirstChild("Handle")
					local part = targetRoot or head or handle
					if LocalPlayer.Character ~= character or not root.Parent or humanoid.Health <= 0 then break end
					if part and targetHum and not targetHum.Sit then
						local camera = workspace.CurrentCamera
						if camera and not session.camera then session.camera, session.cameraSubject = camera, camera.CameraSubject end
						if camera then session.cameraTarget = head or handle or targetHum; camera.CameraSubject = session.cameraTarget end
						local deadline, angle = os.clock() + 2, 0
						local function fpos(pos, ang)
							if State.mm2SpaceSession ~= session or State.isDestroyed or not root.Parent or not part.Parent then return false end
							local cf = CFrame.new(part.Position) * pos * ang
							root.CFrame = cf
							if character.PrimaryPart then character:SetPrimaryPartCFrame(cf) end
							root.Velocity = Vector3.new(9e7, 9e8, 9e7)
							root.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
							task.wait()
							return true
						end
						repeat
							if not part.Parent or not targetHum.Parent then break end
							if part.Velocity.Magnitude < 50 then
								angle += 100
								for i = 1, 6 do
									local lead = targetHum.MoveDirection * (i <= 4 and part.Velocity.Magnitude / 1.25 or 1)
									if not fpos(CFrame.new(0, i % 2 == 1 and 1.5 or -1.5, 0) + lead, CFrame.Angles(math.rad(angle), 0, 0)) then break end
								end
							else
								local walk = targetHum.WalkSpeed
								local positions = { Vector3.new(0, 1.5, walk), Vector3.new(0, -1.5, -walk), Vector3.new(0, 1.5, walk), Vector3.new(0, -1.5, 0), Vector3.new(0, -1.5, 0), Vector3.new(0, -1.5, 0), Vector3.new(0, -1.5, 0) }
								for i, pos in ipairs(positions) do
									local angle90 = (i == 1 or i == 3 or i == 4 or i == 6) and math.rad(90) or 0
									if not fpos(CFrame.new(pos), CFrame.Angles(angle90, 0, 0)) then break end
								end
							end
						until os.clock() >= deadline or State.mm2SpaceSession ~= session or State.isDestroyed
						if State.mm2SpaceSession == session and LocalPlayer.Character == character and root.Parent and humanoid.Health > 0 then
							for _, bodyPart in ipairs(character:GetDescendants()) do
								if bodyPart:IsA("BasePart") then
									bodyPart.AssemblyLinearVelocity = Vector3.zero
									bodyPart.AssemblyAngularVelocity = Vector3.zero
								end
							end
							root.CFrame = session.origin * CFrame.new(0, 0.5, 0)
							pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end)
						end
					end
					if State.mm2SpaceSession == session and not State.isDestroyed then task.wait(0.5) end
				end
			end)
			if not ok and not State.isDestroyed then Mod.addLog("Космос", tostring(err), "off") end
			if State.mm2SpaceSession == session then
				local feature = State.featureRegistry.mm2Space
				if feature then feature.SetState(false, false) else Mod.stopMM2Space() end
			end
		end)
	end)
	spaceCard.AddNote("Выберите игрока: вращение и телепортация к нему до отключения. После отключения — возврат.")
	local playerList = spaceCard.AddContainer()
	local function refreshSpacePlayers()
		for _, child in ipairs(playerList:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
		local order = 0
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player ~= LocalPlayer then
				order += 1
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, 0, 0, 28)
				b.BackgroundColor3 = player == selectedPlayer and THEME.AccentSoft or THEME.PillBg
				b.BorderSizePixel = 0
				b.Text = player.Name
				b.TextColor3 = THEME.TextPrimary
				b.Font = Enum.Font.GothamMedium
				b.TextSize = 12
				b.LayoutOrder = order
				b.ZIndex = 25
				b.Parent = playerList
				addCorner(b, UDim.new(0, 6))
				b.MouseButton1Click:Connect(function()
					if State.mm2SpaceSession then Mod.notify("Космос", "Сначала выключите функцию", "info"); return end
					selectedPlayer = player
					refreshSpacePlayers()
				end)
			end
		end
	end
	trackConn(S.Players.PlayerAdded:Connect(refreshSpacePlayers))
	trackConn(S.Players.PlayerRemoving:Connect(function(player)
		if selectedPlayer == player then selectedPlayer = nil end
		task.defer(refreshSpacePlayers)
	end))
	refreshSpacePlayers()
	local sheriff = Mod.createFeatureCard(UI.Pages.Sheriff, "mm2SheriffKill", "Убить мардера", false, 1, function() end)
	sheriff.HideCheckbox()
	sheriff.AddNote("По бинду удерживает игрока с Knife перед вами во время кликов и ещё секунду.")
	sheriff.OnPress = function()
		if State.mm2SheriffRunning then return end
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then return end
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character then
				local target = player.Character
				local backpack = player:FindFirstChildOfClass("Backpack")
				local knife = target:FindFirstChild("Knife") or (backpack and backpack:FindFirstChild("Knife"))
				local targetRoot = target:FindFirstChild("HumanoidRootPart")
				local humanoid = target:FindFirstChildOfClass("Humanoid")
				if knife and targetRoot and humanoid and humanoid.Health > 0 then
					State.mm2SheriffRunning = true
					Mod.notify("Шериф", "Найден: " .. player.Name, "info")
					task.spawn(function()
						local moving = true
						local deadline = os.clock() + 1.35
						task.spawn(function()
							while moving and not State.isDestroyed and LocalPlayer.Character == char and root.Parent and targetRoot.Parent and humanoid.Health > 0 and os.clock() < deadline do
								pcall(function() targetRoot.CFrame = root.CFrame * CFrame.new(0, 0, -6) end)
								S.Run.Heartbeat:Wait()
							end
						end)
						local ok, err = pcall(function()
							S.Run.Heartbeat:Wait()
							Mod.pressLMB(0.05)
							Mod.clickRMB(0.05)
							task.wait(1)
						end)
						moving = false
						State.mm2SheriffRunning = false
						if not ok and not State.isDestroyed then Mod.notify("Шериф", tostring(err), "info") end
					end)
					return
				end
			end
		end
		Mod.notify("Шериф", "Игрок с Knife не найден", "info")
	end
end

-- Конфиги: файловое хранилище при наличии API среды, иначе память сессии.
do
	local http = game:GetService("HttpService")
	local folder = Mode == "MM2" and "RoblavanMM2Configs" or "RoblavanConfigs"
	local memory = {}
	local selected = nil
	local disk = type(writefile) == "function" and type(readfile) == "function"
		and type(listfiles) == "function" and type(makefolder) == "function" and type(isfolder) == "function"
	if disk then
		local ok = pcall(function() if not isfolder(folder) then makefolder(folder) end end)
		disk = ok
	end
	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(400, 430)
	card.BackgroundColor3 = THEME.CardBg
	card.BorderSizePixel = 0
	card.ZIndex = 22
	card.Parent = UI.Pages.Config
	addCorner(card, UDim.new(0, 11))
	addStroke(card, THEME.CardBorder, 1, 0.08)
	local function text(class, textValue, position, size)
		local obj = Instance.new(class)
		obj.Position, obj.Size = position, size
		obj.BackgroundColor3 = THEME.PillBg
		obj.BorderSizePixel = 0
		obj.Text = textValue
		obj.TextColor3 = THEME.TextPrimary
		obj.Font = Enum.Font.GothamMedium
		obj.TextSize = 12
		obj.ZIndex = 24
		obj.Parent = card
		addCorner(obj, UDim.new(0, 6))
		return obj
	end
	local title = text("TextLabel", "Конфиги", UDim2.fromOffset(14, 10), UDim2.new(1, -28, 0, 26))
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	local nameBox = text("TextBox", "", UDim2.fromOffset(14, 45), UDim2.new(1, -28, 0, 32))
	nameBox.PlaceholderText = "Название: буквы, цифры, _ или -"
	nameBox.ClearTextOnFocus = false
	local save = text("TextButton", "Сохранить", UDim2.fromOffset(14, 86), UDim2.fromOffset(116, 30))
	local load = text("TextButton", "Загрузить", UDim2.fromOffset(140, 86), UDim2.fromOffset(116, 30))
	local refresh = text("TextButton", "Обновить", UDim2.fromOffset(266, 86), UDim2.fromOffset(116, 30))
	local status = text("TextLabel", disk and "Файловое хранилище" or "Только до закрытия скрипта: файловый API недоступен", UDim2.fromOffset(14, 122), UDim2.new(1, -28, 0, 32))
	status.BackgroundTransparency = 1
	status.TextColor3 = THEME.TextSecondary
	status.TextWrapped = true
	status.TextXAlignment = Enum.TextXAlignment.Left
	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(14, 160)
	list.Size = UDim2.new(1, -28, 1, -174)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.CanvasSize = UDim2.new()
	list.ZIndex = 23
	list.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 5)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	local function validName(name)
		return type(name) == "string" and #name >= 1 and #name <= 40 and name:match("^[%w_-]+$") ~= nil
	end
	local function refreshList()
		for _, child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
		local names = {}
		if disk then
			local ok, files = pcall(listfiles, folder)
			if ok and type(files) == "table" then
				for _, path in ipairs(files) do
					local name = path:match("([^/\\]+)%.json$")
					if validName(name) then names[name] = true end
				end
			end
		else for name in pairs(memory) do names[name] = true end end
		local sorted = {}
		for name in pairs(names) do table.insert(sorted, name) end
		table.sort(sorted)
		for i, name in ipairs(sorted) do
			local row = Instance.new("TextButton")
			row.Size = UDim2.new(1, -4, 0, 30)
			row.BackgroundColor3 = name == selected and THEME.AccentSoft or THEME.PillBg
			row.BorderSizePixel = 0
			row.Text = name
			row.TextColor3 = THEME.TextPrimary
			row.Font = Enum.Font.GothamMedium
			row.TextSize = 12
			row.LayoutOrder = i
			row.ZIndex = 24
			row.Parent = list
			addCorner(row, UDim.new(0, 6))
			row.MouseButton1Click:Connect(function() selected = name; nameBox.Text = name; refreshList() end)
		end
	end
	local function saveConfig(name)
		if not validName(name) then status.Text = "Недопустимое название"; return false, status.Text end
		local data = { version = 1, controls = {}, features = {} }
		for id, control in pairs(State.configControls) do data.controls[id] = control.get() end
		for id, feature in pairs(State.featureRegistry) do
			local key = feature.GetKeybind()
			data.features[id] = { enabled = feature.GetState(), key = key and key.Name or "", keyType = key and key.EnumType == Enum.UserInputType and "mouse" or "keyboard" }
		end
		local ok, err = pcall(function()
			local encoded = http:JSONEncode(data)
			if disk then writefile(folder .. "/" .. name .. ".json", encoded) else memory[name] = encoded end
		end)
		status.Text = ok and ("Сохранён: " .. name) or ("Ошибка сохранения: " .. tostring(err))
		if ok then selected = name; refreshList() end
		return ok, status.Text
	end
	local function loadConfig(name)
		selected = name
		if not selected or not validName(selected) then status.Text = "Выберите конфиг в списке"; return false, status.Text end
		local ok, err = pcall(function()
			local raw = disk and readfile(folder .. "/" .. selected .. ".json") or memory[selected]
			local data = http:JSONDecode(raw)
			assert(type(data) == "table" and type(data.controls) == "table" and type(data.features) == "table", "Неверный формат")
			for id, value in pairs(data.controls) do
				local control = State.configControls[id]
				if control then
					local applied, why = pcall(control.set, value)
					if not applied then error("Параметр " .. tostring(id) .. ": " .. tostring(why)) end
				end
			end
			for id, value in pairs(data.features) do
				local feature = State.featureRegistry[id]
				if feature and type(value) == "table" then
					local key
					if type(value.key) == "string" and value.key ~= "" then
						pcall(function()
							if value.keyType == "mouse" and value.key == "MouseButton3" then key = Enum.UserInputType.MouseButton3
							else key = Enum.KeyCode[value.key] end
						end)
					end
					feature.SetKeybind(key ~= Enum.KeyCode.Unknown and key or nil)
					if type(value.enabled) == "boolean" and not feature.OnPress then feature.SetState(value.enabled, false) end
				end
			end
		end)
		status.Text = ok and ("Загружен: " .. selected) or ("Ошибка загрузки: " .. tostring(err))
		return ok, status.Text
	end
	Mod.saveConfig = saveConfig
	Mod.loadConfig = loadConfig
	function Mod.deleteConfig(name)
		if not validName(name) then return false, "Invalid config name" end
		if disk and type(delfile) ~= "function" then return false, "File deletion is unavailable" end
		local ok, err = pcall(function()
			if disk then delfile(folder .. "/" .. name .. ".json") else assert(memory[name], "Config not found"); memory[name] = nil end
		end)
		if ok then if selected == name then selected = nil end; refreshList() end
		return ok, ok and ("Deleted: " .. name) or tostring(err)
	end
	save.MouseButton1Click:Connect(function() saveConfig(nameBox.Text) end)
	load.MouseButton1Click:Connect(function() loadConfig(selected) end)
	refresh.MouseButton1Click:Connect(refreshList)
	refreshList()
end

-- 7. Наполнение вкладок Настройки и Логи
do
	local CARD_WIDTH = 316
	local HEADER_HEIGHT = 44

	local backgroundCard = Instance.new("Frame")
	backgroundCard.Size = UDim2.fromOffset(CARD_WIDTH, 145)
	backgroundCard.BackgroundColor3 = THEME.CardBg
	backgroundCard.BorderSizePixel = 0
	backgroundCard.LayoutOrder = 5
	backgroundCard.ZIndex = 22
	backgroundCard.Parent = UI.Pages.Settings
	addCorner(backgroundCard, UDim.new(0, 11))
	addStroke(backgroundCard, THEME.CardBorder, 1, 0.08)
	local backgroundTitle = Instance.new("TextLabel")
	backgroundTitle.Size = UDim2.new(1, -32, 0, 38)
	backgroundTitle.Position = UDim2.fromOffset(16, 5)
	backgroundTitle.BackgroundTransparency = 1
	backgroundTitle.Text = "Фон меню"
	backgroundTitle.TextColor3 = THEME.TextPrimary
	backgroundTitle.Font = Enum.Font.GothamMedium
	backgroundTitle.TextSize = 15
	backgroundTitle.TextXAlignment = Enum.TextXAlignment.Left
	backgroundTitle.ZIndex = 24
	backgroundTitle.Parent = backgroundCard
	local backgroundMode, backgroundButtons = "snow", {}
	local function setBackground(mode)
		if mode ~= "dots" and mode ~= "snow" and mode ~= "space" then return end
		backgroundMode = mode
		State.menuBackgroundMode = mode
		UI.SpaceBackground.Visible = mode == "space"
		State.snowSurfaces = nil
		for _, p in ipairs(State.menuWeather) do
			p.obj.Parent = UI.MenuWeather
			p.obj.ZIndex = 15
			p.obj.Visible = mode == "snow"
			p.y = math.random()
			p.rest = nil
		end
		function Mod.applySnowCap(card)
			if not card or not card:IsA("Frame") then return end
			local snow = card:FindFirstChild("SnowCap")
			if not snow then
				snow = Instance.new("Frame")
				snow.Name = "SnowCap"
				snow.Size = UDim2.new(1, -12, 0, 6)
				snow.Position = UDim2.fromOffset(6, 0)
				snow.BackgroundColor3 = Color3.fromRGB(240, 247, 255)
				snow.BorderSizePixel = 0
				snow.ZIndex = 30
				snow.Parent = card
				addCorner(snow, UDim.new(1, 0))
				local isSmall = card == UI.TpsHud
				local isMedium = card == UI.KeybindHud
				if isSmall then
					snow.Size = UDim2.new(1, -18, 0, 3)
					snow.Position = UDim2.fromOffset(9, 0)
				elseif card == UI.InfoHud then
					snow.Size = UDim2.new(1, -58, 0, 6)
					snow.Position = UDim2.fromOffset(52, 0)
				elseif isMedium then
					snow.Size = UDim2.new(1, -18, 0, 5)
					snow.Position = UDim2.fromOffset(9, 0)
				end
				local moundCount = isSmall and 3 or (isMedium and 5 or 7)
				for i = 1, moundCount do
					local mound = Instance.new("Frame")
					mound.AnchorPoint = Vector2.new(0.5, 0)
					mound.Position = UDim2.new(i / (moundCount + 1), 0, 0, 0)
					mound.Size = isSmall and UDim2.fromOffset(15, 5) or (isMedium and UDim2.fromOffset(19 + (i % 2) * 4, 8) or UDim2.fromOffset(20 + (i % 3) * 6, 9 + (i % 2) * 4))
					mound.BackgroundColor3 = Color3.fromRGB(240, 247, 255)
					mound.BorderSizePixel = 0
					mound.ZIndex = 30
					mound.Parent = snow
					addCorner(mound, UDim.new(1, 0))
				end
			end
			snow.Visible = mode == "snow"
		end
		for _, page in pairs(UI.Pages) do
			for _, card in ipairs(page:GetChildren()) do
				if card:IsA("Frame") then Mod.applySnowCap(card) end
			end
		end
		for _, hud in ipairs({ UI.InfoHud, UI.TpsHud, UI.KeybindHud, UI.TargetHPHud }) do
			Mod.applySnowCap(hud)
		end
		for _, p in ipairs(State.animatedSparks) do
			p.obj.Visible = mode == "dots"
			p.obj.BackgroundColor3 = mode == "space" and Color3.fromRGB(220, 230, 255) or THEME.Accent
		end
		for _, p in ipairs(State.animatedOrbs) do p.obj.Visible = mode == "dots" end
		for key, button in pairs(backgroundButtons) do
			button.BackgroundColor3 = key == mode and THEME.AccentSoft or THEME.PillBg
		end
	end
	for i, entry in ipairs({ { "dots", "Точки" }, { "snow", "Снег" }, { "space", "Космос" } }) do
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(16 + (i - 1) * 94, 53)
		b.Size = UDim2.fromOffset(86, 34)
		b.BackgroundColor3 = THEME.PillBg
		b.BorderSizePixel = 0
		b.Text = entry[2]
		b.TextColor3 = THEME.TextPrimary
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.ZIndex = 24
		b.Parent = backgroundCard
		addCorner(b, UDim.new(0, 6))
		backgroundButtons[entry[1]] = b
		b.MouseButton1Click:Connect(function() setBackground(entry[1]) end)
	end
	local backgroundNote = Instance.new("TextLabel")
	backgroundNote.Position = UDim2.fromOffset(16, 95)
	backgroundNote.Size = UDim2.new(1, -32, 0, 35)
	backgroundNote.BackgroundTransparency = 1
	backgroundNote.Text = "Одновременно выбран только один эффект."
	backgroundNote.TextColor3 = THEME.TextMuted
	backgroundNote.Font = Enum.Font.Gotham
	backgroundNote.TextSize = 11
	backgroundNote.TextWrapped = true
	backgroundNote.ZIndex = 24
	backgroundNote.Parent = backgroundCard
	State.configControls["menuBackground"] = { get = function() return backgroundMode end, set = setBackground }
	setBackground("snow")
	local infoCard = Instance.new("Frame")
	infoCard.Size = UDim2.fromOffset(CARD_WIDTH, 152)
	infoCard.BackgroundColor3 = THEME.CardBg
	infoCard.BorderSizePixel = 0
	infoCard.LayoutOrder = 1
	infoCard.ZIndex = 22
	infoCard.Parent = UI.Pages.Settings
	addCorner(infoCard, UDim.new(0, 11))
	addStroke(infoCard, THEME.CardBorder, 1, 0.08)

	local hLbl = Instance.new("TextLabel")
	hLbl.Size = UDim2.new(1, -32, 0, HEADER_HEIGHT)
	hLbl.Position = UDim2.new(0, 16, 0, 0)
	hLbl.BackgroundTransparency = 1
	hLbl.Text = "Roblavan HUB • Система"
	hLbl.TextColor3 = THEME.TextPrimary
	hLbl.Font = Enum.Font.GothamMedium
	hLbl.TextSize = 15
	hLbl.TextXAlignment = Enum.TextXAlignment.Left
	hLbl.ZIndex = 24
	hLbl.Parent = infoCard

	local div1 = Instance.new("Frame")
	div1.Size = UDim2.new(1, 0, 0, 1)
	div1.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
	div1.BackgroundColor3 = THEME.CardDivider
	div1.BorderSizePixel = 0
	div1.ZIndex = 23
	div1.Parent = infoCard

	local volLbl = Instance.new("TextLabel")
	volLbl.Size = UDim2.new(1, -88, 0, 20)
	volLbl.Position = UDim2.new(0, 16, 0, 58)
	volLbl.BackgroundTransparency = 1
	volLbl.Text = "Громкость звуков"
	volLbl.TextColor3 = THEME.TextPrimary
	volLbl.Font = Enum.Font.GothamMedium
	volLbl.TextSize = 14
	volLbl.TextXAlignment = Enum.TextXAlignment.Left
	volLbl.ZIndex = 24
	volLbl.Parent = infoCard

	local volPill = Instance.new("TextLabel")
	volPill.Size = UDim2.fromOffset(48, 20)
	volPill.Position = UDim2.new(1, -64, 0, 58)
	volPill.BackgroundColor3 = THEME.PillBg
	volPill.Text = tostring(math.floor(Settings.Sounds.Volume * 100)) .. "%"
	volPill.TextColor3 = THEME.TextSecondary
	volPill.Font = Enum.Font.GothamBold
	volPill.TextSize = 11
	volPill.ZIndex = 24
	volPill.Parent = infoCard
	addCorner(volPill, UDim.new(0, 5))

	local vHit = Instance.new("Frame")
	vHit.Size = UDim2.new(1, -32, 0, 20)
	vHit.Position = UDim2.new(0, 16, 0, 82)
	vHit.BackgroundTransparency = 1
	vHit.ZIndex = 24
	vHit.Parent = infoCard

	local vTrack = Instance.new("Frame")
	vTrack.AnchorPoint = Vector2.new(0, 0.5)
	vTrack.Size = UDim2.new(1, 0, 0, 3)
	vTrack.Position = UDim2.fromScale(0, 0.5)
	vTrack.BackgroundColor3 = THEME.SliderTrack
	vTrack.BorderSizePixel = 0
	vTrack.ZIndex = 25
	vTrack.Parent = vHit
	addCorner(vTrack, UDim.new(1, 0))

	local vAlpha0 = math.clamp(Settings.Sounds.Volume / 1.5, 0, 1)
	local vFill = Instance.new("Frame")
	vFill.Size = UDim2.new(vAlpha0, 0, 1, 0)
	vFill.BackgroundColor3 = THEME.AccentSoft
	vFill.BorderSizePixel = 0
	vFill.ZIndex = 26
	vFill.Parent = vTrack
	addCorner(vFill, UDim.new(1, 0))

	local vThumb = Instance.new("Frame")
	vThumb.AnchorPoint = Vector2.new(0.5, 0.5)
	vThumb.Size = UDim2.fromOffset(5, 13)
	vThumb.Position = UDim2.new(vAlpha0, 0, 0.5, 0)
	vThumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	vThumb.BorderSizePixel = 0
	vThumb.ZIndex = 27
	vThumb.Parent = vTrack
	addCorner(vThumb, UDim.new(1, 0))

	local function updVol(mx)
		local w = vTrack.AbsoluteSize.X
		if w <= 0 then return end
		local a = math.clamp((mx - vTrack.AbsolutePosition.X) / w, 0, 1)
		local val = math.floor(a * 150 + 0.5) / 100
		Settings.Sounds.Volume = val
		volPill.Text = tostring(math.floor(val * 100 + 0.5)) .. "%"
		vFill.Size = UDim2.new(a, 0, 1, 0)
		vThumb.Position = UDim2.new(a, 0, 0.5, 0)
	end
	State.sliderUpdaters["soundVolume"] = updVol
	State.configControls["soundVolume"] = {
		get = function() return Settings.Sounds.Volume end,
		set = function(v)
			if type(v) ~= "number" or v ~= v then return end
			v = math.clamp(v, 0, 1.5)
			Settings.Sounds.Volume = v
			volPill.Text = tostring(math.floor(v * 100 + 0.5)) .. "%"
			vFill.Size = UDim2.new(v / 1.5, 0, 1, 0)
			vThumb.Position = UDim2.new(v / 1.5, 0, 0.5, 0)
		end
	}
	vHit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			State.activeSlider = "soundVolume"
			updVol(inp.Position.X)
		end
	end)

	local keyHint = Instance.new("TextLabel")
	keyHint.Size = UDim2.new(1, -32, 0, 20)
	keyHint.Position = UDim2.new(0, 16, 1, -32)
	keyHint.BackgroundTransparency = 1
	keyHint.Text = "Открыть / закрыть меню: RightShift"
	keyHint.TextColor3 = THEME.TextMuted
	keyHint.Font = Enum.Font.Gotham
	keyHint.TextSize = 11
	keyHint.TextXAlignment = Enum.TextXAlignment.Left
	keyHint.ZIndex = 24
	keyHint.Parent = infoCard

	local paletteCard = Instance.new("Frame")
	paletteCard.Size = UDim2.fromOffset(CARD_WIDTH, 225)
	paletteCard.BackgroundColor3 = THEME.CardBg
	paletteCard.BorderSizePixel = 0
	paletteCard.LayoutOrder = 2
	paletteCard.ZIndex = 22
	paletteCard.Parent = UI.Pages.Settings
	addCorner(paletteCard, UDim.new(0, 11))
	addStroke(paletteCard, THEME.CardBorder, 1, 0.08)
	local paletteTitle = Instance.new("TextLabel")
	paletteTitle.Size = UDim2.new(1, -32, 0, 38)
	paletteTitle.Position = UDim2.fromOffset(16, 5)
	paletteTitle.BackgroundTransparency = 1
	paletteTitle.Text = "Основной цвет"
	paletteTitle.TextColor3 = THEME.TextPrimary
	paletteTitle.Font = Enum.Font.GothamMedium
	paletteTitle.TextSize = 15
	paletteTitle.TextXAlignment = Enum.TextXAlignment.Left
	paletteTitle.ZIndex = 24
	paletteTitle.Parent = paletteCard
	local palette = {
		Color3.fromRGB(182, 108, 242), Color3.fromRGB(80, 155, 255),
		Color3.fromRGB(64, 210, 205), Color3.fromRGB(83, 211, 135),
		Color3.fromRGB(245, 195, 74), Color3.fromRGB(255, 140, 68),
		Color3.fromRGB(239, 83, 105), Color3.fromRGB(245, 110, 183),
		Color3.fromRGB(225, 225, 235), Color3.fromRGB(115, 125, 150)
	}
	local currentColor = 1
	local buttons = {}
	local function parseHex(value)
		if type(value) ~= "string" then return nil end
		local hex = value:match("^#?(%x%x%x%x%x%x)$")
		if not hex then return nil end
		return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
	end
	local function hexColor(color)
		return string.format("#%02X%02X%02X", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
	end
	local accentInput
	local function applyAccent(index)
		local newAccent = type(index) == "number" and palette[index] or parseHex(index)
		if not newAccent then return end
		local oldAccent, oldSoft, oldBright = THEME.Accent, THEME.AccentSoft, THEME.AccentBright
		local newSoft = newAccent:Lerp(Color3.new(0, 0, 0), 0.27)
		local newBright = newAccent:Lerp(Color3.new(1, 1, 1), 0.27)
		local function replace(color)
			if color == oldAccent then return newAccent end
			if color == oldSoft then return newSoft end
			if color == oldBright then return newBright end
			return color
		end
		THEME.Accent, THEME.AccentSoft, THEME.AccentBright = newAccent, newSoft, newBright
		currentColor = type(index) == "number" and index or hexColor(newAccent)
		if accentInput then accentInput.Text = hexColor(newAccent) end
		for _, obj in ipairs(UI.ScreenGui:GetDescendants()) do
			if not obj:IsDescendantOf(paletteCard) then
				if obj:IsA("GuiObject") then obj.BackgroundColor3 = replace(obj.BackgroundColor3) end
				if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then obj.TextColor3 = replace(obj.TextColor3) end
				if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then obj.ImageColor3 = replace(obj.ImageColor3) end
				if obj:IsA("ScrollingFrame") then obj.ScrollBarImageColor3 = replace(obj.ScrollBarImageColor3) end
				if obj:IsA("UIStroke") then obj.Color = replace(obj.Color) end
				if obj:IsA("UIGradient") then
					local points = {}
					for _, point in ipairs(obj.Color.Keypoints) do table.insert(points, ColorSequenceKeypoint.new(point.Time, replace(point.Value))) end
					obj.Color = ColorSequence.new(points)
				end
			end
		end
		for _, entry in pairs(State.chineseHats) do
			for _, part in ipairs(entry.model:GetChildren()) do if part:IsA("BasePart") then part.Color = newAccent end end
		end
		for i, button in ipairs(buttons) do button.Text = i == index and "✓" or "" end
		if State.activeParticleEmitter then
			State.activeParticleEmitter.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, newAccent), ColorSequenceKeypoint.new(0.5, newBright), ColorSequenceKeypoint.new(1, Color3.fromRGB(245, 235, 255)) })
		end
		if Settings.WorldParticlesEnabled then State.worldDirty = true end
	end
	accentInput = Instance.new("TextBox")
	accentInput.Size = UDim2.fromOffset(172, 30)
	accentInput.Position = UDim2.fromOffset(16, 137)
	accentInput.BackgroundColor3 = THEME.PillBg
	accentInput.BorderSizePixel = 0
	accentInput.Text = hexColor(THEME.Accent)
	accentInput.PlaceholderText = "#RRGGBB"
	accentInput.ClearTextOnFocus = false
	accentInput.TextColor3 = THEME.TextPrimary
	accentInput.Font = Enum.Font.GothamMedium
	accentInput.TextSize = 13
	accentInput.ZIndex = 24
	accentInput.Parent = paletteCard
	addCorner(accentInput, UDim.new(0, 6))
	local accentApply = Instance.new("TextButton")
	accentApply.Size = UDim2.fromOffset(94, 30)
	accentApply.Position = UDim2.fromOffset(196, 137)
	accentApply.BackgroundColor3 = THEME.PillBg
	accentApply.BorderSizePixel = 0
	accentApply.Text = "Применить"
	accentApply.TextColor3 = THEME.TextPrimary
	accentApply.Font = Enum.Font.GothamMedium
	accentApply.TextSize = 12
	accentApply.ZIndex = 24
	accentApply.Parent = paletteCard
	addCorner(accentApply, UDim.new(0, 6))
	accentApply.MouseButton1Click:Connect(function()
		if parseHex(accentInput.Text) then applyAccent(accentInput.Text) else Mod.notify("Цвет", "Введите цвет в формате #RRGGBB", "info") end
	end)
	for i, color in ipairs(palette) do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(42, 34)
		button.Position = UDim2.fromOffset(16 + ((i - 1) % 5) * 56, 48 + math.floor((i - 1) / 5) * 42)
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.Text = i == 1 and "✓" or ""
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 18
		button.ZIndex = 24
		button.Parent = paletteCard
		addCorner(button, UDim.new(0, 7))
		buttons[i] = button
		button.MouseButton1Click:Connect(function() applyAccent(i) end)
	end
	State.configControls["accentPalette"] = { get = function() return currentColor end, set = applyAccent }
	local skyPalette = Instance.new("Frame")
	skyPalette.Size = UDim2.fromOffset(CARD_WIDTH, 260)
	skyPalette.BackgroundColor3 = THEME.CardBg
	skyPalette.BorderSizePixel = 0
	skyPalette.LayoutOrder = 6
	skyPalette.ZIndex = 22
	skyPalette.Parent = UI.Pages.Visuals
	if Mod.applySnowCap then Mod.applySnowCap(skyPalette) end
	addCorner(skyPalette, UDim.new(0, 11))
	addStroke(skyPalette, THEME.CardBorder, 1, 0.08)
	local skyTitle = Instance.new("TextLabel")
	skyTitle.Size = UDim2.new(1, -32, 0, 38)
	skyTitle.Position = UDim2.fromOffset(16, 5)
	skyTitle.BackgroundTransparency = 1
	skyTitle.Text = "Цвет анимированного неба"
	skyTitle.TextColor3 = THEME.TextPrimary
	skyTitle.Font = Enum.Font.GothamMedium
	skyTitle.TextSize = 15
	skyTitle.TextXAlignment = Enum.TextXAlignment.Left
	skyTitle.ZIndex = 24
	skyTitle.Parent = skyPalette
	local skyInput = accentInput:Clone()
	skyInput.Text = "#B66CF2"
	skyInput.Position = UDim2.fromOffset(16, 137)
	skyInput.Parent = skyPalette
	local skyButtons = {}
	local skyValue = "auto"
	local function setSkyColor(value)
		if value == "auto" then
			Settings.SkyColor = nil
			skyValue = "auto"
		else
			local color = type(value) == "number" and palette[value] or parseHex(value)
			if not color then return end
			Settings.SkyColor = color
			skyValue = type(value) == "number" and value or hexColor(color)
			skyInput.Text = hexColor(color)
		end
		for i, button in ipairs(skyButtons) do button.Text = value == i and "✓" or "" end
	end
	for i, color in ipairs(palette) do
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(42, 34)
		button.Position = UDim2.fromOffset(16 + ((i - 1) % 5) * 56, 48 + math.floor((i - 1) / 5) * 42)
		button.BackgroundColor3 = color
		button.BorderSizePixel = 0
		button.Text = ""
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 18
		button.ZIndex = 24
		button.Parent = skyPalette
		addCorner(button, UDim.new(0, 7))
		skyButtons[i] = button
		button.MouseButton1Click:Connect(function() setSkyColor(i) end)
	end
	local skyApply = accentApply:Clone()
	skyApply.Parent = skyPalette
	skyApply.MouseButton1Click:Connect(function()
		if parseHex(skyInput.Text) then setSkyColor(skyInput.Text) else Mod.notify("Небо", "Введите цвет в формате #RRGGBB", "info") end
	end)
	local skyAuto = accentApply:Clone()
	skyAuto.Position = UDim2.fromOffset(16, 177)
	skyAuto.Size = UDim2.fromOffset(274, 30)
	skyAuto.Text = "Автоматическая смена цветов"
	skyAuto.Parent = skyPalette
	skyAuto.MouseButton1Click:Connect(function() setSkyColor("auto") end)
	State.configControls["skyColor"] = { get = function() return skyValue end, set = setSkyColor }
	if Mode == "MM2" then
		skyPalette.Visible = false
		State.configControls["skyColor"] = nil
	end

	-- Общий выбор цвета: оттенок и насыщенность в круге, яркость отдельно.
	do
		local overlay = Instance.new("Frame")
		overlay.Name = "ColorPicker"
		overlay.Size = UDim2.fromScale(1, 1)
		overlay.BackgroundColor3 = Color3.new(0, 0, 0)
		overlay.BackgroundTransparency = 0.4
		overlay.Visible = false
		overlay.Active = true
		overlay.ZIndex = 100
		overlay.Parent = UI.ScreenGui
		local box = Instance.new("Frame")
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Position = UDim2.fromScale(0.5, 0.5)
		box.Size = UDim2.fromOffset(330, 420)
		box.BackgroundColor3 = THEME.CardBg
		box.BorderSizePixel = 0
		box.ZIndex = 101
		box.Parent = overlay
		addCorner(box, UDim.new(0, 12))
		addStroke(box, THEME.CardBorder, 1, 0.1)
		local title = Instance.new("TextLabel")
		title.Position = UDim2.fromOffset(15, 10)
		title.Size = UDim2.new(1, -30, 0, 30)
		title.BackgroundTransparency = 1
		title.Text = "Выбор цвета"
		title.TextColor3 = THEME.TextPrimary
		title.Font = Enum.Font.GothamBold
		title.TextSize = 15
		title.ZIndex = 102
		title.Parent = box
		local wheel = Instance.new("Frame")
		wheel.Position = UDim2.fromOffset(45, 45)
		wheel.Size = UDim2.fromOffset(240, 240)
		wheel.BackgroundTransparency = 1
		wheel.ZIndex = 102
		wheel.Parent = box
		local hue, saturation, brightness = 0, 1, 1
		local applyColor
		local preview = Instance.new("Frame")
		preview.Position = UDim2.fromOffset(20, 333)
		preview.Size = UDim2.fromOffset(55, 30)
		preview.BorderSizePixel = 0
		preview.ZIndex = 102
		preview.Parent = box
		addCorner(preview, UDim.new(0, 6))
		local valueText = Instance.new("TextLabel")
		valueText.Position = UDim2.fromOffset(85, 333)
		valueText.Size = UDim2.fromOffset(190, 30)
		valueText.BackgroundTransparency = 1
		valueText.TextColor3 = THEME.TextPrimary
		valueText.Font = Enum.Font.GothamMedium
		valueText.TextSize = 13
		valueText.TextXAlignment = Enum.TextXAlignment.Left
		valueText.ZIndex = 102
		valueText.Parent = box
		local function updatePreview()
			local color = Color3.fromHSV(hue, saturation, brightness)
			preview.BackgroundColor3 = color
			valueText.Text = hexColor(color) .. string.format("  •  Яркость %d%%", math.floor(brightness * 100 + 0.5))
		end
		-- Кольца мелких цветных сегментов образуют круг оттенков и насыщенности.
		for ring = 0, 10 do
			local count = ring == 0 and 1 or ring * 8
			for n = 0, count - 1 do
				local angle = n * 2 * math.pi / count
				local sat = ring / 10
				local h = (angle / (2 * math.pi)) % 1
				local dot = Instance.new("TextButton")
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromOffset(120 + math.cos(angle) * sat * 108, 120 + math.sin(angle) * sat * 108)
				dot.Size = UDim2.fromOffset(15, 15)
				dot.BackgroundColor3 = Color3.fromHSV(h, sat, 1)
				dot.BorderSizePixel = 0
				dot.Text = ""
				dot.ZIndex = 103
				dot.Parent = wheel
				addCorner(dot, UDim.new(1, 0))
				dot.MouseButton1Click:Connect(function() hue, saturation = h, sat; updatePreview() end)
			end
		end
		local track = Instance.new("TextButton")
		track.Position = UDim2.fromOffset(20, 298)
		track.Size = UDim2.fromOffset(290, 22)
		track.Text = ""
		track.BackgroundColor3 = Color3.new(1, 1, 1)
		track.BorderSizePixel = 0
		track.ZIndex = 102
		track.Parent = box
		addCorner(track, UDim.new(0, 6))
		local gradient = Instance.new("UIGradient")
		gradient.Color = ColorSequence.new(Color3.new(0, 0, 0), Color3.new(1, 1, 1))
		gradient.Parent = track
		local marker = Instance.new("Frame")
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Size = UDim2.fromOffset(4, 26)
		marker.Position = UDim2.fromScale(1, 0.5)
		marker.BackgroundColor3 = THEME.AccentBright
		marker.BorderSizePixel = 0
		marker.ZIndex = 104
		marker.Parent = track
		local dragging = false
		local function setBrightness(x)
			if track.AbsoluteSize.X <= 0 then return end
			brightness = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
			marker.Position = UDim2.fromScale(brightness, 0.5)
			updatePreview()
		end
		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; setBrightness(input.Position.X) end
		end)
		trackConn(S.UIS.InputChanged:Connect(function(input)
			if dragging and overlay.Visible and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then setBrightness(input.Position.X) end
		end))
		trackConn(S.UIS.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
		end))
		local function button(label, x, callback)
			local b = Instance.new("TextButton")
			b.Position = UDim2.fromOffset(x, 375)
			b.Size = UDim2.fromOffset(140, 30)
			b.BackgroundColor3 = THEME.PillBg
			b.BorderSizePixel = 0
			b.Text = label
			b.TextColor3 = THEME.TextPrimary
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 12
			b.ZIndex = 102
			b.Parent = box
			addCorner(b, UDim.new(0, 6))
			b.MouseButton1Click:Connect(callback)
		end
		button("Отмена", 20, function() overlay.Visible = false; dragging = false end)
		button("Применить", 170, function()
			if applyColor then applyColor(hexColor(Color3.fromHSV(hue, saturation, brightness))) end
			overlay.Visible = false
			dragging = false
		end)
		local function addOpenButton(parent, y, getColor, callback)
			local b = Instance.new("TextButton")
			b.Position = UDim2.fromOffset(16, y)
			b.Size = UDim2.fromOffset(274, 30)
			b.BackgroundColor3 = THEME.PillBg
			b.BorderSizePixel = 0
			b.Text = "Выбрать из круга цветов"
			b.TextColor3 = THEME.TextPrimary
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 12
			b.ZIndex = 24
			b.Parent = parent
			addCorner(b, UDim.new(0, 6))
			b.MouseButton1Click:Connect(function()
				hue, saturation, brightness = getColor():ToHSV()
				marker.Position = UDim2.fromScale(brightness, 0.5)
				applyColor = callback
				updatePreview()
				overlay.Visible = true
			end)
		end
		addOpenButton(paletteCard, 180, function() return THEME.Accent end, applyAccent)
		addOpenButton(skyPalette, 215, function() return Settings.SkyColor or THEME.Accent end, setSkyColor)
	end

	local shutCard = Instance.new("Frame")
	shutCard.Size = UDim2.fromOffset(CARD_WIDTH, 152)
	shutCard.BackgroundColor3 = THEME.CardBg
	shutCard.BorderSizePixel = 0
	shutCard.LayoutOrder = 1000000
	shutCard.ZIndex = 22
	shutCard.Parent = UI.Pages.Settings
	addCorner(shutCard, UDim.new(0, 11))
	addStroke(shutCard, THEME.CardBorder, 1, 0.08)

	local shLbl = Instance.new("TextLabel")
	shLbl.Size = UDim2.new(1, -32, 0, HEADER_HEIGHT)
	shLbl.Position = UDim2.new(0, 16, 0, 0)
	shLbl.BackgroundTransparency = 1
	shLbl.Text = "Завершение работы"
	shLbl.TextColor3 = THEME.TextPrimary
	shLbl.Font = Enum.Font.GothamMedium
	shLbl.TextSize = 15
	shLbl.TextXAlignment = Enum.TextXAlignment.Left
	shLbl.ZIndex = 24
	shLbl.Parent = shutCard

	local div2 = Instance.new("Frame")
	div2.Size = UDim2.new(1, 0, 0, 1)
	div2.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
	div2.BackgroundColor3 = THEME.CardDivider
	div2.BorderSizePixel = 0
	div2.ZIndex = 23
	div2.Parent = shutCard

	local shDesc = Instance.new("TextLabel")
	shDesc.Size = UDim2.new(1, -32, 0, 34)
	shDesc.Position = UDim2.new(0, 16, 0, 56)
	shDesc.BackgroundTransparency = 1
	shDesc.Text = "Выключает все функции, возвращает небо, предмет и курсор, полностью удаляет скрипт."
	shDesc.TextColor3 = THEME.TextMuted
	shDesc.Font = Enum.Font.Gotham
	shDesc.TextSize = 11
	shDesc.TextWrapped = true
	shDesc.TextXAlignment = Enum.TextXAlignment.Left
	shDesc.ZIndex = 24
	shDesc.Parent = shutCard

	local shBtn = Instance.new("TextButton")
	shBtn.Size = UDim2.new(1, -32, 0, 34)
	shBtn.Position = UDim2.new(0, 16, 1, -48)
	shBtn.BackgroundColor3 = THEME.Danger
	shBtn.Text = "Завершить работу"
	shBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	shBtn.Font = Enum.Font.GothamBold
	shBtn.TextSize = 13
	shBtn.AutoButtonColor = false
	shBtn.BorderSizePixel = 0
	shBtn.ZIndex = 24
	shBtn.Parent = shutCard
	addCorner(shBtn, UDim.new(0, 8))

	shBtn.MouseEnter:Connect(function()
		S.Tween:Create(shBtn, TweenInfo.new(0.14), { BackgroundColor3 = Color3.fromRGB(246, 86, 102) }):Play()
	end)
	shBtn.MouseLeave:Connect(function()
		S.Tween:Create(shBtn, TweenInfo.new(0.14), { BackgroundColor3 = THEME.Danger }):Play()
	end)
	shBtn.MouseButton1Click:Connect(function()
		Mod.setConfirmVisible(true)
	end)

	-- Карточка Логов
	local logCard = Instance.new("Frame")
	logCard.Size = UDim2.fromOffset(648, 360)
	logCard.BackgroundColor3 = THEME.CardBg
	logCard.BorderSizePixel = 0
	logCard.LayoutOrder = 1
	logCard.ZIndex = 22
	logCard.Parent = UI.Pages.Logs
	addCorner(logCard, UDim.new(0, 11))
	addStroke(logCard, THEME.CardBorder, 1, 0.08)

	local lTitle = Instance.new("TextLabel")
	lTitle.Size = UDim2.new(1, -120, 0, HEADER_HEIGHT)
	lTitle.Position = UDim2.new(0, 16, 0, 0)
	lTitle.BackgroundTransparency = 1
	lTitle.Text = "Логи событий"
	lTitle.TextColor3 = THEME.TextPrimary
	lTitle.Font = Enum.Font.GothamMedium
	lTitle.TextSize = 15
	lTitle.TextXAlignment = Enum.TextXAlignment.Left
	lTitle.ZIndex = 24
	lTitle.Parent = logCard

	local clearBtn = Instance.new("TextButton")
	clearBtn.Size = UDim2.fromOffset(78, 24)
	clearBtn.Position = UDim2.new(1, -92, 0, 10)
	clearBtn.BackgroundColor3 = THEME.PillBg
	clearBtn.Text = "Очистить"
	clearBtn.TextColor3 = THEME.TextSecondary
	clearBtn.Font = Enum.Font.GothamBold
	clearBtn.TextSize = 11
	clearBtn.AutoButtonColor = false
	clearBtn.BorderSizePixel = 0
	clearBtn.ZIndex = 24
	clearBtn.Parent = logCard
	addCorner(clearBtn, UDim.new(0, 6))
	clearBtn.MouseButton1Click:Connect(function()
		Mod.clearLogs()
		Mod.addLog("Система", "Журнал очищен", "info")
	end)

	local lDiv = Instance.new("Frame")
	lDiv.Size = UDim2.new(1, 0, 0, 1)
	lDiv.Position = UDim2.new(0, 0, 0, HEADER_HEIGHT)
	lDiv.BackgroundColor3 = THEME.CardDivider
	lDiv.BorderSizePixel = 0
	lDiv.ZIndex = 23
	lDiv.Parent = logCard

	local lScroll = Instance.new("ScrollingFrame")
	lScroll.Size = UDim2.new(1, -24, 1, -(HEADER_HEIGHT + 20))
	lScroll.Position = UDim2.new(0, 12, 0, HEADER_HEIGHT + 10)
	lScroll.BackgroundTransparency = 1
	lScroll.BorderSizePixel = 0
	lScroll.ScrollBarThickness = 3
	lScroll.ScrollBarImageColor3 = THEME.Accent
	lScroll.ScrollBarImageTransparency = 0.4
	lScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	lScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	lScroll.ZIndex = 24
	lScroll.Parent = logCard
	UI.LogsScroll = lScroll

	local lLayout = Instance.new("UIListLayout")
	lLayout.Padding = UDim.new(0, 5)
	lLayout.SortOrder = Enum.SortOrder.LayoutOrder
	lLayout.Parent = lScroll

	Mod.addLog("Roblavan HUB", "Меню успешно загружено (RightShift)", "info")
end

-- === ПОЛНАЯ ОЧИСТКА И ЗАВЕРШЕНИЕ РАБОТЫ ===
function Mod.shutdown()
	if State.isDestroyed then return end
	if UI.MenuMusic then UI.MenuMusic:Stop(); UI.MenuMusic:Destroy(); UI.MenuMusic = nil end
	if Mod.restoreCoinCollisions then Mod.restoreCoinCollisions() end
	if Mod.stopMM2Space then Mod.stopMM2Space() end
	if Mod.clearMM2Highlights then Mod.clearMM2Highlights() end
	Mod.clearHpTags()
	Mod.releaseCrystalFreeze()
	Mod.clearChineseHats()
	Mod.setFreecam(false)
	Mod.setFakePing(false)
	Mod.stopAutoTotem(true)
	Mod.stopPursuit()
	State.isDestroyed = true

	Settings.AttackEnabled = false
	Settings.WallCheck = false
	Settings.WaitAndJumpEnabled = false
	Settings.AutoEatEnabled = false
	Settings.AutoMaceEnabled = false
	Settings.AutoCrystalEnabled = false
	Settings.AIAttackEnabled = false
	Settings.MaceOneShot = false
	Settings.ShowTargetHP = false
	Settings.ShowTargetParticles = false
	Settings.AnimatedSkyEnabled = false
	Settings.WorldParticlesEnabled = false
	Settings.MenuVisible = false
	State.lockedTargetModel = nil
	table.clear(State.friends)

	Mod.stopKeybindListening()

	if State.isAutoEating or State.isHoldingRMB then
		State.isAutoEating = false
		Mod.releaseRMB()
		Mod.restorePreviousItem()
	end
	if State.isAttacking and type(mouse1release) == "function" then
		pcall(mouse1release)
	end

	if State.savedCamType ~= nil then
		local cam = workspace.CurrentCamera
		if cam then
			if State.savedCamCFrame then cam.CFrame = State.savedCamCFrame end
			cam.CameraType = State.savedCamType
		end
		State.savedCamCFrame = nil
		State.savedCamType = nil
	end

	pcall(function() S.Run:UnbindFromRenderStep("RoblavanCursorUnlock") end)

	for _, conn in ipairs(State.connections) do
		if conn and conn.Connected then
			pcall(function() conn:Disconnect() end)
		end
	end
	table.clear(State.connections)

	if State.savedMouseBehavior ~= nil then
		S.UIS.MouseBehavior = State.savedMouseBehavior
		S.UIS.MouseIconEnabled = State.savedMouseIconEnabled
		State.savedMouseBehavior = nil
		State.savedMouseIconEnabled = nil
	end

	Mod.clearParticles()
	Mod.clearWorldParticles()
	Mod.disableSky()

	if UI.MenuBlur and UI.MenuBlur.Parent then
		UI.MenuBlur:Destroy()
	end

	for snd in pairs(State.activeSounds) do
		if snd and snd.Parent then
			pcall(function() snd:Stop(); snd:Destroy() end)
		end
	end
	table.clear(State.activeSounds)

	if UI.ScreenGui and UI.ScreenGui.Parent then
		UI.ScreenGui:Destroy()
	end

	pcall(function()
		if script and script.Parent then script:Destroy() end
	end)
end

-- === ОТКРЫТИЕ / ЗАКРЫТИЕ МЕНЮ И ОТКРЕПЛЕНИЕ КУРСОРА ===
S.Run:BindToRenderStep("RoblavanCursorUnlock", Enum.RenderPriority.Last.Value, function()
	if State.isDestroyed then return end
	if Settings.MenuVisible then
		S.UIS.MouseBehavior = Enum.MouseBehavior.Default
		S.UIS.MouseIconEnabled = true
	end
	if State.pursuingTarget and State.pursuitModel and Settings.AttackEnabled
		and not State.isMacing and not State.isAutoTotem and not State.isAutoEating
		and not Settings.FreecamEnabled and not Settings.FakePingEnabled then
		Mod.setPursuitSprint(true)
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local target = State.pursuitModel:FindFirstChild("HumanoidRootPart") or State.pursuitModel:FindFirstChild("Head")
		if root and hum and hum.Health > 0 and target and target:IsA("BasePart") then
			local offset = target.Position - root.Position
			local horizontal = Vector3.new(offset.X, 0, offset.Z)
			if horizontal.Magnitude > 0.1 then
				hum:Move(horizontal.Unit, false)
				local now = os.clock()
				if not State.pursuitProgressPosition then
					State.pursuitProgressPosition = root.Position
					State.pursuitProgressTime = now
				elseif now - State.pursuitProgressTime >= 0.8 then
					local moved = root.Position - State.pursuitProgressPosition
					local distance = Vector3.new(moved.X, 0, moved.Z).Magnitude
					State.pursuitProgressPosition = root.Position
					State.pursuitProgressTime = now
					if distance < 1 and hum.FloorMaterial ~= Enum.Material.Air and now - (State.lastObstacleJump or 0) >= 1.2 and not State.isAttacking then
						State.lastObstacleJump = now
						Mod.jumpForPursuit()
					end
				end
			end
		end
	end
end)

function Mod.setMenuVisible(visible, playOpenSound)
	if State.isDestroyed then return end
	Settings.MenuVisible = visible

	if visible then
		if UI.MenuMusic and not UI.MenuMusic.IsPlaying then UI.MenuMusic:Play() end
		if State.savedMouseBehavior == nil then
			State.savedMouseBehavior = S.UIS.MouseBehavior
			State.savedMouseIconEnabled = S.UIS.MouseIconEnabled
		end

		S.UIS.MouseBehavior = Enum.MouseBehavior.Default
		S.UIS.MouseIconEnabled = true
		UI.ModalUnlocker.Visible = true
		UI.MenuLayer.Visible = true

		UI.WorkspaceScale.Scale = 0.94
		UI.DockScale.Scale = 0.88
		UI.BottomDock.Position = UDim2.new(0.5, 0, 1, 20)

		if playOpenSound then
			Mod.playSound(Settings.Sounds.MenuOpen)
		end

		S.Tween:Create(UI.Backdrop, TweenInfo.new(0.24), { BackgroundTransparency = 0.14 }):Play()
		S.Tween:Create(UI.MenuBlur, TweenInfo.new(0.28), { Size = 14 }):Play()
		S.Tween:Create(UI.WorkspaceScale, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		S.Tween:Create(UI.DockScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		S.Tween:Create(UI.BottomDock, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 1, -22) }):Play()
	else
		if UI.MenuMusic then UI.MenuMusic:Pause() end
		Mod.stopKeybindListening()
		if UI.ConfirmOverlay.Visible then UI.ConfirmOverlay.Visible = false end
		UI.ModalUnlocker.Visible = false

		if State.savedMouseBehavior ~= nil then
			if Mode == "MM2" then
				S.UIS.MouseBehavior = Enum.MouseBehavior.Default
				S.UIS.MouseIconEnabled = true
			else
				S.UIS.MouseBehavior = State.savedMouseBehavior
				S.UIS.MouseIconEnabled = State.savedMouseIconEnabled
			end
			State.savedMouseBehavior = nil
			State.savedMouseIconEnabled = nil
		end

		S.Tween:Create(UI.MenuBlur, TweenInfo.new(0.18), { Size = 0 }):Play()
		S.Tween:Create(UI.WorkspaceScale, TweenInfo.new(0.16), { Scale = 0.95 }):Play()
		S.Tween:Create(UI.BottomDock, TweenInfo.new(0.18), { Position = UDim2.new(0.5, 0, 1, 30) }):Play()
		local fade = S.Tween:Create(UI.Backdrop, TweenInfo.new(0.18), { BackgroundTransparency = 1 })
		fade:Play()
		local conn
		conn = fade.Completed:Connect(function()
			conn:Disconnect()
			if not Settings.MenuVisible and UI.MenuLayer.Parent then
				UI.MenuLayer.Visible = false
			end
		end)
	end
end

-- Перевод текстов интерфейса. Исходные строки остаются русскими для обратного переключения.
do
	local translations = {
		["Атака"] = "Attack", ["Авто булава"] = "Auto Mace", ["Авто кристаллы"] = "Auto Crystals",
		["Ждать и прыгнуть"] = "Wait and Jump", ["Авто поедание"] = "Auto Eat", ["Авто тотем"] = "Auto Totem",
		["Бета · ИИ атака"] = "Beta · AI Attack", ["Элитра свап"] = "Elytra Swap",
		["Поменять элитру / нагрудник"] = "Swap elytra / chestplate", ["Фейерверк"] = "Firework",
		["Дистанция"] = "Distance", ["Дистанция запуска"] = "Trigger distance", ["Дистанция удара"] = "Strike distance",
		["Скорость преследования"] = "Pursuit speed", ["Ожидание цели"] = "Target wait", ["Ван шот"] = "One shot",
		["Высота телепорта"] = "Teleport height", ["Ожидание прыжка"] = "Jump delay", ["Порог HP"] = "HP threshold",
		["Время в руках"] = "Hold duration", ["Перезарядка"] = "Cooldown", ["Дистанция установки"] = "Placement distance",
		["Отойти для установки"] = "Replacement distance", ["Где лежит ваша еда в слоте?"] = "Food slot",
		["Не пытаться наводиться через стены"] = "Do not aim through walls", ["Китайская шляпа"] = "Conical hat",
		["Частицы"] = "Particles", ["Размер частиц"] = "Particle size", ["Анимированное небо"] = "Animated sky",
		["Скорость неба"] = "Sky speed", ["Частицы в мире"] = "World particles", ["Количество"] = "Count",
		["Размер"] = "Size", ["Скорость"] = "Speed", ["Звёзды"] = "Stars", ["Кружки"] = "Circles",
		["Кольца"] = "Rings", ["Ромбы"] = "Diamonds", ["Искры"] = "Sparks", ["Сердечки"] = "Hearts", ["Снежинки"] = "Snowflakes",
		["Частицы курсора в меню"] = "Menu cursor particles", ["Фон меню"] = "Menu background", ["Точки"] = "Dots", ["Снег"] = "Snow", ["Космос"] = "Space",
		["Основной цвет"] = "Accent color", ["Цвет анимированного неба"] = "Animated sky color", ["Применить"] = "Apply",
		["Выбрать из круга цветов"] = "Choose from color wheel", ["Выбор цвета"] = "Choose color", ["Автоматическая смена цветов"] = "Automatic colors",
		["Громкость звуков"] = "Sound volume", ["Завершение работы"] = "Shutdown", ["Завершить работу"] = "Shut down",
		["Вы точно хотите выйти?"] = "Are you sure you want to exit?", ["Отмена"] = "Cancel", ["Да"] = "Yes", ["Нет"] = "No",
		["Логи событий"] = "Event log", ["Очистить"] = "Clear", ["Конфиги"] = "Configs", ["Сохранить"] = "Save", ["Загрузить"] = "Load", ["Обновить"] = "Refresh",
		["Мардер"] = "Murderer", ["Мирный"] = "Innocent", ["Шериф"] = "Sheriff", ["Комбат"] = "Combat", ["Визуалы"] = "Visuals", ["Плагины"] = "Plugins", ["Логи"] = "Logs", ["Настройки"] = "Settings",
		["Знать всех"] = "Reveal players", ["Убить всех"] = "Kill all", ["Убить мардера"] = "Kill murderer",
		["Подобрать пистолет"] = "Pick up gun", ["Авто фарм монет"] = "Auto coin farm", ["Скорость перемещения"] = "Movement speed", ["Отправить игрока в космос"] = "Launch player",
		["Горячие клавиши"] = "Keybinds", ["Нет назначенных клавиш"] = "No keybinds assigned", ["Нет цели"] = "No target",
		["Список друзей пуст"] = "Friends list is empty", ["Функция активирована"] = "Feature enabled", ["Функция выключена"] = "Feature disabled",
		["Включено"] = "Enabled", ["Выключено"] = "Disabled", ["Сначала включите функцию"] = "Enable the feature first",
		["Открыть / закрыть меню: RightShift"] = "Open / close menu: RightShift", ["Roblavan HUB • Система"] = "Roblavan HUB • System",
		["Одновременно выбран только один эффект."] = "Only one background can be selected.",
		["Выключает все функции, возвращает небо, предмет и курсор, полностью удаляет скрипт."] = "Disables all features, restores the sky, item and cursor, and removes the script.",
		["Все функции будут отключены, эффекты и небо восстановлены, а скрипт полностью удалит себя."] = "All features will be disabled, effects and sky restored, and the script removed.",
		["По бинду берёт Ender Pearl, нажимает ПКМ и сразу возвращает прежний предмет."] = "Equips Ender Pearl, uses right click and restores the previous item.",
		["Показывает здоровье над другими игроками; видно только вам."] = "Shows other players' health above them, visible only to you.",
		["Координаты, профиль, FPS, пинг, TPS и назначенные клавиши."] = "Coordinates, profile, FPS, ping, TPS and assigned keys.",
		["Перетаскиваемый виджет с аватаркой, никнеймом, полосой здоровья и процентами цели."] = "Draggable target widget with avatar, name and health.",
		["Быстро наводится на зафиксированную цель, кликает ЛКМ и возвращает камеру. Друзья из Click Friend не трогаются."] = "Quickly aims at the locked target, left-clicks, and restores the camera. Click Friend players are excluded.",
		["Обычный режим: Wind Charge вниз -> Breach Mace. Ван шот: ты телепортируешься на X/Z координаты цели (высота остаётся твоя + высота телепорта), падаешь и бьёшь Breach Mace. После приземления координаты снова обычные."] = "Normal: use Wind Charge downward, then Breach Mace. One shot: teleport above the target and strike while falling.",
		["Ставит атаку на паузу во время прыжка и бьёт в момент приземления."] = "Pauses the attack during a jump and strikes near landing.",
		["Нужны Obsidian и End Crystal. Ставит их перед вами без цели атаки."] = "Requires Obsidian and End Crystal. Places them ahead without an attack target.",
		["Ищет Totem of Undying в Backpack и персонаже; затем возвращает предыдущий предмет."] = "Finds Totem of Undying in the Backpack or character, then restores the previous item.",
		["Первый обмен выбирает элитру, затем предметы чередуются; фактическая броня зависит от игры."] = "The first swap selects elytra, then items alternate; actual armor state depends on the game.",
		["Правила: при высоком HP цели и наличии ресурсов — булава или кристалл, иначе критический удар. Прежние функции восстановятся при отключении."] = "Uses rules based on target health and available resources to choose a mace, crystal, or critical hit. Previous features are restored when disabled.",
		["Координаты, профиль, пинг и серверный TPS (если доступен)."] = "Coordinates, profile, ping, and server TPS when available.",
		["Шляпы для вас и игроков из Click Friend. Видны только на вашем клиенте."] = "Hats for you and Click Friend players. Visible only to you.",
		["Отдельные светящиеся частицы следуют за курсором, пока меню открыто."] = "Glowing particles follow the cursor while the menu is open.",
		["Звёзды, кружки и другие фигуры летают в воздухе вокруг вас. Отметьте одну или несколько форм:"] = "Stars, circles, and other shapes float around you. Select one or more shapes:",
		["Локально закрепляет персонажа, камера остаётся под управлением. Это не изменение сетевого пинга."] = "Locally freezes the character while leaving the camera controllable. This does not change network ping.",
		["Закройте меню: мышь — обзор, WASD — движение, Q/E — вниз/вверх, Shift — быстрее."] = "Close the menu: mouse to look, WASD to move, Q/E for down/up, Shift for faster movement.",
		["Назначьте клавишу, наведите камеру или мышь на игрока и нажмите её — игрок станет другом. Повторное нажатие на него убирает из друзей. Друзья исключены из атаки, булавы, HP-виджета и частиц."] = "Assign a key and aim at a player to add or remove them. Friends are excluded from attacks and target effects.",
		["Подсветка сквозь стены: Knife — красный, Gun — синий, остальные — зелёный. Видны только предметы, доступные клиенту."] = "Highlights through walls: Knife red, Gun blue, others green. Only client-visible items can be detected.",
		["Нажмите бинд: игроки временно перемещаются к вам без кликов мыши."] = "Press the keybind to temporarily move players near you without mouse clicks.",
		["Ищет GunDrop в Workspace: сначала пытается переместить его к вам, затем при необходимости телепортируется к нему и обратно."] = "Finds GunDrop in Workspace, tries to move it to you, then teleports to it and back if needed.",
		["Ищет Coin_Server: сначала перемещает монету к вам, затем плавно перемещается к ней."] = "Finds Coin_Server, first moving the coin to you, then moving smoothly towards it.",
		["Выберите игрока: вращение и телепортация к нему до отключения. После отключения — возврат."] = "Select a player to spin and teleport to them until disabled, then return.",
		["По бинду удерживает игрока с Knife перед вами во время кликов и ещё секунду."] = "On keypress, holds the player with Knife in front of you during clicks and for one more second.",
		["Нажмите клавишу (Esc — сброс)"] = "Press a key (Esc to clear)", ["Горячая клавиша сброшена"] = "Keybind cleared"
	}
	local language = "en"
	local originals = setmetatable({}, { __mode = "k" })
	local writing = false
	local function translate(text)
		if language ~= "en" then return text end
		if translations[text] then return translations[text] end
		local prefix, suffix = text:match("^(.-)(%s+%[.-%])$")
		if prefix and translations[prefix] then return translations[prefix] .. suffix end
		return text
	end
	Mod.translateText = translate
	local function watch(obj)
		if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
		if originals[obj] then return end
		originals[obj] = { text = obj.Text, placeholder = obj:IsA("TextBox") and obj.PlaceholderText or nil }
		if not obj:IsA("TextBox") then
			trackConn(obj:GetPropertyChangedSignal("Text"):Connect(function()
				if writing or not obj.Parent then return end
				local text = obj.Text
				if text ~= translate(originals[obj].text) then originals[obj].text = text end
				writing = true; obj.Text = translate(originals[obj].text); writing = false
			end))
		end
		writing = true
		if not obj:IsA("TextBox") then obj.Text = translate(originals[obj].text) end
		writing = false
	end
	for _, obj in ipairs(UI.ScreenGui:GetDescendants()) do watch(obj) end
	trackConn(UI.ScreenGui.DescendantAdded:Connect(watch))
	local card = Instance.new("Frame")
	card.Size = UDim2.fromOffset(316, 105)
	card.BackgroundColor3 = THEME.CardBg
	card.BorderSizePixel = 0
	card.LayoutOrder = 6
	card.ZIndex = 22
	card.Parent = UI.Pages.Settings
	addCorner(card, UDim.new(0, 11)); addStroke(card, THEME.CardBorder, 1, 0.08)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -32, 0, 32); title.Position = UDim2.fromOffset(16, 6)
	title.BackgroundTransparency = 1; title.Text = "Language / Язык"; title.TextColor3 = THEME.TextPrimary
	title.Font = Enum.Font.GothamMedium; title.TextSize = 15; title.TextXAlignment = Enum.TextXAlignment.Left; title.ZIndex = 24; title.Parent = card
	local buttons = {}
	local function setLanguage(value)
		if value ~= "en" and value ~= "ru" then return end
		language = value
		State.language = value
		for obj, original in pairs(originals) do
			if obj.Parent and not obj:IsA("TextBox") then writing = true; obj.Text = translate(original.text); writing = false end
		end
		for code, button in pairs(buttons) do button.BackgroundColor3 = code == value and THEME.AccentSoft or THEME.PillBg end
	end
	for i, entry in ipairs({ { "en", "English" }, { "ru", "Русский" } }) do
		local b = Instance.new("TextButton")
		b.Position = UDim2.fromOffset(16 + (i - 1) * 142, 48); b.Size = UDim2.fromOffset(132, 34)
		b.BackgroundColor3 = THEME.PillBg; b.BorderSizePixel = 0; b.Text = entry[2]; b.TextColor3 = THEME.TextPrimary
		b.Font = Enum.Font.GothamMedium; b.TextSize = 12; b.ZIndex = 24; b.Parent = card; addCorner(b, UDim.new(0, 6))
		buttons[entry[1]] = b
		b.MouseButton1Click:Connect(function() setLanguage(entry[1]) end)
	end
	State.configControls["language"] = { get = function() return language end, set = setLanguage }
	setLanguage("en")
end

-- Консоль команд Kit PVP FFA.
if Mode == "Kit" then
	local console = Instance.new("Frame")
	console.Name = "CommandConsole"
	console.Size = UDim2.fromOffset(370, 235)
	console.Position = UDim2.new(0.5, -185, 0.5, -117)
	console.BackgroundColor3 = THEME.CardBg
	console.BorderSizePixel = 0
	console.Visible = false
	console.Active = true
	console.ZIndex = 70
	console.Parent = UI.ScreenGui
	addCorner(console, UDim.new(0, 10)); addStroke(console, THEME.CardBorder, 1, 0.1)
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 32); title.Position = UDim2.fromOffset(10, 0)
	title.BackgroundTransparency = 1; title.Text = "Roblavan HUB • Console"; title.TextColor3 = THEME.TextPrimary
	title.Font = Enum.Font.GothamBold; title.TextSize = 13; title.TextXAlignment = Enum.TextXAlignment.Left; title.ZIndex = 71; title.Active = true; title.Parent = console
	Mod.makeDraggable(title, console)
	local output = Instance.new("TextLabel")
	output.Size = UDim2.new(1, -20, 1, -78); output.Position = UDim2.fromOffset(10, 32)
	output.BackgroundColor3 = THEME.BackdropBg; output.BackgroundTransparency = 0.2
	output.TextColor3 = THEME.TextSecondary; output.Font = Enum.Font.Code; output.TextSize = 12
	output.TextWrapped = true; output.TextXAlignment = Enum.TextXAlignment.Left; output.TextYAlignment = Enum.TextYAlignment.Top
	output.Text = ".to <player>  |  .cfg help  |  .fly"; output.ZIndex = 71; output.Parent = console; addCorner(output, UDim.new(0, 6))
	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -20, 0, 32); input.Position = UDim2.new(0, 10, 1, -38)
	input.BackgroundColor3 = THEME.PillBg; input.TextColor3 = THEME.TextPrimary; input.PlaceholderText = ".to player"
	input.Text = ""; input.ClearTextOnFocus = false; input.Font = Enum.Font.Code; input.TextSize = 13; input.ZIndex = 71; input.Parent = console
	addCorner(input, UDim.new(0, 6))
	local candidates = Instance.new("TextLabel")
	candidates.AnchorPoint = Vector2.new(0, 1); candidates.Position = UDim2.new(0, 10, 1, -40); candidates.Size = UDim2.new(1, -20, 0, 22)
	candidates.BackgroundColor3 = THEME.PillBg; candidates.TextColor3 = THEME.AccentBright; candidates.Font = Enum.Font.Code
	candidates.TextSize = 11; candidates.TextXAlignment = Enum.TextXAlignment.Left; candidates.TextTruncate = Enum.TextTruncate.AtEnd
	candidates.Visible = false; candidates.ZIndex = 72; candidates.Parent = console; addCorner(candidates, UDim.new(0, 5))
	local matches = {}
	local function findPlayers(query)
		local result = {}
		query = string.lower(query or "")
		if query == "" then return result end
		for _, player in ipairs(S.Players:GetPlayers()) do
			if player ~= LocalPlayer and (string.find(string.lower(player.Name), query, 1, true) or string.find(string.lower(player.DisplayName), query, 1, true)) then table.insert(result, player) end
		end
		table.sort(result, function(a, b) return a.Name < b.Name end)
		return result
	end
	input:GetPropertyChangedSignal("Text"):Connect(function()
		local query = input.Text:match("^%.to%s+([^%s]*)$")
		matches = query and findPlayers(query) or {}
		local names = {}
		for i = 1, math.min(#matches, 4) do table.insert(names, matches[i].Name) end
		candidates.Text = #names > 0 and ("Tab: " .. table.concat(names, ", ")) or ""
		candidates.Visible = #names > 0
	end)
	trackConn(S.UIS.InputBegan:Connect(function(event)
		if console.Visible and S.UIS:GetFocusedTextBox() == input and event.KeyCode == Enum.KeyCode.Tab and matches[1] then
			input.Text = ".to " .. matches[1].Name
			input.CursorPosition = #input.Text + 1
		end
	end))
	input.FocusLost:Connect(function(enter)
		if not enter then return end
		local command = input.Text
		input.Text = ""
		local name = command:match("^%.to%s+(.+)%s*$")
		if name then
			local found = findPlayers(name)
			if #found ~= 1 then output.Text = #found == 0 and "Player not found." or "Several players match; enter more of the name."
			else
				local char, target = LocalPlayer.Character, found[1].Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
				if root and targetRoot then root.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3); output.Text = "Teleported to " .. found[1].Name
				else output.Text = "Character is unavailable." end
			end
			return
		end
		if command:match("^%.cfg%s+help%s*$") then output.Text = ".cfg load <name> — load\n.cfg save <name> — save\n.cfg delete <name> — delete"; return end
		local action, config = command:match("^%.cfg%s+(%a+)%s+(%S+)%s*$")
		if action then
			local fn = action == "save" and Mod.saveConfig or (action == "load" and Mod.loadConfig or (action == "delete" and Mod.deleteConfig or nil))
			if fn then local ok, message = fn(config); output.Text = tostring(message or (ok and "Done" or "Failed")) else output.Text = "Unknown config command. Use .cfg help" end
		elseif command == ".fly" then output.Text = "Fly is not implemented yet."
		else output.Text = "Unknown command. Use .to <player>, .cfg help or .fly" end
	end)
	local card = Mod.createFeatureCard(UI.Pages.Plugins, "console", "Консоль", false, 3, function(en) console.Visible = en end)
	if Mod.applySnowCap then Mod.applySnowCap(card.Card) end
	card.AddNote(".to <player>, .cfg help, .cfg load/save/delete <name>. Tab completes player names.")
end

UI.ScreenGui.Destroying:Connect(function() Mod.shutdown() end)
Mod.setMenuVisible(true, true)

-- === ОБРАБОТКА ВВОДА И ОСНОВНЫЕ ЦИКЛЫ ===
trackConn(S.UIS.InputChanged:Connect(function(inp)
	if State.isDestroyed then return end
	if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
		if State.activeSlider and State.sliderUpdaters[State.activeSlider] then
			State.sliderUpdaters[State.activeSlider](inp.Position.X)
		elseif State.draggingFrame then
			local d = inp.Position - State.dragStart
			local p = State.dragStartPos
			State.draggingFrame.Position = UDim2.new(p.X.Scale, p.X.Offset + d.X, p.Y.Scale, p.Y.Offset + d.Y)
		end
	end
end))

trackConn(S.UIS.InputEnded:Connect(function(inp)
	if State.isDestroyed then return end
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		State.activeSlider = nil
		State.draggingFrame = nil
	end
end))

trackConn(S.UIS.InputBegan:Connect(function(inp, gameProcessed)
	if State.isDestroyed then return end

	if UI.ConfirmOverlay.Visible then
		if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Escape then
			Mod.setConfirmVisible(false)
		end
		return
	end

	if State.listeningFeature then
		local bind = inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode
			or (inp.UserInputType == Enum.UserInputType.MouseButton3 and inp.UserInputType or nil)
		if not bind or bind == Enum.KeyCode.Unknown then return end
		local target = State.listeningFeature

		if inp.KeyCode == Enum.KeyCode.Escape or inp.KeyCode == Enum.KeyCode.Backspace or inp.KeyCode == Enum.KeyCode.Delete then
			State.listeningFeature = nil
			target.SetKeybind(nil)
			Mod.notify(target.Title, "Горячая клавиша сброшена", "info")
			Mod.addLog("Бинд", target.Title .. " -> сброшен", "info")
			return
		end

		if inp.KeyCode == Enum.KeyCode.RightShift then
			Mod.stopKeybindListening()
			Mod.notify(target.Title, "RightShift занят для открытия меню", "info")
			return
		end

		for _, other in pairs(State.featureRegistry) do
			if other ~= target and other.GetKeybind() == bind then
				other.SetKeybind(nil)
			end
		end

		State.listeningFeature = nil
		target.SetKeybind(bind)
		local keyLabel = formatKeyName(bind)
		Mod.notify(target.Title, "Назначена клавиша: " .. keyLabel, "info")
		Mod.addLog("Бинд", target.Title .. " -> [" .. keyLabel .. "]", "info")
		return
	end

	if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.RightShift then
		if not S.UIS:GetFocusedTextBox() then
			Mod.setMenuVisible(not Settings.MenuVisible, not Settings.MenuVisible)
		end
		return
	end
	if gameProcessed or S.UIS:GetFocusedTextBox() then return end
	local bind = inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode
		or (inp.UserInputType == Enum.UserInputType.MouseButton3 and inp.UserInputType or nil)
	if not bind or bind == Enum.KeyCode.Unknown then return end

	local slot = KEYCODE_TO_SLOT[inp.KeyCode]
	if slot ~= nil and not State.isAutoEating and not State.isSwitchingSlot then
		State.lastManualSlot = slot
	end

	for _, feat in pairs(State.featureRegistry) do
		if feat.GetKeybind() == bind then
			if feat.OnPress then
				feat.OnPress()
			else
				feat.Toggle(true)
			end
			break
		end
	end
end))

trackConn(S.Run.RenderStepped:Connect(function(dt)
	if State.isDestroyed then return end
	State.fpsFrames = (State.fpsFrames or 0) + 1
	State.fpsElapsed = (State.fpsElapsed or 0) + dt
	if State.fpsElapsed >= 0.5 then
		State.hudFps = math.floor(State.fpsFrames / State.fpsElapsed + 0.5)
		State.fpsFrames, State.fpsElapsed = 0, 0
	end
	if State.maceAimModel and not Settings.FreecamEnabled then
		local cam = workspace.CurrentCamera
		local target = Mod.validateTarget(State.maceAimModel, math.huge)
		if cam and target and Settings.AttackEnabled and Settings.AutoMaceEnabled and not State.isAutoTotem then
			local char = LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local pos = root and State.maceCameraOffset and (root.Position + State.maceCameraOffset) or cam.CFrame.Position
			if (target.Part.Position - pos).Magnitude > 0.01 then
				cam.CFrame = CFrame.lookAt(pos, target.Part.Position)
			end
		end
	end
	if State.skyActive then
		Mod.updateSky(dt)
	end

	Mod.updateWorldParticles(dt)

	if not UI.MenuLayer.Visible then return end
	State.fxTime += dt
	local t = State.fxTime

	if UI.DockAvatarGrad then
		UI.DockAvatarGrad.Rotation = (t * 50) % 360
	end
	if Settings.MenuCursorParticlesEnabled then
		local mouse = S.UIS:GetMouseLocation()
		for i, particle in ipairs(State.menuCursorParticles) do
			local angle = particle.phase + t * (i % 2 == 0 and 1.3 or -1.1)
			local radius = 12 + (i % 4) * 7
			local target = mouse + Vector2.new(math.cos(angle), math.sin(angle)) * radius
			particle.position = particle.position and particle.position:Lerp(target, 1 - math.exp(-dt * (4 + i * 0.4))) or target
			particle.obj.Position = UDim2.fromOffset(particle.position.X, particle.position.Y)
		end
	end
	if State.menuBackgroundMode == "snow" then
		for _, flake in ipairs(State.menuWeather) do
			flake.y += flake.speed * dt
			flake.x += math.sin(t * 1.3 + flake.phase) * dt * 0.008
			if flake.y > 1.02 then flake.y = -0.02; flake.x = math.random() end
			flake.obj.Position = UDim2.fromScale(flake.x, flake.y)
		end
	end
	if State.menuBackgroundMode == "space" then
		for _, star in ipairs(State.spaceStars) do
			star.obj.BackgroundTransparency = 0.15 + (math.sin(t * 2 + star.phase) * 0.5 + 0.5) * 0.65
		end
	end

	for _, orb in ipairs(State.animatedOrbs) do
		local x = orb.baseX + math.sin(t * orb.speedX + orb.phase) * 0.08
		local y = orb.baseY + math.cos(t * orb.speedY + orb.phase) * 0.06
		local sz = math.floor(orb.baseSize * (1 + math.sin(t * 0.75 + orb.phase) * 0.08))
		orb.obj.Position = UDim2.fromScale(x, y)
		orb.obj.Size = UDim2.fromOffset(sz, sz)
	end

	for _, sp in ipairs(State.animatedSparks) do
		sp.y += sp.vy * dt * (State.menuBackgroundMode == "space" and 0.35 or 1)
		sp.x += (sp.vx + math.sin(t * 1.4 + sp.phase) * 0.006) * dt
		if sp.y < -0.04 then
			sp.y = 1.04
			sp.x = math.random()
		end
		if sp.x < -0.04 then
			sp.x = 1.04
		elseif sp.x > 1.04 then
			sp.x = -0.04
		end
		sp.obj.Position = UDim2.fromScale(sp.x, sp.y)
		sp.obj.BackgroundTransparency = math.clamp(sp.baseTrans + math.sin(t * (State.menuBackgroundMode == "space" and 4 or 2.4) + sp.phase) * 0.2, 0.2, 0.94)
	end
end))

trackConn(S.Run.Heartbeat:Connect(function()
	if State.isDestroyed then return end
	if Mode == "MM2" and Settings.MM2RevealEnabled and os.clock() - (State.mm2LastCheck or 0) >= 1 then
		State.mm2LastCheck = os.clock()
		Mod.updateMM2Highlights()
	end

	Mod.updateAutoTotem()
	Mod.updateAutoEat()
	if Settings.HpTagsEnabled and os.clock() - (State.lastHpTagsUpdate or 0) >= 0.15 then
		State.lastHpTagsUpdate = os.clock()
		Mod.updateHpTags()
	end
	if Settings.ChineseHatEnabled and os.clock() - (State.lastHatUpdate or 0) >= 0.5 then
		State.lastHatUpdate = os.clock()
		Mod.updateChineseHats()
	end
	if Settings.InfoHudEnabled and os.clock() - (State.lastHudUpdate or 0) >= 0.5 then
		State.lastHudUpdate = os.clock()
		Mod.updateInfoHud()
	end

	local activeTarget = nil
	if Settings.AttackEnabled then
		if State.isMacing and State.lockedTargetModel then
			activeTarget = Mod.validateTarget(State.lockedTargetModel, Settings.Distance + Settings.MaxMaceOneShotHeight + 50)
		else
			activeTarget = Mod.getLockedOrNearestTarget(Settings.Distance)
		end
	else
		State.lockedTargetModel = nil
	end

	local isVisible = activeTarget and Mod.hasLineOfSight(activeTarget) or false

	if activeTarget and State.lastLoggedTarget ~= activeTarget.Model then
		State.lastLoggedTarget = activeTarget.Model
		Mod.addLog("Атака", "Захвачена цель: " .. activeTarget.Name, "combat")
	elseif not activeTarget then
		State.lastLoggedTarget = nil
	end

	local hudTarget = activeTarget
	if not hudTarget and Settings.AttackEnabled and State.lockedTargetModel then
		hudTarget = Mod.validateTarget(State.lockedTargetModel, math.huge)
	end
	Mod.updateTargetHud(hudTarget, hudTarget and Mod.hasLineOfSight(hudTarget) or false)
	Mod.updateParticles(activeTarget)

	if State.isAttacking or State.isMacing or State.isAutoEating or State.isHoldingRMB or State.isAutoTotem or State.isClickPearl or State.isElytraAction or Settings.FreecamEnabled or Settings.FakePingEnabled then return end
	if Settings.AIAttackEnabled then
		Settings.AutoMaceEnabled = false
		Settings.AutoCrystalEnabled = false
		Settings.WaitAndJumpEnabled = true
		if not activeTarget or (Settings.WallCheck and not isVisible) then return end
		local hpRatio = activeTarget.Humanoid.Health / math.max(activeTarget.Humanoid.MaxHealth, 1)
		local mace = Mod.findToolByName("Breach Mace")
		local wind = Mod.findToolByName("Wind Charge")
		local obsidian = Mod.findToolByName("Obsidian")
		local crystal = Mod.findToolByName("End Crystal")
		local canMace = mace and (Settings.MaceOneShot or wind)
		local char = LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		local sword = Mod.findToolByName("Netherite Sword")
		local canCrystal = obsidian and crystal and workspace:FindFirstChild("EndCrystals") and root
		local crystalNearTarget = false
		if canCrystal and myHum and myHum.Health > myHum.MaxHealth * 0.65 and workspace.CurrentCamera then
			local look = workspace.CurrentCamera.CFrame.LookVector
			local forward = Vector3.new(look.X, 0, look.Z)
			if forward.Magnitude > 0.1 then
				local place = root.Position + forward.Unit * Settings.CrystalPlaceDistance
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { char, activeTarget.Model }
				local ground = workspace:Raycast(place + Vector3.new(0, 3, 0), Vector3.new(0, -20, 0), params)
				crystalNearTarget = ground ~= nil and (ground.Position - activeTarget.Part.Position).Magnitude <= 7
					and (ground.Position - root.Position).Magnitude >= 7
			end
		end
		local targetHum = activeTarget.Humanoid
		local recentHealth = State.aiHealthSample
		if not recentHealth or recentHealth.model ~= activeTarget.Model then
			State.aiHealthSample = { model = activeTarget.Model, health = targetHum.Health, time = os.clock(), unchanged = 0 }
		elseif os.clock() - recentHealth.time >= 1 then
			if targetHum.Health >= recentHealth.health then recentHealth.unchanged += 1 else recentHealth.unchanged = 0 end
			recentHealth.health, recentHealth.time = targetHum.Health, os.clock()
		end
		local mode = sword and "critical" or "wait"
		local stuckHealth = State.aiHealthSample and State.aiHealthSample.unchanged >= 3
		if (hpRatio > 0.5 or stuckHealth) and canMace and activeTarget.Distance <= math.min(Settings.MaceDistance, Settings.Distance) and os.clock() - State.lastMaceTime >= Settings.MaceCooldown then
			mode = "mace"
		elseif hpRatio > 0.5 and canCrystal and crystalNearTarget and os.clock() - State.lastCrystalTime >= math.max(Settings.CrystalCooldown, 2) then
			mode = "crystal"
		elseif not sword and canMace and activeTarget.Distance <= math.min(Settings.MaceDistance, Settings.Distance) and os.clock() - State.lastMaceTime >= Settings.MaceCooldown then
			mode = "mace"
		end
		if State.aiMode ~= mode then
			State.aiMode = mode
			Mod.addLog("ИИ атака", "Режим: " .. mode, "info")
		end
		if mode == "mace" then
			Settings.AutoMaceEnabled = true
			State.isAttacking, State.isMacing = true, true
			task.spawn(Mod.performAutoMace, activeTarget)
		elseif mode == "crystal" then
			Settings.AutoCrystalEnabled = true
			State.isAttacking, State.isCrystalling = true, true
			task.spawn(Mod.performAutoCrystal)
		elseif mode == "critical" and os.clock() - State.lastAttackTime >= Settings.AttackCooldown then
			State.isAttacking = true
			task.spawn(Mod.performFlickAttack, activeTarget)
		end
		return
	end
	if Settings.AutoCrystalEnabled then
		if os.clock() - State.lastCrystalTime >= Settings.CrystalCooldown then
			State.isAttacking, State.isCrystalling = true, true
			task.spawn(Mod.performAutoCrystal)
		end
		return
	end
	if not Settings.AttackEnabled or not activeTarget then return end
	if Settings.WallCheck and not isVisible then return end

	if Settings.AutoMaceEnabled then
		local triggerDist = math.min(Settings.MaceDistance, Settings.Distance)
		if activeTarget and activeTarget.Distance <= triggerDist and (os.clock() - State.lastMaceTime >= Settings.MaceCooldown) then
			task.spawn(Mod.performAutoMace, activeTarget)
		end
		return
	end

	if os.clock() - State.lastAttackTime < Settings.AttackCooldown then return end
	task.spawn(Mod.performFlickAttack, activeTarget)
end))
