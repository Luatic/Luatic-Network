local DefaultLogo = "https://raw.githubusercontent.com/Luatic/Luatic-Network/main/logo.png"
local FallbackLogo = "rbxassetid://103859712365480"

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local StatsService = game:GetService("Stats")
local LocalizationService = game:GetService("LocalizationService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer

local Airflow = {}
Airflow.__index = Airflow
Airflow.Flags = {}
Airflow.Windows = {}

local function normalizeOpts(opts, aliases)
	if type(opts) == "string" then
		opts = { Name = opts }
	end
	opts = opts or {}
	for k, v in pairs(aliases or {}) do
		if opts[v] == nil and opts[k] ~= nil then
			opts[v] = opts[k]
		end
	end
	if opts.Range then
		opts.Min = opts.Min or opts.Range[1]
		opts.Max = opts.Max or opts.Range[2]
	end
	return opts
end

local function registerFlag(opts, handle, tab, elemType)
	handle._type = elemType
	if opts.Flag then
		Airflow.Flags[opts.Flag] = handle
		local win = tab and tab.Window
		if win then
			local origCb = opts.Callback
			opts.Callback = function(...)
				if type(origCb) == "function" then
					origCb(...)
				end
				win:_autoSave()
			end
		end
	end
	return handle
end

--// Cloudy White & Obsidian Black Theme
Airflow.Theme = {
	Background   = Color3.fromRGB(13, 13, 16),
	Surface      = Color3.fromRGB(20, 20, 24),
	Surface2     = Color3.fromRGB(25, 25, 30),
	Surface3     = Color3.fromRGB(40, 40, 48),
	SurfaceHover = Color3.fromRGB(34, 34, 42),
	Stroke       = Color3.fromRGB(48, 48, 58),
	StrokeHover  = Color3.fromRGB(138, 142, 156),
	Accent       = Color3.fromRGB(242, 244, 248),
	AccentDark   = Color3.fromRGB(12, 12, 14),
	Text         = Color3.fromRGB(244, 245, 248),
	Muted        = Color3.fromRGB(150, 154, 166),
	Warning      = Color3.fromRGB(224, 186, 130),
	Success      = Color3.fromRGB(178, 216, 192),
	Error        = Color3.fromRGB(220, 140, 144),
}

Airflow.Assets = {
	Shadow = "rbxassetid://6014261993",
	Glow   = "rbxassetid://8992230677",
	Logo   = DefaultLogo,
}

local IconCache
local function getLucideIcons()
	if IconCache ~= nil then
		return IconCache
	end
	local ok, res = pcall(function()
		local raw = game:HttpGet("https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua")
		return loadstring(raw)()
	end)
	if ok and type(res) == "table" then
		IconCache = res
	else
		IconCache = false
		warn("[AirflowUI] lucide icons unavailable: " .. tostring(res))
	end
	return IconCache
end

function Airflow:PreloadIcons()
	return getLucideIcons() ~= false
end

local UrlAssetCache = {}
local function resolveHttpAsset(url)
	if UrlAssetCache[url] then
		return UrlAssetCache[url]
	end
	local rawUrl = url:gsub("https?://github%.com/([^/]+)/([^/]+)/blob/(.+)", "https://raw.githubusercontent.com/%1/%2/%3")
	if type(writefile) == "function" and type(getcustomasset) == "function" and type(isfile) == "function" then
		local ok, asset = pcall(function()
			if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("AirflowAssets") then
				makefolder("AirflowAssets")
			end
			local name = rawUrl:match("([^/]+)$") or "asset.png"
			name = name:gsub("[^%w%._%-]", "_")
			local path = "AirflowAssets/" .. name
			if not isfile(path) then
				local data = game:HttpGet(rawUrl)
				writefile(path, data)
			end
			return getcustomasset(path)
		end)
		if ok and asset then
			UrlAssetCache[url] = asset
			return asset
		end
	end
	return FallbackLogo
end

local function resolveIcon(icon)
	if typeof(icon) == "table" then
		return icon.Image, icon.RectOffset, icon.RectSize
	end
	if type(icon) ~= "string" then
		return nil
	end
	if icon:find("^https?://") then
		return resolveHttpAsset(icon)
	end
	if icon:find("^rbxassetid://") or icon:find("^rbxasset://") then
		return icon
	end
	local name = icon:gsub("^lucide:", "")
	local icons = getLucideIcons()
	if not icons then
		return nil
	end
	local entry = (icons.Icons and icons.Icons[name]) or icons[name]
	if type(entry) == "table" then
		local img = entry.Image
		if type(img) == "number" then
			img = "rbxassetid://" .. tostring(img)
		end
		local sheet = (icons.Spritesheets and icons.Spritesheets[tostring(img)]) or img
		return sheet, entry.ImageRectPosition, entry.ImageRectSize
	elseif type(entry) == "string" then
		return entry
	end
	warn("[AirflowUI] unknown lucide icon: " .. name)
	return nil
end

Airflow.Icons = {
	Key = "key-round",
	Submit = "chevron-right",
	Link = "external-link",
	Discord = "message-circle",
	Logo = DefaultLogo,
}

local DefaultFontFamily = "rbxasset://fonts/families/BuilderSans.json"
Airflow.Fonts = {
	Regular = Font.new(DefaultFontFamily, Enum.FontWeight.Regular),
	Medium  = Font.new(DefaultFontFamily, Enum.FontWeight.Medium),
	Bold    = Font.new(DefaultFontFamily, Enum.FontWeight.SemiBold),
}

local BuiltinFonts = {
	ValleySans = {
		Regular  = "https://github.com/rsms/inter/raw/master/docs/font-files/Inter-Regular.ttf",
		Medium   = "https://github.com/rsms/inter/raw/master/docs/font-files/Inter-Medium.ttf",
		SemiBold = "https://github.com/rsms/inter/raw/master/docs/font-files/Inter-SemiBold.ttf",
		Bold     = "https://github.com/rsms/inter/raw/master/docs/font-files/Inter-Bold.ttf",
	},
}

function Airflow:LoadFont(opts)
	opts = opts or {}
	local name = opts.Name or "ValleySans"
	local folder = opts.Folder or "AirFlowFonts"
	local weights = opts.Weights or BuiltinFonts[name]
	if not weights then
		return false
	end
	if type(writefile) ~= "function" or type(isfile) ~= "function" or type(getcustomasset) ~= "function" then
		return false
	end
	local ok = pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(folder) then
			makefolder(folder)
		end
		local faces = {}
		local weightMap = { Regular = 400, Medium = 500, SemiBold = 600, Bold = 700 }
		for wName, url in pairs(weights) do
			local path = folder .. "/" .. name .. "-" .. wName .. ".ttf"
			if not isfile(path) then
				writefile(path, game:HttpGet(url))
			end
			table.insert(faces, {
				name = wName,
				weight = weightMap[wName] or 400,
				style = "normal",
				assetId = getcustomasset(path),
			})
		end
		local jsonPath = folder .. "/" .. name .. ".json"
		writefile(jsonPath, HttpService:JSONEncode({ name = name, faces = faces }))
		local fam = getcustomasset(jsonPath)
		Airflow.Fonts.Regular = Font.new(fam, Enum.FontWeight.Regular)
		Airflow.Fonts.Medium  = Font.new(fam, Enum.FontWeight.Medium)
		Airflow.Fonts.Bold    = Font.new(fam, Enum.FontWeight.SemiBold)
	end)
	return ok
end

local Theme = Airflow.Theme
local Assets = Airflow.Assets
local Fonts = Airflow.Fonts

local IsTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
Airflow.Touch = IsTouch

local RowHeight = IsTouch and 54 or 48
local RowDescHeight = IsTouch and 70 or 64
local DropRowH = IsTouch and 40 or 34
local ChipH = IsTouch and 34 or 28

local function tween(obj, props, dur, style, dir)
	local info = TweenInfo.new(dur or 0.2, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out)
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function create(className, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(parent, radius)
	return create("UICorner", { CornerRadius = radius or UDim.new(0, 8), Parent = parent })
end

local function stroke(parent, color, trans, thick)
	return create("UIStroke", {
		Color = color or Theme.Stroke,
		Transparency = trans or 0,
		Thickness = thick or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function padding(parent, l, r, t, b)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingBottom = UDim.new(0, b or 0),
		Parent = parent,
	})
end

local function label(props)
	local defaults = {
		BackgroundTransparency = 1,
		TextColor3 = Theme.Text,
		TextSize = 14,
		FontFace = Fonts.Medium,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}
	for k, v in pairs(props) do
		defaults[k] = v
	end
	return create("TextLabel", defaults)
end

--// Cloudy white-ish mist glow
local function addCloudGlow(parent, size, pos, trans, rot)
	local img = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		Image = Assets.Glow,
		ImageColor3 = Color3.fromRGB(245, 247, 252),
		ImageTransparency = trans,
		ZIndex = 0,
		Parent = parent,
	})
	create("UIGradient", {
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 170, 182)),
		Rotation = rot or 90,
		Parent = img,
	})
	return img
end

--// Dedicated background gradient frame (safe inside CanvasGroup)
local function addBackdropGradient(parent, topColor, midColor, bottomColor, rot, rad)
	local bg = create("Frame", {
		Name = "BackdropGradient",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = parent,
	})
	corner(bg, rad or UDim.new(0, 10))
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, topColor),
			ColorSequenceKeypoint.new(0.45, midColor),
			ColorSequenceKeypoint.new(1, bottomColor),
		}),
		Rotation = rot or 135,
		Parent = bg,
	})
	return bg
end

local function addTopHighlight(parent)
	return create("Frame", {
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = parent,
	})
end

local function setImage(imgLabel, icon)
	local img, offset, size = resolveIcon(icon)
	if not img then
		return
	end
	imgLabel.Image = img
	imgLabel.ImageRectOffset = offset or Vector2.zero
	imgLabel.ImageRectSize = size or Vector2.zero
end

local function getGuiParent()
	local hui
	pcall(function()
		if typeof(gethui) == "function" then
			hui = gethui()
		end
	end)
	if typeof(hui) == "Instance" then
		return hui
	end
	local cg
	pcall(function()
		cg = game:GetService("CoreGui")
		local f = Instance.new("Folder")
		f.Parent = cg
		f:Destroy()
	end)
	if cg then
		return cg
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function getMousePos()
	return UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
end

local function createIcon(parent, icon, color, pos)
	local holder = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = pos,
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	create("ImageLabel", {
		Name = "iconglow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(2, 2),
		BackgroundTransparency = 1,
		Image = Assets.Glow,
		ImageColor3 = color,
		ImageTransparency = 0.92,
		ZIndex = 0,
		Parent = holder,
	})
	local img = create("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ImageColor3 = color,
		ScaleType = Enum.ScaleType.Fit,
		Parent = holder,
	})
	setImage(img, icon)
	return holder, img
end

local function createChevron(parent, anchorX, offsetX)
	local holder = create("Frame", {
		AnchorPoint = Vector2.new(anchorX, 0.5),
		Position = UDim2.new(anchorX, offsetX, 0.5, 0),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local api = {}
	local img = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		ImageColor3 = Theme.Muted,
		ScaleType = Enum.ScaleType.Fit,
		Parent = holder,
	})
	setImage(img, "chevron-down")
	if img.Image ~= "" then
		function api:Set(open)
			tween(img, { Rotation = open and 180 or 0, ImageColor3 = open and Theme.Accent or Theme.Muted }, 0.3, Enum.EasingStyle.Quint)
		end
		return api
	end
	img:Destroy()
	local function mk(rot, trans)
		return label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(18, 18),
			Text = "›",
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Theme.Muted,
			TextTransparency = trans,
			Rotation = rot,
			Parent = holder,
		})
	end
	local a, b = mk(90, 0), mk(270, 1)
	function api:Set(open)
		tween(a, { TextTransparency = open and 1 or 0 }, 0.2)
		tween(b, { TextTransparency = open and 0 or 1, TextColor3 = open and Theme.Accent or Theme.Muted }, 0.2)
	end
	return api
end

local function ripple(btn)
	local mp = getMousePos()
	local sz = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 2.2
	local r = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mp.X - btn.AbsolutePosition.X, mp.Y - btn.AbsolutePosition.Y),
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		ZIndex = btn.ZIndex + 1,
		Parent = btn,
	})
	corner(r, UDim.new(1, 0))
	tween(r, { Size = UDim2.fromOffset(sz, sz), BackgroundTransparency = 1 }, 0.55)
	task.delay(0.55, function()
		r:Destroy()
	end)
end

local function bindStrokeHover(obj, st)
	obj.MouseEnter:Connect(function()
		tween(st, { Color = Theme.StrokeHover }, 0.12)
	end)
	obj.MouseLeave:Connect(function()
		tween(st, { Color = Theme.Stroke }, 0.25)
	end)
end

local KeyNames = {
	[Enum.KeyCode.LeftControl]         = "LCtrl",
	[Enum.KeyCode.RightControl]        = "RCtrl",
	[Enum.KeyCode.LeftShift]           = "LShift",
	[Enum.KeyCode.RightShift]          = "RShift",
	[Enum.KeyCode.LeftAlt]             = "LAlt",
	[Enum.KeyCode.RightAlt]            = "RAlt",
	[Enum.KeyCode.Return]              = "Enter",
	[Enum.KeyCode.Escape]              = "Esc",
	[Enum.KeyCode.Backspace]           = "Backspace",
	[Enum.UserInputType.MouseButton1]  = "LMB",
	[Enum.UserInputType.MouseButton2]  = "RMB",
	[Enum.UserInputType.MouseButton3]  = "MMB",
}

local function formatKey(kc)
	if kc == nil then
		return "None"
	end
	return KeyNames[kc] or kc.Name
end

local function safeCall(fn, ...)
	if type(fn) ~= "function" then
		return
	end
	local ok, err = pcall(fn, ...)
	if not ok then
		warn("[AirflowUI] callback error: " .. tostring(err))
	end
end

local function registerSearch(owner, card, title, desc, isSection)
	local tab = owner._tab or owner
	if not tab._searchItems then return end
	local text = string.lower(tostring(title or "") .. " " .. tostring(desc or ""))
	table.insert(tab._searchItems, {
		Card = card,
		Text = text,
		Group = owner._isGroup and owner or nil,
		IsSection = isSection == true,
	})
end

local function createCard(tab, className, height, searchTitle, searchDesc)
	local props = {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Surface2,
		BorderSizePixel = 0,
		LayoutOrder = tab:_nextOrder(),
		Parent = tab.List,
	}
	if className == "TextButton" then
		props.AutoButtonColor = false
		props.Text = ""
	end
	local card = create(className, props)
	table.insert(tab.Window._controls, card)
	corner(card)
	local st = stroke(card, Theme.Stroke)
	registerSearch(tab, card, searchTitle, searchDesc, false)
	return card, st
end

local function addCardText(parent, title, desc, rightPad)
	local titleLbl
	if desc then
		local top = (RowDescHeight - 38) / 2
		titleLbl = label({
			Position = UDim2.fromOffset(14, top),
			Size = UDim2.new(1, -(14 + rightPad), 0, 18),
			Text = title,
			Parent = parent,
		})
		label({
			Position = UDim2.fromOffset(14, top + 20),
			Size = UDim2.new(1, -(14 + rightPad), 0, 17),
			Text = desc,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextColor3 = Theme.Muted,
			Parent = parent,
		})
	else
		titleLbl = label({
			Position = UDim2.fromOffset(14, 0),
			Size = UDim2.new(1, -(14 + rightPad), 1, 0),
			Text = title,
			Parent = parent,
		})
	end
	return titleLbl
end

local function attachDestroy(handle, card, opts, conns)
	function handle:Destroy()
		if handle._destroyed then
			return
		end
		handle._destroyed = true
		if conns then
			for _, c in ipairs(conns) do
				if typeof(c) == "RBXScriptConnection" then
					c:Disconnect()
				end
			end
		end
		if opts and opts.Flag and Airflow.Flags[opts.Flag] == handle then
			Airflow.Flags[opts.Flag] = nil
		end
		if card and card.Parent then
			card:Destroy()
		end
	end
	return handle
end

--// Tab Class
local TabClass = {}
TabClass.__index = TabClass

function TabClass:_nextOrder()
	self._order += 1
	return self._order
end

function TabClass:Section(text)
	if type(text) == "table" then
		text = text.Name or text.Title or ""
	end
	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		LayoutOrder = self:_nextOrder(),
		Parent = self.List,
	})
	local lbl = label({
		Position = UDim2.fromOffset(2, 8),
		Size = UDim2.new(0, 0, 0, 16),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = string.upper(text),
		TextSize = 12,
		TextColor3 = Theme.Muted,
		Parent = row,
	})
	local line = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0, 16),
		Size = UDim2.new(1, -12, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = row,
	})
	lbl:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		line.Size = UDim2.new(1, -(lbl.AbsoluteSize.X + 14), 0, 1)
	end)
	task.defer(function()
		line.Size = UDim2.new(1, -(lbl.AbsoluteSize.X + 14), 0, 1)
	end)
	local handle = {
		Set = function(_, newText)
			lbl.Text = string.upper(newText)
		end,
	}
	registerSearch(self, row, text, nil, true)
	return attachDestroy(handle, row)
end

function TabClass:Divider()
	local div = create("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		LayoutOrder = self:_nextOrder(),
		Parent = self.List,
	})
	return attachDestroy({}, div)
end

