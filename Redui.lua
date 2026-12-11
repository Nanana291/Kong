--!strict
-- RedUi • client-side Roblox ModuleScript
-- require(module):CreateWindow({...}) or :CreateReferenceDemo(). Importing mounts nothing.
-- Values are owned by controllers. SetValue(v, true) still updates dependencies and flags.
-- Persistence is optional; Save(id, record), Load(id), Delete(id), and List() run on the client.
-- Adapter records are {Id, Name, CreatedAt, Data=window:ExportConfig()}; bridge to your own
-- trusted storage if needed. The default is session memory, with no network or disk access.
-- OnCreate(name, proposed), OnLoad(id, record), OnDelete(id, record), and OnRename(id, name, record)
-- can return false to veto. A duration of 0 keeps a notification visible until dismissed.
-- GetAlpha uses opacity (0 = transparent); RGBA HEX appends the corresponding byte.
-- Destroyed controllers return false/nil or an empty collection and deliberately do not remount.

export type Connection = { Connected: boolean, Disconnect: (self: Connection) -> () }
export type OptionValue = string | number | boolean | EnumItem
export type Option = OptionValue | { Value: OptionValue, Label: string?, Disabled: boolean? }
export type ControlOptions<T> = {
	Name: string?, Description: string?, Tooltip: string?, Flag: string?, Default: T?,
	Value: T?, Order: number?, Disabled: boolean?, Visible: boolean?,
	SearchAliases: { string }?, Callback: ((T) -> ())?,
}
export type Component = {
	SetVisible: (self: Component, visible: boolean) -> boolean, IsVisible: (self: Component) -> boolean,
	SetDisabled: (self: Component, disabled: boolean) -> boolean, IsDisabled: (self: Component) -> boolean,
	SetName: (self: Component, name: string) -> boolean, GetName: (self: Component) -> string?,
	SetDescription: (self: Component, description: string?) -> boolean, GetDescription: (self: Component) -> string?,
	SetTooltip: (self: Component, tooltip: string?) -> boolean, GetTooltip: (self: Component) -> string?,
	SetOrder: (self: Component, order: number) -> boolean, GetOrder: (self: Component) -> number?,
	GetInstance: (self: Component) -> GuiObject?, IsDestroyed: (self: Component) -> boolean,
	Destroy: (self: Component) -> (),
}
export type ValueController<T> = Component & {
	GetValue: (self: ValueController<T>) -> T?,
	SetValue: (self: ValueController<T>, value: T, silent: boolean?) -> boolean,
	SetDefault: (self: ValueController<T>, value: T) -> boolean,
	GetDefault: (self: ValueController<T>) -> T?,
	Reset: (self: ValueController<T>, silent: boolean?) -> boolean,
	OnChanged: (self: ValueController<T>, callback: (T) -> ()) -> Connection,
}
export type ConfigRecord = { Id: string, Name: string, CreatedAt: string?, Data: { [string]: any }? }
export type PersistenceAdapter = {
	Save: ((id: string, record: ConfigRecord) -> boolean?)?,
	Load: ((id: string) -> (ConfigRecord | { [string]: any })?)?,
	Delete: ((id: string) -> boolean?)?,
	List: (() -> { ConfigRecord })?,
}
export type WindowOptions = {
	Id: string?, Name: string?, Title: string?, Parent: PlayerGui?, Size: Vector2 | UDim2?,
	Position: Vector2?, Scale: number?, Accent: Color3?, Theme: { [string]: Color3 }?,
	AnimationsEnabled: boolean?, AnimationSpeed: number?, Resizable: boolean?, Search: boolean?,
	Touch: boolean?, Visible: boolean?, Settings: boolean?, Launcher: boolean?, DisplayOrder: number?,
	Development: boolean?, PersistenceAdapter: PersistenceAdapter?, ToggleKey: EnumItem?,
	Icon: string?, ProfileIcon: string?, OnProfile: ((any) -> ())?,
}
export type SliderOptions = ControlOptions<number> & {
	Min: number?, Max: number?, Increment: number?, Prefix: string?, Suffix: string?,
	Format: ((number) -> string)?,
}
export type DropdownOptions = ControlOptions<OptionValue> & {
	Values: { Option }?, Placeholder: string?, Searchable: boolean?, AllowEmpty: boolean?,
}
export type ColorOptions = ControlOptions<Color3> & { Alpha: number?, AllowAlpha: boolean?, OpenPicker: boolean? }
export type NotificationOptions = {
	Title: string?, Description: string?, Type: string?, Duration: number?, ActionText: string?,
	Action: (() -> ())?, OnClosed: ((string) -> ())?, Window: any?,
}

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")

local G = {
	Width = 780, Height = 526, MinWidth = 286, MinHeight = 188, MaxWidth = 1160, MaxHeight = 860,
	Edge = 10, Rail = 74, Header = 50, Selector = 180, Logo = 40, Nav = 16, NavStep = 55, Profile = 35,
	Outer = 11, Well = 7, FieldRadius = 4, PopupRadius = 5,
	BodyX = 10, BodyY = 10, ScrollGutter = 27, ColumnGap = 9, SectionGap = 10,
	SectionHead = 36, SectionPad = 12, SectionLead = 5, SectionEnd = 10,
	Row = 27, FieldRow = 60, Field = 30, FieldLabel = 23, ToggleWidth = 25, ToggleHeight = 14,
	ToggleThumb = 10, SliderHeight = 14, SliderThumb = 12, SliderFraction = 0.45,
	Pocket = 29, Swatch = 10, Gap = 8, Pad = 10, FieldInset = 10, Bar = 6,
	PopupRow = 30, PopupMargin = 8, PopupGap = 5, PopupMaxRows = 7,
	PickerWidth = 164, PickerHead = 31, PickerSV = 122, PickerHue = 9, PickerAlpha = 9,
	PickerHex = 31, PickerGap = 8, Sharp = 2,
	ConfigRow = 65, ConfigGap = 9, ConfigAction = 34, ConfigHeader = 50, ConfigField = 165,
	HudHeight = 60, HudGap = 24, HudMinGap = 5, HudPad = 18, HudEdge = 20, HudList = 200,
	ToastWidth = 335, ToastHeight = 60, ToastIconWell = 60, ToastGap = 12, ToastEdge = 18,
	TouchTarget = 44, DrawerAt = 566, SplitAt = 591, SplitTouchAt = 646, ScreenPad = 8,
	ScaleMin = 0.75, ScaleMax = 2, DragSlop = 5, GestureSlop = 8,
	TooltipDelay = 0.42, LongPress = 0.50, Swipe = 49, TooltipMax = 275, ScrollSettle = 0.32,
	T = { Title = 12, Body = 11, Section = 12, Small = 11, Hud = 12, ControlValue = 11 },
}
local CL = Color3.fromRGB
local Palette = {
	Background = CL(17,16,21), Sidebar = CL(18,17,22), Content = CL(17,16,21), Surface = CL(20,19,24),
	SurfaceRaised = CL(23,22,27), Field = CL(27,26,32), Popup = CL(25,24,30), Overlay = CL(9,8,12),
	Stroke = CL(28,28,33), Divider = CL(27,28,33), Track = CL(27,26,32), Thumb = CL(252,251,251),
	TextPrimary = CL(235,233,237), TextSecondary = CL(155,153,162), TextMuted = CL(94,93,103),
	TextDisabled = CL(69,68,77), Icon = CL(107,106,116), NavSelected = CL(21,21,26),
	Accent = CL(255,94,96), Warning = CL(232,151,171), Error = CL(238,124,149),
	Success = CL(131,202,159), Info = CL(198,194,236), Ink = CL(17,20,25),
}
local Timing = {
	Hover = {0.10, Enum.EasingStyle.Sine}, Press = {0.10, Enum.EasingStyle.Quad},
	Toggle = {0.12, Enum.EasingStyle.Quad}, Slider = {0.10, Enum.EasingStyle.Quad},
	Page = {0.17, Enum.EasingStyle.Quart}, Dropdown = {0.13, Enum.EasingStyle.Quart},
	Popup = {0.15, Enum.EasingStyle.Quart}, Picker = {0.16, Enum.EasingStyle.Quart},
	Notification = {0.20, Enum.EasingStyle.Quart}, HUD = {0.18, Enum.EasingStyle.Quart},
	Window = {0.19, Enum.EasingStyle.Quart}, Drawer = {0.18, Enum.EasingStyle.Quart},
	Accent = {0.18, Enum.EasingStyle.Sine},
}
local FONT = Font.fromEnum(Enum.Font.Gotham)
local MEDIUM = Font.fromEnum(Enum.Font.GothamMedium)
local FULL = UDim2.fromScale(1, 1)
local ZERO = UDim2.fromOffset(0, 0)
local V0 = Vector2.zero
local MOUSE = Enum.UserInputType.MouseButton1
local TOUCH = Enum.UserInputType.Touch
local KEY = Enum.KeyCode
local ROOT_NAME = "RedUi_Client"
local U: { [string]: any } = {}
local P: { [string]: any } = {}
local Motion: { [string]: any } = {}
local Controls: { [string]: any } = {}

function U.class(base: any?): any
	local t = {}
	t.__index = t
	if base then setmetatable(t, { __index = base }) end
	return t
end
function U.finite(v: unknown): boolean
	return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
function U.string(v: unknown, fallback: string?): string
	return if type(v) == "string" then v else (fallback or "")
end
function U.clone(v: any): any
	if type(v) ~= "table" then return v end
	local result = {}
	for k, item in pairs(v) do result[k] = U.clone(item) end
	return result
end
function U.equal(a: any, b: any): boolean
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	if #a ~= #b then return false end
	for i, v in ipairs(a) do if not U.equal(v, b[i]) then return false end end
	return true
end
function U.try(owner: any, stage: string, fn: any, ...: any): (boolean, ...any)
	if type(fn) ~= "function" then return true end
	local ok, a, b, c = xpcall(fn, debug.traceback, ...)
	if not ok then
		warn(string.format("[RedUi/%s %s] %s: %s", owner._kind or "Library", owner._name or "", stage, tostring(a)))
	end
	return ok, a, b, c
end
function U.warn(owner: any, message: string): boolean
	local w = owner._win or owner
	if w._dev ~= false then
		warn(string.format("[RedUi/%s %s] %s", owner._kind or "Library", owner._name or "", message))
	end
	return false
end
function U.new(class: string, parent: Instance?, p: { [string]: any }?): any
	local i = Instance.new(class) :: any
	if p then for k, v in pairs(p) do i[k] = v end end
	if parent then i.Parent = parent end
	return i
end
function U.table(v: unknown): any
	return if type(v) == "table" then v else {}
end
function U.array(v: unknown): boolean
	if type(v) ~= "table" then return false end
	local n = #v
	for k in pairs(v) do
		if type(k) ~= "number" or k % 1 ~= 0 or k < 1 or k > n then return false end
	end
	for i = 1, n do if v[i] == nil then return false end end
	return true
end
function U.visible(i: Instance?, stop: Instance?): boolean
	if not i or not i.Parent then return false end
	while i and i ~= stop do
		if i:IsA("GuiObject") and not i.Visible then return false end
		if i:IsA("LayerCollector") and not i.Enabled then return false end
		i = i.Parent
	end
	return stop == nil or i == stop
end
function U.compact(s: string, limit: number?): string
	if limit == nil or limit < 0 then return s end
	local good, stop = pcall(utf8.offset, s, limit + 1)
	if good then return if stop then string.sub(s, 1, stop - 1) else s end
	return string.sub(s, 1, limit)
end
function U.trim(s: string): string
	return (string.gsub(s, "^%s*(.-)%s*$", "%1"))
end
function U.xy(input: InputObject): Vector2
	return Vector2.new(input.Position.X, input.Position.Y)
end
function U.full(w: number, h: number): UDim2
	return UDim2.fromOffset(w,h)
end
function U.snap(value: number, lo: number, hi: number, step: number): number
	local v = math.clamp(value, lo, hi)
	if v == lo or v == hi then return v end
	local n = (v - lo) / step
	if n == math.huge then return v end
	local rounded = math.clamp(lo + math.floor(n + 0.5) * step, lo, hi)
	if math.abs(hi - v) < math.abs(rounded - v) then return hi end
	-- Remove arithmetic tails so flag equality and numeric labels agree.
	local stable = tonumber(string.format("%.14g", rounded))
	return math.clamp(stable or rounded, lo, hi)
end
function U.fraction(value: number, lo: number, hi: number): number
	return if hi == lo then 0 else math.clamp((value - lo) / (hi - lo), 0, 1)
end
function U.snapRange(lo: unknown, hi: unknown): boolean
	return U.finite(lo) and U.finite(hi) and (lo :: number) <= (hi :: number) and U.finite((hi :: number) - (lo :: number))
end

local Scope = U.class()
function Scope.new(parent: any?): any
	local self = setmetatable({ _items = {}, _dead = false, _parent = parent }, Scope)
	if parent then parent:Put(self, function() self:Destroy() end) end
	return self
end
function Scope:Put(key: any, clean: () -> ()): any
	self:Remove(key)
	if self._dead then clean() else self._items[key] = clean end
	return key
end
function Scope:Drop(key: any)
	self._items[key] = nil
end
function Scope:Remove(key: any)
	local f = self._items[key]
	self._items[key] = nil
	if f then f() end
end
function Scope:Give(obj: Instance): Instance
	self:Put(obj, function() obj:Destroy() end)
	return obj
