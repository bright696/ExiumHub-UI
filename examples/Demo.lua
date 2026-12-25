-- ============================================================================
-- ExiumHub UI Library v5.0.0 | Complete All-Features Interactive Demo
-- Run directly via:
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/examples/Demo.lua"))()
-- ============================================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer

-- Clean up any prior demo instance if re-executed
if type(_G.__ExiumDemoCleanup) == "function" then
    pcall(_G.__ExiumDemoCleanup)
end

-- Load ExiumHub UI Library + Addons (automatically resolves latest commit SHA to bypass GitHub Raw CDN cache!)
local HttpService = game:GetService("HttpService")
local REF = _G.EXIUM_REF
if not REF or REF == "" then
    REF = "main"
    pcall(function()
        local raw = game:HttpGet("https://api.github.com/repos/bright696/ExiumHub-UI/commits/main")
        local data = HttpService:JSONDecode(raw)
        if type(data) == "table" and type(data.sha) == "string" and #data.sha >= 7 then
            REF = data.sha
        end
    end)
end
local REPO = "https://raw.githubusercontent.com/bright696/ExiumHub-UI/" .. tostring(REF) .. "/"
local Library = loadstring(game:HttpGet(REPO .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(REPO .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(REPO .. "addons/SaveManager.lua"))()

local Toggles = Library.Toggles
local Options = Library.Options

-- ============================================================================
-- 1. LOADING SPLASH SCREEN (v4.0)
-- ============================================================================
Library:ShowSplash({
    Title = "ExiumHub",
    Subtitle = "UI Library v5.0 • Full Feature Demo",
    Duration = 1.4,
    Steps = {
        "Initializing ExiumHub v5.0 Core...",
        "Restoring Layout, Density & Privacy Mode...",
        "Preparing XYPad, Timer, Gradient Picker & Quick Dock...",
        "Ready to launch!",
    },
})

--[[ Optional: Require ExiumHub Key System BEFORE opening the main window:
local ok, auth = Library:CreateKeySystem({
    Title = "ExiumHub",
    Subtitle = "Access Key Verification",
    AutoVerify = true,
})
if not ok then return end
]]

-- Snapshot original environment so Unload restores everything cleanly
local origLighting = {
    ClockTime = Lighting.ClockTime,
    Brightness = Lighting.Brightness,
    GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
}
local origFOV = Workspace.CurrentCamera and Workspace.CurrentCamera.FieldOfView or 70

local connections = {}
local unloaded = false
local startTime = os.clock()

local function track(c)
    table.insert(connections, c)
    return c
end

-- Enable HUD Overlays + Custom Floating Mini HUD Widget (v3.0)
Library:SetWatermarkVisibility(true)
Library:SetKeybindListVisibility(true)

local miniWidget = Library:CreateWidget({
    Id = "DemoLiveMonitor",
    Title = "Mini Monitor",
    Icon = "activity",
    Visible = true,
    Position = UDim2.fromOffset(22, 210),
    OnClose = function()
        if Toggles.HudMiniWidget then
            Toggles.HudMiniWidget:SetValue(false)
        end
    end,
})
local wFpsMetric = miniWidget:AddMetric("Framerate", "60 FPS", "Success")
local wPingMetric = miniWidget:AddMetric("Network Ping", "0 ms", "Info")
local wUpMetric = miniWidget:AddMetric("Session", "00:00", "Accent")
local wFpsBar = miniWidget:AddBar("FPS Stability", 1, "Accent")

-- ============================================================================
-- 2. CREATE MAIN WINDOW (14px Rounded, Auto-Layout Persistence, Custom BG)
-- ============================================================================
local Window = Library:CreateWindow({
    Title = "ExiumHub",
    Footer = "v5.0.0 • Complete Feature Demo",
    Icon = "terminal",
    Size = UDim2.fromOffset(770, 530),
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowSearch = true,
    ShowProfile = true,
    NotifySide = "Right",
    AccountPromo = true, -- Auto-shows redesigned ExiumHub Free Rewards popup for guest users
})

-- Sidebar Sections & Tabs (with Live Tab Badges!)
Window:AddTabSection("OVERVIEW")
local DashboardTab = Window:AddTab("Dashboard", "home")

Window:AddTabSection("SHOWCASE")
local ComponentsTab = Window:AddTab("Components", "sliders", { Badge = "NEW", BadgeColor = "Success" })
local PreviewTab = Window:AddTab("3D Preview & World", "eye", { Badge = "3D", BadgeColor = "Accent" })

Window:AddTabSection("SYSTEM")
local SettingsTab = Window:AddTab("Settings", "settings")

-- ============================================================================
-- TAB 1: DASHBOARD (Marquee, Account Countdown, Square Discord Card, Language, Themes, Popups)
-- ============================================================================
local GamesBox = DashboardTab:AddFullGroupbox("ExiumHub Active Games Showcase", "gamepad-2")
GamesBox:AddGameShowcase({
    Title = "Supported Games (15 Active)",
    Speed = 44,
    FetchStatuses = true,
})
local liveBadge = GamesBox:AddBadge({
    Text = "ExiumHub UI v4.1 • Right-click any control for Context Menu (Pin / Reset / Copy) • Try the Guided Tour!",
    Type = "Success",
})

local AccountBox = DashboardTab:AddLeftGroupbox("Account & Live Telemetry", "user")
AccountBox:AddExiumAccountCard({
    FetchOnce = true,
    TotalSeconds = 86400,
    DemoSeconds = 82455, -- Fallback demo countdown if no saved ExiumHub/key.txt
})
local fpsStat = AccountBox:AddStatCard({ Title = "Client FPS", Value = "60 FPS", Badge = "SMOOTH", BadgeColor = "Success" })
local pingStat = AccountBox:AddStatCard({ Title = "Network Ping", Value = "0 ms", Badge = "ONLINE", BadgeColor = "Info" })
local uptimeStat = AccountBox:AddStatCard({ Title = "Session Uptime", Value = "00:00", Badge = "LIVE", BadgeColor = "Accent" })
local fpsBar = AccountBox:AddProgressBar("FPS Stability", { Value = 60, Max = 60 })

local CommunityBox = DashboardTab:AddRightGroupbox("Community", "discord")
CommunityBox:AddDiscordCard({
    Title = "ExiumHub Discord",
    Subtitle = "discord.gg/EPd3t39G4m • Support & Updates",
    Invite = "https://discord.gg/EPd3t39G4m",
    Height = 164,
})

local QuickBox = DashboardTab:AddRightGroupbox("Quick Controls & Popups", "sparkles")
QuickBox:AddSegmented("DemoLang", {
    Text = "Language / Dil (Live)",
    Values = { "EN", "TR" },
    Default = "EN",
    Callback = function(lang)
        Library:SetLanguage(lang)
        Library:Notify({
            Title = (lang == "TR") and "Dil Guncellendi" or "Language Updated",
            Description = (lang == "TR") and "Arayuz dili <b>Turkce</b> yapildi." or "Interface language set to <b>English</b>.",
            Type = "Success",
            Time = 2.5,
        })
    end,
})

QuickBox:AddSegmented("QuickTheme", {
    Text = "Animated Theme Morph",
    Values = { "Exium", "Glass", "Cyberpunk", "Gold" },
    Default = "Exium",
    Callback = function(choice)
        local map = {
            Exium = "Exium",
            Glass = "Exium Liquid Glass",
            Cyberpunk = "Cyberpunk",
            Gold = "Obsidian Gold",
        }
        local name = map[choice] or choice
        Library:SetTheme(name)
        Library:Notify({
            Title = "Theme Morphed",
            Description = "Switched smoothly to <b>" .. name .. "</b>",
            Type = "Info",
            Time = 2.5,
        })
    end,
})

QuickBox:AddDivider("Interactive Panels")

QuickBox:AddButton({
    Text = "Start Guided Tour",
    Primary = true,
    Func = function()
        Library:StartTour()
    end,
}):AddButton("Account Promo Popup", function()
    Window:ShowAccountPromo()
end)

QuickBox:AddButton("Key System Panel", function()
    Library:CreateKeySystem({
        Title = "ExiumHub",
        Subtitle = "Live Backend Key Verification",
        AutoVerify = false,
        WaitForKey = false,
        OnSuccess = function()
            Library:Notify({ Title = "Key Verified", Description = "Authenticated via ExiumHub API!", Type = "Success", Time = 4 })
        end,
    })
end):AddButton("Replay Splash", function()
    task.spawn(function()
        Library:ShowSplash({ Title = "ExiumHub", Subtitle = "v4.0 Loading Preview", Duration = 1.2 })
    end)
end)

QuickBox:AddButton("Modal Input Dialog", function()
    Window:Dialog({
        Title = "Customize Status Banner",
        Content = "Type a custom banner message below to test the centered Modal Dialog:",
        Icon = "sparkles",
        Input = {
            Placeholder = "Enter status text...",
            Default = "ExiumHub v4.0 • Running Smoothly",
        },
        Buttons = {
            { Text = "Cancel", Style = "Secondary" },
            {
                Text = "Update Banner",
                Style = "Primary",
                Callback = function(val)
                    if val and val ~= "" then
                        liveBadge:SetStatus(val, "Accent")
                        Window:SetFooter(val)
                        Library:Notify({ Title = "Updated", Description = "Banner set to: " .. val, Type = "Success", Time = 3 })
                    end
                end,
            },
        },
    })
end):AddButton("Command Palette", function()
    Library:OpenCommandPalette()
end)

-- ============================================================================
-- TAB 2: ALL COMPONENTS (Right-Click any Toggle, Slider, or Button to Pin!)
-- ============================================================================
local BasicBox = ComponentsTab:AddLeftGroupbox("Toggles, Sliders & Inputs", "zap")
BasicBox:AddParagraph({
    Title = "Right-Click Pin to Favorites",
    Content = "Right-click any Toggle, Slider, or Button below to pin it to your automatic <b>Favorites</b> tab at the top of the sidebar.",
})

BasicBox:AddToggle("MasterSwitch", {
    Text = "Master Feature Toggle",
    Default = true,
    Tooltip = "Animated pill switch with chained KeyPicker and DependencyBox",
}):AddKeyPicker("MasterKey", {
    Default = "F",
    Mode = "Toggle",
    SyncToggleState = true,
    Text = "Master Feature",
})

local MasterDep = BasicBox:AddDependencyBox()
MasterDep:AddSlider("MasterPower", {
    Text = "Power Level (Click value to type)",
    Default = 75,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Tooltip = "Click '75%/100%' on the right to type an exact number!",
})
MasterDep:AddSlider("MasterSmooth", {
    Text = "Compact Slider Variant",
    Default = 42,
    Min = 0,
    Max = 100,
    Compact = true,
})
MasterDep:SetupDependencies({ { Toggles.MasterSwitch, true } })

BasicBox:AddCheckbox("CheckboxVariant", {
    Text = "Checkbox Style Variant",
    Default = true,
    Tooltip = "Uses real PNG checkmark icon",
})

BasicBox:AddToggle("RiskyFeature", {
    Text = "Experimental / Risky Toggle",
    Risky = true,
    Badge = "BETA",
    Default = false,
})

BasicBox:AddToggle("LockedCloudSync", {
    Text = "Cloud Auto-Sync",
    Badge = "PRO",
    Locked = true,
    LockReason = "Sign up free on exium-hub.vercel.app to unlock Cloud Auto-Sync!",
    Default = false,
})

BasicBox:AddRangeSlider("RangeDemo", {
    Text = "Dual-Handle Range Slider",
    Min = 0,
    Max = 500,
    Default = { Min = 60, Max = 320 },
    Rounding = 0,
    Suffix = "m",
})

BasicBox:AddInput("TextInputDemo", {
    Text = "Text Input",
    Placeholder = "Type anything and press Enter...",
    Finished = true,
    Callback = function(v)
        if v ~= "" then
            Library:Notify({ Title = "Input Received", Description = v, Type = "Info", Time = 2.5 })
        end
    end,
})

BasicBox:AddInput("NumericInputDemo", {
    Text = "Numeric Only Input",
    Default = "100",
    Numeric = true,
    Placeholder = "Numbers only...",
})

BasicBox:AddDivider("Sortable Priority List (v3.0)")

BasicBox:AddSortableList("DemoPriority", {
    Text = "Action Priority Order",
    Values = { "Closest Objective", "Low Health Alert", "High Value Loot", "Team Support", "Auto Collect" },
    Tooltip = "Use the up/down arrows to reorder priority ranks; saved automatically in SaveManager configs!",
    Callback = function(order)
        if type(order) == "table" and order[1] then
            Library:Notify({
                Title = "Priority Updated",
                Description = "Top priority is now: <b>#1 " .. tostring(order[1]) .. "</b>",
                Type = "Info",
                Time = 2.5,
            })
        end
    end,
})

local SelectBox = ComponentsTab:AddRightGroupbox("Dropdowns, Cards & Pickers", "layers")

SelectBox:AddCardSelector("DemoVisualMode", {
    Text = "Visual Card Selector (v4.0)",
    Columns = 2,
    CardHeight = 62,
    Default = "Balanced",
    Values = {
        { Value = "Balanced",    Title = "Balanced",    Desc = "Smooth animations & standard glow", Icon = "sparkles", Color = "Accent",  Badge = "DEF" },
        { Value = "Performance", Title = "Performance", Desc = "Zero blur, instant UI response",    Icon = "zap",      Color = "Success", Badge = "FPS" },
        { Value = "Cinematic",   Title = "Cinematic",   Desc = "Aurora orbs & liquid glass look",   Icon = "flame",    Color = "Warning" },
        { Value = "Minimal",     Title = "Minimal",     Desc = "Clean dark obsidian workspace",     Icon = "shield",   Color = "Info" },
    },
    Callback = function(mode)
        Library:Notify({
            Title = "Mode Selected",
            Description = "Switched visual card profile to <b>" .. tostring(mode) .. "</b>",
            Type = "Success",
            Time = 2.5,
        })
    end,
})

SelectBox:AddDropdown("SingleDrop", {
    Text = "Searchable Single Dropdown",
    Values = { "Balanced", "Performance", "Cinematic", "Ultra", "Minimal", "Custom", "Studio", "Debug" },
    Default = "Balanced",
    Searchable = true,
})

SelectBox:AddDropdown("MultiDrop", {
    Text = "Multi-Select Dropdown",
    Values = { "Drop Shadow", "Ambient Glow", "Theme Morph", "3D Preview", "Favorites", "Localization", "Splash" },
    Default = { "Drop Shadow", "Ambient Glow", "Theme Morph" },
    Multi = true,
    Searchable = true,
})

SelectBox:AddDropdown("PlayerDrop", {
    Text = "Live Player Dropdown",
    SpecialType = "Player",
    AllowNull = true,
})

SelectBox:AddDivider("Color & Key Pickers")

SelectBox:AddLabel("Accent Color (with Alpha)"):AddColorPicker("DemoColorAlpha", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "2D HSV + Alpha Picker",
    Transparency = 0,
})

SelectBox:AddLabel("Hold Keybind (Right-click pill for mode)"):AddKeyPicker("DemoHoldKey", {
    Default = "MB2",
    Mode = "Hold",
    Text = "Hold Action",
})

SelectBox:AddDivider("Buttons & Code Snippet")

SelectBox:AddButton("Primary Action", function()
    Library:Notify({ Title = "Action", Description = "Primary button clicked!", Type = "Success", Time = 2.5 })
end):AddButton({
    Text = "Reset (2x Click)",
    Risky = true,
    DoubleClick = true,
    Func = function()
        Library:Notify({ Title = "Confirmed", Description = "Double-click risky action executed!", Type = "Warning", Time = 3 })
    end,
})

SelectBox:AddCodeBlock({
    Code = 'local Library = loadstring(game:HttpGet("' .. REPO .. 'Library.lua"))()',
})

SelectBox:AddPlayerCard(LocalPlayer)

-- New v5.0 Interactive Controls Showcase
local AdvancedBox = ComponentsTab:AddLeftGroupbox("XY Pad, Timer & Accordion", "sparkles")

AdvancedBox:AddXYPad("DemoXYPad", {
    Text = "2D Offset / Camera XY Pad",
    MinX = -100,
    MaxX = 100,
    MinY = -100,
    MaxY = 100,
    Default = { X = 15, Y = -20 },
    Rounding = 0,
    Height = 128,
})

AdvancedBox:AddTimer("DemoCountdown", {
    Text = "Event Countdown Timer",
    Mode = "Countdown",
    Duration = 45,
    AutoStart = false,
    OnFinish = function()
        Library:Notify({ Title = "Timer Finished!", Description = "Your countdown timer reached 00:00.0!", Type = "Success", Time = 4 })
    end,
})

AdvancedBox:AddDivider("FAQ & Shortcuts Accordion")

AdvancedBox:AddAccordion({
    Exclusive = true,
    Items = {
        { Title = "How do I use Quick Config Switcher?", Icon = "layers", DefaultOpen = true, Content = "Click the <b>Layers</b> icon next to the Search bar at the top right to instantly switch or quick-save SaveManager profiles without opening Settings." },
        { Title = "How does Streamer / Privacy Mode work?", Icon = "eye-off", Content = "Enable <b>Streamer / Privacy Mode</b> in Settings to replace your username with a random <b>ExiumHub_...</b> alias across both the UI and Roblox (Character, Leaderboard, Chat & HUDs)." },
        { Title = "How do I add controls to Quick Dock?", Icon = "pin", Content = "Right-click any Toggle, Slider, or Button and select <b>Add to Quick Dock</b>. Favorites and Quick Dock work independently!" },
    },
})

local GradBox = ComponentsTab:AddRightGroupbox("Gradient Picker & Badges", "palette")
GradBox:AddGradientPicker("DemoGradient", {
    Text = "Custom Accent Gradient",
    Default = {
        ColorA = Color3.fromRGB(99, 102, 241),
        ColorB = Color3.fromRGB(56, 189, 248),
        Angle = 45,
    },
})
GradBox:AddButton({
    Text = "Unlock Pro Action",
    Badge = "NEW",
    Locked = true,
    LockReason = "Create a free ExiumHub account to claim this bonus perk!",
})

-- ============================================================================
-- TAB 3: 3D CHARACTER PREVIEW (STICKY RIGHT PANEL!) & VISUAL / WORLD SETTINGS
-- ============================================================================
-- Sticky Right Panel: stays ALWAYS visible beside your settings no matter how far down you scroll!
local StickyPreviewBox = PreviewTab:AddStickyRightPanel("Live 3D Preview", "user", 272)
local charPreview = StickyPreviewBox:AddCharacterPreview({
    Height = 315,
    AutoRotate = true,
    BoxStyle = "Corner Box",
    BoxFill = true,
    BoxFillAlpha = 0.88,
    ShowName = true,
    ShowHealth = true,
    ShowHealthText = true,
    ShowArmor = true,
    ShowDistance = true,
    ShowTool = true,
    ShowHeadDot = false,
    ShowSkeleton = false,
    ShowTracer = false,
    ShowGlow = true,
    GlowStyle = "Glow Shell",
    GlowTransparency = 0.55,
})
StickyPreviewBox:AddToggle("PrevAutoSpin", {
    Text = "Auto-Rotate 3D Model",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ AutoRotate = v }) end,
})
StickyPreviewBox:AddButton("Refresh Character Clone", function()
    charPreview:RefreshCharacter()
    Library:Notify({ Title = "3D Preview", Description = "Reloaded character model.", Type = "Info", Time = 2 })
end)

