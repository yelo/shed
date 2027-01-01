local addonName, Shed = ...

Shed.name = addonName
Shed.selected = {}
Shed.manualSelected = {}
Shed.excluded = {}
Shed.filterSelected = {}
Shed.filters = {
    difficulty = {},
    zones = {},
    types = {},
    status = {},
    minLevel = "",
    maxLevel = "",
    title = "",
}
Shed.quests = {}

function Shed.Print(_, message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff80c080Shed:|r " .. message)
end

function Shed:Refresh()
    self.quests = self:GetQuests()
    self:ReconcileSelection()
    if self.UpdateUI then
        self:UpdateUI()
    end
end

function Shed:QueueRefresh()
    if self.refreshQueued then
        return
    end
    self.refreshQueued = true
    C_Timer.After(0, function()
        self.refreshQueued = false
        self:Refresh()
        if self.Batch and self.Batch.OnLogUpdate then
            self.Batch:OnLogUpdate()
        end
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("QUEST_LOG_CRITERIA_UPDATE")
events:RegisterEvent("QUEST_ACCEPTED")
events:RegisterEvent("QUEST_REMOVED")
events:RegisterEvent("QUEST_DATA_LOAD_RESULT")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, ...)
    if event == "QUEST_LOG_UPDATE" and Shed.suppressHeaderUpdates then
        return
    end
    if event == "ADDON_LOADED" then
        local loaded = ...
        if loaded == addonName then
            ShedDB = type(ShedDB) == "table" and ShedDB or {}
            if type(ShedDB.confirm) ~= "boolean" then
                ShedDB.confirm = true
            end
            SLASH_SHED1 = "/shed"
            SlashCmdList.SHED = function()
                Shed:ToggleUI()
            end
        end
    elseif event == "PLAYER_LOGIN" then
        Shed:AddMinimapButton()
        Shed:Refresh()
    elseif event == "QUEST_REMOVED" then
        local questID = ...
        Shed.Batch:OnQuestRemoved(questID)
        Shed:QueueRefresh()
    elseif event == "PLAYER_REGEN_DISABLED" then
        Shed.Batch:Stop("Combat started.")
        Shed:QueueRefresh()
    elseif event == "PLAYER_REGEN_ENABLED" then
        Shed:QueueRefresh()
    else
        Shed:QueueRefresh()
    end
end)
