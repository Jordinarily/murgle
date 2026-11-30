local _, Murgle = ...
local Frames = {}
Murgle.Frames = Frames

local hiddenName, hiddenNameAlpha
local playerFrameHidden, playerFramePriorAlpha

local function applyPlayerName()
    local hide = MurgleDB.frames and MurgleDB.frames.hidePlayerName == true
    if not hide and not hiddenName then
        return
    end
    if type(InCombatLockdown) == "function" and InCombatLockdown() then
        Murgle.DeferUntilOutOfCombat("frames.playerName", applyPlayerName)
        return
    end
    if hide and not hiddenName then
        if PlayerName and type(PlayerName.GetAlpha) == "function" and type(PlayerName.SetAlpha) == "function" then
            hiddenName, hiddenNameAlpha = PlayerName, PlayerName:GetAlpha()
            hiddenName:SetAlpha(0)
        end
    elseif not hide and hiddenName then
        hiddenName:SetAlpha(hiddenNameAlpha or 1)
        hiddenName, hiddenNameAlpha = nil, nil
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

function Frames.ApplyPlayerName()
    applyPlayerName()
end

function Frames.ApplyPlayerFrame()
    applyPlayerFrame()
end

function Frames.ApplyAll()
    Frames.ApplyPlayerName()
    Frames.ApplyPlayerFrame()
end

function Frames.Initialize()
    Frames.ApplyAll()
end