-- Scrollable Settings on the Left (scroll all the way down while 3D Preview stays locked on the right!)
local PreviewBox = PreviewTab:AddLeftGroupbox("Visual Overlay & Glow Settings", "eye")

PreviewBox:AddSegmented("PrevBoxStyle", {
    Text = "Box Style",
    Values = { "Off", "2D Box", "Corner Box" },
    Default = "Corner Box",
    Callback = function(v) charPreview:SetPreviewOptions({ BoxStyle = v }) end,
})

PreviewBox:AddToggle("PrevBoxFill", {
    Text = "Box Fill Shading",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ BoxFill = v }) end,
}):AddColorPicker("PrevColor", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "Box & Accent Color",
    Callback = function(c) charPreview:SetPreviewOptions({ Color = c }) end,
})

PreviewBox:AddSlider("PrevBoxFillAlpha", {
    Text = "Box Fill Transparency",
    Default = 88,
    Min = 30,
    Max = 96,
    Rounding = 0,
    Suffix = "%",
    Callback = function(v) charPreview:SetPreviewOptions({ BoxFillAlpha = v / 100 }) end,
})

PreviewBox:AddDivider("Player Glow & Chams")

PreviewBox:AddToggle("PrevGlow", {
    Text = "Player Glow / Chams",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Glow = v }) end,
}):AddColorPicker("PrevGlowColor", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "Glow / Chams Color",
    Callback = function(c) charPreview:SetPreviewOptions({ GlowColor = c }) end,
})

