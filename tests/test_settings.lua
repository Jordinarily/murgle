local UI = dofile("tests/ui_helpers.lua")
local H = dofile("tests/helpers.lua")

test("native Settings registers nine sections once without constructing controls", function()
    UI.withAddon(function(M, s)
        eq(#s.categories, 10)
        eq(s.categories[1].name, "Murgle")
        local names = {
            "General",
            "CVars",
            "Combat & Frames",
            "Map & Quests",
            "Items & Services",
            "Chat & Tooltips",
            "Social",
            "Errors & Sound",
            "Graphics",
        }
        for i, name in ipairs(names) do
            eq(s.categories[i + 1].name, name)
            eq(s.categories[i + 1].parent, s.categories[1])
        end
        eq(s.addonCategory, s.categories[1])
        eq(s.named.MurgleSettingsFrame, nil)
        local count = #s.frames
        M.Settings.Initialize()
        SlashCmdList.MURGLE("")
        eq(s.openCategory, s.categories[1]:GetID())
        eq(#s.categories, 10)
        eq(#s.frames, count)
        eq(#UISpecialFrames, 0)
    end)
end)

test("native controls cover every current saved primitive without retired options", function()
    UI.withAddon(function(M, s)
        for group, defaults in pairs(M.DEFAULTS) do
            if type(defaults) == "table" then
                for key, value in pairs(defaults) do
                    if type(value) ~= "table" then
                        local setting = s:setting(group, key)
                        eq(setting:GetValue(), MurgleDB[group][key], group .. "." .. key)
                    end
                end
            end
        end
        eq(s.settings.Murgle_lootVendors_openClams, nil)
        eq(s.settings.Murgle_automation_confirmEnchantReplace, nil)
        for _, c in ipairs(s.controls) do
            assert(c.buttonText ~= M.L.ENABLE_ALL and c.buttonText ~= M.L.DISABLE_ALL)
            if c.setting then
                assert(c.help and c.help ~= "")
            end
        end
    end)
end)

test("proxy controls preserve saved choices and resolve replacement DB after reset", function()
    UI.withAddon(function(M, s)
        local old = MurgleDB.interface
        local setting = s:setting("interface", "hideMicroMenu")
        eq(setting:GetValue(), true)
        M.Settings.ConfirmReset()
        eq(MurgleDB.interface, old, "reset must wait for confirmation")
        StaticPopupDialogs.MURGLE_RESET.OnAccept()
        assert(MurgleDB.interface ~= old)
        eq(setting:GetValue(), false)
        setting:SetValue(true)
        eq(MurgleDB.interface.hideMicroMenu, true)
        assert(s.notifications > 0)
    end, function()
        MurgleDB = { interface = { hideMicroMenu = true } }
    end)
end)

test("native setter uses only the selected feature apply path", function()
    UI.withAddon(function(M, s)
        local calls = 0
        M.Interface.ApplyMicroMenu = function()
            calls = calls + 1
        end
        M.ApplyAllSettings = function()
            error("blanket apply")
        end
        s:setting("interface", "hideMicroMenu"):SetValue(true)
        eq(calls, 1)
        eq(MurgleDB.interface.hideMicroMenu, true)
        eq(MurgleDB.interface.hideBagBar, false)
    end)
end)

test("native choices reject invalid values", function()
    UI.withAddon(function(_, s)
        s:setting("automation", "worldRefreshMode"):SetValue("not-a-mode")
        eq(MurgleDB.automation.worldRefreshMode, "hideOnly")
    end)
end)

test("native controls honour dependencies", function()
    UI.withAddon(function(_, s)
        local control = s:control("lootVendors", "guildRepair")
        eq(control:IsEnabled(), false)
        s:setting("lootVendors", "autoRepair"):SetValue(true)
        eq(control:IsEnabled(), true)
        s:setting("lootVendors", "guildRepair"):SetValue(true)
        eq(MurgleDB.lootVendors.guildRepair, true)
        s:setting("lootVendors", "guildRepair"):SetValue(false)
        eq(MurgleDB.lootVendors.guildRepair, false)
    end)
end)

test("native setters preserve combat deferral and reset restoration", function()
    local menu = H.newVisibilityFrame(true)
    UI.withAddon(function(M, s)
        s.combat = true
        s:setting("interface", "hideMicroMenu"):SetValue(true)
        eq(menu.shown, true)
        assert(M.GetDeferredCount() > 0)
        s.combat = false
        s.frames[1].scripts.OnEvent(s.frames[1], "PLAYER_REGEN_ENABLED")
        eq(menu.shown, false)
        M.ResetDB()
        eq(menu.shown, true)
    end, function()
        MicroMenu = menu
    end)
end)

test("late native Settings availability registers once and unregisters load listener", function()
    local saved
    UI.withAddon(function(M, s)
        eq(#s.categories, 0)
        Settings = saved
        local listener
        for _, f in ipairs(s.frames) do
            if f.events.ADDON_LOADED then
                listener = f
            end
        end
        assert(listener)
        listener.scripts.OnEvent(listener, "ADDON_LOADED", "Blizzard_Settings")
        eq(#s.categories, 10)
        eq(next(listener.events), nil)
        M.Settings.Initialize()
        eq(#s.categories, 10)
    end, function()
        saved = Settings
        Settings = false
    end)
end)

test("native dependent controls subscribe to their parent setting", function()
    UI.withAddon(function(_, s)
        local guild = s:control("lootVendors", "guildRepair")
        assert(guild.parent and guild.parent.setting == s:setting("lootVendors", "autoRepair"))
    end)
end)

test("native Defaults clears saved child choices even when parent is disabled", function()
    UI.withAddon(function(_, s)
        s:setting("lootVendors", "autoRepair"):SetValue(true)
        s:setting("lootVendors", "guildRepair"):SetValue(true)
        s:setting("lootVendors", "autoRepair"):SetValue(false)
        s:setting("lootVendors", "guildRepair"):SetValueToDefault()
        eq(MurgleDB.lootVendors.guildRepair, false)
    end)
end)

test("every native dropdown option has a label and a value matching its setting type", function()
    UI.withAddon(function(_, s)
        for _, control in ipairs(s.controls) do
            if control.kind == "dropdown" then
                for _, option in ipairs(control.options()) do
                    eq(type(option.label), "string")
                    assert(option.label ~= "")
                    eq(type(option.value), control.setting.kind)
                end
            end
        end
    end)
end)

test("removed controls and actions stay absent", function()
    UI.withAddon(function(M, s)
        for _, variable in ipairs({
            "Murgle_lootVendors_markedJunk",
            "Murgle_lootVendors_restock",
            "Murgle_tooltip_spellDetails",
            "Murgle_automation_useQuestStarters",
        }) do
            eq(s.settings[variable], nil)
        end
        for _, control in ipairs(s.controls) do
            for _, text in ipairs({
                M.L.MARK_CURSOR_ITEM,
                M.L.CLEAR_MARKED_ITEMS,
                M.L.SELL_MARKED,
                "Clear restock targets",
                M.L.CLICK_CASTING,
                M.L.MUTE_ALL,
                M.L.UNMUTE_ALL,
            }) do
                assert(control.buttonText ~= text)
            end
        end
    end)
end)

test("spell queue slider formats the current value in milliseconds", function()
    UI.withAddon(function(_, s)
        local options = s:control("interface", "spellQueueWindow").options
        local formatter = assert(options.formatters and options.formatters[MinimalSliderWithSteppersMixin.Label.Right])
        eq(formatter(170), "170 ms")
        eq(formatter(400), "400 ms")
        eq(formatter(0), "0 ms")
    end)
end)

test("native refresh and sound choices retain important consequences in hover help", function()
    UI.withAddon(function(M, s)
        local refresh = s:control("automation", "worldRefreshMode")
        assert(refresh.help:find(M.L.WORLD_REFRESH_HARDCORE_NOTE, 1, true))
        local tabs = s:control("chat", "tabs")
        assert(tabs.help:find(M.L.CHAT_TABS_HIDE_NOTE, 1, true))
        assert(s:control("sound", "muteReadyCheck").help:find(M.L.SOUND_HELP, 1, true))
    end)
end)

test("loot sparkles control in Map & Quests stays synchronized with DB", function()
    UI.withAddon(function(M, s)
        M.Quests.SparklesAvailable = function()
            return true
        end
        local questsSetting = s:setting("quests", "sparkles")
        local questsControl = s:control("quests", "sparkles")

        eq(questsSetting:GetValue(), false)
        eq(MurgleDB.quests.sparkles, false)
        eq(questsControl.help, M.L.QUEST_SPARKLES_HELP)

        local applied = 0
        M.Quests.ApplyAll = function()
            applied = applied + 1
        end

        questsSetting:SetValue(true)
        eq(MurgleDB.quests.sparkles, true)
        eq(questsSetting:GetValue(), true)
        eq(applied, 1)

        questsSetting:SetValue(false)
        eq(MurgleDB.quests.sparkles, false)
        eq(questsSetting:GetValue(), false)
        eq(applied, 2)
    end)
end)

test("graphics sliders and toggles restore CVar defaults and show inline reload hint", function()
    local cvars = {
        groundEffectDensity = "16",
        ResampleAlwaysSharpen = "0",
        ffxGlow = "1",
    }
    local defaults = {
        groundEffectDensity = "16",
        ResampleAlwaysSharpen = "0",
        ffxGlow = "1",
    }
    H.withGlobals({
        GetCVar = function(name)
            return cvars[name]
        end,
        SetCVar = function(name, value)
            cvars[name] = tostring(value)
            return true
        end,
        GetCVarDefault = function(name)
            return defaults[name]
        end,
    }, function()
        UI.withAddon(function(M, s)
            local clutterCtrl = s:control("graphics", "groundClutter")
            local fmt = clutterCtrl.options.formatters[MinimalSliderWithSteppersMixin.Label.Right]
            eq(fmt(0), "Default")
            eq(fmt(1), "Low")
            eq(fmt(2), "Medium")
            eq(fmt(3), "High")

            s:setting("graphics", "groundClutter"):SetValue(2)
            eq(cvars.groundEffectDensity, "128")
            s:setting("graphics", "groundClutter"):SetValue(3)
            eq(cvars.groundEffectDensity, "256")
            -- Returning to Default (0) restores native CVar default
            s:setting("graphics", "groundClutter"):SetValue(0)
            eq(cvars.groundEffectDensity, "16")

            -- Untoggling a graphics toggle restores native CVar default
            s:setting("graphics", "sharpen"):SetValue(true)
            eq(cvars.ResampleAlwaysSharpen, "1")
            s:setting("graphics", "sharpen"):SetValue(false)
            eq(cvars.ResampleAlwaysSharpen, "0")

            -- Reload hint appears in Graphics section without any popup
            eq(#s.popups, 0)
            local foundHint = false
            for _, c in ipairs(s.controls) do
                if type(c.name) == "string" and c.name:find(M.L.RELOAD_HINT, 1, true) then
                    foundHint = true
                end
            end
            assert(foundHint, "reload hint must appear inline in Graphics settings")

            -- Reset button sets all graphics options back to default
            s:setting("graphics", "disableFfxGlow"):SetValue(true)
            eq(cvars.ffxGlow, "0")
            for _, c in ipairs(s.controls) do
                if c.buttonText == M.L.GFX_RESET_BUTTON then
                    c.buttonClick()
                end
            end
            eq(MurgleDB.graphics.disableFfxGlow, false)
            eq(cvars.ffxGlow, "1")
            eq(#s.popups, 0)
        end)
    end)
end)

test("FCT and raid CVars apply and restore defaults cleanly", function()
    local cvars = {
        floatingCombatTextCombatDamage = "1",
        floatingCombatTextCombatHealing = "1",
        ffxGlow = "1",
        ffxNether = "1",
        RAIDsettingsEnabled = "0",
        raidGraphicsGroundClutter = "5",
        raidGraphicsProjectedTextures = "0",
        raidGraphicsSpellDensity = "3",
        spellClutter = "0",
        raidFramesDisplayDebuffs = "0",
        raidFramesDisplayOnlyDispellableDebuffs = "0",
    }
    local defaults = {}
    for k, v in pairs(cvars) do
        defaults[k] = v
    end
    H.withGlobals({
        GetCVar = function(name)
            return cvars[name]
        end,
        SetCVar = function(name, value)
            cvars[name] = tostring(value)
            return true
        end,
        GetCVarDefault = function(name)
            return defaults[name]
        end,
    }, function()
        UI.withAddon(function(_, s)
            s:setting("graphics", "hideCombatDamage"):SetValue(true)
            s:setting("graphics", "hideCombatHealing"):SetValue(true)
            eq(cvars.floatingCombatTextCombatDamage, "0")
            eq(cvars.floatingCombatTextCombatHealing, "0")

            s:setting("graphics", "raidClarity"):SetValue(true)
            eq(cvars.RAIDsettingsEnabled, "1")
            eq(cvars.raidGraphicsGroundClutter, "1")
            eq(cvars.raidGraphicsProjectedTextures, "1")
            eq(cvars.raidGraphicsSpellDensity, "1")
            eq(cvars.spellClutter, "100")

            s:setting("graphics", "raidDispellableDebuffs"):SetValue(true)
            eq(cvars.raidFramesDisplayDebuffs, "1")
            eq(cvars.raidFramesDisplayOnlyDispellableDebuffs, "1")

            -- Untoggling restores native defaults
            s:setting("graphics", "hideCombatDamage"):SetValue(false)
            s:setting("graphics", "raidClarity"):SetValue(false)
            s:setting("graphics", "raidDispellableDebuffs"):SetValue(false)
            eq(cvars.floatingCombatTextCombatDamage, "1")
            eq(cvars.raidGraphicsGroundClutter, "5")
            eq(cvars.raidFramesDisplayOnlyDispellableDebuffs, "0")

            -- Drunk effect shares ffxGlow safely with disableFfxGlow
            s:setting("graphics", "disableFfxGlow"):SetValue(true)
            s:setting("graphics", "disableDrunkEffect"):SetValue(true)
            eq(cvars.ffxNether, "0")
            eq(cvars.ffxGlow, "0")
            s:setting("graphics", "disableDrunkEffect"):SetValue(false)
            eq(cvars.ffxNether, "1")
            eq(cvars.ffxGlow, "0", "ffxGlow remains 0 while disableFfxGlow is on")
            s:setting("graphics", "disableFfxGlow"):SetValue(false)
            eq(cvars.ffxGlow, "1")
        end)
    end)
end)

test("deduplicated child controls indent, disable when parent unchecked, and no redundant Graphics header", function()
    UI.withAddon(function(M, s)
        local actionCtrl = s:control("automation", "worldRefreshMode")
        eq(actionCtrl.setting.name, "Action")
        assert(actionCtrl.parent and actionCtrl.parent.setting == s:setting("automation", "autoWorldRefresh"))
        eq(actionCtrl:IsEnabled(), true)
        s:setting("automation", "autoWorldRefresh"):SetValue(false)
        eq(actionCtrl:IsEnabled(), false)

        local anchorCtrl = s:control("tooltip", "anchor")
        eq(anchorCtrl.setting.name, "Anchor position")
        assert(anchorCtrl.parent and anchorCtrl.parent.setting == s:setting("tooltip", "cursorAnchor"))
        eq(anchorCtrl:IsEnabled(), false)
        s:setting("tooltip", "cursorAnchor"):SetValue(true)
        eq(anchorCtrl:IsEnabled(), true)

        local queueCtrl = s:control("interface", "spellQueueWindow")
        eq(queueCtrl.setting.name, "Queue window")
        local errorCtrl = s:control("errors", "mode")
        eq(errorCtrl.setting.name, "Filter level")

        local foundAutoSuggest = false
        for _, c in ipairs(s.controls) do
            if c.buttonText == "Auto Suggest MS" then
                foundAutoSuggest = true
            end
            if not c.setting and not c.buttonText then
                assert(c.name ~= M.L.CATEGORY_GRAPHICS, "redundant Graphics sub-header must be removed")
            end
        end
        assert(foundAutoSuggest, "Auto Suggest MS button text must be present")
    end)
end)
