--!nonstrict
-- Per-kind controllers share a dynamic dispatch table; consumer option records are typed.
-- AddDropdown accepts scalars or {Value=...,Name=...,Icon=...,Disabled=...} entries.
-- SetValues(list, false) clears prior selection. Multi-select honours Minimum / Maximum.
-- Use AddDetail(function(card) ... end) on an Expandable card. AddSection inserts a divider.
-- AddKeybind:OnTriggered(fn) reports activation; OnChanged reports key or mode edits.
-- Preset: tap to recall, right click or long press to remove. The pipette opens hex entry.
-- Client mounting defaults to PlayerGui with ResetOnSpawn off; Parent accepts a custom host.
-- Neon / Astra • standalone client ModuleScript. Nothing mounts until CreateWindow.
-- Window → AddTab → AddSubTab → AddCard → Add* (including AddInlineGroup).
-- SetValue(value, true) suppresses signals. OnChanged returns a Disconnect handle.
-- Colors use {Color=Color3, Alpha=opacity}, ranges {lo,hi}, binds {Key=EnumItem,Mode=string}.
-- ExportConfig() returns portable data; pass true for JSON. ImportConfig(data,{Silent=true}).
-- A second window in the same host retires the previous one. Destroyed methods return false.
export type WindowSpec = {
    Title: string?,
    Parent: Instance?,
    Size: (UDim2 | Vector2)?,
    Position: (UDim2 | Vector2)?,
    Scale: number?,
    Theme: { [string]: any }?,
    Accent: Color3?,
    Touch: boolean?,
    Draggable: boolean?,
    Resizable: boolean?,
    Development: boolean?,
    AnimationSpeed: number?,
    FooterLinks: { any }?,
    Version: string?,
}
export type Field<T> = {
    Name: string?,
    Description: string?,
    Flag: string?,
    Default: T?,
    Callback: ((T) -> ())?,
    Aliases: { string }?,
    Tooltip: string?,
    Disabled: boolean?,
    Visible: boolean?,
}
export type SliderSpec = Field<number> & {
    Min: number?,
    Max: number?,
    Increment: number?,
    Decimals: number?,
    Prefix: string?,
    Suffix: string?,
}
export type CardSpec = Field<boolean> & {
    Expandable: boolean?,
    Expanded: boolean?,
    Category: string?,
    Icon: string?,
    Toggle: boolean?,
    FullWidth: boolean?,
    State: string?,
}
export type ChoiceSpec = Field<any> & { Values: { any }, Searchable: boolean?, Placeholder: string? }

local UI = {}
local input = game:GetService("UserInputService")
local animator = game:GetService("TweenService")
local measure = game:GetService("TextService")
local json = game:GetService("HttpService")
local V, xy, rgb = Vector2.new, UDim2.fromOffset, Color3.fromRGB
local full = UDim2.fromScale(1, 1)
local white, black = rgb(255, 255, 255), rgb(0, 0, 0)
local regular, medium = Font.fromName("BuilderSans"), Font.fromName("BuilderSans", Enum.FontWeight.Medium)
local X = Enum.TextXAlignment
local default = {
    Background = rgb(15, 15, 17),
    BackgroundTranslucent = rgb(73, 83, 94),
    Sidebar = rgb(23, 17, 17),
    Content = rgb(33, 36, 40),
    Card = rgb(13, 13, 15),
    CardHover = rgb(37, 37, 42),
    CardExpanded = rgb(14, 14, 16),
    Popup = rgb(21, 20, 23),
    Stroke = rgb(62, 57, 66),
    Divider = rgb(89, 87, 94),
    Track = rgb(24, 23, 27),
    TextPrimary = rgb(237, 234, 239),
    TextSecondary = rgb(182, 178, 185),
    TextMuted = rgb(157, 153, 163),
    TextDisabled = rgb(114, 111, 121),
    Accent = rgb(180, 127, 204),
    AccentBright = rgb(191, 102, 218),
    AccentMuted = rgb(133, 79, 162),
    AccentStripe = rgb(157, 81, 190),
    Warning = rgb(248, 119, 112),
    WarningMuted = rgb(158, 68, 63),
    Success = rgb(103, 210, 173),
    Error = rgb(246, 76, 98),
    Radius = { Shell = 12, Tile = 6, Field = 4, Popup = 10 },
    Spacing = { Gutter = 9, Inset = 15, Rail = 210 },
    Typography = { Heading = 21, Title = 13, Body = 12, Tag = 10, Control = 13 },
    Animation = { Tap = 0.11, Hover = 0.13, Page = 0.18, Expand = 0.23, Float = 0.15, Slide = 0.21 },
}
local function copy(v)
    if typeof(v) ~= "table" then
        return v
    end
    local t = {}
    for k, x in v do
        t[k] = copy(x)
    end
    return t
end
local function same(a, b)
    if a == b then
        return true
    end
    if typeof(a) ~= "table" or typeof(b) ~= "table" then
        return false
    end
    for k, v in a do
        if not same(v, b[k]) then
            return false
        end
    end
    for k in b do
        if a[k] == nil then
            return false
        end
    end
    return true
end
local function num(x)
    return type(x) == "number" and x == x and math.abs(x) < math.huge
end
local function str(x)
    return if type(x) == "string" then x else ""
end
local function arr(x)
    if typeof(x) ~= "table" then
        return false
    end
    local i = 0
    for k in x do
        if not num(k) or k % 1 ~= 0 or k < 1 or k > #x then
            return false
        end
        i += 1
    end
    return i == #x
end
local function opts(x)
    return if typeof(x) == "table" then x else { Name = str(x) }
end
local function call(f, ...)
    if type(f) ~= "function" then
        return
    end
    local ok, r = pcall(f, ...)
    if not ok then
        warn("Neon callback:", r)
    else
        return r
    end
end
local function remove(list, x)
    local i = table.find(list, x)
    if i then
        table.remove(list, i)
    end
end
local function bounds(s, n, width)
    return measure:GetTextSize(s, n, Enum.Font.BuilderSans, V(math.max(1, width or 4096), 20000))
end
local function create(class, p, props)
    local g = Instance.new(class)
    if g:IsA("GuiObject") then
        g.BackgroundTransparency = 1
        g.BorderSizePixel = 0
        g.Size = full
    end
    for k, v in props or {} do
        g[k] = v
    end
    g.Parent = p
    return g
end
local function rect(g, x, y, w, h)
    g.Position = xy(x, y)
    g.Size = xy(math.max(0, w), math.max(0, h))
    return g
end
local function round(g, r)
    if r then
        create("UICorner", g, { CornerRadius = UDim.new(0, r) })
    end
    return g
end
local function edge(g, c, a, n)
    return create(
        "UIStroke",
        g,
        { Color = c, Transparency = a or 0, Thickness = n or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
    )
end
local function box(p, name, c, r, a, z)
    return round(
        create("Frame", p, {
            Name = name,
            BackgroundColor3 = c,
            BackgroundTransparency = if c then a or 0 else 1,
            ZIndex = z or 1,
        }),
        r
    )
end
local function hit(p, id, z)
    return create("TextButton", p, { Name = id, Text = "", AutoButtonColor = false, Active = true, ZIndex = z or 3 })
end
local function text(p, s, n, c, align, strong)
    return create("TextLabel", p, {
        Name = "Caption",
        Text = s,
        TextSize = n,
        FontFace = if strong then medium else regular,
        TextColor3 = c,
        TextXAlignment = align or X.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutoLocalize = false,
        ZIndex = 2,
    })
end
local function field(p, n, t, placeholder)
    return create("TextBox", p, {
        Text = "",
        PlaceholderText = placeholder or "",
        TextSize = n,
        TextColor3 = t.TextPrimary,
        PlaceholderColor3 = t.TextMuted,
        FontFace = regular,
        TextXAlignment = X.Left,
        ClearTextOnFocus = false,
        ClipsDescendants = true,
        AutoLocalize = false,
        ZIndex = 3,
    })
end
local function scroll(p, horiz)
    return create("ScrollingFrame", p, {
        Active = true,
        CanvasSize = xy(0, 0),
        ClipsDescendants = true,
        ScrollBarThickness = if horiz then 0 else 3,
        ScrollingDirection = if horiz then Enum.ScrollingDirection.X else Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.Never,
        ScrollBarImageTransparency = 0.28,
    })
end
local function fade(g, angle, values)
    local keys = {}
    for i, v in values do
        keys[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), v)
    end
    return create("UIGradient", g, { Rotation = angle, Transparency = NumberSequence.new(keys) })
end
local function segment(p, x, y, u, v, d, c, a)
    local f = box(p, "Ink", c, nil, a)
    f.AnchorPoint = V(0.5, 0.5)
    f.Rotation = math.deg(math.atan2(v - y, u - x))
    return rect(f, (x + u) / 2, (y + v) / 2, math.sqrt((u - x) ^ 2 + (v - y) ^ 2), d)
end
-- Strokes live on a twelve-unit grid. Circles use a negative radius for solid dots.
local art = {
    keyboard = {
        { 1, 2, 11, 2, 11, 10, 1, 10, 1, 2 },
        { 1, 4, 11, 4 },
        { 1, 6, 11, 6 },
        { 3.5, 2, 3.5, 6 },
        { 6, 2, 6, 6 },
        { 8.5, 2, 8.5, 6 },
        { 3, 8, 9, 8 },
    },
    target = {
        { 6, 6, 3.2 },
        { 6, 6, 4.2 },
        { 6, 6, -1.3 },
        { 6, 0, 6, 3 },
        { 6, 9, 6, 12 },
        { 0, 6, 3, 6 },
        {
            9,
            6,
            12,
            6,
        },
    },
    bolt = { { 7, 0, 1, 7, 5, 7, 4, 12, 11, 5, 7, 5, 7, 0 }, { 6, 3, 4, 6, 8, 6, 6, 9 } },
    eye = { { 6, 6, 3.4 }, { 0.4, 6, 3, 3, 6, 2, 9, 3, 11.6, 6, 9, 9, 6, 10, 3, 9, 0.4, 6 }, { 6, 6, -2.1 } },
    run = {
        { 7, 2, -1.6 },
        { 1, 6, 4, 4, 7, 4, 9, 7, 11, 7 },
        { 7, 4, 5, 7, 8, 9, 8, 12 },
        { 5, 7, 3, 10, 0, 10 },
    },
    folder = {
        { 1, 2, 5, 2 },
        { 1, 3, 5, 3, 6, 4, 11, 4, 11, 10, 1, 10, 1, 3 },
        { 1, 5, 11, 5 },
        { 1, 7, 11, 7 },
        {
            1,
            9,
            11,
            9,
        },
    },
    gear = {
        { 6, 6, 3.0 },
        { 6, 6, 4 },
        { 6, 1.8, -1.75 },
        { 6, 10.2, -1.75 },
        { 2.3, 4, -1.75 },
        { 9.7, 8, -1.75 },
        { 2.3, 8, -1.75 },
        { 9.7, 4, -1.75 },
    },
    warning = {
        { 6, 1, 11.5, 11, 0.5, 11, 6, 1 },
        { 6, 2, 3, 9, 9, 9, 6, 2 },
        { 6, 3, 6, 9 },
        { 4, 7, 8, 7 },
        {
            4,
            6,
            8,
            6,
        },
    },
    trend = { { 0, 9, 4, 5, 7, 8, 11, 3 }, { 7, 3, 11, 3, 11, 7 } },
    filter = { { 1, 2, 11, 2, 7, 6, 7, 11, 5, 10, 5, 6, 1, 2 }, { 3, 4, 9, 4 } },
    clock = { { 6, 6, 4.8 }, { 6, 3, 6, 6, 8, 8 } },
    mouse = { { 3, 8, 3, 4, 5, 2, 7, 2, 9, 4, 9, 8, 7, 10, 5, 10, 3, 8 }, { 6, 3, 6, 6 }, { 6, 8, -2.5 } },
    search = { { 5, 5, 3.5 }, { 8, 8, 11, 11 } },
    bell = { { 1, 9, 3, 7, 3, 4, 5, 2, 7, 2, 9, 4, 9, 7, 11, 9, 1, 9 }, { 6, 5, -2.7 }, { 6, 11, -1 } },
    info = { { 6, 6, 5 }, { 4, 4, 5, 3, 7, 3, 8, 5, 6, 7 }, { 6, 9, -0.65 } },
    menu = { { 1, 3, 11, 3 }, { 1, 6, 11, 6 }, { 1, 9, 11, 9 } },
    check = { { 1, 6, 4, 9, 11, 2 } },
    down = { { 1, 4, 6, 8, 11, 4 } },
    plus = { { 6, 1, 6, 11 }, { 1, 6, 11, 6 } },
    close = { { 2, 2, 10, 10 }, { 2, 10, 10, 2 } },
    support = { { 1, 9, 1, 5, 3, 2, 6, 1, 9, 2, 11, 5, 11, 9 }, { 2, 8, -1.5 }, { 10, 8, -1.5 } },
    youtube = { { 1, 2, 11, 2, 11, 10, 1, 10, 1, 2 }, { 5, 4, 8, 6, 5, 8, 5, 4 } },
    discord = {
        { 1, 9, 2, 4, 4, 2, 8, 2, 10, 4, 11, 9, 8, 10, 7, 9, 5, 9, 4, 10, 1, 9 },
        { 4, 6, -1 },
        {
            8,
            6,
            -1,
        },
    },
    tiktok = { { 4, 8, 2, 8, 2, 10, 4, 11, 6, 10, 6, 1, 8, 4, 11, 4 } },
    ruler = { { 1, 11, 1, 1, 11, 1, 11, 4, 4, 4, 4, 11, 1, 11 }, { 6, 1, 6, 3 }, { 1, 7, 3, 7 } },
    drop = { { 2, 10, 3, 7, 9, 1, 11, 3, 5, 9, 2, 10 }, { 5, 3, 9, 7 } },
}
local function glyph(p, size, z)
    local root = box(p, "Glyph", nil, nil, nil, z or 2)
    root.Size = xy(size, size)
    root.AnchorPoint = V(0.5, 0.5)
    local prev, tint, parts = nil, nil, {}
    return function(id, c, x, y)
        if x then
            root.Position = xy(x, y)
        end
        if prev ~= id then
            root:ClearAllChildren()
            table.clear(parts)
            prev = id
            tint = nil
            if str(id):match("^rbx") or tonumber(id) then
                parts[create("ImageLabel", root, { Image = if tonumber(id) then "rbxassetid://" .. id else id })] =
                    "ImageColor3"
            else
                local k = size / 12
                for _, pts in art[str(id):lower()] or art.target do
                    if #pts == 3 then
                        local r = math.abs(pts[3]) * k
                        local d = rect(
                            box(root, "Dot", c, size, if pts[3] > 0 then 1 else 0),
                            pts[1] * k - r,
                            pts[2] * k - r,
                            r * 2,
                            r * 2
                        )
                        if pts[3] > 0 then
                            parts[edge(d, c, 0, math.max(1, k * 1.4))] = "Color"
                        else
                            parts[d] = "BackgroundColor3"
                        end
                    else
                        for i = 1, #pts - 2, 2 do
                            parts[segment(
                                root,
                                pts[i] * k,
                                pts[i + 1] * k,
                                pts[i + 2] * k,
                                pts[i + 3] * k,
                                math.max(1.1, k * 1.45),
                                c
                            )] =
                                "BackgroundColor3"
                        end
                    end
                end
            end
        end
        if tint ~= c then
            for g, k in parts do
                g[k] = c
            end
            tint = c
        end
    end,
        root
end

-- Scoped resources and motion: one interpolator per visual, no frame subscription.
local function scope()
    return { visible = true, links = {}, jobs = {}, motion = {}, children = {}, signals = {} }
end
local function listen(o, event, fn)
    local conn = event:Connect(function(...)
        if not o.dead then
            fn(...)
        end
    end)
    table.insert(o.links, conn)
    return conn
end
local function later(o, id, time, fn)
    if o.jobs[id] then
        task.cancel(o.jobs[id])
        o.jobs[id] = nil
    end
    if fn then
        local function run()
            o.jobs[id] = nil
            if not o.dead then
                fn()
            end
        end
        o.jobs[id] = if time then task.delay(time, run) else task.defer(run)
    end
end
local function stop(o, g)
    local pair = o.motion[g]
    if pair then
        o.motion[g] = nil
        pair[2]:Disconnect()
        pair[1]:Cancel()
        pair[1]:Destroy()
    end
end
local function glide(o, g, token, props, done)
    stop(o, g)
    local w = o.win
    if not token or w.speed == 0 then
        for k, v in props do
            g[k] = v
        end
        if done then
            done()
        end
        return
    end
    local info = TweenInfo.new(
        w.t.Animation[token] / w.speed,
        if token == "Expand"
            then Enum.EasingStyle.Quart
            elseif token == "Hover" then Enum.EasingStyle.Sine
            else Enum.EasingStyle.Quad,
        Enum.EasingDirection.Out
    )
    local tween = animator:Create(g, info, props)
    local conn = tween.Completed:Connect(function(state)
        if not o.dead and o.motion[g] and o.motion[g][1] == tween then
            stop(o, g)
            if done and state == Enum.PlaybackState.Completed then
                done()
            end
        end
    end)
    o.motion[g] = { tween, conn }
    tween:Play()
end
local function dispose(o)
    if o.dead then
        return
    end
    o.dead = true
    for _, c in o.links do
        c:Disconnect()
    end
    for _, co in o.jobs do
        task.cancel(co)
    end
    for g in o.motion do
        stop(o, g)
    end
    if o.gui then
        o.gui:Destroy()
    end
end
local function emit(n, event, ...)
    for key, fn in table.clone(n.signals[event] or {}) do
        if not n.dead and not n.removing and n.signals[event][key] then
            call(fn, ...)
        end
    end
end
local function subscribe(n, event, fn)
    if type(fn) ~= "function" then
        return false
    end
    local list = n.signals[event] or {}
    n.signals[event] = list
    local c = { Connected = true }
    list[c] = fn
    function c:Disconnect()
        list[self] = nil
        self.Connected = false
    end
    return c
end
local function reject(n, msg)
    if n.dev then
        warn("Neon: " .. msg)
    end
    return false, msg
end
local function valid(n)
    while n do
        if n.dead or n.removing or n.disabled or not n.visible then
            return false
        end
        n = n.parent
    end
    return true
end
local function ink(n, bright)
    local t = n.win.t
    local state = n.card and n.card.state
    return t[state] and typeof(t[state]) == "Color3" and t[state] or (if bright then t.AccentBright else t.Accent)
end
local function walk(n, f)
    f(n)
    for _, child in n.children do
        walk(child, f)
    end
end
local function refresh(n, animate)
    if n.paint and not n.dead then
        n.paint(animate)
    end
