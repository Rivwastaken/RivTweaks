local addonName, ns = ...

local defaults = {
    forceCurrentSeason = false,
    autoFocusSearch = false,
    debug = false,

    enableDungeonDifficulty = false,
    dungeonDifficulty = 23, -- Mythic

    enableRaidDifficulty = false,
    raidDifficulty = 15, -- Heroic

    -- Difficulty automation (new in 1.0.2)
    enableAutoDungeonDifficulty = false,
    autoDungeonDifficulty = 23, -- Mythic
    autoDungeonReapplyOnOpen = true,
    autoDungeonReapplyOnLeave = false,

    enableAutoRaidDifficulty = false,
    autoRaidDifficulty = 15, -- Heroic
    autoRaidReapplyOnOpen = true,
    autoRaidReapplyOnLeave = false,

    autoClearSearchOnOpen = false,
    rememberLastSearch = false,
    lastAdventureGuideSearch = "",

    enableSlashReload = false,
    enableSlashJournal = false,
    enableSlashCooldownManager = false,
    enableSlashEditMode = false,
    enableSlashQuickKeybind = false,

    enableAutoLootOnLogin = false,
    enableActionTargetingOnLogin = false,
    enableMouseoverCastingOnLogin = false,

    enableAutoActionBarsOnLogin = false,
    enableActionBar2 = true,
    enableActionBar3 = true,
    enableActionBar4 = true,
    enableActionBar5 = true,
    enableActionBar6 = true,
    enableActionBar7 = true,
    enableActionBar8 = true,

    enableAutoRepair = false,
    useGuildRepairFunds = false,
    enableAutoSellJunk = false,

    enableSkipGossip = false,
    enableSkipGossipModifierBypass = false,
    skipGossipModifier = 1, -- 1 = Alt, 2 = Shift, 3 = Ctrl

    enableAutoQuest = false,
    enableAutoQuestModifierBypass = false,
    autoQuestModifier = 1, -- 1 = Alt, 2 = Shift, 3 = Ctrl

    enableQuickSkipCutscenes = false,
    enableAutoSkipCutscenes = false,

    hideTalkingHead = false,
    hideErrorText = false,
    hideZoneText = false,
    enableAutoReleaseSpirit = false,

    lastSeenVersion = nil,
}

local function CopyDefaults(src, dst)
    if type(src) ~= "table" then
        return dst
    end

    if type(dst) ~= "table" then
        dst = {}
    end

    for key, value in pairs(src) do
        if type(value) == "table" then
            dst[key] = CopyDefaults(value, dst[key])
        elseif dst[key] == nil then
            dst[key] = value
        end
    end

    return dst
end

local function InitDB()
    RivTweaksDB = CopyDefaults(defaults, RivTweaksDB or {})
    ns.db = RivTweaksDB
end

function ns.GetDB()
    if not ns.db then
        InitDB()
    end
    return ns.db
end

function ns.IsEnabled(key)
    local db = ns.GetDB and ns.GetDB()
    return db and db[key] == true
end

function ns.DebugPrint(...)
    local db = ns.GetDB and ns.GetDB()
    if not db then
        return
    end

    if db.debug ~= true then
        return
    end

    print("|cff66ccffRivTweaks Debug:|r", ...)
end

local function OpenSettings()
    if not ns.settingsCategory and ns.RegisterOptions then
        ns.RegisterOptions()
    end

    local targetCategory = ns.homeCategory or ns.settingsCategory

    if targetCategory then
        if Settings and Settings.OpenToCategory then
            local categoryID = targetCategory.GetID and targetCategory:GetID() or targetCategory.ID
            if categoryID then
                Settings.OpenToCategory(categoryID)
                return
            end
        else
            InterfaceOptionsFrame_OpenToCategory(targetCategory)
            InterfaceOptionsFrame_OpenToCategory(targetCategory)
            return
        end
    end

    print("|cff66ccffRivTweaks:|r Settings panel is not ready yet.")
