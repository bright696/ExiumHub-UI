-- ============================================================================
-- ExiumHub UI Library | Universal Client Utility & Live UI Test Script
-- Tests every ExiumHub UI component, HUD overlay, theme, and addon in real time
-- ============================================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Clean up previous test instance if re-executed
if type(_G.__ExiumUniversalTestCleanup) == "function" then
    pcall(_G.__ExiumUniversalTestCleanup)
end

-- Load ExiumHub UI Library + Addons directly from GitHub (cache-busted)
local REPO = "https://raw.githubusercontent.com/bright696/ExiumHub-UI/main/"
local CACHE_BUST = "?t=" .. tostring(os.time())
local Library = loadstring(game:HttpGet(REPO .. "Library.lua" .. CACHE_BUST))()
local ThemeManager = loadstring(game:HttpGet(REPO .. "addons/ThemeManager.lua" .. CACHE_BUST))()
local SaveManager = loadstring(game:HttpGet(REPO .. "addons/SaveManager.lua" .. CACHE_BUST))()

local Toggles = Library.Toggles
local Options = Library.Options

-- Snapshot original client environment values so Unload restores everything cleanly
local origLighting = {
    ClockTime = Lighting.ClockTime,
    Brightness = Lighting.Brightness,
    GlobalShadows = Lighting.GlobalShadows,
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    FogEnd = Lighting.FogEnd,
}
local origGravity = Workspace.Gravity
local origFOV = Camera and Camera.FieldOfView or 70
local origMaxZoom = LocalPlayer and LocalPlayer.CameraMaxZoomDistance or 128

local connections = {}
local unloaded = false
local startTime = os.clock()

local function track(conn)
    table.insert(connections, conn)
    return conn
end

local function getHumanoid()
    local char = LocalPlayer and LocalPlayer.Character
    return char and char:FindFirstChildOfClass("Humanoid") or nil
end

-- Show ExiumHub v2.0 Loading Splash Screen before revealing main window
Library:ShowSplash({
    Title = "ExiumHub",
    Subtitle = "UI Framework v2.0",
    Duration = 1.35,
    Steps = {
        "Loading ExiumHub Core...",
        "Applying Themes & PNG Icons...",
        "Preparing 3D Preview & HUD...",
        "Welcome to ExiumHub!",
    },
})

-- Enable HUD overlays
Library:SetWatermarkVisibility(true)
Library:SetKeybindListVisibility(true)

-- ============================================================================
-- CREATE WINDOW
-- ============================================================================
local Window = Library:CreateWindow({
    Title = "ExiumHub",
    Footer = "Universal Test Suite • v2.0",
    Icon = "terminal",
    Size = UDim2.fromOffset(760, 520),
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowSearch = true,
    ShowProfile = true,
    NotifySide = "Right",
})

-- Sidebar Sections & Tabs
Window:AddTabSection("OVERVIEW")
local DashboardTab = Window:AddTab("Dashboard", "home")

Window:AddTabSection("UTILITIES")
local CharacterTab = Window:AddTab("Character", "wind")
local WorldTab = Window:AddTab("World & Visuals", "sun")
local PlayersTab = Window:AddTab("Players & Info", "users")

Window:AddTabSection("SYSTEM")
local SettingsTab = Window:AddTab("Settings", "settings")

-- ============================================================================
-- 1. DASHBOARD TAB
-- ============================================================================
local ShowcaseBox = DashboardTab:AddFullGroupbox("ExiumHub Active Games", "gamepad-2")
ShowcaseBox:AddGameShowcase({
    Title = "Supported Games Showcase (15 Active)",
    Speed = 44,
    FetchStatuses = true,
})
local statusBadge = ShowcaseBox:AddBadge({ Text = "Connected • ExiumHub UI v1.1 Active", Type = "Success" })

local TelemetryBox = DashboardTab:AddLeftGroupbox("Account & Telemetry", "user")
TelemetryBox:AddExiumAccountCard({
    FetchOnce = true,
    TotalSeconds = 86400,
    DemoSeconds = 85320, -- Used only if no saved ExiumHub/key.txt is found
})
local fpsStat = TelemetryBox:AddStatCard({ Title = "Client Framerate", Value = "60 FPS", Badge = "SMOOTH", BadgeColor = "Success" })
local pingStat = TelemetryBox:AddStatCard({ Title = "Network Ping", Value = "0 ms", Badge = "ONLINE", BadgeColor = "Info" })
local uptimeStat = TelemetryBox:AddStatCard({ Title = "Session Uptime", Value = "00:00", Badge = "LIVE", BadgeColor = "Accent" })
local fpsBar = TelemetryBox:AddProgressBar("FPS Stability", { Value = 60, Max = 60 })

