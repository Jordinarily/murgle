local _, Murgle = ...
local L = Murgle.L
local Settings = {}
Murgle.Settings = Settings

-- Forever eac30af: Blizzard_Settings_Shared/{Blizzard_Settings,
-- Blizzard_Setting,Blizzard_SettingControls,Blizzard_SettingsInbound}.lua.
-- These register native list initializers; Blizzard creates visible controls.
local native, root, loading, markGraphicsDirty
local variables, initializers, parents = {}, {}, {}
local function defaulting()
    return SettingsPanel
        and type(SettingsPanel.CheckIsSettingDefaults) == "function"
        and SettingsPanel:CheckIsSettingDefaults() == true
end
local function condition(initializer, predicate)
    if not predicate then
        return
    end
    local parent = parents[predicate]
    if parent and initializers[parent] then
        initializer:SetParentInitializer(initializers[parent], predicate)
    end
    initializer:AddModifyPredicate(predicate)
end
local required = {
    "RegisterVerticalLayoutCategory",
    "RegisterVerticalLayoutSubcategory",
    "RegisterAddOnCategory",
    "RegisterProxySetting",
    "CreateCheckbox",
    "CreateDropdown",
    "CreateSlider",
    "CreateSliderOptions",
    "CreateControlTextContainer",
    "OpenToCategory",
    "NotifyUpdate",
}
local function available()
    local api = _G.Settings
    if type(api) ~= "table" then
        return false
    end
    for _, key in ipairs(required) do
        if type(api[key]) ~= "function" then
            return false
        end
    end
    return type(CreateSettingsListSectionHeaderInitializer) == "function"
        and type(CreateSettingsButtonInitializer) == "function"
end
local function apply(module, method, arg)
    return function()
        Murgle[module][method or "ApplyAll"](arg)
    end
end
local function proxy(category, group, key, kind, name, default, get, set)
    local variable = "Murgle_" .. group .. "_" .. key
    local setting = native.RegisterProxySetting(category, variable, kind, name, default, get, set)
    variables[#variables + 1] = variable
    return setting
end
local function header(layout, name, help)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(name, help))
end
local function action(layout, name, text, fn, help, predicate)
    local initializer = CreateSettingsButtonInitializer(name, text, function()
        if not predicate or predicate() then
            fn()
            Settings.Refresh()
        end
    end, help, true)
    condition(initializer, predicate)
    layout:AddInitializer(initializer)
    return initializer
end
local function help(group, key)
    if key == "AUTO_WORLD_REFRESH" or key == "WORLD_REFRESH_ACTION" then
        return L.WORLD_REFRESH_SCOPE_NOTE .. "\n" .. L.WORLD_REFRESH_HARDCORE_NOTE
    elseif key == "CHAT_TABS" then
        return L.CHAT_TABS_MOUSEOVER_NOTE .. "\n" .. L.CHAT_TABS_HIDE_NOTE
    elseif key == "ERROR_FILTER_LEVEL" then
        return L.ERROR_SCOPE_NOTE
    elseif group == "sound" then
        return L.SOUND_HELP
    end
    return L[key .. "_HELP"] or L[key]
end
local function toggle(category, group, key, labelKey, callback, predicate)
    local name = L[labelKey]
    local setting = proxy(category, group, key, "boolean", name, Murgle.DEFAULTS[group][key], function()
        return MurgleDB[group][key] == true
    end, function(value)
        if predicate and not predicate() and not defaulting() then
            return
        end
        MurgleDB[group][key] = value
        callback()
        if native and native.NotifyUpdate then
            local childVars = {
                automation_autoWorldRefresh = "Murgle_automation_worldRefreshMode",
                tooltip_cursorAnchor = "Murgle_tooltip_anchor",
                lootVendors_autoRepair = "Murgle_lootVendors_guildRepair",
            }
            local child = childVars[group .. "_" .. key]
            if child then
                native.NotifyUpdate(child)
            end
        end
    end)
    local initializer = native.CreateCheckbox(category, setting, help(group, labelKey))
    condition(initializer, predicate)
    initializers[group .. "_" .. key] = initializer
    return initializer
