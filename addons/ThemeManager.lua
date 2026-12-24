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

function ThemeManager:CreateThemeManager(groupbox)
    assert(self.Library, "ThemeManager:SetLibrary(Library) must be called first.")
    local lib = self.Library
    local cur = lib.Themes.Current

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

    groupbox:AddDivider("Presets & Effects")

    local themeNames = lib.Themes.GetNames()
    local themeDropdown = groupbox:AddDropdown("ThemeManager_ThemeList", {
        Text = "Theme Preset",
        Values = themeNames,
        Default = lib.Themes.CurrentName or "Exium",
    })
    themeDropdown:OnChanged(function(val)
        if val then
            self:ApplyTheme(val)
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
    })
    scaleSlider:OnChanged(function(v)
        lib:SetDPIScale(v / 100)
    end)

    local soundToggle = groupbox:AddToggle("ThemeManager_Sounds", {
        Text = "UI Click Sounds",
        Default = false,
    })
    soundToggle:OnChanged(function(on)
        lib:SetSoundEnabled(on)
    end)

    groupbox:AddButton("Set as Default Theme", function()
        local selected = lib.Options.ThemeManager_ThemeList and lib.Options.ThemeManager_ThemeList.Value or "Exium"
        self:SaveDefault(selected)
        lib:Notify({ Title = "ThemeManager", Description = "Default theme set to " .. tostring(selected), Type = "Success", Time = 3 })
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

    groupbox:AddButton("Save Custom", function()
        local name = customNameInput.Value
        if name == "" then
            lib:Notify({ Title = "ThemeManager", Description = "Enter a theme name first.", Type = "Warning", Time = 3 })
            return
        end
        if self:SaveCustomTheme(name) then
            customList:SetValues(self:RefreshCustomThemes())
            lib:Notify({ Title = "ThemeManager", Description = "Saved custom theme: " .. name, Type = "Success", Time = 3 })
        end
    end):AddButton("Load Custom", function()
        local name = customList.Value
        if name and self:ApplyTheme(name) then
            lib:Notify({ Title = "ThemeManager", Description = "Loaded custom theme: " .. name, Type = "Success", Time = 3 })
        end
    end)

    groupbox:AddButton("Refresh List", function()
        customList:SetValues(self:RefreshCustomThemes())
    end):AddButton({
        Text = "Delete Custom",
        Risky = true,
        DoubleClick = true,
        Func = function()
            local name = customList.Value
            if name and self:DeleteTheme(name) then
                customList:SetValues(self:RefreshCustomThemes())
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
