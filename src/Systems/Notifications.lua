-- ExiumHub UI Library | Systems/Notifications.lua
-- Animated toast notifications with types, progress bars, hover-to-pause, and action buttons

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")

local Notifications = {}
Notifications.__index = Notifications

function Notifications.new(screenGui, side, connMgr)
    local self = setmetatable({
        _gui = screenGui,
        _side = (side == "Left") and "Left" or "Right",
        _connMgr = connMgr,
        _active = {},
    }, Notifications)

    local isLeft = (self._side == "Left")
    self._holder = Utility.Create("Frame", {
        Name = "ExiumNotifications",
        Size = UDim2.new(0, 330, 1, -28),
        Position = isLeft and UDim2.new(0, 16, 0, 14) or UDim2.new(1, -346, 0, 14),
        BackgroundTransparency = 1,
        ZIndex = 120,
        Parent = screenGui,
    })

    Utility.ListLayout(
        self._holder,
        10,
        Enum.FillDirection.Vertical,
        isLeft and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right,
        Enum.VerticalAlignment.Bottom,
        Enum.SortOrder.LayoutOrder
    )

    return self
end

function Notifications:SetSide(side)
    self._side = (side == "Left") and "Left" or "Right"
    local isLeft = (self._side == "Left")
    self._holder.Position = isLeft and UDim2.new(0, 16, 0, 14) or UDim2.new(1, -346, 0, 14)
    local layout = self._holder:FindFirstChildOfClass("UIListLayout")
    if layout then
        layout.HorizontalAlignment = isLeft and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
    end
end

local TYPE_META = {
    Info = { Token = "Accent", Icon = "info" },
    Success = { Token = "Success", Icon = "check" },
    Warning = { Token = "Warning", Icon = "alert-triangle" },
    Error = { Token = "Danger", Icon = "x" },
    Danger = { Token = "Danger", Icon = "x" },
}

