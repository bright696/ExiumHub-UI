-- ExiumHub UI Library | Systems/Splash.lua
-- Animated ExiumHub loading / splash screen with progress bar, glow, and step labels

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")

local Splash = {}

function Splash.Show(library, cfg)
    cfg = cfg or {}
    local title = tostring(cfg.Title or "ExiumHub")
    local subtitle = tostring(cfg.Subtitle or "Loading UI Framework...")
    local duration = tonumber(cfg.Duration) or 1.65
    local manual = (cfg.Manual == true)
    local steps = cfg.Steps or {
        "Initializing ExiumHub Core...",
        "Loading Themes & Lucide Icons...",
        "Preparing Components & HUD...",
        "Ready!",
    }

    local backdrop = Utility.Create("Frame", {
        Name = "ExiumSplash",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        ZIndex = 190,
        Parent = library._gui,
    })

    -- Soft outer drop shadow
    local shadow = Utility.Create("ImageLabel", {
        Name = "DropShadow",
        Size = UDim2.fromOffset(396, 224),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6014261993",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.5,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = 191,
        Parent = backdrop,
    })

    local card = Utility.Create("Frame", {
        Name = "SplashCard",
        Size = UDim2.fromOffset(348, 174),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        ClipsDescendants = true,
        ZIndex = 192,
        Parent = backdrop,
    })
    Themes.Register(card, { BackgroundColor3 = "Background" })
    Utility.Corner(card, 14)
    local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(stroke, { Color = "Border" })
    local scale = Utility.Create("UIScale", { Scale = 0.88, Parent = card })

    -- Top inset glowing accent ridge
    local topGlow = Utility.Create("Frame", {
        Size = UDim2.new(1, -28, 0, 2),
        Position = UDim2.new(0, 14, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 194,
        Parent = card,
    })
    Themes.Register(topGlow, { BackgroundColor3 = "Accent" })
    Utility.Corner(topGlow, 2)
    local tgGrad = Utility.Gradient(topGlow, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)
    tgGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.12, 0),
        NumberSequenceKeypoint.new(0.88, 0),
        NumberSequenceKeypoint.new(1, 1),
    })

    -- Ambient top radial sheen
    local ambient = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 76),
        BackgroundColor3 = Themes.GetColor("Accent"),
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 192,
        Parent = card,
    })
    Utility.Corner(ambient, 14)
    local ambGrad = Utility.Create("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = ambient,
    })

    -- Centered Brand Emblem
    local logo = Utility.Create("Frame", {
        Size = UDim2.fromOffset(44, 44),
        Position = UDim2.new(0.5, 0, 0, 22),
        AnchorPoint = Vector2.new(0.5, 0),
        ZIndex = 194,
        Parent = card,
    })
    Themes.Register(logo, { BackgroundColor3 = "Accent" })
    Utility.Corner(logo, 11)
    Utility.Gradient(logo, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)
    local ic = Icons.Create(logo, cfg.Icon or "terminal", 22, Color3.fromRGB(255, 255, 255), 195)
    if ic then
        ic.Position = UDim2.fromScale(0.5, 0.5)
        ic.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -32, 0, 20),
        Position = UDim2.new(0, 16, 0, 74),
        BackgroundTransparency = 1,
        Text = title,
        Font = Themes.FontBold,
        TextSize = 16,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 194,
        Parent = card,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    local statusLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -32, 0, 15),
        Position = UDim2.new(0, 16, 0, 96),
        BackgroundTransparency = 1,
        Text = subtitle,
        Font = Themes.Font,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 194,
        Parent = card,
    })
    Themes.Register(statusLbl, { TextColor3 = "TextMuted" })

    -- Animated Progress Bar
    local track = Utility.Create("Frame", {
        Size = UDim2.new(1, -48, 0, 6),
        Position = UDim2.new(0.5, 0, 1, -28),
        AnchorPoint = Vector2.new(0.5, 0),
        ClipsDescendants = true,
        ZIndex = 194,
        Parent = card,
    })
    Themes.Register(track, { BackgroundColor3 = "InputBackground" })
    Utility.Corner(track, 3)

    local fill = Utility.Create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        ZIndex = 195,
        Parent = track,
    })
    Themes.Register(fill, { BackgroundColor3 = "Accent" })
    Utility.Corner(fill, 3)
    Utility.Gradient(fill, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)

    -- Animate in
    Utility.Tween(backdrop, 0.22, { BackgroundTransparency = 0.45 })
    Utility.Tween(scale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    local closed = false
    local obj = {}

    function obj:SetProgress(pct, text)
        if closed then return end
        local p = math.clamp(tonumber(pct) or 0, 0, 1)
        Utility.Tween(fill, 0.24, { Size = UDim2.new(p, 0, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        if text then
            statusLbl.Text = tostring(text)
        end
    end

    function obj:Close()
        if closed then return end
        closed = true
        Utility.Tween(backdrop, 0.24, { BackgroundTransparency = 1 })
        Utility.Tween(shadow, 0.2, { ImageTransparency = 1 })
        Utility.Tween(scale, 0.24, { Scale = 0.90 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.26, function()
            if backdrop and backdrop.Parent then
                backdrop:Destroy()
            end
        end)
    end

    if not manual then
        local stepCount = math.max(#steps, 1)
        local stepDelay = duration / stepCount
        for i, label in ipairs(steps) do
            if closed or library.Unloaded then break end
            obj:SetProgress(i / stepCount, label)
            task.wait(stepDelay)
        end
        task.wait(0.18)
        obj:Close()
        task.wait(0.22)
    end

    return obj
end

return Splash
