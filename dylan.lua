--[[
    dylan.cc -- PRECISION LuaEngine API build

    Pure API consumer. No third-party UI or visuals, no runtime patching, no
    remote calls. Every call below is documented in luapi-4.md; UI is native
    menu.* / render.*.

    ========================================================================
    DECOMPILED ENGINE CHAIN (PS_all + RS_SPg_all) AND ITS INVERSE
    ========================================================================
    Fire path (RS_SPg_all, SharedEngine main loop):
      shot  = commandTick % 65536
      salt  = GetSpreadSalt()  (SV_FULL_PLAYER_STATE salt)
      seed  = SpreadSeed(shot, salt, qYaw, qPitch)          -> [1..256]
      rng   = UniformRandomStream(seed)                     (16807 LCG + lag-32)
      inacc = GetInaccuracy(penalty, wData, id, speed, velY,
                            grounded, duck, walk)
      spr   = GetSpread(wData, id, aimed, crouch)
      dx,dy = CalculateSpreadOffset(rng, inacc, spr)
      F     = (-sin(qYaw)cos(qPitch),  sin(qPitch), -cos(qYaw)cos(qPitch))
      R     = ( cos(qYaw),             0,          -sin(qYaw))
      U     = ( sin(qYaw)sin(qPitch),  cos(qPitch), cos(qYaw)sin(qPitch))
      dir   = normalize(F + R*dx + U*dy)
      hit   = EvaluateAndPredictGunShot(origin, dir, range, ...)
              -> TraceBulletPath(material penetration + range decay)
              -> PredictDamage(hitbox multiplier + armor)

    Accuracy recovery (UpdateAccuracyPenalty):
      floor  = Stand[id] / Duck[id]
      inacc' = floor + (inacc - floor) * exp(-dt * 2.302585 / max(recovery, 0.05))
      => minimum wait ticks for inacc to converge to any threshold is analytic.

    Hitchance (CalculateHitchance):
      40 deterministic spread samples (PC; 32 mobile) built with
      UniformRandomStream(1..40): c1*inacc + c2*spread along right,
      s1*inacc + s2*spread along up. NoSpread -> 100%.

    Wall penetration (TraceBulletPath / CalculatePenetrationDamageLoss):
      dmg *= RangeModifier ^ (dist * 0.02881844380403458)
      penMod = (entryMat == exitMat) and MatMod[mat]
               or (glass and 3 or (modEntry + modExit) * 0.5)
      loss = dmg * (glass and 0.05 or 0.16)
           + max(0, 3/dmg * 1.25) * (1/penMod * 3)
           + (1/penMod) * thickness^2 * 8.650519031141869
      dmg  = dmg - max(0, loss)
      then CalculateDamageWithArmor(dmg, hitbox, armor, helmet, kevlar, armorRatio)

    INVERSE COMPENSATION:
      Given target point P, origin O, seed S, inacc, spread, solve the fixed
      point (qYaw*, qPitch*) such that
        dir(qYaw*, qPitch*, SpreadSeed(shot, salt, qYaw*, qPitch*)) == normalize(P-O)
      Fixed-point iteration + bounded quantized angle/seed hunt. The residual
      is then propagated into every numeric gate (hitchance, min_damage,
      multipoint scale, hitbox choice, safe_point, trigger enable) so the
      shot is only released when all three conditions hold:
        (1) can_lethal   -- authoritative post-wall damage >= target health
        (2) nospread/inaccuracy neutralized -- residual inside hitbox radius
        (3) wall-optimal lethal point -- best penetration path locked
      Because the API does not expose direct write access to the engine's
      silent-aim yaw/pitch or AdminModifiers, yaw compensation is realized by
      gating the exact command tick whose predicted SpreadSeed yields a zero
      residual (seed timing), while the residual continuously re-weights every
      numeric override above. When the server runs Seeded NoSpread, the
      residual collapses to zero immediately.

    AUTOMATIC RESOLVER (not brute-force, not adaptive-cycle):
      Posterior distribution over continuous body-yaw offsets built from
      eye/LBY/twist/desync/velocity/ground state, evaluated through local
      geometric + penetration prediction and authoritative rage.get_damage /
      rage.get_hitchance, then updated with Bayesian hit/miss feedback.

    ANTI-PEEK / PREDICTION PEEK:
      64Hz trajectory extrapolation of every threat against the server-
      validated head (aa.get_info().server_head_pos) yields a per-enemy peek
      ETA; desync side, yaw, and choke are pre-positioned before the peek
      window and released only when the three-condition gate is satisfied.
]]

local C = {}       -- menu handle registry
local RS = {}      -- per-target automatic resolver posterior
local WL = {}      -- whitelist
local PI = math.pi
local TAU = PI * 2
local DEG = 180 / PI
local RAD = PI / 180
local TAU_INV = 1 / TAU
local PI_HALF = PI * 0.5
local HITBOXES = { "head", "chest", "pelvis", "arms", "legs" }
local HB_MULT = { head = 4.0, chest = 1.0, pelvis = 1.0, arms = 0.75, legs = 0.75 }
local HB_RADIUS = { head = 0.52, chest = 0.72, pelvis = 0.62, arms = 0.38, legs = 0.42 }
local HB_ID = { head = 1, chest = 3, pelvis = 2, arms = 4, legs = 6 }
local MAT_PEN = {
    [0] = 0.5, [1] = 0.5, [2] = 0.5, [3] = 0.5, [4] = 0.5,
    [5] = 0.5, [6] = 0.5, [7] = 0.5, [8] = 0.5, [9] = 0.5,
    [10] = 0.5, [11] = 0.5, [12] = 0.5, [13] = 0.5, [14] = 0.5,
    [15] = 0.5, [16] = 0.5, [256] = 0.5, [512] = 0.5, [1024] = 0.5,
}
local MP_HEAD = {
    Vector3.new(0, 0, 0), Vector3.new(-1, -1, -1), Vector3.new(1, -1, -1),
    Vector3.new(-1, 1, -1), Vector3.new(1, 1, -1), Vector3.new(-1, -1, 1),
    Vector3.new(1, -1, 1), Vector3.new(-1, 1, 1), Vector3.new(1, 1, 1),
}
local MP_TORSO = {
    Vector3.new(0.75, 0, 0), Vector3.new(-0.75, 0, 0),
    Vector3.new(0, 0.75, 0), Vector3.new(0, -0.75, 0),
    Vector3.new(0, 0, -0.75), Vector3.new(0, 0, 0.75),
    Vector3.new(0.65, 0.5, -0.4), Vector3.new(-0.65, 0.5, -0.4),
    Vector3.new(0, 0, 0),
}
local MP_LIMB = {
    Vector3.new(0.75, 0, 0), Vector3.new(-0.75, 0, 0),
    Vector3.new(0, 0, -0.75), Vector3.new(0, 0, 0.75),
}

local applySounds, applyClantag, saveConfig, loadConfig =
    function() end, function() end, function() end, function() end

local function norm(a)
    a = (a + 180) % 360 - 180
    return a
end

local function normRad(a)
    a = (a + PI) % TAU - PI
    return a
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function gv(h, dflt)
    if type(h) == "table" and type(h.get) == "function" then
        local ok, v = pcall(h.get, h)
        if ok and v ~= nil then return v end
    end
    return dflt
end

local function sv(h, v)
    if type(h) == "table" and type(h.set) == "function" then
        pcall(h.set, h, v)
    end
end

local function col3(r, g, b)
    return Color3.new(clamp(r, 0, 255) / 255, clamp(g, 0, 255) / 255, clamp(b, 0, 255) / 255)
end

local function cget(h, r, g, b)
    local c = gv(h, nil)
    if typeof(c) == "Color3" then return c end
    return col3(r, g, b)
end

local function mag3(v)
    if not v then return 0 end
    return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
end

local function dist3(a, b)
    if not a or not b then return 0 end
    local dx, dy, dz = b.X - a.X, b.Y - a.Y, b.Z - a.Z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

--====================================================================
-- 1. EXACT ENGINE BALLISTICS MODEL (decompiled formulas, API driven)
--====================================================================
local F32_BUF = nil
pcall(function()
    if type(buffer) == "table" and type(buffer.create) == "function" then
        F32_BUF = buffer.create(4)
    end
end)

local function f32(x)
    if F32_BUF then
        buffer.writef32(F32_BUF, 0, x)
        return buffer.readf32(F32_BUF, 0)
    end
    if x == 0 or x ~= x or x == math.huge or x == -math.huge then return x end
    local m, e = math.frexp(x)
    return math.ldexp(math.floor(m * 16777216 + 0.5) / 16777216, e)
end

-- Exact reproduction of WeaponMath.SpreadSeed
local function spreadSeed(shot, salt, qYaw, qPitch)
    local h = bit32.bxor(bit32.bxor(math.floor(shot or 0) % 65536, salt or 0), 2654435769)
    h = (bit32.bxor(h, bit32.rshift(h, 16)) * 34283) % 4294967296
    h = (bit32.bxor(h, bit32.rshift(h, 13)) * 49843) % 4294967296
    h = bit32.bxor(h, bit32.rshift(h, 16))
    if qYaw ~= nil and qPitch ~= nil then
        local yq = math.round(((qYaw % TAU + TAU) % TAU) * 10430.219195527361) % 65535
        local pq = math.clamp(qPitch, -PI_HALF, PI_HALF) * 20860.120081168538
        local pqi = (math.clamp(math.round(pq), -32768, 32767) + 32768) % 65536
        h = bit32.bxor(h, yq * 65536 + pqi)
        h = (bit32.bxor(h, bit32.rshift(h, 16)) * 34283) % 4294967296
        h = (bit32.bxor(h, bit32.rshift(h, 13)) * 49843) % 4294967296
        h = bit32.bxor(h, bit32.rshift(h, 16))
    end
    return bit32.band(h, 255) + 1
end

-- Exact reproduction of WeaponMath.UniformRandomStream(seed)
local function uniformStream(seed)
    local state = seed < 0 and seed or -seed
    local index = 0
    local pool = table.create(32, 0)
    local function nextInt()
        if state <= 0 or index == 0 then
            state = (-state < 1) and 1 or (-state)
            for i = 39, 0, -1 do
                local q = state // 127773
                state = 16807 * (state - q * 127773) - 2836 * q
                if state < 0 then state = state + 2147483647 end
                if i >= 32 then continue end
                pool[i + 1] = state
            end
            index = pool[1]
        end
        local q = state // 127773
        state = 16807 * (state - q * 127773) - 2836 * q
        if state < 0 then state = state + 2147483647 end
        local slot = index // 67108864
        index = pool[slot + 1]
        pool[slot + 1] = state
        return index
    end
    return function(lo, hi)
        local u = f32(nextInt() * 4.656612875245797e-10)
        if u > 0.99999988 then u = 0.99999988 end
        return f32(f32(u * f32(hi - lo)) + lo)
    end
end

-- 40 deterministic spread coefficients used by CalculateHitchance (PC)
local HC_COEFFS = {}
local HC_N = 40
for i = 1, HC_N do
    local rng = uniformStream(i)
    local c1 = rng(0, 1)
    local a1 = rng(0, TAU)
    local a2 = rng(0, TAU)
    local c2 = rng(0, 1)
    HC_COEFFS[i] = {
        c1 = c1 * math.cos(a1), s1 = c1 * math.sin(a1),
        c2 = c2 * math.cos(a2), s2 = c2 * math.sin(a2),
    }
end

-- Engine GetSpread modifiers (scope / crouch)
local function engineSpread(base, aimed, crouch)
    if aimed then
        return crouch and (base * 0.55) or (base * 0.75)
    end
    return crouch and (base * 0.85) or base
end

-- Engine GetInaccuracy, exact speed/jump/floor terms
local function engineInaccuracy(penalty, speedCap, speed, velY, grounded, duck, walk, standFloor, duckFloor, moveMult, jumpInitial)
    local localSpeed = speedCap or 15.962
    local speedTerm = 0
    if speed > 1 then
        if duck then
            speedTerm = clamp(speed / math.max(4, localSpeed * 0.34), 0, 1) * 0.2
        elseif walk then
            speedTerm = clamp(speed / math.max(6, localSpeed * 0.52), 0, 1) * 0.5
        else
            local edge = localSpeed * 0.34
            if edge < speed then
                local hi = math.max(localSpeed * 0.95, edge + 0.1)
                speedTerm = clamp((speed - edge) / (hi - edge), 0, 1) ^ 0.25
            end
        end
        penalty = penalty + speedTerm * (moveMult or 0)
    end
    if not grounded then
        local ji = jumpInitial or 0
        penalty = penalty + clamp((math.sqrt(math.abs(velY)) - 1.1445069899305989) / 3.4335209697917968 * ji, 0, 2 * ji)
    end
    local v = math.min(1, penalty)
    local floor = duck and (duckFloor or 0.0015) or (standFloor or 0.003)
    if floor < v then
        local base = v
        local pen = clamp(penalty - floor, 0, base - floor) + floor
        v = floor + (pen - floor) * (duck and 1.1 or 1.25) + (base - floor - (pen - floor)) * 1.25
    end
    return v
