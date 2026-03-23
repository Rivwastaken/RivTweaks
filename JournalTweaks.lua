local addonName, ns = ...

local hooked = false
local pendingApplySerial = 0
local pendingSeasonSerial = 0
local lastAppliedPageKey = nil
local lastSeenPageKey = nil
local userSuppressedPageKey = nil
local internalDifficultySet = false

--------------------------------------------------
-- Helpers
--------------------------------------------------

local function GetDB()
    return ns.GetDB and ns.GetDB()
end

local function IsEnabled(key)
    local db = GetDB()
    return db and db[key] == true
end

local function DebugPrint(msg)
    if ns.DebugPrint then
        ns.DebugPrint(msg)
    end
end

local function IsJournalShown()
    return EncounterJournal and EncounterJournal:IsShown()
end

local function IsRootVisible()
    return IsJournalShown()
        and EncounterJournalInstanceSelect
        and EncounterJournalInstanceSelect:IsShown()
end

--------------------------------------------------
-- Adventure Guide search helpers
--------------------------------------------------

local searchHooksReady = false
local searchStateApplyPending = false

local function GetAdventureGuideSearchBox()
    return EncounterJournal and EncounterJournal.searchBox
end

local function SaveAdventureGuideSearchText(text)
    local db = GetDB()
    if not db or not db.rememberLastSearch then
        return
    end

    db.lastAdventureGuideSearch = text or ""
end

local function ClearAdventureGuideSearch()
    if not IsEnabled("autoClearSearchOnOpen") then
        return true
    end

    local searchBox = GetAdventureGuideSearchBox()
    if not searchBox then
        return false
    end

    if searchBox:GetText() ~= "" then
        searchBox:SetText("")
    end

    if EJ_ClearSearch then
        EJ_ClearSearch()
    elseif EJ_SetSearch then
        EJ_SetSearch("")
    end

    DebugPrint("Adventure Guide search cleared on open")
    return true
end

local function RestoreAdventureGuideSearch()
    if not IsEnabled("rememberLastSearch") then
        return true
    end

    local db = GetDB()
    if not db then
        return false
    end

    local searchBox = GetAdventureGuideSearchBox()
    if not searchBox then
        return false
    end

    local savedText = db.lastAdventureGuideSearch or ""

    if savedText == "" then
        if searchBox:GetText() ~= "" then
            searchBox:SetText("")
        end

        if EJ_ClearSearch then
            EJ_ClearSearch()
        elseif EJ_SetSearch then
            EJ_SetSearch("")
        end

        DebugPrint("No saved Adventure Guide search to restore")
    else
        if searchBox:GetText() ~= savedText then
            searchBox:SetText(savedText)
        end

        if EJ_SetSearch then
            EJ_SetSearch(savedText)
        end

        DebugPrint("Restored Adventure Guide search: " .. tostring(savedText))
    end

    return true
end

local function ApplyAdventureGuideSearchState()
    if not IsJournalShown() then
        return false
    end

    -- Clear wins if both are enabled.
    if IsEnabled("autoClearSearchOnOpen") then
        return ClearAdventureGuideSearch()
    end

    if IsEnabled("rememberLastSearch") then
        return RestoreAdventureGuideSearch()
    end

    return true
end

local function ScheduleAdventureGuideSearchStateApply()
    if searchStateApplyPending then
        return
    end

    searchStateApplyPending = true

    local attempts = 0
    local function TryApply()
        attempts = attempts + 1

        if ApplyAdventureGuideSearchState() then
            searchStateApplyPending = false
            return
        end

        if attempts < 10 then
            C_Timer.After(0.05, TryApply)
        else
            searchStateApplyPending = false
        end
    end

    C_Timer.After(0.05, TryApply)
end

