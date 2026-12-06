local _, Murgle = ...
local Interactions = {}
Murgle.Interactions = Interactions

local gossipEvents, selectedOption
local busy = false

local function integer(value)
    return type(value) == "number" and value == math.floor(value) and value >= 0 and value < 1000000
end

local function allowed()
    return type(InCombatLockdown) == "function"
        and not InCombatLockdown()
        and type(IsShiftKeyDown) == "function"
        and not IsShiftKeyDown()
end

local function gossip(_, event)
    if event == "GOSSIP_CLOSED" then
        selectedOption = nil
        return
    end
    if MurgleDB.automation.skipServiceGossip ~= true or busy or not allowed() then
        return
    end
    local api = C_GossipInfo
    local kinds = Enum and Enum.GossipOptionStatus
    if not api or not kinds or type(kinds.Available) ~= "number" then
        return
    end
    for _, name in ipairs({
        "GetNumAvailableQuests",
        "GetNumActiveQuests",
        "ForceGossip",
        "GetOptions",
        "SelectOptionByIndex",
    }) do
        if type(api[name]) ~= "function" then
            return
        end
    end
    if api.GetNumAvailableQuests() ~= 0 or api.GetNumActiveQuests() ~= 0 or api.ForceGossip() ~= false then
        return
    end
    local options = api.GetOptions()
    if type(options) ~= "table" or #options ~= 1 then
        return
    end
    local option = options[1]
    -- Native TaxiGossipIcon (132057) opens a route map; never choose a route,
    -- pay for travel, select quests, or accept arbitrary single-option gossip.
    if
        type(option) ~= "table"
        or option.icon ~= 132057
        or option.flags ~= 0
        or option.status ~= kinds.Available
        or option.selectOptionWhenOnlyOption ~= false
        or option.spellID ~= nil
        or type(option.rewards) ~= "table"
        or next(option.rewards) ~= nil
        or not integer(option.gossipOptionID)
        or option.gossipOptionID == 0
        or not integer(option.orderIndex)
        or option.orderIndex == 0
        or option.gossipOptionID == selectedOption
    then
        return
    end
    selectedOption = option.gossipOptionID
    busy = true
    api.SelectOptionByIndex(option.orderIndex)
    busy = false
end

function Interactions.ApplyAll()
    local settings = MurgleDB.automation
    if settings.skipServiceGossip == true then
        if not gossipEvents then
            gossipEvents = CreateFrame("Frame")
            gossipEvents:SetScript("OnEvent", gossip)
        end
        gossipEvents:RegisterEvent("GOSSIP_SHOW")
        gossipEvents:RegisterEvent("GOSSIP_CLOSED")
    elseif gossipEvents then
        gossipEvents:UnregisterEvent("GOSSIP_SHOW")
        gossipEvents:UnregisterEvent("GOSSIP_CLOSED")
        selectedOption = nil
    end
end

Interactions.Initialize = Interactions.ApplyAll