end
local function invalidate(n)
    local w = n.win
    if w.dead or w.removing then
        return
    end
    if n.card then
        n.card.dirty = true
    end
    if not w.jobs.layout then
        later(w, "layout", nil, function()
            w.layout()
        end)
    end
end
local function inside(p, g)
    local a, b = g.AbsolutePosition, g.AbsoluteSize
    return p.X >= a.X and p.Y >= a.Y and p.X < a.X + b.X and p.Y < a.Y + b.Y
end
local function point(i)
    return V(i.Position.X, i.Position.Y)
end
local function pointer(i)
    local t = i.UserInputType
    return t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch
end
local function finish(w, cancel, p)
    local d = w.drag
    if not d then
        return
    end
    w.drag = nil
    if d.scroll and d.started then
        d.scroll.ScrollingEnabled = d.was
    end
    if not cancel and not d.started and d.tap then
        d.started = true
        if d.onStart then
            d.onStart()
        end
        if not d.n.dead then
            d.move(p or d.start)
        end
    end
    if not d.n.dead and d.endFn and d.started then
        d.endFn(cancel)
    end
end
local function take(n, g, begin, axis)
    local w = n.win
    listen(n, g.InputBegan, function(i)
        if
            not pointer(i)
            or w.drag
            or w.dialog
            or not valid(w)
            or w.capture
            or not valid(n)
            or (w.popup and not g:IsDescendantOf(w.popup.gui))
        then
            return
        end
        local p = point(i)
        local touch = i.UserInputType == Enum.UserInputType.Touch
        local d = {
            n = n,
            start = p,
            input = i,
            touch = touch,
            axis = axis,
            tap = axis == "x",
            scroll = n.page and n.page.canvas,
        }
        w.drag = d
        d.move, d.endFn, d.onStart = begin(p)
        if not d.move then
            w.drag = nil
            return
        end
        if not touch or axis == "all" then
            d.started = true
            if d.scroll then
                d.was = d.scroll.ScrollingEnabled
                d.scroll.ScrollingEnabled = false
            end
            if d.onStart then
                d.onStart()
            end
            if w.drag == d then
                d.move(p)
            end
        end
    end)
end
local function action(n, b, fn)
    local w = n.win
    listen(n, b.Activated, function(i)
        if
            not valid(n)
            or not valid(w)
            or w.drag
            or (i and w.suppress == i)
            or (w.dialog and not b:IsDescendantOf(w.dialog.gui))
            or (w.drawerOpen and not b:IsDescendantOf(w.drawer))
        then
            return
        end
        if w.capture and not (w.popup and b:IsDescendantOf(w.popup.gui)) and b ~= w.capture.anchor then
            return
        end
        if w.popup and not b:IsDescendantOf(w.popup.gui) and w.popup.anchor ~= b then
            return
        end
        fn()
    end)
end
local function close(w, owner)
    local p = w.popup
    if not p or (owner and owner ~= p.owner) then
        return
    end
    w.popup = nil
    if w.capture == p.owner then
        w.capture = nil
    end
    if w.drag and w.drag.n == p then
        finish(w, true)
    end
    dispose(p)
    refresh(p.owner)
end
local function place(p, instant)
    local w = p.win
    local a = p.anchor
    local pos = a.AbsolutePosition - w.viewport.AbsolutePosition
    local width, height = p.width, p.height
    local x =
        math.clamp(pos.X + (if p.owner.kind == "ColorPicker" then 26 else 0), 6, math.max(6, w.view.X - width - 6))
    local y = pos.Y + a.AbsoluteSize.Y + (if p.owner.kind == "ColorPicker" then -3 else 3)
    if y + height > w.view.Y - 5 and pos.Y - height - 4 >= 5 then
        y = pos.Y - height - 4
    end
    y = math.clamp(y, 5, math.max(5, w.view.Y - height - 5))
    if not instant then
        p.gui.Position = xy(x, y + 5)
    end
    glide(p, p.gui, not instant and "Float", { Position = xy(x, y) })
end
local function portal(n, anchor, width, height)
    local w, t = n.win, n.win.t
    if w.jobs.layout then
        w.layout()
    end
    if
        not valid(n)
        or w.dialog
        or w.drag
        or w.drawerOpen
        or (n.page and w.active ~= n.page)
        or (n.card and not n.card.open)
    then
        return
    end
    close(w)
    local p = scope()
    p.owner = n
    p.win = w
    p.anchor = anchor
    w.popup = p
    listen(p, anchor.Destroying, function()
        if w.popup == p then
            close(w)
        end
    end)
    p.width = math.min(width, w.view.X - 12)
    p.height = math.min(height, w.view.Y - 10)
    p.gui = rect(box(w.viewport, "Floating", t.Popup, t.Radius.Popup, 0.025, 40), 0, 0, p.width, p.height)
    p.gui.Active = true
    edge(p.gui, t.Stroke, 0.46)
    local shadow = box(p.gui, "Depth", black, t.Radius.Popup + 2, 0.84, 0)
    shadow.Position = xy(-3, 3)
    shadow.Size = UDim2.new(1, 6, 1, 3)
    place(p)
    listen(p, anchor:GetPropertyChangedSignal("AbsolutePosition"), function()
        place(p, true)
    end)
    refresh(n)
    return p
end
local function hint(n, g)
    local w = n.win
    local function hide()
        later(n, "tip", nil)
        if w.tipOwner == n then
            w.tooltipPanel:Destroy()
            w.tooltipPanel = nil
            w.tipOwner = nil
        end
    end
    local function show(touch, i)
        if n.tip == "" then
            return
        end
        later(n, "tip", 0.52, function()
            if not valid(n) or w.drag or w.popup or w.dialog or (n.page and w.active ~= n.page) then
                return
            end
            if w.tipOwner then
                w.tipOwner.hideTip()
            end
            if touch then
                w.suppress = i
            end
            local t = w.t
            local width = math.min(w.view.X - 12, 244, bounds(n.tip, 12).X + 18)
            local height = math.min(w.view.Y - 10, bounds(n.tip, 12, width - 18).Y + 14)
            local pos = g.AbsolutePosition - w.viewport.AbsolutePosition
            w.tipOwner = n
            w.tooltipPanel = rect(
                box(w.viewport, "Hint", t.Popup, 6, 0, 65),
                math.clamp(pos.X, 5, w.view.X - width - 5),
                math.clamp(pos.Y - height - 6, 5, w.view.Y - height - 5),
                width,
                height
            )
            rect(text(w.tooltipPanel, n.tip, 12, t.TextPrimary), 9, 4, width - 18, height - 8).TextWrapped = true
        end)
    end
    listen(n, g.MouseEnter, function()
        if not w.touch then
            show(false)
        end
    end)
    listen(n, g.MouseLeave, hide)
    listen(n, g.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.Touch then
            show(true, i)
        end
    end)
    listen(n, g.InputEnded, hide)
    n.hideTip = hide
end

