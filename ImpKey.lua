-- ImpKey • Imp Hub's native license frontend. The host owns validation, verified
-- entitlements and protected application startup. This file never checks a key on
-- its own and never writes premuser.
local Services = {
    Players = game:GetService("Players"),
    Input = game:GetService("UserInputService"),
    Tween = game:GetService("TweenService"),
    Run = game:GetService("RunService"),
    Http = game:GetService("HttpService"),
    Media = game:GetService("ContentProvider"),
    Locale = game:GetService("LocalizationService"),
}
local U, View, Auth, Prefs, Catalog, FX = {}, {}, {}, {}, {}, {}
local Loader = {
    AuthHandoffVersion = 2,
    FlowInitVersion = 1,
    FlowInitPromptVersion = 1,
    VerifiedPresentationVersion = 1,
    __ImpHubOwned = true,
}
local State = {
    alive = true,
    visible = true,
    route = "Key",
    sub = "Key",
    activity = "Idle",
    stage = "authReady",
    authorized = false,
    token = 0,
    provider = "Not checked",
    callbacks = {},
    expiry = 0,
    progress = 0,
}
local UI = { routes = {}, sides = {}, subs = {}, busy = {}, checks = {} }
local Settings = {
    version = "1.0",
    remember = true,
    reduced = false,
    scale = 1,
    theme = "Imp Dark",
    accent = "Purple",
    speed = 1,
    language = "en",
    autoLanguage = false,
    behavior = "destroy",
    toggle = Enum.KeyCode.RightShift,
    keyVisible = false,
    community = true,
    communityDismissed = false,
    offer = true,
}
local TITLE = "Imp Hub"
local REWARD = "https://flowauth.net/reward/22cb301da4b50eaf7e00d61e44a6ac85"
local DISCORD = "https://discord.gg/EvQANu2vWH"
local STORE = "https://imphub.mysellauth.com/"
local REGISTRY = "https://raw.githubusercontent.com/Nanana291/Plak/refs/heads/main/Games.json"
local PREFS_FILE = "ImpHub/ui_preferences.json"
local OWNER = "__ImpHubUiLoader"

local V, O, S, C = Vector2.new, UDim2.fromOffset, UDim2.fromScale, Color3.fromRGB
local Theme = {
    bg = C(16, 11, 23),
    sidebar = C(20, 14, 30),
    selected = C(35, 23, 49),
    surface = C(23, 16, 34),
    field = C(28, 20, 40),
    raised = C(31, 22, 45),
    hover = C(36, 25, 51),
    pressed = C(44, 30, 63),
    border = C(56, 39, 80),
    divider = C(29, 21, 41),
    ink = C(248, 244, 255),
    secondary = C(180, 165, 200),
    muted = C(140, 123, 164),
    nav = C(140, 123, 164),
    disabled = C(107, 91, 132),
    coral = C(181, 132, 248),
    accent = C(151, 100, 214),
    darkCoral = C(42, 28, 61),
    green = C(120, 226, 162),
    deepGreen = C(20, 36, 29),
    error = C(248, 122, 132),
    amber = C(222, 178, 108),
    black = C(11, 8, 17),
}
-- Palette values are shared by every page; success/error colors remain semantic.
View.baseTheme = table.clone(Theme)
View.colorTweens = {}
View.paintRegistry = setmetatable({}, { __mode = "k" })
View.themeRevision = 0
View.palettes = {
    ["Imp Dark"] = {},
    Midnight = { bg=C(10,17,32), sidebar=C(15,25,46), selected=C(31,49,79), surface=C(20,32,54), field=C(26,42,68), raised=C(35,53,82), hover=C(43,65,99), pressed=C(50,76,115), border=C(63,89,126), divider=C(35,52,80), ink=C(232,242,255), secondary=C(176,199,232), muted=C(119,147,189), nav=C(145,171,211), disabled=C(91,112,148) },
    OLED = { bg=C(0,0,0), sidebar=C(5,5,7), selected=C(19,19,23), surface=C(9,9,12), field=C(14,14,17), raised=C(23,23,27), hover=C(30,30,35), pressed=C(38,38,44), border=C(54,54,61), divider=C(27,27,32), ink=C(255,255,255), secondary=C(196,196,204), muted=C(145,145,155), nav=C(162,162,171), disabled=C(104,104,113) },
}
View.accents = {
    {"Purple",C(181,132,248)}, {"Coral",C(240,110,117)}, {"Pink",C(239,95,164)},
    {"Blue",C(95,161,245)}, {"Cyan",C(68,205,225)}, {"Green",C(101,208,133)}, {"Gold",C(245,185,81)},
}
function View.palette()
    local nextTheme = table.clone(View.baseTheme)
    for k,v in pairs(View.palettes[Settings.theme] or {}) do nextTheme[k] = v end
    local accent = View.accents[1][2]
    for _, item in ipairs(View.accents) do
        if item[1] == Settings.accent then accent = item[2] break end
    end
    nextTheme.coral = accent
    nextTheme.accent = Settings.accent == "Purple" and View.baseTheme.accent or accent:Lerp(nextTheme.bg, 0.13)
    nextTheme.darkCoral = Settings.theme == "Imp Dark" and Settings.accent == "Purple" and View.baseTheme.darkCoral or nextTheme.bg:Lerp(accent, 0.17)
    return nextTheme
end
-- Color3 is a value type. Do not rely on userdata identity as a table key.
function View.sameColor(a,b)
    return typeof(a) == "Color3" and typeof(b) == "Color3"
        and math.abs(a.R-b.R) < 0.0005 and math.abs(a.G-b.G) < 0.0005 and math.abs(a.B-b.B) < 0.0005
