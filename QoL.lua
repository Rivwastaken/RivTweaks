local addonName, ns = ...

local f = CreateFrame("Frame")
local talkingHeadHooked = false
local pendingCharacterSetup = false
local cutsceneHooksReady = false
local difficultyHooksReady = false
local lastInstanceType = nil

local zoneTextEvents = {
    "ZONE_CHANGED",
    "ZONE_CHANGED_INDOORS",
    "ZONE_CHANGED_NEW_AREA",
}

local function GetDB()
    return ns.GetDB and ns.GetDB()
end

local function IsEnabled(key)
    local db = GetDB()
    return db and db[key] == true
end

local function GetConfiguredModifier(key)
    local db = GetDB()
    return db and tonumber(db[key]) or 1
end

local function IsModifierHeld(modifier)
    if modifier == 1 then
        return IsAltKeyDown and IsAltKeyDown()
    elseif modifier == 2 then
        return IsShiftKeyDown and IsShiftKeyDown()
    elseif modifier == 3 then
        return IsControlKeyDown and IsControlKeyDown()
    end

    return false
end

local function IsSkipGossipBypassHeld()
    if not IsEnabled("enableSkipGossipModifierBypass") then
        return false
    end

    return IsModifierHeld(GetConfiguredModifier("skipGossipModifier"))
end

local function IsAutoQuestBypassHeld()
    if not IsEnabled("enableAutoQuestModifierBypass") then
        return false
    end

    return IsModifierHeld(GetConfiguredModifier("autoQuestModifier"))
end

local function CopperToMoneyString(copper)
    if not copper or copper <= 0 then
        return GetCoinTextureString(0)
    end
    return GetCoinTextureString(copper)
end

--------------------------------------------------
-- Character setup
--------------------------------------------------

local function SetCVarSafe(name, value)
    if C_CVar and C_CVar.SetCVar then
        C_CVar.SetCVar(name, tostring(value))
    else
        SetCVar(name, tostring(value))
    end
end

local function ApplyAutoLootOnLogin()
    if not IsEnabled("enableAutoLootOnLogin") then
        return
    end

    SetCVarSafe("autoLootDefault", 1)

    if ns.DebugPrint then
        ns.DebugPrint("Enabled Auto Loot on login")
    end
end

local function ApplyActionTargetingOnLogin()
    if not IsEnabled("enableActionTargetingOnLogin") then
        return
    end

    SetCVarSafe("SoftTargetEnemy", 3)

    if ns.DebugPrint then
        ns.DebugPrint("Enabled Action Targeting on login")
    end
end

local function ApplyMouseoverCastingOnLogin()
    if not IsEnabled("enableMouseoverCastingOnLogin") then
        return
    end

    SetCVarSafe("enableMouseoverCast", 1)

    if ns.DebugPrint then
        ns.DebugPrint("Enabled Mouseover Casting on login")
    end
end

local function ApplySelectedActionBarsOnLogin()
    if not IsEnabled("enableAutoActionBarsOnLogin") then
        return
    end

    local settings = Settings
    if not settings or not settings.GetSetting then
        return
    end

    for bar = 2, 8 do
        if IsEnabled("enableActionBar" .. bar) then
            local setting = settings.GetSetting("PROXY_SHOW_ACTIONBAR_" .. bar)
            if setting and not setting:GetValue() then
                setting:SetValue(true)
            end
        end
    end

    if ns.DebugPrint then
        ns.DebugPrint("Applied selected action bar visibility on login")
    end
end

local function ApplyCharacterSetup()
    pendingCharacterSetup = false

    if InCombatLockdown and InCombatLockdown() then
        pendingCharacterSetup = true
        if ns.DebugPrint then
            ns.DebugPrint("Character setup delayed until combat ends")
        end
        return
    end

    ApplyAutoLootOnLogin()
    ApplyActionTargetingOnLogin()
    ApplyMouseoverCastingOnLogin()
    ApplySelectedActionBarsOnLogin()
end

--------------------------------------------------
-- Interface tweaks
--------------------------------------------------

