local addonName, ns = ...

local rootCategory
local homeCategory
local interfaceCategory
local searchCategory
local automationCategory
local slashCommandsCategory
local debugCategory
local initialized = false
local reloadPopupShown = false

local function GetDB()
    return ns.GetDB and ns.GetDB()
end

local function ShowReloadRequiredPopup()
    if reloadPopupShown then
        return
    end

    reloadPopupShown = true

    if not StaticPopupDialogs["RIVTWEAKS_RELOAD_REQUIRED"] then
        StaticPopupDialogs["RIVTWEAKS_RELOAD_REQUIRED"] = {
            text = "Reload UI now to apply this RivTweaks change?",
            button1 = "Reload",
            button2 = "Later",
            OnAccept = function()
                ReloadUI()
            end,
            OnCancel = function()
                reloadPopupShown = false
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
    end

    local popup = StaticPopup_Show("RIVTWEAKS_RELOAD_REQUIRED")
    if popup then
        popup:SetScript("OnHide", function()
            reloadPopupShown = false
        end)
    else
        reloadPopupShown = false
    end
end

local function AttachReloadPrompt(setting, requiresReload)
    if not requiresReload or not setting or not setting.SetValueChangedCallback then
        return
    end

    setting:SetValueChangedCallback(function()
        C_Timer.After(0, ShowReloadRequiredPopup)
    end)
end

local function RegisterSectionHeader(category, text)
    local initializer = Settings.CreateElementInitializer("SettingsListSectionHeaderTemplate", {
        name = text,
    })
    Settings.RegisterInitializer(category, initializer)
    return initializer
end

local function RegisterBooleanSetting(category, key, displayName, defaultValue, tooltip, requiresReload)
    local db = GetDB()
    if not db then
        return nil, nil
    end

    local setting = Settings.RegisterAddOnSetting(
        category,
        addonName .. "_" .. key,
        key,
        db,
        Settings.VarType.Boolean,
        displayName,
        defaultValue
    )

    AttachReloadPrompt(setting, requiresReload)

    local initializer = Settings.CreateCheckbox(category, setting, tooltip)
    return setting, initializer
end

local function RegisterNumberDropdownSetting(category, key, displayName, defaultValue, options, tooltip, requiresReload)
    local db = GetDB()
    if not db then
        return nil, nil
    end

    local setting = Settings.RegisterAddOnSetting(
        category,
        addonName .. "_" .. key,
        key,
        db,
        Settings.VarType.Number,
        displayName,
        defaultValue
    )

    AttachReloadPrompt(setting, requiresReload)

    local function GetOptions()
        local container = Settings.CreateControlTextContainer()
        for _, entry in ipairs(options) do
            container:Add(entry.value, entry.text)
        end
        return container:GetData()
    end

    local initializer = Settings.CreateDropdown(category, setting, GetOptions, tooltip)
    return setting, initializer
end

local function CreateDonatePopup()
    if _G.RivTweaksDonatePopup then
        return _G.RivTweaksDonatePopup
    end

    local DONATE_URL = "https://paypal.me/RivsHD"

    local donatePopup = CreateFrame("Frame", "RivTweaksDonatePopup", UIParent, "BackdropTemplate")
    donatePopup:SetSize(420, 140)
    donatePopup:SetPoint("CENTER")
    donatePopup:SetFrameStrata("DIALOG")
    donatePopup:SetToplevel(true)
    donatePopup:Hide()

    donatePopup:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    donatePopup:SetBackdropColor(0, 0, 0, 0.9)

    donatePopup.title = donatePopup:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    donatePopup.title:SetPoint("TOP", 0, -16)
    donatePopup.title:SetText("Support RivTweaks")

    donatePopup.text = donatePopup:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    donatePopup.text:SetPoint("TOP", donatePopup.title, "BOTTOM", 0, -8)
    donatePopup.text:SetText("Copy this PayPal link:")

    donatePopup.editBox = CreateFrame("EditBox", nil, donatePopup, "InputBoxTemplate")
    donatePopup.editBox:SetSize(340, 24)
    donatePopup.editBox:SetPoint("TOP", donatePopup.text, "BOTTOM", 0, -10)
    donatePopup.editBox:SetAutoFocus(false)
    donatePopup.editBox:SetTextInsets(8, 8, 0, 0)
    donatePopup.editBox:SetMaxLetters(0)
    donatePopup.editBox:EnableKeyboard(true)
    donatePopup.editBox:SetScript("OnEscapePressed", function() donatePopup:Hide() end)
    donatePopup.editBox:SetScript("OnEnterPressed", function() donatePopup:Hide() end)
    donatePopup.editBox:SetScript("OnMouseDown", function(self)
        self:SetFocus()
        self:HighlightText(0)
    end)

    donatePopup.close = CreateFrame("Button", nil, donatePopup, "UIPanelCloseButton")
    donatePopup.close:SetPoint("TOPRIGHT", -6, -6)

    donatePopup.copyBtn = CreateFrame("Button", nil, donatePopup, "UIPanelButtonTemplate")
    donatePopup.copyBtn:SetSize(90, 22)
    donatePopup.copyBtn:SetPoint("BOTTOM", 0, 18)
    donatePopup.copyBtn:SetText("Close")
    donatePopup.copyBtn:SetScript("OnClick", function() donatePopup:Hide() end)

    donatePopup.ShowDonateURL = function(self)
        self:Show()
        self.editBox:SetText(DONATE_URL)
        C_Timer.After(0, function()
            if not self:IsShown() then
                return
            end
            self.editBox:SetFocus()
            self.editBox:HighlightText(0)
        end)
    end

    return donatePopup
end

local function CreateHomePanel()
    local panel = CreateFrame("Frame", "RivTweaksHomePanel", UIParent)

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("RivTweaks")

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    subtitle:SetWidth(700)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetJustifyV("TOP")
    subtitle:SetText("Thanks for using RivTweaks by RivsHD.")

    local info = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    info:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", 0, -18)
    info:SetWidth(700)
    info:SetJustifyH("LEFT")
    info:SetJustifyV("TOP")
    info:SetText(
        "Use the categories on the left to configure RivTweaks.\n\n" ..
        "Interface contains Adventure Guide and screen message settings.\n" ..
        "Search contains Adventure Guide search behaviour.\n" ..
        "Automation contains difficulty automation, character setup, vendor, quest, interaction, UI, and misc features.\n" ..
        "Slash Commands lets you enable optional shortcut commands.\n" ..
        "Debug enables developer-style chat output for testing."
    )

    local openButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    openButton:SetSize(160, 24)
    openButton:SetPoint("TOPLEFT", info, "BOTTOMLEFT", 0, -20)
    openButton:SetText("Open Interface Options")
    openButton:SetScript("OnClick", function()
        if Settings and Settings.OpenToCategory and ns.settingsCategory then
            local categoryID = ns.settingsCategory.GetID and ns.settingsCategory:GetID() or ns.settingsCategory.ID
            if categoryID then
                Settings.OpenToCategory(categoryID)
            end
        end
    end)

    local donateButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    donateButton:SetSize(160, 24)
    donateButton:SetPoint("TOPLEFT", openButton, "BOTTOMLEFT", 0, -12)
    donateButton:SetText("Buy me a coffee")
    donateButton:SetScript("OnClick", function()
        local popup = CreateDonatePopup()
        popup:ShowDonateURL()
    end)

    local donationText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    donationText:SetPoint("TOPLEFT", donateButton, "BOTTOMLEFT", 0, -10)
    donationText:SetWidth(700)
    donationText:SetJustifyH("LEFT")
    donationText:SetJustifyV("TOP")
    donationText:SetText("|cffffff00If you like my work, please consider supporting RivTweaks.|r")

    return panel
end

local function RegisterInterfaceSettings(category)
    RegisterSectionHeader(category, "Adventure Guide")

    RegisterBooleanSetting(
        category,
        "forceCurrentSeason",
        "Switch Dungeons and Raids to Current Season",
        false,
        "When opening the Dungeons or Raids pages in the Adventure Guide, RivTweaks automatically changes the season dropdown to the current season instead of Blizzard's default season."
    )

    RegisterBooleanSetting(
        category,
        "enableDungeonDifficulty",
        "Set dungeon loot difficulty automatically",
        false,
        "When viewing a dungeon in the Adventure Guide, RivTweaks automatically sets the loot difficulty dropdown to your selected dungeon difficulty so Blizzard does not revert it each time."
    )

    RegisterNumberDropdownSetting(
        category,
        "dungeonDifficulty",
        "Dungeon loot difficulty",
        23,
        {
            { text = "Normal", value = 1 },
            { text = "Heroic", value = 2 },
            { text = "Mythic", value = 23 },
        },
        "Choose which loot difficulty RivTweaks should automatically apply when viewing dungeon entries in the Adventure Guide."
    )

    RegisterBooleanSetting(
        category,
        "enableRaidDifficulty",
        "Set raid loot difficulty automatically",
        false,
        "When viewing a raid in the Adventure Guide, RivTweaks automatically sets the loot difficulty dropdown to your selected raid difficulty so Blizzard does not revert it each time."
    )

    RegisterNumberDropdownSetting(
        category,
        "raidDifficulty",
        "Raid loot difficulty",
        15,
        {
            { text = "LFR", value = 17 },
            { text = "Normal", value = 14 },
            { text = "Heroic", value = 15 },
            { text = "Mythic", value = 16 },
        },
        "Choose which loot difficulty RivTweaks should automatically apply when viewing raid entries in the Adventure Guide."
    )

    RegisterSectionHeader(category, "Screen Messages")

    RegisterBooleanSetting(
        category,
        "hideErrorText",
        "Hide error text",
        false,
        "Hides the red error messages that appear in the middle of the screen, such as out-of-range or not-ready warnings.",
        true
    )

    RegisterBooleanSetting(
        category,
        "hideZoneText",
        "Hide zone text",
        false,
        "Hides the large zone and subzone text that appears when entering a new area.",
        true
    )
end

local function RegisterSearchSettings(category)
    RegisterSectionHeader(category, "Adventure Guide Search")

    RegisterBooleanSetting(
        category,
        "autoFocusSearch",
        "Auto-focus Adventure Guide search",
        false,
        "Automatically focuses the Adventure Guide search box when it opens."
    )

    RegisterBooleanSetting(
        category,
        "autoClearSearchOnOpen",
        "Clear search when opening Adventure Guide",
        false,
        "Clears the Adventure Guide search box each time the journal opens."
    )

    RegisterBooleanSetting(
        category,
        "rememberLastSearch",
        "Remember last Adventure Guide search",
        false,
        "Restores your previous Adventure Guide search text when the journal opens. If both options are enabled, clear-on-open takes priority."
    )
end

local function RegisterAutomationSettings(category)
    RegisterSectionHeader(category, "Dungeon/Raid Automation")

    RegisterBooleanSetting(
        category,
        "enableAutoDungeonDifficulty",
        "Auto set dungeon difficulty",
        false,
        "Automatically sets your preferred dungeon difficulty when opening Group Finder or the Adventure Guide."
    )

    RegisterNumberDropdownSetting(
        category,
        "autoDungeonDifficulty",
        "Preferred dungeon difficulty",
        23,
        {
            { text = "Normal", value = 1 },
            { text = "Heroic", value = 2 },
            { text = "Mythic", value = 23 },
        },
        "Choose which dungeon difficulty RivTweaks should automatically apply for the new automation system."
    )

    RegisterBooleanSetting(
        category,
        "autoDungeonReapplyOnOpen",
        "Reapply when opening Group Finder or Adventure Guide",
        true,
        "Reapplies your preferred dungeon difficulty whenever Group Finder or the Adventure Guide is opened."
    )

    RegisterBooleanSetting(
        category,
        "autoDungeonReapplyOnLeave",
        "Reapply after leaving dungeon",
        false,
        "Reapplies your preferred dungeon difficulty after leaving a dungeon."
    )

    RegisterBooleanSetting(
        category,
        "enableAutoRaidDifficulty",
        "Auto set raid difficulty",
        false,
        "Automatically sets your preferred raid difficulty when opening Group Finder or the Adventure Guide."
    )

    RegisterNumberDropdownSetting(
        category,
        "autoRaidDifficulty",
        "Preferred raid difficulty",
        15,
        {
            { text = "Normal", value = 14 },
            { text = "Heroic", value = 15 },
            { text = "Mythic", value = 16 },
        },
        "Choose which raid difficulty RivTweaks should automatically apply for the new automation system."
    )

    RegisterBooleanSetting(
        category,
        "autoRaidReapplyOnOpen",
        "Reapply when opening Group Finder or Adventure Guide",
        true,
        "Reapplies your preferred raid difficulty whenever Group Finder or the Adventure Guide is opened."
    )

    RegisterBooleanSetting(
        category,
        "autoRaidReapplyOnLeave",
        "Reapply after leaving raid",
        false,
        "Reapplies your preferred raid difficulty after leaving a raid."
    )

    RegisterSectionHeader(category, "Character Setup")

    RegisterBooleanSetting(
        category,
        "enableAutoLootOnLogin",
        "Automatically enable Auto Loot",
        false,
        "Automatically turns on Blizzard's Auto Loot setting."
    )

    RegisterBooleanSetting(
        category,
        "enableActionTargetingOnLogin",
        "Always enable Action Targeting on login",
        false,
        "Turns on Blizzard's Action Targeting setting each time you log in."
    )

    RegisterBooleanSetting(
        category,
        "enableMouseoverCastingOnLogin",
        "Always enable Mouseover Casting on login",
        false,
        "Turns on Blizzard's Mouseover Casting setting each time you log in."
    )

    RegisterBooleanSetting(
        category,
        "enableAutoActionBarsOnLogin",
        "Automatically enable selected action bars",
        false,
        "Automatically turns on the selected Blizzard action bars."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar2",
        "Enable Action Bar 2",
        true,
        "Turns on Blizzard Action Bar 2 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar3",
        "Enable Action Bar 3",
        true,
        "Turns on Blizzard Action Bar 3 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar4",
        "Enable Action Bar 4",
        true,
        "Turns on Blizzard Action Bar 4 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar5",
        "Enable Action Bar 5",
        true,
        "Turns on Blizzard Action Bar 5 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar6",
        "Enable Action Bar 6",
        true,
        "Turns on Blizzard Action Bar 6 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar7",
        "Enable Action Bar 7",
        true,
        "Turns on Blizzard Action Bar 7 when automatic action bar setup is enabled."
    )

    RegisterBooleanSetting(
        category,
        "enableActionBar8",
        "Enable Action Bar 8",
        true,
        "Turns on Blizzard Action Bar 8 when automatic action bar setup is enabled."
    )

    RegisterSectionHeader(category, "Vendor")

    RegisterBooleanSetting(
        category,
        "enableAutoRepair",
        "Automatically repair gear at vendors",
        false,
        "Repairs your gear automatically whenever you talk to a merchant who can repair."
    )

    RegisterBooleanSetting(
        category,
        "useGuildRepairFunds",
        "Use guild funds for repair when available",
        false,
        "When automatic repair is enabled, RivTweaks will try to use guild repair funds if they are available."
    )

    RegisterBooleanSetting(
        category,
        "enableAutoSellJunk",
        "Automatically sell junk items",
        false,
        "Sells grey-quality junk items automatically when you open a merchant window."
    )

    RegisterSectionHeader(category, "Quests")

    RegisterBooleanSetting(
        category,
        "enableAutoQuest",
        "Automatically accept and turn in quests",
        false,
        "Automatically accepts quest offers and turns in completable quests when there is no reward choice to make."
    )

    RegisterBooleanSetting(
        category,
        "enableAutoQuestModifierBypass",
        "Temporarily disable auto quest with a modifier key",
        false,
        "Hold the selected modifier key while interacting with an NPC to stop RivTweaks from auto-accepting or auto-turning in quests for that interaction."
    )

    RegisterNumberDropdownSetting(
        category,
        "autoQuestModifier",
        "Auto quest bypass modifier",
        1,
        {
            { text = "Alt", value = 1 },
            { text = "Shift", value = 2 },
            { text = "Ctrl", value = 3 },
        },
        "Choose which modifier key temporarily disables automatic quest automation. Default: Alt."
    )

    RegisterSectionHeader(category, "Interaction")

    RegisterBooleanSetting(
        category,
        "enableSkipGossip",
        "Automatically skip single gossip options",
        false,
        "If an NPC only has one gossip option and no quest choices, RivTweaks automatically selects it."
    )

    RegisterBooleanSetting(
        category,
        "enableSkipGossipModifierBypass",
        "Temporarily disable skip gossip with a modifier key",
        false,
        "Hold the selected modifier key while talking to an NPC to stop RivTweaks from auto-selecting the gossip option for that interaction."
    )

    RegisterNumberDropdownSetting(
        category,
        "skipGossipModifier",
        "Skip gossip bypass modifier",
        1,
        {
            { text = "Alt", value = 1 },
            { text = "Shift", value = 2 },
            { text = "Ctrl", value = 3 },
        },
        "Choose which modifier key temporarily disables automatic gossip skipping. Default: Alt."
    )

    RegisterSectionHeader(category, "Cutscenes")

    RegisterBooleanSetting(
        category,
        "enableQuickSkipCutscenes",
        "Quick skip cutscenes",
        false,
        "Automatically accepts Blizzard's cutscene or movie skip confirmation so pressing Escape skips faster without the extra yes/no click."
    )

    RegisterBooleanSetting(
        category,
        "enableAutoSkipCutscenes",
        "Auto skip cutscenes",
        false,
        "Automatically skips in-game cinematics and movies as soon as they begin."
    )

    RegisterSectionHeader(category, "UI")

    RegisterBooleanSetting(
        category,
        "hideTalkingHead",
        "Hide Talking Head frame",
        false,
        "Hides Blizzard's Talking Head frame whenever it appears."
    )

    RegisterSectionHeader(category, "Misc")

    RegisterBooleanSetting(
        category,
        "enableAutoReleaseSpirit",
        "Automatically release spirit on death",
        false,
        "Automatically releases your spirit shortly after death."
    )
end

local function RegisterSlashCommandSettings(category)
    RegisterSectionHeader(category, "Blizzard Shortcuts")

    RegisterBooleanSetting(
        category,
        "enableSlashReload",
        "Enable /rl to reload the UI",
        false,
        "Allows /rl to reload the UI."
    )

    RegisterBooleanSetting(
        category,
        "enableSlashJournal",
        "Enable /journal and /jl to open the Adventure Guide",
        false,
        "Allows /journal and /jl to open or close the Blizzard Adventure Guide."
    )

    RegisterBooleanSetting(
        category,
        "enableSlashCooldownManager",
        "Enable /cdm to open Cooldown Manager",
        false,
        "Allows /cdm to open the Blizzard Cooldown Manager."
    )

    RegisterBooleanSetting(
        category,
        "enableSlashEditMode",
        "Enable /em /edit /editmode to open Edit Mode",
        false,
        "Allows /em, /edit, and /editmode to open Edit Mode."
    )

    RegisterBooleanSetting(
        category,
        "enableSlashQuickKeybind",
        "Enable /kb to open Quick Keybind Mode",
        false,
        "Allows /kb to open Blizzard Quick Keybind Mode."
    )
end

local function RegisterDebugSettings(category)
    RegisterSectionHeader(category, "Debug")

    RegisterBooleanSetting(
        category,
        "debug",
        "Enable debug prints",
        false,
        "Prints RivTweaks debug messages to chat."
    )
end

function ns.RegisterOptions()
    if homeCategory and interfaceCategory and searchCategory and automationCategory and slashCommandsCategory and debugCategory then
        ns.homeCategory = homeCategory
        ns.settingsCategory = interfaceCategory
        return interfaceCategory
    end

    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterVerticalLayoutSubcategory and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end

    rootCategory = Settings.RegisterVerticalLayoutCategory("RivTweaks")

    local homePanel = CreateHomePanel()
    homeCategory = Settings.RegisterCanvasLayoutSubcategory(rootCategory, homePanel, "Home")

    interfaceCategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, "Interface")
    searchCategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, "Search")
    automationCategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, "Automation")
    slashCommandsCategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, "Slash Commands")
    debugCategory = Settings.RegisterVerticalLayoutSubcategory(rootCategory, "Debug")

    if rootCategory.SetShouldSortAlphabetically then
        rootCategory:SetShouldSortAlphabetically(false)
    end
    if homeCategory.SetShouldSortAlphabetically then
        homeCategory:SetShouldSortAlphabetically(false)
    end
    if interfaceCategory.SetShouldSortAlphabetically then
        interfaceCategory:SetShouldSortAlphabetically(false)
    end
    if searchCategory.SetShouldSortAlphabetically then
        searchCategory:SetShouldSortAlphabetically(false)
    end
    if automationCategory.SetShouldSortAlphabetically then
        automationCategory:SetShouldSortAlphabetically(false)
    end
    if slashCommandsCategory.SetShouldSortAlphabetically then
        slashCommandsCategory:SetShouldSortAlphabetically(false)
    end
    if debugCategory.SetShouldSortAlphabetically then
        debugCategory:SetShouldSortAlphabetically(false)
    end

    if not initialized then
        initialized = true

        RegisterInterfaceSettings(interfaceCategory)
        RegisterSearchSettings(searchCategory)
        RegisterAutomationSettings(automationCategory)
        RegisterSlashCommandSettings(slashCommandsCategory)
        RegisterDebugSettings(debugCategory)

        Settings.RegisterAddOnCategory(rootCategory)
    end

    ns.homeCategory = homeCategory
    ns.settingsCategory = interfaceCategory
    return interfaceCategory
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, arg1)
    if arg1 == addonName then
        C_Timer.After(0, function()
            ns.RegisterOptions()
        end)
    end
end)