end

ns.OpenSettings = OpenSettings

SLASH_RIVTWEAKS1 = "/rt"
SLASH_RIVTWEAKS2 = "/rivtweaks"
SlashCmdList["RIVTWEAKS"] = OpenSettings

local function PrintDisabled(command, label)
    print("|cff66ccffRivTweaks:|r " .. command .. " is disabled. Enable \"" .. label .. "\" in RivTweaks settings.")
end

local function ToggleAdventureGuide()
    local loader = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
    if loader and IsAddOnLoaded and not IsAddOnLoaded("Blizzard_EncounterJournal") then
        loader("Blizzard_EncounterJournal")
    end

    if ToggleEncounterJournal then
        ToggleEncounterJournal()
        return
    end

    if EncounterJournal then
        if EncounterJournal:IsShown() then
            if HideUIPanel then
                HideUIPanel(EncounterJournal)
            else
                EncounterJournal:Hide()
            end
        else
            if ShowUIPanel then
                ShowUIPanel(EncounterJournal)
            else
                EncounterJournal:Show()
            end
        end
    end
end

local function ToggleCooldownManager()
    if InCombatLockdown and InCombatLockdown() then
        return
    end

    local frame = _G.CooldownViewerSettings
    if not frame then
        local loader = (C_AddOns and C_AddOns.LoadAddOn) or _G.UIParentLoadAddOn or LoadAddOn
        if loader then
            loader("Blizzard_CooldownViewer")
            frame = _G.CooldownViewerSettings
        end
    end

    if not frame then
        return
    end

    if frame.TogglePanel then
        frame:TogglePanel()
    elseif frame:IsShown() then
        frame:Hide()
    elseif frame.ShowUIPanel then
        frame:ShowUIPanel()
    else
        frame:Show()
    end
end

local function ToggleEditMode()
    if InCombatLockdown and InCombatLockdown() then
        print("|cff66ccffRivTweaks:|r Edit Mode cannot be opened during combat.")
        return
    end

    local loader = (C_AddOns and C_AddOns.LoadAddOn) or _G.UIParentLoadAddOn or LoadAddOn
    if loader and IsAddOnLoaded and not IsAddOnLoaded("Blizzard_EditMode") then
        loader("Blizzard_EditMode")
    end

    local frame = _G.EditModeManagerFrame
    if not frame then
        print("|cff66ccffRivTweaks:|r Edit Mode frame is not available.")
        return
    end

    if frame:IsShown() then
        if HideUIPanel then
            HideUIPanel(frame)
        else
            frame:Hide()
        end
    else
        if ShowUIPanel then
            ShowUIPanel(frame)
        else
            frame:Show()
        end
    end
end

local function ToggleQuickKeybindMode()
    if InCombatLockdown and InCombatLockdown() then
        return
    end

    local frame = _G.QuickKeybindFrame
    if not frame then
        local loader = (C_AddOns and C_AddOns.LoadAddOn) or _G.UIParentLoadAddOn or LoadAddOn
        if loader then
            loader("Blizzard_QuickKeybind")
            frame = _G.QuickKeybindFrame
        end
    end

    if not frame then
        return
    end

    frame:SetShown(not frame:IsShown())
end

SLASH_RIVTWEAKS_RELOAD1 = "/rl"
SlashCmdList["RIVTWEAKS_RELOAD"] = function()
    if not ns.IsEnabled("enableSlashReload") then
        PrintDisabled("/rl", "Enable /rl to reload the UI")
        return
    end
    ReloadUI()
end

SLASH_RIVTWEAKS_JOURNAL1 = "/journal"
SLASH_RIVTWEAKS_JOURNAL2 = "/jl"
SlashCmdList["RIVTWEAKS_JOURNAL"] = function()
    if not ns.IsEnabled("enableSlashJournal") then
        PrintDisabled("/journal", "Enable /journal and /jl to open the Adventure Guide")
        return
    end
    ToggleAdventureGuide()
