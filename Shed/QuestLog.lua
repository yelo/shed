local _, Shed = ...

local difficultyNames = {
    Trivial = "grey",
    Easy = "green",
    Fair = "yellow",
    Difficult = "orange",
    Impossible = "red",
}

local function getDifficulty(id)
    local value = C_PlayerInfo.GetContentDifficultyQuestForPlayer(id)
    for key, name in pairs(difficultyNames) do
        if Enum.RelativeContentDifficulty[key] == value then
            return name, value
        end
    end
    return nil, value
end

local function getTypes(id)
    local result = {}
    local tag = C_QuestLog.GetQuestTagInfo(id)
    local idTag = tag and tag.tagID
    local tags = Enum.QuestTag
    local constants = Constants.QuestConsts
    if C_QuestLog.IsEliteQuest(id) then
        result.elite = true
    end
    if idTag and (idTag == constants.QUEST_INFO_DUNGEON_ID or idTag == tags.Dungeon) then
        result.dungeon = true
    elseif idTag and (idTag == constants.QUEST_INFO_PVP_ID or idTag == tags.PvP) then
        result.pvp = true
    elseif idTag and (idTag == constants.QUEST_INFO_RAID_ID or idTag == tags.Raid
        or idTag == tags.Raid10 or idTag == tags.Raid25) then
        result.raid = true
    elseif idTag == nil and not result.elite then
        result.normal = true
    end
    return result, tag and tag.tagName
end

local function collectQuests()
    local quests = {}
    local zone = OTHER or "Other"
    local zoneKey = zone
    local numEntries = C_QuestLog.GetNumQuestLogEntries()
    for index = 1, numEntries do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            zone = info.title or (OTHER or "Other")
            zoneKey = tostring(info.headerSortKey or zone)
        elseif info and info.questID and info.questID > 0 and not info.isHidden
            and not info.isInternalOnly and not info.isTask
            and (not info.isBounty or C_QuestLog.IsComplete(info.questID)) then
            local id = info.questID
            local difficulty, difficultyValue = getDifficulty(id)
            local types, tagName = getTypes(id)
            local complete = C_QuestLog.IsComplete(id)
            local failed = C_QuestLog.IsFailed(id)
            local canAbandon = C_QuestLog.CanAbandonQuest(id)
            if C_QuestLog.IsQuestDisabledForSession
                and C_QuestLog.IsQuestDisabledForSession(id) then
                canAbandon = false
            end
            local level = info.difficultyLevel
            local ready = info.title and info.title ~= "" and type(level) == "number"
                and level > 0 and difficulty ~= nil
            Shed.requestedQuestData = Shed.requestedQuestData or {}
            if not ready and C_QuestLog.RequestLoadQuestByID and not Shed.requestedQuestData[id] then
                Shed.requestedQuestData[id] = true
                C_QuestLog.RequestLoadQuestByID(id)
            end
            quests[#quests + 1] = {
                id = id,
                title = info.title or (RETRIEVING_DATA or "Retrieving data"),
                level = level,
                difficulty = difficulty,
                difficultyValue = difficultyValue,
                zone = zone,
                zoneKey = zoneKey,
                types = types,
                tagName = tagName,
                status = failed and "failed" or (complete and "complete" or "incomplete"),
                eligible = ready and canAbandon,
                reason = not ready and "Quest information is not available yet."
                    or (not canAbandon and "This quest cannot be abandoned." or nil),
            }
        end
    end
    return quests
end

local function headerKey(info)
    return tostring(info.headerSortKey or info.title or "")
end

function Shed.GetQuests(_)
    local entries, totalQuests = C_QuestLog.GetNumQuestLogEntries()
    local visible, collapsed = 0, false
    for index = 1, entries do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            collapsed = collapsed or info.isCollapsed
        elseif info then
            visible = visible + 1
        end
    end
    if not collapsed or not totalQuests or visible >= totalQuests then
        return collectQuests()
    end

    local states = {}
    local previousIgnore = QuestMapFrame and QuestMapFrame.ignoreQuestLogUpdate
    Shed.headerScanGeneration = (Shed.headerScanGeneration or 0) + 1
    local generation = Shed.headerScanGeneration
    Shed.suppressHeaderUpdates = true
    if QuestMapFrame then QuestMapFrame.ignoreQuestLogUpdate = true end
    local ok, result = pcall(function()
        local index = 1
        while index <= C_QuestLog.GetNumQuestLogEntries() do
            local info = C_QuestLog.GetInfo(index)
            if info and info.isHeader and info.isCollapsed then
                states[headerKey(info)] = true
                ExpandQuestHeader(index)
            end
            index = index + 1
        end
        return collectQuests()
    end)
    for index = C_QuestLog.GetNumQuestLogEntries(), 1, -1 do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader and states[headerKey(info)] and not info.isCollapsed then
            CollapseQuestHeader(index)
        end
    end
    if QuestMapFrame then QuestMapFrame.ignoreQuestLogUpdate = previousIgnore end
    C_Timer.After(0, function()
        if Shed.headerScanGeneration == generation then
            Shed.suppressHeaderUpdates = false
        end
    end)
    if not ok then error(result) end
    return result
end
