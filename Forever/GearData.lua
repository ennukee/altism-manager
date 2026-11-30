local _, addon = ...

addon.gearSlots = {
    { id = 1, label = "Head" },
    { id = 2, label = "Neck" },
    { id = 3, label = "Shoulder" },
    { id = 15, label = "Back" },
    { id = 5, label = "Chest" },
    { id = 4, label = "Shirt" },
    { id = 19, label = "Tabard" },
    { id = 9, label = "Wrist" },
    { id = 10, label = "Hands" },
    { id = 6, label = "Waist" },
    { id = 7, label = "Legs" },
    { id = 8, label = "Feet" },
    { id = 11, label = "Ring 1" },
    { id = 12, label = "Ring 2" },
    { id = 13, label = "Trinket 1" },
    { id = 14, label = "Trinket 2" },
    { id = 16, label = "Main Hand" },
    { id = 17, label = "Off Hand" },
    { id = 18, label = "Ranged" },
}

local statLabels = {
    { "ITEM_MOD_STRENGTH_SHORT", "str" },
    { "ITEM_MOD_AGILITY_SHORT", "agi" },
    { "ITEM_MOD_STAMINA_SHORT", "stam" },
    { "ITEM_MOD_INTELLECT_SHORT", "int" },
    { "ITEM_MOD_SPIRIT_SHORT", "spi" },
    { "ITEM_MOD_SPELL_POWER_SHORT", "sp" },
    { "ITEM_MOD_SPELL_DAMAGE_DONE_SHORT", "spell dmg" },
    { "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "heal sp" },
    { "ITEM_MOD_ATTACK_POWER_SHORT", "ap" },
    { "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", "ranged ap" },
    { "ITEM_MOD_HIT_RATING_SHORT", "hit" },
    { "ITEM_MOD_HIT_MELEE_RATING_SHORT", "melee hit" },
    { "ITEM_MOD_HIT_RANGED_RATING_SHORT", "ranged hit" },
    { "ITEM_MOD_HIT_SPELL_RATING_SHORT", "spell hit" },
    { "ITEM_MOD_CRIT_RATING_SHORT", "crit" },
    { "ITEM_MOD_CRIT_MELEE_RATING_SHORT", "melee crit" },
    { "ITEM_MOD_CRIT_RANGED_RATING_SHORT", "ranged crit" },
    { "ITEM_MOD_CRIT_SPELL_RATING_SHORT", "spell crit" },
    { "ITEM_MOD_HASTE_RATING_SHORT", "haste" },
    { "ITEM_MOD_POWER_REGEN0_SHORT", "mp5" },
    { "ITEM_MOD_MANA_REGENERATION_SHORT", "mp5" },
    { "ITEM_MOD_HEALTH_REGEN_SHORT", "hp5" },
    { "ITEM_MOD_HEALTH_REGENERATION_SHORT", "hp5" },
    { "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "defense" },
    { "ITEM_MOD_DODGE_RATING_SHORT", "dodge" },
    { "ITEM_MOD_PARRY_RATING_SHORT", "parry" },
    { "ITEM_MOD_BLOCK_RATING_SHORT", "block" },
    { "ITEM_MOD_BLOCK_VALUE_SHORT", "block value" },
    { "ITEM_MOD_SPELL_PENETRATION_SHORT", "spell pen" },
    { "RESISTANCE1_NAME", "holy resist" },
    { "RESISTANCE2_NAME", "fire resist" },
    { "RESISTANCE3_NAME", "nature resist" },
    { "RESISTANCE4_NAME", "frost resist" },
    { "RESISTANCE5_NAME", "shadow resist" },
    { "RESISTANCE6_NAME", "arcane resist" },
}

local function IsReadable(value)
    return not ((canaccessvalue and not canaccessvalue(value))
        or (issecretvalue and issecretvalue(value)))
end

local function BaseItemLink(link)
    return (link:gsub(
        "(item:%d+):[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:",
        "%1:0:0:0:0:0:",
        1
    ))
end

local function GetStats(link)
    local getItemStats = C_Item and C_Item.GetItemStats or GetItemStats
    if not getItemStats then
        return nil
    end
    local baseLink = BaseItemLink(link)
    local stats = getItemStats(baseLink)
    if not stats then
        return nil
    end
    local percentStats = {}
    local tooltip = C_TooltipInfo and C_TooltipInfo.GetHyperlink
        and C_TooltipInfo.GetHyperlink(baseLink)
    if tooltip and tooltip.lines then
        for _, rule in ipairs({
            { "HIT_PERCENT", "ITEM_MOD_HIT_RATING_SHORT" },
            { "CRIT_PERCENT", "ITEM_MOD_CRIT_RATING_SHORT" },
            { "HASTE_PCT", "ITEM_MOD_HASTE_RATING_SHORT" },
            { "DODGE_PCT", "ITEM_MOD_DODGE_RATING_SHORT" },
            { "PARRY_PCT", "ITEM_MOD_PARRY_RATING_SHORT" },
            { "BLOCK_CHANCE", "ITEM_MOD_BLOCK_RATING_SHORT" },
        }) do
            local format = _G["TOOLTIP_ITEM_STAT_" .. rule[1] .. "_INCREASE"]
            if type(format) == "string" and format:find("%%%%") then
                local pattern = format:gsub("%%%d%$[%d.]*[dfs]", "\001"):gsub("%%%%", "%%")
                pattern = pattern:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
                    :gsub("\001", "[%%d.,]+")
                for _, line in ipairs(tooltip.lines) do
                    local text = line.leftText
                    if IsReadable(text) and type(text) == "string"
                        and text:match("^" .. pattern .. "$") then
                        percentStats[rule[2]] = true
                        break
                    end
                end
            end
        end
    end
    local parts = {}
    for _, stat in ipairs(statLabels) do
        local value = stats[stat[1]]
        if IsReadable(value) and type(value) == "number" and value ~= 0 then
            table.insert(parts, string.format("%+g%s %s", value, percentStats[stat[1]] and "%" or "", stat[2]))
        end
    end
    return table.concat(parts, ", ")
end

local function GetModifications(link, slotID)
    local modifications = {}
    local enchantID = tonumber(link:match("item:%d+:(%d+)")) or 0
    local enchantFound = false
    local lineTypes = Enum and Enum.TooltipDataLineType
    local permanentType = lineTypes and (lineTypes.ItemEnchantmentPermanent or lineTypes.ItemEnchant) or 15
    local temporaryType = lineTypes and lineTypes.ItemEnchantmentTemporary
    local data = C_TooltipInfo and C_TooltipInfo.GetInventoryItem
        and C_TooltipInfo.GetInventoryItem("player", slotID)
    if data and data.lines then
        local prefix = ENCHANTED_TOOLTIP_LINE and ENCHANTED_TOOLTIP_LINE:match("^(.-)%%s")
        for _, line in ipairs(data.lines) do
            local text = line.leftText
            if IsReadable(text) and IsReadable(line.type) and type(text) == "string" and text ~= "" then
                local isPermanent = line.type == permanentType
                local isTemporary = temporaryType and line.type == temporaryType
                if prefix and prefix ~= "" and text:sub(1, #prefix) == prefix then
                    text = text:sub(#prefix + 1)
                    isPermanent = true
                end
                if isPermanent and enchantID > 0 then
                    table.insert(modifications, "Enchant: " .. text)
                    enchantFound = true
                elseif isTemporary then
                    table.insert(modifications, "Temporary: " .. text)
                end
            end
        end
    end
    if enchantID > 0 and not enchantFound then
        table.insert(modifications, "Enchant #" .. enchantID)
    end
    local getItemGem = C_Item and C_Item.GetItemGem or GetItemGem
    if getItemGem then
        for index = 1, 4 do
            local gemName = getItemGem(link, index)
            if IsReadable(gemName) and type(gemName) == "string" and gemName ~= "" then
                table.insert(modifications, "Gem: " .. gemName)
            end
        end
    end
    if data and data.lines or enchantID > 0 or #modifications > 0 then
        return table.concat(modifications, ", "), data and data.lines ~= nil
    end
end

function addon.CaptureGear(character, changedSlot, hasItem)
    local gear = character.gear or {}
    local sawItem = false
    for _, slot in ipairs(addon.gearSlots) do
        local link = GetInventoryItemLink("player", slot.id)
        local itemID = GetInventoryItemID("player", slot.id)
        if IsReadable(link) and type(link) == "string" then
            sawItem = true
            if not IsReadable(itemID) or type(itemID) ~= "number" then
                itemID = tonumber(link:match("item:(%d+)"))
            end
            local previous = gear[slot.id]
            local sameItem = previous and previous.link == link
            local name, _, _, itemLevel, _, _, _, _, _, icon = C_Item.GetItemInfo(link)
            local detailedLevel = C_Item.GetDetailedItemLevelInfo(link)
            if not IsReadable(name) or type(name) ~= "string" then name = nil end
            if not IsReadable(icon) then icon = nil end
            if not IsReadable(itemLevel) or type(itemLevel) ~= "number" or itemLevel <= 0 then itemLevel = nil end
            if not IsReadable(detailedLevel) or type(detailedLevel) ~= "number" or detailedLevel <= 0 then
                detailedLevel = nil
            end
            local stats = GetStats(link)
            local modifications, hasTooltip = GetModifications(link, slot.id)
            gear[slot.id] = {
                link = link,
                itemID = itemID,
                name = name or (sameItem and previous.name),
                icon = icon or (sameItem and previous.icon),
                itemLevel = detailedLevel or itemLevel or (sameItem and previous.itemLevel),
                stats = (stats ~= "" or name) and stats or (sameItem and previous.stats),
                modifications = (not hasTooltip and sameItem and previous.modifications)
                    or modifications,
            }
            if itemID and C_Item.RequestLoadItemDataByID
                and C_Item.IsItemDataCachedByID and not C_Item.IsItemDataCachedByID(itemID) then
                C_Item.RequestLoadItemDataByID(itemID)
            end
        elseif changedSlot == slot.id and hasItem == false then
            gear[slot.id] = nil
        elseif IsReadable(itemID) and type(itemID) == "number" then
            sawItem = true
            if (changedSlot == slot.id and hasItem == true)
                or not gear[slot.id] or gear[slot.id].itemID ~= itemID then
                gear[slot.id] = { itemID = itemID }
            end
            if C_Item.RequestLoadItemDataByID and C_Item.IsItemDataCachedByID
                and not C_Item.IsItemDataCachedByID(itemID) then
                C_Item.RequestLoadItemDataByID(itemID)
            end
        end
    end
    if sawItem or character.gear or (changedSlot and hasItem == false) then
        character.gear = gear
    end
end
