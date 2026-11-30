local _, addon = ...

local ROW_HEIGHT = 38
local SCREEN_MARGIN = 80

function addon.CreateReminderDialog(options)
    local frame = CreateFrame("Frame", "AltismManagerForeverReminders", UIParent)
    frame:SetSize(500, 120)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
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
    titleBar:SetHeight(36)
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
    titleBar.title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    titleBar.title:SetPoint("CENTER")
    titleBar.title:SetText("Cooldown reminders")
    titleBar.title:SetTextColor(0.88, 0.81, 0.68)

    local closeButton = CreateFrame("Button", nil, titleBar)
    closeButton:SetSize(26, 26)
    closeButton:SetPoint("RIGHT", -6, 0)
    closeButton.label = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    closeButton.label:SetPoint("CENTER")
    closeButton.label:SetText("×")
    closeButton.label:SetTextColor(0.76, 0.68, 0.54)
    closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    local scrollFrame = CreateFrame("ScrollFrame", nil, frame)
    scrollFrame:SetPoint("TOPLEFT", 14, -44)
    scrollFrame:SetPoint("BOTTOMRIGHT", -14, 14)
    scrollFrame:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(1, 1)
    scrollFrame:SetScrollChild(content)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScroll() - delta * ROW_HEIGHT, range)))
    end)

    local dialog = {}
    local rows = {}

    local function SetRowText(row)
        local remaining = row.endTime - time()
        if remaining <= 0 then
            row.label:SetText(string.format(
                "|cffc4a978%s|r  %s  |cff8fba78Ready|r",
                row.characterName,
                row.cooldownName
            ))
        else
            local minutes = math.ceil(remaining / 60)
            row.label:SetText(string.format(
                "|cffc4a978%s|r  %s  |cffffb347in %dh %dm|r",
                row.characterName,
                row.cooldownName,
                math.floor(minutes / 60),
                minutes % 60
            ))
        end
    end

    local function EnsureRow(index)
        local row = rows[index]
        if row then
            return row
        end

        row = CreateFrame("Frame", nil, content)
        row:SetHeight(ROW_HEIGHT)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.label:SetJustifyH("LEFT")

        row.hideButton = CreateFrame("Button", nil, row)
        row.hideButton:SetSize(48, 24)
        row.hideButton:SetPoint("RIGHT", row, "RIGHT", -4, 0)
        row.hideButton.background = row.hideButton:CreateTexture(nil, "BACKGROUND")
        row.hideButton.background:SetAllPoints()
        row.hideButton.background:SetColorTexture(0.28, 0.21, 0.13, 0.75)
        row.hideButton.label = row.hideButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.hideButton.label:SetPoint("CENTER")
        row.hideButton.label:SetText("Hide")
        row.hideButton.label:SetTextColor(0.82, 0.75, 0.62)
        row.hideButton:SetScript("OnEnter", function(self)
            self.background:SetColorTexture(0.4, 0.3, 0.18, 0.95)
        end)
        row.hideButton:SetScript("OnLeave", function(self)
            self.background:SetColorTexture(0.28, 0.21, 0.13, 0.75)
        end)
        row.hideButton:SetScript("OnClick", function()
            options.onDismiss(row.cooldownKey, row.ignoreEndTime)
        end)
        rows[index] = row
        return row
    end

    function dialog:Update(alerts, showIfNeeded)
        if #alerts == 0 then
            frame:Hide()
            return
        end

        frame:SetHeight(math.min(
            58 + #alerts * ROW_HEIGHT,
            GetScreenHeight() - 2 * SCREEN_MARGIN
        ))
        content:SetSize(472, #alerts * ROW_HEIGHT)
        scrollFrame:SetVerticalScroll(0)
        for index, alert in ipairs(alerts) do
            local row = EnsureRow(index)
            row.cooldownKey = alert.cooldownKey
            row.ignoreEndTime = alert.ignoreEndTime
            row.characterName = alert.characterName
            row.cooldownName = alert.cooldownName
            row.endTime = alert.endTime
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
            row:SetWidth(472)
            row.label:ClearAllPoints()
            row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
            row.label:SetPoint("RIGHT", row.hideButton, "LEFT", -8, 0)
            SetRowText(row)
            row:Show()
        end
        for index = #alerts + 1, #rows do
            rows[index]:Hide()
        end

        if showIfNeeded or frame:IsShown() then
            frame:Show()
        end
    end

    function dialog:Hide()
        frame:Hide()
    end

    function dialog:IsShown()
        return frame:IsShown()
    end

    local elapsed = 0
    frame:SetScript("OnUpdate", function(_, delta)
        if not frame:IsShown() then
            return
        end
        elapsed = elapsed + delta
        if elapsed < 1 then
            return
        end
        elapsed = 0

        for _, row in ipairs(rows) do
            if row:IsShown() then
                SetRowText(row)
            end
        end
    end)

    frame:Hide()
    return dialog
end