function TabClass:Label(opts)
	opts = normalizeOpts(opts, { Name = "Text", Title = "Text" })
	local lbl = label({
		Size = UDim2.new(1, 0, 0, 18),
		Text = opts.Text or "",
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = opts.Color or Theme.Muted,
		LayoutOrder = self:_nextOrder(),
		Parent = self.List,
	})
	padding(lbl, 2)

	local rate = opts.UpdateRate or 1
	local handle = {
		Set = function(_, text)
			lbl.Text = tostring(text)
		end,
		Get = function()
			return lbl.Text
		end,
		SetUpdateRate = function(_, sec)
			rate = math.max(tonumber(sec) or 1, 0.05)
		end,
	}
	attachDestroy(handle, lbl)

	if type(opts.Update) == "function" then
		task.spawn(function()
			while not handle._destroyed and not self.Window._destroyed do
				local ok, res = pcall(opts.Update)
				if ok and res ~= nil then
					lbl.Text = tostring(res)
				end
				task.wait(rate)
			end
		end)
	end
	registerSearch(self, lbl, opts.Text, nil, false)
	return handle
end

function TabClass:Paragraph(opts)
	opts = normalizeOpts(opts, { Title = "Name" })
	local card = createCard(self, "Frame", 0, opts.Name, opts.Content)
	card.AutomaticSize = Enum.AutomaticSize.Y
	padding(card, 14, 14, 11, 12)
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
		Parent = card,
	})
	label({
		Size = UDim2.new(1, 0, 0, 14),
		Text = opts.Name or "",
		LayoutOrder = 1,
		Parent = card,
	})
	local body = label({
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Text = opts.Content or "",
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		TextWrapped = true,
		TextTruncate = Enum.TextTruncate.None,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = 2,
		Parent = card,
	})
	local handle = {
		Set = function(_, text)
			body.Text = tostring(text)
		end,
	}
	return attachDestroy(handle, card)
end

function TabClass:Button(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc" })
	local isPrimary = opts.Style == "Primary"
	local h = opts.Desc and RowDescHeight or RowHeight
	local card, st = createCard(self, "TextButton", h, opts.Name, opts.Desc)
	card.ClipsDescendants = true

	if isPrimary then
		card.BackgroundColor3 = Theme.Accent
		card.BackgroundTransparency = 0.08
		st.Color = Theme.Accent
		st.Transparency = 0.35
		card.MouseEnter:Connect(function()
			tween(card, { BackgroundTransparency = 0 }, 0.12)
			tween(st, { Transparency = 0 }, 0.12)
		end)
		card.MouseLeave:Connect(function()
			tween(card, { BackgroundTransparency = 0.08 }, 0.25)
			tween(st, { Transparency = 0.35 }, 0.25)
		end)
	else
		bindStrokeHover(card, st)
	end

	local txtColor = isPrimary and Theme.AccentDark or Theme.Text
	local iconPad = 0
	if opts.Icon then
		createIcon(card, opts.Icon, isPrimary and Theme.AccentDark or Theme.Accent, UDim2.new(0, 14, 0.5, 0))
		iconPad = 26
	end

	local titleLbl = addCardText(card, opts.Name or "Button", opts.Desc, 30)
	if iconPad > 0 then
		for _, ch in ipairs(card:GetChildren()) do
			if ch:IsA("TextLabel") then
				ch.Position += UDim2.fromOffset(iconPad, 0)
				ch.Size -= UDim2.fromOffset(iconPad, 0)
			end
		end
	end
	if isPrimary then
		for _, ch in ipairs(card:GetChildren()) do
			if ch:IsA("TextLabel") then
				ch.TextColor3 = txtColor
			end
		end
	end

	local arrow = createIcon(card, Airflow.Icons.Submit, isPrimary and Theme.AccentDark or Theme.Muted, UDim2.new(1, -30, 0.5, 0))
	card.MouseEnter:Connect(function()
		tween(arrow, { Position = UDim2.new(1, -26, 0.5, 0) }, 0.2)
	end)
	card.MouseLeave:Connect(function()
		tween(arrow, { Position = UDim2.new(1, -30, 0.5, 0) }, 0.2)
	end)
	card.MouseButton1Click:Connect(function()
		ripple(card)
		safeCall(opts.Callback)
	end)

	local handle = {
		SetText = function(_, text)
			titleLbl.Text = tostring(text)
		end,
	}
	return attachDestroy(handle, card)
end

function TabClass:Toggle(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default" })
	local h = opts.Desc and RowDescHeight or RowHeight
	local card, st = createCard(self, "TextButton", h, opts.Name, opts.Desc)
	bindStrokeHover(card, st)
	local titleLbl = addCardText(card, opts.Name or "Toggle", opts.Desc, 56)

	local track = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = IsTouch and UDim2.fromOffset(44, 24) or UDim2.fromOffset(36, 20),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, UDim.new(1, 0))
	stroke(track, Theme.Stroke)

	local knobSize = IsTouch and 18 or 14
	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(knobSize, knobSize),
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(knob, UDim.new(1, 0))

	local glow = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 24, 1, 24),
		BackgroundTransparency = 1,
		Image = Assets.Glow,
		ImageColor3 = Theme.Accent,
		ImageTransparency = 1,
		ZIndex = 0,
		Parent = track,
	})

	local handle = { Value = opts.Default == true }
	local dimTitle = Theme.Muted:Lerp(Theme.Text, 0.35)
	local function render(anim)
		local on = handle.Value
		local dur = anim and 0.2 or 0
		tween(card, { BackgroundColor3 = on and Theme.Surface2 or Theme.Surface }, dur, Enum.EasingStyle.Quad)
		tween(titleLbl, { TextColor3 = on and Theme.Text or dimTitle }, dur, Enum.EasingStyle.Quad)
		tween(track, { BackgroundColor3 = on and Theme.Accent or Theme.Surface3 }, dur, Enum.EasingStyle.Quad)
		tween(glow, { ImageTransparency = on and 0.8 or 1 }, dur, Enum.EasingStyle.Quad)
		local trackW = IsTouch and 44 or 36
		tween(knob, {
			Position = on and UDim2.new(0, trackW - 3 - knobSize, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		}, dur, Enum.EasingStyle.Quint)
		tween(knob, {
			BackgroundColor3 = on and Theme.AccentDark or Theme.Muted,
		}, dur, Enum.EasingStyle.Quad)
	end

	function handle:Set(val, skipCb)
		val = val == true
		if val == handle.Value then
			return
		end
		handle.Value = val
		render(true)
		if not skipCb then
			safeCall(opts.Callback, val)
		end
	end

	function handle:Get()
		return handle.Value
	end

	render(false)
	card.MouseButton1Click:Connect(function()
		handle:Set(not handle.Value)
	end)

	registerFlag(opts, handle, self, "Toggle")
	attachDestroy(handle, card, opts)
	if handle.Value then
		safeCall(opts.Callback, true)
	end
	return handle
end

function TabClass:Slider(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step" })
	local minV = opts.Min or 0
	local maxV = opts.Max or 100
	local step = opts.Step or 1
	local suffix = opts.Suffix or ""
	local decimals = 0
	do
		local s = tostring(step)
		local dot = s:find("%.")
		if dot then
			decimals = #s - dot
		end
	end

	local card, st = createCard(self, "Frame", RowDescHeight, opts.Name, opts.Desc)
	bindStrokeHover(card, st)
	label({
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.new(1, -120, 0, 18),
		Text = opts.Name or "Slider",
		Parent = card,
	})

	local chip = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 9),
		Size = UDim2.fromOffset(40, 24),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	})
	corner(chip, UDim.new(0, 6))
	local chipStroke = stroke(chip)

	local valLbl = label({
		Size = UDim2.new(1, 0, 1, 0),
		TextSize = 13,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Parent = chip,
	})

	local box = create("TextBox", {
		Position = UDim2.fromOffset(9, 0),
		Size = UDim2.new(1, -18, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 13,
		FontFace = Fonts.Medium,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ClipsDescendants = true,
		Visible = false,
		Parent = chip,
	})

	local suffixLbl = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = suffix,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		Visible = false,
		Parent = chip,
	})

	local chipBtn = create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
		Parent = chip,
	})
	local editing = false

	local function resizeChip(instant)
		local sufW = (suffix ~= "" and suffixLbl.TextBounds.X + 4) or 0
		box.Size = UDim2.new(1, -(18 + sufW), 1, 0)
		local w
		if editing then
			w = 18 + box.TextBounds.X + sufW
		else
			w = valLbl.TextBounds.X + 18
		end
		w = math.clamp(w, 36, 130)
		if instant then
			chip.Size = UDim2.fromOffset(w, 24)
		else
			tween(chip, { Size = UDim2.fromOffset(w, 24) }, 0.2)
		end
	end

	valLbl:GetPropertyChangedSignal("TextBounds"):Connect(function()
		if not editing then resizeChip(false) end
	end)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if editing then resizeChip(false) end
	end)

	valLbl:GetPropertyChangedSignal("TextBounds"):Connect(function()
		if not editing then resizeChip(false) end
	end)
	box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if editing then resizeChip(false) end
	end)

	local track = create("Frame", {
		Position = UDim2.new(0, 14, 0, RowDescHeight - 18),
		Size = UDim2.new(1, -28, 0, 4),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, UDim.new(1, 0))

	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, UDim.new(1, 0))

	local thumbGlow = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		BackgroundTransparency = 1,
		Image = Assets.Glow,
		ImageColor3 = Theme.Accent,
		ImageTransparency = 0.85,
		ZIndex = 2,
		Parent = track,
	})

	local thumb = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = track,
	})
	corner(thumb, UDim.new(1, 0))

	local hit = create("TextButton", {
		Position = UDim2.new(0, 8, 0, RowDescHeight - (IsTouch and 37 or 31)),
		Size = UDim2.new(1, -16, 0, IsTouch and 40 or 28),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
		Parent = card,
	})

	local handle = { Value = math.clamp(opts.Default or minV, minV, maxV) }
	local dragging = false

	chipBtn.MouseEnter:Connect(function() tween(chipStroke, { Color = Theme.StrokeHover }, 0.12) end)
	chipBtn.MouseLeave:Connect(function() if not box:IsFocused() then tween(chipStroke, { Color = Theme.Stroke }, 0.2) end end)
	chipBtn.MouseButton1Click:Connect(function()
		editing = true
		box.Text = string.format("%." .. decimals .. "f", handle.Value)
		valLbl.Visible = false
		box.Visible = true
		suffixLbl.Visible = suffix ~= ""
		chipBtn.Visible = false
		tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
		box:CaptureFocus()
		task.defer(resizeChip, false)
	end)
	box.FocusLost:Connect(function()
		local num = tonumber(box.Text)
		editing = false
		box.Visible = false
		suffixLbl.Visible = false
		valLbl.Visible = true
		chipBtn.Visible = true
		tween(chipStroke, { Color = Theme.Stroke }, 0.2)
		if num then handle:Set(num) end
		resizeChip(false)
	end)

	local function snap(v)
		v = math.floor(v / step + 0.5) * step
		return math.clamp(v, minV, maxV)
	end
	local function frac()
		return (maxV - minV == 0) and 0 or (handle.Value - minV) / (maxV - minV)
	end
	local function moveTrack(f, dur, style)
		style = style or Enum.EasingStyle.Linear
		tween(fill, { Size = UDim2.new(f, 0, 1, 0) }, dur, style)
		tween(thumb, { Position = UDim2.new(f, 0, 0.5, 0) }, dur, style)
		tween(thumbGlow, { Position = UDim2.new(f, 0, 0.5, 0) }, dur, style)
	end
	local function render(dur, style)
		moveTrack(frac(), dur, style)
		valLbl.Text = string.format("%." .. decimals .. "f", handle.Value) .. suffix
	end

	function handle:Set(v, skipCb)
		v = snap(tonumber(v) or minV)
		if v == handle.Value then return end
		local oldFrac = frac()
		handle.Value = v
		if dragging then
			render(0.05)
		else
			local f = frac()
			local w = math.max(track.AbsoluteSize.X, 1)
			local over = (f >= oldFrac and 1 or -1) * (5 / w)
			moveTrack(math.clamp(f + over, 0, 1), 0.22, Enum.EasingStyle.Quint)
			task.delay(0.22, function()
				if not dragging then
					moveTrack(frac(), 0.18, Enum.EasingStyle.Quint)
				end
			end)
			valLbl.Text = string.format("%." .. decimals .. "f", handle.Value) .. suffix
		end
		if not skipCb then
			safeCall(opts.Callback, v)
		end
	end
	function handle:Get() return handle.Value end

	local function updateFromX(x)
		local f = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		handle:Set(minV + (maxV - minV) * f)
	end

	hit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tween(thumb, { Size = UDim2.fromOffset(16, 16) }, 0.15, Enum.EasingStyle.Back)
			tween(thumbGlow, { Size = UDim2.fromOffset(44, 44), ImageTransparency = 0.72 }, 0.15)
			updateFromX(getMousePos().X)
		end
	end)

	local conns = {}
	table.insert(conns, UserInputService.InputChanged:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(getMousePos().X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tween(thumb, { Size = UDim2.fromOffset(12, 12) }, 0.2)
			tween(thumbGlow, { Size = UDim2.fromOffset(28, 28), ImageTransparency = 0.85 }, 0.2)
		end
	end))
	for _, c in ipairs(conns) do
		table.insert(self.Window._connections, c)
	end

	handle.Value = snap(handle.Value)
	render(0)
	task.defer(resizeChip, true)
	registerFlag(opts, handle, self, "Slider")
	return attachDestroy(handle, card, opts, conns)
end

function TabClass:ToggleSlider(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step" })
	local minV = opts.Min or 0
	local maxV = opts.Max or 100
	local step = opts.Step or 1
	local suffix = opts.Suffix or ""
	local decimals = 0
	do
		local s = tostring(step)
		local dot = s:find("%.")
		if dot then decimals = #s - dot end
	end

	local card, st = createCard(self, "Frame", RowDescHeight, opts.Name, opts.Desc)
	bindStrokeHover(card, st)
	local titleLbl = label({
		Position = UDim2.fromOffset(14, 12),
		Size = UDim2.new(1, -165, 0, 18),
		Text = opts.Name or "ToggleSlider",
		Parent = card,
	})

	-- Toggle switch (top-right)
	local togTrack = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 11),
		Size = UDim2.fromOffset(36, 20),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = card,
	})
	corner(togTrack, UDim.new(1, 0))
	stroke(togTrack, Theme.Stroke)

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = togTrack,
	})
	corner(knob, UDim.new(1, 0))

	-- Value chip (left of toggle)
	local chip = create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -56, 0, 9),
		Size = UDim2.fromOffset(40, 24),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	})
	corner(chip, UDim.new(0, 6))
	local chipStroke = stroke(chip)

	local valLbl = label({
		Size = UDim2.new(1, 0, 1, 0),
		TextSize = 13,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Parent = chip,
	})

	local box = create("TextBox", {
		Position = UDim2.fromOffset(9, 0),
		Size = UDim2.new(1, -18, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 13,
		FontFace = Fonts.Medium,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Visible = false,
		Parent = chip,
	})

	local chipBtn = create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 2,
		Parent = chip,
	})

	local track = create("Frame", {
		Position = UDim2.new(0, 14, 0, RowDescHeight - 18),
		Size = UDim2.new(1, -28, 0, 4),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, UDim.new(1, 0))

	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, UDim.new(1, 0))

	local thumb = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = track,
	})
	corner(thumb, UDim.new(1, 0))

	local hit = create("TextButton", {
		Position = UDim2.new(0, 8, 0, RowDescHeight - 31),
		Size = UDim2.new(1, -16, 0, 28),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
		Parent = card,
	})

	local handle = {
		Value = math.clamp(opts.Default or minV, minV, maxV),
		Enabled = opts.Enabled == true,
	}
	local dragging = false
	local dimTitle = Theme.Muted:Lerp(Theme.Text, 0.35)

	local function snap(v) return math.clamp(math.floor(v / step + 0.5) * step, minV, maxV) end
	local function frac() return (maxV - minV == 0) and 0 or (handle.Value - minV) / (maxV - minV) end

	local function resizeChip()
		local w = math.clamp(valLbl.TextBounds.X + 18, 36, 110)
		tween(chip, { Size = UDim2.fromOffset(w, 24) }, 0.18)
	end
	valLbl:GetPropertyChangedSignal("TextBounds"):Connect(resizeChip)

	local function renderToggle(anim)
		local on = handle.Enabled
		local dur = anim and 0.2 or 0
		tween(titleLbl, { TextColor3 = on and Theme.Text or dimTitle }, dur)
		tween(togTrack, { BackgroundColor3 = on and Theme.Accent or Theme.Surface3 }, dur)
		tween(knob, {
			Position = on and UDim2.new(0, 19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
			BackgroundColor3 = on and Theme.AccentDark or Theme.Muted,
		}, dur, Enum.EasingStyle.Quint)
		tween(fill, { BackgroundColor3 = on and Theme.Accent or Theme.Muted }, dur)
		tween(thumb, { BackgroundColor3 = on and Theme.Accent or Theme.Muted }, dur)
	end

	local function renderSlider(dur)
		local f = frac()
		tween(fill, { Size = UDim2.new(f, 0, 1, 0) }, dur, Enum.EasingStyle.Linear)
		tween(thumb, { Position = UDim2.new(f, 0, 0.5, 0) }, dur, Enum.EasingStyle.Linear)
		valLbl.Text = string.format("%." .. decimals .. "f", handle.Value) .. suffix
	end

	function handle:Set(v, skipCb)
		v = snap(tonumber(v) or minV)
		handle.Value = v
		renderSlider(dragging and 0.05 or 0.18)
		if not skipCb then safeCall(opts.Callback, handle.Value, handle.Enabled) end
	end

	function handle:SetEnabled(en, skipCb)
		en = en == true
		if en == handle.Enabled then return end
		handle.Enabled = en
		renderToggle(true)
		if not skipCb then safeCall(opts.Callback, handle.Value, handle.Enabled) end
	end

	function handle:Get() return handle.Value end
	function handle:IsEnabled() return handle.Enabled end

	togTrack.MouseButton1Click:Connect(function()
		handle:SetEnabled(not handle.Enabled)
	end)

	chipBtn.MouseButton1Click:Connect(function()
		box.Text = string.format("%." .. decimals .. "f", handle.Value)
		valLbl.Visible = false
		box.Visible = true
		chipBtn.Visible = false
		tween(chipStroke, { Color = Theme.StrokeHover }, 0.12)
		box:CaptureFocus()
	end)
	box.FocusLost:Connect(function()
		local num = tonumber(box.Text)
		box.Visible = false
		valLbl.Visible = true
		chipBtn.Visible = true
		tween(chipStroke, { Color = Theme.Stroke }, 0.2)
		if num then handle:Set(num) end
	end)

	local function updateFromX(x)
		local f = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		handle:Set(minV + (maxV - minV) * f)
	end

	hit.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			tween(thumb, { Size = UDim2.fromOffset(16, 16) }, 0.15, Enum.EasingStyle.Back)
			updateFromX(getMousePos().X)
		end
	end)

	local conns = {}
	table.insert(conns, UserInputService.InputChanged:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
			updateFromX(getMousePos().X)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(inp)
		if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			tween(thumb, { Size = UDim2.fromOffset(12, 12) }, 0.2)
		end
	end))
	for _, c in ipairs(conns) do table.insert(self.Window._connections, c) end

	handle.Value = snap(handle.Value)
	renderToggle(false)
	renderSlider(0)
	task.defer(resizeChip)
	registerFlag(opts, handle, self, "ToggleSlider")
	return attachDestroy(handle, card, opts, conns)
