local TweenService = game:GetService("TweenService")

local Fx = {}
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

function Fx.pick(tbl, ...)
    if type(tbl) ~= "table" then return nil end
    for _, key in ipairs({...}) do
        if tbl[key] ~= nil then return tbl[key] end
    end
    return nil
end
local pick = Fx.pick

function Fx.copy(t)
    local out = {}
    if type(t) == "table" then
        for k, v in pairs(t) do out[k] = v end
    end
    return out
end

function Fx.lighten(c, a) return c:Lerp(WHITE, a) end

function Fx.depthStrength(cw)
    local d = pick(cw, "Depth", "depth")
    if d == false then return 0 end
    if type(d) == "number" then return math.clamp(d, 0, 2) end
    if type(d) == "table" then
        if pick(d, "enabled", "Enabled") == false then return 0 end
        return math.clamp(tonumber(pick(d, "strength", "Strength")) or 1, 0, 2)
    end
    return 1
end

function Fx.shade(strength, amount)
    local v = math.clamp(1 - amount * strength, 0, 1)
    return ColorSequence.new(WHITE, Color3.new(v, v, v))
end

local function tween(obj, info, props, instant)
    if not obj then return end
    if instant then
        for k, v in pairs(props) do obj[k] = v end
    else
        TweenService:Create(obj, info, props):Play()
    end
end

function Fx.setShadowSize(s, pad)
    pad = math.max(tonumber(pad) or 30, 1)
    s.Size = UDim2.new(1, pad * 2, 1, pad * 2)
    s.SliceScale = math.clamp(pad / 24, 0.7, 1.5)
end

function Fx.newShadow(parent, cfg, z)
    local s = Instance.new("ImageLabel")
    s.Name = "Shadow"
    s.AnchorPoint = Vector2.new(0.5, 0.5)
    s.Position = UDim2.new(0.5, 0, 0.5, 0)
    s.BackgroundTransparency = 1
    s.Image = "rbxassetid://6014261993"
    s.ScaleType = Enum.ScaleType.Slice
    s.SliceCenter = Rect.new(49, 49, 450, 450)
    s.ImageColor3 = pick(cfg, "color", "Color") or BLACK
    s.ImageTransparency = pick(cfg, "transparency", "Transparency") or 0.55
    s.ZIndex = z or 0
    s.Active = false
    Fx.setShadowSize(s, pick(cfg, "size", "Size") or 30)
    s.Parent = parent
    return s
end

function Fx.addBorderGradient(stroke, color, strength)
    local g = Instance.new("UIGradient")
    g.Rotation = 90
    g.Parent = stroke
    local obj = { gradient = g }
    function obj.set(c, s)
        g.Color = ColorSequence.new(c:Lerp(WHITE, 0.4), c:Lerp(BLACK, 0.15))
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, math.clamp(0.7 * s, 0, 1)),
        })
    end
    obj.set(color, strength)
    return obj
end

function Fx.addDepth(body, strength, z, radius)
    local parts = {}
    local r = radius or 8

    local grad = Instance.new("UIGradient")
    grad.Rotation = 90
    grad.Parent = body

    local sheen = Instance.new("Frame")
    sheen.Name = "Sheen"
    sheen.Size = UDim2.new(1, 0, 0.5, 0)
    sheen.BackgroundColor3 = WHITE
    sheen.BorderSizePixel = 0
    sheen.Active = false
    sheen.ZIndex = z or 1
    sheen.Parent = body

    local sheenCorner = Instance.new("UICorner")
    sheenCorner.CornerRadius = UDim.new(0, r)
    sheenCorner.Parent = sheen

    local sg = Instance.new("UIGradient")
    sg.Rotation = 90
    sg.Parent = sheen

    local gloss = Instance.new("Frame")
    gloss.Name = "Gloss"
    gloss.Size = UDim2.new(1, -24, 0, 1)
    gloss.Position = UDim2.new(0, 12, 0, 0)
    gloss.BackgroundColor3 = WHITE
    gloss.BorderSizePixel = 0
    gloss.Active = false
    gloss.ZIndex = 10
    gloss.Parent = body
    local gg = Instance.new("UIGradient")
    gg.Parent = gloss

    parts.sheen, parts.gloss, parts.grad = sheen, gloss, grad

    function parts.update(s)
        grad.Color = Fx.shade(s, 0.30)
        sg.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1 - math.clamp(0.12 * s, 0, 1)),
            NumberSequenceKeypoint.new(1, 1),
        })
        gg.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 1 - math.clamp(0.5 * s, 0, 1)),
            NumberSequenceKeypoint.new(1, 1),
        })
    end
    parts.update(strength)
    return parts
end

--====================================================================
--  createInfoGui
--====================================================================
local SAVE_FILE = "FinaleScrGuiPositions.json"
local SaveHttp = game:GetService("HttpService")

-- Всегда читаем файл с диска (а не из памяти окна), чтобы не потерять записи других окон
local function readSaveFile()
    if not (isfile and readfile) then return {} end
    if not isfile(SAVE_FILE) then return {} end
    local ok, raw = pcall(readfile, SAVE_FILE)
    if not ok or type(raw) ~= "string" or raw == "" then return {} end
    local ok2, data = pcall(function() return SaveHttp:JSONDecode(raw) end)
    if ok2 and type(data) == "table" then return data end
    return {}
end

-- Читает файл заново, меняет только запись этого окна и пишет обратно
local function writeSaveEntry(id, entry)
    if not writefile then return false end
    local data = readSaveFile()
    data[id] = entry
    local ok, encoded = pcall(function() return SaveHttp:JSONEncode(data) end)
    if not ok then return false end
    return (pcall(writefile, SAVE_FILE, encoded))
end

-- Defaults для строк (InfoGui, InfoText): значения, с которыми появляются НОВЫЕ строки.
-- Плоские ключи текста: color, font, outlineColor, outlineSize.
-- Плоские ключи тоггла: imageOn, imageOff, enabledColor, disabledColor, side.
-- Таблицы text = {...} и toggle = {...} задают поля явно (так можно задать outlineColor самого тоггла).
-- Значение false убирает значение по умолчанию для ключа.
local function mergeLineDefaults(defs, src)
    if type(src) ~= "table" then return end
    local function put(dst, key, v)
        if v == nil then return end
        if v == false then dst[key] = nil else dst[key] = v end
    end
    put(defs.text, "color", pick(src, "color", "Color"))
    put(defs.text, "font", pick(src, "font", "Font"))
    put(defs.text, "outlineColor", pick(src, "outlineColor", "OutlineColor"))
    put(defs.text, "outlineSize", pick(src, "outlineSize", "OutlineSize"))
    put(defs.toggle, "imageOn", pick(src, "imageOn", "ImageOn"))
    put(defs.toggle, "imageOff", pick(src, "imageOff", "ImageOff"))
    put(defs.toggle, "enabledColor", pick(src, "enabledColor", "EnabledColor"))
    put(defs.toggle, "disabledColor", pick(src, "disabledColor", "DisabledColor"))
    put(defs.toggle, "side", pick(src, "side", "Side"))
    local t = pick(src, "text", "Text")
    if type(t) == "table" then
        for k, v in pairs(t) do put(defs.text, k, v) end
    end
    local tg = pick(src, "toggle", "Toggle")
    if type(tg) == "table" then
        for k, v in pairs(tg) do put(defs.toggle, k, v) end
    end
end

-- Defaults для целей радара: color, size, visible, text
local function mergeTargetDefaults(defs, src)
    if type(src) ~= "table" then return end
    for _, key in ipairs({ "color", "size", "visible", "text" }) do
        local v = pick(src, key, key:sub(1, 1):upper() .. key:sub(2))
        if v ~= nil then
            if v == false and key ~= "visible" then defs[key] = nil else defs[key] = v end
        end
    end
end

-- Приводит картинку к виду rbxassetid://id.
-- Число или строка из цифр -> rbxassetid://число. 0, nil и мусор -> nil (кнопка по умолчанию).
local function normalizeAsset(v)
    local s
    if type(v) == "number" then
        s = string.format("%.0f", v)
    elseif type(v) == "string" then
        s = (v:gsub("%s", ""))
    else
        return nil
    end
    if string.match(s, "^%d+$") then
        if tonumber(s) == 0 then return nil end
        return "rbxassetid://" .. s
    end
    local digits = string.match(s, "^rbxassetid://(%d+)$")
    if digits then
        if tonumber(digits) == 0 then return nil end
        return s
    end
    if string.match(s, "^rbxasset://") or string.match(s, "^https?://") then return s end
    return nil
end

