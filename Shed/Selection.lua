local _, Shed = ...

local function hasValues(values)
    return next(values) ~= nil
end

local function anyMatch(selected, values)
    if not hasValues(selected) then
        return true
    end
    for value in pairs(selected) do
        if values[value] then
            return true
        end
    end
    return false
end

function Shed:FilterState()
    local f = self.filters
    local min = f.minLevel ~= "" and tonumber(f.minLevel) or nil
    local max = f.maxLevel ~= "" and tonumber(f.maxLevel) or nil
    if (f.minLevel ~= "" and (not min or min < 1 or min % 1 ~= 0))
        or (f.maxLevel ~= "" and (not max or max < 1 or max % 1 ~= 0))
        or (min and max and min > max) then
        return false, false, "Enter a valid level range."
    end
    local title = f.title:match("^%s*(.-)%s*$")
    local active = min ~= nil or max ~= nil or title ~= ""
        or hasValues(f.difficulty) or hasValues(f.zones)
        or hasValues(f.types) or hasValues(f.status)
    return true, active, nil, min, max, title:lower()
end

function Shed:Matches(quest)
    local valid, active, _, min, max, title = self:FilterState()
    if not valid or not active then
        return false
    end
    local f = self.filters
    if (min and (not quest.level or quest.level < min))
        or (max and (not quest.level or quest.level > max))
        or (title ~= "" and not quest.title:lower():find(title, 1, true))
        or (hasValues(f.difficulty) and not f.difficulty[quest.difficulty])
        or (hasValues(f.zones) and not f.zones[quest.zoneKey])
        or (hasValues(f.status) and not f.status[quest.status])
        or not anyMatch(f.types, quest.types) then
        return false
    end
    return true
end

function Shed:UpdateFilterSelection()
    if self.Batch and self.Batch:IsBusy() then return end
    local valid = self:FilterState()
    if not valid then return end
    for id in pairs(self.filterSelected) do self.filterSelected[id] = nil end
    for _, quest in ipairs(self.quests) do
        if quest.eligible and self:Matches(quest) and not self.excluded[quest.id] then
            self.filterSelected[quest.id] = true
        end
        self.selected[quest.id] = (self.manualSelected[quest.id] or self.filterSelected[quest.id]) and true or nil
    end
end

function Shed:FilterChanged()
    self.lastResult = nil
    for id in pairs(self.excluded) do self.excluded[id] = nil end
    self:UpdateFilterSelection()
end

function Shed:SetQuestSelected(quest, checked)
    self.lastResult = nil
    if checked then
        self.manualSelected[quest.id] = true
        self.excluded[quest.id] = nil
    else
        self.manualSelected[quest.id] = nil
        self.excluded[quest.id] = true
    end
    self:UpdateFilterSelection()
    self.selected[quest.id] = checked and true or nil
end

function Shed:ClearSelection()
    self.lastResult = nil
    for id in pairs(self.manualSelected) do self.manualSelected[id] = nil end
    for _, quest in ipairs(self.quests) do
        if self:Matches(quest) then self.excluded[quest.id] = true end
    end
    for id in pairs(self.filterSelected) do self.filterSelected[id] = nil end
    for id in pairs(self.selected) do self.selected[id] = nil end
end

function Shed:SelectMatches()
    self.lastResult = nil
    for id in pairs(self.excluded) do self.excluded[id] = nil end
    self:UpdateFilterSelection()
end

function Shed:SelectAll()
    self.lastResult = nil
    for _, quest in ipairs(self.quests) do
        if quest.eligible then
            self.manualSelected[quest.id] = true
            self.excluded[quest.id] = nil
            self.selected[quest.id] = true
        end
    end
end

function Shed:ReconcileSelection()
    local eligible = {}
    for _, quest in ipairs(self.quests) do
        if quest.eligible then
            eligible[quest.id] = true
        end
    end
    for _, selection in ipairs({ self.selected, self.manualSelected, self.filterSelected, self.excluded }) do
        for id in pairs(selection) do
            if not eligible[id] then selection[id] = nil end
        end
    end
    self:UpdateFilterSelection()
end

function Shed:SelectedIDs()
    local ids = {}
    for _, quest in ipairs(self.quests) do
        if self.selected[quest.id] and quest.eligible then
            ids[#ids + 1] = quest.id
        end
    end
    return ids
end