-- Shared controller protocol. Methods are looked up by kind, not generated per instance.
local Base, Window, Tab, Page, Card, Group, Value, Number, Choices, Picker, Bind, Entry, Button, Copy =
    {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local factories = {}
local function deadCall()
    return false, "controller destroyed"
end
local function isDead(self)
    return self.dead == true
end
local meta = {
    __index = function(n, k)
        if k == "IsDestroyed" then
            return isDead
        end
        if k == "Destroy" then
            return if rawget(n, "dead") then deadCall else Base.Destroy
        end
        if rawget(n, "dead") then
            return if type(k) == "string" and k:match("^[A-Z]") then deadCall else nil
        end
        return n.proto[k]
            or (rawget(n, "valueControl") and Value[k])
            or (rawget(n, "container") and factories[k])
            or Base[k]
    end,
}
local function make(parent, kind, proto, c, g)
    local n = scope()
    n.proto = proto
    n.kind = kind
    n.gui = g
    n.parent = parent
    n.win = parent and parent.win or n
    n.visible = c.Visible ~= false
    n.disabled = c.Disabled == true
    n.dev = parent and parent.dev or c.Development == true
    n.name = str(c.Name or c.Title or c.Text)
    n.desc = str(c.Description)
    n.tip = str(c.Tooltip)
    n.icon = str(c.Icon)
    n.alias = str(c.Aliases)
    if arr(c.Aliases) then
        for _, s in c.Aliases do
            n.alias ..= " " .. str(s)
        end
    end
    if parent then
        n.page = parent.page
        n.card = parent.card
        parent.serial = (parent.serial or 0) + 1
        n.serial = parent.serial
        n.order = if num(c.Order) then c.Order else n.serial
        table.insert(parent.children, n)
    else
        n.order = 0
    end
    setmetatable(n, meta)
    if parent then
        invalidate(n)
    end
    return n
end
local function owned(a, n)
    while a do
        if a == n then
            return true
        end
        a = a.parent
    end
    return false
end
local function release(n)
    local w = n.win
    local focus = input:GetFocusedTextBox()
    if n.gui and focus and (focus == n.gui or focus:IsDescendantOf(n.gui)) then
        focus:ReleaseFocus(false)
    end
    if w.dead or n.dead then
        return
    end
    if w.popup and owned(w.popup.owner, n) then
        close(w)
    end
    if w.capture and owned(w.capture, n) then
        w.capture:CancelCapture()
    end
    if w.tipOwner and owned(w.tipOwner, n) then
        w.tipOwner.hideTip()
    end
    if w.drag and owned(w.drag.n, n) then
        finish(w, true)
    end
end
function Base:Destroy()
    if self.removing then
        return false
    end
    self.removing = true
    local w = self.win
    release(self)
    if self.cleanup then
        self.cleanup()
    end
    for i = #self.children, 1, -1 do
        self.children[i]:Destroy()
    end
    if self.flag and w.flags[self.flag] == self then
        w.flags[self.flag] = nil
    end
    if self.parent then
        remove(self.parent.children, self)
        invalidate(self.parent)
    end
    for _, list in self.signals do
        for c in list do
            c.Connected = false
        end
        table.clear(list)
    end
    dispose(self)
    table.clear(self)
    self.dead = true
    return true
end
function Base:GetControls()
    return table.clone(self.children)
end
function Base:GetControl(name)
    for _, child in self.children do
        if child.name == name then
            return child
        end
    end
end
function Base:GetInstance()
    return self.gui
end
function Base:Clear()
    for i = #self.children, 1, -1 do
        self.children[i]:Destroy()
    end
    return true
end
for suffix, key in
    {
        Name = "name",
        Description = "desc",
        Tooltip = "tip",
        Icon = "icon",
        Text = "name",
        Title = "name",
        Order = "order",
        Visible = "visible",
        Disabled = "disabled",
        Category = "category",
        Badge = "badge",
        Alignment = "align",
        Color = "color",
        Style = "style",
        Loading = "loading",
        ReadOnly = "readOnly",
        Placeholder = "placeholder",
        Searchable = "searchable",
        Prefix = "prefix",
        Suffix = "suffix",
    }
do
    Base["Get" .. suffix] = function(n)
        return n[key]
    end
    Base["Set" .. suffix] = function(n, v)
        if key == "order" then
            if not num(v) then
                return false
            end
        elseif key == "align" then
            if type(v) == "string" then
                v = ({ Left = X.Left, Center = X.Center, Right = X.Right })[v]
            end
            if typeof(v) ~= "EnumItem" or v.EnumType ~= Enum.TextXAlignment then
                return false
            end
        elseif key == "color" then
            if typeof(v) ~= "Color3" then
                return false
            end
        elseif
            key == "visible"
            or key == "disabled"
            or key == "loading"
            or key == "readOnly"
            or key == "searchable"
        then
            if type(v) ~= "boolean" then
                return false
            end
            if (key == "visible" and not v) or (key == "disabled" and v) then
                release(n)
            end
        elseif type(v) ~= "string" then
            return false
        end
        if n.dead then
            return false
        end
        n[key] = v
        if key == "disabled" then
            walk(n, function(o)
                refresh(o)
            end)
        else
            refresh(n)
        end
        if key == "searchable" then
            close(n.win, n)
        end
        if key == "visible" and v then
            walk(n, function(child)
                refresh(child)
            end)
        end
        invalidate(n)
        return true
    end
end
Base.IsVisible = Base.GetVisible
Base.IsDisabled = Base.GetDisabled
Base.IsLoading = Base.GetLoading
local function sort(n)
    table.sort(n.children, function(a, b)
        return a.order < b.order or (a.order == b.order and a.serial < b.serial)
    end)
end
local function value(n, c, fallback, validate)
    n.valueControl = true
    n.validate = validate
    local v = validate(c.Default)
    if v == nil then
        v = validate(fallback)
    end
    n.v = v
    n.default = copy(v)
    if type(c.Callback) == "function" then
        subscribe(n, "change", c.Callback)
    end
    if str(c.Flag) ~= "" then
        if n.win.flags[c.Flag] then
            warn("Neon duplicate flag: " .. c.Flag)
        else
            n.flag = c.Flag
            n.win.flags[c.Flag] = n
        end
    end
end
local function commit(n, v, silent, animate)
    if same(v, n.v) then
        return true
    end
    n.v = copy(v)
    if n.edit and n.edit:IsFocused() then
        n.edit.Text = tostring(n.v)
    end
    refresh(n, animate)
    if n.kind == "Status" then
        invalidate(n)
    end
    if not silent then
        emit(n, "change", copy(v), n)
    end
    return true
end
function Value:SetValue(x, silent)
    local v = self.validate(x)
    if v == nil then
        return reject(self, "invalid " .. self.kind .. " value for " .. self.name)
    end
    return commit(self, v, silent, true)
end
function Value:GetValue()
    return copy(self.v)
end
function Value:OnChanged(f)
    return subscribe(self, "change", f)
end
function Value:GetDefault()
    return copy(self.default)
end
function Value:SetDefault(v)
    local x = self.validate(v)
    if x == nil then
        return false
    end
    self.default = copy(x)
    return true
end
function Value:Reset(silent)
    if self.default == nil then
        return commit(self, nil, silent, true)
    end
    return self:SetValue(self.default, silent)
end
function Value:Toggle(s)
    if type(self.v) ~= "boolean" then
        return false
    end
    return self:SetValue(not self.v, s)
end
local function boolean(v)
    if type(v) == "boolean" then
        return v
    end
end
-- Detail rows own their geometry and display. A group only negotiates available width.
local function row(host, kind, proto, c, h)
    c = opts(c)
    local t = host.win.t
    local n = make(host, kind, proto, c, box(host.body, kind))
    local label = text(n.gui, n.name, t.Typography.Control, t.TextPrimary)
    n.label = label
    n.height = h
    n.body = n.gui
    hint(n, n.gui)
    n.paint = function(anim)
        label.Text = n.name
        label.TextColor3 = if valid(n) then t.TextPrimary else t.TextDisabled
        if n.draw then
            n.draw(anim)
        end
    end
    n.measure = function(width)
        local height = math.max(n.height, if host.win.touch then 44 else 0)
        rect(label, 0, 0, width, height)
        if n.size then
            height = n.size(width, height) or height
        end
        if n.desc ~= "" and kind ~= "Paragraph" then
            if not n.helper then
                n.helper = text(n.gui, "", 12, t.TextSecondary)
                n.helper.TextWrapped = true
            end
            n.helper.Visible = true
            n.helper.Text = n.desc
            local extra = bounds(n.desc, 12, width).Y + 4
            rect(n.helper, 0, height, width, extra)
            height += extra
        elseif n.helper then
            n.helper.Visible = false
        end
        return height
    end
    return n, c, t
end
local function ready(n)
    refresh(n)
    return n
end
local function switch(n, p, check)
    local t = n.win.t
    local b = hit(p, "Switch", 5)
    local track = box(b, "Track", t.Track, if check then 3 else 9)
    edge(track, t.Stroke, 0.83)
    local thumb = box(track, "Thumb", white, 7)
    local tick, tickRoot, bloom
    if check then
        tick, tickRoot = glyph(track, 10)
    else
        bloom = rect(box(track, "Halo", t.Accent, 10, 0.82), 8, -2, 18, 18)
        thumb.ZIndex = 3
    end
    local function paint(on, anim)
        local fill = if on then ink(n, true) else t.Track
        glide(
            n,
            track,
            anim and "Tap",
            { BackgroundColor3 = fill, BackgroundTransparency = if valid(n) then 0.02 else 0.45 }
        )
        if check then
            thumb.Visible = false
            tick("check", if fill.R + fill.G + fill.B > 2.36 then black else white, 6.5, 6.5)
            tickRoot.Visible = on
            if on then
                if anim then
                    tickRoot.Position = xy(6.5, 8)
                end
                glide(n, tickRoot, anim and "Tap", { Position = xy(6.5, 6.5) })
            end
        else
            bloom.Visible = on
            bloom.BackgroundColor3 = fill
            thumb.Size = xy(9, 9)
            glide(n, thumb, anim and "Tap", {
                Position = xy(if on then 13.5 else 2.5, 2.5),
                BackgroundColor3 = if on then white else t.TextSecondary,
            })
        end
    end
    return b, track, paint
end
local function toggle(host, c, check)
    local n, cfg = row(host, if check then "Checkbox" else "Toggle", Value, c, 25)
    value(n, cfg, false, boolean)
    local b, track, paint = switch(n, n.gui, check)
    action(n, b, function()
        n:Toggle()
    end)
    n.draw = function(a)
        paint(n.v, a)
    end
    n.size = function(w, h)
        rect(n.label, if check then 20 else 0, 0, w - (if check then 20 else 32), h)
        if check then
            rect(track, 0, (h - 13) / 2, 13, 13)
        else
            rect(track, w - 25, (h - 14) / 2, 25, 14)
        end
    end
    return ready(n)
end
function factories:AddToggle(c)
    return toggle(self, c, false)
end
function factories:AddCheckbox(c)
    return toggle(self, c, true)
end

local function numeric(n, c, range)
    n.min = if num(c.Min) then c.Min else 0
    n.max = if num(c.Max) and c.Max > n.min then c.Max else n.min + 100
    n.precision = if num(c.Decimals) then math.clamp(math.floor(c.Decimals), 0, 7) else nil
    n.step = if num(c.Increment) and c.Increment > 0 then c.Increment else 10 ^ -(n.precision or 0)
    n.prefix = str(c.Prefix)
    n.suffix = str(c.Suffix)
    local function snap(x)
        if x <= n.min then
            return n.min
        elseif x >= n.max then
            return n.max
        end
        return math.clamp(n.min + math.round((x - n.min) / n.step) * n.step, n.min, n.max)
    end
    value(n, c, if range then { n.min, n.max } else n.min, function(v)
        if range then
            if arr(v) and #v == 2 and num(v[1]) and num(v[2]) and v[1] <= v[2] then
                return { snap(v[1]), snap(v[2]) }
            end
        elseif num(v) then
            return snap(v)
        end
    end)
    n.format = function(v)
        return n.prefix
            .. (if n.precision
                then string.format("%." .. n.precision .. "f", v)
                else tostring(math.round(v * 1e7) / 1e7))
            .. n.suffix
    end
end
function Number:SetRange(lo, hi)
    if not num(lo) or not num(hi) or hi <= lo or not num(hi - lo) or not num((hi - lo) / self.step) then
        return reject(self, "invalid range")
    end
    self.min = lo
    self.max = hi
    self.default = self.validate(self.default)
    self:SetValue(self.v)
    refresh(self)
    return true
end
function Number:SetMin(x)
    return self:SetRange(x, self.max)
end
function Number:SetMax(x)
    return self:SetRange(self.min, x)
end
function Number:SetIncrement(x)
    if not num(x) or x <= 0 or not num((self.max - self.min) / x) then
        return false
    end
    self.step = x
    return self:SetRange(self.min, self.max)
end
function Number:Increment()
    if num(self.v) then
        return self:SetValue(self.v + self.step)
    end
    return false
end
function Number:Decrement()
    if num(self.v) then
        return self:SetValue(self.v - self.step)
    end
    return false
end
function Number:OnDragStarted(f)
    return subscribe(self, "start", f)
end
function Number:OnDragEnded(f)
    return subscribe(self, "end", f)
end
local function slider(host, c, range, progress)
    local n, cfg, t =
        row(host, if progress then "Progress" elseif range then "RangeSlider" else "Slider", Number, c, 38)
    numeric(n, cfg, range)
    local read = text(n.gui, "", 13, t.TextSecondary, X.Right)
    local bar = box(n.gui, "Track", t.Track, 3)
    local fill = box(bar, "Amount", t.AccentBright, 3)
    local dots = {}
    if not progress then
        for j = 1, if range then 2 else 1 do
            local thumb = box(bar, "Grip", white, 5, 0, 3)
            thumb.Size = xy(7, 7)
            thumb.AnchorPoint = V(0.5, 0.5)
            dots[j] = thumb
        end
        local b = hit(n.gui, "Drag")
        n.track = bar
        n.hit = b
        take(n, b, function(start)
            local function sample(p)
                return n.min
                    + (n.max - n.min)
                        * math.clamp((p.X - bar.AbsolutePosition.X) / math.max(1, bar.AbsoluteSize.X), 0, 1)
            end
            local first = range and sample(start) < (n.v[1] + n.v[2]) / 2
            return function(p)
                local x = sample(p)
                if range then
                    x = if first then { math.min(x, n.v[2]), n.v[2] } else { n.v[1], math.max(x, n.v[1]) }
                end
                commit(n, n.validate(x), false, false)
            end, function(cancel)
                emit(n, "end", n:GetValue(), cancel)
            end, function()
                emit(n, "start", n:GetValue())
            end
        end, "x")
        if cfg.OnRelease then
            n:OnDragEnded(cfg.OnRelease)
        end
    end
    n.draw = function(a)
        local function ratio(v)
            return (v - n.min) / (n.max - n.min)
        end
        local lo = range and ratio(n.v[1]) or 0
        local hi = ratio(if range then n.v[2] else n.v)
        read.Text = if range then n.format(n.v[1]) .. " – " .. n.format(n.v[2]) else n.format(n.v)
        fill.BackgroundColor3 = if valid(n) then ink(n, true) else t.TextDisabled
        glide(n, fill, a and "Tap", { Position = UDim2.fromScale(lo, 0), Size = UDim2.fromScale(hi - lo, 1) })
        for i, d in dots do
            glide(n, d, a and "Tap", { Position = UDim2.fromScale(if range and i == 1 then lo else hi, 0.5) })
        end
        if n.width then
            n.size(n.width, n.h)
        end
    end
    n.size = function(w, h)
        n.width = w
        n.h = h
        local rw = math.min(w * 0.6, bounds(read.Text, 13).X + 7)
        rect(read, w - rw, 0, rw, 17)
        rect(n.label, 0, 0, w - rw - 3, 17)
        rect(bar, 1, h - 14, w - 2, 4.5)
    end
    return ready(n)
end
function factories:AddSlider(c: SliderSpec)
    return slider(self, c, false, false)
end
function factories:AddRangeSlider(c)
    return slider(self, c, true, false)
end
function factories:AddProgress(c)
    return slider(self, c, false, true)
end

local function entry(host, c, numericMode)
    local n, cfg, t =
        row(host, if numericMode then "NumberInput" else "Input", if numericMode then Number else Entry, c, 45)
    n.readOnly = cfg.ReadOnly == true
    n.placeholder = str(cfg.Placeholder)
    n.limit = if num(cfg.MaxLength) then math.max(0, math.floor(cfg.MaxLength)) else 4096
    n.rule = cfg.Validation
    if numericMode then
        numeric(n, cfg, false)
    else
        value(n, cfg, "", function(s)
            if
                type(s) == "string"
                and (utf8.len(s) or math.huge) <= n.limit
                and (not n.rule or call(n.rule, s) == true)
            then
                return s
            end
        end)
        n.v = n.v or ""
        n.default = n.v
    end
    local well = box(n.gui, "Entry", t.Track, 4)
    local outline = edge(well, t.Accent, 1)
    local edit = field(well, 13, t, n.placeholder)
    n.edit = edit
    local minus, plus
    if numericMode then
        minus = hit(n.gui, "Minus")
        plus = hit(n.gui, "Plus")
        text(minus, "−", 16, t.TextSecondary, X.Center)
        text(plus, "+", 16, t.TextSecondary, X.Center)
        action(n, minus, function()
            n:Decrement()
        end)
        action(n, plus, function()
            n:Increment()
        end)
    end
    n.size = function(w, h)
        local extra = if numericMode then (if n.win.touch then 44 else 25) else 0
        rect(n.label, 0, 0, w, 17)
        rect(well, extra, 18, w - extra * 2, h - 19)
        rect(edit, 6, 0, w - extra * 2 - 12, h - 19)
        if minus then
            rect(minus, 0, 0, extra, h)
            rect(plus, w - extra, 0, extra, h)
            rect(n.label, extra, 0, w - 2 * extra, 17)
        end
    end
    n.draw = function()
        edit.TextEditable = valid(n) and not n.readOnly
        edit.PlaceholderText = n.placeholder
        if not edit:IsFocused() then
            edit.Text = if numericMode then n.format(n.v) else n.v
        end
        outline.Color = ink(n)
    end
    listen(n, edit.Focused, function()
        outline.Transparency = 0.35
        if numericMode then
            edit.Text = tostring(n.v)
        end
        local canvas = n.page.canvas
        local offset = edit.AbsolutePosition.Y - canvas.AbsolutePosition.Y
        local dy = math.max(0, offset + edit.AbsoluteSize.Y - canvas.AbsoluteSize.Y + 8)
        if dy > 0 or offset < 0 then
            canvas.CanvasPosition = V(0, math.max(0, canvas.CanvasPosition.Y + (if offset < 0 then offset else dy)))
        end
    end)
    listen(n, edit.FocusLost, function(enter)
        outline.Transparency = 1
        if valid(n) and not n.readOnly then
            n:SetValue(if numericMode then tonumber(edit.Text) else edit.Text)
        end
        if not n.dead then
            refresh(n)
            if enter then
                emit(n, "submit", n.v)
            end
        end
    end)
    if cfg.OnSubmitted then
        subscribe(n, "submit", cfg.OnSubmitted)
    end
    return ready(n)
end
function Entry:Clear()
    return self:SetValue("")
end
function Entry:Focus()
    if valid(self) then
        self.edit:CaptureFocus()
        return true
    end
    return false
end
function Entry:ReleaseFocus()
    self.edit:ReleaseFocus()
    return true
end
function Entry:OnSubmitted(f)
    return subscribe(self, "submit", f)
end
function Entry:SetMaxLength(v)
    if not num(v) or v < 0 then
        return false
    end
    self.limit = math.floor(v)
    return true
end
function Entry:SetValidation(f)
    if f ~= nil and type(f) ~= "function" then
        return false
    end
    self.rule = f
    return true
end
function factories:AddInput(c)
    return entry(self, c, false)
end
function factories:AddNumberInput(c)
    return entry(self, c, true)
end

-- Option records can be scalars or {Name, Value, Icon, Disabled}. Rows are recycled.
local function options(list)
    if not arr(list) then
        return
    end
    local out, by = {}, {}
    for _, v in list do
        local item = if typeof(v) == "table" then v else { Value = v }
        local x = item.Value
        if not (num(x) or type(x) == "string" or type(x) == "boolean" or typeof(x) == "EnumItem") or by[x] then
            return
        end
        local o = {
            v = x,
            title = if type(item.Name) == "string" then item.Name else tostring(x),
            icon = str(item.Icon),
            locked = item.Disabled == true,
        }
        table.insert(out, o)
        by[x] = o
    end
    return out, by
end
local function normalize(n, v)
    if not n.multi then
        return if n.by[v] then v else nil
    end
    if not arr(v) or #v > n.maximum or #v < math.min(n.minimum, #n.list) then
        return
    end
    local seen = {}
    for _, x in v do
        if not n.by[x] or seen[x] then
            return
        end
        seen[x] = true
    end
    return table.clone(v)
end
local function repair(n, old)
    if not n.multi then
        if old ~= nil and n.by[old] then
            return old
        end
        if n.segment and n.list[1] then
            return n.list[1].v
        end
        return nil
    end
    local out = {}
    for _, v in old or {} do
        if n.by[v] and #out < n.maximum then
            table.insert(out, v)
        end
    end
    for _, item in n.list do
        if #out >= n.minimum then
            break
        end
        if not table.find(out, item.v) then
            table.insert(out, item.v)
        end
    end
    return out
end
function Choices:GetValues()
    return copy(self.raw)
end
function Choices:SetValues(list, preserve)
    local items, by = options(list)
    if not items then
        return reject(self, "expected distinct dropdown options")
    end
    local open = self:IsOpen()
    close(self.win, self)
    self.list = items
    self.by = by
    self.raw = copy(list)
    self.default = repair(self, self.default)
    local v = repair(self, if preserve == false then nil else self.v)
    if self.rebuild then
        self.rebuild()
    end
    refresh(self)
    invalidate(self)
    commit(self, v)
    if open and not self.dead then
        self:Open()
    end
    return true
end
function Choices:AddValue(v)
    if v == nil then
        return false
    end
    local a = self:GetValues()
    table.insert(a, v)
    return self:SetValues(a)
end
function Choices:RemoveValue(v)
    local a = self:GetValues()
    for i, o in self.list do
        if o.v == v then
            table.remove(a, i)
            return self:SetValues(a)
        end
    end
    return false
end
function Choices:ClearValues()
    return self:SetValues({})
end
function Choices:IsSelected(v)
    return if self.multi then table.find(self.v, v) ~= nil else self.v == v
end
function Choices:Select(v)
    if not self.multi then
        return self:SetValue(v)
    end
    local a = self:GetValue()
    if not table.find(a, v) then
        table.insert(a, v)
    end
    return self:SetValue(a)
end
function Choices:Deselect(v)
    if not self.multi then
        return false
    end
    local a = self:GetValue()
    remove(a, v)
    return self:SetValue(a)
end
function Choices:ToggleValue(v)
    if self:IsSelected(v) then
        return self:Deselect(v)
    end
    return self:Select(v)
end
function Choices:SelectAll()
    local a = {}
    for _, o in self.list do
        if not o.locked and #a < self.maximum then
            table.insert(a, o.v)
        end
    end
    return self:SetValue(a)
end
function Choices:ClearSelection()
    return commit(self, repair(self, nil))
end
function Choices:SetMaximum(v)
    if not num(v) or v % 1 ~= 0 or v < self.minimum then
        return false
    end
    self.maximum = v
    return self:SetValues(self.raw)
end
function Choices:SetMinimum(v)
    if not num(v) or v % 1 ~= 0 or v < 0 or v > self.maximum then
        return false
    end
    self.minimum = v
    return self:SetValues(self.raw)
end
function Base:IsOpen()
    return self.win.popup ~= nil and self.win.popup.owner == self
end
function Base:Close()
    close(self.win, self)
    return true
end
function Choices:Toggle()
    if self:IsOpen() then
        return self:Close()
    end
    return self:Open()
end
function Choices:Open()
    if self.segment then
        return false
    end
    if self:IsOpen() then
        return true
    end
    local w, t = self.win, self.win.t
    local rh = if w.touch then 44 else 26
    local top = if self.searchable then rh + 7 else 6
    local p = portal(
        self,
        self.anchor,
        math.max(155, self.anchor.AbsoluteSize.X),
        math.min(top + 6 + rh * math.clamp(#self.list, 1, 8), w.view.Y * 0.72)
    )
    if not p then
        return false
    end
    local view = rect(scroll(p.gui), 5, top, p.width - 10, p.height - top - 5)
    p.list = view
    local empty = text(view, "No results", 12, t.TextMuted, X.Center)
    empty.Size = xy(p.width - 12, rh)
    local slots, filtered = {}, self.list
    local function update()
        view.ScrollBarImageColor3 = ink(self)
        empty.Visible = #filtered == 0
        local start = math.floor(view.CanvasPosition.Y / rh)
        for i, r in slots do
            local item = filtered[start + i]
            r.item = item
            r.b.Visible = item ~= nil
            if item then
                local selected = self:IsSelected(item.v)
                rect(r.b, 0, (start + i - 1) * rh, p.width - 14, rh - 1)
                r.b.BackgroundTransparency = if selected then 0.46 else 1
                r.dot.Visible = selected
                r.dot.BackgroundColor3 = ink(self, true)
                r.title.Text = item.title
                r.title.TextColor3 = if item.locked then t.TextDisabled else t.TextPrimary
                if item.icon ~= "" then
                    r.icon(item.icon, ink(self), 24, rh / 2)
                end
                r.root.Visible = item.icon ~= ""
                local x = if r.root.Visible then 37 else 19
                rect(r.title, x, 0, p.width - x - 18, rh)
            end
        end
    end
    p.update = update
    for i = 1, math.min(#self.list, math.ceil(p.height / rh) + 1) do
        local b = round(hit(view, "Option"), 4)
        b.BackgroundColor3 = t.CardHover
        local draw, g = glyph(b, 12)
        local r = {
            b = b,
            icon = draw,
            root = g,
            dot = rect(box(b, "Selected", t.Accent, 3), 6, rh / 2 - 2, 4, 4),
            title = text(b, "", 13, t.TextPrimary),
        }
        slots[i] = r
        listen(p, b.MouseEnter, function()
            b.BackgroundTransparency = 0.22
        end)
        listen(p, b.MouseLeave, update)
        action(p, b, function()
            if r.item and not r.item.locked then
                local x = r.item.v
                if self.multi then
                    self:ToggleValue(x)
                else
                    self:Close()
                    self:SetValue(x)
                end
            end
        end)
    end
    local function reset()
        view.CanvasPosition = V(0, 0)
        view.CanvasSize = xy(0, #filtered * rh)
        update()
    end
    listen(p, view:GetPropertyChangedSignal("CanvasPosition"), update)
    if self.searchable then
        local q = rect(field(p.gui, 13, t, "Filter…"), 11, 3, p.width - 22, rh)
        listen(p, q:GetPropertyChangedSignal("Text"), function()
            filtered = {}
            for _, item in self.list do
                if item.title:lower():find(q.Text:lower(), 1, true) then
                    table.insert(filtered, item)
                end
            end
            reset()
        end)
    end
    reset()
    return true
end
local function choice(host, c, multi, segment)
    local n, cfg, t =
        row(host, if multi then "MultiDropdown" elseif segment then "Segmented" else "Dropdown", Choices, c, 46)
    n.multi = multi
    n.segment = segment
    n.raw = cfg.Values or {}
    n.list, n.by = options(n.raw)
    if not n.list then
        n.list = {}
        n.by = {}
        n.raw = {}
    end
    n.minimum = if num(cfg.Minimum) then math.max(0, math.floor(cfg.Minimum)) else 0
    n.maximum = if num(cfg.Maximum) then math.max(n.minimum, math.floor(cfg.Maximum)) else math.huge
    n.searchable = cfg.Searchable == true
    n.placeholder = str(cfg.Placeholder or "Select…")
    value(n, cfg, repair(n, nil), function(x)
        return normalize(n, x)
    end)
    local bed = box(n.gui, "Choice", t.Track, t.Radius.Field, 0.16)
    if segment then
        local strip = scroll(bed, true)
        local marker = box(strip, "Active", t.AccentMuted, 8)
        local buttons = {}
        n.rebuild = function()
            if n.segmentScope then
                dispose(n.segmentScope)
            end
            local bag = scope()
            bag.win = n.win
            n.segmentScope = bag
            buttons = {}
            bag.gui = box(strip, "Options", nil, nil, nil, 2)
            for i, item in n.list do
                local b = hit(bag.gui, "Option")
                local l = text(b, item.title, 12, t.TextSecondary, X.Center)
                buttons[i] = { b, l }
                action(bag, b, function()
                    if valid(n) and not item.locked then
                        n:SetValue(item.v)
                    end
                end)
            end
        end
        n.rebuild()
        n.cleanup = function()
            dispose(n.segmentScope)
        end
        n.size = function(w, h)
            rect(n.label, 0, 0, w, 17)
            local x = 0
            local height = if n.win.touch then 44 else 23
            for i, item in n.list do
                local width = math.max(48, bounds(item.title, 12).X + 17)
                rect(buttons[i][1], x, 0, width, height)
                x += width
            end
            rect(bed, 0, 18, math.min(w, x), height)
            strip.CanvasSize = xy(x, 0)
            n.segmentScope.gui.Size = xy(x, height)
            n.draw()
            return height + 20
        end
        n.draw = function(a)
            marker.Visible = n.v ~= nil
            marker.BackgroundColor3 = ink(n):Lerp(black, 0.24)
            for i, r in buttons do
                local selected = n.list[i].v == n.v
                r[2].TextColor3 = if selected then white else t.TextSecondary
                if selected then
                    glide(n, marker, a and "Tap", { Position = r[1].Position, Size = r[1].Size })
                end
            end
        end
    else
        local b = hit(n.gui, "Open")
        n.anchor = b
        local title = text(bed, "", 12, t.TextPrimary)
        local arrow, g = glyph(bed, 10)
        local outline = edge(bed, t.Accent, 1)
        n.size = function(w, h)
            rect(n.label, 0, 0, w, 17)
            rect(bed, 0, 19, w, 23)
            rect(title, 8, 0, w - 28, 23)
            g.Position = xy(w - 12, 11.5)
        end
        action(n, b, function()
            n:Toggle()
        end)
        n.draw = function()
            local names = {}
            if multi then
                for _, x in n.v do
                    if n.by[x] then
                        table.insert(names, n.by[x].title)
                    end
                end
            elseif n.by[n.v] then
                names[1] = n.by[n.v].title
            end
            title.Text = if #names > 0 then table.concat(names, ", ") else n.placeholder
            title.TextColor3 = if valid(n) and #names > 0 then t.TextPrimary else t.TextMuted
            arrow("down", t.TextSecondary)
            g.Rotation = if n:IsOpen() then 180 else 0
            outline.Color = ink(n)
            outline.Transparency = if n:IsOpen() then 0.84 else 1
            if n:IsOpen() and n.win.popup.update then
                n.win.popup.update()
            end
        end
    end
    return ready(n)
end
function factories:AddDropdown(c: ChoiceSpec)
    return choice(self, c, false, false)
end
function factories:AddMultiDropdown(c)
    return choice(self, c, true, false)
end
function factories:AddSegmentedControl(c)
    return choice(self, c, false, true)
end
factories.AddRadioGroup = factories.AddSegmentedControl
factories.AddSelectableList = factories.AddDropdown
-- Floating HSV editor. Alpha represents opacity; hue survives achromatic edits.
local function unit(v)
    return num(v) and v >= 0 and v <= 1
end
local function colorData(x)
    if typeof(x) == "Color3" then
        x = { Color = x, Alpha = 1 }
    end
    if
        typeof(x) == "table"
        and typeof(x.Color) == "Color3"
        and unit(x.Alpha)
        and unit(x.Color.R)
        and unit(x.Color.G)
        and unit(x.Color.B)
    then
        return { Color = x.Color, Alpha = x.Alpha }
    end
end
function Picker:GetColor()
    return self.v.Color
end
function Picker:GetAlpha()
    return self.v.Alpha
end
function Picker:GetHSV()
    return self.h, self.s, self.b
end
function Picker:SetValue(v, silent)
    local x = colorData(v)
    if not x then
        return reject(self, "expected Color3 or {Color, Alpha}")
    end
    local h, s, b = x.Color:ToHSV()
    if s > 0 then
        self.h = h
    end
    self.s = s
    self.b = b
    return commit(self, x, silent)
end
function Picker:SetColor(c, s)
    return self:SetValue({ Color = c, Alpha = self.v.Alpha }, s)
end
function Picker:SetAlpha(a, s)
    if not unit(a) then
        return reject(self, "alpha must be in [0,1]")
    end
    return commit(self, { Color = self.v.Color, Alpha = a }, s)
end
function Picker:SetHSV(h, s, b, silent)
    if not (unit(h) and unit(s) and unit(b)) then
        return false
    end
    self.h = h
    self.s = s
    self.b = b
    local x = { Color = Color3.fromHSV(h, s, b), Alpha = self.v.Alpha }
    if same(x, self.v) then
        refresh(self)
    end
    return commit(self, x, silent)
end
function Picker:GetHex(alpha)
    return "#" .. self.v.Color:ToHex() .. (if alpha then string.format("%02X", math.round(self.v.Alpha * 255)) else "")
end
function Picker:SetHex(s, silent)
    local code = str(s):gsub("^#", "")
    if (#code ~= 6 and #code ~= 8) or code:find("[^%x]") then
        return false
    end
    return self:SetValue({
        Color = Color3.fromHex(code:sub(1, 6)),
        Alpha = if #code == 8 then tonumber(code:sub(7), 16) / 255 else self.v.Alpha,
    }, silent)
end
function Picker:AddPreset(v)
    local c = colorData(v or self.v)
    if not c or #self.presets >= 24 then
        return false
    end
    table.insert(self.presets, c)
    if self:IsOpen() then
        self.win.popup.palette()
    end
    return true
end
function Picker:RemovePreset(i)
    if not num(i) or not self.presets[i] then
        return false
    end
    table.remove(self.presets, i)
    if self:IsOpen() then
        self.win.popup.palette()
    end
    return true
end
function Picker:GetPresets()
    return copy(self.presets)
end
local function checker(g, width, height)
    local step = height / 2
    g.BackgroundColor3 = rgb(113, 111, 118)
    g.BackgroundTransparency = 0
    for i = 0, math.floor(width / step) - 1 do
        rect(box(g, "Check", white, nil, 0.42), step * i, (i % 2) * step, step, step)
    end
end
Picker.Toggle = Choices.Toggle
function Picker:Open()
    if self:IsOpen() then
        return true
    end
    local w = self.win
    local t = w.t
    local tap = if w.touch then 44 else 21
    local rowH = if w.touch then 44 else 29
    local width = math.min(w.view.X - 14, if w.touch then 240 else 160)
    local inner = width - 20
    local svSize = math.min(inner, w.view.Y - 34 - 2 * tap - rowH)
    if svSize < 42 then
        return false
    end
    local rows = math.clamp(math.floor((w.view.Y - 34 - 2 * tap - svSize) / rowH), 1, 2)
    local p = portal(self, self.anchor, width, 20 + svSize + 2 * tap + rows * rowH)
    if not p then
        return false
    end
    local sv = rect(box(p.gui, "Value plane", white, 7), math.floor((width - svSize) / 2), 10, svSize, svSize)
    fade(box(sv, "White", white, 7), 0, { 0, 1 })
    fade(box(sv, "Black", black, 7, 0, 2), 90, { 1, 0 })
    local ring = box(sv, "Reticle", nil, 8, nil, 4)
    ring.Size = xy(7.5, 7.5)
    ring.AnchorPoint = V(0.5, 0.5)
    edge(ring, white, 0, 1.5)
    local y = 12 + svSize
    local ew = if w.touch then 44 else 23
    local tool = rect(hit(p.gui, "Hex", 4), 8, y, ew, tap)
    rect(box(tool, "Well", t.CardHover, 4, 0.2), 2, (tap - 18) / 2, 18, 18)
    local pen = glyph(tool, 11)
    pen("drop", t.TextPrimary, ew / 2, tap / 2)
    local hex = rect(field(p.gui, 12, t, "#RRGGBB"), 10, y, inner, tap)
    hex.Visible = false
    hex.BackgroundColor3 = t.Popup
    hex.BackgroundTransparency = 0
    hex.ZIndex = 6
    action(p, tool, function()
        hex.Visible = true
        hex.Text = self:GetHex()
        hex:CaptureFocus()
    end)
    listen(p, hex.FocusLost, function(enter)
        hex.Visible = false
        if enter then
            self:SetHex(hex.Text)
        end
    end)
    local hue = rect(box(p.gui, "Hue", white, 5), 10 + ew, y + tap / 2 - 4, inner - ew, 8)
    local stops = {}
    for i = 0, 6 do
        table.insert(stops, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1)))
    end
    create("UIGradient", hue, { Color = ColorSequence.new(stops) })
    local alpha = rect(box(p.gui, "Checker"), 10, y + tap * 1.5 - 4, inner, 8)
    checker(alpha, inner, 8)
    local opacity = box(alpha, "Alpha", white, 4, 0, 2)
    fade(opacity, 0, { 1, 0 })
    local function barHandle(g)
        local f = box(g, "Handle", white, 2, 0, 4)
        f.Size = xy(4, 11)
        f.AnchorPoint = V(0.5, 0.5)
        edge(f, black, 0.65)
        return f
    end
    local hm, am = barHandle(hue), barHandle(alpha)
    local function drag(g, btn, apply)
        btn.Active = true
        take(p, btn, function()
            return function(pos)
                local q = pos - g.AbsolutePosition
                local size = g.AbsoluteSize
                apply(math.clamp(q.X / math.max(1, size.X), 0, 1), math.clamp(q.Y / math.max(1, size.Y), 0, 1))
            end
        end, "all")
    end
    p.sv = sv
    drag(sv, sv, function(x, z)
        self:SetHSV(self.h, x, 1 - z)
    end)
    drag(hue, rect(box(p.gui, "HueTouch", nil, nil, nil, 3), 10 + ew, y, inner - ew, tap), function(x)
        self:SetHSV(x, self.s, self.b)
    end)
    drag(alpha, rect(box(p.gui, "AlphaTouch", nil, nil, nil, 3), 10, y + tap, inner, tap), function(x)
        self:SetAlpha(x)
    end)
    p.update = function()
        sv.BackgroundColor3 = Color3.fromHSV(self.h, 1, 1)
        opacity.BackgroundColor3 = self.v.Color
        ring.Position = UDim2.fromScale(math.clamp(self.s, 0.025, 0.975), math.clamp(1 - self.b, 0.025, 0.975))
        hm.Position = UDim2.fromScale(math.clamp(self.h, 0.018, 0.982), 0.5)
        am.Position = UDim2.fromScale(math.clamp(self.v.Alpha, 0.015, 0.985), 0.5)
    end
    local list = rect(scroll(p.gui), 10, y + tap * 2, inner, rows * rowH)
    list.ScrollBarThickness = 0
    local cols = math.max(1, math.floor(inner / (if w.touch then 44 else 27)))
    local pool = {}
    p.palette = function()
        local count = #self.presets + 1
        local pitch = if not w.touch and cols == 5 then (inner - 21) / 4 else inner / cols
        for i = 1, math.max(count, #pool) do
            local item = pool[i]
            if not item then
                local b = hit(list, "Preset")
                local dot = box(b, "Sample", white, 12)
                local plus = text(b, "+", 14, t.TextSecondary, X.Center)
                local glass = box(dot, "Transparency")
                for line = 0, 3 do
                    for j = 0, 3 do
                        if (j + line) % 2 == 0 and not ((line == 0 or line == 3) and (j == 0 or j == 3)) then
                            rect(box(glass, "Cell", white, nil, 0.84), 0.5 + j * 5, 0.5 + line * 5, 5, 5)
                        end
                    end
                end
                item = { button = b, dot = dot, plus = plus, glass = glass }
                pool[i] = item
                action(p, b, function()
                    if p.removed then
                        p.removed = false
                        return
                    end
                    if self.presets[i] then
                        self:SetValue(self.presets[i])
                    else
                        self:AddPreset()
                    end
                end)
                listen(p, b.InputBegan, function(inputObject)
                    p.removed = false
                    if inputObject.UserInputType == Enum.UserInputType.MouseButton2 then
                        self:RemovePreset(i)
                    elseif inputObject.UserInputType == Enum.UserInputType.Touch and self.presets[i] then
                        local start = point(inputObject)
                        later(p, "delete", 0.68, function()
                            if (point(inputObject) - start).Magnitude < 7 then
                                p.removed = true
                                self:RemovePreset(i)
                            end
                        end)
                    end
                end)
                listen(p, b.InputEnded, function()
                    later(p, "delete", nil)
                end)
            end
            item.button.Visible = i <= count
            rect(
                item.button,
                ((i - 1) % cols) * pitch + (if not w.touch and cols == 5 then (21 - pitch) / 2 else 0),
                math.floor((i - 1) / cols) * rowH,
                pitch,
                rowH
            )
            rect(item.dot, (pitch - 21) / 2, (rowH - 21) / 2, 21, 21)
            item.dot.Visible = i < count
            item.plus.Visible = i == count
            if i < count then
                item.glass.Visible = self.presets[i].Alpha < 1
                item.dot.BackgroundColor3 = self.presets[i].Color
                item.dot.BackgroundTransparency = 1 - self.presets[i].Alpha
            end
        end
        list.CanvasSize = xy(0, math.ceil(count / cols) * rowH)
    end
    p.update()
    p.palette()
    return true
end
function factories:AddColorPicker(c)
    local n, cfg, t = row(self, "ColorPicker", Picker, c, 26)
    value(n, cfg, t.Accent, colorData)
    n.h, n.s, n.b = n.v.Color:ToHSV()
    n.presets = {}
    for _, preset in
        cfg.Presets or {
            rgb(255, 91, 80),
            rgb(255, 130, 117),
            rgb(255, 157, 144),
            rgb(255, 181, 168),
            { Color = rgb(169, 76, 172), Alpha = 0.72 },
            { Color = rgb(139, 73, 162), Alpha = 0.78 },
            { Color = rgb(244, 55, 216), Alpha = 0.91 },
        }
    do
        n:AddPreset(preset)
    end
    local anchor = hit(n.gui, "Tint")
    n.anchor = anchor
    local color = box(anchor, "Swatch", white, 3)
    local stroke = edge(color, t.Accent, 0.6)
    n.size = function(w, h)
        rect(n.label, 0, 0, w - 45, h)
        rect(anchor, w - 44, 0, 44, h)
        rect(color, 27, (h - 15) / 2, 15, 15)
    end
    action(n, anchor, function()
        n:Toggle()
    end)
    n.draw = function()
        color.BackgroundColor3 = n.v.Color
        color.BackgroundTransparency = 1 - n.v.Alpha
        stroke.Color = ink(n)
        if n:IsOpen() and n.win.popup.update then
            n.win.popup.update()
        end
    end
    return ready(n)
end

-- Capture has priority over shortcuts; activation and binding changes are separate signals.
local function keyValid(k)
    return typeof(k) == "EnumItem"
        and (k.EnumType == Enum.KeyCode or (k.EnumType == Enum.UserInputType and k.Name:find("MouseButton") == 1))
end
function Bind:GetKey()
    return self.v.Key
end
function Bind:SetKey(k, s)
    return self:SetValue({ Key = k, Mode = self.v.Mode }, s)
end
function Bind:GetMode()
    return self.v.Mode
end
function Bind:SetMode(m, s)
    return self:SetValue({ Key = self.v.Key, Mode = m }, s)
end
function Bind:IsCapturing()
    return self.win.capture == self
end
function Bind:CancelCapture()
    if self:IsCapturing() then
        self.win.capture = nil
        close(self.win, self)
        refresh(self)
    end
    return true
end
function Bind:BeginCapture()
    local w = self.win
    if not valid(self) or w.dialog or w.drag or (self.card and not self.card.open) then
        return false
    end
    if w.capture then
        w.capture:CancelCapture()
    end
    close(w)
    local focused = input:GetFocusedTextBox()
    if focused then
        focused:ReleaseFocus()
    end
    w.capture = self
    refresh(self)
    if w.touch then
        local p = portal(self, self.anchor, 230, 194)
        if not p then
            self:CancelCapture()
            return false
        end
        local keys = rect(scroll(p.gui), 5, 5, p.width - 10, p.height - 10)
        local codes = {
            Enum.KeyCode.Unknown,
            Enum.UserInputType.MouseButton1,
            Enum.UserInputType.MouseButton2,
            Enum.KeyCode.Space,
        }
        for i = 65, 90 do
            local ok, k = pcall(function()
                return Enum.KeyCode[string.char(i)]
            end)
            if ok then
                table.insert(codes, k)
            end
        end
        local cols = math.max(1, math.floor((p.width - 10) / 52))
        local step = (p.width - 10) / cols
        keys.CanvasSize = xy(0, math.ceil(#codes / cols) * 46)
        for j, k in codes do
            local btn =
                rect(round(hit(keys, "Key"), 6), ((j - 1) % cols) * step, math.floor((j - 1) / cols) * 46, step - 3, 44)
            btn.BackgroundColor3 = w.t.CardHover
            btn.BackgroundTransparency = 0.05
            text(btn, ({ "Clear", "M1", "M2", "Space" })[j] or k.Name, 12, w.t.TextPrimary, X.Center)
            action(p, btn, function()
                self:CancelCapture()
                self:SetKey(k)
            end)
        end
    end
    return true
end
function Bind:OnTriggered(fn)
    return subscribe(self, "trigger", fn)
end
function factories:AddKeybind(c)
    local n, cfg, t = row(self, "Keybind", Bind, c, 32)
    local mode = if cfg.Mode == "Toggle" then "Toggle" else "Hold"
    value(n, cfg, { Key = Enum.KeyCode.Unknown, Mode = mode }, function(v)
        if keyValid(v) then
            return { Key = v, Mode = if n.v then n.v.Mode else mode }
        end
        if typeof(v) == "table" and keyValid(v.Key) and (v.Mode == "Toggle" or v.Mode == "Hold") then
            return { Key = v.Key, Mode = v.Mode }
        end
    end)
    local w = n.win
    w.keys[n] = true
    n.cleanup = function()
        w.keys[n] = nil
    end
    if cfg.OnTriggered then
        n:OnTriggered(cfg.OnTriggered)
    end
    local b = round(hit(n.gui, "Binding"), 5)
    n.anchor = b
    b.BackgroundTransparency = 0.15
    b.BackgroundColor3 = t.Track
    local caption = text(b, "", 12, t.TextPrimary, X.Center)
    n.size = function(width, h)
        local bw = math.min(110, width * 0.58)
        rect(n.label, 0, 0, width - bw - 4, h)
        rect(b, width - bw, 0, bw, h)
    end
    n.draw = function()
        caption.Text = if n:IsCapturing() then "Press key…" else n.v.Key.Name
        caption.TextColor3 = ink(n)
    end
    action(n, b, function()
        if n:IsCapturing() then
            n:CancelCapture()
        else
            n:BeginCapture()
        end
    end)
    return ready(n)
end
function Button:Fire(...)
    if self.loading or not valid(self) then
        return false
    end
    call(self.callback, ...)
    return true
end
Button.Click = Button.Fire
function Button:SetCallback(fn)
    if type(fn) ~= "function" then
        return false
    end
    self.callback = fn
    return true
end
function factories:AddButton(c)
    local n, cfg, t = row(self, "Button", Button, c, 32)
    n.callback = cfg.Callback
    n.style = cfg.Style
    n.loading = cfg.Loading == true
    local b = round(hit(n.gui, "Action", 1), 6)
    b.BackgroundTransparency = 0.06
    local icon, g = glyph(b, 13)
    n.label.Parent = b
    n.label.TextXAlignment = X.Center
    n.draw = function()
        b.BackgroundColor3 = if n.style == "Primary"
            then t.AccentMuted
            elseif n.style == "Danger" then t.WarningMuted
            else t.CardHover
        if n.loading then
            n.label.Text = "…"
        end
        g.Visible = n.icon ~= ""
        if g.Visible then
            icon(n.icon, white, 15, n.height / 2)
        end
    end
    n.size = function(width, h)
        rect(n.label, if g.Visible then 24 else 0, 0, width - (if g.Visible then 27 else 0), h)
    end
    action(n, b, function()
        n:Fire()
    end)
    return ready(n)
end
function Copy:SetText(s)
    if self.kind == "Paragraph" then
        return self:SetDescription(s)
    elseif self.kind == "Status" then
        return self:SetValue(s)
    end
    return self:SetName(s)
end
function Copy:GetText()
    return if self.kind == "Paragraph" then self.desc elseif self.kind == "Status" then self.v else self.name
end
function Copy:SetState(s)
    if not ({ Default = true, Warning = true, Success = true, Error = true, Info = true })[s] then
        return false
    end
    self.state = s
    refresh(self)
    return true
end
local function copyRow(host, kind, c)
    local n, cfg, t = row(host, kind, Copy, c, 22)
    n.align = cfg.Alignment or X.Left
    n.color = cfg.Color
    n.state = cfg.State
    if kind == "Paragraph" then
        n.name = str(cfg.Title or cfg.Name)
        n.desc = str(cfg.Text or cfg.Description)
        n.para = text(n.gui, n.desc, 12, t.TextSecondary)
        n.para.TextWrapped = true
    end
    if kind == "Status" then
        value(n, cfg, str(cfg.Text or cfg.Value or cfg.Name), function(x)
            if type(x) == "string" then
                return x
            end
        end)
    end
    n.label.TextWrapped = true
    n.label.TextSize = if kind == "Label" then t.Typography.Body else t.Typography.Control
    n.draw = function()
        if n.para then
            n.para.Text = n.desc
        end
        if kind == "Status" then
            n.label.Text = n.v
        end
        n.label.TextXAlignment = n.align
        n.label.TextColor3 = n.color or (if typeof(t[n.state]) == "Color3" then t[n.state] else t.TextSecondary)
    end
    n.size = function(w)
        local h = math.max(20, bounds(n.label.Text, n.label.TextSize, w).Y + 4)
        rect(n.label, 0, 0, w, h)
        if n.para then
            local extra = bounds(n.desc, 12, w).Y + 5
            rect(n.para, 0, h, w, extra)
            h += extra
        end
        return h
    end
    return ready(n)
end
for _, name in { "Label", "Status", "Paragraph" } do
    factories["Add" .. name] = function(h, c)
        return copyRow(h, name, c)
    end
end
function factories:AddDivider(c)
    local n, _, t = row(self, "Divider", Copy, c, 12)
    local rule = box(n.gui, "Rule", t.Divider, nil, 0.83)
    n.size = function(w)
        local h = if n.name == "" then 12 else 32
        rect(n.label, -4, 4, w + 4, 21)
        rect(rule, 0, h - 3, w, 1)
        return h
    end
    n.draw = function()
        n.label.TextColor3 = t.TextSecondary
    end
    return ready(n)
end
factories.AddSection = factories.AddDivider
function factories:AddCustom(c, build)
    local n, cfg = row(self, "Custom", Base, c, 32)
    n.label.Visible = false
    n.height = if num(cfg.Height) then cfg.Height else 32
    local teardown = call(build or cfg.Build, n.gui, n)
    if type(teardown) == "function" then
        n.cleanup = function()
            call(teardown)
        end
    end
    return n
end
local function pack(parent, width, columns)
    sort(parent)
    local gap = if columns == 1 then 0 else 25
    local cell = (width - gap * (columns - 1)) / columns
    local x, y, line = 0, 0, 0
    for _, n in parent.children do
        n.gui.Visible = n.visible
        if n.visible then
            local h = n.measure(cell)
            rect(n.gui, x * (cell + gap), y, cell, h)
            line = math.max(line, h)
            x += 1
            if x == columns then
                x = 0
                y += line + 2
                line = 0
            end
        end
    end
    return y + line
end
function factories:AddInlineGroup(c)
    local cfg = opts(c)
    local n = make(self, "Group", Group, cfg, box(self.body, "Inline"))
    n.body = n.gui
    n.container = true
    n.columns = math.clamp(math.floor(tonumber(cfg.Columns) or 2), 1, 4)
    n.measure = function(width)
        local cols = if n.win.portrait then 1 else math.min(n.columns, math.max(1, math.floor((width + 24) / 175)))
        return pack(n, width, cols)
    end
    return n
end
function Group:SetColumns(v)
    if not num(v) or v < 1 or v > 4 then
        return false
    end
    self.columns = math.floor(v)
    invalidate(self)
    return true
end
-- Cards use a single animated reveal coordinate for both lane width and detail height.
local function hatch(parent)
    local panel = box(parent, "Hatching")
    panel.AnchorPoint = V(1, 0)
    panel.Position = UDim2.new(1, -2, 0, 2)
    panel.Size = xy(119, 52)
    panel.ClipsDescendants = true
    local tint = box(panel, "Tint", white, 5)
    fade(tint, -38, { 1, 1, 0.97, 0.90, 0.74 })
    local mesh = { tint }
    for i = 1, 13 do
        local x = 23 + i * 10
        local y0 = math.max(1, (x - 116) / 0.86)
        local y1 = math.min(51, (x - 3) / 0.86)
        local s = segment(panel, x - 0.86 * y1, y1, x - 0.86 * y0, y0, 3.8, white)
        local a = math.min(i / 10, 1) * (1 - y0 / 62)
        fade(s, 0, { 1, 1 - 0.04 * a, 1 - 0.12 * a, 1 - 0.205 * a, 1 - 0.35 * a })
        table.insert(mesh, s)
    end
    return function(c)
        for _, f in mesh do
            f.BackgroundColor3 = c
        end
    end
end
local function showDetails(n, open, anim)
    if n.open == open then
        return
    end
    n.open = open
    n.spanning = n.expandable or n.full
    if not open then
        release(n)
        if n.dead then
            return
        end
    end
    n.body.Visible = true
    n.dirty = true
    glide(n, n.amount, anim and "Expand", { Value = if open then 1 else 0 }, function()
        n.spanning = open and n.expandable or n.full
        n.body.Visible = open
        n.dirty = true
        invalidate(n)
    end)
    refresh(n, true)
    invalidate(n)
end
function Card:SetExpanded(v, animate)
    if type(v) ~= "boolean" or not self.expandable then
        return false
    end
    if v and not self.page.multiple then
        for _, card in self.page.children do
            if card ~= self and card.expanded then
                card:SetExpanded(false, animate)
            end
        end
    end
    self.expanded = v
    showDetails(self, v or self.context, animate ~= false)
    return true
end
function Card:IsExpanded()
    return self.open
end
function Card:ToggleExpanded()
    return self:SetExpanded(not self.open)
end
function Card:AddDetail(fn)
    if type(fn) ~= "function" then
        return false
    end
    call(fn, self)
    return self
end
function Card:SetToggleValue(v, s)
    if not self.hasToggle then
        return false
    end
    return self:SetValue(v, s)
end
function Card:GetToggleValue()
    return self.v
end
function Card:SetEnabled(v, s)
    if self.hasToggle then
        return self:SetValue(v, s)
    end
    if type(v) == "boolean" then
        return self:SetDisabled(not v)
    end
    return false
end
function Card:IsEnabled()
    return not self.disabled and (not self.hasToggle or self.v)
end
function Card:SetState(s)
    if
        not ({
            Default = true,
            Enabled = true,
            Disabled = true,
            Warning = true,
            Error = true,
            Selected = true,
            Expanded = true,
        })[s]
    then
        return false
    end
    if s == "Expanded" then
        return self:SetExpanded(true)
    end
    if self.state == "Disabled" then
        self:SetDisabled(false)
    end
    self.state = s
    if s == "Disabled" then
        self:SetDisabled(true)
    elseif s == "Enabled" then
        self:SetEnabled(true)
    end
    if not self.dead then
        walk(self, function(n)
            refresh(n)
        end)
        invalidate(self)
    end
    return true
end
function Card:GetState()
    return self.state
end
function Card:SetWarning(b, tag, desc)
    if type(b) ~= "boolean" or (tag ~= nil and type(tag) ~= "string") or (desc ~= nil and type(desc) ~= "string") then
        return false
    end
    self.warnTag = tag
    self.warnText = desc
    return self:SetState(if b then "Warning" else "Default")
end
function Page:AddCard(raw: CardSpec)
    local c = opts(raw)
    local w, t = self.win, self.win.t
    local f = box(self.surface, "Module", t.Card, t.Radius.Tile, 0.44)
    f.ClipsDescendants = true
    local n = make(self, "Card", Card, c, f)
    n.container = true
    n.card = n
    n.category = str(c.Category)
    n.state = if c.Warning then "Warning" else str(c.State or "Default")
    n.hasToggle = c.Toggle == true
    n.expandable = c.Expandable == true or c.Expanded == true
    n.full = c.FullWidth == true
    n.context = false
    n.expanded = false
    n.open = not n.expandable
    n.spanning = n.full
    n.dirty = true
    n.amount = create("NumberValue", f, { Value = if n.open then 1 else 0 })
    listen(n, n.amount:GetPropertyChangedSignal("Value"), function()
        if w.active == self then
            self.flow()
        end
    end)
    local rim = edge(f, t.Stroke, 0.9)
    local stripe = hatch(f)
    local drawIcon = glyph(f, 14)
    local alertMark = text(f, "!", 10, t.Background, X.Center, true)
    alertMark.ZIndex = 3
    local title = text(f, n.name, t.Typography.Title, t.TextPrimary, nil, true)
    local tag = box(f, "Badge", t.Accent, 3, 0.87, 2)
    local drawTag = glyph(tag, 11)
    local category = text(tag, "", t.Typography.Tag, t.Accent)
    local desc = text(f, "", t.Typography.Body, t.TextSecondary)
    desc.TextWrapped = true
    desc.TextYAlignment = Enum.TextYAlignment.Top
    local gear = hit(f, "Options", 5)
    n.gear = gear
    gear.Visible = n.expandable or type(c.OptionsCallback) == "function"
    local settings = glyph(gear, 11)
    local size = if w.touch then 44 else 28
    local pad = t.Spacing.Inset
    local right = if w.touch then 7 else pad - 1
    local b, track, paint
    if n.hasToggle then
        value(n, c, false, boolean)
        b, track, paint = switch(n, f, false)
        n.switch = b
        action(n, b, function()
            n:Toggle()
        end)
        b.AnchorPoint = V(1, 0.5)
        b.Position = UDim2.new(1, -right, 0, 24)
        b.Size = xy(size, size)
        rect(track, (size - 25) / 2, (size - 14) / 2, 25, 14)
        right += size + (if w.touch then 0 else 1)
    end
    gear.AnchorPoint = V(1, 0.5)
    gear.Position = UDim2.new(1, -right, 0, 24)
    gear.Size = xy(size, size)
    action(n, gear, function()
        if n.expandable then
            n:ToggleExpanded()
            self.reveal = n
        end
        call(c.OptionsCallback, n)
    end)
    if gear.Visible then
        right += size
    end
    n.body = box(f, "Details", nil, nil, nil, 3)
    n.body.Visible = n.open
    local rule = box(n.body, "Separator", t.Divider, nil, 0.87)
    rule.Position = xy(0, -6)
    rule.Size = UDim2.new(1, 0, 0, 1)
    n.paint = function(a)
        local alert = n.state == "Warning" or n.state == "Error"
        local accent = ink(n)
        local col = if valid(n) then accent else t.TextDisabled
        local hat = if alert then (if n.state == "Warning" then t.WarningMuted else t.Error) else t.AccentStripe
        stripe(hat)
        local icon = if alert then "warning" elseif n.icon ~= "" then n.icon else "target"
        alertMark.Visible = alert
        rect(alertMark, pad + 1, 18, 12, 14)
        drawIcon(icon, col, pad + 7, 24)
        drawTag(if alert then icon else c.CategoryIcon or icon, col, 11, 9.5)
        title.Text = n.name
        title.TextColor3 = if not valid(n)
            then t.TextDisabled
            elseif alert then t.TextPrimary:Lerp(col, 0.14)
            else t.TextPrimary
        category.Text = if alert then n.warnTag or (if n.category ~= "" then n.category else n.state) else n.category
        category.TextColor3 = col
        tag.BackgroundColor3 = hat
        tag.BackgroundTransparency = if alert then 0.78 else 0.87
        desc.Text = if alert and n.warnText then n.warnText else n.desc
        desc.TextColor3 = if not valid(n) then t.TextDisabled elseif alert and n.warnText then col else t.TextSecondary
        if gear.Visible then
            settings("gear", if n.overGear then t.TextPrimary else t.TextSecondary, size / 2, size / 2)
        end
        if paint then
            paint(n.v, a)
        end
        rim.Color = if n.state == "Selected" then accent else t.Stroke
        rim.Transparency = if n.state == "Selected" then 0.3 else 0.88
        glide(n, f, a and "Hover", {
            BackgroundColor3 = if n.hover and valid(n) then t.CardHover elseif n.open then t.CardExpanded else t.Card,
        })
    end
    n.measure = function(width)
        if n.width == width and not n.dirty then
            return
        end
        n.width = width
        n.dirty = false
        local inner = width - 2 * pad
        local long = bounds(n.name, title.TextSize).X > width - pad - 26 - right
        local extra = if long then 15 else 0
        title.TextWrapped = long
        rect(title, pad + 23, if long then 8 else 13, width - pad - 25 - right, if long then 34 else 21)
        tag.Visible = category.Text ~= ""
        rect(tag, pad, 42 + extra, math.min(inner, bounds(category.Text, category.TextSize).X + 35), 19)
        category.Position = xy(21, 0)
        category.Size = UDim2.new(1, -24, 1, 0)
        local y = (if tag.Visible then 69 else 42) + extra
        desc.Visible = desc.Text ~= ""
        local dh = if desc.Visible then bounds(desc.Text, desc.TextSize, inner - 4).Y + 2 else 0
        rect(desc, pad, y, inner, dh)
        n.header = y + dh + (if desc.Visible then 12 else 6)
        local bodyH = pack(n, math.max(1, inner - 8), 1)
        rect(n.body, pad + 4, n.header + 4, inner - 8, bodyH)
        n.extra = if bodyH > 0 then bodyH + 15 else 0
    end
    listen(n, f.MouseEnter, function()
        if not w.touch then
            n.hover = true
            refresh(n, true)
        end
    end)
    listen(n, f.MouseLeave, function()
        n.hover = false
        refresh(n, true)
    end)
    listen(n, gear.MouseEnter, function()
        n.overGear = true
        refresh(n)
    end)
    listen(n, gear.MouseLeave, function()
        n.overGear = false
        refresh(n)
    end)
    hint(n, f)
    if c.Expanded then
        n:SetExpanded(true, false)
    end
    if n.state == "Disabled" then
        n.disabled = true
    end
    return ready(n)
end
function Page:AddSection(c)
    local spec = table.clone(opts(c))
    spec.FullWidth = true
    return self:AddCard(spec)
end
function Page:GetCards()
    return table.clone(self.children)
end
local function grid(page)
    local w = page.win
    local gap = w.t.Spacing.Gutter
    local width = w.gridWidth - 5
    local two = w.two
    local col = math.floor((width - gap) / 2)
    local visible = {}
    for _, c in page.children do
        c.gui.Visible = c.visible and c.match ~= false
        if c.gui.Visible then
            table.insert(visible, c)
        end
    end
    local ys = { 1, 1 }
    local lane = 1
    local function put(c)
        local wide = c.spanning or not two
        local size = if wide then width else col
        c.measure(size)
        local y = if wide then math.max(ys[1], ys[2]) else ys[lane]
        local h = c.header + math.ceil(c.amount.Value * c.extra)
        local x = if lane == 2 and not wide then col + gap else 0
        if two and c.spanning and not c.full then
            size = math.round(col + (width - col) * c.amount.Value)
            if c.lastLane == 2 then
                x = width - size
            end
        elseif not wide then
            c.lastLane = lane
        end
        if x ~= c.x or y ~= c.y or size ~= c.w or h ~= c.h then
            rect(c.gui, x, y, size, h)
            c.x = x
            c.y = y
            c.w = size
            c.h = h
        end
        if wide then
            ys[1] = y + h + gap
            ys[2] = ys[1]
            lane = 1
        else
            ys[lane] = y + h + gap
            lane = 3 - lane
        end
    end
    local i = 1
    while i <= #visible do
        local a, b = visible[i], visible[i + 1]
        if two and lane == 1 and not a.spanning and b and b.spanning and b.lastLane == 2 then
            put(b)
            put(a)
            i += 2
        else
            put(a)
            i += 1
        end
    end
    local height = math.max(0, math.max(ys[1], ys[2]) - gap + 8)
    page.surface.Size = xy(width, height)
    page.canvas.CanvasSize = xy(0, height)
    w.empty.Visible = #visible == 0
    w.scrollFade.Visible = height > w.gridHeight + page.canvas.CanvasPosition.Y + 3
    local reveal = page.reveal
    if reveal and not reveal.dead and reveal.open and reveal.amount.Value >= 0.98 then
        local current = page.canvas.CanvasPosition.Y
        local target = math.max(0, math.min(reveal.y - 4, reveal.y + reveal.h - w.gridHeight + 6))
        if reveal.y < current or reveal.y + reveal.h > current + w.gridHeight then
            glide(page, page.canvas, "Page", { CanvasPosition = V(0, target) })
        end
        page.reveal = nil
    end
end

-- Page selection, navigation and search are views of the same tree.
local function named(parent, id)
    for _, n in parent.children do
        if n.name == id or n == id then
            return n
        end
    end
end
local function eligible(n)
    return n and not n.dead and n.visible and not n.disabled and n.match ~= false
end
local function selectPage(w, tab, page)
    if not eligible(tab) or (page and not eligible(page)) then
        return false
    end
    close(w)
    finish(w, true)
    if w.capture then
        w.capture:CancelCapture()
    end
    if w.active and not w.active.dead then
        release(w.active)
    end
    if w.dead or tab.dead or (page and page.dead) then
        return false
    end
    w.selected = tab
    if page then
        tab.selected = page
    end
    w.showDrawer(false)
    w.layout(true)
    return true
end
function Tab:Select()
    return selectPage(self.win, self)
end
function Page:Select()
    return selectPage(self.win, self.parent, self)
end
function Tab:IsSelected()
    return self.win.selected == self
end
function Page:IsSelected()
    return self.win.active == self
end
function Tab:GetSubTab(k)
    return named(self, k)
end
function Window:GetTab(k)
    return named(self, k)
end
Tab.GetSubTabs = Page.GetCards
Window.GetTabs = Page.GetCards
function Window:SelectTab(k)
    local tab = named(self, k)
    if tab then
        return tab:Select()
    end
    return false
end
function Window:GetSelectedTab()
    return self.selected
end
function Window:GetSelectedSubTab()
    return self.active
end
function Tab:AddSubTab(config)
    local c = opts(config)
    local w = self.win
    local t = w.t
    local tabButton = hit(w.strip, "Subpage")
    local n = make(self, "SubTab", Page, c, tabButton)
    n.page = n
    n.multiple = c.MultipleExpanded == true
    n.caption = text(tabButton, n.name, 12, t.TextSecondary, X.Center)
    n.canvas = scroll(w.grid)
    n.canvas.Visible = false
    n.surface = box(n.canvas, "Lanes")
    n.cleanup = function()
        n.canvas:Destroy()
    end
    n.flow = function()
        grid(n)
    end
    action(n, tabButton, function()
        n:Select()
    end)
    listen(n, n.canvas:GetPropertyChangedSignal("CanvasPosition"), function()
        if w.popup and owned(w.popup.owner, n) then
            close(w)
        end
        if w.active == n then
            w.scrollFade.Visible = n.canvas.CanvasSize.Y.Offset > w.gridHeight + n.canvas.CanvasPosition.Y + 3
        end
        n.canvas.ScrollBarImageTransparency = 0.12
        later(n, "idle", 0.55, function()
            n.canvas.ScrollBarImageTransparency = 0.62
        end)
    end)
    listen(n, n.canvas.InputBegan, function(i)
        if pointer(i) then
            stop(n, n.canvas)
            n.reveal = nil
        end
    end)
    return n
end
function Tab:AddCard(c)
    return (self.children[1] or self:AddSubTab("General")):AddCard(c)
end
function Window:AddTab(config)
    local c = opts(config)
    local t = self.t
    local b = hit(self.rail, "Orbit")
    local n = make(self, "Tab", Tab, c, b)
    n.desc = str(c.Subtitle or c.Description)
    n.badge = str(c.Badge)
    n.caption = text(b, "", 13, t.TextSecondary, X.Right)
    n.drawIcon = glyph(b, 15)
    n.drawIcon(if n.icon == "" then "target" else n.icon, t.TextSecondary, 0, 0)
    n.side = round(hit(self.drawerList, "Route"), 15)
    n.sideLabel = text(n.side, "", 14, t.TextSecondary)
    n.sideIcon = glyph(n.side, 15)
    n.cleanup = function()
        n.side:Destroy()
    end
    action(n, b, function()
        n:Select()
    end)
    action(n, n.side, function()
        n:Select()
    end)
    return n
end
local function filter(w)
    local words = {}
    for word in w.query:lower():gmatch("%S+") do
        table.insert(words, word)
    end
    local searching = #words > 0
    local function index(n)
        return table
            .concat({ n.name, n.desc, n.alias, n.category or "", n.warnTag or "", n.warnText or "" }, " ")
            :lower()
    end
    local function matches(s)
        for _, word in words do
            if not s:find(word, 1, true) then
                return false
            end
        end
        return true
    end
    local function context(n)
        return n.visible and not n.disabled
    end
    local function choose(p)
        if eligible(p.selected) then
            return
        end
        p.selected = nil
        for _, node in p.children do
            if eligible(node) then
                p.selected = node
                break
            end
        end
    end
    sort(w)
    local count = 0
    for _, tab in w.children do
        sort(tab)
        tab.match = not searching
        for _, page in tab.children do
            sort(page)
            page.match = not searching
            local path = if searching then index(tab) .. " " .. index(page) .. " " else ""
            for _, card in page.children do
                local found, detail = not searching, false
                if searching and card.visible then
                    local label = path .. index(card)
                    found = matches(label)
                    local function find(n)
                        for _, child in n.children do
                            if child.visible and (matches(label .. " " .. index(child)) or find(child)) then
                                return true
                            end
                        end
                        return false
                    end
                    if not found then
                        detail = find(card)
                        found = detail
                    end
                end
                card.match = found
                card.context = detail
                if card.expandable then
                    showDetails(card, card.expanded or detail, false)
                end
                if found and card.visible then
                    page.match = true
                    tab.match = true
                    if context(tab) and context(page) then
                        count += 1
                    end
                end
            end
        end
        choose(tab)
    end
    choose(w)
    local previous = w.active
    w.active = w.selected and w.selected.selected
    if previous and previous ~= w.active and not previous.dead then
        previous.canvas.Visible = false
    end
    w.results = count
end
function Window:SetSearch(q)
    if type(q) ~= "string" then
        return false
    end
    if q == self.query then
        return true
    end
    close(self)
    if self.query == "" then
        self.savedTab = self.selected
        for _, tab in self.children do
            tab.saved = tab.selected
            for _, p in tab.children do
                p.savedY = p.canvas.CanvasPosition.Y
            end
        end
    elseif q == "" then
        self.selected = self.savedTab
        self.savedTab = nil
        for _, tab in self.children do
            tab.selected = tab.saved
            tab.saved = nil
        end
    end
    self.query = q
    self.search.Text = q
    self.clear.Visible = q ~= ""
    self.layout()
    for _, tab in self.children do
        for _, p in tab.children do
            p.canvas.CanvasPosition = V(0, if q == "" then p.savedY or 0 else 0)
        end
    end
    return true
end
function Window:GetSearch()
    return self.query
end
local function contrast(c)
    return if c.R * 0.26 + c.G * 0.65 + c.B * 0.09 > 0.54 then rgb(21, 13, 28) else white
end
local function nav(w, animate)
    local t = w.t
    local tabs = {}
    for _, tab in w.children do
        tab.gui.Visible = false
        tab.side.Visible = false
        if tab.visible and tab.match then
            table.insert(tabs, tab)
        end
        for _, page in tab.children do
            page.gui.Visible = false
        end
    end
    local height = w.rail.Size.Y.Offset
    local function curve(y)
        local u = y / height - 0.4
        return w.left * (0.645 + 1.08 * u * u)
    end
    if not w.narrow then
        for i = 1, 32 do
            local y = 4 + (i - 1) * height * 0.88 / 32
            local y2 = y + height * 0.88 / 32 + 0.7
            local x, x2 = curve(y), curve(y2)
            local stroke = w.arc[i]
            if not stroke then
                stroke = segment(w.rail, x, y, x2, y2, 1.32, t.Accent, 1 - 0.52 * math.sin(i * math.pi / 33))
                w.arc[i] = stroke
            end
            stroke.BackgroundColor3 = t.Accent
            stroke.Rotation = math.deg(math.atan2(y2 - y, x2 - x))
            rect(stroke, (x + x2) / 2, (y + y2) / 2, (V(x, y) - V(x2, y2)).Magnitude, 1.2)
        end
    end
    local active = table.find(tabs, w.selected) or 1
    local cyclic = #tabs >= 6
    local step = math.min(62, height * 0.14)
    w.pill.Visible = w.selected ~= nil
    w.dash.Visible = w.pill.Visible
    for i, tab in tabs do
        local title = tab.name .. (if tab.badge ~= "" then "  " .. tab.badge else "")
        local id = if tab.icon == "" then "target" else tab.icon
        local chosen = w.selected == tab
        local fg = if tab.disabled then t.TextDisabled elseif chosen then t.TextPrimary else t.TextSecondary
        tab.side.Visible = true
        rect(tab.side, 8, 6 + 48 * (i - 1), 188, 44)
        tab.side.BackgroundColor3 = t.AccentMuted
        tab.side.BackgroundTransparency = if chosen then 0.12 else 1
        tab.sideLabel.Text = title
        tab.sideLabel.TextColor3 = fg
        rect(tab.sideLabel, 42, 0, 138, 44)
        tab.sideIcon(id, fg, 21, 22)
        local slot = if cyclic then (i - active + 2) % #tabs - 2 else i - 3
        if slot <= 3 and not w.narrow then
            local y = 0.4 * height + slot * step
            local x = curve(y) - 31
            local target = xy(0, y - 22)
            local prev = tab.pos
            tab.pos = V(x, y)
            tab.gui.Size = xy(x + 22, 44)
            tab.gui.Visible = true
            local moves = animate and prev and math.abs(prev.Y - y) < step * 3.25
            glide(tab, tab.gui, moves and "Page", { Position = target })
            tab.caption.Text = title
            tab.caption.TextColor3 = fg
            rect(tab.caption, 2, 0, x - (if chosen then 33 else 27), 44)
            tab.drawIcon(id, if chosen then contrast(t.Accent) else fg, x, 22)
            if chosen then
                w.pill.BackgroundColor3 = t.Accent
                w.dash.BackgroundColor3 = t.Accent
                if cyclic and moves then
                    w.pill.Position = xy(prev.X - 22, prev.Y - 16.5)
                    w.dash.Position = xy(x + 21, y - 2)
                end
                glide(w, w.pill, animate and "Page", { Position = xy(x - 22, y - 16.5) })
                glide(w, w.dash, animate and "Page", { Position = xy(x + 24, y - 2) })
            end
        end
    end
    w.drawerList.CanvasSize = xy(0, #tabs * 48 + 10)
    local x, selection = 0, nil
    local h = if w.touch then 44 else 32
    if w.selected then
        for _, page in w.selected.children do
            if page.visible and page.match then
                local width = math.max(48, bounds(page.name, 12).X + 25)
                page.gui.Visible = true
                rect(page.gui, x, 0, width, h)
                page.caption.Text = page.name
                page.caption.TextColor3 = if page.disabled
                    then t.TextDisabled
                    elseif w.active == page then contrast(t.AccentMuted)
                    else t.TextSecondary
                if w.active == page then
                    selection = { x, width }
                end
                x += width + 3
            end
        end
    end
    local space = math.min(x, if w.stack then w.gridWidth else w.gridWidth * 0.49)
    rect(
        w.strip,
        if w.stack then 0 else w.gridWidth - space,
        if w.stack and w.heading.Visible then 49 else (if w.heading.Visible then 33 - h / 2 else 0),
        space,
        h
    )
    w.strip.CanvasSize = xy(x, 0)
    w.strip.Visible = x > 0
    w.chip.Visible = selection ~= nil
    w.chip.BackgroundColor3 = t.AccentMuted
    if selection then
        local sx, width = selection[1], selection[2]
        glide(w, w.chip, animate and "Page", { Position = xy(sx, (h - 23) / 2), Size = xy(width, 23) })
        local start = w.strip.CanvasPosition.X
        if start > sx or start + space < sx + width then
            w.strip.CanvasPosition = V(math.max(0, math.min(sx, sx + width - space)), 0)
        end
    end
    local left = if w.stack then w.gridWidth else math.max(20, w.gridWidth - space - 6)
    rect(w.heading, 0, 13, left, 26)
    rect(w.subtitle, 0, 37, left, 18)
    w.heading.Text = if w.selected then w.selected.name else w.name
    w.crumb.Text = w.breadcrumb .. "   /     " .. w.heading.Text
    w.subtitle.Text = if w.query ~= ""
        then w.results .. " matching modules"
        elseif w.selected then w.selected.desc
        else ""
end
local function layout(w, animate)
    if w.dead or w.busy then
        return
    end
    w.busy = true
    filter(w)
    nav(w, animate)
    if w.active and w.active.rev ~= w.rev then
        w.active.rev = w.rev
        walk(w.active, function(o)
            refresh(o)
        end)
    end
    w.empty.Text = if w.query ~= "" then "No results. Try a different search." else "No modules here yet."
    w.empty.Visible = not w.active
    w.scrollFade.Visible = false
    if w.active then
        local page = w.active
        page.canvas.Visible = true
        page.canvas.ScrollBarImageColor3 = w.t.Accent
        page.flow()
        if animate then
            page.surface.Position = xy(-6, 4)
            glide(page, page.surface, "Page", { Position = xy(0, 0) })
            w.veil.BackgroundTransparency = 0.38
            glide(w, w.veil, "Page", { BackgroundTransparency = 1 })
        end
    end
    w.busy = false
end
local function resolve(spec, view)
    if typeof(spec) == "Vector2" and num(spec.X) and num(spec.Y) then
        return spec
    end
    if typeof(spec) == "UDim2" then
        local x, y = spec.X, spec.Y
        local a, b = x.Scale * view.X + x.Offset, y.Scale * view.Y + y.Offset
        if num(a) and num(b) then
            return V(a, b)
        end
    end
end
local function moveTo(w, pos)
    local space = w.view - w.size * w.scale
    w.position = V(math.clamp(pos.X, 0, math.max(0, space.X)), math.clamp(pos.Y, 0, math.max(0, space.Y)))
    w.frame.Position = xy(w.position.X, w.position.Y)
end
local function fit(w)
    local screen = w.viewport.AbsoluteSize
    if screen.X < 1 or screen.Y < 1 then
        screen = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else V(1280, 720)
    end
    if input.OnScreenKeyboardVisible then
        local y = input.OnScreenKeyboardPosition.Y
            - w.viewport.AbsolutePosition.Y
            - game:GetService("GuiService"):GetGuiInset().Y
        if y > 130 then
            screen = V(screen.X, math.min(y, screen.Y))
        end
    end
    w.view = screen
    local t = w.t
    local touch = w.touch
    w.portrait = screen.Y > screen.X and screen.X < 700
    local req = resolve(w.spec, screen) or V(782, if w.portrait then 680 else 522)
    local width = math.floor(math.min(math.max(270, req.X), math.max(160, (screen.X - 12) / w.scale)))
    local height = math.floor(math.min(math.max(240, req.Y), math.max(110, (screen.Y - 12) / w.scale)))
    w.size = V(width, height)
    w.zoom.Scale = w.scale
    w.frame.Size = xy(width, height)
    moveTo(w, resolve(w.posSpec, screen) or (screen - w.size * w.scale) / 2)
    w.narrow = width < 692 or height < 398 or w.portrait
    w.stack = width < 550 or w.portrait
    local split = width < 495
    local head = if touch then 44 else 40
    local header = head + (if split then (if touch then 44 else 33) else 0)
    local foot = if w.footerOn then (if touch then 44 else 38) else 0
    local pageH = if w.stack then (if touch then 94 else 83) else 68
    if height - header - foot - pageH < 90 then
        foot = 0
    end
    if height - header - pageH < 65 then
        pageH = math.min(pageH, 44)
    end
    local left = if w.narrow then 12 else math.min(t.Spacing.Rail, width * 0.285)
    local gw = width - left - (if w.narrow then 12 else 14)
    w.gridWidth = gw
    w.left = left
    w.gridHeight = math.max(1, height - header - foot - pageH)
    w.two = not w.portrait and gw >= (if touch then 540 else 460)
    rect(w.top, 0, 0, width, header)
    rect(w.bottom, 0, height - foot, width, foot)
    w.bottom.Visible = foot > 0
    rect(w.rail, 0, header, left, math.max(1, height - header - foot))
    w.rail.Visible = not w.narrow
    rect(w.head, left, header, gw, pageH)
    rect(w.grid, left, header + pageH, gw, w.gridHeight)
    w.heading.Visible = pageH > 45
    w.subtitle.Visible = pageH > 45
    local start = if w.narrow then 51 else 24
    w.menu.Visible = w.narrow
    rect(w.menu, 3, 0, 44, head)
    w.menuIcon("menu", t.TextPrimary, 21, head / 2)
    local utility = if touch then 44 else 33
    local endX = width - (if touch then 2 else 13)
    for i, b in w.tools do
        rect(b, endX - i * utility, 0, utility, head)
    end
    local sw = if split then width - 24 else math.min(196, width * 0.31)
    local sx = if split then 12 else endX - 2 * utility - sw - 6
    local sy = if split then head else 0
    local stopAt = if split then endX - 2 * utility else sx
    rect(w.grab, start - 4, 0, stopAt - start + 2, head)
    rect(w.crumb, 4, 0, stopAt - start - 5, head)
    rect(w.recess, sx, sy + (head - 26) / 2, sw, 26)
    local clearWidth = if touch then 44 else 25
    rect(w.search, 24, (26 - head) / 2, sw - 24 - clearWidth, head)
    rect(w.clear, sw - clearWidth, (26 - head) / 2, clearWidth, head)
    rect(w.linkBar, if w.narrow then 8 else 24, 0, width - (if w.narrow then 67 else 91), foot)
    rect(w.version, width - 69, 0, 57, foot)
    rect(w.resize, width - 22, height - 22, 22, 22)
    w.resize.Visible = w.resizable
    if not w.narrow then
        w.showDrawer(false)
    end
    if w.dialog and (w.dialog.width > screen.X or w.dialog.height > screen.Y) then
        w.dialog:Close()
    end
    w.layout()
    if w.popup then
        if w.popup.width > screen.X - 12 or w.popup.height > screen.Y - 10 then
            close(w)
        else
            place(w.popup, true)
        end
    end
    local focused = input:GetFocusedTextBox()
    if focused and w.active and focused:IsDescendantOf(w.active.canvas) then
        local page = w.active
        later(page, "keyboard", nil, function()
            local viewport = page.canvas
            local offset = focused.AbsolutePosition.Y - viewport.AbsolutePosition.Y
            local overflow = offset + focused.AbsoluteSize.Y - viewport.AbsoluteSize.Y + 8
            if overflow > 0 then
                viewport.CanvasPosition = viewport.CanvasPosition + V(0, overflow)
            end
        end)
    end
end
function Window:SetSize(v)
    if not resolve(v, self.view) then
        return false
    end
    self.spec = v
    fit(self)
    return true
end
function Window:GetSize()
    return self.size
end
function Window:SetPosition(v)
    local p = resolve(v, self.view)
    if not p then
        return false
    end
    self.posSpec = v
    moveTo(self, p)
    return true
end
function Window:GetPosition()
    return self.position
end
function Window:SetScale(s)
    if not num(s) or s < 0.5 or s > 2 then
        return false
    end
    self.scale = s
    fit(self)
    return true
end
function Window:GetScale()
    return self.scale
end
function Window:SetAnimationSpeed(s)
    if not num(s) or s < 0 or s > 12 then
        return false
    end
    self.speed = s
    return true
end
function Window:GetAnimationSpeed()
    return self.speed
end
function Window:SetResizable(v)
    if type(v) ~= "boolean" then
        return false
    end
    self.resizable = v
    self.resize.Visible = v
    return true
end
function Window:SetDraggable(v)
    if type(v) ~= "boolean" then
        return false
    end
    self.draggable = v
    return true
end
function Window:SetVisible(v)
    if type(v) ~= "boolean" then
        return false
    end
    if not v then
        release(self)
        if self.dead then
            return false
        end
        self.showDrawer(false)
        if self.dialog then
            self.dialog:Close()
        end
    end
    self.visible = v
    self.gui.Enabled = v
    if v then
        fit(self)
    end
    return true
end
function Window:Show()
    return self:SetVisible(true)
end
function Window:Hide()
    return self:SetVisible(false)
end
function Window:Toggle()
    return self:SetVisible(not self.visible)
end
function Window:SetVersion(v)
    if type(v) ~= "string" then
        return false
    end
    self.version.Text = v
    return true
end
function Window:SetFooterVisible(v)
    if type(v) ~= "boolean" then
        return false
    end
    self.footerOn = v
    fit(self)
    return true
end
function Window:SetFooterLinks(links)
    links = links or {}
    if not arr(links) then
        return false
    end
    for _, item in links do
        if typeof(item) ~= "table" or type(item.Name) ~= "string" then
            return false
        end
    end
    if self.linkScope then
        dispose(self.linkScope)
    end
    local bag = scope()
    bag.win = self
    bag.gui = box(self.linkBar, "Actions")
    self.linkScope = bag
    local x = 0
    local t = self.t
    for _, item in links do
        local width = math.max(44, bounds(item.Name, 12).X + 33)
        local b = hit(bag.gui, "Link")
        b.Size = UDim2.new(0, width, 1, 0)
        b.Position = xy(x, 0)
        local label = text(b, item.Name, 12, t.TextSecondary)
        label.Position = xy(20, 0)
        label.Size = UDim2.new(1, -20, 1, 0)
        local icon, root = glyph(b, 11)
        root.Position = UDim2.new(0, 7, 0.5, 0)
        icon(item.Icon or item.Name, t.TextSecondary)
        listen(bag, b.MouseEnter, function()
            glide(bag, label, "Hover", { TextColor3 = t.TextPrimary })
        end)
        listen(bag, b.MouseLeave, function()
            glide(bag, label, "Hover", { TextColor3 = t.TextSecondary })
        end)
        action(bag, b, function()
            call(item.Callback, self)
        end)
        x += width + (if self.touch then 3 else 18)
    end
    bag.gui.Size = UDim2.new(0, x, 1, 0)
    self.linkBar.CanvasSize = xy(x, 0)
    return true
end
local function recolor(t, a)
    t.Accent = a
    t.AccentBright = a:Lerp(white, 0.05)
    t.AccentMuted = a:Lerp(black, 0.26)
    t.AccentStripe = a:Lerp(black, 0.14)
end
function Window:GetAccent()
    return self.t.Accent
end
function Window:SetAccent(c)
    if typeof(c) ~= "Color3" then
        return false
    end
    recolor(self.t, c)
    self.focusLine.Color = c
    self.drawerList.ScrollBarImageColor3 = c
    self.rev += 1
    if self.active and not self.active.dead then
        self.active.rev = self.rev
        walk(self.active, function(n)
            refresh(n)
        end)
    end
    nav(self, false)
    if self.active and not self.active.dead then
        self.active.canvas.ScrollBarImageColor3 = c
    end
    if self.popup and self.popup.update then
        self.popup.update()
    end
    return true
end
function Window:GetFlags()
    local data = {}
    for k, n in self.flags do
        data[k] = n:GetValue()
    end
    return data
end
function Window:GetFlag(k)
    if self.flags[k] then
        return self.flags[k]:GetValue()
    end
end
function Window:SetFlag(k, v, s)
    if self.flags[k] then
        return self.flags[k]:SetValue(v, s)
    end
    return false
end
local function encode(v)
    if typeof(v) == "Color3" then
        return { rgb = { v.R, v.G, v.B } }
    end
    if typeof(v) == "EnumItem" then
        return { enum = tostring(v.EnumType):gsub("^Enum%.", ""), key = v.Name }
    end
    if typeof(v) == "table" then
        local a = {}
        for k, x in v do
            a[k] = encode(x)
        end
        return a
    end
    return v
end
local function decode(v, depth)
    assert(depth < 9)
    if typeof(v) ~= "table" then
        return v
    end
    if v.rgb then
        local a = v.rgb
        assert(unit(a[1]) and unit(a[2]) and unit(a[3]))
        return Color3.new(a[1], a[2], a[3])
    end
    if v.enum then
        return Enum[v.enum][v.key]
    end
    local a = {}
    for k, x in v do
        a[k] = decode(x, depth + 1)
    end
    return a
end
function Window:ExportConfig(asJSON)
    local data = { version = 1, flags = encode(self:GetFlags()) }
    if asJSON then
        return json:JSONEncode(data)
    end
    return data
end
function Window:ImportConfig(data, options)
    local ok, items = pcall(function()
        local raw = if type(data) == "string" then json:JSONDecode(data) else data
        assert(typeof(raw) == "table")
        local jobs = {}
        for k, x in raw.flags or raw do
            local n = self.flags[k]
            if n then
                local v = decode(x, 0)
                assert(n.validate(v) ~= nil, "invalid flag " .. k)
                table.insert(jobs, { n, v })
            end
        end
        return jobs
    end)
    if not ok then
        return reject(self, "invalid configuration")
    end
    for _, job in items do
        job[1]:SetValue(job[2], opts(options).Silent == true)
    end
    return true
end
-- Transient owners never parent popups below a clipping scrolling frame.
local function stack(w)
    local y = 10
    for i, n in w.notes do
        local h = n.gui.Size.Y.Offset
        local shown = i <= 4 and y + h < w.view.Y
        n.gui.Visible = shown
        if shown then
            glide(n, n.gui, "Slide", { Position = xy(w.view.X - n.gui.Size.X.Offset - 10, y) })
            y += h + 7
            if not n.jobs.expire then
                later(n, "expire", n.duration, function()
                    n:Close()
                end)
            end
        end
    end
end
function Window:Notify(raw)
    local c = opts(raw)
    local t = self.t
    local n = scope()
    n.win = self
    local width = math.min(274, self.view.X - 20)
    local msg = str(c.Content or c.Description or c.Text)
    local height = math.min(self.view.Y - 25, if msg == "" then 38 else 37 + bounds(msg, 12, width - 28).Y + 8)
    n.gui = rect(box(self.viewport, "Toast", t.Popup, 9, 0.03, 55), self.view.X, 10, width, height)
    local col = if typeof(t[c.State]) == "Color3" then t[c.State] else t.Accent
    rect(box(n.gui, "Accent", col, 2), 6, 10, 3, height - 20)
    rect(text(n.gui, str(c.Title or c.Name or self.name), 13, t.TextPrimary, nil, true), 16, 6, width - 26, 24)
    if msg ~= "" then
        rect(text(n.gui, msg, 12, t.TextSecondary), 16, 30, width - 28, height - 35).TextWrapped = true
    end
    n.duration = if num(c.Duration) then math.max(0.1, c.Duration) else 3.4
    function n:Close()
        if self.dead then
            return false
        end
        remove(self.win.notes, self)
        dispose(self)
        stack(self.win)
        return true
    end
    n.Destroy = n.Close
    table.insert(self.notes, n)
    stack(self)
    return n
end
function Window:CreateDialog(raw)
    local c = opts(raw)
    local t = self.t
    release(self)
    self.showDrawer(false)
    if self.dialog then
        self.dialog:Close()
    end
    local d = scope()
    d.win = self
    self.dialog = d
    d.gui = box(self.viewport, "Modal", black, nil, 0.5, 70)
    d.gui.Active = true
    function d:Close()
        if self.dead then
            return false
        end
        self.win.dialog = nil
        dispose(self)
        return true
    end
    d.Destroy = d.Close
    local width = math.min(328, self.view.X - 20)
    local body = str(c.Content or c.Description or c.Text)
    local h = math.min(self.view.Y - 16, bounds(body, 13, width - 32).Y + 108)
    d.width = width
    d.height = h
    local panel = box(d.gui, "Dialog", t.Popup, 11, 0, 2)
    panel.AnchorPoint = V(0.5, 0.5)
    rect(panel, self.view.X / 2, self.view.Y / 2 + 8, width, h)
    glide(d, panel, "Float", { Position = UDim2.fromScale(0.5, 0.5) })
    rect(text(panel, str(c.Title or c.Name), 16, t.TextPrimary, nil, true), 16, 10, width - 32, 25)
    local bodyScroll = rect(scroll(panel), 16, 38, width - 32, h - 99)
    local bh = bounds(body, 13, width - 38).Y + 4
    bodyScroll.CanvasSize = xy(0, bh)
    rect(text(bodyScroll, body, 13, t.TextSecondary), 0, 0, width - 38, bh).TextWrapped = true
    local buttons = if arr(c.Buttons) and #c.Buttons > 0 then c.Buttons else { { Name = "OK" } }
    local bar = rect(scroll(panel, true), 12, h - 54, width - 24, 44)
    local bw = math.max(72, (width - 24) / #buttons)
    bar.CanvasSize = xy(#buttons * bw, 0)
    for i, btn in buttons do
        local b = rect(round(hit(bar, "Response"), 7), (i - 1) * bw, 0, bw - 5, 44)
        b.BackgroundTransparency = 0.04
        b.BackgroundColor3 = if i == 1 then t.AccentMuted else t.CardHover
        text(b, str(btn.Name or btn.Text), 13, t.TextPrimary, X.Center)
        local function choose()
            if d:Close() then
                call(btn.Callback, self)
            end
        end
        if i == 1 then
            d.accept = choose
        end
        action(d, b, choose)
    end
    return d
end
function Window:CreateContextMenu(anchor, items)
    local g = if typeof(anchor) == "Instance" then anchor else anchor:GetInstance()
    if not g or not arr(items) then
        return false
    end
    local h = if self.touch then 44 else 29
    local p = portal(self, g, 182, 8 + h * #items)
    if not p then
        return false
    end
    local list = rect(scroll(p.gui), 4, 4, p.width - 8, p.height - 8)
    list.CanvasSize = xy(0, #items * h)
    for i, item in items do
        local b = rect(hit(list, "Command"), 0, (i - 1) * h, p.width - 10, h)
        local l = text(b, "  " .. str(item.Name or item.Text), 13, self.t.TextPrimary)
        listen(p, b.MouseEnter, function()
            l.TextColor3 = self.t.Accent
        end)
        listen(p, b.MouseLeave, function()
            l.TextColor3 = self.t.TextPrimary
        end)
        action(p, b, function()
            close(self)
            call(item.Callback, anchor)
        end)
    end
    function p:Close()
        if self.win.popup == self then
            close(self.win)
        end
    end
    p.Destroy = p.Close
    return p
end
Window.ContextMenu = Window.CreateContextMenu
local function route(w)
    local function releaseKeys()
        for k in w.keys do
            if k.down then
                k.down = false
                emit(k, "trigger", false)
            end
        end
    end
    listen(w, input.WindowFocusReleased, function()
        finish(w, true)
        releaseKeys()
        close(w)
    end)
    listen(w, input.TextBoxFocused, releaseKeys)
    listen(w, input.InputChanged, function(i)
        local d = w.drag
        if
            not d
            or (d.touch and i ~= d.input)
            or (not d.touch and i.UserInputType ~= Enum.UserInputType.MouseMovement)
        then
            return
        end
        local pos = point(i)
        local delta = pos - d.start
        if not d.started then
            if delta.Magnitude < 6 then
                return
            end
            if d.axis == "x" and math.abs(delta.Y) > math.abs(delta.X) then
                finish(w, true)
                return
            end
            d.started = true
            if d.scroll then
                d.was = d.scroll.ScrollingEnabled
                d.scroll.ScrollingEnabled = false
            end
            if d.onStart then
                d.onStart()
            end
        end
        if w.drag == d then
            d.move(pos)
        end
    end)
    listen(w, input.InputEnded, function(i)
        local d = w.drag
        if d and (d.input == i or (not d.touch and i.UserInputType == Enum.UserInputType.MouseButton1)) then
            finish(w, i.UserInputState == Enum.UserInputState.Cancel, point(i))
        end
        if w.dead then
            return
        end
        for k in w.keys do
            if k.down and (i.KeyCode == k.heldKey or i.UserInputType == k.heldKey) then
                k.down = false
                emit(k, "trigger", false)
            end
        end
    end)
    listen(w, input.InputBegan, function(i, processed)
        if not w.visible or w.disabled then
            return
        end
        w.suppress = nil
        local key = i.KeyCode
        local focused = input:GetFocusedTextBox()
        if w.dialog then
            if key == Enum.KeyCode.Escape then
                w.dialog:Close()
            elseif not focused and key == Enum.KeyCode.Return then
                w.dialog.accept()
            end
            return
        end
        if w.capture then
            local k = w.capture
            if key == Enum.KeyCode.Escape then
                k:CancelCapture()
            elseif
                i.UserInputType == Enum.UserInputType.Touch
                and not (inside(point(i), k.anchor) or (w.popup and inside(point(i), w.popup.gui)))
            then
                k:CancelCapture()
            elseif not focused and i.UserInputType ~= Enum.UserInputType.Touch then
                local code = if key == Enum.KeyCode.Unknown then i.UserInputType else key
                if keyValid(code) then
                    w.suppress = i
                    k:CancelCapture()
                    k:SetKey(code)
                end
            end
            return
        end
        if w.popup then
            if key == Enum.KeyCode.Escape then
                close(w)
            elseif pointer(i) and not inside(point(i), w.popup.gui) and not inside(point(i), w.popup.anchor) then
                close(w)
            end
            return
        end
        if w.drawerOpen then
            if key == Enum.KeyCode.Escape then
                w.showDrawer(false)
            end
            return
        end
        if focused or processed or w.drag then
            return
        end
        for k in w.keys do
            if valid(k) and k.v.Key ~= Enum.KeyCode.Unknown and (key == k.v.Key or i.UserInputType == k.v.Key) then
                if k.v.Mode == "Toggle" then
                    k.latched = not k.latched
                    emit(k, "trigger", k.latched)
                else
                    k.down = true
                    k.heldKey = k.v.Key
                    emit(k, "trigger", true)
                end
            end
        end
    end)
    take(w, w.grab, function(origin)
        if not w.draggable then
            return
        end
        local start = w.position
        return function(pos)
            moveTo(w, start + (pos - origin))
            w.posSpec = w.position
        end
    end, "move")
    take(w, w.resize, function(origin)
        if not w.resizable then
            return
        end
        local start = w.size
        w.posSpec = w.position
        return function(pos)
            w:SetSize(start + (pos - origin) / w.scale)
        end
    end, "move")
end
local function chrome(w, c)
    local t = w.t
    w.viewport = box(w.gui, "SafeArea")
    w.frame = box(w.viewport, "Transform")
    w.zoom = create("UIScale", w.frame, { Scale = w.scale })
    local depth = box(w.frame, "Depth", black, 16, 0.77)
    depth.Position = xy(-5, 3)
    depth.Size = UDim2.new(1, 10, 1, 7)
    local shell = box(w.frame, "Astra", t.Background, t.Radius.Shell, 0.16, 2)
    shell.ClipsDescendants = true
    shell.Active = true
    edge(shell, t.Stroke, 0.66)
    local light = box(shell, "Smoke", t.BackgroundTranslucent, t.Radius.Shell)
    fade(light, 15, { 0.98, 0.95, 0.61, 0.79, 0.36, 0.52, 0.64, 0.81, 0.9, 1 })
    local crown = box(shell, "Skylight", t.BackgroundTranslucent, 12)
    fade(crown, 87, { 0.78, 0.95, 1, 1, 1 })
    local lower = box(shell, "Ambient", t.Sidebar, 12)
    fade(lower, 141, { 1, 1, 1, 0.95, 0.71, 0.85, 0.61 })
    local shade = box(shell, "RailTint", t.Sidebar, t.Radius.Shell)
    shade.Size = UDim2.fromScale(0.4, 1)
    fade(shade, 0, { 0.25, 0.48, 1 })
    w.rail = box(shell, "Orbit", nil, nil, nil, 2)
    w.arc = {}
    w.pill = rect(box(w.rail, "Capsule", t.Accent, 18, 0, 2), 0, 0, 44, 33)
    w.dash = rect(box(w.rail, "Dash", t.Accent, 4, 0, 2), 0, 0, 15, 5)
    w.top = box(shell, "Chrome", t.Background, 9, 0.47, 6)
    w.grab = box(w.top, "Drag")
    w.grab.Active = true
    w.crumb = text(w.grab, "", 12, t.TextPrimary)
    w.recess = box(w.top, "Omnibox", t.Background, 14, 0.24, 3)
    w.focusLine = edge(w.recess, t.Accent, 1)
    glyph(w.recess, 11)("search", t.TextSecondary, 12, 13)
    w.search = field(w.recess, 12, t, "Search everything...")
    w.clear = hit(w.recess, "Clear", 5)
    w.clear.Visible = false
    text(w.clear, "×", 16, t.TextSecondary, X.Center)
    action(w, w.clear, function()
        w:SetSearch("")
    end)
    listen(w, w.search:GetPropertyChangedSignal("Text"), function()
        w:SetSearch(w.search.Text)
    end)
    listen(w, w.search.Focused, function()
        w.focusLine.Transparency = 0.44
    end)
    listen(w, w.search.FocusLost, function()
        w.focusLine.Transparency = 1
    end)
    w.tools = {}
    for i, id in { "info", "bell" } do
        local b = hit(w.top, id)
        table.insert(w.tools, b)
        local well = box(b, "Disc", t.Background, 15, 0.24)
        well.Size = xy(25, 25)
        well.AnchorPoint = V(0.5, 0.5)
        well.Position = UDim2.fromScale(0.5, 0.5)
        glyph(well, 11)(id, t.TextPrimary, 12.5, 12.5)
        action(w, b, function()
            local f = if i == 1 then c.OnInfo else c.OnNotifications
            if f then
                call(f, w)
            elseif i == 1 then
                w:CreateDialog({
                    Title = w.name,
                    Content = "Search across pages, or open a module with its settings icon.",
                })
            else
                w:Notify({ Title = "Notifications", Content = "No pending alerts." })
            end
        end)
    end
    w.head = box(shell, "Heading", nil, nil, nil, 3)
    w.heading = text(w.head, w.name, t.Typography.Heading, t.TextPrimary, nil, false)
    w.subtitle = text(w.head, "", 12, t.TextSecondary)
    w.strip = scroll(w.head, true)
    w.strip.ZIndex = 3
    w.chip = box(w.strip, "Active", t.AccentMuted, 13)
    w.grid = box(shell, "Workspace", nil, nil, nil, 3)
    w.grid.ClipsDescendants = true
    local bottomFade = box(w.grid, "Scroll fade", t.Content, nil, 0, 5)
    bottomFade.Size = UDim2.new(1, -5, 0, 13)
    bottomFade.Position = UDim2.new(0, 0, 1, -13)
    fade(bottomFade, 90, { 1, 0.83, 0.26 })
    w.scrollFade = bottomFade
    w.empty = text(w.grid, "", 13, t.TextSecondary, X.Center)
    w.empty.Size = UDim2.new(1, 0, 0, 46)
    w.veil = box(w.grid, "PageFade", t.Content, nil, 1, 6)
    w.bottom = box(shell, "Footer", t.Background, 8, 0.42, 5)
    w.linkBar = scroll(w.bottom, true)
    w.version = text(w.bottom, str(c.Version or "v1.0"), 12, t.TextSecondary, X.Right)
    w.resize = hit(shell, "Resize", 8)
    text(w.resize, "◢", 10, t.TextMuted, X.Center)
    w.menu = hit(w.top, "Browse")
    w.menuIcon = glyph(w.menu, 14)
    local back = hit(shell, "Dismiss", 9)
    back.BackgroundColor3 = black
    back.BackgroundTransparency = 0.52
    back.Visible = false
    w.drawer = box(shell, "Drawer", t.Popup, 9, 0, 10)
    w.drawer.Visible = false
    w.drawer.Active = true
    w.drawer.Size = UDim2.new(0, 204, 1, 0)
    w.drawerList = scroll(w.drawer)
    w.drawerList.ScrollBarImageColor3 = t.Accent
    w.showDrawer = function(on)
        if w.drawerOpen == on then
            return
        end
        w.drawerOpen = on
        back.Visible = on
        if on then
            close(w)
            w.drawer.Visible = true
            w.drawer.Position = xy(-204, 0)
        end
        glide(w, w.drawer, "Slide", { Position = xy(if on then 0 else -204, 0) }, function()
            w.drawer.Visible = on
        end)
    end
    action(w, w.menu, function()
        w.showDrawer(true)
    end)
    listen(w, back.Activated, function()
        w.showDrawer(false)
    end)
end
function UI:Destroy()
    if self.current then
        self.current:Destroy()
    end
end
function UI:GetWindow()
    return self.current
end
function UI:CreateWindow(config: WindowSpec?)
    local c = opts(config)
    local host = c.Parent
    if not host then
        local player = game:GetService("Players").LocalPlayer
        if player then
            host = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 8)
        end
    end
    if typeof(host) ~= "Instance" then
        return nil, "A client GUI host is required"
    end
    self:Destroy()
    local old = host:FindFirstChild("NeonUI")
    if old and old:GetAttribute("AstraRoot") then
        local teardown = old:FindFirstChild("Unmount")
        if teardown then
            pcall(function()
                teardown:Invoke()
            end)
        end
        old:Destroy()
    end
    local gui = create("ScreenGui", nil, {
        Name = "NeonUI",
        ResetOnSpawn = false,
        ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
        SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
        ClipToDeviceSafeArea = true,
        DisplayOrder = c.DisplayOrder or 28,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = c.Visible ~= false,
    })
    gui:SetAttribute("AstraRoot", true)
    local w = make(nil, "Window", Window, c, gui)
    w.name = str(c.Title or "NeonUI")
    w.breadcrumb = str(c.Breadcrumb or "Features")
    w.scale = if num(c.Scale) then math.clamp(c.Scale, 0.5, 2) else 1
    w.speed = if num(c.AnimationSpeed) then math.clamp(c.AnimationSpeed, 0, 12) else 1
    w.touch = if type(c.Touch) == "boolean" then c.Touch else input.TouchEnabled
    w.spec = c.Size
    w.posSpec = c.Position
    w.resizable = c.Resizable == true
    w.draggable = c.Draggable ~= false
    w.flags = {}
    w.rev = 0
    w.keys = {}
    w.notes = {}
    w.query = ""
    w.footerOn = c.FooterVisible ~= false
    w.t = copy(default)
    if w.touch then
        w.t.Typography.Title = 14
        w.t.Typography.Body = 13
        w.t.Typography.Control = 14
    end
    local theme = opts(c.Theme)
    if typeof(theme.Accent) == "Color3" then
        recolor(w.t, theme.Accent)
    end
    for k, v in theme do
        if typeof(v) == "Color3" and typeof(w.t[k]) == "Color3" then
            w.t[k] = v
        elseif typeof(v) == "table" and typeof(w.t[k]) == "table" then
            for id, x in v do
                if num(x) and x >= 0 and w.t[k][id] then
                    w.t[k][id] = math.clamp(
                        x,
                        if k == "Typography" then 8 else 0,
                        if k == "Animation" then 2 elseif k == "Typography" then 30 else 240
                    )
                end
            end
        end
    end
    if typeof(c.Accent) == "Color3" then
        recolor(w.t, c.Accent)
    end
    w.layout = function(anim)
        layout(w, anim)
    end
    w.cleanup = function()
        if self.current == w then
            self.current = nil
        end
        if w.dialog then
            w.dialog:Close()
        end
        while #w.notes > 0 do
            w.notes[1]:Close()
        end
        if w.linkScope then
            dispose(w.linkScope)
        end
    end
    chrome(w, c)
    route(w)
    local removeRoot = create("BindableFunction", gui, { Name = "Unmount" })
    removeRoot.OnInvoke = function()
        -- The new owner destroys the retiring ScreenGui *after* Invoke returns.
        w.gui = nil
        w:Destroy()
        return true
    end
    listen(w, gui.Destroying, function()
        if not w.removing then
            w.gui = nil
            w:Destroy()
        end
    end)
    local ok = pcall(function()
        gui.Parent = host
    end)
    if not ok then
        w:Destroy()
        return nil, "Cannot mount ScreenGui"
    end
    self.current = w
    fit(w)
    w:SetFooterLinks(c.FooterLinks)
    local function resized()
        later(w, "resize", nil, function()
            fit(w)
            stack(w)
        end)
    end
    listen(w, w.viewport:GetPropertyChangedSignal("AbsoluteSize"), resized)
    for _, k in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition" } do
        listen(w, input:GetPropertyChangedSignal(k), resized)
    end
    return w
end
-- Optional UI-only fixture. No gameplay hooks, networking, persistence or auto-run.
function UI:CreateReferenceDemo(config)
    local cfg = table.clone(opts(config))
    if not cfg.FooterLinks then
        cfg.FooterLinks = {}
        for _, name in { "Support", "YouTube", "Discord", "TikTok" } do
            table.insert(cfg.FooterLinks, {
                Name = name,
                Icon = name,
                Callback = function(w)
                    w:Notify({ Title = name, Content = "Sample footer action." })
                end,
            })
        end
    end
    local w, reason = self:CreateWindow(cfg)
    if not w then
        return nil, reason
    end
    local profiles = {}
    for i, name in { "Competitive", "Precision", "Balanced", "Close quarters", "Long range", "Streaming" } do
        profiles[i] = { Name = name, Value = name, Icon = ({ "bolt", "target", "gear", "mouse", "ruler", "eye" })[i] }
    end
    local function pair(c)
        return c:AddInlineGroup({ Columns = 2 })
    end
    local function check(g, name, v)
        return g:AddCheckbox({ Name = name, Default = v == true })
    end
    local function percent(g, name, v, flag)
        return g:AddSlider({ Name = name, Default = v, Suffix = "%", Flag = flag })
    end
    local function limits(c, lo, hi)
        c:AddDivider("Limits")
        local g = pair(c)
        check(g, "Use custom limits")
        check(g, "Use profile defaults", true)
        percent(g, "Minimum distance", lo)
        percent(g, "Maximum distance", hi)
        percent(g, "Near threshold", 60)
        percent(g, "Far threshold", 81)
        check(g, "Clamp to valid range")
        check(g, "Apply range hysteresis")
        check(g, "Scale by distance")
        check(g, "Invert distance test", true)
    end
    local function response(c)
        c:AddDivider("Response")
        local g = pair(c)
        percent(g, "Ramp-in time", 69)
        percent(g, "Ramp-out time", 33)
        percent(g, "Minimum response", 22)
        percent(g, "Maximum response", 33)
        check(g, "Smooth transitions", true)
        check(g, "Keep last stable value")
        percent(g, "Acceleration", 87)
        percent(g, "Deceleration", 42)
    end
    local function binding(c)
        local g = pair(c)
        local bind = g:AddKeybind({ Name = "Activation key", Default = Enum.KeyCode.G })
        check(g, "Respect weapon cooldown", true)
        g:AddSegmentedControl({
            Name = "Activation mode",
            Values = { "Hold", "Toggle" },
            Default = "Hold",
            Callback = function(v)
                bind:SetMode(v)
            end,
        })
        g:AddMultiDropdown({
            Name = "Weapon groups",
            Values = { "Primary", "Secondary", "Other" },
            Default = {
                "Primary",
            },
        })
        c:AddDivider("Activation")
        local a = pair(c)
        check(a, "While activation is held", true)
        check(a, "Reset on release", true)
        percent(a, "Activation delay", 86)
        percent(a, "Release window", 48)
        check(a, "Ignore repeated input", true)
    end
    local function quick(c)
        local g = pair(c)
        g:AddDropdown({
            Name = "Activation mode",
            Values = {
                "Toggle key",
                "Free activation",
                "While aiming",
                "Always active",
                "Before firing",
                "Secondary key",
            },
            Default = "While aiming",
        })
        g:AddMultiDropdown({
            Name = "Active modules",
            Values = { "Aim assistance", "Player overlay", "Movement", "Visuals" },
            Default = { "Aim assistance", "Player overlay", "Movement" },
        })
        check(g, "Prevent repeated actions", true)
        check(g, "Check input state")
        limits(c, 18, 68)
    end
    local function warning(c)
        local g = pair(c)
        check(g, "Prioritize headshots", true)
        g:AddLabel({ Text = "Headshot priority narrows target selection.", Color = default.Warning })
        g:AddDropdown({
            Name = "Engagement rule",
            Values = {
                "Crosshair proximity",
                "Lowest health",
                "Nearest distance",
                "Threat priority",
                "Visible first",
                "Balanced selection",
            },
            Default = "Visible first",
        })
        c:AddDivider("Profile and feedback")
        local a = pair(c)
        check(a, "Validate after switching")
        check(a, "Allow fallback profile")
        percent(a, "Switch threshold", 17)
        percent(a, "Grace period", 85)
        check(a, "Keep compatible settings")
        check(a, "Confirm profile changes")
    end
    local function profile(c)
        local g = pair(c)
        check(g, "Remember last profile", true)
        g:AddDropdown({
            Name = "Active profile",
            Values = profiles,
            Default = "Precision",
            Flag = "Profiles.Current",
        })
        check(g, "Confirm profile reset", true)
        limits(c, 70, 79)
    end
    local function appearance(c)
        local g = pair(c)
        percent(g, "Fade speed", 72, "Visuals.Fade")
        g:AddColorPicker({ Name = "Overlay tint", Default = rgb(245, 6, 105), Flag = "Visuals.Tint" })
        percent(g, "Overlay opacity", 73)
        response(c)
    end
    local function overlay(c)
        local g = pair(c)
        g:AddDropdown({
            Name = "Overlay layout",
            Values = { "Compact", "Detailed", "Minimal" },
            Default = "Compact",
        })
        g:AddMultiDropdown({
            Name = "Player information",
            Values = { "Nickname", "Distance", "Health", "Armor", "Equipment", "View angle" },
            Default = { "Nickname", "Distance", "Health" },
        })
        check(g, "Hide dormant players", true)
        limits(c, 47, 82)
    end
    local function distance(c)
        local g = pair(c)
        percent(g, "Render distance", 13)
        percent(g, "Fade speed", 72)
        check(g, "Render limit", true)
        limits(c, 57, 40)
    end
    local function page(name, icon, desc, second)
        local tab = w:AddTab({ Name = name, Subtitle = desc, Icon = icon })
        return tab:AddSubTab("General"), tab:AddSubTab(second), tab:AddSubTab("Misc")
    end
    local function tile(p, title, category, desc, icon, on, editor)
        local badge = ({
            ["Primary module"] = "filter",
            Filter = "filter",
            Input = "keyboard",
            Range = "ruler",
            Timing = "clock",
            Priority = "trend",
        })[category]
        local c = p:AddCard({
            Name = title,
            Category = category,
            Description = desc,
            Icon = icon,
            CategoryIcon = badge,
            Toggle = true,
            Default = on,
            Expandable = editor ~= nil,
            Warning = editor == warning,
        })
        if editor then
            c:AddDetail(editor)
        end
        return c
    end
    local function key(p)
        tile(p, "Activation binding", "Input", "Assign the key and select Hold or Toggle.", "mouse", true, binding)
    end
    local function misc(p)
        tile(p, "Distance filter", "Filter", "Set the maximum distance for assistance.", "ruler", true, distance)
        tile(p, "Activation binding", "Input", "Assign the key and select Hold or Toggle.", "mouse", true, binding)
        tile(
            p,
            "Release delay",
            "Timing",
            "Set how quickly activation releases after the last matching input.",
            "clock",
            true,
            response
        )
        tile(
            p,
            "Target normalization",
            "Priority",
            "Keep the selection consistent across profile changes.",
            "target",
            false
        )
    end
    local hot, bindings, hotMisc =
        page("Hotkeys", "keyboard", "Configure activation keys and input behavior.", "Bindings")
    tile(hot, "Quick activation", "Activation", "Choose when shortcuts are active.", "keyboard", true, quick)
    tile(hot, "Hold response", "Adaptive", "Adjust how the shortcut responds to held input.", "trend", true, response)
    tile(hot, "Check input state", "Filter", "Choose which inputs count as activation.", "eye", false, quick)
    tile(
        hot,
        "Prefer primary binding",
        "Priority",
        "Choose which input has priority when multiple bindings match.",
        "keyboard",
        true,
        binding
    )
    tile(hot, "Activation threshold", "Range", "Set the threshold for holding input.", "ruler", true, distance)
    key(hot)
    tile(hot, "Key repeat", "Input", "Allow a shortcut to repeat while held.", "keyboard", false)
    tile(hot, "Chord window", "Timing", "Set the time between combined inputs.", "clock", true, response)
    key(bindings)
    misc(hotMisc)
    local aim, targeting, aimMisc = page("Aimbot", "target", "Targeting and aim assistance.", "Targeting")
    tile(
        aim,
        "Aim assistance",
        "Primary module",
        "Choose the active profile and activation behavior.",
        "target",
        true,
        quick
    )
    key(aim)
    tile(targeting, "Target priority", "Priority", "Choose a priority for the current profile.", "eye", true, quick)
    misc(aimMisc)
    local trigger, timing, other = page("Triggerbot", "bolt", "Control fire assistance and activation.", "Timing")
    tile(
        trigger,
        "Fire assist",
        "Primary module",
        "Enable and configure this module for the current profile.",
        "target",
        true,
        quick
    )
    tile(trigger, "Adaptive delay", "Adaptive", "Tune the delay and respect weapon cooldown.", "trend", false, response)
    tile(
        trigger,
        "Confirm target visibility",
        "Filter",
        "Choose the conditions this module checks before running.",
        "eye",
        true,
        overlay
    )
    tile(
        trigger,
        "Prioritize headshots",
        "Use with caution",
        "Headshot priority narrows target selection.",
        "warning",
        false,
        warning
    )
    tile(trigger, "Distance filter", "Filter", "Set the maximum distance for assistance.", "ruler", true, distance)
    key(trigger)
    for _, p in { trigger, timing } do
        tile(p, "Burst timing", "Timing", "Adjust timing conditions between actions.", "trend", true, response)
        tile(p, "Cooldown window", "Timing", "Set the interval before the next activation.", "gear", true)
        tile(p, "Input debounce", "Input", "Ignore repeated input for a short interval.", "clock", false)
        tile(
            p,
            "Re-arm delay",
            "Timing",
            "Set the wait before the configured trigger becomes available.",
            "clock",
            true,
            response
        )
    end
    misc(other)
    local visuals, over, visualMisc = page("Visuals", "eye", "Player overlays and visual features.", "Overlay")
    tile(
        visuals,
        "Player overlay",
        "Primary module",
        "Choose what the player overlay displays.",
        "target",
        true,
        overlay
    )
    tile(visuals, "Adaptive sizing", "Adaptive", "Tune overlay appearance as targets move.", "trend", true, appearance)
    tile(
        visuals,
        "Visible players only",
        "Filter",
        "Choose the conditions this module checks before running.",
        "eye",
        true,
        overlay
    )
    tile(
        visuals,
        "Highlight local target",
        "Priority",
        "Configure which targets, weapons or profiles take precedence.",
        "gear",
        false,
        function(c)
            local g = pair(c)
            g:AddDropdown({ Name = "Overlay layout", Values = { "Compact", "Full" }, Default = "Compact" })
            g:AddColorPicker({ Name = "Highlight color", Default = rgb(255, 3, 112) })
        end
    )
    tile(visuals, "Render limit", "Range", "Set how far the player overlay reaches.", "ruler", true, distance)
    key(visuals)
    tile(
        visuals,
        "Label scale",
        "Adaptive",
        "Adjust label size as the distance to the player changes.",
        "trend",
        true,
        function(c)
            local g = pair(c)
            percent(g, "Scale", 21)
            check(g, "Only for this profile", true)
            response(c)
        end
    )
    tile(visuals, "Health bar size", "Range", "Set the dimensions of the health indicator.", "ruler", true, distance)
    tile(
        visuals,
        "Edge indicators",
        "Primary module",
        "Show arrows for players outside the current view.",
        "eye",
        true,
        overlay
    )
    tile(visuals, "Distance fade", "Filter", "Fade distant players gradually near the render limit.", "trend", false)
    tile(over, "Player information", "Overlay", "Select the labels shown on each overlay.", "eye", true, overlay)
    misc(visualMisc)
    local movement, weapon, moveMisc = page("Movement", "run", "Manage movement and weapon profiles.", "Weapon")
    for _, p in { movement, weapon } do
        tile(
            p,
            "Weapon adjustments",
            "Primary module",
            "Enable and configure this module for the current profile.",
            "target",
            true,
            quick
        )
        tile(
            p,
            "Adaptive compensation",
            "Adaptive",
            "Tune the response as conditions change.",
            "trend",
            false,
            response
        )
        tile(p, "Only while aiming", "Filter", "Restrict adjustments to the active state.", "eye", true)
        tile(p, "Remember weapon profile", "Input", "Restore the last selected configuration.", "folder", true, binding)
    end
    misc(moveMisc)
    local profilesPage, switching, profileMisc =
        page("Profiles", "folder", "Manage features for each profile.", "Switching")
    tile(
        profilesPage,
        "Profile automation",
        "Primary module",
        "Choose a profile and the modules it includes.",
        "target",
        true,
        quick
    )
    tile(
        profilesPage,
        "Automatic switching",
        "Adaptive",
        "Tune how the module responds as conditions change.",
        "trend",
        false,
        response
    )
    tile(
        profilesPage,
        "Remember last profile",
        "Filter",
        "Restore the last profile and confirm resets.",
        "eye",
        true,
        profile
    )
    tile(
        profilesPage,
        "Favorite profiles first",
        "Priority",
        "Configure which targets, weapons or profiles take precedence.",
        "gear",
        true,
        function(c)
            c:AddMultiDropdown({
                Name = "Favorite profiles",
                Values = profiles,
                Default = {
                    "Balanced",
                    "Precision",
                },
            })
        end
    )
    tile(profilesPage, "Profile priority", "Range", "Set the priority of this profile.", "ruler", true, function(c)
        local g = pair(c)
        percent(g, "Profile priority", 31)
        g:AddDropdown({ Name = "Active profile", Values = profiles, Default = "Streaming" })
        limits(c, 70, 13)
    end)
    key(profilesPage)
    for _, p in { profilesPage, switching } do
        tile(
            p,
            "Switch delay",
            "Switching",
            "Wait before switching when the active weapon or context changes.",
            "trend",
            false,
            response
        )
        tile(
            p,
            "Profile blending",
            "Switching",
            "Adjust how gradually shared values settle when moving between profiles.",
            "gear",
            true
        )
    end
    tile(
        profilesPage,
        "Auto-save interval",
        "Storage",
        "Set how often edits to the current profile are saved.",
        "clock",
        false
    )
    tile(
        profilesPage,
        "Profile history",
        "Storage",
        "Keep a history of recent profile changes so earlier settings are easier to find.",
        "folder",
        true
    )
    misc(profileMisc)
    w:SelectTab(cfg.InitialPage or "Triggerbot")
    return w
end
return UI
