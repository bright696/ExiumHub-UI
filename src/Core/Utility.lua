-- ExiumHub UI Library | Core/Utility.lua
-- Instance builder, tweens, signals, Liquid Glass optics, dragging, resizing, color & key helpers

local Services = __exium_require("Core/Services")
local TweenService = Services.TweenService
local UserInputService = Services.UserInputService
local TextService = Services.TextService
local Workspace = Services.Workspace

local Utility = {}

-- ============================================================================
-- SIGNAL IMPLEMENTATION
-- ============================================================================
local Signal = {}
Signal.__index = Signal

function Signal.new()
    return setmetatable({ _listeners = {} }, Signal)
end

function Signal:Connect(fn)
    if type(fn) ~= "function" then
        return { Connected = false, Disconnect = function() end }
    end
    local entry = { fn = fn, Connected = true }
    table.insert(self._listeners, entry)
    function entry:Disconnect()
        if not entry.Connected then return end
        entry.Connected = false
        for i = #self._listeners, 1, -1 do
            if self._listeners[i] == entry then
                table.remove(self._listeners, i)
                break
            end
        end
    end
    return entry
end

function Signal:Once(fn)
    local conn
    conn = self:Connect(function(...)
        if conn then conn:Disconnect() end
        fn(...)
    end)
    return conn
end

function Signal:Fire(...)
    local snapshot = table.clone(self._listeners)
    for _, entry in ipairs(snapshot) do
        if entry.Connected then
            task.spawn(entry.fn, ...)
        end
    end
end

function Signal:DisconnectAll()
    for _, entry in ipairs(self._listeners) do
        entry.Connected = false
    end
    table.clear(self._listeners)
end

Utility.Signal = Signal

-- ============================================================================
-- CONNECTION MANAGER (Zero-leak unload)
-- ============================================================================
local ConnectionManager = {}
ConnectionManager.__index = ConnectionManager

function ConnectionManager.new()
    return setmetatable({ _conns = {} }, ConnectionManager)
end

function ConnectionManager:Add(conn)
    if conn then
        table.insert(self._conns, conn)
    end
    return conn
end

function ConnectionManager:DisconnectAll()
    for _, c in ipairs(self._conns) do
        if c then
            pcall(function()
                if c.Connected ~= false and type(c.Disconnect) == "function" then
                    c:Disconnect()
                end
            end)
        end
    end
    table.clear(self._conns)
end

Utility.ConnectionManager = ConnectionManager

-- ============================================================================
-- INSTANCE BUILDER
-- ============================================================================
function Utility.Create(className, props, children)
    local inst = Instance.new(className)
    local parent = nil
    if props then
        for k, v in pairs(props) do
            if k == "Parent" then
                parent = v
            else
                pcall(function()
                    inst[k] = v
                end)
            end
        end
    end
    if children then
        for _, child in ipairs(children) do
            if child then
                child.Parent = inst
            end
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

function Utility.Corner(parent, radius)
    return Utility.Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
        Parent = parent,
    })
end

function Utility.Stroke(parent, color, thickness, transparency, mode)
    return Utility.Create("UIStroke", {
        Color = color or Color3.fromRGB(148, 163, 184),
        Thickness = thickness or 1,
        Transparency = transparency or 0.85,
        ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

function Utility.Padding(parent, top, right, bottom, left)
    if right == nil then
        right, bottom, left = top, top, top
    elseif bottom == nil then
        bottom = top
        left = right
    end
    return Utility.Create("UIPadding", {
        PaddingTop = UDim.new(0, top or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingBottom = UDim.new(0, bottom or 0),
        PaddingLeft = UDim.new(0, left or 0),
        Parent = parent,
    })
end

function Utility.ListLayout(parent, padding, direction, hAlign, vAlign, sortOrder)
    return Utility.Create("UIListLayout", {
        Padding = UDim.new(0, padding or 6),
        FillDirection = direction or Enum.FillDirection.Vertical,
        HorizontalAlignment = hAlign or Enum.HorizontalAlignment.Left,
        VerticalAlignment = vAlign or Enum.VerticalAlignment.Top,
        SortOrder = sortOrder or Enum.SortOrder.LayoutOrder,
        Parent = parent,
    })
end

function Utility.Gradient(parent, colorA, colorB, rotation)
    return Utility.Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, colorA),
            ColorSequenceKeypoint.new(1, colorB),
        }),
        Rotation = rotation or 45,
        Parent = parent,
    })
end

