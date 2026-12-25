-- ExiumHub UI Library | Systems/Tooltip.lua
-- Smooth cursor-following tooltip card with viewport clamping

local Services = __exium_require("Core/Services")
local Utility = __exium_require("Core/Utility")
local Themes = __exium_require("Core/Themes")

local UserInputService = Services.UserInputService

local Tooltip = {}
Tooltip.__index = Tooltip

function Tooltip.new(screenGui, connMgr)
    local self = setmetatable({
        _visible = false,
        _owner = nil,
    }, Tooltip)

    self._frame = Utility.Create("Frame", {
        Name = "ExiumTooltip",
        Size = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 0.05,
        Visible = false,
        ZIndex = 200,
        Parent = screenGui,
    })
    Themes.Register(self._frame, { BackgroundColor3 = "SurfaceElevated" })
    Utility.Corner(self._frame, 7)
    local stroke = Utility.Stroke(self._frame, Themes.GetColor("Border"), 1, 0.25)
    Themes.Register(stroke, { Color = "Border" })
    Utility.Padding(self._frame, 6, 10, 6, 10)

    self._label = Utility.Create("TextLabel", {
        Size = UDim2.fromOffset(0, 0),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        Text = "",
        Font = Themes.Font,
        TextSize = 12,
        TextWrapped = true,
        RichText = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 201,
        Parent = self._frame,
    })
    Utility.Create("UISizeConstraint", {
        MaxSize = Vector2.new(280, 200),
        Parent = self._label,
    })
    Themes.Register(self._label, { TextColor3 = "Text" })

    local moveConn = UserInputService.InputChanged:Connect(function(input)
        if self._visible and input.UserInputType == Enum.UserInputType.MouseMovement then
            self:_updatePosition()
        end
    end)
    if connMgr then connMgr:Add(moveConn) end

    return self
end

function Tooltip:_updatePosition()
    local gui = self._frame and self._frame.Parent
    local scaler = gui and gui:FindFirstChild("ExiumDPIScale")
    local dpi = (scaler and scaler:IsA("UIScale") and scaler.Scale > 0) and scaler.Scale or 1

    local mousePos = UserInputService:GetMouseLocation()
    local vp = Utility.GetViewportSize()
    local size = self._frame.AbsoluteSize
    local x = mousePos.X + 14
    local y = mousePos.Y + 18
    if x + size.X + 10 > vp.X then
        x = math.max(8, mousePos.X - size.X - 14)
    end
    if y + size.Y + 10 > vp.Y then
        y = math.max(8, mousePos.Y - size.Y - 12)
    end
    self._frame.Position = UDim2.fromOffset(math.floor(x / dpi + 0.5), math.floor(y / dpi + 0.5))
end

function Tooltip:Show(owner, text)
    if not text or tostring(text) == "" then return end
    self._owner = owner
    self._label.Text = tostring(text)
    self._visible = true
    self._frame.Visible = true
    self:_updatePosition()
end

function Tooltip:Hide(owner)
    if owner and self._owner ~= owner then return end
    self._visible = false
    self._owner = nil
    self._frame.Visible = false
end

function Tooltip:Bind(target, textOrGetter)
    if not target then return end
    target.MouseEnter:Connect(function()
        local txt = (type(textOrGetter) == "function") and textOrGetter() or textOrGetter
        if txt and txt ~= "" then
            self:Show(target, txt)
        end
    end)
    target.MouseLeave:Connect(function()
        self:Hide(target)
    end)
    target.AncestryChanged:Connect(function(_, parent)
        if not parent then
            self:Hide(target)
        end
    end)
end

return Tooltip
