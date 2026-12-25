-- ExiumHub UI Library | Core/Locale.lua
-- Reactive multi-language localization system (EN / TR) with instant live UI updates

local Utility = __exium_require("Core/Utility")

local Locale = {
    Language = "EN",
    _registry = {},
    _callbacks = {},
    OnLanguageChanged = Utility.Signal.new(),
}

Locale.Strings = {
    EN = {
        SearchPlaceholder = "Search... (Ctrl+K)",
        CommandPaletteTip = "Command Palette (Ctrl+K)",
        CommandPalettePlaceholder = "Search features, tabs, themes... (Esc to close)",
        MinimizeTip = "Minimize Window",
        CloseTip = "Hide Menu",
        SidebarCollapseTip = "Toggle Compact Sidebar",
        NotifHistoryTip = "Notification History",
        NotificationsTitle = "Notifications",
        ClearAll = "Clear All",
        NoNotifications = "No notifications yet",
        FavoritesTab = "Favorites",
        FavoritesGroup = "Pinned Controls",
        FavoritesEmpty = "Click the star icon on the left of any card header (or right-click a control) to pin it here.",
        PinToFavorites = "Pin to Favorites",
        UnpinFromFavorites = "Unpin from Favorites",
        HoverToPause = "Hover to pause",
        SupportedGames = "Supported Games",
        CopyDiscordInvite = "Copy Discord Invite",
        InviteCopied = "Invite Copied!",
        KeyRemaining = "Key Remaining",
        NoActiveKey = "No Active Key",
        LifetimeAccess = "Lifetime Access",
        SiteAccount = "Site Account",
        MaybeLater = "Maybe Later",
        CreateFreeAccount = "Create Free Account",
        PromoTitle = "Create an ExiumHub Account!",
        PromoSubtitle = "Sign up free on exium-hub.vercel.app & unlock prizes",
        DragToRotate = "Drag to rotate 3D preview",
        KeybindsHeader = "KEYBINDS",
        NoActiveKeybinds = "No active keybinds",
        NoMatchingResults = "No matching results",
        Copy = "Copy",
        Copied = "Copied!",
    },
    TR = {
        SearchPlaceholder = "Ara... (Ctrl+K)",
        CommandPaletteTip = "Komut Paleti (Ctrl+K)",
        CommandPalettePlaceholder = "Ozellik, sekme, tema ara... (Kapat: Esc)",
        MinimizeTip = "Pencereyi Kucult",
        CloseTip = "Menuyu Gizle",
        SidebarCollapseTip = "Yan Menuyu Daralt / Genislet",
        NotifHistoryTip = "Bildirim Gecmisi",
        NotificationsTitle = "Bildirimler",
        ClearAll = "Temizle",
        NoNotifications = "Henuz bildirim yok",
        FavoritesTab = "Favoriler",
        FavoritesGroup = "Sabitlenen Kontroller",
        FavoritesEmpty = "Herhangi bir kartin solundaki yildiz butonuna basarak (veya kontrole sag tiklayarak) buraya sabitleyebilirsin.",
        PinToFavorites = "Favorilere Sabitle",
        UnpinFromFavorites = "Favorilerden Kaldir",
        HoverToPause = "Durdurmak icin uzerine gel",
        SupportedGames = "Desteklenen Oyunlar",
        CopyDiscordInvite = "Discord Davetini Kopyala",
        InviteCopied = "Davet Kopyalandi!",
        KeyRemaining = "Kalan Key Suresi",
        NoActiveKey = "Aktif Key Yok",
        LifetimeAccess = "Omur Boyu Erisim",
        SiteAccount = "Site Hesabi",
        MaybeLater = "Daha Sonra",
        CreateFreeAccount = "Ucretsiz Hesap Olustur",
        PromoTitle = "ExiumHub Hesabi Olustur!",
        PromoSubtitle = "exium-hub.vercel.app uzerinden uye ol ve oduller kazan",
        DragToRotate = "3D onizlemeyi dondurmek icin surukle",
        KeybindsHeader = "TUS ATAMALARI",
        NoActiveKeybinds = "Aktif tus atamasi yok",
        NoMatchingResults = "Eslesen sonuc yok",
        Copy = "Kopyala",
        Copied = "Kopyalandi!",
    },
}

function Locale.T(key, fallback)
    local dict = Locale.Strings[Locale.Language] or Locale.Strings.EN
    return dict[key] or Locale.Strings.EN[key] or fallback or tostring(key)
end

function Locale.Register(instance, key, prop)
    if not instance then return instance end
    prop = prop or "Text"
    table.insert(Locale._registry, {
        Instance = instance,
        Key = key,
        Prop = prop,
    })
    pcall(function()
        instance[prop] = Locale.T(key)
    end)
    return instance
end

function Locale.RegisterCallback(fn)
    if type(fn) == "function" then
        table.insert(Locale._callbacks, fn)
    end
end

function Locale.SetLanguage(lang)
    local code = string.upper(tostring(lang or "EN"))
    if not Locale.Strings[code] then
        code = "EN"
    end
    Locale.Language = code

    for i = #Locale._registry, 1, -1 do
        local item = Locale._registry[i]
        local ok = pcall(function() return item.Instance.ClassName end)
        if not ok then
            table.remove(Locale._registry, i)
        else
            pcall(function()
                item.Instance[item.Prop] = Locale.T(item.Key)
            end)
        end
    end

    for _, fn in ipairs(Locale._callbacks) do
        pcall(fn, code)
    end
    Locale.OnLanguageChanged:Fire(code)
    return code
end

function Locale.AddTranslations(langCode, tbl)
    local code = string.upper(tostring(langCode or ""))
    if code == "" or type(tbl) ~= "table" then return end
    Locale.Strings[code] = Locale.Strings[code] or {}
    for k, v in pairs(tbl) do
        Locale.Strings[code][k] = v
    end
end

return Locale