local function HookAdventureGuideSearchBox()
    local searchBox = GetAdventureGuideSearchBox()
    if not searchBox or searchBox.RivTweaksSearchHooked then
        return
    end

    searchBox.RivTweaksSearchHooked = true

    searchBox:HookScript("OnTextChanged", function(self, userInput)
        if not userInput then
            return
        end

        if not IsEnabled("rememberLastSearch") then
            return
        end

        SaveAdventureGuideSearchText(self:GetText())
        DebugPrint("Saved Adventure Guide search: " .. tostring(self:GetText()))
    end)
end

local function ApplyAutoFocusSearch()
    if not IsEnabled("autoFocusSearch") then
        return
    end

    local searchBox = GetAdventureGuideSearchBox()
    if not searchBox then
        return
    end

    C_Timer.After(0.05, function()
        local box = GetAdventureGuideSearchBox()
        if box and EncounterJournal and EncounterJournal:IsShown() then
            box:SetFocus()
            box:HighlightText(0, 0)
            DebugPrint("Focusing search box")
        end
    end)
end

local function SetupAdventureGuideSearchHooks()
    if searchHooksReady or not EncounterJournal then
        return
    end

    searchHooksReady = true

    HookAdventureGuideSearchBox()

    EncounterJournal:HookScript("OnShow", function()
        HookAdventureGuideSearchBox()
        ScheduleAdventureGuideSearchStateApply()
        ApplyAutoFocusSearch()
    end)
end

--------------------------------------------------
-- Season helpers
--------------------------------------------------

local function CancelPendingSeasonApplies()
    pendingSeasonSerial = pendingSeasonSerial + 1
end

local function TryApplyCurrentSeason()
    if not IsEnabled("forceCurrentSeason") then
        return false
    end

    if not IsRootVisible() then
        DebugPrint("Current Season skipped: root not visible")
        return false
    end

    if not EJ_GetNumTiers or not EJ_SelectTier then
        return false
    end

    local numTiers = EJ_GetNumTiers() or 0
    if numTiers <= 0 then
        DebugPrint("Current Season skipped: no tiers available yet")
        return false
    end

    DebugPrint("Applying Current Season tier: " .. tostring(numTiers))
    EJ_SelectTier(numTiers)
    return true
end

local function ScheduleCurrentSeasonApply(reason)
    if not IsEnabled("forceCurrentSeason") then
        return
    end

    CancelPendingSeasonApplies()
    local serial = pendingSeasonSerial

    DebugPrint("Queue Current Season apply (" .. tostring(reason) .. ")")

    local delays = { 0.05, 0.15, 0.30, 0.50, 0.80 }

    for i, delay in ipairs(delays) do
        C_Timer.After(delay, function()
            if serial ~= pendingSeasonSerial or not IsJournalShown() then
                return
            end

            local ok = TryApplyCurrentSeason()
            if ok then
                DebugPrint("Current Season applied on retry " .. tostring(i))
            else
                DebugPrint("Current Season not ready on retry " .. tostring(i))
            end
        end)
    end
end

--------------------------------------------------
-- Difficulty helpers
--------------------------------------------------

local function GetCurrentInstancePageKey()
    if not IsJournalShown() then
        return nil
    end

    if IsRootVisible() then
        return nil
    end

    if EJ_GetCurrentInstance then
        local instanceID = EJ_GetCurrentInstance()
        if instanceID then
            return tostring(instanceID)
        end
    end

    return lastSeenPageKey
end

local function GetConfiguredDifficultyForDisplayedPage()
    local db = GetDB()
    if not db or not EJ_IsValidInstanceDifficulty then
        return nil, nil
    end

    -- Prefer the currently valid displayed type rather than applying anything blindly.
    if db.enableRaidDifficulty and db.raidDifficulty then
        local raidDifficulty = tonumber(db.raidDifficulty)
        if raidDifficulty and EJ_IsValidInstanceDifficulty(raidDifficulty) then
            return "raid", raidDifficulty
        end
    end

    if db.enableDungeonDifficulty and db.dungeonDifficulty then
        local dungeonDifficulty = tonumber(db.dungeonDifficulty)
        if dungeonDifficulty and EJ_IsValidInstanceDifficulty(dungeonDifficulty) then
            return "dungeon", dungeonDifficulty
        end
    end

    return nil, nil
