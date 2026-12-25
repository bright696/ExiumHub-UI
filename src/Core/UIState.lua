-- ExiumHub UI Library | Core/UIState.lua
-- Automatic debounced persistence for Window layout, Sidebar, Language, Animation, Background, Favorites & Widgets

local Services = __exium_require("Core/Services")
local HttpService = Services.HttpService

local UIState = {
    File = "ExiumHub/ui_state.json",
    Data = {},
    _loaded = false,
    _saveScheduled = false,
}

function UIState.Load()
    if UIState._loaded then return UIState.Data end
    UIState._loaded = true
    local raw = Services.FS.Read(UIState.File)
    if type(raw) == "string" and raw ~= "" then
        local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
        if ok and type(decoded) == "table" then
            UIState.Data = decoded
        end
    end
    return UIState.Data
end

function UIState.Get(key, defaultVal)
    local d = UIState.Load()
    if d[key] ~= nil then
        return d[key]
    end
    return defaultVal
end

function UIState.Set(key, value)
    local d = UIState.Load()
    d[key] = value
    UIState.ScheduleSave()
end

function UIState.SaveNow()
    if not Services.FS.CanWrite then return false end
    Services.FS.EnsureFolder("ExiumHub")
    local ok, encoded = pcall(HttpService.JSONEncode, HttpService, UIState.Data)
    if ok and encoded then
        return Services.FS.Write(UIState.File, encoded)
    end
    return false
end

function UIState.ScheduleSave()
    if UIState._saveScheduled then return end
    UIState._saveScheduled = true
    task.delay(0.45, function()
        UIState._saveScheduled = false
        UIState.SaveNow()
    end)
end

function UIState.Reset()
    UIState.Data = {}
    Services.FS.Delete(UIState.File)
end

return UIState
