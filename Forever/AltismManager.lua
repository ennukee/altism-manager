local addonName, addon = ...
local C = addon.C
local DB
local reminderDialog
local settingsDialog
local gearDialog

local LABEL_WIDTH = 145
local CHARACTER_COLUMN_WIDTH = 180
local WINDOW_EDGE_WIDTH = 32
local WINDOW_CHROME_HEIGHT = 64
local MIN_WINDOW_WIDTH = WINDOW_EDGE_WIDTH + LABEL_WIDTH + CHARACTER_COLUMN_WIDTH
local MIN_WINDOW_HEIGHT = 280
local SCREEN_MARGIN = 80
local ROW_HEIGHT = 28
local CHARACTER_HEADER_HEIGHT = 40
local PRIMARY_PROFESSION_ROW_HEIGHT = 42
local COOLDOWN_ENTRY_HEIGHT = 30
local UPDATE_INTERVAL = 1
local READY_TEXT = "|cff8fba78Ready|r"
local UNLEARNED_TEXT = "|cff888888Unlearned|r"

local frame = CreateFrame("Frame", "AltismManagerForeverFrame", UIParent)
frame:SetSize(MIN_WINDOW_WIDTH, MIN_WINDOW_HEIGHT)
frame:SetPoint("CENTER")
frame:SetFrameStrata("DIALOG")
frame:SetMovable(true)
frame:SetClampedToScreen(true)

frame.background = frame:CreateTexture(nil, "BACKGROUND")
frame.background:SetAllPoints()
frame.background:SetColorTexture(0.045, 0.035, 0.025, 0.98)

frame.border = {}
for _, edge in ipairs({ "top", "bottom", "left", "right" }) do
    local border = frame:CreateTexture(nil, "BORDER")
    border:SetColorTexture(0.29, 0.22, 0.13, 0.95)
    frame.border[edge] = border
end

local function GetCharacterKey(character)
    for key, savedCharacter in pairs(DB.characters) do
        if savedCharacter == character then
            return key
        end
    end
end

local function GetCharacterDisplayName(character)
    local name = character.firstName or character.name or "Unknown"
    if character.lastName and character.lastName ~= "" then
        name = name .. " " .. character.lastName
    end
    return name
end

local function NormalizeDialogScale(value)
    local scale = tonumber(value) or 1
    local limits = C.displayScale
    scale = math.max(limits.minimum, math.min(limits.maximum, scale))
    return math.floor(scale / limits.step + 0.5) * limits.step
end

local function GetDialogScale()
    return NormalizeDialogScale(DB.displaySettings.scale)
end
frame.border.top:SetPoint("TOPLEFT")
frame.border.top:SetPoint("TOPRIGHT")
frame.border.top:SetHeight(1)
frame.border.bottom:SetPoint("BOTTOMLEFT")
frame.border.bottom:SetPoint("BOTTOMRIGHT")
frame.border.bottom:SetHeight(1)
frame.border.left:SetPoint("TOPLEFT")
frame.border.left:SetPoint("BOTTOMLEFT")
frame.border.left:SetWidth(1)
frame.border.right:SetPoint("TOPRIGHT")
frame.border.right:SetPoint("BOTTOMRIGHT")
frame.border.right:SetWidth(1)

local titleBar = CreateFrame("Frame", nil, frame)
titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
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

titleBar.accent = titleBar:CreateTexture(nil, "ARTWORK")
titleBar.accent:SetPoint("BOTTOMLEFT")
titleBar.accent:SetPoint("BOTTOMRIGHT")
titleBar.accent:SetHeight(1)
titleBar.accent:SetColorTexture(0.43, 0.31, 0.17, 0.8)

titleBar.title = titleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
titleBar.title:SetPoint("CENTER", titleBar, "CENTER", 0, 0)
titleBar.title:SetText("Altism Manager Forever")
titleBar.title:SetTextColor(0.88, 0.81, 0.68)

local closeButton = CreateFrame("Button", nil, titleBar)
closeButton:SetSize(26, 26)
closeButton:SetPoint("RIGHT", titleBar, "RIGHT", -7, 0)
closeButton.background = closeButton:CreateTexture(nil, "BACKGROUND")
closeButton.background:SetAllPoints()
closeButton.background:SetColorTexture(0.28, 0.21, 0.13, 0.75)
closeButton.background:Hide()
closeButton.label = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
closeButton.label:SetPoint("CENTER", closeButton, "CENTER", 0, 0)
closeButton.label:SetText("×")
closeButton.label:SetTextColor(0.76, 0.68, 0.54)
closeButton:SetScript("OnEnter", function(self)
    self.background:Show()
    self.label:SetTextColor(1, 1, 1)
end)
closeButton:SetScript("OnLeave", function(self)
    self.background:Hide()
    self.label:SetTextColor(0.76, 0.68, 0.54)
end)
closeButton:SetScript("OnClick", function()
    frame:Hide()
end)

local settingsButton = CreateFrame("Button", nil, titleBar)
settingsButton:SetSize(22, 22)
settingsButton:SetPoint("LEFT", titleBar, "LEFT", 8, 0)
settingsButton:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
settingsButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
settingsButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText("Settings")
    GameTooltip:Show()
end)
settingsButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)
settingsButton:SetScript("OnClick", function()
    if settingsDialog then
        settingsDialog:Toggle()
    end
end)

local labelScrollFrame = CreateFrame("ScrollFrame", nil, frame)
labelScrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -48)
labelScrollFrame:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 16)
labelScrollFrame:SetWidth(LABEL_WIDTH)

local scrollFrame = CreateFrame("ScrollFrame", nil, frame)
scrollFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", 16 + LABEL_WIDTH, -48)
scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 16)
scrollFrame:EnableMouseWheel(true)
labelScrollFrame:EnableMouseWheel(true)

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetSize(1, 1)
scrollFrame:SetScrollChild(content)

local labelContent = CreateFrame("Frame", nil, labelScrollFrame)
labelContent:SetSize(LABEL_WIDTH, 1)
labelScrollFrame:SetScrollChild(labelContent)

local tableRows = {}
local rowHeights = {}
local timerTexts = {}
local currentPlayerKey
local restrictedCooldowns = {}
local updateElapsed = 0
local loginCaptureScheduled = false
local loginReminderAttempted = false
local loginReminderPending = false
local RefreshWindow
local UpdateReminderPopup
local TryShowLoginReminders

