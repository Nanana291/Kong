--!strict
-- NeonUI • client ModuleScript, no automatic mount or game integration.
-- CreateWindow replaces the previous NeonUI mount in its host. Use from a LocalScript.
-- Visuals use Roblox primitives; no HTTP, filesystem, or downloaded icon asset is required.
-- Mount a window with the returned library: Library:CreateWindow(options).
-- Library:CreateReferenceDemo(options) is opt-in and changes presentation state only.
-- Build hierarchy: window:AddTab -> tab:AddSubTab -> subtab:AddCard -> card:Add*.
-- Non-expandable cards show their controls inline. Expanded cards span the masonry;
-- use MultipleExpanded=true on a subtab to allow more than one explicit expansion.
-- Flags register the first live owner. ExportConfig(true) emits JSON; the default is a
-- versioned table. ImportConfig(data, {Silent=true, Atomic=true}) validates before applying.
-- Range values are {lower, upper}; keybinds use {Key=EnumItem, Mode="Hold"|"Toggle"};
-- picker values use {Color=Color3, Alpha=opacity}. Options can be scalar values or
-- {Value=..., Name=..., Icon=..., Disabled=...}. SetValues preserves selection by default.
-- Setters return success (and may return a diagnostic); destroyed controllers return
-- false rather than indexing an orphaned Instance. OnChanged returns a Disconnect handle.
-- Search is global. Search-only expansions disappear when cleared and are not persisted.
-- A picker can receive SampleColor(controller) -> Color3, opacity? from its host.
-- Without a sampler its eyedropper opens a hex field; core never samples the world.

export type OptionValue = string | number | boolean | EnumItem
export type Option = OptionValue | { Value: OptionValue, Name: string?, Icon: string?, Disabled: boolean? }
export type ColorValue = { Color: Color3, Alpha: number } -- alpha is opacity, 0..1
export type RangeValue = { number }
export type KeyValue = { Key: EnumItem, Mode: string }
export type NodeOptions = {
    Name: string?,
    Description: string?,
    Tooltip: string?,
    Aliases: { string }?,
    Order: number?,
    Visible: boolean?,
    Disabled: boolean?,
}
export type ValueOptions<T> = NodeOptions & { Default: T?, Flag: string?, Callback: ((T) -> ())? }
export type SliderOptions = ValueOptions<number> & {
    Min: number?,
    Max: number?,
    Increment: number?,
    Decimals: number?,
    Prefix: string?,
    Suffix: string?,
}
export type DropdownOptions = ValueOptions<OptionValue> & {
    Values: { Option }?,
    Searchable: boolean?,
    Placeholder: string?,
}
export type FooterLink = { Name: string, Icon: string?, Callback: (() -> ())?, Tooltip: string? }
export type CardOptions = NodeOptions & {
    Icon: string?,
    Category: string?,
    CategoryIcon: string?,
    State: string?,
    Warning: boolean?,
    Toggle: boolean?,
    Default: boolean?,
    Expandable: boolean?,
    Expanded: boolean?,
    FullWidth: boolean?,
    Flag: string?,
    Callback: ((boolean) -> ())?,
    OptionsCallback: (() -> ())?,
}
export type TabOptions = NodeOptions & { Icon: string?, Subtitle: string?, Badge: string? }
export type ThemeOptions = {
    Background: Color3?,
    BackgroundTranslucent: Color3?,
    Sidebar: Color3?,
    Content: Color3?,
    Card: Color3?,
    CardHover: Color3?,
    CardExpanded: Color3?,
    Popup: Color3?,
    Stroke: Color3?,
    Divider: Color3?,
    TextPrimary: Color3?,
    TextSecondary: Color3?,
    TextMuted: Color3?,
    TextDisabled: Color3?,
    Accent: Color3?,
    AccentBright: Color3?,
    AccentMuted: Color3?,
    AccentStripe: Color3?,
    Warning: Color3?,
    WarningMuted: Color3?,
    Success: Color3?,
    Error: Color3?,
    Radius: { [string]: number }?,
    Spacing: { [string]: number }?,
    Typography: { [string]: number }?,
    Animation: { [string]: number }?,
}
export type WindowOptions = {
    Title: string?,
    Parent: Instance?,
    Size: (Vector2 | UDim2)?,
    Position: (Vector2 | UDim2)?,
    Scale: number?,
    Accent: Color3?,
    Theme: ThemeOptions?,
    AnimationSpeed: number?,
    Draggable: boolean?,
    Resizable: boolean?,
    Visible: boolean?,
    Development: boolean?,
    Version: string?,
    FooterLinks: { FooterLink }?,
    DisplayOrder: number?,
    Touch: boolean?,
    Breadcrumb: string?,
    BackgroundImage: string?,
    ReduceTransparency: boolean?,
    OnInfo: ((any) -> ())?,
    OnNotifications: ((any) -> ())?,
    InitialPage: string?,
}

-- Internal records are heterogeneous because AddCustom and the controller hierarchy
-- share the same lifetime/metadata machinery. Public option and value types stay above.
type Obj = { [string]: any }
type Job = () -> ()
local Services = {
    Players = game:GetService("Players"),
    Tween = game:GetService("TweenService"),
    Input = game:GetService("UserInputService"),
    Gui = game:GetService("GuiService"),
    Text = game:GetService("TextService"),
    Http = game:GetService("HttpService"),
}
local Offset, Scale = UDim2.fromOffset, UDim2.fromScale
local V2, RGB = Vector2.new, Color3.fromRGB
local WHITE, BLACK = RGB(255, 255, 255), RGB(0, 0, 0)
local FONT = Font.fromName("BuilderSans")
local MEDIUM = Font.fromName("BuilderSans", Enum.FontWeight.Medium)
local Left, Right, Center = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local SIZE = V2(784, 524)
local U = {}

function U.finite(n: unknown): boolean
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end
function U.str(s: unknown, fallback: string?): string
    return if type(s) == "string" then s elseif type(fallback) == "string" then fallback else ""
end
function U.opt(t: unknown): Obj
    return if type(t) == "table" then t :: Obj else {}
end
function U.array(value: unknown): boolean
    if type(value) ~= "table" then
        return false
    end
    local count, maxIndex = 0, 0
    for key in pairs(value) do
        if type(key) ~= "number" or key % 1 ~= 0 or key < 1 then
            return false
        end
        count += 1
        maxIndex = math.max(maxIndex, key)
    end
    return count == maxIndex
end
function U.scalar(x: unknown): boolean
    return type(x) == "string" or type(x) == "boolean" or U.finite(x) or typeof(x) == "EnumItem"
end
function U.bool(_: Obj, x: unknown): (boolean, boolean?)
    if type(x) ~= "boolean" then
        return false, nil
    end
    return true, x
end
function U.has(a: { any }, v: any): boolean
    return table.find(a, v) ~= nil
end
function U.remove(a: { any }, v: any)
    local i = table.find(a, v)
    if i then
        table.remove(a, i)
    end
end
function U.copy(v: any): any
    return if type(v) == "table" then table.clone(v) else v
end
function U.eq(a: any, b: any): boolean
    if a == b then
        return true
    end
    if type(a) ~= "table" or type(b) ~= "table" then
        return false
    end
    for k, v in pairs(a) do
        if b[k] ~= v then
            return false
        end
    end
    for k, v in pairs(b) do
        if a[k] ~= v then
            return false
        end
    end
    return true
end
function U.call(f: any, ...: any): (boolean, ...any)
    if type(f) ~= "function" then
        return true
    end
    local ok, r1, r2, r3 = pcall(f, ...)
    if not ok then
        warn("[NeonUI] Consumer callback: " .. tostring(r1))
    end
    return ok, r1, r2, r3
end
function U.bad(self: Obj, method: string, expects: string): (boolean, string)
    local msg = method .. " expects " .. expects
    if self._win and self._win._dev then
        warn("[NeonUI] " .. msg)
    end
    return false, msg
end
function U.order(list: { Obj }): { Obj }
    local out = table.clone(list)
    table.sort(out, function(a, b)
        return a._order < b._order or (a._order == b._order and a._seq < b._seq)
    end)
    return out
end
function U.normalize(s: string): string
    return string.lower(s):gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
end
function U.aliases(s: unknown): string
    if type(s) == "string" then
        return s
    end
    if not U.array(s) then
        return ""
    end
    local parts = {}
    for _, v in ipairs(s :: { any }) do
        if type(v) == "string" then
            table.insert(parts, v)
        end
    end
    return table.concat(parts, " ")
end
function U.words(s: string): { string }
    local out = {}
    for word in s:gmatch("%S+") do
        table.insert(out, word)
    end
    return out
end
function U.match(s: string, words: { string }): boolean
    for _, word in ipairs(words) do
        if not string.find(s, word, 1, true) then
            return false
        end
    end
    return true
end
function U.cap(s: string, max: number): string
    if #s <= max then
        return s
    end
    local ok, p = pcall(utf8.offset, s, max + 1)
    if not ok then
        return string.sub(s, 1, max)
    end
    return if p then string.sub(s, 1, p - 1) else s
end
function U.short(s: string): string
    return string.gsub(s, "^%s*(.-)%s*$", "%1")
end
function U.wh(s: string, fontSize: number, width: number?): Vector2
    -- BuilderSans is a built-in FontFace; its enum counterpart permits synchronous layout.
    return Services.Text:GetTextSize(s, fontSize, Enum.Font.BuilderSans, V2(width or 8192, 8192))
end
function U.point(input: InputObject): Vector2
    return V2(input.Position.X, input.Position.Y)
end
function U.contains(p: Vector2, a: Vector2, s: Vector2): boolean
    return p.X >= a.X and p.X <= a.X + s.X and p.Y >= a.Y and p.Y <= a.Y + s.Y
end
function U.overlap(a: Vector2, s: Vector2, b: Vector2, t: Vector2): boolean
    return a.X + s.X > b.X and b.X + t.X > a.X and a.Y + s.Y > b.Y and b.Y + t.Y > a.Y
end
function U.paint(bg: Color3): Color3
    -- Keep foreground legible on arbitrary accent colors.
    local function linear(v: number): number
        return if v <= 0.04045 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
    end
    local y = 0.2126 * linear(bg.R) + 0.7152 * linear(bg.G) + 0.0722 * linear(bg.B)
    return if y > 0.21 then RGB(19, 12, 23) else WHITE
end

local T = {}
T.default = {
    Background = RGB(21, 23, 26),
    BackgroundTranslucent = RGB(54, 61, 68),
    Sidebar = RGB(19, 17, 18),
    Content = RGB(39, 43, 48),
    Card = RGB(22, 24, 27),
    CardHover = RGB(29, 30, 33),
    CardExpanded = RGB(21, 23, 26),
    Popup = RGB(20, 21, 23),
    Stroke = RGB(48, 46, 51),
    Divider = RGB(77, 72, 82),
    Header = RGB(18, 19, 21),
    Footer = RGB(16, 16, 17),
    Recess = RGB(16, 17, 19),
    Track = RGB(27, 28, 30),
    TextPrimary = RGB(235, 232, 237),
    TextSecondary = RGB(178, 174, 181),
    TextMuted = RGB(147, 144, 153),
    TextDisabled = RGB(113, 110, 119),
    Accent = RGB(177, 124, 206),
    AccentBright = RGB(186, 99, 218),
    AccentMuted = RGB(130, 75, 162),
    AccentStripe = RGB(142, 77, 181),
    Warning = RGB(237, 107, 111),
    WarningMuted = RGB(127, 63, 68),
    Success = RGB(115, 200, 158),
    Error = RGB(248, 84, 104),
    Radius = { Window = 12, Card = 6, Pop = 11, Field = 4, Check = 3 },
    Spacing = { Content = 18, Rail = 210, Header = 40, Footer = 38, PageHead = 68, CardGap = 10, CardPad = 15 },
    Typography = { Title = 21, Body = 12, Small = 11, Tiny = 10, Control = 13, Card = 13, Chrome = 12 },
    Animation = {
        Fast = 0.105,
        Hover = 0.13,
        Swap = 0.19,
        Grid = 0.22,
        Popup = 0.14,
        Drawer = 0.21,
        Toast = 0.21,
        Dialog = 0.17,
    },
}
T.keys = { Radius = true, Spacing = true, Typography = true, Animation = true }
function T.make(raw: unknown): Obj
    local cfg = U.opt(raw)
    local palette: Obj = table.clone(T.default)
    for key, value in pairs(T.default) do
        if T.keys[key] then
            local numbers = table.clone(value :: { [string]: number })
            for id, val in pairs(U.opt(cfg[key])) do
                if numbers[id] ~= nil and U.finite(val) and val >= 0 then
                    if key == "Typography" then
                        val = math.clamp(val, 8, 42)
                    elseif key == "Animation" then
                        val = math.min(val, 0.55)
                    else
                        val = math.min(val, numbers[id] * 1.5 + 6)
                    end
                    numbers[id] = val
                end
            end
            palette[key] = numbers
        elseif typeof(cfg[key]) == "Color3" then
            palette[key] = cfg[key]
        end
    end
    if typeof(cfg.Accent) == "Color3" then
        local a = cfg.Accent :: Color3
        if typeof(cfg.AccentBright) ~= "Color3" then
            palette.AccentBright = a:Lerp(WHITE, 0.07)
        end
        if typeof(cfg.AccentMuted) ~= "Color3" then
            palette.AccentMuted = a:Lerp(BLACK, 0.27)
        end
        if typeof(cfg.AccentStripe) ~= "Color3" then
            palette.AccentStripe = a:Lerp(BLACK, 0.12)
        end
    end
    return palette
end
function T.accent(c: Color3, theme: Obj)
    theme.Accent = c
    theme.AccentBright = c:Lerp(WHITE, 0.06)
    theme.AccentMuted = c:Lerp(BLACK, 0.28)
    theme.AccentStripe = c:Lerp(BLACK, 0.13)
end

-- Scoped jobs can be replaced (popup instances, debounce, animation) without growing a bag.
local Scope: Obj = {}
Scope.__index = Scope
function Scope.new(): Obj
    return setmetatable({ list = {}, named = {}, dead = false }, Scope) :: any
end
function Scope.Add(self: Obj, job: Job): Job
    if self.dead then
        job()
    else
        table.insert(self.list, job)
    end
    return job
end
function Scope.Set(self: Obj, name: any, job: Job?)
    local old = self.named[name]
    self.named[name] = nil
    if old then
        old()
    end
    if job then
        if self.dead then
            job()
        else
            self.named[name] = job
        end
    end
end
function Scope.Connect(self: Obj, event: RBXScriptSignal, fn: any): RBXScriptConnection
    local c = event:Connect(fn)
    self:Add(function()
        c:Disconnect()
    end)
    return c
end
function Scope.Delay(self: Obj, key: string, time: number?, fn: Job)
    self:Set(key, nil)
    if self.dead then
        return
    end
    local thread: thread
    local function cancel()
        pcall(task.cancel, thread)
    end
    local function run()
        if self.dead or self.named[key] ~= cancel then
            return
        end
        self.named[key] = nil
        fn()
    end
    if time == nil then
        thread = task.defer(run)
    else
        thread = task.delay(time, run)
    end
    self.named[key] = cancel
end
function Scope.Destroy(self: Obj)
    if self.dead then
        return
    end
    self.dead = true
    for _, job in pairs(self.named) do
        job()
    end
    for i = #self.list, 1, -1 do
        self.list[i]()
    end
    table.clear(self.list)
    table.clear(self.named)
end

local Signal: Obj = {}
Signal.__index = Signal
function Signal.new(): Obj
    return setmetatable({ count = 0, list = {} }, Signal) :: any
end
function Signal.Connect(self: Obj, fn: any): Obj?
    if self.dead or type(fn) ~= "function" then
        return nil
    end
    self.count += 1
    local index = self.count
    local conn: Obj = { Connected = true }
    conn.Disconnect = function()
        if not conn.Connected then
            return
        end
        conn.Connected = false
        self.list[index] = nil
    end
    self.list[index] = { fn, conn, index }
    return conn
end
function Signal.Fire(self: Obj, ...: any)
    if self.dead then
        return
    end
    local items = {}
    for _, entry in pairs(self.list) do
        table.insert(items, entry)
    end
    table.sort(items, function(a, b)
        return a[3] < b[3]
    end)
    for _, item in ipairs(items) do
        if item[2].Connected then
            U.call(item[1], ...)
        end
    end
end
function Signal.Destroy(self: Obj)
    self.dead = true
    for _, item in pairs(self.list) do
        item[2].Connected = false
    end
    table.clear(self.list)
end

local Class = {}
function Class.make(parent: Obj?): Obj
    local proto: Obj = {}
    local wrappers: Obj = {}
    proto.__index = function(_, k)
        local method = proto[k] or (parent and parent[k])
        local ancestor = parent
        while method == nil and ancestor do
            ancestor = ancestor.__parent
            method = ancestor and ancestor[k]
        end
        if
            type(k) ~= "string"
            or type(method) ~= "function"
            or k == "Destroy"
            or k == "IsDestroyed"
            or k:sub(1, 1) == "_"
        then
            return method
        end
        if not wrappers[k] then
            wrappers[k] = function(self, ...)
                if self._dead then
                    return U.bad(self, k, "a live controller")
                end
                return method(self, ...)
            end
        end
        return wrappers[k]
    end
    proto.__parent = parent
    return proto
end

local G = {}
function G.new(kind: string, parent: Instance?, props: Obj?): any
    local obj: any = Instance.new(kind)
    if obj:IsA("GuiObject") then
        obj.BorderSizePixel = 0
        obj.BackgroundTransparency = 1
    end
    if props then
        for k, v in pairs(props) do
            obj[k] = v
        end
    end
    obj.Parent = parent
    return obj
end
function G.frame(parent: Instance, name: string, props: Obj?): Frame
    local part = G.new("Frame", parent, props)
    part.Name = name
    return part
end
function G.rect(part: GuiObject, x: number, y: number, width: number, height: number)
    part.Position = Offset(x, y)
    part.Size = Offset(math.max(0, width), math.max(0, height))
end
function G.fill(part: GuiObject, x: number, y: number, dx: number, dy: number)
    part.Position = Offset(x, y)
    part.Size = UDim2.new(1, dx, 1, dy)
end
function G.round(obj: GuiObject, radius: number): UICorner
    return G.new("UICorner", obj, { CornerRadius = UDim.new(0, radius) })
end
function G.stroke(obj: GuiObject, col: Color3, alpha: number?, width: number?): UIStroke
    return G.new("UIStroke", obj, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = col,
        Transparency = alpha or 0,
        Thickness = width or 1,
    })
end
function G.grad(obj: GuiObject, angle: number, colors: ColorSequence?, alpha: NumberSequence?): UIGradient
    local props: Obj = { Rotation = angle }
    props.Color, props.Transparency = colors, alpha
    return G.new("UIGradient", obj, props)
end
function G.nseq(points: { { number } }): NumberSequence
    local keys = {}
    for i, p in ipairs(points) do
        keys[i] = NumberSequenceKeypoint.new(p[1], p[2])
    end
    return NumberSequence.new(keys)
end
function G.cseq(points: { { any } }): ColorSequence
    local keys = {}
    for i, p in ipairs(points) do
        keys[i] = ColorSequenceKeypoint.new(p[1], p[2])
    end
    return ColorSequence.new(keys)
end
function G.surface(parent: Instance, name: string, c: Color3, alpha: number, radius: number?, z: number?): Frame
    local f = G.frame(parent, name, { BackgroundColor3 = c, BackgroundTransparency = alpha, ZIndex = z or 1 })
    if radius and radius > 0 then
        G.round(f, radius)
    end
    return f
end
function G.text(parent: Instance, name: string, s: string, size: number, c: Color3, props: Obj?): TextLabel
    local label = G.new("TextLabel", parent, {
        Name = name,
        Text = s,
        TextSize = size,
        TextColor3 = c,
        TextXAlignment = Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        FontFace = FONT,
        AutoLocalize = false,
    })
    if props then
        for k, v in pairs(props) do
            (label :: any)[k] = v
        end
    end
    return label
end
function G.button(parent: Instance, name: string, z: number?): TextButton
    return G.new("TextButton", parent, {
        Name = name,
        Text = "",
        AutoButtonColor = false,
        ZIndex = z or 2,
        Selectable = true,
        Active = true,
    })
end
function G.scroll(parent: Instance, name: string, horizontal: boolean?): ScrollingFrame
    return G.new("ScrollingFrame", parent, {
        Name = name,
        CanvasSize = Offset(0, 0),
        ScrollBarThickness = if horizontal then 0 else 3,
        ClipsDescendants = true,
        Active = true,
        Selectable = false,
        ScrollingDirection = if horizontal then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        VerticalScrollBarInset = Enum.ScrollBarInset.None,
    })
end
function G.line(
    parent: GuiObject,
    x1: number,
    y1: number,
    x2: number,
    y2: number,
    thick: number,
    c: Color3,
    a: number?
): Frame
    local dx, dy = x2 - x1, y2 - y1
    return G.frame(parent, "Mark", {
        AnchorPoint = V2(0.5, 0.5),
        Position = Offset((x1 + x2) / 2, (y1 + y2) / 2),
        Size = Offset(math.sqrt(dx * dx + dy * dy), thick),
        Rotation = math.deg(math.atan2(dy, dx)),
        BackgroundColor3 = c,
        BackgroundTransparency = a or 0,
    })
end

local Icon = {}
-- Glyphs use a 24-unit grid; polylines, filled boxes and rings remain self-contained.
Icon.art = {
    keyboard = {
        { "r", 2, 5, 20, 14, 3 },
        { "n", 6, 9, 2, 2 },
        { "n", 11, 9, 2, 2 },
        { "n", 16, 9, 2, 2 },
        {
            "n",
            6,
            14,
            12,
            1.8,
        },
    },
    target = {
        { "o", 4, 4, 16, 16 },
        { "d", 9, 9, 6 },
        { "p", 12, 0, 12, 5 },
        { "p", 12, 19, 12, 24 },
        {
            "p",
            0,
            12,
            5,
            12,
        },
        {
            "p",
            19,
            12,
            24,
            12,
        },
    },
    bolt = { { "p", 14, 2, 4, 14, 11, 14, 9, 22, 20, 9, 13, 9, 14, 2 }, { "p", 13, 7, 8, 12, 15, 12, 11, 17 } },
    eye = {
        { "p", 1.5, 12, 6, 6.5, 12, 4.7, 18, 6.5, 22.5, 12, 18, 17.5, 12, 19.3, 6, 17.5, 1.5, 12 },
        {
            "d",
            8.5,
            8.5,
            7,
        },
    },
    run = {
        { "d", 12, 2, 5 },
        { "p", 5, 12, 9, 8, 14, 7, 17, 12, 21, 12 },
        { "p", 14, 7, 11, 14, 17, 17, 18, 22 },
        {
            "p",
            11,
            14,
            8,
            20,
            3,
            20,
        },
    },
    folder = { { "b", 2, 7, 20, 14, 2.6 }, { "b", 2, 4, 9, 6, 2 } },
    search = { { "o", 2, 2, 13, 13 }, { "p", 13, 13, 21, 21 } },
    bell = { { "b", 6, 4, 12, 13, 4 }, { "b", 3, 14, 18, 4, 1.5 }, { "b", 10, 1, 4, 6, 1.8 }, { "d", 9, 18, 6 } },
    info = { { "o", 2, 2, 20, 20 }, { "d", 10.6, 6, 2.8 }, { "p", 12, 11, 12, 17 } },
    settings = {
        {
            "p",
            10,
            2,
            14,
            2,
            15,
            5,
            18,
            6,
            21,
            6,
            22,
            10,
            20,
            12,
            22,
            15,
            20,
            19,
            17,
            18,
            15,
            19,
            14,
            22,
            10,
            22,
            9,
            19,
            6,
            18,
            4,
            19,
            2,
            15,
            4,
            12,
            2,
            10,
            3,
            6,
            6,
            6,
            9,
            5,
            10,
            2,
        },
        { "o", 8, 8, 8, 8 },
    },
    gear = {
        { "o", 4, 4, 16, 16 },
        { "b", 9, 1, 6, 5, 1 },
        { "b", 9, 18, 6, 5, 1 },
        { "b", 1, 9, 5, 6, 1 },
        { "b", 18, 9, 5, 6, 1 },
        { "p", 5, 5, 8, 8 },
        { "p", 16, 16, 19, 19 },
        { "p", 19, 5, 16, 8 },
        { "p", 8, 16, 5, 19 },
    },
    trend = { { "p", 2, 16, 8, 10, 13, 14, 21, 5 }, { "p", 15, 5, 21, 5, 21, 11 } },
    filter = { { "p", 2, 4, 22, 4, 15, 12, 15, 20, 9, 22, 9, 12, 2, 4 }, { "p", 5, 7, 19, 7 } },
    warning = {
        { "p", 12, 2, 23, 21, 1, 21, 12, 2 },
        { "b", 10.2, 4.2, 3.6, 4.4, 1 },
        { "b", 7.7, 8.2, 3, 7, 1 },
        { "b", 13.3, 8.2, 3, 7, 1 },
        { "b", 5.8, 12, 4.7, 7.8, 1 },
        { "b", 13.5, 12, 4.7, 7.8, 1 },
        { "b", 9.8, 14.5, 4.4, 1.4, 1 },
        { "b", 3.7, 17.7, 16.6, 3.1, 1 },
    },
    grid = {
        { "b", 2, 2, 8, 8, 1.5 },
        { "b", 14, 2, 8, 8, 1.5 },
        { "b", 2, 14, 8, 8, 1.5 },
        { "b", 14, 14, 8, 8, 1.5 },
    },
    priority = {
        { "p", 2, 5, 12, 5 },
        { "p", 2, 11, 10, 11 },
        { "p", 2, 17, 9, 17 },
        { "p", 18, 6, 18, 19 },
        {
            "p",
            14,
            15,
            18,
            19,
            22,
            15,
        },
    },
    ruler = {
        { "p", 2, 21, 2, 3, 22, 3, 22, 10, 9, 10, 9, 21, 2, 21 },
        { "p", 7, 4, 7, 7 },
        { "p", 12, 4, 12, 7 },
        {
            "p",
            17,
            4,
            17,
            7,
        },
        {
            "p",
            3,
            15,
            6,
            15,
        },
    },
    mouse = { { "r", 6, 2, 12, 20, 5 }, { "p", 12, 4, 12, 9 } },
    clock = { { "o", 2, 2, 20, 20 }, { "p", 12, 5, 12, 12, 16, 14 } },
    check = { { "p", 3, 12, 9, 18, 21, 5 } },
    chevron = { { "p", 5, 9, 12, 16, 19, 9 } },
    up = { { "p", 5, 15, 12, 8, 19, 15 } },
    right = { { "p", 9, 5, 16, 12, 9, 19 } },
    cross = { { "p", 5, 5, 19, 19 }, { "p", 5, 19, 19, 5 } },
    menu = { { "p", 3, 5, 21, 5 }, { "p", 3, 12, 21, 12 }, { "p", 3, 19, 21, 19 } },
    plus = { { "p", 5, 12, 19, 12 }, { "p", 12, 5, 12, 19 } },
    minus = { { "p", 5, 12, 19, 12 } },
    support = {
        { "p", 3, 16, 3, 10, 5, 6, 9, 4, 15, 4, 19, 6, 21, 10, 21, 16 },
        { "r", 2, 12, 5, 8, 2 },
        {
            "r",
            17,
            12,
            5,
            8,
            2,
        },
    },
    youtube = { { "r", 1, 4, 22, 16, 4 }, { "p", 10, 8, 16, 12, 10, 16, 10, 8 } },
    discord = {
        { "p", 2, 17, 4, 7, 9, 5, 15, 5, 20, 7, 22, 17, 17, 20, 14, 17, 10, 17, 7, 20, 2, 17 },
        { "d", 6, 10, 4 },
        {
            "d",
            14,
            10,
            4,
        },
    },
    tiktok = { { "p", 14, 2, 14, 15, 12, 19, 8, 21, 4, 19, 4, 15, 7, 12, 11, 12 }, { "p", 14, 2, 18, 6, 22, 7 } },
    dropper = {
        { "p", 3, 21, 6, 14, 14, 6, 18, 10, 10, 18, 3, 21 },
        { "p", 13, 5, 19, 11 },
        { "p", 15, 5, 19, 1, 23, 5, 19, 9 },
    },
    trash = { { "p", 3, 6, 21, 6 }, { "p", 7, 6, 8, 21, 16, 21, 17, 6 }, { "p", 9, 3, 15, 3 } },
    dot = { { "d", 7, 7, 10 } },
    grip = { { "p", 7, 22, 22, 7 }, { "p", 14, 22, 22, 14 } },
}
function Icon.asset(s: unknown): boolean
    return type(s) == "string" and (s:match("^rbxassetid://%d+$") ~= nil or s:match("^rbxasset://") ~= nil)
end
function Icon.draw(root: GuiObject, id: string, size: number, col: Color3): Obj
    local parts: Obj = { root = root, items = {}, id = id, size = size }
    if Icon.asset(id) then
        local img = G.new("ImageLabel", root, { Size = Scale(1, 1), Image = id, ImageColor3 = col })
        table.insert(parts.items, { img, "ImageColor3" })
        return parts
    end
    local a = Icon.art[string.lower(id)] or Icon.art.dot
    local k = size / 24
    local function add(f: Instance, prop: string)
        table.insert(parts.items, { f, prop })
    end
    for _, mark in ipairs(a) do
        local m = mark :: { any }
        if m[1] == "p" then
            for i = 2, #m - 3, 2 do
                add(
                    G.line(root, m[i] * k, m[i + 1] * k, m[i + 2] * k, m[i + 3] * k, math.max(1, 2 * k), col),
                    "BackgroundColor3"
                )
            end
        else
            local ring = m[1] == "o" or m[1] == "r"
            local hollow = m[1] == "n"
            local f = G.surface(root, "Shape", col, if ring or hollow then 1 else 0)
            local h = if m[1] == "d" then m[4] else m[5]
            if m[1] == "d" or m[1] == "o" then
                G.round(f, size)
            elseif m[6] then
                G.round(f, m[6] * k)
            end
            G.rect(f, m[2] * k, m[3] * k, m[4] * k, h * k)
            if ring or hollow then
                add(G.stroke(f, col, 0, math.max(0.8, k * 1.7)), "Color")
            else
                add(f, "BackgroundColor3")
            end
        end
    end
    return parts
end
function Icon.new(parent: Instance, id: string, size: number, col: Color3, z: number?): Obj
    local f = G.frame(parent, "Icon", { Size = Offset(size, size), ZIndex = z or 1 })
    return Icon.draw(f, id, size, col)
end
function Icon.color(icon: Obj?, c: Color3)
    if not icon or icon.color == c then
        return
    end
    icon.color = c
    for _, p in ipairs(icon.items) do
        p[1][p[2]] = c
    end
end
function Icon.swap(icon: Obj, id: string, c: Color3): Obj
    if id == icon.id then
        Icon.color(icon, c)
        return icon
    end
    icon.root:ClearAllChildren()
    return Icon.draw(icon.root, id, icon.size, c)
end
function Icon.at(icon: Obj, x: number, y: number)
    icon.root.Position = Offset(x - icon.size / 2, y - icon.size / 2)
end

local Motion = {}
Motion.styles = {
    Fast = Enum.EasingStyle.Quad,
    Hover = Enum.EasingStyle.Sine,
    Swap = Enum.EasingStyle.Quart,
    Grid = Enum.EasingStyle.Quart,
    Popup = Enum.EasingStyle.Quint,
    Drawer = Enum.EasingStyle.Quart,
    Toast = Enum.EasingStyle.Quart,
    Dialog = Enum.EasingStyle.Quart,
}
function Motion.to(win: Obj, scope: Obj, key: any, object: Instance, token: string, props: Obj, after: Job?)
    scope:Set(key, nil)
    local time = win._theme.Animation[token] / math.max(0.1, win._speed)
    if win._speed == 0 or time == 0 or scope.dead then
        if not scope.dead then
            for k, v in pairs(props) do
                (object :: any)[k] = v
            end
            if after then
                after()
            end
        end
        return
    end
    local tween =
        Services.Tween:Create(object, TweenInfo.new(time, Motion.styles[token], Enum.EasingDirection.Out), props)
    local conn: RBXScriptConnection?
    local function finish()
        if conn then
            conn:Disconnect()
            conn = nil
        end
        tween:Cancel()
        tween:Destroy()
    end
    scope:Set(key, finish)
    conn = tween.Completed:Connect(function(state)
        if scope.named[key] ~= finish then
            return
        end
        scope.named[key] = nil
        if conn then
            conn:Disconnect()
            conn = nil
        end
        tween:Destroy()
        if state == Enum.PlaybackState.Completed and not scope.dead and after then
            after()
        end
    end)
    tween:Play()
end

local Router: Obj = {}
Router.__index = Router
function Router.new(w: Obj): Obj
    local r: Obj = setmetatable({ win = w, targets = {}, binds = {}, sequence = 0 }, Router) :: any
    local ui = Services.Input
    w._scope:Connect(ui.InputChanged, function(input)
        r:_move(input)
    end)
    w._scope:Connect(ui.InputEnded, function(input)
        r:_end(input)
    end)
    w._scope:Connect(ui.InputBegan, function(input, used)
        r:_key(input, used)
    end)
    w._scope:Connect(ui.WindowFocusReleased, function()
        r:Cancel()
        r:_releaseKeys()
        if r.capture then
            r.capture:CancelCapture()
        end
        w:_hideTip()
    end)
    w._scope:Connect(ui.TextBoxFocused, function()
        r:_releaseKeys()
    end)
    return r
end
function Router.pointer(input: InputObject): boolean
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
function Router.Start(self: Obj, who: Obj, input: InputObject, cfg: Obj): boolean
    if self.owner or not Router.pointer(input) or self.win._dead or not self.win._shown then
        return false
    end
    if self.capture and self.capture ~= who then
        return false
    end
    local touch = input.UserInputType == Enum.UserInputType.Touch
    local lease: Obj = {
        who = who,
        input = input,
        touch = touch,
        cfg = cfg,
        from = U.point(input),
        started = false,
    }
    self.owner = lease
    if not cfg.keepTip then
        self.win:_hideTip()
    end
    if not (cfg.threshold and (touch or cfg.mouseThreshold)) then
        self:_begin(lease, lease.from)
    end
    return true
