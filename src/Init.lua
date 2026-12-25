-- ExiumHub UI Library | Init.lua
-- Main public API entry point

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")
local UIState = __exium_require("Core/UIState")
local Notifications = __exium_require("Systems/Notifications")
local Tooltip = __exium_require("Systems/Tooltip")
local Dialog = __exium_require("Systems/Dialog")
local Overlays = __exium_require("Systems/Overlays")
local Popovers = __exium_require("Systems/Popovers")
local KeySystem = __exium_require("Systems/KeySystem")
local Splash = __exium_require("Systems/Splash")
local Widgets = __exium_require("Systems/Widgets")
local Tour = __exium_require("Systems/Tour")
local QuickDock = __exium_require("Systems/QuickDock")
local Containers = __exium_require("Components/Containers")

local UserInputService = Services.UserInputService

-- Random Streamer Alias generator (e.g. ExiumHub_7x9k2m4p8q)
local ALIAS_CHARS = "abcdefghijklmnopqrstuvwxyz0123456789"
local function generateStreamerAlias()
    local buf = {}
    for i = 1, 10 do
        local idx = math.random(1, #ALIAS_CHARS)
        buf[i] = string.sub(ALIAS_CHARS, idx, idx)
    end
    return "ExiumHub_" .. table.concat(buf)
end

-- Restore persisted audio, privacy & density settings on startup
local savedStreamer = false
local savedDensity = "Comfortable"
do
    local savedSnd = UIState.Get("SoundEnabled", nil)
    if type(savedSnd) == "boolean" then Utility.SoundEnabled = savedSnd end
    local savedProf = UIState.Get("SoundProfile", nil)
    if type(savedProf) == "string" then Utility.SetSoundProfile(savedProf) end
    local savedVol = UIState.Get("SoundVolume", nil)
    if type(savedVol) == "number" then Utility.SetSoundVolume(savedVol) end
    if UIState.Get("StreamerMode", false) == true then savedStreamer = true end
    local d = UIState.Get("Density", "Comfortable")
    if d == "Compact" or d == "Comfortable" then savedDensity = d end
end

local Library = {
    Version = "5.0.1",
    Name = "ExiumHub",
    Toggles = {},
    Options = {},
    Unloaded = false,
    ToggleKeybind = nil,
    ShowCustomCursor = false,
    StreamerMode = savedStreamer,
    StreamerAlias = generateStreamerAlias(),
    Density = savedDensity,
    OnStreamerModeChanged = Utility.Signal.new(),
    OnDensityChanged = Utility.Signal.new(),
    Themes = Themes,
    Icons = Icons,
    Locale = Locale,
    UIState = UIState,
    Widgets = Widgets,
    Tour = Tour,
    Utility = Utility,
    Services = Services,
    _windows = {},
    _dependencyBoxes = {},
    _unloadCallbacks = {},
    _dpiScale = 1,
}

-- Clean up any prior ExiumHub UI instance in the GUI parent
local guiParent = Services.GetGuiParent()
local existing = guiParent and guiParent:FindFirstChild("ExiumHubUI")
if existing then
    pcall(function() existing:Destroy() end)
end

local connMgr = Utility.ConnectionManager.new()
Library._connMgr = connMgr

local screenGui = Utility.Create("ScreenGui", {
    Name = "ExiumHubUI",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
})
Services.ProtectGui(screenGui)
screenGui.Parent = guiParent
Library._gui = screenGui
Library.ScreenGui = screenGui

-- Root DPI UIScale controller
local dpiScaler = Utility.Create("UIScale", {
    Name = "ExiumDPIScale",
    Scale = 1,
    Parent = screenGui,
})

-- Core UI systems
Library._notifications = Notifications.new(screenGui, "Right", connMgr)
Library._tooltip = Tooltip.new(screenGui, connMgr)
Library._dialog = Dialog.new(screenGui)
Library._popovers = Popovers.new(screenGui, connMgr)
Library._overlays = Overlays.new(screenGui, connMgr, Library)
Library._quickDock = QuickDock.new(screenGui, connMgr, Library)
Library.KeybindFrame = Library._overlays.KeybindFrame

-- Fallback toggle hotkey (RightControl) when user hasn't assigned a custom ToggleKeybind
connMgr:Add(UserInputService.InputBegan:Connect(function(input, gp)
    if gp or Library.Unloaded then return end
    if Library.ToggleKeybind == nil and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        Library:Toggle()
    elseif typeof(Library.ToggleKeybind) == "EnumItem" and input.KeyCode == Library.ToggleKeybind then
        Library:Toggle()
    end
end))

function Library._notifyDependencyUpdate()
    for _, dep in ipairs(Library._dependencyBoxes) do
        if dep and dep.Update then
            pcall(dep.Update, dep)
        end
    end
end

-- ============================================================================
-- PUBLIC API
-- ============================================================================
function Library:ShowSplash(cfg)
    return Splash.Show(self, cfg)
end

function Library:SetLanguage(lang)
    local ok = Locale.SetLanguage(lang)
    if ok then
        UIState.Set("Language", Locale.Current)
    end
    return ok
end

function Library:CreateWidget(cfg)
    return Widgets.Create(self, cfg)
end

function Library:SetAnimationStyle(style)
    local s = tostring(style or "Pop")
    UIState.Set("AnimationStyle", s)
    for _, win in ipairs(self._windows) do
        if win.SetAnimationStyle then
            win:SetAnimationStyle(s)
        end
    end
end

function Library:SetPerformanceMode(enabled)
    local on = (enabled == true)
    Utility.PerformanceMode = on
    UIState.Set("PerformanceMode", on)
    for _, win in ipairs(self._windows) do
        if win.SetPerformanceMode then
            win:SetPerformanceMode(on)
        end
    end
end

function Library:SetBackgroundImage(source, opacity)
    for _, win in ipairs(self._windows) do
        if win.SetBackgroundImage then
            win:SetBackgroundImage(source, opacity)
        end
    end
end

function Library:SetBackgroundOpacity(opacity)
    for _, win in ipairs(self._windows) do
        if win.SetBackgroundOpacity then
            win:SetBackgroundOpacity(opacity)
        end
    end
end

function Library:StartTour(stepsOrOpts, opts)
    if type(stepsOrOpts) == "table" and #stepsOrOpts > 0 then
        Tour.Start(self, stepsOrOpts, opts)
    else
        Tour.StartDefault(self, nil, stepsOrOpts)
    end
end

function Library:StopTour()
    Tour.Stop()
end

function Library:ResetUIState()
    UIState.Reset()
end

function Library:CreateKeySystem(cfg)
    return KeySystem.Create(self, cfg)
end

function Library:CreateWindow(opts)
    return Containers.CreateWindow(self, opts)
end

function Library:Notify(arg1, arg2)
    if self._notifications then
        return self._notifications:Notify(arg1, arg2)
    end
    return nil
end

function Library:Dialog(cfg)
    if self._dialog then
        return self._dialog:Show(cfg)
    end
    return nil
end

function Library:Toggle()
    for _, win in ipairs(self._windows) do
        win:Toggle()
    end
end

function Library:Show()
    for _, win in ipairs(self._windows) do
        win:Show()
    end
end

function Library:Hide()
    for _, win in ipairs(self._windows) do
        win:Hide()
    end
end

function Library:SetWatermarkVisibility(visible)
    if self._overlays then
        self._overlays:SetWatermarkVisibility(visible)
    end
end

function Library:SetWatermark(text)
    if self._overlays then
        self._overlays:SetWatermark(text)
    end
end

function Library:SetKeybindListVisibility(visible)
    if self._overlays then
        self._overlays:SetKeybindListVisibility(visible)
    end
end

function Library:SetMobileButtonVisibility(visible)
    if self._overlays then
        self._overlays:SetMobileButtonVisibility(visible)
    end
end

function Library:SetQuickDockVisibility(visible)
    if self._quickDock then
        self._quickDock:SetVisible(visible)
    end
end

function Library:AddDockItem(spec)
    if self._quickDock then
        return self._quickDock:AddItem(spec)
    end
    return nil
end

function Library:RemoveDockItem(id)
    if self._quickDock then
        self._quickDock:RemoveItem(id)
    end
end

function Library:ToggleDockItem(spec)
    if self._quickDock then
        return self._quickDock:ToggleItem(spec)
    end
    return false
end

function Library:HasDockItem(id)
    if self._quickDock then
        return self._quickDock:HasItem(id)
    end
    return false
end

function Library:OpenCommandPalette()
    if self._overlays then
        self._overlays:OpenCommandPalette()
    end
end

function Library:SetTheme(themeOrName)
    return Themes.Apply(themeOrName)
end

function Library:SetThemeColor(token, color)
    Themes.SetColor(token, color)
end

function Library:UpdateColorsUsingRegistry()
    Themes.Refresh()
end

-- Ghost Wireframe Preview Overlay for live UI Scale Slider dragging
local scaleGhost = nil
local scaleGhostStroke = nil
local scaleGhostHeader = nil
local scaleGhostSide = nil
local scaleGhostBadge = nil
local scaleGhostTitle = nil
local scaleGhostSub = nil

local function ensureScaleGhost()
    if scaleGhost and scaleGhost.Parent then return scaleGhost end
    scaleGhost = Utility.Create("Frame", {
        Name = "ExiumDPIScalePreview",
        BackgroundColor3 = Themes.GetColor("Accent"),
        BackgroundTransparency = 0.88,
        Visible = false,
        ClipsDescendants = true,
        ZIndex = 240,
        Parent = screenGui,
    })
    Utility.Corner(scaleGhost, 14)
    scaleGhostStroke = Utility.Stroke(scaleGhost, Themes.GetColor("Accent"), 2, 0.12)

    -- Header wireframe divider line
    scaleGhostHeader = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 0, 50),
        BackgroundColor3 = Themes.GetColor("Accent"),
        BackgroundTransparency = 0.42,
        BorderSizePixel = 0,
        ZIndex = 241,
        Parent = scaleGhost,
    })

    -- Sidebar wireframe divider line
    scaleGhostSide = Utility.Create("Frame", {
        Size = UDim2.new(0, 1, 1, -50),
        Position = UDim2.new(0, 178, 0, 50),
        BackgroundColor3 = Themes.GetColor("Accent"),
        BackgroundTransparency = 0.42,
        BorderSizePixel = 0,
        ZIndex = 241,
        Parent = scaleGhost,
    })

    -- Centered preview info badge
    scaleGhostBadge = Utility.Create("Frame", {
        Size = UDim2.fromOffset(220, 48),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Themes.GetColor("Surface"),
        BackgroundTransparency = 0.08,
        ZIndex = 242,
        Parent = scaleGhost,
    })
    Utility.Corner(scaleGhostBadge, 10)
    Utility.Stroke(scaleGhostBadge, Themes.GetColor("Accent"), 1.2, 0.25)

    scaleGhostTitle = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -16, 0, 20),
        Position = UDim2.new(0, 8, 0, 6),
        BackgroundTransparency = 1,
        Text = "UI Scale: 100%",
        TextColor3 = Themes.GetColor("Text"),
        Font = Themes.FontBold,
        TextSize = 13,
        ZIndex = 243,
        Parent = scaleGhostBadge,
    })
    scaleGhostSub = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -16, 0, 16),
        Position = UDim2.new(0, 8, 0, 26),
        BackgroundTransparency = 1,
        Text = "Release slider to apply",
        TextColor3 = Themes.GetColor("TextMuted"),
        Font = Themes.Font,
        TextSize = 10,
        ZIndex = 243,
        Parent = scaleGhostBadge,
    })
    return scaleGhost
