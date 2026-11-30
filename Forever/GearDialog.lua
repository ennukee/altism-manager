local _, addon = ...

local ROW_HEIGHT = 46
local WIDTH = 740
local COLUMN_GAP = 12
local MIN_TWO_COLUMN_WIDTH = 620
local SCREEN_MARGIN = 80

local leftSlots = {
    [1] = true, [2] = true, [3] = true, [15] = true,
    [5] = true, [4] = true, [19] = true, [9] = true,
    [16] = true, [18] = true,
}

function addon.CreateGearDialog(options)
    local frame = CreateFrame("Frame", "AltismManagerForeverGear", UIParent)
    frame:SetSize(WIDTH, 500)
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
    titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    titleBar.background = titleBar:CreateTexture(nil, "BACKGROUND")
    titleBar.background:SetAllPoints()
    titleBar.background:SetColorTexture(0.105, 0.075, 0.045, 1)
    titleBar.title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleBar.title:SetPoint("CENTER")
    titleBar.title:SetTextColor(0.88, 0.81, 0.68)

    local closeButton = CreateFrame("Button", nil, titleBar)
    closeButton:SetSize(26, 26)
    closeButton:SetPoint("RIGHT", -7, 0)
    closeButton.label = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    closeButton.label:SetPoint("CENTER")
    closeButton.label:SetText("×")
    closeButton.label:SetTextColor(0.76, 0.68, 0.54)
    closeButton:SetScript("OnClick", function() frame:Hide() end)

    local message = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    message:SetPoint("TOPLEFT", 16, -48)
    message:SetPoint("TOPRIGHT", -16, -48)
    message:SetJustifyH("LEFT")
    message:SetWordWrap(false)

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", 14, -68)
    scroll:SetPoint("BOTTOMRIGHT", -14, 14)
    scroll:EnableMouseWheel(true)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH - 28, 1)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local position = self:GetVerticalScroll() - delta * ROW_HEIGHT
        self:SetVerticalScroll(math.max(0, math.min(position, self:GetVerticalScrollRange())))
    end)

    local rows = {}
    local columnCounts = { 0, 0 }
    for index, slot in ipairs(addon.gearSlots) do
        local row = CreateFrame("Button", nil, content)
        row.column = leftSlots[slot.id] and 1 or 2
        columnCounts[row.column] = columnCounts[row.column] + 1
        row.columnIndex = columnCounts[row.column]
        row:SetHeight(ROW_HEIGHT)
        row.background = row:CreateTexture(nil, "BACKGROUND")
        row.background:SetAllPoints()
        row.background:SetColorTexture(index % 2 == 0 and 0.085 or 0.07, 0.065, 0.047, 0.96)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(30, 30)
        row.icon:SetPoint("LEFT", 4, 0)
        row.slot = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.slot:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -3)
        row.slot:SetWidth(54)
        row.slot:SetJustifyH("LEFT")
        row.slot:SetWordWrap(false)
        row.slot:SetText(slot.label)
        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.name:SetPoint("TOPLEFT", row.slot, "TOPRIGHT", 2, 0)
        row.name:SetPoint("TOPRIGHT", row, "TOPRIGHT", -48, -3)
        row.name:SetHeight(13)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row.level = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.level:SetPoint("TOPRIGHT", -4, -3)
        row.details = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.details:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -17)
        row.details:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -17)
        row.details:SetHeight(12)
        row.details:SetJustifyH("LEFT")
        row.details:SetWordWrap(false)
        row.modifications = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.modifications:SetPoint("TOPLEFT", row, "TOPLEFT", 40, -30)
        row.modifications:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -30)
        row.modifications:SetHeight(12)
        row.modifications:SetJustifyH("LEFT")
        row.modifications:SetWordWrap(false)
        row.modifications:SetTextColor(0.56, 0.73, 0.47)
        row:SetScript("OnEnter", function(self)
            if self.itemLink then
                GameTooltip:SetOwner(self, self.tooltipAnchor)
                GameTooltip:SetHyperlink(self.itemLink)
                if self.statsText and self.statsText ~= "" then
                    GameTooltip:AddLine("Base: " .. self.statsText, 0.8, 0.8, 0.8, true)
                end
                if self.modificationsText and self.modificationsText ~= "" then
                    GameTooltip:AddLine(self.modificationsText, 0.56, 0.73, 0.47, true)
                end
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:SetScript("OnClick", function(self)
            if not self.itemLink then
                return
            end
            if HandleModifiedItemClick and HandleModifiedItemClick(self.itemLink) then
                return
            end
            local itemString = self.itemLink:match("|H([^|]+)|h")
            if itemString then
                SetItemRef(itemString, self.itemLink, "LeftButton")
            end
        end)
        rows[index] = row
    end

    local dialog = {}
    local characterKey

    function dialog:Refresh()
        if not frame:IsShown() then
            return
        end
        local character = options.getCharacter(characterKey)
        if not character then
            frame:Hide()
            return
        end
        titleBar.title:SetText(options.getCharacterName(character) .. " - Gear")
        local gear = character.gear
        message:SetText(gear and "Click an item to inspect  |  Hover for full details"
            or "No gear saved yet. Log into this character to capture its equipment.")
        for index, slot in ipairs(addon.gearSlots) do
            local row = rows[index]
            local item = gear and gear[slot.id]
            row.itemLink = item and item.link
            row.icon:SetTexture(item and item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.name:SetText(item and (item.link or "Loading item...") or (gear and "Empty" or "-"))
            row.level:SetText(item and item.itemLevel and (item.itemLevel .. " ilvl") or "")
            row.statsText = item and item.stats
            row.modificationsText = item and item.modifications
            row.details:SetText(row.statsText or "")
            row.modifications:SetText(row.modificationsText or "")
        end
    end

    function dialog:Show(key)
        characterKey = key
        local scale = options.getScale()
        local width = math.min(WIDTH, GetScreenWidth() / scale - SCREEN_MARGIN)
        local twoColumns = width >= MIN_TWO_COLUMN_WIDTH
        local contentWidth = width - 28
        local columnWidth = twoColumns and (contentWidth - COLUMN_GAP) / 2 or contentWidth
        local rowCount = twoColumns and math.max(columnCounts[1], columnCounts[2]) or #rows
        frame:SetScale(scale)
        frame:SetSize(width, math.min(82 + rowCount * ROW_HEIGHT, GetScreenHeight() / scale - SCREEN_MARGIN))
        content:SetSize(contentWidth, rowCount * ROW_HEIGHT)
        for index, row in ipairs(rows) do
            local column = twoColumns and row.column or 1
            local rowIndex = twoColumns and row.columnIndex or index
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT",
                (column - 1) * (columnWidth + COLUMN_GAP), -(rowIndex - 1) * ROW_HEIGHT)
            row:SetWidth(columnWidth)
            row.tooltipAnchor = column == 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
        end
        scroll:SetVerticalScroll(0)
        frame:Show()
        self:Refresh()
    end

    function dialog:Hide()
        frame:Hide()
    end

    frame:Hide()
    return dialog
end