end
function Router._begin(self: Obj, lease: Obj, p: Vector2)
    lease.started = true
    local sc = lease.cfg.scroll
    if sc and sc.Parent then
        lease.scroll = sc
        lease.oldScrolling = sc.ScrollingEnabled
        sc.ScrollingEnabled = false
    end
    if lease.cfg.begin then
        lease.cfg.begin(p)
    end
end
function Router._move(self: Obj, input: InputObject)
    local p = U.point(input)
    local hint = self.win._hintPress
    if hint and input == hint.input and (p - hint.from).Magnitude > 7 then
        self.win:_hideTip()
    end
    local lease = self.owner
    if not lease then
        return
    end
    if lease.touch then
        if input ~= lease.input then
            return
        end
    elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end
    local delta = p - lease.from
    if not lease.started then
        local threshold = lease.cfg.threshold or 0
        if lease.cfg.axis == "x" and math.abs(delta.Y) >= threshold and math.abs(delta.Y) > math.abs(delta.X) then
            self:Cancel()
            return
        end
        if delta.Magnitude < threshold then
            return
        end
        self:_begin(lease, p)
    end
    if self.owner == lease and lease.cfg.move then
        lease.cfg.move(p, delta)
    end
end
function Router._end(self: Obj, input: InputObject)
    local hint = self.win._hintPress
    if hint and input == hint.input then
        if hint.fired then
            if self.win._suppressTap then
                self.win._suppressTap.untilTime = os.clock() + 0.22
            end
            self.win._scope:Delay("hint", 1.7, function()
                self.win:_hideTip()
            end)
        else
            self.win:_hideTip()
        end
        self.win._hintPress = nil
    end
    local lease = self.owner
    if
        lease and (input == lease.input or (not lease.touch and input.UserInputType == Enum.UserInputType.MouseButton1))
    then
        self:_finish(lease, input.UserInputState == Enum.UserInputState.Cancel, U.point(input))
    end
    for _, binding in pairs(self.binds) do
        binding:_keyEnded(input)
    end
end
function Router._finish(self: Obj, lease: Obj, cancel: boolean, p: Vector2?)
    self.owner = nil
    if lease.scroll and lease.scroll.Parent then
        lease.scroll.ScrollingEnabled = lease.oldScrolling
    end
    if not lease.started and not cancel and lease.cfg.tap then
        lease.cfg.tap(p or lease.from)
    end
    if lease.started and lease.cfg.finish then
        lease.cfg.finish(cancel)
    end
end
function Router.Cancel(self: Obj, who: Obj?)
    local lease = self.owner
    if lease and (who == nil or lease.who == who) then
        self:_finish(lease, true)
    end
end
function Router._releaseKeys(self: Obj)
    for _, binding in pairs(self.binds) do
        binding:_releaseKey()
    end
end
function Router._usable(self: Obj, ui: GuiObject): boolean
    local w = self.win
    if w._dead or not w._shown or not ui.Parent or not ui.Visible or not ui.Selectable then
        return false
    end
    local modal = w._dialog and w._dialog.frame
    local portal = w._popup and w._popup.opened
    local cage = modal or (portal and portal.body) or (w._drawerOpen and w._drawer)
    if cage and not ui:IsDescendantOf(cage) and not (cage == w._drawer and ui == w._menu) then
        return false
    end
    local obj: Instance? = ui
    local a, b = ui.AbsolutePosition, ui.AbsoluteSize
    while obj and obj ~= w._gui do
        if obj:IsA("GuiObject") then
            if not obj.Visible then
                return false
            end
            if obj:IsA("ScrollingFrame") and not U.overlap(a, b, obj.AbsolutePosition, obj.AbsoluteSize) then
                return false
            end
        end
        obj = obj.Parent
    end
    return obj == w._gui and b.X > 0 and b.Y > 0
end
function Router._traverse(self: Obj, backwards: boolean)
    local selected = Services.Gui.SelectedObject
    local current = self.targets[selected :: any]
    local nearest, wrap = nil, nil
    local pos = current and current.seq or (if backwards then math.huge else 0)
    for ui, item in pairs(self.targets) do
        if self:_usable(ui) and (not item.allow or item.allow()) then
            local seq = item.seq
            if not wrap or (if backwards then seq > wrap.seq else seq < wrap.seq) then
                wrap = item
            end
            if
                (if backwards then seq < pos else seq > pos)
                and (not nearest or (if backwards then seq > nearest.seq else seq < nearest.seq))
            then
                nearest = item
            end
        end
    end
    local choice = nearest or wrap
    if choice then
        Services.Gui.SelectedObject = choice.ui
    end
end
function Router.Register(self: Obj, scope: Obj, ui: GuiObject, fn: any, allow: any)
    self.sequence += 1
    self.targets[ui] = { seq = self.sequence, ui = ui, fn = fn, allow = allow }
    ui.SelectionImageObject = self.win._focusRing
    scope:Add(function()
        self.targets[ui] = nil
        if Services.Gui.SelectedObject == ui then
            Services.Gui.SelectedObject = nil
        end
    end)
end
function Router.Action(self: Obj, scope: Obj, btn: GuiButton, fn: any, allow: any?)
    self:Register(scope, btn, fn, allow)
    scope:Connect(btn.Activated, function(input)
        if self.win._dead or self.owner or (allow and not allow()) or not self:_usable(btn) then
            return
        end
        local suppress = self.win._suppressTap
        if
            suppress
            and os.clock() < suppress.untilTime
            and (input == suppress.input or (input == nil and (btn == suppress.ui or btn:IsDescendantOf(suppress.ui))))
        then
            self.win._suppressTap = nil
            return
        end
        fn(input)
    end)
end
function Router._key(self: Obj, input: InputObject, used: boolean)
    local w = self.win
    if not w._shown or w._dead then
        return
    end
    local code = input.KeyCode
    if code == Enum.KeyCode.Escape or code == Enum.KeyCode.ButtonB then
        if self.capture then
            self.capture:CancelCapture()
            return
        end
        if w._dialog then
            w._dialog:Close()
            return
        end
        if w._popup.opened then
            w._popup:Close()
            return
        end
        if w._drawerOpen then
            w:_showDrawer(false)
            return
        end
        if w._query ~= "" and Services.Input:GetFocusedTextBox() == w._search then
            w:SetSearch("")
            return
        end
    end
    if self.capture and not Services.Input:GetFocusedTextBox() then
        local c = self.capture
        if
            input.UserInputType == Enum.UserInputType.Keyboard
            or (not used and input.UserInputType ~= Enum.UserInputType.Touch)
        then
            if c:_captureInput(input) then
                return
            end
        end
    end
    if Services.Input:GetFocusedTextBox() then
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        if code == Enum.KeyCode.Tab and not used then
            self:_traverse(
                Services.Input:IsKeyDown(Enum.KeyCode.LeftShift) or Services.Input:IsKeyDown(Enum.KeyCode.RightShift)
            )
            return
        end
        if (code == Enum.KeyCode.Left or code == Enum.KeyCode.Right) and not used then
            local selected = Services.Gui.SelectedObject
            local action = self.targets[selected :: any]
            if action and action.arrow and self:_usable(action.ui) and (not action.allow or action.allow()) then
                action.arrow(if code == Enum.KeyCode.Left then -1 else 1)
                return
            end
        end
        if (code == Enum.KeyCode.Return or code == Enum.KeyCode.Space) and not used then
            local selected = Services.Gui.SelectedObject
            local action = self.targets[selected :: any]
            if action and not self.owner and self:_usable(action.ui) and (not action.allow or action.allow()) then
                action.fn(input)
                return
            end
        end
    end
    if used or w._dialog or w._popup.opened or w._drawerOpen or self.owner or self.capture then
        return
    end
    for _, binding in pairs(self.binds) do
        binding:_keyBegan(input)
    end
end

local Popup: Obj = {}
Popup.__index = Popup
function Popup.new(w: Obj, portal: Frame): Obj
    return setmetatable({ w = w, portal = portal }, Popup) :: any
end
function Popup.Is(self: Obj, owner: Obj): boolean
    return self.opened ~= nil and self.opened.owner == owner
end
function Popup._attached(self: Obj, p: Obj): boolean
    if self.w._dead or not self.w._shown or p.owner._dead or not p.anchor.Parent then
        return false
    end
    if p.owner._interactive and not p.owner:_interactive() then
        return false
    end
    local obj: Instance? = p.anchor
    local a, b = p.anchor.AbsolutePosition, p.anchor.AbsoluteSize
    while obj and obj ~= self.w._gui do
        if obj:IsA("GuiObject") then
            if not obj.Visible then
                return false
            end
            if obj:IsA("ScrollingFrame") and not U.overlap(a, b, obj.AbsolutePosition, obj.AbsoluteSize) then
                return false
            end
        end
        obj = obj.Parent
    end
    return obj == self.w._gui
end
function Popup.Refresh(self: Obj)
    local p = self.opened
    if not p then
        return
    end
    if not self:_attached(p) then
        self:Close()
        return
    end
    local view = self.w._view
    local origin = self.portal.AbsolutePosition
    local anchor, bounds = p.anchor.AbsolutePosition - origin, p.anchor.AbsoluteSize
    local margin = 7
    local width, height =
        math.min(p.width, math.max(1, view.X - 2 * margin)), math.min(p.height, math.max(1, view.Y - 2 * margin))
    local y = anchor.Y + bounds.Y + 4
    if y + height > view.Y - margin and anchor.Y - height - 4 >= margin then
        y = anchor.Y - height - 4
    end
    local x = if p.edge then anchor.X + bounds.X - math.min(bounds.X, 13) else anchor.X
    if not p.edge and x + width > view.X - margin then
        x = anchor.X + bounds.X - width
    end
    x = math.clamp(x, margin, math.max(margin, view.X - width - margin))
    y = math.clamp(y, margin, math.max(margin, view.Y - height - margin))
    G.rect(p.holder, math.floor(x + 0.5), math.floor(y + 0.5), width, height)
end
function Popup.Open(self: Obj, owner: Obj, anchor: GuiObject, width: number, height: number, opts: Obj?): Obj?
    local options = opts or {}
    local w = self.w
    if w._dead or not w._shown or w._dialog or w._drawerOpen or w._view.Y < 65 then
        return nil
    end
    local preview = { owner = owner, anchor = anchor }
    if not self:_attached(preview) then
        return nil
    end
    self:Close()
    if w._router.capture and w._router.capture ~= owner then
        w._router.capture:CancelCapture()
    end
    w._router:Cancel()
    if w._dead then
        return nil
    end
    w._router:_releaseKeys()
    if w._dead then
        return nil
    end
    local focus = Services.Input:GetFocusedTextBox()
    if focus and focus:IsDescendantOf(w._gui) then
        focus:ReleaseFocus(false)
    end
    if not self:_attached(preview) or w._dialog or self.opened then
        return nil
    end
    w:_hideTip()
    local p: Obj = {
        owner = owner,
        anchor = anchor,
        width = width,
        height = height,
        scope = Scope.new(),
        edge = options.Edge,
        close = options.Close,
        previous = Services.Gui.SelectedObject,
    }
    self.opened = p
    self.portal.Visible = true
    local overlay = G.button(self.portal, "DismissPopup", 1)
    overlay.Size = Scale(1, 1)
    overlay.Selectable = false
    p.holder = G.frame(self.portal, "AnchoredPopup", { ZIndex = 3 })
    local shadow = G.surface(p.holder, "Shadow", BLACK, 0.69, w._theme.Radius.Pop + 1, 1)
    G.fill(shadow, -3, 3, 6, 5)
    p.body = G.surface(p.holder, "Surface", w._theme.Popup, 0.035, w._theme.Radius.Pop, 2)
    p.body.Size = Scale(1, 1)
    p.body.ClipsDescendants = true
    p.body.Active = true
    p.stroke = G.stroke(p.body, w._theme.Stroke, 0.44)
    p.scope:Add(function()
        p.holder:Destroy()
        overlay:Destroy()
    end)
    p.scope:Connect(overlay.Activated, function()
        if self.opened == p then
            self:Close()
        end
    end)
    for _, key in ipairs({ "AbsolutePosition", "AbsoluteSize" }) do
        p.scope:Connect(anchor:GetPropertyChangedSignal(key), function()
            if self.opened == p then
                self:Refresh()
            end
        end)
    end
    p.scope:Connect(anchor.AncestryChanged, function()
        if self.opened == p then
            self:Refresh()
        end
    end)
    self:Refresh()
    if self.opened ~= p then
        return nil
    end
    p.body.Position = Offset(0, -4)
    p.body.BackgroundTransparency = 0.53
    Motion.to(w, p.scope, "entry", p.body, "Popup", { Position = Offset(0, 0), BackgroundTransparency = 0.035 })
    return p
end
function Popup.Close(self: Obj, owner: Obj?)
    local p = self.opened
    if not p or (owner and owner ~= p.owner) then
        return false
    end
    self.opened = nil
    local w = self.w
    w._router:Cancel(p.owner)
    local selected = Services.Gui.SelectedObject
    if selected and selected:IsDescendantOf(p.holder) then
        Services.Gui.SelectedObject = nil
    end
    local focused = Services.Input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(p.holder) then
        focused:ReleaseFocus(false)
    end
    p.scope:Destroy()
    self.portal.Visible = false
    if not w._dead and w._shown and p.previous and w._router:_usable(p.previous) then
        Services.Gui.SelectedObject = p.previous
    end
    if p.close then
        p.close()
    end
    return true
end

local Node = Class.make()
local Value = Class.make(Node)
local Factories: Obj = {}
local function initNode(class: Obj, w: Obj, host: Obj?, cfg: Obj, instance: GuiObject): Obj
    w._seq += 1
    local self: Obj = setmetatable({
        _win = w,
        _host = host,
        _scope = Scope.new(),
        _name = U.str(cfg.Name),
        _desc = U.str(cfg.Description),
        _tip = U.str(cfg.Tooltip),
        _aliases = U.aliases(cfg.Aliases),
        _vis = cfg.Visible ~= false,
        _disabled = cfg.Disabled == true,
        _order = if U.finite(cfg.Order) then cfg.Order else w._seq,
        _seq = w._seq,
        _ui = instance,
    }, class) :: any
    instance.Name = if self._name == "" then instance.Name else self._name
    self._card = host and host._card
    self._scope:Add(function()
        instance:Destroy()
    end)
    return self
end
function Node._invalidate(self: Obj)
    local w = self._win
    if self._card then
        self._card._index = nil
    end
    if self._sub and self._sub._tab then
        self._sub._layoutDirty = true
    end
    w:_schedule()
end
function Node._rootVisible(self: Obj): boolean
    return self._vis
end
function Node._enabled(self: Obj): boolean
    local node: Obj? = self
    while node do
        if node._dead or node._disabled or not node._vis or node._state == "Disabled" then
            return false
        end
        node = node._host
    end
    return true
end
function Node._interactive(self: Obj): boolean
    local w = self._win
    if not w._shown or not self:_enabled() then
        return false
    end
    if self._card then
        local card = self._card
        if card._sub and card._sub ~= w._activeSub then
            return false
        end
        if card._filtered == false then
            return false
        end
        if card ~= self and not self._header and not (card._expanded or card._forceExpand or not card._expandable) then
            return false
        end
    end
    return true
end
function Node._release(self: Obj)
    local w = self._win
    w._router:Cancel(self)
    w._popup:Close(self)
    if self._box and self._box:IsFocused() then
        self._box:ReleaseFocus(false)
    end
    if w._router.capture == self then
        w._router.capture = nil
        if not self._dead then
            self:_repaint(false)
        end
    end
    if self._releaseKey then
        self:_releaseKey()
    end
end
function Node._repaint(self: Obj, animated: boolean?)
    if self._nameLabel then
        self._nameLabel.Text = self._name
        self._nameLabel.TextColor3 = if self:_enabled()
            then self._win._theme.TextPrimary
            else self._win._theme.TextDisabled
    end
    if self._help then
        self._help.Text = self._desc
        self._help.TextColor3 = if self:_enabled() then self._win._theme.TextMuted else self._win._theme.TextDisabled
    end
    if self._render then
        self:_render(animated)
    end
end
function Node.SetVisible(self: Obj, visible: boolean)
    if type(visible) ~= "boolean" then
        return U.bad(self, "SetVisible", "boolean")
    end
    if self._vis ~= visible then
        self._vis = visible
        if not visible then
            self:_release()
        end
        self._ui.Visible = visible and self._filtered ~= false
        self:_invalidate()
    end
    return true
end
function Node.IsVisible(self: Obj): boolean
    return self._vis
end
function Node.SetDisabled(self: Obj, disabled: boolean)
    if type(disabled) ~= "boolean" then
        return U.bad(self, "SetDisabled", "boolean")
    end
    self._disabled = disabled
    if disabled then
        self:_release()
    end
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Node.IsDisabled(self: Obj): boolean
    return self._disabled
end
function Node.SetName(self: Obj, name: string)
    if type(name) ~= "string" then
        return U.bad(self, "SetName", "string")
    end
    self._name = name
    self._ui.Name = name
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Node.GetName(self: Obj): string
    return self._name
end
function Node.SetDescription(self: Obj, desc: string)
    if type(desc) ~= "string" then
        return U.bad(self, "SetDescription", "string")
    end
    self._desc = desc
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Node.GetDescription(self: Obj): string
    return self._desc
end
function Node.SetAliases(self: Obj, aliases: string | { string })
    if type(aliases) ~= "string" and not U.array(aliases) then
        return U.bad(self, "SetAliases", "string or array")
    end
    self._aliases = U.aliases(aliases)
    self:_invalidate()
    return true
end
function Node.SetTooltip(self: Obj, tip: string?)
    if tip ~= nil and type(tip) ~= "string" then
        return U.bad(self, "SetTooltip", "string or nil")
    end
    self._tip = tip or ""
    self._win:_attachTip(self, self._tipTarget or self._ui)
    return true
end
function Node.GetTooltip(self: Obj): string
    return self._tip
end
function Node.SetOrder(self: Obj, order: number)
    if not U.finite(order) then
        return U.bad(self, "SetOrder", "finite number")
    end
    self._order = order
    self:_invalidate()
    return true
end
function Node.GetOrder(self: Obj): number
    return self._order
end
function Node.GetInstance(self: Obj): GuiObject
    return self._ui
end
function Node.IsDestroyed(self: Obj): boolean
    return self._dead == true
end
function Node.Destroy(self: Obj)
    if self._dead then
        return
    end
    local w = self._win
    self._dead = true
    self:_release()
    if self._flag and w._flags[self._flag] == self then
        w._flags[self._flag] = nil
    end
    if self._host and self._host._items then
        U.remove(self._host._items, self)
    end
    if self._header and self._card and self._card._toggle == self then
        self._card._toggle = nil
    end
    w._nodes[self] = nil
    self._scope:Destroy()
    self:_invalidate()
    table.clear(self)
    self._dead = true
end

function Value._init(self: Obj, cfg: Obj, validator: any, fallback: any)
    self._validate = validator
    self._signal = Signal.new()
    self._scope:Add(function()
        self._signal:Destroy()
    end)
    local ok, default = validator(self, cfg.Default)
    if not ok then
        if cfg.Default ~= nil then
            U.bad(self, "Default", "a valid value for " .. self._name)
        end
        default = fallback
    end
    self._value, self._default = U.copy(default), U.copy(default)
    if type(cfg.Callback) == "function" then
        self._signal:Connect(cfg.Callback)
    end
    local id = cfg.Flag
    if type(id) == "string" and id ~= "" then
        local flags = self._win._flags
        if flags[id] then
            warn("[NeonUI] Duplicate flag ignored: " .. id)
        else
            flags[id] = self
            self._flag = id
        end
    end
end
function Value._emit(self: Obj)
    if not self._dead then
        self._signal:Fire(U.copy(self._value), self)
    end
end
function Value._commit(self: Obj, v: any, silent: boolean?, animate: boolean?): (boolean, boolean)
    if U.eq(v, self._value) then
        return true, false
    end
    self._value = U.copy(v)
    self:_repaint(animate ~= false)
    if not silent then
        self:_emit()
    end
    return true, true
end
function Value.GetValue(self: Obj): any
    return U.copy(self._value)
end
function Value.SetValue(self: Obj, value: any, silent: boolean?)
    local ok, v = self._validate(self, value)
    if not ok then
        return U.bad(self, "SetValue", "a valid value for " .. self._name)
    end
    return self:_commit(v, silent)
end
function Value.SetDefault(self: Obj, value: any)
    local ok, v = self._validate(self, value)
    if not ok then
        return U.bad(self, "SetDefault", "a valid value for " .. self._name)
    end
    self._default = U.copy(v)
    return true
end
function Value.GetDefault(self: Obj): any
    return U.copy(self._default)
end
function Value.Reset(self: Obj, silent: boolean?)
    return self:SetValue(self._default, silent)
end
function Value.OnChanged(self: Obj, fn: any): Obj?
    return self._signal:Connect(fn)
end

local function accent(self: Obj, bright: boolean?): Color3
    local t = self._win._theme
    local card = self._card
    local state = card and card._state
    if state == "Warning" then
        return t.Warning
    end
    if state == "Error" then
        return t.Error
    end
    if state == "Success" then
        return t.Success
    end
    return if bright then t.AccentBright else t.Accent