PreviewBox:AddDropdown("PrevGlowStyle", {
    Text = "Glow / Chams Material",
    Values = { "Glow Shell", "Solid Chams", "ForceField" },
    Default = "Glow Shell",
    Callback = function(v) charPreview:SetPreviewOptions({ GlowStyle = v }) end,
})

PreviewBox:AddSlider("PrevGlowAlpha", {
    Text = "Glow Transparency",
    Default = 55,
    Min = 15,
    Max = 90,
    Rounding = 0,
    Suffix = "%",
    Callback = function(v) charPreview:SetPreviewOptions({ GlowTransparency = v / 100 }) end,
})

PreviewBox:AddDivider("Skeleton, Head Dot & Tracers")

PreviewBox:AddToggle("PrevSkeleton", {
    Text = "3D Projected Skeleton",
    Default = false,
    Callback = function(v) charPreview:SetPreviewOptions({ Skeleton = v }) end,
}):AddColorPicker("PrevSkelColor", {
    Default = Color3.fromRGB(241, 245, 249),
    Title = "Skeleton Color",
    Callback = function(c) charPreview:SetPreviewOptions({ SkeletonColor = c }) end,
})

PreviewBox:AddToggle("PrevHeadDot", {
    Text = "Head Circle / Dot",
    Default = false,
    Callback = function(v) charPreview:SetPreviewOptions({ HeadDot = v }) end,
})

