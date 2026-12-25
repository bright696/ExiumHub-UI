-- ExiumHub UI Library | Systems/Overlays.lua
-- Watermark HUD, Active Keybinds HUD, Command Palette (Ctrl+K), and Floating Mobile Toggle Pill

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")

local UserInputService = Services.UserInputService
local RunService = Services.RunService

local Overlays = {}
Overlays.__index = Overlays

function Overlays.new(screenGui, connMgr, library)
    local self = setmetatable({
        _gui = screenGui,
        _connMgr = connMgr,
        _lib = library,
        _paletteOpen = false,
        _fps = 60,
    }, Overlays)

    self:_buildWatermark()
    self:_buildKeybindList()
    self:_buildCommandPalette()
    self:_buildMobileButton()

    return self
end

-- ============================================================================
-- WATERMARK HUD
-- ============================================================================
function Overlays:_buildWatermark()
    local frame = Utility.Create("Frame", {
        Name = "ExiumWatermark",
        Size = UDim2.fromOffset(0, 30),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 16, 0, 14),
        BackgroundTransparency = 0.08,
        Visible = false,
        ZIndex = 110,
        Parent = self._gui,
    })
    Themes.Register(frame, { BackgroundColor3 = "Surface" })
    Utility.Corner(frame, 8)
    local stroke = Utility.Stroke(frame, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(stroke, { Color = "Border" })

    -- Top gradient accent bar
    local topBar = Utility.Create("Frame", {
        Size = UDim2.new(1, -12, 0, 2),
        Position = UDim2.new(0, 6, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 112,
        Parent = frame,
    })
    Themes.Register(topBar, { BackgroundColor3 = "Accent" })
    Utility.Corner(topBar, 2)

    local inner = Utility.Create("Frame", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        ZIndex = 111,
        Parent = frame,
    })
    Utility.Padding(inner, 0, 12, 0, 10)
    Utility.ListLayout(inner, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    local dot = Utility.Create("Frame", {
        Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = Themes.GetColor("Success"),
        ZIndex = 112,
        Parent = inner,
    })
    Utility.Corner(dot, 4)

    local textLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Text = "ExiumHub  •  Ready",
        Font = Themes.FontBold,
        TextSize = 12,
        RichText = true,
        ZIndex = 112,
        Parent = inner,
    })
    Themes.Register(textLbl, { TextColor3 = "Text" })

    Utility.MakeDraggable(frame, frame, self._connMgr)

    self.Watermark = frame
    self._watermarkLabel = textLbl
    self._watermarkCustom = nil

    -- Live FPS updater when auto watermark is visible
    local frames = 0
    local lastTick = os.clock()
    local conn = RunService.RenderStepped:Connect(function()
        frames += 1
        local now = os.clock()
        if now - lastTick >= 0.5 then
            self._fps = math.floor(frames / (now - lastTick) + 0.5)
            frames = 0
            lastTick = now
            if frame.Visible and not self._watermarkCustom then
                local ping = 0
                pcall(function()
                    ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                textLbl.Text = string.format("ExiumHub  •  %d FPS  •  %d ms", self._fps, ping)
            end
        end
    end)
    self._connMgr:Add(conn)
end

function Overlays:SetWatermarkVisibility(visible)
    self.Watermark.Visible = visible == true
end

function Overlays:SetWatermark(text)
    if text == nil then
        self._watermarkCustom = nil
    else
        self._watermarkCustom = tostring(text)
        self._watermarkLabel.Text = self._watermarkCustom
    end
end

-- ============================================================================
-- ACTIVE KEYBINDS HUD
-- ============================================================================
function Overlays:_buildKeybindList()
    local frame = Utility.Create("Frame", {
        Name = "ExiumKeybinds",
        Size = UDim2.new(0, 220, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.new(0, 16, 0, 56),
        BackgroundTransparency = 0.08,
        Visible = false,
        ZIndex = 110,
        Parent = self._gui,
    })
    Themes.Register(frame, { BackgroundColor3 = "Surface" })
    Utility.Corner(frame, 9)
    local stroke = Utility.Stroke(frame, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(stroke, { Color = "Border" })

    local header = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        ZIndex = 111,
        Parent = frame,
    })
    local title = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.new(0, 10, 0, 0),
        BackgroundTransparency = 1,
        Text = "KEYBINDS",
        Font = Themes.FontBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 112,
        Parent = header,
    })
    Themes.Register(title, { TextColor3 = "TextMuted" })

    local sep = Utility.Create("Frame", {
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 1, -1),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.5,
        ZIndex = 112,
        Parent = header,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    local list = Utility.Create("Frame", {
        Name = "Items",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.new(0, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 111,
        Parent = frame,
    })
    Utility.Padding(list, 6, 10, 8, 10)
    Utility.ListLayout(list, 4)

    Utility.MakeDraggable(header, frame, self._connMgr)

    self.KeybindFrame = frame
    self._keybindItems = list
    self._keybindRows = {}
end

function Overlays:SetKeybindListVisibility(visible)
    self.KeybindFrame.Visible = visible == true
    if visible then
        self:RefreshKeybinds()
    end
end

function Overlays:RefreshKeybinds()
    if not self._keybindItems then return end
    for _, child in ipairs(self._keybindItems:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    -- Show ALL assigned keybinds (Green dot/pill when active, Red dot/pill when inactive!)
    local assigned = {}
    for _, opt in pairs(self._lib.Options) do
        if opt.Type == "KeyPicker" and not opt.NoUI then
            local keyVal = tostring(opt.Value or "None")
            if keyVal ~= "" and keyVal ~= "None" then
                table.insert(assigned, opt)
            end
        end
    end
    table.sort(assigned, function(a, b)
        return string.lower(tostring(a.Text or a.Index or "")) < string.lower(tostring(b.Text or b.Index or ""))
    end)

    local greenCol = Themes.GetColor("Success")
    local redCol = Themes.GetColor("Danger")

    for _, opt in ipairs(assigned) do
        local active = (opt:GetState() == true)
        local stateCol = active and greenCol or redCol

        local row = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundTransparency = 1,
            ZIndex = 112,
            Parent = self._keybindItems,
        })

        -- Live Status Dot (Green = Active, Red = Inactive)
        local dot = Utility.Create("Frame", {
            Size = UDim2.fromOffset(7, 7),
            Position = UDim2.new(0, 1, 0.5, 0),
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = stateCol,
            BorderSizePixel = 0,
            ZIndex = 113,
            Parent = row,
        })
        Utility.Corner(dot, 4)

        local nameLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, -86, 1, 0),
            Position = UDim2.new(0, 14, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(opt.Text or opt.Index or "Keybind"),
            Font = active and Themes.FontBold or Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 113,
            Parent = row,
        })
        Themes.Register(nameLbl, { TextColor3 = active and "Text" or "TextMuted" })

        local badge = Utility.Create("TextLabel", {
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = stateCol,
            BackgroundTransparency = active and 0.80 or 0.86,
            Text = string.format(" %s ", Utility.DisplayKeyName(opt.Value)),
            TextColor3 = stateCol,
            Font = Themes.FontBold,
            TextSize = 10,
            ZIndex = 113,
            Parent = row,
        })
        Utility.Corner(badge, 4)
        Utility.Stroke(badge, stateCol, 1, active and 0.45 or 0.65)
    end

    if #assigned == 0 then
        local empty = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 18),
            BackgroundTransparency = 1,
            Text = "No assigned keybinds",
            Font = Themes.Font,
            TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 113,
            Parent = self._keybindItems,
        })
        Themes.Register(empty, { TextColor3 = "TextDim" })
    end