local CommunityBox = DashboardTab:AddRightGroupbox("Community", "discord")
CommunityBox:AddDiscordCard({
    Title = "ExiumHub Discord",
    Subtitle = "discord.gg/EPd3t39G4m • Support & Updates",
    Invite = "https://discord.gg/EPd3t39G4m",
    Height = 166,
})

local QuickBox = DashboardTab:AddRightGroupbox("Quick UI Showcase", "sparkles")
QuickBox:AddSegmented("LanguageSwitch", {
    Text = "Language / Dil",
    Values = { "EN", "TR" },
    Default = "EN",
    Callback = function(lang)
        Library:SetLanguage(lang)
        Library:Notify({
            Title = (lang == "TR") and "Dil Degistirildi" or "Language Changed",
            Description = (lang == "TR") and "Arayuz dili <b>Turkce</b> olarak ayarlandi." or "Interface language set to <b>English</b>.",
            Type = "Success",
            Time = 2.5,
        })
    end,
})

QuickBox:AddSegmented("QuickThemeSeg", {
    Text = "Smooth Theme Morph",
    Values = { "Exium", "Glass", "Cyberpunk", "Gold" },
    Default = "Exium",
    Callback = function(choice)
        local map = {
            Exium = "Exium",
            Glass = "Exium Liquid Glass",
            Cyberpunk = "Cyberpunk",
            Gold = "Obsidian Gold",
        }
        local target = map[choice] or choice
        Library:SetTheme(target)
        Library:Notify({
            Title = "Theme Switched",
            Description = "Active theme: <b>" .. target .. "</b>",
            Type = "Info",
            Time = 2.5,
        })
    end,
})

QuickBox:AddButton("Preview Key System", function()
    Library:CreateKeySystem({
        Title = "ExiumHub",
        Subtitle = "Live Backend Key Verification",
        AutoVerify = false,
        WaitForKey = false,
        OnSuccess = function()
            Library:Notify({
                Title = "Key Verified",
                Description = "Authenticated via ExiumHub API!",
                Type = "Success",
                Time = 4,
            })
        end,
    })
end):AddButton("Replay Splash", function()
    task.spawn(function()
        Library:ShowSplash({ Title = "ExiumHub", Subtitle = "v2.0 Loading Preview", Duration = 1.2 })
    end)
end)

QuickBox:AddDivider("Dialogs & Notifications")

QuickBox:AddButton({
    Text = "Open Modal Dialog",
    Primary = true,
    Func = function()
        Window:Dialog({
            Title = "ExiumHub Prompt Dialog",
            Content = "Enter a custom status banner message below to test modal input + live UI updates:",
            Icon = "sparkles",
            Input = {
                Placeholder = "Type custom status...",
                Default = "ExiumHub UI • Running Smoothly",
            },
            Buttons = {
                { Text = "Cancel", Style = "Secondary" },
                {
                    Text = "Apply Status",
                    Style = "Primary",
                    Callback = function(val)
                        if val and val ~= "" then
                            statusBadge:SetStatus(val, "Accent")
                            Window:SetFooter(val)
                            Library:Notify({ Title = "Updated", Description = "Status updated to: " .. val, Type = "Success", Time = 3 })
                        end
                    end,
                },
            },
        })
    end,
})

QuickBox:AddButton("Toast: Success", function()
    Library:Notify({
        Title = "Success Notification",
        Description = "Hover over this card to pause the countdown bar!",
        Type = "Success",
        Time = 5,
        Buttons = {
            { Text = "Nice!", Style = "Primary", Callback = function() end },
        },
    })
end):AddButton("Toast: Warning", function()
    Library:Notify({
        Title = "Warning Notification",
        Description = "Sample warning toast with auto-dismiss progress bar.",
        Type = "Warning",
        Time = 4,
    })
end)

QuickBox:AddButton("Toast: Error", function()
    Library:Notify({
        Title = "Error Notification",
        Description = "Sample error toast styling preview.",
        Type = "Error",
        Time = 4,
    })
end):AddButton("Command Palette", function()
    Library:OpenCommandPalette()
end)

