local _, Murgle = ...
local Interface = {}
local menuState, bagsState, xpBarState, trackerHeaderState, questHeaderState, zoneState, bossState, talkingState, trackerVisibility, clockState, calendarState, trackingState, zoomInState, zoomOutState, headerState, dayNightState, compartmentState, borderState, squareState, statusBar1State =
    {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}

local function initState(state)
    state.pending = nil
    state.unavailable = false
    state.shown = nil
    state.frame = nil
end

-- Initialize all state tables
initState(menuState)
initState(bagsState)
initState(xpBarState)
initState(trackerHeaderState)
initState(questHeaderState)
initState(zoneState)
initState(bossState)
initState(talkingState)
initState(trackerVisibility)
initState(clockState)
initState(calendarState)
initState(trackingState)
initState(zoomInState)
initState(zoomOutState)
initState(headerState)
initState(dayNightState)
initState(compartmentState)
initState(borderState)
initState(squareState)
initState(statusBar1State)
local function initState(state)
    state.pending = nil
    state.unavailable = false
    state.shown = nil
    state.frame = nil
end

-- Initialize all state tables
initState(menuState)
initState(bagsState)
initState(xpBarState)
initState(trackerHeaderState)
initState(questHeaderState)
initState(zoneState)
initState(bossState)
initState(talkingState)
initState(trackerVisibility)
initState(clockState)
initState(calendarState)
initState(trackingState)
initState(zoomInState)
initState(zoomOutState)
initState(headerState)
initState(dayNightState)
initState(compartmentState)
initState(borderState)
initState(squareState)
initState(statusBar1State)
Murgle.Interface = Interface

