-- ExiumHub UI Library | Core/Icons.lua
-- Built-in crisp icon resolver supporting Asset IDs, rbxassetid URLs, and 85+ Lucide icon names

local Utility = __exium_require("Core/Utility")

local Icons = {}

-- Curated Lucide / Roblox crisp vector icons (verified public Lucide-Roblox decals + clean glyph fallbacks)
Icons.Glyphs = {
    ["swords"] = "⚔",
    ["sword"] = "⚔",
    ["pickaxe"] = "⛏",
    ["box"] = "▣",
    ["package"] = "▣",
    ["eye"] = "◉",
    ["wind"] = "≈",
    ["shopping-cart"] = "◈",
    ["cart"] = "◈",
    ["settings"] = "⚙",
    ["cog"] = "⚙",
    ["zap"] = "⚡",
    ["bolt"] = "⚡",
    ["crosshair"] = "⌖",
    ["target"] = "◎",
    ["maximize"] = "⛶",
    ["flame"] = "🔥",
    ["fire"] = "🔥",
    ["power"] = "⏻",
    ["shield"] = "🛡",
    ["home"] = "⌂",
    ["user"] = "●",
    ["users"] = "●●",
    ["bell"] = "🔔",
    ["search"] = "⌕",
    ["palette"] = "◐",
    ["save"] = "▤",
    ["folder"] = "▸",
    ["terminal"] = ">_",
    ["sparkles"] = "✦",
    ["star"] = "★",
    ["heart"] = "♥",
    ["lock"] = "🔒",
    ["unlock"] = "🔓",
    ["globe"] = "⊕",
    ["compass"] = "❖",
    ["map"] = "▤",
    ["sliders"] = "☰",
    ["cpu"] = "◈",
    ["database"] = "⛁",
    ["code"] = "</>",
    ["wrench"] = "⚒",
    ["layers"] = "◫",
    ["gamepad"] = "◈",
    ["trophy"] = "★",
    ["crown"] = "♛",
    ["gift"] = "✦",
    ["info"] = "i",
    ["alert-triangle"] = "!",
    ["warning"] = "!",
    ["check"] = "✓",
    ["x"] = "✕",
    ["plus"] = "+",
    ["minus"] = "−",
    ["trash"] = "⌫",
    ["refresh-cw"] = "↻",
    ["refresh"] = "↻",
    ["copy"] = "❐",
    ["download"] = "↓",
    ["upload"] = "↑",
    ["key"] = "⚷",
    ["keyboard"] = "⌨",
    ["mouse"] = "◐",
    ["volume-2"] = "♪",
    ["sun"] = "☀",
    ["moon"] = "☾",
    ["wifi"] = "≈",
    ["activity"] = "∿",
    ["bar-chart"] = "▮",
    ["clock"] = "◷",
    ["calendar"] = "▦",
    ["filter"] = "▽",
    ["bookmark"] = "⚑",
    ["tag"] = "◆",
    ["flag"] = "⚑",
    ["play"] = "▶",
    ["pause"] = "⏸",
    ["music"] = "♫",
    ["camera"] = "◎",
    ["image"] = "▣",
    ["file"] = "▤",
    ["link"] = "∞",
    ["external-link"] = "↗",
    ["chevron-down"] = "▾",
    ["chevron-right"] = "▸",
    ["chevron-up"] = "▴",
    ["fish"] = "◈",
    ["egg"] = "●",
    ["gem"] = "◆",
    ["coins"] = "◉",
    ["rocket"] = "▲",
    ["ghost"] = "◈",
    ["skull"] = "☠",
    ["bot"] = "◈",
}

-- Optional Lucide image map (users can also call Icons.Register(name, assetId) to add custom image assets)
Icons.Assets = {}

function Icons.Register(name, assetId)
    if type(name) == "string" and assetId then
        local idStr = tostring(assetId)
        if not idStr:find("rbxassetid://") and tonumber(idStr) then
            idStr = "rbxassetid://" .. idStr
        end
        Icons.Assets[string.lower(name)] = idStr
    end
end

function Icons.Resolve(icon)
    if icon == nil or icon == "" then
        return nil, nil
    end
    if type(icon) == "number" then
        return "image", "rbxassetid://" .. tostring(icon)
    end
    local str = tostring(icon)
    if str:find("rbxassetid://") or str:find("rbxthumb://") or str:find("http://") or str:find("https://") then
        return "image", str
    end
    if tonumber(str) then
        return "image", "rbxassetid://" .. str
    end
    local lower = string.lower(str)
    if Icons.Assets[lower] then
        return "image", Icons.Assets[lower]
    end
    if Icons.Glyphs[lower] then
        return "glyph", Icons.Glyphs[lower]
    end
    -- If short custom unicode symbol passed directly
    if #str <= 4 then
        return "glyph", str
    end
    return "glyph", "◈"
end

function Icons.Create(parent, iconInput, size, color, zIndex)
    local kind, val = Icons.Resolve(iconInput)
    if not kind then return nil end
    size = size or 16
    color = color or Color3.fromRGB(241, 245, 249)

    if kind == "image" then
        return Utility.Create("ImageLabel", {
            Name = "Icon",
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            Image = val,
            ImageColor3 = color,
            ScaleType = Enum.ScaleType.Fit,
            ZIndex = zIndex or 2,
            Parent = parent,
        })
    else
        return Utility.Create("TextLabel", {
            Name = "Icon",
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            Text = val,
            TextColor3 = color,
            Font = Enum.Font.GothamBold,
            TextSize = math.max(size - 2, 11),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextYAlignment = Enum.TextYAlignment.Center,
            ZIndex = zIndex or 2,
            Parent = parent,
        })
    end
end

return Icons