PreviewBox:AddToggle("PrevTracer", {
    Text = "Tracer Line",
    Default = false,
    Callback = function(v) charPreview:SetPreviewOptions({ Tracer = v }) end,
}):AddColorPicker("PrevTracerColor", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "Tracer Color",
    Callback = function(c) charPreview:SetPreviewOptions({ TracerColor = c }) end,
})

PreviewBox:AddSegmented("PrevTracerOrigin", {
    Text = "Tracer Origin",
    Values = { "Bottom", "Center", "Top" },
    Default = "Bottom",
    Callback = function(v) charPreview:SetPreviewOptions({ TracerOrigin = v }) end,
})

PreviewBox:AddDivider("Tags, Health & Armor Bars")

PreviewBox:AddToggle("PrevName", {
    Text = "Name Tag",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Name = v }) end,
}):AddColorPicker("PrevNameColor", {
    Default = Color3.fromRGB(241, 245, 249),
    Title = "Name Tag Color",
    Callback = function(c) charPreview:SetPreviewOptions({ NameColor = c }) end,
})

PreviewBox:AddToggle("PrevDist", {
    Text = "Distance Tag",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Distance = v }) end,
})

PreviewBox:AddToggle("PrevTool", {
    Text = "Equipped Tool Tag",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Tool = v }) end,
})