end

-- ============================================================================
-- COMMAND PALETTE (Ctrl + K)
-- ============================================================================
function Overlays:_buildCommandPalette()
    local backdrop = Utility.Create("TextButton", {
        Name = "ExiumCommandPalette",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.5,
        Text = "",
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 180,
        Parent = self._gui,
    })

    local card = Utility.Create("Frame", {
        Size = UDim2.fromOffset(440, 320),
        Position = UDim2.new(0.5, 0, 0.28, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 0.03,
        ClipsDescendants = true,
        ZIndex = 182,
        Parent = backdrop,
    })
    Themes.Register(card, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(card, 12)
    local stroke = Utility.Stroke(card, Themes.GetColor("BorderStrong"), 1, 0.3)
    Themes.Register(stroke, { Color = "BorderStrong" })

    -- Search box header
    local top = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        ZIndex = 183,
        Parent = card,
    })
    local searchIcon = Icons.Create(top, "search", 15, Themes.GetColor("Accent"), 184)
    if searchIcon then
        searchIcon.Position = UDim2.new(0, 14, 0.5, 0)
        searchIcon.AnchorPoint = Vector2.new(0, 0.5)
    end

    local input = Utility.Create("TextBox", {
        Size = UDim2.new(1, -86, 1, 0),
        Position = UDim2.new(0, 38, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        PlaceholderText = "Search features, tabs, themes... (Esc to close)",
        Font = Themes.Font,
        TextSize = 13,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 184,
        Parent = top,
    })
    Themes.Register(input, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })

    local kbd = Utility.Create("TextLabel", {
        Size = UDim2.fromOffset(40, 20),
        Position = UDim2.new(1, -50, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Text = "ESC",
        Font = Themes.FontBold,
        TextSize = 10,
        ZIndex = 184,
        Parent = top,
    })
    Themes.Register(kbd, { BackgroundColor3 = "InputBackground", TextColor3 = "TextMuted" })
    Utility.Corner(kbd, 5)

    local divider = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 0, 44),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.4,
        ZIndex = 183,
        Parent = card,
    })
    Themes.Register(divider, { BackgroundColor3 = "Border" })

    local results = Utility.Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -45),
        Position = UDim2.new(0, 0, 0, 45),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 183,
        Parent = card,
    })
    Themes.Register(results, { ScrollBarImageColor3 = "Accent" })
    Utility.Padding(results, 8, 10, 8, 10)
    Utility.ListLayout(results, 4)

    self._paletteBackdrop = backdrop
    self._paletteInput = input
    self._paletteResults = results

    backdrop.MouseButton1Click:Connect(function()
        self:CloseCommandPalette()
    end)

    local function populate(query)
        for _, child in ipairs(results:GetChildren()) do
            if child:IsA("TextButton") or child:IsA("TextLabel") then
                child:Destroy()
            end
        end
        local q = string.lower(query or "")
        local items = {}

        -- Collect tabs
        for _, win in ipairs(self._lib._windows or {}) do
            for _, tab in ipairs(win._tabs or {}) do
                if q == "" or string.find(string.lower(tab.Name), q, 1, true) then
                    table.insert(items, {
                        Kind = "Tab",
                        Title = tab.Name,
                        Sub = "Switch Tab",
                        Action = function()
                            win:Show()
                            win:SelectTab(tab)
                        end,
                    })
                end
            end
        end

        -- Collect toggles
        for idx, tog in pairs(self._lib.Toggles) do
            local label = tostring(tog.Text or idx)
            if q == "" or string.find(string.lower(label), q, 1, true) or string.find(string.lower(idx), q, 1, true) then
                table.insert(items, {
                    Kind = tog.Value and "ON" or "OFF",
                    Title = label,
                    Sub = "Toggle  •  " .. (tog.TabName or "Feature"),
                    Action = function()
                        tog:SetValue(not tog.Value)
                    end,
                })
            end
        end

        -- Collect themes
        for _, themeName in ipairs(Themes.GetNames()) do
            if q == "" or string.find(string.lower(themeName), q, 1, true) or string.find("theme", q, 1, true) then
                table.insert(items, {
                    Kind = "Theme",
                    Title = "Theme: " .. themeName,
                    Sub = "Apply Theme",
                    Action = function()
                        Themes.Apply(themeName)
                    end,
                })
            end
        end

        -- Quick built-in commands
        local builtins = {
            { Title = "Toggle Watermark", Sub = "HUD Overlay", Kind = "CMD", Action = function() self:SetWatermarkVisibility(not self.Watermark.Visible) end },
            { Title = "Toggle Keybinds HUD", Sub = "HUD Overlay", Kind = "CMD", Action = function() self:SetKeybindListVisibility(not self.KeybindFrame.Visible) end },
            { Title = "Unload ExiumHub UI", Sub = "System", Kind = "CMD", Action = function() self._lib:Unload() end },
        }
        for _, cmd in ipairs(builtins) do
            if q == "" or string.find(string.lower(cmd.Title), q, 1, true) then
                table.insert(items, cmd)
            end
        end

        local shown = 0
        for _, item in ipairs(items) do
            if shown >= 28 then break end
            shown += 1
            local row = Utility.Create("TextButton", {
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 184,
                Parent = results,
            })
            Themes.Register(row, { BackgroundColor3 = "SurfaceHover" })
            Utility.Corner(row, 7)

            local tLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -80, 0, 16),
                Position = UDim2.new(0, 10, 0, 3),
                BackgroundTransparency = 1,
                Text = item.Title,
                Font = Themes.FontBold,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 185,
                Parent = row,
            })
            Themes.Register(tLbl, { TextColor3 = "Text" })

            local sLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -80, 0, 12),
                Position = UDim2.new(0, 10, 0, 19),
                BackgroundTransparency = 1,
                Text = item.Sub,
                Font = Themes.Font,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 185,
                Parent = row,
            })
            Themes.Register(sLbl, { TextColor3 = "TextDim" })

            local badge = Utility.Create("TextLabel", {
                Size = UDim2.fromOffset(52, 18),
                Position = UDim2.new(1, -60, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = (item.Kind == "ON") and Themes.GetColor("Success") or Themes.GetColor("Accent"),
                BackgroundTransparency = 0.82,
                Text = item.Kind,
                TextColor3 = (item.Kind == "ON") and Themes.GetColor("Success") or Themes.GetColor("Accent"),
                Font = Themes.FontBold,
                TextSize = 10,
                ZIndex = 185,
                Parent = row,
            })
            Utility.Corner(badge, 5)

            row.MouseEnter:Connect(function()
                Utility.Tween(row, 0.1, { BackgroundTransparency = 0 })
            end)
            row.MouseLeave:Connect(function()
                Utility.Tween(row, 0.1, { BackgroundTransparency = 1 })
            end)
            row.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                self:CloseCommandPalette()
                task.spawn(item.Action)
            end)
        end

        if shown == 0 then
            local empty = Utility.Create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 32),
                BackgroundTransparency = 1,
                Text = "No matching results",
                Font = Themes.Font,
                TextSize = 12,
                ZIndex = 185,
                Parent = results,
            })
            Themes.Register(empty, { TextColor3 = "TextDim" })
        end
    end

    self._populatePalette = populate
    input:GetPropertyChangedSignal("Text"):Connect(function()
        populate(input.Text)
    end)

    -- Ctrl+K hotkey
    local keyConn = UserInputService.InputBegan:Connect(function(inp, gp)
        if inp.KeyCode == Enum.KeyCode.Escape and self._paletteOpen then
            self:CloseCommandPalette()
            return
        end
        if gp then return end
        if inp.KeyCode == Enum.KeyCode.K and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)) then
            if self._paletteOpen then
                self:CloseCommandPalette()
            else
                self:OpenCommandPalette()
            end
        end
    end)
    self._connMgr:Add(keyConn)
