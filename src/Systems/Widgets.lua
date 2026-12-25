-- ExiumHub UI Library | Systems/Widgets.lua
-- Draggable, theme-synced floating mini HUD widgets with automatic position persistence

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local UIState = __exium_require("Core/UIState")

local Widgets = {}

function Widgets.Create(library, cfg)
    cfg = cfg or {}
    local id = tostring(cfg.Id or cfg.Title or ("Widget_" .. tostring(math.random(1000, 9999))))
    local title = tostring(cfg.Title or "Widget")
    local width = tonumber(cfg.Width) or 206
    local visible = (cfg.Visible ~= false)
    local closable = (cfg.Closable ~= false)

    -- Restore persisted screen position if saved
    local savedWidgets = UIState.Get("Widgets", {})
    local savedPos = (type(savedWidgets) == "table") and savedWidgets[id] or nil
    local initPos = cfg.Position or UDim2.fromOffset(16, 130)
    if type(savedPos) == "table" and tonumber(savedPos.X) and tonumber(savedPos.Y) then
        local vp = Utility.GetViewportSize()
        local cx = math.clamp(tonumber(savedPos.X), 4, math.max(4, vp.X - width - 4))
        local cy = math.clamp(tonumber(savedPos.Y), 4, math.max(4, vp.Y - 60))
        initPos = UDim2.fromOffset(math.floor(cx), math.floor(cy))
    end

    local card = Utility.Create("Frame", {
        Name = "ExiumWidget_" .. id,
        Size = UDim2.new(0, width, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = initPos,
        BackgroundTransparency = 0.08,
        Visible = visible,
        ClipsDescendants = true,
        ZIndex = 112,
        Parent = library._gui,
    })
    Themes.Register(card, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return cur.Glass and 0.22 or 0.06 end,
    })
    Utility.Corner(card, 10)
    local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.28)
    Themes.Register(stroke, { Color = "Border" })

    -- Top inset glowing accent bar
    local topBar = Utility.Create("Frame", {
        Size = UDim2.new(1, -20, 0, 2),
        Position = UDim2.new(0, 10, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 114,
        Parent = card,
    })
    Themes.Register(topBar, { BackgroundColor3 = "Accent" })
    Utility.Corner(topBar, 2)
    local tg = Utility.Gradient(topBar, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)
    Themes.RegisterCallback(function(cur)
        if tg and tg.Parent then
            tg.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cur.Accent),
                ColorSequenceKeypoint.new(1, cur.AccentSecondary),
            })
        end
    end)

    -- Header (drag handle)
    local header = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        ZIndex = 113,
        Parent = card,
    })

    local tx = 10
    if cfg.Icon then
        local ic = Icons.Create(header, cfg.Icon, 12, Themes.GetColor("Accent"), 114)
        if ic then
            ic.Position = UDim2.new(0, 10, 0.5, 1)
            ic.AnchorPoint = Vector2.new(0, 0.5)
            Themes.Register(ic, { ImageColor3 = "Accent" })
            tx = 27
        end
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -(tx + 24), 1, 0),
        Position = UDim2.new(0, tx, 0, 1),
        BackgroundTransparency = 1,
        Text = string.upper(title),
        Font = Themes.FontBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 114,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

    if closable then
        local xBtn = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(18, 18),
            Position = UDim2.new(1, -8, 0.5, 1),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 115,
            Parent = header,
        })
        local xIc = Icons.Create(xBtn, "x", 11, Themes.GetColor("TextDim"), 116)
        if xIc then
            xIc.Position = UDim2.fromScale(0.5, 0.5)
            xIc.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        xBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            card.Visible = false
            if type(cfg.OnClose) == "function" then
                task.spawn(cfg.OnClose)
            end
        end)
    end

    local sep = Utility.Create("Frame", {
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 0, 30),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.55,
        ZIndex = 113,
        Parent = card,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    local body = Utility.Create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 31),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 113,
        Parent = card,
    })
    Utility.Padding(body, 6, 10, 9, 10)
    Utility.ListLayout(body, 5)

    -- Dragging + automatic position persistence
    Utility.MakeDraggable(header, card, library._connMgr, function(newPos)
        local map = UIState.Get("Widgets", {})
        if type(map) ~= "table" then map = {} end
        map[id] = { X = newPos.X.Offset, Y = newPos.Y.Offset }
        UIState.Set("Widgets", map)
    end)

    local widget = {
        Id = id,
        Frame = card,
        Body = body,
    }

    function widget:SetVisible(v)
        card.Visible = (v == true)
        return self
    end

    function widget:SetTitle(s)
        titleLbl.Text = string.upper(tostring(s or ""))
        return self
    end

    function widget:AddMetric(label, value, colorToken)
        local row = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            ZIndex = 114,
            Parent = body,
        })
        local kLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.55, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = tostring(label or "Metric"),
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 115,
            Parent = row,
        })
        Themes.Register(kLbl, { TextColor3 = "TextMuted" })

        local vLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.45, 0, 1, 0),
            Position = UDim2.new(0.55, 0, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(value or "--"),
            Font = Themes.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 115,
            Parent = row,
        })
        Themes.Register(vLbl, { TextColor3 = colorToken or "Text" })

        local mObj = { Row = row }
        function mObj:SetValue(newVal, newToken)
            vLbl.Text = tostring(newVal or "")
            if newToken then
                vLbl.TextColor3 = Themes.GetColor(newToken)
            end
            return self
        end
        return mObj
    end

    function widget:AddBar(label, pct, colorToken)
        local wrap = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundTransparency = 1,
            ZIndex = 114,
            Parent = body,
        })
        local kLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.6, 0, 0, 14),
            BackgroundTransparency = 1,
            Text = tostring(label or "Progress"),
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 115,
            Parent = wrap,
        })
        Themes.Register(kLbl, { TextColor3 = "TextMuted" })

        local pLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.4, 0, 0, 14),
            Position = UDim2.new(0.6, 0, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(math.floor(math.clamp(pct or 0, 0, 1) * 100)) .. "%",
            Font = Themes.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 115,
            Parent = wrap,
        })
        Themes.Register(pLbl, { TextColor3 = colorToken or "Accent" })

        local trk = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 5),
            Position = UDim2.new(0, 0, 0, 17),
            ClipsDescendants = true,
            ZIndex = 115,
            Parent = wrap,
        })
        Themes.Register(trk, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(trk, 3)

        local fill = Utility.Create("Frame", {
            Size = UDim2.new(math.clamp(pct or 0, 0, 1), 0, 1, 0),
            ZIndex = 116,
            Parent = trk,
        })
        Themes.Register(fill, { BackgroundColor3 = colorToken or "Accent" })
        Utility.Corner(fill, 3)

        local bObj = { Frame = wrap }
        function bObj:SetValue(newPct, customText)
            local p = math.clamp(tonumber(newPct) or 0, 0, 1)
            Utility.Tween(fill, 0.2, { Size = UDim2.new(p, 0, 1, 0) })
            pLbl.Text = customText or (tostring(math.floor(p * 100 + 0.5)) .. "%")
            return self
        end
        return bObj
    end

    function widget:Destroy()
        if card and card.Parent then card:Destroy() end
    end

    return widget
end

return Widgets