end
local function choice(category, group, key, labelKey, choices, callback, predicate)
    local default = Murgle.DEFAULTS[group][key]
    local stringValue = type(default) == "string"
    local kind = type(default)
    local setting = proxy(category, group, key, kind, L[labelKey], default, function()
        local value = MurgleDB[group][key]
        return stringValue and tostring(value) or value
    end, function(value)
        if predicate and not predicate() and not defaulting() then
            return
        end
        for _, item in ipairs(choices) do
            if value == (stringValue and tostring(item[1]) or item[1]) then
                MurgleDB[group][key] = item[1]
                callback()
                return
            end
        end
    end)
    local function options()
        local container = native.CreateControlTextContainer()
        for _, item in ipairs(choices) do
            container:Add(stringValue and tostring(item[1]) or item[1], item[2])
        end
        return container:GetData()
    end
    local initializer = native.CreateDropdown(category, setting, options, help(group, labelKey))
    condition(initializer, predicate)
    initializers[group .. "_" .. key] = initializer
    return initializer
end
local function parentEnabled(group, key, expected)
    if expected == nil then
        expected = true
    end
    local predicate = function()
        return MurgleDB[group][key] == expected
    end
    parents[predicate] = group .. "_" .. key
    return predicate
end
local function showCopyPopup(url)
    if not StaticPopupDialogs then
        return
    end
    if not StaticPopupDialogs.MURGLE_COPY_URL then
        StaticPopupDialogs.MURGLE_COPY_URL = {
            text = L.ABOUT_COPY_PROMPT,
            button1 = CLOSE or "Close",
            hasEditBox = true,
            OnShow = function(self, data)
                if self.editBox then
                    self.editBox:SetText(data or "")
                    self.editBox:HighlightText()
                    self.editBox:SetFocus()
                end
            end,
            EditBoxOnEscapePressed = function(self)
                self:GetParent():Hide()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
        }
    end
    if type(StaticPopup_Show) == "function" then
        StaticPopup_Show("MURGLE_COPY_URL", nil, nil, url)
    end
end

local function buildAboutCanvas()
    local panel = CreateFrame("Frame")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.SETTINGS_ROOT_TITLE)

    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText("Version " .. Murgle.GetVersion() .. "  ·  " .. L.ABOUT_SUBTITLE)

    local div1 = panel:CreateTexture(nil, "ARTWORK")
    div1:SetPoint("TOPLEFT", sub, "BOTTOMLEFT", 0, -10)
    div1:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    div1:SetHeight(1)
    div1:SetColorTexture(1, 1, 1, 0.12)

    local intro = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    intro:SetPoint("TOPLEFT", div1, "BOTTOMLEFT", 0, -12)
    intro:SetPoint("RIGHT", panel, "RIGHT", -24, 0)
    intro:SetJustifyH("LEFT")
    intro:SetWordWrap(true)
    intro:SetText(L.ABOUT_INTRO)

    local linksHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    linksHeader:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", 0, -16)
    linksHeader:SetText(L.ABOUT_LINKS)

    local gh = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    gh:SetPoint("TOPLEFT", linksHeader, "BOTTOMLEFT", 8, -8)
    gh:SetText(L.ABOUT_GITHUB)

    local cf = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    cf:SetPoint("TOPLEFT", gh, "BOTTOMLEFT", 0, -6)
    cf:SetText(L.ABOUT_CURSEFORGE)

    local sup = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sup:SetPoint("TOPLEFT", cf, "BOTTOMLEFT", 0, -10)
    sup:SetText(L.ABOUT_SUPPORT .. " — " .. L.ABOUT_SUPPORT_HELP)

    local copyBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    copyBtn:SetSize(72, 20)
    copyBtn:SetPoint("LEFT", sup, "RIGHT", 12, 0)
    copyBtn:SetText(L.ABOUT_COPY_BUTTON)
    copyBtn:SetScript("OnClick", function()
        showCopyPopup("https://github.com/sponsors/Jordinarily")
    end)

    local contactHeader = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    contactHeader:SetPoint("TOPLEFT", sup, "BOTTOMLEFT", -8, -18)
    contactHeader:SetText(L.ABOUT_CONTACT)

    local charText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    charText:SetPoint("TOPLEFT", contactHeader, "BOTTOMLEFT", 8, -8)
    charText:SetText(L.ABOUT_CHARACTER)

    local realmText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    realmText:SetPoint("TOPLEFT", charText, "BOTTOMLEFT", 0, -6)
    realmText:SetText(L.ABOUT_REALM)

    local btagText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    btagText:SetPoint("TOPLEFT", realmText, "BOTTOMLEFT", 0, -6)
    btagText:SetText(L.ABOUT_BATTLETAG)

    local closing = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    closing:SetPoint("TOPLEFT", btagText, "BOTTOMLEFT", -8, -16)
    closing:SetPoint("RIGHT", panel, "RIGHT", -24, 0)
    closing:SetJustifyH("LEFT")
    closing:SetWordWrap(true)
    closing:SetText(L.ABOUT_CLOSING)
    return panel
