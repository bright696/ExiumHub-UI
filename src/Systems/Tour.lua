-- ExiumHub UI Library | Systems/Tour.lua
-- Interactive Spotlight Guided Onboarding Tour with 4-quadrant dim cutout & floating step card

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")
local UIState = __exium_require("Core/UIState")

local Tour = {}

local activeTour = nil

function Tour.Stop()
    if activeTour and activeTour.Parent then
        pcall(function() activeTour:Destroy() end)
    end
    activeTour = nil
end

function Tour.Start(library, steps, opts)
    opts = opts or {}
    if not library or not library._gui then return end
    if type(steps) ~= "table" or #steps == 0 then return end

    Tour.Stop()

    local gui = library._gui
    local root = Utility.Create("Frame", {
        Name = "ExiumGuidedTour",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 220,
        Parent = gui,
    })
    activeTour = root

    local function getDPI()
        local sc = gui:FindFirstChild("ExiumDPIScale")
        if sc and sc:IsA("UIScale") and sc.Scale > 0 then
            return sc.Scale
        end
        return 1
    end

    -- 4-quadrant dim backdrop so the spotlighted target remains 100% crisp & un-dimmed!
    local function makeDim(name)
        return Utility.Create("TextButton", {
            Name = name,
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = 0.46,
            BorderSizePixel = 0,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 221,
            Parent = root,
        })
    end
    local dimTop = makeDim("DimTop")
    local dimBot = makeDim("DimBot")
    local dimLeft = makeDim("DimLeft")
    local dimRight = makeDim("DimRight")

    -- Glowing Spotlight Ring around target
    local spotRing = Utility.Create("Frame", {
        Name = "SpotlightRing",
        BackgroundTransparency = 1,
        ZIndex = 223,
        Parent = root,
    })
    Utility.Corner(spotRing, 10)
    local spotStroke = Utility.Stroke(spotRing, Themes.GetColor("Accent"), 2.4, 0.05)
    Themes.Register(spotStroke, { Color = "Accent" })

    -- Floating Step Card
    local CARD_W = 304
    local card = Utility.Create("Frame", {
        Name = "TourStepCard",
        Size = UDim2.new(0, CARD_W, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ClipsDescendants = true,
        ZIndex = 226,
        Parent = root,
    })
    Themes.Register(card, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(card, 12)
    local cardStroke = Utility.Stroke(card, Themes.GetColor("Accent"), 1.3, 0.25)
    Themes.Register(cardStroke, { Color = "Accent" })
    local cardScale = Utility.Create("UIScale", { Scale = 0.94, Parent = card })

    -- Top gradient bar inside card
    local topGlow = Utility.Create("Frame", {
        Size = UDim2.new(1, -20, 0, 2),
        Position = UDim2.new(0, 10, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 228,
        Parent = card,
    })
    Themes.Register(topGlow, { BackgroundColor3 = "Accent" })
    Utility.Corner(topGlow, 2)
    Utility.Gradient(topGlow, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)

    local body = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 227,
        Parent = card,
    })
    Utility.Padding(body, 14, 14, 14, 14)
    Utility.ListLayout(body, 8)

    -- Header row (STEP badge + Skip button)
    local hdr = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        ZIndex = 228,
        Parent = body,
    })
    local stepPill = Utility.Create("TextLabel", {
        Size = UDim2.new(0, 0, 0, 18),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = Themes.GetColor("Accent"),
        BackgroundTransparency = 0.80,
        Text = " STEP 1 / 5 ",
        TextColor3 = Themes.GetColor("Accent"),
        Font = Themes.FontBold,
        TextSize = 9,
        ZIndex = 229,
        Parent = hdr,
    })
    Utility.Corner(stepPill, 5)
    Utility.Padding(stepPill, 0, 6, 0, 6)

    local isTR = (Locale.Current == "TR")
    local skipBtn = Utility.Create("TextButton", {
        Size = UDim2.new(0, 66, 0, 20),
        Position = UDim2.new(1, 0, 0, 0),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        Text = isTR and "Turu Gec" or "Skip Tour",
        Font = Themes.FontBold,
        TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Right,
        AutoButtonColor = false,
        ZIndex = 229,
        Parent = hdr,
    })
    Themes.Register(skipBtn, { TextColor3 = "TextDim" })

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "",
        Font = Themes.FontBold,
        TextSize = 14,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 228,
        Parent = body,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    local descLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = "",
        Font = Themes.Font,
        TextSize = 11,
        TextWrapped = true,
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 228,
        Parent = body,
    })
    Themes.Register(descLbl, { TextColor3 = "TextMuted" })

    -- Footer row (dots + Back / Next buttons)
    local footer = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        ZIndex = 228,
        Parent = body,
    })

    local dotsWrap = Utility.Create("Frame", {
        Size = UDim2.new(0, 110, 1, 0),
        BackgroundTransparency = 1,
        ZIndex = 229,
        Parent = footer,
    })
    Utility.ListLayout(dotsWrap, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    local dots = {}
    for i = 1, #steps do
        local d = Utility.Create("Frame", {
            Size = UDim2.fromOffset(6, 6),
            BackgroundColor3 = Themes.GetColor("BorderStrong"),
            ZIndex = 230,
            Parent = dotsWrap,
        })
        Utility.Corner(d, 3)
        table.insert(dots, d)
    end

    local backBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(62, 26),
        Position = UDim2.new(1, -86, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Text = isTR and "Geri" or "Back",
        Font = Themes.FontBold,
        TextSize = 11,
        AutoButtonColor = false,
        ZIndex = 229,
        Parent = footer,
    })
    Themes.Register(backBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "TextMuted" })
    Utility.Corner(backBtn, 7)

    local nextBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(80, 26),
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Text = isTR and "Ileri" or "Next",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Themes.FontBold,
        TextSize = 11,
        AutoButtonColor = false,
        ZIndex = 229,
        Parent = footer,
    })
    Themes.Register(nextBtn, { BackgroundColor3 = "Accent" })
    Utility.Corner(nextBtn, 7)

    local currentIdx = 1

    local function finishTour()
        UIState.Set("TourCompleted", true)
        if type(opts.OnFinish) == "function" then
            pcall(opts.OnFinish)
        end
        Tour.Stop()
    end

    local function renderStep(idx)
        currentIdx = math.clamp(idx, 1, #steps)
        local step = steps[currentIdx]
        if type(step.OnEnter) == "function" then
            pcall(step.OnEnter)
        end

        stepPill.Text = string.format(isTR and " ADIM %d / %d " or " STEP %d / %d ", currentIdx, #steps)
        titleLbl.Text = tostring(step.Title or "")
        descLbl.Text = tostring(step.Description or "")
        backBtn.Visible = (currentIdx > 1)
        if currentIdx == #steps then
            nextBtn.Text = isTR and "Bitir" or "Finish!"
        else
            nextBtn.Text = isTR and "Ileri" or "Next"
        end

        local acc = Themes.GetColor("Accent")
        local dimDot = Themes.GetColor("BorderStrong")
        for i, d in ipairs(dots) do
            local isCur = (i == currentIdx)
            Utility.Tween(d, 0.16, {
                Size = UDim2.fromOffset(isCur and 16 or 6, 6),
                BackgroundColor3 = isCur and acc or dimDot,
            })
        end

        -- Resolve target GuiObject (can be Instance or getter function)
        local target = (type(step.Target) == "function") and step.Target() or step.Target
        local dpi = getDPI()
        local vp = Utility.GetViewportSize()
        local vpW = vp.X / dpi
        local vpH = vp.Y / dpi
        local rootPos = root.AbsolutePosition

        local tx, ty, tw, th = vpW * 0.5 - 150, vpH * 0.5 - 60, 300, 120
        local hasTarget = (typeof(target) == "Instance" and target:IsA("GuiObject") and target.Visible)
        if hasTarget then
            local pad = tonumber(step.Padding) or 5
            tx = (target.AbsolutePosition.X - rootPos.X) / dpi - pad
            ty = (target.AbsolutePosition.Y - rootPos.Y) / dpi - pad
            tw = target.AbsoluteSize.X / dpi + pad * 2
            th = target.AbsoluteSize.Y / dpi + pad * 2
        end

        tx = math.clamp(tx, 0, vpW)
        ty = math.clamp(ty, 0, vpH)
        tw = math.clamp(tw, 0, vpW - tx)
        th = math.clamp(th, 0, vpH - ty)

        if hasTarget then
            spotRing.Visible = true
            Utility.Tween(spotRing, 0.24, {
                Position = UDim2.fromOffset(math.floor(tx), math.floor(ty)),
                Size = UDim2.fromOffset(math.floor(tw), math.floor(th)),
            }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

            dimTop.Position = UDim2.fromOffset(0, 0)
            dimTop.Size = UDim2.fromOffset(math.ceil(vpW), math.max(0, math.floor(ty)))

            dimBot.Position = UDim2.fromOffset(0, math.floor(ty + th))
            dimBot.Size = UDim2.fromOffset(math.ceil(vpW), math.max(0, math.ceil(vpH - (ty + th))))

            dimLeft.Position = UDim2.fromOffset(0, math.floor(ty))
            dimLeft.Size = UDim2.fromOffset(math.max(0, math.floor(tx)), math.floor(th))

            dimRight.Position = UDim2.fromOffset(math.floor(tx + tw), math.floor(ty))
            dimRight.Size = UDim2.fromOffset(math.max(0, math.ceil(vpW - (tx + tw))), math.floor(th))
        else
            spotRing.Visible = false
            dimTop.Position = UDim2.fromOffset(0, 0)
            dimTop.Size = UDim2.fromScale(1, 1)
            dimBot.Size = UDim2.fromOffset(0, 0)
            dimLeft.Size = UDim2.fromOffset(0, 0)
            dimRight.Size = UDim2.fromOffset(0, 0)
        end

        -- Position step card cleanly below, above, or beside the spotlight
        local estCardH = 148
        local cx, cy
        if hasTarget then
            cx = math.clamp(tx + tw * 0.5 - CARD_W * 0.5, 12, math.max(12, vpW - CARD_W - 12))
            if ty + th + 12 + estCardH <= vpH then
                cy = ty + th + 12
            elseif ty - 12 - estCardH >= 12 then
                cy = ty - 12 - estCardH
            elseif tx + tw + 12 + CARD_W <= vpW then
                cx = tx + tw + 12
                cy = math.clamp(ty, 12, math.max(12, vpH - estCardH - 12))
            else
                cx = math.max(12, tx - CARD_W - 12)
                cy = math.clamp(ty, 12, math.max(12, vpH - estCardH - 12))
            end
        else
            cx = math.floor((vpW - CARD_W) * 0.5)
            cy = math.floor((vpH - estCardH) * 0.5)
        end

        Utility.Tween(card, 0.24, {
            Position = UDim2.fromOffset(math.floor(cx), math.floor(cy)),
        }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    end

    skipBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        finishTour()
    end)
    backBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        if currentIdx > 1 then renderStep(currentIdx - 1) end
    end)
    nextBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        if currentIdx < #steps then
            renderStep(currentIdx + 1)
        else
            finishTour()
        end
    end)

    Utility.Tween(cardScale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    renderStep(1)
end

-- Built-in 5-step Guided Tour for any ExiumHub Window (EN / TR localized)
function Tour.StartDefault(library, window, opts)
    local win = window or (library and library._windows and library._windows[1])
    if not win or not win._tourRefs then return end
    local refs = win._tourRefs
    local isTR = (Locale.Current == "TR")

    local steps = {
        {
            Title = isTR and "ExiumHub UI'ya Hos Geldin!" or "Welcome to ExiumHub UI!",
            Description = isTR
                and "Kisa bir turla onemli kisayollari taniyalim. Menuyu istedigin zaman <b>RCtrl</b> tusuyla acip kapatabilirsin."
                or "Let's take a quick tour of the key features. Press <b>RCtrl</b> anytime to toggle the window.",
            Target = refs.Main,
            Padding = 4,
        },
        {
            Title = isTR and "Anlik Arama & Komut Paleti" or "Instant Search & Command Palette",
            Description = isTR
                and "Buradan tum sekmelerdeki ayarlari aninda filtreleyebilir veya <b>Ctrl+K</b> ile hizli komut paletini acabilirsin."
                or "Filter every control across all tabs live here, or press <b>Ctrl+K</b> to launch the Command Palette.",
            Target = refs.Search or refs.Header,
            Padding = 6,
        },
        {
            Title = isTR and "Kenar Cubugu & Favoriler" or "Sidebar & Favorites Tab",
            Description = isTR
                and "Her kartin solundaki <b>Yildiz</b> ikonuna basarak veya herhangi bir ayara <b>Sag Tiklayarak</b> Favorilere sabitleyebilir, degeri kopyalayabilir veya sifirlayabilirsin."
                or "Click the <b>Star</b> on any card header or <b>Right-Click</b> any control to pin to Favorites, reset to default, or copy its value.",
            Target = refs.Sidebar,
            Padding = 4,
        },
        {
            Title = isTR and "Bildirim Gecmisi & Dar Mod" or "Notification History & Compact Rail",
            Description = isTR
                and "Zil ikonu tum eski bildirimleri saklar. Yanindaki buton ile kenar cubugunu dar ikon moduna alabilirsin."
                or "The Bell keeps all past notifications. Use the Sidebar toggle button right next to it for compact icon-rail mode.",
            Target = refs.Bell or refs.Rail or refs.Header,
            Padding = 8,
        },
        {
            Title = isTR and "Temalar, Arka Plan & Performans" or "Themes, Backgrounds & Performance",
            Description = isTR
                and "<b>Settings</b> sekmesinde 21 gorsel tema, ozel arka plan resmi, <b>Aurora/Parcacik</b> efektleri, ses paketleri ve <b>Performans Modu</b> seni bekliyor!"
                or "Visit <b>Settings</b> for the Visual Theme Gallery, custom background images, <b>Aurora/Particles</b> effects, sound profiles & <b>Performance Mode</b>!",
            Target = refs.Pages,
            Padding = 4,
        },
    }

    Tour.Start(library, steps, opts)
end

return Tour