local REMOVE_CHARACTER_POPUP = "ALTMANAGER_FOREVER_REMOVE_CHARACTER"
StaticPopupDialogs[REMOVE_CHARACTER_POPUP] = {
    text = "Remove %s from Altism Manager?",
    button1 = YES,
    button2 = NO,
    OnAccept = function(dialog)
        local characterKey = dialog.data
        if characterKey and characterKey ~= currentPlayerKey and DB.characters[characterKey] then
            DB.characters[characterKey] = nil
            RefreshWindow()
            if gearDialog then
                gearDialog:Refresh()
            end
            if settingsDialog and settingsDialog:IsShown() then
                settingsDialog:Refresh()
            end
        end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function FormatMoney(copper)
    local gold = math.floor(copper / 10000)
    local silver = math.floor(copper / 100) % 100
    local remainingCopper = copper % 100
    return string.format(
        "|cffd6b85f%dg|r |cffb9b1a2%ds|r |cffc88752%dc|r",
        gold,
        silver,
        remainingCopper
    )
end

local function FormatLevelClass(character)
    if not character.className then
        return "Unknown"
    end

    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[character.classFile]
    if not color then
        return string.format("%d %s", character.level or 0, character.className)
    end

    local colorCode = color.colorStr or string.format(
        "ff%02x%02x%02x",
        math.floor(color.r * 255),
        math.floor(color.g * 255),
        math.floor(color.b * 255)
    )
    return string.format("|c%s%d %s|r", colorCode, character.level or 0, character.className)
end

local function FormatProfessionRank(rank, maxRank)
    rank = rank or 0
    maxRank = maxRank or 0

    local color = "ffffffff"
    if maxRank == 300 and rank == 300 then
        color = "ffff8000"
    elseif maxRank <= 75 then
        color = "ffffffff"
    elseif maxRank <= 150 then
        color = "ff1eff00"
    elseif maxRank <= 225 then
        color = "ff0070dd"
    elseif maxRank <= 300 then
        color = "ffa335ee"
    end

    local value = rank == maxRank and tostring(rank)
        or string.format("%d / %d", rank, maxRank)
    return string.format("|c%s%s|r", color, value)
end

local function FormatCooldown(endTime)
    local remaining = math.max(0, math.floor(endTime - time()))
    if remaining == 0 then
        return READY_TEXT
    end
    if remaining < 60 then
        return string.format("%ds", remaining)
    end
    if remaining < 3600 then
        return string.format("%dm", math.floor(remaining / 60))
    end

    local hours = math.floor(remaining / 3600)
    if remaining < 86400 then
        return string.format("%dh", hours)
    end

    return string.format("%dd %dh", math.floor(remaining / 86400), hours % 24)
end

local function GetBagItemCount(itemID)
    local getItemCount = C_Item and C_Item.GetItemCount or GetItemCount
    if not getItemCount then
        return nil
    end
    local count = getItemCount(itemID, false)
    if (canaccessvalue and not canaccessvalue(count))
        or (issecretvalue and issecretvalue(count)) then
        return nil
    end
    if type(count) ~= "number" then
        return nil
    end
    return count
end

local function IsProfessionOpen(professionID)
    if not ProfessionsFrame or not ProfessionsFrame:IsShown() then
        return false
    end
    local info = C_TradeSkillUI.GetBaseProfessionInfo()
    return info and info.professionID == professionID or false
end

local function UpdateCooldownTimer(timer)
    local isInvalid = timer.maxCooldownSeconds
        and timer.endTime > time() + timer.maxCooldownSeconds
    local state
    local canClick = false
    local tooltip
    timer.professionOpen = nil
    if isInvalid or (timer.isRestricted and (timer.itemID or timer.endTime <= time())) then
        state = "Unavailable"
    elseif timer.endTime > time() then
        state = FormatCooldown(timer.endTime)
    elseif not timer.isCurrentCharacter or not timer.button or InCombatLockdown() then
        state = READY_TEXT
    else
        local cooldown = timer.cooldown
        local missingMats = false
        local unknownMats = false
        for _, reagent in ipairs(cooldown.reagents or {}) do
            local count = GetBagItemCount(reagent.itemID)
            if count == nil then
                unknownMats = true
            elseif count < reagent.quantity then
                missingMats = true
            end
        end
        local itemCount = cooldown.itemID and GetBagItemCount(cooldown.itemID)
        if missingMats then
            state = "|cffffb347Missing mats|r"
        elseif unknownMats or (cooldown.itemID and itemCount == nil) then
            state = "Materials unavailable"
        elseif cooldown.itemID and itemCount == 0 then
            state = "|cffffb347Missing item|r"
        elseif cooldown.opensProfession and (
            not C_TradeSkillUI or not C_TradeSkillUI.OpenTradeSkill
            or not C_TradeSkillUI.GetBaseProfessionInfo or not C_TradeSkillUI.CraftRecipe
        ) then
            state = "Profession unavailable"
        elseif cooldown.opensProfession then
            timer.professionOpen = IsProfessionOpen(cooldown.professionID)
            if timer.professionOpen then
                state = "|cff77bce8Click to make craft|r"
                tooltip = "Craft " .. cooldown.name .. "."
            else
                state = "|cff77bce8Click to open craft|r"
                tooltip = "Open the profession for " .. cooldown.name .. ", then click again to craft."
            end
            canClick = true
        else
            state = "|cff77bce8Click to craft|r"
            tooltip = "Craft " .. cooldown.name .. "."
            canClick = true
        end
    end
    timer.row:SetText(state)
    if timer.button then
        if timer.button.tooltip ~= tooltip and GameTooltip:IsOwned(timer.button) then
            if tooltip then
                GameTooltip:SetText(tooltip)
                GameTooltip:Show()
            else
                GameTooltip:Hide()
            end
        end
        timer.button.tooltip = tooltip
        timer.button:EnableMouse(canClick)
    end
end

local function UpdateCooldownTimers()
    for _, timer in ipairs(timerTexts) do
        UpdateCooldownTimer(timer)
    end
end

local function CraftCooldownRecipe(timer)
    local cooldown = timer.cooldown
    if InCombatLockdown() then
        print("Altism Manager: Cannot craft in combat.")
        return
    end
    if not C_TradeSkillUI or not C_TradeSkillUI.OpenTradeSkill
        or not C_TradeSkillUI.GetBaseProfessionInfo or not C_TradeSkillUI.CraftRecipe then
        print("Altism Manager: Profession crafting is unavailable.")
        return
    end

    local professionOpen = IsProfessionOpen(cooldown.professionID)
    if professionOpen ~= timer.professionOpen then
        UpdateCooldownTimer(timer)
        return
    end
    local character = currentPlayerKey and DB.characters[currentPlayerKey]
    local stored = character and character.cooldowns and character.cooldowns[cooldown.spellID]
    if not character or restrictedCooldowns[cooldown.spellID]
        or (stored and stored.endTime and stored.endTime > time()) then
        print("Altism Manager: Cooldown is not available; craft cancelled.")
        return
    end
    for _, reagent in ipairs(cooldown.reagents or {}) do
        local count = GetBagItemCount(reagent.itemID)
        if count == nil or count < reagent.quantity then
            print("Altism Manager: Materials are missing or unavailable; craft cancelled.")
            return
        end
    end

    if professionOpen then
        local ok, err = pcall(C_TradeSkillUI.CraftRecipe, cooldown.spellID)
        if not ok then
            print("Altism Manager: Craft request failed: " .. tostring(err))
        end
    else
        local ok, err = pcall(C_TradeSkillUI.OpenTradeSkill, cooldown.professionID)
        if not ok then
            print("Altism Manager: Could not open profession: " .. tostring(err))
            return
        end
        UpdateCooldownTimer(timer)
    end
end

local function GetProfessionIndices()
    local primaryOne, primaryTwo, firstAid, fishing, cooking = GetProfessions()
    return { primaryOne, primaryTwo, firstAid, fishing, cooking }
end

local function GetCurrentProfessions()
    local professions = {}
    local indices = GetProfessionIndices()

    for index = 1, 5 do
        local professionIndex = indices[index]
        if professionIndex then
            local name, _, rank, maxRank, _, _, skillLineID = GetProfessionInfo(professionIndex)
            if name then
                table.insert(professions, {
                    name = name,
                    rank = rank or 0,
                    maxRank = maxRank or 0,
                    skillLineID = skillLineID,
                    primarySlot = index <= 2 and index or nil,
                    isPrimary = index <= 2
                        or (C.primaryProfessionIDs and C.primaryProfessionIDs[skillLineID])
                        or false,
                })
            end
        end
    end

    return professions
end

local function HasProfession(character, professionID, minRank)
    if not professionID then
        return true
    end

    for _, profession in ipairs(character.professions or {}) do
        if profession.skillLineID == professionID then
            return not minRank or (profession.rank and profession.rank >= minRank) or false
        end
    end

    return false
end

local function GetLegacyCharacterKey(name, realm)
    return string.format("%s-%s", realm, name)
end

local function GetFullCharacterKey(firstName, lastName)
    if lastName and lastName ~= "" then
        return string.format("%s-%s", firstName, lastName)
    end
    return firstName
end

local function IsKnownCooldownSpell(spellID)
    local playerSpellBank = Enum and Enum.SpellBookSpellBank
        and Enum.SpellBookSpellBank.Player
    if not C_SpellBook or not C_SpellBook.IsSpellKnown or not playerSpellBank then
        return nil
    end

    return C_SpellBook.IsSpellKnown(spellID, playerSpellBank)
end

local function CanReadSpellCooldown(spellID)
    if C_Secrets and C_Secrets.ShouldSpellCooldownBeSecret then
        return not C_Secrets.ShouldSpellCooldownBeSecret(spellID)
    end

    if C_Secrets and C_Secrets.ShouldCooldownsBeSecret then
        return not C_Secrets.ShouldCooldownsBeSecret()
    end

    return false
end

local function CanReadItemCooldown()
    if C_Secrets and C_Secrets.ShouldCooldownsBeSecret then
        return not C_Secrets.ShouldCooldownsBeSecret()
    end

    return false
end

local function GetCooldownRemaining(startTime, duration)
    local uptime = GetTime()
    if startTime <= uptime then
        return startTime + duration - uptime
    end

    local epoch = time()
    local startupTime = epoch - uptime
    local elapsedBeforeRollover = (2 ^ 32) / 1000 - startTime
    local cooldownStart = startupTime - elapsedBeforeRollover
    return cooldownStart + duration - epoch
end

local function GetCooldownKey(cooldown)
    return cooldown.itemID or cooldown.spellID
end

local function ReadItemCooldown(itemID)
    local startTime, duration, isEnabled
    if C_Container and C_Container.GetItemCooldown then
        startTime, duration, isEnabled = C_Container.GetItemCooldown(itemID)
    end
    if (not startTime or startTime == 0) and C_Item and C_Item.GetItemCooldown then
        startTime, duration, isEnabled = C_Item.GetItemCooldown(itemID)
    end
    if (not startTime or startTime == 0) and GetItemCooldown then
        startTime, duration, isEnabled = GetItemCooldown(itemID)
    end

    return startTime, duration, isEnabled
end

local function CaptureCooldowns(character)
    character.cooldowns = character.cooldowns or {}
    character.cooldownEndTimes = character.cooldownEndTimes or {}
    character.knownCooldowns = character.knownCooldowns or {}

    character.cooldowns[19566] = nil
    character.knownCooldowns[19566] = nil

    for _, cooldown in ipairs(C.professionCooldowns) do
        local key = GetCooldownKey(cooldown)
        local stored = character.cooldowns[key]
        if stored and stored.endTime then
            character.cooldownEndTimes[key] = stored.endTime
        end
        if cooldown.itemID and HasProfession(character, cooldown.professionID, cooldown.minProfessionRank) then
            local maxDuration = cooldown.maxCooldownSeconds
            if maxDuration and stored and stored.endTime > time() + maxDuration then
                character.cooldowns[key] = nil
                character.cooldownEndTimes[key] = nil
            end

            if CanReadItemCooldown() then
                local startTime, duration, isEnabled = ReadItemCooldown(cooldown.itemID)
                if startTime and duration then
                    restrictedCooldowns[key] = nil
                    if isEnabled ~= false and isEnabled ~= 0
                        and startTime > 0 and duration > 1.5 then
                        local remaining = GetCooldownRemaining(startTime, duration)
                        if remaining > 0 and (not maxDuration or (
                            duration <= maxDuration and remaining <= maxDuration
                        )) then
                            character.cooldowns[key] = {
                                endTime = time() + remaining,
                            }
                            character.cooldownEndTimes[key] = character.cooldowns[key].endTime
                        else
                            if remaining <= 0 then
                                character.cooldownEndTimes[key] = time() + remaining
                            end
                            character.cooldowns[key] = nil
                            if remaining > 0 then
                                restrictedCooldowns[key] = true
                            end
                        end
                    else
                        character.cooldowns[key] = nil
                    end
                else
                    restrictedCooldowns[key] = true
                end
            else
                restrictedCooldowns[key] = true
            end
        else
            if cooldown.spellID then
                local isKnown = IsKnownCooldownSpell(cooldown.spellID)
                if isKnown ~= nil then
                    character.knownCooldowns[cooldown.spellID] = isKnown
                end
                if isKnown == false then
                    character.cooldowns[key] = nil
                    character.cooldownEndTimes[key] = nil
                elseif C_Spell and C_Spell.GetSpellCooldown and CanReadSpellCooldown(cooldown.spellID) then
                    restrictedCooldowns[key] = nil
                    local info = C_Spell.GetSpellCooldown(cooldown.spellID)
                    if info and info.isEnabled ~= false and info.isEnabled ~= 0
                        and info.duration and info.startTime and info.duration > 0 then
                        local remaining = GetCooldownRemaining(info.startTime, info.duration)
                        if remaining > 0 then
                            character.cooldowns[key] = {
                                endTime = time() + remaining,
                            }
                            character.cooldownEndTimes[key] = character.cooldowns[key].endTime
                        else
                            character.cooldownEndTimes[key] = time() + remaining
                            character.cooldowns[key] = nil
                        end
                    elseif info then
                        character.cooldowns[key] = nil
                    end
                else
                    restrictedCooldowns[key] = true
                end
            end
        end
    end
end

local function CaptureCharacter(captureEvent, changedSlot, hasItem)
    local firstName, lastName = UnitName("player")
    local realm = GetRealmName() or ""
    if not firstName then
        return
    end

    currentPlayerKey = GetFullCharacterKey(firstName, lastName)
    local legacyKey = GetLegacyCharacterKey(firstName, realm)
    local character = DB.characters[currentPlayerKey] or DB.characters[legacyKey] or {}

    character.name = firstName
    character.firstName = firstName
    character.lastName = lastName or ""
    character.realm = realm

    -- Keep the roster entry even if a later data-capture API fails.
    DB.characters[currentPlayerKey] = character
    if legacyKey ~= currentPlayerKey then
        DB.characters[legacyKey] = nil
    end

    local averageItemLevel, equippedItemLevel = GetAverageItemLevel()
    local className, classFile = UnitClass("player")
    local money = GetMoney()
    if money ~= nil and (
        money > 0
        or (
            character.money == nil
            and (captureEvent == "DELAYED_LOGIN" or captureEvent == nil)
        )
        or captureEvent == "PLAYER_MONEY"
        or captureEvent == "DELAYED_LOGIN_FINAL"
    ) then
        character.money = money
    end
    character.level = UnitLevel("player")
    character.className = className
    character.classFile = classFile
    local itemLevel = equippedItemLevel
    if not itemLevel or itemLevel <= 0 then
        itemLevel = averageItemLevel
    end
    if itemLevel ~= nil and (
        itemLevel > 0
        or (
            character.itemLevel == nil
            and (captureEvent == "DELAYED_LOGIN" or captureEvent == nil)
        )
    ) then
        character.itemLevel = itemLevel
    end

    local professions = GetCurrentProfessions()
    if #professions > 0 or captureEvent == "SKILL_LINES_CHANGED" then
        character.professions = professions
    end

    character.lastSeen = time()
    local refreshCooldowns = captureEvent == nil
        or captureEvent == "PLAYER_LOGIN"
        or captureEvent == "PLAYER_ENTERING_WORLD"
        or captureEvent == "DELAYED_LOGIN"
        or captureEvent == "DELAYED_LOGIN_FINAL"
        or captureEvent == "SPELL_UPDATE_COOLDOWN"
        or captureEvent == "BAG_UPDATE_COOLDOWN"
        or captureEvent == "SKILL_LINES_CHANGED"
        or captureEvent == "TRADE_SKILL_LIST_UPDATE"
        or captureEvent == "PROFESSION_CAST"
        or captureEvent == "ADDON_RESTRICTION_STATE_CHANGED"
        or captureEvent == "PLAYER_REGEN_ENABLED"
    if refreshCooldowns and not InCombatLockdown() then
        CaptureCooldowns(character)
    end
    if captureEvent == nil or captureEvent == "PLAYER_LOGIN"
        or captureEvent == "PLAYER_ENTERING_WORLD" or captureEvent == "DELAYED_LOGIN"
        or captureEvent == "DELAYED_LOGIN_FINAL" or captureEvent == "PLAYER_EQUIPMENT_CHANGED"
        or captureEvent == "UNIT_INVENTORY_CHANGED" or captureEvent == "GET_ITEM_INFO_RECEIVED"
        or captureEvent == "PLAYER_REGEN_ENABLED" then
        addon.CaptureGear(character, changedSlot, hasItem)
        if gearDialog then
            gearDialog:Refresh()
        end
    end
    DB.characters[currentPlayerKey] = character
end

local function ScheduleLoginCapture()
    if loginCaptureScheduled then
        return
    end
    loginCaptureScheduled = true

    C_Timer.After(2, function()
        CaptureCharacter("DELAYED_LOGIN")
        if frame:IsShown() then
            RefreshWindow()
        end
    end)
    C_Timer.After(6, function()
        CaptureCharacter("DELAYED_LOGIN_FINAL")
        if frame:IsShown() then
            RefreshWindow()
        end
    end)
    C_Timer.After(8, function()
        CaptureCharacter("DELAYED_LOGIN_FINAL")
        TryShowLoginReminders()
        if frame:IsShown() then
            RefreshWindow()
        end
    end)
end

local function GetRowHeight(index)
    return rowHeights[index] or (index == 1 and CHARACTER_HEADER_HEIGHT or ROW_HEIGHT)
end

local function GetRowOffset(index)
    local offset = 0
    for rowIndex = 1, index - 1 do
        offset = offset + GetRowHeight(rowIndex)
    end
    return offset
end

local function GetTableRow(index, rowType)
    local row = tableRows[index]
    if not row then
        row = {
            labelRow = CreateFrame("Frame", nil, labelContent),
            dataRow = CreateFrame("Frame", nil, content),
            cells = {},
            primaryCells = {},
            cooldownCells = {},
        }
        row.labelRow.background = row.labelRow:CreateTexture(nil, "BACKGROUND")
        row.labelRow.background:SetAllPoints()
        row.labelRow.label = row.labelRow:CreateFontString(nil, "ARTWORK")
        row.labelRow.label:SetPoint("LEFT", row.labelRow, "LEFT", 8, 0)
        row.labelRow.label:SetWidth(LABEL_WIDTH - 16)
        row.labelRow.label:SetJustifyH("LEFT")
        row.dataRow.background = row.dataRow:CreateTexture(nil, "BACKGROUND")
        row.dataRow.background:SetAllPoints()
        row.nameCells = {}
        tableRows[index] = row
    end

    local rowHeight = GetRowHeight(index)
    row.labelRow:ClearAllPoints()
    row.labelRow:SetPoint("TOPLEFT", labelContent, "TOPLEFT", 0, -GetRowOffset(index))
    row.labelRow:SetSize(LABEL_WIDTH, rowHeight)
    row.labelRow:Show()
    if rowType == "header" then
        row.labelRow.background:SetColorTexture(0.19, 0.14, 0.085, 0.98)
    elseif rowType == "section" then
        row.labelRow.background:SetColorTexture(0.14, 0.10, 0.06, 0.98)
    else
        row.labelRow.background:SetColorTexture(index % 2 == 0 and 0.085 or 0.07, 0.065, 0.047, 0.96)
    end

    row.dataRow:ClearAllPoints()
    row.dataRow:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -GetRowOffset(index))
    row.dataRow:SetSize(content:GetWidth(), rowHeight)
    row.dataRow:Show()
    if rowType == "header" then
        row.dataRow.background:SetColorTexture(0.19, 0.14, 0.085, 0.98)
    elseif rowType == "section" then
        row.dataRow.background:SetColorTexture(0.14, 0.10, 0.06, 0.98)
    else
        row.dataRow.background:SetColorTexture(index % 2 == 0 and 0.085 or 0.07, 0.065, 0.047, 0.96)
    end
    return row