end

local function buildAbout(_, layout)
    header(layout, L.SETTINGS_ROOT_TITLE .. " " .. Murgle.GetVersion(), L.ABOUT_SUBTITLE)
    header(layout, L.ABOUT_INTRO)
    header(layout, L.ABOUT_LINKS)
    header(layout, L.ABOUT_GITHUB)
    header(layout, L.ABOUT_CURSEFORGE)
    action(layout, L.ABOUT_SUPPORT, L.ABOUT_COPY_BUTTON, function()
        showCopyPopup("https://github.com/sponsors/Jordinarily")
    end, L.ABOUT_SUPPORT_HELP)
    header(layout, L.ABOUT_CONTACT)
    header(layout, L.ABOUT_CHARACTER)
    header(layout, L.ABOUT_REALM)
    header(layout, L.ABOUT_BATTLETAG)
    header(layout, L.ABOUT_CLOSING)
end

local function buildGeneral(category, layout)
    header(layout, L.SECTION_GENERAL, L.SECTION_GENERAL_HELP)
    for _, item in ipairs({
        { "hideMicroMenu", "HIDE_MICRO_MENU", "ApplyMicroMenu" },
        { "hideBagBar", "HIDE_BAG_BAR", "ApplyBagBar" },
        { "hideXPBar", "HIDE_XP_BAR", "ApplyXPBar" },
        { "hideZoneText", "HIDE_ZONE_TEXT", "ApplyZoneText" },
        { "hideBossBanner", "HIDE_BOSS_BANNER", "ApplyBossBanner" },
        { "hideTalkingHead", "HIDE_TALKING_HEAD", "ApplyTalkingHead" },
    }) do
        toggle(category, "interface", item[1], item[2], apply("Interface", item[3]))
    end
    toggle(category, "interface", "buffTriangleMouseover", "BUFF_TRIANGLE_HOVER", apply("Buffs"))
    header(layout, L.CATEGORY_AUTOMATION, L.WORLD_REFRESH_SCOPE_NOTE)
    toggle(category, "automation", "autoWorldRefresh", "AUTO_WORLD_REFRESH", apply("Automation"))
    choice(category, "automation", "worldRefreshMode", "WORLD_REFRESH_ACTION", {
        { "hideOnly", L.WORLD_REFRESH_HIDE_ONLY },
        { "acceptAndHide", L.WORLD_REFRESH_ACCEPT_HIDE },
    }, apply("Automation"), parentEnabled("automation", "autoWorldRefresh"))
    toggle(category, "automation", "autoReleaseBG", "AUTO_RELEASE_BG", apply("Automation"))
end

