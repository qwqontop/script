--[[
    dylan.cc - pure API ceiling build with OWN resolver + OWN movement spread model

    No hooks, no remote writes, no engine resolver dependency.
      resolver : fully owned per-slot state machine (pose hypotheses, AA class,
                 jitter phase prediction, wall/environment probe, angle bans,
                 pitch brute). Engine baseline resolver is turned OFF.
      spread   : own analytic inaccuracy/penalty model + Rayleigh hit estimate,
                 auto-stop static window, conservative dynamic hitchance gate.
      rage     : EV / lethal argmax over authoritative get_damage x get_hitchance,
                 steered with plist hitbox + priority overrides.
      aa       : functional per-tick override_yaw, 84 deg explicit desync,
                 choke loop, defensive flick, DT double shot.
]]

--====================================================================
-- 0. Primitives
--====================================================================
local REQUIRED = {
    menu = menu, aa = aa, rage = rage, plist = plist, entity = entity,
    client = client, events = events, globals = globals, weapon = weapon,
    movement = movement, trace = trace, sounds = sounds, clantag = clantag,
    database = database, notify = notify, Vector3 = Vector3,
}
local missing = {}
for name, v in pairs(REQUIRED) do
    if v == nil then missing[#missing + 1] = name end
end
print(#missing == 0 and "[dylan.cc] API ok" or ("[dylan.cc] missing: " .. table.concat(missing, ", ")))

local RAD, DEG, TAU = math.pi / 180, 180 / math.pi, math.pi * 2
local PHI = 0.6180339887498949
local QSCALE = 182.0444488525390625 -- 65536 / 360
local clamp = math.clamp or function(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end
local floor, ceil, abs, sqrt, sin, cos, atan2, max, min, exp = math.floor, math.ceil, math.abs, math.sqrt, math.sin, math.cos, math.atan2, math.max, math.min, math.exp

local function norm(a) return (a + 180) % 360 - 180 end
local function norm360(a) return a % 360 end
local function normR(a) return ((a + math.pi) % TAU + TAU) % TAU - math.pi end
local function num(v, d) return type(v) == "number" and v == v and v or d end
local function finite(v) return type(v) == "number" and v == v and v ~= (1 / 0) and v ~= (-1 / 0) end
local function gv(h, d)
    if not h or type(h.get) ~= "function" then return d end
    local ok, v = pcall(h.get, h)
    return ok and v ~= nil and v or d
end
local function sv(h, v) if h and type(h.set) == "function" then pcall(h.set, h, v) end end
local function quant(v) return (floor(v * QSCALE) % 65536) * (360 / 65536) end
local function noise(n) return ((n * PHI) % 1) * 2 - 1 end
local function sign(n) return finite(n) and abs(n) >= 1 and (n > 0 and 1 or -1) or 0 end
local function asVec3(v)
    if type(v) ~= "userdata" and type(v) ~= "table" then return nil end
    local ok, x, y, z = pcall(function() return v.X, v.Y, v.Z end)
    if ok and finite(x) and finite(y) and finite(z) then return v end
    local ok2, a, b, c = pcall(function() return v[1], v[2], v[3] end)
    if ok2 and finite(a) and finite(b) and finite(c) then return Vector3.new(a, b, c) end
    return nil
end
local function vec(x, y, z) return Vector3.new(x or 0, y or 0, z or 0) end
local function dist3(a, b)
    a, b = asVec3(a), asVec3(b)
    if not a or not b then return 0 end
    local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
    return sqrt(dx * dx + dy * dy + dz * dz)
end
local function eyePos()
    local p = asVec3(entity.get_player_hitbox_position(entity.get_local_player(), "head"))
    if p then return p end
    local a, b, c = client.eye_position()
    if finite(a) and finite(b) and finite(c) then return vec(a, b, c) end
    return asVec3(a)
end
local function inv(n) return 1 / max(n or 0, 0.001) end

--====================================================================
-- 1. Menu
--====================================================================
local function SL(sec, name, lo, hi, def, suffix)
    lo, hi = num(lo, 0), num(hi, 100)
    if hi <= lo then hi = lo + 1 end
    return sec:new_slider(name, lo, hi, clamp(num(def, lo), lo, hi), 0, suffix or "")
end
local function KB(sec, name, mode, key)
    return sec:new_keybind(name, mode or "Hold", key or "NONE")
end

local C = {}
local T_RAGE = menu.new_tab("Rage")
local T_AA   = menu.new_tab("Anti-Aim")
local T_RES  = menu.new_tab("Resolver")
local T_MISC = menu.new_tab("Misc")

local S_RAGE = T_RAGE:new_section("Main", "Left")
local S_HB   = T_RAGE:new_section("Hitboxes", "Right")
local S_AA   = T_AA:new_section("Angles", "Left")
local S_FAKE = T_AA:new_section("Fake", "Right")
local S_RES  = T_RES:new_section("Resolver", "Left")
local S_LIST = T_RES:new_section("Players", "Right")
local S_SND  = T_MISC:new_section("Audio", "Left")
local S_CFG  = T_MISC:new_section("Config", "Right")

C.on       = S_RAGE:new_toggle("Enabled", true)
C.mindmg   = SL(S_RAGE, "Min damage", 1, 100, 1)
C.hc       = SL(S_RAGE, "Hitchance", 0, 100, 0, "%")
C.sel      = S_RAGE:new_combobox("Target",
    { "Highest EV", "Lethal first", "Near crosshair", "Best hitchance" }, "Highest EV")
C.baim     = KB(S_RAGE, "Body aim", "Hold", "X")
C.dt       = KB(S_RAGE, "Double tap", "Hold", "G")
C.autodt   = S_RAGE:new_toggle("Auto DT", false)
C.autostop = S_RAGE:new_toggle("Auto stop", true)
C.safep    = S_RAGE:new_toggle("Safe point", false)

C.hb_head  = S_HB:new_toggle("Head", true)
C.hb_chest = S_HB:new_toggle("Chest", true)
C.hb_pelv  = S_HB:new_toggle("Pelvis", true)
C.hb_arms  = S_HB:new_toggle("Arms", false)
C.hb_legs  = S_HB:new_toggle("Legs", false)
C.mp       = SL(S_HB, "Multipoint", 0, 100, 100, "%")
C.peek     = SL(S_HB, "Peek ticks", 1, 6, 4)
C.edge     = SL(S_HB, "Edge bias", 0, 100, 40, "%")

C.aa_on    = S_AA:new_toggle("Enabled", true)
C.aa_yaw   = S_AA:new_combobox("Yaw",
    { "Backward", "Freestanding", "At targets", "Static" }, "Backward")
C.aa_pitch = S_AA:new_combobox("Pitch", { "Down", "Up", "Zero", "Off" }, "Down")
C.aa_off   = SL(S_AA, "Offset", -180, 180, 180, "d")
C.aa_jit   = SL(S_AA, "Jitter", 0, 90, 32, "d")
C.aa_def   = SL(S_AA, "Defensive", 0, 100, 75, "%")
C.aa_inv   = KB(S_AA, "Invert", "Toggle", "Q")
C.aa_l     = KB(S_AA, "Manual left", "Hold", "Z")
C.aa_r     = KB(S_AA, "Manual right", "Hold", "C")
C.aa_b     = KB(S_AA, "Manual back", "Hold", "V")

C.fa_desync= S_FAKE:new_toggle("Desync", true)
C.fa_limit = SL(S_FAKE, "Desync limit", 0, 84, 84, "d")
C.fa_lag   = S_FAKE:new_toggle("Fake lag", true)
C.fa_choke = SL(S_FAKE, "Choke", 0, 14, 14)
C.fa_var   = S_FAKE:new_toggle("Variability", true)
C.fa_pitch = S_FAKE:new_toggle("Fake pitch", true)
C.fa_lean  = SL(S_FAKE, "Extended", 0, 100, 100, "%")
C.fa_peek  = S_FAKE:new_toggle("Auto peek", true)
C.fa_tp    = S_FAKE:new_toggle("Lag break", true)

C.res_on   = S_RES:new_toggle("Enabled", true)
C.res_mode = S_RES:new_combobox("Mode",
    { "Adaptive", "Skeet", "Jitter", "Wall" }, "Adaptive")
C.res_baim = SL(S_RES, "BAim after", 0, 5, 2)
C.res_pitch= S_RES:new_combobox("Pitch", { "Auto", "Brute", "Down", "Up", "Zero", "Off" }, "Auto")
C.res_force= KB(S_RES, "Force yaw", "Hold", "F")
C.res_angle= SL(S_RES, "Forced angle", -180, 180, 58, "d")

C.wl       = S_LIST:new_textbox("Whitelist", "names, separated by comma")
C.snd_hs   = S_SND:new_combobox("Hit",
    { "Default", "skeet", "neverlose", "bell", "bubble", "pop", "ding", "sparkle", "click" }, "skeet")
C.snd_ks   = S_SND:new_combobox("Kill",
    { "Default", "fatality", "skeet", "bell", "metallic", "glass", "zap" }, "fatality")
C.tag      = S_SND:new_textbox("Clantag", "dylan.cc")
C.cfg_name = S_CFG:new_textbox("Name", "default")
C.cfg_save = S_CFG:new_button("Save", function() end)
C.cfg_load = S_CFG:new_button("Load", function() end)

--====================================================================
-- 2. State / config / audio
--====================================================================
local ST = {}
local SHOT = {}
local WL = {}
local CACHE = {
    cursorRes = 1, cursorScore = 1, cursorStop = 1,
    lastRage = 0, lastAA = 0, lastRes = 0, lastScore = 0, lastWpn = -1,
    exposed = 0, serverHead = nil, bestSlot = nil,
    nospread = false, tickrate = 64, ping = 0.03, lastPing = 0,
}
local AA_RT = { invert = false, lastKey = false, lastFlip = 0, lastTp = 0, lastFlick = 0, flick = 1 }

-- Own movement-spread model state (mirrors UpdateAccuracyPenalty decay).
local BALL = {
    penalty = 0.003, bullets = 0, lastFire = -99,
    spread = 0.001, inacc = 0.003, seed = 1,
    sigma = 0.004, sigmaRest = 0.003,
    speed = 0, vy = 0, grounded = true, duck = 0,
    spreadMisses = 0, penaltyBoost = 0, weaponId = "SSG 08",
    fireRate = 0.25, canDT = false,
}

-- Auto-stop static window state. Always bounded by an armed timeout.
local STOP = {
    stopped = false, walk = 16, stopTick = 0,
    cool = 0, controlling = false, lastShot = 0, killUntil = 0,
    lagOff = false, flush = 0, target = nil, part = "head",
}

local function slotState(slot)
    slot = slot or 0
    local s = ST[slot]
    if not s then
        s = {
            yawHist = {}, desyncHist = {}, pitchHist = {}, twistHist = {}, defJumps = {},
            banned = {}, goodYaw = nil, goodUntil = 0,
            misses = 0, hits = 0, shots = 0, stage = 1, pitchStage = 1,
            aaClass = "Static", defUntilTick = 0,
            jPrevYaw = nil, jPhase = 0, jFlipTick = nil, jRun = nil, jRunDev = 0,
            jDesync = { [-1] = nil, [1] = nil }, jInvert = false,
            wallSide = nil, wallProbeTick = -100,
            lastYaw = 0, lastRawYaw = 0, lastLby = 0, lastSide = 1,
            stablePitch = 0, lastPitch = 0, pitchJump = false,
            skeet = { hypotheses = {}, feetYaw = nil, attempts = {} },
            peekUntil = 0, peekSide = 0, hbOverride = nil,
            override = false, lastOffset = 0, bestHb = "head",
        }
        ST[slot] = s
    end
    return s
end

local function refreshWhitelist()
    WL = {}
    for name in tostring(gv(C.wl, "") or ""):gmatch("[^,;]+") do
        local k = name:match("^%s*(.-)%s*$"):lower()
        if k ~= "" then WL[k] = true end
    end
end
refreshWhitelist()

local function applySounds()
    if gv(C.snd_hs, "skeet") == "Default" then pcall(sounds.reset_hitsound)
    else pcall(sounds.override_hitsound, gv(C.snd_hs, "skeet"), 0.6, 1.0) end
    if gv(C.snd_ks, "fatality") == "Default" then pcall(sounds.reset_killsound)
    else pcall(sounds.override_killsound, gv(C.snd_ks, "fatality"), 0.7, 1.0) end
end
local function applyClantag()
    local t = tostring(gv(C.tag, "dylan.cc") or "")
    if t == "" then pcall(clantag.reset) else pcall(clantag.set, t, "marquee", 0.3) end
end
local configKeys = {}
for k, v in pairs(C) do
    if type(v) == "table" and type(v.get) == "function" then configKeys[#configKeys + 1] = k end
end
local function cfgKey() return "dylan_cc_" .. tostring(gv(C.cfg_name, "default") or "default") end
local function saveConfig()
    local d = {}
    for _, k in ipairs(configKeys) do
        local ok, v = pcall(function() return C[k]:get() end)
        if ok then d[k] = v end
    end
    pcall(database.write, cfgKey(), d)
    pcall(database.flush)
    pcall(notify, "dylan.cc", "saved", 2, false)
end
local function loadConfig()
    local ok, d = pcall(database.read, cfgKey())
    if not ok or type(d) ~= "table" then return end
    for k, v in pairs(d) do
        if C[k] then
            local ok2, cur = pcall(function() return C[k]:get() end)
            if ok2 and type(v) == type(cur) then sv(C[k], v) end
        end
    end
    refreshWhitelist(); applySounds(); applyClantag()
end
C.cfg_save:set_callback(saveConfig)
C.cfg_load:set_callback(loadConfig)
C.wl:set_callback(refreshWhitelist)
for _, k in ipairs({ "snd_hs", "snd_ks" }) do C[k]:set_callback(applySounds) end
C.tag:set_callback(applyClantag)

--====================================================================
-- 3. Own movement spread model + Rayleigh geometry
--====================================================================
local HB_RADIUS = {
    head = 0.34, chest = 0.55, pelvis = 0.48,
    arms = 0.28, ["right_arm"] = 0.28, ["left_arm"] = 0.28,
    legs = 0.28, ["right_leg"] = 0.28, ["left_leg"] = 0.28,
}

local function weaponProbe()
    local okA, w = pcall(weapon.get_active)
    if okA and type(w) == "table" then
        BALL.weaponId = tostring(w.name or w.id or BALL.weaponId)
        local okI, wi = pcall(weapon.get_info, BALL.weaponId)
        BALL.fireRate = (okI and wi and num(wi.fire_rate, 0.25)) or 0.25
        BALL.canDT = okI and wi and wi.can_double_tap == true or false
    end
    local okS, sp = pcall(weapon.get_spread)
    local okI2, inc = pcall(weapon.get_inaccuracy)
    local okSeed, sd = pcall(weapon.get_seed)
    BALL.spread = num(okS and sp or BALL.spread, 0.001)
    BALL.inacc = num(okI2 and inc or BALL.inacc, 0.003)
    BALL.seed = num(okSeed and sd or BALL.seed, 1)
    local okV, vel = pcall(movement.get_velocity)
    vel = asVec3(okV and vel)
    local okSpd, spd = pcall(movement.get_speed)
    local okG, grd = pcall(movement.is_grounded)
    local okD, dk = pcall(movement.get_duck_amount)
    BALL.vy = vel and num(vel.Y, 0) or 0
    BALL.speed = num(okSpd and spd or 0, 0)
    BALL.grounded = okG and grd ~= false
    BALL.duck = clamp(num(okD and dk or 0, 0), 0, 1)
end

-- Mirrors the exponential recovery of UpdateAccuracyPenalty (96485) without
-- touching engine memory: penalty decays toward a speed/stance floor.
local function ballisticUpdate(now, dt)
    dt = clamp(num(dt, 0.015625), 0.001, 0.2)
    local sp = BALL.speed
    local base = BALL.inacc * (1 - 0.55 * BALL.duck)
    local moveFloor = base + (sp > 1 and (clamp((sp - 5.4) / 9.7, 0, 1) ^ 0.25) * BALL.inacc * 1.45 or 0)
    local airFloor = BALL.grounded and 0 or (0.0022 * sqrt(abs(BALL.vy)))
    local floorPen = min(1, moveFloor + airFloor)
    local recovery = 0.45 * (1 + BALL.duck * 0.5)
    if BALL.penalty > floorPen then
        BALL.penalty = floorPen + (BALL.penalty - floorPen) * exp(-dt * 0.693147 / recovery)
    elseif BALL.penalty < floorPen then
        BALL.penalty = floorPen
    end
    if now - BALL.lastFire > BALL.fireRate + 0.015625 and BALL.bullets > 0 then
        BALL.bullets = BALL.bullets * exp(-dt * 4.60517)
        if BALL.bullets < 0.001 then BALL.bullets = 0 end
    end
    BALL.penaltyBoost = max(0, BALL.penaltyBoost - dt * 0.012)
    -- Two independent Gaussian axes -> Rayleigh radial distribution.
    local sigma = BALL.penalty + BALL.spread * 0.5 + BALL.bullets * 0.004 + BALL.penaltyBoost
    BALL.sigma = clamp(sigma, 0.0005, 0.06)
    -- Lower bound when stationary and recovered.
    BALL.sigmaRest = clamp(base + BALL.spread * 0.5, 0.0005, 0.06)
    if CACHE.nospread then BALL.sigma, BALL.sigmaRest = 0, 0 end
end

-- Theoretical radial hit probability for a spherical hitbox at range d.
local function rayleighHit(hb, distance, sigma)
    local r = HB_RADIUS[hb] or 0.35
    local theta = atan2(r, max(distance, 1))
    if sigma <= 0 then return 1 end
    local x = (theta * theta) / (2 * sigma * sigma)
    if x > 18 then return 0 end
    return 1 - exp(-x)
end

local function modelHitchance(e, hb, origin)
    local head = asVec3(entity.get_player_hitbox_position(e, hb))
    if not head or not origin then return 100 end
    return clamp(rayleighHit(hb, dist3(origin, head), BALL.sigma) * 100, 0, 100)
end

--====================================================================
-- 4. Auto-stop: remove movement spread physically, bounded window
--====================================================================
local function getHumanoid()
    local lp = entity.get_local_player()
    local ch = lp and lp.Character or nil
    if not ch or type(ch.FindFirstChildOfClass) ~= "function" then return nil end
    local h = ch:FindFirstChildOfClass("Humanoid")
    return h and finite(h.WalkSpeed) and h or nil
end
local function getRootPart()
    local lp = entity.get_local_player()
    local ch = lp and lp.Character or nil
    if not ch or type(ch.FindFirstChild) ~= "function" then return nil end
    return ch:FindFirstChild("HumanoidRootPart")
end
local function lagOff()
    if STOP.lagOff then return end
    STOP.lagOff = true
    pcall(aa.override_fake_lag, false)
    local okC, choking = pcall(aa.is_fake_lag_choking)
    if okC and choking then pcall(aa.flush_choked) end
end
local function lagOn()
    if not STOP.lagOff then return end
    STOP.lagOff = false
    pcall(aa.override_fake_lag, gv(C.fa_lag, true) == true)
end
local function stopMove(tick)
    local h = getHumanoid()
    if h and not STOP.stopped then
        local w = num(h.WalkSpeed, 16)
        if w > 0 then STOP.walk = w end
        local ok, err = pcall(function() h.WalkSpeed = 0 end)
        if not ok then return false end
        STOP.stopped, STOP.stopTick, STOP.flush = true, tick, 0
    end
    local r = getRootPart()
    if r then
        local v = asVec3(r.AssemblyLinearVelocity)
        if v and (abs(v.X) > 0.05 or abs(v.Z) > 0.05) then
            pcall(function() r.AssemblyLinearVelocity = vec(0, v.Y, 0) end)
        end
    end
    lagOff()
    return true
end
local function restoreMove()
    if STOP.stopped then
        local h = getHumanoid()
        if h then pcall(function() h.WalkSpeed = STOP.walk end) end
    end
    STOP.stopped, STOP.flush, STOP.controlling = false, 0, false
    STOP.target = nil
    lagOn()
end

local function activeHitboxes()
    local out = {}
    if gv(C.hb_head, true)  then out[#out + 1] = "head" end
    if gv(C.hb_chest, true) then out[#out + 1] = "chest" end
    if gv(C.hb_pelv, true)  then out[#out + 1] = "pelvis" end
    if gv(C.hb_arms, false) then out[#out + 1] = "arms" end
    if gv(C.hb_legs, false) then out[#out + 1] = "legs" end
    if #out == 0 then out = { "head", "chest" } end
    return out
end

-- Pick a lethal / high-EV wallbang candidate worth stopping for.
local function scanStopCandidate(tick, origin)
    if tick - (CACHE.lastStopScan or -100) < 3 then return STOP.target end
    CACHE.lastStopScan = tick
    local enemies = entity.get_enemies()
    local budget, best, bestVal = 3, nil, -1
    for i = 1, #enemies do
        if budget <= 0 then break end
        local e = enemies[i]
        if e and entity.is_alive(e) then
            local nm = entity.get_player_name(e)
            if not (nm and WL[tostring(nm):lower()]) then
                budget -= 1
                local hp = num(entity.get_player_health(e), 100)
                local okD, dmg = pcall(rage.get_damage, origin, e, "head")
                local part = "head"
                dmg = num(okD and dmg or 0, 0)
                if dmg < hp then
                    local okB, bd = pcall(rage.get_damage, origin, e, "chest")
                    if num(okB and bd or 0, 0) > dmg then
                        dmg, part = num(bd, 0), "chest"
                    end
                end
                local lethal = dmg >= hp
                local val = dmg + (lethal and 1000 or 0)
                if val > bestVal and (lethal or dmg >= 60) then
                    bestVal, best = val, { player = e, part = part, hp = hp, dmg = dmg, lethal = lethal }
                end
            end
        end
    end
    STOP.target = best
    return best
end

local function autoStopTick(now, tick, origin)
    if not gv(C.autostop, true) or CACHE.nospread then
        if STOP.stopped then restoreMove() end
        pcall(rage.override_min_damage, clamp(floor(gv(C.mindmg, 1)), 1, 100))
        pcall(rage.override_hitchance, clamp(floor(gv(C.hc, 0)), 0, 100))
        STOP.controlling = false
        return false
    end
    local okA, ammo = pcall(weapon.get_ammo)
    ammo = okA and ammo or 1
    local okR, reloading = pcall(weapon.is_reloading)
    if (finite(ammo) and ammo <= 0) or (okR and reloading == true) then
        if STOP.stopped then restoreMove() end
        STOP.controlling = false
        return false
    end
    if not BALL.grounded and not STOP.stopped then
        STOP.controlling = false
        return false
    end
    if now < STOP.cool then
        if STOP.stopped then restoreMove() end
        STOP.controlling = false
        return false
    end

    local cand = scanStopCandidate(tick, origin)
    if not cand or not entity.is_alive(cand.player) then
        if STOP.stopped then restoreMove() end
        STOP.controlling = false
        return false
    end
    -- Hard deadline from the moment of stopping: never hold a fire lockout forever.
    if STOP.stopped and tick - STOP.stopTick > 30 then
        restoreMove()
        STOP.cool = now + 0.35
        STOP.controlling = false
        return false
    end
    -- Release shortly after a shot, or if the stop window expires.
    if STOP.stopped and STOP.lastShot > 0 and tick - STOP.lastShot >= 5 and now >= STOP.killUntil then
        STOP.lastShot = 0
        restoreMove()
        STOP.cool = now + 0.12
        STOP.controlling = false
        return false
    end

    if not stopMove(tick) then
        STOP.controlling = false
        return false
    end
    STOP.controlling = true
    local hold = 3 + floor(num(CACHE.ping, 0.03) * 1000 / 50)
    local okSpd, spd = pcall(movement.get_speed)
    if tick - STOP.stopTick < hold or num(okSpd and spd or 99, 99) > 1.2 then
        -- Bounded fire hold ONLY inside the static window; 26-tick timeout above
        -- guarantees restoreMove even if velocity never settles.
        pcall(rage.override_min_damage, 101)
        pcall(rage.override_hitchance, 100)
        return true
    end
    local okCh, choked = pcall(globals.choke_ticks)
    if num(okCh and choked or 0, 0) > 0 then
        pcall(aa.flush_choked)
        STOP.flush += 1
        if STOP.flush <= 3 then
            pcall(rage.override_min_damage, 101)
            pcall(rage.override_hitchance, 100)
            return true
        end
    else
        STOP.flush = 0
    end
    return false
end

--====================================================================
-- 5. Rage: EV / lethal argmax + own spread-aware dynamic gate
--====================================================================
local function rageTick(now)
    if not gv(C.on, true) then
        pcall(rage.override_enabled, false)
        return
    end
    pcall(rage.override_enabled, true)
    local minDmg = clamp(floor(gv(C.mindmg, 1)), 1, 100)
    local minHc  = clamp(floor(gv(C.hc, 0)), 0, 100)
    -- Own model tightens the gate only when moving spread is large; nospread || stationary relaxes it.
    local spreadGate = 0
    if not CACHE.nospread then
        local ratio = BALL.sigma / max(BALL.sigmaRest, 0.001) - 1
        spreadGate = clamp(floor(max(0, ratio) * 22 + BALL.spreadMisses * 2.5), 0, 45)
    end
    local effHc = clamp(max(minHc, spreadGate), 0, 100)
    pcall(rage.override_min_damage, minDmg)
    pcall(rage.override_hitchance, effHc)
    pcall(rage.override_force_baim, gv(C.baim, false) == true)
    pcall(rage.override_force_safe_point, gv(C.safep, false) == true)
    pcall(rage.override_target_selection, gv(C.sel, "Highest EV"))
    local hbs = activeHitboxes()
    pcall(rage.override_hitboxes, hbs)
    pcall(rage.override_hitbox_priority, hbs)
    local mp = clamp(floor(gv(C.mp, 100)), 0, 100)
    for _, hb in ipairs(hbs) do
        pcall(rage.override_hitbox_min_damage, hb, minDmg)
        pcall(rage.override_hitbox_hitchance, hb, effHc)
        pcall(rage.set_hitbox_config, hb, { min_damage = minDmg, hitchance = effHc, multipoint = mp > 0 })
    end
end

local function scoreEnemy(e, s, origin, now)
    local hp = num(entity.get_player_health(e), 100)
    local hbs = activeHitboxes()
    local peek = now < s.peekUntil and s.peekSide or 0
    local best = nil
    for _, hb in ipairs(hbs) do
        local okD, dmg, isWB, walls = pcall(rage.get_damage, origin, e, hb)
        if not okD then dmg, isWB, walls = 0, false, 0 end
        dmg = num(dmg, 0)
        local okH, authHc = pcall(rage.get_hitchance, e, hb)
        local hc = clamp(num(okH and authHc or 0, 0), 0, 100)
        local model = modelHitchance(e, hb, origin)
        -- Conservative intersection of authoritative and own geometric estimate.
        local p = clamp(min(hc, model + 18) / 100, 0, 1)
        local lethal = dmg >= hp
        local val = lethal and (1000 + p * 100 + dmg * 0.01) or (dmg * p)
        val = val * (1 - min(num(walls, 0), 3) * 0.015)
        if peek ~= 0 and hb ~= "legs" then
            local stability = 1 / (1 + BALL.sigma * 120)
            val += (gv(C.edge, 40) / 100) * 12 * p * stability
        end
        if not best or val > best.val then
            best = { hb = hb, dmg = dmg, hc = hc, modelHc = model,
                     isWB = isWB and true or false, walls = num(walls, 0), lethal = lethal, val = val }
        end
    end
    return best
end

local function scoreSlice(now)
    if not gv(C.on, true) then return end
    local enemies = entity.get_enemies()
    if #enemies == 0 then return end
    local origin = eyePos()
    if not origin then return end
    local minDmg = clamp(floor(gv(C.mindmg, 1)), 1, 100)
    local minHc  = clamp(floor(gv(C.hc, 0)), 0, 100)
    local list = {}
    local okT, cur = pcall(rage.get_target)
    if okT and cur and cur.player then list[1] = cur.player end
    local idx = ((CACHE.cursorScore - 1) % #enemies) + 1
    CACHE.cursorScore = idx + 1
    list[#list + 1] = enemies[idx]

    local bestGlobal, bestSlot = nil, nil
    for _, e in ipairs(list) do
        if e and entity.is_alive(e) then
            local nm = entity.get_player_name(e)
            if not (nm and WL[tostring(nm):lower()]) then
                local slot = entity.get_player_slot(e)
                local s = slotState(slot)
                local r = scoreEnemy(e, s, origin, now)
                if r then
                    s.bestHb = r.hb
                    if r.dmg >= minDmg and r.hc >= minHc and r.val > (bestGlobal and bestGlobal.val or -1) then
                        bestGlobal, bestSlot = r, slot
                    end
                end
            end
        end
    end
    if bestSlot ~= nil then CACHE.bestSlot = bestSlot end
    for _, e in ipairs(enemies) do
        local slot = entity.get_player_slot(e)
        local s = slotState(slot)
        local isBest = slot == CACHE.bestSlot and bestGlobal ~= nil
        pcall(plist.set, e, "High priority", isBest)
        if isBest then
            if s.hbOverride ~= bestGlobal.hb then
                s.hbOverride = bestGlobal.hb
                pcall(plist.set, e, "Override hitboxes", { bestGlobal.hb })
            end
        elseif s.hbOverride then
            s.hbOverride = nil
            pcall(plist.set, e, "Override hitboxes", nil)
        end
    end
    if bestGlobal then
        local hbs = activeHitboxes()
        for i = 1, min(2, #hbs) do
            if hbs[i] == bestGlobal.hb then hbs[i], hbs[1] = hbs[1], hbs[i]; break end
        end
        pcall(rage.override_hitbox_priority, hbs)
    end
end

--====================================================================
-- 6. Own Resolver (engine baseline disabled)
--====================================================================
local BRUTE_ANGLES = { 58, -58, 0, 86, -86, 29, -29, 72, -72, 118, -118 }
local BRUTE_PITCH  = { -89, 0, 89 }
local BAN_TOL = 13

local function latencyTicks()
    local ok, lat = pcall(client.latency)
    return clamp(floor(num(ok and lat or CACHE.ping, 0.03) * num(CACHE.tickrate, 64)) + 1, 1, 8)
end
local function appendBounded(tbl, v, limit)
    tbl[#tbl + 1] = v
    if #tbl > limit then table.remove(tbl, 1) end
end
local function isBanned(st, yaw, now)
    for ang, untilAt in pairs(st.banned) do
        if now >= untilAt then st.banned[ang] = nil
        elseif abs(norm(yaw - ang)) <= BAN_TOL then return true end
    end
    return false
end
local function banYaw(st, yaw, now)
    if not finite(yaw) then return end
    for ang, untilAt in pairs(st.banned) do
        if abs(norm(yaw - ang)) <= BAN_TOL then
            st.banned[ang] = max(untilAt, now + 3.5)
            return
        end
    end
    st.banned[norm(yaw)] = now + 3.5
    if #st.banned > 16 then
        local oldest, t = nil, math.huge
        for a, u in pairs(st.banned) do if u < t then t, oldest = u, a end end
        if oldest then st.banned[oldest] = nil end
    end
end
local function alignAngle(a)
    local bestA, bestD = BRUTE_ANGLES[1], 999
    for _, c in ipairs(BRUTE_ANGLES) do
        local d = abs(norm(c - a))
        if d < bestD then bestD, bestA = d, c end
    end
    return bestA
end
local function pickNextStage(st, now, missedYaw)
    local ms, mag = sign(missedYaw), finite(missedYaw) and abs(missedYaw) or 58
    local n = #BRUTE_ANGLES
    if ms ~= 0 then
        local bestIdx, bestDiff = nil, math.huge
        for i = 1, n do
            local a = BRUTE_ANGLES[i]
            if sign(a) == -ms and not isBanned(st, a, now) then
                local diff = abs(abs(a) - mag)
                if diff <= 18 and diff < bestDiff then bestIdx, bestDiff = i, diff end
            end
        end
        if bestIdx then return bestIdx end
        for i = 1, n do
            local a = BRUTE_ANGLES[i]
            if sign(a) == -ms and abs(a) >= 58 and not isBanned(st, a, now) then return i end
        end
    end
    for i = 1, n do
        local idx = ((st.stage - 1 + i) % n) + 1
        local a = BRUTE_ANGLES[idx]
        if abs(abs(a) - mag) > 18 and not isBanned(st, a, now) then return idx end
    end
    for i = 1, n do
        local idx = ((st.stage - 1 + i) % n) + 1
        if not isBanned(st, BRUTE_ANGLES[idx], now) then return idx end
    end
    st.banned = {}
    return (st.stage % n) + 1
end

-- Dual-sided wall/environment probe: infer exposed side from trace fractions.
local function probeWallSide(st, e, tick)
    if tick - st.wallProbeTick < 24 then return st.wallSide end
    st.wallProbeTick = tick
    local eye = eyePos()
    local head = asVec3(entity.get_player_hitbox_position(e, "head"))
    if not eye or not head then return nil end
    local d = vec(head.X - eye.X, 0, head.Z - eye.Z)
    if d.Magnitude < 1 then return nil end
    local dir = d.Unit
    local right = vec(-dir.Z, 0, dir.X)
    local f1 = select(1, trace.line(eye, head - right * 1.6)) or 1
    local f2 = select(1, trace.line(eye, head + right * 1.6)) or 1
    if abs(f1 - f2) >= 0.12 then
        st.wallSide = f1 < f2 and -1 or 1
        return st.wallSide
    end
    local f3 = select(1, trace.line(head, head - right * 4.2)) or 1
    local f4 = select(1, trace.line(head, head + right * 4.2)) or 1
    st.wallSide = abs(f3 - f4) < 0.12 and nil or (f3 < f4 and -1 or 1)
    return st.wallSide
end

-- Score each yaw hypothesis by server-side visibility of its rotated head.
local function probeEnvironment(st, e, eye, hypotheses)
    local base = asVec3(entity.get_player_hitbox_position(e, "head"))
    local origin = asVec3(entity.get_player_position(e))
    if not base or not origin then return end
    local r = dist3(origin, base)
    local bestScore, bestIdx = -1, nil
    for i, h in ipairs(hypotheses) do
        local off = num(h.yawOffset, 0) * RAD
        local p = vec(origin.X + sin(off) * r, base.Y, origin.Z + cos(off) * r)
        local f = select(1, trace.line(eye, p)) or 0
        local score = f - abs(num(h.yawOffset, 0)) * 0.0004
        if score > bestScore then bestScore, bestIdx = score, i end
    end
    st.envBest = bestIdx
end

local function classifyAA(st, tick)
    if tick < st.defUntilTick then return "Defensive" end
    local recent = 0
    for i = #st.defJumps, 1, -1 do
        if tick - st.defJumps[i] > 64 then table.remove(st.defJumps, i)
        else recent += 1 end
    end
    if recent >= 2 then return "Defensive" end
    local yh = st.yawHist
    if #yh < 6 then return st.aaClass or "Static" end
    local big, flips, same, prev, total = 0, 0, 0, 0, 0
    for i = 2, #yh do
        local dy = norm(yh[i] - yh[i - 1])
        total += abs(dy)
        if abs(dy) >= 12 then
            big += 1
            local sg = dy > 0 and 1 or -1
            if prev ~= 0 then
                if sg ~= prev then flips += 1 else same += 1 end
            end
            prev = sg
        end
    end
    if big >= 4 and flips >= max(2, (flips + same) * 0.7) then return "Jitter" end
    if big >= 4 and flips == 0 and total >= 140 then return "Spin" end
    if big >= 4 or total >= 90 then return "Yaw AA" end
    local dh = st.desyncHist
    if #dh >= 6 then
        local mn, mx = math.huge, -math.huge
        for i = 1, #dh do mn, mx = min(mn, dh[i]), max(mx, dh[i]) end
        if mx - mn >= 30 then return "Delta" end
    end
    return "Static"
end

local function updateJitter(st, yaw, tick, desync)
    local prev = st.jPrevYaw
    st.jPrevYaw = yaw
    if prev == nil then return end
    local dy = norm(yaw - prev)
    if abs(dy) >= 12 then
        local sg = dy > 0 and 1 or -1
        if sg ~= st.jPhase then
            if st.jPhase ~= 0 and st.jFlipTick then
                local run = tick - st.jFlipTick
                if run >= 1 and run <= 16 then
                    if st.jRun then
                        st.jRunDev = st.jRunDev * 0.7 + abs(run - st.jRun) * 0.3
                        st.jRun = st.jRun * 0.7 + run * 0.3
                    else
                        st.jRun, st.jRunDev = run, 0
                    end
                end
            end
            st.jFlipTick = tick
        end
        st.jPhase = sg
    end
    if st.jPhase ~= 0 and finite(desync) then
        local cur = st.jDesync[st.jPhase]
        st.jDesync[st.jPhase] = cur and (cur * 0.75 + desync * 0.25) or desync
        if abs(dy) >= 45 then appendBounded(st.defJumps, tick, 8) end
    end
end

local function predictJitter(st, tick)
    if st.jPhase == 0 or not st.jFlipTick then return nil end
    local run = max(1, floor(st.jRun or 1))
    local age = max(0, tick - st.jFlipTick)
    local lead = latencyTicks()
    local flips = floor((age + lead) / run)
    local phase = (flips % 2 == 1) and -st.jPhase or st.jPhase
    local dCur, dOpp = st.jDesync[phase], st.jDesync[-phase]
    local side
    if dCur and abs(dCur) >= 8 then side = dCur >= 0 and 1 or -1
    elseif dOpp and abs(dOpp) >= 8 then side = dOpp >= 0 and -1 or 1
    else side = -phase end
    if st.jInvert then side = -side end
    local mag = (dCur and abs(dCur) >= 8) and clamp(abs(dCur), 30, 86) or 58
    return side * mag
end

-- Own pose-hypothesis solver driven by animstate kinematics + 65536 quantization.
local function solveHypotheses(st, e, info, anim, tick)
    local eyeYaw = (anim and finite(anim.eye_angles_y) and anim.eye_angles_y)
        or st.lastRawYaw or (info and finite(info.yaw) and info.yaw) or 0
    local lby = (anim and finite(anim.goal_feet_yaw) and anim.goal_feet_yaw)
        or (info and finite(info.lby) and info.lby) or eyeYaw
    local feetBase = finite(st.skeet.feetYaw) and st.skeet.feetYaw or lby
    local vel = asVec3(entity.get_player_velocity(e)) or (info and asVec3(info.velocity)) or vec(0, 0, 0)
    local vx, vz, vy = num(vel.X, 0), num(vel.Z, 0), num(vel.Y, 0)
    local hSpeed = sqrt(vx * vx + vz * vz)
    local speedFrac = clamp(hSpeed / 16, 0, 1)
    if anim and finite(anim.feet_speed_forwards_or_sideways) then
        speedFrac = clamp(anim.feet_speed_forwards_or_sideways, 0, 1)
    end
    local runFrac = hSpeed > 1.5 and clamp(hSpeed / 16, 0, 1) or 0
    local duck = (anim and finite(anim.duck_amount) and clamp(anim.duck_amount, 0, 1))
        or num(info and info.is_crouching and 1 or 0, 0)
    local interval = inv(num(CACHE.tickrate, 64))
    local animDesync = (anim and finite(anim.desync) and abs(anim.desync))
        or (info and finite(info.desync_delta) and abs(info.desync_delta)) or 0
    local maxYaw = animDesync > 60 and 86 or 58
    local minYaw = -maxYaw
    local modifier = ((0.8 - speedFrac * 0.3) - 1) * clamp(runFrac, 0, 1) + 1
    if duck > 0 then modifier = modifier + duck * (0.5 - modifier) end
    local maximum, minimum = maxYaw * modifier, minYaw * modifier
    local grounded = true
    local okG, gr = pcall(movement.is_grounded, e)
    if okG then grounded = gr ~= false elseif info and info.is_in_air == true then grounded = false end
    local moving = hSpeed > 0.1 or abs(vy) > 12 or not grounded
    local step = abs(moving and (speedFrac * 20 + 30) * interval or interval * 100)

    local out = st.skeet.hypotheses or {}
    local seeds = { 118, 0, -118 }
    for idx = 1, 3 do
        local feet = (idx == 2) and eyeYaw or feetBase
        local goal = quant(moving and eyeYaw or lby)
        feet = quant(feet)
        for _ = 1, 2 do
            local eye = eyeYaw + seeds[idx]
            local delta = norm(eye - feet)
            if delta > maximum then feet = eye - abs(maximum)
            elseif delta < minimum then feet = abs(minimum) + eye end
            feet = quant(feet)
            local d = norm(goal - feet)
            if d > step then feet = feet + step
            elseif d < -step then feet = feet - step
            else feet = goal end
        end
        feet = norm(feet)
        local yawOff = clamp(norm(eyeYaw - feet), -86, 86)
        if idx == 1 and abs(yawOff) < 25 then yawOff = maxYaw end
        if idx == 3 and abs(yawOff) < 25 then yawOff = -maxYaw end
        out[idx] = out[idx] or {}
        out[idx].feetYaw = feet
        out[idx].yawOffset = yawOff
    end
    st.skeet.hypotheses = out
    st.skeet.feetYaw = out[2].feetYaw
    st.maxYaw = maxYaw
    return out, eyeYaw, lby, animDesync
end

local function selectPitch(st, rawPitch, now)
    local mode = gv(C.res_pitch, "Auto")
    if mode == "Off" then return nil end
    if mode == "Brute" or (mode == "Auto" and st.misses >= 2) then
        return BRUTE_PITCH[st.pitchStage] or -89
    end
    if mode == "Down" then return -89 end
    if mode == "Up" then return 89 end
    if mode == "Zero" then return 0 end
    if rawPitch == nil then return nil end
    appendBounded(st.pitchHist, clamp(rawPitch, -89, 89), 7)
    if abs(rawPitch) > 89 or st.pitchJump then
        local sorted = {}
        for i = 1, #st.pitchHist do sorted[i] = st.pitchHist[i] end
        table.sort(sorted)
        st.stablePitch = sorted[ceil(#sorted * 0.5)] or clamp(rawPitch, -89, 89)
        return st.stablePitch
    end
    st.stablePitch = clamp(rawPitch, -89, 89)
    return nil
end

local function sampleEnemy(st, e, tick)
    local okA, anim = pcall(entity.get_anim_state, e)
    local okF, info = pcall(entity.get_info, e)
    anim = okA and anim or nil
    info = okF and info or nil
    local visual = (anim and finite(anim.eye_angles_y) and anim.eye_angles_y)
        or num(entity.get_prop(e, "eye_angles_y"), nil)
        or (info and finite(info.yaw) and info.yaw)
    local lby = num(entity.get_player_lby_deg(e), nil)
        or (anim and finite(anim.goal_feet_yaw) and anim.goal_feet_yaw)
        or (info and finite(info.lby) and info.lby)
    local twist = num(entity.get_player_twist_deg(e), nil)
    local desync = (anim and finite(anim.desync) and anim.desync)
        or (info and finite(info.desync_delta) and info.desync_delta) or nil
    local pitch = num(entity.get_prop(e, "eye_angles_x"), nil)
        or (info and finite(info.pitch) and info.pitch) or nil
    if finite(visual) then
        appendBounded(st.yawHist, visual, 20)
        if st.lastRawYaw and abs(norm(visual - st.lastRawYaw)) > 45 then
            st.defUntilTick = tick + 18
            appendBounded(st.defJumps, tick, 8)
        end
        st.lastRawYaw = visual
        st.lastYaw = visual
        updateJitter(st, visual, tick, desync)
    end
    if finite(desync) then appendBounded(st.desyncHist, desync, 16) end
    if finite(twist) then appendBounded(st.twistHist, twist, 16) end
    if finite(lby) then st.lastLby = lby end
    if finite(pitch) then
        st.pitchJump = st.lastPitch and abs(norm(pitch - st.lastPitch)) > 25
        st.lastPitch = pitch
    end
    return info, anim, visual, lby, twist, desync, pitch
end

local function peekCheck(st, e, now)
    local ticks = clamp(floor(gv(C.peek, 4)), 1, 6)
    local head = CACHE.serverHead or eyePos()
    local base = asVec3(entity.get_player_hitbox_position(e, "head"))
    if not head or not base then return end
    if (select(1, trace.line(head, base)) or 1) > 0.98 then return end
    for t = 1, ticks do
        local pr = asVec3(movement.predict_position(e, t))
        if pr then
            local f = select(1, trace.line(head, vec(pr.X, pr.Y + 4.4, pr.Z))) or 1
            if f > 0.98 then
                st.peekUntil = now + 0.45
                st.peekSide = -st.wallSide or 1
                break
            end
        end
    end
end

local function clearYaw(e, st)
    if st.override then
        pcall(plist.set, e, "Force body yaw", false)
        pcall(plist.set, e, "Override yaw offset", nil)
        pcall(plist.set, e, "Force body yaw value", nil)
        pcall(plist.set, e, "Force pitch", false)
        pcall(plist.set, e, "Force pitch value", nil)
        st.override = false
    end
end
local function applyYaw(e, st, yawOff, pitch)
    yawOff = norm(num(yawOff, 0))
    st.lastOffset = yawOff
    st.override = true
    pcall(plist.set, e, "Force body yaw", true)
    pcall(plist.set, e, "Override yaw offset", yawOff)
    pcall(plist.set, e, "Force body yaw value", yawOff)
    pcall(plist.set, e, "Override resolver", false)
    if finite(pitch) then
        pcall(plist.set, e, "Force pitch", true)
        pcall(plist.set, e, "Force pitch value", clamp(pitch, -89, 89))
    end
end

local function resolverSlice(now, tick)
    -- Own resolver owns every target: baseline engine resolver stays OFF.
    if gv(C.res_on, true) then
        pcall(rage.set_resolver_enabled, false)
    else
        pcall(rage.set_resolver_enabled, true)
        return
    end
    local enemies = entity.get_enemies()
    if #enemies == 0 then return end
    local idx = ((CACHE.cursorRes - 1) % #enemies) + 1
    CACHE.cursorRes = idx + 1
    local e = enemies[idx]
    if not e or not entity.is_alive(e) then return end
    local nm = entity.get_player_name(e)
    local isWL = nm ~= nil and WL[tostring(nm):lower()] == true
    pcall(plist.set, e, "Whitelist", isWL)
    local st = slotState(entity.get_player_slot(e))
    if isWL then clearYaw(e, st); return end

    if gv(C.res_force, false) == true then
        applyYaw(e, st, gv(C.res_angle, 58), nil)
        return
    end
    local info, anim, visual, lby, twist, desync, pitch = sampleEnemy(st, e, tick)
    local mode = gv(C.res_mode, "Adaptive")
    st.aaClass = classifyAA(st, tick)
    local wallSide = probeWallSide(st, e, tick)
    peekCheck(st, e, now)

    local hyps = solveHypotheses(st, e, info, anim, tick)
    probeEnvironment(st, e, eyePos(), hyps)
    local chosen = hyps[2] or { yawOffset = 0 }

    -- Class-specific hypothesis selection.
    if st.aaClass == "Jitter" or mode == "Jitter" then
        local pred = predictJitter(st, tick)
        if pred and not isBanned(st, pred, now) then
            chosen = { yawOffset = pred }
        else
            local j = (st.stage % #BRUTE_ANGLES) + 1
            chosen = { yawOffset = BRUTE_ANGLES[j] }
        end
    elseif st.aaClass == "Defensive" then
        local side = wallSide or (desync and sign(desync) ~= 0 and sign(desync)) or st.lastSide
        local cand = alignAngle(side * (st.maxYaw or 58))
        if not isBanned(st, cand, now) then chosen = { yawOffset = cand } end
    elseif (st.aaClass == "Delta" or st.aaClass == "Yaw AA" or mode == "Wall") and wallSide then
        local cand = alignAngle(-wallSide * (st.maxYaw or 58))
        if not isBanned(st, cand, now) then chosen = { yawOffset = cand } end
    elseif mode == "Skeet" and st.envBest and hyps[st.envBest] then
        chosen = hyps[st.envBest]
    end

    if now < (st.goodUntil or 0) and st.goodYaw and not isBanned(st, st.goodYaw, now) then
        chosen = { yawOffset = st.goodYaw }
    end
    if isBanned(st, chosen.yawOffset, now) then
        st.stage = pickNextStage(st, now, chosen.yawOffset)
        chosen = { yawOffset = BRUTE_ANGLES[st.stage] }
    end
    if twist and abs(twist) >= 12 and not isBanned(st, -twist, now) and st.misses > 0 then
        chosen = { yawOffset = alignAngle(-twist) }
    end
    local wantPitch = selectPitch(st, pitch, now)
    applyYaw(e, st, chosen.yawOffset, wantPitch)
    pcall(plist.set, e, "Override prefer body aim", st.misses >= clamp(floor(gv(C.res_baim, 2)), 0, 5) and "Force" or "-")
end

--====================================================================
-- 7. Anti-aim: functional per-tick yaw + choke loop
--====================================================================
local function threatExposure(head)
    if not head then CACHE.exposed = 0 return end
    local exposed = 0
    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local p = asVec3(entity.get_player_hitbox_position(e, "head"))
            if p and (select(1, trace.line(head, p)) or 1) > 0.98 then exposed += 1 end
        end
    end
    CACHE.exposed = exposed
    if gv(C.fa_peek, true) and exposed == 0 then
        for _, e in ipairs(entity.get_enemies()) do
            if entity.is_alive(e) then
                for t = 1, 3 do
                    local pr = asVec3(movement.predict_position(e, t))
                    if pr and (select(1, trace.line(head, vec(pr.X, pr.Y + 4.4, pr.Z))) or 1) > 0.98 then
                        pcall(aa.unchoke)
                        break
                    end
                end
            end
        end
    end
end

local function aaTick(now, tick)
    if not gv(C.aa_on, true) then pcall(aa.reset); return end
    local lim = clamp(floor(gv(C.fa_limit, 84)), 0, 84)
    local choke = clamp(floor(gv(C.fa_choke, 14)), 0, 14)
    local okI, info = pcall(aa.get_info)
    info = okI and info or {}
    local head = asVec3(info.server_head_pos) or eyePos()
    CACHE.serverHead = head
    threatExposure(head)

    local pitch = gv(C.aa_pitch, "Down")
    if pitch == "Off" then pitch = "Disabled" end
    pcall(aa.override_pitch, pitch)
    pcall(aa.override_body_yaw, gv(C.fa_desync, true))
    pcall(aa.override_desync_limits, lim, lim)
    pcall(aa.override_extended_angles_enabled, true)
    pcall(aa.override_extended_angles, clamp(floor(gv(C.fa_lean, 100)), -100, 100))
    pcall(aa.override_fake_pitch, gv(C.fa_pitch, true) and "Down" or "Disabled")
    pcall(aa.override_fake_pitch_angle, 20)

    local manual = 0
    if gv(C.aa_l, false) == true then manual = -90
    elseif gv(C.aa_r, false) == true then manual = 90
    elseif gv(C.aa_b, false) == true then manual = 180 end
    local _, camYaw = client.get_camera_angles_deg()
    camYaw = num(camYaw, 0)
    local mode = gv(C.aa_yaw, "Backward")
    local base = norm(camYaw + gv(C.aa_off, 180))
    if mode == "Freestanding" and head then
        local bestF, bestA = -1, base
        for i = 0, 15 do
            local a = (i - 7.5) * (TAU / 16)
            local f = select(1, trace.line(head, head + vec(-sin(a), 0, -cos(a)) * 48)) or 0
            if f > bestF then bestF, bestA = f, a * DEG end
        end
        base = bestA
    elseif mode == "At targets" and head then
        local sx, sz, w = 0, 0, 0
        for _, e in ipairs(entity.get_enemies()) do
            if entity.is_alive(e) then
                local p = asVec3(entity.get_player_hitbox_position(e, "head"))
                if p then
                    local wt = inv(max(4, dist3(head, p)))
                    sx += (p.X - head.X) * wt; sz += (p.Z - head.Z) * wt; w += wt
                end
            end
        end
        if w > 0 then base = atan2(-sx, -sz) * DEG end
    elseif mode == "Static" then
        base = gv(C.aa_off, 180)
    end
    if manual ~= 0 then base = norm(camYaw + manual) end

    pcall(aa.override_yaw_modifier, "Disabled")
    local jit = noise(tick) * clamp(floor(gv(C.aa_jit, 32)), 0, 90)
    local def = clamp(floor(gv(C.aa_def, 75)), 0, 100) / 100
    local flipPeriod = 0.18 - 0.10 * def
    local doFlick = CACHE.exposed > 0 and def > 0 and (now - AA_RT.lastFlick) >= flipPeriod
    if doFlick then
        AA_RT.lastFlick = now
        AA_RT.flick = -AA_RT.flick
        pcall(aa.override_pitch, AA_RT.flick > 0 and -89 or 89)
    end
    local flick = doFlick and (120 + 60 * def) * AA_RT.flick or 0
    pcall(aa.override_yaw, norm(base + jit + flick), "world")
    pcall(aa.override_yaw_offset, 0)

    local ik = gv(C.aa_inv, false) == true
    if ik ~= AA_RT.lastKey then
        AA_RT.lastKey = ik
        if ik then AA_RT.invert = not AA_RT.invert end
    end
    if CACHE.exposed > 0 and now - AA_RT.lastFlip > flipPeriod then
        AA_RT.lastFlip = now
        AA_RT.invert = not AA_RT.invert
    end
    local side = AA_RT.invert and 1 or -1
    pcall(aa.override_inverter, AA_RT.invert)
    if gv(C.fa_desync, true) then pcall(aa.override_desync, -lim * side, lim * side) end

    if not STOP.lagOff then
        local fl = gv(C.fa_lag, true) == true
        pcall(aa.override_fake_lag, fl)
        if fl then
            pcall(aa.override_fake_lag_limit, choke)
            pcall(aa.override_fake_lag_variability, gv(C.fa_var, true) == true and 45 or 0)
            local choked = num(info.choked_ticks, 0)
            if choke > 0 and choked >= choke then pcall(aa.unchoke)
            elseif gv(C.fa_tp, true) and now - AA_RT.lastTp > 0.45 and (info.defensive or CACHE.exposed == 0) then
                AA_RT.lastTp = now
                pcall(aa.force_teleport)
            end
        end
    end

    local wantDT = gv(C.dt, false) == true or gv(C.autodt, false) == true
    if wantDT and (BALL.canDT or true) then
        local okC, charge = pcall(rage.get_double_tap_charge)
        local okS, shifting = pcall(rage.is_double_tap_shifting)
        if okC and num(charge, 0) >= 14 and (not okS or shifting ~= true) then
            pcall(rage.shift_ticks, 14, true)
        end
    end
end

--====================================================================
-- 8. Events: own resolver feedback + spread statistics
--====================================================================
client.set_event_callback("aim_fire", function(e)
    if not e or e.id == nil then return end
    local t = e.player or e.target
    local slot = t and entity.get_player_slot(t)
    local st = slot and slotState(slot)
    BALL.lastFire = globals.curtime()
    BALL.bullets += 1
    local tick = floor(globals.curtime() * num(CACHE.tickrate, 64))
    STOP.lastShot = tick
    STOP.killUntil = globals.curtime() + 0.35
    SHOT[e.id] = {
        target = t, slot = slot, tick = tick,
        yawOff = st and st.lastOffset or 0,
        aaClass = st and st.aaClass or "Static",
        jPhase = st and st.jPhase or 0,
        stage = st and st.stage or 1,
        sigma = BALL.sigma,
    }
    local c = 0
    for _ in pairs(SHOT) do c += 1 end
    if c > 64 then for k in pairs(SHOT) do SHOT[k] = nil end end
end)

local function feedback(e, isHit)
    local m = e and e.id and SHOT[e.id]
    if not m or not m.target then return end
    local st = slotState(m.slot or entity.get_player_slot(m.target))
    st.shots += 1
    local now = globals.curtime()
    if isHit then
        st.misses = 0
        st.hits += 1
        st.stage = 1
        st.pitchStage = 1
        st.goodYaw = m.yawOff
        st.goodUntil = now + 2.5
        local cand = alignAngle(m.yawOff)
        st.banned[cand] = nil
        BALL.spreadMisses = max(0, BALL.spreadMisses - 1)
        BALL.penaltyBoost = max(0, BALL.penaltyBoost - 0.004)
        if st.aaClass == "Jitter" and m.jPhase ~= 0 then
            -- A hit on the predicted phase confirms it; a later miss flips it.
            st.jInvert = false
        end
    else
        local reason = tostring(e.reason or "")
        st.misses += 1
        if reason == "resolver" then
            banYaw(st, m.yawOff, now)
            st.stage = pickNextStage(st, now, m.yawOff)
            if st.aaClass == "Jitter" and st.misses >= 2 then
                st.jInvert = not st.jInvert
            end
        elseif reason == "spread" then
            BALL.spreadMisses = min(8, BALL.spreadMisses + 1)
            BALL.penaltyBoost = min(0.035, BALL.penaltyBoost + 0.004)
        elseif reason == "occlusion" then
            st.wallProbeTick = -100
        end
        if st.misses >= 2 then
            st.pitchStage = (st.pitchStage % #BRUTE_PITCH) + 1
        end
    end
end
client.set_event_callback("aim_hit", function(e) feedback(e, true) end)
client.set_event_callback("aim_miss", function(e) feedback(e, false) end)

local function cleanRound()
    for k in pairs(SHOT) do SHOT[k] = nil end
    restoreMove()
    for _, st in pairs(ST) do
        st.misses = 0; st.hits = 0; st.shots = 0; st.stage = 1; st.pitchStage = 1
        st.banned = {}; st.goodYaw = nil; st.goodUntil = 0
        st.yawHist = {}; st.desyncHist = {}; st.pitchHist = {}; st.twistHist = {}; st.defJumps = {}
        st.jPhase = 0; st.jFlipTick = nil; st.jRun = nil; st.jInvert = false
        st.wallSide = nil; st.wallProbeTick = -100; st.override = false; st.hbOverride = nil
        st.skeet = { hypotheses = {}, feetYaw = nil, attempts = {} }
    end
    CACHE.bestSlot = nil
    pcall(plist.reset_all)
    pcall(rage.set_resolver_enabled, gv(C.res_on, true) ~= true)
end
client.set_event_callback("round_start", cleanRound)
client.set_event_callback("shutdown", function()
    cleanRound()
    pcall(aa.reset)
    pcall(sounds.reset_hitsound)
    pcall(sounds.reset_killsound)
    pcall(clantag.reset)
end)

--====================================================================
-- 9. Main loop
--====================================================================
events.on_tick(function()
    local now = globals.curtime()
    local rt  = globals.realtime()
    local tick = floor(rt * num(CACHE.tickrate, 64))
    if rt - CACHE.lastPing > 0.5 then
        CACHE.lastPing = rt
        local ok, lat = pcall(client.latency)
        CACHE.ping = num(ok and lat or CACHE.ping, 0.03)
    end
    if rt - CACHE.lastWpn >= 0.1 then
        CACHE.lastWpn = rt
        weaponProbe()
    end
    local okFt, ft = pcall(globals.frametime)
    ballisticUpdate(now, okFt and ft or 0.015625)
    if rt - CACHE.lastRage >= 0.025 then
        CACHE.lastRage = rt
        rageTick(now)
    end
    if rt - CACHE.lastScore >= 0.025 then
        CACHE.lastScore = rt
        scoreSlice(now)
    end
    local origin = eyePos()
    autoStopTick(now, tick, origin)
    if rt - CACHE.lastRes >= 0.05 then
        CACHE.lastRes = rt
        resolverSlice(now, tick)
    end
    aaTick(now, tick)
end)

local okSrv, srv = pcall(client.get_server_info)
if okSrv and srv then
    CACHE.nospread = srv.nospread == true
    CACHE.tickrate = num(srv.tickrate, 64)
end
applySounds()
applyClantag()
pcall(loadConfig)
pcall(rage.set_resolver_enabled, gv(C.res_on, true) ~= true)
print("[dylan.cc] loaded | own resolver + own spread model + functional AA")