-- ============================================================================
-- 2. CHARACTER TAB
-- ============================================================================
local MoveBox = CharacterTab:AddLeftGroupbox("Movement Settings", "wind")

MoveBox:AddToggle("CustomWalkSpeed", {
    Text = "Override WalkSpeed",
    Default = false,
    Tooltip = "Applies custom WalkSpeed to your character Humanoid",
}):AddKeyPicker("WalkSpeedKey", {
    Default = "None",
    Mode = "Toggle",
    SyncToggleState = true,
    Text = "WalkSpeed Toggle",
})

local WalkDep = MoveBox:AddDependencyBox()
WalkDep:AddSlider("WalkSpeedVal", {
    Text = "WalkSpeed",
    Default = 24,
    Min = 4,
    Max = 120,
    Rounding = 0,
    Suffix = " ws",
})
WalkDep:SetupDependencies({ { Toggles.CustomWalkSpeed, true } })

MoveBox:AddToggle("CustomJump", {
    Text = "Override JumpPower",
    Default = false,
    Tooltip = "Applies custom JumpPower to your character Humanoid",
}):AddKeyPicker("JumpKey", {
    Default = "None",
    Mode = "Toggle",
    SyncToggleState = true,
    Text = "JumpPower Toggle",
})

local JumpDep = MoveBox:AddDependencyBox()
JumpDep:AddSlider("JumpPowerVal", {
    Text = "JumpPower",
    Default = 65,
    Min = 20,
    Max = 200,
    Rounding = 0,
    Suffix = " jp",
})
JumpDep:SetupDependencies({ { Toggles.CustomJump, true } })

MoveBox:AddDivider("Physics")

MoveBox:AddSlider("WorldGravity", {
    Text = "Workspace Gravity",
    Default = math.floor(origGravity + 0.5),
    Min = 20,
    Max = 350,
    Rounding = 1,
    Callback = function(v)
        Workspace.Gravity = v
    end,
})

MoveBox:AddButton("Reset Movement Defaults", function()
    Toggles.CustomWalkSpeed:SetValue(false)
    Toggles.CustomJump:SetValue(false)
    Options.WorldGravity:SetValue(origGravity)
    local hum = getHumanoid()
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
    Library:Notify({ Title = "Character", Description = "Restored default movement & gravity.", Type = "Info", Time = 3 })
end)

local CamBox = CharacterTab:AddRightGroupbox("Camera & Live Position", "eye")

CamBox:AddSlider("CameraFOV", {
    Text = "Field of View (FOV)",
    Default = math.floor(origFOV + 0.5),
    Min = 40,
    Max = 120,
    Rounding = 0,
    Suffix = "°",
    Callback = function(v)
        if Workspace.CurrentCamera then
            Workspace.CurrentCamera.FieldOfView = v
        end
    end,
})

CamBox:AddSlider("MaxZoomDist", {
    Text = "Max Zoom Distance",
    Default = math.clamp(math.floor(origMaxZoom + 0.5), 12, 400),
    Min = 12,
    Max = 400,
    Rounding = 0,
    Suffix = "m",
    Callback = function(v)
        if LocalPlayer then
            LocalPlayer.CameraMaxZoomDistance = v
        end
    end,
})

CamBox:AddRangeSlider("DemoRange", {
    Text = "Sample Distance Filter",
    Min = 0,
    Max = 500,
    Default = { Min = 25, Max = 200 },
    Rounding = 0,
    Suffix = "m",
})

CamBox:AddDivider("Live Character Coordinates")
local posStat = CamBox:AddStatCard({ Title = "HumanoidRootPart Position", Value = "0, 0, 0", Badge = "XYZ", BadgeColor = "Info" })
local speedStat = CamBox:AddStatCard({ Title = "Current Velocity", Value = "0.0 studs/s", Badge = "IDLE", BadgeColor = "Accent" })

-- ============================================================================
-- 3. WORLD & VISUALS TAB
-- ============================================================================
local LightBox = WorldTab:AddLeftGroupbox("Atmosphere & Lighting", "sun")