local function buildCVars(category, layout)
    header(layout, L.CVARS_CAMERA_NAMEPLATES)
    toggle(category, "interface", "maxCameraZoom", "MAX_CAMERA_ZOOM", apply("Interface", "ApplyCVars", "maxCameraZoom"))
    local function zoomAvailable()
        return Murgle.Interface.GetCameraZoomSpeed() ~= nil
    end
    local zoom = proxy(category, "interface", "cameraZoomSpeed", "number", L.CAMERA_ZOOM_SPEED, 20, function()
        return Murgle.Interface.GetCameraZoomSpeed() or 20
    end, Murgle.Interface.SetCameraZoomSpeed)
    local zoomOptions = native.CreateSliderOptions(1, 50, 1)
    zoomOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return tostring(math.floor(value + 0.5))
    end)
    native.CreateSlider(category, zoom, zoomOptions, L.CAMERA_ZOOM_SPEED_HELP):AddModifyPredicate(zoomAvailable)
    toggle(
        category,
        "interface",
        "maxNameplateDistance",
        "MAX_NAMEPLATE_DISTANCE",
        apply("Interface", "ApplyCVars", "maxNameplateDistance")
    )

    header(layout, L.CVARS_WORLD_RENDERING)
    toggle(
        category,
        "interface",
        "instantQuestText",
        "INSTANT_QUEST_TEXT",
        apply("Interface", "ApplyCVars", "instantQuestText")
    )
    toggle(
        category,
        "interface",
        "disableTutorials",
        "DISABLE_TUTORIALS",
        apply("Interface", "ApplyCVars", "disableTutorials")
    )
    for _, item in ipairs({
        { "fastWorldPreload", "FAST_WORLD_PRELOAD" },
        { "lowFrameLatency", "LOW_FRAME_LATENCY" },
        { "sharpen", "GFX_SHARPEN" },
    }) do
        local key, labelKey = item[1], item[2]
        toggle(category, "graphics", key, labelKey, function()
            Murgle.Interface.ApplyGraphics(key)
            markGraphicsDirty()
        end)
    end

    header(layout, L.CVARS_COMBAT_TEXT)
    for _, item in ipairs({
        { "hideCombatDamage", "HIDE_COMBAT_DAMAGE" },
        { "hideCombatHealing", "HIDE_COMBAT_HEALING" },
    }) do
        local key, labelKey = item[1], item[2]
        toggle(category, "graphics", key, labelKey, function()
            Murgle.Interface.ApplyGraphics(key)
            markGraphicsDirty()
        end)
    end

    header(layout, L.CVARS_RAID_PERFORMANCE)
    for _, item in ipairs({
        { "raidClarity", "RAID_CLARITY" },
        { "raidDispellableDebuffs", "RAID_DISPELLABLE_DEBUFFS" },
    }) do
        local key, labelKey = item[1], item[2]
        toggle(category, "graphics", key, labelKey, function()
            Murgle.Interface.ApplyGraphics(key)
            markGraphicsDirty()
        end)
    end
end
local function buildCombat(category, layout)
    header(layout, L.SPELL_QUEUE, L.SPELL_QUEUE_HELP)
    local function queueAvailable()
        return Murgle.Interface.GetSpellQueueWindow() ~= nil
    end
    local queue = proxy(category, "interface", "spellQueueWindow", "number", L.SPELL_QUEUE_SLIDER, 400, function()
        return Murgle.Interface.GetSpellQueueWindow() or 400
    end, Murgle.Interface.SetSpellQueueWindow)
    local queueOptions = native.CreateSliderOptions(0, 400, 10)
    queueOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%d ms", value)
    end)
    native.CreateSlider(category, queue, queueOptions, L.SPELL_QUEUE_HELP):AddModifyPredicate(queueAvailable)
    action(
        layout,
        L.SPELL_QUEUE_AUTO_LABEL,
        L.SPELL_QUEUE_AUTO,
        Murgle.Interface.AutoDetectSpellQueueWindow,
        L.SPELL_QUEUE_HELP,
        queueAvailable
    )
    header(layout, L.CATEGORY_FRAMES)
    toggle(category, "frames", "hidePlayerName", "HIDE_PLAYER_NAME", apply("Frames", "ApplyPlayerName"))
    toggle(category, "frames", "hidePlayerFrame", "HIDE_PLAYER_FRAME", apply("Frames", "ApplyPlayerFrame"))
    toggle(category, "frames", "hidePortraitDamage", "HIDE_PORTRAIT_DAMAGE", apply("Frames", "ApplyPortraitDamage"))
    toggle(category, "frames", "hidePlayerBadges", "HIDE_PLAYER_BADGES", apply("Frames", "ApplyPlayerBadges"))
    toggle(category, "frames", "flatRaidFrames", "FLAT_RAID_FRAMES", apply("Frames", "ApplyRaidFrames"))
    toggle(category, "frames", "highlightDispel", "HIGHLIGHT_DISPEL", apply("Frames", "ApplyRaidFrames"))
    header(layout, L.SECTION_ACTION_BARS)
    toggle(category, "frames", "hideMacroNames", "HIDE_MACRO_NAMES", apply("Frames", "ApplyActionBarText"))
    toggle(category, "frames", "hideHotkeyText", "HIDE_HOTKEY_TEXT", apply("Frames", "ApplyActionBarText"))