end
local function formRow(class: Obj, host: Obj, raw: unknown, title: boolean?): (Obj, Obj)
    local cfg = U.opt(raw)
    local w = host._win
    local root = G.frame(host._body, "Field")
    local self = initNode(class, w, host, cfg, root)
    self._sub = host._sub
    if title then
        self._nameLabel = G.text(root, "Label", self._name, w._theme.Typography.Control, w._theme.TextPrimary)
    end
    self._help = G.text(root, "Helper", self._desc, w._theme.Typography.Small, w._theme.TextMuted, {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    self._baseH = 30
    return self, cfg
end
local function addNode(host: Obj, self: Obj): Obj
    table.insert(host._items, self)
    self._win._nodes[self] = true
    self._ui.Visible = self._vis
    self:_repaint(false)
    self:SetTooltip(self._tip)
    self:_invalidate()
    return self
end
local function minHit(w: Obj, desktop: number): number
    return if w._touch then math.max(44, desktop) else desktop
end
local function helper(self: Obj, width: number, base: number): number
    if self._desc == "" or self._noHelp then
        self._help.Visible = false
        return base
    end
    local font = self._win._theme.Typography.Small
    local h = math.clamp(U.wh(self._desc, font, width).Y + 1, font + 1, (font + 3) * 3)
    self._help.Visible = true
    G.rect(self._help, 0, base + 1, width, h)
    return base + h + 2
end
function Node._measure(self: Obj, width: number): number
    local base = minHit(self._win, if self._win._touch then self._touchH or self._baseH else self._baseH)
    if self._arrange then
        self:_arrange(width, base)
    end
    return if self._help then helper(self, width, base) else base
end

local Switch = {}
function Switch.new(parent: GuiObject, w: Obj, checkbox: boolean): Obj
    local t = w._theme
    local size = if checkbox then 13 else 25
    local h = if checkbox then 13 else 14
    local root = G.surface(
        parent,
        if checkbox then "Box" else "Track",
        t.Track,
        0.06,
        if checkbox then t.Radius.Check else 10,
        3
    )
    root.Size = Offset(size, h)
    local thumb: Frame? = nil
    local check: Obj? = nil
    if checkbox then
        check = Icon.new(root, "check", 10, WHITE, 2)
        Icon.at(check, 6.5, 6.5)
    else
        thumb = G.surface(root, "Thumb", t.TextSecondary, 0, 8, 3)
        thumb.Size = Offset(9, 9)
        thumb.Position = Offset(2.5, 2.5)
    end
    local halo = nil
    if thumb then
        halo = G.surface(root, "IndicatorBloom", t.AccentBright, 1, 9, 2)
        halo.Size = Offset(15, 14)
        halo.Position = Offset(10.4, 0)
    end
    return { root = root, thumb = thumb, check = check, halo = halo, w = size, h = h }
end
function Switch.render(self: Obj, v: Obj, on: boolean, animate: boolean?)
    local w, t = self._win, self._win._theme
    local enabled = self:_enabled()
    local color = if on then accent(self, true) else t.Track
    local goals = { BackgroundColor3 = color, BackgroundTransparency = if enabled then 0.04 else 0.54 }
    if animate then
        Motion.to(w, self._scope, v.root, v.root, "Fast", goals)
    else
        self._scope:Set(v.root, nil)
        for k, g in pairs(goals) do
            v.root[k] = g
        end
    end
    if v.check then
        Icon.color(v.check, if color.R + color.G + color.B > 2.47 then BLACK else WHITE)
        v.check.root.Visible = on
    else
        v.halo.BackgroundColor3 = color
        v.halo.BackgroundTransparency = if on and enabled then 0.73 else 1
        local g = {
            Position = Offset(if on then 13.5 else 2.5, 2.5),
            BackgroundColor3 = if on then WHITE else t.TextSecondary,
        }
        if animate then
            Motion.to(w, self._scope, v.thumb, v.thumb, "Fast", g)
        else
            self._scope:Set(v.thumb, nil)
            v.thumb.Position = g.Position
            v.thumb.BackgroundColor3 = g.BackgroundColor3
        end
    end
end

local Toggle = Class.make(Value)
function Toggle.Toggle(self: Obj, silent: boolean?)
    return self:SetValue(not self._value, silent)
end
function Toggle._arrange(self: Obj, width: number, height: number)
    G.rect(self._hit, 0, 0, width, height)
    if self._check then
        G.rect(self._nameLabel, 21, 0, width - 21, height)
        self._switch.root.Position = Offset(0, math.floor((height - 13) / 2))
    else
        G.rect(self._nameLabel, 0, 0, width - 34, height)
        self._switch.root.Position = Offset(width - 25, math.floor((height - 14) / 2))
    end
end
function Toggle._render(self: Obj, a: boolean?)
    Switch.render(self, self._switch, self._value, a)
    self._hit.Selectable = self:_enabled()
end
local function boolControl(host: Obj, raw: unknown, checkbox: boolean): Obj
    local self, cfg = formRow(Toggle, host, raw, true)
    local w = self._win
    self._baseH = 23
    self._check = checkbox
    self._hit = G.button(self._ui, "Toggle")
    self._switch = Switch.new(self._hit, w, checkbox)
    self._tipTarget = self._hit
    Value._init(self, cfg, U.bool, false)
    w._router:Action(self._scope, self._hit, function()
        self:Toggle()
    end, function()
        return self:_interactive()
    end)
    return addNode(host, self)
end
Factories.Toggle = function(host, raw)
    return boolControl(host, raw, false)
end
Factories.Checkbox = function(host, raw)
    return boolControl(host, raw, true)
end

local Numeric = {}
function Numeric.setup(self: Obj, cfg: Obj)
    local lo = if U.finite(cfg.Min) then cfg.Min else 0
    local hi = if U.finite(cfg.Max) then cfg.Max else 100
    if lo > hi then
        lo, hi = hi, lo
    end
    if not U.finite(hi - lo) then
        lo, hi = 0, 100
    end
    self._min, self._max = lo, hi
    self._decimals = if U.finite(cfg.Decimals) then math.clamp(math.floor(cfg.Decimals), 0, 8) else nil
    self._step = if U.finite(cfg.Increment) and cfg.Increment > 0
        then cfg.Increment
        else (if self._decimals then 10 ^ -self._decimals else 1)
    self._prefix, self._suffix = U.str(cfg.Prefix), U.str(cfg.Suffix)
end
function Numeric.decimals(self: Obj): number
    if self._decimals then
        return self._decimals
    end
    local n = self._step
    for i = 0, 8 do
        if math.abs(n - math.round(n)) < 1e-6 then
            return i
        end
        n *= 10
    end
    return 8
end
function Numeric.snap(self: Obj, n: number): number
    local lo, hi = self._min, self._max
    if n <= lo then
        return lo
    end
    if n >= hi then
        return hi
    end
    local steps = (n - lo) / self._step
    if U.finite(steps) then
        n = lo + math.round(steps) * self._step
    end
    if self._decimals then
        local k = 10 ^ self._decimals
        if U.finite(n * k) then
            n = math.round(n * k) / k
        end
    end
    return math.clamp(n, lo, hi)
end
function Numeric.scalar(self: Obj, v: unknown): (boolean, number?)
    if not U.finite(v) then
        return false, nil
    end
    return true, Numeric.snap(self, v :: number)
end
function Numeric.range(self: Obj, v: unknown): (boolean, { number }?)
    if type(v) ~= "table" then
        return false, nil
    end
    local low, high = v[1] or v.Min or v.Low, v[2] or v.Max or v.High
    if not U.finite(low) or not U.finite(high) then
        return false, nil
    end
    low, high = Numeric.snap(self, low), Numeric.snap(self, high)
    if low > high then
        low, high = high, low
    end
    return true, { low, high }
end
function Numeric.print(self: Obj, v: number): string
    return self._prefix .. string.format("%." .. tostring(Numeric.decimals(self)) .. "f", v) .. self._suffix
end
function Numeric.ratio(self: Obj, v: number): number
    local span = self._max - self._min
    return if span > 0 then math.clamp((v - self._min) / span, 0, 1) else 0
end
function Numeric.reconcile(self: Obj)
    local _, d = self._validate(self, self._default)
    local _, v = self._validate(self, self._value)
    self._default = d
    local ret, changed = self:_commit(v, false, false)
    if not changed and not self._dead then
        self:_repaint(false)
    end
    return ret
end
function Numeric.SetRange(self: Obj, lo: number, hi: number)
    if not U.finite(lo) or not U.finite(hi) or lo > hi or not U.finite(hi - lo) then
        return U.bad(self, "SetRange", "finite min <= max")
    end
    self._min, self._max = lo, hi
    return Numeric.reconcile(self)
end
function Numeric.SetMin(self: Obj, lo: number)
    return self:SetRange(lo, self._max)
end
function Numeric.SetMax(self: Obj, hi: number)
    return self:SetRange(self._min, hi)
end
function Numeric.GetRange(self: Obj): (number, number)
    return self._min, self._max
end
function Numeric.SetIncrement(self: Obj, step: number)
    if not U.finite(step) or step <= 0 then
        return U.bad(self, "SetIncrement", "positive finite number")
    end
    self._step = step
    return Numeric.reconcile(self)
end
function Numeric.GetIncrement(self: Obj): number
    return self._step
end
function Numeric.SetDecimals(self: Obj, n: number?)
    if n ~= nil and (not U.finite(n) or n < 0 or n > 8 or n % 1 ~= 0) then
        return U.bad(self, "SetDecimals", "integer 0..8 or nil")
    end
    self._decimals = n
    return Numeric.reconcile(self)
end
function Numeric.SetPrefix(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetPrefix", "string")
    end
    self._prefix = s
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Numeric.SetSuffix(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetSuffix", "string")
    end
    self._suffix = s
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Numeric.methods(proto: Obj)
    for k, v in pairs(Numeric) do
        if k:match("^%u") then
            proto[k] = v
        end
    end
end

local Slider = Class.make(Value)
Numeric.methods(Slider)
function Slider.OnDragStarted(self: Obj, fn: any)
    return self._began:Connect(fn)
end
function Slider.OnDragEnded(self: Obj, fn: any)
    return self._ended:Connect(fn)
end
function Slider._arrange(self: Obj, width: number, height: number)
    local labelWidth = math.clamp(U.wh(self._number.Text, self._number.TextSize).X + 4, 24, math.max(24, width * 0.55))
    G.rect(self._nameLabel, 0, 0, width - labelWidth - 4, 16)
    G.rect(self._number, width - labelWidth, 0, labelWidth, 16)
    G.rect(self._track, 3, if self._win._touch then 29 else 23, width - 6, 4)
    G.rect(self._hit, 0, 0, width, height)
end
function Slider._render(self: Obj, animate: boolean?)
    local t = self._win._theme
    local lo, hi = 0, self._value
    if self._range then
        lo, hi = self._value[1], self._value[2]
    end
    self._number.Text = if self._range
        then Numeric.print(self, lo) .. " – " .. Numeric.print(self, hi)
        else Numeric.print(self, hi)
    self._number.TextColor3 = if self:_enabled() then t.TextSecondary else t.TextDisabled
    if self._width then
        self:_arrange(self._width, minHit(self._win, self._baseH))
    end
    local x = if self._range then Numeric.ratio(self, lo) else 0
    local y = Numeric.ratio(self, hi)
    local c = accent(self, true)
    self._bar.BackgroundColor3 = c
    self._bar.BackgroundTransparency = if self:_enabled() then 0 else 0.55
    self._hit.Selectable = self:_enabled()
    local goals = {
        { self._bar, { Position = UDim2.new(x, 0, 0, 0), Size = UDim2.new(y - x, 0, 1, 0) } },
        { self._thumb, { Position = UDim2.fromScale(y, 0.5) } },
    }
    if self._low then
        table.insert(goals, { self._low, { Position = UDim2.fromScale(x, 0.5) } })
    end
    for _, g in ipairs(goals) do
        if animate and not self._dragging then
            Motion.to(self._win, self._scope, g[1], g[1], "Fast", g[2])
        else
            self._scope:Set(g[1], nil)
            for k, v in pairs(g[2]) do
                g[1][k] = v
            end
        end
    end
end
function Slider._measure(self: Obj, width: number): number
    self._width = width
    return Node._measure(self, width)
end
function Slider._at(self: Obj, p: Vector2, choose: boolean?)
    local box = self._track
    local ratio = math.clamp((p.X - box.AbsolutePosition.X) / math.max(1, box.AbsoluteSize.X), 0, 1)
    local v = Numeric.snap(self, self._min + (self._max - self._min) * ratio)
    if self._range then
        local l, r = self._value[1], self._value[2]
        if choose then
            self._which = if l == r and v <= l then 1 elseif math.abs(v - l) < math.abs(v - r) then 1 else 2
        end
        v = if self._which == 1 then { math.min(v, r), r } else { l, math.max(v, l) }
    end
    self:_commit(v, false, false)
end
local function slider(host: Obj, raw: unknown, range: boolean): Obj
    local self, cfg = formRow(Slider, host, raw, true)
    local w, t = self._win, self._win._theme
    self._baseH, self._range = 32, range
    Numeric.setup(self, cfg)
    self._track = G.surface(self._ui, "Track", t.Track, 0.02, 4)
    self._bar = G.surface(self._track, "Fill", t.AccentBright, 0, 4)
    self._number = G.text(self._ui, "Readout", "", t.Typography.Small, t.TextSecondary, { TextXAlignment = Right })
    local function thumb(name)
        return G.surface(self._track, name, t.TextPrimary, 0, 6, 3)
    end
    self._thumb = thumb("Thumb")
    self._thumb.Size = Offset(7, 7)
    self._thumb.AnchorPoint = V2(0.5, 0.5)
    if range then
        self._low = thumb("LowerThumb")
        self._low.Size = Offset(7, 7)
        self._low.AnchorPoint = V2(0.5, 0.5)
    end
    self._hit = G.button(self._ui, "SliderHit", 5)
    self._tipTarget = self._hit
    self._began, self._ended = Signal.new(), Signal.new()
    self._scope:Add(function()
        self._began:Destroy()
        self._ended:Destroy()
    end)
    Value._init(
        self,
        cfg,
        if range then Numeric.range else Numeric.scalar,
        if range then { self._min, self._max } else self._min
    )
    w._router:Register(self._scope, self._hit, function() end, function()
        return self:_interactive()
    end)
    w._router.targets[self._hit].arrow = function(delta)
        if self._range then
            self:SetValue({ self._value[1], math.max(self._value[1], self._value[2] + delta * self._step) })
        else
            self:SetValue(self._value + delta * self._step)
        end
    end
    self._scope:Connect(self._hit.InputBegan, function(input)
        if not self:_interactive() or w._popup.opened or w._dialog or not Router.pointer(input) then
            return
        end
        w._router:Start(self, input, {
            threshold = 6,
            axis = "x",
            scroll = self._sub._scroll,
            begin = function(p)
                self._dragging = true
                self._began:Fire(self:GetValue(), self)
                if not self._dead and self._dragging then
                    self:_at(p, true)
                end
            end,
            move = function(p)
                self:_at(p)
            end,
            tap = function(p)
                self._began:Fire(self:GetValue(), self)
                if self._dead then
                    return
                end
                self:_at(p, true)
                if not self._dead then
                    self._ended:Fire(self:GetValue(), false, self)
                end
            end,
            finish = function(canceled)
                self._dragging = false
                if not self._dead then
                    self._ended:Fire(self:GetValue(), canceled, self)
                end
            end,
        })
    end)
    return addNode(host, self)
end
Factories.Slider = function(h, c)
    return slider(h, c, false)
end
Factories.RangeSlider = function(h, c)
    return slider(h, c, true)
end

local Choices = {}
function Choices.normalize(input: unknown): (boolean, { Obj }?, Obj?)
    if not U.array(input) then
        return false, nil, nil
    end
    local list, map = {}, {}
    for _, item in ipairs(input :: { any }) do
        local data = U.opt(item)
        local value = item
        if type(item) == "table" then
            value = data.Value
        end
        if not U.scalar(value) then
            return false, nil, nil
        end
        if map[value] == nil then
            local entry: Obj = {
                value = value,
                name = U.str(data.Name, if typeof(value) == "EnumItem" then value.Name else tostring(value)),
                icon = U.str(data.Icon),
                disabled = data.Disabled == true,
            }
            table.insert(list, entry)
            map[value] = entry
        end
    end
    return true, list, map
end
function Choices.list(self: Obj): { any }
    local out = {}
    for i, item in ipairs(self._values) do
        out[i] = item.value
    end
    return out
end
function Choices.raw(self: Obj): { Obj }
    local out = {}
    for i, item in ipairs(self._values) do
        out[i] = { Name = item.name, Icon = item.icon, Value = item.value, Disabled = item.disabled }
    end
    return out
end
function Choices.first(self: Obj): any
    for _, item in ipairs(self._values) do
        if not item.disabled then
            return item.value
        end
    end
    return nil
end
function Choices.one(self: Obj, v: any): (boolean, any)
    if v == nil then
        return self._nullable or Choices.first(self) == nil, nil
    end
    if not U.scalar(v) then
        return false, nil
    end
    local entry = self._map[v]
    return entry ~= nil and not entry.disabled, v
end
function Choices.count(self: Obj): number
    local n = 0
    for _, item in ipairs(self._values) do
        if not item.disabled then
            n += 1
        end
    end
    return n
end
function Choices.bounds(self: Obj): (number, number)
    local max = math.min(self._maxSelect, Choices.count(self))
    return math.min(self._minSelect, max), max
end
function Choices.many(self: Obj, list: any): (boolean, { any }?)
    if not U.array(list) then
        return false, nil
    end
    local out, seen = {}, {}
    for _, v in ipairs(list) do
        if not Choices.one(self, v) then
            return false, nil
        end
        if not seen[v] then
            table.insert(out, v)
            seen[v] = true
        end
    end
    local lo, hi = Choices.bounds(self)
    if #out < lo or #out > hi then
        return false, nil
    end
    return true, out
end
function Choices.retain(self: Obj, old: any): any
    if not self._multi then
        if old ~= nil and Choices.one(self, old) then
            return old
        end
        if self._nullable then
            return nil
        end
        return Choices.first(self)
    end
    local out = {}
    local lo, hi = Choices.bounds(self)
    for _, value in ipairs(old or {}) do
        if #out >= hi then
            break
        end
        if Choices.one(self, value) and not U.has(out, value) then
            table.insert(out, value)
        end
    end
    if #out < lo then
        for _, item in ipairs(self._values) do
            if not item.disabled and not U.has(out, item.value) then
                table.insert(out, item.value)
            end
            if #out >= lo then
                break
            end
        end
    end
    return out
end
function Choices.set(self: Obj, input: unknown, preserve: boolean?)
    local ok, list, map = Choices.normalize(input)
    if not ok then
        return U.bad(self, "SetValues", "array of values or option records")
    end
    self._values, self._map = list, map
    local previous = self._value
    local desired = nil
    if preserve ~= false then
        desired = previous
    end
    local new = Choices.retain(self, desired)
    self._default = Choices.retain(self, self._default)
    self._value = U.copy(new)
    if self._rebuildOptions then
        self:_rebuildOptions()
    end
    self:_repaint(false)
    self:_invalidate()
    if not U.eq(previous, new) then
        self:_emit()
    end
    return true
end
function Choices.text(self: Obj): string
    local val = self._value
    if self._multi then
        if #val == 0 then
            return self._placeholder
        end
        local names = {}
        for _, v in ipairs(val) do
            local item = self._map[v]
            if item then
                table.insert(names, item.name)
            end
        end
        return table.concat(names, ", ")
    end
    local entry = if val ~= nil then self._map[val] else nil
    return if entry then entry.name else self._placeholder
end

local Dropdown = Class.make(Value)
local Multi = Class.make(Dropdown)
function Dropdown.GetValues(self: Obj): { any }
    return Choices.list(self)
end
function Dropdown.SetValues(self: Obj, values: { Option }, preserve: boolean?)
    return Choices.set(self, values, preserve)
end
function Dropdown.AddValue(self: Obj, value: Option)
    if value == nil then
        return U.bad(self, "AddValue", "option value or record")
    end
    local raw = Choices.raw(self)
    table.insert(raw, value)
    return self:SetValues(raw)
end
function Dropdown.RemoveValue(self: Obj, value: OptionValue)
    local raw = Choices.raw(self)
    for i, entry in ipairs(raw) do
        if entry.Value == value then
            table.remove(raw, i)
            return self:SetValues(raw)
        end
    end
    return false, "option not found"
end
function Dropdown.ClearValues(self: Obj)
    return self:SetValues({})
end
function Dropdown.SetSearchable(self: Obj, on: boolean)
    if type(on) ~= "boolean" then
        return U.bad(self, "SetSearchable", "boolean")
    end
    if self._searchable ~= on then
        self._searchable = on
        if self:IsOpen() then
            self:Close()
            self:Open()
        end
    end
    return true
end
function Dropdown.SetPlaceholder(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetPlaceholder", "string")
    end
    self._placeholder = s
    self:_repaint(false)
    return true
end
function Dropdown._arrange(self: Obj, width: number, height: number)
    G.rect(self._nameLabel, 0, 0, width, 15)
    local field = if self._win._touch then 44 else 19
    G.rect(self._button, 0, height - field, width, field)
    G.rect(self._surface, 0, if self._win._touch then 7 else 0, width, if self._win._touch then 30 else field)
    G.rect(self._current, 6, 0, width - 25, field)
    Icon.at(self._arrow, width - 10, field / 2)
end
function Dropdown._render(self: Obj)
    self._current.Text = Choices.text(self)
    local t = self._win._theme
    local empty = if self._multi then #self._value == 0 else self._value == nil
    self._current.TextColor3 = if not self:_enabled()
        then t.TextDisabled
        elseif empty then t.TextMuted
        else t.TextPrimary
    self._button.Selectable = self:_enabled()
    local open = self:IsOpen()
    self._arrow =
        Icon.swap(self._arrow, if open then "up" else "chevron", if open then accent(self) else t.TextSecondary)
    self._focus.Color = accent(self)
    self._focus.Transparency = if open then 0.56 else 1
    if self._panel then
        self:_paintList()
    end
end
function Dropdown.IsOpen(self: Obj): boolean
    return self._win._popup:Is(self)
end
function Dropdown.Close(self: Obj)
    return self._win._popup:Close(self)
end
function Dropdown.Toggle(self: Obj)
    if self:IsOpen() then
        return self:Close()
    end
    return self:Open()
end
function Dropdown._picked(self: Obj, item: Obj)
    if item.disabled then
        return
    end
    if self._multi then
        self:ToggleValue(item.value)
    else
        self:Close()
        self:SetValue(item.value)
    end
end
function Dropdown._paintList(self: Obj)
    local p = self._panel
    if not p or p.scope.dead then
        return
    end
    local w, t = self._win, self._win._theme
    local tone = t.Accent
    local height = p.list.AbsoluteSize.Y
    if height <= 0 then
        height = math.min(p.height, 220) - p.top - 5
    end
    local scrollOffset = p.list.CanvasPosition.Y
    local first = math.floor(scrollOffset / p.rowHeight) + 1
    local needed = math.ceil(math.max(1, height) / p.rowHeight) + 2
    local last = math.min(#p.filtered, first + needed - 1)
    p.list.ScrollBarImageColor3 = tone
    for i = 1, math.min(needed, #p.filtered) do
        if not p.rows[i] then
            local b = G.button(p.list, "Option", 2)
            local surface = G.surface(b, "Selected", t.Accent, 0.94, t.Radius.Field)
            G.fill(surface, 1, 1, -2, -2)
            local marker = G.surface(b, "SelectionMark", t.Accent, 0, 3, 2)
            marker.Size = Offset(4, 4)
            local glyph = Icon.new(b, "dot", 10, t.Accent, 2)
            local label = G.text(b, "OptionName", "", t.Typography.Body, t.TextPrimary, { ZIndex = 3 })
            local row: Obj = { b = b, label = label, glyph = glyph, marker = marker, selected = surface }
            p.rows[i] = row
            p.scope:Connect(b.MouseEnter, function()
                if row.item and not row.item.disabled then
                    row.hot = true
                    self:_paintList()
                end
            end)
            p.scope:Connect(b.MouseLeave, function()
                row.hot = false
                self:_paintList()
            end)
            w._router:Action(p.scope, b, function()
                if row.item and self:IsOpen() then
                    self:_picked(row.item)
                end
            end, function()
                return row.item ~= nil and not row.item.disabled and self:_interactive()
            end)
        end
    end
    for i, row in ipairs(p.rows) do
        local entry = if first + i - 1 <= last then p.filtered[first + i - 1] else nil
        if row.item ~= entry then
            row.hot = false
        end
        row.item = entry
        row.b.Visible = entry ~= nil
        if entry then
            local selected = if self._multi then self:IsSelected(entry.value) else self._value == entry.value
            row.b.Selectable = not entry.disabled
            row.b.Position = Offset(0, (first + i - 2) * p.rowHeight)
            row.b.Size = UDim2.new(1, -5, 0, p.rowHeight)
            G.fill(row.label, if entry.icon == "" then 16 else 28, 0, if entry.icon == "" then -21 else -33, 0)
            row.label.Text = entry.name
            row.label.TextColor3 = if entry.disabled then t.TextDisabled else t.TextPrimary
            row.marker.Visible = selected
            row.marker.Position = Offset(6, math.floor(p.rowHeight / 2) - 2)
            row.marker.BackgroundColor3 = tone
            row.glyph.root.Visible = entry.icon ~= ""
            if entry.icon ~= "" then
                row.glyph = Icon.swap(row.glyph, entry.icon, tone)
                Icon.at(row.glyph, 18, p.rowHeight / 2)
            end
            row.selected.BackgroundColor3 = tone
            row.selected.Visible = selected or row.hot == true
            row.selected.BackgroundTransparency = if row.hot then 0.89 else 0.94
        end
    end
    p.empty.Visible = #p.filtered == 0
end
function Dropdown._rebuildOptions(self: Obj)
    local p = self._panel
    if not p then
        return
    end
    local words = U.words(U.normalize(if p.query then p.query.Text else ""))
    local list = {}
    for _, item in ipairs(self._values) do
        if U.match(U.normalize(item.name), words) then
            table.insert(list, item)
        end
    end
    p.filtered = list
    p.height = p.top + math.min(math.max(#list, 1), if self._win._touch then 6 else 8) * p.rowHeight + 5
    p.list.CanvasSize = Offset(0, #list * p.rowHeight)
    p.list.CanvasPosition = V2(0, 0)
    self._win._popup:Refresh()
    self:_paintList()
end
function Dropdown.Open(self: Obj): boolean
    if self:IsOpen() then
        return true
    end
    if not self:_interactive() then
        return false
    end
    local w, t = self._win, self._win._theme
    local width = math.max(if w._touch then 180 else 132, self._button.AbsoluteSize.X)
    local rows = if w._touch then 44 else 22
    local p = w._popup:Open(self, self._button, width, 180, {
        Close = function()
            self._panel = nil
            if not self._dead then
                self:_repaint(false)
            end
        end,
    })
    if not p then
        return false
    end
    self._panel = p
    p.top = if self._searchable then (if w._touch then 42 else 34) else 5
    p.rowHeight = rows
    p.rows = {}
    p.filtered = {}
    p.list = G.scroll(p.body, "Options")
    G.fill(p.list, 4, p.top, -7, -p.top - 5)
    p.empty =
        G.text(p.body, "Empty", "No matching options", t.Typography.Body, t.TextMuted, { TextXAlignment = Center })
    p.empty.Position = Offset(5, p.top)
    p.empty.Size = UDim2.new(1, -10, 0, rows)
    if self._searchable then
        local q = G.new("TextBox", p.body, {
            Name = "SearchOptions",
            Text = "",
            PlaceholderText = "Filter options…",
            ClearTextOnFocus = false,
            FontFace = FONT,
            TextSize = t.Typography.Body,
            TextColor3 = t.TextPrimary,
            PlaceholderColor3 = t.TextMuted,
            Selectable = true,
            BackgroundColor3 = t.Recess,
            BackgroundTransparency = 0,
            TextXAlignment = Left,
            Position = Offset(6, 5),
            Size = UDim2.new(1, -12, 0, p.top - 10),
            TextTruncate = Enum.TextTruncate.AtEnd,
        })
        G.round(q, t.Radius.Field)
        G.new("UIPadding", q, { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 5) })
        p.query = q
        w._router:Register(p.scope, q, function()
            q:CaptureFocus()
        end, nil)
        p.scope:Connect(q:GetPropertyChangedSignal("Text"), function()
            self:_rebuildOptions()
        end)
    end
    p.scope:Connect(p.list:GetPropertyChangedSignal("CanvasPosition"), function()
        self:_paintList()
    end)
    p.scope:Connect(p.list:GetPropertyChangedSignal("AbsoluteSize"), function()
        self:_paintList()
    end)
    self:_rebuildOptions()
    self:_repaint(false)
    return true
end
function Multi.IsSelected(self: Obj, value: OptionValue): boolean
    return U.has(self._value, value)
end
function Multi.Select(self: Obj, value: OptionValue, silent: boolean?)
    if value == nil then
        return U.bad(self, "Select", "option value")
    end
    if self:IsSelected(value) then
        return true
    end
    local list = self:GetValue()
    table.insert(list, value)
    return self:SetValue(list, silent)
end
function Multi.Deselect(self: Obj, value: OptionValue, silent: boolean?)
    if not self:IsSelected(value) then
        return true
    end
    local list = self:GetValue()
    U.remove(list, value)
    return self:SetValue(list, silent)
end
function Multi.ToggleValue(self: Obj, value: OptionValue, silent: boolean?)
    if self:IsSelected(value) then
        return self:Deselect(value, silent)
    end
    return self:Select(value, silent)
end
function Multi.SelectAll(self: Obj, silent: boolean?)
    local _, hi = Choices.bounds(self)
    local list = {}
    for _, item in ipairs(self._values) do
        if #list >= hi then
            break
        end
        if not item.disabled then
            table.insert(list, item.value)
        end
    end
    return self:SetValue(list, silent)
end
function Multi.ClearSelection(self: Obj, silent: boolean?)
    return self:SetValue({}, silent)
end
function Multi.SetMaximum(self: Obj, n: number?)
    if n == nil then
        n = math.huge
    end
    if (n ~= math.huge and (not U.finite(n) or n % 1 ~= 0)) or n < self._minSelect then
        return U.bad(self, "SetMaximum", "integer >= minimum or nil")
    end
    self._maxSelect = n
    self._default = Choices.retain(self, self._default)
    return self:_commit(Choices.retain(self, self._value))
end
function Multi.SetMinimum(self: Obj, n: number)
    if not U.finite(n) or n % 1 ~= 0 or n < 0 or n > self._maxSelect then
        return U.bad(self, "SetMinimum", "integer in 0..maximum")
    end
    self._minSelect = n
    self._default = Choices.retain(self, self._default)
    return self:_commit(Choices.retain(self, self._value))
end
local function dropdown(h: Obj, raw: unknown, multi: boolean): Obj
    local self, cfg = formRow(if multi then Multi else Dropdown, h, raw, true)
    local w, t = self._win, self._win._theme
    self._baseH = 35
    self._touchH = 60
    self._multi = multi
    self._nullable = cfg.AllowNone == true
    self._maxSelect = if U.finite(cfg.Maximum) then math.max(0, math.floor(cfg.Maximum)) else math.huge
    self._minSelect = if U.finite(cfg.Minimum) then math.clamp(math.floor(cfg.Minimum), 0, self._maxSelect) else 0
    local _, list, map = Choices.normalize(cfg.Values or {})
    self._values, self._map = list or {}, map or {}
    self._placeholder = U.str(cfg.Placeholder, if multi then "Select options…" else "Select…")
    self._searchable = cfg.Searchable == true
    self._button = G.button(self._ui, "SelectField")
    self._surface = G.surface(self._button, "FieldWell", t.Recess, 0.24, t.Radius.Field)
    self._current = G.text(self._button, "Selection", "", t.Typography.Body, t.TextPrimary, { ZIndex = 2 })
    self._arrow = Icon.new(self._button, "chevron", 9, t.TextMuted, 3)
    self._focus = G.stroke(self._surface, t.Accent, 1)
    self._tipTarget = self._button
    local fallback = Choices.retain(self, nil)
    if cfg.Default == nil and fallback ~= nil then
        cfg = table.clone(cfg)
        cfg.Default = fallback
    end
    Value._init(self, cfg, if multi then Choices.many else Choices.one, fallback)
    w._router:Action(self._scope, self._button, function()
        self:Toggle()
    end, function()
        return self:_interactive()
    end)
    return addNode(h, self)
end
Factories.Dropdown = function(h, c)
    return dropdown(h, c, false)
end
Factories.MultiDropdown = function(h, c)
    return dropdown(h, c, true)
end

local Segment = Class.make(Value)
function Segment.SetValues(self: Obj, values: { Option }, preserve: boolean?)
    return Choices.set(self, values, preserve)
end
function Segment.GetValues(self: Obj): { any }
    return Choices.list(self)
end
function Segment._rebuildOptions(self: Obj)
    self._scope:Set("segments", nil)
    local bag = Scope.new()
    self._scope:Set("segments", function()
        bag:Destroy()
    end)
    self._buttons = {}
    for i, item in ipairs(self._values) do
        local b = G.button(self._well, "Choice", 3)
        bag:Add(function()
            b:Destroy()
        end)
        local l = G.text(
            b,
            "Name",
            item.name,
            self._win._theme.Typography.Small,
            self._win._theme.TextMuted,
            { TextXAlignment = Center }
        )
        l.Size = Scale(1, 1)
        local part: Obj = { button = b, label = l, item = item }
        self._buttons[i] = part
        self._win._router:Action(bag, b, function()
            self:SetValue(item.value)
        end, function()
            return self:_interactive() and not item.disabled
        end)
    end
    if self._width then
        self:_arrange(self._width, minHit(self._win, self._baseH))
    end
end
function Segment._arrange(self: Obj, width: number, height: number)
    self._width = width
    local top = if self._name ~= "" then 15 else 0
    local textHeight = if self._win._touch then 27 else 19
    local natural = 0
    for _, b in ipairs(self._buttons) do
        natural += math.max(if self._win._touch then 44 else 35, U.wh(b.item.name, b.label.TextSize).X + 14)
    end
    local strip = math.min(width, math.max(1, natural))
    self._nameLabel.Visible = top > 0
    G.rect(self._nameLabel, 0, 0, width, 15)
    G.rect(self._well, 0, top, strip, height - top)
    local h = height - top
    G.rect(self._wellSkin, 0, (h - textHeight) / 2, strip, textHeight)
    local cell = strip / math.max(1, #self._buttons)
    for i, b in ipairs(self._buttons) do
        G.rect(b.button, (i - 1) * cell, 0, cell, h)
    end
    self._pillHeight = textHeight - 4
    self:_render(false)
end
function Segment._render(self: Obj, a: boolean?)
    local found = nil
    local t = self._win._theme
    local c = if self._card and (self._card._state == "Warning" or self._card._state == "Error")
        then accent(self):Lerp(BLACK, 0.26)
        else t.AccentMuted
    for _, b in ipairs(self._buttons) do
        local selected = b.item.value == self._value
        b.button.Selectable = self:_enabled() and not b.item.disabled
        b.label.TextColor3 = if not b.button.Selectable
            then t.TextDisabled
            elseif selected then U.paint(c)
            else t.TextSecondary
        if selected then
            found = b
        end
    end
    self._pill.Visible = found ~= nil and self._pillHeight ~= nil
    self._pill.BackgroundColor3 = c
    if found and self._pillHeight then
        local b = found.button
        local props = {
            Position = Offset(b.Position.X.Offset + 2, (b.Size.Y.Offset - self._pillHeight) / 2),
            Size = Offset(b.Size.X.Offset - 4, self._pillHeight),
        }
        if a then
            Motion.to(self._win, self._scope, "pill", self._pill, "Fast", props)
        else
            self._scope:Set("pill", nil)
            self._pill.Position = props.Position
            self._pill.Size = props.Size
        end
    end
end
Factories.SegmentedControl = function(h, raw)
    local self, cfg = formRow(Segment, h, raw, true)
    local w, t = self._win, self._win._theme
    self._baseH = if self._name ~= "" then 35 else 22
    local _, list, map = Choices.normalize(cfg.Values or {})
    self._values, self._map = list or {}, map or {}
    self._well = G.frame(self._ui, "Segmented")
    self._wellSkin = G.surface(self._well, "Well", t.Recess, 0.1, t.Radius.Field)
    self._pill = G.surface(self._well, "Selected", t.AccentMuted, 0, t.Radius.Field, 2)
    local fallback = Choices.first(self)
    if cfg.Default == nil then
        cfg = table.clone(cfg)
        cfg.Default = fallback
    end
    Value._init(self, cfg, Choices.one, fallback)
    self:_rebuildOptions()
    return addNode(h, self)
end

local Editor = Class.make(Value)
local Number = Class.make(Editor)
Numeric.methods(Number)

function Editor._validated(self: Obj, v: unknown): (boolean, string?)
    if type(v) ~= "string" then
        return false, nil
    end
    local s = U.cap(v, self._maxLen)
    if not self._validator then
        return true, s
    end
    local ok, pass, replacement = U.call(self._validator, s)
    if not ok or pass == false then
        return false, nil
    end
    if type(pass) == "string" then
        s = pass
    elseif type(replacement) == "string" then
        s = replacement
    end
    return true, U.cap(s, self._maxLen)
end
function Editor.SetValidation(self: Obj, fn: any)
    if fn ~= nil and type(fn) ~= "function" then
        return U.bad(self, "SetValidation", "function or nil")
    end
    local before = self._validator
    self._validator = fn
    local ok, v = self:_validated(self._value)
    local valid, d = self:_validated(self._default)
    if not ok or not valid then
        self._validator = before
        return false, "validation rejected the current value or default"
    end
    self._default = d
    return self:_commit(v)
end
function Editor.SetMaxLength(self: Obj, n: number)
    if not U.finite(n) or n < 0 or n % 1 ~= 0 then
        return U.bad(self, "SetMaxLength", "nonnegative integer")
    end
    local old = self._maxLen
    self._maxLen = math.min(n, 4096)
    local ok, v = self:_validated(self._value)
    local valid, d = self:_validated(self._default)
    if not ok or not valid then
        self._maxLen = old
        return false, "length conflicts with validation"
    end
    self._default = d
    return self:_commit(v)
end
function Editor.SetPlaceholder(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetPlaceholder", "string")
    end
    self._box.PlaceholderText = s
    return true
end
function Editor.SetReadOnly(self: Obj, on: boolean)
    if type(on) ~= "boolean" then
        return U.bad(self, "SetReadOnly", "boolean")
    end
    self._readOnly = on
    if on and self._box:IsFocused() then
        self._box:ReleaseFocus(false)
    end
    self:_repaint(false)
    return true
end
function Editor.Focus(self: Obj): boolean
    if not self:_interactive() or self._readOnly then
        return false
    end
    self._box:CaptureFocus()
    return true
end
function Editor.ReleaseFocus(self: Obj)
    self._box:ReleaseFocus(false)
    return true
end
function Editor.Clear(self: Obj, silent: boolean?)
    return self:SetValue("", silent)
end
function Editor.OnSubmitted(self: Obj, fn: any): Obj?
    return self._submitted:Connect(fn)
end
function Editor._write(self: Obj, value: string)
    if self._box.Text ~= value then
        self._box.Text = value
    end
end
function Editor._read(self: Obj): (boolean, any)
    if self._numberInput then
        return Numeric.scalar(self, tonumber(U.short(self._box.Text)))
    end
    return self:_validated(self._box.Text)
end
function Editor._display(self: Obj, value: any): string
    if self._numberInput then
        return if self._box:IsFocused()
            then string.format("%." .. tostring(Numeric.decimals(self)) .. "f", value)
            else Numeric.print(self, value)
    end
    return value
end
function Editor._render(self: Obj)
    local b, t = self._box, self._win._theme
    b.TextEditable = self:_enabled() and not self._readOnly
    b.Selectable = b.TextEditable
    b.TextColor3 = if self:_enabled() then t.TextPrimary else t.TextDisabled
    if not self._typing then
        self:_write(self:_display(self._value))
    end
    self._outline.Color = if self._invalid then t.Error else accent(self)
    self._outline.Transparency = if self._invalid or b:IsFocused() then 0.27 else 1
    if self._minus then
        self._minus.Selectable = b.TextEditable
        self._plus.Selectable = b.TextEditable
    end
end
function Editor._arrange(self: Obj, width: number, height: number)
    local top = if self._name ~= "" then 16 else 0
    local foot = if self._win._touch then 38 else 23
    local middle = height - foot
    G.rect(self._nameLabel, 0, 0, width, 16)
    self._nameLabel.Visible = top > 0
    local gap = if self._minus then (if self._win._touch then 44 else 23) else 0
    G.rect(self._box, gap, middle, width - gap * 2, foot)
    if self._minus then
        G.rect(self._minus, 0, middle, gap, foot)
        G.rect(self._plus, width - gap, middle, gap, foot)
        Icon.at(self._minusIcon, gap / 2, foot / 2)
        Icon.at(self._plusIcon, gap / 2, foot / 2)
    end
end
function Number.Increment(self: Obj, silent: boolean?)
    return self:SetValue(math.min(self._max, self._value + self._step), silent)
end
function Number.Decrement(self: Obj, silent: boolean?)
    return self:SetValue(math.max(self._min, self._value - self._step), silent)
end
function Number.Clear(self: Obj, silent: boolean?)
    return self:Reset(silent)
end
function Number.SetValidation(self: Obj, _fn: any)
    return U.bad(self, "SetValidation", "SetRange or SetIncrement for a NumberInput")
end
function Number.SetMaxLength(self: Obj, _n: number)
    return U.bad(self, "SetMaxLength", "SetRange for a NumberInput")
end
local function editor(host: Obj, raw: unknown, numeric: boolean): Obj
    local self, cfg = formRow(if numeric then Number else Editor, host, raw, true)
    local w, t = self._win, self._win._theme
    self._numberInput = numeric
    self._baseH = 41
    self._touchH = 57
    self._maxLen = if U.finite(cfg.MaxLength) then math.clamp(math.floor(cfg.MaxLength), 0, 4096) else 240
    self._validator = if type(cfg.Validation) == "function" then cfg.Validation else nil
    self._readOnly = cfg.ReadOnly == true
    self._live = not numeric and cfg.Live ~= false
    self._box = G.new("TextBox", self._ui, {
        Name = "Entry",
        Text = "",
        FontFace = FONT,
        TextSize = t.Typography.Body,
        TextColor3 = t.TextPrimary,
        PlaceholderText = U.str(cfg.Placeholder),
        PlaceholderColor3 = t.TextMuted,
        BackgroundColor3 = t.Recess,
        BackgroundTransparency = 0.13,
        TextXAlignment = Left,
        ClearTextOnFocus = false,
        MultiLine = false,
        ClipsDescendants = true,
        AutoLocalize = false,
    })
    G.round(self._box, t.Radius.Field)
    self._outline = G.stroke(self._box, t.Accent, 1)
    G.new("UIPadding", self._box, { PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) })
    self._tipTarget = self._box
    self._submitted = Signal.new()
    self._scope:Add(function()
        self._submitted:Destroy()
    end)
    if type(cfg.OnSubmitted) == "function" then
        self._submitted:Connect(cfg.OnSubmitted)
    end
    if numeric then
        Numeric.setup(self, cfg)
        Value._init(self, cfg, Numeric.scalar, Numeric.snap(self, 0))
        self._minus = G.button(self._ui, "Decrement")
        self._plus = G.button(self._ui, "Increment")
        self._minusIcon = Icon.new(self._minus, "minus", 11, t.TextSecondary)
        self._plusIcon = Icon.new(self._plus, "plus", 11, t.TextSecondary)
        w._router:Action(self._scope, self._minus, function()
            self:Decrement()
        end, function()
            return self:_interactive() and not self._readOnly
        end)
        w._router:Action(self._scope, self._plus, function()
            self:Increment()
        end, function()
            return self:_interactive() and not self._readOnly
        end)
    else
        Value._init(self, cfg, Editor._validated, "")
    end
    w._router:Register(self._scope, self._box, function()
        self:Focus()
    end, function()
        return self:_interactive() and not self._readOnly
    end)
    self._scope:Connect(self._box.Focused, function()
        if not self:_interactive() or self._readOnly then
            self._box:ReleaseFocus(false)
            return
        end
        self._invalid = false
        self:_repaint(false)
        w:_reveal(self._sub, self._ui)
    end)
    self._scope:Connect(self._box:GetPropertyChangedSignal("Text"), function()
        if self._dead or not self._box:IsFocused() or not self:_interactive() or self._readOnly then
            return
        end
        if not numeric and #self._box.Text > self._maxLen then
            self:_write(U.cap(self._box.Text, self._maxLen))
        end
        local ok, v = self:_read()
        self._typing = true
        self._invalid = not ok
        if ok and self._live then
            self:_commit(v, false, false)
        end
        self._typing = false
        if not self._dead then
            self._outline.Color = if self._invalid then t.Error else accent(self)
        end
    end)
    self._scope:Connect(self._box.FocusLost, function(submit)
        if self._dead then
            return
        end
        local ok, v = self:_read()
        self._invalid = false
        if ok and self:_interactive() and not self._readOnly then
            self:_commit(v, false, false)
            if submit and not self._dead then
                self._submitted:Fire(self:GetValue(), self)
            end
        end
        if not self._dead then
            self:_repaint(false)
        end
    end)
    return addNode(host, self)
end
Factories.Input = function(h, c)
    return editor(h, c, false)
end
Factories.NumberInput = function(h, c)
    return editor(h, c, true)
end

local Button = Class.make(Node)
Button.styles = { Default = true, Accent = true, Warning = true, Error = true, Outline = true }
function Button.SetText(self: Obj, s: string)
    return self:SetName(s)
end
function Button.GetText(self: Obj): string
    return self._name
end
function Button.SetIcon(self: Obj, s: string?)
    if s ~= nil and type(s) ~= "string" then
        return U.bad(self, "SetIcon", "string or nil")
    end
    self._icon = s or ""
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Button.SetStyle(self: Obj, s: string)
    if not Button.styles[s] then
        return U.bad(self, "SetStyle", "Default, Accent, Warning, Error or Outline")
    end
    self._style = s
    self:_repaint(false)
    return true
end
function Button.SetLoading(self: Obj, b: boolean)
    if type(b) ~= "boolean" then
        return U.bad(self, "SetLoading", "boolean")
    end
    self._loading = b
    self:_repaint(false)
    return true
end
function Button.IsLoading(self: Obj): boolean
    return self._loading
end
function Button.SetCallback(self: Obj, fn: any)
    if fn ~= nil and type(fn) ~= "function" then
        return U.bad(self, "SetCallback", "function or nil")
    end
    self._callback = fn
    return true
end
function Button.Fire(self: Obj, ...: any)
    if not self:_enabled() or self._loading then
        return false, "button is unavailable"
    end
    return U.call(self._callback, self, ...)
end
Button.Click = Button.Fire
function Button._arrange(self: Obj, width: number, height: number)
    G.rect(self._btn, 0, 0, width, height)
    local visual = if self._win._touch then 31 else 24
    G.rect(self._face, 0, (height - visual) / 2, width, visual)
    local x = if self._icon ~= "" then 27 else 9
    G.rect(self._caption, x, 0, width - x - 8, height)
    Icon.at(self._pic, 15, height / 2)
end
function Button._render(self: Obj)
    local t = self._win._theme
    local c = if self._style == "Accent"
        then accent(self):Lerp(BLACK, 0.18)
        elseif self._style == "Warning" then t.WarningMuted
        elseif self._style == "Error" then t.Error:Lerp(BLACK, 0.57)
        else t.Recess
    local dim = not self:_enabled() or self._loading
    local fg = if dim then t.TextDisabled elseif self._style == "Accent" then U.paint(c) else t.TextPrimary
    self._face.BackgroundColor3 = if self._over and not dim then c:Lerp(WHITE, 0.065) else c
    self._face.BackgroundTransparency = if self._style == "Outline" then 0.9 else 0.12
    self._stroke.Color = if self._style == "Outline" then accent(self) else t.Stroke
    self._caption.Text = if self._loading then self._loadingText else self._name
    self._caption.TextColor3 = fg
    self._pic = Icon.swap(self._pic, self._icon, fg)
    self._pic.root.Visible = self._icon ~= ""
    self._btn.Selectable = not dim
end
Factories.Button = function(h, raw)
    local self, cfg = formRow(Button, h, raw, false)
    local w, t = self._win, self._win._theme
    self._name = U.str(cfg.Text, self._name)
    self._style = if Button.styles[cfg.Style] then cfg.Style else "Default"
    self._icon = U.str(cfg.Icon)
    self._callback = cfg.Callback
    self._loading = cfg.Loading == true
    self._loadingText = U.str(cfg.LoadingText, "Working…")
    self._baseH = 28
    self._btn = G.button(self._ui, "Button")
    self._face = G.surface(self._btn, "Surface", t.Recess, 0.12, t.Radius.Field)
    self._stroke = G.stroke(self._face, t.Stroke, 0.42)
    self._caption = G.text(self._btn, "Caption", self._name, t.Typography.Control, t.TextPrimary, { ZIndex = 2 })
    self._pic = Icon.new(self._btn, self._icon, 12, t.TextSecondary, 2)
    self._tipTarget = self._btn
    w._router:Action(self._scope, self._btn, function()
        self:Fire()
    end, function()
        return self:_interactive() and not self._loading
    end)
    self._scope:Connect(self._btn.MouseEnter, function()
        self._over = true
        self:_render()
    end)
    self._scope:Connect(self._btn.MouseLeave, function()
        self._over = false
        self:_render()
    end)
    return addNode(h, self)
end

local Copy = Class.make(Node)
local Status = Class.make(Value)
local Progress = Class.make(Value)
Numeric.methods(Progress)
local STATES = {
    Default = true,
    Enabled = true,
    Disabled = true,
    Warning = true,
    Error = true,
    Expanded = true,
    Selected = true,
    Success = true,
}
local function stateColor(t: Obj, s: string, fallback: Color3): Color3
    if s == "Warning" or s == "Error" or s == "Success" then
        return t[s]
    end
    if s == "Selected" or s == "Enabled" then
        return t.Accent
    end
    if s == "Disabled" then
        return t.TextDisabled
    end
    return fallback
end
function Copy.SetText(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetText", "string")
    end
    self._copy = s
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Copy.GetText(self: Obj): string
    return self._copy
end
function Copy.SetTitle(self: Obj, s: string)
    return self:SetName(s)
end
function Copy.GetTitle(self: Obj): string
    return self._name
end
function Copy.SetColor(self: Obj, c: Color3?)
    if c ~= nil and typeof(c) ~= "Color3" then
        return U.bad(self, "SetColor", "Color3 or nil")
    end
    self._color = c
    self:_repaint(false)
    return true
end
function Copy.SetAlignment(self: Obj, v: EnumItem | string)
    local f = if v == "Left" then Left elseif v == "Right" then Right elseif v == "Center" then Center else v
    if typeof(f) ~= "EnumItem" or f.EnumType ~= Enum.TextXAlignment then
        return U.bad(self, "SetAlignment", "TextXAlignment")
    end
    self._copyLabel.TextXAlignment = f
    return true
end
function Copy._measure(self: Obj, width: number): number
    local size = self._copyLabel.TextSize
    local h = math.clamp(U.wh(self._copy, size, width).Y + 1, size + 2, (size + 3) * 12)
    local head = if self._paragraph and self._name ~= "" then 19 else 0
    if self._nameLabel then
        G.rect(self._nameLabel, 0, 0, width, 16)
        self._nameLabel.Visible = head > 0
    end
    G.rect(self._copyLabel, 0, head, width, h)
    return h + head + 3
end
function Copy._render(self: Obj)
    self._copyLabel.Text = self._copy
    self._copyLabel.TextColor3 = if not self:_enabled()
        then self._win._theme.TextDisabled
        else self._color or self._win._theme.TextSecondary
end
local function copyControl(h: Obj, raw: unknown, paragraph: boolean): Obj
    local cfg = if type(raw) == "string" then { Text = raw } else U.opt(raw)
    if paragraph and cfg.Title then
        cfg = table.clone(cfg)
        cfg.Name = cfg.Title
    end
    local self = formRow(Copy, h, cfg, paragraph)
    self._paragraph = paragraph
    self._copy = U.str(cfg.Text, if paragraph then self._desc else self._name)
    self._color = if typeof(cfg.Color) == "Color3" then cfg.Color else nil
    self._copyLabel =
        G.text(self._ui, "Text", self._copy, self._win._theme.Typography.Body, self._win._theme.TextSecondary, {
            TextTruncate = Enum.TextTruncate.None,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
        })
    if cfg.Alignment then
        self:SetAlignment(cfg.Alignment)
    end
    return addNode(h, self)
end
Factories.Label = function(h, c)
    return copyControl(h, c, false)
end
Factories.Paragraph = function(h, c)
    return copyControl(h, c, true)
end
function Status.SetState(self: Obj, s: string)
    if not STATES[s] then
        return U.bad(self, "SetState", "semantic state")
    end
    self._tone = s
    self:_repaint(false)
    return true
end
function Status.GetState(self: Obj): string
    return self._tone
end
function Status.SetText(self: Obj, s: string)
    return self:SetName(s)
end
function Status.GetText(self: Obj): string
    return self._name
end
function Status._arrange(self: Obj, width: number, height: number)
    G.rect(self._statusDot, 1, (height - 6) / 2, 6, 6)
    G.rect(self._statusLabel, 13, 0, width - 13, height)
end
function Status._render(self: Obj)
    local t = self._win._theme
    local c = stateColor(t, self._tone, t.TextSecondary)
    self._statusDot.BackgroundColor3 = c
    self._statusLabel.TextColor3 = c
    self._statusLabel.Text = if self._name ~= ""
        then self._name .. " · " .. tostring(self._value)
        else tostring(self._value)
end
Factories.Status = function(h, raw)
    local self, cfg = formRow(Status, h, raw, false)
    self._name = U.str(cfg.Text, self._name)
    self._tone = if STATES[cfg.State] then cfg.State else "Default"
    self._baseH = 23
    self._statusDot = G.surface(self._ui, "Indicator", self._win._theme.Accent, 0, 4)
    self._statusLabel = G.text(self._ui, "Status", "", self._win._theme.Typography.Body, self._win._theme.TextSecondary)
    if cfg.Default == nil then
        cfg = table.clone(cfg)
        cfg.Default = cfg.Value
    end
    Value._init(self, cfg, function(_, v)
        return U.scalar(v), v
    end, "")
    return addNode(h, self)
end
function Status._measure(self: Obj, width: number): number
    self:_arrange(width, self._baseH)
    return helper(self, width, self._baseH)
end
function Progress._arrange(self: Obj, width: number, height: number)
    G.rect(self._nameLabel, 0, 0, width * 0.68, 16)
    G.rect(self._readout, width * 0.68, 0, width * 0.32, 16)
    G.rect(self._well, 0, height - 8, width, 4)
end
function Progress._render(self: Obj, a: boolean?)
    self._readout.Text = Numeric.print(self, self._value)
    self._bar.BackgroundColor3 = accent(self, true)
    local size = UDim2.fromScale(Numeric.ratio(self, self._value), 1)
    if a then
        Motion.to(self._win, self._scope, "bar", self._bar, "Fast", { Size = size })
    else
        self._scope:Set("bar", nil)
        self._bar.Size = size
    end
end
function Progress._measure(self: Obj, width: number): number
    self:_arrange(width, self._baseH)
    return helper(self, width, self._baseH)
end
Factories.Progress = function(h, raw)
    local self, cfg = formRow(Progress, h, raw, true)
    local t = self._win._theme
    self._baseH = 29
    Numeric.setup(self, cfg)
    self._readout = G.text(self._ui, "Value", "", t.Typography.Small, t.TextSecondary, { TextXAlignment = Right })
    self._well = G.surface(self._ui, "Track", t.Track, 0, 5)
    self._bar = G.surface(self._well, "Amount", t.AccentBright, 0, 5)
    Value._init(self, cfg, Numeric.scalar, self._min)
    return addNode(h, self)
end

local Keybind = Class.make(Value)
local function keyOf(value: any): EnumItem?
    if typeof(value) == "EnumItem" then
        if value.EnumType == Enum.KeyCode then
            return value
        end
        if
            value == Enum.UserInputType.MouseButton1
            or value == Enum.UserInputType.MouseButton2
            or value == Enum.UserInputType.MouseButton3
        then
            return value
        end
    elseif type(value) == "string" then
        if value == "None" or value == "" then
            return Enum.KeyCode.Unknown
        end
        local success, r = pcall(function()
            return (Enum.KeyCode :: any)[value]
        end)
        if success and r then
            return r
        end
        local ok, m = pcall(function()
            return (Enum.UserInputType :: any)[value]
        end)
        if ok and m then
            return keyOf(m)
        end
    end
    return nil
end
local function inputKey(input: InputObject): EnumItem?
    if input.KeyCode ~= Enum.KeyCode.Unknown then
        return input.KeyCode
    end
    return keyOf(input.UserInputType)
end
local function keyLabel(k: EnumItem): string
    local map = {
        Unknown = "None",
        MouseButton1 = "M1",
        MouseButton2 = "M2",
        MouseButton3 = "M3",
        LeftShift = "Shift",
        RightShift = "RShift",
        LeftControl = "Ctrl",
        RightControl = "RCtrl",
        LeftAlt = "Alt",
        RightAlt = "RAlt",
    }
    return map[k.Name] or k.Name
end
function Keybind._valid(self: Obj, v: unknown): (boolean, KeyValue?)
    local key, mode
    if type(v) == "table" then
        key, mode = keyOf(v.Key), v.Mode
    else
        key = keyOf(v)
        mode = self._value and self._value.Mode
    end
    mode = mode or "Hold"
    if not key or (mode ~= "Hold" and mode ~= "Toggle") then
        return false, nil
    end
    return true, { Key = key, Mode = mode }
end
function Keybind.GetKey(self: Obj): EnumItem
    return self._value.Key
end
function Keybind.GetMode(self: Obj): string
    return self._value.Mode
end
function Keybind.SetKey(self: Obj, key: EnumItem | string, silent: boolean?)
    return self:SetValue({ Key = key, Mode = self._value.Mode }, silent)
end
function Keybind.SetMode(self: Obj, mode: string, silent: boolean?)
    return self:SetValue({ Key = self._value.Key, Mode = mode }, silent)
end
function Keybind._commit(self: Obj, v: any, silent: boolean?, animate: boolean?)
    if not U.eq(v, self._value) then
        self:_releaseKey()
        if self._dead then
            return false, false
        end
    end
    return Value._commit(self, v, silent, animate)
end
function Keybind.OnTriggered(self: Obj, fn: any): Obj?
    return self._trigger:Connect(fn)
end
function Keybind._releaseKey(self: Obj)
    local on = self._active
    self._active = false
    self._pressed = false
    if on and not self._dead then
        self._trigger:Fire(false, self)
    end
end
function Keybind._keyBegan(self: Obj, input: InputObject)
    if
        self._pressed
        or not self:_enabled()
        or not self._win._shown
        or (self._requireVisible and not self:_interactive())
    then
        return
    end
    local k = inputKey(input)
    if not k or k == Enum.KeyCode.Unknown or k ~= self._value.Key then
        return
    end
    self._pressed = true
    self._active = not self._active
    self._trigger:Fire(self._active, self)
end
function Keybind._keyEnded(self: Obj, input: InputObject)
    if self._pressed and inputKey(input) == self._value.Key then
        self._pressed = false
        if self._value.Mode == "Hold" then
            self:_releaseKey()
        end
    end
end
function Keybind.IsCapturing(self: Obj): boolean
    return self._win._router.capture == self
end
function Keybind.CancelCapture(self: Obj)
    if not self:IsCapturing() then
        return false
    end
    self._win._router.capture = nil
    self._win._popup:Close(self)
    if not self._dead then
        self:_repaint(false)
    end
    return true
end
function Keybind._captureInput(self: Obj, input: InputObject): boolean
    if not self:IsCapturing() then
        return false
    end
    local k = inputKey(input)
    if not k then
        return false
    end
    self:CancelCapture()
    self:SetKey(if k == Enum.KeyCode.Backspace or k == Enum.KeyCode.Delete then Enum.KeyCode.Unknown else k)
    return true
end
function Keybind.BeginCapture(self: Obj, touch: boolean?)
    if not self:_interactive() or self._win._dialog then
        return false
    end
    local w, t = self._win, self._win._theme
    if self:IsCapturing() then
        self:CancelCapture()
        return false
    end
    w._popup:Close()
    if w._router.capture then
        w._router.capture:CancelCapture()
    end
    local box = Services.Input:GetFocusedTextBox()
    if box then
        box:ReleaseFocus(false)
    end
    w._router:_releaseKeys()
    if self._dead then
        return false
    end
    w._router.capture = self
    self:_repaint(false)
    if touch == true then
        local choices = {
            Enum.KeyCode.Unknown,
            Enum.KeyCode.LeftShift,
            Enum.KeyCode.LeftAlt,
            Enum.KeyCode.LeftControl,
            Enum.KeyCode.Space,
            Enum.KeyCode.Q,
            Enum.KeyCode.E,
            Enum.KeyCode.F,
            Enum.KeyCode.V,
            Enum.KeyCode.ButtonL2,
            Enum.KeyCode.ButtonR2,
        }
        local p = w._popup:Open(self, self._keyBtn, 180, 270, {
            Close = function()
                if self:IsCapturing() then
                    w._router.capture = nil
                    if not self._dead then
                        self:_repaint(false)
                    end
                end
            end,
        })
        if not p then
            self:CancelCapture()
            return false
        end
        local sc = G.scroll(p.body, "Keys")
        G.fill(sc, 4, 4, -8, -8)
        sc.CanvasSize = Offset(0, #choices * 44)
        sc.ScrollBarImageColor3 = accent(self)
        for i, k in ipairs(choices) do
            local b = G.button(sc, "Key")
            b.Size = UDim2.new(1, -5, 0, 44)
            b.Position = Offset(0, (i - 1) * 44)
            local text = G.text(
                b,
                "Name",
                keyLabel(k),
                t.Typography.Control,
                if k == self._value.Key then accent(self) else t.TextPrimary
            )
            G.fill(text, 9, 0, -18, 0)
            w._router:Action(p.scope, b, function()
                self:CancelCapture()
                self:SetKey(k)
            end)
        end
    end
    return true
end
function Keybind._arrange(self: Obj, width: number, height: number)
    self._width = width
    local y = if self._name == "" then 0 else 15
    local gap = 5
    local touch = self._win._touch
    local half = if touch then 44 else 37
    local keyW = math.min(
        math.max(if touch then 44 else 30, U.wh(self._keyText.Text, 11).X + 13),
        math.max(26, width - half * 2 - gap)
    )
    G.rect(self._nameLabel, 0, 0, width, 15)
    self._nameLabel.Visible = y > 0
    G.rect(self._keyBtn, 0, y, keyW, height - y)
    local skinHeight = if touch then 24 else 17
    G.rect(self._keyWell, 0, (height - y - skinHeight) / 2, keyW, skinHeight)
    G.rect(self._keyText, 1, 0, keyW - 2, height - y)
    G.rect(self._modes, keyW + gap, y, half * 2, height - y)
    G.rect(self._modeWell, 0, (height - y - skinHeight) / 2, half * 2, skinHeight)
    for i, b in ipairs(self._modeButtons) do
        G.rect(b, half * (i - 1), 0, half, height - y)
    end
    self._pillH = skinHeight - 2
    self:_render(false)
end
function Keybind._render(self: Obj, a: boolean?)
    local t = self._win._theme
    local enabled = self:_enabled()
    self._keyBtn.Selectable = enabled
    self._keyText.Text = if self:IsCapturing() then "…" else keyLabel(self._value.Key)
    self._keyText.TextColor3 = if enabled then t.TextPrimary else t.TextDisabled
    self._keyBorder.Color = accent(self)
    self._keyBorder.Transparency = if self:IsCapturing() then 0.2 else 1
    if self._pillH then
        local b = self._modeButtons[if self._value.Mode == "Hold" then 1 else 2]
        local props = {
            Position = Offset(b.Position.X.Offset + 1, (b.Size.Y.Offset - self._pillH) / 2),
            Size = Offset(b.Size.X.Offset - 2, self._pillH),
        }
        if a then
            Motion.to(self._win, self._scope, "mode", self._modePill, "Fast", props)
        else
            self._scope:Set("mode", nil)
            self._modePill.Position = props.Position
            self._modePill.Size = props.Size
        end
    end
    local c = accent(self):Lerp(BLACK, 0.25)
    self._modePill.BackgroundColor3 = c
    for i, b in ipairs(self._modeButtons) do
        b.Selectable = enabled
        self._modeLabels[i].TextColor3 = if not enabled
            then t.TextDisabled
            elseif self._modeLabels[i].Text == self._value.Mode then U.paint(c)
            else t.TextMuted
    end
end
Factories.Keybind = function(h, raw)
    local self, cfg = formRow(Keybind, h, raw, true)
    local w, t = self._win, self._win._theme
    self._baseH = 35
    self._touchH = 59
    self._requireVisible = cfg.RequireVisible == true
    self._keyBtn = G.button(self._ui, "Key")
    self._keyWell = G.surface(self._keyBtn, "Well", t.Recess, 0.16, t.Radius.Field)
    self._keyBorder = G.stroke(self._keyWell, t.Accent, 1)
    self._keyText =
        G.text(self._keyBtn, "Binding", "", t.Typography.Body, t.TextPrimary, { TextXAlignment = Center, ZIndex = 2 })
    self._modes = G.frame(self._ui, "Modes")
    self._modeWell = G.surface(self._modes, "Well", t.Recess, 0.12, t.Radius.Field)
    self._modePill = G.surface(self._modes, "Chosen", t.AccentMuted, 0, t.Radius.Field, 2)
    self._modeButtons, self._modeLabels = {}, {}
    for i, s in ipairs({ "Hold", "Toggle" }) do
        local btn = G.button(self._modes, s, 3)
        local label = G.text(btn, "Mode", s, t.Typography.Small, t.TextSecondary, { TextXAlignment = Center })
        label.Size = Scale(1, 1)
        self._modeButtons[i], self._modeLabels[i] = btn, label
        w._router:Action(self._scope, btn, function()
            self:SetMode(s)
        end, function()
            return self:_interactive()
        end)
    end
    self._tipTarget = self._keyBtn
    self._trigger = Signal.new()
    if type(cfg.OnTriggered) == "function" then
        self._trigger:Connect(cfg.OnTriggered)
    end
    cfg = table.clone(cfg)
    if type(cfg.Default) ~= "table" then
        cfg.Default = { Key = cfg.Default or cfg.Key or Enum.KeyCode.Unknown, Mode = cfg.Mode or "Hold" }
    end
    Value._init(self, cfg, Keybind._valid, { Key = Enum.KeyCode.Unknown, Mode = "Hold" })
    w._router.binds[self] = self
    self._scope:Add(function()
        w._router.binds[self] = nil
        self._trigger:Destroy()
    end)
    w._router:Action(self._scope, self._keyBtn, function(input)
        self:BeginCapture(input and input.UserInputType == Enum.UserInputType.Touch)
    end, function()
        return self:_interactive()
    end)
    return addNode(h, self)
end

local Picker = Class.make(Value)
Picker.swatches = {
    { Color = RGB(253, 84, 80), Alpha = 1 },
    { Color = RGB(255, 116, 117), Alpha = 1 },
    { Color = RGB(249, 144, 144), Alpha = 1 },
    { Color = RGB(255, 173, 176), Alpha = 1 },
    { Color = RGB(143, 47, 169), Alpha = 0.58 },
    { Color = RGB(123, 55, 156), Alpha = 0.72 },
    { Color = RGB(234, 46, 234), Alpha = 0.81 },
}
function Picker._valid(self: Obj, data: unknown): (boolean, ColorValue?)
    local c, a
    if typeof(data) == "Color3" then
        c, a = data, if self._value then self._value.Alpha else 1
    elseif type(data) == "table" then
        c, a = data.Color, data.Alpha
    end
    if typeof(c) ~= "Color3" or not U.finite(a) or a < 0 or a > 1 then
        return false, nil
    end
    return true, { Color = c, Alpha = a }
end
function Picker.GetColor(self: Obj): Color3
    return self._value.Color
end
function Picker.GetAlpha(self: Obj): number
    return self._value.Alpha
end
function Picker.SetColor(self: Obj, c: Color3, silent: boolean?)
    return self:SetValue({ Color = c, Alpha = self._value.Alpha }, silent)
end
function Picker.SetAlpha(self: Obj, a: number, silent: boolean?)
    return self:SetValue({ Color = self._value.Color, Alpha = a }, silent)
end
function Picker.GetHSV(self: Obj): (number, number, number)
    local _, s, v = self._value.Color:ToHSV()
    return self._h or 0, s, v
end
function Picker.SetHSV(self: Obj, h: number, s: number, v: number, silent: boolean?)
    if not U.finite(h) or not U.finite(s) or not U.finite(v) or h < 0 or h > 1 or s < 0 or s > 1 or v < 0 or v > 1 then
        return U.bad(self, "SetHSV", "three components in 0..1")
    end
    self._nextHue = h
    local ok, changed = self:SetColor(Color3.fromHSV(h, s, v), silent)
    if not changed and not self._dead then
        self._h = h
        self:_render()
    end
    self._nextHue = nil
    return ok, changed
end
function Picker._commit(self: Obj, v: ColorValue, silent: boolean?, a: boolean?): (boolean, boolean)
    local h, s, b = v.Color:ToHSV()
    if self._nextHue ~= nil then
        self._h = self._nextHue
    elseif s > 0 and b > 0 then
        self._h = h
    end
    return Value._commit(self, v, silent, a)
end
function Picker.GetHex(self: Obj, withAlpha: boolean?): string
    local hex = "#" .. self._value.Color:ToHex()
    return if withAlpha then hex .. string.format("%02X", math.round(self._value.Alpha * 255)) else hex
end
function Picker.SetHex(self: Obj, s: string, silent: boolean?)
    if type(s) ~= "string" then
        return U.bad(self, "SetHex", "RRGGBB or RRGGBBAA string")
    end
    s = s:gsub("^#", "")
    if (#s ~= 6 and #s ~= 8) or not s:match("^%x+$") then
        return U.bad(self, "SetHex", "RRGGBB or RRGGBBAA string")
    end
    local a = if #s == 8 then (tonumber(s:sub(7, 8), 16) :: number) / 255 else self._value.Alpha
    return self:SetValue({ Color = Color3.fromHex(s:sub(1, 6)), Alpha = a }, silent)
end
function Picker.checker(parent: GuiObject, width: number, height: number, cell: number, circular: boolean?)
    local f = G.surface(parent, "Checker", RGB(179, 175, 178), 0, if circular then width else 2)
    f.Size = Offset(width, height)
    for y = 0, math.ceil(height / cell) - 1 do
        for x = 0, math.ceil(width / cell) - 1 do
            local dx, dy = x * cell + cell / 2 - width / 2, y * cell + cell / 2 - height / 2
            if (x + y) % 2 == 0 and (not circular or math.sqrt(dx * dx + dy * dy) + cell * 0.7 < width / 2 + 0.5) then
                local square = G.surface(f, "Cell", RGB(114, 109, 117), 0)
                G.rect(square, x * cell, y * cell, math.min(cell, width - x * cell), math.min(cell, height - y * cell))
            end
        end
    end
    return f
end
function Picker._render(self: Obj)
    local t = self._win._theme
    self._swatch.BackgroundColor3 = self._value.Color
    self._swatch.BackgroundTransparency = if self:_enabled()
        then 1 - self._value.Alpha
        else 1 - 0.55 * self._value.Alpha
    self._btn.Selectable = self:_enabled()
    self._border.Color = accent(self)
    self._border.Transparency = if self:IsOpen() then 0.12 else 0.81
    local p = self._panel
    if not p then
        return
    end
    local h, s, v = self:GetHSV()
    p.sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
    p.cursor.Position = Scale(math.clamp(s, 0.024, 0.976), math.clamp(1 - v, 0.024, 0.976))
    p.hMark.Position = Scale(math.clamp(h, 0.013, 0.987), 0.5)
    p.aMark.Position = Scale(math.clamp(self._value.Alpha, 0.013, 0.987), 0.5)
    p.alpha.BackgroundColor3 = self._value.Color
    p.shellStroke.Color = t.Stroke
    if p.hex and not p.hex:IsFocused() then
        p.hex.Text = self:GetHex(false)
    end
end
function Picker._arrange(self: Obj, width: number, height: number)
    G.rect(self._nameLabel, 0, 0, width - 45, height)
    G.rect(self._btn, math.max(0, width - 46), 0, 46, height)
    G.rect(self._well, 29, (height - 15) / 2, 15, 15)
end
function Picker.IsOpen(self: Obj): boolean
    return self._win._popup:Is(self)
end
function Picker.Close(self: Obj)
    return self._win._popup:Close(self)
end
function Picker.Toggle(self: Obj)
    if self:IsOpen() then
        return self:Close()
    end
    return self:Open()
end
function Picker.GetPresets(self: Obj): { ColorValue }
    local out = {}
    for i, v in ipairs(self._presets) do
        out[i] = table.clone(v)
    end
    return out
end
function Picker.SetPresets(self: Obj, list: { ColorValue | Color3 })
    if not U.array(list) or #list > 19 then
        return U.bad(self, "SetPresets", "an array of up to 19 colors")
    end
    local out = {}
    for _, value in ipairs(list) do
        local ok, v = Picker._valid(self, if typeof(value) == "Color3" then { Color = value, Alpha = 1 } else value)
        if not ok then
            return U.bad(self, "SetPresets", "valid colors")
        end
        table.insert(out, v)
    end
    self._presets = out
    if self._panel then
        self:_makePresets()
    end
    return true
end
function Picker.AddPreset(self: Obj, data: ColorValue?)
    local ok, v = Picker._valid(self, data or self._value)
    if not ok or #self._presets >= 19 then
        return false, "invalid color or palette full"
    end
    table.insert(self._presets, v)
    if self._panel then
        self:_makePresets()
    end
    return true
end
function Picker.RemovePreset(self: Obj, i: number)
    if not U.finite(i) or i % 1 ~= 0 or i < 1 or i > #self._presets then
        return U.bad(self, "RemovePreset", "existing preset index")
    end
    table.remove(self._presets, i)
    if self._panel then
        self:_makePresets()
    end
    return true
end
function Picker._makePresets(self: Obj)
    local p = self._panel
    if not p then
        return
    end
    p.scope:Set("presets", nil)
    local bag = Scope.new()
    p.scope:Set("presets", function()
        bag:Destroy()
    end)
    local w, t = self._win, self._win._theme
    local slot = p.swatchWidth
    local row = p.swatchRow
    local cols = p.swatchCols
    for index = 1, #self._presets + 1 do
        local preset = self._presets[index]
        local btn = G.button(p.list, if preset then "ColorPreset" else "AddPreset")
        bag:Add(function()
            btn:Destroy()
        end)
        G.rect(btn, ((index - 1) % cols) * slot, math.floor((index - 1) / cols) * row, slot, row)
        if preset then
            local d = 21
            local c = Picker.checker(btn, d, d, 5, true)
            G.rect(c, (slot - d) / 2, (row - d) / 2, d, d)
            local f = G.surface(c, "Color", preset.Color, 1 - preset.Alpha, d)
            f.Size = Scale(1, 1)
            G.stroke(f, WHITE, 0.86)
            if p.edit then
                local glyph = Icon.new(btn, "trash", 11, WHITE, 3)
                Icon.at(glyph, slot / 2, row / 2)
            end
            bag:Connect(btn.InputBegan, function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton2 then
                    self:RemovePreset(index)
                end
            end)
        else
            local plus = Icon.new(btn, "plus", 11, t.TextSecondary, 2)
            Icon.at(plus, slot / 2, row / 2)
            btn.Selectable = #self._presets < 19
        end
        w._router:Action(bag, btn, function()
            if preset then
                if p.edit then
                    self:RemovePreset(index)
                else
                    self:SetValue(preset)
                end
            else
                self:AddPreset()
            end
        end)
    end
    p.list.CanvasSize = Offset(0, math.ceil((#self._presets + 1) / cols) * row)
end
function Picker._area(self: Obj, p: Obj, graphic: GuiObject, hit: GuiObject, fn: any)
    p.scope:Connect(hit.InputBegan, function(input)
        if not self:IsOpen() or not self:_interactive() then
            return
        end
        local function at(point)
            local pos = graphic.AbsolutePosition
            local size = graphic.AbsoluteSize
            fn(
                math.clamp((point.X - pos.X) / math.max(1, size.X), 0, 1),
                math.clamp((point.Y - pos.Y) / math.max(1, size.Y), 0, 1)
            )
        end
        self._win._router:Start(self, input, { begin = at, move = at })
    end)
end
function Picker.Open(self: Obj): boolean
    if self:IsOpen() then
        return true
    end
    if not self:_interactive() then
        return false
    end
    local w, t = self._win, self._win._theme
    local touch = w._touch
    local width = math.min(w._view.X - 14, if touch then 244 else 160)
    if width < 96 then
        return false
    end
    local inner = width - 20
    local row = if touch then 44 else 28
    local cols = math.max(2, math.floor(inner / (if touch then 43 else 26)))
    local barArea = if touch then 40 else 21
    local util = if touch then 33 else 0
    local svH = math.min(inner, math.max(35, w._view.Y - 14 - 20 - 2 * barArea - row - util))
    local listH = math.min(row * 2, math.max(row, w._view.Y - 14 - 20 - svH - 2 * barArea - util))
    local p = w._popup:Open(self, self._swatch, width, 20 + svH + barArea * 2 + listH + util, {
        Edge = true,
        Close = function()
            self._panel = nil
            if not self._dead then
                self:_repaint(false)
            end
        end,
    })
    if not p then
        return false
    end
    self._panel = p
    p.shellStroke = p.stroke
    local sv = G.surface(p.body, "SaturationValue", self._value.Color, 0, 7)
    local svX = math.floor((width - svH) / 2)
    G.rect(sv, svX, 10, svH, svH)
    local light = G.surface(sv, "Saturation", WHITE, 0, 7)
    light.Size = Scale(1, 1)
    G.grad(light, 0, nil, NumberSequence.new(0, 1))
    local dark = G.surface(sv, "Value", BLACK, 0, 7, 2)
    dark.Size = Scale(1, 1)
    G.grad(dark, 90, nil, NumberSequence.new(1, 0))
    p.sv = sv
    p.cursor = G.frame(sv, "SVHandle", { Size = Offset(8, 8), AnchorPoint = V2(0.5, 0.5), ZIndex = 3 })
    G.round(p.cursor, 6)
    G.stroke(p.cursor, WHITE, 0, 1.3)
    local eyedrop = G.button(p.body, "SampleOrHex", 4)
    G.rect(eyedrop, 6, 10 + svH, if touch then 40 else 24, barArea)
    local eye = Icon.new(eyedrop, "dropper", 11, t.TextSecondary)
    Icon.at(eye, eyedrop.Size.X.Offset / 2, barArea / 2)
    local hx = 10 + (if touch then 37 else 21)
    local thin = if touch then 9 else 7
    local hue = G.surface(p.body, "Hue", WHITE, 0, 5)
    G.rect(hue, hx, 10 + svH + (barArea - thin) / 2, width - 10 - hx, thin)
    local rainbow = {}
    for i = 0, 6 do
        table.insert(rainbow, { i / 6, Color3.fromHSV(i / 6, 1, 1) })
    end
    G.grad(hue, 0, G.cseq(rainbow), nil)
    local alpha = Picker.checker(p.body, inner, thin, 4)
    G.rect(alpha, 10, 10 + svH + barArea + (barArea - thin) / 2, inner, thin)
    p.alpha = G.surface(alpha, "Opacity", self._value.Color, 0, 5, 2)
    p.alpha.Size = Scale(1, 1)
    G.grad(p.alpha, 0, nil, NumberSequence.new(1, 0))
    local function marker(parent)
        local f = G.surface(parent, "Handle", WHITE, 0.05, 2, 4)
        f.AnchorPoint = V2(0.5, 0.5)
        f.Size = Offset(4, thin + 3)
        return f
    end
    p.hMark, p.aMark = marker(hue), marker(alpha)
    local hueHit = G.frame(p.body, "HueHit", { Active = true, ZIndex = 3 })
    G.rect(hueHit, hx - 1, 10 + svH, width - 9 - hx, barArea)
    local alphaHit = G.frame(p.body, "AlphaHit", { Active = true, ZIndex = 3 })
    G.rect(alphaHit, 9, 10 + svH + barArea, inner + 2, barArea)
    local svHit = G.frame(p.body, "SVHit", { Active = true, ZIndex = 3 })
    G.rect(svHit, svX - 2, 8, svH + 4, svH + 4)
    self:_area(p, sv, svHit, function(x, y)
        self:SetHSV(self._h or 0, x, 1 - y)
    end)
    self:_area(p, hue, hueHit, function(x)
        local _, s, v = self:GetHSV()
        self:SetHSV(x, s, v)
    end)
    self:_area(p, alpha, alphaHit, function(x)
        self:SetAlpha(x)
    end)
    p.list = G.scroll(p.body, "Presets")
    G.rect(p.list, 9, 10 + svH + 2 * barArea, inner + 3, listH)
    p.list.ScrollBarThickness = 2
    p.list.ScrollBarImageColor3 = accent(self)
    p.swatchWidth = (inner - 3) / cols
    p.swatchCols = cols
    p.swatchRow = row
    local toolY = 10 + svH + 2 * barArea + listH
    if touch then
        local edit = G.button(p.body, "EditPresets")
        G.rect(edit, width - 48, toolY - 2, 46, util + 8)
        local editGlyph = Icon.new(edit, "trash", 12, t.TextMuted)
        Icon.at(editGlyph, 23, (util + 8) / 2)
        w._router:Action(p.scope, edit, function()
            p.edit = not p.edit
            Icon.color(editGlyph, if p.edit then t.Warning else t.TextMuted)
            self:_makePresets()
        end)
    end
    p.hex = G.new("TextBox", p.body, {
        Name = "Hex",
        Text = self:GetHex(),
        FontFace = FONT,
        TextSize = t.Typography.Small,
        TextColor3 = t.TextPrimary,
        TextXAlignment = Left,
        ClearTextOnFocus = false,
        Selectable = true,
        Visible = touch,
        Position = Offset(10, if touch then toolY else toolY - 23),
        Size = Offset(if touch then width - 60 else inner, if touch then util + 4 else 22),
        BackgroundColor3 = t.Recess,
        BackgroundTransparency = 0.08,
        ZIndex = 6,
        AutoLocalize = false,
    })
    G.round(p.hex, 4)
    G.new("UIPadding", p.hex, { PaddingLeft = UDim.new(0, 6) })
    w._router:Register(p.scope, p.hex, function()
        p.hex:CaptureFocus()
    end, nil)
    p.scope:Connect(p.hex.FocusLost, function(enter)
        if self:IsOpen() and enter then
            self:SetHex(p.hex.Text)
        end
        if self:IsOpen() then
            p.hex.Text = self:GetHex()
            p.hex.Visible = touch
        end
    end)
    w._router:Action(p.scope, eyedrop, function()
        if self._sample then
            local ok, color, opacity = U.call(self._sample, self)
            if ok and not self._dead and typeof(color) == "Color3" then
                self:SetValue({ Color = color, Alpha = opacity or self._value.Alpha })
            end
        elseif p.hex.Parent then
            p.hex.Visible = true
            p.hex:CaptureFocus()
        end
    end)
    self:_makePresets()
    self:_repaint(false)
    return true
end
Factories.ColorPicker = function(h, raw)
    local self, cfg = formRow(Picker, h, raw, true)
    local w, t = self._win, self._win._theme
    self._baseH = 24
    self._btn = G.button(self._ui, "Swatch")
    self._well = Picker.checker(self._btn, 15, 15, 4)
    self._swatch = G.surface(self._well, "Color", t.Accent, 0, 3, 2)
    self._swatch.Size = Scale(1, 1)
    self._border = G.stroke(self._swatch, t.Accent, 0.81)
    self._sample = if type(cfg.SampleColor) == "function" then cfg.SampleColor else nil
    self._presets = table.clone(Picker.swatches)
    local fallback = { Color = t.Accent, Alpha = 1 }
    if typeof(cfg.Default) == "Color3" and U.finite(cfg.Alpha) then
        cfg = table.clone(cfg)
        cfg.Default = { Color = cfg.Default, Alpha = cfg.Alpha }
    end
    Value._init(self, cfg, Picker._valid, fallback)
    self._h = select(1, self._value.Color:ToHSV())
    if cfg.Presets then
        self:SetPresets(cfg.Presets)
    end
    self._tipTarget = self._btn
    w._router:Action(self._scope, self._btn, function()
        self:Toggle()
    end, function()
        return self:_interactive()
    end)
    return addNode(h, self)
end

local Group = Class.make(Node)
local Card = Class.make(Node)
local Sub = Class.make(Node)
local Tab = Class.make(Node)
local Window = Class.make()
local Custom = Class.make(Node)
local Divider = Class.make(Node)

local function clear(holder: Obj)
    for i = #holder._items, 1, -1 do
        holder._items[i]:Destroy()
    end
end
function Group.Clear(self: Obj)
    clear(self)
    return true
end
function Group.SetDisabled(self: Obj, on: boolean)
    local ok, err = Node.SetDisabled(self, on)
    if not ok then
        return ok, err
    end
    local function update(group)
        for _, child in ipairs(group._items) do
            if on then
                child:_release()
            end
            child:_repaint(false)
            if child._items then
                update(child)
            end
        end
    end
    update(self)
    return true
end
function Group.Destroy(self: Obj)
    if self._dead then
        return
    end
    clear(self)
    Node.Destroy(self)
end
function Group.SetColumns(self: Obj, n: number)
    if not U.finite(n) or n % 1 ~= 0 or n < 1 or n > 4 then
        return U.bad(self, "SetColumns", "integer 1..4")
    end
    self._cols = n
    self:_invalidate()
    return true
end
function Group._measure(self: Obj, width: number): number
    local gap = if self._win._touch then 9 else 11
    local columns = if self._win._portrait
        then 1
        else math.clamp(math.floor((width + gap) / (155 + gap)), 1, self._cols)
    local cell = (width - (columns - 1) * gap) / columns
    local x, y, rowHeight = 0, 0, 0
    for _, child in ipairs(U.order(self._items)) do
        if child._vis then
            local h = child:_measure(cell)
            G.rect(child._ui, x * (cell + gap), y, cell, h)
            child._ui.Visible = true
            rowHeight = math.max(rowHeight, h)
            x += 1
            if x == columns then
                y += rowHeight + 2
                x, rowHeight = 0, 0
            end
        else
            child._ui.Visible = false
        end
    end
    return math.max(0, if x > 0 then y + rowHeight else y - 2)
end
Factories.InlineGroup = function(h, raw)
    local cfg = U.opt(raw)
    local root = G.frame(h._body, "InlineGroup")
    local self = initNode(Group, h._win, h, cfg, root)
    self._items = {}
    self._body = root
    self._sub = h._sub
    self._cols = if U.finite(cfg.Columns) then math.clamp(math.floor(cfg.Columns), 1, 4) else 2
    return addNode(h, self)
end
function Divider._measure(self: Obj, width: number): number
    local labeled = self._name ~= ""
    self._caption.Visible = labeled
    self._line.Visible = not labeled
    G.rect(self._caption, 0, 2, width, 17)
    G.rect(self._line, 0, 6, width, 1)
    return if labeled then 22 else 10
end
function Divider._render(self: Obj)
    self._caption.Text = self._name
end
Factories.Divider = function(h, raw)
    local cfg = if type(raw) == "string" then { Name = raw } else U.opt(raw)
    local root = G.frame(h._body, "Divider")
    local w = h._win
    local self = initNode(Divider, w, h, cfg, root)
    self._sub = h._sub
    self._line = G.surface(root, "Rule", w._theme.Divider, 0.75)
    self._caption = G.text(root, "Section", self._name, w._theme.Typography.Body, w._theme.TextSecondary)
    return addNode(h, self)
end
function Custom.SetHeight(self: Obj, h: number)
    if not U.finite(h) or h < 1 or h > 2400 then
        return U.bad(self, "SetHeight", "height in 1..2400")
    end
    self._height = h
    self:_invalidate()
    return true
end
function Custom._measure(self: Obj): number
    return self._height
end
Factories.Custom = function(h, raw)
    local cfg = if type(raw) == "function" then { Render = raw } else U.opt(raw)
    local root = G.frame(h._body, "CustomRow", { ClipsDescendants = true })
    local self = initNode(Custom, h._win, h, cfg, root)
    self._sub = h._sub
    self._height = if U.finite(cfg.Height) then math.clamp(cfg.Height, 1, 2400) else 40
    if typeof(cfg.Instance) == "Instance" and cfg.Instance:IsA("GuiObject") then
        cfg.Instance.Parent = root
    end
    local ok, cleanup = U.call(cfg.Render, root, self)
    if ok and type(cleanup) == "function" then
        self._scope:Add(function()
            U.call(cleanup)
        end)
    end
    if self._dead then
        return self
    end
    return addNode(h, self)
end
for name, builder in pairs(Factories) do
    local method = "Add" .. name
    Card[method] = builder
    Group[method] = builder
end

local Pattern = {}
function Pattern.hatch(parent: GuiObject, c: Color3): Obj
    local w, h = 123, 54
    local holder = G.frame(
        parent,
        "DiagonalHatch",
        { Position = UDim2.new(1, -2, 0, 1), AnchorPoint = V2(1, 0), Size = Offset(w, h), ClipsDescendants = true }
    )
    local tint = G.surface(holder, "CornerTint", c, 0)
    tint.Size = Scale(1, 1)
    G.grad(tint, -28, nil, G.nseq({ { 0, 1 }, { 0.4, 0.99 }, { 0.76, 0.91 }, { 1, 0.69 } }))
    local lines = {}
    -- Clip endpoints analytically, including the tiny upper-right corner inset.
    for b = 27, w + 38, 10 do
        local y1 = math.max(1, (b - w + 3) / 0.86)
        local y2 = math.min(h - 1, (b - 2) / 0.86)
        if y2 - y1 > 3 then
            local f = G.line(holder, b - 0.86 * y2, y2, b - 0.86 * y1, y1, 3.6, c)
            local bright = math.clamp((b - 36) / 95, 0, 1)
            local edge = math.clamp(1 - y1 / h, 0, 1)
            G.grad(
                f,
                0,
                nil,
                G.nseq({ { 0, 1 }, { 0.31, 1 }, { 0.65, 1 - 0.12 * bright }, { 1, 1 - 0.43 * bright * edge } })
            )
            table.insert(lines, f)
        end
    end
    return { tint = tint, lines = lines }
end
function Pattern.color(p: Obj, c: Color3)
    if p.color == c then
        return
    end
    p.color = c
    p.tint.BackgroundColor3 = c
    for _, line in ipairs(p.lines) do
        line.BackgroundColor3 = c
    end
end

function Card._render(self: Obj, a: boolean?)
    local w, t = self._win, self._win._theme
    local c = accent(self)
    local warning = self._state == "Warning" or self._state == "Error"
    local usable = self:_enabled()
    local bg = if self._hover and usable
        then t.CardHover
        elseif self._want or self._expanded then t.CardExpanded
        else t.Card
    local col = if warning
        then (if self._state == "Warning" then t.WarningMuted else t.Error:Lerp(BLACK, 0.5))
        else t.AccentStripe
    Pattern.color(self._stripe, col)
    self._iconView =
        Icon.swap(self._iconView, if warning then "warning" else self._icon, if usable then c else t.TextDisabled)
    self._tagIcon =
        Icon.swap(self._tagIcon, if warning then "warning" else self._catIcon, if usable then c else t.TextDisabled)
    self._tag.BackgroundColor3 = col
    self._tag.BackgroundTransparency = if warning then 0.77 else 0.87
    self._tagText.Text = if warning
        then (if self._warningTag
            then self._warningTag
            elseif self._state == "Warning" then "Use with caution"
            else self._state)
        else self._category
    self._tagText.TextColor3 = if usable then c else t.TextDisabled
    if self._nameLabel then
        self._nameLabel.TextColor3 = if not usable
            then t.TextDisabled
            elseif warning then t.TextPrimary:Lerp(c, 0.12)
            else t.TextPrimary
    end
    self._description.Text = if warning and self._warningDesc then self._warningDesc else self._desc
    self._description.TextColor3 = if not usable
        then t.TextDisabled
        elseif warning and self._warningDesc then c
        else t.TextSecondary
    if self._gear then
        self._gear.Selectable = usable
        Icon.color(self._gearIcon, if self._want then c elseif usable then t.TextSecondary else t.TextDisabled)
    end
    if self._toggle then
        self._toggle:_repaint(false)
    end
    local goals =
        { BackgroundColor3 = bg, BackgroundTransparency = if w._opaque then 0.06 elseif self._want then 0.26 else 0.28 }
    if a then
        Motion.to(w, self._scope, "face", self._ui, "Hover", goals)
    else
        self._scope:Set("face", nil)
        self._ui.BackgroundColor3 = bg
        self._ui.BackgroundTransparency = goals.BackgroundTransparency
    end
    self._outline.Color = if self._state == "Selected" then c else t.Stroke
    self._outline.Transparency = if self._state == "Selected" then 0.57 else 0.82
end
function Card.SetCategory(self: Obj, label: string)
    if type(label) ~= "string" then
        return U.bad(self, "SetCategory", "string")
    end
    self._category = label
    self:_repaint(false)
    self:_invalidate()
    return true
end
function Card.GetCategory(self: Obj): string
    return self._category
end
function Card.SetIcon(self: Obj, id: string)
    if type(id) ~= "string" then
        return U.bad(self, "SetIcon", "string")
    end
    self._icon = id
    self:_repaint(false)
    return true
end
function Card.GetIcon(self: Obj): string
    return self._icon
end
function Card.SetState(self: Obj, s: string)
    if not STATES[s] then
        return U.bad(self, "SetState", "semantic state")
    end
    self._state = s
    if s == "Disabled" then
        self:_release()
        self:_releaseDetails()
    end
    self:_repaint(false)
    for control in pairs(self._win._nodes) do
        if control ~= self and control._card == self and control ~= self._toggle then
            control:_repaint(false)
        end
    end
    if self._win._popup.opened then
        self._win._popup:Refresh()
    end
    self:_invalidate()
    return true
end
function Card.GetState(self: Obj): string
    return self._state
end
function Card.SetWarning(self: Obj, on: boolean, tag: string?, desc: string?)
    if type(on) ~= "boolean" or (tag ~= nil and type(tag) ~= "string") or (desc ~= nil and type(desc) ~= "string") then
        return U.bad(self, "SetWarning", "boolean, optional tag and description")
    end
    self._warningTag, self._warningDesc = tag, desc
    return self:SetState(if on then "Warning" else "Default")
end
function Card.SetDisabled(self: Obj, on: boolean)
    local ok, err = Node.SetDisabled(self, on)
    if not ok then
        return ok, err
    end
    for control in pairs(self._win._nodes) do
        if control ~= self and control._card == self then
            if on then
                control:_release()
            end
            control:_repaint(false)
        end
    end
    return true
end
function Card.SetVisible(self: Obj, on: boolean)
    local ok, err = Node.SetVisible(self, on)
    if ok and not on then
        self:_releaseDetails()
    end
    return ok, err
end
function Card.SetEnabled(self: Obj, b: boolean, silent: boolean?)
    if type(b) ~= "boolean" then
        return U.bad(self, "SetEnabled", "boolean")
    end
    if self._toggle then
        return self._toggle:SetValue(b, silent)
    end
    return self:SetState(if b then "Enabled" else "Default")
end
function Card.IsEnabled(self: Obj): boolean
    if self._toggle then
        return self._toggle._value
    end
    return self._state == "Enabled"
end
function Card.SetToggleValue(self: Obj, on: boolean, silent: boolean?)
    if not self._toggle then
        return false, "card has no toggle"
    end
    return self._toggle:SetValue(on, silent)
end
function Card.GetToggleValue(self: Obj): boolean?
    return if self._toggle then self._toggle._value else nil
end
function Card.GetToggle(self: Obj): Obj?
    return self._toggle
end
function Card.OnToggleChanged(self: Obj, fn: any)
    return if self._toggle then self._toggle:OnChanged(fn) else nil
end
function Card._releaseDetails(self: Obj)
    local w = self._win
    local p = w._popup.opened
    if p and p.owner._card == self then
        w._popup:Close()
    end
    local owner = w._router.owner
    if owner and owner.who._card == self then
        w._router:Cancel()
    end
    local capture = w._router.capture
    if capture and capture._card == self then
        capture:CancelCapture()
    end
    local focus = Services.Input:GetFocusedTextBox()
    if focus and focus:IsDescendantOf(self._body) then
        focus:ReleaseFocus(false)
    end
    if Services.Gui.SelectedObject and Services.Gui.SelectedObject:IsDescendantOf(self._body) then
        Services.Gui.SelectedObject = nil
    end
end
function Card._target(self: Obj, animate: boolean?)
    local want = self._expanded or self._forceExpand == true or not self._expandable
    if self._want == want then
        return
    end
    self._want = want
    local w = self._win
    if want then
        self._spanning = self._expandable
        self._body.Visible = true
        self._slideRight = self._slideRight or self._layoutLane == 2
    else
        self:_releaseDetails()
    end
    self:_repaint(animate)
    local function ended()
        if not self._want then
            self._spanning = false
            self._body.Visible = false
            self._slideRight = false
        end
        self._sub:_layout()
        if self._revealAfterExpansion then
            self._revealAfterExpansion = false
            if self._want then
                w:_revealExpansion(self)
            end
        end
    end
    if animate and self._vis and self._sub == w._activeSub then
        Motion.to(w, self._scope, "expand", self._revealed, "Grid", { Value = if want then 1 else 0 }, ended)
    else
        self._scope:Set("expand", nil)
        self._revealed.Value = if want then 1 else 0
        ended()
    end
end
function Card.SetExpanded(self: Obj, on: boolean, animate: boolean?)
    if type(on) ~= "boolean" then
        return U.bad(self, "SetExpanded", "boolean")
    end
    if not self._expandable then
        if not on then
            return false, "card is not expandable"
        end
        self:SetExpandable(true)
    end
    if self._expanded == on then
        return true
    end
    self._expanded = on
    local sub = self._sub
    if on and not sub._multiExpand then
        local prev = sub._expandedCard
        sub._expandedCard = self
        if prev and prev ~= self and not prev._dead then
            prev._expanded = false
            prev:_target(animate ~= false)
        end
    elseif sub._expandedCard == self then
        sub._expandedCard = nil
    end
    self:_target(animate ~= false)
    self:_invalidate()
    return true
end
function Card.IsExpanded(self: Obj): boolean
    return self._expanded
end
function Card.ToggleExpanded(self: Obj)
    return self:SetExpanded(not self._expanded)
end
function Card.SetExpandable(self: Obj, on: boolean)
    if type(on) ~= "boolean" then
        return U.bad(self, "SetExpandable", "boolean")
    end
    if self._expandable == on then
        return true
    end
    self._expandable = on
    if not on then
        self._expanded = false
        self._spanning = false
        if self._sub._expandedCard == self then
            self._sub._expandedCard = nil
        end
    end
    self._gear.Visible = on or self._options ~= nil
    if on and self._want then
        self._want = false
        self._revealed.Value = 0
        self._body.Visible = false
    end
    if not on and self._want then
        self._revealed.Value = 1
    end
    self:_target(false)
    self:_invalidate()
    return true
end
function Card.AddDetail(self: Obj, fn: any)
    if type(fn) ~= "function" then
        return U.bad(self, "AddDetail", "function")
    end
    self:SetExpandable(true)
    return U.call(fn, self)
end
function Card.AddSection(self: Obj, config: any)
    return Factories.Divider(self, config)
end
function Card.Clear(self: Obj)
    clear(self)
    self:_invalidate()
    return true
end
function Card.Destroy(self: Obj)
    if self._dead then
        return
    end
    self:_releaseDetails()
    clear(self)
    if self._toggle then
        self._toggle:Destroy()
    end
    if self._sub._expandedCard == self then
        self._sub._expandedCard = nil
    end
    Node.Destroy(self)
end
function Card._geometry(self: Obj, w: number): (number, number)
    local win = self._win
    if self._measuredAt == w and self._measuredRev == win._layoutRevision then
        return self._headHeight, self._bodyHeight
    end
    self._measuredAt, self._measuredRev = w, win._layoutRevision
    local t = win._theme
    local pad = t.Spacing.CardPad
    local width = math.max(1, w - pad * 2)
    local tag = self._tagText.Text ~= ""
    local desc = self._description.Text ~= ""
    local base = if tag then 67 else 43
    local h = if desc
        then math.clamp(
            U.wh(self._description.Text, t.Typography.Body, math.max(1, width - 7)).Y + 3,
            15,
            (t.Typography.Body + 3) * (if win._touch then 4 else 3)
        )
        else 0
    local header = base + h + (if desc then 12 else if tag then 4 else 11)
    local hit = if win._touch then 44 else 27
    local barY = 24
    local reserve = pad + (if self._toggle then hit else 0) + (if self._gear.Visible then hit else 0)
    self._nameLabel.Position = Offset(pad + 23, barY - 10)
    self._nameLabel.Size = UDim2.new(1, -(pad + 23 + reserve + 4), 0, 19)
    Icon.at(self._iconView, pad + 7, barY)
    self._tag.Visible = tag
    G.rect(self._tag, pad, 42, math.min(width, U.wh(self._tagText.Text, t.Typography.Tiny).X + 34), 18)
    Icon.at(self._tagIcon, 11, 9)
    G.fill(self._tagText, 21, 0, -25, 0)
    self._description.Visible = desc
    G.rect(self._description, pad, base, width, h)
    self._gear.AnchorPoint = V2(1, 0.5)
    self._gear.Position =
        UDim2.new(1, -(pad - (if win._touch then 8 else 1) + (if self._toggle then hit else 0)), 0, barY)
    self._gear.Size = Offset(hit, hit)
    Icon.at(self._gearIcon, hit / 2, hit / 2)
    if self._toggle then
        local sw = self._toggle
        sw._hit.AnchorPoint = V2(1, 0.5)
        sw._hit.Position = UDim2.new(1, -(pad - (if win._touch then 8 else -1)), 0, barY)
        sw._hit.Size = Offset(hit, hit)
        sw._switch.root.Position = Offset((hit - 25) / 2, (hit - 14) / 2)
    end
    local y = 3
    for _, item in ipairs(U.order(self._items)) do
        if item._vis then
            local height = item:_measure(width)
            G.rect(item._ui, 0, y, width, height)
            item._ui.Visible = true
            if height > 0 then
                y += height + 2
            end
        else
            item._ui.Visible = false
        end
    end
    self._headHeight, self._bodyHeight = header, if y > 3 then y + 11 else 0
    G.rect(self._body, pad, header - 2, width, self._bodyHeight)
    return self._headHeight, self._bodyHeight
end
function Card._find(self: Obj, path: string, terms: { string }): (boolean, boolean)
    if #terms == 0 then
        return true, false
    end
    if not self._index or self._index.path ~= path then
        local base = U.normalize(
            path
                .. " "
                .. self._name
                .. " "
                .. self._desc
                .. " "
                .. self._category
                .. " "
                .. self._tagText.Text
                .. " "
                .. (self._warningDesc or "")
                .. " "
                .. self._aliases
        )
        local kids = {}
        local function index(container, prefix)
            for _, c in ipairs(container._items) do
                if c._vis then
                    local term = U.normalize(
                        prefix .. " " .. c._name .. " " .. c._desc .. " " .. c._aliases .. " " .. (c._copy or "")
                    )
                    table.insert(kids, term)
                    if c._items then
                        index(c, term)
                    end
                end
            end
        end
        index(self, base)
        self._index = { base = base, items = kids, path = path }
    end
    if U.match(self._index.base, terms) then
        return true, false
    end
    for _, s in ipairs(self._index.items) do
        if U.match(s, terms) then
            return true, true
        end
    end
    return false, false
end

function Sub.AddCard(self: Obj, raw: CardOptions?): Obj
    local cfg = U.opt(raw)
    local w, t = self._win, self._win._theme
    local f = G.surface(self._canvas, "Card", t.Card, 0.28, t.Radius.Card)
    f.ClipsDescendants = true
    -- Neutral lift from top to bottom; the diagonal hatch is its own independent brush.
    G.grad(f, 105, G.cseq({ { 0, WHITE }, { 0.8, RGB(214, 214, 214) }, { 1, RGB(207, 207, 207) } }), nil)
    local c = initNode(Card, w, self, cfg, f)
    c._sub = self
    c._card = c
    c._items = {}
    c._full = cfg.FullWidth == true
    c._expandable = cfg.Expandable == true or cfg.Expanded == true
    c._expanded = false
    c._want = not c._expandable
    c._state = if cfg.Warning then "Warning" elseif STATES[cfg.State] then cfg.State else "Default"
    c._category = U.str(cfg.Category)
    if cfg.Warning and c._category ~= "" then
        c._warningTag = c._category
    end
    c._icon = U.str(cfg.Icon, "target")
    c._catIcon = U.str(cfg.CategoryIcon, c._icon)
    c._options = if type(cfg.OptionsCallback) == "function" then cfg.OptionsCallback else nil
    c._outline = G.stroke(f, t.Stroke, 0.82)
    c._stripe = Pattern.hatch(f, t.AccentStripe)
    c._iconView = Icon.new(f, c._icon, 14, t.Accent, 2)
    c._nameLabel = G.text(f, "Title", c._name, t.Typography.Card, t.TextPrimary, { FontFace = MEDIUM, ZIndex = 2 })
    c._tag = G.surface(f, "Category", t.Accent, 0.87, 3, 2)
    c._tagIcon = Icon.new(c._tag, c._catIcon, 10, t.Accent)
    c._tagText = G.text(c._tag, "TagText", c._category, t.Typography.Tiny, t.Accent)
    c._description = G.text(f, "Description", c._desc, t.Typography.Body, t.TextSecondary, {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 2,
    })
    c._body = G.frame(f, "Details", { Visible = c._want, ZIndex = 2 })
    c._revealed = G.new("NumberValue", f, { Value = if c._want then 1 else 0 })
    c._gear = G.button(f, "CardSettings", 5)
    c._gear.Visible = c._expandable or c._options ~= nil
    c._gearIcon = Icon.new(c._gear, "gear", 12, t.TextSecondary)
    w._router:Action(c._scope, c._gear, function()
        if c._expandable then
            c._revealAfterExpansion = not c._expanded
            c:ToggleExpanded()
        end
        if not c._dead then
            U.call(c._options, c)
        end
    end, function()
        return c:_interactive()
    end)
    if cfg.Toggle == true then
        local hit = G.button(f, "ModuleToggle", 5)
        local ctl = initNode(
            Toggle,
            w,
            c,
            { Name = c._name, Default = cfg.Default, Flag = cfg.Flag, Callback = cfg.Callback },
            hit
        )
        ctl._hit = hit
        ctl._header = true
        ctl._switch = Switch.new(hit, w, false)
        ctl._sub = self
        Value._init(ctl, cfg, U.bool, false)
        c._toggle = ctl
        w._nodes[ctl] = true
        w._router:Action(ctl._scope, hit, function()
            ctl:Toggle()
        end, function()
            return ctl:_interactive()
        end)
    end
    c._scope:Connect(c._revealed:GetPropertyChangedSignal("Value"), function()
        self:_layout()
    end)
    c._scope:Connect(f.MouseEnter, function()
        c._hover = true
        c:_render(true)
    end)
    c._scope:Connect(f.MouseLeave, function()
        c._hover = false
        c:_render(true)
    end)
    addNode(self, c)
    if cfg.Expanded then
        c:SetExpanded(true, false)
    end
    return c
end
function Sub.AddSection(self: Obj, raw: any): Obj
    local cfg = if type(raw) == "string" then { Name = raw } else table.clone(U.opt(raw))
    cfg.FullWidth = true
    cfg.Expandable = cfg.Expandable == true
    return self:AddCard(cfg)
end
function Sub.GetCards(self: Obj): { Obj }
    return U.order(self._items)
end
function Sub.Clear(self: Obj)
    clear(self)
    return true
end
function Sub.IsSelected(self: Obj): boolean
    return self._win._activeSub == self
end
function Sub.Select(self: Obj): boolean
    return self._win:_switchTo(self._tab, self, true)
end
function Sub.Destroy(self: Obj)
    if self._dead then
        return
    end
    clear(self)
    local w = self._win
    if self._tab._current == self then
        self._tab._current = nil
    end
    if w._activeSub == self then
        w._activeSub = nil
    end
    Node.Destroy(self)
end
function Sub._layout(self: Obj)
    local w = self._win
    if self._dead or w._dead or self ~= w._activeSub or not w._gridWidth or w._gridWidth < 10 then
        return
    end
    if self._layoutBusy or w._batchSearch then
        return
    end
    self._layoutBusy = true
    local width = w._gridWidth - 5
    local gap = w._theme.Spacing.CardGap
    local columns = w._columns
    local small = if columns == 2 then math.floor((width - gap) / 2) else width
    if self._sortedAt ~= w._layoutRevision then
        self._layoutOrder = U.order(self._items)
        self._sortedAt = w._layoutRevision
    end
    local list = {}
    for _, c in ipairs(self._layoutOrder) do
        local visible = not c._dead and c._vis and c._filtered ~= false
        if not c._dead and c._ui.Visible ~= visible then
            c._ui.Visible = visible
        end
        if visible then
            table.insert(list, c)
        end
    end
    local ys = { 1, 1 }
    local lane = 1
    local function isFull(c)
        return columns == 1 or c._full or c._spanning
    end
    local function place(c)
        local full = isFull(c)
        local k = if full then 1 else lane
        local targetW = if full then width elseif k == 1 then small else width - small - gap
        local head, body = c:_geometry(targetW)
        local reveal = c._revealed.Value
        local height = math.ceil(head + body * reveal)
        local y = if full then math.max(ys[1], ys[2]) else ys[k]
        local actual = targetW
        if c._spanning and columns == 2 and not c._full then
            local startWidth = if c._slideRight then width - small - gap else small
            actual = math.ceil(startWidth + (targetW - startWidth) * reveal)
        end
        local left = if k == 1 then 0 else small + gap
        if c._spanning and c._slideRight and columns == 2 and not c._full then
            left = width - actual
        end
        c._layoutY, c._layoutLane = y, k
        if c._lastX ~= left or c._lastY ~= y or c._lastW ~= actual or c._lastH ~= height then
            c._lastX, c._lastY, c._lastW, c._lastH = left, y, actual, height
            G.rect(c._ui, left, y, actual, height)
        end
        ys[k] = y + height + gap
        if full then
            ys[2] = ys[1]
            lane = 1
        else
            lane = 3 - lane
        end
    end
    local i = 1
    while i <= #list do
        local current, nextCard = list[i], list[i + 1]
        -- Promote a right-column expansion to the beginning of its pair.
        if columns == 2 and lane == 1 and not isFull(current) and nextCard and nextCard._spanning then
            place(nextCard)
            place(current)
            i += 2
        else
            place(current)
            i += 1
        end
    end
    local bottom = math.max(0, math.max(ys[1], ys[2]) - gap + 7)
    self._canvas.Size = Offset(width, bottom)
    self._scroll.CanvasSize = Offset(0, bottom)
    w._empty.Visible = #list == 0
    self._layoutBusy = false
end

function Tab.AddSubTab(self: Obj, raw: any): Obj
    local cfg = if type(raw) == "string" then { Name = raw } else U.opt(raw)
    local w, t = self._win, self._win._theme
    local b = G.button(w._strip, "SubTab", 3)
    local sub = initNode(Sub, w, self, cfg, b)
    sub._tab = self
    sub._items = {}
    sub._multiExpand = cfg.MultipleExpanded == true
    sub._label = G.text(b, "SubTabName", sub._name, t.Typography.Chrome, t.TextSecondary, { TextXAlignment = Center })
    sub._label.Size = Scale(1, 1)
    sub._scroll = G.scroll(w._grid, "CardScroll")
    sub._scroll.Name = "Page • " .. self._name .. " / " .. sub._name
    sub._scroll.Size = Scale(1, 1)
    sub._scroll.Visible = false
    sub._scroll.ScrollBarImageColor3 = t.Accent
    sub._scroll.ScrollBarImageTransparency = 0.31
    sub._canvas = G.frame(sub._scroll, "Masonry")
    local function affordance()
        if w._activeSub == sub and not sub._dead then
            w:_scrollAffordance(sub)
        end
    end
    sub._scope:Connect(sub._scroll:GetPropertyChangedSignal("CanvasPosition"), function()
        affordance()
        sub._scroll.ScrollBarImageTransparency = 0.19
        sub._scope:Delay("scrollIdle", 0.4, function()
            sub._scroll.ScrollBarImageTransparency = 0.51
        end)
    end)
    sub._scope:Connect(sub._scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"), affordance)
    sub._scope:Connect(sub._scroll.InputBegan, function(input)
        if Router.pointer(input) then
            sub._scope:Set("scrollToCard", nil)
        end
    end)
    sub._scope:Connect(sub._scroll.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            sub._scope:Set("scrollToCard", nil)
        end
    end)
    sub._scope:Add(function()
        sub._scroll:Destroy()
    end)
    b.Visible = false
    w._nodes[sub] = true
    table.insert(self._items, sub)
    w._router:Action(sub._scope, b, function()
        sub:Select()
    end, function()
        return sub:_enabled() and sub._tab == w._active
    end)
    sub:SetTooltip(sub._tip)
    sub:_invalidate()
    if w._active == self and not w._activeSub and sub:_enabled() then
        w:_switchTo(self, sub, false)
    end
    return sub
end
function Tab.AddCard(self: Obj, raw: CardOptions?): Obj
    local s = self._items[1] or self:AddSubTab({ Name = "General" })
    return s:AddCard(raw)
end
function Tab.GetSubTabs(self: Obj): { Obj }
    return U.order(self._items)
end
function Tab.GetSubTab(self: Obj, name: string): Obj?
    for _, s in ipairs(self._items) do
        if s._name == name then
            return s
        end
    end
    return nil
end
function Tab.SetIcon(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetIcon", "string")
    end
    self._icon = s
    self:_invalidate()
    return true
end
function Tab.GetIcon(self: Obj): string
    return self._icon
end
function Tab.SetSubtitle(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetSubtitle", "string")
    end
    self._subtitle = s
    self:_invalidate()
    return true
end
function Tab.GetSubtitle(self: Obj): string
    return self._subtitle
end
function Tab.SetBadge(self: Obj, s: string | number?)
    if s ~= nil and type(s) ~= "string" and not U.finite(s) then
        return U.bad(self, "SetBadge", "string, number or nil")
    end
    self._badge = if s == nil then "" else tostring(s)
    self:_invalidate()
    return true
end
function Tab.Select(self: Obj): boolean
    return self._win:_switchTo(self, nil, true)
end
function Tab.IsSelected(self: Obj): boolean
    return self._win._active == self
end
function Tab.Destroy(self: Obj)
    if self._dead then
        return
    end
    clear(self)
    local w = self._win
    if w._active == self then
        w._active = nil
        w._activeSub = nil
    end
    U.remove(w._tabs, self)
    Node.Destroy(self)
end

local function sizeFrom(value: any, view: Vector2, y: number?): Vector2?
    if typeof(value) == "Vector2" then
        if U.finite(value.X) and U.finite(value.Y) then
            return value
        end
    elseif typeof(value) == "UDim2" then
        local a, b = value.X.Scale * view.X + value.X.Offset, value.Y.Scale * view.Y + value.Y.Offset
        if U.finite(a) and U.finite(b) then
            return V2(a, b)
        end
    elseif U.finite(value) and U.finite(y) then
        return V2(value, y :: number)
    end
    return nil
end
function Window._schedule(self: Obj)
    if self._dead or self._pending then
        return
    end
    self._pending = true
    self._scope:Delay("layout", nil, function()
        self._pending = false
        self:_refresh()
    end)
end
function Window._safeView(self: Obj): Vector2
    local a = self._root.AbsoluteSize
    if a.X < 1 or a.Y < 1 then
        local camera = workspace.CurrentCamera
        a = if camera then camera.ViewportSize else V2(1280, 720)
    end
    if Services.Input.OnScreenKeyboardVisible then
        local at = Services.Input.OnScreenKeyboardPosition
        local inset = Services.Gui:GetGuiInset()
        local y = at.Y - self._root.AbsolutePosition.Y - inset.Y
        if y > 60 and y < a.Y then
            a = V2(a.X, y - 5)
        end
    end
    return a
end
function Window._position(self: Obj, newPos: Vector2)
    local m = 7
    local ex = math.max(0, self._view.X - self._renderW - 2 * m)
    local ey = math.max(0, self._view.Y - self._renderH - 2 * m)
    local x = math.floor(math.clamp(newPos.X, m, m + ex) + 0.5)
    local y = math.floor(math.clamp(newPos.Y, m, m + ey) + 0.5)
    self._rootPos = V2(x, y)
    self._mover.Position = Offset(x, y)
end
function Window._responsive(self: Obj)
    if self._dead then
        return
    end
    local a = self:_safeView()
    self._view = a
    local w, t = self, self._theme
    local touch = self._touchOverride
    if touch == nil then
        touch = Services.Input.TouchEnabled
    end
    self._touch = touch
    self._portrait = a.Y > a.X and a.X <= 640
    local s = self._scale
    local req = sizeFrom(self._sizeSpec, a) or SIZE
    if not self._sizeSpec and self._portrait then
        req = V2(req.X, math.min(676, a.Y - 14))
    end
    local width = math.min(math.max(255, req.X), math.max(80, (a.X - 14) / s))
    local height = math.min(math.max(255, req.Y), math.max(112, (a.Y - 14) / s))
    width, height = math.floor(width), math.floor(height)
    self._logical = V2(width, height)
    self._renderW, self._renderH = width * s, height * s
    self._zoom.Scale = s
    self._mover.Size = Offset(width, height)
    local free = V2(math.max(0, a.X - self._renderW - 14), math.max(0, a.Y - self._renderH - 14))
    local pos = sizeFrom(self._positionSpec, a)
    if not pos then
        pos = V2(7 + free.X * self._anchor.X, 7 + free.Y * self._anchor.Y)
    end
    self:_position(pos)
    local drawer = width < 680 or height < 395 or self._portrait
    if not drawer and self._drawerOpen then
        self:_showDrawer(false, true)
    end
    self._drawerMode = drawer
    local split = drawer and width < 530
    local stacked = drawer and (self._portrait or width < 565)
    self._stackHead = stacked
    local head = if split
        then (if touch then 83 else 72)
        elseif touch then math.max(46, t.Spacing.Header)
        else t.Spacing.Header
    local foot = if not self._footerVisible then 0 elseif touch then math.max(44, t.Spacing.Footer) else t.Spacing.Footer
    local gap = if drawer then 12 else t.Spacing.Content
    local left = if drawer then gap else math.clamp(t.Spacing.Rail, 178, width * 0.29)
    local page = if stacked then (if touch then 92 else 79) else math.max(t.Spacing.PageHead, if touch then 70 else 58)
    local body = math.max(1, height - head - foot)
    local gridW = math.max(1, width - left - gap)
    self._headHeight, self._footHeight, self._left, self._bodyHeight = head, foot, left, body
    self._gridWidth = gridW
    self._columns = if not self._portrait and gridW >= (if drawer then 542 else 440) then 2 else 1
    self._searchSplit = split
    local ht = if touch then 44 else 40
    G.rect(self._header, 0, 0, width, head)
    G.rect(self._footer, 0, height - foot, width, foot)
    self._footer.Visible = foot > 0
    G.rect(self._content, left, head, gridW, math.min(page, body))
    G.rect(self._grid, left, head + math.min(page, body), gridW, math.max(1, body - page))
    G.rect(self._scrollShadeTop, 0, 0, gridW - 5, 9)
    self._scrollShadeBottom.Position = UDim2.new(0, 0, 1, -11)
    self._scrollShadeBottom.Size = Offset(gridW - 5, 11)
    self._rail.Visible = not drawer
    G.rect(self._rail, 0, head, left - 8, body)
    self._menu.Visible = drawer
    G.rect(self._menu, 3, 0, if touch then 44 else 36, ht)
    Icon.at(self._menuIcon, self._menu.Size.X.Offset / 2, ht / 2)
    local utility = if touch then 43 else 32
    local endX = width - (if touch then 3 else 10)
    G.rect(self._info, endX - utility, 0, utility, ht)
    G.rect(self._bell, endX - utility * 2, 0, utility, ht)
    for _, slot in ipairs({ { self._infoDisk, self._infoGlyph }, { self._bellDisk, self._bellGlyph } }) do
        local diameter = if touch then 27 else 25
        G.rect(slot[1], (utility - diameter) / 2, (ht - diameter) / 2, diameter, diameter)
        Icon.at(slot[2], diameter / 2, diameter / 2)
    end
    local searchW = if split then width - 24 else math.min(194, width * 0.31)
    local searchX = if split then 12 else endX - utility * 2 - searchW - 6
    local searchH = if touch then 29 else 25
    local searchY = if split then ht + 2 else math.floor((head - searchH) / 2)
    G.rect(self._searchWell, searchX, searchY, searchW, searchH)
    Icon.at(self._mag, 12, searchH / 2)
    local searchHit = if touch then 43 else searchH
    G.rect(self._search, 23, (searchH - searchHit) / 2, math.max(1, searchW - 42), searchHit)
    G.rect(self._searchClear, searchW - 22, 0, 22, searchH)
    Icon.at(self._clearIcon, 10, searchH / 2)
    local start = if drawer then self._menu.Size.X.Offset + 6 else 24
    local stop = if split then endX - utility * 2 else searchX - 5
    G.rect(self._dragHandle, start - 4, 0, math.max(1, stop - start + 4), ht)
    G.rect(self._crumb, start, 0, math.max(1, stop - start), ht)
    G.rect(self._pageTitle, 0, 13, if stacked then gridW else math.max(58, gridW * 0.53), 25)
    G.rect(self._pageSub, 0, 38, if stacked then gridW else math.max(58, gridW * 0.56), 17)
    G.rect(self._empty, 12, 3, gridW - 24, 55)
    self._resize.Visible = self._resizable
    local gripW, gripH = if touch then 34 else 22, if touch then 33 else 19
    G.rect(self._resize, width - gripW, height - gripH, gripW, gripH)
    Icon.at(self._grip, gripW - 8, gripH - 7)
    self:_layoutFooter()
    self:_layoutDrawer()
    self:_refresh()
    self._popup:Refresh()
    self:_positionTip()
    self:_layoutNotifications()
    if self._dialog then
        self._dialog:_layout()
    end
    local edit = Services.Input:GetFocusedTextBox()
    if edit and self._activeSub and edit:IsDescendantOf(self._activeSub._scroll) then
        self:_reveal(self._activeSub, edit)
    end
end

function Window._railCurve(self: Obj, y: number): number
    local t = y / math.max(1, self._bodyHeight)
    return self._left * 0.643 + self._left * 1.11 * (t - 0.40) ^ 2
end
function Window._layoutRail(self: Obj)
    if self._drawerMode then
        return
    end
    local w, t = self, self._theme
    local h = self._bodyHeight
    local from, limit = 4, math.min(h - 13, h * 0.888)
    if self._curveHeight ~= h or self._curveWidth ~= self._left then
        self._curveHeight, self._curveWidth = h, self._left
        for _, seg in ipairs(self._curve) do
            seg:Destroy()
        end
        table.clear(self._curve)
        for i = 0, 27 do
            local a, b = from + (limit - from) * i / 28 - 0.42, from + (limit - from) * (i + 1) / 28 + 0.42
            local mix = math.sin((i + 0.5) / 28 * math.pi)
            self._curve[i + 1] =
                G.line(w._rail, self:_railCurve(a), a, self:_railCurve(b), b, 1.14, t.Accent, 1 - mix * 0.50)
        end
    else
        for _, seg in ipairs(self._curve) do
            seg.BackgroundColor3 = t.Accent
        end
    end
    local tabs = {}
    for _, tab in ipairs(self._sortedTabs) do
        if tab._vis and tab._matched ~= false then
            table.insert(tabs, tab)
        end
    end
    local selected = table.find(tabs, self._active)
    local cyclic = #tabs >= 6
    local anchorY = h * 0.4
    local step = math.min(62, h * 0.141)
    local displayed = {}
    if cyclic then
        for i = -2, 3 do
            displayed[i + 3] = tabs[((selected or 1) + i - 1) % #tabs + 1]
        end
    else
        displayed = tabs
    end
    for _, tab in ipairs(self._sortedTabs) do
        if not U.has(displayed, tab) then
            tab._ui.Visible = false
            tab._railPoint = nil
        end
    end
    local speed = self._navAnimate
    self._navAnimate = false
    local selectedPoint = nil
    for i, tab in ipairs(displayed) do
        local y = anchorY + (i - 3) * step
        local x = self:_railCurve(y) - 31
        local point = V2(x, y)
        local b = tab._ui
        b.Visible = true
        b.Selectable = tab:_enabled()
        local hrow = math.min(43, step - 1)
        b.Size = Offset(x + 22, hrow)
        local dest = Offset(0, y - hrow / 2)
        local prev = tab._railPoint
        tab._railPoint = point
        if speed and prev and math.abs(prev.Y - y) < step * 3.4 then
            Motion.to(self, tab._scope, "nav", b, "Swap", { Position = dest })
        else
            tab._scope:Set("nav", nil)
            b.Position = dest
        end
        local name = if tab._badge ~= "" then tab._name .. " · " .. tab._badge else tab._name
        tab._label.Text = name
        tab._label.TextColor3 = if not tab:_enabled()
            then t.TextDisabled
            elseif tab == self._active then t.TextPrimary
            else t.TextSecondary
        G.rect(tab._label, 3, 0, math.max(1, x - 31), hrow)
        tab._glyph =
            Icon.swap(tab._glyph, tab._icon, if tab == self._active then U.paint(t.Accent) else t.TextSecondary)
        Icon.at(tab._glyph, x, hrow / 2)
        if tab == self._active then
            selectedPoint = point
        end
    end
    self._navPill.Visible = selectedPoint ~= nil
    self._tail.Visible = selectedPoint ~= nil
    if selectedPoint then
        self._navPill.BackgroundColor3 = t.Accent
        self._tail.BackgroundColor3 = t.Accent
        local pill = Offset(selectedPoint.X - 22, selectedPoint.Y - 16.5)
        local dash = Offset(selectedPoint.X + 24, selectedPoint.Y - 2.25)
        if speed then
            Motion.to(self, self._scope, "railPill", self._navPill, "Swap", { Position = pill })
            Motion.to(self, self._scope, "tail", self._tail, "Swap", { Position = dash })
        else
            self._scope:Set("railPill", nil)
            self._scope:Set("tail", nil)
            self._navPill.Position = pill
            self._tail.Position = dash
        end
    end
end
function Window._layoutDrawer(self: Obj)
    if not self._drawer then
        return
    end
    local t = self._theme
    local width = math.min(232, self._logical.X - 34)
    local h = math.max(40, self._logical.Y - self._headHeight)
    self._drawer.Size = Offset(width, h)
    if not self._scope.named.drawer then
        self._drawer.Position = Offset(if self._drawerOpen then 0 else -width, self._headHeight)
    end
    self._drawerShield.Position = Offset(0, self._headHeight)
    self._drawerShield.Size = UDim2.new(1, 0, 0, h)
    G.rect(self._drawerTitle, 16, 7, width - 24, 31)
    G.rect(self._drawerList, 6, 43, width - 10, h - 49)
    local row = if self._touch then 46 else 36
    local y = 0
    for _, tab in ipairs(self._sortedTabs or self._tabs) do
        local b = tab._drawerBtn
        b.Visible = tab._vis and tab._matched ~= false
        if b.Visible then
            local on = tab == self._active
            b.Selectable = tab:_enabled()
            G.rect(b, 0, y, width - 15, row)
            local x = width - 54
            G.rect(tab._drawerSkin, x - 19, (row - 29) / 2, 38, 29)
            tab._drawerSkin.BackgroundColor3 = t.Accent
            tab._drawerSkin.Visible = on
            G.rect(tab._drawerDash, x + 21, (row - 4) / 2, 11, 4)
            tab._drawerDash.BackgroundColor3 = t.Accent
            tab._drawerDash.Visible = on
            tab._drawerLabel.Text = if tab._badge == "" then tab._name else tab._name .. " · " .. tab._badge
            tab._drawerLabel.TextColor3 = if not b.Selectable
                then t.TextDisabled
                elseif on then t.TextPrimary
                else t.TextSecondary
            G.rect(tab._drawerLabel, 5, 0, x - 34, row)
            tab._drawerGlyph =
                Icon.swap(tab._drawerGlyph, tab._icon, if on then U.paint(t.Accent) else tab._drawerLabel.TextColor3)
            Icon.at(tab._drawerGlyph, x, row / 2)
            y += row
        end
    end
    self._drawerList.CanvasSize = Offset(0, y)
    self._drawerList.ScrollBarImageColor3 = t.Accent
    local extent = math.min(h - 54, math.max(63, y))
    if self._drawerCurveH ~= extent or self._drawerCurveW ~= width then
        self._drawerCurveH, self._drawerCurveW = extent, width
        for _, f in ipairs(self._drawerCurve) do
            f:Destroy()
        end
        table.clear(self._drawerCurve)
        if extent > 5 then
            for i = 0, 17 do
                local a, b = i / 18, (i + 1) / 18
                local x1, x2 = width - 18 + 20 * (a - 0.46) ^ 2, width - 18 + 20 * (b - 0.46) ^ 2
                self._drawerCurve[i + 1] = G.line(
                    self._drawer,
                    x1,
                    46 + a * extent - 0.3,
                    x2,
                    46 + b * extent + 0.3,
                    1,
                    t.Accent,
                    1 - 0.44 * math.sin((a + b) * math.pi / 2)
                )
            end
        end
    else
        for _, f in ipairs(self._drawerCurve) do
            f.BackgroundColor3 = t.Accent
        end
    end
end
function Window._showDrawer(self: Obj, on: boolean, immediate: boolean?)
    if self._drawerOpen == on and not immediate then
        return
    end
    if on and not self._drawerMode then
        return
    end
    self._drawerOpen = on
    self._popup:Close()
    self._router:Cancel()
    if self._dead then
        return
    end
    if self._router.capture then
        self._router.capture:CancelCapture()
    end
    self:_hideTip()
    local focused = Services.Input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(self._window) then
        focused:ReleaseFocus(false)
    end
    local width = self._drawer.Size.X.Offset
    if on then
        self._drawer.Visible = true
        self._drawerShield.Visible = true
        self._drawer.Position = Offset(-width, self._headHeight)
    else
        self._drawerShield.Visible = false
    end
    if immediate then
        self._scope:Set("drawer", nil)
        self._drawer.Position = Offset(if on then 0 else -width, self._headHeight)
        self._drawer.Visible = on
    else
        Motion.to(
            self,
            self._scope,
            "drawer",
            self._drawer,
            "Drawer",
            { Position = Offset(if on then 0 else -width, self._headHeight) },
            function()
                if not self._drawerOpen then
                    self._drawer.Visible = false
                end
            end
        )
    end
    if not on and Services.Gui.SelectedObject and Services.Gui.SelectedObject:IsDescendantOf(self._drawer) then
        Services.Gui.SelectedObject = if self._menu.Visible then self._menu else nil
    end
end
function Window._layoutStrip(self: Obj, animate: boolean?)
    local t = self._theme
    local x = 0
    local width = self._gridWidth
    local buttonHeight = if self._touch then 44 else 31
    local pillH = if self._touch then 24 else 22
    local active = self._active
    local found = nil
    if active then
        for _, sub in ipairs(U.order(active._items)) do
            local b = sub._ui
            sub._label.Text = sub._name
            b.Visible = sub._vis and sub._matched ~= false
            b.Selectable = sub:_enabled()
            if b.Visible then
                local size = math.max(if self._touch then 50 else 45, U.wh(sub._name, t.Typography.Chrome).X + 22)
                G.rect(b, x, 0, size, buttonHeight)
                x += size + 3
                local isSelected = sub == self._activeSub
                sub._label.TextColor3 = if not sub:_enabled()
                    then t.TextDisabled
                    elseif isSelected then U.paint(t.AccentMuted)
                    else t.TextSecondary
                if isSelected then
                    found = sub
                end
            end
        end
    end
    local worldWidth = if self._stackHead then width else math.floor(width * 0.49)
    local stripW = math.min(math.max(1, x), worldWidth)
    G.rect(
        self._strip,
        if self._stackHead then 0 else width - stripW,
        if self._stackHead then 49 else (if self._touch then 11 else 17),
        stripW,
        buttonHeight
    )
    self._strip.CanvasSize = Offset(x, 0)
    self._strip.ScrollingEnabled = x > stripW
    self._strip.Visible = x > 0
    self._subPill.Visible = found ~= nil
    self._subPill.BackgroundColor3 = t.AccentMuted
    if found then
        local pill = Offset(found._ui.Position.X.Offset, (buttonHeight - pillH) / 2)
        local size = Offset(found._ui.Size.X.Offset, pillH)
        if animate then
            Motion.to(self, self._scope, "subpill", self._subPill, "Swap", { Position = pill, Size = size })
        else
            self._scope:Set("subpill", nil)
            self._subPill.Position = pill
            self._subPill.Size = size
        end
        local sx = self._strip.CanvasPosition.X
        if pill.X.Offset < sx then
            sx = pill.X.Offset
        end
        if pill.X.Offset + size.X.Offset > sx + stripW then
            sx = pill.X.Offset + size.X.Offset - stripW
        end
        self._strip.CanvasPosition = V2(math.clamp(sx, 0, math.max(0, x - stripW)), 0)
    else
        self._strip.CanvasPosition = V2(0, 0)
    end
end
function Window._eligible(self: Obj, tab: Obj?): boolean
    return tab ~= nil and not tab._dead and tab._win == self and tab:_enabled() and tab._matched ~= false
end
function Window._chooseSub(self: Obj, tab: Obj): Obj?
    local function okay(sub)
        return sub and not sub._dead and sub:_enabled() and sub._matched ~= false
    end
    if okay(tab._current) then
        return tab._current
    end
    for _, sub in ipairs(U.order(tab._items)) do
        if okay(sub) then
            return sub
        end
    end
    return nil
end
function Window._switchTo(self: Obj, tab: Obj, sub: Obj?, animate: boolean?, deferLayout: boolean?): boolean
    if not self:_eligible(tab) or (sub and (sub._tab ~= tab or not sub:_enabled() or sub._matched == false)) then
        return false
    end
    local target = sub or self:_chooseSub(tab)
    local swap = tab ~= self._active or target ~= self._activeSub
    if swap then
        self._popup:Close()
        self._router:Cancel()
        if self._dead then
            return false
        end
        if self._router.capture then
            self._router.capture:CancelCapture()
        end
        self:_hideTip()
        local prev = self._activeSub
        if prev and not prev._dead then
            local focused = Services.Input:GetFocusedTextBox()
            if focused and focused:IsDescendantOf(prev._scroll) then
                focused:ReleaseFocus(false)
            end
            if Services.Gui.SelectedObject and Services.Gui.SelectedObject:IsDescendantOf(prev._scroll) then
                Services.Gui.SelectedObject = nil
            end
            prev._scroll.Visible = false
            prev._scroll.Position = Offset(0, 0)
        end
        local oldTab = self._active
        if oldTab and oldTab ~= tab then
            for _, s in ipairs(oldTab._items) do
                s._ui.Visible = false
            end
        end
        self._navAnimate = animate and oldTab ~= tab
        self._active, self._activeSub = tab, target
        tab._current = target
        if target then
            target._scroll.Visible = true
        end
    end
    if not deferLayout then
        self:_refreshPage(swap and animate == true)
    end
    return true
end
function Window._scrollAffordance(self: Obj, sub: Obj?)
    local scroll = sub and sub._scroll
    self._scrollShadeTop.Visible = scroll ~= nil and scroll.CanvasPosition.Y > 2
    self._scrollShadeBottom.Visible = scroll ~= nil
        and scroll.AbsoluteCanvasSize.Y - scroll.CanvasPosition.Y - scroll.AbsoluteSize.Y > 2
end
function Window._repaintActive(self: Obj)
    local sub = self._activeSub
    if not sub or sub._paintRevision == self._themeRevision then
        return
    end
    sub._paintRevision = self._themeRevision
    local function repaint(holder)
        for _, node in ipairs(holder._items) do
            node:_repaint(false)
            if node._items then
                repaint(node)
            end
        end
    end
    repaint(sub)
end
function Window._refreshPage(self: Obj, animate: boolean?)
    local tab, sub = self._active, self._activeSub
    self._crumb.Text = self._breadcrumb .. "  /  " .. (tab and tab._name or self._title)
    self._pageTitle.Text = if tab then tab._name else self._title
    self._pageSub.Text = if self._query ~= ""
        then ("%d matching %s"):format(self._results, if self._results == 1 then "card" else "cards")
        elseif tab then tab._subtitle
        else ""
    self._empty.Text = if self._query ~= "" then "No matching settings." else "No modules on this page."
    self._empty.Visible = sub == nil
    self:_repaintActive()
    if sub then
        sub._scroll.ScrollBarImageColor3 = self._theme.Accent
        sub:_layout()
    end
    self:_scrollAffordance(sub)
    self:_layoutStrip(animate)
    self:_layoutRail()
    if self._drawerMode then
        self:_layoutDrawer()
    end
    if sub and animate and self._shown then
        sub._scroll.Position = Offset(0, 4)
        self._wash.BackgroundTransparency = 0.76
        self._wash.Visible = true
        Motion.to(self, self._scope, "page", sub._scroll, "Swap", { Position = Offset(0, 0) })
        Motion.to(self, self._scope, "fade", self._wash, "Swap", { BackgroundTransparency = 1 }, function()
            self._wash.Visible = false
        end)
    end
end
function Window._searchUpdate(self: Obj)
    self._batchSearch = true
    local words = self._terms
    local filtering = #words > 0
    local total = 0
    for _, tab in ipairs(self._sortedTabs) do
        local tabMatched = not filtering
        local prefix = tab._name .. " " .. tab._subtitle .. " " .. tab._aliases
        for _, sub in ipairs(tab._items) do
            local subMatched = not filtering
            local path = prefix .. " " .. sub._name .. " " .. sub._aliases
            for _, card in ipairs(sub._items) do
                local eligible = tab._vis and sub._vis and card._vis
                local matched, nested = card:_find(path, words)
                card._filtered = eligible and matched
                if eligible and matched then
                    subMatched = true
                    tabMatched = true
                    total += 1
                end
                local force = eligible and matched and nested or false
                if card._forceExpand ~= force then
                    card._forceExpand = force
                    card:_target(false)
                end
            end
            sub._matched = subMatched
        end
        tab._matched = tabMatched
    end
    self._results = total
    self._batchSearch = false
end
function Window._refresh(self: Obj)
    if self._dead or not self._gridWidth then
        return
    end
    self._layoutRevision += 1
    self._sortedTabs = U.order(self._tabs)
    self:_searchUpdate()
    local tab = self._active
    local restore = self._restoreSearch
    self._restoreSearch = nil
    if restore and self:_eligible(restore.tab) then
        tab = restore.tab
    end
    if not self:_eligible(tab) then
        tab = nil
        for _, choice in ipairs(self._sortedTabs) do
            if self:_eligible(choice) then
                tab = choice
                break
            end
        end
    end
    if tab then
        local sub = restore and restore.sub
        if sub and (sub._dead or sub._tab ~= tab or not sub:_enabled()) then
            sub = nil
        end
        self:_switchTo(tab, sub, false, true)
    else
        if self._activeSub then
            self._activeSub._scroll.Visible = false
        end
        if self._active then
            for _, s in ipairs(self._active._items) do
                s._ui.Visible = false
            end
        end
        self._active, self._activeSub = nil, nil
    end
    self:_refreshPage(false)
    if restore then
        for sub, pos in pairs(restore.scrolls) do
            if not sub._dead then
                sub._scroll.CanvasPosition = pos
            end
        end
    end
    self._popup:Refresh()
    local lease = self._router.owner
    if lease and lease.who._interactive and not lease.who:_interactive() then
        self._router:Cancel()
    end
end
function Window.SetSearch(self: Obj, text: string)
    if type(text) ~= "string" then
        return U.bad(self, "SetSearch", "string")
    end
    text = U.cap(text, 150)
    if self._search.Text ~= text then
        self._search.Text = text
    end
    local q = U.normalize(text)
    self._searchClear.Visible = text ~= ""
    if q == self._query then
        return true
    end
    if q ~= "" and self._query == "" then
        local scrolls = {}
        for _, tab in ipairs(self._tabs) do
            for _, sub in ipairs(tab._items) do
                scrolls[sub] = sub._scroll.CanvasPosition
            end
        end
        self._searchOrigin = { tab = self._active, sub = self._activeSub, scrolls = scrolls }
    elseif q == "" then
        self._restoreSearch = self._searchOrigin
        self._searchOrigin = nil
    end
    self._query = q
    self._terms = U.words(q)
    self._popup:Close()
    self:_refresh()
    return true
end
function Window.GetSearch(self: Obj): string
    return self._search.Text
end
function Window._revealExpansion(self: Obj, card: Obj)
    local sub = card._sub
    if card._dead or card._sub ~= self._activeSub or not card._want or not card._layoutY then
        return
    end
    local height = self._grid.AbsoluteSize.Y
    if height < 8 then
        return
    end
    local top = card._layoutY * self._scale
    local h = (card._headHeight + card._bodyHeight) * self._scale
    local old = sub._scroll.CanvasPosition.Y
    local at = old
    if h > height - 14 then
        if top < old or top + h > old + height then
            at = top - 5
        end
    elseif top < old + 4 then
        at = top - 6
    elseif top + h > old + height - 6 then
        at = top + h - height + 7
    end
    local value = math.clamp(at, 0, math.max(0, sub._scroll.AbsoluteCanvasSize.Y - height))
    if math.abs(value - old) > 1 then
        Motion.to(self, sub._scope, "scrollToCard", sub._scroll, "Swap", { CanvasPosition = V2(0, value) })
    end
end
function Window._reveal(self: Obj, sub: Obj, gui: GuiObject, height: number?)
    if self._dead or sub ~= self._activeSub then
        return
    end
    local view = sub._scroll
    local y = gui.AbsolutePosition.Y - view.AbsolutePosition.Y
    local h = height or gui.AbsoluteSize.Y
    local visible = view.AbsoluteSize.Y
    if visible < 2 then
        return
    end
    local desired = nil
    if y < 3 then
        desired = view.CanvasPosition.Y + y - 6
    elseif y + math.min(h, visible - 10) > visible - 6 then
        desired = view.CanvasPosition.Y + y + math.min(h, visible - 10) - visible + 7
    end
    if desired then
        view.CanvasPosition = V2(0, math.max(0, desired))
    end
end
function Window.AddTab(self: Obj, raw: TabOptions | string): Obj
    local cfg = if type(raw) == "string" then { Name = raw } else U.opt(raw)
    local t = self._theme
    local b = G.button(self._rail, "NavigationItem", 3)
    local tab = initNode(Tab, self, nil, cfg, b)
    tab._items = {}
    tab._subtitle = U.str(cfg.Subtitle, cfg.Description)
    tab._icon = U.str(cfg.Icon, "dot")
    tab._badge = if cfg.Badge == nil then "" else tostring(cfg.Badge)
    tab._label = G.text(b, "TabName", tab._name, t.Typography.Chrome, t.TextSecondary, { TextXAlignment = Right })
    tab._glyph = Icon.new(b, tab._icon, 14, t.TextSecondary)
    tab._drawerBtn = G.button(self._drawerList, "DrawerItem", 3)
    tab._drawerSkin = G.surface(tab._drawerBtn, "SelectedGlyphPill", t.Accent, 0, 17)
    tab._drawerDash = G.surface(tab._drawerBtn, "SelectionTail", t.Accent, 0, 4)
    tab._drawerGlyph = Icon.new(tab._drawerBtn, tab._icon, 14, t.TextSecondary, 2)
    tab._drawerLabel = G.text(
        tab._drawerBtn,
        "TabName",
        tab._name,
        t.Typography.Control,
        t.TextSecondary,
        { ZIndex = 2, TextXAlignment = Right }
    )
    tab._scope:Add(function()
        tab._drawerBtn:Destroy()
    end)
    table.insert(self._tabs, tab)
    self._nodes[tab] = true
    self._router:Action(tab._scope, b, function()
        tab:Select()
    end, function()
        return tab:_enabled() and not self._drawerMode
    end)
    self._router:Action(tab._scope, tab._drawerBtn, function()
        tab:Select()
        self:_showDrawer(false)
    end, function()
        return tab:_enabled() and self._drawerOpen
    end)
    tab:SetTooltip(tab._tip)
    if not self._active and self:_eligible(tab) then
        self:_switchTo(tab, nil, false, true)
    end
    self:_schedule()
    return tab
end
function Window.GetTabs(self: Obj): { Obj }
    return U.order(self._tabs)
end
function Window.GetTab(self: Obj, name: string): Obj?
    for _, tab in ipairs(self._tabs) do
        if tab._name == name then
            return tab
        end
    end
    return nil
end
function Window.SelectTab(self: Obj, value: any): boolean
    local tab = if type(value) == "string" then self:GetTab(value) else value
    if type(tab) ~= "table" or tab._win ~= self or tab._items == nil or not U.has(self._tabs, tab) then
        return false
    end
    return tab:Select()
end
function Window.GetSelectedTab(self: Obj): Obj?
    return self._active
end
function Window.GetSelectedSubTab(self: Obj): Obj?
    return self._activeSub
end
function Window.SetTitle(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetTitle", "string")
    end
    self._title = s
    self:_refreshPage(false)
    return true
end
function Window.GetTitle(self: Obj): string
    return self._title
end
function Window.GetInstance(self: Obj): ScreenGui
    return self._gui
end
function Window.IsDestroyed(self: Obj): boolean
    return self._dead == true
end
function Window.SetVisible(self: Obj, v: boolean)
    if type(v) ~= "boolean" then
        return U.bad(self, "SetVisible", "boolean")
    end
    if self._shown == v then
        return true
    end
    self._shown = v
    if not v then
        self._popup:Close()
        self:_showDrawer(false, true)
        if self._dead then
            return false
        end
        self._router:Cancel()
        if self._dead then
            return false
        end
        self._router:_releaseKeys()
        if self._dead then
            return false
        end
        if self._router.capture then
            self._router.capture:CancelCapture()
        end
        if self._dialog then
            self._dialog:Close()
        end
        self:_hideTip()
        local f = Services.Input:GetFocusedTextBox()
        if f and f:IsDescendantOf(self._gui) then
            f:ReleaseFocus(false)
        end
        if Services.Gui.SelectedObject and Services.Gui.SelectedObject:IsDescendantOf(self._gui) then
            Services.Gui.SelectedObject = nil
        end
    end
    if self._dead then
        return false
    end
    self._gui.Enabled = v
    if v then
        self:_responsive()
    end
    return true
end
function Window.IsVisible(self: Obj): boolean
    return self._shown
end
function Window.Show(self: Obj)
    return self:SetVisible(true)
end
function Window.Hide(self: Obj)
    return self:SetVisible(false)
end
function Window.Toggle(self: Obj)
    return self:SetVisible(not self._shown)
end
function Window.SetDraggable(self: Obj, b: boolean)
    if type(b) ~= "boolean" then
        return U.bad(self, "SetDraggable", "boolean")
    end
    self._draggable = b
    if not b and self._router.owner and self._router.owner.cfg.windowDrag then
        self._router:Cancel()
    end
    return true
end
function Window.SetResizable(self: Obj, b: boolean)
    if type(b) ~= "boolean" then
        return U.bad(self, "SetResizable", "boolean")
    end
    self._resizable = b
    self._resize.Visible = b
    if not b and self._router.owner and self._router.owner.cfg.windowResize then
        self._router:Cancel()
    end
    return true
end
function Window.SetScale(self: Obj, s: number)
    if not U.finite(s) or s < 0.7 or s > 1.7 then
        return U.bad(self, "SetScale", "scale in .7..1.7")
    end
    self._router:Cancel()
    if self._dead then
        return false
    end
    self._scale = s
    self:_responsive()
    return true
end
function Window.GetScale(self: Obj): number
    return self._scale
end
function Window.SetSize(self: Obj, v: any, y: number?)
    local size = sizeFrom(v, self._view, y)
    if not size or size.X <= 0 or size.Y <= 0 then
        return U.bad(self, "SetSize", "positive Vector2, UDim2, or width and height")
    end
    self._sizeSpec = if typeof(v) == "UDim2" then v else size
    self:_responsive()
    return true
end
function Window.GetSize(self: Obj): Vector2
    return self._logical
end
function Window.SetPosition(self: Obj, v: any, y: number?)
    local pos = sizeFrom(v, self._view, y)
    if not pos then
        return U.bad(self, "SetPosition", "Vector2, UDim2, or x and y")
    end
    self._positionSpec = if typeof(v) == "UDim2" then v else pos
    self:_position(pos)
    self._popup:Refresh()
    self:_positionTip()
    return true
end
function Window.GetPosition(self: Obj): Vector2
    return self._rootPos
end
function Window.SetAnimationSpeed(self: Obj, m: number)
    if not U.finite(m) or m < 0 or m > 12 then
        return U.bad(self, "SetAnimationSpeed", "multiplier in 0..12")
    end
    self._speed = m
    return true
end
function Window.GetAnimationSpeed(self: Obj): number
    return self._speed
end
function Window.SetAccent(self: Obj, c: Color3)
    if typeof(c) ~= "Color3" then
        return U.bad(self, "SetAccent", "Color3")
    end
    if c == self._theme.Accent then
        return true
    end
    T.accent(c, self._theme)
    self._themeRevision += 1
    self._searchStroke.Color = c
    self._focusStroke.Color = c
    self._navPill.BackgroundColor3 = c
    self._tail.BackgroundColor3 = c
    self._subPill.BackgroundColor3 = self._theme.AccentMuted
    for _, f in ipairs(self._curve) do
        f.BackgroundColor3 = c
    end
    if self._active then
        Icon.color(self._active._glyph, U.paint(c))
    end
    if self._activeSub then
        self._activeSub._label.TextColor3 = U.paint(self._theme.AccentMuted)
        self._activeSub._scroll.ScrollBarImageColor3 = c
    end
    self:_repaintActive()
    if self._drawerMode then
        self:_layoutDrawer()
    end
    for _, n in ipairs(self._toasts) do
        n:_paint()
    end
    if self._dialog then
        self._dialog:_paint()
    end
    return true
end
function Window.GetAccent(self: Obj): Color3
    return self._theme.Accent
end
function Window.GetTheme(self: Obj): Obj
    local result = table.clone(self._theme)
    for k in pairs(T.keys) do
        result[k] = table.clone(result[k])
    end
    return result
end

function Window._hideTip(self: Obj)
    self._scope:Set("hint", nil)
    self._hintPress = nil
    self._tipAnchor = nil
    self._tipOwner = nil
    if self._tooltip then
        self._tooltip.Visible = false
    end
end
function Window._positionTip(self: Obj)
    if not self._tipAnchor or not self._tooltip.Visible then
        return
    end
    local anchor = self._tipAnchor
    if not anchor.Parent or not anchor.Visible then
        self:_hideTip()
        return
    end
    local p, s = anchor.AbsolutePosition - self._root.AbsolutePosition, anchor.AbsoluteSize
    if not U.overlap(p, s, V2(0, 0), self._view) then
        self:_hideTip()
        return
    end
    local width, height = self._tipSize.X, self._tipSize.Y
    local x = math.clamp(p.X, 7, math.max(7, self._view.X - width - 7))
    local y = p.Y + s.Y + 7
    if y + height > self._view.Y - 7 then
        y = p.Y - height - 7
    end
    G.rect(self._tooltip, x, math.clamp(y, 7, math.max(7, self._view.Y - height - 7)), width, height)
end
function Window._hint(self: Obj, node: Obj, anchor: GuiObject): boolean
    if
        self._dead
        or not self._shown
        or node._dead
        or not node._vis
        or node._tip == ""
        or self._popup.opened
        or self._dialog
        or self._router.owner
    then
        return false
    end
    if not anchor.Parent or not anchor.Visible then
        return false
    end
    local font = self._theme.Typography.Body
    local width = math.clamp(U.wh(node._tip, font).X + 18, 66, math.max(66, math.min(self._view.X - 14, 260)))
    local height = math.clamp(U.wh(node._tip, font, width - 18).Y + 14, 27, 94)
    self._tipSize = V2(width, height)
    self._tipOwner, self._tipAnchor = node, anchor
    self._tipText.Text = node._tip
    self._tooltip.Visible = true
    self:_positionTip()
    return true
end
function Window._attachTip(self: Obj, node: Obj, anchor: GuiObject)
    node._scope:Set("tooltip", nil)
    if self._tipOwner == node then
        self:_hideTip()
    end
    if node._tip == "" then
        return
    end
    local bag = Scope.new()
    node._scope:Set("tooltip", function()
        bag:Destroy()
        if self._tipOwner == node or (self._hintPress and self._hintPress.node == node) then
            self:_hideTip()
        end
    end)
    bag:Connect(anchor.MouseEnter, function()
        if self._touch then
            return
        end
        self:_hideTip()
        self._tipOwner = node
        self._scope:Delay("hint", 0.4, function()
            self:_hint(node, anchor)
        end)
    end)
    bag:Connect(anchor.MouseLeave, function()
        if self._tipOwner == node and not self._hintPress then
            self:_hideTip()
        end
    end)
    bag:Connect(anchor.InputBegan, function(input)
        if input.UserInputType ~= Enum.UserInputType.Touch or self._router.owner then
            return
        end
        self:_hideTip()
        local press = { node = node, input = input, from = U.point(input), fired = false }
        self._hintPress = press
        self._scope:Delay("hint", 0.53, function()
            if self._hintPress == press and self:_hint(node, anchor) then
                press.fired = true
                self._suppressTap = { input = input, ui = anchor, untilTime = os.clock() + 60 }
            end
        end)
    end)
    for _, key in ipairs({ "AbsolutePosition", "AbsoluteSize" }) do
        bag:Connect(anchor:GetPropertyChangedSignal(key), function()
            if self._tipAnchor == anchor then
                self:_positionTip()
            end
        end)
    end
end

function Window.SetFooterLinks(self: Obj, links: { FooterLink }?)
    if links ~= nil and not U.array(links) then
        return U.bad(self, "SetFooterLinks", "array of footer link records")
    end
    for _, item in ipairs(links or {}) do
        if
            type(item) ~= "table"
            or type(item.Name) ~= "string"
            or (item.Callback ~= nil and type(item.Callback) ~= "function")
        then
            return U.bad(self, "SetFooterLinks", "Name and optional Callback")
        end
    end
    self._scope:Set("footer", nil)
    local scope = Scope.new()
    self._scope:Set("footer", function()
        scope:Destroy()
    end)
    self._links = {}
    local t = self._theme
    for _, item in ipairs(links or {}) do
        local b = G.button(self._footerScroll, "FooterLink")
        local lbl = G.text(b, "LinkName", item.Name, t.Typography.Chrome, t.TextSecondary)
        local glyph = Icon.new(b, U.str(item.Icon, "right"), 11, t.TextSecondary)
        local link = { item = table.clone(item), b = b, lbl = lbl, glyph = glyph }
        table.insert(self._links, link)
        scope:Add(function()
            b:Destroy()
        end)
        self._router:Action(scope, b, function()
            U.call(link.item.Callback)
        end, function()
            return self._footerVisible
        end)
        scope:Connect(b.MouseEnter, function()
            lbl.TextColor3 = self._theme.Accent
            Icon.color(glyph, self._theme.Accent)
        end)
        scope:Connect(b.MouseLeave, function()
            lbl.TextColor3 = t.TextSecondary
            Icon.color(glyph, t.TextSecondary)
        end)
        if type(item.Tooltip) == "string" then
            local tips = Scope.new()
            scope:Add(function()
                tips:Destroy()
            end)
            self:_attachTip({ _scope = tips, _tip = item.Tooltip, _vis = true }, b)
        end
    end
    self:_layoutFooter()
    return true
end
function Window._layoutFooter(self: Obj)
    if not self._logical then
        return
    end
    local width = self._logical.X
    local h = self._footHeight
    local x = 0
    local right = if self._version ~= ""
        then math.min(85, U.wh(self._version, self._versionLabel.TextSize).X + 13)
        else 0
    local left = if self._drawerMode then 10 else 24
    local maxW = math.max(1, width - right - left - 13)
    G.rect(self._footerScroll, left, 0, maxW, h)
    for _, link in ipairs(self._links) do
        local labelW = math.min(125, U.wh(link.lbl.Text, link.lbl.TextSize).X + 7)
        local w = math.max(if self._touch then 44 else 34, labelW + 20)
        G.rect(link.b, x, 0, w, h)
        Icon.at(link.glyph, 8, h / 2)
        G.rect(link.lbl, 19, 0, w - 19, h)
        x += w + (if self._touch then 8 else 24)
    end
    self._footerScroll.CanvasSize = Offset(x, 0)
    self._footerScroll.ScrollingEnabled = x > maxW
    self._versionLabel.Text = self._version
    G.rect(self._versionLabel, width - right - 12, 0, right, h)
end
function Window.SetFooterVisible(self: Obj, b: boolean)
    if type(b) ~= "boolean" then
        return U.bad(self, "SetFooterVisible", "boolean")
    end
    self._footerVisible = b
    self:_responsive()
    return true
end
function Window.SetVersion(self: Obj, s: string)
    if type(s) ~= "string" then
        return U.bad(self, "SetVersion", "string")
    end
    self._version = s
    self:_layoutFooter()
    return true
end
function Window.GetVersion(self: Obj): string
    return self._version
end

local Codec = {}
function Codec.encode(value: any, depth: number): any
    if depth > 8 then
        error("configuration value is nested too deeply")
    end
    local kind = typeof(value)
    if value == nil then
        return { Tag = "None" }
    end
    if kind == "Color3" then
        return { Tag = "Color3", R = value.R, G = value.G, B = value.B }
    end
    if kind == "EnumItem" then
        return { Tag = "EnumItem", Enum = tostring(value.EnumType):sub(6), Name = value.Name }
    end
    if kind == "table" then
        local out = {}
        for k, v in pairs(value) do
            out[k] = Codec.encode(v, depth + 1)
        end
        return { Tag = if U.array(value) then "Array" else "Record", Data = out }
    end
    if U.scalar(value) then
        return value
    end
    error("unsupported config value")
end
function Codec.decode(v: any, depth: number): (boolean, any)
    if depth > 8 then
        return false, nil
    end
    if typeof(v) == "Color3" or U.scalar(v) or v == nil then
        return true, v
    end
    if type(v) ~= "table" then
        return false, nil
    end
    local tag = v.Tag
    if tag == "None" then
        return true, nil
    end
    if tag == "Color3" then
        for _, n in ipairs({ v.R or false, v.G or false, v.B or false }) do
            if not U.finite(n) or n < 0 or n > 1 then
                return false, nil
            end
        end
        return true, Color3.new(v.R, v.G, v.B)
    end
    if tag == "EnumItem" then
        if type(v.Enum) ~= "string" or type(v.Name) ~= "string" then
            return false, nil
        end
        local ok, e = pcall(function()
            return (Enum :: any)[v.Enum][v.Name]
        end)
        return ok and typeof(e) == "EnumItem", e
    end
    if tag ~= nil and tag ~= "Array" and tag ~= "Record" then
        return false, nil
    end
    local src = if tag == nil then v else v.Data
    if type(src) ~= "table" or (tag == "Array" and not U.array(src)) then
        return false, nil
    end
    local out = {}
    local count = 0
    for key, val in pairs(src) do
        count += 1
        if count > 10000 or (type(key) ~= "string" and (type(key) ~= "number" or key < 1 or key % 1 ~= 0)) then
            return false, nil
        end
        local ok, data = Codec.decode(val, depth + 1)
        if not ok then
            return false, nil
        end
        out[key] = data
    end
    return true, out
end
function Window.GetFlag(self: Obj, key: string): any
    local c = self._flags[key]
    return if c then c:GetValue() else nil
end
function Window.SetFlag(self: Obj, key: string, v: any, silent: boolean?)
    local c = self._flags[key]
    if not c then
        return U.bad(self, "SetFlag", "registered flag name")
    end
    return c:SetValue(v, silent)
end
function Window.GetFlags(self: Obj): Obj
    local out = {}
    for key, c in pairs(self._flags) do
        out[key] = c:GetValue()
    end
    return out
end
function Window.ExportConfig(self: Obj, json: boolean?): any
    local values = {}
    for id, c in pairs(self._flags) do
        values[id] = Codec.encode(c:GetValue(), 0)
    end
    local out = { Version = 1, Flags = values }
    if json then
        return Services.Http:JSONEncode(out)
    end
    return out
end
function Window.ImportConfig(self: Obj, input: any, raw: any): (boolean, Obj)
    local options = U.opt(raw)
    local result: Obj = { Applied = 0, Changed = 0, Rejected = {}, Unknown = {} }
    if type(input) == "string" then
        local ok, t = pcall(function()
            return Services.Http:JSONDecode(input)
        end)
        if not ok then
            result.Error = "Invalid JSON"
            return false, result
        end
        input = t
    end
    if type(input) ~= "table" or (input.Version ~= nil and (input.Version ~= 1 or type(input.Flags) ~= "table")) then
        result.Error = "Expected a flags table or NeonUI config Version 1"
        return false, result
    end
    local flags = if input.Version == 1 then input.Flags else input
    local pending = {}
    for id, rawValue in pairs(flags) do
        local c = self._flags[id]
        if not c then
            table.insert(result.Unknown, tostring(id))
        else
            local decoded, v = Codec.decode(rawValue, 0)
            local ok, normalized = false, nil
            if decoded and not c._dead then
                ok, normalized = c._validate(c, v)
            end
            if ok then
                table.insert(pending, { c = c, v = normalized, id = id })
            else
                result.Rejected[id] = "Invalid value"
            end
        end
    end
    if self._dead or (options.Atomic == true and (next(result.Rejected) ~= nil or #result.Unknown > 0)) then
        return false, result
    end
    table.sort(pending, function(a, b)
        return a.id < b.id
    end)
    local changed = {}
    for _, entry in ipairs(pending) do
        if self._flags[entry.id] == entry.c and not entry.c._dead then
            local ok, did = entry.c:_commit(entry.v, true, false)
            if ok then
                result.Applied += 1
            end
            if did then
                table.insert(changed, entry.c)
                result.Changed += 1
            end
        end
    end
    if options.Silent ~= true then
        for _, c in ipairs(changed) do
            if not c._dead then
                c:_emit()
            end
        end
    end
    return next(result.Rejected) == nil and (options.Strict ~= true or #result.Unknown == 0), result
end

local Context = Class.make()
function Context.SetItems(self: Obj, items: { Obj })
    if not U.array(items) then
        return U.bad(self, "SetItems", "array of context actions")
    end
    local cooked = {}
    for _, e in ipairs(items) do
        if type(e) ~= "table" or type(e.Name) ~= "string" then
            return U.bad(self, "SetItems", "actions with Name")
        end
        table.insert(cooked, table.clone(e))
    end
    self._items = cooked
    if self:IsOpen() then
        self:Close()
        self:Open()
    end
    return true
end
function Context.IsOpen(self: Obj): boolean
    return self._win._popup:Is(self)
end
function Context.Close(self: Obj)
    return self._win._popup:Close(self)
end
function Context.Toggle(self: Obj)
    if self:IsOpen() then
        return self:Close()
    end
    return self:Open()
end
function Context.IsDestroyed(self: Obj): boolean
    return self._dead == true
end
function Context.Open(self: Obj, anchor: any): boolean
    if anchor ~= nil then
        if type(anchor) == "table" and anchor.GetInstance then
            anchor = anchor:GetInstance()
        end
        if typeof(anchor) ~= "Instance" or not anchor:IsA("GuiObject") then
            return U.bad(self, "Open", "a GuiObject or controller anchor")
        end
        self._anchor = anchor
    end
    if self:IsOpen() then
        return true
    end
    local w, t = self._win, self._win._theme
    if not self._anchor or #self._items < 1 then
        return false
    end
    local row = if w._touch then 44 else 26
    local panel = w._popup:Open(self, self._anchor, self._width, 8 + math.min(#self._items, 7) * row)
    if not panel then
        return false
    end
    local sc = G.scroll(panel.body, "Actions")
    G.fill(sc, 5, 4, -9, -8)
    sc.CanvasSize = Offset(0, #self._items * row)
    sc.ScrollBarImageColor3 = t.Accent
    for i, e in ipairs(self._items) do
        local b = G.button(sc, "Action")
        b.Position = Offset(0, (i - 1) * row)
        b.Size = UDim2.new(1, -4, 0, row)
        b.Selectable = e.Disabled ~= true
        local x = 8
        if e.Icon then
            local glyph = Icon.new(b, e.Icon, 12, t.Accent)
            Icon.at(glyph, 11, row / 2)
            x = 24
        end
        local label =
            G.text(b, "ActionName", e.Name, t.Typography.Body, if e.Disabled then t.TextDisabled else t.TextPrimary)
        G.fill(label, x, 0, -x - 5, 0)
        w._router:Action(panel.scope, b, function()
            self:Close()
            U.call(e.Callback, self, e)
        end, function()
            return not e.Disabled
        end)
    end
    return true
end
function Context.Destroy(self: Obj)
    if self._dead then
        return
    end
    self:Close()
    self._dead = true
    self._win._contexts[self] = nil
    self._anchor = nil
    table.clear(self._items)
end
function Window.CreateContextMenu(self: Obj, anchor: any, items: { Obj }?): Obj
    local menu: Obj = setmetatable({ _win = self, _items = {}, _width = 172 }, Context) :: any
    if type(anchor) == "table" and anchor.GetInstance then
        anchor = anchor:GetInstance()
    end
    if typeof(anchor) == "Instance" and anchor:IsA("GuiObject") then
        menu._anchor = anchor
    end
    if items then
        menu:SetItems(items)
    end
    self._contexts[menu] = true
    return menu
end

local Toast = Class.make()
function Toast.IsDestroyed(self: Obj): boolean
    return self._dead == true
end
function Toast._paint(self: Obj)
    local t = self._win._theme
    self.mark.BackgroundColor3 = stateColor(t, self._state, t.Accent)
    Icon.color(self.picture, self.mark.BackgroundColor3)
end
function Toast.Close(self: Obj)
    if self._dead then
        return
    end
    local w = self._win
    self._dead = true
    U.remove(w._toasts, self)
    U.remove(w._toastQueue, self)
    self._scope:Destroy()
    if not w._dead then
        w:_drainToasts()
    end
end
Toast.Destroy = Toast.Close
function Window._layoutNotifications(self: Obj)
    local y = self._view.Y - 9
    for i = #self._toasts, 1, -1 do
        local n = self._toasts[i]
        local width = math.max(100, math.min(280, self._view.X - 18))
        local h = math.max(
            if self._touch then 52 else 43,
            math.min(89, U.wh(n._text, self._theme.Typography.Small, width - 60).Y + 34)
        )
        y -= h
        G.rect(n._ui, self._view.X - width - 9, y, width, h)
        G.rect(n.mark, 0, 8, 2, h - 16)
        G.rect(n.title, 33, 4, width - 69, 19)
        G.rect(n.message, 33, 24, width - 67, h - 27)
        G.rect(n.dismiss, width - 34, 0, 34, h)
        Icon.at(n.cross, 17, h / 2)
        Icon.at(n.picture, 17, 16)
        n._ui.Visible = y >= 5
        y -= 7
    end
end
function Window._drainToasts(self: Obj)
    local t = self._theme
    while #self._toasts < 3 and #self._toastQueue > 0 do
        local n = table.remove(self._toastQueue, 1)
        if not n._dead then
            table.insert(self._toasts, n)
            n._ui = G.frame(self._noticeLayer, "Notification")
            local content = G.surface(n._ui, "Surface", t.Popup, 0.025, t.Radius.Card)
            content.Size = Scale(1, 1)
            G.stroke(content, t.Stroke, 0.48)
            n._scope:Add(function()
                n._ui:Destroy()
            end)
            n.mark = G.surface(content, "Tone", t.Accent, 0, 2)
            n.title = G.text(content, "Title", n._title, t.Typography.Control, t.TextPrimary, { FontFace = MEDIUM })
            n.message = G.text(content, "Message", n._text, t.Typography.Small, t.TextSecondary, {
                TextWrapped = true,
                TextTruncate = Enum.TextTruncate.None,
                TextYAlignment = Enum.TextYAlignment.Top,
            })
            n.picture = Icon.new(
                content,
                if n._state == "Error" or n._state == "Warning" then "warning" else "info",
                13,
                t.Accent
            )
            n.dismiss = G.button(content, "Dismiss")
            n.cross = Icon.new(n.dismiss, "cross", 10, t.TextSecondary)
            self._router:Action(n._scope, n.dismiss, function()
                n:Close()
            end)
            n:_paint()
            content.Position = Offset(12, 0)
            Motion.to(self, n._scope, "entry", content, "Toast", { Position = Offset(0, 0) })
            n._scope:Delay("lifetime", n._duration, function()
                if not n._dead then
                    n:Close()
                end
            end)
        end
    end
    self:_layoutNotifications()
end
function Window.Notify(self: Obj, data: any, body: string?): Obj
    local c = if type(data) == "string" then { Title = data, Text = body } else U.opt(data)
    local n: Obj = setmetatable({
        _win = self,
        _scope = Scope.new(),
        _title = U.str(c.Title, "Notification"),
        _text = U.str(c.Text, c.Description),
        _state = if STATES[c.State] then c.State else "Default",
        _duration = if U.finite(c.Duration) then math.clamp(c.Duration, 0.6, 120) else 4,
    }, Toast) :: any
    if #self._toastQueue >= 12 then
        table.remove(self._toastQueue, 1):Close()
    end
    table.insert(self._toastQueue, n)
    self:_drainToasts()
    return n
end

local Dialog = Class.make()
function Dialog.IsDestroyed(self: Obj): boolean
    return self._dead == true
end
function Dialog.IsOpen(self: Obj): boolean
    return not self._dead and self._win._dialog == self
end
function Dialog._paint(self: Obj)
    local t = self._win._theme
    for i, btn in ipairs(self._buttons) do
        btn.face.BackgroundColor3 = if i == self._primary then t.AccentMuted else t.Recess
        btn.label.TextColor3 = if i == self._primary then U.paint(t.AccentMuted) else t.TextPrimary
    end
end
function Dialog._layout(self: Obj)
    local w, t = self._win, self._win._theme
    local width = math.max(70, math.min(356, w._view.X - 20))
    local row = if w._touch then 44 else 34
    local displayWide = #self._buttons <= 2 and width >= 244
    local buttonRows = if displayWide then 1 else #self._buttons
    local actionsH = math.min(buttonRows * row, math.max(row, math.floor(w._view.Y * 0.37)))
    local bodyH = math.min(
        math.max(25, w._view.Y - actionsH - 90),
        math.clamp(U.wh(self._description, t.Typography.Body, width - 34).Y + 6, 35, 180)
    )
    local h = 61 + bodyH + actionsH
    G.rect(self.holder, (w._view.X - width) / 2, math.max(5, (w._view.Y - h) / 2), width, h)
    G.rect(self._titleLabel, 16, 10, width - 51, 25)
    G.rect(self._x, width - 39, 4, 37, 34)
    Icon.at(self._xGlyph, 18, 17)
    G.rect(self._bodyScroll, 16, 39, width - 30, bodyH)
    G.rect(
        self._message,
        0,
        0,
        width - 35,
        math.max(bodyH, U.wh(self._description, t.Typography.Body, width - 35).Y + 5)
    )
    self._bodyScroll.CanvasSize = Offset(0, self._message.Size.Y.Offset)
    G.rect(self._actions, 16, 44 + bodyH, width - 30, actionsH)
    self._actions.CanvasSize = Offset(0, buttonRows * row)
    local cell = if displayWide then (width - 36) / #self._buttons else width - 32
    for i, b in ipairs(self._buttons) do
        G.rect(b.ui, if displayWide then (i - 1) * cell else 0, if displayWide then 0 else (i - 1) * row, cell - 5, row)
        G.fill(b.face, 0, 3, 0, -6)
        b.label.Size = Scale(1, 1)
    end
end
function Dialog.Close(self: Obj, result: any?)
    if self._dead then
        return false
    end
    self._dead = true
    local w = self._win
    if w._dialog == self then
        w._dialog = nil
    end
    local prior = self._previous
    self._scope:Destroy()
    if not w._dead and prior and w._router:_usable(prior) then
        Services.Gui.SelectedObject = prior
    end
    if not w._dead then
        U.call(self._onClose, result)
    end
    return true
end
Dialog.Destroy = Dialog.Close
function Dialog.Choose(self: Obj, index: number)
    local action = self._buttons[index]
    if not action or action.disabled then
        return false, "invalid dialog action"
    end
    self:Close(action.result)
    U.call(action.fn, action.result)
    return true
end
function Window.CreateDialog(self: Obj, raw: any): Obj?
    if not self._shown then
        return nil
    end
    local c = if type(raw) == "string" then { Title = raw } else U.opt(raw)
    if self._dialog then
        self._dialog:Close()
    end
    if self._dead or self._dialog ~= nil then
        return nil
    end
    self._popup:Close()
    self:_showDrawer(false, true)
    self:_hideTip()
    self._router:_releaseKeys()
    if self._dead then
        return nil
    end
    self._router:Cancel()
    if self._dead then
        return nil
    end
    if self._router.capture then
        self._router.capture:CancelCapture()
    end
    local focus = Services.Input:GetFocusedTextBox()
    if focus and focus:IsDescendantOf(self._gui) then
        focus:ReleaseFocus(false)
    end
    if self._dead then
        return nil
    end
    local t = self._theme
    local d: Obj = setmetatable({
        _win = self,
        _scope = Scope.new(),
        _onClose = c.OnClose,
        _buttons = {},
        _description = U.str(c.Description, c.Text),
        _previous = Services.Gui.SelectedObject,
    }, Dialog) :: any
    self._dialog = d
    local frame = G.frame(self._modalLayer, "Dialog", { Size = Scale(1, 1) })
    d.frame = frame
    d._scope:Add(function()
        frame:Destroy()
    end)
    local shield = G.button(frame, "Dim", 1)
    shield.Size = Scale(1, 1)
    shield.BackgroundTransparency = 0.47
    shield.BackgroundColor3 = BLACK
    shield.Selectable = false
    if c.CloseOnOutside then
        d._scope:Connect(shield.Activated, function()
            d:Close()
        end)
    end
    d.holder = G.frame(frame, "Centered", { ZIndex = 3 })
    d.surface = G.surface(d.holder, "DialogPanel", t.Popup, 0, t.Radius.Pop)
    d.surface.Size = Scale(1, 1)
    d.surface.Active = true
    G.stroke(d.surface, t.Stroke, 0.28)
    d._titleLabel =
        G.text(d.surface, "Title", U.str(c.Title, "Confirm"), t.Typography.Title, t.TextPrimary, { FontFace = MEDIUM })
    d._x = G.button(d.surface, "Close")
    d._xGlyph = Icon.new(d._x, "cross", 12, t.TextSecondary)
    self._router:Action(d._scope, d._x, function()
        d:Close()
    end)
    d._bodyScroll = G.scroll(d.surface, "MessageScroll")
    d._bodyScroll.ScrollBarThickness = 2
    d._bodyScroll.ScrollBarImageTransparency = 0.52
    d._message = G.text(d._bodyScroll, "Message", d._description, t.Typography.Body, t.TextSecondary, {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    d._actions = G.scroll(d.surface, "Actions")
    local data = if U.array(c.Buttons) and #c.Buttons > 0 then c.Buttons else { { Name = "Close", Result = true } }
    for i = 1, math.min(12, #data) do
        local e = U.opt(data[i])
        local b = G.button(d._actions, "Action")
        local face = G.surface(b, "Surface", t.Recess, 0, t.Radius.Field)
        local label = G.text(
            b,
            "Label",
            U.str(e.Name, U.str(e.Text, "Close")),
            t.Typography.Control,
            t.TextPrimary,
            { TextXAlignment = Center, ZIndex = 2 }
        )
        local result = e.Result
        if result == nil then
            result = i
        end
        local action = {
            ui = b,
            face = face,
            label = label,
            fn = e.Callback,
            result = result,
            disabled = e.Disabled == true,
        }
        d._buttons[i] = action
        b.Selectable = not action.disabled
        if e.Primary then
            d._primary = i
        end
        self._router:Action(d._scope, b, function()
            d:Choose(i)
        end, function()
            return not action.disabled
        end)
    end
    d._primary = d._primary or #d._buttons
    d:_layout()
    d:_paint()
    local first = d._buttons[d._primary]
    if first.ui.Selectable and not self._touch then
        Services.Gui.SelectedObject = first.ui
    end
    d.surface.Position = Offset(0, 6)
    Motion.to(self, d._scope, "open", d.surface, "Dialog", { Position = Offset(0, 0) })
    return d
end

local Library: Obj = { Version = "1.0.0" }
local ROOT_NAME, OWNER_MARK, RELEASE_NAME = "NeonUI", "NeonUIOwner", "ReleasePreviousMount"
function Window.Destroy(self: Obj, mountIsBeingDestroyed: boolean?)
    if self._dead then
        return
    end
    self._dead = true
    self._shown = false
    self._popup:Close()
    self._router:Cancel()
    if self._router.capture then
        self._router.capture:CancelCapture()
    end
    self:_hideTip()
    if self._dialog then
        self._dialog:Close()
    end
    for menu in pairs(table.clone(self._contexts)) do
        menu:Destroy()
    end
    for i = #self._toasts, 1, -1 do
        self._toasts[i]:Close()
    end
    for i = #self._toastQueue, 1, -1 do
        self._toastQueue[i]:Close()
    end
    for i = #self._tabs, 1, -1 do
        self._tabs[i]:Destroy()
    end
    self._scope:Destroy()
    table.clear(self._flags)
    table.clear(self._nodes)
    self._active, self._activeSub, self._searchOrigin, self._restoreSearch = nil, nil, nil, nil
    local focused = Services.Input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(self._gui) then
        focused:ReleaseFocus(false)
    end
    if Services.Gui.SelectedObject and Services.Gui.SelectedObject:IsDescendantOf(self._gui) then
        Services.Gui.SelectedObject = nil
    end
    if not mountIsBeingDestroyed then
        self._gui:Destroy()
    end
    if self._library._window == self then
        self._library._window = nil
    end
    table.clear(self)
    self._dead = true
end
function Library.Destroy(self: Obj)
    if self._window then
        self._window:Destroy()
    end
end
function Library.GetWindow(self: Obj): Obj?
    return self._window
end

local function setupChrome(w: Obj, cfg: Obj)
    local t = w._theme
    local r = w._root
    w._mover = G.frame(r, "WindowMount", { ZIndex = 4 })
    w._zoom = G.new("UIScale", w._mover, { Scale = w._scale })
    local shade = G.surface(w._mover, "WindowDepth", BLACK, 0.77, t.Radius.Window + 3)
    G.fill(shade, -4, 3, 8, 6)
    local shell = G.surface(w._mover, "Window", t.Background, if w._opaque then 0 else 0.14, t.Radius.Window, 2)
    w._window = shell
    shell.Size = Scale(1, 1)
    shell.ClipsDescendants = true
    shell.Active = true
    G.stroke(shell, t.Stroke, 0.64)
    G.grad(shell, 24, G.cseq({ { 0, RGB(141, 133, 134) }, { 0.45, WHITE }, { 1, RGB(206, 206, 201) } }), nil)
    if Icon.asset(cfg.BackgroundImage) then
        local back = G.new("ImageLabel", shell, {
            Name = "Material",
            Size = Scale(1, 1),
            Image = cfg.BackgroundImage,
            ImageTransparency = if w._opaque then 0.71 else 0.65,
            ScaleType = Enum.ScaleType.Crop,
        })
        G.round(back, t.Radius.Window)
    end
    local bodyLight = G.surface(shell, "BodyLight", t.BackgroundTranslucent, 0, t.Radius.Window, 2)
    bodyLight.Size = Scale(1, 1)
    G.grad(bodyLight, 14, nil, G.nseq({ { 0, 0.84 }, { 0.27, 0.73 }, { 0.54, 0.32 }, { 0.76, 0.64 }, { 1, 0.78 } }))
    local sidebar = G.surface(shell, "SidebarMaterial", t.Sidebar, 0, t.Radius.Window, 2)
    sidebar.Size = UDim2.new(0.40, 0, 1, 0)
    G.grad(sidebar, 0, nil, G.nseq({ { 0, 0.24 }, { 0.51, 0.47 }, { 1, 1 } }))
    w._rail = G.frame(shell, "ArcNavigation", { Active = true, ZIndex = 3 })
    w._navPill = G.surface(w._rail, "SelectedGlyphPill", t.Accent, 0, 19, 2)
    w._navPill.Size = Offset(44, 33)
    w._navPill.Visible = false
    w._tail = G.surface(w._rail, "SelectionTail", t.Accent, 0, 5, 2)
    w._tail.Size = Offset(15, 4.5)
    w._tail.Visible = false
    w._header = G.surface(shell, "TopBar", t.Header, 0.25, nil, 7)
    w._dragHandle = G.frame(w._header, "HeaderDrag", { Active = true })
    w._crumb = G.text(w._dragHandle, "Breadcrumb", "", t.Typography.Chrome, t.TextPrimary, { ZIndex = 2 })
    -- The breadcrumb belongs to the header's coordinate system, not its input target.
    w._crumb.Parent = w._header
    w._menu = G.button(w._header, "OpenNavigation", 3)
    w._menuIcon = Icon.new(w._menu, "menu", 14, t.TextPrimary)
    w._searchWell = G.surface(w._header, "Search", t.Recess, 0.19, 14, 4)
    w._searchStroke = G.stroke(w._searchWell, t.Accent, 1)
    w._mag = Icon.new(w._searchWell, "search", 11, t.TextSecondary, 2)
    w._search = G.new("TextBox", w._searchWell, {
        Name = "SearchEverything",
        Text = "",
        PlaceholderText = "Search everything…",
        ClearTextOnFocus = false,
        FontFace = FONT,
        TextSize = t.Typography.Chrome,
        TextColor3 = t.TextPrimary,
        PlaceholderColor3 = t.TextMuted,
        Selectable = true,
        TextXAlignment = Left,
        ClipsDescendants = true,
        AutoLocalize = false,
        ZIndex = 2,
    })
    w._searchClear = G.button(w._searchWell, "ClearSearch", 4)
    w._searchClear.Visible = false
    w._clearIcon = Icon.new(w._searchClear, "cross", 10, t.TextSecondary)
    w._bell = G.button(w._header, "Notifications", 3)
    w._info = G.button(w._header, "Information", 3)
    w._bellDisk = G.surface(w._bell, "Well", t.Recess, 0.16, 15)
    w._infoDisk = G.surface(w._info, "Well", t.Recess, 0.16, 15)
    w._bellGlyph = Icon.new(w._bellDisk, "bell", 11, t.TextPrimary)
    w._infoGlyph = Icon.new(w._infoDisk, "info", 11, t.TextPrimary)
    w._content = G.frame(shell, "PageHeading", { ZIndex = 4 })
    w._pageTitle = G.text(w._content, "PageTitle", w._title, t.Typography.Title, t.TextPrimary, { FontFace = MEDIUM })
    w._pageSub = G.text(w._content, "PageSubtitle", "", t.Typography.Body, t.TextSecondary)
    w._strip = G.scroll(w._content, "SubTabs", true)
    w._subPill = G.surface(w._strip, "SelectedSubTab", t.AccentMuted, 0, 14, 2)
    w._grid = G.frame(shell, "Content", { ClipsDescendants = true, ZIndex = 4 })
    w._scrollShadeTop = G.surface(w._grid, "ScrollEdgeTop", t.Content, 0, nil, 6)
    w._scrollShadeBottom = G.surface(w._grid, "ScrollEdgeBottom", t.Content, 0, nil, 6)
    G.grad(w._scrollShadeTop, 90, nil, NumberSequence.new(0.20, 1))
    G.grad(w._scrollShadeBottom, 90, nil, NumberSequence.new(1, 0.19))
    w._scrollShadeTop.Visible = false
    w._scrollShadeBottom.Visible = false
    w._empty =
        G.text(w._grid, "EmptyPage", "", t.Typography.Control, t.TextMuted, { TextXAlignment = Center, ZIndex = 3 })
    w._wash = G.surface(w._grid, "Transition", t.Content, 1, nil, 8)
    w._wash.Size = Scale(1, 1)
    w._wash.Visible = false
    w._footer = G.surface(shell, "Footer", t.Footer, 0.27, nil, 7)
    w._footerScroll = G.scroll(w._footer, "Links", true)
    w._versionLabel =
        G.text(w._footer, "Version", w._version, t.Typography.Small, t.TextSecondary, { TextXAlignment = Right })
    w._resize = G.frame(shell, "ResizeGrip", { Active = true, ZIndex = 8 })
    w._grip = Icon.new(w._resize, "grip", 11, t.TextMuted)
    w._drawerShield = G.button(shell, "DismissNavigation", 9)
    w._drawerShield.Selectable = false
    w._drawerShield.Visible = false
    w._drawerShield.BackgroundColor3 = BLACK
    w._drawerShield.BackgroundTransparency = 0.56
    w._drawer = G.surface(shell, "SidebarDrawer", t.Popup, 0.025, 8, 10)
    w._drawer.Visible = false
    w._drawer.Active = true
    G.stroke(w._drawer, t.Stroke, 0.4)
    w._drawerTitle =
        G.text(w._drawer, "NavTitle", w._breadcrumb, t.Typography.Control, t.TextPrimary, { FontFace = MEDIUM })
    w._drawerList = G.scroll(w._drawer, "Navigation")
    w._popupPortal = G.frame(r, "PopupPortal", { Size = Scale(1, 1), Visible = false, ZIndex = 30 })
    w._noticeLayer = G.frame(r, "Notifications", { Size = Scale(1, 1), ZIndex = 24 })
    w._modalLayer = G.frame(r, "Dialogs", { Size = Scale(1, 1), ZIndex = 38 })
    w._tooltip = G.surface(r, "Tooltip", t.Popup, 0.015, 5, 35)
    w._tooltip.Visible = false
    G.stroke(w._tooltip, t.Stroke, 0.28)
    w._tipText = G.text(w._tooltip, "TooltipText", "", t.Typography.Body, t.TextPrimary, {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
        TextYAlignment = Enum.TextYAlignment.Center,
    })
    G.fill(w._tipText, 9, 3, -18, -6)
    w._focusRing = G.new("Frame", nil, { Name = "FocusOutline", Size = Scale(1, 1) })
    w._focusStroke = G.stroke(w._focusRing, t.Accent, 0.15, 1.3)
    G.round(w._focusRing, 5)
    w._scope:Add(function()
        w._focusRing:Destroy()
    end)
end
local function wireWindow(w: Obj, cfg: Obj)
    local scope = w._scope
    local router = w._router
    router:Action(scope, w._menu, function()
        w:_showDrawer(not w._drawerOpen)
    end, function()
        return w._drawerMode
    end)
    scope:Connect(w._drawerShield.Activated, function()
        w:_showDrawer(false)
    end)
    router:Action(scope, w._searchClear, function()
        w:SetSearch("")
    end)
    router:Register(scope, w._search, function()
        w._search:CaptureFocus()
    end, nil)
    scope:Connect(w._search.Focused, function()
        w._popup:Close()
        w:_hideTip()
        w._searchStroke.Transparency = 0.44
    end)
    scope:Connect(w._search.FocusLost, function()
        w._searchStroke.Transparency = 1
    end)
    scope:Connect(w._search:GetPropertyChangedSignal("Text"), function()
        w._scope:Delay("search", nil, function()
            w:SetSearch(w._search.Text)
        end)
    end)
    router:Action(scope, w._info, function()
        if type(cfg.OnInfo) == "function" then
            U.call(cfg.OnInfo, w)
        else
            w:CreateDialog({
                Title = w._title,
                Description = "NeonUI  ·  " .. w._version,
                Buttons = { { Name = "Close", Primary = true } },
            })
        end
    end)
    router:Action(scope, w._bell, function()
        if type(cfg.OnNotifications) == "function" then
            U.call(cfg.OnNotifications, w)
            return
        end
        local lines = {}
        for _, n in ipairs(w._toasts) do
            table.insert(lines, n._title .. (if n._text == "" then "" else " — " .. n._text))
        end
        w:CreateDialog({
            Title = "Notifications",
            Description = if #lines > 0 then table.concat(lines, "\n\n") else "You're all caught up.",
        })
    end)
    scope:Connect(w._dragHandle.InputBegan, function(input)
        if not w._draggable or w._popup.opened or w._drawerOpen or w._dialog or Services.Input:GetFocusedTextBox() then
            return
        end
        local from = w._rootPos
        router:Start(w, input, {
            threshold = 5,
            mouseThreshold = true,
            windowDrag = true,
            move = function(_, d)
                w:_position(from + d)
                w._positionSpec = nil
                local free = V2(math.max(1, w._view.X - w._renderW - 14), math.max(1, w._view.Y - w._renderH - 14))
                w._anchor = V2((w._rootPos.X - 7) / free.X, (w._rootPos.Y - 7) / free.Y)
            end,
        })
    end)
    scope:Connect(w._resize.InputBegan, function(input)
        if not w._resizable or w._popup.opened or w._drawerOpen or w._dialog then
            return
        end
        local from = w._logical
        w._positionSpec = w._rootPos
        router:Start(w, input, {
            threshold = 4,
            windowResize = true,
            move = function(_, d)
                w:SetSize(V2(math.max(255, from.X + d.X / w._scale), math.max(255, from.Y + d.Y / w._scale)))
            end,
        })
    end)
    scope:Connect(w._rail.InputChanged, function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseWheel or w._popup.opened or w._dialog or w._drawerMode then
            return
        end
        local tabs = {}
        for _, tab in ipairs(w._sortedTabs) do
            if w:_eligible(tab) then
                table.insert(tabs, tab)
            end
        end
        if #tabs <= 1 then
            return
        end
        local i = table.find(tabs, w._active) or 1
        local step = if input.Position.Z < 0 then 1 else -1
        tabs[(i + step - 1) % #tabs + 1]:Select()
    end)
    local function responsive()
        w._scope:Delay("responsive", nil, function()
            w:_responsive()
        end)
    end
    scope:Connect(w._root:GetPropertyChangedSignal("AbsoluteSize"), responsive)
    scope:Connect(w._root:GetPropertyChangedSignal("AbsolutePosition"), responsive)
    for _, prop in ipairs({ "OnScreenKeyboardVisible", "OnScreenKeyboardPosition", "TouchEnabled" }) do
        scope:Connect(Services.Input:GetPropertyChangedSignal(prop), responsive)
    end
    scope:Connect(w._gui.Destroying, function()
        w:Destroy(true)
    end)
    scope:Connect(w._gui.AncestryChanged, function(_, parent)
        if w._mounted and parent == nil and not w._dead then
            w:Destroy()
        end
    end)
end
function Library.CreateWindow(self: Obj, raw: WindowOptions?): (Obj?, string?)
    local cfg = U.opt(raw)
    local host = cfg.Parent
    if host == nil then
        local player = Services.Players.LocalPlayer
        if not player then
            return nil, "NeonUI must be mounted by a Roblox client"
        end
        host = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 8)
    end
    if typeof(host) ~= "Instance" then
        return nil, "NeonUI needs a valid client GUI host"
    end
    self:Destroy()
    local prior = host:FindFirstChild(ROOT_NAME)
    if prior and prior:GetAttribute(OWNER_MARK) == true then
        local release = prior:FindFirstChild(RELEASE_NAME)
        if release and release:IsA("BindableFunction") then
            pcall(function()
                release:Invoke()
            end)
        end
        prior:Destroy()
    end
    local palette = T.make(cfg.Theme)
    local padType = if type(cfg.Touch) == "boolean" then cfg.Touch else Services.Input.TouchEnabled
    if padType then
        local typed = U.opt(U.opt(cfg.Theme).Typography)
        for _, key in ipairs({ "Control", "Body", "Small", "Chrome" }) do
            if typed[key] == nil then
                palette.Typography[key] += 1
            end
        end
    end
    if typeof(cfg.Accent) == "Color3" then
        T.accent(cfg.Accent, palette)
    end
    local w: Obj = setmetatable({
        _library = self,
        _scope = Scope.new(),
        _theme = palette,
        _seq = 0,
        _layoutRevision = 0,
        _win = nil,
        _tabs = {},
        _sortedTabs = {},
        _nodes = {},
        _flags = {},
        _contexts = {},
        _toasts = {},
        _toastQueue = {},
        _curve = {},
        _drawerCurve = {},
        _links = {},
        _themeRevision = 0,
        _title = U.str(cfg.Title, "NeonUI"),
        _breadcrumb = U.str(cfg.Breadcrumb, "Features"),
        _shown = cfg.Visible ~= false,
        _opaque = cfg.ReduceTransparency == true,
        _dev = cfg.Development == true,
        _version = U.str(cfg.Version, "v1.0"),
        _footerVisible = true,
        _query = "",
        _terms = {},
        _results = 0,
        _scale = if U.finite(cfg.Scale) then math.clamp(cfg.Scale, 0.7, 1.7) else 1,
        _speed = if U.finite(cfg.AnimationSpeed) then math.clamp(cfg.AnimationSpeed, 0, 12) else 1,
        _draggable = cfg.Draggable ~= false,
        _resizable = cfg.Resizable == true,
        _sizeSpec = cfg.Size,
        _positionSpec = cfg.Position,
        _touchOverride = if type(cfg.Touch) == "boolean" then cfg.Touch else nil,
        _anchor = V2(0.5, 0.5),
    }, Window) :: any
    w._win = w
    w._gui = G.new("ScreenGui", nil, {
        Name = ROOT_NAME,
        ResetOnSpawn = false,
        Enabled = w._shown,
        ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
        SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
        ClipToDeviceSafeArea = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = if U.finite(cfg.DisplayOrder) then math.clamp(math.floor(cfg.DisplayOrder), -100, 1000) else 35,
    })
    w._gui:SetAttribute(OWNER_MARK, true)
    w._root = G.frame(w._gui, "SafeViewport", { Size = Scale(1, 1) })
    setupChrome(w, cfg)
    w._router = Router.new(w)
    w._popup = Popup.new(w, w._popupPortal)
    local release = G.new("BindableFunction", w._gui, { Name = RELEASE_NAME })
    release.OnInvoke = function()
        w:Destroy(true)
        return true
    end
    wireWindow(w, cfg)
    local ok = pcall(function()
        w._gui.Parent = host
    end)
    if not ok then
        w:Destroy()
        return nil, "NeonUI could not mount in the provided host"
    end
    w._mounted = true
    self._window = w
    w:_responsive()
    if cfg.FooterLinks then
        w:SetFooterLinks(cfg.FooterLinks)
    end
    return w
end

-- Optional reference fixture. All callbacks below affect only the demo's UI.
local Demo = {}
Demo.profiles = {
    { Value = "Competitive", Icon = "bolt" },
    { Value = "Precision", Icon = "target" },
    { Value = "Balanced", Icon = "grid" },
    { Value = "Close quarters", Icon = "mouse" },
    { Value = "Long range", Icon = "ruler" },
    { Value = "Streaming", Icon = "keyboard" },
}
Demo.choices = {
    { Value = "Hold key", Icon = "bolt" },
    { Value = "Toggle key", Icon = "keyboard" },
    { Value = "Always active", Icon = "target" },
    { Value = "While aiming", Icon = "eye" },
    { Value = "Primary fire", Icon = "mouse" },
    { Value = "Secondary fire", Icon = "support" },
}
Demo.rules = {
    { Value = "Crosshair proximity", Icon = "target" },
    { Value = "Lowest health", Icon = "dot" },
    { Value = "Nearest distance", Icon = "ruler" },
    { Value = "Threat priority", Icon = "warning" },
    { Value = "Visible first", Icon = "eye" },
    { Value = "Balanced selection", Icon = "grid" },
}
Demo.fields = {
    { Value = "Nickname", Icon = "keyboard" },
    { Value = "Distance", Icon = "ruler" },
    { Value = "Health", Icon = "dot" },
    { Value = "Armor", Icon = "filter" },
    { Value = "Equipment", Icon = "folder" },
    { Value = "Status flags", Icon = "warning" },
}
function Demo.pct(where: Obj, name: string, value: number, flag: string?)
    return where:AddSlider({ Name = name, Min = 0, Max = 100, Suffix = "%", Default = value, Flag = flag })
end
function Demo.check(where: Obj, name: string, value: boolean?)
    return where:AddCheckbox({ Name = name, Default = value == true })
end
function Demo.pair(card: Obj)
    return card:AddInlineGroup({ Columns = 2 })
end
function Demo.choice(where: Obj, name: string, values: { any }, value: any, flag: string?)
    return where:AddDropdown({ Name = name, Values = values, Default = value, Flag = flag })
end
function Demo.limits(c: Obj, a: number, b: number, more: boolean?)
    c:AddDivider("Limits")
    local g = Demo.pair(c)
    Demo.check(g, "Use custom limits", true)
    Demo.check(g, "Use profile defaults", true)
    Demo.pct(g, "Minimum distance", a)
    Demo.pct(g, "Maximum distance", b)
    if more then
        Demo.pct(g, "Near threshold", 60)
        Demo.pct(g, "Far threshold", 81)
        Demo.check(g, "Clamp to valid range")
        Demo.check(g, "Apply range hysteresis")
        Demo.check(g, "Scale by distance")
        Demo.check(g, "Invert distance test", true)
    end
end
function Demo.response(c: Obj, a: number, b: number, full: boolean?)
    c:AddDivider("Response")
    local g = Demo.pair(c)
    Demo.pct(g, "Ramp-in time", a)
    Demo.pct(g, "Ramp-out time", b)
    Demo.pct(g, "Minimum response", if full then 22 else 25)
    if full then
        Demo.pct(g, "Maximum response", b)
        Demo.check(g, "Smooth transitions", true)
        Demo.check(g, "Keep last stable value")
        Demo.pct(g, "Acceleration", 87)
        Demo.pct(g, "Deceleration", 42)
    end
end
function Demo.feedback(c: Obj, a: number, b: number)
    c:AddDivider("Profile and feedback")
    local g = Demo.pair(c)
    Demo.check(g, "Validate after switching", true)
    Demo.check(g, "Allow fallback profile")
    Demo.pct(g, "Switch threshold", a)
    Demo.pct(g, "Grace period", b)
    Demo.check(g, "Keep compatible settings")
    Demo.check(g, "Confirm profile changes")
end
function Demo.binding(c: Obj, key: EnumItem, other: string, profile: boolean?)
    local g = Demo.pair(c)
    g:AddKeybind({ Name = "Activation key", Key = key, Mode = if profile then "Toggle" else "Hold" })
    Demo.check(g, other, true)
    Demo.check(g, "Use activation binding", true)
    if other == "Respect weapon cooldown" then
        g:AddMultiDropdown({
            Name = "Weapon groups",
            Values = { "Rifles", "Sniper rifles", "Submachine guns", "Pistols", "Shotguns" },
            Default = { "Sniper rifles", "Submachine guns", "Pistols" },
        })
    else
        Demo.pct(g, if profile then "Transition speed" else "Fade speed", if profile then 51 else 72)
    end
    c:AddDivider("Activation")
    local row = Demo.pair(c)
    Demo.check(row, "While activation is held", true)
    Demo.check(row, "Reset on release")
    Demo.pct(row, "Activation delay", 85)
    Demo.pct(row, "Release window", 50)
    Demo.check(row, "Ignore repeated input", true)
end

-- Kind codes tag a presentation template; no module performs gameplay actions.
Demo.pages = {
    {
        "Hotkeys",
        "keyboard",
        "Configure activation keys and input behavior.",
        "Bindings",
        {
            {
                "Quick activation",
                "Activation",
                "Choose when shortcuts are active.",
                "keyboard",
                "filter",
                true,
                "quick",
            },
            {
                "Hold response",
                "Response",
                "Adjust how the interface responds to held input.",
                "trend",
                "trend",
                true,
                "response",
            },
            {
                "Check input state",
                "Filter",
                "Choose which modules accept shortcut input.",
                "eye",
                "filter",
                false,
                "quick",
            },
            {
                "Prefer primary binding",
                "Priority",
                "Set which input takes precedence when bindings overlap.",
                "grid",
                "priority",
                true,
                "priority",
            },
            {
                "Activation threshold",
                "Input",
                "Set the threshold for analog input.",
                "ruler",
                "ruler",
                false,
                "limits",
            },
            {
                "Activation binding",
                "Keybind",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                false,
                "binding",
            },
            {
                "Key repeat",
                "Timing",
                "Adjust the interval between repeated inputs.",
                "trend",
                "trend",
                false,
                "response",
            },
            {
                "Chord window",
                "Timing",
                "Set how closely keys must be pressed to count as one shortcut.",
                "gear",
                "gear",
                true,
            },
            { "Release delay", "Input", "Set the delay after releasing the activation key.", "clock", "clock", true },
            {
                "Input debounce",
                "Input",
                "Ignore repeated inputs that arrive too close together.",
                "folder",
                "clock",
                true,
            },
        },
    },
    {
        "Aimbot",
        "target",
        "Targeting and aim assistance features.",
        "Targeting",
        {
            {
                "Aim assistance",
                "Primary module",
                "Enable and configure this module for the current profile.",
                "target",
                "filter",
                true,
                "quick",
            },
            {
                "Adaptive response",
                "Adaptive",
                "Tune how assistance responds as conditions change.",
                "trend",
                "trend",
                false,
                "response",
            },
            {
                "Confirm target visibility",
                "Filter",
                "Choose the conditions this module checks before running.",
                "eye",
                "filter",
                true,
                "limits",
            },
            {
                "Target priority",
                "Priority",
                "Choose which option takes precedence.",
                "grid",
                "priority",
                true,
                "priority",
            },
            {
                "Distance filter",
                "Range",
                "Set the maximum distance for assistance.",
                "ruler",
                "ruler",
                true,
                "limits",
            },
            {
                "Activation binding",
                "Input",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                true,
                "binding",
            },
            {
                "Release delay",
                "Input",
                "Set how quickly assistance releases after the activation key is let go.",
                "clock",
                "clock",
                true,
            },
            {
                "Target reacquisition",
                "Recovery",
                "Set how readily tracking resumes after the target leaves the capture area and returns.",
                "folder",
                "folder",
                false,
            },
        },
    },
    {
        "Triggerbot",
        "bolt",
        "Control fire assistance and activation.",
        "Timing",
        {
            {
                "Fire assist",
                "Primary module",
                "Enable and configure this module for the current profile.",
                "target",
                "filter",
                true,
                "quick",
            },
            {
                "Adaptive delay",
                "Adaptive",
                "Tune the delay and respect weapon cooldown.",
                "trend",
                "trend",
                false,
                "response",
            },
            {
                "Confirm target visibility",
                "Filter",
                "Choose the conditions this module checks before running.",
                "eye",
                "filter",
                true,
                "limits",
            },
            {
                "Prioritize headshots",
                "Use with caution",
                "Headshot priority narrows target selection.",
                "warning",
                "warning",
                false,
                "warning",
            },
            {
                "Distance filter",
                "Range",
                "Set the maximum distance for assistance.",
                "ruler",
                "ruler",
                true,
                "limits",
            },
            {
                "Activation binding",
                "Input",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                true,
                "binding",
            },
            {
                "Burst timing",
                "Timing",
                "Adjust spacing between activations during a burst.",
                "trend",
                "trend",
                true,
                "response",
            },
            {
                "Cooldown window",
                "Timing",
                "Set a minimum pause after each activation before the next one can begin.",
                "gear",
                "gear",
                true,
            },
            {
                "Input debounce",
                "Input",
                "Ignore repeated inputs that arrive too close together.",
                "clock",
                "clock",
                false,
            },
            {
                "Re-arm delay",
                "Recovery",
                "Delay the next activation when the configured target leaves the capture area.",
                "folder",
                "folder",
                true,
            },
        },
    },
    {
        "Visuals",
        "eye",
        "Player overlays and visual features.",
        "Overlay",
        {
            {
                "Player overlay",
                "Primary module",
                "Choose what the player overlay displays.",
                "target",
                "filter",
                true,
                "overlay",
            },
            {
                "Adaptive sizing",
                "Adaptive",
                "Tune overlay appearance as targets move.",
                "trend",
                "trend",
                true,
                "tint",
            },
            {
                "Visible players only",
                "Filter",
                "Choose the conditions this module checks before running.",
                "eye",
                "filter",
                true,
                "overlay",
            },
            {
                "Highlight local target",
                "Priority",
                "Configure which targets, weapons or profiles take precedence.",
                "grid",
                "priority",
                false,
                "highlight",
            },
            { "Render limit", "Range", "Set how far the player overlay reaches.", "ruler", "ruler", true, "limits" },
            {
                "Activation binding",
                "Input",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                false,
                "binding",
            },
            {
                "Label scale",
                "Overlay",
                "Adjust the scale of names and distance labels in the player overlay.",
                "trend",
                "trend",
                true,
                "scale",
            },
            {
                "Health bar size",
                "Overlay",
                "Set the thickness of the health indicator next to each player.",
                "gear",
                "gear",
                true,
            },
            {
                "Edge indicators",
                "Display",
                "Show arrows for players outside the current view. Adjust their distance from the screen edge.",
                "clock",
                "clock",
                true,
            },
            {
                "Distance fade",
                "Display",
                "Fade player overlays gradually near the render limit.",
                "folder",
                "folder",
                false,
            },
        },
    },
    {
        "Movement",
        "run",
        "Movement and equipment features.",
        "Weapon",
        {
            {
                "Weapon adjustments",
                "Primary module",
                "Enable and configure this module for the current profile.",
                "target",
                "filter",
                false,
                "quick",
            },
            {
                "Adaptive compensation",
                "Adaptive",
                "Tune how the module responds as conditions change.",
                "trend",
                "trend",
                false,
                "response",
            },
            {
                "Only while aiming",
                "Filter",
                "Choose the conditions this module checks before running.",
                "eye",
                "filter",
                true,
                "limits",
            },
            {
                "Remember weapon profile",
                "Priority",
                "Choose the active profile and keep compatible settings.",
                "grid",
                "priority",
                true,
                "profile",
            },
            {
                "Compensation limit",
                "Range",
                "Set the upper limit for this adjustment.",
                "ruler",
                "ruler",
                true,
                "limits",
            },
            {
                "Activation binding",
                "Input",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                false,
                "binding",
            },
        },
    },
    {
        "Profiles",
        "folder",
        "Manage features for each profile.",
        "Switching",
        {
            {
                "Profile automation",
                "Primary module",
                "Choose a profile and the modules it includes.",
                "target",
                "filter",
                true,
                "profile",
            },
            {
                "Automatic switching",
                "Adaptive",
                "Tune how the module responds as conditions change.",
                "trend",
                "trend",
                false,
                "response",
            },
            {
                "Remember last profile",
                "Filter",
                "Restore the last profile and confirm resets.",
                "eye",
                "filter",
                true,
                "profile",
            },
            {
                "Favorite profiles first",
                "Priority",
                "Configure which targets, weapons or profiles take precedence.",
                "grid",
                "priority",
                true,
                "priority",
            },
            { "Profile priority", "Range", "Set the priority of this profile.", "ruler", "ruler", true, "limits" },
            {
                "Activation binding",
                "Input",
                "Assign the key and select Hold or Toggle.",
                "mouse",
                "keyboard",
                true,
                "binding",
            },
            {
                "Switch delay",
                "Switching",
                "Wait before switching when the active weapon or context changes.",
                "trend",
                "trend",
                true,
                "scale",
            },
            {
                "Profile blending",
                "Switching",
                "Adjust how gradually shared values settle when moving between profiles.",
                "gear",
                "gear",
                true,
            },
            {
                "Auto-save interval",
                "Storage",
                "Set how often edits to the current profile are saved.",
                "clock",
                "clock",
                false,
            },
            {
                "Profile history",
                "Storage",
                "Keep a history of recent profile changes so earlier settings are easier to find.",
                "folder",
                "folder",
                true,
            },
        },
    },
}
function Demo.card(page: string, sub: Obj, spec: { any }, flagged: boolean?)
    local name, kind = spec[1], spec[7]
    local c = sub:AddCard({
        Name = name,
        Category = spec[2],
        Description = spec[3],
        Icon = spec[4],
        CategoryIcon = spec[5],
        Toggle = true,
        Default = spec[6],
        Expandable = kind ~= nil,
        Warning = kind == "warning",
    })
    local function flag(s)
        return if flagged then page .. "." .. s else nil
    end
    if kind == "quick" then
        local g = Demo.pair(c)
        Demo.choice(g, "Activation mode", Demo.choices, "Toggle key")
        g:AddMultiDropdown({
            Name = "Active modules",
            Values = { "Aim assistance", "Player overlay", "Movement", "Fire assist" },
            Default = { "Aim assistance", "Player overlay", "Movement" },
        })
        Demo.check(g, "Prevent repeated actions")
        Demo.check(g, "Check input state")
        Demo.limits(c, 18, 50, true)
        if page == "Hotkeys" then
            Demo.response(c, 73, 49, false)
        end
    elseif kind == "response" or kind == "scale" then
        local g = Demo.pair(c)
        Demo.pct(
            g,
            if name == "Label scale" then "Scale" elseif name == "Switch delay" then "Delay" else "Hold response speed",
            if name == "Label scale" then 21 elseif name == "Switch delay" then 42 else 50
        )
        if kind == "response" then
            Demo.pct(g, "Response sensitivity", 16)
            Demo.check(g, "Prevent repeated actions", true)
        else
            Demo.check(g, "Only for this profile", true)
        end
        Demo.response(
            c,
            if name == "Label scale" then 62 else 69,
            if name == "Label scale" then 61 else 33,
            kind == "response"
        )
    elseif kind == "limits" then
        local g = Demo.pair(c)
        Demo.pct(
            g,
            if page == "Visuals" then "Render distance" else name,
            31,
            if name == "Render limit" then flag("RenderLimit") else nil
        )
        if page == "Profiles" then
            Demo.choice(g, "Active profile", Demo.profiles, "Streaming")
        else
            Demo.pct(g, "Fade speed", 72)
        end
        Demo.check(g, name, true)
        Demo.limits(c, 21, 79, true)
    elseif kind == "binding" then
        Demo.binding(
            c,
            if page == "Triggerbot"
                then Enum.KeyCode.D
                elseif page == "Profiles" then Enum.KeyCode.LeftShift
                else Enum.KeyCode.V,
            if page == "Triggerbot"
                then "Respect weapon cooldown"
                elseif page == "Visuals" then "Hide dormant players"
                elseif page == "Profiles" then "Confirm profile reset"
                else "Prevent repeated actions",
            page == "Profiles"
        )
    elseif kind == "warning" then
        local g = Demo.pair(c)
        local cb = Demo.check(g, name)
        g:AddLabel({ Text = "Headshot priority narrows target selection.", Color = RGB(237, 107, 111) })
        Demo.choice(g, "Engagement rule", Demo.rules, "Lowest health")
        cb:OnChanged(function(on)
            c:SetToggleValue(on, true)
        end)
        c:OnToggleChanged(function(on)
            cb:SetValue(on, true)
        end)
        Demo.feedback(c, 17, 85)
    elseif kind == "profile" or kind == "priority" then
        local g = Demo.pair(c)
        Demo.check(g, name, true)
        Demo.choice(
            g,
            "Active profile",
            Demo.profiles,
            "Long range",
            if name == "Remember last profile" then flag("ActiveProfile") else nil
        )
        Demo.check(g, "Confirm profile reset", true)
        if kind == "priority" then
            g:AddMultiDropdown({
                Name = "Profile modules",
                Values = Demo.profiles,
                Default = {
                    "Long range",
                    "Streaming",
                },
            })
            Demo.feedback(c, 47, 57)
        else
            Demo.limits(c, 70, 79, false)
        end
    elseif kind == "overlay" then
        local g = Demo.pair(c)
        if name == "Visible players only" then
            Demo.check(g, name, true)
        else
            Demo.choice(g, "Overlay layout", Demo.profiles, "Competitive")
        end
        g:AddMultiDropdown({
            Name = "Player information",
            Values = Demo.fields,
            Default = { "Nickname", "Distance", "Health", "Armor", "Equipment" },
        })
        Demo.check(g, "Hide dormant players", true)
        Demo.limits(c, 72, 69, name ~= "Visible players only")
    elseif kind == "tint" or kind == "highlight" then
        local g = Demo.pair(c)
        if kind == "tint" then
            Demo.pct(g, "Fade speed", 72)
        else
            Demo.check(g, name)
        end
        g:AddColorPicker({
            Name = if kind == "tint" then "Overlay tint" else "Highlight color",
            Default = RGB(247, 12, 107),
            Flag = if kind == "tint" then flag("OverlayTint") else nil,
        })
        if kind == "tint" then
            Demo.pct(g, "Overlay opacity", 73)
            Demo.response(c, 69, 33, true)
        else
            Demo.choice(g, "Overlay layout", Demo.profiles, "Competitive")
            Demo.feedback(c, 44, 77)
        end
    end
    return c
end
function Library.CreateReferenceDemo(self: Obj, raw: WindowOptions?): (Obj?, string?)
    local cfg = table.clone(U.opt(raw))
    cfg.Title = U.str(cfg.Title, "NeonUI")
    cfg.Version = U.str(cfg.Version, "v1.0")
    local w, err = self:CreateWindow(cfg)
    if not w then
        return nil, err
    end
    if cfg.FooterLinks == nil then
        local links = {}
        for _, entry in ipairs({
            { "Support", "support" },
            { "YouTube", "youtube" },
            { "Discord", "discord" },
            {
                "TikTok",
                "tiktok",
            },
        }) do
            table.insert(links, {
                Name = entry[1],
                Icon = entry[2],
                Callback = function()
                    w:Notify({ Title = entry[1], Text = "Reference demo · link callbacks can be replaced." })
                end,
            })
        end
        w:SetFooterLinks(links)
    end
    for _, spec in ipairs(Demo.pages) do
        local name = spec[1]
        local tab = w:AddTab({ Name = name, Icon = spec[2], Subtitle = spec[3] })
        local general = tab:AddSubTab({ Name = "General" })
        local secondary = tab:AddSubTab({ Name = spec[4] })
        local misc = tab:AddSubTab({ Name = "Misc" })
        for i, row in ipairs(spec[5]) do
            Demo.card(name, general, row, true)
            if i == 1 or i == 2 or i == 4 or i == 7 or i == 8 then
                Demo.card(name, secondary, row)
            end
            if i >= 5 and (i <= 6 or i >= 9 or (name == "Aimbot" and i >= 7)) then
                Demo.card(name, misc, row)
            end
        end
        if name == "Hotkeys" then
            local controls = misc:AddSection({
                Name = "Interface settings",
                Description = "Additional presentation controls.",
                Category = "Interface",
                Icon = "settings",
                Expandable = true,
            })
            controls:AddInput({ Name = "Label", Default = "Balanced", MaxLength = 32, Flag = "Demo.Label" })
            controls:AddNumberInput({ Name = "Steps", Min = 0, Max = 20, Default = 5, Flag = "Demo.Steps" })
            controls:AddRangeSlider({
                Name = "Preview range",
                Min = 0,
                Max = 100,
                Default = { 20, 82 },
                Suffix = "%",
                Flag = "Demo.Range",
            })
            controls:AddSegmentedControl({ Name = "Activation mode", Values = { "Hold", "Toggle" }, Default = "Hold" })
            controls:AddStatus({ Name = "Preview", Default = "Ready", State = "Success" })
            controls:AddProgress({ Name = "Sample profile", Default = 72, Suffix = "%" })
            controls:AddButton({
                Name = "Preview message",
                Icon = "bell",
                Callback = function()
                    w:CreateDialog({ Title = "Reference preview", Description = "This library changes UI state only." })
                end,
            })
        end
    end
    w:SelectTab(U.str(cfg.InitialPage, "Triggerbot"))
    return w
end

return Library