end

function Library:ShowDPIScalePreview(targetScale)
    local tgt = math.clamp(tonumber(targetScale) or 1, 0.7, 1.5)
    local curScale = math.max(self._dpiScale or 1, 0.1)
    local win = nil
    for _, w in ipairs(self._windows) do
        if w and w.Frame and w.Frame.Parent and w.Frame.Visible then
            win = w
            break
        end
    end
    if not win then return end

    local ghost = ensureScaleGhost()
    local main = win.Frame
    local ratio = tgt / curScale

    -- Exact screen-space projection of the window's final position & size under the new UIScale
    local baseW = main.Size.X.Offset
    local baseH = main.Size.Y.Offset
    local baseX = main.Position.X.Offset
    local baseY = main.Position.Y.Offset

    -- Keep ghost aligned to where the window will actually sit after scaling
    local vp = Utility.GetViewportSize()
    local finalW = baseW * tgt
    local finalH = baseH * tgt
    local finalX = math.clamp(baseX * tgt, 6, math.max(6, vp.X - finalW - 6))
    local finalY = math.clamp(baseY * tgt, 6, math.max(6, vp.Y - finalH - 6))

    local acc = Themes.GetColor("Accent")
    ghost.BackgroundColor3 = acc
    if scaleGhostStroke then scaleGhostStroke.Color = acc end
    if scaleGhostHeader then
        scaleGhostHeader.BackgroundColor3 = acc
        scaleGhostHeader.Position = UDim2.new(0, 0, 0, math.floor(50 * ratio))
    end
    if scaleGhostSide then
        scaleGhostSide.BackgroundColor3 = acc
        scaleGhostSide.Position = UDim2.new(0, math.floor(178 * ratio), 0, math.floor(50 * ratio))
        scaleGhostSide.Size = UDim2.new(0, 1, 1, -math.floor(50 * ratio))
    end
    if scaleGhostBadge then scaleGhostBadge.BackgroundColor3 = Themes.GetColor("Surface") end
    if scaleGhostTitle then
        scaleGhostTitle.TextColor3 = Themes.GetColor("Text")
        scaleGhostTitle.Text = string.format("UI Scale: %d%%  (%d × %d)", math.floor(tgt * 100 + 0.5), math.floor(finalW + 0.5), math.floor(finalH + 0.5))
    end
    if scaleGhostSub then
        scaleGhostSub.TextColor3 = Themes.GetColor("TextMuted")
        scaleGhostSub.Text = (Locale.Current == "TR") and "Uygulamak icin kaydiriciyi birak" or "Release slider to apply"
    end

    ghost.Position = UDim2.fromOffset(math.floor(finalX / curScale + 0.5), math.floor(finalY / curScale + 0.5))
    ghost.Size = UDim2.fromOffset(math.floor(finalW / curScale + 0.5), math.floor(finalH / curScale + 0.5))
    ghost.Visible = true
