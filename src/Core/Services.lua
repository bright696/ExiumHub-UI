-- ExiumHub UI Library | Core/Services.lua
-- Safe Roblox services, environment helpers, and ScreenGui container management

local Services = {}

local cloneref = (type(cloneref) == "function") and cloneref or function(inst)
    return inst
end

local function getService(name)
    local ok, svc = pcall(function()
        return cloneref(game:GetService(name))
    end)
    if ok and svc then
        return svc
    end
    return game:GetService(name)
end

Services.Players = getService("Players")
Services.TweenService = getService("TweenService")
Services.UserInputService = getService("UserInputService")
Services.RunService = getService("RunService")
Services.HttpService = getService("HttpService")
Services.CoreGui = getService("CoreGui")
Services.Lighting = getService("Lighting")
Services.SoundService = getService("SoundService")
Services.TextService = getService("TextService")
Services.GuiService = getService("GuiService")
Services.Teams = getService("Teams")
Services.Workspace = getService("Workspace")

Services.LocalPlayer = Services.Players.LocalPlayer

function Services.GetGuiParent()
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then
            return hui
        end
    end
    local okCore = pcall(function()
        local _ = Services.CoreGui.Name
    end)
    if okCore and Services.CoreGui then
        return Services.CoreGui
    end
    local lp = Services.Players.LocalPlayer
    if lp then
        return lp:WaitForChild("PlayerGui")
    end
    return Services.CoreGui
end

function Services.ProtectGui(gui)
    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, gui)
    elseif type(protectgui) == "function" then
        pcall(protectgui, gui)
    end
    return gui
end

function Services.CopyToClipboard(text)
    local str = tostring(text or "")
    if type(setclipboard) == "function" then
        return pcall(setclipboard, str)
    elseif type(toclipboard) == "function" then
        return pcall(toclipboard, str)
    elseif type(Clipboard) == "table" and type(Clipboard.set) == "function" then
        return pcall(Clipboard.set, str)
    end
    return false
end

function Services.ReadClipboard()
    if type(getclipboard) == "function" then
        local ok, res = pcall(getclipboard)
        if ok and type(res) == "string" then
            return res
        end
    end
    return nil
end

-- Safe filesystem capability wrappers
Services.FS = {
    CanWrite = (type(writefile) == "function"),
    CanRead = (type(readfile) == "function" and type(isfile) == "function"),
    CanList = (type(listfiles) == "function"),
    CanDelete = (type(delfile) == "function"),
    CanFolder = (type(isfolder) == "function" and type(makefolder) == "function"),
}

function Services.FS.EnsureFolder(path)
    if not Services.FS.CanFolder then return false end
    local parts = string.split(path, "/")
    local current = ""
    for _, part in ipairs(parts) do
        if part ~= "" then
            current = (current == "") and part or (current .. "/" .. part)
            local ok, exists = pcall(isfolder, current)
            if not (ok and exists) then
                pcall(makefolder, current)
            end
        end
    end
    return true
end

function Services.FS.Write(path, content)
    if not Services.FS.CanWrite then return false end
    local ok = pcall(writefile, path, tostring(content))
    return ok
end

function Services.FS.Read(path)
    if not Services.FS.CanRead then return nil end
    local okExists, exists = pcall(isfile, path)
    if not (okExists and exists) then return nil end
    local ok, data = pcall(readfile, path)
    if ok then return data end
    return nil
end

function Services.FS.Delete(path)
    if not Services.FS.CanDelete then return false end
    local okExists, exists = pcall(isfile, path)
    if okExists and exists then
        return pcall(delfile, path)
    end
    return false
end

function Services.FS.List(path)
    if not Services.FS.CanList then return {} end
    local ok, files = pcall(listfiles, path)
    if ok and type(files) == "table" then
        return files
    end
    return {}
end

return Services