end

local function HideCooldownCell(cell)
    if not cell then
        return
    end
    for _, entry in ipairs(cell) do
        entry.name:Hide()
        entry.state:Hide()
        if entry.button then
            entry.button:Hide()
        end
    end
end

local function SetTableRow(index, label, values, rowType, valueTimers, customRowHeight)
    rowHeights[index] = customRowHeight
    local row = GetTableRow(index, rowType)
    local rowHeight = GetRowHeight(index)
    row.labelRow.label:SetFontObject(
        rowType == "section"
            and "GameFontNormal"
            or "GameFontHighlight"
    )
    if rowType == "header" then
        row.labelRow.label:SetText("|cffc4a978" .. label .. "|r")
    elseif rowType == "section" then
        row.labelRow.label:SetText("|cffc4a978" .. label .. "|r")
    else
        row.labelRow.label:SetText(label)
    end
    row.labelRow.label:SetHeight(rowHeight)
    row.labelRow.label:SetShown(label ~= "")

    for cellIndex, value in ipairs(values) do
        if rowType ~= "cooldown-stack" then
            HideCooldownCell(row.cooldownCells[cellIndex])
        end
        if rowType == "header" then
            row.nameCells[cellIndex] = row.nameCells[cellIndex] or {
                first = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontNormal"),
                last = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"),
            }
            local nameCell = row.nameCells[cellIndex]
            if not nameCell.removeButton then
                local removeButton = CreateFrame("Button", nil, row.dataRow)
                removeButton:SetSize(18, 18)
                removeButton.background = removeButton:CreateTexture(nil, "BACKGROUND")
                removeButton.background:SetAllPoints()
                removeButton.background:SetColorTexture(0.25, 0.12, 0.075, 0.75)
                removeButton.label = removeButton:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                removeButton.label:SetPoint("CENTER")
                removeButton.label:SetText("×")
                removeButton.label:SetTextColor(0.88, 0.58, 0.43)
                removeButton:SetScript("OnEnter", function(self)
                    if self:IsEnabled() then
                        self.background:SetColorTexture(0.47, 0.20, 0.11, 0.95)
                        self.label:SetTextColor(1, 0.78, 0.58)
                        GameTooltip:SetOwner(self, "ANCHOR_TOP")
                        GameTooltip:SetText("Remove character")
                    else
                        GameTooltip:SetOwner(self, "ANCHOR_TOP")
                        GameTooltip:SetText("Log into another character to remove this one")
                    end
                    GameTooltip:Show()
                end)
                removeButton:SetScript("OnLeave", function(self)
                    self.background:SetColorTexture(0.25, 0.12, 0.075, 0.75)
                    self.label:SetTextColor(0.88, 0.58, 0.43)
                    GameTooltip:Hide()
                end)
                removeButton:SetScript("OnClick", function(self)
                    StaticPopup_Show(
                        REMOVE_CHARACTER_POPUP,
                        self.characterName,
                        nil,
                        self.characterKey
                    )
                end)
                nameCell.removeButton = removeButton
            end

            if not nameCell.gearButton then
                local gearButton = CreateFrame("Button", nil, row.dataRow)
                gearButton:SetSize(18, 18)
                gearButton.icon = gearButton:CreateTexture(nil, "ARTWORK")
                gearButton.icon:SetAllPoints()
                gearButton.icon:SetTexture("Interface\\Icons\\INV_Chest_Plate06")
                gearButton:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_TOP")
                    GameTooltip:SetText("View character gear")
                    GameTooltip:Show()
                end)
                gearButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
                gearButton:SetScript("OnClick", function(self)
                    gearDialog:Show(self.characterKey)
                end)
                nameCell.gearButton = gearButton
            end
            nameCell.gearButton:ClearAllPoints()
            nameCell.gearButton:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT",
                (cellIndex - 1) * CHARACTER_COLUMN_WIDTH + 5, -4)
            nameCell.gearButton.characterKey = value.characterKey
            nameCell.gearButton:Show()

            nameCell.removeButton:ClearAllPoints()
            nameCell.removeButton:SetPoint("TOPRIGHT", row.dataRow, "TOPLEFT",
                cellIndex * CHARACTER_COLUMN_WIDTH - 5, -4)
            nameCell.removeButton.characterKey = value.characterKey
            nameCell.removeButton.characterName = value.fullName
            nameCell.removeButton:SetEnabled(value.characterKey ~= currentPlayerKey)
            nameCell.removeButton.background:SetColorTexture(
                value.characterKey ~= currentPlayerKey and 0.25 or 0.14,
                0.12,
                0.075,
                0.75
            )
            nameCell.removeButton.label:SetTextColor(
                value.characterKey ~= currentPlayerKey and 0.88 or 0.48,
                value.characterKey ~= currentPlayerKey and 0.58 or 0.42,
                value.characterKey ~= currentPlayerKey and 0.43 or 0.32
            )
            nameCell.removeButton:Show()

            nameCell.first:ClearAllPoints()
            nameCell.first:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT",
                (cellIndex - 1) * CHARACTER_COLUMN_WIDTH + 25, -2)
            nameCell.first:SetWidth(CHARACTER_COLUMN_WIDTH - 50)
            nameCell.first:SetHeight(20)
            nameCell.first:SetJustifyH("CENTER")
            nameCell.first:SetWordWrap(false)
            nameCell.first:SetText(value.firstName)
            nameCell.first:SetTextColor(0.88, 0.81, 0.68)
            nameCell.first:Show()

            nameCell.last:ClearAllPoints()
            nameCell.last:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT",
                (cellIndex - 1) * CHARACTER_COLUMN_WIDTH + 25, -20)
            nameCell.last:SetWidth(CHARACTER_COLUMN_WIDTH - 50)
            nameCell.last:SetHeight(16)
            nameCell.last:SetJustifyH("CENTER")
            nameCell.last:SetWordWrap(false)
            nameCell.last:SetText(value.lastName)
            nameCell.last:SetTextColor(0.65, 0.56, 0.43)
            nameCell.last:SetShown(value.lastName ~= "")

            if row.cells[cellIndex] then
                row.cells[cellIndex]:Hide()
            end
            if row.primaryCells[cellIndex] then
                row.primaryCells[cellIndex].name:Hide()
                row.primaryCells[cellIndex].rank:Hide()
                row.primaryCells[cellIndex].unlearned:Hide()
            end
        elseif rowType == "primary-profession" then
            local cell = row.primaryCells[cellIndex]
            if not cell then
                cell = {
                    name = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall"),
                    rank = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontHighlight"),
                    unlearned = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"),
                }
                row.primaryCells[cellIndex] = cell
            end
            local left = (cellIndex - 1) * CHARACTER_COLUMN_WIDTH
            cell.name:ClearAllPoints()
            cell.name:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT", left, -3)
            cell.name:SetWidth(CHARACTER_COLUMN_WIDTH)
            cell.name:SetHeight(18)
            cell.name:SetJustifyH("CENTER")
            cell.name:SetWordWrap(false)
            cell.rank:ClearAllPoints()
            cell.rank:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT", left, -20)
            cell.rank:SetWidth(CHARACTER_COLUMN_WIDTH)
            cell.rank:SetHeight(18)
            cell.rank:SetJustifyH("CENTER")
            cell.rank:SetWordWrap(false)
            cell.unlearned:ClearAllPoints()
            cell.unlearned:SetPoint("LEFT", row.dataRow, "LEFT", left, 0)
            cell.unlearned:SetWidth(CHARACTER_COLUMN_WIDTH)
            cell.unlearned:SetHeight(rowHeight)
            cell.unlearned:SetJustifyH("CENTER")
            cell.unlearned:SetWordWrap(false)

            if value.unlearned then
                cell.name:Hide()
                cell.rank:Hide()
                cell.unlearned:SetText(UNLEARNED_TEXT)
                cell.unlearned:Show()
            else
                cell.unlearned:Hide()
                cell.name:SetText("|cffc4a978" .. value.name .. "|r")
                cell.name:Show()
                cell.rank:SetText(value.rank)
                cell.rank:Show()
            end
            if row.cells[cellIndex] then
                row.cells[cellIndex]:Hide()
            end
            if row.nameCells[cellIndex] then
                row.nameCells[cellIndex].first:Hide()
                row.nameCells[cellIndex].last:Hide()
                row.nameCells[cellIndex].removeButton:Hide()
                row.nameCells[cellIndex].gearButton:Hide()
            end
        elseif rowType == "cooldown-stack" then
            local stack = row.cooldownCells[cellIndex]
            if not stack then
                stack = {}
                row.cooldownCells[cellIndex] = stack
            end

            local left = (cellIndex - 1) * CHARACTER_COLUMN_WIDTH
            for entryIndex, cooldown in ipairs(value) do
                local entry = stack[entryIndex]
                if not entry then
                    entry = {
                        name = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"),
                        state = row.dataRow:CreateFontString(nil, "ARTWORK", "GameFontHighlight"),
                    }
                    stack[entryIndex] = entry
                end

                local topOffset = -2 - (entryIndex - 1) * COOLDOWN_ENTRY_HEIGHT
                entry.name:ClearAllPoints()
                entry.name:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT", left, topOffset)
                entry.name:SetWidth(CHARACTER_COLUMN_WIDTH)
                entry.name:SetHeight(14)
                entry.name:SetJustifyH("CENTER")
                entry.name:SetWordWrap(false)
                entry.name:SetText("|cffc4a978" .. cooldown.name .. "|r")
                entry.name:Show()

                entry.state:ClearAllPoints()
                entry.state:SetPoint("TOPLEFT", row.dataRow, "TOPLEFT", left, topOffset - 14)
                entry.state:SetWidth(CHARACTER_COLUMN_WIDTH)
                entry.state:SetHeight(16)
                entry.state:SetJustifyH("CENTER")
                entry.state:SetWordWrap(false)
                entry.state:SetText(cooldown.state)
                entry.state:Show()

                if cooldown.timer then
                    local timer = cooldown.timer
                    if timer.isCurrentCharacter and not entry.button and not InCombatLockdown() then
                        entry.button = CreateFrame("Button", nil, row.dataRow, "InsecureActionButtonTemplate")
                        entry.button:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
                        entry.button.actionClick = entry.button:GetScript("OnClick")
                        entry.button:SetScript("OnEnter", function(self)
                            if self.tooltip then
                                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                                GameTooltip:SetText(self.tooltip)
                                GameTooltip:Show()
                            end
                        end)
                        entry.button:SetScript("OnLeave", function()
                            GameTooltip:Hide()
                        end)
                    end
                    if entry.button then
                        entry.button:ClearAllPoints()
                        entry.button:SetAllPoints(entry.state)
                        if not InCombatLockdown() then
                            local definition = timer.cooldown
                            local actionSpellID = definition.spellID
                            if definition.opensProfession then
                                actionSpellID = nil
                                entry.button:SetScript("OnClick", function(_, button, down)
                                    if button == "LeftButton" and not down then
                                        CraftCooldownRecipe(timer)
                                    end
                                end)
                            else
                                entry.button:SetScript("OnClick", entry.button.actionClick)
                            end
                            entry.button:SetAttribute("type", definition.itemID and "item" or "spell")
                            entry.button:SetAttribute(
                                "item",
                                definition.itemID and ("item:" .. definition.itemID) or nil
                            )
                            entry.button:SetAttribute(
                                "spell",
                                actionSpellID
                            )
                        end
                        entry.button:Show()
                    end
                    cooldown.timer.row = entry.state
                    timer.button = timer.isCurrentCharacter and entry.button or nil
                    if entry.button and not timer.isCurrentCharacter then
                        entry.button:Hide()
                    end
                    UpdateCooldownTimer(timer)
                    table.insert(timerTexts, timer)
                end
            end
            for entryIndex = #value + 1, #stack do
                stack[entryIndex].name:Hide()
                stack[entryIndex].state:Hide()
                if stack[entryIndex].button then
                    stack[entryIndex].button:Hide()
                end
            end

            if row.cells[cellIndex] then
                row.cells[cellIndex]:Hide()
            end
            if row.nameCells[cellIndex] then
                row.nameCells[cellIndex].first:Hide()
                row.nameCells[cellIndex].last:Hide()
                row.nameCells[cellIndex].removeButton:Hide()
                row.nameCells[cellIndex].gearButton:Hide()
            end
            if row.primaryCells[cellIndex] then
                row.primaryCells[cellIndex].name:Hide()
                row.primaryCells[cellIndex].rank:Hide()
                row.primaryCells[cellIndex].unlearned:Hide()
            end
        else
            local cell = row.cells[cellIndex]
            if not cell then
                cell = row.dataRow:CreateFontString(nil, "ARTWORK")
                row.cells[cellIndex] = cell
            end
            cell:ClearAllPoints()
            cell:SetPoint("LEFT", row.dataRow, "LEFT",
                (cellIndex - 1) * CHARACTER_COLUMN_WIDTH, 0)
            cell:SetWidth(CHARACTER_COLUMN_WIDTH)
            cell:SetHeight(rowHeight)
            cell:SetJustifyH("CENTER")
            cell:SetJustifyV("MIDDLE")
            cell:SetWordWrap(false)
            cell:SetFontObject(
                rowType == "section"
                    and "GameFontNormal"
                    or "GameFontHighlight"
            )
            cell:SetText(value)
            cell:Show()

            local timer = valueTimers and valueTimers[cellIndex]
            if timer then
                timer.row = cell
                table.insert(timerTexts, timer)
            end
            if row.nameCells[cellIndex] then
                row.nameCells[cellIndex].first:Hide()
                row.nameCells[cellIndex].last:Hide()
                row.nameCells[cellIndex].removeButton:Hide()
                row.nameCells[cellIndex].gearButton:Hide()
            end
            if row.primaryCells[cellIndex] then
                row.primaryCells[cellIndex].name:Hide()
                row.primaryCells[cellIndex].rank:Hide()
                row.primaryCells[cellIndex].unlearned:Hide()
            end
        end
    end

    for cellIndex = #values + 1, #row.cells do
        row.cells[cellIndex]:Hide()
    end
    for cellIndex = #values + 1, #row.nameCells do
        row.nameCells[cellIndex].first:Hide()
        row.nameCells[cellIndex].last:Hide()
        row.nameCells[cellIndex].removeButton:Hide()
        row.nameCells[cellIndex].gearButton:Hide()
    end
    for cellIndex = #values + 1, #row.primaryCells do
        row.primaryCells[cellIndex].name:Hide()
        row.primaryCells[cellIndex].rank:Hide()
        row.primaryCells[cellIndex].unlearned:Hide()
    end
    for cellIndex = #values + 1, #row.cooldownCells do
        HideCooldownCell(row.cooldownCells[cellIndex])
    end

    return row
