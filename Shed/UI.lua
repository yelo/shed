local _, Shed = ...

local difficultyOptions = {
    { "grey", "Grey" }, { "green", "Green" }, { "yellow", "Yellow" },
    { "orange", "Orange" }, { "red", "Red" },
}
local typeOptions = {
    { "normal", "Normal" }, { "dungeon", "Dungeon" }, { "elite", "Elite" },
    { "raid", "Raid" }, { "pvp", "PvP" },
}
local statusOptions = {
    { "incomplete", "Incomplete" }, { "complete", "Complete" }, { "failed", "Failed" },
}

local function makeButton(parent, text, width, x, y, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function label(parent, text, x, y)
    local font = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    font:SetPoint("TOPLEFT", x, y)
    font:SetText(text)
    return font
end

local function editBox(parent, x, y, width, key)
    local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    box:SetSize(width, 22)
    box:SetPoint("TOPLEFT", x, y)
    box:SetAutoFocus(false)
    box:SetMaxLetters(key == "title" and 100 or 3)
    box:SetText(Shed.filters[key])
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    box:SetScript("OnTextChanged", function(self)
        Shed.filters[key] = self:GetText()
        if not Shed.resettingFilters then Shed:FilterChanged() end
        Shed:UpdateUI()
    end)
    return box
end

local function zoneOptions()
    local choices, seen = {}, {}
    for _, quest in ipairs(Shed.quests) do
        if not seen[quest.zoneKey] then
            choices[#choices + 1] = { quest.zoneKey, quest.zone }
            seen[quest.zoneKey] = true
        end
    end
    table.sort(choices, function(a, b) return a[2] < b[2] end)
    if #choices == 0 then
        choices[1] = { nil, "No zones", true }
    end
    return choices
end

local function createDropdown(parent, key, title, shortTitle, x, y, options)
    local dropdown = CreateFrame("Frame", "Shed" .. key .. "Dropdown", parent, "UIDropDownMenuTemplate")
    dropdown.filterKey = key
    dropdown.defaultTitle = title
    dropdown.shortTitle = shortTitle
    dropdown.options = options
    dropdown:SetPoint("TOPLEFT", x, y)
    UIDropDownMenu_SetWidth(dropdown, 130)
    UIDropDownMenu_SetText(dropdown, title)
    UIDropDownMenu_Initialize(dropdown, function(_, level)
        local choices = type(options) == "function" and options() or options
        for _, option in ipairs(choices) do
            local value, text, disabled = option[1], option[2], option[3]
            local info = UIDropDownMenu_CreateInfo()
            info.text = text
            if disabled then
                info.disabled = true
                info.notCheckable = true
            else
                info.checked = Shed.filters[key][value] == true
                info.isNotRadio = true
                info.keepShownOnClick = true
                info.func = function()
                    if Shed.Batch:IsBusy() then return end
                    Shed.filters[key][value] = not Shed.filters[key][value] or nil
                    Shed:FilterChanged()
                    Shed:UpdateUI()
                end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    return dropdown
end

local function updateDropdownText(dropdown)
    local selected = Shed.filters[dropdown.filterKey]
    local count, firstValue = 0, nil
    for value in pairs(selected) do
        count = count + 1
        if count == 1 then
            firstValue = value
        end
    end
    if count == 0 then
        UIDropDownMenu_SetText(dropdown, dropdown.defaultTitle)
    elseif count == 1 then
        local labelText = tostring(firstValue)
        local choices = type(dropdown.options) == "function" and dropdown.options() or dropdown.options
        for _, option in ipairs(choices) do
            if option[1] == firstValue then
                labelText = option[2]
                break
            end
        end
        UIDropDownMenu_SetText(dropdown, dropdown.shortTitle .. ": " .. labelText)
    else
        UIDropDownMenu_SetText(dropdown, string.format("%s (%d)", dropdown.shortTitle, count))
    end
end

local function questTooltipDetails(quest)
    local level = type(quest.level) == "number" and quest.level > 0 and quest.level or "?"
    local elite = quest.types.elite and "+" or ""
    local details = string.format("Level %s%s - %s", level, elite, quest.zone)
    if quest.tagName then
        details = details .. " (" .. quest.tagName .. ")"
    end
    if quest.status == "complete" then
        details = details .. " - " .. (COMPLETE or "Complete")
    elseif quest.status == "failed" then
        details = details .. " - " .. (FAILED or "Failed")
    end
    return details
end

local function makeRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(24)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    local highlight = row:GetHighlightTexture()
    if highlight then
        highlight:SetAlpha(0.35)
    end
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(24, 24)
    row.check:SetPoint("LEFT", 0, 0)
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", row.check, "RIGHT", 3, 0)
    row.text:SetPoint("RIGHT", -5, 0)
    row.text:SetJustifyH("LEFT")
    row.check:SetScript("OnClick", function(self)
        local quest = row.quest
        if not quest or not quest.eligible or Shed.Batch:IsBusy() then
            self:SetChecked(quest and Shed.selected[quest.id] or false)
            return
        end
        Shed:SetQuestSelected(quest, self:GetChecked())
        Shed:UpdateUI()
    end)
    row:SetScript("OnClick", function(self)
        local quest = self.quest
        if not quest or not quest.eligible or Shed.Batch:IsBusy() then return end
        Shed:SetQuestSelected(quest, not Shed.selected[quest.id])
        Shed:UpdateUI()
    end)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local quest = self.quest
        if not quest then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(quest.title)
        GameTooltip:AddLine(questTooltipDetails(quest), 0.85, 0.85, 0.85)
        if quest.reason then
            GameTooltip:AddLine(quest.reason, 1, 0.3, 0.3, true)
        elseif Shed.manualSelected[quest.id] then
            GameTooltip:AddLine("Selected manually (click to deselect)", 0.6, 0.9, 0.6)
        elseif Shed.filterSelected[quest.id] then
            GameTooltip:AddLine("Matched by filter (click to exclude)", 0.6, 0.9, 0.6)
        elseif Shed.excluded[quest.id] and Shed:Matches(quest) then
            GameTooltip:AddLine("Excluded from filter matches (click to select)", 0.9, 0.8, 0.5)
        else
            GameTooltip:AddLine("Click to select", 0.7, 0.7, 0.7)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function setRow(row, quest, matches)
    row.quest = quest
    row.check:SetChecked(Shed.selected[quest.id] == true)
    row.check:SetEnabled(quest.eligible and not Shed.Batch:IsBusy())
    local suffix = quest.tagName and (" (" .. quest.tagName .. ")") or ""
    if quest.status == "complete" then
        suffix = suffix .. " - " .. (COMPLETE or "Complete")
    elseif quest.status == "failed" then
        suffix = suffix .. " - " .. (FAILED or "Failed")
    end
    if matches then suffix = suffix .. " *" end
    local level = type(quest.level) == "number" and quest.level > 0 and quest.level or "?"
    local elite = quest.types.elite and "+" or ""
    row.text:SetText("[" .. level .. elite .. "] " .. quest.title .. suffix)
    local color
    if quest.difficultyValue ~= nil and CVarCallbackRegistry:GetCVarValueBool("showQuestDifficultyColor") then
        color = GetDifficultyColor(quest.difficultyValue)
    end
    if color then
        row.text:SetTextColor(color.r, color.g, color.b)
    else
        row.text:SetTextColor(1, 1, 1)
    end
    if not quest.eligible then row.text:SetTextColor(0.55, 0.55, 0.55) end
end

StaticPopupDialogs.SHED_CONFIRM_ABANDON = {
    text = "Abandon %s?\n\n%s\n\nQuest progress and associated quest items may be lost.",
    button1 = YES,
    button2 = NO,
    OnAccept = function() Shed.Batch:Start() end,
    OnCancel = function() Shed.Batch:Cancel() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function wireTabOrder(boxes)
    for index, box in ipairs(boxes) do
        local nextBox = boxes[(index % #boxes) + 1]
        box:SetScript("OnTabPressed", function() nextBox:SetFocus() end)
    end
end

local function hasAnyFilterInput()
    local f = Shed.filters
    return f.minLevel ~= "" or f.maxLevel ~= "" or f.title ~= ""
        or next(f.difficulty) ~= nil or next(f.zones) ~= nil
        or next(f.types) ~= nil or next(f.status) ~= nil
end

local function confirmationQuestNames(ids)
    local names, shown = {}, math.min(#ids, 6)
    for index = 1, shown do
        for _, quest in ipairs(Shed.quests) do
            if quest.id == ids[index] then
                names[#names + 1] = "- " .. quest.title
                break
            end
        end
    end
    if #ids > shown then
        names[#names + 1] = string.format("...and %d more", #ids - shown)
    end
    return table.concat(names, "\n")
end

function Shed:CreateUI()
    if self.frame then return end
    local frame = CreateFrame("Frame", "ShedFrame", UIParent, "BasicFrameTemplateWithInset")
    self.frame = frame
    frame:SetSize(710, 650)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetScript("OnHide", function()
        Shed.Batch:Stop("Shed was closed.")
    end)
    frame.TitleText:SetText("Shed")
    table.insert(UISpecialFrames, "ShedFrame")

    label(frame, "Quest title", 25, -40)
    frame.titleFilter = editBox(frame, 27, -59, 250, "title")
    label(frame, "Min level", 310, -40)
    frame.minLevel = editBox(frame, 312, -59, 65, "minLevel")
    label(frame, "Max level", 400, -40)
    frame.maxLevel = editBox(frame, 402, -59, 65, "maxLevel")
    wireTabOrder({ frame.titleFilter, frame.minLevel, frame.maxLevel })

    frame.reset = makeButton(frame, "Reset filters", 105, 570, -58, function()
        if Shed.Batch:IsBusy() then return end
        Shed.resettingFilters = true
        for _, key in ipairs({ "difficulty", "zones", "types", "status" }) do
            Shed.filters[key] = {}
        end
        frame.titleFilter:SetText("")
        frame.minLevel:SetText("")
        frame.maxLevel:SetText("")
        Shed.resettingFilters = false
        Shed:FilterChanged()
        Shed:UpdateUI()
    end)

    frame.dropdowns = {
        createDropdown(frame, "difficulty", "Difficulty", "Difficulty", 7, -92, difficultyOptions),
        createDropdown(frame, "zones", "Zone / Category", "Zone", 178, -92, zoneOptions),
        createDropdown(frame, "types", "Quest type", "Type", 349, -92, typeOptions),
        createDropdown(frame, "status", "Status", "Status", 520, -92, statusOptions),
    }

    frame.filterHint = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.filterHint:SetPoint("TOPLEFT", 25, -132)
    frame.filterHint:SetWidth(650)
    frame.filterHint:SetJustifyH("LEFT")

    local scroll = CreateFrame("ScrollFrame", "ShedQuestScroll", frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 25, -155)
    scroll:SetPoint("BOTTOMRIGHT", -44, 100)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(630, 1)
    scroll:SetScrollChild(content)
    frame.content = content
    frame.rows = {}
    frame.headers = {}
    frame.empty = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.empty:SetPoint("TOPLEFT", 10, -10)
    frame.empty:SetText("No quests in the quest log.")

    frame.summary = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.summary:SetPoint("BOTTOMLEFT", 25, 77)
    frame.summary:SetWidth(650)
    frame.summary:SetJustifyH("LEFT")

    frame.selectAll = makeButton(frame, "Select all", 90, 22, -580, function()
        if Shed.Batch:IsBusy() then return end
        Shed:SelectAll()
        Shed:UpdateUI()
    end)
    frame.selectMatches = makeButton(frame, "Reselect matches", 126, 118, -580, function()
        if Shed.Batch:IsBusy() then return end
        Shed:SelectMatches()
        Shed:UpdateUI()
    end)
    frame.clear = makeButton(frame, "Clear selection", 112, 250, -580, function()
        if Shed.Batch:IsBusy() then return end
        Shed:ClearSelection()
        Shed:UpdateUI()
    end)
    frame.abandon = makeButton(frame, "Abandon selected", 185, 500, -580, function()
        if Shed.Batch:IsBusy() then return end
        local ids = Shed:SelectedIDs()
        if Shed.Batch:Prepare(ids) then
            if ShedDB.confirm then
                local labelCount = #ids == 1 and "1 selected quest" or (#ids .. " selected quests")
                if not StaticPopup_Show("SHED_CONFIRM_ABANDON", labelCount,
                    confirmationQuestNames(ids)) then
                    Shed.Batch:Cancel()
                    Shed:Print("Could not display the confirmation. No quests were abandoned.")
                end
            else
                Shed.Batch:Start()
            end
        end
    end)
    frame.confirm = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    frame.confirm:SetSize(24, 24)
    frame.confirm:SetPoint("BOTTOMLEFT", 23, 16)
    frame.confirm.text = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.confirm.text:SetPoint("LEFT", frame.confirm, "RIGHT", 3, 0)
    frame.confirm.text:SetText("Confirm before abandoning")
    frame.confirm:SetScript("OnClick", function(checkbox)
        if not Shed.Batch:IsBusy() then
            ShedDB.confirm = checkbox:GetChecked() and true or false
        end
        Shed:UpdateUI()
    end)
    frame:Hide()
end

function Shed:UpdateUI()
    local frame = self.frame
    if not frame or not frame:IsShown() then return end
    local busy = self.Batch:IsBusy()
    local inCombat = InCombatLockdown()
    local valid, active, errorText = self:FilterState()
    local selected, matches, eligibleCount, ineligibleCount = 0, 0, 0, 0
    local y, rowCount, headerCount, previousZone = 0, 0, 0, nil
    for _, quest in ipairs(self.quests) do
        if quest.zoneKey ~= previousZone then
            headerCount = headerCount + 1
            local header = frame.headers[headerCount]
            if not header then
                header = frame.content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
                frame.headers[headerCount] = header
            end
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", 5, -y)
            header:SetText(quest.zone)
            header:Show()
            y = y + 22
            previousZone = quest.zoneKey
        end
        rowCount = rowCount + 1
        local row = frame.rows[rowCount]
        if not row then
            row = makeRow(frame.content)
            frame.rows[rowCount] = row
        end
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, -y)
        row:SetPoint("TOPRIGHT", frame.content, "TOPRIGHT", -4, -y)
        local isMatch = self:Matches(quest)
        if quest.eligible then
            eligibleCount = eligibleCount + 1
            if isMatch then matches = matches + 1 end
        else
            ineligibleCount = ineligibleCount + 1
        end
        if self.selected[quest.id] then selected = selected + 1 end
        setRow(row, quest, isMatch)
        row:Show()
        y = y + 24
    end
    for i = rowCount + 1, #frame.rows do
        frame.rows[i].quest = nil
        frame.rows[i]:Hide()
    end
    for i = headerCount + 1, #frame.headers do frame.headers[i]:Hide() end
    frame.empty:SetShown(rowCount == 0)
    frame.content:SetHeight(math.max(y, 1))
    if ineligibleCount > 0 then
        frame.summary:SetText(string.format(
            "%d of %d abandonable selected (%d matching, %d locked). * marks a match.",
            selected, eligibleCount, matches, ineligibleCount))
    else
        frame.summary:SetText(string.format(
            "%d of %d selected (%d matching). * marks a match.", selected, eligibleCount, matches))
    end
    local batchStatus = self.Batch:StatusText()
    if batchStatus then
        frame.filterHint:SetText(batchStatus)
        frame.filterHint:SetTextColor(1, 0.82, 0)
    elseif errorText then
        frame.filterHint:SetText(errorText)
        frame.filterHint:SetTextColor(1, 0.35, 0.35)
    elseif inCombat then
        frame.filterHint:SetText("Cannot abandon quests during combat.")
        frame.filterHint:SetTextColor(1, 0.5, 0.25)
    elseif self.lastResult then
        frame.filterHint:SetText(self.lastResult)
        frame.filterHint:SetTextColor(0.6, 0.9, 0.6)
    elseif not active then
        frame.filterHint:SetText("Set a filter to automatically select matches, or check quests manually.")
        frame.filterHint:SetTextColor(1, 1, 1)
    else
        frame.filterHint:SetText("Matches are selected automatically. Uncheck any quest to exclude it.")
        frame.filterHint:SetTextColor(1, 1, 1)
    end
    frame.selectAll:SetEnabled(eligibleCount > selected and not busy)
    frame.selectMatches:SetEnabled(valid and active and matches > 0 and not busy)
    frame.clear:SetEnabled(selected > 0 and not busy)
    frame.abandon:SetEnabled(valid and selected > 0 and not busy and not inCombat)
    frame.abandon:SetText("Abandon selected (" .. selected .. ")")
    frame.confirm:SetChecked(ShedDB.confirm)
    frame.confirm:SetEnabled(not busy)
    frame.reset:SetEnabled(hasAnyFilterInput() and not busy)
    frame.titleFilter:SetEnabled(not busy)
    frame.minLevel:SetEnabled(not busy)
    frame.maxLevel:SetEnabled(not busy)
    for _, dropdown in ipairs(frame.dropdowns) do
        updateDropdownText(dropdown)
        if busy then UIDropDownMenu_DisableDropDown(dropdown)
        else UIDropDownMenu_EnableDropDown(dropdown) end
    end
end

function Shed:ToggleUI()
    self:CreateUI()
    if self.frame:IsShown() then
        self.frame:Hide()
    else
        self.lastResult = nil
        self:Refresh()
        self.frame:Show()
        self:UpdateUI()
    end
end

function Shed:AddMinimapButton()
    if self.minimapButton or not Minimap then return end
    local button = CreateFrame("Button", "ShedMinimapButton", Minimap)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetMovable(true)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetTexture("Interface\\AddOns\\Shed\\ShedMinimap")
    button.icon:SetSize(24, 24)
    button.icon:SetPoint("CENTER")
    button.border = button:CreateTexture(nil, "OVERLAY")
    button.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button.border:SetSize(54, 54)
    button.border:SetPoint("TOPLEFT")
    local angle = tonumber(ShedDB.minimapAngle) or 225
    local function place()
        local radius = (Minimap:GetWidth() / 2) + 4
        local radians = math.rad(angle)
        button:ClearAllPoints()
        button:SetPoint("CENTER", Minimap, "CENTER",
            math.cos(radians) * radius, math.sin(radians) * radius)
    end
    button:SetScript("OnDragStart", function(self)
        self.dragging = true
        self.dragMoved = false
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()
            local centerX, centerY = Minimap:GetCenter()
            local nextAngle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX))
            if math.abs(nextAngle - angle) > 4 then self.dragMoved = true end
            angle = nextAngle
            ShedDB.minimapAngle = angle
            place()
        end)
    end)
    button:SetScript("OnDragStop", function(self)
        self.dragging = nil
        self:SetScript("OnUpdate", nil)
    end)
    button:SetScript("OnClick", function(self)
        if self.dragMoved then
            self.dragMoved = nil
            return
        end
        Shed:ToggleUI()
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("|cff65d9ffShed|r |cffd8c6a0Quest Manager|r")
        GameTooltip:AddLine("Select and abandon quests by hand or with filters.", 0.9, 0.9, 0.9, true)
        GameTooltip:AddLine(" ")
        local selected = 0
        for _ in pairs(Shed.selected) do selected = selected + 1 end
        GameTooltip:AddLine(string.format("Selected: |cff80ff80%d|r quest%s", selected,
            selected == 1 and "" or "s"), 1, 1, 1)
        GameTooltip:AddLine("Click to open Shed", 0.75, 0.85, 1)
        GameTooltip:AddLine("Drag to move this icon", 0.75, 0.75, 0.75)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
    self.minimapButton = button
end