function Notifications:Notify(arg1, arg2)
    local cfg = {}
    if type(arg1) == "table" then
        cfg = arg1
    else
        cfg = {
            Title = "ExiumHub",
            Description = tostring(arg1 or ""),
            Time = tonumber(arg2) or 4,
        }
    end

    local title = tostring(cfg.Title or "ExiumHub")
    local desc = tostring(cfg.Description or cfg.Content or cfg.Text or "")
    local duration = tonumber(cfg.Time or cfg.Duration) or 4.5
    local kind = cfg.Type or "Info"
    local meta = TYPE_META[kind] or TYPE_META.Info
    local accentColor = Themes.GetColor(meta.Token)
    local iconInput = cfg.Icon or meta.Icon
    local buttons = cfg.Buttons

    Utility.PlaySound("Notify", 0.18)

    -- Wrapper for smooth slide animation without fighting UIListLayout
    local wrapper = Utility.Create("Frame", {
        Name = "ToastWrapper",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ClipsDescendants = false,
        ZIndex = 121,
        Parent = self._holder,
    })

    local isLeft = (self._side == "Left")
    local card = Utility.Create("Frame", {
        Name = "ToastCard",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0, isLeft and -40 or 40, 0, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 122,
        Parent = wrapper,
    })
    Themes.Register(card, {
        BackgroundColor3 = "SurfaceElevated",
    })
    Utility.Corner(card, 10)
    local cardStroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.35)
    Themes.Register(cardStroke, { Color = "Border" })

    -- Left vertical status glow bar
    local bar = Utility.Create("Frame", {
        Name = "StatusBar",
        Size = UDim2.new(0, 3, 1, -14),
        Position = UDim2.new(0, 0, 0, 7),
        BackgroundColor3 = accentColor,
        BorderSizePixel = 0,
        ZIndex = 124,
        Parent = card,
    })
    Utility.Corner(bar, 3)

    -- Content container
    local body = Utility.Create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 123,
        Parent = card,
    })
    Utility.Padding(body, 10, 12, 13, 14)
    Utility.ListLayout(body, 6)

    -- Header row (icon + title + close btn)
    local header = Utility.Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        ZIndex = 124,
        Parent = body,
    })

    local iconBadge = Utility.Create("Frame", {
        Size = UDim2.fromOffset(20, 20),
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundColor3 = accentColor,
        BackgroundTransparency = 0.82,
        ZIndex = 124,
        Parent = header,
    })
    Utility.Corner(iconBadge, 6)
    local iconInst = Icons.Create(iconBadge, iconInput, 12, accentColor, 125)
    if iconInst then
        iconInst.Position = UDim2.fromScale(0.5, 0.5)
        iconInst.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -46, 1, 0),
        Position = UDim2.new(0, 28, 0, 0),
        BackgroundTransparency = 1,
        Text = title,
        Font = Themes.FontBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 124,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    local closeBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.new(1, -18, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Text = "✕",
        Font = Themes.FontBold,
        TextSize = 11,
        ZIndex = 125,
        Parent = header,
    })
    Themes.Register(closeBtn, { TextColor3 = "TextDim" })

    if desc ~= "" then
        local descLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = desc,
            Font = Themes.Font,
            TextSize = 12,
            TextWrapped = true,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 124,
            Parent = body,
        })
        Themes.Register(descLbl, { TextColor3 = "TextMuted" })
    end

    -- Optional interactive action buttons inside toast
    local dismissed = false
    local dismiss

    if type(buttons) == "table" and #buttons > 0 then
        local btnRow = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            ZIndex = 124,
            Parent = body,
        })
        Utility.ListLayout(btnRow, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)
        for _, bCfg in ipairs(buttons) do
            local isPrimary = (bCfg.Style == "Primary")
            local b = Utility.Create("TextButton", {
                Size = UDim2.new(0, 0, 0, 24),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = isPrimary and accentColor or Themes.GetColor("SurfaceHover"),
                Text = tostring(bCfg.Text or "Action"),
                TextColor3 = Themes.GetColor("Text"),
                Font = Themes.FontBold,
                TextSize = 11,
                AutoButtonColor = false,
                ZIndex = 125,
                Parent = btnRow,
            })
            Utility.Corner(b, 6)
            Utility.Padding(b, 0, 10, 0, 10)
            b.MouseButton1Click:Connect(function()
                if type(bCfg.Callback) == "function" then
                    task.spawn(bCfg.Callback)
                end
                if bCfg.Dismiss ~= false then
                    dismiss()
                end
            end)
        end
    end

    -- Progress bar at bottom
    local progTrack = Utility.Create("Frame", {
        Name = "ProgressTrack",
        Size = UDim2.new(1, 0, 0, 2),
        Position = UDim2.new(0, 0, 1, -2),
        BackgroundTransparency = 0.85,
        BackgroundColor3 = Themes.GetColor("Border"),
        BorderSizePixel = 0,
        ZIndex = 125,
        Parent = card,
    })
    local progFill = Utility.Create("Frame", {
        Name = "ProgressFill",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = accentColor,
        BorderSizePixel = 0,
        ZIndex = 126,
        Parent = progTrack,
    })

    dismiss = function()
        if dismissed then return end
        dismissed = true
        Utility.Tween(card, 0.22, {
            Position = UDim2.new(0, isLeft and -40 or 40, 0, 0),
            BackgroundTransparency = 1,
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        Utility.Tween(cardStroke, 0.2, { Transparency = 1 })
        task.delay(0.24, function()
            if wrapper and wrapper.Parent then
                wrapper:Destroy()
            end
        end)
    end

    closeBtn.MouseButton1Click:Connect(dismiss)

    -- Hover to pause countdown
    local hovered = false
    card.MouseEnter:Connect(function()
        hovered = true
        Utility.Tween(cardStroke, 0.15, { Transparency = 0.05 })
    end)
    card.MouseLeave:Connect(function()
        hovered = false
        Utility.Tween(cardStroke, 0.15, { Transparency = 0.35 })
    end)

    -- Slide in
    local targetAlpha = Themes.Current.Glass and 0.14 or 0.04
    Utility.Tween(card, 0.28, {
        Position = UDim2.new(0, 0, 0, 0),
        BackgroundTransparency = targetAlpha,
    })

    -- Countdown loop
    if duration > 0 then
        task.spawn(function()
            local remaining = duration
            local last = os.clock()
            while remaining > 0 and not dismissed and card and card.Parent do
                local now = os.clock()
                local dt = now - last
                last = now
                if not hovered then
                    remaining = math.max(0, remaining - dt)
                    progFill.Size = UDim2.new(remaining / duration, 0, 1, 0)
                end
                task.wait(0.03)
            end
            if not dismissed then
                dismiss()
            end
        end)
    else
        progTrack.Visible = false
    end

    return {
        Dismiss = dismiss,
        Frame = card,
    }
end

function Notifications:ClearAll()
    for _, child in ipairs(self._holder:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end
end

return Notifications