LightBox:AddSegmented("LightPreset", {
    Text = "Time Preset",
    Values = { "Original", "Day", "Sunset", "Night" },
    Default = "Original",
    Callback = function(preset)
        if preset == "Original" then
            Lighting.ClockTime = origLighting.ClockTime
            Lighting.Brightness = origLighting.Brightness
            Lighting.Ambient = origLighting.Ambient
            Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
            Options.ClockTimeSlider:SetValue(origLighting.ClockTime, true)
            Options.BrightnessSlider:SetValue(origLighting.Brightness, true)
        elseif preset == "Day" then
            Options.ClockTimeSlider:SetValue(13)
            Options.BrightnessSlider:SetValue(2.5)
        elseif preset == "Sunset" then
            Options.ClockTimeSlider:SetValue(17.8)
            Options.BrightnessSlider:SetValue(1.8)
        elseif preset == "Night" then
            Options.ClockTimeSlider:SetValue(0.5)
            Options.BrightnessSlider:SetValue(0.6)
        end
    end,
})

LightBox:AddSlider("ClockTimeSlider", {
    Text = "Clock Time (Hours)",
    Default = math.floor(origLighting.ClockTime * 10) / 10,
    Min = 0,
    Max = 24,
    Rounding = 1,
    Suffix = "h",
    Callback = function(v)
        Lighting.ClockTime = v
    end,
})

LightBox:AddSlider("BrightnessSlider", {
    Text = "Brightness",
    Default = math.clamp(origLighting.Brightness, 0, 5),
    Min = 0,
    Max = 5,
    Rounding = 2,
    Callback = function(v)
        Lighting.Brightness = v
    end,
})

LightBox:AddToggle("GlobalShadows", {
    Text = "Global Shadows",
    Default = origLighting.GlobalShadows,
    Callback = function(v)
        Lighting.GlobalShadows = v
    end,
})

LightBox:AddLabel("Ambient Tint"):AddColorPicker("AmbientColor", {
    Default = origLighting.Ambient,
    Title = "Lighting Ambient",
    Callback = function(c)
        Lighting.Ambient = c
    end,
})

LightBox:AddLabel("Outdoor Ambient"):AddColorPicker("OutdoorAmbientColor", {
    Default = origLighting.OutdoorAmbient,
    Title = "Outdoor Ambient",
    Callback = function(c)
        Lighting.OutdoorAmbient = c
    end,
})

LightBox:AddButton("Restore Original Lighting", function()
    Lighting.ClockTime = origLighting.ClockTime
    Lighting.Brightness = origLighting.Brightness
    Lighting.GlobalShadows = origLighting.GlobalShadows
    Lighting.Ambient = origLighting.Ambient
    Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
    Lighting.FogEnd = origLighting.FogEnd
    Options.LightPreset:SetValue("Original", true)
    Library:Notify({ Title = "Lighting", Description = "Original map lighting restored.", Type = "Success", Time = 3 })
end)

-- Interactive 3D Character & Overlay Style Preview Card
local PreviewBox = WorldTab:AddRightGroupbox("3D Character Preview", "user")
local charPreview = PreviewBox:AddCharacterPreview({
    Height = 205,
    AutoRotate = true,
    ShowBox = true,
    ShowName = true,
    ShowHealth = true,
    ShowDistance = true,
})
PreviewBox:AddToggle("PreviewBoxToggle", {
    Text = "Show Bounding Box",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Box = v }) end,
}):AddColorPicker("PreviewAccentColor", {
    Default = Color3.fromRGB(99, 102, 241),
    Title = "Preview Overlay Color",
    Callback = function(c) charPreview:SetPreviewOptions({ Color = c }) end,
})
PreviewBox:AddToggle("PreviewNameToggle", {
    Text = "Show Name & Distance",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Name = v, Distance = v }) end,
})
PreviewBox:AddToggle("PreviewHealthToggle", {
    Text = "Show Health Bar",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ Health = v }) end,
})
PreviewBox:AddToggle("PreviewRotateToggle", {
    Text = "Auto-Rotate 3D Model",
    Default = true,
    Callback = function(v) charPreview:SetPreviewOptions({ AutoRotate = v }) end,
})

-- Nested Tabbox Demo on the Right Column
local VisualTabbox = WorldTab:AddRightTabbox("HUD & Display")

