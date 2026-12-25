-- ExiumHub UI Library | addons/ThemeManager.lua
-- Standalone ThemeManager addon with live color customization, built-in & custom themes, Glass Mode, and DPI scaling

local HttpService = game:GetService("HttpService")

local ThemeManager = {
    Folder = "ExiumHub",
    Library = nil,
    BuiltInThemes = {},
}

local function ensureFolder(path)
    if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return end
    local parts = string.split(path, "/")
    local cur = ""
    for _, part in ipairs(parts) do
        if part ~= "" then
            cur = (cur == "") and part or (cur .. "/" .. part)
            local ok, exists = pcall(isfolder, cur)
            if not (ok and exists) then
                pcall(makefolder, cur)
            end
        end
    end
end

local function colorToHex(c)
    return string.format(
        "#%02X%02X%02X",
        math.clamp(math.floor(c.R * 255 + 0.5), 0, 255),
        math.clamp(math.floor(c.G * 255 + 0.5), 0, 255),
        math.clamp(math.floor(c.B * 255 + 0.5), 0, 255)
    )
end

local function hexToColor(hex)
    if type(hex) ~= "string" then return nil end
    local clean = hex:gsub("#", ""):gsub("%s+", "")
    if #clean ~= 6 then return nil end
    local r = tonumber(clean:sub(1, 2), 16)
    local g = tonumber(clean:sub(3, 4), 16)
    local b = tonumber(clean:sub(5, 6), 16)
    if not (r and g and b) then return nil end
    return Color3.fromRGB(r, g, b)
end

function ThemeManager:SetLibrary(lib)
    self.Library = lib
    if lib and lib.Themes and lib.Themes.BuiltIn then
        self.BuiltInThemes = lib.Themes.BuiltIn
    end
end

function ThemeManager:SetFolder(folder)
    self.Folder = tostring(folder or "ExiumHub")
    self:BuildFolderTree()
end

function ThemeManager:BuildFolderTree()
    ensureFolder(self.Folder)
    ensureFolder(self.Folder .. "/themes")
end

function ThemeManager:GetThemesPath()
    return self.Folder .. "/themes"
end

function ThemeManager:RefreshCustomThemes()
    local list = {}
    if type(listfiles) ~= "function" then return list end
    self:BuildFolderTree()
    local ok, files = pcall(listfiles, self:GetThemesPath())
    if not ok or type(files) ~= "table" then return list end
    for _, file in ipairs(files) do
        local name = file:match("([^/\\]+)%.json$")
        if name and name ~= "default" then
            table.insert(list, name)
        end
    end
    table.sort(list)
    return list
end

function ThemeManager:GetCustomThemeEntries()
    local entries = {}
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return entries end
    local names = self:RefreshCustomThemes()
    local fallback = (self.Library and self.Library.Themes and self.Library.Themes.BuiltIn and self.Library.Themes.BuiltIn.Exium) or {}
    for _, name in ipairs(names) do
        local path = self:GetThemesPath() .. "/" .. name .. ".json"
        local okRead, raw = pcall(readfile, path)
        if okRead and type(raw) == "string" then
            local okDec, data = pcall(HttpService.JSONDecode, HttpService, raw)
            if okDec and type(data) == "table" then
                local pal = {}
                for fk, fv in pairs(fallback) do pal[fk] = fv end
                pal.Name = name
                for k, v in pairs(data) do
                    if type(v) == "string" and v:sub(1, 1) == "#" then
                        local c = hexToColor(v)
                        if c then pal[k] = c end
                    elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
                        pal[k] = v
                    end
                end
                table.insert(entries, { Name = name, Palette = pal, IsCustom = true })
            end
        end
    end
    return entries
end

function ThemeManager:ApplyTheme(name)
    if not self.Library then return false end
    local ok = self.Library:SetTheme(name)
    if ok then
        self:_syncPickers()
        return true
    end
    -- Try loading from custom themes folder
    if type(isfile) == "function" and type(readfile) == "function" then
        local path = self:GetThemesPath() .. "/" .. tostring(name) .. ".json"
        local hasOk, exists = pcall(isfile, path)
        if hasOk and exists then
            local readOk, raw = pcall(readfile, path)
            if readOk and raw then
                local decOk, data = pcall(HttpService.JSONDecode, HttpService, raw)
                if decOk and type(data) == "table" then
                    local tbl = { Name = tostring(name) }
                    for k, v in pairs(data) do
                        if type(v) == "string" and v:sub(1, 1) == "#" then
                            local c = hexToColor(v)
                            if c then tbl[k] = c end
                        else
                            tbl[k] = v
                        end
                    end
                    self.Library:SetTheme(tbl)
                    self:_syncPickers()
                    return true
                end
            end
        end
    end
    return false