local function ApplyErrorTextState()
    local frame = _G.UIErrorsFrame
    if not frame or not frame.IsEventRegistered or not frame.RegisterEvent or not frame.UnregisterEvent then
        return
    end

    if IsEnabled("hideErrorText") then
        if frame:IsEventRegistered("UI_ERROR_MESSAGE") then
            frame:UnregisterEvent("UI_ERROR_MESSAGE")
        end
        if frame.Clear then
            frame:Clear()
        end
    else
        if not frame:IsEventRegistered("UI_ERROR_MESSAGE") then
            frame:RegisterEvent("UI_ERROR_MESSAGE")
        end
    end
end

local function ApplyZoneTextState()
    local zoneFrame = _G.ZoneTextFrame
    local subZoneFrame = _G.SubZoneTextFrame

    if zoneFrame and zoneFrame.RegisterEvent and zoneFrame.UnregisterEvent then
        if IsEnabled("hideZoneText") then
            for _, eventName in ipairs(zoneTextEvents) do
                if zoneFrame:IsEventRegistered(eventName) then
                    zoneFrame:UnregisterEvent(eventName)
                end
            end
            if zoneFrame:IsShown() then
                zoneFrame:Hide()
            end
        else
            for _, eventName in ipairs(zoneTextEvents) do
                if not zoneFrame:IsEventRegistered(eventName) then
                    zoneFrame:RegisterEvent(eventName)
                end
            end
        end
    end

    if subZoneFrame and IsEnabled("hideZoneText") and subZoneFrame:IsShown() then
        subZoneFrame:Hide()
    end
end

local function ApplyTalkingHeadState()
    local frame = _G.TalkingHeadFrame
    if not frame then
        return
    end

    if not talkingHeadHooked then
        talkingHeadHooked = true

        frame:HookScript("OnShow", function(self)
            if IsEnabled("hideTalkingHead") then
                self:Hide()
            end
        end)
    end

    if IsEnabled("hideTalkingHead") and frame:IsShown() then
        frame:Hide()
    end
end

local function ApplyInterfaceSettings()
    ApplyTalkingHeadState()
    ApplyErrorTextState()
    ApplyZoneTextState()
end

--------------------------------------------------
-- Cutscene helpers
--------------------------------------------------

local function IsCutscenePopup(which)
    if type(which) ~= "string" then
        return false
    end

    return which:find("CINEMATIC", 1, true) ~= nil
        or which:find("MOVIE", 1, true) ~= nil
end

local function AcceptVisibleCutscenePopup()
    for i = 1, (STATICPOPUP_NUMDIALOGS or 4) do
        local popup = _G["StaticPopup" .. i]
        if popup and popup:IsShown() and IsCutscenePopup(popup.which) then
            local button = popup.button1
            if button and button:IsShown() and button:IsEnabled() then
                button:Click()
                if ns.DebugPrint then
                    ns.DebugPrint("Accepted cutscene skip confirmation")
                end
                return true
            end
        end
    end

    return false
end

local function SkipMovieNow()
    if not IsEnabled("enableAutoSkipCutscenes") then
        return
    end

    if MovieFrame and MovieFrame:IsShown() and MovieFrame.StopMovie then
        MovieFrame:StopMovie()
        if ns.DebugPrint then
            ns.DebugPrint("Auto-skipped movie")
        end
    end
end

local function SkipCinematicNow()
    if not IsEnabled("enableAutoSkipCutscenes") then
        return
    end

    if StopCinematic and ((CinematicFrame and CinematicFrame:IsShown()) or (InCinematic and InCinematic())) then
        StopCinematic()
        if ns.DebugPrint then
            ns.DebugPrint("Auto-skipped cinematic")
        end
    end
end

local function SetupCutsceneHooks()
    if cutsceneHooksReady then
        return
    end

    cutsceneHooksReady = true

    hooksecurefunc("StaticPopup_Show", function(which)
        if not IsEnabled("enableQuickSkipCutscenes") then
            return
        end

        if not IsCutscenePopup(which) then
            return
        end

        C_Timer.After(0, AcceptVisibleCutscenePopup)
    end)

    if MovieFrame and not MovieFrame.RivTweaksMovieSkipHooked then
        MovieFrame.RivTweaksMovieSkipHooked = true
        MovieFrame:HookScript("OnShow", function()
            if IsEnabled("enableAutoSkipCutscenes") then
                C_Timer.After(0, SkipMovieNow)
            end
        end)
    end

    if CinematicFrame and not CinematicFrame.RivTweaksCinematicSkipHooked then
        CinematicFrame.RivTweaksCinematicSkipHooked = true
        CinematicFrame:HookScript("OnShow", function()
            if IsEnabled("enableAutoSkipCutscenes") then
                C_Timer.After(0, SkipCinematicNow)
            end
        end)
    end