end

local function GetCharacters()
    local characters = {}
    for _, character in pairs(DB.characters) do
        table.insert(characters, character)
    end
    local orderByKey = {}
    for index, characterKey in ipairs(DB.displaySettings.characterOrder or {}) do
        if not orderByKey[characterKey] then
            orderByKey[characterKey] = index
        end
    end
    table.sort(characters, function(left, right)
        local leftOrder = orderByKey[GetCharacterKey(left)]
        local rightOrder = orderByKey[GetCharacterKey(right)]
        if leftOrder or rightOrder then
            if leftOrder and rightOrder then
                return leftOrder < rightOrder
            end
            return leftOrder ~= nil
        end

        local leftRealm = left.realm or ""
        local rightRealm = right.realm or ""
        if leftRealm == rightRealm then
            return (left.name or "") < (right.name or "")
        end
        return leftRealm < rightRealm
    end)
    return characters
end

local PROFESSION_ROW_SETTING_KEYS = {
    "profession_primary_1",
    "profession_primary_2",
    "profession_cooking",
    "profession_fishing",
    "profession_first_aid",
}

local function GetCooldownVisibilityKey(cooldown)
    return "cooldown_" .. tostring(GetCooldownKey(cooldown))
end

local function GetDisplayRowOptions()
    local options = {
        { key = "money", label = "Money" },
        { key = "level", label = "Level and class" },
        { key = "item_level", label = "Item level" },
        { key = PROFESSION_ROW_SETTING_KEYS[1], label = "Primary profession 1" },
        { key = PROFESSION_ROW_SETTING_KEYS[2], label = "Primary profession 2" },
        { key = PROFESSION_ROW_SETTING_KEYS[3], label = "Cooking" },
        { key = PROFESSION_ROW_SETTING_KEYS[4], label = "Fishing" },
        { key = PROFESSION_ROW_SETTING_KEYS[5], label = "First Aid" },
    }

    for _, cooldown in ipairs(C.professionCooldowns) do
        table.insert(options, {
            key = GetCooldownVisibilityKey(cooldown),
            label = cooldown.name,
        })
    end
    return options
