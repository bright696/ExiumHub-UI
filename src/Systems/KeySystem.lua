-- ExiumHub UI Library | Systems/KeySystem.lua
-- Built-in ExiumHub Key Verification Panel integrated directly with /api/access/validate

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")

local HttpService = Services.HttpService

local KeySystem = {}

local function getDeviceId()
    if type(gethwid) == "function" then
        local ok, id = pcall(gethwid)
        if ok and id and tostring(id) ~= "" then
            return tostring(id)
        end
    end
    local ok, cid = pcall(function()
        return game:GetService("RbxAnalyticsService"):GetClientId()
    end)
    if ok and cid then
        return tostring(cid)
    end
    return "unknown-device"
end

local function postJson(url, payload)
    local reqFn = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)

    local bodyStr = HttpService:JSONEncode(payload)
    if reqFn then
        local ok, res = pcall(reqFn, {
            Url = url,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = bodyStr,
        })
        if not ok or type(res) ~= "table" then
            return false, nil
        end
        return true, res.Body
    end

    local ok, raw = pcall(function()
        return HttpService:PostAsync(url, bodyStr, Enum.HttpContentType.ApplicationJson)
    end)
    return ok, raw
end

function KeySystem.Create(library, cfg)
    cfg = cfg or {}
    local title = tostring(cfg.Title or "ExiumHub")
    local subtitle = tostring(cfg.Subtitle or "Access Key Verification")
    local baseUrl = tostring(cfg.BaseUrl or "https://exium-hub.vercel.app"):gsub("/+$", "")
    local validateUrl = tostring(cfg.ValidateUrl or (baseUrl .. "/api/access/validate"))
    local portalUrl = tostring(cfg.PortalUrl or (baseUrl .. "/get-key"))
    local discordInvite = tostring(cfg.DiscordInvite or "https://discord.gg/EPd3t39G4m")
    local saveFolder = tostring(cfg.SaveFolder or "ExiumHub")
    local saveFile = tostring(cfg.SaveFile or (saveFolder .. "/key.txt"))
    local saveKey = (cfg.SaveKey ~= false)
    local autoVerify = (cfg.AutoVerify ~= false)
    local customVerify = cfg.CustomVerify
    local onSuccess = cfg.OnSuccess
    local onCancel = cfg.OnCancel

    if cfg.GlassMode == true then
        Themes.Apply("Exium Liquid Glass")
    elseif type(cfg.Theme) == "string" then
        Themes.Apply(cfg.Theme)
    end

    local function loadSavedKey()
        if getgenv and getgenv().ExiumKey and tostring(getgenv().ExiumKey) ~= "" then
            return tostring(getgenv().ExiumKey):gsub("%s+", "")
        end
        local saved = Services.FS.Read(saveFile)
        if type(saved) == "string" and saved ~= "" then
            return saved:gsub("%s+", "")
        end
        return ""
    end

    local function persistKey(k)
        if not saveKey then return end
        Services.FS.EnsureFolder(saveFolder)
        Services.FS.Write(saveFile, tostring(k))
        if getgenv then
            pcall(function() getgenv().ExiumKey = tostring(k) end)
        end
    end

    local function validateWithBackend(rawKey)
        local trimmed = tostring(rawKey or ""):gsub("%s+", "")
        if trimmed == "" then
            return false, "Please enter your access key.", nil
        end

        if type(customVerify) == "function" then
            local okCall, valid, msg, meta = pcall(customVerify, trimmed)
            if not okCall then
                return false, "Verification error.", nil
            end
            if valid then
                return true, msg or "Key verified!", type(meta) == "table" and meta or { key = trimmed }
            end
            return false, msg or "Invalid key.", nil
        end

        local ok, raw = postJson(validateUrl, {
            key = trimmed,
            hwid = getDeviceId(),
            ts = os.time(),
            nonce = HttpService:GenerateGUID(false),
        })
        if not ok or not raw then
            return false, "Could not reach ExiumHub server.", nil
        end

        local decOk, data = pcall(HttpService.JSONDecode, HttpService, raw)
        if not decOk or type(data) ~= "table" then
            return false, "Invalid server response.", nil
        end

        if data.valid == true then
            return true, "Key verified! Loading ExiumHub...", {
                Key = trimmed,
                ScriptToken = data.scriptToken,
                ExpiresAt = data.expiresAt,
                RemainingSeconds = (data.remainingSeconds ~= nil) and tonumber(data.remainingSeconds) or "lifetime",
                SiteUsername = data.username or data.nickname or data.siteUsername,
                Shared = data.shared == true,
                ValidatedAt = os.clock(),
            }
        end

        return false, tostring(data.error or "Invalid or expired key."), nil
    end

    -- Build Key System UI Modal
    local backdrop = Utility.Create("Frame", {
        Name = "ExiumKeySystem",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        ZIndex = 170,
        Parent = library._gui,
    })

    local card = Utility.Create("Frame", {
        Name = "KeyCard",
        Size = UDim2.fromOffset(420, 296),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        ClipsDescendants = true,
        ZIndex = 172,
        Parent = backdrop,
    })
    Themes.Register(card, {
        BackgroundColor3 = "Background",
        BackgroundTransparency = function(cur) return cur.Glass and 0.16 or 0.02 end,
    })
    Utility.Corner(card, 14)
    local cardStroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(cardStroke, { Color = "Border" })
    local cardScale = Utility.Create("UIScale", { Scale = 0.92, Parent = card })

    Themes.RegisterCallback(function(cur)
        if card and card.Parent then
            local isGlass = (cur.Glass == true)
            Utility.ApplyLiquidOptics(card, 14, isGlass)
            cardStroke.Enabled = not isGlass
        end
    end)

    -- Top gradient hairline (inset inside 14px rounded corners so it never overhangs)
    local topGlow = Utility.Create("Frame", {
        Size = UDim2.new(1, -28, 0, 2),
        Position = UDim2.new(0, 14, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 175,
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

    -- Draggable Header
    local header = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 56),
        Position = UDim2.new(0, 0, 0, 2),
        BackgroundTransparency = 1,
        ZIndex = 173,
        Parent = card,
    })

    local logoBox = Utility.Create("Frame", {
        Size = UDim2.fromOffset(34, 34),
        Position = UDim2.new(0, 18, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        ZIndex = 174,
        Parent = header,
    })
    Themes.Register(logoBox, { BackgroundColor3 = "Accent" })
    Utility.Corner(logoBox, 9)
    Utility.Gradient(logoBox, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)
    local logoIc = Icons.Create(logoBox, cfg.Icon or "key", 17, Color3.fromRGB(255, 255, 255), 175)
    if logoIc then
        logoIc.Position = UDim2.fromScale(0.5, 0.5)
        logoIc.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -110, 0, 18),
        Position = UDim2.new(0, 62, 0, 11),
        BackgroundTransparency = 1,
        Text = title,
        Font = Themes.FontBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 174,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    local subLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -110, 0, 14),
        Position = UDim2.new(0, 62, 0, 31),
        BackgroundTransparency = 1,
        Text = subtitle,
        Font = Themes.Font,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 174,
        Parent = header,
    })
    Themes.Register(subLbl, { TextColor3 = "TextMuted" })

    local closeBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.new(1, -18, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 0.65,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 174,
        Parent = header,
    })
    Themes.Register(closeBtn, { BackgroundColor3 = "SurfaceHover" })
    Utility.Corner(closeBtn, 6)
    local closeIc = Icons.Create(closeBtn, "x", 13, Themes.GetColor("TextMuted"), 175)
    if closeIc then
        closeIc.Position = UDim2.fromScale(0.5, 0.5)
        closeIc.AnchorPoint = Vector2.new(0.5, 0.5)
    end

    local hSep = Utility.Create("Frame", {
        Size = UDim2.new(1, -36, 0, 1),
        Position = UDim2.new(0, 18, 0, 58),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.55,
        ZIndex = 173,
        Parent = card,
    })
    Themes.Register(hSep, { BackgroundColor3 = "Border" })

    -- Body
    local body = Utility.Create("Frame", {
        Size = UDim2.new(1, -36, 1, -74),
        Position = UDim2.new(0, 18, 0, 66),
        BackgroundTransparency = 1,
        ZIndex = 173,
        Parent = card,
    })

    local noteLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        Text = tostring(cfg.Note or "Enter your ExiumHub access key below. Keys are automatically saved for faster login."),
        Font = Themes.Font,
        TextSize = 11,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 174,
        Parent = body,
    })
    Themes.Register(noteLbl, { TextColor3 = "TextMuted" })

    -- Key Input Box + Paste Button
    local inputWrap = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 38),
        Position = UDim2.new(0, 0, 0, 38),
        ZIndex = 174,
        Parent = body,
    })
    Themes.Register(inputWrap, { BackgroundColor3 = "InputBackground" })
    Utility.Corner(inputWrap, 8)
    local inpStroke = Utility.Stroke(inputWrap, Themes.GetColor("Border"), 1, 0.3)
    Themes.Register(inpStroke, { Color = "Border" })

    local keyInput = Utility.Create("TextBox", {
        Size = UDim2.new(1, -74, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = loadSavedKey(),
        PlaceholderText = "NXH-XXXX-XXXX-XXXX-XXXX",
        Font = Themes.FontMono,
        TextSize = 12,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        ZIndex = 175,
        Parent = inputWrap,
    })
    Themes.Register(keyInput, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })

    local pasteBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(54, 24),
        Position = UDim2.new(1, -7, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Text = "Paste",
        Font = Themes.FontBold,
        TextSize = 10,
        AutoButtonColor = false,
        ZIndex = 175,
        Parent = inputWrap,
    })
    Themes.Register(pasteBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "Text" })
    Utility.Corner(pasteBtn, 6)

    keyInput.Focused:Connect(function()
        Utility.Tween(inpStroke, 0.14, { Color = Themes.GetColor("Accent"), Transparency = 0.05 })
    end)
    keyInput.FocusLost:Connect(function()
        Utility.Tween(inpStroke, 0.14, { Color = Themes.GetColor("Border"), Transparency = 0.3 })
    end)
    pasteBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        local clip = Services.ReadClipboard()
        if clip and clip ~= "" then
            keyInput.Text = clip:gsub("%s+", "")
        end
    end)

    -- Status Feedback Label
    local statusLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18),
        Position = UDim2.new(0, 0, 0, 82),
        BackgroundTransparency = 1,
        Text = "",
        Font = Themes.FontBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 174,
        Parent = body,
    })
    Themes.Register(statusLbl, { TextColor3 = "TextMuted" })

    -- Primary Verify Button (child TextLabel keeps text crisp pure white above UIGradient)
    local verifyBtn = Utility.Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 38),
        Position = UDim2.new(0, 0, 0, 108),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 174,
        Parent = body,
    })
    Themes.Register(verifyBtn, { BackgroundColor3 = "Accent" })
    Utility.Corner(verifyBtn, 8)
    Utility.Gradient(verifyBtn, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 25)
    local verifyBtnLbl = Utility.Create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "Verify Access Key",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Themes.FontBold,
        TextSize = 13,
        ZIndex = 175,
        Parent = verifyBtn,
    })

    -- Secondary Bottom Row: Get Key + Join Discord (Real Discord PNG!)
    local getKeyBtn = Utility.Create("TextButton", {
        Size = UDim2.new(0.5, -4, 0, 34),
        Position = UDim2.new(0, 0, 0, 156),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 174,
        Parent = body,
    })
    Themes.Register(getKeyBtn, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(getKeyBtn, 8)
    Utility.Stroke(getKeyBtn, Themes.GetColor("Border"), 1, 0.35)
    local gkInner = Utility.Create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 175,
        Parent = getKeyBtn,
    })
    Utility.ListLayout(gkInner, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
    Icons.Create(gkInner, "external-link", 13, Themes.GetColor("Text"), 176)
    local gkTxt = Utility.Create("TextLabel", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "Get Key",
        Font = Themes.FontBold,
        TextSize = 12,
        ZIndex = 176,
        Parent = gkInner,
    })
    Themes.Register(gkTxt, { TextColor3 = "Text" })

    local discordBtn = Utility.Create("TextButton", {
        Size = UDim2.new(0.5, -4, 0, 34),
        Position = UDim2.new(0.5, 4, 0, 156),
        BackgroundColor3 = Color3.fromRGB(88, 101, 242),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 174,
        Parent = body,
    })
    Utility.Corner(discordBtn, 8)
    Utility.Gradient(discordBtn, Color3.fromRGB(88, 101, 242), Color3.fromRGB(64, 78, 212), 35)
    local dcInner = Utility.Create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        ZIndex = 175,
        Parent = discordBtn,
    })
    Utility.ListLayout(dcInner, 7, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
    Icons.Create(dcInner, "discord", 15, Color3.fromRGB(255, 255, 255), 176)
    Utility.Create("TextLabel", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "Join Discord",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Themes.FontBold,
        TextSize = 12,
        ZIndex = 176,
        Parent = dcInner,
    })

    Utility.MakeDraggable(header, card, library._connMgr)

    -- Animate In
    Utility.Tween(backdrop, 0.24, { BackgroundTransparency = 0.42 })
    Utility.Tween(cardScale, 0.28, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    local finished = false
    local resultOk = false
    local resultAuth = nil
    local busy = false

    local function closeModal(passed, authData)
        if finished then return end
        finished = true
        resultOk = passed
        resultAuth = authData
        Utility.Tween(backdrop, 0.2, { BackgroundTransparency = 1 })
        Utility.Tween(cardScale, 0.2, { Scale = 0.92 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.22, function()
            if backdrop and backdrop.Parent then
                backdrop:Destroy()
            end
        end)
        if passed and type(onSuccess) == "function" then
            task.spawn(onSuccess, authData)
        elseif not passed and type(onCancel) == "function" then
            task.spawn(onCancel)
        end
    end

    local function setStatus(msg, token)
        statusLbl.Text = tostring(msg or "")
        statusLbl.TextColor3 = Themes.GetColor(token or "TextMuted")
    end

    local function shakeCard()
        local basePos = card.Position
        for _, dx in ipairs({ -8, 8, -6, 6, -3, 0 }) do
            card.Position = UDim2.new(basePos.X.Scale, basePos.X.Offset + dx, basePos.Y.Scale, basePos.Y.Offset)
            task.wait(0.035)
        end
    end

    local function attemptVerify(candidate)
        if busy or finished then return end
        busy = true
        verifyBtnLbl.Text = "Verifying..."
        setStatus("Contacting ExiumHub server...", "Info")

        task.spawn(function()
            local ok, msg, authData = validateWithBackend(candidate)
            if ok then
                persistKey(candidate)
                library._sessionAuth = authData
                if getgenv and authData then
                    pcall(function()
                        if authData.RemainingSeconds then getgenv().ExiumRemainingSeconds = authData.RemainingSeconds end
                        if authData.SiteUsername then getgenv().ExiumUsername = authData.SiteUsername end
                    end)
                end
                setStatus(msg, "Success")
                verifyBtnLbl.Text = "Verified!"
                library:Notify({
                    Title = title,
                    Description = msg,
                    Type = "Success",
                    Icon = "key",
                    Time = 3,
                })
                task.wait(0.45)
                closeModal(true, authData)
            else
                setStatus(msg, "Danger")
                verifyBtnLbl.Text = "Verify Access Key"
                busy = false
                shakeCard()
            end
        end)
    end

    verifyBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        attemptVerify(keyInput.Text)
    end)

    keyInput.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            attemptVerify(keyInput.Text)
        end
    end)

    getKeyBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        Services.CopyToClipboard(portalUrl)
        setStatus("Key portal URL copied to clipboard!", "Info")
        library:Notify({
            Title = "Get Key",
            Description = "Copied <b>" .. portalUrl .. "</b> to your clipboard.",
            Type = "Info",
            Icon = "key",
            Time = 4,
        })
    end)

    discordBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        Services.CopyToClipboard(discordInvite)
        setStatus("Discord invite copied to clipboard!", "Success")
        library:Notify({
            Title = "Discord Invite Copied",
            Description = "Copied <b>" .. discordInvite .. "</b> to your clipboard!",
            Type = "Success",
            Icon = "discord",
            Time = 3.5,
        })
    end)

    closeBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        closeModal(false, nil)
    end)

    -- Auto-verify saved key on startup if enabled
    if autoVerify and keyInput.Text ~= "" then
        attemptVerify(keyInput.Text)
    end

    -- Block & return (ok, authData) unless user supplied an async OnSuccess callback or WaitForKey == false
    local shouldWait = (cfg.WaitForKey ~= false) and (type(onSuccess) ~= "function")
    if shouldWait then
        while not finished and not library.Unloaded do
            task.wait(0.05)
        end
        return resultOk, resultAuth
    end

    return {
        Close = function() closeModal(false, nil) end,
        Verify = attemptVerify,
    }
end

return KeySystem
