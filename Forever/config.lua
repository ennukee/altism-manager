local _, addon = ...

AltismManagerForeverDB = AltismManagerForeverDB or {}
AltismManagerForeverDB.characters = AltismManagerForeverDB.characters or {}
AltismManagerForeverDB.ignoredAlerts = AltismManagerForeverDB.ignoredAlerts or {}
AltismManagerForeverDB.displaySettings = AltismManagerForeverDB.displaySettings or {}
AltismManagerForeverDB.displaySettings.characterOrder =
    AltismManagerForeverDB.displaySettings.characterOrder or {}
AltismManagerForeverDB.displaySettings.visibleRows =
    AltismManagerForeverDB.displaySettings.visibleRows or {}

addon.DB = AltismManagerForeverDB
addon.Config = AltismManagerForeverDB