end

-- Engine UpdateAccuracyPenalty exponential recovery
local function accuracyRecover(penalty, floor, recovery, dt)
    if penalty < floor then return floor end
    if penalty > floor and penalty ~= floor then
        return floor + (penalty - floor) * math.exp(-dt * 2.302585092994046 / math.max(recovery, 0.05))
    end
    return penalty
end

local function accuracyWaitTicks(penalty, floor, recovery, target)
    local gap = target - floor
    local cur = penalty - floor
    if cur <= gap or gap <= 0 then return 0 end
    local t = math.max(recovery, 0.05) / 2.302585092994046 * math.log(cur / gap)
    return math.ceil(t / 0.015625)
end

-- Engine CalculateSpreadOffset
local function spreadOffset(rng, inacc, spread)
    local r1 = rng(0, 1) * inacc
    local a1 = rng(0, TAU)
    local a2 = rng(0, TAU)
    local r2 = rng(0, 1) * spread
    return r1 * math.cos(a1) + r2 * math.cos(a2),
           r1 * math.sin(a1) + r2 * math.sin(a2)
end

-- Exact forward/right/up basis from engine fire loop
local function angleBasis(yaw, pitch)
    local cy, sy = math.cos(yaw), math.sin(yaw)
    local cp, sp = math.cos(pitch), math.sin(pitch)
    local fx, fy, fz = -sy * cp, sp, -cy * cp
    local rx, ry, rz = cy, 0, -sy
    local ux, uy, uz = -sy * -sp, cp, -cy * -sp
    return fx, fy, fz, rx, ry, rz, ux, uy, uz
end

local function dirToAngles(dx, dy, dz)
    local pitch = math.asin(clamp(dy, -1, 1))
    local yaw = math.atan2(-dx, -dz)
    return yaw, pitch
end

local function spreadDirection(yaw, pitch, seed, inacc, spread)
    local rng = uniformStream(seed)
    local ox, oy = spreadOffset(rng, inacc, spread)
    local fx, fy, fz, rx, ry, rz, ux, uy, uz = angleBasis(yaw, pitch)
    local dx, dy, dz = fx + rx * ox + ux * oy,
                       fy + ry * ox + uy * oy,
                       fz + rz * ox + uz * oy
    local m = math.sqrt(dx * dx + dy * dy + dz * dz)
    if m < 0.000001 then return fx, fy, fz, ox, oy, 0 end
    return dx / m, dy / m, dz / m, ox, oy, math.atan(m)
end

-- Exact 40-sample CalculateHitchance reproduction (hit probability %)
local function modelHitchance(yaw, pitch, inacc, spread, targetDir, radius, dist)
    if inacc <= 0.000001 and spread <= 0.000001 then return 100 end
    local fx, fy, fz, rx, ry, rz, ux, uy, uz = angleBasis(yaw, pitch)
    local tx, ty, tz = targetDir[1], targetDir[2], targetDir[3]
    local hits = 0
    local angLimit = math.atan2(radius, math.max(1, dist))
    local cosLimit = math.cos(angLimit)
    for i = 1, HC_N do
        local s = HC_COEFFS[i]
        local ox = s.c1 * inacc + s.c2 * spread
        local oy = s.s1 * inacc + s.s2 * spread
        local dx, dy, dz = fx + rx * ox + ux * oy,
                           fy + ry * ox + uy * oy,
                           fz + rz * ox + uz * oy
        local m = math.sqrt(dx * dx + dy * dy + dz * dz)
        if m > 0.000001 then
            local dot = (dx * tx + dy * ty + dz * tz) / m
            if dot >= cosLimit then hits += 1 end
        end
    end
    return hits / HC_N * 100
end

-- Penetration damage chain (TraceBulletPath + CalculateDamageWithArmor)
local function rangeDamage(dmg, rangeMod, dist)
    local d = (dmg or 0) * ((rangeMod or 1) ^ (dist * 0.02881844380403458))
    return math.max(1, math.floor(d))
end

local function wallDamageLoss(dmg, thickness, penMod, glass)
    local pm = glass and 3 or math.max(0.1, penMod or 0.5)
    local inv = 1 / pm
    return dmg * (glass and 0.05 or 0.16)
         + math.max(0, 3 / math.max(1, dmg) * 1.25) * (inv * 3)
         + inv * thickness * thickness * 8.650519031141869
end

local function armorDamage(dmg, hb, armor, hasHelmet, hasKevlar, armorRatio)
    armor = armor or 0
    if armor <= 0 or not hasKevlar then
        return math.floor(math.max(0, dmg)), 0
    end
    local id = HB_ID[hb] or 3
    if id == 1 then
        if not hasHelmet then return math.floor(math.max(0, dmg)), armor end
    elseif id == 6 or id == 7 then
        return math.floor(math.max(0, dmg)), armor
    end
    local ratio = (armorRatio or 1) * 0.5
    local armorFloor = (dmg - dmg * ratio) * 0.5
    if armor < armorFloor then
        return math.floor(math.max(0, dmg - armor * 2)), 0
    end
    return math.floor(math.max(0, dmg * ratio)), math.floor(math.max(0, armor - math.max(0, armorFloor)))
end

-- INVERSE FIXED POINT: solve aim angles that neutralize seed-driven spread.
-- Returns best (yaw, pitch, residualRad, hitOffsetStuds, seedUsed, iterations)
local function inverseSpread(origin, target, shot, salt, inacc, spread, maxIter)
    local tx, ty, tz = target.X - origin.X, target.Y - origin.Y, target.Z - origin.Z
    local dist = math.sqrt(tx * tx + ty * ty + tz * tz)
    if dist < 0.001 then return nil end
    local dx0, dy0, dz0 = tx / dist, ty / dist, tz / dist
    local yaw, pitch = dirToAngles(dx0, dy0, dz0)
    local seed0 = spreadSeed(shot, salt, yaw, pitch)
    if inacc <= 0.000001 and spread <= 0.000001 then
        return yaw, pitch, 0, 0, seed0, 0
    end
    local bestYaw, bestPitch, bestRes, bestOff, bestSeed = yaw, pitch, math.huge, math.huge, seed0
    local curYaw, curPitch = yaw, pitch
    local N = maxIter or 5
    for it = 1, N do
        local s = spreadSeed(shot, salt, curYaw, curPitch)
        local _, _, _, ox, oy = spreadDirection(curYaw, curPitch, s, inacc, spread)
        local fx, fy, fz, rx, ry, rz, ux, uy, uz = angleBasis(curYaw, curPitch)
        -- subtract the spread displacement from the desired ray, then re-normalize
        local cx = dx0 - (rx * ox + ux * oy)
        local cy = dy0 - (ry * ox + uy * oy)
        local cz = dz0 - (rz * ox + uz * oy)
        local cm = math.sqrt(cx * cx + cy * cy + cz * cz)
        if cm < 0.000001 then break end
        local ny, np = dirToAngles(cx / cm, cy / cm, cz / cm)
        -- actual resulting ray at the new angles (seed may change with angles)
        local ns = spreadSeed(shot, salt, ny, np)
        local ax, ay, az = spreadDirection(ny, np, ns, inacc, spread)
        local dot = clamp(ax * dx0 + ay * dy0 + az * dz0, -1, 1)
        local res = math.acos(dot)
        local off = dist * math.tan(res)
        if off < bestOff then
            bestYaw, bestPitch, bestRes, bestOff, bestSeed = ny, np, res, off, ns
        end
        if off <= 0.002 then break end
        -- damp oscillation caused by seed quantization
        curYaw = lerp(curYaw, ny, 0.85)
        curPitch = lerp(curPitch, np, 0.85)
    end
    return bestYaw, bestPitch, bestRes, bestOff, bestSeed, N
end

-- Bounded quantized seed-hunt around the fixed point: tests +/- steps of the
-- SpreadSeed yaw/pitch quantization lattices to find the lowest-residual angle.
local function huntSeedAngle(origin, target, shot, salt, inacc, spread, yaw0, pitch0, radius)
    local tx, ty, tz = target.X - origin.X, target.Y - origin.Y, target.Z - origin.Z
    local dist = math.sqrt(tx * tx + ty * ty + tz * tz)
    if dist < 0.001 then return nil end
    local dx0, dy0, dz0 = tx / dist, ty / dist, tz / dist
    local best = nil
    local yStep = TAU / 10430.219195527361
    local pStep = 1 / 20860.120081168538
    for yi = -3, 3 do
        local cy = yaw0 + yi * yStep
        for pi = -3, 3 do
            local cp = clamp(pitch0 + pi * pStep, -1.54, 1.54)
            local s = spreadSeed(shot, salt, cy, cp)
            local _, _, _, ox, oy = spreadDirection(cy, cp, s, inacc, spread)
            local fx, fy, fz, rx, ry, rz, ux, uy, uz = angleBasis(cy, cp)
            local ax, ay, az = fx + rx * ox + ux * oy,
                               fy + ry * ox + uy * oy,
                               fz + rz * ox + uz * oy
            local m = math.sqrt(ax * ax + ay * ay + az * az)
            if m > 0.000001 then
                local dot = clamp((ax * dx0 + ay * dy0 + az * dz0) / m, -1, 1)
                local off = dist * math.tan(math.acos(dot))
                if not best or off < best.offset then
                    best = { yaw = cy, pitch = cp, seed = s, offset = off,
                             residual = math.acos(dot) }
                end
            end
        end
    end
    if best and best.offset <= radius then return best end
    return nil
end

-- ========================================================================
-- API BALLASTIC CALIBRATION: recover salt / shot counter from weapon.get_seed
-- ========================================================================
local CAL = {
    salt = 0, shotShift = 0, locked = false, samples = 0, lastTry = 0,
    lastSeed = 0, lastYaw = 0, lastPitch = 0, lastTick = 0,
    spread = 0, inacc = 0, seed = 0, srvNospread = false,
}

