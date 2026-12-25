-- ExiumHub UI Library | Components/Containers.lua
-- Window, Sidebar, Tabs, Left/Right/Full Groupboxes, Tabboxes, Live Search, Liquid Glass & Blur

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")
local UIState = __exium_require("Core/UIState")
local Elements = __exium_require("Components/Elements")

local Players = Services.Players
local Lighting = Services.Lighting

local Containers = {}

-- ============================================================================
-- GROUPBOX (Elevated Card with Icon, Collapsible Header, Automatic Layout)
-- ============================================================================
local function createGroupbox(parentColumn, name, iconInput, ctx)
    local card = Utility.Create("Frame", {
        Name = "Groupbox_" .. tostring(name),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ClipsDescendants = true,
        ZIndex = 6,
        Parent = parentColumn,
    })
    Themes.Register(card, {
        BackgroundColor3 = "SurfaceElevated",
        BackgroundTransparency = function(cur)
            if cur.Glass then return cur.CardTransparency or 0.28 end
            if ctx.Window and ctx.Window._hasBgImage then return 0.34 end
            return cur.CardTransparency or 0
        end,
    })
    Utility.Corner(card, 10)
    local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.42)
    Themes.Register(stroke, { Color = "Border" })

    -- Header bar
    local header = Utility.Create("TextButton", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 7,
        Parent = card,
    })

    local titleX = 12
    local starBtn = nil
    local starIcon = nil
    local isCardFavorited = false

    -- Left Star Pin Button on every Groupbox card header!
    if ctx.Window and not ctx.NoFavoriteStar then
        starBtn = Utility.Create("TextButton", {
            Name = "FavoriteStarBtn",
            Size = UDim2.fromOffset(22, 22),
            Position = UDim2.new(0, 8, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 9,
            Parent = header,
        })
        Utility.Corner(starBtn, 6)
        Themes.Register(starBtn, { BackgroundColor3 = "SurfaceHover" })

        starIcon = Icons.Create(starBtn, "star", 13, Themes.GetColor("TextDim"), 10)
        if starIcon then
            starIcon.Position = UDim2.fromScale(0.5, 0.5)
            starIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        if ctx.Library and ctx.Library._tooltip then
            ctx.Library._tooltip:Bind(starBtn, function()
                return isCardFavorited and Locale.T("UnpinFromFavorites") or Locale.T("PinToFavorites")
            end)
        end
        titleX = 33
    end

    if iconInput then
        local ic = Icons.Create(header, iconInput, 14, Themes.GetColor("Accent"), 8)
        if ic then
            ic.Position = UDim2.new(0, titleX, 0.5, 0)
            ic.AnchorPoint = Vector2.new(0, 0.5)
            Themes.Register(ic, ic:IsA("ImageLabel") and { ImageColor3 = "Accent" } or { TextColor3 = "Accent" })
            titleX = titleX + 20
        end
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -(titleX + 28), 1, 0),
        Position = UDim2.new(0, titleX, 0, 0),
        BackgroundTransparency = 1,
        Text = tostring(name or "Section"),
        Font = Themes.FontBold,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 8,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    local chevron = Icons.Create(header, "chevron-down", 14, Themes.GetColor("TextDim"), 8)
    if chevron then
        chevron.Position = UDim2.new(1, -18, 0.5, 0)
        chevron.AnchorPoint = Vector2.new(0.5, 0.5)
        Themes.Register(chevron, { ImageColor3 = "TextDim" })
    end

    local sep = Utility.Create("Frame", {
        Size = UDim2.new(1, -20, 0, 1),
        Position = UDim2.new(0, 10, 0, 34),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.55,
        ZIndex = 7,
        Parent = card,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    -- Content frame inside card (card itself clips & tweens height so card + text move 100% in sync)
    local content = Utility.Create("Frame", {
        Name = "Content",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 35),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 7,
        Parent = card,
    })
    Utility.Padding(content, 8, 11, 11, 11)
    local contentLayout = Utility.ListLayout(content, 6)

    local HEADER_HEIGHT = 34
    local collapsed = false
    local animToken = 0

    local function applyCollapse(state, animate)
        collapsed = (state == true)
        animToken += 1
        local myToken = animToken

        if chevron then
            Utility.Tween(chevron, animate and 0.24 or 0, { Rotation = collapsed and -90 or 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end

        if not animate then
            if collapsed then
                card.AutomaticSize = Enum.AutomaticSize.None
                card.Size = UDim2.new(1, 0, 0, HEADER_HEIGHT)
                sep.BackgroundTransparency = 1
            else
                card.Size = UDim2.new(1, 0, 0, 0)
                card.AutomaticSize = Enum.AutomaticSize.Y
                sep.BackgroundTransparency = 0.55
            end
            return
        end

        if collapsed then
            local curCardH = math.max(card.AbsoluteSize.Y, HEADER_HEIGHT + contentLayout.AbsoluteContentSize.Y + 20)
            card.AutomaticSize = Enum.AutomaticSize.None
            card.Size = UDim2.new(1, 0, 0, curCardH)
            Utility.Tween(sep, 0.2, { BackgroundTransparency = 1 })
            Utility.Tween(card, 0.26, { Size = UDim2.new(1, 0, 0, HEADER_HEIGHT) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        else
            local startH = math.max(card.AbsoluteSize.Y, HEADER_HEIGHT)
            local targetH = 35 + math.max(content.AbsoluteSize.Y, contentLayout.AbsoluteContentSize.Y + 19)
            card.AutomaticSize = Enum.AutomaticSize.None
            card.Size = UDim2.new(1, 0, 0, startH)
            Utility.Tween(sep, 0.22, { BackgroundTransparency = 0.55 })
            local tw = Utility.Tween(card, 0.28, { Size = UDim2.new(1, 0, 0, targetH) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            if tw then
                tw.Completed:Connect(function()
                    if animToken == myToken and not collapsed then
                        card.Size = UDim2.new(1, 0, 0, 0)
                        card.AutomaticSize = Enum.AutomaticSize.Y
                    end
                end)
            end
        end
    end

    header.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        applyCollapse(not collapsed, true)
    end)

    local groupbox = {
        Name = tostring(name or "Section"),
        Holder = card,
        Content = content,
        _origParent = parentColumn,
        _origLayoutOrder = card.LayoutOrder,
        _isFullWidth = (parentColumn.Name == "FullSlot"),
    }

    local function setStarVisual(pinned)
        isCardFavorited = (pinned == true)
        if starIcon then
            local col = isCardFavorited and Color3.fromRGB(250, 204, 21) or Themes.GetColor("TextDim")
            Utility.Tween(starIcon, 0.16, { ImageColor3 = col })
        end
    end
    groupbox._setStarVisual = setStarVisual

    Themes.RegisterCallback(function()
        if starIcon and starIcon.Parent and not isCardFavorited then
            starIcon.ImageColor3 = Themes.GetColor("TextDim")
        end
    end)

    if starBtn then
        starBtn.MouseEnter:Connect(function()
            Utility.Tween(starBtn, 0.12, { BackgroundTransparency = 0.45 })
            if starIcon and not isCardFavorited then
                Utility.Tween(starIcon, 0.12, { ImageColor3 = Color3.fromRGB(250, 204, 21) })
            end
        end)
        starBtn.MouseLeave:Connect(function()
            Utility.Tween(starBtn, 0.12, { BackgroundTransparency = 1 })
            if starIcon and not isCardFavorited then
                Utility.Tween(starIcon, 0.12, { ImageColor3 = Themes.GetColor("TextDim") })
            end
        end)
        starBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            if ctx.Window and ctx.Window.ToggleFavoriteCard then
                ctx.Window:ToggleFavoriteCard(groupbox)
            end
        end)
    end

    if ctx.Window and ctx.Window._checkAutoStarCard then
        task.defer(function()
            ctx.Window:_checkAutoStarCard(groupbox)
        end)
    end

    local subCtx = {
        Library = ctx.Library,
        Window = ctx.Window,
        Tab = ctx.Tab,
        Groupbox = groupbox,
    }
    Elements.Attach(groupbox, content, subCtx)

    function groupbox:SetCollapsed(b, animate)
        applyCollapse(b == true, animate ~= false)
        return self
    end

    function groupbox:SetVisible(v)
        card.Visible = (v == true)
        return self
    end

    return groupbox
end

-- ============================================================================
-- TABBOX (Nested Sub-Tabbed Card inside Left / Right Column)
-- ============================================================================
local function createTabbox(parentColumn, title, ctx)
    local card = Utility.Create("Frame", {
        Name = "Tabbox_" .. tostring(title or "Tabs"),
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ZIndex = 6,
        Parent = parentColumn,
    })
    Themes.Register(card, {
        BackgroundColor3 = "SurfaceElevated",
        BackgroundTransparency = function(cur)
            if cur.Glass then return cur.CardTransparency or 0.28 end
            if ctx.Window and ctx.Window._hasBgImage then return 0.34 end
            return cur.CardTransparency or 0
        end,
    })
    Utility.Corner(card, 10)
    local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.42)
    Themes.Register(stroke, { Color = "Border" })

    local tabBar = Utility.Create("Frame", {
        Name = "SubTabBar",
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        ZIndex = 7,
        Parent = card,
    })
    Utility.Padding(tabBar, 4, 6, 4, 6)
    Utility.ListLayout(tabBar, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    local sep = Utility.Create("Frame", {
        Size = UDim2.new(1, -20, 0, 1),
        Position = UDim2.new(0, 10, 0, 34),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.55,
        ZIndex = 7,
        Parent = card,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    local bodyHolder = Utility.Create("Frame", {
        Name = "SubTabBody",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 35),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 7,
        Parent = card,
    })

    local tabbox = {
        Holder = card,
        _tabs = {},
        _active = nil,
    }

    local function selectSubTab(sub)
        tabbox._active = sub
        for _, t in ipairs(tabbox._tabs) do
            local isSel = (t == sub)
            t.Content.Visible = isSel
            Utility.Tween(t.Button, 0.14, {
                BackgroundTransparency = isSel and 0.82 or 1,
            })
            t.Button.BackgroundColor3 = Themes.GetColor("Accent")
            t.Button.TextColor3 = isSel and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
            t.Button.Font = isSel and Themes.FontBold or Themes.Font
        end
    end

    function tabbox:AddTab(subName)
        local btn = Utility.Create("TextButton", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = tostring(subName or "Tab"),
            Font = Themes.Font,
            TextSize = 12,
            AutoButtonColor = false,
            ZIndex = 8,
            Parent = tabBar,
        })
        Utility.Corner(btn, 6)
        Utility.Padding(btn, 0, 10, 0, 10)

        local content = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 7,
            Parent = bodyHolder,
        })
        Utility.Padding(content, 8, 11, 11, 11)
        Utility.ListLayout(content, 6)

        local sub = {
            Name = tostring(subName or "Tab"),
            Button = btn,
            Content = content,
        }
        Elements.Attach(sub, content, {
            Library = ctx.Library,
            Window = ctx.Window,
            Tab = ctx.Tab,
            Groupbox = sub,
        })

        btn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            selectSubTab(sub)
        end)

        table.insert(self._tabs, sub)
        if #self._tabs == 1 then
            selectSubTab(sub)
        end
        return sub
    end

    return tabbox
end

-- ============================================================================
-- WINDOW (ExiumHub Signature Chrome + Sidebar + Search + Profile + Resize)
-- ============================================================================
function Containers.CreateWindow(library, opts)
    opts = opts or {}
    local title = tostring(opts.Title or "ExiumHub")
    local footer = tostring(opts.Footer or opts.Subtitle or "ExiumHub UI • Online")
    local winSize = opts.Size or UDim2.fromOffset(720, 490)
    if typeof(winSize) ~= "UDim2" then
        winSize = UDim2.fromOffset(720, 490)
    end
    local sidebarWidth = tonumber(opts.SidebarWidth) or 178
    local fadeTime = tonumber(opts.MenuFadeTime) or 0.22
    local autoShow = (opts.AutoShow ~= false)
    local center = (opts.Center ~= false)
    local resizable = (opts.Resizable ~= false)
    local showProfile = (opts.ShowProfile ~= false)
    local showSearch = (opts.ShowSearch ~= false)
    local acrylicBlur = (opts.AcrylicBlur == true)

    if opts.NotifySide and library._notifications then
        library._notifications:SetSide(opts.NotifySide)
    end
    if opts.GlassMode == true then
        Themes.Apply("Exium Liquid Glass")
    elseif type(opts.Theme) == "string" then
        Themes.Apply(opts.Theme)
    end

    local vp = Utility.GetViewportSize()
    local persistState = (opts.PersistState ~= false)

    -- Restore saved window size & position if Auto-Layout Persistence is enabled
    local savedSize = persistState and UIState.Get("WindowSize", nil) or nil
    local savedPos = persistState and UIState.Get("WindowPos", nil) or nil

    local rawW = (type(savedSize) == "table" and tonumber(savedSize.W)) or winSize.X.Offset
    local rawH = (type(savedSize) == "table" and tonumber(savedSize.H)) or winSize.Y.Offset
    local clampedW = math.clamp(math.floor(rawW), 520, math.max(vp.X - 32, 520))
    local clampedH = math.clamp(math.floor(rawH), 360, math.max(vp.Y - 40, 360))

    local initPos = opts.Position
    if type(savedPos) == "table" and tonumber(savedPos.X) and tonumber(savedPos.Y) then
        local px = math.clamp(tonumber(savedPos.X), 4, math.max(4, vp.X - 100))
        local py = math.clamp(tonumber(savedPos.Y), 4, math.max(4, vp.Y - 60))
        initPos = UDim2.fromOffset(math.floor(px), math.floor(py))
    elseif typeof(initPos) ~= "UDim2" then
        if center then
            initPos = UDim2.fromOffset(math.floor((vp.X - clampedW) / 2), math.floor((vp.Y - clampedH) / 2))
        else
            initPos = UDim2.fromOffset(120, 80)
        end
    end

    -- Restore persisted AnimationStyle, PerformanceMode & Language
    local savedAnim = persistState and UIState.Get("AnimationStyle", nil) or nil
    local savedPerf = persistState and UIState.Get("PerformanceMode", nil) or nil
    local savedLang = persistState and UIState.Get("Language", nil) or nil
    if type(savedLang) == "string" and savedLang ~= "" then
        Locale.SetLanguage(savedLang)
    end
    if savedPerf == true then
        Utility.PerformanceMode = true
    end

    -- Soft Outer Drop Shadow (automatically synced with main Position, Size, and Visible)
    local dropShadow = Utility.Create("ImageLabel", {
        Name = "ExiumWindowShadow",
        Size = UDim2.fromOffset(clampedW + 46, clampedH + 46),
        Position = UDim2.fromOffset(initPos.X.Offset - 23, initPos.Y.Offset - 23),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6014261993",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.48,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        Visible = autoShow and (not Utility.PerformanceMode),
        ZIndex = 1,
        Parent = library._gui,
    })

    -- Main Window Frame (True 14px rounded corners)
    local main = Utility.Create("Frame", {
        Name = "ExiumWindow",
        Size = UDim2.fromOffset(clampedW, clampedH),
        Position = initPos,
        ClipsDescendants = true,
        Visible = autoShow,
        ZIndex = 2,
        Parent = library._gui,
    })
    Themes.Register(main, {
        BackgroundColor3 = "Background",
        BackgroundTransparency = function(cur) return cur.WindowTransparency or 0 end,
    })
    Utility.Corner(main, 14)

    -- Custom Background Image Layer inside main (supports rbxassetid://, numeric ID, or direct https:// URL!)
    local hasBgImage = false
    local bgImage = Utility.Create("ImageLabel", {
        Name = "ExiumBackgroundImage",
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = "",
        ImageTransparency = 0.72,
        ScaleType = Enum.ScaleType.Stretch,
        Visible = false,
        ZIndex = 2,
        Parent = main,
    })
    Utility.Corner(bgImage, 14)

    -- Animated Background Effects Layer (6+ Pure-Native Effects: Aurora, Particles, Starfield, Snow, Matrix Rain, Grid Pulse)
    local bgEffectsLayer = Utility.Create("Frame", {
        Name = "ExiumBackgroundEffects",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 2,
        Parent = main,
    })
    Utility.Corner(bgEffectsLayer, 14)

    -- 1. AURORA (100% Native Concentric Circular Glow Orbs — zero external images, NEVER square!)
    local auroraGroup = Utility.Create("Frame", {
        Name = "AuroraGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    local function makeCircularAuroraOrb(outerDiam, colorToken, initPos)
        local rootOrb = Utility.Create("Frame", {
            Size = UDim2.fromOffset(outerDiam, outerDiam),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = initPos,
            BackgroundTransparency = 1,
            ZIndex = 2,
            Parent = auroraGroup,
        })
        local rings = {
            { Scale = 1.00, Trans = 0.955 },
            { Scale = 0.78, Trans = 0.935 },
            { Scale = 0.56, Trans = 0.915 },
            { Scale = 0.34, Trans = 0.895 },
        }
        for _, r in ipairs(rings) do
            local circle = Utility.Create("Frame", {
                Size = UDim2.fromScale(r.Scale, r.Scale),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = r.Trans,
                BorderSizePixel = 0,
                ZIndex = 2,
                Parent = rootOrb,
            })
            Utility.Corner(circle, 999)
            Themes.Register(circle, { BackgroundColor3 = colorToken })
        end
        return rootOrb
    end
    local orb1 = makeCircularAuroraOrb(340, "Accent", UDim2.fromScale(0.28, 0.34))
    local orb2 = makeCircularAuroraOrb(290, "AccentSecondary", UDim2.fromScale(0.74, 0.68))

    -- 2. PARTICLES (Upward Floating Glowing Motes)
    local particlesGroup = Utility.Create("Frame", {
        Name = "ParticlesGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    local particles = {}
    for pIdx = 1, 22 do
        local sz = (pIdx % 3 == 0) and 5 or ((pIdx % 2 == 0) and 4 or 3)
        local token = (pIdx % 3 == 0) and "AccentSecondary" or ((pIdx % 2 == 0) and "Accent" or "Text")
        local px = ((pIdx * 37) % 94 + 3) / 100
        local py = ((pIdx * 53) % 96 + 2) / 100
        local dot = Utility.Create("Frame", {
            Size = UDim2.fromOffset(sz, sz),
            Position = UDim2.fromScale(px, py),
            BackgroundTransparency = 0.45 + ((pIdx % 4) * 0.09),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = particlesGroup,
        })
        Utility.Corner(dot, 99)
        Themes.Register(dot, { BackgroundColor3 = token })
        table.insert(particles, {
            Frame = dot,
            X = px,
            Y = py,
            SpeedY = 0.018 + ((pIdx % 5) * 0.006),
            SwayAmp = 0.012 + ((pIdx % 3) * 0.006),
            Phase = pIdx * 0.85,
        })
    end

    -- 3. STARFIELD (Twinkling Deep-Space Stars)
    local starfieldGroup = Utility.Create("Frame", {
        Name = "StarfieldGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    local stars = {}
    for sIdx = 1, 28 do
        local sz = (sIdx % 4 == 0) and 4 or ((sIdx % 2 == 0) and 3 or 2)
        local token = (sIdx % 5 == 0) and "Accent" or ((sIdx % 7 == 0) and "AccentSecondary" or "Text")
        local sx = ((sIdx * 43 + 11) % 94 + 3) / 100
        local sy = ((sIdx * 29 + 7) % 94 + 3) / 100
        local st = Utility.Create("Frame", {
            Size = UDim2.fromOffset(sz, sz),
            Position = UDim2.fromScale(sx, sy),
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = starfieldGroup,
        })
        Utility.Corner(st, 99)
        Themes.Register(st, { BackgroundColor3 = token })
        table.insert(stars, {
            Frame = st,
            Speed = 1.2 + ((sIdx % 5) * 0.45),
            Phase = sIdx * 1.13,
        })
    end

    -- 4. SNOW (Soft Drifting Falling Snowflakes)
    local snowGroup = Utility.Create("Frame", {
        Name = "SnowGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    local snowflakes = {}
    for fIdx = 1, 24 do
        local sz = (fIdx % 3 == 0) and 5 or ((fIdx % 2 == 0) and 4 or 3)
        local fx = ((fIdx * 41 + 5) % 94 + 3) / 100
        local fy = ((fIdx * 61) % 96 + 2) / 100
        local fl = Utility.Create("Frame", {
            Size = UDim2.fromOffset(sz, sz),
            Position = UDim2.fromScale(fx, fy),
            BackgroundColor3 = Color3.fromRGB(235, 244, 255),
            BackgroundTransparency = 0.35 + ((fIdx % 4) * 0.12),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = snowGroup,
        })
        Utility.Corner(fl, 99)
        table.insert(snowflakes, {
            Frame = fl,
            X = fx,
            Y = fy,
            SpeedY = 0.032 + ((fIdx % 5) * 0.010),
            SwayAmp = 0.020 + ((fIdx % 3) * 0.008),
            Phase = fIdx * 0.72,
        })
    end

    -- 5. MATRIX RAIN (Sleek Vertical Neon Falling Streaks)
    local rainGroup = Utility.Create("Frame", {
        Name = "MatrixRainGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    local rainDrops = {}
    for rIdx = 1, 16 do
        local rx = ((rIdx * 6.0) + ((rIdx % 3) * 1.4)) / 100
        local ry = ((rIdx * 37) % 100) / 100
        local len = 36 + ((rIdx % 4) * 18)
        local bar = Utility.Create("Frame", {
            Size = UDim2.fromOffset(2, len),
            Position = UDim2.fromScale(math.clamp(rx, 0.03, 0.97), ry),
            BackgroundTransparency = 0.42,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = rainGroup,
        })
        Utility.Corner(bar, 2)
        Themes.Register(bar, { BackgroundColor3 = (rIdx % 3 == 0) and "AccentSecondary" or "Accent" })
        Utility.Create("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.75, 0.35),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Parent = bar,
        })
        table.insert(rainDrops, {
            Frame = bar,
            X = math.clamp(rx, 0.03, 0.97),
            Y = ry,
            SpeedY = 0.14 + ((rIdx % 5) * 0.045),
        })
    end

    -- 6. GRID PULSE (Subtle Tech Grid + Smooth Accent Scanner Sweep)
    local gridGroup = Utility.Create("Frame", {
        Name = "GridPulseGroup",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = bgEffectsLayer,
    })
    for gx = 1, 11 do
        local vLine = Utility.Create("Frame", {
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.fromScale(gx / 12, 0),
            BackgroundTransparency = 0.92,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = gridGroup,
        })
        Themes.Register(vLine, { BackgroundColor3 = "Border" })
    end
    for gy = 1, 7 do
        local hLine = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromScale(0, gy / 8),
            BackgroundTransparency = 0.92,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = gridGroup,
        })
        Themes.Register(hLine, { BackgroundColor3 = "Border" })
    end
    local gridSweep = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 72),
        Position = UDim2.fromScale(0, 0),
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = gridGroup,
    })
    Themes.Register(gridSweep, { BackgroundColor3 = "Accent" })
    Utility.Create("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.5, 0.25),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = gridSweep,
    })

    local function syncShadow()
        if not dropShadow or not dropShadow.Parent then return end
        dropShadow.Size = UDim2.new(main.Size.X.Scale, main.Size.X.Offset + 46, main.Size.Y.Scale, main.Size.Y.Offset + 46)
        dropShadow.Position = UDim2.new(main.Position.X.Scale, main.Position.X.Offset - 23, main.Position.Y.Scale, main.Position.Y.Offset - 23)
        dropShadow.Visible = main.Visible and (not Utility.PerformanceMode)
    end
    library._connMgr:Add(main:GetPropertyChangedSignal("Size"):Connect(syncShadow))
    library._connMgr:Add(main:GetPropertyChangedSignal("Position"):Connect(syncShadow))
    library._connMgr:Add(main:GetPropertyChangedSignal("Visible"):Connect(syncShadow))

    local mainStroke = Utility.Stroke(main, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(mainStroke, { Color = "Border" })

    -- Subtle Ambient Top Glow (ExiumHub signature indigo/blue atmospheric sheen)
    local ambientGlow = Utility.Create("Frame", {
        Name = "AmbientGlow",
        Size = UDim2.new(1, 0, 0, 120),
        Position = UDim2.new(0, 0, 0, 50),
        BackgroundTransparency = 0.90,
        BorderSizePixel = 0,
        Visible = not Utility.PerformanceMode,
        ZIndex = 2,
        Parent = main,
    })
    Themes.Register(ambientGlow, {
        BackgroundColor3 = "Accent",
        BackgroundTransparency = function(cur) return cur.Glass and 0.84 or 0.91 end,
    })
    local ambientGrad = Utility.Create("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.15),
            NumberSequenceKeypoint.new(0.55, 0.72),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = ambientGlow,
    })

    -- Liquid Glass Double-Bevel Optics (Auto-activates in Liquid Glass theme!)
    local function syncGlassOptics(cur)
        local isGlass = (cur.Glass == true)
        Utility.ApplyLiquidOptics(main, 14, isGlass)
        mainStroke.Enabled = not isGlass
    end
    Themes.RegisterCallback(syncGlassOptics)

    -- Subtle Top Brand Glow Line (Inset cleanly inside 14px rounded corners)
    local topGlow = Utility.Create("Frame", {
        Name = "TopAccentGlow",
        Size = UDim2.new(1, -28, 0, 2),
        Position = UDim2.new(0, 14, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 10,
        Parent = main,
    })
    Themes.Register(topGlow, { BackgroundColor3 = "Accent" })
    Utility.Corner(topGlow, 2)
    local topGrad = Utility.Gradient(topGlow, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)
    topGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.10, 0),
        NumberSequenceKeypoint.new(0.90, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    Themes.RegisterCallback(function(cur)
        if topGrad and topGrad.Parent then
            topGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cur.Accent),
                ColorSequenceKeypoint.new(1, cur.AccentSecondary),
            })
        end
    end)

    -- Optional BlurEffect in Lighting when open
    local blurEffect = nil
    local function setBlur(on)
        if not acrylicBlur then return end
        if on then
            if not blurEffect or not blurEffect.Parent then
                blurEffect = Utility.Create("BlurEffect", {
                    Name = "ExiumHubBlur",
                    Size = 0,
                    Parent = Lighting,
                })
            end
            Utility.Tween(blurEffect, 0.25, { Size = 10 })
        elseif blurEffect and blurEffect.Parent then
            Utility.Tween(blurEffect, 0.2, { Size = 0 })
        end
    end

    -- ========================================================================
    -- HEADER BAR (50px, top corners rounded 14px to match main window!)
    -- ========================================================================
    local header = Utility.Create("Frame", {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 50),
        Position = UDim2.new(0, 0, 0, 0),
        ZIndex = 5,
        Parent = main,
    })
    Themes.Register(header, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur)
            if hasBgImage then return 1 end
            return cur.Glass and 0.32 or 0
        end,
    })
    Utility.Corner(header, 14)

    -- Flat bottom mask so header meets body cleanly while top corners stay rounded (hidden when minimized)
    local headerBottomMask = Utility.Create("Frame", {
        Name = "HeaderBottomMask",
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 1, -14),
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = header,
    })
    Themes.Register(headerBottomMask, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return (cur.Glass or hasBgImage) and 1 or 0 end,
    })

    local headerBorder = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.5,
        ZIndex = 6,
        Parent = header,
    })
    Themes.Register(headerBorder, { BackgroundColor3 = "Border" })

    -- Brand Icon Badge (ExiumHub Indigo->Blue Gradient Box)
    local logoBox = Utility.Create("Frame", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.new(0, 12, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        ZIndex = 6,
        Parent = header,
    })
    Themes.Register(logoBox, { BackgroundColor3 = "Accent" })
    Utility.Corner(logoBox, 8)
    local logoGrad = Utility.Gradient(logoBox, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)
    Themes.RegisterCallback(function(cur)
        if logoGrad and logoGrad.Parent then
            logoGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cur.Accent),
                ColorSequenceKeypoint.new(1, cur.AccentSecondary),
            })
        end
    end)

    local logoIcon = Icons.Create(logoBox, opts.Icon or "terminal", 16, Color3.fromRGB(255, 255, 255), 7)
    if logoIcon then
        logoIcon.Position = UDim2.fromScale(0.5, 0.5)
        logoIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(0, 220, 0, 17),
        Position = UDim2.new(0, 50, 0, 7),
        BackgroundTransparency = 1,
        Text = title,
        Font = Themes.FontBold,
        TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    -- Live pulse dot + footer subtitle
    local statusDot = Utility.Create("Frame", {
        Size = UDim2.fromOffset(6, 6),
        Position = UDim2.new(0, 51, 0, 29),
        BackgroundColor3 = Themes.GetColor("Success"),
        ZIndex = 6,
        Parent = header,
    })
    Utility.Corner(statusDot, 3)

    local footerLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(0, 220, 0, 14),
        Position = UDim2.new(0, 62, 0, 25),
        BackgroundTransparency = 1,
        Text = footer,
        Font = Themes.Font,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
        Parent = header,
    })
    Themes.Register(footerLbl, { TextColor3 = "TextMuted" })

    -- Right Header Controls: Search Box + Sidebar Toggle + Notif Bell + Cmd Palette + Minimize + Close
    local controlsRight = Utility.Create("Frame", {
        Size = UDim2.new(0, 385, 1, 0),
        Position = UDim2.new(1, -10, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        ZIndex = 6,
        Parent = header,
    })
    Utility.ListLayout(controlsRight, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local searchInput = nil
    local searchWrapRef = nil
    if showSearch then
        local searchWrap = Utility.Create("Frame", {
            Size = UDim2.fromOffset(156, 28),
            LayoutOrder = 1,
            ZIndex = 6,
            Parent = controlsRight,
        })
        searchWrapRef = searchWrap
        Themes.Register(searchWrap, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(searchWrap, 7)
        local sStroke = Utility.Stroke(searchWrap, Themes.GetColor("Border"), 1, 0.4)
        Themes.Register(sStroke, { Color = "Border" })

        local sIcon = Icons.Create(searchWrap, "search", 12, Themes.GetColor("TextDim"), 7)
        if sIcon then
            sIcon.Position = UDim2.new(0, 8, 0.5, 0)
            sIcon.AnchorPoint = Vector2.new(0, 0.5)
        end

        searchInput = Utility.Create("TextBox", {
            Size = UDim2.new(1, -30, 1, 0),
            Position = UDim2.new(0, 24, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            PlaceholderText = Locale.T("SearchPlaceholder"),
            Font = Themes.Font,
            TextSize = 11,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
            Parent = searchWrap,
        })
        Themes.Register(searchInput, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
        Locale.Register(searchInput, "SearchPlaceholder", "PlaceholderText")
        searchInput.Focused:Connect(function()
            Utility.Tween(sStroke, 0.14, { Color = Themes.GetColor("Accent"), Transparency = 0.1 })
        end)
        searchInput.FocusLost:Connect(function()
            Utility.Tween(sStroke, 0.14, { Color = Themes.GetColor("Border"), Transparency = 0.4 })
        end)
    end

    local function makeChromeBtn(iconName, order, hoverColorToken, tooltipText, onClick)
        local b = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(26, 26),
            LayoutOrder = order,
            BackgroundTransparency = 0.65,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 6,
            Parent = controlsRight,
        })
        Themes.Register(b, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(b, 6)

        local ic = Icons.Create(b, iconName, 13, Themes.GetColor("TextMuted"), 7)
        if ic then
            ic.Position = UDim2.fromScale(0.5, 0.5)
            ic.AnchorPoint = Vector2.new(0.5, 0.5)
            Themes.Register(ic, { ImageColor3 = "TextMuted" })
        end

        b.MouseEnter:Connect(function()
            Utility.Tween(b, 0.14, {
                BackgroundTransparency = 0.1,
                BackgroundColor3 = Themes.GetColor(hoverColorToken or "SurfaceHover"),
            })
            if ic then
                Utility.Tween(ic, 0.14, { ImageColor3 = Color3.fromRGB(255, 255, 255) })
            end
        end)
        b.MouseLeave:Connect(function()
            Utility.Tween(b, 0.14, {
                BackgroundTransparency = 0.65,
                BackgroundColor3 = Themes.GetColor("SurfaceHover"),
            })
            if ic then
                Utility.Tween(ic, 0.14, { ImageColor3 = Themes.GetColor("TextMuted") })
            end
        end)
        b.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            onClick()
        end)
        if tooltipText and library._tooltip then
            library._tooltip:Bind(b, tooltipText)
        end
        return b
    end

    -- ========================================================================
    -- BODY AREA: LEFT SIDEBAR + RIGHT TAB PAGES
    -- ========================================================================
    local body = Utility.Create("Frame", {
        Name = "Body",
        Size = UDim2.new(1, 0, 1, -50),
        Position = UDim2.new(0, 0, 0, 50),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = main,
    })

    local sidebar = Utility.Create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, sidebarWidth, 1, 0),
        ZIndex = 4,
        Parent = body,
    })
    Themes.Register(sidebar, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur)
            if hasBgImage then return 1 end
            return cur.Glass and 0.35 or 0
        end,
    })
    Utility.Corner(sidebar, 14)

    -- Flat masks on top & bottom-right of sidebar so ONLY bottom-left corner matches main's 14px curve
    local sideTopMask = Utility.Create("Frame", {
        Name = "SideTopMask",
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = sidebar,
    })
    local sideRightMask = Utility.Create("Frame", {
        Name = "SideRightMask",
        Size = UDim2.new(0, 14, 0, 14),
        Position = UDim2.new(1, -14, 1, -14),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = sidebar,
    })
    Themes.Register(sideTopMask, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return (cur.Glass or hasBgImage) and 1 or 0 end,
    })
    Themes.Register(sideRightMask, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return (cur.Glass or hasBgImage) and 1 or 0 end,
    })

    local sideBorder = Utility.Create("Frame", {
        Size = UDim2.new(0, 1, 1, 0),
        Position = UDim2.new(1, -1, 0, 0),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.5,
        ZIndex = 5,
        Parent = sidebar,
    })
    Themes.Register(sideBorder, { BackgroundColor3 = "Border" })

    local profileH = showProfile and 54 or 0
    local tabList = Utility.Create("ScrollingFrame", {
        Name = "TabList",
        Size = UDim2.new(1, -1, 1, -profileH),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 5,
        Parent = sidebar,
    })
    Themes.Register(tabList, { ScrollBarImageColor3 = "Accent" })
    Utility.Padding(tabList, 10, 8, 10, 8)
    Utility.ListLayout(tabList, 4)

    -- Bottom User Profile Card in Sidebar (shows Site Username + @RobloxName)
    local sidebarDisplayLabel = nil
    local sidebarUsernameLabel = nil
    if showProfile then
        local lp = Players.LocalPlayer
        local siteUser = opts.SiteUsername or (getgenv and getgenv().ExiumUsername) or (lp and lp.DisplayName) or "User"
        local prof = Utility.Create("Frame", {
            Name = "UserProfile",
            Size = UDim2.new(1, -1, 0, profileH),
            Position = UDim2.new(0, 0, 1, -profileH),
            BackgroundTransparency = 1,
            ZIndex = 5,
            Parent = sidebar,
        })
        local pSep = Utility.Create("Frame", {
            Size = UDim2.new(1, -16, 0, 1),
            Position = UDim2.new(0, 8, 0, 0),
            BorderSizePixel = 0,
            BackgroundTransparency = 0.55,
            ZIndex = 6,
            Parent = prof,
        })
        Themes.Register(pSep, { BackgroundColor3 = "Border" })

        local av = Utility.Create("ImageLabel", {
            Size = UDim2.fromOffset(30, 30),
            Position = UDim2.new(0, 10, 0.5, 1),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Themes.GetColor("SurfaceElevated"),
            Image = lp and ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(lp.UserId) .. "&w=100&h=100") or "",
            ZIndex = 6,
            Parent = prof,
        })
        Utility.Corner(av, 15)
        Utility.Stroke(av, Themes.GetColor("Accent"), 1.2, 0.4)

        local disp = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -52, 0, 15),
            Position = UDim2.new(0, 46, 0, 12),
            BackgroundTransparency = 1,
            Text = tostring(siteUser),
            Font = Themes.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
            Parent = prof,
        })
        Themes.Register(disp, { TextColor3 = "Text" })
        sidebarDisplayLabel = disp

        local uname = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -52, 0, 13),
            Position = UDim2.new(0, 46, 0, 27),
            BackgroundTransparency = 1,
            Text = lp and ("@" .. lp.Name) or "@guest",
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
            Parent = prof,
        })
        Themes.Register(uname, { TextColor3 = "TextDim" })
        sidebarUsernameLabel = uname
    end

    -- Right Content Area
    local pagesHolder = Utility.Create("Frame", {
        Name = "Pages",
        Size = UDim2.new(1, -sidebarWidth, 1, 0),
        Position = UDim2.new(0, sidebarWidth, 0, 0),
        BackgroundTransparency = 1,
        ClipsDescendants = true,
        ZIndex = 4,
        Parent = body,
    })

    -- Resize Grip Handle (Bottom-Right PNG icon)
    local resizeGrip = nil
    if resizable then
        resizeGrip = Utility.Create("TextButton", {
            Name = "ResizeGrip",
            Size = UDim2.fromOffset(18, 18),
            Position = UDim2.new(1, -18, 1, -18),
            BackgroundTransparency = 1,
            Text = "",
            ZIndex = 20,
            Parent = main,
        })
        local gripIcon = Icons.Create(resizeGrip, "resize", 12, Themes.GetColor("TextDim"), 21)
        if gripIcon then
            gripIcon.Position = UDim2.fromScale(0.5, 0.5)
            gripIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            Themes.Register(gripIcon, { ImageColor3 = "TextDim" })
        end
    end

    Utility.MakeDraggable(header, main, library._connMgr, function(newPos)
        if persistState then
            UIState.Set("WindowPos", { X = newPos.X.Offset, Y = newPos.Y.Offset })
        end
    end)

    -- Window Object
    local window = {
        Frame = main,
        Visible = autoShow,
        Minimized = false,
        AnimationStyle = tostring(savedAnim or opts.AnimationStyle or "Pop"), -- "Pop" | "Slide" | "Fade" | "Instant"
        _hasBgImage = false,
        _bgImageSource = "",
        _bgImageOpacity = 0.28,
        _tabs = {},
        _activeTab = nil,
        _searchItems = {},
        _savedHeight = clampedH,
        _minToken = 0,
        _blurEffect = blurEffect,
    }

    if resizeGrip then
        Utility.MakeResizable(resizeGrip, main, Vector2.new(520, 360), Vector2.new(1180, 820), library._connMgr, function(newW, newH)
            if window.Minimized then
                window.Minimized = false
                body.Visible = true
            end
            if newH >= 200 then
                window._savedHeight = newH
            end
            if persistState then
                UIState.Set("WindowSize", { W = math.floor(newW), H = math.floor(newH) })
            end
        end)
    end

    function window:_registerSearchItem(item)
        table.insert(self._searchItems, item)
    end

    -- Live Search Filter across current & all tabs
    if searchInput then
        searchInput:GetPropertyChangedSignal("Text"):Connect(function()
            local q = string.lower(searchInput.Text:gsub("^%s+", ""):gsub("%s+$", ""))
            if q == "" then
                for _, item in ipairs(window._searchItems) do
                    if item.Holder and item.Holder.Parent then
                        item.Holder.Visible = true
                    end
                end
                return
            end
            local firstMatchTab = nil
            for _, item in ipairs(window._searchItems) do
                if item.Holder and item.Holder.Parent then
                    local matched = string.find(item.Text, q, 1, true) ~= nil
                    item.Holder.Visible = matched
                    if matched and not firstMatchTab and item.Tab then
                        firstMatchTab = item.Tab
                    end
                end
            end
            if firstMatchTab and firstMatchTab ~= window._activeTab then
                window:SelectTab(firstMatchTab)
            end
        end)
    end

    -- Sliding Active Tab Indicator Pill (glides smoothly vertically to active tab!)
    local slidingIndicator = Utility.Create("Frame", {
        Name = "SlidingTabIndicator",
        Size = UDim2.fromOffset(3, 18),
        Position = UDim2.fromOffset(8, 18),
        Visible = false,
        ZIndex = 10,
        Parent = sidebar,
    })
    Themes.Register(slidingIndicator, { BackgroundColor3 = "Accent" })
    Utility.Corner(slidingIndicator, 2)

    local sectionHeaders = {}
    local sidebarCollapsed = false
    local compactSidebarWidth = 56
    local profileDispRef = sidebarDisplayLabel
    local profileUserRef = sidebarUsernameLabel

    function window:SetSidebarCollapsed(collapsed)
        sidebarCollapsed = (collapsed == true)
        local targetW = sidebarCollapsed and compactSidebarWidth or sidebarWidth
        Utility.Tween(sidebar, 0.24, { Size = UDim2.new(0, targetW, 1, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        Utility.Tween(pagesHolder, 0.24, {
            Size = UDim2.new(1, -targetW, 1, 0),
            Position = UDim2.new(0, targetW, 0, 0),
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

        for _, sec in ipairs(sectionHeaders) do
            if sec and sec.Parent then sec.Visible = not sidebarCollapsed end
        end
        for _, t in ipairs(self._tabs) do
            t.Label.Visible = not sidebarCollapsed
            if t.Icon then
                Utility.Tween(t.Icon, 0.2, {
                    Position = sidebarCollapsed and UDim2.fromScale(0.5, 0.5) or UDim2.new(0, 11, 0.5, 0),
                    AnchorPoint = sidebarCollapsed and Vector2.new(0.5, 0.5) or Vector2.new(0, 0.5),
                })
            end
        end
        if profileDispRef then profileDispRef.Visible = not sidebarCollapsed end
        if profileUserRef then profileUserRef.Visible = not sidebarCollapsed end
        if window._updateFavBadge then window._updateFavBadge() end
        if persistState then UIState.Set("SidebarCollapsed", sidebarCollapsed) end

        task.delay(0.25, function()
            if self._activeTab then self:_syncSlidingIndicator(self._activeTab, true) end
        end)
    end

    function window:_syncSlidingIndicator(tab, animate)
        if not tab or not tab.Button or not tab.Button.Parent or not tab.Button.Visible then
            slidingIndicator.Visible = false
            return
        end
        local relY = (tab.Button.AbsolutePosition.Y - sidebar.AbsolutePosition.Y) + (tab.Button.AbsoluteSize.Y - 18) * 0.5
        if relY < 2 then relY = 18 end
        slidingIndicator.Visible = true
        Utility.Tween(slidingIndicator, animate and 0.24 or 0, {
            Position = UDim2.fromOffset(sidebarCollapsed and 5 or 8, math.floor(relY + 0.5)),
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    end

    library._connMgr:Add(tabList:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if window._activeTab then
            window:_syncSlidingIndicator(window._activeTab, false)
        end
    end))

    function window:SelectTab(tab)
        if not tab then return end
        local prevTab = self._activeTab
        local switched = (prevTab ~= tab)
        self._activeTab = tab

        -- Restore or mount starred Groupbox cards seamlessly when leaving/entering Favorites tab
        if switched and self._syncFavoritesMount then
            self._syncFavoritesMount(tab)
        end

        for _, t in ipairs(self._tabs) do
            local isSel = (t == tab)
            if t.Root then
                t.Root.Visible = isSel
            else
                t.Page.Visible = isSel
            end
            Utility.Tween(t.Button, 0.18, {
                BackgroundTransparency = isSel and 0.84 or 1,
            })
            t.Button.BackgroundColor3 = Themes.GetColor("Accent")
            t.Label.TextColor3 = isSel and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
            t.Label.Font = isSel and Themes.FontBold or Themes.Font
            if t.Icon then
                local col = (t._isFavoritesTab and Color3.fromRGB(250, 204, 21))
                    or (isSel and Themes.GetColor("Accent") or Themes.GetColor("TextMuted"))
                if t.Icon:IsA("ImageLabel") then
                    Utility.Tween(t.Icon, 0.18, { ImageColor3 = col })
                else
                    t.Icon.TextColor3 = col
                end
            end
            -- Smooth page glide-up transition on tab change
            if isSel and switched and t.PageContainer then
                t.PageContainer.Position = UDim2.fromOffset(0, 12)
                Utility.Tween(t.PageContainer, 0.24, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end
        end
        task.defer(function()
            if window._activeTab == tab then
                window:_syncSlidingIndicator(tab, switched)
            end
        end)
    end

    Themes.RegisterCallback(function()
        if main and main.Parent and window._activeTab then
            window:SelectTab(window._activeTab)
        end
    end)

    -- Responsive Single-Column / Dual-Column Layout Switcher (Mobile, Narrow Resize & Sticky Right Panel!)
    local isSingleColumn = false
    local function applyResponsiveLayout()
        local availW = pagesHolder.AbsoluteSize.X
        if availW <= 0 then return end
        for _, t in ipairs(window._tabs) do
            local stickyW = 0
            if t.StickyRight and t.StickyRight.Visible then
                stickyW = t._stickyWidth or 266
            end
            local scrollW = availW - stickyW
            local wantSingle = (scrollW < 450)
            isSingleColumn = wantSingle
            if t.Columns and t.LeftColumn and t.RightColumn then
                local colLayout = t.Columns:FindFirstChildOfClass("UIListLayout")
                if wantSingle then
                    if not colLayout then
                        Utility.ListLayout(t.Columns, 10)
                    end
                    t.LeftColumn.Size = UDim2.new(1, 0, 0, 0)
                    t.LeftColumn.Position = UDim2.new(0, 0, 0, 0)
                    t.LeftColumn.LayoutOrder = 1
                    t.RightColumn.Size = UDim2.new(1, 0, 0, 0)
                    t.RightColumn.Position = UDim2.new(0, 0, 0, 0)
                    t.RightColumn.LayoutOrder = 2
                else
                    if colLayout then colLayout:Destroy() end
                    t.LeftColumn.Size = UDim2.new(0.5, -5, 0, 0)
                    t.LeftColumn.Position = UDim2.new(0, 0, 0, 0)
                    t.RightColumn.Size = UDim2.new(0.5, -5, 0, 0)
                    t.RightColumn.Position = UDim2.new(0.5, 5, 0, 0)
                end
            end
        end
    end
    library._connMgr:Add(pagesHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyResponsiveLayout))

    -- Sidebar Section Header (e.g. Window:AddTabSection("COMBAT"))
    function window:AddTabSection(secTitle)
        local lbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 22),
            BackgroundTransparency = 1,
            Text = "  " .. string.upper(tostring(secTitle or "SECTION")),
            Font = Themes.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = not sidebarCollapsed,
            ZIndex = 6,
            Parent = tabList,
        })
        Themes.Register(lbl, { TextColor3 = "TextDim" })
        table.insert(sectionHeaders, lbl)
        return lbl
    end

    -- AddTab(name, icon?)
    function window:AddTab(tabName, iconInput)
        local name = tostring(tabName or "Tab")

        local tabBtn = Utility.Create("TextButton", {
            Name = "TabBtn_" .. name,
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 6,
            Parent = tabList,
        })
        Utility.Corner(tabBtn, 8)

        local indicator = Utility.Create("Frame", {
            Size = UDim2.new(0, 3, 0, 18),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            Visible = false,
            ZIndex = 7,
            Parent = tabBtn,
        })
        Themes.Register(indicator, { BackgroundColor3 = "Accent" })
        Utility.Corner(indicator, 2)

        local textX = 12
        local iconInst = nil
        if iconInput then
            iconInst = Icons.Create(tabBtn, iconInput, 15, Themes.GetColor("TextMuted"), 7)
            if iconInst then
                iconInst.Position = UDim2.new(0, 11, 0.5, 0)
                iconInst.AnchorPoint = Vector2.new(0, 0.5)
                textX = 33
            end
        end

        local btnLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -(textX + 8), 1, 0),
            Position = UDim2.new(0, textX, 0, 0),
            BackgroundTransparency = 1,
            Text = name,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 7,
            Parent = tabBtn,
        })
        Themes.Register(btnLbl, { TextColor3 = "TextMuted" })

        -- Tab Root wrapper (holds scrollable Page + optional Sticky Right Panel!)
        local tabRoot = Utility.Create("Frame", {
            Name = "TabRoot_" .. name,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 5,
            Parent = pagesHolder,
        })

        -- Tab Page (Scrollable Dual-Column Layout + Optional Full-Width Header Slot)
        -- NOTE: UIPadding is placed on pageContainer (NOT ScrollingFrame) so cards stay 100% centered
        local page = Utility.Create("ScrollingFrame", {
            Name = "Page_" .. name,
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageTransparency = 0.25,
            VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = true,
            ZIndex = 5,
            Parent = tabRoot,
        })
        Themes.Register(page, { ScrollBarImageColor3 = "Accent" })

        local pageContainer = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 5,
            Parent = page,
        })
        Utility.Padding(pageContainer, 12, 14, 16, 14)
        Utility.ListLayout(pageContainer, 10)

        -- Optional Full-width top container
        local fullSlot = Utility.Create("Frame", {
            Name = "FullSlot",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 1,
            ZIndex = 5,
            Parent = pageContainer,
        })
        Utility.ListLayout(fullSlot, 10)

        -- Two-Column Container
        local columns = Utility.Create("Frame", {
            Name = "Columns",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            ZIndex = 5,
            Parent = pageContainer,
        })

        local leftCol = Utility.Create("Frame", {
            Name = "LeftColumn",
            Size = UDim2.new(0.5, -5, 0, 0),
            Position = UDim2.new(0, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 5,
            Parent = columns,
        })
        Utility.ListLayout(leftCol, 10)

        local rightCol = Utility.Create("Frame", {
            Name = "RightColumn",
            Size = UDim2.new(0.5, -5, 0, 0),
            Position = UDim2.new(0.5, 5, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 5,
            Parent = columns,
        })
        Utility.ListLayout(rightCol, 10)

        local tab = {
            Name = name,
            Button = tabBtn,
            Label = btnLbl,
            Icon = iconInst,
            Indicator = indicator,
            Root = tabRoot,
            Page = page,
            PageContainer = pageContainer,
            Columns = columns,
            LeftColumn = leftCol,
            RightColumn = rightCol,
            FullSlot = fullSlot,
            StickyRight = nil,
            _stickyWidth = 0,
        }

        if library._tooltip then
            library._tooltip:Bind(tabBtn, function()
                if sidebarCollapsed then return tab.Name end
                return nil
            end)
        end

        local tabCtx = {
            Library = library,
            Window = window,
            Tab = tab,
        }

        function tab:AddLeftGroupbox(gbName, gbIcon)
            return createGroupbox(leftCol, gbName, gbIcon, tabCtx)
        end
        function tab:AddRightGroupbox(gbName, gbIcon)
            return createGroupbox(rightCol, gbName, gbIcon, tabCtx)
        end
        function tab:AddFullGroupbox(gbName, gbIcon)
            return createGroupbox(fullSlot, gbName, gbIcon, tabCtx)
        end
        -- Alias AddSection -> AddLeftGroupbox
        function tab:AddSection(gbName, gbIcon)
            return createGroupbox(leftCol, gbName, gbIcon, tabCtx)
        end
        function tab:AddLeftTabbox(tbName)
            return createTabbox(leftCol, tbName, tabCtx)
        end
        function tab:AddRightTabbox(tbName)
            return createTabbox(rightCol, tbName, tabCtx)
        end

        -- Sticky Right Side Panel (stays pinned in place while left settings scroll independently!)
        function tab:AddStickyRightPanel(gbName, gbIcon, panelWidth)
            local w = tonumber(panelWidth) or 268
            if not self.StickyRight then
                self._stickyWidth = w
                page.Size = UDim2.new(1, -w, 1, 0)
                local rail = Utility.Create("Frame", {
                    Name = "StickyRightPanel",
                    Size = UDim2.new(0, w, 1, 0),
                    Position = UDim2.new(1, -w, 0, 0),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                    Parent = tabRoot,
                })
                Utility.Padding(rail, 12, 14, 14, 2)
                Utility.ListLayout(rail, 10)
                self.StickyRight = rail
                applyResponsiveLayout()
            end
            return createGroupbox(self.StickyRight, gbName or "Preview", gbIcon, tabCtx)
        end

        tabBtn.MouseEnter:Connect(function()
            if window._activeTab ~= tab then
                Utility.Tween(tabBtn, 0.12, { BackgroundTransparency = 0.65, BackgroundColor3 = Themes.GetColor("SurfaceHover") })
            end
        end)
        tabBtn.MouseLeave:Connect(function()
            if window._activeTab ~= tab then
                Utility.Tween(tabBtn, 0.12, { BackgroundTransparency = 1 })
            end
        end)
        tabBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            window:SelectTab(tab)
        end)

        table.insert(self._tabs, tab)
        applyResponsiveLayout()
        -- Select the first user tab (skipping the always-visible Favorites tab)
        if not tab._isFavoritesTab and (self._activeTab == nil or self._activeTab._isFavoritesTab) then
            self:SelectTab(tab)
        end

        return tab
    end

    -- ========================================================================
    -- ALWAYS-VISIBLE FAVORITES TAB IN SIDEBAR (Starred Cards + Pinned Controls!)
    -- ========================================================================
    local favoritesMap = {}
    local favoritesOrder = {}
    local pinnedCards = {}
    local pinnedCardSet = {}

    local favoritesTab = window:AddTab(Locale.T("FavoritesTab"), "star")
    favoritesTab._isFavoritesTab = true
    favoritesTab.Button.LayoutOrder = -1000
    Locale.Register(favoritesTab.Label, "FavoritesTab")
    if favoritesTab.Icon and favoritesTab.Icon:IsA("ImageLabel") then
        favoritesTab.Icon.ImageColor3 = Color3.fromRGB(250, 204, 21)
    end

    -- Live favorite count badge on right side of Favorites sidebar button
    local favCountBadge = Utility.Create("TextLabel", {
        Name = "FavCountBadge",
        Size = UDim2.fromOffset(20, 16),
        Position = UDim2.new(1, -8, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundColor3 = Color3.fromRGB(250, 204, 21),
        BackgroundTransparency = 0.82,
        Text = "0",
        TextColor3 = Color3.fromRGB(250, 204, 21),
        Font = Themes.FontBold,
        TextSize = 10,
        Visible = false,
        ZIndex = 8,
        Parent = favoritesTab.Button,
    })
    Utility.Corner(favCountBadge, 8)

    -- Empty-state guide card shown when nothing is starred yet
    local favEmptyCard = Utility.Create("Frame", {
        Name = "FavoritesEmptyState",
        Size = UDim2.new(1, 0, 0, 110),
        ZIndex = 6,
        Parent = favoritesTab.FullSlot,
    })
    Themes.Register(favEmptyCard, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(favEmptyCard, 10)
    Utility.Stroke(favEmptyCard, Themes.GetColor("Border"), 1, 0.42)

    local emptyStar = Icons.Create(favEmptyCard, "star", 26, Color3.fromRGB(250, 204, 21), 7)
    if emptyStar then
        emptyStar.Position = UDim2.new(0.5, 0, 0, 22)
        emptyStar.AnchorPoint = Vector2.new(0.5, 0)
    end
    local emptyLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -36, 0, 36),
        Position = UDim2.new(0.5, 0, 0, 56),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Text = Locale.T("FavoritesEmpty"),
        Font = Themes.Font,
        TextSize = 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 7,
        Parent = favEmptyCard,
    })
    Themes.Register(emptyLbl, { TextColor3 = "TextMuted" })
    Locale.Register(emptyLbl, "FavoritesEmpty")

    -- Groupbox for individually right-clicked pinned controls (hidden when none)
    local favoritesBox = createGroupbox(favoritesTab.FullSlot, Locale.T("FavoritesGroup"), "star", {
        Library = library,
        Window = window,
        Tab = favoritesTab,
        NoFavoriteStar = true,
    })
    favoritesBox.Holder.Visible = false

    local function updateFavCountBadge()
        local total = #pinnedCards + #favoritesOrder
        favCountBadge.Text = tostring(total)
        favCountBadge.Visible = (total > 0 and not sidebarCollapsed)
        favEmptyCard.Visible = (total == 0)
        favoritesBox.Holder.Visible = (#favoritesOrder > 0)
    end
    window._updateFavBadge = updateFavCountBadge

    -- Mount or restore starred Groupbox cards seamlessly when switching into/out of Favorites
    function window._syncFavoritesMount(targetTab)
        if targetTab == favoritesTab then
            local colIdx = 0
            for _, gb in ipairs(pinnedCards) do
                if gb and gb.Holder then
                    if gb._isFullWidth then
                        gb.Holder.Parent = favoritesTab.FullSlot
                    else
                        colIdx += 1
                        gb.Holder.Parent = (colIdx % 2 == 1) and favoritesTab.LeftColumn or favoritesTab.RightColumn
                    end
                    gb.Holder.LayoutOrder = colIdx
                end
            end
        else
            for _, gb in ipairs(pinnedCards) do
                if gb and gb.Holder and gb._origParent and gb._origParent.Parent then
                    gb.Holder.Parent = gb._origParent
                    gb.Holder.LayoutOrder = gb._origLayoutOrder or 0
                end
            end
        end
        updateFavCountBadge()
    end

    -- Persist starred card names so Favorite cards restore automatically next session!
    local savedPinnedSet = {}
    if persistState then
        local savedList = UIState.Get("PinnedCards", {})
        if type(savedList) == "table" then
            for _, cname in ipairs(savedList) do
                savedPinnedSet[tostring(cname)] = true
            end
        end
    end

    local function persistPinnedCards()
        if not persistState then return end
        local list = {}
        for _, gb in ipairs(pinnedCards) do
            table.insert(list, gb.Name)
        end
        UIState.Set("PinnedCards", list)
    end

    function window:_checkAutoStarCard(gb)
        if gb and savedPinnedSet[gb.Name] and not pinnedCardSet[gb] then
            pinnedCardSet[gb] = true
            table.insert(pinnedCards, gb)
            if gb._setStarVisual then gb._setStarVisual(true) end
            updateFavCountBadge()
        end
    end

    function window:IsCardFavorited(gb)
        return pinnedCardSet[gb] == true
    end

    function window:ToggleFavoriteCard(gb)
        if not gb or not gb.Holder then return end
        if pinnedCardSet[gb] then
            pinnedCardSet[gb] = nil
            for i = #pinnedCards, 1, -1 do
                if pinnedCards[i] == gb then
                    table.remove(pinnedCards, i)
                    break
                end
            end
            if gb._setStarVisual then gb._setStarVisual(false) end
            -- Restore immediately back to original tab column
            if gb._origParent and gb._origParent.Parent then
                gb.Holder.Parent = gb._origParent
                gb.Holder.LayoutOrder = gb._origLayoutOrder or 0
            end
            if window._activeTab == favoritesTab then
                window._syncFavoritesMount(favoritesTab)
            else
                updateFavCountBadge()
            end
            persistPinnedCards()
            library:Notify({
                Title = Locale.T("FavoritesTab"),
                Description = "Removed <b>" .. tostring(gb.Name) .. "</b> from Favorites.",
                Type = "Info",
                Icon = "star",
                Time = 2.5,
            })
        else
            pinnedCardSet[gb] = true
            table.insert(pinnedCards, gb)
            if gb._setStarVisual then gb._setStarVisual(true) end
            if window._activeTab == favoritesTab then
                window._syncFavoritesMount(favoritesTab)
            else
                updateFavCountBadge()
            end
            persistPinnedCards()
            library:Notify({
                Title = Locale.T("FavoritesTab"),
                Description = "Added <b>" .. tostring(gb.Name) .. "</b> to Favorites!",
                Type = "Success",
                Icon = "star",
                Time = 2.5,
            })
        end
    end

    local function rebuildFavoritesBox()
        for _, child in ipairs(favoritesBox.Content:GetChildren()) do
            if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
                child:Destroy()
            end
        end

        updateFavCountBadge()
        if #favoritesOrder == 0 then return end

        local favCtx = {
            Library = library,
            Window = window,
            Tab = favoritesTab,
            Groupbox = favoritesBox,
            IsFavorites = true,
        }
        local favHost = {}
        Elements.Attach(favHost, favoritesBox.Content, favCtx)

        for _, id in ipairs(favoritesOrder) do
            local spec = favoritesMap[id]
            if spec then
                if spec.Kind == "Toggle" and spec.Source then
                    local src = spec.Source
                    local mir = favHost:AddToggle(nil, {
                        Text = spec.Title,
                        Default = src.Value,
                        Callback = function(v)
                            if src.Value ~= v then src:SetValue(v) end
                        end,
                    })
                    src:OnChanged(function(v)
                        if mir.Holder and mir.Holder.Parent and mir.Value ~= v then
                            mir:SetValue(v, true)
                        end
                    end)
                    mir.Holder.MouseButton2Click:Connect(function()
                        window:ToggleFavorite(spec)
                    end)
                elseif spec.Kind == "Slider" and spec.Source then
                    local src = spec.Source
                    local mir = favHost:AddSlider(nil, {
                        Text = spec.Title,
                        Default = src.Value,
                        Min = src.Min,
                        Max = src.Max,
                        Rounding = src.Rounding,
                        Suffix = spec.Suffix,
                        Prefix = spec.Prefix,
                        Callback = function(v)
                            if src.Value ~= v then src:SetValue(v) end
                        end,
                    })
                    src:OnChanged(function(v)
                        if mir.Holder and mir.Holder.Parent and mir.Value ~= v then
                            mir:SetValue(v, true)
                        end
                    end)
                elseif spec.Kind == "Button" then
                    local mir = favHost:AddButton({
                        Text = spec.Title,
                        Risky = spec.Risky,
                        Primary = spec.Primary,
                        Func = spec.Callback,
                    })
                    if mir.Button then
                        mir.Button.MouseButton2Click:Connect(function()
                            window:ToggleFavorite(spec)
                        end)
                    end
                end
            end
        end
    end

    function window:IsFavorited(id)
        return favoritesMap[id] ~= nil
    end

    function window:ToggleFavorite(spec)
        if not spec or not spec.Id then return end
        if favoritesMap[spec.Id] then
            favoritesMap[spec.Id] = nil
            for i = #favoritesOrder, 1, -1 do
                if favoritesOrder[i] == spec.Id then
                    table.remove(favoritesOrder, i)
                    break
                end
            end
            rebuildFavoritesBox()
            library:Notify({
                Title = Locale.T("FavoritesTab"),
                Description = "Unpinned <b>" .. tostring(spec.Title) .. "</b>",
                Type = "Info",
                Icon = "star",
                Time = 2.5,
            })
        else
            favoritesMap[spec.Id] = spec
            table.insert(favoritesOrder, spec.Id)
            rebuildFavoritesBox()
            library:Notify({
                Title = Locale.T("FavoritesTab"),
                Description = "Pinned <b>" .. tostring(spec.Title) .. "</b> to Favorites!",
                Type = "Success",
                Icon = "star",
                Time = 2.5,
            })
        end
    end

    -- Window visibility, animation styles, performance mode & custom background image!
    function window:SetAnimationStyle(styleName)
        local valid = { Pop = true, Slide = true, Fade = true, Instant = true }
        local st = valid[tostring(styleName)] and tostring(styleName) or "Pop"
        self.AnimationStyle = st
        if persistState then UIState.Set("AnimationStyle", st) end
        return self
    end

    function window:SetPerformanceMode(enabled)
        local on = (enabled == true)
        Utility.PerformanceMode = on
        dropShadow.Visible = main.Visible and (not on)
        ambientGlow.Visible = not on
        bgEffectsLayer.Visible = (not on) and (self._bgEffectMode ~= nil and self._bgEffectMode ~= "Off")
        if on then setBlur(false) elseif self.Visible then setBlur(true) end
        if persistState then UIState.Set("PerformanceMode", on) end
        return self
    end

    local bgEffectConn = nil
    function window:SetBackgroundEffect(mode)
        local m = tostring(mode or "Off")
        self._bgEffectMode = m
        local wantAurora = (m == "Aurora" or m == "Aurora + Particles")
        local wantParticles = (m == "Particles" or m == "Aurora + Particles")
        local wantStars = (m == "Starfield")
        local wantSnow = (m == "Snow")
        local wantRain = (m == "Matrix Rain")
        local wantGrid = (m == "Grid Pulse")
        local anyOn = wantAurora or wantParticles or wantStars or wantSnow or wantRain or wantGrid
        local active = anyOn and (not Utility.PerformanceMode)

        auroraGroup.Visible = wantAurora
        particlesGroup.Visible = wantParticles
        starfieldGroup.Visible = wantStars
        snowGroup.Visible = wantSnow
        rainGroup.Visible = wantRain
        gridGroup.Visible = wantGrid
        bgEffectsLayer.Visible = active

        if bgEffectConn then
            pcall(function() bgEffectConn:Disconnect() end)
            bgEffectConn = nil
        end

        if anyOn then
            local t = 0
            bgEffectConn = Services.RunService.Heartbeat:Connect(function(dt)
                if not main or not main.Parent or library.Unloaded then
                    if bgEffectConn then bgEffectConn:Disconnect(); bgEffectConn = nil end
                    return
                end
                if not main.Visible or window.Minimized or Utility.PerformanceMode then
                    bgEffectsLayer.Visible = false
                    return
                end
                bgEffectsLayer.Visible = true
                t += math.min(dt, 0.05)

                if wantAurora then
                    orb1.Position = UDim2.fromScale(0.32 + math.sin(t * 0.42) * 0.24, 0.36 + math.cos(t * 0.33) * 0.20)
                    orb2.Position = UDim2.fromScale(0.68 + math.cos(t * 0.36) * 0.22, 0.64 + math.sin(t * 0.45) * 0.20)
                end
                if wantParticles then
                    for _, p in ipairs(particles) do
                        p.Y -= p.SpeedY * dt
                        if p.Y < -0.04 then p.Y = 1.04 end
                        local xNow = p.X + math.sin(t * 0.8 + p.Phase) * p.SwayAmp
                        p.Frame.Position = UDim2.fromScale(xNow, p.Y)
                    end
                end
                if wantStars then
                    for _, s in ipairs(stars) do
                        s.Frame.BackgroundTransparency = 0.25 + (math.sin(t * s.Speed + s.Phase) * 0.5 + 0.5) * 0.68
                    end
                end
                if wantSnow then
                    for _, fl in ipairs(snowflakes) do
                        fl.Y += fl.SpeedY * dt
                        if fl.Y > 1.04 then fl.Y = -0.04 end
                        local xNow = fl.X + math.sin(t * 0.9 + fl.Phase) * fl.SwayAmp
                        fl.Frame.Position = UDim2.fromScale(xNow, fl.Y)
                    end
                end
                if wantRain then
                    for _, rd in ipairs(rainDrops) do
                        rd.Y += rd.SpeedY * dt
                        if rd.Y > 1.08 then rd.Y = -0.18 end
                        rd.Frame.Position = UDim2.fromScale(rd.X, rd.Y)
                    end
                end
                if wantGrid then
                    local sweepY = ((t * 0.22) % 1.32) - 0.16
                    gridSweep.Position = UDim2.fromScale(0, sweepY)
                end
            end)
            library._connMgr:Add(bgEffectConn)
        end

        if persistState then UIState.Set("BackgroundEffect", m) end
        return self
    end

    function window:SetBackgroundImage(source, opacity)
        local src = tostring(source or ""):gsub("^%s+", ""):gsub("%s+$", "")
        local op = (opacity ~= nil) and math.clamp(tonumber(opacity) or 0.28, 0.05, 0.95) or self._bgImageOpacity
        self._bgImageOpacity = op
        self._bgImageSource = src

        if src == "" then
            hasBgImage = false
            self._hasBgImage = false
            bgImage.Visible = false
            bgImage.Image = ""
            if persistState then
                UIState.Set("BackgroundImage", "")
                UIState.Set("BackgroundOpacity", op)
            end
            Themes.Refresh(false)
            return self
        end

        local function applyResolved(uri)
            if not bgImage or not bgImage.Parent then return end
            bgImage.Image = uri
            bgImage.ImageTransparency = 1 - self._bgImageOpacity
            bgImage.Visible = true
            hasBgImage = true
            self._hasBgImage = true
            Themes.Refresh(false)
        end

        if persistState then
            UIState.Set("BackgroundImage", src)
            UIState.Set("BackgroundOpacity", op)
        end

        if src:match("^https?://") then
            local getAssetFn = (type(getcustomasset) == "function" and getcustomasset)
                or (type(getsynasset) == "function" and getsynasset)
            if getAssetFn and type(writefile) == "function" then
                task.spawn(function()
                    Services.FS.EnsureFolder("ExiumHub/assets")
                    local h = 5381
                    for i = 1, #src do
                        h = (h * 33 + string.byte(src, i)) % 2147483647
                    end
                    local file = "ExiumHub/assets/bg_" .. tostring(h) .. ".png"
                    local okGet, bytes = pcall(function() return game:HttpGet(src) end)
                    if okGet and type(bytes) == "string" and #bytes > 64 then
                        pcall(writefile, file, bytes)
                        local okUri, uri = pcall(getAssetFn, file)
                        if okUri and type(uri) == "string" and uri ~= "" then
                            applyResolved(uri)
                        end
                    end
                end)
            end
        else
            local uri = src
            if tonumber(src) then
                uri = "rbxassetid://" .. src
            end
            applyResolved(uri)
        end
        return self
    end

    function window:SetBackgroundOpacity(opacity)
        local op = math.clamp(tonumber(opacity) or 0.28, 0.05, 0.95)
        self._bgImageOpacity = op
        if bgImage and bgImage.Visible then
            bgImage.ImageTransparency = 1 - op
        end
        if persistState then UIState.Set("BackgroundOpacity", op) end
        return self
    end

    function window:Show()
        self.Visible = true
        main.Visible = true
        syncShadow()
        if not Utility.PerformanceMode then setBlur(true) end
        local style = Utility.PerformanceMode and "Instant" or (self.AnimationStyle or "Pop")
        local sc = main:FindFirstChildOfClass("UIScale")
        if style == "Instant" then
            if sc then sc.Scale = 1 end
        elseif style == "Pop" then
            if sc then
                sc.Scale = 0.94
                Utility.Tween(sc, fadeTime, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
            end
        elseif style == "Slide" then
            local targetPos = main.Position
            main.Position = UDim2.new(targetPos.X.Scale, targetPos.X.Offset, targetPos.Y.Scale, targetPos.Y.Offset + 30)
            Utility.Tween(main, fadeTime + 0.04, { Position = targetPos }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        elseif style == "Fade" then
            if sc then
                sc.Scale = 0.985
                Utility.Tween(sc, fadeTime, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            end
        end
    end

    function window:Hide()
        self.Visible = false
        setBlur(false)
        if library._popovers then library._popovers:Close() end
        main.Visible = false
        syncShadow()
    end

    function window:Toggle()
        if self.Visible then
            self:Hide()
        else
            self:Show()
        end
    end

    function window:SetMinimized(minState)
        local targetMin = (minState == true)
        if self.Minimized == targetMin then return end

        self._minToken = (self._minToken or 0) + 1
        local myToken = self._minToken

        if targetMin then
            -- Only save expanded height when not already minimized
            if main.AbsoluteSize.Y >= 200 then
                self._savedHeight = main.AbsoluteSize.Y
            end
            self.Minimized = true
            headerBottomMask.Visible = false
            headerBorder.Visible = false
            if resizeGrip then resizeGrip.Visible = false end
            if library._popovers then library._popovers:Close(true) end
            -- Keep body visible during shrink so ClipsDescendants clips smoothly in sync
            local tw = Utility.Tween(main, 0.24, { Size = UDim2.fromOffset(main.AbsoluteSize.X, 50) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            if tw then
                tw.Completed:Connect(function()
                    if self._minToken == myToken and self.Minimized then
                        body.Visible = false
                    end
                end)
            end
        else
            self.Minimized = false
            headerBottomMask.Visible = true
            headerBorder.Visible = true
            body.Visible = true
            if resizeGrip then resizeGrip.Visible = true end
            local restoreH = math.max(tonumber(self._savedHeight) or clampedH, 360)
            Utility.Tween(main, 0.26, { Size = UDim2.fromOffset(main.AbsoluteSize.X, restoreH) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
        end
    end

    function window:SetTitle(s) titleLbl.Text = tostring(s or "") return self end
    function window:SetFooter(s) footerLbl.Text = tostring(s or "") return self end
    function window:SetSiteUsername(s)
        if sidebarDisplayLabel and s and tostring(s) ~= "" then
            sidebarDisplayLabel.Text = tostring(s)
        end
        return self
    end
    function window:Dialog(cfg) return library:Dialog(cfg) end

    -- Centered Account Registration Incentive Pop-up (Matches ExiumHub Obsidian Dark UI Design Language, True 14px Rounded Corners!)
    function window:ShowAccountPromo(pCfg)
        pCfg = pCfg or {}
        if main:FindFirstChild("ExiumAccountPromoOverlay") then return end

        local signupUrl = tostring(pCfg.Url or "https://exium-hub.vercel.app/auth")
        local acc = Themes.GetColor("Accent")
        local acc2 = Themes.GetColor("AccentSecondary")

        local overlay = Utility.Create("TextButton", {
            Name = "ExiumAccountPromoOverlay",
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 90,
            Parent = main,
        })
        Utility.Corner(overlay, 14)

        local promoCard = Utility.Create("Frame", {
            Name = "PromoCard",
            Size = UDim2.fromOffset(442, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ClipsDescendants = true,
            ZIndex = 92,
            Parent = overlay,
        })
        Themes.Register(promoCard, { BackgroundColor3 = "Surface" })
        Utility.Corner(promoCard, 14)
        local pStroke = Utility.Stroke(promoCard, Themes.GetColor("BorderStrong"), 1.2, 0.25)
        Themes.Register(pStroke, { Color = "BorderStrong" })
        local pScale = Utility.Create("UIScale", { Scale = 0.90, Parent = promoCard })

        -- Signature ExiumHub Inset Top Accent Glow Line (respects 14px rounded corners cleanly!)
        local pTopGlow = Utility.Create("Frame", {
            Size = UDim2.new(1, -28, 0, 2),
            Position = UDim2.new(0, 14, 0, 0),
            BorderSizePixel = 0,
            ZIndex = 96,
            Parent = promoCard,
        })
        Themes.Register(pTopGlow, { BackgroundColor3 = "Accent" })
        Utility.Corner(pTopGlow, 2)
        local tgGrad = Utility.Gradient(pTopGlow, acc, acc2, 0)
        tgGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.12, 0),
            NumberSequenceKeypoint.new(0.88, 0),
            NumberSequenceKeypoint.new(1, 1),
        })

        -- Subtle top ambient tint (rounded 14px so it NEVER pokes outside corners!)
        local pAmbient = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 92),
            Position = UDim2.new(0, 0, 0, 0),
            BackgroundColor3 = acc,
            BackgroundTransparency = 0.88,
            BorderSizePixel = 0,
            ZIndex = 93,
            Parent = promoCard,
        })
        Utility.Corner(pAmbient, 14)
        Utility.Create("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.1),
                NumberSequenceKeypoint.new(0.65, 0.78),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = pAmbient,
        })

        local inner = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 94,
            Parent = promoCard,
        })
        Utility.Padding(inner, 18, 18, 16, 18)
        Utility.ListLayout(inner, 12)

        -- Header matching ExiumHub UI style (Logo/Gift badge + Tag + Title + Subtitle + Close X)
        local pHeader = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 52),
            BackgroundTransparency = 1,
            ZIndex = 95,
            Parent = inner,
        })

        local giftBadge = Utility.Create("Frame", {
            Size = UDim2.fromOffset(42, 42),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            ZIndex = 95,
            Parent = pHeader,
        })
        Themes.Register(giftBadge, { BackgroundColor3 = "Accent" })
        Utility.Corner(giftBadge, 11)
        Utility.Gradient(giftBadge, acc, acc2, 45)
        local gIcon = Icons.Create(giftBadge, "gift", 20, Color3.fromRGB(255, 255, 255), 96)
        if gIcon then
            gIcon.Position = UDim2.fromScale(0.5, 0.5)
            gIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        -- Accent Pill Badge above title
        local tagPill = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 0, 15),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(0, 52, 0, 0),
            BackgroundColor3 = acc,
            BackgroundTransparency = 0.82,
            ZIndex = 95,
            Parent = pHeader,
        })
        Utility.Corner(tagPill, 5)
        Utility.Padding(tagPill, 0, 6, 0, 6)
        Utility.ListLayout(tagPill, 4, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
        Icons.Create(tagPill, "sparkles", 9, acc, 96)
        Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = "EXIUMHUB ACCOUNT PERKS",
            TextColor3 = acc,
            Font = Themes.FontBold,
            TextSize = 8,
            ZIndex = 96,
            Parent = tagPill,
        })

        local pTitle = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -86, 0, 18),
            Position = UDim2.new(0, 52, 0, 18),
            BackgroundTransparency = 1,
            Text = tostring(pCfg.Title or "Unlock Free ExiumHub Prizes!"),
            Font = Themes.FontBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 95,
            Parent = pHeader,
        })
        Themes.Register(pTitle, { TextColor3 = "Text" })

        local pSub = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -86, 0, 14),
            Position = UDim2.new(0, 52, 0, 38),
            BackgroundTransparency = 1,
            Text = tostring(pCfg.Subtitle or "Sign up free on exium-hub.vercel.app & claim bonus key time"),
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 95,
            Parent = pHeader,
        })
        Themes.Register(pSub, { TextColor3 = "TextMuted" })

        local closeX = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(26, 26),
            Position = UDim2.new(1, 0, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 0.55,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 96,
            Parent = pHeader,
        })
        Themes.Register(closeX, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(closeX, 7)
        local cxIc = Icons.Create(closeX, "x", 12, Themes.GetColor("TextMuted"), 97)
        if cxIc then
            cxIc.Position = UDim2.fromScale(0.5, 0.5)
            cxIc.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        -- Hairline Header Divider
        local hDiv = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BorderSizePixel = 0,
            BackgroundTransparency = 0.52,
            ZIndex = 95,
            Parent = inner,
        })
        Themes.Register(hDiv, { BackgroundColor3 = "Border" })

        -- 2x2 Perk Cards Grid
        local perks = pCfg.Perks or {
            { Icon = "flame",  Color = "Warning", Title = "7-Day Check-In Streak",  Desc = "Claim +2h up to +24h FREE bonus key time every day." },
            { Icon = "trophy", Color = "Accent",  Title = "Weekly Leaderboard",     Desc = "Top 25 members win up to +48h free access every week." },
            { Icon = "users",  Color = "Success", Title = "Referral Bonus (+6h)",   Desc = "Invite friends with your code & get +6h free per friend." },
            { Icon = "shield", Color = "Info",    Title = "Full Member Dashboard",  Desc = "Custom site nickname, 1-click HWID reset & priority tickets." },
        }

        local gridRows = math.max(1, math.ceil(#perks / 2))
        local perkCardH = 74
        local perkGrid = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, gridRows * perkCardH + (gridRows - 1) * 8),
            BackgroundTransparency = 1,
            ZIndex = 95,
            Parent = inner,
        })
        Utility.Create("UIGridLayout", {
            CellSize = UDim2.new(0.5, -4, 0, perkCardH),
            CellPadding = UDim2.fromOffset(8, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = perkGrid,
        })

        for idxP, perk in ipairs(perks) do
            local pCard = Utility.Create("Frame", {
                LayoutOrder = idxP,
                ZIndex = 95,
                Parent = perkGrid,
            })
            Themes.Register(pCard, { BackgroundColor3 = "SurfaceElevated" })
            Utility.Corner(pCard, 9)
            local pcStroke = Utility.Stroke(pCard, Themes.GetColor("Border"), 1, 0.42)
            Themes.Register(pcStroke, { Color = "Border" })

            local pCol = Themes.GetColor(perk.Color or "Accent")
            local pIcBox = Utility.Create("Frame", {
                Size = UDim2.fromOffset(24, 24),
                Position = UDim2.new(0, 9, 0, 9),
                BackgroundColor3 = pCol,
                BackgroundTransparency = 0.82,
                ZIndex = 96,
                Parent = pCard,
            })
            Utility.Corner(pIcBox, 6)
            local pIc = Icons.Create(pIcBox, perk.Icon, 13, pCol, 97)
            if pIc then
                pIc.Position = UDim2.fromScale(0.5, 0.5)
                pIc.AnchorPoint = Vector2.new(0.5, 0.5)
            end

            local pt = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -46, 0, 16),
                Position = UDim2.new(0, 39, 0, 12),
                BackgroundTransparency = 1,
                Text = perk.Title,
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 96,
                Parent = pCard,
            })
            Themes.Register(pt, { TextColor3 = "Text" })

            local pd = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -18, 0, 30),
                Position = UDim2.new(0, 9, 0, 38),
                BackgroundTransparency = 1,
                Text = perk.Desc,
                Font = Themes.Font,
                TextSize = 10,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Top,
                ZIndex = 96,
                Parent = pCard,
            })
            Themes.Register(pd, { TextColor3 = "TextMuted" })
        end

        -- Action Buttons Row
        local actions = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundTransparency = 1,
            ZIndex = 95,
            Parent = inner,
        })

        local laterBtn = Utility.Create("TextButton", {
            Size = UDim2.new(0.34, -4, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            Text = "Maybe Later",
            Font = Themes.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            ZIndex = 96,
            Parent = actions,
        })
        Themes.Register(laterBtn, { BackgroundColor3 = "SurfaceElevated", TextColor3 = "TextMuted" })
        Utility.Corner(laterBtn, 9)
        Utility.Stroke(laterBtn, Themes.GetColor("Border"), 1, 0.45)

        local signupBtn = Utility.Create("TextButton", {
            Size = UDim2.new(0.66, -4, 1, 0),
            Position = UDim2.new(0.34, 4, 0, 0),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 96,
            Parent = actions,
        })
        Themes.Register(signupBtn, { BackgroundColor3 = "Accent" })
        Utility.Corner(signupBtn, 9)
        Utility.Gradient(signupBtn, acc, acc2, 22)
        local sbInner = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            ZIndex = 97,
            Parent = signupBtn,
        })
        Utility.ListLayout(sbInner, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
        Icons.Create(sbInner, "external-link", 13, Color3.fromRGB(255, 255, 255), 98)
        Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = "Create Free Account & Claim",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Themes.FontBold,
            TextSize = 12,
            ZIndex = 98,
            Parent = sbInner,
        })

        local closed = false
        local function closePromo()
            if closed then return end
            closed = true
            Utility.Tween(overlay, 0.18, { BackgroundTransparency = 1 })
            Utility.Tween(pScale, 0.18, { Scale = 0.90 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            task.delay(0.19, function()
                if overlay and overlay.Parent then overlay:Destroy() end
            end)
        end

        closeX.MouseButton1Click:Connect(closePromo)
        laterBtn.MouseButton1Click:Connect(closePromo)
        overlay.MouseButton1Click:Connect(closePromo)
        signupBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            Services.CopyToClipboard(signupUrl)
            library:Notify({
                Title = "Signup Link Copied!",
                Description = "Open <b>" .. signupUrl .. "</b> in your browser to create your free account & claim daily streak prizes!",
                Type = "Success",
                Icon = "gift",
                Time = 5,
            })
            closePromo()
        end)

        -- Animate In
        Utility.Tween(overlay, 0.24, { BackgroundTransparency = 0.42 })
        Utility.Tween(pScale, 0.30, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    end

    -- Auto-show Account Promo Popup when user has NO linked ExiumHub website account
    if opts.AccountPromo ~= false then
        task.delay(0.65, function()
            if not main or not main.Parent or library.Unloaded then return end
            local hasSiteUser = (opts.SiteUsername ~= nil and tostring(opts.SiteUsername) ~= "")
                or (library._sessionAuth and library._sessionAuth.SiteUsername ~= nil and tostring(library._sessionAuth.SiteUsername) ~= "")
                or (getgenv and getgenv().ExiumUsername ~= nil and tostring(getgenv().ExiumUsername) ~= "")
            if not hasSiteUser and window.Visible and not window.Minimized then
                window:ShowAccountPromo(type(opts.AccountPromo) == "table" and opts.AccountPromo or nil)
            end
        end)
    end

    -- Wire Chrome Buttons (Real PNG Icons: Rail Toggle, Notif History Bell, Command Palette, Minimize, Close)
    local railBtn = makeChromeBtn("panel-left", 2, "Accent", function() return Locale.T("SidebarCollapseTip") end, function()
        window:SetSidebarCollapsed(not sidebarCollapsed)
    end)

    local bellBtn = nil
    bellBtn = makeChromeBtn("bell", 3, "Accent", function() return Locale.T("NotifHistoryTip") end, function()
        if library._popovers and library._notifications then
            library._popovers:OpenNotificationCenter(bellBtn, bellBtn, library._notifications)
        end
    end)
    -- Live unread notification indicator dot on Bell button
    local unreadDot = Utility.Create("Frame", {
        Size = UDim2.fromOffset(7, 7),
        Position = UDim2.new(1, -2, 0, 2),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = Themes.GetColor("Danger"),
        Visible = false,
        ZIndex = 8,
        Parent = bellBtn,
    })
    Utility.Corner(unreadDot, 4)
    if library._notifications and library._notifications.OnHistoryChanged then
        library._notifications.OnHistoryChanged:Connect(function(_, unread)
            if unreadDot and unreadDot.Parent then
                unreadDot.Visible = (unread and unread > 0)
            end
        end)
    end

    makeChromeBtn("command", 4, "Accent", function() return Locale.T("CommandPaletteTip") end, function()
        if library._overlays then library._overlays:OpenCommandPalette() end
    end)
    makeChromeBtn("minus", 5, "SurfaceHover", function() return Locale.T("MinimizeTip") end, function()
        window:SetMinimized(not window.Minimized)
    end)
    makeChromeBtn("x", 6, "Danger", function() return Locale.T("CloseTip") end, function()
        window:Hide()
    end)

    -- Auto-compact sidebar on small mobile viewports or restore persisted collapsed state
    local savedCollapsed = persistState and (UIState.Get("SidebarCollapsed", false) == true)
    if savedCollapsed or (Services.UserInputService.TouchEnabled and vp.X < 740) then
        task.defer(function()
            window:SetSidebarCollapsed(true)
        end)
    end

    -- Expose refs for Guided Spotlight Tour
    window._tourRefs = {
        Main = main,
        Header = header,
        Search = searchWrapRef,
        Sidebar = sidebar,
        Pages = pagesHolder,
        Rail = railBtn,
        Bell = bellBtn,
    }

    -- Restore persisted or configured animated background effect
    local initBgEff = opts.BackgroundEffect or (persistState and UIState.Get("BackgroundEffect", "Off") or "Off")
    if type(initBgEff) == "string" and initBgEff ~= "Off" then
        window:SetBackgroundEffect(initBgEff)
    else
        window._bgEffectMode = "Off"
    end

    -- Restore persisted or configured custom background image
    local initBg = opts.BackgroundImage or (persistState and UIState.Get("BackgroundImage", "") or "")
    local initBgOp = opts.BackgroundOpacity or (persistState and UIState.Get("BackgroundOpacity", 0.28) or 0.28)
    if type(initBg) == "string" and initBg ~= "" then
        window:SetBackgroundImage(initBg, initBgOp)
    else
        window._bgImageOpacity = math.clamp(tonumber(initBgOp) or 0.28, 0.05, 0.95)
    end

    Utility.Create("UIScale", { Scale = 1, Parent = main })
    if autoShow and (not Utility.PerformanceMode) then setBlur(true) end

    -- Cleanup blur & shadow on library unload
    library:OnUnload(function()
        if blurEffect and blurEffect.Parent then
            blurEffect:Destroy()
        end
        if dropShadow and dropShadow.Parent then
            dropShadow:Destroy()
        end
    end)

    table.insert(library._windows, window)
    return window
end

return Containers