end

function TabClass:Dropdown(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentOption = "Default", Value = "Default", MultipleOptions = "Multi", Values = "Options" })
	if opts.Multi and type(opts.Default) ~= "table" and opts.Default ~= nil then
		opts.Default = { opts.Default }
	elseif not opts.Multi and type(opts.Default) == "table" then
		opts.Default = opts.Default[1]
	end

	local multi = opts.Multi == true
	local options = opts.Options or {}
	local stacked = self._isGroup == true
	local baseH = stacked and (opts.Desc and 86 or 68) or (opts.Desc and RowDescHeight or RowHeight)
	local card, st = createCard(self, "Frame", baseH, opts.Name, opts.Desc)
	card.ClipsDescendants = true
	bindStrokeHover(card, st)

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, baseH),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = card,
	})

	local chip, chipStroke, selLbl, chev
	if stacked then
		label({
			Position = UDim2.fromOffset(12, 10),
			Size = UDim2.new(1, -24, 0, 18),
			Text = opts.Name or "Dropdown",
			Parent = header,
		})
		if opts.Desc then
			label({
				Position = UDim2.fromOffset(12, 28),
				Size = UDim2.new(1, -24, 0, 16),
				Text = opts.Desc,
				TextSize = 12,
				FontFace = Fonts.Regular,
				TextColor3 = Theme.Muted,
				Parent = header,
			})
		end
		chip = create("Frame", {
			Position = UDim2.new(0, 10, 0, opts.Desc and 48 or 32),
			Size = UDim2.new(1, -20, 0, ChipH),
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
			Parent = header,
		})
		corner(chip, UDim.new(0, 6))
		chipStroke = stroke(chip)
		selLbl = label({
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -30, 1, 0),
			TextColor3 = Theme.Muted,
			TextSize = 13,
			Parent = chip,
		})
		chev = createChevron(chip, 1, -8)
	else
		addCardText(header, opts.Name or "Dropdown", opts.Desc, 180)
		chip = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(0, ChipH),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
			Parent = header,
		})
		corner(chip, UDim.new(0, 6))
		chipStroke = stroke(chip)
		padding(chip, 10, 6)
		create("UISizeConstraint", { MaxSize = Vector2.new(190, ChipH), Parent = chip })

		selLbl = label({
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			TextColor3 = Theme.Muted,
			TextSize = 13,
			Parent = chip,
		})
		create("UISizeConstraint", { MaxSize = Vector2.new(150, 28), Parent = selLbl })
		chev = createChevron(chip, 1, 0)
		padding(selLbl, 0, 18)
	end

	local list = create("Frame", {
		Position = UDim2.new(0, 10, 0, baseH),
		Size = UDim2.new(1, -20, 0, 0),
		BackgroundTransparency = 1,
		Parent = card,
	})
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = list })

	local handle = { Open = false }
	local selected = {}
	local rows = {}
	local query = ""
	local searchAfter = opts.SearchAfter or 6

	local searchBoxWrap = create("Frame", {
		Size = UDim2.new(1, 0, 0, DropRowH),
		BackgroundColor3 = Theme.Surface,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		LayoutOrder = 0,
		Visible = false,
		Parent = list,
	})
	corner(searchBoxWrap, UDim.new(0, 6))
	local searchStroke = stroke(searchBoxWrap, Theme.Stroke, 1)
	local searchBox = create("TextBox", {
		Position = UDim2.fromOffset(12, 0),
		Size = UDim2.new(1, -20, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextTransparency = 1,
		Parent = searchBoxWrap,
	})

	if multi then
		for _, v in ipairs(opts.Default or {}) do selected[v] = true end
	elseif opts.Default ~= nil then
		selected[opts.Default] = true
	end

	local function getValue()
		if multi then
			local out = {}
			for _, v in ipairs(options) do
				if selected[v] then table.insert(out, v) end
			end
			return out
		end
		for _, v in ipairs(options) do
			if selected[v] then return v end
		end
		return nil
	end

	local function matches(v)
		return query == "" or string.find(string.lower(tostring(v)), query, 1, true) ~= nil
	end

	local function syncVisuals()
		local val = getValue()
		if multi then
			selLbl.Text = #val > 0 and table.concat(val, ", ") or "None"
		else
			selLbl.Text = val ~= nil and tostring(val) or "None"
		end
		for opt, r in pairs(rows) do
			local on = selected[opt] == true
			if r.On ~= on then
				r.On = on
				tween(r.Label, { TextColor3 = on and Theme.Text or Theme.Muted }, 0.15)
				tween(r.Dot, {
					BackgroundColor3 = on and Theme.Accent or Theme.Surface3,
					Size = on and UDim2.fromOffset(8, 8) or UDim2.fromOffset(6, 6),
				}, 0.2, Enum.EasingStyle.Back)
			end
		end
	end

	local function calcHeight()
		local n = 0
		for _, v in ipairs(options) do
			if matches(v) then n += 1 end
		end
		n += (searchBoxWrap.Visible and 1 or 0)
		return baseH + n * (DropRowH + 4) + 8
	end

	local function filterRows()
		for k, r in pairs(rows) do
			r.Frame.Visible = matches(k)
		end
	end

	local function setOpen(open)
		handle.Open = open
		searchBoxWrap.Visible = #options > searchAfter
		if not open then
			query = ""
			searchBox.Text = ""
			filterRows()
		end
		tween(card, { Size = UDim2.new(1, 0, 0, open and calcHeight() or baseH) }, 0.3, Enum.EasingStyle.Quint)
		tween(searchBoxWrap, { BackgroundTransparency = open and 0 or 1 }, 0.2)
		tween(searchStroke, { Transparency = open and 0 or 1 }, 0.2)
		tween(searchBox, { TextTransparency = open and 0 or 1 }, 0.2)
		chev:Set(open)
		tween(chipStroke, { Color = open and Theme.StrokeHover or Theme.Stroke }, 0.2)

		local idx = 0
		for _, opt in ipairs(options) do
			local r = rows[opt]
			if r and r.Frame.Visible then
				idx += 1
				local function show()
					r.Dot.BackgroundTransparency = open and 0 or 1
					tween(r.Label, { TextTransparency = open and 0 or 1 }, 0.18)
					tween(r.Stroke, { Transparency = open and 0 or 1 }, 0.18)
					tween(r.Frame, { BackgroundTransparency = open and 0 or 1 }, 0.18)
				end
				if open and idx > 1 then
					task.delay((idx - 1) * 0.025, show)
				else
					show()
				end
			end
		end
	end

	local function rebuildRows()
		for _, r in pairs(rows) do r.Frame:Destroy() end
		rows = {}
		for idx, opt in ipairs(options) do
			local btn = create("TextButton", {
				Size = UDim2.new(1, 0, 0, DropRowH),
				BackgroundColor3 = Theme.Surface,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = idx,
				Parent = list,
			})
			corner(btn, UDim.new(0, 6))
			local bst = stroke(btn, Theme.Stroke, 1)
			local dot = create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 10, 0.5, 0),
				Size = UDim2.fromOffset(6, 6),
				BackgroundColor3 = Theme.Surface3,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Parent = btn,
			})
			corner(dot, UDim.new(1, 0))
			local lbl = label({
				Position = UDim2.fromOffset(24, -1),
				Size = UDim2.new(1, -30, 1, 0),
				Text = tostring(opt),
				TextSize = 13,
				TextColor3 = Theme.Muted,
				TextTransparency = 1,
				Parent = btn,
			})
			btn.MouseEnter:Connect(function()
				tween(lbl, { Position = UDim2.fromOffset(27, -1), TextColor3 = Theme.Text }, 0.15)
				tween(bst, { Color = Theme.StrokeHover }, 0.12)
			end)
			btn.MouseLeave:Connect(function()
				tween(lbl, { Position = UDim2.fromOffset(24, -1), TextColor3 = selected[opt] and Theme.Text or Theme.Muted }, 0.2)
				tween(bst, { Color = Theme.Stroke }, 0.2)
			end)
			btn.MouseButton1Click:Connect(function()
				if selected[opt] then
					selected[opt] = nil
				else
					if not multi then selected = {} end
					selected[opt] = true
				end
				syncVisuals()
				safeCall(opts.Callback, getValue())
				if not multi and selected[opt] then
					setOpen(false)
				end
			end)
			rows[opt] = { Frame = btn, Label = lbl, Dot = dot, Stroke = bst, On = nil }
		end
		filterRows()
		if handle.Open then
			card.Size = UDim2.new(1, 0, 0, calcHeight())
		end
	end

	function handle:Set(val, skipCb)
		selected = {}
		if multi then
			for _, v in ipairs(type(val) == "table" and val or { val }) do selected[v] = true end
		elseif val ~= nil then
			selected[val] = true
		end
		syncVisuals()
		if not skipCb then safeCall(opts.Callback, getValue()) end
	end
	function handle:Get() return getValue() end
	function handle:Refresh(newOpts, keep)
		options = newOpts or {}
		if not keep then selected = {} end
		rebuildRows()
		syncVisuals()
		if handle.Open then setOpen(true) end
	end
	function handle:SetOpen(open) setOpen(open == true) end

	header.MouseButton1Click:Connect(function() setOpen(not handle.Open) end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		query = string.lower(searchBox.Text)
		filterRows()
		if handle.Open then
			tween(card, { Size = UDim2.new(1, 0, 0, calcHeight()) }, 0.2, Enum.EasingStyle.Quint)
		end
	end)

	rebuildRows()
	syncVisuals()
	registerFlag(opts, handle, self, "Dropdown")
	return attachDestroy(handle, card, opts)
end

function TabClass:Input(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", PlaceholderText = "Placeholder", CurrentValue = "Default", Value = "Default" })
	local stacked = self._isGroup == true
	local h = stacked and (opts.Desc and 86 or 68) or (opts.Desc and RowDescHeight or RowHeight)
	local card, st = createCard(self, "Frame", h, opts.Name, opts.Desc)
	bindStrokeHover(card, st)

	local wrap, wst, box
	if stacked then
		label({
			Position = UDim2.fromOffset(12, 10),
			Size = UDim2.new(1, -24, 0, 18),
			Text = opts.Name or "Input",
			Parent = card,
		})
		if opts.Desc then
			label({
				Position = UDim2.fromOffset(12, 28),
				Size = UDim2.new(1, -24, 0, 16),
				Text = opts.Desc,
				TextSize = 12,
				FontFace = Fonts.Regular,
				TextColor3 = Theme.Muted,
				Parent = card,
			})
		end
		wrap = create("Frame", {
			Position = UDim2.new(0, 10, 0, opts.Desc and 48 or 32),
			Size = UDim2.new(1, -20, 0, 28),
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = card,
		})
		corner(wrap, UDim.new(0, 6))
		wst = stroke(wrap)
		if opts.Icon then
			createIcon(wrap, opts.Icon, Theme.Muted, UDim2.new(0, 8, 0.5, 0))
		end
		box = create("TextBox", {
			Position = UDim2.fromOffset(opts.Icon and 30 or 10, 0),
			Size = UDim2.new(1, opts.Icon and -38 or -20, 1, 0),
			BackgroundTransparency = 1,
			Text = opts.Default or "",
			PlaceholderText = opts.Placeholder or "",
			PlaceholderColor3 = Theme.Muted,
			TextColor3 = Theme.Text,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			TextTruncate = Enum.TextTruncate.None,
			Parent = wrap,
		})
		box.Focused:Connect(function() tween(wst, { Color = Theme.StrokeHover }, 0.15) end)
		box.FocusLost:Connect(function(enter)
			tween(wst, { Color = Theme.Stroke }, 0.15)
			if opts.Numeric and not tonumber(box.Text) then box.Text = "" return end
			safeCall(opts.Callback, box.Text, enter)
		end)
	else
		addCardText(card, opts.Name or "Input", opts.Desc, 260)
		wrap = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(170, 30),
			BackgroundColor3 = Theme.Surface,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = card,
		})
		corner(wrap, UDim.new(0, 6))
		wst = stroke(wrap)
		if opts.Icon then
			createIcon(wrap, opts.Icon, Theme.Muted, UDim2.new(0, 8, 0.5, 0))
		end
		box = create("TextBox", {
			Position = UDim2.fromOffset(opts.Icon and 30 or 8, 0),
			Size = UDim2.new(1, opts.Icon and -38 or -16, 1, 0),
			BackgroundTransparency = 1,
			Text = opts.Default or "",
			PlaceholderText = opts.Placeholder or "",
			PlaceholderColor3 = Theme.Muted,
			TextColor3 = Theme.Text,
			TextSize = 14,
			FontFace = Fonts.Regular,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			ClipsDescendants = true,
			TextTruncate = Enum.TextTruncate.None,
			Parent = wrap,
		})
		local function updateWidth(focused)
			local extra = opts.Icon and 46 or 24
			local minW = focused and 180 or 170
			local targetW = math.clamp(box.TextBounds.X + extra, minW, 245)
			tween(wrap, { Size = UDim2.fromOffset(targetW, 30) }, 0.18, Enum.EasingStyle.Quint)
		end
		box:GetPropertyChangedSignal("Text"):Connect(function() updateWidth(box:IsFocused()) end)
		box.Focused:Connect(function() tween(wst, { Color = Theme.StrokeHover }, 0.15); updateWidth(true) end)
		box.FocusLost:Connect(function(enter)
			tween(wst, { Color = Theme.Stroke }, 0.15)
			updateWidth(false)
			if opts.Numeric and not tonumber(box.Text) then box.Text = "" return end
			safeCall(opts.Callback, box.Text, enter)
		end)
		task.defer(updateWidth, false)
	end

	local handle = {
		Set = function(_, text) box.Text = tostring(text) end,
		Get = function() return box.Text end,
	}
	registerFlag(opts, handle, self, "Input")
	return attachDestroy(handle, card, opts)
end

