return function(Shed)
    local function noop() end
    local methods = {}
    local object
    local mt = { __index = function(_, key) return methods[key] or noop end }
    object = function(name)
        return setmetatable({ name = name, scripts = {}, shown = true, enabled = true }, mt)
    end
    function methods:SetScript(event, handler) self.scripts[event] = handler end
    function methods:SetText(text)
        self.text = text
        if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end
    function methods:GetText() return self.text or "" end
    function methods:SetChecked(value) self.checked = value end
    function methods:GetChecked() return self.checked end
    function methods:SetEnabled(value) self.enabled = value end
    function methods:Show() self.shown = true end
    function methods:SetShown(value) self.shown = value end
    function methods:Hide()
        local wasShown = self.shown
        self.shown = false
        if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function methods:IsShown() return self.shown end
    function methods.CreateFontString(_) return object() end
    function methods.CreateTexture(_) return object() end
    function CreateFrame(_, name)
        local frame = object(name)
        frame.TitleText = object()
        return frame
    end
    function UIDropDownMenu_SetWidth() end
    function UIDropDownMenu_SetText(frame, text) frame.text = text end
    function UIDropDownMenu_Initialize(frame, initialize) frame.initialize = initialize end
    function UIDropDownMenu_CreateInfo() return {} end
    local dropdownItems = {}
    function UIDropDownMenu_AddButton(info) dropdownItems[#dropdownItems + 1] = info end
    function UIDropDownMenu_EnableDropDown(frame) frame.enabled = true end
    function UIDropDownMenu_DisableDropDown(frame) frame.enabled = false end
    function wipe(tableValue) for key in pairs(tableValue) do tableValue[key] = nil end end
    function GetDifficultyColor() return { r = 1, g = 1, b = 0 } end
    function StaticPopup_Show() end
    UIParent, UISpecialFrames = object("UIParent"), {}
    Minimap = object("Minimap")
    function Minimap:GetFrameLevel() return 1 end
    function Minimap:GetWidth() return 140 end
    function Minimap:GetCenter() return 400, 300 end
    function UIParent:GetEffectiveScale() return 1 end
    CVarCallbackRegistry = { GetCVarValueBool = function() return true end }
    GameTooltip = object()
    StaticPopupDialogs = {}
    YES, NO, COMPLETE, FAILED = "Yes", "No", "Complete", "Failed"
    ShedDB = { confirm = true }
    Shed.filters = { difficulty = {}, zones = {}, types = {}, status = {},
        minLevel = "", maxLevel = "", title = "" }
    Shed.selected = {}
    Shed.manualSelected, Shed.excluded, Shed.filterSelected = {}, {}, {}
    Shed.Batch.state = "idle"
    Shed.quests = {
        { id = 1, title = "Old quest", zone = "Westfall", zoneKey = "12",
            level = 10, difficulty = "grey", difficultyValue = 0, types = { normal = true },
            status = "incomplete", eligible = true },
        { id = 2, title = "Dungeon quest", zone = "Westfall", zoneKey = "12",
            level = 15, difficulty = "yellow", difficultyValue = 2, types = { dungeon = true },
            status = "complete", eligible = true },
    }
    function Shed:Refresh() self:ReconcileSelection() end
    assert(loadfile("Shed/UI.lua"))("Shed", Shed)
    ShedDB.minimapAngle = nil
    Shed:AddMinimapButton()
    assert(Shed.minimapButton)
    Shed:ToggleUI()
    local frame = Shed.frame
    assert(frame:IsShown() and #frame.rows == 2)
    frame.dropdowns[3].initialize(nil, 1)
    assert(dropdownItems[1].isNotRadio and dropdownItems[2].isNotRadio)
    assert(frame.dropdowns[3].text == "Quest type" and not frame.reset.enabled)
    dropdownItems[1].func()
    assert(frame.dropdowns[3].text == "Type: Normal" and frame.reset.enabled)
    dropdownItems[2].func()
    assert(Shed.filters.types.normal and Shed.filters.types.dungeon)
    assert(frame.dropdowns[3].text == "Type (2)")
    dropdownItems[1].func()
    dropdownItems[2].func()
    assert(frame.dropdowns[3].text == "Quest type")
    frame.rows[2].scripts.OnClick(frame.rows[2])
    assert(Shed.selected[2])
    frame.rows[2].scripts.OnClick(frame.rows[2])
    assert(not Shed.selected[2])
    frame.rows[2].check:SetChecked(true)
    frame.rows[2].check.scripts.OnClick(frame.rows[2].check)
    assert(Shed.selected[2])
    frame.titleFilter:SetText("old")
    assert(Shed.selected[1] and Shed.selected[2])
    assert(frame.selectMatches.enabled)
    frame.titleFilter:SetText("dungeon")
    assert(not Shed.selected[1] and Shed.selected[2])
    frame.titleFilter:SetText("old")
    assert(Shed.selected[1] and Shed.selected[2])
    frame.minLevel:SetText("bad")
    assert(not frame.abandon.enabled)
    frame.minLevel:SetText("")
    assert(frame.abandon.enabled)
    frame.rows[1].check:SetChecked(false)
    frame.rows[1].check.scripts.OnClick(frame.rows[1].check)
    Shed:UpdateUI()
    assert(not Shed.selected[1] and Shed.selected[2])
    frame.reset.scripts.OnClick()
    assert(Shed.selected[2] and not frame.selectMatches.enabled)
    frame.confirm:SetChecked(false)
    frame.confirm.scripts.OnClick(frame.confirm)
    assert(ShedDB.confirm == false)
    Shed:ToggleUI()
    Shed:ToggleUI()
    assert(Shed.selected[2] and frame:IsShown())
    frame.clear.scripts.OnClick()
    assert(not next(Shed.selected) and frame.selectAll.enabled)
    frame.selectAll.scripts.OnClick()
    assert(Shed.selected[1] and Shed.selected[2] and not frame.selectAll.enabled)
    frame.clear.scripts.OnClick()
    assert(not next(Shed.selected))
    frame.rows[1].check:SetChecked(true)
    frame.rows[1].check.scripts.OnClick(frame.rows[1].check)
    ShedDB.confirm = true
    frame.abandon.scripts.OnClick()
    assert(not Shed.Batch:IsBusy() and Shed.selected[1])
    assert(Shed.messages[#Shed.messages]:find("Could not display", 1, true))
    print("Passed Shed UI state smoke test.")
end
