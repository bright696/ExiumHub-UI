-- ExiumHub UI Library | Components/Containers.lua
-- Window, Sidebar, Tabs, Left/Right/Full Groupboxes, Tabboxes, Live Search, Liquid Glass & Blur

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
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
        BackgroundTransparency = function(cur) return cur.CardTransparency or 0 end,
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
    if iconInput then
        local ic = Icons.Create(header, iconInput, 14, Themes.GetColor("Accent"), 8)
        if ic then
            ic.Position = UDim2.new(0, 12, 0.5, 0)
            ic.AnchorPoint = Vector2.new(0, 0.5)
            Themes.Register(ic, ic:IsA("ImageLabel") and { ImageColor3 = "Accent" } or { TextColor3 = "Accent" })
            titleX = 32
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
    }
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
        BackgroundTransparency = function(cur) return cur.CardTransparency or 0 end,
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
    local clampedW = math.min(winSize.X.Offset, math.max(vp.X - 32, 460))
    local clampedH = math.min(winSize.Y.Offset, math.max(vp.Y - 40, 340))
    local initPos = opts.Position
    if typeof(initPos) ~= "UDim2" then
        if center then
            initPos = UDim2.fromOffset(math.floor((vp.X - clampedW) / 2), math.floor((vp.Y - clampedH) / 2))
        else
            initPos = UDim2.fromOffset(120, 80)
        end
    end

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

    local mainStroke = Utility.Stroke(main, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(mainStroke, { Color = "Border" })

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
        BackgroundTransparency = function(cur) return cur.Glass and 0.32 or 0 end,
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
        BackgroundTransparency = function(cur) return cur.Glass and 1 or 0 end,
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

    -- Right Header Controls: Search Box + Cmd Palette Button + Minimize + Close
    local controlsRight = Utility.Create("Frame", {
        Size = UDim2.new(0, 320, 1, 0),
        Position = UDim2.new(1, -10, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        ZIndex = 6,
        Parent = header,
    })
    Utility.ListLayout(controlsRight, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local searchInput = nil
    if showSearch then
        local searchWrap = Utility.Create("Frame", {
            Size = UDim2.fromOffset(168, 28),
            LayoutOrder = 1,
            ZIndex = 6,
            Parent = controlsRight,
        })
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
            PlaceholderText = "Search... (Ctrl+K)",
            Font = Themes.Font,
            TextSize = 11,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
            Parent = searchWrap,
        })
        Themes.Register(searchInput, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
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
        BackgroundTransparency = function(cur) return cur.Glass and 0.35 or 0 end,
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
        BackgroundTransparency = function(cur) return cur.Glass and 1 or 0 end,
    })
    Themes.Register(sideRightMask, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return cur.Glass and 1 or 0 end,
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

    Utility.MakeDraggable(header, main, library._connMgr)

    -- Window Object
    local window = {
        Frame = main,
        Visible = autoShow,
        Minimized = false,
        _tabs = {},
        _activeTab = nil,
        _searchItems = {},
        _savedHeight = clampedH,
        _minToken = 0,
        _blurEffect = blurEffect,
    }

    if resizeGrip then
        Utility.MakeResizable(resizeGrip, main, Vector2.new(520, 360), Vector2.new(1180, 820), library._connMgr, function(_, newH)
            if window.Minimized then
                window.Minimized = false
                body.Visible = true
            end
            if newH >= 200 then
                window._savedHeight = newH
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

    function window:SelectTab(tab)
        if not tab then return end
        self._activeTab = tab
        for _, t in ipairs(self._tabs) do
            local isSel = (t == tab)
            t.Page.Visible = isSel
            Utility.Tween(t.Button, 0.16, {
                BackgroundTransparency = isSel and 0.84 or 1,
            })
            t.Button.BackgroundColor3 = Themes.GetColor("Accent")
            t.Indicator.Visible = isSel
            t.Label.TextColor3 = isSel and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
            t.Label.Font = isSel and Themes.FontBold or Themes.Font
            if t.Icon then
                local col = isSel and Themes.GetColor("Accent") or Themes.GetColor("TextMuted")
                if t.Icon:IsA("ImageLabel") then
                    t.Icon.ImageColor3 = col
                else
                    t.Icon.TextColor3 = col
                end
            end
        end
    end

    Themes.RegisterCallback(function()
        if main and main.Parent and window._activeTab then
            window:SelectTab(window._activeTab)
        end
    end)

    -- Sidebar Section Header (e.g. Window:AddTabSection("COMBAT"))
    function window:AddTabSection(secTitle)
        local lbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 22),
            BackgroundTransparency = 1,
            Text = "  " .. string.upper(tostring(secTitle or "SECTION")),
            Font = Themes.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 6,
            Parent = tabList,
        })
        Themes.Register(lbl, { TextColor3 = "TextDim" })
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
            Visible = false,
            ZIndex = 5,
            Parent = pagesHolder,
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
            Page = page,
            LeftColumn = leftCol,
            RightColumn = rightCol,
            FullSlot = fullSlot,
        }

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
        if #self._tabs == 1 then
            self:SelectTab(tab)
        end

        return tab
    end

    -- Window visibility & chrome methods
    function window:Show()
        self.Visible = true
        main.Visible = true
        setBlur(true)
        local sc = main:FindFirstChildOfClass("UIScale")
        if sc then
            sc.Scale = 0.96
            Utility.Tween(sc, fadeTime, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        end
    end

    function window:Hide()
        self.Visible = false
        setBlur(false)
        if library._popovers then library._popovers:Close() end
        main.Visible = false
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

    -- Centered Account Registration Incentive Pop-up (appears inside the UI Window for guest users!)
    function window:ShowAccountPromo(pCfg)
        pCfg = pCfg or {}
        if main:FindFirstChild("ExiumAccountPromoOverlay") then return end

        local signupUrl = tostring(pCfg.Url or "https://exium-hub.vercel.app/auth")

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
            Size = UDim2.fromOffset(396, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ClipsDescendants = true,
            ZIndex = 92,
            Parent = overlay,
        })
        Themes.Register(promoCard, { BackgroundColor3 = "SurfaceElevated" })
        Utility.Corner(promoCard, 12)
        local pStroke = Utility.Stroke(promoCard, Themes.GetColor("Accent"), 1.2, 0.28)
        Themes.Register(pStroke, { Color = "Accent" })
        local pScale = Utility.Create("UIScale", { Scale = 0.90, Parent = promoCard })

        -- Inset top gradient accent line
        local pGlow = Utility.Create("Frame", {
            Size = UDim2.new(1, -24, 0, 2),
            Position = UDim2.new(0, 12, 0, 0),
            BorderSizePixel = 0,
            ZIndex = 94,
            Parent = promoCard,
        })
        Themes.Register(pGlow, { BackgroundColor3 = "Accent" })
        Utility.Corner(pGlow, 2)
        local pGlowGrad = Utility.Gradient(pGlow, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)
        pGlowGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.12, 0),
            NumberSequenceKeypoint.new(0.88, 0),
            NumberSequenceKeypoint.new(1, 1),
        })

        local inner = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 93,
            Parent = promoCard,
        })
        Utility.Padding(inner, 18, 18, 16, 18)
        Utility.ListLayout(inner, 11)

        -- Header row with Gift icon badge + Title + Close button
        local pHeader = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 38),
            BackgroundTransparency = 1,
            ZIndex = 94,
            Parent = inner,
        })

        local giftBadge = Utility.Create("Frame", {
            Size = UDim2.fromOffset(36, 36),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            ZIndex = 94,
            Parent = pHeader,
        })
        Themes.Register(giftBadge, { BackgroundColor3 = "Accent" })
        Utility.Corner(giftBadge, 9)
        Utility.Gradient(giftBadge, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)
        local gIcon = Icons.Create(giftBadge, "gift", 18, Color3.fromRGB(255, 255, 255), 95)
        if gIcon then
            gIcon.Position = UDim2.fromScale(0.5, 0.5)
            gIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        local pTitle = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -74, 0, 18),
            Position = UDim2.new(0, 46, 0, 1),
            BackgroundTransparency = 1,
            Text = tostring(pCfg.Title or "Create an ExiumHub Account!"),
            Font = Themes.FontBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 94,
            Parent = pHeader,
        })
        Themes.Register(pTitle, { TextColor3 = "Text" })

        local pSub = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -74, 0, 14),
            Position = UDim2.new(0, 46, 0, 21),
            BackgroundTransparency = 1,
            Text = tostring(pCfg.Subtitle or "Sign up free on exium-hub.vercel.app & unlock prizes"),
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 94,
            Parent = pHeader,
        })
        Themes.Register(pSub, { TextColor3 = "TextMuted" })

        local closeX = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(24, 24),
            Position = UDim2.new(1, 0, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 0.65,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 95,
            Parent = pHeader,
        })
        Themes.Register(closeX, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(closeX, 6)
        local cxIc = Icons.Create(closeX, "x", 12, Themes.GetColor("TextMuted"), 96)
        if cxIc then
            cxIc.Position = UDim2.fromScale(0.5, 0.5)
            cxIc.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        -- Real ExiumHub Website Perks List
        local perksList = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 94,
            Parent = inner,
        })
        Utility.ListLayout(perksList, 6)

        local perks = pCfg.Perks or {
            { Icon = "flame", Color = "Warning", Title = "7-Day Check-In Streak", Desc = "Claim +2h up to +24h FREE bonus key time every day." },
            { Icon = "trophy", Color = "Accent", Title = "Weekly Leaderboard Prizes", Desc = "Top 25 players win up to +48h (2 days) free access weekly." },
            { Icon = "users", Color = "Success", Title = "Referral Rewards (+6h)", Desc = "Invite friends with your code and earn +6h free per friend." },
            { Icon = "shield", Color = "Info", Title = "Dashboard & HWID Control", Desc = "Custom site nickname, self-service HWID reset & support tickets." },
        }

        for _, perk in ipairs(perks) do
            local perkRow = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 40),
                ZIndex = 94,
                Parent = perksList,
            })
            Themes.Register(perkRow, { BackgroundColor3 = "InputBackground" })
            Utility.Corner(perkRow, 8)
            Utility.Stroke(perkRow, Themes.GetColor("Border"), 1, 0.45)

            local pCol = Themes.GetColor(perk.Color or "Accent")
            local pIcBox = Utility.Create("Frame", {
                Size = UDim2.fromOffset(26, 26),
                Position = UDim2.new(0, 8, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = pCol,
                BackgroundTransparency = 0.84,
                ZIndex = 95,
                Parent = perkRow,
            })
            Utility.Corner(pIcBox, 7)
            local pIc = Icons.Create(pIcBox, perk.Icon, 13, pCol, 96)
            if pIc then
                pIc.Position = UDim2.fromScale(0.5, 0.5)
                pIc.AnchorPoint = Vector2.new(0.5, 0.5)
            end

            local pt = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -48, 0, 15),
                Position = UDim2.new(0, 42, 0, 5),
                BackgroundTransparency = 1,
                Text = perk.Title,
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 95,
                Parent = perkRow,
            })
            Themes.Register(pt, { TextColor3 = "Text" })

            local pd = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -48, 0, 14),
                Position = UDim2.new(0, 42, 0, 21),
                BackgroundTransparency = 1,
                Text = perk.Desc,
                Font = Themes.Font,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 95,
                Parent = perkRow,
            })
            Themes.Register(pd, { TextColor3 = "TextMuted" })
        end

        -- Action Buttons Row
        local actions = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
            ZIndex = 94,
            Parent = inner,
        })

        local laterBtn = Utility.Create("TextButton", {
            Size = UDim2.new(0.42, -4, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            Text = "Maybe Later",
            Font = Themes.FontBold,
            TextSize = 11,
            AutoButtonColor = false,
            ZIndex = 95,
            Parent = actions,
        })
        Themes.Register(laterBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "TextMuted" })
        Utility.Corner(laterBtn, 8)

        local signupBtn = Utility.Create("TextButton", {
            Size = UDim2.new(0.58, -4, 1, 0),
            Position = UDim2.new(0.42, 4, 0, 0),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 95,
            Parent = actions,
        })
        Themes.Register(signupBtn, { BackgroundColor3 = "Accent" })
        Utility.Corner(signupBtn, 8)
        Utility.Gradient(signupBtn, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 25)
        local sbInner = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            ZIndex = 96,
            Parent = signupBtn,
        })
        Utility.ListLayout(sbInner, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
        Icons.Create(sbInner, "external-link", 12, Color3.fromRGB(255, 255, 255), 97)
        Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = "Create Free Account",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Themes.FontBold,
            TextSize = 11,
            ZIndex = 97,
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
        Utility.Tween(overlay, 0.22, { BackgroundTransparency = 0.45 })
        Utility.Tween(pScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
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

    -- Wire Chrome Buttons (Real PNG Icons)
    makeChromeBtn("command", 2, "Accent", "Command Palette (Ctrl+K)", function()
        if library._overlays then library._overlays:OpenCommandPalette() end
    end)
    makeChromeBtn("minus", 3, "SurfaceHover", "Minimize Window", function()
        window:SetMinimized(not window.Minimized)
    end)
    makeChromeBtn("x", 4, "Danger", "Hide Menu", function()
        window:Hide()
    end)

    Utility.Create("UIScale", { Scale = 1, Parent = main })
    if autoShow then setBlur(true) end

    -- Cleanup blur on library unload
    library:OnUnload(function()
        if blurEffect and blurEffect.Parent then
            blurEffect:Destroy()
        end
    end)

    table.insert(library._windows, window)
    return window
end

return Containers
