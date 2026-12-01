local H = dofile("tests/helpers.lua")

local function withTooltip(fn)
    local state = { hooks = 0, frames = {}, combat = false }
    local tip = H.newVisibilityFrame(false)
    tip.owner, tip.anchor, tip.kind = {}, "ANCHOR_NONE", 1
    function tip:SetOwner(owner, anchor, x, y)
        self.owner, self.anchor, self.x, self.y = owner, anchor, x, y
    end
    function tip:GetOwner()
        return self.owner
    end
    function tip:GetAnchorType()
        return self.anchor
    end
    function tip:IsTooltipType(kind)
        return self.kind == kind
    end
    H.withGlobals({
        MurgleDB = {
            tooltip = { cursorAnchor = false },
        },
        GameTooltip = tip,
        UIParent = {},
        Enum = {
            TooltipDataType = { Unit = 1 },
        },
        GameTooltip_SetDefaultAnchor = function(frame, parent)
            frame:SetOwner(parent, "ANCHOR_NONE")
        end,
        InCombatLockdown = function()
            return state.combat
        end,
        CreateFrame = function()
            local frame = H.newEventFrame()
            state.frames[#state.frames + 1] = frame
            return frame
        end,
        hooksecurefunc = function(object, method, callback)
            state.hooks = state.hooks + 1
            if type(object) == "string" then
                local name, hook = object, method
                local original = _G[name]
                _G[name] = function(...)
                    original(...)
                    hook(...)
                end
            else
                local original = object[method]
                object[method] = function(self, ...)
                    original(self, ...)
                    callback(self, ...)
                end
            end
        end,
    }, function()
        local M = {}
        H.loadAddonFile("Modules/Tooltip.lua", M)
        fn(M.Tooltip, tip, state)
    end)
end

test("disabled tooltip features install no hooks or events", function()
    withTooltip(function(T, tip, state)
        T.Initialize()
        eq(state.hooks, 0)
        eq(#state.frames, 0)
        eq(tip.changes, 0)
    end)
end)

test("cursor anchor preserves native owner and restores default anchor on disable", function()
    withTooltip(function(T, tip, state)
        MurgleDB.tooltip.cursorAnchor = true
        T.ApplyCursorAnchor()
        local owner = {}
        GameTooltip_SetDefaultAnchor(tip, owner)
        eq(tip.owner, owner)
        eq(tip.anchor, "ANCHOR_CURSOR_RIGHT")
        eq(tip.x, nil)
        T.ApplyCursorAnchor()
        eq(state.hooks, 1)
        MurgleDB.tooltip.cursorAnchor = false
        T.ApplyCursorAnchor()
        eq(tip.anchor, "ANCHOR_NONE")
        GameTooltip_SetDefaultAnchor(tip, owner)
        eq(tip.anchor, "ANCHOR_NONE")
    end)
end)

test("cursor choices use native anchors and reject unknown choices", function()
    withTooltip(function(T, tip)
        MurgleDB.tooltip.cursorAnchor = true
        T.SetAnchor("right")
        GameTooltip_SetDefaultAnchor(tip, UIParent)
        eq(tip.anchor, "ANCHOR_CURSOR_RIGHT")
        eq(tip.x, nil)
        T.SetAnchor("left")
        eq(tip.anchor, "ANCHOR_CURSOR_LEFT")
        T.SetAnchor("cursor")
        eq(tip.anchor, "ANCHOR_CURSOR")
        T.SetAnchor("invalid")
        eq(MurgleDB.tooltip.anchor, "cursor")
        MurgleDB.tooltip.cursorAnchor = false
        T.ApplyCursorAnchor()
        eq(tip.anchor, "ANCHOR_NONE")
    end)
end)

test("cursor disable does not disturb a tooltip reowned by another caller", function()
    withTooltip(function(T, tip)
        MurgleDB.tooltip.cursorAnchor = true
        T.ApplyCursorAnchor()
        GameTooltip_SetDefaultAnchor(tip, UIParent)
        local custom = {}
        tip:SetOwner(custom, "ANCHOR_LEFT")
        MurgleDB.tooltip.cursorAnchor = false
        T.ApplyCursorAnchor()
        eq(tip.owner, custom)
        eq(tip.anchor, "ANCHOR_LEFT")
    end)
end)
