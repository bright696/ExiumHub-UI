-- ExiumHub UI Library | Systems/Popovers.lua
-- High-ZIndex floating popover layer for Dropdowns, HSV ColorPickers, and KeyPicker Mode Menus

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")
local Locale = __exium_require("Core/Locale")

local UserInputService = Services.UserInputService

local Popovers = {}
Popovers.__index = Popovers

function Popovers.new(screenGui, connMgr)
    local self = setmetatable({
        _gui = screenGui,
        _connMgr = connMgr,
        _current = nil,
        _currentOwner = nil,
        _onClose = nil,
        _popupConns = {},
    }, Popovers)

    -- Transparent click catcher behind active popover
    self._blocker = Utility.Create("TextButton", {
        Name = "ExiumPopoverBlocker",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        Visible = false,
        ZIndex = 140,
        Parent = screenGui,
    })

    self._blocker.MouseButton1Click:Connect(function()
        self:Close()
    end)

    self._layer = Utility.Create("Frame", {
        Name = "ExiumPopoverLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 145,
        Parent = screenGui,
    })

    return self
end

function Popovers:Close(instant)
    for _, c in ipairs(self._popupConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(self._popupConns)

    local closingPopup = self._current
    self._current = nil
    self._currentOwner = nil
    self._blocker.Visible = false

    if self._onClose then
        local cb = self._onClose
        self._onClose = nil
        pcall(cb)
    end

    if closingPopup and closingPopup.Parent then
        if instant then
            closingPopup:Destroy()
        else
            local w = closingPopup.Size.X.Offset
            local isDrop = (closingPopup.Name == "DropdownPopover")
            if isDrop then
                closingPopup.ClipsDescendants = true
                Utility.Tween(closingPopup, 0.16, {
                    Size = UDim2.fromOffset(w, 0),
                    BackgroundTransparency = 0.65,
                }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                local st = closingPopup:FindFirstChildOfClass("UIStroke")
                if st then Utility.Tween(st, 0.14, { Transparency = 1 }) end
                task.delay(0.17, function()
                    if closingPopup and closingPopup.Parent then
                        closingPopup:Destroy()
                    end
                end)
            else
                local sc = closingPopup:FindFirstChildOfClass("UIScale")
                if sc then
                    Utility.Tween(sc, 0.14, { Scale = 0.92 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
                end
                Utility.Tween(closingPopup, 0.14, { BackgroundTransparency = 1 })
                task.delay(0.15, function()
                    if closingPopup and closingPopup.Parent then
                        closingPopup:Destroy()
                    end
                end)
            end
        end
    end
end

function Popovers:IsOpenFor(owner)
    return self._current ~= nil and self._currentOwner == owner
end

function Popovers:_getDPIScale()
    local scaler = self._gui and self._gui:FindFirstChild("ExiumDPIScale")
    if scaler and scaler:IsA("UIScale") and scaler.Scale > 0 then
        return scaler.Scale
    end
    return 1
end

function Popovers:_positionPopup(popup, anchorFrame, width, estHeight)
    local dpi = self:_getDPIScale()
    local layerPos = self._layer.AbsolutePosition
    local vp = Utility.GetViewportSize()
    local vpW = vp.X / dpi
    local vpH = vp.Y / dpi

    -- Convert anchor's GuiInset-relative AbsolutePosition into self._layer's IgnoreGuiInset + UIScale local space
    local ax = (anchorFrame.AbsolutePosition.X - layerPos.X) / dpi
    local ay = (anchorFrame.AbsolutePosition.Y - layerPos.Y) / dpi
    local ah = anchorFrame.AbsoluteSize.Y / dpi

    local x = ax
    local y = ay + ah + 4

    if x + width + 10 > vpW then
        x = math.max(8, vpW - width - 10)
    end
    if y + estHeight + 12 > vpH then
        local aboveY = ay - estHeight - 4
        if aboveY >= 8 then
            y = aboveY
        else
            y = math.max(8, vpH - estHeight - 12)
        end
    end
    popup.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
end

-- ============================================================================
-- DROPDOWN POPOVER (Single / Multi + Live Search)
-- ============================================================================
function Popovers:OpenDropdown(owner, anchorFrame, opts)
    if self:IsOpenFor(owner) then
        self:Close(false)
        return
    end
    self:Close(true)

    local values = opts.Values or {}
    local isMulti = opts.Multi == true
    local searchable = opts.Searchable
    if searchable == nil then
        searchable = (#values > 6)
    end
    local dpi = self:_getDPIScale()
    local width = math.max(math.floor(anchorFrame.AbsoluteSize.X / dpi + 0.5), 175)
    local maxVisible = opts.MaxVisible or 7
    local rowHeight = 26
    local listHeight = math.min(#values, maxVisible) * (rowHeight + 2) + 10
    if listHeight < 36 then listHeight = 36 end
    local searchH = searchable and 34 or 0
    local totalH = listHeight + searchH

    self._blocker.Visible = true
    self._currentOwner = owner
    self._onClose = opts.OnClose

    local popup = Utility.Create("Frame", {
        Name = "DropdownPopover",
        Size = UDim2.fromOffset(width, 0),
        BackgroundTransparency = 0.35,
        ClipsDescendants = true,
        ZIndex = 146,
        Parent = self._layer,
    })
    Themes.Register(popup, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(popup, 8)
    local stroke = Utility.Stroke(popup, Themes.GetColor("BorderStrong"), 1, 0.85)
    Themes.Register(stroke, { Color = "BorderStrong" })
    self._current = popup
    self:_positionPopup(popup, anchorFrame, width, totalH)

    -- Smooth animated dropdown reveal
    Utility.Tween(popup, 0.24, {
        Size = UDim2.fromOffset(width, totalH),
        BackgroundTransparency = 0.02,
    }, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    Utility.Tween(stroke, 0.22, { Transparency = 0.35 })

    local searchQuery = ""
    local scrollY = 0
    if searchable then
        scrollY = 34
        local sWrap = Utility.Create("Frame", {
            Size = UDim2.new(1, -12, 0, 26),
            Position = UDim2.new(0, 6, 0, 5),
            ZIndex = 147,
            Parent = popup,
        })
        Themes.Register(sWrap, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(sWrap, 6)
        Utility.Stroke(sWrap, Themes.GetColor("Border"), 1, 0.45)

        local sBox = Utility.Create("TextBox", {
            Size = UDim2.new(1, -14, 1, 0),
            Position = UDim2.new(0, 7, 0, 0),
            BackgroundTransparency = 1,
            Text = "",
            PlaceholderText = "Search...",
            Font = Themes.Font,
            TextSize = 11,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 148,
            Parent = sWrap,
        })
        Themes.Register(sBox, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
        sBox:GetPropertyChangedSignal("Text"):Connect(function()
            searchQuery = string.lower(sBox.Text)
            self:_renderDropdownRows(popup, opts, searchQuery)
        end)
    end

    local scroll = Utility.Create("ScrollingFrame", {
        Name = "List",
        Size = UDim2.new(1, 0, 1, -scrollY),
        Position = UDim2.new(0, 0, 0, scrollY),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(scroll, { ScrollBarImageColor3 = "Accent" })
    Utility.Padding(scroll, 4, 6, 6, 6)
    Utility.ListLayout(scroll, 2)

    self:_renderDropdownRows(popup, opts, "")
end

function Popovers:_renderDropdownRows(popup, opts, query)
    local scroll = popup:FindFirstChild("List")
    if not scroll then return end
    for _, c in ipairs(scroll:GetChildren()) do
        if c:IsA("TextButton") or c:IsA("TextLabel") then
            c:Destroy()
        end
    end

    local values = opts.Values or {}
    local isMulti = opts.Multi == true
    local count = 0

    for _, val in ipairs(values) do
        local strVal = tostring(val)
        if query == "" or string.find(string.lower(strVal), query, 1, true) then
            count += 1
            local selected = opts.IsSelected(val)
            local row = Utility.Create("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = selected and Themes.GetColor("Accent") or Themes.GetColor("SurfaceHover"),
                BackgroundTransparency = selected and 0.80 or 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 148,
                Parent = scroll,
            })
            Utility.Corner(row, 6)

            local check = Icons.Create(row, "check", 12, Themes.GetColor("Accent"), 149)
            if check then
                check.Position = UDim2.new(0, 8, 0.5, 0)
                check.AnchorPoint = Vector2.new(0, 0.5)
                check.ImageTransparency = selected and 0 or 1
            end

            local lbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -30, 1, 0),
                Position = UDim2.new(0, 26, 0, 0),
                BackgroundTransparency = 1,
                Text = strVal,
                TextColor3 = selected and Themes.GetColor("Text") or Themes.GetColor("TextMuted"),
                Font = selected and Themes.FontBold or Themes.Font,
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 149,
                Parent = row,
            })

            row.MouseEnter:Connect(function()
                if not opts.IsSelected(val) then
                    Utility.Tween(row, 0.1, { BackgroundTransparency = 0.25 })
                end
            end)
            row.MouseLeave:Connect(function()
                if not opts.IsSelected(val) then
                    Utility.Tween(row, 0.1, { BackgroundTransparency = 1 })
                end
            end)
            row.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                opts.OnSelect(val)
                if isMulti then
                    local nowSel = opts.IsSelected(val)
                    if check then
                        Utility.Tween(check, 0.12, { ImageTransparency = nowSel and 0 or 1 })
                    end
                    lbl.TextColor3 = nowSel and Themes.GetColor("Text") or Themes.GetColor("TextMuted")
                    lbl.Font = nowSel and Themes.FontBold or Themes.Font
                    row.BackgroundColor3 = nowSel and Themes.GetColor("Accent") or Themes.GetColor("SurfaceHover")
                    row.BackgroundTransparency = nowSel and 0.80 or 1
                else
                    self:Close(false)
                end
            end)
        end
    end

    if count == 0 then
        local empty = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            Text = "No options found",
            TextColor3 = Themes.GetColor("TextDim"),
            Font = Themes.Font,
            TextSize = 11,
            ZIndex = 149,
            Parent = scroll,
        })
    end
end

-- ============================================================================
-- HSV COLOR PICKER POPOVER (2D SV Map + Hue + Alpha + Hex + Swatches + Rainbow)
-- ============================================================================
local SWATCHES = {
    Color3.fromRGB(99, 102, 241),
    Color3.fromRGB(59, 130, 246),
    Color3.fromRGB(139, 92, 246),
    Color3.fromRGB(52, 211, 153),
    Color3.fromRGB(245, 158, 11),
    Color3.fromRGB(244, 63, 94),
    Color3.fromRGB(241, 245, 249),
    Color3.fromRGB(24, 24, 27),
}

function Popovers:OpenColorPicker(owner, anchorFrame, opts)
    if self:IsOpenFor(owner) then
        self:Close()
        return
    end
    self:Close()

    local hasAlpha = opts.Transparency ~= nil
    local width = 236
    local height = hasAlpha and 272 or 248

    self._blocker.Visible = true
    self._currentOwner = owner
    self._onClose = opts.OnClose

    local popup = Utility.Create("Frame", {
        Name = "ColorPickerPopover",
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 0.35,
        ZIndex = 146,
        Parent = self._layer,
    })
    local cpScale = Utility.Create("UIScale", { Scale = 0.92, Parent = popup })
    Themes.Register(popup, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(popup, 10)
    Utility.Tween(cpScale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Utility.Tween(popup, 0.2, { BackgroundTransparency = 0.02 })
    local stroke = Utility.Stroke(popup, Themes.GetColor("BorderStrong"), 1, 0.35)
    Themes.Register(stroke, { Color = "BorderStrong" })
    self._current = popup
    self:_positionPopup(popup, anchorFrame, width, height)

    local h, s, v = opts.Color:ToHSV()
    local alpha = opts.Transparency or 0

    -- Title
    local header = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -20, 0, 20),
        Position = UDim2.new(0, 10, 0, 8),
        BackgroundTransparency = 1,
        Text = tostring(opts.Title or "Color Picker"),
        Font = Themes.FontBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(header, { TextColor3 = "Text" })

    -- 2D SV Picker Box
    local svBox = Utility.Create("ImageButton", {
        Size = UDim2.fromOffset(186, 130),
        Position = UDim2.fromOffset(10, 32),
        BackgroundColor3 = Color3.fromHSV(h, 1, 1),
        AutoButtonColor = false,
        Image = "",
        ZIndex = 147,
        Parent = popup,
    })
    Utility.Corner(svBox, 6)

    -- White horizontal gradient (saturation)
    local satLayer = Utility.Create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
        ZIndex = 148,
        Parent = svBox,
    })
    Utility.Corner(satLayer, 6)
    Utility.Create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Rotation = 0,
        Parent = satLayer,
    })

    -- Black vertical gradient (value)
    local valLayer = Utility.Create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BorderSizePixel = 0,
        ZIndex = 149,
        Parent = svBox,
    })
    Utility.Corner(valLayer, 6)
    Utility.Create("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(1, 0),
        }),
        Rotation = 90,
        Parent = valLayer,
    })

    local svCursor = Utility.Create("Frame", {
        Size = UDim2.fromOffset(12, 12),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(s, 1 - v),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BackgroundTransparency = 0.2,
        ZIndex = 150,
        Parent = svBox,
    })
    Utility.Corner(svCursor, 6)
    Utility.Stroke(svCursor, Color3.fromRGB(0, 0, 0), 1.5, 0.1)

    -- Hue vertical spectrum bar
    local hueBar = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(22, 130),
        Position = UDim2.fromOffset(204, 32),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        Text = "",
        AutoButtonColor = false,
        ZIndex = 147,
        Parent = popup,
    })
    Utility.Corner(hueBar, 6)
    Utility.Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 0, 0)),
            ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
            ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
            ColorSequenceKeypoint.new(0.50, Color3.fromRGB(0, 255, 255)),
            ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
            ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
            ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 0, 0)),
        }),
        Rotation = 90,
        Parent = hueBar,
    })

    local hueCursor = Utility.Create("Frame", {
        Size = UDim2.new(1, 4, 0, 4),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, h, 0),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 149,
        Parent = hueBar,
    })
    Utility.Corner(hueCursor, 2)
    Utility.Stroke(hueCursor, Color3.fromRGB(0, 0, 0), 1, 0.2)

    -- Optional Alpha slider
    local yCursor = 170
    local alphaFill, alphaCursor
    if hasAlpha then
        local alphaBar = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(216, 14),
            Position = UDim2.fromOffset(10, yCursor),
            BackgroundColor3 = Themes.GetColor("InputBackground"),
            Text = "",
            AutoButtonColor = false,
            ZIndex = 147,
            Parent = popup,
        })
        Utility.Corner(alphaBar, 5)
        Utility.Stroke(alphaBar, Themes.GetColor("Border"), 1, 0.35)

        alphaFill = Utility.Create("Frame", {
            Size = UDim2.new(1 - alpha, 0, 1, 0),
            BackgroundColor3 = Color3.fromHSV(h, s, v),
            ZIndex = 148,
            Parent = alphaBar,
        })
        Utility.Corner(alphaFill, 5)

        alphaCursor = Utility.Create("Frame", {
            Size = UDim2.fromOffset(4, 18),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1 - alpha, 0, 0.5, 0),
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            ZIndex = 149,
            Parent = alphaBar,
        })
        Utility.Corner(alphaCursor, 2)

        local draggingAlpha = false
        local function updateAlpha(xPos)
            local rel = math.clamp((xPos - alphaBar.AbsolutePosition.X) / alphaBar.AbsoluteSize.X, 0, 1)
            alpha = Utility.Round(1 - rel, 2)
            alphaFill.Size = UDim2.new(1 - alpha, 0, 1, 0)
            alphaCursor.Position = UDim2.new(1 - alpha, 0, 0.5, 0)
            opts.OnChanged(Color3.fromHSV(h, s, v), alpha)
        end

        alphaBar.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingAlpha = true
                updateAlpha(inp.Position.X)
            end
        end)
        table.insert(self._popupConns, UserInputService.InputChanged:Connect(function(inp)
            if draggingAlpha and popup.Parent and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                updateAlpha(inp.Position.X)
            end
        end))
        table.insert(self._popupConns, UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingAlpha = false
            end
        end))
        yCursor += 22
    end

    -- Hex input + Copy button + Preview swatch
    local preview = Utility.Create("Frame", {
        Size = UDim2.fromOffset(26, 26),
        Position = UDim2.fromOffset(10, yCursor),
        BackgroundColor3 = Color3.fromHSV(h, s, v),
        ZIndex = 147,
        Parent = popup,
    })
    Utility.Corner(preview, 6)
    Utility.Stroke(preview, Themes.GetColor("Border"), 1, 0.3)

    local hexWrap = Utility.Create("Frame", {
        Size = UDim2.fromOffset(124, 26),
        Position = UDim2.fromOffset(42, yCursor),
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(hexWrap, { BackgroundColor3 = "InputBackground" })
    Utility.Corner(hexWrap, 6)
    Utility.Stroke(hexWrap, Themes.GetColor("Border"), 1, 0.4)

    local hexInput = Utility.Create("TextBox", {
        Size = UDim2.new(1, -12, 1, 0),
        Position = UDim2.new(0, 6, 0, 0),
        BackgroundTransparency = 1,
        Text = Utility.ColorToHex(Color3.fromHSV(h, s, v)),
        Font = Themes.FontMono,
        TextSize = 12,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 148,
        Parent = hexWrap,
    })
    Themes.Register(hexInput, { TextColor3 = "Text" })

    local copyBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(54, 26),
        Position = UDim2.fromOffset(172, yCursor),
        Text = "Copy",
        Font = Themes.FontBold,
        TextSize = 11,
        AutoButtonColor = false,
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(copyBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "Text" })
    Utility.Corner(copyBtn, 6)
    copyBtn.MouseButton1Click:Connect(function()
        Services.CopyToClipboard(hexInput.Text)
        copyBtn.Text = "Copied!"
        task.delay(1, function()
            if copyBtn and copyBtn.Parent then copyBtn.Text = "Copy" end
        end)
    end)

    yCursor += 34

    -- Quick Swatches Row
    local swatchRow = Utility.Create("Frame", {
        Size = UDim2.fromOffset(216, 22),
        Position = UDim2.fromOffset(10, yCursor),
        BackgroundTransparency = 1,
        ZIndex = 147,
        Parent = popup,
    })
    Utility.ListLayout(swatchRow, 6, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center)

    local function syncUI(fire)
        local c = Color3.fromHSV(h, s, v)
        svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
        svCursor.Position = UDim2.fromScale(s, 1 - v)
        hueCursor.Position = UDim2.new(0.5, 0, h, 0)
        preview.BackgroundColor3 = c
        if alphaFill then alphaFill.BackgroundColor3 = c end
        hexInput.Text = Utility.ColorToHex(c)
        if fire then
            opts.OnChanged(c, hasAlpha and alpha or nil)
        end
    end

    for _, swColor in ipairs(SWATCHES) do
        local sw = Utility.Create("TextButton", {
            Size = UDim2.fromOffset(21, 21),
            BackgroundColor3 = swColor,
            Text = "",
            AutoButtonColor = false,
            ZIndex = 148,
            Parent = swatchRow,
        })
        Utility.Corner(sw, 5)
        Utility.Stroke(sw, Color3.fromRGB(255, 255, 255), 1, 0.72)
        sw.MouseButton1Click:Connect(function()
            h, s, v = swColor:ToHSV()
            syncUI(true)
        end)
    end

    hexInput.FocusLost:Connect(function()
        local parsed = Utility.HexToColor(hexInput.Text)
        if parsed then
            h, s, v = parsed:ToHSV()
            syncUI(true)
        else
            hexInput.Text = Utility.ColorToHex(Color3.fromHSV(h, s, v))
        end
    end)

    local draggingSV = false
    local draggingHue = false

    local function updateSV(pos)
        s = math.clamp((pos.X - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X, 0, 1)
        v = 1 - math.clamp((pos.Y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y, 0, 1)
        syncUI(true)
    end

    local function updateHue(pos)
        h = math.clamp((pos.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y, 0, 0.999)
        syncUI(true)
    end

    svBox.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            draggingSV = true
            updateSV(inp.Position)
        end
    end)
    hueBar.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            draggingHue = true
            updateHue(inp.Position)
        end
    end)
    table.insert(self._popupConns, UserInputService.InputChanged:Connect(function(inp)
        if not popup.Parent then return end
        if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
            if draggingSV then updateSV(inp.Position) end
            if draggingHue then updateHue(inp.Position) end
        end
    end))
    table.insert(self._popupConns, UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            draggingSV = false
            draggingHue = false
        end
    end))
end

-- ============================================================================
-- KEYBIND MODE CONTEXT MENU
-- ============================================================================
function Popovers:OpenKeybindMenu(owner, anchorFrame, currentMode, onSelect)
    if self:IsOpenFor(owner) then
        self:Close()
        return
    end
    self:Close()

    local modes = { "Toggle", "Hold", "Always", "Clear" }
    local width = 104
    local height = #modes * 26 + 10

    self._blocker.Visible = true
    self._currentOwner = owner

    local popup = Utility.Create("Frame", {
        Name = "KeybindModePopover",
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 0.35,
        ZIndex = 146,
        Parent = self._layer,
    })
    local kbScale = Utility.Create("UIScale", { Scale = 0.92, Parent = popup })
    Themes.Register(popup, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(popup, 8)
    Utility.Tween(kbScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Utility.Tween(popup, 0.18, { BackgroundTransparency = 0.02 })
    Utility.Stroke(popup, Themes.GetColor("BorderStrong"), 1, 0.35)
    Utility.Padding(popup, 5, 5, 5, 5)
    Utility.ListLayout(popup, 2)
    self._current = popup
    self:_positionPopup(popup, anchorFrame, width, height)

    for _, mode in ipairs(modes) do
        local isCurrent = (mode == currentMode)
        local btn = Utility.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 24),
            BackgroundColor3 = isCurrent and Themes.GetColor("Accent") or Themes.GetColor("SurfaceHover"),
            BackgroundTransparency = isCurrent and 0.78 or 1,
            Text = mode,
            TextColor3 = (mode == "Clear") and Themes.GetColor("Danger") or (isCurrent and Themes.GetColor("Text") or Themes.GetColor("TextMuted")),
            Font = isCurrent and Themes.FontBold or Themes.Font,
            TextSize = 11,
            AutoButtonColor = false,
            ZIndex = 147,
            Parent = popup,
        })
        Utility.Corner(btn, 5)
        btn.MouseEnter:Connect(function()
            if not isCurrent then Utility.Tween(btn, 0.1, { BackgroundTransparency = 0.25 }) end
        end)
        btn.MouseLeave:Connect(function()
            if not isCurrent then Utility.Tween(btn, 0.1, { BackgroundTransparency = 1 }) end
        end)
        btn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            self:Close()
            onSelect(mode)
        end)
    end
