local _, Murgle = ...
local Interactions = {}
Murgle.Interactions = Interactions

local gossipEvents, selectedOption, selectedLegacy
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

local function isSafeFlightOption(option, availableStatus)
    -- Native TaxiGossipIcon (132057) opens a route map; never choose a route,
    -- pay for travel, select quests, or accept arbitrary single-option gossip.
    return type(option) == "table"
        and option.icon == 132057
        and option.flags == 0
        and option.status == availableStatus
        and option.selectOptionWhenOnlyOption == false
        and option.spellID == nil
        and type(option.rewards) == "table"
        and next(option.rewards) == nil
        and integer(option.gossipOptionID)
        and option.gossipOptionID ~= 0
        and integer(option.orderIndex)
        and option.orderIndex ~= 0
end

local function tryModernGossip(singleGossip, skipService)
    local api = C_GossipInfo
    local kinds = Enum and Enum.GossipOptionStatus
    if
        not api
        or type(api.GetNumAvailableQuests) ~= "function"
        or type(api.GetNumActiveQuests) ~= "function"
        or type(api.GetOptions) ~= "function"
        or type(api.SelectOptionByIndex) ~= "function"
    then
        return false
    end
    if api.GetNumAvailableQuests() ~= 0 or api.GetNumActiveQuests() ~= 0 then
        return true
    end
    local options = api.GetOptions()
    if type(options) ~= "table" or #options ~= 1 then
        return true
    end
    local option = options[1]
    if singleGossip then
        local optionId = type(option) == "table" and (option.gossipOptionID or option.orderIndex) or 1
        local orderIndex = (type(option) == "table" and integer(option.orderIndex) and option.orderIndex ~= 0)
                and option.orderIndex
            or 1
        if optionId == selectedOption then
            return true
        end
        selectedOption = optionId
        busy = true
        api.SelectOptionByIndex(orderIndex)
        busy = false
        return true
    end
    if
        skipService
        and kinds
        and type(kinds.Available) == "number"
        and type(api.ForceGossip) == "function"
        and api.ForceGossip() == false
        and isSafeFlightOption(option, kinds.Available)
        and option.gossipOptionID ~= selectedOption
    then
        selectedOption = option.gossipOptionID
        busy = true
        api.SelectOptionByIndex(option.orderIndex)
        busy = false
    end
    return true
end

local function tryLegacyGossip()
    if
        selectedLegacy
        or type(GetNumGossipAvailableQuests) ~= "function"
        or type(GetNumGossipActiveQuests) ~= "function"
        or type(GetNumGossipOptions) ~= "function"
        or type(SelectGossipOption) ~= "function"
    then
        return
    end
    if GetNumGossipAvailableQuests() == 0 and GetNumGossipActiveQuests() == 0 and GetNumGossipOptions() == 1 then
        selectedLegacy = true
        busy = true
        SelectGossipOption(1)
        busy = false
    end
end

local function gossip(_, event)
    if event == "GOSSIP_CLOSED" then
        selectedOption, selectedLegacy = nil, nil
        return
    end
    local settings = MurgleDB and MurgleDB.automation
    local singleGossip = settings and settings.autoSingleGossip == true
    local skipService = settings and settings.skipServiceGossip == true
    if (not singleGossip and not skipService) or busy or not allowed() then
        return
    end
    if tryModernGossip(singleGossip, skipService) then
        return
    end
    if singleGossip then
        tryLegacyGossip()
    end
end

local function hasGossipAPI()
    return (C_GossipInfo and type(C_GossipInfo.SelectOptionByIndex) == "function")
        or type(SelectGossipOption) == "function"
end

function Interactions.ApplyAll()
    local settings = MurgleDB.automation
    if (settings.skipServiceGossip == true or settings.autoSingleGossip == true) and hasGossipAPI() then
        if not gossipEvents and type(CreateFrame) == "function" then
            gossipEvents = CreateFrame("Frame")
            gossipEvents:SetScript("OnEvent", gossip)
        end
        if gossipEvents then
            gossipEvents:RegisterEvent("GOSSIP_SHOW")
            gossipEvents:RegisterEvent("GOSSIP_CLOSED")
        end
    elseif gossipEvents then
        gossipEvents:UnregisterEvent("GOSSIP_SHOW")
        gossipEvents:UnregisterEvent("GOSSIP_CLOSED")
        selectedOption, selectedLegacy = nil, nil
    end
end

Interactions.Initialize = Interactions.ApplyAll