end

local function IsDisplayRowVisible(key)
    return DB.displaySettings.visibleRows[key] ~= false
end

local function GetProfessionRows(characters)
    local rows = {
        { label = "", values = {} },
        { label = "", values = {} },
        { label = "Cooking", skillLineID = C.ids.professions.cooking, values = {} },
        { label = "Fishing", skillLineID = C.ids.professions.fishing, values = {} },
        { label = "First Aid", skillLineID = C.ids.professions.firstAid, values = {} },
    }

    for characterIndex, character in ipairs(characters) do
        local primaryIndex = 0
        local secondaryByID = {}
        for _, profession in ipairs(character.professions or {}) do
            local isPrimary = profession.isPrimary
                or (C.primaryProfessionIDs and C.primaryProfessionIDs[profession.skillLineID])
                or false
            if isPrimary and primaryIndex < 2 then
                primaryIndex = primaryIndex + 1
                local slot = profession.primarySlot or primaryIndex
                if slot <= 2 then
                    rows[slot].values[characterIndex] = {
                        name = profession.name,
                        rank = FormatProfessionRank(profession.rank, profession.maxRank),
                    }
                end
            elseif profession.skillLineID then
                secondaryByID[profession.skillLineID] = profession
            end
        end

        rows[1].values[characterIndex] = rows[1].values[characterIndex]
            or { unlearned = true }
        rows[2].values[characterIndex] = rows[2].values[characterIndex]
            or { unlearned = true }
        for rowIndex = 3, #rows do
            local profession = secondaryByID[rows[rowIndex].skillLineID]
            rows[rowIndex].values[characterIndex] = profession
                and FormatProfessionRank(profession.rank, profession.maxRank)
                or UNLEARNED_TEXT
        end
    end

    return rows