end

SLASH_RIVTWEAKS_CDM1 = "/cdm"
SlashCmdList["RIVTWEAKS_CDM"] = function()
    if not ns.IsEnabled("enableSlashCooldownManager") then
        PrintDisabled("/cdm", "Enable /cdm to open Cooldown Manager")
        return
    end
    ToggleCooldownManager()
end

SLASH_RIVTWEAKS_EDITMODE1 = "/em"
SLASH_RIVTWEAKS_EDITMODE2 = "/edit"
SLASH_RIVTWEAKS_EDITMODE3 = "/editmode"
SlashCmdList["RIVTWEAKS_EDITMODE"] = function()
    if not ns.IsEnabled("enableSlashEditMode") then
        PrintDisabled("/em", "Enable /em, /edit, and /editmode for Edit Mode")
        return
    end
    ToggleEditMode()
end

SLASH_RIVTWEAKS_KB1 = "/kb"
SlashCmdList["RIVTWEAKS_KB"] = function()
    if not ns.IsEnabled("enableSlashQuickKeybind") then
        PrintDisabled("/kb", "Enable /kb to open Quick Keybind Mode")
        return
    end
    ToggleQuickKeybindMode()
end

local function GetAddonVersion()
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        return C_AddOns.GetAddOnMetadata(addonName, "Version")
    elseif GetAddOnMetadata then
        return GetAddOnMetadata(addonName, "Version")
    end

    return nil
end

local function GetWhatsNewText(currentVersion, isFreshInstall)
    if isFreshInstall then
        return
            "|cff00ff00Welcome to RivTweaks by RivsHD!|r\n\n" ..
            "Thank you for installing RivTweaks.\n\n" ..
            "|cffffff00Initial Release " .. tostring(currentVersion) .. "|r\n\n" ..
            "|cff00ff00Features|r\n" ..
            "- Character setup automation\n" ..
            "- Vendor automation\n" ..
            "- Quest and interaction automation\n" ..
            "- UI cleanup options\n" ..
            "- Optional slash commands\n\n" ..
            "|cff00ff00Getting Started|r\n" ..
            "Open the settings to review each category and enable the features you want to use."
    end

    return
        "|cff00ff00RivTweaks has been updated to version " .. tostring(currentVersion) .. ".|r\n\n" ..
        "Thank you for using RivTweaks.\n\n" ..

        "|cffffff001.0.2 - Difficulty Automation Update|r\n\n" ..
        "|cff00ff00Added|r\n" ..
        "- Auto set dungeon difficulty\n" ..
        "- Auto set raid difficulty\n" ..
        "- Reapply options for Group Finder or Adventure Guide opening\n" ..
        "- Reapply options for leaving dungeons and raids\n\n" ..

        "|cff00ff00Improved|r\n" ..
        "- New difficulty automation system is separate from Adventure Guide loot difficulty controls\n" ..
        "- Smart safety checks to avoid changing difficulty in combat, inside instances, or while listed\n" ..
        "- Manual difficulty changes are respected until your selected reapply trigger happens\n\n" ..

        "|cff00ff00Notes|r\n" ..
        "- Raid automation difficulty options are Normal, Heroic, and Mythic only\n" ..
        "- Version history now supports multiple recent updates in the What's New window\n\n" ..

        "|cffffff001.0.1 - Cutscene Update|r\n\n" ..
        "|cff00ff00Added|r\n" ..
        "- Quick skip cutscenes\n" ..
        "- Auto skip cutscenes\n" ..
        "- Added /jl as a shortcut alias for opening the Adventure Guide\n\n" ..

        "|cff00ff00Improved|r\n" ..
        "- Expanded automation options with new cutscene controls\n" ..
        "- Added a proper in-addon What's New window for updates\n" ..
        "- Updated journal slash command wording in settings to include both /journal and /jl\n\n" ..

        "|cff00ff00Notes|r\n" ..
        "- Quick skip cutscenes accepts Blizzard's skip confirmation automatically when you press Escape\n" ..
        "- Auto skip cutscenes skips supported cinematics and movies as soon as they begin\n\n" ..

        "Open the settings to review the new options."