end
local function buildMap(category, layout)
    header(layout, L.CATEGORY_MINIMAP)
    toggle(category, "minimap", "cleanSquare", "CLEAN_SQUARE_MINIMAP", apply("Minimap", "ApplyCleanSquare"))
    toggle(category, "minimap", "hideClock", "HIDE_CLOCK", apply("Minimap", "ApplyClock"))
    toggle(category, "minimap", "hideTracking", "HIDE_TRACKING", apply("Minimap", "ApplyTracking"))
    toggle(
        category,
        "minimap",
        "hideWorldMapBlackout",
        "HIDE_WORLD_MAP_BLACKOUT",
        apply("Minimap", "ApplyWorldMapBlackout")
    )
    header(layout, L.CATEGORY_QUESTS)
    toggle(
        category,
        "interface",
        "objectiveTrackerHeaders",
        "TRACKER_HEADERS",
        apply("Interface", "ApplyTrackerHeaders")
    )
    choice(category, "interface", "objectiveTrackerVisibility", "TRACKER_VISIBILITY", {
        { "always", L.ALWAYS },
        { "ooc", L.OUT_OF_COMBAT },
        { "hidden", L.HIDDEN },
    }, apply("Interface", "ApplyTrackerVisibility"))
    local sparklesAvailable = function()
        return Murgle.Quests.SparklesAvailable()
    end
    local sparkles = toggle(category, "quests", "sparkles", "QUEST_SPARKLES", apply("Quests"), sparklesAvailable)
    condition(sparkles, sparklesAvailable)
    toggle(category, "quests", "rewardValues", "REWARD_VALUES", apply("Rewards"))
    toggle(category, "automation", "skipServiceGossip", "SKIP_SERVICE_GOSSIP", apply("Interactions"))
    toggle(category, "automation", "autoSingleGossip", "AUTO_SINGLE_GOSSIP", apply("Interactions"))
    toggle(category, "automation", "autoQuest", "AUTO_QUEST", apply("Automation"))
    toggle(category, "automation", "autoTurnIn", "AUTO_TURN_IN", apply("Automation"))
end
local function buildItems(category, layout)
    header(layout, L.CATEGORY_ITEMS)
    toggle(category, "lootVendors", "fastLoot", "FAST_LOOT", apply("LootVendors"))
    toggle(category, "lootVendors", "ammoCount", "AMMO_COUNT", apply("Ammo"))
    toggle(category, "lootVendors", "easyDelete", "EASY_DELETE", apply("LootVendors", "ApplyEasyDelete"))
    header(layout, L.SECTION_SERVICES)
    toggle(category, "lootVendors", "autoRepair", "AUTO_REPAIR", apply("LootVendors"))
    toggle(
        category,
        "lootVendors",
        "guildRepair",
        "GUILD_REPAIR",
        apply("LootVendors"),
        parentEnabled("lootVendors", "autoRepair")
    )
    toggle(category, "lootVendors", "sellJunk", "SELL_JUNK", apply("LootVendors"))
    toggle(category, "lootVendors", "bulkBuy", "BULK_BUY", apply("Commerce"))
    toggle(category, "automation", "trainAll", "TRAIN_ALL", apply("Trainer"))
end
local function buildChat(category, layout)
    header(layout, L.CATEGORY_CHAT)
    toggle(category, "chat", "cleanChat", "CLEAN_CHAT_FRAME", apply("Chat", "ApplyCleanChat"))
    toggle(category, "chat", "hideCombatLog", "HIDE_COMBAT_LOG", apply("Chat", "ApplyCombatLog"))
    toggle(category, "chat", "classColors", "CHAT_CLASS_COLORS", apply("Chat", "ApplyClassColors"))
    choice(category, "chat", "tabs", "CHAT_TABS", {
        { "show", L.CHAT_DEFAULT },
        { "mouseover", L.CHAT_FADE },
        { "hide", L.CHAT_HIDE },
    }, apply("Chat", "ApplyTabs"))
    header(layout, L.CATEGORY_TOOLTIP)
    toggle(category, "tooltip", "cursorAnchor", "CURSOR_ANCHOR", apply("Tooltip", "ApplyCursorAnchor"))
    choice(category, "tooltip", "anchor", "TOOLTIP_ANCHOR_POS", {
        { "left", L.CURSOR_LEFT },
        { "right", L.CURSOR_RIGHT },
        { "cursor", L.CURSOR_AT },
    }, apply("Tooltip", "ApplyCursorAnchor"), parentEnabled("tooltip", "cursorAnchor"))
