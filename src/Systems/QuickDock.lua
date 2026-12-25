-- ExiumHub UI Library | Systems/QuickDock.lua
-- Floating macOS-style Mini Quick Dock for instant 1-click access to pinned Favorites & custom actions (works even when main window is hidden!)

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")
local UIState = __exium_require("Core/UIState")

local QuickDock = {}
QuickDock.__index = QuickDock

function QuickDock.new(screenGui, connMgr, library)
    local self = setmetatable({
        _gui = screenGui,
        _connMgr = connMgr,
        _lib = library,
        _visible = false,
        _userDragged = false,
        _customOrder = {},
        _customMap = {},
        _favOrder = {},
        _favMap = {},
        _chipSyncFns = {},
        _buildToken = 0,
    }, QuickDock)

    local vp = Utility.GetViewportSize()
    local savedPos = UIState.Get("QuickDockPos", nil)
    local initPos = UDim2.fromOffset(math.floor(vp.X * 0.5 - 160), math.max(20, vp.Y - 64))
    if type(savedPos) == "table" and tonumber(savedPos.X) and tonumber(savedPos.Y) then
        self._userDragged = true
        local px = math.clamp(tonumber(savedPos.X), 8, math.max(8, vp.X - 140))
        local py = math.clamp(tonumber(savedPos.Y), 8, math.max(8, vp.Y - 52))
        initPos = UDim2.fromOffset(math.floor(px), math.floor(py))
    end

    local dock = Utility.Create("Frame", {
        Name = "ExiumQuickDock",
        Size = UDim2.new(0, 0, 0, 42),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = initPos,
        BackgroundTransparency = 0.08,
        Visible = false,
        ZIndex = 115,
        Parent = screenGui,
    })
    Themes.Register(dock, {
        BackgroundColor3 = "Surface",
        BackgroundTransparency = function(cur) return cur.Glass and 0.22 or 0.06 end,
    })
    Utility.Corner(dock, 12)
    local stroke = Utility.Stroke(dock, Themes.GetColor("BorderStrong"), 1.1, 0.25)
    Themes.Register(stroke, { Color = "BorderStrong" })
    local dockScale = Utility.Create("UIScale", { Scale = 1, Parent = dock })

    -- Inset top accent glow line
    local topGlow = Utility.Create("Frame", {
        Size = UDim2.new(1, -24, 0, 2),
        Position = UDim2.new(0, 12, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 117,
        Parent = dock,
    })
    Themes.Register(topGlow, { BackgroundColor3 = "Accent" })
    Utility.Corner(topGlow, 2)
    local tg = Utility.Gradient(topGlow, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 0)
    tg.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.15, 0),
        NumberSequenceKeypoint.new(0.85, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
    Themes.RegisterCallback(function(cur)
        if tg and tg.Parent then
            tg.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cur.Accent),
                ColorSequenceKeypoint.new(1, cur.AccentSecondary),
            })
        end
    end)

    local row = Utility.Create("Frame", {
        Name = "DockRow",
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        ZIndex = 116,
        Parent = dock,
    })
    Utility.Padding(row, 0, 10, 0, 7)
    Utility.ListLayout(row, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    -- Drag Grip Handle (Far Left)
    local dragHandle = Utility.Create("Frame", {
        Name = "DragGrip",
        Size = UDim2.fromOffset(18, 28),
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        ZIndex = 117,
        Parent = row,
    })
    local gripIc = Icons.Create(dragHandle, "grip-vertical", 13, Themes.GetColor("TextDim"), 118)
    if gripIc then
        gripIc.Position = UDim2.fromScale(0.5, 0.5)
        gripIc.AnchorPoint = Vector2.new(0.5, 0.5)
        Themes.Register(gripIc, { ImageColor3 = "TextDim" })
    end

    -- ExiumHub Quick Window Toggle Button
    local menuBtn = Utility.Create("TextButton", {
        Name = "MenuToggleBtn",
        Size = UDim2.fromOffset(28, 28),
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = 2,
        ZIndex = 117,
        Parent = row,
    })
    Themes.Register(menuBtn, { BackgroundColor3 = "Accent" })
    Utility.Corner(menuBtn, 8)
    local mbGrad = Utility.Gradient(menuBtn, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)
    Themes.RegisterCallback(function(cur)
        if mbGrad and mbGrad.Parent then
            mbGrad.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, cur.Accent),
                ColorSequenceKeypoint.new(1, cur.AccentSecondary),
            })
        end
    end)
    local mbIc = Icons.Create(menuBtn, "terminal", 14, Color3.fromRGB(255, 255, 255), 118)
    if mbIc then
        mbIc.Position = UDim2.fromScale(0.5, 0.5)
        mbIc.AnchorPoint = Vector2.new(0.5, 0.5)
    end
    menuBtn.MouseEnter:Connect(function()
        Utility.Tween(menuBtn, 0.12, { Size = UDim2.fromOffset(30, 30) })
    end)
    menuBtn.MouseLeave:Connect(function()
        Utility.Tween(menuBtn, 0.12, { Size = UDim2.fromOffset(28, 28) })
    end)
    menuBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        if library and library.Toggle then
            library:Toggle()
        end
    end)
    if library and library._tooltip then
        library._tooltip:Bind(menuBtn, function()
            return (Locale.Current == "TR") and "ExiumHub Menusunu Ac/Kapat (RCtrl)" or "Toggle ExiumHub Menu (RCtrl)"
        end)
    end

    -- Hairline vertical divider
    local sep = Utility.Create("Frame", {
        Size = UDim2.fromOffset(1, 20),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.45,
        LayoutOrder = 3,
        ZIndex = 117,
        Parent = row,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    -- Dynamic Pinned Items Container
    local itemsHolder = Utility.Create("Frame", {
        Name = "DockItems",
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        LayoutOrder = 4,
        ZIndex = 117,
        Parent = row,
    })
    Utility.ListLayout(itemsHolder, 5, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    -- Dragging on both grip handle and empty dock background + auto-persist position
    local function onDockMoved(newPos)
        self._userDragged = true
        UIState.Set("QuickDockPos", { X = newPos.X.Offset, Y = newPos.Y.Offset })
    end
    Utility.MakeDraggable(dragHandle, dock, connMgr, onDockMoved)
    Utility.MakeDraggable(dock, dock, connMgr, onDockMoved)

    -- Keep centered at bottom automatically before user manually moves it
    local function recenterIfDefault()
        if self._userDragged or not dock or not dock.Parent or not dock.Visible then return end
        local curVp = Utility.GetViewportSize()
        local sc = screenGui:FindFirstChild("ExiumDPIScale")
        local dpi = (sc and sc:IsA("UIScale") and sc.Scale > 0) and sc.Scale or 1
        local w = dock.AbsoluteSize.X / dpi
        if w > 40 then
            local cx = math.floor((curVp.X / dpi - w) * 0.5)
            local cy = math.max(16, math.floor(curVp.Y / dpi - 58))
            dock.Position = UDim2.fromOffset(cx, cy)
        end
    end
    connMgr:Add(dock:GetPropertyChangedSignal("AbsoluteSize"):Connect(recenterIfDefault))

    self.Frame = dock
    self._scale = dockScale
    self._itemsHolder = itemsHolder
    self._recenter = recenterIfDefault

    Themes.RegisterCallback(function()
        if dock and dock.Parent then
            for _, syncFn in ipairs(self._chipSyncFns) do
                pcall(syncFn, false)
            end
        end
    end)

    self:Rebuild()
    return self
end

function QuickDock:SetVisible(visible)
    local v = (visible == true)
    self._visible = v
    if v then
        self.Frame.Visible = true
        self._scale.Scale = 0.92
        Utility.Tween(self._scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        task.defer(self._recenter)
    else
        self.Frame.Visible = false
    end
end

function QuickDock:IsVisible()
    return self._visible == true
end

function QuickDock:AddItem(spec)
    if type(spec) ~= "table" then return end
    local id = tostring(spec.Id or spec.Title or ("Dock_" .. tostring(math.random(1000, 9999))))
    spec.Id = id
    if not self._customMap[id] then
        table.insert(self._customOrder, id)
    end
    self._customMap[id] = spec
    self:Rebuild()
    return id
end

function QuickDock:RemoveItem(id)
    if not id or not self._customMap[id] then return end
    self._customMap[id] = nil
    for i = #self._customOrder, 1, -1 do
        if self._customOrder[i] == id then
            table.remove(self._customOrder, i)
            break
        end
    end
    self:Rebuild()
end

function QuickDock:HasItem(id)
    return id ~= nil and self._customMap[id] ~= nil
end

function QuickDock:ToggleItem(spec)
    if type(spec) ~= "table" then return false end
    local id = tostring(spec.Id or spec.Title or "")
    if id == "" then return false end
    local isTR = (Locale.Current == "TR")
    if self._customMap[id] then
        self:RemoveItem(id)
        if self._lib and self._lib.Notify then
            self._lib:Notify({
                Title = "Quick Dock",
                Description = (isTR and "Quick Dock'tan kaldirildi: <b>" or "Removed from Quick Dock: <b>") .. tostring(spec.Title or id) .. "</b>",
                Type = "Info",
                Icon = "pin",
                Time = 2.5,
            })
        end
        return false
    else
        self:AddItem(spec)
        if not self._visible then
            self:SetVisible(true)
        end
        if self._lib and self._lib.Notify then
            self._lib:Notify({
                Title = "Quick Dock",
                Description = (isTR and "Quick Dock'a eklendi: <b>" or "Added to Quick Dock: <b>") .. tostring(spec.Title or id) .. "</b>",
                Type = "Success",
                Icon = "pin",
                Time = 2.5,
            })
        end
        return true
    end
end

function QuickDock:SyncFavorites()
    -- Quick Dock is managed independently via Right-Click -> "Add to Quick Dock" or Library:AddDockItem()
end

function QuickDock:Rebuild()
    if not self._itemsHolder or not self._itemsHolder.Parent then return end
    self._buildToken += 1
    local myToken = self._buildToken
    table.clear(self._chipSyncFns)

    for _, child in ipairs(self._itemsHolder:GetChildren()) do
        if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end

    -- Render only items explicitly added to Quick Dock (via Right-Click -> Add to Quick Dock or AddDockItem)
    local combined = {}
    for _, id in ipairs(self._customOrder) do
        local sp = self._customMap[id]
        if sp then
            table.insert(combined, { Spec = sp })
        end
    end

    if #combined == 0 then
        local hint = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 0, 26),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Text = (Locale.Current == "TR") and "Eklemek icin kontrollere sag tikla -> Quick Dock'a Ekle" or "Right-click any control -> Add to Quick Dock",
            Font = Themes.Font,
            TextSize = 11,
            ZIndex = 118,
            Parent = self._itemsHolder,
        })
        Themes.Register(hint, { TextColor3 = "TextDim" })
        task.defer(self._recenter)
        return
    end

    for idx, entry in ipairs(combined) do
        local spec = entry.Spec
        local kind = spec.Kind or (spec.Source and spec.Source.Type) or "Button"

        local chip = Utility.Create("TextButton", {
            Name = "DockChip_" .. tostring(spec.Id),
            Size = UDim2.new(0, 0, 0, 28),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = idx,
            ZIndex = 118,
            Parent = self._itemsHolder,
        })
        Utility.Corner(chip, 8)
        Utility.Padding(chip, 0, 9, 0, 9)
        local chipStroke = Utility.Stroke(chip, Themes.GetColor("Border"), 1, 0.42)
        Utility.ListLayout(chip, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center)

        if kind == "Toggle" and spec.Source then
            local src = spec.Source
            local dot = Utility.Create("Frame", {
                Size = UDim2.fromOffset(7, 7),
                BorderSizePixel = 0,
                LayoutOrder = 1,
                ZIndex = 119,
                Parent = chip,
            })
            Utility.Corner(dot, 4)

            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Text = tostring(spec.Title or "Toggle"),
                Font = Themes.FontBold,
                TextSize = 11,
                LayoutOrder = 2,
                ZIndex = 119,
                Parent = chip,
            })

            local function syncToggleChip(animate)
                if self._buildToken ~= myToken or not chip.Parent then return end
                local on = (src.Value == true)
                local dur = animate and 0.16 or 0
                local acc = Themes.GetColor("Accent")
                local okCol = Themes.GetColor("Success")
                local surf = Themes.GetColor("SurfaceElevated")
                Utility.Tween(chip, dur, {
                    BackgroundColor3 = on and acc or surf,
                    BackgroundTransparency = on and 0.78 or 0.15,
                })
                Utility.Tween(chipStroke, dur, {
                    Color = on and acc or Themes.GetColor("Border"),
                    Transparency = on and 0.18 or 0.48,
                })
                Utility.Tween(dot, dur, {
                    BackgroundColor3 = on and okCol or Themes.GetColor("TextDim"),
                })
                lbl.TextColor3 = on and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
            end

            table.insert(self._chipSyncFns, syncToggleChip)
            syncToggleChip(false)

            if type(src.OnChanged) == "function" then
                src:OnChanged(function()
                    syncToggleChip(true)
                end)
            end

            chip.MouseButton1Click:Connect(function()
                Utility.PlaySound("Toggle")
                src:SetValue(not src.Value)
            end)
            chip.MouseButton2Click:Connect(function()
                if self._lib and self._lib._popovers then
                    self._lib._popovers:OpenContextMenu(spec, chip, {
                        { Header = tostring(spec.Title or "Quick Dock") },
                        {
                            Text = (Locale.Current == "TR") and "Quick Dock'tan Kaldir" or "Remove from Quick Dock",
                            Icon = "x",
                            Color = "Danger",
                            Callback = function() self:ToggleItem(spec) end,
                        },
                    })
                end
            end)

        elseif kind == "Slider" and spec.Source then
            local src = spec.Source
            local ic = Icons.Create(chip, spec.Icon or "sliders", 11, Themes.GetColor("Accent"), 119)
            if ic then ic.LayoutOrder = 1 end

            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Text = "",
                Font = Themes.FontBold,
                TextSize = 11,
                LayoutOrder = 2,
                ZIndex = 119,
                Parent = chip,
            })

            local function syncSliderChip()
                if self._buildToken ~= myToken or not chip.Parent then return end
                chip.BackgroundColor3 = Themes.GetColor("SurfaceElevated")
                chip.BackgroundTransparency = 0.15
                chipStroke.Color = Themes.GetColor("Border")
                lbl.TextColor3 = Themes.GetColor("Text")
                local pfx = tostring(spec.Prefix or "")
                local sfx = tostring(spec.Suffix or "")
                lbl.Text = tostring(spec.Title or "Slider") .. ": " .. pfx .. Utility.FormatNumber(src.Value, src.Rounding or 0) .. sfx
            end

            table.insert(self._chipSyncFns, syncSliderChip)
            syncSliderChip()

            if type(src.OnChanged) == "function" then
                src:OnChanged(function() syncSliderChip() end)
            end

            local step = math.max((src.Max - src.Min) * 0.05, (src.Rounding == 0) and 1 or 0.1)
            chip.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                src:SetValue(src.Value + step)
            end)
            chip.MouseButton2Click:Connect(function()
                Utility.PlaySound("Click")
                src:SetValue(src.Value - step)
            end)
            if self._lib and self._lib._tooltip then
                self._lib._tooltip:Bind(chip, "Left-Click: +  |  Right-Click: -")
            end

        else
            -- Button / Quick Action chip
            local ic = Icons.Create(chip, spec.Icon or "zap", 12, Themes.GetColor("Accent"), 119)
            if ic then ic.LayoutOrder = 1 end

            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Text = tostring(spec.Title or "Action"),
                Font = Themes.FontBold,
                TextSize = 11,
                LayoutOrder = 2,
                ZIndex = 119,
                Parent = chip,
            })

            local function syncBtnChip()
                if self._buildToken ~= myToken or not chip.Parent then return end
                chip.BackgroundColor3 = Themes.GetColor("SurfaceElevated")
                chip.BackgroundTransparency = 0.12
                chipStroke.Color = Themes.GetColor("Border")
                lbl.TextColor3 = Themes.GetColor("Text")
                if ic then ic.ImageColor3 = Themes.GetColor("Accent") end
            end
            table.insert(self._chipSyncFns, syncBtnChip)
            syncBtnChip()

            chip.MouseEnter:Connect(function()
                Utility.Tween(chip, 0.12, { BackgroundColor3 = Themes.GetColor("SurfaceHover") })
                Utility.Tween(chipStroke, 0.12, { Color = Themes.GetColor("Accent"), Transparency = 0.2 })
            end)
            chip.MouseLeave:Connect(function()
                Utility.Tween(chip, 0.12, { BackgroundColor3 = Themes.GetColor("SurfaceElevated") })
                Utility.Tween(chipStroke, 0.12, { Color = Themes.GetColor("Border"), Transparency = 0.42 })
            end)
            chip.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                Utility.Tween(chip, 0.08, { BackgroundColor3 = Themes.GetColor("Accent"), BackgroundTransparency = 0.72 })
                task.delay(0.14, function()
                    if chip and chip.Parent then
                        Utility.Tween(chip, 0.14, { BackgroundColor3 = Themes.GetColor("SurfaceElevated"), BackgroundTransparency = 0.12 })
                    end
                end)
                if type(spec.Callback) == "function" then
                    task.spawn(spec.Callback)
                end
            end)
            chip.MouseButton2Click:Connect(function()
                if self._lib and self._lib._popovers then
                    self._lib._popovers:OpenContextMenu(spec, chip, {
                        { Header = tostring(spec.Title or "Quick Dock") },
                        {
                            Text = (Locale.Current == "TR") and "Quick Dock'tan Kaldir" or "Remove from Quick Dock",
                            Icon = "x",
                            Color = "Danger",
                            Callback = function() self:ToggleItem(spec) end,
                        },
                    })
                end
            end)
        end
    end

    task.defer(self._recenter)
end

return QuickDock