end

function Library:HideDPIScalePreview()
    if scaleGhost and scaleGhost.Parent then
        scaleGhost.Visible = false
    end
end

function Library:SetDPIScale(scale)
    local s = math.clamp(tonumber(scale) or 1, 0.7, 1.5)
    self._dpiScale = s
    dpiScaler.Scale = s
    self:HideDPIScalePreview()

    -- Keep windows safely clamped within the viewport at the new scale
    local vp = Utility.GetViewportSize()
    for _, w in ipairs(self._windows) do
        if w and w.Frame and w.Frame.Parent then
            local m = w.Frame
            local finalW = m.Size.X.Offset * s
            local finalH = m.Size.Y.Offset * s
            local curX = m.Position.X.Offset * s
            local curY = m.Position.Y.Offset * s
            local clampedX = math.clamp(curX, 6, math.max(6, vp.X - finalW - 6))
            local clampedY = math.clamp(curY, 6, math.max(6, vp.Y - finalH - 6))
            m.Position = UDim2.fromOffset(math.floor(clampedX / s + 0.5), math.floor(clampedY / s + 0.5))
        end
    end
end

function Library:SetSoundEnabled(enabled)
    local on = (enabled == true)
    Utility.SoundEnabled = on
    UIState.Set("SoundEnabled", on)