end

--------------------------------------------------
-- Difficulty automation
--------------------------------------------------

local function IsListedInPremadeGroups()
    return C_LFGList and C_LFGList.HasActiveEntryInfo and C_LFGList.HasActiveEntryInfo()
end

local function IsSafeToApplyDifficulty()
    if InCombatLockdown and InCombatLockdown() then
        return false
    end

    local inInstance = IsInInstance()
    if inInstance then
        return false
    end

    if IsListedInPremadeGroups() then
        return false
    end

    return true
end

local function ApplyAutoDungeonDifficulty()
    if not IsEnabled("enableAutoDungeonDifficulty") then
        return
    end

    if not IsSafeToApplyDifficulty() then
        return
    end

    local db = GetDB()
    if not db or not db.autoDungeonDifficulty then
        return
    end

    if GetDungeonDifficultyID and SetDungeonDifficultyID then
        local current = GetDungeonDifficultyID()
        if current ~= db.autoDungeonDifficulty then
            SetDungeonDifficultyID(db.autoDungeonDifficulty)
            if ns.DebugPrint then
                --ns.DebugPrint("Applied auto dungeon difficulty:", db.autoDungeonDifficulty)
            end
        end
    end
end

local function ApplyAutoRaidDifficulty()
    if not IsEnabled("enableAutoRaidDifficulty") then
        return
    end

    if not IsSafeToApplyDifficulty() then
        return
    end

    local db = GetDB()
    if not db or not db.autoRaidDifficulty then
        return
    end

    if GetRaidDifficultyID and SetRaidDifficultyID then
        local current = GetRaidDifficultyID()
        if current ~= db.autoRaidDifficulty then
            SetRaidDifficultyID(db.autoRaidDifficulty)
            if ns.DebugPrint then
               -- ns.DebugPrint("Applied auto raid difficulty:", db.autoRaidDifficulty)
            end
        end
    end
end

local function ApplyOpenTriggeredDifficulties()
    if IsEnabled("autoDungeonReapplyOnOpen") then
        ApplyAutoDungeonDifficulty()
    end

    if IsEnabled("autoRaidReapplyOnOpen") then
        ApplyAutoRaidDifficulty()
    end
end

local function HandleDifficultyInstanceTransition()
    local inInstance, instanceType = IsInInstance()

    if not inInstance and lastInstanceType == "party" and IsEnabled("autoDungeonReapplyOnLeave") then
        ApplyAutoDungeonDifficulty()
    end

    if not inInstance and lastInstanceType == "raid" and IsEnabled("autoRaidReapplyOnLeave") then
        ApplyAutoRaidDifficulty()
    end

    if inInstance then
        lastInstanceType = instanceType
    else
        lastInstanceType = nil
    end
end

local function SetupDifficultyHooks()
    if difficultyHooksReady then
        return
    end

    difficultyHooksReady = true

    hooksecurefunc("PVEFrame_ShowFrame", function()
        C_Timer.After(0, ApplyOpenTriggeredDifficulties)
    end)

    if EncounterJournal and not EncounterJournal.RivTweaksDifficultyHooked then
        EncounterJournal.RivTweaksDifficultyHooked = true
        EncounterJournal:HookScript("OnShow", function()
            C_Timer.After(0, ApplyOpenTriggeredDifficulties)
        end)
    end
end

--------------------------------------------------
-- Auto repair
--------------------------------------------------

local function HandleAutoRepair()
    if not IsEnabled("enableAutoRepair") then
        return
    end

    if not CanMerchantRepair or not CanMerchantRepair() then
        return
    end

    local repairCost, canRepair = GetRepairAllCost()
    if not canRepair or not repairCost or repairCost <= 0 then
        return
    end

    local usedGuildFunds = false

    if IsEnabled("useGuildRepairFunds") and CanGuildBankRepair and CanGuildBankRepair() then
        RepairAllItems(1)
        usedGuildFunds = true
    else
        RepairAllItems()
    end

    if ns.DebugPrint then
        if usedGuildFunds then
            ns.DebugPrint("Auto-repaired gear using guild funds for " .. CopperToMoneyString(repairCost))
        else
            ns.DebugPrint("Auto-repaired gear for " .. CopperToMoneyString(repairCost))
        end
    end
