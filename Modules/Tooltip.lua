local _, Murgle = ...
local Tooltip = {}
Murgle.Tooltip = Tooltip

local cursorHooked
local anchoredOwner
local anchors = { left = "ANCHOR_CURSOR_LEFT", right = "ANCHOR_CURSOR_RIGHT", cursor = "ANCHOR_CURSOR" }

local function cursorUsable()
    return GameTooltip
        and type(GameTooltip.SetOwner) == "function"
        and type(GameTooltip.GetOwner) == "function"
        and type(GameTooltip.GetAnchorType) == "function"
        and type(GameTooltip_SetDefaultAnchor) == "function"
        and type(hooksecurefunc) == "function"
end

local function applyCursor(tooltip, parent)
    if MurgleDB.tooltip.cursorAnchor ~= true or tooltip ~= GameTooltip then
        return
    end
    anchoredOwner = parent
    tooltip:SetOwner(parent, anchors[MurgleDB.tooltip.anchor] or anchors.right)
end

function Tooltip.ApplyCursorAnchor()
    if not cursorUsable() then
        return
    end
    if MurgleDB.tooltip.cursorAnchor == true then
        if not cursorHooked then
            hooksecurefunc("GameTooltip_SetDefaultAnchor", applyCursor)
            cursorHooked = true
        end
        if
            anchoredOwner
            and GameTooltip:GetOwner() == anchoredOwner
            and (
                GameTooltip:GetAnchorType() == "ANCHOR_CURSOR"
                or GameTooltip:GetAnchorType() == "ANCHOR_CURSOR_RIGHT"
                or GameTooltip:GetAnchorType() == "ANCHOR_CURSOR_LEFT"
            )
        then
            applyCursor(GameTooltip, anchoredOwner)
        end
    elseif anchoredOwner then
        if
            GameTooltip:GetOwner() == anchoredOwner
            and (
                GameTooltip:GetAnchorType() == "ANCHOR_CURSOR"
                or GameTooltip:GetAnchorType() == "ANCHOR_CURSOR_RIGHT"
                or GameTooltip:GetAnchorType() == "ANCHOR_CURSOR_LEFT"
            )
        then
            GameTooltip_SetDefaultAnchor(GameTooltip, anchoredOwner)
        end
        anchoredOwner = nil
    end
end

function Tooltip.SetAnchor(anchor)
    if not anchors[anchor] then
        return
    end
    MurgleDB.tooltip.anchor = anchor
    Tooltip.ApplyCursorAnchor()
end

function Tooltip.ApplyAll()
    Tooltip.ApplyCursorAnchor()
end

function Tooltip.Initialize()
    Tooltip.ApplyAll()
end