end

function Overlays:OpenCommandPalette()
    self._paletteOpen = true
    self._paletteBackdrop.Visible = true
    self._paletteInput.Text = ""
    self._populatePalette("")
    task.defer(function()
        self._paletteInput:CaptureFocus()
    end)
end

function Overlays:CloseCommandPalette()
    self._paletteOpen = false
    self._paletteBackdrop.Visible = false
end

-- ============================================================================
-- FLOATING MOBILE / QUICK TOGGLE PILL BUTTON
-- ============================================================================
function Overlays:_buildMobileButton()
    local btn = Utility.Create("TextButton", {
        Name = "ExiumMobileToggle",
        Size = UDim2.fromOffset(108, 34),
        Position = UDim2.new(0, 16, 0.5, -17),
        BackgroundTransparency = 0.06,
        Text = "",
        AutoButtonColor = false,
        Visible = UserInputService.TouchEnabled,
        ZIndex = 130,
        Parent = self._gui,
    })
    Themes.Register(btn, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(btn, 17)
    local stroke = Utility.Stroke(btn, Themes.GetColor("Accent"), 1.3, 0.25)
    Themes.Register(stroke, { Color = "Accent" })

    local badge = Utility.Create("Frame", {
        Size = UDim2.fromOffset(22, 22),
        Position = UDim2.new(0, 6, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        ZIndex = 131,
        Parent = btn,
    })
    Themes.Register(badge, { BackgroundColor3 = "Accent" })
    Utility.Corner(badge, 11)
    Utility.Gradient(badge, Themes.GetColor("Accent"), Themes.GetColor("AccentSecondary"), 45)

    Utility.Create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "EX",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Themes.FontBold,
        TextSize = 10,
        ZIndex = 132,
        Parent = badge,
    })

    local lbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -36, 1, 0),
        Position = UDim2.new(0, 34, 0, 0),
        BackgroundTransparency = 1,
        Text = "ExiumHub",
        Font = Themes.FontBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 131,
        Parent = btn,
    })
    Themes.Register(lbl, { TextColor3 = "Text" })

    -- Distinguish click vs drag
    local moved = false
    Utility.MakeDraggable(btn, btn, self._connMgr, function()
        moved = true
    end)
    btn.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            moved = false
        end
    end)
    btn.MouseButton1Click:Connect(function()
        if moved then return end
        Utility.PlaySound("Click")
        self._lib:Toggle()
    end)

    self.MobileButton = btn
end

function Overlays:SetMobileButtonVisibility(visible)
    self.MobileButton.Visible = visible == true
end

return Overlays
