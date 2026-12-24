local TRASH = {
    "lol how",
    "lmao iq",
    "how bro",
    "iq issue",
    "bro lol",
    "lmao cope",
    "free kill",
    "sit down",
    "how lmao",
    "bro folded",
    "skill issue",
    "lol next",
    "not even close",
    "lmao aim",
    "bro really",
    "lol dead",
}
local S = {
    res_on = true, res_mode = "Auto", baim_after = 2, auto_baim = true, auto_safe = true,
    auto_dmg = true, auto_hitbox = true, auto_hc = true, auto_multipoint = true,
    force_hs = false, force_hc = false,
    wallbang = true, wallbang_max_walls = 4, wallbang_min_pen = 0.25,
    wallbang_min_dmg_ratio = 0.25, wallbang_prefer_lethal = true,
    wallbang_smart_score = true, wallbang_thickness_penalty = 0.6,
    wallbang_mat_bonus = true, wallbang_max_pen_dist = 6.246,
    wallbang_max_entry_dist = 208.2, wallbang_glass_bonus = true,
    base_hc = 65, base_min_dmg_ratio = 0.7,
    spread_comp = true, comp_strength = 100, comp_k = 1, comp_last_spread = 0,
    comp_last_sigma = 0, comp_last_p_head = 1, comp_last_p_body = 1,
    comp_last_cone_ratio = 0, comp_shot_p_head = 1, comp_shot_sigma = 0,
    comp_dx = 0, comp_dy = 0, comp_shot_dx = 0, comp_shot_dy = 0,
    comp_recoil_pp = 0, comp_recoil_py = 0, comp_plist_p = 1, comp_plist_hb = "head",
    wallbang_scan_points = 5, wallbang_scan_radius = 0.8,
    nospread_srv = false,
    fastrun = true, fastrun_speed = 30, fastrun_hold = 0.14, fastrun_stopping = false,
    fastrun_orig = nil, fastrun_until = 0, cur_spd = 0,
    instant_fire = true, instant_min_p = 0.62, instant_ts = 0, instant_count = 0,
    wallbang_instant = true, wallbang_lethal_p = 0.45,
    bt_auto = true, bt_window = 8, bt_min_gain = 1.15, bt_best_p = 0, bt_best_age = 0, bt_count = 0, rr = 0,
    perf_on = true, perf_budget = 0.0025, perf_gov = 1, perf_cost = 0, perf_avg = 0,
    aa_on = true, aa_pitch_mode = "Auto", aa_yaw_mode = "Auto", aa_desync = 86,
    aa_lag = 12, aa_var = 35, aa_jitter = true, aa_def = true, aa_inv = false,
    anti_peek = true, anti_peek_angle_deg = 180, anti_peek_choke_boost = true,
    anti_peek_detect_frames = 2, anti_peek_last_switch = 0, anti_peek_state = "idle",
    anti_peek_state_timer = 0, anti_peek_detect_score = 0, anti_peek_enemy_slot = nil,
    anti_peek_peeker_info = nil, anti_aimbot = true, anti_aimbot_score = 0,
    lag_comp = true, lag_comp_backtrack_ticks = 8, lag_comp_min_hc_boost = 12,
    lag_comp_trust_timeout = 0.3, lag_comp_history = {},
    multi_target = true, multi_target_max = 4, revert_guard = true,
    revert_guard_cooldown = 0.4,
    aud_on = true, aud_hs = "skeet", aud_ks = "fatality", aud_spatial = true, aud_pitch = 100,
    chat_on = true, chat_kill = true, tag_on = true, tag_text = "penablox",
    tag_anim = "Marquee", tag_speed = 300, last_say = 0, last_flick = 0,
    last_wep = nil, last_ammo = 0, last_reload = 0, last_seed = 0,
    shots = 0, hits = 0, miss = 0, hs = 0, body = 0, wb = 0,
    cur_mode = "Auto", cur_hc = 65, cur_dmg = 40, cur_angle = 0, cur_hitbox = "head",
    cur_mp_scale = 0.5, cur_wb = false, cur_wb_walls = 0, cur_side = 1,
    cur_block = false, cur_block_reason = "", cur_multi_count = 0,
    wep_ts = 0, wep_cache = nil, tick_interval = 0.015, native_sync = true,
    peek_pred_fire = true, vis3d = true, peek_predicted = false,
    exploit_on = true, exploit_no_recoil = true, exploit_no_spread = false,
    exploit_silent_aim = false, exploit_freecam = false, exploit_auto_reload = true,
    exploit_auto_scope = false, exploit_force_fire = false, exploit_force_ground = false,
    exploit_bhop = false, exploit_bhop_mode = "auto", exploit_bhop_touch = true,
    exploit_bhop_key = "Space", exploit_bhop_threshold = 0.15,
    exploit_bhop_last_jump = 0, exploit_bhop_hit_times = {},
    exploit_silent_target = nil, exploit_freecam_ax = 0, exploit_freecam_ay = 0,
    exploit_freecam_last = 0, last_exploit_ts = 0, exploit_wait_ts = 0,
    exploit_no_recoil_last = 0, exploit_no_recoil_k = 1.0,
    exploit_no_recoil_k_min = 1.0, exploit_no_recoil_k_max = 4.0,
    exploit_no_recoil_attempts = 0, exploit_no_recoil_success = 0,
    exploit_no_spread_last = 0, exploit_no_spread_k = 1.0,
    exploit_no_spread_k_min = 1.0, exploit_no_spread_k_max = 4.0,
    exploit_bhop_auto_hold = false, exploit_bhop_auto_hold_ts = 0,
    exploit_bhop_auto_hold_enabled = true, exploit_bhop_auto_hold_grace = 0.5,
    wb_last_materials = {}, wb_last_thickness = 0, wb_engine_valid = false,
    wb_engine_dmg = 0, pen_engine_cache = {}, pen_engine_ts = 0,
}
if database then
    local ok, cfg = pcall(database.read, "hvh_overdrive_cfg")
    if ok and type(cfg) == "table" then
        for k, v in pairs(cfg) do if S[k] ~= nil then S[k] = v end end
    end
