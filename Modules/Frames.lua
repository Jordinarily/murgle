local _, Murgle = ...
local Frames = {}
Murgle.Frames = Frames

local regionStates = {
    hidePlayerName = { frames = {} },
    hidePortraitDamage = { frames = {} },
    hidePlayerBadges = { frames = {} },
}
local regionHooked = {}
local playerFrameHidden, playerFramePriorAlpha
local actionBarState = { Name = {}, HotKey = {} }
local actionLoginFrame, regionRetryFrame

local function resolveRegion(path)
    local cur = _G
    for segment in string.gmatch(path, "[^%.]+") do
        if type(cur) ~= "table" then
            return nil
        end
        cur = cur[segment]
    end
    return cur
end

local ACTION_BAR_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
}

local function applyAlphaGroup(dbKey, deferKey, paths)
    local state = regionStates[dbKey]
    local hide = MurgleDB.frames and MurgleDB.frames[dbKey] == true
    if not hide and next(state.frames) == nil then
        return
    end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        Murgle.DeferUntilOutOfCombat(deferKey, function()
            applyAlphaGroup(dbKey, deferKey, paths)
        end)
        return
    end
    if hide then
        for _, path in ipairs(paths) do
            local region = resolveRegion(path)
            if
                region
                and type(region.GetAlpha) == "function"
                and type(region.SetAlpha) == "function"
                and (type(region.IsProtected) ~= "function" or not region:IsProtected())
            then
                if state.frames[region] == nil then
                    state.frames[region] = region:GetAlpha()
                end
                if not regionHooked[region] then
                    regionHooked[region] = true
                    local function enforce()
                        if MurgleDB.frames and MurgleDB.frames[dbKey] == true then
                            region:SetAlpha(0)
                        end
                    end
                    if type(region.HookScript) == "function" then
                        region:HookScript("OnShow", enforce)
                    end
                    if type(hooksecurefunc) == "function" and type(region.Show) == "function" then
                        hooksecurefunc(region, "Show", enforce)
                    end
                end
                region:SetAlpha(0)
            end
        end
    else
        for region, priorAlpha in pairs(state.frames) do
            if type(region.SetAlpha) == "function" then
                region:SetAlpha(priorAlpha or 1)
            end
            state.frames[region] = nil
        end
    end
end

local function applyPlayerFrame()
    local hide = MurgleDB.frames and MurgleDB.frames.hidePlayerFrame == true
    if not hide and not playerFrameHidden then
        return
    end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        Murgle.DeferUntilOutOfCombat("frames.playerFrame", applyPlayerFrame)
        return
    end
    if not PlayerFrame or type(PlayerFrame.SetAlpha) ~= "function" or type(PlayerFrame.GetAlpha) ~= "function" then
        return
    end
    if hide and not playerFrameHidden then
        playerFramePriorAlpha = PlayerFrame:GetAlpha()
        PlayerFrame:SetAlpha(0)
        if type(PlayerFrame.EnableMouse) == "function" then
            PlayerFrame:EnableMouse(false)
        end
        playerFrameHidden = true
    elseif not hide and playerFrameHidden then
        PlayerFrame:SetAlpha(playerFramePriorAlpha or 1)
        if type(PlayerFrame.EnableMouse) == "function" then
            PlayerFrame:EnableMouse(true)
        end
        playerFrameHidden = nil
        playerFramePriorAlpha = nil
    end
end

local function applyActionRegion(suffix, hide)
    local saved = actionBarState[suffix]
    if not hide and next(saved) == nil then
        return
    end
    for _, prefix in ipairs(ACTION_BAR_PREFIXES) do
        for index = 1, 12 do
            local btnName = prefix .. index
            local button = _G[btnName]
            local region = _G[btnName .. suffix] or (button and button[suffix])
            if region then
                if hide then
                    if type(region.SetAlpha) == "function" then
                        if saved[region] == nil and type(region.GetAlpha) == "function" then
                            saved[region] = region:GetAlpha()
                        end
                        region:SetAlpha(0)
                    elseif type(region.Hide) == "function" then
                        if saved[region] == nil and type(region.IsShown) == "function" then
                            saved[region] = region:IsShown()
                        end
                        region:Hide()
                    end
                elseif saved[region] ~= nil then
                    if type(region.SetAlpha) == "function" and type(saved[region]) == "number" then
                        region:SetAlpha(saved[region])
                    elseif type(region.Show) == "function" and saved[region] == true then
                        region:Show()
                    end
                    saved[region] = nil
                end
            end
        end
    end
end

function Frames.ApplyPlayerName()
    applyAlphaGroup("hidePlayerName", "frames.playerName", { "PlayerName" })
end

function Frames.ApplyPlayerFrame()
    applyPlayerFrame()
end

function Frames.ApplyPortraitDamage()
    applyAlphaGroup("hidePortraitDamage", "frames.portraitDamage", {
        "PlayerHitIndicator",
        "PetHitIndicator",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator.HitText",
        "PetFrame.HitIndicator",
    })
end

function Frames.ApplyPlayerBadges()
    applyAlphaGroup("hidePlayerBadges", "frames.playerBadges", {
        "PlayerRestIcon",
        "PlayerRestGlow",
        "PlayerAttackIcon",
        "PlayerAttackGlow",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.PlayerRestLoop",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.RestIcon",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.AttackIcon",
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.StatusTexture",
    })
end

local function syncActionBarEvents()
    local frames = MurgleDB and MurgleDB.frames
    local active = frames and (frames.hideMacroNames == true or frames.hideHotkeyText == true)
    if active then
        if not actionLoginFrame and type(CreateFrame) == "function" then
            actionLoginFrame = CreateFrame("Frame")
            actionLoginFrame:SetScript("OnEvent", function(self, event)
                if event == "PLAYER_LOGIN" then
                    self:UnregisterEvent("PLAYER_LOGIN")
                end
                Frames.ApplyActionBarText()
            end)
            actionLoginFrame:RegisterEvent("PLAYER_LOGIN")
        end
        if actionLoginFrame then
            actionLoginFrame:RegisterEvent("UPDATE_BINDINGS")
        end
    elseif actionLoginFrame then
        actionLoginFrame:UnregisterEvent("PLAYER_LOGIN")
        actionLoginFrame:UnregisterEvent("UPDATE_BINDINGS")
    end
end

function Frames.ApplyActionBarText()
    local frames = MurgleDB and MurgleDB.frames
    applyActionRegion("Name", frames and frames.hideMacroNames == true)
    applyActionRegion("HotKey", frames and frames.hideHotkeyText == true)
    syncActionBarEvents()
end

function Frames.ApplyAll()
    Frames.ApplyPlayerName()
    Frames.ApplyPlayerFrame()
    Frames.ApplyPortraitDamage()
    Frames.ApplyPlayerBadges()
    Frames.ApplyActionBarText()
end

function Frames.Initialize()
    Frames.ApplyAll()
    local frames = MurgleDB and MurgleDB.frames
    if
        frames
        and (frames.hidePortraitDamage == true or frames.hidePlayerBadges == true)
        and not regionRetryFrame
        and type(CreateFrame) == "function"
    then
        regionRetryFrame = CreateFrame("Frame")
        regionRetryFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        regionRetryFrame:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            Frames.ApplyPortraitDamage()
            Frames.ApplyPlayerBadges()
        end)
    end
end