function TabClass:Keybind(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentKeybind = "Default", Value = "Default" })
	if type(opts.Default) == "string" then
		opts.Default = Enum.KeyCode[opts.Default] or Enum.UserInputType[opts.Default]
	end
	local h = opts.Desc and RowDescHeight or RowHeight
	local card, st = createCard(self, "Frame", h)
	bindStrokeHover(card, st)
	addCardText(card, opts.Name or "Keybind", opts.Desc, 110)

	local chip = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(44, ChipH),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ClipsDescendants = true,
		Parent = card,
	})
	corner(chip, UDim.new(0, 6))
	local cst = stroke(chip)

	local lbl = label({
		Size = UDim2.new(1, 0, 1, 0),
		TextSize = 13,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		Parent = chip,
	})

	local handle = { Value = opts.Default, Listening = false }
	local listenAt = 0
	local function resizeChip(instant)
		local w = math.max(lbl.TextBounds.X + 20, IsTouch and 44 or 36)
		if instant then
			chip.Size = UDim2.fromOffset(w, ChipH)
		else
			tween(chip, { Size = UDim2.fromOffset(w, ChipH) }, 0.2)
		end
	end
	lbl:GetPropertyChangedSignal("TextBounds"):Connect(function() resizeChip(false) end)

	local function sync()
		lbl.Text = handle.Listening and "..." or formatKey(handle.Value)
		tween(cst, { Color = handle.Listening and Theme.StrokeHover or Theme.Stroke }, 0.15)
		tween(lbl, { TextColor3 = handle.Listening and Theme.Accent or Theme.Muted }, 0.15)
	end

	function handle:Set(kc, skipCb)
		handle.Value = kc
		handle.Listening = false
		sync()
		if not skipCb then safeCall(opts.OnChanged, kc) end
	end
	function handle:Get() return handle.Value end

	chip.MouseButton1Click:Connect(function()
		handle.Listening = not handle.Listening
		if handle.Listening then
			listenAt = os.clock()
		end
		sync()
	end)

	local mouseBinds = {
		[Enum.UserInputType.MouseButton1] = true,
		[Enum.UserInputType.MouseButton2] = true,
		[Enum.UserInputType.MouseButton3] = true,
	}

	local conn = UserInputService.InputBegan:Connect(function(inp, gp)
		local isKey = inp.UserInputType == Enum.UserInputType.Keyboard
		local isMouse = mouseBinds[inp.UserInputType] == true
		if not isKey and not isMouse then return end

		if handle.Listening then
			if isMouse and (os.clock() - listenAt) < 0.12 then return end
			local bound = isKey and inp.KeyCode or inp.UserInputType
			self.Window._consumedKey = bound
			self.Window._consumedAt = os.clock()
			if isKey and inp.KeyCode == Enum.KeyCode.Escape then
				handle.Listening = false
				sync()
			else
				handle:Set(bound)
			end
			return
		end

		if not gp and handle.Value ~= nil then
			if (isKey and inp.KeyCode == handle.Value) or (isMouse and inp.UserInputType == handle.Value) then
				safeCall(opts.Callback, handle.Value)
			end
		end
	end)
	table.insert(self.Window._connections, conn)

	sync()
	task.defer(resizeChip, true)
	registerFlag(opts, handle, self, "Keybind")
	return attachDestroy(handle, card, opts, { conn })
end

function TabClass:ColorPicker(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", Color = "Default", CurrentValue = "Default", Value = "Default" })
	local baseH = opts.Desc and RowDescHeight or RowHeight
	local card, st = createCard(self, "Frame", baseH, opts.Name, opts.Desc)
	card.ClipsDescendants = true
	bindStrokeHover(card, st)

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, baseH),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = card,
	})
	addCardText(header, opts.Name or "Color", opts.Desc, 90)

	local swatch = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -34, 0.5, 0),
		Size = UDim2.fromOffset(36, 20),
		BorderSizePixel = 0,
		Parent = header,
	})
	corner(swatch, UDim.new(0, 6))
	stroke(swatch, Theme.Stroke)
	local chev = createChevron(header, 1, -12)

	local panel = create("CanvasGroup", {
		Position = UDim2.fromOffset(14, baseH + 2),
		Size = UDim2.new(1, -28, 0, 156),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Parent = card,
	})

	local svBox = create("TextButton", {
		Size = UDim2.new(1, -30, 0, 110),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ClipsDescendants = true,
		Parent = panel,
	})
	corner(svBox, UDim.new(0, 6))
	local svGrad = create("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(1, 0, 0)), Parent = svBox })
	local valOverlay = create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = svBox })
	create("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }), Rotation = 90, Parent = valOverlay })

	local svKnob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = svBox,
	})
	corner(svKnob, UDim.new(1, 0))
	stroke(svKnob, Color3.new(1, 1, 1), 0, 2)

	local hueBar = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(14, 110),
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = panel,
	})
	corner(hueBar, UDim.new(0, 6))
	create("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
			ColorSequenceKeypoint.new(1/6, Color3.fromRGB(255, 255, 0)),
			ColorSequenceKeypoint.new(2/6, Color3.fromRGB(0, 255, 0)),
			ColorSequenceKeypoint.new(3/6, Color3.fromRGB(0, 255, 255)),
			ColorSequenceKeypoint.new(4/6, Color3.fromRGB(0, 0, 255)),
			ColorSequenceKeypoint.new(5/6, Color3.fromRGB(255, 0, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
		}),
		Rotation = 90,
		Parent = hueBar,
	})

	local hueKnob = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(18, 5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = hueBar,
	})
	corner(hueKnob, UDim.new(1, 0))
	stroke(hueKnob, Theme.AccentDark, 0.4)

	local hexWrap = create("Frame", {
		Position = UDim2.fromOffset(6, 122),
		Size = UDim2.fromOffset(118, 28),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = panel,
	})
	corner(hexWrap, UDim.new(0, 6))
	local hexStroke = stroke(hexWrap)
	local hexBox = create("TextBox", {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -24, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextColor3 = Theme.Text,
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = hexWrap,
	})
	local rgbLbl = label({
		Position = UDim2.fromOffset(134, 122),
		Size = UDim2.new(1, -134, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		Parent = panel,
	})

	local handle = { Open = false }
	local hVal, sVal, vVal = Color3.toHSV(opts.Default or Theme.Accent)
	local dragMode

	local function toHex(c)
		return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
	end

	local function render(dur)
		local col = Color3.fromHSV(hVal, sVal, vVal)
		handle.Value = col
		swatch.BackgroundColor3 = col
		svGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hVal, 1, 1))
		tween(svKnob, { Position = UDim2.fromScale(sVal, 1 - vVal) }, dur, Enum.EasingStyle.Linear)
		tween(hueKnob, { Position = UDim2.new(0.5, 0, hVal, 0) }, dur, Enum.EasingStyle.Linear)
		if not hexBox:IsFocused() then hexBox.Text = toHex(col) end
		rgbLbl.Text = string.format("RGB %d, %d, %d", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
	end

	local function commit(dur, skipCb)
		render(dur)
		if not skipCb then safeCall(opts.Callback, handle.Value) end
	end

	function handle:Set(col, skipCb)
		hVal, sVal, vVal = Color3.toHSV(col)
		commit(0.25, skipCb)
	end
	function handle:Get() return handle.Value end
	function handle:SetOpen(open)
		handle.Open = open == true
		tween(card, { Size = UDim2.new(1, 0, 0, handle.Open and baseH + 168 or baseH) }, 0.35, Enum.EasingStyle.Quint)
		chev:Set(handle.Open)
		tween(panel, { GroupTransparency = handle.Open and 0 or 1 }, handle.Open and 0.3 or 0.15)
	end

	header.MouseButton1Click:Connect(function() handle:SetOpen(not handle.Open) end)

	local function updateSV(mp)
		sVal = math.clamp((mp.X - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X, 0, 1)
		vVal = 1 - math.clamp((mp.Y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y, 0, 1)
		commit(0.04)
	end
	local function updateHue(mp)
		hVal = math.clamp((mp.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 0.999)
		commit(0.04)
	end

	svBox.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragMode = "sv"
			tween(svKnob, { Size = UDim2.fromOffset(14, 14) }, 0.15, Enum.EasingStyle.Back)
			updateSV(getMousePos())
		end
	end)
	hueBar.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragMode = "hue"
			tween(hueKnob, { Size = UDim2.fromOffset(20, 7) }, 0.15, Enum.EasingStyle.Back)
			updateHue(getMousePos())
		end
	end)

	local conns = {}
	table.insert(conns, UserInputService.InputChanged:Connect(function(inp)
		if not dragMode then return end
		if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
			if dragMode == "sv" then updateSV(getMousePos()) else updateHue(getMousePos()) end
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(inp)
		if dragMode and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			dragMode = nil
			tween(svKnob, { Size = UDim2.fromOffset(10, 10) }, 0.2)
			tween(hueKnob, { Size = UDim2.fromOffset(18, 5) }, 0.2)
		end
	end))
	for _, c in ipairs(conns) do
		table.insert(self.Window._connections, c)
	end

	hexBox.Focused:Connect(function() tween(hexStroke, { Color = Theme.StrokeHover }, 0.15) end)
	hexBox.FocusLost:Connect(function()
		tween(hexStroke, { Color = Theme.Stroke }, 0.15)
		local r, g, b = hexBox.Text:match("^%s*#?(%x%x)(%x%x)(%x%x)%s*$")
		if r then
			handle:Set(Color3.fromRGB(tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)))
		else
			hexBox.Text = toHex(handle.Value)
		end
	end)

	render(0)
	registerFlag(opts, handle, self, "ColorPicker")
	return attachDestroy(handle, card, opts, conns)
end

function TabClass:Stepper(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default", Increment = "Step" })
	local minV, maxV, step = opts.Min or 0, opts.Max or 100, opts.Step or 1
	local suffix, decimals = opts.Suffix or "", 0
	do
		local s = tostring(step)
		local dot = s:find("%.")
		if dot then decimals = #s - dot end
	end

	local h = opts.Desc and RowDescHeight or RowHeight
	local card, st = createCard(self, "Frame", h, opts.Name, opts.Desc)
	bindStrokeHover(card, st)
	addCardText(card, opts.Name or "Stepper", opts.Desc, 150)

	local wrap = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(0, ChipH),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(wrap, UDim.new(0, 6))
	local wst = stroke(wrap)
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = wrap,
	})

	local function mkBtn(txt, order)
		local btn = create("TextButton", {
			Size = UDim2.fromOffset(ChipH, ChipH),
			BackgroundTransparency = 1,
			Text = txt,
			TextColor3 = Theme.Muted,
			TextSize = 18,
			FontFace = Fonts.Medium,
			AutoButtonColor = false,
			LayoutOrder = order,
			Parent = wrap,
		})
		btn.MouseEnter:Connect(function() tween(btn, { TextColor3 = Theme.Accent }, 0.12) end)
		btn.MouseLeave:Connect(function() tween(btn, { TextColor3 = Theme.Muted }, 0.2) end)
		return btn
	end

	local decBtn = mkBtn("−", 1)
	local valLbl = label({
		Size = UDim2.new(0, 30, 1, 0),
		TextSize = 13,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
		Parent = wrap,
	})
	local incBtn = mkBtn("+", 3)

	valLbl:GetPropertyChangedSignal("TextBounds"):Connect(function()
		tween(valLbl, { Size = UDim2.new(0, math.max(valLbl.TextBounds.X + 12, 30), 1, 0) }, 0.2)
	end)

	local handle = { Value = math.clamp(opts.Default or minV, minV, maxV) }
	local function snap(v) return math.clamp(math.floor(v / step + 0.5) * step, minV, maxV) end
	local function sync()
		valLbl.Text = string.format("%." .. decimals .. "f", handle.Value) .. suffix
		tween(decBtn, { TextTransparency = handle.Value <= minV and 0.6 or 0 }, 0.15)
		tween(incBtn, { TextTransparency = handle.Value >= maxV and 0.6 or 0 }, 0.15)
	end

	function handle:Set(v, skipCb)
		v = snap(tonumber(v) or minV)
		if v == handle.Value then return end
		handle.Value = v
		sync()
		if not skipCb then safeCall(opts.Callback, v) end
	end
	function handle:Get() return handle.Value end

	local function bump(dir)
		handle:Set(handle.Value + dir * step)
		tween(wst, { Color = Theme.StrokeHover }, 0.08)
		task.delay(0.12, function() tween(wst, { Color = Theme.Stroke }, 0.2) end)
	end

	local function bindHold(btn, dir)
		local held = false
		btn.InputBegan:Connect(function(inp)
			if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
			held = true
			bump(dir)
			task.delay(0.4, function()
				while held do
					bump(dir)
					task.wait(0.07)
				end
			end)
		end)
		btn.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				held = false
			end
		end)
		btn.MouseLeave:Connect(function() held = false end)
	end

	bindHold(decBtn, -1)
	bindHold(incBtn, 1)
	sync()
	task.defer(function()
		valLbl.Size = UDim2.new(0, math.max(valLbl.TextBounds.X + 12, 30), 1, 0)
	end)
	registerFlag(opts, handle, self, "Stepper")
	return attachDestroy(handle, card, opts)
end

function TabClass:Progress(opts)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc", CurrentValue = "Default", Value = "Default" })
	local card, st = createCard(self, "Frame", opts.Desc and (RowDescHeight + 10) or (RowHeight + 10), opts.Name, opts.Desc)
	bindStrokeHover(card, st)
	local top = opts.Desc and ((RowDescHeight - 38) / 2 - 2) or 12
	label({
		Position = UDim2.fromOffset(14, top),
		Size = UDim2.new(1, -110, 0, 18),
		Text = opts.Name or "Progress",
		Parent = card,
	})
	if opts.Desc then
		label({
			Position = UDim2.fromOffset(14, top + 20),
			Size = UDim2.new(1, -110, 0, 17),
			Text = opts.Desc,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextColor3 = Theme.Muted,
			Parent = card,
		})
	end
	local valLbl = label({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, top),
		Size = UDim2.fromOffset(90, 18),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		Parent = card,
	})
	local track = create("Frame", {
		Position = UDim2.new(0, 14, 1, -16),
		Size = UDim2.new(1, -28, 0, 5),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(track, UDim.new(1, 0))
	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = opts.Color or Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, UDim.new(1, 0))

	local handle = { Value = math.clamp(opts.Default or 0, 0, 1) }
	local fmt = opts.Format
	local function render(dur)
		local v = handle.Value
		tween(fill, { Size = UDim2.new(v, 0, 1, 0) }, dur, Enum.EasingStyle.Quint)
		if type(fmt) == "function" then
			valLbl.Text = tostring(fmt(v))
		else
			valLbl.Text = string.format("%d%%", math.floor(v * 100 + 0.5))
		end
	end

	function handle:Set(v, skipCb)
		v = math.clamp(tonumber(v) or 0, 0, 1)
		if v == handle.Value then return end
		handle.Value = v
		render(0.35)
		if not skipCb then safeCall(opts.Callback, v) end
	end
	function handle:Get() return handle.Value end
	function handle:SetColor(c) fill.BackgroundColor3 = c end

	render(0)
	handle._type = "Progress"
	return attachDestroy(handle, card)
end

function TabClass:ConfigManager(opts)
	opts = normalizeOpts(opts, {})
	local win = self.Window
	local mgr = {}
	self:Section(opts.Name or "Configs")
	local nameInput = self:Input({
		Name = "Config name",
		Placeholder = win.ConfigName,
		Callback = function(txt, enter)
			if enter and #txt > 0 then
				mgr:Save(txt)
			end
		end,
	})
	local listDrop = self:Dropdown({
		Name = "Saved configs",
		Options = win:ListConfigs(),
		Default = win.ConfigName,
		Callback = function(opt)
			if opt then nameInput:Set(opt) end
		end,
	})

	function mgr:Refresh() listDrop:Refresh(win:ListConfigs(), true) end
	function mgr:Save(name)
		name = name or listDrop:Get() or win.ConfigName
		local ok, err = win:SaveConfig(name)
		mgr:Refresh()
		listDrop:Set(name, true)
		win:Notify({
			Title = ok and "Config saved" or "Save failed",
			Content = ok and name or tostring(err),
			Type = ok and "Success" or "Error",
			Duration = 3,
		})
	end
	function mgr:Load(name)
		name = name or listDrop:Get()
		if not name then return end
		local ok, err = win:LoadConfig(name)
		win:Notify({
			Title = ok and "Config loaded" or "Load failed",
			Content = ok and name or tostring(err),
			Type = ok and "Success" or "Error",
			Duration = 3,
		})
	end
	function mgr:Delete(name)
		name = name or listDrop:Get()
		if not name then return end
		local ok, err = win:DeleteConfig(name)
		mgr:Refresh()
		win:Notify({
			Title = ok and "Config deleted" or "Delete failed",
			Content = ok and name or tostring(err),
			Type = ok and "Info" or "Error",
			Duration = 3,
		})
	end

	self:Button({
		Name = "Save",
		Desc = "Writes every flagged element to the selected name",
		Icon = "save",
		Style = "Primary",
		Callback = function()
			local n = nameInput:Get()
			mgr:Save(#n > 0 and n or nil)
		end,
	})
	self:Button({ Name = "Load", Icon = "folder-open", Callback = function() mgr:Load() end })
	self:Button({
		Name = "Delete",
		Icon = "trash-2",
		Callback = function()
			local n = listDrop:Get()
			if not n then return end
			win:Confirm({
				Title = "Delete config",
				Content = "Remove " .. n .. "? This cannot be undone.",
				Icon = "trash-2",
				ConfirmText = "Delete",
				Callback = function() mgr:Delete(n) end,
			})
		end,
	})
	self:Toggle({
		Name = "Auto save",
		Desc = "Save whenever a flagged element changes",
		Default = win._autoSaveEnabled,
		Callback = function(v) win._autoSaveEnabled = v end,
	})
	return mgr
end

local GroupClass = {}
GroupClass.__index = function(_, k)
	return GroupClass[k] or TabClass[k]
end

function GroupClass:_nextOrder()
	self._order += 1
	return self._order
end

function TabClass:_ensureColumns()
	if self._columnsWrap then return end

	self.List.Visible = false
	if self._emptyWrap then
		self._emptyWrap.Visible = false
	end

	local topOff = self._topOff or 70
	local wrap = create("Frame", {
		Name = "ColumnsWrap",
		Position = UDim2.fromOffset(22, topOff),
		Size = UDim2.new(1, -40, 1, -topOff),
		BackgroundTransparency = 1,
		Parent = self._page,
	})

	local function makeScrollCol(name, pos, size)
		local col = create("ScrollingFrame", {
			Name = name,
			Position = pos,
			Size = size,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Accent,
			ScrollBarImageTransparency = 0.82,
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			CanvasSize = UDim2.new(),
			Parent = wrap,
		})
		padding(col, 2, 6, 2, 20)
		create("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
			Parent = col,
		})
		col.MouseEnter:Connect(function() tween(col, { ScrollBarImageTransparency = 0.35 }, 0.15) end)
		col.MouseLeave:Connect(function() tween(col, { ScrollBarImageTransparency = 0.82 }, 0.25) end)
		return col
	end

	self._columnsWrap = wrap
	self._leftCol = makeScrollCol("LeftColumn", UDim2.new(0, 0, 0, 0), UDim2.new(0.5, -5, 1, 0))
	self._rightCol = makeScrollCol("RightColumn", UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -5, 1, 0))
	self._leftCount = 0
	self._rightCount = 0
