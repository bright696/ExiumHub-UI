-- ExiumHub UI Library | Components/Elements.lua
-- Complete suite of 18+ interactive UI controls with full Obsidian/Linoria drop-in compatibility

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")

local UserInputService = Services.UserInputService
local Players = Services.Players
local Teams = Services.Teams
local RunService = Services.RunService
local HttpService = Services.HttpService

-- Default active ExiumHub supported games catalog for Game Showcase Marquee
local DEFAULT_EXIUM_GAMES = {
    { id = "bloxstrike",          name = "Bloxstrike",              placeId = 114234929420007 },
    { id = "rochess",             name = "RoChess!",                placeId = 130878180532794 },
    { id = "loottoforge",         name = "Loot to Forge",           placeId = 118805555015549 },
    { id = "castforfish",         name = "Cast for Fish",           placeId = 131424283721618 },
    { id = "voxelwars",           name = "Voxel Wars",              placeId = 78884249003161 },
    { id = "snipeforanimals",     name = "Snipe for Animals",       placeId = 134649509355224 },
    { id = "coldwar",             name = "Cold War",                placeId = 13687899540, universeId = 4750561026 },
    { id = "rideapet",            name = "Ride a Pet",              placeId = 124216119978534 },
    { id = "stealanegg",          name = "Steal an Egg",            placeId = 107778070777162 },
    { id = "murderarena",         name = "Murder Arena",            universeId = 10755048940 },
    { id = "fearlesscontract",    name = "Fearless Contract",       universeId = 10768266283 },
    { id = "shovelthesnow",       name = "Shovel the Snow",         universeId = 10774468452 },
    { id = "unboxingsimulator",   name = "Unboxing Simulator",      universeId = 1091907805 },
    { id = "animepixellegends",   name = "Anime Pixel Legends",     placeId = 127888232241302, universeId = 10774764208 },
    { id = "throwaneggintospace", name = "Throw An Egg Into Space", placeId = 128516664027669, universeId = 10775691788 },
}

local function formatCountdown(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local days = math.floor(sec / 86400)
    local hours = math.floor((sec % 86400) / 3600)
    local mins = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if days > 0 then
        return string.format("%dd %02dh %02dm %02ds", days, hours, mins, s)
    end
    return string.format("%02dh %02dm %02ds", hours, mins, s)
end

local function httpRequestJson(method, url, bodyTable)
    local reqFn = (type(request) == "function" and request)
        or (type(http_request) == "function" and http_request)
        or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
    if reqFn then
        local payload = {
            Url = url,
            Method = method or "GET",
            Headers = { ["Content-Type"] = "application/json" },
        }
        if bodyTable then
            payload.Body = HttpService:JSONEncode(bodyTable)
        end
        local ok, res = pcall(reqFn, payload)
        if ok and type(res) == "table" and type(res.Body) == "string" then
            local decOk, data = pcall(HttpService.JSONDecode, HttpService, res.Body)
            if decOk and type(data) == "table" then
                return true, data
            end
        end
        return false, nil
    end
    if method == "GET" then
        local ok, raw = pcall(function() return game:HttpGet(url) end)
        if ok and type(raw) == "string" then
            local decOk, data = pcall(HttpService.JSONDecode, HttpService, raw)
            if decOk and type(data) == "table" then
                return true, data
            end
        end
    end
    return false, nil
end

local Elements = {}

-- Helper to bind inline addons (AddColorPicker / AddKeyPicker) to Toggle or Label rows
local function attachAddonHost(element, addonContainer, ctx)
    function element:AddColorPicker(idx, cfg)
        return Elements._createInlineColorPicker(ctx, addonContainer, idx, cfg)
    end
    function element:AddKeyPicker(idx, cfg)
        return Elements._createInlineKeyPicker(ctx, addonContainer, idx, cfg, element)
    end
    function element:AddTooltip(text)
        if ctx.Library._tooltip and element.Holder then
            ctx.Library._tooltip:Bind(element.Holder, text)
        end
        return element
    end
end

-- Helper to register searchable items for Window live search
local function registerSearchable(ctx, holder, labelText)
    if ctx.Window and ctx.Window._registerSearchItem then
        ctx.Window._registerSearchItem(ctx.Window, {
            Holder = holder,
            Text = string.lower(tostring(labelText or "")),
            Tab = ctx.Tab,
            Groupbox = ctx.Groupbox,
        })
    end
end

-- Helper to format any control's value cleanly for clipboard copy
local function formatControlValue(val)
    if type(val) == "table" then
        local arr = {}
        local isArray = (#val > 0)
        if isArray then
            for _, v in ipairs(val) do table.insert(arr, tostring(v)) end
        else
            for k, v in pairs(val) do
                if v == true then table.insert(arr, tostring(k)) else table.insert(arr, tostring(k) .. "=" .. tostring(v)) end
            end
        end
        return table.concat(arr, ", ")
    end
    return tostring(val)
end

-- Helper to bind Rich Right-Click Context Menu (Pin to Favorites, Reset to Default, Copy Value)
local function bindFavoritePin(ctx, triggerGui, favSpec)
    if not triggerGui or not ctx.Window or ctx.IsFavorites then return end
    local lib = ctx.Library
    local function openContextMenu()
        local isTR = (Locale.Current == "TR")
        local items = {}

        if favSpec.Title and tostring(favSpec.Title) ~= "" then
            table.insert(items, { Header = tostring(favSpec.Title) })
        end

        local canPin = (favSpec.CanPin ~= false) and (ctx.Window.ToggleFavorite ~= nil) and (favSpec.Kind ~= nil)
        if canPin then
            local isPinned = ctx.Window:IsFavorited(favSpec.Id)
            table.insert(items, {
                Text = isPinned and Locale.T("UnpinFromFavorites") or Locale.T("PinToFavorites"),
                Icon = "star",
                Color = isPinned and "Warning" or "Accent",
                Callback = function()
                    ctx.Window:ToggleFavorite(favSpec)
                end,
            })

            if lib._quickDock then
                local inDock = lib._quickDock:HasItem(favSpec.Id)
                table.insert(items, {
                    Text = inDock
                        and (isTR and "Quick Dock'tan Kaldir" or "Remove from Quick Dock")
                        or (isTR and "Quick Dock'a Ekle" or "Add to Quick Dock"),
                    Icon = "pin",
                    Color = inDock and "Warning" or "Accent",
                    Callback = function()
                        lib._quickDock:ToggleItem(favSpec)
                    end,
                })
            end
        end

        local hasReset = (favSpec.Default ~= nil) and favSpec.Source and type(favSpec.Source.SetValue) == "function"
        local hasCopy = favSpec.Source and (favSpec.Source.Value ~= nil)
        if canPin and (hasReset or hasCopy) then
            table.insert(items, { Divider = true })
        end

        if hasReset then
            table.insert(items, {
                Text = isTR and "Varsayilana Sifirla" or "Reset to Default",
                Icon = "rotate-ccw",
                Color = "Text",
                Callback = function()
                    local def = favSpec.Default
                    if type(def) == "table" then def = table.clone(def) end
                    favSpec.Source:SetValue(def)
                    lib:Notify({
                        Title = isTR and "Sifirlandi" or "Reset to Default",
                        Description = tostring(favSpec.Title or "Control") .. (isTR and " varsayilan degere donduruldu." or " restored to default."),
                        Type = "Info",
                        Time = 2.2,
                    })
                end,
            })
        end

        if hasCopy then
            table.insert(items, {
                Text = isTR and "Degeri Kopyala" or "Copy Value",
                Icon = "copy",
                Color = "TextMuted",
                Callback = function()
                    local str = formatControlValue(favSpec.Source.Value)
                    Services.CopyToClipboard(str)
                    lib:Notify({
                        Title = isTR and "Kopyalandi" or "Value Copied",
                        Description = "<b>" .. Utility.EscapeRichText(str) .. "</b>",
                        Type = "Success",
                        Time = 2.2,
                    })
                end,
            })
        end

        if #items > 0 then
            lib._popovers:OpenContextMenu(favSpec, triggerGui, items)
        end
    end
    if triggerGui:IsA("GuiButton") then
        triggerGui.MouseButton2Click:Connect(openContextMenu)
    else
        triggerGui.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton2 then
                openContextMenu()
            end
        end)
    end
end

-- ============================================================================
-- INLINE COLOR PICKER (Chained on Toggle / Label, or standalone row)
-- ============================================================================
function Elements._createInlineColorPicker(ctx, parent, idx, cfg)
    cfg = cfg or {}
    local lib = ctx.Library
    local defaultColor = cfg.Default or Themes.GetColor("Accent")
    local hasAlpha = (cfg.Transparency ~= nil)
    local transparency = cfg.Transparency or 0

    local swatch = Utility.Create("TextButton", {
        Name = "ColorSwatch_" .. tostring(idx),
        Size = UDim2.fromOffset(24, 15),
        BackgroundColor3 = defaultColor,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 12,
        Parent = parent,
    })
    Utility.Corner(swatch, 4)
    local swStroke = Utility.Stroke(swatch, Color3.fromRGB(255, 255, 255), 1, 0.72)

    local picker = {
        Type = "ColorPicker",
        Index = idx,
        Value = defaultColor,
        Transparency = hasAlpha and transparency or nil,
        Title = cfg.Title or tostring(idx),
        Holder = swatch,
        _callbacks = {},
    }
    if type(cfg.Callback) == "function" then
        table.insert(picker._callbacks, cfg.Callback)
    end

    local function fireChanged()
        for _, fn in ipairs(picker._callbacks) do
            task.spawn(fn, picker.Value, picker.Transparency)
        end
        lib._notifyDependencyUpdate()
    end

    function picker:OnChanged(fn)
        if type(fn) == "function" then
            table.insert(self._callbacks, fn)
        end
        return self
    end

    function picker:SetValueRGB(color, trans)
        if typeof(color) == "Color3" then
            self.Value = color
            swatch.BackgroundColor3 = color
        end
        if hasAlpha and type(trans) == "number" then
            self.Transparency = math.clamp(trans, 0, 1)
        end
        fireChanged()
    end

    function picker:SetValue(hsvTable, trans)
        if typeof(hsvTable) == "Color3" then
            self:SetValueRGB(hsvTable, trans)
        elseif type(hsvTable) == "table" then
            local c = Color3.fromHSV(hsvTable[1] or 0, hsvTable[2] or 1, hsvTable[3] or 1)
            self:SetValueRGB(c, trans)
        end
    end

    swatch.MouseEnter:Connect(function()
        Utility.Tween(swStroke, 0.12, { Transparency = 0.2 })
    end)
    swatch.MouseLeave:Connect(function()
        Utility.Tween(swStroke, 0.12, { Transparency = 0.72 })
    end)
    swatch.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        lib._popovers:OpenColorPicker(picker, swatch, {
            Title = picker.Title,
            Color = picker.Value,
            Transparency = picker.Transparency,
            OnChanged = function(c, a)
                picker:SetValueRGB(c, a)
            end,
        })
    end)

    if idx then
        lib.Options[idx] = picker
    end
    return picker
end

-- ============================================================================
-- INLINE KEY PICKER (Chained on Toggle / Label, or standalone row)
-- ============================================================================
function Elements._createInlineKeyPicker(ctx, parent, idx, cfg, hostElement)
    cfg = cfg or {}
    local lib = ctx.Library
    local mode = cfg.Mode or "Toggle" -- "Toggle", "Hold", "Always"
    local defaultKey = Utility.NormalizeKeyName(cfg.Default or "None")
    local syncToggle = cfg.SyncToggleState == true

    local pill = Utility.Create("TextButton", {
        Name = "KeyPill_" .. tostring(idx),
        Size = UDim2.new(0, 0, 0, 18),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = Utility.DisplayKeyName(defaultKey),
        Font = Themes.FontBold,
        TextSize = 10,
        AutoButtonColor = false,
        ZIndex = 12,
        Parent = parent,
    })
    Themes.Register(pill, { BackgroundColor3 = "InputBackground", TextColor3 = "TextMuted" })
    Utility.Corner(pill, 5)
    local pillStroke = Utility.Stroke(pill, Themes.GetColor("Border"), 1, 0.35)
    Themes.Register(pillStroke, { Color = "Border" })
    Utility.Padding(pill, 0, 6, 0, 6)

    local kp = {
        Type = "KeyPicker",
        Index = idx,
        Value = defaultKey,
        Mode = mode,
        Text = cfg.Text or tostring(idx),
        NoUI = cfg.NoUI == true,
        SyncToggleState = syncToggle,
        Toggled = (mode == "Always") or (syncToggle and hostElement ~= nil and hostElement.Value == true),
        _holding = false,
        _picking = false,
        Holder = pill,
        _clickCallbacks = {},
        _changeCallbacks = {},
    }
    if type(cfg.Callback) == "function" then
        table.insert(kp._clickCallbacks, cfg.Callback)
    end
    if type(cfg.ChangedCallback) == "function" then
        table.insert(kp._changeCallbacks, cfg.ChangedCallback)
    end

    local function updatePill()
        if kp._picking then
            pill.Text = "..."
            pill.TextColor3 = Themes.GetColor("Accent")
        else
            pill.Text = Utility.DisplayKeyName(kp.Value)
            pill.TextColor3 = Themes.GetColor("TextMuted")
        end
        if lib._overlays then
            lib._overlays:RefreshKeybinds()
        end
    end

    function kp:GetState()
        if self.Mode == "Always" then
            return true
        elseif self.Mode == "Hold" then
            return self._holding
        else
            return self.Toggled
        end
    end

    function kp:OnClick(fn)
        if type(fn) == "function" then
            table.insert(self._clickCallbacks, fn)
        end
        return self
    end

    function kp:OnChanged(fn)
        if type(fn) == "function" then
            table.insert(self._changeCallbacks, fn)
        end
        return self
    end

    function kp:SetValue(data)
        if type(data) == "table" then
            if data[1] ~= nil then self.Value = Utility.NormalizeKeyName(data[1]) end
            if data[2] ~= nil then self.Mode = tostring(data[2]) end
        elseif type(data) == "string" or typeof(data) == "EnumItem" then
            self.Value = Utility.NormalizeKeyName(data)
        end
        if self.Mode == "Always" then
            self.Toggled = true
        end
        updatePill()
        for _, fn in ipairs(self._changeCallbacks) do
            task.spawn(fn, self.Value, self.Mode)
        end
    end

    pill.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        kp._picking = true
        updatePill()
    end)

    pill.MouseButton2Click:Connect(function()
        Utility.PlaySound("Click")
        lib._popovers:OpenKeybindMenu(kp, pill, kp.Mode, function(choice)
            if choice == "Clear" then
                kp:SetValue({ "None", kp.Mode })
            else
                kp:SetValue({ kp.Value, choice })
            end
        end)
    end)

    -- Global input listener for binding & activation
    local c1 = UserInputService.InputBegan:Connect(function(input, gp)
        if kp._picking then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                kp._picking = false
                if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
                    kp:SetValue({ "None", kp.Mode })
                else
                    kp:SetValue({ input.KeyCode.Name, kp.Mode })
                end
                return
            elseif input.UserInputType == Enum.UserInputType.MouseButton1
                or input.UserInputType == Enum.UserInputType.MouseButton2
                or input.UserInputType == Enum.UserInputType.MouseButton3 then
                kp._picking = false
                kp:SetValue({ Utility.NormalizeKeyName(input.UserInputType), kp.Mode })
                return
            end
        end

        if gp then return end
        if not Utility.InputMatchesKey(input, kp.Value) then return end

        -- If this KeyPicker is the Library.ToggleKeybind, toggle the UI!
        if lib.ToggleKeybind == kp then
            lib:Toggle()
            return
        end

        if kp.Mode == "Hold" then
            kp._holding = true
            if syncToggle and hostElement and hostElement.SetValue then
                hostElement:SetValue(true)
            end
            for _, fn in ipairs(kp._clickCallbacks) do
                task.spawn(fn, true)
            end
            if lib._overlays then lib._overlays:RefreshKeybinds() end
        elseif kp.Mode == "Toggle" then
            kp.Toggled = not kp.Toggled
            if syncToggle and hostElement and hostElement.SetValue then
                hostElement:SetValue(kp.Toggled)
            end
            for _, fn in ipairs(kp._clickCallbacks) do
                task.spawn(fn, kp.Toggled)
            end
            if lib._overlays then lib._overlays:RefreshKeybinds() end
        end
    end)

    local c2 = UserInputService.InputEnded:Connect(function(input)
        if kp.Mode == "Hold" and kp._holding and Utility.InputMatchesKey(input, kp.Value) then
            kp._holding = false
            if syncToggle and hostElement and hostElement.SetValue then
                hostElement:SetValue(false)
            end
            for _, fn in ipairs(kp._clickCallbacks) do
                task.spawn(fn, false)
            end
            if lib._overlays then lib._overlays:RefreshKeybinds() end
        end
    end)

    lib._connMgr:Add(c1)
    lib._connMgr:Add(c2)

    if syncToggle and hostElement and type(hostElement.OnChanged) == "function" then
        hostElement:OnChanged(function(val)
            kp.Toggled = (val == true)
            if lib._overlays then lib._overlays:RefreshKeybinds() end
        end)
    end

    if idx then
        lib.Options[idx] = kp
    end
    updatePill()
    return kp
end