-- ============================================================================
-- TRUE LIQUID GLASS OPTICS (ExiumHub Signature)
-- ============================================================================
function Utility.ApplyLiquidOptics(frame, radius, enabled)
    local outerStroke = frame:FindFirstChild("ExiumLiquidRim")
    if not outerStroke then
        outerStroke = Utility.Create("UIStroke", {
            Name = "ExiumLiquidRim",
            Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1.35,
            Transparency = 0.42,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Enabled = enabled == true,
            Parent = frame,
        })
        Utility.Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(0.25, Color3.fromRGB(165, 215, 255)),
                ColorSequenceKeypoint.new(0.50, Color3.fromRGB(185, 165, 255)),
                ColorSequenceKeypoint.new(0.75, Color3.fromRGB(130, 235, 245)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
            }),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.08),
                NumberSequenceKeypoint.new(0.35, 0.52),
                NumberSequenceKeypoint.new(0.5, 0.72),
                NumberSequenceKeypoint.new(0.65, 0.52),
                NumberSequenceKeypoint.new(1, 0.12),
            }),
            Rotation = 32,
            Parent = outerStroke,
        })
    else
        outerStroke.Enabled = enabled == true
    end

    local innerLens = frame:FindFirstChild("ExiumInnerMeniscus")
    if not innerLens then
        innerLens = Utility.Create("Frame", {
            Name = "ExiumInnerMeniscus",
            Size = UDim2.new(1, -2, 1, -2),
            Position = UDim2.new(0, 1, 0, 1),
            BackgroundTransparency = 1,
            Visible = enabled == true,
            ZIndex = frame.ZIndex + 1,
            Parent = frame,
        })
        Utility.Corner(innerLens, math.max((radius or 12) - 1, 4))
        local innerStroke = Utility.Create("UIStroke", {
            Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1,
            Transparency = 0.48,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Parent = innerLens,
        })
        Utility.Create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.14),
                NumberSequenceKeypoint.new(0.35, 0.76),
                NumberSequenceKeypoint.new(0.8, 0.95),
                NumberSequenceKeypoint.new(1, 0.62),
            }),
            Rotation = 90,
            Parent = innerStroke,
        })
    else
        innerLens.Visible = enabled == true
    end

    return outerStroke, innerLens
end

-- ============================================================================
-- SMOOTH TWEEN ENGINE (Cancels conflicting tweens + respects PerformanceMode)
-- ============================================================================
local activeTweens = setmetatable({}, { __mode = "k" })
Utility.PerformanceMode = false

function Utility.Tween(obj, duration, props, style, direction)
    if not obj then return nil end
    if Utility.PerformanceMode or duration <= 0 then
        for k, v in pairs(props) do
            pcall(function() obj[k] = v end)
        end
        return nil
    end
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quint,
        direction or Enum.EasingDirection.Out
    )
    local ok, tw = pcall(function()
        return TweenService:Create(obj, info, props)
    end)
    if not ok or not tw then return nil end
    activeTweens[obj] = tw
    tw:Play()
    return tw
end

-- ============================================================================
-- DRAGGABLE & RESIZABLE CONTROLLERS (Mouse + Touch)
-- ============================================================================
function Utility.GetViewportSize()
    local cam = Workspace.CurrentCamera
    if cam then
        return cam.ViewportSize
    end
    return Vector2.new(1920, 1080)
end

function Utility.MakeDraggable(handle, target, connMgr, onMoved)
    local dragging = false
    local dragInput = nil
    local dragStart = nil
    local startAbsX = 0
    local startAbsY = 0

    local function update(input)
        local delta = input.Position - dragStart
        local vp = Utility.GetViewportSize()
        local absSize = target.AbsoluteSize
        local rawX = startAbsX + delta.X
        local rawY = startAbsY + delta.Y

        -- Small floating widgets (like mobile pill/watermark) stay fully inside viewport;
        -- large windows keep at least 80px horizontal and header vertically reachable.
        local minX, maxX, minY, maxY
        if absSize.X <= 260 and absSize.Y <= 120 then
            minX = 4
            maxX = math.max(4, vp.X - absSize.X - 4)
            minY = 4
            maxY = math.max(4, vp.Y - absSize.Y - 4)
        else
            minX = -absSize.X + 90
            maxX = vp.X - 90
            minY = 4
            maxY = vp.Y - 48
        end

        local clampedX = math.clamp(rawX, minX, maxX)
        local clampedY = math.clamp(rawY, minY, maxY)
        target.Position = UDim2.fromOffset(math.floor(clampedX + 0.5), math.floor(clampedY + 0.5))
        if onMoved then onMoved(target.Position) end
    end

    local c1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            local vp = Utility.GetViewportSize()
            local pos = target.Position
            -- Convert any Scale + Offset position cleanly to screen pixel coordinates
            startAbsX = pos.X.Scale * vp.X + pos.X.Offset
            startAbsY = pos.Y.Scale * vp.Y + pos.Y.Offset
            dragInput = input
            local endedConn
            endedConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    if endedConn then endedConn:Disconnect() end
                end
            end)
        end
    end)

    local c2 = handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    local c3 = UserInputService.InputChanged:Connect(function(input)
        if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input)
        end
    end)

    if connMgr then
        connMgr:Add(c1)
        connMgr:Add(c2)
        connMgr:Add(c3)
    end
