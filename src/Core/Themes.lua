-- ExiumHub UI Library | Core/Themes.lua
-- Signature ExiumHub brand palettes + 11 built-in themes + live reactive theme registry

local Utility = __exium_require("Core/Utility")

local Themes = {}

Themes.BuiltIn = {
    ["Exium"] = {
        Background = Color3.fromRGB(9, 11, 16),        -- #090b10
        Surface = Color3.fromRGB(16, 19, 28),          -- #10131c
        SurfaceElevated = Color3.fromRGB(22, 26, 38),  -- #161a26
        SurfaceHover = Color3.fromRGB(30, 36, 52),
        InputBackground = Color3.fromRGB(13, 16, 24),
        Border = Color3.fromRGB(44, 52, 72),
        BorderStrong = Color3.fromRGB(99, 102, 241),
        Accent = Color3.fromRGB(99, 102, 241),         -- #6366f1 Indigo
        AccentSecondary = Color3.fromRGB(59, 130, 246),-- #3b82f6 Blue
        Text = Color3.fromRGB(241, 245, 249),          -- #f1f5f9
        TextMuted = Color3.fromRGB(148, 163, 184),     -- #94a3b8
        TextDim = Color3.fromRGB(100, 116, 139),       -- #64748b
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(56, 189, 248),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Exium Liquid Glass"] = {
        Background = Color3.fromRGB(12, 16, 26),
        Surface = Color3.fromRGB(18, 24, 38),
        SurfaceElevated = Color3.fromRGB(24, 31, 48),
        SurfaceHover = Color3.fromRGB(36, 46, 70),
        InputBackground = Color3.fromRGB(14, 19, 30),
        Border = Color3.fromRGB(120, 145, 190),
        BorderStrong = Color3.fromRGB(129, 140, 248),
        Accent = Color3.fromRGB(99, 102, 241),
        AccentSecondary = Color3.fromRGB(56, 189, 248),
        Text = Color3.fromRGB(248, 250, 252),
        TextMuted = Color3.fromRGB(186, 200, 224),
        TextDim = Color3.fromRGB(132, 148, 178),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(251, 113, 133),
        Info = Color3.fromRGB(56, 189, 248),
        Glass = true,
        WindowTransparency = 0.22,
        CardTransparency = 0.28,
    },
    ["Midnight"] = {
        Background = Color3.fromRGB(8, 12, 22),
        Surface = Color3.fromRGB(13, 19, 34),
        SurfaceElevated = Color3.fromRGB(19, 28, 48),
        SurfaceHover = Color3.fromRGB(27, 40, 68),
        InputBackground = Color3.fromRGB(10, 15, 28),
        Border = Color3.fromRGB(38, 56, 88),
        BorderStrong = Color3.fromRGB(56, 189, 248),
        Accent = Color3.fromRGB(14, 165, 233),
        AccentSecondary = Color3.fromRGB(59, 130, 246),
        Text = Color3.fromRGB(240, 249, 255),
        TextMuted = Color3.fromRGB(148, 163, 184),
        TextDim = Color3.fromRGB(100, 116, 139),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(56, 189, 248),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Crimson"] = {
        Background = Color3.fromRGB(12, 9, 12),
        Surface = Color3.fromRGB(20, 14, 18),
        SurfaceElevated = Color3.fromRGB(28, 19, 24),
        SurfaceHover = Color3.fromRGB(40, 26, 33),
        InputBackground = Color3.fromRGB(16, 11, 14),
        Border = Color3.fromRGB(64, 38, 48),
        BorderStrong = Color3.fromRGB(244, 63, 94),
        Accent = Color3.fromRGB(225, 29, 72),
        AccentSecondary = Color3.fromRGB(244, 63, 94),
        Text = Color3.fromRGB(250, 245, 247),
        TextMuted = Color3.fromRGB(178, 148, 158),
        TextDim = Color3.fromRGB(126, 98, 108),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(251, 113, 133),
        Info = Color3.fromRGB(56, 189, 248),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Emerald"] = {
        Background = Color3.fromRGB(8, 14, 13),
        Surface = Color3.fromRGB(13, 22, 20),
        SurfaceElevated = Color3.fromRGB(18, 30, 27),
        SurfaceHover = Color3.fromRGB(25, 42, 38),
        InputBackground = Color3.fromRGB(10, 18, 16),
        Border = Color3.fromRGB(36, 62, 55),
        BorderStrong = Color3.fromRGB(16, 185, 129),
        Accent = Color3.fromRGB(16, 185, 129),
        AccentSecondary = Color3.fromRGB(20, 184, 166),
        Text = Color3.fromRGB(236, 253, 245),
        TextMuted = Color3.fromRGB(148, 184, 174),
        TextDim = Color3.fromRGB(94, 130, 120),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(45, 212, 191),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Amethyst"] = {
        Background = Color3.fromRGB(12, 9, 18),
        Surface = Color3.fromRGB(19, 14, 28),
        SurfaceElevated = Color3.fromRGB(26, 20, 39),
        SurfaceHover = Color3.fromRGB(38, 29, 56),
        InputBackground = Color3.fromRGB(15, 11, 23),
        Border = Color3.fromRGB(58, 44, 84),
        BorderStrong = Color3.fromRGB(168, 85, 247),
        Accent = Color3.fromRGB(139, 92, 246),
        AccentSecondary = Color3.fromRGB(192, 132, 252),
        Text = Color3.fromRGB(245, 243, 255),
        TextMuted = Color3.fromRGB(168, 156, 196),
        TextDim = Color3.fromRGB(118, 106, 146),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(129, 140, 248),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Sunset"] = {
        Background = Color3.fromRGB(16, 11, 10),
        Surface = Color3.fromRGB(24, 17, 15),
        SurfaceElevated = Color3.fromRGB(33, 24, 21),
        SurfaceHover = Color3.fromRGB(46, 33, 29),
        InputBackground = Color3.fromRGB(20, 14, 12),
        Border = Color3.fromRGB(72, 50, 42),
        BorderStrong = Color3.fromRGB(249, 115, 22),
        Accent = Color3.fromRGB(249, 115, 22),
        AccentSecondary = Color3.fromRGB(244, 63, 94),
        Text = Color3.fromRGB(255, 247, 237),
        TextMuted = Color3.fromRGB(196, 166, 152),
        TextDim = Color3.fromRGB(140, 112, 100),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(251, 146, 60),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Monochrome"] = {
        Background = Color3.fromRGB(9, 9, 11),
        Surface = Color3.fromRGB(16, 16, 19),
        SurfaceElevated = Color3.fromRGB(24, 24, 27),
        SurfaceHover = Color3.fromRGB(36, 36, 41),
        InputBackground = Color3.fromRGB(13, 13, 16),
        Border = Color3.fromRGB(48, 48, 54),
        BorderStrong = Color3.fromRGB(228, 228, 231),
        Accent = Color3.fromRGB(244, 244, 245),
        AccentSecondary = Color3.fromRGB(161, 161, 170),
        Text = Color3.fromRGB(250, 250, 250),
        TextMuted = Color3.fromRGB(161, 161, 170),
        TextDim = Color3.fromRGB(113, 113, 122),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(245, 158, 11),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(161, 161, 170),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Nord"] = {
        Background = Color3.fromRGB(36, 41, 51),
        Surface = Color3.fromRGB(46, 52, 64),
        SurfaceElevated = Color3.fromRGB(59, 66, 82),
        SurfaceHover = Color3.fromRGB(67, 76, 94),
        InputBackground = Color3.fromRGB(40, 46, 57),
        Border = Color3.fromRGB(76, 86, 106),
        BorderStrong = Color3.fromRGB(136, 192, 208),
        Accent = Color3.fromRGB(136, 192, 208),
        AccentSecondary = Color3.fromRGB(129, 161, 193),
        Text = Color3.fromRGB(236, 239, 244),
        TextMuted = Color3.fromRGB(216, 222, 233),
        TextDim = Color3.fromRGB(146, 158, 180),
        Success = Color3.fromRGB(163, 190, 140),
        Warning = Color3.fromRGB(235, 203, 139),
        Danger = Color3.fromRGB(191, 97, 106),
        Info = Color3.fromRGB(136, 192, 208),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Catppuccin"] = {
        Background = Color3.fromRGB(17, 17, 27),
        Surface = Color3.fromRGB(24, 24, 37),
        SurfaceElevated = Color3.fromRGB(30, 30, 46),
        SurfaceHover = Color3.fromRGB(49, 50, 68),
        InputBackground = Color3.fromRGB(20, 20, 32),
        Border = Color3.fromRGB(69, 71, 90),
        BorderStrong = Color3.fromRGB(203, 166, 247),
        Accent = Color3.fromRGB(203, 166, 247),
        AccentSecondary = Color3.fromRGB(137, 180, 250),
        Text = Color3.fromRGB(205, 214, 244),
        TextMuted = Color3.fromRGB(166, 173, 200),
        TextDim = Color3.fromRGB(127, 132, 156),
        Success = Color3.fromRGB(166, 227, 161),
        Warning = Color3.fromRGB(249, 226, 175),
        Danger = Color3.fromRGB(243, 139, 168),
        Info = Color3.fromRGB(137, 220, 235),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Light"] = {
        Background = Color3.fromRGB(241, 245, 249),
        Surface = Color3.fromRGB(248, 250, 252),
        SurfaceElevated = Color3.fromRGB(255, 255, 255),
        SurfaceHover = Color3.fromRGB(226, 232, 240),
        InputBackground = Color3.fromRGB(241, 245, 249),
        Border = Color3.fromRGB(203, 213, 225),
        BorderStrong = Color3.fromRGB(99, 102, 241),
        Accent = Color3.fromRGB(79, 70, 229),
        AccentSecondary = Color3.fromRGB(37, 99, 235),
        Text = Color3.fromRGB(15, 23, 42),
        TextMuted = Color3.fromRGB(71, 85, 105),
        TextDim = Color3.fromRGB(100, 116, 139),
        Success = Color3.fromRGB(16, 185, 129),
        Warning = Color3.fromRGB(217, 119, 6),
        Danger = Color3.fromRGB(225, 29, 72),
        Info = Color3.fromRGB(2, 132, 199),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Cyberpunk"] = {
        Background = Color3.fromRGB(11, 8, 20),
        Surface = Color3.fromRGB(18, 13, 32),
        SurfaceElevated = Color3.fromRGB(26, 19, 46),
        SurfaceHover = Color3.fromRGB(38, 28, 66),
        InputBackground = Color3.fromRGB(14, 10, 26),
        Border = Color3.fromRGB(70, 48, 112),
        BorderStrong = Color3.fromRGB(250, 204, 21),
        Accent = Color3.fromRGB(236, 72, 153),
        AccentSecondary = Color3.fromRGB(34, 211, 238),
        Text = Color3.fromRGB(250, 248, 255),
        TextMuted = Color3.fromRGB(186, 174, 214),
        TextDim = Color3.fromRGB(128, 114, 162),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(250, 204, 21),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(34, 211, 238),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Sakura"] = {
        Background = Color3.fromRGB(18, 12, 18),
        Surface = Color3.fromRGB(26, 18, 26),
        SurfaceElevated = Color3.fromRGB(36, 25, 36),
        SurfaceHover = Color3.fromRGB(50, 34, 50),
        InputBackground = Color3.fromRGB(22, 15, 22),
        Border = Color3.fromRGB(82, 54, 78),
        BorderStrong = Color3.fromRGB(244, 114, 182),
        Accent = Color3.fromRGB(244, 114, 182),
        AccentSecondary = Color3.fromRGB(251, 113, 133),
        Text = Color3.fromRGB(253, 242, 248),
        TextMuted = Color3.fromRGB(212, 172, 194),
        TextDim = Color3.fromRGB(154, 116, 138),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(251, 113, 133),
        Info = Color3.fromRGB(249, 168, 212),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Tokyo Night"] = {
        Background = Color3.fromRGB(22, 22, 30),
        Surface = Color3.fromRGB(26, 27, 38),
        SurfaceElevated = Color3.fromRGB(36, 40, 59),
        SurfaceHover = Color3.fromRGB(48, 54, 79),
        InputBackground = Color3.fromRGB(20, 21, 30),
        Border = Color3.fromRGB(65, 72, 104),
        BorderStrong = Color3.fromRGB(122, 162, 247),
        Accent = Color3.fromRGB(122, 162, 247),
        AccentSecondary = Color3.fromRGB(187, 154, 247),
        Text = Color3.fromRGB(192, 202, 245),
        TextMuted = Color3.fromRGB(154, 165, 206),
        TextDim = Color3.fromRGB(86, 95, 137),
        Success = Color3.fromRGB(158, 206, 106),
        Warning = Color3.fromRGB(224, 175, 104),
        Danger = Color3.fromRGB(247, 118, 142),
        Info = Color3.fromRGB(125, 207, 255),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Dracula"] = {
        Background = Color3.fromRGB(30, 31, 41),
        Surface = Color3.fromRGB(40, 42, 54),
        SurfaceElevated = Color3.fromRGB(50, 53, 68),
        SurfaceHover = Color3.fromRGB(68, 71, 90),
        InputBackground = Color3.fromRGB(33, 34, 44),
        Border = Color3.fromRGB(80, 84, 108),
        BorderStrong = Color3.fromRGB(189, 147, 249),
        Accent = Color3.fromRGB(189, 147, 249),
        AccentSecondary = Color3.fromRGB(255, 121, 198),
        Text = Color3.fromRGB(248, 248, 242),
        TextMuted = Color3.fromRGB(188, 194, 218),
        TextDim = Color3.fromRGB(120, 130, 164),
        Success = Color3.fromRGB(80, 250, 123),
        Warning = Color3.fromRGB(241, 250, 140),
        Danger = Color3.fromRGB(255, 85, 85),
        Info = Color3.fromRGB(139, 233, 253),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Obsidian Gold"] = {
        Background = Color3.fromRGB(9, 9, 10),
        Surface = Color3.fromRGB(16, 15, 14),
        SurfaceElevated = Color3.fromRGB(24, 22, 19),
        SurfaceHover = Color3.fromRGB(36, 33, 27),
        InputBackground = Color3.fromRGB(13, 12, 11),
        Border = Color3.fromRGB(66, 56, 36),
        BorderStrong = Color3.fromRGB(245, 158, 11),
        Accent = Color3.fromRGB(245, 158, 11),
        AccentSecondary = Color3.fromRGB(251, 191, 36),
        Text = Color3.fromRGB(254, 249, 238),
        TextMuted = Color3.fromRGB(196, 182, 152),
        TextDim = Color3.fromRGB(136, 122, 96),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(244, 63, 94),
        Info = Color3.fromRGB(252, 211, 77),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Solarized Dark"] = {
        Background = Color3.fromRGB(0, 35, 45),
        Surface = Color3.fromRGB(0, 43, 54),
        SurfaceElevated = Color3.fromRGB(7, 54, 66),
        SurfaceHover = Color3.fromRGB(16, 72, 86),
        InputBackground = Color3.fromRGB(0, 38, 48),
        Border = Color3.fromRGB(30, 88, 102),
        BorderStrong = Color3.fromRGB(42, 161, 152),
        Accent = Color3.fromRGB(42, 161, 152),
        AccentSecondary = Color3.fromRGB(38, 139, 210),
        Text = Color3.fromRGB(238, 232, 213),
        TextMuted = Color3.fromRGB(147, 161, 161),
        TextDim = Color3.fromRGB(101, 123, 131),
        Success = Color3.fromRGB(133, 153, 0),
        Warning = Color3.fromRGB(181, 137, 0),
        Danger = Color3.fromRGB(220, 50, 47),
        Info = Color3.fromRGB(38, 139, 210),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Oceanic Glass"] = {
        Background = Color3.fromRGB(8, 20, 28),
        Surface = Color3.fromRGB(12, 30, 42),
        SurfaceElevated = Color3.fromRGB(18, 40, 54),
        SurfaceHover = Color3.fromRGB(26, 56, 74),
        InputBackground = Color3.fromRGB(10, 24, 34),
        Border = Color3.fromRGB(92, 168, 198),
        BorderStrong = Color3.fromRGB(34, 211, 238),
        Accent = Color3.fromRGB(6, 182, 212),
        AccentSecondary = Color3.fromRGB(59, 130, 246),
        Text = Color3.fromRGB(240, 253, 255),
        TextMuted = Color3.fromRGB(172, 212, 224),
        TextDim = Color3.fromRGB(118, 160, 176),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(251, 113, 133),
        Info = Color3.fromRGB(56, 189, 248),
        Glass = true,
        WindowTransparency = 0.22,
        CardTransparency = 0.28,
    },
    ["Rose Glass"] = {
        Background = Color3.fromRGB(22, 12, 18),
        Surface = Color3.fromRGB(32, 18, 26),
        SurfaceElevated = Color3.fromRGB(44, 24, 36),
        SurfaceHover = Color3.fromRGB(60, 34, 48),
        InputBackground = Color3.fromRGB(26, 14, 21),
        Border = Color3.fromRGB(190, 120, 152),
        BorderStrong = Color3.fromRGB(244, 114, 182),
        Accent = Color3.fromRGB(236, 72, 153),
        AccentSecondary = Color3.fromRGB(168, 85, 247),
        Text = Color3.fromRGB(255, 245, 250),
        TextMuted = Color3.fromRGB(220, 182, 200),
        TextDim = Color3.fromRGB(168, 126, 148),
        Success = Color3.fromRGB(52, 211, 153),
        Warning = Color3.fromRGB(251, 191, 36),
        Danger = Color3.fromRGB(251, 113, 133),
        Info = Color3.fromRGB(244, 114, 182),
        Glass = true,
        WindowTransparency = 0.22,
        CardTransparency = 0.28,
    },
    ["Forest"] = {
        Background = Color3.fromRGB(10, 16, 12),
        Surface = Color3.fromRGB(16, 25, 19),
        SurfaceElevated = Color3.fromRGB(22, 34, 26),
        SurfaceHover = Color3.fromRGB(32, 48, 37),
        InputBackground = Color3.fromRGB(13, 20, 15),
        Border = Color3.fromRGB(46, 74, 54),
        BorderStrong = Color3.fromRGB(74, 222, 128),
        Accent = Color3.fromRGB(34, 197, 94),
        AccentSecondary = Color3.fromRGB(16, 185, 129),
        Text = Color3.fromRGB(240, 253, 244),
        TextMuted = Color3.fromRGB(162, 196, 172),
        TextDim = Color3.fromRGB(104, 138, 114),
        Success = Color3.fromRGB(74, 222, 128),
        Warning = Color3.fromRGB(250, 204, 21),
        Danger = Color3.fromRGB(248, 113, 113),
        Info = Color3.fromRGB(52, 211, 153),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
    ["Mint Light"] = {
        Background = Color3.fromRGB(236, 248, 244),
        Surface = Color3.fromRGB(245, 252, 250),
        SurfaceElevated = Color3.fromRGB(255, 255, 255),
        SurfaceHover = Color3.fromRGB(218, 240, 232),
        InputBackground = Color3.fromRGB(236, 248, 244),
        Border = Color3.fromRGB(184, 218, 206),
        BorderStrong = Color3.fromRGB(16, 185, 129),
        Accent = Color3.fromRGB(16, 185, 129),
        AccentSecondary = Color3.fromRGB(14, 165, 233),
        Text = Color3.fromRGB(15, 36, 30),
        TextMuted = Color3.fromRGB(64, 96, 86),
        TextDim = Color3.fromRGB(100, 132, 122),
        Success = Color3.fromRGB(16, 185, 129),
        Warning = Color3.fromRGB(217, 119, 6),
        Danger = Color3.fromRGB(225, 29, 72),
        Info = Color3.fromRGB(2, 132, 199),
        Glass = false,
        WindowTransparency = 0,
        CardTransparency = 0,
    },
}

-- Active theme state (mutable copy of "Exium")
Themes.CurrentName = "Exium"
Themes.Current = {}
for k, v in pairs(Themes.BuiltIn["Exium"]) do
    Themes.Current[k] = v
end

Themes.Font = Enum.Font.GothamMedium
Themes.FontBold = Enum.Font.GothamBold
Themes.FontMono = Enum.Font.Code

-- Registry of { instance, propMap = { BackgroundColor3 = "Surface", ... } }
Themes._registry = {}
Themes._callbacks = {}
Themes.OnThemeChanged = Utility.Signal.new()

function Themes.GetColor(token)
    if typeof(token) == "Color3" then
        return token
    end
    local val = Themes.Current[token]
    if val ~= nil then
        return val
    end
    -- Legacy Obsidian/Linoria aliases
    if token == "BackgroundColor" then return Themes.Current.Background end
    if token == "MainColor" then return Themes.Current.SurfaceElevated end
    if token == "AccentColor" then return Themes.Current.Accent end
    if token == "OutlineColor" then return Themes.Current.Border end
    if token == "FontColor" then return Themes.Current.Text end
    return Themes.Current.Text
end

function Themes.Register(instance, propMap)
    if not instance or not propMap then return instance end
    table.insert(Themes._registry, {
        Instance = instance,
        Properties = propMap,
    })
    for prop, token in pairs(propMap) do
        local val = (type(token) == "function") and token(Themes.Current) or Themes.GetColor(token)
        if val ~= nil then
            pcall(function()
                instance[prop] = val
            end)
        end
    end
    return instance
end

function Themes.RegisterCallback(fn)
    table.insert(Themes._callbacks, fn)
    pcall(fn, Themes.Current)
end

function Themes.Refresh(animate)
    local cur = Themes.Current
    local useAnim = (animate == true)
    for i = #Themes._registry, 1, -1 do
        local item = Themes._registry[i]
        local ok = item.Instance and pcall(function() return item.Instance.ClassName end)
        if not ok then
            table.remove(Themes._registry, i)
        else
            local tweenProps = useAnim and {} or nil
            local hasTweenable = false
            for prop, token in pairs(item.Properties) do
                local val = (type(token) == "function") and token(cur) or Themes.GetColor(token)
                if val ~= nil then
                    if useAnim and (typeof(val) == "Color3" or type(val) == "number") and item.Instance.Parent ~= nil then
                        tweenProps[prop] = val
                        hasTweenable = true
                    else
                        pcall(function() item.Instance[prop] = val end)
                    end
                end
            end
            if hasTweenable then
                Utility.Tween(item.Instance, 0.28, tweenProps, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
            end
        end
    end

    for _, fn in ipairs(Themes._callbacks) do
        pcall(fn, cur, useAnim)
    end

    Themes.OnThemeChanged:Fire(cur, Themes.CurrentName)
end

function Themes.Apply(themeOrName, instant)
    local source = nil
    if type(themeOrName) == "string" then
        source = Themes.BuiltIn[themeOrName]
        if not source then
            -- Fuzzy / case-insensitive lookup
            local lower = string.lower(themeOrName)
            for name, tbl in pairs(Themes.BuiltIn) do
                if string.lower(name) == lower then
                    source = tbl
                    themeOrName = name
                    break
                end
            end
        end
        if source then
            Themes.CurrentName = themeOrName
        end
    elseif type(themeOrName) == "table" then
        source = themeOrName
        Themes.CurrentName = themeOrName.Name or "Custom"
    end

    if not source then return false end

    for k, v in pairs(source) do
        if k ~= "Name" then
            Themes.Current[k] = v
        end
    end
    -- Support Obsidian/Linoria legacy scheme keys if passed directly
    if source.BackgroundColor then Themes.Current.Background = source.BackgroundColor end
    if source.MainColor then
        Themes.Current.Surface = source.MainColor
        Themes.Current.SurfaceElevated = Utility.Lighten(source.MainColor, 0.04)
    end
    if source.AccentColor then
        Themes.Current.Accent = source.AccentColor
        Themes.Current.BorderStrong = source.AccentColor
    end
    if source.OutlineColor then Themes.Current.Border = source.OutlineColor end
    if source.FontColor then Themes.Current.Text = source.FontColor end

    Themes.Refresh(instant ~= true)
    return true
end

function Themes.SetColor(token, color)
    if typeof(color) ~= "Color3" then return end
    if token == "BackgroundColor" then
        Themes.Current.Background = color
    elseif token == "MainColor" then
        Themes.Current.Surface = color
        Themes.Current.SurfaceElevated = Utility.Lighten(color, 0.04)
    elseif token == "AccentColor" then
        Themes.Current.Accent = color
        Themes.Current.BorderStrong = color
    elseif token == "OutlineColor" then
        Themes.Current.Border = color
    elseif token == "FontColor" then
        Themes.Current.Text = color
    else
        Themes.Current[token] = color
        if token == "Accent" then
            Themes.Current.BorderStrong = color
        end
    end
    Themes.Refresh()
end

function Themes.GetNames()
    local list = {}
    for name in pairs(Themes.BuiltIn) do
        table.insert(list, name)
    end
    table.sort(list, function(a, b)
        if a == "Exium" then return true end
        if b == "Exium" then return false end
        if a == "Exium Liquid Glass" then return true end
        if b == "Exium Liquid Glass" then return false end
        return a < b
    end)
    return list
end

return Themes
