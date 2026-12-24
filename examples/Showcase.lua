-- ExiumHub UI Library | Complete Feature Showcase
-- Replace REPO with your own GitHub raw URL after pushing ExiumHub-UI to GitHub!

local REPO = "https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/"

local Library = loadstring(game:HttpGet(REPO .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(REPO .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(REPO .. "addons/SaveManager.lua"))()

local Toggles = Library.Toggles
local Options = Library.Options

-- Enable optional HUD overlays
Library:SetWatermarkVisibility(true)
Library:SetKeybindListVisibility(true)

local Window = Library:CreateWindow({
    Title = "ExiumHub",
    Footer = "UI Library v1.0 • Online",
    Icon = "terminal",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowSearch = true,
    ShowProfile = true,
    NotifySide = "Right",
    -- GlassMode = true,   -- Uncomment for Liquid Glass Optics by default
    -- AcrylicBlur = true, -- Uncomment for Lighting blur backdrop when open
})

-- Sidebar Sections & Tabs
Window:AddTabSection("OVERVIEW")
local DashboardTab = Window:AddTab("Dashboard", "home")

Window:AddTabSection("CONTROLS")
local ControlsTab = Window:AddTab("Components", "sliders")
local AdvancedTab = Window:AddTab("Advanced", "sparkles")

Window:AddTabSection("SYSTEM")
local SettingsTab = Window:AddTab("Settings", "settings")

-- ============================================================================
-- DASHBOARD TAB
-- ============================================================================
local WelcomeBox = DashboardTab:AddFullGroupbox("Welcome to ExiumHub UI", "sparkles")
WelcomeBox:AddParagraph({
    Title = "ExiumHub Liquid Obsidian Framework",
    Content = "Press <b>Ctrl + K</b> anytime to open the Command Palette, drag the titlebar to move, drag the bottom-right corner to resize, or click any slider number to type an exact value.",
})
WelcomeBox:AddBadge({ Text = "All Systems Operational • v1.0.0", Type = "Success" })

local ProfileBox = DashboardTab:AddLeftGroupbox("Session & Profile", "user")
ProfileBox:AddPlayerCard()
local fpsCard = ProfileBox:AddStatCard({ Title = "Active Theme", Value = "Exium", Badge = "LIVE", BadgeColor = "Accent" })
local prog = ProfileBox:AddProgressBar("Session Progress", { Value = 65, Max = 100 })
ProfileBox:AddButton("Simulate Progress", function()
    prog:SetValue(math.random(15, 100), 100)
end)

local SnippetBox = DashboardTab:AddRightGroupbox("Quick Loadstring", "code")
SnippetBox:AddCodeBlock({
    Code = 'local Library = loadstring(game:HttpGet("' .. REPO .. 'Library.lua"))()',
})
SnippetBox:AddButton({
    Text = "Open Confirm Dialog",
    Primary = true,
    Func = function()
        Window:Dialog({
            Title = "ExiumHub Confirmation",
            Content = "Would you like to switch to <b>Exium Liquid Glass</b> theme?",
            Icon = "sparkles",
            Buttons = {
                { Text = "Cancel", Style = "Secondary" },
                {
                    Text = "Enable Glass",
                    Style = "Primary",
                    Callback = function()
                        Library:SetTheme("Exium Liquid Glass")
                        fpsCard:SetValue("Liquid Glass", "GLASS", "Info")
                        Library:Notify({ Title = "Theme Applied", Description = "Liquid Glass optics enabled!", Type = "Success", Time = 3 })
                    end,
                },
            },
        })
    end,
})

-- ============================================================================
-- COMPONENTS TAB
-- ============================================================================
local BasicBox = ControlsTab:AddLeftGroupbox("Toggles, Sliders & Inputs", "zap")
BasicBox:AddToggle("MainFeature", {
    Text = "Enable Feature",
    Default = false,
    Tooltip = "Toggle with animated pill switch and chained keybind",
    Callback = function(v)
        Library:Notify({ Title = "Feature", Description = v and "Enabled" or "Disabled", Type = v and "Success" or "Info", Time = 2.5 })
    end,
}):AddKeyPicker("MainFeatureKey", {
    Default = "F",
    Mode = "Toggle",
    SyncToggleState = true,
    Text = "Feature Keybind",
})

BasicBox:AddCheckbox("CompactCheck", {
    Text = "Checkbox Style Toggle",
    Default = true,
})

BasicBox:AddToggle("RiskyMode", {
    Text = "Experimental Option",
    Risky = true,
    Default = false,
})

-- Dynamic DependencyBox (only appears when MainFeature is ON!)
local DepBox = BasicBox:AddDependencyBox()
DepBox:AddSlider("FeaturePower", {
    Text = "Feature Intensity",
    Default = 50,
    Min = 1,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Tooltip = "Click the number on the right to type an exact value!",
})
DepBox:SetupDependencies({
    { Toggles.MainFeature, true },
})

BasicBox:AddSlider("SmoothValue", {
    Text = "Animation Speed",
    Default = 0.25,
    Min = 0.05,
    Max = 1.0,
    Rounding = 2,
    Suffix = "s",
})

BasicBox:AddRangeSlider("RangeFilter", {
    Text = "Distance Range",
    Min = 0,
    Max = 500,
    Default = { Min = 50, Max = 250 },
    Rounding = 0,
    Suffix = "m",
})

BasicBox:AddInput("CustomNote", {
    Text = "Custom Label",
    Placeholder = "Enter custom text...",
    Finished = true,
    Callback = function(val)
        Library:Notify({ Title = "Input Saved", Description = val, Type = "Info", Time = 2.5 })
    end,
})

local SelectBox = ControlsTab:AddRightGroupbox("Dropdowns, Pickers & Actions", "layers")
SelectBox:AddDropdown("ModeSelect", {
    Text = "Preset Mode",
    Values = { "Balanced", "Performance", "Cinematic", "Ultra", "Minimal", "Custom", "Debug" },
    Default = "Balanced",
    Searchable = true,
})

SelectBox:AddDropdown("MultiTags", {
    Text = "Active Layers (Multi)",
    Values = { "Grid", "Shadows", "Glow", "Tooltips", "Sounds" },
    Default = { "Glow", "Tooltips" },
    Multi = true,
})

SelectBox:AddDropdown("PlayerSelect", {
    Text = "Select Player (Live)",
    SpecialType = "Player",
    AllowNull = true,
})

SelectBox:AddSegmented("QualitySeg", {
    Text = "Render Quality",
    Values = { "Low", "Med", "High" },
    Default = "High",
})

SelectBox:AddDivider("Color & Actions")

SelectBox:AddLabel("Highlight Color"):AddColorPicker("AccentCustom", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "Highlight Color",
    Transparency = 0,
})

SelectBox:AddButton("Primary Action", function()
    Library:Notify({
        Title = "Interactive Toast",
        Description = "Notifications support action buttons & hover-to-pause!",
        Type = "Success",
        Time = 6,
        Buttons = {
            { Text = "Cool!", Style = "Primary", Callback = function() end },
        },
    })
end):AddButton({
    Text = "Reset (2x Click)",
    Risky = true,
    DoubleClick = true,
    Func = function()
        Library:Notify({ Title = "Reset", Description = "Confirmed double-click action!", Type = "Warning", Time = 3 })
    end,
})

-- ============================================================================
-- ADVANCED TAB (Tabboxes)
-- ============================================================================
local LeftTabbox = AdvancedTab:AddLeftTabbox("Sub-Tabs")
local SubA = LeftTabbox:AddTab("General")
SubA:AddToggle("SubOptA", { Text = "Sub-Tab Option A", Default = true })
SubA:AddSlider("SubSliderA", { Text = "Compact Slider", Default = 40, Min = 0, Max = 100, Compact = true })

local SubB = LeftTabbox:AddTab("Display")
SubB:AddToggle("ShowWatermark", {
    Text = "Show Watermark HUD",
    Default = true,
    Callback = function(v) Library:SetWatermarkVisibility(v) end,
})
SubB:AddToggle("ShowKeybinds", {
    Text = "Show Keybinds HUD",
    Default = true,
    Callback = function(v) Library:SetKeybindListVisibility(v) end,
})
SubB:AddToggle("ShowMobilePill", {
    Text = "Show Floating Toggle Pill",
    Default = false,
    Callback = function(v) Library:SetMobileButtonVisibility(v) end,
})

local RightBox = AdvancedTab:AddRightGroupbox("Notification Types", "bell")
RightBox:AddButton("Info Toast", function()
    Library:Notify({ Title = "Information", Description = "Standard ExiumHub info toast.", Type = "Info", Time = 4 })
end):AddButton("Success Toast", function()
    Library:Notify({ Title = "Success", Description = "Operation completed smoothly.", Type = "Success", Time = 4 })
end)
RightBox:AddButton("Warning Toast", function()
    Library:Notify({ Title = "Warning", Description = "Please review this setting.", Type = "Warning", Time = 4 })
end):AddButton("Error Toast", function()
    Library:Notify({ Title = "Error", Description = "Something went wrong.", Type = "Error", Time = 4 })
end)

-- ============================================================================
-- SETTINGS TAB (Menu + ThemeManager + SaveManager)
-- ============================================================================
local MenuBox = SettingsTab:AddRightGroupbox("Menu Controls", "power")
MenuBox:AddLabel("Menu Toggle Key"):AddKeyPicker("MenuKeybind", {
    Default = "RightControl",
    NoUI = true,
    Text = "Menu Keybind",
})
Library.ToggleKeybind = Options.MenuKeybind

MenuBox:AddButton("Open Command Palette (Ctrl+K)", function()
    Library:OpenCommandPalette()
end)
MenuBox:AddButton({
    Text = "Unload ExiumHub UI",
    Risky = true,
    DoubleClick = true,
    Func = function()
        Library:Unload()
    end,
})

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("ExiumHub")
SaveManager:SetFolder("ExiumHub/Showcase")

ThemeManager:ApplyToTab(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)
pcall(function() SaveManager:LoadAutoloadConfig() end)

Library:Notify({
    Title = "ExiumHub UI",
    Description = "Loaded successfully! Press RightShift to toggle or Ctrl+K to search.",
    Type = "Success",
    Time = 5,
})