end

function Utility.MakeResizable(handle, target, minSize, maxSize, connMgr, onResized)
    local resizing = false
    local startMouse = nil
    local startSize = nil

    local c1 = handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            resizing = true
            startMouse = input.Position
            startSize = target.AbsoluteSize
            local endConn
            endConn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    resizing = false
                    if endConn then endConn:Disconnect() end
                end
            end)
        end
    end)

    local c2 = UserInputService.InputChanged:Connect(function(input)
        if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startMouse
            local vp = Utility.GetViewportSize()
            local maxW = (maxSize and maxSize.X) or math.min(1100, vp.X - 40)
            local maxH = (maxSize and maxSize.Y) or math.min(820, vp.Y - 40)
            local newW = math.clamp(startSize.X + delta.X, minSize.X, maxW)
            local newH = math.clamp(startSize.Y + delta.Y, minSize.Y, maxH)
            target.Size = UDim2.fromOffset(math.floor(newW), math.floor(newH))
            if onResized then onResized(newW, newH) end
        end
    end)

    if connMgr then
        connMgr:Add(c1)
        connMgr:Add(c2)
    end
end

-- ============================================================================
-- MATH, COLOR, TEXT & KEY HELPERS
-- ============================================================================
function Utility.Round(num, decimals)
    decimals = decimals or 0
    local mult = 10 ^ decimals
    return math.floor(num * mult + 0.5) / mult
end

function Utility.FormatNumber(num, decimals)
    decimals = decimals or 0
    if decimals <= 0 then
        return tostring(math.floor(num + 0.5))
    end
    return string.format("%." .. tostring(decimals) .. "f", num)
end