PreviewBox:AddToggle("PrevHealth", {
    Text = "Health Bar",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Health = v }) end,
})

PreviewBox:AddToggle("PrevHealthNum", {
    Text = "Health Numeric Value",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ HealthText = v }) end,
})

PreviewBox:AddSlider("PrevHealthPct", {
    Text = "Preview Health %",
    Default = 86,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Callback = function(v) charPreview:SetPreviewOptions({ HealthPercent = v / 100 }) end,
})

PreviewBox:AddToggle("PrevArmor", {
    Text = "Shield / Armor Bar",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Armor = v }) end,
})

PreviewBox:AddSlider("PrevArmorPct", {
    Text = "Preview Armor %",
    Default = 65,
    Min = 0,
    Max = 100,
    Rounding = 0,
    Suffix = "%",
    Callback = function(v) charPreview:SetPreviewOptions({ ArmorPercent = v / 100 }) end,
})

local WorldBox = PreviewTab:AddRightGroupbox("Live Lighting & Camera", "sun")
WorldBox:AddSegmented("TimePreset", {
    Text = "Atmosphere Preset",
    Values = { "Original", "Day", "Sunset", "Night" },
    Default = "Original",
    Callback = function(p)
        if p == "Original" then
            Lighting.ClockTime = origLighting.ClockTime
            Lighting.Brightness = origLighting.Brightness
            Lighting.Ambient = origLighting.Ambient
            Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
            Options.ClockSlider:SetValue(origLighting.ClockTime, true)
            Options.BrightSlider:SetValue(origLighting.Brightness, true)
        elseif p == "Day" then
            Options.ClockSlider:SetValue(13)
            Options.BrightSlider:SetValue(2.4)
        elseif p == "Sunset" then
            Options.ClockSlider:SetValue(17.7)
            Options.BrightSlider:SetValue(1.8)
        elseif p == "Night" then
            Options.ClockSlider:SetValue(0.5)
            Options.BrightSlider:SetValue(0.6)
        end
    end,
})

