local _, Shed = ...

local Batch = { state = "idle", generation = 0 }
Shed.Batch = Batch

local function conflictingPopup()
    return StaticPopup_Visible("ABANDON_QUEST")
        or StaticPopup_Visible("ABANDON_QUEST_WITH_ITEMS")
end

function Batch:IsBusy()
    return self.state ~= "idle"
end

function Batch:StatusText()
    if self.state == "confirming" then
        return "Confirming abandonment in dialog..."
    elseif self.state == "processing" and self.ids then
        local current = math.min(self.index or 1, #self.ids)
        return string.format("Abandoning quest %d of %d...", current, #self.ids)
    end
    return nil
end

function Batch:Prepare(ids)
    if self:IsBusy() or #ids == 0 then
        return false
    end
    if InCombatLockdown() then
        Shed:Print("Cannot abandon quests during combat.")
        return false
    end
    if conflictingPopup() then
        Shed:Print("Close the other abandon-quest confirmation first.")
        return false
    end
    self.ids = {}
    for i, id in ipairs(ids) do
        self.ids[i] = id
    end
    self.state = "confirming"
    self.index = 1
    self.abandoned = 0
    self.skipped = {}
    self.failure = nil
    self.stopReason = nil
    self.waiting = nil
    self.generation = self.generation + 1
    Shed:UpdateUI()
    return true
end

function Batch:Cancel()
    if self.state == "confirming" then
        self.state = "idle"
        self.ids = nil
        self.generation = self.generation + 1
        Shed:QueueRefresh()
        Shed:UpdateUI()
    end
end

function Batch:Start()
    if self.state ~= "confirming" then
        return
    end
    self.state = "processing"
    Shed:UpdateUI()
    self:Next()
end

function Batch:Finish()
    local remaining = #self.ids - self.index + 1
    local summary = string.format("Abandoned %d; skipped %d; not processed %d.",
        self.abandoned, #self.skipped, math.max(remaining, 0))
    if self.failure then
        summary = summary .. " " .. self.failure
    elseif self.stopReason then
        summary = summary .. " " .. self.stopReason
    end
    for _, reason in ipairs(self.skipped) do
        summary = summary .. " " .. reason
    end
    self.state = "idle"
    self.waiting = nil
    self.generation = self.generation + 1
    self.ids = nil
    Shed:Print(summary)
    Shed.lastResult = summary
    Shed:QueueRefresh()
    Shed:UpdateUI()
end

function Batch:Stop(reason)
    if self.state == "confirming" then
        StaticPopup_Hide("SHED_CONFIRM_ABANDON")
        self:Cancel()
        Shed:Print(reason)
    elseif self.state == "processing" then
        self.stopReason = self.stopReason or reason
        if not self.waiting and not self.issuing then
            self:Finish()
        end
    end
end

function Batch:Confirmed(id)
    if self.state ~= "processing" or self.waiting ~= id then
        return
    end
    self.waiting = nil
    Shed.selected[id] = nil
    self.abandoned = self.abandoned + 1
    self.index = self.index + 1
    local generation = self.generation
    C_Timer.After(0, function()
        if self.state == "processing" and self.generation == generation then
            self:Next()
        end
    end)
end

function Batch:OnQuestRemoved(id)
    if self.state == "processing" and self.waiting == id then
        self:Confirmed(id)
    end
end

function Batch:OnLogUpdate()
    if self.state == "processing" and self.waiting
        and not C_QuestLog.IsOnQuest(self.waiting) then
        self:Confirmed(self.waiting)
    end
end

function Batch:Next()
    if self.state ~= "processing" or self.waiting then
        return
    end
    if self.stopReason then
        self:Finish()
        return
    end
    if InCombatLockdown() then
        self.stopReason = "Combat started."
        self:Finish()
        return
    end
    if conflictingPopup() then
        self.stopReason = "Another abandon-quest confirmation opened."
        self:Finish()
        return
    end

    while self.index <= #self.ids do
        local id = self.ids[self.index]
        local index = C_QuestLog.GetLogIndexForQuestID(id)
        if not C_QuestLog.IsOnQuest(id) then
            self.skipped[#self.skipped + 1] = "Quest " .. id .. " is no longer in the log."
            Shed.selected[id] = nil
            self.index = self.index + 1
        elseif not C_QuestLog.CanAbandonQuest(id)
            or (C_QuestLog.IsQuestDisabledForSession
                and C_QuestLog.IsQuestDisabledForSession(id)) then
            self.skipped[#self.skipped + 1] = "Quest " .. id .. " cannot be abandoned."
            Shed.selected[id] = nil
            self.index = self.index + 1
        else
            local info = index and C_QuestLog.GetInfo(index)
            if index and (not info or info.questID ~= id) then
                self.failure = "Quest " .. id .. " could not be verified."
                self:Finish()
                return
            end
            local previous = C_QuestLog.GetSelectedQuest()
            self.waiting = id
            self.issuing = true
            Shed:UpdateUI()
            local ok, err = pcall(function()
                C_QuestLog.SetSelectedQuest(id)
                C_QuestLog.SetAbandonQuest()
                if C_QuestLog.GetAbandonQuest() ~= id then
                    error("The client selected a different quest.")
                end
                C_QuestLog.AbandonQuest()
            end)
            self.issuing = false
            if previous and previous ~= id and C_QuestLog.IsOnQuest(previous) then
                C_QuestLog.SetSelectedQuest(previous)
            end
            if not ok then
                self.waiting = nil
                self.failure = "Could not abandon quest " .. id .. ": " .. tostring(err)
                self:Finish()
                return
            end
            if self.waiting == id then
                local generation = self.generation
                C_Timer.After(5, function()
                    if self.state == "processing" and self.generation == generation
                        and self.waiting == id then
                        self.waiting = nil
                        self.failure = "No confirmation that quest " .. id .. " was abandoned."
                        self:Finish()
                    end
                end)
            end
            return
        end
    end
    self:Finish()
end