end

-- ============================================================================
-- GENERIC CONTEXT MENU (Right-Click Pin to Favorites, etc.)
-- ============================================================================
function Popovers:OpenContextMenu(owner, anchorFrame, items)
    if self:IsOpenFor(owner) then
        self:Close(false)
        return
    end
    self:Close(true)
    if not items or #items == 0 then return end

    local width = 196
    local height = 10
    for _, item in ipairs(items) do
        if item.Divider then
            height += 9
        elseif item.Header then
            height += 22
        else
            height += 28
        end
    end
    self._blocker.Visible = true
    self._currentOwner = owner

    local popup = Utility.Create("Frame", {
        Name = "ContextMenuPopover",
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 0.35,
        ZIndex = 146,
        Parent = self._layer,
    })
    local sc = Utility.Create("UIScale", { Scale = 0.92, Parent = popup })
    Themes.Register(popup, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(popup, 9)
    local ctxStroke = Utility.Stroke(popup, Themes.GetColor("BorderStrong"), 1, 0.30)
    Themes.Register(ctxStroke, { Color = "BorderStrong" })
    Utility.Padding(popup, 5, 5, 5, 5)
    Utility.ListLayout(popup, 2)
    self._current = popup

    -- Position cleanly at cursor (DPI-scale & viewport clamped)
    local dpi = self:_getDPIScale()
    local mousePos = UserInputService:GetMouseLocation()
    local vp = Utility.GetViewportSize()
    local vpW = vp.X / dpi
    local vpH = vp.Y / dpi
    local mx = mousePos.X / dpi
    local my = mousePos.Y / dpi
    local x = math.clamp(mx + 4, 8, math.max(8, vpW - width - 10))
    local y = math.clamp(my + 4, 8, math.max(8, vpH - height - 10))
    popup.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))

    Utility.Tween(sc, 0.18, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Utility.Tween(popup, 0.16, { BackgroundTransparency = 0.02 })

    for _, item in ipairs(items) do
        if item.Divider then
            local divWrap = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 7),
                BackgroundTransparency = 1,
                ZIndex = 147,
                Parent = popup,
            })
            local line = Utility.Create("Frame", {
                Size = UDim2.new(1, -10, 0, 1),
                Position = UDim2.new(0, 5, 0.5, 0),
                BorderSizePixel = 0,
                BackgroundTransparency = 0.45,
                ZIndex = 148,
                Parent = divWrap,
            })
            Themes.Register(line, { BackgroundColor3 = "Border" })
        elseif item.Header then
            local hLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -12, 0, 20),
                BackgroundTransparency = 1,
                Text = "  " .. tostring(item.Header),
                Font = Themes.FontBold,
                TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 147,
                Parent = popup,
            })
            Themes.Register(hLbl, { TextColor3 = "TextDim" })
        else
            local row = Utility.Create("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = Themes.GetColor("SurfaceHover"),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                ZIndex = 147,
                Parent = popup,
            })
            Utility.Corner(row, 6)

            local tx = 8
            if item.Icon then
                local ic = Icons.Create(row, item.Icon, 12, Themes.GetColor(item.Color or "Accent"), 148)
                if ic then
                    ic.Position = UDim2.new(0, 8, 0.5, 0)
                    ic.AnchorPoint = Vector2.new(0, 0.5)
                    tx = 26
                end
            end

            Utility.Create("TextLabel", {
                Size = UDim2.new(1, -(tx + 6), 1, 0),
                Position = UDim2.new(0, tx, 0, 0),
                BackgroundTransparency = 1,
                Text = tostring(item.Text or "Action"),
                TextColor3 = Themes.GetColor(item.Color or "Text"),
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 148,
                Parent = row,
            })

            row.MouseEnter:Connect(function()
                Utility.Tween(row, 0.1, { BackgroundTransparency = 0.2 })
            end)
            row.MouseLeave:Connect(function()
                Utility.Tween(row, 0.1, { BackgroundTransparency = 1 })
            end)
            row.MouseButton1Click:Connect(function()
                Utility.PlaySound("Click")
                self:Close(false)
                if type(item.Callback) == "function" then
                    task.spawn(item.Callback)
                end
            end)
        end
    end
