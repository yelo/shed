local Shed = {
    filters = { difficulty = {}, zones = {}, types = {}, status = {},
        minLevel = "", maxLevel = "", title = "" },
    selected = {},
    quests = {},
    messages = {},
}
function Shed:Print(message) self.messages[#self.messages + 1] = message end
function Shed.UpdateUI(_) end
function Shed.QueueRefresh(_) end

local data, timers, popup, combat, target, selected, callCount, syncRemove
local difficulty = { Trivial = 0, Easy = 1, Fair = 2, Difficult = 3, Impossible = 4 }
Enum = {
    RelativeContentDifficulty = difficulty,
    QuestTag = { Dungeon = 81, Raid = 62, Raid10 = 88, Raid25 = 89, PvP = 41 },
}
Constants = { QuestConsts = {
    QUEST_INFO_DUNGEON_ID = 81, QUEST_INFO_RAID_ID = 62, QUEST_INFO_PVP_ID = 41,
} }
OTHER, RETRIEVING_DATA = "Other", "Retrieving data"
local function lookup(id)
    for index, info in ipairs(data) do
        if not info.isHeader and info.questID == id then return index, info end
    end
end
C_PlayerInfo = { GetContentDifficultyQuestForPlayer = function(id)
    local _, info = lookup(id)
    return info.difficulty
end }
C_QuestLog = {
    GetNumQuestLogEntries = function() return #data end,
    GetInfo = function(index) return data[index] end,
    GetLogIndexForQuestID = function(id) return lookup(id) end,
    IsOnQuest = function(id) return lookup(id) ~= nil end,
    GetQuestTagInfo = function(id)
        local _, info = lookup(id)
        return info.tag and { tagID = info.tag, tagName = "tag" } or nil
    end,
    IsEliteQuest = function(id) local _, info = lookup(id); return info.elite or false end,
    IsComplete = function(id) local _, info = lookup(id); return info.complete or false end,
    IsFailed = function(id) local _, info = lookup(id); return info.failed or false end,
    CanAbandonQuest = function(id) local _, info = lookup(id); return info.canAbandon ~= false end,
    IsQuestDisabledForSession = function(id) local _, info = lookup(id); return info.disabled or false end,
    RequestLoadQuestByID = function() end,
    GetSelectedQuest = function() return selected end,
    SetSelectedQuest = function(id) selected = id end,
    SetAbandonQuest = function() target = selected end,
    GetAbandonQuest = function() return target end,
    AbandonQuest = function()
        callCount = callCount + 1
        if syncRemove then
            local index = lookup(target)
            table.remove(data, index)
            Shed.Batch:OnQuestRemoved(target)
        end
    end,
}
C_Timer = { After = function(delay, fn) timers[#timers + 1] = { delay = delay, fn = fn } end }
function InCombatLockdown() return combat end
function StaticPopup_Visible() return popup end
function StaticPopup_Hide() end

assert(loadfile("Shed/QuestLog.lua"))("Shed", Shed)
assert(loadfile("Shed/Selection.lua"))("Shed", Shed)
assert(loadfile("Shed/Batch.lua"))("Shed", Shed)

local count = 0
local function test(name, fn)
    local ok, err = pcall(fn)
    if not ok then error(name .. ": " .. tostring(err), 0) end
    count = count + 1
end
local function equal(actual, expected)
    assert(actual == expected, "expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
local function clearFilters()
    Shed.filters = { difficulty = {}, zones = {}, types = {}, status = {},
        minLevel = "", maxLevel = "", title = "" }
end
local function reset()
    data = {
        { isHeader = true, title = "Westfall", headerSortKey = 12, isCollapsed = true },
        { questID = 1, title = "A Warning", difficultyLevel = 10, difficulty = 0 },
        { questID = 2, title = "A Warning", difficultyLevel = 12, difficulty = 1,
            tag = 81, elite = true, complete = true },
        { isHeader = true, title = "Dungeon", headerSortKey = 22 },
        { questID = 3, title = "Finale", difficultyLevel = 20, difficulty = 2,
            tag = 62, failed = true, complete = true },
        { questID = 4, title = "Locked", difficultyLevel = 20, difficulty = 2, canAbandon = false },
    }
    timers, popup, combat, target, selected, callCount, syncRemove = {}, nil, false, nil, 1, 0, false
    Shed.messages, Shed.selected, Shed.requestedQuestData = {}, {}, {}
    Shed.manualSelected, Shed.excluded, Shed.filterSelected = {}, {}, {}
    clearFilters()
    Shed.Batch.state = "idle"
    Shed.Batch.generation = Shed.Batch.generation + 1
    Shed.Batch.waiting, Shed.Batch.issuing = nil, false
    Shed.quests = Shed:GetQuests()
end
local function runNextTimer(delay)
    for i, timer in ipairs(timers) do
        if timer.delay == delay then
            table.remove(timers, i)
            timer.fn()
            return
        end
    end
    error("timer not found: " .. delay)
end
local function removeQuest(id)
    local index = lookup(id)
    table.remove(data, index)
    Shed.Batch:OnQuestRemoved(id)
end

test("snapshot uses IDs, category and status", function()
    reset()
    equal(#Shed.quests, 4)
    equal(Shed.quests[1].zone, "Westfall")
    equal(Shed.quests[1].difficulty, "grey")
    equal(Shed.quests[1].types.normal, true)
    equal(Shed.quests[2].types.dungeon, true)
    equal(Shed.quests[2].types.elite, true)
    equal(Shed.quests[3].status, "failed")
    equal(Shed.quests[4].eligible, false)
end)

test("collapsed headers are expanded and restored when quests are hidden", function()
    reset()
    local oldNum, oldInfo = C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo
    local function visibleEntries()
        local entries, hidden = {}, false
        for _, info in ipairs(data) do
            if info.isHeader then
                hidden = info.isCollapsed
                entries[#entries + 1] = info
            elseif not hidden then
                entries[#entries + 1] = info
            end
        end
        return entries
    end
    C_QuestLog.GetNumQuestLogEntries = function() return #visibleEntries(), 4 end
    C_QuestLog.GetInfo = function(index) return visibleEntries()[index] end
    function ExpandQuestHeader(index) visibleEntries()[index].isCollapsed = false end
    function CollapseQuestHeader(index) visibleEntries()[index].isCollapsed = true end
    QuestMapFrame = { ignoreQuestLogUpdate = false }
    local quests = Shed:GetQuests()
    equal(#quests, 4)
    equal(quests[1].zone, "Westfall")
    equal(data[1].isCollapsed, true)
    equal(QuestMapFrame.ignoreQuestLogUpdate, false)
    local getTag = C_QuestLog.GetQuestTagInfo
    C_QuestLog.GetQuestTagInfo = function() error("metadata error") end
    local ok = pcall(function() Shed:GetQuests() end)
    C_QuestLog.GetQuestTagInfo = getTag
    equal(ok, false)
    equal(data[1].isCollapsed, true)
    equal(QuestMapFrame.ignoreQuestLogUpdate, false)
    C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo = oldNum, oldInfo
    QuestMapFrame = nil
end)

test("empty, invalid and inclusive level filters", function()
    reset()
    local valid, active = Shed:FilterState()
    equal(valid, true); equal(active, false)
    Shed:SelectMatches(); equal(next(Shed.selected), nil)
    Shed.filters.minLevel = "12"; Shed.filters.maxLevel = "12"
    Shed:SelectMatches()
    equal(Shed.selected[2], true); equal(Shed.selected[1], nil)
    Shed.filters.minLevel = "13"
    valid = Shed:FilterState(); equal(valid, false)
    Shed:SelectMatches(); equal(Shed.selected[2], true)
    Shed.filters.minLevel = "a"
    valid = Shed:FilterState(); equal(valid, false)
end)

test("AND across categories, OR within types and title matching", function()
    reset()
    Shed.filters.types.dungeon = true
    Shed.filters.types.raid = true
    Shed.filters.status.complete = true
    Shed.filters.title = "warning"
    Shed:SelectMatches()
    equal(Shed.selected[2], true); equal(Shed.selected[3], nil)
    Shed.filters.types.raid = nil
    Shed.filters.types.elite = true
    equal(Shed:Matches(Shed.quests[2]), true)
    Shed.filters.zones["22"] = true
    equal(Shed:Matches(Shed.quests[2]), false)
end)

test("live filters preserve manual choices and update on quest changes", function()
    reset()
    Shed:SetQuestSelected(Shed.quests[3], true)
    Shed.filters.difficulty.grey = true
    Shed:FilterChanged()
    equal(Shed.selected[1], true); equal(Shed.selected[3], true)
    Shed:SetQuestSelected(Shed.quests[1], false)
    Shed:ReconcileSelection()
    equal(Shed.selected[1], nil); equal(Shed.selected[3], true)
    Shed:SelectMatches(); equal(Shed.selected[1], true)
    data[2].difficulty = 1
    data[3].difficulty = 0
    Shed.quests = Shed:GetQuests()
    Shed:ReconcileSelection()
    equal(Shed.selected[1], nil); equal(Shed.selected[2], true)
    equal(Shed.selected[3], true)
    table.remove(data, lookup(3))
    Shed.quests = Shed:GetQuests()
    Shed:ReconcileSelection()
    equal(Shed.selected[3], nil); equal(Shed.selected[2], true)
end)

test("filter changes, clear and invalid input update selection safely", function()
    reset()
    Shed.filters.difficulty.grey = true
    Shed:FilterChanged()
    equal(Shed.selected[1], true)
    Shed:SetQuestSelected(Shed.quests[1], false)
    Shed:ReconcileSelection()
    equal(Shed.selected[1], nil)
    Shed.filters.title = "warning"
    Shed:FilterChanged()
    equal(Shed.selected[1], true)
    Shed:ClearSelection()
    Shed:ReconcileSelection()
    equal(Shed.selected[1], nil)
    Shed:SelectMatches()
    equal(Shed.selected[1], true)
    Shed.filters.minLevel = "bad"
    Shed:FilterChanged()
    equal(Shed.selected[1], true)
    Shed:SetQuestSelected(Shed.quests[2], true)
    equal(Shed.selected[2], true)
    Shed.filters.minLevel = "12"
    Shed:FilterChanged()
    equal(Shed.selected[1], nil); equal(Shed.selected[2], true)
end)

test("active filter defers new selections until batch finishes", function()
    reset()
    Shed.filters.difficulty.grey = true
    Shed:FilterChanged()
    Shed.Batch:Prepare({ 1 })
    data[3].difficulty = 0
    Shed.quests = Shed:GetQuests()
    Shed:ReconcileSelection()
    equal(Shed.selected[2], nil)
    Shed.Batch:Cancel()
    Shed:ReconcileSelection()
    equal(Shed.selected[2], true)
end)

test("missing metadata cannot be selected", function()
    reset()
    data[2].difficultyLevel = nil
    Shed.quests = Shed:GetQuests()
    Shed.filters.title = "warning"
    Shed:SelectMatches()
    equal(Shed.selected[1], nil); equal(Shed.selected[2], true)
end)

test("confirmation cancellation and conflict", function()
    reset()
    popup = true
    equal(Shed.Batch:Prepare({ 1 }), false); equal(callCount, 0)
    popup = false
    equal(Shed.Batch:Prepare({ 1 }), true)
    equal(Shed.Batch:Prepare({ 2 }), false)
    Shed.Batch:Cancel(); Shed.Batch:Start()
    equal(callCount, 0); equal(Shed.Batch.state, "idle")
end)

test("batch snapshots IDs and waits for matching acknowledgement", function()
    reset()
    local ids = { 1, 2 }
    Shed.selected[1], Shed.selected[2], Shed.selected[3] = true, true, true
    Shed.Batch:Prepare(ids)
    ids[2] = 3
    Shed.Batch:Start()
    equal(callCount, 1); equal(target, 1)
    Shed.Batch:OnQuestRemoved(3); equal(callCount, 1)
    removeQuest(1); runNextTimer(0)
    equal(callCount, 2); equal(target, 2)
    removeQuest(2); runNextTimer(0)
    equal(Shed.Batch.state, "idle")
    equal(Shed.selected[3], true)
    assert(Shed.messages[1]:find("Abandoned 2", 1, true))
end)

test("reentrant quest removed events", function()
    reset()
    syncRemove = true
    Shed.Batch:Prepare({ 1, 2 }); Shed.Batch:Start()
    runNextTimer(0); runNextTimer(0)
    equal(callCount, 2); equal(Shed.Batch.state, "idle")
end)

test("collapsed quest remains addressable by ID", function()
    reset()
    local getIndex = C_QuestLog.GetLogIndexForQuestID
    C_QuestLog.GetLogIndexForQuestID = function() return nil end
    Shed.Batch:Prepare({ 1 }); Shed.Batch:Start()
    equal(callCount, 1)
    table.remove(data, lookup(1))
    Shed.Batch:OnLogUpdate()
    runNextTimer(0)
    C_QuestLog.GetLogIndexForQuestID = getIndex
    equal(Shed.Batch.state, "idle")
    assert(Shed.messages[1]:find("Abandoned 1", 1, true))
end)

test("skip removed and ineligible entries", function()
    reset()
    Shed.selected[1], Shed.selected[4] = true, true
    Shed.Batch:Prepare({ 1, 4 })
    table.remove(data, lookup(1))
    Shed.Batch:Start()
    equal(callCount, 0); equal(Shed.Batch.state, "idle")
    assert(Shed.messages[1]:find("skipped 2", 1, true))
    equal(Shed.selected[1], nil); equal(Shed.selected[4], nil)
end)

test("target mismatch prevents abandonment", function()
    reset()
    local getTarget = C_QuestLog.GetAbandonQuest
    C_QuestLog.GetAbandonQuest = function() return 999 end
    Shed.Batch:Prepare({ 1 }); Shed.Batch:Start()
    C_QuestLog.GetAbandonQuest = getTarget
    equal(callCount, 0); equal(Shed.Batch.state, "idle")
    assert(Shed.messages[1]:find("different quest", 1, true))
end)

test("timeout and stale acknowledgements do not continue", function()
    reset()
    Shed.selected[1], Shed.selected[2] = true, true
    Shed.Batch:Prepare({ 1, 2 }); Shed.Batch:Start()
    runNextTimer(5)
    equal(Shed.Batch.state, "idle"); equal(callCount, 1)
    Shed.Batch:OnQuestRemoved(1)
    equal(callCount, 1); equal(Shed.selected[2], true)
    assert(Shed.messages[1]:find("No confirmation", 1, true))
end)

test("combat and window close stop after current acknowledgement", function()
    reset()
    Shed.selected[2] = true
    Shed.Batch:Prepare({ 1, 2 }); Shed.Batch:Start()
    Shed.Batch:Stop("Combat started.")
    removeQuest(1); runNextTimer(0)
    equal(callCount, 1); equal(Shed.Batch.state, "idle")
    equal(Shed.selected[2], true)
    assert(Shed.messages[1]:find("Combat started", 1, true))
end)

test("native popup conflict stops between quests", function()
    reset()
    Shed.Batch:Prepare({ 1, 2 }); Shed.Batch:Start()
    removeQuest(1)
    popup = true
    runNextTimer(0)
    equal(callCount, 1); equal(Shed.Batch.state, "idle")
end)

test("batch status text, select all and stale result clearing", function()
    reset()
    Shed:SelectAll()
    equal(Shed.selected[1], true); equal(Shed.selected[2], true)
    equal(Shed.selected[3], true); equal(Shed.selected[4], nil)
    Shed.Batch:Prepare({ 1, 2 })
    equal(Shed.Batch:StatusText(), "Confirming abandonment in dialog...")
    Shed.Batch:Start()
    equal(Shed.Batch:StatusText(), "Abandoning quest 1 of 2...")
    removeQuest(1); runNextTimer(0)
    equal(Shed.Batch:StatusText(), "Abandoning quest 2 of 2...")
    removeQuest(2); runNextTimer(0)
    equal(Shed.Batch:StatusText(), nil)
    assert(Shed.lastResult ~= nil)
    Shed:FilterChanged()
    equal(Shed.lastResult, nil)
end)

print("Passed " .. count .. " Shed tests.")
reset()
assert(loadfile("tests/ui.lua"))()(Shed)
assert(loadfile("tests/core.lua"))()()