local menuState, bagsState, xpBarState = {}, {}, {}
local trackerHeaderState, questHeaderState = {}, {}
local zoneState = {}
local zoneEvents = { "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }
local bossState = {}
local bossEvents = { "BOSS_KILL", "ENCOUNTER_LOOT_RECEIVED" }
local talkingState = {}
local startupFrame

local function cancelUnusedStartupRetry()
    if not startupFrame then
        return
    end
    local settings = MurgleDB.interface
    if
        settings.hideXPBar ~= true
        and settings.hideMicroMenu ~= true
        and settings.hideBagBar ~= true
        and settings.objectiveTrackerHeaders ~= true
    then
        startupFrame:UnregisterEvent("PLAYER_ENTERING_WORLD")
        startupFrame = nil
    end
end

-- Remember visibility only when taking ownership, so repeated applies cannot
-- replace the original state with Murgle's own hidden state.
local function applyVisibility(frame, state, hide)
    if state.unavailable then
        return
    end
    if not hide and state.shown == nil then
        return
    end
    -- Restore the frame we hid even if its global or parent reference changes.
    frame = state.frame or frame
    if
        not frame
        or type(frame.IsShown) ~= "function"
        or type(frame.Hide) ~= "function"
        or type(frame.Show) ~= "function"
    then
        return
    end
    if hide then
        if state.shown == nil then
            state.shown = frame:IsShown()
            state.frame = frame
        end
        frame:Hide()
    elseif state.shown ~= nil then
        local shown = state.shown
        if shown then
            frame:Show()
        else
            frame:Hide()
        end
        state.shown, state.frame = nil, nil
    end
end

local function applyMicroMenu()
    menuState.pending = nil
    applyVisibility(MicroMenu, menuState, MurgleDB.interface.hideMicroMenu == true)
end

local function applyBagBar()
    bagsState.pending = nil
    applyVisibility(BagsBar, bagsState, MurgleDB.interface.hideBagBar == true)
end

local function makeDeferredVisibility(deferKey, dbKey, state, applyFn)
    return function()
        if state.unavailable then
            return
        end
        if MurgleDB.interface[dbKey] ~= true and state.shown == nil and not state.pending then
            return
        end
        state.pending = true
        Murgle.DeferUntilOutOfCombat(deferKey, applyFn)
    end
end

Interface.ApplyMicroMenu = makeDeferredVisibility("interface.microMenu", "hideMicroMenu", menuState, applyMicroMenu)
Interface.ApplyBagBar = makeDeferredVisibility("interface.bagBar", "hideBagBar", bagsState, applyBagBar)

local function applyXPBar()
    xpBarState.pending = nil
    local frame = xpBarState.frame or MainStatusTrackingBarContainer
    local hide = MurgleDB.interface.hideXPBar == true
    if hide and frame and type(frame.HookScript) == "function" and xpBarState.hooked ~= frame then
        frame:HookScript("OnShow", function(self)
            if MurgleDB.interface.hideXPBar == true and xpBarState.frame == self then
                xpBarState.shown = true
                Interface.ApplyXPBar()
            end
        end)
        xpBarState.hooked = frame
    end
    applyVisibility(frame, xpBarState, hide)
    if hide and GameTooltip and type(GameTooltip.GetOwner) == "function" and type(GameTooltip.Hide) == "function" then
        local owner = GameTooltip:GetOwner()
        if owner and (owner == frame or (type(owner.IsDescendantOf) == "function" and owner:IsDescendantOf(frame))) then
            GameTooltip:Hide()
        end
    end
end

function Interface.ApplyXPBar()
    cancelUnusedStartupRetry()
    if xpBarState.unavailable then
        return
    end
    if MurgleDB.interface.hideXPBar ~= true and xpBarState.shown == nil and not xpBarState.pending then
        return
    end
    xpBarState.pending = true
    Murgle.DeferUntilOutOfCombat("interface.xpBar", applyXPBar)
end

local function applyHeader(frame, state)
    state.pending = nil
    frame = state.frame or frame
    local hide = MurgleDB.interface.objectiveTrackerHeaders == true
    if frame and type(frame.IsProtected) == "function" and frame:IsProtected() then
        return
    end
    if hide and frame and type(frame.HookScript) == "function" and state.hooked ~= frame then
        -- Native tracker updates explicitly Show the root header. OnShow also
        -- covers sections revealed when their parent becomes visible at login.
        frame:HookScript("OnShow", function(self)
            if MurgleDB.interface.objectiveTrackerHeaders == true and state.frame == self then
                state.shown = true
                Interface.ApplyTrackerHeaders()
            end
        end)
        state.hooked = frame
    end
    applyVisibility(frame, state, hide)
end

local function applyTrackerHeader()
    applyHeader(ObjectiveTrackerFrame and ObjectiveTrackerFrame.Header, trackerHeaderState)
end

local function applyQuestHeader()
    applyHeader(QuestObjectiveTracker and QuestObjectiveTracker.Header, questHeaderState)
end

function Interface.ApplyTrackerHeaders()
    cancelUnusedStartupRetry()
    local hide = MurgleDB.interface.objectiveTrackerHeaders == true
    if
        not trackerHeaderState.unavailable and (hide or trackerHeaderState.shown ~= nil or trackerHeaderState.pending)
    then
        trackerHeaderState.pending = true
        Murgle.DeferUntilOutOfCombat("interface.trackerHeader", applyTrackerHeader)
    end
    if not questHeaderState.unavailable and (hide or questHeaderState.shown ~= nil or questHeaderState.pending) then
        questHeaderState.pending = true
        Murgle.DeferUntilOutOfCombat("interface.questHeader", applyQuestHeader)
    end
end

local function zoneFramesUsable(zone, subzone)
    return zone
        and subzone
        and type(zone.IsEventRegistered) == "function"
        and type(zone.RegisterEvent) == "function"
        and type(zone.UnregisterEvent) == "function"
        and type(zone.Hide) == "function"
        and type(subzone.Hide) == "function"
        and type(zone.IsProtected) == "function"
        and type(subzone.IsProtected) == "function"
        and not zone:IsProtected()
        and not subzone:IsProtected()
end

local function applyZoneText()
    zoneState.pending = nil
    local hide = MurgleDB.interface.hideZoneText == true
    if not hide and not zoneState.frame then
        return
    end
    local zone = zoneState.frame or ZoneTextFrame
    local subzone = zoneState.subzone or SubZoneTextFrame
    if not zoneFramesUsable(zone, subzone) then
        zoneState.unavailable = true
        return
    end
    if hide then
        if not zoneState.frame then
            zoneState.frame, zoneState.subzone = zone, subzone
            zoneState.events = {}
            for _, event in ipairs(zoneEvents) do
                if zone:IsEventRegistered(event) then
                    zoneState.events[event] = true
                    zone:UnregisterEvent(event)
                end
            end
        end
        zone:Hide()
        subzone:Hide()
    else
        for event in pairs(zoneState.events) do
            zone:RegisterEvent(event)
        end
        -- Resume future announcements without replaying stale transient text.
        zoneState.frame, zoneState.subzone, zoneState.events = nil, nil, nil
    end
end

function Interface.ApplyZoneText()
    if zoneState.unavailable then
        return
    end
    if MurgleDB.interface.hideZoneText ~= true and not zoneState.frame and not zoneState.pending then
        return
    end
    if not zoneFramesUsable(zoneState.frame or ZoneTextFrame, zoneState.subzone or SubZoneTextFrame) then
        zoneState.unavailable = true
        return
    end
    zoneState.pending = true
    Murgle.DeferUntilOutOfCombat("interface.zoneText", applyZoneText)
end

local function bossFrameUsable(frame)
    return frame
        and type(frame.IsProtected) == "function"
        and not frame:IsProtected()
        and type(frame.IsEventRegistered) == "function"
        and type(frame.RegisterEvent) == "function"
        and type(frame.UnregisterEvent) == "function"
        and type(frame.StopBanner) == "function"
end

local function applyBossBanner()
    bossState.pending = nil
    if MurgleDB.interface.hideBossBanner ~= true then
        if bossState.frame and bossFrameUsable(bossState.frame) then
            for event in pairs(bossState.events) do
                bossState.frame:RegisterEvent(event)
            end
            bossState.frame, bossState.events = nil, nil
        end
        return
    end
    if bossState.frame then
        return
    end
    local frame = BossBanner
    if
        not bossFrameUsable(frame)
        or type(TopBannerMgr) ~= "table"
        or type(TopBannerQueue) ~= "table"
        or type(TopBannerManager_BannerFinished) ~= "function"
    then
        bossState.unavailable = true
        return
    end
    local current = TopBannerMgr.currentBanner
    if current ~= nil and (type(current) ~= "table" or not current.frame) then
        bossState.unavailable = true
        return
    end
    for _, entry in ipairs(TopBannerQueue) do
        if type(entry) ~= "table" or not entry.frame then
            bossState.unavailable = true
            return
        end
        if entry.frame ~= frame then
            local kind = type(entry.frame)
            if (kind ~= "table" and kind ~= "userdata") or type(entry.frame.PlayBanner) ~= "function" then
                bossState.unavailable = true
                return
            end
        end
    end
    bossState.frame, bossState.events = frame, {}
    for _, event in ipairs(bossEvents) do
        if frame:IsEventRegistered(event) then
            bossState.events[event] = true
            frame:UnregisterEvent(event)
        end
    end
    -- Remove only this banner before advancing the shared manager's current item.
    for index = #TopBannerQueue, 1, -1 do
        if TopBannerQueue[index].frame == frame then
            table.remove(TopBannerQueue, index)
        end
    end
    if current and current.frame == frame then
        frame:StopBanner()
        TopBannerManager_BannerFinished()
    end
end

function Interface.ApplyBossBanner()
    if bossState.unavailable then
        return
    end
    if MurgleDB.interface.hideBossBanner ~= true and not bossState.frame and not bossState.pending then
        return
    end
    if not bossState.frame and not bossFrameUsable(BossBanner) then
        bossState.unavailable = true
        return
    end
    bossState.pending = true
    Murgle.DeferUntilOutOfCombat("interface.bossBanner", applyBossBanner)
end

local function talkingFrameUsable(frame)
    return frame
        and type(frame.IsProtected) == "function"
        and not frame:IsProtected()
        and type(frame.IsEventRegistered) == "function"
        and type(frame.RegisterEvent) == "function"
        and type(frame.UnregisterEvent) == "function"
        and type(frame.CloseImmediately) == "function"
end

local function applyTalkingHead()
    talkingState.pending = nil
    local hide = MurgleDB.interface.hideTalkingHead == true
    if not hide and not talkingState.frame then
        return
    end
    local frame = talkingState.frame or TalkingHeadFrame
    if not talkingFrameUsable(frame) then
        talkingState.unavailable = true
        return
    end
    if hide then
        if talkingState.frame then
            return
        end
        talkingState.frame = frame
        talkingState.registered = frame:IsEventRegistered("TALKINGHEAD_REQUESTED")
        if talkingState.registered then
            frame:UnregisterEvent("TALKINGHEAD_REQUESTED")
        end
        -- Let native cleanup cancel active voice/timers; leave idle Edit Mode alone.
        if frame.isPlaying == true then
            frame:CloseImmediately()
        end
    else
        if talkingState.registered then
            frame:RegisterEvent("TALKINGHEAD_REQUESTED")
        end
        talkingState.frame, talkingState.registered = nil, nil
    end
end

function Interface.ApplyTalkingHead()
    if talkingState.unavailable then
        return
    end
    if MurgleDB.interface.hideTalkingHead ~= true and not talkingState.frame and not talkingState.pending then
        return
    end
    if not talkingFrameUsable(talkingState.frame or TalkingHeadFrame) then
        talkingState.unavailable = true
        return
    end
    talkingState.pending = true
    Murgle.DeferUntilOutOfCombat("interface.talkingHead", applyTalkingHead)
end

local xpHidden = false
local xpStates

local function xpAlpha(region, value, state)
    state.changing = true
    region:SetAlpha(value)
    state.changing = nil
end

local function updateXPDividers(state, hidden)
    local pool = state.container.HorizontalDividersPool
    if hidden and pool and type(pool.EnumerateActive) == "function" then
        for divider in pool:EnumerateActive() do
            local texture = divider.BarDividerTexture
            if texture and type(texture.GetAlpha) == "function" and type(texture.SetAlpha) == "function" then
                if state.dividers[texture] == nil then
                    state.dividers[texture] = texture:GetAlpha()
                end
                texture:SetAlpha(0)
            end
        end
    else
        for texture, alpha in pairs(state.dividers) do
            texture:SetAlpha(alpha)
            state.dividers[texture] = nil
        end
    end
end

local function updateXP(state)
    local bar, container = state.bar, state.container
    if bar:IsProtected() or container:IsProtected() or state.tick:IsProtected() then
        return
    end
    local hidden = xpHidden
    xpAlpha(bar, hidden and 0 or state.alpha, state)
    xpAlpha(state.border, hidden and container.shownBarIndex == state.index and 0 or state.borderAlpha, state)
    updateXPDividers(state, hidden and container.shownBarIndex == state.index)
    -- Hidden XP must not retain an invisible tooltip target.
    if hidden then
        bar:EnableMouse(false)
        state.tick:EnableMouse(false)
        if GameTooltip and type(GameTooltip.GetOwner) == "function" and type(GameTooltip.Hide) == "function" then
            local owner = GameTooltip:GetOwner()
            if owner == bar or owner == state.tick then
                GameTooltip:Hide()
            end
        end
    else
        bar:EnableMouse(state.mouse)
        state.tick:EnableMouse(state.tickMouse)
    end
end

local function updateAllXP()
    for _, state in ipairs(xpStates) do
        updateXP(state)
    end
end

local function xpContainerUsable(container, index)
    local bar = container and type(container.bars) == "table" and container.bars[index]
    local border = container and container.BarFrameTexture
    local tick = bar and bar.ExhaustionTick
    return bar
        and bar.isExpBar == true
        and tick
        and type(tick.IsProtected) == "function"
        and not tick:IsProtected()
        and type(tick.IsMouseEnabled) == "function"
        and type(tick.EnableMouse) == "function"
        and border
        and type(container.IsProtected) == "function"
        and not container:IsProtected()
        and type(container.ApplyPendingBarToShow) == "function"
        and type(bar.IsProtected) == "function"
        and not bar:IsProtected()
        and type(bar.GetAlpha) == "function"
        and type(bar.SetAlpha) == "function"
        and type(bar.IsMouseEnabled) == "function"
        and type(bar.EnableMouse) == "function"
        and type(border.GetAlpha) == "function"
        and type(border.SetAlpha) == "function"
end

local function hookXP(container, index)
    local bar = container.bars[index]
    local state = {
        container = container,
        bar = bar,
        index = index,
        border = container.BarFrameTexture,
        tick = bar.ExhaustionTick,
        dividers = {},
    }
    hooksecurefunc(bar, "SetAlpha", function(_, value)
        if not xpHidden or state.changing then
            return
        end
        state.alpha = value
        updateXP(state)
    end)
    hooksecurefunc(state.border, "SetAlpha", function(_, value)
        if not xpHidden or state.changing then
            return
        end
        state.borderAlpha = value
        updateXP(state)
    end)
    hooksecurefunc(container, "ApplyPendingBarToShow", function()
        if not xpHidden then
            return
        end
        updateXP(state)
    end)
    if type(container.UpdateDividers) == "function" then
        hooksecurefunc(container, "UpdateDividers", function()
            if xpHidden then
                updateXP(state)
            end
        end)
    end
    return state
end

function Interface.ApplyXP()
    cancelUnusedStartupRetry()
    local hidden = MurgleDB.interface.hideXP == true
    if not hidden and not xpHidden then
        return
    end
    if not xpStates then
        local index = StatusTrackingBarInfo
            and StatusTrackingBarInfo.BarsEnum
            and StatusTrackingBarInfo.BarsEnum.Experience
        if
            type(index) ~= "number"
            or type(hooksecurefunc) ~= "function"
            or type(InCombatLockdown) ~= "function"
            or not xpContainerUsable(MainStatusTrackingBarContainer, index)
            or not xpContainerUsable(SecondaryStatusTrackingBarContainer, index)
        then
            return
        end
        -- Both containers own separate XP children; never hide the shared containers.
        xpStates = {
            hookXP(MainStatusTrackingBarContainer, index),
            hookXP(SecondaryStatusTrackingBarContainer, index),
        }
    end
    for _, state in ipairs(xpStates) do
        if not xpHidden then
            state.alpha = state.bar:GetAlpha()
            state.borderAlpha = state.border:GetAlpha()
            state.mouse = state.bar:IsMouseEnabled()
            state.tickMouse = state.tick:IsMouseEnabled()
        end
    end
    xpHidden = hidden
    updateAllXP()
end

local trackerVisibility = { mode = "always" }
local trackerEvents

local function updateTrackerVisibility()
    local state = trackerVisibility
    if not state.active then
        return
    end
    local frame = state.frame
    if frame:IsProtected() and InCombatLockdown() then
        Murgle.DeferUntilOutOfCombat("interface.trackerVisibility", updateTrackerVisibility)
        return
    end
    local combat = InCombatLockdown()
    local allowed = state.mode == "always" or state.mode == "ooc" and not combat
    state.changing = true
    if allowed and state.nativeShown then
        frame:Show()
    else
        frame:Hide()
    end
    state.changing = nil
    if state.mode == "always" then
        state.active = false
    end
end

function Interface.ApplyTrackerVisibility()
    local state = trackerVisibility
    local mode = MurgleDB.interface.objectiveTrackerVisibility
    if mode ~= "ooc" and mode ~= "hidden" then
        mode = "always"
    end
    state.mode = mode
    if trackerEvents and mode ~= "ooc" then
        trackerEvents:UnregisterEvent("PLAYER_REGEN_DISABLED")
        trackerEvents:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end
    if not state.active then
        if mode == "always" then
            return
        end
        local frame = ObjectiveTrackerFrame
        if
            not frame
            or type(frame.IsProtected) ~= "function"
            or frame:IsProtected()
            or type(frame.IsShown) ~= "function"
            or type(frame.Show) ~= "function"
            or type(frame.Hide) ~= "function"
            or type(hooksecurefunc) ~= "function"
            or type(InCombatLockdown) ~= "function"
        then
            return
        end
        state.frame, state.nativeShown, state.active = frame, frame:IsShown(), true
        if state.hooked ~= frame then
            -- Track native intent even when our own Hide already made it invisible.
            hooksecurefunc(frame, "Show", function()
                if not state.active or state.changing or state.frame ~= frame then
                    return
                end
                state.nativeShown = true
                updateTrackerVisibility()
            end)
            hooksecurefunc(frame, "Hide", function()
                if not state.active or state.changing or state.frame ~= frame then
                    return
                end
                state.nativeShown = false
            end)
            state.hooked = frame
        end
    end
    if mode == "ooc" then
        if not trackerEvents then
            trackerEvents = CreateFrame("Frame")
            trackerEvents:SetScript("OnEvent", updateTrackerVisibility)
        end
        trackerEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
        trackerEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
    updateTrackerVisibility()
end

-- Native CVar metadata is checked only on settings/startup actions. A changed
-- default or non-writable client fails closed rather than guessing compatibility.
function Interface.GetSpellQueueWindow()
    if not C_CVar or type(C_CVar.GetCVarInfo) ~= "function" or type(C_CVar.SetCVar) ~= "function" then
        return nil
    end
    local value, default, _, _, locked, secure, readOnly = C_CVar.GetCVarInfo("SpellQueueWindow")
    value = tonumber(value)
    if
        tonumber(default) ~= 400
        or not value
        or value ~= value
        or value < 0
        or value == math.huge
        or locked ~= false
        or secure ~= false
        or readOnly ~= false
    then
        return nil
    end
    return value
end

function Interface.SetSpellQueueWindow(value)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        return
    end
    local current = Interface.GetSpellQueueWindow()
    if not current then
        return
    end
    value = math.max(0, math.min(400, math.floor(value / 10 + 0.5) * 10))
    if current ~= value and not C_CVar.SetCVar("SpellQueueWindow", tostring(value)) then
        return
    end
    MurgleDB.interface.spellQueueWindow = value
end

-- Native PerformanceBar.lua reads world latency as GetNetStats' fourth return.
-- Sample only on an explicit click; zero/missing latency is not a usable sample.
function Interface.AutoDetectSpellQueueWindow()
    if type(GetNetStats) ~= "function" then
        return
    end
    local _, _, _, latency = GetNetStats()
    if type(latency) ~= "number" or latency ~= latency or latency <= 0 or latency == math.huge then
        return
    end
    Interface.SetSpellQueueWindow(latency + 150)
end

local function applyStatusBar1()
    statusBar1State.pending = nil
    local hide = MurgleDB.interface.hideStatusBar1 == true
    local frame = statusBar1State.frame or MainStatusTrackingBarContainer
    if hide and frame and not statusBar1State.hooked and type(frame.HookScript) == "function" then
        statusBar1State.hooked = true
        frame:HookScript("OnShow", function(self)
            if MurgleDB.interface.hideStatusBar1 == true then
                self:Hide()
            end
        end)
    end
    applyVisibility(MainStatusTrackingBarContainer, statusBar1State, hide)
end

Interface.ApplyStatusBar1 =
    makeDeferredVisibility("interface.statusBar1", "hideStatusBar1", statusBar1State, applyStatusBar1)

local function readCVar(name)
    if C_CVar and type(C_CVar.GetCVar) == "function" then
        return C_CVar.GetCVar(name)
    end
    if type(GetCVar) == "function" then
        return GetCVar(name)
    end
    return nil
end

local function defaultCVar(name)
    if C_CVar and type(C_CVar.GetCVarDefault) == "function" then
        return C_CVar.GetCVarDefault(name)
    end
    if type(GetCVarDefault) == "function" then
        return GetCVarDefault(name)
    end
    return nil
end

local function writeCVar(name, value)
    if C_CVar and type(C_CVar.SetCVar) == "function" then
        return C_CVar.SetCVar(name, tostring(value))
    end
    if type(SetCVar) == "function" then
        return SetCVar(name, tostring(value))
    end
    return false
end

local cvarToggles = {
    { key = "maxCameraZoom", cvar = "cameraDistanceMaxZoomFactor", value = "2.6" },
    { key = "instantQuestText", cvar = "instantQuestText", value = "1" },
    { key = "disableTutorials", cvar = "showTutorials", value = "0" },
    { key = "maxNameplateDistance", cvar = "nameplateMaxDistance", value = "41" },
}
local cvarPrior = {}

local graphicsSpecs = {
    {
        key = "groundClutter",
        levels = {
            [1] = { groundEffectDensity = "16" },
            [2] = { groundEffectDensity = "128" },
            [3] = { groundEffectDensity = "256" },
        },
        cvars = { "groundEffectDensity" },
    },
    {
        key = "drawDistance",
        levels = {
            [1] = { farclip = "1500", graphicsViewDistance = "3" },
            [2] = { farclip = "3000", graphicsViewDistance = "6" },
            [3] = { farclip = "5000", graphicsViewDistance = "9" },
        },
        cvars = { "farclip", "graphicsViewDistance" },
    },
    {
        key = "smallObjects",
        levels = {
            [1] = { lodObjectCullSize = "25", lodObjectFadeScale = "80" },
            [2] = { lodObjectCullSize = "15", lodObjectFadeScale = "140" },
            [3] = { lodObjectCullSize = "8", lodObjectFadeScale = "200" },
        },
        cvars = { "lodObjectCullSize", "lodObjectFadeScale" },
    },
    {
        key = "waterReflections",
        levels = {
            [1] = { reflectionMode = "1" },
            [2] = { reflectionMode = "2" },
            [3] = { reflectionMode = "3" },
        },
        cvars = { "reflectionMode" },
    },
    {
        key = "weatherDensity",
        levels = {
            [1] = { weatherDensity = "0" },
            [2] = { weatherDensity = "1" },
            [3] = { weatherDensity = "3" },
        },
        cvars = { "weatherDensity" },
    },
    {
        key = "shadowsLighting",
        levels = {
            [1] = { shadowTextureSize = "1024", shadowSoft = "0", shadowNumCascades = "1", secondaryLighting = "0" },
            [2] = { shadowTextureSize = "2048", shadowSoft = "1", shadowNumCascades = "2", secondaryLighting = "1" },
            [3] = { shadowTextureSize = "4096", shadowSoft = "1", shadowNumCascades = "4", secondaryLighting = "2" },
        },
        cvars = { "shadowTextureSize", "shadowSoft", "shadowNumCascades", "secondaryLighting" },
    },
    {
        key = "particlesPhysics",
        levels = {
            [1] = { particleDensity = "25", particleDetail = "1", graphicsParticleDensity = "1", physicsLevel = "0" },
            [2] = { particleDensity = "60", particleDetail = "2", graphicsParticleDensity = "3", physicsLevel = "1" },
            [3] = { particleDensity = "100", particleDetail = "3", graphicsParticleDensity = "5", physicsLevel = "2" },
        },
        cvars = { "particleDensity", "particleDetail", "graphicsParticleDensity", "physicsLevel" },
    },
    {
        key = "sharpen",
        levels = { [1] = { ResampleAlwaysSharpen = "1" } },
        cvars = { "ResampleAlwaysSharpen" },
    },
    {
        key = "disableFfxGlow",
        levels = { [1] = { ffxGlow = "0" } },
        cvars = { "ffxGlow" },
    },
    {
        key = "fastWorldPreload",
        levels = { [1] = { worldPreloadNonCritical = "0" } },
        cvars = { "worldPreloadNonCritical" },
    },
    {
        key = "lowFrameLatency",
        levels = { [1] = { gxMaxFrameLatency = "1" } },
        cvars = { "gxMaxFrameLatency" },
    },
}

local function restoreCVarDefault(name)
    local value = defaultCVar(name)
    if value == nil then
        value = cvarPrior[name]
    end
    if value ~= nil then
        writeCVar(name, value)
    end
    cvarPrior[name] = nil
end

function Interface.GetCameraZoomSpeed()
    local value = tonumber(readCVar("cameraZoomSpeed"))
    if not value or value ~= value or value == math.huge or value == -math.huge then
        return nil
    end
    return math.floor(math.max(1, math.min(50, value)) + 0.5)
end

function Interface.SetCameraZoomSpeed(value)
    local speed = tonumber(value)
    if not speed or speed ~= speed or speed == math.huge or speed == -math.huge then
        return
    end
    speed = math.floor(math.max(1, math.min(50, speed)) + 0.5)
    MurgleDB.interface.cameraZoomSpeed = speed
    writeCVar("cameraZoomSpeed", speed)
end

function Interface.ApplyGraphics(explicitKey)
    if not MurgleDB or type(MurgleDB.graphics) ~= "table" then
        return
    end
    for _, spec in ipairs(graphicsSpecs) do
        local raw = MurgleDB.graphics[spec.key]
        local level = raw == true and 1 or (type(raw) == "number" and math.floor(raw + 0.5) or 0)
        local map = level > 0 and spec.levels[level] or nil
        if map then
            for cvar, target in pairs(map) do
                if cvarPrior[cvar] == nil then
                    cvarPrior[cvar] = readCVar(cvar)
                end
                if readCVar(cvar) ~= target then
                    writeCVar(cvar, target)
                end
            end
        elseif explicitKey == spec.key then
            for _, cvar in ipairs(spec.cvars) do
                restoreCVarDefault(cvar)
            end
        elseif explicitKey == nil then
            for _, cvar in ipairs(spec.cvars) do
                if cvarPrior[cvar] ~= nil then
                    restoreCVarDefault(cvar)
                end
            end
        end
    end
end

function Interface.ResetGraphicsCVars()
    if not MurgleDB or type(MurgleDB.graphics) ~= "table" then
        return
    end
    for _, spec in ipairs(graphicsSpecs) do
        MurgleDB.graphics[spec.key] = type(Murgle.DEFAULTS.graphics[spec.key]) == "number" and 0 or false
        for _, cvar in ipairs(spec.cvars) do
            restoreCVarDefault(cvar)
        end
    end
end

function Interface.ApplyCVars()
    for _, entry in ipairs(cvarToggles) do
        local enabled = MurgleDB.interface[entry.key] == true
        if enabled then
            if cvarPrior[entry.cvar] == nil then
                cvarPrior[entry.cvar] = readCVar(entry.cvar)
            end
            if readCVar(entry.cvar) ~= entry.value then
                writeCVar(entry.cvar, entry.value)
            end
        elseif cvarPrior[entry.cvar] ~= nil then
            writeCVar(entry.cvar, cvarPrior[entry.cvar])
            cvarPrior[entry.cvar] = nil
        end
    end
end

function Interface.ApplyAll()
    Interface.ApplyMicroMenu()
    Interface.ApplyBagBar()
    Interface.ApplyStatusBar1()
    Interface.ApplyTrackerHeaders()
    Interface.ApplyZoneText()
    Interface.ApplyBossBanner()
    Interface.ApplyTalkingHead()
    Interface.ApplyXP()
    Interface.ApplyTrackerVisibility()
    Interface.ApplyCVars()
    Interface.ApplyGraphics()
end

function Interface.Initialize()
    Interface.ApplyAll()
    if MurgleDB.interface.spellQueueWindow ~= nil then
        Interface.SetSpellQueueWindow(MurgleDB.interface.spellQueueWindow)
    end
    if MurgleDB.interface.cameraZoomSpeed ~= nil then
        Interface.SetCameraZoomSpeed(MurgleDB.interface.cameraZoomSpeed)
    end
    -- Addon startup precedes some native UI initialization. Retry once at login;
    -- explicit setting changes may also retry. Never permanently latch absence.
    local needsXP = MurgleDB.interface.hideXP == true
    if
        needsXP
        or MurgleDB.interface.hideStatusBar1 == true
        or MurgleDB.interface.hideMicroMenu
        or MurgleDB.interface.hideBagBar
        or MurgleDB.interface.objectiveTrackerHeaders == true
    then
        startupFrame = CreateFrame("Frame")
        startupFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        startupFrame:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            startupFrame = nil
            Interface.ApplyTrackerHeaders()
            Interface.ApplyMicroMenu()
            Interface.ApplyBagBar()
            Interface.ApplyStatusBar1()
            Interface.ApplyXP()
        end)
    end
end