end

function Library:SetSoundProfile(profile)
    if Utility.SetSoundProfile(profile) then
        UIState.Set("SoundProfile", Utility.SoundProfile)
        Utility.PlaySound("Click", nil, Utility.SoundEnabled)
    end
end

function Library:SetSoundVolume(vol)
    Utility.SetSoundVolume(vol)
    UIState.Set("SoundVolume", Utility.SoundVolume)
end

-- ============================================================================
-- IN-GAME ROBLOX NAME MASKING FOR STREAMER / PRIVACY MODE
-- ============================================================================
local streamerOrigName = nil
local streamerOrigDisplay = nil
local streamerMaskedTexts = {}
local streamerMaskedHumanoids = {}
local streamerConns = {}
local streamerRewriting = false

local function escapeLuaPattern(s)
    return (tostring(s or ""):gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

local function clearStreamerConns()
    for _, c in ipairs(streamerConns) do
        pcall(function() if c and c.Connected then c:Disconnect() end end)
    end
    table.clear(streamerConns)
end

local function applyRobloxStreamerMask(enable)
    local lp = Services.Players.LocalPlayer
    if not lp then return end

    if not streamerOrigName then streamerOrigName = lp.Name end
    if not streamerOrigDisplay then streamerOrigDisplay = lp.DisplayName end

    if not enable then
        clearStreamerConns()
        streamerRewriting = true
        pcall(function() lp.DisplayName = streamerOrigDisplay end)
        pcall(function() lp.Name = streamerOrigName end)
        for hum, origDisp in pairs(streamerMaskedHumanoids) do
            pcall(function()
                if hum and hum.Parent then hum.DisplayName = origDisp end
            end)
        end
        table.clear(streamerMaskedHumanoids)
        for obj, origTxt in pairs(streamerMaskedTexts) do
            pcall(function()
                if obj and obj.Parent then obj.Text = origTxt end
            end)
        end
        table.clear(streamerMaskedTexts)
        streamerRewriting = false
        return
    end

    clearStreamerConns()
    local alias = tostring(Library.StreamerAlias or generateStreamerAlias())
    local patName = escapeLuaPattern(streamerOrigName)
    local patDisp = escapeLuaPattern(streamerOrigDisplay)

    local function scrubText(str)
        if type(str) ~= "string" or str == "" then return str, false end
        local out = str
        local changed = false
        if patDisp ~= "" and string.find(out, streamerOrigDisplay, 1, true) then
            out = string.gsub(out, patDisp, alias)
            changed = true
        end
        if patName ~= "" and string.find(out, streamerOrigName, 1, true) then
            out = string.gsub(out, patName, alias)
            changed = true
        end
        return out, changed
    end

    local function maskTextObj(obj)
        if not obj or not obj.Parent then return end
        if screenGui and obj:IsDescendantOf(screenGui) then return end
        if not (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox")) then return end
        local ok, txt = pcall(function() return obj.Text end)
        if not ok or type(txt) ~= "string" then return end
        local newTxt, changed = scrubText(txt)
        if changed then
            if streamerMaskedTexts[obj] == nil then
                streamerMaskedTexts[obj] = txt
                local c = obj:GetPropertyChangedSignal("Text"):Connect(function()
                    if streamerRewriting or not Library.StreamerMode then return end
                    local curOk, curTxt = pcall(function() return obj.Text end)
                    if curOk and type(curTxt) == "string" then
                        local rep, ch = scrubText(curTxt)
                        if ch then
                            streamerRewriting = true
                            pcall(function() obj.Text = rep end)
                            streamerRewriting = false
                        end
                    end
                end)
                table.insert(streamerConns, c)
            end
            streamerRewriting = true
            pcall(function() obj.Text = newTxt end)
            streamerRewriting = false
        end
    end

    local function maskCharacter(char)
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            if streamerMaskedHumanoids[hum] == nil then
                streamerMaskedHumanoids[hum] = hum.DisplayName
            end
            pcall(function() hum.DisplayName = alias end)
        end
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                maskTextObj(d)
            end
        end
    end

    -- Mask client-side LocalPlayer properties & active Character Humanoid
    pcall(function() lp.DisplayName = alias end)
    pcall(function() lp.Name = alias end)
    if lp.Character then maskCharacter(lp.Character) end
    table.insert(streamerConns, lp.CharacterAdded:Connect(function(ch)
        task.defer(function()
            if Library.StreamerMode then maskCharacter(ch) end
        end)
    end))

    -- Scan & watch CoreGui (Leaderboard, Chat, Topbar) + PlayerGui + Workspace BillboardGuis
    local roots = {}
    pcall(function() table.insert(roots, Services.CoreGui) end)
    pcall(function()
        local pg = lp:FindFirstChildOfClass("PlayerGui")
        if pg then table.insert(roots, pg) end
    end)

    for _, root in ipairs(roots) do
        pcall(function()
            for _, d in ipairs(root:GetDescendants()) do
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    maskTextObj(d)
                end
            end
            table.insert(streamerConns, root.DescendantAdded:Connect(function(d)
                if not Library.StreamerMode then return end
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
                    task.defer(function()
                        if Library.StreamerMode then maskTextObj(d) end
                    end)
                end
            end))
        end)
    end

    -- Also mask overhead BillboardGui name labels in Workspace
    pcall(function()
        for _, d in ipairs(Services.Workspace:GetDescendants()) do
            if d:IsA("BillboardGui") then
                for _, sub in ipairs(d:GetDescendants()) do
                    if sub:IsA("TextLabel") or sub:IsA("TextButton") then
                        maskTextObj(sub)
                    end
                end
            end
        end
        table.insert(streamerConns, Services.Workspace.DescendantAdded:Connect(function(d)
            if not Library.StreamerMode then return end
            if d:IsA("TextLabel") and d:FindFirstAncestorOfClass("BillboardGui") then
                task.defer(function()
                    if Library.StreamerMode then maskTextObj(d) end
                end)
            end
        end))
    end)
end

if savedStreamer then
    task.defer(function()
        if not Library.Unloaded and Library.StreamerMode then
            applyRobloxStreamerMask(true)
        end
    end)
end

function Library:SetStreamerMode(enabled)
    local on = (enabled == true)
    if on and not self.StreamerMode then
        self.StreamerAlias = generateStreamerAlias()
    end
    self.StreamerMode = on
    UIState.Set("StreamerMode", on)
    applyRobloxStreamerMask(on)
    self.OnStreamerModeChanged:Fire(on, self.StreamerAlias)
end

function Library:SetDensity(mode)
    local m = (tostring(mode) == "Compact") and "Compact" or "Comfortable"
    self.Density = m
    UIState.Set("Density", m)
    self.OnDensityChanged:Fire(m)
end

function Library:RegisterIcon(name, assetId)
    Icons.Register(name, assetId)
end

function Library:OnUnload(fn)
    if type(fn) == "function" then
        table.insert(self._unloadCallbacks, fn)
    end
end

function Library:Unload()
    if self.Unloaded then return end
    self.Unloaded = true
    pcall(applyRobloxStreamerMask, false)
    if self._popovers then self._popovers:Close() end
    for _, fn in ipairs(self._unloadCallbacks) do
        pcall(fn)
    end
    table.clear(self._unloadCallbacks)
    connMgr:DisconnectAll()
    if screenGui and screenGui.Parent then
        pcall(function() screenGui:Destroy() end)
    end
end

-- Legacy property aliases for maximum drop-in compatibility
setmetatable(Library, {
    __index = function(_, key)
        if key == "BackgroundColor" then return Themes.Current.Background end
        if key == "MainColor" then return Themes.Current.SurfaceElevated end
        if key == "AccentColor" then return Themes.Current.Accent end
        if key == "OutlineColor" then return Themes.Current.Border end
        if key == "FontColor" then return Themes.Current.Text end
        return nil
    end,
    __newindex = function(tbl, key, val)
        if key == "BackgroundColor" or key == "MainColor" or key == "AccentColor" or key == "OutlineColor" or key == "FontColor" then
            Themes.SetColor(key, val)
        else
            rawset(tbl, key, val)
        end
    end,
})

return Library
