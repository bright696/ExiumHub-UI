-- ExiumHub UI Library | Systems/Dialog.lua
-- Centered confirmation / prompt modal dialogs with dimmed backdrop

local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")
local Icons = __exium_require("Core/Icons")

local Dialog = {}
Dialog.__index = Dialog

function Dialog.new(screenGui)
    return setmetatable({
        _gui = screenGui,
        _active = nil,
    }, Dialog)
end

function Dialog:Show(cfg)
    cfg = cfg or {}
    if self._active and self._active.Parent then
        self._active:Destroy()
    end

    local backdrop = Utility.Create("TextButton", {
        Name = "ExiumDialogBackdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 160,
        Parent = self._gui,
    })
    self._active = backdrop

    local modal = Utility.Create("Frame", {
        Name = "DialogCard",
        Size = UDim2.fromOffset(380, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 0.04,
        ZIndex = 162,
        Parent = backdrop,
    })
    Themes.Register(modal, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(modal, 12)
    local stroke = Utility.Stroke(modal, Themes.GetColor("Border"), 1, 0.2)
    Themes.Register(stroke, { Color = "Border" })
    local scale = Utility.Create("UIScale", { Scale = 0.92, Parent = modal })

    local container = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        ZIndex = 163,
        Parent = modal,
    })
    Utility.Padding(container, 18, 20, 18, 20)
    Utility.ListLayout(container, 12)

    -- Header
    local header = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 164,
        Parent = container,
    })
    local titleOffset = 0
    if cfg.Icon then
        local iconBox = Utility.Create("Frame", {
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = Themes.GetColor("Accent"),
            BackgroundTransparency = 0.82,
            ZIndex = 164,
            Parent = header,
        })
        Utility.Corner(iconBox, 6)
        local ic = Icons.Create(iconBox, cfg.Icon, 14, Themes.GetColor("Accent"), 165)
        if ic then
            ic.Position = UDim2.fromScale(0.5, 0.5)
            ic.AnchorPoint = Vector2.new(0.5, 0.5)
        end
        titleOffset = 32
    end

    local titleLbl = Utility.Create("TextLabel", {
        Size = UDim2.new(1, -titleOffset, 1, 0),
        Position = UDim2.new(0, titleOffset, 0, 0),
        BackgroundTransparency = 1,
        Text = tostring(cfg.Title or "Confirm Action"),
        Font = Themes.FontBold,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 164,
        Parent = header,
    })
    Themes.Register(titleLbl, { TextColor3 = "Text" })

    -- Content
    if cfg.Content or cfg.Description then
        local bodyLbl = Utility.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = tostring(cfg.Content or cfg.Description),
            Font = Themes.Font,
            TextSize = 13,
            TextWrapped = true,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 164,
            Parent = container,
        })
        Themes.Register(bodyLbl, { TextColor3 = "TextMuted" })
    end

    -- Optional prompt input
    local inputBox = nil
    if cfg.Input then
        local inpCfg = (type(cfg.Input) == "table") and cfg.Input or {}
        local inpFrame = Utility.Create("Frame", {
            Size = UDim2.new(1, 0, 0, 34),
            ZIndex = 164,
            Parent = container,
        })
        Themes.Register(inpFrame, { BackgroundColor3 = "InputBackground" })
        Utility.Corner(inpFrame, 7)
        Utility.Stroke(inpFrame, Themes.GetColor("Border"), 1, 0.35)
        inputBox = Utility.Create("TextBox", {
            Size = UDim2.new(1, -18, 1, 0),
            Position = UDim2.new(0, 9, 0, 0),
            BackgroundTransparency = 1,
            Text = tostring(inpCfg.Default or ""),
            PlaceholderText = tostring(inpCfg.Placeholder or "Enter value..."),
            Font = Themes.Font,
            TextSize = 13,
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 165,
            Parent = inpFrame,
        })
        Themes.Register(inputBox, { TextColor3 = "Text", PlaceholderColor3 = "TextDim" })
    end

    local closed = false
    local function close()
        if closed then return end
        closed = true
        Utility.Tween(backdrop, 0.18, { BackgroundTransparency = 1 })
        Utility.Tween(scale, 0.18, { Scale = 0.92 })
        task.delay(0.19, function()
            if backdrop and backdrop.Parent then
                backdrop:Destroy()
            end
            if self._active == backdrop then
                self._active = nil
            end
        end)
    end

    if cfg.CloseOnBackdrop ~= false then
        backdrop.MouseButton1Click:Connect(close)
    end

    -- Buttons row
    local btnRow = Utility.Create("Frame", {
        Size = UDim2.new(1, 0, 0, 32),
        BackgroundTransparency = 1,
        ZIndex = 164,
        Parent = container,
    })
    Utility.ListLayout(btnRow, 8, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center)

    local buttons = cfg.Buttons
    if not buttons or #buttons == 0 then
        buttons = {
            { Text = "Cancel", Style = "Secondary" },
            { Text = "Confirm", Style = "Primary" },
        }
    end

    for _, bCfg in ipairs(buttons) do
        local style = bCfg.Style or "Secondary"
        local bgColor = Themes.GetColor("SurfaceHover")
        if style == "Primary" then
            bgColor = Themes.GetColor("Accent")
        elseif style == "Danger" then
            bgColor = Themes.GetColor("Danger")
        elseif style == "Success" then
            bgColor = Themes.GetColor("Success")
        end

        local btn = Utility.Create("TextButton", {
            Size = UDim2.new(0, 0, 0, 30),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = bgColor,
            Text = tostring(bCfg.Text or "OK"),
            TextColor3 = Color3.fromRGB(255, 255, 255),
            Font = Themes.FontBold,
            TextSize = 12,
            AutoButtonColor = false,
            ZIndex = 165,
            Parent = btnRow,
        })
        if style == "Secondary" then
            Themes.Register(btn, { TextColor3 = "Text" })
        end
        Utility.Corner(btn, 7)
        Utility.Padding(btn, 0, 14, 0, 14)

        btn.MouseEnter:Connect(function()
            Utility.Tween(btn, 0.12, { BackgroundColor3 = Utility.Lighten(bgColor, 0.1) })
        end)
        btn.MouseLeave:Connect(function()
            Utility.Tween(btn, 0.12, { BackgroundColor3 = bgColor })
        end)
        btn.MouseButton1Click:Connect(function()
            Utility.PlaySound("Click")
            local val = inputBox and inputBox.Text or nil
            if type(bCfg.Callback) == "function" then
                task.spawn(bCfg.Callback, val)
            end
            if bCfg.Close ~= false then
                close()
            end
        end)
    end

    -- Animate in
    Utility.Tween(backdrop, 0.2, { BackgroundTransparency = 0.45 })
    Utility.Tween(scale, 0.24, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    return { Close = close }
end

return Dialog