end

function ThemeManager:SaveCustomTheme(name)
    if not self.Library or type(writefile) ~= "function" then return false end
    name = tostring(name or ""):gsub("[^%w%-%_ ]", "")
    if name == "" then return false end
    self:BuildFolderTree()

    local cur = self.Library.Themes.Current
    local payload = {}
    for k, v in pairs(cur) do
        if typeof(v) == "Color3" then
            payload[k] = colorToHex(v)
        elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
            payload[k] = v
        end
    end

    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
    if not ok then return false end
    return pcall(writefile, self:GetThemesPath() .. "/" .. name .. ".json", encoded)
end

function ThemeManager:DeleteTheme(name)
    if type(delfile) ~= "function" then return false end
    local path = self:GetThemesPath() .. "/" .. tostring(name) .. ".json"
    if type(isfile) == "function" and isfile(path) then
        return pcall(delfile, path)
    end
    return false
end

function ThemeManager:SaveDefault(name)
    if type(writefile) ~= "function" then return false end
    self:BuildFolderTree()
    return pcall(writefile, self:GetThemesPath() .. "/default.txt", tostring(name or "Exium"))
end

function ThemeManager:LoadDefault()
    if type(isfile) == "function" and type(readfile) == "function" then
        local path = self:GetThemesPath() .. "/default.txt"
        local ok, exists = pcall(isfile, path)
        if ok and exists then
            local rOk, name = pcall(readfile, path)
            if rOk and name and name ~= "" then
                name = name:gsub("%s+$", "")
                if self:ApplyTheme(name) then
                    return true
                end
            end
        end
    end
    self:ApplyTheme("Exium")
    return false
end

function ThemeManager:_syncPickers()
    if not self.Library then return end
    local opts = self.Library.Options
    local cur = self.Library.Themes.Current
    local mapping = {
        BackgroundColor = cur.Background,
        MainColor = cur.SurfaceElevated,
        AccentColor = cur.Accent,
        OutlineColor = cur.Border,
        FontColor = cur.Text,
    }
    for idx, col in pairs(mapping) do
        if opts[idx] and opts[idx].SetValueRGB and typeof(col) == "Color3" then
            opts[idx].Value = col
            if opts[idx].Holder then
                opts[idx].Holder.BackgroundColor3 = col
            end
        end
    end
end

function ThemeManager:ExportThemeCode()
    if not self.Library then return nil end
    local cur = self.Library.Themes.Current
    local payload = {
        Name = tostring(self.Library.Themes.CurrentName or cur.Name or "Custom"),
    }
    local keys = {
        "Background", "Surface", "SurfaceElevated", "SurfaceHover", "InputBackground",
        "Accent", "AccentHover", "AccentSecondary", "Border", "BorderStrong",
        "Text", "TextMuted", "TextDim", "Success", "Warning", "Danger", "Info",
        "Glass", "WindowTransparency", "CardTransparency",
    }
    for _, k in ipairs(keys) do
        local v = cur[k]
        if typeof(v) == "Color3" then
            payload[k] = colorToHex(v)
        elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
            payload[k] = v
        end
    end
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, payload)
    if not ok or type(encoded) ~= "string" then return nil end
    return "EXIUM-THEME:" .. encoded
end

function ThemeManager:ImportThemeCode(rawCode)
    if not self.Library then return false, "Library not initialized" end
    local str = tostring(rawCode or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if str == "" then return false, "Theme code is empty" end
    if str:sub(1, 12) == "EXIUM-THEME:" then
        str = str:sub(13)
    end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, str)
    if not ok or type(data) ~= "table" then
        return false, "Invalid ExiumHub theme code"
    end
    local tbl = { Name = tostring(data.Name or "Imported Theme") }
    local colorCount = 0
    for k, v in pairs(data) do
        if type(v) == "string" and v:sub(1, 1) == "#" then
            local c = hexToColor(v)
            if c then
                tbl[k] = c
                colorCount += 1
            end
        elseif type(v) == "boolean" or type(v) == "number" or type(v) == "string" then
            tbl[k] = v
        end
    end
    if colorCount == 0 then
        return false, "No valid theme colors found in code"
    end
    self.Library:SetTheme(tbl)
    self:_syncPickers()
    return true, tbl.Name