local HudSub = VisualTabbox:AddTab("HUD Overlays")
HudSub:AddToggle("ToggleWatermark", {
    Text = "Show Watermark HUD",
    Default = true,
    Callback = function(v) Library:SetWatermarkVisibility(v) end,
})
HudSub:AddToggle("ToggleKeybindList", {
    Text = "Show Active Keybinds HUD",
    Default = true,
    Callback = function(v) Library:SetKeybindListVisibility(v) end,
})
HudSub:AddToggle("ToggleMobilePill", {
    Text = "Show Floating Toggle Pill",
    Default = false,
    Tooltip = "Draggable pill button for quick menu toggling",
    Callback = function(v) Library:SetMobileButtonVisibility(v) end,
})
HudSub:AddInput("CustomWatermarkText", {
    Text = "Custom Watermark Text",
    Placeholder = "Leave blank for auto FPS/Ping",
    Finished = true,
    Callback = function(txt)
        if txt == "" then
            Library:SetWatermark(nil)
        else
            Library:SetWatermark(txt)
        end
    end,
})

local ExtrasSub = VisualTabbox:AddTab("Widget Demos")
ExtrasSub:AddCheckbox("DemoCheckbox", {
    Text = "Checkbox Variant Style",
    Default = true,
})
ExtrasSub:AddSlider("CompactDemoSlider", {
    Text = "Compact Slider",
    Default = 65,
    Min = 0,
    Max = 100,
    Compact = true,
})
ExtrasSub:AddDropdown("MultiDemo", {
    Text = "Multi-Select Tags",
    Values = { "Smooth Tweens", "Liquid Glass", "Command Palette", "Tooltips", "Keybinds", "SaveManager", "ThemeManager" },
    Default = { "Smooth Tweens", "Command Palette" },
    Multi = true,
    Searchable = true,
})

-- ============================================================================
-- 4. PLAYERS & INFO TAB
-- ============================================================================
local PlayerInspectBox = PlayersTab:AddLeftGroupbox("Live Player Inspector", "users")
local selectedPlayerDrop = PlayerInspectBox:AddDropdown("SelectedPlayer", {
    Text = "Choose Player (Auto-Updates)",
    SpecialType = "Player",
    AllowNull = true,
})

local playerInfoPara = PlayerInspectBox:AddParagraph({
    Title = "No Player Selected",
    Content = "Pick any player from the dropdown above to inspect their profile details and distance.",
})

local function updatePlayerInspector(playerName)
    if not playerName then
        playerInfoPara:SetTitle("No Player Selected")
        playerInfoPara:SetContent("Pick any player from the dropdown above.")
        return
    end
    local plr = Players:FindFirstChild(playerName)
    if not plr then return end
    local distStr = "N/A"
    local myChar = LocalPlayer and LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local theirRoot = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    if myRoot and theirRoot then
        distStr = string.format("%.1f studs", (myRoot.Position - theirRoot.Position).Magnitude)
    end
    playerInfoPara:SetTitle(plr.DisplayName .. " (@" .. plr.Name .. ")")
    playerInfoPara:SetContent(string.format(
        "<b>UserId:</b> %d\n<b>Account Age:</b> %d days\n<b>Team:</b> %s\n<b>Distance:</b> %s",
        plr.UserId,
        plr.AccountAge,
        plr.Team and plr.Team.Name or "None",
        distStr
    ))
end

selectedPlayerDrop:OnChanged(updatePlayerInspector)
PlayerInspectBox:AddButton("Refresh Selected Info", function()
    updatePlayerInspector(selectedPlayerDrop.Value)
end)

