local H = dofile("tests/helpers.lua")

local function withInteractions(fn)
    local M, frame, hooks = {}, nil, {}
    local state = { selected = 0, confirmed = 0, replaced = 0, rolled = 0 }
    local definition = { OnAccept = function() end }
    local popup = H.newVisibilityFrame(true)
    popup.which, popup.dialogInfo, popup.data = "LOOT_BIND", definition, 1
    local options = {
        {
            gossipOptionID = 10,
            orderIndex = 1,
            icon = 132057,
            flags = 0,
            rewards = {},
            status = 0,
            selectOptionWhenOnlyOption = false,
        },
    }
    local function safe()
        return state.combat ~= true
    end
    H.withGlobals({
        MurgleDB = { automation = {} },
        InCombatLockdown = function()
            return not safe()
        end,
        IsShiftKeyDown = function()
            return state.shift == true
        end,
        Enum = { GossipOptionStatus = { Available = 0 }, LootSlotType = { Item = 1 } },
        C_GossipInfo = {
            GetNumAvailableQuests = function()
                return state.quests or 0
            end,
            GetNumActiveQuests = function()
                return 0
            end,
            ForceGossip = function()
                return state.forced == true
            end,
            GetOptions = function()
                return options
            end,
            SelectOptionByIndex = function(index)
                state.selected = state.selected + 1
                eq(index, 1)
            end,
        },
        CreateFrame = function()
            frame = H.newEventFrame()
            return frame
        end,
        StaticPopup_Show = function() end,
        StaticPopup_FindVisible = function(which)
            return popup.shown and popup.which == which and popup or nil
        end,
        StaticPopupDialogs = { LOOT_BIND = definition, REPLACE_ENCHANT = definition, CONFIRM_LOOT_ROLL = definition },
        ConfirmLootRollDialog_Show = function() end,
        ConfirmDisenchantRollDialog_Show = function() end,
        hooksecurefunc = function(name, fn)
            hooks[name] = fn
        end,
        GetNumLootItems = function()
            return 1
        end,
        GetLootSlotType = function()
            return 1
        end,
        GetLootSlotInfo = function()
            return nil, nil, nil, nil, nil, false
        end,
        ConfirmLootSlot = function(slot)
            eq(slot, 1)
            state.confirmed = state.confirmed + 1
        end,
        ConfirmLootRoll = function(id, kind)
            eq(id, 3)
            eq(kind, 2)
            state.rolled = state.rolled + 1
        end,
        C_Item = {
            ReplaceEnchant = function()
                state.replaced = state.replaced + 1
            end,
        },
    }, function()
        H.loadAddonFile("Modules/Interactions.lua", M)
        fn(M.Interactions, state, options, hooks, popup, function()
            return frame
        end, definition)
    end)
end

test("native interactions disabled startup has no events hooks or actions", function()
    withInteractions(function(I, state, _, hooks, _, getFrame)
        I.Initialize()
        eq(getFrame(), nil)
        eq(next(hooks), nil)
        eq(state.selected + state.confirmed + state.replaced + state.rolled, 0)
    end)
end)

test("service gossip selects only sole free taxi and never repeats the same conversation", function()
    withInteractions(function(I, state, _, _, _, getFrame)
        MurgleDB.automation.skipServiceGossip = true
        I.ApplyAll()
        local frame = getFrame()
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(state.selected, 1)
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(state.selected, 1)
        frame.scripts.OnEvent(frame, "GOSSIP_CLOSED")
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(state.selected, 2)
        MurgleDB.automation.skipServiceGossip = false
        I.ApplyAll()
        eq(next(frame.events), nil)
    end)
end)

test("service gossip leaves quests forced multiple paid flagged and bypassed options alone", function()
    withInteractions(function(I, state, options, _, _, getFrame)
        MurgleDB.automation.skipServiceGossip = true
        I.ApplyAll()
        local frame = getFrame()
        local function show()
            frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
            eq(state.selected, 0)
        end
        state.quests = 1
        show()
        state.quests = 0
        state.forced = true
        show()
        state.forced = false
        state.shift = true
        show()
        state.shift = false
        state.combat = true
        show()
        state.combat = false
        options[1].flags = 1
        show()
        options[1].flags = 0
        options[1].icon = 999
        show()
        options[1].icon = 132057
        options[1].selectOptionWhenOnlyOption = true
        show()
        options[1].selectOptionWhenOnlyOption = false
        options[1].rewards = { {} }
        show()
        options[1].rewards = {}
        options[2] = options[1]
        show()
    end)
end)

test("autoSingleGossip selects sole gossip option with zero quests via C_GossipInfo and legacy API", function()
    withInteractions(function(I, state, options, _, _, getFrame)
        MurgleDB.automation.autoSingleGossip = true
        I.ApplyAll()
        local frame = getFrame()
        local function show()
            frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        end
        -- Modern C_GossipInfo with 1 non-flight option and 0 quests
        options[1].icon = 132050
        show()
        eq(state.selected, 1)

        -- Reset via GOSSIP_CLOSED, then verify 2 options or Shift/combat do nothing
        frame.scripts.OnEvent(frame, "GOSSIP_CLOSED")
        options[2] = { gossipOptionID = 11, orderIndex = 2, icon = 132050 }
        show()
        eq(state.selected, 1)

        options[2] = nil
        state.shift = true
        show()
        eq(state.selected, 1)
        state.shift = false

        state.quests = 1
        show()
        eq(state.selected, 1)
    end)

    -- Legacy fallback when C_GossipInfo is unavailable
    local H2 = dofile("tests/helpers.lua")
    local legacySelected, frame = 0, nil
    H2.withGlobals({
        MurgleDB = { automation = { autoSingleGossip = true } },
        InCombatLockdown = function()
            return false
        end,
        IsShiftKeyDown = function()
            return false
        end,
        C_GossipInfo = false,
        GetNumGossipAvailableQuests = function()
            return 0
        end,
        GetNumGossipActiveQuests = function()
            return 0
        end,
        GetNumGossipOptions = function()
            return 1
        end,
        SelectGossipOption = function(idx)
            legacySelected = legacySelected + idx
        end,
        CreateFrame = function()
            frame = H2.newEventFrame()
            return frame
        end,
    }, function()
        local M = {}
        H2.loadAddonFile("Modules/Interactions.lua", M)
        M.Interactions.Initialize()
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(legacySelected, 1)
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(legacySelected, 1, "must not repeat before GOSSIP_CLOSED")
        frame.scripts.OnEvent(frame, "GOSSIP_CLOSED")
        frame.scripts.OnEvent(frame, "GOSSIP_SHOW")
        eq(legacySelected, 2)
    end)
end)