WorldBox:AddSlider("ClockSlider", {
    Text = "Clock Time",
    Default = math.floor(origLighting.ClockTime * 10) / 10,
    Min = 0,
    Max = 24,
    Rounding = 1,
    Suffix = "h",
    Callback = function(v) Lighting.ClockTime = v end,
})

WorldBox:AddSlider("BrightSlider", {
    Text = "Brightness",
    Default = math.clamp(origLighting.Brightness, 0, 5),
    Min = 0,
    Max = 5,
    Rounding = 2,
    Callback = function(v) Lighting.Brightness = v end,
})

WorldBox:AddSlider("CameraFovSlider", {
    Text = "Camera Field of View",
    Default = math.floor(origFOV + 0.5),
    Min = 45,
    Max = 120,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v)
        if Workspace.CurrentCamera then
            Workspace.CurrentCamera.FieldOfView = v
        end
    end,
})

WorldBox:AddToggle("ShadowsToggle", {
    Text = "Global Shadows",
    Default = origLighting.GlobalShadows,
    Callback = function(v) Lighting.GlobalShadows = v end,
})

WorldBox:AddLabel("Ambient Color"):AddColorPicker("AmbientPicker", {
    Default = origLighting.Ambient,
    Title = "Lighting Ambient",
    Callback = function(c) Lighting.Ambient = c end,
})