end

local function ApplyConfiguredDifficultyForPage(pageKey)
    if not IsJournalShown() then
        return false
    end

    if not pageKey then
        DebugPrint("No page key available to apply")
        return false
    end

    if userSuppressedPageKey == pageKey then
        DebugPrint("User override active for page, skipping auto apply: " .. tostring(pageKey))
        return true
    end

    if lastAppliedPageKey == pageKey then
        DebugPrint("Page already handled, skipping: " .. tostring(pageKey))
        return true
    end

    local sectionType, targetDifficulty = GetConfiguredDifficultyForDisplayedPage()
    if not sectionType or not targetDifficulty then
        DebugPrint("Displayed page not ready for difficulty apply yet")
        return false
    end

    if sectionType == "raid" and not IsEnabled("enableRaidDifficulty") then
        return true
    end

    if sectionType == "dungeon" and not IsEnabled("enableDungeonDifficulty") then
        return true
    end

    if not EJ_SetDifficulty or not EJ_GetDifficulty then
        return false
    end

    local currentDifficulty = EJ_GetDifficulty()
    if currentDifficulty == targetDifficulty then
        DebugPrint("Difficulty already correct for " .. tostring(sectionType) .. " page " .. tostring(pageKey) .. ": " .. tostring(targetDifficulty))
    else
        DebugPrint("Applying " .. tostring(sectionType) .. " difficulty on page " .. tostring(pageKey) .. ": " .. tostring(targetDifficulty))
        internalDifficultySet = true
        EJ_SetDifficulty(targetDifficulty)
        internalDifficultySet = false
    end

    lastAppliedPageKey = pageKey
    return true
end

local function CancelPendingApplies()
    pendingApplySerial = pendingApplySerial + 1
end

local function QueueApplyForPage(pageKey, reason)
    if not pageKey then
        DebugPrint("No page key to queue (" .. tostring(reason) .. ")")
        return
    end

    if not IsEnabled("enableDungeonDifficulty") and not IsEnabled("enableRaidDifficulty") then
        DebugPrint("Difficulty features disabled, skipping queue for page " .. tostring(pageKey))
        return
    end

    CancelPendingApplies()
    local serial = pendingApplySerial

    DebugPrint("Queue apply for page " .. tostring(pageKey) .. " (" .. tostring(reason) .. ")")

    local delays = { 0.15, 0.35, 0.60, 0.95 }

    for i, delay in ipairs(delays) do
        C_Timer.After(delay, function()
            if serial ~= pendingApplySerial or not IsJournalShown() then
                return
            end

            local currentPageKey = GetCurrentInstancePageKey()
            if not currentPageKey then
                DebugPrint("Retry " .. tostring(i) .. ": no current page yet")
                return
            end

            if currentPageKey ~= pageKey then
                DebugPrint("Retry " .. tostring(i) .. ": page changed from " .. tostring(pageKey) .. " to " .. tostring(currentPageKey))
                return
            end

            if userSuppressedPageKey == pageKey then
                DebugPrint("Retry " .. tostring(i) .. ": user override active for " .. tostring(pageKey))
                return
            end

            local ok = ApplyConfiguredDifficultyForPage(pageKey)
            if ok then
                DebugPrint("Retry " .. tostring(i) .. ": handled page " .. tostring(pageKey))
            else
                DebugPrint("Retry " .. tostring(i) .. ": page not ready yet " .. tostring(pageKey))
            end
        end)
    end
end

local function StartOpenProbe()
    if not IsEnabled("enableDungeonDifficulty") and not IsEnabled("enableRaidDifficulty") then
        return
    end

    CancelPendingApplies()
    local serial = pendingApplySerial

    DebugPrint("Starting open probe")

    local delays = { 0.20, 0.45, 0.75, 1.10 }

    for i, delay in ipairs(delays) do
        C_Timer.After(delay, function()
            if serial ~= pendingApplySerial or not IsJournalShown() then
                return
            end

            local pageKey = GetCurrentInstancePageKey()
            if pageKey then
                DebugPrint("Open probe " .. tostring(i) .. ": found page " .. tostring(pageKey))
                QueueApplyForPage(pageKey, "open probe")
            else
                DebugPrint("Open probe " .. tostring(i) .. ": still no page")
            end
        end)
    end