end
local function buildSound(category, layout)
    header(layout, L.SECTION_ERRORS, L.ERROR_SCOPE_NOTE)
    choice(
        category,
        "errors",
        "mode",
        "ERROR_FILTER_LEVEL",
        { { "all", L.HIDE_ALL }, { "important", L.IMPORTANT } },
        apply("Errors")
    )
    header(layout, L.SECTION_SOUND, L.SOUND_HELP)
    for _, item in ipairs({
        { "muteFizzle", "MUTE_FIZZLE" },
        { "muteErrorSpeech", "MUTE_ERROR_SPEECH" },
        { "muteTrains", "MUTE_TRAINS" },
        { "muteMechanicalSteps", "MUTE_MECHANICAL_STEPS" },
        { "muteFootsteps", "MUTE_FOOTSTEPS" },
        { "muteHooves", "MUTE_HOOVES" },
        { "muteChimes", "MUTE_CHIMES" },
        { "muteInterface", "MUTE_INTERFACE" },
        { "muteReadyCheck", "MUTE_READY_CHECK" },
        { "muteCatYawns", "MUTE_CAT_YAWNS" },
        { "mutePiccolo", "MUTE_PICCOLO" },
        { "muteMechanostriders", "MUTE_MECHANOSTRIDERS" },
        { "muteZeppelins", "MUTE_ZEPPELINS" },
        { "muteWandShoot", "MUTE_WAND_SHOOT" },
        { "muteBowPullback", "MUTE_BOW_PULLBACK" },
        { "muteGunShots", "MUTE_GUN_SHOTS" },
    }) do
        toggle(category, "sound", item[1], item[2], apply("Sound"))
    end
end
function Settings.Refresh()
    if native and native.NotifyUpdate then
        for _, variable in ipairs(variables) do
            native.NotifyUpdate(variable)
        end
    end
end
local graphicsResetAction, graphicsDirty
local graphicsLevelLabels

local function setInitializerTitle(init, text)
    if not init then
        return
    end
    if init.data then
        init.data.name = text
    else
        init.name = text
    end
end

markGraphicsDirty = function()
    graphicsDirty = true
    setInitializerTitle(graphicsResetAction, L.RELOAD_HINT)
    Settings.Refresh()
end

local function buildGraphics(category, layout)
    graphicsLevelLabels = graphicsLevelLabels
        or {
            [0] = L.GFX_LEVEL_0,
            [1] = L.GFX_LEVEL_1,
            [2] = L.GFX_LEVEL_2,
            [3] = L.GFX_LEVEL_3,
        }
    for _, item in ipairs({
        { "groundClutter", "GFX_GROUND_CLUTTER" },
        { "drawDistance", "GFX_DRAW_DISTANCE" },
        { "smallObjects", "GFX_SMALL_OBJECTS" },
        { "waterReflections", "GFX_WATER_REFLECTIONS" },
        { "weatherDensity", "GFX_WEATHER_DENSITY" },
        { "shadowsLighting", "GFX_SHADOWS_LIGHTING" },
        { "particlesPhysics", "GFX_PARTICLES_PHYSICS" },
    }) do
        local key, labelKey = item[1], item[2]
        local setting = proxy(category, "graphics", key, "number", L[labelKey], 0, function()
            return MurgleDB.graphics[key] or 0
        end, function(value)
            local level = math.floor(math.max(0, math.min(3, tonumber(value) or 0)) + 0.5)
            MurgleDB.graphics[key] = level
            Murgle.Interface.ApplyGraphics(key)
            markGraphicsDirty()
        end)
        local options = native.CreateSliderOptions(0, 3, 1)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
            local level = math.floor(math.max(0, math.min(3, tonumber(value) or 0)) + 0.5)
            return graphicsLevelLabels[level]
        end)
        initializers["graphics_" .. key] = native.CreateSlider(category, setting, options, help("graphics", labelKey))
    end
    for _, item in ipairs({
        { "sharpen", "GFX_SHARPEN" },
        { "disableFfxGlow", "DISABLE_FFX_GLOW" },
        { "disableDrunkEffect", "DISABLE_DRUNK_EFFECT" },
    }) do
        local key, labelKey = item[1], item[2]
        toggle(category, "graphics", key, labelKey, function()
            Murgle.Interface.ApplyGraphics(key)
            markGraphicsDirty()
        end)
    end
    graphicsResetAction = action(
        layout,
        graphicsDirty and L.RELOAD_HINT or L.GFX_RESET_DEFAULTS,
        L.GFX_RESET_BUTTON,
        function()
            Murgle.Interface.ResetGraphicsCVars()
            markGraphicsDirty()
        end,
        L.GFX_RESET_DEFAULTS_HELP
    )