-- Nested Sub-Tabbox Demo (HUD Overlays + Notification Tester)
local SubTabbox = PreviewTab:AddRightTabbox("HUD & Toasts")
local HudTab = SubTabbox:AddTab("HUD Overlays")
HudTab:AddToggle("HudWatermark", {
    Text = "Watermark HUD",
    Default = true,
    Callback = function(v) Library:SetWatermarkVisibility(v) end,
})
HudTab:AddToggle("HudKeybinds", {
    Text = "Active Keybinds HUD",
    Default = true,
    Callback = function(v) Library:SetKeybindListVisibility(v) end,
})
HudTab:AddToggle("HudMobilePill", {
    Text = "Floating Toggle Pill",
    Default = false,
    Callback = function(v) Library:SetMobileButtonVisibility(v) end,
})
HudTab:AddToggle("HudMiniWidget", {
    Text = "Mini HUD Widget (Draggable)",
    Default = true,
    Callback = function(v) miniWidget:SetVisible(v) end,
})
HudTab:AddToggle("HudQuickDock", {
    Text = "Mini Quick Dock (Bottom Bar)",
    Default = true,
    Callback = function(v) Library:SetQuickDockVisibility(v) end,
})
HudTab:AddToggle("CompactRailToggle", {
    Text = "Compact Sidebar Rail",
    Default = false,
    Callback = function(v) Window:SetSidebarCollapsed(v) end,
})

local ToastTab = SubTabbox:AddTab("Notifications")
ToastTab:AddButton("Info", function()
    Library:Notify({ Title = "Information", Description = "Clean ExiumHub info toast.", Type = "Info", Time = 3.5 })
end):AddButton("Success", function()
    Library:Notify({ Title = "Success", Description = "Everything worked smoothly!", Type = "Success", Time = 3.5 })
end)
ToastTab:AddButton("Warning", function()
    Library:Notify({ Title = "Warning", Description = "Review this setting carefully.", Type = "Warning", Time = 3.5 })
end):AddButton("Error", function()
    Library:Notify({ Title = "Error", Description = "Sample error notification.", Type = "Error", Time = 3.5 })
end)