end
function View.applyPalette()
    local nextTheme, old = View.palette(), table.clone(Theme)
    if UI.gui then
        -- Settle active color writers before recoloring; otherwise a previous
        -- hover tween can finish after the new palette and restore old colors.
        local pending = {}
        for record in pairs(View.colorTweens) do pending[#pending+1] = record end
        for _, record in ipairs(pending) do
            if record.scope.items[record.slot] == record.dispose then
                record.scope:remove(record.slot)
                for prop,value in pairs(record.goals) do
                    if typeof(value) == "Color3" then pcall(function() record.object[prop] = value end) end
                end
            end
        end
    end
    for k,v in pairs(nextTheme) do Theme[k] = v end
    if not UI.gui then return true end
    View.themeRevision += 1
    local changes = {}
    for k,v in pairs(old) do
        if not View.sameColor(v,nextTheme[k]) then
            changes[#changes+1] = { before=v, after=nextTheme[k] }
        end
    end
    local function recolor(root)
        for _, obj in ipairs(root:GetDescendants()) do
            if not obj:GetAttribute("FixedPalette") then
                local props = {}
                if obj:IsA("GuiObject") then props[#props+1] = "BackgroundColor3" end
                if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then props[#props+1] = "TextColor3" end
                if obj:IsA("TextBox") then props[#props+1] = "PlaceholderColor3" end
                if obj:IsA("ScrollingFrame") then props[#props+1] = "ScrollBarImageColor3" end
                if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then props[#props+1] = "ImageColor3" end
                if obj:IsA("UIStroke") then props[#props+1] = "Color" end
                for _, prop in ipairs(props) do
                    local value = obj[prop]
                    for _, change in ipairs(changes) do
                        if View.sameColor(value,change.before) then obj[prop]=change.after; break end
                    end
                end
            end
        end
    end
    recolor(UI.gui)
    if UI.focus then recolor(UI.focus) end
    -- Explicit authoritative assignments for primary surfaces.
    UI.shell.BackgroundColor3 = Theme.bg
    UI.sidebar.BackgroundColor3 = Theme.sidebar
    UI.stripLine.BackgroundColor3 = Theme.coral
    if UI.appearance then
        local a = UI.appearance
        a.panel.BackgroundColor3, a.preview.BackgroundColor3 = Theme.surface, Theme.surface
        a.mock.BackgroundColor3, a.mockSide.BackgroundColor3 = Theme.bg, Theme.sidebar
        a.mockHeader.BackgroundColor3, a.mockMark.BackgroundColor3 = Theme.raised, Theme.darkCoral
        a.scaleTrack.BackgroundColor3, a.scaleFill.BackgroundColor3 = Theme.field, Theme.coral
        for _, row in ipairs(a.mockRows) do
            row.root.BackgroundColor3, row.art.BackgroundColor3, row.action.BackgroundColor3 = Theme.field, Theme.selected, Theme.coral
        end
    end
    -- Re-evaluate state-derived colors (disabled/hover/selected) from current tokens.
    View.repaintingPalette = true
    for root, control in pairs(View.paintRegistry) do
        if root.Parent and not control.scope.dead and control.paint then control:paint() end
    end
    if UI.key then UI.key.field:paint() end
    if UI.games then UI.games.search:paint() end
    View.repaintingPalette = false
    UI.gui:SetAttribute("Theme", Settings.theme)
    UI.gui:SetAttribute("ThemeRevision", View.themeRevision)
    return View.sameColor(UI.shell.BackgroundColor3,Theme.bg) and View.sameColor(UI.sidebar.BackgroundColor3,Theme.sidebar)
end
local Regular = Font.fromEnum(Enum.Font.RobotoMono)
local FontFace = {
    normal = Regular,
    medium = Font.new(Regular.Family, Enum.FontWeight.Medium),
    bold = Font.new(Regular.Family, Enum.FontWeight.Bold),
}
-- Imp Hub metrics: default desktop width, sidebar, drawer, safe margins and touch
-- hit target. Height and per-page insets use the measured Imp Hub compositions.
local D = { width = 838, height = 486, sidebar = 198, landscapeSide = 140, drawer = 198, touchHit = 44 }

function U.trim(value)
    return type(value) == "string" and value:gsub("^%s+", ""):gsub("%s+$", "") or ""
end

function U.number(value, default)
    local n = tonumber(value)
    return n and n == n and math.abs(n) < math.huge and n or default
end

function U.text(value, limit, default)
    if type(value) ~= "string" and type(value) ~= "number" then
        return default or ""
    end
    local str = tostring(value):gsub("[%z\1-\8\11\12\14-\31]", "")
    if not utf8.len(str) then
        str = str:gsub("[\128-\255]", "?")
    end
    if #str > limit then
        str = str:sub(1, (utf8.offset(str, 0, limit + 1) or limit + 1) - 1)
    end
    return str
end

function U.redact(message, key, default)
    if type(message) ~= "string" or U.trim(message) == "" then
        return default
    end
    if type(key) == "string" and key ~= "" and message:find(key, 1, true) then
        return default
    end
    return U.text(message, 240, default)
end

function U.environment()
    if type(getgenv) == "function" then
        local ok, result = pcall(getgenv)
        if ok and type(result) == "table" then
            return result
        end
    end
    return _G
end

local Env = U.environment()
local RunEnv = type(getfenv) == "function" and getfenv(0) or {}
function U.cap(...)
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        local fn = Env[name]
        if type(fn) ~= "function" then
            fn = RunEnv[name]
        end
        if type(fn) ~= "function" then
            fn = _G[name]
        end
        if type(fn) == "function" then
            return fn
        end
    end
    return nil
end

-- Boundary diagnostics never include keys, URLs or raw provider errors.
U.boundaryWarnings = {}
function U.isStringTableMismatch(err)
    if type(err) ~= "string" then return false end
    local message = err:lower()
    return message:find("string", 1, true) ~= nil and message:find("table", 1, true) ~= nil
end
function U.boundaryFailure(stage, err, trace)
    local kind = U.isStringTableMismatch(err) and "string/table argument mismatch" or "call failed"
    local id = stage .. ":" .. kind
    if not U.boundaryWarnings[id] then
        U.boundaryWarnings[id] = true
        warn("[ImpKey/" .. stage .. "] " .. kind .. (trace and (" | " .. trace) or ""))
    end
end
-- Preserve the host's callback arguments and result contract. Capture line
-- numbers while the failing stack is still alive; never print raw errors,
-- source strings, license keys, tokens or host payloads.
function U.invokeHost(stage, callback, ...)
    local args = table.pack(...)
    local kinds = {}
    for i = 1, args.n do kinds[i] = typeof(args[i]) end
    local function capture(err)
        local lines = {}
        if type(debug) == "table" and type(debug.info) == "function" then
            for level = 2, 18 do
                local ok, line = pcall(debug.info, level, "l")
                if not ok or line == nil then break end
                if type(line) == "number" and line > 0 then lines[#lines+1] = tostring(line) end
            end
        end
        return { mismatch = U.isStringTableMismatch(err), trace = "args=" .. table.concat(kinds, ",") .. " | frames=" .. table.concat(lines, ">") }
    end
    local ok, result, message = xpcall(function()
        return callback(table.unpack(args, 1, args.n))
    end, capture)
    if not ok then
        local failure = type(result) == "table" and result or {}
        local reason = failure.mismatch and "expected string, got table" or "host callback failed"
        U.boundaryFailure(stage, reason, failure.trace)
        return false, nil, reason
    end
    if result ~= true and U.isStringTableMismatch(message) then
        U.boundaryFailure(stage .. ".ReturnedError", message, "args=" .. table.concat(kinds, ","))
    end
    return true, result, message
end
function U.getText(url)
    if type(url) ~= "string" or url == "" then return false, nil end
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and body ~= "" then return true, body end
    local direct = U.cap("httpget", "http_get", "HttpGet", "HttpGetAsync")
    if direct then
        local got, value = pcall(direct, url)
        if got and type(value) == "string" and value ~= "" then return true, value end
    end
    local adapter = U.cap("request", "http_request", "httpRequest", "httprequest")
    if type(adapter) ~= "function" then return false, nil end
    local function responseBody(response)
        if type(response) == "string" then return response ~= "" and response or nil end
        if type(response) ~= "table" then return nil end
        local code = U.number(response.StatusCode or response.Status or response.status_code, 0)
        local value = response.Body or response.body
        if code >= 200 and code < 300 and type(value) == "string" and value ~= "" then return value end
        return nil
    end
    local requested, response = pcall(adapter, {
        Url=url, Method="GET", Headers={Accept="application/json"}, Timeout=8,
    })
    if not requested then
        local err = type(response) == "string" and response:lower() or ""
        if err:find("string",1,true) and err:find("table",1,true) then
            -- Retry only a read-only GET on an explicit signature error.
            requested, response = pcall(adapter, url)
        end
    end
    local raw = requested and responseBody(response) or nil
    if raw then return true, raw end
    if not requested then U.boundaryFailure("Catalog.HTTP", response) end
    return false, nil
end
function U.url(value)
    local url = U.trim(value)
    return #url <= 2048 and not url:find("[%s%z]") and url:match("^https://[^/?#]+") and url or nil
end

function U.call(callback, ...)
    if callback then
        local ok, first, second = pcall(callback, ...)
        return ok, first, second
    end
    return false
end

function U.now()
    local ok, result = pcall(function()
        return workspace:GetServerTimeNow()
    end)
    return ok and U.number(result, nil) or os.time()
end

local Scope = {}
Scope.__index = Scope
function Scope.new()
    return setmetatable({ items = {}, dead = false }, Scope)
end
function Scope:remove(key)
    local dispose = self.items[key]
    self.items[key] = nil
    if dispose then
        pcall(dispose)
    end
end
function Scope:give(key, dispose)
    self:remove(key)
    if self.dead then
        pcall(dispose)
    else
        self.items[key] = dispose
    end
end
function Scope:connect(signal, fn)
    local conn = signal:Connect(function(...)
        if not self.dead then
            fn(...)
        end
    end)
    self:give(conn, function()
        conn:Disconnect()
    end)
    return conn
end
function Scope:later(key, seconds, fn)
    self:remove(key)
    if self.dead then
        return
    end
    local function run()
        self.items[key] = nil
        if not self.dead then
            fn()
        end
    end
    local thread = seconds > 0 and task.delay(seconds, run) or task.defer(run)
    self:give(key, function()
        if coroutine.running() ~= thread and coroutine.status(thread) ~= "dead" then
            task.cancel(thread)
        end
    end)
end
-- Unlike a scheduled timer, a started job remains owned while Roblox yields.
function Scope:job(key, fn)
    self:remove(key)
    if self.dead then
        return
    end
    local thread
    local function cancel()
        if coroutine.running() ~= thread and coroutine.status(thread) ~= "dead" then
            task.cancel(thread)
        end
    end
    thread = task.defer(function()
        if not self.dead then
            fn()
        end
        if self.items[key] == cancel then
            self.items[key] = nil
        end
    end)
    self:give(key, cancel)
end
function Scope:destroy()
    if self.dead then
        return
    end
    self.dead = true
    local snapshot = self.items
    self.items = {}
    for _, dispose in pairs(snapshot) do
        pcall(dispose)
    end
end

local Life = Scope.new()
-- Native localization: canonical source text is retained for every registered label.
View.languageOrder = {"en","es","pt","fr","it","de","ru","zh","ja"}
View.languages = {
    en={"English","English","EN"}, es={"Español","Spanish","ES"}, pt={"Português","Portuguese (BR)","PT"},
    fr={"Français","French","FR"}, it={"Italiano","Italian","IT"}, de={"Deutsch","German","DE"},
    ru={"Русский","Russian","RU"}, zh={"中文","Chinese (Simplified)","ZH"}, ja={"日本語","Japanese","JA"},
}
View.dictionary = {}
for line in string.gmatch([==[
Key System|Sistema de claves|Sistema de chaves|Système de clés|Sistema chiavi|Schlüsselsystem|Система ключей|密钥系统|キーシステム
Key|Clave|Chave|Clé|Chiave|Schlüssel|Ключ|密钥|キー
Account|Cuenta|Conta|Compte|Account|Konto|Аккаунт|账户|アカウント
Status|Estado|Status|Statut|Stato|Status|Статус|状态|ステータス
Games|Juegos|Jogos|Jeux|Giochi|Spiele|Игры|游戏|ゲーム
About|Acerca de|Sobre|À propos|Informazioni|Über|О Imp Hub|关于|概要
Settings|Ajustes|Configurações|Paramètres|Impostazioni|Einstellungen|Настройки|设置|設定
Appearance|Apariencia|Aparência|Apparence|Aspetto|Darstellung|Внешний вид|外观|外観
Language|Idioma|Idioma|Langue|Lingua|Sprache|Язык|语言|言語
Change the interface language of Imp Hub.|Cambia el idioma de la interfaz de Imp Hub.|Altere o idioma da interface do Imp Hub.|Changez la langue de Imp Hub.|Cambia la lingua di Imp Hub.|Ändere die Sprache von Imp Hub.|Измените язык интерфейса Imp Hub.|更改 Imp Hub 的界面语言。|Imp Hub の表示言語を変更します。
Auto-detect Language|Detectar idioma|Detectar idioma|Détection automatique|Rileva lingua|Sprache erkennen|Автоопределение языка|自动检测语言|言語の自動検出
Use your Roblox language automatically.|Usa automáticamente el idioma de Roblox.|Use automaticamente o idioma do Roblox.|Utilisez la langue de Roblox automatiquement.|Usa automaticamente la lingua di Roblox.|Roblox-Sprache automatisch verwenden.|Использовать язык Roblox автоматически.|自动使用 Roblox 语言。|Roblox の言語を自動で使用します。
Multiple Languages|Varios idiomas|Vários idiomas|Plusieurs langues|Più lingue|Mehrere Sprachen|Несколько языков|多语言|多言語
Use Imp Hub in your preferred language.|Usa Imp Hub en tu idioma preferido.|Use o Imp Hub no seu idioma preferido.|Utilisez Imp Hub dans votre langue préférée.|Usa Imp Hub nella tua lingua preferita.|Nutze Imp Hub in deiner bevorzugten Sprache.|Используйте Imp Hub на удобном языке.|使用您偏好的语言。|お好みの言語で Imp Hub を使えます。
Applied immediately|Aplicación inmediata|Aplicação imediata|Application immédiate|Applicazione immediata|Sofort angewendet|Применяется сразу|立即生效|すぐに適用
Saved automatically|Guardado automático|Salvo automaticamente|Enregistrement automatique|Salvataggio automatico|Automatisch gespeichert|Автосохранение|自动保存|自動保存
English fallback|Inglés como alternativa|Inglês como alternativa|Anglais par défaut|Inglese di riserva|Englisch als Ersatz|Английский по умолчанию|英语备用|英語にフォールバック
Some texts may remain in English.|Algunos textos pueden seguir en inglés.|Alguns textos podem permanecer em inglês.|Certains textes peuvent rester en anglais.|Alcuni testi possono restare in inglese.|Einige Texte bleiben auf Englisch.|Некоторые тексты могут остаться на английском.|部分文本可能仍为英语。|一部のテキストは英語のままです。
Current language|Idioma actual|Idioma atual|Langue actuelle|Lingua attuale|Aktuelle Sprache|Текущий язык|当前语言|現在の言語
Enter your key to unlock Imp Hub.|Introduce tu clave para desbloquear Imp Hub.|Insira sua chave para desbloquear o Imp Hub.|Entrez votre clé pour déverrouiller Imp Hub.|Inserisci la chiave per sbloccare Imp Hub.|Gib deinen Schlüssel ein, um Imp Hub zu öffnen.|Введите ключ для доступа к Imp Hub.|输入密钥以解锁 Imp Hub。|キーを入力して Imp Hub を解除します。
Insert Key|Introducir clave|Inserir chave|Saisir la clé|Inserisci chiave|Schlüssel eingeben|Ввести ключ|输入密钥|キーを入力
Enter your key...|Introduce tu clave...|Insira sua chave...|Entrez votre clé...|Inserisci la chiave...|Schlüssel eingeben...|Введите ключ...|输入密钥...|キーを入力...
Remember Me|Recordarme|Lembrar de mim|Se souvenir de moi|Ricordami|Angemeldet bleiben|Запомнить меня|记住我|ログインを記憶
Save your key for next time.|Guarda tu clave para la próxima vez.|Salve sua chave para a próxima vez.|Enregistrez votre clé pour la prochaine fois.|Salva la chiave per la prossima volta.|Speichere den Schlüssel für das nächste Mal.|Сохранить ключ для следующего запуска.|保存密钥供下次使用。|次回のためにキーを保存します。
Validate Key|Validar clave|Validar chave|Valider la clé|Convalida chiave|Schlüssel prüfen|Проверить ключ|验证密钥|キーを認証
Get Key|Obtener clave|Obter chave|Obtenir une clé|Ottieni chiave|Schlüssel erhalten|Получить ключ|获取密钥|キーを取得
Validating...|Validando...|Validando...|Validation...|Verifica...|Wird geprüft...|Проверка...|验证中...|認証中...
Checking your key|Comprobando tu clave|Verificando sua chave|Vérification de votre clé|Verifica della chiave|Schlüssel wird geprüft|Проверка ключа|正在检查密钥|キーを確認しています
Still validating...|Aún validando...|Ainda validando...|Validation en cours...|Verifica in corso...|Prüfung läuft...|Проверка продолжается...|仍在验证...|認証を続けています...
Waiting for verification|Esperando verificación|Aguardando verificação|En attente de vérification|In attesa di verifica|Warte auf Bestätigung|Ожидание подтверждения|等待验证|確認を待っています
Validated!|¡Validada!|Validada!|Validée !|Convalidata!|Bestätigt!|Подтверждено!|验证成功！|認証成功！
Access granted|Acceso concedido|Acesso concedido|Accès accordé|Accesso consentito|Zugriff gewährt|Доступ разрешён|访问已授权|アクセス許可
Access Granted|Acceso concedido|Acesso concedido|Accès accordé|Accesso consentito|Zugriff gewährt|Доступ разрешён|访问已授权|アクセス許可
Invalid Key|Clave inválida|Chave inválida|Clé invalide|Chiave non valida|Ungültiger Schlüssel|Неверный ключ|密钥无效|無効なキー
Verification unsuccessful|Verificación fallida|Falha na verificação|Échec de la vérification|Verifica non riuscita|Prüfung fehlgeschlagen|Проверка не пройдена|验证失败|認証失敗
Validation Failed|Error de validación|Falha na validação|Échec de validation|Convalida fallita|Prüfung fehlgeschlagen|Ошибка проверки|验证失败|認証失敗
Key Expired|Clave vencida|Chave expirada|Clé expirée|Chiave scaduta|Schlüssel abgelaufen|Ключ истёк|密钥已过期|キーの期限切れ
Connection Error|Error de conexión|Erro de conexão|Erreur de connexion|Errore di connessione|Verbindungsfehler|Ошибка соединения|连接错误|接続エラー
Rate Limited|Límite de solicitudes|Limite de solicitações|Limite de requêtes|Limite richieste|Anfragelimit|Лимит запросов|请求受限|リクエスト制限
Clear Saved Key|Borrar clave guardada|Apagar chave salva|Effacer la clé|Elimina chiave salvata|Schlüssel löschen|Удалить ключ|清除已保存密钥|保存済みキーを削除
Refresh|Actualizar|Atualizar|Actualiser|Aggiorna|Aktualisieren|Обновить|刷新|更新
Your license and account details.|Detalles de tu licencia y cuenta.|Dados da licença e da conta.|Détails de votre licence et compte.|Dettagli della licenza e dell'account.|Lizenz- und Kontodetails.|Данные лицензии и аккаунта.|许可证与账户详情。|ライセンスとアカウントの詳細。
Plan|Plan|Plano|Offre|Piano|Tarif|Тариф|方案|プラン
Not authenticated|Sin autenticar|Não autenticado|Non authentifié|Non autenticato|Nicht authentifiziert|Не авторизован|未认证|未認証
Not signed in|Sin sesión|Não conectado|Non connecté|Non connesso|Nicht angemeldet|Не выполнен вход|未登录|未ログイン
Free|Gratis|Grátis|Gratuit|Gratuito|Kostenlos|Бесплатно|免费|無料
Active|Activo|Ativo|Actif|Attivo|Aktiv|Активен|有效|有効
Inactive|Inactivo|Inativo|Inactif|Inattivo|Inaktiv|Неактивен|未激活|無効
Expired|Vencido|Expirado|Expiré|Scaduto|Abgelaufen|Истёк|已过期|期限切れ
Verified|Verificado|Verificado|Vérifié|Verificato|Bestätigt|Подтверждён|已验证|認証済み
Unavailable|No disponible|Indisponível|Indisponible|Non disponibile|Nicht verfügbar|Недоступно|不可用|利用不可
Not applicable|No aplica|Não se aplica|Sans objet|Non applicabile|Nicht zutreffend|Не применимо|不适用|該当なし
Authentication and game support.|Autenticación y compatibilidad de juegos.|Autenticação e suporte a jogos.|Authentification et compatibilité des jeux.|Autenticazione e giochi supportati.|Authentifizierung und Spielunterstützung.|Авторизация и поддержка игр.|认证与游戏支持。|認証とゲーム対応状況。
Manage saved keys and interface motion.|Gestiona claves guardadas y animaciones.|Gerencie chaves salvas e animações.|Gérez les clés et les animations.|Gestisci chiavi e animazioni.|Gespeicherte Schlüssel und Animationen verwalten.|Управление ключами и анимацией.|管理保存的密钥和动画。|保存済みキーとアニメーションを管理。
Use an authenticated key on the next launch.|Usa una clave verificada al iniciar.|Use uma chave autenticada na próxima abertura.|Utilisez une clé validée au prochain lancement.|Usa una chiave verificata al prossimo avvio.|Beim nächsten Start einen geprüften Schlüssel nutzen.|Использовать проверенный ключ при запуске.|下次启动时使用已验证密钥。|次回起動時に認証済みキーを使用。
Reduce Motion|Reducir movimiento|Reduzir movimento|Réduire les animations|Riduci movimento|Animationen reduzieren|Уменьшить анимацию|减少动态效果|動きを減らす
Limit decorative transitions.|Limita las transiciones decorativas.|Limite transições decorativas.|Limitez les transitions décoratives.|Limita le transizioni decorative.|Dekorative Übergänge begrenzen.|Ограничить декоративные переходы.|限制装饰性过渡。|装飾的な切り替えを抑えます。
Customize the look and feel of Imp Hub.|Personaliza la apariencia de Imp Hub.|Personalize a aparência do Imp Hub.|Personnalisez l'apparence de Imp Hub.|Personalizza l'aspetto di Imp Hub.|Passe das Aussehen von Imp Hub an.|Настройте внешний вид Imp Hub.|自定义 Imp Hub 外观。|Imp Hub の外観をカスタマイズ。
Theme|Tema|Tema|Thème|Tema|Design|Тема|主题|テーマ
Choose a visual theme.|Elige un tema visual.|Escolha um tema visual.|Choisissez un thème.|Scegli un tema.|Wähle ein Design.|Выберите тему.|选择视觉主题。|テーマを選択します。
Accent Color|Color de acento|Cor de destaque|Couleur d'accent|Colore di risalto|Akzentfarbe|Цвет акцента|强调色|アクセントカラー
Set the primary interface color.|Define el color principal.|Defina a cor principal.|Définissez la couleur principale.|Imposta il colore principale.|Lege die Hauptfarbe fest.|Задайте основной цвет.|设置界面主色。|メインカラーを設定。
UI Scale|Escala de interfaz|Escala da interface|Échelle de l'interface|Scala interfaccia|UI-Skalierung|Масштаб интерфейса|界面缩放|UI スケール
Adjust the overall interface size.|Ajusta el tamaño de la interfaz.|Ajuste o tamanho da interface.|Ajustez la taille de l'interface.|Regola le dimensioni.|Passe die Größe an.|Измените размер интерфейса.|调整界面大小。|画面のサイズを調整。
Limit decorative animations.|Limita animaciones decorativas.|Limite animações decorativas.|Limitez les animations décoratives.|Limita le animazioni decorative.|Dekorative Animationen begrenzen.|Ограничить декоративную анимацию.|限制装饰性动画。|装飾アニメーションを抑えます。
Animation Speed|Velocidad de animación|Velocidade da animação|Vitesse d'animation|Velocità animazioni|Animationsgeschwindigkeit|Скорость анимации|动画速度|アニメーション速度
Control transition speed.|Controla la velocidad de transición.|Controle a velocidade das transições.|Réglez la vitesse des transitions.|Regola la velocità delle transizioni.|Übergangsgeschwindigkeit einstellen.|Настройте скорость переходов.|控制过渡速度。|切り替え速度を調整。
Slow|Lenta|Lenta|Lente|Lenta|Langsam|Медленно|慢|遅い
Normal|Normal|Normal|Normale|Normale|Normal|Обычно|正常|標準
Fast|Rápida|Rápida|Rapide|Veloce|Schnell|Быстро|快|速い
Very Fast|Muy rápida|Muito rápida|Très rapide|Molto veloce|Sehr schnell|Очень быстро|很快|非常に速い
Toggle Keybind|Atajo de visibilidad|Atalho de visibilidade|Raccourci d'affichage|Tasto di visibilità|Sichtbarkeitstaste|Клавиша видимости|显示切换键|表示切替キー
Show or hide the Imp Hub interface.|Muestra u oculta la interfaz de Imp Hub.|Mostre ou oculte a interface do Imp Hub.|Affichez ou masquez Imp Hub.|Mostra o nascondi Imp Hub.|Imp Hub ein- oder ausblenden.|Показать или скрыть Imp Hub.|显示或隐藏 Imp Hub。|Imp Hub を表示・非表示。
Press a key...|Pulsa una tecla...|Pressione uma tecla...|Appuyez sur une touche...|Premi un tasto...|Taste drücken...|Нажмите клавишу...|按下按键...|キーを押してください...
None|Ninguno|Nenhum|Aucun|Nessuno|Keine|Нет|无|なし
Clear|Borrar|Limpar|Effacer|Cancella|Löschen|Очистить|清除|クリア
Live Preview|Vista previa|Prévia ao vivo|Aperçu en direct|Anteprima|Live-Vorschau|Предпросмотр|实时预览|ライブプレビュー
Your current appearance settings.|Tu configuración visual actual.|Suas configurações visuais atuais.|Vos réglages visuels actuels.|Le impostazioni visive attuali.|Deine aktuellen Anzeigeoptionen.|Текущие настройки внешнего вида.|当前外观设置。|現在の外観設定。
Supported Games|Juegos compatibles|Jogos compatíveis|Jeux compatibles|Giochi supportati|Unterstützte Spiele|Поддерживаемые игры|支持的游戏|対応ゲーム
Supported Game|Juego compatible|Jogo compatível|Jeu compatible|Gioco supportato|Unterstütztes Spiel|Поддерживаемая игра|支持的游戏|対応ゲーム
Games currently supported by Imp Hub.|Juegos compatibles con Imp Hub.|Jogos compatíveis com o Imp Hub.|Jeux compatibles avec Imp Hub.|Giochi supportati da Imp Hub.|Spiele, die Imp Hub unterstützt.|Игры, поддерживаемые Imp Hub.|Imp Hub 当前支持的游戏。|Imp Hub が現在対応するゲーム。
All Games|Todos los juegos|Todos os jogos|Tous les jeux|Tutti i giochi|Alle Spiele|Все игры|所有游戏|すべてのゲーム
Recently Played|Jugados recientemente|Jogados recentemente|Joués récemment|Giocati di recente|Zuletzt gespielt|Недавние игры|最近游玩|最近のゲーム
Your recently opened supported games.|Tus juegos compatibles recientes.|Seus jogos compatíveis recentes.|Vos jeux compatibles récents.|I tuoi giochi supportati recenti.|Deine zuletzt geöffneten Spiele.|Недавно открытые поддерживаемые игры.|最近打开的受支持游戏。|最近開いた対応ゲーム。
Search game...|Buscar juego...|Buscar jogo...|Rechercher un jeu...|Cerca gioco...|Spiel suchen...|Поиск игры...|搜索游戏...|ゲームを検索...
Search recent games...|Buscar juegos recientes...|Buscar jogos recentes...|Rechercher des jeux récents...|Cerca giochi recenti...|Letzte Spiele suchen...|Поиск недавних игр...|搜索最近游戏...|最近のゲームを検索...
Most Recent|Más recientes|Mais recentes|Plus récents|Più recenti|Neueste|Самые недавние|最近打开|最近順
Most Opened|Más abiertos|Mais abertos|Plus ouverts|Più aperti|Am häufigsten geöffnet|Часто открываемые|打开次数最多|起動回数順
Clear History|Borrar historial|Limpar histórico|Effacer l'historique|Cancella cronologia|Verlauf löschen|Очистить историю|清除历史|履歴を削除
Copy Link|Copiar enlace|Copiar link|Copier le lien|Copia link|Link kopieren|Копировать ссылку|复制链接|リンクをコピー
Loading games…|Cargando juegos…|Carregando jogos…|Chargement des jeux…|Caricamento giochi…|Spiele werden geladen…|Загрузка игр…|正在加载游戏…|ゲームを読み込み中…
Retry Catalog|Reintentar catálogo|Tentar catálogo novamente|Réessayer le catalogue|Riprova catalogo|Katalog erneut laden|Повторить загрузку|重试目录|カタログを再試行
No recent games yet|Sin juegos recientes|Nenhum jogo recente|Aucun jeu récent|Nessun gioco recente|Keine letzten Spiele|Нет недавних игр|暂无最近游戏|最近のゲームはありません
No matching games|Sin coincidencias|Nenhum jogo encontrado|Aucun jeu trouvé|Nessun risultato|Keine passenden Spiele|Игры не найдены|未找到游戏|一致するゲームなし
About Imp Hub|Acerca de Imp Hub|Sobre o Imp Hub|À propos de Imp Hub|Informazioni su Imp Hub|Über Imp Hub|О Imp Hub|关于 Imp Hub|Imp Hub について
Imp Hub Community|Comunidad Imp Hub|Comunidade Imp Hub|Communauté Imp Hub|Community Imp Hub|Imp Hub-Community|Сообщество Imp Hub|Imp Hub 社区|Imp Hub コミュニティ
Join our Discord|Únete a nuestro Discord|Entre no nosso Discord|Rejoignez notre Discord|Unisciti al nostro Discord|Tritt unserem Discord bei|Вступайте в наш Discord|加入我们的 Discord|Discord に参加
Lifetime Key|Clave de por vida|Chave vitalícia|Clé à vie|Chiave a vita|Lebenslanger Schlüssel|Пожизненный ключ|永久密钥|永久キー
Monthly Key|Clave mensual|Chave mensal|Clé mensuelle|Chiave mensile|Monatsschlüssel|Месячный ключ|月度密钥|月間キー
One-time purchase|Compra única|Compra única|Achat unique|Acquisto unico|Einmalkauf|Разовая покупка|一次性购买|買い切り
Monthly license|Licencia mensual|Licença mensal|Licence mensuelle|Licenza mensile|Monatslizenz|Месячная лицензия|月度许可证|月間ライセンス
Lifetime access|Acceso de por vida|Acesso vitalício|Accès à vie|Accesso a vita|Lebenslanger Zugang|Пожизненный доступ|永久访问|永久アクセス
Monthly access|Acceso mensual|Acesso mensal|Accès mensuel|Accesso mensile|Monatlicher Zugang|Месячный доступ|月度访问|月間アクセス
Continue|Continuar|Continuar|Continuer|Continua|Weiter|Продолжить|继续|続行
Close|Cerrar|Fechar|Fermer|Chiudi|Schließen|Закрыть|关闭|閉じる
Loading|Cargando|Carregando|Chargement|Caricamento|Lädt|Загрузка|加载中|読み込み中
Not confirmed|Sin confirmar|Não confirmado|Non confirmé|Non confermato|Nicht bestätigt|Не подтверждено|未确认|未確認
Just now|Ahora mismo|Agora mesmo|À l'instant|Proprio ora|Gerade eben|Только что|刚刚|たった今
English|Inglés|Inglês|Anglais|Inglese|Englisch|Английский|英语|英語
Spanish|Español|Espanhol|Espagnol|Spagnolo|Spanisch|Испанский|西班牙语|スペイン語
Portuguese (BR)|Portugués (BR)|Português (BR)|Portugais (BR)|Portoghese (BR)|Portugiesisch (BR)|Португальский (BR)|葡萄牙语（巴西）|ポルトガル語（ブラジル）
French|Francés|Francês|Français|Francese|Französisch|Французский|法语|フランス語
Italian|Italiano|Italiano|Italien|Italiano|Italienisch|Итальянский|意大利语|イタリア語
German|Alemán|Alemão|Allemand|Tedesco|Deutsch|Немецкий|德语|ドイツ語
Russian|Ruso|Russo|Russe|Russo|Russisch|Русский|俄语|ロシア語
Chinese (Simplified)|Chino simplificado|Chinês simplificado|Chinois simplifié|Cinese semplificato|Chinesisch (vereinfacht)|Китайский (упр.)|简体中文|簡体字中国語
Japanese|Japonés|Japonês|Japonais|Giapponese|Japanisch|Японский|日语|日本語
License Key|Clave de licencia|Chave de licença|Clé de licence|Chiave di licenza|Lizenzschlüssel|Лицензионный ключ|许可证密钥|ライセンスキー
Key Expiration|Vencimiento de clave|Expiração da chave|Expiration de la clé|Scadenza chiave|Schlüsselablauf|Срок действия ключа|密钥有效期|キーの有効期限
Time Remaining|Tiempo restante|Tempo restante|Temps restant|Tempo rimanente|Verbleibende Zeit|Оставшееся время|剩余时间|残り時間
Authentication|Autenticación|Autenticação|Authentification|Autenticazione|Authentifizierung|Авторизация|认证|認証
License validity|Validez de licencia|Validade da licença|Validité de la licence|Validità licenza|Lizenzgültigkeit|Действительность лицензии|许可证有效性|ライセンスの有効性
Current game|Juego actual|Jogo atual|Jeu actuel|Gioco attuale|Aktuelles Spiel|Текущая игра|当前游戏|現在のゲーム
Game catalog|Catálogo de juegos|Catálogo de jogos|Catalogue de jeux|Catalogo giochi|Spielekatalog|Каталог игр|游戏目录|ゲームカタログ
Authenticated|Autenticado|Autenticado|Authentifié|Autenticato|Authentifiziert|Авторизован|已认证|認証済み
Awaiting key|Esperando clave|Aguardando chave|En attente de clé|In attesa della chiave|Warte auf Schlüssel|Ожидание ключа|等待密钥|キーを待っています
Restoring saved key|Restaurando clave guardada|Restaurando chave salva|Restauration de la clé|Ripristino chiave salvata|Schlüssel wird wiederhergestellt|Восстановление ключа|正在恢复密钥|保存済みキーを復元中
Validating|Validando|Validando|Validation|Verifica|Prüfung|Проверка|验证中|認証中
Valid|Válida|Válida|Valide|Valida|Gültig|Действителен|有效|有効
Never expires|Nunca vence|Nunca expira|N'expire jamais|Non scade mai|Läuft nie ab|Не истекает|永不过期|無期限
No time limit|Sin límite de tiempo|Sem limite de tempo|Sans limite de temps|Senza limiti di tempo|Kein Zeitlimit|Без ограничения времени|无时间限制|時間制限なし
No key required|No requiere clave|Não requer chave|Aucune clé requise|Chiave non richiesta|Kein Schlüssel erforderlich|Ключ не требуется|无需密钥|キー不要
Expiry unavailable|Vencimiento no disponible|Expiração indisponível|Expiration indisponible|Scadenza non disponibile|Ablaufdatum unbekannt|Срок действия неизвестен|有效期未知|有効期限不明
Clearing a saved key does not sign you out.|Borrar la clave no cierra tu sesión.|Apagar a chave não encerra a sessão.|Effacer la clé ne vous déconnecte pas.|Eliminare la chiave non disconnette.|Das Löschen meldet dich nicht ab.|Удаление ключа не завершает сеанс.|清除密钥不会退出登录。|キーを削除してもログアウトしません。
Thumbnail unavailable|Miniatura no disponible|Miniatura indisponível|Miniature indisponible|Miniatura non disponibile|Vorschaubild nicht verfügbar|Миниатюра недоступна|缩略图不可用|サムネイルなし
Loading thumbnail…|Cargando miniatura…|Carregando miniatura…|Chargement de la miniature…|Caricamento miniatura…|Vorschaubild wird geladen…|Загрузка миниатюры…|正在加载缩略图…|サムネイルを読み込み中…
Catalog unavailable|Catálogo no disponible|Catálogo indisponível|Catalogue indisponible|Catalogo non disponibile|Katalog nicht verfügbar|Каталог недоступен|目录不可用|カタログ利用不可
No supported games listed|Sin juegos compatibles|Nenhum jogo compatível|Aucun jeu compatible|Nessun gioco supportato|Keine unterstützten Spiele|Нет поддерживаемых игр|无受支持的游戏|対応ゲームなし
Reading the Imp Hub game registry.|Leyendo el catálogo de Imp Hub.|Lendo o catálogo do Imp Hub.|Lecture du catalogue Imp Hub.|Lettura del catalogo Imp Hub.|Imp Hub-Katalog wird gelesen.|Чтение каталога Imp Hub.|正在读取 Imp Hub 游戏目录。|Imp Hub のゲーム一覧を読み込み中。
The registry is currently empty.|El catálogo está vacío.|O catálogo está vazio.|Le catalogue est vide.|Il catalogo è vuoto.|Der Katalog ist leer.|Каталог пуст.|目录目前为空。|カタログは空です。
Try a different search.|Prueba otra búsqueda.|Tente outra pesquisa.|Essayez une autre recherche.|Prova un'altra ricerca.|Versuche eine andere Suche.|Попробуйте другой поиск.|请尝试其他搜索。|別の検索を試してください。
No matching recent games|Sin juegos recientes coincidentes|Nenhum jogo recente encontrado|Aucun jeu récent correspondant|Nessun gioco recente trovato|Keine passenden letzten Spiele|Недавние игры не найдены|没有匹配的最近游戏|一致する最近のゲームなし
Only supported games are shown. Try clearing the search.|Solo se muestran juegos compatibles. Borra la búsqueda.|Apenas jogos compatíveis são exibidos. Limpe a pesquisa.|Seuls les jeux compatibles sont affichés. Effacez la recherche.|Solo i giochi supportati sono mostrati. Cancella la ricerca.|Nur unterstützte Spiele werden angezeigt. Leere die Suche.|Показаны только поддерживаемые игры. Очистите поиск.|仅显示受支持的游戏。请清除搜索。|対応ゲームのみ表示されます。検索を消去してください。
Verified game opens will appear here.|Aquí aparecerán tus accesos verificados.|Acessos verificados aparecerão aqui.|Les ouvertures vérifiées apparaîtront ici.|Gli accessi verificati appariranno qui.|Bestätigte Spielstarts erscheinen hier.|Подтверждённые запуски появятся здесь.|已验证的游戏访问将显示在此处。|認証済みのゲーム起動がここに表示されます。
Supported|Compatible|Compatível|Compatible|Supportato|Unterstützt|Поддерживается|支持|対応
Listed|En catálogo|Listado|Répertorié|Elencato|Gelistet|В каталоге|已列出|掲載済み
Not listed|No listado|Não listado|Non répertorié|Non elencato|Nicht gelistet|Не в каталоге|未列出|未掲載
Empty|Vacío|Vazio|Vide|Vuoto|Leer|Пусто|空|空
Script hub for Roblox games.|Hub de scripts para juegos de Roblox.|Hub de scripts para jogos Roblox.|Hub de scripts pour les jeux Roblox.|Hub di script per giochi Roblox.|Script-Hub für Roblox-Spiele.|Хаб скриптов для игр Roblox.|Roblox 游戏脚本中心。|Roblox ゲーム用スクリプトハブ。
Preferences restored from this device.|Preferencias restauradas de este dispositivo.|Preferências restauradas deste dispositivo.|Préférences restaurées depuis cet appareil.|Preferenze ripristinate da questo dispositivo.|Einstellungen wiederhergestellt.|Настройки восстановлены с устройства.|已恢复此设备的偏好设置。|この端末の設定を復元しました。
Preferences saved on this device.|Preferencias guardadas en este dispositivo.|Preferências salvas neste dispositivo.|Préférences enregistrées sur cet appareil.|Preferenze salvate su questo dispositivo.|Einstellungen auf diesem Gerät gespeichert.|Настройки сохранены на устройстве.|偏好设置已保存到此设备。|この端末に設定を保存しました。
Could not save preferences on this device.|No se pudieron guardar las preferencias.|Não foi possível salvar as preferências.|Impossible d'enregistrer les préférences.|Impossibile salvare le preferenze.|Einstellungen konnten nicht gespeichert werden.|Не удалось сохранить настройки.|无法保存偏好设置。|設定を保存できませんでした。
Preferences are session-only on this client.|Las preferencias solo duran esta sesión.|Preferências válidas apenas nesta sessão.|Préférences limitées à cette session.|Preferenze valide solo per questa sessione.|Einstellungen gelten nur für diese Sitzung.|Настройки только для текущего сеанса.|偏好设置仅在本次会话有效。|設定はこのセッションのみ有効です。
]==], "[^\n]+") do
    local columns=string.split(line,"|")
    View.dictionary[columns[1]]=columns
end
View.localized = setmetatable({}, {__mode="k"})
function View.detectLanguage()
    local ok, locale=pcall(function() return Services.Locale.RobloxLocaleId end)
    if not ok or type(locale)~="string" or locale=="" then
        ok,locale=pcall(function() return Services.Locale.SystemLocaleId end)
    end
    local code=ok and type(locale)=="string" and locale:lower():match("^%a%a") or "en"
    return View.languages[code] and code or "en"
end
function View.translate(value)
    if type(value) ~= "string" then return U.text(value, 2048) end
    if Settings.language=="en" then return value end
    local entry=View.dictionary[value]
    if not entry then return value end
    for i,code in ipairs(View.languageOrder) do
        if code==Settings.language then return entry[i] or value end
    end
    return value
end
function View.localizeProperty(obj, prop)
    local records=View.localized[obj]
    if not records then records={}; View.localized[obj]=records end
    local record={source=obj[prop], rendered=obj[prop]}
    records[prop]=record
    local function refresh()
        local current=obj[prop]
        if current~=record.rendered then record.source=current end
        local translated=View.translate(record.source)
        record.rendered=translated
        if current~=translated then obj[prop]=translated end
    end
    -- The signal is owned by its instance; no per-frame translation scan.
    obj:GetPropertyChangedSignal(prop):Connect(refresh)
    refresh()
end
function View.refreshLanguage()
    for obj,records in pairs(View.localized) do
        if obj.Parent then
            for prop,record in pairs(records) do
                local current=obj[prop]
                if current~=record.rendered then record.source=current end
                record.rendered=View.translate(record.source)
                if current~=record.rendered then obj[prop]=record.rendered end
            end
        end
    end
    for root,button in pairs(View.paintRegistry) do
        if root.Parent and button.setText then
            local source=root:GetAttribute("ActionLabel")
            if type(source)=="string" then button:setText(source) end
        end
    end
    if UI.gui then UI.gui:SetAttribute("Language",Settings.language) end
end
function U.make(class, parent, name, props)
    local obj = Instance.new(class)
    obj.Name = name
    if obj:IsA("GuiObject") then
        obj.BackgroundTransparency = 1
        obj.BorderSizePixel = 0
        obj.Selectable = false
    end
    if props then
        for k, value in pairs(props) do
            obj[k] = value
        end
    end
    obj.Parent = parent
    if obj:IsA("TextLabel") and name ~= "GameName" and name ~= "KeyMask" and name ~= "NativeLanguage" and name ~= "Invite" then
        View.localizeProperty(obj,"Text")
    elseif obj:IsA("TextBox") then
        View.localizeProperty(obj,"PlaceholderText")
    end
    return obj
end
function U.place(obj, x, y, width, height)
    obj.Position, obj.Size = O(x, y), O(math.max(0, width), math.max(0, height))
end
function U.fill(parent, name, color, props)
    local obj = U.make("Frame", parent, name, props)
    obj.BackgroundColor3, obj.BackgroundTransparency = color, 0
    return obj
end
function U.corner(obj, radius)
    return U.make("UICorner", obj, "Radius", { CornerRadius = UDim.new(0, radius) })
end
function U.border(obj, color, transparency, thickness)
    return U.make("UIStroke", obj, "Edge", {
        Color = color,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end
function U.gradient(obj, from, to, rotation)
    return U.make("UIGradient", obj, "Tone", { Color = ColorSequence.new(from, to), Rotation = rotation or 0 })
end
function U.label(parent, name, text, size, color, weight, align)
    return U.make("TextLabel", parent, name, {
        Text = text,
        TextSize = size,
        TextColor3 = color or Theme.ink,
        FontFace = FontFace[weight or "normal"],
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    })
end
function U.middle(parent, name, text, size, color, weight)
    return U.label(parent, name, text, size, color, weight, Enum.TextXAlignment.Center)
end
function U.tween(scope, slot, obj, seconds, goals, style, direction, repeats)
    scope:remove(slot)
    if scope.dead then
        return
    end
    if Settings.reduced or View.repaintingPalette or seconds <= 0 then
        for k, value in pairs(goals) do
            obj[k] = value
        end
        return
    end
    local animation = Services.Tween:Create(
        obj,
        TweenInfo.new(seconds / Settings.speed, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, repeats or 0),
        goals
    )
    local conn, record
    local function dispose()
        if record then View.colorTweens[record] = nil end
        conn:Disconnect()
        animation:Cancel()
        animation:Destroy()
    end
    conn = animation.Completed:Connect(function()
        if record then View.colorTweens[record] = nil end
        conn:Disconnect()
        if scope.items[slot] == dispose then
            scope.items[slot] = nil
        end
        animation:Destroy()
    end)
    for _, value in pairs(goals) do
        if typeof(value) == "Color3" then
            record = { scope=scope,slot=slot,object=obj,goals=goals,dispose=dispose }
            View.colorTweens[record] = true
            break
        end
    end
    scope:give(slot, dispose)
    animation:Play()
end
function U.scroll(parent, name)
    return U.make("ScrollingFrame", parent, name, {
        CanvasSize = O(0, 0),
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.coral,
        ScrollBarImageTransparency = 0.12,
        TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
        ClipsDescendants = true,
    })
end

-- Paths follow Imp Hub's native-stroke convention. A geometry fallback is always
-- available; the UI does not require uploaded decorations or a second UI loader.
local Paths = {
    brand = {
        { 0.50, 0.07, 0.20, 0.50, 3.7 },
        { 0.20, 0.50, 0.50, 0.93, 3.7 },
        { 0.59, 0.28, 0.77, 0.50, 4.4 },
        {
            0.77,
            0.50,
            0.59,
            0.72,
            4.4,
        },
    },
    brandPair = {
        { 0.41, 0.13, 0.14, 0.50, 3 },
        { 0.14, 0.50, 0.41, 0.87, 3 },
        { 0.59, 0.13, 0.32, 0.50, 3 },
        { 0.32, 0.50, 0.59, 0.87, 3 },
        { 0.60, 0.27, 0.80, 0.50, 3 },
        { 0.80, 0.50, 0.60, 0.73, 3 },
    },
    check = { { 0.17, 0.52, 0.40, 0.76 }, { 0.40, 0.76, 0.86, 0.28 } },
    x = { { 0.22, 0.22, 0.78, 0.78 }, { 0.78, 0.22, 0.22, 0.78 } },
    menu = { { 0.17, 0.26, 0.83, 0.26 }, { 0.17, 0.50, 0.83, 0.50 }, { 0.17, 0.74, 0.83, 0.74 } },
    key = {
        { 0.49, 0.52, 0.10, 0.90 },
        { 0.28, 0.73, 0.40, 0.83 },
        { 0.17, 0.83, 0.27, 0.93 },
        { "o", 0.65, 0.35, 0.49 },
    },
    search = { { 0.43, 0.62, 0.12, 0.92 }, { "o", 0.59, 0.43, 0.56 } },
    account = {
        { "o", 0.50, 0.29, 0.36 },
        { 0.16, 0.85, 0.84, 0.85 },
        { 0.16, 0.85, 0.16, 0.73 },
        { 0.16, 0.73, 0.29, 0.59 },
        { 0.29, 0.59, 0.72, 0.59 },
        { 0.72, 0.59, 0.84, 0.73 },
        { 0.84, 0.73, 0.84, 0.85 },
    },
    info = { { "o", 0.50, 0.50, 0.85 }, { ".", 0.50, 0.34, 0.09 }, { 0.50, 0.48, 0.50, 0.68 } },
    clock = { { "o", 0.50, 0.50, 0.84 }, { 0.50, 0.25, 0.50, 0.50 }, { 0.50, 0.50, 0.68, 0.62 } },
    games = {
        { 0.11, 0.44, 0.06, 0.73 },
        { 0.06, 0.73, 0.17, 0.82 },
        { 0.17, 0.82, 0.34, 0.66 },
        { 0.34, 0.66, 0.66, 0.66 },
        { 0.66, 0.66, 0.83, 0.82 },
        { 0.83, 0.82, 0.94, 0.73 },
        { 0.94, 0.73, 0.88, 0.44 },
        { 0.88, 0.44, 0.77, 0.29 },
        { 0.77, 0.29, 0.23, 0.29 },
        { 0.23, 0.29, 0.11, 0.44 },
        { 0.20, 0.48, 0.39, 0.48 },
        { 0.30, 0.39, 0.30, 0.58 },
        { ".", 0.68, 0.48, 0.08 },
        { ".", 0.80, 0.53, 0.08 },
    },
    settings = {
        { "o", 0.50, 0.50, 0.30 },
        { 0.39, 0.09, 0.61, 0.09 },
        { 0.61, 0.09, 0.66, 0.22 },
        { 0.66, 0.22, 0.80, 0.20 },
        { 0.80, 0.20, 0.91, 0.39 },
        { 0.91, 0.39, 0.81, 0.50 },
        { 0.81, 0.50, 0.91, 0.61 },
        { 0.91, 0.61, 0.80, 0.80 },
        { 0.80, 0.80, 0.66, 0.78 },
        { 0.66, 0.78, 0.61, 0.91 },
        { 0.61, 0.91, 0.39, 0.91 },
        { 0.39, 0.91, 0.34, 0.78 },
        { 0.34, 0.78, 0.20, 0.80 },
        { 0.20, 0.80, 0.09, 0.61 },
        { 0.09, 0.61, 0.19, 0.50 },
        { 0.19, 0.50, 0.09, 0.39 },
        { 0.09, 0.39, 0.20, 0.20 },
        { 0.20, 0.20, 0.34, 0.22 },
        { 0.34, 0.22, 0.39, 0.09 },
    },
    crown = {
        { 0.10, 0.30, 0.24, 0.77 },
        { 0.24, 0.77, 0.76, 0.77 },
        { 0.76, 0.77, 0.90, 0.30 },
        { 0.90, 0.30, 0.68, 0.49 },
        { 0.68, 0.49, 0.50, 0.20 },
        { 0.50, 0.20, 0.32, 0.49 },
        { 0.32, 0.49, 0.10, 0.30 },
    },
    calendar = {
        { 0.15, 0.24, 0.85, 0.24 },
        { 0.85, 0.24, 0.85, 0.87 },
        { 0.85, 0.87, 0.15, 0.87 },
        { 0.15, 0.87, 0.15, 0.24 },
        { 0.15, 0.44, 0.85, 0.44 },
        { 0.34, 0.13, 0.34, 0.32 },
        { 0.66, 0.13, 0.66, 0.32 },
        { ".", 0.34, 0.61, 0.075 },
        { ".", 0.50, 0.61, 0.075 },
        { ".", 0.66, 0.61, 0.075 },
        { ".", 0.34, 0.73, 0.075 },
        { ".", 0.50, 0.73, 0.075 },
    },
    external = {
        { 0.67, 0.49, 0.67, 0.86 },
        { 0.67, 0.86, 0.14, 0.86 },
        { 0.14, 0.86, 0.14, 0.34 },
        { 0.14, 0.34, 0.48, 0.34 },
        { 0.44, 0.58, 0.85, 0.16 },
        { 0.85, 0.16, 0.85, 0.43 },
        { 0.85, 0.16, 0.57, 0.16 },
    },
    copy = {
        { 0.34, 0.36, 0.89, 0.36 },
        { 0.89, 0.36, 0.89, 0.90 },
        { 0.89, 0.90, 0.34, 0.90 },
        { 0.34, 0.90, 0.34, 0.36 },
        { 0.65, 0.22, 0.65, 0.10 },
        { 0.65, 0.10, 0.11, 0.10 },
        { 0.11, 0.10, 0.11, 0.65 },
        { 0.11, 0.65, 0.20, 0.65 },
    },
    erase = {
        { 0.09, 0.51, 0.29, 0.51 },
        { 0.09, 0.51, 0.31, 0.29 },
        { 0.09, 0.51, 0.31, 0.73 },
        { 0.34, 0.51, 0.88, 0.51 },
        { 0.61, 0.23, 0.88, 0.23 },
        { 0.88, 0.23, 0.88, 0.80 },
        { 0.88, 0.80, 0.61, 0.80 },
    },
    refresh = {
        { 0.82, 0.36, 0.68, 0.16 },
        { 0.68, 0.16, 0.35, 0.14 },
        { 0.35, 0.14, 0.14, 0.35 },
        { 0.14, 0.35, 0.13, 0.45 },
        { 0.82, 0.15, 0.82, 0.36 },
        { 0.61, 0.36, 0.82, 0.36 },
        { 0.18, 0.64, 0.32, 0.84 },
        { 0.32, 0.84, 0.65, 0.86 },
        { 0.65, 0.86, 0.86, 0.65 },
        { 0.86, 0.65, 0.87, 0.55 },
        { 0.18, 0.85, 0.18, 0.64 },
        { 0.18, 0.64, 0.39, 0.64 },
    },
    eye = {
        { "o", 0.50, 0.50, 0.23 },
        { 0.08, 0.50, 0.28, 0.25 },
        { 0.28, 0.25, 0.72, 0.25 },
        { 0.72, 0.25, 0.92, 0.50 },
        { 0.92, 0.50, 0.72, 0.75 },
        { 0.72, 0.75, 0.28, 0.75 },
        { 0.28, 0.75, 0.08, 0.50 },
    },
    infinity = { { "o", 0.28, 0.50, 0.35 }, { "o", 0.72, 0.50, 0.35 }, { 0.45, 0.50, 0.55, 0.50 } },
    discord = {
        { "d", 0.22, 0.57, 0.36, 0.53 },
        { "d", 0.78, 0.57, 0.36, 0.53 },
        { "d", 0.50, 0.49, 0.59, 0.46 },
        { "d", 0.35, 0.53, 0.16, 0.19, 1 },
        { "d", 0.65, 0.53, 0.16, 0.19, 1 },
    },
}
function U.icon(parent, name, size, ink)
    local host = U.make("Frame", parent, name .. "Icon", { Size = O(size, size) })
    local recolor = {}
    for _, p in ipairs(Paths[name] or Paths.info) do
        if type(p[1]) == "string" then
            local width, height = size * p[4], size * (p[5] or p[4])
            local dot = U.fill(host, "Disc", p[6] and Theme.black or ink, { AnchorPoint = V(0.5, 0.5) })
            U.place(dot, p[2] * size, p[3] * size, width, height)
            U.corner(dot, size)
            if p[1] == "o" then
                dot.BackgroundTransparency = 1
                recolor[#recolor + 1] = { U.border(dot, ink, 0, math.max(1, size * 0.086)), "Color" }
            elseif not p[6] then
                recolor[#recolor + 1] = { dot, "BackgroundColor3" }
            end
        else
            local x, y = (p[3] - p[1]) * size, (p[4] - p[2]) * size
            local thick = p[5] and size * p[5] / 24 or math.max(1, size * 0.087)
            local line = U.fill(host, "Stroke", ink, {
                AnchorPoint = V(0.5, 0.5),
                Rotation = math.deg(math.atan2(y, x)),
            })
            U.place(
                line,
                (p[1] + p[3]) * size / 2,
                (p[2] + p[4]) * size / 2,
                math.sqrt(x * x + y * y) + thick * 0.65,
                thick
            )
            U.corner(line, thick / 2)
            recolor[#recolor + 1] = { line, "BackgroundColor3" }
        end
    end
    return host,
        function(color)
            for _, part in ipairs(recolor) do
                part[1][part[2]] = color
            end
        end
end
function U.centerIcon(parent, name, size, color)
    local icon, paint = U.icon(parent, name, size, color)
    icon.AnchorPoint, icon.Position = V(0.5, 0.5), S(0.5, 0.5)
    return icon, paint
end
function U.button(parent, name, action, scope)
    scope = scope or Life
    local root = U.make("TextButton", parent, name, {
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Selectable = true,
        SelectionImageObject = UI.focus,
    })
    root:SetAttribute("ActionLabel", name)
    local btn = { root = root, enabled = true, hover = false, down = false, scope = scope }
    View.paintRegistry[root] = btn
    scope:connect(root.Destroying,function() View.paintRegistry[root] = nil end)
    local function paint()
        if btn.paint then
            btn.paint(btn)
        end
    end
    scope:connect(root.MouseEnter, function()
        if not Services.Input.TouchEnabled then
            btn.hover = true
            paint()
        end
    end)
    scope:connect(root.MouseLeave, function()
        btn.hover, btn.down = false, false
        paint()
    end)
    scope:connect(root.InputBegan, function(input)
        local kind = input.UserInputType
        if btn.enabled and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch) then
            btn.down = true
            paint()
        end
    end)
    scope:connect(root.InputEnded, function()
        if btn.down then
            btn.down = false
            paint()
        end
    end)
    scope:connect(root.Activated, function()
        if btn.enabled and State.alive then
            btn.down = false
            paint()
            action()
        end
    end)
    function btn:enable(enabled)
        if enabled == self.enabled then
            return
        end
        self.enabled, self.down, self.hover = enabled, false, false
        root.Active, root.Selectable, root.Interactable = enabled, enabled, enabled
        paint()
    end
    return btn
end
function U.action(parent, text, name, primary, callback, scope)
    local btn = U.button(parent, text, callback, scope)
    local root = btn.root
    root.BackgroundTransparency = 0
    U.corner(root, 6)
    btn.edge = U.border(root, Theme.border)
    btn.content = U.make("Frame", root, "Caption", { AnchorPoint = V(0.5, 0.5), Position = S(0.5, 0.5) })
    btn.icon, btn.inkIcon = U.icon(btn.content, name, 15, Theme.ink)
    btn.label = U.label(btn.content, "Text", text, 14, Theme.ink, "bold")
    function btn:setText(value)
        if type(value) ~= "string" then
            U.boundaryFailure("Action.SetText", "expected string, got " .. typeof(value))
            return false
        end
        local records = View.localized[self.label]
        local record = records and records.Text
        if record then record.source=value; record.rendered=View.translate(value); self.label.Text=record.rendered
        else self.label.Text=value end
        root:SetAttribute("ActionLabel", value)
        local shown = View.translate(value)
        local width = math.ceil((utf8.len(shown) or #shown) * self.label.TextSize * 0.61) + 26
        self.content.Size = O(width, 22)
        U.place(self.icon, 0, 3, 15, 15)
        U.place(self.label, 25, 0, width - 24, 22)
    end
    btn:setText(text)
    function btn:paint()
        local enabled = self.enabled
        local ink = not enabled and Theme.disabled or primary and Theme.black or Theme.ink
        local fill = not enabled and (primary and Theme.bg:Lerp(Theme.coral, 0.24) or Theme.surface)
            or primary and (self.down and Theme.coral:Lerp(Theme.bg, 0.14) or self.hover and Theme.coral:Lerp(Theme.ink, 0.14) or Theme.coral)
            or self.down and Theme.pressed
            or self.hover and Theme.hover
            or Theme.field
        self.label.TextColor3 = ink
        self.inkIcon(ink)
        self.edge.Color = primary and fill or enabled and Theme.border:Lerp(Theme.secondary,0.25) or Theme.border
        U.tween(self.scope, self, root, 0.10, { BackgroundColor3 = fill })
    end
    root.BackgroundColor3 = primary and Theme.coral or Theme.field
    btn:paint()
    return btn
end

-- Window, navigation and shared view primitives --------------------------------
local SideOrder = { "Key System", "Games", "About", "Settings" }
local SideRoutes = { ["Key System"] = "Key", Games = "Games", About = "About", Settings = "Settings" }
local SideIcons = { ["Key System"] = "key", Games = "games", About = "info", Settings = "settings" }
local Strips = {
    Key = { "Key", "Account", "Status" },
    Account = { "Key", "Account", "Status" },
    Status = { "Key", "Account", "Status" },
    Games = { "Key", "Account", "About", "Games" },
    About = { "Key", "Account", "About" },
    Settings = { "Settings", "Appearance", "Language" },
    Appearance = { "Settings", "Appearance", "Language" },
    Language = { "Settings", "Appearance", "Language" },
}
function View.sideFor(route)
    return (route == "Appearance" or route == "Language") and "Settings" or SideRoutes[route] and route or "Key System"
end
function View.requireIdle()
    return State.alive and State.activity == "Idle" and not State.modal
end
function View.bindBusy(button, condition)
    UI.busy[button] = condition or true
    return button
end
function View.releaseFocus()
    local focused = Services.Input:GetFocusedTextBox()
    if focused and focused:IsDescendantOf(UI.gui) then
        focused:ReleaseFocus(false)
    end
end

function View.shell(parent)
    UI.gui = U.make("ScreenGui", nil, "ImpKey", {
        Enabled = false,
        ResetOnSpawn = false,
        DisplayOrder = 82,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
        ClipToDeviceSafeArea = true,
        SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
    })
    UI.gui:SetAttribute("ImpHubUiOwned", true)
    UI.gui:SetAttribute("ImpKeyOwned", true)
    UI.viewport = U.make("Frame", UI.gui, "SafeViewport", { Size = S(1, 1) })
    local shell = U.fill(UI.viewport, "Imp Hub", Theme.bg, { Active = true, ClipsDescendants = true })
    UI.shell = shell
    U.corner(shell, 10)
    U.border(shell, Theme.border, 0.56)
    UI.scale = U.make("UIScale", shell, "WindowScale", { Scale = 1 })
    local focus = U.make("Frame", nil, "KeyboardFocus", { Size = S(1, 1) })
    UI.focus = focus
    Life:give("keyboard-focus", function()
        focus:Destroy()
    end)
    U.corner(UI.focus, 5)
    U.border(UI.focus, Theme.accent, 0.14, 1.5)

    UI.body = U.make("Frame", shell, "Workspace", { ZIndex = 2, ClipsDescendants = true })
    UI.header = U.make("Frame", UI.body, "Header", { ZIndex = 3 })
    UI.dragBar = U.make("Frame", UI.header, "DragRegion", { Active = true, Size = S(1, 1) })
    UI.strip = U.make("Frame", UI.header, "SubTabs", { Size = S(1, 1), ZIndex = 2 })
    UI.stripLine = U.fill(UI.strip, "ActiveIndicator", Theme.coral, { ZIndex = 3, Size = O(0, 2) })
    for _, route in ipairs({ "Key", "Account", "Status", "Games", "About", "Settings", "Appearance", "Language" }) do
        local tab = U.button(UI.strip, route, function()
            View.go(route)
        end)
        tab.root.BackgroundColor3 = Theme.surface
        U.corner(tab.root, 3)
        tab.label = U.middle(tab.root, "Caption", route, 13, Theme.nav, "bold")
        tab.label.Size = S(1, 1)
        function tab:paint()
            local active = State.route == route
            self.root.BackgroundTransparency = active and 0.22 or (self.enabled and self.hover and 0.53 or 1)
            self.label.TextColor3 = active and Theme.ink
                or (self.enabled and self.hover and Theme.secondary or Theme.nav)
        end
        UI.subs[route] = View.bindBusy(tab)
    end
    UI.islandTitle = U.label(UI.header, "CompactTitle", TITLE, 15, Theme.ink, "bold")
    UI.islandTitle.ZIndex = 3
    UI.menu = U.button(UI.header, "Open navigation", function()
        View.setDrawer(not State.drawerOpen)
    end)
    UI.menu.root.ZIndex = 4
    U.centerIcon(UI.menu.root, "menu", 17, Theme.ink)
    UI.close = U.button(shell, "Close key system", function()
        Loader:Destroy()
    end)
    UI.close.root.ZIndex = 40
    local _, closePaint = U.centerIcon(UI.close.root, "x", 13, Theme.muted)
    function UI.close:paint()
        closePaint(self.hover and Theme.ink or Theme.muted)
    end

    UI.drawerShade = U.button(shell, "Close navigation", function()
        View.setDrawer(false)
    end)
    UI.drawerShade.root.ZIndex = 10
    UI.drawerShade.root.BackgroundColor3 = Theme.black
    UI.drawerShade.root.BackgroundTransparency = 0.43
    UI.drawerShade.root.Size = S(1, 1)
    UI.drawerShade.root.Visible = false
    UI.sidebar = U.fill(shell, "Sidebar", Theme.sidebar, { ZIndex = 11, ClipsDescendants = true })
    U.corner(UI.sidebar, 10)
    UI.sideFill = U.fill(UI.sidebar, "InsideEdge", Theme.sidebar)
    UI.brand = U.make("Frame", UI.sidebar, "Brand", { Active = true, ZIndex = 2 })
    UI.logo = U.icon(UI.brand, "brand", 30, Theme.coral)
    UI.title = U.label(UI.brand, "Title", TITLE, 17, Theme.ink, "bold")
    UI.brandLine = U.fill(UI.brand, "Seam", Theme.divider)
    UI.navScroll = U.scroll(UI.sidebar, "Navigation")
    UI.navScroll.ZIndex = 2
    UI.navScroll.ScrollBarThickness = 0
    for _, side in ipairs(SideOrder) do
        local tab = U.button(UI.navScroll, side, function()
            View.go(side == "Key System" and State.sub or SideRoutes[side])
        end)
        tab.root.BackgroundColor3 = Theme.selected
        U.corner(tab.root, 3)
        tab.mark = U.fill(tab.root, "ActiveIndicator", Theme.coral)
        U.corner(tab.mark, 2)
        tab.icon, tab.inkIcon = U.icon(tab.root, SideIcons[side], 18, Theme.nav)
        tab.label = U.label(tab.root, "Caption", side, 14, Theme.nav, "bold")
        function tab:paint()
            local active = View.sideFor(State.route) == side
            self.mark.Visible = active
            self.root.BackgroundTransparency = active and 0 or (self.enabled and self.hover and 0.35 or 1)
            self.label.TextColor3 = active and Theme.ink
                or (self.enabled and self.hover and Theme.secondary or Theme.nav)
            self.inkIcon(active and Theme.coral or self.label.TextColor3)
        end
        UI.sides[side] = View.bindBusy(tab)
    end
    UI.footer = U.label(UI.sidebar, "Release", "Release " .. Settings.version, 12, Theme.ink, "medium")
    UI.footer.ZIndex = 2
    UI.pages = U.make("Frame", UI.body, "Pages", { ClipsDescendants = true })
    for route in pairs(Strips) do
        UI.routes[route] = route == "Games" and U.make("Frame", UI.pages, route) or U.scroll(UI.pages, route)
        UI.routes[route].Visible = route == State.route
    end
    UI.restore = U.action(UI.viewport, "Imp Hub", "brand", false, function()
        Loader:Show()
    end)
    UI.restore.root.AnchorPoint, UI.restore.root.Position = V(0, 0.5), UDim2.new(0, 10, 0.5, 0)
    UI.restore.root.Size, UI.restore.root.Visible = O(91, 44), false
    UI.gui.Parent = parent
end

function View.setDrawer(enabled)
    local g = State.geometry
    State.drawerOpen = enabled and g and g.drawer and State.activity == "Idle" or false
    if not g then
        return
    end
    UI.drawerShade.root.Visible = State.drawerOpen
    UI.sidebar.Visible = not g.drawer or State.drawerOpen
end

function View.strip(animate)
    local g = State.geometry
    if not g then
        return
    end
    UI.strip.Visible = g.header > 0
    if g.header <= 0 then
        return
    end
    local route = State.route
    local strip = Strips[route]
    for _, tab in pairs(UI.subs) do
        tab.root.Visible = false
    end
    local compact = g.compact
    local x, gap, row = compact and 10 or 64, compact and 5 or 18, g.header
    local desired = { Key = 88, Account = 100, Status = 88, Games = 93, About = 92, Settings = 108, Appearance = 138, Language = 110 }
    local available = math.max(1, g.viewW - x - (g.drawer and 10 or g.hit + 12))
    local widthSum = 0
    for _, name in ipairs(strip) do
        widthSum += desired[name]
    end
    local factor = math.min(1, math.max(1, available - (#strip - 1) * gap) / widthSum)
    for _, name in ipairs(strip) do
        local tab = UI.subs[name]
        local w = math.floor(desired[name] * factor)
        tab.root.Visible = true
        U.place(tab.root, x, 0, w, row)
        tab.label.TextSize = compact and 12 or 13
        tab:paint()
        if name == route then
            local pos = O(x, route == "About" and row - 2 or 0)
            U.tween(Life, "selected-sub", UI.stripLine, animate and 0.17 or 0, { Position = pos, Size = O(w, 2.5) })
        end
        x += w + gap
    end
end

function View.go(route, force)
    if not State.alive or not Strips[route] then
        return false
    end
    if not force and not View.requireIdle() then
        return false
    end
    View.setDrawer(false)
    if State.route == route then
        return true
    end
    View.releaseFocus()
    local old = State.route
    if old == "Appearance" then
        State.captureToggle = nil
        Life:remove("capture-toggle")
        if UI.appearance then UI.appearance.drag, UI.appearance.pendingScale = nil, nil end
    end
    if old == "About" then
        FX.stopAbout()
    end
    UI.routes[old].Visible = false
    State.route = route
    if View.sideFor(route) == "Key System" then
        State.sub = route
    end
    UI.routes[route].Visible = true
    for _, tab in pairs(UI.sides) do
        tab:paint()
    end
    View.layout(false, true)
    View.paint()
    if route == "About" then
        FX.enterAbout()
    end
    if route == "Games" then
        Catalog.render()
    end
    return true
end

function View.heading(parent, icon, title, detail)
    local h = { root = U.make("Frame", parent, title .. "Heading") }
    h.tile = U.fill(h.root, "IconTile", Theme.darkCoral)
    U.corner(h.tile, 7)
    U.border(h.tile, Theme.accent, 0.61, 1.25)
    U.centerIcon(h.tile, icon, 25, Theme.accent)
    h.title = U.middle(h.root, "Title", title, 22, Theme.ink, "bold")
    h.detail = U.middle(h.root, "Description", detail, 12, Theme.muted)
    return h
end
function View.placeHeading(h, x, y, w, compact, tight)
    local tile = tight and 31 or compact and 37 or 47
    local titleH = tight and 22 or 28
    local below = tight and 3 or 7
    h.title.TextSize = tight and 17 or compact and 19 or 22
    h.detail.TextSize = tight and 11 or 12
    U.place(h.root, x, y, w, tile + titleH + below + 20)
    U.place(h.tile, math.floor((w - tile) / 2), 0, tile, tile)
    U.place(h.title, 0, tile + below, w, titleH)
    U.place(h.detail, 0, tile + below + titleH, w, 18)
end

function View.check(parent, text, detail, handler, name)
    local btn = U.button(parent, name or text, handler)
    btn.square = U.fill(btn.root, "Checkbox", Theme.coral)
    U.corner(btn.square, 4)
    btn.edge = U.border(btn.square, Theme.accent, 0.14)
    btn.mark = U.centerIcon(btn.square, "check", 14, Theme.black)
    btn.label = U.label(btn.root, "Caption", text, 13, Theme.ink, "medium")
    btn.detail = U.label(btn.root, "Description", detail, 11, Theme.muted)
    btn.detail.TextXAlignment = Enum.TextXAlignment.Right
    function btn:paint()
        local on = self.checked == true
        self.mark.Visible = on
        self.square.BackgroundColor3 = not self.enabled and Theme.raised
            or on and (self.down and Theme.accent or self.hover and Theme.coral:Lerp(Theme.ink, 0.14) or Theme.coral)
            or self.hover and Theme.hover
            or Theme.field
        self.edge.Transparency = self.enabled and 0.17 or 0.55
        self.label.TextColor3 = self.enabled and Theme.ink or Theme.muted
        self.root:SetAttribute("Checked", on)
    end
    function btn:layout(w, h, stack)
        local square = stack and 20 or 23
        U.place(self.square, 0, math.floor((h - square) / 2), square, square)
        U.place(self.label, square + 15, stack and 3 or 0, stack and w - square - 15 or 146, stack and 21 or h)
        self.detail.TextXAlignment = stack and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
        U.place(
            self.detail,
            stack and square + 15 or 162,
            stack and 21 or 0,
            w - (stack and square + 15 or 162) - 4,
            stack and 19 or h
        )
    end
    return btn
end
function View.input(parent, name, hint, image, isKey)
    local field = { root = U.fill(parent, name .. "Field", Theme.field) }
    U.corner(field.root, 6)
    field.edge = U.border(field.root, Theme.accent, 0.12, 1.1)
    field.icon, field.paintIcon = U.icon(field.root, image, 16, Theme.muted)
    field.icon.AnchorPoint, field.icon.Position = V(0, 0.5), UDim2.new(0, 13, 0.5, 0)
    field.box = U.make("TextBox", field.root, name, {
        Text = "",
        PlaceholderText = hint,
        PlaceholderColor3 = Theme.muted,
        TextColor3 = Theme.ink,
        TextSize = 13,
        FontFace = Regular,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        MultiLine = false,
        TextWrapped = false,
        SelectionImageObject = UI.focus,
        Active = true,
        Selectable = true,
        Position = O(46, 0),
        Size = UDim2.new(1, isKey and -88 or -54, 1, 0),
    })
    function field:paint()
        local focused = self.box:IsFocused()
        local color = isKey and State.authError and Theme.error or Theme.coral
        self.paintIcon(focused and Theme.accent or Theme.muted)
        U.tween(Life, self.edge, self.edge, 0.10, { Color = color, Transparency = focused and 0 or 0.24 })
    end
    Life:connect(field.box.Focused, function()
        field:paint()
    end)
    Life:connect(field.box.FocusLost, function()
        field:paint()
    end)
    return field
end
function View.lines(page, name)
    return U.fill(page, name, Theme.divider)
end
function View.fitScroll(page, height)
    local position = page.CanvasPosition
    page.CanvasSize = O(0, math.max(0, height))
    local g = State.geometry
    local maxScroll = math.max(0, height * g.scale - page.AbsoluteWindowSize.Y)
    if position.Y > maxScroll then
        page.CanvasPosition = V(0, maxScroll)
    end
end

function View.buildKey()
    local page = UI.routes.Key
    local k = { page = page }
    UI.key = k
    k.heading = View.heading(page, "key", "Key System", "Enter your key to unlock Imp Hub.")
    k.topRule, k.midRule, k.bottomRule =
        View.lines(page, "HeaderDivider"), View.lines(page, "FieldDivider"), View.lines(page, "ActionDivider")
    k.caption = U.label(page, "InsertKey", "Insert Key", 13, Theme.ink, "bold")
    k.captionIcon = U.icon(page, "settings", 10, Theme.disabled)
    k.field = View.input(page, "KeyInput", "Enter your key...", "key", true)
    k.mask = U.label(k.field.root, "KeyMask", "", 13, Theme.ink)
    k.mask.Position, k.mask.Size = k.field.box.Position, k.field.box.Size
    k.mask.ZIndex = 2
    k.mask.Visible = false
    k.reveal = View.bindBusy(U.button(k.field.root, "Show or hide key", function()
        Loader:SetKeyVisible(not Settings.keyVisible)
    end))
    k.reveal.root.AnchorPoint = V(1, 0.5)
    k.reveal.root.Position = UDim2.new(1, -2, 0.5, 0)
    k.reveal.root.Size = UDim2.new(0, 40, 1, 0)
    k.reveal.root.ZIndex = 3
    local _, ink = U.centerIcon(k.reveal.root, "eye", 15, Theme.muted)
    function k.reveal:paint()
        ink((self.hover or Settings.keyVisible) and Theme.accent or Theme.muted)
    end
    k.remember = View.check(page, "Remember Me", "Save your key for next time.", function()
        Prefs.remember(not Settings.remember)
    end, "Remember Me")
    UI.checks[1] = k.remember
    k.rememberIcon = U.icon(k.remember.root, "settings", 10, Theme.disabled)
    k.validate = View.bindBusy(
        U.action(page, "Validate Key", "check", true, function()
            Loader:Validate()
        end),
        function()
            return not State.authorized and not State.closedAttempt
        end
    )
    k.get = View.bindBusy(U.action(page, "Get Key", "external", false, function()
        View.link(REWARD, "Key Link Copied")
    end))
    k.feedback = U.label(page, "ValidationFeedback", "", 11, Theme.error, "medium")
    k.feedback.TextWrapped = true
    k.feedback.TextYAlignment = Enum.TextYAlignment.Top
    Life:connect(k.field.box:GetPropertyChangedSignal("Text"), function()
        View.mask()
        if State.authError and not State.settingKey and State.activity == "Idle" then
            State.authError, State.message = false, nil
            View.paint()
        end
    end)
    Life:connect(k.field.box.Focused, View.mask)
    Life:connect(k.field.box.FocusLost, function(submit)
        View.mask()
        if submit then
            Loader:Validate()
        end
    end)
    Life:connect(k.field.box.ReturnPressedFromOnScreenKeyboard, function()
        if State.route == "Key" and State.visible and View.requireIdle() then
            Loader:Validate()
        end
    end)
end
function View.mask()
    local k = UI.key
    if not State.alive or not k then
        return
    end
    local box = k.field.box
    local hidden = box.Text ~= "" and not Settings.keyVisible and not box:IsFocused()
    box.TextTransparency = hidden and 1 or 0
    k.mask.Visible = hidden
    k.mask.Text = hidden and string.rep("•", math.min(54, utf8.len(box.Text) or #box.Text)) or ""
    k.reveal:paint()
end
function View.actionPair(left, right, x, y, w, h, gap, fraction, threshold)
    if w < (threshold or 362) then
        U.place(left.root, x, y, w, h)
        U.place(right.root, x, y + h + 8, w, h)
        return y + 2 * h + 8
    end
    local first = math.floor((w - gap) * (fraction or 0.5))
    U.place(left.root, x, y, first, h)
    U.place(right.root, x + first + gap, y, w - first - gap, h)
    return y + h
end
function View.layoutKey(g)
    local k = UI.key
    local x, right = g.compact and 16 or 67, g.compact and 16 or 47
    local w = math.max(1, g.viewW - x - right)
    local compact = g.compact or g.viewH < 355
    local top = compact and 13 or 33
    View.placeHeading(k.heading, x, top, w, compact, false)
    local rule = top + (compact and 103 or 128)
    U.place(k.topRule, x, rule, w, 1)
    U.place(k.caption, x, rule + 13, w, 22)
    U.place(k.captionIcon, x + 90, rule + 19, 10, 10)
    local fieldY = rule + 41
    local fieldH = math.max(36, g.touch and g.hit or 0)
    U.place(k.field.root, x, fieldY, w, fieldH)
    local rememberY = fieldY + fieldH + (compact and 10 or 18)
    local rememberH = math.max(g.touch and g.hit or 0, compact and 43 or 50)
    U.place(k.midRule, x, rememberY, w, 1)
    U.place(k.remember.root, x, rememberY + 1, w, rememberH - 1)
    k.remember:layout(w, rememberH - 1, w < 466)
    k.rememberIcon.Visible = w >= 466
    U.place(k.rememberIcon, 134, (rememberH - 10) / 2, 10, 10)
    local bottom = rememberY + rememberH
    U.place(k.bottomRule, x, bottom, w, 1)
    local actionHeight = math.max(41, g.touch and g.hit or 0)
    local last = View.actionPair(k.validate, k.get, x, bottom + (compact and 12 or 19), w, actionHeight, 16, 0.527)
    U.place(k.feedback, x, last + 8, w, 34)
    View.fitScroll(k.page, last + (State.authError and 45 or 17))
end

-- License and truthful operational status ------------------------------------
local AccountRows = {
    { "key", "License Key" },
    { "calendar", "Key Expiration" },
    { "clock", "Time Remaining" },
}
local StatusRows = {
    { "key", "Authentication" },
    { "refresh", "FlowAuth" },
    { "calendar", "License validity" },
    { "games", "Current game" },
    { "info", "Game catalog" },
}
function View.fact(parent, glyph, title)
    local row = { root = U.make("Frame", parent, title) }
    row.icon = U.icon(row.root, glyph, 17, Theme.muted)
    row.label = U.label(row.root, "Label", title, 13, Theme.ink, "medium")
    row.value = U.label(row.root, "Value", "", 12, Theme.secondary, "medium", Enum.TextXAlignment.Right)
    row.rule = View.lines(row.root, "Divider")
    return row
end
function View.placeFact(row, x, y, w, h, stack, tail)
    tail = tail or 0
    U.place(row.root, x, y, w, h)
    U.place(row.icon, 8, stack and 8 or (h - 17) / 2, 17, 17)
    U.place(row.label, 41, stack and 2 or 0, stack and w - 49 - tail or w * 0.46 - 34, stack and 27 or h)
    row.value.TextXAlignment = stack and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
    U.place(
        row.value,
        stack and 41 or w * 0.46,
        stack and 24 or 0,
        stack and w - 49 - tail or w * 0.54 - 7 - tail,
        stack and h - 25 or h
    )
    U.place(row.rule, 0, h - 1, w, 1)
end
function View.buildAccount()
    local a = { page = UI.routes.Account, rows = {} }
    UI.account = a
    a.heading = View.heading(a.page, "account", "Account", "Your license and account details.")
    a.plan = U.fill(a.page, "Plan", Theme.field)
    U.corner(a.plan, 8)
    a.edge = U.border(a.plan, Theme.border, 0, 1.1)
    a.tone = U.gradient(a.plan, Color3.new(1, 1, 1), C(155, 150, 165), 14)
    a.tile = U.fill(a.plan, "PlanIcon", Theme.raised)
    U.corner(a.tile, 7)
    a.crown = U.centerIcon(a.tile, "crown", 31, Theme.coral)
    a.person = U.centerIcon(a.tile, "account", 25, Theme.secondary)
    a.planLabel = U.label(a.plan, "Label", "Plan", 12, Theme.secondary)
    a.planText = U.label(a.plan, "Value", "Not authenticated", 22, Theme.ink, "bold")
    a.badge = U.fill(a.plan, "LicenseState", Theme.raised)
    U.corner(a.badge, 6)
    a.badgeStroke = U.border(a.badge, Theme.border, 0.20)
    a.badgeIcon, a.badgeInk = U.icon(a.badge, "check", 14, Theme.green)
    a.badgeText = U.middle(a.badge, "State", "", 12, Theme.secondary, "medium")
    for _, spec in ipairs(AccountRows) do
        a.rows[#a.rows + 1] = View.fact(a.page, spec[1], spec[2])
    end
    a.copy = View.bindBusy(
        U.button(a.rows[1].root, "Copy verified license key", function()
            if not State.authorized or not State.key then
                return
            end
            local ok, result = U.call(U.cap("setclipboard", "toclipboard", "writeclipboard"), State.key)
            if not State.alive then
                return
            end
            if ok and result ~= false then
                Loader:Toast({ Type = "success", Title = "License Key Copied", Subtitle = "Copied to your clipboard." })
            else
                Loader:Toast({
                    Type = "warning",
                    Title = "Could Not Copy",
                    Subtitle = "Clipboard access is unavailable.",
                })
            end
        end),
        function()
            return State.authorized
                and State.key ~= nil
                and Auth.remaining() ~= 0
                and U.cap("setclipboard", "toclipboard", "writeclipboard") ~= nil
        end
    )
    U.centerIcon(a.copy.root, "copy", 16, Theme.ink)
    a.refresh = View.bindBusy(U.action(a.page, "Refresh", "refresh", false, Auth.refreshNow), function()
        return State.authorized and State.callbacks.Refresh ~= nil
    end)
    a.clear = View.bindBusy(
        U.action(a.page, "Clear Saved Key", "erase", true, function()
            Loader:ForgetSavedKey()
        end),
        function()
            return State.callbacks.ForgetKey ~= nil
        end
    )
    a.note = U.label(a.page, "AccountActions", "", 11, Theme.muted)
    a.note.TextWrapped = true
    a.note.TextYAlignment = Enum.TextYAlignment.Top
end
function View.layoutAccount(g)
    local a = UI.account
    local x, right = g.compact and 16 or 50, g.compact and 16 or 36
    local w = math.max(1, g.viewW - x - right)
    local compact = g.compact or g.viewH < 355
    local stack = w < 485
    local short = compact and g.viewH < 355
    local top = compact and 8 or 20
    View.placeHeading(a.heading, x, top, w, compact, short)
    local planY = top + (short and 80 or compact and 93 or 117)
    local planH = compact and 61 or 73
    U.place(a.plan, x, planY, w, planH)
    local tile = compact and 40 or 50
    local left = compact and 10 or 16
    U.place(a.tile, left, (planH - tile) / 2, tile, tile)
    local contentX = left + tile + 14
    local badgeW = compact and 68 or 84
    local infoW = w - contentX - badgeW - left - 6
    a.planText.TextSize = compact and 16 or 22
    U.place(a.planLabel, contentX, 10, infoW, 20)
    U.place(a.planText, contentX, 27, infoW, 30)
    U.place(a.badge, w - left - badgeW, (planH - 28) / 2, badgeW, 28)
    U.place(a.badgeIcon, 8, 7, 14, 14)
    U.place(a.badgeText, 0, 0, badgeW, 28)
    local y = planY + planH + 10
    local h = stack and 47 or short and 35 or 40
    for i, row in ipairs(a.rows) do
        View.placeFact(row, x, y, w, h, stack, i == 1 and 40 or 0)
        y += h
    end
    U.place(a.copy.root, w - 40, 0, 40, h)
    local last = View.actionPair(
        a.refresh,
        a.clear,
        x,
        y + (compact and 12 or 16),
        w,
        math.max(41, g.touch and g.hit or 0),
        compact and 10 or 15,
        0.494,
        330
    )
    U.place(a.note, x, last + 8, w, 29)
    View.fitScroll(a.page, last + 42)
end

function View.buildStatus()
    local page = UI.routes.Status
    local t = { page = page, rows = {} }
    UI.status = t
    t.heading = View.heading(page, "info", "Status", "Authentication and game support.")
    for _, spec in ipairs(StatusRows) do
        t.rows[#t.rows + 1] = View.fact(page, spec[1], spec[2])
    end
    t.note = U.label(page, "StatusDetail", "", 11, Theme.muted)
    t.note.TextWrapped = true
    t.note.TextYAlignment = Enum.TextYAlignment.Top
end
function View.layoutStatus(g)
    local t = UI.status
    local x, right = g.compact and 16 or 50, g.compact and 16 or 36
    local w = math.max(1, g.viewW - x - right)
    local top = g.compact and 8 or 21
    local short = g.compact and g.viewH < 355
    View.placeHeading(t.heading, x, top, w, g.compact, short)
    local y = top + (short and 80 or g.compact and 94 or 120)
    local stack = w < 420
    local h = stack and 47 or short and 39 or 42
    for _, row in ipairs(t.rows) do
        View.placeFact(row, x, y, w, h, stack)
        y += h
    end
    U.place(t.note, x, y + 12, w, 45)
    View.fitScroll(t.page, y + 63)
end

function Auth.remaining(info)
    info = info or State.info
    if not info or info.tier == "keyless" then
        return nil
    end
    if info.seconds == math.huge then
        return math.huge
    end
    return info.deadline and math.max(0, info.deadline - os.clock()) or nil
end
function Auth.duration(seconds)
    if seconds == math.huge then
        return "No time limit"
    end
    if seconds == nil then
        return "Unavailable"
    end
    if seconds <= 0 then
        return "0m"
    end
    local minutes = math.floor(seconds / 60)
    if minutes == 0 then
        return "<1m"
    end
    return string.format("%dd %02dh %02dm", math.floor(minutes / 1440), math.floor(minutes / 60) % 24, minutes % 60)
end
function Auth.mask(key)
    if type(key) ~= "string" or key == "" then
        return "Unavailable"
    end
    local len = utf8.len(key)
    if not len or len < 9 then
        return "****"
    end
    local suffix = key:sub(utf8.offset(key, -4))
    local prefix, middle, last = key:match("^([%w]+)%-(.+)%-([%w]+)$")
    if prefix and #prefix <= 6 and #last == 4 then
        local masked = middle:gsub("[^%-]+", "****")
        return prefix .. "-" .. masked:sub(1, 18) .. "-" .. suffix
    end
    return "••••-" .. suffix
end

function View.account()
    Life:remove("countdown")
    local a, t = UI.account, UI.status
    local confirmed = State.authorized
    local tier = confirmed and State.info and State.info.tier or nil
    local remaining = confirmed and Auth.remaining() or nil
    local expired = confirmed and remaining == 0
    local premium = tier == "premium"
    local hasTier = tier ~= nil
    local keyless = tier == "keyless"
    local label = not confirmed and "Not authenticated"
        or keyless and "Keyless"
        or premium and "Premium"
        or tier == "free" and "Free"
        or "Unavailable"
    if not confirmed and State.geometry.compact then
        label = "Not signed in"
    end
    local tone = premium and not expired and Theme.coral or Theme.ink
    a.planText.Text, a.planText.TextColor3 = label, tone
    a.plan.BackgroundColor3 = premium and not expired and Theme.field:Lerp(Theme.coral,0.13) or Theme.field
    a.tile.BackgroundColor3 = premium and not expired and Theme.raised:Lerp(Theme.coral,0.25) or Theme.raised
    a.edge.Color = premium and not expired and Theme.coral or Theme.border
    a.crown.Visible, a.person.Visible = premium, not premium
    a.badgeText.Text = expired and "Expired" or confirmed and (hasTier and "Active" or "Verified") or "Inactive"
    local badgeInk = expired and Theme.error or confirmed and Theme.green or Theme.muted
    a.badgeText.TextColor3, a.badgeStroke.Color = badgeInk, badgeInk
    a.badge.BackgroundColor3 = confirmed and not expired and Theme.deepGreen or Theme.raised
    a.badgeIcon.Visible = confirmed and not expired and not State.geometry.compact
    a.badgeInk(badgeInk)
    a.badgeText.Position = O(a.badgeIcon.Visible and 11 or 0, 0)
    a.rows[1].value.Text = not confirmed and "Not authenticated"
        or keyless and "No key required"
        or Auth.mask(State.key)
    local date = "Unavailable"
    if expired then
        date = "Expired"
    elseif remaining == math.huge then
        date = "Never expires"
    elseif remaining and State.info.untilUnix then
        local ok, result = pcall(os.date, "!%b %d, %Y %I:%M %p", math.floor(State.info.untilUnix))
        if ok and type(result) == "string" then
            date = result .. " UTC"
        end
    end
    a.rows[2].value.Text = not confirmed and "Not authenticated" or keyless and "Not applicable" or date
    a.rows[3].value.Text = not confirmed and "Not authenticated"
        or keyless and "Not applicable"
        or Auth.duration(remaining)
    a.rows[3].value.TextColor3 = confirmed and remaining ~= nil and Theme.coral or Theme.secondary
    a.copy.root.Visible = State.key ~= nil and not keyless
    a.note.Text = State.callbacks.Refresh and "Clearing a saved key does not sign you out."
        or "License refresh isn't available. Clearing a saved key does not sign you out."
    t.rows[1].value.Text = expired and "Expired"
        or confirmed and "Authenticated"
        or State.activity == "Validating" and (State.restoring and "Restoring saved key" or "Validating")
        or State.authError and "Not authenticated"
        or "Awaiting key"
    t.rows[2].value.Text = State.provider
    t.rows[3].value.Text = not confirmed and "Not authenticated"
        or expired and "Expired"
        or keyless and "Keyless"
        or remaining == nil and "Expiry unavailable"
        or "Valid"
    t.note.Text = State.authError and (State.message or "")
        or "Service status reflects the last verification, not live uptime."
    if
        State.visible
        and (State.route == "Account" or State.route == "Status")
        and remaining
        and remaining > 0
        and remaining < math.huge
    then
        local untilChange = math.max(0.12, remaining % 60 + 0.03)
        Life:later("countdown", math.min(remaining + 0.03, untilChange), function()
            View.account()
            a.copy:enable(
                View.requireIdle()
                    and State.key ~= nil
                    and Auth.remaining() ~= 0
                    and U.cap("setclipboard", "toclipboard", "writeclipboard") ~= nil
            )
        end)
    end
end

-- Settings and the same preference format read by Imp Hub. Only the host reads or
-- writes the saved key in RequireKey mode; ImpKey stores no credential itself.
function Prefs.load()
    local read, exists = U.cap("readfile", "read_file"), U.cap("isfile", "is_file")
    if not read or not exists then
        return
    end
    pcall(function()
        if not exists(PREFS_FILE) then
            return
        end
        local raw = read(PREFS_FILE)
        if type(raw) ~= "string" or #raw > 4096 then
            return
        end
        local data = Services.Http:JSONDecode(raw)
        if type(data) ~= "table" or data.Version ~= 1 then
            return
        end
        Settings.scale = math.clamp(U.number(data.UIScale, 1), 0.85, 1.15)
        if type(data.Theme) == "string" and View.palettes[data.Theme] then Settings.theme = data.Theme end
        for _, item in ipairs(View.accents) do if item[1] == data.Accent then Settings.accent = item[1] break end end
        Settings.speed = math.clamp(U.number(data.AnimationSpeed, 1), 0.5, 2)
        if data.ToggleKey == "None" then Settings.toggle = nil
        elseif type(data.ToggleKey) == "string" then
            local valid, key = pcall(function() return Enum.KeyCode[data.ToggleKey] end)
            if valid and key and key ~= Enum.KeyCode.Unknown then Settings.toggle = key end
        end
        if type(data.RememberMe) == "boolean" then
            Settings.remember = data.RememberMe
        end
        if type(data.ReducedMotion) == "boolean" then
            Settings.reduced = data.ReducedMotion
        end
        if type(data.CommunityDismissed) == "boolean" then
            Settings.communityDismissed = data.CommunityDismissed
        end
        if type(data.Language) == "string" and View.languages[data.Language] then Settings.language = data.Language end
        Settings.autoLanguage = data.AutoLanguage == true
        Prefs.note = "Preferences restored from this device."
    end)
end
function Prefs.save()
    if not Prefs.dirty then
        return true
    end
    if Prefs.saving then
        return false
    end
    local write = U.cap("writefile", "write_file")
    if not write then
        Prefs.note = "Preferences are session-only on this client."
        return false
    end
    Prefs.saving = true
    local saved
    repeat
        local version = Prefs.version
        local ok, result = pcall(function()
            local make, exists = U.cap("makefolder", "make_folder"), U.cap("isfolder", "is_folder")
            if make and (not exists or not exists("ImpHub")) then
                pcall(make, "ImpHub")
            end
            return write(
                PREFS_FILE,
                Services.Http:JSONEncode({
                    Version = 1,
                    Language = Settings.language,
                    AutoLanguage = Settings.autoLanguage,
                    UIScale = Settings.scale,
                    Theme = Settings.theme,
                    Accent = Settings.accent,
                    AnimationSpeed = Settings.speed,
                    ToggleKey = Settings.toggle and Settings.toggle.Name or "None",
                    RememberMe = Settings.remember,
                    ReducedMotion = Settings.reduced,
                    CommunityDismissed = Settings.communityDismissed,
                })
            )
        end)
        saved = ok and result ~= false
        Prefs.dirty = not saved or Prefs.version ~= version
        if version == Prefs.version then
            break
        end
    until false
    Prefs.saving = false
    Prefs.note = saved and "Preferences saved on this device." or "Could not save preferences on this device."
    return saved
end
function Prefs.changed(sync)
    Prefs.version = (Prefs.version or 0) + 1
    Prefs.dirty = true
    if sync then
        Life:remove("preferences")
        return Prefs.save()
    end
    Life:later("preferences", 0.20, function()
        Prefs.save()
        if State.alive then
            View.paint()
        end
    end)
    return true
end
function Prefs.available()
    -- These are the exact names read by Imp HubScript, as distinct from optional
    -- UI preference aliases. Don't promise saving if only the aliases exist.
    return State.callbacks.ForgetKey ~= nil
        and U.cap("readfile") ~= nil
        and U.cap("isfile") ~= nil
        and U.cap("writefile") ~= nil
end
function Prefs.remember(value)
    if not View.requireIdle() then
        return false, "busy"
    end
    if not Prefs.available() then
        return false, "storage_unavailable"
    end
    if Settings.remember == value then
        return true
    end
    -- Serialize opt-out with validation. Persist OFF before calling the host's
    -- removal callback so a prompt restart cannot normally hydrate an old opt-in.
    State.activity = value and "SavingPreferences" or "ForgettingKey"
    Settings.remember = value
    View.paint()
    local saved = Prefs.changed(true)
    local removed = true
    if not value and State.alive then
        local ok, result = U.call(State.callbacks.ForgetKey, Loader)
        removed = ok and result == true
    end
    if not State.alive then
        return false, "destroyed"
    end
    State.activity = "Idle"
    View.paint()
    if not removed then
        Loader:Toast({
            Type = "warning",
            Title = "Saved Key Not Removed",
            Subtitle = "Remember Me is off for this session. Try clearing the saved key again.",
        })
        return false, "delete_failed"
    end
    if not saved then
        Loader:Toast({ Type = "warning", Title = "Preferences Not Saved", Subtitle = Prefs.note })
    end
    return true
end
function View.buildSettings()
    local t = { page = UI.routes.Settings }
    UI.settings = t
    t.heading = View.heading(t.page, "settings", "Settings", "Manage saved keys and interface motion.")
    t.remember = View.check(t.page, "Remember Me", "Use an authenticated key on the next launch.", function()
        Prefs.remember(not Settings.remember)
    end, "Settings Remember Me")
    t.motion = View.check(t.page, "Reduce Motion", "Limit decorative transitions.", function()
        Loader:SetReducedMotion(not Settings.reduced)
    end)
    View.bindBusy(t.motion)
    UI.checks[2] = t.remember
    t.clear = View.bindBusy(
        U.action(t.page, "Clear Saved Key", "erase", false, function()
            Loader:ForgetSavedKey()
        end),
        function()
            return State.callbacks.ForgetKey ~= nil
        end
    )
    t.topRule, t.midRule, t.bottomRule =
        View.lines(t.page, "HeaderDivider"),
        View.lines(t.page, "PreferenceDivider"),
        View.lines(t.page, "ActionDivider")
    t.note = U.label(t.page, "Persistence", "", 11, Theme.muted)
    t.note.TextWrapped = true
    t.note.TextYAlignment = Enum.TextYAlignment.Top
end
function View.layoutSettings(g)
    local t = UI.settings
    local x, right = g.compact and 16 or 67, g.compact and 16 or 47
    local w = math.max(1, g.viewW - x - right)
    local y = g.compact and 10 or 23
    View.placeHeading(t.heading, x, y, w, g.compact, false)
    y += g.compact and 106 or 122
    local h = math.max(50, g.touch and g.hit or 0)
    U.place(t.topRule, x, y, w, 1)
    U.place(t.remember.root, x, y + 1, w, h)
    t.remember:layout(w, h, w < 530)
    y += h + 1
    U.place(t.midRule, x, y, w, 1)
    U.place(t.motion.root, x, y + 1, w, h)
    t.motion:layout(w, h, w < 530)
    y += h + 1
    U.place(t.bottomRule, x, y, w, 1)
    U.place(t.clear.root, x, y + 16, math.min(w, 236), math.max(41, g.touch and g.hit or 0))
    U.place(t.note, x, y + 74, w, 55)
    View.fitScroll(t.page, y + 137)
end

-- Appearance: one additional Settings subtab, using live controls rather than mockups.
function View.buildAppearance()
    local a = { page = UI.routes.Appearance, rows = {}, swatches = {}, themes = {} }
    UI.appearance = a
    a.heading = View.heading(a.page, "settings", "Appearance", "Customize the look and feel of Imp Hub.")
    a.panel = U.fill(a.page, "AppearanceControls", Theme.surface)
    U.corner(a.panel, 9)
    U.border(a.panel, Theme.border, 0.24)
    local function row(name, detail)
        local r = { root = U.make("Frame", a.panel, name) }
        r.title = U.label(r.root, "Title", name, 14, Theme.ink, "bold")
        r.detail = U.label(r.root, "Description", detail, 11, Theme.secondary)
        r.line = U.fill(r.root, "Divider", Theme.divider)
        a.rows[#a.rows+1] = r
        return r
    end
    local function changeTheme()
        if not View.applyPalette() then
            Loader:Toast({Type="warning",Title="Appearance Not Applied",Subtitle="Could not update the interface palette."})
            return
        end
        Prefs.changed(false)
        View.paint()
        for _, tab in pairs(UI.sides) do tab:paint() end
        View.strip(false)
    end
    local theme = row("Theme", "Choose a visual theme.")
    for _, name in ipairs({"Imp Dark","Midnight","OLED"}) do
        local b = View.bindBusy(U.action(theme.root, name, "check", false, function()
            Settings.theme = name
            changeTheme()
        end))
        b.label.TextSize = 11
        b:setText(name)
        a.themes[#a.themes+1] = { name=name, button=b }
    end
    local accent = row("Accent Color", "Set the primary interface color.")
    for _, item in ipairs(View.accents) do
        local b = View.bindBusy(U.button(accent.root, item[1], function()
            Settings.accent = item[1]
            changeTheme()
        end))
        b.root.BackgroundTransparency = 0
        b.root.BackgroundColor3 = item[2]
        b.root:SetAttribute("FixedPalette", true)
        U.corner(b.root, 6)
        local edge = U.border(b.root, Theme.ink, 0.8, 1.3)
        local check = U.centerIcon(b.root, "check", 14, Theme.black)
        a.swatches[#a.swatches+1] = { name=item[1], button=b, edge=edge, check=check }
    end
    local scale = row("UI Scale", "Adjust the overall interface size.")
    a.scaleValue = U.label(scale.root, "Value", "", 12, Theme.ink, "bold")
    a.scaleValue.TextXAlignment = Enum.TextXAlignment.Right
    a.scaleTrack = U.fill(scale.root, "ScaleTrack", Theme.field)
    U.corner(a.scaleTrack, 5)
    a.scaleFill = U.fill(a.scaleTrack, "Fill", Theme.coral)
    U.corner(a.scaleFill, 5)
    a.scaleThumb = U.fill(a.scaleTrack, "Thumb", Theme.ink, { AnchorPoint=V(0.5,0.5), Size=O(14,14) })
    U.corner(a.scaleThumb, 8)
    a.scaleHit = U.make("TextButton", scale.root, "AdjustScale", { Text="", Active=true, AutoButtonColor=false, Selectable=false })
    -- Preview while dragging; apply the layout once at release to avoid
    -- resizing the track under the pointer and changing the slider's mapping.
    local function updateScale(io)
        local x = (io.Position.X - a.scaleTrack.AbsolutePosition.X) / math.max(1,a.scaleTrack.AbsoluteSize.X)
        a.pendingScale = math.clamp(math.floor((0.85 + 0.30 * math.clamp(x,0,1))*100+0.5)/100,0.85,1.15)
        View.paintAppearance()
    end
    Life:connect(a.scaleHit.InputBegan,function(io)
        if not View.requireIdle() or a.drag then return end
        if io.UserInputType ~= Enum.UserInputType.MouseButton1 and io.UserInputType ~= Enum.UserInputType.Touch then return end
        a.drag = io
        updateScale(io)
    end)
    Life:connect(Services.Input.InputChanged,function(io)
        if a.drag and (io == a.drag or (a.drag.UserInputType == Enum.UserInputType.MouseButton1 and io.UserInputType == Enum.UserInputType.MouseMovement)) then updateScale(io) end
    end)
    Life:connect(Services.Input.InputEnded,function(io)
        if io ~= a.drag then return end
        local value = a.pendingScale
        a.drag, a.pendingScale = nil,nil
        if value and View.requireIdle() then Loader:SetUIScale(value) end
        View.paintAppearance()
    end)
    Life:connect(Services.Input.WindowFocusReleased,function()
        a.drag,a.pendingScale=nil,nil
        View.paintAppearance()
    end)
    local motion = row("Reduce Motion", "Limit decorative animations.")
    a.motion = View.bindBusy(View.check(motion.root, "Reduce Motion", "", function() Loader:SetReducedMotion(not Settings.reduced) end))
    local speed = row("Animation Speed", "Control transition speed.")
    a.speed = View.bindBusy(U.action(speed.root, "Normal", "refresh", false, function()
        Settings.speed = Settings.speed == 0.5 and 1 or Settings.speed == 1 and 1.5 or Settings.speed == 1.5 and 2 or 0.5
        Prefs.changed(false)
        View.paintAppearance()
    end))
    local bind = row("Toggle Keybind", "Show or hide the Imp Hub interface.")
    a.bind = View.bindBusy(U.action(bind.root, "RightShift", "settings", false, function()
        State.captureToggle = true
        View.paintAppearance()
        Life:later("capture-toggle", 8, function() State.captureToggle=nil; View.paintAppearance() end)
    end),function() return Services.Input.KeyboardEnabled end)
    a.unbind = View.bindBusy(U.action(bind.root, "Clear", "x", false, function()
        State.captureToggle=nil
        Life:remove("capture-toggle")
        Loader:SetToggleKey(nil)
    end),function() return Settings.toggle ~= nil end)
    a.preview = U.fill(a.page, "LivePreview", Theme.surface)
    U.corner(a.preview,9)
    U.border(a.preview,Theme.accent,0.55)
    a.previewTitle=U.label(a.preview,"Title","Live Preview",15,Theme.ink,"bold")
    a.previewDetail=U.label(a.preview,"Detail","Your current appearance settings.",11,Theme.secondary)
    a.mock=U.fill(a.preview,"PreviewWindow",Theme.bg)
    a.mock.AnchorPoint=V(0.5,0.5)
    a.mockScale=U.make("UIScale",a.mock,"PreviewScale",{Scale=1})
    U.corner(a.mock,7)
    U.border(a.mock,Theme.accent,0.35)
    a.mockHeader=U.fill(a.mock,"Header",Theme.raised)
    U.corner(a.mockHeader,5)
    a.mockLogo=U.icon(a.mockHeader,"brand",16,Theme.coral)
    a.mockTitle=U.label(a.mockHeader,"Title","Imp Hub",13,Theme.ink,"bold")
    a.mockSide=U.fill(a.mock,"Sidebar",Theme.sidebar)
    a.mockMark=U.fill(a.mockSide,"Selection",Theme.darkCoral)
    U.corner(a.mockMark,4)
    a.mockIcon=U.centerIcon(a.mockMark,"games",13,Theme.coral)
    a.mockRows={}
    for i=1,3 do
        local card=U.fill(a.mock,"PreviewCard",Theme.field)
        U.corner(card,4)
        local art=U.fill(card,"Artwork",Theme.selected)
        U.corner(art,3)
        U.centerIcon(art,"games",12,Theme.muted)
        local title=U.fill(card,"TitleLine",Theme.secondary)
        U.corner(title,2)
        local sub=U.fill(card,"DetailLine",Theme.muted)
        U.corner(sub,2)
        local action=U.fill(card,"Action",Theme.coral)
        U.corner(action,4)
        U.centerIcon(action,"check",11,Theme.black)
        a.mockRows[i]={root=card,art=art,title=title,sub=sub,action=action}
    end
    a.summary=U.label(a.preview,"Summary","",11,Theme.secondary)
    a.summary.TextWrapped=true
end
function View.paintAppearance()
    local a=UI.appearance
    if not a or not State.alive then return end
    for _, item in ipairs(a.themes) do
        item.button:setText(item.name)
        local selected=item.name==Settings.theme
        item.button.scope:remove(item.button)
        item.button.root.BackgroundColor3=selected and Theme.darkCoral or Theme.field
        item.button.edge.Color=selected and Theme.coral or Theme.border
        item.button.edge.Thickness=selected and 2 or 1
        item.button.label.TextColor3=selected and Theme.coral or Theme.ink
        item.button.inkIcon(item.button.label.TextColor3)
    end
    for _, item in ipairs(a.swatches) do
        item.check.Visible=item.name==Settings.accent
        item.edge.Transparency=item.name==Settings.accent and 0 or 0.8
    end
    local scale=a.pendingScale or Settings.scale
    local factor=math.clamp((scale-0.85)/0.30,0,1)
    a.scaleValue.Text=tostring(math.floor(scale*100+0.5)).."%"
    a.scaleFill.Size=S(factor,1)
    a.scaleThumb.Position=S(factor,0.5)
    a.motion.checked=Settings.reduced
    a.motion:paint()
    a.speed:setText(Settings.speed==0.5 and "Slow" or Settings.speed==1 and "Normal" or Settings.speed==1.5 and "Fast" or Settings.speed==2 and "Very Fast" or tostring(Settings.speed).."x")
    a.bind:setText(State.captureToggle and "Press a key..." or (Settings.toggle and Settings.toggle.Name or "None"))
    a.mockScale.Scale=scale/1.15
    a.summary.Text=Settings.theme.." · "..Settings.accent.." · "..a.scaleValue.Text
end
function View.layoutAppearance(g)
    local a=UI.appearance
    if not a then return end
    local pad=g.compact and 12 or 20
    local width=math.max(1,g.viewW-pad*2)
    local stacked=width<590
    local panelW=stacked and width or math.floor(width*0.62)
    local previewW=stacked and width or width-panelW-10
    local y= g.compact and 8 or 14
    View.placeHeading(a.heading,pad,y,width,g.compact,true)
    y+=77
    local rowH= g.touch and 84 or 76
    local panelH=rowH*#a.rows+12
    U.place(a.panel,pad,y,panelW,panelH)
    local inner=math.max(1,panelW-20)
    local controlH=g.touch and 32 or 30
    for i,r in ipairs(a.rows) do
        U.place(r.root,10,6+(i-1)*rowH,inner,rowH)
        U.place(r.title,0,2,inner,18)
        U.place(r.detail,0,20,inner,16)
        U.place(r.line,0,rowH-1,inner,1)
        r.line.Visible=i<#a.rows
    end
    local cy=38
    local themeW=math.floor((inner-8)/3)
    for i,item in ipairs(a.themes) do U.place(item.button.root,(i-1)*(themeW+4),cy,themeW,controlH) end
    local sw=math.max(15,math.min(32,math.floor((inner-30)/7)))
    for i,item in ipairs(a.swatches) do U.place(item.button.root,(i-1)*(sw+5),cy,sw,sw) end
    U.place(a.scaleTrack,7,cy+11,math.max(1,inner-76),7)
    U.place(a.scaleHit,0,cy,math.max(1,inner-62),controlH)
    U.place(a.scaleValue,inner-57,cy,57,controlH)
    U.place(a.motion.root,0,cy,inner,controlH)
    a.motion:layout(inner,controlH,false)
    a.motion.detail.Visible=false
    U.place(a.speed.root,0,cy,math.min(inner,150),controlH)
    local clearW=math.min(78,math.floor(inner*0.35))
    U.place(a.bind.root,0,cy,math.max(1,inner-clearW-6),controlH)
    U.place(a.unbind.root,inner-clearW,cy,clearW,controlH)
    local py=stacked and y+panelH+10 or y
    U.place(a.preview,stacked and pad or pad+panelW+10,py,previewW,244)
    U.place(a.previewTitle,12,9,previewW-24,20)
    U.place(a.previewDetail,12,30,previewW-24,17)
    local mw=math.max(1,previewW-24)
    U.place(a.mock,previewW/2,132,mw,154)
    U.place(a.mockHeader,0,0,mw,24)
    U.place(a.mockLogo,7,4,16,16)
    U.place(a.mockTitle,28,0,mw-30,24)
    U.place(a.mockSide,0,24,32,130)
    U.place(a.mockMark,4,15,24,24)
    for i,r in ipairs(a.mockRows) do
        local rw=math.max(1,mw-44)
        U.place(r.root,38,30+(i-1)*39,rw,34)
        U.place(r.art,4,4,34,26)
        U.place(r.title,44,7,math.max(1,rw-79),4)
        U.place(r.sub,44,18,math.max(1,(rw-79)*0.7),3)
        U.place(r.action,rw-26,7,21,20)
    end
    U.place(a.summary,12,213,previewW-24,26)
    View.fitScroll(a.page,math.max(y+panelH,py+244)+12)
end

-- Language: selectable native-language cards and a responsive information panel.
function View.setLanguage(code, automatic)
    if not View.languages[code] then return false end
    Settings.language, Settings.autoLanguage = code, automatic == true
    View.refreshLanguage()
    Prefs.changed(false)
    View.paint()
    View.layout(false)
    View.refreshLanguage()
    return true
end
function View.buildLanguage()
    local l={page=UI.routes.Language,cards={}}
    UI.language=l
    l.heading=View.heading(l.page,"info","Language","Change the interface language of Imp Hub.")
    l.panel=U.fill(l.page,"Languages",Theme.surface)
    U.corner(l.panel,10); U.border(l.panel,Theme.border,0.20)
    l.title=U.label(l.panel,"Title","Language",16,Theme.ink,"bold")
    l.info=U.label(l.panel,"Description","Change the interface language of Imp Hub.",11,Theme.secondary)
    local flagColors={en={C(184,41,58),C(245,245,246),C(42,66,133)},es={C(185,35,49),C(247,198,58),C(185,35,49)},pt={C(30,145,75),C(244,206,53),C(37,83,158)},fr={C(34,66,160),C(245,245,246),C(220,48,63)},it={C(35,153,90),C(245,245,246),C(214,54,63)},de={C(25,25,28),C(202,39,47),C(244,193,52)},ru={C(245,245,246),C(46,83,174),C(207,47,53)},zh={C(220,42,47),C(247,208,55)},ja={C(245,245,246),C(196,34,62)}}
    local function flag(parent,code)
        local c=flagColors[code]
        local root=U.fill(parent,"Flag",c[1])
        root:SetAttribute("FixedPalette",true)
        root.ClipsDescendants=true; U.corner(root,4)
        local function part(name,color,pos,size,round)
            local p=U.fill(root,name,color,{Position=pos,Size=size})
            p:SetAttribute("FixedPalette",true)
            if round then U.corner(p,round) end
            return p
        end
        if code=="en" then
            for i=0,5 do part("Stripe",c[2],S(0,(i*2+1)/13),S(1,1/13)) end
            part("Canton",c[3],S(0,0),S(.46,.54))
        elseif code=="fr" or code=="it" then
            for i=2,3 do part("Band",c[i],S((i-1)/3,0),S(1/3,1)) end
        elseif code=="pt" then
            local diamond=part("Diamond",c[2],S(.5,.5),S(.48,.67)); diamond.AnchorPoint=V(.5,.5); diamond.Rotation=45
            local dot=part("Disc",c[3],S(.33,.26),S(.34,.48),20)
        elseif code=="zh" then
            local star=U.middle(root,"NativeLanguage","★",15,c[2],"bold"); star.Position=S(.05,.04);star.Size=S(.44,.62);star:SetAttribute("FixedPalette",true)
        elseif code=="ja" then
            part("Disc",c[2],S(.32,.23),S(.36,.54),20)
        elseif code=="es" then
            part("Band",c[2],S(0,.25),S(1,.5))
        else
            for i=2,3 do part("Band",c[i],S(0,(i-1)/3),S(1,1/3)) end
        end
        return root
    end
    for _, code in ipairs(View.languageOrder) do
        local info=View.languages[code]
        local b=View.bindBusy(U.button(l.panel,"Language_"..code,function() View.setLanguage(code,false) end))
        b.root.BackgroundTransparency=0; U.corner(b.root,8)
        local edge=U.border(b.root,Theme.border,0.15)
        local emblem=flag(b.root,code)
        local native=U.label(b.root,"NativeLanguage",info[1],13,Theme.ink,"bold")
        native.FontFace=Font.fromEnum(Enum.Font.GothamMedium)
        local subtitle=U.label(b.root,"LanguageName",info[2],10,Theme.secondary)
        subtitle.FontFace=Font.fromEnum(Enum.Font.Gotham)
        local check=U.centerIcon(b.root,"check",13,Theme.black)
        check.AnchorPoint=V(0,0)
        local indicator=U.fill(b.root,"Selected",Theme.coral)
        U.corner(indicator,20)
        check.Parent=indicator;check.AnchorPoint=V(.5,.5);check.Position=S(.5,.5)
        function b:paint()
            local selected=Settings.language==code
            self.root.BackgroundColor3=selected and Theme.darkCoral or self.hover and Theme.hover or Theme.field
            edge.Color=selected and Theme.coral or Theme.border
            edge.Thickness=selected and 1.6 or 1
            indicator.BackgroundColor3=Theme.coral
            indicator.Visible=selected
        end
        l.cards[#l.cards+1]={button=b,flag=emblem,native=native,subtitle=subtitle,indicator=indicator}
    end
    l.autoPanel=U.fill(l.page,"AutoLanguage",Theme.surface)
    U.corner(l.autoPanel,9); U.border(l.autoPanel,Theme.border,0.25)
    l.auto=View.bindBusy(View.check(l.autoPanel,"Auto-detect Language","Use your Roblox language automatically.",function()
        local automatic=not Settings.autoLanguage
        View.setLanguage(automatic and View.detectLanguage() or Settings.language,automatic)
    end))
    l.note=U.fill(l.page,"LanguageNotice",Theme.surface)
    U.corner(l.note,8); U.border(l.note,Theme.accent,0.65)
    l.noteIcon=U.icon(l.note,"info",19,Theme.accent)
    l.noteTitle=U.label(l.note,"Title","Applied immediately",13,Theme.ink,"bold")
    l.noteBody=U.label(l.note,"Description","Some texts may remain in English.",11,Theme.secondary);l.noteBody.TextWrapped=true

end
function View.paintLanguage()
    local l=UI.language
    if not l or not State.alive then return end
    for _,card in ipairs(l.cards) do card.button:paint() end
    l.auto.checked=Settings.autoLanguage
    l.auto:paint()
end
function View.layoutLanguage(g)
    local l=UI.language
    if not l then return end
    local pad=g.compact and 12 or 20
    local width=math.max(1,g.viewW-pad*2)
    local mainW=width
    local y=8
    View.placeHeading(l.heading,pad,y,width,g.compact,true); y+=76
    local cols=mainW>=440 and 3 or mainW>=225 and 2 or 1
    local gap=6
    local cellW=math.max(1,math.floor((mainW-20-(cols-1)*gap)/cols))
    local cellH=g.touch and 64 or 57
    local panelH=58+math.ceil(#l.cards/cols)*(cellH+gap)+6
    U.place(l.panel,pad,y,mainW,panelH)
    U.place(l.title,10,8,mainW-20,20);U.place(l.info,10,29,mainW-20,19)
    for i,c in ipairs(l.cards) do
        local col=(i-1)%cols;local row=math.floor((i-1)/cols)
        U.place(c.button.root,10+col*(cellW+gap),54+row*(cellH+gap),cellW,cellH)
        local fw=cellW<120 and 24 or 32
        U.place(c.flag,7,math.floor((cellH-fw*.65)/2),fw,math.floor(fw*.65))
        local tx=fw+13
        U.place(c.native,tx,8,math.max(1,cellW-tx-5),21)
        U.place(c.subtitle,tx,29,math.max(1,cellW-tx-18),16)
        c.native.TextSize=cellW<125 and 11 or 13
        c.subtitle.TextSize=cellW<125 and 9 or 10
        U.place(c.indicator,cellW-17,cellH-17,13,13)
    end
    local ay=y+panelH+9
    U.place(l.autoPanel,pad,ay,mainW,66)
    U.place(l.auto.root,10,7,mainW-20,52);l.auto:layout(mainW-20,52,true)
    local ny=ay+75
    U.place(l.note,pad,ny,mainW,66)
    U.place(l.noteIcon,10,12,19,19); U.place(l.noteTitle,38,7,mainW-46,20); U.place(l.noteBody,38,28,mainW-46,31)
    View.fitScroll(l.page,ny+66+12)
end

-- Informational catalog. GameId in Games.json is the *place* identifier.
-- GameThumbnail is Roblox's landscape place media; GameIcon takes a universe ID
-- and is deliberately not used here. Only displayed rows enter the preload queue.
Catalog.rows, Catalog.media, Catalog.entries, Catalog.results, Catalog.byPlace = {}, {}, {}, {}, {}
Catalog.status, Catalog.workers, Catalog.revision = "idle", 0, 0
Catalog.history, Catalog.mode, Catalog.sort = {}, "all", "recent"
Catalog.historyLimit = 100
function Catalog.placeId(value)
    local n = U.number(value, 0)
    return n > 0 and n < 9007199254740992 and n == math.floor(n) and n or nil
end
function Catalog.historyPath()
    local player = Services.Players.LocalPlayer
    return "ImpHub/recently_played_" .. tostring(player and player.UserId or 0) .. ".json"
end
function Catalog.loadHistory()
    local read, exists = U.cap("readfile", "read_file"), U.cap("isfile", "is_file")
    Catalog.history = {}
    if not read or not exists then
        Catalog.historyNote = "History is session-only on this client."
        return
    end
    local ok = pcall(function()
        local path = Catalog.historyPath()
        if not exists(path) then return end
        local raw = read(path)
        assert(type(raw) == "string" and #raw <= 65536)
        local data = Services.Http:JSONDecode(raw)
        assert(type(data) == "table" and data.Version == 1 and type(data.Entries) == "table")
        for _, item in ipairs(data.Entries) do
            if type(item) == "table" then
                local place = Catalog.placeId(item.PlaceId)
                local time = U.number(item.LastOpened, 0)
                if place and time > 0 and time <= U.now() + 300 and not Catalog.history[place] then
                    Catalog.history[place] = { place = place, time = math.floor(time), count = math.clamp(math.floor(U.number(item.Count, 1)), 1, 1000000) }
                end
            end
        end
    end)
    if not ok then
        Catalog.history = {}
        Catalog.historyNote = "Could not read saved history."
        Catalog.historyReadFailed = true
    end
end
function Catalog.historyEntries()
    local entries = {}
    for _, entry in pairs(Catalog.history) do entries[#entries + 1] = entry end
    table.sort(entries, function(a,b)
        if a.time ~= b.time then return a.time > b.time end
        return a.place < b.place
    end)
    return entries
end
function Catalog.saveHistory()
    local write, read = U.cap("writefile", "write_file"), U.cap("readfile", "read_file")
    if not write or not read then
        Catalog.historyNote = "History is session-only on this client."
        return false
    end
    if Catalog.historyReadFailed then return false end
    local ok, saved = pcall(function()
        local make, exists = U.cap("makefolder", "make_folder"), U.cap("isfolder", "is_folder")
        if make and (not exists or not exists("ImpHub")) then pcall(make, "ImpHub") end
        local entries = {}
        for _, item in ipairs(Catalog.historyEntries()) do
            if #entries >= Catalog.historyLimit then break end
            entries[#entries + 1] = { PlaceId = item.place, LastOpened = item.time, Count = item.count }
        end
        local raw = Services.Http:JSONEncode({ Version = 1, Entries = entries })
        local path = Catalog.historyPath()
        return write(path, raw) ~= false and read(path) == raw
    end)
    local success = ok and saved == true
    Catalog.historyNote = nil
    if not success then Catalog.historyNote = "Could not save history on this device." end
    return success
end
function Catalog.recordAccess()
    if not State.authorized or not State.handoff then return false end
    local place = Catalog.placeId(game.PlaceId)
    if not place or Catalog.recordedToken == State.token then return false end
    Catalog.recordedToken = State.token
    local previous = Catalog.history[place]
    Catalog.history[place] = { place = place, time = math.floor(U.now()), count = math.min(1000000, previous and previous.count + 1 or 1) }
    local entries = Catalog.historyEntries()
    for i = Catalog.historyLimit + 1, #entries do Catalog.history[entries[i].place] = nil end
    return Catalog.saveHistory()
end
function Catalog.relativeTime(time)
    local seconds = math.max(0, math.floor(U.now() - time))
    if seconds < 60 then return "Just now" end
    if seconds < 3600 then return tostring(math.floor(seconds / 60)) .. "m ago" end
    if seconds < 86400 then return tostring(math.floor(seconds / 3600)) .. "h ago" end
    return tostring(math.floor(seconds / 86400)) .. "d ago"
end
function Catalog.setMode(mode)
    if not View.requireIdle() or Catalog.mode == mode then return end
    Catalog.mode = mode
    Catalog.filter(true)
    View.layoutGames(State.geometry)
    View.paint()
end
function Catalog.clearHistory()
    if not View.requireIdle() then return end
    FX.modal({
        Title = "Clear history?",
        Description = "Remove all recently opened games from this device. Your license and preferences are not affected.",
        ActionText = "Clear History",
        OnAction = function()
            if not State.alive then return end
            table.clear(Catalog.history)
            Catalog.historyReadFailed = nil
            local saved = Catalog.saveHistory()
            Catalog.filter(true)
            View.paint()
            Loader:Toast({ Type = saved and "success" or "warning", Title = saved and "History Cleared" or "History Cleared for This Session", Subtitle = Catalog.historyNote or "Your recent games have been removed." })
        end,
    })
end
function Catalog.artwork(value, place)
    if type(value) == "number" and Catalog.placeId(value) then
        return "rbxassetid://" .. string.format("%.0f", value)
    end
    if type(value) == "string" and value:match("^rbxassetid://%d+$") then
        return value
    end
    if not place then
        return nil
    end
    return "rbxthumb://type=GameThumbnail&id=" .. string.format("%.0f", place) .. "&w=768&h=432"
end
function Catalog.normalize(array, strict)
    local rows, ids, lookup = {}, {}, {}
    local hadEntries = next(array) ~= nil
    for index, entry in ipairs(array) do
        if type(entry) == "table" then
            local place = Catalog.placeId(entry.GameId or entry.PlaceId)
            local id = U.text(entry.Id or index, 96)
            local name = U.trim(U.text(entry.Name or entry.FallbackName, 180))
            if id ~= "" and name ~= "" and (place or not strict) and not ids[id] and not (place and lookup[place]) then
                local row = {
                    id = id,
                    place = place,
                    name = name,
                    fold = name:lower(),
                    status = U.text(entry.Status, 32),
                    artwork = Catalog.artwork(entry.Artwork, place),
                }
                ids[id] = true
                if place then
                    lookup[place] = row
                end
                rows[#rows + 1] = row
            end
        end
    end
    if strict and hadEntries and #rows == 0 then
        return nil
    end
    return rows, lookup
end
function Catalog.install(rows, lookup)
    local artwork = {}
    for _, row in ipairs(rows) do
        if row.artwork then
            artwork[row.artwork] = true
        end
    end
    Catalog.artworkIds = artwork
    for uri, entry in pairs(Catalog.media) do
        if not artwork[uri] and entry.status ~= "loading" then
            Catalog.media[uri] = nil
        end
    end
    Catalog.entries, Catalog.byPlace, Catalog.status = rows, lookup, "ready"
    Catalog.filter(false)
    Catalog.paintStatus()
end
function Catalog.fetch()
    if not State.alive or Catalog.status == "loading" then
        return
    end
    Catalog.status = "loading"
    Catalog.revision += 1
    local revision = Catalog.revision
    Catalog.paintStatus()
    Life:later("registry-timeout", 14, function()
        if Catalog.revision ~= revision then
            return
        end
        Catalog.revision += 1
        Life:remove("registry")
        Catalog.status, Catalog.reason = "failed", "The game registry request timed out."
        Catalog.paintStatus()
    end)
    -- Do not start catalog HTTP while initializing or block input/validation.
    Life:job("registry", function()
        local ok, raw = U.getText(REGISTRY)
        if not State.alive or revision ~= Catalog.revision then
            return
        end
        Life:remove("registry-timeout")
        if ok and type(raw) == "string" and #raw <= 1048576 and raw:match("^%s*%[") then
            local parsed, array = pcall(Services.Http.JSONDecode, Services.Http, raw)
            if parsed and type(array) == "table" then
                local rows, lookup = Catalog.normalize(array, true)
                if rows and (#rows > 0 or raw:match("^%s*%[%s*%]%s*$")) then
                    Catalog.install(rows, lookup)
                    return
                end
            end
        end
        if ok then
            Catalog.reason = "The game registry returned invalid data."
        else
            Catalog.reason = "The game registry could not be reached."
        end
        Catalog.status = "failed"
        Catalog.paintStatus()
    end)
end
function Catalog.rowState(row)
    local item = row.item
    local media = item and item.artwork and Catalog.media[item.artwork]
    local decoded = media and media.status == "ready"
    local uri = decoded and item.artwork or ""
    if row.image.Image ~= uri then
        row.image.Image = uri
    end
    row.image.Visible = decoded == true
    local ready = decoded and row.image.IsLoaded
    row.placeholder.Visible = not ready
    local missing = not item
        or not item.artwork
        or (media and (media.status == "failed" or media.timedOut))
        or row.displayTimedOut
    row.placeholder.Text = missing and "Thumbnail unavailable" or "Loading thumbnail…"
    if ready or missing or not decoded then
        Life:remove(row)
    elseif not Life.items[row] then
        Life:later(row, 7, function()
            row.displayTimedOut = true
            Catalog.rowState(row)
        end)
    end
end
function Catalog.mediaDone(uri, entry, ready)
    if not State.alive or Catalog.media[uri] ~= entry or entry.status ~= "loading" then
        return
    end
    Life:remove(entry)
    Life:remove(entry.timeout)
    Catalog.workers -= 1
    entry.status, entry.retryAt, entry.timedOut = ready and "ready" or "failed", os.clock() + 30, nil
    if not Catalog.artworkIds[uri] then
        Catalog.media[uri] = nil
    end
    for _, card in ipairs(Catalog.rows) do
        if card.item and card.item.artwork == uri then
            Catalog.rowState(card)
        end
    end
    Catalog.pump()
end
function Catalog.pump()
    if not State.alive or not State.visible or State.route ~= "Games" then
        return
    end
    for _, row in ipairs(Catalog.rows) do
        if Catalog.workers >= 3 then
            break
        end
        local uri = row.item and row.item.artwork
        local prev = uri and Catalog.media[uri]
        if uri and (not prev or (prev.status == "failed" and os.clock() >= prev.retryAt)) then
            local entry = { status = "loading", timeout = {} }
            Catalog.media[uri] = entry
            Catalog.workers += 1
            Life:later(entry.timeout, 12, function()
                -- Let the UI settle while retaining the native request's slot.
                -- PreloadAsync may still finish; never refill a slot early.
                entry.timedOut = true
                for _, card in ipairs(Catalog.rows) do
                    if card.item and card.item.artwork == uri then
                        Catalog.rowState(card)
                    end
                end
            end)
            Life:job(entry, function()
                local outcome
                local ok = pcall(Services.Media.PreloadAsync, Services.Media, { uri }, function(_, result)
                    outcome = result
                end)
                if not State.alive or entry.status ~= "loading" then
                    return
                end
                if not outcome and ok then
                    local checked, result = pcall(Services.Media.GetAssetFetchStatus, Services.Media, uri)
                    if checked then
                        outcome = result
                    end
                end
                Catalog.mediaDone(uri, entry, ok and outcome == Enum.AssetFetchStatus.Success)
            end)
        end
    end
end
function Catalog.newRow()
    local card = { root = U.fill(UI.games.list, "GameCard", Theme.field) }
    U.corner(card.root, 9)
    U.border(card.root, Theme.border, 0.16)
    card.art = U.fill(card.root, "Thumbnail", Theme.surface)
    U.corner(card.art, 7)
    card.art.ClipsDescendants = true
    card.image = U.make("ImageLabel", card.art, "Landscape", {
        ScaleType = Enum.ScaleType.Crop,
        Size = S(1, 1),
        Image = "",
        Visible = false,
    })
    U.corner(card.image, 7)
    card.placeholder = U.middle(card.art, "ThumbnailState", "", 10, Theme.muted, "medium")
    card.placeholder.Size = UDim2.new(1, -10, 1, 0)
    card.placeholder.Position = O(5, 0)
    card.placeholder.TextWrapped = true
    card.div = U.fill(card.root, "MediaDivider", Theme.divider)
    card.label = U.label(card.root, "Supported Game", "Supported Game", 10, Theme.secondary, "medium")
    card.title = U.label(card.root, "GameName", "", 17, Theme.ink, "bold")
    card.title.TextWrapped = true
    card.copy = View.bindBusy(U.action(card.root, "Copy Link", "external", false, function()
        local item = card.item
        if Catalog.mode == "recent" and item and item.place then
            View.link("https://www.roblox.com/games/" .. string.format("%.0f", item.place), "Game Link Copied")
        end
    end), function() return Catalog.mode == "recent" and card.item ~= nil end)
    card.copy.label.TextSize = 10
    card.copy:setText("Copy Link")
    card.copy.root.Visible = false
    Life:connect(card.image:GetPropertyChangedSignal("IsLoaded"), function()
        if card.item then
            Catalog.rowState(card)
        end
    end)
    return card
end
function Catalog.placeRow(row, index)
    local g = UI.games
    local w, h = g.width - 9, g.rowHeight
    local recent = Catalog.mode == "recent"
    local art = math.floor(w * (recent and 0.27 or (State.geometry.compact and 0.42 or 0.477)))
    local labelX = art + (recent and 14 or (State.geometry.compact and 25 or 33))
    local narrow = w < 315
    local actionWidth = recent and (narrow and 0 or 106) or 0
    U.place(row.root, 2, 3 + (index - 1) * (h + g.gap), w - 2, h)
    U.place(row.art, 2, 2, art, h - 4)
    row.div.Visible = not recent
    U.place(row.div, art + 16, 11, 1, h - 22)
    local textW = math.max(12, w - labelX - actionWidth - 12)
    U.place(row.label, labelX, recent and h - 23 or 9, textW, 17)
    row.title.TextSize = State.geometry.compact and 13 or 17
    U.place(row.title, labelX, recent and 4 or 24, textW, recent and h - (narrow and 60 or 29) or h - 28)
    row.copy.root.Visible = recent
    U.place(row.copy.root, narrow and labelX or w - 108, narrow and h - 36 or math.floor((h - 38) / 2), narrow and math.min(98, textW) or 98, narrow and 31 or 38)
    if recent and narrow then U.place(row.label, labelX, h - 55, textW, 17) end
    row.copy:enable(recent and View.requireIdle() and row.item ~= nil)
    local history = recent and row.item and Catalog.history[row.item.place]
    row.label.Text = history and ("Opened " .. Catalog.relativeTime(history.time) .. " · " .. tostring(history.count) .. "x") or "Supported Game"
end
function Catalog.render()
    if not State.alive or not State.visible or State.route ~= "Games" or not UI.games.height then
        return
    end
    local g, all = UI.games, Catalog.results
    local unit, scale = g.rowHeight + g.gap, State.geometry.scale
    local height = #all == 0 and (g.empty.Parent == g.list and 113 or 0) or #all * unit - g.gap + 7
    View.fitScroll(g.list, height)
    local first = math.max(1, math.floor(g.list.CanvasPosition.Y / (unit * scale)))
    local bound = math.min(#all, first + math.ceil(g.height / unit) + 3)
    local slots = math.max(0, bound - first + 1)
    for i = 1, slots do
        local index = first + i - 1
        local row = Catalog.rows[i]
        if not row then
            row = Catalog.newRow()
            Catalog.rows[i] = row
        end
        local item = all[index]
        if row.item ~= item then
            Life:remove(row)
            row.item, row.displayTimedOut = item, false
            row.title.Text = item.name
            row.root:SetAttribute("GameId", item.place)
            row.root:SetAttribute("GameName", item.name)
            Catalog.rowState(row)
        end
        row.root.Visible = true
        Catalog.placeRow(row, index)
    end
    for i = slots + 1, #Catalog.rows do
        local row = Catalog.rows[i]
        Life:remove(row)
        row.item, row.root.Visible = nil, false
        row.image.Image = ""
    end
    g.track.Visible = height > g.height
    local range = math.max(1, height - g.height)
    local length = math.min(g.height, math.max(24, g.height * g.height / math.max(1, height)))
    local distance = math.max(0, g.height - length)
    U.place(g.handle, 0, math.clamp(g.list.CanvasPosition.Y / (scale * range), 0, 1) * distance, 4, length)
    Catalog.pump()
end
function Catalog.filter(reset)
    local query = U.trim(UI.games.search.box.Text):lower()
    local results = {}
    for _, item in ipairs(Catalog.entries) do
        if (Catalog.mode ~= "recent" or (item.place and Catalog.history[item.place]))
            and (query == "" or item.fold:find(query, 1, true) or (item.place and tostring(item.place):find(query, 1, true))) then
            results[#results + 1] = item
        end
    end
    if Catalog.mode == "recent" then
        table.sort(results, function(a,b)
            local x,y = Catalog.history[a.place], Catalog.history[b.place]
            if Catalog.sort == "count" and x.count ~= y.count then return x.count > y.count end
            if x.time ~= y.time then return x.time > y.time end
            return a.place < b.place
        end)
    end
    Catalog.results = results
    if reset then
        UI.games.list.CanvasPosition = V(0, 0)
    end
    Catalog.paintStatus()
    Catalog.render()
end
function Catalog.paintStatus()
    local status = Catalog.status
    local ui = UI.games
    if not ui then
        return
    end
    local message = status == "idle" or status == "loading"
    ui.empty.Visible = status ~= "ready" or #Catalog.results == 0
    ui.retry.root.Visible = status == "failed"
    ui.emptyTitle.Text = message and "Loading games…"
        or status == "failed" and "Catalog unavailable"
        or #Catalog.entries == 0 and "No supported games listed"
        or "No matching games"
    ui.emptyText.Text = message and "Reading the Imp Hub game registry."
        or status == "failed" and (Catalog.reason or "Couldn't load the game registry.")
        or #Catalog.entries == 0 and "The registry is currently empty."
        or "Try a different search."
    if Catalog.mode == "recent" and status == "ready" and #Catalog.results == 0 then
        ui.emptyTitle.Text = next(Catalog.history) and "No matching recent games" or "No recent games yet"
        ui.emptyText.Text = Catalog.historyNote or (next(Catalog.history) and "Only supported games are shown. Try clearing the search." or "Verified game opens will appear here.")
    end
    if UI.status then
        local entry = Catalog.byPlace[game.PlaceId]
        UI.status.rows[4].value.Text = status ~= "ready" and "Not confirmed"
            or entry and (entry.status == "Available" and "Supported" or (entry.status ~= "" and entry.status or "Listed"))
            or "Not listed"
        UI.status.rows[5].value.Text = message and "Loading"
            or status == "failed" and "Unavailable"
            or #Catalog.entries == 0 and "Empty"
            or tostring(#Catalog.entries) .. " games loaded"
    end
end
function View.buildGames()
    local g = { page = UI.routes.Games }
    UI.games = g
    g.heading = View.heading(g.page, "games", "Supported Games", "Games currently supported by Imp Hub.")
    g.search = View.input(g.page, "Search", "Search game...", "search", false)
    g.all = View.bindBusy(U.action(g.page, "All Games", "games", false, function() Catalog.setMode("all") end))
    g.recent = View.bindBusy(U.action(g.page, "Recently Played", "games", false, function() Catalog.setMode("recent") end))
    g.sort = View.bindBusy(U.action(g.page, "Most Recent", "refresh", false, function()
        Catalog.sort = Catalog.sort == "recent" and "count" or "recent"
        Catalog.filter(true)
        View.layoutGames(State.geometry)
    end))
    g.clear = View.bindBusy(U.action(g.page, "Clear History", "x", false, Catalog.clearHistory), function() return next(Catalog.history) ~= nil or Catalog.historyReadFailed == true end)
    for _, action in ipairs({g.all, g.recent, g.sort, g.clear}) do
        action.label.TextSize = 11
        action:setText(action.root:GetAttribute("ActionLabel"))
    end
    g.list = U.scroll(g.page, "GamesList")
    g.list.ScrollBarImageTransparency = 1
    g.track = U.fill(g.page, "ScrollTrack", Theme.surface)
    U.corner(g.track, 4)
    g.handle = U.fill(g.track, "ScrollThumb", Theme.coral)
    U.corner(g.handle, 4)
    g.empty = U.fill(g.page, "CatalogState", Theme.surface)
    U.corner(g.empty, 8)
    U.border(g.empty, Theme.border, 0.32)
    g.emptyTitle = U.middle(g.empty, "Title", "", 14, Theme.ink, "bold")
    g.emptyText = U.middle(g.empty, "Detail", "", 11, Theme.muted)
    g.emptyText.TextWrapped = true
    g.retry = View.bindBusy(U.action(g.empty, "Retry Catalog", "refresh", false, Catalog.fetch))
    Life:connect(g.list:GetPropertyChangedSignal("CanvasPosition"), function()
        Life:later("game-rows", 0, Catalog.render)
    end)
    Life:connect(g.search.box:GetPropertyChangedSignal("Text"), function()
        Catalog.filter(true)
    end)
end
function View.layoutGames(geometry)
    local g = UI.games
    local pad = geometry.compact and 12 or 21
    local width = math.max(1, geometry.viewW - 2 * pad)
    local tight = geometry.viewH < 305
    local tiny = geometry.viewH < 177
    g.heading.root.Visible = not tiny
    View.placeHeading(g.heading, pad, tight and 0 or 1, width, geometry.compact, tight)
    local h = math.max(33, geometry.touch and geometry.hit or 0)
    local recent = Catalog.mode == "recent"
    local hideHeading = tiny or (recent and geometry.viewH < 310)
    g.heading.root.Visible = not hideHeading
    g.heading.title.Text = recent and "Recently Played" or "Supported Games"
    g.heading.detail.Text = recent and (Catalog.historyNote or "Your recently opened supported games.") or "Games currently supported by Imp Hub."
    g.search.box.PlaceholderText = recent and "Search recent games..." or "Search game..."
    -- Keep mode controls reachable even on short landscape displays.
    local top = hideHeading and 4 or tight and 81 or 103
    local gap = 6
    local half = math.floor((width - gap) / 2)
    U.place(g.all.root, pad, top, half, h)
    U.place(g.recent.root, pad + half + gap, top, width - half - gap, h)
    -- Selected mode remains visually distinguished without an inert enabled action.
    g.all:enable(recent and View.requireIdle())
    g.recent:enable(not recent and View.requireIdle())
    g.sort.root.Visible, g.clear.root.Visible = recent, recent
    g.sort:setText(Catalog.sort == "recent" and "Most Recent" or "Most Opened")
    local searchTop = top + h + gap
    if recent then
        U.place(g.sort.root, pad, searchTop, half, h)
        U.place(g.clear.root, pad + half + gap, searchTop, width - half - gap, h)
        searchTop += h + gap
    end
    U.place(g.search.root, pad + 3, searchTop, width - 9, h)
    local listY = searchTop + h + 8
    local listH = math.max(10, geometry.viewH - listY - 11)
    g.width, g.height, g.rowHeight, g.gap = width, listH, recent and (width < 324 and 106 or 72) or (geometry.compact and 66 or 64), 9
    U.place(g.list, pad, listY, width, listH)
    U.place(g.track, geometry.viewW - pad + 4, listY, 4, listH)
    U.place(g.empty, pad + 2, listY + 2, width - 9, math.min(140, math.max(listH - 4, 96)))
    -- Use the same scroller for compact empty/error states so Retry stays reachable.
    local showCompact = listH < 94
    if showCompact then
        local wasParent = g.empty.Parent == g.list
        if not wasParent then
            g.empty.Parent = g.list
        end
        U.place(g.empty, 2, 2, width - 12, 108)
    elseif g.empty.Parent ~= g.page then
        g.empty.Parent = g.page
    end
    U.place(g.emptyTitle, 6, 8, width - 22, 24)
    U.place(g.emptyText, 9, 32, width - 28, 28)
    U.place(g.retry.root, ((width - 9) - 147) / 2, 64, 147, 35)
    Catalog.render()
end

-- Community and license offerings -------------------------------------------
function View.link(url, copiedTitle)
    local write = U.cap("setclipboard", "toclipboard", "writeclipboard")
    if type(url) ~= "string" or url == "" then
        U.boundaryFailure("Clipboard.CopyLink", "expected string, got " .. typeof(url))
        return false
    end
    local ok, result = U.call(write, url)
    if not ok and write then U.boundaryFailure("Clipboard.CopyLink", result) end
    if not State.alive then
        return false
    end
    if ok and result ~= false then
        Loader:Toast({ Type = "success", Title = copiedTitle, Subtitle = "Copied to your clipboard." })
        return true
    end
    FX.modal({
        Type = "info",
        Title = "Copy this link",
        Description = "Clipboard access is unavailable.",
        CopyText = url,
    })
    return false
end
function View.aboutCard(parent, name, glyph, callback)
    local c = { group = U.make("CanvasGroup", parent, name, { GroupTransparency = 0 }) }
    c.button = View.bindBusy(U.button(c.group, name, callback))
    c.button.root.Size = S(1, 1)
    c.panel = c.button.root
    c.panel.BackgroundColor3, c.panel.BackgroundTransparency = Theme.field, 0
    U.corner(c.panel, 8)
    c.edge = U.border(c.panel, Theme.accent, 0.72)
    c.tint = U.gradient(c.panel, Color3.new(1, 1, 1), C(154, 136, 154), 10)
    local iconSize = glyph == "discord" and 37 or 32
    c.icon, c.ink = U.icon(c.panel, glyph, iconSize, Theme.coral)
    c.iconSize = iconSize
    c.title = U.label(c.panel, "Title", name, 17, Theme.ink, "bold")
    c.detail = U.label(c.panel, "Description", "", 12, Theme.secondary)
    c.flash = U.make("Frame", c.group, "Highlight", { Size = UDim2.new(1, -2, 1, -2), Position = O(1, 1), ZIndex = 2 })
    U.corner(c.flash, 8)
    c.glow = U.border(c.flash, Theme.coral, 1, 2)
    c.halo = U.border(c.flash, Theme.coral, 1, 6)
    c.sweep = U.fill(c.panel, "AccentSweep", Theme.coral, {
        Position = O(1, 1),
        Size = UDim2.new(1, -2, 1, -2),
        ZIndex = 1,
    })
    c.sweep.BackgroundTransparency = 1
    U.corner(c.sweep, 7)
    c.sweepTone = U.gradient(c.sweep, Color3.new(1, 1, 1), Color3.new(1, 1, 1), glyph == "discord" and 0 or 22)
    c.sweepTone.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.36, 0.98),
        NumberSequenceKeypoint.new(0.50, 0.26),
        NumberSequenceKeypoint.new(0.76, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    -- Move the tint under the content, not over the text or hit target.
    for _, obj in ipairs({ c.icon, c.title, c.detail }) do
        obj.ZIndex = 3
    end
    function c.button:paint()
        local color = self.down and Theme.pressed or self.hover and Theme.raised:Lerp(Theme.coral,0.20) or Theme.surface:Lerp(Theme.coral,c.tintAmount or 0.08)
        c.panel.BackgroundColor3 = color or Theme.field
        c.edge.Transparency = self.hover and 0.12 or c.restEdge or 0.56
    end
    return c
end
function View.purchase()
    View.link(Settings.store or STORE, "Store Link Copied")
end
function View.buildAbout()
    local a = { page = UI.routes.About, cards = {} }
    UI.about = a
    a.heading = View.heading(a.page, "brandPair", "About Imp Hub", "Script hub for Roblox games.")
    a.discord = View.aboutCard(a.page, "Imp Hub Community", "discord", function()
        if State.callbacks.Social then
            U.call(State.callbacks.Social, "discord", Loader)
        else
            View.link(Settings.communityLink or DISCORD, "Discord Link Copied")
        end
    end)
    a.discord.tintAmount, a.discord.restEdge = 0.08, 0.30
    a.discord.detail.Text = "Join our Discord"
    a.discord.button.root:SetAttribute("ActionLabel", "Copy Imp Hub Community Discord invite")
    a.discord.url = U.label(a.discord.panel, "Invite", DISCORD, 11, C(243, 158, 169), "medium")
    a.discord.copyIcon = U.icon(a.discord.panel, "copy", 23, C(254, 195, 204))
    a.discord.copyIcon.ZIndex = 3
    a.discord.url.ZIndex = 3
    a.lifetime = View.aboutCard(a.page, "Lifetime Key", "crown", View.purchase)
    a.lifetime.tintAmount, a.lifetime.restEdge = 0.10, 0.38
    a.lifetime.detail.Text = "One-time purchase"
    a.lifetime.button.root:SetAttribute("ActionLabel", "Copy Imp Hub store link for Lifetime Key")
    a.lifetime.foot = U.label(a.lifetime.panel, "Term", "Lifetime access", 11, Theme.secondary)
    a.lifetime.footIcon = U.icon(a.lifetime.panel, "infinity", 14, Theme.coral)
    a.monthly = View.aboutCard(a.page, "Monthly Key", "calendar", View.purchase)
    a.monthly.tintAmount, a.monthly.restEdge = 0.07, 0.43
    a.monthly.detail.Text = "Monthly license"
    a.monthly.button.root:SetAttribute("ActionLabel", "Copy Imp Hub store link for Monthly Key")
    a.monthly.foot = U.label(a.monthly.panel, "Term", "Monthly access", 11, Theme.secondary)
    a.monthly.footIcon = U.icon(a.monthly.panel, "calendar", 14, Theme.coral)
    a.cards = { a.discord, a.lifetime, a.monthly }
    for _, c in ipairs(a.cards) do
        c.button:paint()
        if c.foot then
            c.foot.ZIndex, c.footIcon.ZIndex = 3, 3
        end
    end
    a.discord.ink(C(249, 181, 194))
end
function View.layoutAbout(g)
    local a = UI.about
    local x, right = g.compact and 16 or 43, g.compact and 16 or 43
    local width = math.max(1, g.viewW - x - right)
    local compact = g.compact or g.viewH < 350
    local tallTop = compact and 14 or 36
    View.placeHeading(a.heading, x, tallTop, width, compact, false)
    if not compact then
        U.place(a.heading.tile, (width - 60) / 2, 0, 60, 60)
        a.heading.title.TextSize, a.heading.detail.TextSize = 26, 14
        U.place(a.heading.title, 0, 63, width, 34)
        U.place(a.heading.detail, 0, 98, width, 20)
    end
    local y = compact and 122 or 194
    local discordH = compact and 85 or 96
    local left = compact and 14 or 22
    local discord = a.discord
    -- Imp HubUi's saved dismissal applied to its launcher promo, not this About widget.
    discord.group.Visible = Settings.community
    if discord.group.Visible then
        U.place(discord.group, x, y, width, discordH)
        discord.rest = O(x, y)
        U.place(discord.icon, left, (discordH - discord.iconSize) / 2, discord.iconSize, discord.iconSize)
        local textX = left + 48
        discord.title.TextSize, discord.detail.TextSize = compact and 15 or 17, compact and 11 or 12
        U.place(discord.title, textX, compact and 9 or 16, width - textX - 44, 25)
        U.place(discord.detail, textX, compact and 33 or 43, width - textX - 44, 18)
        U.place(discord.url, textX, compact and 55 or 64, width - textX - 42, 17)
        U.place(discord.copyIcon, width - 40, (discordH - 23) / 2, 23, 23)
        discord.url.Text = Settings.communityLink or DISCORD
        y += discordH + 15
    end
    a.lifetime.group.Visible, a.monthly.group.Visible = Settings.offer, Settings.offer
    local columns = width >= 458
    local cardH = compact and 87 or 112
    local cardW = columns and math.floor((width - 17) / 2) or width
    if Settings.offer then
        for i, c in ipairs({ a.lifetime, a.monthly }) do
            local cx = x + (columns and (i - 1) * (cardW + 17) or 0)
            local cy = y + (columns and 0 or (i - 1) * (cardH + 12))
            c.rest = O(cx, cy)
            U.place(c.group, cx, cy, cardW, cardH)
            U.place(c.icon, left, compact and 15 or 23, c.iconSize, c.iconSize)
            c.title.TextSize, c.detail.TextSize = compact and 15 or 17, compact and 11 or 12
            local textX = left + 48
            U.place(c.title, textX, compact and 10 or 15, cardW - textX - 7, 24)
            U.place(c.detail, textX, compact and 35 or 41, cardW - textX - 7, 19)
            U.place(c.footIcon, left + 18, cardH - 29, 14, 14)
            U.place(c.foot, textX, cardH - 35, cardW - textX - 7, 26)
        end
        y += columns and cardH or 2 * cardH + 12
    end
    View.fitScroll(a.page, y + 19)
end

function FX.stopAbout()
    if FX.about then
        FX.about:destroy()
        FX.about = nil
    end
    if not UI.about or not UI.about.cards then
        return
    end
    for _, c in ipairs(UI.about.cards) do
        c.group.GroupTransparency = 0
        if c.rest then
            c.group.Position = c.rest
        end
        c.glow.Transparency, c.halo.Transparency, c.sweep.BackgroundTransparency = 1, 1, 1
    end
end
function FX.enterAbout()
    FX.stopAbout()
    if Settings.reduced or not State.visible then
        return
    end
    local scope = Scope.new()
    FX.about = scope
    for index, c in ipairs(UI.about.cards) do
        if c.group.Visible and c.rest then
            c.group.GroupTransparency = 0.50
            c.group.Position = c.rest + O(0, 7)
            local entrance = ({ 0, 0.22, 0.40 })[index]
            local emphasis = ({ 0.22, 0.64, 1.07 })[index]
            scope:later("enter" .. index, entrance, function()
                U.tween(
                    scope,
                    c.group,
                    c.group,
                    0.23,
                    { GroupTransparency = 0, Position = c.rest },
                    Enum.EasingStyle.Quart
                )
            end)
            scope:later("flash" .. index, emphasis, function()
                c.sweepTone.Offset = V(-0.44, 0)
                U.tween(scope, c.glow, c.glow, 0.15, { Transparency = 0.28 })
                U.tween(scope, c.halo, c.halo, 0.20, { Transparency = 0.82 })
                U.tween(scope, c.sweep, c.sweep, 0.17, { BackgroundTransparency = 0.78 })
                U.tween(scope, c.sweepTone, c.sweepTone, 0.61, { Offset = V(0.47, 0) }, Enum.EasingStyle.Sine)
                scope:later("settle" .. index, 0.25, function()
                    U.tween(scope, c.glow, c.glow, 0.39, { Transparency = 1 })
                    U.tween(scope, c.halo, c.halo, 0.39, { Transparency = 1 })
                    U.tween(scope, c.sweep, c.sweep, 0.36, { BackgroundTransparency = 1 })
                end)
            end)
        end
    end
end

-- Scoped native validation scene, host dialogs and filtered notification stack
FX.toasts = {}
function FX.build()
    UI.toastLayer = U.make("Frame", UI.shell, "Notifications", { Size = S(1, 1), ZIndex = 33 })
    UI.shade = U.make("TextButton", UI.shell, "ValidationOverlay", {
        Size = S(1, 1),
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Modal = true,
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 28,
    })
    local f = {}
    UI.validation = f
    f.panel = U.make("CanvasGroup", UI.shade, "ValidationPanel", {
        AnchorPoint = V(0.5, 0.5),
        Position = S(0.5, 0.5),
        GroupTransparency = 1,
        BackgroundColor3 = Theme.raised,
        BackgroundTransparency = 0,
    })
    U.corner(f.panel, 11)
    U.border(f.panel, Theme.border, 0.32)
    f.art = U.make(
        "Frame",
        f.panel,
        "FeedbackGlyph",
        { AnchorPoint = V(0.5, 0), Position = UDim2.new(0.5, 0, 0, 20), Size = O(64, 64) }
    )
    local circle = U.make("Frame", f.art, "Ring", { Position = O(5, 5), Size = O(54, 54) })
    U.corner(circle, 50)
    f.ring = U.border(circle, C(52, 45, 55), 0, 2.15)
    f.glow = U.border(circle, Theme.coral, 1, 8)
    local halo = U.make("Frame", f.art, "SoftHalo", { Position = O(3, 3), Size = O(58, 58) })
    U.corner(halo, 50)
    f.halo = U.border(halo, Theme.coral, 1, 11)
    -- Keep the moving glyph outside the cached CanvasGroup render surface.
    f.arc = U.make("Frame", UI.shade, "Spinner", { AnchorPoint = V(0.5, 0.5), Size = O(64,64), ZIndex = 30, Visible = false })
    local function alignArc()
        f.arc.Position = UDim2.new(f.panel.Position.X.Scale, f.panel.Position.X.Offset, f.panel.Position.Y.Scale, f.panel.Position.Y.Offset - f.panel.Size.Y.Offset / 2 + f.art.Position.Y.Offset + 32)
    end
    Life:connect(f.panel:GetPropertyChangedSignal("Position"), alignArc)
    Life:connect(f.panel:GetPropertyChangedSignal("Size"), alignArc)
    Life:connect(f.art:GetPropertyChangedSignal("Position"), alignArc)
    alignArc()
    f.segments = {}
    for i = 0, 35 do
        local a = (i / 36) * math.pi * 2 - math.pi / 2
        local segment = U.fill(f.arc, "ArcSegment", Theme.coral, {
            AnchorPoint = V(0.5, 0.5),
            Rotation = math.deg(a) + 90,
        })
        U.place(segment, 32 + math.cos(a) * 27, 32 + math.sin(a) * 27, 5.5, 2.15)
        segment.BackgroundTransparency = i < 25 and (1 - ((i+1)/25)^1.5) or 1
        f.segments[i + 1] = segment
        U.corner(segment, 3)
    end
    f.check = U.centerIcon(f.art, "check", 32, Theme.green)
    f.cross = U.centerIcon(f.art, "x", 28, Theme.error)
    f.checkScale = U.make("UIScale", f.check, "CheckScale", { Scale = 0.62 })
    f.title = U.middle(f.panel, "Title", "Validating...", 15, Theme.ink, "bold")
    f.title.Position, f.title.Size = UDim2.new(0, 5, 1, -47), UDim2.new(1, -10, 0, 25)
    f.subtitle = U.middle(f.panel, "Subtitle", "", 10, Theme.secondary)
    f.subtitle.Position, f.subtitle.Size = UDim2.new(0, 5, 1, -23), UDim2.new(1, -10, 0, 16)
end
function FX.layout()
    local g = State.geometry
    local width = math.min(222, g.width - 24)
    local height = math.min(143, g.height - 18)
    UI.validation.panel.Size = O(width, height)
    UI.validation.art.Position = UDim2.new(0.5, 0, 0, height < 130 and 9 or 21)
    if FX.dialog then
        FX.layoutDialog()
    end
    FX.stack(false)
end
function FX.overlayPresent()
    local f = UI.validation
    local scope = FX.validation
    if not scope or scope.dead then
        return
    end
    if not UI.shade.Visible then
        UI.shade.Visible = true
        U.tween(scope, "dim", UI.shade, 0.15, { BackgroundTransparency = 0.47 })
        U.tween(
            scope,
            "panel",
            f.panel,
            0.19,
            { GroupTransparency = 0, Position = S(0.5, 0.5) },
            Enum.EasingStyle.Quart
        )
    end
end
function FX.begin()
    if FX.validation then
        FX.validation:destroy()
    end
    local scope = Scope.new()
    FX.validation = scope
    local f = UI.validation
    UI.shade.Visible = false
    f.title.Text, f.subtitle.Text = "Validating...", "Checking your key"
    f.panel.GroupTransparency, f.panel.Position = 1, S(0.5, 0.53)
    f.arc.Rotation = 0
    f.arc.Visible, f.check.Visible, f.cross.Visible = true, false, false
    f.ring.Color, f.glow.Transparency, f.halo.Transparency = C(52, 45, 55), 1, 1
    UI.shade.BackgroundTransparency = 1
    FX.overlayPresent()
    FX.spin()
end
function FX.spin()
    local scope, f = FX.validation, UI.validation
    if not scope or scope.dead or State.activity ~= "Validating" then return end
    scope:remove("spinner")
    f.arc.Rotation = 0
    f.arc.Visible = true
    -- Native looping tween is not a decorative animation and must never be
    -- disabled by Reduce Motion or animation speed preferences.
    local ok, tween = pcall(function()
        local t = Services.Tween:Create(f.arc, TweenInfo.new(0.95, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 })
        t:Play()
        return t
    end)
    if ok then
        scope:give("spinner", function() tween:Cancel(); tween:Destroy() end)
    else
        local phase = 0
        local connection = Services.Run.Heartbeat:Connect(function(dt)
            if not State.alive or FX.validation ~= scope or State.activity ~= "Validating" then scope:remove("spinner"); return end
            phase = (phase + dt * 360 / 0.95) % 360
            f.arc.Rotation = phase
        end)
        scope:give("spinner", function() connection:Disconnect() end)
    end
end
function FX.settle(success, title)
    local scope, f = FX.validation, UI.validation
    if not scope then
        FX.begin()
        scope = FX.validation
    end
    scope:remove("introduce")
    scope:remove("spinner")
    FX.overlayPresent()
    f.arc.Visible = false
    f.title.Text = success and "Validated!" or title
    f.subtitle.Text = success and "Access granted" or "Verification unsuccessful"
    f.check.Visible, f.cross.Visible = success, not success
    local color = success and Theme.green or Theme.error
    local easing = Enum.EasingStyle.Quad
    U.tween(scope, "finish-ring", f.ring, 0.16, { Color = color }, easing)
    f.glow.Color, f.halo.Color = color, color
    U.tween(scope, "finish-glow", f.glow, 0.20, { Transparency = success and 0.76 or 0.9 })
    U.tween(scope, "finish-halo", f.halo, 0.24, { Transparency = success and 0.91 or 0.97 })
    if success then
        f.checkScale.Scale = 0.66
        U.tween(scope, "check", f.checkScale, 0.18, { Scale = 1 }, Enum.EasingStyle.Back)
    end
end
function FX.fade()
    local scope = FX.validation
    if not scope then
        return
    end
    U.tween(scope, "dim", UI.shade, 0.15, { BackgroundTransparency = 1 })
    U.tween(scope, "panel", UI.validation.panel, 0.15, { GroupTransparency = 1, Position = S(0.5, 0.51) })
end
function FX.closeValidation()
    if FX.validation then
        FX.validation:destroy()
        FX.validation = nil
    end
    if UI.shade then
        UI.shade.Visible = false
        if UI.validation and UI.validation.arc then UI.validation.arc.Visible = false end
    end
end

function FX.stack(animate)
    if not State.geometry then
        return
    end
    local g = State.geometry
    local width = math.max(1, math.min(g.width - g.hit - 15, 244))
    for i, item in ipairs(FX.toasts) do
        local panel = item.root
        local edge = math.max(8, math.floor(g.hit / 2))
        panel.Size = O(width, 55)
        local pos = UDim2.new(1, -g.hit - 3, 0, edge + (i - 1) * 61)
        if not item.closing then
            U.tween(item.scope, "stack", panel, animate and 0.16 or 0, { Position = pos })
        end
    end
end
function FX.removeToast(item, instant)
    if item.closing and not instant then
        return
    end
    local function dispose()
        local i = table.find(FX.toasts, item)
        if i then
            table.remove(FX.toasts, i)
        end
        item.scope:destroy()
        item.root:Destroy()
        FX.stack(not instant)
    end
    if Settings.reduced or instant then
        dispose()
        return
    end
    item.closing = true
    item.scope:remove("stack")
    U.tween(
        item.scope,
        "fade",
        item.root,
        0.14,
        { GroupTransparency = 1, Position = item.root.Position + O(12, 0) },
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.In
    )
    item.scope:later("remove", 0.15, dispose)
end
function FX.toast(config)
    local style = config.Type
    local title = U.text(config.Title, 60, style == "error" and "Error" or style == "success" and "Success" or "Imp Hub")
    local detail = U.text(config.Subtitle or config.Description, 180)
    for _, item in ipairs(FX.toasts) do
        if item.title == title and item.detail == detail and not item.closing then
            return
        end
    end
    if #FX.toasts >= 3 then
        FX.removeToast(FX.toasts[#FX.toasts], true)
    end
    local foreground = style == "success" and Theme.green
        or style == "error" and Theme.error
        or style == "warning" and Theme.amber
        or Theme.coral
    local group = U.make("CanvasGroup", UI.toastLayer, "Notification", {
        AnchorPoint = V(1, 0),
        BackgroundColor3 = style == "success" and C(17, 30, 24) or C(20, 18, 23),
        BackgroundTransparency = 0,
        GroupTransparency = 1,
        Position = UDim2.new(1, 12, 0, 10),
    })
    U.corner(group, 7)
    U.border(group, foreground, 0.24)
    local glyph = Paths[config.Icon] and config.Icon
        or style == "success" and "check"
        or style == "error" and "x"
        or "info"
    local size = 17
    U.place(U.icon(group, glyph, size, foreground), 14, 17, size, size)
    local heading = U.label(group, "Title", title, 12, foreground, "bold")
    heading.Position, heading.Size = O(40, 5), UDim2.new(1, -49, 0, 20)
    local text = U.label(group, "Detail", detail, 10, Theme.secondary)
    text.Position, text.Size = O(40, 25), UDim2.new(1, -49, 0, 26)
    text.TextYAlignment, text.TextWrapped = Enum.TextYAlignment.Top, true
    local item = { root = group, scope = Scope.new(), title = title, detail = detail }
    table.insert(FX.toasts, 1, item)
    FX.stack(true)
    U.tween(item.scope, "fade", group, 0.18, { GroupTransparency = 0 }, Enum.EasingStyle.Quart)
    item.scope:later("duration", math.clamp(U.number(config.Duration, 3), 0.25, 30), function()
        FX.removeToast(item, false)
    end)
end
function FX.clearToasts()
    for i = #FX.toasts, 1, -1 do
        FX.removeToast(FX.toasts[i], true)
    end
end

function FX.layoutDialog()
    local d, g = FX.dialog, State.geometry
    local w = math.min(g.width - 20, 388)
    local h = math.min(g.height - 20, d.copy and 178 or d.progress and 113 or 144)
    d.panel.Size = O(w, h)
    d.title.Position, d.title.Size = O(12, 7), O(w - 24, 25)
    d.message.Position, d.message.Size = O(12, 32), O(w - 24, d.copy and math.max(18, h - 117) or math.max(22, h - 78))
    if d.copy then
        U.place(d.copy, 11, h - 84, w - 22, 32)
    end
    if d.action then
        U.place(d.action.root, 12, h - 43, w - 24, 35)
    end
    if d.track then
        U.place(d.track, 15, h - 35, w - 30, 5)
    end
end
function FX.closeDialog()
    local d = FX.dialog
    if not d then
        return
    end
    FX.dialog = nil
    State.modal = nil
    d.scope:destroy()
    d.shade:Destroy()
    if State.alive then
        View.paint()
    end
end
function FX.modal(config, progress)
    if not State.alive or State.activity ~= "Idle" then
        return nil
    end
    FX.closeDialog()
    View.releaseFocus()
    View.setDrawer(false)
    local d = { scope = Scope.new(), progress = progress == true }
    FX.dialog = d
    State.modal = progress and "progress" or "result"
    d.shade = U.make("TextButton", UI.shell, "DialogOverlay", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.46,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        Modal = true,
        Size = S(1, 1),
        ZIndex = 25,
    })
    d.panel = U.make("CanvasGroup", d.shade, "Dialog", {
        Position = S(0.5, 0.5),
        AnchorPoint = V(0.5, 0.5),
        BackgroundColor3 = Theme.raised,
        BackgroundTransparency = 0,
        GroupTransparency = 1,
    })
    U.corner(d.panel, 8)
    U.border(d.panel, Theme.border, 0.24)
    d.title =
        U.middle(d.panel, "Title", U.text(config.Title, 70, progress and "Working…" or "Imp Hub"), 15, Theme.ink, "bold")
    d.message = U.middle(d.panel, "Detail", U.text(config.Description or config.Text, 360), 12, Theme.secondary)
    d.message.TextWrapped = true
    if type(config.CopyText) == "string" then
        d.copy = U.make("TextBox", d.panel, "Link", {
            BackgroundColor3 = Theme.field,
            BackgroundTransparency = 0,
            Text = U.text(config.CopyText, 2048),
            FontFace = Regular,
            TextSize = 11,
            TextColor3 = Theme.ink,
            TextEditable = false,
            ClearTextOnFocus = false,
            Selectable = true,
            Active = true,
        })
        U.corner(d.copy, 5)
        U.border(d.copy, Theme.border)
    end
    if progress then
        d.track = U.fill(d.panel, "Track", Theme.field)
        U.corner(d.track, 3)
        d.fill = U.fill(d.track, "Progress", Theme.coral)
        U.corner(d.fill, 3)
    else
        d.action = U.action(d.panel, U.text(config.ActionText or config.Action, 40, "Close"), "check", false, function()
            FX.closeDialog()
            U.call(type(config.OnAction) == "function" and config.OnAction or nil, Loader)
        end, d.scope)
    end
    local handle = {}
    function handle:SetText(text)
        if FX.dialog == d then
            d.message.Text = U.text(text, 360)
        end
        return self
    end
    function handle:SetProgress(value)
        if FX.dialog == d and d.fill then
            State.progress = math.clamp(U.number(value, State.progress), 0, 1)
            U.tween(d.scope, "progress", d.fill, 0.18, { Size = S(State.progress, 1) })
        end
        return self
    end
    function handle:Complete(result)
        if FX.dialog == d then
            result = type(result) == "table" and result or { Type = "success", Title = "Complete" }
            if result.Type == "error" or result.Type == "disabled" then
                FX.modal(result)
            else
                self:SetProgress(1)
                d.scope:later("complete", Settings.reduced and 0 or 0.20, function()
                    FX.modal(result)
                end)
            end
        end
        return self
    end
    function handle:Close()
        if FX.dialog == d then
            FX.closeDialog()
        end
    end
    d.handle = handle
    if progress then
        handle:SetProgress(config.Progress or 0)
    end
    FX.layoutDialog()
    View.paint()
    U.tween(d.scope, "entrance", d.panel, 0.16, { GroupTransparency = 0 })
    return handle
end

-- One owner for validation. Metadata is only a display snapshot. Host approval
-- is separate from SetAuthInfo, SetExpiry, and every visual state change.
local Tier = { free = true, premium = true, keyless = true }
local function importSeconds(info, seconds)
    local n = seconds == math.huge and math.huge or U.number(seconds, nil)
    if not n or n < 0 then
        info.seconds, info.deadline, info.untilUnix = nil, nil, nil
    elseif n == math.huge then
        info.seconds, info.deadline, info.untilUnix = n, nil, nil
    else
        info.seconds, info.deadline, info.untilUnix = n, os.clock() + n, U.now() + n
    end
end
function Auth.setInfo(info, deferPaint)
    local target = State.refresh or State
    local imported
    if type(info) == "table" then
        local tier = info.tier or info.keyTier
        imported = { tier = Tier[tier] and tier or nil }
        importSeconds(imported, info.secondsLeft)
    end
    target.info = imported
    if State.refresh then
        target.changed = imported ~= nil
    end
    if UI.account and not State.refresh and not deferPaint then
        View.paint()
    end
end
function Auth.setExpiry(seconds, deferPaint)
    local target = State.refresh or State
    target.expiry = seconds == math.huge and math.huge or math.max(0, U.number(seconds, 0))
    if seconds == math.huge or U.number(seconds, nil) ~= nil then
        target.info = target.info or {}
        importSeconds(target.info, seconds)
        if State.refresh then
            target.changed = true
        end
    end
    if UI.account and not State.refresh and not deferPaint then
        View.paint()
    end
end
function Auth.refreshNow()
    if not View.requireIdle() or not State.authorized or not State.callbacks.Refresh then
        return
    end
    local transaction = {
        info = State.info and table.clone(State.info),
        expiry = State.expiry,
        changed = false,
    }
    State.refresh, State.activity = transaction, "Refreshing"
    local callback = State.callbacks.Refresh
    View.paint()
    task.defer(function()
        if not State.alive or State.refresh ~= transaction then
            return
        end
        local ok, result = pcall(callback, Loader)
        if not State.alive or State.refresh ~= transaction then
            return
        end
        State.refresh, State.activity = nil, "Idle"
        if ok and result ~= false and transaction.changed then
            State.info, State.expiry = transaction.info, transaction.expiry
            Loader:Toast({
                Type = "success",
                Title = "Account Refreshed",
                Subtitle = "Latest license information received.",
            })
        else
            Loader:Toast({
                Type = "warning",
                Title = "Refresh Unavailable",
                Subtitle = "No updated license information was received.",
            })
        end
        View.paint()
    end)
end

local Failure = {
    { "expired", "Key Expired", "Your key has expired.", "Last request rejected" },
    { "rate limit", "Rate Limited", "Too many requests. Wait before trying again.", "Rate limited" },
    { "rate_limit", "Rate Limited", "Too many requests. Wait before trying again.", "Rate limited" },
    { "too many requests", "Rate Limited", "Too many requests. Wait before trying again.", "Rate limited" },
    { "request failed", "Connection Error", "The verification request failed. Try again.", "Request failed" },
    { "network", "Connection Error", "Couldn't reach the verification service. Try again.", "Request failed" },
    { "connection", "Connection Error", "Couldn't reach the verification service. Try again.", "Request failed" },
    { "timeout", "Connection Error", "The verification request timed out. Try again.", "Not confirmed" },
    {
        "protected gameplay module",
        "Module Unavailable",
        "The loader did not return a compatible module.",
        "Unconfirmed response",
    },
    { "unavailable", "Service Unavailable", "The verification service is unavailable.", "Unavailable" },
    { "invalid", "Invalid Key", "Invalid key or wrong project.", "Last request rejected" },
    { "revoked", "Key Revoked", "This key has been revoked.", "Last request rejected" },
    { "paused", "Key Paused", "This key is paused.", "Last request rejected" },
    { "hwid_mismatch", "Device Mismatch", "This key is linked to another device.", "Last request rejected" },
    { "another device", "Device Mismatch", "This key is linked to another device.", "Last request rejected" },
    { "session limit", "Session Limit", "This key has reached its active session limit.", "Last request rejected" },
    {
        "instance_limit_reached",
        "Session Limit",
        "This key has reached its active session limit.",
        "Last request rejected",
    },
}
function Auth.failure(message, key, raised, malformed)
    if raised or U.isStringTableMismatch(message) then
        if U.isStringTableMismatch(message) then
            return "Validation Failed", "The host passed a table to a string-only API.", "Not confirmed"
        end
        return "Validation Failed", "The validation handler did not finish successfully.", "Not confirmed"
    end
    if malformed then
        return "Validation Failed", "The loader did not confirm the key.", "Not confirmed"
    end
    local lower = type(message) == "string" and message:lower() or ""
    for _, row in ipairs(Failure) do
        if lower:find(row[1], 1, true) then
            return row[2], U.redact(message, key, row[3]), row[4]
        end
    end
    return "Access Not Granted", U.redact(message, key, "Key verification failed. Try again."), "Not confirmed"
end
function Auth.reject(token, title, message, provider)
    State.authorized, State.info, State.key, State.expiry = false, nil, nil, 0
    State.authError, State.message, State.provider = true, message, provider
    State.stage, State.activity = "authFailed", "Settling"
    FX.settle(false, title)
    pcall(View.paint)
    local scope = FX.validation
    scope:later("failure", Settings.reduced and 0 or 0.34, function()
        if token ~= State.token or not State.alive then
            return
        end
        FX.closeValidation()
        State.activity = "Idle"
        View.paint()
        Loader:Toast({ Type = "error", Title = title, Subtitle = message })
    end)
end

function Auth.finish(token, key, message, viaCallback)
    local fromHost = State.info and State.info.tier or nil
    if Auth.remaining() == 0 then
        -- Contradictory signed metadata must not turn into a successful handoff.
        -- The stock host retains the verified payload, so require a fresh host run.
        State.closedAttempt = true
        Auth.reject(
            token,
            "Key Expired",
            "The loader reported an expired license. Close and reload before trying again.",
            "Expired metadata returned"
        )
        return
    end
    State.authorized, State.key = true, key
    State.activity, State.stage, State.provider =
        "Completing", "authGranted", viaCallback and "Last request confirmed" or "Confirmed by host"
    State.authError, State.message = false, nil
    FX.settle(true)
    -- A cosmetic refresh must not prevent the verified feedback or handoff.
    local painted = pcall(View.paint)
    if not painted then warn("[ImpKey] Verified view refresh failed.") end
    local scope = FX.validation
    local behavior, callback = Settings.behavior, State.callbacks.Authorized
    local info = fromHost == "premium" and "Premium access enabled."
        or fromHost == "keyless" and "Keyless access enabled."
        or key and "Your key has been validated."
        or "Your access has been verified."
    local hostMessage = U.redact(message, key, "Access granted")
    local function expiredDuringExit()
        if Auth.remaining() ~= 0 then
            return false
        end
        State.closedAttempt = true
        for i = #FX.toasts, 1, -1 do
            if FX.toasts[i].title == "Access Granted" then
                FX.removeToast(FX.toasts[i], true)
            end
        end
        FX.closeValidation()
        Auth.reject(
            token,
            "Key Expired",
            "The verified license expired before handoff. Close and reload to try again.",
            "Last request confirmed"
        )
        return true
    end
    -- A single owned sequence guarantees the result gets render time before
    -- fade/destruction, even when verification returns in the same scheduler turn.
    scope:job("verified-exit", function()
        if State.visible then
            Services.Run.RenderStepped:Wait()
            Services.Run.RenderStepped:Wait()
        end
        if not State.alive or State.token ~= token or State.handoff or expiredDuringExit() then return end
        if State.visible then
            pcall(Loader.Toast, Loader, { Type = "success", Title = "Access Granted", Subtitle = info })
            task.wait(1.05)
            if not State.alive or State.token ~= token or State.handoff or expiredDuringExit() then return end
            FX.fade()
            if not Settings.reduced then task.wait(0.20) end
        end
        if not State.alive or State.token ~= token or State.handoff or expiredDuringExit() then
            return
        end
        State.handoff = true
        -- History is informational; a local storage failure cannot block authorization.
        pcall(Catalog.recordAccess)
        FX.closeValidation()
        State.activity = "Idle"
        if behavior == "destroy" then
            Loader:Destroy() -- The caller checks GetState().Name before invoking Start().
        elseif behavior == "hide" then
            Loader:Hide()
        else
            FX.modal({
                Title = "Access Granted",
                Description = hostMessage,
                ActionText = "Continue",
                OnAction = function()
                    if behavior == "products" then
                        View.go("Games", true)
                    end
                end,
            })
        end
        if callback then
            -- Host work must survive the UI scope it just left, and is never retried.
            task.defer(function()
                U.invokeHost("Host.Authorized", callback, key, hostMessage, Loader)
            end)
        end
    end)
end

function Auth.validate(value, restore)
    if not State.alive then
        return false, "destroyed"
    end
    if State.activity ~= "Idle" then
        return false, "busy"
    end
    if State.authorized or State.closedAttempt then
        return false, "already_completed"
    end
    FX.closeDialog()
    local key = U.trim(value)
    if key == "" or #key > 512 or not utf8.len(key) or key:find("%z") then
        State.authError, State.stage = true, "authFailed"
        State.message = key == "" and "Enter your key to continue."
            or #key > 512 and "The key exceeds the loader's input limit."
            or "The key has invalid text."
        View.go("Key", true)
        View.paint()
        if State.visible and key == "" then
            UI.key.field.box:CaptureFocus()
        end
        return false, key == "" and "empty_key" or "invalid_key"
    end
    local callback = State.callbacks.Validate
    if not callback then
        State.authError, State.message, State.provider = true, "The host has not installed a validator.", "Unavailable"
        View.go("Key", true)
        View.paint()
        return false, "callback_unavailable"
    end
    State.token += 1
    local token = State.token
    State.activity, State.stage, State.restoring = "Validating", restore and "authRestoring" or "authChecking", restore
    State.info, State.expiry, State.authError, State.message = nil, 0, false, nil
    State.provider = "Checking through host"
    Settings.keyVisible = false
    View.go("Key", true)
    View.releaseFocus()
    State.settingKey = true
    UI.key.field.box.Text = key
    State.settingKey = false
    FX.begin()
    pcall(View.paint)
    Life:later("slow-validation", 8, function()
        if token == State.token and State.activity == "Validating" then
            State.stage = "authSlow"
            View.paint()
        end
    end)
    task.defer(function()
        -- Let Roblox present the modal before starting host work. The host
        -- waiter owns its cleanup and must be allowed to unwind on cancellation.
        Services.Run.RenderStepped:Wait()
        Services.Run.RenderStepped:Wait()
        if not State.alive or State.token ~= token then
            return
        end
        -- Give the spinner actual rendered frames on both sides of host work.
        -- A synchronous executor call may otherwise block every frame until it returns.
        task.wait(0.20)
        if not State.alive or State.token ~= token then return end
        local ok, result, message = U.invokeHost("Host.Validate", callback, key)
        if State.alive and State.token == token then task.wait(0.25) end
        if not State.alive or State.token ~= token then
            return
        end
        Life:remove("slow-validation")
        State.restoring = false
        if ok and result == true then
            Auth.finish(token, key, message, not Auth.external)
        else
            Auth.reject(token, Auth.failure(message, key, not ok, ok and type(result) ~= "boolean"))
        end
    end)
    return true
end

-- Responsive layout and input: the same safe viewport/keyboard/drawer model
-- used by Imp Hub, but no off-screen drag range and no mobile window enlargement.
function View.clamp(x, y)
    local g = State.geometry
    return math.round(math.clamp(x, 0, math.max(0, g.area.X - g.width * g.scale))),
        math.round(math.clamp(y, 0, math.max(0, g.area.Y - g.height * g.scale)))
end
function View.layout(reveal, animateNav)
    local size = UI.viewport.AbsoluteSize
    if size.X <= 2 or size.Y <= 2 then
        local cam = workspace.CurrentCamera
        size = cam and cam.ViewportSize or V(866, 514)
        if size.X <= 2 or size.Y <= 2 then
            size = V(866, 514)
        end
    end
    local touch = Services.Input.TouchEnabled
    local keyboard = touch and Services.Input.OnScreenKeyboardVisible
    if keyboard then
        local y = Services.Input.OnScreenKeyboardPosition.Y - UI.viewport.AbsolutePosition.Y
        if y >= 90 and y < size.Y then
            size = V(size.X, y)
        end
    end
    local scale = Settings.scale
    local margin = touch and 7 or 14
    local hit = touch and math.ceil(D.touchHit / scale) or 30
    local width = math.max(1, math.floor(math.min(D.width, (size.X - 2 * margin) / scale)))
    local height = math.max(1, math.floor(math.min(D.height, (size.Y - 2 * margin) / scale)))
    local drawer = width < 660 and (not touch or size.X < size.Y * 1.18 or width < 515)
    local compact = drawer or width < 830 or touch and size.Y < 550
    local sidebar = drawer and 0 or (compact and D.landscapeSide or D.sidebar)
    local navHeader = State.route == "Games" and 42 or 54
    local header = compact and math.max(38, touch and hit or 0) or navHeader
    local toolbar = drawer and math.max(40, hit) or 0
    if keyboard and height < 204 then
        header = 0
    end
    local viewportW, viewportH = width - sidebar, math.max(1, height - header - toolbar)
    local g = {
        width = width,
        height = height,
        scale = scale,
        touch = touch,
        compact = compact,
        drawer = drawer,
        header = header,
        toolbar = toolbar,
        hit = hit,
        sidebar = sidebar,
        area = size,
        viewW = viewportW,
        viewH = viewportH,
    }
    local old = State.geometry
    State.geometry = g
    if FX.about and old and (old.viewW ~= viewportW or old.viewH ~= viewportH) then
        FX.stopAbout()
    end
    U.place(UI.shell, 0, 0, width, height)
    UI.scale.Scale = scale
    local centerX, centerY = (size.X - width * scale) / 2, (size.Y - height * scale) / 2
    local x, y = centerX, centerY
    if State.position then
        x, y = State.position.X, State.position.Y
    end
    x, y = View.clamp(x, y)
    UI.shell.Position = O(x, y)
    UI.close.root.Size = O(hit, hit)
    UI.close.root.Position = O(width - hit, 0)
    U.place(UI.body, sidebar, 0, viewportW, height)
    U.place(UI.header, 0, 0, viewportW, header + toolbar)
    U.place(UI.strip, 0, toolbar, viewportW, header)
    U.place(UI.menu.root, 0, 0, toolbar, toolbar)
    U.place(UI.islandTitle, toolbar + 5, 0, viewportW - toolbar - hit - 10, toolbar)
    UI.islandTitle.Visible, UI.menu.root.Visible = drawer, drawer
    U.place(UI.pages, 0, header + toolbar, viewportW, viewportH)
    for _, page in pairs(UI.routes) do
        page.Size = S(1, 1)
    end
    local sideWidth = drawer and math.min(width - hit, D.drawer) or sidebar
    local brandHeight = compact and 62 or 84
    local navY, navRow, navGap =
        brandHeight + (compact and 8 or 13), math.max(compact and 37 or 42, touch and hit or 0), compact and 4 or 9
    U.place(UI.sidebar, 0, 0, sideWidth, height)
    U.place(UI.sideFill, math.max(0, sideWidth - 11), 0, 11, height)
    U.place(UI.brand, 0, 0, sideWidth, brandHeight)
    U.place(UI.brandLine, 0, brandHeight - 1, sideWidth, 1)
    U.place(UI.logo, compact and 16 or 27, (brandHeight - 30) / 2, 30, 30)
    U.place(UI.title, compact and 56 or 76, 0, sideWidth - (compact and 62 or 82), brandHeight)
    local showFooter = height >= 172
    local footerY = height - (compact and 34 or 51)
    U.place(UI.footer, compact and 16 or 21, footerY, sideWidth - 26, 31)
    UI.footer.Visible = showFooter
    U.place(UI.navScroll, 0, navY, sideWidth, math.max(16, (showFooter and footerY - 3 or height - 2) - navY))
    UI.navScroll.CanvasSize = O(0, navRow * 4 + navGap * 3)
    for i, side in ipairs(SideOrder) do
        local tab = UI.sides[side]
        U.place(tab.root, 0, (i - 1) * (navRow + navGap), sideWidth, navRow)
        U.place(tab.mark, 0, 0, 3.5, navRow)
        U.place(tab.icon, compact and 17 or 25, (navRow - 18) / 2, 18, 18)
        local textX = compact and 46 or 68
        U.place(tab.label, textX, 0, sideWidth - textX - 6, navRow)
        tab:paint()
    end
    View.setDrawer(State.drawerOpen)
    View.strip(animateNav)
    View.layoutKey(g)
    View.layoutAccount(g)
    View.layoutStatus(g)
    View.layoutAbout(g)
    View.layoutSettings(g)
    View.layoutAppearance(g)
    View.layoutLanguage(g)
    View.layoutGames(g)
    FX.layout()
    if reveal and touch and Services.Input.OnScreenKeyboardVisible then
        Life:later("reveal-field", 0, function()
            if State.route ~= "Key" then
                return
            end
            local box, page = UI.key.field.box, UI.routes.Key
            if not box:IsFocused() then
                return
            end
            local delta = box.AbsolutePosition.Y
                + box.AbsoluteSize.Y
                + 7
                - (page.AbsolutePosition.Y + page.AbsoluteWindowSize.Y)
            if delta > 0 then
                page.CanvasPosition += V(0, delta)
            end
        end)
    end
end

function View.paint()
    if not State.alive or not State.geometry then
        return
    end
    local idle = View.requireIdle()
    for btn, condition in pairs(UI.busy) do
        btn:enable(idle and (condition == true or condition()))
    end
    if UI.games then
        UI.games.all:enable(idle and Catalog.mode == "recent")
        UI.games.recent:enable(idle and Catalog.mode ~= "recent")
    end
    local key = UI.key
    local editable = idle
        and State.route == "Key"
        and State.visible
        and not State.authorized
        and not State.closedAttempt
    key.field.box.TextEditable, key.field.box.Active, key.field.box.Selectable = editable, editable, editable
    local pending = State.activity == "Validating"
    key.validate:setText(pending and "Validating..." or "Validate Key")
    if pending and State.stage == "authSlow" then
        UI.validation.title.Text = "Still validating..."
        UI.validation.subtitle.Text = "Waiting for verification"
    end
    key.feedback.Text = State.message or ""
    key.feedback.Visible = State.authError == true
    key.field:paint()
    View.mask()
    local canRemember = Prefs.available()
    for _, check in ipairs(UI.checks) do
        check.checked = Settings.remember
        check:enable(idle and canRemember)
        check:paint()
    end
    UI.settings.motion.checked = Settings.reduced
    UI.settings.motion:paint()
    View.paintAppearance()
    View.paintLanguage()
    UI.settings.note.Text = Prefs.note
        or (
            canRemember and "Keys are saved only by the Imp Hub loader after verification."
            or "Saved-key storage isn't available on this client."
        )
    View.layoutKey(State.geometry)
    View.account()
    Catalog.paintStatus()
end

function View.bindInput()
    local input = Services.Input
    local function queueLayout()
        State.drag = nil
        Life:later("layout", 0, function()
            View.layout(true)
            View.paint()
        end)
    end
    Life:connect(UI.viewport:GetPropertyChangedSignal("AbsoluteSize"), queueLayout)
    for _, prop in ipairs({ "OnScreenKeyboardVisible", "OnScreenKeyboardPosition", "TouchEnabled" }) do
        Life:connect(input:GetPropertyChangedSignal(prop), queueLayout)
    end
    for _, handle in ipairs({ UI.brand, UI.dragBar, UI.islandTitle }) do
        Life:connect(handle.InputBegan, function(io)
            local kind = io.UserInputType
            if
                not State.visible
                or not View.requireIdle()
                or State.drag
                or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch)
            then
                return
            end
            State.drag = {
                input = io,
                touch = kind == Enum.UserInputType.Touch,
                point = V(io.Position.X, io.Position.Y),
                start = V(UI.shell.Position.X.Offset, UI.shell.Position.Y.Offset),
            }
        end)
    end
    Life:connect(input.InputChanged, function(io)
        local d = State.drag
        if
            not d
            or (d.touch and io ~= d.input)
            or (not d.touch and io.UserInputType ~= Enum.UserInputType.MouseMovement)
        then
            return
        end
        local position = d.start + V(io.Position.X, io.Position.Y) - d.point
        local x, y = View.clamp(position.X, position.Y)
        State.position = V(x, y)
        UI.shell.Position = O(x, y)
    end)
    Life:connect(input.InputEnded, function(io)
        if State.drag and State.drag.input == io then
            State.drag = nil
        end
    end)
    Life:connect(input.WindowFocusReleased, function()
        State.drag = nil
    end)
    Life:connect(input.InputBegan, function(io, processed)
        if State.captureToggle and State.visible and State.route == "Appearance" and View.requireIdle() and io.UserInputType == Enum.UserInputType.Keyboard then
            State.captureToggle = nil
            Life:remove("capture-toggle")
            if io.KeyCode ~= Enum.KeyCode.Escape and io.KeyCode ~= Enum.KeyCode.Unknown then
                Loader:SetToggleKey(io.KeyCode)
            else View.paintAppearance() end
            return
        end
        if processed or input:GetFocusedTextBox() then
            return
        end
        if Settings.toggle and io.KeyCode == Settings.toggle then
            if State.visible then
                Loader:Hide()
            else
                Loader:Show()
            end
        elseif io.KeyCode == Enum.KeyCode.Escape then
            if FX.dialog then
                FX.closeDialog()
            elseif State.drawerOpen then
                View.setDrawer(false)
            end
        end
    end)
end

-- Imp HubUi compatibility surface ------------------------------------------------
local function hook(name, callback)
    assert(callback == nil or type(callback) == "function", name .. " callback must be a function or nil")
    if State.alive then
        State.callbacks[name] = callback
    end
    return Loader
end
function Loader:SetTitle(_title)
    -- The renderer always presents the official Imp Hub title.
    return self
end
function Loader:SetVersion(version)
    if State.alive then
        Settings.version = U.text(version, 48)
        UI.footer.Text = Settings.version == "" and "Release" or "Release " .. Settings.version
    end
    return self
end
function Loader:SetKeyLink(_url)
    -- Imp HubUi's public reward gateway is fixed and takes precedence over host URLs.
    return self
end
function Loader:SetOnGetKey(callback)
    return hook("GetKey", callback)
end
function Loader:SetOnValidate(callback)
    assert(callback == nil or type(callback) == "function", "SetOnValidate expects a function or nil")
    if State.alive and Auth.pending then
        return self, false
    end
    if State.alive then
        Auth.external = false
    end
    return hook("Validate", callback)
end
function Loader:SetOnAuthorized(callback)
    return hook("Authorized", callback)
end
function Loader:SetOnDestroyed(callback)
    return hook("Destroyed", callback)
end
function Loader:SetOnForgetKey(callback)
    hook("ForgetKey", callback)
    if State.alive then
        View.paint()
    end
    return self
end
function Loader:SetOnRefresh(callback)
    hook("Refresh", callback)
    if State.alive then
        View.paint()
    end
    return self
end
function Loader:SetAuthInfo(info)
    if State.alive then
        Auth.setInfo(info)
    end
    return self
end
function Loader:SetExpiry(seconds)
    if State.alive then
        Auth.setExpiry(seconds)
    end
    return self
end
function Loader:GetExpiry()
    return State.expiry
end
function Loader:SetSuccessBehavior(behavior)
    assert(
        behavior == "products" or behavior == "stay" or behavior == "hide" or behavior == "destroy",
        "Unknown success behavior"
    )
    if State.alive then
        Settings.behavior = behavior
    end
    return self
end
function Loader:Validate(key)
    if not State.alive then
        return false, "destroyed"
    end
    return Auth.validate(key ~= nil and key or UI.key.field.box.Text, false)
end
function Loader:AutoValidate(key)
    return Auth.validate(key, true)
end
function Loader:SetKeyVisible(value)
    if not State.alive or (value == true and (not View.requireIdle() or State.route ~= "Key")) then
        return self, false
    end
    Settings.keyVisible = value == true
    View.mask()
    return self, true
end
function Loader:IsKeyVisible()
    return Settings.keyVisible
end
function Loader:PasteKey()
    if not View.requireIdle() or State.route ~= "Key" or State.authorized then
        return false, "busy"
    end
    local read = U.cap("getclipboard", "readclipboard")
    if not read then
        return false, "clipboard_unavailable"
    end
    local ok, val = pcall(read)
    if not State.alive then
        return false, "destroyed"
    end
    if not View.requireIdle() or State.route ~= "Key" or State.authorized then
        return false, "busy"
    end
    val = ok and U.trim(val) or ""
    if val == "" or #val > 4096 or val:find("[%z\r\n]") or not utf8.len(val) then
        return false, "invalid_clipboard"
    end
    Settings.keyVisible = false
    UI.key.field.box.Text = val
    UI.key.field.box:CaptureFocus()
    return true
end
function Loader:ForgetSavedKey()
    if not View.requireIdle() then
        return false, "busy"
    end
    local callback = State.callbacks.ForgetKey
    if not callback then
        return false, "callback_unavailable"
    end
    State.activity = "ForgettingKey"
    View.paint()
    local ok, result = pcall(callback, self)
    if not State.alive then
        return false, "destroyed"
    end
    State.activity = "Idle"
    local removed = ok and result == true
    if removed then
        Settings.keyVisible = false
        UI.key.field.box.Text = ""
        State.authError, State.message = false, nil
        self:Toast({ Type = "success", Title = "Saved Key Removed", Subtitle = "The current session was not revoked." })
    else
        self:Toast({
            Type = "warning",
            Title = "Saved Key Not Removed",
            Subtitle = "Couldn't clear the saved key on this device.",
        })
    end
    View.paint()
    return removed, not removed and "delete_failed" or nil
end
function Loader:SetReducedMotion(value)
    if State.alive and Settings.reduced ~= (value == true) then
        Settings.reduced = value == true
        if Settings.reduced then
            FX.stopAbout()
            if FX.validation and State.activity == "Validating" then
                FX.spin()
            end
        elseif FX.validation and UI.shade.Visible then
            FX.spin()
        end
        Prefs.changed(false)
        View.paint()
    end
    return self
end
function Loader:SetUIScale(value)
    if State.alive then
        Settings.scale = math.clamp(U.number(value, 1), 0.85, 1.15)
        View.layout(true)
        Prefs.changed(false)
    end
    return self
end
function Loader:SetToggleKey(key)
    if State.alive and (key == nil or (typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode and key ~= Enum.KeyCode.Unknown)) then
        Settings.toggle = key
        Prefs.changed(false)
        View.paintAppearance()
    end
    return self
end
function Loader:Show()
    if State.alive then
        State.visible = true
        UI.shell.Visible, UI.restore.root.Visible = true, false
        View.layout(false)
        View.paint()
    end
    return self
end
function Loader:Hide()
    if State.alive then
        View.releaseFocus()
        View.setDrawer(false)
        FX.stopAbout()
        State.captureToggle = nil
        Life:remove("capture-toggle")
        if UI.appearance then UI.appearance.drag, UI.appearance.pendingScale = nil, nil end
        State.visible, State.drag, Settings.keyVisible = false, nil, false
        UI.shell.Visible = false
        UI.restore.root.Visible = State.activity ~= "Completing"
        View.paint()
    end
    return self
end
function Loader:ShowPreferences(visible)
    if not View.requireIdle() then
        return self, false
    end
    local inSettings = View.sideFor(State.route) == "Settings"
    if visible == false and inSettings then
        View.go(State.beforeSettings or State.sub)
    elseif visible ~= false and not inSettings then
        State.beforeSettings = State.route
        View.go("Settings")
    end
    return self, true
end
function Loader:ShowAuth()
    View.go("Key")
    return self
end
function Loader:ShowProducts()
    View.go("Games")
    return self
end
function Loader:ShowLicenses()
    return Settings.offer and View.go("About") or false
end
function Loader:SetProducts(products)
    if State.alive then
        assert(type(products) == "table", "SetProducts expects an array of product configurations")
        Catalog.revision += 1
        Life:remove("registry")
        Life:remove("registry-timeout")
        local rows, lookup = Catalog.normalize(products, false)
        Catalog.install(rows, lookup)
    end
    return self
end
function Loader:Toast(config)
    if not State.alive then
        return nil
    end
    FX.toast(type(config) == "table" and config or { Subtitle = U.text(config, 180) })
    return self
end
function Loader:ClearToasts()
    if State.alive then
        FX.clearToasts()
    end
    return self
end
function Loader:ShowLoading(config)
    return FX.modal(type(config) == "table" and config or { Text = config }, true)
end
function Loader:SetProgress(value)
    if FX.dialog then
        FX.dialog.handle:SetProgress(value)
    end
    return self
end
function Loader:HideLoading()
    if State.modal == "progress" then
        FX.closeDialog()
    end
    return self
end
function Loader:ShowResult(config)
    FX.modal(type(config) == "table" and config or { Description = config })
    return self
end
function Loader:CloseModal()
    FX.closeDialog()
    return self
end
function Loader:SetStatus(value, product)
    if not State.alive then
        return self
    end
    if product ~= nil then
        for _, item in ipairs(Catalog.entries) do
            if item.id == tostring(product) then
                item.status = U.text(value, 32)
                break
            end
        end
        Catalog.paintStatus()
    elseif FX.dialog then
        FX.dialog.handle:SetText(value)
    end
    return self
end
function Loader:SetCommunityEnabled(enabled)
    if State.alive then
        Settings.community = enabled == true
        View.layoutAbout(State.geometry)
    end
    return self
end
function Loader:SetCommunityLink(link)
    if not State.alive then
        return self, false
    end
    local url = U.url(link)
    if not url and U.trim(link) ~= "" then
        return self, false
    end
    Settings.communityLink = url
    View.layoutAbout(State.geometry)
    return self, true
end
function Loader:GetCommunityLink()
    return Settings.communityLink or DISCORD
end
function Loader:SetOnSocial(callback)
    return hook("Social", callback)
end
function Loader:SetLicenseOfferEnabled(enabled)
    if State.alive then
        Settings.offer = enabled == true
        View.layoutAbout(State.geometry)
    end
    return self
end
function Loader:SetLicenseStoreLink(link)
    if not State.alive or type(link) ~= "string" then
        return self, false
    end
    local url = U.url(link)
    if not url and U.trim(link) ~= "" then
        return self, false
    end
    Settings.store = url
    return self, true
end

function Loader:GetState()
    local page = State.route == "Games" and "Products" or State.route == "About" and "Licenses" or "Auth"
    local name = not State.alive and "Destroyed"
        or not State.visible and "Hidden"
        or State.activity == "Completing" and "AuthCompleting"
        or State.activity == "Validating" and "Validating"
        or State.activity == "Settling" and "Validating"
        or State.activity ~= "Idle" and State.activity
        or State.modal == "progress" and "ProductProgress"
        or State.modal and "ModalOpen"
        or page == "Products" and "ProductBrowser"
        or page == "Licenses" and "LicenseBrowser"
        or UI.key and UI.key.field.box:IsFocused() and "AuthFocused"
        or State.authorized and "Authorized"
        or "AuthIdle"
    return {
        Name = name,
        Page = page,
        Activity = State.activity,
        Visible = State.visible,
        KeyVisible = Settings.keyVisible,
        RememberMe = Settings.remember,
        AuthError = State.authError == true,
        Authorized = State.authorized,
        Language = Settings.language,
        UIScale = Settings.scale,
        ReducedMotion = Settings.reduced,
        CommunityEnabled = Settings.community,
        CommunityDockVisible = false,
        CommunityDismissed = Settings.communityDismissed,
        ExternalAuthPending = Auth.pending ~= nil and not Auth.pending.done,
        ExternalAuthSubmitted = Auth.external and Auth.consumed or false,
        AuthStage = State.stage,
        AccessTier = State.authorized and State.info and State.info.tier or nil,
        ExpirySeconds = State.expiry,
        Progress = State.progress,
        Modal = State.modal,
        Route = State.route,
        LicenseRemaining = State.authorized and Auth.remaining() or nil,
    }
end

-- Legacy pre-auth transport. Submitting input never grants access. A protected
-- host must explicitly provide its already-verified metadata on confirmation.
function Auth.settleExternal(accepted, message, info)
    local req = Auth.pending
    if not req or req.done then
        return false, "no_pending_submission"
    end
    if accepted then
        if not State.alive or req.token ~= State.token then
            return false, "stale_submission"
        end
        if type(info) ~= "table" or (info.tier ~= "free" and info.tier ~= "premium") then
            return false, "missing_auth_metadata"
        end
        -- Commit verified metadata before waking the waiting validation worker.
        -- Account rendering is performed by Auth.finish, not by the transport.
        Auth.setInfo(info, true)
        Auth.setExpiry(info.secondsLeft, true)
    end
    req.done, req.accepted, req.message = true, accepted == true, message
    Life:remove(req)
    req.signal:Fire()
    return true
end
function Auth.externalWait(key)
    if Auth.consumed then
        return false, "This prompt has already submitted a key. Reload to try again."
    end
    local callback = State.callbacks.KeySubmit
    if not callback then
        return false, "The host has not installed a validator."
    end
    local req = { token = State.token, signal = U.make("BindableEvent", nil, "ProtectedAuthResult") }
    Auth.pending, Auth.consumed = req, true
    Life:later(req, 30, function()
        Auth.settleExternal(false, "The FlowAuth confirmation timed out.")
    end)
    local ok, submitted, submitMessage = U.invokeHost("Host.KeySubmit", callback, key, Loader)
    if not ok or submitted == false then
        Auth.settleExternal(false, U.isStringTableMismatch(submitMessage) and "The host passed a table to a string-only API." or nil)
    end
    if not req.done then
        req.signal.Event:Wait()
    end
    Life:remove(req)
    req.signal:Destroy()
    if Auth.pending == req then
        Auth.pending = nil
    end
    return req.accepted == true,
        req.message or (req.accepted and "Access granted" or "FlowAuth did not confirm this run.")
end
function Loader:SetOnKeySubmit(callback)
    assert(callback == nil or type(callback) == "function", "SetOnKeySubmit expects a function or nil")
    if State.alive then
        if Auth.pending or Auth.consumed then
            return self, false
        end
        Auth.external = callback ~= nil
        State.callbacks.KeySubmit = callback
        State.callbacks.Validate = callback and Auth.externalWait or nil
    end
    return self, true
end
function Loader:ConfirmExternalAuth(info, message)
    if not Auth.external then
        return false, "not_external_auth"
    end
    return Auth.settleExternal(true, message, info)
end
function Loader:CancelExternalAuth(message)
    return Auth.settleExternal(false, type(message) == "string" and U.text(message, 240) or nil)
end
function Loader:CompleteVerifiedAuth(info, message)
    if not State.alive then
        return false, "destroyed"
    end
    if State.authorized or State.activity ~= "Idle" or Auth.pending or Auth.consumed or State.closedAttempt then
        return false, "busy_or_completed"
    end
    if type(info) ~= "table" or (info.tier ~= "free" and info.tier ~= "premium") then
        return false, "missing_auth_metadata"
    end
    FX.closeDialog()
    Auth.setInfo(info)
    Auth.setExpiry(info.secondsLeft)
    State.token += 1
    self:Show()
    Auth.finish(State.token, nil, message, false)
    return not State.closedAttempt, State.closedAttempt and "expired" or nil
end
function Loader:AwaitFlowKey(currentKey, _options)
    if not State.alive then
        error("[IMP HUB] Key prompt is already closed", 0)
    end
    local slot, owner = "__PlakFlowInitBridgeV1", "PLAK/flow_init/v1"
    local old = Env[slot]
    if type(old) == "table" and old.Owner == owner then
        if old.ScriptStarted or not old.Finished then
            if old.Loader ~= self then
                self:Destroy()
            end
            error("[IMP HUB] A FlowAuth run is already active; restart before retrying", 0)
        end
        if old.Loader and old.Loader ~= self then
            U.call(old.Loader.Destroy, old.Loader)
        end
    end
    local bridge = {
        Owner = owner,
        Stage = "prompt",
        Finished = false,
        Loader = self,
        Flow = type(Env.FlowAuth) == "table" and Env.FlowAuth or nil,
    }
    Env[slot] = bridge
    local submit = U.make("BindableEvent", nil, "ImpHubFlowInitSubmission")
    local selected
    local file = "ImpHub/saved_key.txt"
    local read, exists, write, delete = U.cap("readfile"), U.cap("isfile"), U.cap("writefile"), U.cap("delfile")
    local function remove()
        if exists then
            local ok, had = pcall(exists, file)
            if ok and not had then
                return true
            end
        end
        local ok, result = U.call(delete, file)
        if ok and result ~= false then
            return true
        end
        ok, result = U.call(write, file, "")
        return ok and result ~= false
    end
    bridge.ClearCredential = function()
        selected = nil
    end
    bridge.SaveAcceptedKey = function()
        if bridge.Accepted ~= true then
            return false
        end
        local key = selected
        selected = nil
        if not Settings.remember or not write or type(key) ~= "string" or key == "" then
            return false
        end
        local ok, result = pcall(function()
            local make, folder = U.cap("makefolder"), U.cap("isfolder")
            if make and (not folder or not folder("ImpHub")) then
                pcall(make, "ImpHub")
            end
            return write(file, key)
        end)
        return ok and result ~= false
    end
    self:SetTitle(TITLE):SetVersion("1.1.0"):SetSuccessBehavior("destroy")
    self:SetOnForgetKey((delete or write) and remove or nil)
    if not Settings.remember then
        remove()
    end
    self:SetOnDestroyed(function()
        if bridge.Accepted then
            return
        end
        bridge.Cancelled, bridge.Stage, selected = true, "cancelled", nil
        if bridge.Submitted then
            local flow = bridge.Flow
            if flow and type(flow.Stop) == "function" then
                bridge.Finished = pcall(flow.Stop, flow)
            end
        else
            bridge.Finished = true
            if submit then
                submit:Fire()
            end
        end
    end)
    self:SetOnKeySubmit(function(key)
        if bridge.Submitted or bridge.Cancelled or not submit then
            return false
        end
        selected = key
        bridge.Flow = bridge.Flow or (type(Env.FlowAuth) == "table" and Env.FlowAuth or nil)
        bridge.Submitted, bridge.Stage = true, "awaiting-flowauth"
        submit:Fire()
        return true
    end)
    local initial = U.trim(currentKey)
    if #initial > 512 then
        self:Destroy()
        submit:Destroy()
        submit = nil
        error("[IMP HUB] script_key exceeds the input limit", 0)
    end
    if initial == "" and Settings.remember and read and exists then
        local ok, val = pcall(function()
            return exists(file) and read(file) or nil
        end)
        local saved = ok and U.trim(val) or ""
        if #saved <= 512 and utf8.len(saved) then
            initial = saved
        end
    end
    if initial ~= "" then
        self:AutoValidate(initial)
    end
    if not bridge.Submitted and not bridge.Cancelled then
        submit.Event:Wait()
    end
    submit:Destroy()
    submit = nil
    if bridge.Cancelled or not selected then
        error("[IMP HUB] Key prompt cancelled", 0)
    end
    return selected
end

function Loader:Destroy()
    if not State.alive then
        return
    end
    local destructor = State.callbacks.Destroyed
    State.alive, State.visible = false, false
    State.token += 1
    Auth.settleExternal(false)
    State.drag, State.refresh, State.activity = nil, nil, "Idle"
    State.modal, State.info, State.key, State.message = nil, nil, nil, nil
    State.authError, Settings.keyVisible = false, false
    if Env[OWNER] == self then
        Env[OWNER] = nil
    end
    table.clear(State.callbacks)
    if UI.key then
        pcall(function()
            UI.key.field.box:ReleaseFocus(false)
            UI.key.field.box.Text = ""
        end)
    end
    Life:destroy()
    FX.closeValidation()
    FX.closeDialog()
    FX.stopAbout()
    FX.clearToasts()
    table.clear(Catalog.rows)
    table.clear(Catalog.media)
    table.clear(Catalog.results)
    table.clear(Catalog.entries)
    table.clear(Catalog.byPlace)
    Catalog.artworkIds = nil
    if UI.gui and not State.guiDestroying then
        UI.gui:Destroy()
    end
    table.clear(UI)
    table.clear(View.localized)
    if Prefs.dirty then
        Prefs.save()
    end
    if destructor then
        local ok = pcall(destructor, self)
        if not ok then
            warn("[ImpKey] Destroy callback failed.")
        end
    end
end

local function initialize()
    local player = Services.Players.LocalPlayer
    local parent = player and (player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5))
    assert(parent, "ImpKey requires a client PlayerGui")
    local previous = Env[OWNER]
    if type(previous) == "table" and previous.__ImpHubOwned and type(previous.Destroy) == "function" then
        pcall(previous.Destroy, previous)
    end
    for _, child in ipairs(parent:GetChildren()) do
        if child:IsA("ScreenGui") and child:GetAttribute("ImpHubUiOwned") == true then
            local signal = child:FindFirstChild("ImpHubDispose")
            if signal and signal:IsA("BindableEvent") then
                signal:Fire()
            end
            child:Destroy()
        end
    end
    Prefs.load()
    if Settings.autoLanguage then Settings.language = View.detectLanguage() end
    View.applyPalette()
    Catalog.loadHistory()
    Env[OWNER] = Loader
    View.shell(parent)
    View.buildKey()
    View.buildAccount()
    View.buildStatus()
    View.buildGames()
    View.buildAbout()
    View.buildSettings()
    View.buildAppearance()
    View.buildLanguage()
    FX.build()
    View.bindInput()
    local dispose = U.make("BindableEvent", UI.gui, "ImpHubDispose")
    Life:connect(dispose.Event, function()
        Loader:Destroy()
    end)
    Life:connect(UI.gui.Destroying, function()
        State.guiDestroying = true
        Loader:Destroy()
    end)
    Life:connect(UI.gui.AncestryChanged, function()
        if not UI.gui.Parent then
            Loader:Destroy()
        end
    end)
    View.layout(false)
    View.paint()
    UI.gui.Enabled = true
    UI.gui:SetAttribute("Theme", Settings.theme)
    UI.gui:SetAttribute("ThemeRevision", View.themeRevision)
    View.refreshLanguage()
    Catalog.fetch()
end
local ok, initError = pcall(initialize)
if not ok then
    U.boundaryFailure("Initialize", initError)
    Loader:Destroy()
    -- Initialization diagnostics must never include raw host/parser exceptions.
    error("[ImpKey] Could not initialize the native key window.", 0)
end
return Loader