end

function TabClass:Group(opts)
	opts = normalizeOpts(opts, { Title = "Name" })
	self:_ensureColumns()

	local side = opts.Side and string.lower(tostring(opts.Side))
	local useRight = (side == "right")
	if side ~= "left" and side ~= "right" then
		useRight = self._rightCount < self._leftCount
	end
	local col = useRight and self._rightCol or self._leftCol
	if useRight then self._rightCount += 1 else self._leftCount += 1 end

	local box = create("Frame", {
		Name = opts.Name or "Group",
		Size = UDim2.new(1, 0, 0, 38),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = useRight and self._rightCount or self._leftCount,
		Parent = col,
	})
	corner(box, UDim.new(0, 10))
	stroke(box, Theme.Stroke)

	local collapsible = opts.Collapsible ~= false
	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = box,
	})
	local titleX = 12
	if opts.Icon then
		createIcon(header, opts.Icon, Theme.Accent, UDim2.new(0, 12, 0.5, 0))
		titleX = 34
	end
	label({
		Position = UDim2.fromOffset(titleX, 0),
		Size = UDim2.new(1, -(titleX + (collapsible and 34 or 12)), 1, 0),
		Text = opts.Name or "Group",
		TextSize = 14,
		FontFace = Fonts.Bold,
		Parent = header,
	})
	local chev = collapsible and createChevron(header, 1, -12) or nil

	local divider = create("Frame", {
		Position = UDim2.new(0, 10, 0, 38),
		Size = UDim2.new(1, -20, 0, 1),
		BackgroundColor3 = Theme.Stroke,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Parent = box,
	})

	local innerList = create("Frame", {
		Position = UDim2.fromOffset(0, 40),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = box,
	})
	padding(innerList, 10, 10, 8, 10)
	local innerLayout = create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
		Parent = innerList,
	})

	local grp = setmetatable({
		Name = opts.Name or "Group",
		Window = self.Window,
		List = innerList,
		_tab = self,
		_isGroup = true,
		_order = 0,
		_box = box,
		Collapsed = false,
	}, GroupClass)

	local animToken = 0
	function grp:SetCollapsed(collapsed, instant)
		if not collapsible then return end
		collapsed = collapsed == true
		if grp.Collapsed == collapsed and not instant then return end
		grp.Collapsed = collapsed
		animToken += 1
		local tok = animToken
		if chev then chev:Set(not collapsed) end

		if collapsed then
			local curH = math.max(38, 40 + innerLayout.AbsoluteContentSize.Y + 18)
			box.AutomaticSize = Enum.AutomaticSize.None
			if instant then
				box.Size = UDim2.new(1, 0, 0, 38)
				divider.Visible = false
				innerList.Visible = false
			else
				box.Size = UDim2.new(1, 0, 0, curH)
				tween(box, { Size = UDim2.new(1, 0, 0, 38) }, 0.26, Enum.EasingStyle.Quint)
				task.delay(0.26, function()
					if animToken == tok and grp.Collapsed then
						divider.Visible = false
						innerList.Visible = false
					end
				end)
			end
		else
			divider.Visible = true
			innerList.Visible = true
			local targetH = math.max(38, 40 + innerLayout.AbsoluteContentSize.Y + 18)
			if instant then
				box.Size = UDim2.new(1, 0, 0, 38)
				box.AutomaticSize = Enum.AutomaticSize.Y
			else
				box.AutomaticSize = Enum.AutomaticSize.None
				box.Size = UDim2.new(1, 0, 0, 38)
				tween(box, { Size = UDim2.new(1, 0, 0, targetH) }, 0.28, Enum.EasingStyle.Quint)
				task.delay(0.28, function()
					if animToken == tok and not grp.Collapsed then
						box.AutomaticSize = Enum.AutomaticSize.Y
					end
				end)
			end
		end
	end

	if collapsible then
		header.MouseButton1Click:Connect(function()
			grp:SetCollapsed(not grp.Collapsed)
		end)
		if opts.Collapsed then
			grp:SetCollapsed(true, true)
		else
			chev:Set(true)
		end
	end

	table.insert(self._groups, grp)
	return grp
end

TabClass.CreateGroup = TabClass.Group

TabClass.CreateStepper = TabClass.Stepper
TabClass.CreateProgress = TabClass.Progress
TabClass.CreateProgressBar = TabClass.Progress
TabClass.CreateConfigManager = TabClass.ConfigManager
TabClass.Colorpicker = TabClass.ColorPicker
TabClass.CreateSection = TabClass.Section
TabClass.CreateDivider = TabClass.Divider
TabClass.CreateLabel = TabClass.Label
TabClass.CreateParagraph = TabClass.Paragraph
TabClass.CreateButton = TabClass.Button
TabClass.CreateToggle = TabClass.Toggle
TabClass.CreateSlider = TabClass.Slider
TabClass.CreateToggleSlider = TabClass.ToggleSlider
TabClass.CreateDropdown = TabClass.Dropdown
TabClass.CreateInput = TabClass.Input
TabClass.CreateKeybind = TabClass.Keybind
TabClass.CreateColorPicker = TabClass.ColorPicker

--// Window Class
local WindowClass = {}
WindowClass.__index = WindowClass

function Airflow:Window(opts)
	opts = normalizeOpts(opts, { Name = "Title", LoadingSubtitle = "Subtitle", ToggleUIKeybind = "Keybind" })
	if type(opts.Keybind) == "string" then
		opts.Keybind = Enum.KeyCode[opts.Keybind]
	end
	local winSize = opts.Size or UDim2.fromOffset(640, 480)
	local keybind = opts.Keybind or Enum.KeyCode.RightControl

	local win = setmetatable({
		Tabs = {},
		CurrentTab = nil,
		Open = true,
		Keybind = keybind,
		_connections = {},
		_controls = {},
		_destroyed = false,
	}, WindowClass)

	local gui = create("ScreenGui", {
		Name = opts.Name or "AirflowUI",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 999,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	win.Gui = gui

	local root = create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = winSize,
		BackgroundTransparency = 1,
		Parent = gui,
	})
	win.Root = root
	win.Scale = create("UIScale", { Parent = root })

	win.Shadow = create("ImageLabel", {
		Position = UDim2.fromOffset(-25, -25),
		Size = UDim2.new(1, 50, 1, 50),
		BackgroundTransparency = 1,
		Image = Assets.Shadow,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 0.55,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		Parent = root,
	})

	local body = create("CanvasGroup", {
		Name = "Body",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = root,
	})
	win.Body = body
	corner(body, UDim.new(0, 10))
	win.BodyStroke = stroke(body, Theme.Stroke)
	addBackdropGradient(body, Color3.fromRGB(30, 32, 38), Color3.fromRGB(16, 16, 20), Color3.fromRGB(10, 10, 12), 135, UDim.new(0, 10))
	addTopHighlight(body)
	addCloudGlow(body, UDim2.fromOffset(520, 200), UDim2.new(0.5, 0, 1, 12), 0.90, 270)
	addCloudGlow(body, UDim2.fromOffset(220, 120), UDim2.new(0, 20, 0, 20), 0.90, 135)
	addCloudGlow(body, UDim2.fromOffset(520, 240), UDim2.new(1, -14, 0, 10), 0.91, 90)

	local sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 174, 1, 0),
		BackgroundTransparency = 1,
		Parent = body,
	})
	create("Frame", {
		Position = UDim2.new(0, 174, 0, 24),
		Size = UDim2.new(0, 1, 1, -48),
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Parent = body,
	})

	local header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, 72),
		BackgroundTransparency = 1,
		Parent = sidebar,
	})
	local logoImg = create("ImageLabel", {
		Position = UDim2.fromOffset(20, 24),
		Size = UDim2.fromOffset(30, 30),
		BackgroundTransparency = 1,
		Image = "",
		ScaleType = Enum.ScaleType.Fit,
		Parent = header,
	})
	local chosenIcon = opts.Icon or Assets.Logo
	if chosenIcon == Assets.Logo or tostring(chosenIcon):find("^https?://") then
		logoImg.ImageColor3 = Color3.new(1, 1, 1)
	else
		logoImg.ImageColor3 = Theme.Accent
	end
	setImage(logoImg, chosenIcon)

	label({
		Position = UDim2.fromOffset(58, 23),
		Size = UDim2.new(1, -66, 0, 20),
		Text = opts.Title or "Airflow",
		TextSize = 19,
		Parent = header,
	})
	label({
		Position = UDim2.fromOffset(58, 43),
		Size = UDim2.new(1, -66, 0, 14),
		Text = opts.Subtitle or "",
		TextSize = 12,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		Parent = header,
	})

	local tabList = create("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(1, -6, 1, -128), -- pulls scrollbar 6px left of the divider
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Accent,
		ScrollBarImageTransparency = 0.82,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = sidebar,
	})
	win.TabList = tabList
	padding(tabList, 14, 10, 4, 8) -- reduced right padding from 16 to 10 so button widths stay identical
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4), Parent = tabList })

	tabList.MouseEnter:Connect(function() tween(tabList, { ScrollBarImageTransparency = 0.35 }, 0.15) end)
	tabList.MouseLeave:Connect(function() tween(tabList, { ScrollBarImageTransparency = 0.82 }, 0.25) end)

	local indClip = create("Frame", {
		Name = "IndicatorClip",
		Position = UDim2.fromOffset(0, 80),
		Size = UDim2.new(0, 16, 1, -128),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = sidebar,
	})

	local indicator = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(6, 0),
		Size = UDim2.fromOffset(3, 18),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Visible = false,
		Parent = indClip,
	})
	corner(indicator, UDim.new(1, 0))
	win.Indicator = indicator

	tabList:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if win.CurrentTab and win.CurrentTab._button then
			local sc = win.Scale.Scale
			local y = (win.CurrentTab._button.AbsolutePosition.Y - tabList.AbsolutePosition.Y + win.CurrentTab._button.AbsoluteSize.Y / 2) / sc
			indicator.Position = UDim2.fromOffset(6, y)
		end
	end)

	local footer = create("Frame", {
		Position = UDim2.new(0, 20, 1, -36),
		Size = UDim2.new(1, -40, 0, 22),
		BackgroundTransparency = 1,
		Parent = sidebar,
	})
	local keyChip = create("Frame", {
		Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = footer,
	})
	corner(keyChip, UDim.new(0, 5))
	stroke(keyChip)
	padding(keyChip, 7, 7)

	win._keyChipLabel = label({
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = formatKey(keybind),
		TextSize = 11,
		TextColor3 = Theme.Muted,
		Parent = keyChip,
	})
	local hideHint = label({
		Size = UDim2.new(1, 0, 1, 0),
		Text = IsTouch and "or tap the pill" or "to hide",
		TextSize = 12,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		Parent = footer,
	})
	local function placeHint()
		hideHint.Position = UDim2.fromOffset(keyChip.AbsoluteSize.X / win.Scale.Scale + 8, 0)
	end
	keyChip:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeHint)
	task.defer(placeHint)

	local content = create("Frame", {
		Name = "Content",
		Position = UDim2.fromOffset(175, 0),
		Size = UDim2.new(1, -175, 1, 0),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = body,
	})
	win.Content = content

	local closeBtn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = Theme.Surface2,
		BackgroundTransparency = 1,
		Text = "×",
		TextColor3 = Theme.Muted,
		TextSize = 26,
		FontFace = Fonts.Medium,
		AutoButtonColor = false,
		ZIndex = 5,
		Parent = content,
	})
	corner(closeBtn, UDim.new(0, 8))
	table.insert(win._controls, closeBtn)
	closeBtn.MouseEnter:Connect(function() tween(closeBtn, { BackgroundTransparency = 0, TextColor3 = Theme.Text }, 0.15) end)
	closeBtn.MouseLeave:Connect(function() tween(closeBtn, { BackgroundTransparency = 1, TextColor3 = Theme.Muted }, 0.2) end)
	closeBtn.MouseButton1Click:Connect(function() win:Toggle(false) end)

	local searchWrap = create("Frame", {
 	AnchorPoint = Vector2.new(1, 0),
 	Position = UDim2.new(1, -54, 0, 14),
 	Size = UDim2.fromOffset(190, 32),
 	BackgroundColor3 = Theme.Surface2,
 	BorderSizePixel = 0,
 	ZIndex = 5,
 	Parent = content,
 })
 corner(searchWrap, UDim.new(0, 8))
 local searchSt = stroke(searchWrap, Theme.Stroke)
 createIcon(searchWrap, "search", Theme.Muted, UDim2.new(0, 10, 0.5, 0))
 local globalSearchBox = create("TextBox", {
 	Position = UDim2.fromOffset(32, 0),
 	Size = UDim2.new(1, -40, 1, 0),
 	BackgroundTransparency = 1,
 	Text = "",
 	PlaceholderText = "Search features",
 	PlaceholderColor3 = Theme.Muted,
 	TextColor3 = Theme.Text,
 	TextSize = 13,
 	FontFace = Fonts.Regular,
 	TextXAlignment = Enum.TextXAlignment.Left,
 	ClearTextOnFocus = false,
 	ClipsDescendants = true,
 	ZIndex = 6,
 	Parent = searchWrap,
 })
 table.insert(win._controls, searchWrap)
 win._searchWrap = searchWrap
 win._searchQuery = ""

 globalSearchBox.Focused:Connect(function() tween(searchSt, { Color = Theme.StrokeHover }, 0.15) end)
 globalSearchBox.FocusLost:Connect(function() tween(searchSt, { Color = Theme.Stroke }, 0.15) end)
 globalSearchBox:GetPropertyChangedSignal("Text"):Connect(function()
 	win:_applySearch(globalSearchBox.Text)
 end)

	local notifyHolder = create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.new(0, 280, 1, -40),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	table.insert(win._connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		notifyHolder.Size = UDim2.new(0, math.min(280, gui.AbsoluteSize.X - 40), 1, -40)
	end))
	create("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 6),
		Parent = notifyHolder,
	})
	win.NotifyHolder = notifyHolder
	win._notifyOrder = 0
	win._toasts = {}
	win.MaxNotifications = opts.MaxNotifications or 4

	win:_enableDrag()
	win.MaxSize = opts.MaxSize
	win.KeepOnScreen = opts.KeepOnScreen ~= false
	win:_enableResize(opts.MinSize or Vector2.new(480, 320))

	local cfg = opts.ConfigurationSaving
	if type(cfg) == "table" and cfg.Enabled ~= false then
		win.ConfigFolder = cfg.FolderName or "AirflowUI"
		win.ConfigName = cfg.FileName or "default"
		win._autoSaveEnabled = true
	else
		win.ConfigFolder = "AirflowUI"
		win.ConfigName = "default"
		win._autoSaveEnabled = false
	end

	table.insert(win._connections, UserInputService.InputBegan:Connect(function(inp, gp)
		if gp then return end
		if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == win.Keybind then
			task.defer(function()
				local consumed = win._consumedKey == inp.KeyCode and (os.clock() - (win._consumedAt or 0)) < 0.2
				win._consumedKey = nil
				if not consumed and not win._destroyed then
					win:Toggle(not win.Open)
				end
			end)
		end
	end))

	pcall(function()
		if typeof(syn) == "table" and typeof(syn.protect_gui) == "function" then
			syn.protect_gui(gui)
		end
	end)
	gui.Parent = opts.Parent or getGuiParent()

	win.Scale.Scale = 0.9
	body.GroupTransparency = 1
	win.Shadow.ImageTransparency = 1
	win.BodyStroke.Transparency = 1
	root.Visible = false
	win:_fitToScreen(true)
	table.insert(win._connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		win:_fitToScreen()
		win:_clampToScreen()
	end))

	if (opts.OpenButton ~= nil and opts.OpenButton ~= false) or (opts.OpenButton == nil and IsTouch) then
		win:_createOpenButton(type(opts.OpenButton) == "table" and opts.OpenButton or {})
	end

	if opts.Home then
		win:_buildHomeTab(type(opts.Home) == "table" and opts.Home or {})
	end

	win._introDone = false
	table.insert(Airflow.Windows, win)

	local loading = opts.Loading
	if type(loading) == "table" then
		opts.LoadingDuration = loading.Duration or loading.Time or opts.LoadingDuration
		opts.LoadingText = loading.Text or loading.Subtitle or opts.LoadingText
		opts.LoadingSteps = loading.Steps or loading.Texts or opts.LoadingSteps
		opts.LoadingTitle = loading.Title or opts.LoadingTitle
		loading = loading.Enabled ~= false
	end

	if loading == false then
		task.defer(function() win:_playIntro() end)
	else
		win:_showLoader(opts)
	end

	return win
end

Airflow.CreateWindow = Airflow.Window

