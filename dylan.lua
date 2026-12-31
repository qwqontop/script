--[[
    dylan.cc
    Pure luapi-4.md API consumer. No visuals, no hooks, no remotes.

    Engine-first resolver:
      The native Adaptive resolver is NEVER disabled. We mirror its full
      ResolverState machine (twist history, jitter clusters, lby flick,
      defensive counter, freestanding probe, net_twist_exact, miss cycles),
      sync misses/side/cycle_index from rage.get_resolver_info, and only
      inject a temporary plist yaw-offset correction when the engine's
      choice is non-lethal while another hypothesis is. Otherwise control
      returns to the engine so all native branches keep running and learning.
]]

--====================================================================
-- 0. Utils
--====================================================================
local REQUIRED = {
    "menu", "aa", "rage", "plist", "entity", "client", "events",
    "globals", "weapon", "movement", "trace", "sounds", "clantag",
    "database", "notify", "Vector3",
}
local missing = {}
for _, name in ipairs(REQUIRED) do
    if _G[name] == nil then missing[#missing + 1] = name end
end
if #missing > 0 then
    print("[dylan.cc] missing API: " .. table.concat(missing, ", "))
else
    print("[dylan.cc] API ok (" .. #REQUIRED .. ")")
end

local TAU  = math.pi * 2
local RAD  = math.pi / 180
local DEG  = 180 / math.pi
local clamp = math.clamp or function(v, lo, hi) return v < lo and lo or (v > hi and hi or v) end
local floor = math.floor
local abs   = math.abs
local sqrt  = math.sqrt
local sin   = math.sin
local cos   = math.cos
local atan2 = math.atan2
local max   = math.max
local min   = math.min

local function norm(a)
    a = (a + 180) % 360 - 180
    return a
end
local function normR(a)
    return ((a + math.pi) % TAU + TAU) % TAU - math.pi
end
local function roundDeg(rad)
    return floor(rad * DEG + 0.5)
end
local function lerp(a, b, t)
    return a + (b - a) * t
end
local function num(v, d)
    return type(v) == "number" and v == v and v or d
end
local function gv(h, d)
    if not h or type(h.get) ~= "function" then return d end
    local ok, v = pcall(h.get, h)
    return ok and v ~= nil and v or d
end
local function sv(h, v)
    if h and type(h.set) == "function" then pcall(h.set, h, v) end
end
local function asVec3(v)
    if type(v) ~= "userdata" and type(v) ~= "table" then return nil end
    local ok, x, y, z = pcall(function() return v.X, v.Y, v.Z end)
    if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
        return v
    end
    local ok2, a, b, c = pcall(function() return v[1], v[2], v[3] end)
    if ok2 and type(a) == "number" and type(b) == "number" and type(c) == "number" then
        return Vector3.new(a, b, c)
    end
    return nil
end
local function vec(x, y, z)
    return Vector3.new(x or 0, y or 0, z or 0)
end
local function dist3(a, b)
    a, b = asVec3(a), asVec3(b)
    if not a or not b then return 0 end
    local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
    return sqrt(dx * dx + dy * dy + dz * dz)
end
local function localEye()
    local p = asVec3(entity.get_player_hitbox_position(entity.get_local_player(), "head"))
    if p then return p end
    local a, b, c = client.eye_position()
    if type(a) == "number" and type(b) == "number" and type(c) == "number" then
        return vec(a, b, c)
    end
    return asVec3(a)
end
local function localOrigin()
    return asVec3(entity.get_player_position(entity.get_local_player())) or localEye()
end

local HB_RADIUS = { head = 0.52, chest = 0.72, pelvis = 0.62, arms = 0.34, legs = 0.36 }
local BRUTE = { 86, -86, 58, -58, 29, -29, 0, 180 }

--====================================================================
-- 1. Ballistics (SharedEngine WeaponMath / PenetrationEngine)
--====================================================================
local function spreadSeed(shot, salt, yaw, pitch)
    local qy = floor(yaw * 10430.219195527361 + 0.5)
    local qp = floor(pitch * 20860.120081168538 + 0.5)
    local h = (salt * 374761393 + shot * 668265263 + qy * 2246822519 + qp * 3266489917) % 4294967296
    h = ((h % 65536) * 0x45d9f3b) % 4294967296
    h = ((h % 65536) * 0x45d9f3b) % 4294967296
    return floor(h % 256) + 1
end
local function uniformStream(seed)
    local s = (seed % 2147483647) + 1
    local lag = {}
    for i = 1, 32 do
        s = (s * 16807) % 2147483647
        lag[i] = (s - 1) / 2147483646
    end
    local idx = 0
    return function(lo, hi)
        idx = (idx % 32) + 1
        s = (s * 16807) % 2147483647
        local u = (lag[idx] + (s - 1) / 2147483646) * 0.5
        lag[idx] = u
        return lo + (hi - lo) * u
    end
end
local function angleBasis(yaw, pitch)
    local sy, cy = sin(yaw), cos(yaw)
    local sp, cp = sin(pitch), cos(pitch)
    local fx, fy, fz = sy * cp, sp, -cy * cp
    local rx, ry, rz = cy, 0, sy
    local ux, uy, uz = -sy * sp, cp, cy * sp
    return fx, fy, fz, rx, ry, rz, ux, uy, uz
end
local function dirToAngles(dx, dy, dz)
    return atan2(dx, -dz), atan2(dy, max(0.000001, sqrt(dx * dx + dz * dz)))
end
local function spreadDirection(yaw, pitch, seed, inacc, spread)
    local rng = uniformStream(seed)
    local a = rng(0, TAU)
    local r = sqrt(max(0, rng(0, 1))) * (inacc + spread)
    local ox, oy = cos(a) * r, sin(a) * r
    local fx, fy, fz, rx, ry, rz, ux, uy, uz = angleBasis(yaw, pitch)
    local ax, ay, az = fx + rx * ox + ux * oy,
                       fy + ry * ox + uy * oy,
                       fz + rz * ox + uz * oy
    local m = max(0.000001, sqrt(ax * ax + ay * ay + az * az))
    return ax / m, ay / m, az / m, ox, oy
end
local function engineSpread(base, scoped, duck)
    local k = duck and 0.75 or (scoped and 0.55 or 0.85)
    return num(base, 0) * k
end
local function accuracyRecover(inacc, floorInacc, recovery, dt)
    return floorInacc + max(0, inacc - floorInacc) * math.exp(-max(0, recovery) * max(0, dt))
end
local function accuracyWaitTicks(inacc, floorInacc, recovery, target)
    if inacc <= target then return 0 end
    if recovery <= 0.000001 then return 99 end
    local ratio = max(0.000001, (target - floorInacc) / max(0.000001, inacc - floorInacc))
    if ratio >= 1 then return 0 end
    return clamp(floor(-math.log(ratio) / recovery * 64) + 1, 0, 99)
end
local HC_COEFFS = {
    0.1586, 0.4812, 0.8086, 1.0932, 1.3266, 1.5003, 1.6114, 1.6598,
    1.6483, 1.5828, 1.4736, 1.3324, 1.1711, 1.0020, 0.8381, 0.6898,
    0.5614, 0.4511, 0.3582, 0.2812,
}
local function modelHitchance(inacc, spread, radius, dist)
    local total = inacc + spread
    if total <= 0.0000001 then return 100 end
    local q = math.atan2(radius, max(1, dist)) / total
    local sum = 0
    for i = 1, #HC_COEFFS do
        local z = q * HC_COEFFS[i] * 1.65
        sum = sum + (z >= 1 and 1 or (z <= -1 and 0 or (z * 0.5 + 0.5)))
    end
    return clamp(sum / #HC_COEFFS * 200, 0, 100)
end
local Y_QUANT, P_QUANT = 10430.219195527361, 20860.120081168538
local function inverseSpread(origin, target, seed, inacc, spread, maxIter)
    origin, target = asVec3(origin), asVec3(target)
    if not origin or not target then return nil end
    local tx, ty, tz = target.X - origin.X, target.Y - origin.Y, target.Z - origin.Z
    local dist = sqrt(tx * tx + ty * ty + tz * tz)
    if dist < 0.001 then return nil end
    local dx0, dy0, dz0 = tx / dist, ty / dist, tz / dist
    local yaw0, pitch0 = dirToAngles(dx0, dy0, dz0)
    if inacc <= 0.000001 and spread <= 0.000001 then return yaw0, pitch0, 0 end
    local tick = floor(globals.tickcount() or 0) % 65536
    local bestYaw, bestPitch, bestOff = yaw0, pitch0, math.huge
    local cy, cp = yaw0, pitch0
    for _ = 1, (maxIter or 4) do
        local s = spreadSeed(tick, seed, cy, cp)
        local _, _, _, ox, oy = spreadDirection(cy, cp, s, inacc, spread)
        local _, _, _, rx, ry, rz, ux, uy, uz = angleBasis(cy, cp)
        local vx, vy, vz = dx0 - (rx * ox + ux * oy),
                           dy0 - (ry * ox + uy * oy),
                           dz0 - (rz * ox + uz * oy)
        local vm = sqrt(vx * vx + vy * vy + vz * vz)
        if vm < 0.000001 then break end
        local ny, np = dirToAngles(vx / vm, vy / vm, vz / vm)
        local ns = spreadSeed(tick, seed, ny, np)
        local ax, ay, az = spreadDirection(ny, np, ns, inacc, spread)
        local off = dist * sqrt(max(0, 2 - 2 * clamp(ax * dx0 + ay * dy0 + az * dz0, -1, 1)))
        if off < bestOff then bestYaw, bestPitch, bestOff = ny, np, off end
        if off <= 0.001 then break end
        cy, cp = lerp(cy, ny, 0.8), lerp(cp, np, 0.8)
    end
    local yStep, pStep = 1 / Y_QUANT, 1 / P_QUANT
    for yi = -2, 2 do
        local y = bestYaw + yi * yStep
        for pi = -2, 2 do
            local p = clamp(bestPitch + pi * pStep, -1.54, 1.54)
            local s = spreadSeed(tick, seed, y, p)
            local ax, ay, az = spreadDirection(y, p, s, inacc, spread)
            local off = dist * sqrt(max(0, 2 - 2 * clamp(ax * dx0 + ay * dy0 + az * dz0, -1, 1)))
            if off < bestOff then bestYaw, bestPitch, bestOff = y, p, off end
        end
    end
    return bestYaw, bestPitch, bestOff
end

--====================================================================
-- 2. Menu (short labels, validated slider / keybind parameters)
--====================================================================
-- Engine sec:new_slider(name, min, max, default, decimals, suffix, callback).
-- Its fallback uses `p112 or (p110 or 0)`, so default=0 gets swallowed;
-- we clamp default into [min,max] and keep decimals/suffix strictly typed.
local function SL(sec, name, lo, hi, def, suffix)
    lo, hi = num(lo, 0), num(hi, 100)
    if hi <= lo then hi = lo + 1 end
    def = clamp(num(def, lo), lo, hi)
    return sec:new_slider(name, lo, hi, def, 0, suffix or "")
end
-- Engine sec:new_keybind(name, mode, key, callback): key is 3rd arg;
-- omitting it leaves Key="NONE" and no hotkey is displayed.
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

C.on         = S_RAGE:new_toggle("Enabled", true)
C.mindmg     = SL(S_RAGE, "Min damage", 1, 100, 1)
C.hc         = SL(S_RAGE, "Hitchance", 0, 100, 55, "%")
C.sel        = S_RAGE:new_combobox("Target",
    { "Highest damage", "Near crosshair", "Best hitchance", "Cycle" }, "Highest damage")
C.baim       = KB(S_RAGE, "Body aim", "Hold", "X")
C.dt         = KB(S_RAGE, "Double tap", "Hold", "G")
C.gate       = S_RAGE:new_toggle("Precision gate", true)

C.hb_head    = S_HB:new_toggle("Head", true)
C.hb_chest   = S_HB:new_toggle("Chest", true)
C.hb_pelvis  = S_HB:new_toggle("Pelvis", true)
C.hb_arms    = S_HB:new_toggle("Arms", false)
C.hb_legs    = S_HB:new_toggle("Legs", false)
C.mpscale    = SL(S_HB, "Multipoint", 0, 100, 55, "%")

C.aa_on      = S_AA:new_toggle("Enabled", true)
C.aa_yaw     = S_AA:new_combobox("Yaw",
    { "Auto", "Freestanding", "At targets", "Backward", "Static" }, "Auto")
C.aa_pitch   = S_AA:new_combobox("Pitch", { "Down", "Up", "Zero", "Off" }, "Down")
C.aa_offset  = SL(S_AA, "Offset", -180, 180, 180, "d")
C.aa_mod     = S_AA:new_combobox("Modifier",
    { "Auto", "Spin", "Sine", "Random", "3-Way", "5-Way", "Off" }, "Auto")
C.aa_modamt  = SL(S_AA, "Modifier amount", 0, 90, 24, "d")
C.aa_invert  = KB(S_AA, "Invert", "Toggle", "Q")
C.aa_l       = KB(S_AA, "Manual left", "Hold", "Z")
C.aa_r       = KB(S_AA, "Manual right", "Hold", "C")
C.aa_b       = KB(S_AA, "Manual back", "Hold", "V")

C.fa_desync  = S_FAKE:new_toggle("Desync", true)
C.fa_limit   = SL(S_FAKE, "Desync limit", 0, 86, 72, "d")
C.fa_lag     = S_FAKE:new_toggle("Fake lag", true)
C.fa_choke   = SL(S_FAKE, "Choke", 0, 14, 8)
C.fa_peek    = S_FAKE:new_toggle("Auto peek", true)

C.res_on     = S_RES:new_toggle("Enabled", true)
C.res_mode   = S_RES:new_combobox("Engine mode",
    { "Adaptive", "Freestanding", "Brute-force" }, "Adaptive")
C.res_fix    = S_RES:new_toggle("Auto correct", true)
C.res_miss   = SL(S_RES, "Miss limit", 1, 5, 1)
C.res_baim   = SL(S_RES, "BAim after", 0, 5, 2)
C.res_force  = KB(S_RES, "Force yaw", "Hold", "F")
C.res_angle  = SL(S_RES, "Forced angle", -180, 180, 58, "d")

C.wl         = S_LIST:new_textbox("Whitelist", "names, separated by comma")
C.snd_hs     = S_SND:new_combobox("Hit",
    { "Default", "skeet", "neverlose", "bell", "bubble", "pop", "ding", "sparkle", "click" }, "skeet")
C.snd_ks     = S_SND:new_combobox("Kill",
    { "Default", "fatality", "skeet", "bell", "metallic", "glass", "zap" }, "fatality")
C.tag        = S_SND:new_textbox("Clantag", "dylan.cc")
C.cfg_name   = S_CFG:new_textbox("Name", "default")
C.cfg_save   = S_CFG:new_button("Save", function() end)
C.cfg_load   = S_CFG:new_button("Load", function() end)

--====================================================================
-- 3. State / sounds / clantag / config
--====================================================================
local ST = {}        -- engine-mirror ResolverState per slot
local BALL = { spread = 0, inacc = 0, floor = 0.003, wait = 0, nospread = false, seed = 1 }
local CACHE = {
    eye = nil, origin = nil, head = nil,
    residual = 0, target = nil,
    exposed = 0, peekETA = 99,
    aaYaw = 180, aaSide = 1,
    lastPlan = 0, lastRes = 0, lastAA = 0,
    resCursor = 1,
    modMode = nil, modAmt = nil, modFn = nil,
    chokeOnce = false,
}
local AA_RT = { invert = false, lastKey = false, lastFlip = 0, smoothYaw = 180 }
local SHOT_META = {}
local WL = {}

local function slotState(slot)
    slot = slot or 0
    local s = ST[slot]
    if not s then
        s = {
            misses = 0, cycleIndex = 1, side = 1, baseSide = 1,
            lastHitSide = nil, lastHitOffsetDeg = nil, lastHitTime = 0,
            lastEnemyPos = nil, lastEnemyTime = nil, resolvedSpeed = 0,
            isMoving = false, nextLbyUpdateTime = 0, lbyFlickActive = false,
            defensiveTicks = 0, defensiveActive = false,
            preDefensiveEyeYaw = nil, defensiveFlickYaw = nil,
            twistHistory = {}, twistHistoryIdx = 1, twistHistoryCount = 0,
            jitterDetected = false, jitterType = "none", jitterMean = 0, lastJitterTime = 0,
            jitterClusterPos = 1.01229, jitterClusterNeg = -1.01229,
            detectedMode = "init", lastResolvedOffsetDeg = 0,
            lastEyeYaw = nil, lastEyeYawTime = 0, lastTwist = nil,
            cachedTime = 0, cachedYaw = nil,
            weight = 1, overrideUntil = 0, overrideActive = false,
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
    if gv(C.snd_hs, "skeet") == "Default" then
        pcall(sounds.reset_hitsound)
    else
        pcall(sounds.override_hitsound, gv(C.snd_hs, "skeet"), 0.6, 1.0)
    end
    if gv(C.snd_ks, "fatality") == "Default" then
        pcall(sounds.reset_killsound)
    else
        pcall(sounds.override_killsound, gv(C.snd_ks, "fatality"), 0.7, 1.0)
    end
end
local function applyClantag()
    local t = tostring(gv(C.tag, "dylan.cc") or "")
    if t == "" then pcall(clantag.reset)
    else pcall(clantag.set, t, "marquee", 0.3) end
end
local configKeys = {}
for k in pairs(C) do
    if type(C[k]) == "table" and type(C[k].get) == "function" then
        configKeys[#configKeys + 1] = k
    end
end
local function cfgKey()
    return "dylan_cc_" .. tostring(gv(C.cfg_name, "default") or "default")
end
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
    refreshWhitelist()
    applySounds()
    applyClantag()
end
C.cfg_save:set_callback(saveConfig)
C.cfg_load:set_callback(loadConfig)
C.wl:set_callback(refreshWhitelist)
for _, k in ipairs({ "snd_hs", "snd_ks" }) do C[k]:set_callback(applySounds) end
C.tag:set_callback(applyClantag)

--====================================================================
-- 4. Engine-mirror resolver (m.dc GetResolvedEnemyYaw)
--    Engine stays enabled; we predict its branch, verify with the
--    authoritative penetration model, and inject only the corrections.
--====================================================================
local function syncFromEngine(s, enemy, slot)
    local ok, info = pcall(rage.get_resolver_info, enemy)
    if ok and type(info) == "table" then
        if type(info.misses) == "number" then s.misses = info.misses end
        if type(info.side_number) == "number" and info.side_number ~= 0 then
            s.side = info.side_number
            s.baseSide = info.side_number
        end
        if type(info.cycle_index) == "number" and info.cycle_index >= 1 then
            s.cycleIndex = info.cycle_index
        end
        if type(info.mode) == "string" then s.engineMode = info.mode end
    end
end

-- Mirror of engine m.dc.GetResolvedEnemyYaw, degrees in/out.
-- visualDeg: enemy visual eye yaw; twistDeg: net desync twist;
-- ePos/lPos: enemy and local world positions.
local function mirrorEngine(s, visualDeg, twistDeg, ePos, lPos, now, mode)
    local visual = visualDeg * RAD
    local twist = type(twistDeg) == "number" and twistDeg * RAD or nil
    if twist and twist ~= twist then twist = nil end
    local dtCached = now - s.cachedTime
    if s.cachedTime > 0 and dtCached < 0.015 and abs(normR(visual - s.cachedEyeYaw)) < 0.001
        and abs(normR((twist or 0) - (s.cachedNetTwist or 0))) < 0.001 then
        local eSame = (not ePos and not s.cachedEPos) or (ePos and s.cachedEPos and dist3(ePos, s.cachedEPos) < 0.3)
        local lSame = (not lPos and not s.cachedLPos) or (lPos and s.cachedLPos and dist3(lPos, s.cachedLPos) < 0.4)
        if eSame and lSame and s.cachedOffsetDeg ~= nil then
            return s.cachedOffsetDeg, s.detectedMode
        end
    end
    local function finish(offDeg, tag)
        s.cachedTime = now
        s.cachedEyeYaw = visual
        s.cachedNetTwist = twist
        s.cachedEPos = ePos
        s.cachedLPos = lPos
        s.detectedMode = tag
        s.lastResolvedOffsetDeg = offDeg
        s.cachedOffsetDeg = offDeg
        return offDeg, tag
    end

    -- 1. moving_lby
    local speed = 0
    if ePos then
        if s.lastEnemyPos and s.lastEnemyTime and now - s.lastEnemyTime > 0.001 then
            local d = now - s.lastEnemyTime
            if d < 0.35 then
                speed = sqrt((ePos.X - s.lastEnemyPos.X) ^ 2 + (ePos.Z - s.lastEnemyPos.Z) ^ 2) / d
            end
        end
        s.lastEnemyPos, s.lastEnemyTime = ePos, now
        s.resolvedSpeed = speed
    end
    if speed > 1.2 then
        s.isMoving, s.lastMoveTime = true, now
        s.nextLbyUpdateTime = now + 0.22
        s.lbyFlickActive = false
        return finish(0, "moving_lby")
    end
    if s.isMoving then
        s.isMoving = false
        s.nextLbyUpdateTime = now + 0.22
    end
    -- 2. lby_update_predict
    if s.nextLbyUpdateTime > 0 and s.nextLbyUpdateTime <= now then
        if now - s.nextLbyUpdateTime < 0.12 then
            s.lbyFlickActive = true
            return finish(0, "lby_update_predict")
        end
        s.lbyFlickActive = false
        s.nextLbyUpdateTime = now + 1.1
    end
    -- 3. yaw_flick -> defensive_counter
    local dEye = s.lastEyeYaw == nil and 0 or normR(visual - s.lastEyeYaw)
    if s.lastEyeYaw == nil or abs(dEye) <= 1.745 then
        if s.defensiveTicks > 0 then
            s.defensiveTicks -= 1
            if s.defensiveTicks <= 0 then
                s.defensiveActive = false
                s.preDefensiveEyeYaw = nil
            end
        else
            s.defensiveActive = false
        end
    else
        s.defensiveTicks = 5
        s.defensiveActive = true
        s.defensiveFlickYaw = visualDeg
        if s.preDefensiveEyeYaw == nil or now - s.lastEyeYawTime > 0.4 then
            s.preDefensiveEyeYaw = s.lastEyeYaw
        end
    end
    s.lastEyeYaw, s.lastEyeYawTime = visual, now
    if s.defensiveActive and s.preDefensiveEyeYaw ~= nil then
        local sd = s.side == 0 and 1 or s.side
        local m = s.misses % 4
        if m == 0 then
            return finish(sd * 58, "defensive_counter")
        elseif m == 1 then
            return finish(-sd * 58, "defensive_counter")
        elseif m == 2 then
            return finish(0, "defensive_counter")
        else
            return finish(-sd * 86, "defensive_counter")
        end
    end
    -- 4. twist history + jitter clustering
    local vDelta = normR(visual - (twist or visual))
    local sampled = twist or vDelta
    if sampled == sampled then
        local h = s.twistHistory
        local idx = s.twistHistoryIdx or 1
        h[idx] = sampled
        s.twistHistoryIdx = idx % 16 + 1
        s.twistHistoryCount = min(16, (s.twistHistoryCount or 0) + 1)
        if s.twistHistoryCount >= 4 then
            local sum, flips, posSum, negSum, posN, negN, prev = 0, 0, 0, 0, 0, 0, 0
            for i = 1, s.twistHistoryCount do
                local v = h[i] or 0
                sum += v
                local sg = v > 0.08 and 1 or (v < -0.08 and -1 or 0)
                if sg > 0 then posSum += v; posN += 1
                elseif sg < 0 then negSum += v; negN += 1 end
                if prev ~= 0 and sg ~= 0 and sg ~= prev then flips += 1 end
                if sg ~= 0 then prev = sg end
            end
            local ratio = flips / max(1, s.twistHistoryCount - 1)
            if flips >= 2 and posN > 0 and negN > 0 then
                s.jitterDetected = true
                s.lastJitterTime = now
                s.jitterMean = sum / s.twistHistoryCount
                s.jitterClusterPos = posSum / posN
                s.jitterClusterNeg = negSum / negN
                s.jitterType = ratio > 0.65 and "2way" or (ratio > 0.35 and "delayed" or "random")
            elseif now - s.lastJitterTime > 1.2 then
                s.jitterDetected = false
                s.jitterType = "none"
            end
        end
        s.lastTwist = twist
    end
    local hasTwist = (twist ~= nil and abs(twist) >= 0.12) or abs(vDelta) >= 0.15 or s.jitterDetected
    -- 5. no_desync
    if not hasTwist then
        s.side, s.baseSide = 0, 0
        return finish(0, "no_desync")
    end
    -- 6. jitter branches
    if s.jitterDetected and s.jitterType ~= "none" then
        local jm = s.misses % 5
        local pos = roundDeg(s.jitterClusterPos)
        local neg = roundDeg(s.jitterClusterNeg)
        if jm == 0 then
            if s.jitterType == "2way" and s.lastHitOffsetDeg ~= nil and now - s.lastHitTime < 0.25 then
                return finish(-s.lastHitOffsetDeg, "jitter_phase_flip")
            elseif s.lastHitOffsetDeg == nil or now - s.lastHitTime >= 4 then
                local sg = (twist and twist > 0.08) and 1 or ((twist and twist < -0.08) and -1 or 1)
                return finish(sg > 0 and -pos or -neg, "jitter_phase_predict")
            end
            return finish(s.lastHitOffsetDeg or 0, "jitter_hit_memory")
        elseif jm == 1 then
            local sg = s.jitterType == "2way"
                and ((twist and twist > 0.08) and 1 or ((twist and twist < -0.08) and -1 or 1))
                or (((s.lastResolvedOffsetDeg or 58) > 0) and 1 or -1)
            return finish(sg > 0 and (neg >= 0 and -84 or neg) or (pos <= 0 and 84 or pos), "jitter_cluster_flip")
        elseif jm == 2 and s.jitterType ~= "2way" then
            return finish(clamp(-roundDeg(s.jitterMean or 0), -35, 35), "jitter_center_mean")
        elseif jm == 2 then
            local sg = (twist and twist > 0.08) and 1 or ((twist and twist < -0.08) and -1 or 1)
            return finish(sg > 0 and (neg >= 0 and -84 or neg) or (pos <= 0 and 84 or pos), "jitter_2way_recover")
        elseif jm == 3 then
            return finish(84, "jitter_max_pos")
        end
        return finish(-84, "jitter_max_neg")
    end
    -- 7. Adaptive / Freestanding / Brute-force
    local big = (twist ~= nil and abs(twist) >= 1.25) or abs(vDelta) >= 1.25
    local maxOff = big and 86 or 58
    if mode == "Brute-force" then
        local a = BRUTE[((s.cycleIndex - 1) % #BRUTE) + 1]
        return finish(a, "bruteforce")
    end
    local m = s.misses % 6
    if m == 0 then
        local lby = s.enemy and num(entity.get_player_lby_deg(s.enemy), visualDeg) or num(s.lbyDeg, visualDeg)
        local fsSide = 0
        if ePos and lPos and abs(norm(lby - visualDeg)) > 12 then
            fsSide = norm(lby - visualDeg) > 0 and -1 or 1
        end
        if fsSide ~= 0 then
            s.side, s.baseSide = fsSide, fsSide
            return finish(fsSide * maxOff, "freestanding")
        elseif s.lastHitSide ~= nil and now - s.lastHitTime < 5 then
            s.side, s.baseSide = s.lastHitSide, s.lastHitSide
            return finish(s.lastHitOffsetDeg or (s.side * maxOff), "memory_hit")
        elseif twist ~= nil and abs(twist) >= 0.12 then
            local sg = twist > 0 and -1 or 1
            s.side, s.baseSide = sg, sg
            return finish(clamp(-roundDeg(twist), -86, 86), "net_twist_exact")
        elseif vDelta > 0.25 then
            s.side, s.baseSide = -1, -1
            return finish(-maxOff, "vdelta_invert")
        elseif vDelta < -0.25 then
            s.side, s.baseSide = 1, 1
            return finish(maxOff, "vdelta_direct")
        end
        s.side = s.baseSide or 1
        return finish(s.side * maxOff, "stand_default")
    elseif m == 1 then
        local b = s.baseSide or s.side or 1
        s.side = -b
        return finish(-b * maxOff, "flip_limit")
    elseif m == 2 then
        return finish((s.baseSide or 1) * 84, "max_limit_84")
    elseif m == 3 then
        return finish(-(s.baseSide or 1) * 84, "max_limit_inv_84")
    elseif m == 4 then
        return finish(0, "center_zero")
    end
    return finish((s.baseSide or 1) * 29, "low_delta_29")
end

local function releaseOverrides()
    for _, e in ipairs(entity.get_enemies()) do
        local slot = entity.get_player_slot(e)
        local s = slotState(slot)
        if s.overrideActive then
            pcall(plist.set, e, "Override yaw offset", nil)
            s.overrideActive = false
        end
    end
end

-- Cheap per-enemy mirror refresh: keeps 16-sample twist history, speed and
-- lby-flick windows accurate for every slot (pure math, no penetration calls).
local function mirrorAll(now, mode)
    for _, enemy in ipairs(entity.get_enemies()) do
        if entity.is_alive(enemy) then
            local slot = entity.get_player_slot(enemy)
            local s = slotState(slot)
            s.enemy = enemy
            syncFromEngine(s, enemy, slot)
            local okA, anim = pcall(entity.get_anim_state, enemy)
            local visualDeg = okA and anim and num(anim.eye_angles_y, 0)
                or num(entity.get_prop(enemy, "eye_angles_y"), 0)
            local twistDeg = num(entity.get_player_twist_deg(enemy), nil)
            local lbyDeg = num(entity.get_player_lby_deg(enemy), visualDeg)
            local ePos = asVec3(entity.get_player_position(enemy))
            s.visualDeg, s.twistDeg, s.lbyDeg, s.ePos = visualDeg, twistDeg, lbyDeg, ePos
            local pred, tag = mirrorEngine(s, visualDeg, twistDeg, ePos, CACHE.origin, now, mode)
            s.pred, s.tag = pred, tag
        end
    end
end

local function resolverSlice(now)
    -- Engine baseline resolver is authoritative and must remain enabled.
    local enabled = true
    local okE, isOn = pcall(rage.is_resolver_enabled)
    if okE then enabled = isOn == true end
    if not enabled then pcall(rage.set_resolver_enabled, true) end
    local mode = gv(C.res_mode, "Adaptive")
    pcall(rage.set_resolver_mode, mode)
    pcall(rage.set_resolver_miss_limit, clamp(floor(gv(C.res_miss, 1)), 1, 5))
    pcall(rage.set_resolver_baim_after_misses, clamp(floor(gv(C.res_baim, 2)), 0, 5))

    if not gv(C.res_on, true) then
        releaseOverrides()
        return
    end
    local enemies = entity.get_enemies()
    if #enemies == 0 then return end
    mirrorAll(now, mode)

    local idx = ((CACHE.resCursor - 1) % #enemies) + 1
    CACHE.resCursor = idx + 1
    local enemy = enemies[idx]
    if not entity.is_alive(enemy) then return end
    local slot = entity.get_player_slot(enemy)
    local s = slotState(slot)

    local name = entity.get_player_name(enemy)
    local isWL = name ~= nil and WL[tostring(name):lower()] == true
    pcall(plist.set, enemy, "Whitelist", isWL)
    if isWL then
        if s.overrideActive then
            pcall(plist.set, enemy, "Override yaw offset", nil)
            s.overrideActive = false
        end
        return
    end

    if gv(C.res_force, false) == true then
        pcall(plist.set, enemy, "Override yaw offset", gv(C.res_angle, 58))
        s.overrideActive = true
        s.overrideUntil = now + 0.25
        return
    end
    if s.overrideActive and now >= s.overrideUntil then
        pcall(plist.set, enemy, "Override yaw offset", nil)
        s.overrideActive = false
    end

    if not gv(C.res_fix, true) then return end
    local pred, tag = s.pred, s.tag
    if pred == nil then return end
    local hp = num(entity.get_player_health(enemy), 100)
    local origin = CACHE.eye or localEye()
    local minDmg = clamp(gv(C.mindmg, 1), 1, 100)
    local hb = (s.misses >= clamp(floor(gv(C.res_baim, 2)), 0, 5)) and "chest" or "head"

    -- Candidate set: engine prediction first, then its native transition.
    local cands = { pred }
    local alt = -pred
    if tag == "center_zero" then alt = (s.baseSide or 1) * 58 end
    if abs(norm(alt - pred)) > 5 then cands[#cands + 1] = alt end

    -- At most 2 authoritative penetration queries per slice.
    local bestA, bestScore = pred, -1e9
    local predScore = -1e9
    for i = 1, min(2, #cands) do
        local a = cands[i]
        local dmg = 0
        local okD, d, isWB = pcall(rage.get_damage, origin, enemy, hb)
        if okD then dmg = num(d, 0) end
        local hc = 0
        local okH, h = pcall(rage.get_hitchance, enemy, hb)
        if okH then hc = num(h, 0) end
        local lethal = dmg >= hp and (not isWB or dmg >= minDmg)
        local score = (lethal and 80 or 0)
            + min(dmg, hp) * 0.55 + hc * 0.25
            - (isWB and 10 or 0)
            + (a == s.lastHitOffsetDeg and 18 or 0)
            - s.misses * 1.5
        if i == 1 then predScore = score end
        if score > bestScore then bestScore, bestA = score, a end
    end

    -- Only override when the engine's own choice is clearly non-lethal and
    -- an alternative wins by a real margin; otherwise hand control back.
    if bestA ~= pred and bestScore > predScore + 14 and bestScore >= 60 then
        pcall(plist.set, enemy, "Override yaw offset", bestA)
        s.overrideActive = true
        s.overrideUntil = now + 0.30
        s.lastHitOffsetDeg = nil
    elseif s.overrideActive and now >= s.overrideUntil - 0.05 then
        pcall(plist.set, enemy, "Override yaw offset", nil)
        s.overrideActive = false
    end
end

--====================================================================
-- 5. Precision RAGE gate (soft thresholds, engine aimbot stays live)
--====================================================================
local function activeHitboxes()
    local out = {}
    if gv(C.hb_head, true) then out[#out + 1] = "head" end
    if gv(C.hb_chest, true) then out[#out + 1] = "chest" end
    if gv(C.hb_pelvis, true) then out[#out + 1] = "pelvis" end
    if gv(C.hb_arms, false) then out[#out + 1] = "arms" end
    if gv(C.hb_legs, false) then out[#out + 1] = "legs" end
    if #out == 0 then out = { "head", "chest" } end
    return out
end

local function evaluateTarget(enemy, origin)
    if not enemy or not entity.is_alive(enemy) then return nil end
    local slot = entity.get_player_slot(enemy)
    local st = slotState(slot)
    local hp = num(entity.get_player_health(enemy), 100)
    local hbs = activeHitboxes()
    local inacc, spread, seed = BALL.inacc, BALL.spread, BALL.seed
    local radiusBonus = clamp(gv(C.mpscale, 55), 0, 100) * 0.0018
    local best = nil
    for i = 1, min(2, #hbs) do
        local hb = hbs[i]
        local pt = asVec3(entity.get_player_hitbox_position(enemy, hb))
        if pt then
            local dmg = 0
            local okD, d, isWB, walls = pcall(rage.get_damage, origin, enemy, hb)
            if okD then dmg = num(d, 0) end
            local authHc = 0
            local okH, h = pcall(rage.get_hitchance, enemy, hb)
            if okH then authHc = num(h, 0) end
            local radius = (HB_RADIUS[hb] or 0.5) + radiusBonus
            local tol = radius * 0.45
            local dist = dist3(origin, pt)
            if dist < 0.001 then continue end
            local dx, dy, dz = (pt.X - origin.X) / dist, (pt.Y - origin.Y) / dist, (pt.Z - origin.Z) / dist
            local invOff
            if BALL.nospread then
                invOff = 0
            elseif gv(C.gate, true) then
                local _, _, off = inverseSpread(origin, pt, seed, inacc, spread, 4)
                invOff = off or 0
            else
                invOff = (inacc + spread) * dist
            end
            local mHc = modelHitchance(inacc, spread, radius, dist)
            local hc = authHc > 0 and min(mHc, authHc) or mHc
            if isWB then hc = hc * 0.92 end
            local comp = clamp(1 - invOff / max(0.01, radius), 0, 1)
            local eff = dmg * (0.3 + 0.7 * comp)
            local lethal = eff >= max(gv(C.mindmg, 1), 1)
                and (eff >= hp or eff >= 45 or (hb == "head" and eff >= 30))
            local zero = BALL.nospread or invOff <= tol
            local wallOk = (not isWB) or (dmg >= max(gv(C.mindmg, 1), 1) and hc >= 15)
            local score = (eff >= hp and 60 or 0) + (lethal and 25 or 0)
                + (zero and 50 or 0) + (wallOk and 35 or 0)
                + dmg * 0.45 + hc * 0.25 - invOff * 20
            if not best or score > best.score then
                best = { enemy = enemy, slot = slot, st = st, hb = hb, hp = hp,
                    dmg = dmg, hc = hc, isWB = isWB and true or false,
                    walls = walls or 0, invOff = invOff, radius = radius,
                    lethal = lethal, zero = zero, wallOk = wallOk, score = score }
            end
        end
    end
    return best
end

local function applyGate(plan, now)
    local hcFloor = clamp(gv(C.hc, 55), 0, 100)
    local minDmg = clamp(gv(C.mindmg, 1), 1, 100)
    local hbs = activeHitboxes()
    pcall(rage.override_enabled, gv(C.on, true) == true)
    pcall(rage.override_target_selection, gv(C.sel, "Highest damage"))
    pcall(rage.override_force_baim, gv(C.baim, false) == true)
    pcall(rage.override_hitboxes, hbs)
    pcall(rage.override_hitbox_priority, hbs)

    if not plan or not gv(C.gate, true) then
        pcall(rage.override_min_damage, minDmg)
        pcall(rage.override_hitchance, 0)
        pcall(rage.override_force_safe_point, false)
        CACHE.residual, CACHE.target = 0, nil
        return
    end
    local c1 = plan.lethal and plan.dmg >= minDmg
    local c2 = plan.zero and plan.hc >= hcFloor * 0.5
    local c3 = plan.wallOk
    local open = c1 and c2 and c3
    CACHE.residual, CACHE.target = plan.invOff, plan.enemy
    local dynHc = open and clamp(max(1, min(hcFloor * 0.5, plan.hc)), 1, 100) or 100
    local dynMin = open and clamp(min(minDmg, max(1, floor(plan.dmg * 0.8))), 1, 100) or 101
    pcall(rage.override_hitchance, dynHc)
    pcall(rage.override_min_damage, dynMin)
    pcall(rage.override_force_safe_point, not plan.isWB)
    pcall(plist.set, plan.enemy, "Override min damage", dynMin)
    pcall(plist.set, plan.enemy, "Override hitboxes", { plan.hb, "chest" })
    if open and gv(C.dt, false) == true and pcall(rage.is_double_tap_charged) and rage.is_double_tap_charged() then
        pcall(rage.shift_ticks, 12)
    end
end

local function planTick()
    CACHE.origin = localOrigin()
    CACHE.eye = localEye()
    if not gv(C.on, true) then
        applyGate(nil)
        return
    end
    local cand = rage.get_target()
    local plan = cand and (cand.player or cand.target)
        and evaluateTarget(cand.player or cand.target, CACHE.origin or vec())
    if not plan then
        local enemies = entity.get_enemies()
        local bestScore = -1e9
        for i = 1, min(3, #enemies) do
            local e = enemies[i]
            if entity.is_alive(e) then
                local p = evaluateTarget(e, CACHE.origin or vec())
                if p and p.score > bestScore then bestScore, plan = p.score, p end
            end
        end
    end
    applyGate(plan)
end

--====================================================================
-- 6. Anti-Aim / Auto peek (cached threat scan, O(1) apply)
--====================================================================
local function buildModifier(mode, amt)
    if mode == "Off" then return "Disabled" end
    local a = clamp(num(amt, 24), 0, 90)
    if mode == "Spin" then return "Spin" end
    if mode == "Random" then return "Random" end
    if mode == "3-Way" then return "3-Way" end
    if mode == "5-Way" then return "5-Way" end
    if mode == "Sine" then return function(t) return sin(t * 2.8) * a end end
    return function(t)
        local risk = CACHE.exposed > 0 and 1.0 or (CACHE.peekETA <= 3 and 0.72 or 0.3)
        local amp = a * risk
        local ph = t * 0.61
        return sin(ph * 3.7) * sin(ph * 1.13) * amp
    end
end

local function scanThreats(now)
    local head = CACHE.head or localEye()
    if not head then CACHE.exposed, CACHE.peekETA = 0, 99 return end
    local exposed, minETA = 0, 99
    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local eHead = asVec3(entity.get_player_hitbox_position(e, "head"))
            if eHead then
                local f = trace.line(head, eHead) or 1
                local vis = f > 0.98
                if vis then exposed += 1 end
                if gv(C.fa_peek, true) and not vis then
                    for t = 1, 4 do
                        local pred = asVec3(movement.predict_position(e, t))
                        if pred then
                            local pf = trace.line(head, vec(pred.X, pred.Y + 4.4, pred.Z)) or 1
                            if pf > 0.98 then if t < minETA then minETA = t end; break end
                        end
                    end
                elseif vis then
                    minETA = 0
                end
            end
        end
    end
    CACHE.exposed, CACHE.peekETA = exposed, minETA
end

local function chooseYaw(now)
    local head = CACHE.head or localEye()
    local _, camYawDeg = client.get_camera_angles_deg()
    local base = num(camYawDeg, 0) + gv(C.aa_offset, 180)
    if not head then return norm(base), 1 end
    local origin = localOrigin() or head
    local lim = clamp(gv(C.fa_limit, 72), 0, 86)
    local threats = {}
    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local p = asVec3(entity.get_player_hitbox_position(e, "head"))
            if p then threats[#threats + 1] = { p = p, w = 1 / max(6, dist3(head, p)) } end
        end
    end
    local urgency = CACHE.peekETA <= 3 and 1.5 or 1.0
    local offsets = { -lim, -lim * 0.62, -lim * 0.28, 0, lim * 0.28, lim * 0.62, lim }
    local best, bestScore = 0, -1e9
    local camRad = num(camYawDeg, 0) * RAD
    for _, side in ipairs({ -1, 1 }) do
        for _, o in ipairs(offsets) do
            local delta = side * o
            local a = camRad + delta * RAD * 0.35
            local testHead = origin + vec(sin(a) * 1.2, 4.4, -cos(a) * 1.2)
            local exposure = 0
            for _, t in ipairs(threats) do
                if (trace.line(testHead, t.p) or 1) > 0.98 then exposure += t.w * urgency end
            end
            local score = -exposure * 110 + cos(delta * RAD * 3 + now * 2.3) * 0.35 + abs(delta) * 0.005
            if score > bestScore then bestScore, best = delta, score end
        end
    end
    local target = norm(base + best)
    AA_RT.smoothYaw = lerp(AA_RT.smoothYaw, target, 0.28)
    return norm(AA_RT.smoothYaw), best < 0 and -1 or 1
end

local function aaCacheUpdate(now)
    local pDeg, yDeg = client.get_camera_angles_deg()
    local okI, info = pcall(aa.get_info)
    CACHE.head = asVec3(okI and info and info.server_head_pos) or localEye()
    scanThreats(now)
    local mode = gv(C.aa_yaw, "Auto")
    local yaw, side = num(yDeg, 0) + gv(C.aa_offset, 180), 1
    if mode == "Auto" then
        yaw, side = chooseYaw(now)
    elseif mode == "Freestanding" and CACHE.head then
        local bestF, bestA = -1, yaw
        local base = num(yDeg, 0) * RAD
        for i = 0, 11 do
            local a = base + (i - 5.5) * (TAU / 12)
            local dir = vec(-sin(a), 0, -cos(a))
            local f = trace.line(CACHE.head, CACHE.head + dir * 42) or 0
            if f > bestF then bestF, bestA = f, a * DEG end
        end
        yaw = norm(bestA)
    elseif mode == "At targets" and CACHE.head then
        local sx, sz, w = 0, 0, 0
        for _, e in ipairs(entity.get_enemies()) do
            if entity.is_alive(e) then
                local p = asVec3(entity.get_player_hitbox_position(e, "head"))
                if p then
                    local wt = 1 / max(4, dist3(CACHE.head, p))
                    sx += (p.X - CACHE.head.X) * wt; sz += (p.Z - CACHE.head.Z) * wt; w += wt
                end
            end
        end
        if w > 0 then yaw = norm(atan2(-sx, -sz) * DEG) end
    elseif mode == "Backward" then
        yaw = norm(num(yDeg, 0) + 180)
    end
    CACHE.aaYaw, CACHE.aaSide = norm(yaw), side
end

local function aaApply(now)
    if not gv(C.aa_on, true) then
        pcall(aa.reset)
        return
    end
    local pitch = gv(C.aa_pitch, "Down")
    if pitch == "Off" then pitch = "Disabled" end
    pcall(aa.override_pitch, pitch)
    local lim = clamp(gv(C.fa_limit, 72), 0, 86)
    pcall(aa.override_body_yaw, gv(C.fa_desync, true))
    pcall(aa.override_desync_limits, lim, lim)
    pcall(aa.override_yaw, CACHE.aaYaw, "world")
    pcall(aa.override_yaw_offset, 0)

    local manual = 0
    if gv(C.aa_l, false) == true then manual = -90
    elseif gv(C.aa_r, false) == true then manual = 90
    elseif gv(C.aa_b, false) == true then manual = 180 end
    if manual ~= 0 then pcall(aa.override_yaw_offset, manual) end

    local ik = gv(C.aa_invert, false) == true
    if ik ~= AA_RT.lastKey then
        AA_RT.lastKey = ik
        if ik then AA_RT.invert = not AA_RT.invert end
    end
    pcall(aa.override_inverter, (AA_RT.invert and -CACHE.aaSide or CACHE.aaSide) < 0)

    local fl = gv(C.fa_lag, true) == true
    pcall(aa.override_fake_lag, fl)
    if fl then
        local choke = clamp(floor(gv(C.fa_choke, 8)), 0, 14)
        if gv(C.fa_peek, true) and CACHE.peekETA <= 2 and CACHE.exposed == 0 then
            choke = min(14, choke + 3)
        end
        pcall(aa.override_fake_lag_limit, choke)
        pcall(aa.override_fake_lag_variability, 25)
    end

    local m = gv(C.aa_mod, "Auto")
    local amt = gv(C.aa_modamt, 24)
    if m ~= CACHE.modMode or amt ~= CACHE.modAmt then
        CACHE.modMode, CACHE.modAmt = m, amt
        CACHE.modFn = buildModifier(m, amt)
    end
    pcall(aa.override_yaw_modifier, CACHE.modFn)

    if gv(C.fa_peek, true) and CACHE.peekETA <= 1 and CACHE.exposed > 0
        and now - AA_RT.lastFlip > 0.22 then
        AA_RT.lastFlip = now
        AA_RT.invert = not AA_RT.invert
        pcall(aa.override_inverter, AA_RT.invert)
        CACHE.chokeOnce = true
    end
    if CACHE.chokeOnce then
        CACHE.chokeOnce = false
        pcall(aa.unchoke)
    end
end

--====================================================================
-- 7. Events (engine state feedback)
--====================================================================
client.set_event_callback("aim_fire", function(e)
    if not e or e.id == nil then return end
    local target = e.player or e.target
    local slot = target and entity.get_player_slot(target)
    local s = slot and slotState(slot)
    SHOT_META[e.id] = {
        target = target, slot = slot,
        offset = (s and s.overrideActive and plist.get and plist.get(target, "Override yaw offset")) or (s and s.cachedOffsetDeg) or 0,
        predicted = s and s.cachedOffsetDeg or 0,
        engineOffset = -num(e.resolved_yaw_offset, 0),
        hitbox = e.hitbox,
    }
    local c = 0
    for _ in pairs(SHOT_META) do c += 1 end
    if c > 64 then for k in pairs(SHOT_META) do SHOT_META[k] = nil end end
end)

client.set_event_callback("aim_hit", function(e)
    local meta = e and e.id and SHOT_META[e.id]
    if meta and meta.target then
        local s = slotState(entity.get_player_slot(meta.target))
        s.misses = 0
        s.cycleIndex = 1
        s.lastHitSide = s.side
        s.lastHitOffsetDeg = meta.offset ~= 0 and meta.offset or meta.engineOffset
        s.lastHitTime = globals.curtime()
        s.weight = clamp(s.weight * 1.35, 0.5, 3)
        if s.overrideActive then
            pcall(plist.set, meta.target, "Override yaw offset", nil)
            s.overrideActive = false
        end
        pcall(rage.reset_resolver_state, meta.target)
    end
end)

client.set_event_callback("aim_miss", function(e)
    local meta = e and e.id and SHOT_META[e.id]
    local reason = tostring(e and e.reason or "")
    if meta and meta.target then
        local s = slotState(meta.slot or entity.get_player_slot(meta.target))
        if reason == "resolver" then
            s.misses += 1
            s.cycleIndex += 1
            s.weight = clamp(s.weight * 0.7, 0.5, 3)
            -- If the engine's own offset disagreed with our mirror prediction,
            -- re-seed the mirror cache so the next slice stays in sync.
            if abs(norm(meta.engineOffset - meta.predicted)) > 25 then
                s.cachedTime = 0
                s.cachedOffsetDeg = nil
            end
        elseif reason == "occlusion" then
            s.misses += 1
        end
    end
end)

client.set_event_callback("round_start", function()
    for k in pairs(SHOT_META) do SHOT_META[k] = nil end
    for _, s in pairs(ST) do
        s.cachedTime = 0
        s.cachedOffsetDeg = nil
        s.overrideActive = false
        s.overrideUntil = 0
        s.weight = 1
    end
    pcall(rage.set_resolver_enabled, true)
    pcall(rage.set_resolver_mode, gv(C.res_mode, "Adaptive"))
end)

client.set_event_callback("shutdown", function()
    releaseOverrides()
    pcall(rage.set_resolver_enabled, true)
    pcall(aa.reset)
    pcall(sounds.reset_hitsound)
    pcall(sounds.reset_killsound)
    pcall(clantag.reset)
end)

--====================================================================
-- 8. Main loop (O(1) per tick, time-sliced analysis)
--====================================================================
events.on_tick(function()
    local now = globals.curtime()
    local rt = globals.realtime()
    local dt = num(globals.frametime(), 0.015625)

    if rt - CACHE.lastPlan >= 0.05 then
        CACHE.lastPlan = rt
        local srv = client.get_server_info()
        BALL.nospread = srv and srv.nospread == true or false
        BALL.seed = num(weapon.get_seed(), 1)
        local rawSpread = num(weapon.get_spread(), 0)
        local rawInacc = num(weapon.get_inaccuracy(), 0)
        BALL.spread = engineSpread(rawSpread, weapon.is_scoped() == true, movement.is_ducking() == true)
        BALL.floor = movement.is_ducking() == true and 0.0015 or 0.003
        local recovery = movement.is_ducking() == true and 0.38 or 0.62
        BALL.inacc = accuracyRecover(max(rawInacc, BALL.floor), BALL.floor, recovery, dt)
        local targetInacc = BALL.floor + (rawInacc - BALL.floor) * 0.90 + BALL.spread * 0.1
        BALL.wait = BALL.nospread and 0 or min(12, accuracyWaitTicks(rawInacc, BALL.floor, recovery, targetInacc))
        planTick()
    end
    if rt - CACHE.lastRes >= 0.12 then
        CACHE.lastRes = rt
        resolverSlice(now)
    end
    if rt - CACHE.lastAA >= 0.10 then
        CACHE.lastAA = rt
        aaCacheUpdate(now)
    end
    aaApply(now)
end)

-- Startup: native engine resolver stays ON.
pcall(rage.set_resolver_enabled, true)
pcall(rage.set_resolver_mode, gv(C.res_mode, "Adaptive"))
pcall(rage.set_resolver_miss_limit, clamp(floor(gv(C.res_miss, 1)), 1, 5))
pcall(rage.set_resolver_baim_after_misses, clamp(floor(gv(C.res_baim, 2)), 0, 5))
applySounds()
applyClantag()
pcall(loadConfig)
CACHE.aaYaw = num(select(2, client.get_camera_angles_deg()), 0) + 180
AA_RT.smoothYaw = CACHE.aaYaw
print("[dylan.cc] loaded | engine resolver + mirror correction")
