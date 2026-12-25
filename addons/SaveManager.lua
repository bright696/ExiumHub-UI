-- ExiumHub UI Library | addons/SaveManager.lua
-- Standalone SaveManager addon for JSON config persistence, autoload, and clipboard export/import

local HttpService = game:GetService("HttpService")

local SaveManager = {
    Folder = "ExiumHub",
    SubFolder = "",
    Library = nil,
    Ignore = {},
    Parser = {},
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

-- Serialization parsers for every ExiumHub element type
SaveManager.Parser = {
    Toggle = {
        Save = function(idx, obj)
            return { type = "Toggle", idx = idx, value = obj.Value == true }
        end,
        Load = function(idx, data, lib)
            if lib.Toggles[idx] then
                lib.Toggles[idx]:SetValue(data.value == true)
            end
        end,
    },
    Slider = {
        Save = function(idx, obj)
            return { type = "Slider", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue(tonumber(data.value))
            end
        end,
    },
    RangeSlider = {
        Save = function(idx, obj)
            return { type = "RangeSlider", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] and type(data.value) == "table" then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    Dropdown = {
        Save = function(idx, obj)
            return { type = "Dropdown", idx = idx, value = obj.Value, multi = obj.Multi }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    Input = {
        Save = function(idx, obj)
            return { type = "Input", idx = idx, value = tostring(obj.Value or "") }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue(tostring(data.value or ""))
            end
        end,
    },
    Segmented = {
        Save = function(idx, obj)
            return { type = "Segmented", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    ColorPicker = {
        Save = function(idx, obj)
            return {
                type = "ColorPicker",
                idx = idx,
                value = colorToHex(obj.Value),
                transparency = obj.Transparency,
            }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                local c = hexToColor(data.value)
                if c then
                    lib.Options[idx]:SetValueRGB(c, data.transparency)
                end
            end
        end,
    },
    KeyPicker = {
        Save = function(idx, obj)
            return { type = "KeyPicker", idx = idx, value = obj.Value, mode = obj.Mode }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue({ data.value, data.mode })
            end
        end,
    },
    SortableList = {
        Save = function(idx, obj)
            return { type = "SortableList", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] and type(data.value) == "table" then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    CardSelector = {
        Save = function(idx, obj)
            return { type = "CardSelector", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    XYPad = {
        Save = function(idx, obj)
            return { type = "XYPad", idx = idx, value = obj.Value }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] and type(data.value) == "table" then
                lib.Options[idx]:SetValue(data.value)
            end
        end,
    },
    GradientPicker = {
        Save = function(idx, obj)
            local v = obj.Value or {}
            return {
                type = "GradientPicker",
                idx = idx,
                colorA = typeof(v.ColorA) == "Color3" and colorToHex(v.ColorA) or "#6366F1",
                colorB = typeof(v.ColorB) == "Color3" and colorToHex(v.ColorB) or "#3B82F6",
                angle = tonumber(v.Angle) or 45,
            }
        end,
        Load = function(idx, data, lib)
            if lib.Options[idx] then
                local cA = hexToColor(data.colorA)
                local cB = hexToColor(data.colorB)
                lib.Options[idx]:SetValue({
                    ColorA = cA,
                    ColorB = cB,
                    Angle = tonumber(data.angle) or 45,
                })
            end
        end,
    },
}

function SaveManager:SetLibrary(lib)
    self.Library = lib
    if lib then
        lib._saveManager = self
    end
end

function SaveManager:SetFolder(folder)
    self.Folder = tostring(folder or "ExiumHub")
    self:BuildFolderTree()
end

function SaveManager:SetSubFolder(sub)
    self.SubFolder = tostring(sub or "")
    self:BuildFolderTree()
end

function SaveManager:GetSettingsPath()
    if self.SubFolder and self.SubFolder ~= "" then
        return self.Folder .. "/settings/" .. self.SubFolder
    end
    return self.Folder .. "/settings"
end

function SaveManager:BuildFolderTree()
    ensureFolder(self.Folder)
    ensureFolder(self:GetSettingsPath())
end

function SaveManager:SetIgnoreIndexes(list)
    for _, idx in ipairs(list or {}) do
        self.Ignore[idx] = true
    end
end

function SaveManager:IgnoreThemeSettings()
    self:SetIgnoreIndexes({
        "BackgroundColor",
        "MainColor",
        "AccentColor",
        "OutlineColor",
        "FontColor",
        "ThemeManager_ThemeList",
        "ThemeManager_CustomThemeList",
        "ThemeManager_CustomThemeName",
        "ThemeManager_GlassMode",
        "ThemeManager_DPIScale",
        "ThemeManager_Sounds",
        "ThemeManager_BgImage",
        "ThemeManager_BgOpacity",
        "ThemeManager_AnimStyle",
        "ThemeManager_PerfMode",
        "ThemeManager_Density",
        "ThemeManager_StreamerMode",
        "ThemeManager_SoundVolume",
        "SaveManager_ConfigName",
        "SaveManager_ConfigList",
    })
end

function SaveManager:Serialize()
    assert(self.Library, "SaveManager:SetLibrary(Library) must be called first.")
    local data = { objects = {} }

    for idx, toggle in pairs(self.Library.Toggles) do
        if not self.Ignore[idx] and self.Parser[toggle.Type] then
            table.insert(data.objects, self.Parser[toggle.Type].Save(idx, toggle))
        end
    end
    for idx, option in pairs(self.Library.Options) do
        if not self.Ignore[idx] and self.Parser[option.Type] then
            table.insert(data.objects, self.Parser[option.Type].Save(idx, option))
        end
    end

    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, data)
    if ok then return encoded end
    return nil
end

function SaveManager:Deserialize(jsonStr)
    assert(self.Library, "SaveManager:SetLibrary(Library) must be called first.")
    local ok, decoded = pcall(HttpService.JSONDecode, HttpService, jsonStr)
    if not ok or type(decoded) ~= "table" or type(decoded.objects) ~= "table" then
        return false, "Invalid JSON config format"
    end

    for _, item in ipairs(decoded.objects) do
        local parser = self.Parser[item.type]
        if parser and not self.Ignore[item.idx] then
            task.spawn(parser.Load, item.idx, item, self.Library)
        end
    end
    return true
end

function SaveManager:Save(name)
    if not name or tostring(name):gsub("%s+", "") == "" then
        return false, "Config name cannot be empty"
    end
    if type(writefile) ~= "function" then
        return false, "Filesystem write not supported in this environment"
    end
    self:BuildFolderTree()
    local encoded = self:Serialize()
    if not encoded then
        return false, "Failed to serialize config"
    end
    local path = self:GetSettingsPath() .. "/" .. tostring(name) .. ".json"
    local ok = pcall(writefile, path, encoded)
    return ok, ok and nil or "Failed to write file"
end

function SaveManager:Load(name)
    if not name or tostring(name) == "" then
        return false, "No config selected"
    end
    if type(isfile) ~= "function" or type(readfile) ~= "function" then
        return false, "Filesystem read not supported in this environment"
    end
    local path = self:GetSettingsPath() .. "/" .. tostring(name) .. ".json"
    local okExists, exists = pcall(isfile, path)
    if not (okExists and exists) then
        return false, "Config file does not exist"
    end
    local okRead, raw = pcall(readfile, path)
    if not okRead or not raw then
        return false, "Failed to read config file"
    end
    return self:Deserialize(raw)
end

function SaveManager:Delete(name)
    if not name or type(delfile) ~= "function" then
        return false, "Delete unavailable"
    end
    local path = self:GetSettingsPath() .. "/" .. tostring(name) .. ".json"
    if type(isfile) == "function" and isfile(path) then
        local ok = pcall(delfile, path)
        return ok
    end
    return false, "File not found"
end

function SaveManager:RefreshConfigList()
    local list = {}
    if type(listfiles) ~= "function" then return list end
    self:BuildFolderTree()
    local ok, files = pcall(listfiles, self:GetSettingsPath())
    if not ok or type(files) ~= "table" then return list end
    for _, file in ipairs(files) do
        local name = file:match("([^/\\]+)%.json$")
        if name then
            table.insert(list, name)
        end
    end
    table.sort(list)
    return list
end

function SaveManager:SaveAutoloadConfig(name)
    if type(writefile) ~= "function" then return false end
    self:BuildFolderTree()
    local path = self:GetSettingsPath() .. "/autoload.txt"
    return pcall(writefile, path, tostring(name or ""))
end

function SaveManager:LoadAutoloadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
    local path = self:GetSettingsPath() .. "/autoload.txt"
    local okExists, exists = pcall(isfile, path)
    if okExists and exists then
        local okRead, name = pcall(readfile, path)
        if okRead and name and name ~= "" then
            name = name:gsub("%s+$", "")
            local ok = self:Load(name)
            if ok and self.Library then
                self.Library:Notify({
                    Title = "SaveManager",
                    Description = "Auto-loaded config: " .. name,
                    Type = "Info",
                    Time = 3,
                })
            end
            return ok
        end
    end
    return false
end

function SaveManager:BuildConfigSection(tab)
    assert(self.Library, "SaveManager:SetLibrary(Library) must be called first.")
    local lib = self.Library
    local box = tab:AddRightGroupbox("Configuration", "save")

    local nameInput = box:AddInput("SaveManager_ConfigName", {
        Text = "Config Name",
        Placeholder = "e.g. default",
    })

    local listDrop = box:AddDropdown("SaveManager_ConfigList", {
        Text = "Saved Configs",
        Values = self:RefreshConfigList(),
        AllowNull = true,
    })

    box:AddButton("Create Config", function()
        local name = nameInput.Value:gsub("[^%w%-%_ ]", "")
        local ok, err = self:Save(name)
        if ok then
            listDrop:SetValues(self:RefreshConfigList())
            listDrop:SetValue(name)
            lib:Notify({ Title = "SaveManager", Description = "Created config: " .. name, Type = "Success", Time = 3 })
        else
            lib:Notify({ Title = "SaveManager", Description = tostring(err), Type = "Error", Time = 3 })
        end
    end):AddButton("Load Config", function()
        local name = listDrop.Value
        local ok, err = self:Load(name)
        if ok then
            lib:Notify({ Title = "SaveManager", Description = "Loaded config: " .. tostring(name), Type = "Success", Time = 3 })
        else
            lib:Notify({ Title = "SaveManager", Description = tostring(err), Type = "Error", Time = 3 })
        end
    end)

    box:AddButton("Overwrite", function()
        local name = listDrop.Value
        local ok, err = self:Save(name)
        if ok then
            lib:Notify({ Title = "SaveManager", Description = "Overwrote config: " .. tostring(name), Type = "Success", Time = 3 })
        else
            lib:Notify({ Title = "SaveManager", Description = tostring(err), Type = "Error", Time = 3 })
        end
    end):AddButton({
        Text = "Delete",
        Risky = true,
        DoubleClick = true,
        Func = function()
            local name = listDrop.Value
            local ok = self:Delete(name)
            if ok then
                listDrop:SetValues(self:RefreshConfigList())
                lib:Notify({ Title = "SaveManager", Description = "Deleted config: " .. tostring(name), Type = "Info", Time = 3 })
            end
        end,
    })

    box:AddButton("Refresh List", function()
        listDrop:SetValues(self:RefreshConfigList())
    end):AddButton("Set Autoload", function()
        local name = listDrop.Value
        if name and self:SaveAutoloadConfig(name) then
            lib:Notify({ Title = "SaveManager", Description = "Autoload set to: " .. tostring(name), Type = "Success", Time = 3 })
        end
    end)

    box:AddDivider("Clipboard Share")

    box:AddButton("Export JSON", function()
        local raw = self:Serialize()
        if raw and lib.Services and lib.Services.CopyToClipboard(raw) then
            lib:Notify({ Title = "SaveManager", Description = "Config JSON copied to clipboard!", Type = "Success", Time = 3 })
        else
            lib:Notify({ Title = "SaveManager", Description = "Clipboard copy not available.", Type = "Warning", Time = 3 })
        end
    end):AddButton("Import JSON", function()
        local raw = lib.Services and lib.Services.ReadClipboard()
        if raw and raw ~= "" then
            local ok, err = self:Deserialize(raw)
            if ok then
                lib:Notify({ Title = "SaveManager", Description = "Imported config from clipboard!", Type = "Success", Time = 3 })
            else
                lib:Notify({ Title = "SaveManager", Description = tostring(err), Type = "Error", Time = 3 })
            end
        else
            lib:Notify({ Title = "SaveManager", Description = "Clipboard is empty or unreadable.", Type = "Warning", Time = 3 })
        end
    end)

    return box
end

return SaveManager