end

local function CharacterHasCooldown(character, cooldown)
    if not HasProfession(character, cooldown.professionID, cooldown.minProfessionRank) then
        return false
    end
    local key = GetCooldownKey(cooldown)
    local known = cooldown.spellID
        and character.knownCooldowns
        and character.knownCooldowns[cooldown.spellID]
    local stored = character.cooldowns and character.cooldowns[key]
    if known == false then
        return false
    end
    if cooldown.itemID then
        return true
    end
    return known or not C_SpellBook or not C_SpellBook.IsSpellKnown or stored
end

UpdateReminderPopup = function(showIfNeeded)
    local alerts = {}
    local now = time()
    local hasRestrictedCooldown = false

    for characterKey, character in pairs(DB.characters) do
        for _, cooldown in ipairs(C.professionCooldowns) do
            if CharacterHasCooldown(character, cooldown) then
                local cooldownKey = GetCooldownKey(cooldown)
                local isCurrentCharacter = characterKey == currentPlayerKey
                local isRestricted = isCurrentCharacter and restrictedCooldowns[cooldownKey]
                local stored = character.cooldowns and character.cooldowns[cooldownKey]
                local endTime = stored and stored.endTime or 0
                local maxEndTime = cooldown.maxCooldownSeconds
                    and endTime > 0
                    and endTime > now + cooldown.maxCooldownSeconds
                if isRestricted then
                    hasRestrictedCooldown = true
                elseif not maxEndTime then
                    local remaining = endTime - now
                    if remaining <= 0 or remaining < 4 * 60 * 60 then
                        local endTimeIdentity = character.cooldownEndTimes
                            and character.cooldownEndTimes[cooldownKey]
                            or (stored and stored.endTime)
                            or 0
                        endTimeIdentity = math.floor(endTimeIdentity + 0.5)
                        if DB.ignoredAlerts[cooldownKey] ~= endTimeIdentity then
                            table.insert(alerts, {
                                characterKey = characterKey,
                                characterName = GetCharacterDisplayName(character),
                                cooldownKey = cooldownKey,
                                cooldownName = cooldown.name,
                                endTime = endTime,
                                ignoreEndTime = endTimeIdentity,
                                remaining = remaining,
                            })
                        end
                    end
                end
            end
        end
    end

    table.sort(alerts, function(left, right)
        local leftName = string.lower(left.characterName)
        local rightName = string.lower(right.characterName)
        if leftName == rightName then
            return left.cooldownName < right.cooldownName
        end
        return leftName < rightName
    end)

    reminderDialog:Update(alerts, showIfNeeded)
    return hasRestrictedCooldown
end

reminderDialog = addon.CreateReminderDialog({
    onDismiss = function(cooldownKey, endTime)
        DB.ignoredAlerts[cooldownKey] = endTime
        UpdateReminderPopup(false)
    end,
})

TryShowLoginReminders = function()
    if loginReminderAttempted then
        return
    end
    if DB.displaySettings.showCooldownAlerts == false then
        loginReminderPending = false
        loginReminderAttempted = true
        reminderDialog:Hide()
        return
    end
    if InCombatLockdown() then
        loginReminderPending = true
        return
    end

    loginReminderPending = UpdateReminderPopup(true)
    if not loginReminderPending then
        loginReminderAttempted = true
    end
end

local function GetCooldownRows(characters)
    local cooldownRows = {}

    for _, cooldown in ipairs(C.professionCooldowns) do
        local values = {}
        local timers = {}
        local isUsed = false

        for characterIndex, character in ipairs(characters) do
            if CharacterHasCooldown(character, cooldown) then
                isUsed = true
                local key = GetCooldownKey(cooldown)
                local stored = character.cooldowns and character.cooldowns[key]
                local endTime = stored and stored.endTime or 0
                local isRestricted = currentPlayerKey
                    and character == DB.characters[currentPlayerKey]
                    and restrictedCooldowns[key]
                local isInvalid = cooldown.maxCooldownSeconds
                    and endTime > time() + cooldown.maxCooldownSeconds
                if isInvalid or (isRestricted and (cooldown.itemID or endTime <= time())) then
                    values[characterIndex] = "Unavailable"
                else
                    values[characterIndex] = endTime > 0 and FormatCooldown(endTime) or READY_TEXT
                end
                timers[characterIndex] = {
                    endTime = endTime,
                    name = cooldown.name,
                    itemID = cooldown.itemID,
                    isRestricted = isRestricted,
                    maxCooldownSeconds = cooldown.maxCooldownSeconds,
                    isCurrentCharacter = currentPlayerKey
                        and character == DB.characters[currentPlayerKey],
                    cooldown = cooldown,
                }
            else
                values[characterIndex] = "-"
            end
        end

        if isUsed then
            table.insert(cooldownRows, {
                label = cooldown.name,
                settingKey = GetCooldownVisibilityKey(cooldown),
                values = values,
                timers = timers,
            })
        end
    end

    return cooldownRows
end

local function FitWindowToContent(characterCount, rowCount)
    local screenWidth = GetScreenWidth()
    local screenHeight = GetScreenHeight()
    local maxWidth = math.max(MIN_WINDOW_WIDTH, screenWidth - SCREEN_MARGIN)
    local maxHeight = math.max(MIN_WINDOW_HEIGHT, screenHeight - SCREEN_MARGIN)
    local desiredWidth = WINDOW_EDGE_WIDTH + LABEL_WIDTH + math.max(1, characterCount) * CHARACTER_COLUMN_WIDTH
    local desiredHeight = WINDOW_CHROME_HEIGHT
    for rowIndex = 1, rowCount do
        desiredHeight = desiredHeight + GetRowHeight(rowIndex)
    end

    frame:SetSize(
        math.min(desiredWidth, maxWidth),
        math.min(desiredHeight, maxHeight)
    )
end