end

local function buildSocial(category, layout)
    header(layout, L.CATEGORY_SOCIAL)
    toggle(category, "social", "blockDuels", "BLOCK_DUELS", apply("Social"))
    toggle(category, "social", "blockPartyInvites", "BLOCK_PARTY_INVITES", apply("Social"))
    toggle(category, "social", "blockFriendRequests", "BLOCK_FRIEND_REQUESTS", apply("Social"))
    toggle(category, "social", "blockQuestShares", "BLOCK_QUEST_SHARES", apply("Social"))
end

function Settings.Initialize()
    if root then
        return true
    end
    if not available() then
        if not loading then
            loading = CreateFrame("Frame")
            loading:SetScript("OnEvent", function()
                Settings.Initialize()
            end)
            loading:RegisterEvent("ADDON_LOADED")
        end
        return false
    end
    if loading then
        loading:UnregisterEvent("ADDON_LOADED")
    end
    native = _G.Settings
    local layout
    if type(native.RegisterCanvasLayoutCategory) == "function" and type(CreateFrame) == "function" then
        root = native.RegisterCanvasLayoutCategory(buildAboutCanvas(), L.SETTINGS_ROOT_TITLE)
    else
        root, layout = native.RegisterVerticalLayoutCategory(L.SETTINGS_ROOT_TITLE)
        buildAbout(root, layout)
    end
    for _, item in ipairs({
        { L.CATEGORY_GENERAL, buildGeneral },
        { L.SECTION_COMBAT, buildCombat },
        { L.SECTION_MAP, buildMap },
        { L.SECTION_ITEMS, buildItems },
        { L.SECTION_CHAT, buildChat },
        { L.CATEGORY_SOCIAL, buildSocial },
        { L.CATEGORY_ERRORS_SOUND, buildSound },
        { L.CATEGORY_CVARS, buildCVars },
    }) do
        local category, sublayout = native.RegisterVerticalLayoutSubcategory(root, item[1])
        item[2](category, sublayout)
    end
    native.RegisterAddOnCategory(root)
    if SettingsPanel and type(hooksecurefunc) == "function" and type(SettingsPanel.DisplayCategory) == "function" then
        hooksecurefunc(SettingsPanel, "DisplayCategory", function(panel, category)
            local btn = panel
                and panel.Container
                and panel.Container.SettingsList
                and panel.Container.SettingsList.Header
                and panel.Container.SettingsList.Header.DefaultsButton
            if btn and type(btn.SetShown) == "function" then
                btn:SetShown(category ~= root)
            end
        end)
    end
    return true
end
function Settings.Show()
    if Settings.Initialize() then
        if C_SettingsUtil and type(C_SettingsUtil.OpenSettingsPanel) == "function" then
            C_SettingsUtil.OpenSettingsPanel(root:GetID())
        else
            native.OpenToCategory(root:GetID())
        end
    end
end
Settings.Toggle = Settings.Show

function Settings.ConfirmReset()
    if not StaticPopupDialogs.MURGLE_RESET then
        StaticPopupDialogs.MURGLE_RESET = {
            text = L.RESET_CONFIRM,
            button1 = L.RESET,
            button2 = L.CANCEL,
            OnAccept = function()
                Murgle.ResetDB()
                Settings.Refresh()
            end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
        }
    end
    StaticPopup_Show("MURGLE_RESET")
end
