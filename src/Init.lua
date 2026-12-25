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
local Containers = __exium_require("Components/Containers")

local UserInputService = Services.UserInputService

local Library = {
    Version = "3.0.0",
    Name = "ExiumHub",
    Toggles = {},
    Options = {},
    Unloaded = false,
    ToggleKeybind = nil,
    ShowCustomCursor = false,
    Themes = Themes,
    Icons = Icons,
    Locale = Locale,
    UIState = UIState,
    Widgets = Widgets,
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

function Library:SetDPIScale(scale)
    local s = math.clamp(tonumber(scale) or 1, 0.7, 1.5)
    self._dpiScale = s
    dpiScaler.Scale = s
end

function Library:SetSoundEnabled(enabled)
    Utility.SoundEnabled = (enabled == true)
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
