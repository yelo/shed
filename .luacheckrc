std = "lua51"
max_line_length = 120

read_globals = {
    "C_PlayerInfo", "C_QuestLog", "C_Timer", "CVarCallbackRegistry", "Constants",
    "CollapseQuestHeader", "CreateFrame", "DEFAULT_CHAT_FRAME", "Enum", "ExpandQuestHeader",
    "GameTooltip", "GetDifficultyColor",
    "InCombatLockdown", "StaticPopup_Hide", "StaticPopup_Show",
    "StaticPopup_Visible", "UIParent", "UIDropDownMenu_AddButton",
    "UIDropDownMenu_CreateInfo", "UIDropDownMenu_DisableDropDown",
    "UIDropDownMenu_EnableDropDown", "UIDropDownMenu_Initialize",
    "UIDropDownMenu_SetText", "UIDropDownMenu_SetWidth", "wipe",
    "COMPLETE", "FAILED", "NO", "OTHER", "RETRIEVING_DATA", "YES",
}
globals = {
    "QuestMapFrame", "ShedDB", "SLASH_SHED1", "SlashCmdList", "StaticPopupDialogs", "UISpecialFrames",
}

files["tests/*.lua"] = {
    globals = {
        "C_PlayerInfo", "C_QuestLog", "C_Timer", "CVarCallbackRegistry", "Constants",
        "CollapseQuestHeader", "CreateFrame", "Enum", "ExpandQuestHeader", "GameTooltip",
        "GetDifficultyColor", "InCombatLockdown",
        "QuestMapFrame", "StaticPopup_Hide", "StaticPopup_Show", "StaticPopup_Visible",
        "UIParent", "UIDropDownMenu_AddButton", "UIDropDownMenu_CreateInfo",
        "UIDropDownMenu_DisableDropDown", "UIDropDownMenu_EnableDropDown",
        "UIDropDownMenu_Initialize", "UIDropDownMenu_SetText", "UIDropDownMenu_SetWidth",
        "wipe", "COMPLETE", "FAILED", "NO", "OTHER", "RETRIEVING_DATA", "YES",
        "DEFAULT_CHAT_FRAME", "ShedDB", "SLASH_SHED1", "SlashCmdList", "StaticPopupDialogs",
        "UISpecialFrames",
    },
}