end

function ThemeManager:CreateThemeManager(groupbox)
    assert(self.Library, "ThemeManager:SetLibrary(Library) must be called first.")
    local lib = self.Library
    local cur = lib.Themes.Current
    local uiState = lib.UIState

    local function bindColor(idx, label, token, defaultCol)
        local picker = groupbox:AddLabel(label):AddColorPicker(idx, {
            Default = defaultCol,
            Title = label,
        })
        picker:OnChanged(function(c)
            lib:SetThemeColor(token, c)
        end)
        return picker
    end

    bindColor("BackgroundColor", "Background Color", "Background", cur.Background)
    bindColor("MainColor", "Surface / Card Color", "MainColor", cur.SurfaceElevated)
    bindColor("AccentColor", "Accent Color", "Accent", cur.Accent)
    bindColor("OutlineColor", "Border / Outline Color", "Border", cur.Border)
    bindColor("FontColor", "Text Color", "Text", cur.Text)

    groupbox:AddDivider("Visual Theme Gallery")

    local themeGrid = nil
    if groupbox.AddThemeGrid then
        themeGrid = groupbox:AddThemeGrid({
            Height = 205,
            CustomThemes = self:GetCustomThemeEntries(),
            Callback = function(themeName)
                self:ApplyTheme(themeName)
            end,
        })
    end

    local themeNames = lib.Themes.GetNames()
    local themeDropdown = groupbox:AddDropdown("ThemeManager_ThemeList", {
        Text = "Theme Preset",
        Values = themeNames,
        Default = lib.Themes.CurrentName or "Exium",
    })
    themeDropdown:OnChanged(function(val)
        if val and val ~= lib.Themes.CurrentName then
            self:ApplyTheme(val)
        end
    end)

    groupbox:AddButton("Export Theme Code", function()
        local code = self:ExportThemeCode()
        if code and lib.Services and lib.Services.CopyToClipboard(code) then
            lib:Notify({ Title = "Theme Share", Description = "Theme code copied to clipboard! Share it with friends.", Type = "Success", Time = 3.5 })
        else
            lib:Notify({ Title = "Theme Share", Description = "Clipboard copy not available.", Type = "Warning", Time = 3 })
        end
    end):AddButton("Import Theme Code", function()
        local raw = lib.Services and lib.Services.ReadClipboard()
        if not raw or raw == "" then
            lib:Notify({ Title = "Theme Share", Description = "Clipboard is empty or unreadable.", Type = "Warning", Time = 3 })
            return
        end
        local ok, res = self:ImportThemeCode(raw)
        if ok then
            lib:Notify({ Title = "Theme Imported", Description = "Applied shared theme: <b>" .. tostring(res) .. "</b>", Type = "Success", Time = 3.5 })
        else
            lib:Notify({ Title = "Import Failed", Description = tostring(res), Type = "Error", Time = 3.5 })
        end
    end)

    groupbox:AddDivider("Background Image")

    local savedBg = uiState and uiState.Get("BackgroundImage", "") or ""
    local savedBgOp = math.floor(((uiState and uiState.Get("BackgroundOpacity", 0.28) or 0.28) * 100) + 0.5)

    local bgInput = groupbox:AddInput("ThemeManager_BgImage", {
        Text = "Custom Background URL / Asset ID",
        Default = tostring(savedBg or ""),
        Placeholder = "rbxassetid://... or https://...png",
        Tooltip = "Supports rbxassetid://, numeric Roblox Image ID, or direct https:// PNG/JPG URL",
    })

    local bgOpacitySlider = groupbox:AddSlider("ThemeManager_BgOpacity", {
        Text = "Background Opacity",
        Default = math.clamp(savedBgOp, 5, 95),
        Min = 5,
        Max = 95,
        Rounding = 0,
        Suffix = "%",
    })
    bgOpacitySlider:OnChanged(function(v)
        if lib.SetBackgroundOpacity then
            lib:SetBackgroundOpacity(v / 100)
        end
    end)

    groupbox:AddButton("Apply Background", function()
        local src = tostring(bgInput.Value or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if src == "" then
            lib:Notify({ Title = "Background Image", Description = "Enter an Asset ID or image URL first.", Type = "Warning", Time = 3 })
            return
        end
        if lib.SetBackgroundImage then
            lib:SetBackgroundImage(src, bgOpacitySlider.Value / 100)
            lib:Notify({ Title = "Background Applied", Description = "Custom window background updated.", Type = "Success", Time = 3 })
        end
    end):AddButton("Clear Background", function()
        bgInput:SetValue("")
        if lib.SetBackgroundImage then
            lib:SetBackgroundImage("")
            lib:Notify({ Title = "Background Cleared", Description = "Restored solid theme background.", Type = "Info", Time = 2.5 })
        end
    end)

    local savedBgEff = uiState and uiState.Get("BackgroundEffect", "Off") or "Off"
    local bgEffDrop = groupbox:AddDropdown("ThemeManager_BgEffect", {
        Text = "Animated Background Effect",
        Values = { "Off", "Aurora", "Particles", "Aurora + Particles" },
        Default = tostring(savedBgEff),
        Tooltip = "Subtle animated aurora glow & floating particles inside the window (auto-pauses in Performance Mode)",
    })
    bgEffDrop:OnChanged(function(mode)
        if lib.SetBackgroundEffect then
            lib:SetBackgroundEffect(mode)
        end
    end)

    groupbox:AddDivider("Window & Performance")

    local savedAnim = uiState and uiState.Get("AnimationStyle", "Pop") or "Pop"
    local animSeg = groupbox:AddSegmented("ThemeManager_AnimStyle", {
        Text = "Window Animation Style",
        Values = { "Pop", "Slide", "Fade", "Instant" },
        Default = tostring(savedAnim),
        Tooltip = "Controls how the main window animates when opened",
    })
    animSeg:OnChanged(function(style)
        if lib.SetAnimationStyle then
            lib:SetAnimationStyle(style)
        end
    end)

    local savedPerf = uiState and (uiState.Get("PerformanceMode", false) == true) or (lib.Utility and lib.Utility.PerformanceMode == true)
    local perfToggle = groupbox:AddToggle("ThemeManager_PerfMode", {
        Text = "Performance Mode",
        Default = savedPerf,
        Tooltip = "Disables animations, outer drop shadow, ambient glow and blur for maximum FPS",
    })
    perfToggle:OnChanged(function(on)
        if lib.SetPerformanceMode then
            lib:SetPerformanceMode(on)
        end
    end)

    local glassToggle = groupbox:AddToggle("ThemeManager_GlassMode", {
        Text = "Liquid Glass Optics",
        Default = cur.Glass == true,
        Tooltip = "Enables translucent cards and prismatic beveled glass borders",
    })
    glassToggle:OnChanged(function(on)
        lib.Themes.Current.Glass = on
        lib.Themes.Current.WindowTransparency = on and 0.22 or 0
        lib.Themes.Current.CardTransparency = on and 0.28 or 0
        lib.Themes.Refresh()
    end)

    local scaleSlider = groupbox:AddSlider("ThemeManager_DPIScale", {
        Text = "UI Scale",
        Default = 100,
        Min = 75,
        Max = 140,
        Rounding = 0,
        Suffix = "%",
        Tooltip = "Drag to preview final window outline; release to apply scale cleanly",
    })
    scaleSlider:OnChanged(function(v)
        if scaleSlider._dragging then
            if lib.ShowDPIScalePreview then
                lib:ShowDPIScalePreview(v / 100)
            end
        else
            lib:SetDPIScale(v / 100)
        end
    end)
    if scaleSlider.OnRelease then
        scaleSlider:OnRelease(function(v)
            if lib.HideDPIScalePreview then
                lib:HideDPIScalePreview()
            end
            lib:SetDPIScale(v / 100)
        end)
    end

    local savedSound = uiState and (uiState.Get("SoundEnabled", false) == true) or (lib.Utility and lib.Utility.SoundEnabled == true)
    local soundToggle = groupbox:AddToggle("ThemeManager_Sounds", {
        Text = "UI Click Sounds",
        Default = savedSound,
    })
    soundToggle:OnChanged(function(on)
        lib:SetSoundEnabled(on)
        if on and lib.Utility then
            lib.Utility.PlaySound("Click", nil, true)
        end
    end)

    local savedSoundProf = uiState and uiState.Get("SoundProfile", "Soft") or (lib.Utility and lib.Utility.SoundProfile) or "Soft"
    local soundProfSeg = groupbox:AddSegmented("ThemeManager_SoundProfile", {
        Text = "Sound Profile",
        Values = { "Soft", "Mechanical", "Glass", "Retro" },
        Default = tostring(savedSoundProf),
        Tooltip = "Choose the UI audio pack; click a preset to preview",
    })
    soundProfSeg:OnChanged(function(prof)
        if lib.SetSoundProfile then
            lib:SetSoundProfile(prof)
            if lib.Utility then lib.Utility.PlaySound("Click", nil, true) end
        end
    end)

    local savedSoundVol = math.floor(((uiState and uiState.Get("SoundVolume", 0.35) or 0.35) * 100) + 0.5)
    local soundVolSlider = groupbox:AddSlider("ThemeManager_SoundVolume", {
        Text = "Sound Volume",
        Default = math.clamp(savedSoundVol, 5, 100),
        Min = 5,
        Max = 100,
        Rounding = 0,
        Suffix = "%",
    })
    soundVolSlider:OnChanged(function(v)
        if lib.SetSoundVolume then
            lib:SetSoundVolume(v / 100)
        end
    end)
    if soundVolSlider.OnRelease then
        soundVolSlider:OnRelease(function()
            if lib.Utility and lib.Utility.SoundEnabled then
                lib.Utility.PlaySound("Click", nil, true)
            end
        end)
    end

    groupbox:AddButton("Set Default Theme", function()
        local selected = lib.Themes.CurrentName or (lib.Options.ThemeManager_ThemeList and lib.Options.ThemeManager_ThemeList.Value) or "Exium"
        self:SaveDefault(selected)
        lib:Notify({ Title = "ThemeManager", Description = "Default theme set to " .. tostring(selected), Type = "Success", Time = 3 })
    end):AddButton({
        Text = "Reset UI Layout",
        Risky = true,
        DoubleClick = true,
        Func = function()
            if lib.ResetUIState then
                lib:ResetUIState()
            end
            lib:Notify({ Title = "Layout Reset", Description = "Saved window position, size & UI state cleared. Re-open to apply defaults.", Type = "Info", Time = 4 })
        end,
    })

    -- Keep ColorPickers synced whenever theme changes via Visual Theme Grid or API
    lib.Themes.RegisterCallback(function()
        self:_syncPickers()
    end)

    groupbox:AddDivider("Custom Themes")

    local customNameInput = groupbox:AddInput("ThemeManager_CustomThemeName", {
        Text = "Custom Theme Name",
        Placeholder = "e.g. MyNeonTheme",
    })

    local customList = groupbox:AddDropdown("ThemeManager_CustomThemeList", {
        Text = "Saved Custom Themes",
        Values = self:RefreshCustomThemes(),
        AllowNull = true,
    })

    local function refreshCustomUI()
        customList:SetValues(self:RefreshCustomThemes())
        if themeGrid and themeGrid.Refresh then
            themeGrid:Refresh(self:GetCustomThemeEntries())
        end
    end

    groupbox:AddButton("Save Custom", function()
        local name = customNameInput.Value
        if name == "" then
            lib:Notify({ Title = "ThemeManager", Description = "Enter a theme name first.", Type = "Warning", Time = 3 })
            return
        end
        if self:SaveCustomTheme(name) then
            refreshCustomUI()
            lib:Notify({ Title = "ThemeManager", Description = "Saved custom theme: " .. name, Type = "Success", Time = 3 })
        end
    end):AddButton("Load Custom", function()
        local name = customList.Value
        if name and self:ApplyTheme(name) then
            lib:Notify({ Title = "ThemeManager", Description = "Loaded custom theme: " .. name, Type = "Success", Time = 3 })
        end
    end)

    groupbox:AddButton("Refresh List", function()
        refreshCustomUI()
    end):AddButton({
        Text = "Delete Custom",
        Risky = true,
        DoubleClick = true,
        Func = function()
            local name = customList.Value
            if name and self:DeleteTheme(name) then
                refreshCustomUI()
                lib:Notify({ Title = "ThemeManager", Description = "Deleted theme: " .. name, Type = "Info", Time = 3 })
            end
        end,
    })

    self:LoadDefault()
end

function ThemeManager:ApplyToGroupbox(groupbox)
    self:CreateThemeManager(groupbox)
end

function ThemeManager:ApplyToTab(tab)
    assert(tab, "ThemeManager:ApplyToTab requires a valid Tab")
    local box = tab:AddLeftGroupbox("Themes & Appearance", "palette")
    self:CreateThemeManager(box)
    return box
end

return ThemeManager