-- ============================================================================
-- MIXIN ATTACHED TO ALL ELEMENT CONTAINERS (Groupbox, Tabbox Tab, DependencyBox)
-- ============================================================================
function Elements.Attach(target, containerFrame, ctx)
    local lib = ctx.Library

    -- 1. ADD TOGGLE (Animated Pill Switch + Risky + Chainable Addons)
    function target:AddToggle(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Toggle_" .. tostring(math.random(10000, 99999)))
        end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx)
        local value = cfg.Default == true
        local disabled = cfg.Disabled == true
        local risky = cfg.Risky == true
        local checkboxStyle = cfg.Style == "Checkbox"

        local row = Utility.Create("TextButton", {
            Name = "Toggle_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(row, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(row, 6)

        -- Left indicator (Pill Switch or Checkbox)
        local track, knob, checkMark
        if checkboxStyle then
            track = Utility.Create("Frame", {
                Size = UDim2.fromOffset(17, 17),
                Position = UDim2.new(0, 4, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                ZIndex = 11,
                Parent = row,
            })
            Utility.Corner(track, 5)
            checkMark = Icons.Create(track, "check", 11, Color3.fromRGB(255, 255, 255), 12)
            if checkMark then
                checkMark.Position = UDim2.fromScale(0.5, 0.5)
                checkMark.AnchorPoint = Vector2.new(0.5, 0.5)
                checkMark.ImageTransparency = value and 0 or 1
            end
        else
            track = Utility.Create("Frame", {
                Size = UDim2.fromOffset(34, 18),
                Position = UDim2.new(0, 4, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                ZIndex = 11,
                Parent = row,
            })
            Utility.Corner(track, 9)
            knob = Utility.Create("Frame", {
                Size = UDim2.fromOffset(12, 12),
                Position = value and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                ZIndex = 12,
                Parent = track,
            })
            Utility.Corner(knob, 6)
        end

        local trackStroke = Utility.Stroke(track, Themes.GetColor("Border"), 1, 0.35)

        local labelOffset = checkboxStyle and 28 or 46
        local lbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -(labelOffset + 76), 1, 0),
            Position = UDim2.new(0, labelOffset, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = row,
        })

        local addonHolder = Utility.Create("Frame", {
            Name = "Addons",
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -4, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = row,
        })
        Utility.ListLayout(addonHolder, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

        local toggle = {
            Type = "Toggle",
            Index = idx,
            Text = text,
            TabName = ctx.Tab and ctx.Tab.Name or nil,
            Value = value,
            Disabled = disabled,
            Locked = cfg.Locked == true,
            LockReason = cfg.LockReason,
            Holder = row,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(toggle._callbacks, cfg.Callback)
        end

        -- Optional Feature Badge ("NEW" / "BETA" / "PRO" / "VIP") inside addonHolder
        if cfg.Badge and tostring(cfg.Badge) ~= "" then
            local bText = string.upper(tostring(cfg.Badge))
            local bTok = cfg.BadgeColor or ((bText == "NEW") and "Success") or ((bText == "BETA") and "Warning") or "Accent"
            local bCol = Themes.GetColor(bTok)
            local bPill = Utility.Create("TextLabel", {
                Name = "FeatureBadge",
                Size = UDim2.new(0, 0, 0, 15),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = bCol,
                BackgroundTransparency = 0.80,
                Text = " " .. bText .. " ",
                TextColor3 = bCol,
                Font = Themes.FontBold,
                TextSize = 8,
                LayoutOrder = -2,
                ZIndex = 12,
                Parent = addonHolder,
            })
            Utility.Corner(bPill, 4)
        end

        -- Optional Locked Icon indicator inside addonHolder
        local lockIcon = Icons.Create(addonHolder, "lock", 12, Themes.GetColor("Warning"), 12)
        if lockIcon then
            lockIcon.LayoutOrder = -3
            lockIcon.Visible = toggle.Locked
        end

        local function render(animate)
            local dur = animate and 0.16 or 0
            local onColor = risky and Themes.GetColor("Danger") or Themes.GetColor("Accent")
            local offColor = Themes.GetColor("InputBackground")
            Utility.Tween(track, dur, {
                BackgroundColor3 = toggle.Value and onColor or offColor,
            })
            trackStroke.Color = toggle.Value and onColor or Themes.GetColor("Border")
            trackStroke.Transparency = toggle.Value and 0.15 or 0.35

            if checkboxStyle and checkMark then
                Utility.Tween(checkMark, dur, { ImageTransparency = toggle.Value and 0 or 1 })
            elseif knob then
                Utility.Tween(knob, dur, {
                    Position = toggle.Value and UDim2.new(1, -15, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
                })
            end

            if lockIcon then lockIcon.Visible = toggle.Locked end
            if toggle.Disabled or toggle.Locked then
                lbl.TextColor3 = Themes.GetColor("TextDim")
            elseif risky then
                lbl.TextColor3 = toggle.Value and Themes.GetColor("Danger") or Themes.GetColor("Warning")
            else
                lbl.TextColor3 = toggle.Value and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
            end
        end

        Themes.RegisterCallback(function()
            if row and row.Parent then render(false) end
        end)

        function toggle:SetValue(newVal, silent)
            local b = (newVal == true)
            if self.Value == b and not silent then
                render(true)
                return
            end
            self.Value = b
            render(true)
            if not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, self.Value)
                end
            end
            lib._notifyDependencyUpdate()
        end

        function toggle:OnChanged(fn)
            if type(fn) == "function" then
                table.insert(self._callbacks, fn)
            end
            return self
        end

        function toggle:SetText(s)
            self.Text = tostring(s)
            lbl.Text = self.Text
            return self
        end

        function toggle:SetDisabled(b)
            self.Disabled = (b == true)
            render(false)
            return self
        end

        function toggle:SetLocked(b, reason)
            self.Locked = (b == true)
            if reason ~= nil then self.LockReason = tostring(reason) end
            render(false)
            return self
        end

        row.MouseEnter:Connect(function()
            if not toggle.Disabled then
                Utility.Tween(row, 0.1, { BackgroundTransparency = 0.55 })
            end
        end)
        row.MouseLeave:Connect(function()
            Utility.Tween(row, 0.1, { BackgroundTransparency = 1 })
        end)
        row.MouseButton1Click:Connect(function()
            if toggle.Disabled then return end
            if toggle.Locked then
                Utility.PlaySound("Click")
                lib:Notify({
                    Title = (Locale.Current == "TR") and "Kilitli Ozellik" or "Locked Feature",
                    Description = tostring(toggle.LockReason or ((Locale.Current == "TR") and "Bu ozellik icin ExiumHub hesabi veya ust plan gerekir." or "This feature requires a linked ExiumHub account or higher tier.")),
                    Type = "Warning",
                    Icon = "lock",
                    Time = 3.5,
                })
                return
            end
            Utility.PlaySound("Toggle")
            toggle:SetValue(not toggle.Value)
        end)

        attachAddonHost(toggle, addonHolder, ctx)
        if cfg.Tooltip then toggle:AddTooltip(cfg.Tooltip) end
        registerSearchable(ctx, row, text)
        bindFavoritePin(ctx, row, {
            Id = "Toggle_" .. tostring(idx or text),
            Kind = "Toggle",
            Title = text,
            Source = toggle,
            Default = defaultVal,
        })

        if idx and not ctx.IsFavorites then lib.Toggles[idx] = toggle end
        return toggle
    end

    -- 2. ADD CHECKBOX (Checkbox visual variant)
    function target:AddCheckbox(idx, cfg)
        if type(idx) == "table" then
            idx.Style = "Checkbox"
            return self:AddToggle(idx)
        end
        cfg = cfg or {}
        cfg.Style = "Checkbox"
        return self:AddToggle(idx, cfg)
    end

    -- 3. ADD SLIDER (Smooth Gradient Fill + Click-to-Type Inline Numeric Editing!)
    function target:AddSlider(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Slider_" .. tostring(math.random(10000, 99999)))
        end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx)
        local minVal = tonumber(cfg.Min) or 0
        local maxVal = tonumber(cfg.Max) or 100
        local rounding = tonumber(cfg.Rounding) or 0
        local suffix = tostring(cfg.Suffix or "")
        local prefix = tostring(cfg.Prefix or "")
        local hideMax = cfg.HideMax == true
        local compact = cfg.Compact == true
        local defaultVal = math.clamp(tonumber(cfg.Default) or minVal, minVal, maxVal)

        local holder = Utility.Create("Frame", {
            Name = "Slider_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, compact and 26 or 40),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local headerRow = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Visible = not compact,
            ZIndex = 11,
            Parent = holder,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -80, 1, 0),
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = headerRow,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        -- Editable numeric readout (click to type exact number!)
        local valueBox = Utility.Create("TextBox", {
            Size = UDim2.new(0, 76, 1, 0),
            Position = UDim2.new(1, -78, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            Font = Themes.FontBold,
            TextSize = 11,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 12,
            Parent = headerRow,
        })
        Themes.Register(valueBox, { TextColor3 = "Accent" })

        local trackBtn = Utility.Create("TextButton", {
            Size = UDim2.new(1, -4, 0, compact and 20 or 16),
            Position = UDim2.new(0, 2, 0, compact and 3 or 21),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 11,
            Parent = holder,
        })

        local track = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, compact and 16 or 6),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            ZIndex = 11,
            Parent = trackBtn,
        })
        Themes.Register(track, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(track, compact and 5 or 3)
        local trackStroke = Utility.Stroke(track, Themes.GetColor("Border"), 1, 0.45)
        Themes.Register(trackStroke, { Color = "Border" })

        local fill = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 12,
            Parent = track,
        })
        Themes.Register(fill, { BackgroundColor3 = "Accent" })
        Utility.Corner(fill, compact and 5 or 3)
        local fillGrad = Utility.Gradient(fill, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)

        local thumb = nil
        if not compact then
            thumb = Utility.Create("Frame", {
                Size = UDim2.fromOffset(12, 12),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                ZIndex = 13,
                Parent = track,
            })
            Utility.Corner(thumb, 6)
            local thumbStroke = Utility.Stroke(thumb, Themes.GetColor("Accent"), 1.6, 0.05)
            Themes.Register(thumbStroke, { Color = "Accent" })
        end

        local compactOverlay = nil
        if compact then
            compactOverlay = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -12, 1, 0),
                Position = UDim2.new(0, 6, 0, 0),
                BackgroundTransparency = 1,
                Text = "",
                Font = Themes.FontBold,
                TextSize = 11,
                ZIndex = 14,
                Parent = track,
            })
            Themes.Register(compactOverlay, { TextColor3 = "Text" })
        end

        local slider = {
            Type = "Slider",
            Index = idx,
            Text = text,
            Value = Utility.Round(defaultVal, rounding),
            Min = minVal,
            Max = maxVal,
            Rounding = rounding,
            Holder = holder,
            _dragging = false,
            _callbacks = {},
            _releaseCallbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(slider._callbacks, cfg.Callback)
        end
        if type(cfg.OnRelease) == "function" then
            table.insert(slider._releaseCallbacks, cfg.OnRelease)
        end

        local function formatVal(v)
            local formatted = prefix .. Utility.FormatNumber(v, slider.Rounding) .. suffix
            if not hideMax and not compact then
                return formatted .. "/" .. Utility.FormatNumber(slider.Max, slider.Rounding) .. suffix
            end
            return formatted
        end

        local function render(animate)
            local span = math.max(slider.Max - slider.Min, 0.0001)
            local pct = math.clamp((slider.Value - slider.Min) / span, 0, 1)
            local dur = animate and 0.08 or 0
            Utility.Tween(fill, dur, { Size = UDim2.new(pct, 0, 1, 0) })
            if thumb then
                Utility.Tween(thumb, dur, { Position = UDim2.new(pct, 0, 0.5, 0) })
            end
            local txt = formatVal(slider.Value)
            valueBox.Text = txt
            if compactOverlay then
                compactOverlay.Text = text .. ": " .. prefix .. Utility.FormatNumber(slider.Value, slider.Rounding) .. suffix
            end
        end

        Themes.RegisterCallback(function(cur)
            if fillGrad and fillGrad.Parent then
                fillGrad.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, cur.Accent),
                    ColorSequenceKeypoint.new(1, cur.AccentSecondary),
                })
            end
        end)

        function slider:SetValue(num, silent)
            local n = tonumber(num)
            if not n then return end
            n = Utility.Round(math.clamp(n, self.Min, self.Max), self.Rounding)
            local changed = (n ~= self.Value)
            self.Value = n
            render(true)
            if changed and not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, self.Value)
                end
                lib._notifyDependencyUpdate()
            end
        end

        function slider:SetMin(n)
            self.Min = tonumber(n) or self.Min
            self:SetValue(math.clamp(self.Value, self.Min, self.Max), true)
        end

        function slider:SetMax(n)
            self.Max = tonumber(n) or self.Max
            self:SetValue(math.clamp(self.Value, self.Min, self.Max), true)
        end

        function slider:OnChanged(fn)
            if type(fn) == "function" then
                table.insert(self._callbacks, fn)
            end
            return self
        end

        function slider:OnRelease(fn)
            if type(fn) == "function" then
                table.insert(self._releaseCallbacks, fn)
            end
            return self
        end
        slider.OnReleased = slider.OnRelease

        local function fireRelease()
            for _, fn in ipairs(slider._releaseCallbacks) do
                task.spawn(fn, slider.Value)
            end
        end

        local dragging = false
        local function updateFromX(xPos)
            local absX = track.AbsolutePosition.X
            local absW = math.max(track.AbsoluteSize.X, 1)
            local pct = math.clamp((xPos - absX) / absW, 0, 1)
            local raw = slider.Min + (slider.Max - slider.Min) * pct
            slider:SetValue(raw)
        end

        trackBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                slider._dragging = true
                updateFromX(inp.Position.X)
                if thumb then Utility.Tween(thumb, 0.1, { Size = UDim2.fromOffset(14, 14) }) end
            end
        end)

        local moveConn = UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                updateFromX(inp.Position.X)
            end
        end)
        local endConn = UserInputService.InputEnded:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                slider._dragging = false
                if thumb then Utility.Tween(thumb, 0.1, { Size = UDim2.fromOffset(12, 12) }) end
                fireRelease()
            end
        end)
        lib._connMgr:Add(moveConn)
        lib._connMgr:Add(endConn)

        valueBox.Focused:Connect(function()
            valueBox.Text = Utility.FormatNumber(slider.Value, slider.Rounding)
        end)
        valueBox.FocusLost:Connect(function()
            local num = tonumber(valueBox.Text:match("[-%d%.]+"))
            if num then
                slider:SetValue(num)
                fireRelease()
            else
                render(false)
            end
        end)

        render(false)
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text)
        bindFavoritePin(ctx, holder, {
            Id = "Slider_" .. tostring(idx or text),
            Kind = "Slider",
            Title = text,
            Source = slider,
            Default = Utility.Round(defaultVal, rounding),
            Suffix = suffix,
            Prefix = prefix,
        })

        if idx and not ctx.IsFavorites then lib.Options[idx] = slider end
        return slider
    end

    -- 4. ADD RANGE SLIDER (Dual-Handle Min/Max Range)
    function target:AddRangeSlider(idx, cfg)
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx)
        local minBound = tonumber(cfg.Min) or 0
        local maxBound = tonumber(cfg.Max) or 100
        local rounding = tonumber(cfg.Rounding) or 0
        local suffix = tostring(cfg.Suffix or "")
        local def = cfg.Default or { Min = minBound, Max = maxBound }
        local low = math.clamp(tonumber(def.Min or def[1]) or minBound, minBound, maxBound)
        local high = math.clamp(tonumber(def.Max or def[2]) or maxBound, low, maxBound)

        local holder = Utility.Create("Frame", {
            Name = "RangeSlider_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 40),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -96, 0, 18),
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        local valLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 92, 0, 18),
            Position = UDim2.new(1, -94, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            Font = Themes.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(valLbl, { TextColor3 = "Accent" })

        local trackBtn = Utility.Create("TextButton", {
            Size = UDim2.new(1, -4, 0, 16),
            Position = UDim2.new(0, 2, 0, 21),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 11,
            Parent = holder,
        })

        local track = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 6),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            ZIndex = 11,
            Parent = trackBtn,
        })
        Themes.Register(track, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(track, 3)

        local fill = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 12,
            Parent = track,
        })
        Themes.Register(fill, { BackgroundColor3 = "Accent" })
        Utility.Corner(fill, 3)

        local thumbL = Utility.Create("Frame", {
            Size = UDim2.fromOffset(12, 12),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 13,
            Parent = track,
        })
        Utility.Corner(thumbL, 6)
        Utility.Stroke(thumbL, Themes.GetColor("Accent"), 1.5, 0.05)

        local thumbR = Utility.Create("Frame", {
            Size = UDim2.fromOffset(12, 12),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 13,
            Parent = track,
        })
        Utility.Corner(thumbR, 6)
        Utility.Stroke(thumbR, Themes.GetColor("Accent"), 1.5, 0.05)

        local range = {
            Type = "RangeSlider",
            Index = idx,
            Value = { Min = low, Max = high },
            Min = minBound,
            Max = maxBound,
            Rounding = rounding,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then table.insert(range._callbacks, cfg.Callback) end

        local function render()
            local span = math.max(range.Max - range.Min, 0.0001)
            local pL = (range.Value.Min - range.Min) / span
            local pR = (range.Value.Max - range.Min) / span
            fill.Position = UDim2.new(pL, 0, 0, 0)
            fill.Size = UDim2.new(math.max(pR - pL, 0), 0, 1, 0)
            thumbL.Position = UDim2.new(pL, 0, 0.5, 0)
            thumbR.Position = UDim2.new(pR, 0, 0.5, 0)
            valLbl.Text = Utility.FormatNumber(range.Value.Min, rounding) .. suffix .. " - " .. Utility.FormatNumber(range.Value.Max, rounding) .. suffix
        end

        function range:SetValue(tbl, silent)
            if type(tbl) ~= "table" then return end
            local lo = Utility.Round(math.clamp(tonumber(tbl.Min or tbl[1]) or self.Value.Min, self.Min, self.Max), self.Rounding)
            local hi = Utility.Round(math.clamp(tonumber(tbl.Max or tbl[2]) or self.Value.Max, lo, self.Max), self.Rounding)
            self.Value = { Min = lo, Max = hi }
            render()
            if not silent then
                for _, fn in ipairs(self._callbacks) do task.spawn(fn, self.Value) end
            end
        end

        function range:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        local activeHandle = nil
        local function update(xPos)
            local pct = math.clamp((xPos - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
            local raw = Utility.Round(range.Min + (range.Max - range.Min) * pct, range.Rounding)
            if activeHandle == "L" then
                range:SetValue({ Min = math.min(raw, range.Value.Max), Max = range.Value.Max })
            elseif activeHandle == "R" then
                range:SetValue({ Min = range.Value.Min, Max = math.max(raw, range.Value.Min) })
            end
        end

        trackBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                local distL = math.abs(inp.Position.X - thumbL.AbsolutePosition.X)
                local distR = math.abs(inp.Position.X - thumbR.AbsolutePosition.X)
                activeHandle = (distL <= distR) and "L" or "R"
                update(inp.Position.X)
            end
        end)
        lib._connMgr:Add(UserInputService.InputChanged:Connect(function(inp)
            if activeHandle and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                update(inp.Position.X)
            end
        end))
        lib._connMgr:Add(UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                activeHandle = nil
            end
        end))

        render()
        registerSearchable(ctx, holder, text)
        if idx then lib.Options[idx] = range end
        return range
    end

    -- 5. ADD DROPDOWN (Single / Multi / Searchable / SpecialType Player & Team)
    function target:AddDropdown(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Dropdown_" .. tostring(math.random(10000, 99999)))
        end
        cfg = cfg or {}
        local text = cfg.Text
        local isMulti = cfg.Multi == true
        local allowNull = cfg.AllowNull == true
        local specialType = cfg.SpecialType -- "Player" or "Team"
        local values = {}

        local function fetchSpecialValues()
            local list = {}
            if specialType == "Player" then
                for _, p in ipairs(Players:GetPlayers()) do
                    if not (cfg.ExcludeLocalPlayer and p == Players.LocalPlayer) then
                        table.insert(list, p.Name)
                    end
                end
            elseif specialType == "Team" then
                for _, t in ipairs(Teams:GetTeams()) do
                    table.insert(list, t.Name)
                end
            end
            return list
        end

        if specialType then
            values = fetchSpecialValues()
        elseif type(cfg.Values) == "table" then
            values = table.clone(cfg.Values)
        end

        local hasLabel = (text ~= nil and tostring(text) ~= "")
        local holder = Utility.Create("Frame", {
            Name = "Dropdown_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, hasLabel and 48 or 30),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        if hasLabel then
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16),
                Position = UDim2.new(0, 2, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(text),
                Font = Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextMuted" })
        end

        local btn = Utility.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 28),
            Position = UDim2.new(0, 0, 0, hasLabel and 19 or 1),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(btn, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(btn, 7)
        local stroke = Utility.Stroke(btn, Themes.GetColor("Border"), 1, 0.35)
        Themes.Register(stroke, { Color = "Border" })

        local valLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -30, 1, 0),
            Position = UDim2.new(0, 10, 0, 0),
            BackgroundTransparency = 1,
            Text = "--",
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 12,
            Parent = btn,
        })
        Themes.Register(valLbl, { TextColor3 = "Text" })

        local chevron = Icons.Create(btn, "chevron-down", 13, Themes.GetColor("TextMuted"), 12)
        if chevron then
            chevron.Position = UDim2.new(1, -14, 0.5, 0)
            chevron.AnchorPoint = Vector2.new(0.5, 0.5)
            Themes.Register(chevron, { ImageColor3 = "TextMuted" })
        end

        local dropdown = {
            Type = "Dropdown",
            Index = idx,
            Text = tostring(text or idx),
            Multi = isMulti,
            Values = values,
            Value = isMulti and {} or nil,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(dropdown._callbacks, cfg.Callback)
        end

        -- Initialize default value(s)
        if isMulti then
            if type(cfg.Default) == "table" then
                for k, v in pairs(cfg.Default) do
                    if type(k) == "number" and type(v) == "string" then
                        dropdown.Value[v] = true
                    elseif v == true then
                        dropdown.Value[tostring(k)] = true
                    end
                end
            elseif type(cfg.Default) == "string" then
                dropdown.Value[cfg.Default] = true
            end
        else
            if type(cfg.Default) == "number" then
                dropdown.Value = values[cfg.Default]
            elseif cfg.Default ~= nil then
                dropdown.Value = cfg.Default
            elseif not allowNull and #values > 0 then
                dropdown.Value = values[1]
            end
        end

        local function updateDisplay()
            if dropdown.Multi then
                local selected = {}
                for _, v in ipairs(dropdown.Values) do
                    if dropdown.Value[v] then
                        table.insert(selected, tostring(v))
                    end
                end
                -- Also include any key set in Value not yet in Values
                for k, on in pairs(dropdown.Value) do
                    if on and not table.find(selected, tostring(k)) then
                        table.insert(selected, tostring(k))
                    end
                end
                valLbl.Text = (#selected > 0) and table.concat(selected, ", ") or "None"
                valLbl.TextColor3 = (#selected > 0) and Themes.GetColor("Text") or Themes.GetColor("TextDim")
            else
                if dropdown.Value ~= nil and tostring(dropdown.Value) ~= "" then
                    valLbl.Text = tostring(dropdown.Value)
                    valLbl.TextColor3 = Themes.GetColor("Text")
                else
                    valLbl.Text = "Select..."
                    valLbl.TextColor3 = Themes.GetColor("TextDim")
                end
            end
        end

        function dropdown:SetValue(val, silent)
            if self.Multi then
                local map = {}
                if type(val) == "table" then
                    for k, v in pairs(val) do
                        if type(k) == "number" then
                            map[v] = true
                        elseif v then
                            map[k] = true
                        end
                    end
                elseif val ~= nil then
                    map[val] = true
                end
                self.Value = map
            else
                if type(val) == "number" and self.Values[val] ~= nil then
                    self.Value = self.Values[val]
                else
                    self.Value = val
                end
            end
            updateDisplay()
            if not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, self.Value)
                end
                lib._notifyDependencyUpdate()
            end
        end

        function dropdown:SetValues(newList)
            self.Values = type(newList) == "table" and table.clone(newList) or {}
            if not self.Multi and self.Value ~= nil and not table.find(self.Values, self.Value) then
                self.Value = allowNull and nil or self.Values[1]
            end
            updateDisplay()
        end

        function dropdown:AddValues(extra)
            if type(extra) == "table" then
                for _, v in ipairs(extra) do
                    if not table.find(self.Values, v) then
                        table.insert(self.Values, v)
                    end
                end
            elseif extra ~= nil and not table.find(self.Values, extra) then
                table.insert(self.Values, extra)
            end
            updateDisplay()
        end

        function dropdown:OnChanged(fn)
            if type(fn) == "function" then
                table.insert(self._callbacks, fn)
            end
            return self
        end

        -- Auto-sync Player / Team special dropdowns
        if specialType == "Player" then
            lib._connMgr:Add(Players.PlayerAdded:Connect(function() dropdown:SetValues(fetchSpecialValues()) end))
            lib._connMgr:Add(Players.PlayerRemoving:Connect(function() task.defer(function() dropdown:SetValues(fetchSpecialValues()) end) end))
        elseif specialType == "Team" then
            lib._connMgr:Add(Teams.ChildAdded:Connect(function() dropdown:SetValues(fetchSpecialValues()) end))
            lib._connMgr:Add(Teams.ChildRemoved:Connect(function() task.defer(function() dropdown:SetValues(fetchSpecialValues()) end) end))
        end

        btn.MouseEnter:Connect(function()
            Utility.Tween(stroke, 0.12, { Color = Themes.GetColor("BorderStrong"), Transparency = 0.25 })
        end)
        btn.MouseLeave:Connect(function()
            if not lib._popovers:IsOpenFor(dropdown) then
                Utility.Tween(stroke, 0.12, { Color = Themes.GetColor("Border"), Transparency = 0.35 })
            end
        end)

        btn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            if specialType then
                dropdown.Values = fetchSpecialValues()
            end
            Utility.Tween(chevron, 0.16, { Rotation = 180 })
            lib._popovers:OpenDropdown(dropdown, btn, {
                Values = dropdown.Values,
                Multi = dropdown.Multi,
                Searchable = cfg.Searchable,
                MaxVisible = cfg.MaxVisibleDropdownItems or 7,
                IsSelected = function(v)
                    if dropdown.Multi then
                        return dropdown.Value[v] == true
                    end
                    return dropdown.Value == v
                end,
                OnSelect = function(v)
                    if dropdown.Multi then
                        dropdown.Value[v] = not dropdown.Value[v]
                        if not dropdown.Value[v] then dropdown.Value[v] = nil end
                        updateDisplay()
                        for _, fn in ipairs(dropdown._callbacks) do task.spawn(fn, dropdown.Value) end
                        lib._notifyDependencyUpdate()
                    else
                        if allowNull and dropdown.Value == v then
                            dropdown:SetValue(nil)
                        else
                            dropdown:SetValue(v)
                        end
                    end
                end,
                OnClose = function()
                    Utility.Tween(chevron, 0.16, { Rotation = 0 })
                    Utility.Tween(stroke, 0.12, { Color = Themes.GetColor("Border"), Transparency = 0.35 })
                end,
            })
        end)

        updateDisplay()
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text or idx)
        bindFavoritePin(ctx, dropBtn, {
            Id = "Dropdown_" .. tostring(idx or text),
            Title = tostring(text or idx),
            Source = dropdown,
            Default = cfg.Default,
            CanPin = false,
        })

        if idx then lib.Options[idx] = dropdown end
        return dropdown
    end

    -- 6. ADD INPUT / TEXTBOX
    function target:AddInput(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Input_" .. tostring(math.random(10000, 99999)))
        end
        cfg = cfg or {}
        local text = cfg.Text
        local hasLabel = (text ~= nil and tostring(text) ~= "")
        local numeric = cfg.Numeric == true
        local finishedOnly = cfg.Finished == true
        local defaultVal = tostring(cfg.Default or "")

        local holder = Utility.Create("Frame", {
            Name = "Input_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, hasLabel and 48 or 30),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        if hasLabel then
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16),
                Position = UDim2.new(0, 2, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(text),
                Font = Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextMuted" })
        end

        local boxWrap = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 28),
            Position = UDim2.new(0, 0, 0, hasLabel and 19 or 1),
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(boxWrap, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(boxWrap, 7)
        local stroke = Utility.Stroke(boxWrap, Themes.GetColor("Border"), 1, 0.35)
        Themes.Register(stroke, { Color = "Border" })

        local tb = Utility.Create("TextBox", {
            Size = UDim2.new(1, -16, 1, 0),
            Position = UDim2.new(0, 8, 0, 0),
            BackgroundTransparency = 1,
            Text = defaultVal,
            PlaceholderText = tostring(cfg.Placeholder or "Type here..."),
            Font = Themes.Font,
            TextSize = 12,
            ClearTextOnFocus = cfg.ClearTextOnFocus == true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ClipsDescendants = true,
            ZIndex = 12,
            Parent = boxWrap,
        })
        Themes.Register(tb, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })

        local inputObj = {
            Type = "Input",
            Index = idx,
            Text = tostring(text or idx),
            Value = defaultVal,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then table.insert(inputObj._callbacks, cfg.Callback) end

        local function applyValue(str, fire)
            if numeric then
                str = str:gsub("[^%d%.%-]", "")
            end
            if cfg.MaxLength and #str > cfg.MaxLength then
                str = str:sub(1, cfg.MaxLength)
            end
            inputObj.Value = str
            if tb.Text ~= str then tb.Text = str end
            if fire then
                for _, fn in ipairs(inputObj._callbacks) do
                    task.spawn(fn, inputObj.Value)
                end
                lib._notifyDependencyUpdate()
            end
        end

        function inputObj:SetValue(str, silent)
            applyValue(tostring(str or ""), not silent)
        end

        function inputObj:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        tb.Focused:Connect(function()
            Utility.Tween(stroke, 0.14, { Color = Themes.GetColor("Accent"), Transparency = 0.08 })
        end)
        tb.FocusLost:Connect(function()
            Utility.Tween(stroke, 0.14, { Color = Themes.GetColor("Border"), Transparency = 0.35 })
            applyValue(tb.Text, true)
        end)
        tb:GetPropertyChangedSignal("Text"):Connect(function()
            if not finishedOnly then
                applyValue(tb.Text, true)
            end
        end)

        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text or idx)
        if idx then lib.Options[idx] = inputObj end
        return inputObj
    end

    -- 7. ADD BUTTON (Supports string+fn OR table cfg, DoubleClick confirm, Risky, Chained Dual Buttons!)
    function target:AddButton(arg1, arg2)
        local cfg = {}
        if type(arg1) == "table" then
            cfg = arg1
        else
            cfg = { Text = tostring(arg1 or "Button"), Func = arg2 }
        end

        local row = Utility.Create("Frame", {
            Name = "ButtonRow",
            Size = UDim2.new(1, 0, 0, 30),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local function buildButton(bCfg, isSub)
            local text = tostring(bCfg.Text or "Button")
            local fn = bCfg.Func or bCfg.Callback
            local doubleClick = bCfg.DoubleClick == true
            local risky = bCfg.Risky == true
            local primary = bCfg.Primary == true
            local disabled = bCfg.Disabled == true

            local btn = Utility.Create("TextButton", {
                Size = UDim2.fromScale(1, 1),
                Text = "",
                AutoButtonColor = false,
                ZIndex = 11,
                Parent = row,
            })
            Utility.Corner(btn, 7)
            local stroke = Utility.Stroke(btn, Themes.GetColor("Border"), 1, 0.35)

            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -14, 1, 0),
                Position = UDim2.new(0, 7, 0, 0),
                BackgroundTransparency = 1,
                Text = text,
                Font = Themes.FontBold,
                TextSize = 12,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 12,
                Parent = btn,
            })

            local btnObj = {
                Type = "Button",
                Text = text,
                Disabled = disabled,
                Locked = bCfg.Locked == true,
                LockReason = bCfg.LockReason,
                Holder = row,
                Button = btn,
            }

            local btnLockIc = Icons.Create(btn, "lock", 12, Themes.GetColor("Warning"), 13)
            if btnLockIc then
                btnLockIc.Position = UDim2.new(0, 10, 0.5, 0)
                btnLockIc.AnchorPoint = Vector2.new(0, 0.5)
                btnLockIc.Visible = btnObj.Locked
            end

            if bCfg.Badge and tostring(bCfg.Badge) ~= "" then
                local bText = string.upper(tostring(bCfg.Badge))
                local bTok = bCfg.BadgeColor or ((bText == "NEW") and "Success") or ((bText == "BETA") and "Warning") or "Accent"
                local bCol = Themes.GetColor(bTok)
                local bPill = Utility.Create("TextLabel", {
                    Size = UDim2.new(0, 0, 0, 14),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Position = UDim2.new(1, -7, 0.5, 0),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = primary and Color3.fromRGB(255, 255, 255) or bCol,
                    BackgroundTransparency = primary and 0.78 or 0.80,
                    Text = " " .. bText .. " ",
                    TextColor3 = primary and Color3.fromRGB(255, 255, 255) or bCol,
                    Font = Themes.FontBold,
                    TextSize = 8,
                    ZIndex = 13,
                    Parent = btn,
                })
                Utility.Corner(bPill, 4)
            end

            local function applyStyle(hovered)
                if btnLockIc then btnLockIc.Visible = btnObj.Locked end
                if btnObj.Disabled or btnObj.Locked then
                    btn.BackgroundColor3 = Themes.GetColor("InputBackground")
                    lbl.TextColor3 = Themes.GetColor("TextDim")
                    stroke.Color = Themes.GetColor("Border")
                    stroke.Transparency = 0.6
                elseif primary then
                    local base = Themes.GetColor("Accent")
                    btn.BackgroundColor3 = hovered and Utility.Lighten(base, 0.1) or base
                    lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
                    stroke.Color = base
                    stroke.Transparency = 0.2
                elseif risky then
                    local base = Themes.GetColor("Danger")
                    btn.BackgroundColor3 = hovered and base or Themes.GetColor("SurfaceHover")
                    lbl.TextColor3 = hovered and Color3.fromRGB(255, 255, 255) or base
                    stroke.Color = base
                    stroke.Transparency = hovered and 0.1 or 0.45
                else
                    btn.BackgroundColor3 = hovered and Themes.GetColor("SurfaceHover") or Themes.GetColor("InputBackground")
                    lbl.TextColor3 = Themes.GetColor("Text")
                    stroke.Color = hovered and Themes.GetColor("BorderStrong") or Themes.GetColor("Border")
                    stroke.Transparency = hovered and 0.25 or 0.35
                end
            end

            Themes.RegisterCallback(function()
                if btn and btn.Parent then applyStyle(false) end
            end)

            local confirming = false
            btn.MouseEnter:Connect(function() applyStyle(true) end)
            btn.MouseLeave:Connect(function() applyStyle(false) end)

            btn.MouseButton1Click:Connect(function()
                if btnObj.Disabled then return end
                if btnObj.Locked then
                    Utility.PlaySound("Click")
                    lib:Notify({
                        Title = (Locale.Current == "TR") and "Kilitli Aksiyon" or "Locked Action",
                        Description = tostring(btnObj.LockReason or ((Locale.Current == "TR") and "Bu ozellik icin ExiumHub hesabi veya ust plan gerekir." or "This feature requires a linked ExiumHub account or higher tier.")),
                        Type = "Warning",
                        Icon = "lock",
                        Time = 3.5,
                    })
                    return
                end
                Utility.PlaySound("Click")
                if doubleClick and not confirming then
                    confirming = true
                    lbl.Text = "Confirm: " .. btnObj.Text .. "?"
                    stroke.Color = Themes.GetColor("Warning")
                    task.delay(2.2, function()
                        if confirming then
                            confirming = false
                            if lbl and lbl.Parent then
                                lbl.Text = btnObj.Text
                                applyStyle(false)
                            end
                        end
                    end)
                    return
                end
                confirming = false
                lbl.Text = btnObj.Text
                -- Micro press pulse
                Utility.Tween(btn, 0.08, { BackgroundTransparency = 0.25 })
                task.delay(0.09, function()
                    if btn and btn.Parent then
                        Utility.Tween(btn, 0.14, { BackgroundTransparency = 0 })
                    end
                end)
                if type(fn) == "function" then
                    task.spawn(fn)
                end
            end)

            function btnObj:SetText(s)
                self.Text = tostring(s)
                lbl.Text = self.Text
                return self
            end

            function btnObj:SetDisabled(b)
                self.Disabled = (b == true)
                applyStyle(false)
                return self
            end

            function btnObj:SetLocked(b, reason)
                self.Locked = (b == true)
                if reason ~= nil then self.LockReason = tostring(reason) end
                applyStyle(false)
                return self
            end

            function btnObj:AddTooltip(tip)
                if lib._tooltip then lib._tooltip:Bind(btn, tip) end
                return self
            end

            if bCfg.Tooltip then btnObj:AddTooltip(bCfg.Tooltip) end
            registerSearchable(ctx, row, text)
            bindFavoritePin(ctx, btn, {
                Id = "Button_" .. text,
                Kind = "Button",
                Title = text,
                Callback = fn,
                Risky = risky,
                Primary = primary,
            })

            -- Allow chaining :AddButton(...) for dual side-by-side buttons!
            if not isSub then
                function btnObj:AddButton(sArg1, sArg2)
                    local sCfg = (type(sArg1) == "table") and sArg1 or { Text = tostring(sArg1 or "Button"), Func = sArg2 }
                    btn.Size = UDim2.new(0.5, -3, 1, 0)
                    btn.Position = UDim2.new(0, 0, 0, 0)
                    local subObj = buildButton(sCfg, true)
                    subObj.Button.Size = UDim2.new(0.5, -3, 1, 0)
                    subObj.Button.Position = UDim2.new(0.5, 3, 0, 0)
                    return subObj
                end
            end

            return btnObj
        end

        return buildButton(cfg, false)
    end

    -- 8. ADD LABEL (Supports wrapping, RichText, :SetText, :AddColorPicker, :AddKeyPicker!)
    function target:AddLabel(textOrCfg, doesWrap)
        local cfg = {}
        if type(textOrCfg) == "table" then
            cfg = textOrCfg
        else
            cfg = { Text = tostring(textOrCfg or ""), DoesWrap = doesWrap == true }
        end

        local wrap = cfg.DoesWrap == true
        local row = Utility.Create("Frame", {
            Name = "LabelRow",
            Size = UDim2.new(1, 0, 0, wrap and 0 or 22),
            AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local lbl = Utility.Create("TextLabel", {
            Size = wrap and UDim2.new(1, -4, 0, 0) or UDim2.new(1, -80, 1, 0),
            AutomaticSize = wrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Text or ""),
            Font = cfg.Bold and Themes.FontBold or Themes.Font,
            TextSize = cfg.Size or 12,
            TextWrapped = wrap,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = row,
        })
        Themes.Register(lbl, { TextColor3 = cfg.Color or "TextMuted" })

        local addonHolder = Utility.Create("Frame", {
            Name = "Addons",
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -4, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = row,
        })
        Utility.ListLayout(addonHolder, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

        local labelObj = {
            Type = "Label",
            Text = tostring(cfg.Text or ""),
            Holder = row,
            Label = lbl,
        }

        function labelObj:SetText(s)
            self.Text = tostring(s or "")
            lbl.Text = self.Text
            return self
        end

        function labelObj:SetVisible(v)
            row.Visible = (v == true)
            return self
        end

        attachAddonHost(labelObj, addonHolder, ctx)
        registerSearchable(ctx, row, cfg.Text)
        return labelObj
    end

    -- 9. ADD PARAGRAPH (Info Card with Left Accent Bar)
    function target:AddParagraph(cfg)
        cfg = cfg or {}
        local card = Utility.Create("Frame", {
            Name = "ParagraphCard",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 7)
        local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.45)
        Themes.Register(stroke, { Color = "Border" })

        local bar = Utility.Create("Frame", {
            Size = UDim2.new(0, 3, 1, -12),
            Position = UDim2.new(0, 0, 0, 6),
            BorderSizePixel = 0,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(bar, { BackgroundColor3 = cfg.Accent or "Accent" })
        Utility.Corner(bar, 2)

        local body = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Padding(body, 8, 10, 8, 12)
        Utility.ListLayout(body, 3)

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(cfg.Title or "Info"),
            Font = Themes.FontBold,
            TextSize = 12,
            TextWrapped = true,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = body,
        })
        Themes.Register(titleLbl, { TextColor3 = "Text" })

        local descLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(cfg.Content or cfg.Description or ""),
            Font = Themes.Font,
            TextSize = 11,
            TextWrapped = true,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = body,
        })
        Themes.Register(descLbl, { TextColor3 = "TextMuted" })

        local obj = { Holder = card }
        function obj:SetTitle(s) titleLbl.Text = tostring(s or "") return self end
        function obj:SetContent(s) descLbl.Text = tostring(s or "") return self end
        function obj:SetDesc(s) descLbl.Text = tostring(s or "") return self end
        registerSearchable(ctx, card, (cfg.Title or "") .. " " .. (cfg.Content or ""))
        return obj
    end

    -- 10. ADD DIVIDER (Hairline or Labeled Divider)
    function target:AddDivider(text)
        local hasText = (text ~= nil and tostring(text) ~= "")
        local holder = Utility.Create("Frame", {
            Name = "Divider",
            Size = UDim2.new(1, 0, 0, hasText and 18 or 10),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        if not hasText then
            local line = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 1),
                Position = UDim2.new(0, 0, 0.5, 0),
                BorderSizePixel = 0,
                BackgroundTransparency = 0.5,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(line, { BackgroundColor3 = "Border" })
        else
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Text = "  " .. string.upper(tostring(text)) .. "  ",
                Font = Themes.FontBold,
                TextSize = 10,
                ZIndex = 12,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextDim" })
            local leftLine = Utility.Create("Frame", {
                Size = UDim2.new(0.32, 0, 0, 1),
                Position = UDim2.new(0, 0, 0.5, 0),
                BorderSizePixel = 0,
                BackgroundTransparency = 0.55,
                ZIndex = 11,
                Parent = holder,
            })
            local rightLine = Utility.Create("Frame", {
                Size = UDim2.new(0.32, 0, 0, 1),
                Position = UDim2.new(0.68, 0, 0.5, 0),
                BorderSizePixel = 0,
                BackgroundTransparency = 0.55,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(leftLine, { BackgroundColor3 = "Border" })
            Themes.Register(rightLine, { BackgroundColor3 = "Border" })
        end
        return holder
    end

    -- 11. STANDALONE COLOR PICKER ROW
    function target:AddColorPicker(idx, cfg)
        cfg = cfg or {}
        local lblObj = self:AddLabel(cfg.Title or cfg.Text or tostring(idx))
        return lblObj:AddColorPicker(idx, cfg)
    end

    -- 12. STANDALONE KEY PICKER ROW
    function target:AddKeyPicker(idx, cfg)
        cfg = cfg or {}
        local lblObj = self:AddLabel(cfg.Text or tostring(idx))
        return lblObj:AddKeyPicker(idx, cfg)
    end

    -- 13. ADD PROGRESS BAR
    function target:AddProgressBar(idx, cfg)
        if type(idx) == "table" then cfg = idx; idx = nil end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx or "Progress")
        local maxV = tonumber(cfg.Max) or 100
        local val = math.clamp(tonumber(cfg.Value or cfg.Default) or 0, 0, maxV)

        local holder = Utility.Create("Frame", {
            Name = "ProgressBar",
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -60, 0, 16),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        local pctLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 56, 0, 16),
            Position = UDim2.new(1, -56, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(math.floor((val / math.max(maxV, 1)) * 100)) .. "%",
            Font = Themes.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(pctLbl, { TextColor3 = "Accent" })

        local track = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 8),
            Position = UDim2.new(0, 0, 0, 22),
            ClipsDescendants = true,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(track, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(track, 4)

        local fill = Utility.Create("Frame", {
            Size = UDim2.new(val / math.max(maxV, 1), 0, 1, 0),
            ZIndex = 12,
            Parent = track,
        })
        Themes.Register(fill, { BackgroundColor3 = cfg.Color or "Accent" })
        Utility.Corner(fill, 4)

        local obj = { Value = val, Max = maxV, Holder = holder }
        function obj:SetValue(v, newMax, customText)
            if newMax then self.Max = math.max(tonumber(newMax) or 1, 0.001) end
            self.Value = math.clamp(tonumber(v) or 0, 0, self.Max)
            local p = self.Value / math.max(self.Max, 0.001)
            Utility.Tween(fill, 0.22, { Size = UDim2.new(p, 0, 1, 0) })
            pctLbl.Text = customText or (tostring(math.floor(p * 100 + 0.5)) .. "%")
            return self
        end
        function obj:SetText(s) titleLbl.Text = tostring(s or "") return self end
        function obj:SetColor(c) fill.BackgroundColor3 = c return self end
        return obj
    end

    -- 14. ADD STAT CARD / METRIC
    function target:AddStatCard(cfg)
        cfg = cfg or {}
        local card = Utility.Create("Frame", {
            Name = "StatCard",
            Size = UDim2.new(1, 0, 0, 44),
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 7)
        local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.45)
        Themes.Register(stroke, { Color = "Border" })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.6, 0, 0, 15),
            Position = UDim2.new(0, 10, 0, 6),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Title or "Metric"),
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextDim" })

        local valLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.65, 0, 0, 18),
            Position = UDim2.new(0, 10, 0, 21),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Value or "0"),
            Font = Themes.FontBold,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(valLbl, { TextColor3 = "Text" })

        local badgeColor = Themes.GetColor(cfg.BadgeColor or "Success")
        local badge = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -10, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = badgeColor,
            BackgroundTransparency = 0.82,
            Text = tostring(cfg.Badge or ""),
            TextColor3 = badgeColor,
            Font = Themes.FontBold,
            TextSize = 10,
            Visible = (cfg.Badge ~= nil and cfg.Badge ~= ""),
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(badge, 6)
        Utility.Padding(badge, 0, 8, 0, 8)

        local obj = { Holder = card }
        function obj:SetValue(v, newBadge, newColor)
            valLbl.Text = tostring(v)
            if newBadge ~= nil then
                badge.Text = tostring(newBadge)
                badge.Visible = (badge.Text ~= "")
            end
            if newColor then
                local c = Themes.GetColor(newColor)
                badge.BackgroundColor3 = c
                badge.TextColor3 = c
            end
            return self
        end
        return obj
    end

    -- 15. ADD STATUS BADGE
    function target:AddBadge(cfg)
        cfg = cfg or {}
        local statusColor = Themes.GetColor(cfg.Type or "Success")
        local row = Utility.Create("Frame", {
            Name = "StatusBadge",
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local pill = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 0, 22),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = statusColor,
            BackgroundTransparency = 0.84,
            ZIndex = 11,
            Parent = row,
        })
        Utility.Corner(pill, 11)
        Utility.Padding(pill, 0, 10, 0, 8)
        Utility.ListLayout(pill, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

        local dot = Utility.Create("Frame", {
            Size = UDim2.fromOffset(7, 7),
            BackgroundColor3 = statusColor,
            ZIndex = 12,
            Parent = pill,
        })
        Utility.Corner(dot, 4)

        local lbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = tostring(cfg.Text or "Online"),
            TextColor3 = statusColor,
            Font = Themes.FontBold,
            TextSize = 11,
            ZIndex = 12,
            Parent = pill,
        })

        local obj = { Holder = row }
        function obj:SetStatus(text, kind)
            lbl.Text = tostring(text)
            if kind then
                local c = Themes.GetColor(kind)
                pill.BackgroundColor3 = c
                dot.BackgroundColor3 = c
                lbl.TextColor3 = c
            end
            return self
        end
        return obj
    end

    -- 16. ADD SEGMENTED CONTROL (Animated iOS-style Option Switcher)
    function target:AddSegmented(idx, cfg)
        if type(idx) == "table" then cfg = idx; idx = cfg.Index or "Segmented" end
        cfg = cfg or {}
        local options = cfg.Values or { "Option A", "Option B" }
        local selected = cfg.Default or options[1]
        local hasLabel = (cfg.Text ~= nil and cfg.Text ~= "")

        local holder = Utility.Create("Frame", {
            Name = "Segmented_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, hasLabel and 48 or 30),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        if hasLabel then
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 16),
                BackgroundTransparency = 1,
                Text = tostring(cfg.Text),
                Font = Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextMuted" })
        end

        local bar = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 28),
            Position = UDim2.new(0, 0, 0, hasLabel and 19 or 1),
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(bar, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(bar, 7)
        Utility.Stroke(bar, Themes.GetColor("Border"), 1, 0.4)
        Utility.Padding(bar, 3, 3, 3, 3)

        local seg = {
            Type = "Segmented",
            Index = idx,
            Value = selected,
            Values = options,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then table.insert(seg._callbacks, cfg.Callback) end

        local btns = {}
        local count = math.max(#options, 1)

        local function render()
            for _, item in ipairs(btns) do
                local active = (item.Value == seg.Value)
                Utility.Tween(item.Btn, 0.14, {
                    BackgroundTransparency = active and 0 or 1,
                })
                item.Btn.BackgroundColor3 = Themes.GetColor("Accent")
                item.Btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Themes.GetColor("TextMuted")
                item.Btn.Font = active and Themes.FontBold or Themes.Font
            end
        end

        for i, opt in ipairs(options) do
            local b = Utility.Create("TextButton", {
                Size = UDim2.new(1 / count, 0, 1, 0),
                Position = UDim2.new((i - 1) / count, 0, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(opt),
                Font = Themes.Font,
                TextSize = 11,
                AutoButtonColor = false,
                ZIndex = 12,
                Parent = bar,
            })
            Utility.Corner(b, 5)
            table.insert(btns, { Value = opt, Btn = b })
            b.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                seg:SetValue(opt)
            end)
        end

        function seg:SetValue(v, silent)
            self.Value = v
            render()
            if not silent then
                for _, fn in ipairs(self._callbacks) do task.spawn(fn, self.Value) end
                lib._notifyDependencyUpdate()
            end
        end
        function seg:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        render()
        registerSearchable(ctx, holder, cfg.Text or idx)
        if idx then lib.Options[idx] = seg end
        return seg
    end

    -- 17. ADD CODE BLOCK (Monospace Snippet with 1-Click Copy)
    function target:AddCodeBlock(cfg)
        cfg = cfg or {}
        local codeText = tostring(cfg.Code or cfg.Text or "")
        local card = Utility.Create("Frame", {
            Name = "CodeBlock",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "Background" })
        Utility.Corner(card, 7)
        Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.35)
        Utility.Padding(card, 8, 10, 8, 10)

        local copyBtn = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(48, 20),
            Position = UDim2.new(1, 0, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            Text = "Copy",
            Font = Themes.FontBold,
            TextSize = 10,
            AutoButtonColor = false,
            ZIndex = 12,
            Parent = card,
        })
        Themes.Register(copyBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "Text" })
        Utility.Corner(copyBtn, 5)

        local codeLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -56, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = codeText,
            Font = Themes.FontMono,
            TextSize = 11,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(codeLbl, { TextColor3 = "Info" })

        copyBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            Services.CopyToClipboard(codeLbl.Text)
            copyBtn.Text = "Copied!"
            task.delay(1.2, function()
                if copyBtn and copyBtn.Parent then copyBtn.Text = "Copy" end
            end)
        end)

        local obj = { Holder = card }
        function obj:SetCode(s) codeLbl.Text = tostring(s or "") return self end
        return obj
    end

    -- 18. ADD PLAYER CARD & IMAGE CARD
    function target:AddPlayerCard(player)
        local plr = player or Players.LocalPlayer
        local card = Utility.Create("Frame", {
            Name = "PlayerCard",
            Size = UDim2.new(1, 0, 0, 48),
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 8)
        Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.4)

        local realDisp = plr and plr.DisplayName or "Player"
        local realSub = plr and ("@" .. plr.Name .. "  •  ID " .. tostring(plr.UserId)) or ""
        local realImg = plr and ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=100&h=100") or ""

        local avatar = Utility.Create("ImageLabel", {
            Size = UDim2.fromOffset(34, 34),
            Position = UDim2.new(0, 8, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Themes.GetColor("SurfaceHover"),
            Image = realImg,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(avatar, 17)
        local pMaskIc = Icons.Create(avatar, "eye-off", 14, Themes.GetColor("TextMuted"), 12)
        if pMaskIc then
            pMaskIc.Position = UDim2.fromScale(0.5, 0.5)
            pMaskIc.AnchorPoint = Vector2.new(0.5, 0.5)
            pMaskIc.Visible = false
        end

        local nameLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -56, 0, 16),
            Position = UDim2.new(0, 50, 0, 8),
            BackgroundTransparency = 1,
            Text = realDisp,
            Font = Themes.FontBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(nameLbl, { TextColor3 = "Text" })

        local subLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -56, 0, 14),
            Position = UDim2.new(0, 50, 0, 25),
            BackgroundTransparency = 1,
            Text = realSub,
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(subLbl, { TextColor3 = "TextDim" })

        local function applyPlayerPrivacy()
            if not card or not card.Parent then return end
            local masked = (lib.StreamerMode == true)
            local alias = tostring(lib.StreamerAlias or "ExiumHub_User")
            avatar.Image = masked and "" or realImg
            if pMaskIc then pMaskIc.Visible = masked end
            nameLbl.Text = masked and alias or realDisp
            subLbl.Text = masked and ("@" .. alias .. "  •  ID ••••••••") or realSub
        end
        applyPlayerPrivacy()
        if lib.OnStreamerModeChanged then
            lib._connMgr:Add(lib.OnStreamerModeChanged:Connect(applyPlayerPrivacy))
        end

        return { Holder = card }
    end

    function target:AddImage(cfg)
        cfg = cfg or {}
        local h = tonumber(cfg.Height) or 110
        local card = Utility.Create("Frame", {
            Name = "ImageCard",
            Size = UDim2.new(1, 0, 0, h),
            ClipsDescendants = true,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 8)
        Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.4)

        local _, resolved = Icons.Resolve(cfg.Image or cfg.AssetId)
        local img = Utility.Create("ImageLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = resolved or "",
            ScaleType = cfg.ScaleType or Enum.ScaleType.Crop,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(img, 8)
        return { Holder = card, Image = img }
    end

    -- 19. ADD DEPENDENCY BOX (Dynamic Conditional Visibility!)
    function target:AddDependencyBox()
        local depFrame = Utility.Create("Frame", {
            Name = "DependencyBox",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Utility.ListLayout(depFrame, 6)

        local depBox = {
            Holder = depFrame,
            _dependencies = {},
        }

        function depBox:Update()
            if #self._dependencies == 0 then
                depFrame.Visible = true
                return
            end
            local allMet = true
            for _, rule in ipairs(self._dependencies) do
                local elem = rule[1]
                local expected = rule[2]
                if elem then
                    local actual = elem.Value
                    if type(expected) == "function" then
                        if not expected(actual) then
                            allMet = false
                            break
                        end
                    elseif actual ~= expected then
                        allMet = false
                        break
                    end
                end
            end
            depFrame.Visible = allMet
        end

        function depBox:SetupDependencies(rules)
            self._dependencies = rules or {}
            self:Update()
            return self
        end

        Elements.Attach(depBox, depFrame, ctx)
        table.insert(lib._dependencyBoxes, depBox)
        return depBox
    end

    -- 20. ADD GAME SHOWCASE MARQUEE (Right-to-Left Infinite Active Games Carousel!)
    function target:AddGameShowcase(cfg)
        cfg = cfg or {}
        local games = (type(cfg.Games) == "table" and #cfg.Games > 0) and cfg.Games or DEFAULT_EXIUM_GAMES
        local speed = tonumber(cfg.Speed) or 42 -- pixels per second right -> left
        local cardW = tonumber(cfg.CardWidth) or 112
        local cardH = tonumber(cfg.CardHeight) or 106
        local gap = 8

        local wrapper = Utility.Create("Frame", {
            Name = "GameShowcase",
            Size = UDim2.new(1, 0, 0, cardH + 26),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local headerRow = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = wrapper,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0),
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(cfg.Title or ("Supported Games (" .. tostring(#games) .. " Active)")),
            Font = Themes.FontBold,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = headerRow,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        local hintLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 140, 1, 0),
            Position = UDim2.new(1, -140, 0, 0),
            BackgroundTransparency = 1,
            Text = Locale.T("HoverToPause"),
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = headerRow,
        })
        Themes.Register(hintLbl, { TextColor3 = "TextDim" })
        Locale.Register(hintLbl, "HoverToPause")

        local viewport = Utility.Create("Frame", {
            Name = "MarqueeViewport",
            Size = UDim2.new(1, 0, 0, cardH + 4),
            Position = UDim2.new(0, 0, 0, 22),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = 11,
            Parent = wrapper,
        })

        local setWidth = #games * (cardW + gap)
        local track = Utility.Create("Frame", {
            Name = "MarqueeTrack",
            Size = UDim2.new(0, setWidth * 2, 1, 0),
            Position = UDim2.new(0, 0, 0, 0),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = viewport,
        })

        local statusBadgesById = {}

        local function buildTile(gameInfo, idxOffset)
            local tile = Utility.Create("Frame", {
                Name = "GameTile_" .. tostring(gameInfo.id or idxOffset),
                Size = UDim2.fromOffset(cardW, cardH),
                Position = UDim2.fromOffset(idxOffset * (cardW + gap), 2),
                ClipsDescendants = true,
                ZIndex = 12,
                Parent = track,
            })
            Themes.Register(tile, { BackgroundColor3 = "InputBackground" })
            Utility.Corner(tile, 8)
            local tStroke = Utility.Stroke(tile, Themes.GetColor("Border"), 1, 0.35)
            Themes.Register(tStroke, { Color = "Border" })

            local thumbUrl = gameInfo.image
            if not thumbUrl then
                if gameInfo.universeId then
                    thumbUrl = "rbxthumb://type=GameIcon&id=" .. tostring(gameInfo.universeId) .. "&w=150&h=150"
                elseif gameInfo.placeId then
                    thumbUrl = "rbxthumb://type=Asset&id=" .. tostring(gameInfo.placeId) .. "&w=150&h=150"
                else
                    thumbUrl = ""
                end
            end

            local img = Utility.Create("ImageLabel", {
                Size = UDim2.new(1, 0, 0, cardH - 26),
                Position = UDim2.new(0, 0, 0, 0),
                BackgroundColor3 = Themes.GetColor("SurfaceHover"),
                Image = thumbUrl,
                ScaleType = Enum.ScaleType.Crop,
                ZIndex = 12,
                Parent = tile,
            })
            Utility.Corner(img, 8)

            -- Status pill top-right
            local stPill = Utility.Create("Frame", {
                Size = UDim2.new(0, 0, 0, 15),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(1, -5, 0, 5),
                AnchorPoint = Vector2.new(1, 0),
                BackgroundColor3 = Color3.fromRGB(9, 11, 16),
                BackgroundTransparency = 0.22,
                ZIndex = 14,
                Parent = tile,
            })
            Utility.Corner(stPill, 5)
            Utility.Padding(stPill, 0, 5, 0, 5)
            Utility.ListLayout(stPill, 3, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

            local dot = Utility.Create("Frame", {
                Size = UDim2.fromOffset(5, 5),
                BackgroundColor3 = Themes.GetColor("Success"),
                ZIndex = 15,
                Parent = stPill,
            })
            Utility.Corner(dot, 3)

            local stTxt = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Text = tostring(gameInfo.status or "ACTIVE"),
                TextColor3 = Themes.GetColor("Success"),
                Font = Themes.FontBold,
                TextSize = 8,
                ZIndex = 15,
                Parent = stPill,
            })

            if gameInfo.id then
                statusBadgesById[gameInfo.id] = statusBadgesById[gameInfo.id] or {}
                table.insert(statusBadgesById[gameInfo.id], { Dot = dot, Label = stTxt })
            end

            -- Game Name footer
            local nameLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -10, 0, 22),
                Position = UDim2.new(0, 5, 1, -24),
                BackgroundTransparency = 1,
                Text = tostring(gameInfo.name or "Game"),
                Font = Themes.FontBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 13,
                Parent = tile,
            })
            Themes.Register(nameLbl, { TextColor3 = "Text" })
        end

        -- Build two consecutive copies for seamless infinite right-to-left loop
        for copyIdx = 0, 1 do
            for i, g in ipairs(games) do
                buildTile(g, copyIdx * #games + (i - 1))
            end
        end

        local paused = false
        viewport.MouseEnter:Connect(function() paused = true end)
        viewport.MouseLeave:Connect(function() paused = false end)

        local offset = 0
        local conn = RunService.RenderStepped:Connect(function(dt)
            if not wrapper or not wrapper.Parent or lib.Unloaded then return end
            if paused or not wrapper.Visible then return end
            offset = (offset + speed * dt) % math.max(setWidth, 1)
            track.Position = UDim2.fromOffset(-math.floor(offset), 0)
        end)
        lib._connMgr:Add(conn)

        -- Optional ONE-TIME status fetch from ExiumHub backend
        if cfg.FetchStatuses ~= false then
            local statusUrl = cfg.StatusUrl or "https://exium-hub.vercel.app/api/games/status"
            task.spawn(function()
                local ok, data = httpRequestJson("GET", statusUrl)
                if ok and type(data) == "table" and type(data.statuses) == "table" then
                    for gameId, rawStatus in pairs(data.statuses) do
                        local list = statusBadgesById[gameId]
                        if list then
                            local st = string.upper(tostring(type(rawStatus) == "table" and rawStatus.status or rawStatus))
                            local col = Themes.GetColor("Success")
                            if st:find("MAINT") or st:find("PATCH") or st:find("UPDATE") then
                                col = Themes.GetColor("Warning")
                            elseif st:find("DOWN") or st:find("OFF") then
                                col = Themes.GetColor("Danger")
                            end
                            for _, entry in ipairs(list) do
                                if entry.Dot and entry.Dot.Parent then
                                    entry.Dot.BackgroundColor3 = col
                                    entry.Label.TextColor3 = col
                                    entry.Label.Text = st
                                end
                            end
                        end
                    end
                end
            end)
        end

        return { Holder = wrapper }
    end

    -- 21. ADD DISCORD INVITE BUTTON / SQUARE CARD (Real Discord PNG + 1-Click Copy + Toast)
    function target:AddDiscordButton(cfg)
        cfg = cfg or {}
        local invite = tostring(cfg.Invite or "https://discord.gg/EPd3t39G4m")
        local title = tostring(cfg.Title or "ExiumHub Discord")
        local subtitle = tostring(cfg.Subtitle or invite:gsub("https?://", ""))
        local isCard = (cfg.Style == "Card" or cfg.Square == true)
        local blurple = Color3.fromRGB(88, 101, 242)
        local blurpleDark = Color3.fromRGB(64, 78, 212)

        if isCard then
            -- Sleek Square Showcase Card (centered real Discord Clyde PNG + Copy CTA)
            local cardH = tonumber(cfg.Height) or 168
            local btn = Utility.Create("TextButton", {
                Name = "DiscordCard",
                Size = UDim2.new(1, 0, 0, cardH),
                BackgroundColor3 = blurple,
                Text = "",
                AutoButtonColor = false,
                ClipsDescendants = true,
                ZIndex = 10,
                Parent = containerFrame,
            })
            Utility.Corner(btn, 10)
            Utility.Gradient(btn, blurple, blurpleDark, 42)
            local stroke = Utility.Stroke(btn, Color3.fromRGB(255, 255, 255), 1.2, 0.72)

            -- Decorative subtle glow circle behind logo
            local glowRing = Utility.Create("Frame", {
                Size = UDim2.fromOffset(62, 62),
                Position = UDim2.new(0.5, 0, 0, 18),
                AnchorPoint = Vector2.new(0.5, 0),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BackgroundTransparency = 0.84,
                ZIndex = 11,
                Parent = btn,
            })
            Utility.Corner(glowRing, 16)
            Utility.Stroke(glowRing, Color3.fromRGB(255, 255, 255), 1, 0.72)

            local dIcon = Icons.Create(glowRing, cfg.Icon or "discord", 38, Color3.fromRGB(255, 255, 255), 12)
            if dIcon then
                dIcon.Position = UDim2.fromScale(0.5, 0.5)
                dIcon.AnchorPoint = Vector2.new(0.5, 0.5)
            end

            Utility.Create("TextLabel", {
                Size = UDim2.new(1, -20, 0, 18),
                Position = UDim2.new(0, 10, 0, 88),
                BackgroundTransparency = 1,
                Text = title,
                TextColor3 = Color3.fromRGB(255, 255, 255),
                Font = Themes.FontBold,
                TextSize = 14,
                TextXAlignment = Enum.TextXAlignment.Center,
                ZIndex = 11,
                Parent = btn,
            })

            Utility.Create("TextLabel", {
                Size = UDim2.new(1, -20, 0, 14),
                Position = UDim2.new(0, 10, 0, 107),
                BackgroundTransparency = 1,
                Text = subtitle,
                TextColor3 = Color3.fromRGB(224, 231, 255),
                Font = Themes.Font,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 11,
                Parent = btn,
            })

            local ctaPill = Utility.Create("Frame", {
                Size = UDim2.new(1, -28, 0, 28),
                Position = UDim2.new(0.5, 0, 1, -12),
                AnchorPoint = Vector2.new(0.5, 1),
                BackgroundColor3 = Color3.fromRGB(255, 255, 255),
                BackgroundTransparency = 0.84,
                ZIndex = 11,
                Parent = btn,
            })
            Utility.Corner(ctaPill, 7)

            local ctaInner = Utility.Create("Frame", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                ZIndex = 12,
                Parent = ctaPill,
            })
            Utility.ListLayout(ctaInner, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)
            Icons.Create(ctaInner, "copy", 12, Color3.fromRGB(255, 255, 255), 13)
            local copyLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Text = Locale.T("CopyDiscordInvite"),
                TextColor3 = Color3.fromRGB(255, 255, 255),
                Font = Themes.FontBold,
                TextSize = 11,
                ZIndex = 13,
                Parent = ctaInner,
            })
            Locale.Register(copyLbl, "CopyDiscordInvite")

            btn.MouseEnter:Connect(function()
                Utility.Tween(stroke, 0.16, { Transparency = 0.25 })
                Utility.Tween(ctaPill, 0.16, { BackgroundTransparency = 0.72 })
                Utility.Tween(glowRing, 0.18, { Size = UDim2.fromOffset(66, 66) })
            end)
            btn.MouseLeave:Connect(function()
                Utility.Tween(stroke, 0.16, { Transparency = 0.72 })
                Utility.Tween(ctaPill, 0.16, { BackgroundTransparency = 0.84 })
                Utility.Tween(glowRing, 0.18, { Size = UDim2.fromOffset(62, 62) })
            end)
            btn.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                Services.CopyToClipboard(invite)
                copyLbl.Text = "Invite Copied!"
                lib:Notify({
                    Title = "Discord Invite Copied",
                    Description = "Copied <b>" .. invite .. "</b> to your clipboard!",
                    Type = "Success",
                    Icon = "discord",
                    Time = 3.5,
                })
                task.delay(1.8, function()
                    if copyLbl and copyLbl.Parent then copyLbl.Text = "Copy Discord Invite" end
                end)
            end)

            registerSearchable(ctx, btn, title .. " discord")
            return { Holder = btn }
        end

        local btn = Utility.Create("TextButton", {
            Name = "DiscordButton",
            Size = UDim2.new(1, 0, 0, 44),
            BackgroundColor3 = blurple,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Utility.Corner(btn, 8)
        Utility.Gradient(btn, blurple, blurpleDark, 35)
        local stroke = Utility.Stroke(btn, Color3.fromRGB(255, 255, 255), 1, 0.72)

        local iconBadge = Utility.Create("Frame", {
            Size = UDim2.fromOffset(28, 28),
            Position = UDim2.new(0, 9, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 0.84,
            ZIndex = 11,
            Parent = btn,
        })
        Utility.Corner(iconBadge, 7)
        local dIcon = Icons.Create(iconBadge, cfg.Icon or "discord", 17, Color3.fromRGB(255, 255, 255), 12)
        if dIcon then
            dIcon.Position = UDim2.fromScale(0.5, 0.5)
            dIcon.AnchorPoint = Vector2.new(0.5, 0.5)
        end

        Utility.Create("TextLabel", {
            Size = UDim2.new(1, -124, 0, 16),
            Position = UDim2.new(0, 46, 0, 7),
            BackgroundTransparency = 1,
            Text = title,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Themes.FontBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = btn,
        })

        Utility.Create("TextLabel", {
            Size = UDim2.new(1, -124, 0, 14),
            Position = UDim2.new(0, 46, 0, 24),
            BackgroundTransparency = 1,
            Text = subtitle,
            TextColor3 = Color3.fromRGB(224, 231, 255),
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = btn,
        })

        local copyPill = Utility.Create("Frame", {
            Size = UDim2.fromOffset(70, 24),
            Position = UDim2.new(1, -9, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BackgroundTransparency = 0.84,
            ZIndex = 11,
            Parent = btn,
        })
        Utility.Corner(copyPill, 6)
        local cIcon = Icons.Create(copyPill, "copy", 11, Color3.fromRGB(255, 255, 255), 12)
        if cIcon then
            cIcon.Position = UDim2.new(0, 8, 0.5, 0)
            cIcon.AnchorPoint = Vector2.new(0, 0.5)
        end
        local copyLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -24, 1, 0),
            Position = UDim2.new(0, 22, 0, 0),
            BackgroundTransparency = 1,
            Text = "Copy",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Themes.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 12,
            Parent = copyPill,
        })

        btn.MouseEnter:Connect(function()
            Utility.Tween(stroke, 0.14, { Transparency = 0.35 })
            Utility.Tween(copyPill, 0.14, { BackgroundTransparency = 0.72 })
        end)
        btn.MouseLeave:Connect(function()
            Utility.Tween(stroke, 0.14, { Transparency = 0.72 })
            Utility.Tween(copyPill, 0.14, { BackgroundTransparency = 0.84 })
        end)
        btn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            Services.CopyToClipboard(invite)
            copyLbl.Text = "Copied!"
            lib:Notify({
                Title = "Discord Invite Copied",
                Description = "Copied <b>" .. invite .. "</b> to your clipboard!",
                Type = "Success",
                Icon = "discord",
                Time = 3.5,
            })
            task.delay(1.8, function()
                if copyLbl and copyLbl.Parent then copyLbl.Text = "Copy" end
            end)
        end)

        registerSearchable(ctx, btn, title .. " discord")
        return { Holder = btn }
    end

    function target:AddDiscordCard(cfg)
        cfg = cfg or {}
        cfg.Style = "Card"
        return self:AddDiscordButton(cfg)
    end

    -- 22. ADD EXIUM ACCOUNT & KEY COUNTDOWN CARD (One-Time Fetch + Local Countdown)
    function target:AddExiumAccountCard(cfg)
        cfg = cfg or {}
        local plr = Players.LocalPlayer
        local totalDuration = tonumber(cfg.TotalSeconds) or 86400 -- 24h standard key window

        local card = Utility.Create("Frame", {
            Name = "ExiumAccountCard",
            Size = UDim2.new(1, 0, 0, 102),
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 9)
        local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.35)
        Themes.Register(stroke, { Color = "Border" })

        -- Top section: Avatar + Website Username + Roblox Handle + Status Pill (Streamer Mode aware!)
        local realAccSiteUser = tostring(cfg.SiteUsername or (getgenv and getgenv().ExiumUsername) or (plr and plr.DisplayName) or "Exium User")
        local realAccHandle = "Site Account  •  @" .. (plr and plr.Name or "player")
        local realAccImg = plr and ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(plr.UserId) .. "&w=100&h=100") or ""

        local avatar = Utility.Create("ImageLabel", {
            Size = UDim2.fromOffset(36, 36),
            Position = UDim2.new(0, 10, 0, 10),
            BackgroundColor3 = Themes.GetColor("SurfaceHover"),
            Image = realAccImg,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(avatar, 18)
        Utility.Stroke(avatar, Themes.GetColor("Accent"), 1.3, 0.35)
        local accMaskIc = Icons.Create(avatar, "eye-off", 15, Themes.GetColor("TextMuted"), 12)
        if accMaskIc then
            accMaskIc.Position = UDim2.fromScale(0.5, 0.5)
            accMaskIc.AnchorPoint = Vector2.new(0.5, 0.5)
            accMaskIc.Visible = false
        end

        local siteUserLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -135, 0, 17),
            Position = UDim2.new(0, 54, 0, 10),
            BackgroundTransparency = 1,
            Text = realAccSiteUser,
            Font = Themes.FontBold,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(siteUserLbl, { TextColor3 = "Text" })

        local subUserLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -135, 0, 14),
            Position = UDim2.new(0, 54, 0, 28),
            BackgroundTransparency = 1,
            Text = realAccHandle,
            Font = Themes.Font,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(subUserLbl, { TextColor3 = "TextDim" })

        local function applyAccPrivacy()
            if not card or not card.Parent then return end
            local masked = (lib.StreamerMode == true)
            local alias = tostring(lib.StreamerAlias or "ExiumHub_User")
            avatar.Image = masked and "" or realAccImg
            if accMaskIc then accMaskIc.Visible = masked end
            siteUserLbl.Text = masked and alias or realAccSiteUser
            subUserLbl.Text = masked and ("Site Account  •  @" .. alias) or realAccHandle
        end
        applyAccPrivacy()
        if lib.OnStreamerModeChanged then
            lib._connMgr:Add(lib.OnStreamerModeChanged:Connect(applyAccPrivacy))
        end

        local statusPill = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, -10, 0, 14),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = Themes.GetColor("Success"),
            BackgroundTransparency = 0.82,
            Text = "CHECKING",
            TextColor3 = Themes.GetColor("Success"),
            Font = Themes.FontBold,
            TextSize = 9,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(statusPill, 6)
        Utility.Padding(statusPill, 0, 8, 0, 8)

        -- Divider inside card
        local innerSep = Utility.Create("Frame", {
            Size = UDim2.new(1, -20, 0, 1),
            Position = UDim2.new(0, 10, 0, 54),
            BorderSizePixel = 0,
            BackgroundTransparency = 0.55,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(innerSep, { BackgroundColor3 = "Border" })

        -- Key Remaining Row
        local keyIcon = Icons.Create(card, "clock", 13, Themes.GetColor("Accent"), 11)
        if keyIcon then
            keyIcon.Position = UDim2.new(0, 10, 0, 64)
            Themes.Register(keyIcon, { ImageColor3 = "Accent" })
        end

        local keyTitle = Utility.Create("TextLabel", {
            Size = UDim2.new(0.5, 0, 0, 16),
            Position = UDim2.new(0, 28, 0, 62),
            BackgroundTransparency = 1,
            Text = Locale.T("KeyRemaining"),
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(keyTitle, { TextColor3 = "TextMuted" })
        Locale.Register(keyTitle, "KeyRemaining")

        local timerLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.5, -10, 0, 16),
            Position = UDim2.new(0.5, 0, 0, 62),
            BackgroundTransparency = 1,
            Text = "--h --m --s",
            Font = Themes.FontBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(timerLbl, { TextColor3 = "Accent" })

        local progTrack = Utility.Create("Frame", {
            Size = UDim2.new(1, -20, 0, 6),
            Position = UDim2.new(0, 10, 0, 85),
            ClipsDescendants = true,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(progTrack, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(progTrack, 3)

        local progFill = Utility.Create("Frame", {
            Size = UDim2.new(0, 0, 1, 0),
            ZIndex = 12,
            Parent = progTrack,
        })
        Themes.Register(progFill, { BackgroundColor3 = "Accent" })
        Utility.Corner(progFill, 3)

        local remainingAtFetch = nil
        local fetchedAt = os.clock()
        local isLifetime = false

        local function setStatus(label, colorToken)
            local c = Themes.GetColor(colorToken)
            statusPill.Text = label
            statusPill.BackgroundColor3 = c
            statusPill.TextColor3 = c
        end

        local function renderCountdown()
            if isLifetime then
                timerLbl.Text = "Lifetime Access"
                setStatus("LIFETIME", "Accent")
                Utility.Tween(progFill, 0.25, { Size = UDim2.new(1, 0, 1, 0) })
                return
            end
            if remainingAtFetch == nil then
                timerLbl.Text = "No Active Key"
                setStatus("GUEST", "Warning")
                progFill.Size = UDim2.new(0, 0, 1, 0)
                return
            end
            local elapsed = math.floor(os.clock() - fetchedAt)
            local left = math.max(0, remainingAtFetch - elapsed)
            timerLbl.Text = formatCountdown(left)
            local pct = math.clamp(left / math.max(totalDuration, 1), 0, 1)
            progFill.Size = UDim2.new(pct, 0, 1, 0)
            if left <= 0 then
                setStatus("EXPIRED", "Danger")
            elseif left <= 3600 then
                setStatus("EXPIRING", "Warning")
            else
                setStatus("ACTIVE", "Success")
            end
        end

        local accountObj = { Holder = card }

        function accountObj:SetAccountInfo(siteUsername, remainingSec, totalSec)
            if siteUsername and tostring(siteUsername) ~= "" then
                realAccSiteUser = tostring(siteUsername)
                applyAccPrivacy()
                if ctx.Window and ctx.Window.SetSiteUsername then
                    ctx.Window:SetSiteUsername(siteUsername)
                end
            end
            if totalSec and tonumber(totalSec) then
                totalDuration = math.max(tonumber(totalSec), 1)
            end
            if remainingSec == "lifetime" or remainingSec == math.huge then
                isLifetime = true
                remainingAtFetch = nil
            elseif tonumber(remainingSec) then
                isLifetime = false
                remainingAtFetch = math.max(0, math.floor(tonumber(remainingSec)))
                fetchedAt = os.clock()
            end
            renderCountdown()
            return self
        end

        -- ONE-TIME initial data fetch (reuses KeySystem session auth if already validated; zero repeated API calls)
        task.spawn(function()
            local sess = lib._sessionAuth
            local preRem = cfg.RemainingSeconds
                or (sess and sess.RemainingSeconds)
                or (getgenv and getgenv().ExiumRemainingSeconds)
            local preUser = cfg.SiteUsername
                or (sess and sess.SiteUsername)
                or (getgenv and getgenv().ExiumUsername)

            if preRem ~= nil then
                accountObj:SetAccountInfo(preUser, preRem, totalDuration)
            elseif cfg.FetchOnce ~= false then
                local savedKey = cfg.Key
                    or (getgenv and getgenv().ExiumKey)
                    or Services.FS.Read("ExiumHub/key.txt")
                if type(savedKey) == "string" then
                    savedKey = savedKey:gsub("%s+", "")
                end

                if savedKey and savedKey ~= "" then
                    local hwid = ""
                    if type(gethwid) == "function" then
                        local okH, valH = pcall(gethwid)
                        if okH and valH then hwid = tostring(valH) end
                    end
                    if hwid == "" then
                        pcall(function()
                            hwid = tostring(game:GetService("RbxAnalyticsService"):GetClientId())
                        end)
                    end

                    local validateUrl = cfg.ValidateUrl or "https://exium-hub.vercel.app/api/access/validate"
                    local ok, data = httpRequestJson("POST", validateUrl, {
                        key = savedKey,
                        hwid = hwid,
                        ts = os.time(),
                        nonce = HttpService:GenerateGUID(false),
                    })
                    if ok and type(data) == "table" and data.valid == true then
                        local uname = data.username or data.nickname or data.siteUsername or preUser
                        local rem = (data.remainingSeconds ~= nil) and tonumber(data.remainingSeconds) or "lifetime"
                        lib._sessionAuth = {
                            Key = savedKey,
                            SiteUsername = uname,
                            RemainingSeconds = rem,
                            ExpiresAt = data.expiresAt,
                            ScriptToken = data.scriptToken,
                            ValidatedAt = os.clock(),
                        }
                        accountObj:SetAccountInfo(uname, rem, totalDuration)
                    elseif cfg.DemoSeconds then
                        accountObj:SetAccountInfo(preUser, cfg.DemoSeconds, totalDuration)
                    else
                        renderCountdown()
                    end
                elseif cfg.DemoSeconds then
                    accountObj:SetAccountInfo(preUser, cfg.DemoSeconds, totalDuration)
                else
                    renderCountdown()
                end
            else
                renderCountdown()
            end

            -- Pure local 1-second countdown loop (no network requests!)
            while card and card.Parent and not lib.Unloaded do
                renderCountdown()
                task.wait(1)
            end
        end)

        return accountObj
    end

    -- 23. ADD 3D VIEWPORT / CHARACTER PREVIEW (Exact 3D->2D Projection + Glow/Chams + Skeleton + Corner Box + Tracers!)
    function target:AddViewport(cfg)
        cfg = cfg or {}
        local height = tonumber(cfg.Height) or 250
        local autoRotate = (cfg.AutoRotate ~= false)
        local targetModel = cfg.Model

        local card = Utility.Create("Frame", {
            Name = "ViewportPreviewCard",
            Size = UDim2.new(1, 0, 0, height),
            ClipsDescendants = true,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 9)
        local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.35)
        Themes.Register(stroke, { Color = "Border" })

        -- Subtle studio backdrop gradient
        Utility.Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 195, 220)),
            }),
            Rotation = 90,
            Parent = card,
        })

        local vp = Utility.Create("ViewportFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Ambient = Color3.fromRGB(190, 200, 225),
            LightColor = Color3.fromRGB(255, 255, 255),
            LightDirection = Vector3.new(-0.8, -1.0, -1.0),
            ZIndex = 11,
            Parent = card,
        })

        local worldModel = Utility.Create("WorldModel", { Parent = vp })
        local cam = Utility.Create("Camera", { FieldOfView = 38, Parent = vp })
        vp.CurrentCamera = cam

        local overlayLayer = Utility.Create("Frame", {
            Name = "PreviewOverlay",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 13,
            Parent = card,
        })

        -- State for all customizable preview features
        local state = {
            BoxStyle = cfg.BoxStyle or (cfg.ShowBox == false and "Off" or "2D Box"), -- "Off" | "2D Box" | "Corner Box"
            BoxFill = (cfg.BoxFill == true),
            BoxFillAlpha = tonumber(cfg.BoxFillAlpha) or 0.84,
            ShowName = (cfg.ShowName ~= false),
            ShowDistance = (cfg.ShowDistance ~= false),
            ShowTool = (cfg.ShowTool == true),
            ToolText = tostring(cfg.ToolText or "[Classic Sword]"),
            ShowHealth = (cfg.ShowHealth ~= false),
            ShowHealthText = (cfg.ShowHealthText == true),
            HealthPercent = tonumber(cfg.HealthPercent) or 0.86,
            ShowArmor = (cfg.ShowArmor == true),
            ArmorPercent = tonumber(cfg.ArmorPercent) or 0.65,
            ShowHeadDot = (cfg.ShowHeadDot == true),
            ShowSkeleton = (cfg.ShowSkeleton == true),
            ShowTracer = (cfg.ShowTracer == true),
            TracerOrigin = tostring(cfg.TracerOrigin or "Bottom"), -- "Bottom" | "Center" | "Top"
            ShowGlow = (cfg.ShowGlow == true),
            GlowStyle = tostring(cfg.GlowStyle or "Glow Shell"), -- "Glow Shell" | "Solid Chams" | "ForceField"
            GlowTransparency = tonumber(cfg.GlowTransparency) or 0.55,
            Color = cfg.Color or Themes.GetColor("Accent"),
            GlowColor = cfg.GlowColor or cfg.Color or Themes.GetColor("Accent"),
            SkeletonColor = cfg.SkeletonColor or Color3.fromRGB(241, 245, 249),
            TracerColor = cfg.TracerColor or cfg.Color or Themes.GetColor("Accent"),
            NameColor = cfg.NameColor or Color3.fromRGB(241, 245, 249),
        }

        -- Full 2D Box + Fill
        local boxFrame = Utility.Create("Frame", {
            Name = "BoxFrame",
            BackgroundColor3 = state.Color,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 13,
            Parent = overlayLayer,
        })
        local boxStroke = Utility.Stroke(boxFrame, state.Color, 1.5, 0.04)

        -- 8 Corner Box Bracket Lines (2 per corner)
        local cornerLines = {}
        for i = 1, 8 do
            local ln = Utility.Create("Frame", {
                Name = "Corner_" .. i,
                BackgroundColor3 = state.Color,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 14,
                Parent = overlayLayer,
            })
            cornerLines[i] = ln
        end

        -- Name Tag (Streamer Mode aware!)
        local realVpName = Players.LocalPlayer and Players.LocalPlayer.DisplayName or "Character"
        local nameLbl = Utility.Create("TextLabel", {
            Size = UDim2.fromOffset(180, 15),
            AnchorPoint = Vector2.new(0.5, 1),
            BackgroundTransparency = 1,
            Text = (lib.StreamerMode == true) and tostring(lib.StreamerAlias or "ExiumHub_User") or realVpName,
            TextColor3 = state.NameColor,
            TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
            TextStrokeTransparency = 0.25,
            Font = Themes.FontBold,
            TextSize = 11,
            Visible = state.ShowName,
            ZIndex = 16,
            Parent = overlayLayer,
        })
        if lib.OnStreamerModeChanged then
            lib._connMgr:Add(lib.OnStreamerModeChanged:Connect(function(on, alias)
                if nameLbl and nameLbl.Parent then
                    nameLbl.Text = on and tostring(alias or lib.StreamerAlias or "ExiumHub_User") or realVpName
                end
            end))
        end

        -- Bottom Info Tag (Distance + optional Tool)
        local distLbl = Utility.Create("TextLabel", {
            Size = UDim2.fromOffset(180, 14),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Text = "24.5m",
            TextColor3 = Color3.fromRGB(226, 232, 240),
            TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
            TextStrokeTransparency = 0.25,
            Font = Themes.FontMono,
            TextSize = 10,
            Visible = state.ShowDistance,
            ZIndex = 16,
            Parent = overlayLayer,
        })

        -- Health Bar (left edge of projected box)
        local hpTrack = Utility.Create("Frame", {
            Size = UDim2.fromOffset(4, 100),
            BackgroundColor3 = Color3.fromRGB(10, 14, 24),
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            Visible = state.ShowHealth,
            ZIndex = 15,
            Parent = overlayLayer,
        })
        Utility.Corner(hpTrack, 2)
        local hpFill = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, state.HealthPercent, 0),
            Position = UDim2.new(0, 0, 1, 0),
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = Themes.GetColor("Success"),
            BorderSizePixel = 0,
            ZIndex = 16,
            Parent = hpTrack,
        })
        Utility.Corner(hpFill, 2)

        local hpText = Utility.Create("TextLabel", {
            Size = UDim2.fromOffset(36, 12),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Text = tostring(math.floor(state.HealthPercent * 100)),
            TextColor3 = Color3.fromRGB(241, 245, 249),
            TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
            TextStrokeTransparency = 0.25,
            Font = Themes.FontBold,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Right,
            Visible = state.ShowHealth and state.ShowHealthText,
            ZIndex = 16,
            Parent = overlayLayer,
        })

        -- Armor / Shield Bar (bottom edge of box)
        local armorTrack = Utility.Create("Frame", {
            Size = UDim2.fromOffset(80, 3),
            BackgroundColor3 = Color3.fromRGB(10, 14, 24),
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            Visible = state.ShowArmor,
            ZIndex = 15,
            Parent = overlayLayer,
        })
        Utility.Corner(armorTrack, 2)
        local armorFill = Utility.Create("Frame", {
            Size = UDim2.new(state.ArmorPercent, 0, 1, 0),
            BackgroundColor3 = Color3.fromRGB(56, 189, 248),
            BorderSizePixel = 0,
            ZIndex = 16,
            Parent = armorTrack,
        })
        Utility.Corner(armorFill, 2)

        -- Head Dot / Circle
        local headDot = Utility.Create("Frame", {
            Size = UDim2.fromOffset(10, 10),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = state.Color,
            BackgroundTransparency = 0.72,
            Visible = state.ShowHeadDot,
            ZIndex = 16,
            Parent = overlayLayer,
        })
        Utility.Corner(headDot, 5)
        local headStroke = Utility.Stroke(headDot, state.Color, 1.4, 0.05)

        -- Tracer Line (2D rotated line frame)
        local tracerLine = Utility.Create("Frame", {
            Name = "TracerLine",
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = state.TracerColor,
            BorderSizePixel = 0,
            Visible = state.ShowTracer,
            ZIndex = 13,
            Parent = overlayLayer,
        })

        -- Skeleton Lines Pool (up to 14 bone segments for R15/R6)
        local skelLines = {}
        for i = 1, 14 do
            skelLines[i] = Utility.Create("Frame", {
                Name = "Bone_" .. i,
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = state.SkeletonColor,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 14,
                Parent = overlayLayer,
            })
        end

        local function drawLine2D(frame, x1, y1, x2, y2, thickness, color)
            local dx = x2 - x1
            local dy = y2 - y1
            local len = math.sqrt(dx * dx + dy * dy)
            if len < 1 then
                frame.Visible = false
                return
            end
            frame.Visible = true
            frame.BackgroundColor3 = color
            frame.Size = UDim2.fromOffset(math.floor(len + 0.5), thickness or 1.5)
            frame.Position = UDim2.fromOffset((x1 + x2) * 0.5, (y1 + y2) * 0.5)
            frame.Rotation = math.deg(math.atan2(dy, dx))
        end

        -- Bottom hint bar
        local hintLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -16, 0, 15),
            Position = UDim2.new(0, 8, 1, -18),
            BackgroundTransparency = 1,
            Text = Locale.T("DragToRotate"),
            Font = Themes.Font,
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 17,
            Parent = card,
        })
        Themes.Register(hintLbl, { TextColor3 = "TextDim" })
        Locale.Register(hintLbl, "DragToRotate")

        -- 3D Rig & Glow Shell State
        local clonedRig = nil
        local glowShell = nil
        local bodyParts = {}
        local originalPartProps = {}
        local centerPoint = Vector3.new(0, 0, 0)
        local camDistance = 8.2
        local yaw = math.rad(16)
        local dragging = false
        local lastX = 0

        local BODY_PART_NAMES = {
            Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
            LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
            RightUpperArm = true, RightLowerArm = true, RightHand = true,
            LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
            RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
            ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
        }

        local R15_BONES = {
            { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
            { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
            { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
            { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
            { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
        }

        local R6_BONES = {
            { "Head", "Torso" },
            { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
            { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
        }

        local function rebuildGlowShell()
            if glowShell and glowShell.Parent then
                glowShell:Destroy()
                glowShell = nil
            end
            -- Restore original part visuals first
            for part, orig in pairs(originalPartProps) do
                if part and part.Parent then
                    pcall(function()
                        part.Color = orig.Color
                        part.Material = orig.Material
                        part.Transparency = orig.Transparency
                        if orig.TextureID ~= nil then part.TextureID = orig.TextureID end
                    end)
                end
            end

            if not clonedRig or not state.ShowGlow then return end

            if state.GlowStyle == "Solid Chams" or state.GlowStyle == "ForceField" then
                local mat = (state.GlowStyle == "ForceField") and Enum.Material.ForceField or Enum.Material.Neon
                for _, part in ipairs(bodyParts) do
                    if part and part.Parent then
                        pcall(function()
                            part.Color = state.GlowColor
                            part.Material = mat
                            part.Transparency = (state.GlowStyle == "ForceField") and 0.1 or math.clamp(state.GlowTransparency * 0.4, 0, 0.6)
                            if part:IsA("MeshPart") then part.TextureID = "" end
                        end)
                    end
                end
            else
                -- "Glow Shell": slightly inflated Neon silhouette aura around the character!
                local shell = Utility.Create("Model", { Name = "ExiumGlowShell", Parent = worldModel })
                for _, part in ipairs(bodyParts) do
                    if part and part.Parent then
                        local okC, copy = pcall(function()
                            local p = Instance.new("Part")
                            p.Size = part.Size * 1.12
                            p.CFrame = part.CFrame
                            p.Anchored = true
                            p.CanCollide = false
                            p.Material = Enum.Material.Neon
                            p.Color = state.GlowColor
                            p.Transparency = math.clamp(state.GlowTransparency, 0.15, 0.92)
                            p.Shape = (part.Name == "Head") and Enum.PartType.Ball or Enum.PartType.Block
                            p.Parent = shell
                            return p
                        end)
                    end
                end
                glowShell = shell
            end
        end

        local function loadCharacterModel(srcModel)
            if clonedRig and clonedRig.Parent then
                clonedRig:Destroy()
                clonedRig = nil
            end
            if glowShell and glowShell.Parent then
                glowShell:Destroy()
                glowShell = nil
            end
            table.clear(bodyParts)
            table.clear(originalPartProps)

            local source = srcModel or (Players.LocalPlayer and Players.LocalPlayer.Character)
            if not source then return false end

            local prevArch = source.Archivable
            source.Archivable = true
            local ok, clone = pcall(function() return source:Clone() end)
            source.Archivable = prevArch
            if not ok or not clone then return false end

            for _, d in ipairs(clone:GetDescendants()) do
                if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ForceField") then
                    d:Destroy()
                elseif d:IsA("BasePart") then
                    d.Anchored = true
                    d.CanCollide = false
                end
            end

            clone.Parent = worldModel
            clonedRig = clone

            -- Collect body parts (excluding HumanoidRootPart) for tight bounding box & glow shell
            local minV = Vector3.new(math.huge, math.huge, math.huge)
            local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)

            for _, d in ipairs(clone:GetChildren()) do
                if d:IsA("BasePart") and BODY_PART_NAMES[d.Name] then
                    table.insert(bodyParts, d)
                end
            end
            if #bodyParts == 0 then
                for _, d in ipairs(clone:GetDescendants()) do
                    if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then
                        table.insert(bodyParts, d)
                    end
                end
            end

            for _, p in ipairs(bodyParts) do
                originalPartProps[p] = {
                    Color = p.Color,
                    Material = p.Material,
                    Transparency = p.Transparency,
                    TextureID = p:IsA("MeshPart") and p.TextureID or nil,
                }
                local half = p.Size * 0.5
                local cf = p.CFrame
                for sx = -1, 1, 2 do
                    for sy = -1, 1, 2 do
                        for sz = -1, 1, 2 do
                            local pt = cf:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
                            minV = Vector3.new(math.min(minV.X, pt.X), math.min(minV.Y, pt.Y), math.min(minV.Z, pt.Z))
                            maxV = Vector3.new(math.max(maxV.X, pt.X), math.max(maxV.Y, pt.Y), math.max(maxV.Z, pt.Z))
                        end
                    end
                end
            end

            if minV.X < math.huge then
                centerPoint = (minV + maxV) * 0.5
                local rigH = math.max(maxV.Y - minV.Y, 4.2)
                local rigW = math.max(maxV.X - minV.X, maxV.Z - minV.Z, 2.5)
                local fovRad = math.rad(cam.FieldOfView * 0.5)
                -- Frame full body with comfortable margin for Name above head & Distance below feet!
                camDistance = math.max((rigH * 0.5) / math.tan(fovRad) * 1.58, rigW * 2.1)
            else
                centerPoint = Vector3.new(0, 0, 0)
                camDistance = 8.6
            end

            rebuildGlowShell()
            return true
        end

        -- Exact 3D world point -> 2D pixel inside ViewportFrame
        local function projectToViewport(worldPos)
            local vpSize = vp.AbsoluteSize
            if vpSize.X <= 1 or vpSize.Y <= 1 then return nil end
            local rel = cam.CFrame:PointToObjectSpace(worldPos)
            local z = -rel.Z
            if z <= 0.1 then return nil end
            local halfH = z * math.tan(math.rad(cam.FieldOfView * 0.5))
            local aspect = vpSize.X / vpSize.Y
            local halfW = halfH * aspect
            local u = 0.5 + (rel.X / (2 * halfW))
            local v = 0.5 - (rel.Y / (2 * halfH))
            return u * vpSize.X, v * vpSize.Y
        end

        local function updateOverlayVisuals()
            if not clonedRig or #bodyParts == 0 then return end
            local vpSize = vp.AbsoluteSize
            if vpSize.X <= 4 or vpSize.Y <= 4 then return end

            -- Project all 8 corners of every body part -> exact tight pixel bounding box!
            local minX, minY = math.huge, math.huge
            local maxX, maxY = -math.huge, -math.huge
            for _, p in ipairs(bodyParts) do
                if p and p.Parent then
                    local half = p.Size * 0.5
                    local cf = p.CFrame
                    for sx = -1, 1, 2 do
                        for sy = -1, 1, 2 do
                            for sz = -1, 1, 2 do
                                local pt = cf:PointToWorldSpace(Vector3.new(sx * half.X, sy * half.Y, sz * half.Z))
                                local px, py = projectToViewport(pt)
                                if px and py then
                                    if px < minX then minX = px end
                                    if px > maxX then maxX = px end
                                    if py < minY then minY = py end
                                    if py > maxY then maxY = py end
                                end
                            end
                        end
                    end
                end
            end

            if minX == math.huge then return end

            -- Slight clean padding around character edges
            local padX, padY = 4, 4
            minX = math.max(4, minX - padX)
            maxX = math.min(vpSize.X - 4, maxX + padX)
            minY = math.max(16, minY - padY)
            maxY = math.min(vpSize.Y - 18, maxY + padY)
            local bw = math.max(maxX - minX, 16)
            local bh = math.max(maxY - minY, 24)
            local cx = (minX + maxX) * 0.5

            -- 1. Box / Corner Box / Box Fill
            local is2D = (state.BoxStyle == "2D Box")
            local isCorner = (state.BoxStyle == "Corner Box")
            boxFrame.Position = UDim2.fromOffset(minX, minY)
            boxFrame.Size = UDim2.fromOffset(bw, bh)
            boxFrame.BackgroundColor3 = state.Color
            boxFrame.BackgroundTransparency = state.BoxFill and state.BoxFillAlpha or 1
            boxFrame.Visible = is2D or (isCorner and state.BoxFill)
            boxStroke.Enabled = is2D
            boxStroke.Color = state.Color

            local cLen = math.max(math.floor(math.min(bw, bh) * 0.24), 8)
            local thick = 2
            local cornerDefs = {
                { minX, minY, cLen, thick }, { minX, minY, thick, cLen },
                { maxX - cLen, minY, cLen, thick }, { maxX - thick, minY, thick, cLen },
                { minX, maxY - thick, cLen, thick }, { minX, maxY - cLen, thick, cLen },
                { maxX - cLen, maxY - thick, cLen, thick }, { maxX - thick, maxY - cLen, thick, cLen },
            }
            for i = 1, 8 do
                local ln = cornerLines[i]
                ln.Visible = isCorner
                if isCorner then
                    local d = cornerDefs[i]
                    ln.BackgroundColor3 = state.Color
                    ln.Position = UDim2.fromOffset(d[1], d[2])
                    ln.Size = UDim2.fromOffset(d[3], d[4])
                end
            end

            -- 2. Name Tag (above head)
            nameLbl.Visible = state.ShowName
            nameLbl.TextColor3 = state.NameColor
            nameLbl.Position = UDim2.fromOffset(cx, minY - 2)

            -- 3. Armor Bar (below box) & Distance/Tool Tag
            local bottomOffset = maxY + 3
            armorTrack.Visible = state.ShowArmor
            if state.ShowArmor then
                armorTrack.Position = UDim2.fromOffset(minX, bottomOffset)
                armorTrack.Size = UDim2.fromOffset(bw, 3)
                armorFill.Size = UDim2.new(state.ArmorPercent, 0, 1, 0)
                bottomOffset += 6
            end

            local showBottomTag = state.ShowDistance or state.ShowTool
            distLbl.Visible = showBottomTag
            if showBottomTag then
                if state.ShowDistance and state.ShowTool then
                    distLbl.Text = "24.5m  •  " .. state.ToolText
                elseif state.ShowDistance then
                    distLbl.Text = "24.5m"
                else
                    distLbl.Text = state.ToolText
                end
                distLbl.Position = UDim2.fromOffset(cx, bottomOffset)
            end

            -- 4. Health Bar (hugging left edge of box with smooth green->yellow->red color!)
            hpTrack.Visible = state.ShowHealth
            hpText.Visible = state.ShowHealth and state.ShowHealthText
            if state.ShowHealth then
                hpTrack.Position = UDim2.fromOffset(minX - 7, minY)
                hpTrack.Size = UDim2.fromOffset(4, bh)
                local hp = state.HealthPercent
                hpFill.Size = UDim2.new(1, 0, hp, 0)
                local hpCol = (hp >= 0.5)
                    and Color3.fromRGB(245, 158, 11):Lerp(Color3.fromRGB(52, 211, 153), (hp - 0.5) * 2)
                    or Color3.fromRGB(244, 63, 94):Lerp(Color3.fromRGB(245, 158, 11), hp * 2)
                hpFill.BackgroundColor3 = hpCol
                if state.ShowHealthText then
                    hpText.Text = tostring(math.floor(hp * 100 + 0.5))
                    hpText.TextColor3 = hpCol
                    hpText.Position = UDim2.fromOffset(minX - 10, minY + bh * (1 - hp))
                end
            end

            -- 5. Head Dot (exact projected Head position)
            local headPart = clonedRig:FindFirstChild("Head")
            if state.ShowHeadDot and headPart then
                local hx, hy = projectToViewport(headPart.Position)
                if hx and hy then
                    headDot.Visible = true
                    headDot.Position = UDim2.fromOffset(hx, hy)
                    headDot.BackgroundColor3 = state.Color
                    headStroke.Color = state.Color
                else
                    headDot.Visible = false
                end
            else
                headDot.Visible = false
            end

            -- 6. Tracer Line
            if state.ShowTracer then
                local ox, oy = vpSize.X * 0.5, vpSize.Y
                if state.TracerOrigin == "Center" then
                    oy = vpSize.Y * 0.5
                elseif state.TracerOrigin == "Top" then
                    oy = 0
                end
                drawLine2D(tracerLine, ox, oy, cx, maxY, 1.4, state.TracerColor)
            else
                tracerLine.Visible = false
            end

            -- 7. Live 3D-Projected Skeleton Lines
            if state.ShowSkeleton then
                local bones = clonedRig:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
                for i = 1, #skelLines do
                    local pair = bones[i]
                    if pair then
                        local pA = clonedRig:FindFirstChild(pair[1])
                        local pB = clonedRig:FindFirstChild(pair[2])
                        if pA and pB then
                            local x1, y1 = projectToViewport(pA.Position)
                            local x2, y2 = projectToViewport(pB.Position)
                            if x1 and y1 and x2 and y2 then
                                drawLine2D(skelLines[i], x1, y1, x2, y2, 1.5, state.SkeletonColor)
                            else
                                skelLines[i].Visible = false
                            end
                        else
                            skelLines[i].Visible = false
                        end
                    else
                        skelLines[i].Visible = false
                    end
                end
            else
                for i = 1, #skelLines do
                    skelLines[i].Visible = false
                end
            end
        end

        -- Try initial load & retry when character spawns
        task.spawn(function()
            if not loadCharacterModel(targetModel) and Players.LocalPlayer then
                local char = Players.LocalPlayer.CharacterAdded:Wait()
                task.wait(0.4)
                if card and card.Parent and not lib.Unloaded then
                    loadCharacterModel(char)
                end
            end
        end)

        -- Drag horizontally to spin 3D preview
        card.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                lastX = inp.Position.X
            end
        end)
        lib._connMgr:Add(UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                local dx = inp.Position.X - lastX
                lastX = inp.Position.X
                yaw -= dx * 0.014
            end
        end))
        lib._connMgr:Add(UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end))

        lib._connMgr:Add(RunService.RenderStepped:Connect(function(dt)
            if not card or not card.Parent or lib.Unloaded then return end
            if not card.Visible then return end
            if autoRotate and not dragging then
                yaw += dt * 0.52
            end
            local camPos = centerPoint + Vector3.new(math.sin(yaw) * camDistance, 0.15, math.cos(yaw) * camDistance)
            cam.CFrame = CFrame.lookAt(camPos, centerPoint)
            updateOverlayVisuals()
        end))

        local vpObj = { Holder = card, Viewport = vp }

        function vpObj:SetPreviewOptions(opts)
            if type(opts) ~= "table" then return self end
            if opts.Box ~= nil then
                state.BoxStyle = (opts.Box == true) and "2D Box" or "Off"
            end
            if opts.BoxStyle ~= nil then state.BoxStyle = tostring(opts.BoxStyle) end
            if opts.BoxFill ~= nil then state.BoxFill = (opts.BoxFill == true) end
            if opts.BoxFillAlpha ~= nil then state.BoxFillAlpha = math.clamp(tonumber(opts.BoxFillAlpha) or 0.84, 0.1, 0.98) end
            if opts.Name ~= nil then state.ShowName = (opts.Name == true) end
            if opts.Distance ~= nil then state.ShowDistance = (opts.Distance == true) end
            if opts.Tool ~= nil then state.ShowTool = (opts.Tool == true) end
            if opts.ToolText ~= nil then state.ToolText = tostring(opts.ToolText) end
            if opts.Health ~= nil then state.ShowHealth = (opts.Health == true) end
            if opts.HealthText ~= nil then state.ShowHealthText = (opts.HealthText == true) end
            if opts.HealthPercent ~= nil then state.HealthPercent = math.clamp(tonumber(opts.HealthPercent) or 1, 0, 1) end
            if opts.Armor ~= nil then state.ShowArmor = (opts.Armor == true) end
            if opts.ArmorPercent ~= nil then state.ArmorPercent = math.clamp(tonumber(opts.ArmorPercent) or 1, 0, 1) end
            if opts.HeadDot ~= nil then state.ShowHeadDot = (opts.HeadDot == true) end
            if opts.Skeleton ~= nil then state.ShowSkeleton = (opts.Skeleton == true) end
            if opts.Tracer ~= nil then state.ShowTracer = (opts.Tracer == true) end
            if opts.TracerOrigin ~= nil then state.TracerOrigin = tostring(opts.TracerOrigin) end
            if opts.AutoRotate ~= nil then autoRotate = (opts.AutoRotate == true) end
            if opts.NameText ~= nil then nameLbl.Text = tostring(opts.NameText) end
            if typeof(opts.Color) == "Color3" then
                state.Color = opts.Color
                state.TracerColor = opts.Color
            end
            if typeof(opts.NameColor) == "Color3" then state.NameColor = opts.NameColor end
            if typeof(opts.SkeletonColor) == "Color3" then state.SkeletonColor = opts.SkeletonColor end
            if typeof(opts.TracerColor) == "Color3" then state.TracerColor = opts.TracerColor end

            local needGlowRebuild = false
            if opts.Glow ~= nil then state.ShowGlow = (opts.Glow == true); needGlowRebuild = true end
            if opts.GlowStyle ~= nil then state.GlowStyle = tostring(opts.GlowStyle); needGlowRebuild = true end
            if opts.GlowTransparency ~= nil then state.GlowTransparency = math.clamp(tonumber(opts.GlowTransparency) or 0.55, 0.1, 0.95); needGlowRebuild = true end
            if typeof(opts.GlowColor) == "Color3" then state.GlowColor = opts.GlowColor; needGlowRebuild = true end
            if needGlowRebuild then rebuildGlowShell() end

            return self
        end

        function vpObj:RefreshCharacter(customModel)
            loadCharacterModel(customModel)
            return self
        end

        registerSearchable(ctx, card, cfg.Title or "3D character preview viewport")
        return vpObj
    end

    function target:AddCharacterPreview(cfg)
        return self:AddViewport(cfg)
    end

    -- 24. ADD SORTABLE PRIORITY LIST (True Smooth Animated Drag & Drop + Up/Down Controls!)
    function target:AddSortableList(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Sortable_" .. tostring(math.random(1000, 9999)))
        end
        cfg = cfg or {}
        local text = cfg.Text
        local hasLabel = (text ~= nil and tostring(text) ~= "")
        local initialValues = (type(cfg.Values) == "table") and table.clone(cfg.Values) or { "Priority 1", "Priority 2", "Priority 3" }

        local PAD = 6
        local ROW_H = 30
        local GAP = 4
        local STEP = ROW_H + GAP

        local holder = Utility.Create("Frame", {
            Name = "SortableList_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Utility.ListLayout(holder, 5)

        if hasLabel then
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16),
                BackgroundTransparency = 1,
                Text = tostring(text),
                Font = Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextMuted" })
        end

        local listBox = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, PAD * 2 + ROW_H),
            ClipsDescendants = false,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(listBox, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(listBox, 8)
        local listStroke = Utility.Stroke(listBox, Themes.GetColor("Border"), 1, 0.4)
        Themes.Register(listStroke, { Color = "Border" })

        local sortable = {
            Type = "SortableList",
            Index = idx,
            Text = tostring(text or idx),
            Value = initialValues,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(sortable._callbacks, cfg.Callback)
        end

        local entries = {}
        local draggingEntry = nil
        local dragStartMouseY = 0
        local dragStartRowY = 0
        local dragOrigIdx = 1

        local function slotY(i)
            return PAD + (i - 1) * STEP
        end

        local function syncValueFromEntries()
            local out = {}
            for i, e in ipairs(entries) do
                out[i] = e.Name
            end
            sortable.Value = out
        end

        local function fireChanged()
            syncValueFromEntries()
            local snapshot = table.clone(sortable.Value)
            for _, fn in ipairs(sortable._callbacks) do
                task.spawn(fn, snapshot)
            end
        end

        local function setRowZ(entry, baseZ)
            entry.Row.ZIndex = baseZ
            entry.DragHit.ZIndex = baseZ + 1
            if entry.GripIcon then entry.GripIcon.ZIndex = baseZ + 2 end
            entry.RankLbl.ZIndex = baseZ + 2
            entry.NameLbl.ZIndex = baseZ + 2
            entry.UpBtn.ZIndex = baseZ + 3
            if entry.UpIcon then entry.UpIcon.ZIndex = baseZ + 4 end
            entry.DownBtn.ZIndex = baseZ + 3
            if entry.DownIcon then entry.DownIcon.ZIndex = baseZ + 4 end
        end

        local function updateOrderBtnState(btn, icon, disabled)
            btn.Active = not disabled
            btn.BackgroundTransparency = disabled and 1 or 0.65
            if icon then
                icon.ImageColor3 = disabled and Themes.GetColor("TextDim") or Themes.GetColor("Text")
                icon.ImageTransparency = disabled and 0.55 or 0
            end
        end

        local function layoutSlots(animate, skipEntry)
            local total = #entries
            local boxH = PAD * 2 + math.max(total, 1) * ROW_H + math.max(total - 1, 0) * GAP
            listBox.Size = UDim2.new(1, 0, 0, boxH)

            for i, e in ipairs(entries) do
                e.Index = i
                local isFirst = (i == 1)
                e.RankLbl.Text = "#" .. tostring(i)
                e.RankLbl.BackgroundColor3 = isFirst and Themes.GetColor("Accent") or Themes.GetColor("SurfaceHover")
                e.RankLbl.BackgroundTransparency = isFirst and 0.78 or 0.35
                e.RankLbl.TextColor3 = isFirst and Themes.GetColor("Accent") or Themes.GetColor("TextMuted")

                updateOrderBtnState(e.UpBtn, e.UpIcon, i <= 1)
                updateOrderBtnState(e.DownBtn, e.DownIcon, i >= total)

                if e ~= skipEntry then
                    local targetPos = UDim2.new(0, PAD, 0, slotY(i))
                    if animate then
                        Utility.Tween(e.Row, 0.18, { Position = targetPos }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                    else
                        e.Row.Position = targetPos
                    end
                end
            end
        end

        local function findEntryIndex(entry)
            for i, e in ipairs(entries) do
                if e == entry then return i end
            end
            return nil
        end

        local function rebuildEntries()
            draggingEntry = nil
            for _, child in ipairs(listBox:GetChildren()) do
                if child:IsA("Frame") then child:Destroy() end
            end
            table.clear(entries)

            for i, itemName in ipairs(sortable.Value) do
                local row = Utility.Create("Frame", {
                    Name = "SortableRow_" .. tostring(i),
                    Size = UDim2.new(1, -(PAD * 2), 0, ROW_H),
                    Position = UDim2.new(0, PAD, 0, slotY(i)),
                    ZIndex = 12,
                    Parent = listBox,
                })
                Themes.Register(row, { BackgroundColor3 = "SurfaceElevated" })
                Utility.Corner(row, 6)
                local rowStroke = Utility.Stroke(row, Themes.GetColor("Border"), 1, 0.52)
                Themes.Register(rowStroke, { Color = "Border" })

                -- Full-row draggable handle (covers everything left of the up/down buttons)
                local dragHit = Utility.Create("TextButton", {
                    Size = UDim2.new(1, -54, 1, 0),
                    Position = UDim2.new(0, 0, 0, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 13,
                    Parent = row,
                })

                -- Grip handle PNG icon
                local gripIc = Icons.Create(row, "grip-vertical", 13, Themes.GetColor("TextDim"), 14)
                if gripIc then
                    gripIc.Position = UDim2.new(0, 6, 0.5, 0)
                    gripIc.AnchorPoint = Vector2.new(0, 0.5)
                    Themes.Register(gripIc, { ImageColor3 = "TextDim" })
                end

                -- Rank badge (#1, #2, ...)
                local rankBadge = Utility.Create("TextLabel", {
                    Size = UDim2.fromOffset(24, 18),
                    Position = UDim2.new(0, 22, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = Themes.GetColor("SurfaceHover"),
                    BackgroundTransparency = 0.35,
                    Text = "#" .. tostring(i),
                    TextColor3 = Themes.GetColor("TextMuted"),
                    Font = Themes.FontBold,
                    TextSize = 10,
                    ZIndex = 14,
                    Parent = row,
                })
                Utility.Corner(rankBadge, 5)

                local nameLbl = Utility.Create("TextLabel", {
                    Size = UDim2.new(1, -104, 1, 0),
                    Position = UDim2.new(0, 52, 0, 0),
                    BackgroundTransparency = 1,
                    Text = tostring(itemName),
                    Font = Themes.Font,
                    TextSize = 12,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 14,
                    Parent = row,
                })
                Themes.Register(nameLbl, { TextColor3 = "Text" })

                local function makeOrderBtn(iconName, xOffset)
                    local b = Utility.Create("TextButton", {
                        Size = UDim2.fromOffset(20, 20),
                        Position = UDim2.new(1, xOffset, 0.5, 0),
                        AnchorPoint = Vector2.new(1, 0.5),
                        BackgroundTransparency = 0.65,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 15,
                        Parent = row,
                    })
                    Themes.Register(b, { BackgroundColor3 = "SurfaceHover" })
                    Utility.Corner(b, 5)
                    local ic = Icons.Create(b, iconName, 11, Themes.GetColor("Text"), 16)
                    if ic then
                        ic.Position = UDim2.fromScale(0.5, 0.5)
                        ic.AnchorPoint = Vector2.new(0.5, 0.5)
                    end
                    b.MouseEnter:Connect(function()
                        if b.Active then Utility.Tween(b, 0.1, { BackgroundTransparency = 0.15 }) end
                    end)
                    b.MouseLeave:Connect(function()
                        if b.Active then Utility.Tween(b, 0.1, { BackgroundTransparency = 0.65 }) end
                    end)
                    return b, ic
                end

                local upBtn, upIc = makeOrderBtn("chevron-up", -28)
                local downBtn, downIc = makeOrderBtn("chevron-down", -5)

                local entry = {
                    Name = tostring(itemName),
                    Index = i,
                    Row = row,
                    Stroke = rowStroke,
                    DragHit = dragHit,
                    GripIcon = gripIc,
                    RankLbl = rankBadge,
                    NameLbl = nameLbl,
                    UpBtn = upBtn,
                    UpIcon = upIc,
                    DownBtn = downBtn,
                    DownIcon = downIc,
                }
                table.insert(entries, entry)

                -- Hover highlight on draggable handle
                dragHit.MouseEnter:Connect(function()
                    if draggingEntry == nil then
                        Utility.Tween(row, 0.12, { BackgroundColor3 = Themes.GetColor("SurfaceHover") })
                        if gripIc then Utility.Tween(gripIc, 0.12, { ImageColor3 = Themes.GetColor("Accent") }) end
                    end
                end)
                dragHit.MouseLeave:Connect(function()
                    if draggingEntry ~= entry then
                        Utility.Tween(row, 0.12, { BackgroundColor3 = Themes.GetColor("SurfaceElevated") })
                        if gripIc then Utility.Tween(gripIc, 0.12, { ImageColor3 = Themes.GetColor("TextDim") }) end
                    end
                end)

                -- Begin smooth drag-and-drop reorder
                dragHit.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        if #entries < 2 then return end
                        draggingEntry = entry
                        dragStartMouseY = inp.Position.Y
                        dragStartRowY = row.Position.Y.Offset
                        dragOrigIdx = findEntryIndex(entry) or 1

                        setRowZ(entry, 28)
                        Utility.Tween(row, 0.12, { BackgroundColor3 = Themes.GetColor("SurfaceHover") })
                        Utility.Tween(rowStroke, 0.12, { Color = Themes.GetColor("Accent"), Transparency = 0.05, Thickness = 1.6 })
                        if gripIc then Utility.Tween(gripIc, 0.12, { ImageColor3 = Themes.GetColor("Accent") }) end
                    end
                end)

                -- Animated Up / Down button swaps
                upBtn.MouseButton1Click:Connect(function()
                    local cur = findEntryIndex(entry)
                    if cur and cur > 1 then
                        Utility.PlaySound("Click")
                        entries[cur], entries[cur - 1] = entries[cur - 1], entries[cur]
                        layoutSlots(true)
                        fireChanged()
                    end
                end)
                downBtn.MouseButton1Click:Connect(function()
                    local cur = findEntryIndex(entry)
                    if cur and cur < #entries then
                        Utility.PlaySound("Click")
                        entries[cur], entries[cur + 1] = entries[cur + 1], entries[cur]
                        layoutSlots(true)
                        fireChanged()
                    end
                end)
            end

            layoutSlots(false)
        end

        -- Global drag tracking & animated slot displacement
        local dragMoveConn = UserInputService.InputChanged:Connect(function(inp)
            if not draggingEntry then return end
            if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if not draggingEntry.Row or not draggingEntry.Row.Parent then
                draggingEntry = nil
                return
            end

            local dpi = math.max(lib._dpiScale or 1, 0.25)
            local maxY = slotY(#entries)
            local rawY = dragStartRowY + (inp.Position.Y - dragStartMouseY) / dpi
            local clampedY = math.clamp(rawY, PAD - 3, maxY + 3)
            draggingEntry.Row.Position = UDim2.new(0, PAD, 0, clampedY)

            local curIdx = findEntryIndex(draggingEntry)
            if not curIdx then return end
            local midY = clampedY + ROW_H * 0.5
            local targetIdx = math.clamp(math.floor((midY - PAD) / STEP) + 1, 1, #entries)

            if targetIdx ~= curIdx then
                table.remove(entries, curIdx)
                table.insert(entries, targetIdx, draggingEntry)
                syncValueFromEntries()
                layoutSlots(true, draggingEntry)
                Utility.PlaySound("Hover")
            end
        end)

        local dragEndConn = UserInputService.InputEnded:Connect(function(inp)
            if not draggingEntry then return end
            if inp.UserInputType ~= Enum.UserInputType.MouseButton1 and inp.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local finished = draggingEntry
            draggingEntry = nil

            local finalIdx = findEntryIndex(finished) or 1
            if finished.Row and finished.Row.Parent then
                Utility.Tween(finished.Row, 0.18, {
                    Position = UDim2.new(0, PAD, 0, slotY(finalIdx)),
                    BackgroundColor3 = Themes.GetColor("SurfaceElevated"),
                }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                Utility.Tween(finished.Stroke, 0.16, {
                    Color = Themes.GetColor("Border"),
                    Transparency = 0.52,
                    Thickness = 1,
                })
                if finished.GripIcon then
                    Utility.Tween(finished.GripIcon, 0.16, { ImageColor3 = Themes.GetColor("TextDim") })
                end
                task.delay(0.19, function()
                    if finished.Row and finished.Row.Parent and draggingEntry ~= finished then
                        setRowZ(finished, 12)
                    end
                end)
            end

            layoutSlots(true)
            if finalIdx ~= dragOrigIdx then
                Utility.PlaySound("Click")
                fireChanged()
            end
        end)
        lib._connMgr:Add(dragMoveConn)
        lib._connMgr:Add(dragEndConn)

        Themes.RegisterCallback(function()
            if listBox and listBox.Parent and draggingEntry == nil then
                layoutSlots(false)
            end
        end)

        function sortable:SetValue(newList, silent)
            if type(newList) ~= "table" then return end
            self.Value = table.clone(newList)
            rebuildEntries()
            if not silent then fireChanged() end
        end

        function sortable:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        rebuildEntries()
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text or idx)
        if idx and not ctx.IsFavorites then lib.Options[idx] = sortable end
        return sortable
    end

    -- 25. ADD VISUAL THEME PALETTE GRID (2-Column Live Swatch Cards for Built-In + Custom Themes!)
    function target:AddThemeGrid(cfg)
        cfg = cfg or {}
        local gridH = tonumber(cfg.Height) or 210
        local onSelect = cfg.Callback

        local wrap = Utility.Create("Frame", {
            Name = "ThemePaletteGrid",
            Size = UDim2.new(1, 0, 0, gridH),
            ClipsDescendants = true,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(wrap, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(wrap, 8)
        local wrapStroke = Utility.Stroke(wrap, Themes.GetColor("Border"), 1, 0.4)
        Themes.Register(wrapStroke, { Color = "Border" })

        local scroll = Utility.Create("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ZIndex = 11,
            Parent = wrap,
        })
        Themes.Register(scroll, { ScrollBarImageColor3 = "Accent" })
        Utility.Padding(scroll, 7, 8, 8, 7)

        Utility.Create("UIGridLayout", {
            CellSize = UDim2.new(0.5, -4, 0, 50),
            CellPadding = UDim2.fromOffset(6, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = scroll,
        })

        local cardRefs = {}

        local function syncActiveBorder()
            local activeName = Themes.CurrentName
            for tName, info in pairs(cardRefs) do
                if info.Stroke and info.Stroke.Parent then
                    local isAct = (tName == activeName)
                    info.Stroke.Color = isAct and info.Accent or info.Border
                    info.Stroke.Thickness = isAct and 1.8 or 1
                    info.Stroke.Transparency = isAct and 0.02 or 0.45
                end
            end
        end

        local function createTile(themeName, pal, order, isCustom)
            local bgCol = pal.Background or Color3.fromRGB(11, 15, 25)
            local surfCol = pal.SurfaceElevated or pal.Surface or Color3.fromRGB(22, 30, 48)
            local accCol = pal.Accent or Color3.fromRGB(99, 102, 241)
            local acc2Col = pal.AccentSecondary or accCol
            local borderCol = pal.Border or Color3.fromRGB(45, 58, 85)
            local textCol = pal.Text or Color3.fromRGB(241, 245, 249)

            local tile = Utility.Create("TextButton", {
                Name = "ThemeCard_" .. tostring(themeName),
                BackgroundColor3 = bgCol,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = order,
                ClipsDescendants = true,
                ZIndex = 12,
                Parent = scroll,
            })
            Utility.Corner(tile, 7)
            local st = Utility.Stroke(tile, borderCol, 1, 0.45)

            -- Top mini surface strip
            local strip = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 18),
                BackgroundColor3 = surfCol,
                BorderSizePixel = 0,
                ZIndex = 13,
                Parent = tile,
            })

            -- 3 color swatch dots (Accent, AccentSecondary, Text)
            local dotColors = { accCol, acc2Col, textCol }
            for dIdx, dCol in ipairs(dotColors) do
                local d = Utility.Create("Frame", {
                    Size = UDim2.fromOffset(8, 8),
                    Position = UDim2.new(0, 6 + (dIdx - 1) * 11, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundColor3 = dCol,
                    ZIndex = 14,
                    Parent = strip,
                })
                Utility.Corner(d, 4)
            end

            local badgeText = isCustom and "CUSTOM" or (pal.Glass and "GLASS" or nil)
            if badgeText then
                local bLbl = Utility.Create("TextLabel", {
                    Size = UDim2.fromOffset(isCustom and 40 or 34, 12),
                    Position = UDim2.new(1, -5, 0.5, 0),
                    AnchorPoint = Vector2.new(1, 0.5),
                    BackgroundColor3 = accCol,
                    BackgroundTransparency = isCustom and 0.65 or 0.72,
                    Text = badgeText,
                    TextColor3 = textCol,
                    Font = Themes.FontBold,
                    TextSize = 7,
                    ZIndex = 14,
                    Parent = strip,
                })
                Utility.Corner(bLbl, 3)
            end

            Utility.Create("TextLabel", {
                Size = UDim2.new(1, -12, 0, 22),
                Position = UDim2.new(0, 6, 0, 23),
                BackgroundTransparency = 1,
                Text = tostring(themeName),
                TextColor3 = textCol,
                Font = Themes.FontBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 14,
                Parent = tile,
            })

            cardRefs[themeName] = { Stroke = st, Accent = accCol, Border = borderCol }

            tile.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                if type(onSelect) == "function" then
                    task.spawn(onSelect, themeName, isCustom == true)
                elseif isCustom then
                    lib:SetTheme(pal)
                else
                    lib:SetTheme(themeName)
                end
            end)
        end

        local function rebuildGrid(customEntries)
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") then child:Destroy() end
            end
            table.clear(cardRefs)

            local order = 0
            -- 1) Render user Custom Themes first or right after built-ins? Put Custom Themes at the TOP so users immediately see their own creations!
            if type(customEntries) == "table" then
                for _, item in ipairs(customEntries) do
                    if type(item) == "table" and item.Name and type(item.Palette) == "table" then
                        order += 1
                        createTile(item.Name, item.Palette, order, true)
                    end
                end
            end

            -- 2) Render all 21 Built-In Themes
            local names = Themes.GetNames()
            for _, themeName in ipairs(names) do
                local pal = Themes.BuiltIn[themeName]
                if pal then
                    order += 1
                    createTile(themeName, pal, order, false)
                end
            end

            syncActiveBorder()
        end

        Themes.OnThemeChanged:Connect(function()
            if wrap and wrap.Parent then syncActiveBorder() end
        end)
        rebuildGrid(cfg.CustomThemes)

        local gridObj = { Holder = wrap }
        function gridObj:Refresh(customEntries)
            rebuildGrid(customEntries)
            return self
        end
        return gridObj
    end

    -- 26. ADD VISUAL CARD SELECTOR (Rich Icon + Title + Subtitle Card Grid Selector!)
    function target:AddCardSelector(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("CardSelector_" .. tostring(math.random(1000, 9999)))
        end
        cfg = cfg or {}
        local text = cfg.Text
        local hasLabel = (text ~= nil and tostring(text) ~= "")
        local cols = math.clamp(tonumber(cfg.Columns) or 2, 1, 4)
        local cardH = tonumber(cfg.CardHeight) or 64
        local rawItems = (type(cfg.Values) == "table") and cfg.Values or {}

        local normalized = {}
        for _, it in ipairs(rawItems) do
            if type(it) == "table" then
                local val = it.Value or it.Title or it.Name or "Option"
                table.insert(normalized, {
                    Value = val,
                    Title = tostring(it.Title or it.Name or val),
                    Desc = tostring(it.Desc or it.Description or ""),
                    Icon = it.Icon or "sparkles",
                    Badge = it.Badge,
                    Color = it.Color,
                })
            else
                table.insert(normalized, {
                    Value = it,
                    Title = tostring(it),
                    Desc = "",
                    Icon = "check",
                })
            end
        end

        local defaultVal = cfg.Default
        if defaultVal == nil and normalized[1] then
            defaultVal = normalized[1].Value
        end

        local holder = Utility.Create("Frame", {
            Name = "CardSelector_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Utility.ListLayout(holder, 5)

        if hasLabel then
            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -4, 0, 16),
                BackgroundTransparency = 1,
                Text = tostring(text),
                Font = Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 11,
                Parent = holder,
            })
            Themes.Register(lbl, { TextColor3 = "TextMuted" })
        end

        local rowsCount = math.max(1, math.ceil(#normalized / cols))
        local gridGap = 6
        local gridH = rowsCount * cardH + (rowsCount - 1) * gridGap

        local gridFrame = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, gridH),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = holder,
        })
        Utility.Create("UIGridLayout", {
            CellSize = UDim2.new(1 / cols, -math.floor(gridGap * (cols - 1) / cols), 0, cardH),
            CellPadding = UDim2.fromOffset(gridGap, gridGap),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = gridFrame,
        })

        local selector = {
            Type = "CardSelector",
            Index = idx,
            Text = tostring(text or idx),
            Value = defaultVal,
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(selector._callbacks, cfg.Callback)
        end

        local tileRefs = {}

        local function syncSelection(animate)
            local dur = animate and 0.16 or 0
            local curAcc = Themes.GetColor("Accent")
            local curBorder = Themes.GetColor("Border")
            local curSurf = Themes.GetColor("InputBackground")
            local curText = Themes.GetColor("Text")
            local curMuted = Themes.GetColor("TextMuted")

            for _, ref in ipairs(tileRefs) do
                local isSel = (selector.Value == ref.Value)
                local tileAcc = ref.Color and Themes.GetColor(ref.Color) or curAcc
                Utility.Tween(ref.Btn, dur, {
                    BackgroundColor3 = isSel and tileAcc or curSurf,
                    BackgroundTransparency = isSel and 0.84 or 0.05,
                })
                Utility.Tween(ref.Stroke, dur, {
                    Color = isSel and tileAcc or curBorder,
                    Thickness = isSel and 1.6 or 1,
                    Transparency = isSel and 0.06 or 0.42,
                })
                if ref.CheckDot then
                    Utility.Tween(ref.CheckDot, dur, {
                        BackgroundTransparency = isSel and 0.05 or 1,
                    })
                    if ref.CheckIcon then
                        Utility.Tween(ref.CheckIcon, dur, { ImageTransparency = isSel and 0 or 1 })
                    end
                end
                if ref.IconBox then
                    Utility.Tween(ref.IconBox, dur, {
                        BackgroundColor3 = tileAcc,
                        BackgroundTransparency = isSel and 0.18 or 0.82,
                    })
                end
                if ref.IconImg then
                    Utility.Tween(ref.IconImg, dur, {
                        ImageColor3 = isSel and Color3.fromRGB(255, 255, 255) or tileAcc,
                    })
                end
                ref.TitleLbl.TextColor3 = isSel and curText or curMuted
            end
        end

        for i, item in ipairs(normalized) do
            local tileAcc = item.Color and Themes.GetColor(item.Color) or Themes.GetColor("Accent")
            local btn = Utility.Create("TextButton", {
                Name = "CardOpt_" .. tostring(item.Value),
                BackgroundColor3 = Themes.GetColor("InputBackground"),
                BackgroundTransparency = 0.05,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = i,
                ClipsDescendants = true,
                ZIndex = 12,
                Parent = gridFrame,
            })
            Utility.Corner(btn, 8)
            local st = Utility.Stroke(btn, Themes.GetColor("Border"), 1, 0.42)

            local iconBox = Utility.Create("Frame", {
                Size = UDim2.fromOffset(28, 28),
                Position = UDim2.new(0, 9, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = tileAcc,
                BackgroundTransparency = 0.82,
                ZIndex = 13,
                Parent = btn,
            })
            Utility.Corner(iconBox, 7)
            local icImg = Icons.Create(iconBox, item.Icon, 14, tileAcc, 14)
            if icImg then
                icImg.Position = UDim2.fromScale(0.5, 0.5)
                icImg.AnchorPoint = Vector2.new(0.5, 0.5)
            end

            local hasDesc = (item.Desc ~= "")
            local titleLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -68, 0, hasDesc and 16 or 22),
                Position = UDim2.new(0, 44, hasDesc and 0 or 0.5, hasDesc and 10 or 0),
                AnchorPoint = Vector2.new(0, hasDesc and 0 or 0.5),
                BackgroundTransparency = 1,
                Text = item.Title,
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 13,
                Parent = btn,
            })

            if hasDesc then
                local descLbl = Utility.Create("TextLabel", {
                    Size = UDim2.new(1, -54, 0, 26),
                    Position = UDim2.new(0, 44, 0, 27),
                    BackgroundTransparency = 1,
                    Text = item.Desc,
                    Font = Themes.Font,
                    TextSize = 9,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextYAlignment = Enum.TextYAlignment.Top,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    ZIndex = 13,
                    Parent = btn,
                })
                Themes.Register(descLbl, { TextColor3 = "TextDim" })
            end

            if item.Badge then
                local bPill = Utility.Create("TextLabel", {
                    Size = UDim2.new(0, 0, 0, 14),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Position = UDim2.new(1, -28, 0, 7),
                    AnchorPoint = Vector2.new(1, 0),
                    BackgroundColor3 = tileAcc,
                    BackgroundTransparency = 0.78,
                    Text = " " .. string.upper(tostring(item.Badge)) .. " ",
                    TextColor3 = tileAcc,
                    Font = Themes.FontBold,
                    TextSize = 8,
                    ZIndex = 14,
                    Parent = btn,
                })
                Utility.Corner(bPill, 4)
            end

            -- Active checkmark badge top-right
            local checkDot = Utility.Create("Frame", {
                Size = UDim2.fromOffset(16, 16),
                Position = UDim2.new(1, -7, 0, 7),
                AnchorPoint = Vector2.new(1, 0),
                BackgroundColor3 = tileAcc,
                BackgroundTransparency = 1,
                ZIndex = 14,
                Parent = btn,
            })
            Utility.Corner(checkDot, 8)
            local checkIc = Icons.Create(checkDot, "check", 10, Color3.fromRGB(255, 255, 255), 15)
            if checkIc then
                checkIc.Position = UDim2.fromScale(0.5, 0.5)
                checkIc.AnchorPoint = Vector2.new(0.5, 0.5)
                checkIc.ImageTransparency = 1
            end

            table.insert(tileRefs, {
                Value = item.Value,
                Color = item.Color,
                Btn = btn,
                Stroke = st,
                IconBox = iconBox,
                IconImg = icImg,
                TitleLbl = titleLbl,
                CheckDot = checkDot,
                CheckIcon = checkIc,
            })

            btn.MouseEnter:Connect(function()
                if selector.Value ~= item.Value then
                    Utility.Tween(st, 0.12, { Transparency = 0.18 })
                end
            end)
            btn.MouseLeave:Connect(function()
                if selector.Value ~= item.Value then
                    Utility.Tween(st, 0.12, { Transparency = 0.42 })
                end
            end)
            btn.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                selector:SetValue(item.Value)
            end)
        end

        function selector:SetValue(val, silent)
            local changed = (self.Value ~= val)
            self.Value = val
            syncSelection(true)
            if changed and not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, self.Value)
                end
                lib._notifyDependencyUpdate()
            end
        end

        function selector:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        Themes.RegisterCallback(function()
            if holder and holder.Parent then syncSelection(false) end
        end)

        syncSelection(false)
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text or idx)
        bindFavoritePin(ctx, gridFrame, {
            Id = "CardSelector_" .. tostring(idx or text),
            Title = tostring(text or idx),
            Source = selector,
            Default = defaultVal,
            CanPin = false,
        })

        if idx and not ctx.IsFavorites then lib.Options[idx] = selector end
        return selector
    end

    -- 27. ADD 2D XY PAD (Dual-Axis Interactive Coordinate Control!)
    function target:AddXYPad(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("XYPad_" .. tostring(math.random(1000, 9999)))
        end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx)
        local minX = tonumber(cfg.MinX) or -100
        local maxX = tonumber(cfg.MaxX) or 100
        local minY = tonumber(cfg.MinY) or -100
        local maxY = tonumber(cfg.MaxY) or 100
        local rounding = tonumber(cfg.Rounding) or 0
        local suffix = tostring(cfg.Suffix or "")
        local padH = tonumber(cfg.Height) or 132
        local def = cfg.Default or { X = (minX + maxX) * 0.5, Y = (minY + maxY) * 0.5 }
        local defX = Utility.Round(math.clamp(tonumber(def.X or def[1]) or 0, minX, maxX), rounding)
        local defY = Utility.Round(math.clamp(tonumber(def.Y or def[2]) or 0, minY, maxY), rounding)

        local holder = Utility.Create("Frame", {
            Name = "XYPad_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, padH + 24),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -110, 0, 18),
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        local coordLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 108, 0, 18),
            Position = UDim2.new(1, -2, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            Text = "",
            Font = Themes.FontMono,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(coordLbl, { TextColor3 = "Accent" })

        local pad = Utility.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, padH),
            Position = UDim2.new(0, 0, 0, 22),
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(pad, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(pad, 8)
        local padStroke = Utility.Stroke(pad, Themes.GetColor("Border"), 1, 0.35)
        Themes.Register(padStroke, { Color = "Border" })

        -- Center crosshair reference lines
        local centerV = Utility.Create("Frame", {
            Size = UDim2.new(0, 1, 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            BackgroundTransparency = 0.65,
            BorderSizePixel = 0,
            ZIndex = 12,
            Parent = pad,
        })
        local centerH = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            Position = UDim2.fromScale(0, 0.5),
            BackgroundTransparency = 0.65,
            BorderSizePixel = 0,
            ZIndex = 12,
            Parent = pad,
        })
        Themes.Register(centerV, { BackgroundColor3 = "Border" })
        Themes.Register(centerH, { BackgroundColor3 = "Border" })

        -- Live Accent guide lines following handle
        local guideV = Utility.Create("Frame", {
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundTransparency = 0.68,
            BorderSizePixel = 0,
            ZIndex = 12,
            Parent = pad,
        })
        local guideH = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundTransparency = 0.68,
            BorderSizePixel = 0,
            ZIndex = 12,
            Parent = pad,
        })
        Themes.Register(guideV, { BackgroundColor3 = "Accent" })
        Themes.Register(guideH, { BackgroundColor3 = "Accent" })

        -- Draggable Handle Dot
        local handle = Utility.Create("Frame", {
            Size = UDim2.fromOffset(14, 14),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 14,
            Parent = pad,
        })
        Utility.Corner(handle, 7)
        local hStroke = Utility.Stroke(handle, Themes.GetColor("Accent"), 2, 0.05)
        Themes.Register(hStroke, { Color = "Accent" })

        local xyObj = {
            Type = "XYPad",
            Index = idx,
            Text = text,
            Value = { X = defX, Y = defY },
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(xyObj._callbacks, cfg.Callback)
        end

        local function render(animate)
            local px = math.clamp((xyObj.Value.X - minX) / math.max(maxX - minX, 0.0001), 0, 1)
            local py = 1 - math.clamp((xyObj.Value.Y - minY) / math.max(maxY - minY, 0.0001), 0, 1)
            local dur = animate and 0.08 or 0
            Utility.Tween(handle, dur, { Position = UDim2.fromScale(px, py) })
            Utility.Tween(guideV, dur, { Position = UDim2.fromScale(px, 0) })
            Utility.Tween(guideH, dur, { Position = UDim2.fromScale(0, py) })
            coordLbl.Text = string.format("X:%s%s  Y:%s%s", Utility.FormatNumber(xyObj.Value.X, rounding), suffix, Utility.FormatNumber(xyObj.Value.Y, rounding), suffix)
        end

        function xyObj:SetValue(tbl, silent)
            if type(tbl) ~= "table" then return end
            local nx = Utility.Round(math.clamp(tonumber(tbl.X or tbl[1]) or self.Value.X, minX, maxX), rounding)
            local ny = Utility.Round(math.clamp(tonumber(tbl.Y or tbl[2]) or self.Value.Y, minY, maxY), rounding)
            local changed = (nx ~= self.Value.X or ny ~= self.Value.Y)
            self.Value = { X = nx, Y = ny }
            render(true)
            if changed and not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, { X = nx, Y = ny })
                end
            end
        end

        function xyObj:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        local dragging = false
        local function updateFromPos(mx, my)
            local p = pad.AbsolutePosition
            local s = pad.AbsoluteSize
            local px = math.clamp((mx - p.X) / math.max(s.X, 1), 0, 1)
            local py = math.clamp((my - p.Y) / math.max(s.Y, 1), 0, 1)
            local vx = minX + (maxX - minX) * px
            local vy = minY + (maxY - minY) * (1 - py)
            xyObj:SetValue({ X = vx, Y = vy })
        end

        pad.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                updateFromPos(inp.Position.X, inp.Position.Y)
                Utility.Tween(handle, 0.1, { Size = UDim2.fromOffset(16, 16) })
                Utility.Tween(padStroke, 0.12, { Color = Themes.GetColor("Accent"), Transparency = 0.12 })
            end
        end)
        lib._connMgr:Add(UserInputService.InputChanged:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                updateFromPos(inp.Position.X, inp.Position.Y)
            end
        end))
        lib._connMgr:Add(UserInputService.InputEnded:Connect(function(inp)
            if dragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                dragging = false
                Utility.Tween(handle, 0.1, { Size = UDim2.fromOffset(14, 14) })
                Utility.Tween(padStroke, 0.12, { Color = Themes.GetColor("Border"), Transparency = 0.35 })
            end
        end))

        render(false)
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text)
        bindFavoritePin(ctx, pad, {
            Id = "XYPad_" .. tostring(idx or text),
            Title = text,
            Source = xyObj,
            Default = { X = defX, Y = defY },
            CanPin = false,
        })
        if idx and not ctx.IsFavorites then lib.Options[idx] = xyObj end
        return xyObj
    end

    -- 28. ADD TIMER / COUNTDOWN & STOPWATCH CARD
    function target:AddTimer(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Timer_" .. tostring(math.random(1000, 9999)))
        end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx or "Timer")
        local mode = (tostring(cfg.Mode or "Countdown") == "Stopwatch") and "Stopwatch" or "Countdown"
        local duration = math.max(tonumber(cfg.Duration) or 60, 1)
        local loop = cfg.Loop == true
        local running = cfg.AutoStart == true
        local elapsed = 0

        local card = Utility.Create("Frame", {
            Name = "TimerCard_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 86),
            ZIndex = 10,
            Parent = containerFrame,
        })
        Themes.Register(card, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(card, 8)
        local stroke = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.4)
        Themes.Register(stroke, { Color = "Border" })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.55, 0, 0, 16),
            Position = UDim2.new(0, 10, 0, 8),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.FontBold,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(titleLbl, { TextColor3 = "Text" })

        local modeBadge = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 0, 14),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(0, 10, 0, 26),
            BackgroundColor3 = Themes.GetColor("Accent"),
            BackgroundTransparency = 0.82,
            Text = " " .. string.upper(mode) .. " ",
            TextColor3 = Themes.GetColor("Accent"),
            Font = Themes.FontBold,
            TextSize = 8,
            ZIndex = 11,
            Parent = card,
        })
        Utility.Corner(modeBadge, 4)

        local clockLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(0.45, -10, 0, 26),
            Position = UDim2.new(1, -10, 0, 10),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            Text = "00:00.0",
            Font = Themes.FontMono,
            TextSize = 18,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(clockLbl, { TextColor3 = "Accent" })

        local progTrack = Utility.Create("Frame", {
            Size = UDim2.new(1, -20, 0, 5),
            Position = UDim2.new(0, 10, 0, 46),
            ClipsDescendants = true,
            ZIndex = 11,
            Parent = card,
        })
        Themes.Register(progTrack, { BackgroundColor3 = "SurfaceHover" })
        Utility.Corner(progTrack, 3)

        local progFill = Utility.Create("Frame", {
            Size = UDim2.new(mode == "Countdown" and 1 or 0, 0, 1, 0),
            ZIndex = 12,
            Parent = progTrack,
        })
        Themes.Register(progFill, { BackgroundColor3 = "Accent" })
        Utility.Corner(progFill, 3)

        local btnRow = Utility.Create("Frame", {
            Size = UDim2.new(1, -20, 0, 22),
            Position = UDim2.new(0, 10, 1, -28),
            BackgroundTransparency = 1,
            ZIndex = 11,
            Parent = card,
        })

        local function makeMiniBtn(label, xScale, wScale, xOff, wOff, isPrimary)
            local b = Utility.Create("TextButton", {
                Size = UDim2.new(wScale, wOff, 1, 0),
                Position = UDim2.new(xScale, xOff, 0, 0),
                Text = label,
                Font = Themes.FontBold,
                TextSize = 10,
                AutoButtonColor = false,
                ZIndex = 12,
                Parent = btnRow,
            })
            Utility.Corner(b, 6)
            if isPrimary then
                Themes.Register(b, { BackgroundColor3 = "Accent" })
                b.TextColor3 = Color3.fromRGB(255, 255, 255)
            else
                Themes.Register(b, { BackgroundColor3 = "SurfaceElevated", TextColor3 = "TextMuted" })
                Utility.Stroke(b, Themes.GetColor("Border"), 1, 0.45)
            end
            return b
        end

        local startBtn = makeMiniBtn(running and "Pause" or "Start", 0, (mode == "Countdown") and 0.46 or 0.62, 0, -3, true)
        local resetBtn = makeMiniBtn("Reset", (mode == "Countdown") and 0.46 or 0.62, (mode == "Countdown") and 0.27 or 0.38, 3, -3, false)
        local addBtn = (mode == "Countdown") and makeMiniBtn("+15s", 0.73, 0.27, 3, -3, false) or nil

        local function fmtTime(sec)
            sec = math.max(0, sec)
            local m = math.floor(sec / 60)
            local s = math.floor(sec % 60)
            local d = math.floor((sec - math.floor(sec)) * 10)
            return string.format("%02d:%02d.%d", m, s, d)
        end

        local function renderTimer()
            if mode == "Countdown" then
                local rem = math.max(0, duration - elapsed)
                clockLbl.Text = fmtTime(rem)
                local pct = math.clamp(rem / math.max(duration, 0.001), 0, 1)
                progFill.Size = UDim2.new(pct, 0, 1, 0)
            else
                clockLbl.Text = fmtTime(elapsed)
                local pct = (elapsed % 60) / 60
                progFill.Size = UDim2.new(pct, 0, 1, 0)
            end
            startBtn.Text = running and "Pause" or "Start"
        end

        local timerObj = {
            Type = "Timer",
            Index = idx,
            Holder = card,
        }
        function timerObj:Start() running = true; renderTimer(); return self end
        function timerObj:Pause() running = false; renderTimer(); return self end
        function timerObj:Reset() elapsed = 0; renderTimer(); return self end
        function timerObj:SetDuration(sec) duration = math.max(tonumber(sec) or 60, 1); elapsed = 0; renderTimer(); return self end
        function timerObj:GetRemaining() return (mode == "Countdown") and math.max(0, duration - elapsed) or elapsed end

        startBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            if mode == "Countdown" and elapsed >= duration then elapsed = 0 end
            running = not running
            renderTimer()
        end)
        resetBtn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            running = false
            elapsed = 0
            renderTimer()
        end)
        if addBtn then
            addBtn.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                duration += 15
                renderTimer()
            end)
        end

        local hbConn = RunService.Heartbeat:Connect(function(dt)
            if not card or not card.Parent or lib.Unloaded then return end
            if not running then return end
            elapsed += dt
            if mode == "Countdown" and elapsed >= duration then
                elapsed = duration
                renderTimer()
                if type(cfg.OnFinish) == "function" then
                    task.spawn(cfg.OnFinish)
                elseif type(cfg.Callback) == "function" then
                    task.spawn(cfg.Callback)
                end
                if loop then
                    elapsed = 0
                else
                    running = false
                    renderTimer()
                end
            else
                renderTimer()
            end
        end)
        lib._connMgr:Add(hbConn)

        renderTimer()
        registerSearchable(ctx, card, text)
        return timerObj
    end

    -- 29. ADD ACCORDION (Smooth Animated Expandable FAQ / Guide Sections!)
    function target:AddAccordion(cfg)
        cfg = cfg or {}
        local items = cfg.Items
        if type(items) ~= "table" then
            items = { { Title = cfg.Title or "Details", Content = cfg.Content or "", Icon = cfg.Icon, DefaultOpen = cfg.DefaultOpen == true } }
        end
        local exclusive = (cfg.Exclusive ~= false)

        local wrap = Utility.Create("Frame", {
            Name = "AccordionGroup",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })
        Utility.ListLayout(wrap, 5)

        local panels = {}

        for _, it in ipairs(items) do
            local HEADER_H = 32
            local card = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, HEADER_H),
                ClipsDescendants = true,
                ZIndex = 11,
                Parent = wrap,
            })
            Themes.Register(card, { BackgroundColor3 = "InputBackground" })
            Utility.Corner(card, 7)
            local st = Utility.Stroke(card, Themes.GetColor("Border"), 1, 0.42)
            Themes.Register(st, { Color = "Border" })

            local hdr = Utility.Create("TextButton", {
                Size = UDim2.new(1, 0, 0, HEADER_H),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 12,
                Parent = card,
            })

            local tx = 10
            if it.Icon then
                local ic = Icons.Create(hdr, it.Icon, 13, Themes.GetColor("Accent"), 13)
                if ic then
                    ic.Position = UDim2.new(0, 10, 0.5, 0)
                    ic.AnchorPoint = Vector2.new(0, 0.5)
                    Themes.Register(ic, { ImageColor3 = "Accent" })
                    tx = 28
                end
            end

            local tLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -(tx + 26), 1, 0),
                Position = UDim2.new(0, tx, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(it.Title or "Section"),
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 13,
                Parent = hdr,
            })
            Themes.Register(tLbl, { TextColor3 = "Text" })

            local chev = Icons.Create(hdr, "chevron-down", 13, Themes.GetColor("TextDim"), 13)
            if chev then
                chev.Position = UDim2.new(1, -14, 0.5, 0)
                chev.AnchorPoint = Vector2.new(0.5, 0.5)
                Themes.Register(chev, { ImageColor3 = "TextDim" })
            end

            local body = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                Position = UDim2.new(0, 0, 0, HEADER_H),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 12,
                Parent = card,
            })
            Utility.Padding(body, 2, 10, 10, 10)
            local cLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Text = tostring(it.Content or ""),
                Font = Themes.Font,
                TextSize = 11,
                TextWrapped = true,
                RichText = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 13,
                Parent = body,
            })
            Themes.Register(cLbl, { TextColor3 = "TextMuted" })

            local panel = { Open = (it.DefaultOpen == true), Token = 0 }
            function panel:SetOpen(state, animate)
                self.Open = (state == true)
                self.Token += 1
                local myTok = self.Token
                if chev then
                    Utility.Tween(chev, animate and 0.22 or 0, { Rotation = self.Open and 180 or 0 }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                end
                if not animate then
                    if self.Open then
                        card.Size = UDim2.new(1, 0, 0, 0)
                        card.AutomaticSize = Enum.AutomaticSize.Y
                    else
                        card.AutomaticSize = Enum.AutomaticSize.None
                        card.Size = UDim2.new(1, 0, 0, HEADER_H)
                    end
                    return
                end
                if self.Open then
                    local startH = math.max(card.AbsoluteSize.Y, HEADER_H)
                    local targetH = HEADER_H + math.max(body.AbsoluteSize.Y, 26)
                    card.AutomaticSize = Enum.AutomaticSize.None
                    card.Size = UDim2.new(1, 0, 0, startH)
                    local tw = Utility.Tween(card, 0.24, { Size = UDim2.new(1, 0, 0, targetH) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                    if tw then
                        tw.Completed:Connect(function()
                            if panel.Token == myTok and panel.Open then
                                card.Size = UDim2.new(1, 0, 0, 0)
                                card.AutomaticSize = Enum.AutomaticSize.Y
                            end
                        end)
                    end
                else
                    local startH = math.max(card.AbsoluteSize.Y, HEADER_H)
                    card.AutomaticSize = Enum.AutomaticSize.None
                    card.Size = UDim2.new(1, 0, 0, startH)
                    Utility.Tween(card, 0.22, { Size = UDim2.new(1, 0, 0, HEADER_H) }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
                end
            end
            table.insert(panels, panel)

            hdr.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                local nextOpen = not panel.Open
                if exclusive and nextOpen then
                    for _, other in ipairs(panels) do
                        if other ~= panel and other.Open then other:SetOpen(false, true) end
                    end
                end
                panel:SetOpen(nextOpen, true)
            end)

            panel:SetOpen(panel.Open, false)
            registerSearchable(ctx, card, tostring(it.Title or "") .. " " .. tostring(it.Content or ""))
        end

        return { Holder = wrap, Panels = panels }
    end

    -- 30. ADD GRADIENT PICKER (Dual HSV Color Swatches + Live Preview Strip + Angle Slider!)
    function target:AddGradientPicker(idx, cfg)
        if type(idx) == "table" then
            cfg = idx
            idx = cfg.Index or cfg.Text or ("Gradient_" .. tostring(math.random(1000, 9999)))
        end
        cfg = cfg or {}
        local text = tostring(cfg.Text or idx)
        local def = cfg.Default or {}
        local defA = typeof(def.ColorA) == "Color3" and def.ColorA or Themes.GetColor("Accent")
        local defB = typeof(def.ColorB) == "Color3" and def.ColorB or Themes.GetColor("AccentSecondary")
        local defAngle = math.clamp(math.floor(tonumber(def.Angle) or 45), 0, 360)

        local holder = Utility.Create("Frame", {
            Name = "GradientPicker_" .. tostring(idx),
            Size = UDim2.new(1, 0, 0, 74),
            BackgroundTransparency = 1,
            ZIndex = 10,
            Parent = containerFrame,
        })

        local titleLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -110, 0, 18),
            Position = UDim2.new(0, 2, 0, 0),
            BackgroundTransparency = 1,
            Text = text,
            Font = Themes.Font,
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(titleLbl, { TextColor3 = "TextMuted" })

        local angleLbl = Utility.Create("TextLabel", {
            Size = UDim2.fromOffset(36, 18),
            Position = UDim2.new(1, -60, 0, 0),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundTransparency = 1,
            Text = tostring(defAngle) .. "°",
            Font = Themes.FontBold,
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 11,
            Parent = holder,
        })
        Themes.Register(angleLbl, { TextColor3 = "Accent" })

        local swatchA = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(24, 16),
            Position = UDim2.new(1, -30, 0, 1),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = defA,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 12,
            Parent = holder,
        })
        Utility.Corner(swatchA, 5)
        Utility.Stroke(swatchA, Color3.fromRGB(255, 255, 255), 1, 0.65)

        local swatchB = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(24, 16),
            Position = UDim2.new(1, -2, 0, 1),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = defB,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 12,
            Parent = holder,
        })
        Utility.Corner(swatchB, 5)
        Utility.Stroke(swatchB, Color3.fromRGB(255, 255, 255), 1, 0.65)

        -- Live Gradient Preview Bar
        local preview = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 24),
            Position = UDim2.new(0, 0, 0, 22),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 11,
            Parent = holder,
        })
        Utility.Corner(preview, 7)
        Utility.Stroke(preview, Themes.GetColor("Border"), 1, 0.35)
        local grad = Utility.Gradient(preview, defA, defB, defAngle)

        -- Compact Angle Slider (0 - 360)
        local angBtn = Utility.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 18),
            Position = UDim2.new(0, 0, 0, 52),
            BackgroundTransparency = 1,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 11,
            Parent = holder,
        })
        local angTrack = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 5),
            Position = UDim2.new(0, 0, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            ZIndex = 11,
            Parent = angBtn,
        })
        Themes.Register(angTrack, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(angTrack, 3)

        local angFill = Utility.Create("Frame", {
            Size = UDim2.new(defAngle / 360, 0, 1, 0),
            ZIndex = 12,
            Parent = angTrack,
        })
        Themes.Register(angFill, { BackgroundColor3 = "Accent" })
        Utility.Corner(angFill, 3)

        local angThumb = Utility.Create("Frame", {
            Size = UDim2.fromOffset(11, 11),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(defAngle / 360, 0, 0.5, 0),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 13,
            Parent = angTrack,
        })
        Utility.Corner(angThumb, 6)
        Utility.Stroke(angThumb, Themes.GetColor("Accent"), 1.5, 0.1)

        local gpObj = {
            Type = "GradientPicker",
            Index = idx,
            Text = text,
            Value = { ColorA = defA, ColorB = defB, Angle = defAngle },
            Holder = holder,
            _callbacks = {},
        }
        if type(cfg.Callback) == "function" then
            table.insert(gpObj._callbacks, cfg.Callback)
        end

        local function renderGrad()
            local v = gpObj.Value
            swatchA.BackgroundColor3 = v.ColorA
            swatchB.BackgroundColor3 = v.ColorB
            grad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, v.ColorA),
                ColorSequenceKeypoint.new(1, v.ColorB),
            })
            grad.Rotation = v.Angle
            angleLbl.Text = tostring(v.Angle) .. "°"
            local pct = math.clamp(v.Angle / 360, 0, 1)
            angFill.Size = UDim2.new(pct, 0, 1, 0)
            angThumb.Position = UDim2.new(pct, 0, 0.5, 0)
        end

        function gpObj:SetValue(tbl, silent)
            if type(tbl) ~= "table" then return end
            local cA = typeof(tbl.ColorA) == "Color3" and tbl.ColorA or self.Value.ColorA
            local cB = typeof(tbl.ColorB) == "Color3" and tbl.ColorB or self.Value.ColorB
            local ang = math.clamp(math.floor((tonumber(tbl.Angle) or self.Value.Angle) + 0.5), 0, 360)
            self.Value = { ColorA = cA, ColorB = cB, Angle = ang }
            renderGrad()
            if not silent then
                for _, fn in ipairs(self._callbacks) do
                    task.spawn(fn, self.Value)
                end
            end
        end

        function gpObj:OnChanged(fn)
            if type(fn) == "function" then table.insert(self._callbacks, fn) end
            return self
        end

        swatchA.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            lib._popovers:OpenColorPicker({ _gA = gpObj }, swatchA, {
                Title = text .. " — Color A",
                Color = gpObj.Value.ColorA,
                OnChanged = function(c)
                    gpObj:SetValue({ ColorA = c })
                end,
            })
        end)
        swatchB.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            lib._popovers:OpenColorPicker({ _gB = gpObj }, swatchB, {
                Title = text .. " — Color B",
                Color = gpObj.Value.ColorB,
                OnChanged = function(c)
                    gpObj:SetValue({ ColorB = c })
                end,
            })
        end)

        local draggingAng = false
        local function updateAngleFromX(xPos)
            local pct = math.clamp((xPos - angTrack.AbsolutePosition.X) / math.max(angTrack.AbsoluteSize.X, 1), 0, 1)
            gpObj:SetValue({ Angle = math.floor(pct * 360 + 0.5) })
        end
        angBtn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingAng = true
                updateAngleFromX(inp.Position.X)
            end
        end)
        lib._connMgr:Add(UserInputService.InputChanged:Connect(function(inp)
            if draggingAng and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                updateAngleFromX(inp.Position.X)
            end
        end))
        lib._connMgr:Add(UserInputService.InputEnded:Connect(function(inp)
            if draggingAng and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                draggingAng = false
            end
        end))

        renderGrad()
        if cfg.Tooltip and lib._tooltip then lib._tooltip:Bind(holder, cfg.Tooltip) end
        registerSearchable(ctx, holder, text)
        bindFavoritePin(ctx, preview, {
            Id = "Gradient_" .. tostring(idx or text),
            Title = text,
            Source = gpObj,
            Default = { ColorA = defA, ColorB = defB, Angle = defAngle },
            CanPin = false,
        })
        if idx and not ctx.IsFavorites then lib.Options[idx] = gpObj end
        return gpObj
    end
end

return Elements