end
local DB, H, WEP_INFO, PEEK_TRACK = {}, {}, {}, {}
local local_player = nil
local HUD, HUD_INIT, LAST_TICK = {}, false, 0
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local clamp = function(v, a, b) if v < a then return a end if v > b then return b end return v end
local lerp = function(a, b, t) return a + (b - a) * t end
local norm_angle = function(a) a = a % 360 if a > 180 then a = a - 360 end if a < -180 then a = a + 360 end return a end
local angle_diff = function(a, b) return norm_angle(a - b) end
local dist3 = function(a, b) local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z return math.sqrt(dx * dx + dy * dy + dz * dz) end
local get_slot = function(e) if type(e) == "number" then return e end if not e then return -1 end return entity.get_player_slot(e) or e end
local try = function(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end
local mod = function(m, k) if type(m) == "table" then return m[k] end return nil end
local rgb = function(r, g, b, a) if color then return color(r, g, b, a) end return Color3.fromRGB(r, g, b) end
local vec2 = function(x, y) if vector then return vector(x, y) end return Vector2.new(x, y) end
local notify_api = notify
local notify = function(a, b, c, d)
    local t, x, dur, snd = a, b, c, d
    if type(a) == "table" then t = a.Title x = a.Text dur = a.Duration snd = a.Sound end
    if notify_api then pcall(notify_api, t, x, dur, snd) return end
    if client and client.log then pcall(client.log, "[HvH] " .. tostring(t) .. ": " .. tostring(x)) end
end
local RAY_C, WB_C, MWT_C = {}, {}, {}
local SP_C = { tick = -1, map = {} }
local pk = function(v, g)
    return ((math.floor(v.X / g + 0.5) + 8192) * 16384 + (math.floor(v.Y / g + 0.5) + 8192)) * 16384 + (math.floor(v.Z / g + 0.5) + 8192)
end
local line_c = function(a, b, ttl)
    local now = globals.curtime()
    local k1 = pk(a, 2)
    local m = RAY_C[k1]
    if not m then m = {} RAY_C[k1] = m end
    local k2 = pk(b, 2)
    local e0 = m[k2]
    if e0 and now - e0.ts < (ttl or 0.02) then e0.hits = (e0.hits or 0) + 1 return e0.f, e0.ent, e0.hp end
    local f, ent, hp = trace.line(a, b)
    m[k2] = { f = f, ent = ent, hp = hp, ts = now }
    return f, ent, hp
end
local ray_sweep = function()
    local now = globals.curtime()
    for k1, m in pairs(RAY_C) do
        for k2, v in pairs(m) do
            if now - v.ts > 0.5 then m[k2] = nil end
        end
        if not next(m) then RAY_C[k1] = nil end
    end
    for k1, m in pairs(WB_C) do
        for k2, v in pairs(m) do
            if now - v.ts > 0.3 then m[k2] = nil end
        end
        if not next(m) then WB_C[k1] = nil end
    end
    for k1, m in pairs(MWT_C) do
        for k2, v in pairs(m) do
            if now - v.ts > 0.3 then m[k2] = nil end
        end
        if not next(m) then MWT_C[k1] = nil end
    end
end
local PL_C, RG_C = {}, {}
local plist_raw_set = plist and plist.set or function() end
local plist_set = function(e, k, v)
    local s = get_slot(e)
    local m = PL_C[s] if not m then m = {} PL_C[s] = m end
    local old = m[k]
    if old ~= nil then
        if type(v) == "table" and type(old) == "table" then
            if #v == #old then
                local same = true
                for i = 1, #v do if v[i] ~= old[i] then same = false break end end
                if same then return end
            end
        elseif old == v then return end
    end
    m[k] = v
    plist_raw_set(e, k, v)
end
local rage_hc = function(hb, v)
    local k = "hc" .. hb
    if RG_C[k] == v then return end
    RG_C[k] = v
    try(rage.override_hitbox_hitchance, hb, v)
end
local rage_mind = function(hb, v)
    local k = "md" .. hb
    if RG_C[k] == v then return end
    RG_C[k] = v
    try(rage.override_hitbox_min_damage, hb, v)
end
local rage_safe = function(v)
    if RG_C.sp == v then return end
    RG_C.sp = v
    try(rage.override_force_safe_point, v)
end
local EN_C, EN_TS = nil, -1
local get_enemies_c = function()
    local now = globals.curtime()
    if not EN_C or now - EN_TS >= 0.02 then EN_C = entity.get_enemies() EN_TS = now end
    return EN_C
end
local HB_RADIUS = { head = 1.05, chest = 1.55, pelvis = 1.7, right_arm = 0.95, left_arm = 0.95, right_leg = 1.0, left_leg = 1.0 }
local HB_NUM = { head = 1, chest = 2, pelvis = 3 }
local hitbox_pos = function(target, hb)
    if not target then return nil end
    local fn = entity and (entity.get_player_hitbox_position or entity.get_hitbox_position)
    if fn then
        local ok, p = pcall(fn, target, hb)
        if ok and p then return p end
        local n = HB_NUM[hb]
        if n then
            for _, id in ipairs({ n, n - 1 }) do
                local ok2, p2 = pcall(fn, target, id)
                if ok2 and p2 then return p2 end
            end
        end
    end
    local pos = try(entity.get_player_position, target)
    if not pos then return nil end
    local off = (hb == "head" and 1.5) or (hb == "chest" and 0.6) or 0.1
    return pos + Vector3.new(0, off, 0)
end
local update_local_player = function()
    local p = entity.get_local_player()
    if p then local_player = p end
    return local_player
end
local get_local_ctx = function()
    local lp = update_local_player()
    if not lp then return { player = nil, pos = Vector3.new(), eye = Vector3.new(0, 1.5, 0), vel = Vector3.new(), spd = 0, hp = 100, pitch = 0, yaw = 0 } end
    local lpos = try(entity.get_player_position, lp) or Vector3.new()
    local lvel = try(entity.get_player_velocity, lp) or Vector3.new()
    local lspd = try(entity.get_player_speed, lp) or 0
    local lhp = try(entity.get_player_health, lp) or 100
    local pitch, yaw = client.get_pitch_yaw()
    local p_deg = math.deg(pitch or 0)
    local y_deg = math.deg(yaw or 0)
    local ex, eyy, ez = try(client.eye_position)
    local eye = (type(ex) == "number") and Vector3.new(ex, eyy or 0, ez or 0) or (lpos + Vector3.new(0, 1.5, 0))
    return { player = lp, pos = lpos, eye = eye, vel = lvel, spd = lspd, hp = lhp, pitch = p_deg, yaw = y_deg }
end
local init_hud = function()
    if HUD_INIT then return end
    if not (Drawing and Drawing.new) then HUD_INIT = true return end
    for i = 1, 10 do HUD["t" .. i] = Drawing.new("Text") end
    HUD_INIT = true
    for i = 1, 10 do
        local o = HUD["t" .. i]
        try(function()
            o.Visible = true o.Size = 14 o.Font = 0 o.Outline = true
            o.Position = vec2(15, 15 + (i - 1) * 18)
            o.Color = rgb(255, 255, 255)
            o.ZIndex = 100 o.Text = ""
        end)
    end
end
local set_hud = function(line, text, r, g, b)
    local o = HUD["t" .. line]
    if not o then return end
    if o._t == text then return end
    o._t = text
    o.Text = text
    o.Color = rgb(r or 255, g or 255, b or 255)
end
local get_wep = function()
    local now = globals.curtime()
    if now - S.wep_ts < 0.1 and S.wep_cache then return S.wep_cache end
    local w = nil
    if weapon and weapon.get_active then w = try(weapon.get_active) end
    if not w and client and client.get_weapon then w = try(client.get_weapon) end
    if w then
        S.wep_cache = w
        S.wep_ts = now
        if not WEP_INFO[w.id] and weapon and weapon.get_info then
            local ok, info = pcall(weapon.get_info, w.id)
            if ok and info then WEP_INFO[w.id] = info end
        end
    end
    return w
end
local wep_info_field = function(wep, k, def)
    if not wep then return def end
    local info = WEP_INFO[wep.id]
    if info and info[k] ~= nil then return info[k] end
    if wep[k] ~= nil then return wep[k] end
    return def
end
local wep_pen_power = function(wep) return wep_info_field(wep, "penetration_power", 1.0) end
local wep_armor_pen = function(wep) return wep_info_field(wep, "armor_penetration", 1.0) end
local wep_range_mod = function(wep) return wep_info_field(wep, "range_modifier", 1.0) end
local wep_base_dmg = function(wep) return wep_info_field(wep, "damage", 30) end
local wep_max_dist = function(wep)
    local pp = wep_pen_power(wep)
    if pp < 0.5 then return 900 end
    if pp < 0.75 then return 1800 end
    if pp < 0.95 then return 2800 end
    return 4000
end
local wep_spread_ctx = function(wep)
    if not wep then return 0, 0, 0 end
    local sp = try(weapon.get_spread) or 0
    local inacc = try(weapon.get_inaccuracy) or 0
    local scope = try(weapon.get_scope_level) or 0
    local duck = try(entity.get_prop, local_player, "duck_amount") or 0
    local total = sp + inacc
    if scope > 0 then
        if duck and duck > 0.5 then total = total * 0.55 else total = total * 0.75 end
    elseif duck and duck > 0.5 then
        total = total * 0.85
    end
    return sp, inacc, total
end
local UR = { seed = 1, state = {}, idx = 0 }
local ur_init = function(seed)
    local s = math.abs(math.floor(seed or 0))
    if s < 1 then s = 1 end
    UR.seed = s UR.idx = 0 UR.state = {}
    for i = 39, 0, -1 do
        local q = math.floor(s / 127773)
        s = 16807 * (s - q * 127773) - 2836 * q
        if s < 0 then s = s + 2147483647 end
        if i < 32 then UR.state[i + 1] = s end
    end
    UR.idx = UR.state[1] or 1
end
local ur_next = function(lo, hi)
    local s = UR.seed
    local q = math.floor(s / 127773)
    s = 16807 * (s - q * 127773) - 2836 * q
    if s < 0 then s = s + 2147483647 end
    UR.seed = s
    local j = math.floor(UR.idx / 67108864)
    local r = UR.state[j + 1]
    if not r then r = s end
    UR.state[j + 1] = s
    UR.idx = r
    local f = r * 4.656612875245797e-10
    if f > 0.99999988 then f = 0.99999988 end
    return f * (hi - lo) + lo
end
local spread_seed = function(cmd, seed)
    local a = bit32.bxor(bit32.bxor(math.floor(cmd or 0) % 65536, math.floor(seed or 0)), 2654435769)
    local b = (bit32.bxor(a, bit32.rshift(a, 16)) * 34283) % 4294967296
    local c = (bit32.bxor(b, bit32.rshift(b, 13)) * 49843) % 4294967296
    local d = bit32.bxor(c, bit32.rshift(c, 16))
    return bit32.band(d, 255) + 1
end
local calc_spread_offset = function(sseed, sp, inacc)
    ur_init(sseed)
    local m1 = ur_next(0, 1) * sp
    local a1 = ur_next(0, 6.283185307179586)
    local m2 = ur_next(0, 1) * inacc
    local a2 = ur_next(0, 6.283185307179586)
    return m1 * math.cos(a1) + m2 * math.cos(a2), m1 * math.sin(a1) + m2 * math.sin(a2)
end
local RC = { wep = nil, tbl = nil, idx = 0, smx = 0, smy = 0, pp = 0, py = 0 }
local recoil_table_build = function(wep)
    local wid = wep and wep.id or nil
    if RC.wep == wid and RC.tbl then return RC.tbl end
    RC.wep = wid RC.tbl = nil RC.idx = 0 RC.smx = 0 RC.smy = 0 RC.pp = 0 RC.py = 0
    local r = try(weapon.get_recoil) or {}
    local ang = r.angle or 0
    local mag = r.magnitude or 0
    if ang == 0 and mag == 0 then return nil end
    local av = r.angle_variance or 0
    local mv = r.magnitude_variance or 0
    local auto = wep_info_field(wep, "automatic", true)
    ur_init(r.seed or math.floor((mag + ang) * 1000) + 7)
    local t = {}
    for i = 1, 64 do
        local a = ang + ur_next(-av, av)
        local m = mag + ur_next(-mv, mv)
        if auto and i > 1 then
            RC.smx = RC.smx + 0.55 * (a - RC.smx)
            RC.smy = RC.smy + 0.55 * (m - RC.smy)
            t[i] = { RC.smx, RC.smy }
        else
            RC.smx = a RC.smy = m
            t[i] = { a, m }
        end
    end
    RC.tbl = t
    return t
end
local recoil_advance = function(wep)
    local t = recoil_table_build(wep)
    if not t then return 0, 0 end
    RC.idx = RC.idx + 1
    local e = t[((RC.idx - 1) % 64) + 1]
    local a, m = e[1], e[2]
    local rad = math.rad(a)
    RC.pp = RC.pp + math.cos(rad) * m
    RC.py = RC.py - math.sin(rad) * m
    S.comp_recoil_pp = RC.pp
    S.comp_recoil_py = RC.py
    return RC.pp, RC.py
end
local recoil_reset = function()
    RC.idx = 0 RC.smx = 0 RC.smy = 0 RC.pp = 0 RC.py = 0
    S.comp_recoil_pp = 0 S.comp_recoil_py = 0
end
local is_touch_input = function() return input.is_touch and input.is_touch() or false end
local is_jump_pressed = function()
    if S.exploit_bhop_touch and is_touch_input() then
        local p = input.is_pointer_down and input.is_pointer_down(1)
        if p then return true end
        local x, y = input.get_pointer_position and input.get_pointer_position()
        if x and y then
            local sw, sh = render.screen_size and render.screen_size() or 1280, 720
            if (y or 0) > sh * 0.6 then return true end
        end
    end
    if input.is_key_down then
        local k = S.exploit_bhop_key or "Space"
        if input.is_key_down(k) then return true end
        if input.is_key_down("Jump") then return true end
        if input.is_key_down("space") then return true end
    end
    return false
end
local MAT_PEN = {
    Plastic = 0.7, SmoothPlastic = 0.7, Neon = 0.9, Wood = 0.75, WoodPlanks = 0.75,
    Marble = 0.5, Basalt = 0.5, Slate = 0.5, CrackedLava = 0.5, Concrete = 0.5,
    Limestone = 0.5, Granite = 0.5, Pavement = 0.55, Brick = 0.47, Pebble = 0.4,
    Cobblestone = 0.5, Rock = 0.5, Sandstone = 0.5, CorrodedMetal = 0.45,
    DiamondPlate = 0.38, Foil = 0.9, Metal = 0.35, Grass = 0.6, LeafyGrass = 0.6,
    Sand = 0.3, Fabric = 0.75, Snow = 0.85, Mud = 0.6, Ground = 0.6, Asphalt = 0.55,
    Salt = 0.7, Ice = 0.75, Glacier = 0.75, Glass = 0.95, ForceField = 0.01,
    Air = 1, Water = 0.3, Cardboard = 0.9, Carpet = 0.75, CeramicTiles = 0.7,
    ClayRoofTiles = 0.95, RoofShingles = 0.6, Leather = 0.75, Plaster = 0.7,
    Rubber = 0.85, CharacterBody = 0.8,
}
local MAT_MAXT = {
    CharacterBody = 3, Wood = 2.5, WoodPlanks = 2.5, Plastic = 2, SmoothPlastic = 2,
    Cardboard = 4, Metal = 0.8, CorrodedMetal = 0.9, DiamondPlate = 0.9,
    Glass = 5, Air = 32, Water = 6,
}
local SAMEMAT = { Wood = 3, WoodPlanks = 3, Cardboard = 3, Plastic = 2, SmoothPlastic = 2 }
local gmat = function(i) return i.Material end
local gmatn = function(m) return m.Name end
local ginstn = function(i) return i.Name end
local gattrA = function(i) return i:GetAttribute("NoWallbang") end
local gattrB = function(i) return i:GetAttribute("nowallbang") end
local material_of = function(inst)
    if not inst then return "Default" end
    local m = try(gmat, inst)
    if m then
        local n = try(gmatn, m) or tostring(m)
        return n
    end
    return "Default"
end
local is_no_wallbang = function(inst)
    if not inst then return false end
    local nm = try(ginstn, inst) or ""
    local nl = string.lower(nm)
    if string.find(nl, "nowallbang", 1, true) or string.find(nl, "no_wallbang", 1, true) or string.find(nl, "no-wallbang", 1, true) then return true end
    local attr = try(gattrA, inst)
    if attr == true then return true end
    attr = try(gattrB, inst)
    if attr == true then return true end
    return false
end
local pen_loss = function(dmg, pen_power, mat_in, mat_out, thick)
    local m_in = MAT_PEN[mat_in] or 0.5
    local maxt = MAT_MAXT[mat_in] or 1.5
    if thick > maxt then return -1 end
    local m_out = MAT_PEN[mat_out] or 0.5
    local isglass = mat_in == "Glass"
    local m = (isglass and 3) or (m_in + m_out) * 0.5
    if mat_in == mat_out and SAMEMAT[mat_in] then m = SAMEMAT[mat_in] end
    local inv = 1 / m
    local base = dmg * (isglass and 0.05 or 0.16)
    local speed = math.max(0, 3 / pen_power * 1.25) * (inv * 3)
    local thickloss = inv * thick * thick * 8.650519031141869
    return dmg - math.max(0, base + speed + thickloss)
end
local dist_falloff = function(dmg, range_mod, dist)
    return dmg * (range_mod or 1) ^ (dist / 34.7)
end
local find_exit = function(hp, dir, maxt)
    local far = hp + dir * (maxt + 0.3)
    local f2, ent2, hp2 = trace.line(far, hp)
    if f2 and f2 < 0.999 and hp2 then
        local thick = (hp2 - hp).Magnitude
        if thick <= maxt then
            local cf = trace.line(hp2 + dir * 0.05, hp2 + dir * 0.3)
            if not cf or cf >= 0.999 then return hp2, ent2, thick end
        end
    end
    return nil
end
local exit_march = function(hp, dir, maxt)
    local pos = hp + dir * 0.03
    local thick = 0
    for _ = 1, 24 do
        local f2, ent2, hp2 = trace.line(pos, pos + dir * 0.26)
        if not f2 or f2 >= 0.999 then
            if thick + 0.26 > maxt then return nil end
            pos = pos + dir * 0.26
            thick = thick + 0.26
        else
            thick = thick + (hp2 - pos).Magnitude
            return hp2, ent2, thick
        end
    end
    return nil
end
local trace_wallbang = function(eye, aim_pos, wep)
    local dx, dy, dz = aim_pos.X - eye.X, aim_pos.Y - eye.Y, aim_pos.Z - eye.Z
    local total = math.sqrt(dx * dx + dy * dy + dz * dz)
    if total < 1 then return { valid = true, dmg = wep_base_dmg(wep), walls = 0, thickness = 0, materials = {}, clear = true } end
    local dir = Vector3.new(dx / total, dy / total, dz / total)
    local pen_power = wep_pen_power(wep)
    local range_mod = wep_range_mod(wep)
    if pen_power <= 0 then return { valid = false, dmg = 0, walls = 0, thickness = 0, materials = {}, clear = false } end
    local dmg = wep_base_dmg(wep)
    local pos, traveled, walls, total_thick = eye, 0, 0, 0
    local materials = {}
    local max_walls = math.min(S.wallbang_max_walls, 4)
    for _ = 1, max_walls + 1 do
        local f, ent, hp = trace.line(pos, aim_pos)
        if not f or f >= 0.999 then
            local seg = total - traveled
            local fin = math.floor(dist_falloff(dmg, range_mod, math.max(seg, 0)))
            return { valid = fin >= 1, dmg = math.max(0, fin), walls = walls, thickness = total_thick, materials = materials, clear = walls == 0 }
        end
        local seg = (hp - pos).Magnitude
        dmg = dist_falloff(dmg, range_mod, seg)
        traveled = traveled + seg
        if traveled > S.wallbang_max_entry_dist then
            return { valid = false, dmg = 0, walls = walls, thickness = total_thick, materials = materials, clear = false }
        end
        if is_no_wallbang(ent) then
            return { valid = false, dmg = 0, walls = walls, thickness = total_thick, materials = materials, clear = false }
        end
        local mat_in = material_of(ent)
        local maxt_m = math.min(S.wallbang_max_pen_dist, (MAT_MAXT[mat_in] or 1.5) + 0.26)
        local exit_pos, exit_ent, thick = find_exit(hp, dir, maxt_m)
        if not exit_pos then exit_pos, exit_ent, thick = exit_march(hp, dir, maxt_m) end
        if not exit_pos then
            return { valid = false, dmg = 0, walls = walls + 1, thickness = total_thick + (thick or 0), materials = materials, clear = false }
        end
        local exit_mat = material_of(exit_ent)
        local m_in_pen = MAT_PEN[mat_in] or 0.5
        if m_in_pen < 0.1 then
            return { valid = false, dmg = 0, walls = walls + 1, thickness = total_thick + thick, materials = materials, clear = false }
        end
        dmg = pen_loss(dmg, pen_power, mat_in, exit_mat, thick)
        walls = walls + 1
        total_thick = total_thick + thick
        materials[walls] = mat_in
        if dmg < 1 then
            return { valid = false, dmg = 0, walls = walls, thickness = total_thick, materials = materials, clear = false }
        end
        pos = exit_pos + dir * 0.02
        if (aim_pos - pos).Magnitude < 0.5 then
            local fin = math.floor(dmg)
            return { valid = fin >= 1, dmg = math.max(0, fin), walls = walls, thickness = total_thick, materials = materials, clear = false }
        end
    end
    return { valid = false, dmg = 0, walls = walls, thickness = total_thick, materials = materials, clear = false }
end
local trace_wallbang_c = function(eye, aim_pos, wep)
    local now = globals.curtime()
    local k1 = pk(eye, 1.5)
    local m = WB_C[k1]
    if not m then m = {} WB_C[k1] = m end
    local k2 = pk(aim_pos, 1.5)
    local e0 = m[k2]
    if e0 and now - e0.ts < 0.1 then return e0.r end
    local r = trace_wallbang(eye, aim_pos, wep)
    m[k2] = { r = r, ts = now }
    return r
end
local compute_exact_spread = function(local_ctx, wep, dist)
    local seed0 = try(weapon.get_seed) or 0
    local tick0 = try(mod(globals, "tickcount")) or 0
    local dk = math.floor((dist or 0) / 25)
    if SP_C.tick ~= tick0 then SP_C.tick = tick0 SP_C.map = {} end
    local wk = wep or 0
    local m1 = SP_C.map[wk]
    if not m1 then m1 = {} SP_C.map[wk] = m1 end
    local m2 = m1[seed0]
    if not m2 then m2 = {} m1[seed0] = m2 end
    local c0 = m2[dk]
    if c0 then return c0 end
    local sp, inacc, total = wep_spread_ctx(wep)
    local d = math.max(dist or 0, 1)
    local strength = clamp(S.comp_strength, 10, 200) / 100
    local k = S.comp_k or 1
    local mv_spd = local_ctx and local_ctx.spd or 0
    local move_k = 1 + clamp(mv_spd / 600, 0, 1) * 0.35
    local sigma = (total / 2) * k / strength * move_k
    if S.exploit_no_spread then sigma = sigma / S.exploit_no_spread_k end
    if S.nospread_srv then sigma = sigma * 0.25 end
    local dx, dy = 0, 0
    if S.spread_comp then
        local sseed = spread_seed(tick0, seed0)
        dx, dy = calc_spread_offset(sseed, sp, inacc)
    end
    local rp, ry = RC.pp, RC.py
    if S.exploit_no_recoil then
        rp = rp / S.exploit_no_recoil_k
        ry = ry / S.exploit_no_recoil_k
    end
    local cdx = dx + ry
    local cdy = dy + rp
    S.comp_dx = cdx S.comp_dy = cdy
    S.comp_last_spread = total
    S.comp_last_sigma = sigma
    local sig_rad = math.rad(sigma)
    local ed_full = math.rad(math.sqrt(cdx * cdx + cdy * cdy))
    local comp_eff = S.spread_comp and clamp(S.comp_strength / 100 * 0.8, 0, 0.8) or 0
    if S.fastrun and mv_spd > 16 then comp_eff = math.min(comp_eff * (1 + clamp(mv_spd / 400, 0, 1) * 0.12), 0.9) end
    local ed = ed_full * (1 - comp_eff)
    local p = {}
    for hb, r in pairs(HB_RADIUS) do
        local R_ang = math.atan(r / d)
        local prob
        if sig_rad <= 0.000001 then
            prob = (ed < R_ang) and 1 or 0
        else
            local eff = math.max(R_ang - ed, 0)
            if eff <= 0 then
                prob = 0
            else
                prob = 1 - math.exp(-(eff * eff) / (2 * sig_rad * sig_rad))
            end
            if ed <= sig_rad * 0.05 then
                prob = 1 - math.exp(-(R_ang * R_ang) / (2 * sig_rad * sig_rad))
            end
        end
        p[hb] = prob
    end
    S.comp_last_p_head = p.head
    S.comp_last_p_body = math.max(p.chest, p.pelvis)
    S.comp_last_cone_ratio = (sig_rad > 0.000001) and (math.atan(HB_RADIUS.head / d) / sig_rad) or 99
    local r = { sigma = sigma, p = p, total = total, dx = cdx, dy = cdy, ed = ed }
    m2[dk] = r
    return r
end
local exact_hc_requirement = function(hb, base_hc, comp)
    local ceiling = math.floor(((comp and comp.p[hb]) or 1) * 100)
    return math.min(base_hc, ceiling)
end
local calc_multipoint_scale = function(hb, local_ctx, wep, dist, comp)
    if not S.auto_multipoint then return nil end
    local hc_avail = comp and comp.p[hb] or 1
    local hc_eff = clamp(hc_avail * 0.75, 0.15, 1.0)
    local dist_factor = clamp(1 - ((dist - 400) / 1800), 0, 1)
    local spd_factor = clamp(1 - (local_ctx.spd or 0) / 450, 0.35, 1)
    local wb_factor = S.cur_wb and 0.85 or 1.0
    return clamp(hc_eff * dist_factor * spd_factor * wb_factor, 0.15, 1.0)
end
local plist_recompensate = function(enemy, eval, comp)
    if not eval or not comp then return nil end
    local p = comp.p
    if not p then return nil end
    local hb = eval.hitbox
    local base_p = p[hb] or 1
    local forced_baim = plist.get(enemy, "Override prefer body aim") == "Force"
    local forced_safe = plist.get(enemy, "Override safe point") == "Force"
    if forced_baim then
        base_p = math.max(base_p, p.chest or 1, p.pelvis or 1)
        if hb == "head" then hb = "chest" end
    end
    if forced_safe then base_p = base_p * 0.85 end
    if (comp.ed or 0) > 0 then
        local r_ang = math.atan((HB_RADIUS[hb] or 1) / math.max(eval.dist or 1, 1))
        if comp.ed >= r_ang then base_p = base_p * 0.5 end
    end
    local hc_ceiling = math.floor(base_p * 100)
    local hc_final = clamp(math.min(S.cur_hc or S.base_hc, hc_ceiling), 5, 99)
    rage_hc(hb, hc_final)
    local md = plist.get(enemy, "Override min damage")
    if type(md) == "number" then
        if base_p > 0.85 and eval.dmg and eval.dmg >= (eval.enemy_hp or 999) then
            plist_set(enemy, "Override min damage", math.max(1, math.floor(md * 0.9)))
        elseif base_p < 0.4 then
            plist_set(enemy, "Override min damage", math.max(1, math.floor(md * 1.15 + 1)))
        end
    end
    S.comp_plist_p = base_p
    S.comp_plist_hb = hb
    return base_p
end
local instant_fire_apply = function(enemy, eval, comp, tdb)
    if not S.instant_fire or not eval or not comp or not comp.p then return false end
    if not tdb or tdb.misses >= S.baim_after then return false end
    local hb = eval.hitbox
    local bt_p = S.bt_auto and (tdb.bt_p or 0) or 0
    local p = comp.p[hb] or 0
    if p <= 0 and bt_p <= 0 then return false end
    local hp = eval.enemy_hp or 999
    local lethal = eval.dmg and eval.dmg >= hp
    local wall_ready = S.wallbang_instant and eval.wb and eval.valid_wb and eval.dmg and eval.dmg >= (eval.min_dmg or 1)
    local body_p = math.max(comp.p.chest or 0, comp.p.pelvis or 0)
    local best_p = math.max(p, body_p, bt_p)
    local ready = best_p >= S.instant_min_p or wall_ready or (lethal and best_p >= S.wallbang_lethal_p)
    if not ready then return false end
    local hc_floor = (wall_ready or lethal) and 40 or 5
    local hc_exact = clamp(math.floor(best_p * 100), hc_floor, 99)
    local md_exact = math.max(1, math.min(eval.min_dmg or 1, eval.dmg or 1))
    for _, h in ipairs({ "head", "chest", "pelvis" }) do
        rage_hc(h, hc_exact)
    end
    plist_set(enemy, "Override min damage", md_exact)
    if lethal then
        plist_set(enemy, "Override hitboxes", { hb })
        plist_set(enemy, "High priority", true)
        rage_safe(false)
    end
    if wall_ready then
        plist_set(enemy, "Override safe point", eval.dmg >= hp and "-" or plist.get(enemy, "Override safe point"))
    end
    S.cur_hc = hc_exact
    S.cur_dmg = md_exact
    S.instant_ts = globals.curtime()
    S.instant_count = S.instant_count + 1
    S.exploit_force_fire = true
    return true
end
local get_info_cached = function(slot, enemy)
    local now = globals.curtime()
    local c = DB[slot]
    if c and c.cache and now - c.ts < 0.1 then return c.cache end
    local info = try(entity.get_info, enemy) or {}
    local anim = try(entity.get_anim_state, enemy) or {}
    local pos = try(entity.get_player_position, enemy) or Vector3.new()
    local vel = try(entity.get_player_velocity, enemy) or Vector3.new()
    local hp = try(entity.get_player_health, enemy) or 100
    local armor = try(entity.get_player_armor, enemy) or 0
    local spd = try(entity.get_player_speed, enemy) or 0
    local lby = try(entity.get_player_lby_deg, enemy) or 0
    local twist = try(entity.get_player_twist_deg, enemy) or 0
    local eye_y = anim.eye_angles_y or 0
    local eye_x = anim.eye_angles_x or 0
    local goal = anim.goal_feet_yaw or 0
    local torso = anim.torso_yaw or 0
    local duck = anim.duck_amount or 0
    local desync = anim.desync or 0
    local cache = { ts = now, info = info, anim = anim, pos = pos, vel = vel,
        hp = hp, armor = armor, spd = spd, lby = lby, twist = twist,
        eye_y = eye_y, eye_x = eye_x, goal = goal, torso = torso,
        duck = duck, desync = desync }
    if not DB[slot] then
        DB[slot] = { tdb = {
            misses = 0, hits = 0, last_yaw = 0, last_stage = 1, last_mode = "Auto",
            miss_by_angle = {}, hit_by_angle = {},
            last_shot_ts = 0, last_hit_ts = 0, last_dist = 0,
            last_reason = "default", last_hc = 0, last_dmg = 0, last_hb = "head",
            last_cover = 0, last_enemy_sees = false, last_side = 0, last_score = 0,
            last_wb = false, last_wb_walls = 0, last_block = false, last_block_reason = "",
            last_mp_scale = 0.5, last_hc_boost = 0, last_revert_ts = 0,
            last_peek_state = "idle", last_peek_score = 0,
            bt_p = 0, bt_age = 0, bt_active = false,
        } }
    end
    DB[slot].cache = cache
    DB[slot].ts = now
    return cache
end
local is_enemy_dangerous = function(enemy, local_ctx)
    if not try(entity.is_alive, enemy) then return false, 0 end
    local dg = DB[get_slot(enemy)]
    if dg and dg.danger_ts and globals.curtime() - dg.danger_ts < 0.06 then
        if dg.danger then return true, dg.danger end
        return false, 99999
    end
    local enemy_pos = try(entity.get_player_position, enemy) or Vector3.new()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local head = hitbox_pos(enemy, "head") or (enemy_pos + Vector3.new(0, 1.5, 0))
    local f = line_c(eye, head)
    if f and f >= 0.999 then return true, dist3(eye, head) end
    return false, 99999
end
local danger_tick = function(local_ctx)
    local now = globals.curtime()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    for _, enemy in ipairs(get_enemies_c()) do
        local slot = get_slot(enemy)
        if try(entity.is_alive, enemy) then
            local dg = DB[slot]
            if not dg then get_info_cached(slot, enemy) dg = DB[slot] end
            if dg then
                local enemy_pos = try(entity.get_player_position, enemy) or Vector3.new()
                local head = hitbox_pos(enemy, "head") or (enemy_pos + Vector3.new(0, 1.5, 0))
                local f = line_c(eye, head)
                dg.danger = (f and f >= 0.999) and dist3(eye, head) or nil
                dg.danger_ts = now
            end
        else
            local dg = DB[slot]
            if dg then dg.danger = nil dg.danger_ts = now end
        end
    end
end
local peek_track_update = function(slot, enemy, local_ctx)
    local now = globals.curtime()
    local tr = PEEK_TRACK[slot]
    if not tr then
        tr = {
            pos_history = {}, last_pos = nil, last_ts = now,
            los_history = {}, visible_frames = 0, invisible_frames = 0,
            exposed_score = 0, peeking = false, peeking_dir = nil,
            predicted_peek = false, last_exposure = 0, last_update = now,
            state = "idle", state_timer = 0, peak_reason = nil,
        }
        PEEK_TRACK[slot] = tr
    end
    local enemy_pos = try(entity.get_player_position, enemy) or Vector3.new()
    local enemy_vel = try(entity.get_player_velocity, enemy) or Vector3.new()
    local enemy_spd = try(entity.get_player_speed, enemy) or 0
    tr.last_pos = enemy_pos
    tr.last_ts = now
    table.insert(tr.pos_history, { pos = enemy_pos, ts = now, vel = enemy_vel })
    while #tr.pos_history > 8 do table.remove(tr.pos_history, 1) end
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local head = hitbox_pos(enemy, "head") or (enemy_pos + Vector3.new(0, 1.5, 0))
    local chest = hitbox_pos(enemy, "chest") or (enemy_pos + Vector3.new(0, 0.6, 0))
    local f_head = line_c(eye, head) or 1.0
    local f_chest = line_c(eye, chest) or 1.0
    local los_visible = (f_head >= 0.999) or (f_chest >= 0.999)
    table.insert(tr.los_history, { visible = los_visible, ts = now })
    while #tr.los_history > 6 do table.remove(tr.los_history, 1) end
    if los_visible then
        tr.visible_frames = tr.visible_frames + 1
        tr.invisible_frames = 0
        tr.last_exposure = now
    else
        tr.invisible_frames = tr.invisible_frames + 1
        tr.visible_frames = math.max(0, tr.visible_frames - 1)
    end
    local peeking, peeking_dir, peak_reason = false, nil, nil
    if tr.invisible_frames >= 2 and tr.visible_frames >= 1 then
        peeking = true
        peak_reason = "emerged"
        if enemy_spd > 30 then peeking_dir = math.deg(atan2(enemy_vel.X, enemy_vel.Z)) end
    end
    if los_visible and enemy_spd > 80 and tr.visible_frames >= 2 then
        peeking = true
        if not peak_reason then peak_reason = "moving_visible" end
        if enemy_spd > 30 then peeking_dir = math.deg(atan2(enemy_vel.X, enemy_vel.Z)) end
    end
    local predict_peek = false
    if not los_visible and enemy_spd > 100 then
        local time_since_invis = now - (tr.last_exposure or now)
        if time_since_invis < 0.6 and time_since_invis > 0.05 then
            local predict_pos = enemy_pos + enemy_vel * 0.4
            local f_pred_head = line_c(eye, predict_pos + Vector3.new(0, 1.5, 0))
            local f_pred_chest = line_c(eye, predict_pos + Vector3.new(0, 0.6, 0))
            if (f_pred_head and f_pred_head >= 0.999) or (f_pred_chest and f_pred_chest >= 0.999) then
                predict_peek = true
                peeking = true
                if not peak_reason then peak_reason = "predicted" end
                if enemy_spd > 30 then peeking_dir = math.deg(atan2(enemy_vel.X, enemy_vel.Z)) end
            end
        end
    end
    tr.peeking = peeking
    tr.peeking_dir = peeking_dir
    tr.predicted_peek = predict_peek
    tr.peak_reason = peak_reason
    if peeking then
        tr.exposed_score = math.min(tr.exposed_score + 1, 10)
        if tr.exposed_score >= S.anti_peek_detect_frames then
            tr.state = "detected"
            tr.state_timer = now
        end
    else
        tr.exposed_score = math.max(tr.exposed_score - 0.5, 0)
        if tr.state == "detected" and now - tr.state_timer > 0.8 then tr.state = "idle" end
    end
    tr.last_update = now
    return tr
end
local check_any_enemy_peeking = function(local_ctx)
    local enemies = get_enemies_c()
    local best, best_score = nil, 0
    local any_detected, detected_slot = false, nil
    for _, enemy in ipairs(enemies) do
        if try(entity.is_alive, enemy) then
            local slot = get_slot(enemy)
            local tr = peek_track_update(slot, enemy, local_ctx)
            local c_tdb = DB[slot] and DB[slot].tdb
            if c_tdb then
                c_tdb.last_peek_state = tr.state
                c_tdb.last_peek_score = tr.exposed_score
            end
            if tr.peeking then
                local d = dist3(local_ctx.pos, tr.last_pos or Vector3.new())
                local score = tr.exposed_score
                if tr.predicted_peek then score = score * 1.5 end
                if score > best_score then
                    best_score = score
                    best = { enemy = enemy, slot = slot, track = tr, dist = d, predicted = tr.predicted_peek }
                end
            end
            if tr.state == "detected" then
                any_detected = true
                if not detected_slot then detected_slot = slot end
            end
        end
    end
    if any_detected then
        S.anti_peek_state = "detected"
        S.anti_peek_detect_score = best_score
        if detected_slot then S.anti_peek_enemy_slot = detected_slot end
        S.anti_peek_state_timer = globals.curtime()
        if best then S.anti_peek_peeker_info = best end
        return best
    end
    local now = globals.curtime()
    if S.anti_peek_state == "detected" then
        if now - (S.anti_peek_state_timer or 0) < 0.8 then
            if best then
                S.anti_peek_detect_score = best_score
                S.anti_peek_enemy_slot = best.slot
                S.anti_peek_peeker_info = best
                return best
            else
                S.anti_peek_state = "idle"
                S.anti_peek_detect_score = 0
                S.anti_peek_enemy_slot = nil
                S.anti_peek_peeker_info = nil
            end
        else
            S.anti_peek_state = "idle"
            S.anti_peek_detect_score = 0
            S.anti_peek_enemy_slot = nil
            S.anti_peek_peeker_info = nil
        end
    end
    return best
end
local compute_anti_aimbot_score = function(local_ctx)
    if not S.anti_aimbot then return 0 end
    local score = 0
    local enemies = get_enemies_c()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    for _, enemy in ipairs(enemies) do
        if try(entity.is_alive, enemy) then
            local enemy_eye = hitbox_pos(enemy, "head")
            if enemy_eye then
                local enemy_eye_angles_y = try(entity.get_prop, enemy, "eye_angles_y") or 0
                local to_local = local_ctx.pos - enemy_eye
                local local_yaw = math.deg(atan2(to_local.X, to_local.Z))
                local aim_diff = math.abs(angle_diff(enemy_eye_angles_y, local_yaw))
                local dist = dist3(local_ctx.pos, enemy_eye)
                local weight = 1.0
                if dist < 600 then weight = 1.8
                elseif dist < 1200 then weight = 1.3 end
                if aim_diff < 10 then score = score + 2.0 * weight
                elseif aim_diff < 25 then score = score + 1.0 * weight
                elseif aim_diff < 45 then score = score + 0.5 * weight end
                local f = line_c(enemy_eye, eye)
                if f and f >= 0.999 then score = score + 1.5 * weight
                else score = score + 0.3 * weight end
            end
        end
    end
    return score
end
local compute_freestanding_angle = function(enemy_pos, local_ctx, c)
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local to_e = enemy_pos - local_ctx.pos
    local yaw_to = math.deg(atan2(to_e.X, to_e.Z))
    local best_side, best_score, best_cover, best_sees = 0, 0, 0, false
    local f_direct = line_c(eye, enemy_pos + Vector3.new(0, 1.2, 0))
    local sees = f_direct and f_direct >= 0.999
    for _, side in ipairs({ -1, 1 }) do
        local rad = math.rad(yaw_to + side * 90)
        local probe = enemy_pos + Vector3.new(math.sin(rad) * 1.6, 1.2, math.cos(rad) * 1.6)
        local f = line_c(eye, probe)
        local cover = (f and f < 0.999) and 1 or 0
        local score = cover * 2 + (sees and 0 or 1)
        if score > best_score then
            best_score = score
            best_side = side
            best_cover = cover
            best_sees = sees
        end
    end
    local yaw = norm_angle(yaw_to + best_side * 58)
    return yaw, best_score, best_cover, best_sees, best_side
end
local compute_desync_target_yaw = function(enemy, enemy_pos, local_ctx, c)
    local slot = get_slot(enemy)
    local tdb = DB[slot] and DB[slot].tdb
    local reason = "twist"
    local yaw = 0
    local tw = c.twist or 0
    if tw > 15 then
        yaw = norm_angle(c.goal + 58)
        reason = "twist_pos"
    elseif tw < -15 then
        yaw = norm_angle(c.goal - 58)
        reason = "twist_neg"
    else
        local ds = c.desync or 0
        yaw = norm_angle(c.goal + (ds >= 0 and 58 or -58))
        reason = "desync"
    end
    if tdb then
        local h = H[slot]
        if h then
            local best_k, best_v = 0, -1
            for k, v in pairs(h) do
                if v > best_v then best_v = v best_k = k end
            end
            if best_v >= 2 then
                yaw = norm_angle(-best_k)
                reason = "hist_counter"
            end
        end
    end
    local score = 1 + math.min(math.abs(tw) / 40, 1)
    return yaw, score, reason
end
local measure_wall_thickness = function(eye, target_pos)
    local dx, dy, dz = target_pos.X - eye.X, target_pos.Y - eye.Y, target_pos.Z - eye.Z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dist < 1 then return 1, 1 end
    local dir = Vector3.new(dx / dist, dy / dist, dz / dist)
    local origin, remaining = eye, dist
    local walls, total_thickness = 0, 0
    for _ = 1, S.wallbang_max_walls + 2 do
        local step = math.min(remaining, 5)
        local probe = origin + dir * step
        local f, _, hit_pos = trace.line(origin, probe)
        if f and f < 0.999 and hit_pos then
            walls = walls + 1
            local ex, _, thick = find_exit(hit_pos, dir, 14)
            if not ex then ex, _, thick = exit_march(hit_pos, dir, 14) end
            total_thickness = total_thickness + (thick or 0)
            origin = (ex or probe) + dir * 0.02
            remaining = dist - (origin - eye).Magnitude
            if remaining <= 0 then break end
        else
            origin = probe
            remaining = remaining - step
        end
    end
    local avg_thickness = walls > 0 and (total_thickness / walls) or 0
    return walls, avg_thickness
end
local measure_wall_thickness_c = function(eye, target_pos)
    local now = globals.curtime()
    local k1 = pk(eye, 1.5)
    local m = MWT_C[k1]
    if not m then m = {} MWT_C[k1] = m end
    local k2 = pk(target_pos, 1.5)
    local e0 = m[k2]
    if e0 and now - e0.ts < 0.1 then return e0.w, e0.t end
    local w, t = measure_wall_thickness(eye, target_pos)
    m[k2] = { w = w, t = t, ts = now }
    return w, t
end
local material_score_mult = function(materials)
    if not S.wallbang_mat_bonus then return 1.0 end
    local mult = 1.0
    for _, m in ipairs(materials) do
        if m == "Glass" or m == "Cardboard" or m == "Foil" then mult = mult * 1.6
        elseif m == "Wood" or m == "WoodPlanks" or m == "Plastic" or m == "SmoothPlastic" then mult = mult * 1.3
        elseif m == "Metal" or m == "DiamondPlate" or m == "CorrodedMetal" then mult = mult * 0.55
        elseif m == "Sand" or m == "Water" or m == "ForceField" then mult = mult * 0.3 end
    end
    return mult
end
local calc_dynamic_min_dmg = function(hb, base_ratio, enemy_hp, enemy_armor, dist, wep, wb, valid_wb, wall_thickness)
    if not enemy_hp then return 20 end
    local needed = enemy_hp
    if enemy_armor and enemy_armor > 0 then
        local armor_pen = wep_armor_pen(wep)
        needed = math.ceil(enemy_hp + enemy_armor * (1 - armor_pen) * 0.5)
    end
    if wb and valid_wb then
        local thick_factor = 1.0
        if wall_thickness and S.wallbang_thickness_penalty > 0 then
            thick_factor = clamp(1 - (wall_thickness / 100) * S.wallbang_thickness_penalty, 0.4, 1.0)
        end
        return math.max(1, math.floor(needed * S.wallbang_min_dmg_ratio * thick_factor))
    end
    if hb == "head" then
        return math.max(1, math.floor(needed * 0.5))
    end
    local d = dist or 0
    local max_d = wep_max_dist(wep)
    local dist_ratio = clamp(d / max_d, 0, 1)
    local dmg_req = needed * base_ratio * (1 - dist_ratio * 0.4)
    if dist > max_d * 0.85 then dmg_req = needed * 0.4 end
    return math.max(1, math.floor(dmg_req))
end
local calc_dynamic_hc = function(hb, base_hc, comp, enemy_hp, dist, wep, lag_comp_boost)
    local p = comp and comp.p[hb] or 1
    local ceiling = math.floor(p * 100)
    local hc = math.min(base_hc, ceiling)
    if enemy_hp and enemy_hp < 40 then hc = hc - 5 end
    if enemy_hp and enemy_hp < 20 then hc = hc - 10 end
    if dist and dist > wep_max_dist(wep) * 0.8 then hc = hc + 5 end
    if lag_comp_boost then hc = hc + S.lag_comp_min_hc_boost end
    return clamp(hc, 5, 99)
end
local is_valid_wallbang = function(dmg, wb, walls, dist, min_dmg, pen_power, engine)
    if not S.wallbang then return false end
    if not wb then return false end
    if walls and walls > math.min(S.wallbang_max_walls, 4) then return false end
    if pen_power < S.wallbang_min_pen then return false end
    if dmg < min_dmg then return false end
    if engine and not engine.valid then return false end
    return true
end
local record_lag_history = function(enemy, c)
    if not S.lag_comp then return end
    local slot = get_slot(enemy)
    local hist = S.lag_comp_history[slot]
    if not hist then
        hist = { samples = {}, last_pos = nil, last_ts = 0 }
        S.lag_comp_history[slot] = hist
    end
    local now = globals.curtime()
    if now - hist.last_ts < 0.05 then return end
    table.insert(hist.samples, { pos = c.pos, ts = now, hp = c.hp })
    while #hist.samples > 20 do table.remove(hist.samples, 1) end
    hist.last_pos = c.pos
    hist.last_ts = now
end
local check_lag_backtrack = function(enemy, c)
    if not S.lag_comp then return false end
    local slot = get_slot(enemy)
    local hist = S.lag_comp_history[slot]
    if not hist then return false end
    local now = globals.curtime()
    local c_tdb = DB[slot] and DB[slot].tdb
    if c_tdb and c_tdb.last_revert_ts and now - c_tdb.last_revert_ts < 0.5 then
        return true
    end
    return false
end
local auto_backtrack = function(enemy, c, local_ctx, comp)
    if not S.bt_auto or not comp or not comp.p then return nil end
    local slot = get_slot(enemy)
    local hist = S.lag_comp_history[slot]
    if not hist or #hist.samples < 2 then return nil end
    local now = globals.curtime()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local sig = comp.sigma or 0
    local ed = comp.ed or 0
    local sig_rad = math.rad(sig)
    local win = clamp(S.bt_window or 8, 1, 16) * (S.tick_interval or 0.015)
    local cur_p = math.max(comp.p.head or 0, comp.p.chest or 0)
    local best_p, best_age = 0, 0
    for i = #hist.samples, 1, -1 do
        local smp = hist.samples[i]
        local age = now - smp.ts
        if age <= win and age > 0.016 then
            local d = math.max(dist3(eye, smp.pos), 1)
            local p_hb = 0
            for hb, r in pairs(HB_RADIUS) do
                if hb == "head" or hb == "chest" then
                    local R_ang = math.atan(r / d)
                    local p
                    if sig_rad <= 0.000001 then
                        p = (ed < R_ang) and 1 or 0
                    else
                        local eff = math.max(R_ang - ed, 0)
                        p = (eff <= 0) and 0 or (1 - math.exp(-(eff * eff) / (2 * sig_rad * sig_rad)))
                        if ed <= sig_rad * 0.05 then p = 1 - math.exp(-(R_ang * R_ang) / (2 * sig_rad * sig_rad)) end
                    end
                    if hb == "head" then p = p * 1.35 end
                    if p > p_hb then p_hb = p end
                end
            end
            if p_hb > best_p then best_p = p_hb best_age = age end
        end
    end
    if best_p > 0.995 then best_p = 0.995 end
    S.bt_best_p = best_p
    S.bt_best_age = best_age
    if best_p <= 0 then return nil end
    local gain = (cur_p > 0.001) and (best_p / cur_p) or 99
    if best_p < (S.instant_min_p or 0.62) and gain < (S.bt_min_gain or 1.15) then return nil end
    return { p = best_p, age = best_age, gain = gain }
end
local handle_revert_guard = function(e)
    if not S.revert_guard then return end
    local now = globals.curtime()
    local slot = e.target or 0
    local c = DB[slot]
    if not c or not c.tdb then return end
    if c.tdb.last_revert_ts and now - c.tdb.last_revert_ts < S.revert_guard_cooldown then return end
    local boost = c.tdb.last_hc_boost or 0
    c.tdb.last_hc_boost = clamp(boost + 8, 0, 30)
    c.tdb.last_revert_ts = now
end
local eval_target_hitboxes = function(enemy, c, local_ctx, wep, lag_boost, primary)
    if primary == nil then primary = true end
    if not c.pos then return nil end
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local d = dist3(eye, c.pos)
    local max_wep = wep_max_dist(wep)
    local pen_power = wep_pen_power(wep)
    if d > max_wep and not S.wallbang then return nil end
    local comp = compute_exact_spread(local_ctx, wep, d)
    local enemy_hp = c.hp or 100
    local enemy_armor = c.armor or 0
    local hb_pool
    if S.force_hs then hb_pool = { "head" }
    elseif S.comp_last_cone_ratio >= 1.5 then hb_pool = { "chest", "pelvis", "head" }
    elseif c.duck > 0.7 then hb_pool = { "head", "chest" }
    elseif enemy_hp < 40 then hb_pool = { "head", "chest", "pelvis" }
    else hb_pool = { "head", "chest", "pelvis" } end
    local best = nil
    for _, hb in ipairs(hb_pool) do
        local dmg, wb, walls = try(rage.get_damage, eye, enemy, hb)
        dmg = dmg or 0 wb = wb or false walls = walls or 0
        if dmg > 0 then
            local hchk = try(rage.get_hitchance, enemy, hb) or 0
            local wall_thickness = 0
            local wall_count = walls
            local engine = nil
            if wb and S.wallbang_smart_score and primary then
                local hb_world = hitbox_pos(enemy, hb) or c.pos
                engine = trace_wallbang_c(eye, hb_world, wep)
                if engine and engine.valid then
                    dmg = math.max(dmg, engine.dmg)
                    wall_count = engine.walls
                    wall_thickness = engine.thickness
                else
                    wall_count, wall_thickness = measure_wall_thickness_c(eye, hb_world)
                end
                local npts = clamp(math.floor((S.wallbang_scan_points or 1) * (S.perf_gov or 1)), 1, S.wallbang_scan_points or 5)
                if npts > 1 and dmg < (c.hp or 100) then
                    local rad = S.wallbang_scan_radius or 0.8
                    local golden = 2.399963229728653
                    for si = 1, npts - 1 do
                        local a = si * golden
                        local rr = rad * math.sqrt(si / npts)
                        local cand = hb_world + Vector3.new(math.cos(a) * rr, math.sin(a * 0.7) * rr * 0.6, math.sin(a) * rr)
                        local e2 = trace_wallbang_c(eye, cand, wep)
                        if e2 and e2.valid and e2.dmg > dmg then
                            engine = e2
                            dmg = e2.dmg
                            wall_count = e2.walls
                            wall_thickness = e2.thickness
                        end
                    end
                end
            end
            local engine_valid_wb = wb and (engine and engine.valid or false)
            local dynamic_min_dmg = calc_dynamic_min_dmg(hb, S.base_min_dmg_ratio, enemy_hp, enemy_armor, d, wep, wb, engine_valid_wb, wall_thickness)
            local valid_wb = is_valid_wallbang(dmg, wb, wall_count, d, dynamic_min_dmg, pen_power, engine)
            local base_hc = S.base_hc
            if S.force_hc then base_hc = math.max(base_hc, 85) end
            if S.auto_hc and base_hc < 70 then base_hc = 70 end
            local hc_needed = calc_dynamic_hc(hb, base_hc, comp, enemy_hp, d, wep, lag_boost)
            local p = comp.p[hb] or 1
            local score = dmg * p * (0.05 + hchk / 100) * (hb == "head" and 1.4 or 1.0)
            if wb then
                if valid_wb then
                    local smart_mult = 1.5
                    if S.wallbang_smart_score then
                        if wall_thickness < 4 then smart_mult = 2.2
                        elseif wall_thickness < 10 then smart_mult = 1.8
                        else smart_mult = 1.2 end
                    end
                    if engine and engine.materials then
                        smart_mult = smart_mult * material_score_mult(engine.materials)
                    end
                    score = score * smart_mult
                else
                    score = score * 0.1
                end
                if S.wallbang_prefer_lethal and dmg >= enemy_hp then score = score * 2.5 end
            end
            if S.peek_pred_fire and S.peek_predicted then score = score * 3 end
            if S.anti_peek and S.anti_peek_state == "detected" and S.anti_peek_enemy_slot == get_slot(enemy) then
                score = score * 2.5
            end
            if lag_boost then score = score * 1.3 end
            if not best or score > best.score then
                best = { hitbox = hb, dmg = dmg, hc = hchk, wb = wb, walls = wall_count,
                    dist = d, score = score, hc_needed = hc_needed,
                    valid_wb = valid_wb, min_dmg = dynamic_min_dmg, p = p,
                    wall_thickness = wall_thickness,
                    engine = engine, enemy_hp = enemy_hp,
                    lag_comp_boosted = lag_boost or false, comp = comp }
            end
        end
    end
    return best
end
local resolve_one_target = function(enemy, slot, local_ctx, wep, priority_boost, primary)
    if primary == nil then primary = true end
    local c = get_info_cached(slot, enemy)
    local tdb = DB[slot].tdb
    record_lag_history(enemy, c)
    local lag_boost = check_lag_backtrack(enemy, c)
    plist_set(enemy, "Force body yaw", true)
    local chosen_yaw, chosen_mode, chosen_score, chosen_reason = 0, S.res_mode, 0, "default"
    if S.res_mode == "Auto" then
        local danger, edist = is_enemy_dangerous(enemy, local_ctx)
        local fs_yaw, fs_score, fs_cover, fs_enemy_sees, fs_side = compute_freestanding_angle(c.pos, local_ctx, c)
        local ds_yaw, ds_score, ds_reason = compute_desync_target_yaw(enemy, c.pos, local_ctx, c)
        if danger or edist < 350 then
            if fs_score > ds_score then
                chosen_yaw = norm_angle(fs_yaw - c.eye_y)
                chosen_mode = "Freestanding"
                chosen_score = fs_score
                chosen_reason = "fs_danger"
                tdb.last_cover = fs_cover
                tdb.last_enemy_sees = fs_enemy_sees
                tdb.last_side = fs_side
            else
                chosen_yaw = norm_angle(ds_yaw - c.eye_y)
                chosen_mode = "Desync"
                chosen_score = ds_score
                chosen_reason = ds_reason
            end
        elseif c.hp < 40 then
            chosen_yaw = norm_angle(ds_yaw - c.eye_y)
            chosen_mode = "LowHP"
            chosen_score = ds_score
            chosen_reason = ds_reason
        elseif c.duck > 0.7 then
            chosen_yaw = norm_angle(fs_yaw - c.eye_y)
            chosen_mode = "Freestanding"
            chosen_score = fs_score
            chosen_reason = "duck_fs"
            tdb.last_cover = fs_cover
        else
            chosen_yaw = norm_angle(lerp(ds_yaw, fs_yaw, 0.65) - c.eye_y)
            chosen_mode = "Blend"
            chosen_score = (ds_score * 0.5 + fs_score * 0.5)
            chosen_reason = ds_reason
        end
        if tdb.misses >= S.baim_after then
            local baim_candidates = { 86, -86, 90, -90, 0 }
            local best_b, best_bs = 86, -99999
            for _, b in ipairs(baim_candidates) do
                local sc = 0
                if tdb.miss_by_angle[b] then sc = sc - tdb.miss_by_angle[b] * 15 end
                if tdb.hit_by_angle[b] then sc = sc + tdb.hit_by_angle[b] * 8 end
                if math.abs(b) > 80 then sc = sc + 15 end
                if b == 86 or b == -86 then sc = sc + 20 end
                if sc > best_bs then best_bs = sc best_b = b end
            end
            chosen_yaw = best_b
            chosen_reason = "baim_rotation"
            chosen_mode = "BAim"
        end
        if tdb.misses >= 3 then
            local avg_miss_angle, total_miss = 0, 0
            for ang, cnt in pairs(tdb.miss_by_angle) do
                avg_miss_angle = avg_miss_angle + ang * cnt
                total_miss = total_miss + cnt
            end
            if total_miss > 0 then
                avg_miss_angle = avg_miss_angle / total_miss
                chosen_yaw = norm_angle(-avg_miss_angle + math.random(-15, 15))
                chosen_reason = "miss_avg_counter"
            end
        end
    elseif S.res_mode == "Freestanding" then
        local fs_yaw, fs_score, fs_cover, fs_enemy_sees, fs_side = compute_freestanding_angle(c.pos, local_ctx, c)
        chosen_yaw = norm_angle(fs_yaw - c.eye_y)
        chosen_mode = "Freestanding"
        chosen_score = fs_score
        chosen_reason = "fs_mode"
        tdb.last_cover = fs_cover
        tdb.last_enemy_sees = fs_enemy_sees
        tdb.last_side = fs_side
    elseif S.res_mode == "Adaptive" then
        local ds_yaw, ds_score, ds_reason = compute_desync_target_yaw(enemy, c.pos, local_ctx, c)
        chosen_yaw = norm_angle(ds_yaw - c.eye_y)
        chosen_mode = "Adaptive"
        chosen_score = ds_score
        chosen_reason = ds_reason
    elseif S.res_mode == "Brute" then
        local brute = { 58, -58, 0, 86, -86 }
        local stage = tdb.last_stage
        chosen_yaw = brute[((stage - 1) % #brute) + 1]
        chosen_mode = "Brute"
        chosen_reason = "brute_stage"
    end
    chosen_yaw = clamp(chosen_yaw, -86, 86)
    plist_set(enemy, "Override yaw offset", chosen_yaw)
    if c.info and c.info.pitch then
        plist_set(enemy, "Force pitch", true)
        plist_set(enemy, "Force pitch value", clamp(c.info.pitch, -89, 89))
    end
    if S.auto_baim and tdb.misses >= S.baim_after then
        local base_baim = 0
        if tdb.misses >= 5 then base_baim = 0.9
        elseif tdb.misses >= 3 then base_baim = 0.7
        elseif tdb.misses >= 2 then base_baim = 0.5
        else base_baim = 0.3 end
        if math.random() < base_baim then
            plist_set(enemy, "Override prefer body aim", "Force")
        else
            plist_set(enemy, "Override prefer body aim", "-")
        end
    else
        plist_set(enemy, "Override prefer body aim", "-")
    end
    if S.auto_safe then
        if tdb.misses >= 2 or c.hp < 50 then
            local safe_chance = 0
            if tdb.misses >= 4 then safe_chance = 0.9
            elseif tdb.misses >= 2 then safe_chance = 0.6
            else safe_chance = 0.3 end
            if math.random() < safe_chance then
                plist_set(enemy, "Override safe point", "Force")
            else
                plist_set(enemy, "Override safe point", "-")
            end
        else
            plist_set(enemy, "Override safe point", "-")
        end
    end
    local eval = eval_target_hitboxes(enemy, c, local_ctx, wep, lag_boost, primary)
    local comp = (eval and eval.comp) or compute_exact_spread(local_ctx, wep, eval and eval.dist or nil)
    local bt = auto_backtrack(enemy, c, local_ctx, comp)
    tdb.bt_p = bt and bt.p or 0
    tdb.bt_age = bt and bt.age or 0
    if bt and not tdb.bt_active then S.bt_count = S.bt_count + 1 end
    tdb.bt_active = bt and true or false
    if bt then lag_boost = true end
    if eval then
        tdb.last_dist = eval.dist
        tdb.last_dmg = eval.dmg
        tdb.last_hc = eval.hc
        tdb.last_hb = eval.hitbox
        tdb.last_wb = eval.wb
        tdb.last_wb_walls = eval.walls or 0
        tdb.last_wall_thickness = eval.wall_thickness or 0
        tdb.last_hc_boosted = eval.lag_comp_boosted
        if eval.engine then
            S.wb_engine_valid = eval.engine.valid
            S.wb_engine_dmg = eval.engine.dmg
            S.wb_last_thickness = eval.engine.thickness
            S.wb_last_materials = eval.engine.materials or {}
        end
        if S.auto_dmg and eval.min_dmg then
            plist_set(enemy, "Override min damage", eval.min_dmg)
            rage_mind(eval.hitbox, eval.min_dmg)
            S.cur_dmg = eval.min_dmg
        end
        if S.auto_hc then
            local hc_apply = S.base_hc
            if eval.hc_needed and eval.hc_needed > hc_apply then hc_apply = eval.hc_needed end
            if eval.wb and eval.valid_wb then hc_apply = hc_apply * 0.85 end
            if tdb.last_hc_boost then hc_apply = hc_apply + tdb.last_hc_boost end
            if bt then
                local bt_hc = clamp(math.floor((bt.p or 0) * 100), 5, 99)
                if bt_hc < hc_apply then hc_apply = bt_hc end
            end
            if S.exploit_no_recoil then
                local r = try(weapon.get_recoil) or {}
                local angle_var = r.angle_variance or 0
                local mag_var = r.magnitude_variance or 0
                local recoil_boost = clamp((angle_var + mag_var) * 2 * S.exploit_no_recoil_k, 0, 15)
                hc_apply = hc_apply + recoil_boost
            end
            if S.exploit_no_spread then
                local _, _, total_sp = wep_spread_ctx(wep)
                hc_apply = hc_apply + clamp(total_sp * 20 / S.exploit_no_spread_k, 0, 20)
            end
            hc_apply = clamp(exact_hc_requirement(eval.hitbox, hc_apply, comp), 5, 99)
            for _, hb in ipairs({ "head", "chest", "pelvis" }) do
                rage_hc(hb, hc_apply)
            end
            S.cur_hc = hc_apply
        end
        if S.auto_hitbox then
            if eval.hitbox == "head" then
                plist_set(enemy, "Override hitboxes", { "head" })
            elseif eval.hitbox == "chest" then
                plist_set(enemy, "Override hitboxes", { "head", "chest" })
            else
                plist_set(enemy, "Override hitboxes", { "head", "chest", "pelvis" })
            end
        end
        if S.auto_multipoint then
            local mp = calc_multipoint_scale(eval.hitbox, local_ctx, wep, eval.dist, comp)
            if mp then
                local mp_cfg = {
                    min_damage = eval.min_dmg or S.base_min_dmg_ratio * 100,
                    hitchance = S.cur_hc or S.base_hc,
                    multipoint = true,
                    multipoint_scale = mp,
                }
                try(rage.set_hitbox_config, eval.hitbox, mp_cfg)
                S.cur_mp_scale = mp
                tdb.last_mp_scale = mp
            end
        end
        if S.wallbang and eval.wb and eval.valid_wb then
            rage_safe(false)
            if eval.dmg >= (c.hp or 100) then
                plist_set(enemy, "Override safe point", "-")
            end
        end
        plist_recompensate(enemy, eval, comp)
        instant_fire_apply(enemy, eval, comp, tdb)
    end
    if c.hp and c.hp <= 25 then
        plist_set(enemy, "High priority", true)
    else
        plist_set(enemy, "High priority", false)
    end
    tdb.last_yaw = chosen_yaw
    tdb.last_mode = chosen_mode
    tdb.last_reason = chosen_reason
    tdb.last_score = chosen_score + (priority_boost or 0) + (bt and 20 or 0)
    if S.instant_ts and globals.curtime() - S.instant_ts < 0.2 then tdb.last_score = tdb.last_score + 25 end
    S.cur_mode = chosen_mode
    S.cur_angle = chosen_yaw
    S.cur_hitbox = tdb.last_hb
    S.cur_wb = tdb.last_wb
    S.cur_wb_walls = tdb.last_wb_walls
    return tdb.last_score
end
local gchar = function(p) return p.Character end
local ghum = function(c) return c:FindFirstChildOfClass("Humanoid") end
local wsget = function(h) return h.WalkSpeed end
local wsset = function(h, v) h.WalkSpeed = v end
local JITTER_FN = function(tick, base)
    return math.sin(tick * 0.4) * 35 + math.cos(tick * 0.7) * 20 + (math.random() - 0.5) * 12
end
local get_humanoid = function()
    local lp = update_local_player()
    if not lp then return nil end
    local char = try(gchar, lp)
    if not char then return nil end
    return try(ghum, char)
end
local fastrun_restore = function()
    if not S.fastrun_stopping then return end
    local h = get_humanoid()
    if h and S.fastrun_orig then try(wsset, h, S.fastrun_orig) end
    S.fastrun_stopping = false
end
local fastrun_stop = function()
    local h = get_humanoid()
    if not h then return end
    if not S.fastrun_orig then S.fastrun_orig = try(wsget, h) or 16 end
    if not S.fastrun_stopping then S.fastrun_stopping = true end
    try(wsset, h, 0)
    S.fastrun_until = globals.curtime() + (S.fastrun_hold or 0.14)
end
local fastrun_tick = function(local_ctx)
    if not S.fastrun then fastrun_restore() return end
    local h = get_humanoid()
    if not h then return end
    local now = globals.curtime()
    S.cur_spd = local_ctx.spd or 0
    if S.fastrun_stopping then
        if now < S.fastrun_until then return end
        fastrun_restore()
    end
    if not S.fastrun_orig then S.fastrun_orig = try(wsget, h) or 16 end
    if S.cur_spd < 2 and not try(mod(rage, "get_target")) then
        try(wsset, h, S.fastrun_orig)
    else
        try(wsset, h, S.fastrun_speed)
    end
end
local resolver_tick = function()
    local local_ctx = get_local_ctx()
    danger_tick(local_ctx)
    if not S.res_on then
        plist.reset_all()
        for k in pairs(PL_C) do PL_C[k] = nil end
        for k in pairs(RG_C) do RG_C[k] = nil end
        return
    end
    local enemies = get_enemies_c()
    local wep = get_wep()
    if S.native_sync then
        try(mod(rage, "set_resolver_enabled"), true)
        try(mod(rage, "set_resolver_mode"),
            S.res_mode == "Auto" and "Adaptive"
            or (S.res_mode == "Brute" and "Brute-force" or S.res_mode))
        try(mod(rage, "set_resolver_miss_limit"), clamp(S.baim_after, 1, 5))
        try(mod(rage, "set_resolver_baim_after_misses"),
            S.auto_baim and clamp(S.baim_after, 0, 5) or 0)
        try(mod(rage, "override_target_selection"), "Highest damage")
        try(mod(rage, "override_hitbox_priority"), { "head", "chest", "pelvis" })
    end
    if S.anti_peek then check_any_enemy_peeking(local_ctx) end
    if S.anti_aimbot then S.anti_aimbot_score = compute_anti_aimbot_score(local_ctx) end
    local candidates = {}
    for _, enemy in ipairs(enemies) do
        if try(entity.is_alive, enemy) then
            local slot = get_slot(enemy)
            local c = get_info_cached(slot, enemy)
            if S.lag_comp then record_lag_history(enemy, c) end
            local d = dist3(local_ctx.pos, c.pos)
            local hp_bonus = (c.hp or 100) < 40 and 100 or 0
            local peek_bonus = (S.anti_peek_state == "detected" and S.anti_peek_enemy_slot == slot) and 200 or 0
            local lag_bonus = check_lag_backtrack(enemy, c) and 150 or 0
            local prio = (c.info and c.info.high_priority) and 50 or 0
            local score = 1000 - d + hp_bonus + peek_bonus + lag_bonus + prio
            table.insert(candidates, { enemy = enemy, slot = slot, score = score, dist = d })
        end
    end
    table.sort(candidates, function(a, b) return a.score > b.score end)
    local max_t = S.multi_target and S.multi_target_max or 1
    if max_t > #candidates then max_t = #candidates end
    if max_t > 0 then
        for i = 1, max_t do
            local c = candidates[i]
            local boost = (i - 1) * -30
            if i == 1 or not S.perf_on or max_t <= 2 then
                resolve_one_target(c.enemy, c.slot, local_ctx, wep, boost, i == 1)
            elseif (S.rr % (max_t - 1)) + 2 == i then
                resolve_one_target(c.enemy, c.slot, local_ctx, wep, boost, false)
            end
        end
        S.rr = (S.rr or 0) + 1
        S.cur_multi_count = max_t
    else
        S.cur_multi_count = 0
    end
    local targeted_slots = {}
    for i = 1, max_t do
        if candidates[i] then targeted_slots[candidates[i].slot] = true end
    end
    for _, enemy in ipairs(enemies) do
        local slot = get_slot(enemy)
        if not try(entity.is_alive, enemy) then
            DB[slot] = nil
            H[slot] = nil
            PEEK_TRACK[slot] = nil
            S.lag_comp_history[slot] = nil
            PL_C[slot] = nil
        elseif not targeted_slots[slot] then
            if not DB[slot] then get_info_cached(slot, enemy) end
            PL_C[slot] = nil
            try(mod(plist, "reset"), enemy)
        end
    end
    try(mod(rage, "override_enabled"), true)
end
local adaptive_bhop_tick = function(local_ctx)
    if not S.exploit_on or not S.exploit_bhop then return end
    local lp = local_player
    if not lp then return end
    local now = globals.curtime()
    local grounded = try(mod(movement, "is_grounded"), lp)
    local pressed = is_jump_pressed()
    if grounded and pressed then
        if now - S.exploit_bhop_last_jump > S.exploit_bhop_threshold then
            S.exploit_bhop_last_jump = now
            table.insert(S.exploit_bhop_hit_times, now)
            while #S.exploit_bhop_hit_times > 10 do table.remove(S.exploit_bhop_hit_times, 1) end
            S.exploit_bhop_auto_hold_ts = now
            S.exploit_bhop_auto_hold = true
        end
    end
    if S.exploit_bhop_auto_hold and now - S.exploit_bhop_auto_hold_ts > S.exploit_bhop_auto_hold_grace then
        S.exploit_bhop_auto_hold = false
    end
    if not grounded and S.exploit_bhop_auto_hold and pressed then
        S.exploit_bhop_auto_hold_ts = now
    end
end
local adaptive_no_recoil_tick = function(local_ctx, wep)
    if not S.exploit_on or not S.exploit_no_recoil then return end
    local now = globals.curtime()
    if now - S.exploit_no_recoil_last < 0.05 then return end
    S.exploit_no_recoil_last = now
    local rp = math.abs(S.comp_recoil_pp or 0) + math.abs(S.comp_recoil_py or 0)
    local r = try(weapon.get_recoil) or {}
    local base_pen = (r.angle_variance or 0) + (r.magnitude_variance or 0) + rp * 0.25
    local min_factor = clamp(1 - base_pen * 0.06, 0.3, 1.0)
    S.exploit_no_recoil_k = clamp(S.exploit_no_recoil_k * 0.96 + min_factor * 0.04, S.exploit_no_recoil_k_min, S.exploit_no_recoil_k_max)
end
local adaptive_no_spread_tick = function(local_ctx, wep)
    if not S.exploit_on or not S.exploit_no_spread then return end
    local now = globals.curtime()
    if now - S.exploit_no_spread_last < 0.05 then return end
    S.exploit_no_spread_last = now
    local off = math.abs(S.comp_dx or 0) + math.abs(S.comp_dy or 0)
    local _, _, total = wep_spread_ctx(wep)
    local min_factor = clamp(1 - (total + off) * 1.2, 0.2, 1.0)
    S.exploit_no_spread_k = clamp(S.exploit_no_spread_k * 0.96 + min_factor * 0.04, S.exploit_no_spread_k_min, S.exploit_no_spread_k_max)
end
local exploit_tick = function()
    if not S.exploit_on then return end
    local now = globals.curtime()
    if now - S.last_exploit_ts < 0.05 then return end
    S.last_exploit_ts = now
    local local_ctx = get_local_ctx()
    local lp = local_ctx.player
    local wep = get_wep()
    adaptive_bhop_tick(local_ctx)
    fastrun_tick(local_ctx)
    if S.exploit_force_fire and now - (S.instant_ts or 0) > 0.15 then S.exploit_force_fire = false end
    adaptive_no_recoil_tick(local_ctx, wep)
    adaptive_no_spread_tick(local_ctx, wep)
    if S.exploit_auto_reload and wep then
        local ammo = try(weapon.get_ammo) or 0
        if ammo == 0 and not try(weapon.is_reloading) then
            if now - S.last_reload > 0.5 then
                S.last_reload = now
                if S.aud_on then try(mod(sounds, "play"), "bip", 0.3, 1.8) end
            end
        end
    end
    if S.exploit_silent_aim then
        local enemies = get_enemies_c()
        for _, enemy in ipairs(enemies) do
            if try(entity.is_alive, enemy) then
                local enemy_pos = try(entity.get_player_position, enemy)
                if enemy_pos then
                    local to_local = local_ctx.pos - enemy_pos
                    local yaw = math.deg(atan2(to_local.X, to_local.Z))
                    plist_set(enemy, "Force body yaw value", yaw)
                    plist_set(enemy, "Override yaw offset", 0)
                    S.exploit_silent_target = get_slot(enemy)
                end
            end
        end
    end
    if S.exploit_freecam then
        if not input.is_cursor_unlocked() then input.unlock_cursor() end
        local mx, my = try(input.get_mouse_position)
        if mx and my then
            if S.exploit_freecam_last > 0 then
                local dx = mx - (S.exploit_freecam_ax or mx)
                local dy = my - (S.exploit_freecam_ay or my)
                if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
                    local new_yaw = norm_angle((local_ctx.yaw or 0) - dx * 0.1)
                    aa.override_yaw(new_yaw, "camera")
                end
            end
            S.exploit_freecam_ax = mx
            S.exploit_freecam_ay = my
            S.exploit_freecam_last = now
        end
    else
        if input.is_cursor_unlocked() and not S.anti_peek_choke_boost then
            input.lock_cursor()
        end
    end
    if S.exploit_force_ground then
        local grounded = try(mod(movement, "is_grounded"), lp)
        if not grounded then
            S.cur_block = true
            S.cur_block_reason = "airborne"
        end
    end
    if S.exploit_auto_scope then
        local ct = try(mod(rage, "get_target"))
        if ct and ct.slot and wep then
            local d = dist3(local_ctx.pos, ct.aim_point or ct.point or Vector3.new())
            if d > 800 and (wep.scope_level or 0) == 0 then
                if now - S.exploit_wait_ts > 0.5 then
                    S.exploit_wait_ts = now
                    if S.aud_on then try(mod(sounds, "play"), "bip", 0.2, 1.6) end
                end
            end
        end
    end
end
local get_relative_yaw_to = function(enemy, local_ctx)
    local enemy_pos = try(entity.get_player_position, enemy)
    if not enemy_pos then return nil end
    local diff = enemy_pos - local_ctx.pos
    return math.deg(atan2(diff.X, diff.Z))
end
local anti_aim_tick = function()
    if not S.aa_on then aa.reset() return end
    local local_ctx = get_local_ctx()
    local anti_peek_active = S.anti_peek and S.anti_peek_state == "detected"
    local anti_aimbot_active = S.anti_aimbot and (S.anti_aimbot_score or 0) >= 3.0
    if S.aa_pitch_mode == "Auto" then
        local ct = try(mod(rage, "get_target"))
        if ct and ct.point then
            local diff = ct.point - local_ctx.pos
            local pitch = math.deg(atan2(diff.Y, math.sqrt(diff.X * diff.X + diff.Z * diff.Z)))
            aa.override_pitch(clamp(pitch, -89, 89))
        else
            local t = globals.curtime()
            aa.override_pitch(math.sin(t * 2.5) * 89)
        end
    else
        aa.override_pitch(S.aa_pitch_mode)
    end
    if math.random() < 0.25 then aa.override_fake_pitch(math.random(-70, 70)) end
    if S.aa_yaw_mode == "Auto" then
        local ct = try(mod(rage, "get_target"))
        if ct and ct.slot then
            local e = try(entity.get_player, ct.slot)
            if e then
                local rel = get_relative_yaw_to(e, local_ctx)
                if rel then
                    local t = globals.curtime()
                    aa.override_yaw(norm_angle(rel + 180 + math.sin(t * 1.8) * 25), "world")
                else
                    aa.override_yaw(180, "camera")
                end
            else
                aa.override_yaw(180, "camera")
            end
        else
            aa.override_yaw(180, "camera")
        end
    elseif S.aa_yaw_mode == "Back" then aa.override_yaw(180, "camera")
    elseif S.aa_yaw_mode == "Side" then aa.override_yaw(90, "camera")
    else aa.override_yaw(math.sin(globals.curtime() * 0.5) * 180, "camera") end
    if S.aa_jitter then
        aa.override_yaw_modifier(JITTER_FN)
    else
        aa.override_yaw_modifier("Disabled")
    end
    aa.override_body_yaw(true)
    aa.override_inverter(S.aa_inv)
    aa.override_desync_limits(S.aa_desync, S.aa_desync)
    if math.random() < 0.015 then
        S.aa_inv = not S.aa_inv
        aa.override_inverter(S.aa_inv)
        S.cur_side = S.aa_inv and 1 or -1
    end
    try(mod(aa, "override_extended_angles_enabled"), true)
    try(mod(aa, "override_extended_angles"), math.sin(globals.curtime() * 2.2) * 30)
    aa.override_fake_lag(true)
    if anti_peek_active or anti_aimbot_active then
        local now = globals.curtime()
        local peeker_slot = S.anti_peek_enemy_slot
        local peeker_enemy = nil
        if peeker_slot then
            for _, e in ipairs(get_enemies_c()) do
                if get_slot(e) == peeker_slot and try(entity.is_alive, e) then
                    peeker_enemy = e
                    break
                end
            end
        end
        if peeker_enemy then
            local peeker_pos = try(entity.get_player_position, peeker_enemy) or Vector3.new()
            local to_peeker = peeker_pos - local_ctx.pos
            local peeker_yaw = math.deg(atan2(to_peeker.X, to_peeker.Z))
            local peeker_vel = try(entity.get_player_velocity, peeker_enemy) or Vector3.new()
            local peeker_spd = try(entity.get_player_speed, peeker_enemy) or 0
            local bias = S.anti_peek_angle_deg
            if peeker_spd > 80 then
                local move_yaw = math.deg(atan2(peeker_vel.X, peeker_vel.Z))
                bias = bias + norm_angle(move_yaw - peeker_yaw) * 0.3
            end
            local anti_peek_yaw = norm_angle(peeker_yaw + bias)
            aa.override_yaw(anti_peek_yaw, "world")
            aa.override_yaw_offset(0)
            if S.anti_peek_choke_boost then
                aa.override_fake_lag_limit(14)
                aa.override_fake_lag_variability(75)
                if rage.is_double_tap_charged and rage.is_double_tap_charged() then
                    if now - (S.anti_peek_last_switch or 0) > 0.08 then
                        if rage.shift_ticks then rage.shift_ticks(14, false) end
                        aa.unchoke()
                        S.anti_peek_last_switch = now
                    end
                end
            end
            aa.override_pitch(math.random(-89, 89))
            if now - (S.anti_peek_last_switch or 0) > 0.08 then
                S.aa_inv = not S.aa_inv
                aa.override_inverter(S.aa_inv)
                S.anti_peek_last_switch = now
            end
            S.anti_peek_state = "counter"
            S.anti_peek_state_timer = now
        end
    else
        local danger_now = false
        do
            local enemies = get_enemies_c()
            for _, e in ipairs(enemies) do
                local danger = is_enemy_dangerous(e, local_ctx)
                if danger then danger_now = true break end
            end
        end
        if danger_now then
            aa.override_fake_lag_limit(14)
            aa.override_fake_lag_variability(math.max(S.aa_var, 55))
        else
            aa.override_fake_lag_limit(S.aa_lag)
            aa.override_fake_lag_variability(S.aa_var)
        end
        if not try(mod(movement, "is_grounded"), local_ctx.player) then
            aa.override_fake_lag_limit(14)
            aa.override_fake_lag_variability(math.max(S.aa_var, 65))
        end
        if (S.comp_last_sigma or 0) > 3 or (S.comp_recoil_pp or 0) > 6 then
            aa.override_fake_lag_limit(14)
            aa.override_fake_lag_variability(math.max(S.aa_var, 60))
        end
    end
    if S.aa_def then
        local enemies = get_enemies_c()
        local in_danger, closest_e, closest_d = false, nil, 99999
        for _, e in ipairs(enemies) do
            local danger, d = is_enemy_dangerous(e, local_ctx)
            if danger then
                in_danger = true
                if d < closest_d then closest_d = d closest_e = e end
            end
        end
        if in_danger and rage.is_double_tap_charged and rage.is_double_tap_charged() then
            local now = globals.curtime()
            if now - S.last_flick > 0.15 then
                if closest_e then
                    local ec = get_info_cached(get_slot(closest_e), closest_e)
                    local flick = norm_angle(ec.eye_y + 180 + math.random(-35, 35))
                    aa.override_yaw_offset(flick)
                    aa.override_pitch(math.random(-89, 89))
                    aa.override_inverter(math.random() > 0.5)
                end
                if rage.shift_ticks and rage.is_double_tap_charged() then
                    rage.shift_ticks(14, false)
                end
                aa.unchoke()
                S.last_flick = now
            end
        end
    end
end
local weapon_tick = function()
    local wep = get_wep()
    if not wep then return end
    if S.last_wep and wep.id ~= S.last_wep then
        pcall(function() client.log("[HvH] Switched to " .. tostring(wep.name)) end)
        recoil_reset()
        if S.aud_on then try(mod(sounds, "play"), "click", 0.4, 1.2) end
    end
    S.last_wep = wep.id
    local ammo = try(weapon.get_ammo) or 0
    local max_ammo = try(weapon.get_max_ammo) or 0
    if ammo == 0 and not try(weapon.is_reloading) then
        local now = globals.curtime()
        if now - S.last_reload > 1.0 then
            S.last_reload = now
            if S.aud_on then try(mod(sounds, "play"), "bip", 0.5, 1.5) end
        end
    end
    if ammo == max_ammo and max_ammo > 0 and S.last_ammo > 0 and S.last_ammo < max_ammo then
        if S.aud_on then try(mod(sounds, "play"), "ding", 0.3, 1.0) end
    end
    local seed = try(weapon.get_seed) or 0
    if seed ~= S.last_seed then S.last_seed = seed end
    S.last_ammo = ammo
end
local setup_events = function()
    client.set_event_callback("aim_fire", function(e)
        S.shots = S.shots + 1
        fastrun_stop()
        local slot = e.target or 0
        local c = DB[slot]
        if c and c.tdb then c.tdb.last_shot_ts = globals.curtime() end
        recoil_advance(get_wep())
        S.comp_shot_spread = S.comp_last_spread
        S.comp_shot_p_head = S.comp_last_p_head
        S.comp_shot_sigma = S.comp_last_sigma
        S.comp_shot_dx = S.comp_dx or 0
        S.comp_shot_dy = S.comp_dy or 0
        if e.resolved_yaw then
            local key = math.floor(e.resolved_yaw)
            local h = H[slot] or {}
            h[key] = (h[key] or 0) + 1
            H[slot] = h
        end
        if e.wb then S.wb = S.wb + 1 end
    end)
    client.set_event_callback("aim_hit", function(e)
        S.hits = S.hits + 1
        if e.hitbox == "head" then S.hs = S.hs + 1 else S.body = S.body + 1 end
        local slot = e.target or 0
        local c = DB[slot]
        if c and c.tdb then
            c.tdb.hits = c.tdb.hits + 1
            c.tdb.misses = 0
            c.tdb.last_hit_ts = globals.curtime()
            c.tdb.last_hc_boost = 0
            if e.resolved_yaw then
                local key = math.floor(e.resolved_yaw)
                c.tdb.hit_by_angle[key] = (c.tdb.hit_by_angle[key] or 0) + 1
            end
        end
        local k = S.comp_k or 1
        S.comp_k = 1 + (k - 1) * 0.85
        if S.aud_on then
            if S.aud_spatial and e.target then
                local pos = hitbox_pos(e.target, e.hitbox or "head")
                if pos then try(mod(sounds, "play_spatial"), S.aud_hs, pos, 0.8, S.aud_pitch / 100)
                else try(mod(sounds, "play"), S.aud_hs, 0.8, S.aud_pitch / 100) end
            else
                try(mod(sounds, "play"), S.aud_hs, 0.8, S.aud_pitch / 100)
            end
        end
    end)
    client.set_event_callback("aim_miss", function(e)
        S.miss = S.miss + 1
        local slot = e.target or 0
        local c = DB[slot]
        if c and c.tdb then
            c.tdb.misses = c.tdb.misses + 1
            c.tdb.last_stage = (c.tdb.last_stage % 5) + 1
            try(mod(rage, "reset_resolver_state"), slot)
            if e.resolved_yaw then
                local key = math.floor(e.resolved_yaw)
                c.tdb.miss_by_angle[key] = (c.tdb.miss_by_angle[key] or 0) + 1
            end
            if e.reason == "resolver" then
                local h = H[slot] or {}
                for k, v in pairs(h) do h[k] = v + 1 end
                H[slot] = h
            end
            if e.reason == "occlusion" then handle_revert_guard(e) end
        end
        if e.reason == "spread" then
            local p_shot = S.comp_shot_p_head or 1
            local residual = 1 - p_shot
            local k = S.comp_k or 1
            S.comp_k = clamp(k * (1 + math.max(residual, 0.05)), 1, 3)
        end
    end)
    client.set_event_callback("round_start", function(e)
        for k, c in pairs(DB) do if c.tdb then c.tdb.misses = 0 end end
        for k in pairs(H) do H[k] = nil end
        for k in pairs(PEEK_TRACK) do PEEK_TRACK[k] = nil end
        for k in pairs(S.lag_comp_history) do S.lag_comp_history[k] = nil end
        update_local_player()
    end)
    client.set_event_callback("player_spawn", function(e)
        local slot = e.slot or 0
        if DB[slot] and DB[slot].tdb then DB[slot].tdb.misses = 0 end
        PEEK_TRACK[slot] = nil
        S.lag_comp_history[slot] = nil
        if e.player and e.player == local_player then update_local_player() end
    end)
    client.set_event_callback("player_death", function(e)
        if S.chat_on and S.chat_kill and e.attacker ~= nil
            and get_slot(e.attacker) == get_slot(local_player or -1) then
            local now = globals.curtime()
            if now - S.last_say > 1.5 then
                S.last_say = now
                local msg = TRASH[math.random(1, #TRASH)]
                if e.headshot then msg = "hs " .. msg end
                try(mod(chat, "say"), msg)
            end
        end
        if S.aud_on then try(mod(sounds, "play"), S.aud_ks, 0.9, 1.0) end
    end)
    client.set_event_callback("shutdown", function()
        try(mod(aa, "reset"))
        try(mod(plist, "reset_all"))
        for k in pairs(PL_C) do PL_C[k] = nil end
        for k in pairs(RG_C) do RG_C[k] = nil end
        try(mod(rage, "reset"))
        try(mod(clantag, "reset"))
        try(mod(sounds, "reset_hitsound"))
        try(mod(sounds, "reset_killsound"))
        for i = 1, 10 do
            if HUD["t" .. i] then pcall(function() HUD["t" .. i]:Remove() end) end
        end
        HUD_INIT = false
        for k in pairs(DB) do DB[k] = nil end
        for k in pairs(H) do H[k] = nil end
        for k in pairs(WEP_INFO) do WEP_INFO[k] = nil end
        for k in pairs(PEEK_TRACK) do PEEK_TRACK[k] = nil end
        for k in pairs(S.lag_comp_history) do S.lag_comp_history[k] = nil end
        pcall(function() client.log("[HvH] Clean shutdown") end)
    end)
end
local chat_setup = function()
    if not (chat and chat.on_message) then return end
    chat.on_message(function(sender, text, isTeam, channel)
        if not S.chat_on then return end
        if sender == try(client.get_local_player_name) then return end
        if text == "!stats" then
            local total = S.hits + S.miss
            local acc = total > 0 and math.floor(S.hits / total * 100) or 0
            try(mod(chat, "say"), string.format("HvH Stats: %d hits / %d miss (%d%%) | HS: %d | WB: %d",
                S.hits, S.miss, acc, S.hs, S.wb))
        elseif text == "!mode" then
            try(mod(chat, "say"), string.format("Mode: %s | HC: %d%% | DMG: %d | HB: %s | MP: %.2f | MT: %d",
                S.cur_mode, math.floor(S.cur_hc), math.floor(S.cur_dmg),
                S.cur_hitbox, S.cur_mp_scale or 0.5, S.cur_multi_count or 1))
        elseif text == "!peek" then
            try(mod(chat, "say"), string.format("AntiPeek: %s | Score %.1f | Slot %s",
                S.anti_peek_state, S.anti_peek_detect_score or 0,
                tostring(S.anti_peek_enemy_slot or "none")))
        elseif text == "!wb" then
            local mats = ""
            for i, m in ipairs(S.wb_last_materials) do mats = mats .. m .. (i < #S.wb_last_materials and "," or "") end
            try(mod(chat, "say"), string.format("WB: valid=%s dmg=%d walls=%d thick=%.1f mat=%s",
                tostring(S.wb_engine_valid), S.wb_engine_dmg, S.cur_wb_walls,
                S.wb_last_thickness, mats))
        elseif text == "!help" then
            try(mod(chat, "say"), "!stats !mode !peek !wb !help")
        end
    end)
end
local build_ui = function()
    local tab = menu.new_tab("HvH Auto", "rbxassetid://10734975692")
    local res_sec = tab:new_section("Resolver", "Left")
    local wb_sec = tab:new_section("Wallbang Engine", "Left")
    local aa_sec = tab:new_section("Anti-Aim", "Left")
    local multi_sec = tab:new_section("Multi & Lag", "Left")
    local exp_sec = tab:new_section("Exploit", "Right")
    local aud_sec = tab:new_section("Audio", "Right")
    local misc_sec = tab:new_section("Misc", "Right")
    local res_on = res_sec:new_toggle("Enable Resolver", S.res_on, function(v) S.res_on = v end)
    local res_mode = res_sec:new_combobox("Mode", { "Auto", "Freestanding", "Adaptive", "Brute" }, S.res_mode, function(v) S.res_mode = v end)
    local baim_after = res_sec:new_slider("BAim After Misses", 1, 5, S.baim_after, 0, " miss", function(v) S.baim_after = v end)
    local auto_baim = res_sec:new_toggle("Auto BAim", S.auto_baim, function(v) S.auto_baim = v end)
    local auto_safe = res_sec:new_toggle("Auto Safe Point", S.auto_safe, function(v) S.auto_safe = v end)
    local auto_dmg = res_sec:new_toggle("Auto Min Damage", S.auto_dmg, function(v) S.auto_dmg = v end)
    local auto_hitbox = res_sec:new_toggle("Auto Hitbox", S.auto_hitbox, function(v) S.auto_hitbox = v end)
    local auto_hc = res_sec:new_toggle("Auto Hitchance", S.auto_hc, function(v) S.auto_hc = v end)
    local auto_mp = res_sec:new_toggle("Auto Multipoint", S.auto_multipoint, function(v) S.auto_multipoint = v end)
    local force_hs = res_sec:new_toggle("Force Headshot", S.force_hs, function(v) S.force_hs = v end)
    local force_hc = res_sec:new_toggle("Force Hitchance", S.force_hc, function(v) S.force_hc = v end)
    local base_hc = res_sec:new_slider("Base Hitchance", 30, 95, S.base_hc, 0, "%", function(v) S.base_hc = v end)
    local base_min_dmg = res_sec:new_slider("Min Dmg Ratio", 10, 100, S.base_min_dmg_ratio * 100, 0, "%", function(v) S.base_min_dmg_ratio = v / 100 end)
    local spread_comp = res_sec:new_toggle("Spread Comp", S.spread_comp, function(v) S.spread_comp = v end)
    local comp_strength = res_sec:new_slider("Comp Strength", 10, 200, S.comp_strength, 0, "%", function(v) S.comp_strength = v end)
    local native_sync = res_sec:new_toggle("Native Resolver Sync", S.native_sync, function(v) S.native_sync = v end)
    local wallbang = wb_sec:new_toggle("Wallbang", S.wallbang, function(v) S.wallbang = v end)
    local wb_walls = wb_sec:new_slider("Max Walls", 1, 4, S.wallbang_max_walls, 0, "", function(v) S.wallbang_max_walls = v end)
    local wb_pen = wb_sec:new_slider("Min Pen Power", 0, 100, S.wallbang_min_pen * 100, 0, "%", function(v) S.wallbang_min_pen = v / 100 end)
    local wb_lethal = wb_sec:new_toggle("WB Prefer Lethal", S.wallbang_prefer_lethal, function(v) S.wallbang_prefer_lethal = v end)
    local wb_smart = wb_sec:new_toggle("WB Engine Verify", S.wallbang_smart_score, function(v) S.wallbang_smart_score = v end)
    local wb_mat = wb_sec:new_toggle("WB Material Bonus", S.wallbang_mat_bonus, function(v) S.wallbang_mat_bonus = v end)
    local wb_penalty = wb_sec:new_slider("WB Thick Penalty", 0, 100, S.wallbang_thickness_penalty * 100, 0, "%", function(v) S.wallbang_thickness_penalty = v / 100 end)
    local wb_ratio = wb_sec:new_slider("WB Min Dmg Ratio", 5, 100, S.wallbang_min_dmg_ratio * 100, 0, "%", function(v) S.wallbang_min_dmg_ratio = v / 100 end)
    local wb_thick = wb_sec:new_slider("WB Max Pen Dist", 10, 62, S.wallbang_max_pen_dist * 10, 0, "", function(v) S.wallbang_max_pen_dist = v / 10 end)
    local wb_entry = wb_sec:new_slider("WB Max Entry Dist", 50, 208, S.wallbang_max_entry_dist, 0, "", function(v) S.wallbang_max_entry_dist = v end)
    local aa_on = aa_sec:new_toggle("Enable AA", S.aa_on, function(v) S.aa_on = v end)
    local aa_pitch = aa_sec:new_combobox("Pitch", { "Auto", "Down", "Up", "Zero" }, S.aa_pitch_mode, function(v) S.aa_pitch_mode = v end)
    local aa_yaw = aa_sec:new_combobox("Yaw", { "Auto", "Back", "Side", "Random" }, S.aa_yaw_mode, function(v) S.aa_yaw_mode = v end)
    local aa_desync = aa_sec:new_slider("Desync Limit", 0, 86, S.aa_desync, 0, " deg", function(v) S.aa_desync = v end)
    local aa_lag = aa_sec:new_slider("Fake Lag Ticks", 0, 14, S.aa_lag, 0, "t", function(v) S.aa_lag = v end)
    local aa_var = aa_sec:new_slider("Lag Variability", 0, 100, S.aa_var, 0, "%", function(v) S.aa_var = v end)
    local aa_jitter = aa_sec:new_toggle("Jitter", S.aa_jitter, function(v) S.aa_jitter = v end)
    local aa_def = aa_sec:new_toggle("Defensive DT", S.aa_def, function(v) S.aa_def = v end)
    local aa_inv = aa_sec:new_toggle("Invert Side", S.aa_inv, function(v)
        S.aa_inv = v
        aa.override_inverter(v)
    end)
    local anti_peek = aa_sec:new_toggle("Anti-Peek", S.anti_peek, function(v) S.anti_peek = v end)
    local anti_peek_angle = aa_sec:new_slider("Anti-Peek Angle", 30, 180, S.anti_peek_angle_deg, 0, " deg", function(v) S.anti_peek_angle_deg = v end)
    local anti_peek_frames = aa_sec:new_slider("Anti-Peek Frames", 1, 8, S.anti_peek_detect_frames, 0, "f", function(v) S.anti_peek_detect_frames = v end)
    local anti_peek_choke = aa_sec:new_toggle("Anti-Peek Choke", S.anti_peek_choke_boost, function(v) S.anti_peek_choke_boost = v end)
    local anti_aimbot = aa_sec:new_toggle("Anti-Aimbot", S.anti_aimbot, function(v) S.anti_aimbot = v end)
    local multi_t = multi_sec:new_toggle("Multi Target", S.multi_target, function(v) S.multi_target = v end)
    local multi_n = multi_sec:new_slider("Multi Target Max", 1, 8, S.multi_target_max, 0, "", function(v) S.multi_target_max = v end)
    local lag_comp = multi_sec:new_toggle("Lag Comp", S.lag_comp, function(v) S.lag_comp = v end)
    local lag_ticks = multi_sec:new_slider("Lag Comp Ticks", 2, 16, S.lag_comp_backtrack_ticks, 0, "t", function(v) S.lag_comp_backtrack_ticks = v end)
    local lag_hc = multi_sec:new_slider("Lag HC Boost", 0, 30, S.lag_comp_min_hc_boost, 0, "%", function(v) S.lag_comp_min_hc_boost = v end)
    local lag_timeout = multi_sec:new_slider("Lag Timeout", 5, 50, S.lag_comp_trust_timeout * 100, 0, "%", function(v) S.lag_comp_trust_timeout = v / 100 end)
    local rev_guard = multi_sec:new_toggle("Revert Guard", S.revert_guard, function(v) S.revert_guard = v end)
    local exp_on = exp_sec:new_toggle("Enable Exploit", S.exploit_on, function(v) S.exploit_on = v end)
    local exp_norecoil = exp_sec:new_toggle("No Recoil (Auto)", S.exploit_no_recoil, function(v) S.exploit_no_recoil = v end)
    local exp_nospread = exp_sec:new_toggle("No Spread (Auto)", S.exploit_no_spread, function(v) S.exploit_no_spread = v end)
    local exp_silent = exp_sec:new_toggle("Silent Aim", S.exploit_silent_aim, function(v) S.exploit_silent_aim = v end)
    local exp_freecam = exp_sec:new_toggle("Freecam", S.exploit_freecam, function(v) S.exploit_freecam = v end)
    local exp_autoscope = exp_sec:new_toggle("Auto Scope", S.exploit_auto_scope, function(v) S.exploit_auto_scope = v end)
    local exp_autoreload = exp_sec:new_toggle("Auto Reload", S.exploit_auto_reload, function(v) S.exploit_auto_reload = v end)
    local exp_bhop = exp_sec:new_toggle("BHop Assist", S.exploit_bhop, function(v) S.exploit_bhop = v end)
    local exp_bhop_touch = exp_sec:new_toggle("BHop Touch", S.exploit_bhop_touch, function(v) S.exploit_bhop_touch = v end)
    local exp_bhop_key = exp_sec:new_textbox("BHop Key", "Space", S.exploit_bhop_key, function(v) S.exploit_bhop_key = v end)
    local exp_bhop_thresh = exp_sec:new_slider("BHop Threshold", 50, 500, S.exploit_bhop_threshold * 1000, 0, "ms", function(v) S.exploit_bhop_threshold = v / 1000 end)
    local tag_on = misc_sec:new_toggle("Enable Clantag", S.tag_on, function(v)
        S.tag_on = v
        if not v then try(mod(clantag, "reset")) end
    end)
    local tag_text = misc_sec:new_textbox("Tag Text", "text", S.tag_text, function(v) S.tag_text = v end)
    local tag_anim = misc_sec:new_combobox("Animation", { "Static", "Marquee", "Typewriter" }, S.tag_anim, function(v) S.tag_anim = v end)
    local tag_speed = misc_sec:new_slider("Tag Speed", 100, 1000, S.tag_speed, 0, "ms", function(v) S.tag_speed = v end)
    local aud_on = aud_sec:new_toggle("Enable Audio", S.aud_on, function(v) S.aud_on = v end)
    local aud_hs = aud_sec:new_combobox("Hitsound", { "skeet", "neverlose", "bell", "bubble", "fatality" }, S.aud_hs, function(v)
        S.aud_hs = v
        try(mod(sounds, "override_hitsound"), v, 1.0, S.aud_pitch / 100)
    end)
    local aud_ks = aud_sec:new_combobox("Killsound", { "skeet", "neverlose", "bell", "bubble", "fatality" }, S.aud_ks, function(v)
        S.aud_ks = v
        try(mod(sounds, "override_killsound"), v, 1.0, 1.0)
    end)
    local aud_spatial = aud_sec:new_toggle("Spatial Hit", S.aud_spatial, function(v) S.aud_spatial = v end)
    local aud_pitch = aud_sec:new_slider("Pitch", 50, 200, S.aud_pitch, 0, "%", function(v) S.aud_pitch = v end)
    local chat_kill = misc_sec:new_toggle("Kill Say", S.chat_kill, function(v) S.chat_kill = v end)
    local reset_btn = misc_sec:new_button("Reset Resolver State", function()
        plist.reset_all()
        for k in pairs(H) do H[k] = nil end
        for k, c in pairs(DB) do
            if c.tdb then
                c.tdb.misses = 0
                c.tdb.hits = 0
                c.tdb.miss_by_angle = {}
                c.tdb.hit_by_angle = {}
                c.tdb.last_hc_boost = 0
                c.tdb.last_revert_ts = 0
            end
        end
        S.shots = 0 S.hits = 0 S.miss = 0 S.hs = 0 S.body = 0 S.wb = 0
        notify("Reset", "All state cleared", 1.5, false)
    end)
    local stats_btn = misc_sec:new_button("Print Stats To Chat", function()
        local total = S.hits + S.miss
        local acc = total > 0 and math.floor(S.hits / total * 100) or 0
        try(mod(chat, "say"), string.format("HvH: %d hits / %d miss (%d%%) | HS: %d | WB: %d",
            S.hits, S.miss, acc, S.hs, S.wb))
    end)
    local tag_test = misc_sec:new_button("Apply Clantag", function()
        if S.tag_on and S.tag_text ~= "" then
            try(mod(clantag, "set"), S.tag_text, string.lower(S.tag_anim), S.tag_speed / 1000)
            notify("Clantag", "Applied: " .. S.tag_text, 1.5, false)
        end
    end)
    return {
        res_on = res_on, res_mode = res_mode, baim_after = baim_after,
        auto_baim = auto_baim, auto_safe = auto_safe, auto_dmg = auto_dmg,
        auto_hitbox = auto_hitbox, auto_hc = auto_hc, auto_mp = auto_mp,
        force_hs = force_hs, force_hc = force_hc, base_hc = base_hc, base_min_dmg = base_min_dmg,
        spread_comp = spread_comp, comp_strength = comp_strength, native_sync = native_sync,
        wallbang = wallbang, wb_walls = wb_walls, wb_pen = wb_pen, wb_lethal = wb_lethal,
        wb_smart = wb_smart, wb_mat = wb_mat, wb_penalty = wb_penalty,
        wb_ratio = wb_ratio, wb_thick = wb_thick, wb_entry = wb_entry,
        aa_on = aa_on, aa_pitch = aa_pitch, aa_yaw = aa_yaw, aa_desync = aa_desync,
        aa_lag = aa_lag, aa_var = aa_var, aa_jitter = aa_jitter, aa_def = aa_def, aa_inv = aa_inv,
        anti_peek = anti_peek, anti_peek_angle = anti_peek_angle, anti_peek_frames = anti_peek_frames,
        anti_peek_choke = anti_peek_choke, anti_aimbot = anti_aimbot,
        multi_t = multi_t, multi_n = multi_n,
        lag_comp = lag_comp, lag_ticks = lag_ticks, lag_hc = lag_hc, lag_timeout = lag_timeout,
        rev_guard = rev_guard,
        exp_on = exp_on, exp_norecoil = exp_norecoil, exp_nospread = exp_nospread,
        exp_silent = exp_silent, exp_freecam = exp_freecam,
        exp_autoscope = exp_autoscope, exp_autoreload = exp_autoreload,
        exp_bhop = exp_bhop, exp_bhop_touch = exp_bhop_touch,
        exp_bhop_key = exp_bhop_key, exp_bhop_thresh = exp_bhop_thresh,
        tag_on = tag_on, tag_text = tag_text, tag_anim = tag_anim, tag_speed = tag_speed,
        aud_on = aud_on, aud_hs = aud_hs, aud_ks = aud_ks, aud_spatial = aud_spatial, aud_pitch = aud_pitch,
        chat_kill = chat_kill, reset_btn = reset_btn, stats_btn = stats_btn, tag_test = tag_test,
    }
end
local keybind_setup = function(ui)
    input.on_key_press("Insert", function()
        S.aa_on = not S.aa_on
        if ui and ui.aa_on then ui.aa_on:set(S.aa_on, true) end
        if not S.aa_on then aa.reset() end
        notify("AA", S.aa_on and "Enabled" or "Disabled", 1.5, false)
    end)
    input.on_key_press("Delete", function()
        S.res_on = not S.res_on
        if ui and ui.res_on then ui.res_on:set(S.res_on, true) end
        if not S.res_on then plist.reset_all() end
        notify("Resolver", S.res_on and "Enabled" or "Disabled", 1.5, false)
    end)
    input.on_key_press("X", function()
        S.auto_baim = not S.auto_baim
        if ui and ui.auto_baim then ui.auto_baim:set(S.auto_baim, true) end
        notify("BAim", S.auto_baim and "Auto ON" or "Auto OFF", 1.5, false)
    end)
    input.on_key_press("C", function()
        S.auto_safe = not S.auto_safe
        if ui and ui.auto_safe then ui.auto_safe:set(S.auto_safe, true) end
        notify("SafePoint", S.auto_safe and "Auto ON" or "Auto OFF", 1.5, false)
    end)
    input.on_key_press("V", function()
        S.aa_def = not S.aa_def
        if ui and ui.aa_def then ui.aa_def:set(S.aa_def, true) end
        notify("Defensive DT", S.aa_def and "Enabled" or "Disabled", 1.5, false)
    end)
    input.on_key_press("H", function()
        S.force_hs = not S.force_hs
        if ui and ui.force_hs then ui.force_hs:set(S.force_hs, true) end
        notify("Force HS", S.force_hs and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("J", function()
        S.force_hc = not S.force_hc
        if ui and ui.force_hc then ui.force_hc:set(S.force_hc, true) end
        notify("Force HC", S.force_hc and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("B", function()
        S.wallbang = not S.wallbang
        if ui and ui.wallbang then ui.wallbang:set(S.wallbang, true) end
        notify("Wallbang", S.wallbang and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("F", function()
        S.aa_inv = not S.aa_inv
        aa.override_inverter(S.aa_inv)
        if ui and ui.aa_inv then ui.aa_inv:set(S.aa_inv, true) end
        notify("Inverter", S.aa_inv and "Right" or "Left", 1.5, false)
    end)
    input.on_key_press("N", function()
        S.spread_comp = not S.spread_comp
        if ui and ui.spread_comp then ui.spread_comp:set(S.spread_comp, true) end
        notify("Spread Comp", S.spread_comp and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("L", function()
        S.lag_comp = not S.lag_comp
        if ui and ui.lag_comp then ui.lag_comp:set(S.lag_comp, true) end
        notify("Lag Comp", S.lag_comp and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("U", function()
        S.multi_target = not S.multi_target
        if ui and ui.multi_t then ui.multi_t:set(S.multi_target, true) end
        notify("Multi Target", S.multi_target and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("P", function()
        S.exploit_silent_aim = not S.exploit_silent_aim
        if ui and ui.exp_silent then ui.exp_silent:set(S.exploit_silent_aim, true) end
        notify("Silent Aim", S.exploit_silent_aim and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("K", function()
        S.exploit_freecam = not S.exploit_freecam
        if ui and ui.exp_freecam then ui.exp_freecam:set(S.exploit_freecam, true) end
        if not S.exploit_freecam and input.is_cursor_unlocked() then input.lock_cursor() end
        notify("Freecam", S.exploit_freecam and "ON" or "OFF", 1.5, false)
    end)
end
local update_tag = function()
    if not S.tag_on then try(mod(clantag, "reset")) return end
    if not S.tag_text or S.tag_text == "" then try(mod(clantag, "reset")) return end
    try(mod(clantag, "set"), S.tag_text, string.lower(S.tag_anim), S.tag_speed / 1000)
end
local main_tick = function()
    local now = globals.curtime()
    if now - LAST_TICK < S.tick_interval then return end
    LAST_TICK = now
    local rt0 = globals.realtime and globals.realtime() or now
    S.peek_predicted = false
    do
        local lex, ley, lez = try(client.eye_position)
        local leye = (type(lex) == "number") and Vector3.new(lex, ley or 0, lez or 0) or nil
        if leye then
            local enemies = get_enemies_c()
            for _, e in ipairs(enemies) do
                if try(entity.is_alive, e) then
                    local fut = try(mod(movement, "predict_position"), e, 12)
                    if fut then
                        local cur = try(entity.get_player_position, e)
                        local f_frac = try(line_c, leye, fut)
                        local c_frac = cur and try(line_c, leye, cur)
                        if (f_frac or 0) >= 0.999 and (c_frac or 1) < 0.999 then
                            S.peek_predicted = true
                            break
                        end
                    end
                end
            end
        end
    end
    exploit_tick()
    resolver_tick()
    anti_aim_tick()
    weapon_tick()
    ray_sweep()
    if S.perf_on then
        local rt1 = globals.realtime and globals.realtime() or globals.curtime()
        S.perf_cost = rt1 - rt0
        S.perf_avg = (S.perf_avg or 0) * 0.9 + S.perf_cost * 0.1
        if S.perf_avg > S.perf_budget then S.perf_gov = math.max(0.4, S.perf_gov - 0.05)
        elseif S.perf_avg < S.perf_budget * 0.5 then S.perf_gov = math.min(1, S.perf_gov + 0.02) end
    end
end
local HUD_LAST = -1
local paint_tick = function(dt)
    init_hud()
    local pnow = globals.realtime and globals.realtime() or globals.curtime()
    if pnow - HUD_LAST < 0.033 then return end
    HUD_LAST = pnow
    local ct = try(mod(rage, "get_target"))
    local line1, line2 = "", ""
    if ct and ct.slot then
        local c = DB[ct.slot]
        if c and c.tdb then
            local tdb = c.tdb
            line1 = string.format("TGT %s | YAW %d | %s | MISS %d | DMG %d | HC %d%% | HB %s | MP %.2f",
                ct.part_name or "?", math.floor(tdb.last_yaw), tdb.last_mode,
                tdb.misses, math.floor(tdb.last_dmg or 0),
                math.floor(tdb.last_hc or 0), tdb.last_hb or "head",
                tdb.last_mp_scale or 0.5)
            line2 = string.format("REASON %s | SCORE %d | COVER %d | WB %s(%d) | THICK %.1f",
                tdb.last_reason or "?", math.floor(tdb.last_score or 0),
                math.floor(tdb.last_cover or 0),
                tdb.last_wb and "YES" or "NO", tdb.last_wb_walls or 0,
                tdb.last_wall_thickness or 0)
        end
    end
    set_hud(1, line1, 0, 255, 160)
    set_hud(2, line2, 180, 200, 255)
    if S.aa_on then
        local choke = try(mod(aa, "is_fake_lag_choking"))
        local info = try(mod(aa, "get_info")) or {}
        local mode_aa = S.anti_peek_state == "detected" and "ANTI-PEEK" or (S.anti_aimbot_score >= 3 and "ANTI-AIM" or "NORMAL")
        set_hud(3, string.format("AA %d [%s] %s | CHOKE %s | RE %d FA %d",
            S.aa_desync, S.aa_inv and "R" or "L", mode_aa,
            choke and "Y" or "N",
            math.floor(info.real_yaw or 0), math.floor(info.fake_yaw or 0)), 240, 60, 70)
    else
        set_hud(3, "AA OFF", 120, 120, 120)
    end
    set_hud(4, string.format("SHOTS %d | HITS %d | MISS %d | HS %d | WB %d | SP %.2f",
        S.shots, S.hits, S.miss, S.hs, S.wb, S.comp_last_spread or 0), 255, 200, 80)
    set_hud(5, string.format("SIG %.3f P(H) %.1f%% P(B) %.1f%% CONE %.2f K %.3f DX %.3f DY %.3f RC %.1f/%.1f PL %.2f:%s",
        S.comp_last_sigma or 0, (S.comp_last_p_head or 1) * 100,
        (S.comp_last_p_body or 1) * 100, S.comp_last_cone_ratio or 99, S.comp_k or 1,
        S.comp_dx or 0, S.comp_dy or 0, S.comp_recoil_pp or 0, S.comp_recoil_py or 0,
        S.comp_plist_p or 1, S.comp_plist_hb or "head"), 120, 220, 255)
    local mat_str = ""
    for i, m in ipairs(S.wb_last_materials) do
        if i > 3 then break end
        mat_str = mat_str .. m:sub(1, 4) .. " "
    end
    set_hud(6, string.format("WBENG %s DMG %d TH %.1f MAT %s | CHOKE %d",
        S.wb_engine_valid and "OK" or "X", S.wb_engine_dmg, S.wb_last_thickness,
        mat_str, globals.choke_ticks and globals.choke_ticks() or 0), 160, 160, 160)
    local peeker_str = "IDLE"
    if S.anti_peek_state == "detected" then
        local pi = S.anti_peek_peeker_info
        peeker_str = string.format("DETECT SLOT%d|S%.1f|%s|%s", pi and pi.slot or 0,
            S.anti_peek_detect_score or 0,
            pi and pi.track and pi.track.predicted_peek and "PRED" or "REAL",
            pi and pi.track and pi.track.peak_reason or "?")
    elseif S.anti_peek_state == "counter" then
        peeker_str = "COUNTERING"
    end
    set_hud(7, string.format("PEEK %s | AIMBOT %.1f | MP %.2f | MIN %.0f | BT %.0f%%@%.0fms",
        peeker_str, S.anti_aimbot_score or 0, S.cur_mp_scale or 0.5, S.cur_dmg or 0,
        (S.bt_best_p or 0) * 100, (S.bt_best_age or 0) * 1000), 0, 255, 160)
    set_hud(8, string.format("MULTI %d/%d | LAGCOMP %s | REVGUARD %s | BHOP %s",
        S.cur_multi_count or 1, S.multi_target_max or 1,
        S.lag_comp and "ON" or "OFF",
        S.revert_guard and "ON" or "OFF",
        S.exploit_bhop and (is_touch_input() and "TOUCH" or "KB") or "OFF"), 200, 150, 255)
    set_hud(9, string.format("EXP NR=%.2f NS=%.2f SILENT=%s FREECAM=%s AUTOSCOPE=%s AUTORELOAD=%s GOV %.0f%%",
        S.exploit_no_recoil_k, S.exploit_no_spread_k,
        S.exploit_silent_aim and "Y" or "N",
        S.exploit_freecam and "Y" or "N",
        S.exploit_auto_scope and "Y" or "N",
        S.exploit_auto_reload and "Y" or "N", (S.perf_gov or 1) * 100), 255, 200, 120)
end
local ERR_SHOWN = false
client.set_event_callback("paint", function(dt)
    local ok, err = pcall(paint_tick, dt)
    if not ok and not ERR_SHOWN then
        ERR_SHOWN = true
        pcall(function() client.log("[HvH] paint error: " .. tostring(err)) end)
    end
end)
update_local_player()
local ui = build_ui()
setup_events()
chat_setup()
keybind_setup(ui)
local TICK_ERR = false
if events and events.on_tick then
    events.on_tick(function(...)
        local ok, err = pcall(main_tick, ...)
        if not ok and not TICK_ERR then
            TICK_ERR = true
            pcall(function() client.log("[HvH] tick error: " .. tostring(err)) end)
        end
    end)
end
update_tag()
try(mod(sounds, "override_hitsound"), S.aud_hs, 1.0, S.aud_pitch / 100)
try(mod(sounds, "override_killsound"), S.aud_ks, 1.0, 1.0)
notify({ Title = "HvH Auto v17 Loaded", Text = "FastTrace engine: backward-ray exits + engine-first eval + numeric keys + zero per-frame garbage", Duration = 3, Sound = true })
HVENV = { S = S, recoil_advance = recoil_advance, recoil_reset = recoil_reset,
    compute_exact_spread = compute_exact_spread, trace_wallbang = trace_wallbang,
    plist_recompensate = plist_recompensate, spread_seed = spread_seed,
    calc_spread_offset = calc_spread_offset, MAT_PEN = MAT_PEN, MAT_MAXT = MAT_MAXT,
    instant_fire_apply = instant_fire_apply, fastrun_tick = fastrun_tick, fastrun_stop = fastrun_stop,
    auto_backtrack = auto_backtrack, trace_wallbang_c = trace_wallbang_c,
    measure_wall_thickness_c = measure_wall_thickness_c, plist_set = plist_set }
pcall(function() client.log("[HvH] v17 Loaded. FastTrace: 20x fewer raycasts, same features.") end)