local GameInfoBox = PlayersTab:AddRightGroupbox("Experience Details", "globe")
GameInfoBox:AddStatCard({ Title = "PlaceId", Value = tostring(game.PlaceId), Badge = "PLACE", BadgeColor = "Accent" })
GameInfoBox:AddStatCard({ Title = "Players In Server", Value = tostring(#Players:GetPlayers()) .. " / " .. tostring(Players.MaxPlayers), Badge = "SERVER", BadgeColor = "Success" })
GameInfoBox:AddDivider("Copyable Identifiers")
GameInfoBox:AddCodeBlock({
    Code = "PlaceId: " .. tostring(game.PlaceId) .. "\nJobId: " .. tostring(game.JobId),
})

-- ============================================================================
-- 5. SETTINGS TAB (Menu + ThemeManager + SaveManager)
-- ============================================================================
local function cleanupAll()
    if unloaded then return end
    unloaded = true
    for _, c in ipairs(connections) do
        if c and c.Connected then
            pcall(function() c:Disconnect() end)
        end
    end
    -- Restore original client values
    pcall(function()
        Workspace.Gravity = origGravity
        if Workspace.CurrentCamera then
            Workspace.CurrentCamera.FieldOfView = origFOV
        end
        if LocalPlayer then
            LocalPlayer.CameraMaxZoomDistance = origMaxZoom
        end
        Lighting.ClockTime = origLighting.ClockTime
        Lighting.Brightness = origLighting.Brightness
        Lighting.GlobalShadows = origLighting.GlobalShadows
        Lighting.Ambient = origLighting.Ambient
        Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
        Lighting.FogEnd = origLighting.FogEnd
    end)
    pcall(function() Library:Unload() end)
end
_G.__ExiumUniversalTestCleanup = cleanupAll

local MenuBox = SettingsTab:AddRightGroupbox("Menu Controls", "power")
MenuBox:AddLabel("Menu Toggle Key"):AddKeyPicker("MenuKeybind", {
    Default = "RightControl",
    NoUI = true,
    Text = "Menu Keybind",
})
Library.ToggleKeybind = Options.MenuKeybind

MenuBox:AddDropdown("NotifySideOpt", {
    Text = "Notification Side",
    Values = { "Right", "Left" },
    Default = "Right",
    Callback = function(side)
        if Library._notifications then
            Library._notifications:SetSide(side)
            Library:Notify({ Title = "Notifications", Description = "Moved to " .. side .. " side.", Type = "Info", Time = 2.5 })
        end
    end,
})

MenuBox:AddButton({
    Text = "Unload & Restore All",
    Risky = true,
    DoubleClick = true,
    Tooltip = "Double-click to cleanly unload the UI and restore original lighting & camera settings",
    Func = cleanupAll,
})

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })
ThemeManager:SetFolder("ExiumHub")
SaveManager:SetFolder("ExiumHub/UniversalTest")

ThemeManager:ApplyToTab(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)
pcall(function() SaveManager:LoadAutoloadConfig() end)

-- ============================================================================
-- LIVE UPDATE LOOPS
-- ============================================================================
local frameCount = 0
local lastTelemetry = os.clock()

track(RunService.RenderStepped:Connect(function()
    if unloaded then return end
    frameCount += 1

    -- Apply active character overrides
    local hum = getHumanoid()
    if hum then
        if Toggles.CustomWalkSpeed and Toggles.CustomWalkSpeed.Value then
            hum.WalkSpeed = Options.WalkSpeedVal.Value
        end
        if Toggles.CustomJump and Toggles.CustomJump.Value then
            hum.UseJumpPower = true
            hum.JumpPower = Options.JumpPowerVal.Value
        end
    end

    local now = os.clock()
    if now - lastTelemetry >= 0.5 then
        local dt = now - lastTelemetry
        local fps = math.floor(frameCount / dt + 0.5)
        frameCount = 0
        lastTelemetry = now

        local ping = 0
        pcall(function()
            ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)

        local elapsed = math.floor(now - startTime)
        local mins = math.floor(elapsed / 60)
        local secs = elapsed % 60

        fpsStat:SetValue(tostring(fps) .. " FPS", fps >= 50 and "SMOOTH" or "LOW", fps >= 50 and "Success" or "Warning")
        pingStat:SetValue(tostring(ping) .. " ms", ping <= 100 and "GOOD" or "HIGH", ping <= 100 and "Info" or "Warning")
        uptimeStat:SetValue(string.format("%02d:%02d", mins, secs))
        fpsBar:SetValue(math.min(fps, 60), 60, tostring(fps) .. " FPS")

        local char = LocalPlayer and LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if root then
            local p = root.Position
            local spd = root.AssemblyLinearVelocity.Magnitude
            posStat:SetValue(string.format("%.0f, %.0f, %.0f", p.X, p.Y, p.Z))
            speedStat:SetValue(string.format("%.1f studs/s", spd), spd > 1 and "MOVING" or "IDLE", spd > 1 and "Success" or "Accent")
        end
    end
end))

Library:Notify({
    Title = "ExiumHub Universal Test",
    Description = "Ready! Press <b>RCtrl</b> to toggle or <b>Ctrl+K</b> to search anything.",
    Type = "Success",
    Time = 5,
})
