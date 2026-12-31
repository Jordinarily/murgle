local _, Murgle = ...
local Social = {}
Murgle.Social = Social

local events
local eventMap = {
    DUEL_REQUESTED = "blockDuels",
    PET_BATTLE_PVP_DUEL_REQUESTED = "blockPetDuels",
    PARTY_INVITE_REQUEST = "blockPartyInvites",
    BN_FRIEND_INVITE_ADDED = "blockFriendRequests",
    QUEST_ACCEPT_CONFIRM = "blockQuestShares",
}

local function enabled(key)
    local db = MurgleDB and MurgleDB.social
    return db and db[key] == true
end

local function onEvent(_, event, arg1)
    local key = eventMap[event]
    if not key or not enabled(key) then
        return
    end
    if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() then
        return
    end
    if event == "DUEL_REQUESTED" then
        if type(CancelDuel) == "function" then
            CancelDuel()
        end
        if type(StaticPopup_Hide) == "function" then
            StaticPopup_Hide("DUEL_REQUESTED")
        end
    elseif event == "PET_BATTLE_PVP_DUEL_REQUESTED" then
        if C_PetBattles and type(C_PetBattles.CancelPVPDuel) == "function" then
            C_PetBattles.CancelPVPDuel()
        end
        if type(StaticPopup_Hide) == "function" then
            StaticPopup_Hide("PET_BATTLE_PVP_DUEL_REQUESTED")
        end
    elseif event == "PARTY_INVITE_REQUEST" then
        if type(DeclineGroup) == "function" then
            DeclineGroup()
        end
        if type(StaticPopup_Hide) == "function" then
            StaticPopup_Hide("PARTY_INVITE")
        end
    elseif event == "BN_FRIEND_INVITE_ADDED" then
        if arg1 and type(BNDeclineFriendInvite) == "function" then
            BNDeclineFriendInvite(arg1)
        end
    elseif event == "QUEST_ACCEPT_CONFIRM" then
        if type(DeclineQuest) == "function" then
            DeclineQuest()
        end
        if type(StaticPopup_Hide) == "function" then
            StaticPopup_Hide("QUEST_ACCEPT")
        end
    end
end

function Social.ApplyAll()
    local any = false
    for _, key in pairs(eventMap) do
        if enabled(key) then
            any = true
            break
        end
    end
    if not any then
        if events then
            events:UnregisterAllEvents()
        end
        return
    end
    if not events and type(CreateFrame) == "function" then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", onEvent)
    end
    if events then
        for event, key in pairs(eventMap) do
            if enabled(key) then
                events:RegisterEvent(event)
            else
                events:UnregisterEvent(event)
            end
        end
    end
end

function Social.Initialize()
    Social.ApplyAll()
end