end

--------------------------------------------------
-- Auto sell junk
--------------------------------------------------

local function ManualSellAllJunk()
    if not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then
        return
    end

    for bag = 0, 5 do
        local numSlots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
            local itemInfo = C_Container.GetContainerItemInfo(bag, slot)
            if itemInfo and itemInfo.hyperlink and not itemInfo.isLocked then
                local _, _, quality, _, _, _, _, _, _, _, vendorPrice = GetItemInfo(itemInfo.hyperlink)
                if quality == 0 and vendorPrice and vendorPrice > 0 then
                    C_Container.UseContainerItem(bag, slot)
                end
            end
        end
    end
end

local function HandleAutoSellJunk()
    if not IsEnabled("enableAutoSellJunk") then
        return
    end

    if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems then
        C_MerchantFrame.SellAllJunkItems()
        if ns.DebugPrint then
            ns.DebugPrint("Sold all junk items")
        end
        return
    end

    ManualSellAllJunk()
    if ns.DebugPrint then
        ns.DebugPrint("Sold junk items with manual fallback")
    end
end

--------------------------------------------------
-- Skip gossip
--------------------------------------------------

local function HandleSkipGossip()
    if not IsEnabled("enableSkipGossip") then
        return
    end

    if IsSkipGossipBypassHeld() then
        if ns.DebugPrint then
            ns.DebugPrint("Skip gossip bypassed by held modifier")
        end
        return
    end

    if not C_GossipInfo or not C_GossipInfo.GetOptions or not C_GossipInfo.SelectOption then
        return
    end

    if C_GossipInfo.GetNumActiveQuests and C_GossipInfo.GetNumActiveQuests() > 0 then
        return
    end

    if C_GossipInfo.GetNumAvailableQuests and C_GossipInfo.GetNumAvailableQuests() > 0 then
        return
    end

    local options = C_GossipInfo.GetOptions()
    if not options or #options ~= 1 then
        return
    end

    local option = options[1]
    if not option then
        return
    end

    local optionID = option.gossipOptionID or option.optionID or option.id
    if not optionID then
        return
    end

    C_GossipInfo.SelectOption(optionID)

    if ns.DebugPrint then
        ns.DebugPrint("Auto-selected single gossip option")
    end
end

--------------------------------------------------
-- Auto quest
--------------------------------------------------

local function HandleGossipAutoQuest()
    if not IsEnabled("enableAutoQuest") then
        return
    end

    if IsAutoQuestBypassHeld() then
        if ns.DebugPrint then
            ns.DebugPrint("Auto quest bypassed by held modifier")
        end
        return
    end

    if not C_GossipInfo then
        return
    end

    if C_GossipInfo.GetAvailableQuests and C_GossipInfo.SelectAvailableQuest then
        local available = C_GossipInfo.GetAvailableQuests()
        if available then
            for _, questInfo in ipairs(available) do
                local questID = questInfo.questID
                if questID then
                    C_GossipInfo.SelectAvailableQuest(questID)
                end
            end
        end
    end

    if C_GossipInfo.GetActiveQuests and C_GossipInfo.SelectActiveQuest then
        local active = C_GossipInfo.GetActiveQuests()
        if active then
            for _, questInfo in ipairs(active) do
                if questInfo.isComplete then
                    local questID = questInfo.questID
                    if questID then
                        C_GossipInfo.SelectActiveQuest(questID)
                    end
                end
            end
        end
    end
end

local function HandleQuestDetailAutoAccept()
    if not IsEnabled("enableAutoQuest") then
        return
    end

    if IsAutoQuestBypassHeld() then
        if ns.DebugPrint then
            ns.DebugPrint("Auto quest accept bypassed by held modifier")
        end
        return
    end

    if QuestGetAutoAccept and QuestGetAutoAccept() then
        return
    end

    C_Timer.After(0.05, function()
        if IsEnabled("enableAutoQuest") and not IsAutoQuestBypassHeld() and AcceptQuest then
            AcceptQuest()
        end
    end)