function Airflow:Notify(opts)
	local w = Airflow.Windows[#Airflow.Windows]
	if w then return w:Notify(opts) end
end
function Airflow:Confirm(opts)
	local w = Airflow.Windows[#Airflow.Windows]
	if w then return w:Confirm(opts) end
end
function Airflow:Dialog(opts)
	local w = Airflow.Windows[#Airflow.Windows]
	if w then return w:Dialog(opts) end
end

local function inBounds(pt, obj)
	local p, s = obj.AbsolutePosition, obj.AbsoluteSize
	return pt.X >= p.X and pt.X <= p.X + s.X and pt.Y >= p.Y and pt.Y <= p.Y + s.Y
end

local function isVisibleAt(obj, stopAt, pt)
	local cur = obj
	while cur and cur ~= stopAt do
		if not cur.Visible then return false end
		local par = cur.Parent
		if par and par ~= stopAt and par:IsA("GuiObject") and (par.ClipsDescendants or par:IsA("ScrollingFrame")) and not inBounds(pt, par) then
			return false
		end
		cur = par
	end
	return true
end

function WindowClass:_overControl(pt)
	if self._dialog then return true end
	for _, c in ipairs(self._controls) do
		if c.Parent and inBounds(pt, c) and isVisibleAt(c, self.Body, pt) then
			return true
		end
	end
	return false
end

function WindowClass:_enableDrag()
	local dragging = false
	local offset = Vector2.zero
	local target
	local function rootPos()
		local r = self.Root
		return r.AbsolutePosition + r.AbsoluteSize * r.AnchorPoint - self.Gui.AbsolutePosition
	end
	table.insert(self._connections, UserInputService.InputBegan:Connect(function(inp)
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then return end
		if not self.Open or not self.Root.Visible then return end
		local mp = getMousePos()
		if not inBounds(mp, self.Body) or self:_overControl(mp) then return end
		dragging = true
		offset = mp - rootPos()
	end))
	table.insert(self._connections, UserInputService.InputEnded:Connect(function(inp)
		if not dragging then return end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			dragging, target = false, nil
			self:_clampToScreen()
		end
	end))
	table.insert(self._connections, RunService.RenderStepped:Connect(function(dt)
		if not dragging then return end
		target = getMousePos() - offset
		local cur = rootPos()
		local alpha = 1 - math.exp(-dt * 45)
		local nextP = cur:Lerp(target, alpha)
		self.Root.Position = UDim2.fromOffset(nextP.X, nextP.Y)
	end))
end

local function revealItem(obj, delay)
	obj.Visible = false
	task.delay(delay, function()
		if not obj.Parent then return end
		local sc = create("UIScale", { Scale = 0.94, Parent = obj })
		obj.Visible = true
		tween(sc, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
		task.delay(0.4, function() sc:Destroy() end)
	end)
end

function WindowClass:_revealCards(tab, baseDelay)
	if tab._revealed then return end
	tab._revealed = true
	if tab._columnsWrap then
		local idx = 0
		for _, col in ipairs({ tab._leftCol, tab._rightCol }) do
			for _, ch in ipairs(col:GetChildren()) do
				if ch:IsA("GuiObject") and not ch:GetAttribute("NoReveal") then
					revealItem(ch, (baseDelay or 0) + idx * 0.035)
					idx += 1
				end
			end
		end
		return
	end
	local idx = 0
	for _, ch in ipairs(tab.List:GetChildren()) do
		if ch:IsA("GuiObject") and not ch:GetAttribute("NoReveal") then
			revealItem(ch, (baseDelay or 0) + idx * 0.035)
			idx += 1
		end
	end
end

function WindowClass:_playIntro(fromLoader)
	if self._introDone then return end
	self._introDone = true
	task.delay(1, function() self._autoSaveReady = true end)
	local r, b, s, sc = self.Root, self.Body, self.Shadow, self.Scale
	if self.CurrentTab then
		self:_revealCards(self.CurrentTab, fromLoader and 0.15 or 0.25)
	end
	r.Visible = true
	if fromLoader then
		sc.Scale = self._fitScale or 1
		r.Position = UDim2.fromScale(0.5, 0.5)
		tween(b, { GroupTransparency = 0 }, 0.3)
		tween(self.BodyStroke, { Transparency = 0 }, 0.3)
		tween(s, { ImageTransparency = 0.55 }, 0.3)
	else
		r.Position = UDim2.new(0.5, 0, 0.5, 24)
		tween(sc, { Scale = self._fitScale or 1 }, 0.5, Enum.EasingStyle.Back)
		tween(r, { Position = UDim2.fromScale(0.5, 0.5) }, 0.5, Enum.EasingStyle.Quint)
		tween(b, { GroupTransparency = 0 }, 0.35)
		tween(self.BodyStroke, { Transparency = 0 }, 0.35)
		tween(s, { ImageTransparency = 0.55 }, 0.5)
	end
	for i, tab in ipairs(self.Tabs) do
		revealItem(tab._button, 0.1 + i * 0.05)
	end
	self.Indicator.Visible = false
	task.delay(0.15 + #self.Tabs * 0.05, function()
		if self.CurrentTab then self:_placeIndicator(self.CurrentTab) end
	end)
end

function WindowClass:_showLoader(opts)
	local dur = opts.LoadingDuration or 1.6
	local gui = self.Gui
	local card = create("CanvasGroup", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 16),
		Size = UDim2.fromOffset(300, 132),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		ZIndex = 10,
		Parent = gui,
	})
	addBackdropGradient(card, Color3.fromRGB(30, 32, 38), Color3.fromRGB(16, 16, 20), Color3.fromRGB(10, 10, 12), 135, UDim.new(0, 12))
	local cardCorner = corner(card, UDim.new(0, 12))
	local cardStroke = stroke(card, Theme.Stroke, 1)
	addTopHighlight(card)
	addCloudGlow(card, UDim2.fromOffset(320, 140), UDim2.new(1, -20, 0, -20), 0.88, 90)
	addCloudGlow(card, UDim2.fromOffset(240, 100), UDim2.new(0, 10, 1, 10), 0.92, 270)

	local sc = create("UIScale", { Scale = 0.92, Parent = card })
	local sh = create("ImageLabel", {
		Position = UDim2.fromOffset(-25, -25),
		Size = UDim2.new(1, 50, 1, 50),
		BackgroundTransparency = 1,
		Image = Assets.Shadow,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		ZIndex = 0,
		Parent = card,
	})

	local iconHolder = create("Frame", {
		Position = UDim2.fromOffset(24, 26),
		Size = UDim2.fromOffset(40, 40),
		BackgroundTransparency = 1,
		Parent = card,
	})
	local iconImg = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
		Rotation = -14,
		BackgroundTransparency = 1,
		ImageColor3 = (opts.Icon == Assets.Logo or tostring(opts.Icon or Assets.Logo):find("^https?://")) and Color3.new(1, 1, 1) or Theme.Accent,
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Parent = iconHolder,
	})
	setImage(iconImg, opts.Icon or Assets.Logo)
	task.delay(0.15, function()
		tween(iconImg, { Size = UDim2.fromScale(0.88, 0.88), Rotation = 0, ImageTransparency = 0 }, 0.6, Enum.EasingStyle.Back)
	end)

	label({
		Position = UDim2.fromOffset(78, 30),
		Size = UDim2.new(1, -100, 0, 22),
		Text = opts.LoadingTitle or opts.Title or "Airflow",
		TextSize = 20,
		Parent = card,
	})
	local subLbl = label({
		Position = UDim2.fromOffset(78, 52),
		Size = UDim2.new(1, -100, 0, 16),
		Text = opts.LoadingText or opts.Subtitle or "Loading",
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		Parent = card,
	})

	local barTrack = create("Frame", {
		Position = UDim2.new(0, 24, 1, -30),
		Size = UDim2.new(1, -48, 0, 4),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = card,
	})
	corner(barTrack, UDim.new(1, 0))
	local barFill = create("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = barTrack,
	})
	corner(barFill, UDim.new(1, 0))
	local shimmer = create("Frame", {
		Position = UDim2.fromScale(-0.4, 0),
		Size = UDim2.fromScale(0.4, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = barTrack,
	})
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = shimmer,
	})

	tween(card, { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.4, Enum.EasingStyle.Quint)
	tween(sc, { Scale = 1 }, 0.5, Enum.EasingStyle.Back)
	tween(sh, { ImageTransparency = 0.55 }, 0.4)

	local shimTw = TweenService:Create(shimmer, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1), { Position = UDim2.fromScale(1, 0) })
	shimTw:Play()
	tween(barFill, { Size = UDim2.fromScale(0.85, 1) }, dur * 0.8, Enum.EasingStyle.Quart)
	task.spawn(getLucideIcons)

	local steps = opts.LoadingSteps or { "Preparing interface", "Loading icons", "Almost there" }
	for i, s in ipairs(steps) do
		task.delay(dur * (i - 1) / #steps, function()
			if card.Parent then subLbl.Text = s end
		end)
	end

	task.delay(dur, function()
		tween(barFill, { Size = UDim2.fromScale(1, 1) }, 0.25, Enum.EasingStyle.Quint)
		task.delay(0.25, function()
			shimTw:Cancel()
			for _, ch in ipairs(card:GetChildren()) do
				if ch:IsA("TextLabel") then tween(ch, { TextTransparency = 1 }, 0.15) end
			end
			for _, ch in ipairs(iconHolder:GetChildren()) do
				tween(ch, { ImageTransparency = 1 }, 0.15)
			end
			tween(barTrack, { BackgroundTransparency = 1 }, 0.15)
			tween(barFill, { BackgroundTransparency = 1 }, 0.15)
			tween(shimmer, { BackgroundTransparency = 1 }, 0.1)

			local fScale = self._fitScale or 1
			local rSize = self.Root.Size
			tween(card, { Size = UDim2.fromOffset(rSize.X.Offset * fScale, rSize.Y.Offset * fScale), Position = UDim2.fromScale(0.5, 0.5) }, 0.5, Enum.EasingStyle.Quint)
			tween(cardCorner, { CornerRadius = UDim.new(0, 10) }, 0.5, Enum.EasingStyle.Quint)
			tween(sc, { Scale = 1 }, 0.5, Enum.EasingStyle.Quint)
			task.delay(0.28, function()
				self:_playIntro(true)
				tween(card, { GroupTransparency = 1 }, 0.25)
				tween(cardStroke, { Transparency = 1 }, 0.2)
				tween(sh, { ImageTransparency = 1 }, 0.2)
			end)
			task.delay(0.6, function() card:Destroy() end)
		end)
	end)
end

function WindowClass:_fitToScreen(instant)
	local gs = self.Gui.AbsoluteSize
	if gs.X == 0 or gs.Y == 0 then return end
	local rs = self.Root.Size
	local f = math.min(1, (gs.X - 24) / math.max(rs.X.Offset, 1), (gs.Y - 24) / math.max(rs.Y.Offset, 1))
	self._fitScale = math.max(f, 0.45)
	if self._introDone and self.Open then
		if instant then
			self.Scale.Scale = self._fitScale
		else
			tween(self.Scale, { Scale = self._fitScale }, 0.2)
		end
	end
end

function WindowClass:_clampToScreen()
	if not self.KeepOnScreen then return end
	local gs = self.Gui.AbsoluteSize
	local r = self.Root
	local half = r.AbsoluteSize / 2
	local pos = r.AbsolutePosition + half - self.Gui.AbsolutePosition
	local clamped = Vector2.new(
		math.clamp(pos.X, math.min(half.X, gs.X / 2), math.max(gs.X - half.X, gs.X / 2)),
		math.clamp(pos.Y, math.min(half.Y, gs.Y / 2), math.max(gs.Y - half.Y, gs.Y / 2))
	)
	if (clamped - pos).Magnitude > 0.5 then
		tween(r, { Position = UDim2.fromOffset(clamped.X, clamped.Y) }, 0.25, Enum.EasingStyle.Quint)
	end
end

function WindowClass:_createOpenButton(opts)
	local gui = self.Gui
	local btn = create("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 14),
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 30,
		Parent = gui,
	})
	corner(btn, UDim.new(1, 0))
	stroke(btn, Theme.Stroke)
	padding(btn, 12, 16)
	local icon = create("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		BackgroundTransparency = 1,
		ImageColor3 = (opts.Icon == Assets.Logo or tostring(opts.Icon or Assets.Logo):find("^https?://")) and Color3.new(1, 1, 1) or Theme.Accent,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 31,
		Parent = btn,
	})
	setImage(icon, opts.Icon or Assets.Logo)
	label({
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = opts.Title or "Airflow",
		TextSize = 13,
		ZIndex = 31,
		Parent = btn,
	})
	self.OpenButton = btn

	local drag, moved = false, false
	local off = Vector2.zero
	btn.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			drag, moved = true, false
			off = getMousePos() - btn.AbsolutePosition
		end
	end)
	table.insert(self._connections, UserInputService.InputChanged:Connect(function(inp)
		if not drag then return end
		if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
			local np = getMousePos() - off - gui.AbsolutePosition
			if (np - (btn.AbsolutePosition - gui.AbsolutePosition)).Magnitude > 3 then
				moved = true
			end
			btn.AnchorPoint = Vector2.new(0, 0)
			btn.Position = UDim2.fromOffset(
				math.clamp(np.X, 0, math.max(gui.AbsoluteSize.X - btn.AbsoluteSize.X, 0)),
				math.clamp(np.Y, 0, math.max(gui.AbsoluteSize.Y - btn.AbsoluteSize.Y, 0))
			)
		end
	end))
	table.insert(self._connections, UserInputService.InputEnded:Connect(function(inp)
		if drag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			drag = false
			if not moved then self:Toggle() end
		end
	end))
end

function WindowClass:_enableResize(minSz)
	local maxSz = self.MaxSize or Vector2.new(math.huge, math.huge)
	local grip = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, 4, 1, 4),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 20,
		Parent = self.Root,
	})
	local gripImg = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, -16, 0.5, -16),
		Size = UDim2.fromOffset(96, 96),
		BackgroundTransparency = 1,
		Image = "rbxassetid://120997033468887",
		ImageColor3 = Theme.Accent,
		ImageTransparency = 0.8,
		ZIndex = 20,
		Parent = grip,
	})
	table.insert(self._controls, grip)

	local resizing = false
	local startSize = self.Root.Size
	local startMouse = Vector2.zero
	local targetSize

	grip.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
			resizing = true
			startSize = self.Root.Size
			startMouse = getMousePos()
			tween(gripImg, { ImageTransparency = 0.35 }, 0.1)
		end
	end)
	grip.MouseEnter:Connect(function() if not resizing then tween(gripImg, { ImageTransparency = 0.35 }, 0.1) end end)
	grip.MouseLeave:Connect(function() if not resizing then tween(gripImg, { ImageTransparency = 0.8 }, 0.17) end end)

	table.insert(self._connections, UserInputService.InputEnded:Connect(function(inp)
		if resizing and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
			resizing = false
			tween(gripImg, { ImageTransparency = 0.8 }, 0.17)
			if targetSize then
				self.Root.Size = UDim2.fromOffset(targetSize.X, targetSize.Y)
				targetSize = nil
			end
			self:_fitToScreen()
			self:_clampToScreen()
		end
	end))
	table.insert(self._connections, RunService.RenderStepped:Connect(function(dt)
		if not resizing then return end
		local d = (getMousePos() - startMouse) / self.Scale.Scale
		targetSize = Vector2.new(
			math.clamp(startSize.X.Offset + d.X * 2, minSz.X, maxSz.X),
			math.clamp(startSize.Y.Offset + d.Y * 2, minSz.Y, maxSz.Y)
		)
		local cur = Vector2.new(self.Root.Size.X.Offset, self.Root.Size.Y.Offset)
		local nxt = cur:Lerp(targetSize, 1 - math.exp(-dt * 35))
		nxt = Vector2.new(math.floor(nxt.X + 0.5), math.floor(nxt.Y + 0.5))
		if nxt ~= cur then
			self.Root.Size = UDim2.fromOffset(nxt.X, nxt.Y)
		end
	end))
end

--// Config Saving
local function cfgPath(win, name) return win.ConfigFolder .. "/" .. name .. ".json" end
local function hasFileApi() return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" end
local function ensureFolder(path)
	if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(path) then
		makefolder(path)
	end
end

local function serializeFlag(h)
	local t = h._type
	local v = h:Get()
	if t == "Keybind" then
		return { Type = t, Value = v and v.Name or nil }
	elseif t == "ColorPicker" then
		return { Type = t, Value = { v.R, v.G, v.B } }
	elseif t == "ToggleSlider" then
		return { Type = t, Value = { Enabled = h.Enabled, Value = v } }
	end
	return { Type = t, Value = v }
end

local function applyFlag(h, data, skipCb)
	local t, v = h._type, data.Value
	if t == "Keybind" then
		h:Set(v and (Enum.KeyCode[v] or Enum.UserInputType[v]) or nil, skipCb)
	elseif t == "ColorPicker" then
		if type(v) == "table" then
			h:Set(Color3.new(v[1], v[2], v[3]), skipCb)
		end
	elseif t == "ToggleSlider" then
		if type(v) == "table" then
			if v.Value ~= nil then h:Set(v.Value, skipCb) end
			if v.Enabled ~= nil then h:SetEnabled(v.Enabled, skipCb) end
		end
	elseif v ~= nil then
		h:Set(v, skipCb)
	end
end

