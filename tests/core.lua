return function()
    local eventFrame = { events = {} }
    function eventFrame:RegisterEvent(event) self.events[event] = true end
    function eventFrame:SetScript(_, handler) self.handler = handler end
    function CreateFrame() return eventFrame end
    SlashCmdList = {}
    local messages = {}
    DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
    local timers = {}
    C_Timer = { After = function(_, callback) timers[#timers + 1] = callback end }
    local addon = {}
    assert(loadfile("Shed/Core.lua"))("Shed", addon)
    addon.AddQuestLogButton = function() end
    addon.GetQuests = function() return {} end
    addon.ReconcileSelection = function() end
    addon.ToggleUI = function() addon.toggled = true end
    addon.Batch = { OnLogUpdate = function() end }

    ShedDB = nil
    eventFrame.handler(eventFrame, "ADDON_LOADED", "Shed")
    assert(ShedDB.confirm == true and SLASH_SHED1 == "/shed")
    SlashCmdList.SHED()
    assert(addon.toggled)
    ShedDB.confirm = false
    eventFrame.handler(eventFrame, "ADDON_LOADED", "Shed")
    assert(ShedDB.confirm == false)
    eventFrame.handler(eventFrame, "QUEST_LOG_UPDATE")
    eventFrame.handler(eventFrame, "QUEST_LOG_UPDATE")
    assert(#timers == 1)
    timers[1]()
    assert(not addon.refreshQueued)
    addon:Print("message")
    assert(messages[1]:find("message", 1, true))
    print("Passed Shed initialization and event smoke test.")
end