end
function Scope:Connect(ev: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
	local c = ev:Connect(function(...) if not self._dead then fn(...) end end)
	self:Put(c, function() c:Disconnect() end)
	return c
end
function Scope:After(name: any, seconds: number, fn: () -> ())
	if self._dead then return end
	local thread: thread
	local function run()
		self:Drop(name)
		if not self._dead then fn() end
	end
	thread = if seconds <= 0 then task.defer(run) else task.delay(seconds, run)
	self:Put(name, function()
		if coroutine.status(thread) == "suspended" then pcall(task.cancel, thread) end
	end)
end
function Scope:Destroy()
	if self._dead then return end
	self._dead = true
	if self._parent then self._parent:Drop(self); self._parent = nil end
	local items = self._items
	self._items = {}
	for _, fn in pairs(items) do
		local ok, err = pcall(fn)
		if not ok then warn("[RedUi cleanup] " .. tostring(err)) end
	end
end

local Signal = U.class()
function Signal.new(scope: any, owner: any, stage: string): any
	local self = setmetatable({ _list = {}, _owner = owner, _stage = stage, _dead = false }, Signal)
	scope:Put(self, function() self:Destroy() end)
	return self
end
function Signal:Connect(fn: any): Connection
	local signal = self
	local c: any = { Connected = not self._dead and type(fn) == "function", _fn = fn }
	function c:Disconnect()
		if not self.Connected then return end
		self.Connected, self._fn = false, nil
		local at = table.find(signal._list, self)
		if at then table.remove(signal._list, at) end
	end
	if c.Connected then table.insert(self._list, c) end
	return c
end
function Signal:Once(fn: (...any) -> ()): Connection
	local c: Connection
	c = self:Connect(function(...)
		c:Disconnect()
		fn(...)
	end)
	return c
end
function Signal:_emit(request: boolean, ...: any): (boolean, any)
	if self._dead then return false, nil end
	local response = nil
	for _, c in ipairs(table.clone(self._list)) do
		if self._dead then break end
		if c.Connected then
			local ok, value = U.try(self._owner, self._stage, c._fn, ...)
			if request and (not ok or value == false) then return false, nil end
			if value ~= nil then response = value end
		end
	end
	return true, response
end
function Signal:Fire(...: any)
	self:_emit(false,...)
end
function Signal:Request(...: any): (boolean, any)
	return self:_emit(true,...)
end
function Signal:Destroy()
	if self._dead then return end
	self._dead = true
	for _, c in ipairs(self._list) do c.Connected, c._fn = false, nil end
	table.clear(self._list)
	self._owner = nil
end

function Motion.seconds(w: any, kind: string): number
	if not w._animations or w._speed == 0 or GuiService.ReducedMotionEnabled then return 0 end
	return Timing[kind][1] / math.max(w._speed, 0.1)
end
function Motion.change(w: any, scope: any, obj: Instance, kind: string, props: { [string]: any }, done: (() -> ())?, instant: boolean?)
	local current = w._motions[obj]
	if current then current(false) end
	local duration = if instant then 0 else Motion.seconds(w, kind)
	local function apply()
		for k, v in pairs(props) do (obj :: any)[k] = v end
	end
	if scope._dead then return end
	if duration == 0 then
		apply()
		if done then done() end
		return
	end
	local tween = TweenService:Create(obj, TweenInfo.new(duration, Timing[kind][2], Enum.EasingDirection.Out), props)
	local key = {}
	local conn: RBXScriptConnection
	local stopped=false
	local function stop(finish: boolean, completed: boolean?)
		if stopped then return end
		stopped=true
		w._motions[obj] = nil
		scope:Drop(key)
		conn:Disconnect()
		if not completed then tween:Cancel() end
		tween:Destroy()
		if finish and not scope._dead then
			if not completed then apply() end
			if done then done() end
		end
	end
	w._motions[obj] = stop
	conn = tween.Completed:Connect(function(state)
		stop(state == Enum.PlaybackState.Completed, true)
	end)
	scope:Put(key, function() stop(false) end)
	tween:Play()
end
function Motion.flush(w: any)
	for _, stop in pairs(table.clone(w._motions)) do stop(true) end
end

function P.theme(base: any, accent: Color3): any
	local t = table.clone(base)
	t.Accent = accent
	t.AccentBright = accent:Lerp(t.Thumb, 0.12)
	t.AccentDark = accent:Lerp(t.Content, 0.46)
	t.AccentMuted = t.Track:Lerp(accent, 0.14)
	t.AccentHover = t.Field:Lerp(accent, 0.26)
	t.Scroll = t.Track:Lerp(accent, 0.06)
	t.ScrollHot = accent:Lerp(t.Track,0.26)
	t.Focus = accent:Lerp(t.Thumb, 0.24)
	local h,s,v=accent:ToHSV()
	local lead=if s<0.05 then accent else Color3.fromHSV((h-0.014)%1,math.min(1,s*1.065),v*0.94)
	t.SliderColor = ColorSequence.new(lead, lead:Lerp(t.Content,0.44))
	t.DisabledSlider = ColorSequence.new(t.TextDisabled)
	t.NavGlyph = t.TextPrimary:Lerp(accent,0.11)
	return t
end
function P.binding(w: any, scope: any, i: Instance, prop: string, token: any): any
	local properties = w._binds[i]
	if not properties then
		properties = {}
		w._binds[i] = properties
		scope:Put(properties, function()
			local stop = w._motions[i]; if stop then stop(false) end
			w._binds[i] = nil
		end)
	end
	properties[prop] = token
	return if type(token) == "string" then w._theme[token] else token
end
function P.paint(w: any, scope: any, i: Instance, prop: string, token: any)
	local v=P.binding(w,scope,i,prop,token)
	if (i :: any)[prop] ~= v then (i :: any)[prop] = v end
end
function P.tint(w: any,s: any,i: GuiObject,token: string,kind: string,animate: boolean?)
	local v=P.binding(w,s,i,"BackgroundColor3",token)
	if i.BackgroundColor3~=v or w._motions[i] then
		Motion.change(w,s,i,kind,{BackgroundColor3=v},nil,not animate)
	end
end
function P.themeRefresh(w: any, animate: boolean?)
	for i, props in pairs(w._binds) do
		local move = nil
		for prop, token in pairs(props) do
			local v = if type(token) == "string" then w._theme[token] else token
			if (i :: any)[prop] ~= v then
				if animate and typeof(v) == "Color3" then
					move = move or {}
					move[prop] = v
				else
					(i :: any)[prop] = v
				end
			end
		end
		if move then Motion.change(w, w._scope, i, "Accent", move) end
	end
end
function P.rect(parent: Instance?, name: string, size: UDim2?, pos: UDim2?): Frame
	return U.new("Frame", parent, {
		Name = name, Size = size or FULL, Position = pos or ZERO,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	})
end
function P.round(i: Instance, radius: number)
	return U.new("UICorner", i, { CornerRadius = UDim.new(0, radius) })
end
function P.stroke(w: any, scope: any, i: Instance, token: string, transparency: number?)
	local st = U.new("UIStroke", i, {
		Thickness = 1, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	P.paint(w, scope, st, "Color", token)
	return st
end
function P.surface(w: any, scope: any, i: GuiObject, token: string, radius: number?)
	i.BackgroundTransparency = 0
	P.paint(w, scope, i, "BackgroundColor3", token)
	if radius and radius > 0 then P.round(i, radius) end
	return i
end
function P.label(w: any, scope: any, parent: Instance, name: string, value: string, size: number?, token: any?, align: Enum.TextXAlignment?, medium: boolean?): TextLabel
	local i = U.new("TextLabel", parent, {
		Name = name, Text = value, FontFace = if medium then MEDIUM else FONT, TextSize = size or G.T.Body,
		Size = FULL, BackgroundTransparency = 1, BorderSizePixel = 0, RichText = false,
		TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	P.paint(w, scope, i, "TextColor3", token or "TextPrimary")
	return i
end
function P.textbox(w: any, scope: any, parent: Instance, name: string, placeholder: string): TextBox
	local i = U.new("TextBox", parent, {
		Name = name, Text = "", PlaceholderText = placeholder, FontFace = FONT, TextSize = G.T.Body,
		Size = FULL, ClearTextOnFocus = false, MultiLine = false, TextScaled = false,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1, BorderSizePixel = 0,
	})
	P.paint(w, scope, i, "TextColor3", "TextPrimary")
	P.paint(w, scope, i, "PlaceholderColor3", "TextMuted")
	if w._focusImage then i.SelectionImageObject = w._focusImage end
	return i
end
function P.hit(w: any, parent: Instance, name: string, size: UDim2?, pos: UDim2?): TextButton
	local i = U.new("TextButton", parent, {
		Name = name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		BorderSizePixel = 0, Size = size or FULL, Position = pos or ZERO, Selectable = true, Active = true,
	})
	if w._focusImage then i.SelectionImageObject = w._focusImage end
	return i
end
function P.hitState(w: any, s: any, hit: GuiButton, allowed: () -> boolean, act: (...any) -> (), hover: ((boolean) -> ())?)
	s:Connect(hit.Activated, function(...)
		if allowed() then act(...) end
	end)
	if hover then
		s:Connect(hit.MouseEnter, function() if allowed() then hover(true) end end)
		s:Connect(hit.MouseLeave, function() hover(false) end)
	end
end
function P.list(parent: Instance, gap: number, horizontal: boolean?): UIListLayout
	return U.new("UIListLayout", parent, {
		FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, gap),
	})
end
function P.pad(parent: Instance, l: number, t: number, r: number, b: number): UIPadding
	return U.new("UIPadding", parent, { PaddingLeft = UDim.new(0,l), PaddingTop = UDim.new(0,t),
		PaddingRight = UDim.new(0,r), PaddingBottom = UDim.new(0,b) })
end
function P.scroll(w: any, scope: any, parent: Instance, name: string): ScrollingFrame
	local f = U.new("ScrollingFrame", parent, {
		Name = name, Size = FULL, BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = G.Bar, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = ZERO,
		ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		VerticalScrollBarInset = Enum.ScrollBarInset.None, ScrollBarImageTransparency = 0.14,
		ClipsDescendants = true, Active = true,
	})
	P.paint(w, scope, f, "ScrollBarImageColor3", "Scroll")
	local latest,hot=0,false
	local pulseKey={}
	local function settle()
		local remain=G.ScrollSettle-(os.clock()-latest)
		if remain>0.005 then scope:After(pulseKey,remain,settle)
		else hot=false;P.paint(w,scope,f,"ScrollBarImageColor3","Scroll") end
	end
	local function indicate()
		if f.ScrollBarThickness==0 or f.AbsoluteCanvasSize.Y<=f.AbsoluteWindowSize.Y then return end
		latest=os.clock()
		if hot then return end
		hot=true
		P.paint(w,scope,f,"ScrollBarImageColor3","ScrollHot")
		scope:After(pulseKey,G.ScrollSettle,settle)
	end
	scope:Connect(f:GetPropertyChangedSignal("CanvasPosition"),indicate)
	scope:Connect(f.InputBegan,function(i)
		if (i.UserInputType==MOUSE or i.UserInputType==TOUCH) and f.AbsoluteCanvasSize.Y>f.AbsoluteWindowSize.Y
			and i.Position.X>=f.AbsolutePosition.X+f.AbsoluteSize.X-f.ScrollBarThickness-3 then indicate() end
	end)
	return f
end
function P.rule(w: any, scope: any, parent: Instance, pos: UDim2?, width: UDim2?): Frame
	local i = P.rect(parent, "Hairline", width or UDim2.new(1,0,0,1), pos)
	return P.surface(w, scope, i, "Divider")
end
function P.measure(text: string, size: number, max: number): Vector2
	-- Gotham's metrics in TextService are close to GothamMedium, with no async measurement race.
	return TextService:GetTextSize(text, size, Enum.Font.Gotham, Vector2.new(max,1000))
end

-- Small vector marks are built from GUI primitives, so reference branding needs no downloaded assets.
local Icons: { [string]: any } = {
	crosshair = { {2,12,8,12},{16,12,22,12},{12,2,12,8},{12,16,12,22} },
	shield = { {12,2,21,7},{21,7,20,14},{20,14,16,20},{16,20,12,22},{12,22,8,20},{8,20,4,14},{4,14,3,7},{3,7,12,2} },
	grid = { {3,5,21,5},{3,11,21,11},{3,21,21,21},{3,11,3,21},{21,11,21,21},{12,11,12,21},{6,2,6,8},{18,2,18,8} },
	settings = { {4,4,19,19},{5,2,8,5},{2,5,5,8},{17,19,20,22},{19,17,22,20},
		{4,20,19,5},{17,3,21,3},{21,3,21,7},{2,18,2,21},{2,21,6,21} },
	chevron = { {5,9,12,16},{12,16,19,9} },
	check = { {4,12,9,17},{9,17,20,6} },
	close = { {5,5,19,19},{5,19,19,5} },
	plus = { {4,12,20,12},{12,4,12,20} },
	minus = { {4,12,20,12} },
	pencil = { {4,20,18,6},{16,4,20,8},{4,20,8,19} },
	trash = { {4,6,20,6},{9,3,15,3},{9,3,8,6},{15,3,16,6},{6,8,8,21},{18,8,16,21},{8,21,16,21},
		{10,10,10,18},{14,10,14,18} },
	menu = { {4,6,20,6},{4,12,20,12},{4,18,20,18} },
	search = { {14,14,21,21} },
	back = { {14,5,7,12},{7,12,14,19} },
	resize = { {8,21,21,8},{15,21,21,15} },
	play = { {8,5,8,19},{8,5,19,12},{19,12,8,19},{10,8,10,16},{12,9,12,15},{14,10,14,14},{16,11,16,13} },
	warning = { {12,2,22,20},{22,20,2,20},{2,20,12,2},{12,8,12,13} },
	info = { {12,11,12,18} },
	question = { {8,8,9,5},{9,5,14,5},{14,5,16,8},{16,8,12,12},{12,12,12,14} },
	logo = { {3.9,6.3,3.9,17.0},{3.9,17.0,12.2,21.7},{12.2,21.7,20.6,17.0},{20.6,17.0,20.6,7.1},{20.6,7.1,12.2,2.3},{12.2,2.3,8.15,4.65} },
}

function P.icon(w: any, scope: any, parent: Instance, name: string?, size: number, tint: string?): any
	local s = Scope.new(scope)
	local host = P.rect(parent, "Icon_" .. (name or "default"), U.full(size,size), UDim2.fromScale(0.5,0.5))
	host.AnchorPoint = Vector2.new(0.5,0.5)
	s:Give(host)
	local colors = {}
	local id = name or "question"
	local sprite = w._lib._icons[id]
	local function paint(i: Instance, property: string)
		table.insert(colors, {i, property})
	end
	if sprite or id:match("^%d+$") or id:match("^rbxasset") then
		local img = if sprite then sprite.Image elseif id:match("^%d+$") then "rbxassetid://"..id else id
		local i = U.new("ImageLabel", host, { Image = img, BackgroundTransparency = 1,
			Size = FULL, ImageRectOffset = sprite and sprite.RectOffset or V0, ImageRectSize = sprite and sprite.RectSize or V0 })
		paint(i, "ImageColor3")
	else
		local function line(x1: number,y1: number,x2: number,y2: number,thick: number, fixed: string?)
			local i = P.rect(host, "Stroke", UDim2.fromScale((math.sqrt((x2-x1)^2+(y2-y1)^2)+thick/2)/24,thick/24),
				UDim2.fromScale((x1+x2)/48,(y1+y2)/48))
			i.AnchorPoint = Vector2.new(0.5,0.5)
			i.Rotation = math.deg(math.atan2(y2-y1,x2-x1))
			i.BackgroundTransparency = 0
			if fixed then P.paint(w,s,i,"BackgroundColor3",fixed) else paint(i,"BackgroundColor3") end
			return i
		end
		local function disc(x: number,y: number,dx: number,dy: number,fixed: string?,rotation: number?)
			local i = P.rect(host,"Dot",UDim2.fromScale(dx/24,dy/24),UDim2.fromScale(x/24,y/24))
			i.AnchorPoint = Vector2.new(0.5,0.5)
			i.Rotation = rotation or 0
			i.BackgroundTransparency = 0
			P.round(i, 99)
			if fixed then P.paint(w,s,i,"BackgroundColor3",fixed) else paint(i,"BackgroundColor3") end
			return i
		end
		local function ring(x: number,y: number,diam: number)
			local i = disc(x,y,diam,diam,"Surface")
			i.BackgroundTransparency = 1
			local outline = U.new("UIStroke",i,{ Thickness = if size >= 14 then 1.4 else 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			paint(outline,"Color")
		end
		if id == "owl" then
			disc(12,12,23,23,nil)
			disc(12,12.6,16.8,16,"Background")
			line(5.8,8.0,11.7,10.9,3.2,"Background")
			line(18.2,8.0,12.3,10.9,3.2,"Background")
			disc(8.2,12.9,5.4,2.25,nil,28)
			disc(15.8,12.9,5.4,2.25,nil,-28)
			disc(12,16.25,2.2,2.4,nil)
		elseif id == "ring" then ring(12,12,21)
		elseif id == "play" or id == "noticeWarning" then
			if id == "play" then
				for j=0,6 do
					local half=7.5-j
					line(6+j*1.5,12-half,6+j*1.5,12+half,1.65)
				end
			else
				for j=0,8 do
					local reach=1+j*1.09
					line(12-reach,4+j*1.87,12+reach,4+j*1.87,2)
				end
				line(12,9,12,13,1.9,"Ink");disc(12,16.5,2,2,"Ink")
			end
		elseif id == "noticeDefault" or id == "noticeInfo" or id == "noticeSuccess" then
			disc(12,12,21,21,nil)
			local detail=if id=="noticeDefault" then Icons.question elseif id=="noticeInfo" then Icons.info else Icons.check
			for _, ln in ipairs(detail) do
				line(12+(ln[1]-12)*0.78,12+(ln[2]-12)*0.78,
					12+(ln[3]-12)*0.78,12+(ln[4]-12)*0.78,1.75,"Ink")
			end
			if id=="noticeDefault" then disc(12,17,1.8,1.8,"Ink")
			elseif id=="noticeInfo" then disc(12,7,1.8,1.8,"Ink") end
		elseif id == "gear" then
			disc(12,12,13,13,nil)
			for n = 0, 7 do
				local a = n*math.pi/4
				line(12+5*math.cos(a),12+5*math.sin(a),12+9*math.cos(a),12+9*math.sin(a),3.4)
			end
			disc(12,12,5.5,5.5,"Surface")
		else
			for _, ln in ipairs(Icons[id] or Icons.question) do
				line(ln[1],ln[2],ln[3],ln[4],if id == "logo" then 3.6 elseif id == "crosshair" or id == "settings" then 1.95 else 1.75)
			end
			if id == "search" then ring(9,9,13) end
			if id == "info" or id == "question" then
				ring(12,12,21)
				disc(12,if id == "info" then 7 else 18,2,2,nil)
			end
			if id == "warning" then disc(12,16.8,2,2,nil) end
			if id == "crosshair" then disc(12,12,3.4,3.4,nil) end
		end
	end
	local ctrl = { Instance = host, Destroy = function() s:Destroy() end }
	function ctrl:SetTone(k: any)
		for _, item in ipairs(colors) do P.paint(w,s,item[1],item[2],k) end
	end
	ctrl:SetTone(tint or "Icon")
	return ctrl
end

-- One router owns gesture capture for all windows and screen layers.
local Router = U.class()
function Router.new(lib: any, scope: any): any
	local r = setmetatable({ lib = lib, scope = scope, sessions = {}, keys = {}, adjust = {} }, Router)
	scope:Connect(UIS.InputBegan, function(i, processed) r:Began(i,processed) end)
	scope:Connect(UIS.InputChanged, function(i) r:Moved(i) end)
	scope:Connect(UIS.InputEnded, function(i) r:Ended(i) end)
	scope:Connect(UIS.WindowFocusReleased, function() r:CancelAll(); r:ReleaseKeys() end)
	scope:Connect(UIS.TextBoxFocused, function() r:ReleaseKeys() end)
	scope:Put(r, function() r:CancelAll(); table.clear(r.keys); table.clear(r.adjust); r.capture = nil end)
	return r
end
function Router:IsPointer(i: InputObject): boolean
	return i.UserInputType == MOUSE or i.UserInputType == TOUCH
end
function Router:Slot(i: InputObject): any
	return if i.UserInputType == TOUCH then i else MOUSE
end
function Router:Claim(i: InputObject, owner: any, options: any): boolean
	if not self:IsPointer(i) then return false end
	local k = self:Slot(i)
	if self.sessions[k] then return false end
	for _, session in pairs(self.sessions) do if session.owner == owner then return false end end
	local g = {
		owner = owner, options = options, input = i, origin = U.xy(i),
		pending = options.Axis ~= nil, began = false, slot = k,
	}
	self.sessions[k] = g
	g.connection = i:GetPropertyChangedSignal("UserInputState"):Connect(function()
		if i.UserInputState == Enum.UserInputState.Cancel then self:Finish(k, nil, true)
		elseif i.UserInputState == Enum.UserInputState.End then self:Finish(k,U.xy(i),false) end
	end)
	if not g.pending then self:Start(g, g.origin) end
	return true
end
function Router:Start(g: any, pos: Vector2)
	g.pending = false
	g.began = true
	local cfg = g.options
	if cfg.Scroll then
		self.locks = self.locks or {}
		local lock = self.locks[cfg.Scroll]
		if lock then lock.Count += 1
		else self.locks[cfg.Scroll] = {Count=1,Enabled=cfg.Scroll.ScrollingEnabled}; cfg.Scroll.ScrollingEnabled = false end
	end
	if cfg.Start then cfg.Start(pos, g.origin) end
end
function Router:Moved(i: InputObject)
	local slot
	if i.UserInputType == TOUCH then slot = i
	elseif i.UserInputType == Enum.UserInputType.MouseMovement then slot = MOUSE
	else return end
	local g = self.sessions[slot]
	if not g then return end
	local p = U.xy(i)
	if g.pending then
		local dx, dy = math.abs(p.X-g.origin.X), math.abs(p.Y-g.origin.Y)
		local threshold = g.options.Slop or G.GestureSlop
		if math.max(dx,dy) < threshold then return end
		if g.options.Axis == "Horizontal" and dy > dx then self:Finish(slot,nil,true); return end
		self:Start(g,p)
		if self.sessions[slot] ~= g then return end
	end
	if g.options.Move then g.options.Move(p,g.origin) end
end
function Router:Finish(slot: any, p: Vector2?, cancelled: boolean?)
	local g = self.sessions[slot]
	if not g then return end
	self.sessions[slot] = nil
	g.connection:Disconnect()
	local cfg = g.options
	if g.began and cfg.Scroll and self.locks then
		local lock = self.locks[cfg.Scroll]
		if lock then
			lock.Count -= 1
			if lock.Count == 0 then
				self.locks[cfg.Scroll] = nil
				if cfg.Scroll.Parent then cfg.Scroll.ScrollingEnabled = lock.Enabled end
			end
		end
	end
	if not g.began and not cancelled and cfg.Tap then cfg.Tap(p or g.origin) end
	if cfg.Finish then cfg.Finish(p or g.origin, cancelled == true, g.began) end
end
function Router:Cancel(owner: any, win: boolean?)
	for slot, g in pairs(table.clone(self.sessions)) do
		if g.owner == owner or (win and g.owner._win == owner) then self:Finish(slot,nil,true) end
	end
end
function Router:CancelAll()
	for slot in pairs(table.clone(self.sessions)) do self:Finish(slot,nil,true) end
end
function Router:ReleaseKeys()
	for key in pairs(table.clone(self.keys)) do key:_release(false) end
	if self.capture then self.capture:CancelCapture() end
end
function Router.key(i: InputObject): EnumItem?
	if i.KeyCode ~= KEY.Unknown then return i.KeyCode end
	if i.UserInputType == MOUSE or i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3 then
		return i.UserInputType
	end
	return nil
end
function Router:Began(i: InputObject, processed: boolean)
	local key = Router.key(i)
	if self.capture then
		if key == KEY.Escape or key == KEY.ButtonB then
			self.capture:CancelCapture()
		elseif key and not UIS:GetFocusedTextBox() then
			self.capture:_captured(key)
		end
		return
	end
	local overlay = self.lib._overlay
	if (key == KEY.Escape or key == KEY.ButtonB) and overlay then
		if overlay.allowEscape then overlay:Close("escape") end
		return
	end
	if UIS:GetFocusedTextBox() then return end
	local adjust = self.adjust[GuiService.SelectedObject]
	if adjust and key and adjust(key) then return end
	if processed or not key then return end
	for j = #self.lib._windows, 1, -1 do
		local w = self.lib._windows[j]
		if w._toggleKey == key and not overlay and not w._dead then w:SetVisible(not w._visible); return end
	end
	if overlay then return end
	for bind in pairs(table.clone(self.keys)) do bind:_press(key) end
end
function Router:Ended(i: InputObject)
	if self:IsPointer(i) then self:Finish(self:Slot(i),U.xy(i),false) end
	local key = Router.key(i)
	if key then for bind in pairs(table.clone(self.keys)) do bind:_release(false,key) end end
	if self.lib._tip and self.lib._tip.input == i then self.lib:_hideTip() end
end

local Meta = U.class()
local Value = U.class(Meta)
local Row = U.class(Value)
local Page = U.class(Meta)
local SubPage = U.class(Meta)
local Column = U.class(Meta)
local Section = U.class(Meta)
local Window = U.class(Meta)
local Library = U.class()
local Overlay = U.class()
local O: { [string]: any } = {}

function O.pointerIn(p: Vector2, obj: GuiObject): boolean
	local a, b = obj.AbsolutePosition, obj.AbsoluteSize
	return p.X >= a.X and p.Y >= a.Y and p.X <= a.X+b.X and p.Y <= a.Y+b.Y
end
function O.clipped(anchor: GuiObject, root: Instance): boolean
	local a, b = anchor.AbsolutePosition, anchor.AbsoluteSize
	local parent = anchor.Parent
	while parent and parent ~= root do
		if parent:IsA("ScrollingFrame") then
			local c, d = parent.AbsolutePosition, parent.AbsoluteWindowSize
			if b.X>0 and b.Y>0 and d.X>0 and d.Y>0 and (a.Y+b.Y<=c.Y or a.Y>=c.Y+d.Y or a.X+b.X<=c.X or a.X>=c.X+d.X) then return true end
		end
		parent = parent.Parent
	end
	return false
end
function Overlay:Fit()
	if self.closed then return false end
	local w, a, spec = self.win, self.anchor, self.spec
	local root = w._lib._host
	if a and (not U.visible(a,root) or O.clipped(a,root)) then self:Close("anchor"); return false end
	local view = w:_usable()
	local margin = G.PopupMargin
	local scale = w._effective
	local requestedW, requestedH = spec.Measure(view, scale)
	local width = math.min(requestedW,math.max(1,(view.X-2*margin)/scale))
	local height = math.min(requestedH,math.max(1,(view.Y-2*margin)/scale))
	local x, y
	if a then
		local p = a.AbsolutePosition - root.AbsolutePosition
		local ab = a.AbsoluteSize
		x = if spec.Center then p.X+(ab.X-width*scale)/2 elseif spec.AlignRight then p.X+ab.X-width*scale else p.X
		local below = if spec.Overlap then p.Y else p.Y+ab.Y+G.PopupGap
		local above = if spec.Overlap then p.Y+ab.Y-height*scale else p.Y-height*scale-G.PopupGap
		y = if below+height*scale <= view.Y-margin or (above < margin and view.Y-below >= p.Y)
			then below else above
	else
		x = (view.X-width*scale)/2
		y = (view.Y-height*scale)/2
	end
	x = math.clamp(x,margin,math.max(margin,view.X-margin-width*scale))
	y = math.clamp(y,margin,math.max(margin,view.Y-margin-height*scale))
	self.holder.Position = U.full(math.round(x),math.round(y))
	self.holder.Size = U.full(width*scale,height*scale)
	self.pane.Size = U.full(width,height)
	self.uiScale.Scale = scale
	if self.wash then
		self.wash.Position = w._slot.Position
		self.wash.Size = w._slot.Size
	end
	if spec.Layout then spec.Layout(width, height, scale) end
	return true
end
function Overlay:Focus(gui: GuiObject?)
	if gui and self.previousFocus and U.visible(gui,self.screen) and gui.Selectable then
		GuiService.SelectedObject = gui
		self.focus = gui
	end
end
function Overlay:Close(reason: string?)
	if self.closed then return false end
	self.closed = true
	local w, lib = self.win, self.win._lib
	local top=lib._overlay
	local cursor=top
	while cursor and cursor~=self do cursor=cursor.parent end
	if cursor==self and top~=self then
		while top and top~=self do
			local next=top.parent
			top:Close("parent")
			top=next
		end
	end
	if lib._overlay == self then lib._overlay = self.parent end
	local text = UIS:GetFocusedTextBox()
	if text and text:IsDescendantOf(self.pane) then text:ReleaseFocus() end
	lib._input:Cancel(self.owner)
	if self.owner._overlay == self then self.owner._overlay = nil end
	if self.spec.Closed then self.spec.Closed(reason or "api") end
	local selected = GuiService.SelectedObject
	if lib._overlay == self.parent and (selected == nil or selected:IsDescendantOf(self.pane)) then
		if U.visible(self.previousFocus,lib._host) and self.previousFocus.Selectable then
			GuiService.SelectedObject = self.previousFocus
		elseif selected then GuiService.SelectedObject = nil end
	end
	self.events:Destroy()
	if not self.scope._dead and (reason == "outside" or reason == "escape" or reason == "select") and not self.spec.Persistent then
		self.blocker.Visible = false
		if self.wash then self.wash.Visible = false end
		self.pane.Interactable = false
		self.pane.Active = false
		Motion.change(w,self.scope,self.pane,self.spec.Kind or "Popup",{
			Position = UDim2.fromOffset(0,-4), BackgroundTransparency = 1,
		},function() self.scope:Destroy() end)
	else
		self.scope:Destroy()
	end
	return true
end
function O.open(w: any, owner: any, anchor: GuiObject?, spec: any): any
	local lib = w._lib
	if w._dead or not w._visible or (anchor and not U.visible(anchor,lib._host)) then return nil end
	local parent=lib._overlay
	if parent and (not anchor or not anchor:IsDescendantOf(parent.pane)) then
		local bottom=parent
		while bottom.parent do bottom=bottom.parent end
		if bottom.spec.Modal and not spec.Modal then return nil end
		bottom:Close("replace")
		if lib._overlay or w._dead then return nil end
		parent=nil
	end
	lib:_hideTip()
	lib._input:CancelAll()
	lib._input:ReleaseKeys()
	local s = Scope.new(w._scope)
	local screen = P.rect(lib._host,"Overlay")
	screen.ZIndex = if parent then parent.screen.ZIndex+1 elseif spec.Modal then 80 else 60
	s:Give(screen)
	local blocker = P.hit(w,screen,"DismissBackdrop")
	blocker.Selectable = false
	if spec.Modal then
		P.paint(w,s,blocker,"BackgroundColor3","Overlay")
		blocker.BackgroundTransparency = 0.48
	end
	local wash
	if not parent and not spec.Modal and spec.Dim ~= false then
		wash = P.rect(screen,"WindowDim",w._slot.Size,w._slot.Position)
		P.paint(w,s,wash,"BackgroundColor3","Overlay")
		wash.BackgroundTransparency = 0.56
		P.round(wash,G.Outer)
	end
	local holder = P.rect(screen,"PopupCoordinates",ZERO)
	holder.ZIndex = 3
	local pane = P.rect(holder,"Popover",ZERO)
	pane.Active = true
	pane.SelectionGroup = true
	pane.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	pane.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	pane.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	pane.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	P.surface(w,s,pane,spec.Surface or "Popup",G.PopupRadius)
	P.stroke(w,s,pane,"Stroke",0.40)
	local scaling = U.new("UIScale",pane,{ Scale = w._effective })
	local o = setmetatable({
		win=w, owner=owner, anchor=anchor, parent=parent, spec=spec, scope=s, events=Scope.new(s), screen=screen,
		pane=pane, holder=holder, uiScale=scaling, blocker=blocker, wash=wash,
		allowEscape=spec.Escape ~= false, previousFocus=GuiService.SelectedObject,
	},Overlay)
	lib._overlay, owner._overlay = o, o
	if anchor then
		o.events:Connect(anchor:GetPropertyChangedSignal("AbsolutePosition"),function() o:Fit() end)
		o.events:Connect(anchor:GetPropertyChangedSignal("AbsoluteSize"),function() o:Fit() end)
	end
	o.events:Connect(blocker.Activated,function()
		if spec.Outside ~= false then o:Close("outside") end
	end)
	if not o:Fit() then return nil end
	if Motion.seconds(w,spec.Kind or "Popup") > 0 then
		pane.Position = UDim2.fromOffset(0, if spec.Kind == "Drawer" then 6 else -5)
		Motion.change(w,s,pane,spec.Kind or "Popup",{ Position = ZERO })
	end
	return o
end

function O.closeRoot(lib: any, reason: string, w: any?)
	local o=lib._overlay
	if o and (not w or o.win==w) then
		while o.parent do o=o.parent end
		o:Close(reason)
	end
end
function Library:_hideTip()
	local tip = self._tip
	self._tip = nil
	if tip then tip.scope:Destroy() end
end
function O.tooltip(w: any, scope: any, anchor: GuiObject, content: () -> string?, owner: any?)
	local touchInput
	local origin
	local movement
	local function hide()
		scope:Remove("tooltipWait")
		if movement then scope:Remove(movement); movement=nil end
		local lib = w._lib
		if lib._tip and lib._tip.anchor == anchor then lib:_hideTip() end
		touchInput = nil
	end
	local function show()
		local text = content()
		local lib = w._lib
		if not text or text=="" or lib._overlay or not U.visible(anchor,lib._host) then return end
		lib:_hideTip()
		local s = Scope.new(scope)
		local p = P.rect(lib._host,"Tooltip",ZERO)
		p.ZIndex = 70
		s:Give(p)
		lib._tip = { anchor=anchor, scope=s, input=touchInput }
		P.surface(w,s,p,"Popup",G.PopupRadius)
		P.stroke(w,s,p,"Stroke")
		local root = lib._host
		local size = w:_usable()
		local width = math.min(G.TooltipMax, size.X-2*G.PopupMargin)
		if width < 48 then lib:_hideTip(); return end
		local measure = P.measure(text,G.T.Small,width-16)
		local ww,hh = math.min(width,measure.X+16),math.min(size.Y,measure.Y+12)
		local pos = anchor.AbsolutePosition - root.AbsolutePosition
		local yy = pos.Y + anchor.AbsoluteSize.Y + G.PopupGap
		if yy+hh > size.Y-G.PopupMargin then yy = pos.Y-hh-G.PopupGap end
		p.Size = U.full(ww,hh)
		p.Position = U.full(math.clamp(pos.X,G.PopupMargin,math.max(G.PopupMargin,size.X-ww-G.PopupMargin)),
			math.clamp(yy,G.PopupMargin,math.max(G.PopupMargin,size.Y-hh-G.PopupMargin)))
		local label=P.label(w,s,p,"Text",text,G.T.Small,"TextPrimary")
		label.Size=UDim2.new(1,-16,1,-8); label.Position=U.full(8,4)
		label.TextWrapped=true
	end
	scope:Connect(anchor.MouseEnter,function()
		if not w._touch then scope:After("tooltipWait",G.TooltipDelay,show) end
	end)
	scope:Connect(anchor.MouseLeave,function()
		if touchInput==nil then hide() end
	end)
	scope:Connect(anchor.InputBegan,function(i)
		if i.UserInputType ~= TOUCH then return end
		hide()
		touchInput, origin = i, U.xy(i)
		movement = scope:Connect(i.Changed,function(prop)
			if prop == "Position" and (U.xy(i)-origin).Magnitude > G.GestureSlop then hide()
			elseif prop == "UserInputState" and i.UserInputState ~= Enum.UserInputState.Begin and i.UserInputState ~= Enum.UserInputState.Change then hide() end
		end)
		scope:After("tooltipWait",G.LongPress,show)
	end)
	scope:Put("tooltipClear",hide)
end

function Meta._new(class: any, w: any, parent: any?, kind: string, opts: any, gui: GuiObject): any
	local s = Scope.new(if parent then parent._scope else w._scope)
	local c = setmetatable({
		_win = w, _parent = parent, _scope = s, _kind = kind, _children = {}, _frame = gui,
		_name = U.string(opts.Name,kind), _desc = U.string(opts.Description), _tip = U.string(opts.Tooltip),
		_visible = opts.Visible ~= false, _disabled = opts.Disabled == true,
		_order = if U.finite(opts.Order) then math.floor(math.clamp(opts.Order,-2147483648,2147483647)) else 0,
		_aliases = {}, _dead = false,
	},class)
	if U.array(opts.SearchAliases) then
		for _, a in ipairs(opts.SearchAliases) do if type(a)=="string" then table.insert(c._aliases,a) end end
	end
	if parent then
		if opts.Order == nil then parent._counter = (parent._counter or 0)+1; c._order = parent._counter end
		parent._children[c] = true
	end
	s:Give(gui)
	gui.LayoutOrder = c._order
	gui.Visible = c._visible
	-- Covers an advanced consumer destroying the exposed instance directly.
	s:Connect(gui.Destroying,function() c:Destroy() end)
	return c
end
function Meta:IsDestroyed(): boolean return self._dead end
function Meta:GetInstance(): GuiObject? return if self._dead then nil else self._frame end
function Meta:GetName(): string? return if self._dead then nil else self._name end
function Meta:GetDescription(): string? return if self._dead then nil else self._desc end
function Meta:GetTooltip(): string? return if self._dead then nil else self._tip end
function Meta:GetOrder(): number? return if self._dead then nil else self._order end
function Meta:IsVisible(): boolean return not self._dead and self._visible end
function Meta:IsDisabled(): boolean return self._dead or self._disabled end
function Meta:_blocked(): boolean
	local p = self
	while p do
		if p._dead or p._disabled then return true end
		p = p._parent
	end
	return false
end
function Meta:_shown(): boolean
	if self._dead or not self._win._visible then return false end
	return U.visible(self._frame,self._win._lib._host)
end
function Meta:_accept(): boolean
	if self:_blocked() or not self:_shown() then return false end
	local o = self._win._lib._overlay
	return not o or self._frame:IsDescendantOf(o.pane)
end
function Meta:_cancel()
	local lib = self._win._lib
	if lib._input then lib._input:Cancel(self) end
	local o = lib._overlay
	local found=nil
	while o do
		if o.owner==self or (o.anchor and self._frame and o.anchor:IsDescendantOf(self._frame)) then found=o end
		o=o.parent
	end
	if found then found:Close("owner") end
	local focus = UIS:GetFocusedTextBox()
	if focus and self._frame and focus:IsDescendantOf(self._frame) then focus:ReleaseFocus() end
	if self._capture then self:CancelCapture() end
end
function Meta:_visual()
	if self._dead then return end
	self._frame.Visible = self._visible and not self._filtered
	if self._present then self:_present() end
	for child in pairs(self._children) do child:_visual() end
end
function Meta:_cancelTree()
	self:_cancel()
	for child in pairs(table.clone(self._children)) do child:_cancelTree() end
end
function Meta:SetVisible(v: boolean): boolean
	if self._dead then return false end
	if type(v) ~= "boolean" then return U.warn(self,"SetVisible expects a boolean") end
	if self._visible == v then return true end
	self._visible = v
	if not v then self:_cancelTree() end
	self:_visual()
	self._win:_metaChanged(self)
	return true
end
function Meta:SetDisabled(v: boolean): boolean
	if self._dead then return false end
	if type(v) ~= "boolean" then return U.warn(self,"SetDisabled expects a boolean") end
	if self._disabled == v then return true end
	self._disabled=v
	if v then self:_cancelTree() end
	self:_visual()
	self._win:_metaChanged(self)
	return true
end
function Meta:SetName(name: string): boolean
	if self._dead then return false end
	if type(name)~="string" then return U.warn(self,"SetName expects a string") end
	self._name=name
	if self._kind=="Section" then self._title.Text=name end
	if self._kind=="Page" and self._navLabel then self._navLabel.Text=name end
	if self._label then self._label.Text=name end
	self._win:_metaChanged(self)
	return true
end
function Meta:SetDescription(description: string?): boolean
	if self._dead then return false end
	if description ~= nil and type(description)~="string" then return U.warn(self,"SetDescription expects a string or nil") end
	self._desc=description or ""
	if self._layoutRow then self:_layoutRow() end
	self._win:_metaChanged(self)
	return true
end
function Meta:SetTooltip(tooltip: string?): boolean
	if self._dead then return false end
	if tooltip~=nil and type(tooltip)~="string" then return U.warn(self,"SetTooltip expects a string or nil") end
	self._tip=tooltip or ""
	if self._tipAnchor and not self._tipHook and self._tip~="" then
		self._tipHook=true
		O.tooltip(self._win,self._scope,self._tipAnchor,function()
			return if self._visible then self._tip else nil
		end,self)
	end
	return true
end
function Meta:SetOrder(order: number): boolean
	if self._dead then return false end
	if not U.finite(order) then return U.warn(self,"SetOrder expects a finite number") end
	self._order=math.floor(math.clamp(order,-2147483648,2147483647))
	self._frame.LayoutOrder=self._order
	self._win:_metaChanged(self)
	return true
end
function Meta:GetChildren(): { any }
	if self._dead then return {} end
	local out={}
	for c in pairs(self._children) do table.insert(out,c) end
	table.sort(out,function(a,b) return a._order<b._order end)
	return out
end
function Meta:Destroy()
	if self._dead then return end
	self._dead=true
	self:_cancel()
	local focus = GuiService.SelectedObject
	if focus and self._frame and (focus == self._frame or focus:IsDescendantOf(self._frame)) then GuiService.SelectedObject = nil end
	for c in pairs(table.clone(self._children)) do c:Destroy() end
	if self._flag and self._win._flags[self._flag]==self then self._win._flags[self._flag]=nil end
	if self._parent then self._parent._children[self]=nil end
	if self._onDestroy then self:_onDestroy() end
	self._scope:Destroy()
	self._frame,self._parent = nil,nil
	if not self._win._dead then self._win:_metaChanged(self) end
end

function Value:_init(opts: any, candidate: any)
	local valid,v=self:_normalize(candidate)
	if not valid then
		if candidate~=nil then U.warn(self,"invalid default; using the control's safe fallback") end
		local _, fallback = self:_normalize(self:_fallback())
		v = fallback
	end
	self._value=U.clone(v)
	self._default=U.clone(v)
	self._changed=Signal.new(self._scope,self,"OnChanged")
	self._react = nil
	local flag = U.string(opts.Flag)
	if flag~="" then
		if self._win._flags[flag] then U.warn(self,"duplicate Flag '"..flag.."' (first owner kept)")
		else self._flag=flag; self._win._flags[flag]=self end
	end
	if opts.Callback then self:OnChanged(opts.Callback) end
end
function Value:GetValue(): any
	return if self._dead then nil else U.clone(self._value)
end
function Value:GetDefault(): any
	return if self._dead then nil else U.clone(self._default)
end
function Value:SetDefault(v: any): boolean
	if self._dead then return false end
	local ok,n=self:_normalize(v)
	if not ok then return U.warn(self,"invalid default") end
	self._default=U.clone(n)
	return true
end
function Value:Reset(silent: boolean?): boolean
	if self._dead then return false end
	return self:SetValue(self._default,silent)
end
function Value:OnChanged(fn: any): Connection
	return if self._changed then self._changed:Connect(fn) else Signal.Connect({_dead=true},fn)
end
function Value:_commit(v: any, silent: boolean?): boolean
	if self._dead then return false end
	if U.equal(v,self._value) then return true end
	self._value = U.clone(v)
	if self._render then self:_render(silent~=true) end
	if self._react then U.try(self,"state dependency",self._react,self:GetValue()) end
	if self._dead then return true end
	if not silent then self._changed:Fire(self:GetValue()) end
	return true
end
function Value:SetValue(v: any, silent: boolean?): boolean
	if self._dead then return false end
	local ok,n=self:_normalize(v)
	if not ok then return U.warn(self,"SetValue received a value outside the control's type or options") end
	return self:_commit(n,silent)
end

-- A row owns alignment/reserved action slots; visual children never take window-drag input.
function Row._new(class: any, sec: any, kind: string, opts: any, format: string): any
	local w=sec._win
	local row=Meta._new(class,w,sec,kind,opts,P.rect(sec._controls,kind))
	row._format=format
	row._body=P.rect(row._frame,"RowBody")
	row._slots={}
	row._labelTone = if format=="field" or format=="numeric" then "TextMuted" else "TextPrimary"
	w._layoutNodes[row]=true
	row._scope:Put("responsive",function() w._layoutNodes[row]=nil end)
	if format~="flat" then
		row._label=P.label(w,row._scope,row._body,"Label",row._name,G.T.Body,row._labelTone)
	end
	row._tipAnchor=row._body
	if row._tip~="" then row:SetTooltip(row._tip) end
	row:_layoutRow()
	return row
end
function Row:_layoutRow()
	if self._dead then return end
	local w=self._win
	local target = w:_target()
	local top = if self._format=="field" then G.FieldLabel else 0
	local h = math.max(G.Row,target)
	if self._format=="field" then
		h=math.max(G.FieldRow,top+target+4)
	elseif self._format=="flat" then
		h=math.max(G.Field+9,target+3)
	end
	if self._customHeight then h=self:_customHeight(h) end
	self._height=h
	self._body.Size=UDim2.new(1,0,0,h)
	local addonW=0
	for _, slot in ipairs(self._slots) do
		local width=math.max(slot.width,target)
		slot.host.Position=UDim2.new(1,-addonW,0,0)
		slot.host.Size=UDim2.new(0,width,1,0)
		slot.host.AnchorPoint=Vector2.new(1,0)
		addonW+=width
	end
	self._slotWidth=addonW
	if self._label then
		self._label.TextSize = if w._touch then math.max(13,math.ceil(12/w._effective)) else G.T.Body
		self._label.Size = if top>0 then UDim2.new(1,-addonW,0,top)
			else UDim2.new(self._labelScale or 1,-addonW-(self._labelExtra or 0),1,0)
	end
	local add=0
	if self._desc~="" then
		if not self._hint then
			self._hint=P.label(w,self._scope,self._frame,"Description",self._desc,G.T.Small,"TextMuted")
		end
		self._hint.Text=self._desc
		self._hint.Visible=true
		self._hint.Size=UDim2.new(1,0,0,16)
		self._hint.Position=U.full(0,h-1)
		add=15
	elseif self._hint then self._hint.Visible=false end
	self._frame.Size=UDim2.new(1,0,0,h+add)
	if self._field then
		self._field.Size=UDim2.new(1,-addonW,0,math.max(G.Field,target))
		self._field.Position=U.full(0,top+5)
	end
	if self._layoutExtra then self:_layoutExtra(target) end
end
function Row:_slot(rank: number, width: number?): (Frame, () -> ())
	local slot={ host=P.rect(self._body,"Accessory"), rank=rank, width=width or G.Pocket }
	slot.host.ZIndex=3
	table.insert(self._slots,slot)
	table.sort(self._slots,function(a,b) return a.rank<b.rank end)
	self:_layoutRow()
	return slot.host,function()
		local i=table.find(self._slots,slot)
		if i then table.remove(self._slots,i) end
		slot.host:Destroy()
		if not self._dead then self:_layoutRow() end
	end
end
function Row:_present()
	local b=self:_blocked()
	if self._label then
		local tone=if b then "TextDisabled" elseif self._labelState then self:_labelState() else self._labelTone
		P.paint(self._win,self._scope,self._label,"TextColor3",tone)
	end
	if self._hint then P.paint(self._win,self._scope,self._hint,"TextColor3",if b then "TextDisabled" else "TextMuted") end
	if self._gear and not self._gear._dead then
		local on=not b and self._gear._opts.Enabled~=false
		self._gear._hit.Interactable=on
		self._gear._hit.Selectable=on
		self._gear._icon:SetTone(if b then "TextDisabled" else "Icon")
	end
	if self._inputHits then
		for _,h in ipairs(self._inputHits) do
			h.Interactable=not b
			h.Selectable=not b and h ~= self._labelHit
			if b and GuiService.SelectedObject==h then GuiService.SelectedObject=nil end
		end
	end
	if self._render then self:_render(false) end
end
function Row:_input(hit: GuiObject)
	self._inputHits=self._inputHits or {}
	table.insert(self._inputHits,hit)
	return hit
end
function Row:_scroll(): ScrollingFrame?
	local p=self._frame.Parent
	while p and p~=self._win._lib._host do
		if p:IsA("ScrollingFrame") then return p end
		p=p.Parent
	end
	return nil
end

-- Shell + responsive layout. The slot is in safe-screen pixels; only its inner well is scaled.
function Library:_mount(options: WindowOptions)
	if self._root then return end
	local p = options.Parent
	if not p then
		local player=Players.LocalPlayer
		assert(player,"RedUi must be created on the Roblox client")
		p=player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui",5)
	end
	assert(p and p:IsA("PlayerGui"),"RedUi requires a PlayerGui")
	local old=p:FindFirstChild(ROOT_NAME)
	if old and old:IsA("ScreenGui") then
		local stop=old:FindFirstChild("RedUiShutdown")
		if stop and stop:IsA("BindableFunction") and old:GetAttribute("RedUiOwned")==true then
			pcall(function() stop:Invoke() end)
		end
		if old.Parent then old:Destroy() end
	end
	local s=Scope.new()
	local root=U.new("ScreenGui",nil,{
		Name=ROOT_NAME, ResetOnSpawn=false, IgnoreGuiInset=false,
		ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets, SafeAreaCompatibility=Enum.SafeAreaCompatibility.None,
		ClipToDeviceSafeArea=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		DisplayOrder=if U.finite(options.DisplayOrder) then math.floor(math.clamp(options.DisplayOrder,-10000,10000)) else 80,
	})
	root:SetAttribute("RedUiOwned",true)
	s:Give(root)
	self._root,self._scope=root,s
	self._host=P.rect(root,"DeviceSafeArea")
	local shutdown=U.new("BindableFunction",root,{Name="RedUiShutdown"})
	shutdown.OnInvoke=function() self:Destroy(); return true end
	self._input=Router.new(self,s)
	s:Connect(root.Destroying,function() self:Destroy() end)
	local function update()
		s:After("viewport",0,function()
			for _, w in ipairs(table.clone(self._windows)) do w:_layout() end
			if self._resettleToasts then self:_resettleToasts();self:_pumpToasts() end
		end)
	end
	s:Connect(self._host:GetPropertyChangedSignal("AbsoluteSize"),update)
	s:Connect(UIS:GetPropertyChangedSignal("OnScreenKeyboardVisible"),update)
	s:Connect(UIS:GetPropertyChangedSignal("OnScreenKeyboardSize"),update)
	s:Connect(GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"),function()
		if GuiService.ReducedMotionEnabled then
			for _,w in ipairs(self._windows) do Motion.flush(w) end
			if self._toastFallback then Motion.flush(self._toastFallback) end
		end
	end)
	root.Parent=p
end
function Library:Destroy()
	if self._resetting or not self._root then return end
	self._resetting=true
	O.closeRoot(self,"shutdown")
	self:_hideTip()
	for _, w in ipairs(table.clone(self._windows)) do w:Destroy() end
	if self._clearToasts then self:_clearToasts() end
	self._scope:Destroy()
	self._root,self._host,self._scope,self._input,self._toastFallback=nil,nil,nil,nil,nil
	self._resetting=false
end
function Library:GetWindows(): { any } return table.clone(self._windows) end
function Library:RegisterIcon(name: string, sprite: any): boolean
	if type(name)~="string" or name=="" then return false end
	if type(sprite)=="string" then sprite={Image=sprite} end
	if type(sprite)~="table" or type(sprite.Image)~="string" or not sprite.Image:match("^rbx") then return false end
	if (sprite.RectOffset~=nil and typeof(sprite.RectOffset)~="Vector2") or (sprite.RectSize~=nil and typeof(sprite.RectSize)~="Vector2") then return false end
	self._icons[name]=table.clone(sprite)
	return true
end
function Library:_top(w: any)
	local i=table.find(self._windows,w)
	if not i then return end
	if i~=#self._windows then table.remove(self._windows,i); table.insert(self._windows,w) end
	for n, current in ipairs(self._windows) do
		current._slot.ZIndex=math.min(n,39)
	end
end

function Window:_showSettings()
	local page=self._settingsPage
	if page and not page._dead then page:Select()
	elseif self._profileFn then U.try(self,"profile",self._profileFn,self)
	else self:SetVisible(false) end
end
function Window:_target(): number
	return if self._touch then math.ceil(G.TouchTarget/self._effective) else 0
end
function Window:_usable(): Vector2
	local v=self._lib._host.AbsoluteSize
	if v.X<2 or v.Y<2 then
		local cam=workspace.CurrentCamera
		if cam then
			local tl, br=GuiService:GetGuiInset()
			v=cam.ViewportSize-tl-br
		else
			v=Vector2.new(G.Width+16,G.Height+16)
		end
	end
	if UIS.OnScreenKeyboardVisible then
		local kb=UIS.OnScreenKeyboardSize
		v=Vector2.new(v.X,math.max(120,v.Y-kb.Y))
	end
	return Vector2.new(math.max(32,v.X),math.max(48,v.Y))
end
-- Reserve real screen-space bands for independent HUDs on small or high-scale layouts.
function Window:_hudInsets(view: Vector2): Vector2
	if not self._huds then return V0 end
	local tight=self._touch or view.X<650
	local reserve=tight or self._desired.Y*self._scale>view.Y-2*(G.HudHeight+G.HudEdge)
	if not reserve then return V0 end
	local edge=if tight then G.ScreenPad else G.HudEdge
	local stacks={}
	local top,bottom=0,0
	for _,h in ipairs(self._huds) do
		local pos=h._position
		if h:_renderable() and type(pos)=="string" then
			local height=if h._isList then 37+math.min(h._maxRows,#h._ids)*23 elseif tight then 35 else G.HudHeight
			local span=(stacks[pos] or 0)+height+G.Gap
			stacks[pos]=span
			if pos:match("^Top") then top=math.max(top,edge+span)
			elseif pos:match("^Bottom") then bottom=math.max(bottom,edge+span) end
		end
	end
	local cap=math.max(0,view.Y-155)
	if top+bottom>cap then
		top,bottom=top*cap/(top+bottom),bottom*cap/(top+bottom)
	end
	return Vector2.new(top,bottom)
end
function Window:_clamp(pt: Vector2): Vector2
	local view=self:_usable()
	local margin=G.ScreenPad
	local inset=self._hudInset or V0
	local minY=math.max(margin,inset.X)
	return Vector2.new(math.clamp(pt.X,margin,math.max(margin,view.X-self._logical.X*self._effective-margin)),
		math.clamp(pt.Y,minY,math.max(minY,view.Y-self._logical.Y*self._effective-math.max(margin,inset.Y))))
end
function Window:_move(pos: Vector2, remember: boolean?)
	if remember then self._placed=true; self._preferredPos=pos end
	self._pos=self:_clamp(pos)
	self._slot.Position=U.full(math.round(self._pos.X),math.round(self._pos.Y))
end
function Window:_layout()
	if self._dead or not self._surface then return end
	local v=self:_usable()
	local touch = self._touchOption
	if touch==nil then touch=UIS.TouchEnabled end
	self._touch=touch
	local scale=self._scale
	-- Only very narrow viewports need a bounded effective scale. Tap slop grows in logical units.
	scale=math.min(scale,math.max(0.65,(v.X-2*G.ScreenPad)/G.MinWidth))
	local inset=self:_hudInsets(v)
	self._hudInset=inset
	local top,bottom=math.max(G.ScreenPad,inset.X),math.max(G.ScreenPad,inset.Y)
	local maxW,maxH=math.floor((v.X-2*G.ScreenPad)/scale),math.floor((v.Y-top-bottom)/scale)
	local logical=Vector2.new(math.max(16,math.min(self._desired.X,maxW)),math.max(20,math.min(self._desired.Y,maxH)))
	local drawer=(touch and v.X<G.DrawerAt) or logical.X<420
	local start=if drawer then G.Edge else G.Rail
	local two=not drawer and (logical.X-start-2*G.Edge)*(if touch then scale else 1) >= (if touch then G.SplitTouchAt else G.SplitAt)
	local refresh=touch~=self._lastTouch or self._effective~=scale or two~=self._two
	self._lastTouch,self._effective,self._logical,self._two,self._drawer=touch,scale,logical,two,drawer
	self._scaler.Scale=scale
	self._surface.Size=U.full(logical.X,logical.Y)
	self._slot.Size=U.full(logical.X*scale,logical.Y*scale)
	local midpoint=(v-logical*scale)/2+Vector2.new(0,(top-bottom)/2)
	self:_move(if self._placed then self._preferredPos else midpoint)
	local target=self:_target()
	local headerTop=math.max(G.Header,target)
	local header=headerTop+(if drawer then 16 else 0)
	self._rail.Visible=not drawer
	self._well.Position=U.full(start,G.Edge)
	self._well.Size=UDim2.new(1,-start-G.Edge,1,-2*G.Edge)
	self._header.Size=UDim2.new(1,0,0,header)
	self._workspace.Position=U.full(0,header)
	self._workspace.Size=UDim2.new(1,0,1,-header)
	self._drawerButton.Visible=drawer
	local drawerW=if drawer then math.max(36,target) else 0
	self._drawerButton.Size=U.full(drawerW,headerTop)
	self._selectorLabel.TextSize=if touch then math.max(G.T.Body,math.ceil(11/scale)) else G.T.Body
	local available=logical.X-start-G.Edge
	local selector=math.min(G.Selector,math.max(66,math.floor(available*(if drawer then 0.39 else 0.31))))
	local search=if self._searchEnabled then math.max(32,target) else 0
	local sw=if self._activeSub then selector else 0
	self._selector.Size=UDim2.new(0,sw,0,math.max(35,target))
	self._selector.Position=UDim2.new(1,-G.Gap,0,headerTop/2)
	self._searchHit.Size=U.full(search,headerTop)
	self._searchHit.Position=UDim2.new(1,-(sw+G.Gap*2+search),0,0)
	self._dragHit.Position=U.full(drawerW,0)
	local headerTail=sw+search+2*G.Gap
	self._dragHit.Size=UDim2.new(1,-drawerW-headerTail,0,headerTop)
	local titlePos=if drawer then UDim2.new(0,G.Pad,0.5,-8) else UDim2.new(0,G.Pad,0.5,-16)
	self._title.Position=titlePos
	local subtitleParent=if drawer then self._header else self._dragHit
	if self._subTitle.Parent~=subtitleParent then self._subTitle.Parent=subtitleParent end
	self._subTitle.Position=if drawer then U.full(G.Pad+drawerW,headerTop-7) else UDim2.new(0,G.Pad,0.5,-1)
	self._subTitle.Size=UDim2.new(1,-(if drawer then drawerW+2*G.Pad else G.Pad+1),0,16)
	self._searchBox.Position=U.full(drawerW+G.Pad,headerTop/2)
	self._searchBox.Size=UDim2.new(1,-drawerW-headerTail-2*G.Pad,0,math.min(header,math.max(G.Field,target)))
	self._title.TextSize=if touch then math.max(13,math.ceil(12/scale)) else G.T.Title
	self._subTitle.TextSize=if touch then math.max(12,math.ceil(10/scale)) else G.T.Small
	self._profile.Size=U.full(G.Rail,math.max(65,target))
	self._resize.Size=U.full(math.max(17,target),math.max(17,target))
	self._resize.Visible=self._resizable
	self._nav.ScrollBarThickness=if logical.Y<430 then 3 else 0
	self._launcher.Size=U.full(math.max(46,target),math.max(46,target))
	for node in pairs(self._layoutNodes) do
		if not node._dead then
			if node._layoutRow and refresh then node:_layoutRow()
			elseif node._layoutSub then node:_layoutSub()
			elseif node._layoutOverlay then node:_layoutOverlay()
			end
		end
	end
	self:_layoutHUDs(false)
	local o=self._lib._overlay
	if o and o.win==self then
		local chain={}
		while o do table.insert(chain,o); o=o.parent end
		for i=#chain,1,-1 do chain[i]:Fit() end
	end
end
function Window:_drag(i: InputObject, resize: boolean?)
	if self._dead or self._disabled or not self._visible or self._lib._overlay or UIS:GetFocusedTextBox() or self._lib._input.capture then return end
	local base=self._pos
	local size=self._logical
	local s=self._effective
	self._lib._input:Claim(i,self,{
		Axis="Any",Slop=G.DragSlop,
		Start=function() self._lib:_top(self); self._lib:_hideTip() end,
		Move=function(p,origin)
			if resize then
				local span=(p-origin)/s
				self._placed=true; self._preferredPos=base
				self._desired=Vector2.new(math.clamp(size.X+span.X,G.MinWidth,G.MaxWidth),math.clamp(size.Y+span.Y,G.MinHeight,G.MaxHeight))
				self:_layout()
			else
				-- Do not remember unreachable drag positions for a later orientation change.
				self:_move(self:_clamp(base+p-origin),true)
			end
		end,
	})
end
function Library:CreateWindow(options: WindowOptions?): any
	local opts=U.table(options)
	if self._resetting then return nil end
	self:_mount(opts)
	local id=U.string(opts.Id)
	if id~="" then
		for _, old in ipairs(table.clone(self._windows)) do if old._id==id then old:Destroy() end end
	end
	local s=Scope.new(self._scope)
	local w=setmetatable({
		_kind="Window",_name=U.string(opts.Name, U.string(opts.Title,"RedUi")),_lib=self,_scope=s,_id=id,
		_dev=opts.Development~=false,_dead=false,_visible=opts.Visible~=false,_disabled=false,_children={},
		_flags={},_binds={},_motions={},_layoutNodes={},_base=table.clone(Palette),
		_animations=opts.AnimationsEnabled~=false,_speed=if U.finite(opts.AnimationSpeed) then math.clamp(opts.AnimationSpeed,0,2) else 1,
		_scale=if U.finite(opts.Scale) then math.clamp(opts.Scale,G.ScaleMin,G.ScaleMax) else 1,
		_effective=1,_touchOption=if type(opts.Touch)=="boolean" then opts.Touch else nil,
		_resizable=opts.Resizable==true,_searchEnabled=opts.Search==true,_query="",_launcherEnabled=opts.Launcher~=false,
		_profileIcon=U.string(opts.ProfileIcon,"owl"),_profileFn=opts.OnProfile,_toggleKey=opts.ToggleKey,
	},Window)
	w._win=w
	w._theme=P.theme(w._base,w._base.Accent)
	local size=opts.Size
	if typeof(size)=="UDim2" then size=Vector2.new(size.X.Offset,size.Y.Offset) end
	if typeof(size)~="Vector2" or not U.finite(size.X) or not U.finite(size.Y) then size=Vector2.new(G.Width,G.Height) end
	w._desired=Vector2.new(math.clamp(size.X,G.MinWidth,G.MaxWidth),math.clamp(size.Y,G.MinHeight,G.MaxHeight))
	if typeof(opts.Position)=="Vector2" and U.finite(opts.Position.X) and U.finite(opts.Position.Y) then
		w._placed,w._preferredPos=true,opts.Position
	end
	w._pos=V0
	w._slot=P.rect(self._host,"WindowCoordinates")
	s:Give(w._slot)
	w._surface=P.rect(w._slot,"Window")
	w._frame=w._surface
	w._surface.Active=true
	w._scaler=U.new("UIScale",w._surface)
	P.surface(w,s,w._surface,"Background",G.Outer)
	w._focusImage=P.rect(nil,"FocusStroke")
	s:Give(w._focusImage)
	P.round(w._focusImage,G.FieldRadius)
	P.stroke(w,s,w._focusImage,"Focus",0.14)
	if type(opts.Theme)=="table" then w:SetTheme(opts.Theme) end
	if typeof(opts.Accent)=="Color3" then w:SetAccent(opts.Accent) end
	w._rail=P.rect(w._surface,"NavigationRail",UDim2.new(0,G.Rail,1,0))
	P.surface(w,s,w._rail,"Sidebar",G.Outer)
	local logo=P.rect(w._rail,"Brand",U.full(G.Rail,68))
	P.icon(w,s,logo,U.string(opts.Icon,"logo"),G.Logo,"Thumb")
	w._nav=P.scroll(w,s,w._rail,"Categories")
	w._nav.Position=U.full(0,70)
	w._nav.Size=UDim2.new(1,0,1,-137)
	P.list(w._nav,0)
	w._profile=P.hit(w,w._rail,"Profile")
	w._profile.AnchorPoint=Vector2.new(0,1)
	w._profile.Position=UDim2.fromScale(0,1)
	P.icon(w,s,w._profile,w._profileIcon,G.Profile,"Thumb")
	P.hitState(w,s,w._profile,function() return w._visible and not w._dead end,function()
		if w._profileFn then U.try(w,"profile",w._profileFn,w)
		else w:_showSettings() end
	end)
	w._well=P.rect(w._surface,"ContentWell")
	P.surface(w,s,w._well,"Content",G.Well)
	P.stroke(w,s,w._well,"Stroke",0.22)
	w._well.ClipsDescendants=true
	w._header=P.rect(w._well,"Header")
	w._header.ZIndex=2
	w._dragHit=P.rect(w._header,"SafeDragRegion")
	w._dragHit.Active=true
	w._title=P.label(w,s,w._dragHit,"Breadcrumb",w._name,G.T.Title,"TextPrimary",nil,true)
	w._title.Position=UDim2.new(0,G.Pad,0.5,-16)
	w._title.Size=UDim2.new(1,-2*G.Pad,0,17)
	w._subTitle=P.label(w,s,w._dragHit,"Subtitle","",G.T.Small,"TextMuted")
	w._subTitle.Position=UDim2.new(0,G.Pad,0.5,-1)
	w._subTitle.Size=UDim2.new(1,-G.Pad-1,0,16)
	w._selector=P.hit(w,w._header,"SubpageSelector")
	P.surface(w,s,w._selector,"Surface",G.FieldRadius)
	w._selector.AnchorPoint=Vector2.new(1,0.5)
	w._selectorLabel=P.label(w,s,w._selector,"Value","",G.T.Body)
	w._selectorLabel.Position=U.full(G.FieldInset,0)
	w._selectorLabel.Size=UDim2.new(1,-30,1,0)
	local selArrow=P.rect(w._selector,"Chevron",UDim2.new(0,26,1,0),UDim2.new(1,-26,0,0))
	P.icon(w,s,selArrow,"chevron",12,"TextSecondary")
	w._drawerButton=P.hit(w,w._header,"OpenNavigation")
	P.icon(w,s,w._drawerButton,"menu",17,"TextPrimary")
	w._searchHit=P.hit(w,w._header,"ToggleSearch")
	w._searchHit.Visible=w._searchEnabled
	P.icon(w,s,w._searchHit,"search",15,"TextSecondary")
	w._searchBox=P.textbox(w,s,w._header,"Search","Filter this page")
	P.surface(w,s,w._searchBox,"Field",G.FieldRadius)
	P.pad(w._searchBox,8,0,8,0)
	w._searchBox.AnchorPoint=Vector2.new(0,0.5); w._searchBox.Visible=false
	w._searchBox.ZIndex=4
	P.rule(w,s,w._header,UDim2.new(0,0,1,-1))
	w._workspace=P.rect(w._well,"Pages")
	w._workspace.ClipsDescendants=true
	w._resize=P.hit(w,w._surface,"ResizeCorner")
	w._resize.AnchorPoint=Vector2.new(1,1); w._resize.Position=UDim2.fromScale(1,1); w._resize.ZIndex=5
	w._resize.Selectable=false
	local grip=P.icon(w,s,w._resize,"resize",10,"TextMuted").Instance
	grip.Position=UDim2.new(1,-7,1,-7)
	w._launcher=P.hit(w,self._host,"ShowRedUi")
	w._launcher.ZIndex=45
	w._launcher.AnchorPoint=Vector2.new(0,1); w._launcher.Position=UDim2.new(0,12,1,-12)
	P.surface(w,s,w._launcher,"Background",G.Well)
	P.icon(w,s,w._launcher,w._profileIcon,24,"Thumb")
	s:Give(w._launcher)
	s:Connect(w._launcher.Activated,function() w:SetVisible(true) end)
	s:Connect(w._surface.Destroying,function() w:Destroy() end)
	s:Connect(w._dragHit.InputBegan,function(i) w:_drag(i,false) end)
	s:Connect(w._resize.InputBegan,function(i) w:_drag(i,true) end)
	s:Connect(w._selector.Activated,function() w:_selectMenu() end)
	s:Connect(w._drawerButton.Activated,function() w:_openDrawer() end)
	s:Connect(w._searchHit.Activated,function()
		if w._searchBox.Visible then
			w._searchBox:ReleaseFocus(); w._searchBox.Visible=false; w._searchBox.Text=""; w:SetSearch("")
		else
			w._searchBox.Visible=true; w._searchBox:CaptureFocus()
		end
	end)
	s:Connect(w._searchBox:GetPropertyChangedSignal("Text"),function() w:SetSearch(w._searchBox.Text) end)
	P.hitState(w,s,w._selector,function() return not w._dead end,function() end,function(on)
		P.paint(w,s,w._selector,"BackgroundColor3",if on then "SurfaceRaised" else "Surface")
	end)
	table.insert(self._windows,w)
	self:_top(w)
	w._slot.Visible=w._visible
	w._launcher.Visible=not w._visible and w._launcherEnabled
	if opts.PersistenceAdapter then w:SetPersistenceAdapter(opts.PersistenceAdapter) end
	w:_layout()
	if opts.Settings then w:CreateSettingsPage() end
	return w
end

function Window:SetVisible(value: boolean): boolean
	if self._dead then return false end
	if type(value)~="boolean" then return U.warn(self,"SetVisible expects a boolean") end
	if value==self._visible then return true end
	self._visible=value
	self._launcher.Visible=not value and self._launcherEnabled
	self._surface.Interactable=value and not self._disabled
	if value then
		self._lib:_top(self)
		self._slot.Visible=true
		self._surface.Position=U.full(0,6)
		Motion.change(self,self._scope,self._surface,"Window",{Position=ZERO})
	else
		self._lib._input:Cancel(self,true)
		O.closeRoot(self._lib,"window hidden",self)
		self:_cancel()
		self._lib:_hideTip()
		Motion.change(self,self._scope,self._surface,"Window",{Position=U.full(0,6)},function()
			if not self._visible then self._slot.Visible=false end
		end)
	end
	return true
end
function Window:_visual()
	if self._dead then return end
	self._surface.Interactable=self._visible and not self._disabled
	for child in pairs(self._children) do child:_visual() end
end
function Window:Toggle(): boolean return self:SetVisible(not self._visible) end
function Window:SetPosition(v: Vector2): boolean
	if self._dead then return false end
	if typeof(v)~="Vector2" or not U.finite(v.X) or not U.finite(v.Y) then return U.warn(self,"SetPosition expects a finite Vector2") end
	self:_move(v,true)
	if self._lib._overlay and self._lib._overlay.win==self then self._lib._overlay:Fit() end
	return true
end
function Window:GetPosition(): Vector2? return if self._dead then nil else self._pos end
function Window:Center(): boolean
	if self._dead then return false end
	self._placed=false; self:_layout(); return true
end
function Window:SetSize(v: Vector2): boolean
	if self._dead then return false end
	if typeof(v)~="Vector2" or not U.finite(v.X) or not U.finite(v.Y) then return U.warn(self,"SetSize expects a finite Vector2") end
	self._desired=Vector2.new(math.clamp(v.X,G.MinWidth,G.MaxWidth),math.clamp(v.Y,G.MinHeight,G.MaxHeight))
	self:_layout()
	return true
end
function Window:GetSize(): Vector2? return if self._dead then nil else self._logical end
function Window:GetLayoutMode(): string?
	return if self._dead then nil elseif self._drawer then "Drawer" elseif self._two then "Columns" else "Stack"
end
function Window:SetScale(v: number): boolean
	if self._dead then return false end
	if not U.finite(v) then return U.warn(self,"SetScale expects a finite number") end
	local n=math.clamp(v,G.ScaleMin,G.ScaleMax)
	if n~=self._scale then
		self._scale=n; self._lib._input:Cancel(self,true); self:_layout()
	end
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetScale(): number? return if self._dead then nil else self._scale end
function Window:GetEffectiveScale(): number? return if self._dead then nil else self._effective end
function Window:SetResizable(v: boolean): boolean
	if self._dead or type(v)~="boolean" then return false end
	self._resizable=v;self._resize.Visible=v;return true
end
function Window:SetAccent(c: Color3, animate: boolean?): boolean
	if self._dead then return false end
	if typeof(c)~="Color3" then return U.warn(self,"SetAccent expects Color3") end
	if self._settingsControls and not self._internalAccent then self._customAccent=c;self._accentOn=true end
	if self._theme.Accent~=c then
		self._theme=P.theme(self._base,c); P.themeRefresh(self,animate)
	end
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetAccent(): Color3? return if self._dead then nil else self._theme.Accent end
function Window:SetTheme(tokens: { [string]: Color3 }): boolean
	if self._dead then return false end
	if type(tokens)~="table" then return U.warn(self,"SetTheme expects a color token table") end
	for k,v in pairs(tokens) do
		if Palette[k]==nil or typeof(v)~="Color3" then return U.warn(self,"unknown theme token or non-Color3 value: "..tostring(k)) end
	end
	for k,v in pairs(tokens) do self._base[k]=v end
	if tokens.Accent and self._settingsControls then self._customAccent=tokens.Accent;self._accentOn=true end
	self._theme=P.theme(self._base,tokens.Accent or self._theme.Accent)
	P.themeRefresh(self)
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetTheme(): { [string]: Color3 }
	if self._dead then return {} end
	local t=table.clone(self._base)
	t.Accent=self._theme.Accent
	return t
end
function Window:SetAnimationsEnabled(v: boolean): boolean
	if self._dead then return false end
	if type(v)~="boolean" then return U.warn(self,"SetAnimationsEnabled expects boolean") end
	self._animations=v
	if not v then Motion.flush(self) end
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetAnimationsEnabled(): boolean return not self._dead and self._animations end
function Window:SetAnimationSpeed(v: number): boolean
	if self._dead then return false end
	if not U.finite(v) then return U.warn(self,"SetAnimationSpeed expects a finite number") end
	self._speed=math.clamp(v,0,2)
	if self._speed==0 then Motion.flush(self) end
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetAnimationSpeed(): number? return if self._dead then nil else self._speed end
function Window:_onDestroy()
	local lib=self._lib
	if lib._input then lib._input:Cancel(self,true) end
	O.closeRoot(lib,"window destroyed",self)
	if lib._tip and lib._tip.anchor:IsDescendantOf(self._slot) then lib:_hideTip() end
	if lib._discardWindowToasts then lib:_discardWindowToasts(self) end
	local ix=table.find(lib._windows,self)
	if ix then table.remove(lib._windows,ix) end
end

function Window:AddPage(options: any): any
	if self._dead then return nil end
	local opts=U.table(options)
	local w=self
	local p=Meta._new(Page,w,w,"Page",opts,P.hit(w,w._nav,"Category",UDim2.new(1,0,0,G.NavStep)))
	p._frame.Name=p._name
	p._navIconName=U.string(opts.Icon,"ring")
	p._navPlate=P.rect(p._frame,"SelectedPlate",U.full(53,49),UDim2.fromScale(0.5,0.5))
	p._navPlate.AnchorPoint=Vector2.new(0.5,0.5)
	P.surface(w,p._scope,p._navPlate,"NavSelected",G.FieldRadius)
	p._navIcon=P.icon(w,p._scope,p._frame,p._navIconName,G.Nav,"TextMuted")
	p._tipAnchor=p._frame
	p._tipHook=true
	O.tooltip(w,p._scope,p._frame,function() return if p._tip~="" then p._tip else p._name end,p)
	P.hitState(w,p._scope,p._frame,function() return p:_accept() end,function() p:Select() end,function(hover)
		p._hover=hover; p:_present()
	end)
	p:_present()
	return p
end
function Page:_present()
	local w=self._win
	local active=w._activePage==self
	self._frame.Interactable=not self:_blocked()
	self._frame.Selectable=self._frame.Interactable
	self._navPlate.Visible=active or (self._hover and not self:_blocked())
	self._navIcon:SetTone(if active then "NavGlyph" elseif self._hover then "TextSecondary" else "Icon")
end
function Page:AddSubPage(options: any): any
	if self._dead then return nil end
	local w=self._win
	local view=P.rect(w._workspace,"SubPage"); view.Visible=false
	local sub=Meta._new(SubPage,w,self,"SubPage",U.table(options),view)
	view.Name=sub._name
	view.Visible=false
	sub._scroll=P.scroll(w,sub._scope,view,"ScrollingContent")
	sub._flow=P.rect(sub._scroll,"Flow",UDim2.new(1,-G.BodyX-G.ScrollGutter,0,0),U.full(G.BodyX,G.BodyY))
	sub._flow.AutomaticSize=Enum.AutomaticSize.Y
	P.list(sub._flow,G.SectionGap)
	sub._columns={}
	sub._split=P.rect(sub._flow,"Columns",UDim2.new(1,0,0,0))
	sub._split.LayoutOrder=2
	sub._split.AutomaticSize=Enum.AutomaticSize.Y
	sub._splitList=P.list(sub._split,G.ColumnGap,true)
	local spacer=P.rect(sub._flow,"CanvasTail",UDim2.new(1,0,0,2))
	spacer.LayoutOrder=3
	w._layoutNodes[sub]=true
	sub._scope:Put("responsive",function() w._layoutNodes[sub]=nil end)
	sub:_layoutSub()
	if not w._activeSub and not sub:_blocked() and sub._visible and self._visible then w:_activate(sub,false) end
	return sub
end
function Page:Select(): boolean
	if self._dead or self:_blocked() or not self._visible then return false end
	if self._last and not self._last._dead and self._last._visible and not self._last:_blocked() then return self._last:Select() end
	for _, sub in ipairs(self:GetChildren()) do
		if sub._visible and not sub:_blocked() then return sub:Select() end
	end
	return false
end
function Page:GetSubPages(): { any } return self:GetChildren() end
function SubPage:Select(): boolean
	if self._dead or self:_blocked() or not self._visible or not self._parent._visible then return false end
	return self._win:_activate(self,true)
end
function SubPage:_visual()
	if self._dead then return end
	self._frame.Visible=self._win._activeSub==self and self._visible and self._parent._visible
	for child in pairs(self._children) do child:_visual() end
end
function SubPage:AddColumn(options: any): any
	if self._dead then return nil end
	local opts=U.table(options)
	local side=U.string(opts.Side,"Left")
	if side~="Left" and side~="Right" and side~="Wide" then U.warn(self,"Side must be Left, Right, or Wide"); return nil end
	if self._columns[side] then return self._columns[side] end
	local holder=P.rect(if side=="Wide" then self._flow else self._split,side,UDim2.new(1,0,0,0))
	holder.AutomaticSize=Enum.AutomaticSize.Y
	local c=Meta._new(Column,self._win,self,"Column",{ Name=side,Order=if side=="Right" then 2 else 1 },holder)
	c._side=side
	self._columns[side]=c
	c._onDestroy=function()
		if self._columns[side]==c then self._columns[side]=nil end
		if not self._dead then self:_layoutSub() end
	end
	P.list(holder,G.SectionGap)
	self:_layoutSub()
	return c
end
function SubPage:AddSection(options: any): any
	if self._dead then return nil end
	local opts=U.table(options)
	local c=self:AddColumn({Side=opts.Side})
	return if c then c:AddSection(opts) else nil
end
function SubPage:_layoutSub()
	local w=self._win
	self._flow.Size=UDim2.new(1,-(G.BodyX+if w._touch then 13 else G.ScrollGutter),0,0)
	local horizontal=w._two
	self._splitList.FillDirection=if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	self._splitList.Padding=UDim.new(0,if horizontal then G.ColumnGap else G.SectionGap)
	for side,col in pairs(self._columns) do
		col._frame.Size=if side=="Wide" or not horizontal then UDim2.new(1,0,0,0)
			else UDim2.new(0.5,-G.ColumnGap/2,0,0)
	end
end
function Column:AddSection(options: any): any
	if self._dead then return nil end
	local sec=Section._create(self._win,self,self._frame,U.table(options))
	self._win:_metaChanged(sec)
	return sec
end
function Section._create(w: any,parent: any?,where: Instance?,opts: any): any
	local frame=P.rect(where,"Section",UDim2.new(1,0,0,0))
	frame.AutomaticSize=Enum.AutomaticSize.Y
	local sec=Meta._new(Section,w,parent,"Section",opts,frame)
	local s=sec._scope
	P.list(frame,0)
	if not opts.Bare then P.surface(w,s,frame,"Surface",G.FieldRadius) end
	local header=P.rect(frame,"SectionHeader",UDim2.new(1,0,0,if opts.Bare then 0 else G.SectionHead))
	header.Visible=not opts.Bare
	sec._title=P.label(w,s,header,"Heading",sec._name,G.T.Section,"TextPrimary",nil,true)
	sec._title.Position=U.full(G.SectionPad,0)
	sec._title.Size=UDim2.new(1,-G.SectionPad*2,1,0)
	P.rule(w,s,header,UDim2.new(0,2,1,-1),UDim2.new(1,-4,0,1))
	local body=P.rect(frame,"Controls",UDim2.new(1,0,0,0))
	body.LayoutOrder=1; body.AutomaticSize=Enum.AutomaticSize.Y
	sec._controls=body
	P.pad(body,if opts.Bare then G.Pad else G.SectionPad,G.SectionLead,if opts.Bare then G.Pad else G.SectionPad,0)
	P.list(body,0)
	local ending=P.rect(frame,"SectionTail",UDim2.new(1,0,0,G.SectionEnd))
	ending.LayoutOrder=2
	return sec
end
function Section:GetControls(): { any } return self:GetChildren() end
function Section:Clear(): boolean
	if self._dead then return false end
	for _, c in ipairs(self:GetControls()) do c:Destroy() end
	return true
end

function Window:_headerUpdate()
	if not self._selector then return end
	local p,s=self._activePage,self._activeSub
	self._title.Text=if p and s then p._name.." / "..s._name else self._name
	self._subTitle.Text=if s and s._desc~="" then s._desc elseif p then p._desc else ""
	self._selector.Visible=s~=nil
	self._selectorLabel.Text=if s then s._name else ""
end
function Window:_activate(sub: any, animate: boolean?): boolean
	if self._dead or sub._dead or sub:_blocked() then return false end
	local old=self._activeSub
	if old==sub then return true end
	O.closeRoot(self._lib,"page",self)
	self._lib:_hideTip()
	self._lib._input:Cancel(self,true)
	local previous=self._activePage
	self._activeSub,self._activePage=sub,sub._parent
	self._activePage._last=sub
	if old and not old._dead then
		local selected=GuiService.SelectedObject
		old:_cancel(); old:_visual()
		if selected and selected:IsDescendantOf(old._frame) then GuiService.SelectedObject=nil end
	end
	if previous and not previous._dead then previous:_present() end
	self._activePage:_present()
	sub:_visual()
	sub:_filter(self._query)
	self:_headerUpdate(); self:_layout()
	if animate and Motion.seconds(self,"Page")>0 then sub._frame.Position=U.full(0,5) end
	Motion.change(self,sub._scope,sub._frame,"Page",{Position=ZERO},nil,not animate)
	return true
end
function Window:GetActivePage(): any return if self._dead then nil else self._activePage end
function Window:GetActiveSubPage(): any return if self._dead then nil else self._activeSub end
function Window:GetPages(): { any }
	local out={}
	for _, a in ipairs(self:GetChildren()) do if a._kind=="Page" then table.insert(out,a) end end
	return out
end
function Window:_metaChanged(owner: any)
	if self._dead then return end
	local current=self._activeSub
	if current and (current._dead or current:_blocked() or not current._visible or not current._parent._visible) then
		for _, page in ipairs(self:GetPages()) do if page:Select() then return end end
		if not current._dead then current._frame.Visible=false end
		local previous=self._activePage
		self._activePage,self._activeSub=nil,nil
		if previous and not previous._dead then previous:_present() end
	end
	if self._activeSub and self._query~="" then self._activeSub:_filter(self._query) end
	if owner._kind=="Page" or owner._kind=="SubPage" or owner==self then self:_headerUpdate() end
end
function SubPage:_filter(q: string)
	local needle=string.lower(q)
	local function match(m: any): boolean
		return string.find(string.lower(m._name.." "..m._desc.." "..table.concat(m._aliases," ")),needle,1,true)~=nil
	end
	for _,col in pairs(self._columns) do
		local visible=0
		for sec in pairs(col._children) do
			local keep=needle=="" or match(sec)
			local any=keep
			for c in pairs(sec._children) do
				local hide=not keep and not match(c)
				if hide and not c._filtered then c:_cancel() end
				c._filtered=hide
				c._frame.Visible=c._visible and not hide
				any=any or (c._visible and not hide)
			end
			sec._filtered=not any
			sec._frame.Visible=sec._visible and any
			if sec._frame.Visible then visible+=1 end
		end
		col._frame.Visible=col._visible and (needle=="" or visible>0)
	end
end
function Window:SetSearch(query: string): boolean
	if self._dead then return false end
	if type(query)~="string" then return U.warn(self,"SetSearch expects a string") end
	self._query=U.trim(query)
	if self._activeSub then self._activeSub:_filter(self._query) end
	return true
end

-- The same option surface serves dropdowns, the subpage selector, drawers and context menus.
function O.choices(w: any, owner: any, anchor: GuiObject, spec: any): any
	local entries, query=spec.Entries or {},""
	local scroll,box,first,rows,rowsScope
	local rowH=math.max(G.PopupRow,w:_target())
	local searchH=if spec.Search then rowH+G.Gap else 0
	local shown={}
	local function filtered()
		shown={}
		for _, r in ipairs(entries) do
			if query=="" or string.find(string.lower(r.Label),query,1,true) then table.insert(shown,r) end
		end
	end
	filtered()
	local o
	o=O.open(w,owner,anchor,{
		Kind=spec.Kind or "Dropdown",Overlap=spec.Overlap~=false,AlignRight=spec.AlignRight,Dim=spec.Dim,
		Measure=function(_,scale)
			return math.max(spec.Width or 80,if spec.FixedWidth then 0 else anchor.AbsoluteSize.X/scale),
				math.min(math.max(1,#shown),spec.MaxRows or G.PopupMaxRows)*rowH+searchH+4
		end,
		Closed=spec.Closed,
	})
	if not o then return nil end
	local s=o.scope
	scroll=P.scroll(w,s,o.pane,"Options")
	scroll.Position=U.full(2,searchH+2)
	scroll.Size=UDim2.new(1,-4,1,-searchH-4)
	scroll.ScrollBarThickness=4
	P.list(scroll,0)
	local render
	if spec.Search then
		box=P.textbox(w,s,o.pane,"SearchOptions","Filter options")
		box.Position=U.full(4,3); box.Size=UDim2.new(1,-8,0,rowH-1)
		P.surface(w,s,box,"Field",G.FieldRadius); P.pad(box,9,0,9,0)
		s:Connect(box:GetPropertyChangedSignal("Text"),function()
			query=string.lower(U.trim(box.Text))
			scroll.CanvasPosition=V0
			filtered(); render()
		end)
	end
	function o:Paint()
		if self.closed or not rowsScope then return end
		for _, r in ipairs(rows) do
			local selected=spec.Selected and spec.Selected(r.entry.Value)
			local hover=r.hover and not r.entry.Disabled
			r.dot.Visible=selected==true
			r.hit.BackgroundTransparency=if selected or hover then 0 else 1
			P.paint(w,rowsScope,r.hit,"BackgroundColor3",if hover then "Field" else "SurfaceRaised")
			r.label.Position=U.full(if r.entry.Icon then 37 elseif selected then 21 else 10,0)
			r.label.Size=UDim2.new(1,-(if r.entry.Icon then 46 elseif selected then 27 else 18),1,0)
			P.paint(w,rowsScope,r.label,"TextColor3",
				if r.entry.Disabled then "TextDisabled" elseif selected or hover or spec.Bright then "TextPrimary" else "TextMuted")
		end
	end
	render=function()
		if o.closed then return end
		local wasFocused=GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(scroll)
		if rowsScope then rowsScope:Destroy() end
		rowsScope=Scope.new(s)
		rows,first={},nil
		if #shown==0 then
			local empty=P.label(w,rowsScope,scroll,"NoOptions",spec.Empty or "No options",G.T.Small,"TextMuted",Enum.TextXAlignment.Center)
			empty.Size=UDim2.new(1,0,0,rowH); rowsScope:Give(empty)
		else
			for ix,entry in ipairs(shown) do
				local hit=P.hit(w,scroll,"Option",UDim2.new(1,-(if #shown>G.PopupMaxRows then 5 else 0),0,rowH))
				hit.LayoutOrder=ix; hit.Active=not entry.Disabled; hit.Selectable=not entry.Disabled
				hit.Interactable=not entry.Disabled; rowsScope:Give(hit)
				P.round(hit,G.Sharp)
				local lbl=P.label(w,rowsScope,hit,"Value",entry.Label,G.T.Body,"TextMuted")
				local dot=P.rect(hit,"SelectedDot",U.full(4,4),UDim2.new(0,9,0.5,-2))
				P.surface(w,rowsScope,dot,"Accent",4)
				if entry.Icon then
					local mark=P.rect(hit,"IconWell",UDim2.new(0,36,1,0))
					P.icon(w,rowsScope,mark,entry.Icon,15,"TextSecondary")
					dot.Position=UDim2.new(1,-11,0.5,-2)
				end
				local r={hit=hit,label=lbl,dot=dot,entry=entry,hover=false}
				table.insert(rows,r)
				if not first and not entry.Disabled then first=hit end
				P.hitState(w,rowsScope,hit,function() return not o.closed and not entry.Disabled end,function()
					if spec.Pick then spec.Pick(entry.Value,o) end
				end,function(on) r.hover=on; o:Paint() end)
			end
		end
		o:Paint()
		o:Fit()
		if wasFocused and first then GuiService.SelectedObject=first end
	end
	function o:SetEntries(list: { any })
		entries=list; filtered(); render()
	end
	render()
	o:Focus(box or first)
	return o
end
function Window:_selectMenu()
	local sub=self._activeSub
	if not sub then return end
	self._selectorOwner=self._selectorOwner or {_win=self}
	if self._selectorOwner._overlay then self._selectorOwner._overlay:Close("outside"); return end
	local entries={}
	for _, a in ipairs(self._activePage:GetSubPages()) do
		if a._visible then table.insert(entries,{Value=a,Label=a._name,Disabled=a:_blocked()}) end
	end
	O.choices(self,self._selectorOwner,self._selector,{
		Entries=entries,Overlap=true,AlignRight=true,Selected=function(v) return self._activeSub==v end,
		Pick=function(v,o) o:Close("page"); v:Select() end,
	})
end
function Window:_openDrawer()
	if self._dead or not self._drawer then return end
	self._drawerOwner=self._drawerOwner or {_win=self}
	if self._drawerOwner._overlay then self._drawerOwner._overlay:Close("outside"); return end
	local entries={}
	for _, p in ipairs(self:GetPages()) do
		if p._visible then table.insert(entries,{Value=p,Label=p._name,Icon=p._navIconName,Disabled=p:_blocked()}) end
	end
	table.insert(entries,{Value="profile",Label="Profile / Settings",Icon=self._profileIcon})
	O.choices(self,self._drawerOwner,self._drawerButton,{
		Entries=entries,Width=215,Kind="Drawer",Overlap=false,Bright=true,Selected=function(v) return self._activePage==v end,
		Pick=function(v,o)
			o:Close("page")
			if v=="profile" then
				if self._profileFn then U.try(self,"profile",self._profileFn,self) else self:_showSettings() end
			else v:Select() end
		end,
	})
end

function P.field(w: any, s: any, parent: Instance, name: string, interactive: boolean?): any
	local f=if interactive then P.hit(w,parent,name) else P.rect(parent,name)
	P.surface(w,s,f,"Field",G.FieldRadius)
	return f
end
function P.afford(w: any,s: any,hit: GuiButton,allowed: ()->boolean,go: (...any)->(),render: (boolean,boolean)->())
	local hover,down=false,false
	P.hitState(w,s,hit,allowed,go,function(v) hover=v; render(hover,down) end)
	s:Connect(hit.InputBegan,function(i)
		if allowed() and (i.UserInputType==MOUSE or i.UserInputType==TOUCH) then down=true;render(hover,down) end
	end)
	s:Connect(hit.InputEnded,function(i)
		if (i.UserInputType==MOUSE or i.UserInputType==TOUCH) and down then down=false; render(hover,false) end
	end)
	s:Connect(hit.MouseLeave,function() if down then down=false; render(false,false) end end)
end
function U.initial(opts: any, fallback: any): any
	if opts.Default~=nil then return opts.Default end
	if opts.Value~=nil then return opts.Value end
	return fallback
end

local Switch = U.class(Row)
function Switch:_normalize(v: any): (boolean, any) return type(v)=="boolean",v end
function Switch:_fallback(): boolean return false end
function Switch:Toggle(silent: boolean?): boolean
	if self._dead then return false end
	return self:SetValue(not self._value,silent)
end
function Switch:_labelState(): string
	return if self._value or self._hover then "TextPrimary" else "TextMuted"
end
function Switch:_render(animate: boolean?)
	local w,s=self._win,self._scope
	local b=self:_blocked()
	local v=self._value
	P.paint(w,s,self._track,"BackgroundColor3",if b then "Track" elseif v then (if self._checkbox then "Accent" else "AccentMuted") else "Track")
	if self._checkbox then
		self._check.Instance.Visible=v
		self._check:SetTone(if b then "TextDisabled" else "Ink")
		self._border.Transparency=if v and not b then 1 else 0.14
	else
		P.paint(w,s,self._thumb,"BackgroundColor3",if b then "TextDisabled" elseif v then "Accent" else "Icon")
		local x=if v then G.ToggleWidth-G.ToggleThumb-2 else 2
		Motion.change(w,s,self._thumb,"Toggle",{Position=UDim2.new(0,x,0.5,-G.ToggleThumb/2)},nil,not animate)
	end
	if self._label then
		P.paint(w,s,self._label,"TextColor3",if b then "TextDisabled" else self:_labelState())
	end
end
function Switch:_layoutExtra()
	if not self._labelHit then return end
	self._labelHit.Size=UDim2.new(1,-self._slotWidth,1,0)
	self._labelExtra=G.Gap/2
end
local function switch(sec: any, opts: any, checkbox: boolean): any
	local c=Row._new(Switch,sec,if checkbox then "Checkbox" else "Toggle",opts,"row")
	local w,s=c._win,c._scope
	c._checkbox=checkbox
	local pocket=c:_slot(10,G.ToggleWidth)
	local hit=c:_input(P.hit(w,pocket,"ToggleHit"))
	local labelHit=P.hit(w,c._body,"ToggleLabelHit")
	c._labelHit=c:_input(labelHit); labelHit.Selectable=false
	local track=P.rect(hit,"Track",if checkbox then U.full(14,14) else U.full(G.ToggleWidth,G.ToggleHeight),UDim2.fromScale(0.5,0.5))
	track.AnchorPoint=Vector2.new(0.5,0.5)
	c._track=track
	P.surface(w,s,track,"Track",if checkbox then 3 else G.ToggleHeight)
	if checkbox then
		c._border=P.stroke(w,s,track,"TextDisabled")
		c._check=P.icon(w,s,track,"check",12,"Ink")
	else
		c._thumb=P.rect(track,"Thumb",U.full(G.ToggleThumb,G.ToggleThumb))
		P.surface(w,s,c._thumb,"Icon",G.ToggleThumb)
	end
	c:_init(opts,U.initial(opts,false))
	local function allowed() return c:_accept() end
	local function go() c:Toggle() end
	local function hover(h) c._hover=h; c:_render(false) end
	P.hitState(w,s,hit,allowed,go,hover)
	P.hitState(w,s,labelHit,allowed,go,hover)
	c:_layoutRow(); c:_present()
	return c
end
function Controls.Toggle(sec: any,opts: any): any return switch(sec,opts,false) end
function Controls.Checkbox(sec: any,opts: any): any return switch(sec,opts,true) end

local Numeric = U.class(Row)
local Slider = U.class(Numeric)
function Numeric:_setup(opts: any, step: number)
	local lo=if U.finite(opts.Min) then opts.Min else 0
	local hi=if U.finite(opts.Max) then opts.Max else 100
	if not U.snapRange(lo,hi) then lo,hi=0,100 end
	self._min,self._max=lo,hi
	self._step=if U.finite(opts.Increment) and opts.Increment>0 then opts.Increment else step
	self._prefix=U.string(opts.Prefix)
	self._suffix=U.string(opts.Suffix)
	self._formatFn=if type(opts.Format)=="function" then opts.Format else nil
end
function Numeric:_normalize(v: any): (boolean, any)
	if not U.finite(v) then return false,nil end
	return true,U.snap(v,self._min,self._max,self._step)
end
function Numeric:_fallback(): number return self._min end
function Numeric:GetMin(): number? return if self._dead then nil else self._min end
function Numeric:GetMax(): number? return if self._dead then nil else self._max end
function Numeric:GetIncrement(): number? return if self._dead then nil else self._step end
function Numeric:GetRange(): (number?,number?)
	if self._dead then return nil,nil end
	return self._min,self._max
end
function Numeric:_resnap()
	local _,d=self:_normalize(self._default)
	self._default=d
	local _,v=self:_normalize(self._value)
	self:_commit(v,false)
	if not self._dead then self:_render(false) end
end
function Numeric:SetRange(lo: number,hi: number): boolean
	if self._dead then return false end
	if not U.snapRange(lo,hi) then return U.warn(self,"SetRange requires finite Min <= Max") end
	self._min,self._max=lo,hi
	self:_resnap()
	return true
end
function Numeric:SetMin(v: number): boolean return self:SetRange(v,self._max) end
function Numeric:SetMax(v: number): boolean return self:SetRange(self._min,v) end
function Numeric:SetIncrement(step: number): boolean
	if self._dead then return false end
	if not U.finite(step) or step<=0 then return U.warn(self,"SetIncrement expects a positive finite number") end
	self._step=step
	self:_resnap()
	return true
end
function Numeric:SetPrefix(text: string?): boolean
	if self._dead then return false end
	if text~=nil and type(text)~="string" then return U.warn(self,"SetPrefix expects string or nil") end
	self._prefix=text or ""; self:_render(false); return true
end
function Numeric:SetSuffix(text: string?): boolean
	if self._dead then return false end
	if text~=nil and type(text)~="string" then return U.warn(self,"SetSuffix expects string or nil") end
	self._suffix=text or ""; self:_render(false); return true
end
function Numeric:SetFormat(fn: ((number)->string)?): boolean
	if self._dead then return false end
	if fn~=nil and type(fn)~="function" then return U.warn(self,"SetFormat expects function or nil") end
	self._formatFn=fn; self:_render(false); return true
end
function Numeric:_display(n: number): string
	local body=tostring(n)
	if self._formatFn then
		local ok,v=U.try(self,"SetFormat",self._formatFn,n)
		if ok and type(v)=="string" then body=v end
	end
	return self._prefix..body..self._suffix
end
function Slider:_normalize(v: any): (boolean, any)
	if not self._range then return Numeric._normalize(self,v) end
	if type(v)~="table" then return false,nil end
	local lo,hi=v[1] or v.Min,v[2] or v.Max
	if not U.finite(lo) or not U.finite(hi) then return false,nil end
	lo,hi=math.min(lo,hi),math.max(lo,hi)
	return true,{U.snap(lo,self._min,self._max,self._step),U.snap(hi,self._min,self._max,self._step)}
end
function Slider:_fallback(): any
	return if self._range then {self._min,self._max} else self._min
end
function Slider:_render(animate: boolean?)
	local w,s=self._win,self._scope
	local v,b=self._value,self:_blocked()
	local lo,hi=if self._range then U.fraction(v[1],self._min,self._max) else 0,U.fraction(if self._range then v[2] else v,self._min,self._max)
	local t=G.SliderThumb
	local widthOffset=t*(1-hi+lo)
	self._fill.Visible=hi>lo or self._range
	P.paint(w,s,self._gradient,"Color",if b then "DisabledSlider" else "SliderColor")
	local direct=not animate or self._dragging
	Motion.change(w,s,self._fill,"Slider",{
		Position=UDim2.new(lo,-lo*t,0,0), Size=UDim2.new(hi-lo,widthOffset,1,0),
	},nil,direct)
	for ix,thumb in ipairs(self._thumbs) do
		local f=if self._range and ix==1 then lo else hi
		P.paint(w,s,thumb,"BackgroundColor3",if b then "TextDisabled" else "Thumb")
		Motion.change(w,s,thumb,"Slider",{Position=UDim2.new(f,(0.5-f)*t,0.5,0)},nil,direct)
	end
	self._number.Text=if self._range then self:_display(v[1])..", "..self:_display(v[2]) else self:_display(v)
	P.paint(w,s,self._number,"TextColor3",if b then "TextDisabled" else "TextPrimary")
end
function Slider:_pointer(point: Vector2): number
	local w=self._track.AbsoluteSize.X
	local t=G.SliderThumb*self._win._effective
	local f=math.clamp((point.X-self._track.AbsolutePosition.X-t/2)/math.max(1,w-t),0,1)
	return self._min+(self._max-self._min)*f
end
function Slider:_apply(n: number, index: number?)
	if self._dead then return end
	if self._range then
		local value=self._value
		if index==1 then self:SetValue({math.min(n,value[2]),value[2]})
		else self:SetValue({value[1],math.max(n,value[1])}) end
	else
		self:SetValue(n)
	end
end
function Slider:OnDragStarted(fn: any): Connection return self._started:Connect(fn) end
function Slider:OnDragEnded(fn: any): Connection return self._ended:Connect(fn) end
function Slider:_begin(input: InputObject)
	if not self:_accept() then return end
	local router=self._win._lib._input
	if not router:IsPointer(input) then return end
	if input.UserInputType==MOUSE then GuiService.SelectedObject=self._sliderHit end
	local index=1
	local function start(pos,origin)
		if self._dead then return end
		self._dragging=true
		if self._range then
			local v=self._value
			local at=self:_pointer(origin)
			index=if math.abs(v[1]-at)<math.abs(v[2]-at) then 1
				elseif v[1]==v[2] and at<v[1] then 1 else 2
		end
		self._thumbIndex=index
		self._started:Fire(self:GetValue(),index)
		if self:_accept() then self:_apply(self:_pointer(pos),index) end
	end
	local touch=input.UserInputType==TOUCH
	router:Claim(input,self,{
		Axis=if touch then "Horizontal" else nil,Scroll=self:_scroll(),Start=start,
		Move=function(p) if self:_accept() then self:_apply(self:_pointer(p),index) end end,
		Tap=function(p) if self:_accept() then start(p,p) end end,
		Finish=function(_,cancelled,began)
			local dragged=self._dragging
			self._dragging=false
			if (began or dragged) and not self._dead then self._ended:Fire(self:GetValue(),cancelled,index) end
		end,
	})
end
local function slider(sec: any,opts: any,range: boolean): any
	local c=Row._new(Slider,sec,if range then "RangeSlider" else "Slider",opts,"numeric")
	local w,s=c._win,c._scope
	c._range=range; c:_setup(opts,0.1); c._thumbIndex=if range then 2 else 1
	c._readoutWidth=if range then 64 else 35
	c._labelScale=1-G.SliderFraction
	c._labelExtra=c._readoutWidth+12
	c._started=Signal.new(s,c,"OnDragStarted")
	c._ended=Signal.new(s,c,"OnDragEnded")
	c._number=P.label(w,s,c._body,"Readout","",G.T.ControlValue,"TextPrimary",Enum.TextXAlignment.Right)
	c._number.AnchorPoint=Vector2.new(1,0)
	c._number.Position=UDim2.new(c._labelScale,-9,0,0)
	c._number.Size=UDim2.new(0,c._readoutWidth,1,0)
	local hit=c:_input(P.hit(w,c._body,"SliderHit",UDim2.new(G.SliderFraction,8,1,0),UDim2.fromScale(1,0)))
	c._layoutExtra=function(self)
		local offset=self._slotWidth
		hit.Size=UDim2.new(G.SliderFraction,8-offset*G.SliderFraction,1,0)
		hit.Position=UDim2.new(1,-offset,0,0)
		self._number.Position=UDim2.new(self._labelScale,-9-offset*self._labelScale,0,0)
	end
	hit.AnchorPoint=Vector2.new(1,0)
	c._sliderHit=hit
	local track=P.rect(hit,"Track",UDim2.new(1,-8,0,G.SliderHeight),UDim2.new(0,8,0.5,0))
	track.AnchorPoint=Vector2.new(0,0.5)
	c._track=track; P.surface(w,s,track,"Track",G.SliderHeight)
	c._fill=P.rect(track,"Fill"); P.surface(w,s,c._fill,"Thumb",G.SliderHeight)
	c._gradient=U.new("UIGradient",c._fill)
	c._thumbs={}
	for ix=1,if range then 2 else 1 do
		local thumb=P.rect(track,"Thumb"..tostring(ix),U.full(G.SliderThumb,G.SliderThumb))
		thumb.AnchorPoint=Vector2.new(0.5,0.5)
		P.surface(w,s,thumb,"Thumb",G.SliderThumb)
		P.stroke(w,s,thumb,"AccentMuted",0.55)
		table.insert(c._thumbs,thumb)
	end
	c:_init(opts,U.initial(opts,c:_fallback()))
	s:Connect(hit.InputBegan,function(i) c:_begin(i) end)
	c._win._lib._input.adjust[hit]=function(key)
		if not c:_accept() then return false end
		local delta=if key==KEY.Left or key==KEY.Down or key==KEY.DPadLeft then -1
			elseif key==KEY.Right or key==KEY.Up or key==KEY.DPadRight then 1 else 0
		if range and (key==KEY.Space or key==KEY.ButtonX) then c._thumbIndex=3-c._thumbIndex; return true end
		if delta==0 and key~=KEY.Home and key~=KEY.End then return false end
		local current=if range then c._value[c._thumbIndex] else c._value
		local value=if key==KEY.Home then c._min elseif key==KEY.End then c._max else current+delta*c._step
		c:_apply(value,c._thumbIndex)
		return true
	end
	s:Put("keyAdjustment",function() w._lib._input.adjust[hit]=nil end)
	c:_layoutRow(); c:_present()
	return c
end
function Controls.Slider(sec: any,opts: any): any return slider(sec,opts,false) end
function Controls.RangeSlider(sec: any,opts: any): any return slider(sec,opts,true) end

local Choice = U.class(Row)
local Dropdown = U.class(Choice)
local Segment = U.class(Choice)

function U.optionValue(v: any): boolean
	local t=typeof(v)
	return t=="string" or t=="boolean" or t=="EnumItem" or (t=="number" and U.finite(v))
end
function U.options(list: any): ({ any }?, any?)
	if not U.array(list) then return nil,nil end
	local rows,index={},{}
	for _, raw in ipairs(list) do
		local v=raw
		if type(raw)=="table" then v=raw.Value end
		if not U.optionValue(v) then return nil,nil end
		if not index[v] then
			local r={Value=v,Label=if type(raw)=="table" then U.string(raw.Label,tostring(v)) else tostring(v),
				Disabled=type(raw)=="table" and raw.Disabled==true}
			table.insert(rows,r); index[v]=r
		end
	end
	return rows,index
end
function Choice:_countAvailable(): number
	local n=0
	for _, r in ipairs(self._entries) do if not r.Disabled then n+=1 end end
	return n
end
function Choice:_limits(): (number,number)
	local n=self:_countAvailable()
	local max=math.min(n,self._maximum or n)
	return math.min(self._minimum or 0,max),max
end
function Choice:_valid(v: any): boolean
	return U.optionValue(v) and self._lookup[v]~=nil and not self._lookup[v].Disabled
end
function Choice:_normalize(v: any): (boolean, any)
	if self._multiple then
		if not U.array(v) then return false,nil end
		local chosen,result={},{}
		for _, a in ipairs(v) do
			if not self:_valid(a) then return false,nil end
			if not chosen[a] then chosen[a]=true; table.insert(result,a) end
		end
		local min,max=self:_limits()
		if #result<min or #result>max then return false,nil end
		return true,result
	end
	if v==nil then return self._allowEmpty or self:_countAvailable()==0,nil end
	return self:_valid(v),v
end
function Choice:_reconcile(v: any, preserve: boolean?): any
	if self._multiple then
		local min,max=self:_limits()
		local result,used={},{}
		if preserve~=false and type(v)=="table" then
			for _, x in ipairs(v) do
				if #result<max and self:_valid(x) and not used[x] then
					used[x]=true; table.insert(result,x)
				end
			end
		end
		for _, r in ipairs(self._entries) do
			if #result>=min then break end
			if not r.Disabled and not used[r.Value] then table.insert(result,r.Value) end
		end
		return result
	end
	if preserve~=false and self:_valid(v) then return v end
	if self._allowEmpty then return nil end
	for _, r in ipairs(self._entries) do if not r.Disabled then return r.Value end end
	return nil
end
function Choice:_fallback(): any return self:_reconcile(nil,false) end
function Choice:GetValues(): { any }
	local out={}
	if not self._dead then for _, r in ipairs(self._entries) do table.insert(out,r.Value) end end
	return out
end
function Choice:SetValues(list: { Option }, preserve: boolean?, silent: boolean?): boolean
	if self._dead then return false end
	local rows,index=U.options(list)
	if not rows then return U.warn(self,"SetValues expects an array of unique scalar values or {Value, Label, Disabled} entries") end
	self._entries,self._lookup=rows,index
	local selected=self:_reconcile(self._value,preserve)
	self._default=self:_reconcile(self._default,true)
	if self._overlay then self._overlay:SetEntries(rows) end
	if self._buildSegments then self:_buildSegments() end
	if not self._dead then self:_render(false) end
	return self:_commit(selected,silent)
end
function Choice:AddValue(raw: any): boolean
	if self._dead then return false end
	local rows=table.clone(self._entries); table.insert(rows,raw)
	return self:SetValues(rows,true)
end
function Choice:RemoveValue(value: OptionValue): boolean
	if self._dead or not self:HasValue(value) then return false end
	local rows={}
	for _, r in ipairs(self._entries) do if r.Value~=value then table.insert(rows,r) end end
	return self:SetValues(rows,true)
end
function Choice:ClearValues(): boolean return self:SetValues({},false) end
function Choice:HasValue(value: OptionValue): boolean
	return not self._dead and U.optionValue(value) and self._lookup[value]~=nil
end
function Choice:_setupOptions(opts: any,multi: boolean)
	self._multiple,self._allowEmpty=multi,opts.AllowEmpty==true
	self._minimum=if U.finite(opts.Minimum) then math.max(0,math.floor(opts.Minimum)) else 0
	self._maximum=if U.finite(opts.Maximum) then math.max(self._minimum,math.floor(opts.Maximum)) else nil
	local rows,index=U.options(opts.Values or {})
	if not rows then U.warn(self,"invalid Values; using an empty list"); rows,index={},{} end
	self._entries,self._lookup=rows,index
	self:_init(opts,U.initial(opts,self:_fallback()))
end
function Choice:_chosen(v: any): boolean
	if self._multiple then return table.find(self._value,v)~=nil end
	return self._value==v
end

function Dropdown:_render()
	local text=self._placeholder
	if self._multiple then
		if #self._value>0 then
			local labels={}
			for _, v in ipairs(self._value) do
				local option=self._lookup[v]
				if option then table.insert(labels,option.Label) end
			end
			if #labels>0 then text=table.concat(labels,", ") end
		end
	elseif self._value~=nil and self._lookup[self._value] then text=self._lookup[self._value].Label end
	self._printed.Text=text
	local w,s=self._win,self._scope
	local b=self:_blocked()
	P.paint(w,s,self._printed,"TextColor3",if b then "TextDisabled" elseif text==self._placeholder then "TextMuted" else "TextPrimary")
	self._arrow:SetTone(if b then "TextDisabled" else "TextSecondary")
	P.paint(w,s,self._field,"BackgroundColor3",if b then "SurfaceRaised" elseif self._hover then "SurfaceRaised" else "Field")
	if self._overlay and self._overlay.Paint then self._overlay:Paint() end
end
function Dropdown:IsOpen(): boolean return not self._dead and self._overlay~=nil end
function Dropdown:Open(): boolean
	if self._dead or self:_blocked() or not self:_shown() then return false end
	if self:IsOpen() then return true end
	local o=O.choices(self._win,self,self._field,{
		Entries=self._entries,Search=self._searchable,Overlap=not self._win._touch,Bright=false,
		Selected=function(v) return self:_chosen(v) end,
		Pick=function(v,popup)
			if self._multiple then self:ToggleValue(v)
			else self:SetValue(v); if not popup.closed then popup:Close("select") end end
		end,
		Closed=function(reason)
			if not self._dead then
				self._arrow.Instance.Rotation=0
				self._closed:Fire(reason)
			end
		end,
	})
	if not o then return false end
	self._arrow.Instance.Rotation=180
	self._opened:Fire()
	return true
end
function Dropdown:Close(): boolean
	if self._dead or not self._overlay then return false end
	return self._overlay:Close("api")
end
function Dropdown:Toggle(): boolean
	if self:IsOpen() then return self:Close() end
	return self:Open()
end
function Dropdown:OnOpened(fn: any): Connection return self._opened:Connect(fn) end
function Dropdown:OnClosed(fn: any): Connection return self._closed:Connect(fn) end
function Dropdown:SetSearchable(v: boolean): boolean
	if self._dead then return false end
	if type(v)~="boolean" then return U.warn(self,"SetSearchable expects boolean") end
	if self._searchable~=v then
		self._searchable=v
		if self:IsOpen() then self:Close(); self:Open() end
	end
	return true
end
function Dropdown:SetPlaceholder(v: string?): boolean
	if self._dead then return false end
	if v~=nil and type(v)~="string" then return U.warn(self,"SetPlaceholder expects string or nil") end
	self._placeholder=v or "–"; self:_render(); return true
end
function Dropdown:Select(v: OptionValue, silent: boolean?): boolean
	if self._dead or not self._multiple or not self:_valid(v) then return false end
	if self:_chosen(v) then return true end
	local list=self:GetValue()
	local _,max=self:_limits()
	if #list>=max then return false end
	table.insert(list,v)
	return self:SetValue(list,silent)
end
function Dropdown:Deselect(v: OptionValue, silent: boolean?): boolean
	if self._dead or not self._multiple then return false end
	local list=self:GetValue()
	local at=table.find(list,v)
	if not at then return true end
	local min=self:_limits()
	if #list<=min then return false end
	table.remove(list,at)
	return self:SetValue(list,silent)
end
function Dropdown:ToggleValue(v: OptionValue, silent: boolean?): boolean
	if self._dead or not self._multiple then return false end
	if self:_chosen(v) then return self:Deselect(v,silent) end
	return self:Select(v,silent)
end
function Dropdown:SelectAll(silent: boolean?): boolean
	if self._dead or not self._multiple then return false end
	local list={}
	local _,max=self:_limits()
	for _, r in ipairs(self._entries) do
		if #list>=max then break end
		if not r.Disabled then table.insert(list,r.Value) end
	end
	return self:SetValue(list,silent)
end
function Dropdown:ClearSelection(silent: boolean?): boolean
	if self._dead or not self._multiple then return false end
	return self:SetValue(self:_reconcile(nil,false),silent)
end
function Dropdown:_limit(key: string, v: number?): boolean
	if self._dead or not self._multiple then return false end
	if v~=nil and (not U.finite(v) or v<0 or v%1~=0) then return U.warn(self,"selection limit expects a non-negative integer or nil") end
	if (key=="_maximum" and v and v<self._minimum) or (key=="_minimum" and v and self._maximum and v>self._maximum) then
		return U.warn(self,"Minimum cannot exceed Maximum")
	end
	self[key]=v or (if key=="_minimum" then 0 else nil)
	self._default=self:_reconcile(self._default,true)
	return self:_commit(self:_reconcile(self._value,true),false)
end
function Dropdown:SetMinimum(v: number?): boolean return self:_limit("_minimum",v) end
function Dropdown:SetMaximum(v: number?): boolean return self:_limit("_maximum",v) end
local function dropdown(sec: any,opts: any,multi: boolean): any
	local c=Row._new(Dropdown,sec,if multi then "MultiDropdown" else "Dropdown",opts,"field")
	local w,s=c._win,c._scope
	c._placeholder=U.string(opts.Placeholder,"–")
	c._searchable=opts.Searchable==true
	c._opened=Signal.new(s,c,"OnOpened")
	c._closed=Signal.new(s,c,"OnClosed")
	c:_setupOptions(opts,multi)
	c._field=c:_input(P.field(w,s,c._body,"DropdownField",true))
	c._printed=P.label(w,s,c._field,"CurrentOption","",G.T.Body)
	c._printed.Position=U.full(G.FieldInset,0); c._printed.Size=UDim2.new(1,-2*G.FieldInset-20,1,0)
	local endcap=P.rect(c._field,"ChevronWell",UDim2.new(0,28,1,0),UDim2.new(1,-28,0,0))
	c._arrow=P.icon(w,s,endcap,"chevron",12,"TextSecondary")
	P.hitState(w,s,c._field,function() return c:_accept() end,function() c:Toggle() end,function(on)
		c._hover=on; c:_render()
	end)
	c:_layoutRow(); c:_present()
	return c
end
function Controls.Dropdown(sec: any,opts: any): any return dropdown(sec,opts,false) end
function Controls.MultiDropdown(sec: any,opts: any): any return dropdown(sec,opts,true) end

function Segment:_render()
	local w,s=self._win,self._segmentScope
	if not s then return end
	local disabled=self:_blocked()
	for _, item in ipairs(self._segments) do
		local chosen=self._value==item.option.Value
		local b=disabled or item.option.Disabled
		item.hit.Selectable=not b; item.hit.Interactable=not b
		P.paint(w,s,item.hit,"BackgroundColor3",if chosen and not self._radio and not b then "Accent"
			elseif item.hover and not b then "AccentHover" else "Field")
		P.paint(w,s,item.text,"TextColor3",if b then "TextDisabled" elseif chosen and not self._radio then "Ink" else "TextPrimary")
		if item.dot then
			item.dot.Visible=chosen
			P.paint(w,s,item.dot,"BackgroundColor3",if b then "TextDisabled" else "Accent")
		end
	end
end
function Segment:_customHeight(h: number): number
	local count=math.max(1,math.ceil(#(self._entries or {})/(self._segmentColumns or 1)))
	return (if self._name=="" then 0 else G.FieldLabel)+count*(math.max(G.Field,self._win:_target())+G.Gap/2)+3
end
function Segment:_layoutExtra(target: number)
	if not self._segments then return end
	local cols=self._segmentColumns
	local h=math.max(G.Field,target)
	local head=if self._name=="" then 0 else G.FieldLabel
	self._label.Size=UDim2.new(1,0,0,head)
	for i, r in ipairs(self._segments) do
		local col,row=(i-1)%cols,math.floor((i-1)/cols)
		r.hit.Position=UDim2.new(col/cols,col*G.Gap/(2*cols),0,head+row*(h+G.Gap/2))
		r.hit.Size=UDim2.new(1/cols,-G.Gap/2+G.Gap/(2*cols),0,h)
	end
end
function Segment:_buildSegments()
	local s,w=self._scope,self._win
	if self._segmentScope then self._segmentScope:Destroy() end
	local t=Scope.new(s); self._segmentScope=t
	self._segments={}
	for _,opt in ipairs(self._entries) do
		local hit=P.field(w,t,self._body,"Segment",true); t:Give(hit)
		local left=if self._radio then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
		local text=P.label(w,t,hit,"SegmentText",opt.Label,G.T.Body,"TextPrimary",left)
		local marker
		if self._radio then
			text.Position=U.full(30,0); text.Size=UDim2.new(1,-38,1,0)
			local ring=P.rect(hit,"RadioWell",U.full(14,14),UDim2.new(0,8,0.5,-7))
			P.surface(w,t,ring,"Track",8); P.stroke(w,t,ring,"TextMuted")
			marker=P.rect(ring,"Selected",U.full(8,8),U.full(3,3)); P.surface(w,t,marker,"Accent",4)
		end
		local rec={option=opt,hit=hit,text=text,dot=marker}
		table.insert(self._segments,rec)
		P.hitState(w,t,hit,function() return self:_accept() and not opt.Disabled end,function() self:SetValue(opt.Value) end,
			function(on) rec.hover=on; self:_render() end)
	end
	self:_layoutRow(); self:_render()
end
local function segment(sec: any,opts: any,radio: boolean): any
	local c=Row._new(Segment,sec,if radio then "Radio" else "Segmented",opts,"field")
	c._segmentColumns=if radio then 1 elseif U.finite(opts.Columns) then math.clamp(math.floor(opts.Columns),1,4) else 2
	c._radio=radio
	c:_setupOptions(opts,false)
	c:_buildSegments(); c:_present()
	return c
end
function Controls.Segmented(sec: any,opts: any): any return segment(sec,opts,false) end
function Controls.Radio(sec: any,opts: any): any return segment(sec,opts,true) end

local Button = U.class(Row)
function Button:_render(animate: boolean?)
	local w,s=self._win,self._scope
	local b=self:_blocked() or self._loading
	local style=self._style
	local tone=if b then "SurfaceRaised" elseif self._pressed then "AccentMuted" elseif self._hover then "AccentHover"
		elseif style=="Primary" or style=="Square" then "Accent" elseif style=="Destructive" then "Error" else "Field"
	local ghost=(style=="Ghost" or style=="Icon") and not self._hover and not self._pressed
	self._hit.BackgroundTransparency=if ghost then 1 else 0
	P.tint(w,s,self._hit,tone,if self._pressed then "Press" else "Hover",animate)
	if self._text then
		self._text.Text=if self._loading then "Working…" else self._name
		P.paint(w,s,self._text,"TextColor3",if b then "TextDisabled"
			elseif tone=="Accent" or tone=="Error" then "Ink" else "TextPrimary")
	end
	if self._icon then self._icon:SetTone(if b then "TextDisabled" elseif tone=="Accent" or tone=="Error" then "Ink" else "TextSecondary") end
	self._hit.Interactable=not b; self._hit.Selectable=not b
end
function Button:_layoutExtra(target: number)
	if not self._hit then return end
	local compact=self._style=="Square" or self._style=="Icon"
	local z=math.max(G.Field,target)
	self._hit.Size=if compact then U.full(z,z) else UDim2.new(1,0,0,z)
	self._hit.Position=UDim2.fromScale(0,0.5)
	self._hit.AnchorPoint=Vector2.new(0,0.5)
	if self._text then
		self._text.Visible=not compact
		self._text.Position=U.full(if self._icon then 28 else 5,0)
		self._text.Size=UDim2.new(1,-(if self._icon then 36 else 10),1,0)
	end
	if self._icon then
		self._icon.Instance.Position=if compact then UDim2.fromScale(0.5,0.5) else UDim2.new(0,15,0.5,0)
	end
end
function Button:SetName(v: string): boolean
	if not Meta.SetName(self,v) then return false end
	self:_render(); return true
end
Button.SetText=Button.SetName
Button.GetText=Meta.GetName
function Button:SetIcon(icon: string?): boolean
	if self._dead then return false end
	if icon~=nil and type(icon)~="string" then return U.warn(self,"SetIcon expects string or nil") end
	if self._icon then self._icon:Destroy(); self._icon=nil end
	if icon then self._icon=P.icon(self._win,self._scope,self._hit,icon,14,"TextSecondary") end
	self:_layoutRow(); self:_render(); return true
end
function Button:SetStyle(style: string): boolean
	if self._dead then return false end
	if style~="Primary" and style~="Secondary" and style~="Ghost" and style~="Icon" and style~="Destructive" and style~="Square" then
		return U.warn(self,"unknown button style")
	end
	self._style=style; self:_layoutRow(); self:_render(); return true
end
function Button:SetLoading(v: boolean): boolean
	if self._dead then return false end
	if type(v)~="boolean" then return U.warn(self,"SetLoading expects boolean") end
	self._loading=v; self:_render(); return true
end
function Button:IsLoading(): boolean return not self._dead and self._loading==true end
function Button:SetCallback(fn: (() -> ())?): boolean
	if self._dead then return false end
	if fn~=nil and type(fn)~="function" then return U.warn(self,"SetCallback expects function or nil") end
	self._callback=fn; return true
end
function Button:Fire(): boolean
	if self._dead or self:_blocked() or self._loading then return false end
	local ok=U.try(self,"Fire",self._callback,self)
	return ok
end
function Controls.Button(sec: any,opts: any): any
	local c=Row._new(Button,sec,"Button",opts,"flat")
	local w,s=c._win,c._scope
	c._hit=c:_input(P.field(w,s,c._body,"Button",true)); c._style="Secondary"
	c._text=P.label(w,s,c._hit,"Text",c._name,G.T.Body,"TextPrimary",Enum.TextXAlignment.Center)
	c:SetIcon(opts.Icon)
	if opts.Style then c:SetStyle(opts.Style) end
	if opts.Text then c:SetText(opts.Text) end
	c:SetCallback(opts.Callback)
	P.afford(w,s,c._hit,function() return c:_accept() and not c._loading end,function() c:Fire() end,function(h,p)
		c._hover,c._pressed=h,p; c:_render(true)
	end)
	c:_layoutRow(); c:_present()
	return c
end

-- Text and number fields keep edit buffers separate from committed values.
local Input = U.class(Row)
local NumberInput = U.class(Numeric)

function Input:_normalize(v: any): (boolean, any)
	if type(v)~="string" then return false,nil end
	local value=U.compact(v,self._limitLen)
	if self._validator then
		local ok,result,message=U.try(self,"validation",self._validator,value)
		if not ok or result==false then return false,message or "Invalid value" end
	end
	return true,value
end
function Input:_fallback(): string return "" end
function Input:_render()
	local w,s=self._win,self._scope
	local b=self:_blocked()
	if self._box.Text~=(self._value or "") then
		self._editingWrite=true
		self._box.Text=self._value or ""
		self._editingWrite=false
	end
	self._box.TextEditable=not b and not self._readonly
	P.paint(w,s,self._box,"TextColor3",if b then "TextDisabled" else "TextPrimary")
	P.paint(w,s,self._field,"BackgroundColor3",if b then "SurfaceRaised" else "Field")
	P.paint(w,s,self._focusStroke,"Color",if self._invalid then "Error" else "Focus")
	self._focusStroke.Transparency=if self._invalid or self._focused then 0.18 else 1
end
function Input:SetValue(v: any,silent: boolean?): boolean
	if self._dead then return false end
	local ok,n=self:_normalize(v)
	if not ok then return U.warn(self,"input does not pass validation") end
	self._invalid=false
	local accepted=self:_commit(n,silent)
	if not self._dead and self._box.Text~=n then self:_render() end
	return accepted
end
function Input:SetPlaceholder(v: string): boolean
	if self._dead then return false end
	if type(v)~="string" then return U.warn(self,"SetPlaceholder expects string") end
	self._box.PlaceholderText=v; return true
end
function Input:SetMaxLength(v: number?): boolean
	if self._dead then return false end
	if v~=nil and (not U.finite(v) or v<0 or v%1~=0) then return U.warn(self,"SetMaxLength expects a non-negative integer or nil") end
	local old=self._limitLen
	self._limitLen=v
	local ok,new=self:_normalize(self._value)
	if not ok then self._limitLen=old; return U.warn(self,"current value would fail validation with that length") end
	local defaultOK,d=self:_normalize(self._default)
	self._default=if defaultOK then d else new
	return self:_commit(new,false)
end
function Input:SetValidation(fn: ((string)->(boolean,string?))?): boolean
	if self._dead then return false end
	if fn~=nil and type(fn)~="function" then return U.warn(self,"SetValidation expects function or nil") end
	self._validator=fn
	local ok=self:_normalize(self._value)
	self._invalid=not ok
	self:_render()
	return true
end
function Input:Focus(): boolean
	if self._dead or not self:_accept() or self._readonly then return false end
	self._box:CaptureFocus(); return true
end
function Input:ReleaseFocus(): boolean
	if self._dead then return false end
	self._box:ReleaseFocus(); return true
end
function Input:Clear(silent: boolean?): boolean return self:SetValue("",silent) end
function Input:SetReadOnly(v: boolean): boolean
	if self._dead then return false end
	if type(v)~="boolean" then return U.warn(self,"SetReadOnly expects boolean") end
	self._readonly=v
	if v then self._box:ReleaseFocus() end
	self:_render(); return true
end
function Input:OnSubmitted(fn: any): Connection return self._submitted:Connect(fn) end
function Controls.Input(sec: any,opts: any): any
	local c=Row._new(Input,sec,"Input",opts,"field")
	local w,s=c._win,c._scope
	c._field=P.field(w,s,c._body,"InputField")
	c._box=c:_input(P.textbox(w,s,c._field,"Text",U.string(opts.Placeholder)))
	P.pad(c._box,G.FieldInset,0,G.FieldInset,0)
	c._focusStroke=P.stroke(w,s,c._field,"Focus",1)
	c._limitLen=if U.finite(opts.MaxLength) then math.max(0,math.floor(opts.MaxLength)) else nil
	c._readonly=opts.ReadOnly==true
	c._validator=if type(opts.Validation)=="function" then opts.Validation else nil
	c._submitted=Signal.new(s,c,"OnSubmitted")
	c:_init(opts,U.initial(opts,""))
	-- A validation predicate may reject the initial empty edit. The committed type stays string.
	c._value=c._value or ""; c._default=c._default or ""
	s:Connect(c._box.Focused,function()
		if not c:_accept() or c._readonly then c._box:ReleaseFocus(); return end
		c._focused=true; c:_render()
	end)
	s:Connect(c._box:GetPropertyChangedSignal("Text"),function()
		if c._dead or c._editingWrite or c:_blocked() or c._readonly then return end
		local candidate=c._box.Text
		local ok,val=c:_normalize(candidate)
		c._invalid=not ok
		P.paint(w,s,c._focusStroke,"Color",if ok then "Focus" else "Error")
		c._focusStroke.Transparency=if c._focused or not ok then 0.18 else 1
		if ok then
			c:_commit(val,false)
			if not c._dead and val~=candidate then c:_render() end
		end
	end)
	s:Connect(c._box.FocusLost,function(enter)
		if c._dead then return end
		local ok,val=c:_normalize(c._box.Text)
		c._focused=false
		c._invalid=false
		if ok and not c:_blocked() and not c._readonly then c:_commit(val,false) end
		if not c._dead then
			c:_render()
			if ok and enter and not c:_blocked() and not c._readonly then c._submitted:Fire(c:GetValue()) end
		end
	end)
	c:_layoutRow(); c:_present()
	return c
end

function NumberInput:_render()
	local w,s=self._win,self._scope
	local b=self:_blocked()
	self._box.Text=if self._focused then tostring(self._value) else self:_display(self._value)
	self._box.TextEditable=not b
	P.paint(w,s,self._box,"TextColor3",if b then "TextDisabled" else "TextPrimary")
	P.paint(w,s,self._field,"BackgroundColor3",if b then "SurfaceRaised" else "Field")
	self._focusStroke.Transparency=if self._focused then 0.28 else 1
	for _, icon in ipairs(self._adjustIcons) do icon:SetTone(if b then "TextDisabled" else "TextSecondary") end
end
function NumberInput:_layoutExtra(target: number)
	if not self._box then return end
	local width=math.max(G.Field,target)
	self._box.Size=UDim2.new(1,-2*width,1,0)
	for i,h in ipairs(self._adjustHits) do
		h.Size=UDim2.new(0,width,1,0); h.Position=UDim2.new(1,-(3-i)*width,0,0)
	end
end
function NumberInput:Increment(silent: boolean?): boolean
	if self._dead then return false end
	return self:SetValue(math.min(self._max,self._value+self._step),silent)
end
function NumberInput:Decrement(silent: boolean?): boolean
	if self._dead then return false end
	return self:SetValue(math.max(self._min,self._value-self._step),silent)
end
NumberInput.Focus=Input.Focus
NumberInput.ReleaseFocus=Input.ReleaseFocus
NumberInput.OnSubmitted=Input.OnSubmitted
function Controls.NumberInput(sec: any,opts: any): any
	local c=Row._new(NumberInput,sec,"NumberInput",opts,"field")
	local w,s=c._win,c._scope
	c:_setup(opts,1)
	c:_init(opts,U.initial(opts,c._min))
	c._field=P.field(w,s,c._body,"NumberField")
	c._box=c:_input(P.textbox(w,s,c._field,"NumericText",""))
	P.pad(c._box,G.FieldInset,0,6,0)
	c._focusStroke=P.stroke(w,s,c._field,"Focus",1)
	c._adjustHits,c._adjustIcons={},{}
	c._submitted=Signal.new(s,c,"OnSubmitted")
	for i,icon in ipairs({"minus","plus"}) do
		local h=c:_input(P.hit(w,c._field,icon))
		table.insert(c._adjustHits,h)
		table.insert(c._adjustIcons,P.icon(w,s,h,icon,12,"TextSecondary"))
		P.hitState(w,s,h,function() return c:_accept() end,function()
			if i==1 then c:Decrement() else c:Increment() end
		end)
	end
	s:Connect(c._box.Focused,function()
		if not c:_accept() then c._box:ReleaseFocus(); return end
		c._focused=true; c:_render()
	end)
	s:Connect(c._box.FocusLost,function(enter)
		if c._dead then return end
		local v=tonumber(c._box.Text)
		c._focused=false
		local ok=not c:_blocked() and U.finite(v)
		if ok then c:SetValue(v) end
		if not c._dead then c:_render(); if enter and ok then c._submitted:Fire(c:GetValue()) end end
	end)
	c:_layoutRow(); c:_present()
	return c
end

local Keybind=U.class(Row)
local BindModes={Toggle=true,Hold=true,Press=true,Always=true}
function Keybind:_normalize(key: any): (boolean, any)
	if key==nil then return true,nil end
	if typeof(key)~="EnumItem" then return false,nil end
	if key.EnumType==Enum.KeyCode then
		if key==KEY.Unknown or (not self._controller and (key.Name:match("^Button") or key.Name:match("^DPad") or key.Name:match("^Thumbstick"))) then return false,nil end
		return true,key
	end
	return key==MOUSE or key==Enum.UserInputType.MouseButton2 or key==Enum.UserInputType.MouseButton3,key
end
function Keybind:_fallback(): any return nil end
function Keybind:_render()
	local b=self:_blocked()
	local v=self._value
	local m=if v and v.EnumType==Enum.UserInputType then string.gsub(v.Name,"MouseButton","Mouse ") elseif v then v.Name else "Unbound"
	self._printed.Text=if self._capture then "Press a key…" else m
	P.paint(self._win,self._scope,self._printed,"TextColor3",if b then "TextDisabled" elseif self._capture or self._active then "Accent" else "TextPrimary")
	P.paint(self._win,self._scope,self._field,"BackgroundColor3",if self._capture then "AccentMuted" else "Field")
	if b then self:CancelCapture(); self:_activeState(false,false)
	elseif self._mode=="Always" then self:_activeState(true,self._inSetMode~=true) end
end
function Keybind:_activeState(on: boolean, silent: boolean?)
	if self._active==on then return end
	self._active=on
	if self._printed and not self._dead then
		P.paint(self._win,self._scope,self._printed,"TextColor3",if self:_blocked() then "TextDisabled" elseif self._capture or on then "Accent" else "TextPrimary")
	end
	if not silent and not self._dead then
		if on then self._activated:Fire(self._value,self._mode) else self._deactivated:Fire(self._value,self._mode) end
	end
end
function Keybind:_press(key: EnumItem)
	if self._dead or self:_blocked() or key~=self._value or self._down or self._mode=="Always" then return end
	self._down=true
	if self._mode=="Toggle" then self:_activeState(not self._active,false)
	elseif self._mode=="Hold" then self:_activeState(true,false)
	elseif self._mode=="Press" then
		self:_activeState(true,false)
		if not self._dead then self:_activeState(false,false) end
	end
end
function Keybind:_release(silent: boolean?, key: EnumItem?)
	if self._dead or (key and key~=self._value) then return end
	self._down=false
	if self._mode=="Hold" then self:_activeState(false,silent) end
end
function Keybind:_captured(key: EnumItem)
	local ok=self:_normalize(key)
	if not ok then return end
	self:CancelCapture()
	self:SetKey(key)
end
function Keybind:GetKey(): EnumItem? return self:GetValue() end
function Keybind:SetValue(v: any,silent: boolean?): boolean
	if self._dead then return false end
	local ok,key=self:_normalize(v)
	if not ok then return U.warn(self,"SetKey expects a supported KeyCode, mouse button, or nil") end
	if key==self._value then return true end
	self._down=false
	if self._mode~="Always" then self:_activeState(false,silent) end
	return self:_commit(key,silent)
end
Keybind.SetKey=Keybind.SetValue
function Keybind:GetMode(): string? return if self._dead then nil else self._mode end
function Keybind:SetMode(v: string,silent: boolean?): boolean
	if self._dead then return false end
	if type(v)~="string" or not BindModes[v] then return U.warn(self,"mode must be Toggle, Hold, Press, or Always") end
	if self._mode==v then return true end
	self._down=false
	self._mode=v
	self:_activeState(v=="Always" and not self:_blocked(),silent)
	if not self._dead then
		self._inSetMode=silent==true; self:_render(); self._inSetMode=nil
		if not silent then self._modeChanged:Fire(v) end
	end
	return true
end
function Keybind:IsActive(): boolean return not self._dead and self._active end
function Keybind:IsCapturing(): boolean return not self._dead and self._capture==true end
function Keybind:BeginCapture(): boolean
	if self._dead or not self:_accept() then return false end
	local router=self._win._lib._input
	router:ReleaseKeys(); router.capture=self; self._capture=true
	self:_render()
	return true
end
function Keybind:CancelCapture(): boolean
	if self._dead or not self._capture then return false end
	local r=self._win._lib._input
	if r.capture==self then r.capture=nil end
	self._capture=false
	self:_render(); return true
end
function Keybind:OnActivated(fn: any): Connection return self._activated:Connect(fn) end
function Keybind:OnDeactivated(fn: any): Connection return self._deactivated:Connect(fn) end
function Keybind:OnModeChanged(fn: any): Connection return self._modeChanged:Connect(fn) end
function Controls.Keybind(sec: any,opts: any): any
	local c=Row._new(Keybind,sec,"Keybind",opts,if opts.Compact then "flat" else "field")
	local w,s=c._win,c._scope
	local r=w._lib._input
	c._controller=opts.Gamepad~=false
	c._mode=if BindModes[opts.Mode] then opts.Mode else "Toggle"
	c._active=c._mode=="Always" and not c:_blocked()
	c._activated=Signal.new(s,c,"OnActivated")
	c._deactivated=Signal.new(s,c,"OnDeactivated")
	c._modeChanged=Signal.new(s,c,"OnModeChanged")
	c:_init(opts,U.initial(opts,opts.Key))
	if opts.Compact then
		c._hit=c:_input(P.field(w,s,c._body,"Bind",true))
		c._field=c._hit
		c._layoutExtra=function(self,target)
			self._field.Size=UDim2.new(1,0,0,math.max(target,G.Field))
			self._field.Position=U.full(0,2)
		end
	else
		c._field=c:_input(P.field(w,s,c._body,"Bind",true))
	end
	c._printed=P.label(w,s,c._field,"Key","",G.T.Body,"TextPrimary",Enum.TextXAlignment.Center)
	P.hitState(w,s,c._field,function() return c:_accept() end,function()
		if c._capture then c:CancelCapture() else c:BeginCapture() end
	end)
	r.keys[c]=true
	s:Put("bind",function() r.keys[c]=nil; if r.capture==c then r.capture=nil end end)
	c:_layoutRow(); c:_present()
	return c
end

local Progress=U.class(Numeric)
function Progress:_render()
	local w,s=self._win,self._scope
	local f=U.fraction(self._value,self._min,self._max)
	Motion.change(w,s,self._fill,"Slider",{Size=UDim2.new(f,0,1,0)})
	P.paint(w,s,self._fill,"BackgroundColor3",if self:_blocked() then "TextDisabled" else "Accent")
	self._printed.Text=string.format("%d%%",math.floor(f*100+0.5))
end
function Controls.Progress(sec: any,opts: any): any
	local c=Row._new(Progress,sec,"Progress",opts,"field")
	local w,s=c._win,c._scope
	c:_setup(opts,0.01); c:_init(opts,U.initial(opts,c._min))
	c._field=P.field(w,s,c._body,"ProgressField")
	c._field.ClipsDescendants=true
	c._fill=P.rect(c._field,"Progress"); P.surface(w,s,c._fill,"Accent",G.FieldRadius)
	c._printed=P.label(w,s,c._field,"Percentage","",G.T.Small,"TextPrimary",Enum.TextXAlignment.Center,true)
	c._printed.ZIndex=2
	c:_layoutRow(); c:_present(); return c
end

local Color = U.class(Row)
local WHITE,BLACK=CL(255,255,255),CL(0,0,0)
local Hue = ColorSequence.new({
	ColorSequenceKeypoint.new(0,CL(255,0,0)),ColorSequenceKeypoint.new(1/6,CL(255,255,0)),
	ColorSequenceKeypoint.new(2/6,CL(0,255,0)),ColorSequenceKeypoint.new(3/6,CL(0,255,255)),
	ColorSequenceKeypoint.new(4/6,CL(0,0,255)),ColorSequenceKeypoint.new(5/6,CL(255,0,255)),
	ColorSequenceKeypoint.new(1,CL(255,0,0)),
})
function Color:_normalize(v: any): (boolean, any)
	if typeof(v)~="Color3" or not U.finite(v.R) or not U.finite(v.G) or not U.finite(v.B) then return false,nil end
	return true,Color3.new(math.clamp(v.R,0,1),math.clamp(v.G,0,1),math.clamp(v.B,0,1))
end
function Color:_fallback(): Color3 return WHITE end
function Color:_derive(c: Color3)
	local h,s,v=c:ToHSV()
	if s>0 and v>0 then self._h=h end
	self._s,self._v=s,v
end
function Color:_set(c: Color3,alpha: number,silent: boolean?,keepHue: boolean?): boolean
	if self._dead then return false end
	if c==self._value and alpha==self._alpha then self:_render(); return true end
	self._value,self._alpha=c,alpha
	if not keepHue then self:_derive(c) end
	self:_render()
	if self._react then U.try(self,"color dependency",self._react,c,alpha) end
	if not self._dead and not silent then self._changed:Fire(c,alpha) end
	return true
end
function Color:SetValue(v: Color3,silent: boolean?): boolean
	if self._dead then return false end
	local ok,c=self:_normalize(v)
	if not ok then return U.warn(self,"SetValue expects a finite Color3") end
	return self:_set(c,self._alpha,silent)
end
Color.SetColor=Color.SetValue
Color.GetColor=Value.GetValue
function Color:GetAlpha(): number? return if self._dead then nil else self._alpha end
function Color:SetAlpha(v: number,silent: boolean?): boolean
	if self._dead then return false end
	if not U.finite(v) then return U.warn(self,"SetAlpha expects a finite number") end
	return self:_set(self._value,math.clamp(v,0,1),silent,true)
end
function Color:SetDefaultAlpha(v: number): boolean
	if self._dead or not U.finite(v) then return false end
	self._defaultAlpha=math.clamp(v,0,1); return true
end
function Color:Reset(silent: boolean?): boolean
	if self._dead then return false end
	return self:_set(self._default,self._defaultAlpha,silent)
end
function Color:GetHSV(): (number?,number?,number?)
	if self._dead then return nil,nil,nil end
	return self._h,self._s,self._v
end
function Color:SetHSV(h: number,s: number,v: number,silent: boolean?): boolean
	if self._dead then return false end
	if not U.finite(h) or not U.finite(s) or not U.finite(v) then return U.warn(self,"HSV needs three finite numbers") end
	self._h,self._s,self._v=math.clamp(h,0,1),math.clamp(s,0,1),math.clamp(v,0,1)
	return self:_set(Color3.fromHSV(self._h%1,self._s,self._v),self._alpha,silent,true)
end
function Color:GetHex(includeAlpha: boolean?): string?
	if self._dead then return nil end
	local c=self._value
	local hex=string.format("#%02X%02X%02X",math.round(c.R*255),math.round(c.G*255),math.round(c.B*255))
	if includeAlpha==true or (includeAlpha==nil and self._alphaField) then
		hex..=string.format("%02X",math.round(self._alpha*255))
	end
	return hex
end
function Color:_parseHex(raw: any): (Color3?,number?)
	if type(raw)~="string" then return nil,nil end
	local txt=U.trim(raw):gsub("^#","")
	if #txt==3 or #txt==4 then txt=txt:gsub(".",function(n) return n..n end) end
	if (#txt~=6 and #txt~=8) or not txt:match("^%x+$") then return nil,nil end
	return CL(tonumber(txt:sub(1,2),16),tonumber(txt:sub(3,4),16),tonumber(txt:sub(5,6),16)),
		if #txt==8 then tonumber(txt:sub(7,8),16)/255 else self._alpha
end
function Color:SetHex(raw: string,silent: boolean?): boolean
	if self._dead then return false end
	local c,a=self:_parseHex(raw)
	if not c or not a then return U.warn(self,"SetHex expects RGB/RGBA hexadecimal") end
	return self:_set(c,a,silent)
end
function Color:_layoutRow()
	if not self._attached then Row._layoutRow(self) end
end
function Color:_render()
	local w,s=self._win,self._scope
	local b=self:_blocked()
	self._swatch.BackgroundColor3=if self._themeBound then w._theme.Accent else self._value
	if self._themeBound then P.paint(w,s,self._swatch,"BackgroundColor3","Accent") end
	self._swatch.BackgroundTransparency=if b then 0.65 else (1-self._alpha)*0.72
	if self._attached then
		self._trigger.Interactable=not b
		self._trigger.Selectable=not b and self._canOpen
	end
	local f=self._picker
	if not f or f.o.closed then return end
	f.sv.BackgroundColor3=Color3.fromHSV(self._h%1,1,1)
	f.svThumb.Position=UDim2.fromScale(self._s,1-self._v)
	f.hueThumb.Position=UDim2.fromScale(0.5,self._h)
	if f.alpha then
		f.alpha.Color=ColorSequence.new(WHITE,self._value)
		f.alphaThumb.Position=UDim2.fromScale(self._alpha,0.5)
	end
	if not f.hex:IsFocused() then f.hex.Text=self:GetHex() or "" end
	f.title.Text='"'..self._name..'"'
end
function Color:SetName(v: string): boolean
	if not Meta.SetName(self,v) then return false end
	self:_render()
	return true
end
function Color:IsOpen(): boolean return not self._dead and self._overlay~=nil end
function Color:Close(): boolean
	if not self:IsOpen() then return false end
	return self._overlay:Close("api")
end
function Color:Toggle(): boolean if self:IsOpen() then return self:Close() end; return self:Open() end
function Color:OnOpened(fn: any): Connection return self._opened:Connect(fn) end
function Color:OnClosed(fn: any): Connection return self._closed:Connect(fn) end
function Color:Open(): boolean
	if self._dead or not self._canOpen or self:_blocked() or not self:_shown() then return false end
	if self:IsOpen() then return true end
	local w=self._win
	local touch=w._touch
	local o=O.open(w,self,self._trigger,{
		Kind="Picker",Center=true,
		Measure=function(_,scale)
			return if touch then math.max(G.PickerWidth,239/scale) else G.PickerWidth,
				(if touch then math.max(207,293/scale) else 207)+(if self._alphaField then (if touch then math.ceil(38/scale) else 22) else 0)
		end,
		Closed=function(reason)
			self._picker=nil
			if not self._dead then self._closed:Fire(reason) end
		end,
	})
	if not o then return false end
	local s=o.scope
	local panel=o.pane
	local header=P.rect(panel,"PickerTitleWell")
	P.surface(w,s,header,"SurfaceRaised",G.PopupRadius)
	local title=P.label(w,s,header,"Title",'"'..self._name..'"',G.T.Body,"TextPrimary",nil,true)
	title.Position=U.full(G.Pad,0); title.Size=UDim2.new(1,-2*G.Pad,1,0)
	local sv=P.rect(panel,"SaturationValue")
	sv.BackgroundTransparency=0
	P.round(sv,G.Sharp)
	local sat=P.rect(sv,"Saturation")
	sat.BackgroundTransparency=0;sat.BackgroundColor3=WHITE;P.round(sat,G.Sharp)
	U.new("UIGradient",sat,{Transparency=NumberSequence.new(0,1)})
	local bright=P.rect(sv,"Value")
	bright.BackgroundTransparency=0;bright.BackgroundColor3=BLACK;P.round(bright,G.Sharp)
	U.new("UIGradient",bright,{Rotation=90,Transparency=NumberSequence.new(1,0)})
	local hueWell=P.rect(panel,"HueWell")
	local hue=P.rect(hueWell,"HueStrip")
	P.surface(w,s,hue,"Thumb",3)
	U.new("UIGradient",hue,{Rotation=90,Color=Hue})
	local point=P.rect(sv,"SatValueCursor",U.full(8,8))
	point.AnchorPoint=Vector2.new(0.5,0.5);point.ZIndex=3
	P.round(point,8);P.stroke(w,s,point,"Thumb",0.05)
	local dot=P.rect(hue,"HueCursor",U.full(10,10))
	dot.AnchorPoint=Vector2.new(0.5,0.5)
	P.surface(w,s,dot,"Thumb",6)
	local alphaWell,alphaBar,alphaGrad,alphaThumb
	if self._alphaField then
		alphaWell=P.rect(panel,"AlphaWell")
		alphaBar=P.rect(alphaWell,"AlphaStrip");P.surface(w,s,alphaBar,"Thumb",3)
		alphaGrad=U.new("UIGradient",alphaBar)
		alphaThumb=P.rect(alphaBar,"AlphaCursor",U.full(10,10))
		alphaThumb.AnchorPoint=Vector2.new(0.5,0.5)
		P.surface(w,s,alphaThumb,"Thumb",6)
	end
	local hexWell=P.field(w,s,panel,"HexWell")
	local hex=P.textbox(w,s,hexWell,"Hex","HEX")
	local edit=P.hit(w,hexWell,"EditHex")
	P.icon(w,s,edit,"pencil",12,"TextPrimary")
	local border=P.stroke(w,s,hexWell,"Focus",1)
	local f={o=o,title=title,sv=sv,svThumb=point,hueThumb=dot,alpha=alphaGrad,alphaThumb=alphaThumb,hex=hex}
	self._picker=f
	o.spec.Layout=function(width,height)
		local tap=w:_target()
		local head=if touch then math.max(G.PickerHead,math.ceil(tap*0.86)) else G.PickerHead
		local field=if touch then math.max(G.PickerHex,tap) else G.PickerHex
		local alphaH=if alphaWell then (if touch then tap else 21) else 0
		-- A software keyboard can shorten the safe area. Keep HEX accessible before the gradient.
		if height < head+field+alphaH+52 then
			head=math.max(20,math.min(head,height*0.22))
			field=math.max(25,math.min(field,height*0.24))
			alphaH=if alphaWell then math.min(alphaH,height*0.14) else 0
		end
		local gap=G.PickerGap
		local svMax=if touch then width-2*G.Pad-tap else G.PickerSV
		local svW=math.max(16,math.min(svMax,width-2*G.Pad-(if touch then tap else 20),height-head-field-alphaH-3*gap))
		local y=head+gap
		header.Size=UDim2.new(1,0,0,head)
		sv.Position=U.full(G.Pad,y); sv.Size=U.full(svW,svW)
		local hueW=if touch then math.min(tap,width-G.Pad-svW-G.Pad) else 20
		hueWell.Position=U.full(G.Pad+svW,y); hueWell.Size=U.full(hueW,svW)
		hue.Size=U.full(G.PickerHue,svW)
		hue.Position=UDim2.fromScale(0.66,0); hue.AnchorPoint=Vector2.new(0.5,0)
		if alphaWell and alphaBar then
			alphaWell.Position=U.full(G.Pad,y+svW); alphaWell.Size=UDim2.new(1,-2*G.Pad,0,alphaH)
			alphaBar.Size=UDim2.new(1,0,0,G.PickerAlpha); alphaBar.Position=UDim2.new(0,0,0.5,-G.PickerAlpha/2)
		end
		hexWell.Position=UDim2.new(0,G.Pad,1,-field-gap); hexWell.Size=UDim2.new(1,-2*G.Pad,0,field)
		local editW=if touch then tap else 26
		hex.Size=UDim2.new(1,-editW-9,1,0); hex.Position=U.full(9,0)
		edit.Size=UDim2.new(0,editW,1,0); edit.Position=UDim2.new(1,-editW,0,0)
	end
	local function bind(panelHit: GuiObject,region: GuiObject,fn: (number,number)->())
		local hit=P.hit(w,panelHit,"EditGradient")
		hit.ZIndex=4; hit.Selectable=false
		s:Connect(hit.InputBegan,function(i)
			if self._dead or self._overlay~=o or w._lib._overlay~=o then return end
			local function change(p)
				if o.closed then return end
				local q=p-region.AbsolutePosition
				local b=region.AbsoluteSize
				fn(math.clamp(q.X/math.max(1,b.X),0,1),math.clamp(q.Y/math.max(1,b.Y),0,1))
			end
			w._lib._input:Claim(i,self,{Start=change,Move=change})
		end)
	end
	bind(sv,sv,function(x,y) self:SetHSV(self._h,x,1-y) end)
	bind(hueWell,hue,function(_,y) self:SetHSV(y,self._s,self._v) end)
	if alphaWell and alphaBar then bind(alphaWell,alphaBar,function(x) self:SetAlpha(x) end) end
	s:Connect(edit.Activated,function()
		if not o.closed then
			hex:CaptureFocus()
			hex.CursorPosition=#hex.Text+1
			hex.SelectionStart=1
		end
	end)
	s:Connect(hex.Focused,function() border.Transparency=0.20 end)
	s:Connect(hex.FocusLost,function()
		if not o.closed then
			local c,a=self:_parseHex(hex.Text)
			if c and a then self:_set(c,a,false); P.paint(w,s,border,"Color","Focus");border.Transparency=1
			else
				P.paint(w,s,border,"Color","Error");border.Transparency=0.10
				s:After("badHex",0.75,function() border.Transparency=1; P.paint(w,s,border,"Color","Focus") end)
			end
			if not o.closed then self:_render() end
		end
	end)
	o:Fit(); self:_render(); o:Focus(edit)
	self._opened:Fire()
	return true
end
local function colorControl(parent: any,opts: any,attached: boolean,swatch: boolean): any
	local kind=if swatch then "ColorSwatch" else "ColorPicker"
	local c
	local w=parent._win
	if attached then
		local pocket,remove=parent:_slot(20,G.Pocket)
		local hit=P.hit(w,pocket,"ColorSwatch")
		c=Meta._new(Color,w,parent,kind,opts,hit)
		c._attached=true;c._trigger=hit;c._tipAnchor=hit
		c._onDestroy=remove
		if c._tip~="" then c:SetTooltip(c._tip) end
	else
		c=Row._new(Color,parent,kind,opts,"row")
		c._trigger=c:_input(P.hit(w,c:_slot(10,G.Pocket),"ColorControl"))
	end
	local s=c._scope
	c._canOpen=opts.OpenPicker~=false
	c._alphaField=opts.AllowAlpha~=false
	c._themeBound=opts.ThemeBound==true
	c._alpha=if U.finite(opts.Alpha) then math.clamp(opts.Alpha,0,1) else 1
	c._defaultAlpha=c._alpha; c._h,c._s,c._v=0,0,1
	c._opened=Signal.new(s,c,"OnOpened");c._closed=Signal.new(s,c,"OnClosed")
	c:_init(opts,U.initial(opts,if c._themeBound then w._theme.Accent else WHITE))
	c:_derive(c._value)
	local mark=P.rect(c._trigger,"ColorDot",U.full(G.Swatch,G.Swatch),UDim2.fromScale(0.5,0.5))
	mark.AnchorPoint=Vector2.new(0.5,0.5)
	P.surface(w,s,mark,"Thumb",G.Swatch)
	P.stroke(w,s,mark,"TextMuted",0.47)
	c._swatch=mark
	if c._canOpen then
		P.hitState(w,s,c._trigger,function() return c:_accept() end,function() c:Toggle() end)
	else c._trigger.Selectable=false;c._trigger.Active=false end
	c:_layoutRow();c:_present()
	return c
end
function Controls.ColorPicker(sec: any,opts: any): any return colorControl(sec,opts,false,false) end
function Controls.ColorSwatch(sec: any,opts: any): any return colorControl(sec,opts,false,true) end
function Row:AddColorSwatch(opts: any): any
	if self._dead then return nil end
	return colorControl(self,U.table(opts),true,true)
end

local Gear=U.class()
function Gear:IsOpen(): boolean return not self._dead and self._overlay~=nil end
function Gear:Close(): boolean return if self:IsOpen() then self._overlay:Close("api") else false end
function Gear:Open(): boolean
	if self._dead or self._opts.Enabled==false or not self._owner:_accept() then return false end
	if self:IsOpen() then return true end
	local w=self._win
	if not self._menu then
		self._menu=Section._create(w,self._owner,nil,{Name=self._owner._name,Bare=true})
		local ok=U.try(self._owner,"Options.Build",self._opts.Build,self._menu)
		if not ok or self._dead or self._owner._dead then return false end
	end
	local menu=self._menu
	local o=O.open(w,self,self._hit,{
		Kind="Popup",Persistent=true,Center=true,
		Measure=function()
			local h=G.SectionLead+G.SectionEnd
			for _, c in ipairs(menu:GetControls()) do
				if c:IsVisible() then h+=c._height+(if c._desc~="" then 15 else 0) end
			end
			return math.max(if w._touch then 212 else 197,self._opts.Width or 0),math.min(345,G.PickerHead+h)
		end,
		Closed=function() if not menu._dead then menu._frame.Parent=nil end end,
	})
	if not o then return false end
	local p=P.rect(o.pane,"OptionsTitle",UDim2.new(1,0,0,G.PickerHead))
	P.surface(w,o.scope,p,"SurfaceRaised",G.FieldRadius)
	local ttl=P.label(w,o.scope,p,"Title",U.string(self._opts.Title,'"'..self._owner._name..'"'),G.T.Body,"TextPrimary",nil,true)
	ttl.Position=U.full(G.Pad,0);ttl.Size=UDim2.new(1,-2*G.Pad,1,0)
	local body=P.scroll(w,o.scope,o.pane,"OptionsBody")
	body.Position=U.full(0,G.PickerHead);body.Size=UDim2.new(1,0,1,-G.PickerHead)
	body.ScrollBarThickness=4
	menu._frame.Parent=body
	o.events:Connect(menu._frame:GetPropertyChangedSignal("AbsoluteSize"),function() o:Fit() end)
	for _, control in ipairs(menu:GetControls()) do
		local target=control._field or control._hit or control._labelHit
		if target and target.Selectable then o:Focus(target); break end
	end
	return true
end
function Gear:Destroy()
	if self._dead then return end
	self._dead=true
	if self._overlay then self._overlay:Close("gear destroyed") end
	if self._menu then self._menu:Destroy() end
	self._scope:Destroy()
	self._remove()
end
function Row:SetOptions(opts: any): any
	if self._dead then return nil end
	if self._gear then self._scope:Remove("gearOwner");self._gear=nil end
	if opts==nil or opts==false then return nil end
	if type(opts)~="table" or type(opts.Build)~="function" then U.warn(self,"Options.Build must be a function"); return nil end
	local w=self._win
	local s=Scope.new(self._scope)
	local pocket,remove=self:_slot(30,G.Pocket)
	local hit=P.hit(w,pocket,"OptionsGear")
	hit.Interactable=opts.Enabled~=false
	hit.Selectable=opts.Enabled~=false
	local icon=P.icon(w,s,hit,"gear",13,"Icon")
	local gear=setmetatable({_owner=self,_win=w,_hit=hit,_scope=s,_opts=opts,_remove=remove,_icon=icon},Gear)
	self._gear=gear
	self._scope:Put("gearOwner",function() gear:Destroy() end)
	P.hitState(w,s,hit,function() return not gear._dead and opts.Enabled~=false and self:_accept() end,function() gear:Open() end,
		function(on) icon:SetTone(if on and not self:_blocked() then "TextPrimary" else "Icon") end)
	O.tooltip(w,s,hit,function() return U.string(opts.Tooltip,"Options") end,self)
	return gear
end

local Context=U.class()
function Context:IsOpen(): boolean return not self._dead and self._overlay~=nil end
function Context:Close(): boolean return if self:IsOpen() then self._overlay:Close("api") else false end
function Context:Open(anchor: GuiObject?): boolean
	if self._dead then return false end
	local a=anchor or self._anchor
	if typeof(a)~="Instance" or not a:IsA("GuiObject") then return U.warn(self,"context menu requires an anchor") end
	if self._overlay then return true end
	local function make(list,back)
		local rows={}
		if back then table.insert(rows,{Value=back,Label="Back",Icon="back"}) end
		for _, item in ipairs(list) do
			if type(item)=="table" then
				table.insert(rows,{Value=item,Label=U.string(item.Text,U.string(item.Name,"Action")),Disabled=item.Disabled==true,Icon=item.Icon})
			end
		end
		return rows
	end
	local nav={self._items}
	self._anchor=a
	local o=O.choices(self._win,self,a,{
		Entries=make(self._items,nil),Width=self._width,Overlap=false,Bright=true,
		Pick=function(item,overlay)
			if item==nav[#nav-1] then
				table.remove(nav)
				overlay:SetEntries(make(nav[#nav],nav[#nav-1]))
			elseif type(item.Items)=="table" and #item.Items>0 then
				table.insert(nav,item.Items)
				overlay:SetEntries(make(item.Items,nav[#nav-1]))
			else
				overlay:Close("select")
				U.try(self,"context action",item.Callback,item)
			end
		end,
	})
	return o~=nil
end
function Context:SetItems(items: { any }): boolean
	if self._dead or not U.array(items) then return false end
	local open=self:IsOpen()
	if open then self:Close() end
	self._items=table.clone(items)
	if open then self:Open() end
	return true
end
function Context:Destroy()
	if self._dead then return end
	self:Close();self._dead=true;self._scope:Destroy()
end
function Window:CreateContextMenu(options: any): any
	if self._dead then return nil end
	local opts=U.table(options)
	local s=Scope.new(self._scope)
	local c=setmetatable({_win=self,_scope=s,_kind="ContextMenu",_name=U.string(opts.Name,"Context"),
		_anchor=opts.Anchor,_items=opts.Items or {},_width=if U.finite(opts.Width) then math.max(100,opts.Width) else 163},Context)
	if typeof(c._anchor)=="Instance" and c._anchor:IsA("GuiObject") then
		s:Connect(c._anchor.InputBegan,function(i)
			if i.UserInputType==Enum.UserInputType.MouseButton2 then c:Open() end
		end)
		s:Connect(c._anchor.Destroying,function() c:Destroy() end)
	end
	s:Put("contextState",function() c._dead=true end)
	return c
end
function Row:SetContextMenu(items: { any }): any
	if self._dead then return nil end
	if self._context then self._context:Destroy() end
	self._context=self._win:CreateContextMenu({Anchor=self._body,Items=items})
	local menu=self._context
	self._scope:Put("context",function() menu:Destroy() end)
	return menu
end

local Dialog=U.class()
function Dialog:IsOpen(): boolean return not self._dead and self._overlay~=nil end
function Dialog:GetValue(): string? return if self:IsOpen() then (if self._box then self._box.Text else nil) else nil end
function Dialog:Close(): boolean return if self:IsOpen() then self._overlay:Close("api") else false end
Dialog.Destroy=Dialog.Close
function Dialog:OnClosed(fn: any): Connection return self._closed:Connect(fn) end
function Window:CreateDialog(options: any): any
	if self._dead or not self._visible then return nil end
	local opts=U.table(options)
	local w=self
	local d=setmetatable({_win=w,_kind="Dialog",_name=U.string(opts.Title,"Confirm"),_dead=false},Dialog)
	local wantsText=opts.ConfirmText~=nil or opts.Input==true
	local desc=U.string(opts.Description)
	local field=math.max(G.Field,w:_target())
	local descH=math.max(30,math.min(84,P.measure(desc,G.T.Body,266).Y+8))
	local buttons=opts.Buttons
	if not U.array(buttons) or #buttons==0 then
		buttons={{Text="Cancel",Style="Secondary"},{Text=U.string(opts.ConfirmLabel,"Confirm"),Style=if opts.Destructive then "Destructive" else "Primary",RequiresInput=wantsText,Callback=opts.OnConfirm}}
	end
	local s=Scope.new(w._scope)
	d._scope=s
	d._closed=Signal.new(s,d,"OnClosed")
	local o=O.open(w,d,nil,{
		Kind="Popup",Modal=true,Outside=opts.CloseOnOutside==true,Escape=opts.Escape~=false,
		Measure=function()
			return math.max(290,if U.finite(opts.Width) then opts.Width else 314),71+descH+(if wantsText then field+6 else 0)+field*math.ceil(#buttons/2)
		end,
		Closed=function(reason)
			d._dead=true; d._closed:Fire(reason); s:Destroy()
		end,
	})
	if not o then s:Destroy();return nil end
	local pane=o.pane
	local scroll=P.scroll(w,o.scope,pane,"DialogContent")
	scroll.Size=FULL;scroll.ScrollBarThickness=3
	P.pad(scroll,14,10,14,10);P.list(scroll,G.Gap)
	local heading=P.label(w,o.scope,scroll,"Title",d._name,14,"TextPrimary",nil,true)
	heading.Size=UDim2.new(1,0,0,23)
	local detail=P.label(w,o.scope,scroll,"Description",desc,G.T.Body,"TextSecondary")
	detail.TextWrapped=true
	detail.Size=UDim2.new(1,0,0,descH);detail.LayoutOrder=1
	if wantsText then
		d._box=P.textbox(w,o.scope,scroll,"Confirmation",U.string(opts.Placeholder,"Type to confirm"))
		d._box.Size=UDim2.new(1,0,0,field);d._box.LayoutOrder=2
		P.surface(w,o.scope,d._box,"Field",G.FieldRadius);P.pad(d._box,G.FieldInset,0,G.FieldInset,0)
	end
	local letterers={}
	local first
	local function valid(): boolean return opts.ConfirmText==nil or (d._box and d._box.Text==opts.ConfirmText) end
	for i, b in ipairs(buttons) do
		if type(b)~="table" then b={Text=tostring(b)} end
		local row=P.rect(scroll,"DialogAction",UDim2.new(1,0,0,field))
		local panelRow=math.floor((i-1)/2)
		local sibling=letterers[panelRow]
		if sibling then
			row:Destroy(); row=sibling
		else row.LayoutOrder=3+panelRow; letterers[panelRow]=row end
		local hit=P.field(w,o.scope,row,"Action",true)
		hit.Size=if #buttons==1 then FULL else UDim2.new(0.5,-4,1,0)
		hit.Position=UDim2.new(if i%2==1 then 0 else 0.5,if i%2==1 then 0 else 4,0,0)
		local text=P.label(w,o.scope,hit,"Label",U.string(b.Text,"OK"),G.T.Body,"TextPrimary",Enum.TextXAlignment.Center)
		local hot=false
		local function paint()
			local enabled=b.Disabled~=true and (not b.RequiresInput or valid())
			hit.Interactable=enabled;hit.Selectable=enabled
			local tone=if not enabled then "SurfaceRaised" elseif b.Style=="Primary" then "Accent" elseif b.Style=="Destructive" then "Error" elseif hot then "AccentHover" else "Field"
			P.paint(w,o.scope,hit,"BackgroundColor3",tone)
			P.paint(w,o.scope,text,"TextColor3",if not enabled then "TextDisabled" elseif tone=="Accent" or tone=="Error" then "Ink" else "TextPrimary")
		end
		paint()
		if hit.Selectable and not first then first=hit end
		if d._box then o.scope:Connect(d._box:GetPropertyChangedSignal("Text"),paint) end
		P.hitState(w,o.scope,hit,function() return not o.closed and w._lib._overlay==o and hit.Interactable end,function()
			local v=d:GetValue()
			local good,r=U.try(d,"dialog action",b.Callback,v)
			if good and r~=false and not o.closed then o:Close("select") end
		end,function(v) hot=v;paint() end)
	end
	o:Focus(d._box or first)
	return d
end
Window.Dialog=Window.CreateDialog

for name,make in pairs(Controls) do
	Section["Add"..name]=function(self,options)
		if self._dead then return nil end
		local opts=U.table(options)
		local result=make(self,opts)
		if opts.Color then result:AddColorSwatch(U.table(opts.Color)) end
		if opts.Options then result:SetOptions(opts.Options) end
		self._win:_metaChanged(result)
		return result
	end
end
Section.AddRadioGroup=Section.AddRadio
Section.AddTextInput=Section.AddInput

-- Tagged, JSON-compatible presets. A picker color and opacity are one change transaction.
function Window:GetFlag(flag: string): any
	if self._dead or type(flag)~="string" then return nil end
	local c=self._flags[flag]
	return if c then c:GetValue() else nil
end
function Window:SetFlag(flag: string,v: any,silent: boolean?): boolean
	if self._dead or type(flag)~="string" then return false end
	local c=self._flags[flag]
	if not c then return U.warn(self,"unknown flag '"..flag.."'") end
	return c:SetValue(v,silent)
end
function Window:GetFlags(): { [string]: any }
	local out={}
	if not self._dead then for flag,c in pairs(self._flags) do out[flag]=c:GetValue() end end
	return out
end
function U.encode(v: any, depth: number?): any
	local k=typeof(v)
	if k=="nil" then return {Type="None"} end
	if k=="Color3" then return {Type="Color",R=v.R,G=v.G,B=v.B} end
	if k=="EnumItem" then return {Type="Enum",Enum=tostring(v.EnumType):gsub("^Enum%.",""),Name=v.Name} end
	if k=="table" and (depth or 0)<8 then
		local a={}
		for i,x in ipairs(v) do a[i]=U.encode(x,(depth or 0)+1) end
		return {Type="Array",Values=a}
	end
	return v
end
function U.decode(v: any, depth: number?): (boolean, any, number?)
	if type(v)~="table" then return true,v,nil end
	if (depth or 0)>8 then return false,nil,nil end
	local tag=v.Type
	if tag=="None" then return true,nil,nil end
	if tag=="Enum" then
		if type(v.Enum)~="string" or type(v.Name)~="string" then return false,nil,nil end
		local ok,k=pcall(function() return (Enum :: any)[v.Enum][v.Name] end)
		return ok and typeof(k)=="EnumItem",k,nil
	end
	if tag=="Color" or tag=="ColorAlpha" then
		if not U.finite(v.R) or not U.finite(v.G) or not U.finite(v.B) then return false,nil,nil end
		if tag=="ColorAlpha" and (not U.finite(v.Alpha) or v.Alpha<0 or v.Alpha>1) then return false,nil,nil end
		return true,Color3.new(math.clamp(v.R,0,1),math.clamp(v.G,0,1),math.clamp(v.B,0,1)),if tag=="ColorAlpha" then v.Alpha else nil
	end
	if tag==nil and U.finite(v.Min) and U.finite(v.Max) then return true,{v.Min,v.Max},nil end
	local raw=if tag=="Array" then v.Values else v
	if not U.array(raw) then return false,nil,nil end
	local a={}
	for _,i in ipairs(raw) do
		local ok,x=U.decode(i,(depth or 0)+1)
		if not ok or x==nil then return false,nil,nil end
		table.insert(a,x)
	end
	return true,a,nil
end
function Window:ExportConfig(): { [string]: any }
	local flags={}
	if not self._dead then
		for k,c in pairs(self._flags) do
			local v=U.encode(c:GetValue())
			if c.GetAlpha and type(v)=="table" and v.Type=="Color" then v.Type="ColorAlpha";v.Alpha=c:GetAlpha() end
			flags[k]=v
		end
	end
	return {Version=1,Flags=flags}
end
function Window:ImportConfig(data: any, options: any): (boolean,number,{ string })
	if self._dead then return false,0,{"Window destroyed"} end
	if type(data)~="table" or (data.Version~=nil and data.Version~=1) then return false,0,{"Unsupported config format"} end
	local source=if data.Flags~=nil then data.Flags else data
	if type(source)~="table" then return false,0,{"Flags must be a table"} end
	local opts=U.table(options)
	local prepared,errors={},{}
	for flag, encoded in pairs(source) do
		local c=self._flags[flag]
		if c then
			local ok,value,alpha=U.decode(encoded)
			local accepted,norm=false,nil
			if ok then accepted,norm=c:_normalize(value) end
			if not accepted or (alpha~=nil and not c.GetAlpha) then
				table.insert(errors,tostring(flag)..": invalid value")
			else table.insert(prepared,{flag=flag,c=c,value=norm,alpha=alpha}) end
		elseif opts.ErrorOnUnknown then table.insert(errors,tostring(flag)..": unknown flag") end
	end
	if #errors>0 and opts.Strict then return false,0,errors end
	-- Deterministic ordering even when config came from a datastore or JSON object.
	table.sort(prepared,function(a,b) return a.flag<b.flag end)
	local applied=0
	for _, a in ipairs(prepared) do
		if self._dead then break end
		local c=a.c
		if not c._dead and self._flags[a.flag]==c then
			local ok=if a.alpha~=nil then c:_set(a.value,a.alpha,opts.Silent==true) else c:SetValue(a.value,opts.Silent==true)
			if ok then applied+=1 else table.insert(errors,a.flag..": update rejected") end
		end
	end
	return #errors==0,applied,errors
end
function Window:SetPersistenceAdapter(adapter: PersistenceAdapter?): boolean
	if self._dead then return false end
	if adapter~=nil and type(adapter)~="table" then return U.warn(self,"persistence adapter must be a table or nil") end
	for _,k in ipairs({"Save","Load","Delete","List"}) do
		if adapter and adapter[k]~=nil and type(adapter[k])~="function" then return U.warn(self,"adapter "..k.." must be a function") end
	end
	self._adapter=if adapter then table.clone(adapter) else nil
	return true
end

local Configs=U.class(Meta)
function Configs:_record(data: any): any
	if type(data)~="table" or type(data.Id)~="string" or data.Id=="" or type(data.Name)~="string" then return nil end
	local name=U.compact(U.trim(data.Name),64)
	if name=="" then return nil end
	local copy=nil
	if data.Data~=nil then
		if type(data.Data)~="table" then return nil end
		local ok,d=pcall(U.clone,data.Data)
		if not ok then return nil end
		copy=d
	end
	return {Id=data.Id,Name=name,CreatedAt=U.string(data.CreatedAt),Data=copy}
end
function Configs:GetConfigs(): { ConfigRecord }
	local t={}
	if not self._dead then for _, id in ipairs(self._ids) do table.insert(t,U.clone(self._records[id])) end end
	return t
end
function Configs:SetConfigs(list: { ConfigRecord }): boolean
	if self._dead then return false end
	if not U.array(list) then return U.warn(self,"SetConfigs expects an array of records") end
	local records,ids={},{}
	for _, data in ipairs(list) do
		local r=self:_record(data)
		if not r or records[r.Id] then return U.warn(self,"config records need unique non-empty string Ids and Names") end
		records[r.Id]=r; table.insert(ids,r.Id)
	end
	self._records,self._ids=records,ids
	if self._active and not records[self._active] then self._active=nil end
	self:_reconcileRows()
	return true
end
function Configs:AddConfig(data: ConfigRecord): boolean
	if self._dead then return false end
	local r=self:_record(data)
	if not r or self._records[r.Id] then return U.warn(self,"invalid or duplicate config record") end
	self._records[r.Id]=r
	table.insert(self._ids,1,r.Id)
	self:_reconcileRows(); return true
end
function Configs:RemoveConfig(id: string): boolean
	if self._dead or not self._records[id] then return false end
	self._records[id]=nil
	local ix=table.find(self._ids,id)
	if ix then table.remove(self._ids,ix) end
	if self._active==id then self._active=nil end
	self:_reconcileRows();return true
end
function Configs:RenameConfig(id: string,name: string): boolean
	if self._dead or not self._records[id] or type(name)~="string" then return false end
	local n=U.compact(U.trim(name),64)
	if n=="" then return U.warn(self,"config name cannot be empty") end
	self._records[id].Name=n
	local row=self._rows[id]
	if row then row.name.Text=n end
	return true
end
function Configs:GetActiveConfig(): string? return if self._dead then nil else self._active end
function Configs:SetActiveConfig(id: string?): boolean
	if self._dead or (id~=nil and not self._records[id]) then return false end
	local old=self._active
	if old==id then return true end
	self._active=id
	if old and self._rows[old] then self:_paintRow(old,false) end
	if id and self._rows[id] then self:_paintRow(id,true) end
	return true
end
function Configs:OnCreate(fn: any): Connection return self._create:Connect(fn) end
function Configs:OnLoad(fn: any): Connection return self._load:Connect(fn) end
function Configs:OnDelete(fn: any): Connection return self._delete:Connect(fn) end
function Configs:OnRename(fn: any): Connection return self._rename:Connect(fn) end
function Configs:_persist(method: string,...: any): (boolean,any)
	local a=self._win._adapter
	if not a or not a[method] then return true,nil end
	local ok,v=U.try(self,"adapter."..method,a[method],...)
	return ok and v~=false,v
end
function Configs:_run(action: string, fn: ()->(boolean, any)): (boolean, any)
	if self._dead or self._busy or self:_blocked() then return false,nil end
	self._busy=true; self:_paintCreate()
	local ok, accepted, result=U.try(self,action,fn)
	if self._dead then return false,nil end
	self._busy=false;self:_paintCreate()
	if not ok or not accepted then return false,result end
	return true,result
end
function Configs:Refresh(): boolean
	if self._dead or not self._win._adapter or not self._win._adapter.List then return false end
	return self:_run("refresh",function()
		local ok, list=self:_persist("List")
		return ok and not self._dead and self:SetConfigs(list or {}),nil
	end)
end
function Configs:Create(name: string): (boolean, any)
	if self._dead or type(name)~="string" then return false,nil end
	local n=U.compact(U.trim(name),64)
	if n=="" then return false,nil end
	return self:_run("create",function()
		local data={Id=HttpService:GenerateGUID(false),Name=n,CreatedAt=os.date("!%d.%m.%Y"),Data=self._win:ExportConfig()}
		local ok, custom=self._create:Request(n,U.clone(data))
		if not ok or self._dead then return false,nil end
		if type(custom)=="table" then
			data=self:_record(custom)
			if not data then return false,nil end
		end
		if self._records[data.Id] then return U.warn(self,"cannot create a duplicate config ID"),nil end
		ok=self:_persist("Save",data.Id,U.clone(data))
		if not ok or self._dead then return false,nil end
		if not self:AddConfig(data) then return false,nil end
		self:SetActiveConfig(data.Id)
		self._entry.Text=""
		self._scroll.CanvasPosition=V0
		return true,U.clone(data)
	end)
end
function Configs:Load(id: string): boolean
	if self._dead or not self._records[id] then return false end
	return self:_run("load",function()
		local r=self._records[id]
		local ok,data=self:_persist("Load",id)
		if not ok or self._dead or self._records[id]~=r then return false,nil end
		local accepted,custom=self._load:Request(id,U.clone(r))
		if not accepted or self._dead then return false,nil end
		data=if type(custom)=="table" then custom elseif type(data)=="table" then (data.Data or data) else r.Data
		if data then
			local valid,_,issues=self._win:ImportConfig(data,{Strict=true,Silent=self._silentLoad})
			if not valid then return U.warn(self,table.concat(issues,"; ")),nil end
		end
		return self:SetActiveConfig(id),nil
	end)
end
function Configs:Delete(id: string): boolean
	if self._dead or not self._records[id] then return false end
	return self:_run("delete",function()
		local accepted=self._delete:Request(id,U.clone(self._records[id]))
		if not accepted or self._dead then return false,nil end
		local ok=self:_persist("Delete",id)
		if not ok or self._dead then return false,nil end
		return self:RemoveConfig(id),nil
	end)
end
function Configs:RequestRename(id: string,newName: string): boolean
	if self._dead or not self._records[id] or type(newName)~="string" then return false end
	local name=U.compact(U.trim(newName),64)
	if name=="" then return false end
	if self._records[id].Name==name then return true end
	return self:_run("rename",function()
		local r=U.clone(self._records[id])
		local accepted=self._rename:Request(id,name,U.clone(r))
		if not accepted or self._dead then return false,nil end
		r.Name=name
		local ok=self:_persist("Save",id,r)
		if not ok or self._dead then return false,nil end
		return self:RenameConfig(id,name),nil
	end)
end
function Configs:_paintCreate()
	if not self._entry then return end
	local ready=not self._busy and not self:_blocked() and U.trim(self._entry.Text)~=""
	local w,s=self._win,self._scope
	self._add.Interactable=ready
	self._add.Selectable=ready
	self._entry.TextEditable=not self._busy and not self:_blocked()
	P.paint(w,s,self._add,"BackgroundColor3",if ready then "Accent" else "SurfaceRaised")
	self._plus:SetTone(if ready then "Ink" else "TextMuted")
end
function Configs:_paintRow(id: string,animate: boolean?)
	local row=self._rows[id]
	local active=self._active==id
	local w,s=self._win,row.scope
	local token=if active then "Accent" elseif row.hot then "AccentHover" else "Field"
	P.tint(w,s,row.load,token,"Press",animate)
	row.play:SetTone(if active then "Ink" elseif row.hot then "TextPrimary" else "TextDisabled")
end
function Configs:_buildRow(id: string): any
	local w=self._win
	local s=Scope.new(self._scope)
	local frame=P.rect(self._scroll,"ConfigRow")
	s:Give(frame);P.surface(w,s,frame,"Surface",G.FieldRadius)
	local ren=P.hit(w,frame,"Rename")
	ren.Size=UDim2.new(1,-110,1,0)
	local text=P.label(w,s,ren,"ConfigName","",G.T.Body)
	local date=P.label(w,s,ren,"Date","",G.T.Small,"TextMuted")
	text.Size=UDim2.new(1,-24,0,18);text.Position=UDim2.new(0,15,0.5,-18)
	date.Size=UDim2.new(1,-24,0,17);date.Position=UDim2.new(0,15,0.5,1)
	local trash=P.hit(w,frame,"Delete")
	local trashGlyph=P.icon(w,s,trash,"trash",14,"TextMuted")
	local load=P.field(w,s,frame,"Apply",true)
	local play=P.icon(w,s,load,"play",13,"TextMuted")
	local row={scope=s,frame=frame,rename=ren,name=text,date=date,del=trash,load=load,play=play}
	local function allowed() return not self._busy and self:_accept() end
	P.hitState(w,s,load,allowed,function() self:Load(id) end,function(on)
		row.hot=on; if self._rows[id]==row then self:_paintRow(id,false) end
	end)
	P.hitState(w,s,trash,allowed,function()
		if self._confirmDelete then
			w:CreateDialog({Title="Delete config",Description='Delete "'..self._records[id].Name..'"?',Destructive=true,
				ConfirmLabel="Delete",OnConfirm=function() return self:Delete(id) end})
		else self:Delete(id) end
	end,function(on) trashGlyph:SetTone(if on then "Error" else "TextMuted") end)
	P.hitState(w,s,ren,allowed,function()
		w:CreateDialog({Title="Rename config",Description='Rename "'..self._records[id].Name..'".',
			Input=true,Placeholder="New name",ConfirmLabel="Rename",OnConfirm=function(v) return self:RequestRename(id,v) end})
	end)
	return row
end
function Configs:_reconcileRows()
	for id,row in pairs(self._rows) do
		if not self._records[id] then row.scope:Destroy();self._rows[id]=nil end
	end
	for i,id in ipairs(self._ids) do
		local row=self._rows[id]
		if not row then row=self:_buildRow(id);self._rows[id]=row end
		local r=self._records[id]
		row.name.Text=r.Name
		row.date.Text=if r.CreatedAt~="" then "Creation date: "..r.CreatedAt else "Creation date: —"
		row.frame.LayoutOrder=i
		self:_paintRow(id,false)
	end
	self._empty.Visible=#self._ids==0 and self._showEmpty
	self:_layoutOverlay()
end
function Configs:_layoutOverlay()
	local w=self._win
	local tap=w:_target()
	local action=math.max(G.ConfigAction,tap)
	local header=math.max(G.ConfigHeader,action+12)
	self._head.Size=UDim2.new(1,0,0,header)
	self._scroll.Position=U.full(0,header)
	self._scroll.Size=UDim2.new(1,0,1,-header)
	local plus=if w._touch then action else action-3
	self._add.Size=U.full(plus,plus)
	self._nameBox.Size=UDim2.new(0,if w._touch then 178 else G.ConfigField,0,math.max(G.Field,tap))
	local edit=math.max(30,tap)
	self._edit.Position=UDim2.new(1,-edit,0,0)
	self._edit.Size=UDim2.new(0,edit,1,0)
	self._entry.Size=UDim2.new(1,-edit-2,1,0)
	for _,row in pairs(self._rows) do
		row.frame.Size=UDim2.new(1,0,0,math.max(G.ConfigRow,action+14))
		row.load.Size=U.full(action,action)
		row.load.AnchorPoint=Vector2.new(1,0.5);row.load.Position=UDim2.new(1,-11,0.5,0)
		row.del.Size=U.full(action,action)
		row.del.AnchorPoint=Vector2.new(1,0.5);row.del.Position=UDim2.new(1,-action-16,0.5,0)
		row.rename.Size=UDim2.new(1,-2*action-26,1,0)
	end
end
function Configs:_present()
	self:_paintCreate()
	for _,row in pairs(self._rows) do
		local can=not self:_blocked()
		for _,h in ipairs({row.load,row.del,row.rename}) do h.Interactable=can;h.Selectable=can end
	end
end
function Window:CreateConfigManager(options: any): any
	if self._dead then return nil end
	local opts=U.table(options)
	local sub=opts.SubPage
	if not sub then
		local settings=self._settingsPage
		if not settings or settings._dead then settings=self:CreateSettingsPage({Config=false}) end
		local name=U.string(opts.Name,"Config")
		for _,candidate in ipairs(settings:GetSubPages()) do
			if candidate:GetName()==name then sub=candidate;break end
		end
		sub=sub or settings:AddSubPage({Name=name})
	end
	if type(sub)~="table" or getmetatable(sub)~=SubPage or sub._dead or sub._win~=self then return nil end
	if sub._config and not sub._config._dead then return sub._config end
	local c=Meta._new(Configs,self,sub,"ConfigManager",opts,P.rect(sub._frame,"ConfigManager"))
	local s=c._scope
	c._records,c._ids,c._rows={},{},{}
	c._confirmDelete=opts.ConfirmDelete~=false
	c._silentLoad=opts.SilentLoad==true
	c._showEmpty=opts.ShowEmptyMessage~=false
	c._create=Signal.new(s,c,"OnCreate");c._load=Signal.new(s,c,"OnLoad")
	c._delete=Signal.new(s,c,"OnDelete");c._rename=Signal.new(s,c,"OnRename")
	sub._config=c
	sub._scroll.Visible=false
	c._onDestroy=function()
		if not sub._dead then sub._config=nil;sub._scroll.Visible=true end
	end
	c._head=P.rect(c._frame,"ConfigHeader")
	P.rule(self,s,c._head,UDim2.new(0,0,1,-1))
	c._nameBox=P.field(self,s,c._head,"ConfigName")
	c._nameBox.Position=UDim2.new(0,13,0.5,0);c._nameBox.AnchorPoint=Vector2.new(0,0.5)
	P.paint(self,s,c._nameBox,"BackgroundColor3","Surface")
	c._entry=P.textbox(self,s,c._nameBox,"ConfigNameText","Create a config")
	c._entry.Size=UDim2.new(1,-32,1,0);P.pad(c._entry,9,0,4,0)
	local edit=P.hit(self,c._nameBox,"EditName")
	c._edit=edit
	P.icon(self,s,edit,"pencil",11,"TextPrimary")
	c._add=P.field(self,s,c._head,"Create",true)
	c._add.AnchorPoint=Vector2.new(1,0.5);c._add.Position=UDim2.new(1,-9,0.5,0)
	c._plus=P.icon(self,s,c._add,"plus",14,"TextMuted")
	c._scroll=P.scroll(self,s,c._frame,"ConfigList")
	P.pad(c._scroll,G.BodyX,8,18,G.BodyY);P.list(c._scroll,G.ConfigGap)
	c._empty=P.label(self,s,c._scroll,"Empty","No saved configs",G.T.Small,"TextMuted",Enum.TextXAlignment.Center)
	c._empty.Size=UDim2.new(1,0,0,48)
	s:Connect(c._entry:GetPropertyChangedSignal("Text"),function()
		if c._dead then return end
		local t=U.compact(c._entry.Text,64)
		if t~=c._entry.Text then c._entry.Text=t end
		c:_paintCreate()
	end)
	s:Connect(c._entry.FocusLost,function(enter) if enter and not c._dead and c:_accept() then c:Create(c._entry.Text) end end)
	P.hitState(self,s,c._add,function() return c:_accept() and c._add.Interactable end,function() c:Create(c._entry.Text) end)
	P.hitState(self,s,edit,function() return c:_accept() and not c._busy end,function() c._entry:CaptureFocus() end)
	self._layoutNodes[c]=true
	s:Put("responsive",function() self._layoutNodes[c]=nil end)
	c:_layoutOverlay();c:_paintCreate()
	if opts.Configs then c:SetConfigs(opts.Configs)
	elseif self._adapter and self._adapter.List then s:After("loadList",0,function() c:Refresh() end)
	else c:_reconcileRows() end
	if opts.ActiveConfig then c:SetActiveConfig(opts.ActiveConfig) end
	return c
end

-- Independent, event-driven screen overlays.
local HUD=U.class(Meta)
local Positions={
	TopLeft={0,0},TopCenter={0.5,0},TopRight={1,0},CenterLeft={0,0.5},Center={0.5,0.5},CenterRight={1,0.5},
	BottomLeft={0,1},BottomCenter={0.5,1},BottomRight={1,1},
}
function HUD:_renderable(): boolean
	return not self._dead and self._visible and (not self._hideEmpty or #self._ids>0)
end
function HUD:SetPosition(pos: any): boolean
	if self._dead then return false end
	if not ((type(pos)=="string" and Positions[pos]) or (typeof(pos)=="Vector2" and U.finite(pos.X) and U.finite(pos.Y))) then
		return U.warn(self,"unknown HUD position")
	end
	self._position=pos; self._win:_layoutHUDs(true); return true
end
function HUD:GetPosition(): any return if self._dead then nil else self._position end
function HUD:SetVisible(v: boolean): boolean
	if self._dead then return false end
	if type(v)~="boolean" then return U.warn(self,"SetVisible expects boolean") end
	if self._visible==v then return true end
	self._visible=v;self:_show(true);self._win:_layoutHUDs(true)
	if self._win._syncSettings then self._win:_syncSettings() end
	return true
end
function HUD:SetName(v: string): boolean
	if not Meta.SetName(self,v) then return false end
	if self._head then self._head.Text=v end
	return true
end
function HUD:_show(animate: boolean?)
	local show=self:_renderable()
	if self._shownNow==show then return end
	self._shownNow=show
	if show then
		self._frame.Visible=true
		self._group.GroupTransparency=if animate and Motion.seconds(self._win,"HUD")>0 then 1 else 0
		self._group.Position=U.full(0,if animate then -4 else 0)
	end
	Motion.change(self._win,self._scope,self._group,"HUD",{
		GroupTransparency=if show then 0 else 1,
		Position=U.full(0,if show then 0 else -4),
	},function() if not self:_renderable() then self._frame.Visible=false end end,not animate)
end
function HUD:_itemText(record: any,txt: string)
	record.text=txt;record.label.Text=txt
	record.width=math.ceil(P.measure(txt,G.T.Hud,560).X)+3
end
function HUD:AddItem(options: any): any
	if self._dead or type(options)~="table" or not U.optionValue(options.Id) then return nil end
	local id=options.Id
	if self._items[id] then
		self:SetItemText(id,U.string(options.Text,tostring(id)))
		return id
	end
	local s=Scope.new(self._scope)
	local place=if self._isList then self._body else self._group
	local label=P.label(self._win,s,place,"HUDItem",U.string(options.Text),G.T.Hud,"TextPrimary",
		if self._isList then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center)
	s:Give(label)
	local item={ id=id,scope=s,label=label,value=options.Value }
	self._items[id]=item; table.insert(self._ids,id)
	self:_itemText(item,U.string(options.Text,tostring(id)))
	if not self._updating then self:_show(true);self._win:_layoutHUDs(false) end
	return id
end
function HUD:RemoveItem(id: any): boolean
	if self._dead or not U.optionValue(id) then return false end
	local item=self._items[id]
	if not item then return false end
	self._items[id]=nil
	item.scope:Destroy()
	local at=table.find(self._ids,id)
	if at then table.remove(self._ids,at) end
	if not self._updating then self:_show(true);self._win:_layoutHUDs(false) end
	return true
end
function HUD:SetItemText(id: any,text: string): boolean
	if self._dead or not U.optionValue(id) or type(text)~="string" then return false end
	local item=self._items[id]
	if not item then return false end
	if item.text~=text then
		self:_itemText(item,text)
		if not self._updating then self._win:_layoutHUDs(false) end
	end
	return true
end
function HUD:GetItemText(id: any): string?
	return if not self._dead and U.optionValue(id) and self._items[id] then self._items[id].text else nil
end
function HUD:SetValues(values: { any }): boolean
	if self._dead or not self._isList then return false end
	local list,ix=U.options(values)
	if not list then return U.warn(self,"SetValues expects a list of names or {Value, Label} records") end
	self._updating=true
	for id in pairs(table.clone(self._items)) do if not ix[id] then self:RemoveItem(id) end end
	local ids={}
	for _,r in ipairs(list) do
		self:AddItem({Id=r.Value,Text=r.Label,Value=r.Value});table.insert(ids,r.Value)
	end
	self._ids=ids; self._updating=false
	self:_show(true);self._win:_layoutHUDs(false)
	return true
end
function HUD:GetValues(): { any } return if self._dead then {} else table.clone(self._ids) end
function HUD:AddValue(value: OptionValue): boolean
	if self._dead or not self._isList or not U.optionValue(value) then return false end
	return self:AddItem({Id=value,Text=tostring(value),Value=value})~=nil
end
function HUD:RemoveValue(value: OptionValue): boolean return self:RemoveItem(value) end
function HUD:_geometry(v: Vector2): (number,number)
	local w=self._win
	local tight=w._touch or v.X<650
	local width,height
	if self._isList then
		width=math.min(self._width or G.HudList,v.X-2*G.ScreenPad)
		height=29+math.min(#self._ids,self._maxRows)*23+8
		for i,id in ipairs(self._ids) do
			local item=self._items[id]
			item.label.LayoutOrder=i
			item.label.Size=UDim2.new(1,-10,0,23)
		end
	else
		height=if tight then 35 else G.HudHeight
		local pad=if tight then 9 else G.HudPad
		local gap=if tight then G.HudMinGap else G.HudGap
		local sum=0
		for _, id in ipairs(self._ids) do sum+=self._items[id].width end
		local n=#self._ids
		local m=math.max(48,v.X-2*(if tight then G.ScreenPad else G.HudEdge))
		width=math.min(m,math.max(48,self._width or (sum+gap*math.max(0,n-1)+2*pad)))
		if n>0 then
			local avail=width-2*pad-gap*math.max(0,n-1)
			if avail<n*10 then gap=math.max(0,(width-2*pad-n*10)/math.max(1,n-1));avail=math.max(1,width-2*pad-gap*math.max(0,n-1)) end
			local x=pad
			for _, id in ipairs(self._ids) do
				local r=self._items[id]
				local itemW=if sum>0 then avail*(if tight then 0.6*r.width/sum+0.4/n else r.width/sum) else 1
				r.label.Position=U.full(x,0);r.label.Size=UDim2.new(0,itemW,1,0)
				r.label.TextSize=if tight then G.T.Small else G.T.Hud
				x+=itemW+gap
			end
		end
	end
	return math.max(1,width),math.max(1,math.min(height,v.Y-2*G.ScreenPad))
end
function Window:_layoutHUDs(animate: boolean?)
	if not self._huds or self._dead then return end
	local v=self:_usable()
	local stacks={}
	local edge=if self._touch or v.X<650 then G.ScreenPad else G.HudEdge
	for _,h in ipairs(self._huds) do
		if not h._dead then
			local sizeX,sizeY=h:_geometry(v)
			local pos=h._position
			local a=if type(pos)=="string" then Positions[pos] else nil
			local off=if a then (stacks[pos] or 0) else 0
			local x=if a then (v.X-2*edge-sizeX)*a[1]+edge else pos.X
			local y=if a then (v.Y-2*edge-sizeY)*a[2]+edge+(if a[2]==1 then -off else off) else pos.Y
			local target=U.full(math.clamp(x,G.ScreenPad,math.max(G.ScreenPad,v.X-sizeX-G.ScreenPad)),
				math.clamp(y,G.ScreenPad,math.max(G.ScreenPad,v.Y-sizeY-G.ScreenPad)))
			h._frame.Size=U.full(sizeX,sizeY)
			if h._lastPos~=target then
				h._lastPos=target
				Motion.change(self,h._scope,h._frame,"HUD",{Position=target},nil,not animate)
			end
			h._height=sizeY
			if a and h:_renderable() then stacks[pos]=off+sizeY+G.Gap end
		end
	end
	if self._hudInset~=self:_hudInsets(v) then self:_layout() end
	if self._lib._resettleToasts then self._lib:_resettleToasts() end
end
function HUD:_onDestroy()
	local w=self._win
	local at=table.find(w._huds,self)
	if at then table.remove(w._huds,at) end
	self._visible=false
	w:_layoutHUDs(true)
end
local function createHUD(w: any,opts: any,list: boolean): any
	local frame=P.rect(w._lib._host,if list then "ListHUD" else "StatusHUD",ZERO)
	frame.ZIndex=44
	local c=Meta._new(HUD,w,w,if list then "ListHUD" else "HUD",opts,frame)
	local s=c._scope
	c._items,c._ids={},{}
	c._isList=list;c._hideEmpty=opts.HideWhenEmpty~=false
	c._position=if type(opts.Position)=="string" and Positions[opts.Position] then opts.Position
		elseif typeof(opts.Position)=="Vector2" and U.finite(opts.Position.X) and U.finite(opts.Position.Y) then opts.Position
		elseif list then "BottomLeft" else "TopRight"
	c._maxRows=if U.finite(opts.MaxRows) then math.clamp(math.floor(opts.MaxRows),1,20) else 6
	c._width=if U.finite(opts.Width) then math.max(48,opts.Width) else nil
	c._group=U.new("CanvasGroup",frame,{Name="HudSurface",Size=FULL,BorderSizePixel=0,BackgroundTransparency=0})
	P.surface(w,s,c._group,"Background",G.PopupRadius)
	local rail=P.rect(c._group,"AccentEdge",UDim2.new(0,1,1,-12),U.full(0,6))
	P.surface(w,s,rail,"Accent")
	rail.BackgroundTransparency=0.81
	c._head=nil
	if list then
		c._head=P.label(w,s,c._group,"Title",U.string(opts.Title,c._name),G.T.Body,"TextPrimary",nil,true)
		c._head.Position=U.full(10,0);c._head.Size=UDim2.new(1,-20,0,29)
		P.rule(w,s,c._group,U.full(0,28))
		c._body=P.scroll(w,s,c._group,"HUDList")
		c._body.Position=U.full(0,29);c._body.Size=UDim2.new(1,0,1,-29)
		P.pad(c._body,10,2,4,5);P.list(c._body,0)
	end
	w._huds=w._huds or {};table.insert(w._huds,c)
	frame.Visible=false
	if list and opts.Values then c:SetValues(opts.Values)
	elseif not list and U.array(opts.Items) then
		c._updating=true
		for _, item in ipairs(opts.Items) do c:AddItem(item) end
		c._updating=false
	end
	c:_show(false);w:_layoutHUDs(false)
	return c
end
function Window:CreateHUD(options: any): any
	return if self._dead then nil else createHUD(self,U.table(options),false)
end
function Window:CreateListHUD(options: any): any
	return if self._dead then nil else createHUD(self,U.table(options),true)
end
Window.CreateStatusBar=Window.CreateHUD

local Toast=U.class()
local NoticeTones={Default="Info",Info="Info",Success="Success",Warning="Warning",Error="Error"}
function Library:_toastTheme(): any
	if self._toastFallback then return self._toastFallback end
	local lib=self
	local w={_lib=lib,_scope=lib._scope,_binds={},_motions={},_animations=true,_speed=1,
		_theme=P.theme(Palette,Palette.Accent),_touch=UIS.TouchEnabled,_dev=true}
	function w:_usable()
		local v=lib._host.AbsoluteSize
		if v.X<2 or v.Y<2 then
			local c=workspace.CurrentCamera
			local tl,br=GuiService:GetGuiInset()
			return if c then c.ViewportSize-tl-br else Vector2.new(780,526)
		end
		return v
	end
	self._toastFallback=w
	return w
end
function Library:SetNotificationLimit(n: number): boolean
	if not U.finite(n) or n<1 then return false end
	self._toastLimit=math.clamp(math.floor(n),1,12)
	self:_resettleToasts();self:_pumpToasts()
	return true
end
function Window:SetNotificationsEnabled(on: boolean): boolean
	if self._dead then return false end
	if type(on)~="boolean" then return U.warn(self,"SetNotificationsEnabled expects boolean") end
	self._notices=on
	if not on then self._lib:_discardWindowToasts(self) end
	if self._syncSettings then self:_syncSettings() end
	return true
end
function Window:GetNotificationsEnabled(): boolean return not self._dead and self._notices~=false end
function Window:Notify(config: NotificationOptions): any
	if self._dead or self._notices==false then return nil end
	local opts=table.clone(U.table(config));opts.Window=self
	return self._lib:Notify(opts)
end
function Toast:OnClosed(fn: any): Connection return self._closed:Connect(fn) end
function Toast:IsDestroyed(): boolean return self._state=="removed" end
function Toast:IsVisible(): boolean return self._state=="visible" or self._state=="leaving" end
function Toast:_arm()
	if self._remaining==0 or self._paused or self._state~="visible" then return end
	self._timerStart=os.clock()
	self._scope:After("timeout",self._remaining,function() self:Dismiss("timeout") end)
end
function Toast:Pause(): boolean
	if self._state~="visible" or self._paused then return false end
	self._paused=true
	if self._timerStart then
		self._remaining=math.max(0.001,self._remaining-(os.clock()-self._timerStart));self._timerStart=nil
	end
	self._scope:Remove("timeout")
	return true
end
function Toast:Resume(): boolean
	if self._state~="visible" or not self._paused then return false end
	self._paused=false;self:_arm();return true
end
function Toast:_remove(reason: string,quiet: boolean?)
	if self._state=="removed" then return end
	self._state="removed"
	local lib=self._lib
	local a,b=table.find(lib._toasts,self),table.find(lib._toastQueue,self)
	if a then table.remove(lib._toasts,a) end
	if b then table.remove(lib._toastQueue,b) end
	if lib._input then lib._input:Cancel(self) end
	if not quiet then self._closed:Fire(reason) end
	self._scope:Destroy()
	if not lib._resetting and not lib._toastBatch then lib:_resettleToasts();lib:_pumpToasts() end
end
function Toast:Dismiss(reason: string?): boolean
	if self._state=="removed" or self._state=="leaving" then return false end
	local why=U.string(reason,"dismissed")
	self._scope:Remove("timeout")
	if self._state=="queued" then self:_remove(why);return true end
	self._state="leaving"
	Motion.change(self._win,self._scope,self._group,"Notification",{
		Position=U.full(-20,0),GroupTransparency=1,
	},function() self:_remove(why) end)
	return true
end
Toast.Destroy=Toast.Dismiss
function Toast:_show()
	local lib,w,s=self._lib,self._win,self._scope
	local opts=self._opts
	self._state="visible"
	if self._holder then
		self._holder.Visible=true
		self._paused=false
		self._group.Position=ZERO
		self._group.GroupTransparency=0
		self:_arm()
		return
	end
	self._holder=P.rect(lib._host,"NotificationCoordinates",ZERO)
	self._holder.ZIndex=51
	s:Give(self._holder)
	self._group=U.new("CanvasGroup",self._holder,{Name="Notice",Size=FULL,BorderSizePixel=0})
	local panel=self._group
	P.surface(w,s,panel,"Background",G.PopupRadius)
	local tone=NoticeTones[opts.Type] or "Info"
	local iconWell=P.rect(panel,"NoticeIcon",UDim2.new(0,G.ToastIconWell,1,0))
	P.icon(w,s,iconWell,if tone=="Success" then "noticeSuccess" elseif tone=="Warning" or tone=="Error" then "noticeWarning"
		elseif opts.Type=="Info" then "noticeInfo" else "noticeDefault",15,tone)
	P.rule(w,s,iconWell,UDim2.new(1,-1,0,7),UDim2.new(0,1,1,-14))
	local edge=P.rect(panel,"Severity",UDim2.new(0,1,1,-12),U.full(0,6))
	P.surface(w,s,edge,tone);edge.BackgroundTransparency=0.57
	local title=U.string(opts.Title,"Notification")
	local desc=U.string(opts.Description)
	local action=type(opts.Action)=="function"
	local closeWidth=if w._touch then G.TouchTarget else 28
	local close=P.hit(w,panel,"CloseToast",UDim2.new(0,closeWidth,1,0),UDim2.new(1,-closeWidth,0,0))
	local closeIcon=P.icon(w,s,close,"close",11,"TextMuted")
	closeIcon.Instance.Visible=w._touch==true
	close.ZIndex=5
	local body=P.hit(w,panel,"NotificationBody",UDim2.new(1,-closeWidth,1,0))
	body.Selectable=false
	local caption=P.label(w,s,body,"Message",if opts.Inline and desc~="" then title..", "..desc else title,G.T.Body,"TextPrimary",nil,true)
	local left=G.ToastIconWell+13
	caption.Position=UDim2.new(0,left,0.5,if desc=="" or opts.Inline then -10 else -20)
	caption.Size=UDim2.new(1,-left-5,0,20)
	if desc~="" and not opts.Inline then
		local detail=P.label(w,s,body,"Detail",desc,G.T.Small,"TextSecondary")
		detail.Position=UDim2.new(0,left,0.5,1);detail.Size=UDim2.new(1,-left-5,0,16)
	end
	if action then
		caption.Size=UDim2.new(1,-left-74,0,20)
		local run=P.field(w,s,panel,"NoticeAction",true)
		run.Size=UDim2.new(0,68,1,-(if w._touch then 6 else 14));run.Position=UDim2.new(1,-closeWidth-73,0,if w._touch then 3 else 7);run.ZIndex=4
		P.paint(w,s,run,"BackgroundColor3","AccentMuted")
		P.label(w,s,run,"Action",U.string(opts.ActionText,"View"),G.T.Small,"Accent",Enum.TextXAlignment.Center)
		P.hitState(w,s,run,function() return self._state=="visible" end,function()
			local ok,v=U.try(self,"action",opts.Action,self)
			if ok and v~=false then self:Dismiss("action") end
		end)
	end
	P.hitState(w,s,close,function() return self._state=="visible" end,function() self:Dismiss("manual") end,function(on)
		closeIcon:SetTone(if on then "TextPrimary" else "TextMuted")
	end)
	s:Connect(body.Activated,function(i)
		if i and i.UserInputType==TOUCH and not action and not self._swiped then self:Dismiss("manual") end
	end)
	local over=false
	s:Connect(panel.MouseEnter,function()
		over=true;closeIcon.Instance.Visible=true
		if not w._touch then self:Pause() end
	end)
	s:Connect(panel.MouseLeave,function()
		over=false;closeIcon.Instance.Visible=w._touch==true or GuiService.SelectedObject==close
		if not w._touch then self:Resume() end
	end)
	s:Connect(close.SelectionGained,function() closeIcon.Instance.Visible=true;self:Pause() end)
	s:Connect(close.SelectionLost,function() closeIcon.Instance.Visible=over or w._touch==true;if not over then self:Resume() end end)
	s:Connect(body.InputBegan,function(i)
		if self._state~="visible" or i.UserInputType~=TOUCH then return end
		self._swiped=false
		lib._input:Claim(i,self,{
			Axis="Horizontal",
			Start=function() self._swiped=true; self:Pause() end,
			Move=function(p,origin)
				panel.Position=U.full(math.clamp(p.X-origin.X,-140,140),0)
			end,
			Finish=function(p,cancelled,began)
				if not began or self._state~="visible" then return end
				if not cancelled and math.abs(panel.Position.X.Offset)>=G.Swipe then self:Dismiss("swipe")
				else Motion.change(w,s,panel,"Notification",{Position=ZERO}); self:Resume() end
			end,
		})
	end)
	if Motion.seconds(w,"Notification")>0 then panel.GroupTransparency=1;panel.Position=U.full(-16,0) end
	Motion.change(w,s,panel,"Notification",{Position=ZERO,GroupTransparency=0})
	self:_arm()
end
function Library:_noticeLayout(): (Vector2,number,number,number)
	local w=self._windows[#self._windows] or self:_toastTheme()
	local v=w:_usable()
	local narrow=v.X<620
	local edge=if narrow then G.ScreenPad else G.ToastEdge
	local top=edge
	for _, win in ipairs(self._windows) do
		for _,h in ipairs(win._huds or {}) do
			local pos=h._lastPos
			if h:_renderable() and pos and type(h._position)=="string" and h._position:match("^Top")
				and pos.X.Offset<edge+math.min(G.ToastWidth,v.X-2*edge) then
				top=math.max(top,pos.Y.Offset+(h._height or 35)+G.Gap)
			end
		end
	end
	local h=if narrow then 54 else G.ToastHeight
	local cap=math.max(1,math.floor((v.Y-top-edge+G.ToastGap)/(h+G.ToastGap)))
	return v,top,h,math.min(self._toastLimit,cap)
end
function Library:_resettleToasts()
	if not self._root or #self._toasts==0 then return end
	local v,y,height,limit=self:_noticeLayout()
	for i=#self._toasts,limit+1,-1 do
		local t=self._toasts[i]
		if t._state=="visible" then
			t:Pause()
			t._state="queued"
			t._holder.Visible=false
			t._pos=nil
			table.remove(self._toasts,i)
			table.insert(self._toastQueue,1,t)
		end
	end
	for _,t in ipairs(self._toasts) do
		local holder=t._holder
		if holder then
			local edge=if v.X<620 then G.ScreenPad else G.ToastEdge
			holder.Size=U.full(math.min(G.ToastWidth,v.X-2*edge),height)
			local target=U.full(edge,y)
			if t._pos~=target then
				Motion.change(t._win,t._scope,holder,"Notification",{Position=target},nil,t._pos==nil)
				t._pos=target
			end
			y+=height+G.ToastGap
		end
	end
end
function Library:_pumpToasts()
	if not self._root or self._resetting or self._toastBatch or #self._toastQueue==0 then return end
	local _,_,_,limit=self:_noticeLayout()
	while #self._toasts<limit and #self._toastQueue>0 do
		local t=table.remove(self._toastQueue,1)
		table.insert(self._toasts,t)
		t:_show()
	end
	self:_resettleToasts()
end
function Library:_discardWindowToasts(w: any)
	self._toastBatch=true
	for _,list in ipairs({table.clone(self._toasts),table.clone(self._toastQueue)}) do
		for _,t in ipairs(list) do if t._win==w then t:_remove("owner",true) end end
	end
	self._toastBatch=false
	self:_resettleToasts();self:_pumpToasts()
end
function Library:_clearToasts()
	self._toastBatch=true
	for _,list in ipairs({table.clone(self._toasts),table.clone(self._toastQueue)}) do
		for _,t in ipairs(list) do t:_remove("shutdown",true) end
	end
	self._toastBatch=false
end
function Library:Notify(config: NotificationOptions): any
	if self._resetting then return nil end
	local opts=U.table(config)
	self:_mount({})
	local w=opts.Window or self._windows[#self._windows] or self:_toastTheme()
	if type(w)~="table" or w._lib~=self or w._dead or w._notices==false then return nil end
	local s=Scope.new(self._scope)
	local t=setmetatable({
		_kind="Notification",_name=U.string(opts.Title,"Notification"),_lib=self,_win=w,_opts=table.clone(opts),
		_scope=s,_state="queued",_remaining=if U.finite(opts.Duration) then math.clamp(opts.Duration,0,3600) else 4,
	},Toast)
	t._closed=Signal.new(s,t,"OnClosed")
	if opts.OnClosed then t:OnClosed(opts.OnClosed) end
	table.insert(self._toastQueue,t)
	self:_pumpToasts()
	return t
end

function Window:CreateSettingsPage(options: any): any
	if self._dead then return nil end
	if self._settingsPage and not self._settingsPage._dead then return self._settingsPage end
	local opts=U.table(options)
	local page=self:AddPage({Name=U.string(opts.Name,"Settings"),Icon="settings",
		Description="Customize the product completely as you wish"})
	self._settingsPage=page
	local sub=page:AddSubPage({Name="GUI"})
	local a=sub:AddSection({Name="GUI",Side="Left"})
	local b=sub:AddSection({Name="HUD",Side="Right"})
	local scaleValues={}
	for _, x in ipairs({0.75,0.9,1,1.1,1.25,1.5,2}) do
		table.insert(scaleValues,{Value=x,Label=("%g%%"):format(x*100)})
	end
	self._customAccent=self:GetAccent()
	self._accentOn=true
	local custom=a:AddToggle({Name="Accent gui color",Flag="RedUi.GUI.CustomAccent",Default=true})
	local picker=custom:AddColorSwatch({Name="Accent gui color",Flag="RedUi.GUI.Accent",Default=self:GetAccent(),AllowAlpha=false,
		Tooltip="Change the accent color"})
	local choices=a:AddDropdown({Name="Interface scale",Flag="RedUi.GUI.Scale",Values=scaleValues,Default=1})
	local animate=a:AddToggle({Name="Using animations",Flag="RedUi.GUI.Animations",Default=self:GetAnimationsEnabled()})
	local speed=a:AddSlider({Name="Animation speed",Flag="RedUi.GUI.AnimationSpeed",Min=0,Max=2,Increment=0.1,
		Default=self:GetAnimationSpeed(),Format=function(v) return ("%.1f"):format(v) end})
	local list=opts.SpectatorHUD or self:CreateListHUD({Title="Spectators",Name="Spectators",HideWhenEmpty=true})
	local status=opts.WatermarkHUD or self:CreateHUD({Name="Watermark",Position="TopRight",Items={{Id="Name",Text=self:GetName()}}})
	local function positionOptions(h: any)
		return {Build=function(menu)
			menu:AddDropdown({Name="Position",Values={"TopLeft","TopRight","BottomLeft","BottomRight"},Default=h:GetPosition(),
				Callback=function(v) h:SetPosition(v) end})
		end}
	end
	local sl=b:AddToggle({Name="Spectator list",Flag="RedUi.HUD.Spectators",Default=list:IsVisible(),Options=positionOptions(list)})
	local wm=b:AddToggle({Name="Watermark",Flag="RedUi.HUD.Watermark",Default=status:IsVisible(),Options=positionOptions(status)})
	local no=b:AddToggle({Name="Notifications",Flag="RedUi.HUD.Notifications",Default=self:GetNotificationsEnabled(),
		Options={Build=function(menu)
			menu:AddButton({Text="Preview notification",Callback=function()
				self:Notify({Title="New notifications",Description="write here anything",Type="Default",Inline=true})
			end})
			menu:AddSlider({Name="Visible notifications",Min=1,Max=12,Default=self._lib._toastLimit,Increment=1,
				Callback=function(v) self._lib:SetNotificationLimit(v) end})
		end}})
	local function change(fn)
		return function(v) if not self._syncingSettings and not self._dead then fn(v) end end
	end
	custom._react=change(function(on)
		self._accentOn=on
		self._internalAccent=true
		self:SetAccent(if on then self._customAccent else self._base.Accent)
		self._internalAccent=false
	end)
	picker._react=change(function(color)
		self._customAccent=color
		self:SetAccent(color)
	end)
	choices._react=change(function(v) self:SetScale(v) end)
	animate._react=change(function(v) self:SetAnimationsEnabled(v) end)
	speed._react=change(function(v) self:SetAnimationSpeed(v) end)
	sl._react=change(function(v) list:SetVisible(v) end)
	wm._react=change(function(v) status:SetVisible(v) end)
	no._react=change(function(v) self:SetNotificationsEnabled(v) end)
	self._settingsControls={Accent=picker,CustomAccent=custom,Scale=choices,Animations=animate,AnimationSpeed=speed,
		Spectators=sl,Watermark=wm,Notifications=no,SpectatorHUD=list,WatermarkHUD=status}
	function self:_syncSettings()
		if self._syncingSettings or page._dead then return end
		self._syncingSettings=true
		picker:SetValue(self._customAccent or self:GetAccent(),true)
		custom:SetValue(self._accentOn==true,true)
		local current=self:GetScale()
		if not choices:HasValue(current) then
			local vals=table.clone(scaleValues);table.insert(vals,{Value=current,Label=("%g%%"):format(current*100)})
			table.sort(vals,function(x,y) return x.Value<y.Value end)
			choices:SetValues(vals,true,true)
		end
		choices:SetValue(current,true)
		animate:SetValue(self:GetAnimationsEnabled(),true)
		speed:SetDisabled(not self:GetAnimationsEnabled())
		speed:SetValue(self:GetAnimationSpeed(),true)
		no:SetValue(self:GetNotificationsEnabled(),true)
		sl:SetValue(list:IsVisible(),true);wm:SetValue(status:IsVisible(),true)
		self._syncingSettings=false
	end
	self:_syncSettings()
	page._onDestroy=function()
		if self._settingsPage==page then self._settingsPage=nil;self._settingsControls=nil;self._syncSettings=nil end
		if not opts.SpectatorHUD then list:Destroy() end
		if not opts.WatermarkHUD then status:Destroy() end
	end
	if opts.Config~=false then self:CreateConfigManager({SubPage=page:AddSubPage({Name="Config"})}) end
	return page
end
function Window:GetSettings(): any
	return if not self._dead and self._settingsControls then table.clone(self._settingsControls) else nil
end

-- Opt-in fixture using only public controllers. No aiming, rendering players or gameplay hooks.
function Library:CreateReferenceDemo(options: WindowOptions?): (any,any)
	local opts=table.clone(U.table(options))
	opts.Id=opts.Id or "RedUi.Reference"
	opts.Settings=false
	local w=self:CreateWindow(opts)
	if not w then return nil,nil end
	local aim=w:AddPage({Name="Aimbot",Icon="crosshair",Description="Customize the aimbot to accurately hit the enemy"})
	local main=aim:AddSubPage({Name="General"})
	local general=main:AddSection({Name="General",Side="Left"})
	local misc=main:AddSection({Name="Miscellaneous",Side="Right"})
	local accuracy=main:AddSection({Name="Accuracy",Side="Left"})
	local recoil=main:AddSection({Name="Recoil control",Side="Right"})
	local function bindOptions(flag)
		return {Build=function(menu)
			local key=menu:AddKeybind({Name="Binding",Flag=flag,Default=Enum.UserInputType.MouseButton3,Mode="Toggle",Compact=true})
			menu:AddSegmented({Name="",Values={"Toggle","Hold"},Default="Toggle",Callback=function(mode) key:SetMode(mode) end})
		end}
	end
	general:AddToggle({Name="Enable aimbot",Default=true,Flag="Demo.Aim.Enabled",Options=bindOptions("Demo.Aim.Bind")})
	general:AddToggle({Name="Silent aim",Default=true,Flag="Demo.Aim.Silent"})
	general:AddRangeSlider({Name="Max. distance",Min=0,Max=5000,Default={1500,3000},Increment=50,Flag="Demo.Aim.Distance"})
	general:AddSlider({Name="Field of view",Min=0,Max=180,Default=180,Increment=1,Suffix="°",Flag="Demo.Aim.FieldOfView"})
	general:AddToggle({Name="Autoshoot",Default=true,Flag="Demo.Aim.Autoshoot"})
	general:AddToggle({Name="Enable teammates",Default=true,Flag="Demo.Aim.Teammates"})
	general:AddMultiDropdown({Name="Bone selection",Values={"Head","Neck","Chest","Legs","Arms"},Flag="Demo.Aim.Bones"})
	misc:AddSlider({Name="Aimbot FOV",Min=0,Max=10,Default=5,Increment=0.1,Flag="Demo.Aim.FOV",
		Format=function(v) return ("%.1f"):format(v) end})
	misc:AddSlider({Name="Smoothness",Min=0,Max=10,Default=3.1,Increment=0.1,Flag="Demo.Aim.Smooth",
		Format=function(v) return ("%.1f"):format(v) end})
	misc:AddSlider({Name="RCS X",Min=0,Max=100,Default=50,Increment=1,Suffix="%",Flag="Demo.Aim.RCSX"})
	misc:AddSlider({Name="RCS Y",Min=0,Max=100,Default=50,Increment=1,Suffix="%",Flag="Demo.Aim.RCSY"})
	misc:AddToggle({Name="Recoil system based FOV",Default=true,Flag="Demo.Aim.RecoilFOV",Options=bindOptions("Demo.Aim.RecoilFOVBind")})
	misc:AddToggle({Name="Ignore standalone shots",Default=true,Flag="Demo.Aim.IgnoreStandalone"})
	misc:AddDropdown({Name="Aimbot mode",Values={"Disabled","On target","Auto"},Default="On target",Flag="Demo.Aim.Mode"})
	accuracy:AddToggle({Name="Aim through smoke",Default=true,Flag="Demo.Aim.Smoke"})
	accuracy:AddToggle({Name="Aim while flashed",Default=true,Flag="Demo.Aim.Flashed"})
	accuracy:AddToggle({Name="Standalone RCS",Default=false,Disabled=true,Flag="Demo.Aim.Standalone"})
	recoil:AddToggle({Name="Enable recoil",Default=true,Flag="Demo.Recoil.Enable",Options=bindOptions("Demo.Recoil.Bind")})
	recoil:AddSlider({Name="Vertical efficiency",Min=0,Max=100,Increment=1,Default=80,Suffix="%",Flag="Demo.Recoil.Vertical"})
	recoil:AddSlider({Name="Horizontal efficiency",Min=0,Max=100,Increment=1,Default=80,Suffix="%",Flag="Demo.Recoil.Horizontal"})
	recoil:AddSlider({Name="Variance",Min=0,Max=100,Increment=1,Default=10,Suffix="%",Flag="Demo.Recoil.Variance"})
	recoil:AddToggle({Name="Standalone mode",Default=true,Flag="Demo.Recoil.Standalone"})
	recoil:AddToggle({Name="Override vertically",Default=true,Flag="Demo.Recoil.OverrideVertical"})
	w:AddPage({Name="Defense",Icon="shield",Disabled=true,Tooltip="No page shown in the reference"})
	local visuals=w:AddPage({Name="Visuals",Icon="ring",
		Description="Helps you see opponents through walls, and gives you an advantage in finding opponents."})
	local enemies=visuals:AddSubPage({Name="Enemies"})
	local esp=enemies:AddSection({Name="ESP",Side="Left"})
	local chams=enemies:AddSection({Name="Chams",Side="Right"})
	local glow=enemies:AddSection({Name="Glow",Side="Left"})
	local function visualToggle(sec,name,flag,default,swatch)
		local check=sec:AddToggle({Name=name,Default=default,Flag=flag})
		if swatch then
			check:AddColorSwatch({Name=name,Default=WHITE,Flag=flag..".Color",AllowAlpha=true,Tooltip="Edit color"})
		end
		return check
	end
	visualToggle(esp,"Enable box esp","Demo.Visuals.Box",true,true)
	visualToggle(esp,"Visible bone esp","Demo.Visuals.Bone",true,true)
	esp:AddSlider({Name="Distance",Min=0,Max=3000,Increment=1,Default=3000,Flag="Demo.Visuals.Distance"})
	esp:AddDropdown({Name="Box selection",Values={"2D Box","3D Box"},Default="3D Box",Flag="Demo.Visuals.BoxStyle"})
	visualToggle(esp,"Skeleton","Demo.Visuals.Skeleton",false,true)
	visualToggle(esp,"Snap lines","Demo.Visuals.Snap",false,true)
	visualToggle(esp,"Head tracker","Demo.Visuals.Head",true,false)
	visualToggle(chams,"Enable chams","Demo.Visuals.Chams",true,true)
	visualToggle(chams,"On shot","Demo.Visuals.OnShot",false,false)
	visualToggle(chams,"Ragdolls style","Demo.Visuals.Ragdolls",true,true)
	visualToggle(glow,"Enable glow","Demo.Visuals.Glow",true,true)
	glow:AddSlider({Name="Thickness",Min=0,Max=5,Increment=0.1,Default=2.5,Flag="Demo.Visuals.Thickness",
		Format=function(v) return ("%.1f"):format(v) end})
	w:AddPage({Name="Utilities",Icon="grid",Disabled=true,Tooltip="No page shown in the reference"})
	local status=w:CreateStatusBar({Name="StatusBar",Position="TopRight",Width=435,Items={
		{Id="User",Text="PAST OWL"},{Id="Lobby",Text="1 LOBBY"},{Id="FPS",Text="144FPS"},
		{Id="Ping",Text="60PING"},{Id="Time",Text="16:25PM"},
	}})
	local spectators=w:CreateListHUD({Title="Spectators",Position="BottomLeft",HideWhenEmpty=true})
	local settings=w:CreateSettingsPage({Config=false,WatermarkHUD=status,SpectatorHUD=spectators})
	local config=settings:AddSubPage({Name="Config"})
	local conf=w:CreateConfigManager({SubPage=config,ConfirmDelete=false,ShowEmptyMessage=false})
	local preset=w:ExportConfig()
	local alt=w:ExportConfig();alt.Flags["Demo.Aim.FieldOfView"]=120
	conf:SetConfigs({
		{Id="demo-2",Name="new cfg 2",CreatedAt="01.01.2025",Data=alt},
		{Id="demo-1",Name="new config one",CreatedAt="01.01.2025",Data=preset},
	})
	conf:SetActiveConfig("demo-1")
	local elements=settings:AddSubPage({Name="Elements"})
	local buttons=elements:AddSection({Name="BUTTON",Side="Left"})
	for index, tone in ipairs({"Default","Warning","Error"}) do
		buttons:AddButton({Text="Click me, i'm button :Z",Callback=function()
			w:Notify({Title=if index==1 then "New notifications" else "New notifications 2",Description="write here anything",
				Type=tone,Duration=4,Inline=true})
		end})
	end
	aim:Select()
	return w,{Aimbot=aim,Visuals=visuals,GUI=settings:GetSubPages()[1],Config=config,Elements=elements,
		Settings=settings,Configs=conf,Status=status,Spectators=spectators}
end

return setmetatable({
	Version="1.0.0",
	_icons={},_windows={},_toasts={},_toastQueue={},_toastLimit=5,
},Library)