end

local function HandleQuestProgressAutoComplete()
    if not IsEnabled("enableAutoQuest") then
        return
    end

    if IsAutoQuestBypassHeld() then
        if ns.DebugPrint then
            ns.DebugPrint("Auto quest progress bypassed by held modifier")
        end
        return
    end

    if IsQuestCompletable and IsQuestCompletable() and CompleteQuest then
        C_Timer.After(0.05, function()
            if IsEnabled("enableAutoQuest")
                and not IsAutoQuestBypassHeld()
                and IsQuestCompletable
                and IsQuestCompletable()
                and CompleteQuest then
                CompleteQuest()
            end
        end)
    end
end

local function HandleQuestCompleteAutoReward()
    if not IsEnabled("enableAutoQuest") then
        return
    end

    if IsAutoQuestBypassHeld() then
        if ns.DebugPrint then
            ns.DebugPrint("Auto quest reward bypassed by held modifier")
        end
        return
    end

    local numChoices = GetNumQuestChoices and GetNumQuestChoices() or 0
    if numChoices > 1 then
        return
    end

    C_Timer.After(0.05, function()
        if not IsEnabled("enableAutoQuest") or IsAutoQuestBypassHeld() then
            return
        end

        local choices = GetNumQuestChoices and GetNumQuestChoices() or 0
        if choices > 1 then
            return
        end

        if GetQuestReward then
            GetQuestReward(1)
        end
    end)
end

--------------------------------------------------
-- Auto release spirit
--------------------------------------------------

local function HandleAutoReleaseSpirit()
    if not IsEnabled("enableAutoReleaseSpirit") then
        return
    end

    if UnitIsDead and UnitIsDead("player") and not UnitIsGhost("player") then
        C_Timer.After(0.5, function()
            if IsEnabled("enableAutoReleaseSpirit") and UnitIsDead("player") and not UnitIsGhost("player") then
                RepopMe()
            end
        end)
    end
end

--------------------------------------------------
-- Event handler
--------------------------------------------------

f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("MERCHANT_SHOW")
f:RegisterEvent("GOSSIP_SHOW")
f:RegisterEvent("QUEST_DETAIL")
f:RegisterEvent("QUEST_PROGRESS")
f:RegisterEvent("QUEST_COMPLETE")
f:RegisterEvent("PLAYER_DEAD")
f:RegisterEvent("CINEMATIC_START")
f:RegisterEvent("PLAY_MOVIE")

f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ApplyInterfaceSettings()
        SetupCutsceneHooks()
        SetupDifficultyHooks()
        C_Timer.After(0.5, ApplyCharacterSetup)
        C_Timer.After(0.5, HandleDifficultyInstanceTransition)
    elseif event == "PLAYER_ENTERING_WORLD" then
        C_Timer.After(1.0, function()
            ApplyInterfaceSettings()
            SetupCutsceneHooks()
            SetupDifficultyHooks()
            ApplyCharacterSetup()
            HandleDifficultyInstanceTransition()
        end)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingCharacterSetup then
            C_Timer.After(0.1, ApplyCharacterSetup)
        end
    elseif event == "CINEMATIC_START" then
        if IsEnabled("enableAutoSkipCutscenes") then
            C_Timer.After(0, SkipCinematicNow)
        end
    elseif event == "PLAY_MOVIE" then
        if IsEnabled("enableAutoSkipCutscenes") then
            C_Timer.After(0, SkipMovieNow)
        end
    elseif event == "MERCHANT_SHOW" then
        HandleAutoRepair()
        HandleAutoSellJunk()
    elseif event == "GOSSIP_SHOW" then
        HandleGossipAutoQuest()
        HandleSkipGossip()
    elseif event == "QUEST_DETAIL" then
        HandleQuestDetailAutoAccept()
    elseif event == "QUEST_PROGRESS" then
        HandleQuestProgressAutoComplete()
    elseif event == "QUEST_COMPLETE" then
        HandleQuestCompleteAutoReward()
    elseif event == "PLAYER_DEAD" then
        HandleAutoReleaseSpirit()
    end
end)