end

-- ============================================================================
-- NOTIFICATION HISTORY CENTER POPOVER
-- ============================================================================
function Popovers:OpenNotificationCenter(owner, anchorFrame, notifSystem)
    if self:IsOpenFor(owner) then
        self:Close(false)
        return
    end
    self:Close(true)
    if notifSystem then notifSystem:MarkAllRead() end

    local width = 310
    local height = 310
    self._blocker.Visible = true
    self._currentOwner = owner

    local popup = Utility.Create("Frame", {
        Name = "NotifHistoryPopover",
        Size = UDim2.fromOffset(width, height),
        BackgroundTransparency = 0.35,
        ClipsDescendants = true,
        ZIndex = 146,
        Parent = self._layer,
    })
    local sc = Utility.Create("UIScale", { Scale = 0.93, Parent = popup })
    Themes.Register(popup, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(popup, 10)
    Utility.Stroke(popup, Themes.GetColor("BorderStrong"), 1, 0.32)
    self._current = popup
    self:_positionPopup(popup, anchorFrame, width, height)

    Utility.Tween(sc, 0.22, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Utility.Tween(popup, 0.2, { BackgroundTransparency = 0.02 })

    -- Header
    local hdr = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        ZIndex = 147,
        Parent = popup,
    })
    local bellIc = Icons.Create(hdr, "bell", 13, Themes.GetColor("Accent"), 148)
    if bellIc then
        bellIc.Position = UDim2.new(0, 12, 0.5, 0)
        bellIc.AnchorPoint = Vector2.new(0, 0.5)
    end
    local hTitle = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -110, 1, 0),
        Position = UDim2.new(0, 32, 0, 0),
        BackgroundTransparency = 1,
        Text = Locale.T("NotificationsTitle"),
        Font = Themes.FontBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 148,
        Parent = hdr,
    })
    Themes.Register(hTitle, { TextColor3 = "Text" })

    local clearBtn = Utility.Create("TextButton", {
        Size = UDim2.fromOffset(66, 22),
        Position = UDim2.new(1, -10, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Text = Locale.T("ClearAll"),
        Font = Themes.FontBold,
        TextSize = 10,
        AutoButtonColor = false,
        ZIndex = 148,
        Parent = hdr,
    })
    Themes.Register(clearBtn, { BackgroundColor3 = "SurfaceHover", TextColor3 = "TextMuted" })
    Utility.Corner(clearBtn, 6)

    local sep = Utility.Create("Frame", {
        Size = UDim2.new(1, -16, 0, 1),
        Position = UDim2.new(0, 8, 0, 36),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.55,
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(sep, { BackgroundColor3 = "Border" })

    local scroll = Utility.Create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, -38),
        Position = UDim2.new(0, 0, 0, 38),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 147,
        Parent = popup,
    })
    Themes.Register(scroll, { ScrollBarImageColor3 = "Accent" })
    Utility.Padding(scroll, 8, 10, 10, 10)
    Utility.ListLayout(scroll, 6)

    local function renderHistory()
        for _, c in ipairs(scroll:GetChildren()) do
            if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
        end
        local list = notifSystem and notifSystem:GetHistory() or {}
        if #list == 0 then
            local empty = Utility.Create("TextLabel", {
                Size = UDim2.new(1, 0, 0, 60),
                BackgroundTransparency = 1,
                Text = Locale.T("NoNotifications"),
                Font = Themes.Font,
                TextSize = 12,
                ZIndex = 148,
                Parent = scroll,
            })
            Themes.Register(empty, { TextColor3 = "TextDim" })
            return
        end

        for _, entry in ipairs(list) do
            local row = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                ZIndex = 148,
                Parent = scroll,
            })
            Themes.Register(row, { BackgroundColor3 = "InputBackground" })
            Utility.Corner(row, 7)
            Utility.Stroke(row, Themes.GetColor("Border"), 1, 0.45)

            local col = Themes.GetColor(entry.Token or "Accent")
            local bar = Utility.Create("Frame", {
                Size = UDim2.new(0, 3, 1, -10),
                Position = UDim2.new(0, 0, 0, 5),
                BackgroundColor3 = col,
                BorderSizePixel = 0,
                ZIndex = 149,
                Parent = row,
            })
            Utility.Corner(bar, 2)

            local inner = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 149,
                Parent = row,
            })
            Utility.Padding(inner, 7, 8, 7, 10)
            Utility.ListLayout(inner, 2)

            local topRow = Utility.Create("Frame", {
                Size = UDim2.new(1, 0, 0, 14),
                BackgroundTransparency = 1,
                ZIndex = 150,
                Parent = inner,
            })
            local tLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(1, -52, 1, 0),
                BackgroundTransparency = 1,
                Text = entry.Title or "Notification",
                Font = Themes.FontBold,
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                ZIndex = 150,
                Parent = topRow,
            })
            Themes.Register(tLbl, { TextColor3 = "Text" })

            local timeLbl = Utility.Create("TextLabel", {
                Size = UDim2.new(0, 50, 1, 0),
                Position = UDim2.new(1, -50, 0, 0),
                BackgroundTransparency = 1,
                Text = entry.TimeStr or "",
                Font = Themes.FontMono,
                TextSize = 9,
                TextXAlignment = Enum.TextXAlignment.Right,
                ZIndex = 150,
                Parent = topRow,
            })
            Themes.Register(timeLbl, { TextColor3 = "TextDim" })

            if entry.Description and entry.Description ~= "" then
                local dLbl = Utility.Create("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Text = entry.Description,
                    Font = Themes.Font,
                    TextSize = 10,
                    TextWrapped = true,
                    RichText = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 150,
                    Parent = inner,
                })
                Themes.Register(dLbl, { TextColor3 = "TextMuted" })
            end
        end
    end

    clearBtn.MouseButton1Click:Connect(function()
        Utility.PlaySound("Click")
        if notifSystem then notifSystem:ClearHistory() end
        renderHistory()
    end)

    renderHistory()
end

return Popovers