function createInfoGui(config)
    config = config or {}

    local UserInputService = game:GetService("UserInputService")
    local CoreGui          = game:GetService("CoreGui")
    local HttpService      = game:GetService("HttpService")
    local TextService      = game:GetService("TextService")
    local RunService       = game:GetService("RunService")

    local function resolveUDim2(val, default)
        if typeof(val) == "UDim2" then return val end
        if type(val) == "table" then
            if val.x ~= nil and val.y ~= nil then
                return UDim2.fromOffset(val.x, val.y)
            elseif val.XScale ~= nil and val.YScale ~= nil then
                return UDim2.new(val.XScale, val.XOffset or 0, val.YScale, val.YOffset or 0)
            end
        end
        return default
    end

    local cw = pick(config, "CustomWindow", "customWindow") or {}
    local function sub(...) return Fx.copy(pick(cw, ...)) end

    local bg             = sub("Background", "background")
    local topbar         = sub("Topbar", "topbar")
    local topbarLine     = sub("TopbarLine", "topbarLine")
    local titleCfg       = sub("Title", "title")
    local borderCfg      = sub("Border", "border")
    local cornerCfg      = sub("Corner", "corner")
    local shadowCfg      = sub("Shadow", "shadow")
    local lineToggleCfg  = sub("LineToggle", "lineToggle")
    local scrollbarCfg   = sub("Scrollbar", "scrollbar")
    local lineTextCfg    = sub("LineText", "lineText")
    local fontCfg        = sub("Font", "font")
    local accentCfg      = sub("Accent", "accent")
    local toggleImageCfg = sub("ToggleImage", "toggleImage")
    local depth          = Fx.depthStrength(cw)

    local function accentColor()
        return pick(accentCfg, "color", "Color") or pick(topbarLine, "color", "Color") or Color3.fromRGB(70, 140, 255)
    end
    local function cBg()     return pick(bg, "color", "Color") or Color3.fromRGB(14, 17, 26) end
    local function tBg()     return pick(bg, "transparency", "Transparency") or 0.08 end
    local function cTop()    return pick(topbar, "color", "Color") or Color3.fromRGB(22, 26, 38) end
    local function tTop()    return pick(topbar, "transparency", "Transparency") or 0.2 end
    local function cBorder() return pick(borderCfg, "color", "Color") or Color3.fromRGB(70, 85, 125) end
    local function tBorder() return pick(borderCfg, "transparency", "Transparency") or 0.2 end
    local function radius()  return pick(cornerCfg, "radius", "Radius") or 10 end
    local function lineTextColor() return pick(lineTextCfg, "color", "Color") or Color3.fromRGB(235, 238, 248) end
    local function tShadow() return pick(shadowCfg, "transparency", "Transparency") or 0.55 end

    local guiName   = pick(config, "Name", "name") or "CustomWindow"
    local title     = pick(config, "Title", "title") or "Window"
    local size      = resolveUDim2(pick(config, "Size", "size"), UDim2.fromOffset(200, 500))
    local scale     = pick(config, "Scale", "scale") or 1
    local position  = resolveUDim2(pick(config, "Position", "position"), UDim2.new(0.05, 0, 0.15, 0))
    local textSize  = pick(config, "TextSize", "textSize") or 14

    local startVisible = pick(config, "Visible", "visible")
    if startVisible == nil then startVisible = true end
    local isShown = startVisible == true

    local reload = pick(config, "Reload", "reload")
    if reload == nil then reload = true end

    local autoSizeCfg = pick(config, "AutoSize", "autoSize") or {}
    local autoSizeEnabled = pick(autoSizeCfg, "Enabled", "enabled")
    if autoSizeEnabled == nil then autoSizeEnabled = true end
    local autoSizeWindowEdge = pick(autoSizeCfg, "WindowEdge", "windowEdge")
    if autoSizeWindowEdge == nil then autoSizeWindowEdge = false end
    local autoSizeWindowEdgeWithSize = pick(autoSizeCfg, "WindowEdgeWithSize", "windowEdgeWithSize")
    if autoSizeWindowEdgeWithSize == nil then autoSizeWindowEdgeWithSize = false end

    local autoSizeSide = pick(autoSizeCfg, "side", "Side") or "down"

    local function parseSide(side)
        side = tostring(side or "down"):lower()
        local hasX, hasY = false, false
        local isLeft, isRight, isUp, isDown = false, false, false, false

        for part in string.gmatch(side, "[^%-]+") do
            if part == "left" then isLeft = true; hasX = true end
            if part == "right" then isRight = true; hasX = true end
            if part == "up" then isUp = true; hasY = true end
            if part == "down" then isDown = true; hasY = true end
        end

        if (isLeft and isRight) or (isUp and isDown) or not (isLeft or isRight or isUp or isDown) then
            return false, true, 0, 0
        end

        return hasX, hasY, isLeft and 1 or 0, isUp and 1 or 0
    end

    local autoSizeX, autoSizeY, anchorX, anchorY = parseSide(autoSizeSide)

    -- CustomSize: ручка изменения размера в углу окна
    local CORNERS = { ["bottom-right"] = true, ["bottom-left"] = true, ["top-right"] = true, ["top-left"] = true }
    local function parseCorner(c)
        c = tostring(c or ""):lower()
        if CORNERS[c] then return c end
        return "bottom-right"
    end
    local customSizeCfg = pick(config, "CustomSize", "customSize")
    local customSize = { enabled = false, corner = "bottom-right" }
    if type(customSizeCfg) == "boolean" then
        customSize.enabled = customSizeCfg
    elseif type(customSizeCfg) == "table" then
        customSize.enabled = pick(customSizeCfg, "enabled", "Enabled") == true
        customSize.corner = parseCorner(pick(customSizeCfg, "corner", "Corner"))
    end
    local function cornerFlags()
        return string.find(customSize.corner, "right") ~= nil, string.find(customSize.corner, "bottom") ~= nil
    end
    -- Режим фиксированного размера: авторазмер и его якорь отключаются, размер задаёт пользователь
    local function applyModeFlags()
        local hx, hy, ax, ay = parseSide(autoSizeSide)
        if customSize.enabled then
            hx, hy, ax, ay = false, false, 0, 0
        end
        autoSizeX, autoSizeY, anchorX, anchorY = hx, hy, ax, ay
    end
    applyModeFlags()

    local savePosCfg = pick(config, "SavePos", "savePos") or {}
    local savePosEnabled = pick(savePosCfg, "enabled", "Enabled") == true
    local savePosId = pick(savePosCfg, "id", "Id", "ID")

    -- Сохранённое состояние: если SavePos включён и есть запись с нашим id
    local savedState = nil
    if savePosEnabled and savePosId then
        local entry = readSaveFile()[savePosId]
        if type(entry) == "table" then savedState = entry end
    end

    -- Позиция сохраняется как есть (Position, уже с учётом якоря), поэтому
    -- при восстановлении якорь не прибавляем повторно
    local usedSavedPos = false
    if savedState and type(savedState.XScale) == "number" and type(savedState.YScale) == "number" then
        position = UDim2.new(savedState.XScale, savedState.XOffset or 0, savedState.YScale, savedState.YOffset or 0)
        usedSavedPos = true
    end

    local startCollapsed = pick(config, "Collapsed", "collapsed") == true
    if savedState and type(savedState.collapsed) == "boolean" then
        startCollapsed = savedState.collapsed
    end

    if customSize.enabled and savedState and type(savedState.w) == "number" and type(savedState.h) == "number" then
        size = UDim2.fromOffset(savedState.w, savedState.h)
    end

    local lineDefaults = { text = {}, toggle = {} }
    mergeLineDefaults(lineDefaults, pick(config, "Defaults", "defaults"))

    local headerHeight  = 32
    local bottomPadding = 3
    local linePadding   = 2
    local EDGE_MARGIN   = 12

    local TRACK_W, TRACK_H, KNOB_H = 34, 18, 14

    local tweenTime    = pick(config, "TweenTime", "tweenTime") or 0.22
    local tweenInfo    = TweenInfo.new(tweenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    local lineFadeInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local quickInfo    = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    for _, old in ipairs(CoreGui:GetChildren()) do
        if old.Name == guiName and old:IsA("ScreenGui") then
            if old:GetAttribute("Reload") == true then old:Destroy() end
        end
    end

    local connections = {}
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(connections, c)
        return c
    end

    local screen = Instance.new("ScreenGui")
    screen.Name = guiName
    screen.ResetOnSpawn = false
    screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screen.Enabled = isShown
    screen:SetAttribute("Reload", reload)
    screen.Parent = CoreGui

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.fromOffset(size.X.Offset, headerHeight)
    frame.Position = position
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = false
    frame.Parent = screen

    frame.AnchorPoint = Vector2.new(anchorX, anchorY)
    if usedSavedPos then
        frame.Position = position
    else
        frame.Position = UDim2.new(
            position.X.Scale, position.X.Offset + anchorX * size.X.Offset * scale,
            position.Y.Scale, position.Y.Offset + anchorY * headerHeight * scale
        )
    end

    local uiScale = Instance.new("UIScale")
    uiScale.Scale = scale
    uiScale.Parent = frame

    local shadow = Fx.newShadow(frame, shadowCfg, 0)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, 0, 1, 0)
    body.BackgroundColor3 = cBg()
    body.BackgroundTransparency = tBg()
    body.BorderSizePixel = 0
    body.Active = true
    body.ClipsDescendants = true
    body.ZIndex = 1
    body.Parent = frame

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius())
    corner.Parent = body

    local frameStroke = Instance.new("UIStroke")
    frameStroke.Name = "Border"
    frameStroke.Color = WHITE
    frameStroke.Thickness = pick(borderCfg, "thickness", "Thickness") or 1
    frameStroke.Transparency = tBorder()
    frameStroke.Parent = body
    local borderGrad = Fx.addBorderGradient(frameStroke, cBorder(), depth)

    local depthParts = Fx.addDepth(body, depth, 1, radius())

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, headerHeight)
    header.BackgroundColor3 = cTop()
    header.BackgroundTransparency = tTop()
    header.BorderSizePixel = 0
    header.Active = true
    header.ZIndex = 3
    header.ClipsDescendants = true
    header.Parent = body

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, radius())
    headerCorner.Parent = header

    local headerGrad = Instance.new("UIGradient")
    headerGrad.Rotation = 90
    headerGrad.Color = Fx.shade(depth, 0.22)
    headerGrad.Parent = header

    local sep = Instance.new("Frame")
    sep.Name = "Separator"
    sep.Size = UDim2.new(1, 0, 0, 1)
    sep.Position = UDim2.new(0, 0, 1, -1)
    sep.BackgroundColor3 = WHITE
    sep.BackgroundTransparency = 0.9
    sep.BorderSizePixel = 0
    sep.ZIndex = 4
    sep.Parent = header

    local accent = Instance.new("Frame")
    accent.Name = "Accent"
    accent.Position = UDim2.new(0, 8, 0.5, -7)
    accent.Size = UDim2.fromOffset(3, 14)
    accent.BackgroundColor3 = accentColor()
    accent.BorderSizePixel = 0
    accent.ZIndex = 4
    accent.Parent = header

    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(1, 0)
    accentCorner.Parent = accent

    local accentGrad = Instance.new("UIGradient")
    accentGrad.Rotation = 90
    accentGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 170, 170))
    accentGrad.Parent = accent

    local accentGlow = Instance.new("UIStroke")
    accentGlow.Color = accentColor()
    accentGlow.Thickness = 3
    accentGlow.Transparency = 0.72
    accentGlow.Parent = accent

    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.Position = UDim2.new(0, 18, 0, 0)
    titleLabel.Size = UDim2.new(1, -54, 1, 0)
    titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = title
    titleLabel.TextColor3 = pick(titleCfg, "color", "Color") or Color3.fromRGB(245, 247, 255)
    titleLabel.Font = pick(fontCfg, "title", "Title") or Enum.Font.GothamSemibold
    titleLabel.TextSize = textSize + 2
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.TextYAlignment = Enum.TextYAlignment.Center
    titleLabel.ZIndex = 4
    titleLabel.Parent = header

    local function toggleBaseColor() return pick(lineToggleCfg, "color", "Color") or Color3.fromRGB(40, 46, 66) end
    local function toggleTextColor() return pick(lineToggleCfg, "textColor", "TextColor") or Color3.fromRGB(215, 220, 235) end

    local toggle = Instance.new("TextButton")
    toggle.Name = "Toggle"
    toggle.AnchorPoint = Vector2.new(1, 0.5)
    toggle.Position = UDim2.new(1, -8, 0.5, 0)
    toggle.Size = UDim2.fromOffset(28, 20)
    toggle.BackgroundColor3 = toggleBaseColor()
    toggle.BackgroundTransparency = 0.1
    toggle.BorderSizePixel = 0
    toggle.AutoButtonColor = false
    toggle.Text = ""
    toggle.ZIndex = 5
    toggle.Parent = header

    local toggleCorner = Instance.new("UICorner")
    toggleCorner.CornerRadius = UDim.new(1, 0)
    toggleCorner.Parent = toggle

    local toggleGrad = Instance.new("UIGradient")
    toggleGrad.Rotation = 90
    toggleGrad.Color = Fx.shade(1, 0.3)
    toggleGrad.Parent = toggle

    local toggleStroke = Instance.new("UIStroke")
    toggleStroke.Color = WHITE
    toggleStroke.Transparency = 0.86
    toggleStroke.Thickness = 1
    toggleStroke.Parent = toggle

    local toggleScale = Instance.new("UIScale")
    toggleScale.Parent = toggle

    local arrow = Instance.new("ImageLabel")
    arrow.Name = "Arrow"
    arrow.Size = UDim2.new(1, 0, 1, 0)
    arrow.BackgroundTransparency = 1
    arrow.ZIndex = 6
    arrow.Parent = toggle

    local arrowText = Instance.new("TextLabel")
    arrowText.Name = "ArrowText"
    arrowText.Size = UDim2.new(1, 0, 1, 0)
    arrowText.BackgroundTransparency = 1
    arrowText.Text = "⌃"
    arrowText.TextColor3 = toggleTextColor()
    arrowText.Font = Enum.Font.GothamBold
    arrowText.TextSize = 15
    arrowText.ZIndex = 7
    arrowText.Parent = toggle

    local scrolling = Instance.new("ScrollingFrame")
    scrolling.Name = "Container"
    scrolling.Position = UDim2.new(0, 0, 0, headerHeight)
    scrolling.Size = UDim2.new(1, 0, 1, -headerHeight)
    scrolling.BackgroundTransparency = 1
    scrolling.BorderSizePixel = 0
    scrolling.ScrollBarThickness = 0
    scrolling.ScrollBarImageColor3 = pick(scrollbarCfg, "color", "Color") or accentColor()
    scrolling.ScrollBarImageTransparency = 0.3
    scrolling.CanvasSize = UDim2.new(0, 0, 0, 0)
    scrolling.ElasticBehavior = Enum.ElasticBehavior.Never
    scrolling.ZIndex = 2
    scrolling.Parent = body

    if Enum.AutomaticSize then
        if autoSizeX then
            scrolling.ScrollingDirection = Enum.ScrollingDirection.XY
            scrolling.AutomaticCanvasSize = Enum.AutomaticSize.XY
        else
            scrolling.ScrollingDirection = Enum.ScrollingDirection.Y
            scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
        end
    end

    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, linePadding)
    layout.Parent = scrolling

    local labels, lineData = {}, {}
    local creationCounter = 0
    local collapsed = startCollapsed
    local activeTween
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    local resizing, rsMouse, rsSize, rsPos, rsScale = false, nil, nil, nil, nil
    local lastExpandedH = size.Y.Offset
    local refreshGrip

    local function getScale() local s = uiScale.Scale return (s and s > 0) and s or 1 end
    local function getContentHeightLogical() return layout.AbsoluteContentSize.Y / getScale() end
    local function getContentWidthLogical() return layout.AbsoluteContentSize.X / getScale() end

    -- Максимальный размер окна. WindowEdge действует только по осям роста выбранной стороны:
    -- down -> высота, right -> ширина, down-right -> обе. Остальные оси берутся из Size.
    local function getEffectiveMaxSize()
        local maxX = size.X.Offset
        local maxY = size.Y.Offset

        if autoSizeWindowEdge then
            local sw, sh = screen.AbsoluteSize.X, screen.AbsoluteSize.Y
            local k = getScale()
            local p = frame.Position
            local posX = p.X.Scale * sw + p.X.Offset   -- при якоре 0 это левый край, при 1 правый
            local posY = p.Y.Scale * sh + p.Y.Offset   -- при якоре 0 это верхний край, при 1 нижний

            if autoSizeX then
                local room = anchorX == 0 and (sw - posX) or posX
                local edge = (room - EDGE_MARGIN) / k
                maxX = autoSizeWindowEdgeWithSize and math.min(size.X.Offset, edge) or edge
            end
            if autoSizeY then
                local room = anchorY == 0 and (sh - posY) or posY
                local edge = (room - EDGE_MARGIN) / k
                maxY = autoSizeWindowEdgeWithSize and math.min(size.Y.Offset, edge) or edge
            end
        end
        return math.max(maxX, 50), math.max(maxY, headerHeight)
    end

    local function isEdgeMode() return autoSizeWindowEdge end

    -- Ширина самой широкой строки: текст + отступы (в них уже учтено место под тогл).
    -- Страхует расчёт по layout, который мог не учесть тогл.
    local function measureLinesWidth()
        local w = 0
        for _, ui in pairs(labels) do
            local outline = ui.text:FindFirstChild("Outline")
            local op = outline and outline.Thickness or 0
            local pad = ui.padding.PaddingLeft.Offset + ui.padding.PaddingRight.Offset
            w = math.max(w, ui.text.TextBounds.X + op * 2 + pad)
        end
        return w
    end

    local function updateFrameSize(animate)
        if customSize.enabled then
            local targetWidth = size.X.Offset
            local targetHeight = collapsed and headerHeight or size.Y.Offset
            local contentH = getContentHeightLogical()
            scrolling.ScrollingDirection = Enum.ScrollingDirection.Y
            if Enum.AutomaticSize then
                scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
            end
            if collapsed then
                scrolling.ScrollBarThickness = 0
            else
                scrolling.ScrollBarThickness = (contentH > (targetHeight - headerHeight) + 1) and 4 or 0
            end
            if activeTween then activeTween:Cancel() activeTween = nil end
            local targetSize = UDim2.fromOffset(targetWidth, targetHeight)
            if animate and not resizing then
                activeTween = TweenService:Create(frame, tweenInfo, { Size = targetSize })
                activeTween:Play()
            else
                frame.Size = targetSize
            end
            return
        end
        local targetWidth = size.X.Offset
        local targetHeight = size.Y.Offset

        local contentW = getContentWidthLogical()
        if autoSizeX then contentW = math.max(contentW, measureLinesWidth()) end
        local contentH = getContentHeightLogical()
        local maxX, maxY = getEffectiveMaxSize()

        local titleWidth = TextService:GetTextSize(titleLabel.Text, titleLabel.TextSize, titleLabel.Font, Vector2.new(10000, 10000)).X
        local minW = titleWidth + 62

        if collapsed then
            targetHeight = headerHeight
            if autoSizeX then
                targetWidth = math.max(minW, frame.Size.X.Offset)
            else
                targetWidth = math.max(minW, size.X.Offset)
            end
        else
            if autoSizeEnabled then
                -- с WindowEdge окно тянется до края экрана по оси роста, без WindowEdge растёт по содержимому
                if autoSizeX and not autoSizeWindowEdge then
                    targetWidth = math.max(minW, math.min(contentW + 20, maxX))
                else
                    targetWidth = math.max(minW, maxX)
                end

                if autoSizeY and not autoSizeWindowEdge then
                    targetHeight = math.clamp(headerHeight + contentH + bottomPadding, headerHeight, maxY)
                else
                    targetHeight = maxY
                end
            else
                targetWidth = math.max(minW, maxX)
                targetHeight = maxY
            end
        end

        if not collapsed then
            local availableW = targetWidth
            local availableH = targetHeight - headerHeight
            local needHoriz = (contentW > availableW + 1)

            if needHoriz and autoSizeY then
                availableH = availableH - 4
            end

            local needVert = (contentH > availableH + 1)

            if autoSizeX and autoSizeY then
                scrolling.ScrollBarThickness = (needVert or needHoriz) and 4 or 0
            elseif autoSizeX then
                scrolling.ScrollBarThickness = needHoriz and 4 or 0
            else
                scrolling.ScrollBarThickness = needVert and 4 or 0
            end
        else
            scrolling.ScrollBarThickness = 0
        end

        if not collapsed then lastExpandedH = targetHeight end
        if activeTween then activeTween:Cancel() activeTween = nil end
        local targetSize = UDim2.fromOffset(targetWidth, targetHeight)

        if animate and not (isEdgeMode() and dragging) then
            activeTween = TweenService:Create(frame, tweenInfo, { Size = targetSize })
            activeTween:Play()
        else
            frame.Size = targetSize
        end
    end

    connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function()
        if not collapsed then updateFrameSize(true) end
    end)

    connect(screen:GetPropertyChangedSignal("AbsoluteSize"), function()
        if isEdgeMode() and not collapsed then updateFrameSize(false) end
    end)

    local function setContentTransparency(transparency, instant)
        for _, ui in pairs(labels) do
            tween(ui.text, tweenInfo, { TextTransparency = transparency }, instant)
            local stroke = ui.text:FindFirstChild("Outline")
            if stroke then tween(stroke, tweenInfo, { Transparency = transparency }, instant) end
        end
    end

    local function applyOutline(label, data)
        local stroke = label:FindFirstChild("Outline")
        if data.outlineSize then
            if not stroke then
                stroke = Instance.new("UIStroke")
                stroke.Name = "Outline"
                stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
                stroke.Parent = label
            end
            stroke.Color = data.outlineColor or Color3.fromRGB(255, 255, 255)
            stroke.Thickness = data.outlineSize
            stroke.Transparency = collapsed and 1 or 0
        elseif stroke then
            stroke:Destroy()
        end
    end

    local function updateOrder()
        local explicit, withoutOrder = {}, {}
        for _, data in pairs(lineData) do
            if data.order ~= nil then table.insert(explicit, data) else table.insert(withoutOrder, data) end
        end
        table.sort(explicit, function(a, b) if a.order == b.order then return a.created < b.created end return a.order < b.order end)
        table.sort(withoutOrder, function(a, b) return a.created < b.created end)

        local used = {}
        for _, data in ipairs(explicit) do
            local order = math.max(1, math.floor(data.order))
            while used[order] do order = order + 1 end
            used[order] = true
            labels[data.id].frame.LayoutOrder = order
        end
        local current = 1
        for _, data in ipairs(withoutOrder) do
            while used[current] do current = current + 1 end
            used[current] = true
            labels[data.id].frame.LayoutOrder = current
            current = current + 1
        end
    end

    local renderLine
    renderLine = function(id, instant)
        local ui = labels[id]
        local saved = lineData[id]
        if not ui or not saved then return end

        ui.text.Text = saved.text.text or ""
        tween(ui.text, quickInfo, { TextColor3 = saved.text.color or lineTextColor() }, instant)

        if saved.text.font then
            ui.text.Font = saved.text.font
        else
            ui.text.Font = pick(fontCfg, "text", "Text") or Enum.Font.GothamMedium
        end

        applyOutline(ui.text, saved.text)

        if saved.toggle then
            local t = saved.toggle
            local active = t.value == true
            local left = (t.side == "left")

            ui.padding.PaddingLeft   = UDim.new(0, left and (8 + TRACK_W + 8) or 8)
            ui.padding.PaddingRight  = UDim.new(0, left and 8 or (8 + TRACK_W + 8))
            ui.padding.PaddingTop    = UDim.new(0, 5)
            ui.padding.PaddingBottom = UDim.new(0, 5)

            ui.track.Visible = true
            ui.glow.Visible = true
            local trackPos = left and UDim2.new(0, -(TRACK_W + 8), 0.5, -TRACK_H / 2)
                or UDim2.new(1, 8, 0.5, -TRACK_H / 2)
            ui.track.Position = trackPos
            ui.glow.Position = UDim2.new(trackPos.X.Scale, trackPos.X.Offset + TRACK_W / 2, trackPos.Y.Scale, trackPos.Y.Offset + TRACK_H / 2)

            ui.text.Position = UDim2.new(0, 0, 0, 0)
            ui.text.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)

            local onColor  = t.enabledColor or t.color or accentColor()
            local offColor = t.disabledColor or Color3.fromRGB(40, 45, 62)
            local strokeColor = t.outlineColor or (active and Fx.lighten(onColor, 0.35) or Color3.fromRGB(88, 95, 120))

            tween(ui.track, quickInfo, { BackgroundColor3 = active and onColor or offColor }, instant)
            tween(ui.trackStroke, quickInfo, { Color = strokeColor, Transparency = active and 0.3 or 0.15 }, instant)
            tween(ui.shine, quickInfo, { BackgroundTransparency = active and 0.55 or 0.8 }, instant)
            ui.glow.ImageColor3 = onColor
            tween(ui.glow, quickInfo, { ImageTransparency = active and 0.6 or 1 }, instant)

            local targetPos = active and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)

            if instant or ui.lastActive == nil then
                ui.knob.Position = targetPos
                ui.knob.Size = UDim2.fromOffset(14, 14)
                ui.lastActive = active
            elseif ui.lastActive ~= active then
                ui.lastActive = active

                TweenService:Create(ui.knob, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = targetPos}):Play()

                local squish = TweenService:Create(ui.knob, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(18, 12)})
                squish:Play()
                squish.Completed:Connect(function()
                    TweenService:Create(ui.knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(14, 14)}):Play()
                end)
            end

            local img = nil
            if active then img = t.imageOn else img = t.imageOff end
            if img then
                ui.knob.BackgroundTransparency = 1
                ui.knob.Image = img
                ui.knob.ImageColor3 = WHITE
            else
                ui.knob.BackgroundTransparency = 0
                ui.knob.Image = ""
                ui.knob.BackgroundColor3 = WHITE
            end
        else
            ui.padding.PaddingLeft   = UDim.new(0, 8)
            ui.padding.PaddingRight  = UDim.new(0, 8)
            ui.padding.PaddingTop    = UDim.new(0, 3)
            ui.padding.PaddingBottom = UDim.new(0, 3)
            ui.track.Visible = false
            ui.glow.Visible = false
            ui.text.Position = UDim2.new(0, 0, 0, 0)
            ui.text.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
        end
    end

    -- Сливает поля тоггла в строку; imageOn / imageOff нормализуются (мусор -> кнопка по умолчанию)
    local function mergeToggle(saved, src)
        if saved.toggle == nil then saved.toggle = { value = false, side = "right" } end
        for k, v in pairs(src) do
            if k == "imageOn" or k == "imageOff" then
                saved.toggle[k] = normalizeAsset(v)
            else
                saved.toggle[k] = v
            end
        end
    end

    local function setLine(data)
        if not data or not data.id then return end
        local id = data.id
        local ui = labels[id]
        local isNew = ui == nil

        if isNew then
            creationCounter = creationCounter + 1

            local lineFrame = Instance.new("Frame")
            lineFrame.Name = id
            lineFrame.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
            lineFrame.AutomaticSize = autoSizeX and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
            lineFrame.BackgroundColor3 = WHITE
            lineFrame.BackgroundTransparency = 1
            lineFrame.BorderSizePixel = 0
            lineFrame.Parent = scrolling

            local lineCorner = Instance.new("UICorner")
            lineCorner.CornerRadius = UDim.new(0, 6)
            lineCorner.Parent = lineFrame

            local padding = Instance.new("UIPadding")
            padding.PaddingLeft   = UDim.new(0, 8)
            padding.PaddingRight  = UDim.new(0, 8)
            padding.PaddingTop    = UDim.new(0, 3)
            padding.PaddingBottom = UDim.new(0, 3)
            padding.Parent = lineFrame

            local glow = Instance.new("ImageLabel")
            glow.Name = "ToggleGlow"
            glow.AnchorPoint = Vector2.new(0.5, 0.5)
            glow.Size = UDim2.fromOffset(TRACK_W + 22, TRACK_H + 22)
            glow.BackgroundTransparency = 1
            glow.Image = "rbxassetid://6014261993"
            glow.ScaleType = Enum.ScaleType.Slice
            glow.SliceCenter = Rect.new(49, 49, 450, 450)
            glow.ImageTransparency = 1
            glow.Visible = false
            glow.ZIndex = 0
            glow.Parent = lineFrame

            local label = Instance.new("TextLabel")
            label.Name = "Text"
            label.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
            label.AutomaticSize = autoSizeX and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
            label.TextWrapped = not autoSizeX
            label.BackgroundTransparency = 1
            label.Font = pick(fontCfg, "text", "Text") or Enum.Font.GothamMedium
            label.TextSize = textSize
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.TextYAlignment = Enum.TextYAlignment.Center
            label.TextTransparency = 1
            label.ZIndex = 1
            label.Parent = lineFrame

            local track = Instance.new("Frame")
            track.Name = "ToggleTrack"
            track.Size = UDim2.fromOffset(TRACK_W, TRACK_H)
            track.BackgroundColor3 = Color3.fromRGB(40, 45, 62)
            track.BorderSizePixel = 0
            track.Visible = false
            track.ZIndex = 2
            track.Parent = lineFrame

            local trackCorner = Instance.new("UICorner")
            trackCorner.CornerRadius = UDim.new(1, 0)
            trackCorner.Parent = track

            local trackGrad = Instance.new("UIGradient")
            trackGrad.Rotation = 90
            trackGrad.Color = Fx.shade(1, 0.38)
            trackGrad.Parent = track

            local trackStroke = Instance.new("UIStroke")
            trackStroke.Thickness = 1
            trackStroke.Color = Color3.fromRGB(88, 95, 120)
            trackStroke.Parent = track

            local shine = Instance.new("Frame")
            shine.Name = "Shine"
            shine.Size = UDim2.new(1, -12, 0, 1)
            shine.Position = UDim2.new(0, 6, 0, 2)
            shine.BackgroundColor3 = WHITE
            shine.BackgroundTransparency = 0.8
            shine.BorderSizePixel = 0
            shine.Active = false
            shine.Parent = track
            local shineGrad = Instance.new("UIGradient")
            shineGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(1, 1),
            })
            shineGrad.Parent = shine

            local knob = Instance.new("ImageButton")
            knob.Name = "ToggleKnob"
            knob.AnchorPoint = Vector2.new(0, 0.5)
            knob.Size = UDim2.fromOffset(14, 14)
            knob.Position = UDim2.new(0, 2, 0.5, 0)
            knob.BackgroundColor3 = WHITE
            knob.BorderSizePixel = 0
            knob.AutoButtonColor = false
            knob.Parent = track

            local knobCorner = Instance.new("UICorner")
            knobCorner.CornerRadius = UDim.new(1, 0)
            knobCorner.Parent = knob

            local function onToggleClick()
                local s = lineData[id]
                if s and s.toggle then
                    s.toggle.value = not (s.toggle.value or false)
                    renderLine(id)
                    if s.toggle.callback then
                        s.toggle.callback(s.toggle.value)
                    end
                end
            end

            track.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    onToggleClick()
                end
            end)

            knob.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    onToggleClick()
                end
            end)

            lineFrame.MouseEnter:Connect(function()
                local s = lineData[id]
                if s and s.toggle then
                    lineFrame.BackgroundColor3 = accentColor()
                    TweenService:Create(lineFrame, TweenInfo.new(0.12), { BackgroundTransparency = 0.9 }):Play()
                end
            end)
            lineFrame.MouseLeave:Connect(function()
                TweenService:Create(lineFrame, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
            end)

            labels[id] = {
                frame = lineFrame, text = label, track = track, knob = knob,
                glow = glow, trackStroke = trackStroke, shine = shine,
                padding = padding, lastActive = nil,
            }
            lineData[id] = {
                id = id,
                text = { text = "", color = lineTextColor() },
                toggle = nil,
                order = nil, created = creationCounter,
            }
            -- Defaults для новой строки (поля из data применятся ниже поверх них)
            local fresh = lineData[id]
            for k, v in pairs(lineDefaults.text) do fresh.text[k] = v end
            if data.toggle ~= nil then mergeToggle(fresh, lineDefaults.toggle) end
        end

        local saved = lineData[id]

        if type(saved.text) ~= "table" then
            saved.text = {
                text = tostring(saved.text or ""),
                color = saved.color or lineTextColor(),
            }
        end

        if data.text ~= nil then
            if type(data.text) == "string" then
                saved.text.text = data.text
            elseif type(data.text) == "table" then
                for k, v in pairs(data.text) do saved.text[k] = v end
            end
        end

        if data.color ~= nil then saved.text.color = data.color end
        if data.outlineColor ~= nil then saved.text.outlineColor = data.outlineColor end
        if data.outlineSize ~= nil then saved.text.outlineSize = data.outlineSize == false and nil or data.outlineSize end
        if data.order ~= nil then saved.order = data.order == false and nil or data.order end
        if type(data.text) == "table" and data.text.font ~= nil then saved.text.font = data.text.font end

        if data.toggle ~= nil then mergeToggle(saved, data.toggle) end

        renderLine(id, isNew)

        if isNew and not collapsed then
            local ui2 = labels[id]
            local stroke = ui2 and ui2.text:FindFirstChild("Outline")
            if stroke then stroke.Transparency = 1 end
            TweenService:Create(ui2.text, lineFadeInfo, { TextTransparency = 0 }):Play()
            if stroke then TweenService:Create(stroke, lineFadeInfo, { Transparency = 0 }):Play() end
        end

        task.defer(function() if not collapsed then updateFrameSize(true) end end)
    end

    local function applyGlobalPatch(patch)
        if type(patch) ~= "table" then return end
        for id, saved in pairs(lineData) do
            if type(saved.text) ~= "table" then
                saved.text = {
                    text = tostring(saved.text or ""),
                    color = saved.color or lineTextColor(),
                }
            end

            if patch.text ~= nil then
                if type(patch.text) == "string" then
                    saved.text.text = patch.text
                elseif type(patch.text) == "table" then
                    for k, v in pairs(patch.text) do saved.text[k] = v end
                end
            end
            if patch.color ~= nil then saved.text.color = patch.color end
            if patch.outlineColor ~= nil then saved.text.outlineColor = patch.outlineColor end
            if patch.outlineSize ~= nil then saved.text.outlineSize = patch.outlineSize == false and nil or patch.outlineSize end
            if patch.order ~= nil then saved.order = patch.order == false and nil or patch.order end
            if type(patch.text) == "table" and patch.text.font ~= nil then saved.text.font = patch.text.font end

            if patch.toggle ~= nil then mergeToggle(saved, patch.toggle) end
            renderLine(id)
        end
    end

    local function setText(lines)
        if not lines then return end

        if lines.id then
            setLine(lines)
        elseif #lines > 0 and type(lines[1]) == "table" then
            for _, data in ipairs(lines) do
                if type(data) == "table" then
                    if data.id then setLine(data) else applyGlobalPatch(data) end
                end
            end
        else
            applyGlobalPatch(lines)
        end

        updateOrder()
        updateFrameSize(true)
        if not collapsed then setContentTransparency(0, false) end
    end

    local function setCollapsed(state, animate)
        collapsed = state == true

        local imgOpened = pick(toggleImageCfg, "opened", "Opened")
        local imgCollapsed = pick(toggleImageCfg, "collapsed", "Collapsed")

        if collapsed then
            if imgCollapsed then
                arrow.Image = imgCollapsed
                arrowText.Visible = false
            else
                arrow.Image = ""
                arrowText.Text = "⌄"
                arrowText.Visible = true
            end
        else
            if imgOpened then
                arrow.Image = imgOpened
                arrowText.Visible = false
            else
                arrow.Image = ""
                arrowText.Text = "⌃"
                arrowText.Visible = true
            end
        end

        if collapsed then setContentTransparency(1, not animate) end
        updateFrameSize(animate)
        if refreshGrip then refreshGrip(animate) end
        if not collapsed then setContentTransparency(0, not animate) end
    end

    local function playIntro()
        body.BackgroundTransparency = 1
        header.BackgroundTransparency = 1
        frameStroke.Transparency = 1
        shadow.ImageTransparency = 1
        depthParts.sheen.BackgroundTransparency = 1
        depthParts.gloss.BackgroundTransparency = 1
        uiScale.Scale = scale * 0.92

        local fade = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        tween(uiScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scale })
        tween(body, fade, { BackgroundTransparency = tBg() })
        tween(header, fade, { BackgroundTransparency = tTop() })
        tween(frameStroke, fade, { Transparency = tBorder() })
        tween(shadow, fade, { ImageTransparency = tShadow() })
        tween(depthParts.sheen, fade, { BackgroundTransparency = 0 })
        tween(depthParts.gloss, fade, { BackgroundTransparency = 0 })
    end

    local function playOutro(done)
        local ti = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tween(uiScale, ti, { Scale = scale * 0.94 })
        tween(body, ti, { BackgroundTransparency = 1 })
        tween(header, ti, { BackgroundTransparency = 1 })
        tween(frameStroke, ti, { Transparency = 1 })
        tween(shadow, ti, { ImageTransparency = 1 })
        tween(depthParts.sheen, ti, { BackgroundTransparency = 1 })
        tween(depthParts.gloss, ti, { BackgroundTransparency = 1 })
        setContentTransparency(1, false)
        task.delay(0.24, done)
    end

    for _, data in ipairs(pick(config, "Lines", "lines") or {}) do setLine(data) end
    updateOrder()

    local initImgOpened = pick(toggleImageCfg, "opened", "Opened")
    local initImgCollapsed = pick(toggleImageCfg, "collapsed", "Collapsed")
    if collapsed then
        if initImgCollapsed then arrow.Image = initImgCollapsed arrowText.Visible = false
        else arrowText.Text = "⌄" end
    else
        if initImgOpened then arrow.Image = initImgOpened arrowText.Visible = false
        else arrowText.Text = "⌃" end
    end

    if collapsed then setContentTransparency(1, true) end
    updateFrameSize(false)
    task.defer(function() if not collapsed then updateFrameSize(false) end end)

    if isShown then
        playIntro()
    end

    -- Записывает позицию (Position) и состояние свёрнутости окна
    local savePosition
    -- Сохраняем состояние при каждом сворачивании / разворачивании
    local oldSetCollapsed = setCollapsed
    setCollapsed = function(state, animate)
        oldSetCollapsed(state, animate)
        savePosition()
    end

    -- Перевод якоря окна с сохранением видимого верхнего левого угла
    local function setAnchorKeepTL(ax, ay)
        local p = frame.Position
        local old = frame.AnchorPoint
        local k = getScale()
        local w, h = frame.Size.X.Offset * k, frame.Size.Y.Offset * k
        local tlX = p.X.Offset - old.X * w
        local tlY = p.Y.Offset - old.Y * h
        frame.AnchorPoint = Vector2.new(ax, ay)
        frame.Position = UDim2.new(p.X.Scale, tlX + ax * w, p.Y.Scale, tlY + ay * h)
    end

    local function isPointer(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
    end

    local function isMove(input)
        return input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
    end

    -- Тень (9-slice). У маленького окна (свёрнутого) углы картинки не помещаются, и тень "раздувается".
    -- Поэтому для маленького окна тень уменьшается целиком: отступ и углы в одной пропорции,
    -- форма и яркость свечения у края окна остаются такими же, как у развёрнутого окна.
    local function refreshShadow()
        local pad = math.max(tonumber(pick(shadowCfg, "size", "Size")) or 30, 1)
        local s0 = math.clamp(pad / 24, 0.7, 1.5)
        local minDim = math.min(frame.Size.X.Offset, frame.Size.Y.Offset)
        -- 111 = сумма ширин углов картинки тени при SliceScale = 1 (49 + 62 px)
        local need = 111 * s0 - 2 * pad
        local m = 1
        if need > 0 and minDim < need then m = math.max(minDim / need, 0.05) end
        local padEff = pad * m
        shadow.Size = UDim2.new(1, padEff * 2, 1, padEff * 2)
        shadow.SliceScale = s0 * m
    end
    refreshShadow()
    connect(frame:GetPropertyChangedSignal("Size"), refreshShadow)

    -- Окно, растущее влево или вверх, не уходит за край экрана: при росте оно сдвигается
    -- обратно на экран (сдвигается Position, размер не меняется)
    local function keepOnScreen()
        if dragging or resizing or customSize.enabled then return end
        if anchorX ~= 1 and anchorY ~= 1 then return end
        local sw, sh = screen.AbsoluteSize.X, screen.AbsoluteSize.Y
        if sw <= 0 or sh <= 0 then return end
        local k = getScale()
        local w = frame.Size.X.Offset * k
        local h = frame.Size.Y.Offset * k
        local p = frame.Position
        local left = p.X.Scale * sw + p.X.Offset - anchorX * w
        local top = p.Y.Scale * sh + p.Y.Offset - anchorY * h
        local dx, dy = 0, 0
        if left < 0 then
            dx = -left
        elseif left + w > sw then
            dx = sw - (left + w)
        end
        if top < 0 then
            dy = -top
        elseif top + h > sh then
            dy = sh - (top + h)
        end
        if dx ~= 0 or dy ~= 0 then
            frame.Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy)
        end
    end
    connect(frame:GetPropertyChangedSignal("Size"), keepOnScreen)
    connect(screen:GetPropertyChangedSignal("AbsoluteSize"), keepOnScreen)
    task.defer(keepOnScreen)

    -- Ручка CustomSize: цельная линия, согнутая на 90°, висит снаружи окна ("⌟" в углу).
    -- Выглядит как кусочек окна: цвет фона, градиент и обводка берутся по той же формуле, что у окна,
    -- в точке, где находится каждый кусок линии.
    -- Линия едет вдоль контура окна как змейка: на прямых участках вытягивается, на углах гнётся.
    -- Контур это скруглённый прямоугольник вокруг окна из 8 секций (4 стороны и 4 угла).
    -- У каждой секции свои постоянные куски: прямая сторона это Frame, угол это четверть кольца
    -- (круг с UIStroke, обрезанный квадратом), а при частичном заходе линии в угол это короткие отрезки.
    -- Куски не переиспользуются между секциями и не скрываются между кадрами, поэтому нет мерцания.
    -- Всё собрано в do-блок, чтобы не расходовать лимит локальных переменных функции.
    local gripState = { dirty = true, conn = nil, interactive = {}, apply = nil }
    do
        local GRIP_THICK, GRIP_GAP, GRIP_BEND, GRIP_ARM = 6, 8, 10, 32  -- толщина, зазор до окна, радиус изгиба, длина плеча
        local GRIP_HOVER_EXTRA, GRIP_HIT, GRIP_EXT = 3, 10, 1            -- утолщение при наведении, запас зоны нажатия, нахлёст стыков
        local GRIP_SPEED = 380                                           -- px/с при переезде между углами

        local grip = Instance.new("Frame")
        grip.Name = "ResizeGrip"
        grip.BackgroundTransparency = 1
        grip.BorderSizePixel = 0
        grip.Size = UDim2.new(1, 0, 1, 0)
        grip.ZIndex = 5
        grip.Visible = false
        grip.Parent = frame

        -- Кусок линии; gradient = true добавляет UIGradient (цвет считается по высоте куска)
        local function newPiece(z, gradient)
            local f = Instance.new("Frame")
            f.AnchorPoint = Vector2.new(0.5, 0.5)
            f.BackgroundTransparency = 1
            f.BorderSizePixel = 0
            f.Visible = false
            f.ZIndex = z
            f.Parent = grip
            local g = nil
            if gradient then
                g = Instance.new("UIGradient")
                g.Rotation = 90
                g.Parent = f
            end
            return f, g
        end

        local function setVis(f, v)
            if f.Visible ~= v then f.Visible = v end
        end

        local function setGrad(g, c0, c1)
            g.Color = ColorSequence.new(c0, c1)
        end

        -- Слой линии: для каждой из 8 секций контура свой набор кусков
        local function makeLayer(z, interactive)
            local L = { secs = {}, caps = {}, capGrads = {}, interactive = {} }
            for i = 1, 8 do
                if i % 2 == 1 then
                    local rect, grad = newPiece(z, true)
                    local piece = { kind = "line", rect = rect, grad = grad }
                    if interactive then
                        local hit = newPiece(z + 1)
                        hit.Active = true
                        piece.hit = hit
                        table.insert(L.interactive, hit)
                    end
                    L.secs[i] = piece
                else
                    local box = newPiece(z)
                    box.AnchorPoint = Vector2.new(0, 0)
                    box.ClipsDescendants = true
                    if interactive then
                        box.Active = true
                        table.insert(L.interactive, box)
                    end
                    local circle = Instance.new("Frame")
                    circle.AnchorPoint = Vector2.new(0.5, 0.5)
                    circle.BackgroundTransparency = 1
                    circle.BorderSizePixel = 0
                    circle.ZIndex = z
                    circle.Parent = box
                    local cr = Instance.new("UICorner")
                    cr.CornerRadius = UDim.new(1, 0)
                    cr.Parent = circle
                    local stroke = Instance.new("UIStroke")
                    stroke.Parent = circle
                    local sgrad = Instance.new("UIGradient")
                    sgrad.Rotation = 90
                    sgrad.Parent = stroke
                    local segs, segGrads = {}, {}
                    for k = 1, 14 do
                        segs[k], segGrads[k] = newPiece(z, true)
                    end
                    L.secs[i] = {
                        kind = "arc", box = box, circle = circle, stroke = stroke, sgrad = sgrad,
                        segs = segs, segGrads = segGrads, segCount = 0,
                    }
                end
            end
            for i = 1, 2 do
                local c, cg = newPiece(z, true)
                local cc = Instance.new("UICorner")
                cc.CornerRadius = UDim.new(1, 0)
                cc.Parent = c
                L.caps[i] = c
                L.capGrads[i] = cg
            end
            return L
        end

        local gripEdge = makeLayer(4, false)   -- обводка (чуть толще основной линии)
        local gripMain = makeLayer(6, true)    -- заливка

        local function hideLayer(L)
            for _, piece in ipairs(L.secs) do
                if piece.kind == "line" then
                    setVis(piece.rect, false)
                    if piece.hit then setVis(piece.hit, false) end
                else
                    setVis(piece.box, false)
                    for k = 1, piece.segCount do setVis(piece.segs[k], false) end
                    piece.segCount = 0
                end
            end
            for _, c in ipairs(L.caps) do setVis(c, false) end
        end

        -- Цвет заливки окна на высоте y (px от верха окна): фон, вертикальный градиент и блик, как у тела окна
        local function fillAt(y)
            local H = math.max(frame.Size.Y.Offset, 1)
            local f = math.clamp(y / H, 0, 1)
            local v = math.clamp(1 - 0.30 * depth, 0, 1)
            local m = 1 + (v - 1) * f
            local c = cBg()
            local base = Color3.new(c.R * m, c.G * m, c.B * m)
            local sheen = math.clamp(0.12 * depth, 0, 1) * math.max(1 - f / 0.5, 0)
            return base:Lerp(WHITE, sheen)
        end

        -- Цвет обводки окна на высоте y: градиент рамки от светлого сверху к тёмному снизу
        local function edgeAt(y)
            local H = math.max(frame.Size.Y.Offset, 1)
            local f = math.clamp(y / H, 0, 1)
            local c = cBorder()
            return c:Lerp(WHITE, 0.4):Lerp(c:Lerp(BLACK, 0.15), f)
        end

        -- Контур вокруг окна по часовой стрелке (в px относительно окна).
        -- Секции: 1 нижняя сторона (влево), 2 угол BL, 3 левая (вверх), 4 угол TL,
        -- 5 верхняя (вправо), 6 угол TR, 7 правая (вниз), 8 угол BR.
        local function buildPath()
            local W, H = frame.Size.X.Offset, frame.Size.Y.Offset
            local d = GRIP_GAP + GRIP_THICK / 2
            local R = math.max(math.min(GRIP_BEND, (W + 2 * d) / 2, (H + 2 * d) / 2), 1)
            local left, right, top, bottom = -d, W + d, -d, H + d
            local secs, s = {}, 0
            local function line(x0, y0, x1, y1)
                local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
                table.insert(secs, { kind = "line", x0 = x0, y0 = y0, x1 = x1, y1 = y1, s0 = s, len = len, horizontal = (y0 == y1) })
                s = s + len
            end
            local function arc(cx, cy, a0, a1)
                local len = R * math.abs(a1 - a0)
                table.insert(secs, { kind = "arc", cx = cx, cy = cy, R = R, a0 = a0, a1 = a1, s0 = s, len = len })
                s = s + len
            end
            local pi = math.pi
            line(right - R, bottom, left + R, bottom)
            arc(left + R, bottom - R, pi / 2, pi)
            line(left, bottom - R, left, top + R)
            arc(left + R, top + R, pi, 3 * pi / 2)
            line(left + R, top, right - R, top)
            arc(right - R, top + R, 3 * pi / 2, 2 * pi)
            line(right, top + R, right, bottom - R)
            arc(right - R, bottom - R, 0, pi / 2)
            local cornerS = {
                ["bottom-left"] = secs[2].s0 + secs[2].len / 2,
                ["top-left"] = secs[4].s0 + secs[4].len / 2,
                ["top-right"] = secs[6].s0 + secs[6].len / 2,
                ["bottom-right"] = secs[8].s0 + secs[8].len / 2,
            }
            return { secs = secs, P = s, cornerS = cornerS }
        end

        local function secPoint(sec, t)
            if sec.kind == "line" then
                local u = sec.len > 0 and t / sec.len or 0
                return Vector2.new(sec.x0 + (sec.x1 - sec.x0) * u, sec.y0 + (sec.y1 - sec.y0) * u)
            end
            local th = sec.a0 + (sec.a1 - sec.a0) * (t / sec.len)
            return Vector2.new(sec.cx + sec.R * math.cos(th), sec.cy + sec.R * math.sin(th))
        end

        local function pointAt(path, s)
            s = s % path.P
            for _, sec in ipairs(path.secs) do
                if s >= sec.s0 and s <= sec.s0 + sec.len then
                    return secPoint(sec, s - sec.s0)
                end
            end
            return Vector2.new(0, 0)
        end

        local SHIFTS = { -1, 0, 1 }

        -- Рисует участок контура [a, b] (по длине пути) толщиной T; sample(y) даёт цвет на высоте y
        local function drawLayer(L, path, a, b, T, sample)
            local P = path.P
            for i, sec in ipairs(path.secs) do
                local piece = L.secs[i]
                local t0, t1
                if sec.len > 1e-4 then
                    for _, mult in ipairs(SHIFTS) do
                        local base = sec.s0 + mult * P
                        local lo, hi = math.max(a, base), math.min(b, base + sec.len)
                        if hi - lo > 1e-4 then
                            t0, t1 = lo - base, hi - base
                            break
                        end
                    end
                end

                if piece.kind == "line" then
                    if t0 then
                        local p0, p1 = secPoint(sec, t0), secPoint(sec, t1)
                        local mid = (p0 + p1) * 0.5
                        local w, h
                        if sec.horizontal then
                            w, h = math.abs(p1.X - p0.X) + 2 * GRIP_EXT, T
                        else
                            w, h = T, math.abs(p1.Y - p0.Y) + 2 * GRIP_EXT
                        end
                        local f = piece.rect
                        f.Position = UDim2.fromOffset(mid.X, mid.Y)
                        f.Size = UDim2.fromOffset(w, h)
                        f.BackgroundColor3 = WHITE
                        f.BackgroundTransparency = 0
                        setGrad(piece.grad, sample(mid.Y - h / 2), sample(mid.Y + h / 2))
                        setVis(f, true)
                        if piece.hit then
                            piece.hit.Position = f.Position
                            piece.hit.Size = UDim2.fromOffset(w + GRIP_HIT, h + GRIP_HIT)
                            setVis(piece.hit, true)
                        end
                    else
                        setVis(piece.rect, false)
                        if piece.hit then setVis(piece.hit, false) end
                    end
                else
                    local full = t0 ~= nil and t0 <= 1e-3 and t1 >= sec.len - 1e-3
                    if full then
                        -- изгиб целиком: настоящая четверть кольца
                        local am = (sec.a0 + sec.a1) * 0.5
                        local qx = math.cos(am) > 0 and 1 or -1
                        local qy = math.sin(am) > 0 and 1 or -1
                        local Ro = sec.R + T / 2
                        piece.box.Position = UDim2.fromOffset(qx > 0 and sec.cx - GRIP_EXT or sec.cx - Ro, qy > 0 and sec.cy - GRIP_EXT or sec.cy - Ro)
                        piece.box.Size = UDim2.fromOffset(Ro + GRIP_EXT, Ro + GRIP_EXT)
                        piece.circle.Position = UDim2.fromOffset(qx > 0 and GRIP_EXT or Ro, qy > 0 and GRIP_EXT or Ro)
                        local inner = math.max(sec.R - T / 2, 0.5)
                        piece.circle.Size = UDim2.fromOffset(inner * 2, inner * 2)
                        piece.stroke.Thickness = T
                        piece.stroke.Color = WHITE
                        piece.stroke.Transparency = 0
                        setGrad(piece.sgrad, sample(sec.cy - inner), sample(sec.cy + inner))
                        setVis(piece.box, true)
                        for k = 1, piece.segCount do setVis(piece.segs[k], false) end
                        piece.segCount = 0
                    elseif t0 then
                        -- конец линии внутри изгиба (во время переезда): частичная дуга из коротких отрезков
                        setVis(piece.box, false)
                        local th0 = sec.a0 + (sec.a1 - sec.a0) * (t0 / sec.len)
                        local th1 = sec.a0 + (sec.a1 - sec.a0) * (t1 / sec.len)
                        local steps = math.min(#piece.segs, math.max(2, math.ceil(math.abs(th1 - th0) / math.rad(7))))
                        local prev = Vector2.new(sec.cx + sec.R * math.cos(th0), sec.cy + sec.R * math.sin(th0))
                        for k = 1, steps do
                            local th = th0 + (th1 - th0) * k / steps
                            local cur = Vector2.new(sec.cx + sec.R * math.cos(th), sec.cy + sec.R * math.sin(th))
                            local dv = cur - prev
                            local mid = (prev + cur) * 0.5
                            local f = piece.segs[k]
                            f.Position = UDim2.fromOffset(mid.X, mid.Y)
                            f.Size = UDim2.fromOffset(dv.Magnitude + 2 * GRIP_EXT, T)
                            f.Rotation = math.deg(math.atan2(dv.Y, dv.X))
                            f.BackgroundColor3 = WHITE
                            f.BackgroundTransparency = 0
                            local c = sample(mid.Y)
                            setGrad(piece.segGrads[k], c, c)
                            setVis(f, true)
                            prev = cur
                        end
                        for k = steps + 1, piece.segCount do setVis(piece.segs[k], false) end
                        piece.segCount = steps
                    else
                        setVis(piece.box, false)
                        for k = 1, piece.segCount do setVis(piece.segs[k], false) end
                        piece.segCount = 0
                    end
                end
            end

            -- круглые концы линии
            local ends = { pointAt(path, a), pointAt(path, b) }
            for i, pt in ipairs(ends) do
                local c = L.caps[i]
                c.Position = UDim2.fromOffset(pt.X, pt.Y)
                c.Size = UDim2.fromOffset(T, T)
                c.BackgroundColor3 = WHITE
                c.BackgroundTransparency = 0
                setGrad(L.capGrads[i], sample(pt.Y - T / 2), sample(pt.Y + T / 2))
                setVis(c, true)
            end
        end

        local gripCorner = customSize.corner   -- угол, где линия стоит (или откуда едет)
        local gripAnim = nil                   -- переезд: {from, to, dir, t0, dur}
        local gripVis, gripVisTarget = 0, 0    -- появление / исчезновение (рост толщины от нуля)
        local gripHover, hoverCount = 0, 0     -- "схватился": наведение или удержание (только утолщение)

        local function renderGrip()
            if gripVis <= 0.02 then
                hideLayer(gripEdge)
                hideLayer(gripMain)
                return
            end
            local path = buildPath()
            local s
            if gripAnim then
                local alpha = math.clamp((os.clock() - gripAnim.t0) / gripAnim.dur, 0, 1)
                local eased = alpha < 0.5 and 2 * alpha * alpha or 1 - ((-2 * alpha + 2) ^ 2) / 2
                local sA, sB = path.cornerS[gripAnim.from], path.cornerS[gripAnim.to]
                local dist
                if gripAnim.dir > 0 then
                    dist = (sB - sA) % path.P
                else
                    dist = (sA - sB) % path.P
                end
                s = sA + gripAnim.dir * dist * eased
                if alpha >= 1 then
                    gripCorner = gripAnim.to
                    gripAnim = nil
                    s = sB
                end
            else
                s = path.cornerS[gripCorner]
            end
            s = s % path.P

            -- Толщины целые: при дробных значениях края заливки и обводки привязываются к пикселям
            -- независимо, и обводка получается неравномерной.
            local T = math.floor((GRIP_THICK + GRIP_HOVER_EXTRA * gripHover) * gripVis + 0.5)
            if T < 1 then
                hideLayer(gripEdge)
                hideLayer(gripMain)
                return
            end
            local outline = math.max(1, math.floor((tonumber(pick(borderCfg, "thickness", "Thickness")) or 1) + 0.5))
            drawLayer(gripEdge, path, s - GRIP_ARM, s + GRIP_ARM, T + 2 * outline, edgeAt)
            drawLayer(gripMain, path, s - GRIP_ARM, s + GRIP_ARM, T, fillAt)
        end

        local function stopGrip()
            gripVis = 0
            hoverCount = 0
            grip.Visible = false
            hideLayer(gripEdge)
            hideLayer(gripMain)
            if gripState.conn then
                gripState.conn:Disconnect()
                gripState.conn = nil
            end
        end

        local function approach(cur, target, step)
            if cur < target then return math.min(target, cur + step) end
            return math.max(target, cur - step)
        end

        local function stepGrip(dt)
            local need = gripState.dirty or gripAnim ~= nil
            local hoverTarget = (hoverCount > 0 or resizing) and 1 or 0
            if gripHover ~= hoverTarget then
                gripHover = approach(gripHover, hoverTarget, dt / 0.12)
                need = true
            end
            if gripVis ~= gripVisTarget then
                gripVis = approach(gripVis, gripVisTarget, dt / 0.18)
                need = true
            end
            if need then
                gripState.dirty = false
                renderGrip()
            end
            if gripVisTarget == 0 and gripVis <= 0 then stopGrip() end
        end

        -- Ставит линию в угол customSize.corner. animate = true: линия едет змейкой по кратчайшему пути вдоль контура.
        gripState.apply = function(animate)
            if gripAnim then
                gripCorner = gripAnim.to
                gripAnim = nil
            end
            local target = customSize.corner
            if target == gripCorner then
                gripState.dirty = true
                return
            end
            if animate and grip.Visible then
                local path = buildPath()
                local sA, sB = path.cornerS[gripCorner], path.cornerS[target]
                local cw = (sB - sA) % path.P
                local ccw = path.P - cw
                local dir, dist = 1, cw
                if ccw < cw then dir, dist = -1, ccw end
                gripAnim = { from = gripCorner, to = target, dir = dir, t0 = os.clock(), dur = 0.25 + dist / GRIP_SPEED }
            else
                gripCorner = target
            end
            gripState.dirty = true
        end

        refreshGrip = function(animate)
            local show = customSize.enabled and not collapsed
            gripVisTarget = show and 1 or 0
            gripState.dirty = true
            if show then
                grip.Visible = true
                if not animate then gripVis = 1 end
                if not gripState.conn then
                    gripState.conn = RunService.RenderStepped:Connect(stepGrip)
                end
                if not animate then renderGrip() end
            elseif not animate then
                stopGrip()
            end
        end

        connect(frame:GetPropertyChangedSignal("Size"), function() gripState.dirty = true end)

        for _, f in ipairs(gripMain.interactive) do
            connect(f.MouseEnter, function() hoverCount = hoverCount + 1 end)
            connect(f.MouseLeave, function() hoverCount = math.max(0, hoverCount - 1) end)
            table.insert(gripState.interactive, f)
        end
    end
    refreshGrip(false)

    -- Записывает позицию (Position), состояние свёрнутости и размер (если CustomSize)
    savePosition = function()
        if not savePosEnabled or not savePosId then return end
        local p = frame.Position
        local entry = {
            XScale = p.X.Scale, XOffset = p.X.Offset,
            YScale = p.Y.Scale, YOffset = p.Y.Offset,
            collapsed = collapsed,
        }
        if customSize.enabled then
            entry.w = size.X.Offset
            entry.h = size.Y.Offset
        end
        writeSaveEntry(savePosId, entry)
    end

    local function updateDrag(input)
        if not dragging or not dragStart or not startPos then return end
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
        if isEdgeMode() and not collapsed then updateFrameSize(false) end
    end

    -- Изменение размера ручкой. Противоположный угол остаётся на месте.
    -- Смещение на экране переводится в логические px делением на Scale.
    local function updateResize(input)
        if not resizing or not rsMouse then return end
        local k = getScale()
        local dx = (input.Position.X - rsMouse.X) / k
        local dy = (input.Position.Y - rsMouse.Y) / k
        local right, bottom = cornerFlags()
        local minW = 120
        local minH = headerHeight + 20

        local w, h = rsSize.X, rsSize.Y
        local px, py = rsPos.X, rsPos.Y
        if right then
            w = math.max(minW, rsSize.X + dx)
        else
            w = math.max(minW, rsSize.X - dx)
            px = rsPos.X + (rsSize.X - w) * k
        end
        if bottom then
            h = math.max(minH, rsSize.Y + dy)
        else
            h = math.max(minH, rsSize.Y - dy)
            py = rsPos.Y + (rsSize.Y - h) * k
        end

        size = UDim2.fromOffset(w, h)
        frame.Position = UDim2.new(rsScale.X, px, rsScale.Y, py)
        updateFrameSize(false)
    end

    -- Захват шапки: запоминаем старт и сохраняем позицию
    connect(header.InputBegan, function(input)
        if not isPointer(input) then return end
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        savePosition()
    end)

    -- Захват ручки изменения размера (только при CustomSize и развёрнутом окне)
    local function startGripResize(input)
        if not isPointer(input) or not customSize.enabled or collapsed then return end
        resizing = true
        dragging = false
        rsMouse = input.Position
        rsSize = Vector2.new(size.X.Offset, size.Y.Offset)
        rsPos = Vector2.new(frame.Position.X.Offset, frame.Position.Y.Offset)
        rsScale = Vector2.new(frame.Position.X.Scale, frame.Position.Y.Scale)
    end
    for _, f in ipairs(gripState.interactive) do
        connect(f.InputBegan, startGripResize)
    end

    -- Движение ловим глобально, чтобы не терять его за пределами окна
    connect(UserInputService.InputChanged, function(input)
        if not isMove(input) then return end
        if resizing then
            updateResize(input)
        elseif dragging then
            updateDrag(input)
        end
    end)

    -- Отпускание сохраняем глобально, даже если курсор ушёл из окна
    connect(UserInputService.InputEnded, function(input)
        if not isPointer(input) then return end
        if resizing then
            resizing = false
            savePosition()
        elseif dragging then
            dragging = false
            savePosition()
        end
    end)

    local hoverInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    connect(toggle.MouseEnter, function()
        tween(toggle, hoverInfo, { BackgroundColor3 = accentColor(), BackgroundTransparency = 0.02 })
        tween(arrowText, hoverInfo, { TextColor3 = WHITE })
        tween(toggleStroke, hoverInfo, { Transparency = 0.6 })
    end)
    connect(toggle.MouseLeave, function()
        tween(toggle, hoverInfo, { BackgroundColor3 = toggleBaseColor(), BackgroundTransparency = 0.1 })
        tween(arrowText, hoverInfo, { TextColor3 = toggleTextColor() })
        tween(toggleStroke, hoverInfo, { Transparency = 0.86 })
        tween(toggleScale, hoverInfo, { Scale = 1 })
    end)
    connect(toggle.MouseButton1Down, function()
        tween(toggleScale, TweenInfo.new(0.08), { Scale = 0.86 })
    end)
    connect(toggle.MouseButton1Up, function()
        tween(toggleScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
    end)
    connect(toggle.MouseButton1Click, function() setCollapsed(not collapsed, true) end)

    local api = {}
    local visToken = 0

    -- Видимость меняется только через SetParameter({ Visible = ... })
    local function applyVisible(state)
        if not screen then return end
        state = state == true
        visToken = visToken + 1
        local my = visToken
        isShown = state
        if state then
            screen.Enabled = true
            playIntro()
            if not collapsed then setContentTransparency(0, false) end
        else
            playOutro(function()
                if my == visToken and screen then screen.Enabled = false end
            end)
        end
    end

    function api:SetLine(lines) setText(lines) end

    local function removeLineById(id)
        local ui = labels[id]
        if ui then
            ui.frame:Destroy()
            labels[id] = nil
            lineData[id] = nil
        end
    end

    -- RemoveLine("id1", "id2", ...) удаляет указанные строки, RemoveLine() удаляет все
    function api:RemoveLine(...)
        local ids = { ... }
        if #ids == 0 then
            ids = {}
            for id in pairs(labels) do table.insert(ids, id) end
        end
        for _, id in ipairs(ids) do removeLineById(id) end
        updateOrder()
        updateFrameSize(true)
        task.defer(function() if not collapsed then updateFrameSize(true) end end)
    end

    function api:IsVisible() return isShown end
    function api:Toggle() setCollapsed(not collapsed, true) end
    function api:IsCollapsed() return collapsed end
    -- Возвращает список строк в порядке отображения. Каждая строка это копия:
    -- {id = ..., text = {text = ..., color = ...}, order = ..., toggle = ...}
    -- Чтобы изменить строку, используйте SetLine, чтобы удалить - RemoveLine.
    function api:GetLines()
        local ordered = {}
        for id, ui in pairs(labels) do
            table.insert(ordered, { id = id, order = ui.frame.LayoutOrder })
        end
        table.sort(ordered, function(a, b) return a.order < b.order end)
        local list = {}
        for _, item in ipairs(ordered) do
            local data = lineData[item.id]
            table.insert(list, {
                id = item.id,
                text = Fx.copy(data.text),
                order = data.order,
                toggle = data.toggle and Fx.copy(data.toggle) or nil,
            })
        end
        return list
    end

    function api:SetParameter(tbl)
        if type(tbl) ~= "table" then return end
        local v

        v = pick(tbl, "Visible", "visible")
        if v ~= nil then applyVisible(v == true) end

        v = pick(tbl, "Defaults", "defaults")
        if v ~= nil then mergeLineDefaults(lineDefaults, v) end

        -- SavePos на лету. Включение не восстанавливает прежнее положение,
        -- а сразу начинает записывать текущее. Смена id пишет в новую запись,
        -- старая остаётся в файле.
        v = pick(tbl, "SavePos", "savePos")
        if type(v) == "table" then
            local newId = pick(v, "id", "Id", "ID")
            if newId ~= nil then savePosId = newId end
            local en = pick(v, "enabled", "Enabled")
            if en ~= nil then savePosEnabled = en == true end
            if savePosEnabled and savePosId then savePosition() end
        end

        -- CustomSize на лету: enabled и corner
        v = pick(tbl, "CustomSize", "customSize")
        if v ~= nil then
            local en, cn = customSize.enabled, customSize.corner
            if type(v) == "boolean" then
                en = v
            elseif type(v) == "table" then
                local e = pick(v, "enabled", "Enabled")
                if e ~= nil then en = e == true end
                local c = pick(v, "corner", "Corner")
                if c ~= nil then cn = parseCorner(c) end
            end
            if en and not customSize.enabled then
                -- берём текущий размер окна, а не Size из создания (иначе окно "прыгает")
                local h = collapsed and lastExpandedH or frame.Size.Y.Offset
                size = UDim2.fromOffset(frame.Size.X.Offset, h)
            end
            customSize.enabled = en
            customSize.corner = cn
            applyModeFlags()
            setAnchorKeepTL(anchorX, anchorY)
            gripState.apply(true)
            refreshGrip(true)
            updateFrameSize(true)
        end

        v = pick(tbl, "Title", "title")
        if v ~= nil then title = tostring(v) titleLabel.Text = title end

        v = pick(tbl, "Size", "size")
        if v ~= nil then
            size = resolveUDim2(v, size)
            updateFrameSize(true)
        end

        v = pick(tbl, "Scale", "scale")
        if v ~= nil then
            scale = v or 1
            tween(uiScale, tweenInfo, { Scale = scale })
            task.delay(tweenTime + 0.05, function() if not collapsed then updateFrameSize(true) end end)
        end

        v = pick(tbl, "Position", "position")
        if v ~= nil then
            frame.Position = resolveUDim2(v, frame.Position)
        end

        v = pick(tbl, "TextSize", "textSize")
        if v ~= nil then
            textSize = v
            titleLabel.TextSize = textSize + 2
            for _, ui in pairs(labels) do ui.text.TextSize = textSize end
            updateFrameSize(true)
        end

        v = pick(tbl, "Collapsed", "collapsed")
        if v ~= nil then setCollapsed(v == true, true) end

        v = pick(tbl, "TweenTime", "tweenTime")
        if v ~= nil then
            tweenTime = v
            tweenInfo = TweenInfo.new(tweenTime, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end
    end

    function api:SetAutoSize(tbl)
        if type(tbl) ~= "table" then return end

        local v = pick(tbl, "Enabled", "enabled")
        if v ~= nil then autoSizeEnabled = v == true end

        v = pick(tbl, "WindowEdge", "windowEdge")
        if v ~= nil then autoSizeWindowEdge = v == true end

        v = pick(tbl, "WindowEdgeWithSize", "windowEdgeWithSize")
        if v ~= nil then autoSizeWindowEdgeWithSize = v == true end

        v = pick(tbl, "side", "Side")
        if v ~= nil then
            autoSizeSide = tostring(v):lower()
            applyModeFlags()

            local pos = frame.Position
            local sizeX = frame.Size.X.Offset
            local sizeY = frame.Size.Y.Offset
            local oldAnchor = frame.AnchorPoint

            local k = getScale()
            local tlOffsetX = pos.X.Offset - oldAnchor.X * sizeX * k
            local tlOffsetY = pos.Y.Offset - oldAnchor.Y * sizeY * k

            frame.AnchorPoint = Vector2.new(anchorX, anchorY)
            frame.Position = UDim2.new(
                pos.X.Scale, tlOffsetX + anchorX * sizeX * k,
                pos.Y.Scale, tlOffsetY + anchorY * sizeY * k
            )

            if autoSizeX then
                scrolling.ScrollingDirection = Enum.ScrollingDirection.XY
                scrolling.AutomaticCanvasSize = Enum.AutomaticSize.XY
            else
                scrolling.ScrollingDirection = Enum.ScrollingDirection.Y
                scrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
            end

            for id, ui in pairs(labels) do
                ui.frame.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
                ui.frame.AutomaticSize = autoSizeX and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
                ui.text.TextWrapped = not autoSizeX
                ui.text.AutomaticSize = autoSizeX and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
                ui.text.Size = autoSizeX and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
                renderLine(id, true)
            end
        end

        updateFrameSize(true)
    end

    function api:SetCustomWindow(tbl)
        if type(tbl) ~= "table" then return end
        local oldLineColor = lineTextColor()
        gripState.dirty = true

        local n = pick(tbl, "Background", "background")
        if n then
            local c = pick(n, "color", "Color")
            if c then bg.color = c tween(body, tweenInfo, { BackgroundColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then bg.transparency = t tween(body, tweenInfo, { BackgroundTransparency = t }) end
        end

        n = pick(tbl, "Topbar", "topbar")
        if n then
            local c = pick(n, "color", "Color")
            if c then topbar.color = c tween(header, tweenInfo, { BackgroundColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then topbar.transparency = t tween(header, tweenInfo, { BackgroundTransparency = t }) end
        end

        local accentChanged = false
        n = pick(tbl, "TopbarLine", "topbarLine")
        if n then
            local c = pick(n, "color", "Color")
            if c then topbarLine.color = c accentChanged = true end
        end
        n = pick(tbl, "Accent", "accent")
        if n then
            local c = pick(n, "color", "Color")
            if c then accentCfg.color = c accentChanged = true end
        end
        if accentChanged then
            local ac = accentColor()
            tween(accent, tweenInfo, { BackgroundColor3 = ac })
            tween(accentGlow, tweenInfo, { Color = ac })
            gripState.dirty = true
            if not pick(scrollbarCfg, "color", "Color") then
                tween(scrolling, tweenInfo, { ScrollBarImageColor3 = ac })
            end
            for id, _ in pairs(labels) do renderLine(id) end
        end

        n = pick(tbl, "Title", "title")
        if n then
            local c = pick(n, "color", "Color")
            if c then titleCfg.color = c tween(titleLabel, tweenInfo, { TextColor3 = c }) end
        end

        n = pick(tbl, "Border", "border")
        if n then
            local c = pick(n, "color", "Color")
            if c then borderCfg.color = c end
            local th = pick(n, "thickness", "Thickness")
            if th then borderCfg.thickness = th frameStroke.Thickness = th end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then borderCfg.transparency = t tween(frameStroke, tweenInfo, { Transparency = t }) end
            borderGrad.set(cBorder(), depth)
        end

        n = pick(tbl, "Corner", "corner")
        if n then
            local r = pick(n, "radius", "Radius")
            if r then cornerCfg.radius = r corner.CornerRadius = UDim.new(0, r) headerCorner.CornerRadius = UDim.new(0, r) end
        end

        n = pick(tbl, "Shadow", "shadow")
        if n then
            local c = pick(n, "color", "Color")
            if c then shadowCfg.color = c tween(shadow, tweenInfo, { ImageColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then shadowCfg.transparency = t tween(shadow, tweenInfo, { ImageTransparency = t }) end
            local sz = pick(n, "size", "Size")
            if sz then shadowCfg.size = sz refreshShadow() end
        end

        n = pick(tbl, "LineToggle", "lineToggle")
        if n then
            local c = pick(n, "color", "Color")
            if c then lineToggleCfg.color = c tween(toggle, tweenInfo, { BackgroundColor3 = c }) end
            local tc = pick(n, "textColor", "TextColor")
            if tc then lineToggleCfg.textColor = tc tween(arrowText, tweenInfo, { TextColor3 = tc }) end
        end

        n = pick(tbl, "Scrollbar", "scrollbar")
        if n then
            local c = pick(n, "color", "Color")
            if c then scrollbarCfg.color = c tween(scrolling, tweenInfo, { ScrollBarImageColor3 = c }) end
        end

        n = pick(tbl, "LineText", "lineText")
        if n then
            local c = pick(n, "color", "Color")
            if c then
                lineTextCfg.color = c
                for id, saved in pairs(lineData) do
                    if saved.text.color == oldLineColor then saved.text.color = c end
                    renderLine(id)
                end
            end
        end

        n = pick(tbl, "Font", "font")
        if n then
            local f = pick(n, "text", "Text")
            if f then
                fontCfg.text = f
                for id, ui in pairs(labels) do
                    if not lineData[id].text.font then ui.text.Font = f end
                end
            end
            local tf = pick(n, "title", "Title")
            if tf then fontCfg.title = tf titleLabel.Font = tf end
        end

        n = pick(tbl, "ToggleImage", "toggleImage")
        if n then
            toggleImageCfg = n
            setCollapsed(collapsed, false)
        end

        if pick(tbl, "Depth", "depth") ~= nil then
            depth = Fx.depthStrength(tbl)
            depthParts.update(depth)
            headerGrad.Color = Fx.shade(depth, 0.22)
            borderGrad.set(cBorder(), depth)
        end
    end
    api.ApplyPreset = api.SetCustomWindow

    function api:Remove()
        if activeTween then activeTween:Cancel() activeTween = nil end
        if gripState.conn then gripState.conn:Disconnect() gripState.conn = nil end
        for _, c in ipairs(connections) do c:Disconnect() end
        connections = {}
        if screen then screen:Destroy() screen = nil end
    end

    return api
end

--====================================================================
--  createInfoText
--====================================================================
function createInfoText(config)
    config = config or {}

    local RunService  = game:GetService("RunService")
    local TextService = game:GetService("TextService")

    local cw = pick(config, "CustomWindow", "customWindow") or {}
    local function sub(...) return Fx.copy(pick(cw, ...)) end

    local bg         = sub("Background", "background")
    local borderCfg  = sub("Border", "border")
    local cornerCfg  = sub("Corner", "corner")
    local paddingCfg = sub("Padding", "padding")
    local fontCfg    = sub("Font", "font")
    local shadowCfg  = sub("Shadow", "shadow")
    local depth      = Fx.depthStrength(cw)

    local function cBg()     return pick(bg, "color", "Color") or Color3.fromRGB(14, 17, 26) end
    local function tBg()     return pick(bg, "transparency", "Transparency") or 0.15 end
    local function cBorder() return pick(borderCfg, "color", "Color") or Color3.fromRGB(70, 85, 125) end
    local function tBorder() return pick(borderCfg, "transparency", "Transparency") or 0.2 end
    local function radius()  return pick(cornerCfg, "radius", "Radius") or 8 end
    local function tShadow() return pick(shadowCfg, "transparency", "Transparency") or 0.6 end

    local name         = pick(config, "Name", "name")         or "GhostRoomESP"
    local center       = pick(config, "Center", "center")
    local offset       = pick(config, "Offset", "offset")     or Vector3.new(0, 3, 0)
    local baseTextSize = pick(config, "TextSize", "textSize") or 20
    local textSize     = baseTextSize
    local defaultOutlineColor = pick(config, "OutlineColor", "outlineColor") or Color3.fromRGB(255, 255, 255)
    local defaultOutlineSize  = pick(config, "OutlineSize", "outlineSize")
    local zIndex = pick(config, "ZIndex", "zIndex") or 1
    local lineDefaults = { text = {}, toggle = {} }
    mergeLineDefaults(lineDefaults, pick(config, "Defaults", "defaults"))

    local widthCfg = pick(config, "Width", "width") or {}
    local widthAuto = true
    local wa = pick(widthCfg, "auto", "Auto")
    if wa ~= nil then widthAuto = wa == true end
    local widthSize = pick(widthCfg, "size", "Size") or 300

    local constantCfg = pick(config, "ConstantSize", "constantSize")
    local constantEnabled = false
    local minScale = 0.1
    local maxScale = 1.5
    local studs = 5

    if type(constantCfg) == "table" then
        local ce = pick(constantCfg, "enabled", "Enabled")
        if ce ~= nil then constantEnabled = ce == true end
        local ms = pick(constantCfg, "MinScale", "minScale")
        if ms ~= nil then minScale = tonumber(ms) or minScale end
        local mxs = pick(constantCfg, "maxScale", "maxScale")
        if mxs ~= nil then maxScale = tonumber(mxs) or maxScale end
        local st = pick(constantCfg, "studs", "Studs")
        if st ~= nil then studs = tonumber(st) or studs end
    elseif type(constantCfg) == "boolean" then
        constantEnabled = constantCfg
    end

    local showWindow = false
    local swConfig = pick(config, "ShowWindow", "showWindow")
    local swCustom = pick(cw, "ShowWindow", "showWindow")
    if swCustom ~= nil then showWindow = swCustom == true
    elseif swConfig ~= nil then showWindow = swConfig == true end

    local startVisible = pick(config, "Visible", "visible")
    if startVisible == nil then startVisible = true end
    local isActive = startVisible == true

    local sizeTweenInfo = TweenInfo.new(
        pick(config, "TweenTime", "tweenTime") or 0.22,
        Enum.EasingStyle.Quint, Enum.EasingDirection.Out
    )

    local billboard, container, windowFrame, shadowObj
    local uiScale
    local windowCornerObj, windowStrokeObj, borderGrad, depthParts
    local labels, lineData = {}, {}
    local creationCounter = 0
    local activeSizeTween
    local pendingOrder, pendingData = {}, {}
    local basePixelSize = Vector2.new(100, 50)

    local function getPadding() return pick(paddingCfg, "value", "Value") or 8 end

    local function resolveAdornee(target)
        if not target then return nil end
        if target:IsA("Model") or target:IsA("BasePart") or target:IsA("Attachment") then
            return target
        end
        return nil
    end

    local function applyOutline(label, data)
        local stroke = label:FindFirstChild("Outline")
        if data.outlineSize then
            if not stroke then
                stroke = Instance.new("UIStroke")
                stroke.Name = "Outline"
                stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
                stroke.Parent = label
            end
            stroke.Color = data.outlineColor or defaultOutlineColor
            stroke.Thickness = data.outlineSize
            stroke.Transparency = 0
        elseif stroke then stroke:Destroy() end
    end

    local function updateOrder()
        local explicit, withoutOrder = {}, {}
        for _, data in pairs(lineData) do
            if data.order ~= nil then table.insert(explicit, data) else table.insert(withoutOrder, data) end
        end
        table.sort(explicit, function(a, b) if a.order == b.order then return a.created < b.created end return a.order < b.order end)
        table.sort(withoutOrder, function(a, b) return a.created < b.created end)
        local used = {}
        for _, data in ipairs(explicit) do
            local order = math.max(1, math.floor(data.order))
            while used[order] do order = order + 1 end
            used[order] = true
            labels[data.id].LayoutOrder = order
        end
        local current = 1
        for _, data in ipairs(withoutOrder) do
            while used[current] do current = current + 1 end
            used[current] = true
            labels[data.id].LayoutOrder = current
            current = current + 1
        end
    end

    local function applyWindowLayout(animate)
        if not windowFrame then return end

        windowFrame.Visible = showWindow
        if shadowObj then shadowObj.Visible = showWindow end

        local gt = showWindow and 0 or 1
        local st = showWindow and tShadow() or 1
        tween(windowFrame, sizeTweenInfo, { GroupTransparency = gt }, not animate)
        if shadowObj then tween(shadowObj, sizeTweenInfo, { ImageTransparency = st }, not animate) end
        if windowStrokeObj then
            tween(windowStrokeObj, sizeTweenInfo, { Transparency = showWindow and tBorder() or 1 }, not animate)
        end
    end

    local function measureContent()
        local p = showWindow and getPadding() or 0
        local spacing = 2
        local maxW = 0
        local totalH = 0
        local count = 0

        local fixedW = 300
        if typeof(widthSize) == "UDim2" then
            fixedW = widthSize.X.Offset
        elseif type(widthSize) == "number" then
            fixedW = widthSize
        end

        for _, label in pairs(labels) do
            if label and label.Parent then
                local text = label.Text
                if text == "" then text = " " end

                local bounds = Vector2.new(10000, 10000)
                if not widthAuto then
                    bounds = Vector2.new(fixedW - p * 2, 10000)
                end

                local tSize = TextService:GetTextSize(text, label.TextSize, label.Font, bounds)
                local textW = widthAuto and tSize.X or (fixedW - p * 2)

                local strokePad = 0
                local outline = label:FindFirstChild("Outline")
                if outline then strokePad = outline.Thickness end

                maxW = math.max(maxW, textW + strokePad * 2)
                totalH = totalH + tSize.Y + strokePad * 2 + spacing
                count = count + 1
            end
        end

        if count > 0 then totalH = totalH - spacing end
        local finalW = widthAuto and (maxW + p * 2) or fixedW
        return Vector2.new(finalW, totalH + p * 2)
    end

    local function applyDynamicSize()
        if not billboard or not billboard.Adornee or not constantEnabled then return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local adornee = billboard.Adornee
        local adorneePos
        if adornee:IsA("Model") then
            local primary = adornee.PrimaryPart or adornee:FindFirstChild("HumanoidRootPart") or adornee:FindFirstChildWhichIsA("BasePart")
            if primary then adorneePos = primary.Position
            else
                local success, pivot = pcall(function() return adornee:GetPivot().Position end)
                if success then adorneePos = pivot else return end
            end
        elseif adornee:IsA("BasePart") then adorneePos = adornee.Position
        elseif adornee:IsA("Attachment") then adorneePos = adornee.WorldPosition
        else return end

        local distance = (camera.CFrame.Position - adorneePos).Magnitude
        distance = math.max(distance, 0.1)
        local dropPerStud = 0.05 / math.max(studs, 0.01)
        local fraction = math.clamp(distance * dropPerStud, 0, 1)
        local scaleFactor = maxScale - (maxScale - minScale) * fraction

        if scaleFactor <= 0.01 then
            billboard.Enabled = false
        else
            billboard.Enabled = isActive
            if uiScale then uiScale.Scale = scaleFactor end
            billboard.Size = UDim2.fromOffset(basePixelSize.X * scaleFactor, basePixelSize.Y * scaleFactor)

            if shadowObj then
                local basePad = pick(shadowCfg, "size", "Size") or 30
                Fx.setShadowSize(shadowObj, basePad * scaleFactor)
            end
        end
    end

    local function updateSize(animate)
        if not billboard then return end
        basePixelSize = measureContent()
        if container then container.Size = UDim2.fromOffset(basePixelSize.X, basePixelSize.Y) end

        if not constantEnabled then
            billboard.Enabled = isActive
            if uiScale then uiScale.Scale = 1 end
            local targetSize = UDim2.fromOffset(basePixelSize.X, basePixelSize.Y)
            if activeSizeTween then activeSizeTween:Cancel() activeSizeTween = nil end
            if animate then
                activeSizeTween = TweenService:Create(billboard, sizeTweenInfo, { Size = targetSize })
                activeSizeTween:Play()
            else
                billboard.Size = targetSize
            end
        else
            applyDynamicSize()
        end
    end

    local function createBillboard()
        local adornee = resolveAdornee(center)
        if not adornee then return false end

        billboard = Instance.new("BillboardGui")
        billboard.Name = name
        billboard.Adornee = adornee
        billboard.Size = UDim2.new(0, 100, 0, 100)
        billboard.StudsOffset = offset
        billboard.AlwaysOnTop = true
        billboard.Enabled = isActive
        billboard.ClipsDescendants = false
        billboard.Parent = adornee

        shadowObj = Fx.newShadow(billboard, shadowCfg, zIndex)
        shadowObj.ImageTransparency = 1
        shadowObj.Visible = showWindow

        windowFrame = Instance.new("CanvasGroup")
        windowFrame.Name = "Window"
        windowFrame.Size = UDim2.new(1, 0, 1, 0)
        windowFrame.BackgroundColor3 = cBg()
        windowFrame.BackgroundTransparency = tBg()
        windowFrame.BorderSizePixel = 0
        windowFrame.GroupTransparency = 1
        windowFrame.Visible = showWindow
        windowFrame.ZIndex = zIndex + 1
        windowFrame.Parent = billboard

        windowCornerObj = Instance.new("UICorner")
        windowCornerObj.CornerRadius = UDim.new(0, radius())
        windowCornerObj.Parent = windowFrame

        windowStrokeObj = Instance.new("UIStroke")
        windowStrokeObj.Name = "Border"
        windowStrokeObj.Color = WHITE
        windowStrokeObj.Thickness = pick(borderCfg, "thickness", "Thickness") or 1
        windowStrokeObj.Transparency = tBorder()
        windowStrokeObj.Parent = windowFrame
        borderGrad = Fx.addBorderGradient(windowStrokeObj, cBorder(), depth)

        depthParts = Fx.addDepth(windowFrame, depth, 1, radius())

        container = Instance.new("Frame")
        container.Name = "Container"
        container.AnchorPoint = Vector2.new(0.5, 0.5)
        container.Position = UDim2.new(0.5, 0, 0.5, 0)
        container.BackgroundTransparency = 1
        container.ZIndex = zIndex + 2
        container.Parent = billboard

        uiScale = Instance.new("UIScale")
        uiScale.Parent = container

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.Padding = UDim.new(0, 2)
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        layout.Parent = container

        applyWindowLayout(true)
        updateSize(false)
        return true
    end

    local setLine
    local function flushPending()
        if #pendingOrder == 0 then return end
        local savedOrder, savedData = pendingOrder, pendingData
        pendingOrder, pendingData = {}, {}
        for _, id in ipairs(savedOrder) do
            if savedData[id] then setLine(savedData[id]) end
        end
    end

    local function renderTextLine(id)
        local label = labels[id]
        local saved = lineData[id]
        if not label or not saved then return end
        label.Text = saved.text.text or ""
        TweenService:Create(label, TweenInfo.new(0.15), { TextColor3 = saved.text.color or Color3.fromRGB(255, 255, 255) }):Play()

        if saved.text.font then label.Font = saved.text.font
        else label.Font = pick(fontCfg, "text", "Text") or Enum.Font.GothamMedium end

        applyOutline(label, saved.text)
    end

    setLine = function(data)
        if not data or not data.id then return end
        if not billboard or not billboard.Parent then
            if not createBillboard() then
                if not pendingData[data.id] then table.insert(pendingOrder, data.id) end
                pendingData[data.id] = data
                return
            end
            flushPending()
        end

        local id = data.id
        local label = labels[id]
        if not label then
            creationCounter = creationCounter + 1
            label = Instance.new("TextLabel")
            label.Name = id
            label.Size = UDim2.new(1, 0, 0, 0)
            label.AutomaticSize = Enum.AutomaticSize.Y
            label.TextWrapped = not widthAuto
            label.BackgroundTransparency = 1
            label.Font = pick(fontCfg, "text", "Text") or Enum.Font.GothamMedium
            label.TextSize = textSize
            label.TextXAlignment = Enum.TextXAlignment.Center
            label.TextYAlignment = Enum.TextYAlignment.Top
            label.TextColor3 = (data.color or (type(data.text) == "table" and data.text.color)) or lineDefaults.text.color or Color3.fromRGB(255, 255, 255)
            label.ZIndex = zIndex + 3
            label.Parent = container

            labels[id] = label
            lineData[id] = {
                id = id, text = { text = "", color = Color3.fromRGB(255, 255, 255), outlineColor = defaultOutlineColor, outlineSize = defaultOutlineSize },
                order = nil, created = creationCounter,
            }
            for k, v in pairs(lineDefaults.text) do lineData[id].text[k] = v end
        end

        local saved = lineData[id]

        if type(saved.text) ~= "table" then
            saved.text = {
                text = tostring(saved.text or ""),
                color = saved.color or Color3.fromRGB(255, 255, 255),
                outlineColor = saved.outlineColor or defaultOutlineColor,
                outlineSize = saved.outlineSize
            }
        end

        if data.text ~= nil then
            if type(data.text) == "string" then saved.text.text = data.text
            elseif type(data.text) == "table" then for k, v in pairs(data.text) do saved.text[k] = v end end
        end

        if data.color ~= nil then saved.text.color = data.color end
        if data.outlineColor ~= nil then saved.text.outlineColor = data.outlineColor end
        if data.outlineSize ~= nil then saved.text.outlineSize = data.outlineSize == false and nil or data.outlineSize end
        if data.order ~= nil then saved.order = data.order == false and nil or data.order end
        if type(data.text) == "table" and data.text.font ~= nil then saved.text.font = data.text.font end

        renderTextLine(id)
        updateSize(true)
    end

    local function applyGlobalPatch(patch)
        if type(patch) ~= "table" then return end
        for id, saved in pairs(lineData) do
            if type(saved.text) ~= "table" then
                saved.text = {
                    text = tostring(saved.text or ""),
                    color = saved.color or Color3.fromRGB(255, 255, 255),
                    outlineColor = saved.outlineColor or defaultOutlineColor,
                    outlineSize = saved.outlineSize
                }
            end
            if patch.text ~= nil then
                if type(patch.text) == "string" then saved.text.text = patch.text
                elseif type(patch.text) == "table" then for k, v in pairs(patch.text) do saved.text[k] = v end end
            end
            if patch.color ~= nil then saved.text.color = patch.color end
            if patch.outlineColor ~= nil then saved.text.outlineColor = patch.outlineColor end
            if patch.outlineSize ~= nil then saved.text.outlineSize = patch.outlineSize == false and nil or patch.outlineSize end
            if patch.order ~= nil then saved.order = patch.order == false and nil or patch.order end
            if type(patch.text) == "table" and patch.text.font ~= nil then saved.text.font = patch.text.font end
            renderTextLine(id)
        end
    end

    local function setText(lines)
        if not lines then return end
        if lines.id then
            setLine(lines)
        elseif #lines > 0 and type(lines[1]) == "table" then
            for _, data in ipairs(lines) do
                if type(data) == "table" then
                    if data.id then setLine(data) else applyGlobalPatch(data) end
                end
            end
        else
            applyGlobalPatch(lines)
        end
        updateOrder()
        updateSize(true)
    end

    for _, data in ipairs(pick(config, "Lines", "lines") or {}) do setLine(data) end
    if billboard then updateOrder() updateSize(false) end

    local renderName = "InfoText_" .. name .. "_" .. tostring(math.random(1000, 9999))
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function()
        if not billboard or not billboard.Parent or not billboard.Adornee then return end
        if constantEnabled then applyDynamicSize() end
    end)

    local api = {}

    -- Видимость меняется только через SetParameter({ Visible = ... })
    local function applyVisible(state)
        isActive = state == true
        if billboard then
            if constantEnabled then applyDynamicSize()
            else billboard.Enabled = isActive end
        end
    end

    function api:SetLine(lines) setText(lines) end

    local function removeTextLineById(id)
        pendingData[id] = nil
        local label = labels[id]
        if label then
            label:Destroy()
            labels[id] = nil
            lineData[id] = nil
        end
    end

    -- RemoveLine("id1", "id2", ...) удаляет указанные строки, RemoveLine() удаляет все
    function api:RemoveLine(...)
        local ids = { ... }
        if #ids == 0 then
            ids = {}
            for id in pairs(labels) do table.insert(ids, id) end
            pendingOrder, pendingData = {}, {}
        end
        for _, id in ipairs(ids) do removeTextLineById(id) end
        updateOrder()
        updateSize(true)
    end

    function api:IsVisible() return isActive end

    function api:ShowWindow(state)
        showWindow = state == true
        if billboard then applyWindowLayout(true) updateSize(true) end
    end

    function api:IsWindowShown() return showWindow end

    function api:SetParameter(tbl)
        if type(tbl) ~= "table" then return end
        local v

        v = pick(tbl, "Visible", "visible")
        if v ~= nil then applyVisible(v == true) end

        v = pick(tbl, "Defaults", "defaults")
        if v ~= nil then mergeLineDefaults(lineDefaults, v) end

        v = pick(tbl, "Center", "center")
        if v ~= nil then
            local adornee = resolveAdornee(v)
            if adornee then
                center = v
                if billboard then
                    billboard.Adornee = adornee
                    billboard.Parent = adornee
                    billboard.Enabled = isActive
                else
                    createBillboard()
                    flushPending()
                    updateOrder()
                    updateSize(false)
                end
            end
        end

        v = pick(tbl, "Offset", "offset")
        if v ~= nil then
            offset = v
            if billboard then billboard.StudsOffset = v end
        end

        v = pick(tbl, "Width", "width")
        if type(v) == "table" then
            local newWa = pick(v, "auto", "Auto")
            if newWa ~= nil then widthAuto = newWa == true end
            local ws = pick(v, "size", "Size")
            if ws ~= nil then widthSize = ws end
            for _, label in pairs(labels) do label.TextWrapped = not widthAuto end
            updateSize(true)
        end

        v = pick(tbl, "TextSize", "textSize")
        if v ~= nil then
            baseTextSize = v
            textSize = baseTextSize
            for _, label in pairs(labels) do label.TextSize = textSize end
            updateSize(true)
        end

        v = pick(tbl, "ShowWindow", "showWindow")
        if v ~= nil then api:ShowWindow(v) end

        v = pick(tbl, "ZIndex", "zIndex")
        if v ~= nil then
            zIndex = tonumber(v) or zIndex
            if shadowObj then shadowObj.ZIndex = zIndex end
            if windowFrame then windowFrame.ZIndex = zIndex + 1 end
            if container then container.ZIndex = zIndex + 2 end
            for _, label in pairs(labels) do label.ZIndex = zIndex + 3 end
        end

        v = pick(tbl, "ConstantSize", "constantSize")
        if type(v) == "table" then
            local ce = pick(v, "enabled", "Enabled")
            if ce ~= nil then constantEnabled = ce == true end
            local ms = pick(v, "MinScale", "minScale")
            if ms ~= nil then minScale = tonumber(ms) or minScale end
            local mxs = pick(v, "maxScale", "maxScale")
            if mxs ~= nil then maxScale = tonumber(mxs) or maxScale end
            local st = pick(v, "studs", "Studs")
            if st ~= nil then studs = tonumber(st) or studs end
            if not constantEnabled then updateSize(true) else applyDynamicSize() end
        elseif type(v) == "boolean" then
            constantEnabled = v
            if not constantEnabled then updateSize(true) else applyDynamicSize() end
        end

        v = pick(tbl, "OutlineColor", "outlineColor")
        if v ~= nil then
            defaultOutlineColor = v
            for id, data in pairs(lineData) do
                if data.text.outlineSize then
                    data.text.outlineColor = v
                    applyOutline(labels[id], data.text)
                end
            end
        end

        v = pick(tbl, "OutlineSize", "outlineSize")
        if v ~= nil then
            defaultOutlineSize = v
            for id, data in pairs(lineData) do
                if data.text.outlineSize ~= nil then
                    data.text.outlineSize = v
                    applyOutline(labels[id], data.text)
                end
            end
        end

        v = pick(tbl, "TweenTime", "tweenTime")
        if v ~= nil then sizeTweenInfo = TweenInfo.new(v, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) end
    end

    function api:SetCustomWindow(tbl)
        if type(tbl) ~= "table" then return end

        local n = pick(tbl, "Background", "background")
        if n then
            local c = pick(n, "color", "Color")
            if c then bg.color = c tween(windowFrame, sizeTweenInfo, { BackgroundColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then bg.transparency = t tween(windowFrame, sizeTweenInfo, { BackgroundTransparency = t }) end
        end

        n = pick(tbl, "Border", "border")
        if n then
            local c = pick(n, "color", "Color")
            if c then borderCfg.color = c end
            local th = pick(n, "thickness", "Thickness")
            if th then borderCfg.thickness = th if windowStrokeObj then windowStrokeObj.Thickness = th end end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then borderCfg.transparency = t tween(windowStrokeObj, sizeTweenInfo, { Transparency = t }) end
            if borderGrad then borderGrad.set(cBorder(), depth) end
        end

        n = pick(tbl, "Corner", "corner")
        if n then
            local r = pick(n, "radius", "Radius")
            if r then cornerCfg.radius = r if windowCornerObj then windowCornerObj.CornerRadius = UDim.new(0, r) end end
        end

        n = pick(tbl, "Shadow", "shadow")
        if n then
            local c = pick(n, "color", "Color")
            if c then shadowCfg.color = c tween(shadowObj, sizeTweenInfo, { ImageColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then
                shadowCfg.transparency = t
                if showWindow then tween(shadowObj, sizeTweenInfo, { ImageTransparency = t }) end
            end
            local sz = pick(n, "size", "Size")
            if sz then shadowCfg.size = sz if shadowObj then Fx.setShadowSize(shadowObj, sz) end end
        end

        n = pick(tbl, "Padding", "padding")
        if n then
            local pv = pick(n, "value", "Value")
            if pv then paddingCfg.value = pv updateSize(true) end
        end

        n = pick(tbl, "Font", "font")
        if n then
            local f = pick(n, "text", "Text")
            if f then
                fontCfg.text = f
                for id, label in pairs(labels) do
                    if not lineData[id].text.font then label.Font = f end
                end
                updateSize(true)
            end
        end

        if pick(tbl, "Depth", "depth") ~= nil then
            depth = Fx.depthStrength(tbl)
            if depthParts then depthParts.update(depth) end
            if borderGrad then borderGrad.set(cBorder(), depth) end
        end
    end
    api.ApplyPreset = api.SetCustomWindow

    function api:Remove()
        if activeSizeTween then activeSizeTween:Cancel() activeSizeTween = nil end
        RunService:UnbindFromRenderStep(renderName)
        if billboard then
            billboard:Destroy()
            billboard = nil
            container = nil
            windowFrame = nil
            shadowObj = nil
            uiScale = nil
            windowCornerObj = nil
            windowStrokeObj = nil
            borderGrad = nil
            depthParts = nil
        end
        labels, lineData = {}, {}
        pendingOrder, pendingData = {}, {}
    end

    return api
end


--====================================================================
--  Геометрия детали для WorldView
--  Проекция детали на плоскость XZ: kind ("rect" или "circle"),
--  размеры в studs, поворот в градусах для Frame и bound —
--  радиус описанной окружности от центра детали.
--====================================================================
local function footprintOf(e)
    local s = e.size
    local cf = e.cf

    if e.shape == Enum.PartType.Ball then
        local r = s.X * 0.5
        return { kind = "circle", w = r * 2, h = r * 2, rot = 0, bound = r }
    end

    if e.shape == Enum.PartType.Cylinder then
        local r = math.max(s.Y, s.Z) * 0.5
        return { kind = "circle", w = r * 2, h = r * 2, rot = 0, bound = r }
    end

    local hx, hy, hz = s.X * 0.5, s.Y * 0.5, s.Z * 0.5
    local right, up, look = cf.RightVector, cf.UpVector, cf.LookVector

    -- Деталь стоит вертикально (поворот только по Y): точный повёрнутый прямоугольник
    if math.abs(up.Y) > 0.99 then
        local bound = math.sqrt(hx * hx + hz * hz)
        local rot = math.deg(math.atan2(right.Z, right.X))
        return { kind = "rect", w = s.X, h = s.Z, rot = rot, bound = bound }
    end

    -- Наклонная деталь (крыша, клин): AABB её проекции на XZ
    local ex = math.abs(right.X) * hx + math.abs(up.X) * hy + math.abs(look.X) * hz
    local ez = math.abs(right.Z) * hx + math.abs(up.Z) * hy + math.abs(look.Z) * hz
    return { kind = "rect", w = ex * 2, h = ez * 2, rot = 0, bound = math.sqrt(ex * ex + ez * ez) }
end

--====================================================================
--  createRadar
--====================================================================
function createRadar(config)
    config = config or {}

    local Players          = game:GetService("Players")
    local RunService       = game:GetService("RunService")
    local CoreGui          = game:GetService("CoreGui")
    local UserInputService = game:GetService("UserInputService")
    local Terrain          = workspace.Terrain

    local cw = pick(config, "CustomWindow", "customWindow") or {}
    local function sub(...) return Fx.copy(pick(cw, ...)) end

    local bg           = sub("Background", "background")
    local borderCfg    = sub("Border", "border")
    local cornerCfg    = sub("Corner", "corner")
    local titleCfg     = sub("Title", "title")
    local radarCfg     = sub("Radar", "radar")
    local gridCfg      = sub("Grid", "grid")
    local crosshairCfg = sub("Crosshair", "crosshair")
    local fontCfg      = sub("Font", "font")
    local shadowCfg    = sub("Shadow", "shadow")
    local accentCfg    = sub("Accent", "accent")
    local topbarLine   = sub("TopbarLine", "topbarLine")
    local depth        = Fx.depthStrength(cw)

    local function accentColor()
        return pick(accentCfg, "color", "Color") or pick(topbarLine, "color", "Color") or Color3.fromRGB(70, 140, 255)
    end
    local function cBg()     return pick(bg, "color", "Color") or Color3.fromRGB(12, 14, 22) end
    local function tBg()     return pick(bg, "transparency", "Transparency") or 0.08 end
    local function cBorder() return pick(borderCfg, "color", "Color") or Color3.fromRGB(70, 85, 125) end
    local function tBorder() return pick(borderCfg, "transparency", "Transparency") or 0.2 end
    local function cRadar()  return pick(radarCfg, "color", "Color") or Color3.fromRGB(6, 8, 14) end
    local function tRadar()  return pick(radarCfg, "transparency", "Transparency") or 0.1 end
    local function cGrid()   return pick(gridCfg, "color", "Color") or Color3.fromRGB(70, 80, 105) end
    local function cCross()  return pick(crosshairCfg, "color", "Color") or Color3.fromRGB(60, 68, 90) end
    local function tShadow() return pick(shadowCfg, "transparency", "Transparency") or 0.55 end

    -- Единичный вектор на экране (Y вниз) для угла t, 0 = вверх
    local function dirOf(t) return Vector2.new(math.sin(t), -math.cos(t)) end

    local Name         = pick(config, "Name", "name")         or "CustomRadar"
    local Title        = pick(config, "Title", "title")       or "Radar"
    local Position     = pick(config, "Position", "position") or UDim2.new(0.03, 0, 0.3, 0)
    -- Size — диаметр круга в studs. Внутри модуля дальше используется радиус.
    local Size         = math.max((tonumber(pick(config, "Size", "size")) or 100) * 0.5, 0.01)
    local Scale        = tonumber(pick(config, "Scale", "scale")) or 1
    local Range        = math.max(tonumber(pick(config, "Range", "range")) or 100, 0)
    local Center       = pick(config, "Center", "center") or Players.LocalPlayer
    local CenterOffset = pick(config, "CenterOffset", "centerOffset") or Vector3.zero

    local sweepEnabled = pick(config, "Animated", "animated", "Sweep", "sweep")
    if sweepEnabled == nil then sweepEnabled = pick(radarCfg, "sweep", "Sweep") end
    if sweepEnabled == nil then sweepEnabled = true end
    local sweepSpeed = tonumber(pick(config, "SweepSpeed", "sweepSpeed")) or 110
    -- Угол сканера накапливается: смена скорости меняет только шаг, а не позицию
    local sweepAngle = 0

    local worldViewEnabled = pick(config, "WorldView", "worldView") == true
    local MAX_WORLD_PARTS = math.huge
    local PART_UPDATE_INTERVAL = 0.1
    local WORLD_MULT = 5

    -- VisibleZone -------------------------------------------------------
    local zoneCfg      = pick(config, "VisibleZone", "visibleZone") or {}
    local zoneEnabled  = zoneCfg.enabled ~= false
    local zoneShape    = "circle"
    local zoneWidth    = 100
    local zoneRotation = 0
    local zoneAngle    = 90   -- угол клина в градусах (1..180)
    local zoneRange    = 10   -- дальность клина и длина полосок, в studs
    local zoneColor    = pick(zoneCfg, "color", "Color") or accentColor()
    local zoneTarget   = pick(zoneCfg, "target", "Target") or Players.LocalPlayer

    local function readZoneNumbers(src)
        local w = pick(src, "width", "Width")
        if w ~= nil then zoneWidth = tonumber(w) or zoneWidth end
        local r = pick(src, "rotation", "Rotation")
        if r ~= nil then zoneRotation = tonumber(r) or zoneRotation end
        local a = pick(src, "angle", "Angle")
        if a ~= nil then zoneAngle = tonumber(a) or zoneAngle end
        local rg = pick(src, "range", "Range")
        if rg ~= nil then zoneRange = tonumber(rg) or zoneRange end
    end

    -- shape может быть строкой ("circle") или таблицей {shape = "...", width = ..., ...}
    local function applyZoneShape(src)
        if type(src) == "string" then
            zoneShape = src:lower()
            return
        end
        if type(src) ~= "table" then return end
        readZoneNumbers(src)
        local nested = pick(src, "shape", "Shape")
        if type(nested) == "table" then
            applyZoneShape(nested)
        elseif nested ~= nil then
            zoneShape = tostring(nested):lower()
        end
    end
    applyZoneShape(zoneCfg)

    local startVisible = pick(config, "Visible", "visible")
    if startVisible == nil then startVisible = true end
    local enabled = startVisible == true

    local targets = {}
    local WINDOW_SIZE, WINDOW_HEIGHT = 220, 260
    local RADAR_SIZE = 190
    local RADIUS_PX = RADAR_SIZE * 0.5
    local RADAR_TOP = 46
    local tinfo = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    -- Дальность WorldView: Size(радиус) * WORLD_MULT
    local function worldRange() return Size * WORLD_MULT end

    local connections = {}
    local function connect(signal, fn)
        local c = signal:Connect(fn)
        table.insert(connections, c)
        return c
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = Name
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Enabled = enabled
    gui.Parent = (gethui and gethui()) or CoreGui

    local scaleObject = Instance.new("UIScale")
    scaleObject.Scale = Scale
    scaleObject.Parent = gui

    local frame = Instance.new("Frame")
    frame.Name = "MainFrame"
    frame.Size = UDim2.fromOffset(WINDOW_SIZE, WINDOW_HEIGHT)
    frame.Position = Position
    frame.BackgroundTransparency = 1
    frame.BorderSizePixel = 0
    frame.ClipsDescendants = false
    frame.Parent = gui

    local introScale = Instance.new("UIScale")
    introScale.Parent = frame

    local shadow = Fx.newShadow(frame, shadowCfg, 0)

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.Size = UDim2.new(1, 0, 1, 0)
    body.BackgroundColor3 = cBg()
    body.BackgroundTransparency = tBg()
    body.BorderSizePixel = 0
    body.Active = true
    body.ClipsDescendants = true
    body.ZIndex = 1
    body.Parent = frame

    local frameCorner = Instance.new("UICorner")
    frameCorner.CornerRadius = UDim.new(0, pick(cornerCfg, "radius", "Radius") or 14)
    frameCorner.Parent = body

    local frameStroke = Instance.new("UIStroke")
    frameStroke.Color = WHITE
    frameStroke.Thickness = pick(borderCfg, "thickness", "Thickness") or 1.5
    frameStroke.Transparency = tBorder()
    frameStroke.Parent = body
    local frameBorderGrad = Fx.addBorderGradient(frameStroke, cBorder(), depth)

    local depthParts = Fx.addDepth(body, depth, 1, pick(cornerCfg, "radius", "Radius") or 14)

    local accentBar = Instance.new("Frame")
    accentBar.Name = "Accent"
    accentBar.Position = UDim2.fromOffset(12, 11)
    accentBar.Size = UDim2.fromOffset(3, 14)
    accentBar.BackgroundColor3 = accentColor()
    accentBar.BorderSizePixel = 0
    accentBar.ZIndex = 4
    accentBar.Parent = body
    local abCorner = Instance.new("UICorner")
    abCorner.CornerRadius = UDim.new(1, 0)
    abCorner.Parent = accentBar
    local abGlow = Instance.new("UIStroke")
    abGlow.Color = accentColor()
    abGlow.Thickness = 3
    abGlow.Transparency = 0.72
    abGlow.Parent = accentBar

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Position = UDim2.fromOffset(22, 4)
    title.Size = UDim2.new(1, -34, 0, 28)
    title.Font = pick(fontCfg, "title", "Title") or Enum.Font.GothamBold
    title.Text = Title
    title.TextColor3 = pick(titleCfg, "color", "Color") or Color3.fromRGB(240, 243, 252)
    title.TextTransparency = pick(titleCfg, "transparency", "Transparency") or 0
    title.TextSize = 17
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.ZIndex = 4
    title.Parent = body

    local titleSep = Instance.new("Frame")
    titleSep.Size = UDim2.new(1, -24, 0, 1)
    titleSep.Position = UDim2.fromOffset(12, 34)
    titleSep.BackgroundColor3 = WHITE
    titleSep.BackgroundTransparency = 0.9
    titleSep.BorderSizePixel = 0
    titleSep.ZIndex = 3
    titleSep.Parent = body

    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

    local function update(input)
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end

    connect(title.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true dragStart = input.Position startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    connect(title.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end)
    connect(UserInputService.InputChanged, function(input)
        if input == dragInput and dragging then update(input) end
    end)

    -- Квадрат радара. Обрезку содержимого делает radarClip
    local radar = Instance.new("Frame")
    radar.Name = "Radar"
    radar.Size = UDim2.fromOffset(RADAR_SIZE, RADAR_SIZE)
    radar.Position = UDim2.new(0.5, -RADAR_SIZE / 2, 0, RADAR_TOP)
    radar.BackgroundColor3 = cRadar()
    radar.BackgroundTransparency = tRadar()
    radar.BorderSizePixel = 0
    radar.ClipsDescendants = false
    radar.ZIndex = 2
    radar.Parent = body

    local radarRound = Instance.new("UICorner")
    radarRound.CornerRadius = UDim.new(1, 0)
    radarRound.Parent = radar

    local radarClip = Instance.new("Frame")
    radarClip.Name = "Clip"
    radarClip.Size = UDim2.new(1, 0, 1, 0)
    radarClip.BackgroundTransparency = 1
    radarClip.ClipsDescendants = true
    radarClip.ZIndex = 2
    radarClip.Parent = radar

    -- === VisibleZone: circle ===
    local zoneHolder = Instance.new("Frame")
    zoneHolder.Name = "VisibleZone"
    zoneHolder.BackgroundTransparency = 1
    zoneHolder.Size = UDim2.new(1, 0, 1, 0)
    zoneHolder.AnchorPoint = Vector2.new(0.5, 0.5)
    zoneHolder.Position = UDim2.new(0.5, 0, 0.5, 0)
    zoneHolder.Visible = false
    zoneHolder.ZIndex = 400
    zoneHolder.Parent = radarClip

    local zoneCircle = Instance.new("Frame")
    zoneCircle.Name = "Circle"
    zoneCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    zoneCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
    zoneCircle.BackgroundColor3 = zoneColor
    zoneCircle.BackgroundTransparency = 0.55
    zoneCircle.BorderSizePixel = 0
    zoneCircle.ZIndex = 400
    zoneCircle.Parent = zoneHolder

    local zoneCircleCorner = Instance.new("UICorner")
    zoneCircleCorner.CornerRadius = UDim.new(1, 0)
    zoneCircleCorner.Parent = zoneCircle

    local zoneCircleStroke = Instance.new("UIStroke")
    zoneCircleStroke.Color = zoneColor
    zoneCircleStroke.Thickness = 2.5
    zoneCircleStroke.Transparency = 0.15
    zoneCircleStroke.Parent = zoneCircle

    -- === VisibleZone: triangle (сектор) ===
    -- Заливка: горизонтальные полоски по 1px, в каждой ширина = пересечение сектора
    -- (два полупространства по краям и круг дальности). Пул полосок создаётся один раз.
    -- Края: тонкие Frame с центром в середине отрезка (AnchorPoint 0.5).
    local triHolder = Instance.new("Frame")
    triHolder.Name = "Triangle"
    triHolder.BackgroundTransparency = 1
    triHolder.Size = UDim2.new(1, 0, 1, 0)
    triHolder.Visible = false
    triHolder.ZIndex = 400
    triHolder.Parent = radarClip

    local sectorRows = {}
    for i = 1, RADAR_SIZE do
        local row = Instance.new("Frame")
        row.Name = "SectorRow"
        row.AnchorPoint = Vector2.new(0, 0)
        row.BackgroundColor3 = zoneColor
        row.BackgroundTransparency = 0.55
        row.BorderSizePixel = 0
        row.ZIndex = 400
        row.Visible = false
        row.Parent = triHolder
        sectorRows[i] = row
    end

    local function makeEdge()
        local e = Instance.new("Frame")
        e.AnchorPoint = Vector2.new(0.5, 0.5)
        e.Size = UDim2.fromOffset(RADAR_SIZE * 2, 2)
        e.BackgroundColor3 = zoneColor
        e.BackgroundTransparency = 0.15
        e.BorderSizePixel = 0
        e.ZIndex = 401
        e.Parent = triHolder
        return e
    end
    local edgeL = makeEdge()
    local edgeR = makeEdge()

    -- Диапазон x для строки y (в px от центра) внутри сектора; nil если строка пуста.
    -- Сектор = круг радиуса L ∩ полупространство по левому краю ∩ полупространство по правому.
    local function sectorSpan(y, ax, ay, pu, pv, L)
        local dy = y - ay
        local s = L * L - dy * dy
        if s < 0 then return nil end
        local r = math.sqrt(s)
        local lo, hi = ax - r, ax + r
        -- ограничение n·((x,y)-A) >= 0 при фиксированном y: nx*(x-ax) >= -ny*dy
        for _, n in ipairs({ pu, pv }) do
            local rhs = -n.Y * dy
            if math.abs(n.X) < 1e-9 then
                if rhs > 0 then return nil end
            elseif n.X > 0 then
                lo = math.max(lo, ax + rhs / n.X)
            else
                hi = math.min(hi, ax + rhs / n.X)
            end
        end
        if hi <= lo then return nil end
        return lo, hi
    end

    local function fillSector(ax, ay, pu, pv, L)
        local R = RADIUS_PX
        for i, row in ipairs(sectorRows) do
            local y = -R + (i - 1)
            local lo, hi = sectorSpan(y + 0.5, ax, ay, pu, pv, L)
            if lo then
                row.Position = UDim2.new(0.5, lo, 0.5, y)
                row.Size = UDim2.fromOffset(hi - lo, 1)
                row.Visible = true
            else
                row.Visible = false
            end
        end
    end

    local function updateVisibleZone()
        zoneCircle.BackgroundColor3 = zoneColor
        zoneCircleStroke.Color = zoneColor
        zoneCircle.Size = UDim2.fromOffset(zoneWidth, zoneWidth)
        edgeL.BackgroundColor3 = zoneColor
        edgeR.BackgroundColor3 = zoneColor
        for _, row in ipairs(sectorRows) do
            row.BackgroundColor3 = zoneColor
        end
    end
    updateVisibleZone()

    -- === Маска круга ===
    -- Всё за пределами круга закрывается полосками с градиентом под фон окна.
    -- Маска собрана из боковых полосок (строки по 1px), колпачков сверху и снизу
    -- (столбцы по 1px) и четырёх углов. Ширина или высота полоски берётся по самой
    -- дальней от центра точке, поэтому маска не заходит внутрь круга.
    local maskRows = {}

    local function maskColorAt(yAbs)
        local v = math.clamp(1 - 0.30 * depth, 0, 1)
        local f = math.clamp(yAbs / WINDOW_HEIGHT, 0, 1)
        local m = 1 + (v - 1) * f
        local c = cBg()
        local base = Color3.new(c.R * m, c.G * m, c.B * m)
        local sheenA = math.clamp(0.12 * depth, 0, 1) * math.max(1 - yAbs / (WINDOW_HEIGHT * 0.5), 0)
        return base:Lerp(WHITE, sheenA)
    end

    local function refreshMask()
        for _, m in ipairs(maskRows) do
            m.grad.Color = ColorSequence.new(maskColorAt(m.yTop), maskColorAt(m.yBot))
        end
    end

    local function setMaskTransparency(t, info)
        for _, m in ipairs(maskRows) do
            tween(m.frame, info or tinfo, { BackgroundTransparency = t }, info == nil)
        end
    end

    local function addMaskPiece(x0, y0, x1, y1)
        local p = Instance.new("Frame")
        p.Name = "Mask"
        p.AnchorPoint = Vector2.new(0, 0)
        p.Position = UDim2.new(0.5, x0, 0.5, y0)
        p.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
        p.BackgroundColor3 = WHITE
        p.BackgroundTransparency = 0
        p.BorderSizePixel = 0
        p.ZIndex = 1000
        p.Parent = radarClip

        local yTop = RADAR_TOP + RADIUS_PX + y0
        local yBot = RADAR_TOP + RADIUS_PX + y1
        local g = Instance.new("UIGradient")
        g.Rotation = 90
        g.Color = ColorSequence.new(maskColorAt(yTop), maskColorAt(yBot))
        g.Parent = p

        table.insert(maskRows, { frame = p, grad = g, yTop = yTop, yBot = yBot })
    end

    local function buildMask()
        local R = RADIUS_PX
        local E = 2
        local A = math.floor(R * 0.70710678)

        for y = -A, A - 1 do
            local maxAbs = math.max(math.abs(y), math.abs(y + 1))
            local w = math.sqrt(math.max(R * R - maxAbs * maxAbs, 0))
            addMaskPiece(-R - E, y, -w, y + 1)
            addMaskPiece(w, y, R + E, y + 1)
        end

        for x = -A, A - 1 do
            local maxAbs = math.max(math.abs(x), math.abs(x + 1))
            local h = math.sqrt(math.max(R * R - maxAbs * maxAbs, 0))
            addMaskPiece(x, -R - E, x + 1, -h)
            addMaskPiece(x, h, x + 1, R + E)
        end

        addMaskPiece(A, A, R + E, R + E)
        addMaskPiece(-R - E, A, -A, R + E)
        addMaskPiece(A, -R - E, R + E, -A)
        addMaskPiece(-R - E, -R - E, -A, -A)
    end
    buildMask()

    -- Обводка круга на отдельном слое поверх маски
    local ring = Instance.new("Frame")
    ring.Name = "Ring"
    ring.BackgroundTransparency = 1
    ring.Size = UDim2.new(1, 0, 1, 0)
    ring.ZIndex = 1001
    ring.Parent = radar

    local ringCorner = Instance.new("UICorner")
    ringCorner.CornerRadius = UDim.new(1, 0)
    ringCorner.Parent = ring

    local ringStroke = Instance.new("UIStroke")
    ringStroke.Color = WHITE
    ringStroke.Thickness = 2.5
    ringStroke.Transparency = tBorder()
    ringStroke.Parent = ring
    local ringBorderGrad = Fx.addBorderGradient(ringStroke, cBorder(), depth)

    -- === WorldView ===
    local worldViewContainer = Instance.new("Frame")
    worldViewContainer.Name = "WorldView"
    worldViewContainer.BackgroundTransparency = 1
    worldViewContainer.Size = UDim2.new(1, 0, 1, 0)
    worldViewContainer.ClipsDescendants = true
    worldViewContainer.Visible = worldViewEnabled
    worldViewContainer.ZIndex = 4
    worldViewContainer.Parent = radarClip

    local worldViewInner = Instance.new("Frame")
    worldViewInner.Name = "Inner"
    worldViewInner.BackgroundTransparency = 1
    worldViewInner.Size = UDim2.new(1, 0, 1, 0)
    worldViewInner.AnchorPoint = Vector2.new(0.5, 0.5)
    worldViewInner.Position = UDim2.new(0.5, 0, 0.5, 0)
    worldViewInner.Parent = worldViewContainer

    -- === Terrain ===
    local TERRAIN_GRID = 24
    local TERRAIN_RES = 8
    local TERRAIN_Y_UP = 40
    local TERRAIN_Y_DOWN = 40
    local TERRAIN_MAX_EXTENT = 250

    local TERRAIN_MATERIAL_COLORS = {
        [Enum.Material.Water]       = Color3.fromRGB(46, 100, 175),
        [Enum.Material.Grass]       = Color3.fromRGB(90, 130, 50),
        [Enum.Material.Sand]        = Color3.fromRGB(200, 180, 120),
        [Enum.Material.Rock]        = Color3.fromRGB(120, 120, 120),
        [Enum.Material.Snow]        = Color3.fromRGB(240, 240, 250),
        [Enum.Material.Sandstone]   = Color3.fromRGB(180, 160, 110),
        [Enum.Material.Mud]         = Color3.fromRGB(80, 60, 40),
        [Enum.Material.Basalt]      = Color3.fromRGB(60, 60, 70),
        [Enum.Material.Ground]      = Color3.fromRGB(90, 80, 60),
        [Enum.Material.CrackedLava] = Color3.fromRGB(140, 50, 20),
        [Enum.Material.LeafyGrass]  = Color3.fromRGB(70, 120, 40),
        [Enum.Material.Salt]        = Color3.fromRGB(240, 240, 240),
        [Enum.Material.Limestone]   = Color3.fromRGB(200, 200, 190),
        [Enum.Material.Pavement]    = Color3.fromRGB(100, 100, 100),
        [Enum.Material.Glacier]     = Color3.fromRGB(200, 220, 240),
        [Enum.Material.Ice]         = Color3.fromRGB(180, 210, 230),
        [Enum.Material.Asphalt]     = Color3.fromRGB(60, 60, 60),
        [Enum.Material.Concrete]    = Color3.fromRGB(140, 140, 140),
    }

    local terrainCells = {}
    do
        for gx = 0, TERRAIN_GRID - 1 do
            for gz = 0, TERRAIN_GRID - 1 do
                local cell = Instance.new("Frame")
                cell.Name = "TCell"
                cell.BackgroundColor3 = Color3.new(0, 0, 0)
                cell.BackgroundTransparency = 0.15
                cell.BorderSizePixel = 0
                cell.ZIndex = 5
                cell.Visible = false
                cell.AnchorPoint = Vector2.new(0.5, 0.5)
                cell.Parent = worldViewInner
                terrainCells[gx * TERRAIN_GRID + gz + 1] = cell
            end
        end
    end

    local function terrainTint()
        local tc = Terrain.Color
        return tc.R, tc.G, tc.B
    end

    local function updateTerrainView(centerPos)
        local range = worldRange()
        local extent = math.min(range, TERRAIN_MAX_EXTENT)
        local region = Region3.new(
            Vector3.new(centerPos.X - extent, centerPos.Y - TERRAIN_Y_DOWN, centerPos.Z - extent),
            Vector3.new(centerPos.X + extent, centerPos.Y + TERRAIN_Y_UP,   centerPos.Z + extent)
        )

        local ok, materials, occupancies = pcall(function()
            return Terrain:ReadVoxels(region, TERRAIN_RES)
        end)
        if not ok or not materials or not occupancies then
            for _, cell in ipairs(terrainCells) do cell.Visible = false end
            return
        end

        local sx = materials.Size.X
        local sy = materials.Size.Y
        local sz = materials.Size.Z
        local minX = centerPos.X - extent
        local minZ = centerPos.Z - extent

        local tr, tg, tb = terrainTint()

        local pixelsPerStud = RADIUS_PX / range
        local cellSizeStuds = (extent * 2) / TERRAIN_GRID
        local cellSizePixels = cellSizeStuds * pixelsPerStud + 2

        for gx = 0, TERRAIN_GRID - 1 do
            for gz = 0, TERRAIN_GRID - 1 do
                local ox = (gx - TERRAIN_GRID/2 + 0.5) * cellSizeStuds
                local oz = (gz - TERRAIN_GRID/2 + 0.5) * cellSizeStuds

                local wx = centerPos.X + ox
                local wz = centerPos.Z + oz

                local vx = math.floor((wx - minX) / TERRAIN_RES) + 1
                local vz = math.floor((wz - minZ) / TERRAIN_RES) + 1

                local cell = terrainCells[gx * TERRAIN_GRID + gz + 1]

                cell.Position = UDim2.new(0.5, ox * pixelsPerStud, 0.5, oz * pixelsPerStud)
                cell.Size = UDim2.fromOffset(cellSizePixels, cellSizePixels)

                if vx >= 1 and vx <= sx and vz >= 1 and vz <= sz then
                    local col = nil
                    for vy = sy, 1, -1 do
                        if occupancies[vx][vy][vz] > 0.1 then
                            local mat = materials[vx][vy][vz]
                            col = TERRAIN_MATERIAL_COLORS[mat]
                            break
                        end
                    end
                    if col then
                        cell.BackgroundColor3 = Color3.new(col.R * tr, col.G * tg, col.B * tb)
                        cell.Visible = true
                    else
                        cell.Visible = false
                    end
                else
                    cell.Visible = false
                end
            end
        end
    end

    -- === Grid / Crosshair ===
    local gridHolder = Instance.new("Folder")
    gridHolder.Name = "Grid"
    gridHolder.Parent = radarClip

    local gridStrokes = {}
    local function createCircle(csize, transparency)
        local circle = Instance.new("Frame")
        circle.BackgroundTransparency = 1
        circle.Size = UDim2.new(csize, 0, csize, 0)
        circle.Position = UDim2.new(0.5, 0, 0.5, 0)
        circle.AnchorPoint = Vector2.new(0.5, 0.5)
        circle.ZIndex = 2
        circle.Visible = not worldViewEnabled
        circle.Parent = gridHolder
        local cr = Instance.new("UICorner")
        cr.CornerRadius = UDim.new(1, 0)
        cr.Parent = circle
        local stroke = Instance.new("UIStroke")
        stroke.Color = cGrid()
        stroke.Thickness = 1
        stroke.Transparency = transparency or 0
        stroke.Parent = circle
        table.insert(gridStrokes, stroke)
    end

    createCircle(0.84, 0.55)
    createCircle(0.66, 0.35)
    createCircle(0.42, 0.2)

    local crossLines = {}
    local function createCross(horizontal)
        local line = Instance.new("Frame")
        line.BackgroundColor3 = cCross()
        line.BackgroundTransparency = 0.2
        line.BorderSizePixel = 0
        line.ZIndex = 2
        line.Visible = not worldViewEnabled
        if horizontal then
            line.AnchorPoint = Vector2.new(0, 0.5)
            line.Position = UDim2.new(0, 0, 0.5, 0)
            line.Size = UDim2.new(1, 0, 0, 1)
        else
            line.AnchorPoint = Vector2.new(0.5, 0)
            line.Position = UDim2.new(0.5, 0, 0, 0)
            line.Size = UDim2.new(0, 1, 1, 0)
        end
        line.Parent = gridHolder
        local g = Instance.new("UIGradient")
        g.Rotation = horizontal and 0 or 90
        g.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.9),
            NumberSequenceKeypoint.new(0.5, 0.1),
            NumberSequenceKeypoint.new(1, 0.9),
        })
        g.Parent = line
        table.insert(crossLines, line)
    end
    createCross(true)
    createCross(false)

    -- === Сканер ===
    local sweepHolder = Instance.new("Frame")
    sweepHolder.Name = "Sweep"
    sweepHolder.BackgroundTransparency = 1
    sweepHolder.Size = UDim2.new(1, 0, 1, 0)
    sweepHolder.ZIndex = 3
    sweepHolder.Visible = sweepEnabled and not worldViewEnabled
    sweepHolder.Parent = radarClip

    local sweepLines = {}
    local TRAIL = 12
    for i = 0, TRAIL - 1 do
        local h = Instance.new("Frame")
        h.BackgroundTransparency = 1
        h.Size = UDim2.new(1, 0, 1, 0)
        h.Rotation = -i * 3
        h.ZIndex = 3
        h.Parent = sweepHolder

        local line = Instance.new("Frame")
        line.AnchorPoint = Vector2.new(0.5, 0)
        line.Position = UDim2.new(0.5, 0, 0, 0)
        line.Size = UDim2.new(0, i == 0 and 2 or 6, 0.5, 0)
        line.BackgroundColor3 = accentColor()
        line.BackgroundTransparency = (i == 0) and 0.1 or (0.55 + (i / TRAIL) * 0.45)
        line.BorderSizePixel = 0
        line.ZIndex = 3
        line.Parent = h
        table.insert(sweepLines, line)
    end

    -- === Кэш частей workspace ===
    -- partCache: [BasePart] = данные детали. worldUIObjects: [BasePart] = Frame.
    -- worldChosen: детали, выбранные для текущего набора (с ссылкой на Frame и ZIndex).
    local partCache = {}
    local worldUIObjects = {}
    local worldChosen = {}

    local function makeEntry(inst)
        return {
            part = inst,
            pos = inst.Position,
            cf = inst.CFrame,
            size = inst.Size,
            color = inst.Color,
            transparency = inst.Transparency,
            shape = inst:IsA("Part") and inst.Shape or nil,
        }
    end

    local function addPart(inst)
        if partCache[inst] then return end
        if not inst:IsA("BasePart") or inst:IsA("Terrain") then return end
        partCache[inst] = makeEntry(inst)
    end

    local function removePart(inst)
        if partCache[inst] then partCache[inst] = nil end
        local ui = worldUIObjects[inst]
        if ui then
            ui:Destroy()
            worldUIObjects[inst] = nil
        end
    end

    for _, inst in ipairs(workspace:GetDescendants()) do
        addPart(inst)
    end

    connect(workspace.DescendantAdded, addPart)
    connect(workspace.DescendantRemoving, removePart)

    local function createWorldUI(part)
        local ui = Instance.new("Frame")
        ui.Name = "Part"
        ui.AnchorPoint = Vector2.new(0.5, 0.5)
        ui.BorderSizePixel = 0
        ui.Parent = worldViewInner

        local c = Instance.new("UICorner")
        c.Name = "Corner"
        c.Parent = ui

        worldUIObjects[part] = ui
        return ui
    end

    -- Выбор набора деталей (вызывается по таймеру из Heartbeat):
    -- дальность по XZ от игрока, ближние детали, слои по верхней грани.
    local function selectWorldParts(centerPos, character)
        local range = worldRange()
        local cx, cz = centerPos.X, centerPos.Z
        local candidates = {}

        for part, entry in pairs(partCache) do
            if part.Parent then
                local pos = part.Position
                local size = part.Size
                local tr = part.Transparency
                local ext = size.Magnitude
                if tr < 1 and ext > 0.1 then
                    local dx = pos.X - cx
                    local dz = pos.Z - cz
                    local dist = math.sqrt(dx * dx + dz * dz)
                    if dist <= range + ext * 1.5 then
                        if not (character and part:IsDescendantOf(character)) then
                            entry.pos = pos
                            entry.cf = part.CFrame
                            entry.size = size
                            entry.color = part.Color
                            entry.transparency = tr
                            local fp = footprintOf(entry)
                            if dist <= range + fp.bound then
                                entry.fp = fp
                                entry.dist = dist
                                candidates[#candidates + 1] = entry
                            end
                        end
                    end
                end
            end
        end

        table.sort(candidates, function(a, b) return a.dist < b.dist end)

        local count = math.min(#candidates, MAX_WORLD_PARTS)
        local chosen = {}
        for i = 1, count do
            local e = candidates[i]
            e.topY = e.pos.Y + e.size.Y * 0.5
            chosen[i] = e
        end
        table.sort(chosen, function(a, b) return a.topY < b.topY end)

        for _, ui in pairs(worldUIObjects) do
            ui.Visible = false
        end

        for i, e in ipairs(chosen) do
            local ui = worldUIObjects[e.part] or createWorldUI(e.part)
            e.ui = ui
            ui.BackgroundTransparency = 0.2
            ui.ZIndex = 10 + i
        end

        worldChosen = chosen
    end

    -- Расстановка выбранных деталей (каждый кадр из Heartbeat):
    -- свежие позиция и поворот, размер и положение в масштабе круга.
    local function placeWorldParts(centerPos)
        local range = worldRange()
        local pps = RADIUS_PX / range
        local cx, cz = centerPos.X, centerPos.Z

        for _, e in ipairs(worldChosen) do
            local part = e.part
            local ui = e.ui
            if ui and ui.Parent and part.Parent then
                local pos = part.Position
                e.pos = pos
                e.cf = part.CFrame
                e.size = part.Size
                e.color = part.Color

                local fp = footprintOf(e)
                ui.BackgroundColor3 = e.color

                local corner = ui:FindFirstChild("Corner")
                if corner then
                    corner.CornerRadius = (fp.kind == "circle") and UDim.new(1, 0) or UDim.new(0, 0)
                end

                ui.Size = UDim2.fromOffset(math.max(fp.w * pps, 2), math.max(fp.h * pps, 2))
                ui.Position = UDim2.new(0.5, (pos.X - cx) * pps, 0.5, (pos.Z - cz) * pps)
                ui.Rotation = fp.rot
                ui.Visible = true
            end
        end
    end

    -- === Heartbeat: всё, что относится к WorldView ===
    local lastPos = Vector3.new(0, 0, 0)
    local lastPartUpdate = 0
    local lastTerrainUpdate = 0

    connect(RunService.Heartbeat, function()
        if not worldViewEnabled or not enabled then return end

        local character = Players.LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        local camera = workspace.CurrentCamera
        if not hrp or not camera then return end

        local centerPos = hrp.Position

        -- Поворот слоя: взгляд камеры смотрит вверх радара
        local look = camera.CFrame.LookVector
        local fwd = Vector3.new(look.X, 0, look.Z)
        if fwd.Magnitude > 0.001 then
            fwd = fwd.Unit
            worldViewInner.Rotation = -math.deg(math.atan2(fwd.X, -fwd.Z))
        end

        -- Набор деталей и террейн: по таймеру или при смещении игрока
        local now = os.clock()
        if (centerPos - lastPos).Magnitude > 1 or now - lastPartUpdate > PART_UPDATE_INTERVAL then
            lastPos = centerPos
            lastPartUpdate = now
            selectWorldParts(centerPos, character)

            if now - lastTerrainUpdate > 0.4 then
                lastTerrainUpdate = now
                updateTerrainView(centerPos)
            end
        end

        -- Позиции выбранных деталей обновляются каждый кадр
        placeWorldParts(centerPos)
    end)

    -- === Helpers ===
    local targetObjects = {}

    local function getRoot(target)
        if not target or typeof(target) ~= "Instance" then
            return nil
        end

        if target:IsA("Player") then
            return target.Character and (
                target.Character:FindFirstChild("HumanoidRootPart")
                or target.Character.PrimaryPart
            )
        end

        if target:IsA("Model") then
            return target:FindFirstChild("HumanoidRootPart")
                or target.PrimaryPart
                or target:FindFirstChildWhichIsA("BasePart")
        end

        if target:IsA("BasePart") then
            return target
        end

        return nil
    end

    local function resolveWorldPosition(target)
        if not target then return nil end
        local t = typeof(target)
        if t == "Vector3" then return target end
        if t == "CFrame"  then return target.Position end
        local root = getRoot(target)
        if root then return root.Position end
        return nil
    end

    local function ensureText(old)
        if old.text then return old.text end
        old.text = Instance.new("TextLabel")
        old.text.Name = "Text"
        old.text.BackgroundTransparency = 1
        old.text.AnchorPoint = Vector2.new(0.5, 1)
        old.text.Position = UDim2.new(0.5, 0, 0, -4)
        old.text.Size = UDim2.fromOffset(140, 18)
        old.text.Font = pick(fontCfg, "text", "Text") or Enum.Font.Gotham
        old.text.TextSize = 13
        old.text.TextXAlignment = Enum.TextXAlignment.Center
        old.text.ZIndex = 11
        old.text.Parent = old.point
        return old.text
    end

    local function setTargetText(obj, text, color)
        if text ~= nil then
            local tl = ensureText(obj)
            tl.Text = tostring(text)
            tl.TextColor3 = color or Color3.new(1, 1, 1)
        elseif obj.text then
            obj.text:Destroy()
            obj.text = nil
        end
    end

    local function createTarget(data)
        local point = Instance.new("Frame")
        point.Name = tostring(data.id)
        point.AnchorPoint = Vector2.new(0.5, 0.5)
        point.BackgroundColor3 = data.color or Color3.new(1, 1, 1)
        point.BorderSizePixel = 0
        point.ZIndex = 500
        point.Size = UDim2.fromOffset(data.size or 8, data.size or 8)
        point.Parent = radarClip
        local pc = Instance.new("UICorner")
        pc.CornerRadius = UDim.new(1, 0)
        pc.Parent = point
        local glow = Instance.new("UIStroke")
        glow.Color = data.color or Color3.new(1, 1, 1)
        glow.Thickness = 2.5
        glow.Transparency = 0.6
        glow.Parent = point
        local obj = { point = point, text = nil, data = data, glow = glow }
        setTargetText(obj, data.text, data.color)
        targetObjects[data.id] = obj
    end

    -- Defaults для целей: значения, с которыми появляются цели без этих полей
    local targetDefaults = {}
    mergeTargetDefaults(targetDefaults, pick(config, "Defaults", "defaults"))

    local function targetFinal(data)
        local visible
        if data.visible ~= nil then
            visible = data.visible ~= false
        else
            visible = targetDefaults.visible ~= false
        end
        local text = data.text
        if text == nil then text = targetDefaults.text end
        return {
            id      = data.id,
            target  = data.target,
            text    = text,
            color   = data.color or targetDefaults.color or Color3.new(1, 1, 1),
            size    = data.size or targetDefaults.size or 8,
            visible = visible,
        }
    end

    if config.Targets then
        for _, data in ipairs(config.Targets) do
            local finalData = targetFinal(data)
            targets[data.id] = finalData
            createTarget(finalData)
        end
    end

    local function getCenterPosition()
        local root = getRoot(Center)
        if root then return root.Position + CenterOffset end
        if typeof(Center) == "Vector3" then return Center + CenterOffset end
        if typeof(Center) == "CFrame" then return Center.Position + CenterOffset end
        return nil
    end

    local function updateTarget(id, object)
        local data = object.data
        local targetRoot = getRoot(data.target)
        local centerPosition = getCenterPosition()
        if not targetRoot or not centerPosition or data.visible == false then
            object.point.Visible = false
            if object.text then object.text.Visible = false end
            return
        end
        local offset = targetRoot.Position - centerPosition
        local distance = offset.Magnitude
        if distance > Range then
            object.point.Visible = false
            if object.text then object.text.Visible = false end
            return
        end
        object.point.Visible = true

        if distance < 0.01 then
            object.point.Position = UDim2.new(0.5, 0, 0.5, 0)
            if object.text then object.text.Visible = true end
            return
        end

        local camera = workspace.CurrentCamera
        if not camera then return end
        local forward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
        local right   = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
        if forward.Magnitude < 0.001 or right.Magnitude < 0.001 then return end
        forward = forward.Unit right = right.Unit

        local x = offset:Dot(right)
        local y = offset:Dot(forward)
        local normalizedDistance = math.min(distance / Size, 1)
        local direction = Vector2.new(x, y)
        if direction.Magnitude > 0 then direction = direction.Unit * normalizedDistance end

        object.point.Position = UDim2.new(0.5 + direction.X * 0.5, 0, 0.5 - direction.Y * 0.5, 0)
        if object.text then object.text.Visible = true end
    end

    -- === RenderStep: сканер, цели и зона (WorldView сюда не относится) ===
    local renderName = "CustomRadarUpdate_" .. tostring({})
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 1, function(dt)
        if not enabled then return end

        -- Сканер: угол накапливается, виден только без WorldView
        local sweepShown = sweepEnabled and not worldViewEnabled
        sweepHolder.Visible = sweepShown
        if sweepShown then
            sweepAngle = (sweepAngle + sweepSpeed * (dt or (1 / 60))) % 360
            sweepHolder.Rotation = sweepAngle
        end

        for id, object in pairs(targetObjects) do updateTarget(id, object) end

        -- Положение цели внутри радара (-1..1), 0 если цели нет
        local zoneDir = Vector2.zero
        local zoneOk = false
        local centerPos = getCenterPosition()
        local camera = workspace.CurrentCamera

        if zoneEnabled and zoneTarget and centerPos and camera then
            local zonePos = resolveWorldPosition(zoneTarget)
            if zonePos then
                local offset  = zonePos - centerPos
                local forward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
                local right   = Vector3.new(camera.CFrame.RightVector.X, 0, camera.CFrame.RightVector.Z)
                if forward.Magnitude > 0.001 and right.Magnitude > 0.001 then
                    forward = forward.Unit
                    right   = right.Unit
                    local dx   = offset:Dot(right)
                    local dy   = offset:Dot(forward)
                    local norm = math.min(offset.Magnitude / Size, 1)
                    local dir  = Vector2.new(dx, dy)
                    if dir.Magnitude > 0 then dir = dir.Unit * norm end
                    zoneDir = dir
                    zoneOk = true
                end
            end
        end

        local apexX = 0.5 + zoneDir.X * 0.5
        local apexY = 0.5 - zoneDir.Y * 0.5
        zoneHolder.Position = UDim2.new(apexX, 0, apexY, 0)
        zoneHolder.Visible = zoneEnabled and zoneShape == "circle"

        local showTriangle = false
        if zoneEnabled and zoneShape == "triangle" and zoneOk then
            local root = getRoot(zoneTarget)
            local look = root and root.CFrame.LookVector
            local flat = look and Vector3.new(look.X, 0, look.Z)
            -- Дальность в studs переводится в px по масштабу круга
            local L = math.max(zoneRange, 0) * RADIUS_PX / Size

            if flat and flat.Magnitude > 0.001 and L > 0 then
                flat = flat.Unit

                -- Направление взгляда цели в экранной системе (0 = вверх)
                local a = math.atan2(flat.X, -flat.Z)

                -- Вычитаем поворот камеры, чтобы сектор был относительно экрана
                local camLook = camera.CFrame.LookVector
                local camFlat = Vector3.new(camLook.X, 0, camLook.Z)
                if camFlat.Magnitude > 0.001 then
                    camFlat = camFlat.Unit
                    a = a - math.atan2(camFlat.X, -camFlat.Z)
                end
                a = a + math.rad(zoneRotation)

                local half = math.rad(math.clamp(zoneAngle, 1, 180)) * 0.5
                local mid = dirOf(a)
                local u = dirOf(a - half)   -- левый край
                local v = dirOf(a + half)   -- правый край

                -- Нормали краёв, смотрящие внутрь сектора (проверка по биссектрисе)
                local pu = Vector2.new(-u.Y, u.X)
                if pu:Dot(mid) < 0 then pu = -pu end
                local pv = Vector2.new(-v.Y, v.X)
                if pv:Dot(mid) < 0 then pv = -pv end

                local ax = zoneDir.X * RADIUS_PX
                local ay = -zoneDir.Y * RADIUS_PX
                fillSector(ax, ay, pu, pv, L)

                local eu = u * (L * 0.5)
                edgeL.Position = UDim2.new(0.5, ax + eu.X, 0.5, ay + eu.Y)
                edgeL.Size = UDim2.fromOffset(L, 2)
                edgeL.Rotation = math.deg(math.atan2(u.Y, u.X))

                local ev = v * (L * 0.5)
                edgeR.Position = UDim2.new(0.5, ax + ev.X, 0.5, ay + ev.Y)
                edgeR.Size = UDim2.fromOffset(L, 2)
                edgeR.Rotation = math.deg(math.atan2(v.Y, v.X))

                showTriangle = true
            end
        end
        triHolder.Visible = showTriangle
    end)

    local function playIntro()
        body.BackgroundTransparency = 1
        frameStroke.Transparency = 1
        shadow.ImageTransparency = 1
        depthParts.sheen.BackgroundTransparency = 1
        depthParts.gloss.BackgroundTransparency = 1
        introScale.Scale = 0.9
        local fade = TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        tween(introScale, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
        tween(body, fade, { BackgroundTransparency = tBg() })
        tween(frameStroke, fade, { Transparency = tBorder() })
        tween(shadow, fade, { ImageTransparency = tShadow() })
        tween(depthParts.sheen, fade, { BackgroundTransparency = 0 })
        tween(depthParts.gloss, fade, { BackgroundTransparency = 0 })
        setMaskTransparency(1, nil)
        setMaskTransparency(0, fade)
    end

    local function playOutro(done)
        local ti = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tween(introScale, ti, { Scale = 0.94 })
        tween(body, ti, { BackgroundTransparency = 1 })
        tween(frameStroke, ti, { Transparency = 1 })
        tween(shadow, ti, { ImageTransparency = 1 })
        tween(depthParts.sheen, ti, { BackgroundTransparency = 1 })
        tween(depthParts.gloss, ti, { BackgroundTransparency = 1 })
        setMaskTransparency(1, ti)
        task.delay(0.24, done)
    end

    if enabled then
        playIntro()
    end

    local api = {}
    local visToken = 0

    -- Видимость меняется только через SetParameter({ Visible = ... })
    local function applyVisible(state)
        state = state == true
        visToken = visToken + 1
        local my = visToken
        if state then
            enabled = true
            gui.Enabled = true
            playIntro()
        else
            enabled = false
            triHolder.Visible = false
            zoneHolder.Visible = false
            playOutro(function()
                if my == visToken then gui.Enabled = false end
            end)
        end
    end

    function api:Set(listOrData)
        if type(listOrData) ~= "table" then return end

        local function applyOne(data)
            if not data or not data.id then return end

            local id = data.id
            local old = targetObjects[id]

            local finalData = targetFinal(data)

            if not old then
                targets[id] = finalData
                createTarget(finalData)
                return
            end

            old.data = finalData
            targets[id] = finalData

            tween(old.point, TweenInfo.new(0.15), {
                BackgroundColor3 = finalData.color,
                Size = UDim2.fromOffset(finalData.size, finalData.size),
            })
            tween(old.glow, TweenInfo.new(0.15), { Color = finalData.color })

            setTargetText(old, finalData.text, finalData.color)

            if finalData.visible == false then
                old.point.Visible = false
            end
        end

        if listOrData.id then
            applyOne(listOrData)
        else
            for _, data in ipairs(listOrData) do applyOne(data) end
        end
    end

    function api:RemoveTarget(id)
        targets[id] = nil
        local object = targetObjects[id]
        if object then object.point:Destroy() targetObjects[id] = nil end
    end

    function api:Clear()
        for id, object in pairs(targetObjects) do
            object.point:Destroy()
            targetObjects[id] = nil
            targets[id] = nil
        end
    end

    function api:IsVisible() return enabled end

    function api:SetParameter(tbl)
        if type(tbl) ~= "table" then return end
        local v

        v = pick(tbl, "Visible", "visible")
        if v ~= nil then applyVisible(v == true) end

        v = pick(tbl, "Defaults", "defaults")
        if v ~= nil then mergeTargetDefaults(targetDefaults, v) end

        v = pick(tbl, "Title", "title")
        if v ~= nil then Title = tostring(v) title.Text = Title end

        v = pick(tbl, "Position", "position")
        if v ~= nil then Position = v tween(frame, tinfo, { Position = v }) end

        v = pick(tbl, "Scale", "scale")
        if v ~= nil then Scale = tonumber(v) or Scale tween(scaleObject, tinfo, { Scale = Scale }) end

        -- Size = диаметр, внутри радиус
        v = pick(tbl, "Size", "size")
        if v ~= nil then Size = math.max((tonumber(v) or Size * 2) * 0.5, 0.01) end

        v = pick(tbl, "Range", "range")
        if v ~= nil then Range = math.max(tonumber(v) or Range, 0) end

        v = pick(tbl, "Center", "center")
        if v ~= nil then Center = v end

        v = pick(tbl, "CenterOffset", "centerOffset")
        if v ~= nil then CenterOffset = v or Vector3.zero end

        v = pick(tbl, "Animated", "animated", "Sweep", "sweep")
        if v ~= nil then sweepEnabled = v == true end

        v = pick(tbl, "SweepSpeed", "sweepSpeed")
        if v ~= nil then sweepSpeed = tonumber(v) or sweepSpeed end

        v = pick(tbl, "WorldView", "worldView")
        if v ~= nil then
            worldViewEnabled = v == true
            worldViewContainer.Visible = worldViewEnabled
            gridHolder.Visible = not worldViewEnabled
            lastPartUpdate = 0
        end

        v = pick(tbl, "VisibleZone", "visibleZone")
        if v ~= nil then
            if type(v) == "table" then
                local en = pick(v, "enabled", "Enabled")
                if en ~= nil then zoneEnabled = en == true end
                applyZoneShape(v)
                local col = pick(v, "color", "Color")
                if col ~= nil then zoneColor = col end
                local tgt = pick(v, "target", "Target")
                if tgt ~= nil then zoneTarget = tgt end
                updateVisibleZone()
            elseif type(v) == "boolean" then
                zoneEnabled = v
            end
        end
    end

    function api:SetCustomWindow(tbl)
        if type(tbl) ~= "table" then return end

        local n = pick(tbl, "Background", "background")
        if n then
            local c = pick(n, "color", "Color")
            if c then
                bg.color = c
                tween(body, tinfo, { BackgroundColor3 = c })
                refreshMask()
            end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then bg.transparency = t tween(body, tinfo, { BackgroundTransparency = t }) end
        end

        n = pick(tbl, "Border", "border")
        if n then
            local c = pick(n, "color", "Color")
            if c then borderCfg.color = c end
            local th = pick(n, "thickness", "Thickness")
            if th then borderCfg.thickness = th frameStroke.Thickness = th end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then
                borderCfg.transparency = t
                tween(frameStroke, tinfo, { Transparency = t })
                tween(ringStroke, tinfo, { Transparency = t })
            end
            frameBorderGrad.set(cBorder(), depth)
            ringBorderGrad.set(cBorder(), depth)
        end

        n = pick(tbl, "Corner", "corner")
        if n then
            local r = pick(n, "radius", "Radius")
            if r then cornerCfg.radius = r frameCorner.CornerRadius = UDim.new(0, r) end
        end

        n = pick(tbl, "Title", "title")
        if n then
            local c = pick(n, "color", "Color")
            if c then titleCfg.color = c tween(title, tinfo, { TextColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then titleCfg.transparency = t title.TextTransparency = t end
        end

        n = pick(tbl, "Radar", "radar")
        if n then
            local c = pick(n, "color", "Color")
            if c then radarCfg.color = c tween(radar, tinfo, { BackgroundColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then radarCfg.transparency = t tween(radar, tinfo, { BackgroundTransparency = t }) end
            local sw = pick(n, "sweep", "Sweep")
            if sw ~= nil then sweepEnabled = sw == true end
        end

        n = pick(tbl, "Grid", "grid")
        if n then
            local c = pick(n, "color", "Color")
            if c then
                gridCfg.color = c
                for _, s in ipairs(gridStrokes) do tween(s, tinfo, { Color = c }) end
            end
        end

        n = pick(tbl, "Crosshair", "crosshair")
        if n then
            local c = pick(n, "color", "Color")
            if c then
                crosshairCfg.color = c
                for _, l in ipairs(crossLines) do tween(l, tinfo, { BackgroundColor3 = c }) end
            end
        end

        local accentChanged = false
        n = pick(tbl, "TopbarLine", "topbarLine")
        if n then
            local c = pick(n, "color", "Color")
            if c then topbarLine.color = c accentChanged = true end
        end
        n = pick(tbl, "Accent", "accent")
        if n then
            local c = pick(n, "color", "Color")
            if c then accentCfg.color = c accentChanged = true end
        end
        if accentChanged then
            local ac = accentColor()
            tween(accentBar, tinfo, { BackgroundColor3 = ac })
            tween(abGlow, tinfo, { Color = ac })
            for _, l in ipairs(sweepLines) do tween(l, tinfo, { BackgroundColor3 = ac }) end
        end

        n = pick(tbl, "Shadow", "shadow")
        if n then
            local c = pick(n, "color", "Color")
            if c then shadowCfg.color = c tween(shadow, tinfo, { ImageColor3 = c }) end
            local t = pick(n, "transparency", "Transparency")
            if t ~= nil then shadowCfg.transparency = t tween(shadow, tinfo, { ImageTransparency = t }) end
            local sz = pick(n, "size", "Size")
            if sz then shadowCfg.size = sz Fx.setShadowSize(shadow, sz) end
        end

        n = pick(tbl, "Font", "font")
        if n then
            local f = pick(n, "text", "Text")
            if f then
                fontCfg.text = f
                for _, obj in pairs(targetObjects) do if obj.text then obj.text.Font = f end end
            end
            local tf = pick(n, "title", "Title")
            if tf then fontCfg.title = tf title.Font = tf end
        end

        if pick(tbl, "Depth", "depth") ~= nil then
            depth = Fx.depthStrength(tbl)
            depthParts.update(depth)
            frameBorderGrad.set(cBorder(), depth)
            ringBorderGrad.set(cBorder(), depth)
            refreshMask()
        end
    end
    api.ApplyPreset = api.SetCustomWindow

    function api:Remove()
        RunService:UnbindFromRenderStep(renderName)
        for _, c in ipairs(connections) do c:Disconnect() end
        connections = {}
        for _, ui in pairs(worldUIObjects) do ui:Destroy() end
        worldUIObjects = {}
        worldChosen = {}
        partCache = {}
        maskRows = {}
        gui:Destroy()
    end

    return api
end


--====================================================================
--  Presets
--====================================================================
local Presets = {}

function Presets.Make(accent, deep, opts)
    opts = opts or {}
    local glass = opts.transparency or 0.3
    return {
        Background = { color = deep, transparency = glass },
        Topbar     = { color = deep:Lerp(accent, 0.12), transparency = math.clamp(glass + 0.07, 0, 1) },
        TopbarLine = { color = accent },
        Accent     = { color = accent },
        Title      = { color = WHITE:Lerp(accent, 0.12) },
        Border     = { color = accent, thickness = 1, transparency = 0.25 },
        Corner     = { radius = 12 },
        Shadow     = { color = accent, transparency = 0.72, size = 30 },
        LineToggle = { color = deep:Lerp(accent, 0.2), textColor = WHITE:Lerp(accent, 0.2) },
        Scrollbar  = { color = accent },
        LineText   = { color = Color3.fromRGB(218, 224, 240):Lerp(accent, 0.08) },
        Radar      = { color = deep:Lerp(BLACK, 0.3), transparency = glass * 0.6 },
        Grid       = { color = accent:Lerp(deep, 0.55) },
        Crosshair  = { color = accent:Lerp(deep, 0.6) },
        Padding    = { value = 9 },
        Depth      = { strength = 1 },
    }
end

Presets.Blue  = Presets.Make(Color3.fromRGB(56, 128, 255), Color3.fromRGB(8, 12, 26))
Presets.Green = Presets.Make(Color3.fromRGB(46, 230, 130), Color3.fromRGB(6, 20, 15))
Presets.Red   = Presets.Make(Color3.fromRGB(255, 66, 84),  Color3.fromRGB(24, 8, 12))

Presets.Default = {
    Background = {color = Color3.fromRGB(14, 17, 26),   transparency = 0.08},
    Topbar     = {color = Color3.fromRGB(22, 26, 38),   transparency = 0.2},
    TopbarLine = {color = Color3.fromRGB(70, 140, 255)},
    Accent     = {color = Color3.fromRGB(70, 140, 255)},
    Title      = {color = Color3.fromRGB(245, 247, 255)},
    Border     = {color = Color3.fromRGB(70, 85, 125), thickness = 1, transparency = 0.2},
    Corner     = {radius = 10},
    Shadow     = {color = Color3.fromRGB(0, 0, 0), transparency = 0.55, size = 30},
    LineToggle = {color = Color3.fromRGB(40, 46, 66), textColor = Color3.fromRGB(215, 220, 235)},
    Scrollbar  = {color = Color3.fromRGB(70, 140, 255)},
    LineText   = {color = Color3.fromRGB(235, 238, 248)},
    Font       = {title = Enum.Font.GothamSemibold, text = Enum.Font.GothamMedium},
    Radar      = {color = Color3.fromRGB(6, 8, 14), transparency = 0.1},
    Grid       = {color = Color3.fromRGB(70, 80, 105)},
    Crosshair  = {color = Color3.fromRGB(60, 68, 90)},
    Padding    = {value = 8},
    Depth      = {strength = 1},
}

return {
    createInfoGui  = createInfoGui,
    createInfoText = createInfoText,
    createRadar    = createRadar,
    Presets        = Presets,
}