function WindowClass:SaveConfig(name)
	name = name or self.ConfigName
	if not hasFileApi() then return false, "file API unavailable" end
	ensureFolder(self.ConfigFolder)
	local payload = {}
	for k, h in pairs(Airflow.Flags) do
		if h._type then payload[k] = serializeFlag(h) end
	end
	local ok, err = pcall(function() writefile(cfgPath(self, name), HttpService:JSONEncode(payload)) end)
	if ok then self.ConfigName = name end
	return ok, err
end

function WindowClass:LoadConfig(name, skipCb)
	name = name or self.ConfigName
	if not hasFileApi() then return false, "file API unavailable" end
	local path = cfgPath(self, name)
	if not isfile(path) then return false, "no config named " .. name end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return false, "config is not valid JSON" end
	local prev = self._autoSaveEnabled
	self._autoSaveEnabled = false
	for k, entry in pairs(data) do
		local h = Airflow.Flags[k]
		if h and type(entry) == "table" and entry.Type == h._type then
			pcall(applyFlag, h, entry, skipCb == true)
		end
	end
	self._autoSaveEnabled = prev
	self._autoSaveReady = true
	self.ConfigName = name
	return true
end

WindowClass.LoadConfiguration = WindowClass.LoadConfig
WindowClass.SaveConfiguration = WindowClass.SaveConfig

function WindowClass:DeleteConfig(name)
	if not hasFileApi() or type(delfile) ~= "function" then return false, "file API unavailable" end
	local path = cfgPath(self, name)
	if not isfile(path) then return false, "no config named " .. name end
	delfile(path)
	return true
end

function WindowClass:ListConfigs()
	local out = {}
	if type(listfiles) ~= "function" or type(isfolder) ~= "function" or not isfolder(self.ConfigFolder) then
		return out
	end
	for _, f in ipairs(listfiles(self.ConfigFolder)) do
		local name = f:match("([^/\\]+)%.json$")
		if name then table.insert(out, name) end
	end
	table.sort(out)
	return out
end

function WindowClass:_autoSave()
	if not self._autoSaveEnabled or self._destroyed or not self._autoSaveReady then return end
	if self._autoSavePending then return end
	self._autoSavePending = true
	task.delay(0.5, function()
		self._autoSavePending = false
		if not self._destroyed then
			self:SaveConfig(self.ConfigName)
		end
	end)
end

--// Home Tab Builder
function WindowClass:_buildHomeTab(cfg)
	local homeTab = self:Tab({
		Name = cfg.Name or "Home",
		Desc = cfg.Desc or "Session",
		Icon = cfg.Icon or "layout-dashboard",
	})
	self.Home = homeTab

	local function defaultGreeting()
		local hr = tonumber(os.date("%H")) or 12
		if hr < 12 then return "Good morning."
		elseif hr < 17 then return "Good afternoon."
		elseif hr < 21 then return "Good evening."
		else return "Good night." end
	end

	local pages = type(cfg.Pages) == "table" and cfg.Pages or {}
	local pageFrames = {}
	local pageButtons = {}
	local currentPage = nil

	local function selectPage(idx)
		if currentPage == idx then return end
		local prevIdx = currentPage
		currentPage = idx

		for i, b in ipairs(pageButtons) do
			local active = (i == idx)
			tween(b.Btn, { BackgroundColor3 = active and Theme.Accent or Theme.Surface }, 0.18)
			tween(b.Lbl, { TextColor3 = active and Theme.AccentDark or Theme.Muted }, 0.18)
			if b.Icon then
				tween(b.Icon, { ImageColor3 = active and Theme.AccentDark or Theme.Muted }, 0.18)
			end
		end

		local function showNext()
			if currentPage ~= idx then return end
			local nf = pageFrames[idx]
			if nf then
				nf.Position = UDim2.fromOffset(0, 10)
				nf.GroupTransparency = 1
				nf.Visible = true
				tween(nf, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.25, Enum.EasingStyle.Quint)
			end
		end

		if prevIdx and pageFrames[prevIdx] then
			local prev = pageFrames[prevIdx]
			tween(prev, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -6) }, 0.12)
			task.delay(0.12, function()
				prev.Visible = false
				showNext()
			end)
		else
			showNext()
		end
	end

	if #pages > 0 then
		local strip = create("Frame", {
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			LayoutOrder = homeTab:_nextOrder(),
			Parent = homeTab.List,
		})

		strip.Parent = homeTab._page
	strip.Position = UDim2.fromOffset(24, 70)
	strip.Size = UDim2.new(1, -48, 0, 36)
	homeTab.List.Position = UDim2.fromOffset(0, 110)
	homeTab.List.Size = UDim2.new(1, 0, 1, -110)
		
		padding(strip, 2, 2, 2, 2)
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
			Parent = strip,
		})

		local function addPill(idx, name, iconName)
			local btn = create("TextButton", {
				Size = UDim2.fromOffset(0, 30),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = Theme.Surface,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = idx,
				Parent = strip,
			})
			corner(btn, UDim.new(1, 0))
			stroke(btn, Theme.Stroke)
			padding(btn, 10, 12)
			local ico
			if iconName then
				ico = create("ImageLabel", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 0, 0.5, 0),
					Size = UDim2.fromOffset(14, 14),
					BackgroundTransparency = 1,
					ImageColor3 = Theme.Muted,
					ScaleType = Enum.ScaleType.Fit,
					Parent = btn,
				})
				setImage(ico, iconName)
			end
			local lbl = label({
				Position = UDim2.fromOffset(ico and 20 or 0, 0),
				Size = UDim2.new(0, 0, 1, 0),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = name,
				TextSize = 12,
				TextColor3 = Theme.Muted,
				Parent = btn,
			})
			btn.MouseButton1Click:Connect(function() selectPage(idx) end)
			table.insert(pageButtons, { Btn = btn, Lbl = lbl, Icon = ico })
		end

		addPill(1, "Details", cfg.TabIcon or "layout-grid")
		for i, pg in ipairs(pages) do
			addPill(i + 1, pg.Name or ("Page " .. i), pg.Icon)
		end
	end

	--// Shared container so pages overlap at (0,0) and never jump
	local pageContainer = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = homeTab:_nextOrder(),
		Parent = homeTab.List,
	})

	--// Page 1: Greeting + System Info / Stats
	local detailsFrame = create("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		GroupTransparency = 0,
		Parent = pageContainer,
	})
	padding(detailsFrame, 2, 2, 2, 2)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = detailsFrame })
	table.insert(pageFrames, detailsFrame)

	local greetCard = create("Frame", {
		Size = UDim2.new(1, 0, 0, 68),
		BackgroundColor3 = Theme.Surface2,
		BorderSizePixel = 0,
		LayoutOrder = 0,
		Parent = detailsFrame,
	})
	corner(greetCard)
	stroke(greetCard, Theme.Stroke)
	padding(greetCard, 16, 16, 12, 12)
	label({
		Size = UDim2.new(1, -56, 0, 22),
		Text = (cfg.Welcome or "Hello, ") .. LocalPlayer.DisplayName,
		TextSize = 17,
		Parent = greetCard,
	})
	label({
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, -56, 0, 16),
		Text = cfg.Greeting or defaultGreeting(),
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		Parent = greetCard,
	})
	local avatarImg = create("ImageLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Image = "",
		ScaleType = Enum.ScaleType.Crop,
		Parent = greetCard,
	})
	corner(avatarImg, UDim.new(1, 0))
	stroke(avatarImg, Theme.Stroke)
	task.spawn(function()
		local ok, thumb = pcall(function()
			return Players:GetUserThumbnailAsync(LocalPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		end)
		if ok and thumb and avatarImg.Parent then
			avatarImg.Image = thumb
		end
	end)

	if cfg.Sections ~= false then
		local sec = create("Frame", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, LayoutOrder = 1, Parent = detailsFrame })
		label({
			Position = UDim2.fromOffset(2, 2),
			Size = UDim2.new(1, 0, 0, 16),
			Text = string.upper(cfg.SectionName or "System info"),
			TextSize = 12,
			TextColor3 = Theme.Muted,
			Parent = sec,
		})
	end

	local gridWrap = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 2,
		Parent = detailsFrame,
	})
	create("UIGridLayout", {
		CellSize = UDim2.new(0.5, -4, 0, 56),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = gridWrap,
	})

	local statList = cfg.Stats or { "FPS", "Ping", "Executor", "Game", "Region", "Time" }
	local timeFmt = cfg.TimeFormat or "%H:%M"
	local startTime = os.clock()
	local gameName = "Roblox"
	pcall(function() gameName = MarketplaceService:GetProductInfo(game.PlaceId).Name end)
	local execName = (typeof(identifyexecutor) == "function" and identifyexecutor()) or "Roblox"
	local regionName = "Unknown"
	pcall(function() regionName = LocalizationService:GetCountryRegionForPlayerAsync(LocalPlayer) end)

	local statGetters = {
		Ping = function()
			local ok, p = pcall(function() return math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()) end)
			return ok and (p .. " ms") or "0 ms"
		end,
		Executor = function() return tostring(execName) end,
		Game = function() return gameName end,
		Region = function() return regionName end,
		Time = function() return os.date(timeFmt) end,
		Players = function() return tostring(#Players:GetPlayers()) .. "/" .. tostring(Players.MaxPlayers) end,
		Uptime = function()
			local s = math.floor(os.clock() - startTime)
			return string.format("%02d:%02d", math.floor(s / 60), s % 60)
		end,
	}

	local fpsVal = 60
	table.insert(self._connections, RunService.RenderStepped:Connect(function(dt)
		if dt > 0 then fpsVal = math.floor(fpsVal * 0.9 + (1 / dt) * 0.1 + 0.5) end
	end))
	statGetters.FPS = function() return tostring(fpsVal) end

	local statLabels = {}
	for idx, statKey in ipairs(statList) do
		local card = create("Frame", {
			BackgroundColor3 = Theme.Surface2,
			BorderSizePixel = 0,
			LayoutOrder = idx,
			Parent = gridWrap,
		})
		corner(card)
		stroke(card, Theme.Stroke)
		padding(card, 12, 12, 8, 8)
		label({
			Size = UDim2.new(1, 0, 0, 14),
			Text = string.upper(statKey),
			TextSize = 11,
			TextColor3 = Theme.Muted,
			Parent = card,
		})
		local valLbl = label({
			Position = UDim2.fromOffset(0, 18),
			Size = UDim2.new(1, 0, 0, 20),
			Text = statGetters[statKey] and statGetters[statKey]() or "—",
			TextSize = 14,
			Parent = card,
		})
		statLabels[statKey] = valLbl
	end

	task.spawn(function()
		while not self._destroyed do
			if self.Open and self.CurrentTab == homeTab and detailsFrame.Visible then
				for k, lbl in pairs(statLabels) do
					if statGetters[k] then
						lbl.Text = statGetters[k]()
					end
				end
			end
			task.wait(1)
		end
	end)

	--// Extra Pages
	for _, pg in ipairs(pages) do
		local pf = create("CanvasGroup", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			GroupTransparency = 1,
			Visible = false,
			Parent = pageContainer,
		})
		padding(pf, 2, 2, 2, 2)
		create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = pf })
		table.insert(pageFrames, pf)

		if pg.Content then
			local c = create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Theme.Surface2,
				BorderSizePixel = 0,
				Parent = pf,
			})
			corner(c)
			stroke(c, Theme.Stroke)
			padding(c, 14, 14, 12, 12)
			label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = pg.Content,
				TextSize = 13,
				FontFace = Fonts.Regular,
				TextColor3 = Theme.Muted,
				TextWrapped = true,
				TextTruncate = Enum.TextTruncate.None,
				Parent = c,
			})
		elseif pg.Entries then
			for idx, ent in ipairs(pg.Entries) do
				local c = create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Theme.Surface2,
					BorderSizePixel = 0,
					LayoutOrder = idx,
					Parent = pf,
				})
				corner(c)
				stroke(c, Theme.Stroke)
				padding(c, 14, 14, 12, 12)
				create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6), Parent = c })

				local top = create("Frame", { Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, LayoutOrder = 1, Parent = c })
				label({ Size = UDim2.new(1, -70, 1, 0), Text = ent.Title or "", TextSize = 14, Parent = top })
				if ent.Tag or ent.Date then
					label({
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, 0, 0, 0),
						Size = UDim2.fromOffset(70, 18),
						Text = ent.Tag or ent.Date,
						TextSize = 12,
						TextColor3 = ent.Tag and Theme.Accent or Theme.Muted,
						TextXAlignment = Enum.TextXAlignment.Right,
						Parent = top,
					})
				end

				local bodyTxt = ent.Content
				if type(ent.Changes) == "table" then
					local lines = {}
					for _, ch in ipairs(ent.Changes) do
						table.insert(lines, "• " .. tostring(ch))
					end
					bodyTxt = table.concat(lines, "\n")
				end
				if bodyTxt then
					label({
						Size = UDim2.new(1, 0, 0, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Text = bodyTxt,
						TextSize = 13,
						FontFace = Fonts.Regular,
						TextColor3 = Theme.Muted,
						TextWrapped = true,
						TextTruncate = Enum.TextTruncate.None,
						LayoutOrder = 2,
						Parent = c,
					})
				end
			end
		elseif type(pg.Build) == "function" then
			pcall(pg.Build, pf)
		end
	end

	if #pages > 0 then
		selectPage(1)
	end
end

function WindowClass:Tab(opts, iconArg)
	opts = normalizeOpts(opts, { Title = "Name", Description = "Desc" })
	if iconArg ~= nil and opts.Icon == nil then
		opts.Icon = iconArg
	end
	local tab = setmetatable({ Name = opts.Name or "Tab", Window = self, _order = 0, _groups = {}, _searchItems = {} }, TabClass)

	local btn = create("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = Theme.Surface2,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = #self.Tabs + 1,
		Parent = self.TabList,
	})
	corner(btn)
	local bst = stroke(btn, Theme.Stroke, 1)
	tab._button = btn
	table.insert(self._controls, btn)

	local hasIcon = opts.Icon ~= nil
	if hasIcon then
		local ico = create("ImageLabel", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			ImageColor3 = Theme.Muted,
			ScaleType = Enum.ScaleType.Fit,
			Parent = btn,
		})
		setImage(ico, opts.Icon)
		tab._icon = ico
	end

	tab._label = label({
		Position = UDim2.fromOffset(hasIcon and 36 or 14, 0),
		Size = UDim2.new(1, -(hasIcon and 44 or 22), 1, 0),
		Text = tab.Name,
		TextColor3 = Theme.Muted,
		Parent = btn,
	})

	local page = create("CanvasGroup", {
		Name = tab.Name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		Visible = false,
		Parent = self.Content,
	})
	tab._page = page

	label({
		Position = UDim2.fromOffset(24, 20),
		Size = UDim2.new(1, -260, 0, 24),
		Text = tab.Name,
		TextSize = 22,
		Parent = page,
	})
	if opts.Desc then
		label({
			Position = UDim2.fromOffset(24, 44),
			Size = UDim2.new(1, -260, 0, 16),
			Text = opts.Desc,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextColor3 = Theme.Muted,
			Parent = page,
		})
	end

	local topOff = opts.Desc and 70 or 58
	tab._topOff = topOff
	local scroll = create("ScrollingFrame", {
		Position = UDim2.fromOffset(0, topOff),
		Size = UDim2.new(1, 0, 1, -topOff),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Accent,
		ScrollBarImageTransparency = 0.5,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = page,
	})
	padding(scroll, 24, 24, 2, 24)
	create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8), Parent = scroll })
	tab.List = scroll

	local emptyWrap = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -10),
		Size = UDim2.fromOffset(200, 70),
		BackgroundTransparency = 1,
		Parent = page,
	})
	tab._emptyWrap = emptyWrap
	local emptyIco = create("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(26, 26),
		BackgroundTransparency = 1,
		ImageColor3 = Theme.Muted,
		ImageTransparency = 0.4,
		ScaleType = Enum.ScaleType.Fit,
		Parent = emptyWrap,
	})
	setImage(emptyIco, opts.Icon or "layout-grid")
	label({
		Position = UDim2.fromOffset(0, 36),
		Size = UDim2.new(1, 0, 0, 16),
		Text = opts.EmptyText or "Nothing here yet",
		TextSize = 13,
		FontFace = Fonts.Regular,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = emptyWrap,
	})

	local function checkEmpty()
		if tab._columnsWrap then
			emptyWrap.Visible = false
			return
		end
		local count = 0
		for _, ch in ipairs(scroll:GetChildren()) do
			if ch:IsA("GuiObject") then count += 1 end
		end
		emptyWrap.Visible = count == 0
	end
	scroll.ChildAdded:Connect(checkEmpty)
	scroll.ChildRemoved:Connect(checkEmpty)
	checkEmpty()

	local lblX = hasIcon and 36 or 14
	btn.MouseEnter:Connect(function()
		tween(tab._label, { Position = UDim2.fromOffset(lblX + 3, 0) }, 0.2)
		if self.CurrentTab ~= tab then
			tween(btn, { BackgroundTransparency = 0.4 }, 0.12)
			tween(bst, { Transparency = 0.5 }, 0.12)
		end
	end)
	btn.MouseLeave:Connect(function()
		tween(tab._label, { Position = UDim2.fromOffset(lblX, 0) }, 0.25)
		if self.CurrentTab ~= tab then
			tween(btn, { BackgroundTransparency = 1 }, 0.2)
			tween(bst, { Transparency = 1 }, 0.2)
		end
	end)
	btn.MouseButton1Click:Connect(function() self:SelectTab(tab) end)
	tab._stroke = bst

	if not self._introDone then btn.Visible = false end
	table.insert(self.Tabs, tab)
	if #self.Tabs == 1 then
		task.defer(function() self:SelectTab(tab) end)
	end
	return tab
