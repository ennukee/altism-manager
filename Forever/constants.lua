local _, addon = ...

local C = {
    displayScale = {
        minimum = 0.7,
        maximum = 1.5,
        step = 0.05,
    },
    ids = {
        professions = {
            alchemy = 171,
            blacksmithing = 164,
            enchanting = 333,
            engineering = 202,
            herbalism = 182,
            leatherworking = 165,
            mining = 186,
            skinning = 393,
            tailoring = 197,
            firstAid = 129,
            fishing = 356,
            cooking = 185,
        },
        spells = {
            mooncloth = 18560,
            transmuteArcanite = 17187,
            saltShaker = 19566,
            dedicatedStudy = 1225469,
        },
        items = {
            saltShaker = 15846,
        },
    },
}

C.primaryProfessionIDs = {
    [C.ids.professions.alchemy] = true,
    [C.ids.professions.blacksmithing] = true,
    [C.ids.professions.enchanting] = true,
    [C.ids.professions.engineering] = true,
    [C.ids.professions.herbalism] = true,
    [C.ids.professions.leatherworking] = true,
    [C.ids.professions.mining] = true,
    [C.ids.professions.skinning] = true,
    [C.ids.professions.tailoring] = true,
}

C.professionCooldowns = {
    {
        name = "Mooncloth",
        spellID = C.ids.spells.mooncloth,
        professionID = C.ids.professions.tailoring,
        minProfessionRank = 230,
        opensProfession = true,
        reagents = {
            { itemID = 14256, quantity = 2 },
        },
    },
    {
        name = "Transmute: Arcanite",
        spellID = C.ids.spells.transmuteArcanite,
        professionID = C.ids.professions.alchemy,
        minProfessionRank = 275,
        opensProfession = true,
        reagents = {
            { itemID = 12359, quantity = 1 },
            { itemID = 12363, quantity = 1 },
        },
        isTransmute = true,
    },
    {
        name = "Salt Shaker",
        itemID = C.ids.items.saltShaker,
        useSpellID = C.ids.spells.saltShaker,
        maxCooldownSeconds = 3 * 24 * 60 * 60,
        professionID = C.ids.professions.leatherworking,
        minProfessionRank = 250,
        reagents = {
            { itemID = 8150, quantity = 1 },
        },
    },
    {
        name = "Dedicated Study",
        spellID = C.ids.spells.dedicatedStudy,
    },
}

addon.C = C