end

local function OnInstancePageShown(instanceID)
    if not IsJournalShown() then
        return
    end

    if not IsEnabled("enableDungeonDifficulty") and not IsEnabled("enableRaidDifficulty") then
        return
    end

    local pageKey = tostring(instanceID or "unknown")
    lastSeenPageKey = pageKey
    DebugPrint("Instance page shown: " .. pageKey)

    if userSuppressedPageKey == pageKey then
        DebugPrint("Instance page is user-suppressed, skipping queue")
        return
    end

    if pageKey == lastAppliedPageKey then
        DebugPrint("Already handled for this page, skipping")
        return
    end

    QueueApplyForPage(pageKey, "instance shown")
end

local function OnRootPageShown()
    if not IsJournalShown() then
        return
    end

    if EncounterJournalInstanceSelect and EncounterJournalInstanceSelect:IsShown() then
        if lastAppliedPageKey ~= nil or userSuppressedPageKey ~= nil or lastSeenPageKey ~= nil then
            DebugPrint("Returned to root page, clearing page state")
        end

        lastAppliedPageKey = nil
        lastSeenPageKey = nil
        userSuppressedPageKey = nil
        CancelPendingApplies()

        ScheduleCurrentSeasonApply("root page shown")
    end
end

--------------------------------------------------
-- Main hook setup
--------------------------------------------------

local function HookEncounterJournal()
    if hooked then
        return
    end

    if not EncounterJournal then
        return
    end

    hooked = true
    DebugPrint("Hooking EncounterJournal")

    SetupAdventureGuideSearchHooks()

    hooksecurefunc(EncounterJournal, "Show", function()
        DebugPrint("EncounterJournal shown")
        lastAppliedPageKey = nil
        userSuppressedPageKey = nil

        ScheduleCurrentSeasonApply("journal shown")
        ApplyAutoFocusSearch()

        -- If the journal reopens directly onto a remembered instance page,
        -- this probe will catch it once Blizzard finishes settling.
        StartOpenProbe()
    end)

    if type(EncounterJournal_DisplayInstance) == "function" then
        hooksecurefunc("EncounterJournal_DisplayInstance", function(instanceID)
            OnInstancePageShown(instanceID)
        end)
    else
        DebugPrint("EncounterJournal_DisplayInstance hook not available")
    end

    if type(EncounterJournal_ListInstances) == "function" then
        hooksecurefunc("EncounterJournal_ListInstances", function()
            OnRootPageShown()
        end)
    end

    if type(EJ_SetDifficulty) == "function" then
        hooksecurefunc("EJ_SetDifficulty", function()
            if internalDifficultySet then
                return
            end

            if not IsJournalShown() then
                return
            end

            if not IsEnabled("enableDungeonDifficulty") and not IsEnabled("enableRaidDifficulty") then
                return
            end

            local pageKey = GetCurrentInstancePageKey()
            if not pageKey then
                return
            end

            userSuppressedPageKey = pageKey
            lastAppliedPageKey = pageKey
            CancelPendingApplies()

            DebugPrint("User changed difficulty on page " .. tostring(pageKey) .. ", suppressing auto until page changes")
        end)
    end
end

--------------------------------------------------
-- Init
--------------------------------------------------

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "Blizzard_EncounterJournal" then
        DebugPrint("Blizzard_EncounterJournal loaded")
        C_Timer.After(0.20, HookEncounterJournal)
    elseif event == "PLAYER_LOGIN" then
        if IsAddOnLoaded and IsAddOnLoaded("Blizzard_EncounterJournal") then
            C_Timer.After(0.20, HookEncounterJournal)
        end
    end
end)