-- ============================================================================
-- TAB 4: SETTINGS (21 Themes, Liquid Glass, DPI Scale, SaveManager, RCtrl)
-- ============================================================================
local function cleanupAll()
    if unloaded then return end
    unloaded = true
    for _, c in ipairs(connections) do
        if c and c.Connected then
            pcall(function() c:Disconnect() end)
        end
    end
    pcall(function()
        if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = origFOV end
        Lighting.ClockTime = origLighting.ClockTime
        Lighting.Brightness = origLighting.Brightness
        Lighting.GlobalShadows = origLighting.GlobalShadows
        Lighting.Ambient = origLighting.Ambient
        Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
    end)
    pcall(function() Library:Unload() end)
end
_G.__ExiumDemoCleanup = cleanupAll

local MenuBox = SettingsTab:AddRightGroupbox("Menu Controls", "power")
MenuBox:AddLabel("Menu Toggle Key"):AddKeyPicker("MenuKeybind", {
    Default = "RightControl",
    NoUI = true,
    Text = "Menu Keybind",
})
Library.ToggleKeybind = Options.MenuKeybind

MenuBox:AddDropdown("NotifySideSelect", {
    Text = "Notification Side",
    Values = { "Right", "Left" },
    Default = "Right",
    Callback = function(side)
        if Library._notifications then
            Library._notifications:SetSide(side)
            Library:Notify({ Title = "Notifications", Description = "Stacked on " .. side .. " side.", Type = "Info", Time = 2.5 })
        end
    end,
})

MenuBox:AddButton({
    Text = "Unload & Restore All",
    Risky = true,
    DoubleClick = true,
    Func = cleanupAll,
})

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("ExiumHub")
SaveManager:SetFolder("ExiumHub/Demo")

ThemeManager:ApplyToTab(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)
pcall(function() SaveManager:LoadAutoloadConfig() end)

-- ============================================================================
-- LIVE TELEMETRY LOOP (FPS / Ping / Uptime)
-- ============================================================================
local frames = 0
local lastTick = os.clock()

track(RunService.RenderStepped:Connect(function()
    if unloaded then return end
    frames += 1
    local now = os.clock()
    if now - lastTick >= 0.5 then
        local dt = now - lastTick
        local fps = math.floor(frames / dt + 0.5)
        frames = 0
        lastTick = now

        local ping = 0
        pcall(function()
            ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)

        local elapsed = math.floor(now - startTime)
        local mins = math.floor(elapsed / 60)
        local secs = elapsed % 60

        local upStr = string.format("%02d:%02d", mins, secs)
        fpsStat:SetValue(tostring(fps) .. " FPS", fps >= 50 and "SMOOTH" or "LOW", fps >= 50 and "Success" or "Warning")
        pingStat:SetValue(tostring(ping) .. " ms", ping <= 100 and "GOOD" or "HIGH", ping <= 100 and "Info" or "Warning")
        uptimeStat:SetValue(upStr)
        fpsBar:SetValue(math.min(fps, 60), 60, tostring(fps) .. " FPS")

        -- Sync Floating Mini HUD Widget
        wFpsMetric:SetValue(tostring(fps) .. " FPS", fps >= 50 and "Success" or "Warning")
        wPingMetric:SetValue(tostring(ping) .. " ms", ping <= 100 and "Info" or "Warning")
        wUpMetric:SetValue(upStr, "Accent")
        wFpsBar:SetValue(math.min(fps, 60) / 60, tostring(fps) .. " FPS")
    end
end))

Library:SetQuickDockVisibility(true)
Library:AddDockItem({
    Id = "DockMasterSwitch",
    Title = "Master Feature",
    Kind = "Toggle",
    Source = Toggles.MasterSwitch,
})
Library:AddDockItem({
    Id = "DockCmdPalette",
    Title = "Search",
    Icon = "command",
    Kind = "Button",
    Callback = function()
        Library:OpenCommandPalette()
    end,
})

Library:Notify({
    Title = "ExiumHub UI v5.0 Demo",
    Description = "Loaded! Try <b>XY Pad, Timer, Accordion, Gradient Picker & Locked Badges</b> in Components, <b>Quick Config Switcher</b> in top bar, and <b>Streamer Mode + Compact Density</b> in Settings!",
    Type = "Success",
    Time = 5,
})
