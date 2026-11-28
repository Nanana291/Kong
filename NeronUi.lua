-- NeronUi 2.2 — reference-measured, client-only, dependency-free.
-- require(ModuleScript) or loadstring(readfile(...))() returns the library; nothing auto-opens.
-- Set(value [, silent]) fires Callback only on change. Defaults are silent.
-- Range:Set(low, high [, silent]); Color:Set(color [, silent]); callbacks receive snapshots.
-- Numeric controls: Step/Increment, Prefix, Suffix, Rounding. Values are finite and clamped.
-- Textbox Numeric=true restricts editing to a finite signed decimal while preserving Textbox string callbacks.
-- Parent may be supplied for Studio. Otherwise protected UI -> CoreGui -> PlayerGui.
-- Same Id replaces the previous window, including listeners, across library re-execution.
-- Window > Tab > optional SubTab > optional Section > controls; Settings stays a separate overlay.
-- Tab:Add* supports direct elements; mixed direct/SubTab content exposes a General page.
-- AddSection owns only explicitly added children. Empty legacy headings retain Get/Set(text).
-- Sections fold without changing child values/Flags; AddSectionHeader is always heading-only.
-- CreateWindow also accepts Theme, Language, Settings=false, Autoload=false, GameName, Filesystem.
-- ManualSize accepts Vector2.new(w,h), offset UDim2 or {w,h}; nil/false keeps Size/default.
-- Legacy ManualSize=true still selects500x480. Resizable defaults true; MinSize/MaxSize bound it.
-- RememberSize/RememberPosition default false, including when older preferences enabled them; startup is centered.
-- Desktop automatic Size is912x543; mobile defaults unchanged.
-- Tooltips/Tooltip/ToolTip provide hover/hold hints. Explicit sizing takes precedence over saved dimensions.
-- Premium={Active=boolean,ExpiresAt=UnixSeconds,Plan=string}; SetPremiumStatus updates Settings > General.
-- Premium is external display state, never a saved entitlement or automatic unlock.
-- Toggle:AddSettings({Mode="Reveal"|"Disable"}) owns dependent controls; GetSettings returns its group.
-- Groups preserve values/Flags, gate input, fold without toggling runtime, and never invent runtime shutdown.
-- Toggle Locked=true stays OFF and opens a Premium callout; SetLocked(false) restores interaction.
-- Buy Premium always copies the Plak SellAuth store link; it never auto-unlocks.
-- Legacy OnBuyPremium options remain accepted but do not override this fixed purchase action.
-- Themes: Neron Dark / Graphite / OLED / Light / Abyss / Ember; nine built-in locales via GetLanguages().
-- AddNumericStepper returns numeric state with +/- controls and SetBounds; same Flag/hydration path.
-- AddDynamicSection owns retained controls and Loader/OnLoaded with skeleton/empty/error/retry states.
-- Dynamic request state/data are not profile state; callbacks remain consumer runtime owners.
-- AddWebhook composes one switch/settings group, masked URL, preview/editor and explicit Send/Test.
-- Webhook Flag is a child-prefix; URL is never persisted unless PersistURL=true (plain text).
-- HTTP adapters are capability-resolved; syntax validity is not delivery; no automatic send/retry.
-- Stateful controls with string Flag are saved unless Persistent=false. No flag is generated implicitly.
-- Window:CreateProfile/SaveProfile/LoadProfile(name [, silent]) return success, error or load counts.
-- LoadProfile(name,true) is silent; false/nil restores callbacks. Options: {FireCallbacks=false,Animate=false}.
-- Autoload fires changed callbacks by default (AutoloadCallbacks=false opts out).
-- Synchronous construction auto-finalizes on the next deferred turn. For yielding builders use
-- AutoFinalize=false and Window:Finalize(), or BeginUpdate()/EndUpdate() around the build.
-- Late controls consume pending values once, after defaults/options, unless already edited.
-- GetValue/SetValue/Normalize/Serialize/Deserialize/RefreshVisual are the common control contract.
-- Flags is a compatibility mirror. Save reads controllers, never trusts direct Flags assignments.
-- ImportProfile(name,json [, overwrite]); ExportProfile([name]); Rename/Duplicate/Delete/RefreshProfiles.
-- SetAutoload(name), DisableAutoload(), GetAutoload(), ApplyAutoload(); OpenSettings([category]).
-- SetTheme/GetTheme/GetThemeTokens; ImportTheme/ExportTheme; SetLanguage/GetLanguage/Translate.
-- Localization is presentation-only: Translations={Spanish={["Source text"]="Traducción"}}.
-- Window/Library:RegisterTranslations(language, dictionary) refreshes enrolled UI immediately.
-- Optional LocaleKey/DescriptionKey/TooltipKey/TextKey/PlaceholderKey/OptionKeys; Localize=false opts out.
-- Custom text without a dictionary entry falls back to its original source; user-entered values never translate.
-- Preferences: Neron/End/{Theme,Autoload}.json; profiles: Neron/<sanitized game>/Settings/<name>.json.
-- Without filesystem APIs the entire UI still works; persistence returns a descriptive failure.
-- Readback/rollback protects saves where possible; executor APIs cannot guarantee crash-atomic writes.
local S = {
    Tween = game:GetService("TweenService"),
    Input = game:GetService("UserInputService"),
    Players = game:GetService("Players"),
    Core = game:GetService("CoreGui"),
    Text = game:GetService("TextService"),
    Http = game:GetService("HttpService"),
    Marketplace = game:GetService("MarketplaceService"),
}
local Theme = {
    AppBackground = Color3.fromRGB(24, 23, 28),
    WindowBackground = Color3.fromRGB(14, 13, 18),
    SidebarBackground = Color3.fromRGB(16, 15, 20),
    ContentBackground = Color3.fromRGB(15, 14, 19),
    RowBackground = Color3.fromRGB(16, 15, 20),
    RowHover = Color3.fromRGB(18, 17, 23),
    PopoverBackground = Color3.fromRGB(12, 11, 17),
    InputBackground = Color3.fromRGB(18, 17, 23),
    Separator = Color3.fromRGB(24, 23, 29),
    BorderWeak = Color3.fromRGB(26, 25, 33),
    BorderStrong = Color3.fromRGB(58, 55, 78),
    TextPrimary = Color3.fromRGB(220, 219, 225),
    TextSecondary = Color3.fromRGB(67, 65, 75),
    TextMuted = Color3.fromRGB(53, 51, 60),
    TextDisabled = Color3.fromRGB(36, 35, 43),
    Accent = Color3.fromRGB(116, 111, 177),
    AccentHover = Color3.fromRGB(130, 124, 192),
    AccentPressed = Color3.fromRGB(90, 86, 143),
    AccentMuted = Color3.fromRGB(36, 33, 52),
    Success = Color3.fromRGB(98, 177, 106),
    Warning = Color3.fromRGB(183, 153, 92),
    Danger = Color3.fromRGB(203, 96, 105),
}
Theme.HeaderBackground = Color3.fromRGB(16, 15, 20)
Theme.RowPressed = Color3.fromRGB(21, 20, 27)
Theme.SurfaceSecondary = Color3.fromRGB(20, 19, 26)
Theme.SurfaceSelected = Color3.fromRGB(23, 22, 30)
Theme.SurfaceEdge = Color3.fromRGB(28, 27, 35)
Theme.ToggleTrackOff = Color3.fromRGB(22, 20, 28)
Theme.ToggleTrackOn = Color3.fromRGB(47, 43, 68)
Theme.ToggleKnobOff = Color3.fromRGB(48, 44, 58)
Theme.ToggleKnobOn = Color3.fromRGB(119, 113, 180)
Theme.SliderTrack = Color3.fromRGB(20, 19, 26)
Theme.SliderFill = Theme.Accent
Theme.SliderKnob = Theme.Accent
Theme.SliderCore = Color3.fromRGB(31, 28, 46)
Theme.DropdownBackground = Color3.fromRGB(19, 18, 25)
Theme.DropdownHover = Color3.fromRGB(23, 22, 31)
Theme.Overlay = Color3.new(0, 0, 0)
Theme.Shadow = Color3.new(0, 0, 0)
Theme.ButtonText = Color3.fromRGB(17, 15, 25)
Theme.SystemText = Color3.fromRGB(153, 150, 164)
local T = {
    Geometry = {
        Width = 872,
        Height = 548,
        DesktopWidth = 912,
        DesktopHeight = 543,
        ManualWidth = 500, -- UIs/FluentModded.lua CreateWindow Size
        ManualHeight = 480,
        Sidebar = 234,
        Header = 64,
        Strip = 40,
        ContentTop = 110,
        DirectContentTop = 70,
        SectionHeader = 44,
        SectionDescriptionHeader = 60,
        SectionRow = 44,
        ContentLeft = 12,
        ContentRight = 42,
        LabelInset = 16,
        Row = 64,
        DescriptionRow = 76,
        RowGap = 10,
        Control = 142,
        ValueGap = 16,
        DependentIndent = 18,
        DependentDim = 0.55,
        ControlLane = 228,
        Track = 10,
        Thumb = 10,
        ThumbCore = 4,
        Toggle = 36,
        AttachedSwatchInset = 64,
        ToggleHeight = 14,
        ToggleKnob = 10,
        ToggleInset = 2,
        PremiumBadge = 56,
        PremiumWidth = 290,
        PremiumHeight = 164,
        Swatch = 17,
        Scrollbar = 9,
        ScrollInset = 10,
        Option = 28,
        PopoverWidth = 160,
        PickerWidth = 180,
        PickerSV = 100,
        PickerRail = 8,
        SearchInset = 126,
        Button = 44,
        SidebarTab = 44,
        Category = 28,
        SettingsHeader = 64,
        SettingsNav = 156,
        SettingsHit = 44,
        SettingsReveal = 6,
    },
    Stepper = { Width = 142, Height = 26, HitWidth = 32, InputLimit = 32 },
    Dynamic = { Timeout = 15, Rows = 2, MinimumHeight = 84 },
    Radial = {
        Diameter = 320,
        InnerRatio = 0.36,
        Maximum = 8,
        GapAngle = 0.012,
        ScanStep = 1,
        HoldDelay = 0.14,
        DragThreshold = 8,
    },
    Spatial = {
        Breakpoint = 600,
        Inspector = 248,
        CanvasWidth = 360,
        CanvasHeight = 420,
        MaximumRegions = 32,
        InspectorHeight = 404,
    },
    Radius = { Window = 6, Row = 2, Section = 4, Popover = 3, Input = 2, Button = 3 },
    Spacing = { Tiny = 4, Small = 8, Normal = 12, Medium = 16, Large = 24, Wide = 32 },
    Type = {
        Brand = 18,
        Suffix = 9,
        PageTitle = 16,
        PageSubtitle = 11,
        Category = 10,
        Tab = 13,
        SubTab = 12,
        ElementTitle = 13,
        Description = 12,
        Value = 12,
        PopoverOption = 12,
    },
    Motion = { Micro = 0.10, Fast = 0.16, Normal = 0.18, Structural = 0.24 },
    Z = {
        Shell = 1,
        Content = 3,
        Dim = 20,
        Popover = 60,
        Search = 40,
        Settings = 50,
        Confirmation = 70,
        Toast = 80,
        Tooltip = 90,
    },
}
local U, Maid, Motion, Icons, Input, Overlay, Scroll = {}, {}, {}, {}, {}, {}, {}
local Window, Tab, SubTab, Control, Components = {}, {}, {}, {}, {}
local Presentation, Locale, Storage, Profiles, SettingsUI = {}, {}, {}, {}, {}
local Tooltip, Geometry, Premium, Dependency, Async, Webhook = {}, {}, {}, {}, {}, {}
local Visual, Radial, Spatial, Sections = {}, {}, {}, {}
local Library = { Version = "2.2.0", Tokens = T, Theme = Theme, Icons = {} }
Window.__index = Window
Tab.__index = Tab
SubTab.__index = SubTab
Control.__index = Control
Sections.__index = Sections
setmetatable(Sections, { __index = Control })
Sections.Group = setmetatable({}, { __index = Dependency })
Sections.Group.__index = Sections.Group

function Maid.new(motion)
    return setmetatable({ items = {}, dead = false, motion = motion }, { __index = Maid })
end
function Maid:Add(item)
    if self.dead then
        Maid.Clean(item)
    else
        self.items[item] = true
    end
    return item
end
function Maid.Clean(item)
    if typeof(item) == "RBXScriptConnection" then
        item:Disconnect()
    elseif typeof(item) == "Instance" then
        item:Destroy()
    elseif type(item) == "function" then
        item()
    elseif type(item) == "table" and item.Destroy then
        item:Destroy()
    end
end
function Maid:Remove(item, clean)
    self.items[item] = nil
    if clean then
        Maid.Clean(item)
    end
end
function Maid:After(seconds, fn, deferred)
    if self.dead then
        return
    end
    local thread, cancel
    cancel = function()
        if thread and coroutine.status(thread) == "suspended" then
            task.cancel(thread)
        end
    end
    local function run()
        self:Remove(cancel)
        if not self.dead then
            fn()
        end
    end
    thread = deferred and task.defer(run) or task.delay(seconds, run)
    self:Add(cancel)
    return cancel
end
function Maid:Destroy()
    if self.dead then
        return
    end
    self.dead = true
    for item in pairs(self.items) do
        self.items[item] = nil
        if typeof(item) == "Instance" and self.motion then
            self.motion:Tree(item)
        end
        local ok, err = pcall(Maid.Clean, item)
        if not ok then
            warn("[Neron cleanup] " .. tostring(err))
        end
    end
end

function Motion.new()
    return setmetatable({ leases = setmetatable({}, { __mode = "k" }) }, { __index = Motion })
end
function Motion:Cancel(obj, property)
    local slots = self.leases[obj]
    if not slots then
        return
    end
    local function stop(key, lease)
        slots[key] = nil
        lease.connection:Disconnect()
        lease.tween:Cancel()
    end
    if property then
        if slots[property] then
            stop(property, slots[property])
        end
    else
        for key, lease in pairs(slots) do
            stop(key, lease)
        end
        self.leases[obj] = nil
    end
end
function Motion:To(obj, duration, goals)
    if not obj.Parent then
        return
    end
    local slots = self.leases[obj]
    if not slots then
        slots = {}
        self.leases[obj] = slots
    end
    for property, value in pairs(goals) do
        local active = slots[property]
        if duration ~= 0 and active and active.goal == value then
            continue
        end
        self:Cancel(obj, property)
        if obj[property] == value then
            continue
        end
        if duration == 0 then
            obj[property] = value
        else
            local tween = S.Tween:Create(
                obj,
                TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { [property] = value }
            )
            local lease = { tween = tween, goal = value }
            slots[property] = lease
            lease.connection = tween.Completed:Connect(function()
                if slots[property] == lease then
                    slots[property] = nil
                end
                lease.connection:Disconnect()
            end)
            tween:Play()
        end
    end
end
function Motion:Tree(root)
    self:Cancel(root)
    for _, obj in ipairs(root:GetDescendants()) do
        self:Cancel(obj)
    end
end
function Motion:Destroy()
    for obj in pairs(self.leases) do
        self:Cancel(obj)
    end
end
U.owners = setmetatable({}, { __mode = "kv" })
function U.new(class, props, parent)
    local obj = Instance.new(class)
    if obj:IsA("GuiObject") then
        obj.BorderSizePixel = 0
        obj.BackgroundTransparency = 1
    end
    if obj:IsA("GuiButton") then
        obj.AutoButtonColor = false
        if obj:IsA("TextButton") then
            obj.Text = ""
        end
    end
    for key, value in pairs(props or {}) do
        obj[key] = value
    end
    obj.Parent = parent
    local owner = parent and U.owners[parent]
    if owner then
        U.owners[obj] = owner
        for _, property in ipairs({ "BackgroundColor3", "TextColor3", "PlaceholderColor3", "ImageColor3", "Color" }) do
            local color = props and props[property]
            if typeof(color) == "Color3" then
                for token, value in pairs(owner.theme) do
                    if color == value then
                        U.bind(owner, obj, property, token)
                        break
                    end
                end
            end
        end
    end
    return obj
end
function U.corner(obj, radius)
    return U.new("UICorner", { CornerRadius = UDim.new(0, radius) }, obj)
end
function U.stroke(obj, color, thickness)
    return U.new(
        "UIStroke",
        { Color = color, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
        obj
    )
end
function U.label(parent, text, size, color, props)
    local p = {
        Text = tostring(text or ""),
        Font = Enum.Font.Gotham,
        TextSize = size,
        TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Size = UDim2.fromScale(1, 1),
        ZIndex = parent.ZIndex + 1,
    }
    for key, value in pairs(props or {}) do
        p[key] = value
    end
    return U.new("TextLabel", p, parent)
end
function U.connect(bag, signal, fn)
    return bag:Add(signal:Connect(fn))
end
function U.finite(value, fallback)
    local n = tonumber(value)
    if not n or n ~= n or n == math.huge or n == -math.huge then
        return fallback
    end
    return n
end
function U.copy(v)
    return type(v) == "table" and table.clone(v) or v
end
function U.equal(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in pairs(a) do
        if not U.equal(value, b[key]) then
            return false
        end
    end
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    return true
end
function U.remove(list, item)
    local i = table.find(list, item)
    if i then
        table.remove(list, i)
    end
end
function U.point(input)
    return Vector2.new(input.Position.X, input.Position.Y)
end
function U.inside(obj, p)
    if not obj or not obj.Parent or not obj.Visible then
        return false
    end
    local a, b = obj.AbsolutePosition, obj.AbsoluteSize
    return p.X >= a.X and p.Y >= a.Y and p.X <= a.X + b.X and p.Y <= a.Y + b.Y
end
function U.primary(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
function U.width(text, size, font)
    return S.Text:GetTextSize(tostring(text), size, font or Enum.Font.Gotham, Vector2.new(2000, 100)).X
end
function U.bind(w, obj, property, token)
    local bindings = w.bindings[obj]
    if not bindings then
        bindings = {}
        w.bindings[obj] = bindings
    end
    bindings[property] = token
    obj[property] = w.theme[token]
end
function U.frame(parent, props, w, token)
    local f = U.new("Frame", props, parent)
    if token then
        f.BackgroundTransparency = 0
        U.bind(w, f, "BackgroundColor3", token)
    end
    return f
end
function U.button(parent, props)
    return U.new("TextButton", props, parent)
end
function U.focusRelease(w)
    local box = S.Input:GetFocusedTextBox()
    if box and box:IsDescendantOf(w.gui) then
        box:ReleaseFocus()
    end
end
function U.warn(name, err)
    warn("[Neron " .. tostring(name) .. "] " .. tostring(err))
end

-- Native vector icons are the deterministic fallback. Asset ids/registry entries override them.
-- Geometry is normalized from Lucide's canonical 24x24, stroke-2, round-cap/round-join language
-- and rendered through Neron's existing Frame/UIStroke pipeline; no runtime HTTP or image dependency is used.
function Icons.line(parent, x1, y1, x2, y2, color, width)
    local dx, dy = x2 - x1, y2 - y1
    local line = U.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale((x1 + x2) / 2, (y1 + y2) / 2),
        Size = UDim2.new(math.sqrt(dx * dx + dy * dy), 0, 0, width or 1.4),
        Rotation = math.deg(math.atan2(dy, dx)),
        BackgroundTransparency = 0,
        BackgroundColor3 = color,
        ZIndex = parent.ZIndex,
    }, parent)
    -- Lucide uses round caps/joins. A tiny UICorner keeps Neko's Frame renderer while
    -- matching that visual contract at the 12/14 px sizes used by SubTabs/Tabs.
    U.corner(line, 100)
    return line
end
function Icons.ring(parent, x, y, r, color, width)
    local f = U.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(x, y),
        Size = UDim2.fromScale(r * 2, r * 2),
        ZIndex = parent.ZIndex,
    }, parent)
    U.corner(f, 100)
    U.stroke(f, color, width or 1.4)
    return f
end
function Icons.poly(parent, points, color, width, closed)
    for i = 1, #points - 1 do
        local a, b = points[i], points[i + 1]
        Icons.line(parent, a[1], a[2], b[1], b[2], color, width)
    end
    if closed and #points > 2 then
        local a, b = points[#points], points[1]
        Icons.line(parent, a[1], a[2], b[1], b[2], color, width)
    end
end
function Icons.arc(parent, cx, cy, r, a1, a2, color, width, steps)
    -- A minimum of eight chords avoids visibly faceted Lucide curves at small sizes.
    steps = math.max(steps or 8, 8)
    local px, py
    for i = 0, steps do
        local t = a1 + (a2 - a1) * (i / steps)
        local x, y = cx + math.cos(t) * r, cy + math.sin(t) * r
        if px then
            Icons.line(parent, px, py, x, y, color, width)
        end
        px, py = x, y
    end
end

-- stylua: ignore start
local function iconLine(x1,y1,x2,y2) return {"line",x1,y1,x2,y2} end
local function iconRing(x,y,r) return {"ring",x,y,r} end
local function iconPoly(points, closed) return {"poly",points,closed == true} end
local function iconArc(cx,cy,r,a1,a2,steps) return {"arc",cx,cy,r,a1,a2,steps or 6} end
local function iconBar(x,y,w,h,rotation) return {"bar",x,y,w,h,rotation or 0} end
local function rect(x1,y1,x2,y2)
    return {iconLine(x1,y1,x2,y1), iconLine(x2,y1,x2,y2), iconLine(x2,y2,x1,y2), iconLine(x1,y2,x1,y1)}
end
local function append(dst, src)
    for _, v in ipairs(src) do dst[#dst+1] = v end
    return dst
end
local function copy(src)
    local out = {}
    for _, v in ipairs(src) do out[#out+1] = v end
    return out
end
local NativeIcons, IconMeta = {}, {}
local function define(name, commands, meta)
    assert(type(name) == "string" and NativeIcons[name] == nil, "Neron duplicate native icon: " .. tostring(name))
    assert(type(commands) == "table" and #commands > 0, "Neron icon geometry is empty: " .. tostring(name))
    NativeIcons[name] = commands
    if meta then
        IconMeta[name] = meta
    end
end
local pi = math.pi

local function gear(teeth)
    local c = {iconRing(.5,.5,.16), iconRing(.5,.5,.31)}
    for i=0,(teeth or 8)-1 do
        local a=i*2*pi/(teeth or 8)
        c[#c+1]=iconLine(.5+math.cos(a)*.33,.5+math.sin(a)*.33,.5+math.cos(a)*.43,.5+math.sin(a)*.43)
    end
    return c
end
local function shieldBase()
    return {iconPoly({{.5,.12},{.8,.23},{.76,.58},{.66,.76},{.5,.88},{.34,.76},{.24,.58},{.2,.23}},true)}
end
local function chartAxes()
    return {iconLine(.18,.16,.18,.82),iconLine(.18,.82,.84,.82)}
end
local function mapBase()
    return {iconPoly({{.16,.24},{.38,.16},{.62,.25},{.84,.17},{.84,.76},{.62,.84},{.38,.75},{.16,.83}},true),iconLine(.38,.16,.38,.75),iconLine(.62,.25,.62,.84)}
end
local function pinBase()
    return {iconRing(.5,.37,.13),iconPoly({{.37,.37},{.4,.56},{.5,.82},{.6,.56},{.63,.37}},false)}
end
local function packageBase(opened)
    local c={iconPoly({{.2,.32},{.5,.16},{.8,.32},{.8,.72},{.5,.86},{.2,.72}},true),iconLine(.2,.32,.5,.48),iconLine(.8,.32,.5,.48),iconLine(.5,.48,.5,.86)}
    if opened then c[#c+1]=iconLine(.2,.32,.12,.22)
c[#c+1]=iconLine(.8,.32,.88,.22) end
    return c
end
local function swordBase(flip)
    if not flip then
        return {iconLine(.28,.76,.72,.24),iconLine(.65,.2,.8,.16),iconLine(.8,.16,.76,.31),iconLine(.23,.67,.37,.81),iconLine(.2,.84,.3,.74)}
    end
    return {iconLine(.72,.76,.28,.24),iconLine(.35,.2,.2,.16),iconLine(.2,.16,.24,.31),iconLine(.77,.67,.63,.81),iconLine(.8,.84,.7,.74)}
end
local function eyeBase()
    return {iconArc(.5,.5,.38,pi,2*pi,8),iconArc(.5,.5,.38,0,pi,8),iconRing(.5,.5,.11)}
end
local function gamepadBase()
    return {iconArc(.5,.56,.36,pi,2*pi,8),iconPoly({{.14,.56},{.18,.76},{.3,.82},{.4,.7},{.6,.7},{.7,.82},{.82,.76},{.86,.56}},false),iconLine(.28,.5,.28,.66),iconLine(.2,.58,.36,.58),iconRing(.68,.54,.035),iconRing(.77,.62,.035)}
end
local function coinStack()
    return {iconRing(.4,.62,.18),iconRing(.62,.38,.18),iconLine(.22,.62,.22,.73),iconLine(.58,.38,.58,.49),iconLine(.76,.38,.76,.49)}
end

-- Core / automation
define("settings", gear(8), {scale=.98})
define("cog", append(gear(6), {iconRing(.5,.5,.07)}))
define("wrench", {iconArc(.35,.3,.16,-.5,2.2,6),iconLine(.43,.42,.76,.75),iconRing(.78,.78,.07)})
define("hammer", {iconPoly({{.22,.25},{.45,.12},{.58,.26},{.35,.39}},true),iconLine(.4,.36,.76,.78),iconLine(.7,.84,.82,.72)})
define("toolbox", append(rect(.18,.35,.82,.78),{iconPoly({{.36,.35},{.39,.24},{.61,.24},{.64,.35}},false),iconLine(.18,.5,.82,.5),iconLine(.46,.5,.46,.6),iconLine(.54,.5,.54,.6)}))
define("command", {iconArc(.35,.35,.14,pi/2,2*pi,6),iconArc(.65,.35,.14,pi,2.5*pi,6),iconArc(.35,.65,.14,-pi/2,pi,6),iconArc(.65,.65,.14,0,1.5*pi,6),iconLine(.35,.21,.65,.79),iconLine(.21,.35,.79,.65)})
define("terminal", append(rect(.15,.2,.85,.8),{iconLine(.28,.38,.4,.5),iconLine(.4,.5,.28,.62),iconLine(.5,.63,.7,.63)}))
define("code", {iconLine(.38,.28,.2,.5),iconLine(.2,.5,.38,.72),iconLine(.62,.28,.8,.5),iconLine(.8,.5,.62,.72),iconLine(.56,.2,.44,.8)})
define("square-code", append(rect(.14,.14,.86,.86),{iconLine(.42,.34,.3,.5),iconLine(.3,.5,.42,.66),iconLine(.58,.34,.7,.5),iconLine(.7,.5,.58,.66)}))
define("blocks", {iconPoly({{.2,.26},{.36,.18},{.52,.26},{.36,.34}},true),iconPoly({{.48,.48},{.64,.4},{.8,.48},{.64,.56}},true),iconPoly({{.2,.7},{.36,.62},{.52,.7},{.36,.78}},true),iconLine(.36,.34,.36,.62),iconLine(.52,.26,.64,.4)})
define("bot", append(rect(.2,.3,.8,.76),{iconLine(.5,.3,.5,.18),iconRing(.5,.14,.04),iconRing(.36,.5,.045),iconRing(.64,.5,.045),iconLine(.36,.64,.64,.64),iconLine(.12,.44,.2,.44),iconLine(.8,.44,.88,.44)}))
define("brain-circuit", {iconArc(.43,.5,.25,pi/2,3*pi/2,7),iconArc(.57,.5,.25,-pi/2,pi/2,7),iconLine(.5,.25,.5,.75),iconLine(.3,.42,.42,.42),iconLine(.58,.58,.72,.58),iconRing(.27,.42,.03),iconRing(.75,.58,.03),iconLine(.38,.7,.38,.82),iconRing(.38,.85,.03)})
define("sparkles", {iconPoly({{.5,.14},{.56,.39},{.8,.45},{.56,.51},{.5,.76},{.44,.51},{.2,.45},{.44,.39}},true),iconPoly({{.77,.16},{.8,.25},{.89,.28},{.8,.31},{.77,.4},{.74,.31},{.65,.28},{.74,.25}},true)})
define("zap", {iconPoly({{.56,.12},{.24,.55},{.47,.55},{.41,.88},{.76,.43},{.53,.43}},true)})
define("flame", {iconPoly({{.5,.12},{.62,.34},{.58,.47},{.72,.42},{.78,.58},{.72,.76},{.58,.86},{.4,.84},{.25,.72},{.22,.55},{.34,.39},{.38,.58},{.5,.48}},true)})
define("rocket", {iconPoly({{.5,.13},{.65,.27},{.7,.52},{.5,.7},{.3,.52},{.35,.27}},true),iconRing(.5,.38,.08),iconLine(.35,.57,.23,.72),iconLine(.65,.57,.77,.72),iconLine(.45,.73,.4,.87),iconLine(.55,.73,.6,.87)})
define("wand-sparkles", {iconLine(.26,.78,.68,.36),iconLine(.2,.72,.32,.84),iconLine(.62,.3,.74,.42),iconPoly({{.76,.12},{.79,.21},{.88,.24},{.79,.27},{.76,.36},{.73,.27},{.64,.24},{.73,.21}},true)})

-- Security / visual
define("shield", shieldBase())
define("shield-check", append(shieldBase(),{iconLine(.36,.5,.46,.6),iconLine(.46,.6,.66,.38)}))
define("shield-alert", append(shieldBase(),{iconLine(.5,.35,.5,.57),iconRing(.5,.68,.025)}))
define("shield-off", append(shieldBase(),{iconLine(.18,.18,.82,.82)}))
define("lock", append({iconArc(.5,.37,.2,pi,2*pi,7),iconLine(.3,.37,.3,.47),iconLine(.7,.37,.7,.47)}, append(rect(.22,.46,.78,.84), {iconLine(.5,.58,.5,.7)})))
define("lock-keyhole", append({iconArc(.5,.37,.2,pi,2*pi,7),iconLine(.3,.37,.3,.47),iconLine(.7,.37,.7,.47)}, append(rect(.22,.46,.78,.84), {iconRing(.5,.62,.04),iconLine(.5,.66,.5,.73)})))
define("eye", eyeBase())
define("eye-off", append(eyeBase(),{iconLine(.18,.18,.82,.82)}))
define("scan-eye", append(eyeBase(),{iconLine(.15,.3,.15,.15),iconLine(.15,.15,.3,.15),iconLine(.85,.3,.85,.15),iconLine(.85,.15,.7,.15),iconLine(.15,.7,.15,.85),iconLine(.15,.85,.3,.85),iconLine(.85,.7,.85,.85),iconLine(.85,.85,.7,.85)}))
define("fingerprint-pattern", {iconArc(.5,.55,.28,pi,2*pi,8),iconArc(.5,.55,.2,pi,2*pi,7),iconArc(.5,.55,.12,pi,2*pi,6),iconLine(.22,.55,.22,.68),iconLine(.78,.55,.78,.68),iconArc(.5,.68,.28,0,pi,8)})
define("target", {iconRing(.5,.5,.35),iconRing(.5,.5,.18),iconRing(.5,.5,.04)})
define("crosshair", {iconRing(.5,.5,.25),iconLine(.5,.12,.5,.34),iconLine(.5,.66,.5,.88),iconLine(.12,.5,.34,.5),iconLine(.66,.5,.88,.5)})
define("focus", {iconLine(.18,.36,.18,.18),iconLine(.18,.18,.36,.18),iconLine(.82,.36,.82,.18),iconLine(.82,.18,.64,.18),iconLine(.18,.64,.18,.82),iconLine(.18,.82,.36,.82),iconLine(.82,.64,.82,.82),iconLine(.82,.82,.64,.82),iconRing(.5,.5,.1)})
define("radar", {iconRing(.5,.5,.34),iconRing(.5,.5,.2),iconLine(.5,.5,.76,.27),iconRing(.62,.43,.035)})

-- Combat / rewards
define("sword", swordBase(false), {scale=1.05})
define("swords", append(swordBase(false),swordBase(true)), {scale=.96})
define("skull", {iconArc(.5,.43,.3,pi,2*pi,8),iconLine(.2,.43,.24,.7),iconLine(.76,.7,.8,.43),iconLine(.24,.7,.38,.78),iconLine(.62,.78,.76,.7),iconRing(.38,.5,.055),iconRing(.62,.5,.055),iconLine(.45,.68,.45,.8),iconLine(.55,.68,.55,.8)})
define("crown", {iconPoly({{.18,.3},{.34,.56},{.5,.28},{.66,.56},{.82,.3},{.76,.76},{.24,.76}},true),iconLine(.24,.66,.76,.66)})
define("trophy", {iconPoly({{.3,.2},{.7,.2},{.66,.53},{.57,.63},{.43,.63},{.34,.53}},true),iconArc(.28,.35,.16,pi/2,3*pi/2,6),iconArc(.72,.35,.16,-pi/2,pi/2,6),iconLine(.5,.63,.5,.78),iconLine(.36,.82,.64,.82)})
define("medal", {iconRing(.5,.62,.18),iconLine(.38,.46,.28,.18),iconLine(.48,.45,.4,.18),iconLine(.52,.45,.6,.18),iconLine(.62,.46,.72,.18),iconPoly({{.5,.52},{.54,.59},{.62,.6},{.56,.66},{.58,.74},{.5,.7},{.42,.74},{.44,.66},{.38,.6},{.46,.59}},true)})
define("award", {iconRing(.5,.42,.2),iconPoly({{.38,.58},{.32,.86},{.5,.75},{.68,.86},{.62,.58}},false),iconPoly({{.5,.28},{.54,.38},{.65,.38},{.56,.45},{.59,.56},{.5,.5},{.41,.56},{.44,.45},{.35,.38},{.46,.38}},true)})
define("gem", {iconPoly({{.3,.18},{.7,.18},{.84,.38},{.5,.84},{.16,.38}},true),iconLine(.16,.38,.84,.38),iconLine(.3,.18,.4,.38),iconLine(.7,.18,.6,.38),iconLine(.4,.38,.5,.84),iconLine(.6,.38,.5,.84)})
define("coins", coinStack())
define("hand-coins", append(coinStack(),{iconPoly({{.15,.72},{.34,.72},{.48,.82},{.72,.72},{.86,.64}},false),iconLine(.15,.72,.15,.84)}))
define("wallet", append(rect(.16,.28,.84,.76),{iconLine(.16,.38,.72,.38),iconPoly({{.62,.46},{.86,.46},{.86,.66},{.62,.66}},true),iconRing(.69,.56,.025)}))
define("banknote", append(rect(.14,.26,.86,.74),{iconRing(.5,.5,.13),iconLine(.2,.34,.3,.34),iconLine(.7,.66,.8,.66)}))
define("dollar-sign", {iconLine(.5,.16,.5,.84),iconArc(.5,.38,.2,.55*pi,1.5*pi,7),iconArc(.5,.62,.2,-.45*pi,.5*pi,7)})

-- Charts / progression
define("chart-line", append(chartAxes(),{iconPoly({{.26,.68},{.4,.5},{.52,.59},{.72,.31}},false)}))
define("chart-pie", {iconArc(.48,.52,.3,.08*pi,1.5*pi,10),iconLine(.48,.22,.48,.52),iconLine(.48,.52,.77,.52),iconArc(.55,.45,.3,-.5*pi,0,5)})
define("chart-bar", append(chartAxes(),{iconLine(.3,.7,.3,.56),iconLine(.48,.7,.48,.4),iconLine(.66,.7,.66,.28)}))
define("chart-area", append(chartAxes(),{iconPoly({{.22,.68},{.39,.48},{.52,.58},{.74,.3},{.74,.76},{.22,.76}},true)}))
define("chart-column", append(chartAxes(),{iconPoly({{.27,.72},{.27,.57},{.37,.57},{.37,.72}},true),iconPoly({{.45,.72},{.45,.42},{.55,.42},{.55,.72}},true),iconPoly({{.63,.72},{.63,.3},{.73,.3},{.73,.72}},true)}))
define("chart-column-increasing", append(chartAxes(),{iconPoly({{.25,.72},{.25,.62},{.35,.62},{.35,.72}},true),iconPoly({{.43,.72},{.43,.5},{.53,.5},{.53,.72}},true),iconPoly({{.61,.72},{.61,.35},{.71,.35},{.71,.72}},true),iconLine(.28,.46,.7,.22),iconLine(.7,.22,.62,.22),iconLine(.7,.22,.7,.3)}))
define("chart-no-axes-combined", {iconPoly({{.2,.72},{.36,.55},{.5,.62},{.72,.34},{.82,.42}},false),iconLine(.25,.72,.25,.58),iconLine(.45,.72,.45,.48),iconLine(.65,.72,.65,.38)})
define("activity", {iconPoly({{.14,.52},{.3,.52},{.39,.28},{.52,.74},{.62,.44},{.72,.52},{.86,.52}},false)})
define("gauge", {iconArc(.5,.64,.32,pi,2*pi,9),iconLine(.5,.64,.68,.39),iconRing(.5,.64,.04),iconLine(.25,.66,.18,.66),iconLine(.75,.66,.82,.66)})
define("circle-gauge", append({iconRing(.5,.5,.36)}, {iconArc(.5,.57,.24,pi,2*pi,8),iconLine(.5,.57,.66,.39),iconRing(.5,.57,.035)}))
define("trending-up-down", {iconPoly({{.17,.63},{.35,.45},{.49,.57},{.7,.31},{.84,.31}},false),iconLine(.84,.31,.76,.23),iconLine(.84,.31,.76,.39),iconPoly({{.17,.76},{.32,.64},{.48,.73},{.65,.58},{.84,.74}},false)})

-- World / teleport
define("map", mapBase())
define("map-pin", append(mapBase(),pinBase()))
define("map-pinned", append(pinBase(),{iconLine(.18,.74,.38,.66),iconLine(.62,.66,.82,.74),iconLine(.38,.66,.5,.72),iconLine(.5,.72,.62,.66)}))
define("map-pin-search", append(pinBase(),{iconRing(.72,.7,.1),iconLine(.79,.77,.87,.85)}))
define("navigation", {iconPoly({{.5,.12},{.78,.82},{.5,.67},{.22,.82}},true),iconLine(.5,.67,.5,.36)}, {scale=.94})
define("compass", {iconRing(.5,.5,.36),iconPoly({{.6,.3},{.54,.54},{.3,.6},{.46,.46}},true)})
define("locate", {iconRing(.5,.5,.2),iconLine(.5,.1,.5,.25),iconLine(.5,.75,.5,.9),iconLine(.1,.5,.25,.5),iconLine(.75,.5,.9,.5)})
define("locate-fixed", append({iconRing(.5,.5,.2),iconRing(.5,.5,.04)}, {iconLine(.5,.1,.5,.25),iconLine(.5,.75,.5,.9),iconLine(.1,.5,.25,.5),iconLine(.75,.5,.9,.5)}))
define("signpost", {iconLine(.5,.15,.5,.86),iconPoly({{.24,.26},{.72,.26},{.82,.38},{.72,.5},{.24,.5}},true),iconLine(.38,.86,.62,.86)})
define("signpost-big", {iconLine(.5,.12,.5,.88),iconPoly({{.16,.22},{.7,.22},{.84,.38},{.7,.54},{.16,.54}},true),iconLine(.34,.88,.66,.88)})
define("milestone", {iconLine(.22,.18,.22,.84),iconPoly({{.22,.25},{.7,.25},{.82,.4},{.7,.55},{.22,.55}},true),iconRing(.22,.18,.035),iconRing(.22,.84,.035)})
define("road", {iconLine(.37,.12,.28,.88),iconLine(.63,.12,.72,.88),iconLine(.5,.16,.5,.31),iconLine(.5,.42,.5,.58),iconLine(.5,.69,.5,.84)})
define("waypoints", {iconRing(.25,.28,.09),iconRing(.75,.72,.09),iconLine(.25,.37,.25,.48),iconArc(.5,.5,.25,pi,0,7),iconLine(.75,.52,.75,.63)})
define("house", {iconPoly({{.16,.45},{.5,.18},{.84,.45},{.84,.82},{.62,.82},{.62,.58},{.38,.58},{.38,.82},{.16,.82}},true)})
define("castle", {iconPoly({{.18,.84},{.18,.36},{.28,.36},{.28,.24},{.38,.24},{.38,.36},{.62,.36},{.62,.24},{.72,.24},{.72,.36},{.82,.36},{.82,.84}},false),iconLine(.18,.84,.82,.84),iconArc(.5,.84,.12,pi,2*pi,6),iconLine(.5,.72,.5,.84)})
define("mountain", {iconPoly({{.12,.8},{.39,.3},{.5,.47},{.6,.34},{.88,.8}},false),iconLine(.39,.3,.47,.45),iconLine(.47,.45,.52,.39)})
define("mountain-snow", {iconPoly({{.1,.82},{.36,.28},{.5,.52},{.62,.34},{.9,.82}},false),iconPoly({{.29,.43},{.36,.28},{.44,.42},{.5,.52}},false),iconPoly({{.55,.45},{.62,.34},{.7,.47}},false)})

-- Farming / resources
define("tractor", {iconRing(.3,.72,.15),iconRing(.72,.7,.11),iconPoly({{.25,.57},{.25,.4},{.48,.4},{.58,.6},{.78,.6}},false),iconLine(.48,.4,.48,.24),iconLine(.48,.24,.65,.24),iconLine(.65,.24,.7,.6),iconLine(.2,.57,.12,.57),iconLine(.58,.6,.58,.72)}, {scale=.95,y=-.005})
define("sprout", {iconLine(.5,.82,.5,.42),iconArc(.38,.42,.18,0,pi,6),iconArc(.62,.52,.18,pi,2*pi,6),iconLine(.5,.42,.32,.27),iconLine(.5,.52,.7,.37)})
define("pickaxe", {iconArc(.48,.31,.28,pi,2*pi,8),iconLine(.48,.31,.72,.78),iconLine(.66,.82,.78,.74)})
define("shovel", {iconLine(.5,.18,.5,.62),iconRing(.5,.18,.07),iconPoly({{.34,.62},{.66,.62},{.6,.82},{.5,.88},{.4,.82}},true)})
define("axe", {iconLine(.56,.25,.38,.82),iconPoly({{.5,.28},{.62,.17},{.82,.27},{.68,.48}},true),iconLine(.32,.84,.45,.78)})
define("leaf", {iconPoly({{.2,.72},{.28,.35},{.58,.18},{.82,.2},{.8,.48},{.58,.75},{.2,.72}},true),iconLine(.22,.72,.7,.3),iconLine(.45,.5,.45,.67),iconLine(.55,.43,.7,.43)})
define("tree-palm", {iconLine(.5,.38,.42,.86),iconLine(.5,.38,.26,.24),iconLine(.5,.38,.72,.2),iconLine(.5,.38,.78,.43),iconLine(.5,.38,.29,.51),iconArc(.28,.26,.14,pi,2*pi,5),iconArc(.72,.22,.14,pi,2*pi,5)})
define("plant-pot", {iconPoly({{.26,.58},{.74,.58},{.68,.84},{.32,.84}},true),iconLine(.5,.58,.5,.32),iconArc(.38,.32,.14,0,pi,5),iconArc(.62,.38,.14,pi,2*pi,5)})
define("fishing-rod", {iconArc(.42,.42,.33,-pi/2,0,8),iconLine(.42,.09,.42,.72),iconLine(.75,.42,.75,.72),iconArc(.75,.78,.06,-pi/2,pi,5)})
define("fishing-hook", {iconLine(.5,.16,.5,.64),iconArc(.5,.65,.2,0,pi,7),iconLine(.3,.65,.3,.56),iconLine(.3,.56,.39,.62)})

-- Inventory / system
define("package", packageBase(false))
define("package-open", packageBase(true))
define("package-search", append(packageBase(false),{iconRing(.72,.7,.1),iconLine(.79,.77,.88,.86)}))
define("boxes", {iconPoly({{.14,.3},{.32,.2},{.5,.3},{.32,.4}},true),iconPoly({{.5,.3},{.68,.2},{.86,.3},{.68,.4}},true),iconPoly({{.32,.58},{.5,.48},{.68,.58},{.5,.68}},true),iconLine(.32,.4,.32,.58),iconLine(.68,.4,.68,.58),iconLine(.5,.3,.5,.48)})
define("backpack", append({iconArc(.5,.34,.2,pi,2*pi,7)}, append(rect(.23,.34,.77,.84), {iconLine(.23,.5,.77,.5),iconPoly({{.36,.34},{.38,.2},{.62,.2},{.64,.34}},false),iconLine(.38,.66,.62,.66)})), {scale=.95})
define("shopping-bag", {iconPoly({{.22,.34},{.78,.34},{.74,.84},{.26,.84}},true),iconArc(.5,.36,.18,pi,2*pi,6)})
define("shopping-cart", {iconLine(.14,.22,.24,.22),iconPoly({{.24,.22},{.32,.62},{.72,.62},{.82,.34},{.28,.34}},false),iconLine(.32,.62,.28,.72),iconLine(.28,.72,.72,.72),iconRing(.34,.82,.045),iconRing(.68,.82,.045)})
define("archive", append(rect(.18,.28,.82,.8),{iconPoly({{.14,.18},{.86,.18},{.82,.3},{.18,.3}},true),iconLine(.4,.48,.6,.48)}))
define("database", {iconArc(.5,.28,.3,0,2*pi,10),iconLine(.2,.28,.2,.72),iconLine(.8,.28,.8,.72),iconArc(.5,.5,.3,0,pi,8),iconArc(.5,.72,.3,0,pi,8)})
define("hard-drive", append(rect(.16,.24,.84,.76),{iconLine(.2,.6,.8,.6),iconRing(.72,.68,.035),iconRing(.6,.68,.035)}))
define("cpu", append(rect(.26,.26,.74,.74),{iconPoly({{.36,.36},{.64,.36},{.64,.64},{.36,.64}},true),iconLine(.34,.16,.34,.26),iconLine(.5,.16,.5,.26),iconLine(.66,.16,.66,.26),iconLine(.34,.74,.34,.84),iconLine(.5,.74,.5,.84),iconLine(.66,.74,.66,.84),iconLine(.16,.34,.26,.34),iconLine(.16,.5,.26,.5),iconLine(.16,.66,.26,.66),iconLine(.74,.34,.84,.34),iconLine(.74,.5,.84,.5),iconLine(.74,.66,.84,.66)}))
define("memory-stick", append(rect(.2,.3,.8,.7),{iconLine(.28,.2,.28,.3),iconLine(.42,.2,.42,.3),iconLine(.58,.2,.58,.3),iconLine(.72,.2,.72,.3),iconLine(.28,.7,.28,.8),iconLine(.42,.7,.42,.8),iconLine(.58,.7,.58,.8),iconLine(.72,.7,.72,.8),iconPoly({{.36,.4},{.64,.4},{.64,.6},{.36,.6}},true)}))

-- Player / game / utility
define("gamepad", gamepadBase(), {scale=.93})
define("gamepad-2", append(gamepadBase(),{iconLine(.43,.22,.57,.22),iconLine(.5,.15,.5,.29)}), {scale=.92})
define("joystick", {iconRing(.5,.78,.08),iconLine(.5,.7,.5,.36),iconRing(.5,.26,.12),iconPoly({{.25,.84},{.75,.84},{.7,.7},{.58,.66},{.42,.66},{.3,.7}},false)})
define("dumbbell", {iconLine(.24,.5,.76,.5),iconLine(.22,.34,.22,.66),iconLine(.3,.38,.3,.62),iconLine(.78,.34,.78,.66),iconLine(.7,.38,.7,.62),iconLine(.12,.42,.12,.58),iconLine(.88,.42,.88,.58)})
define("biceps-flexed", {iconArc(.42,.58,.26,.1*pi,1.15*pi,8),iconLine(.18,.64,.32,.78),iconLine(.32,.78,.58,.8),iconArc(.62,.54,.2,pi,2*pi,7),iconLine(.58,.34,.68,.2),iconLine(.68,.2,.8,.27),iconLine(.8,.27,.76,.43)})
define("timer", {iconRing(.5,.55,.3),iconLine(.5,.55,.5,.34),iconLine(.5,.55,.66,.64),iconLine(.42,.16,.58,.16),iconLine(.5,.16,.5,.25),iconLine(.72,.25,.8,.33)}, {scale=.97})

-- Extended canonical icon namespace (Lucide-derived silhouettes, Neko-native geometry).
-- Definitions stay declarative and are instantiated lazily by Icons.make.
local function userBase()
    return {
        iconRing(.5,.30,.12),
        iconArc(.5,.78,.28,pi,2*pi,9),
        iconLine(.22,.78,.22,.86),
        iconLine(.78,.78,.78,.86),
    }
end
local function calendarBase()
    return append(rect(.18,.24,.82,.84), {
        iconLine(.18,.40,.82,.40),
        iconLine(.32,.16,.32,.30),
        iconLine(.68,.16,.68,.30),
    })
end
local function fileBase()
    return {
        iconPoly({{.25,.14},{.60,.14},{.78,.32},{.78,.86},{.25,.86}},true),
        iconLine(.60,.14,.60,.32), iconLine(.60,.32,.78,.32),
    }
end
local function mediaFrame()
    return append(rect(.16,.22,.84,.78), {})
end
local function bellBase()
    return {
        iconArc(.5,.51,.25,pi,2*pi,9),
        iconLine(.25,.51,.25,.67), iconLine(.75,.51,.75,.67),
        iconLine(.25,.67,.18,.76), iconLine(.18,.76,.82,.76), iconLine(.82,.76,.75,.67),
        iconArc(.5,.78,.09,0,pi,6),
    }
end
local function speakerBase()
    return {
        iconPoly({{.20,.42},{.34,.42},{.54,.26},{.54,.74},{.34,.58},{.20,.58}},true),
    }
end
local function radioWaveBase()
    return {
        iconArc(.5,.5,.18,-.8,.8,6), iconArc(.5,.5,.30,-.8,.8,8),
        iconArc(.5,.5,.18,pi-.8,pi+.8,6), iconArc(.5,.5,.30,pi-.8,pi+.8,8),
        iconRing(.5,.5,.035),
    }
end
local function vehicleBase()
    return {
        iconPoly({{.18,.60},{.23,.43},{.35,.32},{.66,.32},{.77,.45},{.84,.50},{.84,.68},{.16,.68},{.16,.60}},true),
        iconRing(.30,.70,.08), iconRing(.70,.70,.08),
    }
end
local function shieldMini(cx, cy, s)
    return {iconPoly({
        {cx,cy-s*.55},{cx+s*.48,cy-s*.36},{cx+s*.42,cy+s*.17},{cx,cy+s*.55},{cx-s*.42,cy+s*.17},{cx-s*.48,cy-s*.36}
    },true)}
end
local function heartShape()
    return {
        iconPoly({{.50,.82},{.23,.56},{.20,.38},{.29,.26},{.42,.27},{.50,.37},{.58,.27},{.71,.26},{.80,.38},{.77,.56}},true)
    }
end

-- People / identity
-- Lucide User family: circular head + open shoulder/body contour, with canonical status overlays.
define("user", userBase(), {scale=1.03,y=-.005})
define("users", {
    iconRing(.42,.31,.10), iconRing(.68,.35,.085),
    iconArc(.40,.76,.24,pi,2*pi,8), iconLine(.16,.76,.16,.84), iconLine(.64,.76,.64,.84),
    iconArc(.68,.72,.18,pi,2*pi,7), iconLine(.86,.72,.86,.80),
}, {scale=1.02})
define("user-check", append(userBase(), {iconLine(.64,.56,.70,.62),iconLine(.70,.62,.82,.48)}), {scale=1.01})
define("user-search", append(userBase(), {iconRing(.69,.66,.11),iconLine(.77,.74,.87,.84)}), {scale=.98})
define("user-star", append(userBase(), {iconPoly({{.74,.49},{.77,.57},{.86,.57},{.79,.62},{.82,.71},{.74,.66},{.66,.71},{.69,.62},{.62,.57},{.71,.57}},true)}), {scale=.98})
define("user-key", append(userBase(), {iconRing(.69,.62,.075),iconLine(.76,.62,.88,.62),iconLine(.83,.62,.83,.69),iconLine(.88,.62,.88,.67)}), {scale=.97})
define("user-shield", append(userBase(), shieldMini(.72,.66,.22)), {scale=.96})
define("person-standing", {iconRing(.5,.19,.07),iconLine(.5,.28,.5,.58),iconLine(.5,.39,.31,.49),iconLine(.5,.39,.69,.49),iconLine(.5,.58,.36,.84),iconLine(.5,.58,.64,.84)}, {scale=1.04})
define("hand", {iconPoly({{.28,.55},{.28,.33},{.35,.29},{.41,.33},{.41,.20},{.48,.17},{.54,.22},{.54,.17},{.61,.15},{.67,.21},{.67,.25},{.74,.24},{.79,.31},{.78,.56},{.70,.75},{.57,.84},{.39,.79}},true),iconLine(.41,.33,.41,.54),iconLine(.54,.22,.54,.51),iconLine(.67,.25,.67,.52)}, {scale=.94})
define("hand-helping", {iconPoly({{.13,.58},{.29,.47},{.44,.52},{.58,.52},{.64,.57},{.58,.63},{.45,.63}},false),iconPoly({{.29,.47},{.38,.37},{.48,.35},{.58,.40},{.73,.51},{.87,.48},{.87,.66},{.72,.70},{.57,.79},{.36,.75},{.13,.66}},false),iconLine(.13,.58,.13,.66)}, {scale=.95})
define("heart-pulse", append(heartShape(), {iconLine(.18,.53,.32,.53),iconLine(.32,.53,.39,.40),iconLine(.39,.40,.48,.66),iconLine(.48,.66,.56,.49),iconLine(.56,.49,.68,.49),iconLine(.68,.49,.73,.42),iconLine(.73,.42,.82,.42)}), {scale=.94})
define("heart-handshake", append(heartShape(), {iconLine(.34,.50,.45,.59),iconLine(.45,.59,.52,.52),iconLine(.52,.52,.62,.60),iconLine(.40,.63,.48,.70),iconLine(.52,.70,.61,.62)}), {scale=.94})

-- Badges / status
define("star", {iconPoly({{.50,.14},{.59,.39},{.86,.39},{.64,.55},{.72,.82},{.50,.66},{.28,.82},{.36,.55},{.14,.39},{.41,.39}},true)}, {scale=.96})
define("sparkle", {iconPoly({{.50,.17},{.57,.40},{.80,.50},{.57,.60},{.50,.83},{.43,.60},{.20,.50},{.43,.40}},true)}, {scale=.98})
define("badge-percent", {iconPoly({{.50,.12},{.61,.18},{.73,.17},{.80,.27},{.88,.35},{.84,.48},{.88,.61},{.79,.71},{.73,.82},{.60,.82},{.50,.88},{.40,.82},{.27,.82},{.21,.71},{.12,.61},{.16,.48},{.12,.35},{.20,.27},{.27,.17},{.39,.18}},true),iconRing(.37,.38,.055),iconRing(.64,.63,.055),iconLine(.34,.69,.68,.31)}, {scale=.92})
define("badge-question-mark", {iconPoly({{.50,.12},{.61,.18},{.73,.17},{.80,.27},{.88,.35},{.84,.48},{.88,.61},{.79,.71},{.73,.82},{.60,.82},{.50,.88},{.40,.82},{.27,.82},{.21,.71},{.12,.61},{.16,.48},{.12,.35},{.20,.27},{.27,.17},{.39,.18}},true),iconArc(.50,.43,.12,pi,2*pi,6),iconLine(.62,.43,.50,.56),iconRing(.50,.68,.018)}, {scale=.92})
define("circle-check", {iconRing(.50,.50,.36),iconLine(.31,.50,.44,.63),iconLine(.44,.63,.70,.36)}, {scale=.96})
define("triangle-alert", {iconPoly({{.50,.13},{.88,.82},{.12,.82}},true),iconLine(.50,.35,.50,.57),iconRing(.50,.69,.018)}, {scale=.95})
define("info", {iconRing(.50,.50,.36),iconLine(.50,.45,.50,.69),iconRing(.50,.32,.018)}, {scale=.96})
define("check-check", {iconLine(.14,.48,.27,.61),iconLine(.27,.61,.49,.36),iconLine(.43,.55,.54,.66),iconLine(.54,.66,.84,.32)}, {scale=1.02})

-- Search / scan
-- "search" is the existing native glyph and intentionally remains the canonical registry key.
define("search-check", {iconRing(.43,.43,.26),iconLine(.62,.62,.84,.84),iconLine(.32,.43,.40,.51),iconLine(.40,.51,.55,.35)}, {scale=.98})
define("binoculars", {iconArc(.29,.62,.17,pi,2*pi,7),iconArc(.71,.62,.17,pi,2*pi,7),iconLine(.12,.62,.18,.81),iconLine(.46,.62,.40,.81),iconLine(.54,.62,.60,.81),iconLine(.88,.62,.82,.81),iconPoly({{.22,.62},{.30,.30},{.42,.30},{.47,.62}},false),iconPoly({{.53,.62},{.58,.30},{.70,.30},{.78,.62}},false),iconLine(.42,.43,.58,.43)}, {scale=.95})
define("telescope", {iconPoly({{.16,.36},{.66,.22},{.72,.42},{.22,.56}},true),iconPoly({{.66,.22},{.79,.18},{.85,.40},{.72,.42}},true),iconLine(.47,.51,.36,.84),iconLine(.52,.50,.66,.84),iconLine(.38,.64,.60,.64),iconRing(.50,.52,.035)}, {scale=.94,y=.005})
define("zoom-in", {iconRing(.42,.42,.26),iconLine(.61,.61,.84,.84),iconLine(.42,.30,.42,.54),iconLine(.30,.42,.54,.42)}, {scale=.98})
define("zoom-out", {iconRing(.42,.42,.26),iconLine(.61,.61,.84,.84),iconLine(.30,.42,.54,.42)}, {scale=.98})
define("scan", {iconLine(.15,.33,.15,.15),iconLine(.15,.15,.33,.15),iconLine(.67,.15,.85,.15),iconLine(.85,.15,.85,.33),iconLine(.15,.67,.15,.85),iconLine(.15,.85,.33,.85),iconLine(.67,.85,.85,.85),iconLine(.85,.85,.85,.67)}, {scale=.98})
define("scan-search", {iconLine(.13,.31,.13,.13),iconLine(.13,.13,.31,.13),iconLine(.69,.13,.87,.13),iconLine(.87,.13,.87,.31),iconLine(.13,.69,.13,.87),iconLine(.13,.87,.31,.87),iconLine(.69,.87,.87,.87),iconLine(.87,.87,.87,.69),iconRing(.48,.47,.15),iconLine(.59,.58,.72,.71)}, {scale=.95})
define("qr-code", {iconPoly({{.16,.16},{.38,.16},{.38,.38},{.16,.38}},true),iconPoly({{.62,.16},{.84,.16},{.84,.38},{.62,.38}},true),iconPoly({{.16,.62},{.38,.62},{.38,.84},{.16,.84}},true),iconLine(.51,.18,.51,.35),iconLine(.51,.35,.43,.43),iconLine(.43,.43,.32,.43),iconLine(.50,.62,.50,.75),iconLine(.50,.75,.62,.75),iconLine(.62,.62,.74,.62),iconLine(.74,.62,.74,.84),iconRing(.84,.84,.018)}, {scale=.96})
define("barcode", {iconLine(.18,.22,.18,.78),iconLine(.28,.22,.28,.78),iconLine(.38,.22,.38,.78),iconLine(.50,.22,.50,.78),iconLine(.62,.22,.62,.78),iconLine(.72,.22,.72,.78),iconLine(.82,.22,.82,.78)}, {scale=.96})

-- Notifications / time
define("bell", bellBase(), {scale=.98})
define("bell-ring", append(bellBase(), {iconArc(.50,.45,.39,-.75,-.18,4),iconArc(.50,.45,.39,pi+.18,pi+.75,4)}), {scale=.93})
define("alarm-clock", {iconRing(.50,.55,.28),iconLine(.50,.55,.50,.40),iconLine(.50,.55,.61,.64),iconLine(.26,.22,.16,.31),iconLine(.74,.22,.84,.31),iconLine(.32,.80,.24,.88),iconLine(.68,.80,.76,.88)}, {scale=.96})
define("clock", {iconRing(.50,.50,.36),iconLine(.50,.50,.50,.29),iconLine(.50,.50,.65,.59)}, {scale=.96})
define("hourglass", {iconLine(.24,.14,.76,.14),iconLine(.24,.86,.76,.86),iconPoly({{.30,.14},{.30,.32},{.50,.50},{.30,.68},{.30,.86}},false),iconPoly({{.70,.14},{.70,.32},{.50,.50},{.70,.68},{.70,.86}},false)}, {scale=.96})
define("calendar", calendarBase(), {scale=.96})
define("calendar-days", append(calendarBase(), {iconRing(.34,.54,.018),iconRing(.50,.54,.018),iconRing(.66,.54,.018),iconRing(.34,.69,.018),iconRing(.50,.69,.018),iconRing(.66,.69,.018)}), {scale=.94})
define("calendar-clock", append(calendarBase(), {iconRing(.67,.68,.14),iconLine(.67,.68,.67,.58),iconLine(.67,.68,.75,.73)}), {scale=.92})
define("calendar-range", append(calendarBase(), {iconLine(.32,.55,.68,.55),iconLine(.32,.69,.58,.69),iconRing(.28,.55,.018),iconRing(.72,.69,.018)}), {scale=.94})
define("list-clock", {iconLine(.18,.28,.52,.28),iconLine(.18,.45,.48,.45),iconLine(.18,.62,.42,.62),iconRing(.68,.62,.19),iconLine(.68,.62,.68,.50),iconLine(.68,.62,.78,.68)}, {scale=.98})

-- Transport / world
define("car", vehicleBase(), {scale=.96})
define("train-front", {iconPoly({{.27,.15},{.73,.15},{.78,.23},{.78,.70},{.68,.79},{.32,.79},{.22,.70},{.22,.23}},true),iconLine(.22,.42,.78,.42),iconLine(.50,.15,.50,.42),iconRing(.35,.60,.025),iconRing(.65,.60,.025),iconLine(.34,.79,.25,.88),iconLine(.66,.79,.75,.88)}, {scale=.96})
define("tram-front", {iconPoly({{.22,.16},{.78,.16},{.82,.22},{.82,.72},{.74,.80},{.26,.80},{.18,.72},{.18,.22}},true),iconLine(.18,.46,.82,.46),iconLine(.50,.16,.50,.46),iconRing(.32,.62,.025),iconRing(.68,.62,.025),iconLine(.30,.80,.22,.89),iconLine(.70,.80,.78,.89)}, {scale=.94})
define("ship", {iconLine(.50,.12,.50,.30),iconPoly({{.28,.30},{.72,.30},{.72,.50},{.50,.42},{.28,.50}},true),iconPoly({{.15,.58},{.50,.43},{.85,.58},{.78,.78},{.63,.87},{.50,.82},{.37,.87},{.22,.78}},true),iconArc(.27,.88,.15,pi,2*pi,5),iconArc(.73,.88,.15,pi,2*pi,5)}, {scale=.92,y=-.01})
define("ship-wheel", {iconRing(.50,.50,.25),iconRing(.50,.50,.055),iconLine(.50,.10,.50,.25),iconLine(.50,.75,.50,.90),iconLine(.10,.50,.25,.50),iconLine(.75,.50,.90,.50),iconLine(.22,.22,.33,.33),iconLine(.67,.67,.78,.78),iconLine(.78,.22,.67,.33),iconLine(.33,.67,.22,.78)}, {scale=.96})
define("ship-cargo", {iconLine(.50,.11,.50,.23),iconPoly({{.23,.24},{.77,.24},{.77,.38},{.70,.38},{.70,.56},{.30,.56},{.30,.38},{.23,.38}},true),iconPoly({{.14,.58},{.86,.58},{.80,.76},{.68,.86},{.54,.82},{.46,.82},{.32,.86},{.20,.76}},true),iconArc(.27,.89,.15,pi,2*pi,5),iconArc(.73,.89,.15,pi,2*pi,5)}, {scale=.91,y=-.01})
define("cable-car", {iconLine(.12,.28,.88,.12),iconLine(.50,.28,.50,.42),iconPoly({{.25,.42},{.75,.42},{.80,.50},{.80,.79},{.20,.79},{.20,.50}},true),iconLine(.38,.42,.38,.65),iconLine(.62,.42,.62,.65),iconLine(.20,.65,.80,.65),iconRing(.35,.84,.035),iconRing(.65,.84,.035)}, {scale=.93})
define("scooter", {iconRing(.28,.72,.10),iconRing(.72,.72,.10),iconLine(.28,.62,.55,.62),iconLine(.55,.62,.64,.35),iconLine(.64,.35,.79,.35),iconLine(.66,.20,.73,.20),iconLine(.73,.20,.79,.62)}, {scale=.98})
define("van", {iconPoly({{.17,.34},{.58,.34},{.70,.46},{.82,.48},{.82,.70},{.18,.70}},true),iconLine(.58,.34,.58,.52),iconLine(.58,.52,.76,.52),iconRing(.32,.72,.09),iconRing(.68,.72,.09)}, {scale=.98})
define("baggage-claim", {iconLine(.13,.28,.19,.28),iconLine(.19,.28,.19,.63),iconLine(.19,.63,.84,.63),iconPoly({{.38,.30},{.72,.30},{.72,.58},{.38,.58}},true),iconPoly({{.48,.30},{.48,.20},{.62,.20},{.62,.30}},false),iconRing(.40,.76,.07),iconRing(.72,.76,.07)}, {scale=.94})
define("lighthouse", {iconPoly({{.39,.27},{.61,.27},{.68,.84},{.32,.84}},true),iconPoly({{.34,.27},{.42,.16},{.58,.16},{.66,.27}},true),iconLine(.36,.50,.64,.50),iconLine(.20,.22,.34,.22),iconLine(.66,.22,.80,.22),iconLine(.18,.12,.34,.18),iconLine(.66,.18,.82,.12),iconLine(.18,.86,.82,.86)}, {scale=.96})
define("park", {iconLine(.22,.72,.78,.72),iconLine(.30,.72,.30,.84),iconLine(.70,.72,.70,.84),iconLine(.26,.54,.74,.54),iconLine(.32,.54,.37,.72),iconLine(.68,.54,.63,.72),iconPoly({{.50,.14},{.35,.43},{.43,.43},{.32,.58},{.68,.58},{.57,.43},{.65,.43}},true)}, {scale=.96})
define("tent-tree", {iconPoly({{.13,.82},{.38,.38},{.63,.82}},true),iconLine(.38,.38,.38,.82),iconPoly({{.70,.20},{.58,.42},{.65,.42},{.55,.58},{.85,.58},{.75,.42},{.82,.42}},true),iconLine(.70,.58,.70,.84)}, {scale=.94})
define("droplet", {iconPoly({{.50,.13},{.32,.42},{.25,.59},{.28,.73},{.38,.84},{.50,.88},{.62,.84},{.72,.73},{.75,.59},{.68,.42}},true)}, {scale=.96})
define("droplets", {iconPoly({{.34,.24},{.21,.47},{.18,.58},{.22,.69},{.34,.74},{.46,.69},{.50,.58},{.46,.47}},true),iconPoly({{.66,.13},{.54,.34},{.53,.44},{.57,.54},{.66,.59},{.76,.55},{.82,.46},{.80,.35}},true),iconPoly({{.64,.62},{.57,.75},{.58,.82},{.64,.87},{.71,.83},{.73,.76}},true)}, {scale=.94})
define("sun", {iconRing(.50,.50,.14),iconLine(.50,.12,.50,.23),iconLine(.50,.77,.50,.88),iconLine(.12,.50,.23,.50),iconLine(.77,.50,.88,.50),iconLine(.23,.23,.31,.31),iconLine(.69,.69,.77,.77),iconLine(.77,.23,.69,.31),iconLine(.31,.69,.23,.77)}, {scale=.98})
define("moon", {iconPoly({{.66,.18},{.56,.17},{.44,.22},{.34,.31},{.28,.43},{.27,.56},{.31,.68},{.39,.78},{.51,.83},{.64,.82},{.74,.76},{.82,.65},{.72,.68},{.60,.67},{.50,.62},{.43,.53},{.41,.42},{.44,.31},{.52,.23}},true)}, {scale=.96})
define("sun-moon", {iconRing(.37,.52,.17),iconArc(.60,.48,.23,-pi/2,pi/2,7),iconLine(.37,.16,.37,.26),iconLine(.10,.52,.20,.52),iconLine(.18,.30,.25,.37),iconLine(.18,.74,.25,.67),iconLine(.37,.78,.37,.88),iconLine(.60,.21,.67,.14),iconLine(.69,.35,.80,.35)}, {scale=.95})
define("tornado", {iconLine(.13,.22,.87,.22),iconLine(.20,.36,.80,.36),iconLine(.27,.50,.72,.50),iconLine(.34,.64,.66,.64),iconLine(.42,.78,.57,.78)}, {scale=1.02})
define("rainbow", {iconArc(.50,.78,.37,pi,2*pi,10),iconArc(.50,.78,.25,pi,2*pi,9),iconArc(.50,.78,.13,pi,2*pi,7),iconLine(.13,.78,.13,.86),iconLine(.87,.78,.87,.86)}, {scale=.98})

-- Media / playback
define("play", {iconPoly({{.31,.20},{.31,.80},{.80,.50}},true)}, {scale=.94,x=.015})
define("pause", {iconBar(.31,.22,.14,.56,0),iconBar(.57,.22,.14,.56,0)}, {scale=.94})
define("fast-forward", {iconPoly({{.18,.24},{.18,.76},{.48,.50}},true),iconPoly({{.45,.24},{.45,.76},{.75,.50}},true),iconLine(.80,.24,.80,.76)}, {scale=.96})
define("rewind", {iconPoly({{.82,.24},{.82,.76},{.52,.50}},true),iconPoly({{.55,.24},{.55,.76},{.25,.50}},true),iconLine(.20,.24,.20,.76)}, {scale=.96})
define("skip-forward", {iconPoly({{.22,.23},{.22,.77},{.67,.50}},true),iconLine(.77,.23,.77,.77)}, {scale=.98})
define("skip-back", {iconPoly({{.78,.23},{.78,.77},{.33,.50}},true),iconLine(.23,.23,.23,.77)}, {scale=.98})
define("music", {iconLine(.40,.26,.76,.18),iconLine(.40,.26,.40,.69),iconLine(.76,.18,.76,.61),iconLine(.40,.37,.76,.29),iconRing(.31,.73,.09),iconRing(.67,.65,.09)}, {scale=.98})
define("headphones", {iconArc(.50,.50,.31,pi,2*pi,9),iconLine(.19,.50,.19,.70),iconLine(.81,.50,.81,.70),iconPoly({{.19,.56},{.28,.56},{.28,.75},{.19,.75}},true),iconPoly({{.72,.56},{.81,.56},{.81,.75},{.72,.75}},true)}, {scale=.96})
define("mic", {iconPoly({{.42,.20},{.58,.20},{.64,.27},{.64,.52},{.58,.63},{.42,.63},{.36,.52},{.36,.27}},true),iconArc(.50,.52,.25,0,pi,7),iconLine(.50,.77,.50,.88),iconLine(.36,.88,.64,.88)}, {scale=.96})
define("speaker", append(speakerBase(), {iconArc(.55,.50,.16,-.9,.9,6),iconArc(.55,.50,.28,-.8,.8,7)}), {scale=.96})
define("video", append(mediaFrame(), {iconPoly({{.84,.39},{.92,.32},{.92,.68},{.84,.61}},true)}), {scale=.90,x=-.01})
define("image", {iconPoly({{.17,.20},{.83,.20},{.83,.80},{.17,.80}},true),iconRing(.36,.38,.07),iconPoly({{.22,.73},{.40,.54},{.52,.65},{.64,.49},{.78,.71}},false)}, {scale=.96})
define("images", {iconPoly({{.25,.17},{.82,.17},{.82,.72},{.25,.72}},true),iconRing(.42,.33,.055),iconPoly({{.31,.66},{.45,.51},{.55,.61},{.65,.48},{.77,.65}},false),iconLine(.18,.30,.18,.82),iconLine(.18,.82,.72,.82)}, {scale=.94})
define("clapperboard", {iconPoly({{.18,.35},{.82,.35},{.82,.80},{.18,.80}},true),iconPoly({{.16,.20},{.78,.12},{.84,.29},{.20,.37}},true),iconLine(.31,.18,.40,.34),iconLine(.51,.16,.60,.32),iconLine(.70,.13,.79,.29)}, {scale=.94})
define("theater", {iconPoly({{.16,.25},{.44,.19},{.44,.68},{.36,.78},{.25,.78},{.16,.68}},true),iconPoly({{.56,.19},{.84,.25},{.84,.68},{.75,.78},{.64,.78},{.56,.68}},true),iconArc(.30,.51,.09,0,pi,5),iconArc(.70,.45,.09,pi,2*pi,5),iconRing(.25,.38,.018),iconRing(.36,.38,.018),iconRing(.64,.36,.018),iconRing(.75,.36,.018)}, {scale=.94})
define("volume", append(speakerBase(), {iconArc(.55,.50,.17,-.9,.9,6),iconArc(.55,.50,.29,-.8,.8,7)}), {scale=.96})
define("volume-off", append(speakerBase(), {iconLine(.63,.37,.84,.64),iconLine(.84,.37,.63,.64)}), {scale=.96})
define("radio", {iconPoly({{.15,.29},{.85,.29},{.85,.79},{.15,.79}},true),iconLine(.24,.29,.67,.14),iconLine(.24,.43,.56,.43),iconRing(.68,.55,.12),iconLine(.24,.57,.45,.57),iconLine(.24,.68,.45,.68)}, {scale=.95})
define("radio-tower", {iconLine(.50,.24,.50,.86),iconLine(.38,.86,.62,.86),iconRing(.50,.32,.035),iconArc(.50,.32,.19,-.8,.8,6),iconArc(.50,.32,.19,pi-.8,pi+.8,6),iconArc(.50,.32,.34,-.8,.8,8),iconArc(.50,.32,.34,pi-.8,pi+.8,8)}, {scale=.93,y=.01})
define("satellite-dish", {iconArc(.45,.42,.28,-.10,1.45,8),iconLine(.26,.62,.44,.78),iconLine(.44,.78,.72,.78),iconLine(.49,.65,.40,.80),iconRing(.54,.34,.035),iconLine(.57,.31,.75,.18),iconArc(.64,.27,.20,-.9,.1,6)}, {scale=.96})

-- Files / connectivity / hardware
define("file", fileBase(), {scale=.98})
define("file-text", append(fileBase(), {iconLine(.34,.47,.67,.47),iconLine(.34,.60,.67,.60),iconLine(.34,.73,.57,.73)}), {scale=.96})
define("file-code", append(fileBase(), {iconLine(.45,.49,.35,.60),iconLine(.35,.60,.45,.71),iconLine(.60,.49,.70,.60),iconLine(.70,.60,.60,.71)}), {scale=.94})
define("file-terminal", append(fileBase(), {iconLine(.35,.49,.46,.60),iconLine(.46,.60,.35,.71),iconLine(.54,.71,.68,.71)}), {scale=.94})
define("folder-check", {iconPoly({{.14,.28},{.39,.28},{.49,.38},{.86,.38},{.86,.80},{.14,.80}},true),iconLine(.38,.58,.48,.68),iconLine(.48,.68,.66,.50)}, {scale=.96})
define("folders", {iconPoly({{.22,.22},{.42,.22},{.51,.31},{.82,.31},{.82,.69},{.22,.69}},true),iconPoly({{.14,.34},{.24,.34},{.24,.77},{.76,.77},{.76,.69}},false)}, {scale=.96})
define("clipboard-check", {iconPoly({{.25,.22},{.75,.22},{.75,.84},{.25,.84}},true),iconPoly({{.39,.16},{.61,.16},{.65,.28},{.35,.28}},true),iconLine(.36,.55,.46,.65),iconLine(.46,.65,.66,.45)}, {scale=.96})
define("copy", {iconPoly({{.30,.22},{.80,.22},{.80,.72},{.30,.72}},true),iconPoly({{.20,.32},{.20,.82},{.70,.82},{.70,.72}},false)}, {scale=.98})
define("download", {iconLine(.50,.14,.50,.61),iconLine(.34,.46,.50,.62),iconLine(.50,.62,.66,.46),iconLine(.20,.78,.20,.86),iconLine(.20,.86,.80,.86),iconLine(.80,.86,.80,.78)}, {scale=.98})
define("upload", {iconLine(.50,.62,.50,.15),iconLine(.34,.31,.50,.15),iconLine(.50,.15,.66,.31),iconLine(.20,.78,.20,.86),iconLine(.20,.86,.80,.86),iconLine(.80,.86,.80,.78)}, {scale=.98})
define("inbox", {iconPoly({{.18,.24},{.82,.24},{.86,.76},{.62,.76},{.56,.66},{.44,.66},{.38,.76},{.14,.76}},true),iconLine(.18,.56,.39,.56),iconLine(.61,.56,.82,.56)}, {scale=.98})
define("router", {iconPoly({{.18,.55},{.82,.55},{.82,.79},{.18,.79}},true),iconRing(.31,.67,.022),iconRing(.41,.67,.022),iconLine(.65,.67,.73,.67),iconLine(.50,.55,.50,.37),iconArc(.50,.37,.15,pi,2*pi,6),iconArc(.50,.37,.27,pi,2*pi,7)}, {scale=.96})
define("antenna", {iconLine(.50,.43,.50,.86),iconLine(.36,.86,.64,.86),iconRing(.50,.36,.035),iconArc(.50,.36,.16,-.9,.9,6),iconArc(.50,.36,.16,pi-.9,pi+.9,6),iconArc(.50,.36,.29,-.85,.85,8),iconArc(.50,.36,.29,pi-.85,pi+.85,8)}, {scale=.94})
define("usb", {iconLine(.50,.82,.50,.26),iconLine(.50,.45,.32,.45),iconLine(.32,.45,.32,.32),iconPoly({{.27,.32},{.32,.24},{.37,.32}},true),iconLine(.50,.56,.68,.56),iconLine(.68,.56,.68,.68),iconRing(.68,.73,.045),iconPoly({{.45,.26},{.50,.16},{.55,.26}},true)}, {scale=.98})
define("nfc", {iconArc(.48,.50,.16,-1.1,1.1,6),iconArc(.48,.50,.16,pi-1.1,pi+1.1,6),iconArc(.48,.50,.28,-1.05,1.05,8),iconArc(.48,.50,.28,pi-1.05,pi+1.05,8),iconLine(.48,.34,.48,.66)}, {scale=.98})

-- Games / fantasy / combat utility
define("dice-6", {iconPoly({{.19,.19},{.81,.19},{.81,.81},{.19,.81}},true),iconRing(.34,.33,.025),iconRing(.66,.33,.025),iconRing(.34,.50,.025),iconRing(.66,.50,.025),iconRing(.34,.67,.025),iconRing(.66,.67,.025)}, {scale=.96})
define("chess-king", {iconLine(.50,.12,.50,.30),iconLine(.40,.21,.60,.21),iconPoly({{.35,.31},{.65,.31},{.72,.46},{.62,.64},{.68,.78},{.32,.78},{.38,.64},{.28,.46}},true),iconLine(.28,.86,.72,.86),iconLine(.34,.78,.66,.78)}, {scale=.96})
define("bow-arrow", {iconArc(.37,.50,.28,-pi/2,pi/2,9),iconLine(.37,.22,.37,.78),iconLine(.26,.50,.82,.50),iconLine(.82,.50,.70,.42),iconLine(.82,.50,.70,.58)}, {scale=.98})
define("bomb", {iconRing(.45,.58,.24),iconLine(.60,.40,.70,.29),iconArc(.76,.24,.09,pi,2*pi,5),iconLine(.78,.14,.82,.08),iconLine(.70,.16,.66,.09),iconLine(.85,.23,.92,.21)}, {scale=.96})
define("ghost", {iconPoly({{.22,.78},{.22,.44},{.26,.30},{.36,.20},{.50,.16},{.64,.20},{.74,.30},{.78,.44},{.78,.81},{.68,.73},{.58,.82},{.50,.73},{.42,.82},{.32,.73}},true),iconRing(.39,.45,.025),iconRing(.61,.45,.025)}, {scale=.96})

-- Existing internal icons retained in the same namespace.
define("search", {iconRing(.42,.42,.25),iconLine(.60,.60,.85,.85)})
define("chevron", {iconLine(.22,.38,.50,.65),iconLine(.50,.65,.78,.38)})
define("pencil", {iconLine(.25,.75,.73,.27),iconLine(.32,.80,.80,.32),iconLine(.25,.75,.20,.85)})
define("folder", {iconPoly({{.15,.27},{.4,.27},{.5,.38},{.87,.38},{.87,.8},{.15,.8}},true)})
define("chart", {iconLine(.18,.2,.18,.8),iconLine(.18,.8,.85,.8),iconLine(.36,.66,.36,.5),iconLine(.55,.66,.55,.3),iconLine(.75,.66,.75,.4)})
define("profile", {iconLine(.25,.18,.25,.88),iconPoly({{.25,.2},{.8,.2},{.63,.48},{.25,.48}},true)})
define("flag", copy(NativeIcons.profile))
define("misc", {iconRing(.5,.28,.12),iconLine(.5,.42,.5,.76),iconLine(.5,.76,.23,.76),iconLine(.5,.76,.77,.76)})
define("empty", {iconRing(.5,.5,.40),iconRing(.36,.43,.025),iconRing(.64,.43,.025),iconPoly({{.35,.67},{.43,.61},{.57,.61},{.65,.67}},false)})
define("menu", {iconLine(.18,.28,.82,.28),iconLine(.18,.5,.82,.5),iconLine(.18,.72,.82,.72)})
define("key", {iconRing(.3,.3,.18),iconLine(.43,.43,.84,.84),iconLine(.67,.67,.79,.55),iconLine(.77,.77,.89,.65)})
define("discord", {iconRing(.5,.5,.32),iconRing(.37,.48,.025),iconRing(.63,.48,.025),iconLine(.33,.65,.67,.65)})
define("brand", {iconBar(.24,.22,.58,.14,-28),iconBar(.18,.45,.58,.14,-28),iconBar(.12,.68,.58,.14,-28)})

local NativeIconCount = 0
for _ in pairs(NativeIcons) do
    NativeIconCount += 1
end
Library.NativeIconCount = NativeIconCount

local function normalizeIconName(name)
    if type(name) ~= "string" then return name end
    local n = string.lower(name)
    n = n:gsub("^%s+", ""):gsub("%s+$", "")
    n = n:gsub("_", "-"):gsub("%s+", "-")
    return n
end
Icons.normalizeName = normalizeIconName
Icons.Native = NativeIcons
Icons.Meta = IconMeta

-- stylua: ignore end

function Icons.make(parent, name, size, color, w)
    local root = U.frame(parent, { Size = UDim2.fromOffset(size, size), ZIndex = parent.ZIndex + 1 }, w)
    local normalized = normalizeIconName(name or "settings")
    local asset = Library.Icons[normalized] or Library.Icons[name] or normalized
    if type(asset) == "number" or (type(asset) == "string" and (asset:match("^rbx") or asset:match("^%d+$"))) then
        U.new("ImageLabel", {
            BackgroundTransparency = 1,
            Image = type(asset) == "number" and "rbxassetid://" .. asset
                or (asset:match("^%d+$") and "rbxassetid://" .. asset or asset),
            ImageColor3 = color,
            Size = UDim2.fromScale(1, 1),
            ZIndex = root.ZIndex,
        }, root)
    else
        local commands = NativeIcons[normalized]
        local resolved = normalized
        if not commands then
            resolved, commands = "settings", NativeIcons.settings
            root:SetAttribute("NeronUnknownIcon", tostring(name))
        end
        root:SetAttribute("NeronIconName", resolved)
        local meta = IconMeta[resolved]
        local glyph = root
        if meta then
            local scale = math.clamp(U.finite(meta.scale, 1), 0.75, 1.15)
            local ox = math.clamp(U.finite(meta.x, 0), -0.08, 0.08)
            local oy = math.clamp(U.finite(meta.y, 0), -0.08, 0.08)
            glyph = U.frame(root, {
                Name = "OpticalGlyph",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5 + ox, 0.5 + oy),
                Size = UDim2.fromScale(scale, scale),
                ZIndex = root.ZIndex,
            }, w)
        end
        for _, cmd in ipairs(commands) do
            if cmd[1] == "line" then
                Icons.line(glyph, cmd[2], cmd[3], cmd[4], cmd[5], color)
            elseif cmd[1] == "ring" then
                Icons.ring(glyph, cmd[2], cmd[3], cmd[4], color)
            elseif cmd[1] == "poly" then
                Icons.poly(glyph, cmd[2], color, nil, cmd[3])
            elseif cmd[1] == "arc" then
                Icons.arc(glyph, cmd[2], cmd[3], cmd[4], cmd[5], cmd[6], color, nil, cmd[7])
            elseif cmd[1] == "bar" then
                local bar = U.new("Frame", {
                    Position = UDim2.fromScale(cmd[2], cmd[3]),
                    Size = UDim2.fromScale(cmd[4], cmd[5]),
                    Rotation = cmd[6],
                    BackgroundTransparency = 0,
                    BackgroundColor3 = color,
                    ZIndex = glyph.ZIndex,
                }, glyph)
                U.corner(bar, 100)
            end
        end
    end
    return root
end
function Icons.color(root, color)
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("ImageLabel") then
            obj.ImageColor3 = color
        elseif obj:IsA("Frame") and obj.BackgroundTransparency == 0 then
            obj.BackgroundColor3 = color
        elseif obj:IsA("UIStroke") then
            obj.Color = color
        end
    end
end

-- Exactly one drag capture and three global input connections per window. Touch identity is retained.
function Input:ReleasePressed(event)
    local pressed = self.w.pressed
    local released
    -- Retire the entire matching cohort before rendering. Render/lifecycle hooks
    -- can clear or repopulate this weak registry and must never run inside pairs.
    for control, input in pairs(pressed) do
        if
            not event
            or input == event
            or (
                input.UserInputType == Enum.UserInputType.MouseButton1
                and event.UserInputType == Enum.UserInputType.MouseButton1
            )
        then
            released = released or {}
            released[#released + 1] = control
            pressed[control] = nil
            control.state.Pressed = false
        end
    end
    if released then
        for _, control in ipairs(released) do
            if not control.destroyed then
                control:_render()
            end
        end
    end
end
function Input.new(w)
    local self = setmetatable({ w = w }, { __index = Input })
    U.connect(w.bag, S.Input.InputChanged, function(event)
        if w.tooltip then
            w.tooltip:Changed(event)
        end
        local cap = self.capture
        if not cap then
            return
        end
        if
            (cap.touch and event == cap.input)
            or (not cap.touch and event.UserInputType == Enum.UserInputType.MouseMovement)
        then
            cap.move(U.point(event))
        end
    end)
    U.connect(w.bag, S.Input.InputEnded, function(event)
        if w.tooltip then
            w.tooltip:Ended(event)
        end
        self:ReleasePressed(event)
        local cap = self.capture
        if
            cap
            and (
                (cap.touch and event == cap.input)
                or (not cap.touch and event.UserInputType == Enum.UserInputType.MouseButton1)
            )
        then
            self:Cancel(nil, event.UserInputState ~= Enum.UserInputState.Cancel)
        end
    end)
    U.connect(w.bag, S.Input.WindowFocusReleased, function()
        if w.tooltip then
            w.tooltip:Cancel()
        end
        self:Cancel()
        self:ReleasePressed()
    end)
    return self
end
function Input:CanStart(event)
    local cap = self.capture
    return U.primary(event)
        and not self.w.destroyed
        and self.w.visible
        and not (cap and cap.touch and event ~= cap.input)
end
function Input:Start(owner, event, move, finish)
    if not self:CanStart(event) then
        return false
    end
    self:Cancel()
    if self.w.tooltip then
        self.w.tooltip:Cancel()
    end
    self.capture = {
        owner = owner,
        input = event,
        touch = event.UserInputType == Enum.UserInputType.Touch,
        move = move,
        finish = finish,
    }
    move(U.point(event))
    return true
end
function Input:Cancel(owner, released)
    local cap = self.capture
    if cap and (not owner or cap.owner == owner) then
        self.capture = nil
        if cap.finish then
            cap.finish(released == true)
        end
    end
end

function Overlay.new(w)
    return setmetatable({ w = w }, { __index = Overlay })
end
function Overlay:Place()
    local a = self.active
    if not a then
        return
    end
    if a.place then
        a.place()
        return
    end
    local w = self.w
    local p = a.anchor.AbsolutePosition - w.stage.AbsolutePosition
    local sz = a.anchor.AbsoluteSize
    local view = w.stage.AbsoluteSize
    local scale = w.scale
    local width, height = a.width * scale, a.height * scale
    local x = math.clamp(p.X + sz.X - width, 8, math.max(8, view.X - width - 8))
    local y = p.Y + sz.Y + 4 * scale
    if y + height > view.Y - 8 then
        y = p.Y - height - 4 * scale
    end
    y = math.clamp(y, 8, math.max(8, view.Y - height - 8))
    a.holder.Position = UDim2.fromOffset(x, y)
end
function Overlay:Open(owner, anchor, width, height, build, allowLocked)
    self:Close(true)
    if self.w.tooltip then
        self.w.tooltip:Cancel()
    end
    local w = self.w
    local usable = owner:_usable() or (allowLocked and owner.state.Locked and owner._available and owner:_available())
    if w.destroyed or not w.visible or w.searchOpen or not usable then
        return
    end
    local bag = Maid.new(w.motion)
    local holder = U.frame(
        w.popoverLayer,
        { Name = "FloatingAnchor", Size = UDim2.fromOffset(width * w.scale, height * w.scale), ZIndex = T.Z.Popover },
        w
    )
    bag:Add(holder)
    local group = U.new("CanvasGroup", {
        Name = "Popover",
        Size = UDim2.fromOffset(width, height),
        GroupTransparency = 1,
        Position = UDim2.fromOffset(0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        ZIndex = T.Z.Popover,
    }, holder)
    U.new("UIScale", { Scale = w.scale }, group)
    U.corner(group, T.Radius.Popover)
    local edge = U.stroke(group, w.theme.SurfaceEdge, 1)
    edge.Transparency = 0.55
    U.bind(w, edge, "Color", "SurfaceEdge")
    U.bind(w, group, "BackgroundColor3", "PopoverBackground")
    self.active =
        { owner = owner, anchor = anchor, width = width, height = height, holder = holder, group = group, bag = bag }
    owner.state.Open = true
    owner:_render()
    build(group, bag)
    self:Place()
    w:_dimState(true, 0.46)
    w.motion:To(group, T.Motion.Normal, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
    U.connect(bag, anchor:GetPropertyChangedSignal("AbsolutePosition"), function()
        self:Place()
    end)
end
function Overlay:Close(immediate)
    if immediate and self.closing then
        self.closing.bag:Destroy()
        self.closing = nil
    end
    local a = self.active
    if not a then
        return
    end
    self.active = nil
    local w = self.w
    w.input:Cancel(a.owner)
    a.owner.state.Open = false
    if not a.owner.destroyed then
        a.owner:_render()
    end
    w.motion:Cancel(a.group)
    if immediate or w.destroyed then
        a.bag:Destroy()
    else
        local closing = a
        self.closing = closing
        w.motion:To(a.group, T.Motion.Fast, { GroupTransparency = 1, Position = UDim2.fromOffset(0, 4) })
        a.bag:After(T.Motion.Fast, function()
            a.bag:Destroy()
            if self.closing == closing then
                self.closing = nil
            end
        end)
    end
    if self.closing and immediate then
        self.closing.bag:Destroy()
        self.closing = nil
    end
    if not w.searchOpen then
        w:_dimState(false, 1, immediate)
    end
end
function Overlay:Destroy()
    self:Close(true)
    if self.closing then
        self.closing.bag:Destroy()
        self.closing = nil
    end
end

function Scroll.make(w, parent, bag, inset, thin)
    local sf = U.new("ScrollingFrame", {
        Name = "Scroll",
        Size = UDim2.fromScale(1, 1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ScrollBarThickness = 0,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        CanvasPosition = Vector2.new(),
        ZIndex = parent.ZIndex + 1,
    }, parent)
    local layout = U.new(
        "UIListLayout",
        { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, inset or T.Geometry.RowGap) },
        sf
    )
    local rail = U.button(parent, {
        Name = "CustomScrollbar",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -(thin and 2 or T.Geometry.ScrollInset), 0, 0),
        Size = UDim2.new(0, thin and 12 or 18, 1, 0),
        ZIndex = parent.ZIndex + 3,
    })
    local thumb = U.frame(rail, {
        Name = "Thumb",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(thin and 3 or T.Geometry.Scrollbar, 32),
        ZIndex = rail.ZIndex,
    }, w, "Accent")
    U.corner(thumb, 2)
    local scroll = { frame = sf, layout = layout, rail = rail, thumb = thumb }
    function scroll:Update()
        if not sf.Parent then
            return
        end
        local scale = w.scale
        local padding = sf:FindFirstChildOfClass("UIPadding")
        local inset = padding and (padding.PaddingTop.Offset + padding.PaddingBottom.Offset) or 0
        local content = layout.AbsoluteContentSize.Y / scale + inset + 4
        sf.CanvasSize = UDim2.fromOffset(0, content)
        local view = sf.AbsoluteSize.Y / scale
        local maximum = math.max(0, content - view)
        if sf.CanvasPosition.Y < 0 or sf.CanvasPosition.Y > maximum then
            sf.CanvasPosition = Vector2.new(0, math.clamp(sf.CanvasPosition.Y, 0, maximum))
        end
        rail.Visible = maximum > 1
        local h = math.min(view, math.max(thin and 18 or 28, view * view / math.max(content, 1)))
        thumb.Size = UDim2.fromOffset(thin and 3 or T.Geometry.Scrollbar, h)
        thumb.Position =
            UDim2.new(1, 0, 0, maximum > 0 and math.clamp(sf.CanvasPosition.Y, 0, maximum) / maximum * (view - h) or 0)
        self.maximum = maximum
        self.travel = view - h
    end
    U.connect(bag, layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
        scroll:Update()
    end)
    U.connect(bag, sf:GetPropertyChangedSignal("AbsoluteSize"), function()
        scroll:Update()
    end)
    U.connect(bag, sf:GetPropertyChangedSignal("CanvasPosition"), function()
        if w.tooltip then
            w.tooltip:Cancel()
        end
        scroll:Update()
        local a = w.overlay.active
        if a and a.owner.page and a.owner.page.scroll.frame == sf then
            w.overlay:Close(true)
        end
    end)
    U.connect(bag, rail.InputBegan, function(event)
        if not U.primary(event) then
            return
        end
        scroll:Update()
        local start = U.point(event)
        local canvas = sf.CanvasPosition.Y
        local onThumb = U.inside(thumb, start)
        w.input:Start(scroll, event, function(p)
            local ratio
            if onThumb then
                ratio = (p.Y - start.Y) / (math.max(1, scroll.travel) * w.scale)
                sf.CanvasPosition = Vector2.new(0, math.clamp(canvas + ratio * scroll.maximum, 0, scroll.maximum))
            else
                ratio = (p.Y - rail.AbsolutePosition.Y) / (math.max(1, rail.AbsoluteSize.Y))
                sf.CanvasPosition = Vector2.new(0, math.clamp(ratio * scroll.maximum, 0, scroll.maximum))
            end
        end)
    end)
    bag:Add(function()
        w.input:Cancel(scroll)
    end)
    scroll:Update()
    return scroll
end

function Window:_dimState(visible, transparency, immediate)
    if visible and self.tooltip then
        self.tooltip:Cancel()
    end
    Geometry.layout(self)
    if self.settingsOpen and not visible then
        visible = true
        transparency = 0.38
    end
    self.dimGeneration = (self.dimGeneration or 0) + 1
    local generation = self.dimGeneration
    if self.dimCancel then
        self.bag:Remove(self.dimCancel, true)
        self.dimCancel = nil
    end
    if visible then
        self.dim.Visible = true
    end
    self.motion:To(self.dim, immediate and 0 or T.Motion.Normal, { BackgroundTransparency = transparency })
    if not visible then
        if immediate then
            self.dim.Visible = false
        else
            self.dimCancel = self.bag:After(T.Motion.Normal, function()
                if generation == self.dimGeneration and not self.searchOpen and not self.overlay.active then
                    self.dim.Visible = false
                end
                self.dimCancel = nil
            end)
        end
    end
end
function Window:_canNavigate()
    return not self.destroyed and self.visible
end
function Window:_selectTab(tab)
    if self.tooltip then
        self.tooltip:Cancel()
    end
    if not self:_canNavigate() or tab.destroyed or tab.disabled or not tab.visible then
        return
    end
    if self.settingsOpen then
        self:CloseSettings(true)
    end
    self.overlay:Close(true)
    self.input:Cancel()
    self:CloseSearch(true)
    U.focusRelease(self)
    local previous = self.activeTab
    if previous and previous ~= tab then
        previous.header.Visible = false
        previous.strip.Visible = false
        if previous.activeSub then
            previous.activeSub.host.Visible = false
            self.motion:Cancel(previous.activeSub.host)
        end
    end
    self.activeTab = tab
    tab.header.Visible = true
    tab:_syncPages()
    for _, other in ipairs(self.tabs) do
        other:_render()
    end
    local sub = tab.activeSub
    if not sub or sub.destroyed or not sub.visible or sub.disabled then
        sub = nil
        for _, candidate in ipairs(tab.subtabs) do
            if candidate.visible and not candidate.disabled then
                sub = candidate
                break
            end
        end
    end
    if sub then
        tab:_selectSub(sub)
    end
    if self.compact then
        self:SetSidebarVisible(false)
    end
end
function Window:SetTitle(name)
    if self.destroyed then
        return self
    end
    self.name = tostring(name or "")
    Locale.refreshOwner(self)
    self:_brandLayout()
    return self
end
function Window:SetSuffix(text)
    if self.destroyed then
        return self
    end
    self.suffix = tostring(text or "")
    Locale.refreshOwner(self)
    self:_brandLayout()
    return self
end
function Window:_brandLayout()
    local width =
        math.min(110, math.ceil(U.width(self.displayName or self.name, T.Type.Brand, Enum.Font.GothamBold)) + 2)
    self.brand.Size = UDim2.fromOffset(width, 28)
    self.suffixLabel.Position = UDim2.fromOffset(82 + width, 23)
end
function Window:SetAccent(color)
    assert(typeof(color) == "Color3", "Neron SetAccent expects Color3")
    if not self.destroyed then
        self.customAccent = color
        Presentation.remember(self)
        Presentation.apply(self)
        if self.persistence then
            self.persistence:QueuePresentation()
        end
    end
    return self
end
-- The launcher has its own ScreenGui so the same control can reopen the hidden window.
function Window:_syncFloatingToggle()
    if self.floatingGui and self.floatingGui.Parent and not self.destroyed then
        self.floatingVisual(self.floatingEnabled)
    end
end

function Window:SetFloatingToggleEnabled(value)
    self.floatingEnabled = value == true
    self:_syncFloatingToggle()
    return self
end

function Window:IsFloatingToggleEnabled()
    return self.floatingEnabled == true
end

do
    local rgb = Color3.fromRGB
    local white, blue, muted = rgb(255, 255, 255), rgb(124, 180, 250), rgb(113, 133, 163)
    local center = Vector2.new(0.5, 0.5)
    local side, radius, tipGap, tipHeight = 62, 10, 10, 20
    local margin, dragThreshold, holdDelay = 9, 7, 0.45
    local tile = UDim2.fromOffset(side, side)

    local function rounded(parent, props, curve)
        local frame = U.new("Frame", props, parent)
        U.corner(frame, curve)
        return frame
    end

    local function gradient(parent, rotation, top, bottom)
        return U.new("UIGradient", { Rotation = rotation, Color = ColorSequence.new(top, bottom) }, parent)
    end

    local function makeEye(parent, bag)
        local icon = U.new("Frame", {
            Name = "VisibilityEye", AnchorPoint = center, Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(40, 40), ZIndex = 4,
        }, parent)
        local strokes, joins = {}, {}
        local width = 2.2
        local function curve(list, sign, first, last, steps)
            local function point(t)
                return 0.12 + 0.76 * t, 0.5 + sign * 0.85 * t * (1 - t)
            end
            local x, y = point(first)
            for index = 1, steps do
                local nextX, nextY = point(first + (last - first) * index / steps)
                local stroke = Icons.line(icon, x, y, nextX, nextY, blue, width)
                stroke.Size += UDim2.fromOffset(width, 0) -- overlap the round caps at each join
                list[#list + 1] = stroke
                x, y = nextX, nextY
            end
        end
        -- Crossfade the two small bridges where the slash passes through the eye.
        curve(strokes, -1, 0, 0.63, 8)
        curve(joins, -1, 0.63, 0.82, 3)
        curve(strokes, -1, 0.82, 1, 3)
        curve(strokes, 1, 0, 0.18, 3)
        curve(joins, 1, 0.18, 0.37, 3)
        curve(strokes, 1, 0.37, 1, 8)

        local function pupil(name)
            return rounded(icon, {
                Name = name, AnchorPoint = center, Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(8.4, 8.4), ZIndex = 4,
            }, 5)
        end
        local openPupil, cutPupil = pupil("Pupil"), pupil("SplitPupil")
        local key = NumberSequenceKeypoint.new
        U.new("UIGradient", {
            Rotation = 45,
            Transparency = NumberSequence.new({
                key(0, 0), key(0.32, 0), key(0.34, 1), key(0.66, 1), key(0.68, 0), key(1, 0),
            }),
        }, cutPupil)
        local slash = Icons.line(icon, 0.18, 0.8, 0.82, 0.2, muted, 2.4)
        slash.Name = "Slash"
        slash.Size += UDim2.fromOffset(2.4, 0)
        local slashScale = U.new("UIScale", { Scale = 0.7 }, slash)
        local blend = U.new("NumberValue", { Name = "VisibilityBlend", Value = 1 }, icon)
        local function paint(alpha)
            local ink = muted:Lerp(blue, alpha)
            for _, stroke in ipairs(strokes) do
                stroke.BackgroundColor3 = ink
            end
            for _, join in ipairs(joins) do
                join.BackgroundColor3 = ink
                join.BackgroundTransparency = 1 - alpha
            end
            openPupil.BackgroundColor3, openPupil.BackgroundTransparency = ink, 1 - alpha
            cutPupil.BackgroundColor3, cutPupil.BackgroundTransparency = ink, alpha
            slash.BackgroundColor3, slash.BackgroundTransparency = ink, alpha
            slashScale.Scale = 1 - 0.3 * alpha
        end
        paint(blend.Value)
        U.connect(bag, blend.Changed, paint)
        return blend
    end

    local function makePill(parent)
        local tip = U.new("Frame", {
            Name = "ActionPill", AnchorPoint = Vector2.new(0.5, 0), Visible = false,
            Position = UDim2.new(0.5, 0, 1, tipGap), Size = UDim2.fromOffset(56, tipHeight), ZIndex = 6,
        }, parent)
        local outlineColor, lipColor = rgb(71, 80, 98), rgb(44, 51, 65)
        -- Two diamonds tucked into the inset pill leave a clean border around the pointer.
        local function pointer(z, size, y, color)
            U.new("Frame", {
                AnchorPoint = center, Position = UDim2.new(0.5, 0, 0, y),
                Size = UDim2.fromOffset(size, size), Rotation = 45, ZIndex = z,
                BackgroundColor3 = color, BackgroundTransparency = 0,
            }, tip)
        end
        pointer(6, 8, 0.5, outlineColor)
        local rim = rounded(tip, {
            Size = UDim2.fromScale(1, 1), ZIndex = 7, BackgroundColor3 = white, BackgroundTransparency = 0,
        }, 7)
        gradient(rim, 90, outlineColor, rgb(56, 65, 83))
        pointer(8, 6.6, 0.9, lipColor)
        local face = rounded(tip, {
            Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2),
            ZIndex = 9, BackgroundColor3 = white, BackgroundTransparency = 0,
        }, 6)
        gradient(face, 90, lipColor, rgb(36, 42, 55))
        return tip, U.new("TextLabel", {
            Name = "Action", Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamMedium,
            TextSize = 11, TextColor3 = rgb(237, 241, 249), ZIndex = 10,
        }, face)
    end

    local function makeGlass(parent, bag)
        local visual = rounded(parent, {
            Name = "Glass", AnchorPoint = center, Position = UDim2.fromScale(0.5, 0.5), Size = tile,
            BackgroundColor3 = white, BackgroundTransparency = 0.025, ZIndex = 2,
        }, radius)
        local scale = U.new("UIScale", { Scale = 1 }, visual)
        local colors = ColorSequenceKeypoint.new
        U.new("UIGradient", {
            Rotation = 112,
            Color = ColorSequence.new({
                colors(0, rgb(42, 50, 66)), colors(0.6, rgb(24, 28, 38)), colors(1, rgb(26, 33, 46)),
            }),
        }, visual)
        gradient(U.stroke(visual, white, 0.95), 78, rgb(109, 124, 151), rgb(50, 58, 75))

        local function layer(name, z, color)
            return rounded(visual, {
                Name = name, AnchorPoint = center, Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromScale(1, 1), ZIndex = z, BackgroundColor3 = color,
            }, radius)
        end
        -- Low-opacity bands make a soft falloff without an image or offscreen texture.
        local aura = {}
        for index = 1, 9 do
            aura[index] = U.stroke(layer("Halo" .. index, 2, blue), rgb(77, 133, 238), 10 - index)
        end
        local rim = U.stroke(layer("ActiveRim", 3, blue), white, 1.05)
        U.new("UIGradient", {
            Rotation = 60,
            Color = ColorSequence.new({
                colors(0, rgb(142, 177, 244)), colors(0.43, rgb(84, 106, 151)), colors(1, rgb(92, 153, 251)),
            }),
        }, rim)
        local bloom = layer("BottomBloom", 3, rgb(89, 149, 252))
        local key = NumberSequenceKeypoint.new
        U.new("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({ key(0, 1), key(0.61, 1), key(1, 0.18) }),
        }, bloom)
        local sheen = layer("HoverSheen", 3, rgb(169, 199, 255))
        U.new("UIGradient", { Rotation = 120, Transparency = NumberSequence.new(0.12, 1) }, sheen)
        local dotPosition = UDim2.new(1, -8, 0, 8)
        local dot = rounded(visual, {
            Name = "VisibleIndicator", AnchorPoint = center, Position = dotPosition,
            Size = UDim2.fromOffset(5, 5), BackgroundColor3 = blue, ZIndex = 5,
        }, 3)
        local dotGlow = {}
        for index = 1, 4 do
            local diameter = 5 + 2 * (5 - index)
            dotGlow[index] = rounded(visual, {
                AnchorPoint = center, Position = dotPosition, Size = UDim2.fromOffset(diameter, diameter),
                BackgroundColor3 = rgb(87, 156, 254), ZIndex = 4,
            }, diameter * 0.5)
        end
        local eye = makeEye(visual, bag)
        local function paintGlow(alpha)
            for index, stroke in ipairs(aura) do
                stroke.Transparency = 1 - alpha * (0.012 + 0.027 * ((index - 1) / 8) ^ 2)
            end
            for index, halo in ipairs(dotGlow) do
                halo.BackgroundTransparency = 1 - alpha * (0.018 + 0.115 * ((index - 1) / 3) ^ 2)
            end
        end
        paintGlow(eye.Value)
        U.connect(bag, eye.Changed, paintGlow)
        local wave = layer("VisibilityPulse", 5, blue)
        local pulse = U.stroke(wave, blue, 1.1)
        pulse.Transparency = 1
        local tip, label = makePill(visual)
        return {
            root = visual, scale = scale, rim = rim, bloom = bloom, sheen = sheen,
            dot = dot, eye = eye, tip = tip, label = label,
            pulse = pulse, pulseScale = U.new("UIScale", { Scale = 1 }, wave),
        }
    end

    function Window:_createFloatingToggle(parent, config)
        self.floatingEnabled = config.FloatingToggle ~= false
        local name = self.gui.Name .. "_Floating"
        local old = parent:FindFirstChild(name)
        if old then
            old:Destroy()
        end
        local gui = U.new("ScreenGui", {
            Name = name, Enabled = false, ResetOnSpawn = false, IgnoreGuiInset = false,
            DisplayOrder = self.gui.DisplayOrder + 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        local bag = self.bag:Add(Maid.new(self.motion))
        bag:Add(gui)
        local host = U.new("Frame", { Name = "LauncherViewport", Size = UDim2.fromScale(1, 1) }, gui)
        -- Keep the hitbox still while the artwork inside it compresses or lifts.
        local button = U.button(host, {
            Name = "FloatingToggle", Size = tile, Position = UDim2.new(0, 14, 0.5, -side / 2),
            Active = true, Selectable = true,
        })
        local art, motion = makeGlass(button, bag), self.motion
        self.floatingGui, self.floatingLabel, self.floatingIndicator = gui, art.label, art.dot

        local drag, pointer, blocked, relocated, holdCancel
        local hovered, selected = false, false
        local function available()
            return gui.Enabled and gui.Parent ~= nil and not self.destroyed
        end
        local function pose(duration)
            local pressed = drag and not drag.moved
            local focused = not drag and (hovered or selected)
            motion:To(art.scale, duration, { Scale = pressed and 0.9 or focused and 1.055 or 1 })
            motion:To(art.root, duration, { Position = UDim2.new(0.5, 0, 0.5, focused and -2 or 0) })
            motion:To(art.sheen, duration, { BackgroundTransparency = pressed and 0.86 or focused and 0.73 or 1 })
        end
        local function hideTip()
            if holdCancel then
                bag:Remove(holdCancel, true)
                holdCancel = nil
            end
            art.tip.Visible = false
        end
        local function cancelGesture(duration)
            hideTip()
            drag, pointer, blocked = nil, nil, nil
            hovered, selected = false, false
            pose(duration)
        end

        local lastVisible
        self.floatingVisual = function(enabled)
            local visible, wasEnabled = self.visible, gui.Enabled
            if lastVisible == visible and enabled == wasEnabled then
                return
            end
            local animated = enabled and wasEnabled and lastVisible ~= nil
            local duration = animated and 0.22 or 0
            lastVisible = visible
            if not enabled then
                cancelGesture(0)
            end
            art.label.Text = visible and "Hide UI" or "Show UI"
            motion:To(art.eye, duration, { Value = visible and 1 or 0 })
            motion:To(art.rim, duration, { Transparency = visible and 0 or 1 })
            motion:To(art.bloom, duration, { BackgroundTransparency = visible and 0.76 or 1 })
            motion:To(art.dot, duration, { BackgroundTransparency = visible and 0 or 1 })
            if animated then
                art.pulse.Color = visible and blue or muted
                motion:To(art.pulse, 0, { Transparency = 0.22 })
                motion:To(art.pulseScale, 0, { Scale = 0.93 })
                if art.tip.Visible then
                    motion:To(art.label, 0, { Position = UDim2.fromOffset(0, 3), TextTransparency = 0.34 })
                end
            else
                motion:To(art.pulseScale, 0, { Scale = 1 })
            end
            motion:To(art.pulse, animated and 0.38 or 0, { Transparency = 1 })
            if animated then
                motion:To(art.pulseScale, 0.38, { Scale = 1.26 })
            end
            motion:To(art.label, art.tip.Visible and duration or 0, {
                Position = UDim2.fromOffset(0, 0), TextTransparency = 0,
            })
            gui.Enabled = enabled
        end

        local function place(x, y)
            local view = host.AbsoluteSize
            if view.X <= 0 or view.Y <= 0 then
                return
            end
            local maxX = math.max(0, view.X - side)
            local maxY = math.max(0, view.Y - side - tipGap - tipHeight)
            local padX, padY = math.min(margin, maxX * 0.5), math.min(margin, maxY * 0.5)
            button.Position = UDim2.fromOffset(math.clamp(x, padX, maxX - padX), math.clamp(y, padY, maxY - padY))
        end
        local function clampToViewport()
            if relocated then
                place(button.Position.X.Offset, button.Position.Y.Offset)
            else
                place(14, (host.AbsoluteSize.Y - side) * 0.5)
            end
        end
        local function move(point)
            local delta = point - drag.start
            if not drag.moved then
                if delta.Magnitude <= dragThreshold then
                    return
                end
                hideTip()
                drag.moved, blocked, relocated = true, true, true
                pose(0.15)
            end
            place(drag.position.X + delta.X, drag.position.Y + delta.Y)
        end

        U.connect(bag, button.InputBegan, function(input)
            if drag or not available() or not U.primary(input) then
                return
            end
            pointer, blocked = input, false
            local press = { start = U.point(input), position = button.AbsolutePosition - host.AbsolutePosition }
            drag = press
            holdCancel = bag:After(holdDelay, function()
                if drag ~= press then
                    return
                end
                holdCancel = nil
                local state = input.UserInputState
                if blocked or not available() or state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                    return
                end
                -- A hold previews the action; its release must not fire the tap.
                blocked = true
                art.tip.Visible = true
            end)
            pose(0.1)
        end)
        U.connect(bag, S.Input.InputChanged, function(input)
            if not drag or not available() then
                return
            end
            local mouseMove = pointer.UserInputType == Enum.UserInputType.MouseButton1
                and input.UserInputType == Enum.UserInputType.MouseMovement
            if input == pointer or mouseMove then
                move(U.point(input))
            end
        end)
        U.connect(bag, S.Input.InputEnded, function(input)
            if not drag or input ~= pointer then
                return
            end
            hideTip()
            if input.UserInputState == Enum.UserInputState.Cancel then
                blocked = true
            else
                move(U.point(input))
            end
            drag = nil
            pose(0.16)
        end)
        U.connect(bag, button.Activated, function(input)
            if not available() then
                return
            end
            if input and U.primary(input) then
                -- Activated may arrive before or after InputEnded; block this gesture either way.
                if input ~= pointer then
                    return
                end
                hideTip()
                if blocked or input.UserInputState == Enum.UserInputState.Cancel
                    or (drag and (U.point(input) - drag.start).Magnitude > dragThreshold) then
                    return
                end
                blocked = true
            end
            self:SetVisible(not self.visible)
        end)
        U.connect(bag, button.MouseEnter, function()
            if available() then
                hovered = true
                pose(0.18)
            end
        end)
        U.connect(bag, button.MouseLeave, function()
            hovered = false
            if drag and pointer.UserInputType == Enum.UserInputType.MouseButton1 then
                hideTip()
            end
            pose(0.16)
        end)
        U.connect(bag, button.SelectionGained, function()
            if available() then
                selected = true
                pose(0.18)
            end
        end)
        U.connect(bag, button.SelectionLost, function()
            selected = false
            pose(0.16)
        end)
        U.connect(bag, S.Input.WindowFocusReleased, function()
            if available() then
                cancelGesture(0.16)
            end
        end)
        U.connect(bag, host:GetPropertyChangedSignal("AbsoluteSize"), function()
            if drag then
                cancelGesture(0.16)
            end
            clampToViewport()
        end)
        bag:Add(function()
            if self.floatingGui == gui then
                self.floatingGui, self.floatingLabel, self.floatingIndicator, self.floatingVisual = nil, nil, nil, nil
            end
        end)
        U.connect(bag, gui.Destroying, function()
            if not bag.dead then
                bag:Remove(gui)
                motion:Tree(gui)
                self.bag:Remove(bag, true)
            end
        end)

        gui.Parent = parent
        clampToViewport()
        self:_syncFloatingToggle()
    end
end

function Window:SetVisible(value)
    if self.destroyed then
        return self
    end
    self.visible = value == true
    if not self.visible then
        if self.tooltip then
            self.tooltip:Cancel()
        end
        self.overlay:Close(true)
        self:CloseSearch(true)
        self.input:Cancel()
        U.focusRelease(self)
    end
    if not self.visible and self.CloseSettings then
        self:CloseSettings(true)
    end
    self.gui.Enabled = self.visible
    self:_syncFloatingToggle()
    Geometry.layout(self)
    if self.visible and not self.activeTab then
        for _, tab in ipairs(self.tabs) do
            if tab.visible and not tab.disabled then
                tab:Select()
                break
            end
        end
    end
    return self
end
function Window:SetSidebarVisible(value)
    if self.destroyed then
        return self
    end
    self.sidebarOpen = value == true
    self.sidebar.Visible = not self.compact or self.sidebarOpen
    self.drawerShade.Visible = self.compact and self.sidebarOpen
    self.sidebar.ZIndex = self.compact and 12 or T.Z.Shell
    return self
end
function Window:_responsive(preserveCapture)
    if self.destroyed then
        return
    end
    self.overlay:Close(true)
    if self.tooltip then
        self.tooltip:Cancel()
    end
    if not preserveCapture then
        self.input:Cancel()
    end
    local view = self.stage.AbsoluteSize
    if view.X <= 0 or view.Y <= 0 then
        return
    end
    if self.defaultDesktopSize then
        self.baseWidth = math.clamp(T.Geometry.DesktopWidth, self.minimumSize.X, self.maximumSize.X)
        self.baseHeight = math.clamp(T.Geometry.DesktopHeight, self.minimumSize.Y, self.maximumSize.Y)
    end
    local portrait = view.X < 600 or (view.Y > view.X and view.X < 900)
    local width = portrait and math.max(320, self.manualSize and math.min(self.baseWidth, view.X - 16) or view.X - 16)
        or self.baseWidth
    local floorHeight = self.manualSize and math.min(400, self.baseHeight) or 400
    local height = portrait and math.max(floorHeight, math.min(self.baseHeight, view.Y - 24)) or self.baseHeight
    local drawer = portrait or width < 480
    self.scale = math.min(1, (view.X - 16) / width, (view.Y - 24) / height)
    self.scale = math.max(0.30, self.scale)
    self.compact = drawer
    self.root.Size = UDim2.fromOffset(width, height)
    self.uiScale.Scale = self.scale
    local side = drawer and 0 or T.Geometry.Sidebar
    self.content.Position = UDim2.fromOffset(side, 0)
    self.content.Size = UDim2.new(1, -side, 1, 0)
    self.menu.Visible = drawer
    self.sidebar.Size = UDim2.new(0, T.Geometry.Sidebar, 1, 0)
    self:SetSidebarVisible(self.sidebarOpen and drawer)
    self.searchPanel.Position = UDim2.new(0, drawer and 12 or T.Geometry.SearchInset, 0, T.Geometry.Header)
    self.searchPanel.Size = UDim2.new(1, -(drawer and 24 or T.Geometry.SearchInset * 2), 1, -T.Geometry.Header - 18)
    for _, tab in ipairs(self.tabs) do
        tab.title.Position = UDim2.fromOffset(drawer and 48 or 16, 10)
        tab.description.Position = UDim2.fromOffset(drawer and 48 or 16, 32)
        tab:_syncPages()
        for _, sub in ipairs(tab.subtabs) do
            local reserve = self.resizeEnabled and not self.compact and 44 or 0
            sub.scroll.frame.Size = UDim2.new(1, -T.Geometry.ContentRight, 1, -reserve)
            sub.scroll.rail.Size = UDim2.new(0, 18, 1, -reserve)
            for _, control in ipairs(sub.controls) do
                control:_layout()
            end
            sub.scroll:Update()
        end
    end
    if self.settingsButton then
        SettingsUI.footerLayout(self)
    end
    if self.settingsPanel then
        SettingsUI.layout(self)
    end
    SettingsUI.transientLayout(self)
    local size = Vector2.new(width * self.scale, height * self.scale)
    local center = self.root.Position
    local x = center.X.Scale * view.X + center.X.Offset
    local y = center.Y.Scale * view.Y + center.Y.Offset
    x = math.clamp(x, size.X * 0.5, math.max(size.X * 0.5, view.X - size.X * 0.5))
    y = math.clamp(y, size.Y * 0.5, math.max(size.Y * 0.5, view.Y - size.Y * 0.5))
    self.root.Position = UDim2.fromOffset(x, y)
    Geometry.layout(self)
end
function Window:Destroy()
    if self.destroyed then
        return
    end
    if self.tooltip then
        self.tooltip:Cancel()
    end
    if self.geometryCancel then
        self.bag:Remove(self.geometryCancel, true)
        self.geometryCancel = nil
        Geometry.flush(self)
    end
    if self.persistence and self.persistence.presentationCancel then
        self.bag:Remove(self.persistence.presentationCancel, true)
        self.persistence.presentationCancel = nil
        self.persistence:SavePresentation()
    end
    self:CloseSettings(true)
    self.destroyed = true
    self.overlay:Destroy()
    self.input:Cancel()
    U.focusRelease(self)
    for i = #self.tabs, 1, -1 do
        self.tabs[i]:Destroy()
    end
    if self.searchResultsBag then
        self.searchResultsBag:Destroy()
    end
    if self.settingsPages then
        for _, page in pairs(self.settingsPages) do
            for i = #page.controls, 1, -1 do
                page.controls[i]:Destroy()
            end
            page.bag:Destroy()
        end
    end
    if self.profileListBag then
        self.profileListBag:Destroy()
    end
    if self.toastBag then
        self.toastBag:Destroy()
    end
    self.toastBag, self.toastGroup = nil, nil
    self.motion:Destroy()
    self.bag:Destroy()
    if Library.windows then
        Library.windows[self] = nil
    end
    if self.registry[self.id] == self then
        self.registry[self.id] = nil
    end
    table.clear(self.index)
    table.clear(self.Flags)
    table.clear(self.bindings)
    if self.localeBindings then
        table.clear(self.localeBindings)
    end
    if self.localeOwners then
        table.clear(self.localeOwners)
    end
end
function Window:AddTab(config)
    assert(not self.destroyed, "Neron window is destroyed")
    config = config or {}
    local categoryName = tostring(config.Category or "GENERAL"):upper()
    local category = self.categories[categoryName]
    if not category then
        self.categorySerial = (self.categorySerial or 0) + 1
        local box = U.frame(self.sidebarScroll.frame, {
            Name = categoryName,
            Size = UDim2.new(1, -10, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = self.categorySerial,
            ZIndex = self.sidebar.ZIndex + 1,
        }, self)
        local layout = U.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, box)
        local heading = U.label(box, categoryName, T.Type.Category, self.theme.TextSecondary, {
            Size = UDim2.new(1, -16, 0, T.Geometry.Category),
            Position = UDim2.fromOffset(10, 0),
            Font = Enum.Font.GothamBold,
            LayoutOrder = 0,
        })
        U.new("UIPadding", { PaddingLeft = UDim.new(0, 10) }, box)
        U.bind(self, heading, "TextColor3", "TextSecondary")
        category = { box = box, layout = layout, tabs = {}, heading = heading, name = categoryName }
        Locale.enroll(self, category, { LocaleKey = config.CategoryKey, Localize = config.Localize }, "Category")
        self.categories[categoryName] = category
        table.insert(self.categoryOrder, category)
    end
    local tab = setmetatable({
        window = self,
        bag = Maid.new(self.motion),
        name = tostring(config.Name or "Tab"),
        config = config,
        descriptionText = tostring(config.Description or ""),
        tooltipText = config.Tooltip or config.ToolTip,
        visible = config.Visible ~= false,
        disabled = config.Disabled == true,
        subtabs = {},
        category = category,
    }, Tab)
    table.insert(self.tabs, tab)
    table.insert(category.tabs, tab)
    category.tabSerial = (category.tabSerial or 0) + 1
    tab.row = U.button(category.box, {
        Name = tab.name,
        Size = UDim2.new(1, -4, 0, T.Geometry.SidebarTab),
        LayoutOrder = category.tabSerial,
        ZIndex = self.sidebar.ZIndex + 2,
        Visible = tab.visible,
    })
    tab.bag:Add(tab.row)
    U.corner(tab.row, T.Radius.Row)
    tab.icon = Icons.make(tab.row, config.Icon or "settings", 14, self.theme.TextSecondary, self)
    tab.icon.Position = UDim2.new(0, 16, 0, 0.5 * T.Geometry.SidebarTab - 7)
    tab.label = U.label(
        tab.row,
        tab.name,
        T.Type.Tab,
        self.theme.TextSecondary,
        { Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -48, 1, 0), Font = Enum.Font.GothamMedium }
    )
    tab.header = U.frame(
        self.content,
        { Name = "Header", Size = UDim2.new(1, 0, 0, T.Geometry.Header), Visible = false, ZIndex = T.Z.Content },
        self,
        "HeaderBackground"
    )
    tab.bag:Add(tab.header)
    tab.title = U.label(tab.header, tab.name, T.Type.PageTitle, self.theme.TextPrimary, {
        Position = UDim2.fromOffset(self.compact and 48 or 16, 10),
        Size = UDim2.new(1, -72, 0, 22),
        Font = Enum.Font.GothamBold,
    })
    tab.description = U.label(
        tab.header,
        tab.descriptionText,
        T.Type.PageSubtitle,
        self.theme.TextMuted,
        { Position = UDim2.fromOffset(self.compact and 48 or 16, 32), Size = UDim2.new(1, -72, 0, 18) }
    )
    U.bind(self, tab.title, "TextColor3", "TextPrimary")
    U.bind(self, tab.description, "TextColor3", "TextMuted")
    tab.strip = U.frame(self.content, {
        Name = "SubTabs",
        Position = UDim2.fromOffset(0, T.Geometry.Header),
        Size = UDim2.new(1, -26, 0, T.Geometry.Strip),
        Visible = false,
        ZIndex = T.Z.Content,
    }, self)
    tab.bag:Add(tab.strip)
    tab.stripScroll = U.new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -1),
        CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.X,
        ScrollingDirection = Enum.ScrollingDirection.X,
        ScrollBarThickness = 0,
        ZIndex = tab.strip.ZIndex,
    }, tab.strip)
    tab.stripLayout = U.new("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    }, tab.stripScroll)
    U.new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, tab.stripScroll)
    U.frame(
        tab.strip,
        { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), ZIndex = tab.strip.ZIndex },
        self,
        "Separator"
    )
    tab.indicator = U.frame(tab.stripScroll, {
        Name = "ActiveIndicator",
        Size = UDim2.fromOffset(0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        ZIndex = tab.strip.ZIndex + 3,
    }, self, "Accent")
    -- The shared indicator is outside the layout's sibling set.
    tab.indicator.Parent = tab.strip
    Tooltip.bind(self, tab, tab.row, tab.bag, function()
        return tab.displayTooltip or tab.displayDescription or tab.descriptionText
    end, function()
        return tab.visible and not tab.disabled and not self.settingsOpen
    end)
    U.connect(tab.bag, tab.row.Activated, function()
        if Tooltip.blocked(self, tab) then
            return
        end
        self:_selectTab(tab)
    end)
    U.connect(tab.bag, tab.row.MouseEnter, function()
        tab.hover = true
        tab:_render()
    end)
    U.connect(tab.bag, tab.row.MouseLeave, function()
        tab.hover = false
        tab:_render()
    end)
    Locale.enroll(self, tab, config, "Tab")
    tab:_render()
    if not self.activeTab and tab.visible and not tab.disabled then
        self:_selectTab(tab)
    end
    return tab
end
function Tab:_render()
    if self.destroyed then
        return
    end
    local w = self.window
    local selected = w.activeTab == self
    local color = self.disabled and w.theme.TextDisabled
        or ((selected or self.hover) and w.theme.TextPrimary or w.theme.TextSecondary)
    w.motion:To(self.label, T.Motion.Micro, { TextColor3 = color })
    Icons.color(self.icon, selected and w.theme.Accent or color)
    w.motion:To(
        self.row,
        T.Motion.Micro,
        { BackgroundColor3 = w.theme.RowHover, BackgroundTransparency = (selected or self.hover) and 0.12 or 1 }
    )
end
-- A direct page is still a real SubTab owner internally. No parallel flag or canvas registry.
function Tab:_syncPages()
    if self.destroyed then
        return
    end
    local explicit = false
    for _, sub in ipairs(self.subtabs) do
        if not sub.direct and not sub.destroyed and sub.visible then
            explicit = true
            break
        end
    end
    self.hasSubTabs = explicit
    self.strip.Visible = self.window.activeTab == self and explicit
    local top = explicit and T.Geometry.ContentTop or T.Geometry.DirectContentTop
    for _, sub in ipairs(self.subtabs) do
        sub.button.Visible = sub.visible and (not sub.direct or explicit)
        if sub.contentTop ~= top then
            sub.contentTop = top
            self.window.motion:Cancel(sub.host, "Position")
            sub.host.Position = UDim2.fromOffset(0, top)
            sub.host.Size = UDim2.new(1, 0, 1, -top)
        end
    end
    self:_indicator()
end
function Tab:_direct()
    assert(not self.destroyed, "Neron tab is destroyed")
    if not self.directPage or self.directPage.destroyed then
        self.directPage = self:_addSubTab({ Name = "General", LocaleKey = "General" }, true)
    end
    return self.directPage
end
function Tab:SelectDirect()
    self:_direct():Select()
    return self
end
function Tab:_selectSub(sub)
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    local w = self.window
    if
        not w:_canNavigate()
        or self.destroyed
        or self.disabled
        or not self.visible
        or sub.destroyed
        or sub.disabled
        or not sub.visible
    then
        return
    end
    if w.activeTab ~= self then
        w:_selectTab(self)
    end
    if w.settingsOpen then
        w:CloseSettings(true)
    end
    w.overlay:Close(true)
    w.input:Cancel()
    w:CloseSearch(true)
    U.focusRelease(w)
    for _, other in ipairs(self.subtabs) do
        if other ~= sub then
            other.host.Visible = false
            w.motion:Cancel(other.host)
        end
    end
    self.activeSub = sub
    self:_syncPages()
    sub.host.Visible = true
    w.motion:Cancel(sub.host)
    sub.host.GroupTransparency = 0.65
    sub.host.Position = UDim2.fromOffset(-12, sub.contentTop)
    w.motion:To(
        sub.host,
        T.Motion.Structural,
        { GroupTransparency = 0, Position = UDim2.fromOffset(0, sub.contentTop) }
    )
    for _, other in ipairs(self.subtabs) do
        other:_render()
    end
    self:_indicator()
    Radial.refresh(w)
end
function Tab:_indicator()
    local sub = self.activeSub
    if not sub or sub.destroyed then
        self.indicator.Visible = false
        return
    end
    self.indicator.Visible = self.window.activeTab == self and self.hasSubTabs == true
    local x = (sub.button.AbsolutePosition.X - self.strip.AbsolutePosition.X) / self.window.scale
    self.window.motion:To(
        self.indicator,
        T.Motion.Fast,
        { Position = UDim2.new(0, x - 8, 1, -1), Size = UDim2.fromOffset(sub.button.Size.X.Offset + 8, 1) }
    )
end
function Tab:AddSubTab(config)
    return self:_addSubTab(config, false)
end
function Tab:_addSubTab(config, direct)
    assert(not self.destroyed, "Neron tab is destroyed")
    config = config or {}
    local w = self.window
    local sub = setmetatable({
        window = w,
        tab = self,
        bag = Maid.new(w.motion),
        config = config,
        name = tostring(config.Name or "General"),
        visible = config.Visible ~= false,
        disabled = config.Disabled == true,
        direct = direct == true,
        controls = {},
        tooltipText = config.Tooltip or config.ToolTip,
    }, SubTab)
    table.insert(self.subtabs, sub)
    self.subSerial = (self.subSerial or 0) + 1
    local width = math.ceil(U.width(sub.name, T.Type.SubTab, Enum.Font.GothamMedium)) + 20 + (config.Icon and 20 or 0)
    sub.button = U.button(self.stripScroll, {
        Name = sub.name,
        Size = UDim2.fromOffset(width, T.Geometry.Strip - 1),
        LayoutOrder = direct and 0 or self.subSerial,
        Visible = sub.visible,
        ZIndex = self.strip.ZIndex + 1,
    })
    sub.bag:Add(sub.button)
    sub.label = U.label(sub.button, sub.name, T.Type.SubTab, w.theme.TextMuted, {
        Position = UDim2.fromOffset(config.Icon and 28 or 8, 0),
        Size = UDim2.new(1, -(config.Icon and 28 or 8), 1, 0),
        Font = Enum.Font.GothamMedium,
    })
    if config.Icon then
        sub.icon = Icons.make(sub.button, config.Icon, 12, w.theme.TextMuted, w)
        sub.icon.Position = UDim2.new(0, 8, 0.5, -6)
    end
    sub.host = U.new("CanvasGroup", {
        Name = "Page",
        Position = UDim2.fromOffset(0, T.Geometry.ContentTop),
        Size = UDim2.new(1, 0, 1, -T.Geometry.ContentTop),
        GroupTransparency = 0,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = T.Z.Content,
    }, w.content)
    sub.bag:Add(sub.host)
    sub.scroll = Scroll.make(w, sub.host, sub.bag)
    local reserve = w.resizeEnabled and not w.compact and 44 or 0
    sub.scroll.frame.Size = UDim2.new(1, -T.Geometry.ContentRight, 1, -reserve)
    sub.scroll.rail.Size = UDim2.new(0, 18, 1, -reserve)
    sub.scroll.frame.Position = UDim2.fromOffset(T.Geometry.ContentLeft, 0)
    Tooltip.bind(w, sub, sub.button, sub.bag, function()
        return sub.displayTooltip or sub.tooltipText or ""
    end, function()
        return sub.visible
            and not sub.disabled
            and self.visible
            and not self.disabled
            and w.activeTab == self
            and not w.settingsOpen
    end)
    U.connect(sub.bag, sub.button.Activated, function()
        if not sub.disabled and not Tooltip.blocked(w, sub) then
            self:_selectSub(sub)
        end
    end)
    U.connect(sub.bag, sub.button.MouseEnter, function()
        sub.hover = true
        sub:_render()
    end)
    U.connect(sub.bag, sub.button.MouseLeave, function()
        sub.hover = false
        sub:_render()
    end)
    U.connect(sub.bag, sub.button:GetPropertyChangedSignal("AbsolutePosition"), function()
        if self.activeSub == sub then
            self:_indicator()
        end
    end)
    Locale.enroll(w, sub, config, "SubTab")
    sub:_render()
    self:_syncPages()
    if not self.activeSub and sub.visible and not sub.disabled then
        self.activeSub = sub
        if w.activeTab == self then
            self:_selectSub(sub)
        end
    end
    return sub
end
function Tab:Select()
    self.window:_selectTab(self)
    return self
end
function Tab:SetName(name)
    if self.destroyed then
        return self
    end
    self.name = tostring(name)
    Locale.refreshOwner(self)
    self.window:_indexChanged()
    return self
end
function Tab:SetDescription(text)
    if self.destroyed then
        return self
    end
    self.descriptionText = tostring(text or "")
    Locale.refreshOwner(self)
    self.window:_indexChanged()
    return self
end
function Tab:_fallback()
    if self.window.activeTab == self then
        self.window.overlay:Close(true)
        self.window.input:Cancel()
        self.window:CloseSearch(true)
        U.focusRelease(self.window)
        self.header.Visible = false
        self.strip.Visible = false
        if self.activeSub then
            self.activeSub.host.Visible = false
        end
        self.window.activeTab = nil
        for _, other in ipairs(self.window.tabs) do
            if other ~= self and not other.destroyed and other.visible and not other.disabled then
                other:Select()
                break
            end
        end
    end
end
function Tab:SetVisible(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.visible = value == true
    self.row.Visible = self.visible
    if not self.visible then
        self:_fallback()
    elseif not self.disabled and not self.window.activeTab then
        self:Select()
    end
    self.window:_indexChanged()
    return self
end
function Tab:SetDisabled(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.disabled = value == true
    if self.disabled then
        self:_fallback()
    elseif self.visible then
        self:SetVisible(true)
    end
    self:_render()
    self.window:_indexChanged()
    return self
end
function Tab:Destroy()
    if self.destroyed then
        return
    end
    self:_fallback()
    self.destroyed = true
    for i = #self.subtabs, 1, -1 do
        self.subtabs[i]:Destroy()
    end
    U.remove(self.window.tabs, self)
    U.remove(self.category.tabs, self)
    self.bag:Destroy()
    if #self.category.tabs == 0 then
        self.category.box:Destroy()
        U.remove(self.window.categoryOrder, self.category)
        for name, category in pairs(self.window.categories) do
            if category == self.category then
                self.window.categories[name] = nil
            end
        end
    end
end
function SubTab:_render()
    if self.destroyed then
        return
    end
    local w = self.window
    local active = self.tab.activeSub == self
    local c = self.disabled and w.theme.TextDisabled
        or ((active or self.hover) and w.theme.TextPrimary or w.theme.TextMuted)
    w.motion:To(self.label, T.Motion.Micro, { TextColor3 = c })
    local withIcon = self.icon and active
    self.label.Position = UDim2.fromOffset(withIcon and 25 or 8, 0)
    self.label.Size = UDim2.new(1, -(withIcon and 25 or 8), 1, 0)
    self.button.Size = UDim2.fromOffset(
        math.ceil(U.width(self.displayName or self.name, T.Type.SubTab, Enum.Font.GothamMedium))
            + 20
            + (withIcon and 20 or 0),
        T.Geometry.Strip - 1
    )
    if self.icon then
        self.icon.Visible = active
        Icons.color(self.icon, active and w.theme.Accent or c)
    end
end
function SubTab:Select()
    self.tab:_selectSub(self)
    return self
end
function SubTab:SetName(name)
    if self.destroyed then
        return self
    end
    self.name = tostring(name)
    Locale.refreshOwner(self)
    self.window:_indexChanged()
    return self
end
function SubTab:_fallback()
    if self.tab.activeSub == self then
        self.window.overlay:Close(true)
        self.window.input:Cancel()
        U.focusRelease(self.window)
        self.host.Visible = false
        self.tab.activeSub = nil
        for _, other in ipairs(self.tab.subtabs) do
            if other ~= self and other.visible and not other.disabled and not other.destroyed then
                self.tab.activeSub = other
                if self.window.activeTab == self.tab then
                    other:Select()
                end
                break
            end
        end
        self.tab:_indicator()
    end
end
function SubTab:SetVisible(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.visible = value == true
    self.button.Visible = self.visible
    if not self.visible then
        self:_fallback()
    elseif not self.disabled and not self.tab.activeSub then
        self.tab.activeSub = self
        if self.window.activeTab == self.tab then
            self:Select()
        end
    end
    self.tab:_syncPages()
    self.window:_indexChanged()
    return self
end
function SubTab:SetDisabled(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.disabled = value == true
    if self.disabled then
        self:_fallback()
    elseif self.visible then
        self:SetVisible(true)
    end
    self:_render()
    self.window:_indexChanged()
    return self
end
function SubTab:Destroy()
    if self.destroyed then
        return
    end
    self:_fallback()
    self.destroyed = true
    for i = #self.controls, 1, -1 do
        self.controls[i]:Destroy()
    end
    U.remove(self.tab.subtabs, self)
    self.bag:Destroy()
    if self.tab.directPage == self then
        self.tab.directPage = nil
    end
    self.tab:_syncPages()
end

-- One continuous row system. No component cards; separators and typography carry hierarchy.
function Components.row(page, config, kind)
    assert(not page.destroyed, "Neron subtab is destroyed")
    config = config or {}
    local w = page.window
    local dependency = config._DependentGroup
    assert(not dependency or (not dependency.destroyed and dependency.owner.page == page), "Invalid dependent owner")
    if config.Flag ~= nil then
        assert(
            type(config.Flag) == "string" and #config.Flag > 0 and #config.Flag <= 256,
            "Neron Flag must be a nonempty string (maximum 256 bytes)"
        )
        -- Keep the first owner. Reject before allocating any UI or changing Flags.
        assert(not w.flagOwners[config.Flag], "Neron duplicate Flag: " .. config.Flag)
    end
    local self = setmetatable({
        page = page,
        window = w,
        bag = Maid.new(w.motion),
        kind = kind,
        config = config,
        state = {
            Disabled = config.Disabled == true,
            Locked = kind == "Toggle" and config.Locked == true,
            Visible = config.Visible ~= false,
            Hovered = false,
            Pressed = false,
            Open = false,
        },
        inlineOwner = config.InlineWith,
        dependentGroup = dependency,
        attachments = {},
        name = tostring(config.Name or kind),
        description = tostring(config.Description or ""),
        tooltipText = config.Tooltip or config.ToolTip,
        value = nil,
        flag = config.Flag,
    }, Control)
    table.insert(page.controls, self)
    if not page.system then
        table.insert(w.index, self)
    end
    page.controlSerial = (page.controlSerial or 0) + 1
    if self.flag then
        w.flagOwners[self.flag] = self
    end
    if Profiles.stateful[kind] and w.persistence then
        w.persistence:BeginControl(self)
    end
    self.row = U.new(self.inlineOwner and "Frame" or "TextButton", {
        Name = self.name,
        Size = UDim2.new(1, 0, 0, T.Geometry.Row),
        Visible = self.state.Visible,
        LayoutOrder = page.controlSerial * 2,
        ZIndex = page.scroll.frame.ZIndex + 1,
    }, dependency and dependency.body or page.scroll.frame)
    if dependency then
        table.insert(dependency.controls, self)
        if dependency.section then
            dependency.promoted = true
        end
    end
    self.row.BackgroundTransparency = 0
    self.row.BackgroundColor3 = w.theme.RowBackground
    U.corner(self.row, T.Radius.Row)
    self.bag:Add(self.row)
    self.label =
        U.label(self.row, self.name, T.Type.ElementTitle, w.theme.TextSecondary, { Font = Enum.Font.GothamBold })
    self.desc = U.label(
        self.row,
        self.description,
        T.Type.Description,
        w.theme.TextMuted,
        { TextWrapped = true, TextTruncate = Enum.TextTruncate.None, TextYAlignment = Enum.TextYAlignment.Top }
    )
    self.separator = U.frame(self.row, {
        Position = UDim2.new(0, T.Geometry.LabelInset, 1, -1),
        Size = UDim2.new(1, -T.Geometry.LabelInset * 2, 0, 1),
        ZIndex = self.row.ZIndex + 1,
    }, w, "Separator")
    if dependency and not dependency.section then
        self.dependencyBranch = U.frame(self.row, {
            Name = "DependentBranch",
            Position = UDim2.fromOffset(-2, 32),
            Size = UDim2.fromOffset(T.Spacing.Tiny * 2, 1),
            BackgroundTransparency = 0.5,
            ZIndex = self.row.ZIndex + 1,
        }, w, "AccentMuted")
    end
    self.lane = U.frame(self.row, {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 0),
        Size = UDim2.fromOffset(T.Geometry.ControlLane, T.Geometry.Row),
        ZIndex = self.row.ZIndex + 2,
    }, w)
    U.connect(self.bag, self.row.MouseEnter, function()
        self.state.Hovered = true
        self:_render()
    end)
    U.connect(self.bag, self.row.MouseLeave, function()
        self.state.Hovered = false
        self:_render()
    end)
    U.connect(self.bag, self.row.InputBegan, function(input)
        if U.primary(input) and self:_usable() then
            self.state.Pressed = true
            self.window.pressed[self] = input
            self:_render()
        end
    end)
    U.connect(self.bag, self.row.InputEnded, function(input)
        if U.primary(input) then
            self.state.Pressed = false
            self:_render()
        end
    end)
    U.connect(self.bag, self.row:GetPropertyChangedSignal("AbsoluteSize"), function()
        self:_layout()
    end)
    if self.inlineOwner then
        assert(
            self.inlineOwner.page == page and not self.inlineOwner.destroyed,
            "Neron inline controls must share a subtab"
        )
        self.row.Parent = self.inlineOwner.row
        self.row.BackgroundTransparency = 1
        self.label.Visible = false
        self.desc.Visible = false
        self.separator.Visible = false
        table.insert(self.inlineOwner.attachments, self)
    end
    self:_layout()
    Tooltip.bind(w, self, self.row, self.bag, function()
        return self.displayTooltip or self.displayDescription or self.description
    end, function()
        return self:_available() and (not self.sectionGroup or not self.sectionGroup.promoted)
    end)
    -- System names are already localized by SettingsUI's key registry. Enroll their
    -- endpoints too, but never reinterpret profile names, text values or callback state.
    Locale.enroll(w, self, page.system and { Localize = false } or config, "Control")
    w:_indexChanged()
    return self
end
function Control:_available()
    return not self.destroyed
        and Dependency.available(self)
        and not Tooltip.blocked(self.window, self)
        and (not self.inlineOwner or self.inlineOwner:_usable())
        and not self.state.Disabled
        and self.state.Visible
        and self.window.visible
        and not self.window.destroyed
        and not self.window.searchOpen
        and not self.window.confirmation
        and not self.window.transfer
        and (self.page.system and self.window.settingsOpen and self.window.settingsCategory == self.page.name or not self.page.system and not self.window.settingsOpen)
        and self.page.visible
        and not self.page.disabled
        and self.page.tab.visible
        and not self.page.tab.disabled
        and (self.page.system or self.window.activeTab == self.page.tab)
        and (self.page.system or self.page.tab.activeSub == self.page)
end
function Control:_usable()
    return not self.state.Locked and self:_available()
end
function Control:_layout()
    if self.destroyed then
        return
    end
    if self.webhookLayout then
        self.webhookLayout(self)
        Dependency.changed(self)
        return
    end
    if self.inlineOwner then
        self.row.Size = UDim2.fromScale(1, 1)
        self.lane.Size = UDim2.fromOffset(32, self.inlineOwner.lane.Size.Y.Offset)
        self.lane.Position = UDim2.new(
            1,
            -T.Geometry.AttachedSwatchInset,
            self.inlineOwner.lane.Position.Y.Scale,
            self.inlineOwner.lane.Position.Y.Offset
        )
        return
    end
    local width = self.layoutWidth or self.row.AbsoluteSize.X / self.window.scale
    local narrow = self.window.compact
        or ((self.window.manualSize or self.window.defaultDesktopSize) and not self.columnInline and width < 400)
    local description = self.displayDescription or self.description
    local hasDesc = description ~= ""
    local h = self.dependentGroup and self.dependentGroup.section and T.Geometry.SectionRow or T.Geometry.Row
    local descriptionHeight = 0
    if hasDesc then
        local width = math.max(80, self.row.AbsoluteSize.X / self.window.scale - 32)
        local lines = S.Text:GetTextSize(description, T.Type.Description, Enum.Font.Gotham, Vector2.new(width, 1000)).Y
        descriptionHeight = math.ceil(lines)
        h = math.max(h, descriptionHeight + 44)
    end
    local laneWidth = math.min(T.Geometry.ControlLane, math.max(130, width * 0.38))
    if narrow then
        h = hasDesc and math.max(106, descriptionHeight + 82) or 90
        laneWidth = math.min(T.Geometry.ControlLane, width - 32)
    end
    self.row.Size = self.layoutWidth and UDim2.fromOffset(self.layoutWidth, h) or UDim2.new(1, 0, 0, h)
    self.lane.Size = UDim2.fromOffset(laneWidth, narrow and 34 or (hasDesc and 44 or h))
    self.lane.Position = narrow and UDim2.new(1, -16, 1, -40) or UDim2.new(1, -16, 0, 0)
    local titleWidth = narrow and width - 32 or math.max(40, width - laneWidth - 40)
    self.label.Position = UDim2.fromOffset(T.Geometry.LabelInset, hasDesc and 12 or (narrow and 12 or h / 2 - 10))
    self.label.Size = UDim2.fromOffset(titleWidth, 20)
    self.desc.Visible = hasDesc
    self.desc.Position = UDim2.fromOffset(T.Geometry.LabelInset, 34)
    self.desc.Size = UDim2.new(1, -32, 0, narrow and descriptionHeight or h - 40)
    if self.layoutVisual then
        self:layoutVisual(laneWidth)
    end
    for _, attached in ipairs(self.attachments) do
        attached:_layout()
    end
    if self.dependencyBranch then
        self.dependencyBranch.Position = UDim2.fromOffset(-2, self.label.Position.Y.Offset + 10)
    end
    if self.settingsGroup then
        self.settingsGroup:Layout()
    end
    Dependency.changed(self)
end
function Control:_render()
    if self.destroyed then
        return
    end
    local w = self.window
    local s = self.state
    local on = s.Hovered
        or s.Highlight
        or s.Open
        or s.Pressed
        or s.Focused
        or (self.kind == "Toggle" and self.value == true)
    local color = s.Disabled and w.theme.TextDisabled
        or (
            (on or self.systemHeading) and w.theme.TextPrimary
            or (self.page.system and w.theme.SystemText or w.theme.TextSecondary)
        )
    w.motion:To(self.label, T.Motion.Micro, { TextColor3 = color })
    w.motion:To(self.desc, T.Motion.Micro, {
        TextColor3 = s.Disabled and w.theme.TextDisabled
            or (self.page.system and w.theme.TextSecondary or w.theme.TextMuted),
    })
    w.motion:To(
        self.row,
        T.Motion.Micro,
        { BackgroundColor3 = s.Pressed and w.theme.RowPressed or (on and w.theme.RowHover or w.theme.RowBackground) }
    )
    if self.renderVisual then
        self:renderVisual()
    end
    if self.settingsGroup then
        self.settingsGroup:Sync(self.applyOptions and self.applyOptions.Animate == false)
    end
    if self.webhookOwner then
        self.webhookOwner:_render()
    end
end
function Control:_emit()
    if type(self.config.Callback) ~= "function" or self.destroyed then
        return
    end
    if self.emitting then
        self.pending = true
        return
    end
    self.emitting = true
    self.callbackError = nil
    local count = 0
    repeat
        self.pending = false
        count += 1
        local value = U.copy(self.value)
        self.lastEmitted = self:Serialize()
        self.emissionRevision = self.revision
        local ok, err = xpcall(function()
            if self.kind == "RangeSlider" then
                self.config.Callback(value[1], value[2])
            elseif self.kind == "Button" then
                self.config.Callback()
            elseif self.kind == "ColorPicker" then
                self.config.Callback(value, self.alpha)
            else
                self.config.Callback(value)
            end
        end, debug.traceback)
        if not ok then
            self.callbackError = tostring(err)
            U.warn(self.name, err)
        end
    until self.destroyed or not self.pending or count >= 8
    if self.pending and not self.destroyed then
        self.callbackError = "callback reentry limit reached"
        U.warn(self.name, self.callbackError)
    end
    self.emitting = false
    self.pending = false
end
function Control:_commit(value, silent, extraChanged)
    if self.destroyed then
        return self
    end
    local changed = extraChanged == true or not U.equal(self.value, value)
    if changed then
        self.revision = (self.revision or 0) + 1
    end
    self.value = U.copy(value)
    if self.flag then
        self.window.Flags[self.flag] = U.copy(value)
    end
    self:_render()
    if changed and self.window.persistence then
        self.window.persistence:ControlChanged(self)
    end
    if changed and not silent then
        self:_emit()
    end
    return self
end
function Control:Get()
    return U.copy(self.value)
end
-- Inspect render endpoints, not transient tween positions. Motion leases are the owned final visual targets.
function Motion:Target(object, property)
    local slots = self.leases[object]
    return slots and slots[property] and slots[property].goal or object[property]
end
function Control:VerifyHydration(expected, stateOnly)
    if self.destroyed then
        return false, "Destroyed during hydration"
    end
    if not U.equal(self:Serialize(), expected) then
        return false, "Canonical value differs"
    end
    if self.flag and not U.equal(self.value, self.window.Flags[self.flag]) then
        return false, "Flag differs"
    end
    if stateOnly then return true end
    local kind = self.kind
    if kind == "SpatialSelector" then
        local id = self.value.Selected
        if id then
            local region = self:FindRegion(id)
            local settings = self:GetRegion(id)
            if self.inspectorTitle.Text ~= Spatial.name(self.window, region) then
                return false, "Spatial context label differs"
            end
            for key, control in pairs(self.inspectorControls) do
                local expected = key == "Opacity" and math.round(settings[key] * 100) or settings[key]
                if not U.equal(control:Get(), expected) then
                    return false, "Spatial inspector " .. key .. " differs"
                end
            end
            local visual = self.visuals[id]
            if not visual or self.window.motion:Target(self.marker, "Position").X.Offset ~= visual.center.X then
                return false, "Spatial marker differs"
            end
        end
    elseif kind == "Toggle" then
        local inset = T.Geometry.ToggleInset + T.Geometry.ToggleKnob / 2
        local position = self.window.motion:Target(self.knob, "Position")
        if position.X.Offset ~= (self.value and T.Geometry.Toggle - inset or inset) then
            return false, "Toggle knob target differs"
        end
        local state, theme = self.state, self.window.theme
        local track = state.Disabled and theme.InputBackground
            or (
                state.Locked and theme.DropdownBackground
                or (self.value and theme.ToggleTrackOn or theme.ToggleTrackOff)
            )
        local knob = state.Disabled and theme.TextDisabled
            or (state.Locked and theme.TextSecondary or (self.value and theme.ToggleKnobOn or theme.ToggleKnobOff))
        if not state.Disabled and not state.Locked then
            if state.Hovered then
                track = track:Lerp(theme.TextPrimary, 0.035)
            end
            if state.Pressed then
                knob = knob:Lerp(track, 0.12)
            end
        end
        if
            self.window.motion:Target(self.track, "BackgroundColor3") ~= track
            or self.window.motion:Target(self.knob, "BackgroundColor3") ~= knob
        then
            return false, "Toggle theme colors differ"
        end
    elseif kind == "Slider" or kind == "RangeSlider" then
        local range, n = kind == "RangeSlider", self.number
        local low, high = n.min, self.value
        if range then
            low, high = self.value[1], self.value[2]
        end
        local a, b = (low - n.min) / (n.max - n.min), (high - n.min) / (n.max - n.min)
        local travel = self.track.Size.X.Offset - T.Geometry.Thumb
        local function near(x, y)
            return math.abs(x - y) < 1e-5
        end
        if
            not near(self.thumbs[1].Position.X.Offset, T.Geometry.Thumb / 2 + (range and a or b) * travel)
            or (range and not near(self.thumbs[2].Position.X.Offset, T.Geometry.Thumb / 2 + b * travel))
            or not near(self.fill.Position.X.Offset, range and a * travel or 0)
            or not near(self.fill.Size.X.Offset, (range and b - a or b) * travel + T.Geometry.Thumb)
        then
            return false, "Slider geometry differs"
        end
        local text = range and (Components.format(n, low) .. ", " .. Components.format(n, high))
            or Components.format(n, high)
        if self.valueLabel.Text ~= text then
            return false, "Slider label differs"
        end
    elseif kind == "Dropdown" or kind == "MultiDropdown" then
        local multi = kind == "MultiDropdown"
        local text = Locale.selection(self)
        if self.valueLabel.Text ~= text then
            return false, "Dropdown label differs"
        end
        for _, option in ipairs(self.optionRows or {}) do
            local selected = multi and table.find(self.value, option.value) ~= nil
                or (not multi and option.value == self.value)
            if option.dot.Visible ~= selected then
                return false, "Dropdown popup selection differs"
            end
        end
    elseif kind == "NumericStepper" then
        if self.box.Text ~= self:_text(self.value) then
            return false, "Numeric field differs"
        end
    elseif kind == "Textbox" then
        if self.box.Text ~= self.value then
            return false, "Textbox text differs"
        end
    elseif kind == "ColorPicker" then
        if self.swatch.BackgroundColor3 ~= self.value then
            return false, "Color preview differs"
        end
        local alpha = (self.state.Disabled or (self.inlineOwner and self.inlineOwner.state.Disabled)) and 0.65
            or 1 - self.alpha
        if math.abs(self.swatch.BackgroundTransparency - alpha) > 1e-6 then
            return false, "Alpha preview differs"
        end
        if self.picker then
            local p = self.picker
            if
                p.svHandle.Position.X.Scale ~= self.saturation
                or p.svHandle.Position.Y.Scale ~= 1 - self.brightness
                or p.hueHandle.Position.X.Scale ~= self.hue
                or (p.alphaHandle and p.alphaHandle.Position.X.Scale ~= self.alpha)
            then
                return false, "Color picker handles differ"
            end
        end
    end
    return true
end

function Control:GetValue()
    return self:Get()
end
function Control:Normalize(value)
    local kind = self.kind
    if kind == "SpatialSelector" then
        return self:normalize(value)
    elseif kind == "Toggle" then
        if type(value) ~= "boolean" then
            return nil, false, "Expected boolean"
        end
        return not self.state.Locked and value, true
    elseif kind == "Slider" or kind == "NumericStepper" then
        if type(value) ~= "number" or U.finite(value, nil) == nil then
            return nil, false, "Expected finite number"
        end
        return Components.quantize(self.number, value), true
    elseif kind == "RangeSlider" then
        if type(value) ~= "table" then
            return nil, false, "Expected range"
        end
        local low, high = value[1] or value.Min, value[2] or value.Max
        if
            type(low) ~= "number"
            or type(high) ~= "number"
            or U.finite(low, nil) == nil
            or U.finite(high, nil) == nil
        then
            return nil, false, "Expected two finite numbers"
        end
        low, high = Components.quantize(self.number, low), Components.quantize(self.number, high)
        return { math.min(low, high), math.max(low, high) }, true
    elseif kind == "Dropdown" then
        if value == nil then
            return nil, true
        end
        if type(value) ~= "string" then
            return nil, false, "Expected option string"
        end
        if not table.find(self.values, value) then
            return nil, false, #self.values == 0 and "WaitingForOptions" or "Unavailable option"
        end
        return value, true
    elseif kind == "MultiDropdown" then
        if type(value) ~= "table" then
            return nil, false, "Expected selection list"
        end
        local requested, count = {}, 0
        for key, item in pairs(value) do
            if type(key) ~= "number" or key < 1 or key % 1 ~= 0 or type(item) ~= "string" then
                return nil, false, "Expected dense string list"
            end
            count += 1
            requested[item] = true
        end
        if count ~= #value then
            return nil, false, "Expected dense string list"
        end
        if count > 0 and #self.values == 0 then
            return nil, false, "WaitingForOptions"
        end
        local selected = {}
        local maximum = self.unlimited and #self.values or self.maxSelections
        for _, item in ipairs(self.values) do
            if requested[item] and #selected < maximum then
                table.insert(selected, item)
            end
        end
        return selected, true
    elseif kind == "Textbox" then
        if type(value) ~= "string" then
            return nil, false, "Expected string"
        end
        return self:normalize(value), true
    elseif kind == "ColorPicker" then
        local color = Presentation.decodeColor(value)
        return color, color ~= nil, color == nil and "Expected color payload" or nil
    end
    return nil, false, "Not persistent"
end
function Control:Serialize()
    local entry = { kind = self.kind, value = self:Get() }
    if self.kind == "ColorPicker" and self.value then
        entry.value = Presentation.colorData(self.value)
        if self.hasAlpha then
            entry.alpha = self.alpha
        end
    elseif self.kind == "Dropdown" and self.value == nil then
        entry.empty = true -- JSON cannot preserve a nil selection without a marker.
    end
    return entry
end
function Control:Deserialize(entry)
    if type(entry) ~= "table" or (entry.kind ~= nil and entry.kind ~= self.kind) then
        return nil, false, "Control type changed"
    end
    if entry.value == nil and not (self.kind == "Dropdown" and entry.empty == true) then
        return nil, false, "Missing value"
    end
    if self.kind == "Toggle" and self.state.Locked and entry.value == true then
        return nil, false, "Premium locked"
    end
    local value, valid, reason = self:Normalize(entry.value)
    if not valid then
        return nil, false, reason
    end
    local result = { value = U.copy(value) }
    if self.kind == "ColorPicker" then
        local alpha = entry.alpha
        if alpha == nil and type(entry.value) == "table" then
            alpha = entry.value.a
        end
        if alpha ~= nil and (type(alpha) ~= "number" or U.finite(alpha, nil) == nil) then
            return nil, false, "Expected finite alpha"
        end
        result.alpha = self.hasAlpha and math.clamp(alpha == nil and self.alpha or alpha, 0, 1) or self.alpha
    end
    return result, true
end
function Control:SetValue(value, options)
    if self.destroyed then
        return self, false, "Destroyed control"
    end
    options = type(options) == "table" and options or { Silent = options == true }
    local normalized, valid, reason = self:Normalize(value)
    if not valid then
        return self, false, reason
    end
    local previous = self:Serialize()
    self.applyOptions = options
    -- Set is the same path used by input. Batch color + alpha before dispatching once.
    if self.kind == "ColorPicker" and options.Alpha ~= nil then
        self:SetAlpha(options.Alpha, true)
    end
    local ok, err = pcall(self.Set, self, normalized, true)
    self.applyOptions = nil
    if not ok then
        return self, false, tostring(err)
    end
    local changed = not U.equal(previous, self:Serialize())
    if changed and options.FireCallback ~= false and options.FireCallbacks ~= false and options.Silent ~= true then
        self:_emit()
    end
    return self, true
end
function Control:RefreshVisual(animate)
    if self.destroyed then
        return self
    end
    if self.flag then
        self.window.Flags[self.flag] = U.copy(self.value)
    end
    self.applyOptions = { Animate = animate == true }
    local ok, err = pcall(self._render, self)
    self.applyOptions = nil
    if not ok then
        error(err, 0)
    end
    return self
end
function Control:_ready()
    self.initialized = true
    self.defaultRevision = self.revision or 0
    if self.window.persistence then
        self.window.persistence:EndControl(self)
    end
    return self
end
function Control:SetVisible(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.state.Visible = value == true
    self.row.Visible = self.state.Visible
    if not self.state.Visible then
        self:Close()
        self.window.input:Cancel(self)
        for _, attached in ipairs(self.attachments) do
            attached:Close()
        end
        if self.box and self.box:IsFocused() then
            self.box:ReleaseFocus()
        end
        self.state.Pressed = false
        self.window.pressed[self] = nil
    end
    Dependency.changed(self)
    self.page.scroll:Update()
    self.window:_indexChanged()
    return self
end
function Control:SetDisabled(value)
    if self.destroyed then
        return self
    end
    if self.window.tooltip then
        self.window.tooltip:Cancel()
    end
    self.state.Disabled = value == true
    self.state.Pressed = false
    self.window.pressed[self] = nil
    if self.state.Disabled then
        self:Close()
        self.window.input:Cancel(self)
        if self.box and self.box:IsFocused() then
            self.box:ReleaseFocus()
        end
    end
    self:_render()
    for _, attached in ipairs(self.attachments) do
        if self.state.Disabled then
            attached:Close()
        end
        attached:_render()
    end
    return self
end
function Control:SetName(name)
    if self.destroyed then
        return self
    end
    self.name = tostring(name)
    Locale.refreshOwner(self)
    self.window:_indexChanged()
    self.row.Name = self.name
    if self.kind == "Label" or self.kind == "Section" then
        self:_commit(self.name, true)
    end
    if self.actionLabel and not self.config.Text then
        self.actionLabel.Text = self.displayName or self.name
    end
    if self.premiumBadge then
        self:_layout()
    end
    return self
end
function Control:SetDescription(text)
    if self.destroyed then
        return self
    end
    self.description = tostring(text or "")
    Locale.refreshOwner(self)
    if self.kind == "Paragraph" or self.kind == "Notice" then
        self:_commit(self.description, true)
    end
    self.window:_indexChanged()
    self:_layout()
    return self
end
function Control:Close()
    local a = self.window.overlay.active
    if a and a.owner == self then
        self.window.overlay:Close()
    end
    return self
end
function Control:Destroy()
    if self.destroyed then
        return
    end
    self.destroyed = true
    if self.settingsGroup then
        self.settingsGroup:Destroy()
    end
    local dependency = self.dependentGroup
    if dependency then
        U.remove(dependency.controls, self)
    end
    for i = #self.attachments, 1, -1 do
        self.attachments[i]:Destroy()
    end
    if self.inlineOwner then
        U.remove(self.inlineOwner.attachments, self)
    end
    local overlay = self.window.overlay
    if (overlay.active and overlay.active.owner == self) or (overlay.closing and overlay.closing.owner == self) then
        overlay:Close(true)
    end
    self.window.input:Cancel(self)
    self.window.pressed[self] = nil
    if self.box and self.box:IsFocused() then
        self.box:ReleaseFocus()
    end
    self.window.motion:Cancel(self.row)
    self.window.motion:Cancel(self.label)
    self.window.motion:Cancel(self.desc)
    U.remove(self.page.controls, self)
    U.remove(self.window.index, self)
    if self.flag and self.window.flagOwners[self.flag] == self then
        self.window.flagOwners[self.flag] = nil
        self.window.Flags[self.flag] = nil
    end
    if self.window.persistence then
        self.window.persistence:EndControl(self)
    end
    self.bag:Destroy()
    if dependency then
        dependency:Sync()
    end
    self.window:_indexChanged()
end

function Components.circle(parent, diameter, color)
    local f = U.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(diameter, diameter),
        BackgroundTransparency = 0,
        BackgroundColor3 = color,
        ZIndex = parent.ZIndex + 1,
    }, parent)
    U.corner(f, 100)
    return f
end
-- An owned settings branch keeps the real SubTab, Flag and callback owners unchanged.
function Dependency.available(control)
    local group = control.dependentGroup
    return not group or (not group.destroyed and group.shown and group:IsActive())
end
function Dependency.searchable(control)
    local group = control.dependentGroup
    while group do
        if group.destroyed or not group.visible or group.owner.destroyed or not group.owner.state.Visible then
            return false
        end
        group = group.owner.dependentGroup
    end
    return true
end
function Dependency.cancel(control)
    control:Close()
    local w = control.window
    w.input:Cancel(control)
    w.pressed[control] = nil
    control.state.Hovered, control.state.Pressed, control.state.Focused = false, false, false
    if control.box and control.box:IsFocused() then
        -- Visibility changes are not a user commit; retain the edit without dispatching it.
        control.editStart = nil
        control.box:ReleaseFocus()
    end
    for _, attached in ipairs(control.attachments) do
        Dependency.cancel(attached)
    end
end
function Dependency.changed(control)
    if control.settingsGroup then
        control.settingsGroup:Sync()
    end
    if control.dependentGroup then
        control.dependentGroup:Sync()
    end
end
function Dependency:Layout()
    if self.destroyed or self.owner.destroyed then
        return
    end
    if self.webhook then
        self.webhook:_layoutHeader()
        return
    end
    local c = self.owner
    c.label.Position = UDim2.fromOffset(T.Geometry.LabelInset + T.Geometry.DependentIndent, c.label.Position.Y.Offset)
    c.label.Size =
        UDim2.fromOffset(math.max(1, c.label.Size.X.Offset - T.Geometry.DependentIndent), c.label.Size.Y.Offset)
    c.desc.Position = UDim2.fromOffset(T.Geometry.LabelInset + T.Geometry.DependentIndent, 34)
    c.desc.Size = UDim2.new(1, -32 - T.Geometry.DependentIndent, 0, c.desc.Size.Y.Offset)
    if c.premiumBadge then
        local position = c.premiumBadge.Position
        c.premiumBadge.Position = UDim2.new(
            position.X.Scale,
            position.X.Offset + T.Geometry.DependentIndent,
            position.Y.Scale,
            position.Y.Offset
        )
    end
    self.chevronButton.Position = UDim2.fromOffset(0, c.label.Position.Y.Offset - 12)
end
function Dependency:IsActive()
    if self.destroyed or self.owner.destroyed then
        return false
    end
    local c = self.owner
    return c.value == true
        and not c.state.Disabled
        and not c.state.Locked
        and (not c.dependentGroup or c.dependentGroup:IsActive())
end
function Dependency:IsExpanded()
    return not self.destroyed and self.expanded
end
function Dependency:GetMode()
    return self.mode
end
function Dependency:GetControls()
    local snapshot = {}
    for _, control in ipairs(self.controls) do
        table.insert(snapshot, control.publicController or control)
    end
    return snapshot
end
function Dependency:_render(immediate)
    if self.destroyed then
        return
    end
    local w = self.owner.window
    Icons.color(self.chevron, self:IsActive() and w.theme.TextSecondary or w.theme.TextMuted)
    w.motion:To(self.chevron, immediate and 0 or T.Motion.Fast, { Rotation = self.shown and 0 or -90 })
end
function Dependency:Sync(immediate)
    if self.webhook then
        self.webhook:_sync(immediate)
        return
    end
    if self.destroyed or self.syncing then
        return
    end
    self.syncing = true
    if self.dynamic then
        self:_render(immediate)
    end
    local owner, w = self.owner, self.owner.window
    local active = self:IsActive()
    local ancestor = owner.dependentGroup
    local shown = self.visible
        and owner.state.Visible
        and not owner.destroyed
        and (not ancestor or ancestor.shown)
        and self.expanded
        and (self.mode == "Disable" or active)
    -- Reactivating the master reveals its settings, independently of old manual folding.
    if active and self.lastActive == false then
        self.expanded = true
        shown = self.visible and owner.state.Visible and (not ancestor or ancestor.shown)
    end
    local changed = self.shown ~= shown or self.lastActive ~= active
    self.shown, self.lastActive = shown, active
    if not shown or not active then
        if changed and w.tooltip then
            w.tooltip:Cancel()
        end
        for _, c in ipairs(self.controls) do
            Dependency.cancel(c)
        end
    end
    if changed then
        for _, c in ipairs(self.controls) do
            c:_render()
        end
    end
    local height = 0
    for _, c in ipairs(self.controls) do
        if not c.destroyed and not c.inlineOwner and c.state.Visible then
            if c.settingsGroup then
                c.settingsGroup:Sync(immediate)
            end
            height += c.sectionGroup and c.sectionGroup.envelopeHeight or c.row.Size.Y.Offset
            if c.settingsGroup then
                if not c.settingsGroup.embedded then
                    height += c.settingsGroup.targetHeight or 0
                end
            end
        end
    end
    self.body.Position = UDim2.fromOffset(self.dynamic and 0 or T.Geometry.DependentIndent * 2, 0)
    self.body.Size = UDim2.new(1, self.dynamic and 0 or -T.Geometry.DependentIndent * 2, 0, height)
    if self.dynamic and self.contentState ~= "Ready" then
        height = self.statusHeight or 0
    end
    self.targetHeight = shown and height or 0
    if self.hideCancel then
        self.bag:Remove(self.hideCancel, true)
        self.hideCancel = nil
    end
    if shown and height > 0 then
        self.row.Visible = true
    end
    local duration = immediate and 0 or T.Motion.Normal
    w.motion:To(self.row, duration, {
        Size = UDim2.new(1, 0, 0, self.targetHeight),
        GroupTransparency = shown
                and ((self.dynamic and not owner.state.Disabled or active) and 0 or T.Geometry.DependentDim)
            or 1,
    })
    if not shown or height == 0 then
        if immediate then
            self.row.Visible = false
        else
            self.hideCancel = self.bag:After(duration, function()
                self.hideCancel = nil
                if not self.shown or self.targetHeight == 0 then
                    self.row.Visible = false
                end
            end)
        end
    end
    self:_render(immediate)
    self.syncing = false
    owner.page.scroll:Update()
    if ancestor and not ancestor.syncing then
        ancestor:Sync(immediate)
    end
end
function Dependency:SetExpanded(value)
    if not self.destroyed then
        self.expanded = value == true
        self:Sync()
    end
    return self
end
function Dependency:SetMode(mode)
    assert(mode == "Reveal" or mode == "Disable", "Neron dependent Mode expects Reveal or Disable")
    if not self.destroyed then
        self.mode = mode
        self:Sync()
    end
    return self
end
function Dependency:SetVisible(value)
    if not self.destroyed then
        self.visible = value == true
        self:Sync()
    end
    return self
end
function Dependency:Destroy()
    if self.destroyed then
        return
    end
    self.destroyed = true
    for i = #self.controls, 1, -1 do
        self.controls[i]:Destroy()
    end
    local owner, w = self.owner, self.owner.window
    if owner.settingsGroup == self then
        owner.settingsGroup = nil
    end
    self.bag:Destroy()
    if not owner.destroyed then
        owner:_layout()
        owner:_render()
    end
    owner.page.scroll:Update()
    if owner.dependentGroup then
        owner.dependentGroup:Sync(true)
    end
end
function Dependency.target(control)
    local group = control.dependentGroup
    if not group then
        return control
    end
    local ancestorTarget = Dependency.target(group.owner)
    if ancestorTarget ~= group.owner or not group:IsActive() or not group.visible or not group.owner.state.Visible then
        return ancestorTarget
    end
    group.expanded = true
    group:Sync(true)
    return control
end
function Dependency.location(control, source)
    local page, tab = control.page, control.page.tab
    local parts = { not source and tab.displayName or tab.name }
    if not page.direct or tab.hasSubTabs then
        table.insert(parts, not source and page.displayName or page.name)
    end
    local ancestors, group = {}, control.dependentGroup
    while group do
        table.insert(ancestors, not source and group.owner.displayName or group.owner.name)
        group = group.owner.dependentGroup
    end
    for i = #ancestors, 1, -1 do
        table.insert(parts, ancestors[i])
    end
    return table.concat(parts, " / ")
end
function Control:GetSettings()
    return self.settingsGroup
end
function Control:AddSettings(config)
    assert(not self.destroyed and self.kind == "Toggle", "Neron AddSettings requires a live Toggle")
    assert(not self.settingsGroup, "Neron toggle already owns a settings group")
    config = config or {}
    assert(type(config) == "table", "Neron AddSettings expects a config table")
    local mode = config.Mode or "Reveal"
    assert(mode == "Reveal" or mode == "Disable", "Neron dependent Mode expects Reveal or Disable")
    return Dependency.create(self, config)
end
function Dependency.create(owner, config, dynamic)
    local w = owner.window
    local group = setmetatable({
        owner = owner,
        controls = {},
        bag = Maid.new(w.motion),
        mode = config.Mode or "Reveal",
        dynamic = dynamic == true,
        contentState = dynamic and "Idle" or nil,
        state = dynamic and { Hovered = false, Pressed = false } or nil,
        generation = 0,
        expanded = config.Expanded ~= false,
        visible = config.Visible ~= false,
        shown = false,
    }, { __index = dynamic and Async or Dependency })
    owner.settingsGroup = group
    local parent = owner.dependentGroup and owner.dependentGroup.body or owner.page.scroll.frame
    group.row = U.new("CanvasGroup", {
        Name = "DependentSettings",
        Size = UDim2.new(1, 0, 0, 0),
        LayoutOrder = owner.row.LayoutOrder + 1,
        Visible = false,
        ClipsDescendants = true,
        GroupTransparency = 1,
        ZIndex = owner.row.ZIndex,
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.ContentBackground,
    }, parent)
    group.bag:Add(group.row)
    U.bind(w, group.row, "BackgroundColor3", "ContentBackground")
    group.body = U.frame(group.row, {
        Position = UDim2.fromOffset(T.Geometry.DependentIndent * 2, 0),
        Size = UDim2.new(1, -T.Geometry.DependentIndent * 2, 0, 0),
        ZIndex = group.row.ZIndex,
    }, w)
    group.layout =
        U.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, group.body)
    if not dynamic then
        group.connector = U.frame(group.row, {
            Position = UDim2.fromOffset(T.Geometry.LabelInset + T.Geometry.DependentIndent, 0),
            Size = UDim2.new(0, 1, 1, -8),
            BackgroundTransparency = 0.5,
            ZIndex = group.row.ZIndex + 1,
        }, w, "AccentMuted")
        group.chevronButton = U.button(
            owner.row,
            { Name = "SettingsChevronHitbox", Size = UDim2.fromOffset(32, 44), ZIndex = owner.lane.ZIndex + 3 }
        )
        group.bag:Add(group.chevronButton)
        group.chevron = Icons.make(group.chevronButton, "chevron", 8, w.theme.TextMuted, w)
        group.chevron.Position = UDim2.fromOffset(12, 18)
    end
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[group.row] = group
    group.bag:Add(function()
        w.systemRenders[group.row] = nil
    end)
    if not dynamic then
        U.connect(group.bag, group.chevronButton.Activated, function()
            if owner:_usable() and group:IsActive() then
                group:SetExpanded(not group.expanded)
            end
        end)
    end
    U.connect(group.bag, group.row:GetPropertyChangedSignal("Size"), function()
        owner.page.scroll:Update()
    end)
    owner:_layout()
    group:Sync(true)
    return group
end
for _, name in ipairs({
    "AddToggle",
    "AddSlider",
    "AddNumericStepper",
    "AddDynamicSection",
    "AddWebhook",
    "AddActionWheel",
    "AddSpatialSelector",
    "AddRangeSlider",
    "AddDropdown",
    "AddMultiDropdown",
    "AddColorPicker",
    "AddTextbox",
    "AddButton",
    "AddLabel",
    "AddParagraph",
    "AddSeparator",
    "AddSection",
    "AddSectionHeader",
    "AddNotice",
}) do
    Dependency[name] = function(self, config)
        assert(not self.destroyed and not self.owner.destroyed, "Neron settings group is destroyed")
        if type(config) == "string" then
            config = { Name = config }
        end
        local options = table.clone(config or {})
        assert(options.InlineWith == nil, "Use Toggle:AddColorPicker for an inline swatch")
        options._DependentGroup = self
        local control = self.owner.page[name](self.owner.page, options)
        self:Sync(true)
        return control
    end
    Async[name] = Dependency[name]
    Sections[name] = function(self, config)
        assert(not self.destroyed, "Neron section is destroyed")
        return Dependency[name](self.sectionGroup, config)
    end
    Tab[name] = function(self, config)
        local page = self:_direct()
        return page[name](page, config)
    end
end

-- Dynamic sections retain their real controls; network presentation is never profile state.
Async.states = { Idle = true, Loading = true, Ready = true, Empty = true, Error = true }
function Async:IsActive()
    local c = self.owner
    return not self.destroyed
        and not c.destroyed
        and self.contentState == "Ready"
        and not c.state.Disabled
        and (not c.dependentGroup or c.dependentGroup:IsActive())
end
function Async:GetState()
    return self.contentState
end
function Async:IsLoading()
    return not self.destroyed and self.contentState == "Loading"
end
function Async:GetData()
    return U.copy(self.data)
end
function Async:GetError()
    return self.error
end
function Async:Layout()
    if self.caption then
        self.caption.Position = UDim2.fromScale(0, 0.5)
        self.caption.Size = UDim2.new(1, -12, 0, 18)
    end
end
function Async:_stop()
    self.generation += 1
    if self.requestCancel then
        self.bag:Remove(self.requestCancel, true)
        self.requestCancel = nil
    end
    if self.timeoutCancel then
        self.bag:Remove(self.timeoutCancel, true)
        self.timeoutCancel = nil
    end
end
function Async:SetState(state, message)
    assert(Async.states[state], "Neron dynamic state expects Idle, Loading, Ready, Empty or Error")
    if self.destroyed then
        return self
    end
    self:_stop()
    self.contentState = state
    self.contentStateMessage = type(message) == "string" and message:sub(1, 240) or nil
    self.error = state == "Error" and self.contentStateMessage or nil
    self:Sync()
    return self
end
function Async:SetLoading(message)
    return self:SetState("Loading", message)
end
function Async:SetReady(data)
    if not self.destroyed then
        self.data = U.copy(data)
    end
    return self:SetState("Ready")
end
function Async:SetEmpty(message)
    return self:SetState("Empty", message)
end
function Async:SetError(message)
    return self:SetState("Error", message)
end
function Async:Cancel()
    return self:SetState("Idle")
end
function Async:Retry()
    return self:Load()
end
function Async:Load()
    if self.destroyed then
        return false, "Destroyed"
    end
    if type(self.config.Loader) ~= "function" then
        return false, "NoLoader"
    end
    self:_stop()
    self.contentState = "Loading"
    self.contentStateMessage = nil
    self.error = nil
    self:Sync()
    local generation = self.generation
    local section = self
    local request = {}
    function request:IsCurrent()
        return not section.destroyed
            and not section.owner.destroyed
            and not section.owner.window.destroyed
            and section.generation == generation
            and section.contentState == "Loading"
    end
    function request:SetMessage(message)
        if self:IsCurrent() then
            section.contentStateMessage = tostring(message):sub(1, 240)
            section:Sync()
        end
    end
    if self.timeout > 0 then
        self.timeoutCancel = self.bag:After(self.timeout, function()
            if request:IsCurrent() then
                section:SetError(section.owner.window:Translate("DynamicTimeout"))
            end
        end)
    end
    self.requestCancel = self.bag:Spawn(function()
        local ok, data = xpcall(function()
            return section.config.Loader(request)
        end, debug.traceback)
        if not request:IsCurrent() then
            return
        end
        if not ok then
            U.warn("Dynamic loader", data)
            section:SetError()
            section.error = tostring(data)
            return
        end
        if type(section.config.OnLoaded) == "function" then
            local rendered, err = xpcall(function()
                section.config.OnLoaded(data, section, request)
            end, debug.traceback)
            if not request:IsCurrent() then
                return
            end
            if not rendered then
                U.warn("Dynamic OnLoaded", err)
                section:SetError()
                section.error = tostring(err)
                return
            end
        end
        section.data = U.copy(data)
        if data == nil or (type(data) == "table" and next(data) == nil) then
            section:SetEmpty()
        else
            section:SetReady(data)
        end
    end)
    return true
end
function Async:_render(immediate)
    if not self.statusHost or self.destroyed then
        return
    end
    local w = self.owner.window
    local state = self.contentState
    local loading = state == "Loading"
    local ready = state == "Ready"
    local key = "Dynamic" .. state
    self.caption.Text = loading and self.contentStateMessage or w:Translate(key)
    self.caption.TextColor3 = state == "Error" and w.theme.Warning or (loading and w.theme.Accent or w.theme.TextMuted)
    self.dot.BackgroundColor3 = state == "Error" and w.theme.Warning
        or (ready and w.theme.Success or w.theme.AccentMuted)
    self.statusHost.Visible = not ready
    self.body.Visible = ready
    self.skeleton.Visible = loading
    self.notice.Visible = not loading and not ready
    self.title.Text = w:Translate(key)
    self.message.Text = self.contentStateMessage or w:Translate(key .. "Body")
    self.message.TextColor3 = w.theme.TextMuted
    self.title.TextColor3 = w.theme.TextSecondary
    self.actionLabel.Text = w:Translate(state == "Idle" and "DynamicLoad" or "DynamicRetry")
    self.actionLabel.TextColor3 = w.theme.TextSecondary
    self.action.Visible = not loading and not ready and type(self.config.Loader) == "function"
    w.motion:To(self.actionSurface, T.Motion.Micro, {
        BackgroundColor3 = self.state.Pressed and w.theme.RowPressed
            or (self.state.Hovered and w.theme.RowHover or w.theme.InputBackground),
        BackgroundTransparency = self.state.Pressed and 0.1 or (self.state.Hovered and 0.2 or 0.35),
    })
    Icons.color(self.emptyIcon, w.theme.TextMuted)
    Icons.color(self.errorIcon, w.theme.Warning)
    self.emptyIcon.Visible = state ~= "Error"
    self.errorIcon.Visible = state == "Error"
    local width = math.max(140, self.owner.row.AbsoluteSize.X / w.scale)
    local narrow = width < 400
    local textWidth = math.max(64, width - 64 - (not narrow and self.action.Visible and 104 or 0))
    local bounds =
        S.Text:GetTextSize(self.message.Text, T.Type.Description, Enum.Font.Gotham, Vector2.new(textWidth, 1000))
    local textHeight = math.min(80, bounds.Y)
    self.message.Size = UDim2.fromOffset(textWidth, textHeight)
    self.title.Size = UDim2.fromOffset(textWidth, 20)
    self.statusHeight = loading and self.loadingRows * T.Geometry.Row
        or math.max(T.Dynamic.MinimumHeight, textHeight + 52 + (narrow and self.action.Visible and 36 or 0))
    self.statusHost.Size = UDim2.new(1, 0, 0, self.statusHeight)
    self.action.Position = narrow and UDim2.new(1, -16, 1, -10) or UDim2.new(1, -16, 0.5, 22)
    if self.lastPaintState ~= state then
        self.lastPaintState = state
        w.motion:Cancel(self.statusHost, "GroupTransparency")
        self.statusHost.GroupTransparency = 1
        w.motion:To(self.statusHost, immediate and 0 or T.Motion.Fast, { GroupTransparency = 0 })
    end
end
function Async:Destroy()
    if self.destroyed then
        return
    end
    if not self.owner.destroyed then
        self.owner:Destroy()
        return
    end
    self:_stop()
    self.owner.window.pressed[self] = nil
    Dependency.Destroy(self)
end
function SubTab:AddDynamicSection(config)
    config = config or {}
    assert(type(config) == "table", "Neron DynamicSection expects a config table")
    assert(config.Flag == nil, "DynamicSection presentation is not a Flag; flag its child controls")
    assert(config.Loader == nil or type(config.Loader) == "function", "DynamicSection Loader expects a function")
    assert(config.OnLoaded == nil or type(config.OnLoaded) == "function", "DynamicSection OnLoaded expects a function")
    local timeout = config.Timeout == nil and T.Dynamic.Timeout or config.Timeout
    assert(
        type(timeout) == "number" and U.finite(timeout, nil) and timeout >= 0,
        "DynamicSection Timeout expects a finite nonnegative number"
    )
    local owner = Components.row(self, config, "DynamicSection")
    owner.systemHeading = true
    local s = Dependency.create(owner, { Mode = "Disable" }, true)
    owner.publicController = s
    s.config = config
    s.timeout = timeout
    s.loadingRows = math.clamp(math.floor(U.finite(config.LoadingRows, T.Dynamic.Rows)), 1, 6)
    local w = owner.window
    s.caption = U.label(
        owner.lane,
        "",
        T.Type.Description,
        w.theme.TextMuted,
        { AnchorPoint = Vector2.new(0, 0.5), TextXAlignment = Enum.TextXAlignment.Right }
    )
    s.dot = Components.circle(owner.lane, 4, w.theme.AccentMuted)
    s.dot.Position = UDim2.new(1, -2, 0.5, 0)
    s.statusHost = U.new(
        "CanvasGroup",
        { Name = "DynamicState", Size = UDim2.new(1, 0, 0, 0), GroupTransparency = 0, ZIndex = s.row.ZIndex },
        s.row
    )
    s.skeleton = U.frame(s.statusHost, { Size = UDim2.fromScale(1, 1), ZIndex = s.row.ZIndex }, w)
    for i = 1, s.loadingRows do
        local row = U.frame(s.skeleton, {
            Position = UDim2.fromOffset(0, (i - 1) * T.Geometry.Row),
            Size = UDim2.new(1, 0, 0, T.Geometry.Row),
            ZIndex = s.row.ZIndex,
        }, w)
        local label = U.frame(row, {
            Position = UDim2.fromOffset(16, 20),
            Size = UDim2.new(0.24 + (i % 3) * 0.05, 0, 0, 7),
            BackgroundTransparency = 0.78,
        }, w, "TextMuted")
        U.corner(label, 2)
        local description = U.frame(row, {
            Position = UDim2.fromOffset(16, 35),
            Size = UDim2.new(0.18 + (i % 2) * 0.07, 0, 0, 5),
            BackgroundTransparency = 0.86,
        }, w, "TextMuted")
        U.corner(description, 2)
        local value = U.frame(row, {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -16, 0.5, 0),
            Size = UDim2.fromOffset(76, 18),
            BackgroundTransparency = 0.55,
        }, w, "InputBackground")
        U.corner(value, T.Radius.Input)
        U.frame(row, { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1) }, w, "Separator")
    end
    s.notice = U.frame(s.statusHost, { Size = UDim2.fromScale(1, 1), ZIndex = s.row.ZIndex }, w)
    s.emptyIcon = Icons.make(s.notice, "folder", 14, w.theme.TextMuted, w)
    s.errorIcon = Icons.make(s.notice, "triangle-alert", 14, w.theme.Warning, w)
    s.emptyIcon.Position = UDim2.fromOffset(16, 18)
    s.errorIcon.Position = s.emptyIcon.Position
    s.title = U.label(
        s.notice,
        "",
        T.Type.ElementTitle,
        w.theme.TextSecondary,
        { Position = UDim2.fromOffset(44, 14), Size = UDim2.new(1, -64, 0, 20) }
    )
    s.message = U.label(s.notice, "", T.Type.Description, w.theme.TextMuted, {
        Position = UDim2.fromOffset(44, 36),
        Size = UDim2.new(1, -64, 0, 32),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextTruncate = Enum.TextTruncate.None,
    })
    s.action = U.button(
        s.notice,
        { Name = "Retry", AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(88, 44), ZIndex = s.row.ZIndex + 3 }
    )
    s.actionSurface = U.frame(s.action, {
        Position = UDim2.new(0, 0, 0.5, -13),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 0.35,
        ZIndex = s.action.ZIndex,
    }, w, "InputBackground")
    U.corner(s.actionSurface, T.Radius.Button)
    s.actionLabel =
        U.label(s.action, "", T.Type.Value, w.theme.TextSecondary, { TextXAlignment = Enum.TextXAlignment.Center })
    U.connect(s.bag, s.action.Activated, function()
        s.state.Pressed = false
        w.pressed[s] = nil
        if owner:_usable() and not s:IsLoading() then
            s:Retry()
        end
        s:_render()
    end)
    U.connect(s.bag, s.action.InputBegan, function(event)
        if U.primary(event) and owner:_usable() and not s:IsLoading() then
            s.state.Pressed = true
            w.pressed[s] = event
            s:_render()
        end
    end)
    U.connect(s.bag, s.action.MouseEnter, function()
        s.state.Hovered = true
        s:_render()
    end)
    U.connect(s.bag, s.action.MouseLeave, function()
        s.state.Hovered = false
        s:_render()
    end)
    owner:_layout()
    owner:_render()
    s:Sync(true)
    if config.AutoLoad ~= false and config.Loader then
        s:Load()
    end
    return s
end
function Async:SetVisible(value)
    if not self.destroyed then
        self.owner:SetVisible(value)
    end
    return self
end
for _, name in ipairs({ "SetName", "SetDescription", "SetTooltip", "SetDisabled" }) do
    Async[name] = function(self, value)
        if not self.destroyed then
            self.owner[name](self.owner, value)
        end
        return self
    end
end
for _, name in ipairs({ "Sync", "GetControls" }) do
    Async[name] = Dependency[name]
end

function SubTab:AddToggle(config)
    config = config or {}
    assert(
        config.OnBuyPremium == nil or type(config.OnBuyPremium) == "function",
        "Neron OnBuyPremium expects a function"
    )
    local self = Components.row(self, config, "Toggle")
    self.track = U.frame(self.lane, {
        Name = "SwitchTrack",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(T.Geometry.Toggle, T.Geometry.ToggleHeight),
        ZIndex = self.lane.ZIndex + 1,
    }, self.window, "ToggleTrackOff")
    U.corner(self.track, T.Geometry.ToggleHeight / 2)
    self.knob = Components.circle(self.track, T.Geometry.ToggleKnob, self.window.theme.ToggleKnobOff)
    self.knob.Name = "SwitchKnob"
    self.knob.Position = UDim2.new(0, T.Geometry.ToggleInset + T.Geometry.ToggleKnob / 2, 0.5, 0)
    self.hitbox = U.button(self.lane, {
        Name = "SwitchHitbox",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 8, 0.5, 0),
        Size = UDim2.fromOffset(44, 40),
        ZIndex = self.lane.ZIndex + 3,
    })
    function self:_premiumChrome()
        if self.premiumBadge then
            return
        end
        self.lockIcon = Icons.make(self.lane, "lock", 12, self.window.theme.TextMuted, self.window)
        self.lockIcon.AnchorPoint = Vector2.new(1, 0.5)
        self.lockIcon.Position = UDim2.new(1, -T.Geometry.Toggle - 10, 0.5, 0)
        self.premiumBadge = U.label(self.row, "PREMIUM", 9, self.window.theme.Accent, {
            Name = "PremiumBadge",
            Size = UDim2.fromOffset(T.Geometry.PremiumBadge, 18),
            TextXAlignment = Enum.TextXAlignment.Center,
            Font = Enum.Font.GothamMedium,
            ZIndex = self.lane.ZIndex,
        })
        U.corner(self.premiumBadge, T.Radius.Input)
        self.premiumEdge = U.stroke(self.premiumBadge, self.window.theme.Accent, 1)
        self.premiumEdge.Transparency = 0.45
    end
    function self:layoutVisual()
        if not self.premiumBadge then
            return
        end
        local available = self.label.Size.X.Offset
        local badge = T.Geometry.PremiumBadge
        local text = S.Text:GetTextSize(
            self.displayName or self.name,
            T.Type.ElementTitle,
            Enum.Font.GothamBold,
            Vector2.new(10000, 20)
        ).X
        local x = math.min(text + 10, math.max(0, available - badge))
        self.premiumBadge.Position = UDim2.fromOffset(T.Geometry.LabelInset + x, self.label.Position.Y.Offset + 1)
        if self.state.Locked then
            self.label.Size = UDim2.fromOffset(math.max(1, x - 10), 20)
        end
    end
    function self:renderVisual()
        local w, state = self.window, self.state
        local on = self.value == true
        local inactive = state.Disabled or state.Locked
        local track = state.Disabled and w.theme.InputBackground
            or (state.Locked and w.theme.DropdownBackground or (on and w.theme.ToggleTrackOn or w.theme.ToggleTrackOff))
        local knob = state.Disabled and w.theme.TextDisabled
            or (state.Locked and w.theme.TextSecondary or (on and w.theme.ToggleKnobOn or w.theme.ToggleKnobOff))
        if state.Locked then
            self:_premiumChrome()
        end
        if self.premiumBadge then
            self.premiumBadge.Visible = state.Locked
            self.lockIcon.Visible = state.Locked
            self.premiumBadge.TextColor3 = state.Disabled and w.theme.TextDisabled or w.theme.Accent
            self.premiumEdge.Color = w.theme.Accent
            Icons.color(
                self.lockIcon,
                state.Disabled and w.theme.TextDisabled or w.theme.Accent:Lerp(w.theme.TextSecondary, 0.4)
            )
        end
        if not inactive and state.Hovered then
            track = track:Lerp(w.theme.TextPrimary, 0.035)
        end
        if not inactive and state.Pressed then
            knob = knob:Lerp(track, 0.12)
        end
        local inset = T.Geometry.ToggleInset + T.Geometry.ToggleKnob / 2
        local duration = self.applyOptions and self.applyOptions.Animate == false and 0 or T.Motion.Fast
        w.motion:To(self.track, duration, { BackgroundColor3 = track })
        w.motion:To(self.knob, duration, {
            BackgroundColor3 = knob,
            Position = UDim2.new(0, on and T.Geometry.Toggle - inset or inset, 0.5, 0),
        })
    end
    function self:Set(value, silent)
        local normalized = self:Normalize(value == true)
        return self:_commit(normalized, silent)
    end
    function self:GetLocked()
        return self.state.Locked
    end
    function self:SetLocked(value, silent)
        if self.destroyed or self.state.Locked == (value == true) then
            return self
        end
        self.state.Locked = value == true
        self.config.Locked = self.state.Locked
        self:Close()
        self.window.input:Cancel(self)
        self.state.Pressed = false
        self.window.pressed[self] = nil
        if self.state.Locked then
            self:Set(false, silent)
        end
        for _, attached in ipairs(self.attachments) do
            attached:Close()
            attached:_render()
        end
        self:_layout()
        self:_render()
        return self
    end
    function self:OpenPremium()
        if self.state.Locked and self:_available() then
            local width = math.min(
                T.Geometry.PremiumWidth,
                math.max(180, self.window.stage.AbsoluteSize.X / self.window.scale - 16)
            )
            self.window.overlay:Open(self, self.row, width, T.Geometry.PremiumHeight, function(group, bag)
                Components.premium(self, group, bag)
            end, true)
        end
        return self
    end
    local function activate()
        if self:_available() then
            self.state.Pressed = false
            self.window.pressed[self] = nil
            if self.state.Locked then
                self:OpenPremium()
            else
                self:Set(not self.value)
            end
        end
    end
    U.connect(self.bag, self.row.Activated, activate)
    U.connect(self.bag, self.hitbox.Activated, activate)
    U.connect(self.bag, self.hitbox.InputBegan, function(event)
        if U.primary(event) and self:_available() then
            self.state.Pressed = true
            self.window.pressed[self] = event
            self:_render()
        end
    end)
    function self:AddColorPicker(pickerConfig)
        assert(
            not self.destroyed and (not self.ColorPicker or self.ColorPicker.destroyed),
            "Neron toggle has one owned color swatch"
        )
        local options = table.clone(pickerConfig or {})
        options.InlineWith = self
        local picker = self.page:AddColorPicker(options)
        self.ColorPicker = picker
        return picker
    end
    self:Set(config.Default == true, true)
    self:_layout()
    return self:_ready()
end
function Components.premium(control, group, bag)
    local w = control.window
    local function available()
        local active = w.overlay.active
        return not bag.dead
            and control.state.Locked
            and control.state.Open
            and control:_available()
            and active
            and active.owner == control
            and active.group == group
    end
    local icon = Icons.make(group, "lock", 18, w.theme.Accent, w)
    icon.Position = UDim2.fromOffset(14, 15)
    SettingsUI.text(w, group, "PremiumRequired", {
        Name = "PremiumHeading",
        Position = UDim2.fromOffset(42, 12),
        Size = UDim2.new(1, -56, 0, 24),
        Font = Enum.Font.GothamBold,
        TextSize = 14,
    }, "TextPrimary")
    local copy = U.label(
        group,
        string.format(w:Translate("UnlockPremiumFeature"), control.displayName or control.name),
        T.Type.Value,
        w.theme.SystemText,
        {
            Position = UDim2.fromOffset(14, 46),
            Size = UDim2.new(1, -28, 0, 54),
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
        }
    )
    U.bind(w, copy, "TextColor3", "SystemText")
    local buy = U.button(group, {
        Name = "BuyPremium",
        Position = UDim2.new(0, 14, 1, -54),
        Size = UDim2.new(1, -28, 0, 40),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.Accent,
        ZIndex = group.ZIndex + 2,
    })
    U.corner(buy, T.Radius.Button)
    SettingsUI.text(w, buy, "BuyPremium", {
        TextXAlignment = Enum.TextXAlignment.Center,
        Font = Enum.Font.GothamMedium,
    }, "ButtonText")
    local owner = { state = { Hovered = false, Pressed = false } }
    function owner:_render()
        if bag.dead then
            return
        end
        Icons.color(icon, w.theme.Accent)
        w.motion:To(buy, T.Motion.Micro, {
            BackgroundColor3 = self.state.Pressed and w.theme.AccentPressed
                or (self.state.Hovered and w.theme.AccentHover or w.theme.Accent),
        })
    end
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[buy] = owner
    bag:Add(function()
        w.systemRenders[buy] = nil
        w.pressed[owner] = nil
    end)
    U.connect(bag, buy.MouseEnter, function()
        owner.state.Hovered = true
        owner:_render()
    end)
    U.connect(bag, buy.MouseLeave, function()
        owner.state.Hovered, owner.state.Pressed = false, false
        owner:_render()
    end)
    U.connect(bag, buy.InputBegan, function(event)
        if U.primary(event) and available() then
            owner.state.Pressed = true
            w.pressed[owner] = event
            owner:_render()
        end
    end)
    U.connect(bag, buy.InputEnded, function(event)
        if U.primary(event) then
            owner.state.Pressed = false
            owner:_render()
        end
    end)
    U.connect(bag, buy.Activated, function()
        if not available() then
            return
        end
        owner.state.Pressed = false
        w.pressed[owner] = nil
        w.overlay:Close()
        Premium.copyPurchaseLink(w)
    end)
    owner:_render()
end
function Webhook:_layoutURL()
    self.urlControl.row.Size = UDim2.new(1, 0, 0, 94)
    self.urlControl.label.Position = UDim2.fromOffset(16, 8)
    self.urlControl.label.Size = UDim2.new(1, -32, 0, 20)
    self.urlControl.desc.Visible = false
    self.urlControl.lane.Size = UDim2.new(1, -32, 0, 30)
    self.urlControl.lane.Position = UDim2.new(1, -16, 0, 34)
    self.urlControl.box.Size = UDim2.new(1, 0, 1, 0)
    self.statusLabel.Position = UDim2.fromOffset(26, 70)
    self.statusDot.Position = UDim2.fromOffset(18, 79)
    self.urlMask.Size = UDim2.new(1, -66, 1, 0)
    self.eyeHit.Position = UDim2.new(1, -26, 0.5, 0)
    self.pasteHit.Position = UDim2.new(1, 2, 0.5, 0)
end
-- Incoming webhooks are explicit user-owned endpoints. Never infer delivery from URL syntax.
Webhook.buckets = {}
function Webhook.url(value)
    if type(value) ~= "string" or #value > 512 then
        return nil
    end
    value = value:match("^%s*(.-)%s*$")
    local host, id, token = value:match("^https://([%w%.%-]+)/api/webhooks/(%d+)/([%w_%-]+)$")
    if
        not host
        or (host ~= "discord.com" and host ~= "discordapp.com" and host ~= "canary.discord.com" and host ~= "ptb.discord.com")
        or #id < 5
        or #id > 22
        or #token < 16
        or #token > 200
    then
        return nil
    end
    return "https://discord.com/api/webhooks/" .. id .. "/" .. token, token
end
function Webhook.transport(config)
    if type(config.Request) == "function" then
        return config.Request
    end
    for _, name in ipairs({ "request", "http_request" }) do
        local fn = Storage.resolve(name)
        if fn then
            return fn
        end
    end
    local envs = { _G }
    if type(getgenv) == "function" then
        local ok, e = pcall(getgenv)
        if ok and type(e) == "table" then
            table.insert(envs, 1, e)
        end
    end
    for _, env in ipairs(envs) do
        for _, key in ipairs({ "syn", "http", "fluxus" }) do
            local t = rawget(env, key)
            if type(t) == "table" and type(t.request) == "function" then
                return t.request
            end
        end
    end
end
function Webhook.text(value, limit)
    value = tostring(value or "")
    local ok, offset = pcall(utf8.offset, value, limit + 1)
    if ok and offset then
        return value:sub(1, offset - 1)
    end
    return ok and value or value:sub(1, limit)
end
function Webhook:Redact(value)
    local text = tostring(value or "")
    local url = self.urlControl and self.urlControl:Get() or ""
    local function replace(needle)
        if needle ~= "" then
            local escaped = needle:gsub("([^%w])", "%%%1")
            text = text:gsub(escaped, function()
                return "[REDACTED]"
            end)
        end
    end
    replace(url)
    local _, token = Webhook.url(url)
    if token then
        replace(token)
    end
    for _, oldURL in ipairs(self.redactions or {}) do
        replace(oldURL)
        local _, oldToken = Webhook.url(oldURL)
        if oldToken then
            replace(oldToken)
        end
    end
    return text
end
function Webhook:Get()
    return {
        Enabled = self.master:Get(),
        URL = self.urlControl:Get(),
        Events = self.eventsControl:Get(),
        Mentions = self.mentionsControl:Get(),
        Interval = self.intervalControl:Get(),
        Title = self.titleControl:Get(),
        Message = self.messageControl:Get(),
    }
end
function Webhook:GetURL()
    return self.urlControl:Get()
end
function Webhook:ValidateURL(value)
    return Webhook.url(value or self:GetURL()) ~= nil
end
function Webhook:GetStatus()
    local normalized = Webhook.url(self:GetURL())
    local bucket = normalized and Webhook.buckets[normalized]
    return {
        State = self.status or "MissingURL",
        Detail = self.detail,
        StatusCode = self.lastCode,
        Cooldown = math.max(0, (bucket and bucket.untilTime or 0) - os.clock()),
        Busy = self.busy == true,
    }
end
function Webhook:_emit()
    if self.batch or self.emitting or self.destroyed or type(self.config.Callback) ~= "function" then
        return
    end
    self.emitting = true
    local ok, err = xpcall(function()
        self.config.Callback(self:Get())
    end, debug.traceback)
    self.emitting = false
    if not ok then
        U.warn("Webhook callback", self:Redact(err))
    end
end
function Webhook:_changed()
    self:_render()
    self:_emit()
end
function Webhook:Set(data, silent)
    if self.destroyed then
        return self, false, "Destroyed"
    end
    if type(data) ~= "table" then
        return self, false, "Expected configuration table"
    end
    local staged = {}
    local fields = {
        Enabled = self.master,
        URL = self.urlControl,
        Events = self.eventsControl,
        Mentions = self.mentionsControl,
        Interval = self.intervalControl,
        Title = self.titleControl,
        Message = self.messageControl,
    }
    for key, c in pairs(fields) do
        if data[key] ~= nil then
            local value, valid, reason = c:Normalize(data[key])
            if not valid then
                return self, false, reason
            end
            staged[key] = value
        end
    end
    local changed = false
    self.batch = true
    for key, value in pairs(staged) do
        local c = fields[key]
        changed = changed or not U.equal(c:Get(), value)
        c:Set(value, true)
    end
    self.batch = false
    self:_render()
    if changed and not silent then
        self:_emit()
    end
    return self, true
end
function Webhook:SetEnabled(value, silent)
    return self:Set({ Enabled = value }, silent)
end
function Webhook:SetURL(value, silent)
    return self:Set({ URL = value }, silent)
end
function Webhook:SetURLVisible(value)
    if not self.destroyed then
        self.revealURL = value == true
        self:_render()
    end
    return self
end
function Webhook:SetVisible(value)
    if not self.destroyed then
        self.master:SetVisible(value)
    end
    return self
end
function Webhook:SetDisabled(value)
    if not self.destroyed then
        self.master:SetDisabled(value)
    end
    return self
end
function Webhook:SetName(value)
    if not self.destroyed then
        self.master:SetName(value)
    end
    return self
end
function Webhook:SetDescription(value)
    if not self.destroyed then
        self.master:SetDescription(value)
    end
    return self
end
function Webhook:SetTooltip(value)
    if not self.destroyed then
        self.master:SetTooltip(value)
    end
    return self
end
function Webhook:SetLocked(value, silent)
    if not self.destroyed then
        self.master:SetLocked(value, silent)
        self:_render()
    end
    return self
end
function Webhook:GetLocked()
    return self.master:GetLocked()
end
function Webhook:GetSettings()
    return self.group
end
function Webhook:SetExpanded(value)
    if not self.destroyed then
        self.group:SetExpanded(value)
    end
    return self
end
function Webhook:IsExpanded()
    return self.group:IsExpanded()
end
function Webhook:Close()
    self.footer:Close()
    return self
end
function Webhook:BuildPayload(data)
    data = type(data) == "table" and data or {}
    local values = {
        status = tostring(data.Status or "Completed"),
        duration = tostring(data.Duration or "—"),
        game = tostring(self.window.persistence and self.window.persistence.gameName or game.PlaceId),
    }
    for k, v in pairs(type(data.Values) == "table" and data.Values or {}) do
        if type(k) == "string" and k ~= "url" and k ~= "token" and (type(v) == "string" or type(v) == "number") then
            values[k] = tostring(v)
        end
    end
    local function format(value, limit)
        local text = tostring(value):gsub("{([%w_]+)}", function(key)
            return values[key] or ("{" .. key .. "}")
        end)
        return Webhook.text(self:Redact(text), limit)
    end
    local title = format(data.Title or self.titleControl:Get(), 256)
    local description = format(data.Message or self.messageControl:Get(), 4096)
    if title == "" and description == "" then
        title = self.window:Translate("WebhookTestTitle")
    end
    local embed = {
        title = title,
        description = description,
        color = math.floor(self.window.theme.Accent.R * 255) * 65536
            + math.floor(self.window.theme.Accent.G * 255) * 256
            + math.floor(self.window.theme.Accent.B * 255),
    }
    local function length(text)
        local ok, n = pcall(utf8.len, text)
        return ok and n or #text
    end
    local total = length(title) + length(description)
    if type(data.Fields) == "table" then
        local fields = {}
        for _, f in ipairs(data.Fields) do
            if #fields >= 25 then
                break
            end
            if type(f) == "table" then
                local name = format(f.Name or f.name or "", 256)
                local value = format(f.Value or f.value or "", math.min(1024, math.max(0, 6000 - total - length(name))))
                if name ~= "" and value ~= "" and total + length(name) + length(value) <= 6000 then
                    table.insert(fields, { name = name, value = value, inline = f.Inline == true or f.inline == true })
                    total += length(name) + length(value)
                end
            end
        end
        if #fields > 0 then
            embed.fields = fields
        end
    end
    local mention = self.mentionsControl:Get()
    return {
        embeds = { embed },
        allowed_mentions = { parse = mention == "None" and {} or { "everyone" } },
        content = mention == "Here" and "@here" or (mention == "Everyone" and "@everyone" or nil),
    }
end
function Webhook:_cancel(state)
    self.generation += 1
    self.busy = false
    if self.sendCancel then
        self.bag:Remove(self.sendCancel, true)
        self.sendCancel = nil
    end
    if self.timeoutCancel then
        self.bag:Remove(self.timeoutCancel, true)
        self.timeoutCancel = nil
    end
    if self.bucket and self.bucket.owner == self then
        self.bucket.owner = nil
    end
    self.bucket = nil
    if state then
        self.status = state
    end
end
function Webhook:CancelSend()
    if not self.destroyed then
        self:_cancel("Cancelled")
        self:_render()
    end
    return self
end
function Webhook:_delivery(result, callback)
    local functions = { self.config.OnSent, callback }
    for i = 1, 2 do
        local fn = functions[i]
        if type(fn) == "function" then
            local ok, err = xpcall(function()
                fn(table.clone(result))
            end, debug.traceback)
            if not ok then
                U.warn("Webhook delivery callback", self:Redact(err))
            end
        end
    end
end
function Webhook:_scheduleCooldown()
    if self.cooldownCancel then
        self.bag:Remove(self.cooldownCancel, true)
        self.cooldownCancel = nil
    end
    local remaining = self:GetStatus().Cooldown
    if remaining > 0 then
        self.cooldownCancel = self.bag:After(math.min(remaining, 86400), function()
            self.cooldownCancel = nil
            if self:GetStatus().Cooldown > 0 then
                self:_scheduleCooldown()
                return
            end
            if self.status == "RateLimited" then
                self.status = "RetryReady"
            end
            self:_render()
        end)
    end
end
function Webhook:_send(data, callback, test)
    if self.destroyed then
        return false, "Destroyed"
    end
    if callback ~= nil and type(callback) ~= "function" then
        return false, "Invalid callback"
    end
    if self.master:GetLocked() then
        return false, "Locked"
    end
    if self.master.state.Disabled then
        return false, "Disabled"
    end
    if not test and not self.master:Get() then
        return false, "Disabled"
    end
    if self.master.dependentGroup and not self.master.dependentGroup:IsActive() then
        return false, "Ancestor disabled"
    end
    data = type(data) == "table" and data or {}
    if not test and not table.find(self.eventsControl:Get(), tostring(data.Event or "Results")) then
        return false, "Filtered"
    end
    local url = Webhook.url(self:GetURL())
    if not url then
        self.status = self:GetURL() == "" and "MissingURL" or "InvalidURL"
        self:_render()
        return false, self.status
    end
    if not self.request then
        self.status = "Unsupported"
        self:_render()
        return false, "Unsupported"
    end
    local bucket = Webhook.buckets[url]
    if self.busy or (bucket and bucket.owner) then
        return false, "Busy"
    end
    if bucket and bucket.untilTime > os.clock() then
        return false, "Cooldown"
    end
    local payload = self:BuildPayload(test and {
        Title = self.window:Translate("WebhookTestTitle"),
        Message = self.window:Translate("WebhookTestBody"),
    } or data)
    local body = Storage.encode(payload)
    if not body then
        return false, "Invalid payload"
    end
    if not bucket then
        for key, b in pairs(Webhook.buckets) do
            if not b.owner and b.untilTime <= os.clock() then
                Webhook.buckets[key] = nil
            end
        end
        local count = 0
        for _ in pairs(Webhook.buckets) do
            count += 1
        end
        if count >= 64 then
            return false, "Too many active destinations"
        end
        bucket = { untilTime = 0 }
        Webhook.buckets[url] = bucket
    end
    self:_cancel()
    self.bucket = bucket
    bucket.owner = self
    bucket.untilTime = os.clock() + self.intervalControl:Get()
    self.busy = true
    self.status = "Sending"
    self.detail = nil
    self.lastCode = nil
    self.sendURL = url
    self.sendTest = test
    local generation = self.generation
    self:_render()
    local function current()
        return not self.destroyed and self.generation == generation and self.busy
    end
    local function finish(success, state, code, detail, retry)
        if not current() then
            return
        end
        self:_cancel(state)
        self.lastCode = code
        self.detail = detail
        if retry then
            bucket.untilTime = math.max(bucket.untilTime, os.clock() + retry)
        end
        self:_render()
        self:_scheduleCooldown()
        self:_delivery({
            Success = success,
            State = state,
            StatusCode = code,
            Reason = detail,
            RetryAfter = retry,
            Test = test == true,
        }, callback)
    end
    self.timeoutCancel = self.bag:After(self.timeout, function()
        finish(false, "Timeout", nil, self.window:Translate("WebhookTimeout"))
    end)
    self.sendCancel = self.bag:Spawn(function()
        if not current() then
            return
        end
        local ok, response = pcall(self.request, {
            Url = url .. "?wait=true" .. (self.config.ThreadId and "&thread_id=" .. self.config.ThreadId or ""),
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = body,
        })
        if not current() then
            return
        end
        if not ok then
            finish(false, "Failed", nil, Webhook.text(self:Redact(response), 240))
            return
        end
        if type(response) ~= "table" then
            finish(false, "Failed", nil, "Invalid response")
            return
        end
        local code = U.finite(response.StatusCode or response.Status, nil)
        if not code or code % 1 ~= 0 then
            finish(false, "Failed", nil, "Invalid status code")
            return
        end
        if code >= 200 and code < 300 then
            finish(true, "Sent", code)
        elseif code == 429 then
            local decoded = Storage.decode(type(response.Body) == "string" and response.Body or "")
            local retry = decoded and U.finite(decoded.retry_after, nil)
            for key, value in pairs(type(response.Headers) == "table" and response.Headers or {}) do
                if type(key) == "string" and key:lower() == "retry-after" then
                    retry = retry or U.finite(value, nil)
                end
            end
            finish(false, "RateLimited", code, nil, math.max(1, retry or 15))
        else
            finish(
                false,
                code == 404 and "Unavailable" or (code == 401 or code == 403) and "Rejected" or "Failed",
                code
            )
        end
    end)
    return true
end
function Webhook:Send(data, callback)
    return self:_send(data, callback, false)
end
function Webhook:Test(callback)
    return self:_send({}, callback, true)
end
function Webhook:Destroy()
    if self.destroyed then
        return
    end
    self.destroyed = true
    self:_cancel()
    self.bag:Destroy()
    self.master.webhookOwner = nil
    if not self.master.destroyed then
        self.master:Destroy()
    end
end
function Webhook:_layoutHeader()
    local c, g = self.master, self.group
    if not g.chevronButton then
        return
    end
    local y = c.label.Position.Y.Offset
    c.label.Position = UDim2.fromOffset(44, y)
    c.label.Size = UDim2.fromOffset(math.max(32, c.label.Size.X.Offset - 28), 20)
    c.desc.Position = UDim2.fromOffset(44, 34)
    c.desc.Size = UDim2.new(1, -60, 0, c.desc.Size.Y.Offset)
    self.headerIcon.Position = UDim2.fromOffset(16, y + 2)
    c.track.Position = UDim2.new(1, -32, 0.5, 0)
    c.hitbox.Position = UDim2.new(1, -24, 0.5, 0)
    if c.lockIcon then
        c.lockIcon.Position = UDim2.new(1, -T.Geometry.Toggle - 42, 0.5, 0)
    end
    g.chevronButton.AnchorPoint = Vector2.new(1, 0)
    g.chevronButton.Position = UDim2.new(1, 0, 0, y - 12)
    if c.premiumBadge then
        c.premiumBadge.Position = UDim2.fromOffset(
            44
                + math.min(
                    U.width(c.displayName or c.name, T.Type.ElementTitle) + 10,
                    math.max(0, c.label.Size.X.Offset - T.Geometry.PremiumBadge)
                ),
            y + 1
        )
    end
end
function Webhook:_sync(immediate)
    if self.layoutBusy or not self.initialized or self.destroyed then
        return
    end
    self.layoutBusy = true
    local g, w = self.group, self.window
    local active = g:IsActive()
    local ancestor = self.master.dependentGroup
    local shown = g.visible and self.master.state.Visible and active and (not ancestor or ancestor.shown) and g.expanded
    if active and g.lastActive == false then
        g.expanded = true
        shown = g.visible and self.master.state.Visible and (not ancestor or ancestor.shown)
    end
    g.lastActive, g.shown = active, shown
    if not shown then
        if w.tooltip then
            w.tooltip:Cancel()
        end
        for _, c in ipairs(g.controls) do
            Dependency.cancel(c)
        end
    end
    local width = math.max(220, self.master.row.AbsoluteSize.X / w.scale)
    g.body.Position = UDim2.fromOffset(0, 0)
    g.body.Size = UDim2.new(1, 0, 0, 1)
    local columns = width >= 600 and not w.compact
    local left = columns and math.floor(width * 0.64) - 12 or width
    local y = 0
    self:_layoutURL()
    y = 94
    for _, c in ipairs({ self.eventsControl, self.mentionsControl, self.intervalControl }) do
        c.columnInline = columns
        c.layoutWidth = left
        c:_layout()
        c.row.Position = UDim2.fromOffset(0, y)
        y += c.row.Size.Y.Offset
    end
    local settingsHeight = y - 94
    local previewWidth = columns and width - left - 24 or width - 32
    self.preview.Size = UDim2.fromOffset(previewWidth, 210)
    self.preview.Position = UDim2.fromOffset(columns and left + 16 or 16, columns and 94 or y + 8)
    self.preview.Visible = true
    y = 94 + (columns and math.max(settingsHeight, 210) or settingsHeight + 226)
    self.footer.row.Position = UDim2.fromOffset(0, y)
    self.footer.row.Size = UDim2.new(1, 0, 0, w.compact and 90 or 64)
    self.footer.label.Visible = false
    self.footer.desc.Visible = false
    self.testHit.Position = UDim2.fromOffset(16, 10)
    self.editHit.Position = UDim2.fromOffset(142, 10)
    self.privacy.Position = w.compact and UDim2.fromOffset(16, 56) or UDim2.new(0, 286, 0, 22)
    self.privacy.Size = w.compact and UDim2.new(1, -32, 0, 20) or UDim2.new(1, -302, 0, 20)
    local height = y + self.footer.row.Size.Y.Offset
    g.body.Size = UDim2.new(1, 0, 0, height)
    g.targetHeight = shown and height or 0
    if g.hideCancel then
        g.bag:Remove(g.hideCancel, true)
        g.hideCancel = nil
    end
    if shown then
        g.row.Visible = true
    end
    w.motion:To(
        g.row,
        immediate and 0 or T.Motion.Normal,
        { Size = UDim2.new(1, 0, 0, g.targetHeight), GroupTransparency = shown and 0 or 1 }
    )
    if not shown then
        if immediate then
            g.row.Visible = false
        else
            g.hideCancel = g.bag:After(T.Motion.Normal, function()
                g.hideCancel = nil
                if not g.shown then
                    g.row.Visible = false
                end
            end)
        end
    end
    Icons.color(g.chevron, active and w.theme.TextSecondary or w.theme.TextMuted)
    w.motion:To(g.chevron, immediate and 0 or T.Motion.Fast, { Rotation = shown and 180 or 0 })
    self.layoutBusy = false
    self.master.page.scroll:Update()
    self:_render()
    if ancestor then
        ancestor:Sync(immediate)
    end
end
function Webhook:_render()
    if self.rendering or not self.initialized or self.destroyed then
        return
    end
    self.rendering = true
    local w = self.window
    local url = Webhook.url(self:GetURL())
    if
        self.busy
        and (
            url ~= self.sendURL
            or self.master:GetLocked()
            or self.master.state.Disabled
            or (self.master.dependentGroup and not self.master.dependentGroup:IsActive())
            or (not self.sendTest and not self.master:Get())
        )
    then
        self:_cancel("Cancelled")
    end
    if self.observedURL ~= self:GetURL() then
        self.redactions = self.redactions or {}
        if self.observedURL and self.observedURL ~= "" then
            table.insert(self.redactions, self.observedURL)
            if #self.redactions > 8 then
                table.remove(self.redactions, 1)
            end
        end
        self.observedURL = self:GetURL()
        self.detail = nil
        self.lastCode = nil
        self.status = url and "NotTested" or (self:GetURL() == "" and "MissingURL" or "InvalidURL")
    end
    if not self.request then
        self.status = "Unsupported"
    end
    self.status = self.status or (url and "NotTested" or "MissingURL")
    self.statusLabel.Text = w:Translate("Webhook" .. self.status)
    self.statusLabel.TextColor3 = self.status == "Sent" and w.theme.Success
        or (
            (
                    self.status == "Failed"
                    or self.status == "RateLimited"
                    or self.status == "Rejected"
                    or self.status == "InvalidURL"
                )
                and w.theme.Warning
            or w.theme.TextMuted
        )
    self.statusDot.BackgroundColor3 = self.statusLabel.TextColor3
    local revealed = self.revealURL or self.urlControl.state.Focused
    self.urlControl.box.TextTransparency = revealed and 0 or 1
    self.urlMask.Visible = not revealed
    local _, id = self:GetURL():match("^(https://.-/api/webhooks/)(%d+)/")
    self.urlMask.Text = self:GetURL() == "" and w:Translate("WebhookURLPlaceholder")
        or ("https://discord.com/api/webhooks/" .. (id or "…") .. "/••••••••")
    self.urlMask.TextColor3 = w.theme.TextSecondary
    self.pasteHit.Visible = self.clipboard ~= nil
    Icons.color(self.eyeIcon, self.revealURL and w.theme.Accent or w.theme.TextMuted)
    local payload = self:BuildPayload({ Status = "Completed", Duration = "02:34" })
    self.previewTitle.Text = payload.embeds[1].title
    self.previewMessage.Text = payload.embeds[1].description
    self.previewTitle.TextColor3 = w.theme.TextPrimary
    self.previewMessage.TextColor3 = w.theme.TextMuted
    self.previewCaption.TextColor3 = w.theme.TextMuted
    self.previewFooter.TextColor3 = w.theme.TextMuted
    self.previewCaption.Text = w:Translate("WebhookPreview")
    self.previewFooter.Text = w:Translate("WebhookPreviewOnly")
    self.previewFields.Text = w:Translate("WebhookSampleFields")
    self.previewFields.TextColor3 = w.theme.TextMuted
    self.privacy.Text = w:Translate(self.config.PersistURL and "WebhookPlaintext" or "WebhookPrivate")
    self.privacy.TextColor3 = self.config.PersistURL and w.theme.Warning or w.theme.TextMuted
    self.testLabel.Text = w:Translate(self.busy and "WebhookSending" or "WebhookSendTest")
    self.editLabel.Text = w:Translate("WebhookEditMessage")
    local canTest = self.footer:_usable()
        and url ~= nil
        and self.request ~= nil
        and not self.busy
        and self:GetStatus().Cooldown <= 0
    self.testLabel.TextColor3 = canTest and w.theme.ButtonText or w.theme.TextDisabled
    w.motion:To(self.testSurface, T.Motion.Micro, {
        BackgroundColor3 = canTest
                and (self.footer.state.Pressed and self.activeAction == "Test" and w.theme.AccentPressed or self.hoveredAction == "Test" and w.theme.AccentHover or w.theme.Accent)
            or w.theme.InputBackground,
    })
    w.motion:To(self.editSurface, T.Motion.Micro, {
        BackgroundColor3 = w.theme.RowHover,
        BackgroundTransparency = self.footer.state.Pressed and self.activeAction == "Edit" and 0.15
            or self.hoveredAction == "Edit" and 0.5
            or 1,
    })
    self.editLabel.TextColor3 = self.footer:_usable() and w.theme.TextSecondary or w.theme.TextDisabled
    if not self.footer.state.Pressed then
        self.activeAction = nil
    end
    Icons.color(self.headerIcon, self.master:GetLocked() and w.theme.TextMuted or w.theme.Accent)
    self.rendering = false
end
function Webhook:OpenEditor()
    if self.destroyed or not self.footer:_usable() then
        return false, "Unavailable"
    end
    local w = self.window
    local width = math.min(390, math.max(220, w.stage.AbsoluteSize.X / w.scale - 24))
    w.overlay:Open(self.footer, self.editHit, width, 276, function(panel, bag)
        local editor = {}
        self.editor = editor
        bag:Add(function()
            if self.editor == editor then
                self.editor = nil
            end
        end)
        local function textBox(y, height, text)
            local box = U.new("TextBox", {
                Position = UDim2.fromOffset(14, y),
                Size = UDim2.new(1, -28, 0, height),
                Text = text,
                TextSize = T.Type.Value,
                Font = Enum.Font.Gotham,
                TextColor3 = w.theme.TextPrimary,
                ClearTextOnFocus = false,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextWrapped = true,
                MultiLine = height > 40,
                BackgroundTransparency = 0.25,
                BackgroundColor3 = w.theme.InputBackground,
                ZIndex = panel.ZIndex + 1,
            }, panel)
            U.corner(box, T.Radius.Input)
            U.bind(w, box, "TextColor3", "TextPrimary")
            U.bind(w, box, "BackgroundColor3", "InputBackground")
            U.new(
                "UIPadding",
                { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingTop = UDim.new(0, 8) },
                box
            )
            return box
        end
        U.label(
            panel,
            w:Translate("WebhookEditMessage"),
            T.Type.ElementTitle,
            w.theme.TextPrimary,
            { Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -28, 0, 20) }
        )
        editor.Title = textBox(42, 32, self.titleControl:Get())
        editor.Message = textBox(84, 104, self.messageControl:Get())
        U.label(
            panel,
            "{status}   {duration}   {game}",
            T.Type.Description,
            w.theme.TextMuted,
            { Position = UDim2.fromOffset(14, 198), Size = UDim2.new(1, -28, 0, 20) }
        )
        editor.Apply = U.button(panel, {
            Position = UDim2.new(0, 14, 1, -44),
            Size = UDim2.new(1, -28, 0, 30),
            BackgroundTransparency = 0,
            BackgroundColor3 = w.theme.Accent,
            ZIndex = panel.ZIndex + 2,
        })
        U.corner(editor.Apply, T.Radius.Button)
        U.bind(w, editor.Apply, "BackgroundColor3", "Accent")
        local applyLabel = U.label(
            editor.Apply,
            w:Translate("Apply"),
            T.Type.Value,
            w.theme.ButtonText,
            { TextXAlignment = Enum.TextXAlignment.Center }
        )
        U.bind(w, applyLabel, "TextColor3", "ButtonText")
        U.connect(bag, editor.Apply.Activated, function()
            local a = w.overlay.active
            if not bag.dead and a and a.owner == self.footer and a.group == panel and self.footer:_usable() then
                self:Set({
                    Title = Webhook.text(editor.Title.Text, 256),
                    Message = Webhook.text(editor.Message.Text, 4096),
                })
                w.overlay:Close()
            end
        end)
    end)
    return w.overlay.active ~= nil
end
function SubTab:AddWebhook(config)
    config = config or {}
    assert(type(config) == "table", "Neron Webhook expects config table")
    for _, key in ipairs({ "Request", "Callback", "OnSent" }) do
        assert(config[key] == nil or type(config[key]) == "function", "Webhook " .. key .. " expects function")
    end
    local prefix = config.Flag
    assert(
        prefix == nil or (type(prefix) == "string" and #prefix > 0 and #prefix < 220),
        "Webhook Flag expects a nonempty prefix"
    )
    local keys = { "Enabled", "Events", "Mentions", "Interval", "Title", "Message" }
    if config.PersistURL then
        table.insert(keys, "URL")
    end
    if prefix then
        for _, key in ipairs(keys) do
            assert(not self.window.flagOwners[prefix .. "." .. key], "Duplicate Webhook Flag")
        end
    end
    local defaults = type(config.Default) == "table" and config.Default or {}
    assert(config.PersistURL == nil or type(config.PersistURL) == "boolean", "Webhook PersistURL expects boolean")
    assert(
        config.Timeout == nil or (type(config.Timeout) == "number" and U.finite(config.Timeout, nil)),
        "Webhook Timeout expects finite number"
    )
    assert(defaults.Enabled == nil or type(defaults.Enabled) == "boolean", "Webhook Enabled expects boolean")
    for _, key in ipairs({ "URL", "Title", "Message" }) do
        assert(defaults[key] == nil or type(defaults[key]) == "string", "Webhook " .. key .. " expects string")
    end
    assert(config.URL == nil or type(config.URL) == "string", "Webhook URL expects string")
    assert(
        config.ThreadId == nil
            or (type(config.ThreadId) == "string" and config.ThreadId:match("^%d+$") and #config.ThreadId <= 22),
        "Webhook ThreadId expects a numeric string"
    )
    assert(
        defaults.Interval == nil or (type(defaults.Interval) == "number" and U.finite(defaults.Interval, nil)),
        "Webhook Interval expects finite number"
    )
    assert(
        defaults.Mentions == nil
            or defaults.Mentions == "None"
            or defaults.Mentions == "Here"
            or defaults.Mentions == "Everyone",
        "Webhook Mentions expects None, Here or Everyone"
    )
    for _, list in pairs({ config.Events or {}, defaults.Events or {} }) do
        assert(type(list) == "table", "Webhook events expect array")
        local count = 0
        for k, v in pairs(list) do
            assert(
                type(k) == "number" and k % 1 == 0 and k > 0 and type(v) == "string",
                "Webhook events expect dense string array"
            )
            count += 1
        end
        assert(count == #list, "Webhook events expect dense string array")
    end
    local timeout = U.finite(config.Timeout, 15)
    assert(timeout > 0, "Webhook Timeout must be positive")
    local c = setmetatable(
        { window = self.window, config = config, bag = Maid.new(self.window.motion), generation = 0, timeout = timeout },
        { __index = Webhook }
    )
    c.request = Webhook.transport(config)
    c.clipboard = Storage.resolve("getclipboard") or Storage.resolve("readclipboard")
    local function flag(key)
        return prefix and (prefix .. "." .. key) or nil
    end
    local function changed()
        if c.initialized then
            c:_changed()
        end
    end
    c.master = self:AddToggle({
        Name = config.Name or "Discord Webhook",
        Description = config.Description,
        Tooltip = config.Tooltip,
        Flag = flag("Enabled"),
        Default = defaults.Enabled == true,
        Locked = config.Locked,
        OnBuyPremium = config.OnBuyPremium,
        Visible = config.Visible,
        Disabled = config.Disabled,
        Callback = changed,
        _DependentGroup = config._DependentGroup,
    })
    c.master.publicController = c
    c.group = c.master:AddSettings({ Mode = "Reveal" })
    c.group.webhook = c
    c.group.layout:Destroy()
    c.group.connector:Destroy()
    c.headerIcon = Icons.make(c.master.row, "discord", 16, c.window.theme.Accent, c.window)
    local g = c.group
    local function cfg(key, name, extra)
        local t = extra or {}
        t.Name = c.window:Translate(name)
        t.LocaleKey = name
        if key ~= "URL" or config.PersistURL == true then
            t.Flag = flag(key)
        end
        t.Callback = changed
        return t
    end
    c.urlControl = g:AddTextbox(cfg("URL", "WebhookURL", {
        Default = defaults.URL or config.URL or "",
        MaxLength = 512,
        Live = true,
        Persistent = config.PersistURL == true,
    }))
    c.urlControl.edit.Visible = false
    c.urlMask = U.label(
        c.urlControl.box,
        "",
        T.Type.Value,
        c.window.theme.TextSecondary,
        { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, -66, 1, 0) }
    )
    c.eyeHit = U.button(
        c.urlControl.box,
        { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(28, 44), ZIndex = c.urlControl.box.ZIndex + 2 }
    )
    c.eyeIcon = Icons.make(c.eyeHit, "eye", 12, c.window.theme.TextMuted, c.window)
    c.eyeIcon.Position = UDim2.new(0.5, -6, 0.5, -6)
    c.pasteHit = U.button(
        c.urlControl.box,
        { AnchorPoint = Vector2.new(1, 0.5), Size = UDim2.fromOffset(28, 44), ZIndex = c.urlControl.box.ZIndex + 2 }
    )
    local paste = Icons.make(c.pasteHit, "clipboard-check", 12, c.window.theme.TextMuted, c.window)
    paste.Position = UDim2.new(0.5, -6, 0.5, -6)
    U.connect(c.urlControl.bag, c.eyeHit.Activated, function()
        if c.urlControl:_usable() then
            c:SetURLVisible(not c.revealURL)
        end
    end)
    U.connect(c.urlControl.bag, c.pasteHit.Activated, function()
        if c.urlControl:_usable() and c.clipboard then
            local ok, value = pcall(c.clipboard)
            if ok and type(value) == "string" then
                c:SetURL(value)
            end
        end
    end)
    c.statusLabel =
        U.label(c.urlControl.row, "", T.Type.Description, c.window.theme.TextMuted, { Size = UDim2.new(1, -42, 0, 20) })
    c.statusDot = Components.circle(c.urlControl.row, 4, c.window.theme.TextMuted)
    c.eventsControl = g:AddMultiDropdown(cfg("Events", "WebhookEvents", {
        Values = config.Events or { "Results", "Errors", "Started" },
        Default = defaults.Events or { "Results", "Errors" },
        DescriptionKey = "WebhookEventsBody",
        Description = c.window:Translate("WebhookEventsBody"),
    }))
    c.mentionsControl = g:AddDropdown(cfg("Mentions", "WebhookMentions", {
        Values = { "None", "Here", "Everyone" },
        Default = defaults.Mentions or "None",
        DescriptionKey = "WebhookMentionsBody",
        Description = c.window:Translate("WebhookMentionsBody"),
    }))
    c.intervalControl = g:AddNumericStepper(cfg("Interval", "WebhookInterval", {
        Min = 1,
        Max = 3600,
        Step = 1,
        Default = defaults.Interval or 15,
        Suffix = " s",
        DescriptionKey = "WebhookIntervalBody",
        Description = c.window:Translate("WebhookIntervalBody"),
    }))
    c.titleControl = g:AddTextbox(
        cfg(
            "Title",
            "WebhookMessageTitle",
            { Default = defaults.Title or "Task completed", MaxLength = 256, Visible = false }
        )
    )
    c.messageControl = g:AddTextbox(
        cfg(
            "Message",
            "WebhookMessageBody",
            { Default = defaults.Message or "Your task finished successfully.", MaxLength = 4096, Visible = false }
        )
    )
    c.footer =
        Components.row(self, { Name = "Webhook actions", Persistent = false, _DependentGroup = g }, "WebhookActions")
    local function button(x, width, primary)
        local hit = U.button(c.footer.row, {
            Position = UDim2.fromOffset(x, 10),
            Size = UDim2.fromOffset(width, 44),
            ZIndex = c.footer.lane.ZIndex + 2,
        })
        local surface = U.frame(hit, {
            Position = UDim2.new(0, 0, 0.5, -14),
            Size = UDim2.new(1, 0, 0, 28),
            BackgroundTransparency = primary and 0 or 1,
        }, c.window, primary and "Accent" or "InputBackground")
        U.corner(surface, T.Radius.Button)
        local label =
            U.label(hit, "", T.Type.Value, c.window.theme.TextPrimary, { TextXAlignment = Enum.TextXAlignment.Center })
        return hit, surface, label
    end
    c.testHit, c.testSurface, c.testLabel = button(16, 116, true)
    c.editHit, c.editSurface, c.editLabel = button(142, 130, false)
    c.privacy = U.label(c.footer.row, "", 10, c.window.theme.TextMuted)
    for _, pair in ipairs({ { c.testHit, "Test" }, { c.editHit, "Edit" } }) do
        U.connect(c.footer.bag, pair[1].MouseEnter, function()
            c.hoveredAction = pair[2]
            c:_render()
        end)
        U.connect(c.footer.bag, pair[1].MouseLeave, function()
            if c.hoveredAction == pair[2] then
                c.hoveredAction = nil
            end
            c:_render()
        end)
        U.connect(c.footer.bag, pair[1].InputBegan, function(event)
            if U.primary(event) and c.footer:_usable() then
                c.activeAction = pair[2]
                c.footer.state.Pressed = true
                c.window.pressed[c.footer] = event
                c:_render()
            end
        end)
    end
    U.connect(c.footer.bag, c.testHit.Activated, function()
        c.footer.state.Pressed = false
        c.window.pressed[c.footer] = nil
        if c.footer:_usable() then
            c:Test()
        end
        c:_render()
    end)
    U.connect(c.footer.bag, c.editHit.Activated, function()
        c.footer.state.Pressed = false
        c.window.pressed[c.footer] = nil
        c:OpenEditor()
        c:_render()
    end)
    c.preview = U.frame(
        g.body,
        { Name = "MessagePreview", Size = UDim2.fromOffset(200, 174), ZIndex = g.row.ZIndex + 2 },
        c.window
    )
    c.previewCaption = U.label(c.preview, "", 10, c.window.theme.TextMuted, { Size = UDim2.new(1, -8, 0, 20) })
    U.frame(c.preview, { Position = UDim2.fromOffset(0, 28), Size = UDim2.new(0, 2, 1, -28) }, c.window, "Accent")
    local author = U.label(
        c.preview,
        "Neron notifications",
        11,
        c.window.theme.TextSecondary,
        { Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 20) }
    )
    U.bind(c.window, author, "TextColor3", "TextSecondary")
    c.previewTitle = U.label(
        c.preview,
        "",
        T.Type.ElementTitle,
        c.window.theme.TextPrimary,
        { Position = UDim2.fromOffset(14, 58), Size = UDim2.new(1, -28, 0, 20) }
    )
    c.previewMessage = U.label(c.preview, "", T.Type.Description, c.window.theme.TextMuted, {
        Position = UDim2.fromOffset(14, 86),
        Size = UDim2.new(1, -28, 0, 44),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    c.previewFooter = U.label(
        c.preview,
        "",
        10,
        c.window.theme.TextMuted,
        { Position = UDim2.fromOffset(14, 184), Size = UDim2.new(1, -28, 0, 20) }
    )
    c.previewFields = U.label(c.preview, "", 10, c.window.theme.TextMuted, {
        Position = UDim2.fromOffset(14, 140),
        Size = UDim2.new(1, -28, 0, 34),
        TextWrapped = true,
    })
    for _, control in ipairs({
        c.master,
        c.urlControl,
        c.eventsControl,
        c.mentionsControl,
        c.intervalControl,
        c.titleControl,
        c.messageControl,
        c.footer,
    }) do
        control.webhookOwner = c
    end
    c.master.bag:Add(function()
        c:Destroy()
    end)
    c.urlControl.webhookLayout = function()
        c:_layoutURL()
    end
    c.initialized = true
    c.master:_layout()
    c:_sync(true)
    c:_render()
    return c
end

-- Cached native silhouettes. Geometry is built only when definitions change, never during pointer motion.
-- Feature-local essential glyphs; existing global icon catalog/overrides remain untouched.
function Visual.glyph(parent, name, size, color, w)
    if
        type(name) ~= "string"
        or not table.find({ "brand", "x", "close", "window", "hard-hat", "shirt", "footprints", "circle" }, name)
    then
        return Icons.make(parent, name, size, color, w)
    end
    local root = U.frame(parent, { Size = UDim2.fromOffset(size, size), ZIndex = parent.ZIndex + 1 }, w)
    root:SetAttribute("NeronIconName", name)
    local function line(a, b, c, d, width)
        return Icons.line(root, a, b, c, d, color, width or 1.4)
    end
    if name == "brand" then
        line(0.18, 0.15, 0.18, 0.85, 3)
        line(0.18, 0.2, 0.82, 0.8, 3)
        line(0.82, 0.15, 0.82, 0.85, 3)
    elseif name == "x" or name == "close" then
        line(0.23, 0.23, 0.77, 0.77)
        line(0.77, 0.23, 0.23, 0.77)
    elseif name == "window" then
        Icons.poly(root, { { 0.16, 0.2 }, { 0.84, 0.2 }, { 0.84, 0.8 }, { 0.16, 0.8 } }, color, 1.4, true)
        line(0.16, 0.38, 0.84, 0.38)
    elseif name == "hard-hat" then
        Icons.arc(root, 0.5, 0.6, 0.28, math.pi, math.pi * 2, color, 1.4, 12)
        line(0.13, 0.62, 0.87, 0.62)
        line(0.13, 0.62, 0.13, 0.75)
        line(0.13, 0.75, 0.87, 0.75)
        line(0.87, 0.75, 0.87, 0.62)
        line(0.46, 0.28, 0.46, 0.53)
        line(0.54, 0.28, 0.54, 0.53)
    elseif name == "shirt" then
        Icons.poly(root, {
            { 0.35, 0.2 },
            { 0.2, 0.25 },
            { 0.09, 0.43 },
            { 0.25, 0.54 },
            { 0.32, 0.44 },
            { 0.32, 0.83 },
            { 0.68, 0.83 },
            { 0.68, 0.44 },
            { 0.75, 0.54 },
            { 0.91, 0.43 },
            { 0.8, 0.25 },
            { 0.65, 0.2 },
        }, color, 1.4, true)
        Icons.arc(root, 0.5, 0.2, 0.15, 0, math.pi, color, 1.4, 8)
    elseif name == "footprints" then
        Icons.poly(root, {
            { 0.21, 0.2 },
            { 0.39, 0.23 },
            { 0.39, 0.6 },
            { 0.46, 0.73 },
            { 0.43, 0.82 },
            { 0.2, 0.82 },
            { 0.17, 0.67 },
        }, color, 1.4, true)
        Icons.poly(root, {
            { 0.62, 0.3 },
            { 0.79, 0.33 },
            { 0.79, 0.65 },
            { 0.87, 0.76 },
            { 0.84, 0.85 },
            { 0.62, 0.85 },
            { 0.58, 0.69 },
        }, color, 1.4, true)
    else
        Icons.ring(root, 0.5, 0.5, 0.35, color, 1.4)
    end
    return root
end

function Visual.dense(list, minimum, maximum, label)
    assert(type(list) == "table" and #list >= minimum and #list <= maximum, label)
    local count = 0
    for key in pairs(list) do
        assert(type(key) == "number" and key % 1 == 0 and key >= 1 and key <= #list, label)
        count += 1
    end
    assert(count == #list, label)
end
function Visual.copy(value)
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for k, v in pairs(value) do
        result[k] = Visual.copy(v)
    end
    return result
end
function Visual.call(name, fn, ...)
    if type(fn) ~= "function" then
        return true
    end
    local args = table.pack(...)
    local ok, err = xpcall(function()
        fn(table.unpack(args, 1, args.n))
    end, debug.traceback)
    if not ok then
        U.warn(name, err)
    end
    return ok, err
end
function Visual.line(parent, a, b, color, width)
    local delta = b - a
    return U.new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
        Size = UDim2.fromOffset(delta.Magnitude, width or 1),
        Rotation = math.deg(math.atan2(delta.Y, delta.X)),
        BackgroundTransparency = 0,
        BackgroundColor3 = color,
        ZIndex = parent.ZIndex + 1,
    }, parent)
end
function Visual.white(parent, props)
    props.BackgroundTransparency = 0
    props.BackgroundColor3 = Color3.new(1, 1, 1)
    local frame = U.new("Frame", props, parent)
    local owner = U.owners[frame]
    if owner and owner.bindings[frame] then
        owner.bindings[frame].BackgroundColor3 = nil
    end
    return frame
end
function Visual.polygon(parent, points, step)
    -- Even-odd scan conversion supports convex or concave user-defined regions.
    local minY, maxY = math.huge, -math.huge
    for _, p in ipairs(points) do
        minY = math.min(minY, p.Y)
        maxY = math.max(maxY, p.Y)
    end
    for y = minY, maxY - 0.01, step or 2 do
        local scan = math.min(maxY - 0.001, y + (step or 2) / 2)
        local intersections = {}
        for i, a in ipairs(points) do
            local b = points[i % #points + 1]
            if (a.Y <= scan and b.Y > scan) or (b.Y <= scan and a.Y > scan) then
                table.insert(intersections, a.X + (scan - a.Y) * (b.X - a.X) / (b.Y - a.Y))
            end
        end
        table.sort(intersections)
        for i = 1, #intersections - 1, 2 do
            Visual.white(parent, {
                Position = UDim2.fromOffset(intersections[i], y),
                Size = UDim2.fromOffset(intersections[i + 1] - intersections[i], math.min(step or 2, maxY - y)),
                BackgroundTransparency = 0,
                BackgroundColor3 = Color3.new(1, 1, 1),
                ZIndex = parent.ZIndex,
            })
        end
    end
end
function Visual.angle(delta)
    return (math.atan2(delta.Y, delta.X) + math.pi * 2) % (math.pi * 2)
end
function Visual.sector(parent, index, count, diameter)
    Visual.sectorCache = Visual.sectorCache or { entries = {}, order = {} }
    local cache = Visual.sectorCache
    local key = tostring(diameter) .. ":" .. count .. ":" .. index
    local function draw(cells)
        for _, cell in ipairs(cells) do
            Visual.white(parent, {
                Position = UDim2.fromOffset(cell[1], cell[2]),
                Size = UDim2.fromOffset(cell[3], cell[4]),
                ZIndex = parent.ZIndex,
            })
        end
    end
    if cache.entries[key] then
        draw(cache.entries[key])
        return
    end
    local cells = {}
    local r = diameter / 2 - 3
    local inner = r * T.Radial.InnerRatio
    local start = -math.pi / 2 + (index - 2) * math.pi * 2 / count + T.Radial.GapAngle
    local finish = -math.pi / 2 + (index - 1) * math.pi * 2 / count - T.Radial.GapAngle
    local function within(x, y)
        local angle = (Visual.angle(Vector2.new(x, y)) - start) % (math.pi * 2)
        return angle <= finish - start
    end
    -- Exact circle intersections and radial boundaries, rather than overlapping rotated bars.
    for y = -r, r - 0.01, T.Radial.ScanStep do
        local sy = math.min(r - 0.001, y + T.Radial.ScanStep / 2)
        local outer = math.sqrt(math.max(0, r * r - sy * sy))
        local xs = { -outer, outer }
        if math.abs(sy) < inner then
            local inside = math.sqrt(inner * inner - sy * sy)
            table.insert(xs, -inside)
            table.insert(xs, inside)
        end
        for _, angle in ipairs({ start, finish }) do
            if math.abs(math.sin(angle)) > 0.000001 then
                local t = sy / math.sin(angle)
                local x = t * math.cos(angle)
                if t >= inner and t <= r and x > -outer and x < outer then
                    table.insert(xs, x)
                end
            end
        end
        table.sort(xs)
        for i = 1, #xs - 1 do
            local x = (xs[i] + xs[i + 1]) / 2
            if x * x + sy * sy >= inner * inner and within(x, sy) and xs[i + 1] - xs[i] > 0.01 then
                table.insert(
                    cells,
                    { diameter / 2 + xs[i], diameter / 2 + y, xs[i + 1] - xs[i], math.min(T.Radial.ScanStep, r - y) }
                )
            end
        end
    end
    cache.entries[key] = cells
    table.insert(cache.order, key)
    if #cache.order > 48 then
        cache.entries[table.remove(cache.order, 1)] = nil
    end
    draw(cells)
end
function Radial.actions(input)
    assert(type(input) == "table" and #input >= 1 and #input <= T.Radial.Maximum, "ActionWheel expects 1–8 actions")
    local result, seen = {}, {}
    local count = 0
    for k in pairs(input) do
        assert(type(k) == "number" and k % 1 == 0 and k >= 1 and k <= #input, "Actions expect dense array")
        count += 1
    end
    assert(count == #input, "Actions expect dense array")
    for _, a in ipairs(input) do
        assert(
            type(a) == "table" and type(a.Id) == "string" and #a.Id > 0 and #a.Id <= 64 and not seen[a.Id],
            "Action Id must be unique string"
        )
        assert(a.Callback == nil or type(a.Callback) == "function", "Action Callback expects function")
        assert(a.Name == nil or type(a.Name) == "string", "Action Name expects string")
        seen[a.Id] = true
        table.insert(result, {
            Id = a.Id,
            Name = a.Name or a.Id,
            Icon = a.Icon or "circle",
            Disabled = a.Disabled == true,
            Callback = a.Callback,
            LocaleKey = a.LocaleKey,
        })
    end
    return result
end
function Radial:_present()
    local w = self.window
    if self.destroyed or not self.state.Visible or w.destroyed or not w.visible or w.settingsOpen or w.searchOpen then
        return false
    end
    local c = self.control
    return not c
        or not c.destroyed
            and c.state.Visible
            and Dependency.available(c)
            and c.page.visible
            and c.page.tab.visible
            and not c.page.disabled
            and not c.page.tab.disabled
            and w.activeTab == c.page.tab
            and c.page.tab.activeSub == c.page
end
function Radial:_usable()
    local w = self.window
    return not self.destroyed
        and self.state.Visible
        and not self.state.Disabled
        and w.visible
        and not w.destroyed
        and not w.searchOpen
        and not w.settingsOpen
        and not w.confirmation
        and not w.transfer
        and (not self.control or self.control:_usable())
end
function Radial.refresh(w)
    if w.refreshingWheels then
        return
    end
    w.refreshingWheels = true
    local dock = {}
    for wheel in pairs(w.actionWheels or {}) do
        if not wheel.destroyed then
            wheel:_render()
            if wheel.floating and not wheel.manualTriggerPosition and wheel:_present() then
                table.insert(dock, wheel)
            end
        end
    end
    table.sort(dock, function(a, b)
        return a.order < b.order
    end)
    local pitch = 44 + T.Spacing.Small
    local columns = math.max(1, math.floor((w.stage.AbsoluteSize.X - 48) / pitch))
    for i, wheel in ipairs(dock) do
        wheel.trigger.Position =
            UDim2.new(1, -24 - ((i - 1) % columns) * pitch, 1, -24 - math.floor((i - 1) / columns) * pitch)
    end
    w.refreshingWheels = false
end
function Radial:_render()
    if self.destroyed then
        return
    end
    local w = self.window
    self.trigger.Visible = self.floating and self:_present()
    w.motion:To(self.trigger, T.Motion.Micro, {
        BackgroundColor3 = self.state.Disabled and w.theme.InputBackground
            or self.state.Pressed and w.theme.RowPressed
            or self.state.Open and w.theme.SurfaceSelected
            or self.hovered and w.theme.RowHover
            or w.theme.PopoverBackground,
    })
    Icons.color(
        self.triggerIcon,
        self.state.Disabled and w.theme.TextDisabled or self.state.Open and w.theme.Accent or w.theme.SystemText
    )
    if self.control then
        self.control.actionCount.Text = tostring(#self.actions) .. " · " .. w:Translate("RadialOpen")
        self.control.actionCount.TextColor3 = w.theme.TextSecondary
    end
    if self.state.Open and not self:_usable() then
        self:Close(true)
        return
    end
    local a = w.overlay.active
    if not a or a.radial ~= self then
        return
    end
    a.centerLabel.Text = w:Translate("RadialCancel")
    a.centerLabel.TextColor3 = w.theme.SystemText
    a.hint.Text = w:Translate("RadialHint")
    for i, visual in ipairs(a.sectors) do
        local action = self.actions[i]
        local selected = self.selection == i and not action.Disabled
        w.motion:To(visual.shape, T.Motion.Micro, {
            GroupColor3 = action.Disabled and w.theme.InputBackground
                or selected and w.theme.AccentMuted
                or w.theme.SurfaceSecondary,
            GroupTransparency = action.Disabled and 0.45 or 0,
        })
        visual.label.Text = action.LocaleKey and w:Translate(action.LocaleKey) or action.Name
        visual.label.TextColor3 = action.Disabled and w.theme.TextDisabled
            or selected and w.theme.TextPrimary
            or w.theme.SystemText
        Icons.color(
            visual.icon,
            action.Disabled and w.theme.TextDisabled or selected and w.theme.Accent or w.theme.SystemText
        )
        visual.arc.Visible = selected
        if selected then
            for _, line in ipairs(visual.arc:GetChildren()) do
                line.BackgroundColor3 = w.theme.Accent
            end
        end
    end
    a.pointer.Visible = self.selection ~= nil
    if self.selection then
        local angle = -math.pi / 2 + (self.selection - 1.5) * math.pi * 2 / #self.actions
        local radius = a.diameter * 0.235
        local center = Vector2.new(a.diameter / 2, a.diameter / 2)
        local unit = Vector2.new(math.cos(angle), math.sin(angle))
        local origin = center + unit * (a.diameter * T.Radial.InnerRatio / 2 - 10)
        local point = center + unit * radius
        local delta = point - origin
        a.pointer.Position = UDim2.fromOffset((origin.X + point.X) / 2, (origin.Y + point.Y) / 2)
        w.motion:To(a.pointer, T.Motion.Fast, {
            Rotation = w.motion:Target(a.pointer, "Rotation")
                + ((math.deg(angle) - w.motion:Target(a.pointer, "Rotation") + 180) % 360 - 180),
            Size = UDim2.fromOffset(delta.Magnitude, 1),
            BackgroundColor3 = w.theme.Accent,
        })
        a.dot.Position = UDim2.fromOffset(point.X, point.Y)
        a.dot.BackgroundColor3 = w.theme.Accent
    end
    a.dot.Visible = self.selection ~= nil
end
function Radial:HitTest(point)
    local a = self.window.overlay.active
    if not a or a.radial ~= self or typeof(point) ~= "Vector2" then
        return nil
    end
    local d = (point - a.wheel.AbsolutePosition) / (a.wheel.AbsoluteSize.X / a.diameter)
        - Vector2.new(a.diameter / 2, a.diameter / 2)
    local r = a.diameter / 2 - 3
    if d.Magnitude < r * T.Radial.InnerRatio or d.Magnitude > r then
        return nil
    end
    local angle = (Visual.angle(d) + math.pi / 2 + math.pi * 2 / #self.actions) % (math.pi * 2)
    local slice = math.pi * 2 / #self.actions
    local offset = angle % slice
    if offset < T.Radial.GapAngle or offset > slice - T.Radial.GapAngle then
        return nil
    end
    local index = math.min(#self.actions, math.floor(angle / slice) + 1)
    return not self.actions[index].Disabled and index or nil
end
function Radial:_move(point)
    local selected = self:HitTest(point)
    if selected ~= self.selection then
        self.selection = selected
        self:_render()
    end
end
function Radial:Execute(id)
    if not self:_usable() or self.executing then
        return false, "Unavailable"
    end
    local selected
    for _, a in ipairs(self.actions) do
        if a.Id == id then
            selected = table.clone(a)
            break
        end
    end
    if not selected or selected.Disabled then
        return false, "Unavailable action"
    end
    self:Close(true)
    self.executing = true
    Visual.call("ActionWheel " .. selected.Id, selected.Callback, selected.Id, self)
    if not self.destroyed then
        Visual.call("ActionWheel", self.config.Callback, selected.Id, self)
    end
    self.executing = false
    return true
end
function Radial:Open(point)
    if not self:_usable() then
        return false, "Unavailable"
    end
    local w = self.window
    w.overlay:Close(true)
    if w.tooltip then
        w.tooltip:Cancel()
    end
    local view = w.stage.AbsoluteSize
    local diameter = math.min(self.diameter, math.max(180, math.min(view.X, view.Y) / w.scale - 48))
    local bag = Maid.new(w.motion)
    local holder = U.frame(w.popoverLayer, {
        Name = "ActionWheelAnchor",
        Size = UDim2.fromOffset(diameter * w.scale, (diameter + 32) * w.scale),
        ZIndex = T.Z.Popover,
    }, w)
    bag:Add(holder)
    local group = U.new("CanvasGroup", {
        Name = "ActionWheel",
        Size = UDim2.fromOffset(diameter, diameter + 32),
        GroupTransparency = 1,
        Position = UDim2.fromOffset(0, 4),
        ZIndex = T.Z.Popover,
    }, holder)
    U.new("UIScale", { Scale = w.scale }, group)
    local wheel = U.button(group, { Size = UDim2.fromOffset(diameter, diameter), ZIndex = T.Z.Popover + 1 })
    local active = {
        owner = self.owner,
        anchor = self.trigger.Visible and self.trigger or self.control and self.control.row or self.trigger,
        holder = holder,
        group = group,
        bag = bag,
        width = diameter,
        height = diameter + 32,
        radial = self,
        diameter = diameter,
        wheel = wheel,
        sectors = {},
    }
    active.place = function()
        local p = typeof(point) == "Vector2" and point - w.stage.AbsolutePosition
            or active.anchor.AbsolutePosition - w.stage.AbsolutePosition + active.anchor.AbsoluteSize / 2
        holder.Position = UDim2.fromOffset(
            math.clamp(p.X - diameter * w.scale / 2, 8, math.max(8, view.X - diameter * w.scale - 8)),
            math.clamp(p.Y - diameter * w.scale / 2, 8, math.max(8, view.Y - (diameter + 32) * w.scale - 8))
        )
    end
    local base = Components.circle(wheel, diameter - 2, w.theme.PopoverBackground)
    base.Name = "WheelSurface"
    base.Position = UDim2.fromScale(0.5, 0.5)
    base:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
    U.bind(w, base, "BackgroundColor3", "PopoverBackground")
    w.overlay.active = active
    self.state.Open = true
    self.selection = nil
    for i, action in ipairs(self.actions) do
        local shape = U.new("CanvasGroup", {
            Size = UDim2.fromOffset(diameter, diameter),
            GroupColor3 = w.theme.SurfaceSecondary,
            ZIndex = wheel.ZIndex + 1,
        }, wheel)
        Visual.sector(shape, i, #self.actions, diameter)
        local angle = -math.pi / 2 + (i - 1.5) * math.pi * 2 / #self.actions
        local radius = diameter * 0.335
        local x = diameter / 2 + math.cos(angle) * radius
        local y = diameter / 2 + math.sin(angle) * radius
        local icon = Visual.glyph(wheel, action.Icon, 18, w.theme.TextSecondary, w)
        icon.Position = UDim2.fromOffset(x - 9, y - 17)
        icon.ZIndex = wheel.ZIndex + 3
        local label = U.label(wheel, action.Name, 11, w.theme.TextSecondary, {
            Position = UDim2.fromOffset(x - 43, y + 7),
            Size = UDim2.fromOffset(86, 20),
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = wheel.ZIndex + 4,
        })
        local arc = U.frame(wheel, { Size = UDim2.fromOffset(diameter, diameter), ZIndex = wheel.ZIndex + 2 }, w)
        local start = -math.pi / 2 + (i - 2) * math.pi * 2 / #self.actions + T.Radial.GapAngle
        local span = math.pi * 2 / #self.actions - T.Radial.GapAngle * 2
        for j = 0, 11 do
            local a = start + span * j / 12
            local b = start + span * (j + 1) / 12
            local r = diameter / 2 - 1
            Visual.line(
                arc,
                Vector2.new(diameter / 2 + math.cos(a) * r, diameter / 2 + math.sin(a) * r),
                Vector2.new(diameter / 2 + math.cos(b) * r, diameter / 2 + math.sin(b) * r),
                w.theme.Accent,
                2
            )
        end
        active.sectors[i] = { shape = shape, label = label, icon = icon, arc = arc }
    end
    for _, radius in ipairs({ 0.49, T.Radial.InnerRatio / 2 }) do
        local rim = Icons.ring(wheel, 0.5, 0.5, radius, w.theme.BorderStrong, 1)
        rim.ZIndex = wheel.ZIndex + 2
        rim:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
        local stroke = rim:FindFirstChildOfClass("UIStroke")
        stroke.Transparency = 0.55
        U.bind(w, stroke, "Color", "BorderStrong")
    end
    local center = Components.circle(wheel, diameter * T.Radial.InnerRatio - 6, w.theme.PopoverBackground)
    center.Position = UDim2.fromScale(0.5, 0.5)
    U.bind(w, center, "BackgroundColor3", "PopoverBackground")
    local brand = Visual.glyph(center, "brand", 20, w.theme.Accent, w)
    brand.Position = UDim2.new(0.5, -10, 0.5, -21)
    active.centerLabel = U.label(center, "", 10, w.theme.TextSecondary, {
        Position = UDim2.new(0, 0, 0.5, 4),
        Size = UDim2.new(1, 0, 0, 20),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    active.pointer = Visual.line(
        wheel,
        Vector2.new(diameter / 2, diameter / 2),
        Vector2.new(diameter / 2, diameter * 0.3),
        w.theme.Accent,
        1
    )
    active.pointer.ZIndex = wheel.ZIndex + 5
    active.dot = Components.circle(wheel, 4, w.theme.Accent)
    active.dot.ZIndex = wheel.ZIndex + 6
    active.hint = U.label(group, "", 10, w.theme.TextMuted, {
        Position = UDim2.fromOffset(0, diameter + 6),
        Size = UDim2.new(1, 0, 0, 22),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    bag:Add(function()
        self.selection = nil
        self.state.Open = false
    end)
    U.connect(bag, wheel.InputBegan, function(event)
        if w.overlay.active == active and U.primary(event) and self:_usable() then
            w.input:Start(self.owner, event, function(p)
                self:_move(p)
            end, function(released)
                local choice = self.selection and self.actions[self.selection] and self.actions[self.selection].Id
                self:Close()
                if released and choice then
                    self:Execute(choice)
                end
            end)
        end
    end)
    U.connect(bag, S.Input.InputChanged, function(event)
        if event.UserInputType == Enum.UserInputType.MouseMovement and not w.input.capture then
            self:_move(U.point(event))
        end
    end)
    active.place()
    w:_dimState(true, 0.48)
    self:_render()
    w.motion:To(group, T.Motion.Normal, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
    return true
end
function Radial:Close(immediate)
    self.generation += 1
    if self.holdCancel then
        self.bag:Remove(self.holdCancel, true)
        self.holdCancel = nil
    end
    local active = self.window.overlay.active
    if active and active.radial == self then
        self.window.overlay:Close(immediate)
    end
    self.window.input:Cancel(self.owner)
    self.state.Open = false
    self.state.Pressed = false
    self.window.pressed[self.owner] = nil
    self.selection = nil
    self:_render()
    return self
end
function Radial:_press(event)
    if not U.primary(event) or not self:_usable() or not self.window.input:CanStart(event) then
        return
    end
    if self.activation == "Click" then
        self.state.Pressed = true
        self.window.pressed[self.owner] = event
        self:_render()
        return
    end
    self:Close(true)
    self.state.Pressed = true
    self.window.pressed[self.owner] = event
    self:_render()
    local origin = U.point(event)
    local generation = self.generation
    local opened = false
    local moved = false
    self.window.input:Start(self.owner, event, function(p)
        if opened then
            if (p - origin).Magnitude > T.Radial.DragThreshold then
                moved = true
            end
            if moved then
                self:_move(p)
            end
        elseif (p - origin).Magnitude > T.Radial.DragThreshold then
            self:Close(true)
        end
    end, function(released)
        local selected = opened
            and moved
            and self.selection
            and self.actions[self.selection]
            and self.actions[self.selection].Id
        self:Close()
        if released and selected then
            self:Execute(selected)
        end
    end)
    self.holdCancel = self.bag:After(self.holdDelay, function()
        self.holdCancel = nil
        if
            generation == self.generation
            and self.window.input.capture
            and self.window.input.capture.owner == self.owner
        then
            opened = self:Open(origin) == true
        end
    end)
end
function Radial:GetActions()
    local actions = {}
    for _, a in ipairs(self.actions) do
        table.insert(
            actions,
            { Id = a.Id, Name = a.Name, Icon = a.Icon, Disabled = a.Disabled, LocaleKey = a.LocaleKey }
        )
    end
    return actions
end
function Radial:SetActions(actions)
    local nextActions = Radial.actions(actions)
    self:Close(true)
    self.actions = nextActions
    self:_render()
    return self
end
function Radial:SetActionEnabled(id, value)
    for _, a in ipairs(self.actions) do
        if a.Id == id then
            a.Disabled = value ~= true
            if self.selection and self.actions[self.selection] == a and a.Disabled then
                self.selection = nil
            end
            self:_render()
            return self, true
        end
    end
    return self, false, "Unknown action"
end
function Radial:SetActivation(value)
    assert(value == "Hold" or value == "Click", "ActionWheel Activation expects Hold or Click")
    self:Close(true)
    self.activation = value
    return self
end
function Radial:SetFloating(value)
    self.floating = value == true
    Radial.refresh(self.window)
    return self
end
function Radial:SetTriggerPosition(position)
    assert(typeof(position) == "UDim2", "ActionWheel position expects UDim2")
    self.manualTriggerPosition = true
    self.trigger.Position = position
    self:Close(true)
    return self
end
function Radial:SetVisible(value)
    self.state.Visible = value == true
    if self.control then
        self.control:SetVisible(value)
    end
    if not self.state.Visible then
        self:Close(true)
    end
    self:_render()
    return self
end
function Radial:SetDisabled(value)
    self.state.Disabled = value == true
    if self.control then
        self.control:SetDisabled(value)
    end
    if self.state.Disabled then
        self:Close(true)
    end
    self:_render()
    return self
end
function Radial:IsOpen()
    return self.state.Open == true
end
function Radial:GetSelection()
    return self.selection and self.actions[self.selection] and self.actions[self.selection].Id or nil
end
function Radial:SetName(value)
    if self.control then
        self.control:SetName(value)
    end
    return self
end
function Radial:SetDescription(value)
    if self.control then
        self.control:SetDescription(value)
    end
    return self
end
function Radial:SetTooltip(value)
    if self.control then
        self.control:SetTooltip(value)
    end
    return self
end
function Radial:Destroy()
    if self.destroyed then
        return
    end
    self:Close(true)
    self.destroyed = true
    self.bag:Destroy()
    if self.control and not self.control.destroyed then
        self.control:Destroy()
    end
end
function Radial.make(w, page, config)
    assert(not w.destroyed, "Neron window is destroyed")
    config = config or {}
    assert(type(config) == "table", "ActionWheel expects config")
    local actions = Radial.actions(config.Actions)
    assert(config.Callback == nil or type(config.Callback) == "function", "ActionWheel Callback expects function")
    assert(
        config.Activation == nil or config.Activation == "Hold" or config.Activation == "Click",
        "Invalid Activation"
    )
    assert(config.TriggerPosition == nil or typeof(config.TriggerPosition) == "UDim2", "Invalid TriggerPosition")
    assert(
        config.Diameter == nil or type(config.Diameter) == "number" and U.finite(config.Diameter, nil) ~= nil,
        "Diameter expects finite number"
    )
    assert(
        config.HoldDelay == nil or type(config.HoldDelay) == "number" and U.finite(config.HoldDelay, nil) ~= nil,
        "HoldDelay expects finite number"
    )
    local diameter = U.finite(config.Diameter, T.Radial.Diameter)
    assert(diameter >= 220 and diameter <= 420, "ActionWheel Diameter expects220..420")
    local delay = U.finite(config.HoldDelay, T.Radial.HoldDelay)
    assert(delay >= 0.08 and delay <= 1, "HoldDelay expects .08..1")
    local self = setmetatable({
        window = w,
        config = config,
        actions = actions,
        bag = Maid.new(w.motion),
        state = { Visible = config.Visible ~= false, Disabled = config.Disabled == true, Open = false },
        generation = 0,
        diameter = diameter,
        holdDelay = delay,
        activation = config.Activation or "Hold",
        floating = config.Floating ~= false,
    }, { __index = Radial })
    if page then
        local rowConfig = table.clone(config)
        rowConfig.Flag = nil
        rowConfig.Persistent = false
        self.control = Components.row(page, rowConfig, "ActionWheel")
        self.control.publicController = self
        self.owner = self.control
        self.state = self.control.state
        self.control.actionCount = U.label(
            self.control.lane,
            "",
            T.Type.Value,
            w.theme.TextSecondary,
            { TextXAlignment = Enum.TextXAlignment.Right }
        )
        self.control.renderVisual = function()
            self:_render()
        end
        self.control.Close = function()
            self:Close()
            return self.control
        end
        self.control.bag:Add(function()
            self:Destroy()
        end)
        U.connect(self.control.bag, self.control.row.InputBegan, function(event)
            self:_press(event)
        end)
        U.connect(self.control.bag, self.control.row.Activated, function()
            if self.activation == "Click" then
                self:Open()
            end
        end)
    else
        self.owner = self
        w.bag:Add(self)
    end
    self.trigger = U.button(w.stage, {
        Name = "ActionWheelTrigger",
        AnchorPoint = Vector2.new(1, 1),
        Position = config.TriggerPosition or UDim2.new(1, -24, 1, -24),
        Size = UDim2.fromOffset(44, 44),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        ZIndex = T.Z.Dim - 1,
    })
    self.bag:Add(self.trigger)
    U.corner(self.trigger, T.Radius.Window)
    local edge = U.stroke(self.trigger, w.theme.BorderStrong, 1)
    edge.Transparency = 0.45
    U.bind(w, edge, "Color", "BorderStrong")
    self.triggerIcon = Visual.glyph(self.trigger, config.TriggerIcon or "brand", 20, w.theme.TextSecondary, w)
    self.triggerIcon.Position = UDim2.fromOffset(12, 12)
    U.connect(self.bag, self.trigger.MouseEnter, function()
        self.hovered = true
        self:_render()
    end)
    U.connect(self.bag, self.trigger.MouseLeave, function()
        self.hovered = false
        self:_render()
    end)
    U.connect(self.bag, self.trigger.InputBegan, function(event)
        self:_press(event)
    end)
    U.connect(self.bag, self.trigger.Activated, function()
        if self.activation == "Click" then
            self:Open()
        end
    end)
    w.actionWheels = w.actionWheels or {}
    w.radialSerial = (w.radialSerial or 0) + 1
    self.order = w.radialSerial
    self.manualTriggerPosition = config.TriggerPosition ~= nil
    w.actionWheels[self] = true
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[self.trigger] = self
    self.bag:Add(function()
        w.systemRenders[self.trigger] = nil
        w.actionWheels[self] = nil
        if not self.control then
            w.bag:Remove(self)
        end
        Radial.refresh(w)
    end)
    Radial.refresh(w)
    return self
end
function Window:AddActionWheel(config)
    return Radial.make(self, nil, config)
end
function SubTab:AddActionWheel(config)
    return Radial.make(self.window, self, config)
end

function Spatial.builtins()
    local function r(id, x, y, w, h, rotation, icon)
        return {
            Id = id,
            Name = id,
            LocaleKey = "Spatial" .. id,
            Bounds = { x, y, w, h },
            Rotation = rotation or 0,
            Icon = icon,
        }
    end
    local modes = {
        {
            Id = "Character",
            Name = "Character",
            LocaleKey = "SpatialCharacter",
            Regions = {
                r("Head", 0.405, 0.09, 0.19, 0.17),
                r("Torso", 0.36, 0.28, 0.28, 0.23),
                r("Hip", 0.37, 0.52, 0.26, 0.07),
                r("LeftUpperArm", 0.20, 0.29, 0.12, 0.15, 12),
                r("LeftForearm", 0.17, 0.46, 0.12, 0.14, 12),
                r("LeftHand", 0.15, 0.61, 0.10, 0.07),
                r("RightUpperArm", 0.68, 0.29, 0.12, 0.15, -12),
                r("RightForearm", 0.71, 0.46, 0.12, 0.14, -12),
                r("RightHand", 0.75, 0.61, 0.10, 0.07),
                r("LeftThigh", 0.35, 0.60, 0.13, 0.18, 5),
                r("LeftShin", 0.33, 0.79, 0.13, 0.15, 5),
                r("LeftFoot", 0.30, 0.95, 0.16, 0.04),
                r("RightThigh", 0.52, 0.60, 0.13, 0.18, -5),
                r("RightShin", 0.54, 0.79, 0.13, 0.15, -5),
                r("RightFoot", 0.54, 0.95, 0.16, 0.04),
            },
        },
        {
            Id = "Map",
            Name = "Map",
            LocaleKey = "SpatialMap",
            Regions = {
                {
                    Id = "North",
                    Name = "North",
                    LocaleKey = "SpatialNorth",
                    Shape = "Polygon",
                    Points = { { 0.24, 0.14 }, { 0.68, 0.14 }, { 0.68, 0.30 }, { 0.43, 0.30 }, { 0.24, 0.38 } },
                },
                {
                    Id = "Courtyard",
                    Name = "Courtyard",
                    LocaleKey = "SpatialCourtyard",
                    Shape = "Polygon",
                    Points = { { 0.30, 0.39 }, { 0.65, 0.31 }, { 0.78, 0.51 }, { 0.59, 0.72 }, { 0.30, 0.63 } },
                },
                {
                    Id = "West",
                    Name = "West",
                    LocaleKey = "SpatialWest",
                    Shape = "Polygon",
                    Points = {
                        { 0.08, 0.36 },
                        { 0.28, 0.38 },
                        { 0.28, 0.69 },
                        { 0.40, 0.69 },
                        { 0.40, 0.87 },
                        {
                            0.08,
                            0.87,
                        },
                    },
                },
                {
                    Id = "East",
                    Name = "East",
                    LocaleKey = "SpatialEast",
                    Shape = "Polygon",
                    Points = {
                        { 0.78, 0.31 },
                        { 0.93, 0.31 },
                        { 0.93, 0.79 },
                        { 0.67, 0.79 },
                        { 0.67, 0.70 },
                        {
                            0.82,
                            0.51,
                        },
                    },
                },
            },
        },
        {
            Id = "Equipment",
            Name = "Equipment",
            LocaleKey = "SpatialEquipment",
            Regions = {
                r("Head", 0.38, 0.14, 0.24, 0.20, 0, "hard-hat"),
                r("Chest", 0.38, 0.39, 0.24, 0.20, 0, "shirt"),
                r("Legs", 0.08, 0.39, 0.24, 0.20, 0, "person-standing"),
                r("Feet", 0.38, 0.64, 0.24, 0.20, 0, "footprints"),
                r("Accessory", 0.68, 0.14, 0.24, 0.20, 0, "backpack"),
                r("Weapon", 0.68, 0.39, 0.24, 0.20, 0, "swords"),
            },
        },
    }
    for _, region in ipairs(modes[1].Regions) do
        region.Bounds[2] = 0.07 + region.Bounds[2] * 0.84
        region.Bounds[4] *= 0.84
    end
    return modes
end
function Spatial.modes(input)
    Visual.dense(input, 1, 8, "SpatialSelector expects dense1..8 modes")
    local result, seen = {}, {}
    for _, mode in ipairs(input) do
        assert(
            type(mode) == "table"
                and type(mode.Id) == "string"
                and #mode.Id > 0
                and #mode.Id <= 64
                and mode.Id:match("^[%w_%-]+$")
                and not seen[mode.Id],
            "Unique mode Id required"
        )
        assert(
            type(mode.Regions) == "table" and #mode.Regions > 0 and #mode.Regions <= T.Spatial.MaximumRegions,
            "Mode expects1..32 regions"
        )
        Visual.dense(mode.Regions, 1, T.Spatial.MaximumRegions, "Mode expects dense regions")
        assert(mode.Name == nil or type(mode.Name) == "string", "Mode Name expects string")
        assert(mode.LocaleKey == nil or type(mode.LocaleKey) == "string", "Mode LocaleKey expects string")
        assert(
            mode.Image == nil or type(mode.Image) == "string" or type(mode.Image) == "number",
            "Mode Image expects asset"
        )
        local out = {
            Id = mode.Id,
            Name = mode.Name or mode.Id,
            LocaleKey = mode.LocaleKey,
            Image = type(mode.Image) == "number" and "rbxassetid://" .. mode.Image or mode.Image,
            Regions = {},
        }
        seen[mode.Id] = true
        local ids = {}
        for _, region in ipairs(mode.Regions) do
            assert(
                type(region) == "table"
                    and type(region.Id) == "string"
                    and #region.Id > 0
                    and #region.Id <= 64
                    and region.Id:match("^[%w_%-]+$")
                    and not ids[region.Id],
                "Unique region Id required"
            )
            local item = {
                Id = region.Id,
                Name = region.Name or region.Id,
                LocaleKey = region.LocaleKey,
                Shape = region.Shape or "Rect",
                Rotation = region.Rotation or 0,
                Icon = region.Icon,
                Disabled = region.Disabled == true,
            }
            assert(
                type(item.Name) == "string"
                    and (item.Shape == "Rect" or item.Shape == "Ellipse" or item.Shape == "Polygon"),
                "Invalid region shape/name"
            )
            assert(
                type(item.Rotation) == "number"
                    and U.finite(item.Rotation, nil) ~= nil
                    and math.abs(item.Rotation) <= 180,
                "Invalid region rotation"
            )
            if item.Shape == "Polygon" then
                assert(
                    type(region.Points) == "table" and #region.Points >= 3 and #region.Points <= 24,
                    "Polygon expects3..24 points"
                )
                Visual.dense(region.Points, 3, 24, "Polygon expects dense points")
                item.Points = {}
                for _, p in ipairs(region.Points) do
                    local x, y
                    if typeof(p) == "Vector2" then
                        x, y = p.X, p.Y
                    elseif type(p) == "table" then
                        x, y = p[1], p[2]
                    end
                    assert(
                        type(x) == "number"
                            and type(y) == "number"
                            and U.finite(x, nil)
                            and U.finite(y, nil)
                            and x >= 0
                            and x <= 1
                            and y >= 0
                            and y <= 1,
                        "Polygon points must be normalized"
                    )
                    table.insert(item.Points, { x, y })
                end
                local area = 0
                for i, p in ipairs(item.Points) do
                    local q = item.Points[i % #item.Points + 1]
                    area += p[1] * q[2] - q[1] * p[2]
                end
                assert(math.abs(area) > 0.000001, "Polygon must have nonzero area")
            else
                local b = region.Bounds
                assert(type(b) == "table" and #b == 4, "Region Bounds expects{x,y,w,h}")
                for _, n in ipairs(b) do
                    assert(type(n) == "number" and U.finite(n, nil) ~= nil, "Finite Bounds required")
                end
                assert(
                    b[1] >= 0
                        and b[2] >= 0
                        and b[3] > 0
                        and b[4] > 0
                        and b[1] + b[3] <= 1.00001
                        and b[2] + b[4] <= 1.00001,
                    "Bounds outside canvas"
                )
                item.Bounds = table.clone(b)
            end
            ids[item.Id] = true
            table.insert(out.Regions, item)
        end
        table.insert(result, out)
    end
    return result
end
function Spatial:FindMode(id)
    for _, mode in ipairs(self.modes) do
        if mode.Id == id then
            return mode
        end
    end
end
function Spatial:FindRegion(id, mode)
    local m = self:FindMode(mode or self.value and self.value.Mode)
    if m then
        for _, region in ipairs(m.Regions) do
            if region.Id == id then
                return region, m
            end
        end
    end
end
function Spatial.key(mode, id)
    return mode .. "/" .. id
end
function Spatial:Defaults()
    return {
        Enabled = true,
        Priority = "Normal",
        Radius = 24,
        Color = Presentation.colorData(self.window.theme.Accent),
        Opacity = 0.7,
    }
end
function Spatial:NormalizeRegion(value, base)
    if type(value) ~= "table" then
        return nil, false, "Expected region settings"
    end
    local result = Visual.copy(base or self:Defaults())
    if value.Enabled ~= nil then
        if type(value.Enabled) ~= "boolean" then
            return nil, false, "Enabled expects boolean"
        end
        result.Enabled = value.Enabled
    end
    if value.Priority ~= nil then
        if not table.find({ "Low", "Normal", "High" }, value.Priority) then
            return nil, false, "Invalid Priority"
        end
        result.Priority = value.Priority
    end
    for _, field in ipairs({ "Radius", "Opacity" }) do
        if value[field] ~= nil then
            if type(value[field]) ~= "number" or U.finite(value[field], nil) == nil then
                return nil, false, "Expected finite " .. field
            end
            result[field] = field == "Radius" and math.clamp(math.round(value[field]), 1, 100)
                or math.round(math.clamp(value[field], 0, 1) * 100) / 100
        end
    end
    if value.Color ~= nil then
        local color = Presentation.decodeColor(value.Color)
        if not color then
            return nil, false, "Invalid color"
        end
        result.Color = Presentation.colorData(color)
    end
    return result, true
end
function Spatial:normalize(value)
    if type(value) ~= "table" then
        return nil, false, "Expected spatial state"
    end
    local mode = value.Mode or self.value and self.value.Mode or self.modes[1].Id
    if type(mode) ~= "string" or not self:FindMode(mode) then
        return nil, false, "Unknown mode"
    end
    local selected = value.Selected
        or self.value and self.value.Mode == mode and self.value.Selected
        or self:FindMode(mode).Regions[1].Id
    local region = self:FindRegion(selected, mode)
    if not region or region.Disabled then
        if value.Selected ~= nil then
            return nil, false, "Unavailable region"
        end
        for _, item in ipairs(self:FindMode(mode).Regions) do
            if not item.Disabled then
                selected = item.Id
                region = item
                break
            end
        end
        if not region or region.Disabled then
            selected = nil
        end
    end
    local requested = value.Regions
    if requested ~= nil and type(requested) ~= "table" then
        return nil, false, "Expected Regions map"
    end
    local state = { Mode = mode, Selected = selected, Regions = {} }
    for _, m in ipairs(self.modes) do
        for _, r in ipairs(m.Regions) do
            local key = Spatial.key(m.Id, r.Id)
            local base = self.value and self.value.Regions[key] or self:Defaults()
            local incoming = requested and requested[key]
            if incoming == nil then
                incoming = {}
            end
            local v, ok, reason = self:NormalizeRegion(incoming, base)
            if not ok then
                return nil, false, reason
            end
            state.Regions[key] = v
        end
    end
    return state, true
end
function Spatial:Get()
    return Visual.copy(self.value)
end
function Spatial:Serialize()
    return { kind = "SpatialSelector", value = self:Get() }
end
function Spatial:GetRegion(id, mode)
    local _, m = self:FindRegion(id, mode)
    if not m then
        return nil
    end
    local state = Visual.copy(self.value.Regions[Spatial.key(m.Id, id)])
    state.Color = Presentation.decodeColor(state.Color)
    return state
end
function Spatial:Set(value, silent)
    if self.destroyed then
        return self, false, "Destroyed"
    end
    local normalized, valid, reason = self:normalize(value)
    if not valid then
        return self, false, reason
    end
    local oldMode, oldSelected = self.value and self.value.Mode, self.value and self.value.Selected
    if oldMode ~= normalized.Mode or oldSelected ~= normalized.Selected then
        self:Close()
    end
    local options = self.applyOptions
    local notify = not silent
        or options and options.Silent ~= true and options.FireCallback ~= false and options.FireCallbacks ~= false
    self.pendingSelection = notify
            and (oldMode ~= normalized.Mode or oldSelected ~= normalized.Selected)
            and { Mode = normalized.Mode, Selected = normalized.Selected }
        or nil
    Control._commit(self, normalized, silent)
    return self, true
end
function Spatial:Close()
    for _, control in pairs(self.inspectorControls or {}) do
        if not control.destroyed then
            control:Close()
            self.window.input:Cancel(control)
        end
    end
    Control.Close(self)
    return self
end
function Spatial:Select(id, silent)
    return self:Set({ Mode = self.value.Mode, Selected = id }, silent)
end
function Spatial:SetMode(id, silent)
    return self:Set({ Mode = id }, silent)
end
function Spatial:SetRegion(id, partial, silent, mode)
    local region, m = self:FindRegion(id, mode)
    if not region then
        return self, false, "Unknown region"
    end
    local key = Spatial.key(m.Id, id)
    local result, valid, reason = self:NormalizeRegion(partial, self.value.Regions[key])
    if not valid then
        return self, false, reason
    end
    return self:Set({ Regions = { [key] = result } }, silent)
end
function Spatial:ApplyToAll(silent)
    if not self.value.Selected then
        return self, false, "No selection"
    end
    local regions = {}
    local source = self.value.Regions[Spatial.key(self.value.Mode, self.value.Selected)]
    for _, r in ipairs(self:FindMode(self.value.Mode).Regions) do
        regions[Spatial.key(self.value.Mode, r.Id)] = Visual.copy(source)
    end
    return self:Set({ Regions = regions }, silent)
end
function Spatial:GetModes()
    return Visual.copy(self.modes)
end
function Spatial:GetInspectorControls()
    return table.clone(self.inspectorControls)
end
function Spatial:SetRegions(mode, list, silent)
    local definitions = Visual.copy(self.modes)
    local found = false
    for _, m in ipairs(definitions) do
        if m.Id == mode then
            m.Regions = list
            found = true
        end
    end
    if not found then
        return self, false, "Unknown mode"
    end
    local ok, result = pcall(Spatial.modes, definitions)
    if not ok then
        return self, false, tostring(result)
    end
    local prototype = setmetatable({ modes = result, value = self.value, window = self.window }, { __index = Spatial })
    local state = self:Get()
    local selected = prototype:FindRegion(state.Selected, state.Mode)
    if not selected or selected.Disabled then
        state.Selected = nil
    end
    local normalized, valid, reason = prototype:normalize(state)
    if not valid then
        return self, false, reason
    end
    self:Close()
    self.modes = result
    self.drawnMode = nil
    return self:Set(normalized, silent)
end
function Spatial.name(w, item)
    return item.LocaleKey and w:Translate(item.LocaleKey) or item.Name
end
function Spatial.inside(points, x, y)
    local inside = false
    for i, a in ipairs(points) do
        local b = points[i % #points + 1]
        if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then
            inside = not inside
        end
    end
    return inside
end
function Spatial:HitTest(point)
    if typeof(point) ~= "Vector2" or not self.canvas then
        return nil
    end
    local size = self.canvas.AbsoluteSize
    local delta = point - self.canvas.AbsolutePosition
    local x, y = delta.X / size.X, delta.Y / size.Y
    if x < 0 or y < 0 or x > 1 or y > 1 then
        return nil
    end
    local regions = self:FindMode(self.value.Mode).Regions
    for i = #regions, 1, -1 do
        local r = regions[i]
        local hit = false
        if r.Shape == "Polygon" then
            hit = Spatial.inside(r.Points, x, y)
        else
            local b = r.Bounds
            local cx, cy = b[1] + b[3] / 2, b[2] + b[4] / 2
            local angle = math.rad(-r.Rotation)
            local dx, dy = (x - cx) * T.Spatial.CanvasWidth, (y - cy) * T.Spatial.CanvasHeight
            local rx, ry = dx * math.cos(angle) - dy * math.sin(angle), dx * math.sin(angle) + dy * math.cos(angle)
            if r.Shape == "Ellipse" then
                hit = (rx / (b[3] * T.Spatial.CanvasWidth / 2)) ^ 2 + (ry / (b[4] * T.Spatial.CanvasHeight / 2)) ^ 2
                    <= 1
            else
                hit = math.abs(rx) <= b[3] * T.Spatial.CanvasWidth / 2
                    and math.abs(ry) <= b[4] * T.Spatial.CanvasHeight / 2
            end
        end
        if hit and not r.Disabled then
            return r.Id
        end
    end
end
function Spatial:_buildRegions()
    if self.modeBag then
        self.bag:Remove(self.modeBag, true)
    end
    self.modeBag = Maid.new(self.window.motion)
    self.bag:Add(self.modeBag)
    self.visuals = {}
    local mode = self:FindMode(self.value.Mode)
    self.drawnMode = mode.Id
    local width, height = T.Spatial.CanvasWidth, T.Spatial.CanvasHeight
    if mode.Image then
        local image = U.new(
            "ImageLabel",
            { Image = mode.Image, Size = UDim2.fromScale(1, 1), ImageTransparency = 0.65, ZIndex = self.canvas.ZIndex },
            self.canvas
        )
        self.modeBag:Add(image)
    end
    for _, region in ipairs(mode.Regions) do
        local center, shape, piece, stroke
        local edges = {}
        if region.Shape == "Polygon" then
            local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
            local x, y = 0, 0
            for _, p in ipairs(region.Points) do
                minX = math.min(minX, p[1] * width)
                maxX = math.max(maxX, p[1] * width)
                minY = math.min(minY, p[2] * height)
                maxY = math.max(maxY, p[2] * height)
                x += p[1] * width
                y += p[2] * height
            end
            shape = U.new("CanvasGroup", {
                Name = region.Id,
                Position = UDim2.fromOffset(minX, minY),
                Size = UDim2.fromOffset(maxX - minX, maxY - minY),
                GroupColor3 = self.window.theme.SurfaceSecondary,
                ZIndex = self.canvas.ZIndex + 1,
            }, self.canvas)
            self.modeBag:Add(shape)
            local points = {}
            for _, p in ipairs(region.Points) do
                table.insert(points, Vector2.new(p[1] * width - minX, p[2] * height - minY))
            end
            Visual.polygon(shape, points, T.Radial.ScanStep)
            center = Vector2.new(x / #points, y / #points)
            local edge =
                U.frame(self.canvas, { Size = UDim2.fromScale(1, 1), ZIndex = self.canvas.ZIndex + 2 }, self.window)
            self.modeBag:Add(edge)
            for i, p in ipairs(region.Points) do
                local q = region.Points[i % #region.Points + 1]
                table.insert(
                    edges,
                    Visual.line(
                        edge,
                        Vector2.new(p[1] * width, p[2] * height),
                        Vector2.new(q[1] * width, q[2] * height),
                        self.window.theme.BorderStrong,
                        1
                    )
                )
            end
        elseif region.Shape == "Ellipse" then
            local b = region.Bounds
            local rw, rh = b[3] * width, b[4] * height
            center = Vector2.new((b[1] + b[3] / 2) * width, (b[2] + b[4] / 2) * height)
            shape = U.new("CanvasGroup", {
                Name = region.Id,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(center.X, center.Y),
                Size = UDim2.fromOffset(rw, rh),
                Rotation = region.Rotation,
                GroupColor3 = self.window.theme.SurfaceSecondary,
                ZIndex = self.canvas.ZIndex + 1,
            }, self.canvas)
            self.modeBag:Add(shape)
            for y = 0, rh - 0.001 do
                local normalized = (y + 0.5 - rh / 2) / (rh / 2)
                local half = rw / 2 * math.sqrt(math.max(0, 1 - normalized * normalized))
                Visual.white(shape, {
                    Position = UDim2.fromOffset(rw / 2 - half, y),
                    Size = UDim2.fromOffset(half * 2, math.min(1, rh - y)),
                    ZIndex = shape.ZIndex,
                })
            end
            local outline = U.frame(self.canvas, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = shape.Position,
                Size = shape.Size,
                Rotation = region.Rotation,
                ZIndex = self.canvas.ZIndex + 2,
            }, self.window)
            self.modeBag:Add(outline)
            for i = 0, 47 do
                local a, b = i * math.pi * 2 / 48, (i + 1) * math.pi * 2 / 48
                table.insert(
                    edges,
                    Visual.line(
                        outline,
                        Vector2.new(rw / 2 + math.cos(a) * rw / 2, rh / 2 + math.sin(a) * rh / 2),
                        Vector2.new(rw / 2 + math.cos(b) * rw / 2, rh / 2 + math.sin(b) * rh / 2),
                        self.window.theme.BorderStrong,
                        1
                    )
                )
            end
        else
            local b = region.Bounds
            center = Vector2.new((b[1] + b[3] / 2) * width, (b[2] + b[4] / 2) * height)
            shape = U.frame(
                self.canvas,
                { Name = region.Id, Size = UDim2.fromOffset(width, height), ZIndex = self.canvas.ZIndex + 1 },
                self.window
            )
            self.modeBag:Add(shape)
            piece = U.new("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromOffset(center.X, center.Y),
                Size = UDim2.fromOffset(b[3] * width, b[4] * height),
                Rotation = region.Rotation,
                BackgroundTransparency = 0,
                BackgroundColor3 = self.window.theme.SurfaceSecondary,
                ZIndex = shape.ZIndex,
            }, shape)
            U.corner(piece, T.Radius.Popover)
            local outline = U.frame(self.canvas, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = piece.Position,
                Size = piece.Size,
                Rotation = piece.Rotation,
                ZIndex = self.canvas.ZIndex + 2,
            }, self.window)
            self.modeBag:Add(outline)
            U.corner(outline, T.Radius.Popover)
            stroke = U.stroke(outline, self.window.theme.BorderStrong, 1)
            stroke.Transparency = 0.35
            if region.Icon then
                local icon = Visual.glyph(outline, region.Icon, 24, self.window.theme.TextSecondary, self.window)
                icon.Position = UDim2.new(0.5, -12, 0.5, -12)
            end
        end
        self.visuals[region.Id] =
            { shape = shape, piece = piece, stroke = stroke, edges = edges, center = center, region = region }
    end
end

function Spatial:_layoutSpatial()
    if not self.spatialReady or self.layoutBusy or self.destroyed then
        return
    end
    self.layoutBusy = true
    local width = self.row.AbsoluteSize.X / self.window.scale
    local description = self.displayDescription or self.description
    local descriptionHeight = description ~= ""
            and math.max(
                18,
                math.ceil(
                    S.Text:GetTextSize(
                        description,
                        T.Type.Description,
                        Enum.Font.Gotham,
                        Vector2.new(math.max(80, width - 32), 1000)
                    ).Y
                )
            )
        or 0
    self.desc.Visible = description ~= ""
    local bodyTop = math.max(66, 34 + descriptionHeight + 8)
    self.body.Position = UDim2.fromOffset(0, bodyTop)
    local columns = width >= T.Spatial.Breakpoint and not self.window.compact
    local canvasWidth = columns and width - T.Spatial.Inspector - 48 or math.min(width - 32, 420)
    canvasWidth = math.max(220, canvasWidth)
    local canvasHeight = canvasWidth * T.Spatial.CanvasHeight / T.Spatial.CanvasWidth
    self.canvasHolder.Size = UDim2.fromOffset(canvasWidth, canvasHeight)
    self.canvasHolder.Position = UDim2.fromOffset(16, 46)
    self.canvasScale.Scale = canvasWidth / T.Spatial.CanvasWidth
    self.inspector.Position = UDim2.fromOffset(columns and canvasWidth + 32 or 16, columns and 46 or canvasHeight + 66)
    local inspectorWidth = columns and T.Spatial.Inspector or width - 32
    self.inspector.Size = UDim2.fromOffset(inspectorWidth, T.Spatial.InspectorHeight)
    local y = 44
    for _, key in ipairs({ "Enabled", "Priority", "Radius", "Color", "Opacity" }) do
        local control = self.inspectorControls[key]
        if control then
            control.layoutWidth = inspectorWidth
            control.columnInline = true
            control:_layout()
            control.row.Size = UDim2.fromOffset(inspectorWidth, 54)
            control.row.Position = UDim2.fromOffset(0, y)
            control.label.Position = UDim2.fromOffset(4, 17)
            control.label.Size = UDim2.fromOffset(math.max(50, inspectorWidth - 132), 20)
            control.desc.Visible = false
            control.lane.Size = UDim2.fromOffset(112, 54)
            control.lane.Position = UDim2.new(1, -4, 0, 0)
            if control.track and control.kind == "Slider" then
                control.track.AnchorPoint = Vector2.new(0, 0.5)
                control.track.Position = UDim2.fromScale(0, 0.5)
                control.track.Size = UDim2.fromOffset(72, 44)
                control.valueLabel.AnchorPoint = Vector2.new(1, 0)
                control.valueLabel.Position = UDim2.fromScale(1, 0)
                control.valueLabel.Size = UDim2.fromOffset(34, 54)
                control:renderVisual()
                control.rail.Size = UDim2.new(1, 0, 0, 3)
                control.fill.Size = UDim2.fromOffset(control.fill.Size.X.Offset, 3)
            end
            y += 54
        end
    end
    self.applyHit.Position = UDim2.fromOffset(0, y + 8)
    self.applyHit.Size = UDim2.new(1, 0, 0, 44)
    self.localHint.Position = UDim2.fromOffset(4, y + 58)
    local contentHeight = columns and math.max(canvasHeight, T.Spatial.InspectorHeight)
        or canvasHeight + T.Spatial.InspectorHeight + 20
    self.body.Size = UDim2.new(1, 0, 0, contentHeight + 46)
    self.row.Size = self.layoutWidth and UDim2.fromOffset(self.layoutWidth, contentHeight + 46 + bodyTop)
        or UDim2.new(1, 0, 0, contentHeight + 46 + bodyTop)
    self.label.Position = UDim2.fromOffset(16, 12)
    self.label.Size = UDim2.new(1, -32, 0, 20)
    self.desc.Position = UDim2.fromOffset(16, 34)
    self.desc.Size = UDim2.new(1, -32, 0, descriptionHeight)
    self.separator.Position = UDim2.new(0, 16, 1, -1)
    for i, button in ipairs(self.modeButtons) do
        button.hit.Position = UDim2.fromOffset((i - 1) * math.min(100, (width - 32) / #self.modeButtons), 0)
        button.hit.Size = UDim2.fromOffset(math.min(100, (width - 32) / #self.modeButtons), 40)
    end
    for _, button in ipairs(self.modeButtons) do
        if self.value and button.mode.Id == self.value.Mode then
            self.window.motion:To(self.modeIndicator, T.Motion.Fast, {
                Position = UDim2.fromOffset(button.hit.Position.X.Offset + 4, 38),
                Size = UDim2.fromOffset(
                    math.min(button.hit.Size.X.Offset - 8, U.width(button.label.Text, T.Type.SubTab) + 4),
                    2
                ),
            })
        end
    end
    self.layoutBusy = false
    self.page.scroll:Update()
end
function Spatial:Draw()
    if self.destroyed or not self.body or not self.value then
        return
    end
    local w = self.window
    if self.flag then
        w.Flags[self.flag] = self:Get()
    end
    if self.drawnMode ~= self.value.Mode then
        self:_buildRegions()
    end
    self.body.GroupTransparency = self.state.Disabled and 0.55 or 0
    if not self:_usable() then
        self.hoveredRegion = nil
        self.actionHovered = nil
    end
    for id, visual in pairs(self.visuals) do
        local settings = self.value.Regions[Spatial.key(self.value.Mode, id)]
        local selected = id == self.value.Selected
        local color = Presentation.decodeColor(settings.Color)
        local fill = selected and color
            or self.hoveredRegion == id and w.theme.BorderStrong
            or w.theme.SurfaceSecondary:Lerp(w.theme.BorderStrong, 0.18)
        local transparency = visual.region.Disabled and 0.65
            or selected and 1 - settings.Opacity * 0.65
            or settings.Enabled and 0.12
            or 0.55
        if visual.piece then
            w.motion:To(visual.piece, T.Motion.Fast, { BackgroundColor3 = fill, BackgroundTransparency = transparency })
        else
            w.motion:To(visual.shape, T.Motion.Fast, { GroupColor3 = fill, GroupTransparency = transparency })
        end
        if visual.stroke then
            w.motion:To(
                visual.stroke,
                T.Motion.Fast,
                { Color = selected and color or w.theme.BorderStrong, Transparency = selected and 0.25 or 0.45 }
            )
        end
        for _, edge in ipairs(visual.edges) do
            w.motion:To(edge, T.Motion.Fast, {
                BackgroundColor3 = selected and color or w.theme.BorderStrong,
                BackgroundTransparency = selected and 0.15 or 0.4,
            })
        end
    end
    local selected = self.value.Selected and self.visuals[self.value.Selected]
    self.marker.Visible = selected ~= nil
    self.leader.Visible = selected ~= nil
    self.regionCaption.Visible = selected ~= nil
    if selected then
        local center = selected.center
        local target =
            Vector2.new(T.Spatial.CanvasWidth * 0.76, math.clamp(center.Y - 35, 30, T.Spatial.CanvasHeight - 28))
        w.motion:To(self.marker, T.Motion.Fast, { Position = UDim2.fromOffset(center.X, center.Y) })
        local color =
            Presentation.decodeColor(self.value.Regions[Spatial.key(self.value.Mode, self.value.Selected)].Color)
        self.marker.BackgroundColor3 = color
        self.leader.BackgroundColor3 = color
        w.motion:To(self.leader, T.Motion.Fast, {
            Position = UDim2.fromOffset((center.X + target.X) / 2, (center.Y + target.Y) / 2),
            Size = UDim2.fromOffset((target - center).Magnitude, 1),
            Rotation = math.deg(math.atan2(target.Y - center.Y, target.X - center.X)),
        })
        self.regionCaption.Position = UDim2.fromOffset(target.X + 6, target.Y - 9)
        self.regionCaption.Size = UDim2.fromOffset(T.Spatial.CanvasWidth - target.X - 12, 18)
        self.regionCaption.Text = Spatial.name(w, selected.region)
        self.regionCaption.TextColor3 = color
        self.inspectorTitle.Text = Spatial.name(w, selected.region)
    else
        self.inspectorTitle.Text = w:Translate("SpatialNoSelection")
    end
    local active = self.inspectorOwner:IsActive()
    for _, control in pairs(self.inspectorControls) do
        if not control.destroyed then
            control.state.Disabled = not active
        end
    end
    self.editing = true
    local settings = self.value.Selected and self:GetRegion(self.value.Selected)
    if settings then
        for key, control in pairs(self.inspectorControls) do
            if not control.destroyed then
                control:Set(key == "Opacity" and settings[key] * 100 or settings[key], true)
            end
        end
    end
    self.editing = false
    for _, control in pairs(self.inspectorControls) do
        if not control.destroyed then
            if not settings then
                control:_render()
            end
            control.row.Active = active
        end
    end
    if not self.state.Pressed then
        self.actionPressed = nil
    end
    w.motion:To(self.applySurface, T.Motion.Micro, {
        BackgroundColor3 = w.theme.RowHover,
        BackgroundTransparency = self.actionPressed == "Apply" and 0.15 or self.actionHovered == "Apply" and 0.5 or 1,
    })
    self.applyLabel.TextColor3 = self:_usable() and w.theme.Accent or w.theme.TextDisabled
    self.resetLabel.TextColor3 = self.actionPressed == "Reset" and w.theme.AccentPressed
        or self.actionHovered == "Reset" and w.theme.Accent
        or w.theme.TextSecondary
    self.inspectorSubtitle.Text = w:Translate("SpatialInspectorHint")
    self.applyLabel.Text = w:Translate("SpatialApplyAll")
    self.localHint.Text = w:Translate("SpatialLocalHint")
    self.canvasHint.Text = w:Translate("SpatialTap")
    self.resetLabel.Text = w:Translate("SpatialReset")
    self.viewCaption.Text = w:Translate("Spatial" .. self.value.Mode)
    for _, b in ipairs(self.modeButtons) do
        b.label.Text = Spatial.name(w, b.mode)
        b.label.TextColor3 = b.mode.Id == self.value.Mode and w.theme.TextPrimary
            or b.hovered and w.theme.TextSecondary
            or w.theme.TextMuted
        if b.mode.Id == self.value.Mode then
            w.motion:To(self.modeIndicator, T.Motion.Fast, {
                Position = UDim2.fromOffset(b.hit.Position.X.Offset + 4, 38),
                Size = UDim2.fromOffset(math.min(b.hit.Size.X.Offset - 8, U.width(b.label.Text, T.Type.SubTab) + 4), 2),
                BackgroundColor3 = w.theme.Accent,
            })
        end
    end
    self:_layoutSpatial()
end
function SubTab:AddSpatialSelector(config)
    config = config or {}
    assert(type(config) == "table", "SpatialSelector expects config")
    assert(config.Callback == nil or type(config.Callback) == "function", "Callback expects function")
    assert(config.OnSelect == nil or type(config.OnSelect) == "function", "OnSelect expects function")
    assert(config.Default == nil or type(config.Default) == "table", "Spatial Default expects state table")
    assert(config.Modes == nil or type(config.Modes) == "table", "Spatial Modes expects array")
    local modes = Spatial.modes(config.Modes or Spatial.builtins())
    -- Validate complete defaults before any flags/rows exist.
    local prototype = setmetatable({ modes = modes, window = self.window }, { __index = Spatial })
    local default, valid, reason = prototype:normalize(
        config.Default or { Mode = modes[1].Id, Selected = modes[1].Id == "Character" and "Torso" or nil }
    )
    assert(valid, reason)
    local c = Components.row(self, config, "SpatialSelector")
    for key, fn in pairs(Spatial) do
        if type(fn) == "function" and key ~= "modes" and key ~= "builtins" then
            c[key] = fn
        end
    end
    local callback, onSelect = config.Callback, config.OnSelect
    c.config = table.clone(config)
    c.config.Callback = function(state)
        local transition = c.pendingSelection
        c.pendingSelection = nil
        local ok, err = Visual.call("Spatial callback", callback, state)
        if not ok then
            c.callbackError = tostring(err)
        end
        if
            transition
            and not c.destroyed
            and c.value.Mode == transition.Mode
            and c.value.Selected == transition.Selected
        then
            local selectionOK, selectionError = Visual.call(
                "Spatial selection",
                onSelect,
                transition.Selected,
                transition.Mode,
                c:GetRegion(transition.Selected)
            )
            if not selectionOK then
                c.callbackError = tostring(selectionError)
            end
        end
    end
    c.modes = modes
    c.systemHeading = true
    c.inspectorControls = {}
    c.value = default
    c.lane.Visible = false
    c.body = U.new("CanvasGroup", {
        Name = "SpatialBody",
        Position = UDim2.fromOffset(0, 66),
        Size = UDim2.new(1, 0, 0, 420),
        ZIndex = c.row.ZIndex + 2,
    }, c.row)
    c.modeButtons = {}
    c.modeIndicator = U.frame(
        c.body,
        { Size = UDim2.fromOffset(50, 2), Position = UDim2.fromOffset(4, 38), ZIndex = c.body.ZIndex + 3 },
        c.window,
        "Accent"
    )
    for i, mode in ipairs(modes) do
        local hit = U.button(c.body, {
            Size = UDim2.fromOffset(100, 40),
            Position = UDim2.fromOffset((i - 1) * 100, 0),
            ZIndex = c.body.ZIndex + 2,
        })
        local label = U.label(
            hit,
            mode.Name,
            T.Type.SubTab,
            c.window.theme.TextMuted,
            { Position = UDim2.fromOffset(4, 0), Size = UDim2.new(1, -8, 1, 0) }
        )
        c.modeButtons[i] = { hit = hit, label = label, mode = mode }
        U.connect(c.bag, hit.Activated, function()
            if c:_usable() then
                c:Close()
                c:SetMode(mode.Id)
            end
        end)
    end
    c.canvasHolder = U.frame(c.body, {
        Name = "SpatialCanvas",
        Position = UDim2.fromOffset(16, 46),
        Size = UDim2.fromOffset(340, 397),
        ZIndex = c.body.ZIndex + 1,
    }, c.window, "ContentBackground")
    U.corner(c.canvasHolder, T.Radius.Popover)
    local edge = U.stroke(c.canvasHolder, c.window.theme.BorderWeak, 1)
    U.bind(c.window, edge, "Color", "BorderWeak")
    c.canvas = U.button(
        c.canvasHolder,
        { Size = UDim2.fromOffset(T.Spatial.CanvasWidth, T.Spatial.CanvasHeight), ZIndex = c.canvasHolder.ZIndex + 1 }
    )
    c.canvasScale = U.new("UIScale", { Scale = 1 }, c.canvas)
    for x = 30, T.Spatial.CanvasWidth - 1, 30 do
        local line = U.frame(
            c.canvas,
            { Position = UDim2.fromOffset(x, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundTransparency = 0.7 },
            c.window,
            "Separator"
        )
        line.BackgroundTransparency = 0.7
    end
    for y = 30, T.Spatial.CanvasHeight - 1, 30 do
        local line = U.frame(
            c.canvas,
            { Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.7 },
            c.window,
            "Separator"
        )
        line.BackgroundTransparency = 0.7
    end
    c.viewCaption = U.label(
        c.canvas,
        "",
        10,
        c.window.theme.TextMuted,
        { Position = UDim2.fromOffset(12, 6), Size = UDim2.fromOffset(190, 20), ZIndex = c.canvas.ZIndex + 4 }
    )
    c.resetHit = U.button(
        c.canvas,
        { Position = UDim2.new(1, -96, 0, 0), Size = UDim2.fromOffset(92, 44), ZIndex = c.canvas.ZIndex + 5 }
    )
    c.resetLabel =
        U.label(c.resetHit, "", 10, c.window.theme.TextSecondary, { TextXAlignment = Enum.TextXAlignment.Right })
    U.connect(c.bag, c.resetHit.Activated, function()
        if c:_usable() then
            for _, r in ipairs(c:FindMode(c.value.Mode).Regions) do
                if not r.Disabled then
                    c:Select(r.Id)
                    break
                end
            end
        end
    end)
    c.canvasHint = U.label(
        c.canvas,
        "",
        9,
        c.window.theme.TextMuted,
        { Position = UDim2.new(0, 10, 1, -24), Size = UDim2.new(1, -20, 0, 20), ZIndex = c.canvas.ZIndex + 4 }
    )
    c.marker = Components.circle(c.canvas, 7, c.window.theme.Accent)
    c.marker.ZIndex = c.canvas.ZIndex + 5
    c.leader = Visual.line(c.canvas, Vector2.new(100, 100), Vector2.new(170, 80), c.window.theme.Accent, 1)
    c.leader.ZIndex = c.canvas.ZIndex + 4
    c.regionCaption = U.label(c.canvas, "", 9, c.window.theme.Accent, { ZIndex = c.canvas.ZIndex + 4 })
    c.inspector = U.frame(
        c.body,
        { Name = "RegionInspector", Size = UDim2.fromOffset(T.Spatial.Inspector, 380), ZIndex = c.body.ZIndex + 2 },
        c.window
    )
    c.inspectorTitle = U.label(
        c.inspector,
        "",
        T.Type.ElementTitle,
        c.window.theme.TextPrimary,
        { Font = Enum.Font.GothamBold, Size = UDim2.new(1, -8, 0, 24), Position = UDim2.fromOffset(4, 0) }
    )
    local g = setmetatable({
        owner = c,
        body = c.inspector,
        row = c.inspector,
        bag = Maid.new(c.window.motion),
        controls = {},
        shown = true,
        visible = true,
        expanded = true,
        targetHeight = 0,
        mode = "Disable",
    }, { __index = Dependency })
    g.IsActive = function()
        return not c.destroyed
            and c.state.Visible
            and not c.state.Disabled
            and c.value.Selected ~= nil
            and Dependency.available(c)
    end
    g.Sync = function()
        if not g.destroyed then
            c:_layoutSpatial()
        end
    end
    c.inspectorOwner = g
    c.settingsGroup = g
    local function option(key, locale, defaultValue)
        return {
            Name = c.window:Translate(locale),
            LocaleKey = locale,
            Default = defaultValue,
            _DependentGroup = g,
            Callback = function(value)
                if not c.editing and not c.destroyed and c.value.Selected and c:_usable() then
                    c:SetRegion(c.value.Selected, { [key] = key == "Opacity" and value / 100 or value })
                end
            end,
        }
    end
    c.inspectorControls.Enabled = self:AddToggle(option("Enabled", "SpatialEnabled", true))
    local priority = option("Priority", "SpatialPriority", "Normal")
    priority.Values = { "Low", "Normal", "High" }
    c.inspectorControls.Priority = self:AddDropdown(priority)
    local radius = option("Radius", "SpatialRadius", 24)
    radius.Min = 1
    radius.Max = 100
    radius.Step = 1
    radius.Suffix = " px"
    c.inspectorControls.Radius = self:AddSlider(radius)
    c.inspectorControls.Color = self:AddColorPicker(option("Color", "SpatialColor", c.window.theme.Accent))
    local opacity = option("Opacity", "SpatialOpacity", 70)
    opacity.Min = 0
    opacity.Max = 100
    opacity.Step = 1
    opacity.Suffix = "%"
    c.inspectorControls.Opacity = self:AddSlider(opacity)
    c.applyHit = U.button(c.inspector, { Size = UDim2.new(1, 0, 0, 44), ZIndex = c.inspector.ZIndex + 4 })
    c.inspectorSubtitle = U.label(
        c.inspector,
        "",
        10,
        c.window.theme.TextMuted,
        { Position = UDim2.fromOffset(4, 23), Size = UDim2.new(1, -8, 0, 18) }
    )
    c.applySurface = U.frame(
        c.applyHit,
        { Position = UDim2.new(0, 0, 0.5, -14), Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1 },
        c.window
    )
    U.corner(c.applySurface, T.Radius.Button)
    for _, control in pairs(c.inspectorControls) do
        control.systemHeading = true
        if control.kind == "Slider" then
            local original = control.renderVisual
            control.renderVisual = function(field)
                original(field)
                field.rail.Size = UDim2.new(1, 0, 0, 3)
                field.fill.Size = UDim2.fromOffset(field.fill.Size.X.Offset, 3)
            end
        end
        if control.dependencyBranch then
            control.dependencyBranch.Visible = false
        end
        control.separator.Position = UDim2.new(0, 4, 1, -1)
        control.separator.Size = UDim2.new(1, -8, 0, 1)
    end
    c.applyLabel =
        U.label(c.applyHit, "", 11, c.window.theme.TextSecondary, { TextXAlignment = Enum.TextXAlignment.Right })
    c.localHint =
        U.label(c.inspector, "", 10, c.window.theme.TextMuted, { Size = UDim2.new(1, -8, 0, 30), TextWrapped = true })
    U.connect(c.bag, c.applyHit.Activated, function()
        if c:_usable() then
            c:ApplyToAll()
        end
    end)
    U.connect(c.bag, c.canvas.InputBegan, function(event)
        if U.primary(event) and c:_usable() then
            local start = U.point(event)
            local region = c:HitTest(start)
            local moved = false
            c.window.input:Start(c, event, function(point)
                if (point - start).Magnitude > 8 then
                    moved = true
                end
            end, function(released)
                if released and not moved and region and c:_usable() then
                    c:Select(region)
                end
            end)
        end
    end)
    U.connect(c.bag, c.canvas.MouseLeave, function()
        c.hoveredRegion = nil
        c:Draw()
    end)
    U.connect(c.bag, S.Input.InputChanged, function(event)
        if
            event.UserInputType == Enum.UserInputType.MouseMovement
            and c:_usable()
            and U.inside(c.canvasHolder, U.point(event))
        then
            local hover = c:HitTest(U.point(event))
            if hover ~= c.hoveredRegion then
                c.hoveredRegion = hover
                c:Draw()
            end
        end
    end)
    c.webhookLayout = function()
        c:_layoutSpatial()
    end
    c.renderVisual = function()
        c:Draw()
    end
    for _, pair in ipairs({ { c.applyHit, "Apply" }, { c.resetHit, "Reset" } }) do
        U.connect(c.bag, pair[1].MouseEnter, function()
            c.actionHovered = pair[2]
            c:Draw()
        end)
        U.connect(c.bag, pair[1].MouseLeave, function()
            if c.actionHovered == pair[2] then
                c.actionHovered = nil
            end
            c:Draw()
        end)
        U.connect(c.bag, pair[1].InputBegan, function(event)
            if U.primary(event) and c:_usable() then
                c.actionPressed = pair[2]
                c.state.Pressed = true
                c.window.pressed[c] = event
                c:Draw()
            end
        end)
    end
    for _, button in ipairs(c.modeButtons) do
        U.connect(c.bag, button.hit.MouseEnter, function()
            button.hovered = true
            c:Draw()
        end)
        U.connect(c.bag, button.hit.MouseLeave, function()
            button.hovered = false
            c:Draw()
        end)
    end
    c.spatialReady = true
    c:Set(default, true)
    c:_layout()
    return c:_ready()
end

function Components.numeric(config)
    local min = U.finite(config.Min, 0)
    local max = U.finite(config.Max, 100)
    assert(max > min, "Neron numeric Max must be greater than Min")
    local step = U.finite(config.Step or config.Increment, 1)
    assert(step > 0, "Neron numeric Step must be positive")
    local rounding = U.finite(config.Rounding, nil)
    if rounding then
        rounding = math.clamp(math.floor(rounding), 0, 8)
    else
        rounding = 0
        while rounding < 8 and math.abs(step * 10 ^ rounding - math.round(step * 10 ^ rounding)) > 1e-7 do
            rounding += 1
        end
    end
    return {
        min = min,
        max = max,
        step = step,
        rounding = rounding,
        prefix = tostring(config.Prefix or ""),
        suffix = tostring(config.Suffix or ""),
    }
end
function Components.quantize(n, value)
    value = math.clamp(U.finite(value, n.min), n.min, n.max)
    if value == n.max then
        return n.max
    end
    return math.clamp(n.min + math.round((value - n.min) / n.step) * n.step, n.min, n.max)
end
function Components.format(n, value)
    return n.prefix .. string.format("%." .. n.rounding .. "f", value) .. n.suffix
end
-- A compact numeric field: canonical numbers and drafts are separate states.
function SubTab:AddNumericStepper(config)
    config = config or {}
    for _, key in ipairs({ "Min", "Max", "Step", "Increment", "Default", "Rounding" }) do
        assert(
            config[key] == nil or (type(config[key]) == "number" and U.finite(config[key], nil) ~= nil),
            "Neron NumericStepper " .. key .. " expects a finite number"
        )
    end
    local number = Components.numeric(config)
    assert(
        U.finite(number.max - number.min, nil) and U.finite((number.max - number.min) / number.step, nil),
        "Neron NumericStepper range/step span must be finite"
    )
    local c = Components.row(self, config, "NumericStepper")
    c.number, c.stepHovered = number, {}
    local w = c.window
    c.surface = U.frame(c.lane, {
        Name = "NumericField",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(T.Stepper.Width, T.Stepper.Height),
        BackgroundTransparency = 0.35,
        ZIndex = c.lane.ZIndex + 1,
    }, w, "InputBackground")
    U.corner(c.surface, T.Radius.Input)
    c.edge = U.stroke(c.surface, w.theme.BorderMuted, 1)
    c.edge.Transparency = 0.7
    c.box = U.new("TextBox", {
        Name = "NumericValue",
        Position = UDim2.fromOffset(T.Stepper.HitWidth, 0),
        Size = UDim2.new(1, -T.Stepper.HitWidth * 2, 1, 0),
        ClearTextOnFocus = false,
        Text = "",
        TextSize = T.Type.Value,
        Font = Enum.Font.GothamMedium,
        TextColor3 = w.theme.TextPrimary,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = c.surface.ZIndex + 1,
    }, c.surface)
    c.valueLabel = c.box
    local function hit(key, plus)
        local b = U.button(c.surface, {
            Name = key,
            AnchorPoint = Vector2.new(plus and 1 or 0, 0.5),
            Position = UDim2.fromScale(plus and 1 or 0, 0.5),
            Size = UDim2.fromOffset(T.Stepper.HitWidth, 44),
            ZIndex = c.surface.ZIndex + 2,
        })
        local shade = U.frame(b, {
            Position = UDim2.new(0.5, -12, 0.5, -12),
            Size = UDim2.fromOffset(24, 24),
            BackgroundTransparency = 1,
            ZIndex = b.ZIndex,
        }, w, "RowHover")
        U.corner(shade, T.Radius.Input)
        local icon = U.frame(
            b,
            { Position = UDim2.new(0.5, -4, 0.5, -4), Size = UDim2.fromOffset(8, 8), ZIndex = b.ZIndex + 1 },
            w
        )
        Icons.line(icon, 0.1, 0.5, 0.9, 0.5, w.theme.TextSecondary, 1.2)
        if plus then
            Icons.line(icon, 0.5, 0.1, 0.5, 0.9, w.theme.TextSecondary, 1.2)
        end
        U.connect(c.bag, b.MouseEnter, function()
            c.stepHovered[key] = true
            c:_render()
        end)
        U.connect(c.bag, b.MouseLeave, function()
            c.stepHovered[key] = false
            c:_render()
        end)
        U.connect(c.bag, b.InputBegan, function(event)
            if U.primary(event) and c:_usable() and c:CanStep(plus and 1 or -1) then
                c.stepPressed = key
                c.state.Pressed = true
                w.pressed[c] = event
                c:_render()
            end
        end)
        U.connect(c.bag, b.Activated, function()
            c.state.Pressed = false
            w.pressed[c] = nil
            if c:_usable() then
                if plus then
                    c:Increment()
                else
                    c:Decrement()
                end
            end
            c:_render()
        end)
        return b, icon, shade
    end
    c.minusHit, c.minusIcon, c.minusShade = hit("Minus", false)
    c.plusHit, c.plusIcon, c.plusShade = hit("Plus", true)
    c.stepParts = {
        { "Minus", c.minusIcon, c.minusShade, -1 },
        { "Plus", c.plusIcon, c.plusShade, 1 },
    }
    function c:CanStep(direction)
        return self.value ~= nil
            and (direction > 0 and self.value < self.number.max or direction < 0 and self.value > self.number.min)
    end
    function c:_text(value)
        return self.state.Focused and string.format("%." .. self.number.rounding .. "f", value)
            or Components.format(self.number, value)
    end
    function c:_write(value)
        self.writing = true
        self.box.Text = self:_text(value)
        self.writing = false
    end
    function c:layoutVisual(laneWidth)
        self.surface.Size = UDim2.fromOffset(math.min(T.Stepper.Width, math.max(96, laneWidth)), T.Stepper.Height)
    end
    function c:renderVisual()
        if self.value == nil then
            return
        end
        if not self.state.Focused then
            self:_write(self.value)
        end
        if not self.state.Pressed then
            self.stepPressed = nil
        end
        local usable = self:_usable()
        self.box.TextEditable = usable
        self.box.TextColor3 = self.state.Disabled and w.theme.TextDisabled or w.theme.TextPrimary
        w.motion:To(
            self.surface,
            T.Motion.Micro,
            { BackgroundColor3 = w.theme.InputBackground, BackgroundTransparency = self.state.Focused and 0.1 or 0.35 }
        )
        w.motion:To(self.edge, T.Motion.Micro, {
            Color = self.invalidDraft and w.theme.Danger
                or (self.state.Focused and w.theme.Accent or w.theme.BorderMuted),
            Transparency = self.invalidDraft and 0.2 or (self.state.Focused and 0.4 or 0.7),
        })
        for _, item in ipairs(self.stepParts) do
            local available = usable and self:CanStep(item[4])
            Icons.color(
                item[2],
                available and (self.stepHovered[item[1]] and w.theme.TextPrimary or w.theme.TextSecondary)
                    or w.theme.TextDisabled
            )
            w.motion:To(item[3], T.Motion.Micro, {
                BackgroundColor3 = w.theme.RowHover,
                BackgroundTransparency = available
                        and (self.stepPressed == item[1] and 0.1 or (self.stepHovered[item[1]] and 0.5 or 1))
                    or 1,
            })
        end
    end
    function c:Set(value, silent)
        if self.destroyed then
            return self
        end
        local v, valid = self:Normalize(value)
        if not valid then
            return self
        end
        self.editStart = nil
        self.invalidDraft = false
        self:_write(v)
        return self:_commit(v, silent)
    end
    function c:Increment(steps, silent)
        steps = steps == nil and 1 or steps
        if type(steps) == "number" and U.finite(steps, nil) and steps >= 0 then
            local remaining = self.number.max - self.value
            self:Set(
                steps >= remaining / self.number.step and self.number.max or self.value + self.number.step * steps,
                silent
            )
        end
        return self
    end
    function c:Decrement(steps, silent)
        steps = steps == nil and 1 or steps
        if type(steps) == "number" and U.finite(steps, nil) and steps >= 0 then
            local remaining = self.value - self.number.min
            self:Set(
                steps >= remaining / self.number.step and self.number.min or self.value - self.number.step * steps,
                silent
            )
        end
        return self
    end
    function c:SetBounds(minimum, maximum, step, silent)
        if
            self.destroyed
            or type(minimum) ~= "number"
            or type(maximum) ~= "number"
            or not U.finite(minimum, nil)
            or not U.finite(maximum, nil)
            or maximum <= minimum
            or (step ~= nil and (type(step) ~= "number" or not U.finite(step, nil) or step <= 0))
            or not U.finite(maximum - minimum, nil)
            or not U.finite((maximum - minimum) / (step or self.number.step), nil)
        then
            return false, "Invalid numeric bounds"
        end
        local options = table.clone(self.config)
        options.Min, options.Max, options.Step = minimum, maximum, step or self.number.step
        self.number = Components.numeric(options)
        self.config.Min, self.config.Max, self.config.Step = minimum, maximum, options.Step
        self:Set(self.value, silent)
        return true
    end
    function c:Focus()
        if self:_usable() then
            self.box:CaptureFocus()
        end
        return self
    end
    U.connect(c.bag, c.box.Focused, function()
        if not c:_usable() then
            c.box:ReleaseFocus()
            return
        end
        c.state.Focused = true
        c.editStart = c.value
        c.invalidDraft = false
        c:_write(c.value)
        c:_render()
    end)
    U.connect(c.bag, c.box:GetPropertyChangedSignal("Text"), function()
        if c.writing or c.destroyed or not c.state.Focused then
            return
        end
        if #c.box.Text > T.Stepper.InputLimit then
            c.writing = true
            c.box.Text = c.box.Text:sub(1, T.Stepper.InputLimit)
            c.writing = false
        end
        local value = tonumber(c.box.Text)
        if value and U.finite(value, nil) then
            c.invalidDraft = false
            c:_commit(Components.quantize(c.number, value), config.Live ~= true)
        end
    end)
    U.connect(c.bag, c.box.FocusLost, function()
        if c.destroyed then
            return
        end
        local previous = c.editStart
        local value = tonumber(c.box.Text)
        local valid = value and U.finite(value, nil)
        c.state.Focused = false
        c.editStart = nil
        c:Set(valid and value or c.value, true)
        if config.Live ~= true and previous ~= nil and previous ~= c.value and c:_usable() then
            c:_emit()
        end
        if not valid and c:_usable() then
            c.invalidDraft = true
            if c.invalidCancel then
                c.bag:Remove(c.invalidCancel, true)
            end
            c.invalidCancel = c.bag:After(1.2, function()
                c.invalidCancel = nil
                c.invalidDraft = false
                c:_render()
            end)
        end
        c:_render()
    end)
    c:Set(config.Default == nil and number.min or config.Default, true)
    c:_layout()
    return c:_ready()
end

function Components.slider(page, config, range)
    config = config or {}
    local number = Components.numeric(config)
    local self = Components.row(page, config, range and "RangeSlider" or "Slider")
    self.number = number
    self.track = U.button(self.lane, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(T.Geometry.Control, 32),
        ZIndex = self.lane.ZIndex + 1,
    })
    self.rail = U.frame(self.track, {
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.new(1, 0, 0, T.Geometry.Track),
        ZIndex = self.track.ZIndex,
    }, self.window, "SliderTrack")
    U.corner(self.rail, 5)
    self.fill =
        U.frame(self.rail, { Size = UDim2.fromScale(0, 1), ZIndex = self.rail.ZIndex + 1 }, self.window, "SliderFill")
    U.corner(self.fill, 5)
    self.thumbs = {}
    for _ = 1, range and 2 or 1 do
        local thumb = Components.circle(self.rail, T.Geometry.Thumb, self.window.theme.Accent)
        local center = Components.circle(thumb, T.Geometry.ThumbCore, self.window.theme.SliderCore)
        U.bind(self.window, center, "BackgroundColor3", "SliderCore")
        thumb.Position = UDim2.fromScale(0, 0.5)
        center.Position = UDim2.fromScale(0.5, 0.5)
        table.insert(self.thumbs, thumb)
    end
    self.valueLabel = U.label(self.lane, "", T.Type.Value, self.window.theme.TextPrimary, {
        TextXAlignment = Enum.TextXAlignment.Right,
        Size = UDim2.new(1, -T.Geometry.Control - T.Geometry.ValueGap, 1, 0),
    })
    function self:layoutVisual(laneWidth)
        local width = math.min(T.Geometry.Control, laneWidth - 72)
        self.track.Size = UDim2.fromOffset(width, 32)
        self.valueLabel.Size = UDim2.new(1, -width - T.Geometry.ValueGap, 1, 0)
    end
    function self:renderVisual()
        local n = self.number
        local v = self.value
        if v == nil then
            return
        end
        local low = range and v[1] or n.min
        local high = range and v[2] or v
        local a, b = (low - n.min) / (n.max - n.min), (high - n.min) / (n.max - n.min)
        local width = self.track.Size.X.Offset
        local travel = width - T.Geometry.Thumb
        self.fill.Position = UDim2.fromOffset(range and a * travel or 0, 0)
        self.fill.Size = UDim2.fromOffset((range and (b - a) or b) * travel + T.Geometry.Thumb, T.Geometry.Track)
        self.thumbs[1].Position = UDim2.new(0, T.Geometry.Thumb / 2 + (range and a or b) * travel, 0.5, 0)
        if range then
            self.thumbs[2].Position = UDim2.new(0, T.Geometry.Thumb / 2 + b * travel, 0.5, 0)
        end
        local color = self.state.Disabled and self.window.theme.TextDisabled or self.window.theme.SliderFill
        self.rail.BackgroundColor3 = self.window.theme.SliderTrack
        self.fill.BackgroundColor3 = color
        for _, thumb in ipairs(self.thumbs) do
            thumb.BackgroundColor3 = self.state.Disabled and color or self.window.theme.SliderKnob
        end
        self.valueLabel.Text = range and (Components.format(n, low) .. ", " .. Components.format(n, high))
            or Components.format(n, high)
        self.valueLabel.TextColor3 = self.state.Disabled and self.window.theme.TextDisabled
            or self.window.theme.TextPrimary
    end
    if range then
        function self:Set(low, high, silent)
            if type(low) == "table" then
                silent = high
                high = low[2]
                low = low[1]
            end
            local normalized = self:Normalize({ U.finite(low, self.number.min), U.finite(high, self.number.min) })
            return self:_commit(normalized, silent)
        end
    else
        function self:Set(value, silent)
            local normalized = self:Normalize(U.finite(value, self.number.min))
            return self:_commit(normalized, silent)
        end
    end
    U.connect(self.bag, self.track.InputBegan, function(event)
        if not self:_usable() or not self.window.input:CanStart(event) then
            return
        end
        local n = self.number
        local which = 1
        if range then
            local x = U.point(event).X
            local d1 = math.abs(x - self.thumbs[1].AbsolutePosition.X - self.thumbs[1].AbsoluteSize.X / 2)
            local d2 = math.abs(x - self.thumbs[2].AbsolutePosition.X - self.thumbs[2].AbsoluteSize.X / 2)
            which = d1 == d2 and (self.lastThumb == 1 and 2 or 1) or (d1 < d2 and 1 or 2)
            self.lastThumb = which
        end
        self.state.Pressed = true
        self:_render()
        local scrolling = self.page.scroll.frame.ScrollingEnabled
        self.page.scroll.frame.ScrollingEnabled = false
        self.window.input:Start(self, event, function(p)
            local ratio = math.clamp(
                (p.X - self.rail.AbsolutePosition.X - T.Geometry.Thumb * self.window.scale / 2)
                    / math.max(1, self.rail.AbsoluteSize.X - T.Geometry.Thumb * self.window.scale),
                0,
                1
            )
            local v = Components.quantize(n, n.min + ratio * (n.max - n.min))
            if range then
                if which == 1 then
                    self:Set(math.min(v, self.value[2]), self.value[2])
                else
                    self:Set(self.value[1], math.max(v, self.value[1]))
                end
            else
                self:Set(v)
            end
        end, function()
            self.state.Pressed = false
            if not self.page.destroyed then
                self.page.scroll.frame.ScrollingEnabled = scrolling
            end
            self:_render()
        end)
    end)
    if range then
        local d = config.Default or { self.number.min, self.number.max }
        self:Set(d[1], d[2], true)
    else
        self:Set(config.Default or self.number.min, true)
    end
    self:_layout()
    return self:_ready()
end
function SubTab:AddSlider(config)
    return Components.slider(self, config, false)
end
function SubTab:AddRangeSlider(config)
    return Components.slider(self, config, true)
end

function Components.values(values)
    local out, seen = {}, {}
    for _, v in ipairs(values or {}) do
        v = tostring(v)
        if not seen[v] then
            seen[v] = true
            table.insert(out, v)
        end
    end
    return out
end
function Components.dropdown(page, config, multi)
    config = config or {}
    local self = Components.row(page, config, multi and "MultiDropdown" or "Dropdown")
    self.values = Components.values(config.Values)
    self.maxSelections = multi and math.max(0, math.floor(U.finite(config.MaxSelections, #self.values))) or nil
    self.unlimited = config.MaxSelections == nil
    self.trigger = U.button(self.lane, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(142, 30),
        ZIndex = self.lane.ZIndex + 1,
    })
    self.valueLabel = U.label(
        self.trigger,
        "",
        T.Type.Value,
        self.window.theme.TextPrimary,
        { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -30, 1, 0), Font = Enum.Font.GothamMedium }
    )
    self.chevron = Icons.make(self.trigger, "chevron", 8, self.window.theme.TextPrimary, self.window)
    self.chevron.Position = UDim2.new(1, -18, 0.5, -4)
    function self:renderVisual()
        local w = self.window
        self.valueLabel.Text = Locale.selection(self)
        self.valueLabel.TextColor3 = self.state.Disabled and w.theme.TextDisabled or w.theme.TextPrimary
        Icons.color(self.chevron, self.valueLabel.TextColor3)
        w.motion:To(self.chevron, T.Motion.Fast, { Rotation = self.state.Open and 180 or 0 })
        self.trigger.BackgroundColor3 = self.state.Open and w.theme.DropdownHover or w.theme.DropdownBackground
        w.motion:To(
            self.trigger,
            T.Motion.Micro,
            { BackgroundTransparency = (self.state.Open or self.state.Hovered) and 0.15 or 0.55 }
        )
        if self.optionRows then
            for _, option in ipairs(self.optionRows) do
                local selected = multi and self.value and table.find(self.value, option.value) ~= nil
                    or (not multi and option.value == self.value)
                option.label.Text = Locale.option(self, option.value)
                option.dot.Visible = selected
                option.label.TextColor3 = (selected or option.hover) and w.theme.TextPrimary or w.theme.TextMuted
                option.dot.BackgroundColor3 = w.theme.Accent
            end
        end
    end
    function self:Set(value, silent)
        if not multi and value ~= nil then
            value = tostring(value)
        end
        local requested = multi and Components.values(type(value) == "table" and value or {}) or value
        -- Direct/default Set keeps an empty canonical list until options exist. Hydration's
        -- SetValue validates first and defers a nonempty saved list instead of discarding it.
        if multi and #self.values == 0 then
            requested = {}
        end
        local normalized, valid = self:Normalize(requested)
        if not valid then
            return self
        end
        return self:_commit(normalized, silent)
    end
    function self:SetValues(values, silent)
        local open = self.state.Open
        self:Close()
        self.values = Components.values(values)
        self.updatingOptions = true
        if multi then
            self:Set(self.value, silent)
        else
            local current = self.value
            if not table.find(self.values, current) then
                current = nil
            end
            self:Set(current, silent)
        end
        self.updatingOptions = nil
        if open then
            self:Open()
        end
        if self.window.persistence then
            self.window.persistence:QueuePending(self.flag)
        end
        return self
    end
    function self:Open()
        if not self:_usable() then
            return self
        end
        local height = math.min(6, #self.values) * T.Geometry.Option + 8
        self.window.overlay:Open(self, self.trigger, T.Geometry.PopoverWidth, math.max(36, height), function(group, bag)
            local holder = U.frame(
                group,
                { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = group.ZIndex + 1 },
                self.window
            )
            local scroll = Scroll.make(self.window, holder, bag, 0, true)
            scroll.frame.Size = UDim2.new(1, -8, 1, 0)
            local options = {}
            self.optionRows = options
            bag:Add(function()
                if self.optionRows == options then
                    self.optionRows = nil
                end
            end)
            for i, value in ipairs(self.values) do
                local button = U.button(
                    scroll.frame,
                    { Size = UDim2.new(1, 0, 0, T.Geometry.Option), LayoutOrder = i, ZIndex = scroll.frame.ZIndex + 1 }
                )
                local label = U.label(
                    button,
                    Locale.option(self, value),
                    T.Type.PopoverOption,
                    self.window.theme.TextMuted,
                    { Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -22, 1, 0) }
                )
                local dot = Components.circle(button, 4, self.window.theme.Accent)
                dot.Position = UDim2.new(1, -8, 0.5, 0)
                local option = { value = value, label = label, dot = dot }
                table.insert(options, option)
                U.connect(bag, button.MouseEnter, function()
                    option.hover = true
                    self:_render()
                end)
                U.connect(bag, button.MouseLeave, function()
                    option.hover = false
                    self:_render()
                end)
                U.connect(bag, button.Activated, function()
                    if self.destroyed or not self:_usable() or not self.state.Open then
                        return
                    end
                    if multi then
                        local selected = self:Get()
                        local idx = table.find(selected, value)
                        if idx then
                            table.remove(selected, idx)
                        else
                            table.insert(selected, value)
                        end
                        self:Set(selected)
                    else
                        self:Set(value)
                        self:Close()
                    end
                end)
            end
            if #self.values == 0 then
                local empty = U.label(
                    holder,
                    Locale.text(self.window, "NoOptions"),
                    T.Type.Description,
                    self.window.theme.TextMuted
                )
                Locale.bind(self.window, empty, "Text", "NoOptions")
            end
            self:_render()
            scroll:Update()
        end)
        return self
    end
    U.connect(self.bag, self.trigger.Activated, function()
        if self.state.Open then
            self:Close()
        else
            self:Open()
        end
    end)
    self:Set(config.Default or (multi and {} or self.values[1]), true)
    return self:_ready()
end
function SubTab:AddDropdown(config)
    return Components.dropdown(self, config, false)
end
function SubTab:AddMultiDropdown(config)
    return Components.dropdown(self, config, true)
end

function SubTab:AddColorPicker(config)
    config = config or {}
    assert(config.Default == nil or typeof(config.Default) == "Color3", "Neron ColorPicker Default expects Color3")
    local self = Components.row(self, config, "ColorPicker")
    self.alpha = math.clamp(U.finite(config.Alpha, 1), 0, 1)
    self.hasAlpha = config.Alpha ~= nil
    self.swatch = Components.circle(self.lane, T.Geometry.Swatch, Color3.new(1, 1, 1))
    self.window.bindings[self.swatch] = nil
    self.swatch.Position = UDim2.new(1, -T.Geometry.Swatch / 2, 0.5, 0)
    self.trigger = U.button(self.lane, {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, 8, 0.5, 0),
        Size = UDim2.fromOffset(34, 34),
        ZIndex = self.lane.ZIndex + 3,
    })
    function self:renderVisual()
        if not self.value then
            return
        end
        self.swatch.BackgroundColor3 = self.value
        self.swatch.BackgroundTransparency = (
            self.state.Disabled or (self.inlineOwner and self.inlineOwner.state.Disabled)
        )
                and 0.65
            or 1 - self.alpha
        if self.picker then
            local p = self.picker
            p.sv.BackgroundColor3 = Color3.fromHSV(self.hue, 1, 1)
            p.svHandle.Position = UDim2.fromScale(self.saturation, 1 - self.brightness)
            p.hueHandle.Position = UDim2.fromScale(self.hue, 0.5)
            if p.alpha then
                p.alpha.BackgroundColor3 = self.value
                p.alphaHandle.Position = UDim2.fromScale(self.alpha, 0.5)
            end
        end
    end
    function self:Set(color, silent)
        assert(typeof(color) == "Color3", "Neron ColorPicker:Set expects Color3")
        local hue, sat, val = color:ToHSV()
        self.hue = hue
        self.saturation = sat
        self.brightness = val
        return self:_commit(color, silent)
    end
    function self:SetAlpha(alpha, silent)
        if self.destroyed then
            return self
        end
        alpha = math.clamp(U.finite(alpha, 1), 0, 1)
        local changed = self.alpha ~= alpha
        self.alpha = alpha
        return self:_commit(self.value, silent, changed)
    end
    function self:GetAlpha()
        return self.alpha
    end
    function self:Open()
        if not self:_usable() then
            return self
        end
        local width = T.Geometry.PickerWidth
        local height = 8 + T.Geometry.PickerSV + 16 + T.Geometry.PickerRail + (self.hasAlpha and 24 or 0) + 8
        self.window.overlay:Open(self, self.trigger, width, height, function(group, bag)
            local w = self.window
            local function canStart(event)
                local active = w.overlay.active
                return self:_usable()
                    and self.state.Open
                    and active
                    and active.owner == self
                    and active.group == group
                    and w.input:CanStart(event)
            end
            local railWidth = width - 16
            local sv = U.button(group, {
                Position = UDim2.fromOffset(8, 8),
                Size = UDim2.fromOffset(railWidth, T.Geometry.PickerSV),
                BackgroundTransparency = 0,
                ZIndex = group.ZIndex + 1,
            })
            U.corner(sv, 2)
            local white = U.frame(sv, {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 0,
                ZIndex = sv.ZIndex + 1,
            }, w)
            U.new("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(1, 1),
                }),
            }, white)
            local black = U.frame(sv, {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = 0,
                ZIndex = sv.ZIndex + 2,
            }, w)
            w.bindings[white] = nil
            w.bindings[black] = nil
            U.new("UIGradient", {
                Rotation = 90,
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(1, 0),
                }),
            }, black)
            local marker = U.frame(
                sv,
                { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), ZIndex = sv.ZIndex + 3 },
                w
            )
            U.corner(marker, 100)
            U.stroke(marker, Color3.new(1, 1, 1), 1)
            local hue = U.button(group, {
                Position = UDim2.fromOffset(8, 8 + T.Geometry.PickerSV + 16),
                Size = UDim2.fromOffset(railWidth, T.Geometry.PickerRail),
                BackgroundTransparency = 0,
                BackgroundColor3 = Color3.new(1, 1, 1),
                ZIndex = group.ZIndex + 1,
            })
            U.corner(hue, 2)
            w.bindings[hue] = nil
            local spectrum = {}
            for i = 0, 6 do
                table.insert(spectrum, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
            end
            U.new("UIGradient", { Color = ColorSequence.new(spectrum) }, hue)
            local hueHandle = U.frame(hue, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(4, 12),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 0,
                ZIndex = hue.ZIndex + 3,
            }, w)
            U.corner(hueHandle, 1)
            local p = { sv = sv, svHandle = marker, hueHandle = hueHandle }
            self.picker = p
            if self.hasAlpha then
                local alpha = U.button(group, {
                    Position = UDim2.fromOffset(8, 8 + T.Geometry.PickerSV + 40),
                    Size = UDim2.fromOffset(railWidth, T.Geometry.PickerRail),
                    BackgroundTransparency = 0,
                    ZIndex = group.ZIndex + 1,
                })
                U.corner(alpha, 2)
                U.new("UIGradient", {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(1, 0),
                    }),
                }, alpha)
                local backing = U.frame(group, {
                    Position = alpha.Position,
                    Size = alpha.Size,
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Color3.fromRGB(90, 90, 90),
                    ZIndex = group.ZIndex,
                }, w)
                for i = 0, 19 do
                    U.frame(backing, {
                        Position = UDim2.new(i / 20, 0, 0, i % 2 * 4),
                        Size = UDim2.new(1 / 20, 0, 0, 4),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Color3.fromRGB(135, 135, 135),
                        ZIndex = backing.ZIndex,
                    }, w)
                end
                p.alpha = alpha
                p.alphaHandle = U.frame(alpha, {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Size = UDim2.fromOffset(4, 12),
                    BackgroundTransparency = 0,
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    ZIndex = alpha.ZIndex + 3,
                }, w)
                U.corner(p.alphaHandle, 1)
                U.connect(bag, alpha.InputBegan, function(event)
                    if not canStart(event) then
                        return
                    end
                    w.input:Start(self, event, function(point)
                        self:SetAlpha((point.X - alpha.AbsolutePosition.X) / math.max(1, alpha.AbsoluteSize.X))
                    end)
                end)
            end
            local function applyHSV(h, s, v)
                self.hue = h
                self.saturation = s
                self.brightness = v
                -- Preserve hue at gray/black: ToHSV() would discard the user's selected hue.
                self:_commit(Color3.fromHSV(h, s, v), false)
            end
            U.connect(bag, sv.InputBegan, function(event)
                if not canStart(event) then
                    return
                end
                w.input:Start(self, event, function(point)
                    local x = math.clamp((point.X - sv.AbsolutePosition.X) / math.max(1, sv.AbsoluteSize.X), 0, 1)
                    local y = math.clamp((point.Y - sv.AbsolutePosition.Y) / math.max(1, sv.AbsoluteSize.Y), 0, 1)
                    applyHSV(self.hue, x, 1 - y)
                end)
            end)
            U.connect(bag, hue.InputBegan, function(event)
                if not canStart(event) then
                    return
                end
                w.input:Start(self, event, function(point)
                    applyHSV(
                        math.clamp((point.X - hue.AbsolutePosition.X) / math.max(1, hue.AbsoluteSize.X), 0, 1),
                        self.saturation,
                        self.brightness
                    )
                end)
            end)
            bag:Add(function()
                if self.picker == p then
                    self.picker = nil
                end
            end)
            self:_render()
        end)
        return self
    end
    U.connect(self.bag, self.trigger.Activated, function()
        if self.state.Open then
            self:Close()
        else
            self:Open()
        end
    end)
    self:Set(config.Default or Color3.fromRGB(70, 177, 245), true)
    return self:_ready()
end

function SubTab:AddTextbox(config)
    config = config or {}
    assert(config.Numeric == nil or type(config.Numeric) == "boolean", "Neron Textbox Numeric expects boolean")
    local self = Components.row(self, config, "Textbox")
    self.numeric = config.Numeric == true
    self.box = U.new("TextBox", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.fromScale(1, 0.5),
        Size = UDim2.fromOffset(152, 30),
        Text = "",
        PlaceholderText = Locale.source(self.window, config.Placeholder or "", config.PlaceholderKey, config.Localize),
        PlaceholderColor3 = self.window.theme.TextMuted,
        TextSize = T.Type.Value,
        TextColor3 = self.window.theme.TextPrimary,
        Font = Enum.Font.GothamMedium,
        ClearTextOnFocus = config.ClearOnFocus == true,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 0.60,
        BackgroundColor3 = self.window.theme.InputBackground,
        ZIndex = self.lane.ZIndex + 1,
    }, self.lane)
    U.corner(self.box, T.Radius.Input)
    U.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 26) }, self.box)
    self.edit = Icons.make(self.box, "pencil", 10, self.window.theme.TextPrimary, self.window)
    self.edit.Position = UDim2.new(1, -20, 0.5, -5)
    U.bind(self.window, self.box, "BackgroundColor3", "InputBackground")
    U.bind(self.window, self.box, "PlaceholderColor3", "TextMuted")
    self.focusStroke = U.stroke(self.box, self.window.theme.BorderStrong, 1)
    self.focusStroke.Transparency = 1
    local function truncate(text)
        local max = math.max(0, math.floor(U.finite(config.MaxLength, 4096)))
        local ok, offset = pcall(utf8.offset, text, max + 1)
        if ok and offset then
            return text:sub(1, offset - 1)
        elseif not ok then
            return text:sub(1, max)
        end
        return text
    end
    function self:sanitizeNumeric(value)
        local text = truncate(tostring(value or ""))
        local out, decimal, sign = {}, false, false
        for i = 1, #text do
            local ch = text:sub(i, i)
            if ch:match("%d") then
                out[#out + 1] = ch
            elseif ch == "." and not decimal then
                decimal = true
                out[#out + 1] = ch
            elseif ch == "-" and #out == 0 and not sign then
                sign = true
                out[#out + 1] = ch
            end
        end
        return table.concat(out)
    end
    function self:normalize(value)
        local text = truncate(tostring(value or ""))
        if not self.numeric then
            return text
        end
        text = self:sanitizeNumeric(text)
        if text == "" then
            return ""
        end
        local number = U.finite(text, nil)
        if not number then
            return tostring(self.value or "")
        end
        return tostring(number)
    end
    function self:renderVisual()
        if self.value ~= nil and not self.state.Focused and self.box.Text ~= self.value then
            self.writing = true
            self.box.Text = self.value
            self.writing = false
        end
        self.box.TextEditable = not self.state.Disabled and Dependency.available(self)
        self.box.TextColor3 = self.state.Disabled and self.window.theme.TextDisabled or self.window.theme.TextPrimary
        Icons.color(self.edit, self.box.TextColor3)
        self.window.motion:To(self.focusStroke, T.Motion.Micro, { Transparency = self.state.Focused and 0.15 or 1 })
        self.window.motion:To(
            self.box,
            T.Motion.Micro,
            { BackgroundTransparency = self.state.Focused and 0.05 or 0.60 }
        )
    end
    function self:Set(value, silent)
        if self.destroyed then
            return self
        end
        self.editStart = nil
        value = self:normalize(value)
        if self.box.Text ~= value then
            self.writing = true
            self.box.Text = value
            self.writing = false
        end
        return self:_commit(value, silent)
    end
    function self:Focus()
        if self:_usable() then
            self.box:CaptureFocus()
        end
        return self
    end
    U.connect(self.bag, self.box.Focused, function()
        if not self:_usable() then
            self.box:ReleaseFocus()
            return
        end
        self.state.Focused = true
        self:_render()
    end)
    U.connect(self.bag, self.box.FocusLost, function()
        self.state.Focused = false
        local previous = self.editStart
        self.editStart = nil
        self:Set(self.box.Text, config.Live ~= true)
        if config.Live ~= true and previous ~= nil and previous ~= self.value then
            self:_emit()
        end
        self:_render()
    end)
    U.connect(self.bag, self.box:GetPropertyChangedSignal("Text"), function()
        if self.writing or self.destroyed then
            return
        end
        local text = self.numeric and self:sanitizeNumeric(self.box.Text) or self:normalize(self.box.Text)
        if text ~= self.box.Text then
            self.writing = true
            self.box.Text = text
            self.writing = false
        end
        if not self.numeric or text == "" or U.finite(text, nil) ~= nil then
            if config.Live ~= true and self.editStart == nil then
                self.editStart = self.value
            end
            -- Non-Live edits still update canonical state; only callback delivery waits for FocusLost.
            self:_commit(text, config.Live ~= true)
        end
    end)
    self:Set(config.Default or "", true)
    return self:_ready()
end
function SubTab:AddButton(config)
    config = config or {}
    local self = Components.row(self, config, "Button")
    local full = config.Inline ~= true
    self.action = U.button(full and self.row or self.lane, {
        Name = "Action",
        AnchorPoint = full and Vector2.new(0, 0.5) or Vector2.new(1, 0.5),
        Position = full and UDim2.new(0, 0, 0.5, 0) or UDim2.fromScale(1, 0.5),
        Size = full and UDim2.new(1, 0, 0, T.Geometry.Button) or UDim2.fromOffset(142, 30),
        ZIndex = self.lane.ZIndex + 3,
    })
    U.corner(self.action, T.Radius.Button)
    self.actionLabel = U.label(
        self.action,
        Locale.source(self.window, config.Text or self.name, config.TextKey or config.LocaleKey, config.Localize),
        T.Type.Value,
        self.window.theme.TextMuted,
        { TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamMedium }
    )
    function self:layoutVisual()
        if full then
            self.row.Size = UDim2.new(1, 0, 0, T.Geometry.Row)
            self.label.Visible = false
            self.desc.Visible = false
            self.separator.Visible = false
        end
    end
    self:_layout()
    function self:renderVisual()
        local s = self.state
        local w = self.window
        local active = (config.Primary == true or s.Hovered or s.Focused) and not s.Disabled
        local color = s.Disabled and w.theme.InputBackground
            or (s.Pressed and w.theme.AccentPressed or (active and w.theme.Accent or w.theme.RowBackground))
        w.motion:To(self.action, T.Motion.Micro, { BackgroundColor3 = color, BackgroundTransparency = 0 })
        self.actionLabel.TextColor3 = s.Disabled and w.theme.TextDisabled
            or (active and w.theme.ButtonText or (self.page.system and w.theme.SystemText or w.theme.TextMuted))
    end
    function self:Press()
        if self:_usable() then
            self:_emit()
        end
        return self
    end
    function self:SetText(text)
        if not self.destroyed then
            self.config.Text = tostring(text)
            Locale.refreshOwner(self)
            self.actionLabel.Text =
                Locale.source(self.window, self.config.Text, self.config.TextKey, self.config.Localize)
        end
        return self
    end
    U.connect(self.bag, self.action.MouseEnter, function()
        self.state.Hovered = true
        self:_render()
    end)
    U.connect(self.bag, self.action.MouseLeave, function()
        self.state.Hovered = false
        self.state.Pressed = false
        self:_render()
    end)
    U.connect(self.bag, self.action.InputBegan, function(event)
        if U.primary(event) and self:_usable() then
            self.state.Pressed = true
            self.window.pressed[self] = event
            self:_render()
        end
    end)
    U.connect(self.bag, self.action.InputEnded, function(event)
        if U.primary(event) then
            self.state.Pressed = false
            self:_render()
        end
    end)
    U.connect(self.bag, self.action.Activated, function()
        self.state.Pressed = false
        self:Press()
        self:_render()
    end)
    self:_render()
    return self
end
function Components.info(page, config, kind)
    if type(config) == "string" then
        config = { Name = config }
    end
    config = config or {}
    local self = Components.row(page, config, kind)
    self.lane.Visible = false
    function self:layoutVisual()
        self.label.Size = UDim2.new(1, -32, 0, 20)
        if self.window.compact and self.description ~= "" then
            self.row.Size = UDim2.new(1, 0, 0, math.max(T.Geometry.Row, 46 + self.desc.Size.Y.Offset))
        end
        if kind == "Section" then
            self.row.Size = UDim2.new(1, 0, 0, 32)
            self.label.Position = UDim2.fromOffset(16, 6)
            self.label.TextSize = T.Type.Category
            self.label.Font = Enum.Font.GothamBold
            self.separator.Visible = false
        elseif kind == "Separator" then
            self.row.Size = UDim2.new(1, 0, 0, 12)
            self.label.Visible = false
            self.desc.Visible = false
        end
    end
    function self:Set(text, silent)
        if self.destroyed then
            return self
        end
        if kind == "Paragraph" or kind == "Notice" then
            self.description = tostring(text or "")
            Locale.refreshOwner(self)
            self.window:_indexChanged()
        else
            self.name = tostring(text or "")
            Locale.refreshOwner(self)
        end
        self.window:_indexChanged()
        self:_layout()
        return self:_commit(tostring(text or ""), silent)
    end
    if kind == "Notice" then
        self.notice = U.frame(
            self.row,
            { Position = UDim2.fromOffset(0, 12), Size = UDim2.new(0, 2, 1, -24), ZIndex = self.row.ZIndex + 2 },
            self.window,
            config.Status or "Accent"
        )
    end
    self:_commit((kind == "Paragraph" or kind == "Notice") and self.description or self.name, true)
    self:_layout()
    return self
end
function SubTab:AddLabel(config)
    return Components.info(self, config, "Label")
end
function SubTab:AddParagraph(config)
    return Components.info(self, config, "Paragraph")
end
function SubTab:AddSeparator(config)
    return Components.info(self, config or {}, "Separator")
end
-- Ordinary Sections own retained controls, not a boolean or a loader. Their embedded
-- body shares the page's existing index/flags/profile/scroll ownership.
function Sections.Group:IsActive()
    local owner = self.owner
    return not self.destroyed
        and not owner.destroyed
        and not owner.state.Disabled
        and (not owner.dependentGroup or owner.dependentGroup:IsActive())
end
function Sections.Group:Layout()
    local c, w = self.owner, self.owner.window
    local description = c.displayDescription or c.description
    local inset = T.Geometry.LabelInset
    local iconWidth = self.icon and 28 or 0
    local width = math.max(80, c.row.AbsoluteSize.X / w.scale)
    local labelWidth = math.max(24, width - inset * 2 - iconWidth - 36)
    local described = description ~= "" or (self.showCount and self.promoted)
    local descriptionHeight = 0
    if self.promoted and description ~= "" then
        if self.measuredDescription ~= description or self.measuredWidth ~= labelWidth then
            self.measuredDescription, self.measuredWidth = description, labelWidth
            self.descriptionHeight = math.ceil(
                S.Text:GetTextSize(description, T.Type.Description, Enum.Font.Gotham, Vector2.new(labelWidth, 2000)).Y
            )
        end
        descriptionHeight = self.descriptionHeight
    end
    self.headerHeight = self.promoted
            and (described and math.max(T.Geometry.SectionDescriptionHeader, 36 + descriptionHeight) or T.Geometry.SectionHeader)
        or 32
    c.label.TextSize = self.promoted and T.Type.ElementTitle or T.Type.Category
    c.label.Font = Enum.Font.GothamBold
    c.label.Position =
        UDim2.fromOffset(inset + iconWidth, self.promoted and (described and 10 or self.headerHeight / 2 - 10) or 6)
    c.label.Size = UDim2.fromOffset(labelWidth, 20)
    c.desc.Visible = self.promoted and described
    c.desc.Position = UDim2.fromOffset(inset + iconWidth, 32)
    c.desc.Size = UDim2.fromOffset(labelWidth, math.max(16, self.headerHeight - 36))
    local count = #self.controls
    c.desc.Text = description ~= "" and description
        or string.format(Locale.text(w, count == 1 and "SectionItem" or "SectionItems"), count)
    self.header.Size = UDim2.new(1, 0, 0, self.headerHeight)
    self.headerHit.Size = UDim2.new(1, -44, 0, self.headerHeight)
    self.chevronButton.Visible = self.promoted and self.collapsible
    self.chevronButton.Size = UDim2.fromOffset(44, self.headerHeight)
    self.chevron.Position = UDim2.new(0.5, -5, 0.5, -5)
    if self.icon then
        self.icon.Visible = self.promoted
        self.icon.Position = UDim2.fromOffset(inset, self.headerHeight / 2 - 8)
    end
    self.row.Position = UDim2.fromOffset(0, self.headerHeight + 1)
    self.divider.Position = UDim2.fromOffset(inset, self.headerHeight)
    self.divider.Size = UDim2.new(1, -inset * 2, 0, 1)
    self.border.Enabled = self.promoted
    self.corner.CornerRadius = UDim.new(0, self.promoted and T.Radius.Section or T.Radius.Row)
end
function Sections.Group:_render(immediate)
    local c, w = self.owner, self.owner.window
    local disabled = c.state.Disabled or not self:IsActive()
    local duration = immediate and 0 or T.Motion.Micro
    local hover = self.hover or c.state.Highlight
    w.motion:To(
        c.row,
        duration,
        { BackgroundColor3 = self.promoted and w.theme.SurfaceSecondary or w.theme.RowBackground }
    )
    w.motion:To(self.header, duration, {
        BackgroundColor3 = c.state.Pressed and w.theme.RowPressed
            or (hover and w.theme.RowHover or w.theme.SurfaceSecondary),
        BackgroundTransparency = self.promoted and 0 or 1,
    })
    w.motion:To(c.label, duration, { TextColor3 = disabled and w.theme.TextDisabled or w.theme.TextPrimary })
    w.motion:To(c.desc, duration, { TextColor3 = disabled and w.theme.TextDisabled or w.theme.TextSecondary })
    self.border.Color = w.theme.BorderWeak
    self.border.Transparency = c.state.Highlight and 0 or 0.25
    Icons.color(
        self.chevron,
        disabled and w.theme.TextDisabled or (hover and w.theme.TextPrimary or w.theme.TextSecondary)
    )
    if self.icon then
        Icons.color(self.icon, disabled and w.theme.TextDisabled or w.theme.Accent)
    end
    w.motion:To(self.chevron, immediate and 0 or T.Motion.Fast, { Rotation = self.expanded and 180 or 0 })
end
function Sections.Group:Sync(immediate)
    if self.destroyed or self.owner.destroyed or self.syncing then
        return
    end
    self.syncing = true
    local c, w = self.owner, self.owner.window
    local ancestor = c.dependentGroup
    local active = self:IsActive()
    local shown = self.visible and c.state.Visible and self.expanded and (not ancestor or ancestor.shown)
    local changed = self.shown ~= shown or self.lastActive ~= active
    self.shown, self.lastActive = shown, active
    if changed and (not shown or not active) then
        if w.tooltip then
            w.tooltip:Cancel()
        end
        for _, child in ipairs(self.controls) do
            Dependency.cancel(child)
        end
    end
    local height = 0
    for _, child in ipairs(self.controls) do
        if not child.destroyed then
            if changed then
                child:_render()
            end
            if child.settingsGroup then
                child.settingsGroup:Sync(immediate)
            end
            if child.state.Visible and not child.inlineOwner then
                height += child.sectionGroup and child.sectionGroup.envelopeHeight or child.row.Size.Y.Offset
                if child.settingsGroup and not child.settingsGroup.embedded then
                    height += child.settingsGroup.targetHeight or 0
                end
            end
        end
    end
    self:Layout()
    self.body.Size = UDim2.new(1, 0, 0, height)
    self.row.Size = UDim2.new(1, 0, 0, height)
    self.divider.Visible = shown and height > 0 and self.promoted
    self.targetHeight = shown and height > 0 and (height + 1) or 0
    self.envelopeHeight = self.headerHeight + self.targetHeight
    local duration = immediate and 0 or T.Motion.Normal
    w.motion:To(c.row, duration, { Size = UDim2.new(1, 0, 0, self.envelopeHeight) })
    -- Clipping owns visibility. A stale delayed callback cannot resurrect/hide a reopened body.
    w.motion:To(self.row, duration, {
        GroupTransparency = shown and (active and 0 or T.Geometry.DependentDim) or 1,
    })
    self:_render(immediate)
    self.syncing = false
    c.page.scroll:Update()
    if ancestor and not ancestor.syncing then
        ancestor:Sync(immediate)
    end
end
function Sections.Group:Destroy()
    if self.destroyed then
        return
    end
    self.destroyed = true
    for i = #self.controls, 1, -1 do
        self.controls[i]:Destroy()
    end
    self.bag:Destroy()
    self.owner.settingsGroup = nil
end
function Sections:_layout()
    self.sectionGroup:Sync(self.applyOptions and self.applyOptions.Animate == false)
end
function Sections:_render()
    if not self.destroyed then
        self.sectionGroup:Sync(self.applyOptions and self.applyOptions.Animate == false)
    end
end
function Sections:GetControls()
    return self.destroyed and {} or self.sectionGroup:GetControls()
end
function Sections:IsExpanded()
    return not self.destroyed and self.sectionGroup.expanded
end
function Sections:SetExpanded(value)
    if not self.destroyed and self.sectionGroup.collapsible then
        self.sectionGroup.expanded = value == true
        self.sectionGroup:Sync()
    end
    return self
end
function Sections:Expand()
    return self:SetExpanded(true)
end
function Sections:Collapse()
    return self:SetExpanded(false)
end
function Sections:ToggleExpanded()
    return self:SetExpanded(not self:IsExpanded())
end
function Sections:SetCollapsible(value)
    if not self.destroyed then
        self.sectionGroup.promoted = true
        self.sectionGroup.collapsible = value == true
        if not self.sectionGroup.collapsible then
            self.sectionGroup.expanded = true
        end
        self.sectionGroup:Sync()
    end
    return self
end
function Sections:IsCollapsible()
    return not self.destroyed and self.sectionGroup.collapsible
end
function Sections:SetDescription(text)
    if not self.destroyed and tostring(text or "") ~= "" then
        self.sectionGroup.promoted = true
    end
    return Control.SetDescription(self, text)
end
function SubTab:AddSection(config)
    if type(config) == "string" then
        config = { Name = config }
    end
    config = config or {}
    assert(type(config) == "table" and not config.InlineWith, "Neron Section expects a standalone config or name")
    local c = Components.info(self, config, "Section")
    local w = c.window
    local group = setmetatable({
        owner = c,
        controls = {},
        bag = Maid.new(w.motion),
        section = true,
        embedded = true,
        visible = true,
        expanded = config.Collapsible == false or config.Expanded ~= false,
        collapsible = config.Collapsible ~= false,
        showCount = config.ShowCount ~= false,
        promoted = config.Icon ~= nil
            or config.Description ~= nil
            or config.Expanded ~= nil
            or config.Collapsible ~= nil,
        shown = false,
    }, Sections.Group)
    c.sectionGroup, c.settingsGroup = group, group
    setmetatable(c, Sections)
    c.lane.Visible, c.separator.Visible = false, false
    c.row.ClipsDescendants = true
    group.corner = c.row:FindFirstChildOfClass("UICorner")
    group.border = U.stroke(c.row, w.theme.BorderWeak)
    group.border.Transparency = 0.25
    group.header = U.frame(c.row, { Name = "SectionHeader", ZIndex = c.row.ZIndex }, w, "SurfaceSecondary")
    U.corner(group.header, T.Radius.Section)
    -- Header text stays above its surface; only the header hitbox toggles the Section.
    c.label.ZIndex, c.desc.ZIndex = c.row.ZIndex + 2, c.row.ZIndex + 2
    group.chevronButton = U.button(c.row, {
        Name = "SectionHeaderHitbox",
        Size = UDim2.new(1, 0, 0, T.Geometry.SectionHeader),
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.fromScale(1, 0),
        ZIndex = c.row.ZIndex + 3,
    })
    group.chevron = Icons.make(group.chevronButton, "chevron", 10, w.theme.TextSecondary, w)
    group.row = U.new("CanvasGroup", {
        Name = "SectionContent",
        Size = UDim2.new(1, 0, 0, 0),
        ClipsDescendants = true,
        GroupTransparency = 0,
        ZIndex = c.row.ZIndex + 1,
    }, c.row)
    group.body = U.frame(group.row, { Name = "Elements", Size = UDim2.new(1, 0, 0, 0), ZIndex = group.row.ZIndex }, w)
    group.layout =
        U.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, group.body)
    group.divider = U.frame(c.row, { Name = "SectionDivider", ZIndex = c.row.ZIndex + 2 }, w, "Separator")
    if config.Icon then
        group.icon = Icons.make(c.row, config.Icon, 16, w.theme.Accent, w)
        group.icon.ZIndex = c.row.ZIndex + 2
    end
    -- One header-sized hit area gives touch a safe target without hijacking child clicks.
    group.headerHit =
        U.button(c.row, { Name = "SectionTitleHitbox", Size = UDim2.new(1, -44, 0, 44), ZIndex = c.row.ZIndex + 3 })
    for _, hit in ipairs({ group.headerHit, group.chevronButton }) do
        Tooltip.bind(w, c, hit, group.bag, function()
            return c.displayTooltip or c.displayDescription or c.description
        end, function()
            return c:_available() and group.promoted
        end)
        U.connect(group.bag, hit.Activated, function()
            if c:_usable() and group.promoted and group.collapsible then
                c:ToggleExpanded()
            end
        end)
        U.connect(group.bag, hit.MouseEnter, function()
            group.hover = true
            group:_render()
        end)
        U.connect(group.bag, hit.MouseLeave, function()
            group.hover = false
            c.state.Pressed = false
            group:_render()
        end)
        U.connect(group.bag, hit.InputBegan, function(event)
            if U.primary(event) and c:_usable() then
                c.state.Pressed = true
                w.pressed[c] = event
                group:_render()
            end
        end)
        U.connect(group.bag, hit.InputEnded, function(event)
            if U.primary(event) then
                c.state.Pressed = false
                group:_render()
            end
        end)
    end
    U.connect(group.bag, group.layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
        group:Sync()
    end)
    U.connect(group.bag, c.row:GetPropertyChangedSignal("Size"), function()
        c.page.scroll:Update()
    end)
    group:Sync(true)
    return c
end
function SubTab:AddSectionHeader(config)
    return Components.info(self, config, "Section")
end
function SubTab:AddNotice(config)
    return Components.info(self, config, "Notice")
end

function Window:_indexChanged()
    if self.destroyed or not self.searchOpen or self.indexRefresh then
        return
    end
    self.indexRefresh = self.bag:After(0, function()
        self.indexRefresh = nil
        if self.searchOpen then
            self:_searchResults(self.searchBox.Text)
        end
    end, true)
end
function Window:_searchResults(query)
    if self.destroyed then
        return
    end
    if self.searchResultsBag then
        self.searchResultsBag:Destroy()
    end
    local bag = Maid.new(self.motion)
    self.searchResultsBag = bag
    query = tostring(query or ""):lower():match("^%s*(.-)%s*$")
    local hits = 0
    if query ~= "" then
        for _, control in ipairs(self.index) do
            local page, tab = control.page, control.page.tab
            local keywords = control.config.Keywords
            if type(keywords) == "table" then
                keywords = table.concat(keywords, " ")
            end
            local haystack = (
                tab.name
                .. " "
                .. page.name
                .. " "
                .. control.name
                .. " "
                .. control.description
                .. " "
                .. tostring(keywords or "")
                .. " "
                .. (tab.displayName or tab.name)
                .. " "
                .. (page.displayName or page.name)
                .. " "
                .. (control.displayName or control.name)
                .. " "
                .. (control.displayDescription or control.description)
                .. " "
                .. Dependency.location(control)
                .. " "
                .. Dependency.location(control, true)
            ):lower()
            local match = true
            for word in query:gmatch("%S+") do
                if not haystack:find(word, 1, true) then
                    match = false
                    break
                end
            end
            if
                match
                and Dependency.searchable(control)
                and control.state.Visible
                and not control.destroyed
                and page.visible
                and not page.disabled
                and tab.visible
                and not tab.disabled
                and control.kind ~= "Separator"
            then
                hits += 1
                local row = U.button(self.searchScroll.frame, {
                    Name = "Result",
                    Size = UDim2.new(1, -8, 0, control.description ~= "" and 76 or 64),
                    LayoutOrder = hits,
                    BackgroundTransparency = 0,
                    BackgroundColor3 = self.theme.RowBackground,
                    ZIndex = T.Z.Search + 3,
                })
                bag:Add(row)
                U.label(row, control.displayName or control.name, T.Type.ElementTitle, self.theme.TextPrimary, {
                    Position = UDim2.fromOffset(16, 12),
                    Size = UDim2.new(1, -32, 0, 20),
                    Font = Enum.Font.GothamMedium,
                })
                U.label(
                    row,
                    Dependency.location(control),
                    T.Type.Description,
                    self.theme.TextMuted,
                    { Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 18) }
                )
                U.frame(
                    row,
                    { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), ZIndex = row.ZIndex },
                    self,
                    "Separator"
                )
                U.connect(bag, row.MouseEnter, function()
                    self.motion:To(row, T.Motion.Micro, { BackgroundColor3 = self.theme.RowHover })
                end)
                U.connect(bag, row.MouseLeave, function()
                    self.motion:To(row, T.Motion.Micro, { BackgroundColor3 = self.theme.RowBackground })
                end)
                U.connect(bag, row.Activated, function()
                    if
                        control.destroyed
                        or not Dependency.searchable(control)
                        or not self.searchOpen
                        or not control.state.Visible
                        or not page.visible
                        or page.disabled
                        or not tab.visible
                        or tab.disabled
                    then
                        return
                    end
                    self:CloseSearch(true)
                    tab:Select()
                    page:Select()
                    local target = Dependency.target(control)
                    target.bag:After(0, function()
                        if
                            control.destroyed
                            or target.destroyed
                            or page.destroyed
                            or self.destroyed
                            or not control.state.Visible
                            or self.activeTab ~= tab
                            or tab.activeSub ~= page
                        then
                            return
                        end
                        local sf = page.scroll.frame
                        page.scroll:Update()
                        local y = (target.row.AbsolutePosition.Y - sf.AbsolutePosition.Y) / self.scale
                            + sf.CanvasPosition.Y
                        sf.CanvasPosition = Vector2.new(0, math.clamp(y - 8, 0, page.scroll.maximum))
                        if target.highlightCancel then
                            target.bag:Remove(target.highlightCancel, true)
                        end
                        target.state.Highlight = true
                        target:_render()
                        target.highlightCancel = target.bag:After(0.6, function()
                            target.highlightCancel = nil
                            target.state.Highlight = false
                            target:_render()
                        end)
                    end, true)
                end)
            end
        end
    end
    self.searchEmpty.Visible = hits == 0
    self.searchScroll:Update()
end
function Window:OpenSearch()
    if self.settingsOpen then
        self:CloseSettings(true)
    end
    if not self.searchEnabled or not self:_canNavigate() then
        return self
    end
    self.overlay:Close(true)
    self.input:Cancel()
    U.focusRelease(self)
    self.searchGeneration = (self.searchGeneration or 0) + 1
    if self.searchCancel then
        self.bag:Remove(self.searchCancel, true)
        self.searchCancel = nil
    end
    self.searchOpen = true
    self.searchPanel.Visible = true
    self:_dimState(true, 0.32)
    self.motion:To(self.searchPanel, T.Motion.Structural, { GroupTransparency = 0 })
    self.searchBox.Text = ""
    self:_searchResults("")
    self.searchBox:CaptureFocus()
    return self
end
function Window:CloseSearch(immediate)
    if not self.searchOpen then
        if immediate then
            if self.searchCancel then
                self.bag:Remove(self.searchCancel, true)
                self.searchCancel = nil
            end
            self.motion:To(self.searchPanel, 0, { GroupTransparency = 1 })
            self.searchPanel.Visible = false
            if not self.overlay.active then
                self:_dimState(false, 1, true)
            end
        end
        return self
    end
    self.searchOpen = false
    self.searchGeneration = (self.searchGeneration or 0) + 1
    local generation = self.searchGeneration
    self.searchBox:ReleaseFocus()
    self.motion:To(self.searchPanel, immediate and 0 or T.Motion.Fast, { GroupTransparency = 1 })
    if immediate then
        self.searchPanel.Visible = false
    else
        self.searchCancel = self.bag:After(T.Motion.Fast, function()
            if self.searchGeneration == generation and not self.searchOpen then
                self.searchPanel.Visible = false
            end
            self.searchCancel = nil
        end)
    end
    self:_dimState(false, 1, immediate)
    return self
end
function Window:SetSearchEnabled(value)
    self.searchEnabled = value == true
    if self.searchPreference and not self.searchPreference.destroyed then
        self.searchPreference:Set(self.searchEnabled, true)
    end
    self.searchButton.Visible = self.searchEnabled
    if not self.searchEnabled then
        self:CloseSearch()
    end
    return self
end
function Window:GetFlag(flag)
    return U.copy(self.Flags[flag])
end
function Window:SetFlag(flag, value, silent)
    local control = self.flagOwners[flag]
    if control and control.Set then
        control:Set(value, silent)
    end
    return self
end
function Library:RegisterIcon(name, asset)
    assert(
        type(name) == "string" and (type(asset) == "number" or type(asset) == "string"),
        "Neron icon expects name and asset id"
    )
    self.Icons[name] = asset
    return self
end
-- Hover/hold hints are non-modal. One pending timer and one tooltip per window.
function Tooltip.blocked(w, owner)
    return w.tooltip and w.tooltip.suppressed[owner] == true
end
function Tooltip.init(w, config)
    local self = setmetatable({ w = w, suppressed = setmetatable({}, { __mode = "k" }) }, { __index = Tooltip })
    w.tooltip, w.tooltipsEnabled = self, config.Tooltips ~= false
    w.bag:Add(function()
        self:Cancel()
    end)
end
function Tooltip:Hide()
    if self.pending then
        self.pending.bag:Destroy()
        self.pending = nil
    end
    if self.active then
        self.active.bag:Destroy()
        self.active = nil
    end
end
function Tooltip:Cancel()
    self:Hide()
    if self.touch then
        self.suppressed[self.touch.entry.owner] = nil
        self.touch = nil
    end
end
function Tooltip:valid(entry)
    local w = self.w
    return w.tooltipsEnabled
        and not w.destroyed
        and w.visible
        and entry.object.Parent
        and not entry.bag.dead
        and not w.searchOpen
        and not w.overlay.active
        and not w.confirmation
        and not w.transfer
        and not w.input.capture
        and not S.Input:GetFocusedTextBox()
        and entry.usable()
end
function Tooltip:Place()
    local a = self.active
    if not a then
        return
    end
    local w = self.w
    local view = w.stage.AbsoluteSize
    local p = a.entry.object.AbsolutePosition - w.stage.AbsolutePosition
    local sz = a.entry.object.AbsoluteSize
    local width, height = a.width * w.scale, a.height * w.scale
    local x = math.clamp(p.X, 8, math.max(8, view.X - width - 8))
    local y = p.Y + sz.Y + 6 * w.scale
    if y + height > view.Y - 8 then
        y = p.Y - height - 6 * w.scale
    end
    a.holder.Position = UDim2.fromOffset(x, math.clamp(y, 8, math.max(8, view.Y - height - 8)))
end
function Tooltip:Show(entry)
    if not self:valid(entry) then
        return
    end
    local ok, text = pcall(entry.text)
    if not ok or type(text) ~= "string" or text == "" then
        return
    end
    self:Hide()
    local w, bag = self.w, Maid.new(self.w.motion)
    local width = math.min(280, math.max(100, w.stage.AbsoluteSize.X / w.scale - 16))
    local bounds = S.Text:GetTextSize(text, T.Type.Value, Enum.Font.Gotham, Vector2.new(width - 24, 1000))
    width = math.max(80, math.min(width, bounds.X + 24))
    local height = math.min(164, math.max(32, bounds.Y + 20))
    local holder = U.frame(
        w.stage,
        { Name = "TooltipLayer", Size = UDim2.fromOffset(width * w.scale, height * w.scale), ZIndex = T.Z.Tooltip },
        w
    )
    bag:Add(holder)
    local panel = U.new("CanvasGroup", {
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        GroupTransparency = 1,
        ZIndex = T.Z.Tooltip,
    }, holder)
    U.new("UIScale", { Scale = w.scale }, panel)
    U.corner(panel, T.Radius.Popover)
    local edge = U.stroke(panel, w.theme.SurfaceEdge, 1)
    edge.Transparency = 0.55
    U.bind(w, edge, "Color", "SurfaceEdge")
    U.bind(w, panel, "BackgroundColor3", "PopoverBackground")
    local label = U.label(panel, text, T.Type.Value, w.theme.SystemText, {
        Position = UDim2.fromOffset(12, 10),
        Size = UDim2.new(1, -24, 1, -20),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
    })
    U.bind(w, label, "TextColor3", "SystemText")
    self.active =
        { entry = entry, bag = bag, holder = holder, panel = panel, label = label, width = width, height = height }
    self:Place()
    w.motion:To(panel, T.Motion.Micro, { GroupTransparency = 0 })
    U.connect(bag, entry.object:GetPropertyChangedSignal("AbsolutePosition"), function()
        self:Place()
    end)
end
function Tooltip:Pend(entry, touch)
    if not self:valid(entry) then
        return
    end
    self:Cancel()
    if touch then
        self.touch = { entry = entry, input = touch, start = U.point(touch) }
    end
    local bag = Maid.new(self.w.motion)
    self.pending = { entry = entry, bag = bag }
    bag:After(touch and 0.55 or 0.35, function()
        if self.pending and self.pending.entry == entry then
            self:Show(entry)
            if touch and self.active and self.touch then
                self.suppressed[entry.owner] = true
            end
        end
    end)
end
function Tooltip:Changed(event)
    if self.touch and event == self.touch.input and (U.point(event) - self.touch.start).Magnitude > 10 then
        self:Hide()
    end
end
function Tooltip:Ended(event)
    local touch = self.touch
    if touch and event == touch.input then
        self:Hide()
        self.touch = nil
        touch.entry.bag:After(0.20, function()
            self.suppressed[touch.entry.owner] = nil
        end)
    end
end
function Tooltip.bind(w, owner, object, bag, text, usable)
    local entry = { owner = owner, object = object, bag = bag, text = text, usable = usable }
    U.connect(bag, object.MouseEnter, function()
        w.tooltip:Pend(entry)
    end)
    U.connect(bag, object.MouseLeave, function()
        if
            (w.tooltip.pending and w.tooltip.pending.entry == entry)
            or (w.tooltip.active and w.tooltip.active.entry == entry)
        then
            w.tooltip:Hide()
        end
    end)
    U.connect(bag, object.InputBegan, function(event)
        if event.UserInputType == Enum.UserInputType.Touch then
            w.tooltip:Pend(entry, event)
        end
    end)
    bag:Add(function()
        if
            (w.tooltip.pending and w.tooltip.pending.entry == entry)
            or (w.tooltip.active and w.tooltip.active.entry == entry)
            or (w.tooltip.touch and w.tooltip.touch.entry == entry)
        then
            w.tooltip:Cancel()
        end
        w.tooltip.suppressed[owner] = nil
    end)
end
function Window:SetTooltipsEnabled(value)
    if self.destroyed then
        return self
    end
    self.tooltipsEnabled = value == true
    if not self.tooltipsEnabled then
        self.tooltip:Cancel()
    end
    if self.tooltipPreference then
        self.tooltipPreference:Set(self.tooltipsEnabled, true)
    end
    return self
end
function Control:SetTooltip(text)
    self.tooltipText = tostring(text or "")
    Locale.refreshOwner(self)
    if not self.destroyed then
        self.window.tooltip:Cancel()
    end
    return self
end
function Tab:SetTooltip(text)
    self.tooltipText = tostring(text or "")
    Locale.refreshOwner(self)
    if not self.destroyed then
        self.window.tooltip:Cancel()
    end
    return self
end
function SubTab:SetTooltip(text)
    self.tooltipText = tostring(text or "")
    Locale.refreshOwner(self)
    if not self.destroyed then
        self.window.tooltip:Cancel()
    end
    return self
end

-- Window geometry is presentation, never a game profile or entitlement.
function Geometry.dimensions(value)
    local x, y
    if typeof(value) == "Vector2" then
        x, y = value.X, value.Y
    elseif typeof(value) == "UDim2" and value.X.Scale == 0 and value.Y.Scale == 0 then
        x, y = value.X.Offset, value.Y.Offset
    elseif type(value) == "table" then
        x, y = value[1] or value.Width, value[2] or value.Height
    end
    if type(x) ~= "number" or type(y) ~= "number" or not U.finite(x) or not U.finite(y) or x <= 0 or y <= 0 then
        return nil
    end
    return Vector2.new(math.floor(x + 0.5), math.floor(y + 0.5))
end
function Geometry.layout(w)
    Radial.refresh(w)
    if not w.resizeGrip then
        return
    end
    w.resizeGrip.Visible = w.resizeEnabled
        and w.visible
        and not w.settingsOpen
        and not w.searchOpen
        and not w.confirmation
        and not w.transfer
        and not w.overlay.active
end
function Geometry.record(w, force)
    if w.destroyed or not w.persistence or (not force and not w.rememberSize and not w.rememberPosition) then
        return
    end
    Library.geometryPrefs = Library.geometryPrefs or {}
    local view = w.stage.AbsoluteSize
    Library.geometryPrefs[w.id] = {
        rememberSize = w.rememberSize,
        rememberPosition = w.rememberPosition,
        size = w.rememberSize and { w.baseWidth, w.baseHeight } or nil,
        position = w.rememberPosition and {
            math.clamp(w.root.Position.X.Offset / math.max(1, view.X), 0, 1),
            math.clamp(w.root.Position.Y.Offset / math.max(1, view.Y), 0, 1),
        } or nil,
    }
    local ids = {}
    for id in pairs(Library.geometryPrefs) do
        table.insert(ids, id)
    end
    table.sort(ids)
    while #ids > 64 do
        local id = table.remove(ids, 1)
        if id ~= w.id then
            Library.geometryPrefs[id] = nil
        else
            table.insert(ids, id)
        end
    end
    if w.geometryCancel then
        w.bag:Remove(w.geometryCancel, true)
    end
    w.geometryCancel = w.bag:After(0.30, function()
        w.geometryCancel = nil
        Geometry.flush(w)
    end)
end
function Geometry.flush(w)
    local contents, failure = w.persistence.store:Read("Neron/End/Theme.json")
    if not contents and failure == "InvalidJSON" then
        return false, failure
    end
    local data = contents and Storage.decode(contents) or nil
    if data and data.schemaVersion ~= 0 and data.schemaVersion ~= 1 then
        return false, "InvalidJSON"
    end
    local overrides = {}
    for token, color in pairs(w.themeOverrides) do
        overrides[token] = Presentation.colorData(color)
    end
    data = data
        or {
            theme = w.themeName,
            language = w.language,
            overrides = overrides,
            accent = w.customAccent and Presentation.colorData(w.customAccent),
        }
    data.schemaVersion, data.windows = 1, Library.geometryPrefs or {}
    return w.persistence.store:Write("Neron/End/Theme.json", data)
end
function Geometry.restore(w, prefs, config)
    Library.geometryPrefs = Library.geometryPrefs or {}
    local count = 0
    for id, record in pairs(type(prefs.windows) == "table" and prefs.windows or {}) do
        count += 1
        if count > 64 then
            break
        end
        if type(id) == "string" and #id <= 128 and type(record) == "table" and not Library.geometryPrefs[id] then
            local size = Geometry.dimensions(record.size)
            local pos = record.position
            local valid = type(pos) == "table"
                and type(pos[1]) == "number"
                and type(pos[2]) == "number"
                and U.finite(pos[1])
                and U.finite(pos[2])
            Library.geometryPrefs[id] = {
                rememberSize = record.rememberSize == true,
                rememberPosition = record.rememberPosition == true,
                size = size and { size.X, size.Y } or nil,
                position = valid and { math.clamp(pos[1], 0, 1), math.clamp(pos[2], 0, 1) } or nil,
            }
        end
    end
    local record = Library.geometryPrefs[w.id]
    if not record then
        return
    end
    -- Explicit constructor sizing wins over remembered geometry, including false (automatic).
    local size = config.ManualSize == nil and config.Size == nil and w.rememberSize and Geometry.dimensions(record.size)
    if size then
        w.baseWidth = math.clamp(size.X, w.minimumSize.X, w.maximumSize.X)
        w.baseHeight = math.clamp(size.Y, w.minimumSize.Y, w.maximumSize.Y)
        w.manualSize = true
        w.defaultDesktopSize = false
    end
    if w.rememberPosition and record.position then
        local view = w.stage.AbsoluteSize
        w.root.Position = UDim2.fromOffset(record.position[1] * view.X, record.position[2] * view.Y)
    end
    w:_responsive()
end
function Geometry.apply(w, size, capture)
    if w.destroyed then
        return false, "WindowDestroyed"
    end
    size = Geometry.dimensions(size)
    if not size then
        return false, "Invalid window dimensions"
    end
    w.baseWidth, w.baseHeight =
        math.clamp(size.X, w.minimumSize.X, w.maximumSize.X), math.clamp(size.Y, w.minimumSize.Y, w.maximumSize.Y)
    w.manualSize = true
    w.defaultDesktopSize = false
    w:_responsive(capture)
    if not capture then
        Geometry.record(w)
    end
    return true
end
function Window:SetSize(size)
    return Geometry.apply(self, size)
end
function Window:GetSize()
    return Vector2.new(self.baseWidth, self.baseHeight)
end
function Window:SetPosition(position)
    if self.destroyed or typeof(position) ~= "Vector2" or not U.finite(position.X) or not U.finite(position.Y) then
        return false, "Invalid window position"
    end
    self.root.Position = UDim2.fromOffset(position.X, position.Y)
    self:_responsive()
    Geometry.record(self)
    return true
end
function Window:GetPosition()
    return Vector2.new(self.root.Position.X.Offset, self.root.Position.Y.Offset)
end
function Window:SetResizable(value)
    if self.destroyed then
        return self
    end
    self.resizeEnabled = value == true
    if not self.resizeEnabled then
        self.input:Cancel(self.resizeOwner)
    end
    if self.resizePreference then
        self.resizePreference:Set(self.resizeEnabled, true)
    end
    self:_responsive()
    return self
end
function Window:SetRememberSize(value)
    if self.destroyed then
        return self
    end
    self.rememberSize = value == true
    if self.rememberSizePreference then
        self.rememberSizePreference:Set(self.rememberSize, true)
    end
    Geometry.record(self, true)
    return self
end
function Window:SetRememberPosition(value)
    if self.destroyed then
        return self
    end
    self.rememberPosition = value == true
    if self.rememberPositionPreference then
        self.rememberPositionPreference:Set(self.rememberPosition, true)
    end
    Geometry.record(self, true)
    return self
end
function Geometry.init(w, config)
    w.minimumSize = Geometry.dimensions(config.MinSize) or Vector2.new(320, 320)
    w.maximumSize = Geometry.dimensions(config.MaxSize)
        or Vector2.new(math.max(2048, w.baseWidth, w.minimumSize.X), math.max(1440, w.baseHeight, w.minimumSize.Y))
    w.baseWidth = math.clamp(w.baseWidth, w.minimumSize.X, w.maximumSize.X)
    w.baseHeight = math.clamp(w.baseHeight, w.minimumSize.Y, w.maximumSize.Y)
    w.resizeEnabled, w.rememberSize, w.rememberPosition =
        config.Resizable ~= false, config.RememberSize == true, config.RememberPosition == true
    w.resizeGrip = U.button(w.root, {
        Name = "ResizeGrip",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.fromScale(1, 1),
        Size = UDim2.fromOffset(44, 44),
        ZIndex = 15,
    })
    local glyph =
        U.frame(w.resizeGrip, { Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -19, 1, -19), ZIndex = 16 }, w)
    Icons.line(glyph, 0.22, 0.82, 0.82, 0.22, w.theme.TextMuted)
    Icons.line(glyph, 0.51, 0.82, 0.82, 0.51, w.theme.TextMuted)
    local owner = { state = { Hovered = false, Pressed = false } }
    w.resizeOwner = owner
    function owner:_render()
        Icons.color(
            glyph,
            self.state.Pressed and w.theme.Accent or (self.state.Hovered and w.theme.TextSecondary or w.theme.TextMuted)
        )
    end
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[w.resizeGrip] = owner
    w.bag:Add(function()
        w.systemRenders[w.resizeGrip] = nil
        w.input:Cancel(owner)
    end)
    U.connect(w.bag, w.resizeGrip.MouseEnter, function()
        owner.state.Hovered = true
        owner:_render()
    end)
    U.connect(w.bag, w.resizeGrip.MouseLeave, function()
        owner.state.Hovered = false
        owner:_render()
    end)
    U.connect(w.bag, w.resizeGrip.InputBegan, function(event)
        if not U.primary(event) or not w.resizeGrip.Visible or not w.input:CanStart(event) then
            return
        end
        local start, size, scale = U.point(event), w.root.Size, w.scale
        local view = w.stage.AbsoluteSize
        local p = w.root.AbsolutePosition - w.stage.AbsolutePosition
        local left, top = math.max(8, p.X), math.max(12, p.Y)
        local maxX =
            math.max(w.minimumSize.X, math.min(w.maximumSize.X, (view.X - left - 8) / scale, (view.X - 16) / scale))
        local maxY =
            math.max(w.minimumSize.Y, math.min(w.maximumSize.Y, (view.Y - top - 12) / scale, (view.Y - 24) / scale))
        owner.state.Pressed = true
        owner:_render()
        w.input:Start(owner, event, function(point)
            local x = math.clamp(size.X.Offset + (point.X - start.X) / scale, w.minimumSize.X, maxX)
            local y = math.clamp(size.Y.Offset + (point.Y - start.Y) / scale, w.minimumSize.Y, maxY)
            Geometry.apply(w, Vector2.new(x, y), true)
            w.root.Position =
                UDim2.fromOffset(left + w.root.Size.X.Offset * w.scale / 2, top + w.root.Size.Y.Offset * w.scale / 2)
        end, function()
            owner.state.Pressed = false
            owner:_render()
            Geometry.record(w)
        end)
    end)
    Tooltip.bind(w, owner, w.resizeGrip, w.bag, function()
        return w:Translate("DragToResize")
    end, function()
        return w.resizeGrip.Visible
    end)
    owner:_render()
    Geometry.layout(w)
end

-- Premium is supplied by the consumer's validation service; never inferred or saved as entitlement.
function Premium.normalize(data)
    if data == nil then
        return {}
    end
    if type(data) ~= "table" or (data.Active ~= nil and type(data.Active) ~= "boolean") then
        return nil
    end
    local expiry = data.ExpiresAt
    if expiry ~= nil and (type(expiry) ~= "number" or not U.finite(expiry) or expiry <= 0 or expiry > 253402300799) then
        return nil
    end
    if data.Plan ~= nil and (type(data.Plan) ~= "string" or #data.Plan > 80) then
        return nil
    end
    return { Active = data.Active, ExpiresAt = expiry and math.floor(expiry), Plan = data.Plan }
end
function Window:GetPremiumStatus()
    local data = self.premiumData or {}
    local known = data.Active ~= nil
    local expired = data.Active == true and data.ExpiresAt ~= nil and data.ExpiresAt <= os.time()
    return {
        Status = not known and "NotVerified" or (expired and "Expired" or (data.Active and "Active" or "Inactive")),
        Active = data.Active == true and not expired,
        Known = known,
        ExpiresAt = data.ExpiresAt,
        Plan = data.Plan,
    }
end
function Premium.refresh(w)
    if w.destroyed or not w.premiumStatusRow then
        return
    end
    local data = w:GetPremiumStatus()
    local theme = w.theme
    w.premiumStatusRow:_commit(w:Translate(data.Status), true)
    w.premiumStatusRow.valueLabel.Text = w:Translate(data.Status)
    w.premiumStatusRow.valueLabel.TextColor3 = data.Active and theme.Success
        or (data.Status == "Expired" and theme.Warning or theme.TextSecondary)
    local expiry = w:Translate("NotProvided")
    if data.ExpiresAt then
        local ok, value = pcall(os.date, "!%Y-%m-%d %H:%M UTC", data.ExpiresAt)
        if ok then
            expiry = value
        end
    end
    w.premiumExpiryRow.valueLabel.Text = expiry
    w.premiumPlanRow.valueLabel.Text = data.Plan or w:Translate("NotProvided")
    w.premiumPlanRow:SetVisible(data.Plan ~= nil)
    w.premiumBuy:SetVisible(not data.Active and not (w.promotionDock and w.promotionDock.Root.Visible))
    Premium.refreshPromotions(w)
end
function Premium.schedule(w)
    if w.premiumCancel then
        w.bag:Remove(w.premiumCancel, true)
        w.premiumCancel = nil
    end
    local data = w:GetPremiumStatus()
    if data.Active and data.ExpiresAt then
        w.premiumCancel = w.bag:After(math.min(86400, data.ExpiresAt - os.time()), function()
            w.premiumCancel = nil
            Premium.refresh(w)
            Premium.schedule(w)
        end)
    end
end
function Window:SetPremiumStatus(data)
    if self.destroyed then
        return false, "WindowDestroyed"
    end
    local parsed = Premium.normalize(data)
    if not parsed then
        return false, "Invalid Premium status"
    end
    self.premiumData = parsed
    Premium.refresh(self)
    Premium.schedule(self)
    return true
end
function Premium.row(w, page, key)
    local control = Components.row(page, { Name = w:Translate(key), Persistent = false }, "PremiumInfo")
    w.systemControls[control] = { name = key }
    control.valueLabel = U.label(
        control.lane,
        "",
        11,
        w.theme.SystemText,
        { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Right }
    )
    U.bind(w, control.valueLabel, "TextColor3", "SystemText")
    function control:layoutVisual()
        local width = self.row.AbsoluteSize.X / w.scale
        local lane = math.max(72, (width - 32) * 0.58)
        self.row.Size = UDim2.new(1, 0, 0, 40)
        self.label.Position = UDim2.fromOffset(16, 10)
        self.label.Size = UDim2.fromOffset(math.max(30, width - lane - 44), 20)
        self.lane.Size = UDim2.fromOffset(lane, 40)
        self.lane.Position = UDim2.new(1, -16, 0, 0)
    end
    control:_layout()
    control:_render()
    return control
end
function Premium.copyLink(w, url)
    if w.destroyed or w.promotionCopyBusy then
        return false
    end
    w.promotionCopyBusy = true
    local copy = Storage.resolve("setclipboard") or Storage.resolve("toclipboard")
    local ok, result = false, nil
    if copy then
        ok, result = pcall(copy, url)
    end
    local copied = ok and result ~= false
    w.promotionCopyBusy = false
    if not w.destroyed then
        if copied then
            w:Notify("Copied")
        else
            w:Notify("ClipboardUnavailable", url)
        end
    end
    return copied
end
function Premium.copyPurchaseLink(w)
    return Premium.copyLink(w, "https://plak-hub.mysellauth.com/")
end
function Premium.copyDiscordLink(w)
    return Premium.copyLink(w, "https://dsc.gg/plak")
end

-- Shared native promotion surfaces: no entitlements, consumer Flags, HTTP or profile data.
function Premium.action(w, parent, bag, key, store, primary)
    local entry = { Key = key, Store = store }
    local button, label
    button = SettingsUI.button(w, parent, key, { Name = key, ZIndex = parent.ZIndex + 2 }, bag, function()
        if entry.Busy or w.promotionCopyBusy or (store and w:GetPremiumStatus().Active) then
            return
        end
        entry.Busy = true
        local copied = store and Premium.copyPurchaseLink(w) or not store and Premium.copyDiscordLink(w)
        entry.Busy = false
        if w.destroyed or not button.Parent then
            return
        end
        if entry.Timer then
            bag:Remove(entry.Timer, true)
        end
        entry.Feedback = copied and "Copied" or "CopyLinkFailed"
        Premium.refreshPromotions(w)
        entry.Timer = bag:After(1.4, function()
            entry.Timer, entry.Feedback = nil, nil
            Premium.refreshPromotions(w)
        end)
    end, primary)
    label = button:FindFirstChildOfClass("TextLabel")
    entry.Root, entry.Label = button, label
    w.promotionActions = w.promotionActions or {}
    w.promotionActions[entry] = true
    bag:Add(function()
        w.promotionActions[entry] = nil
    end)
    return button
end
function Premium.refreshPromotions(w)
    if w.destroyed then
        return
    end
    local active = w:GetPremiumStatus().Active
    for entry in pairs(w.promotionActions or {}) do
        if entry.Root.Parent then
            local disabled = entry.Store and active
            entry.Root:SetAttribute("NeronPromotionDisabled", disabled)
            entry.Root.Active, entry.Root.Selectable = not disabled, not disabled
            Locale.bind(w, entry.Label, "Text", disabled and "PremiumActive" or entry.Feedback or entry.Key)
            local renderer = w.systemRenders and w.systemRenders[entry.Root]
            if renderer then
                renderer:_render()
            end
        end
    end
end
function Premium.surface(w, parent, name)
    local root = U.frame(parent, {
        Name = name,
        ZIndex = parent.ZIndex + 1,
        ClipsDescendants = true,
    }, w, "SurfaceSecondary")
    U.corner(root, T.Radius.Window)
    local edge = U.stroke(root, w.theme.SurfaceEdge, 1)
    U.bind(w, edge, "Color", "SurfaceEdge")
    return root
end
function Premium.measure(w, label, width)
    width = math.max(1, width)
    w.promotionMeasures = w.promotionMeasures or setmetatable({}, { __mode = "k" })
    local cached = w.promotionMeasures[label]
    if
        cached
        and cached.Text == label.Text
        and cached.Width == width
        and cached.Size == label.TextSize
        and cached.Font == label.Font
    then
        return cached.Height
    end
    local height = math.ceil(S.Text:GetTextSize(label.Text, label.TextSize, label.Font, Vector2.new(width, 1000)).Y) + 4
    w.promotionMeasures[label] =
        { Text = label.Text, Width = width, Size = label.TextSize, Font = label.Font, Height = height }
    return height
end
function Premium.planCard(w, parent, bag, key, amount, period, caption, action, primary)
    local card = { Root = Premium.surface(w, parent, key) }
    card.Icon = Icons.make(card.Root, "key", 18, w.theme.Accent, w)
    card.Title = SettingsUI.text(w, card.Root, key, { Font = Enum.Font.GothamBold, TextSize = 16 }, "TextPrimary")
    card.Price = U.label(card.Root, amount, 34, w.theme.TextPrimary, { Font = Enum.Font.GothamBold })
    U.bind(w, card.Price, "TextColor3", "TextPrimary")
    card.Period = SettingsUI.text(w, card.Root, period)
    card.Caption = SettingsUI.text(w, card.Root, caption, { TextWrapped = true, TextTruncate = Enum.TextTruncate.None })
    card.Button = Premium.action(w, card.Root, bag, action, true, primary)
    function card:Layout(width, height, hit, captionHeight)
        self.Root.Size = UDim2.fromOffset(width, height)
        self.Icon.Position = UDim2.fromOffset(16, 18)
        self.Title.Position, self.Title.Size = UDim2.fromOffset(44, 14), UDim2.new(1, -60, 0, 26)
        self.Price.Position, self.Price.Size = UDim2.fromOffset(16, 46), UDim2.fromOffset(80, 48)
        self.Period.Position, self.Period.Size = UDim2.fromOffset(100, 64), UDim2.new(1, -116, 0, 24)
        self.Caption.Position, self.Caption.Size = UDim2.fromOffset(16, 98), UDim2.new(1, -32, 0, captionHeight)
        self.Button.Position, self.Button.Size = UDim2.fromOffset(16, height - hit - 16), UDim2.new(1, -32, 0, hit)
    end
    return card
end
function Premium.buildMembership(w, page)
    SettingsUI.heading(w, page, "Membership", "MembershipBody")
    local control = Components.row(page, { Name = "Membership", Persistent = false }, "Membership")
    local monthly = Premium.planCard(
        w,
        control.row,
        control.bag,
        "LicenseMonthly",
        "$5",
        "PerMonth",
        "MonthlyAccess",
        "BuyMonthly",
        false
    )
    local lifetime = Premium.planCard(
        w,
        control.row,
        control.bag,
        "LicenseLifetime",
        "$12",
        "OneTime",
        "LifetimeAccess",
        "BuyLifetime",
        true
    )
    local hint = SettingsUI.text(w, control.row, "PurchaseCopyHint", {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
    })
    local store = U.label(control.row, "plak-hub.mysellauth.com", 12, w.theme.SystemText)
    U.bind(w, store, "TextColor3", "SystemText")
    local community = Premium.surface(w, control.row, "PlakCommunity")
    local icon = Icons.make(community, "discord", 24, w.theme.Accent, w)
    local title = SettingsUI.text(w, community, "CommunityTitle", {
        Font = Enum.Font.GothamBold,
        TextSize = 17,
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
    }, "TextPrimary")
    local copy = SettingsUI.text(w, community, "CommunityBody", {
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
    })
    local join = Premium.action(w, community, control.bag, "JoinDiscord", false, false)
    local link = U.label(community, "dsc.gg/plak", 12, w.theme.SystemText)
    U.bind(w, link, "TextColor3", "SystemText")
    local inviteHint = SettingsUI.text(w, community, "CommunityCopyHint")
    function control:layoutVisual()
        local width = self.layoutWidth or self.row.AbsoluteSize.X / math.max(0.1, w.scale)
        local hit = math.max(44, math.ceil(44 / math.max(0.1, w.scale)))
        local stacked = width < 460
        local gap = 12
        local cardWidth = stacked and width or (width - gap) / 2
        local captionHeight = math.max(
            40,
            Premium.measure(w, monthly.Caption, cardWidth - 32),
            Premium.measure(w, lifetime.Caption, cardWidth - 32)
        )
        local cardHeight = 126 + captionHeight + hit
        monthly.Root.Position = UDim2.fromOffset(0, 0)
        lifetime.Root.Position = UDim2.fromOffset(stacked and 0 or cardWidth + gap, stacked and cardHeight + gap or 0)
        monthly:Layout(cardWidth, cardHeight, hit, captionHeight)
        lifetime:Layout(cardWidth, cardHeight, hit, captionHeight)
        local y = stacked and cardHeight * 2 + gap or cardHeight
        local hintHeight = math.max(36, Premium.measure(w, hint, width))
        hint.Position, hint.Size = UDim2.fromOffset(0, y + 12), UDim2.fromOffset(width, hintHeight)
        store.Position, store.Size = UDim2.fromOffset(0, y + hintHeight + 18), UDim2.fromOffset(width, 20)
        y = y + hintHeight + 54
        local wideCommunity = width >= 600
        local titleHeight = math.max(30, Premium.measure(w, title, width - (wideCommunity and 280 or 68)))
        local copyY = math.max(48, titleHeight + 24)
        local copyHeight = math.max(42, Premium.measure(w, copy, width - (wideCommunity and 252 or 32)))
        local joinY = wideCommunity and 24 or copyY + copyHeight + 12
        local bottomY = joinY + hit + 6
        local compactLink = width < 360
        local ch = math.max(copyY + copyHeight + 20, bottomY + ((compactLink or wideCommunity) and 48 or 32))
        community.Position, community.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(width, ch)
        icon.Position = UDim2.fromOffset(16, 17)
        title.Position, title.Size =
            UDim2.fromOffset(52, 12), UDim2.new(1, -(wideCommunity and 280 or 68), 0, titleHeight)
        copy.Position, copy.Size =
            UDim2.fromOffset(16, copyY), UDim2.new(1, -(wideCommunity and 252 or 32), 0, copyHeight)
        join.Position = UDim2.fromOffset(wideCommunity and width - 196 or 16, joinY)
        join.Size = wideCommunity and UDim2.fromOffset(180, hit) or UDim2.new(1, -32, 0, hit)
        link.Position, link.Size =
            UDim2.fromOffset(wideCommunity and width - 196 or 16, bottomY), UDim2.fromOffset(100, 20)
        inviteHint.Position, inviteHint.Size =
            UDim2.fromOffset(
                wideCommunity and width - 196 or compactLink and 16 or 124,
                bottomY + ((compactLink or wideCommunity) and 20 or 0)
            ),
            wideCommunity and UDim2.fromOffset(180, 20) or UDim2.new(1, -(compactLink and 32 or 140), 0, 20)
        self.row.Size = UDim2.fromOffset(width, y + ch + 8)
        self.label.Visible, self.lane.Visible = false, false
    end
    function control:renderVisual()
        self.row.BackgroundTransparency = 1
    end
    w.membershipControl = control
    control:_layout()
    control:_render()
end
function Premium.buildDock(w)
    local dock = { Root = U.frame(w.settingsPanel, { Name = "GrowthDock", ZIndex = w.settingsBody.ZIndex + 1 }, w) }
    w.promotionDock = dock
    dock.License = Premium.surface(w, dock.Root, "LicensePromotion")
    dock.Community = Premium.surface(w, dock.Root, "DiscordPromotion")
    dock.Title = SettingsUI.text(w, dock.License, "PlakPremium", { Font = Enum.Font.GothamBold }, "TextPrimary")
    dock.Price = SettingsUI.text(w, dock.License, "LicensePrices")
    dock.Buy = Premium.action(w, dock.License, w.bag, "BuyLicense", true, true)
    dock.Store = U.label(dock.License, "plak-hub.mysellauth.com", 12, w.theme.SystemText)
    U.bind(w, dock.Store, "TextColor3", "SystemText")
    dock.CommunityTitle =
        SettingsUI.text(w, dock.Community, "PlakCommunity", { Font = Enum.Font.GothamBold }, "TextPrimary")
    dock.Invite = SettingsUI.text(w, dock.Community, "CommunityCopyHint")
    dock.Join = Premium.action(w, dock.Community, w.bag, "JoinDiscord", false, false)
    dock.DiscordLink = U.label(dock.Community, "dsc.gg/plak", 12, w.theme.SystemText)
    U.bind(w, dock.DiscordLink, "TextColor3", "SystemText")
    function dock:Layout(width, height, full, hit)
        local left = full and (width - 12) * 0.57 or (width - 8) / 2
        self.License.Position, self.License.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(left, height)
        self.Community.Position, self.Community.Size =
            UDim2.fromOffset(left + (full and 12 or 8), 0), UDim2.fromOffset(width - left - (full and 12 or 8), height)
        for _, label in ipairs({
            self.Title,
            self.Price,
            self.Store,
            self.CommunityTitle,
            self.Invite,
            self.DiscordLink,
        }) do
            label.Visible = full
        end
        self.License.BackgroundTransparency, self.Community.BackgroundTransparency = full and 0 or 1, full and 0 or 1
        self.Title.Position, self.Title.Size = UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 22)
        self.Price.Position, self.Price.Size = UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 24)
        self.Store.Position, self.Store.Size = UDim2.fromOffset(12, height - 24), UDim2.new(1, -24, 0, 20)
        self.DiscordLink.Position, self.DiscordLink.Size = UDim2.fromOffset(12, height - 24), UDim2.new(1, -24, 0, 20)
        self.CommunityTitle.Position, self.CommunityTitle.Size = UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 22)
        self.Invite.Position, self.Invite.Size = UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 24)
        for _, button in ipairs({ self.Buy, self.Join }) do
            button.Position = UDim2.fromOffset(full and 12 or 0, full and 64 or 0)
            button.Size = UDim2.new(1, full and -24 or 0, 0, hit)
        end
    end
end
function Premium.layoutDock(w, bodyX, bodyY, width, height)
    local dock = w.promotionDock
    if not dock then
        return 0
    end
    local hit = math.max(44, math.ceil(44 / math.max(0.1, w.scale)))
    local full = width >= 540 and height >= 400
    local dh = full and 96 + hit or hit
    dock.Root.Visible = w.settingsCategory ~= "Membership" and height >= dh + 92
    if dock.Root.Visible then
        dock.Root.Position, dock.Root.Size = UDim2.fromOffset(bodyX, bodyY + height - dh), UDim2.fromOffset(width, dh)
        dock:Layout(width, dh, full, hit)
    end
    return dock.Root.Visible and dh + 12 or 0
end
function Premium.build(w, page)
    SettingsUI.heading(w, page, "Premium", "PremiumBody")
    w.premiumStatusRow = Premium.row(w, page, "PremiumStatus")
    w.premiumExpiryRow = Premium.row(w, page, "PremiumExpiry")
    w.premiumPlanRow = Premium.row(w, page, "PremiumPlan")
    w.premiumBuy = SettingsUI.control(w, page, "AddButton", "BuyPremium", {
        Primary = true,
        Callback = function()
            if w.premiumPurchaseBusy or w:GetPremiumStatus().Active then
                return
            end
            Premium.copyPurchaseLink(w)
        end,
    })
    local press = w.premiumBuy.Press
    function w.premiumBuy:Press()
        if self.emitting or w.premiumPurchaseBusy then
            return self
        end
        return press(self)
    end
    Premium.refresh(w)
end

function Library:CreateWindow(config)
    config = config or {}
    assert(
        config.Filesystem == nil or type(config.Filesystem) == "table",
        "Neron Filesystem expects an API adapter table"
    )
    assert(
        config.OnBuyPremium == nil or type(config.OnBuyPremium) == "function",
        "Neron OnBuyPremium expects a function"
    )
    local manual = config.ManualSize
    local size
    if manual == true then
        size = Vector2.new(T.Geometry.ManualWidth, T.Geometry.ManualHeight)
    elseif manual == nil or manual == false then
        size = config.Size or Vector2.new(T.Geometry.Width, T.Geometry.Height)
    else
        size = manual
    end
    size = Geometry.dimensions(size)
    assert(size, "Neron ManualSize/Size expects Vector2, offset UDim2 or {width,height}")
    local minimum = config.MinSize and Geometry.dimensions(config.MinSize)
    local maximum = config.MaxSize and Geometry.dimensions(config.MaxSize)
    assert(
        config.MinSize == nil or (minimum and minimum.X >= 320 and minimum.Y >= 320),
        "Neron MinSize must be at least320x320"
    )
    assert(
        config.MaxSize == nil
            or (maximum and maximum.X >= (minimum and minimum.X or 320) and maximum.Y >= (minimum and minimum.Y or 320)),
        "Neron MaxSize must contain MinSize"
    )
    local baseWidth, baseHeight = size.X, size.Y
    assert(baseWidth >= 320 and baseHeight >= 320, "Neron window Size must be at least 320x320")
    assert(config.Accent == nil or typeof(config.Accent) == "Color3", "Neron window Accent expects Color3")
    local env = _G
    if type(getgenv) == "function" then
        local ok, value = pcall(getgenv)
        if ok and type(value) == "table" then
            env = value
        end
    end
    local registry = env.__NeronUiWindows
    if type(registry) ~= "table" then
        registry = {}
        pcall(function()
            env.__NeronUiWindows = registry
        end)
    end
    local id = tostring(config.Id or "Main"):gsub("[^%w_%-]", "_")
    local parent = config.Parent
    if not parent then
        local hui = env.gethui or gethui
        if type(hui) == "function" then
            local ok, value = pcall(hui)
            if ok then
                parent = value
            end
        end
        if not parent then
            local probe = Instance.new("Folder")
            local ok = pcall(function()
                probe.Parent = S.Core
            end)
            probe:Destroy()
            if ok then
                parent = S.Core
            else
                local player = S.Players.LocalPlayer
                assert(player, "NeronUi requires a client LocalPlayer")
                parent = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
            end
        end
    end
    assert(typeof(parent) == "Instance", "NeronUi needs an accessible GUI parent")
    if registry[id] and registry[id].Destroy then
        registry[id]:Destroy()
    end
    local name = "NeronUi_" .. id
    local old = parent:FindFirstChild(name)
    if old then
        local unload = old:FindFirstChild("NeronUnload")
        if unload and unload:IsA("BindableEvent") then
            unload:Fire()
        end
        old:Destroy()
    end
    local w = setmetatable({
        id = id,
        registry = registry,
        bag = Maid.new(),
        motion = Motion.new(),
        theme = table.clone(Theme),
        bindings = setmetatable({}, { __mode = "k" }),
        tabs = {},
        categories = {},
        categoryOrder = {},
        index = {},
        Flags = {},
        flagOwners = {},
        visible = config.Visible ~= false,
        scale = 1,
        pressed = setmetatable({}, { __mode = "k" }),
        name = tostring(config.Name or "NERON"),
        suffix = tostring(config.Suffix or "CORP."),
        searchEnabled = config.Search ~= false,
        manualSize = config.ManualSize ~= nil and config.ManualSize ~= false,
        defaultDesktopSize = (config.ManualSize == nil or config.ManualSize == false)
            and config.Size == nil
            and (not S.Input.TouchEnabled or (S.Input.KeyboardEnabled == true and S.Input.MouseEnabled == true)),
        onBuyPremium = config.OnBuyPremium,
    }, Window)
    w.bag.motion = w.motion
    registry[id] = w
    w.baseWidth = baseWidth
    w.baseHeight = baseHeight
    w.gui = U.new("ScreenGui", {
        Name = name,
        Enabled = w.visible,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = config.DisplayOrder or 50,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, parent)
    U.owners[w.gui] = w
    w.bag:Add(w.gui)
    local unload = U.new("BindableEvent", { Name = "NeronUnload" }, w.gui)
    U.connect(w.bag, unload.Event, function()
        w:Destroy()
    end)
    U.connect(w.bag, w.gui.Destroying, function()
        if not w.destroyed then
            w:Destroy()
        end
    end)
    w.stage = U.frame(w.gui, { Name = "Viewport", Size = UDim2.fromScale(1, 1), ZIndex = 1 }, w)
    w.root = U.new("CanvasGroup", {
        GroupTransparency = 0,
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.WindowBackground,
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(w.baseWidth, w.baseHeight),
        ClipsDescendants = true,
        ZIndex = T.Z.Shell,
    }, w.stage)
    U.bind(w, w.root, "BackgroundColor3", "WindowBackground")
    U.corner(w.root, T.Radius.Window)
    local edge = U.stroke(w.root, w.theme.SurfaceEdge, 1)
    edge.Transparency = 0.45
    U.bind(w, edge, "Color", "SurfaceEdge")
    w.uiScale = U.new("UIScale", { Scale = 1 }, w.root)
    w.content = U.frame(w.root, {
        Name = "Content",
        Position = UDim2.fromOffset(T.Geometry.Sidebar, 0),
        Size = UDim2.new(1, -T.Geometry.Sidebar, 1, 0),
        ClipsDescendants = true,
        ZIndex = T.Z.Content,
    }, w, "ContentBackground")
    w.sidebar = U.frame(
        w.root,
        { Name = "Sidebar", Size = UDim2.new(0, T.Geometry.Sidebar, 1, 0), ZIndex = T.Z.Shell + 1 },
        w,
        "SidebarBackground"
    )
    U.frame(
        w.sidebar,
        { Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = w.sidebar.ZIndex + 1 },
        w,
        "Separator"
    )
    w.brandIcon = Icons.make(w.sidebar, "brand", 24, w.theme.Accent, w)
    w.brandIcon.Position = UDim2.fromOffset(48, 20)
    w.brand = U.label(
        w.sidebar,
        w.name,
        T.Type.Brand,
        w.theme.TextPrimary,
        { Position = UDim2.fromOffset(82, 18), Size = UDim2.fromOffset(100, 28), Font = Enum.Font.GothamBold }
    )
    w.suffixLabel = U.label(
        w.sidebar,
        w.suffix,
        T.Type.Suffix,
        w.theme.TextSecondary,
        { Size = UDim2.fromOffset(45, 20), Font = Enum.Font.GothamBold }
    )
    U.bind(w, w.brand, "TextColor3", "TextPrimary")
    U.bind(w, w.suffixLabel, "TextColor3", "TextSecondary")
    w:_brandLayout()
    local sideHost = U.frame(
        w.sidebar,
        { Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 1, -112), ZIndex = w.sidebar.ZIndex + 1 },
        w
    )
    w.input = Input.new(w)
    w.overlay = Overlay.new(w)
    Tooltip.init(w, config)
    w.sidebarScroll = Scroll.make(w, sideHost, w.bag, 0, true)
    w.dragZone = U.button(w.content, { Name = "DragZone", Size = UDim2.new(1, -58, 0, 58), ZIndex = T.Z.Content + 5 })
    w.searchButton = U.button(w.content, {
        Name = "Search",
        Position = UDim2.new(1, -48, 0, 14),
        Size = UDim2.fromOffset(32, 32),
        ZIndex = T.Z.Content + 6,
        Visible = w.searchEnabled,
    })
    local searchIcon = Icons.make(w.searchButton, "search", 14, w.theme.TextSecondary, w)
    searchIcon.Position = UDim2.fromOffset(9, 9)
    w.menu = U.button(w.content, {
        Name = "Navigation",
        Position = UDim2.fromOffset(8, 12),
        Size = UDim2.fromOffset(32, 32),
        Visible = false,
        ZIndex = T.Z.Content + 6,
    })
    local menuIcon = Icons.make(w.menu, "menu", 16, w.theme.TextSecondary, w)
    menuIcon.Position = UDim2.fromOffset(8, 8)
    w.drawerShade = U.button(w.root, {
        Name = "DrawerShade",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 0.4,
        BackgroundColor3 = Color3.new(0, 0, 0),
        Visible = false,
        ZIndex = 11,
    })
    w.dim = U.button(w.root, {
        Name = "Deemphasis",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BackgroundColor3 = Color3.new(0, 0, 0),
        Visible = false,
        ZIndex = T.Z.Dim,
    })
    w.popoverLayer = U.frame(w.stage, { Name = "PopoverLayer", Size = UDim2.fromScale(1, 1), ZIndex = T.Z.Popover }, w)
    w.searchPanel = U.new("CanvasGroup", {
        Name = "SearchLayer",
        Position = UDim2.new(0, T.Geometry.SearchInset, 0, T.Geometry.Header),
        Size = UDim2.new(1, -T.Geometry.SearchInset * 2, 1, -T.Geometry.Header - 18),
        Visible = false,
        GroupTransparency = 1,
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        ZIndex = T.Z.Search,
        ClipsDescendants = true,
    }, w.root)
    U.corner(w.searchPanel, 3)
    w.searchBox = U.new("TextBox", {
        Name = "Query",
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -48, 0, 44),
        Text = "",
        PlaceholderText = "Search for your function",
        ClearTextOnFocus = false,
        TextSize = T.Type.Value,
        Font = Enum.Font.Gotham,
        TextColor3 = w.theme.TextPrimary,
        PlaceholderColor3 = w.theme.TextMuted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = T.Z.Search + 1,
    }, w.searchPanel)
    local searchGlyph = Icons.make(w.searchPanel, "search", 12, w.theme.TextMuted, w)
    searchGlyph.Position = UDim2.new(1, -26, 0, 16)
    U.frame(
        w.searchPanel,
        { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 1), ZIndex = T.Z.Search + 1 },
        w,
        "Separator"
    )
    local resultsHost = U.frame(
        w.searchPanel,
        { Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -56), ZIndex = T.Z.Search + 1 },
        w
    )
    w.searchScroll = Scroll.make(w, resultsHost, w.bag, 6, true)
    w.searchEmpty = U.frame(resultsHost, { Size = UDim2.fromScale(1, 1), ZIndex = T.Z.Search + 3 }, w)
    local emptyIcon = Icons.make(w.searchEmpty, "empty", 50, w.theme.TextDisabled, w)
    emptyIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    emptyIcon.Position = UDim2.fromScale(0.5, 0.4)
    U.label(w.searchEmpty, "No matching settings", T.Type.Description, w.theme.TextMuted, {
        Position = UDim2.new(0, 0, 0.4, 32),
        Size = UDim2.new(1, 0, 0, 18),
        TextXAlignment = Enum.TextXAlignment.Center,
    })
    U.connect(w.bag, w.searchButton.Activated, function()
        w:OpenSearch()
    end)
    U.connect(w.bag, w.searchBox:GetPropertyChangedSignal("Text"), function()
        if w.searchOpen then
            w:_searchResults(w.searchBox.Text)
        end
    end)
    U.connect(w.bag, w.menu.Activated, function()
        w:SetSidebarVisible(not w.sidebarOpen)
    end)
    U.connect(w.bag, w.drawerShade.Activated, function()
        w:SetSidebarVisible(false)
    end)
    U.connect(w.bag, w.dim.Activated, function()
        if w.settingsOpen then
            w:CloseSettings()
        elseif w.searchOpen then
            w:CloseSearch()
        else
            w.overlay:Close()
        end
    end)
    U.connect(w.bag, S.Input.InputBegan, function(event, processed)
        if w.destroyed or not w.visible then
            return
        end
        if event.KeyCode == Enum.KeyCode.Escape then
            if w.transfer then
                SettingsUI.dismissTransfer(w)
            elseif w.confirmation then
                SettingsUI.dismissConfirmation(w)
            elseif w.overlay.active then
                w.overlay:Close()
            elseif w.settingsOpen then
                w:CloseSettings()
            elseif w.searchOpen then
                w:CloseSearch()
            else
                w.overlay:Close()
            end
        elseif
            not processed
            and event.KeyCode == Enum.KeyCode.F
            and (S.Input:IsKeyDown(Enum.KeyCode.LeftControl) or S.Input:IsKeyDown(Enum.KeyCode.RightControl))
        then
            w:OpenSearch()
        elseif U.primary(event) then
            local a = w.overlay.active
            if a and not U.inside(a.holder, U.point(event)) and not U.inside(a.anchor, U.point(event)) then
                w.overlay:Close()
            end
        end
    end)
    if config.Draggable ~= false then
        local function drag(event)
            if not U.primary(event) or w.searchOpen or w.settingsOpen or w.overlay.active then
                return
            end
            local start = U.point(event)
            local center = w.root.Position
            w.input:Start(w, event, function(p)
                local view = w.stage.AbsoluteSize
                local size = w.root.AbsoluteSize
                local x = center.X.Offset + (p.X - start.X)
                local y = center.Y.Offset + (p.Y - start.Y)
                x = math.clamp(x, 48 - size.X * 0.5, view.X - 48 + size.X * 0.5)
                y = math.clamp(y, 16 + size.Y * 0.5, view.Y - 32 + size.Y * 0.5)
                w.root.Position = UDim2.fromOffset(x, y)
            end, function()
                Geometry.record(w)
            end)
        end
        U.connect(w.bag, w.dragZone.InputBegan, drag)
        local brandDrag =
            U.button(w.sidebar, { Name = "BrandDrag", Size = UDim2.new(1, 0, 0, 56), ZIndex = w.sidebar.ZIndex + 5 })
        U.connect(w.bag, brandDrag.InputBegan, drag)
    end
    U.connect(w.bag, w.stage:GetPropertyChangedSignal("AbsoluteSize"), function()
        w:_responsive()
    end)
    Geometry.init(w, config)
    w:_responsive()
    Presentation.init(w, config)
    Profiles.init(w, config)
    w.ControlRegistry = { ByFlag = w.flagOwners }
    w.premiumData = Premium.normalize(config.Premium) or {}
    Premium.schedule(w)
    SettingsUI.init(w, config)
    if config.Accent then
        w:SetAccent(config.Accent)
    end
    w:_createFloatingToggle(parent, config)
    w.constructed = true
    w.persistence:QueueReady()
    return w
end

-- Semantic presentation: bindings are weak, updates event-driven, state remains authoritative.
Presentation.themes = {
    ["Neron Dark"] = table.clone(Theme),
    Graphite = {
        WindowBackground = Color3.fromRGB(24, 25, 28),
        SidebarBackground = Color3.fromRGB(28, 29, 33),
        HeaderBackground = Color3.fromRGB(26, 27, 30),
        ContentBackground = Color3.fromRGB(23, 24, 27),
        RowBackground = Color3.fromRGB(28, 29, 33),
        RowHover = Color3.fromRGB(33, 35, 40),
        RowPressed = Color3.fromRGB(38, 40, 46),
        SurfaceSecondary = Color3.fromRGB(34, 36, 41),
        SurfaceSelected = Color3.fromRGB(40, 43, 49),
        PopoverBackground = Color3.fromRGB(29, 31, 36),
        InputBackground = Color3.fromRGB(34, 36, 42),
        Separator = Color3.fromRGB(43, 45, 51),
        BorderWeak = Color3.fromRGB(48, 51, 58),
        SurfaceEdge = Color3.fromRGB(55, 58, 66),
        BorderStrong = Color3.fromRGB(85, 92, 107),
        TextPrimary = Color3.fromRGB(226, 229, 235),
        TextSecondary = Color3.fromRGB(102, 106, 118),
        TextMuted = Color3.fromRGB(77, 82, 93),
        TextDisabled = Color3.fromRGB(54, 58, 67),
        SystemText = Color3.fromRGB(159, 166, 179),
        Accent = Color3.fromRGB(125, 149, 187),
        ToggleTrackOff = Color3.fromRGB(44, 48, 56),
        ToggleTrackOn = Color3.fromRGB(73, 96, 131),
        ToggleKnobOff = Color3.fromRGB(110, 120, 137),
        ToggleKnobOn = Color3.fromRGB(182, 207, 238),
        SliderTrack = Color3.fromRGB(39, 42, 48),
        SliderCore = Color3.fromRGB(37, 43, 53),
        DropdownBackground = Color3.fromRGB(32, 34, 39),
        DropdownHover = Color3.fromRGB(42, 45, 52),
        ButtonText = Color3.fromRGB(20, 26, 36),
    },
    OLED = {
        WindowBackground = Color3.fromRGB(0, 0, 0),
        SidebarBackground = Color3.fromRGB(5, 5, 7),
        ContentBackground = Color3.fromRGB(2, 2, 4),
        HeaderBackground = Color3.fromRGB(3, 3, 5),
        RowBackground = Color3.fromRGB(7, 7, 10),
        RowHover = Color3.fromRGB(13, 12, 18),
        RowPressed = Color3.fromRGB(18, 16, 24),
        SurfaceSecondary = Color3.fromRGB(12, 11, 17),
        SurfaceSelected = Color3.fromRGB(19, 16, 28),
        PopoverBackground = Color3.fromRGB(9, 8, 14),
        InputBackground = Color3.fromRGB(14, 12, 20),
        Separator = Color3.fromRGB(23, 21, 29),
        BorderWeak = Color3.fromRGB(28, 25, 35),
        SurfaceEdge = Color3.fromRGB(31, 28, 39),
        TextPrimary = Color3.fromRGB(231, 227, 240),
        TextSecondary = Color3.fromRGB(84, 79, 97),
        TextMuted = Color3.fromRGB(61, 56, 74),
        TextDisabled = Color3.fromRGB(39, 36, 47),
        SystemText = Color3.fromRGB(154, 145, 173),
        Accent = Color3.fromRGB(148, 125, 200),
        ToggleTrackOff = Color3.fromRGB(24, 20, 32),
        ToggleTrackOn = Color3.fromRGB(83, 64, 123),
        ToggleKnobOff = Color3.fromRGB(95, 83, 115),
        ToggleKnobOn = Color3.fromRGB(190, 166, 232),
        SliderTrack = Color3.fromRGB(16, 13, 22),
        SliderCore = Color3.fromRGB(24, 18, 36),
        DropdownBackground = Color3.fromRGB(12, 10, 17),
        DropdownHover = Color3.fromRGB(21, 17, 30),
    },
    Light = {
        AppBackground = Color3.fromRGB(223, 226, 232),
        WindowBackground = Color3.fromRGB(247, 248, 250),
        SidebarBackground = Color3.fromRGB(237, 239, 244),
        HeaderBackground = Color3.fromRGB(245, 246, 249),
        ContentBackground = Color3.fromRGB(244, 245, 248),
        RowBackground = Color3.fromRGB(249, 250, 252),
        RowHover = Color3.fromRGB(237, 235, 245),
        RowPressed = Color3.fromRGB(227, 224, 240),
        SurfaceSecondary = Color3.fromRGB(235, 237, 243),
        SurfaceSelected = Color3.fromRGB(226, 223, 239),
        PopoverBackground = Color3.fromRGB(251, 252, 254),
        InputBackground = Color3.fromRGB(230, 232, 239),
        Separator = Color3.fromRGB(218, 220, 228),
        BorderWeak = Color3.fromRGB(207, 210, 220),
        BorderStrong = Color3.fromRGB(139, 130, 175),
        SurfaceEdge = Color3.fromRGB(196, 200, 212),
        TextPrimary = Color3.fromRGB(30, 31, 41),
        TextSecondary = Color3.fromRGB(103, 106, 122),
        TextMuted = Color3.fromRGB(135, 138, 151),
        TextDisabled = Color3.fromRGB(177, 179, 190),
        SystemText = Color3.fromRGB(78, 82, 99),
        Accent = Color3.fromRGB(108, 94, 163),
        ToggleTrackOff = Color3.fromRGB(198, 200, 211),
        ToggleTrackOn = Color3.fromRGB(130, 114, 180),
        ToggleKnobOff = Color3.fromRGB(250, 251, 253),
        ToggleKnobOn = Color3.fromRGB(252, 250, 255),
        SliderTrack = Color3.fromRGB(216, 218, 230),
        SliderCore = Color3.fromRGB(226, 222, 239),
        DropdownBackground = Color3.fromRGB(234, 236, 242),
        DropdownHover = Color3.fromRGB(223, 224, 235),
        ButtonText = Color3.fromRGB(252, 250, 255),
        Success = Color3.fromRGB(39, 134, 80),
        Warning = Color3.fromRGB(155, 111, 30),
        Danger = Color3.fromRGB(179, 55, 65),
    },
}
-- Full semantic palettes: geometry, engine, and user-accent behavior stay unchanged.
-- AccentHover/Pressed/Muted and SliderFill/Knob mirror Presentation.colors defaults.
Presentation.themes.Abyss = {
    AppBackground = Color3.fromRGB(17, 22, 29),
    WindowBackground = Color3.fromRGB(12, 18, 25),
    SidebarBackground = Color3.fromRGB(15, 23, 32),
    ContentBackground = Color3.fromRGB(13, 20, 28),
    RowBackground = Color3.fromRGB(20, 29, 39),
    RowHover = Color3.fromRGB(26, 38, 50),
    PopoverBackground = Color3.fromRGB(18, 28, 38),
    InputBackground = Color3.fromRGB(11, 18, 26),
    Separator = Color3.fromRGB(35, 49, 62),
    BorderWeak = Color3.fromRGB(44, 60, 74),
    BorderStrong = Color3.fromRGB(86, 112, 130),
    TextPrimary = Color3.fromRGB(225, 234, 241),
    TextSecondary = Color3.fromRGB(148, 166, 180),
    TextMuted = Color3.fromRGB(105, 124, 139),
    TextDisabled = Color3.fromRGB(74, 91, 105),
    Accent = Color3.fromRGB(135, 188, 207),
    AccentHover = Color3.fromRGB(147, 195, 212),
    AccentPressed = Color3.fromRGB(105, 147, 161),
    AccentMuted = Color3.fromRGB(42, 59, 69),
    Success = Color3.fromRGB(130, 184, 157),
    Warning = Color3.fromRGB(212, 181, 126),
    Danger = Color3.fromRGB(215, 139, 148),
    HeaderBackground = Color3.fromRGB(17, 26, 36),
    RowPressed = Color3.fromRGB(33, 47, 61),
    SurfaceSecondary = Color3.fromRGB(22, 32, 43),
    SurfaceSelected = Color3.fromRGB(26, 49, 62),
    SurfaceEdge = Color3.fromRGB(43, 60, 74),
    ToggleTrackOff = Color3.fromRGB(38, 52, 66),
    ToggleTrackOn = Color3.fromRGB(54, 97, 116),
    ToggleKnobOff = Color3.fromRGB(144, 160, 176),
    ToggleKnobOn = Color3.fromRGB(204, 232, 240),
    SliderTrack = Color3.fromRGB(43, 59, 74),
    SliderFill = Color3.fromRGB(135, 188, 207),
    SliderKnob = Color3.fromRGB(135, 188, 207),
    SliderCore = Color3.fromRGB(24, 47, 58),
    DropdownBackground = Color3.fromRGB(22, 33, 45),
    DropdownHover = Color3.fromRGB(32, 48, 62),
    Overlay = Color3.fromRGB(2, 5, 9),
    Shadow = Color3.fromRGB(1, 4, 8),
    ButtonText = Color3.fromRGB(12, 25, 33),
    SystemText = Color3.fromRGB(174, 191, 204),
}
Presentation.themes.Ember = {
    AppBackground = Color3.fromRGB(31, 25, 22),
    WindowBackground = Color3.fromRGB(27, 22, 20),
    SidebarBackground = Color3.fromRGB(22, 19, 18),
    ContentBackground = Color3.fromRGB(30, 25, 23),
    RowBackground = Color3.fromRGB(37, 31, 28),
    RowHover = Color3.fromRGB(46, 38, 33),
    PopoverBackground = Color3.fromRGB(34, 27, 23),
    InputBackground = Color3.fromRGB(24, 20, 18),
    Separator = Color3.fromRGB(64, 50, 40),
    BorderWeak = Color3.fromRGB(77, 60, 48),
    BorderStrong = Color3.fromRGB(131, 99, 75),
    TextPrimary = Color3.fromRGB(244, 233, 219),
    TextSecondary = Color3.fromRGB(185, 164, 146),
    TextMuted = Color3.fromRGB(146, 123, 105),
    TextDisabled = Color3.fromRGB(108, 87, 73),
    Accent = Color3.fromRGB(224, 171, 124),
    AccentHover = Color3.fromRGB(227, 179, 137),
    AccentPressed = Color3.fromRGB(175, 133, 97),
    AccentMuted = Color3.fromRGB(74, 58, 45),
    Success = Color3.fromRGB(168, 187, 126),
    Warning = Color3.fromRGB(226, 190, 116),
    Danger = Color3.fromRGB(220, 139, 133),
    HeaderBackground = Color3.fromRGB(34, 28, 25),
    RowPressed = Color3.fromRGB(57, 45, 37),
    SurfaceSecondary = Color3.fromRGB(43, 35, 30),
    SurfaceSelected = Color3.fromRGB(68, 46, 32),
    SurfaceEdge = Color3.fromRGB(81, 63, 50),
    ToggleTrackOff = Color3.fromRGB(66, 53, 44),
    ToggleTrackOn = Color3.fromRGB(126, 81, 46),
    ToggleKnobOff = Color3.fromRGB(188, 167, 149),
    ToggleKnobOn = Color3.fromRGB(249, 217, 183),
    SliderTrack = Color3.fromRGB(78, 61, 48),
    SliderFill = Color3.fromRGB(224, 171, 124),
    SliderKnob = Color3.fromRGB(224, 171, 124),
    SliderCore = Color3.fromRGB(61, 39, 24),
    DropdownBackground = Color3.fromRGB(43, 34, 28),
    DropdownHover = Color3.fromRGB(59, 44, 34),
    Overlay = Color3.fromRGB(12, 7, 4),
    Shadow = Color3.fromRGB(8, 4, 2),
    ButtonText = Color3.fromRGB(39, 24, 14),
    SystemText = Color3.fromRGB(211, 190, 169),
}

Presentation.order = { "Neron Dark", "Graphite", "OLED", "Light", "Abyss", "Ember" }
function Presentation.colors(name, overrides, accent)
    local theme = table.clone(Theme)
    for token, value in pairs(Presentation.themes[name] or {}) do
        theme[token] = value
    end
    for token, value in pairs(overrides or {}) do
        if Theme[token] and typeof(value) == "Color3" then
            theme[token] = value
        end
    end
    local color = accent or theme.Accent
    theme.Accent = color
    theme.AccentHover = (not accent and overrides and overrides.AccentHover) or color:Lerp(Color3.new(1, 1, 1), 0.10)
    theme.AccentPressed = (not accent and overrides and overrides.AccentPressed)
        or color:Lerp(Color3.new(0, 0, 0), 0.22)
    theme.AccentMuted = (not accent and overrides and overrides.AccentMuted) or color:Lerp(theme.WindowBackground, 0.76)
    theme.SliderFill = accent or (overrides and overrides.SliderFill) or color
    theme.SliderKnob = accent or (overrides and overrides.SliderKnob) or color
    if accent then
        theme.ToggleTrackOn = color:Lerp(theme.WindowBackground, 0.68)
        theme.ToggleKnobOn = color:Lerp(Color3.new(1, 1, 1), 0.04)
    end
    return theme
end
function Presentation.apply(w)
    if w.destroyed then
        return
    end
    w.theme = Presentation.colors(w.themeName, w.themeOverrides, w.customAccent)
    for obj, bindings in pairs(w.bindings) do
        if obj.Parent then
            for property, token in pairs(bindings) do
                if obj[property] ~= w.theme[token] then
                    w.motion:Cancel(obj, property)
                    obj[property] = w.theme[token]
                end
            end
        else
            w.bindings[obj] = nil
        end
    end
    Icons.color(w.brandIcon, w.theme.Accent)
    for _, tab in ipairs(w.tabs) do
        tab:_render()
        for _, sub in ipairs(tab.subtabs) do
            sub:_render()
            for _, control in ipairs(sub.controls) do
                control:_render()
            end
        end
    end
    for _, page in pairs(w.settingsPages or {}) do
        for _, control in ipairs(page.controls) do
            control:_render()
        end
    end
    if w.searchOpen then
        w:_searchResults(w.searchBox.Text)
    end
    for button, owner in pairs(w.systemRenders or {}) do
        if button.Parent then
            owner:_render()
        else
            w.systemRenders[button] = nil
        end
    end
    if
        w.accentPreference
        and not w.accentPreference.destroyed
        and not U.equal(w.accentPreference.value, w.theme.Accent)
    then
        w.accentPreference:Set(w.theme.Accent, true)
    end
    if SettingsUI.refreshStyle then
        SettingsUI.refreshStyle(w)
    end
    if w.premiumData then
        Premium.refresh(w)
    end
end
function Presentation.remember(w)
    Library.themeName, Library.themeOverrides, Library.customAccent =
        w.themeName, table.clone(w.themeOverrides), w.customAccent
end
function Presentation.init(w, config)
    Library.windows = Library.windows or setmetatable({}, { __mode = "k" })
    Library.windows[w] = true
    w.themeName = Presentation.themes[config.Theme] and config.Theme or Library.themeName or "Neron Dark"
    w.themeOverrides = config.Theme == nil and table.clone(Library.themeOverrides or {}) or {}
    w.customAccent = config.Accent or (config.Theme == nil and Library.customAccent or nil)
    w.localeBindings = setmetatable({}, { __mode = "k" })
    w.localeOwners = setmetatable({}, { __mode = "k" })
    w.translations = Locale.copyTranslations(config.Translations)
    w.language = Locale.dictionaries[config.Language] and config.Language or Library.language or "English"
    Presentation.apply(w)
    Locale.enroll(w, w, config, "Window")
    Locale.bind(w, w.searchBox, "PlaceholderText", "Search")
    for _, obj in ipairs(w.searchEmpty:GetDescendants()) do
        if obj:IsA("TextLabel") then
            Locale.bind(w, obj, "Text", "NoMatches")
        end
    end
end
function Window:SetTheme(name, silent)
    if self.destroyed or not Presentation.themes[name] then
        return false, "Unknown theme"
    end
    self.themeName, self.themeOverrides, self.customAccent = name, {}, nil
    Presentation.remember(self)
    Presentation.apply(self)
    if not silent and self.persistence then
        self.persistence:QueuePresentation()
    end
    return true
end
function Window:GetTheme()
    return self.themeName
end
function Window:GetThemeTokens()
    return table.clone(self.theme)
end
function Library:SetTheme(name)
    if not Presentation.themes[name] then
        return false, "Unknown theme"
    end
    self.themeName, self.themeOverrides, self.customAccent = name, {}, nil
    for w in pairs(self.windows or {}) do
        w:SetTheme(name)
    end
    return true
end
function Library:GetTheme()
    return self.themeName or "Neron Dark"
end
function Library:GetThemes()
    return table.clone(Presentation.order)
end
function Presentation.colorData(color)
    return { color.R, color.G, color.B }
end
function Presentation.decodeColor(value)
    if typeof(value) == "Color3" then
        return value
    end
    if type(value) ~= "table" then
        return nil
    end
    local r, g, b = value[1] or value.r, value[2] or value.g, value[3] or value.b
    if
        type(r) ~= "number"
        or type(g) ~= "number"
        or type(b) ~= "number"
        or U.finite(r, nil) == nil
        or U.finite(g, nil) == nil
        or U.finite(b, nil) == nil
    then
        return nil
    end
    return Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(b, 0, 1))
end
function Window:ExportTheme()
    local values = {}
    for token, color in pairs(self.theme) do
        values[token] = Presentation.colorData(color)
    end
    return Storage.encode({ schemaVersion = 1, name = self.themeName, base = self.themeName, colors = values })
end
function Window:ImportTheme(json, silent)
    if self.destroyed then
        return false, "WindowDestroyed"
    end
    local data, err = Storage.decode(json)
    if not data then
        return false, err
    end
    if data.schemaVersion ~= 1 or type(data.colors) ~= "table" then
        return false, "Invalid theme schema"
    end
    local overrides, count = {}, 0
    for token, value in pairs(data.colors) do
        if Theme[token] then
            local color = Presentation.decodeColor(value)
            if not color then
                return false, "Invalid theme color: " .. token
            end
            overrides[token], count = color, count + 1
        end
    end
    if count == 0 then
        return false, "Theme contains no known colors"
    end
    self.themeName = Presentation.themes[data.base] and data.base or "Neron Dark"
    self.themeOverrides, self.customAccent = overrides, nil
    Presentation.remember(self)
    Presentation.apply(self)
    if not silent and self.persistence then
        self.persistence:QueuePresentation()
    end
    return true
end

-- System labels only. Consumer labels remain untouched unless explicitly bound by the consumer.
Locale.order = { "English", "Spanish", "Russian", "Portuguese", "French", "German", "Italian", "Turkish", "Indonesian" }
Locale.rows = {
    SpatialInspectorHint = {
        "Settings for this region",
        "Ajustes de esta zona",
        "Настройки этой области",
        "Ajustes desta região",
    },
    SpatialCharacter = { "Character", "Personaje", "Персонаж", "Personagem" },
    SpatialMap = { "Map", "Mapa", "Карта", "Mapa" },
    SpatialEquipment = { "Equipment", "Equipamiento", "Снаряжение", "Equipamento" },
    SpatialEnabled = { "Enabled", "Activado", "Включено", "Ativado" },
    SpatialPriority = { "Priority", "Prioridad", "Приоритет", "Prioridade" },
    SpatialRadius = { "Radius", "Radio", "Радиус", "Raio" },
    SpatialColor = { "Color", "Color", "Цвет", "Cor" },
    SpatialOpacity = { "Opacity", "Opacidad", "Непрозрачность", "Opacidade" },
    SpatialApplyAll = {
        "Apply to all regions",
        "Aplicar a todas las zonas",
        "Применить ко всем областям",
        "Aplicar a todas as regiões",
    },
    SpatialLocalHint = {
        "Changes affect the selected region only.",
        "Los cambios afectan solo a esta zona.",
        "Изменения только для выбранной области.",
        "Alterações apenas nesta região.",
    },
    SpatialTap = {
        "Tap a region to edit its settings.",
        "Toca una zona para editar sus ajustes.",
        "Нажмите на область для настройки.",
        "Toque em uma região para editar.",
    },
    SpatialReset = { "Reset selection", "Restablecer", "Сброс выбора", "Restaurar" },
    SpatialNoSelection = { "No selection", "Sin selección", "Нет выбора", "Sem seleção" },
    SpatialHead = { "Head", "Cabeza", "Голова", "Cabeça" },
    SpatialTorso = { "Torso", "Torso", "Торс", "Tronco" },
    SpatialHip = { "Hip", "Cadera", "Таз", "Quadril" },
    SpatialLeftUpperArm = { "Left upper arm", "Brazo izquierdo", "Левое плечо", "Braço esquerdo" },
    SpatialLeftForearm = {
        "Left forearm",
        "Antebrazo izquierdo",
        "Левое предплечье",
        "Antebraço esquerdo",
    },
    SpatialLeftHand = { "Left hand", "Mano izquierda", "Левая кисть", "Mão esquerda" },
    SpatialRightUpperArm = { "Right upper arm", "Brazo derecho", "Правое плечо", "Braço direito" },
    SpatialRightForearm = {
        "Right forearm",
        "Antebrazo derecho",
        "Правое предплечье",
        "Antebraço direito",
    },
    SpatialRightHand = { "Right hand", "Mano derecha", "Правая кисть", "Mão direita" },
    SpatialLeftThigh = { "Left thigh", "Muslo izquierdo", "Левое бедро", "Coxa esquerda" },
    SpatialLeftShin = { "Left shin", "Pierna izquierda", "Левая голень", "Perna esquerda" },
    SpatialLeftFoot = { "Left foot", "Pie izquierdo", "Левая стопа", "Pé esquerdo" },
    SpatialRightThigh = { "Right thigh", "Muslo derecho", "Правое бедро", "Coxa direita" },
    SpatialRightShin = { "Right shin", "Pierna derecha", "Правая голень", "Perna direita" },
    SpatialRightFoot = { "Right foot", "Pie derecho", "Правая стопа", "Pé direito" },
    SpatialNorth = { "North", "Norte", "Север", "Norte" },
    SpatialCourtyard = { "Courtyard", "Patio", "Двор", "Pátio" },
    SpatialWest = { "West", "Oeste", "Запад", "Oeste" },
    SpatialEast = { "East", "Este", "Восток", "Leste" },
    SpatialChest = { "Chest", "Pecho", "Грудь", "Peito" },
    SpatialLegs = { "Legs", "Piernas", "Ноги", "Pernas" },
    SpatialFeet = { "Feet", "Pies", "Стопы", "Pés" },
    SpatialAccessory = { "Accessory", "Accesorio", "Аксессуар", "Acessório" },
    SpatialWeapon = { "Weapon", "Arma", "Оружие", "Arma" },
    RadialOpen = { "Open wheel", "Abrir rueda", "Открыть меню", "Abrir roda" },
    RadialCancel = { "Cancel", "Cancelar", "Отмена", "Cancelar" },
    RadialHint = {
        "Hold · Drag · Release",
        "Mantén · Desliza · Suelta",
        "Удерживайте · Переместите · Отпустите",
        "Segure · Arraste · Solte",
    },
    WebhookSampleFields = {
        "Status: Completed   •   Duration: 02:34",
        "Estado: Completado   •   Duración: 02:34",
        "Статус: Готово   •   Длительность: 02:34",
        "Status: Concluído   •   Duração: 02:34",
    },
    WebhookURL = { "Webhook URL", "URL del webhook", "URL вебхука", "URL do webhook" },
    WebhookURLPlaceholder = {
        "Paste your Discord webhook URL",
        "Pega la URL de Discord",
        "Вставьте URL вебхука Discord",
        "Cole a URL do Discord",
    },
    WebhookEvents = { "Notify on", "Notificar al", "Уведомления", "Notificar em" },
    WebhookEventsBody = {
        "Choose the events to send.",
        "Elige los eventos a enviar.",
        "Выберите события.",
        "Escolha os eventos.",
    },
    WebhookMentions = { "Mentions", "Menciones", "Упоминания", "Menções" },
    WebhookMentionsBody = {
        "Avoid unwanted mentions.",
        "Evita menciones no deseadas.",
        "Без нежелательных упоминаний.",
        "Evite menções indesejadas.",
    },
    WebhookInterval = {
        "Minimum interval",
        "Intervalo mínimo",
        "Минимальный интервал",
        "Intervalo mínimo",
    },
    WebhookIntervalBody = {
        "Prevent duplicate or rapid notifications.",
        "Evita envíos duplicados o rápidos.",
        "Без повторных и частых уведомлений.",
        "Evite envios duplicados ou rápidos.",
    },
    WebhookMessageTitle = {
        "Message title",
        "Título del mensaje",
        "Заголовок сообщения",
        "Título da mensagem",
    },
    WebhookMessageBody = {
        "Message body",
        "Contenido del mensaje",
        "Текст сообщения",
        "Corpo da mensagem",
    },
    WebhookPreview = { "PREVIEW", "VISTA PREVIA", "ПРЕДПРОСМОТР", "PRÉVIA" },
    WebhookPreviewOnly = {
        "Preview only · Nothing sent",
        "Vista previa · Sin enviar",
        "Предпросмотр · Не отправлено",
        "Prévia · Nada enviado",
    },
    WebhookPrivate = {
        "Private URL · Not saved to profiles",
        "URL privada · No se guarda en perfiles",
        "URL не сохраняется в профилях",
        "URL privada · Não salva em perfis",
    },
    WebhookPlaintext = {
        "URL saved as plain text",
        "URL guardada en texto plano",
        "URL сохраняется открытым текстом",
        "URL salva como texto simples",
    },
    WebhookSendTest = { "Send test", "Enviar prueba", "Отправить тест", "Enviar teste" },
    WebhookEditMessage = { "Edit message", "Editar mensaje", "Изменить сообщение", "Editar mensagem" },
    WebhookSending = { "Sending…", "Enviando…", "Отправка…", "Enviando…" },
    WebhookNotTested = {
        "URL valid · Not tested",
        "URL válida · Sin probar",
        "URL верен · Не проверен",
        "URL válida · Não testada",
    },
    WebhookMissingURL = { "Add a webhook URL", "Añade una URL", "Добавьте URL", "Adicione uma URL" },
    WebhookInvalidURL = {
        "Invalid Discord webhook URL",
        "URL de Discord inválida",
        "Неверный URL Discord",
        "URL do Discord inválida",
    },
    WebhookUnsupported = {
        "HTTP request unavailable",
        "Solicitud HTTP no disponible",
        "HTTP недоступен",
        "Solicitação HTTP indisponível",
    },
    WebhookSent = { "Sent successfully", "Enviado correctamente", "Отправлено", "Enviado com sucesso" },
    WebhookFailed = { "Send failed", "Falló el envío", "Ошибка отправки", "Falha no envio" },
    WebhookUnavailable = {
        "Webhook unavailable",
        "Webhook no disponible",
        "Вебхук недоступен",
        "Webhook indisponível",
    },
    WebhookRejected = {
        "Request rejected",
        "Solicitud rechazada",
        "Запрос отклонён",
        "Solicitação rejeitada",
    },
    WebhookRateLimited = {
        "Rate limited · Please wait",
        "Límite de envíos · Espera",
        "Лимит запросов · Подождите",
        "Limite de envios · Aguarde",
    },
    WebhookRetryReady = {
        "Ready to retry",
        "Listo para reintentar",
        "Можно повторить",
        "Pronto para tentar novamente",
    },
    WebhookCancelled = { "Send cancelled", "Envío cancelado", "Отправка отменена", "Envio cancelado" },
    WebhookTimeout = {
        "Request timed out",
        "La solicitud tardó demasiado",
        "Время запроса истекло",
        "Tempo da solicitação esgotado",
    },
    WebhookTestTitle = { "Webhook test", "Prueba de webhook", "Тест вебхука", "Teste de webhook" },
    WebhookTestBody = {
        "Test message from Neron.",
        "Mensaje de prueba de Neron.",
        "Тестовое сообщение Neron.",
        "Mensagem de teste do Neron.",
    },
    DynamicIdle = { "Not loaded", "Sin cargar", "Не загружено", "Não carregado" },
    DynamicIdleBody = {
        "Load the content when you are ready.",
        "Carga el contenido cuando quieras.",
        "Загрузите данные, когда будете готовы.",
        "Carregue o conteúdo quando quiser.",
    },
    DynamicLoading = { "Loading", "Cargando", "Загрузка", "Carregando" },
    DynamicLoadingBody = {
        "Retrieving content…",
        "Obteniendo contenido…",
        "Получение данных…",
        "Buscando conteúdo…",
    },
    DynamicReady = { "Ready", "Listo", "Готово", "Pronto" },
    DynamicReadyBody = {
        "Content is ready.",
        "El contenido está listo.",
        "Данные готовы.",
        "O conteúdo está pronto.",
    },
    DynamicEmpty = { "No results", "Sin resultados", "Нет результатов", "Nenhum resultado" },
    DynamicEmptyBody = {
        "Nothing to show yet. You can try again.",
        "Aún no hay contenido. Puedes reintentar.",
        "Пока нет данных. Попробуйте ещё раз.",
        "Ainda não há conteúdo. Tente novamente.",
    },
    DynamicError = {
        "Unable to load",
        "No se pudo cargar",
        "Не удалось загрузить",
        "Não foi possível carregar",
    },
    DynamicErrorBody = {
        "Try again. Details are available in the script log.",
        "Reintenta. Hay detalles en el registro del script.",
        "Повторите попытку. Подробности в журнале скрипта.",
        "Tente novamente. Consulte o registro do script.",
    },
    DynamicLoad = { "Load", "Cargar", "Загрузить", "Carregar" },
    DynamicRetry = { "Retry", "Reintentar", "Повторить", "Tentar novamente" },
    DynamicTimeout = {
        "The request took too long. Try again.",
        "La solicitud tardó demasiado. Reintenta.",
        "Запрос занял слишком много времени. Повторите попытку.",
        "A solicitação demorou demais. Tente novamente.",
    },
    Settings = { "Settings", "Configuración", "Настройки", "Configurações" },
    Profiles = { "Profiles", "Perfiles", "Профили", "Perfis" },
    Themes = { "Themes", "Temas", "Темы", "Temas" },
    Language = { "Language", "Idioma", "Язык", "Idioma" },
    General = { "General", "General", "Общие", "Geral" },
    Membership = {
        "Membership",
        "Licencias y comunidad",
        "Доступ и сообщество",
        "Licenças e comunidade",
    },
    MembershipBody = {
        "Premium access or community. Your choice.",
        "Acceso Premium o comunidad. Tú decides.",
        "Premium-доступ или сообщество. Решать вам.",
        "Acesso Premium ou comunidade. Você escolhe.",
    },
    LicenseMonthly = { "Monthly", "Mensual", "Месяц", "Mensal" },
    LicenseLifetime = { "Lifetime", "De por vida", "Навсегда", "Vitalícia" },
    PerMonth = { "/ month", "/ mes", "/ месяц", "/ mês" },
    OneTime = { "one-time", "pago único", "один платёж", "pagamento único" },
    MonthlyAccess = {
        "Monthly Premium access",
        "Acceso Premium mensual",
        "Premium-доступ на месяц",
        "Acesso Premium mensal",
    },
    LifetimeAccess = {
        "Lifetime Premium access. Pay once.",
        "Premium de por vida. Un solo pago.",
        "Premium навсегда. Один платёж.",
        "Premium vitalício. Pague uma vez.",
    },
    BuyMonthly = { "Buy monthly", "Comprar mensual", "Купить на месяц", "Comprar mensal" },
    BuyLifetime = { "Buy lifetime", "Comprar de por vida", "Купить навсегда", "Comprar vitalícia" },
    BuyLicense = { "Buy license", "Comprar licencia", "Купить лицензию", "Comprar licença" },
    PurchaseCopyHint = {
        "Both buttons copy the store link. Choose your license in the store.",
        "Ambos botones copian el enlace de la tienda. Elige allí tu licencia.",
        "Кнопки копируют ссылку магазина. Выберите лицензию в магазине.",
        "Os botões copiam o link da loja. Escolha sua licença na loja.",
    },
    CommunityTitle = {
        "You belong here",
        "Este es tu lugar",
        "Присоединяйтесь к нам",
        "Seu lugar é aqui",
    },
    CommunityBody = {
        "Share feedback, find support, and follow PLAK updates. Joining is optional.",
        "Comparte ideas, busca ayuda y sigue las novedades de PLAK. Unirte es opcional.",
        "Обратная связь, помощь и новости PLAK. Вступать необязательно.",
        "Compartilhe ideias, encontre ajuda e acompanhe o PLAK. Participar é opcional.",
    },
    JoinDiscord = { "Join Discord", "Unirse a Discord", "Вступить в Discord", "Entrar no Discord" },
    CommunityCopyHint = {
        "Copies the invite link",
        "Copia la invitación",
        "Копирует приглашение",
        "Copia o convite",
    },
    PlakPremium = { "PLAK Premium", "PLAK Premium", "PLAK Premium", "PLAK Premium" },
    PlakCommunity = { "PLAK Community", "Comunidad PLAK", "Сообщество PLAK", "Comunidade PLAK" },
    LicensePrices = {
        "$5 / month  ·  $12 lifetime",
        "$5 / mes  ·  $12 de por vida",
        "$5 / месяц  ·  $12 навсегда",
        "$5 / mês  ·  $12 vitalícia",
    },
    PremiumActive = { "Premium active", "Premium activo", "Premium активен", "Premium ativo" },
    CopyLinkFailed = { "Copy failed", "No se pudo copiar", "Не скопировано", "Falha ao copiar" },
    PremiumRequired = { "Premium Required", "Se requiere Premium", "Требуется Premium", "Premium necessário" },
    BuyPremium = { "Buy Premium", "Comprar Premium", "Купить Premium", "Comprar Premium" },
    UnlockPremiumFeature = {
        "Unlock %s with Premium.",
        "Desbloquea %s con Premium.",
        "Разблокируйте %s с Premium.",
        "Desbloqueie %s com Premium.",
    },
    PurchaseNotConfigured = {
        "Premium purchase is not configured.",
        "La compra de Premium no está configurada.",
        "Покупка Premium не настроена.",
        "A compra do Premium não está configurada.",
    },
    Premium = { "Premium", "Premium", "Premium", "Premium" },
    PremiumBody = {
        "Status provided by your validation service.",
        "Estado proporcionado por tu servicio de validación.",
        "Статус предоставлен службой проверки.",
        "Status fornecido pelo seu serviço de validação.",
    },
    PremiumStatus = { "Status", "Estado", "Статус", "Status" },
    PremiumExpiry = { "Expires (UTC)", "Vence (UTC)", "Истекает (UTC)", "Expira (UTC)" },
    PremiumPlan = { "Plan", "Plan", "План", "Plano" },
    NotVerified = { "Not verified", "Sin verificar", "Не проверен", "Não verificado" },
    Inactive = { "Inactive", "Inactivo", "Неактивен", "Inativo" },
    Expired = { "Expired", "Vencido", "Истёк", "Expirado" },
    NotProvided = { "Not provided", "No proporcionado", "Не указан", "Não informado" },
    Tooltips = { "Tooltips", "Ayudas emergentes", "Подсказки", "Dicas" },
    Resizable = {
        "Allow window resizing",
        "Permitir cambiar tamaño",
        "Изменять размер окна",
        "Permitir redimensionamento",
    },
    RememberSize = {
        "Remember window size",
        "Recordar tamaño",
        "Запоминать размер",
        "Lembrar tamanho",
    },
    RememberPosition = {
        "Remember window position",
        "Recordar posición",
        "Запоминать положение",
        "Lembrar posição",
    },
    DragToResize = {
        "Drag to resize the window.",
        "Arrastra para cambiar el tamaño.",
        "Потяните, чтобы изменить размер.",
        "Arraste para redimensionar a janela.",
    },
    Close = { "Close", "Cerrar", "Закрыть", "Fechar" },
    Create = { "Create", "Crear", "Создать", "Criar" },
    Save = { "Save", "Guardar", "Сохранить", "Salvar" },
    Load = { "Load", "Cargar", "Загрузить", "Carregar" },
    Rename = { "Rename", "Renombrar", "Переименовать", "Renomear" },
    Duplicate = { "Duplicate", "Duplicar", "Дублировать", "Duplicar" },
    Delete = { "Delete", "Eliminar", "Удалить", "Excluir" },
    Refresh = { "Refresh", "Actualizar", "Обновить", "Atualizar" },
    Import = { "Import", "Importar", "Импорт", "Importar" },
    Export = { "Export", "Exportar", "Экспорт", "Exportar" },
    Confirm = { "Confirm", "Confirmar", "Подтвердить", "Confirmar" },
    Cancel = { "Cancel", "Cancelar", "Отмена", "Cancelar" },
    Autoload = { "Autoload", "Carga automática", "Автозагрузка", "Carregamento automático" },
    Enable = { "Enable", "Activar", "Включить", "Ativar" },
    Disable = { "Disable", "Desactivar", "Отключить", "Desativar" },
    Search = {
        "Search for a setting",
        "Buscar una configuración",
        "Поиск настройки",
        "Buscar configuração",
    },
    NoMatches = {
        "No matching settings",
        "Sin coincidencias",
        "Совпадений нет",
        "Nenhuma configuração encontrada",
    },
    NoOptions = { "No options", "Sin opciones", "Нет вариантов", "Sem opções" },
    None = { "None", "Ninguno", "Нет", "Nenhum" },
    Select = { "Select", "Seleccionar", "Выбрать", "Selecionar" },
    NoProfiles = {
        "No profiles yet",
        "Aún no hay perfiles",
        "Профилей пока нет",
        "Nenhum perfil ainda",
    },
    ProfileName = { "Profile name", "Nombre del perfil", "Имя профиля", "Nome do perfil" },
    Saved = { "Profile saved", "Perfil guardado", "Профиль сохранён", "Perfil salvo" },
    Loaded = { "Profile loaded", "Perfil cargado", "Профиль загружен", "Perfil carregado" },
    Deleted = { "Profile deleted", "Perfil eliminado", "Профиль удалён", "Perfil excluído" },
    Renamed = { "Profile renamed", "Perfil renombrado", "Профиль переименован", "Perfil renomeado" },
    Duplicated = { "Profile duplicated", "Perfil duplicado", "Профиль скопирован", "Perfil duplicado" },
    Imported = { "Profile imported", "Perfil importado", "Профиль импортирован", "Perfil importado" },
    AutoloadEnabled = {
        "Autoload enabled",
        "Carga automática activada",
        "Автозагрузка включена",
        "Carregamento automático ativado",
    },
    AutoloadDisabled = {
        "Autoload disabled",
        "Carga automática desactivada",
        "Автозагрузка отключена",
        "Carregamento automático desativado",
    },
    ThemeChanged = { "Theme changed", "Tema cambiado", "Тема изменена", "Tema alterado" },
    ThemeImported = { "Theme imported", "Tema importado", "Тема импортирована", "Tema importado" },
    InvalidJSON = { "Invalid JSON", "JSON no válido", "Неверный JSON", "JSON inválido" },
    InvalidProfile = { "Invalid profile", "Perfil no válido", "Неверный профиль", "Perfil inválido" },
    FilesystemUnavailable = {
        "Filesystem unavailable",
        "Sistema de archivos no disponible",
        "Файловая система недоступна",
        "Sistema de arquivos indisponível",
    },
    SaveFailure = {
        "Could not save",
        "No se pudo guardar",
        "Не удалось сохранить",
        "Não foi possível salvar",
    },
    Failed = { "Operation failed", "Operación fallida", "Ошибка операции", "Falha na operação" },
    DeleteQuestion = {
        "Delete this profile? This cannot be undone.",
        "¿Eliminar este perfil? No se puede deshacer.",
        "Удалить профиль? Это действие необратимо.",
        "Excluir este perfil? Esta ação é irreversível.",
    },
    ProfileBody = {
        "Save named configurations for this game. Only flagged controls are included.",
        "Guarda configuraciones para este juego. Solo se incluyen controles con Flag.",
        "Сохраняйте настройки игры. Включены только элементы с Flag.",
        "Salve configurações deste jogo. Apenas controles com Flag são incluídos.",
    },
    ThemeBody = {
        "Presentation changes live; your controls and values remain in place.",
        "La apariencia cambia en vivo; los controles y valores permanecen.",
        "Оформление меняется сразу; элементы и значения сохраняются.",
        "A aparência muda ao vivo; controles e valores são preservados.",
    },
    LanguageBody = {
        "Translate the whole interface locally. Custom labels use your translation dictionary; values stay unchanged.",
        "Traduce toda la interfaz sin conexión. Las etiquetas propias usan tu diccionario; los valores no cambian.",
        "Локальный перевод всего интерфейса. Свои подписи берутся из словаря; значения не меняются.",
        "Traduza toda a interface localmente. Rótulos próprios usam seu dicionário; os valores não mudam.",
    },
    GeneralBody = {
        "Window preferences and persistence capabilities.",
        "Preferencias de ventana y capacidades de guardado.",
        "Настройки окна и возможности сохранения.",
        "Preferências da janela e recursos de armazenamento.",
    },
    Accent = { "Custom accent", "Acento personalizado", "Свой акцент", "Cor de destaque" },
    ResetAccent = { "Reset accent", "Restablecer acento", "Сбросить акцент", "Restaurar destaque" },
    ThemeJSON = { "Theme JSON", "JSON del tema", "JSON темы", "JSON do tema" },
    ProfileJSON = { "Profile JSON", "JSON del perfil", "JSON профиля", "JSON do perfil" },
    Copy = { "Copy", "Copiar", "Копировать", "Copiar" },
    ClipboardUnavailable = {
        "Clipboard unavailable; select and copy the text.",
        "Portapapeles no disponible; selecciona y copia el texto.",
        "Буфер недоступен; выделите и скопируйте текст.",
        "Área de transferência indisponível; selecione e copie o texto.",
    },
    Copied = { "Copied", "Copiado", "Скопировано", "Copiado" },
    SilentLoad = {
        "Silent profile load",
        "Carga de perfil silenciosa",
        "Тихая загрузка профиля",
        "Carregar perfil silenciosamente",
    },
    SilentBody = {
        "Update controls without triggering developer callbacks.",
        "Actualiza controles sin ejecutar callbacks del desarrollador.",
        "Обновлять элементы без вызова функций разработчика.",
        "Atualize controles sem acionar callbacks do desenvolvedor.",
    },
    SearchEnabled = { "Enable search", "Activar búsqueda", "Включить поиск", "Ativar busca" },
    Notifications = {
        "Show system feedback",
        "Mostrar avisos del sistema",
        "Показывать уведомления",
        "Mostrar avisos do sistema",
    },
    PersistenceReady = {
        "Persistence ready",
        "Guardado disponible",
        "Сохранение доступно",
        "Armazenamento disponível",
    },
    ProfileExists = {
        "A profile with this name already exists",
        "Ya existe un perfil con ese nombre",
        "Профиль с таким именем уже существует",
        "Já existe um perfil com esse nome",
    },
    MissingProfile = {
        "Profile not found",
        "Perfil no encontrado",
        "Профиль не найден",
        "Perfil não encontrado",
    },
    InvalidName = {
        "Enter a valid profile name",
        "Escribe un nombre de perfil válido",
        "Введите допустимое имя профиля",
        "Digite um nome de perfil válido",
    },
    SetAutoload = {
        "Use selected profile",
        "Usar perfil seleccionado",
        "Использовать выбранный профиль",
        "Usar perfil selecionado",
    },
    Active = { "Active", "Activo", "Активный", "Ativo" },
    ResolvingGame = {
        "Resolving game name…",
        "Obteniendo nombre del juego…",
        "Определение названия игры…",
        "Obtendo nome do jogo…",
    },
    WindowDestroyed = {
        "Window is destroyed",
        "La ventana está destruida",
        "Окно уничтожено",
        "A janela foi destruída",
    },
    Ready = { "Ready", "Listo", "Готово", "Pronto" },
}
-- Profile status uses the same localized native typography/toast surfaces as the rest of Settings.
Locale.rows.Saving = { "Saving…", "Guardando…", "Сохранение…", "Salvando…" }
Locale.rows.Loading = { "Loading…", "Cargando…", "Загрузка…", "Carregando…" }
Locale.rows.Modified = { "Modified", "Modificado", "Изменён", "Modificado" }
Locale.rows.Selected = { "Selected", "Seleccionado", "Выбран", "Selecionado" }
Locale.rows.LoadedWithWarnings = {
    "Loaded with warnings",
    "Cargado con avisos",
    "Загружено с предупреждениями",
    "Carregado com avisos",
}
Locale.rows.RestoreFailure = {
    "Could not fully restore profile",
    "No se pudo restaurar el perfil completo",
    "Не удалось полностью восстановить профиль",
    "Não foi possível restaurar todo o perfil",
}
Locale.rows.WaitingForControls =
    { "Waiting for controls", "Esperando controles", "Ожидание элементов", "Aguardando controles" }
Locale.rows.RestoreSummary = {
    "%d restored · %d unavailable · %d failed",
    "%d restaurados · %d no disponibles · %d fallidos",
    "%d восстановлено · %d недоступно · %d ошибок",
    "%d restaurados · %d indisponíveis · %d falhas",
}
-- Shared vocabulary applies to every enrolled page, not just the Settings overlay.
Locale.rows["Basic Settings"] =
    { "Basic Settings", "Configuración básica", "Основные настройки", "Configurações básicas" }
Locale.rows["Here are the main configuration parameters for the application or system."] = {
    "Here are the main configuration parameters for the application or system.",
    "Parámetros principales de la aplicación o del sistema.",
    "Основные параметры приложения или системы.",
    "Parâmetros principais da aplicação ou do sistema.",
}
Locale.rows["Additional"] = { "Additional", "Adicional", "Дополнительно", "Adicional" }
Locale.rows["Misc"] = { "Misc", "Otros", "Прочее", "Outros" }
Locale.rows["Enable autostart on system boot"] = {
    "Enable autostart on system boot",
    "Iniciar con el sistema",
    "Запускать вместе с системой",
    "Iniciar com o sistema",
}
Locale.rows["Show popup notifications"] = {
    "Show popup notifications",
    "Mostrar notificaciones emergentes",
    "Показывать всплывающие уведомления",
    "Mostrar notificações pop-up",
}
Locale.rows["Interface Language"] =
    { "Interface Language", "Idioma de la interfaz", "Язык интерфейса", "Idioma da interface" }
Locale.rows["Theme"] = { "Theme", "Tema", "Тема", "Tema" }
Locale.rows["English"] = { "English", "Inglés", "Английский", "Inglês" }
Locale.rows["Russian"] = { "Russian", "Ruso", "Русский", "Russo" }
Locale.rows["Deutsch"] = { "Deutsch", "Alemán", "Немецкий", "Alemão" }
Locale.rows["Dark"] = { "Dark", "Oscuro", "Тёмный", "Escuro" }
Locale.rows["Light"] = { "Light", "Claro", "Светлый", "Claro" }
Locale.rows["System"] = { "System", "Sistema", "Системный", "Sistema" }
Locale.rows["Username"] = { "Username", "Nombre de usuario", "Имя пользователя", "Nome de usuário" }
Locale.rows["Maximum concurrent downloads"] = {
    "Maximum concurrent downloads",
    "Descargas simultáneas máximas",
    "Максимум одновременных загрузок",
    "Máximo de downloads simultâneos",
}
Locale.rows["Log detail level"] = {
    "Log detail level",
    "Nivel de detalle del registro",
    "Уровень детализации журнала",
    "Nível de detalhe do registro",
}
Locale.rows["Controls how much information is written to the log file. Higher values mean more details."] = {
    "Controls how much information is written to the log file. Higher values mean more details.",
    "Controla la información del registro. Un valor mayor añade más detalles.",
    "Определяет объём информации в журнале. Большее значение добавляет детали.",
    "Controla as informações do registro. Valores maiores adicionam detalhes.",
}
Locale.rows["Allowed port range"] = {
    "Allowed port range",
    "Rango de puertos permitidos",
    "Диапазон разрешённых портов",
    "Intervalo de portas permitidas",
}
Locale.rows["Preferred server regions"] = {
    "Preferred server regions",
    "Regiones de servidor preferidas",
    "Предпочитаемые регионы серверов",
    "Regiões de servidor preferidas",
}
Locale.rows["Select regions for potentially faster connection speeds."] = {
    "Select regions for potentially faster connection speeds.",
    "Selecciona regiones para mejorar la conexión.",
    "Выберите регионы для более быстрого соединения.",
    "Selecione regiões para melhorar a conexão.",
}
Locale.rows["America (North)"] =
    { "America (North)", "América del Norte", "Северная Америка", "América do Norte" }
Locale.rows["America (South)"] =
    { "America (South)", "América del Sur", "Южная Америка", "América do Sul" }
Locale.rows["Europe (Frankfurt)"] =
    { "Europe (Frankfurt)", "Europa (Fráncfort)", "Европа (Франкфурт)", "Europa (Frankfurt)" }
Locale.rows["Europe (London)"] =
    { "Europe (London)", "Europa (Londres)", "Европа (Лондон)", "Europa (Londres)" }
Locale.rows["Asia (Tokyo)"] = { "Asia (Tokyo)", "Asia (Tokio)", "Азия (Токио)", "Ásia (Tóquio)" }
Locale.rows["Asia (Singapore)"] =
    { "Asia (Singapore)", "Asia (Singapur)", "Азия (Сингапур)", "Ásia (Singapura)" }
Locale.rows["Active element color"] = {
    "Active element color",
    "Color del elemento activo",
    "Цвет активного элемента",
    "Cor do elemento ativo",
}
Locale.rows["Use custom background color"] = {
    "Use custom background color",
    "Usar color de fondo personalizado",
    "Использовать свой цвет фона",
    "Usar cor de fundo personalizada",
}
Locale.rows["Overrides the theme's default background color when checked."] = {
    "Overrides the theme's default background color when checked.",
    "Reemplaza el color de fondo del tema al activarlo.",
    "При включении заменяет стандартный цвет фона темы.",
    "Substitui a cor de fundo do tema quando ativado.",
}
Locale.rows["Custom background color"] = {
    "Custom background color",
    "Color de fondo personalizado",
    "Свой цвет фона",
    "Cor de fundo personalizada",
}
Locale.rows["Reset all settings to default"] = {
    "Reset all settings to default",
    "Restablecer la configuración",
    "Сбросить все настройки",
    "Restaurar configurações padrão",
}
Locale.rows["Response timeout range"] = {
    "Response timeout range",
    "Rango de tiempo de respuesta",
    "Диапазон времени ожидания ответа",
    "Intervalo de tempo de resposta",
}
Locale.rows["Enable update checks"] = {
    "Enable update checks",
    "Buscar actualizaciones",
    "Проверять обновления",
    "Verificar atualizações",
}
Locale.rows["Check for updates when the application starts."] = {
    "Check for updates when the application starts.",
    "Busca actualizaciones al iniciar la aplicación.",
    "Проверять обновления при запуске приложения.",
    "Verifica atualizações ao iniciar a aplicação.",
}
Locale.rows["Updates"] = { "Updates", "Actualizaciones", "Обновления", "Atualizações" }
Locale.rows["Additional settings use their own page and scroll position."] = {
    "Additional settings use their own page and scroll position.",
    "Los ajustes adicionales tienen su propia página y desplazamiento.",
    "Дополнительные настройки имеют свою страницу и прокрутку.",
    "Configurações adicionais têm sua própria página e rolagem.",
}
Locale.rows["INFORMATION"] = { "INFORMATION", "INFORMACIÓN", "ИНФОРМАЦИЯ", "INFORMAÇÕES" }
Locale.rows["Local UI only"] = {
    "Local UI only",
    "Solo interfaz local",
    "Только локальный интерфейс",
    "Apenas interface local",
}
Locale.rows["The showcase does not alter gameplay."] = {
    "The showcase does not alter gameplay.",
    "La muestra no modifica el juego.",
    "Демонстрация не изменяет игровой процесс.",
    "A demonstração não altera o jogo.",
}
Locale.rows["Accessibility"] =
    { "Accessibility", "Accesibilidad", "Специальные возможности", "Acessibilidade" }
Locale.rows["Input and presentation preferences."] = {
    "Input and presentation preferences.",
    "Preferencias de entrada y apariencia.",
    "Настройки ввода и оформления.",
    "Preferências de entrada e aparência.",
}
Locale.rows["Enable keyboard navigation"] = {
    "Enable keyboard navigation",
    "Activar navegación por teclado",
    "Включить навигацию с клавиатуры",
    "Ativar navegação por teclado",
}
Locale.rows["Display Settings"] = {
    "Display Settings",
    "Configuración visual",
    "Настройки отображения",
    "Configurações visuais",
}
Locale.rows["VISUALIZATION"] = { "VISUALIZATION", "VISUALIZACIÓN", "ВИЗУАЛИЗАЦИЯ", "VISUALIZAÇÃO" }
Locale.rows["Parameters affecting the visual representation of data and the interface."] = {
    "Parameters affecting the visual representation of data and the interface.",
    "Parámetros de visualización de datos e interfaz.",
    "Параметры отображения данных и интерфейса.",
    "Parâmetros de visualização dos dados e da interface.",
}
Locale.rows["Enable secondary display"] = {
    "Enable secondary display",
    "Activar pantalla secundaria",
    "Включить второй экран",
    "Ativar tela secundária",
}
Locale.rows["Display information"] = {
    "Display information",
    "Información de pantalla",
    "Информация об отображении",
    "Informações da tela",
}
Locale.rows["Color and layout controls follow the same design tokens."] = {
    "Color and layout controls follow the same design tokens.",
    "Los colores y la distribución mantienen el mismo estilo.",
    "Цвета и расположение используют единый стиль.",
    "Cores e layout seguem o mesmo estilo.",
}
Locale.rows["Display grid on charts"] = {
    "Display grid on charts",
    "Mostrar cuadrícula en gráficos",
    "Показывать сетку на графиках",
    "Mostrar grade nos gráficos",
}
Locale.rows["Automatically starts the application when your computer boots up."] = {
    "Automatically starts the application when your computer boots up.",
    "Inicia la aplicación automáticamente al encender el equipo.",
    "Запускает приложение при включении компьютера.",
    "Inicia a aplicação automaticamente ao ligar o computador.",
}
Locale.rows["Use font anti-aliasing"] =
    { "Use font anti-aliasing", "Suavizar las fuentes", "Сглаживать шрифты", "Suavizar fontes" }
Locale.rows["Makes text appear smoother on screen; may slightly impact performance."] = {
    "Makes text appear smoother on screen; may slightly impact performance.",
    "Suaviza el texto; puede afectar ligeramente al rendimiento.",
    "Сглаживает текст; может немного влиять на производительность.",
    "Suaviza o texto; pode afetar um pouco o desempenho.",
}
Locale.rows["Default chart type"] = {
    "Default chart type",
    "Tipo de gráfico predeterminado",
    "Тип графика по умолчанию",
    "Tipo de gráfico padrão",
}
Locale.rows["Line"] = { "Line", "Línea", "Линия", "Linha" }
Locale.rows["Bar"] = { "Bar", "Barras", "Столбцы", "Barras" }
Locale.rows["Pie"] = { "Pie", "Circular", "Круговой", "Circular" }
Locale.rows["Scatter"] = { "Scatter", "Dispersión", "Точечный", "Dispersão" }
Locale.rows["Chart line thickness"] = {
    "Chart line thickness",
    "Grosor de línea del gráfico",
    "Толщина линий графика",
    "Espessura da linha do gráfico",
}
Locale.rows["Inactive element opacity"] = {
    "Inactive element opacity",
    "Opacidad de elementos inactivos",
    "Непрозрачность неактивных элементов",
    "Opacidade de elementos inativos",
}
Locale.rows["Adjusts transparency of UI elements that are not currently active or hovered over."] = {
    "Adjusts transparency of UI elements that are not currently active or hovered over.",
    "Ajusta la transparencia de los elementos inactivos.",
    "Меняет прозрачность неактивных элементов интерфейса.",
    "Ajusta a transparência dos elementos inativos.",
}
Locale.rows["Interface color scheme"] = {
    "Interface color scheme",
    "Esquema de colores",
    "Цветовая схема интерфейса",
    "Esquema de cores",
}
Locale.rows["Contrast"] = { "Contrast", "Contraste", "Контраст", "Contraste" }
Locale.rows["Soft"] = { "Soft", "Suave", "Мягкий", "Suave" }
Locale.rows["Controls the visual effects when switching between views"] = {
    "Controls the visual effects when switching between views",
    "Efectos al cambiar de vista",
    "Эффекты при смене вида",
    "Efeitos ao trocar de visualização",
}
Locale.rows["Fast"] = { "Fast", "Rápido", "Быстро", "Rápido" }
Locale.rows["Smooth"] = { "Smooth", "Suave", "Плавно", "Suave" }
Locale.rows["Chart background color"] = {
    "Chart background color",
    "Color de fondo del gráfico",
    "Цвет фона графика",
    "Cor de fundo do gráfico",
}
Locale.rows["Data highlight color"] = {
    "Data highlight color",
    "Color de resaltado de datos",
    "Цвет выделения данных",
    "Cor de destaque dos dados",
}
Locale.rows["Font size range"] = {
    "Font size range",
    "Rango de tamaño de fuente",
    "Диапазон размера шрифта",
    "Intervalo de tamanho da fonte",
}
Locale.rows["Table columns to display"] = {
    "Table columns to display",
    "Columnas visibles de la tabla",
    "Отображаемые столбцы таблицы",
    "Colunas visíveis da tabela",
}
Locale.rows["Name"] = { "Name", "Nombre", "Название", "Nome" }
Locale.rows["Status"] = { "Status", "Estado", "Статус", "Status" }
Locale.rows["Date"] = { "Date", "Fecha", "Дата", "Data" }
Locale.rows["Type"] = { "Type", "Tipo", "Тип", "Tipo" }
Locale.rows["Watermark text"] =
    { "Watermark text", "Texto de marca de agua", "Текст водяного знака", "Texto da marca d'água" }
Locale.rows["Apply visual settings"] = {
    "Apply visual settings",
    "Aplicar ajustes visuales",
    "Применить настройки отображения",
    "Aplicar configurações visuais",
}
Locale.rows["Contrast range"] =
    { "Contrast range", "Rango de contraste", "Диапазон контраста", "Intervalo de contraste" }
Locale.rows["Adjusts the difference between light and dark areas for better visibility."] = {
    "Adjusts the difference between light and dark areas for better visibility.",
    "Ajusta la diferencia entre zonas claras y oscuras.",
    "Меняет разницу между светлыми и тёмными областями.",
    "Ajusta a diferença entre áreas claras e escuras.",
}
Locale.rows["Profile Management"] = {
    "Profile Management",
    "Gestión de perfiles",
    "Управление профилями",
    "Gerenciamento de perfis",
}
Locale.rows["Advanced Parameters"] = {
    "Advanced Parameters",
    "Parámetros avanzados",
    "Дополнительные параметры",
    "Parâmetros avançados",
}
Locale.rows["MISCELLANEOUS"] = { "MISCELLANEOUS", "VARIOS", "ПРОЧЕЕ", "DIVERSOS" }
Locale.rows["Various settings not included in the main categories."] = {
    "Various settings not included in the main categories.",
    "Otros ajustes fuera de las categorías principales.",
    "Настройки вне основных категорий.",
    "Outras configurações fora das categorias principais.",
}
Locale.rows["Interface scale"] =
    { "Interface scale", "Escala de interfaz", "Масштаб интерфейса", "Escala da interface" }
Locale.rows["Enable debug mode"] = {
    "Enable debug mode",
    "Activar modo de depuración",
    "Включить режим отладки",
    "Ativar modo de depuração",
}
Locale.rows["Provides more detailed error messages and logging for troubleshooting."] = {
    "Provides more detailed error messages and logging for troubleshooting.",
    "Añade detalles a los errores y registros de diagnóstico.",
    "Добавляет подробности в сообщения об ошибках и журнал.",
    "Adiciona detalhes aos erros e registros de diagnóstico.",
}
Locale.rows["Send anonymous usage statistics"] = {
    "Send anonymous usage statistics",
    "Enviar estadísticas anónimas",
    "Отправлять анонимную статистику",
    "Enviar estatísticas anônimas",
}
Locale.rows["Help improve the application by sending non-personal data about how features are used."] = {
    "Help improve the application by sending non-personal data about how features are used.",
    "Ayuda a mejorar la aplicación con datos de uso no personales.",
    "Помогает улучшить приложение, отправляя обезличенные данные об использовании.",
    "Ajuda a melhorar a aplicação com dados de uso não pessoais.",
}
Locale.rows["Temporary files path"] = {
    "Temporary files path",
    "Ruta de archivos temporales",
    "Путь временных файлов",
    "Caminho de arquivos temporários",
}
Locale.rows["Autosave interval"] = {
    "Autosave interval",
    "Intervalo de guardado automático",
    "Интервал автосохранения",
    "Intervalo de salvamento automático",
}
Locale.rows["Data Sync & Backup"] = {
    "Data Sync & Backup",
    "Sincronización y respaldo",
    "Синхронизация и резервирование",
    "Sincronização e backup",
}
Locale.rows["Back up settings"] = {
    "Back up settings",
    "Respaldar configuración",
    "Создать резервную копию настроек",
    "Fazer backup das configurações",
}
Locale.rows["Sword"] = { "Sword", "Espada", "Меч", "Espada" }
Locale.rows["Melee"] = { "Melee", "Cuerpo a cuerpo", "Ближний бой", "Corpo a corpo" }
Locale.rows["Fruit"] = { "Fruit", "Fruta", "Фрукт", "Fruta" }
Locale.rows["Auto Farm"] = { "Auto Farm", "Farmeo automático", "Автофарм", "Farm automático" }
Locale.rows["Combat"] = { "Combat", "Combate", "Бой", "Combate" }
Locale.rows["Distance"] = { "Distance", "Distancia", "Расстояние", "Distância" }
Locale.rows["Speed"] = { "Speed", "Velocidad", "Скорость", "Velocidade" }
Locale.rows["Player"] = { "Player", "Jugador", "Игрок", "Jogador" }
Locale.rows["Players"] = { "Players", "Jugadores", "Игроки", "Jogadores" }
Locale.rows["Interface"] = { "Interface", "Interfaz", "Интерфейс", "Interface" }
Locale.rows["Behavior"] = { "Behavior", "Comportamiento", "Поведение", "Comportamento" }
Locale.rows.SectionItem = { "%d setting", "%d ajuste", "%d параметр", "%d ajuste" }
Locale.rows.SectionItems = { "%d settings", "%d ajustes", "%d параметров", "%d ajustes" }
Locale.rows.SettingsIntro = {
    "Your interface, your preferences.",
    "Tu interfaz, tus preferencias.",
    "Ваш интерфейс, ваши предпочтения.",
    "Sua interface, suas preferências.",
}
Locale.rows.ProfilesHint = {
    "Save and restore",
    "Guardar y restaurar",
    "Сохранение и восстановление",
    "Salvar e restaurar",
}
Locale.rows.ThemesHint =
    { "Colors and contrast", "Colores y contraste", "Цвета и контраст", "Cores e contraste" }
Locale.rows.LanguageHint =
    { "Display language", "Idioma de la interfaz", "Язык интерфейса", "Idioma da interface" }
Locale.rows.GeneralHint = {
    "Interface behavior",
    "Comportamiento de la interfaz",
    "Поведение интерфейса",
    "Comportamento da interface",
}
Locale.rows.MembershipHint = { "Plan and access", "Plan y acceso", "Тариф и доступ", "Plano e acesso" }
Locale.rows.ThemeSelected = { "Selected", "Seleccionado", "Выбрано", "Selecionado" }
Locale.rows.AbyssDescription = {
    "Ink blue and glacier accents",
    "Azul tinta y acentos glaciares",
    "Чернильно-синий с ледяными акцентами",
    "Azul-tinta com detalhes glaciais",
}
Locale.rows.EmberDescription = {
    "Warm charcoal and copper",
    "Carbón cálido y cobre",
    "Тёплый тёмно-серый и медь",
    "Cinza-carvão quente e cobre",
}
Locale.rows.ThemePreview = { "Preview", "Vista previa", "Предпросмотр", "Prévia" }
Locale.rows.LanguageSelected = { "Current language", "Idioma actual", "Текущий язык", "Idioma atual" }

Locale.dictionaries = {}
for i, language in ipairs(Locale.order) do
    local dictionary = {}
    for key, translations in pairs(Locale.rows) do
        dictionary[key] = translations[i]
    end
    Locale.dictionaries[language] = dictionary
end
-- Translation data only; no controls, values, profiles, or flags are mutated.
Locale.extra = {
    French = {
        ["SpatialInspectorHint"] = "Réglages de cette zone",
        ["SpatialCharacter"] = "Personnage",
        ["SpatialMap"] = "Carte",
        ["SpatialEquipment"] = "Équipement",
        ["SpatialEnabled"] = "Activé",
        ["SpatialPriority"] = "Priorité",
        ["SpatialRadius"] = "Rayon",
        ["SpatialColor"] = "Couleur",
        ["SpatialOpacity"] = "Opacité",
        ["SpatialApplyAll"] = "Appliquer à toutes les zones",
        ["SpatialLocalHint"] = "Seule la zone sélectionnée est modifiée.",
        ["SpatialTap"] = "Touchez une zone pour la régler.",
        ["SpatialReset"] = "Réinitialiser la sélection",
        ["SpatialNoSelection"] = "Aucune sélection",
        ["SpatialHead"] = "Tête",
        ["SpatialTorso"] = "Torse",
        ["SpatialHip"] = "Hanche",
        ["SpatialLeftUpperArm"] = "Bras gauche",
        ["SpatialLeftForearm"] = "Avant-bras gauche",
        ["SpatialLeftHand"] = "Main gauche",
        ["SpatialRightUpperArm"] = "Bras droit",
        ["SpatialRightForearm"] = "Avant-bras droit",
        ["SpatialRightHand"] = "Main droite",
        ["SpatialLeftThigh"] = "Cuisse gauche",
        ["SpatialLeftShin"] = "Tibia gauche",
        ["SpatialLeftFoot"] = "Pied gauche",
        ["SpatialRightThigh"] = "Cuisse droite",
        ["SpatialRightShin"] = "Tibia droit",
        ["SpatialRightFoot"] = "Pied droit",
        ["SpatialNorth"] = "Nord",
        ["SpatialCourtyard"] = "Cour",
        ["SpatialWest"] = "Ouest",
        ["SpatialEast"] = "Est",
        ["SpatialChest"] = "Poitrine",
        ["SpatialLegs"] = "Jambes",
        ["SpatialFeet"] = "Pieds",
        ["SpatialAccessory"] = "Accessoire",
        ["SpatialWeapon"] = "Arme",
        ["RadialOpen"] = "Ouvrir la roue",
        ["RadialCancel"] = "Annuler",
        ["RadialHint"] = "Maintenir · Glisser · Relâcher",
        ["WebhookSampleFields"] = "État : Terminé   •   Durée : 02:34",
        ["WebhookURL"] = "URL du webhook",
        ["WebhookURLPlaceholder"] = "Collez l’URL du webhook Discord",
        ["WebhookEvents"] = "Notifier lors de",
        ["WebhookEventsBody"] = "Choisissez les événements à envoyer.",
        ["WebhookMentions"] = "Mentions",
        ["WebhookMentionsBody"] = "Évitez les mentions indésirables.",
        ["WebhookInterval"] = "Intervalle minimal",
        ["WebhookIntervalBody"] = "Évitez les notifications répétées ou trop rapprochées.",
        ["WebhookMessageTitle"] = "Titre du message",
        ["WebhookMessageBody"] = "Texte du message",
        ["WebhookPreview"] = "APERÇU",
        ["WebhookPreviewOnly"] = "Aperçu uniquement · Rien n’est envoyé",
        ["WebhookPrivate"] = "URL privée · Absente des profils",
        ["WebhookPlaintext"] = "URL enregistrée en clair",
        ["WebhookSendTest"] = "Envoyer un test",
        ["WebhookEditMessage"] = "Modifier le message",
        ["WebhookSending"] = "Envoi…",
        ["WebhookNotTested"] = "URL valide · Non testée",
        ["WebhookMissingURL"] = "Ajoutez une URL de webhook",
        ["WebhookInvalidURL"] = "URL de webhook Discord invalide",
        ["WebhookUnsupported"] = "Requête HTTP indisponible",
        ["WebhookSent"] = "Envoi réussi",
        ["WebhookFailed"] = "Échec de l’envoi",
        ["WebhookUnavailable"] = "Webhook indisponible",
        ["WebhookRejected"] = "Requête refusée",
        ["WebhookRateLimited"] = "Limite d’envoi · Patientez",
        ["WebhookRetryReady"] = "Nouvel essai possible",
        ["WebhookCancelled"] = "Envoi annulé",
        ["WebhookTimeout"] = "Délai de la requête dépassé",
        ["WebhookTestTitle"] = "Test de webhook",
        ["WebhookTestBody"] = "Message de test de Neron.",
        ["DynamicIdle"] = "Non chargé",
        ["DynamicIdleBody"] = "Chargez le contenu quand vous le souhaitez.",
        ["DynamicLoading"] = "Chargement",
        ["DynamicLoadingBody"] = "Récupération du contenu…",
        ["DynamicReady"] = "Prêt",
        ["DynamicReadyBody"] = "Le contenu est prêt.",
        ["DynamicEmpty"] = "Aucun résultat",
        ["DynamicEmptyBody"] = "Rien à afficher. Vous pouvez réessayer.",
        ["DynamicError"] = "Chargement impossible",
        ["DynamicErrorBody"] = "Réessayez. Les détails sont dans le journal du script.",
        ["DynamicLoad"] = "Charger",
        ["DynamicRetry"] = "Réessayer",
        ["DynamicTimeout"] = "La requête a pris trop de temps. Réessayez.",
        ["Settings"] = "Paramètres",
        ["Profiles"] = "Profils",
        ["Themes"] = "Thèmes",
        ["Language"] = "Langue",
        ["General"] = "Général",
        ["Membership"] = "Abonnement",
        ["MembershipBody"] = "Accès Premium ou communauté. À vous de choisir.",
        ["LicenseMonthly"] = "Mensuel",
        ["LicenseLifetime"] = "À vie",
        ["PerMonth"] = "/ mois",
        ["OneTime"] = "paiement unique",
        ["MonthlyAccess"] = "Accès Premium mensuel",
        ["LifetimeAccess"] = "Accès Premium à vie. Un seul paiement.",
        ["BuyMonthly"] = "Acheter pour un mois",
        ["BuyLifetime"] = "Acheter à vie",
        ["BuyLicense"] = "Acheter une licence",
        ["PurchaseCopyHint"] = "Les deux boutons copient le lien de la boutique. Choisissez-y votre licence.",
        ["CommunityTitle"] = "Vous êtes chez vous",
        ["CommunityBody"] = "Partagez vos avis, trouvez de l’aide et suivez PLAK. Rejoindre reste facultatif.",
        ["JoinDiscord"] = "Rejoindre Discord",
        ["CommunityCopyHint"] = "Copie le lien d’invitation",
        ["PlakPremium"] = "PLAK Premium",
        ["PlakCommunity"] = "Communauté PLAK",
        ["LicensePrices"] = "5 $ / mois  ·  12 $ à vie",
        ["PremiumActive"] = "Premium actif",
        ["CopyLinkFailed"] = "Échec de la copie",
        ["PremiumRequired"] = "Premium requis",
        ["BuyPremium"] = "Acheter Premium",
        ["UnlockPremiumFeature"] = "Débloquez %s avec Premium.",
        ["PurchaseNotConfigured"] = "L’achat de Premium n’est pas configuré.",
        ["Premium"] = "Premium",
        ["PremiumBody"] = "État fourni par votre service de validation.",
        ["PremiumStatus"] = "État",
        ["PremiumExpiry"] = "Expire le (UTC)",
        ["PremiumPlan"] = "Formule",
        ["NotVerified"] = "Non vérifié",
        ["Inactive"] = "Inactif",
        ["Expired"] = "Expiré",
        ["NotProvided"] = "Non renseigné",
        ["Tooltips"] = "Infobulles",
        ["Resizable"] = "Autoriser le redimensionnement",
        ["RememberSize"] = "Mémoriser la taille de la fenêtre",
        ["RememberPosition"] = "Mémoriser la position de la fenêtre",
        ["DragToResize"] = "Faites glisser pour redimensionner.",
        ["Close"] = "Fermer",
        ["Create"] = "Créer",
        ["Save"] = "Enregistrer",
        ["Load"] = "Charger",
        ["Rename"] = "Renommer",
        ["Duplicate"] = "Dupliquer",
        ["Delete"] = "Supprimer",
        ["Refresh"] = "Actualiser",
        ["Import"] = "Importer",
        ["Export"] = "Exporter",
        ["Confirm"] = "Confirmer",
        ["Cancel"] = "Annuler",
        ["Autoload"] = "Chargement automatique",
        ["Enable"] = "Activer",
        ["Disable"] = "Désactiver",
        ["Search"] = "Rechercher un paramètre",
        ["NoMatches"] = "Aucun paramètre correspondant",
        ["NoOptions"] = "Aucune option",
        ["None"] = "Aucun",
        ["Select"] = "Sélectionner",
        ["NoProfiles"] = "Aucun profil pour le moment",
        ["ProfileName"] = "Nom du profil",
        ["Saved"] = "Profil enregistré",
        ["Loaded"] = "Profil chargé",
        ["Deleted"] = "Profil supprimé",
        ["Renamed"] = "Profil renommé",
        ["Duplicated"] = "Profil dupliqué",
        ["Imported"] = "Profil importé",
        ["AutoloadEnabled"] = "Chargement automatique activé",
        ["AutoloadDisabled"] = "Chargement automatique désactivé",
        ["ThemeChanged"] = "Thème modifié",
        ["ThemeImported"] = "Thème importé",
        ["InvalidJSON"] = "JSON invalide",
        ["InvalidProfile"] = "Profil invalide",
        ["FilesystemUnavailable"] = "Système de fichiers indisponible",
        ["SaveFailure"] = "Enregistrement impossible",
        ["Failed"] = "Échec de l’opération",
        ["DeleteQuestion"] = "Supprimer ce profil ? Cette action est irréversible.",
        ["ProfileBody"] = "Enregistrez des profils pour ce jeu. Seuls les contrôles dotés d’un flag sont inclus.",
        ["ThemeBody"] = "L’apparence change en direct ; vos contrôles et valeurs restent inchangés.",
        ["LanguageBody"] = "Traduisez l’interface localement. Les libellés personnalisés utilisent votre dictionnaire ; les valeurs ne changent pas.",
        ["GeneralBody"] = "Préférences de fenêtre et fonctions de sauvegarde.",
        ["Accent"] = "Couleur d’accent personnalisée",
        ["ResetAccent"] = "Réinitialiser l’accent",
        ["ThemeJSON"] = "JSON du thème",
        ["ProfileJSON"] = "JSON du profil",
        ["Copy"] = "Copier",
        ["ClipboardUnavailable"] = "Presse-papiers indisponible ; sélectionnez et copiez le texte.",
        ["Copied"] = "Copié",
        ["SilentLoad"] = "Chargement silencieux du profil",
        ["SilentBody"] = "Met à jour les contrôles sans appeler les callbacks du développeur.",
        ["SearchEnabled"] = "Activer la recherche",
        ["Notifications"] = "Afficher les retours système",
        ["PersistenceReady"] = "Sauvegarde disponible",
        ["ProfileExists"] = "Un profil porte déjà ce nom",
        ["MissingProfile"] = "Profil introuvable",
        ["InvalidName"] = "Saisissez un nom de profil valide",
        ["SetAutoload"] = "Utiliser le profil sélectionné",
        ["Active"] = "Actif",
        ["ResolvingGame"] = "Recherche du nom du jeu…",
        ["WindowDestroyed"] = "La fenêtre a été détruite",
        ["Ready"] = "Prêt",
        ["Saving"] = "Enregistrement…",
        ["Loading"] = "Chargement…",
        ["Modified"] = "Modifié",
        ["Selected"] = "Sélectionné",
        ["LoadedWithWarnings"] = "Chargé avec des avertissements",
        ["RestoreFailure"] = "Restauration du profil incomplète",
        ["WaitingForControls"] = "En attente des contrôles",
        ["RestoreSummary"] = "%d restaurés · %d indisponibles · %d échecs",
        ["Basic Settings"] = "Paramètres de base",
        ["Here are the main configuration parameters for the application or system."] = "Les principaux paramètres de l’application ou du système.",
        ["Additional"] = "Compléments",
        ["Misc"] = "Divers",
        ["Enable autostart on system boot"] = "Lancer au démarrage du système",
        ["Show popup notifications"] = "Afficher les notifications contextuelles",
        ["Interface Language"] = "Langue de l’interface",
        ["Theme"] = "Thème",
        ["English"] = "Anglais",
        ["Russian"] = "Russe",
        ["Deutsch"] = "Allemand",
        ["Dark"] = "Sombre",
        ["Light"] = "Clair",
        ["System"] = "Système",
        ["Username"] = "Nom d’utilisateur",
        ["Maximum concurrent downloads"] = "Téléchargements simultanés max.",
        ["Log detail level"] = "Niveau de détail du journal",
        ["Controls how much information is written to the log file. Higher values mean more details."] = "Définit la quantité d’informations du journal. Une valeur élevée ajoute des détails.",
        ["Allowed port range"] = "Plage de ports autorisés",
        ["Preferred server regions"] = "Régions de serveur préférées",
        ["Select regions for potentially faster connection speeds."] = "Choisissez des régions pour une connexion potentiellement plus rapide.",
        ["America (North)"] = "Amérique du Nord",
        ["America (South)"] = "Amérique du Sud",
        ["Europe (Frankfurt)"] = "Europe (Francfort)",
        ["Europe (London)"] = "Europe (Londres)",
        ["Asia (Tokyo)"] = "Asie (Tokyo)",
        ["Asia (Singapore)"] = "Asie (Singapour)",
        ["Active element color"] = "Couleur de l’élément actif",
        ["Use custom background color"] = "Utiliser un fond personnalisé",
        ["Overrides the theme's default background color when checked."] = "Remplace la couleur de fond du thème quand l’option est cochée.",
        ["Custom background color"] = "Couleur de fond personnalisée",
        ["Reset all settings to default"] = "Rétablir tous les paramètres par défaut",
        ["Response timeout range"] = "Plage du délai de réponse",
        ["Enable update checks"] = "Rechercher les mises à jour",
        ["Check for updates when the application starts."] = "Recherche les mises à jour au lancement de l’application.",
        ["Updates"] = "Mises à jour",
        ["Additional settings use their own page and scroll position."] = "Les paramètres complémentaires ont leur propre page et position de défilement.",
        ["INFORMATION"] = "INFORMATIONS",
        ["Local UI only"] = "Interface locale uniquement",
        ["The showcase does not alter gameplay."] = "La démonstration ne modifie pas le jeu.",
        ["Accessibility"] = "Accessibilité",
        ["Input and presentation preferences."] = "Préférences de saisie et d’apparence.",
        ["Enable keyboard navigation"] = "Activer la navigation au clavier",
        ["Display Settings"] = "Paramètres d’affichage",
        ["VISUALIZATION"] = "VISUALISATION",
        ["Parameters affecting the visual representation of data and the interface."] = "Paramètres d’affichage des données et de l’interface.",
        ["Enable secondary display"] = "Activer l’écran secondaire",
        ["Display information"] = "Informations d’affichage",
        ["Color and layout controls follow the same design tokens."] = "Les couleurs et la disposition partagent les mêmes paramètres de style.",
        ["Display grid on charts"] = "Afficher la grille des graphiques",
        ["Automatically starts the application when your computer boots up."] = "Lance automatiquement l’application au démarrage de l’ordinateur.",
        ["Use font anti-aliasing"] = "Lisser les polices",
        ["Makes text appear smoother on screen; may slightly impact performance."] = "Lisse le texte à l’écran ; peut réduire légèrement les performances.",
        ["Default chart type"] = "Type de graphique par défaut",
        ["Line"] = "Courbe",
        ["Bar"] = "Barres",
        ["Pie"] = "Secteurs",
        ["Scatter"] = "Nuage de points",
        ["Chart line thickness"] = "Épaisseur des lignes du graphique",
        ["Inactive element opacity"] = "Opacité des éléments inactifs",
        ["Adjusts transparency of UI elements that are not currently active or hovered over."] = "Règle la transparence des éléments inactifs ou non survolés.",
        ["Interface color scheme"] = "Palette de l’interface",
        ["Contrast"] = "Contraste",
        ["Soft"] = "Doux",
        ["Controls the visual effects when switching between views"] = "Effets visuels lors du changement de vue",
        ["Fast"] = "Rapide",
        ["Smooth"] = "Fluide",
        ["Chart background color"] = "Couleur de fond du graphique",
        ["Data highlight color"] = "Couleur de surbrillance des données",
        ["Font size range"] = "Plage de tailles de police",
        ["Table columns to display"] = "Colonnes du tableau à afficher",
        ["Name"] = "Nom",
        ["Status"] = "État",
        ["Date"] = "Date",
        ["Type"] = "Type",
        ["Watermark text"] = "Texte du filigrane",
        ["Apply visual settings"] = "Appliquer les paramètres visuels",
        ["Contrast range"] = "Plage de contraste",
        ["Adjusts the difference between light and dark areas for better visibility."] = "Règle l’écart entre zones claires et sombres pour mieux voir.",
        ["Profile Management"] = "Gestion des profils",
        ["Advanced Parameters"] = "Paramètres avancés",
        ["MISCELLANEOUS"] = "DIVERS",
        ["Various settings not included in the main categories."] = "Autres paramètres hors des catégories principales.",
        ["Interface scale"] = "Échelle de l’interface",
        ["Enable debug mode"] = "Activer le mode débogage",
        ["Provides more detailed error messages and logging for troubleshooting."] = "Ajoute des détails aux erreurs et journaux pour le diagnostic.",
        ["Send anonymous usage statistics"] = "Envoyer des statistiques anonymes",
        ["Help improve the application by sending non-personal data about how features are used."] = "Aidez à améliorer l’application avec des données d’utilisation non personnelles.",
        ["Temporary files path"] = "Chemin des fichiers temporaires",
        ["Autosave interval"] = "Intervalle de sauvegarde automatique",
        ["Data Sync & Backup"] = "Synchronisation et sauvegarde",
        ["Back up settings"] = "Sauvegarder les paramètres",
        ["Sword"] = "Épée",
        ["Melee"] = "Corps à corps",
        ["Fruit"] = "Fruit",
        ["Auto Farm"] = "Farm automatique",
        ["Combat"] = "Combat",
        ["Distance"] = "Distance",
        ["Speed"] = "Vitesse",
        ["Player"] = "Joueur",
        ["Players"] = "Joueurs",
        ["Interface"] = "Interface",
        ["Behavior"] = "Comportement",
        ["SectionItem"] = "%d paramètre",
        ["SectionItems"] = "%d paramètres",
        ["SettingsIntro"] = "Votre interface, vos préférences.",
        ["ProfilesHint"] = "Enregistrer et restaurer",
        ["ThemesHint"] = "Couleurs et contraste",
        ["LanguageHint"] = "Langue d’affichage",
        ["GeneralHint"] = "Comportement de l’interface",
        ["MembershipHint"] = "Formule et accès",
        ["ThemeSelected"] = "Sélectionné",
        ["AbyssDescription"] = "Bleu encre et accents glacier",
        ["EmberDescription"] = "Anthracite chaud et cuivre",
        ["ThemePreview"] = "Aperçu",
        ["LanguageSelected"] = "Langue actuelle",
    },
    German = {
        ["SpatialInspectorHint"] = "Einstellungen für diesen Bereich",
        ["SpatialCharacter"] = "Charakter",
        ["SpatialMap"] = "Karte",
        ["SpatialEquipment"] = "Ausrüstung",
        ["SpatialEnabled"] = "Aktiviert",
        ["SpatialPriority"] = "Priorität",
        ["SpatialRadius"] = "Radius",
        ["SpatialColor"] = "Farbe",
        ["SpatialOpacity"] = "Deckkraft",
        ["SpatialApplyAll"] = "Auf alle Bereiche anwenden",
        ["SpatialLocalHint"] = "Änderungen gelten nur für den gewählten Bereich.",
        ["SpatialTap"] = "Bereich antippen, um ihn einzustellen.",
        ["SpatialReset"] = "Auswahl zurücksetzen",
        ["SpatialNoSelection"] = "Keine Auswahl",
        ["SpatialHead"] = "Kopf",
        ["SpatialTorso"] = "Rumpf",
        ["SpatialHip"] = "Hüfte",
        ["SpatialLeftUpperArm"] = "Linker Oberarm",
        ["SpatialLeftForearm"] = "Linker Unterarm",
        ["SpatialLeftHand"] = "Linke Hand",
        ["SpatialRightUpperArm"] = "Rechter Oberarm",
        ["SpatialRightForearm"] = "Rechter Unterarm",
        ["SpatialRightHand"] = "Rechte Hand",
        ["SpatialLeftThigh"] = "Linker Oberschenkel",
        ["SpatialLeftShin"] = "Linker Unterschenkel",
        ["SpatialLeftFoot"] = "Linker Fuß",
        ["SpatialRightThigh"] = "Rechter Oberschenkel",
        ["SpatialRightShin"] = "Rechter Unterschenkel",
        ["SpatialRightFoot"] = "Rechter Fuß",
        ["SpatialNorth"] = "Norden",
        ["SpatialCourtyard"] = "Innenhof",
        ["SpatialWest"] = "Westen",
        ["SpatialEast"] = "Osten",
        ["SpatialChest"] = "Brust",
        ["SpatialLegs"] = "Beine",
        ["SpatialFeet"] = "Füße",
        ["SpatialAccessory"] = "Accessoire",
        ["SpatialWeapon"] = "Waffe",
        ["RadialOpen"] = "Radialmenü öffnen",
        ["RadialCancel"] = "Abbrechen",
        ["RadialHint"] = "Halten · Ziehen · Loslassen",
        ["WebhookSampleFields"] = "Status: Abgeschlossen   •   Dauer: 02:34",
        ["WebhookURL"] = "Webhook-URL",
        ["WebhookURLPlaceholder"] = "Discord-Webhook-URL einfügen",
        ["WebhookEvents"] = "Benachrichtigen bei",
        ["WebhookEventsBody"] = "Zu sendende Ereignisse auswählen.",
        ["WebhookMentions"] = "Erwähnungen",
        ["WebhookMentionsBody"] = "Unerwünschte Erwähnungen vermeiden.",
        ["WebhookInterval"] = "Mindestintervall",
        ["WebhookIntervalBody"] = "Doppelte oder zu häufige Mitteilungen vermeiden.",
        ["WebhookMessageTitle"] = "Nachrichtentitel",
        ["WebhookMessageBody"] = "Nachrichtentext",
        ["WebhookPreview"] = "VORSCHAU",
        ["WebhookPreviewOnly"] = "Nur Vorschau · Nichts gesendet",
        ["WebhookPrivate"] = "Private URL · Nicht in Profilen gespeichert",
        ["WebhookPlaintext"] = "URL als Klartext gespeichert",
        ["WebhookSendTest"] = "Test senden",
        ["WebhookEditMessage"] = "Nachricht bearbeiten",
        ["WebhookSending"] = "Wird gesendet…",
        ["WebhookNotTested"] = "URL gültig · Nicht getestet",
        ["WebhookMissingURL"] = "Webhook-URL hinzufügen",
        ["WebhookInvalidURL"] = "Ungültige Discord-Webhook-URL",
        ["WebhookUnsupported"] = "HTTP-Anfrage nicht verfügbar",
        ["WebhookSent"] = "Erfolgreich gesendet",
        ["WebhookFailed"] = "Senden fehlgeschlagen",
        ["WebhookUnavailable"] = "Webhook nicht verfügbar",
        ["WebhookRejected"] = "Anfrage abgelehnt",
        ["WebhookRateLimited"] = "Anfragelimit erreicht · Bitte warten",
        ["WebhookRetryReady"] = "Bereit für neuen Versuch",
        ["WebhookCancelled"] = "Senden abgebrochen",
        ["WebhookTimeout"] = "Zeitüberschreitung der Anfrage",
        ["WebhookTestTitle"] = "Webhook-Test",
        ["WebhookTestBody"] = "Testnachricht von Neron.",
        ["DynamicIdle"] = "Nicht geladen",
        ["DynamicIdleBody"] = "Inhalt laden, wenn Sie bereit sind.",
        ["DynamicLoading"] = "Wird geladen",
        ["DynamicLoadingBody"] = "Inhalt wird abgerufen…",
        ["DynamicReady"] = "Bereit",
        ["DynamicReadyBody"] = "Inhalt ist bereit.",
        ["DynamicEmpty"] = "Keine Ergebnisse",
        ["DynamicEmptyBody"] = "Noch nichts anzuzeigen. Erneut versuchen.",
        ["DynamicError"] = "Laden nicht möglich",
        ["DynamicErrorBody"] = "Erneut versuchen. Details stehen im Skriptprotokoll.",
        ["DynamicLoad"] = "Laden",
        ["DynamicRetry"] = "Erneut versuchen",
        ["DynamicTimeout"] = "Die Anfrage dauerte zu lange. Erneut versuchen.",
        ["Settings"] = "Einstellungen",
        ["Profiles"] = "Profile",
        ["Themes"] = "Designs",
        ["Language"] = "Sprache",
        ["General"] = "Allgemein",
        ["Membership"] = "Mitgliedschaft",
        ["MembershipBody"] = "Premium-Zugang oder Community. Sie entscheiden.",
        ["LicenseMonthly"] = "Monatlich",
        ["LicenseLifetime"] = "Lebenslang",
        ["PerMonth"] = "/ Monat",
        ["OneTime"] = "einmalig",
        ["MonthlyAccess"] = "Monatlicher Premium-Zugang",
        ["LifetimeAccess"] = "Premium-Zugang auf Lebenszeit. Einmal zahlen.",
        ["BuyMonthly"] = "Monatslizenz kaufen",
        ["BuyLifetime"] = "Lebenslang kaufen",
        ["BuyLicense"] = "Lizenz kaufen",
        ["PurchaseCopyHint"] = "Beide Schaltflächen kopieren den Shop-Link. Lizenz im Shop wählen.",
        ["CommunityTitle"] = "Hier gehören Sie dazu",
        ["CommunityBody"] = "Feedback, Hilfe und Neuigkeiten zu PLAK. Der Beitritt ist freiwillig.",
        ["JoinDiscord"] = "Discord beitreten",
        ["CommunityCopyHint"] = "Kopiert den Einladungslink",
        ["PlakPremium"] = "PLAK Premium",
        ["PlakCommunity"] = "PLAK-Community",
        ["LicensePrices"] = "5 $ / Monat  ·  12 $ lebenslang",
        ["PremiumActive"] = "Premium aktiv",
        ["CopyLinkFailed"] = "Kopieren fehlgeschlagen",
        ["PremiumRequired"] = "Premium erforderlich",
        ["BuyPremium"] = "Premium kaufen",
        ["UnlockPremiumFeature"] = "%s mit Premium freischalten.",
        ["PurchaseNotConfigured"] = "Der Premium-Kauf ist nicht eingerichtet.",
        ["Premium"] = "Premium",
        ["PremiumBody"] = "Status von Ihrem Validierungsdienst.",
        ["PremiumStatus"] = "Status",
        ["PremiumExpiry"] = "Läuft ab (UTC)",
        ["PremiumPlan"] = "Tarif",
        ["NotVerified"] = "Nicht verifiziert",
        ["Inactive"] = "Inaktiv",
        ["Expired"] = "Abgelaufen",
        ["NotProvided"] = "Nicht angegeben",
        ["Tooltips"] = "Hinweistexte",
        ["Resizable"] = "Fenstergröße änderbar",
        ["RememberSize"] = "Fenstergröße merken",
        ["RememberPosition"] = "Fensterposition merken",
        ["DragToResize"] = "Zum Ändern der Fenstergröße ziehen.",
        ["Close"] = "Schließen",
        ["Create"] = "Erstellen",
        ["Save"] = "Speichern",
        ["Load"] = "Laden",
        ["Rename"] = "Umbenennen",
        ["Duplicate"] = "Duplizieren",
        ["Delete"] = "Löschen",
        ["Refresh"] = "Aktualisieren",
        ["Import"] = "Importieren",
        ["Export"] = "Exportieren",
        ["Confirm"] = "Bestätigen",
        ["Cancel"] = "Abbrechen",
        ["Autoload"] = "Automatisch laden",
        ["Enable"] = "Aktivieren",
        ["Disable"] = "Deaktivieren",
        ["Search"] = "Einstellung suchen",
        ["NoMatches"] = "Keine passenden Einstellungen",
        ["NoOptions"] = "Keine Optionen",
        ["None"] = "Keine",
        ["Select"] = "Auswählen",
        ["NoProfiles"] = "Noch keine Profile",
        ["ProfileName"] = "Profilname",
        ["Saved"] = "Profil gespeichert",
        ["Loaded"] = "Profil geladen",
        ["Deleted"] = "Profil gelöscht",
        ["Renamed"] = "Profil umbenannt",
        ["Duplicated"] = "Profil dupliziert",
        ["Imported"] = "Profil importiert",
        ["AutoloadEnabled"] = "Automatisches Laden aktiviert",
        ["AutoloadDisabled"] = "Automatisches Laden deaktiviert",
        ["ThemeChanged"] = "Design geändert",
        ["ThemeImported"] = "Design importiert",
        ["InvalidJSON"] = "Ungültiges JSON",
        ["InvalidProfile"] = "Ungültiges Profil",
        ["FilesystemUnavailable"] = "Dateisystem nicht verfügbar",
        ["SaveFailure"] = "Speichern nicht möglich",
        ["Failed"] = "Vorgang fehlgeschlagen",
        ["DeleteQuestion"] = "Dieses Profil löschen? Dies kann nicht rückgängig gemacht werden.",
        ["ProfileBody"] = "Benannte Konfigurationen für dieses Spiel speichern. Nur Steuerelemente mit Flag werden erfasst.",
        ["ThemeBody"] = "Das Design ändert sich sofort; Steuerelemente und Werte bleiben erhalten.",
        ["LanguageBody"] = "Die Oberfläche wird lokal übersetzt. Eigene Beschriftungen nutzen Ihr Wörterbuch; Werte bleiben unverändert.",
        ["GeneralBody"] = "Fenstereinstellungen und Speicherfunktionen.",
        ["Accent"] = "Eigene Akzentfarbe",
        ["ResetAccent"] = "Akzentfarbe zurücksetzen",
        ["ThemeJSON"] = "Design-JSON",
        ["ProfileJSON"] = "Profil-JSON",
        ["Copy"] = "Kopieren",
        ["ClipboardUnavailable"] = "Zwischenablage nicht verfügbar; Text markieren und kopieren.",
        ["Copied"] = "Kopiert",
        ["SilentLoad"] = "Profil ohne Callbacks laden",
        ["SilentBody"] = "Steuerelemente ohne Entwickler-Callbacks aktualisieren.",
        ["SearchEnabled"] = "Suche aktivieren",
        ["Notifications"] = "Systemmeldungen anzeigen",
        ["PersistenceReady"] = "Speicherfunktion bereit",
        ["ProfileExists"] = "Ein Profil mit diesem Namen existiert bereits",
        ["MissingProfile"] = "Profil nicht gefunden",
        ["InvalidName"] = "Gültigen Profilnamen eingeben",
        ["SetAutoload"] = "Ausgewähltes Profil verwenden",
        ["Active"] = "Aktiv",
        ["ResolvingGame"] = "Spielname wird ermittelt…",
        ["WindowDestroyed"] = "Fenster wurde zerstört",
        ["Ready"] = "Bereit",
        ["Saving"] = "Wird gespeichert…",
        ["Loading"] = "Wird geladen…",
        ["Modified"] = "Geändert",
        ["Selected"] = "Ausgewählt",
        ["LoadedWithWarnings"] = "Mit Warnungen geladen",
        ["RestoreFailure"] = "Profil nicht vollständig wiederhergestellt",
        ["WaitingForControls"] = "Warten auf Steuerelemente",
        ["RestoreSummary"] = "%d wiederhergestellt · %d nicht verfügbar · %d fehlgeschlagen",
        ["Basic Settings"] = "Grundeinstellungen",
        ["Here are the main configuration parameters for the application or system."] = "Die wichtigsten Einstellungen für die Anwendung oder das System.",
        ["Additional"] = "Weitere",
        ["Misc"] = "Sonstiges",
        ["Enable autostart on system boot"] = "Beim Systemstart automatisch starten",
        ["Show popup notifications"] = "Popup-Benachrichtigungen anzeigen",
        ["Interface Language"] = "Oberflächensprache",
        ["Theme"] = "Design",
        ["English"] = "Englisch",
        ["Russian"] = "Russisch",
        ["Deutsch"] = "Deutsch",
        ["Dark"] = "Dunkel",
        ["Light"] = "Hell",
        ["System"] = "System",
        ["Username"] = "Benutzername",
        ["Maximum concurrent downloads"] = "Maximale gleichzeitige Downloads",
        ["Log detail level"] = "Protokolldetailgrad",
        ["Controls how much information is written to the log file. Higher values mean more details."] = "Bestimmt den Umfang der Protokolldatei. Höhere Werte liefern mehr Details.",
        ["Allowed port range"] = "Erlaubter Portbereich",
        ["Preferred server regions"] = "Bevorzugte Serverregionen",
        ["Select regions for potentially faster connection speeds."] = "Regionen für eine möglicherweise schnellere Verbindung wählen.",
        ["America (North)"] = "Nordamerika",
        ["America (South)"] = "Südamerika",
        ["Europe (Frankfurt)"] = "Europa (Frankfurt)",
        ["Europe (London)"] = "Europa (London)",
        ["Asia (Tokyo)"] = "Asien (Tokio)",
        ["Asia (Singapore)"] = "Asien (Singapur)",
        ["Active element color"] = "Farbe aktiver Elemente",
        ["Use custom background color"] = "Eigene Hintergrundfarbe verwenden",
        ["Overrides the theme's default background color when checked."] = "Ersetzt bei Aktivierung die Standard-Hintergrundfarbe des Designs.",
        ["Custom background color"] = "Eigene Hintergrundfarbe",
        ["Reset all settings to default"] = "Alle Einstellungen zurücksetzen",
        ["Response timeout range"] = "Bereich der Antwortzeitüberschreitung",
        ["Enable update checks"] = "Nach Updates suchen",
        ["Check for updates when the application starts."] = "Beim Anwendungsstart nach Updates suchen.",
        ["Updates"] = "Updates",
        ["Additional settings use their own page and scroll position."] = "Weitere Einstellungen haben eine eigene Seite und Bildlaufposition.",
        ["INFORMATION"] = "INFORMATIONEN",
        ["Local UI only"] = "Nur lokale Oberfläche",
        ["The showcase does not alter gameplay."] = "Die Demo verändert nicht das Spielgeschehen.",
        ["Accessibility"] = "Barrierefreiheit",
        ["Input and presentation preferences."] = "Eingabe- und Darstellungseinstellungen.",
        ["Enable keyboard navigation"] = "Tastaturnavigation aktivieren",
        ["Display Settings"] = "Anzeigeeinstellungen",
        ["VISUALIZATION"] = "DARSTELLUNG",
        ["Parameters affecting the visual representation of data and the interface."] = "Einstellungen zur Darstellung von Daten und Oberfläche.",
        ["Enable secondary display"] = "Zweitbildschirm aktivieren",
        ["Display information"] = "Anzeigeinformationen",
        ["Color and layout controls follow the same design tokens."] = "Farb- und Layoutregler nutzen dieselben Designvorgaben.",
        ["Display grid on charts"] = "Raster in Diagrammen anzeigen",
        ["Automatically starts the application when your computer boots up."] = "Startet die Anwendung beim Hochfahren des Computers automatisch.",
        ["Use font anti-aliasing"] = "Schriftglättung verwenden",
        ["Makes text appear smoother on screen; may slightly impact performance."] = "Glättet Text auf dem Bildschirm; kann die Leistung leicht beeinträchtigen.",
        ["Default chart type"] = "Standarddiagrammtyp",
        ["Line"] = "Linie",
        ["Bar"] = "Balken",
        ["Pie"] = "Kreis",
        ["Scatter"] = "Streuung",
        ["Chart line thickness"] = "Linienstärke im Diagramm",
        ["Inactive element opacity"] = "Deckkraft inaktiver Elemente",
        ["Adjusts transparency of UI elements that are not currently active or hovered over."] = "Regelt die Transparenz inaktiver oder nicht überfahrener Elemente.",
        ["Interface color scheme"] = "Farbschema der Oberfläche",
        ["Contrast"] = "Kontrast",
        ["Soft"] = "Weich",
        ["Controls the visual effects when switching between views"] = "Visuelle Effekte beim Ansichtswechsel",
        ["Fast"] = "Schnell",
        ["Smooth"] = "Sanft",
        ["Chart background color"] = "Hintergrundfarbe des Diagramms",
        ["Data highlight color"] = "Hervorhebungsfarbe für Daten",
        ["Font size range"] = "Schriftgrößenbereich",
        ["Table columns to display"] = "Anzuzeigende Tabellenspalten",
        ["Name"] = "Name",
        ["Status"] = "Status",
        ["Date"] = "Datum",
        ["Type"] = "Typ",
        ["Watermark text"] = "Wasserzeichentext",
        ["Apply visual settings"] = "Anzeigeeinstellungen anwenden",
        ["Contrast range"] = "Kontrastbereich",
        ["Adjusts the difference between light and dark areas for better visibility."] = "Regelt den Unterschied zwischen hellen und dunklen Bereichen für bessere Sichtbarkeit.",
        ["Profile Management"] = "Profilverwaltung",
        ["Advanced Parameters"] = "Erweiterte Parameter",
        ["MISCELLANEOUS"] = "SONSTIGES",
        ["Various settings not included in the main categories."] = "Weitere Einstellungen außerhalb der Hauptkategorien.",
        ["Interface scale"] = "Oberflächenskalierung",
        ["Enable debug mode"] = "Debugmodus aktivieren",
        ["Provides more detailed error messages and logging for troubleshooting."] = "Ausführlichere Fehlermeldungen und Protokolle zur Fehlerbehebung.",
        ["Send anonymous usage statistics"] = "Anonyme Nutzungsstatistiken senden",
        ["Help improve the application by sending non-personal data about how features are used."] = "Die Anwendung mit nicht personenbezogenen Daten zur Funktionsnutzung verbessern.",
        ["Temporary files path"] = "Pfad für temporäre Dateien",
        ["Autosave interval"] = "Intervall für automatisches Speichern",
        ["Data Sync & Backup"] = "Datensynchronisierung und Sicherung",
        ["Back up settings"] = "Einstellungen sichern",
        ["Sword"] = "Schwert",
        ["Melee"] = "Nahkampf",
        ["Fruit"] = "Frucht",
        ["Auto Farm"] = "Automatisch farmen",
        ["Combat"] = "Kampf",
        ["Distance"] = "Entfernung",
        ["Speed"] = "Geschwindigkeit",
        ["Player"] = "Spieler",
        ["Players"] = "Spieler",
        ["Interface"] = "Oberfläche",
        ["Behavior"] = "Verhalten",
        ["SectionItem"] = "%d Einstellung",
        ["SectionItems"] = "%d Einstellungen",
        ["SettingsIntro"] = "Ihre Oberfläche, Ihre Vorlieben.",
        ["ProfilesHint"] = "Speichern und wiederherstellen",
        ["ThemesHint"] = "Farben und Kontrast",
        ["LanguageHint"] = "Anzeigesprache",
        ["GeneralHint"] = "Verhalten der Oberfläche",
        ["MembershipHint"] = "Tarif und Zugang",
        ["ThemeSelected"] = "Ausgewählt",
        ["AbyssDescription"] = "Tintenblau mit Gletscherakzenten",
        ["EmberDescription"] = "Warmes Anthrazit und Kupfer",
        ["ThemePreview"] = "Vorschau",
        ["LanguageSelected"] = "Aktuelle Sprache",
    },
    Italian = {
        ["SpatialInspectorHint"] = "Impostazioni di questa zona",
        ["SpatialCharacter"] = "Personaggio",
        ["SpatialMap"] = "Mappa",
        ["SpatialEquipment"] = "Equipaggiamento",
        ["SpatialEnabled"] = "Attivato",
        ["SpatialPriority"] = "Priorità",
        ["SpatialRadius"] = "Raggio",
        ["SpatialColor"] = "Colore",
        ["SpatialOpacity"] = "Opacità",
        ["SpatialApplyAll"] = "Applica a tutte le zone",
        ["SpatialLocalHint"] = "Le modifiche riguardano solo la zona selezionata.",
        ["SpatialTap"] = "Tocca una zona per modificarne le impostazioni.",
        ["SpatialReset"] = "Reimposta selezione",
        ["SpatialNoSelection"] = "Nessuna selezione",
        ["SpatialHead"] = "Testa",
        ["SpatialTorso"] = "Torso",
        ["SpatialHip"] = "Anca",
        ["SpatialLeftUpperArm"] = "Braccio sinistro",
        ["SpatialLeftForearm"] = "Avambraccio sinistro",
        ["SpatialLeftHand"] = "Mano sinistra",
        ["SpatialRightUpperArm"] = "Braccio destro",
        ["SpatialRightForearm"] = "Avambraccio destro",
        ["SpatialRightHand"] = "Mano destra",
        ["SpatialLeftThigh"] = "Coscia sinistra",
        ["SpatialLeftShin"] = "Tibia sinistra",
        ["SpatialLeftFoot"] = "Piede sinistro",
        ["SpatialRightThigh"] = "Coscia destra",
        ["SpatialRightShin"] = "Tibia destra",
        ["SpatialRightFoot"] = "Piede destro",
        ["SpatialNorth"] = "Nord",
        ["SpatialCourtyard"] = "Cortile",
        ["SpatialWest"] = "Ovest",
        ["SpatialEast"] = "Est",
        ["SpatialChest"] = "Petto",
        ["SpatialLegs"] = "Gambe",
        ["SpatialFeet"] = "Piedi",
        ["SpatialAccessory"] = "Accessorio",
        ["SpatialWeapon"] = "Arma",
        ["RadialOpen"] = "Apri menu radiale",
        ["RadialCancel"] = "Annulla",
        ["RadialHint"] = "Tieni premuto · Trascina · Rilascia",
        ["WebhookSampleFields"] = "Stato: Completato   •   Durata: 02:34",
        ["WebhookURL"] = "URL del webhook",
        ["WebhookURLPlaceholder"] = "Incolla l’URL del webhook Discord",
        ["WebhookEvents"] = "Notifica per",
        ["WebhookEventsBody"] = "Scegli gli eventi da inviare.",
        ["WebhookMentions"] = "Menzioni",
        ["WebhookMentionsBody"] = "Evita menzioni indesiderate.",
        ["WebhookInterval"] = "Intervallo minimo",
        ["WebhookIntervalBody"] = "Evita notifiche duplicate o troppo frequenti.",
        ["WebhookMessageTitle"] = "Titolo del messaggio",
        ["WebhookMessageBody"] = "Testo del messaggio",
        ["WebhookPreview"] = "ANTEPRIMA",
        ["WebhookPreviewOnly"] = "Solo anteprima · Nessun invio",
        ["WebhookPrivate"] = "URL privato · Non salvato nei profili",
        ["WebhookPlaintext"] = "URL salvato in chiaro",
        ["WebhookSendTest"] = "Invia test",
        ["WebhookEditMessage"] = "Modifica messaggio",
        ["WebhookSending"] = "Invio…",
        ["WebhookNotTested"] = "URL valido · Non testato",
        ["WebhookMissingURL"] = "Aggiungi un URL webhook",
        ["WebhookInvalidURL"] = "URL webhook Discord non valido",
        ["WebhookUnsupported"] = "Richiesta HTTP non disponibile",
        ["WebhookSent"] = "Invio riuscito",
        ["WebhookFailed"] = "Invio non riuscito",
        ["WebhookUnavailable"] = "Webhook non disponibile",
        ["WebhookRejected"] = "Richiesta rifiutata",
        ["WebhookRateLimited"] = "Limite di invio · Attendi",
        ["WebhookRetryReady"] = "Pronto per riprovare",
        ["WebhookCancelled"] = "Invio annullato",
        ["WebhookTimeout"] = "Tempo della richiesta scaduto",
        ["WebhookTestTitle"] = "Test webhook",
        ["WebhookTestBody"] = "Messaggio di prova da Neron.",
        ["DynamicIdle"] = "Non caricato",
        ["DynamicIdleBody"] = "Carica il contenuto quando vuoi.",
        ["DynamicLoading"] = "Caricamento",
        ["DynamicLoadingBody"] = "Recupero dei contenuti…",
        ["DynamicReady"] = "Pronto",
        ["DynamicReadyBody"] = "Il contenuto è pronto.",
        ["DynamicEmpty"] = "Nessun risultato",
        ["DynamicEmptyBody"] = "Nulla da mostrare. Puoi riprovare.",
        ["DynamicError"] = "Impossibile caricare",
        ["DynamicErrorBody"] = "Riprova. I dettagli sono nel registro dello script.",
        ["DynamicLoad"] = "Carica",
        ["DynamicRetry"] = "Riprova",
        ["DynamicTimeout"] = "La richiesta ha impiegato troppo tempo. Riprova.",
        ["Settings"] = "Impostazioni",
        ["Profiles"] = "Profili",
        ["Themes"] = "Temi",
        ["Language"] = "Lingua",
        ["General"] = "Generali",
        ["Membership"] = "Abbonamento",
        ["MembershipBody"] = "Accesso Premium o community. Scegli tu.",
        ["LicenseMonthly"] = "Mensile",
        ["LicenseLifetime"] = "A vita",
        ["PerMonth"] = "/ mese",
        ["OneTime"] = "una tantum",
        ["MonthlyAccess"] = "Accesso Premium mensile",
        ["LifetimeAccess"] = "Accesso Premium a vita. Un solo pagamento.",
        ["BuyMonthly"] = "Acquista mensile",
        ["BuyLifetime"] = "Acquista a vita",
        ["BuyLicense"] = "Acquista licenza",
        ["PurchaseCopyHint"] = "Entrambi i pulsanti copiano il link del negozio. Scegli lì la licenza.",
        ["CommunityTitle"] = "Qui sei a casa",
        ["CommunityBody"] = "Condividi idee, trova aiuto e segui le novità PLAK. Partecipare è facoltativo.",
        ["JoinDiscord"] = "Unisciti a Discord",
        ["CommunityCopyHint"] = "Copia il link d’invito",
        ["PlakPremium"] = "PLAK Premium",
        ["PlakCommunity"] = "Community PLAK",
        ["LicensePrices"] = "5 $ / mese  ·  12 $ a vita",
        ["PremiumActive"] = "Premium attivo",
        ["CopyLinkFailed"] = "Copia non riuscita",
        ["PremiumRequired"] = "Premium richiesto",
        ["BuyPremium"] = "Acquista Premium",
        ["UnlockPremiumFeature"] = "Sblocca %s con Premium.",
        ["PurchaseNotConfigured"] = "L’acquisto di Premium non è configurato.",
        ["Premium"] = "Premium",
        ["PremiumBody"] = "Stato fornito dal tuo servizio di verifica.",
        ["PremiumStatus"] = "Stato",
        ["PremiumExpiry"] = "Scadenza (UTC)",
        ["PremiumPlan"] = "Piano",
        ["NotVerified"] = "Non verificato",
        ["Inactive"] = "Inattivo",
        ["Expired"] = "Scaduto",
        ["NotProvided"] = "Non specificato",
        ["Tooltips"] = "Suggerimenti",
        ["Resizable"] = "Consenti ridimensionamento",
        ["RememberSize"] = "Ricorda dimensioni finestra",
        ["RememberPosition"] = "Ricorda posizione finestra",
        ["DragToResize"] = "Trascina per ridimensionare la finestra.",
        ["Close"] = "Chiudi",
        ["Create"] = "Crea",
        ["Save"] = "Salva",
        ["Load"] = "Carica",
        ["Rename"] = "Rinomina",
        ["Duplicate"] = "Duplica",
        ["Delete"] = "Elimina",
        ["Refresh"] = "Aggiorna",
        ["Import"] = "Importa",
        ["Export"] = "Esporta",
        ["Confirm"] = "Conferma",
        ["Cancel"] = "Annulla",
        ["Autoload"] = "Caricamento automatico",
        ["Enable"] = "Attiva",
        ["Disable"] = "Disattiva",
        ["Search"] = "Cerca un’impostazione",
        ["NoMatches"] = "Nessuna impostazione trovata",
        ["NoOptions"] = "Nessuna opzione",
        ["None"] = "Nessuno",
        ["Select"] = "Seleziona",
        ["NoProfiles"] = "Ancora nessun profilo",
        ["ProfileName"] = "Nome del profilo",
        ["Saved"] = "Profilo salvato",
        ["Loaded"] = "Profilo caricato",
        ["Deleted"] = "Profilo eliminato",
        ["Renamed"] = "Profilo rinominato",
        ["Duplicated"] = "Profilo duplicato",
        ["Imported"] = "Profilo importato",
        ["AutoloadEnabled"] = "Caricamento automatico attivo",
        ["AutoloadDisabled"] = "Caricamento automatico disattivato",
        ["ThemeChanged"] = "Tema cambiato",
        ["ThemeImported"] = "Tema importato",
        ["InvalidJSON"] = "JSON non valido",
        ["InvalidProfile"] = "Profilo non valido",
        ["FilesystemUnavailable"] = "File system non disponibile",
        ["SaveFailure"] = "Impossibile salvare",
        ["Failed"] = "Operazione non riuscita",
        ["DeleteQuestion"] = "Eliminare questo profilo? L’azione è irreversibile.",
        ["ProfileBody"] = "Salva configurazioni per questo gioco. Sono inclusi solo i controlli con un flag.",
        ["ThemeBody"] = "L’aspetto cambia subito; controlli e valori restano invariati.",
        ["LanguageBody"] = "Traduci l’interfaccia localmente. Le etichette personalizzate usano il tuo dizionario; i valori non cambiano.",
        ["GeneralBody"] = "Preferenze della finestra e funzioni di salvataggio.",
        ["Accent"] = "Colore d’accento personalizzato",
        ["ResetAccent"] = "Reimposta accento",
        ["ThemeJSON"] = "JSON del tema",
        ["ProfileJSON"] = "JSON del profilo",
        ["Copy"] = "Copia",
        ["ClipboardUnavailable"] = "Appunti non disponibili; seleziona e copia il testo.",
        ["Copied"] = "Copiato",
        ["SilentLoad"] = "Carica profilo senza callback",
        ["SilentBody"] = "Aggiorna i controlli senza eseguire i callback dello sviluppatore.",
        ["SearchEnabled"] = "Attiva ricerca",
        ["Notifications"] = "Mostra messaggi di sistema",
        ["PersistenceReady"] = "Salvataggio disponibile",
        ["ProfileExists"] = "Esiste già un profilo con questo nome",
        ["MissingProfile"] = "Profilo non trovato",
        ["InvalidName"] = "Inserisci un nome profilo valido",
        ["SetAutoload"] = "Usa profilo selezionato",
        ["Active"] = "Attivo",
        ["ResolvingGame"] = "Ricerca del nome del gioco…",
        ["WindowDestroyed"] = "La finestra è stata distrutta",
        ["Ready"] = "Pronto",
        ["Saving"] = "Salvataggio…",
        ["Loading"] = "Caricamento…",
        ["Modified"] = "Modificato",
        ["Selected"] = "Selezionato",
        ["LoadedWithWarnings"] = "Caricato con avvisi",
        ["RestoreFailure"] = "Profilo non ripristinato completamente",
        ["WaitingForControls"] = "In attesa dei controlli",
        ["RestoreSummary"] = "%d ripristinati · %d non disponibili · %d non riusciti",
        ["Basic Settings"] = "Impostazioni di base",
        ["Here are the main configuration parameters for the application or system."] = "I principali parametri di configurazione dell’applicazione o del sistema.",
        ["Additional"] = "Aggiuntive",
        ["Misc"] = "Varie",
        ["Enable autostart on system boot"] = "Avvia all’accensione del sistema",
        ["Show popup notifications"] = "Mostra notifiche popup",
        ["Interface Language"] = "Lingua dell’interfaccia",
        ["Theme"] = "Tema",
        ["English"] = "Inglese",
        ["Russian"] = "Russo",
        ["Deutsch"] = "Tedesco",
        ["Dark"] = "Scuro",
        ["Light"] = "Chiaro",
        ["System"] = "Sistema",
        ["Username"] = "Nome utente",
        ["Maximum concurrent downloads"] = "Download simultanei massimi",
        ["Log detail level"] = "Livello di dettaglio del registro",
        ["Controls how much information is written to the log file. Higher values mean more details."] = "Regola le informazioni nel registro. Valori più alti aggiungono dettagli.",
        ["Allowed port range"] = "Intervallo di porte consentite",
        ["Preferred server regions"] = "Regioni server preferite",
        ["Select regions for potentially faster connection speeds."] = "Scegli le regioni per una connessione potenzialmente più veloce.",
        ["America (North)"] = "America del Nord",
        ["America (South)"] = "America del Sud",
        ["Europe (Frankfurt)"] = "Europa (Francoforte)",
        ["Europe (London)"] = "Europa (Londra)",
        ["Asia (Tokyo)"] = "Asia (Tokyo)",
        ["Asia (Singapore)"] = "Asia (Singapore)",
        ["Active element color"] = "Colore dell’elemento attivo",
        ["Use custom background color"] = "Usa sfondo personalizzato",
        ["Overrides the theme's default background color when checked."] = "Sostituisce lo sfondo predefinito del tema se selezionato.",
        ["Custom background color"] = "Colore di sfondo personalizzato",
        ["Reset all settings to default"] = "Ripristina tutte le impostazioni",
        ["Response timeout range"] = "Intervallo del timeout di risposta",
        ["Enable update checks"] = "Verifica aggiornamenti",
        ["Check for updates when the application starts."] = "Controlla gli aggiornamenti all’avvio dell’applicazione.",
        ["Updates"] = "Aggiornamenti",
        ["Additional settings use their own page and scroll position."] = "Le impostazioni aggiuntive hanno pagina e scorrimento indipendenti.",
        ["INFORMATION"] = "INFORMAZIONI",
        ["Local UI only"] = "Solo interfaccia locale",
        ["The showcase does not alter gameplay."] = "La demo non modifica il gioco.",
        ["Accessibility"] = "Accessibilità",
        ["Input and presentation preferences."] = "Preferenze di input e aspetto.",
        ["Enable keyboard navigation"] = "Attiva navigazione da tastiera",
        ["Display Settings"] = "Impostazioni schermo",
        ["VISUALIZATION"] = "VISUALIZZAZIONE",
        ["Parameters affecting the visual representation of data and the interface."] = "Parametri di visualizzazione dei dati e dell’interfaccia.",
        ["Enable secondary display"] = "Attiva schermo secondario",
        ["Display information"] = "Informazioni schermo",
        ["Color and layout controls follow the same design tokens."] = "I controlli di colore e layout usano gli stessi parametri di stile.",
        ["Display grid on charts"] = "Mostra griglia nei grafici",
        ["Automatically starts the application when your computer boots up."] = "Avvia automaticamente l’applicazione all’accensione del computer.",
        ["Use font anti-aliasing"] = "Usa antialiasing dei caratteri",
        ["Makes text appear smoother on screen; may slightly impact performance."] = "Rende il testo più uniforme; può ridurre leggermente le prestazioni.",
        ["Default chart type"] = "Tipo di grafico predefinito",
        ["Line"] = "Linee",
        ["Bar"] = "Barre",
        ["Pie"] = "Torta",
        ["Scatter"] = "Dispersione",
        ["Chart line thickness"] = "Spessore delle linee del grafico",
        ["Inactive element opacity"] = "Opacità degli elementi inattivi",
        ["Adjusts transparency of UI elements that are not currently active or hovered over."] = "Regola la trasparenza degli elementi inattivi o non puntati.",
        ["Interface color scheme"] = "Schema colori dell’interfaccia",
        ["Contrast"] = "Contrasto",
        ["Soft"] = "Tenue",
        ["Controls the visual effects when switching between views"] = "Effetti visivi nel cambio di vista",
        ["Fast"] = "Rapido",
        ["Smooth"] = "Fluido",
        ["Chart background color"] = "Colore di sfondo del grafico",
        ["Data highlight color"] = "Colore di evidenziazione dei dati",
        ["Font size range"] = "Intervallo dimensioni caratteri",
        ["Table columns to display"] = "Colonne della tabella da mostrare",
        ["Name"] = "Nome",
        ["Status"] = "Stato",
        ["Date"] = "Data",
        ["Type"] = "Tipo",
        ["Watermark text"] = "Testo della filigrana",
        ["Apply visual settings"] = "Applica impostazioni visive",
        ["Contrast range"] = "Intervallo di contrasto",
        ["Adjusts the difference between light and dark areas for better visibility."] = "Regola la differenza tra aree chiare e scure per una migliore visibilità.",
        ["Profile Management"] = "Gestione profili",
        ["Advanced Parameters"] = "Parametri avanzati",
        ["MISCELLANEOUS"] = "VARIE",
        ["Various settings not included in the main categories."] = "Altre impostazioni fuori dalle categorie principali.",
        ["Interface scale"] = "Scala dell’interfaccia",
        ["Enable debug mode"] = "Attiva modalità debug",
        ["Provides more detailed error messages and logging for troubleshooting."] = "Aggiunge dettagli a errori e registri per la diagnosi.",
        ["Send anonymous usage statistics"] = "Invia statistiche anonime",
        ["Help improve the application by sending non-personal data about how features are used."] = "Aiuta a migliorare l’applicazione con dati non personali sull’uso delle funzioni.",
        ["Temporary files path"] = "Percorso file temporanei",
        ["Autosave interval"] = "Intervallo salvataggio automatico",
        ["Data Sync & Backup"] = "Sincronizzazione e backup",
        ["Back up settings"] = "Esegui backup impostazioni",
        ["Sword"] = "Spada",
        ["Melee"] = "Corpo a corpo",
        ["Fruit"] = "Frutto",
        ["Auto Farm"] = "Farm automatico",
        ["Combat"] = "Combattimento",
        ["Distance"] = "Distanza",
        ["Speed"] = "Velocità",
        ["Player"] = "Giocatore",
        ["Players"] = "Giocatori",
        ["Interface"] = "Interfaccia",
        ["Behavior"] = "Comportamento",
        ["SectionItem"] = "%d impostazione",
        ["SectionItems"] = "%d impostazioni",
        ["SettingsIntro"] = "La tua interfaccia, le tue preferenze.",
        ["ProfilesHint"] = "Salva e ripristina",
        ["ThemesHint"] = "Colori e contrasto",
        ["LanguageHint"] = "Lingua di visualizzazione",
        ["GeneralHint"] = "Comportamento dell’interfaccia",
        ["MembershipHint"] = "Piano e accesso",
        ["ThemeSelected"] = "Selezionato",
        ["AbyssDescription"] = "Blu inchiostro e accenti glaciali",
        ["EmberDescription"] = "Antracite calda e rame",
        ["ThemePreview"] = "Anteprima",
        ["LanguageSelected"] = "Lingua attuale",
    },
    Turkish = {
        ["SpatialInspectorHint"] = "Bu bölgenin ayarları",
        ["SpatialCharacter"] = "Karakter",
        ["SpatialMap"] = "Harita",
        ["SpatialEquipment"] = "Ekipman",
        ["SpatialEnabled"] = "Etkin",
        ["SpatialPriority"] = "Öncelik",
        ["SpatialRadius"] = "Yarıçap",
        ["SpatialColor"] = "Renk",
        ["SpatialOpacity"] = "Opaklık",
        ["SpatialApplyAll"] = "Tüm bölgelere uygula",
        ["SpatialLocalHint"] = "Değişiklikler yalnızca seçili bölgeyi etkiler.",
        ["SpatialTap"] = "Ayarlarını düzenlemek için bir bölgeye dokunun.",
        ["SpatialReset"] = "Seçimi sıfırla",
        ["SpatialNoSelection"] = "Seçim yok",
        ["SpatialHead"] = "Baş",
        ["SpatialTorso"] = "Gövde",
        ["SpatialHip"] = "Kalça",
        ["SpatialLeftUpperArm"] = "Sol üst kol",
        ["SpatialLeftForearm"] = "Sol ön kol",
        ["SpatialLeftHand"] = "Sol el",
        ["SpatialRightUpperArm"] = "Sağ üst kol",
        ["SpatialRightForearm"] = "Sağ ön kol",
        ["SpatialRightHand"] = "Sağ el",
        ["SpatialLeftThigh"] = "Sol uyluk",
        ["SpatialLeftShin"] = "Sol alt bacak",
        ["SpatialLeftFoot"] = "Sol ayak",
        ["SpatialRightThigh"] = "Sağ uyluk",
        ["SpatialRightShin"] = "Sağ alt bacak",
        ["SpatialRightFoot"] = "Sağ ayak",
        ["SpatialNorth"] = "Kuzey",
        ["SpatialCourtyard"] = "Avlu",
        ["SpatialWest"] = "Batı",
        ["SpatialEast"] = "Doğu",
        ["SpatialChest"] = "Göğüs",
        ["SpatialLegs"] = "Bacaklar",
        ["SpatialFeet"] = "Ayaklar",
        ["SpatialAccessory"] = "Aksesuar",
        ["SpatialWeapon"] = "Silah",
        ["RadialOpen"] = "Çarkı aç",
        ["RadialCancel"] = "İptal",
        ["RadialHint"] = "Basılı tut · Sürükle · Bırak",
        ["WebhookSampleFields"] = "Durum: Tamamlandı   •   Süre: 02:34",
        ["WebhookURL"] = "Webhook URL'si",
        ["WebhookURLPlaceholder"] = "Discord webhook URL'sini yapıştırın",
        ["WebhookEvents"] = "Bildirim olayları",
        ["WebhookEventsBody"] = "Gönderilecek olayları seçin.",
        ["WebhookMentions"] = "Etiketlemeler",
        ["WebhookMentionsBody"] = "İstenmeyen etiketlemelerden kaçının.",
        ["WebhookInterval"] = "En kısa aralık",
        ["WebhookIntervalBody"] = "Yinelenen veya sık bildirimleri önleyin.",
        ["WebhookMessageTitle"] = "Mesaj başlığı",
        ["WebhookMessageBody"] = "Mesaj metni",
        ["WebhookPreview"] = "ÖNİZLEME",
        ["WebhookPreviewOnly"] = "Yalnızca önizleme · Gönderilmedi",
        ["WebhookPrivate"] = "Özel URL · Profillere kaydedilmez",
        ["WebhookPlaintext"] = "URL düz metin olarak kaydedildi",
        ["WebhookSendTest"] = "Test gönder",
        ["WebhookEditMessage"] = "Mesajı düzenle",
        ["WebhookSending"] = "Gönderiliyor…",
        ["WebhookNotTested"] = "URL geçerli · Test edilmedi",
        ["WebhookMissingURL"] = "Webhook URL'si ekleyin",
        ["WebhookInvalidURL"] = "Geçersiz Discord webhook URL'si",
        ["WebhookUnsupported"] = "HTTP isteği kullanılamıyor",
        ["WebhookSent"] = "Başarıyla gönderildi",
        ["WebhookFailed"] = "Gönderilemedi",
        ["WebhookUnavailable"] = "Webhook kullanılamıyor",
        ["WebhookRejected"] = "İstek reddedildi",
        ["WebhookRateLimited"] = "İstek sınırı · Lütfen bekleyin",
        ["WebhookRetryReady"] = "Yeniden denenebilir",
        ["WebhookCancelled"] = "Gönderim iptal edildi",
        ["WebhookTimeout"] = "İstek zaman aşımına uğradı",
        ["WebhookTestTitle"] = "Webhook testi",
        ["WebhookTestBody"] = "Neron test mesajı.",
        ["DynamicIdle"] = "Yüklenmedi",
        ["DynamicIdleBody"] = "Hazır olduğunuzda içeriği yükleyin.",
        ["DynamicLoading"] = "Yükleniyor",
        ["DynamicLoadingBody"] = "İçerik alınıyor…",
        ["DynamicReady"] = "Hazır",
        ["DynamicReadyBody"] = "İçerik hazır.",
        ["DynamicEmpty"] = "Sonuç yok",
        ["DynamicEmptyBody"] = "Henüz gösterilecek bir şey yok. Yeniden deneyin.",
        ["DynamicError"] = "Yüklenemedi",
        ["DynamicErrorBody"] = "Yeniden deneyin. Ayrıntılar betik günlüğünde.",
        ["DynamicLoad"] = "Yükle",
        ["DynamicRetry"] = "Yeniden dene",
        ["DynamicTimeout"] = "İstek çok uzun sürdü. Yeniden deneyin.",
        ["Settings"] = "Ayarlar",
        ["Profiles"] = "Profiller",
        ["Themes"] = "Temalar",
        ["Language"] = "Dil",
        ["General"] = "Genel",
        ["Membership"] = "Üyelik",
        ["MembershipBody"] = "Premium erişim veya topluluk. Seçim sizin.",
        ["LicenseMonthly"] = "Aylık",
        ["LicenseLifetime"] = "Ömür boyu",
        ["PerMonth"] = "/ ay",
        ["OneTime"] = "tek seferlik",
        ["MonthlyAccess"] = "Aylık Premium erişim",
        ["LifetimeAccess"] = "Ömür boyu Premium erişim. Tek ödeme.",
        ["BuyMonthly"] = "Aylık satın al",
        ["BuyLifetime"] = "Ömür boyu satın al",
        ["BuyLicense"] = "Lisans satın al",
        ["PurchaseCopyHint"] = "İki düğme de mağaza bağlantısını kopyalar. Lisansınızı mağazada seçin.",
        ["CommunityTitle"] = "Burası sizin yeriniz",
        ["CommunityBody"] = "Görüş paylaşın, destek alın ve PLAK yeniliklerini izleyin. Katılım isteğe bağlı.",
        ["JoinDiscord"] = "Discord'a katıl",
        ["CommunityCopyHint"] = "Davet bağlantısını kopyalar",
        ["PlakPremium"] = "PLAK Premium",
        ["PlakCommunity"] = "PLAK Topluluğu",
        ["LicensePrices"] = "5 $ / ay  ·  12 $ ömür boyu",
        ["PremiumActive"] = "Premium etkin",
        ["CopyLinkFailed"] = "Kopyalanamadı",
        ["PremiumRequired"] = "Premium gerekli",
        ["BuyPremium"] = "Premium satın al",
        ["UnlockPremiumFeature"] = "Premium ile %s kilidini açın.",
        ["PurchaseNotConfigured"] = "Premium satın alma yapılandırılmadı.",
        ["Premium"] = "Premium",
        ["PremiumBody"] = "Durum, doğrulama hizmetinizden alınır.",
        ["PremiumStatus"] = "Durum",
        ["PremiumExpiry"] = "Bitiş (UTC)",
        ["PremiumPlan"] = "Plan",
        ["NotVerified"] = "Doğrulanmadı",
        ["Inactive"] = "Etkin değil",
        ["Expired"] = "Süresi doldu",
        ["NotProvided"] = "Belirtilmedi",
        ["Tooltips"] = "Araç ipuçları",
        ["Resizable"] = "Pencere boyutlandırmaya izin ver",
        ["RememberSize"] = "Pencere boyutunu hatırla",
        ["RememberPosition"] = "Pencere konumunu hatırla",
        ["DragToResize"] = "Boyutlandırmak için sürükleyin.",
        ["Close"] = "Kapat",
        ["Create"] = "Oluştur",
        ["Save"] = "Kaydet",
        ["Load"] = "Yükle",
        ["Rename"] = "Yeniden adlandır",
        ["Duplicate"] = "Çoğalt",
        ["Delete"] = "Sil",
        ["Refresh"] = "Yenile",
        ["Import"] = "İçe aktar",
        ["Export"] = "Dışa aktar",
        ["Confirm"] = "Onayla",
        ["Cancel"] = "İptal",
        ["Autoload"] = "Otomatik yükleme",
        ["Enable"] = "Etkinleştir",
        ["Disable"] = "Devre dışı bırak",
        ["Search"] = "Ayar ara",
        ["NoMatches"] = "Eşleşen ayar yok",
        ["NoOptions"] = "Seçenek yok",
        ["None"] = "Yok",
        ["Select"] = "Seç",
        ["NoProfiles"] = "Henüz profil yok",
        ["ProfileName"] = "Profil adı",
        ["Saved"] = "Profil kaydedildi",
        ["Loaded"] = "Profil yüklendi",
        ["Deleted"] = "Profil silindi",
        ["Renamed"] = "Profil yeniden adlandırıldı",
        ["Duplicated"] = "Profil çoğaltıldı",
        ["Imported"] = "Profil içe aktarıldı",
        ["AutoloadEnabled"] = "Otomatik yükleme etkin",
        ["AutoloadDisabled"] = "Otomatik yükleme kapalı",
        ["ThemeChanged"] = "Tema değiştirildi",
        ["ThemeImported"] = "Tema içe aktarıldı",
        ["InvalidJSON"] = "Geçersiz JSON",
        ["InvalidProfile"] = "Geçersiz profil",
        ["FilesystemUnavailable"] = "Dosya sistemi kullanılamıyor",
        ["SaveFailure"] = "Kaydedilemedi",
        ["Failed"] = "İşlem başarısız",
        ["DeleteQuestion"] = "Bu profil silinsin mi? Bu işlem geri alınamaz.",
        ["ProfileBody"] = "Bu oyun için adlandırılmış ayarlar kaydedin. Yalnızca flag atanmış kontroller dahil edilir.",
        ["ThemeBody"] = "Görünüm anında değişir; kontrolleriniz ve değerleriniz korunur.",
        ["LanguageBody"] = "Arayüzü yerel olarak çevirin. Özel etiketler sözlüğünüzü kullanır; değerler değişmez.",
        ["GeneralBody"] = "Pencere tercihleri ve kalıcı kayıt özellikleri.",
        ["Accent"] = "Özel vurgu rengi",
        ["ResetAccent"] = "Vurgu rengini sıfırla",
        ["ThemeJSON"] = "Tema JSON'u",
        ["ProfileJSON"] = "Profil JSON'u",
        ["Copy"] = "Kopyala",
        ["ClipboardUnavailable"] = "Pano kullanılamıyor; metni seçip kopyalayın.",
        ["Copied"] = "Kopyalandı",
        ["SilentLoad"] = "Profili sessizce yükle",
        ["SilentBody"] = "Geliştirici geri çağırımlarını çalıştırmadan kontrolleri güncelleyin.",
        ["SearchEnabled"] = "Aramayı etkinleştir",
        ["Notifications"] = "Sistem bildirimlerini göster",
        ["PersistenceReady"] = "Kalıcı kayıt hazır",
        ["ProfileExists"] = "Bu adda bir profil zaten var",
        ["MissingProfile"] = "Profil bulunamadı",
        ["InvalidName"] = "Geçerli bir profil adı girin",
        ["SetAutoload"] = "Seçili profili kullan",
        ["Active"] = "Etkin",
        ["ResolvingGame"] = "Oyun adı çözümleniyor…",
        ["WindowDestroyed"] = "Pencere yok edildi",
        ["Ready"] = "Hazır",
        ["Saving"] = "Kaydediliyor…",
        ["Loading"] = "Yükleniyor…",
        ["Modified"] = "Değiştirildi",
        ["Selected"] = "Seçili",
        ["LoadedWithWarnings"] = "Uyarılarla yüklendi",
        ["RestoreFailure"] = "Profil tamamen geri yüklenemedi",
        ["WaitingForControls"] = "Kontroller bekleniyor",
        ["RestoreSummary"] = "%d geri yüklendi · %d kullanılamıyor · %d başarısız",
        ["Basic Settings"] = "Temel Ayarlar",
        ["Here are the main configuration parameters for the application or system."] = "Uygulamanın veya sistemin temel ayarları.",
        ["Additional"] = "Ek",
        ["Misc"] = "Çeşitli",
        ["Enable autostart on system boot"] = "Sistem açılışında otomatik başlat",
        ["Show popup notifications"] = "Açılır bildirimleri göster",
        ["Interface Language"] = "Arayüz Dili",
        ["Theme"] = "Tema",
        ["English"] = "İngilizce",
        ["Russian"] = "Rusça",
        ["Deutsch"] = "Almanca",
        ["Dark"] = "Koyu",
        ["Light"] = "Açık",
        ["System"] = "Sistem",
        ["Username"] = "Kullanıcı adı",
        ["Maximum concurrent downloads"] = "En fazla eşzamanlı indirme",
        ["Log detail level"] = "Günlük ayrıntı düzeyi",
        ["Controls how much information is written to the log file. Higher values mean more details."] = "Günlüğe yazılan bilgi miktarı. Yüksek değerler daha çok ayrıntı ekler.",
        ["Allowed port range"] = "İzin verilen bağlantı noktası aralığı",
        ["Preferred server regions"] = "Tercih edilen sunucu bölgeleri",
        ["Select regions for potentially faster connection speeds."] = "Daha hızlı bağlantı sağlayabilecek bölgeleri seçin.",
        ["America (North)"] = "Kuzey Amerika",
        ["America (South)"] = "Güney Amerika",
        ["Europe (Frankfurt)"] = "Avrupa (Frankfurt)",
        ["Europe (London)"] = "Avrupa (Londra)",
        ["Asia (Tokyo)"] = "Asya (Tokyo)",
        ["Asia (Singapore)"] = "Asya (Singapur)",
        ["Active element color"] = "Etkin öğe rengi",
        ["Use custom background color"] = "Özel arka plan rengi kullan",
        ["Overrides the theme's default background color when checked."] = "İşaretlendiğinde temanın varsayılan arka plan rengini değiştirir.",
        ["Custom background color"] = "Özel arka plan rengi",
        ["Reset all settings to default"] = "Tüm ayarları varsayılana döndür",
        ["Response timeout range"] = "Yanıt zaman aşımı aralığı",
        ["Enable update checks"] = "Güncellemeleri denetle",
        ["Check for updates when the application starts."] = "Uygulama başlatıldığında güncellemeleri denetler.",
        ["Updates"] = "Güncellemeler",
        ["Additional settings use their own page and scroll position."] = "Ek ayarların kendi sayfası ve kaydırma konumu vardır.",
        ["INFORMATION"] = "BİLGİ",
        ["Local UI only"] = "Yalnızca yerel arayüz",
        ["The showcase does not alter gameplay."] = "Tanıtım, oynanışı değiştirmez.",
        ["Accessibility"] = "Erişilebilirlik",
        ["Input and presentation preferences."] = "Giriş ve görünüm tercihleri.",
        ["Enable keyboard navigation"] = "Klavye gezintisini etkinleştir",
        ["Display Settings"] = "Görüntü Ayarları",
        ["VISUALIZATION"] = "GÖRSELLEŞTİRME",
        ["Parameters affecting the visual representation of data and the interface."] = "Verilerin ve arayüzün görünümünü etkileyen ayarlar.",
        ["Enable secondary display"] = "İkincil ekranı etkinleştir",
        ["Display information"] = "Ekran bilgisi",
        ["Color and layout controls follow the same design tokens."] = "Renk ve yerleşim kontrolleri aynı tasarım değerlerini kullanır.",
        ["Display grid on charts"] = "Grafiklerde ızgarayı göster",
        ["Automatically starts the application when your computer boots up."] = "Bilgisayar açıldığında uygulamayı otomatik başlatır.",
        ["Use font anti-aliasing"] = "Yazı tipi yumuşatma kullan",
        ["Makes text appear smoother on screen; may slightly impact performance."] = "Metni daha pürüzsüz gösterir; performansı biraz etkileyebilir.",
        ["Default chart type"] = "Varsayılan grafik türü",
        ["Line"] = "Çizgi",
        ["Bar"] = "Çubuk",
        ["Pie"] = "Pasta",
        ["Scatter"] = "Dağılım",
        ["Chart line thickness"] = "Grafik çizgi kalınlığı",
        ["Inactive element opacity"] = "Etkin olmayan öğelerin opaklığı",
        ["Adjusts transparency of UI elements that are not currently active or hovered over."] = "Etkin olmayan veya üzerine gelinmeyen öğelerin saydamlığını ayarlar.",
        ["Interface color scheme"] = "Arayüz renk şeması",
        ["Contrast"] = "Kontrast",
        ["Soft"] = "Yumuşak",
        ["Controls the visual effects when switching between views"] = "Görünümler arası geçiş efektleri",
        ["Fast"] = "Hızlı",
        ["Smooth"] = "Akıcı",
        ["Chart background color"] = "Grafik arka plan rengi",
        ["Data highlight color"] = "Veri vurgu rengi",
        ["Font size range"] = "Yazı tipi boyut aralığı",
        ["Table columns to display"] = "Gösterilecek tablo sütunları",
        ["Name"] = "Ad",
        ["Status"] = "Durum",
        ["Date"] = "Tarih",
        ["Type"] = "Tür",
        ["Watermark text"] = "Filigran metni",
        ["Apply visual settings"] = "Görsel ayarları uygula",
        ["Contrast range"] = "Kontrast aralığı",
        ["Adjusts the difference between light and dark areas for better visibility."] = "Daha iyi görünürlük için açık ve koyu alanlar arasındaki farkı ayarlar.",
        ["Profile Management"] = "Profil Yönetimi",
        ["Advanced Parameters"] = "Gelişmiş Parametreler",
        ["MISCELLANEOUS"] = "ÇEŞİTLİ",
        ["Various settings not included in the main categories."] = "Ana kategorilerde yer almayan diğer ayarlar.",
        ["Interface scale"] = "Arayüz ölçeği",
        ["Enable debug mode"] = "Hata ayıklamayı etkinleştir",
        ["Provides more detailed error messages and logging for troubleshooting."] = "Sorun giderme için ayrıntılı hata mesajları ve günlükler sunar.",
        ["Send anonymous usage statistics"] = "Anonim kullanım istatistiklerini gönder",
        ["Help improve the application by sending non-personal data about how features are used."] = "Özellik kullanımıyla ilgili kişisel olmayan verilerle uygulamanın gelişimine yardımcı olun.",
        ["Temporary files path"] = "Geçici dosya yolu",
        ["Autosave interval"] = "Otomatik kaydetme aralığı",
        ["Data Sync & Backup"] = "Veri Eşitleme ve Yedekleme",
        ["Back up settings"] = "Ayarları yedekle",
        ["Sword"] = "Kılıç",
        ["Melee"] = "Yakın dövüş",
        ["Fruit"] = "Meyve",
        ["Auto Farm"] = "Otomatik kasılma",
        ["Combat"] = "Savaş",
        ["Distance"] = "Mesafe",
        ["Speed"] = "Hız",
        ["Player"] = "Oyuncu",
        ["Players"] = "Oyuncular",
        ["Interface"] = "Arayüz",
        ["Behavior"] = "Davranış",
        ["SectionItem"] = "%d ayar",
        ["SectionItems"] = "%d ayar",
        ["SettingsIntro"] = "Arayüzünüz, tercihleriniz.",
        ["ProfilesHint"] = "Kaydet ve geri yükle",
        ["ThemesHint"] = "Renkler ve kontrast",
        ["LanguageHint"] = "Görüntüleme dili",
        ["GeneralHint"] = "Arayüz davranışı",
        ["MembershipHint"] = "Plan ve erişim",
        ["ThemeSelected"] = "Seçili",
        ["AbyssDescription"] = "Mürekkep mavisi ve buzul vurguları",
        ["EmberDescription"] = "Sıcak antrasit ve bakır",
        ["ThemePreview"] = "Önizleme",
        ["LanguageSelected"] = "Geçerli dil",
    },
    Indonesian = {
        ["SpatialInspectorHint"] = "Pengaturan wilayah ini",
        ["SpatialCharacter"] = "Karakter",
        ["SpatialMap"] = "Peta",
        ["SpatialEquipment"] = "Perlengkapan",
        ["SpatialEnabled"] = "Aktif",
        ["SpatialPriority"] = "Prioritas",
        ["SpatialRadius"] = "Radius",
        ["SpatialColor"] = "Warna",
        ["SpatialOpacity"] = "Opasitas",
        ["SpatialApplyAll"] = "Terapkan ke semua wilayah",
        ["SpatialLocalHint"] = "Perubahan hanya berlaku pada wilayah terpilih.",
        ["SpatialTap"] = "Ketuk wilayah untuk mengubah pengaturannya.",
        ["SpatialReset"] = "Atur ulang pilihan",
        ["SpatialNoSelection"] = "Belum ada pilihan",
        ["SpatialHead"] = "Kepala",
        ["SpatialTorso"] = "Torso",
        ["SpatialHip"] = "Pinggul",
        ["SpatialLeftUpperArm"] = "Lengan atas kiri",
        ["SpatialLeftForearm"] = "Lengan bawah kiri",
        ["SpatialLeftHand"] = "Tangan kiri",
        ["SpatialRightUpperArm"] = "Lengan atas kanan",
        ["SpatialRightForearm"] = "Lengan bawah kanan",
        ["SpatialRightHand"] = "Tangan kanan",
        ["SpatialLeftThigh"] = "Paha kiri",
        ["SpatialLeftShin"] = "Tulang kering kiri",
        ["SpatialLeftFoot"] = "Kaki kiri",
        ["SpatialRightThigh"] = "Paha kanan",
        ["SpatialRightShin"] = "Tulang kering kanan",
        ["SpatialRightFoot"] = "Kaki kanan",
        ["SpatialNorth"] = "Utara",
        ["SpatialCourtyard"] = "Halaman",
        ["SpatialWest"] = "Barat",
        ["SpatialEast"] = "Timur",
        ["SpatialChest"] = "Dada",
        ["SpatialLegs"] = "Tungkai",
        ["SpatialFeet"] = "Kaki",
        ["SpatialAccessory"] = "Aksesori",
        ["SpatialWeapon"] = "Senjata",
        ["RadialOpen"] = "Buka menu radial",
        ["RadialCancel"] = "Batal",
        ["RadialHint"] = "Tahan · Seret · Lepaskan",
        ["WebhookSampleFields"] = "Status: Selesai   •   Durasi: 02:34",
        ["WebhookURL"] = "URL webhook",
        ["WebhookURLPlaceholder"] = "Tempel URL webhook Discord",
        ["WebhookEvents"] = "Kirim notifikasi saat",
        ["WebhookEventsBody"] = "Pilih peristiwa yang ingin dikirim.",
        ["WebhookMentions"] = "Sebutan",
        ["WebhookMentionsBody"] = "Hindari sebutan yang tidak diinginkan.",
        ["WebhookInterval"] = "Interval minimum",
        ["WebhookIntervalBody"] = "Cegah notifikasi ganda atau terlalu sering.",
        ["WebhookMessageTitle"] = "Judul pesan",
        ["WebhookMessageBody"] = "Isi pesan",
        ["WebhookPreview"] = "PRATINJAU",
        ["WebhookPreviewOnly"] = "Hanya pratinjau · Belum dikirim",
        ["WebhookPrivate"] = "URL pribadi · Tidak disimpan ke profil",
        ["WebhookPlaintext"] = "URL disimpan sebagai teks biasa",
        ["WebhookSendTest"] = "Kirim uji coba",
        ["WebhookEditMessage"] = "Edit pesan",
        ["WebhookSending"] = "Mengirim…",
        ["WebhookNotTested"] = "URL valid · Belum diuji",
        ["WebhookMissingURL"] = "Tambahkan URL webhook",
        ["WebhookInvalidURL"] = "URL webhook Discord tidak valid",
        ["WebhookUnsupported"] = "Permintaan HTTP tidak tersedia",
        ["WebhookSent"] = "Berhasil dikirim",
        ["WebhookFailed"] = "Gagal mengirim",
        ["WebhookUnavailable"] = "Webhook tidak tersedia",
        ["WebhookRejected"] = "Permintaan ditolak",
        ["WebhookRateLimited"] = "Batas permintaan · Harap tunggu",
        ["WebhookRetryReady"] = "Siap mencoba lagi",
        ["WebhookCancelled"] = "Pengiriman dibatalkan",
        ["WebhookTimeout"] = "Waktu permintaan habis",
        ["WebhookTestTitle"] = "Uji coba webhook",
        ["WebhookTestBody"] = "Pesan uji coba dari Neron.",
        ["DynamicIdle"] = "Belum dimuat",
        ["DynamicIdleBody"] = "Muat konten saat Anda siap.",
        ["DynamicLoading"] = "Memuat",
        ["DynamicLoadingBody"] = "Mengambil konten…",
        ["DynamicReady"] = "Siap",
        ["DynamicReadyBody"] = "Konten sudah siap.",
        ["DynamicEmpty"] = "Tidak ada hasil",
        ["DynamicEmptyBody"] = "Belum ada yang ditampilkan. Silakan coba lagi.",
        ["DynamicError"] = "Tidak dapat memuat",
        ["DynamicErrorBody"] = "Coba lagi. Detail tersedia di log skrip.",
        ["DynamicLoad"] = "Muat",
        ["DynamicRetry"] = "Coba lagi",
        ["DynamicTimeout"] = "Permintaan terlalu lama. Coba lagi.",
        ["Settings"] = "Pengaturan",
        ["Profiles"] = "Profil",
        ["Themes"] = "Tema",
        ["Language"] = "Bahasa",
        ["General"] = "Umum",
        ["Membership"] = "Keanggotaan",
        ["MembershipBody"] = "Akses Premium atau komunitas. Pilihan Anda.",
        ["LicenseMonthly"] = "Bulanan",
        ["LicenseLifetime"] = "Seumur hidup",
        ["PerMonth"] = "/ bulan",
        ["OneTime"] = "sekali bayar",
        ["MonthlyAccess"] = "Akses Premium bulanan",
        ["LifetimeAccess"] = "Akses Premium seumur hidup. Sekali bayar.",
        ["BuyMonthly"] = "Beli bulanan",
        ["BuyLifetime"] = "Beli seumur hidup",
        ["BuyLicense"] = "Beli lisensi",
        ["PurchaseCopyHint"] = "Kedua tombol menyalin tautan toko. Pilih lisensi Anda di toko.",
        ["CommunityTitle"] = "Di sinilah tempat Anda",
        ["CommunityBody"] = "Bagikan masukan, dapatkan bantuan, dan ikuti kabar PLAK. Bergabung bersifat opsional.",
        ["JoinDiscord"] = "Gabung Discord",
        ["CommunityCopyHint"] = "Menyalin tautan undangan",
        ["PlakPremium"] = "PLAK Premium",
        ["PlakCommunity"] = "Komunitas PLAK",
        ["LicensePrices"] = "$5 / bulan  ·  $12 seumur hidup",
        ["PremiumActive"] = "Premium aktif",
        ["CopyLinkFailed"] = "Gagal menyalin",
        ["PremiumRequired"] = "Memerlukan Premium",
        ["BuyPremium"] = "Beli Premium",
        ["UnlockPremiumFeature"] = "Buka %s dengan Premium.",
        ["PurchaseNotConfigured"] = "Pembelian Premium belum dikonfigurasi.",
        ["Premium"] = "Premium",
        ["PremiumBody"] = "Status dari layanan validasi Anda.",
        ["PremiumStatus"] = "Status",
        ["PremiumExpiry"] = "Kedaluwarsa (UTC)",
        ["PremiumPlan"] = "Paket",
        ["NotVerified"] = "Belum diverifikasi",
        ["Inactive"] = "Tidak aktif",
        ["Expired"] = "Kedaluwarsa",
        ["NotProvided"] = "Tidak diberikan",
        ["Tooltips"] = "Petunjuk",
        ["Resizable"] = "Izinkan perubahan ukuran jendela",
        ["RememberSize"] = "Ingat ukuran jendela",
        ["RememberPosition"] = "Ingat posisi jendela",
        ["DragToResize"] = "Seret untuk mengubah ukuran jendela.",
        ["Close"] = "Tutup",
        ["Create"] = "Buat",
        ["Save"] = "Simpan",
        ["Load"] = "Muat",
        ["Rename"] = "Ubah nama",
        ["Duplicate"] = "Duplikat",
        ["Delete"] = "Hapus",
        ["Refresh"] = "Segarkan",
        ["Import"] = "Impor",
        ["Export"] = "Ekspor",
        ["Confirm"] = "Konfirmasi",
        ["Cancel"] = "Batal",
        ["Autoload"] = "Muat otomatis",
        ["Enable"] = "Aktifkan",
        ["Disable"] = "Nonaktifkan",
        ["Search"] = "Cari pengaturan",
        ["NoMatches"] = "Tidak ada pengaturan yang cocok",
        ["NoOptions"] = "Tidak ada opsi",
        ["None"] = "Tidak ada",
        ["Select"] = "Pilih",
        ["NoProfiles"] = "Belum ada profil",
        ["ProfileName"] = "Nama profil",
        ["Saved"] = "Profil disimpan",
        ["Loaded"] = "Profil dimuat",
        ["Deleted"] = "Profil dihapus",
        ["Renamed"] = "Nama profil diubah",
        ["Duplicated"] = "Profil diduplikasi",
        ["Imported"] = "Profil diimpor",
        ["AutoloadEnabled"] = "Muat otomatis aktif",
        ["AutoloadDisabled"] = "Muat otomatis nonaktif",
        ["ThemeChanged"] = "Tema diubah",
        ["ThemeImported"] = "Tema diimpor",
        ["InvalidJSON"] = "JSON tidak valid",
        ["InvalidProfile"] = "Profil tidak valid",
        ["FilesystemUnavailable"] = "Sistem berkas tidak tersedia",
        ["SaveFailure"] = "Tidak dapat menyimpan",
        ["Failed"] = "Operasi gagal",
        ["DeleteQuestion"] = "Hapus profil ini? Tindakan ini tidak dapat dibatalkan.",
        ["ProfileBody"] = "Simpan konfigurasi bernama untuk game ini. Hanya kontrol yang memiliki flag yang disertakan.",
        ["ThemeBody"] = "Tampilan langsung berubah; kontrol dan nilai Anda tetap sama.",
        ["LanguageBody"] = "Terjemahkan antarmuka secara lokal. Label khusus memakai kamus Anda; nilai tidak berubah.",
        ["GeneralBody"] = "Preferensi jendela dan kemampuan penyimpanan.",
        ["Accent"] = "Warna aksen khusus",
        ["ResetAccent"] = "Atur ulang aksen",
        ["ThemeJSON"] = "JSON tema",
        ["ProfileJSON"] = "JSON profil",
        ["Copy"] = "Salin",
        ["ClipboardUnavailable"] = "Papan klip tidak tersedia; pilih dan salin teks.",
        ["Copied"] = "Disalin",
        ["SilentLoad"] = "Muat profil tanpa callback",
        ["SilentBody"] = "Perbarui kontrol tanpa memicu callback pengembang.",
        ["SearchEnabled"] = "Aktifkan pencarian",
        ["Notifications"] = "Tampilkan pemberitahuan sistem",
        ["PersistenceReady"] = "Penyimpanan siap",
        ["ProfileExists"] = "Profil dengan nama ini sudah ada",
        ["MissingProfile"] = "Profil tidak ditemukan",
        ["InvalidName"] = "Masukkan nama profil yang valid",
        ["SetAutoload"] = "Gunakan profil terpilih",
        ["Active"] = "Aktif",
        ["ResolvingGame"] = "Mencari nama game…",
        ["WindowDestroyed"] = "Jendela sudah dihapus",
        ["Ready"] = "Siap",
        ["Saving"] = "Menyimpan…",
        ["Loading"] = "Memuat…",
        ["Modified"] = "Diubah",
        ["Selected"] = "Terpilih",
        ["LoadedWithWarnings"] = "Dimuat dengan peringatan",
        ["RestoreFailure"] = "Profil tidak sepenuhnya dipulihkan",
        ["WaitingForControls"] = "Menunggu kontrol",
        ["RestoreSummary"] = "%d dipulihkan · %d tidak tersedia · %d gagal",
        ["Basic Settings"] = "Pengaturan Dasar",
        ["Here are the main configuration parameters for the application or system."] = "Parameter konfigurasi utama untuk aplikasi atau sistem.",
        ["Additional"] = "Tambahan",
        ["Misc"] = "Lainnya",
        ["Enable autostart on system boot"] = "Jalankan otomatis saat sistem menyala",
        ["Show popup notifications"] = "Tampilkan notifikasi pop-up",
        ["Interface Language"] = "Bahasa Antarmuka",
        ["Theme"] = "Tema",
        ["English"] = "Inggris",
        ["Russian"] = "Rusia",
        ["Deutsch"] = "Jerman",
        ["Dark"] = "Gelap",
        ["Light"] = "Terang",
        ["System"] = "Sistem",
        ["Username"] = "Nama pengguna",
        ["Maximum concurrent downloads"] = "Unduhan bersamaan maksimum",
        ["Log detail level"] = "Tingkat detail log",
        ["Controls how much information is written to the log file. Higher values mean more details."] = "Mengatur informasi dalam log. Nilai lebih tinggi menambah detail.",
        ["Allowed port range"] = "Rentang port yang diizinkan",
        ["Preferred server regions"] = "Wilayah server pilihan",
        ["Select regions for potentially faster connection speeds."] = "Pilih wilayah yang berpotensi memberi koneksi lebih cepat.",
        ["America (North)"] = "Amerika Utara",
        ["America (South)"] = "Amerika Selatan",
        ["Europe (Frankfurt)"] = "Eropa (Frankfurt)",
        ["Europe (London)"] = "Eropa (London)",
        ["Asia (Tokyo)"] = "Asia (Tokyo)",
        ["Asia (Singapore)"] = "Asia (Singapura)",
        ["Active element color"] = "Warna elemen aktif",
        ["Use custom background color"] = "Gunakan warna latar khusus",
        ["Overrides the theme's default background color when checked."] = "Mengganti warna latar bawaan tema saat dicentang.",
        ["Custom background color"] = "Warna latar khusus",
        ["Reset all settings to default"] = "Kembalikan semua pengaturan bawaan",
        ["Response timeout range"] = "Rentang batas waktu respons",
        ["Enable update checks"] = "Aktifkan pemeriksaan pembaruan",
        ["Check for updates when the application starts."] = "Periksa pembaruan saat aplikasi dimulai.",
        ["Updates"] = "Pembaruan",
        ["Additional settings use their own page and scroll position."] = "Pengaturan tambahan memiliki halaman dan posisi gulir sendiri.",
        ["INFORMATION"] = "INFORMASI",
        ["Local UI only"] = "Hanya antarmuka lokal",
        ["The showcase does not alter gameplay."] = "Demo ini tidak mengubah permainan.",
        ["Accessibility"] = "Aksesibilitas",
        ["Input and presentation preferences."] = "Preferensi input dan tampilan.",
        ["Enable keyboard navigation"] = "Aktifkan navigasi keyboard",
        ["Display Settings"] = "Pengaturan Tampilan",
        ["VISUALIZATION"] = "VISUALISASI",
        ["Parameters affecting the visual representation of data and the interface."] = "Parameter tampilan data dan antarmuka.",
        ["Enable secondary display"] = "Aktifkan layar sekunder",
        ["Display information"] = "Informasi tampilan",
        ["Color and layout controls follow the same design tokens."] = "Kontrol warna dan tata letak memakai token desain yang sama.",
        ["Display grid on charts"] = "Tampilkan kisi pada grafik",
        ["Automatically starts the application when your computer boots up."] = "Menjalankan aplikasi otomatis saat komputer menyala.",
        ["Use font anti-aliasing"] = "Gunakan penghalusan font",
        ["Makes text appear smoother on screen; may slightly impact performance."] = "Memperhalus teks di layar; kinerja mungkin sedikit terpengaruh.",
        ["Default chart type"] = "Jenis grafik bawaan",
        ["Line"] = "Garis",
        ["Bar"] = "Batang",
        ["Pie"] = "Lingkaran",
        ["Scatter"] = "Sebar",
        ["Chart line thickness"] = "Ketebalan garis grafik",
        ["Inactive element opacity"] = "Opasitas elemen tidak aktif",
        ["Adjusts transparency of UI elements that are not currently active or hovered over."] = "Mengatur transparansi elemen yang tidak aktif atau tidak disorot kursor.",
        ["Interface color scheme"] = "Skema warna antarmuka",
        ["Contrast"] = "Kontras",
        ["Soft"] = "Lembut",
        ["Controls the visual effects when switching between views"] = "Efek visual saat berganti tampilan",
        ["Fast"] = "Cepat",
        ["Smooth"] = "Halus",
        ["Chart background color"] = "Warna latar grafik",
        ["Data highlight color"] = "Warna sorotan data",
        ["Font size range"] = "Rentang ukuran font",
        ["Table columns to display"] = "Kolom tabel yang ditampilkan",
        ["Name"] = "Nama",
        ["Status"] = "Status",
        ["Date"] = "Tanggal",
        ["Type"] = "Jenis",
        ["Watermark text"] = "Teks tanda air",
        ["Apply visual settings"] = "Terapkan pengaturan visual",
        ["Contrast range"] = "Rentang kontras",
        ["Adjusts the difference between light and dark areas for better visibility."] = "Mengatur perbedaan area terang dan gelap agar lebih jelas.",
        ["Profile Management"] = "Pengelolaan Profil",
        ["Advanced Parameters"] = "Parameter Lanjutan",
        ["MISCELLANEOUS"] = "LAINNYA",
        ["Various settings not included in the main categories."] = "Pengaturan lain di luar kategori utama.",
        ["Interface scale"] = "Skala antarmuka",
        ["Enable debug mode"] = "Aktifkan mode debug",
        ["Provides more detailed error messages and logging for troubleshooting."] = "Menambah detail pesan kesalahan dan log untuk pemecahan masalah.",
        ["Send anonymous usage statistics"] = "Kirim statistik penggunaan anonim",
        ["Help improve the application by sending non-personal data about how features are used."] = "Bantu tingkatkan aplikasi dengan data nonpribadi tentang penggunaan fitur.",
        ["Temporary files path"] = "Lokasi berkas sementara",
        ["Autosave interval"] = "Interval simpan otomatis",
        ["Data Sync & Backup"] = "Sinkronisasi dan Pencadangan Data",
        ["Back up settings"] = "Cadangkan pengaturan",
        ["Sword"] = "Pedang",
        ["Melee"] = "Jarak dekat",
        ["Fruit"] = "Buah",
        ["Auto Farm"] = "Farming otomatis",
        ["Combat"] = "Pertarungan",
        ["Distance"] = "Jarak",
        ["Speed"] = "Kecepatan",
        ["Player"] = "Pemain",
        ["Players"] = "Pemain",
        ["Interface"] = "Antarmuka",
        ["Behavior"] = "Perilaku",
        ["SectionItem"] = "%d pengaturan",
        ["SectionItems"] = "%d pengaturan",
        ["SettingsIntro"] = "Antarmuka Anda, preferensi Anda.",
        ["ProfilesHint"] = "Simpan dan pulihkan",
        ["ThemesHint"] = "Warna dan kontras",
        ["LanguageHint"] = "Bahasa tampilan",
        ["GeneralHint"] = "Perilaku antarmuka",
        ["MembershipHint"] = "Paket dan akses",
        ["ThemeSelected"] = "Terpilih",
        ["AbyssDescription"] = "Biru tinta dan aksen gletser",
        ["EmberDescription"] = "Abu arang hangat dan tembaga",
        ["ThemePreview"] = "Pratinjau",
        ["LanguageSelected"] = "Bahasa saat ini",
    },
}

for language, dictionary in pairs(Locale.extra) do
    Locale.dictionaries[language] = dictionary
end
Locale.extra = nil
-- Source strings are retained on their owners; only display fields/GUI properties change.
-- This registry is separate from state ownership and never calls Set/SetValue/_commit.
Locale.aliases = {}
for key, value in pairs(Locale.dictionaries.English) do
    Locale.aliases[value:lower()] = key
end
function Locale.copyTranslations(translations)
    local copy = {}
    for language, dictionary in pairs(type(translations) == "table" and translations or {}) do
        if Locale.dictionaries[language] and type(dictionary) == "table" then
            copy[language] = {}
            for key, value in pairs(dictionary) do
                if type(key) == "string" and type(value) == "string" then
                    copy[language][key] = value
                end
            end
        end
    end
    return copy
end
function Locale.lookup(w, key, language)
    language = language or w.language or "English"
    return (w.translations and w.translations[language] or {})[key]
        or (Library.translations and Library.translations[language] or {})[key]
        or (Locale.dictionaries[language] or {})[key]
end
function Locale.text(w, key)
    return Locale.lookup(w, key) or Locale.lookup(w, key, "English") or key
end
function Locale.source(w, source, key, enabled)
    source = tostring(source or "")
    if enabled == false or source == "" and key == nil then
        return source
    end
    local alias = Locale.aliases[source:lower()]
    return (key and Locale.lookup(w, key)) or Locale.lookup(w, source) or (alias and Locale.lookup(w, alias)) or source
end
function Locale.option(control, value)
    local config = control.config
    -- Native language names/themes, raw profile names and user text intentionally remain stable.
    if control.page.system then
        return tostring(value)
    end
    local key = type(config.OptionKeys) == "table" and config.OptionKeys[value] or nil
    return Locale.source(control.window, value, key, config.Localize)
end
function Locale.selection(control)
    local config, w = control.config, control.window
    if control.kind == "MultiDropdown" then
        if control.value and #control.value > 0 then
            local labels = {}
            for i, value in ipairs(control.value) do
                labels[i] = Locale.option(control, value)
            end
            return table.concat(labels, ", ")
        end
        return config.Placeholder and Locale.source(w, config.Placeholder, config.PlaceholderKey, config.Localize)
            or Locale.text(w, "None")
    end
    if control.value ~= nil then
        return Locale.option(control, control.value)
    end
    return config.Placeholder and Locale.source(w, config.Placeholder, config.PlaceholderKey, config.Localize)
        or Locale.text(w, "Select")
end
function Locale.refreshOwner(owner)
    local kind, w, config = owner.localeKind, owner.localeWindow, owner.localeConfig or {}
    if not kind or owner.destroyed then
        return
    end
    owner.displayName = Locale.source(w, owner.name, config.LocaleKey, config.Localize)
    owner.displayDescription =
        Locale.source(w, owner.descriptionText or owner.description or "", config.DescriptionKey, config.Localize)
    owner.displayTooltip = owner.tooltipText ~= nil
            and Locale.source(w, owner.tooltipText, config.TooltipKey, config.Localize)
        or nil
    if kind == "Category" then
        if owner.box.Parent then
            owner.heading.Text = owner.displayName:upper()
        end
    elseif kind == "Window" then
        owner.brand.Text = owner.displayName
        owner.suffixLabel.Text = Locale.source(w, owner.suffix, config.SuffixKey, config.Localize)
        owner:_brandLayout()
    else
        owner.label.Text = owner.displayName
        if kind == "Tab" then
            owner.title.Text = owner.displayName
            owner.description.Text = owner.displayDescription
        elseif kind == "SubTab" then
            owner:_render()
            owner.tab:_indicator()
        else
            owner.desc.Text = owner.displayDescription
            if owner.actionLabel then
                owner.actionLabel.Text =
                    Locale.source(w, config.Text or owner.name, config.TextKey or config.LocaleKey, config.Localize)
            end
            if owner.kind == "Textbox" and owner.box then
                owner.box.PlaceholderText =
                    Locale.source(w, config.Placeholder or "", config.PlaceholderKey, config.Localize)
            elseif (owner.kind == "Dropdown" or owner.kind == "MultiDropdown") and owner.renderVisual then
                owner:renderVisual()
            end
            if owner.kind == "SpatialSelector" then
                owner:_render()
            else
                owner:_layout()
            end
        end
    end
end
function Locale.enroll(w, owner, config, kind)
    w.localeOwners = w.localeOwners or setmetatable({}, { __mode = "k" })
    owner.localeWindow, owner.localeConfig, owner.localeKind = w, config, kind
    w.localeOwners[owner] = true
    Locale.refreshOwner(owner)
end
function Locale.refresh(w)
    if w.destroyed then
        return
    end
    if w.tooltip then
        w.tooltip:Cancel()
    end
    w.overlay:Close(true)
    for owner in pairs(w.localeOwners or {}) do
        if owner.destroyed or owner.localeKind == "Category" and not owner.box.Parent then
            w.localeOwners[owner] = nil
        else
            Locale.refreshOwner(owner)
        end
    end
    for object, properties in pairs(w.localeBindings or {}) do
        if object.Parent then
            for property, key in pairs(properties) do
                object[property] = Locale.text(w, key)
            end
        else
            w.localeBindings[object] = nil
        end
    end
    if SettingsUI.refreshLanguage then
        SettingsUI.refreshLanguage(w)
    end
    w:_indexChanged()
end
function Locale.register(target, language, dictionary)
    if not Locale.dictionaries[language] or type(dictionary) ~= "table" then
        return false, "Expected a supported language and a string dictionary"
    end
    -- Validate before mutation; copy so caller edits cannot silently alter presentation.
    for key, value in pairs(dictionary) do
        if type(key) ~= "string" or type(value) ~= "string" then
            return false, "Translation keys and values must be strings"
        end
    end
    target.translations = target.translations or {}
    target.translations[language] = target.translations[language] or {}
    for key, value in pairs(dictionary) do
        target.translations[language][key] = value
    end
    return true
end
function Window:RegisterTranslations(language, dictionary)
    if self.destroyed then
        return false, "Window is destroyed"
    end
    local ok, err = Locale.register(self, language, dictionary)
    if ok then
        Locale.refresh(self)
    end
    return ok, err
end
function Library:RegisterTranslations(language, dictionary)
    local ok, err = Locale.register(self, language, dictionary)
    if ok then
        for w in pairs(self.windows or {}) do
            Locale.refresh(w)
        end
    end
    return ok, err
end
function Locale.bind(w, object, property, key)
    local bindings = w.localeBindings[object] or {}
    w.localeBindings[object] = bindings
    bindings[property] = key
    object[property] = Locale.text(w, key)
end
function Window:Translate(key)
    return Locale.text(self, tostring(key))
end
function Window:BindLocalization(object, property, key)
    assert(
        typeof(object) == "Instance" and object:IsDescendantOf(self.gui),
        "Neron localization target must belong to this window"
    )
    Locale.bind(self, object, property or "Text", key)
    return self
end
function Window:SetLanguage(language, silent)
    if self.tooltip then
        self.tooltip:Cancel()
    end
    if self.destroyed or not Locale.dictionaries[language] then
        return false, "Unknown language"
    end
    self.language = language
    Library.language = language
    Locale.refresh(self)
    if not silent and self.persistence then
        self.persistence:QueuePresentation()
    end
    return true
end
function Window:GetLanguage()
    return self.language
end
function Library:SetLanguage(language)
    if not Locale.dictionaries[language] then
        return false, "Unknown language"
    end
    self.language = language
    for w in pairs(self.windows or {}) do
        w:SetLanguage(language)
    end
    return true
end
function Library:GetLanguage()
    return self.language or "English"
end
function Library:GetLanguages()
    return table.clone(Locale.order)
end

-- Executor filesystem adapter. No capability probe writes files; Studio remains fully usable.
function Storage.resolve(name)
    local environments = { _G }
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            table.insert(environments, env)
        end
    end
    if type(getfenv) == "function" then
        local ok, env = pcall(getfenv, 0)
        if ok and type(env) == "table" then
            table.insert(environments, env)
        end
    end
    for _, env in ipairs(environments) do
        local ok, fn = pcall(function()
            return env[name]
        end)
        if ok and type(fn) == "function" then
            return fn
        end
    end
    return nil
end
function Storage.new(adapter)
    local self = setmetatable({ api = {}, known = {} }, { __index = Storage })
    for _, key in ipairs({ "isfolder", "makefolder", "isfile", "readfile", "writefile", "delfile", "listfiles" }) do
        if adapter ~= nil then
            self.api[key] = adapter[key]
        else
            self.api[key] = Storage.resolve(key)
        end
    end
    self.available = true
    for _, key in ipairs({ "isfolder", "makefolder", "isfile", "readfile", "writefile" }) do
        if type(self.api[key]) ~= "function" then
            self.available = false
        end
    end
    return self
end
function Storage.sanitize(value, fallback)
    local text = tostring(value or ""):gsub('[%z\1-\31<>:"/\\|?*]', "_"):match("^%s*(.-)%s*$")
    text = text:gsub("%.+$", ""):gsub("^%.+", ""):gsub("%s+$", "")
    if #text > 80 then
        local ok, offset = pcall(utf8.offset, text, 0, 81)
        text = ok and offset and text:sub(1, offset - 1) or text:sub(1, 80)
    end
    if text == "" or text == "." or text == ".." then
        return fallback
    end
    local upper = text:upper()
    if
        upper == "CON"
        or upper == "PRN"
        or upper == "AUX"
        or upper == "NUL"
        or upper:match("^COM%d$")
        or upper:match("^LPT%d$")
    then
        text = "_" .. text
    end
    return text
end
function Storage.gameName(value, fallback)
    local name = Storage.sanitize(value, fallback)
    return name:lower() == "end" and "_" .. name or name
end
function Storage.decode(json)
    if type(json) ~= "string" or #json == 0 or #json > 1024 * 1024 then
        return nil, "InvalidJSON"
    end
    local ok, value = pcall(S.Http.JSONDecode, S.Http, json)
    if not ok or type(value) ~= "table" then
        return nil, "InvalidJSON"
    end
    return value
end
function Storage.encode(value)
    local ok, json = pcall(S.Http.JSONEncode, S.Http, value)
    if not ok or type(json) ~= "string" or #json > 1024 * 1024 then
        return nil, "InvalidJSON"
    end
    local decoded = Storage.decode(json)
    if not decoded then
        return nil, "InvalidJSON"
    end
    return json
end
function Storage:Call(key, ...)
    local fn = self.api[key]
    if type(fn) ~= "function" then
        return false, "FilesystemUnavailable"
    end
    local ok, result = pcall(fn, ...)
    if not ok then
        return false, tostring(result)
    end
    return true, result
end
function Storage:EnsureFolder(path)
    if not self.available then
        return false, "FilesystemUnavailable"
    end
    local prefix = ""
    for part in path:gmatch("[^/]+") do
        prefix = prefix == "" and part or prefix .. "/" .. part
        local ok, exists = self:Call("isfolder", prefix)
        if not ok then
            return false, exists
        end
        if not exists then
            local made, err = self:Call("makefolder", prefix)
            if not made then
                return false, err
            end
            local checked, present = self:Call("isfolder", prefix)
            if not checked or not present then
                return false, "SaveFailure"
            end
        end
    end
    return true
end
function Storage:Exists(path)
    local ok, value = self:Call("isfile", path)
    return ok and value == true
end
function Storage:Read(path)
    if not self.available then
        return nil, "FilesystemUnavailable"
    end
    local checked, exists = self:Call("isfile", path)
    if not checked then
        return nil, exists
    end
    if not exists then
        return nil, "MissingProfile"
    end
    local ok, contents = self:Call("readfile", path)
    if not ok then
        return nil, contents
    end
    if type(contents) ~= "string" then
        return nil, "InvalidJSON"
    end
    return contents
end
function Storage:Write(path, value)
    if not self.available then
        return false, "FilesystemUnavailable"
    end
    local json, err = Storage.encode(value)
    if not json then
        return false, err
    end
    local folder = path:match("^(.*)/[^/]+$")
    local ready, failure = self:EnsureFolder(folder)
    if not ready then
        return false, failure
    end
    local checked, exists = self:Call("isfile", path)
    if not checked then
        return false, exists
    end
    local backup
    if exists then
        local previous, failure = self:Read(path)
        if not previous then
            return false, failure or "SaveFailure"
        end
        backup = previous
    end
    local wrote, reason = self:Call("writefile", path, json)
    local verify = wrote and self:Read(path) or nil
    if not wrote or verify ~= json or not Storage.decode(verify) then
        if backup then
            self:Call("writefile", path, backup)
        elseif type(self.api.delfile) == "function" then
            self:Call("delfile", path)
        end
        return false, reason or "SaveFailure"
    end
    self.known[path] = true
    return true
end
function Storage:Delete(path)
    local ok, err = self:Call("delfile", path)
    if not ok then
        return false, err
    end
    local checked, exists = self:Call("isfile", path)
    if not checked or exists then
        return false, checked and "SaveFailure" or exists
    end
    self.known[path] = nil
    return true
end
function Storage:List(folder)
    if not self.available then
        return nil, "FilesystemUnavailable"
    end
    local out, seen = {}, {}
    local ok, files = self:Call("listfiles", folder)
    if ok and type(files) == "table" then
        for _, path in ipairs(files) do
            if type(path) == "string" then
                local name = path:gsub("\\", "/"):match("([^/]+)%.json$")
                if
                    name
                    and Storage.sanitize(name) == name
                    and not seen[name]
                    and self:Exists(folder .. "/" .. name .. ".json")
                then
                    out[#out + 1], seen[name] = name, true
                end
            end
        end
    end
    -- Executors lacking listfiles can still use and refresh known profiles and Default.
    for path in pairs(self.known) do
        if path:sub(1, #folder + 1) == folder .. "/" and self:Exists(path) then
            local name = path:match("([^/]+)%.json$")
            if name and not seen[name] then
                out[#out + 1], seen[name] = name, true
            end
        end
    end
    if self:Exists(folder .. "/Default.json") and not seen.Default then
        table.insert(out, "Default")
    end
    table.sort(out, function(a, b)
        return a:lower() == b:lower() and a < b or a:lower() < b:lower()
    end)
    return out
end
function Maid:Spawn(fn)
    if self.dead then
        return
    end
    local thread, cancel
    cancel = function()
        if thread and coroutine.running() ~= thread and coroutine.status(thread) == "suspended" then
            task.cancel(thread)
        end
    end
    thread = task.defer(function()
        if not self.dead then
            fn()
        end
        self:Remove(cancel)
    end)
    self:Add(cancel)
    return cancel
end

Profiles.stateful = {
    Toggle = true,
    Slider = true,
    NumericStepper = true,
    RangeSlider = true,
    Dropdown = true,
    MultiDropdown = true,
    ColorPicker = true,
    Textbox = true,
    SpatialSelector = true,
}
function Profiles.init(w, config)
    local self = setmetatable({
        window = w,
        store = Storage.new(config.Filesystem),
        placeId = game.PlaceId,
        gameName = Storage.gameName(config.GameName, tostring(game.PlaceId)),
        silentLoad = config.SilentLoad == true,
        autoloadCallbacks = config.AutoloadCallbacks ~= false,
        autoFinalize = config.AutoFinalize ~= false,
        uiReady = false,
        buildDepth = 0,
        building = {},
        pendingValues = {},
        autoloadState = config.Autoload == false and "Disabled" or "WaitingForControls",
        debug = config.ConfigDebug == true,
        autoloadAllowed = config.Autoload ~= false,
        ready = config.GameName ~= nil,
    }, { __index = Profiles })
    w.persistence = self
    self:Paths()
    local ready, err = self.store:EnsureFolder("Neron/End")
    self.status = ready and "PersistenceReady" or "FilesystemUnavailable"
    self.error = err
    local contents = self.store:Read("Neron/End/Theme.json")
    local prefs = contents and Storage.decode(contents)
    if prefs and (prefs.schemaVersion == 1 or prefs.schemaVersion == 0) then
        Geometry.restore(w, prefs, config)
        if config.Theme == nil and Library.themeName == nil and Presentation.themes[prefs.theme] then
            w.themeName = prefs.theme
        end
        if config.Language == nil and Library.language == nil and Locale.dictionaries[prefs.language] then
            w.language = prefs.language
        end
        local useStoredTheme = config.Theme == nil and Library.themeName == nil
        if useStoredTheme then
            w.customAccent = config.Accent or Presentation.decodeColor(prefs.accent)
            w.themeOverrides = {}
        end
        if useStoredTheme and type(prefs.overrides) == "table" then
            for token, color in pairs(prefs.overrides) do
                local parsed = Theme[token] and Presentation.decodeColor(color)
                if parsed then
                    w.themeOverrides[token] = parsed
                end
            end
        end
        Presentation.apply(w)
        w:SetLanguage(w.language, true)
    end
    if self.ready then
        local folderReady, failure = self.store:EnsureFolder(self.folder)
        self.status, self.error = folderReady and "PersistenceReady" or "SaveFailure", failure
        self:QueueAutoload()
    else
        self.metadataCancel = w.bag:Spawn(function()
            local ok, info = pcall(S.Marketplace.GetProductInfo, S.Marketplace, game.PlaceId)
            if w.destroyed or self.ready then
                return
            end
            if ok and type(info) == "table" and type(info.Name) == "string" then
                self.gameName = Storage.gameName(info.Name, tostring(game.PlaceId))
            end
            self.ready = true
            self:Paths()
            local folderReady, failure = self.store:EnsureFolder(self.folder)
            self.status, self.error = folderReady and "PersistenceReady" or "SaveFailure", failure
            self:QueueAutoload()
            if w.settingsOpen then
                SettingsUI.refreshProfiles(w)
            end
        end)
        w.bag:After(5, function()
            if self.ready or w.destroyed then
                return
            end
            self.ready = true
            if self.metadataCancel then
                w.bag:Remove(self.metadataCancel, true)
                self.metadataCancel = nil
            end
            local folderReady, failure = self.store:EnsureFolder(self.folder)
            self.status, self.error = folderReady and "PersistenceReady" or "SaveFailure", failure
            self:QueueAutoload()
            if w.settingsOpen then
                SettingsUI.refreshProfiles(w)
            end
        end)
    end
end
function Profiles:Paths()
    self.folder = "Neron/" .. self.gameName .. "/Settings"
end
function Profiles:Writable()
    if self.window.destroyed then
        return false, "WindowDestroyed"
    end
    if not self.store.available then
        return false, "FilesystemUnavailable"
    end
    if not self.ready then
        return false, "ResolvingGame"
    end
    if self.busy then
        return false, "Failed"
    end
    return true
end
function Profiles:Status()
    if not self.store.available then
        return "FilesystemUnavailable"
    end
    if not self.ready then
        return "ResolvingGame"
    end
    return self.status
end
function Profiles:Name(name)
    if type(name) ~= "string" then
        return nil, "InvalidName"
    end
    local clean = Storage.sanitize(name)
    if not clean then
        return nil, "InvalidName"
    end
    return clean
end
function Profiles:Path(name)
    return self.folder .. "/" .. name .. ".json"
end
-- Registry, readiness, hydration and reporting share this one manager. No second config store.
function Profiles:Debug(message)
    if self.debug then
        print("[Neron Config] " .. message)
    end
end
function Profiles:BeginControl(control)
    self.building[control] = true
    if not self.autoloadChecked then
        self.uiReady = false
    end
    if self.readyCancel then
        self.window.bag:Remove(self.readyCancel, true)
        self.readyCancel = nil
    end
end
function Profiles:EndControl(control)
    self.building[control] = nil
    if self.window.destroyed then
        return
    end
    if control.initialized and not control.destroyed and self.autoloadChecked then
        self:QueuePending(control.flag)
    end
    if
        control.initialized
        and self.baseline
        and not self.applying
        and control.flag
        and Profiles.stateful[control.kind]
        and control.config.Persistent ~= false
    then
        self:UpdateDirty(control)
    end
    self:QueueReady()
end
function Profiles:QueueReady()
    if
        self.readyCancel
        or self.window.destroyed
        or not self.window.constructed
        or not self.autoFinalize
        or self.buildDepth > 0
        or next(self.building)
    then
        return
    end
    -- This is a construction-turn boundary, not a duration guess. Yielding builders opt into Finalize.
    self.readyCancel = self.window.bag:After(0, function()
        self.readyCancel = nil
        if self.buildDepth == 0 and not next(self.building) then
            self:Finalize()
        end
    end, true)
end
function Profiles:Finalize()
    if self.window.destroyed then
        return false, "WindowDestroyed"
    end
    if not self.window.constructed or self.buildDepth > 0 or next(self.building) then
        return false, "WaitingForControls"
    end
    self.uiReady = true
    self:QueueAutoload()
    for flag in pairs(self.pendingValues) do
        self:QueuePending(flag)
    end
    return true
end
function Profiles:ControlChanged(control)
    if
        not control.initialized
        or not control.flag
        or control.config.Persistent == false
        or not Profiles.stateful[control.kind]
    then
        return
    end
    if not self.applying and not control.hydrating and not control.updatingOptions then
        -- A user/API edit always wins over a queued late startup value.
        self.pendingValues[control.flag] = nil
    end
    if self.activeProfile and not self.applying then
        self:UpdateDirty(control)
    end
end
function Profiles:UpdateDirty(control)
    if not self.baseline then
        return
    end
    self.dirtyFlags = self.dirtyFlags or {}
    if control and control.flag then
        local previous = self.baseline[control.flag]
        local modified = control.destroyed and previous ~= nil
            or (not control.destroyed and not U.equal(control:Serialize(), previous))
        self.dirtyFlags[control.flag] = modified and true or nil
    else
        -- Full reconciliation is operation-driven; slider/text editing checks only its own flag.
        table.clear(self.dirtyFlags)
        for flag, entry in pairs(self.baseline) do
            local owner = self.window.flagOwners[flag]
            if not owner or owner.destroyed or not U.equal(owner:Serialize(), entry) then
                self.dirtyFlags[flag] = true
            end
        end
        for flag, owner in pairs(self.window.flagOwners) do
            if
                owner.initialized
                and Profiles.stateful[owner.kind]
                and owner.config.Persistent ~= false
                and self.baseline[flag] == nil
            then
                self.dirtyFlags[flag] = true
            end
        end
    end
    local dirty = next(self.dirtyFlags) ~= nil
    if self.dirty ~= dirty then
        self.dirty = dirty
        self:Feedback()
        self:Changed()
    end
end
function Profiles:Feedback(key, name, result)
    if key then
        self.operation = { key = key, name = name, result = result }
        self:Debug(key .. (name and " " .. name or ""))
    end
    local w = self.window
    if w.destroyed then
        return
    end
    if w.persistenceLabel and not w.persistenceLabel.destroyed then
        local operation = self.operation
        local text = operation and Locale.text(w, operation.key) or Locale.text(w, self:Status())
        if operation and operation.name then
            text = operation.name .. " · " .. text
        end
        if operation and operation.result then
            local r = operation.result
            text ..= " · " .. string.format(Locale.text(w, "RestoreSummary"), r.applied, r.ignored, r.failed)
        end
        w.persistenceLabel:Set(text, true)
    end
    if SettingsUI.updateProfileStates then
        SettingsUI.updateProfileStates(w)
    end
end
function Profiles:Snapshot()
    local entries, count = {}, 0
    for flag, control in pairs(self.window.flagOwners) do
        if
            control.initialized
            and not control.destroyed
            and Profiles.stateful[control.kind]
            and control.config.Persistent ~= false
        then
            count += 1
            if count > 2048 then
                error("Profile exceeds 2048 persisted controls", 0)
            end
            -- Settle a Textbox draft (including non-Live edits) through the same public setter.
            if control.kind == "Textbox" then
                local draftStart = control.editStart
                control:Set(control.box.Text, true)
                control.editStart = draftStart
            end
            local entry = control:Serialize()
            local _, valid, reason = control:Deserialize(entry)
            if not valid then
                error("Invalid control " .. flag .. ": " .. tostring(reason), 0)
            end
            control:RefreshVisual(false) -- repair a directly modified compatibility Flags mirror
            entries[flag] = entry
        end
    end
    local now = os.time()
    return {
        schemaVersion = 2,
        libraryVersion = Library.Version,
        game = self.gameName,
        placeId = self.placeId,
        createdAt = now,
        updatedAt = now,
        savedAt = now,
        values = entries,
    }
end
function Profiles:Migrate(data)
    if type(data) ~= "table" then
        return nil, "InvalidProfile"
    end
    local version = data.schemaVersion
    if version ~= nil and version ~= 0 and version ~= 1 and version ~= 2 then
        return nil, "InvalidProfile"
    end
    if version ~= nil and type(data.values) ~= "table" then
        return nil, "InvalidProfile"
    end
    local source = data.values or data.Flags or data.flags or data
    if type(source) ~= "table" then
        return nil, "InvalidProfile"
    end
    -- Preserve unknown entries, including false, so late registration can still resolve them.
    local migrated = {
        schemaVersion = 2,
        libraryVersion = data.libraryVersion,
        game = data.game,
        placeId = data.placeId,
        createdAt = data.createdAt,
        updatedAt = data.updatedAt,
        savedAt = data.savedAt,
        values = {},
    }
    local count = 0
    for flag, entry in pairs(source) do
        count += 1
        if count > 2048 or type(flag) ~= "string" or #flag == 0 or #flag > 256 then
            return nil, "InvalidProfile"
        end
        if version == 1 or version == 2 then
            if type(entry) ~= "table" or (entry.kind ~= nil and type(entry.kind) ~= "string") then
                return nil, "InvalidProfile"
            end
            migrated.values[flag] =
                { kind = entry.kind, value = U.copy(entry.value), alpha = entry.alpha, empty = entry.empty }
        elseif type(entry) == "table" and type(entry.kind) == "string" then
            migrated.values[flag] =
                { kind = entry.kind, value = U.copy(entry.value), alpha = entry.alpha, empty = entry.empty }
        else
            migrated.values[flag] = { value = U.copy(entry) }
        end
    end
    self:Debug("Decoded schema " .. tostring(version or "legacy") .. " -> 2")
    return migrated
end
function Profiles:Read(name)
    local clean, err = self:Name(name)
    if not clean then
        return nil, err
    end
    self:Debug("Reading " .. clean)
    local json, reason = self.store:Read(self:Path(clean))
    if not json then
        return nil, reason
    end
    local data, failure = Storage.decode(json)
    if not data then
        return nil, failure
    end
    return self:Migrate(data)
end
function Profiles:ValidValue(control, entry)
    local result, valid, reason = control:Deserialize(entry)
    return result and result.value, valid, reason
end
function Profiles:Policy(options)
    if type(options) ~= "table" then
        options = { Silent = options == true }
    end
    return {
        FireCallbacks = options.FireCallbacks ~= false and options.FireCallback ~= false and options.Silent ~= true,
        Animate = options.Animate ~= false,
        Source = options.Source or "Config",
    }
end
function Profiles:Prepare(data, result)
    local plan = {}
    local flags = {}
    for flag in pairs(data.values) do
        flags[#flags + 1] = flag
    end
    table.sort(flags) -- deterministic callback/application order
    for _, flag in ipairs(flags) do
        local control, entry = self.window.flagOwners[flag], data.values[flag]
        if not control or control.destroyed or not control.initialized then
            result.unknown += 1
            result.ignored += 1
            result.pending[flag] = entry
            result.details[flag] = "Unknown control"
        elseif not Profiles.stateful[control.kind] or control.config.Persistent == false then
            result.ignored += 1
            result.details[flag] = "Not persistent"
        else
            local ok, normalized, valid, reason = pcall(control.Deserialize, control, entry)
            if ok and valid then
                local expected = { kind = control.kind, value = U.copy(normalized.value) }
                if control.kind == "ColorPicker" then
                    expected.value = Presentation.colorData(normalized.value)
                    if control.hasAlpha then
                        expected.alpha = normalized.alpha
                    end
                elseif control.kind == "Dropdown" and normalized.value == nil then
                    expected.empty = true
                end
                plan[#plan + 1] = {
                    flag = flag,
                    control = control,
                    normalized = normalized,
                    expected = expected,
                    previous = control:Serialize(),
                    previousRevision = control.revision,
                }
            else
                result.ignored += 1
                result.details[flag] = ok and reason or tostring(normalized)
                if reason == "WaitingForOptions" then
                    result.pending[flag] = entry
                end
                self:Debug("Skipped " .. flag .. ": " .. tostring(result.details[flag]))
            end
        end
    end
    return plan
end
function Profiles:Apply(data, options)
    local policy = self:Policy(options)
    local result = {
        applied = 0,
        ignored = 0,
        failed = 0,
        unknown = 0,
        verified = 0,
        callbackFailed = 0,
        details = {},
        pending = {},
    }
    -- All decoding/schema validation has completed before this phase. Normalize everything before mutation.
    local plan = self:Prepare(data, result)
    self.applying = true
    local applied = {}
    for _, item in ipairs(plan) do
        local control = item.control
        self.window.input:Cancel(control) -- a captured drag must not overwrite a loaded value later
        control.hydrating = true
        applied[#applied + 1] = item
        local ok, accepted, reason = pcall(function()
            local _, accepted, reason = control:SetValue(
                item.normalized.value,
                { Silent = true, Animate = policy.Animate, Alpha = item.normalized.alpha, Source = policy.Source }
            )
            if not accepted then
                return false, reason
            end
            return control:VerifyHydration(item.expected, true)
        end)
        control.hydrating = nil
        if not ok or not accepted then
            result.failed += 1
            result.details[item.flag] = not ok and tostring(accepted) or reason or "State verification failed"
            item.rejected = true
            local restored, valid = control:Deserialize(item.previous)
            if valid then
                pcall(control.SetValue, control, restored.value, { Silent = true, Animate = false, Alpha = restored.alpha, Source = "Rollback" })
            end
        else
            self:Debug("Applying " .. item.flag .. " (" .. control.kind .. ")")
        end
    end
    -- Stage B: all controls/UI/Flags are ready before any feature callback can inspect dependencies.
    if policy.FireCallbacks then
        for _, item in ipairs(plan) do
            local control = item.control
            if
                not item.rejected and not control.destroyed
                and (
                    not U.equal(item.previous, control:Serialize())
                    or control.emissionRevision ~= control.revision
                    or control.callbackError ~= nil
                )
            then
                -- A preceding callback may already have applied/emitted this exact final state.
                if
                    control.emissionRevision ~= control.revision
                    or not U.equal(control.lastEmitted, control:Serialize())
                    or control.callbackError ~= nil
                then
                    control:_emit()
                end
                if control.callbackError then
                    result.callbackFailed += 1
                    item.callbackFailed = true
                    result.details[item.flag] = control.callbackError
                end
            end
        end
    end
    -- Verify again after callbacks; consumer code is allowed to change state, but that is not a full restore.
    for _, item in ipairs(plan) do
        local control = item.control
        local ok, verified, reason = pcall(control.VerifyHydration, control, item.expected, true)
        if item.rejected then
            -- Already counted at the setter stage.
        elseif ok and verified then
            if not item.callbackFailed then
                result.applied += 1
            end
            result.verified += 1
        else
            result.failed += 1
            result.details[item.flag] = ok and reason or tostring(verified)
        end
    end
    result.failed += result.callbackFailed
    self.applying = false
    self.lastResult = result
    self:Debug(
        string.format("Completed: %d applied, %d skipped, %d failed", result.applied, result.ignored, result.failed)
    )
    return result.applied, result.ignored, result
end
function Profiles:Changed()
    local w = self.window
    if self.refreshCancel or w.destroyed or not w.settingsOpen or w.settingsCategory ~= "Profiles" then
        return
    end
    self.refreshCancel = w.bag:After(0, function()
        self.refreshCancel = nil
        if w.settingsOpen and w.settingsCategory == "Profiles" then
            SettingsUI.refreshProfiles(w)
        end
    end, true)
end
function Profiles:CancelStartup()
    self.autoloadChecked = true
    self.autoloadState = "Complete"
    self.pendingValues = {}
    self.hydrationResult = nil
    if self.queued then
        self.window.bag:Remove(self.queued, true)
        self.queued = nil
    end
end
function Profiles:Save(name, create)
    local ready, reason = self:Writable()
    if not ready then
        self:Feedback(reason)
        return false, reason
    end
    local clean, err = self:Name(name)
    if not clean then
        self:Feedback(err)
        return false, err
    end
    if next(self.building) or self.buildDepth > 0 then
        return false, "WaitingForControls"
    end
    self.busy = true
    self:Feedback("Saving", clean)
    local ok, success, failure = xpcall(function()
        local checked, exists = self.store:Call("isfile", self:Path(clean))
        if not checked then
            return false, exists
        end
        if create and exists then
            return false, "ProfileExists"
        end
        local snapshot = self:Snapshot()
        local previous = exists and self:Read(clean)
        if previous and U.finite(previous.createdAt, nil) then
            snapshot.createdAt = previous.createdAt
        end
        local saved, why = self.store:Write(self:Path(clean), snapshot)
        if saved then
            self:CancelStartup() -- saving user's current state must not be followed by stale startup hydration
            self.activeProfile, self.baseline, self.dirty = clean, snapshot.values, false
            self.dirtyFlags = {}
            self.failedProfile = nil
            self.status, self.error = "PersistenceReady", nil
        end
        return saved, why
    end, debug.traceback)
    self.busy = false
    if not ok then
        success, failure = false, tostring(success)
    end
    self:Feedback(success and "Saved" or "SaveFailure", clean)
    self:Changed()
    for flag in pairs(self.pendingValues) do
        self:QueuePending(flag)
    end
    return success, failure
end
function Profiles:Load(name, options)
    local ready, reason = self:Writable()
    if not ready then
        self:Feedback(reason)
        return false, reason
    end
    local clean, err = self:Name(name)
    if not clean then
        self:Feedback(err)
        return false, err
    end
    if next(self.building) or self.buildDepth > 0 then
        return false, "WaitingForControls"
    end
    self.busy = true
    self.lastResult = nil
    self:Feedback("Loading", clean)
    local ok, success, failure, result = xpcall(function()
        local data, why = self:Read(clean)
        if not data then
            return false, why
        end
        self:CancelStartup()
        local _, _, report = self:Apply(data, options)
        self.activeProfile = clean
        self.pendingValues = report.pending
        self.hydrationResult = report
        self.pendingPolicy = self:Policy(options)
        self.pendingProfile = clean
        self.baseline = self:Snapshot().values
        self.dirtyFlags = {}
        self.dirty = false
        return report.failed == 0, report.failed == 0 and report or "RestoreFailure", report
    end, debug.traceback)
    self.busy, self.applying = false, false
    if not ok then
        success, failure = false, tostring(success)
    end
    self.failedProfile = not success and clean or nil
    if not success then
        self:UpdateDirty()
        result = result
            or {
                applied = 0,
                ignored = 0,
                failed = 1,
                unknown = 0,
                verified = 0,
                callbackFailed = 0,
                details = { profile = failure },
                pending = {},
            }
    end
    self.lastResult = result
    self:Feedback(
        success and (failure.ignored > 0 and "LoadedWithWarnings" or "Loaded") or "RestoreFailure",
        clean,
        result
    )
    self:Changed()
    for flag in pairs(self.pendingValues) do
        self:QueuePending(flag)
    end
    -- Preserve the established boolean + counts API; failures additionally expose the report in slot three.
    return success, failure, result
end

function Profiles:AutoloadData()
    local json = self.store:Read("Neron/End/Autoload.json")
    local data = json and Storage.decode(json)
    if data and data.schemaVersion == 0 and data.placeId ~= nil then
        data = {
            schemaVersion = 1,
            games = {
                [tostring(data.placeId)] = {
                    game = data.game,
                    placeId = data.placeId,
                    profile = data.profile,
                    enabled = data.enabled == true,
                },
            },
        }
    end
    if not data or data.schemaVersion ~= 1 or type(data.games) ~= "table" then
        data = { schemaVersion = 1, games = {} }
    end
    return data
end
function Profiles:SetAutoload(name, enabled)
    local ready, err = self:Writable()
    if not ready then
        return false, err
    end
    local data = self:AutoloadData()
    local clean
    if enabled ~= false then
        clean = self:Name(name)
        if not clean then
            return false, "InvalidName"
        end
        local valid, err = self:Read(clean)
        if not valid then
            return false, err
        end
    end
    local record = { game = self.gameName, placeId = self.placeId, profile = clean, enabled = enabled ~= false }
    data.games[tostring(self.placeId)] = record
    local ok, err = self.store:Write("Neron/End/Autoload.json", data)
    if ok then
        self.autoload = record
        self:Feedback(enabled ~= false and "AutoloadEnabled" or "AutoloadDisabled", clean)
        self:Changed()
    end
    return ok, err
end
function Profiles:QueueAutoload()
    if
        self.queued
        or self.busy
        or self.window.destroyed
        or not self.ready
        or not self.uiReady
        or self.buildDepth > 0
        or next(self.building)
        or not self.autoloadAllowed
        or self.autoloadChecked
    then
        return
    end
    self.autoloadState = "WaitingForControls"
    self.queued = self.window.bag:After(0, function()
        self.queued = nil
        if self.window.destroyed or not self.uiReady or self.buildDepth > 0 or next(self.building) or self.busy then
            self:QueueReady()
            return
        end
        if self.autoloadChecked then
            return
        end
        -- Consume the attempt before any read/callback; reentrancy cannot start it a second time.
        self.autoloadChecked = true
        self.autoloadState = "Loading"
        local record = self:AutoloadData().games[tostring(self.placeId)]
        if
            type(record) == "table"
            and record.enabled == true
            and record.game == self.gameName
            and record.placeId == self.placeId
        then
            self.autoload = record
            local ok, reason, report = self:Load(
                record.profile,
                { FireCallbacks = self.autoloadCallbacks, Animate = false, Source = "Autoload" }
            )
            self.autoloadError = not ok and reason or nil
            self.autoloadResult = report
            if not ok then
                local detail = ""
                if report and report.details then
                    local keys = {}
                    for flag in pairs(report.details) do table.insert(keys, flag) end
                    table.sort(keys)
                    for _, flag in ipairs(keys) do
                        if detail ~= "" then detail ..= " | " end
                        detail ..= flag .. ": " .. tostring(report.details[flag]):sub(1, 160)
                        if #detail > 400 then break end
                    end
                end
                self.window:Notify("RestoreFailure", detail ~= "" and detail or Locale.text(self.window, reason or "Failed"), "Warning")
            else
                self.window:Notify(
                    report.ignored > 0 and "LoadedWithWarnings" or "Loaded",
                    record.profile
                        .. " · "
                        .. string.format(
                            Locale.text(self.window, "RestoreSummary"),
                            report.applied,
                            report.ignored,
                            report.failed
                        ),
                    report.ignored > 0 and "Warning" or "Success"
                )
            end
        end
        self.autoloadState = self.autoloadError and "Failed" or (next(self.pendingValues) and "WaitingForControls" or "Complete")
        self:Feedback()
        self:Changed()
    end, true)
end
function Profiles:MergePendingReport(flag, report)
    local aggregate = self.hydrationResult
    if not aggregate then
        return report
    end
    if aggregate.details[flag] == "Unknown control" then
        aggregate.unknown = math.max(0, aggregate.unknown - 1)
    end
    aggregate.applied += report.applied
    aggregate.verified += report.verified
    aggregate.ignored = math.max(0, aggregate.ignored - 1) + report.ignored
    aggregate.failed += report.failed
    aggregate.callbackFailed += report.callbackFailed
    aggregate.details[flag] = report.details[flag]
    self.lastResult = aggregate
    return aggregate
end
function Profiles:QueuePending(flag)
    if not flag or not self.pendingValues[flag] or self.window.destroyed then
        return
    end
    local control = self.window.flagOwners[flag]
    if not control or not control.initialized or control.destroyed or control.pendingCancel then
        return
    end
    control.pendingCancel = control.bag:After(0, function()
        control.pendingCancel = nil
        if self.busy or self.buildDepth > 0 or not self.uiReady then
            return
        end
        local entry = self.pendingValues[flag]
        if not entry or self.window.flagOwners[flag] ~= control or self.activeProfile ~= self.pendingProfile then
            return
        end
        local normalized, valid, reason = control:Deserialize(entry)
        if not valid then
            if reason ~= "WaitingForOptions" then
                self.pendingValues[flag] = nil
            end
            self:Debug("Late " .. flag .. ": " .. tostring(reason))
            return
        end
        -- Consume before applying/callback so a callback-created control cannot repeat this hydration.
        self.pendingValues[flag] = nil
        self.busy = true
        local ok, applied, ignored, report = xpcall(function()
            return self:Apply({ values = { [flag] = entry } }, self.pendingPolicy)
        end, debug.traceback)
        self.busy, self.applying = false, false
        if not ok then
            report = {
                applied = 0,
                ignored = 0,
                failed = 1,
                unknown = 0,
                verified = 0,
                callbackFailed = 0,
                details = { [flag] = tostring(applied) },
                pending = {},
            }
        end
        local merged = self:MergePendingReport(flag, report)
        if report.failed > 0 then
            self.failedProfile = self.activeProfile
            self:Feedback("RestoreFailure", self.activeProfile, merged)
        else
            self.baseline[flag] = control:Serialize()
            self:UpdateDirty(control)
            self:Feedback(merged.ignored > 0 and "LoadedWithWarnings" or "Loaded", self.activeProfile, merged)
        end
        self:Changed()
    end, true)
end

function Profiles:QueuePresentation()
    if self.window.destroyed then
        return
    end
    Library.preferenceRevision = (Library.preferenceRevision or 0) + 1
    self.preferenceRevision = Library.preferenceRevision
    if self.presentationCancel then
        self.window.bag:Remove(self.presentationCancel, true)
    end
    self.presentationCancel = self.window.bag:After(0.30, function()
        self.presentationCancel = nil
        local ok, err = self:SavePresentation()
        if not ok and self.window.settingsOpen then
            self.window:Notify("SaveFailure", Locale.text(self.window, err or "Failed"), "Warning")
        end
    end)
end
function Profiles:SavePresentation()
    if self.preferenceRevision and self.preferenceRevision ~= Library.preferenceRevision then
        return true
    end
    local w, overrides = self.window, {}
    for token, color in pairs(w.themeOverrides) do
        overrides[token] = Presentation.colorData(color)
    end
    local ok, err = self.store:Write("Neron/End/Theme.json", {
        schemaVersion = 1,
        theme = w.themeName,
        language = w.language,
        accent = w.customAccent and Presentation.colorData(w.customAccent),
        overrides = overrides,
        windows = Library.geometryPrefs or {},
    })
    self.presentationError = ok and nil or err
    return ok, err
end
function Window:SaveProfile(name)
    return self.persistence:Save(name, false)
end
function Window:CreateProfile(name)
    return self.persistence:Save(name, true)
end
function Window:LoadProfile(name, silent)
    return self.persistence:Load(name, silent)
end
function Window:RefreshProfiles()
    return self.persistence.store:List(self.persistence.folder)
end
function Window:GetActiveProfile()
    return self.persistence.activeProfile
end
function Window:GetPersistenceStatus()
    return {
        available = self.persistence.store.available,
        ready = self.persistence.ready,
        hydrationReady = self.persistence.uiReady,
        autoloadState = self.persistence.autoloadState,
        game = self.persistence.gameName,
        folder = self.persistence.folder,
        canDelete = type(self.persistence.store.api.delfile) == "function",
        canList = type(self.persistence.store.api.listfiles) == "function",
    }
end
function Window:ExportProfile(name)
    local data, err
    if name then
        data, err = self.persistence:Read(name)
    else
        local ok, snapshot = pcall(self.persistence.Snapshot, self.persistence)
        if not ok then
            return nil, tostring(snapshot)
        end
        data = snapshot
    end
    if not data then
        return nil, err
    end
    return Storage.encode(data)
end
function Window:ImportProfile(name, json, overwrite)
    local ready, reason = self.persistence:Writable()
    if not ready then
        return false, reason
    end
    local clean, err = self.persistence:Name(name)
    if not clean then
        return false, err
    end
    local data, failure = Storage.decode(json)
    if not data then
        return false, failure
    end
    data, failure = self.persistence:Migrate(data)
    if not data then
        return false, failure
    end
    local path = self.persistence:Path(clean)
    local checked, exists = self.persistence.store:Call("isfile", path)
    if not checked then
        return false, exists
    end
    if not overwrite and exists then
        return false, "ProfileExists"
    end
    data.game, data.placeId, data.updatedAt = self.persistence.gameName, self.persistence.placeId, os.time()
    local ok, reason = self.persistence.store:Write(path, data)
    if ok then
        self.persistence.status, self.persistence.error = "PersistenceReady", nil
        self.persistence:Changed()
    end
    return ok, reason
end
function Window:DuplicateProfile(name, newName)
    local json, err = self:ExportProfile(name)
    if not json then
        return false, err
    end
    return self:ImportProfile(newName, json, false)
end
function Window:RenameProfile(name, newName)
    local manager = self.persistence
    local ready, reason = manager:Writable()
    if not ready then
        return false, reason
    end
    if type(manager.store.api.delfile) ~= "function" then
        return false, "FilesystemUnavailable"
    end
    local old, err = manager:Name(name)
    local new = manager:Name(newName)
    if not old or not new then
        return false, err or "InvalidName"
    end
    if old == new then
        return true
    end
    local ok, reason = self:DuplicateProfile(old, new)
    if not ok then
        return false, reason
    end
    local record = manager:AutoloadData().games[tostring(manager.placeId)]
    local wasAutoload = type(record) == "table"
        and record.enabled
        and record.game == manager.gameName
        and record.profile == old
    if wasAutoload then
        local moved, failure = self:SetAutoload(new)
        if not moved then
            manager.store:Delete(manager:Path(new))
            return false, failure
        end
    end
    local deleted, failure = manager.store:Delete(manager:Path(old))
    if not deleted then
        -- Only discard the destination after positively reading the source. A failed
        -- post-delete verification must never remove the last recoverable copy.
        if manager:Read(old) then
            if wasAutoload then
                self:SetAutoload(old)
            end
            manager.store:Delete(manager:Path(new))
        else
            if manager.activeProfile == old then
                manager.activeProfile = new
            end
            manager:Changed()
        end
        return false, failure
    end
    if manager.activeProfile == old then
        manager.activeProfile = new
    end
    manager:Changed()
    return true
end
function Window:DeleteProfile(name)
    local manager = self.persistence
    local ready, reason = manager:Writable()
    if not ready then
        return false, reason
    end
    if type(manager.store.api.delfile) ~= "function" then
        return false, "FilesystemUnavailable"
    end
    local clean, err = manager:Name(name)
    if not clean then
        return false, err
    end
    if not manager.store:Exists(manager:Path(clean)) then
        return false, "MissingProfile"
    end
    local record = manager:AutoloadData().games[tostring(manager.placeId)]
    local targeted = type(record) == "table"
        and record.enabled
        and record.game == manager.gameName
        and record.profile == clean
    if targeted then
        local ok, reason = self:DisableAutoload()
        if not ok then
            return false, reason
        end
    end
    local ok, reason = manager.store:Delete(manager:Path(clean))
    if not ok and targeted then
        self:SetAutoload(clean)
    end
    if ok and manager.activeProfile == clean then
        manager.activeProfile = nil
    end
    if ok then
        manager.pendingValues = {}
        manager:Changed()
    end
    return ok, reason
end
function Window:SetAutoload(name)
    return self.persistence:SetAutoload(name, true)
end
function Window:DisableAutoload()
    return self.persistence:SetAutoload(nil, false)
end
function Window:GetAutoload()
    local record = self.persistence:AutoloadData().games[tostring(self.persistence.placeId)]
    return type(record) == "table"
            and record.game == self.persistence.gameName
            and record.placeId == self.persistence.placeId
            and table.clone(record)
        or { enabled = false }
end
function Window:IsReady()
    return not self.destroyed and self.persistence.uiReady
end
function Window:Finalize()
    return self.persistence:Finalize()
end
function Window:BeginUpdate()
    local manager = self.persistence
    manager.buildDepth += 1
    manager.uiReady = false
    return self
end
function Window:EndUpdate()
    local manager = self.persistence
    assert(manager.buildDepth > 0, "Neron EndUpdate without BeginUpdate")
    manager.buildDepth -= 1
    if manager.buildDepth == 0 then
        manager:Finalize()
        for flag in pairs(manager.pendingValues) do
            manager:QueuePending(flag)
        end
    end
    return self
end
function Window:GetControl(flag)
    return self.flagOwners[flag]
end
function Window:ApplyAutoload()
    local manager = self.persistence
    if manager.busy then
        return self
    end
    -- Explicit API request can reapply; implicit startup still executes exactly once.
    manager:CancelStartup()
    manager.autoloadChecked = false
    manager.autoloadState = "WaitingForControls"
    manager:QueueAutoload()
    return self
end
function Window:GetConfigDiagnostics()
    local manager = self.persistence
    local r = manager.lastResult
    return {
        ready = manager.uiReady,
        autoloadState = manager.autoloadState,
        activeProfile = manager.activeProfile,
        dirty = manager.dirty == true,
        operation = manager.operation and { key = manager.operation.key, name = manager.operation.name },
        result = r and {
            applied = r.applied,
            ignored = r.ignored,
            failed = r.failed,
            unknown = r.unknown,
            verified = r.verified,
            callbackFailed = r.callbackFailed,
            details = table.clone(r.details),
        },
    }
end

-- Dedicated system interface: never inserted in Window.tabs, search index or consumer flags.
function SettingsUI.text(w, parent, key, props, role)
    local label = U.label(parent, Locale.text(w, key), T.Type.Value, w.theme[role or "SystemText"], props)
    U.bind(w, label, "TextColor3", role or "SystemText")
    Locale.bind(w, label, "Text", key)
    return label
end
function SettingsUI.interactive(w, object)
    if w.destroyed or not w.visible or not w.settingsOpen then
        return false
    end
    if object:GetAttribute("NeronPromotionDisabled") == true then
        return false
    end
    if w.confirmation then
        return object:IsDescendantOf(w.confirmation.panel)
    end
    if w.transfer then
        return object:IsDescendantOf(w.transfer.panel)
    end
    if not w.settingsPanel or not object:IsDescendantOf(w.settingsPanel) then
        return false
    end
    for key, page in pairs(w.settingsPages) do
        if object:IsDescendantOf(page.host) then
            return w.settingsCategory == key
        end
    end
    return true
end
-- Navigation, theme, language and profile rows share one latest-state-wins renderer.
function SettingsUI.choice(w, entry, bag, selected)
    entry.choiceState = { Hovered = false, Pressed = false }
    entry.selected = selected
    local interactive = entry.usable or function()
        return SettingsUI.interactive(w, entry.row)
    end
    entry.pressOwner = {
        state = entry.choiceState,
        _render = function()
            entry:_render()
        end,
    }
    function entry:_render()
        if not self.row.Parent then
            return
        end
        local on, state = self.selected(), self.choiceState
        w.motion:To(self.row, T.Motion.Micro, {
            BackgroundTransparency = self.transparent and ((on or state.Hovered or state.Pressed) and 0 or 1) or 0,
            BackgroundColor3 = state.Pressed and w.theme.RowPressed
                or (on and w.theme.SurfaceSelected or (state.Hovered and w.theme.RowHover or w.theme.RowBackground)),
        })
        if self.label then
            w.motion:To(
                self.label,
                T.Motion.Micro,
                { TextColor3 = (on or state.Hovered) and w.theme.TextPrimary or w.theme.SystemText }
            )
        end
        if self.icon then
            Icons.color(
                self.icon,
                on and w.theme.Accent
                    or (state.Hovered and w.theme.TextPrimary or w.theme[self.idleIcon or "SystemText"])
            )
        end
        if self.dot then
            self.dot.Visible = on
            self.dot.BackgroundColor3 = w.theme.Accent
        end
        if self.indicator then
            self.indicator.Visible = on
            self.indicator.BackgroundColor3 = w.theme.Accent
        end
        if self.stroke then
            w.motion:To(self.stroke, T.Motion.Micro, {
                Color = on and w.theme.Accent or w.theme.SurfaceEdge,
                Transparency = on and 0.5 or (state.Hovered and 0.3 or 0.75),
            })
        end
    end
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[entry.row] = entry
    bag:Add(function()
        w.systemRenders[entry.row] = nil
        w.pressed[entry.pressOwner] = nil
    end)
    U.connect(bag, entry.row.MouseEnter, function()
        if interactive() then
            entry.choiceState.Hovered = true
            entry:_render()
        end
    end)
    U.connect(bag, entry.row.MouseLeave, function()
        entry.choiceState.Hovered, entry.choiceState.Pressed = false, false
        w.pressed[entry.pressOwner] = nil
        entry:_render()
    end)
    U.connect(bag, entry.row.InputBegan, function(event)
        if U.primary(event) and interactive() then
            entry.choiceState.Pressed = true
            w.pressed[entry.pressOwner] = event
            entry:_render()
        end
    end)
    U.connect(bag, entry.row.InputEnded, function(event)
        if U.primary(event) then
            entry.choiceState.Pressed = false
            w.pressed[entry.pressOwner] = nil
            entry:_render()
        end
    end)
    entry:_render()
    return entry
end
function SettingsUI.button(w, parent, key, props, bag, callback, primary)
    local button = U.button(parent, props)
    U.corner(button, T.Radius.Button)
    local label = SettingsUI.text(
        w,
        button,
        key,
        { TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamMedium },
        primary and "ButtonText" or "SystemText"
    )
    local stroke = U.stroke(button, w.theme.SurfaceEdge)
    stroke.Transparency = primary and 1 or 0.55
    local owner = { state = { Hovered = false, Pressed = false } }
    function owner:_render()
        local state = self.state
        local disabled = button:GetAttribute("NeronPromotionDisabled") == true
        w.motion:To(stroke, T.Motion.Micro, {
            Color = w.theme.SurfaceEdge,
            Transparency = primary and not disabled and 1 or (state.Hovered and not disabled and 0.2 or 0.55),
        })
        w.motion:To(button, T.Motion.Micro, {
            BackgroundTransparency = 0,
            BackgroundColor3 = disabled and w.theme.SurfaceSecondary
                or state.Pressed and (primary and w.theme.AccentPressed or w.theme.RowPressed)
                or (
                    primary and w.theme.Accent
                    or (state.Hovered and w.theme.SurfaceSelected or w.theme.SurfaceSecondary)
                ),
        })
        label.TextColor3 = primary and not disabled and w.theme.ButtonText or w.theme.SystemText
    end
    w.systemRenders = w.systemRenders or {}
    w.systemRenders[button] = owner
    bag:Add(function()
        w.systemRenders[button] = nil
        w.pressed[owner] = nil
    end)
    U.connect(bag, button.MouseEnter, function()
        if SettingsUI.interactive(w, button) then
            owner.state.Hovered = true
            owner:_render()
        end
    end)
    U.connect(bag, button.MouseLeave, function()
        owner.state.Hovered, owner.state.Pressed = false, false
        w.pressed[owner] = nil
        owner:_render()
    end)
    U.connect(bag, button.InputBegan, function(event)
        if U.primary(event) and SettingsUI.interactive(w, button) then
            owner.state.Pressed = true
            w.pressed[owner] = event
            owner:_render()
        end
    end)
    U.connect(bag, button.InputEnded, function(event)
        if U.primary(event) then
            owner.state.Pressed = false
            owner:_render()
        end
    end)
    U.connect(bag, button.Activated, function()
        if not SettingsUI.interactive(w, button) then
            return
        end
        owner.state.Pressed = false
        w.pressed[owner] = nil
        owner:_render()
        local ok, err = xpcall(callback, debug.traceback)
        if not ok then
            U.warn(key, err)
            w:Notify("Failed", nil, "Danger")
        end
    end)
    U.bind(w, button, "BackgroundColor3", primary and "Accent" or "SurfaceSecondary")
    owner:_render()
    return button
end
function Window:Notify(key, detail, status)
    if self.destroyed or self.systemNotifications == false then
        return self
    end
    if self.toastBag then
        self.toastBag:Destroy()
    end
    key = tostring(key or "")
    status = self.theme[status or "Accent"] and (status or "Accent") or "Accent"
    local bag = Maid.new(self.motion)
    self.toastBag = bag
    local group = U.new("CanvasGroup", {
        Name = "Feedback",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -16),
        Size = UDim2.new(0, math.min(320, self.root.Size.X.Offset - 36), 0, 54),
        BackgroundTransparency = 0,
        BackgroundColor3 = self.theme.PopoverBackground,
        GroupTransparency = 1,
        ZIndex = T.Z.Toast,
    }, self.root)
    bag:Add(group)
    self.toastGroup = group
    U.corner(group, T.Radius.Popover)
    U.bind(self, group, "BackgroundColor3", "PopoverBackground")
    local line = U.frame(
        group,
        { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(0, 2, 1, -16), ZIndex = group.ZIndex + 1 },
        self,
        status or "Accent"
    )
    U.corner(line, 1)
    local label = SettingsUI.text(
        self,
        group,
        key,
        { Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 0, 19) },
        "TextPrimary"
    )
    if detail then
        U.label(
            group,
            tostring(detail),
            T.Type.PageSubtitle,
            self.theme.SystemText,
            { Position = UDim2.fromOffset(14, 28), Size = UDim2.new(1, -28, 0, 16) }
        )
    else
        label.Size = UDim2.new(1, -28, 1, -16)
    end
    self.motion:To(group, T.Motion.Normal, { GroupTransparency = 0 })
    bag:After(2.6, function()
        self.motion:To(group, T.Motion.Fast, { GroupTransparency = 1 })
        bag:After(T.Motion.Fast, function()
            bag:Destroy()
            if self.toastBag == bag then
                self.toastBag, self.toastGroup = nil, nil
            end
        end)
    end)
    return self
end
function SettingsUI.result(w, ok, err, success)
    if ok then
        local report = type(err) == "table" and err or nil
        local detail = report
                and ((w.persistence.activeProfile or "") .. " · " .. string.format(
                    Locale.text(w, "RestoreSummary"),
                    report.applied,
                    report.ignored,
                    report.failed
                ))
            or nil
        w:Notify(
            report and report.ignored > 0 and "LoadedWithWarnings" or success,
            detail,
            report and report.ignored > 0 and "Warning" or "Success"
        )
    else
        local key = type(err) == "string" and Locale.dictionaries.English[err] and err or "Failed"
        w:Notify(key, key == "Failed" and tostring(err or "") or nil, "Danger")
    end
    return ok
end
function SettingsUI.dismissConfirmation(w)
    if w.confirmation then
        w.confirmation.bag:Destroy()
        w.confirmation = nil
    end
end
function SettingsUI.confirm(w, title, message, detail, callback)
    SettingsUI.dismissConfirmation(w)
    w.overlay:Close(true)
    w.input:Cancel()
    U.focusRelease(w)
    local bag = Maid.new(w.motion)
    local shade = U.button(w.root, {
        Name = "ConfirmationShade",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 0.38,
        BackgroundColor3 = w.theme.Overlay,
        ZIndex = T.Z.Confirmation,
    })
    bag:Add(shade)
    local panel = U.new("CanvasGroup", {
        Name = "Confirmation",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(math.min(360, w.root.Size.X.Offset - 32), 178),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        GroupTransparency = 1,
        ZIndex = shade.ZIndex + 1,
    }, shade)
    U.corner(panel, T.Radius.Popover)
    U.bind(w, panel, "BackgroundColor3", "PopoverBackground")
    local stroke = U.stroke(panel, w.theme.SurfaceEdge)
    stroke.Transparency = 0.3
    SettingsUI.text(
        w,
        panel,
        title,
        { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 24), Font = Enum.Font.GothamBold },
        "TextPrimary"
    )
    SettingsUI.text(w, panel, message, {
        Position = UDim2.fromOffset(16, 44),
        Size = UDim2.new(1, -32, 0, 44),
        TextWrapped = true,
        TextTruncate = Enum.TextTruncate.None,
    })
    U.label(
        panel,
        detail or "",
        T.Type.Description,
        w.theme.TextSecondary,
        { Position = UDim2.fromOffset(16, 91), Size = UDim2.new(1, -32, 0, 18) }
    )
    SettingsUI.button(
        w,
        panel,
        "Cancel",
        { Position = UDim2.new(0, 16, 1, -48), Size = UDim2.new(0.5, -24, 0, 32), ZIndex = panel.ZIndex + 2 },
        bag,
        function()
            SettingsUI.dismissConfirmation(w)
        end
    )
    SettingsUI.button(
        w,
        panel,
        "Confirm",
        { Position = UDim2.new(0.5, 8, 1, -48), Size = UDim2.new(0.5, -24, 0, 32), ZIndex = panel.ZIndex + 2 },
        bag,
        function()
            SettingsUI.dismissConfirmation(w)
            callback()
        end,
        true
    )
    U.connect(bag, shade.Activated, function()
        SettingsUI.dismissConfirmation(w)
    end)
    w.confirmation = { bag = bag, panel = panel }
    w.motion:To(panel, T.Motion.Normal, { GroupTransparency = 0 })
end
function SettingsUI.dismissTransfer(w)
    if w.transfer then
        if w.transfer.box:IsFocused() then
            w.transfer.box:ReleaseFocus()
        end
        w.transfer.bag:Destroy()
        w.transfer = nil
    end
end
function SettingsUI.transfer(w, kind, json, import)
    SettingsUI.dismissTransfer(w)
    w.overlay:Close(true)
    w.input:Cancel()
    U.focusRelease(w)
    local bag = Maid.new(w.motion)
    local shade = U.button(w.root, {
        Name = "TransferShade",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 0.35,
        BackgroundColor3 = w.theme.Overlay,
        ZIndex = T.Z.Confirmation,
    })
    bag:Add(shade)
    local panel = U.new("CanvasGroup", {
        Name = "JSONTransfer",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, -48, 1, -80),
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.PopoverBackground,
        GroupTransparency = 1,
        ZIndex = shade.ZIndex + 1,
    }, shade)
    U.corner(panel, T.Radius.Popover)
    U.bind(w, panel, "BackgroundColor3", "PopoverBackground")
    SettingsUI.text(
        w,
        panel,
        kind == "theme" and "ThemeJSON" or "ProfileJSON",
        { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -64, 0, 24), Font = Enum.Font.GothamBold },
        "TextPrimary"
    )
    local host = U.frame(
        panel,
        { Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 1, -112), ZIndex = panel.ZIndex + 1 },
        w,
        "InputBackground"
    )
    U.corner(host, T.Radius.Input)
    local scroll = Scroll.make(w, host, bag, 0, true)
    scroll.frame.Size = UDim2.new(1, -12, 1, 0)
    U.new("UIPadding", {
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
    }, scroll.frame)
    local box = U.new("TextBox", {
        Size = UDim2.new(1, -16, 0, 200),
        Text = json or "",
        ClearTextOnFocus = false,
        MultiLine = true,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Code,
        TextSize = T.Type.Description,
        TextColor3 = w.theme.SystemText,
        ZIndex = scroll.frame.ZIndex + 1,
    }, scroll.frame)
    local function resize()
        if #box.Text > 1024 * 1024 then
            box.Text = box.Text:sub(1, 1024 * 1024)
        end
        local width = math.max(80, box.AbsoluteSize.X / w.scale)
        local size = S.Text:GetTextSize(box.Text, T.Type.Description, Enum.Font.Code, Vector2.new(width, 200000))
        local height = math.max(200, size.Y + 20)
        if box.Size.Y.Offset ~= height then
            box.Size = UDim2.new(1, -16, 0, height)
        end
        scroll:Update()
    end
    U.connect(bag, box:GetPropertyChangedSignal("Text"), resize)
    U.connect(bag, box:GetPropertyChangedSignal("AbsoluteSize"), resize)
    SettingsUI.button(
        w,
        panel,
        "Close",
        { Position = UDim2.new(0, 16, 1, -48), Size = UDim2.new(0.5, -24, 0, 32), ZIndex = panel.ZIndex + 2 },
        bag,
        function()
            SettingsUI.dismissTransfer(w)
        end
    )
    SettingsUI.button(
        w,
        panel,
        import and "Import" or "Copy",
        { Position = UDim2.new(0.5, 8, 1, -48), Size = UDim2.new(0.5, -24, 0, 32), ZIndex = panel.ZIndex + 2 },
        bag,
        function()
            if import then
                local ok, err
                if kind == "theme" then
                    ok, err = w:ImportTheme(box.Text)
                else
                    ok, err = w:ImportProfile(w.profileName:Get(), box.Text)
                end
                if SettingsUI.result(w, ok, err, kind == "theme" and "ThemeImported" or "Imported") then
                    SettingsUI.dismissTransfer(w)
                    SettingsUI.refreshProfiles(w)
                end
            else
                local copy = Storage.resolve("setclipboard") or Storage.resolve("toclipboard")
                local ok = copy and pcall(copy, box.Text)
                w:Notify(ok and "Copied" or "ClipboardUnavailable")
                if not ok then
                    box:CaptureFocus()
                    box.SelectionStart = 1
                    box.CursorPosition = #box.Text + 1
                end
            end
        end,
        true
    )
    U.connect(bag, shade.Activated, function()
        SettingsUI.dismissTransfer(w)
    end)
    w.transfer = { bag = bag, panel = panel, box = box }
    resize()
    w.motion:To(panel, T.Motion.Normal, { GroupTransparency = 0 })
end
function SettingsUI.page(w, key)
    local bag = Maid.new(w.motion)
    local host = U.new("CanvasGroup", {
        Name = key,
        Size = UDim2.fromScale(1, 1),
        GroupTransparency = 0,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = w.settingsBody.ZIndex + 1,
    }, w.settingsBody)
    bag:Add(host)
    local page = setmetatable({
        name = key,
        window = w,
        controls = {},
        system = true,
        visible = true,
        disabled = false,
        tab = { visible = true, disabled = false },
        bag = bag,
        host = host,
    }, SubTab)
    page.tab.activeSub = page
    page.scroll = Scroll.make(w, host, bag, 8, true)
    page.scroll.frame.Size = UDim2.new(1, -16, 1, 0)
    w.settingsPages[key] = page
    return page
end
function SettingsUI.control(w, page, method, key, config, description)
    config = table.clone(config or {})
    config.Name = Locale.text(w, key)
    if description then
        config.Description = Locale.text(w, description)
    end
    local control = page[method](page, config)
    w.systemControls[control] = { name = key, description = description }
    return control
end
function SettingsUI.heading(w, page, key, body)
    local control = SettingsUI.control(w, page, "AddParagraph", key, {}, body)
    U.bind(w, control.label, "TextColor3", "TextPrimary")
    control.systemHeading = true
    control:_render()
    control.label.Font = Enum.Font.GothamBold
    control.label.TextSize = T.Type.PageTitle
    return control
end
function SettingsUI.context(w, row, name)
    local owner = { state = {}, page = w.settingsPages.Profiles, profileContext = true }
    function owner:_usable()
        return not w.destroyed
            and w.settingsOpen
            and w.settingsCategory == "Profiles"
            and not w.confirmation
            and not w.transfer
    end
    function owner:_render()
        local icon = row:FindFirstChildOfClass("Frame")
        if row.Parent and icon then
            w.motion:To(icon, T.Motion.Fast, { Rotation = self.state.Open and 180 or 0 })
        end
    end
    local keys = { "Load", "Save", "Rename", "Duplicate", "Delete", "Autoload" }
    local actions = {
        Load = function()
            local ok, err = w:LoadProfile(name, w.persistence.silentLoad)
            SettingsUI.result(w, ok, err, "Loaded")
        end,
        Save = function()
            local ok, err = w:SaveProfile(name)
            SettingsUI.result(w, ok, err, "Saved")
        end,
        Rename = function()
            local ok, err = w:RenameProfile(name, w.profileName:Get())
            SettingsUI.result(w, ok, err, "Renamed")
        end,
        Duplicate = function()
            local ok, err = w:DuplicateProfile(name, w.profileName:Get())
            SettingsUI.result(w, ok, err, "Duplicated")
        end,
        Delete = function()
            SettingsUI.confirm(w, "Delete", "DeleteQuestion", name, function()
                local ok, err = w:DeleteProfile(name)
                SettingsUI.result(w, ok, err, "Deleted")
                SettingsUI.refreshProfiles(w)
            end)
        end,
        Autoload = function()
            local ok, err = w:SetAutoload(name)
            SettingsUI.result(w, ok, err, "AutoloadEnabled")
        end,
    }
    w.overlay:Open(owner, row, 176, #keys * T.Geometry.Option + 8, function(group, bag)
        for i, key in ipairs(keys) do
            local button = U.button(group, {
                Position = UDim2.fromOffset(4, 4 + (i - 1) * T.Geometry.Option),
                Size = UDim2.new(1, -8, 0, T.Geometry.Option),
                ZIndex = group.ZIndex + 1,
            })
            U.corner(button, T.Radius.Row)
            SettingsUI.text(
                w,
                button,
                key,
                { Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0) },
                key == "Delete" and "Danger" or "SystemText"
            )
            U.connect(bag, button.MouseEnter, function()
                button.BackgroundTransparency = 0
                button.BackgroundColor3 = w.theme.SurfaceSelected
            end)
            U.connect(bag, button.MouseLeave, function()
                button.BackgroundTransparency = 1
            end)
            U.connect(bag, button.Activated, function()
                local active = w.overlay.active
                if not owner:_usable() or not owner.state.Open or not active or active.owner ~= owner then
                    return
                end
                w.overlay:Close(true)
                actions[key]()
                SettingsUI.refreshProfiles(w)
            end)
        end
    end)
end
function SettingsUI.updateProfileStates(w)
    local manager = w.persistence
    if not manager or not w.profileRows then
        return
    end
    local autoload = w:GetAutoload()
    for name, widgets in pairs(w.profileRows) do
        if widgets.row.Parent then
            local active, selected = manager.activeProfile == name, w.selectedProfile == name
            local operation = manager.operation
            local working = manager.busy and operation and operation.name == name
            local state = working and operation.key
                or (
                    manager.failedProfile == name and "RestoreFailure"
                    or (active and (manager.dirty and "Modified" or "Loaded") or (selected and "Selected" or nil))
                )
            widgets.state.Text = state and Locale.text(w, state) or ""
            widgets.state.TextColor3 = manager.failedProfile == name and w.theme.Danger
                or (active and w.theme.SystemText or w.theme.TextSecondary)
            widgets.autoload.Text = autoload.enabled and autoload.profile == name and Locale.text(w, "Autoload") or ""
            widgets.autoload.TextColor3 = w.theme.Accent
            widgets.name.Text = name .. (active and manager.dirty and " *" or "")
            widgets.name.TextColor3 = w.theme.TextPrimary
            U.bind(w, widgets.row, "BackgroundColor3", (active or selected) and "SurfaceSelected" or "RowBackground")
            widgets.edge.BackgroundColor3 = w.theme.Accent
            widgets.edge.Visible = selected or active
            if widgets._render then
                widgets:_render()
            end
        end
    end
end
function SettingsUI.refreshProfiles(w)
    if w.overlay.active and w.overlay.active.owner.profileContext then
        w.overlay:Close(true)
    end
    if not w.settingsPages or not w.settingsPages.Profiles or w.destroyed then
        return
    end
    if w.persistence.refreshCancel then
        w.bag:Remove(w.persistence.refreshCancel, true)
        w.persistence.refreshCancel = nil
    end
    if w.profileListBag then
        w.profileListBag:Destroy()
    end
    local bag = Maid.new(w.motion)
    w.profileListBag = bag
    w.profileRows = {}
    local page = w.settingsPages.Profiles
    local profiles, err = w:RefreshProfiles()
    w.persistence:Feedback()
    if w.pathLabel then
        w.pathLabel:Set(w.persistence.folder, true)
    end
    if not profiles or #profiles == 0 then
        local empty = U.frame(page.scroll.frame, {
            Name = "ProfileEmpty",
            Size = UDim2.new(1, 0, 0, 64),
            LayoutOrder = 5,
            ZIndex = page.scroll.frame.ZIndex + 1,
        }, w, "RowBackground")
        bag:Add(empty)
        U.corner(empty, T.Radius.Row)
        SettingsUI.text(
            w,
            empty,
            err and w.persistence:Status() or "NoProfiles",
            { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 1, 0) }
        )
    else
        local autoload = w:GetAutoload()
        for i, name in ipairs(profiles) do
            local row = U.button(page.scroll.frame, {
                Name = "Profile",
                Size = UDim2.new(1, 0, 0, 48),
                LayoutOrder = 5 + i,
                BackgroundTransparency = 0,
                ZIndex = page.scroll.frame.ZIndex + 1,
            })
            bag:Add(row)
            U.corner(row, T.Radius.Row)
            U.bind(
                w,
                row,
                "BackgroundColor3",
                w.persistence.activeProfile == name and "SurfaceSelected" or "RowBackground"
            )
            local glyph = Icons.make(row, "folder", 14, w.theme.TextSecondary, w)
            glyph.Position = UDim2.fromOffset(14, 17)
            local title = U.label(row, name, T.Type.Value, w.theme.TextPrimary, {
                Position = UDim2.fromOffset(38, 3),
                Size = UDim2.new(1, -92, 0, 21),
            })
            local state = U.label(row, "", 10, w.theme.TextSecondary, {
                Position = UDim2.fromOffset(38, 25),
                Size = UDim2.new(0.55, -40, 0, 16),
            })
            local badge = U.label(row, "", 10, w.theme.Accent, {
                Position = UDim2.new(0.55, 0, 0, 25),
                Size = UDim2.new(0.45, -50, 0, 16),
                TextXAlignment = Enum.TextXAlignment.Right,
            })
            local edge = U.frame(row, {
                Position = UDim2.fromOffset(0, 10),
                Size = UDim2.fromOffset(2, 28),
                BackgroundTransparency = 0,
                ZIndex = row.ZIndex + 1,
            }, w, "Accent")
            local widgets = { row = row, name = title, state = state, autoload = badge, edge = edge }
            -- Keep the public/internal status label separate from interaction state.
            SettingsUI.choice(w, widgets, bag, function()
                return w.persistence.activeProfile == name or w.selectedProfile == name
            end)
            w.profileRows[name] = widgets
            local menu = U.button(row, {
                Name = "ProfileActions",
                Position = UDim2.new(1, -44, 0, 2),
                Size = UDim2.fromOffset(40, 44),
                ZIndex = row.ZIndex + 2,
            })
            local icon = Icons.make(menu, "chevron", 8, w.theme.SystemText, w)
            icon.Position = UDim2.fromOffset(16, 18)
            U.connect(bag, row.Activated, function()
                if not SettingsUI.interactive(w, row) then
                    return
                end
                w.selectedProfile = name
                w.profileName:Set(name, true)
                SettingsUI.updateProfileStates(w)
            end)
            U.connect(bag, menu.Activated, function()
                if not SettingsUI.interactive(w, menu) then
                    return
                end
                w.selectedProfile = name
                w.profileName:Set(name, true)
                SettingsUI.updateProfileStates(w)
                SettingsUI.context(w, menu, name)
            end)
        end
    end
    SettingsUI.updateProfileStates(w)
    page.scroll:Update()
end
function SettingsUI.profiles(w, page)
    SettingsUI.heading(w, page, "Profiles", "ProfileBody")
    w.persistenceLabel = SettingsUI.control(w, page, "AddLabel", w.persistence:Status())
    w.pathLabel = page:AddLabel(w.persistence.folder)
    w.profileName = SettingsUI.control(w, page, "AddTextbox", "ProfileName", { Default = "Default", MaxLength = 80 })
    SettingsUI.control(w, page, "AddButton", "Create", {
        Primary = true,
        Callback = function()
            local ok, err = w:CreateProfile(w.profileName:Get())
            SettingsUI.result(w, ok, err, "Saved")
            SettingsUI.refreshProfiles(w)
        end,
    })
    local toolbar = U.frame(page.scroll.frame, {
        Name = "ProfileToolbar",
        Size = UDim2.new(1, 0, 0, 176),
        LayoutOrder = 10000,
        ZIndex = page.scroll.frame.ZIndex + 1,
    }, w)
    page.bag:Add(toolbar)
    local actions = {
        {
            key = "Save",
            run = function()
                local ok, err = w:SaveProfile(w.profileName:Get())
                SettingsUI.result(w, ok, err, "Saved")
                SettingsUI.refreshProfiles(w)
            end,
        },
        {
            key = "Load",
            run = function()
                local ok, err = w:LoadProfile(w.profileName:Get(), w.persistence.silentLoad)
                SettingsUI.result(w, ok, err, "Loaded")
                SettingsUI.refreshProfiles(w)
            end,
        },
        {
            key = "Refresh",
            run = function()
                SettingsUI.refreshProfiles(w)
            end,
        },
        {
            key = "Autoload",
            run = function()
                local ok, err = w:SetAutoload(w.profileName:Get())
                SettingsUI.result(w, ok, err, "AutoloadEnabled")
                SettingsUI.refreshProfiles(w)
            end,
        },
        {
            key = "Import",
            run = function()
                SettingsUI.transfer(w, "profile", "", true)
            end,
        },
        {
            key = "Export",
            run = function()
                local json, err = w:ExportProfile(w.profileName:Get())
                if json then
                    SettingsUI.transfer(w, "profile", json, false)
                else
                    SettingsUI.result(w, false, err, "Ready")
                end
            end,
        },
        {
            key = "Disable",
            run = function()
                local ok, err = w:DisableAutoload()
                SettingsUI.result(w, ok, err, "AutoloadDisabled")
                SettingsUI.refreshProfiles(w)
            end,
        },
        {
            key = "Themes",
            run = function()
                w:SetSettingsCategory("Themes")
            end,
        },
    }
    local buttons = {}
    for i, action in ipairs(actions) do
        buttons[i] = SettingsUI.button(
            w,
            toolbar,
            action.key,
            { Name = action.key, ZIndex = toolbar.ZIndex + 1 },
            page.bag,
            action.run
        )
    end
    w.profileToolbarLayout = function()
        local width = toolbar.AbsoluteSize.X / w.scale
        local columns = width >= 540 and 4 or 2
        local rows = math.ceil(#buttons / columns)
        local height = rows * T.Geometry.SettingsHit + (rows - 1) * 8
        if toolbar.Size.Y.Offset ~= height then
            toolbar.Size = UDim2.new(1, 0, 0, height)
        end
        for i, button in ipairs(buttons) do
            local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
            button.Size = UDim2.new(1 / columns, -6, 0, T.Geometry.SettingsHit)
            button.Position = UDim2.new(col / columns, col > 0 and 2 or 0, 0, row * (T.Geometry.SettingsHit + 8))
        end
        page.scroll:Update()
    end
    U.connect(page.bag, toolbar:GetPropertyChangedSignal("AbsoluteSize"), w.profileToolbarLayout)
    local function compactInfo(control)
        function control:layoutVisual()
            self.row.Size = UDim2.new(1, 0, 0, 28)
            self.label.Position = UDim2.fromOffset(16, 4)
            self.label.Size = UDim2.new(1, -32, 0, 20)
            self.separator.Visible = false
        end
        control:_layout()
    end
    compactInfo(w.persistenceLabel)
    compactInfo(w.pathLabel)
    w.profileToolbarLayout()
    SettingsUI.refreshProfiles(w)
end
function SettingsUI.preview(w, page, name, order)
    local card = U.button(page.scroll.frame, {
        Name = name,
        Size = UDim2.new(1, 0, 0, 92),
        LayoutOrder = order,
        BackgroundTransparency = 0,
        ZIndex = page.scroll.frame.ZIndex + 1,
    })
    page.bag:Add(card)
    U.corner(card, T.Radius.Row)
    local colors = Presentation.colors(name)
    local preview = U.new("CanvasGroup", {
        Name = "ThemePreview",
        Position = UDim2.fromOffset(14, 14),
        Size = UDim2.fromOffset(110, 64),
        BackgroundTransparency = 0,
        BackgroundColor3 = colors.ContentBackground,
        GroupTransparency = 0,
        ZIndex = card.ZIndex + 1,
    }, card)
    U.corner(preview, T.Radius.Popover)
    U.frame(preview, {
        Size = UDim2.new(0, 28, 1, 0),
        BackgroundTransparency = 0,
        BackgroundColor3 = colors.SidebarBackground,
        ZIndex = preview.ZIndex,
    }, w)
    for i = 1, 3 do
        U.frame(preview, {
            Position = UDim2.fromOffset(34, 10 + (i - 1) * 16),
            Size = UDim2.fromOffset(68, 12),
            BackgroundTransparency = 0,
            BackgroundColor3 = colors.RowBackground,
            ZIndex = preview.ZIndex + 1,
        }, w)
    end
    U.frame(preview, {
        Position = UDim2.fromOffset(39, 14),
        Size = UDim2.fromOffset(22, 2),
        BackgroundTransparency = 0,
        BackgroundColor3 = colors.TextPrimary,
        ZIndex = preview.ZIndex + 2,
    }, w)
    local control = U.frame(preview, {
        Position = UDim2.fromOffset(87, 13),
        Size = UDim2.fromOffset(10, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = colors.Accent,
        ZIndex = preview.ZIndex + 2,
    }, w)
    U.corner(control, 2)
    local rail = U.frame(preview, {
        Position = UDim2.fromOffset(76, 30),
        Size = UDim2.fromOffset(20, 3),
        BackgroundTransparency = 0,
        BackgroundColor3 = colors.Accent,
        ZIndex = preview.ZIndex + 2,
    }, w)
    U.corner(rail, 1)
    -- Preview palettes belong to their represented theme, not the currently selected one.
    w.bindings[preview] = nil
    for _, obj in ipairs(preview:GetDescendants()) do
        w.bindings[obj] = nil
    end
    local label = U.label(
        card,
        name,
        T.Type.Tab,
        w.theme.TextPrimary,
        { Position = UDim2.fromOffset(140, 22), Size = UDim2.new(1, -180, 0, 22), Font = Enum.Font.GothamMedium }
    )
    local selected = Components.circle(card, 5, w.theme.Accent)
    selected.Position = UDim2.new(1, -18, 0.5, 0)
    w.themeCards[name] = SettingsUI.choice(
        w,
        { row = card, dot = selected, label = label, stroke = U.stroke(card, w.theme.SurfaceEdge) },
        page.bag,
        function()
            return name == w.themeName
        end
    )
    U.connect(page.bag, card.Activated, function()
        if not SettingsUI.interactive(w, card) then
            return
        end
        w:SetTheme(name)
        w:Notify("ThemeChanged")
    end)
end
function SettingsUI.themes(w, page)
    SettingsUI.heading(w, page, "Themes", "ThemeBody")
    for i, name in ipairs(Presentation.order) do
        SettingsUI.preview(w, page, name, i + 1)
    end
    page.controlSerial = 10
    w.accentPreference = SettingsUI.control(w, page, "AddColorPicker", "Accent", {
        Default = w.theme.Accent,
        Callback = function(color)
            w:SetAccent(color)
        end,
    })
    SettingsUI.control(w, page, "AddButton", "ResetAccent", {
        Inline = true,
        Callback = function()
            w:SetTheme(w.themeName)
        end,
    })
    SettingsUI.control(w, page, "AddButton", "Import", {
        Inline = true,
        Callback = function()
            SettingsUI.transfer(w, "theme", "", true)
        end,
    })
    SettingsUI.control(w, page, "AddButton", "Export", {
        Inline = true,
        Callback = function()
            local json, err = w:ExportTheme()
            if json then
                SettingsUI.transfer(w, "theme", json, false)
            else
                SettingsUI.result(w, false, err, "Ready")
            end
        end,
    })
end
function SettingsUI.flag(w, parent, language)
    local flag = U.new("CanvasGroup", {
        Name = "Flag",
        Position = UDim2.fromOffset(16, 20),
        Size = UDim2.fromOffset(28, 28),
        BackgroundTransparency = 0,
        GroupTransparency = 0,
        BackgroundColor3 = Color3.new(1, 1, 1),
        ZIndex = parent.ZIndex + 1,
    }, parent)
    U.corner(flag, 100)
    local function stripe(y, height, color)
        return U.frame(flag, {
            Position = UDim2.fromScale(0, y),
            Size = UDim2.fromScale(1, height),
            BackgroundTransparency = 0,
            BackgroundColor3 = color,
            ZIndex = flag.ZIndex + 1,
        }, w)
    end
    if language == "Russian" then
        stripe(0, 1 / 3, Color3.fromRGB(243, 244, 246))
        stripe(1 / 3, 1 / 3, Color3.fromRGB(48, 83, 174))
        stripe(2 / 3, 1 / 3, Color3.fromRGB(194, 54, 61))
    elseif language == "Spanish" then
        stripe(0, 1 / 4, Color3.fromRGB(175, 42, 52))
        stripe(1 / 4, 1 / 2, Color3.fromRGB(231, 181, 64))
        stripe(3 / 4, 1 / 4, Color3.fromRGB(175, 42, 52))
    elseif language == "Portuguese" then
        stripe(0, 1, Color3.fromRGB(45, 133, 80))
        U.frame(flag, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(17, 17),
            Rotation = 45,
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.fromRGB(229, 194, 58),
            ZIndex = flag.ZIndex + 2,
        }, w)
        local globe = Components.circle(flag, 11, Color3.fromRGB(51, 71, 132))
        globe.Position = UDim2.fromScale(0.5, 0.5)
        globe.ZIndex = flag.ZIndex + 3
        Icons.line(globe, 0.13, 0.42, 0.87, 0.60, Color3.fromRGB(226, 229, 221), 1)
    elseif language == "French" or language == "Italian" then
        local colors = language == "French"
                and { Color3.fromRGB(36, 70, 145), Color3.fromRGB(247, 246, 240), Color3.fromRGB(199, 54, 65) }
            or { Color3.fromRGB(44, 133, 82), Color3.fromRGB(247, 246, 240), Color3.fromRGB(194, 49, 57) }
        for i, color in ipairs(colors) do
            U.frame(flag, {
                Position = UDim2.fromScale((i - 1) / 3, 0),
                Size = UDim2.fromScale(1 / 3, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = color,
                ZIndex = flag.ZIndex + 1,
            }, w)
        end
    elseif language == "German" then
        stripe(0, 1 / 3, Color3.fromRGB(29, 29, 33))
        stripe(1 / 3, 1 / 3, Color3.fromRGB(183, 42, 54))
        stripe(2 / 3, 1 / 3, Color3.fromRGB(231, 181, 59))
    elseif language == "Indonesian" then
        stripe(0, 0.5, Color3.fromRGB(192, 43, 55))
        stripe(0.5, 0.5, Color3.fromRGB(247, 246, 240))
    elseif language == "Turkish" then
        local red, white = Color3.fromRGB(192, 42, 54), Color3.fromRGB(248, 246, 240)
        stripe(0, 1, red)
        local moon = Components.circle(flag, 17, white)
        moon.Position = UDim2.fromOffset(12, 14)
        moon.ZIndex = flag.ZIndex + 2
        local cut = Components.circle(flag, 14, red)
        cut.Position = UDim2.fromOffset(15, 12)
        cut.ZIndex = flag.ZIndex + 3
        local star = Icons.make(flag, "star", 8, white, w)
        star.Position = UDim2.fromOffset(18, 9)
    else
        for i = 0, 12 do
            stripe(i / 13, 1 / 13, i % 2 == 0 and Color3.fromRGB(177, 63, 74) or Color3.fromRGB(241, 235, 231))
        end
        U.frame(flag, {
            Size = UDim2.fromScale(0.48, 0.54),
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.fromRGB(54, 71, 127),
            ZIndex = flag.ZIndex + 2,
        }, w)
        for x = 1, 3 do
            for y = 1, 3 do
                local dot = Components.circle(flag, 1, Color3.fromRGB(242, 241, 238))
                dot.Position = UDim2.fromOffset(x * 3, y * 3 + 2)
                dot.ZIndex = flag.ZIndex + 3
            end
        end
    end
    w.bindings[flag] = nil
    for _, object in ipairs(flag:GetDescendants()) do
        w.bindings[object] = nil
    end
end
function SettingsUI.languages(w, page)
    SettingsUI.heading(w, page, "Language", "LanguageBody")
    local names = {
        English = "English",
        Spanish = "Español",
        Russian = "Русский",
        Portuguese = "Português",
        French = "Français",
        German = "Deutsch",
        Italian = "Italiano",
        Turkish = "Türkçe",
        Indonesian = "Bahasa Indonesia",
    }
    local regions = {
        English = "US",
        Spanish = "ES",
        Russian = "RU",
        Portuguese = "BR",
        French = "FR",
        German = "DE",
        Italian = "IT",
        Turkish = "TR",
        Indonesian = "ID",
    }
    for i, language in ipairs(Locale.order) do
        local card = U.button(page.scroll.frame, {
            Name = language,
            Size = UDim2.new(1, 0, 0, 68),
            LayoutOrder = i + 1,
            BackgroundTransparency = 0,
            ZIndex = page.scroll.frame.ZIndex + 1,
        })
        page.bag:Add(card)
        U.corner(card, T.Radius.Row)
        SettingsUI.flag(w, card, language)
        local label = U.label(
            card,
            names[language],
            T.Type.Tab,
            w.theme.TextPrimary,
            { Position = UDim2.fromOffset(58, 12), Size = UDim2.new(1, -90, 0, 24), Font = Enum.Font.GothamMedium }
        )
        U.label(
            card,
            regions[language],
            T.Type.PageSubtitle,
            w.theme.TextSecondary,
            { Position = UDim2.fromOffset(58, 36), Size = UDim2.new(1, -90, 0, 18) }
        )
        local dot = Components.circle(card, 5, w.theme.Accent)
        dot.Position = UDim2.new(1, -18, 0.5, 0)
        w.languageCards[language] = SettingsUI.choice(
            w,
            { row = card, dot = dot, label = label, stroke = U.stroke(card, w.theme.SurfaceEdge) },
            page.bag,
            function()
                return language == w.language
            end
        )
        U.connect(page.bag, card.Activated, function()
            if SettingsUI.interactive(w, card) then
                w:SetLanguage(language)
            end
        end)
    end
end
function SettingsUI.general(w, page)
    SettingsUI.heading(w, page, "General", "GeneralBody")
    SettingsUI.control(w, page, "AddSection", "Interface")
    w.tooltipPreference = SettingsUI.control(w, page, "AddToggle", "Tooltips", {
        Default = w.tooltipsEnabled,
        Callback = function(value)
            w:SetTooltipsEnabled(value)
        end,
    })
    w.resizePreference = SettingsUI.control(w, page, "AddToggle", "Resizable", {
        Default = w.resizeEnabled,
        Callback = function(value)
            w:SetResizable(value)
        end,
    })
    w.rememberSizePreference = SettingsUI.control(w, page, "AddToggle", "RememberSize", {
        Default = w.rememberSize,
        Callback = function(value)
            w:SetRememberSize(value)
        end,
    })
    w.rememberPositionPreference = SettingsUI.control(w, page, "AddToggle", "RememberPosition", {
        Default = w.rememberPosition,
        Callback = function(value)
            w:SetRememberPosition(value)
        end,
    })
    SettingsUI.control(w, page, "AddSection", "Behavior")
    SettingsUI.control(w, page, "AddToggle", "SilentLoad", {
        Default = w.persistence.silentLoad,
        Callback = function(value)
            w.persistence.silentLoad = value
        end,
    }, "SilentBody")
    w.searchPreference = SettingsUI.control(w, page, "AddToggle", "SearchEnabled", {
        Default = w.searchEnabled,
        Callback = function(value)
            w:SetSearchEnabled(value)
        end,
    })
    SettingsUI.control(w, page, "AddToggle", "Notifications", {
        Default = w.systemNotifications ~= false,
        Callback = function(value)
            w.systemNotifications = value
        end,
    })
    Premium.build(w, page)
end
function SettingsUI.refreshStyle(w)
    for _, entries in ipairs({ w.settingsNav or {}, w.themeCards or {}, w.languageCards or {} }) do
        for _, entry in pairs(entries) do
            entry:_render()
        end
    end
    if w.settingsContext then
        Locale.bind(w, w.settingsContext, "Text", w.settingsCategory or "Profiles")
    end
    if w.settingsFooter then
        w.settingsFooter:_render()
    elseif w.settingsIcon then
        Icons.color(w.settingsIcon, w.settingsOpen and w.theme.Accent or w.theme.TextSecondary)
    end
    SettingsUI.updateProfileStates(w)
end
function SettingsUI.refreshLanguage(w)
    Premium.refresh(w)
    for control, keys in pairs(w.systemControls or {}) do
        if not control.destroyed then
            control:SetName(Locale.text(w, keys.name))
            if keys.description then
                control:SetDescription(Locale.text(w, keys.description))
            end
        else
            w.systemControls[control] = nil
        end
    end
    SettingsUI.layout(w)
    SettingsUI.refreshStyle(w)
    if w.settingsPages then
        SettingsUI.refreshProfiles(w)
    end
end
function SettingsUI.transientLayout(w)
    if w.confirmation then
        w.confirmation.panel.Size = UDim2.fromOffset(math.min(360, w.root.Size.X.Offset - 32), 178)
    end
    if w.toastGroup then
        w.toastGroup.Size = UDim2.fromOffset(math.min(320, w.root.Size.X.Offset - 36), 54)
    end
end
function SettingsUI.layout(w)
    if not w.settingsPanel then
        return
    end
    local compact = w.compact or w.root.Size.X.Offset < 640
    local x, y = compact and 8 or 18, compact and 12 or 28
    local rest = UDim2.fromOffset(x, y)
    if not U.equal(w.settingsRestPosition, rest) then
        w.settingsRestPosition = rest
        w.motion:To(w.settingsPanel, w.settingsPanel.Visible and T.Motion.Fast or 0, {
            Position = UDim2.fromOffset(x, y + (w.settingsOpen and 0 or T.Geometry.SettingsReveal)),
        })
    end
    w.settingsPanel.Size = UDim2.new(1, -(compact and 16 or 36), 1, -(compact and 24 or 56))
    w.settingsNavHost.Position = UDim2.fromOffset(12, T.Geometry.SettingsHeader + 8)
    w.settingsNavHost.Size = compact and UDim2.new(1, -24, 0, 48) or UDim2.new(0, T.Geometry.SettingsNav, 1, -88)
    w.settingsNavLayout.FillDirection = compact and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
    w.settingsNavHost.ScrollingDirection = compact and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
    w.settingsNavHost.AutomaticCanvasSize = compact and Enum.AutomaticSize.X or Enum.AutomaticSize.Y
    for key, entry in pairs(w.settingsNav) do
        entry.row.Size = UDim2.fromOffset(
            compact and math.max(104, U.width(Locale.text(w, key), T.Type.Value) + 56) or T.Geometry.SettingsNav,
            T.Geometry.SettingsHit
        )
        entry.indicator.Size = compact and UDim2.new(1, -20, 0, 1) or UDim2.new(0, 2, 1, -20)
        entry.indicator.Position = compact and UDim2.new(0, 10, 1, -1) or UDim2.fromOffset(0, 10)
    end
    w.settingsDivider.Visible = not compact
    w.settingsDivider.Position = UDim2.fromOffset(T.Geometry.SettingsNav + 24, T.Geometry.SettingsHeader + 12)
    w.settingsDivider.Size = UDim2.new(0, 1, 1, -96)
    w.settingsBody.Position = UDim2.fromOffset(
        compact and 12 or T.Geometry.SettingsNav + 36,
        compact and 132 or T.Geometry.SettingsHeader + 8
    )
    w.settingsBody.Size = UDim2.new(1, -(compact and 24 or T.Geometry.SettingsNav + 52), 1, -(compact and 148 or 88))
    local panelWidth = w.root.Size.X.Offset - (compact and 16 or 36)
    local panelHeight = w.root.Size.Y.Offset - (compact and 24 or 56)
    local reserve = Premium.layoutDock(
        w,
        w.settingsBody.Position.X.Offset,
        w.settingsBody.Position.Y.Offset,
        panelWidth - (compact and 24 or T.Geometry.SettingsNav + 52),
        panelHeight - (compact and 148 or 88)
    )
    w.settingsBody.Size =
        UDim2.new(1, -(compact and 24 or T.Geometry.SettingsNav + 52), 1, -(compact and 148 or 88) - reserve)
    Premium.refresh(w)
    if w.profileToolbarLayout then
        w.profileToolbarLayout()
    end
    for _, page in pairs(w.settingsPages) do
        for _, control in ipairs(page.controls) do
            control:_layout()
        end
        page.scroll:Update()
    end
end
function Window:SetSettingsCategory(key)
    if not self.settingsPages or not self.settingsPages[key] then
        return false
    end
    self.overlay:Close(true)
    self.input:Cancel()
    U.focusRelease(self)
    SettingsUI.dismissConfirmation(self)
    SettingsUI.dismissTransfer(self)
    self.settingsCategory = key
    for object, owner in pairs(self.systemRenders or {}) do
        for name, page in pairs(self.settingsPages) do
            if name ~= key and object:IsDescendantOf(page.host) then
                local state = owner.choiceState or owner.state
                if state then
                    state.Hovered, state.Pressed = false, false
                    self.pressed[owner.pressOwner or owner] = nil
                    owner:_render()
                end
                break
            end
        end
    end
    for name, page in pairs(self.settingsPages) do
        if name == key then
            local entering = not page.host.Visible
            page.host.Visible = true
            if entering then
                self.motion:To(
                    page.host,
                    0,
                    { GroupTransparency = 0.35, Position = UDim2.fromOffset(T.Geometry.SettingsReveal, 0) }
                )
            end
            self.motion:To(page.host, T.Motion.Normal, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) })
        else
            self.motion:Cancel(page.host)
            page.host.Visible = false
        end
    end
    if key == "Profiles" then
        SettingsUI.refreshProfiles(self)
    end
    SettingsUI.layout(self)
    SettingsUI.refreshStyle(self)
    return true
end
function SettingsUI.build(w)
    w.settingsPages, w.settingsNav, w.themeCards, w.languageCards = {}, {}, {}, {}
    w.systemControls = setmetatable({}, { __mode = "k" })
    local panel = U.new("CanvasGroup", {
        Name = "SettingsOverlay",
        Visible = false,
        GroupTransparency = 1,
        BackgroundTransparency = 0,
        BackgroundColor3 = w.theme.WindowBackground,
        ClipsDescendants = true,
        ZIndex = T.Z.Settings,
    }, w.root)
    w.settingsPanel = panel
    U.corner(panel, T.Radius.Window)
    U.bind(w, panel, "BackgroundColor3", "WindowBackground")
    local stroke = U.stroke(panel, w.theme.SurfaceEdge, 1)
    stroke.Transparency = 0.25
    U.bind(w, stroke, "Color", "SurfaceEdge")
    local glyph = Icons.make(panel, "settings", 16, w.theme.Accent, w)
    glyph.Position = UDim2.fromOffset(16, 18)
    SettingsUI.text(w, panel, "Settings", {
        Position = UDim2.fromOffset(40, 10),
        Size = UDim2.new(1, -152, 0, 22),
        Font = Enum.Font.GothamBold,
        TextSize = T.Type.PageTitle,
    }, "TextPrimary")
    w.settingsContext = SettingsUI.text(
        w,
        panel,
        "Profiles",
        { Position = UDim2.fromOffset(40, 34), Size = UDim2.new(1, -152, 0, 16), TextSize = T.Type.PageSubtitle },
        "TextSecondary"
    )
    SettingsUI.button(
        w,
        panel,
        "Close",
        {
            Position = UDim2.new(1, -100, 0, 10),
            Size = UDim2.fromOffset(88, T.Geometry.SettingsHit),
            ZIndex = panel.ZIndex + 3,
        },
        w.bag,
        function()
            w:CloseSettings()
        end
    )
    U.frame(panel, {
        Position = UDim2.fromOffset(0, T.Geometry.SettingsHeader),
        Size = UDim2.new(1, 0, 0, 1),
        ZIndex = panel.ZIndex + 1,
    }, w, "Separator")
    w.settingsNavHost = U.new(
        "ScrollingFrame",
        { Name = "SettingsCategories", ScrollBarThickness = 0, CanvasSize = UDim2.new(), ZIndex = panel.ZIndex + 1 },
        panel
    )
    w.settingsNavLayout =
        U.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, w.settingsNavHost)
    local icons = { Profiles = "folder", Themes = "sun", Language = "flag", General = "settings", Membership = "key" }
    for i, key in ipairs({ "Profiles", "Themes", "Language", "General", "Membership" }) do
        local row = U.button(
            w.settingsNavHost,
            { Name = key, LayoutOrder = i, BackgroundTransparency = 0, ZIndex = panel.ZIndex + 2 }
        )
        U.corner(row, T.Radius.Row)
        local label = SettingsUI.text(
            w,
            row,
            key,
            { Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -46, 1, 0), Font = Enum.Font.GothamMedium }
        )
        local indicator = U.frame(row, { ZIndex = row.ZIndex + 2 }, w, "Accent")
        local icon = Icons.make(row, icons[key], 14, w.theme.SystemText, w)
        icon.Position = UDim2.fromOffset(14, 15)
        w.settingsNav[key] = SettingsUI.choice(
            w,
            { row = row, label = label, icon = icon, indicator = indicator },
            w.bag,
            function()
                return w.settingsCategory == key
            end
        )
        U.connect(w.bag, row.Activated, function()
            if SettingsUI.interactive(w, row) then
                w:SetSettingsCategory(key)
            end
        end)
    end
    w.settingsDivider = U.frame(panel, { ZIndex = panel.ZIndex + 1 }, w, "Separator")
    w.settingsBody = U.frame(
        panel,
        { Name = "SettingsBody", ClipsDescendants = true, ZIndex = panel.ZIndex + 1 },
        w,
        "ContentBackground"
    )
    SettingsUI.profiles(w, SettingsUI.page(w, "Profiles"))
    SettingsUI.themes(w, SettingsUI.page(w, "Themes"))
    SettingsUI.languages(w, SettingsUI.page(w, "Language"))
    SettingsUI.general(w, SettingsUI.page(w, "General"))
    Premium.buildMembership(w, SettingsUI.page(w, "Membership"))
    Premium.buildDock(w)
    SettingsUI.layout(w)
end
function SettingsUI.footerLayout(w)
    w.content.Size =
        UDim2.new(1, -(w.compact and 0 or T.Geometry.Sidebar), 1, -(w.compact and w.settingsEnabled and 48 or 0))
end
function SettingsUI.init(w, config)
    w.settingsEnabled = config.Settings ~= false
    local button = U.button(w.root, {
        Name = "Settings",
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 12, 1, -4),
        Size = UDim2.fromOffset(44, 44),
        Visible = w.settingsEnabled,
        ZIndex = 14,
    })
    U.corner(button, T.Radius.Row)
    w.settingsButton = button
    Tooltip.bind(w, w, button, w.bag, function()
        return w:Translate("Settings")
    end, function()
        return w.settingsEnabled
    end)
    w.settingsIcon = Icons.make(button, "settings", 16, w.theme.TextSecondary, w)
    w.settingsIcon.Position = UDim2.fromOffset(14, 14)
    w.settingsFooter = SettingsUI.choice(
        w,
        {
            row = button,
            icon = w.settingsIcon,
            transparent = true,
            idleIcon = "TextSecondary",
            usable = function()
                return not w.destroyed and w.visible and w.settingsEnabled
            end,
        },
        w.bag,
        function()
            return w.settingsOpen == true
        end
    )
    U.connect(w.bag, button.Activated, function()
        if w.settingsOpen then
            w:CloseSettings()
        else
            w:OpenSettings()
        end
    end)
    SettingsUI.footerLayout(w)
end
function SettingsUI.transition(w, open, immediate)
    if w.settingsCancel then
        w.bag:Remove(w.settingsCancel, true)
        w.settingsCancel = nil
    end
    w.settingsGeneration = (w.settingsGeneration or 0) + 1
    local generation = w.settingsGeneration
    local duration = immediate and 0 or (open and T.Motion.Structural or T.Motion.Fast)
    local rest = w.settingsRestPosition
    local goals = {
        GroupTransparency = open and 0 or 1,
        Position = UDim2.fromOffset(rest.X.Offset, rest.Y.Offset + (open and 0 or T.Geometry.SettingsReveal)),
    }
    w.settingsPhase = open and "Opening" or "Closing"
    if open then
        w.settingsPanel.Visible = true
    end
    w.motion:To(w.settingsPanel, duration, goals)
    local function settle()
        if w.destroyed or generation ~= w.settingsGeneration then
            return
        end
        w.settingsCancel = nil
        w.settingsPhase = open and "Open" or "Closed"
        -- Motion owns the final values; resize/localization may have replaced Position's lease.
        w.motion:To(w.settingsPanel, 0, { GroupTransparency = open and 0 or 1 })
        w.settingsPanel.Visible = open
    end
    if immediate then
        settle()
    else
        w.settingsCancel = w.bag:After(duration, settle)
    end
end
function Window:OpenSettings(category)
    if self.destroyed or not self.visible or not self.settingsEnabled then
        return self
    end
    self.overlay:Close(true)
    self.input:Cancel()
    self:CloseSearch(true)
    U.focusRelease(self)
    if self.settingsCancel then
        self.bag:Remove(self.settingsCancel, true)
        self.settingsCancel = nil
    end
    if not self.settingsPanel then
        SettingsUI.build(self)
    end
    self.settingsOpen = true
    self:SetSidebarVisible(false)
    SettingsUI.layout(self)
    self:_dimState(true, 0.38)
    SettingsUI.transition(self, true)
    self:SetSettingsCategory(category or self.settingsCategory or "Profiles")
    return self
end
function Window:CloseSettings(immediate)
    if self.destroyed and not immediate then
        return self
    end
    self.settingsOpen = false
    self.overlay:Close(true)
    self.input:Cancel()
    U.focusRelease(self)
    SettingsUI.dismissConfirmation(self)
    SettingsUI.dismissTransfer(self)
    if self.settingsCancel then
        self.bag:Remove(self.settingsCancel, true)
        self.settingsCancel = nil
    end
    if self.settingsPanel then
        SettingsUI.transition(self, false, immediate)
    end
    for _, owner in pairs(self.systemRenders or {}) do
        local state = owner.choiceState or owner.state
        if state then
            state.Hovered, state.Pressed = false, false
        end
    end
    self:_dimState(false, 1, immediate)
    SettingsUI.refreshStyle(self)
    return self
end
function Window:SetSettingsEnabled(enabled)
    self.settingsEnabled = enabled == true
    self.settingsButton.Visible = self.settingsEnabled
    SettingsUI.footerLayout(self)
    if not self.settingsEnabled then
        self:CloseSettings(true)
    end
    return self
end

-- Optional showcase: uses only the public API, never executes automatically.
function Library:Demo(config)
    config = config or {}
    if config.Name == nil then
        config.Name = "NERON"
    end
    local w = self:CreateWindow(config)
    local basic = w:AddTab({
        Name = "Basic Settings",
        Category = "GENERAL",
        Icon = "discord",
        Description = "Here are the main configuration parameters for the application or system.",
    })
    local general = basic:AddSubTab({ Name = "General", Icon = "discord" })
    local additional = basic:AddSubTab({ Name = "Additional", Icon = "settings" })
    local misc = basic:AddSubTab({ Name = "Misc", Icon = "misc" })
    general:AddToggle({ Name = "Enable autostart on system boot", Default = false, Flag = "Autostart" })
    general:AddToggle({ Name = "Show popup notifications", Default = true, Flag = "Notifications" })
    general:AddDropdown({
        Name = "Interface Language",
        Values = { "English", "Russian", "Deutsch" },
        Default = "English",
    })
    general:AddDropdown({ Name = "Theme", Values = { "Dark", "Light", "System" }, Default = "Dark" })
    general:AddTextbox({ Name = "Username", Default = "Admin", MaxLength = 64 })
    general:AddSlider({ Name = "Maximum concurrent downloads", Min = 1, Max = 20, Default = 5 })
    general:AddSlider({
        Name = "Log detail level",
        Description = "Controls how much information is written to the log file. Higher values mean more details.",
        Min = 0,
        Max = 1,
        Step = 0.1,
        Default = 0.7,
    })
    general:AddRangeSlider({ Name = "Allowed port range", Min = 0, Max = 65535, Default = { 1024, 65535 } })
    general:AddMultiDropdown({
        Name = "Preferred server regions",
        Description = "Select regions for potentially faster connection speeds.",
        Values = {
            "America (North)",
            "America (South)",
            "Europe (Frankfurt)",
            "Europe (London)",
            "Asia (Tokyo)",
            "Asia (Singapore)",
        },
        Default = { "Europe (Frankfurt)" },
    })
    general:AddColorPicker({ Name = "Active element color", Default = Color3.fromRGB(70, 177, 245), Alpha = 1 })
    local custom = general:AddToggle({
        Name = "Use custom background color",
        Description = "Overrides the theme's default background color when checked.",
    })
    custom:AddColorPicker({ Name = "Custom background color", Default = Color3.new(1, 1, 1) })
    general:AddButton({ Name = "Reset all settings to default" })
    general:AddRangeSlider({
        Name = "Response timeout range",
        Min = 0.1,
        Max = 5,
        Step = 0.1,
        Default = { 0.5, 2 },
        Suffix = "s",
    })
    additional:AddToggle({
        Name = "Enable update checks",
        Description = "Check for updates when the application starts.",
        Default = true,
    })
    additional:AddParagraph({
        Name = "Updates",
        Description = "Additional settings use their own page and scroll position.",
    })
    misc:AddSection({ Name = "INFORMATION" })
    misc:AddNotice({ Name = "Local UI only", Description = "The showcase does not alter gameplay." })
    misc:AddSeparator()
    misc:AddLabel("Neron UI " .. self.Version)
    local accessibility = w:AddTab({
        Name = "Accessibility",
        Category = "GENERAL",
        Icon = "flag",
        Description = "Input and presentation preferences.",
    })
    accessibility:AddSubTab({ Name = "General" }):AddToggle({ Name = "Enable keyboard navigation", Default = true })
    local display = w:AddTab({
        Name = "Display Settings",
        Category = "VISUALIZATION",
        Icon = "chart",
        Description = "Parameters affecting the visual representation of data and the interface.",
    })
    local view = display:AddSubTab({ Name = "General", Icon = "discord" })
    display
        :AddSubTab({ Name = "Additional", Icon = "settings" })
        :AddToggle({ Name = "Enable secondary display", Default = false })
    display:AddSubTab({ Name = "Misc", Icon = "misc" }):AddParagraph({
        Name = "Display information",
        Description = "Color and layout controls follow the same design tokens.",
    })
    view:AddToggle({
        Name = "Display grid on charts",
        Description = "Automatically starts the application when your computer boots up.",
        Default = true,
    })
    view:AddToggle({
        Name = "Use font anti-aliasing",
        Description = "Makes text appear smoother on screen; may slightly impact performance.",
    })
    view:AddDropdown({ Name = "Default chart type", Values = { "Line", "Bar", "Pie", "Scatter" } })
    view:AddSlider({ Name = "Chart line thickness", Min = 1, Max = 10, Default = 2, Suffix = "%" })
    view:AddSlider({
        Name = "Inactive element opacity",
        Description = "Adjusts transparency of UI elements that are not currently active or hovered over.",
        Min = 0,
        Max = 100,
        Default = 50,
        Suffix = "%",
    })
    view:AddDropdown({ Name = "Interface color scheme", Values = { "Contrast", "Soft", "System" } })
    view:AddDropdown({
        Name = "Controls the visual effects when switching between views",
        Values = { "Disable", "Fast", "Smooth" },
    })
    view:AddColorPicker({ Name = "Chart background color", Default = Color3.new(1, 1, 1) })
    view:AddColorPicker({ Name = "Data highlight color", Default = Color3.fromRGB(240, 65, 50) })
    view:AddRangeSlider({ Name = "Font size range", Min = 10, Max = 24, Default = { 10, 16 }, Suffix = "px" })
    view:AddMultiDropdown({
        Name = "Table columns to display",
        Values = { "ID", "Name", "Status", "Date", "Type" },
        Default = { "ID", "Name", "Status" },
    })
    view:AddTextbox({ Name = "Watermark text", Default = "Neron Corp." })
    view:AddButton({ Name = "Apply visual settings" })
    view:AddRangeSlider({
        Name = "Contrast range",
        Description = "Adjusts the difference between light and dark areas for better visibility.",
        Min = 0.1,
        Max = 2,
        Step = 0.1,
        Default = { 0.8, 1.2 },
    })
    local profile = w:AddTab({ Name = "Profile Management", Category = "VISUALIZATION", Icon = "profile" })
    profile:AddSubTab({ Name = "General" }):AddTextbox({ Name = "Profile name", Default = "Default" })
    local advanced = w:AddTab({
        Name = "Advanced Parameters",
        Category = "MISCELLANEOUS",
        Icon = "settings",
        Description = "Various settings not included in the main categories.",
    })
    local params = advanced:AddSubTab({ Name = "General", Icon = "discord" })
    params:AddDropdown({ Name = "Interface scale", Values = { "0.75x", "1x", "1.5x", "2x" }, Default = "1x" })
    params:AddToggle({
        Name = "Enable debug mode",
        Description = "Provides more detailed error messages and logging for troubleshooting.",
    })
    params:AddToggle({
        Name = "Send anonymous usage statistics",
        Description = "Help improve the application by sending non-personal data about how features are used.",
    })
    params:AddTextbox({ Name = "Temporary files path", Default = "/tmp/neron_cache" })
    params:AddSlider({ Name = "Autosave interval", Min = 1, Max = 60, Default = 15, Suffix = "min" })
    local backup = w:AddTab({ Name = "Data Sync & Backup", Category = "MISCELLANEOUS", Icon = "folder" })
    backup:AddSubTab({ Name = "General" }):AddButton({ Name = "Back up settings", Inline = true })
    basic:Select()
    general:Select()
    return w
end
return Library
