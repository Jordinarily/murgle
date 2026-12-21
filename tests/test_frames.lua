local H = dofile("tests/helpers.lua")

local function region()
    local r = H.newVisibilityFrame(true)
    r.alpha, r.points = 1, { { "CENTER", {}, "CENTER", 0, -0.5 } }
    function r:GetAlpha()
        return self.alpha
    end
    function r:SetAlpha(v)
        self.alpha = v
    end
    function r:GetNumPoints()
        return #self.points
    end
    function r:GetPoint(i)
        return unpack(self.points[i])
    end
    function r:ClearAllPoints()
        self.points = {}
    end
    function r:SetPoint(...)
        local point = { ... }
        for i, existing in ipairs(self.points) do
            if existing[1] == point[1] then
                self.points[i] = point
                return
            end
        end
        self.points[#self.points + 1] = point
    end
    r.fontObject, r.width, r.vertex = "large", 124, { 1, 1, 1, 1 }
    function r:GetFontObject()
        return self.fontObject
    end
    function r:SetFontObject(value)
        self.fontObject = value
    end
    function r:GetWidth()
        return self.width
    end
    function r:SetWidth(value)
        self.width = value
    end
    function r:GetVertexColor()
        return unpack(self.vertex)
    end
    function r:SetVertexColor(...)
        self.vertex = { ... }
    end
    return r
end

local function withFrames(fn)
    local s = { frames = {}, hooks = 0, writes = 0, combat = false, pending = {} }
    local pm = {
        LevelBackgroundCircle = region(),
        HealthBarsContainer = region(),
        StatusTexture = region(),
        PvpBackgroundCircle = region(),
        PvpBackgroundIcon = region(),
        ManaBarArea = { ManaBar = region() },
    }
    local tm = {
        LevelBackgroundCircle = region(),
        LevelText = region(),
        Name = region(),
        HealthBarsContainer = region(),
        ManaBar = region(),
        ReputationColor = region(),
    }
    local tc = { HighLevelTexture = region(), PvpBackgroundCircle = region(), PvpBackgroundIcon = region() }
    local p = {
        alpha = 1,
        mouse = true,
        PlayerFrameContainer = {
            PlayerPortrait = region(),
            FrameTexture = region(),
            VehicleFrameTexture = region(),
            AlternatePowerFrameTexture = region(),
            FrameFlash = region(),
        },
        PlayerFrameContent = { PlayerFrameContentMain = pm },
    }
    function p:GetAlpha()
        return self.alpha
    end
    function p:SetAlpha(v)
        self.alpha = v
    end
    function p:EnableMouse(v)
        self.mouse = v
    end

    local t = {
        unit = "target",
        TargetFrameContainer = {
            Portrait = region(),
            FrameTexture = region(),
            BossPortraitFrameTexture = region(),
            Flash = region(),
        },
        TargetFrameContent = { TargetFrameContentMain = tm, TargetFrameContentContextual = tc },
    }
    local focus = {
        unit = "focus",
        TargetFrameContainer = {
            Portrait = region(),
            FrameTexture = region(),
            BossPortraitFrameTexture = region(),
            Flash = region(),
        },
        TargetFrameContent = {
            TargetFrameContentMain = {
                LevelBackgroundCircle = region(),
                LevelText = region(),
                Name = region(),
                HealthBarsContainer = region(),
                ManaBar = region(),
                ReputationColor = region(),
            },
            TargetFrameContentContextual = {
                HighLevelTexture = region(),
                PvpBackgroundCircle = region(),
                PvpBackgroundIcon = region(),
            },
        },
    }
    local tot = {
        Portrait = region(),
        FrameTexture = region(),
    }
    t.totFrame = tot

    H.withGlobals({
        GameFontNormalSmall = "small",
        PlayerFrame_UpdateStatus = false,
        PlayerFrame_UpdateLevel = false,
        PlayerFrame_UpdatePlayerRestLoop = false,
        PlayerFrame_UpdatePlayerNameTextAnchor = false,
        MurgleDB = { frames = { hidePlayerName = false, hidePlayerFrame = false, compactFrames = false } },
        PlayerFrame = p,
        TargetFrame = t,
        FocusFrame = focus,
        PlayerLevelText = region(),
        PlayerName = region(),
        InCombatLockdown = function()
            return s.combat
        end,
        hooksecurefunc = function(obj, method, hook)
            if type(obj) == "string" then
                obj, method, hook = _G, obj, method
            end
            s.hooks = s.hooks + 1
            local original = obj[method]
            obj[method] = function(...)
                if type(original) == "function" then
                    original(...)
                end
                hook(...)
            end
        end,
    }, function()
        local M = {
            DeferUntilOutOfCombat = function(key, callback)
                if s.combat then
                    s.pending[key] = callback
                else
                    s.pending[key] = nil
                    callback()
                end
            end,
        }
        H.loadAddonFile("Modules/Frames.lua", M)
        fn(M.Frames, s, p, t, focus, pm, tm, tc)
    end)
end

test("unit frame defaults are inert", function()
    withFrames(function(F, s)
        F.Initialize()
        eq(s.hooks, 0)
        eq(#s.frames, 0)
        eq(s.writes, 0)
        eq(next(s.pending), nil)
    end)
end)

test("hide player name is independent reversible and combat deferred", function()
    withFrames(function(F, s)
        MurgleDB.frames.hidePlayerName = true
        F.ApplyPlayerName()
        eq(PlayerName.alpha, 0)

        s.combat = true
        MurgleDB.frames.hidePlayerName = false
        F.ApplyPlayerName()
        eq(PlayerName.alpha, 0)
        s.combat = false
        s.pending["frames.playerName"]()
        eq(PlayerName.alpha, 1)
    end)
end)

test("hide player frame is independent reversible and combat deferred", function()
    withFrames(function(F, s, p)
        MurgleDB.frames.hidePlayerFrame = true
        F.ApplyPlayerFrame()
        eq(p.alpha, 0)
        eq(p.mouse, false)

        s.combat = true
        MurgleDB.frames.hidePlayerFrame = false
        F.ApplyPlayerFrame()
        eq(p.alpha, 0)
        eq(p.mouse, false)
        s.combat = false
        s.pending["frames.playerFrame"]()
        eq(p.alpha, 1)
        eq(p.mouse, true)
    end)
end)

test("portrait damage and player badges hide via zero-anchor alpha and Show hooks", function()
    local hit, petHit = region(), region()
    local rest, restGlow, atk, atkGlow = region(), region(), region(), region()
    local modernHit, modernRestLoop, modernAtk, modernStatus = region(), region(), region(), region()
    local hooked = {}
    H.withGlobals({
        PlayerHitIndicator = hit,
        PetHitIndicator = petHit,
        PlayerRestIcon = rest,
        PlayerRestGlow = restGlow,
        PlayerAttackIcon = atk,
        PlayerAttackGlow = atkGlow,
        hooksecurefunc = function(obj, method, fn)
            hooked[obj] = (hooked[obj] or 0) + 1
            local orig = obj[method]
            obj[method] = function(self, ...)
                orig(self, ...)
                fn(self, ...)
            end
        end,
    }, function()
        withFrames(function(F)
            PlayerFrame.PlayerFrameContent = {
                PlayerFrameContentMain = { HitIndicator = modernHit, StatusTexture = modernStatus },
                PlayerFrameContentContextual = { PlayerRestLoop = modernRestLoop, AttackIcon = modernAtk },
            }
            MurgleDB.frames.hidePortraitDamage = true
            MurgleDB.frames.hidePlayerBadges = true
            F.ApplyAll()
            eq(hit.alpha, 0)
            eq(petHit.alpha, 0)
            eq(modernHit.alpha, 0)
            eq(rest.alpha, 0)
            eq(restGlow.alpha, 0)
            eq(atk.alpha, 0)
            eq(atkGlow.alpha, 0)
            eq(modernRestLoop.alpha, 0)
            eq(modernAtk.alpha, 0)
            eq(modernStatus.alpha, 0)

            -- Re-showing via Blizzard Show() keeps alpha at 0 while enabled
            hit.alpha = 1
            hit:Show()
            eq(hit.alpha, 0)

            modernRestLoop.alpha = 1
            modernRestLoop:Show()
            eq(modernRestLoop.alpha, 0)

            -- Disabling restores prior alpha and leaves Show() inert
            MurgleDB.frames.hidePortraitDamage = false
            MurgleDB.frames.hidePlayerBadges = false
            F.ApplyAll()
            eq(hit.alpha, 1)
            eq(modernHit.alpha, 1)
            eq(rest.alpha, 1)
            eq(modernRestLoop.alpha, 1)
            eq(modernAtk.alpha, 1)
            eq(modernStatus.alpha, 1)
        end)
    end)
end)

test("action bar macro names and hotkeys hide across bars on login and toggle", function()
    local ab1Name, ab1Key = region(), region()
    local mb12Name, mb12Key = region(), region()
    local frames = {}
    H.withGlobals({
        MurgleDB = { frames = { hideMacroNames = true, hideHotkeyText = false } },
        ActionButton1 = { Name = ab1Name, HotKey = ab1Key },
        MultiBarLeftButton12Name = mb12Name,
        MultiBarLeftButton12HotKey = mb12Key,
        InCombatLockdown = function()
            return false
        end,
        CreateFrame = function()
            local f = H.newEventFrame()
            frames[#frames + 1] = f
            return f
        end,
    }, function()
        local M = {}
        H.loadAddonFile("Modules/Frames.lua", M)
        M.Frames.Initialize()
        eq(ab1Name.alpha, 0)
        eq(mb12Name.alpha, 0)
        eq(ab1Key.alpha, 1)
        eq(mb12Key.alpha, 1)

        -- One-shot PLAYER_LOGIN frame re-applies and unregisters PLAYER_LOGIN while keeping UPDATE_BINDINGS
        local login = frames[1]
        assert(login and login.events.PLAYER_LOGIN and login.events.UPDATE_BINDINGS)
        ab1Name.alpha = 1
        login.scripts.OnEvent(login, "PLAYER_LOGIN")
        eq(ab1Name.alpha, 0)
        eq(login.events.PLAYER_LOGIN, nil)
        eq(login.events.UPDATE_BINDINGS, true)

        -- Keybind updates re-hide visible hotkey/name fontstrings while active
        MurgleDB.frames.hideHotkeyText = true
        M.Frames.ApplyActionBarText()
        eq(ab1Key.alpha, 0)
        eq(mb12Key.alpha, 0)
        ab1Key.alpha = 1
        mb12Name.alpha = 1
        login.scripts.OnEvent(login, "UPDATE_BINDINGS")
        eq(ab1Key.alpha, 0)
        eq(mb12Name.alpha, 0)

        -- Disabling both restores regions and unregisters binding listener
        MurgleDB.frames.hideMacroNames = false
        MurgleDB.frames.hideHotkeyText = false
        M.Frames.ApplyActionBarText()
        eq(ab1Name.alpha, 1)
        eq(mb12Name.alpha, 1)
        eq(ab1Key.alpha, 1)
        eq(mb12Key.alpha, 1)
        eq(login.events.UPDATE_BINDINGS, nil)
    end)
end)