RefreshWindow = function()
    local characters = GetCharacters()
    local professionRows = GetProfessionRows(characters)
    local cooldownRows = GetCooldownRows(characters)
    local rowsToRender = {}
    local function AddRow(label, values, rowType, valueTimers, customHeight)
        table.insert(rowsToRender, {
            label = label,
            values = values,
            rowType = rowType,
            valueTimers = valueTimers,
            height = customHeight,
        })
    end

    local characterNames = {}
    for _, character in ipairs(characters) do
        local fullName = character.firstName or character.name or "Unknown"
        if character.lastName and character.lastName ~= "" then
            fullName = fullName .. " " .. character.lastName
        end
        table.insert(characterNames, {
            firstName = character.firstName or character.name or "Unknown",
            lastName = character.lastName or "",
            fullName = fullName,
            characterKey = GetCharacterKey(character),
        })
    end
    AddRow("", characterNames, "header")

    if IsDisplayRowVisible("money") then
        local values = {}
        for _, character in ipairs(characters) do
            values[#values + 1] = FormatMoney(character.money or 0)
        end
        AddRow("", values)
    end
    if IsDisplayRowVisible("level") then
        local values = {}
        for _, character in ipairs(characters) do
            values[#values + 1] = FormatLevelClass(character)
        end
        AddRow("", values)
    end
    if IsDisplayRowVisible("item_level") then
        local values = {}
        for _, character in ipairs(characters) do
            values[#values + 1] = string.format("%.1f ilvl", character.itemLevel or 0)
        end
        AddRow("", values)
    end

    local visibleProfessions = {}
    for professionIndex, profession in ipairs(professionRows) do
        if IsDisplayRowVisible(PROFESSION_ROW_SETTING_KEYS[professionIndex]) then
            local values = {}
            for characterIndex = 1, #characters do
                values[characterIndex] = profession.values[characterIndex] or ""
            end
            table.insert(visibleProfessions, {
                label = profession.label,
                values = values,
                rowType = professionIndex <= 2 and "primary-profession" or nil,
                height = professionIndex <= 2 and PRIMARY_PROFESSION_ROW_HEIGHT or ROW_HEIGHT,
            })
        end
    end
    if #visibleProfessions > 0 then
        AddRow("Professions", {}, "section")
        for _, profession in ipairs(visibleProfessions) do
            AddRow(
                profession.label,
                profession.values,
                profession.rowType,
                nil,
                profession.height
            )
        end
    end

    local visibleCooldowns = {}
    for _, cooldown in ipairs(cooldownRows) do
        if IsDisplayRowVisible(cooldown.settingKey) then
            local values = {}
            for characterIndex = 1, #characters do
                values[characterIndex] = cooldown.values[characterIndex] or "-"
            end
            table.insert(visibleCooldowns, {
                label = cooldown.label,
                values = values,
                timers = cooldown.timers,
            })
        end
    end
    if #visibleCooldowns > 0 then
        local values = {}
        local maxCooldownCount = 0
        for characterIndex = 1, #characters do
            local characterCooldowns = {}
            for _, cooldown in ipairs(visibleCooldowns) do
                local state = cooldown.values[characterIndex] or "-"
                if state ~= "-" then
                    table.insert(characterCooldowns, {
                        name = cooldown.label,
                        state = state,
                        timer = cooldown.timers[characterIndex],
                    })
                end
            end
            values[characterIndex] = characterCooldowns
            maxCooldownCount = math.max(maxCooldownCount, #characterCooldowns)
        end
        AddRow("Transmutes", {}, "section")
        AddRow(
            "",
            values,
            "cooldown-stack",
            nil,
            math.max(PRIMARY_PROFESSION_ROW_HEIGHT, maxCooldownCount * COOLDOWN_ENTRY_HEIGHT + 2)
        )
    end

    rowHeights = {}
    for rowIndex, row in ipairs(rowsToRender) do
        rowHeights[rowIndex] = row.height
    end
    FitWindowToContent(#characters, #rowsToRender)

    local contentWidth = math.max(1, #characters * CHARACTER_COLUMN_WIDTH)
    content:SetWidth(contentWidth)
    labelContent:SetWidth(LABEL_WIDTH)
    timerTexts = {}

    for rowIndex, row in ipairs(rowsToRender) do
        SetTableRow(
            rowIndex,
            row.label,
            row.values,
            row.rowType,
            row.valueTimers,
            row.height
        )
    end

    for unusedIndex = #rowsToRender + 1, #tableRows do
        tableRows[unusedIndex].labelRow:Hide()
        tableRows[unusedIndex].dataRow:Hide()
    end

    local contentHeight = math.max(1, GetRowOffset(#rowsToRender + 1))
    content:SetHeight(contentHeight)
    labelContent:SetHeight(contentHeight)
end

gearDialog = addon.CreateGearDialog({
    getCharacter = function(key) return DB.characters[key] end,
    getCharacterName = GetCharacterDisplayName,
    getScale = GetDialogScale,
})
frame:HookScript("OnHide", function() gearDialog:Hide() end)

settingsDialog = addon.CreateSettingsDialog({
    getCharacters = GetCharacters,
    getCharacterName = GetCharacterDisplayName,
    getRowOptions = GetDisplayRowOptions,
    isRowVisible = IsDisplayRowVisible,
    onMoveCharacter = function(index, direction)
        local characters = GetCharacters()
        local targetIndex = index + direction
        if targetIndex < 1 or targetIndex > #characters then
            return
        end

        local order = {}
        for _, character in ipairs(characters) do
            table.insert(order, GetCharacterKey(character))
        end
        order[index], order[targetIndex] = order[targetIndex], order[index]
        DB.displaySettings.characterOrder = order
        RefreshWindow()
    end,
    onRowVisibilityChanged = function(key, isVisible)
        DB.displaySettings.visibleRows[key] = isVisible
        RefreshWindow()
    end,
    areAlertsEnabled = function()
        return DB.displaySettings.showCooldownAlerts ~= false
    end,
    getScale = GetDialogScale,
    onScaleChanged = function(scale)
        scale = NormalizeDialogScale(scale)
        DB.displaySettings.scale = scale
        frame:SetScale(scale)
    end,
    onAlertsChanged = function(isEnabled)
        DB.displaySettings.showCooldownAlerts = isEnabled
        if isEnabled then
            if not InCombatLockdown() then
                UpdateReminderPopup(true)
            end
        else
            reminderDialog:Hide()
        end
    end,
})

UISpecialFrames = UISpecialFrames or {}
for _, frameName in ipairs({
    "AltismManagerForeverGear",
    "AltismManagerForeverSettings",
    "AltismManagerForeverReminders",
    "AltismManagerForeverFrame",
}) do
    local isRegistered = false
    for _, registeredFrameName in ipairs(UISpecialFrames) do
        if registeredFrameName == frameName then
            isRegistered = true
            break
        end
    end
    if not isRegistered then
        table.insert(UISpecialFrames, frameName)
    end
end

local function ToggleWindow()
    CaptureCharacter()
    RefreshWindow()
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end

local minimapButton = CreateFrame("Button", "AltismManagerForeverMinimapButton", Minimap)
minimapButton:SetSize(32, 32)
minimapButton:SetFrameStrata("MEDIUM")
minimapButton:SetFrameLevel(8)
minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapButton:RegisterForDrag("LeftButton")

local minimapIcon = minimapButton:CreateTexture(nil, "BACKGROUND")
minimapIcon:SetTexture("Interface\\Icons\\achievement_guildperk_everybodysfriend")
minimapIcon:SetSize(20, 20)
minimapIcon:SetPoint("CENTER")

local minimapBorder = minimapButton:CreateTexture(nil, "OVERLAY")
minimapBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
minimapBorder:SetSize(54, 54)
minimapBorder:SetPoint("TOPLEFT")

local draggingMinimapButton
local minimapButtonWasDragged
local minimapButtonAngle = math.rad(45)
local minimapButtonBroker

local function UpdateMinimapButtonPosition()
    local minimapWidth, minimapHeight = Minimap:GetWidth(), Minimap:GetHeight()
    local radius = math.min(minimapWidth, minimapHeight) / 2
    local x = radius * math.cos(minimapButtonAngle)
    local y = radius * math.sin(minimapButtonAngle)
    local shape = type(GetMinimapShape) == "function" and GetMinimapShape() or "ROUND"

    if shape == "SQUARE" then
        if math.abs(x) > math.abs(y) then
            x = x > 0 and minimapWidth / 2 or -minimapWidth / 2
            y = y * x / (radius * math.cos(minimapButtonAngle))
        else
            y = y > 0 and minimapHeight / 2 or -minimapHeight / 2
            x = x * y / (radius * math.sin(minimapButtonAngle))
        end
    end

    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function SaveMinimapButtonSettings()
    DB.displaySettings.minimapButtonAngle = minimapButtonAngle
    DB.displaySettings.minimapButtonHidden = not minimapButton:IsShown()
end

local function RegisterMinimapDataBrokerButton()
    if minimapButtonBroker then
        return
    end
    if not LibStub then
        return
    end

    local dataBroker = LibStub("LibDataBroker-1.1", true)
    local dbIcon = LibStub("LibDBIcon-1.0", true)
    if not dataBroker or not dbIcon then
        return
    end

    local iconSettings = DB.displaySettings.minimapButton
    if type(iconSettings) ~= "table" then
        iconSettings = {}
        DB.displaySettings.minimapButton = iconSettings
    end
    if iconSettings.minimapPos == nil then
        iconSettings.minimapPos = math.deg(minimapButtonAngle)
    end
    if iconSettings.hide == nil then
        iconSettings.hide = DB.displaySettings.minimapButtonHidden == true
    end

    local dataObject = dataBroker:GetDataObjectByName(addonName)
    if not dataObject then
        dataObject = dataBroker:NewDataObject(addonName, {
            type = "launcher",
            text = "Altism Manager Forever",
            icon = "Interface\\Icons\\achievement_guildperk_everybodysfriend",
            OnClick = function(_, button)
                if button == "RightButton" then
                    settingsDialog:Toggle()
                else
                    ToggleWindow()
                end
            end,
            OnTooltipShow = function(tooltip)
                tooltip:AddLine("Altism Manager Forever")
                tooltip:AddLine("Left-click to toggle the roster")
                tooltip:AddLine("Right-click to open settings")
            end,
        })
    end

    if not dbIcon:IsRegistered(addonName) then
        dbIcon:Register(addonName, dataObject, iconSettings)
    else
        dbIcon:Refresh(addonName, iconSettings)
    end
    minimapButtonBroker = dbIcon
    minimapButton:Hide()
end

local function ToggleMinimapButtonVisibility()
    if minimapButtonBroker then
        local iconSettings = DB.displaySettings.minimapButton
        iconSettings.hide = not iconSettings.hide
        if iconSettings.hide then
            minimapButtonBroker:Hide(addonName)
        else
            minimapButtonBroker:Show(addonName)
        end
    else
        if minimapButton:IsShown() then
            minimapButton:Hide()
        else
            minimapButton:Show()
        end
        SaveMinimapButtonSettings()
    end
end

minimapButton:SetScript("OnMouseDown", function(_, button)
    if button == "LeftButton" then
        draggingMinimapButton = true
        minimapButtonWasDragged = false
    end
end)
minimapButton:SetScript("OnUpdate", function()
    if not draggingMinimapButton then
        return
    end

    local cursorX, cursorY = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    cursorX, cursorY = cursorX / scale, cursorY / scale
    local minimapX, minimapY = Minimap:GetCenter()
    local offsetX, offsetY = cursorX - minimapX, cursorY - minimapY
    if offsetX * offsetX + offsetY * offsetY > 16 then
        minimapButtonWasDragged = true
    end
    if minimapButtonWasDragged then
        minimapButtonAngle = math.atan2(offsetY, offsetX)
        UpdateMinimapButtonPosition()
    end
end)
minimapButton:SetScript("OnMouseUp", function(_, button)
    if button == "LeftButton" and draggingMinimapButton then
        draggingMinimapButton = false
        if minimapButtonWasDragged then
            SaveMinimapButtonSettings()
        end
    end
end)
minimapButton:SetScript("OnClick", function(_, button)
    if minimapButtonWasDragged then
        minimapButtonWasDragged = false
        return
    end

    if button == "RightButton" then
        settingsDialog:Toggle()
    else
        ToggleWindow()
    end
end)
minimapButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Altism Manager Forever")
    GameTooltip:AddLine("Left-click to toggle the roster")
    GameTooltip:AddLine("Right-click to open settings")
    GameTooltip:AddLine("Drag to move")
    GameTooltip:AddLine("/am minimap to hide or show this button")
    GameTooltip:Show()
end)
minimapButton:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)
UpdateMinimapButtonPosition()

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:RegisterEvent("PLAYER_MONEY")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
eventFrame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
eventFrame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
eventFrame:RegisterEvent("BAG_UPDATE_COOLDOWN")
eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
eventFrame:RegisterEvent("BAG_UPDATE_DELAYED")
eventFrame:RegisterEvent("TRADE_SKILL_SHOW")
eventFrame:RegisterEvent("TRADE_SKILL_CLOSE")
eventFrame:RegisterEvent("TRADE_SKILL_LIST_UPDATE")
eventFrame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:SetScript("OnEvent", function(_, event, loadedAddonName, hasItem, spellID)
    if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_CLOSE" then
        if frame:IsShown() then
            UpdateCooldownTimers()
        end
        return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        if not currentPlayerKey or InCombatLockdown()
            or (issecretvalue and issecretvalue(spellID)) or not spellID then
            return
        end
        for _, cooldown in ipairs(C.professionCooldowns) do
            if spellID == cooldown.spellID or spellID == cooldown.useSpellID then
                C_Timer.After(0.5, function()
                    CaptureCharacter("PROFESSION_CAST")
                    if frame:IsShown() then
                        RefreshWindow()
                    end
                end)
                break
            end
        end
        return
    end
    if event == "ADDON_LOADED" then
        if loadedAddonName == addonName then
            DB = AltismManagerForeverDB or {}
            DB.characters = DB.characters or {}
            DB.ignoredAlerts = DB.ignoredAlerts or {}
            DB.displaySettings = DB.displaySettings or {}
            DB.displaySettings.characterOrder = DB.displaySettings.characterOrder or {}
            DB.displaySettings.visibleRows = DB.displaySettings.visibleRows or {}
            minimapButtonAngle = tonumber(DB.displaySettings.minimapButtonAngle) or math.rad(45)
            UpdateMinimapButtonPosition()
            if DB.displaySettings.minimapButtonHidden then
                minimapButton:Hide()
            else
                minimapButton:Show()
            end
            frame:SetScale(GetDialogScale())
            addon.DB = DB
            addon.Config = DB
        end
        if DB then
            RegisterMinimapDataBrokerButton()
        end
        return
    end
    if event == "GET_ITEM_INFO_RECEIVED" then
        local character = currentPlayerKey and DB.characters[currentPlayerKey]
        if hasItem and character and character.gear then
            for _, item in pairs(character.gear) do
                if item.itemID == loadedAddonName then
                    CaptureCharacter(event)
                    break
                end
            end
        end
        return
    end

    if event == "PLAYER_LOGIN" then
        RegisterMinimapDataBrokerButton()
    end

    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        CaptureCharacter(event)
        ScheduleLoginCapture()
    elseif currentPlayerKey or event == "SKILL_LINES_CHANGED"
        or event == "PLAYER_MONEY" or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "BAG_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN"
        or event == "ADDON_RESTRICTION_STATE_CHANGED"
        or event == "PLAYER_REGEN_ENABLED" then
        CaptureCharacter(event, loadedAddonName, hasItem)
    end

    if currentPlayerKey then
        if frame:IsShown() then
            RefreshWindow()
        end
    end

    if loginReminderPending
        and (event == "PLAYER_REGEN_ENABLED" or event == "ADDON_RESTRICTION_STATE_CHANGED") then
        TryShowLoginReminders()
    end
end)

local function ScrollTable(_, delta)
    if IsShiftKeyDown() then
        local horizontalRange = scrollFrame:GetHorizontalScrollRange()
        local horizontalScroll = scrollFrame:GetHorizontalScroll() - delta * CHARACTER_COLUMN_WIDTH
        scrollFrame:SetHorizontalScroll(math.max(0, math.min(horizontalScroll, horizontalRange)))
    else
        local maxVerticalScroll = scrollFrame:GetVerticalScrollRange()
        local value = math.max(0, math.min(scrollFrame:GetVerticalScroll() - delta * 40, maxVerticalScroll))
        scrollFrame:SetVerticalScroll(value)
        labelScrollFrame:SetVerticalScroll(value)
    end
end
scrollFrame:SetScript("OnMouseWheel", ScrollTable)
labelScrollFrame:SetScript("OnMouseWheel", ScrollTable)
frame:SetScript("OnUpdate", function(_, elapsed)
    updateElapsed = updateElapsed + elapsed
    if updateElapsed < UPDATE_INTERVAL then
        return
    end
    updateElapsed = 0

    UpdateCooldownTimers()
end)

frame:Hide()

SLASH_ALTMANAGERFOREVER1 = "/am"
SlashCmdList.ALTMANAGERFOREVER = function(message)
    local command = string.lower(string.match(message or "", "^%s*(.-)%s*$") or "")
    if command == "config" or command == "settings" then
        if not frame:IsShown() then
            ToggleWindow()
        end
        if settingsDialog:IsShown() then
            settingsDialog:Refresh()
        else
            settingsDialog:Show()
        end
    elseif command == "minimap" then
        ToggleMinimapButtonVisibility()
    else
        ToggleWindow()
    end
end