local function calibrateSeed(force)
    local now = globals.realtime()
    if not force and (CAL.locked or now - CAL.lastTry < 0.6) then return end
    CAL.lastTry = now
    local okS, srv = pcall(client.get_server_info)
    if okS and srv and srv.nospread == true then
        CAL.srvNospread = true
        return
    end
    CAL.srvNospread = false
    local trueSeed = weapon.get_seed()
    if type(trueSeed) ~= "number" then return end
    local pDeg, yDeg = client.get_camera_angles_deg()
    if not yDeg then return end
    local yaw, pitch = yDeg * RAD, (pDeg or 0) * RAD
    local tick = globals.tickcount() or 0
    if CAL.lastTick == tick then return end
    CAL.lastTick = tick

    -- Confirm a candidate across multiple ticks/angles before locking: a
    -- single match out of 65536 salts is only a 1/256 coincidence.
    if CAL.candidate then
        local c = CAL.candidate
        if spreadSeed((tick + c.shift) % 65536, c.salt, yaw, pitch) == trueSeed then
            CAL.confirm += 1
            if CAL.confirm >= 3 then
                CAL.salt, CAL.shotShift, CAL.locked = c.salt, c.shift, true
                CAL.candidate = nil
            end
        else
            CAL.candidate, CAL.confirm = nil, 0
        end
        return
    end

    -- 1) Fast path: low salts with shot = tickcount + small shift
    for shift = -8, 8 do
        local shot = (tick + shift) % 65536
        for salt = 0, 255 do
            if spreadSeed(shot, salt, yaw, pitch) == trueSeed then
                CAL.candidate, CAL.confirm = { salt = salt, shift = shift }, 1
                return
            end
        end
    end
    -- 2) Incremental ring scan over the full salt space (<1ms per attempt)
    local shiftList = { 0, -1, 1, -2, 2, -4, 4, -8, 8 }
    CAL.shiftAttempt = (CAL.shiftAttempt or 0) + 1
    local shift = shiftList[((CAL.shiftAttempt - 1) % #shiftList) + 1]
    local shot = (tick + shift) % 65536
    local cursor = CAL.scanCursor or 256
    for k = 0, 8191 do
        local salt = (cursor + k) % 65536
        if spreadSeed(shot, salt, yaw, pitch) == trueSeed then
            CAL.candidate, CAL.confirm = { salt = salt, shift = shift }, 1
            return
        end
    end
    CAL.scanCursor = (cursor + 8192) % 65536
    CAL.samples += 1
end

local function currentShot()
    return ((globals.tickcount() or 0) + CAL.shotShift) % 65536
end

local function predictSeed(yaw, pitch)
    if CAL.locked then
        return spreadSeed(currentShot(), CAL.salt, yaw, pitch)
    end
    return CAL.seed > 0 and CAL.seed or 1
end

--====================================================================
-- 2. API-native menu (menu.* only, no third-party UI)
--====================================================================
local T_RAGE = menu.new_tab("dylan.cc | RAGE")
local T_AA   = menu.new_tab("dylan.cc | AA")
local T_RES  = menu.new_tab("dylan.cc | RESOLVER")
local T_VIS  = menu.new_tab("dylan.cc | VISUALS")
local T_AUD  = menu.new_tab("dylan.cc | AUDIO")
local T_MISC = menu.new_tab("dylan.cc | MISC")

local S_RAGE_MAIN = T_RAGE:new_section("Precision Aimbot", "Left")
local S_RAGE_BAL  = T_RAGE:new_section("Ballistic Inverse", "Right")
local S_AA_MAIN   = T_AA:new_section("Defensive Angles", "Left")
local S_AA_PEEK   = T_AA:new_section("Anti-Peek & Desync", "Right")
local S_RES_MAIN  = T_RES:new_section("Automatic Resolver", "Left")
local S_RES_TEAM  = T_RES:new_section("Player Overrides", "Right")
local S_ESP       = T_VIS:new_section("Player ESP", "Left")
local S_CHAMS     = T_VIS:new_section("Chams", "Right")
local S_EFFECT    = T_VIS:new_section("Effects & HUD", "Right")
local S_AUDIO     = T_AUD:new_section("Sounds", "Left")
local S_MISC      = T_MISC:new_section("Identity & Chat", "Left")
local S_CFG       = T_MISC:new_section("Config", "Right")

-- Rage / precision gate
C.rage_enable   = S_RAGE_MAIN:new_toggle("Ragebot", true)
C.rage_mindmg   = S_RAGE_MAIN:new_slider("Min Damage", 1, 100, 1, 0)
C.rage_hc       = S_RAGE_MAIN:new_slider("Hitchance Floor", 0, 100, 75, 0, "%")
C.rage_sel      = S_RAGE_MAIN:new_combobox("Target Selection", { "Highest damage", "Near crosshair", "Best hitchance", "Cycle" }, "Highest damage")
C.rage_multipnt = S_RAGE_MAIN:new_toggle("Multipoint Sampling", true)
C.rage_mpscale  = S_RAGE_MAIN:new_slider("Multipoint Scale", 0, 100, 60, 0, "%")
C.rage_head     = S_RAGE_MAIN:new_toggle("Head", true)
C.rage_chest    = S_RAGE_MAIN:new_toggle("Chest", true)
C.rage_pelvis   = S_RAGE_MAIN:new_toggle("Pelvis", true)
C.rage_arms     = S_RAGE_MAIN:new_toggle("Arms", false)
C.rage_legs     = S_RAGE_MAIN:new_toggle("Legs", false)
C.rage_baim_key = S_RAGE_MAIN:new_keybind("Force BAim", "Hold")
C.rage_predticks= S_RAGE_MAIN:new_slider("Lag Comp Ticks", 0, 8, 2, 0, "t")
C.gate_lethal   = S_RAGE_MAIN:new_toggle("Gate 1: Can Lethal", true)
C.gate_zero     = S_RAGE_MAIN:new_toggle("Gate 2: Zero Spread/Inacc", true)
C.gate_wall     = S_RAGE_MAIN:new_toggle("Gate 3: Optimal Wall Lethal", true)
C.rage_dt       = S_RAGE_MAIN:new_toggle("Tickbase Shift On Gate", true)
C.wb_refresh    = S_RAGE_MAIN:new_slider("Planner Interval", 16, 120, 32, 0, "ms")
C.gate_status   = S_RAGE_MAIN:new_label("C1 - C2 - C3: waiting")

-- Ballistic inverse compensation
C.bal_inverse   = S_RAGE_BAL:new_toggle("Inverse Spread Compensation", true)
C.bal_hunt      = S_RAGE_BAL:new_toggle("Seed Lattice Hunt", true)
C.bal_timing    = S_RAGE_BAL:new_toggle("Seed Timing Gate", true)
C.bal_tol       = S_RAGE_BAL:new_slider("Residual Tolerance", 0, 100, 35, 0, "%")
C.bal_wait      = S_RAGE_BAL:new_slider("Accuracy Convergence", 0, 12, 4, 0, "t")
C.bal_calibrate = S_RAGE_BAL:new_button("Recalibrate Seed Salt", function()
    CAL.locked, CAL.candidate, CAL.confirm = false, nil, 0
    CAL.lastTry, CAL.lastTick, CAL.scanCursor = 0, 0, 256
    calibrateSeed(true)
    notify("dylan.cc", CAL.locked and ("Seed locked | salt=" .. CAL.salt) or "Seed not locked yet", 2, false)
end)
C.bal_nospread  = S_RAGE_BAL:new_toggle("Respect Server NoSpread", true)
C.bal_wb        = S_RAGE_BAL:new_toggle("Wall Penetration Model", true)
C.bal_dt        = S_RAGE_BAL:new_toggle("Tickbase Shift On Gate", true)
C.bal_info      = S_RAGE_BAL:new_label("SpreadSeed -> Stream -> Offset -> Inverse")

-- Anti-Aim
C.aa_enable     = S_AA_MAIN:new_toggle("Anti-Aim", true)
C.aa_pitch      = S_AA_MAIN:new_combobox("Pitch", { "Down", "Up", "Zero", "Disabled" }, "Down")
C.aa_fakepitch  = S_AA_MAIN:new_combobox("Fake Pitch", { "Down", "Up", "Zero", "Disabled" }, "Disabled")
C.aa_yawmode    = S_AA_MAIN:new_combobox("Yaw Mode", { "Auto Defensive", "Freestanding", "At targets", "Backward", "Custom" }, "Auto Defensive")
C.aa_offset     = S_AA_MAIN:new_slider("Yaw Offset", -180, 180, 0, 0, "\176")
C.aa_modifier   = S_AA_MAIN:new_combobox("Yaw Modifier", { "Threat-Adaptive", "Disabled", "Spin", "Random", "3-Way", "5-Way", "Jitter", "Sine" }, "Threat-Adaptive")
C.aa_modamt     = S_AA_MAIN:new_slider("Modifier Amount", 0, 180, 28, 0, "\176")
C.aa_manual_l   = S_AA_MAIN:new_keybind("Manual Left", "Hold")
C.aa_manual_r   = S_AA_MAIN:new_keybind("Manual Right", "Hold")
C.aa_manual_b   = S_AA_MAIN:new_keybind("Manual Back", "Hold")

C.aa_desync     = S_AA_PEEK:new_toggle("Auto Desync", true)
C.aa_limit      = S_AA_PEEK:new_slider("Desync Limit", 0, 86, 72, 0, "\176")
C.aa_invert     = S_AA_PEEK:new_keybind("Invert Side", "Toggle")
C.aa_fakelag    = S_AA_PEEK:new_toggle("Fake Lag", true)
C.aa_choke      = S_AA_PEEK:new_slider("Choke Limit", 0, 14, 9, 0, "t")
C.aa_var        = S_AA_PEEK:new_slider("Choke Variability", 0, 100, 30, 0, "%")
C.aa_antipeek   = S_AA_PEEK:new_toggle("Automated Anti-Peek", true)
C.aa_predpeek   = S_AA_PEEK:new_toggle("Prediction Peek Release", true)
C.aa_peekhorizon= S_AA_PEEK:new_slider("Peek Horizon", 2, 14, 10, 0, "t")
C.aa_teleport   = S_AA_PEEK:new_toggle("Burst Unchoke", false)
C.aa_info       = S_AA_PEEK:new_label("server_head_pos validated")

-- Automatic Resolver
C.res_enable    = S_RES_MAIN:new_toggle("Automatic Resolver", true)
C.res_conf      = S_RES_MAIN:new_slider("Posterior Confidence", 40, 100, 85, 0, "%")
C.res_decay     = S_RES_MAIN:new_slider("Hypothesis Decay", 0, 20, 5, 0, "%")
C.res_walljoint = S_RES_MAIN:new_toggle("Joint Wall + Damage Search", true)
C.res_hitmem    = S_RES_MAIN:new_toggle("Bayesian Hit Memory", true)
C.res_reset_btn = S_RES_MAIN:new_button("Reset Posterior", function()
    for k in pairs(RS) do RS[k] = nil end
    plist.reset_all()
    notify("dylan.cc", "Resolver posterior cleared")
end)
C.res_status    = S_RES_MAIN:new_label("continuous posterior")

C.res_whitelist = S_RES_TEAM:new_textbox("Whitelist (names, comma)", "Player1, Player2", "", function(txt)
    WL = {}
    for w in tostring(txt or ""):gmatch("[^,]+") do
        local s = w:match("^%s*(.-)%s*$")
        if s and #s > 0 then WL[s:lower()] = true end
    end
end)
C.res_forcekey  = S_RES_TEAM:new_keybind("Force Yaw Override", "Hold")
C.res_forceval  = S_RES_TEAM:new_slider("Forced Yaw Offset", -86, 86, 58, 0, "\176")
C.res_info      = S_RES_TEAM:new_label("plist drives authoritative angles")

-- ESP
C.esp_enable    = S_ESP:new_toggle("Player ESP", true)
C.esp_box       = S_ESP:new_toggle("Box", true)
C.esp_fill      = S_ESP:new_toggle("Box Fill", true)
C.esp_name      = S_ESP:new_toggle("Name", true)
C.esp_health    = S_ESP:new_toggle("Health Bar", true)
C.esp_armor     = S_ESP:new_toggle("Armor Bar", true)
C.esp_weapon    = S_ESP:new_toggle("Weapon", true)
C.esp_dist      = S_ESP:new_toggle("Distance", true)
C.esp_skel      = S_ESP:new_toggle("Skeleton", true)
C.esp_oov       = S_ESP:new_toggle("Off-Screen Arrows", true)
C.esp_maxdist   = S_ESP:new_slider("Max Distance", 50, 2000, 500, 0, "s")
C.esp_col_enemy = S_ESP:new_colorpicker("Enemy Color", col3(235, 65, 75))
C.esp_col_vis   = S_ESP:new_colorpicker("Visible Color", col3(70, 235, 210))
C.esp_col_fill  = S_ESP:new_colorpicker("Fill Color", col3(20, 24, 34))

-- Chams
C.chams_enable  = S_CHAMS:new_toggle("Chams", true)
C.chams_vis     = S_CHAMS:new_combobox("Visible Material", chams.get_materials(), "Neon")
C.chams_occ     = S_CHAMS:new_combobox("Occluded Material", chams.get_materials(), "Wireframe")
C.chams_vis_col = S_CHAMS:new_colorpicker("Visible Color", col3(90, 230, 255))
C.chams_occ_col = S_CHAMS:new_colorpicker("Occluded Color", col3(255, 60, 70))
C.chams_target  = S_CHAMS:new_toggle("Highlight Active Target", true)

-- Effects
C.fx_tracer     = S_EFFECT:new_toggle("Shot Tracer", true)
C.fx_impact     = S_EFFECT:new_toggle("Impact Marker", true)
C.fx_hitmarker  = S_EFFECT:new_toggle("Hitmarker", true)
C.fx_hitlog     = S_EFFECT:new_toggle("Hit Log", true)
C.fx_watermark  = S_EFFECT:new_toggle("Watermark", true)
C.fx_indicator  = S_EFFECT:new_toggle("Indicators", true)
C.fx_target3d   = S_EFFECT:new_toggle("3D Target Box", true)
C.fx_gatehud    = S_EFFECT:new_toggle("Ballistics Debug HUD", true)
C.fx_lifetime   = S_EFFECT:new_slider("Effect Lifetime", 0.1, 2.0, 0.45, 2, "s")

-- Sounds
local soundNames = sounds.get_hitsound_names()
C.snd_hsenable  = S_AUDIO:new_toggle("Custom Hitsound", true)
C.snd_hs        = S_AUDIO:new_combobox("Hitsound Preset", soundNames, "skeet")
C.snd_hsid      = S_AUDIO:new_textbox("Hitsound Asset ID", "rbxassetid://", "", function(id)
    if gv(C.snd_custom, false) and id and #id > 0 then applySounds() end
end)
C.snd_custom    = S_AUDIO:new_toggle("Use Custom ID", false)
C.snd_hsvol     = S_AUDIO:new_slider("Hitsound Volume", 0, 200, 100, 0, "%")
C.snd_hspitch   = S_AUDIO:new_slider("Hitsound Pitch", 50, 200, 100, 0, "%")
C.snd_ksenable  = S_AUDIO:new_toggle("Custom Killsound", true)
C.snd_ks        = S_AUDIO:new_combobox("Killsound Preset", soundNames, "neverlose")
C.snd_ksvol     = S_AUDIO:new_slider("Killsound Volume", 0, 200, 100, 0, "%")
C.snd_kspitch   = S_AUDIO:new_slider("Killsound Pitch", 50, 200, 100, 0, "%")

-- Misc
C.tag_enable    = S_MISC:new_toggle("Clantag", true)
C.tag_text      = S_MISC:new_textbox("Tag Text", "dylan.cc", "dylan.cc", function() applyClantag() end)
C.tag_anim      = S_MISC:new_combobox("Animation", { "static", "marquee", "typewriter" }, "marquee", function() applyClantag() end)
C.tag_speed     = S_MISC:new_slider("Animation Speed", 5, 100, 30, 0, "cs", function() applyClantag() end)
C.kill_say      = S_MISC:new_toggle("Kill Say", false)
C.kill_words    = S_MISC:new_textbox("Kill Say Lines", "dylan.cc", "easily, too easy, sit down", function() end)

C.cfg_name      = S_CFG:new_textbox("Config Name", "default", "default")
C.cfg_save      = S_CFG:new_button("Save Config", function() saveConfig() end)
C.cfg_load      = S_CFG:new_button("Load Config", function() loadConfig() end)
C.cfg_auto      = S_CFG:new_toggle("Auto Load On Start", true)
C.cfg_info      = S_CFG:new_label("Saved in engine database")

--====================================================================
-- 3. Config / audio / clantag
--====================================================================
local CFG_KEYS = {}
for k, h in pairs(C) do
    if type(h) == "table" and type(h.get) == "function" and type(h.set) == "function" then
        CFG_KEYS[#CFG_KEYS + 1] = k
    end
end

local function configKey(name)
    return "dylan.cc:precision:" .. tostring(name)
end

saveConfig = function()
    local data = {}
    for _, k in ipairs(CFG_KEYS) do
        local v = gv(C[k], nil)
        if typeof(v) == "Color3" then
            data[k] = { v.R, v.G, v.B }
        else
            data[k] = v
        end
    end
    pcall(database.write, configKey(gv(C.cfg_name, "default")), data)
    pcall(database.flush)
    notify("dylan.cc", "Saved config: " .. tostring(gv(C.cfg_name, "default")), 2, false)
end

loadConfig = function()
    local ok, data = pcall(database.read, configKey(gv(C.cfg_name, "default")))
    if not ok or type(data) ~= "table" then return false end
    for _, k in ipairs(CFG_KEYS) do
        local v = data[k]
        if v ~= nil then
            if type(v) == "table" and #v == 3 and type(C[k].set) == "function" then
                pcall(sv, C[k], col3(v[1] * 255, v[2] * 255, v[3] * 255))
            else
                pcall(sv, C[k], v)
            end
        end
    end
    applySounds()
    applyClantag()
    notify("dylan.cc", "Loaded config: " .. tostring(gv(C.cfg_name, "default")), 2, false)
    return true
end

applySounds = function()
    if gv(C.snd_hsenable, true) then
        local id = gv(C.snd_custom, false) and gv(C.snd_hsid, "") or gv(C.snd_hs, "skeet")
        if type(id) == "string" and #id > 0 then
            pcall(sounds.override_hitsound, id, gv(C.snd_hsvol, 100) / 100, gv(C.snd_hspitch, 100) / 100)
        end
    else
        pcall(sounds.reset_hitsound)
    end
    if gv(C.snd_ksenable, true) then
        pcall(sounds.override_killsound, gv(C.snd_ks, "neverlose"), gv(C.snd_ksvol, 100) / 100, gv(C.snd_kspitch, 100) / 100)
    else
        pcall(sounds.reset_killsound)
    end
end

applyClantag = function()
    if not gv(C.tag_enable, true) then
        pcall(clantag.reset)
        return
    end
    local txt = tostring(gv(C.tag_text, "dylan.cc"))
    if #txt == 0 then
        pcall(clantag.reset)
        return
    end
    pcall(clantag.set, txt, tostring(gv(C.tag_anim, "marquee")), gv(C.tag_speed, 30) / 100)
end

applySounds()
applyClantag()
if gv(C.cfg_auto, true) then pcall(loadConfig) end

--====================================================================
-- 4. Runtime state
--====================================================================
local FX = {
    shots = {}, impacts = {}, hitLines = {}, shotMeta = {},
    hits = 0, shotsFired = 0, kills = 0,
    gate = { lethal = false, zero = false, wall = false, open = false },
    best = nil, waitTicks = 0, residual = 0, predDmg = 0,
    wallThicknessBias = 1.0, wallLossBias = 1.0,
    lastTarget = nil, peekETA = 0, exposedCount = 0,
    gateOpens = 0, gateBlocks = 0,
}
local AA_RT = {
    invert = false, yaw = 0, smoothYaw = 0, exposed = false,
    desiredYaw = 0, desiredSide = 1, threatEntropy = 0,
    peekWindowUntil = 0, lastDefensiveAt = 0,
}
local BALL = {
    penalty = 0.003, floor = 0.003, recovery = 0.35,
    inacc = 0, spread = 0, seed = 0, shot = 0,
    converged = false, wait = 0, lastShotId = 0,
}
local START = globals.realtime()

-- Per-target automatic posterior state
local function posteriorOf(slot)
    local s = RS[slot]
    if not s then
        s = {
            hyps = {},             -- { { offset = number, weight = number, mode = string } }
            lastEyeYaw = nil, lastLby = nil, lastPos = nil, lastT = 0,
            lastEyeDelta = 0, preFlickEyeYaw = nil, flickTicks = 0,
            twistHist = {}, twistIdx = 1, twistCount = 0,
            jitterDetected = false, jitterPos = 58, jitterNeg = -58, jitterType = "none",
            lastHitOffset = nil, lastHitT = 0, misses = 0,
            detectedMode = "init", speed = 0, moving = false,
            peekETA = 99, visible = false, lastOffset = 0,
        }
        RS[slot] = s
    end
    return s
end

local function activeHitboxes()
    local out = {}
    if gv(C.rage_head, true) then out[#out + 1] = "head" end
    if gv(C.rage_chest, true) then out[#out + 1] = "chest" end
    if gv(C.rage_pelvis, true) then out[#out + 1] = "pelvis" end
    if gv(C.rage_arms, false) then out[#out + 1] = "arms" end
    if gv(C.rage_legs, false) then out[#out + 1] = "legs" end
    if #out == 0 then out = { "chest" } end
    return out
end

local function multipointOffsets(hb, size, scalePct)
    local s = clamp(scalePct or 0, 0, 100) * 0.0088
    local base = (hb == "head") and MP_HEAD or ((hb == "chest" or hb == "pelvis") and MP_TORSO or MP_LIMB)
    local out = {}
    local hx, hy, hz = size.X * 0.5 * s, size.Y * 0.5 * s, size.Z * 0.5 * s
    for i, v in ipairs(base) do
        out[i] = Vector3.new(v.X * hx, v.Y * hy, v.Z * hz)
    end
    return out
end

--====================================================================
-- 5. AUTOMATIC RESOLVER + JOINT WALL/PENETRATION ANALYSIS
--====================================================================
local function rotateYawPoint(pt, center, delta)
    local c, s = math.cos(delta), math.sin(delta)
    local dx, dz = pt.X - center.X, pt.Z - center.Z
    return Vector3.new(center.X + dx * c - dz * s, pt.Y, center.Z + dx * s + dz * c)
end

local function hitboxAtOffset(enemy, hb, offsetDeg)
    local pt = entity.get_player_hitbox_position(enemy, hb)
    if not pt then return nil end
    if math.abs(offsetDeg) < 0.05 then return pt end
    local pos = entity.get_player_position(enemy)
    if not pos then return pt end
    -- engine: resolvedYaw = eyeYaw - rad(offset) -> rotate visual hitbox by -offset
    return rotateYawPoint(pt, Vector3.new(pos.X, pt.Y, pos.Z), -offsetDeg * RAD)
end

local function weaponStats()
    local w = pcall(weapon.get_active) and weapon.get_active() or nil
    local wid = (w and (w.id or w.name)) or ""
    local okI, info = pcall(weapon.get_info, wid)
    info = okI and info or nil
    return {
        damage = (info and (info.damage or info.Damage)) or 35,
        rangeMod = (info and (info.range_modifier or info.RangeModifier)) or 1,
        penPower = (info and (info.penetration_power or info.PenetrationPower)) or (w and w.penetration_power) or 0,
        armorRatio = (info and (info.armor_penetration or info.ArmorRatio)) or 1.7,
        fireRate = (info and info.fire_rate) or 0.25,
        id = wid,
    }
end

-- Local reproduction of TraceBulletPath + PredictDamage + CalculateDamageWithArmor
local function modelPenetrationDamage(origin, pt, hb, wallFrac, wallDist, stats, enemy)
    local dist = dist3(origin, pt)
    if dist < 0.01 then return 0, false, 0 end
    local base = stats.damage * (HB_MULT[hb] or 1)
    local d = rangeDamage(base, stats.rangeMod, dist)
    local isWB = wallFrac ~= nil and wallFrac < 0.985
    local thickness = 0
    if isWB then
        thickness = clamp((wallDist or (dist * (1 - wallFrac))) * FX.wallThicknessBias, 0.12, 6.0)
        local penMod = ((stats.penPower or 0) > 0 and 0.85 or 0.5) * FX.wallLossBias
        local loss = wallDamageLoss(d, thickness, penMod, false)
        d = d - loss
        if d < 1 then return 0, true, thickness end
    end
    local armor = entity.get_player_armor(enemy) or 0
    local helmet = armor > 0 and (hb == "head")
    local kevlar = armor > 0
    local finalDmg = armorDamage(d, hb, armor, helmet, kevlar, stats.armorRatio)
    return finalDmg, isWB, thickness
end

local function pushHyp(st, offset, weight, mode)
    offset = clamp(norm(offset), -86, 86)
    if weight <= 0.0001 then return end
    for _, h in ipairs(st.hyps) do
        if math.abs(h.offset - offset) < 4 then
            h.weight += weight
            if weight > 0.2 then h.mode = mode end
            return
        end
    end
    st.hyps[#st.hyps + 1] = { offset = offset, weight = weight, mode = mode }
end

local function normalizeHyps(st)
    local total = 0
    for _, h in ipairs(st.hyps) do total += h.weight end
    if total <= 0.0001 or #st.hyps == 0 then
        st.hyps = { { offset = 0, weight = 1, mode = "neutral" } }
        return
    end
    local decay = clamp(gv(C.res_decay, 5), 0, 20) / 100
    for _, h in ipairs(st.hyps) do h.weight = (h.weight / total) * (1 - decay) end
    table.sort(st.hyps, function(a, b) return a.weight > b.weight end)
    while #st.hyps > 6 do table.remove(st.hyps) end
    local t2 = 0
    for _, h in ipairs(st.hyps) do t2 += h.weight end
    if t2 > 0 then for _, h in ipairs(st.hyps) do h.weight /= t2 end end
end

-- Bayesian posterior from animation/network state (continuous, non-cycling)
local function updatePosterior(st, enemy, now)
    local speed = movement.get_speed(enemy) or 0
    local anim = pcall(entity.get_anim_state) and entity.get_anim_state(enemy) or nil
    local eyeYaw = (anim and anim.eye_angles_y) or entity.get_prop(enemy, "eye_angles_y") or 0
    local lby = (anim and anim.goal_feet_yaw) or entity.get_player_lby_deg(enemy) or 0
    local rawTwist = entity.get_player_twist_deg(enemy) or (anim and anim.desync) or 0
    local twistDeg = math.abs(rawTwist) <= 3.6 and (rawTwist * DEG) or rawTwist
    local pos = entity.get_player_position(enemy)
    local dEye = st.lastEyeYaw and norm(eyeYaw - st.lastEyeYaw) or 0
    local dLby = st.lastLby and norm(lby - st.lastLby) or 0
    local dPos = (st.lastPos and pos) and (pos - st.lastPos).Magnitude or 0
    local vel = movement.get_velocity(enemy)
    local horiz = vel and math.sqrt(vel.X * vel.X + vel.Z * vel.Z) or speed

    st.speed = speed
    st.moving = speed > 1.2 or horiz > 18 or (st.lastT > 0 and dPos / math.max(0.001, now - st.lastT) > 18)
    if math.abs(dEye) > 100 then
        st.preFlickEyeYaw = st.lastEyeYaw
        st.flickTicks = 5
    elseif st.flickTicks > 0 then
        st.flickTicks -= 1
    end

    -- 16-sample twist history -> jitter clustering (engine dc algorithm)
    st.twistHist[st.twistIdx] = twistDeg
    st.twistIdx = st.twistIdx % 16 + 1
    st.twistCount = math.min(16, st.twistCount + 1)
    if st.twistCount >= 4 then
        local posSum, negSum, posN, negN, flips, prev = 0, 0, 0, 0, 0, 0
        for i = 1, st.twistCount do
            local t = st.twistHist[i] or 0
            local sign = t > 4.5 and 1 or (t < -4.5 and -1 or 0)
            if sign > 0 then posSum += t; posN += 1
            elseif sign < 0 then negSum += t; negN += 1 end
            if prev ~= 0 and sign ~= 0 and sign ~= prev then flips += 1 end
            if sign ~= 0 then prev = sign end
        end
        if flips >= 2 and posN > 0 and negN > 0 then
            st.jitterDetected = true
            st.jitterPos = clamp(posSum / posN, -86, 86)
            st.jitterNeg = clamp(negSum / negN, -86, 86)
            st.jitterType = flips / (st.twistCount - 1) > 0.65 and "2way" or "delayed"
        elseif now - (st.lastHitT or 0) > 1.5 then
            st.jitterDetected = false
            st.jitterType = "none"
        end
    end

    local conf = clamp(gv(C.res_conf, 85), 40, 100) / 100
    normalizeHyps(st)

    if gv(C.res_hitmem, true) and st.lastHitOffset ~= nil and st.misses == 0 then
        pushHyp(st, st.lastHitOffset, 1.2 * conf, "hit_memory")
    end

    if st.moving then
        st.detectedMode = "moving_lby_follow"
        pushHyp(st, 0, 2.4 * conf, "moving_lby")
        pushHyp(st, clamp(dLby * 0.35, -30, 30), 0.35, "lby_drift")
    elseif st.flickTicks > 0 and st.preFlickEyeYaw ~= nil then
        st.detectedMode = "defensive_counter"
        local pre = norm(st.preFlickEyeYaw - eyeYaw)
        pushHyp(st, clamp(pre, -86, 86), 1.4 * conf, "pre_flick")
        pushHyp(st, clamp(pre + 58, -86, 86), 0.6, "flick_58")
        pushHyp(st, clamp(pre - 58, -86, 86), 0.6, "flick_inv58")
    elseif st.jitterDetected then
        st.detectedMode = "jitter_cluster_" .. tostring(st.jitterType)
        pushHyp(st, st.jitterPos, 1.3 * conf, "cluster_pos")
        pushHyp(st, st.jitterNeg, 1.3 * conf, "cluster_neg")
        pushHyp(st, 0, 0.35, "jitter_center")
    elseif math.abs(twistDeg) >= 4.5 or math.abs(dEye) >= 8.5 then
        st.detectedMode = "net_twist_exact"
        -- engine exact twist inversion: v85 = clamp(round(-netTwistDeg), -86, 86)
        local exact = clamp(math.round(-twistDeg), -86, 86)
        pushHyp(st, exact, 2.0 * conf, "twist_exact")
        if math.abs(exact) > 10 then
            pushHyp(st, -exact, 0.55, "side_flip")
        end
        local lbyCandidate = clamp(norm(lby - eyeYaw), -86, 86)
        if math.abs(lbyCandidate) > 4 then
            pushHyp(st, lbyCandidate, 0.45, "lby_delta")
        end
    else
        st.detectedMode = "no_desync"
        pushHyp(st, 0, 2.0 * conf, "no_desync")
        pushHyp(st, clamp(norm(lby - eyeYaw), -40, 40), 0.3, "lby_minor")
    end

    normalizeHyps(st)
    st.lastEyeYaw, st.lastLby, st.lastPos, st.lastT = eyeYaw, lby, pos, now
    st.lastEyeDelta = dEye
end

-- Evaluate one (hypothesis, hitbox) pair through the full inverse-spread and
-- penetration chain. Returns a shot plan with all compensated numeric gates.
local function evaluatePlan(enemy, st, hyp, hb, origin, stats, now)
    local pt = hitboxAtOffset(enemy, hb, hyp.offset)
    if not pt then return nil end
    -- Latency / tickbase compensation: project the hitbox along the engine's
    -- 64Hz velocity so wall and lethal scoring match the server's aim time.
    local predTicks = clamp(gv(C.rage_predticks, 2), 0, 8)
    if predTicks > 0 then
        local vel = movement.get_velocity(enemy)
        if vel then
            local step = predTicks * 0.015625
            pt = pt + Vector3.new(vel.X * step, vel.Y * step, vel.Z * step)
        end
    end
    local hp = entity.get_player_health(enemy) or 100
    local dist = dist3(origin, pt)
    if dist < 0.5 then return nil end

    -- Multipoint sampling: engine multipoint offsets = size * 0.5 *
    -- (MultipointScale * 0.0088) * pattern, scored through the same wall model.
    local mpScale = gv(C.rage_mpscale, 60)
    local mpUsed = gv(C.rage_multipnt, true) and mpScale > 0
    if mpUsed then
        local size = Vector3.new(1.1, 1.1, 1.1)
        if hb == "head" then size = Vector3.new(0.75, 0.75, 0.75)
        elseif hb == "arms" or hb == "legs" then size = Vector3.new(0.6, 1.2, 0.6) end
        local mp = multipointOffsets(hb, size, mpScale)
        local bestPt, bestDmg = pt, -1
        for i = 1, math.min(5, #mp) do
            local cand = pt + mp[i]
            local cf = trace.line(origin, cand) or 1
            local cd = dist3(origin, cand)
            local cdmg = modelPenetrationDamage(origin, cand, hb, cf, cd * (1 - cf), stats, enemy)
            if cdmg > bestDmg then bestDmg, bestPt = cdmg, cand end
        end
        if bestDmg > 0 then pt = bestPt end
        dist = dist3(origin, pt)
    end

    local frac, hitPos = trace.line(origin, pt)
    frac = frac or 1
    local isWB = frac < 0.985
    local wallDist = dist * (1 - frac)

    -- Authoritative engine damage on current visual point calibrates the local
    -- penetration/thickness model when available.
    local authDmg, authWB, authWalls = rage.get_damage(origin, enemy, hb)
    local authHc = rage.get_hitchance(enemy, hb)
    if authDmg and authDmg > 0 and not isWB and type(authWalls) == "number" and authWalls > 0 then
        isWB = true
        wallDist = math.max(wallDist, 0.4 * authWalls)
    end

    local dmg, wbFlag, thickness = modelPenetrationDamage(origin, pt, hb, frac, wallDist, stats, enemy)
    if authDmg and authDmg > 0 then
        -- conservative blend: authoritative PenetrationEngine has final say
        dmg = math.min(dmg, math.max(0, authDmg * 1.35))
    end

    local inacc = BALL.inacc
    local spread = BALL.spread
    local shot = (BALL.shot + 1) % 65536  -- next fire command tick
    local salt = CAL.salt
    local radius = HB_RADIUS[hb] or 0.5
    if mpUsed then radius = radius + clamp(mpScale, 0, 100) * 0.0088 * 0.22 end
    local tol = radius * clamp(gv(C.bal_tol, 35), 0, 100) / 100
    local invYaw, invPitch, invRes, invOff, invSeed = 0, 0, 0, 0, 0

    if CAL.srvNospread and gv(C.bal_nospread, true) then
        invYaw, invPitch = dirToAngles((pt.X - origin.X) / dist, (pt.Y - origin.Y) / dist, (pt.Z - origin.Z) / dist)
        invRes, invOff, invSeed = 0, 0, predictSeed(invYaw, invPitch)
    elseif gv(C.bal_inverse, true) and CAL.locked then
        invYaw, invPitch, invRes, invOff, invSeed = inverseSpread(origin, pt, shot, salt, inacc, spread, 5)
        if gv(C.bal_hunt, true) and invOff and invOff > tol then
            local hunted = huntSeedAngle(origin, pt, shot, salt, inacc, spread, invYaw or 0, invPitch or 0, radius)
            if hunted then
                invYaw, invPitch, invRes, invOff, invSeed = hunted.yaw, hunted.pitch, hunted.residual, hunted.offset, hunted.seed
            end
        end
    else
        invYaw, invPitch = dirToAngles((pt.X - origin.X) / dist, (pt.Y - origin.Y) / dist, (pt.Z - origin.Z) / dist)
        invSeed = predictSeed(invYaw, invPitch)
        -- fallback residual from current live seed
        local _, _, _, ox, oy = spreadDirection(invYaw, invPitch, invSeed, inacc, spread)
        invOff = math.sqrt(ox * ox + oy * oy)
        invRes = math.atan2(invOff, math.max(1, dist))
    end

    invOff = invOff or 0
    invRes = invRes or 0
    local targetDir = { (pt.X - origin.X) / dist, (pt.Y - origin.Y) / dist, (pt.Z - origin.Z) / dist }
    local hc = modelHitchance(invYaw or 0, invPitch or 0, inacc, spread, targetDir, radius, dist)
    if authHc and authHc > 0 then hc = math.min(hc, authHc) end
    if isWB then hc = hc * (gv(C.bal_wb, true) and 0.9 or 0.4) end

    -- Compensated effective damage: residual outside hitbox radius lowers
    -- the confidence-weighted damage instead of pretending certainty.
    local compensationRatio = clamp(1 - invOff / math.max(0.01, radius), 0, 1)
    local effDmg = dmg * (0.25 + 0.75 * compensationRatio)
    local lethal = effDmg >= hp and dmg >= max(gv(C.rage_mindmg, 1), 1)
    local zero = (invOff <= tol) and (BALL.wait <= clamp(gv(C.bal_wait, 4), 0, 12))
    local wallOptimal = (not isWB) or (dmg >= hp and hc >= clamp(gv(C.rage_hc, 75) * 0.6, 0, 100))

    local score = hyp.weight * 100
        + (lethal and 55 or 0)
        + (zero and 45 or 0)
        + (wallOptimal and 30 or 0)
        + effDmg * 0.35 + hc * 0.16
        - invOff * 18 - (isWB and 6 or 0) - thickness * 4

    return {
        enemy = enemy, slot = entity.get_player_slot(enemy), name = entity.get_player_name(enemy),
        hyp = hyp, offset = hyp.offset, mode = hyp.mode, hitbox = hb, point = pt,
        dist = dist, hp = hp, dmg = dmg, effDmg = effDmg, authDmg = authDmg, hc = hc, authHc = authHc,
        isWB = isWB, walls = authWalls or (isWB and 1 or 0), thickness = thickness,
        invYaw = invYaw, invPitch = invPitch, invRes = invRes, invOff = invOff,
        invSeed = invSeed, tolerance = tol, radius = radius,
        lethal = lethal, zero = zero, wallOptimal = wallOptimal,
        score = score,
    }
end

local function selectPrecisionPlan(now)
    if not gv(C.rage_enable, true) then FX.best = nil return nil end
    local origin = client.eye_position()
    if not origin then return nil end
    local stats = weaponStats()
    local hbs = activeHitboxes()
    local best, bestScore = nil, -1e9

    for _, enemy in ipairs(entity.get_enemies()) do
        if entity.is_alive(enemy) then
            local name = entity.get_player_name(enemy)
            if not (name and WL[tostring(name):lower()]) then
                local slot = entity.get_player_slot(enemy)
                local st = posteriorOf(slot)
                local top = st.hyps
                if gv(C.res_enable, true) and type(top) == "table" then
                    local limit = math.min(3, #top)
                    for hi = 1, limit do
                        local hyp = top[hi]
                        for _, hb in ipairs(hbs) do
                            local plan = evaluatePlan(enemy, st, hyp, hb, origin, stats, now)
                            if plan and plan.score > bestScore then
                                bestScore, best = plan.score, plan
                            end
                        end
                    end
                else
                    local hyp = { offset = 0, weight = 1, mode = "default" }
                    for _, hb in ipairs(hbs) do
                        local plan = evaluatePlan(enemy, st, hyp, hb, origin, stats, now)
                        if plan and plan.score > bestScore then
                            bestScore, best = plan.score, plan
                        end
                    end
                end
            end
        end
    end

    FX.best = best
    return best
end

-- Apply all compensated values into engine rage/plist in one synchronized pass
local function applyPrecisionPlan(plan, now)
    local hcFloor = clamp(gv(C.rage_hc, 75), 0, 100)
    local minDmg = gv(C.rage_mindmg, 1)
    local hbs = activeHitboxes()
    local open = false

    if plan then
        local c1 = not gv(C.gate_lethal, true) or (plan.lethal and plan.dmg >= minDmg)
        local timingOk = not gv(C.bal_timing, true) or (plan.invOff <= plan.tolerance)
        local c2 = not gv(C.gate_zero, true) or (plan.zero and timingOk and plan.hc >= hcFloor * 0.5)
        local c3 = not gv(C.gate_wall, true) or plan.wallOptimal
        open = c1 and c2 and c3
        FX.gate.lethal, FX.gate.zero, FX.gate.wall, FX.gate.open = c1, c2, c3, open
        if open then FX.gateOpens += 1 else FX.gateBlocks += 1 end
        FX.residual = plan.invOff
        FX.predDmg = plan.dmg
        FX.waitTicks = BALL.wait
        FX.lastTarget = plan.enemy

        -- Dynamic numeric compensation: gate values adapt to the actual
        -- post-wall, post-residual shot instead of being static overrides.
        local dynHc = clamp(math.max(hcFloor, plan.hc >= hcFloor * 0.5 and hcFloor or 100), 0, 100)
        local dynMin = open and math.max(minDmg, math.min(plan.hp, math.floor(plan.dmg * 0.85))) or 100
        local useMP = gv(C.rage_multipnt, true) and (plan.invOff > plan.radius * 0.25)

        pcall(plist.set, plan.enemy, "High priority", true)
        pcall(plist.set, plan.enemy, "Whitelist", false)
        if gv(C.res_enable, true) then
            pcall(plist.set, plan.enemy, "Force body yaw", true)
            pcall(plist.set, plan.enemy, "Override yaw offset", plan.offset)
            pcall(plist.set, plan.enemy, "Override resolver", true)
        end
        pcall(plist.set, plan.enemy, "Override hitboxes", { plan.hitbox })
        pcall(plist.set, plan.enemy, "Override min damage", dynMin)
        pcall(plist.set, plan.enemy, "Override prefer body aim",
            (not plan.lethal and plan.hitbox ~= "head") and "Force" or "-")
        pcall(plist.set, plan.enemy, "Override safe point", plan.isWB and false or "-")

        pcall(rage.override_hitboxes, { plan.hitbox })
        pcall(rage.override_hitbox_priority, { plan.hitbox })
        pcall(rage.override_min_damage, dynMin)
        pcall(rage.override_hitchance, dynHc)
        pcall(rage.override_force_safe_point, not plan.isWB)
        pcall(rage.set_hitbox_config, plan.hitbox, {
            min_damage = dynMin,
            hitchance = dynHc,
            multipoint = useMP,
        })
        for _, hb in ipairs(HITBOXES) do
            pcall(rage.override_hitbox_min_damage, hb, dynMin)
            pcall(rage.override_hitbox_hitchance, hb, dynHc)
        end

        local st = posteriorOf(plan.slot)
        st.lastOffset = plan.offset
        -- suppress all other targets while a precision plan is locked
        for _, other in ipairs(entity.get_enemies()) do
            if other ~= plan.enemy then
                pcall(plist.set, other, "High priority", false)
            end
        end
    else
        FX.gate.lethal, FX.gate.zero, FX.gate.wall, FX.gate.open = false, false, false, false
        FX.residual, FX.predDmg, FX.waitTicks = 0, 0, 0
    end

    pcall(rage.override_target_selection, gv(C.rage_sel, "Highest damage"))
    pcall(rage.override_force_baim, gv(C.rage_baim_key, false) == true)
    pcall(rage.override_enabled, open)

    if gv(C.gate_status, nil) ~= nil and type(C.gate_status.set) == "function" then
        local txt = string.format("C1 %s | C2 %s | C3 %s | %s",
            FX.gate.lethal and "OK" or "--", FX.gate.zero and "OK" or "--",
            FX.gate.wall and "OK" or "--", open and "FIRE" or "HOLD")
        pcall(sv, C.gate_status, txt)
    end
end

--====================================================================
-- 6. AUTOMATED ANTI-PEEK & PREDICTION PEEK
--====================================================================
local function threatTimeline(head, now)
    local horizon = clamp(gv(C.aa_peekhorizon, 10), 2, 14)
    local exposed = 0
    local minETA = 99
    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local eHead = entity.get_player_hitbox_position(e, "head")
            if eHead and head then
                local frac = trace.line(head, eHead)
                if (frac or 0) > 0.98 then exposed += 1 end
                local st = posteriorOf(entity.get_player_slot(e))
                st.peekETA = 99
                st.visible = (frac or 0) > 0.98
                if gv(C.aa_antipeek, true) then
                    for t = 1, horizon do
                        local pred = movement.predict_position(e, t)
                        if pred then
                            local pHead = Vector3.new(pred.X, pred.Y + 4.4, pred.Z)
                            local pf = trace.line(head, pHead)
                            if (pf or 0) > 0.98 then
                                st.peekETA = t
                                if t < minETA then minETA = t end
                                break
                            end
                        end
                    end
                end
            end
        end
    end
    FX.exposedCount = exposed
    FX.peekETA = minETA
    return exposed, minETA
end

-- Choose the server-validated head yaw/side that minimizes threat exposure
local function defensiveYawSearch(head, now, dt)
    local _, camYawDeg = client.get_camera_angles_deg()
    local base = (camYawDeg or 0) * RAD
    local lim = clamp(gv(C.aa_limit, 72), 0, 86)
    local origin = entity.get_player_position(entity.get_local_player())
    if not head then return base * DEG, 1, 0 end

    local candidates = {}
    local offsets = { -lim, -lim * 0.66, -lim * 0.33, 0, lim * 0.33, lim * 0.66, lim }
    for _, side in ipairs({ -1, 1 }) do
        for _, o in ipairs(offsets) do
            candidates[#candidates + 1] = { yaw = base + side * o * RAD, side = side, delta = side * o }
        end
    end

    local best, bestScore = nil, -1e9
    local threats = {}
    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local p = entity.get_player_hitbox_position(e, "head")
            if p then
                local d = dist3(head, p)
                threats[#threats + 1] = { enemy = e, point = p, weight = 1 / math.max(6, d) }
            end
        end
    end
    local urgency = FX.peekETA <= 3 and 1.6 or 1.0
    local entropyPhase = math.sin(now * 2.3) * 0.22 + math.sin(now * 5.7) * 0.11

    for _, c in ipairs(candidates) do
        local testHead = rotateYawPoint(head, origin or head, c.delta * RAD * 0.35)
        local exposure = 0
        for _, t in ipairs(threats) do
            local f = trace.line(testHead, t.point)
            if (f or 0) > 0.98 then exposure += t.weight * urgency end
        end
        -- entropy term keeps the head off fixed resolver angles, smoothness
        -- prevents self-desync per-tick jitter during precision shots
        local entropy = -math.abs(math.abs(c.delta) - 58) * 0.0012
            + math.cos(c.delta * RAD * 3 + entropyPhase) * 0.35
        local smooth = -math.abs(norm(c.yaw * DEG - AA_RT.smoothYaw)) * 0.008
        local score = -exposure * 120 + entropy + smooth + math.abs(c.delta) * 0.006
        if score > bestScore then
            bestScore, best = score, c
        end
    end

    if not best then return base * DEG, 1, 0 end
    local targetDeg = norm(best.yaw * DEG)
    AA_RT.smoothYaw = lerp(AA_RT.smoothYaw, targetDeg, clamp((dt or 0.016) * 14, 0, 1))
    return norm(AA_RT.smoothYaw), best.side, best.delta
end

local function yawModifierForThreat()
    local m = gv(C.aa_modifier, "Threat-Adaptive")
    local amt = gv(C.aa_modamt, 28)
    if m == "Disabled" then return "Disabled" end
    if m == "Threat-Adaptive" then
        -- exposure spikes produce high-entropy rotations; hidden states stay calm
        local risk = FX.exposedCount > 0 and 1.0 or (FX.peekETA <= 3 and 0.7 or 0.28)
        local a = amt * risk
        return function(tick, baseYaw)
            local phase = tick * 0.61
            local jitter = math.sin(phase * 3.7) * math.sin(phase * 1.13) * a
            if FX.exposedCount > 0 and (tick % 7) == 0 then
                return clamp(jitter * 1.8, -a * 2, a * 2)
            end
            return jitter
        end
    end
    if m == "Spin" then
        return function(t) return (t * (110 + amt * 6)) % 360 - 180 end
    elseif m == "Sine" then
        return function(t) return math.sin(t * 2.8) * amt end
    elseif m == "Random" then
        return function() return (math.random() * 2 - 1) * amt end
    elseif m == "3-Way" then
        return function(t) return (math.floor(t * 5) % 3 - 1) * amt end
    elseif m == "5-Way" then
        return function(t) return (math.floor(t * 6) % 5 - 2) * (amt * 0.5) end
    end
    return function(t)
        local k = math.floor(t * 9) % 5
        return ((k % 2 == 0) and 1 or -1) * amt * ((k == 0 or k == 3) and 1 or 0.35)
    end
end

local function aaTick(now, dt)
    if not gv(C.aa_enable, true) then
        pcall(aa.reset)
        AA_RT.peekWindowUntil = 0
        return
    end
    local okI, info = pcall(aa.get_info)
    if not okI then info = nil end
    local head = (info and info.server_head_pos) or client.eye_position()
    local _, camYawDeg = client.get_camera_angles_deg()
    AA_RT.yaw = (camYawDeg or 0) * RAD

    threatTimeline(head, now)

    pcall(aa.override_pitch, gv(C.aa_pitch, "Down"))
    pcall(aa.override_fake_pitch, gv(C.aa_fakepitch, "Disabled"))
    local lim = clamp(gv(C.aa_limit, 72), 0, 86)
    pcall(aa.override_body_yaw, gv(C.aa_desync, true))
    pcall(aa.override_desync_limits, lim, lim)

    local manual = nil
    if gv(C.aa_manual_l, false) then manual = -90
    elseif gv(C.aa_manual_r, false) then manual = 90
    elseif gv(C.aa_manual_b, false) then manual = 180 end

    local targetYaw, side = nil, AA_RT.invert and -1 or 1
    local mode = gv(C.aa_yawmode, "Auto Defensive")
    if manual ~= nil then
        targetYaw = norm((camYawDeg or 0) + manual)
    elseif mode == "Auto Defensive" and head then
        local y, s = defensiveYawSearch(head, now, dt)
        targetYaw, side = y, s
    elseif mode == "Freestanding" and head then
        local bestYaw, bestFrac = nil, -1
        local base = AA_RT.yaw
        for i = 0, 19 do
            local a = base + (i - 9.5) * (TAU / 20)
            local dir = Vector3.new(-math.sin(a), 0, -math.cos(a))
            local f = trace.line(head, head + dir * 42)
            if (f or 0) > bestFrac then bestFrac = f or 0; bestYaw = a * DEG end
        end
        targetYaw = norm(bestYaw or (base * DEG))
    elseif mode == "At targets" and head then
        local sx, sz, w = 0, 0, 0
        for _, e in ipairs(entity.get_enemies()) do
            if entity.is_alive(e) then
                local p = entity.get_player_hitbox_position(e, "head")
                if p then
                    local wt = 1 / math.max(4, dist3(head, p))
                    sx += (p.X - head.X) * wt; sz += (p.Z - head.Z) * wt; w += wt
                end
            end
        end
        if w > 0 then targetYaw = norm(math.atan2(-sx, -sz) * DEG) end
    elseif mode == "Backward" then
        targetYaw = norm((camYawDeg or 0) + 180)
    end

    if targetYaw ~= nil then pcall(aa.override_yaw, targetYaw, "world") end
    local invertKey = gv(C.aa_invert, false) == true
    if invertKey ~= AA_RT.lastInvertKey then
        AA_RT.lastInvertKey = invertKey
        if invertKey then AA_RT.invert = not AA_RT.invert end
    end
    side = AA_RT.invert and -side or side
    AA_RT.desiredSide = side
    pcall(aa.override_inverter, side < 0)

    local fl = gv(C.aa_fakelag, true)
    pcall(aa.override_fake_lag, fl)
    if fl then
        local choke = gv(C.aa_choke, 9)
        if gv(C.aa_antipeek, true) and FX.peekETA <= 2 and FX.exposedCount == 0 then
            choke = math.min(14, choke + 3) -- hide during incoming peek window
        end
        pcall(aa.override_fake_lag_limit, choke)
        pcall(aa.override_fake_lag_variability, gv(C.aa_var, 30))
    end

    -- Prediction peek: release choke only when the precision gate is ready or
    -- when the incoming peek demands an instantaneous defensive side flip.
    local gateReady = FX.gate.open
    if gv(C.aa_predpeek, true) and gateReady and now > AA_RT.peekWindowUntil then
        AA_RT.peekWindowUntil = now + 0.09
        if gv(C.aa_teleport, false) then pcall(aa.force_teleport)
        else pcall(aa.unchoke) end
    elseif gv(C.aa_antipeek, true) and FX.peekETA <= 1 and FX.exposedCount > 0
        and now - AA_RT.lastDefensiveAt > 0.18 then
        AA_RT.lastDefensiveAt = now
        AA_RT.invert = not AA_RT.invert
        pcall(aa.override_inverter, AA_RT.invert)
        pcall(aa.override_yaw_offset, norm(gv(C.aa_offset, 0) + 125))
        if gv(C.aa_teleport, false) then pcall(aa.force_teleport)
        else pcall(aa.unchoke) end
    else
        pcall(aa.override_yaw_offset, gv(C.aa_offset, 0))
    end
    pcall(aa.override_yaw_modifier, yawModifierForThreat())
end

--====================================================================
-- 7. Ballistics telemetry + resolver baseline
--====================================================================
local function configureResolverBaseline()
    -- Disable brute-force / adaptive engine cycling: the Bayesian automatic
    -- posterior + authoritative plist overrides own every enemy angle.
    pcall(rage.set_resolver_enabled, false)
    pcall(rage.set_resolver_baim_after_misses, 0)
    pcall(rage.set_resolver_miss_limit, 1)
end

local function updateBallistics(now, dt)
    calibrateSeed(false)
    local w = pcall(weapon.get_active) and weapon.get_active() or nil
    local rawSpread = weapon.get_spread() or 0
    local rawInacc = weapon.get_inaccuracy() or 0
    CAL.spread, CAL.inacc, CAL.seed = rawSpread, rawInacc, weapon.get_seed() or 0
    CAL.shot = currentShot()
    local scoped = (w and w.is_scoped) or weapon.is_scoped() or false
    local duck = movement.is_ducking() or false
    BALL.spread = engineSpread(rawSpread, scoped, duck)
    BALL.inacc = rawInacc
    BALL.floor = duck and 0.0015 or 0.003
    BALL.recovery = duck and 0.38 or 0.62
    BALL.penalty = accuracyRecover(math.max(rawInacc, BALL.floor), BALL.floor, BALL.recovery, dt or 0.015625)
    BALL.converged = (rawInacc <= BALL.floor + 0.0004)

    -- Analytic convergence wait for the distance/hitbox-dependent inacc target
    local dist = (FX.best and FX.best.dist) or 180
    local radius = (FX.best and FX.best.tolerance) or 0.14
    local target = clamp(radius / math.max(10, dist) * 0.55, BALL.floor + 0.0002, 0.05)
    BALL.wait = accuracyWaitTicks(math.max(BALL.penalty, rawInacc), BALL.floor, BALL.recovery, target)
    if CAL.srvNospread and gv(C.bal_nospread, true) then BALL.wait = 0 end
    if BALL.wait > clamp(gv(C.bal_wait, 4), 0, 12) then BALL.wait = clamp(gv(C.bal_wait, 4), 0, 12) end
end

--====================================================================
-- 8. Event callbacks with Bayesian feedback & self-calibration
--====================================================================
client.set_event_callback("aim_fire", function(e)
    if not e then return end
    FX.shotsFired += 1
    local tgt = e.target and posteriorOf(e.target) or nil
    local plan = FX.best
    FX.shotMeta[e.id] = {
        offset = (plan and plan.offset) or (tgt and tgt.lastOffset) or 0,
        seed = (plan and plan.invSeed) or CAL.seed,
        residual = (plan and plan.invOff) or 0,
        damage = (plan and plan.dmg) or (e.damage or 0),
        isWB = plan and plan.isWB or false,
        thickness = (plan and plan.thickness) or 0,
        hitbox = (plan and plan.hitbox) or e.hitbox,
        hc = (plan and plan.hc) or e.hitchance,
    }
    if gv(C.fx_tracer, true) then
        local from = e.origin or client.eye_position()
        local to = e.point or from
        FX.shots[#FX.shots + 1] = {
            from = from, to = to, t = globals.realtime(),
            color = cget(C.esp_col_vis, 70, 235, 210),
        }
    end
    if gv(C.bal_dt, true) and FX.gate.open then
        local okC, charged = pcall(rage.is_double_tap_charged)
        local okS, shifting = pcall(rage.is_double_tap_shifting)
        if okC and charged and (not okS or not shifting) then
            pcall(rage.shift_ticks, 12)
        end
    end
end)

client.set_event_callback("aim_hit", function(e)
    if not e then return end
    FX.hits += 1
    local meta = FX.shotMeta[e.id]
    FX.shotMeta[e.id] = nil
    local st = e.target and posteriorOf(e.target) or nil
    if st then
        local off = meta and meta.offset or st.lastOffset
        st.misses = 0
        st.lastHitOffset = off
        st.lastHitT = globals.realtime()
        -- Bayesian reinforcement of the confirmed angle
        for _, h in ipairs(st.hyps) do
            h.weight *= (math.abs(h.offset - off) <= 10) and 2.6 or 0.55
        end
        normalizeHyps(st)
    end
    -- Self-calibrate wall loss bias against authoritative server damage
    if meta and meta.isWB and meta.damage > 0 and (e.damage or 0) > 0 then
        local ratio = clamp((e.damage or 0) / meta.damage, 0.6, 1.6)
        FX.wallLossBias = clamp(FX.wallLossBias * lerp(1, ratio, 0.12), 0.45, 1.8)
        FX.wallThicknessBias = clamp(FX.wallThicknessBias * lerp(1, 1 / ratio, 0.06), 0.5, 1.7)
    end
    local pt = e.target and entity.get_player_hitbox_position(e.target, e.hitbox or "head")
    if pt and gv(C.fx_hitmarker, true) then
        FX.impacts[#FX.impacts + 1] = { pos = pt, t = globals.realtime(), color = col3(255, 230, 90), hit = true }
        if gv(C.snd_ksenable, true) or gv(C.snd_hsenable, true) then
            pcall(sounds.play_spatial, "sparkle", pt, 0.55, 1.15)
        end
    end
    if gv(C.fx_hitlog, true) then
        local nm = e.target and entity.get_player_name(e.target) or "?"
        FX.hitLines[#FX.hitLines + 1] = {
            text = string.format("HIT %s | %s | %d dmg | %d%% | off %.0f",
                tostring(nm), tostring(e.hitbox or "?"), math.floor(e.damage or 0),
                math.floor(e.hitchance or 0), meta and meta.offset or 0),
            t = globals.realtime(),
        }
        if #FX.hitLines > 6 then table.remove(FX.hitLines, 1) end
    end
end)

client.set_event_callback("aim_miss", function(e)
    if not e then return end
    local meta = FX.shotMeta[e.id]
    FX.shotMeta[e.id] = nil
    local st = e.target and posteriorOf(e.target) or nil
    if e.reason == "spread" then
        -- Spread miss never invalidates the yaw posterior; it demands stronger
        -- inverse compensation / additional accuracy convergence ticks.
        BALL.wait = math.max(BALL.wait, 2)
        FX.wallLossBias = clamp(FX.wallLossBias * 0.98, 0.45, 1.8)
    elseif e.reason == "resolver" and st then
        st.misses += 1
        local bad = meta and meta.offset or st.lastOffset
        for _, h in ipairs(st.hyps) do
            h.weight *= (math.abs(h.offset - bad) <= 10) and 0.25 or 1.25
        end
        normalizeHyps(st)
    elseif e.reason == "occlusion" and st then
        FX.wallThicknessBias = clamp(FX.wallThicknessBias * 1.08, 0.5, 1.7)
        FX.wallLossBias = clamp(FX.wallLossBias * 1.05, 0.45, 1.8)
    end
    if e.target and gv(C.fx_impact, true) then
        local pt = entity.get_player_hitbox_position(e.target, e.hitbox or "chest")
        if pt then
            FX.impacts[#FX.impacts + 1] = { pos = pt, t = globals.realtime(), color = col3(255, 90, 90), hit = false }
        end
    end
end)

local function isMyKill(attacker)
    local me = entity.get_player_slot(entity.get_local_player())
    local a = entity.get_player_slot(attacker)
    return me ~= nil and a ~= nil and me == a
end

client.set_event_callback("player_death", function(e)
    if not e then return end
    if isMyKill(e.attacker) then
        FX.kills += 1
        if gv(C.kill_say, false) then
            local words = tostring(gv(C.kill_words, "dylan.cc"))
            local lines = {}
            for w in words:gmatch("[^,]+") do
                local s = w:match("^%s*(.-)%s*$")
                if s and #s > 0 then lines[#lines + 1] = s end
            end
            if #lines > 0 then pcall(chat.say, lines[math.random(1, #lines)]) end
        end
    end
end)

client.set_event_callback("round_start", function()
    for k in pairs(RS) do RS[k] = nil end
    FX.hitLines = {}
    FX.shotMeta = {}
    FX.wallLossBias, FX.wallThicknessBias = 1.0, 1.0
    CAL.locked, CAL.candidate, CAL.confirm = false, nil, 0
    CAL.lastTry, CAL.lastTick, CAL.scanCursor = 0, 0, 256
end)

-- Keep audio/clantag synchronized with menu edits
for _, key in ipairs({ "snd_hsenable", "snd_hs", "snd_hsid", "snd_custom", "snd_hsvol", "snd_hspitch",
                       "snd_ksenable", "snd_ks", "snd_ksvol", "snd_kspitch" }) do
    if C[key] and type(C[key].set_callback) == "function" then
        pcall(function() C[key]:set_callback(function() applySounds() end) end)
    end
end
for _, key in ipairs({ "tag_enable", "tag_text", "tag_anim", "tag_speed" }) do
    if C[key] and type(C[key].set_callback) == "function" then
        pcall(function() C[key]:set_callback(function() applyClantag() end) end)
    end
end

--====================================================================
-- 9. Visuals / precision HUD (API render only)
--====================================================================
local function screenPos(p)
    if not p then return nil end
    local x, y, on = render.world_to_screen(p)
    if x == nil or y == nil then return nil end
    return x, y, on
end

local function drawSkeleton(e, c)
    local parts = { "head", "chest", "pelvis", "right_arm", "left_arm", "right_leg", "left_leg" }
    local pts = {}
    for _, hb in ipairs(parts) do
        local p = entity.get_player_hitbox_position(e, hb)
        if p then
            local x, y, on = screenPos(p)
            if on == true then pts[hb] = { x, y } end
        end
    end
    local bones = {
        { "head", "chest" }, { "chest", "pelvis" },
        { "chest", "right_arm" }, { "chest", "left_arm" },
        { "pelvis", "right_leg" }, { "pelvis", "left_leg" },
    }
    for _, b in ipairs(bones) do
        local a, c2 = pts[b[1]], pts[b[2]]
        if a and c2 then render.line(a[1], a[2], c2[1], c2[2], c, 1.4) end
    end
end

local function drawOovArrow(e, c, sw, sh)
    local p = entity.get_player_hitbox_position(e, "head")
    if not p then return end
    local x, y, on = screenPos(p)
    if on == true then return end
    local cx, cy = sw / 2, sh / 2
    local dx, dy = (x or cx) - cx, (y or cy) - cy
    local a = math.atan2(dy, dx)
    local pad = 42
    local rx, ry = cx + math.cos(a) * (sw / 2 - pad), cy + math.sin(a) * (sh / 2 - pad)
    local t1 = { rx + math.cos(a + 2.5) * 10, ry + math.sin(a + 2.5) * 10 }
    local t2 = { rx + math.cos(a - 2.5) * 10, ry + math.sin(a - 2.5) * 10 }
    render.triangle(vector(rx, ry), vector(t1[1], t1[2]), vector(t2[1], t2[2]), c, true, 1)
end

local function paintESP(now, sw, sh)
    if not gv(C.esp_enable, true) then return end
    local eye = client.eye_position()
    local maxd = gv(C.esp_maxdist, 500)
    local target = rage.get_target()
    local colEnemy = cget(C.esp_col_enemy, 235, 65, 75)
    local colVis = cget(C.esp_col_vis, 70, 235, 210)
    local colFill = cget(C.esp_col_fill, 20, 24, 34)

    for _, e in ipairs(entity.get_enemies()) do
        if entity.is_alive(e) then
            local pos = entity.get_player_position(e)
            local head = entity.get_player_hitbox_position(e, "head")
            local feet = entity.get_player_hitbox_position(e, "left_leg") or pos
            if pos and head then
                local dist = dist3(eye, head)
                if dist <= maxd then
                    local hx, hy, hon = screenPos(head)
                    local fx, fy = screenPos(feet)
                    local frac = trace.line(eye, head)
                    local c = (frac or 0) > 0.98 and colVis or colEnemy
                    local isTarget = target and (target.player == e or target.slot == entity.get_player_slot(e))
                    if hon == true and hx and hy then
                        local y1 = hy - 4
                        local y2 = (fy and fy > hy + 8) and fy or hy + dist3(head, feet) * 4
                        local halfW = clamp(4200 / math.max(20, dist), 9, 34)
                        local x1, yTop = hx - halfW, y1
                        local w, h = halfW * 2, math.max(18, y2 - y1)
                        if gv(C.esp_fill, true) then render.rect_filled(x1, yTop, w, h, colFill, 2, 1) end
                        if gv(C.esp_box, true) then render.rect(x1, yTop, w, h, isTarget and col3(255, 220, 70) or c, 2, 1.4, 2) end
                        if gv(C.esp_skel, true) then drawSkeleton(e, c) end
                        local ty = yTop - 14
                        if gv(C.esp_name, true) then
                            render.text(x1, ty, tostring(entity.get_player_name(e) or "?"), c, 12, true, false); ty -= 13
                        end
                        if gv(C.esp_weapon, true) then
                            render.text(x1, ty, tostring(entity.get_player_weapon_name(e) or ""), col3(190, 195, 210), 11, true, false); ty -= 13
                        end
                        if gv(C.esp_dist, true) then
                            render.text(x1, ty, string.format("%dm", math.floor(dist)), col3(170, 175, 190), 11, true, false)
                        end
                        local hp = entity.get_player_health(e) or 0
                        local armor = entity.get_player_armor(e) or 0
                        if gv(C.esp_health, true) then
                            render.rect_filled(x1 - 6, yTop, 3, h, col3(25, 25, 30), 0, 1)
                            render.rect_filled(x1 - 6, yTop + h * (1 - clamp(hp / 100, 0, 1)), 3, h * clamp(hp / 100, 0, 1),
                                hp > 50 and col3(90, 235, 130) or (hp > 25 and col3(245, 195, 60) or col3(240, 65, 65)), 0, 2)
                        end
                        if gv(C.esp_armor, true) and armor > 0 then
                            render.rect_filled(x1 + w + 3, yTop, 3, h, col3(25, 25, 30), 0, 1)
                            render.rect_filled(x1 + w + 3, yTop + h * (1 - clamp(armor / 100, 0, 1)), 3, h * clamp(armor / 100, 0, 1), col3(90, 170, 255), 0, 2)
                        end
                    elseif gv(C.esp_oov, true) then
                        drawOovArrow(e, c, sw, sh)
                    end
                end
            end
        end
    end
end

local function paintEffects(now, sw, sh)
    local life = gv(C.fx_lifetime, 0.45)
    local keep = {}
    for _, s in ipairs(FX.shots) do
        if now - s.t <= life and gv(C.fx_tracer, true) then
            local a = clamp(1 - (now - s.t) / life, 0, 1)
            local fx, fy = screenPos(s.from)
            local tx, ty = screenPos(s.to)
            if fx and tx then
                render.line(fx, fy, tx, ty, col3(s.color.R * 255 * a, s.color.G * 255 * a, s.color.B * 255 * a), 1.6, 2)
            end
            keep[#keep + 1] = s
        end
    end
    FX.shots = keep

    keep = {}
    for _, im in ipairs(FX.impacts) do
        if now - im.t <= life and (gv(C.fx_impact, true) or (im.hit and gv(C.fx_hitmarker, true))) then
            if im.hit and gv(C.fx_hitmarker, true) then
                local cx, cy = sw / 2, sh / 2
                local gap, len, c = 6, 9, im.color
                render.line(cx - gap - len, cy - gap - len, cx - gap, cy - gap, c, 1.6, 8)
                render.line(cx + gap, cy - gap, cx + gap + len, cy - gap - len, c, 1.6, 8)
                render.line(cx - gap - len, cy + gap + len, cx - gap, cy + gap, c, 1.6, 8)
                render.line(cx + gap, cy + gap, cx + gap + len, cy + gap + len, c, 1.6, 8)
            elseif not im.hit and gv(C.fx_impact, true) then
                local x, y, on = screenPos(im.pos)
                if on == true then render.circle(x, y, 3.5, im.color, 1.3, 3) end
            end
            keep[#keep + 1] = im
        end
    end
    FX.impacts = keep

    keep = {}
    for _, l in ipairs(FX.hitLines) do
        if now - l.t <= 4.5 and gv(C.fx_hitlog, true) then keep[#keep + 1] = l end
    end
    FX.hitLines = keep
    for i, l in ipairs(FX.hitLines) do
        render.text(14, sh / 2 + 40 + i * 15, l.text, col3(240, 210, 90), 12, true, false)
    end

    if gv(C.fx_target3d, true) and FX.best then
        render3d.wire_box(CFrame.new(FX.best.point), Vector3.new(1.0, 1.0, 1.0), col3(255, 80, 80), 0.35, true)
        render3d.ring(FX.best.point - Vector3.new(0, 0.8, 0), 1.6, 0.1, col3(255, 210, 70), 0.25, true)
    end
end

local function paintHUD(now, dt)
    local _, sh = render.screen_size()
    if gv(C.fx_watermark, true) then
        local fps = dt and dt > 0 and math.floor(1 / dt) or 0
        local ping = math.floor((client.latency() or 0) * 1000)
        local choke = globals.choke_ticks()
        local wtext = string.format("dylan.cc | %d fps | %d ms | choke %d | %s",
            fps, ping, choke, FX.gate.open and "PRECISION FIRE" or "GATE HOLD")
        render.rect_filled(10, 10, render.measure_text(wtext, 12).X + 18, 24, col3(12, 14, 20), 4, 1)
        render.text(19, 15, wtext, col3(90, 235, 215), 12, true, false)
    end

    if gv(C.fx_gatehud, true) then
        local lines = {
            string.format("C1 LETHAL %s | C2 ZERO %s | C3 WALL %s",
                FX.gate.lethal and "+" or "-", FX.gate.zero and "+" or "-", FX.gate.wall and "+" or "-"),
            string.format("inacc %.5f -> floor %.5f | wait %dt | spread %.5f",
                BALL.inacc, BALL.floor, BALL.wait, BALL.spread),
            string.format("seed %d | salt %d (%s) | shot %d | residual %.3f studs",
                CAL.seed, CAL.salt, CAL.locked and "LOCK" or "SYNC", CAL.shot, FX.residual),
            string.format("wallBias %.2f/%.2f | peekETA %dt | exposed %d",
                FX.wallThicknessBias, FX.wallLossBias, FX.peekETA, FX.exposedCount),
        }
        if FX.best then
            lines[#lines + 1] = string.format("plan %s %s | off %+.0f deg | dmg %.0f/%.0f | hc %.0f%% | %s",
                tostring(FX.best.name or "?"), tostring(FX.best.hitbox), FX.best.offset,
                FX.best.dmg, FX.best.hp, FX.best.hc, tostring(FX.best.mode))
        end
        for i, l in ipairs(lines) do
            render.text(12, 42 + i * 15, l, col3(175, 220, 215), 11, true, false)
        end
    end

    if gv(C.fx_indicator, true) then
        if gv(C.rage_dt, false) and rage.is_dt_active() then
            render.indicator(255, 190, 40, 255, "TICKBASE")
        end
        if gv(C.aa_enable, true) then
            render.indicator(90, 235, 215, 255, string.format("AUTO AA | %s | ETA %dt | %s",
                gv(C.aa_yawmode, "Auto Defensive"), FX.peekETA,
                FX.exposedCount > 0 and "DEFEND" or "HOLD"))
        end
        if FX.best and FX.best.isWB then
            render.indicator(255, 90, 90, 255, string.format("WALL %s | %d dmg | %.1f studs",
                tostring(FX.best.hitbox), math.floor(FX.best.dmg), FX.best.thickness))
        end
        if not FX.gate.open and FX.best then
            render.indicator(255, 140, 40, 255, "PRECISION GATE HOLD")
        end
    end
end

local function chamsTick()
    if not gv(C.chams_enable, true) then
        pcall(chams.set_enabled, false)
        pcall(chams.clear_overrides)
        return
    end
    pcall(chams.set_enabled, true)
    local visC = cget(C.chams_vis_col, 90, 230, 255)
    local occC = cget(C.chams_occ_col, 255, 60, 70)
    pcall(chams.override_visible, visC, gv(C.chams_vis, "Neon"), 0.1)
    pcall(chams.override_occluded, occC, gv(C.chams_occ, "Wireframe"), 0.25)
    if gv(C.chams_target, true) and FX.best then
        pcall(chams.apply_to_player, FX.best.enemy,
            { Color = col3(255, 220, 70), Material = "Pulse", Transparency = 0.05 },
            { Color = col3(255, 120, 40), Material = "Neon", Transparency = 0.12 })
    end
end

client.set_event_callback("paint", function(dt)
    render.clear()
    render3d.clear()
    local now = globals.realtime()
    local sw, sh = render.screen_size()
    pcall(paintESP, now, sw, sh)
    pcall(paintEffects, now, sw, sh)
    pcall(paintHUD, now, dt or globals.frametime())
end)

--====================================================================
-- 10. 64Hz main loop
--====================================================================
local lastPlan = 0
local lastBase = 0
local lastChams = 0

events.on_tick(function()
    local now = globals.curtime()
    local rt = globals.realtime()
    local dt = globals.frametime()

    updateBallistics(rt, dt)
    if rt - lastBase >= 0.25 then
        lastBase = rt
        configureResolverBaseline()
    end
    if rt - lastPlan >= clamp(gv(C.wb_refresh, 32) or 32, 16, 120) / 1000 then
        lastPlan = rt
        local plan = selectPrecisionPlan(rt)
        applyPrecisionPlan(plan, rt)
    end
    if gv(C.res_enable, true) then
        for _, e in ipairs(entity.get_enemies()) do
            if entity.is_alive(e) then
                local name = entity.get_player_name(e)
                if name and WL[tostring(name):lower()] then
                    pcall(plist.set, e, "Whitelist", true)
                else
                    pcall(plist.set, e, "Whitelist", false)
                    pcall(updatePosterior, posteriorOf(entity.get_player_slot(e)), e, now)
                end
            end
        end
        if gv(C.res_forcekey, false) == true then
            local fv = gv(C.res_forceval, 58)
            for _, e in ipairs(entity.get_enemies()) do
                if entity.is_alive(e) then
                    pcall(plist.set, e, "Force body yaw", true)
                    pcall(plist.set, e, "Override yaw offset", fv)
                end
            end
        end
    else
        pcall(plist.reset_all)
    end
    aaTick(now, dt)
    if rt - lastChams >= 0.25 then
        lastChams = rt
        chamsTick()
    end
end)

client.set_event_callback("shutdown", function()
    pcall(aa.reset)
    pcall(rage.reset)
    pcall(rage.set_resolver_enabled, true)
    pcall(plist.reset_all)
    pcall(chams.clear_overrides)
    pcall(sounds.reset_hitsound)
    pcall(sounds.reset_killsound)
    pcall(clantag.reset)
    pcall(render.clear)
    pcall(render3d.clear)
end)

configureResolverBaseline()
notify("dylan.cc", "Precision API build loaded | inverse spread + automatic resolver", 3, true)