end

local function CreateWhatsNewWindow()
    if _G.RivTweaksWhatsNewFrame then
        return _G.RivTweaksWhatsNewFrame
    end

    local frame = CreateFrame("Frame", "RivTweaksWhatsNewFrame", UIParent, "BackdropTemplate")
    frame:SetSize(620, 500)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:Hide()

    frame:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true,
        tileSize = 32,
        edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
    frame:SetBackdropColor(0, 0, 0, 0.95)

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOP", 0, -16)
    frame.title:SetText("RivTweaks What's New?")

    frame.subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.subtitle:SetPoint("TOP", frame.title, "BOTTOM", 0, -6)
    frame.subtitle:SetText("")

    frame.close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    frame.close:SetPoint("TOPRIGHT", -6, -6)

    frame.scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    frame.scrollFrame:SetPoint("TOPLEFT", 20, -60)
    frame.scrollFrame:SetPoint("BOTTOMRIGHT", -36, 56)

    frame.content = CreateFrame("Frame", nil, frame.scrollFrame)
    frame.content:SetSize(1, 1)
    frame.scrollFrame:SetScrollChild(frame.content)

    frame.text = frame.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.text:SetPoint("TOPLEFT", 0, 0)
    frame.text:SetWidth(540)
    frame.text:SetJustifyH("LEFT")
    frame.text:SetJustifyV("TOP")
    frame.text:SetSpacing(3)
    frame.text:SetText("")

    frame.openSettingsButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.openSettingsButton:SetSize(140, 24)
    frame.openSettingsButton:SetPoint("BOTTOMLEFT", 140, 18)
    frame.openSettingsButton:SetText("Open Settings")
    frame.openSettingsButton:SetScript("OnClick", function()
        frame:Hide()
        if ns.OpenSettings then
            ns.OpenSettings()
        end
    end)

    frame.laterButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.laterButton:SetSize(140, 24)
    frame.laterButton:SetPoint("LEFT", frame.openSettingsButton, "RIGHT", 20, 0)
    frame.laterButton:SetText("Later")
    frame.laterButton:SetScript("OnClick", function()
        frame:Hide()
    end)

    function frame:SetContent(versionText, bodyText)
        self.subtitle:SetText(versionText or "")
        self.text:SetText(bodyText or "")
        self.content:SetHeight(math.max(self.text:GetStringHeight() + 8, 1))
        self.scrollFrame:SetVerticalScroll(0)
    end

    return frame
end

local function ShowWhatsNewWindow()
    local db = ns.GetDB and ns.GetDB()
    if not db then
        return
    end

    local currentVersion = GetAddonVersion() or "unknown"
    local previousVersion = db.lastSeenVersion

    if previousVersion == currentVersion then
        return
    end

    local isFreshInstall = not previousVersion or previousVersion == ""
    db.lastSeenVersion = currentVersion

    local frame = CreateWhatsNewWindow()
    frame:SetContent("Version " .. tostring(currentVersion), GetWhatsNewText(currentVersion, isFreshInstall))
    frame:Show()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDB()
    elseif event == "PLAYER_LOGIN" then
        if C_AddOns and C_AddOns.LoadAddOn then
            C_AddOns.LoadAddOn("Blizzard_EncounterJournal")
        else
            LoadAddOn("Blizzard_EncounterJournal")
        end

        if ns.RegisterOptions then
            ns.RegisterOptions()
        end

        C_Timer.After(1, ShowWhatsNewWindow)
        loader:UnregisterEvent("PLAYER_LOGIN")
    end
end)