end

WindowClass.CreateTab = WindowClass.Tab

function WindowClass:Dialog(opts)
	opts = normalizeOpts(opts, { Text = "Content", Message = "Content" })
	if self._dialog then self._dialog.Close() end
	local pad = 18
	local backdrop = create("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 40,
		Parent = self.Body,
	})
	local box = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 10),
		Size = UDim2.fromOffset(300, 120),
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 41,
		Parent = backdrop,
	})
	corner(box, UDim.new(0, 10))
	local boxStroke = stroke(box, Theme.Stroke, 1)
	local boxScale = create("UIScale", { Scale = 0.94, Parent = box })

	local fadeItems, titleOff = {}, 0
	if opts.Icon then
		local h, ico = createIcon(box, opts.Icon, Theme.Accent, UDim2.new(0, pad, 0, pad + 9))
		ico.ImageTransparency = 1
		h.ZIndex = 42
		ico.ZIndex = 42
		table.insert(fadeItems, { ico, "ImageTransparency", 0 })
		titleOff = 24
	end
	local titleLbl = label({
		Position = UDim2.fromOffset(pad + titleOff, pad),
		Size = UDim2.new(1, -(pad * 2 + titleOff), 0, 18),
		Text = opts.Title or "Are you sure?",
		TextSize = 15,
		TextTransparency = 1,
		ZIndex = 42,
		Parent = box,
	})
	table.insert(fadeItems, { titleLbl, "TextTransparency", 0 })

	local bodyH = 0
	if opts.Content then
		local bodyLbl = label({
			Position = UDim2.fromOffset(pad, pad + 24),
			Size = UDim2.new(1, -pad * 2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = opts.Content,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextColor3 = Theme.Muted,
			TextWrapped = true,
			TextTransparency = 1,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 42,
			Parent = box,
		})
		table.insert(fadeItems, { bodyLbl, "TextTransparency", 0 })
		bodyH = math.max(bodyLbl.TextBounds.Y, 16) + 6
		bodyLbl:GetPropertyChangedSignal("TextBounds"):Connect(function()
			local nh = math.max(bodyLbl.TextBounds.Y, 16) + 6
			if nh ~= bodyH then
				bodyH = nh
				box.Size = UDim2.fromOffset(300, pad + 24 + bodyH + 12 + 34 + pad)
				local row = box:FindFirstChild("ButtonRow")
				if row then row.Position = UDim2.fromOffset(pad, pad + 24 + bodyH + 12) end
			end
		end)
	end

	local row = create("Frame", {
		Name = "ButtonRow",
		Position = UDim2.fromOffset(pad, pad + 24 + bodyH + 12),
		Size = UDim2.new(1, -pad * 2, 0, 34),
		BackgroundTransparency = 1,
		ZIndex = 42,
		Parent = box,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = row,
	})
	box.Size = UDim2.fromOffset(300, pad + 24 + bodyH + 12 + 34 + pad)

	local api, closed = {}, false
	function api.Close()
		if closed then return end
		closed = true
		if self._dialog == api then self._dialog = nil end
		tween(backdrop, { BackgroundTransparency = 1 }, 0.18)
		tween(box, { BackgroundTransparency = 1, Position = UDim2.new(0.5, 0, 0.5, 8) }, 0.18, Enum.EasingStyle.Quint)
		tween(boxScale, { Scale = 0.96 }, 0.18, Enum.EasingStyle.Quint)
		tween(boxStroke, { Transparency = 1 }, 0.12)
		for _, item in ipairs(fadeItems) do tween(item[1], { [item[2]] = 1 }, 0.12) end
		task.delay(0.2, function() backdrop:Destroy() end)
	end

	for i, b in ipairs(opts.Buttons or {}) do
		local isPri = b.Variant == "Primary"
		local btn = create("TextButton", {
			Size = UDim2.fromOffset(0, 34),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = isPri and Theme.Accent or Theme.Surface2,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ClipsDescendants = true,
			LayoutOrder = i,
			ZIndex = 43,
			Parent = row,
		})
		corner(btn, UDim.new(0, 7))
		local bst = stroke(btn, isPri and Theme.Accent or Theme.Stroke, 1)
		padding(btn, 14, 14)
		local blbl = label({
			Size = UDim2.new(0, 0, 1, 0),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = b.Title or b.Name or "OK",
			TextSize = 13,
			TextColor3 = isPri and Theme.AccentDark or Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTransparency = 1,
			ZIndex = 44,
			Parent = btn,
		})
		local bgT = isPri and 0.08 or 0
		local stT = isPri and 0.35 or 0
		table.insert(fadeItems, { btn, "BackgroundTransparency", bgT })
		table.insert(fadeItems, { bst, "Transparency", stT })
		table.insert(fadeItems, { blbl, "TextTransparency", 0 })
		btn.MouseEnter:Connect(function()
			if closed then return end
			if isPri then
				tween(btn, { BackgroundTransparency = 0 }, 0.12)
				tween(bst, { Transparency = 0 }, 0.12)
			else
				tween(bst, { Color = Theme.StrokeHover }, 0.12)
			end
		end)
		btn.MouseLeave:Connect(function()
			if closed then return end
			if isPri then
				tween(btn, { BackgroundTransparency = bgT }, 0.2)
				tween(bst, { Transparency = stT }, 0.2)
			else
				tween(bst, { Color = Theme.Stroke }, 0.2)
			end
		end)
		btn.MouseButton1Click:Connect(function()
			api.Close()
			safeCall(b.Callback)
		end)
	end

	if opts.CloseOnBackdrop ~= false then
		backdrop.MouseButton1Click:Connect(function()
			api.Close()
			safeCall(opts.OnCancel)
		end)
	end

	self._dialog = api
	tween(backdrop, { BackgroundTransparency = 0.45 }, 0.25)
	tween(box, { BackgroundTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) }, 0.3, Enum.EasingStyle.Quint)
	tween(boxStroke, { Transparency = 0 }, 0.25)
	tween(boxScale, { Scale = 1 }, 0.4, Enum.EasingStyle.Back)
	for _, item in ipairs(fadeItems) do tween(item[1], { [item[2]] = item[3] }, 0.25) end
	return api
end

function WindowClass:Confirm(opts)
	opts = normalizeOpts(opts, { Text = "Content", Message = "Content" })
	return self:Dialog({
		Title = opts.Title or "Are you sure?",
		Content = opts.Content,
		Icon = opts.Icon,
		OnCancel = opts.OnCancel,
		Buttons = {
			{ Title = opts.CancelText or "Cancel", Callback = opts.OnCancel },
			{ Title = opts.ConfirmText or "Confirm", Variant = "Primary", Callback = opts.Callback },
		},
	})
end

function WindowClass:_placeIndicator(tab)
	local ind = self.Indicator
	local sc = self.Scale.Scale
	local y = (tab._button.AbsolutePosition.Y - self.TabList.AbsolutePosition.Y + tab._button.AbsoluteSize.Y / 2) / sc
	if not ind.Visible then
		ind.Visible = true
		ind.Position = UDim2.fromOffset(6, y)
		ind.Size = UDim2.fromOffset(3, 0)
	end
	tween(ind, { Position = UDim2.fromOffset(6, y), Size = UDim2.fromOffset(3, 18) }, 0.35, Enum.EasingStyle.Back)
end

function WindowClass:_applySearch(rawQuery)
	local q = string.lower((rawQuery or ""):match("^%s*(.-)%s*$"))
	self._searchQuery = q

	for _, tab in ipairs(self.Tabs) do
		if tab ~= self.Home then
			local matchCount = 0
			if q == "" then
				for _, item in ipairs(tab._searchItems or {}) do
					if item.Card and item.Card.Parent then item.Card.Visible = true end
				end
				for _, grp in ipairs(tab._groups or {}) do
					if grp._box and grp._box.Parent then grp._box.Visible = true end
				end
				matchCount = 1
			else
				local groupHasMatch = {}
				for _, grp in ipairs(tab._groups or {}) do
					if string.lower(grp.Name or ""):find(q, 1, true) then
						groupHasMatch[grp] = "all"
						matchCount += 1
					end
				end
				for _, item in ipairs(tab._searchItems or {}) do
					if item.Card and item.Card.Parent then
						local forceShow = item.Group and groupHasMatch[item.Group] == "all"
						local matches = (not item.IsSection) and (item.Text:find(q, 1, true) ~= nil)
						item.Card.Visible = forceShow or matches
						if matches then
							matchCount += 1
							if item.Group then groupHasMatch[item.Group] = true end
						end
					end
				end
				for _, grp in ipairs(tab._groups or {}) do
					if grp._box and grp._box.Parent then
						local vis = groupHasMatch[grp] ~= nil
						grp._box.Visible = vis
						if vis and grp.Collapsed and grp.SetCollapsed then
							grp:SetCollapsed(false)
						end
					end
				end
			end

			local alpha = (tab == self.CurrentTab or q == "" or matchCount > 0) and 0 or 0.55
			tween(tab._label, { TextTransparency = alpha }, 0.15)
			if tab._icon then tween(tab._icon, { ImageTransparency = alpha }, 0.15) end
		end
	end
end

function WindowClass:SelectTab(tab)
	if self.CurrentTab == tab then return end
	local prev = self.CurrentTab
	self.CurrentTab = tab
	if prev then
		tween(prev._button, { BackgroundTransparency = 1 }, 0.2)
		tween(prev._stroke, { Transparency = 1 }, 0.2)
		tween(prev._label, { TextColor3 = Theme.Muted }, 0.2)
		if prev._icon then tween(prev._icon, { ImageColor3 = Theme.Muted }, 0.2) end
		local pp = prev._page
		tween(pp, { GroupTransparency = 1, Position = UDim2.fromOffset(0, -10) }, 0.18)
		task.delay(0.18, function()
			if self.CurrentTab ~= prev then pp.Visible = false end
		end)
	end
	tween(tab._button, { BackgroundTransparency = 0 }, 0.2)
	tween(tab._stroke, { Transparency = 0 }, 0.2)
	tween(tab._label, { TextColor3 = Theme.Text }, 0.2)
	if tab._icon then tween(tab._icon, { ImageColor3 = Theme.Accent }, 0.2) end
	self:_placeIndicator(tab)
	if self._searchWrap then
		self._searchWrap.Visible = (tab ~= self.Home)
	end
	if self._searchQuery and self._searchQuery ~= "" then
		self:_applySearch(self._searchQuery)
	else
		tween(tab._label, { TextTransparency = 0 }, 0.15)
		if tab._icon then tween(tab._icon, { ImageTransparency = 0 }, 0.15) end
	end
	local np = tab._page
	np.Position = UDim2.fromOffset(0, 14)
	np.Visible = true
	tween(np, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.32, Enum.EasingStyle.Quint)
end

function WindowClass:Toggle(open)
	if not self._introDone then return end
	if open == nil then open = not self.Open end
	if open == self.Open then return end
	self.Open = open
	if open then
		self.Root.Visible = true
		tween(self.Scale, { Scale = self._fitScale or 1 }, 0.4, Enum.EasingStyle.Back)
		tween(self.Body, { GroupTransparency = 0 }, 0.25)
		tween(self.BodyStroke, { Transparency = 0 }, 0.25)
		tween(self.Shadow, { ImageTransparency = 0.55 }, 0.3)
	else
		tween(self.Scale, { Scale = (self._fitScale or 1) * 0.94 }, 0.2, Enum.EasingStyle.Quint)
		tween(self.Body, { GroupTransparency = 1 }, 0.16)
		tween(self.BodyStroke, { Transparency = 1 }, 0.12)
		tween(self.Shadow, { ImageTransparency = 1 }, 0.16)
		task.delay(0.2, function()
			if not self.Open then self.Root.Visible = false end
		end)
	end
end

function WindowClass:SetKeepOnScreen(enabled)
	self.KeepOnScreen = enabled ~= false
	if self.KeepOnScreen then self:_clampToScreen() end
end

function WindowClass:SetKeybind(kc)
	self.Keybind = kc
	self._keyChipLabel.Text = formatKey(kc)
end

function WindowClass:Notify(opts)
	opts = normalizeOpts(opts, { Text = "Content", Message = "Content", Image = "Icon" })
	local dur = opts.Duration or 4
	local statusColor = ({
		Success = Theme.Success,
		Warning = Theme.Warning,
		Error   = Theme.Error,
	})[opts.Type] or Theme.Accent

	self._notifyOrder += 1
	local slot = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = self._notifyOrder,
		Parent = self.NotifyHolder,
	})
	local slider = create("Frame", {
		Position = UDim2.fromOffset(320, 0),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = slot,
	})
	local sh = create("ImageLabel", {
		Position = UDim2.fromOffset(-20, -20),
		Size = UDim2.new(1, 40, 1, 40),
		BackgroundTransparency = 1,
		Image = Assets.Shadow,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 1,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		ZIndex = 0,
		Parent = slider,
	})
	local card = create("CanvasGroup", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = slider,
	})
	addBackdropGradient(card, Color3.fromRGB(30, 32, 38), Color3.fromRGB(16, 16, 20), Color3.fromRGB(11, 11, 14), 135, UDim.new(0, 10))
	corner(card, UDim.new(0, 10))
	local cst = stroke(card, Theme.Stroke)
	addTopHighlight(card)
	addCloudGlow(card, UDim2.fromOffset(260, 120), UDim2.new(1, -10, 0, -10), 0.90, 90)

	local inner = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	})
	padding(inner, 16, 16, 14, 22)

	local titleX = 0
	if opts.Icon then
		createIcon(inner, opts.Icon, statusColor, UDim2.new(0, 0, 0, 8))
		titleX = 24
	else
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0, 8),
			Size = UDim2.fromOffset(6, 6),
			BackgroundColor3 = statusColor,
			BorderSizePixel = 0,
			Parent = inner,
		})
		corner(dot, UDim.new(1, 0))
		titleX = 14
	end

	--// Crisp white title (clean contrast, no neon text)
	label({
		Position = UDim2.fromOffset(titleX, 0),
		Size = UDim2.new(1, -28 - titleX, 0, 16),
		Text = opts.Title or "Notification",
		TextSize = 14,
		TextColor3 = Theme.Text,
		Parent = inner,
	})

	local closeBtn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 6, 0, -5),
		Size = UDim2.fromOffset(24, 24),
		BackgroundTransparency = 1,
		Text = "×",
		TextColor3 = Theme.Muted,
		TextSize = 22,
		FontFace = Fonts.Medium,
		AutoButtonColor = false,
		Parent = inner,
	})
	closeBtn.MouseEnter:Connect(function() tween(closeBtn, { TextColor3 = Theme.Text }, 0.15) end)
	closeBtn.MouseLeave:Connect(function() tween(closeBtn, { TextColor3 = Theme.Muted }, 0.2) end)

	if opts.Content then
		label({
			Position = UDim2.fromOffset(titleX, 21),
			Size = UDim2.new(1, -titleX, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Text = opts.Content,
			TextSize = 13,
			FontFace = Fonts.Regular,
			TextColor3 = Theme.Muted,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.None,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = inner,
		})
	end

	local barTrack = create("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -8),
		Size = UDim2.new(1, -32, 0, 2),
		BackgroundColor3 = Theme.Surface3,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = card,
	})
	corner(barTrack, UDim.new(1, 0))
	local barFill = create("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = statusColor,
		BorderSizePixel = 0,
		Parent = barTrack,
	})
	corner(barFill, UDim.new(1, 0))

	tween(slider, { Position = UDim2.fromOffset(0, 0) }, 0.5, Enum.EasingStyle.Back)
	tween(card, { GroupTransparency = 0 }, 0.3)
	tween(sh, { ImageTransparency = 0.55 }, 0.4)
	tween(barFill, { Size = UDim2.fromScale(0, 1) }, dur, Enum.EasingStyle.Linear)

	local dismissed = false
	local function dismiss()
		if dismissed then return end
		dismissed = true
		for i, fn in ipairs(self._toasts) do
			if fn == dismiss then table.remove(self._toasts, i) break end
		end
		tween(slider, { Position = UDim2.fromOffset(320, 0) }, 0.3, Enum.EasingStyle.Quint)
		tween(card, { GroupTransparency = 1 }, 0.2)
		tween(cst, { Transparency = 1 }, 0.15)
		tween(sh, { ImageTransparency = 1 }, 0.2)
		task.delay(0.3, function() slot:Destroy() end)
	end

	task.delay(dur, dismiss)
	closeBtn.MouseButton1Click:Connect(dismiss)
	table.insert(self._toasts, dismiss)
	while #self._toasts > self.MaxNotifications do
		local oldest = table.remove(self._toasts, 1)
		oldest()
	end
	return { Dismiss = dismiss }
end

function WindowClass:Destroy()
	if self._destroyed then return end
	self._destroyed = true
	for i, w in ipairs(Airflow.Windows) do
		if w == self then table.remove(Airflow.Windows, i) break end
	end
	for _, c in ipairs(self._connections) do c:Disconnect() end
	self._connections = {}
	tween(self.Scale, { Scale = 0.9 }, 0.2)
	tween(self.Body, { GroupTransparency = 1 }, 0.2)
	tween(self.BodyStroke, { Transparency = 1 }, 0.12)
	tween(self.Shadow, { ImageTransparency = 1 }, 0.2)
	task.delay(0.22, function() self.Gui:Destroy() end)
end

return Airflow
