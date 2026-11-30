local _, addon = ...

local SCALE = addon.C.displayScale
local SCREEN_MARGIN = 80

function addon.CreateSettingsDialog(options)
    local frame = CreateFrame("Frame", "AltismManagerForeverSettings", UIParent)
    frame:SetSize(520, 360)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame.background = frame:CreateTexture(nil, "BACKGROUND")
    frame.background:SetAllPoints()
    frame.background:SetColorTexture(0.045, 0.035, 0.025, 0.98)
    frame.border = frame:CreateTexture(nil, "BORDER")
    frame.border:SetPoint("TOPLEFT")
    frame.border:SetPoint("BOTTOMRIGHT")
    frame.border:SetColorTexture(0.29, 0.22, 0.13, 0.95)
    frame.interior = frame:CreateTexture(nil, "ARTWORK")
    frame.interior:SetPoint("TOPLEFT", 1, -1)
    frame.interior:SetPoint("BOTTOMRIGHT", -1, 1)
    frame.interior:SetColorTexture(0.045, 0.035, 0.025, 1)

    local titleBar = CreateFrame("Frame", nil, frame)
    titleBar:SetPoint("TOPLEFT", 1, -1)
    titleBar:SetPoint("TOPRIGHT", -1, -1)
    titleBar:SetHeight(40)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    titleBar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    titleBar.background = titleBar:CreateTexture(nil, "BACKGROUND")
    titleBar.background:SetAllPoints()
    titleBar.background:SetColorTexture(0.105, 0.075, 0.045, 1)
    titleBar.title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleBar.title:SetPoint("CENTER")
    titleBar.title:SetText("Altism Manager Settings")
    titleBar.title:SetTextColor(0.88, 0.81, 0.68)

    local closeButton = CreateFrame("Button", nil, titleBar)
    closeButton:SetSize(26, 26)
    closeButton:SetPoint("RIGHT", -7, 0)
    closeButton.label = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    closeButton.label:SetPoint("CENTER")
    closeButton.label:SetText("×")
    closeButton.label:SetTextColor(0.76, 0.68, 0.54)
    closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    local scrollFrame = CreateFrame("ScrollFrame", nil, frame)
    scrollFrame:SetPoint("TOPLEFT", 14, -50)
    scrollFrame:SetPoint("BOTTOMRIGHT", -14, 50)
    scrollFrame:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(1, 1)
    scrollFrame:SetScrollChild(content)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScroll() - delta * 32, range)))
    end)

    local doneButton = CreateFrame("Button", nil, frame)
    doneButton:SetSize(84, 28)
    doneButton:SetPoint("BOTTOMRIGHT", -14, 12)
    doneButton.background = doneButton:CreateTexture(nil, "BACKGROUND")
    doneButton.background:SetAllPoints()
    doneButton.background:SetColorTexture(0.28, 0.21, 0.13, 0.9)
    doneButton.label = doneButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    doneButton.label:SetPoint("CENTER")
    doneButton.label:SetText("Done")
    doneButton.label:SetTextColor(0.88, 0.81, 0.68)
    doneButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    local scaleRow = CreateFrame("Frame", nil, content)
    scaleRow:SetHeight(58)
    scaleRow.label = scaleRow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    scaleRow.label:SetPoint("LEFT", scaleRow, "LEFT", 8, 4)
    scaleRow.label:SetText("Dialog scale")

    local scaleSlider = CreateFrame("Slider", nil, scaleRow)
    scaleSlider:SetPoint("LEFT", scaleRow, "LEFT", 132, 4)
    scaleSlider:SetSize(250, 16)
    scaleSlider:SetOrientation("HORIZONTAL")
    scaleSlider:SetMinMaxValues(SCALE.minimum, SCALE.maximum)
    scaleSlider:SetValueStep(SCALE.step)
    scaleSlider:SetObeyStepOnDrag(true)
    scaleSlider.track = scaleSlider:CreateTexture(nil, "BACKGROUND")
    scaleSlider.track:SetPoint("LEFT", scaleSlider, "LEFT", 0, 0)
    scaleSlider.track:SetPoint("RIGHT", scaleSlider, "RIGHT", 0, 0)
    scaleSlider.track:SetHeight(4)
    scaleSlider.track:SetColorTexture(0.29, 0.22, 0.13, 1)
    scaleSlider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")

    scaleSlider.valueLabel = scaleRow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    scaleSlider.valueLabel:SetPoint("LEFT", scaleSlider, "RIGHT", 10, 0)
    scaleSlider:SetScript("OnValueChanged", function(self, value)
        local scale = math.floor(value * 20 + 0.5) / 20
        self.valueLabel:SetText(string.format("%d%%", math.floor(scale * 100 + 0.5)))
        if not self.settingValue then
            options.onScaleChanged(scale)
        end
    end)

    scaleRow.lowLabel = scaleRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleRow.lowLabel:SetPoint("TOPLEFT", scaleSlider, "BOTTOMLEFT", 0, -4)
    scaleRow.lowLabel:SetText(string.format("%d%%", math.floor(SCALE.minimum * 100 + 0.5)))
    scaleRow.lowLabel:SetTextColor(0.65, 0.56, 0.43)
    scaleRow.highLabel = scaleRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    scaleRow.highLabel:SetPoint("TOPRIGHT", scaleSlider, "BOTTOMRIGHT", 0, -4)
    scaleRow.highLabel:SetText(string.format("%d%%", math.floor(SCALE.maximum * 100 + 0.5)))
    scaleRow.highLabel:SetTextColor(0.65, 0.56, 0.43)

    local dialog = {}
    local orderRows = {}
    local visibilityRows = {}
    local headings = {}

    local function CreateHeading(key, text)
        local heading = headings[key]
        if not heading then
            heading = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            heading:SetTextColor(0.82, 0.72, 0.54)
            headings[key] = heading
        end
        heading:SetText(text)
        heading:Show()
        return heading
    end

    local function CreateOrderButton(parent, text, anchorX)
        local button = CreateFrame("Button", nil, parent)
        button:SetSize(50, 24)
        button:SetPoint("RIGHT", parent, "RIGHT", anchorX, 0)
        button.background = button:CreateTexture(nil, "BACKGROUND")
        button.background:SetAllPoints()
        button.background:SetColorTexture(0.22, 0.17, 0.11, 0.85)
        button.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        button.label:SetPoint("CENTER")
        button.label:SetText(text)
        button.label:SetTextColor(0.82, 0.75, 0.62)
        button:SetScript("OnEnter", function(self)
            if self:IsEnabled() then
                self.background:SetColorTexture(0.4, 0.3, 0.18, 0.95)
            end
        end)
        button:SetScript("OnLeave", function(self)
            self.background:SetColorTexture(0.22, 0.17, 0.11, 0.85)
        end)
        return button
    end

    local function EnsureOrderRow(index)
        local row = orderRows[index]
        if row then
            return row
        end

        row = CreateFrame("Frame", nil, content)
        row:SetHeight(30)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.label:SetJustifyH("LEFT")
        row.upButton = CreateOrderButton(row, "Up", -108)
        row.downButton = CreateOrderButton(row, "Down", -4)
        row.label:SetPoint("RIGHT", row.upButton, "LEFT", -8, 0)
        row.upButton:SetScript("OnClick", function()
            options.onMoveCharacter(row.orderIndex, -1)
            dialog:Refresh()
        end)
        row.downButton:SetScript("OnClick", function()
            options.onMoveCharacter(row.orderIndex, 1)
            dialog:Refresh()
        end)
        orderRows[index] = row
        return row
    end

    local function EnsureVisibilityRow(index)
        local row = visibilityRows[index]
        if row then
            return row
        end

        row = CreateFrame("Frame", nil, content)
        row:SetHeight(28)
        row.checkbox = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
        row.checkbox:SetSize(24, 24)
        row.checkbox:SetPoint("LEFT", row, "LEFT", 2, 0)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.checkbox, "RIGHT", 4, 0)
        row.label:SetJustifyH("LEFT")
        row.checkbox:SetScript("OnClick", function(self)
            self.onSettingChanged(self:GetChecked() and true or false)
        end)
        visibilityRows[index] = row
        return row
    end

    local function PlaceHeading(key, text, y)
        local heading = CreateHeading(key, text)
        heading:ClearAllPoints()
        heading:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -y)
        heading:SetSize(476, 22)
        return y + 26
    end

    function dialog:Refresh()
        local y = 8
        local characters = options.getCharacters()
        y = PlaceHeading("character_order", "Character display order", y)
        if #characters == 0 then
            local empty = headings.no_characters
            if not empty then
                empty = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                empty:SetTextColor(0.65, 0.56, 0.43)
                headings.no_characters = empty
            end
            empty:ClearAllPoints()
            empty:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -y)
            empty:SetText("Character order will appear here after characters are recorded.")
            empty:Show()
            y = y + 24
        else
            if headings.no_characters then
                headings.no_characters:Hide()
            end
            for index, character in ipairs(characters) do
                local row = EnsureOrderRow(index)
                row.orderIndex = index
                row.label:SetText(options.getCharacterName(character))
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
                row:SetWidth(492)
                row.upButton:SetEnabled(index > 1)
                row.downButton:SetEnabled(index < #characters)
                row:Show()
                y = y + 30
            end
            for index = #characters + 1, #orderRows do
                orderRows[index]:Hide()
            end
        end

        y = y + 8
        y = PlaceHeading("visible_rows", "Visible rows", y)
        local rowOptions = options.getRowOptions()
        for index, rowOption in ipairs(rowOptions) do
            local row = EnsureVisibilityRow(index)
            local settingKey = rowOption.key
            row.checkbox.onSettingChanged = function(isChecked)
                options.onRowVisibilityChanged(settingKey, isChecked)
            end
            row.checkbox:SetChecked(options.isRowVisible(settingKey))
            row.label:SetText(rowOption.label)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
            row:SetWidth(492)
            row:Show()
            y = y + 28
        end

        y = y + 8
        y = PlaceHeading("appearance", "Appearance", y)
        scaleRow:ClearAllPoints()
        scaleRow:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        scaleRow:SetWidth(492)
        scaleSlider.settingValue = true
        scaleSlider:SetValue(options.getScale())
        scaleSlider.settingValue = false
        scaleRow:Show()
        y = y + 58

        y = y + 8
        y = PlaceHeading("alerts", "Reminders", y)
        local alertRow = EnsureVisibilityRow(#rowOptions + 1)
        alertRow.checkbox.onSettingChanged = function(isChecked)
            options.onAlertsChanged(isChecked)
        end
        alertRow.checkbox:SetChecked(options.areAlertsEnabled())
        alertRow.label:SetText("Show ready/soon cooldown reminders")
        alertRow:ClearAllPoints()
        alertRow:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
        alertRow:SetWidth(492)
        alertRow:Show()
        y = y + 28

        for index = #rowOptions + 2, #visibilityRows do
            visibilityRows[index]:Hide()
        end

        content:SetSize(492, y + 4)
        scrollFrame:SetVerticalScroll(0)
        local maxHeight = math.max(180, GetScreenHeight() - 2 * SCREEN_MARGIN)
        frame:SetHeight(math.min(100 + y, maxHeight))
    end

    function dialog:Show()
        self:Refresh()
        frame:Show()
    end

    function dialog:Toggle()
        if frame:IsShown() then
            frame:Hide()
        else
            self:Show()
        end
    end

    function dialog:IsShown()
        return frame:IsShown()
    end

    frame:Hide()
    return dialog
end