function Utility.ColorToHex(c)
    return string.format(
        "#%02X%02X%02X",
        math.clamp(math.floor(c.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(c.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(c.B * 255 + 0.5), 0, 255)
    )
end

function Utility.HexToColor(hex)
    if type(hex) ~= "string" then return nil end
    local clean = hex:gsub("#", ""):gsub("%s+", "")
    if #clean == 3 then
        clean = clean:sub(1, 1):rep(2) .. clean:sub(2, 2):rep(2) .. clean:sub(3, 3):rep(2)
    end
    if #clean ~= 6 then return nil end
    local r = tonumber(clean:sub(1, 2), 16)
    local g = tonumber(clean:sub(3, 4), 16)
    local b = tonumber(clean:sub(5, 6), 16)
    if not (r and g and b) then return nil end
    return Color3.fromRGB(r, g, b)
end

function Utility.Darken(color, amount)
    local h, s, v = color:ToHSV()
    return Color3.fromHSV(h, s, math.clamp(v * (1 - amount), 0, 1))
end

function Utility.Lighten(color, amount)
    return color:Lerp(Color3.fromRGB(255, 255, 255), math.clamp(amount, 0, 1))
end

function Utility.GetTextBounds(text, font, textSize, maxWidth)
    local ok, bounds = pcall(function()
        return TextService:GetTextSize(
            tostring(text or ""),
            textSize or 13,
            font or Enum.Font.GothamMedium,
            Vector2.new(maxWidth or 10000, 10000)
        )
    end)
    if ok and bounds then
        return bounds
    end
    return Vector2.new(#tostring(text or "") * (textSize or 13) * 0.55, (textSize or 13) + 4)
end

local KEY_DISPLAY_MAP = {
    LeftShift = "LShift",
    RightShift = "RShift",
    LeftControl = "LCtrl",
    RightControl = "RCtrl",
    LeftAlt = "LAlt",
    RightAlt = "RAlt",
    MouseButton1 = "MB1",
    MouseButton2 = "MB2",
    MouseButton3 = "MB3",
    Return = "Enter",
    Backspace = "Bksp",
    Escape = "Esc",
    Space = "Space",
    Unknown = "None",
}

function Utility.NormalizeKeyName(key)
    if key == nil or key == "" or key == "None" then
        return "None"
    end
    if typeof(key) == "EnumItem" then
        if key.EnumType == Enum.UserInputType then
            if key == Enum.UserInputType.MouseButton1 then return "MB1" end
            if key == Enum.UserInputType.MouseButton2 then return "MB2" end
            if key == Enum.UserInputType.MouseButton3 then return "MB3" end
        end
        return key.Name
    end
    local str = tostring(key)
    if str == "MouseButton1" then return "MB1" end
    if str == "MouseButton2" then return "MB2" end
    if str == "MouseButton3" then return "MB3" end
    return str
end

function Utility.DisplayKeyName(keyName)
    local norm = Utility.NormalizeKeyName(keyName)
    return KEY_DISPLAY_MAP[norm] or norm
end

function Utility.InputMatchesKey(input, keyName)
    if not keyName or keyName == "None" or keyName == "" then
        return false
    end
    local norm = Utility.NormalizeKeyName(keyName)
    if norm == "MB1" then
        return input.UserInputType == Enum.UserInputType.MouseButton1
    elseif norm == "MB2" then
        return input.UserInputType == Enum.UserInputType.MouseButton2
    elseif norm == "MB3" then
        return input.UserInputType == Enum.UserInputType.MouseButton3
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        return input.KeyCode.Name == norm
    end
    return false
end

-- ============================================================================
-- OPTIONAL SUBTLE UI SOUNDS (Multi-Profile & Adjustable Volume)
-- ============================================================================
Utility.SoundEnabled = false
Utility.SoundProfile = "Soft" -- "Soft" | "Mechanical" | "Glass" | "Retro"
Utility.SoundVolume = 0.35
Utility.SoundProfiles = { "Soft", "Mechanical", "Glass", "Retro" }

local SOUND_PRESETS = {
    Soft = {
        Click  = { Id = "rbxassetid://6895079853", Speed = 1.00, Mult = 0.85 },
        Toggle = { Id = "rbxassetid://6895079853", Speed = 1.18, Mult = 0.90 },
        Notify = { Id = "rbxassetid://4590662766", Speed = 1.00, Mult = 0.95 },
        Hover  = { Id = "rbxassetid://6895079853", Speed = 1.42, Mult = 0.30 },
    },
    Mechanical = {
        Click  = { Id = "rbxassetid://421058925",  Speed = 1.15, Mult = 0.95 },
        Toggle = { Id = "rbxassetid://421058925",  Speed = 1.35, Mult = 1.00 },
        Notify = { Id = "rbxassetid://4590662766", Speed = 1.08, Mult = 0.95 },
        Hover  = { Id = "rbxassetid://6895079853", Speed = 1.65, Mult = 0.25 },
    },
    Glass = {
        Click  = { Id = "rbxassetid://6895079853", Speed = 1.72, Mult = 0.80 },
        Toggle = { Id = "rbxassetid://6895079853", Speed = 1.95, Mult = 0.85 },
        Notify = { Id = "rbxassetid://4590662766", Speed = 1.28, Mult = 0.90 },
        Hover  = { Id = "rbxassetid://6895079853", Speed = 2.15, Mult = 0.24 },
    },
    Retro = {
        Click  = { Id = "rbxassetid://6895079853", Speed = 0.76, Mult = 0.90 },
        Toggle = { Id = "rbxassetid://6895079853", Speed = 0.92, Mult = 0.95 },
        Notify = { Id = "rbxassetid://4590662766", Speed = 0.84, Mult = 0.95 },
        Hover  = { Id = "rbxassetid://6895079853", Speed = 1.08, Mult = 0.28 },
    },
}

function Utility.SetSoundProfile(profile)
    local p = tostring(profile or "Soft")
    if SOUND_PRESETS[p] then
        Utility.SoundProfile = p
        return true
    end
    return false
end

function Utility.SetSoundVolume(vol)
    Utility.SoundVolume = math.clamp(tonumber(vol) or 0.35, 0.05, 1.0)
end

function Utility.PlaySound(kind, volumeOverride, forcePlay)
    if not Utility.SoundEnabled and not forcePlay then return end
    local preset = SOUND_PRESETS[Utility.SoundProfile] or SOUND_PRESETS.Soft
    local cfg = preset[kind] or preset.Click
    if not cfg then return end
    local finalVol = volumeOverride or math.clamp((Utility.SoundVolume or 0.35) * (cfg.Mult or 1), 0.02, 1.5)
    task.spawn(function()
        local ok, s = pcall(function()
            local sound = Instance.new("Sound")
            sound.SoundId = cfg.Id
            sound.Volume = finalVol
            sound.PlaybackSpeed = cfg.Speed or 1.0
            sound.Parent = Services.SoundService
            sound:Play()
            return sound
        end)
        if ok and s then
            task.delay(1.5, function()
                if s and s.Parent then s:Destroy() end
            end)
        end
    end)
end

-- ============================================================================
-- RICH TEXT ESCAPING
-- ============================================================================
function Utility.EscapeRichText(str)
    return tostring(str or "")
        :gsub("&", "&amp;")
        :gsub("<", "&lt;")
        :gsub(">", "&gt;")
end

return Utility
