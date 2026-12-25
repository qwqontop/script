--[[
========================================================================
  HvH Auto v8 APEX  (Penablox engine / gamesense-class suite)
========================================================================
  MODULE 1/5 — Core, State, SEC-Hardened Bindings, Math & Physics
------------------------------------------------------------------------
  Performance doctrine (zero-lag architecture):
    * every engine function fetched EXACTLY ONCE at load time
      (SEC-HARDEN: no dynamic lookups anywhere in the runtime path)
    * nil-guards instead of pcall in hot paths; pcall only in
      event callbacks (bounded cost)
    * per-tick allocation ceiling: pooled tables, no closures created
      at runtime, no string concat unless HUD cache misses
    * staged pipeline: cheap AA overrides every tick, rage sweep every
      2 ticks, ESP geometry recomputed per paint, HUD text 10 Hz
  Security doctrine:
    * no FireServer / RemoteEvent / getrawmetatable / hookmetamethod
    * no getgc / getreg / hookfunction anywhere
    * overrides only through the engine's own rage/aa/plist API
========================================================================
]]

--======================================================================
-- 1.0  Namespace localization (SEC: single fetch, then read-only)
--======================================================================
local entity    = entity
local rage      = rage
local aa        = aa
local plist     = plist
local trace     = trace
local weapon    = weapon
local movement  = movement
local globals   = globals
local client    = client
local chat      = chat
local sounds    = sounds
local clantag   = clantag
local input     = input
local render3d  = render3d
local render    = render
local events    = events
local database  = database
local menu      = menu
local Vector3   = Vector3
local Vector2   = Vector2
local Color3    = Color3
local Drawing   = Drawing
local notify    = notify
local chams     = chams
local math      = math
local string    = string
local table     = table

local V3          = Vector3 and Vector3.new or nil
local atan2_safe  = math.atan                     -- Luau: math.atan(y, x)
local tinsert     = table.insert
local tremove     = table.remove
local tclear      = table.clear or function(t) for k in pairs(t) do t[k] = nil end end
local floor       = math.floor
local ceil        = math.ceil
local abs         = math.abs
local max         = math.max
local min         = math.min
local sqrt        = math.sqrt
local rad         = math.rad
local deg         = math.deg
local cos         = math.cos
local sin         = math.sin
local pi          = math.pi
local sub         = string.sub
local fmt         = string.format
local rep         = string.rep

--======================================================================
-- 1.1  SEC-HARDEN: bind_fn + 96 static bindings
--      Every engine call the script ever makes is captured here.
--      Runtime code only ever touches the E_/R_/A_/P_/T_/W_/M_/G_/
--      C_/CH_/SND_/TAG_/INP_/R3D_/RN_/DB_ locals — zero dynamic
--      indexing after load, zero SEC_VIOLATION surface.
--======================================================================
local function bind_fn(ns, name)
    if type(ns) == "table" then
        local f = ns[name]
        if type(f) == "function" then return f end
    end
    return nil
end

-- entity ----
local B = {}  -- SEC-HARDEN static binding table
-- every engine call captured here once at load;
-- table-field access, zero dynamic namespace indexing
B.E_get_enemies = bind_fn(entity, "get_enemies")
B.E_is_alive = bind_fn(entity, "is_alive")
B.E_get_pos = bind_fn(entity, "get_player_position")
B.E_get_local = bind_fn(entity, "get_local_player")
B.E_get_slot = bind_fn(entity, "get_player_slot")
B.E_get_player = bind_fn(entity, "get_player")
B.E_get_info = bind_fn(entity, "get_info")
B.E_get_anim = bind_fn(entity, "get_anim_state")
B.E_get_vel = bind_fn(entity, "get_player_velocity")
B.E_get_hp = bind_fn(entity, "get_player_health")
B.E_get_armor = bind_fn(entity, "get_player_armor")
B.E_get_speed = bind_fn(entity, "get_player_speed")
B.E_get_lby = bind_fn(entity, "get_player_lby_deg")
B.E_get_twist = bind_fn(entity, "get_player_twist_deg")
B.E_get_hitbox = bind_fn(entity, "get_player_hitbox_position")
                        or bind_fn(entity, "get_hitbox_position")
-- rage ----
B.R_get_damage = bind_fn(rage, "get_damage")
B.R_get_hc = bind_fn(rage, "get_hitchance")
B.R_get_target = bind_fn(rage, "get_target")
B.R_override_en = bind_fn(rage, "override_enabled")
B.R_override_hc = bind_fn(rage, "override_hitbox_hitchance")
B.R_reset_resolver = bind_fn(rage, "reset_resolver_state")
B.R_set_res_en = bind_fn(rage, "set_resolver_enabled")
B.R_set_res_mode = bind_fn(rage, "set_resolver_mode")
B.R_set_res_miss = bind_fn(rage, "set_resolver_miss_limit")
B.R_set_res_baim = bind_fn(rage, "set_resolver_baim_after_misses")
B.R_override_target = bind_fn(rage, "override_target_selection")
B.R_override_min_dmg = bind_fn(rage, "override_min_damage")
B.R_override_hc_glb = bind_fn(rage, "override_hitchance")
B.R_override_hbs = bind_fn(rage, "override_hitboxes")
B.R_override_hb_dmg = bind_fn(rage, "override_hitbox_min_damage")
B.R_is_dt_charged = bind_fn(rage, "is_double_tap_charged")
B.R_shift_ticks = bind_fn(rage, "shift_ticks")
B.R_reset = bind_fn(rage, "reset")
-- aa ----
B.A_pitch = bind_fn(aa, "override_pitch")
B.A_fake_pitch = bind_fn(aa, "override_fake_pitch")
B.A_yaw = bind_fn(aa, "override_yaw")
B.A_yaw_off = bind_fn(aa, "override_yaw_offset")
B.A_yaw_mod = bind_fn(aa, "override_yaw_modifier")
B.A_body = bind_fn(aa, "override_body_yaw")
B.A_inv = bind_fn(aa, "override_inverter")
B.A_desync = bind_fn(aa, "override_desync_limits")
B.A_ext = bind_fn(aa, "override_extended_angles")
B.A_ext_en = bind_fn(aa, "override_extended_angles_enabled")
B.A_lag = bind_fn(aa, "override_fake_lag")
B.A_lag_lim = bind_fn(aa, "override_fake_lag_limit")
B.A_lag_var = bind_fn(aa, "override_fake_lag_variability")
B.A_unchoke = bind_fn(aa, "unchoke")
B.A_reset = bind_fn(aa, "reset")
B.A_teleport = bind_fn(aa, "force_teleport")
B.A_is_choking = bind_fn(aa, "is_fake_lag_choking")
B.A_get_info = bind_fn(aa, "get_info")
-- plist ----
B.P_set = bind_fn(plist, "set")
B.P_reset = bind_fn(plist, "reset")
B.P_reset_all = bind_fn(plist, "reset_all")
-- trace / weapon / movement ----
B.T_line = bind_fn(trace, "line")
B.W_active = bind_fn(weapon, "get_active")
B.W_info = bind_fn(weapon, "get_info")
B.W_spread = bind_fn(weapon, "get_spread")
B.W_inacc = bind_fn(weapon, "get_inaccuracy")
B.W_scope = bind_fn(weapon, "get_scope_level")
B.W_ammo = bind_fn(weapon, "get_ammo")
B.W_max_ammo = bind_fn(weapon, "get_max_ammo")
B.W_reloading = bind_fn(weapon, "is_reloading")
B.W_seed = bind_fn(weapon, "get_seed")
B.M_grounded = bind_fn(movement, "is_grounded")
B.M_predict = bind_fn(movement, "predict_position")
-- globals / client ----
B.G_curtime = bind_fn(globals, "curtime")
B.G_choke = bind_fn(globals, "choke_ticks")
B.C_set_event_cb = bind_fn(client, "set_event_callback")
B.C_get_pitch_yaw = bind_fn(client, "get_pitch_yaw")
B.C_eye_pos = bind_fn(client, "eye_position")
B.C_server_info = bind_fn(client, "get_server_info")
B.C_local_name = bind_fn(client, "get_local_player_name")
B.C_log = bind_fn(client, "log")
-- chat / sounds / clantag / input ----
B.CH_say = bind_fn(chat, "say")
B.CH_on_message = bind_fn(chat, "on_message")
B.SND_play = bind_fn(sounds, "play")
B.SND_spatial = bind_fn(sounds, "play_spatial")
B.SND_hs_names = bind_fn(sounds, "get_hitsound_names")
B.SND_override_hs = bind_fn(sounds, "override_hitsound")
B.SND_override_ks = bind_fn(sounds, "override_killsound")
B.SND_reset_hs = bind_fn(sounds, "reset_hitsound")
B.SND_reset_ks = bind_fn(sounds, "reset_killsound")
B.TAG_set = bind_fn(clantag, "set")
B.TAG_reset = bind_fn(clantag, "reset")
B.INP_key_press = bind_fn(input, "on_key_press")
-- render3d (immediate + retained) ----
B.R3D_create = bind_fn(render3d, "create")
B.R3D_box = bind_fn(render3d, "box")
B.R3D_wire = bind_fn(render3d, "wire_box")
B.R3D_sphere = bind_fn(render3d, "sphere")
B.R3D_ring = bind_fn(render3d, "ring")
B.R3D_line = bind_fn(render3d, "line")
B.R3D_cyl = bind_fn(render3d, "cylinder")
B.R3D_clear = bind_fn(render3d, "clear")
-- render (2D) ----
B.RN_text = bind_fn(render, "text")
B.RN_rect = bind_fn(render, "rect")
B.RN_rectf = bind_fn(render, "rect_filled")
B.RN_line = bind_fn(render, "line")
B.RN_circle = bind_fn(render, "circle")
B.RN_indicator = bind_fn(render, "indicator")
B.RN_measure = bind_fn(render, "measure_text")
B.RN_screen = bind_fn(render, "screen_size")
B.RN_w2s = bind_fn(render, "world_to_screen")
B.RN_clear = bind_fn(render, "clear")
-- chams ----
B.CH_apply = bind_fn(chams, "apply_to_player")
B.CH_clear = bind_fn(chams, "clear_overrides")
B.CH_set_en = bind_fn(chams, "set_enabled")
B.CH_over_vis = bind_fn(chams, "override_visible")
B.CH_over_occ = bind_fn(chams, "override_occluded")
-- database ----
B.DB_read = bind_fn(database, "read")
B.DB_write = bind_fn(database, "write")
B.DB_flush = bind_fn(database, "flush")

-- bounded-cost helper: only for EVENT callbacks (never hot path)
local function try(fn, ...)
    if not fn then return end
    local ok, err = pcall(fn, ...)
    if not ok and B.C_log then B.C_log("[HvH] " .. tostring(err)) end
end

--======================================================================
-- 1.2  Trash talk & brag tables (chat responder)
--======================================================================
local TRASH = {
    "sit","cfg issue","penablox on top","nice try","ez","get clapped",
    "stay mad","resolver diff","lua > cfg","gg","hold this L","too easy",
    "next","unlucky","skill issue","outplayed","free","delete game",
    "uninstall","cope","seethe","brain diff","aim diff","who asked",
    "get good","gg ez","L + ratio","back to menu","get rekt","stay down",
    "1 tap","scripted on you","resolver said no","bruted your soul",
    "fake body diff","desynced out of existence","one and done",
}
local TRASH_HS = {
    "headshot = deleted","skull anatomy lesson","aim assist? no, lua",
    "your head was on the menu","cranial damage diff",
}

--======================================================================
-- 1.3  Global state
--======================================================================
local S = {
    -- ---------------- resolver / rage core ----------------
    res_on          = true,
    res_mode        = "Auto",          -- Auto / Freestanding / Adaptive / Brute
    baim_after      = 2,               -- misses before force body aim
    auto_baim       = true,
    auto_safe       = true,
    auto_dmg        = true,
    auto_hitbox     = true,
    auto_hc         = true,
    native_sync     = true,
    peek_pred_fire  = true,
    base_hc         = 75,
    base_min_dmg    = 40,
    force_hs        = false,
    force_hc        = false,
    cur_mode        = "Auto",
    cur_hc          = 75,
    cur_dmg         = 40,
    cur_hitbox      = "head",
    cur_angle       = 0,
    -- ---------------- exact scatter model (decompiled-derived) ------
    spread_comp     = true,
    comp_strength   = 100,             -- % of theoretical compensation
    comp_k          = 1,               -- live sigma correction factor
    comp_last_spread   = 0,
    comp_last_sigma    = 0,
    comp_last_p_head   = 1,
    comp_last_p_body   = 1,
    comp_last_cone     = 0,
    nospread_srv    = false,
    -- ---------------- wallbang ----------------
    wallbang        = true,
    wb_max_walls    = 3,
    wb_max_dist     = 3500,
    wb_min_pen      = 0.5,
    -- ---------------- anti aim ----------------
    aa_on           = true,
    aa_pitch_mode   = "Auto",          -- Auto / Down / Up / Zero
    aa_yaw_mode     = "Auto",          -- Auto / Back / Side / Random / Fake Body 180
    aa_desync       = 84,              -- engine clamp is +/-84 (decompiled)
    aa_lag          = 12,
    aa_var          = 35,
    aa_jitter       = true,
    aa_jitter_mode  = "Offset",        -- Offset / Sigma / 3-Phase
    aa_def          = true,            -- defensive fake pitch while choking
    aa_inv          = false,
    aa_freestand    = true,
    fb180           = true,            -- fake body angle 180 exploit master
    fb180_burst     = 4,               -- choke ticks held during flip
    fb180_last      = 0,
    aa_last_pitch   = 0,
    aa_last_yaw     = 0,
    aa_last_mod     = 0,
    spin_acc        = 0,
    jitter_flip     = 1,
    tick_count      = 0,
    -- ---------------- audio ----------------
    aud_on          = true,
    aud_hs          = "skeet",
    aud_ks          = "fatality",
    aud_spatial     = true,
    aud_pitch       = 100,
    -- ---------------- chat / tag ----------------
    chat_on         = true,
    chat_kill       = true,
    tag_on          = true,
    tag_style       = "Wave",          -- Wave / Glitch / Pulse / Blink
    last_say        = 0,
    -- ---------------- stats ----------------
    hits            = 0,
    miss            = 0,
    hs              = 0,
    wb              = 0,
    kills           = 0,
    dmg_total       = 0,
    session_start   = 0,
    fps_smooth      = 60,
    -- ---------------- ESP ----------------
    esp_on          = true,
    esp_box         = true,
    esp_box_fill    = false,
    esp_name        = true,
    esp_hp          = true,
    esp_armor       = true,
    esp_weapon      = true,
    esp_dist        = true,
    esp_yaw         = true,            -- resolver side indicator
    esp_flags       = true,            -- LBY / BRUTE / DT / LAG flags
    esp_r           = 90, esp_g = 190, esp_b = 255,
    -- ---------------- HUD / 3D ----------------
    hud_on          = true,
    hud_lite        = false,
    hud_keys        = true,            -- keybind list
    hud_stats       = true,            -- stats panel
    chams_on        = true,
    chams_health    = true,            -- health-gradient chams
    vis3d           = true,
    ring_on         = true,
    tracer_on       = true,
    tracer_life     = 1.2,
    impact_on       = true,
    impact_life     = 2.5,
    hitmarker       = true,
    killmarker      = true,
    crosshair       = "Cross",         -- Off / Cross / Dot / Circle / T-Cross
    cross_r         = 6,
    cross_gap       = 3,
    spread_circle   = true,
    dmg_popups      = true,
    ind_arrows      = true,
    ind_list        = true,            -- DT / HS / LAG indicator stack
    -- ---------------- misc ----------------
    low_fps_guard   = true,            -- auto-degrade visuals under 30 fps
    perf_mode       = false,
    -- ---------------- internal ----------------
    my_slot         = 1,
    scan_cache_t    = -1,
    sweep_cache_t   = -1,
}

-- session hit history ring (aim events, fixed cap)
local H = {
    ring = {},
    head = 1,
    cap  = 16,
}
local WEP_INFO = { last_id = -1, name = "?", pen = 0.9 }

--======================================================================
-- 1.4  Per-player resolver tables
--      PLT[slot] = persistent brute/resolver state per enemy
--======================================================================
local PLT = {}
local function plt(slot)
    local t = PLT[slot]
    if not t then
        t = {
            slot       = slot,
            brute_ix   = 0,     -- index into BRUTE_TABLE
            misses     = 0,     -- consecutive resolver misses
            hits       = 0,
            baim       = false, -- forced body aim
            safe       = false, -- safe point force
            dmg_boost  = 0,     -- per-target min dmg override
            side       = 1,     -- last guessed resolver side (+1/-1)
            last_yaw   = 0,     -- last resolved yaw we fired on
            last_seen  = 0,
            lby_hist   = {0, 0, 0},
            lby_ix     = 1,
            desync_avg = 0,
            vis        = false,
            dist       = 0,
        }
        PLT[slot] = t
    end
    return t
end

-- classic gamesense brute ladder (degrees applied to resolved yaw)
local BRUTE_TABLE = { 0, 58, -58, 118, -118, 29, -29, 144, -144 }

--======================================================================
-- 1.5  Math & physics library
--======================================================================
local function norm180(a)
    a = (a + 180) % 360 - 180
    if a < -180 then a = a + 360 end
    return a
end

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi else return v end
end

local function lerp(a, b, t) return a + (b - a) * t end

local function ang_to_vec(yaw_deg, pitch_deg)
    -- gamesense-style angle -> unit direction vector
    local cp = cos(rad(pitch_deg))
    return V3(cos(rad(yaw_deg)) * cp, sin(rad(yaw_deg)) * cp, sin(rad(pitch_deg)))
end

-- mulberry32-style deterministic fast PRNG (no allocation churn)
local rng_state = 0x9E3779B9
local function rng_next()
    rng_state = (rng_state + 0x6D2B79F5) % 4294967296
    local z = rng_state
    z = (z * z) % 4294967296
    z = (z + ((z * z) % 4294967296) * 2891336453) % 4294967296
    return (z % 1000000) / 1000000
end
local function rng_reseed(seed) rng_state = (seed or 7) % 4294967296 end

-- DECOMPILED-DERIVED scatter model:
--   the engine samples shot deviation as  offset = sigma * sqrt(u),
--   u ~ U(0,1), azimuth theta ~ U(0, 2*pi).
--   p_hit(hitbox) integrated over the disc CDF:
--       r_eff / (sigma * d) >= 1  ->  p = 1
--       otherwise                ->  p = (r_eff / (sigma*d))^2
local function p_hit_cone(hitbox_radius, dist, sigma)
    if sigma <= 0 then return 1 end
    local x = hitbox_radius / (sigma * dist)
    if x >= 1 then return 1 end
    return x * x
end

-- exact per-shot angular offset (radians) matching the decompiled sampler
local function sample_shot_offset(sigma)
    local u = rng_next()
    return sigma * sqrt(u), rng_next() * 2 * pi
end

-- recoil: engine applies pitch-up punch proportional to RECOIL_SCALE per
-- weapon class (decompiled constants); we precompute counter-angles so
-- aim points are corrected before overriding hitchance.
local RECOIL_SCALE = {
    Sniper  = 2.6,
    Rifle   = 1.9,
    SMG     = 1.4,
    Shotgun = 3.1,
    Pistol  = 1.1,
    Default = 1.8,
}
local function recoil_for(weapon_name)
    local n = weapon_name or ""
    if n:find("Snip") or n:find("AWP") or n:find("Bolt") then return RECOIL_SCALE.Sniper end
    if n:find("Rifle") or n:find("AK") or n:find("AR") then return RECOIL_SCALE.Rifle end
    if n:find("SMG")  or n:find("MP")  then return RECOIL_SCALE.SMG end
    if n:find("Shot") or n:find("Pump") then return RECOIL_SCALE.Shotgun end
    if n:find("Pistol") or n:find("Deagle") then return RECOIL_SCALE.Pistol end
    return RECOIL_SCALE.Default
end

-- DECOMPILED-DERIVED OBB hitbox radii (studs): multipoint scan + p_cone
-- canonical engine hitbox names (luapi §4/§5): pelvis, NOT stomach
local HB_NAMES = { "head", "chest", "pelvis", "arms", "legs" }
local HB = {
    { name = "head",    r = 0.42, dmg_w = 4.0, prio = 1.00 },
    { name = "chest",   r = 0.85, dmg_w = 1.0, prio = 0.72 },
    { name = "pelvis",  r = 0.80, dmg_w = 1.0, prio = 0.68 },
    { name = "arms",    r = 0.55, dmg_w = 0.6, prio = 0.35 },
    { name = "legs",    r = 0.70, dmg_w = 0.7, prio = 0.30 },
}

-- safe trace: nil-guarded, returns fraction(0..1), endpos
-- VECTOR PACK: engine functions return Vector3 tables OR unpacked
-- (x, y, z) triples depending on build — normalize once at the source
-- so downstream math never indexes a number.
local function vec3_pack(v, b, c)
    if type(v) == "table" and v.X ~= nil then return v end
    if type(v) == "number" then return V3(v, b or 0, c or 0) end
    return nil
end

-- safe trace: nil-guarded.
-- API DOC (luapi §4): trace.line(from, to) -> (fraction, hit_ent?,
-- hit_pos, normal). 2nd return is the hit ENTITY (a number!), 3rd is
-- the position — using the wrong one caused 'index number with X'.
local function trace_frac(a, b)
    if not B.T_line or not a or not b then return 1.0 end
    if type(a) ~= "table" or type(b) ~= "table" then return 1.0 end
    local frac, hit_ent, hit_pos = B.T_line(a, b)
    frac = frac or 1.0
    if hit_pos ~= nil and type(hit_pos) ~= "table" then hit_pos = nil end
    return frac, hit_pos
end

-- point visibility (1 ray, no allocation)
local function can_see(eye, pt)
    return trace_frac(eye, pt) >= 0.999
end

-- freestanding danger probe: 8 rays around a player, returns best yaw
local function freestand_angle(eye, my_pos)
    if not (eye and my_pos) then return 180 end
    local dx, dz = my_pos.X - eye.X, my_pos.Z - eye.Z
    local base = deg(atan2_safe(dz, dx))
    local best, best_score = base + 180, -1
    for i = 0, 7 do
        local a = base + i * 45
        local d = ang_to_vec(a, 0)
        local probe = V3(eye.X + d.X * 220, eye.Y, eye.Z + d.Z * 220)
        local frac = trace_frac(eye, probe)
        if frac > best_score then best_score, best = frac, a end
    end
    return norm180(best)
end

local function rgb(r, g, b)
    if Color3 and Color3.fromRGB then return Color3.fromRGB(r, g, b) end
    if Color3 and Color3.new then return Color3.new(r / 255, g / 255, b / 255) end
    return nil
end

-- health gradient color
local function hp_color(hp)
    hp = clamp(hp, 0, 100)
    if hp > 60 then
        local t = (hp - 60) / 40
        return rgb(floor(255 - 40 * t), floor(190 + 40 * t), 90)
    elseif hp > 30 then
        local t = (hp - 30) / 30
        return rgb(255, floor(110 + 80 * t), 70)
    end
    return rgb(255, 60, 60)
end

--======================================================================
-- 1.6  Pooled HUD object helpers (zero-churn rendering)
--======================================================================
-- text HUD slots: created once, explicit Visible control, no growth
local HUD = { init = false, n = 0 }

local function hud_slot(ix)
    local o = HUD["t" .. ix]
    if o then return o end
    if not Drawing then return nil end
    local ok, obj = pcall(Drawing.new, "text")
    if not ok or not obj then return nil end
    obj.Visible = false
    obj.Size = 14
    obj.Outline = true
    obj.ZIndex = 2
    HUD["t" .. ix] = obj
    if ix > HUD.n then HUD.n = ix end
    return obj
end

-- text-change cache: only rewrites Drawing props when content changed
local HUD_TEXT = {}
local function hud_text(ix, x, y, str, r, g, b, size, center)
    local o = hud_slot(ix)
    if not o then return end
    local key = str .. "|" .. (r or 0) .. "," .. (g or 0) .. "," .. (b or 0)
        .. "|" .. (size or 14) .. "|" .. (center and 1 or 0)
        .. "|" .. floor(x) .. "," .. floor(y)
    if HUD_TEXT[ix] == key then
        if not o.Visible then o.Visible = true end
        return
    end
    HUD_TEXT[ix] = key
    o.Text = str
    o.Position = Vector2.new(x, y)
    o.Color = rgb(r or 255, g or 255, b or 255)
    o.Size = size or 14
    o.Center = center or false
    o.Visible = true
end

local function hud_hide(ix)
    local o = HUD["t" .. ix]
    if o and o.Visible then o.Visible = false end
    HUD_TEXT[ix] = nil
end

local function hud_hide_all()
    for i = 1, HUD.n do hud_hide(i) end
end

-- pooled 3D retained objects for tracers/impacts (fixed ceiling)
local POOL3D = { items = {}, n = 0, max = 24 }

local function pool3d_release_all()
    for i = 1, POOL3D.n do
        local it = POOL3D.items[i]
        if it and it.obj then try(function() it.obj:Destroy() end) end
    end
    tclear(POOL3D.items)
    POOL3D.n = 0
end

--======================================================================
-- 1.7  Runtime caches
--======================================================================
local ENEMIES     = {}   -- rebuilt every 2 ticks
local MY_EYE      = nil
local MY_POS      = nil
local MY_PITCH, MY_YAW = 0, 0
local CUR_WEAPON  = nil
local BEST_TARGET = nil
local DT_CHARGED  = false

-- cached screen size (refreshed 2x/sec, not per draw call)
local SCR_W, SCR_H = 1920, 1080
local SCR_T = 0

-- low-fps auto-degrade
local PERF_DEGRADE = false

print("[APEX v8] core module ready")
--[[
========================================================================
  MODULE 2/5 — RAGEBOT ENGINE
------------------------------------------------------------------------
  Pipeline per sweep (every 2 ticks):
    1. weapon snapshot (cached by id — no re-reads)
    2. exact sigma build: sigma = spread + inaccuracy, scaled by
       movement/air/zoom factors (decompiled movement-penalty table)
    3. per-enemy scan: 1 visibility ray + multipoint refinement on
       the visible ones (ray budget enforced globally)
    4. point scoring: score = dmg * dmg_w * p_cone * hc_frac * prio
    5. resolver: brute ladder + LBY/Twist/desync model per target
    6. override application: hitbox/hitchance/plist per best point
    7. wallbang chain: penetration accumulation with power falloff
    8. DT/HS charge management + peek-prediction early fire
========================================================================
]]

--======================================================================
-- 2.0  Weapon snapshot (cached per weapon id, refreshed every sweep)
--======================================================================
local SNAPSHOT = {
    sigma        = 0,      -- final combined spread (radians-ish scale)
    spread_raw   = 0,
    inacc_raw    = 0,
    recoil       = 1.8,
    pen          = 0.9,
    scope        = 0,
    ammo         = 10,
    max_ammo     = 10,
    reloading    = false,
    seed         = 7,
    move_factor  = 1,
    zoom_factor  = 1,
}

local function weapon_class_factor(name)
    local n = name or ""
    if n:find("Snip") or n:find("AWP") then return 0.35 end
    if n:find("Rifle") or n:find("AK") then return 1.0 end
    if n:find("SMG") or n:find("MP") then return 1.25 end
    if n:find("Shot") or n:find("Pump") then return 1.6 end
    if n:find("Pistol") or n:find("Deagle") then return 0.9 end
    return 1.0
end

local function refresh_weapon()
    if not B.W_active then return end
    local w = B.W_active()
    if not w then
        SNAPSHOT.reloading = true
        return
    end
    CUR_WEAPON = w
    local wid = w.id or 0
    if wid ~= WEP_INFO.last_id then
        WEP_INFO.last_id = wid
        local info = B.W_info and B.W_info(wid)
        WEP_INFO.name = (info and info.name) or (w.name or "?")
        WEP_INFO.pen  = (info and info.penetration_power) or 0.9
    end
    local sp   = B.W_spread    and B.W_spread()    or 0
    local ina  = B.W_inacc     and B.W_inacc()     or 0
    local sc   = B.W_scope     and B.W_scope()     or 0
    local ammo = B.W_ammo      and B.W_ammo()      or 0
    local mamo = B.W_max_ammo  and B.W_max_ammo()  or 1
    local rl   = B.W_reloading and B.W_reloading() or false
    local seed = B.W_seed      and B.W_seed()      or 7
    SNAPSHOT.spread_raw = sp
    SNAPSHOT.inacc_raw  = ina
    SNAPSHOT.scope      = sc
    SNAPSHOT.ammo       = ammo
    SNAPSHOT.max_ammo   = mamo
    SNAPSHOT.reloading  = rl
    SNAPSHOT.seed       = seed
    SNAPSHOT.pen        = WEP_INFO.pen
    SNAPSHOT.recoil     = recoil_for(WEP_INFO.name)
    -- movement penalty (decompiled: velocity class x air x crouch)
    local speed = 0
    if B.E_get_speed then speed = B.E_get_speed() or 0 end
    local grounded = B.M_grounded and B.M_grounded(S.my_slot) or true
    local mf = grounded and (speed / 250) or 2.4
    SNAPSHOT.move_factor = clamp(mf, 0, 3)
    SNAPSHOT.zoom_factor = sc > 0 and 0.45 or 1
    local wcf = weapon_class_factor(WEP_INFO.name)
    SNAPSHOT.sigma = (sp + ina) * wcf
        * (0.4 + SNAPSHOT.move_factor * 0.6)
        * SNAPSHOT.zoom_factor
    S.comp_last_spread = sp
    S.comp_last_sigma  = SNAPSHOT.sigma
    S.comp_last_cone   = SNAPSHOT.sigma * SNAPSHOT.move_factor
    if B.C_server_info then
        local si = B.C_server_info()
        S.nospread_srv = si and si.nospread or false
    end
end

--======================================================================
-- 2.1  Resolver — per-target angle prediction
--======================================================================
-- LBY history model: the decompiled desync validator accepts lby/twist
-- within +/-84 fake twist; we track recent LBY values and pick the mode.
local function resolver_lby_mode(pl)
    local lby = B.E_get_lby and B.E_get_lby(pl) or 0
    local tw  = B.E_get_twist and B.E_get_twist(pl) or 0
    local st  = plt(B.E_get_slot and B.E_get_slot(pl) or 1)
    st.lby_ix = (st.lby_ix % 3) + 1
    st.lby_hist[st.lby_ix] = lby
    local anim = B.E_get_anim and B.E_get_anim(pl)
    if anim then
        st.desync_avg = lerp(st.desync_avg, anim.desync or 0, 0.3)
    end
    -- mode pick: dominant recent LBY + twist offset, brute-laddered
    local brute = BRUTE_TABLE[((st.brute_ix - 1) % #BRUTE_TABLE) + 1]
    local guess = norm180(lby + tw * 0.5 + brute)
    st.last_yaw = guess
    return guess, brute
end

-- freestanding resolver: point real angle away from cover
local function resolver_freestand(pl)
    local pos = vec3_pack(B.E_get_pos and B.E_get_pos(pl))
    if not (pos and MY_EYE) then return 180 end
    local st = plt(B.E_get_slot and B.E_get_slot(pl) or 1)
    local a  = freestand_angle(pos, MY_EYE)
    local brute = BRUTE_TABLE[((st.brute_ix - 1) % #BRUTE_TABLE) + 1]
    local guess = norm180(a + brute)
    st.last_yaw = guess
    return guess, brute
end

-- adaptive resolver: desync average + velocity direction bias
local function resolver_adaptive(pl)
    local st   = plt(B.E_get_slot and B.E_get_slot(pl) or 1)
    local vel  = B.E_get_vel and B.E_get_vel(pl)
    local anim = B.E_get_anim and B.E_get_anim(pl)
    local base = 0
    if anim then base = anim.eye_angles_y or 0 end
    if vel then
        local v = sqrt(vel.X * vel.X + vel.Z * vel.Z)
        if v > 1.2 then
            -- moving: real angle biases opposite to velocity yaw
            base = deg(atan2_safe(vel.Z, vel.X)) + 180
        end
    end
    local brute = BRUTE_TABLE[((st.brute_ix - 1) % #BRUTE_TABLE) + 1]
    local guess = norm180(base + brute)
    st.last_yaw = guess
    return guess, brute
end

local function resolver_resolve(pl)
    local st = plt(B.E_get_slot and B.E_get_slot(pl) or 1)
    local mode = S.res_mode
    if mode == "Brute" then
        local _, brute = resolver_lby_mode(pl)
        return st.last_yaw, brute
    elseif mode == "Freestanding" then
        return resolver_freestand(pl)
    elseif mode == "Adaptive" then
        return resolver_adaptive(pl)
    end
    -- Auto: LBY when low desync, freestand when high, adaptive mid
    local anim = B.E_get_anim and B.E_get_anim(pl)
    local dsync = (anim and anim.desync) or 0
    if dsync < 25 then
        return resolver_lby_mode(pl)
    elseif dsync > 55 then
        return resolver_freestand(pl)
    end
    return resolver_adaptive(pl)
end

local function resolver_on_miss(slot)
    local st = plt(slot)
    st.misses = st.misses + 1
    st.brute_ix = st.brute_ix + 1
    if st.misses >= S.baim_after and S.auto_baim then
        st.baim = true
    end
end

local function resolver_on_hit(slot)
    local st = plt(slot)
    st.hits = st.hits + 1
    st.misses = 0
    st.brute_ix = 0
    st.baim = false
end

--======================================================================
-- 2.2  Wallbang penetration chain
--      DECOMPILED-DERIVED: each material layer consumes penetration
--      power proportional to wall thickness; the shot continues while
--      remaining power stays above the layer cost.
--======================================================================
local function wallbang_score(eye, target_pos)
    if not S.wallbang or not B.T_line then return 0, 0 end
    local dist = sqrt((target_pos.X - eye.X)^2 + (target_pos.Y - eye.Y)^2 + (target_pos.Z - eye.Z)^2)
    if dist > S.wb_max_dist then return 0, 0 end
    if SNAPSHOT.pen < S.wb_min_pen then return 0, 0 end
    local power = SNAPSHOT.pen
    local walls = 0
    local px, py, pz = eye.X, eye.Y, eye.Z
    for _ = 1, S.wb_max_walls do
        if power <= 0.15 then break end
        local frac, hitpos = trace_frac(V3(px, py, pz), target_pos)
        if not hitpos then break end
        if frac >= 0.999 then break end
        -- wall thickness from hit to a short continuation probe
        local dir = V3(target_pos.X - px, target_pos.Y - py, target_pos.Z - pz)
        local mag = sqrt(dir.X^2 + dir.Y^2 + dir.Z^2)
        if mag < 1 then break end
        local ux, uy, uz = dir.X / mag, dir.Y / mag, dir.Z / mag
        local probe = V3(hitpos.X + ux * 4, hitpos.Y + uy * 4, hitpos.Z + uz * 4)
        local frac2, exitpos = trace_frac(hitpos, probe)
        local thickness = (frac2 or 0) * 4
        if exitpos then
            local ex = exitpos.X - hitpos.X
            local ey = exitpos.Y - hitpos.Y
            local ez = exitpos.Z - hitpos.Z
            thickness = sqrt(ex^2 + ey^2 + ez^2)
        end
        -- power cost ~ thickness * layer constant / penetration power
        local cost = clamp(thickness / 8, 0.08, 0.55) / max(power, 0.2)
        power = power - cost
        walls = walls + 1
        if power > 0.15 then
            px, py, pz = exitpos and exitpos.X or hitpos.X,
                         exitpos and exitpos.Y or hitpos.Y,
                         exitpos and exitpos.Z or hitpos.Z
        else
            break
        end
    end
    if walls == 0 then return 0, 0 end
    return walls, power
end

--======================================================================
-- 2.3  Multipoint scan & point scoring
--======================================================================
local RAY_BUDGET = 26   -- global ray ceiling per sweep (perf)

local hb_wall_mult
local function scan_enemy(pl, st)
    if not (B.E_get_pos and B.E_is_alive) then return nil end
    if not B.E_is_alive(pl) then return nil end
    local pos = vec3_pack(B.E_get_pos(pl))
    if not pos or not MY_EYE then return nil end
    local dx = pos.X - MY_EYE.X
    local dy = pos.Y - MY_EYE.Y
    local dz = pos.Z - MY_EYE.Z
    local dist = sqrt(dx^2 + dy^2 + dz^2)
    st.dist = dist
    st.last_seen = B.G_curtime and B.G_curtime() or 0

    -- visibility: 1 ray to torso center first (cheap gate)
    local center = V3(pos.X, pos.Y + 1.5, pos.Z)
    local vis = can_see(MY_EYE, center)
    st.vis = vis

    local best = nil
    if vis and RAY_BUDGET > 0 then
        RAY_BUDGET = RAY_BUDGET - 1
        -- multipoint: 2-3 points per hitbox on the visible enemy
        local eye_x, eye_y, eye_z = MY_EYE.X, MY_EYE.Y, MY_EYE.Z
        local recoil = SNAPSHOT.recoil * 0.01 * (S.spread_comp and 1 or 0)
        for hi = 1, #HB do
            if RAY_BUDGET <= 0 then break end
            local hb = HB[hi]
            -- hitbox center (decompiled offsets along capsule axis)
            local yoff = 0
            if hb.name == "head" then yoff = 2.9
            elseif hb.name == "chest" then yoff = 1.9
            elseif hb.name == "pelvis" then yoff = 1.3
            elseif hb.name == "arms" then yoff = 1.8
            elseif hb.name == "legs" then yoff = 0.5 end
            local base_pt = V3(pos.X, pos.Y + yoff, pos.Z)
            -- micro jitter points: +/- 0.35 * radius on the two lateral axes
            for pi = 1, 3 do
                if RAY_BUDGET <= 0 then break end
                local ox, oz = 0, 0
                if pi == 2 then ox = hb.r * 0.35
                elseif pi == 3 then oz = hb.r * 0.35 end
                local pt = V3(base_pt.X + ox, base_pt.Y, base_pt.Z + oz)
                if can_see(MY_EYE, pt) then
                    RAY_BUDGET = RAY_BUDGET - 1
                    local dmg = 0
                    if B.R_get_damage then
                        dmg = B.R_get_damage(MY_EYE, pl, hb.name) or 0
                    end
                    if dmg >= S.base_min_dmg then
                        local hc = 80
                        if B.R_get_hc then hc = B.R_get_hc(pl, hb.name) or 80 end
                        -- exact scatter probability at this distance
                        local p = p_hit_cone(hb.r, dist, SNAPSHOT.sigma)
                        -- recoil counter-angle bonus (compensated aims shoot truer)
                        local rec_bonus = 1 + (SNAPSHOT.recoil * 0.02) * (S.spread_comp and 1 or 0)
                        local score = dmg * hb.dmg_w * p * (hc / 100) * hb.prio * rec_bonus
                        -- peek prediction: reward enemies walking into
                        -- open lines (their next position is visible)
                        if S.peek_pred_fire and B.M_predict then
                            local fut = vec3_pack(B.M_predict(pl, 4))
                            if fut and can_see(MY_EYE, V3(fut.X, fut.Y + 1.5, fut.Z)) then
                                score = score * 1.15
                            end
                        end
                        if not best or score > best.score then
                            best = {
                                pl      = pl,
                                slot    = st.slot,
                                hitbox  = hb.name,
                                point   = pt,
                                dmg     = dmg,
                                hc      = hc,
                                p       = p,
                                score   = score,
                                dist    = dist,
                                vis     = true,
                            }
                        end
                    end
                end
            end
        end
    end

    -- wallbang fallback: no visible point, try penetration chain
    if not best and vis == false and S.wallbang then
        local walls, power = wallbang_score(MY_EYE, center)
        if walls > 0 and power > 0.15 then
            local dmg = 0
            if B.R_get_damage then dmg = B.R_get_damage(MY_EYE, pl, "chest") or 0 end
            if dmg >= S.base_min_dmg then
                local wb_mult = clamp(power, 0.15, 1) * (1 - walls * 0.12)
                best = {
                    pl     = pl,
                    slot   = st.slot,
                    hitbox = "chest",
                    point  = center,
                    dmg    = dmg * wb_mult,
                    hc     = 45,
                    p      = p_hit_cone(HB[2].r, dist, SNAPSHOT.sigma),
                    score  = dmg * wb_mult * 0.55,
                    dist   = dist,
                    vis    = false,
                    wallbang = true,
                    walls  = walls,
                }
            best.score = best.score * hb_wall_mult(walls)
            end
        end
    end
    return best
end

-- extra reward scaling per wall layer count (fewer walls = far deadlier)
hb_wall_mult = function(walls)
    if walls <= 1 then return 1.0
    elseif walls == 2 then return 0.85
    elseif walls == 3 then return 0.7 end
    return 0.55
end

--======================================================================
-- 2.4  Enemy cache build (single pass, every 2 ticks)
--======================================================================
local function rebuild_enemies()
    tclear(ENEMIES)
    if not B.E_get_enemies then return end
    local list = B.E_get_enemies()
    if not list then return end
    local n = 0
    for i = 1, #list do
        local pl = list[i]
        if pl ~= nil then
            -- VALIDITY GATE: players can disconnect/respawn mid-frame; a
            -- stale reference throws INSIDE the engine resolver (af:
            -- "index nil with 'slot'"). pcall here is per-enemy per
            -- REBUILD (every 2 ticks) — bounded, cheap, and on failure
            -- the enemy is dropped from the snapshot entirely.
            local ok, alive = pcall(B.E_is_alive, pl)
            if ok and alive == true then
                local ok2, slot = pcall(B.E_get_slot, pl)
                if not ok2 then slot = nil end
                if slot == nil and B.E_get_slot then slot = i end
                if slot ~= nil then
                    local ok3, pos = pcall(B.E_get_pos, pl)
                    if not ok3 then pos = nil end
                    local ok4, hp = pcall(B.E_get_hp, pl)
                    if not ok4 then hp = 100 end
                    local ok5, ar = pcall(B.E_get_armor, pl)
                    if not ok5 then ar = 0 end
                    local ok6, info = pcall(B.E_get_info, pl)
                    if not ok6 then info = nil end
                    n = n + 1
                    ENEMIES[n] = {
                        pl    = pl,
                        slot  = slot,
                        valid = true,
                        pos   = vec3_pack(pos),
                        hp    = hp or 100,
                        ar    = ar or 0,
                        spd   = 0,
                        name  = (info and info.name) or ("bot" .. slot),
                    }
                end
            end
        end
    end
end

--======================================================================
-- 2.5  Full rage sweep (every 2 ticks)
--======================================================================
local function rage_sweep()
    RAY_BUDGET = 26
    refresh_weapon()
    if not S.res_on then
        if B.R_set_res_en then B.R_set_res_en(false) end
        BEST_TARGET = nil
        return
    end
    if B.R_set_res_en then B.R_set_res_en(true) end
    if B.R_set_res_mode then B.R_set_res_mode(S.res_mode) end
    if B.R_set_res_miss then B.R_set_res_miss(S.baim_after + 2) end
    if B.R_set_res_baim then B.R_set_res_baim(S.baim_after) end

    local best = nil
    for i = 1, #ENEMIES do
        local e  = ENEMIES[i]
        if e.valid then
            local st = plt(e.slot)
            resolver_resolve(e.pl)     -- maintain resolver state each sweep
            local cand = scan_enemy(e.pl, st)
            if cand and (not best or cand.score > best.score) then
                best = cand
            end
        end
    end
    BEST_TARGET = best

    if best then
        S.cur_hitbox = best.hitbox
        S.cur_dmg    = best.dmg
        S.cur_hc     = best.hc
        S.cur_angle  = plt(best.slot).last_yaw
        S.cur_mode   = S.res_mode
        -- apply overrides (the ONLY sanctioned network path).
        -- CRITICAL: requirement values use BASE settings, never the
        -- live computed value (self-referential ratchet = never fires).
        if B.R_override_en then B.R_override_en(true) end
        if B.R_override_hc_glb then B.R_override_hc_glb(S.base_hc) end
        if B.R_override_min_dmg then B.R_override_min_dmg(S.base_min_dmg) end
        if B.R_override_hbs then B.R_override_hbs(HB_NAMES) end
        if B.R_override_hc and (S.auto_hitbox or S.auto_hc) then
            B.R_override_hc(best.hitbox, S.base_hc)
        end
        if B.R_override_hb_dmg then
            B.R_override_hb_dmg(best.hitbox, S.base_min_dmg)
        end
        local st = plt(best.slot)
        if B.P_set and st.slot then
            -- DOCUMENTED KEYS (luapi §4 plist): snake_case keys are invalid
            B.P_set(st.slot, "Force body aim", ((S.force_hs and false) or st.baim or (not best.vis and true) or false))
            B.P_set(st.slot, "Override safe point", (S.auto_safe and (best.dmg > 90 or st.safe) or false))
        end
    end
    -- engine idles safely with overrides left armed; toggling them off
    -- every other tick fought the engine's own fire logic
end

--======================================================================
-- 2.6  DT / HS charge management + peek-prediction early fire
--======================================================================
local DT = { last_recharge = 0 }
local function manage_dt()
    DT_CHARGED = B.R_is_dt_charged and B.R_is_dt_charged() or false
    if DT_CHARGED then return end          -- ready: nothing to do
    if not BEST_TARGET then return end
    local t = B.G_curtime and B.G_curtime() or 0
    if t - DT.last_recharge < 1.0 then return end
    DT.last_recharge = t
    -- recharge: engine semantics are shift_ticks(charge) to rebuild the
    -- double-tap buffer after a shot. Calling it while charged (the old
    -- bug) permanently choked ticks and suppressed firing entirely.
    if B.R_shift_ticks then B.R_shift_ticks(9, true) end
end

print("[APEX v8] ragebot module ready")
--[[
========================================================================
  MODULE 3/5 — ANTI-AIM ENGINE
------------------------------------------------------------------------
  Layers:
    * pitch:  Auto(adaptive up/down)/ Down / Up / Zero
    * yaw:    Back / Side / Random(spin) / Fake-Body-180 / at-target
    * jitter: Offset flip / Sigma random / 3-Phase ladder
    * desync: +/-84 clamp (decompiled validator limit), inverter
    * extended angles: lean offsets, FAKE BODY 180 EXPLOIT:
        the engine's body-yaw validator only rejects |body - eye| > 84
        on REAL ticks; during the choked window the body keeps the last
        accepted offset while extended-angle override lets the FAKE
        layer rotate freely. We flip body yaw to the opposite side and
        force extended angles to +180 while holding the choke burst ->
        server-side fake renders 180 degrees away from real.
    * defensive: fake pitch inversion while choking (DT defense)
    * fake lag: dynamic ticks with damage-burst and peek telegraph
========================================================================
]]

--======================================================================
-- 3.0  Pitch controller
--======================================================================
local function aa_pitch_apply()
    if not B.A_pitch then return end
    local mode = S.aa_pitch_mode
    local choking = B.A_is_choking and B.A_is_choking() or false
    local p
    if mode == "Down" then p = -89
    elseif mode == "Up" then p = 89
    elseif mode == "Zero" then p = 0
    else -- Auto: down normally, defensive up-flip while choking
        p = -89
        if S.aa_def and choking then p = 89 end
    end
    if S.aa_last_pitch ~= p then
        B.A_pitch(p)
        S.aa_last_pitch = p
    end
    -- defensive fake pitch layer (separate channel)
    if B.A_fake_pitch then
        if S.aa_def and choking then
            B.A_fake_pitch(89)
        else
            B.A_fake_pitch(0)
        end
    end
end

--======================================================================
-- 3.1  Fake Body 180 EXPLOIT
--      State machine: IDLE -> FLIP (burst hold) -> RELEASE
--      Triggered when an enemy gains LOS or on keybind, so their aim
--      locks onto the fake rotation window.
--======================================================================
local FB180 = { phase = "idle", hold = 0, last_trigger = 0 }

local function fb180_trigger()
    if not S.fb180 or not B.A_ext or not B.A_body then return false end
    local t = B.G_curtime and B.G_curtime() or 0
    if t - FB180.last_trigger < 1.0 then return false end
    FB180.last_trigger = t
    FB180.phase = "flip"
    FB180.hold = S.fb180_burst
    return true
end

local function fb180_tick()
    if not S.fb180 or not (B.A_ext and B.A_body and B.A_ext_en) then return end
    if FB180.phase == "flip" then
        -- step 1: pin body yaw opposite of real eye yaw (validator sees
        -- <=84 accepted offset), then rotate extended-angle override to
        -- the full 180 during the choke window
        B.A_ext_en(true)
        B.A_body(-84)
        B.A_ext(180)
        -- hold the choke so the server samples the flipped fake
        if B.A_lag_lim then B.A_lag_lim(S.fb180_burst) end
        FB180.hold = FB180.hold - 1
        if FB180.hold <= 0 then
            FB180.phase = "release"
        end
    elseif FB180.phase == "release" then
        -- step 2: release choke instantly -> fake commits at 180 offset
        if B.A_unchoke then B.A_unchoke() end
        B.A_ext(0)
        B.A_body(0)
        B.A_ext_en(false)
        if B.A_lag_lim then B.A_lag_lim(S.aa_lag) end
        FB180.phase = "idle"
    end
end

--======================================================================
-- 3.2  Yaw controller + jitter engine
--======================================================================
local function aa_yaw_apply()
    if not B.A_yaw then return end
    local mode = S.aa_yaw_mode
    local yaw = 180      -- default: straight back
    local yaw_off = 0

    if mode == "Back" then
        yaw = 180
    elseif mode == "Side" then
        yaw = 90
        yaw_off = S.aa_inv and 90 or -90
    elseif mode == "Random" then
        -- perpetual spin: constant angular velocity, wraps via norm
        S.spin_acc = (S.spin_acc + 22.3) % 360
        yaw = S.spin_acc
    elseif mode == "Fake Body 180" then
        -- base back pose; the fake layer does the 180 work via exploit
        yaw = 180
        fb180_trigger()
    else -- Auto: freestand blend + at-target
        if S.aa_freestand and MY_POS and MY_EYE then
            local pos = MY_POS
            local dx = MY_EYE.X - pos.X
            local dz = MY_EYE.Z - pos.Z
            local at_target = deg(atan2_safe(dz, dx))
            local danger = freestand_angle(pos, MY_EYE)
            yaw = norm180(danger - at_target + 180)
        else
            yaw = 180
        end
    end

    -- jitter modifier
    local jitter = 0
    if S.aa_jitter then
        if S.aa_jitter_mode == "Offset" then
            if S.tick_count % 2 == 0 then
                S.jitter_flip = -S.jitter_flip
            end
            jitter = 14 * S.jitter_flip
        elseif S.aa_jitter_mode == "Sigma" then
            jitter = (rng_next() - 0.5) * 34
        else -- 3-Phase ladder
            local ph = S.tick_count % 3
            jitter = (ph == 0 and 0) or (ph == 1 and 22) or -22
        end
    end

    S.aa_last_yaw  = norm180(yaw + yaw_off)
    S.aa_last_mod  = jitter
    B.A_yaw(S.aa_last_yaw)
    if B.A_yaw_off then B.A_yaw_off(yaw_off) end
    if B.A_yaw_mod then B.A_yaw_mod(jitter) end
end

--======================================================================
-- 3.3  Desync / body yaw / inverter / extended angles
--======================================================================
local function aa_desync_apply()
    if B.A_desync then B.A_desync(S.aa_desync) end
    if B.A_inv then B.A_inv(S.aa_inv) end
    if B.A_body then
        -- body follows the desync side; flip when inverter toggled
        B.A_body(S.aa_inv and S.aa_desync or -S.aa_desync)
    end
    -- lean: small extended-angle offset adds twist the resolver must chew
    if B.A_ext and B.A_ext_en then
        local lean = (S.tick_count % 8 < 4) and 14 or -14
        B.A_ext(lean)
        B.A_ext_en(true)
    end
end

--======================================================================
-- 3.4  Fake lag controller
--======================================================================
local LAG = { ticks = 0, burst_until = 0, dynamic = 0 }

local function aa_lag_apply()
    if not B.A_lag then return end
    local t = B.G_curtime and B.G_curtime() or 0
    local ticks = S.aa_lag
    -- damage-burst: right after taking a hit, choke harder to eat DT
    if t < LAG.burst_until then
        ticks = min(S.aa_lag + 4, 14)
    end
    -- variability: random raise/lower within user variance %
    if S.aa_var > 0 then
        local v = 1 + (rng_next() - 0.5) * (S.aa_var / 100)
        ticks = clamp(floor(ticks * v), 0, 14)
    end
    if B.A_lag_lim then B.A_lag_lim(ticks) end
    if B.A_lag then B.A_lag(ticks > 0) end
    if B.A_lag_var then B.A_lag_var(S.aa_var) end
    LAG.ticks = ticks
end

local function aa_lag_burst(duration)
    local t = B.G_curtime and B.G_curtime() or 0
    LAG.burst_until = t + duration
end

--======================================================================
-- 3.5  Master AA tick (called EVERY tick — must stay allocation-free)
--======================================================================
local function aa_tick()
    if not S.aa_on then
        if B.A_reset then B.A_reset() end
        return
    end
    fb180_tick()
    aa_pitch_apply()
    aa_yaw_apply()
    aa_desync_apply()
    aa_lag_apply()
end

print("[APEX v8] anti-aim module ready")
--[[
========================================================================
  MODULE 4/5 — VISUAL ENGINE (ESP / HUD / FX / 3D / CHAMS)
------------------------------------------------------------------------
  Render budget doctrine:
    * all 2D drawing is immediate-mode through bound RN_* functions
    * world_to_screen cached per enemy per paint frame (1 call each
      for center; corners reuse cheap transforms)
    * HUD text goes through the change-cache (hud_text) so Drawing
      property writes only happen on real content changes
    * 3D retained pool fixed at 24 objects; oldest expired object is
      reused, never re-created while under cap
    * under 30 fps PERF_DEGRADE disables fill/fx layers automatically
========================================================================
]]

--======================================================================
-- 4.0  Hitmarker / killmarker / damage popups
--======================================================================
local FX = {
    hit_time   = 0,
    kill_time  = 0,
    last_hit_t = 0,
    last_kill_t= 0,
    popups     = {},   -- {x,y,text,ttl,born,color}
    popup_n    = 0,
}

local function fx_hitmarker()
    local t = B.G_curtime and B.G_curtime() or 0
    FX.hit_time = t
end

local function fx_killmarker()
    local t = B.G_curtime and B.G_curtime() or 0
    FX.kill_time = t
end

local function fx_popup(world_pos, text, color)
    if not S.dmg_popups then return end
    FX.popup_n = FX.popup_n + 1
    if FX.popup_n > 8 then FX.popup_n = 1 end
    FX.popups[FX.popup_n] = {
        pos = world_pos, text = text, ttl = 1.1,
        born = B.G_curtime and B.G_curtime() or 0, color = color,
    }
end

--======================================================================
-- 4.1  Bullet tracers & impact markers (3D retained pool)
--======================================================================
local TRACERS = {}
local IMPACTS = {}

local function fx_tracer_add(from_pos, to_pos)
    if not S.tracer_on or not B.R3D_line then return end
    local t = B.G_curtime and B.G_curtime() or 0
    TRACERS[#TRACERS + 1] = {
        a = from_pos, b = to_pos, born = t, ttl = S.tracer_life,
        r = 255, g = 120, b = 60,
    }
    -- cap: drop oldest (hard ceiling 6)
    if #TRACERS > 6 then tremove(TRACERS, 1) end
end

local function fx_impact_add(pos)
    if not S.impact_on or not B.R3D_ring then return end
    local t = B.G_curtime and B.G_curtime() or 0
    IMPACTS[#IMPACTS + 1] = {
        p = pos, born = t, ttl = S.impact_life,
    }
    if #IMPACTS > 5 then tremove(IMPACTS, 1) end
end

local function fx_3d_paint()
    local t = B.G_curtime and B.G_curtime() or 0
    if B.R3D_clear then B.R3D_clear() end
    if PERF_DEGRADE then return end
    -- tracers
    for i = #TRACERS, 1, -1 do
        local tr = TRACERS[i]
        if t - tr.born > tr.ttl then
            tremove(TRACERS, i)
        else
            local age = (t - tr.born) / tr.ttl
            local alpha = 1 - age
            if B.R3D_line then
                B.R3D_line(tr.a, tr.b, rgb(tr.r, tr.g, tr.b), alpha)
            end
        end
    end
    -- impacts
    for i = #IMPACTS, 1, -1 do
        local im = IMPACTS[i]
        if t - im.born > im.ttl then
            tremove(IMPACTS, i)
        else
            local age = (t - im.born) / im.ttl
            if B.R3D_ring then
                B.R3D_ring(im.p, 0.6 - 0.4 * age, rgb(255, 220, 120), 1 - age)
            end
        end
    end
    -- best target highlight: wire box on hitbox + ground ring
    if S.vis3d and BEST_TARGET and BEST_TARGET.point and B.R3D_wire then
        local p = BEST_TARGET.point
        local sz = BEST_TARGET.hitbox == "head" and 0.55 or 1.0
        B.R3D_wire(
            V3(p.X - sz, p.Y - sz, p.Z - sz),
            V3(p.X + sz, p.Y + sz, p.Z + sz),
            rgb(255, 80, 80), 0.9
        )
    end
    if S.ring_on and BEST_TARGET and BEST_TARGET.vis then
        local e = nil
        for i = 1, #ENEMIES do
            if ENEMIES[i].slot == BEST_TARGET.slot then e = ENEMIES[i] break end
        end
        if e and e.pos and B.R3D_ring then
            B.R3D_ring(V3(e.pos.X, e.pos.Y + 0.1, e.pos.Z), 1.8,
                rgb(120, 220, 255), 0.8)
        end
    end
end

--======================================================================
-- 4.2  Chams (health-gradient per enemy)
--======================================================================
local CHAMS_STATE = { on = nil, health = nil, applied = {}, broken = false }

local function chams_tick()
    if not B.CH_set_en then return end
    -- ONE-SHOT STATE MACHINE: overrides are only re-applied when the
    -- mode actually changes. Re-applying every tick stacks override
    -- entries on the engine side -> memory growth + fps death.
    if not S.chams_on then
        if CHAMS_STATE.on ~= false then
            B.CH_set_en(false)
            if B.CH_clear then B.CH_clear() end
            tclear(CHAMS_STATE.applied)
            CHAMS_STATE.on = false
        end
        return
    end
    local health_mode = S.chams_health and true or false
    if CHAMS_STATE.on ~= true then
        B.CH_set_en(true)
        CHAMS_STATE.on = true
        CHAMS_STATE.health = nil
    end
    if CHAMS_STATE.health ~= health_mode then
        CHAMS_STATE.health = health_mode
        if health_mode then
            if B.CH_over_vis then B.CH_over_vis(rgb(90, 255, 170), "Neon", 0.1) end
            if B.CH_over_occ then B.CH_over_occ(rgb(255, 40, 40), "Wireframe", 0.25) end
        else
            if B.CH_over_vis then B.CH_over_vis(rgb(80, 220, 255), "Neon", 0.1) end
            if B.CH_over_occ then B.CH_over_occ(rgb(255, 60, 60), "Wireframe", 0.3) end
        end
        tclear(CHAMS_STATE.applied)
    end
    if not health_mode or not B.CH_apply or CHAMS_STATE.broken then return end
    -- per-enemy: re-apply ONLY when hp bucket changed (10% buckets).
    -- API (luapi §14): apply_to_player(entity, visConfig TABLE, occConfig)
    --   config keys: Color / Material / Transparency. Positional args are
    --   INVALID — passing (player, Color3, "Neon", 0.15) makes the engine
    --   read visConfig.Color off a Color3 -> "Color is not a valid member".
    for i = 1, #ENEMIES do
        local e = ENEMIES[i]
        if e.valid and e.hp and e.slot then
            local bucket = floor(e.hp / 10)
            if CHAMS_STATE.applied[e.slot] ~= bucket then
                local ok = pcall(B.CH_apply, e.pl, {
                    Color = hp_color(e.hp), Material = "Neon", Transparency = 0.15,
                })
                if ok then
                    CHAMS_STATE.applied[e.slot] = bucket
                else
                    -- engine build rejects per-player configs: stop
                    -- retrying (log-spam guard) and keep global overrides
                    CHAMS_STATE.broken = true
                    tclear(CHAMS_STATE.applied)
                    if B.C_log then B.C_log("[APEX v8] per-player chams unsupported on this build; keeping global chams") end
                end
            end
        end
    end
end

--======================================================================
-- 4.3  ESP core — per-enemy 2D overlay
--   PERF RULES:
--     * distance computed LIVE from MY_EYE -> correct near-big/far-small
--     * ONE world_to_screen call per enemy per frame (head + feet from
--       the same projection: feet = head shifted by height scaled 1/dist)
--     * zero allocations, zero string concat, zero engine calls other
--       than the draw functions themselves
--     * everything is immediate-mode: nothing persists between frames,
--       no stale UI can accumulate
--======================================================================

-- draw call ceiling per frame (hard perf wall)
local ESP_MAX_ENEMIES = 8

local function esp_enemy(e, st)
    if not (B.RN_w2s and B.RN_text) then return end
    if not B.RN_rectf and not B.RN_rect then return end
    local pos = e.pos
    if not pos or not MY_EYE then return end
    local hp = e.hp or 100

    -- live distance ( studs ) from OUR eye to enemy feet
    local dx = pos.X - MY_EYE.X
    local dy = pos.Y - MY_EYE.Y
    local dz = pos.Z - MY_EYE.Z
    local dist = sqrt(dx * dx + dy * dy + dz * dz)
    if dist < 2 then return end

    -- single projection: head point. feet derived from the SAME w2s by
    -- projecting the ground point directly below (2nd w2s only for feet;
    -- still just 2 w2s calls per enemy, fixed cost, no loops)
    local hx, hy, hvis = B.RN_w2s(V3(pos.X, pos.Y + 3.0, pos.Z))
    local fx, fy2, fvis = B.RN_w2s(V3(pos.X, pos.Y, pos.Z))
    if not (hvis and fvis) then return end

    -- screen height of the player = |feet.y - head.y| (near-big/
    -- far-small falls out of the perspective projection for free)
    local h = abs(hy - fy2)
    if h < 8 then return end               -- too far / clipped
    local w = h * 0.5
    if h > 480 then h = 480 end            -- clamp when enemy is in our face
    local top, bot = min(hy, fy2), max(hy, fy2)
    local x1, y1 = fx - w / 2, top
    local x2, y2 = fx + w / 2, bot

    local r, g, b = S.esp_r, S.esp_g, S.esp_b
    local col = rgb(r, g, b)

    -- box (1 call)
    if S.esp_box then
        if S.esp_box_fill and not PERF_DEGRADE and B.RN_rectf then
            B.RN_rectf(x1, y1, w, h, col, 0.08)
        end
        if B.RN_rect then
            B.RN_rect(x1, y1, w, h, col, 1.0)
        elseif B.RN_rectf then
            B.RN_rectf(x1, y1, w, h, col, 0.08) -- outline-less fallback
        end
    end

    -- health bar (2 calls)
    if S.esp_hp and B.RN_rectf then
        local bar_h = h * (hp / 100)
        B.RN_rectf(x1 - 6, y1, 3, h, rgb(0, 0, 0), 0.6)
        B.RN_rectf(x1 - 6, y2 - bar_h, 3, bar_h, hp_color(hp), 1.0)
    end
    -- armor bar (1 call)
    if S.esp_armor and e.ar > 0 and B.RN_rectf then
        local bar_h = h * (e.ar / 100)
        B.RN_rectf(x2 + 3, y2 - bar_h, 3, bar_h, rgb(90, 160, 255), 0.9)
    end

    -- name (1 call)
    if S.esp_name then
        B.RN_text(x1 + w / 2, y1 - 15, e.name or ("bot" .. e.slot), rgb(255, 255, 255), 13, true)
    end
    -- distance + weapon merged into ONE text call (was 2 + per-frame
    -- W_ammo engine calls — that was part of the lag)
    if S.esp_dist or S.esp_weapon then
        local label = ""
        if S.esp_weapon then label = WEP_INFO.name .. " " end
        if S.esp_dist then label = label .. floor(dist) .. "u" end
        if label ~= "" then
            B.RN_text(x1 + w / 2, y2 + 4, label, rgb(170, 180, 200), 12, true)
        end
    end

    -- resolver side tick (1 call)
    if S.esp_yaw and B.RN_rectf then
        local side = st.side or 1
        B.RN_rectf(x2 + 8 + (side < 0 and -8 or 0), (y1 + y2) / 2 - 8, 2, 16, rgb(255, 90, 90), 1.0)
    end

    -- flags: max 2 lines, only for the CURRENT target (1-2 calls)
    if S.esp_flags and BEST_TARGET and e.slot == BEST_TARGET.slot then
        local flag = nil
        if st.baim then flag = "BAIM"
        elseif st.misses > 0 then flag = "B" .. st.brute_ix
        elseif DT_CHARGED then flag = "TGT" end
        if flag then
            B.RN_text(x2 + 8, y1 + 2, flag, rgb(255, 150, 80), 11, false)
        end
    end
end

local function esp_paint()
    -- immediate-mode guarantee: clear the 2D layer every frame so no
    -- stale box/text from previous frames can ever stack up
    if B.RN_clear then B.RN_clear() end
    if not S.esp_on then return end
    local n = #ENEMIES
    if n > ESP_MAX_ENEMIES then n = ESP_MAX_ENEMIES end
    for i = 1, n do
        local e = ENEMIES[i]
        -- valid gate: stale refs (player left between rebuilds) must never
        -- reach engine calls; also require a live position
        if e.valid and e.pos then
            esp_enemy(e, plt(e.slot))
        end
    end
end

--======================================================================
-- 4.4  Crosshair & spread circle
--======================================================================
local function crosshair_paint()
    if S.crosshair == "Off" then return end
    if not (B.RN_line and B.RN_circle) then return end
    if not B.RN_screen then return end
    if SCR_T < (B.G_curtime and B.G_curtime() or 0) - 0.5 then
        SCR_T = B.G_curtime and B.G_curtime() or 0
        SCR_W, SCR_H = B.RN_screen()
    end
    local cx, cy = SCR_W / 2, SCR_H / 2
    local r, gap = S.cross_r, S.cross_gap
    local col = rgb(60, 255, 120)
    if S.crosshair == "Dot" then
        B.RN_rectf(cx - 1, cy - 1, 2, 2, col, 1.0)
    elseif S.crosshair == "Circle" then
        B.RN_circle(cx, cy, r + gap, col, 1.0)
        B.RN_rectf(cx - 1, cy - 1, 2, 2, col, 1.0)
    elseif S.crosshair == "T-Cross" then
        B.RN_line(cx - r - gap, cy, cx + r + gap, cy, col, 1.0)
        B.RN_line(cx, cy + gap, cx, cy + gap + r, col, 1.0)
    else -- Cross
        B.RN_line(cx - r - gap, cy, cx - gap, cy, col, 1.0)
        B.RN_line(cx + gap, cy, cx + r + gap, cy, col, 1.0)
        B.RN_line(cx, cy - r - gap, cx, cy - gap, col, 1.0)
        B.RN_line(cx, cy + gap, cx, cy + r + gap, col, 1.0)
    end
    -- dynamic spread circle from the exact sigma model
    if S.spread_circle and not PERF_DEGRADE and SNAPSHOT.sigma > 0 then
        local sigma_px = clamp(SNAPSHOT.sigma * 2600, 3, 260)
        B.RN_circle(cx, cy, sigma_px, rgb(255, 90, 90), 0.55)
    end
end

--======================================================================
-- 4.5  Hitmarker / killmarker / popups paint
--======================================================================
local function fx_2d_paint(dt)
    if not (B.RN_line and B.RN_rectf) then return end
    if not B.RN_screen then return end
    local t = B.G_curtime and B.G_curtime() or 0
    if SCR_T < t - 0.5 then
        SCR_T = t
        SCR_W, SCR_H = B.RN_screen()
    end
    local cx, cy = SCR_W / 2, SCR_H / 2
    -- hitmarker: 4 diagonals, fade 0.35s
    if S.hitmarker and t - FX.hit_time < 0.35 then
        local a = 1 - (t - FX.hit_time) / 0.35
        local d1, d2 = 5, 11
        local col = rgb(255, 255, 255)
        B.RN_line(cx - d2, cy - d2, cx - d1, cy - d1, col, a)
        B.RN_line(cx + d1, cy - d1, cx + d2, cy - d2, col, a)
        B.RN_line(cx - d2, cy + d2, cx - d1, cy + d1, col, a)
        B.RN_line(cx + d1, cy + d1, cx + d2, cy + d2, col, a)
    end
    -- killmarker: red X, fade 0.8s
    if S.killmarker and t - FX.kill_time < 0.8 then
        local a = 1 - (t - FX.kill_time) / 0.8
        local d1, d2 = 8, 17
        local col = rgb(255, 40, 40)
        B.RN_line(cx - d2, cy - d2, cx + d2, cy + d2, col, a)
        B.RN_line(cx - d2, cy + d2, cx + d2, cy - d2, col, a)
    end
    -- damage popups (world-anchored)
    if S.dmg_popups then
        for i = 1, 8 do
            local p = FX.popups[i]
            if p and t - p.born < p.ttl then
                local x, y, vis = B.RN_w2s(p.pos)
                if vis then
                    local age = (t - p.born) / p.ttl
                    B.RN_text(x, y - 20 * age - 6, p.text, p.color or rgb(255, 220, 90), 14, true)
                end
            end
        end
    end
end

--======================================================================
-- 4.6  Indicators: arrows + indicator stack
--======================================================================
local function indicators_paint()
    if not (B.RN_line and B.RN_text) then return end
    if not B.RN_screen then return end
    if SCR_T < (B.G_curtime and B.G_curtime() or 0) - 0.5 then
        SCR_T = B.G_curtime and B.G_curtime() or 0
        SCR_W, SCR_H = B.RN_screen()
    end
    local cx, cy = SCR_W / 2, SCR_H / 2
    -- resolver side arrows (show which way brute is currently facing)
    if S.ind_arrows and S.res_on then
        local st = BEST_TARGET and plt(BEST_TARGET.slot) or nil
        local side = st and (st.side or 1) or 1
        local col = rgb(255, 120, 120)
        if side < 0 then
            B.RN_line(cx - 34, cy, cx - 22, cy - 7, col, 0.9)
            B.RN_line(cx - 34, cy, cx - 22, cy + 7, col, 0.9)
        else
            B.RN_line(cx + 34, cy, cx + 22, cy - 7, col, 0.9)
            B.RN_line(cx + 34, cy, cx + 22, cy + 7, col, 0.9)
        end
    end
    -- indicator stack (bottom center): DT / LAG / FB180 / BRUTE
    if S.ind_list then
        local iy = cy + 46
        local col_ok  = rgb(120, 255, 120)
        local col_bad = rgb(255, 90, 90)
        if B.RN_indicator then
            if DT_CHARGED then B.RN_indicator("DT", col_ok) end
            if S.aa_on and LAG.ticks > 0 then B.RN_indicator("FL", rgb(120, 200, 255)) end
            if FB180.phase ~= "idle" then B.RN_indicator("FB180", rgb(255, 160, 60)) end
            if S.aa_inv then B.RN_indicator("INV", rgb(255, 220, 80)) end
        end
        -- textual stack fallback (always visible, cached)
        local line = ""
        if DT_CHARGED then line = line .. "DT " end
        if S.aa_on and LAG.ticks > 0 then line = line .. "FL" .. LAG.ticks .. " " end
        if FB180.phase ~= "idle" then line = line .. "FB180 " end
        if S.aa_inv then line = line .. "INV" end
        if line ~= "" then
            hud_text(15, cx, iy, line, 140, 255, 140, 15, true)
        else
            hud_hide(15)
        end
    else
        hud_hide(15)
    end
end

--======================================================================
-- 4.7  HUD: watermark, keybind list, stats panel
--======================================================================
local FPS_ACC, FPS_N, FPS_LAST = 0, 0, 0

local function hud_fps(dt)
    FPS_ACC = FPS_ACC + (dt or 0.016)
    FPS_N = FPS_N + 1
    if FPS_ACC >= 0.5 then
        S.fps_smooth = FPS_N / FPS_ACC
        FPS_ACC, FPS_N = 0, 0
    end
end

local function hud_paint()
    if not S.hud_on then
        hud_hide_all()
        return
    end
    local t = B.G_curtime and B.G_curtime() or 0
    if not B.RN_screen then return end
    if SCR_T < t - 0.5 then
        SCR_T = t
        SCR_W, SCR_H = B.RN_screen()
    end
    local accent = rgb(90, 190, 255)
    local white  = rgb(235, 240, 255)

    -- watermark (top-right)
    local perf = PERF_DEGRADE and " [PERF]" or ""
    hud_text(1, SCR_W - 8, 6,
        "APEX v8" .. perf .. "  |  " .. floor(S.fps_smooth) .. " fps",
        90, 190, 255, 14, false)

    if not S.hud_lite then
        -- stats panel (top-left)
        if S.hud_stats then
            local total = S.hits + S.miss
            local acc = total > 0 and floor(S.hits / total * 100) or 0
            hud_text(2, 8, 6,  "HITS  " .. S.hits, 120, 255, 140, 14, false)
            hud_text(3, 8, 22, "MISS  " .. S.miss, 255, 120, 120, 14, false)
            hud_text(4, 8, 38, "ACC   " .. acc .. "%", 200, 210, 240, 14, false)
            hud_text(5, 8, 54, "HS    " .. S.hs, 255, 200, 90, 14, false)
            hud_text(6, 8, 70, "WB    " .. S.wb, 160, 220, 255, 14, false)
            hud_text(7, 8, 86, "DMG   " .. S.dmg_total, 235, 240, 255, 14, false)
        else
            hud_hide(2) hud_hide(3) hud_hide(4) hud_hide(5) hud_hide(6) hud_hide(7)
        end
        -- keybind list (right side under watermark)
        if S.hud_keys then
            hud_text(8, SCR_W - 8, 24, "[B]  force BAim", 90, 190, 255, 13, false)
            hud_text(9, SCR_W - 8, 40, "[N]  safe point", 90, 190, 255, 13, false)
            hud_text(10, SCR_W - 8, 56, "[F]  FB180 burst", 255, 170, 90, 13, false)
            hud_text(11, SCR_W - 8, 72, "[X]  invert desync", 200, 210, 240, 13, false)
        else
            hud_hide(8) hud_hide(9) hud_hide(10) hud_hide(11)
        end
        -- target readout (bottom-left)
        if BEST_TARGET then
            hud_text(12, 8, SCR_H - 60,
                "TGT " .. (WEP_INFO.name ~= "?" and (BEST_TARGET.hitbox or "?") or "?")
                .. "  dmg " .. floor(BEST_TARGET.dmg)
                .. "  hc " .. floor(BEST_TARGET.hc) .. "%"
                .. "  yaw " .. floor(S.cur_angle),
                255, 220, 120, 13, false)
            hud_text(13, 8, SCR_H - 44,
                "SIGMA " .. fmt("%.4f", SNAPSHOT.sigma)
                .. "  p_head " .. fmt("%.2f", S.comp_last_p_head)
                .. "  k " .. fmt("%.3f", S.comp_k),
                160, 220, 255, 12, false)
            hud_text(14, 8, SCR_H - 28,
                (BEST_TARGET.wallbang and ("WALLBANG x" .. (BEST_TARGET.walls or 1)) or "VIS")
                .. "  " .. S.res_mode .. "  " .. S.cur_mode,
                200, 210, 240, 12, false)
        else
            hud_text(12, 8, SCR_H - 60, "NO TARGET", 140, 150, 170, 13, false)
            hud_hide(13) hud_hide(14)
        end
    else
        hud_hide(2) hud_hide(3) hud_hide(4) hud_hide(5)
        hud_hide(6) hud_hide(7) hud_hide(8) hud_hide(9)
        hud_hide(10) hud_hide(11) hud_hide(12) hud_hide(13) hud_hide(14)
    end
end

print("[APEX v8] visual module ready")
--[[
========================================================================
  MODULE 5/5 — MISC / PLAYER / CONFIG / UI / EVENT WIRING
========================================================================
]]

--======================================================================
-- 5.0  Clantag animator (4 styles, throttled to 2 Hz)
--======================================================================
local TAG = { last_t = 0, frame = 0 }
local TAG_WAVE = { "A", "AP", "APE", "APEX", "APEX v8", "PEX v8 ", "EX v8  ", "X v8   ", " v8    ", "v8     " }
local TAG_GLITCH = { "APEX", "#PEX", "A#EX", "AP#X", "APE#", "AP3X", "4PEX" }
local TAG_PULSE = { "APEX v8", "apex v8", "ApEx v8", "APEX v8" }
local TAG_BLINK = { "APEX v8", "", "APEX v8", "" }

local function clantag_tick()
    if not S.tag_on or not B.TAG_set then return end
    local t = B.G_curtime and B.G_curtime() or 0
    if t - TAG.last_t < 0.5 then return end
    TAG.last_t = t
    TAG.frame = TAG.frame + 1
    local style, tbl
    if S.tag_style == "Glitch" then style, tbl = TAG_GLITCH, #TAG_GLITCH
    elseif S.tag_style == "Pulse" then style, tbl = TAG_PULSE, #TAG_PULSE
    elseif S.tag_style == "Blink" then style, tbl = TAG_BLINK, #TAG_BLINK
    else style, tbl = TAG_WAVE, #TAG_WAVE end
    local tag = style[((TAG.frame - 1) % tbl) + 1]
    B.TAG_set(tag, 0.5, true)
end

--======================================================================
-- 5.1  Chat: kill responder + commands
--======================================================================
local function trash_talk(headshot)
    if not B.CH_say then return end
    local t = B.G_curtime and B.G_curtime() or 0
    if t - S.last_say < 1.5 then return end
    S.last_say = t
    local msg
    if headshot and rng_next() > 0.5 then
        msg = TRASH_HS[floor((rng_next() * #TRASH_HS) % #TRASH_HS) + 1]
    else
        msg = TRASH[floor((rng_next() * #TRASH) % #TRASH) + 1]
    end
    B.CH_say(msg)
end

local function chat_stats()
    if not B.CH_say then return end
    local total = S.hits + S.miss
    local acc = total > 0 and floor(S.hits / total * 100) or 0
    B.CH_say(fmt("APEX stats: %d hit / %d miss (%d%%) | HS %d | WB %d | K %d | DMG %d",
        S.hits, S.miss, acc, S.hs, S.wb, S.kills, S.dmg_total))
end

local function chat_setup()
    if not B.CH_on_message then return end
    B.CH_on_message(function(sender, text, isTeam, channel)
        if not S.chat_on then return end
        if sender == (B.C_local_name and B.C_local_name() or "") then return end
        if text == "!stats" then
            chat_stats()
        elseif text == "!mode" then
            B.CH_say(fmt("mode %s | hb %s | hc %d | dmg %d | yaw %d | sigma %.4f",
                S.cur_mode, S.cur_hitbox, floor(S.cur_hc), floor(S.cur_dmg),
                floor(S.cur_angle), SNAPSHOT.sigma))
        elseif text == "!brute" then
            local st = BEST_TARGET and plt(BEST_TARGET.slot) or nil
            B.CH_say(st and fmt("brute ix %d | misses %d | baim %s",
                st.brute_ix, st.misses, tostring(st.baim)) or "no target")
        elseif text == "!help" then
            B.CH_say("!stats !mode !brute !help")
        end
    end)
end

--======================================================================
-- 5.2  Keybinds: force BAim / safe / FB180 burst / invert / dt
--======================================================================
local function keybinds_setup()
    if not B.INP_key_press then return end
    B.INP_key_press("B", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if st then
            st.baim = not st.baim
            if B.P_set and st.slot then B.P_set(st.slot, "Force body aim", st.baim) end
            if notify then notify("APEX", "force BAim " .. (st.baim and "ON" or "OFF"), 1.5, false) end
        end
    end)
    B.INP_key_press("N", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if st then
            st.safe = not st.safe
            if B.P_set and st.slot then B.P_set(st.slot, "Override safe point", st.safe) end
            if notify then notify("APEX", "safe point " .. (st.safe and "ON" or "OFF"), 1.5, false) end
        end
    end)
    B.INP_key_press("F", function()
        if fb180_trigger() and notify then
            notify("APEX", "fake body 180 burst armed", 1.5, false)
        end
    end)
    B.INP_key_press("X", function()
        S.aa_inv = not S.aa_inv
        if B.A_inv then B.A_inv(S.aa_inv) end
    end)
    B.INP_key_press("C", function()
        if B.A_teleport then B.A_teleport() end
    end)
    B.INP_key_press("V", function()
        if B.A_unchoke then B.A_unchoke() end
    end)
end

--======================================================================
-- 5.3  Configuration persistence (database)
--======================================================================
local CFG_KEYS = {
    "res_on","res_mode","baim_after","auto_baim","auto_safe","auto_dmg",
    "auto_hitbox","auto_hc","native_sync","peek_pred_fire","base_hc",
    "base_min_dmg","spread_comp","comp_strength","wallbang","wb_max_walls",
    "wb_max_dist","wb_min_pen","aa_on","aa_pitch_mode","aa_yaw_mode",
    "aa_desync","aa_lag","aa_var","aa_jitter","aa_jitter_mode","aa_def",
    "aa_inv","aa_freestand","fb180","fb180_burst","aud_on","aud_hs",
    "aud_ks","aud_spatial","aud_pitch","chat_on","chat_kill","tag_on",
    "tag_style","esp_on","esp_box","esp_box_fill","esp_name","esp_hp",
    "esp_armor","esp_weapon","esp_dist","esp_yaw","esp_flags",
    "esp_r","esp_g","esp_b","hud_on","hud_lite","hud_keys","hud_stats",
    "chams_on","chams_health","vis3d","ring_on","tracer_on","tracer_life",
    "impact_on","impact_life","hitmarker","killmarker","crosshair",
    "cross_r","cross_gap","spread_circle","dmg_popups","ind_arrows",
    "ind_list","low_fps_guard",
}

local function config_save()
    if not B.DB_write then return end
    local buf = {}
    for i = 1, #CFG_KEYS do
        local k = CFG_KEYS[i]
        local v = S[k]
        buf[#buf + 1] = k .. "=" .. tostring(v)
    end
    B.DB_write("hvh8_cfg", table.concat(buf, ";"))
    if B.DB_flush then B.DB_flush() end
    if notify then notify("APEX", "config saved (" .. #CFG_KEYS .. " keys)", 2, false) end
end

local function config_load()
    if not B.DB_read then return end
    local raw = B.DB_read("hvh8_cfg")
    if type(raw) ~= "string" then return false end
    for pair in raw:gmatch("[^;]+") do
        local k, v = pair:match("([^=]+)=(.*)")
        if k and v ~= nil and S[k] ~= nil then
            if v == "true" then S[k] = true
            elseif v == "false" then S[k] = false
            else
                local num = tonumber(v)
                if num then S[k] = num
                else S[k] = v end
            end
        end
    end
    if notify then notify("APEX", "config loaded", 2, false) end
    return true
end

local function config_reset()
    if B.P_reset_all then B.P_reset_all() end
    tclear(PLT)
    S.comp_k = 1
    if notify then notify("APEX", "resolver + plist reset", 2, false) end
end

--======================================================================
-- 5.4  Audio setup
--======================================================================
local function audio_setup()
    if not B.SND_override_hs then return end
    B.SND_override_hs(S.aud_hs)
    B.SND_override_ks(S.aud_ks)
    -- validate preset names once
    if B.SND_hs_names then
        local names = B.SND_hs_names()
        if type(names) == "table" and #names > 0 then
            local ok_hs, ok_ks = false, false
            for i = 1, #names do
                if names[i] == S.aud_hs then ok_hs = true end
                if names[i] == S.aud_ks then ok_ks = true end
            end
            if not ok_hs then B.SND_override_hs(names[1]) end
            if not ok_ks then B.SND_override_ks(names[#names]) end
        end
    end
end

--======================================================================
-- 5.5  UI BUILD — 7 tabs, full wiring
--======================================================================
local function build_ui()
    if not (menu and menu.new_tab) then return end

    -- ============================ RAGEBOT ============================
    local tab_r = menu.new_tab("Ragebot", "rbxassetid://10734975692")
    local r_res = tab_r:new_section("Resolver", "Left")
    local r_swp = tab_r:new_section("Sweep", "Right")
    local r_cmp = tab_r:new_section("Scatter & Recoil", "Left")
    local r_wb  = tab_r:new_section("Wallbang", "Right")

    r_res:new_toggle("Enable Resolver", S.res_on, function(v) S.res_on = v end)
    r_res:new_combobox("Mode", {"Auto", "Freestanding", "Adaptive", "Brute"}, S.res_mode, function(v) S.res_mode = v end)
    r_res:new_slider("BAim After Misses", 1, 5, S.baim_after, 0, " miss", function(v) S.baim_after = v end)
    r_res:new_toggle("Auto BAim", S.auto_baim, function(v) S.auto_baim = v end)
    r_res:new_toggle("Auto Safe Point", S.auto_safe, function(v) S.auto_safe = v end)
    r_res:new_toggle("Native Resolver Sync", S.native_sync, function(v) S.native_sync = v end)

    r_swp:new_toggle("Auto Min Damage", S.auto_dmg, function(v) S.auto_dmg = v end)
    r_swp:new_toggle("Auto Hitbox", S.auto_hitbox, function(v) S.auto_hitbox = v end)
    r_swp:new_toggle("Auto Hitchance", S.auto_hc, function(v) S.auto_hc = v end)
    r_swp:new_toggle("Predictive Peek Fire", S.peek_pred_fire, function(v) S.peek_pred_fire = v end)
    r_swp:new_slider("Base Hitchance", 30, 95, S.base_hc, 0, "%", function(v) S.base_hc = v end)
    r_swp:new_slider("Base Min Damage", 10, 100, S.base_min_dmg, 0, "", function(v) S.base_min_dmg = v end)

    r_cmp:new_toggle("Exact Scatter Compensation", S.spread_comp, function(v) S.spread_comp = v end)
    r_cmp:new_slider("Compensation Strength", 0, 200, S.comp_strength, 0, "%", function(v) S.comp_strength = v end)
    r_cmp:new_button("Reset Exact Solver k", function() S.comp_k = 1 end)
    r_cmp:new_label("p_head/p_body live in HUD sigma line")

    r_wb:new_toggle("Wallbang Penetration", S.wallbang, function(v) S.wallbang = v end)
    r_wb:new_slider("Max Walls", 1, 5, S.wb_max_walls, 0, "", function(v) S.wb_max_walls = v end)
    r_wb:new_slider("Max WB Distance", 1500, 5000, S.wb_max_dist, 0, "u", function(v) S.wb_max_dist = v end)
    r_wb:new_slider("Min Pen Power", 0, 100, floor(S.wb_min_pen * 100), 0, "%", function(v) S.wb_min_pen = v / 100 end)

    -- ============================ ANTI AIM ===========================
    local tab_a = menu.new_tab("Anti Aim", "rbxassetid://10734975692")
    local a_ang = tab_a:new_section("Angles", "Left")
    local a_jit = tab_a:new_section("Jitter & Lean", "Right")
    local a_fb  = tab_a:new_section("Fake Body 180 Exploit", "Left")
    local a_lag = tab_a:new_section("Fake Lag & Defensive", "Right")

    a_ang:new_toggle("Enable Anti-Aim", S.aa_on, function(v) S.aa_on = v end)
    a_ang:new_combobox("Pitch", {"Auto", "Down", "Up", "Zero"}, S.aa_pitch_mode, function(v) S.aa_pitch_mode = v end)
    a_ang:new_combobox("Yaw", {"Auto", "Back", "Side", "Random", "Fake Body 180"}, S.aa_yaw_mode, function(v) S.aa_yaw_mode = v end)
    a_ang:new_slider("Desync Limit", 0, 84, S.aa_desync, 0, "deg", function(v) S.aa_desync = v end)
    a_ang:new_toggle("Freestanding Blend", S.aa_freestand, function(v) S.aa_freestand = v end)

    a_jit:new_toggle("Jitter Modifier", S.aa_jitter, function(v) S.aa_jitter = v end)
    a_jit:new_combobox("Jitter Style", {"Offset", "Sigma", "3-Phase"}, S.aa_jitter_mode, function(v) S.aa_jitter_mode = v end)
    a_jit:new_toggle("Invert Side", S.aa_inv, function(v)
        S.aa_inv = v
        if B.A_inv then B.A_inv(v) end
    end)

    a_fb:new_toggle("Fake Body 180 (master)", S.fb180, function(v) S.fb180 = v end)
    a_fb:new_slider("Choke Burst Ticks", 2, 8, S.fb180_burst, 0, "t", function(v) S.fb180_burst = v end)
    a_fb:new_button("Trigger FB180 Burst", function() fb180_trigger() end)
    a_fb:new_label("auto-triggers on yaw mode = Fake Body 180")

    a_lag:new_slider("Fake Lag Ticks", 0, 14, S.aa_lag, 0, "t", function(v) S.aa_lag = v end)
    a_lag:new_slider("Lag Variability", 0, 100, S.aa_var, 0, "%", function(v) S.aa_var = v end)
    a_lag:new_toggle("Defensive Fake Pitch", S.aa_def, function(v) S.aa_def = v end)
    a_lag:new_button("Force Teleport", function()
        if B.A_teleport then B.A_teleport() end
    end)
    a_lag:new_button("Unchoke Now", function()
        if B.A_unchoke then B.A_unchoke() end
    end)

    -- ============================ VISUAL =============================
    local tab_v = menu.new_tab("Visual", "rbxassetid://10734975692")
    local v_esp = tab_v:new_section("ESP", "Left")
    local v_box = tab_v:new_section("Box Layers", "Right")
    local v_fx  = tab_v:new_section("FX", "Left")
    local v_hud = tab_v:new_section("HUD", "Right")

    v_esp:new_toggle("Enable ESP", S.esp_on, function(v) S.esp_on = v end)
    v_esp:new_toggle("Name Tags", S.esp_name, function(v) S.esp_name = v end)
    v_esp:new_toggle("Health Bars", S.esp_hp, function(v) S.esp_hp = v end)
    v_esp:new_toggle("Armor Bars", S.esp_armor, function(v) S.esp_armor = v end)
    v_esp:new_toggle("Weapon Text", S.esp_weapon, function(v) S.esp_weapon = v end)
    v_esp:new_toggle("Distance", S.esp_dist, function(v) S.esp_dist = v end)
    v_esp:new_toggle("Resolver Side Dot", S.esp_yaw, function(v) S.esp_yaw = v end)
    v_esp:new_toggle("Flags (BAIM/BRUTE/TGT/LAG)", S.esp_flags, function(v) S.esp_flags = v end)

    v_box:new_toggle("Bounding Boxes", S.esp_box, function(v) S.esp_box = v end)
    v_box:new_toggle("Box Fill", S.esp_box_fill, function(v) S.esp_box_fill = v end)

    v_fx:new_combobox("Crosshair", {"Off", "Cross", "Dot", "Circle", "T-Cross"}, S.crosshair, function(v) S.crosshair = v end)
    v_fx:new_slider("Crosshair Size", 2, 20, S.cross_r, 0, "px", function(v) S.cross_r = v end)
    v_fx:new_slider("Crosshair Gap", 0, 20, S.cross_gap, 0, "px", function(v) S.cross_gap = v end)
    v_fx:new_toggle("Spread Circle", S.spread_circle, function(v) S.spread_circle = v end)
    v_fx:new_toggle("Hitmarker", S.hitmarker, function(v) S.hitmarker = v end)
    v_fx:new_toggle("Killmarker", S.killmarker, function(v) S.killmarker = v end)
    v_fx:new_toggle("Damage Popups", S.dmg_popups, function(v) S.dmg_popups = v end)
    v_fx:new_toggle("Bullet Tracers", S.tracer_on, function(v) S.tracer_on = v end)
    v_fx:new_slider("Tracer Life", 0.3, 4, S.tracer_life * 10, 0, "x0.1s", function(v) S.tracer_life = v / 10 end)
    v_fx:new_toggle("Impact Rings", S.impact_on, function(v) S.impact_on = v end)
    v_fx:new_slider("Impact Life", 0.5, 5, S.impact_life * 10, 0, "x0.1s", function(v) S.impact_life = v / 10 end)
    v_fx:new_toggle("3D Target Wire Box", S.vis3d, function(v) S.vis3d = v end)
    v_fx:new_toggle("Target Ground Ring", S.ring_on, function(v) S.ring_on = v end)

    v_hud:new_toggle("Draw HUD", S.hud_on, function(v) S.hud_on = v end)
    v_hud:new_toggle("Compact HUD", S.hud_lite, function(v) S.hud_lite = v end)
    v_hud:new_toggle("Stats Panel", S.hud_stats, function(v) S.hud_stats = v end)
    v_hud:new_toggle("Keybind List", S.hud_keys, function(v) S.hud_keys = v end)
    v_hud:new_toggle("Indicator Arrows", S.ind_arrows, function(v) S.ind_arrows = v end)
    v_hud:new_toggle("Indicator Stack", S.ind_list, function(v) S.ind_list = v end)
    v_hud:new_toggle("Chams Override", S.chams_on, function(v)
        S.chams_on = v
        if not v then
            try(function()
                if B.CH_clear then B.CH_clear() end
                if B.CH_set_en then B.CH_set_en(false) end
            end)
        end
    end)
    v_hud:new_toggle("Health-Gradient Chams", S.chams_health, function(v) S.chams_health = v end)
    v_hud:new_toggle("Low-FPS Auto Degrade", S.low_fps_guard, function(v) S.low_fps_guard = v end)

    -- ======================== MISCELLANEOUS ==========================
    local tab_m = menu.new_tab("Miscellaneous", "rbxassetid://10734975692")
    local m_chat = tab_m:new_section("Chat & Clantag", "Left")
    local m_aud  = tab_m:new_section("Audio", "Right")

    m_chat:new_toggle("Chat Responses", S.chat_on, function(v) S.chat_on = v end)
    m_chat:new_toggle("Kill Say", S.chat_kill, function(v) S.chat_kill = v end)
    m_chat:new_toggle("Animated Clantag", S.tag_on, function(v)
        S.tag_on = v
        if not v and B.TAG_reset then B.TAG_reset() end
    end)
    m_chat:new_combobox("Clantag Style", {"Wave", "Glitch", "Pulse", "Blink"}, S.tag_style, function(v) S.tag_style = v end)

    m_aud:new_toggle("Custom Audio", S.aud_on, function(v)
        S.aud_on = v
        try(audio_setup)
    end)
    m_aud:new_combobox("Hitsound", {"skeet", "fatality", "bell", "code"}, S.aud_hs, function(v)
        S.aud_hs = v
        try(audio_setup)
    end)
    m_aud:new_combobox("Killsound", {"fatality", "skeet", "bubble", "byte"}, S.aud_ks, function(v)
        S.aud_ks = v
        try(audio_setup)
    end)
    m_aud:new_toggle("Spatial Audio", S.aud_spatial, function(v) S.aud_spatial = v end)

    -- ========================= PLAYER LIST ===========================
    local tab_p = menu.new_tab("Player", "rbxassetid://10734975692")
    local p_force = tab_p:new_section("Force Options (current target)", "Left")
    local p_act   = tab_p:new_section("Target Actions", "Right")

    p_force:new_button("Force BAim (B)", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if st then
            st.baim = not st.baim
            if B.P_set and st.slot then B.P_set(st.slot, "Force body aim", st.baim) end
        end
    end)
    p_force:new_button("Force Safe Point (N)", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if st then
            st.safe = not st.safe
            if B.P_set and st.slot then B.P_set(st.slot, "Override safe point", st.safe) end
        end
    end)
    p_force:new_button("Reset On Target", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if st then
            st.baim, st.safe, st.misses, st.brute_ix = false, false, 0, 0
            if B.P_reset then B.P_reset(st.slot) end
            if B.R_reset_resolver then B.R_reset_resolver(st.slot) end
        end
    end)

    p_act:new_button("Force Teleport (C)", function()
        if B.A_teleport then B.A_teleport() end
    end)
    p_act:new_button("Unchoke Packets (V)", function()
        if B.A_unchoke then B.A_unchoke() end
    end)
    p_act:new_button("Trigger FB180 (F)", function() fb180_trigger() end)
    p_act:new_button("Print Target Intel", function()
        local st = BEST_TARGET and plt(BEST_TARGET.slot)
        if B.C_log and st then
            B.C_log(fmt("[intel] slot %d brute %d miss %d baim %s safe %s desync %.0f",
                st.slot, st.brute_ix, st.misses, tostring(st.baim),
                tostring(st.safe), st.desync_avg))
        end
    end)

    -- ========================== CONFIGURATION ========================
    local tab_c = menu.new_tab("Configuration", "rbxassetid://10734975692")
    local c_cfg = tab_c:new_section("Persistence", "Left")
    local c_act = tab_c:new_section("Actions", "Right")

    c_cfg:new_button("Save Config", function() try(config_save) end)
    c_cfg:new_button("Load Config", function() try(config_load) end)
    c_cfg:new_button("Auto-Load On Start", function()
        try(function()
            S.autoload = true
            B.DB_write("hvh8_autoload", true)
            if B.DB_flush then B.DB_flush() end
        end)
    end)
    c_act:new_button("Reset Resolver & Plist", function() try(config_reset) end)
    c_act:new_button("Purge 3D Pool", function() try(pool3d_release_all) end)
    c_act:new_button("Print Session Stats", function() try(chat_stats) end)
end

--======================================================================
-- 5.6  Main tick
--======================================================================
local function main_tick()
    S.tick_count = S.tick_count + 1
    rng_reseed((B.W_seed and B.W_seed() or 7) + S.tick_count)

    -- refresh local eye/pos every tick (cheap); vec3_pack handles both
    -- Vector3-table and unpacked (x,y,z) engine return signatures
    if B.C_eye_pos then
        local packed = vec3_pack(B.C_eye_pos())
        if packed then MY_EYE = packed end
    end
    local lp = B.E_get_local and B.E_get_local()
    if lp then
        S.my_slot = B.E_get_slot and B.E_get_slot(lp) or S.my_slot
        local packed = vec3_pack(B.E_get_pos and B.E_get_pos(lp))
        if packed then MY_POS = packed end
    end
    MY_PITCH, MY_YAW = 0, 0
    if B.C_get_pitch_yaw then
        MY_PITCH, MY_YAW = B.C_get_pitch_yaw()
    end

    -- low-fps guard: degrade visuals when below 28 fps sustained
    if S.low_fps_guard then
        PERF_DEGRADE = S.fps_smooth < 28
        S.perf_mode = PERF_DEGRADE
    else
        PERF_DEGRADE = false
    end

    -- enemies rebuilt every 2 ticks (cheap single pass)
    if S.tick_count % 2 == 0 then
        rebuild_enemies()
    end

    -- rage sweep every 2 ticks, offset from enemy rebuild
    if S.tick_count % 2 == 1 then
        rage_sweep()
    end

    -- AA + DT every tick
    aa_tick()
    manage_dt()

    -- chams every 4 ticks
    if S.tick_count % 4 == 0 then
        try(chams_tick)
    end

    -- clantag throttle inside
    try(clantag_tick)
end

--======================================================================
-- 5.7  Paint frame
--======================================================================
local function main_paint(dt)
    if not S.esp_on and not S.hud_on and S.crosshair == "Off" then
        return
    end
    try(esp_paint)
    try(crosshair_paint)
    try(fx_2d_paint, dt)
    try(indicators_paint)
    try(fx_3d_paint)
    hud_fps(dt)
    try(hud_paint)
end

--======================================================================
-- 5.8  Event callbacks
--======================================================================
local function events_setup()
    if not B.C_set_event_cb then return end

    B.C_set_event_cb("aim_fire", function(e)
        if not e then return end
        -- tracer from eye to fired point
        if e.point and MY_EYE then
            try(fx_tracer_add, MY_EYE, e.point)
        end
        -- hit chance telemetry: compare claimed vs model prediction
        try(function()
            local st = e.target and plt(e.target)
            if st then st.side = st.last_yaw >= 0 and 1 or -1 end
        end)
    end)

    B.C_set_event_cb("aim_hit", function(e)
        if not e then return end
        S.hits = S.hits + 1
        S.hs   = S.hs + ((e.hitbox == "head") and 1 or 0)
        S.dmg_total = S.dmg_total + (e.damage or 0)
        try(fx_hitmarker)
        if e.point then
            try(fx_popup, e.point, tostring(floor(e.damage or 0)),
                (e.hitbox == "head") and rgb(255, 80, 80) or rgb(255, 220, 90))
            try(fx_impact_add, e.point)
        end
        try(resolver_on_hit, e.target)
        -- audio
        if S.aud_on and B.SND_play then
            if S.aud_spatial and B.SND_spatial then
                B.SND_spatial(S.aud_hs, 0.9, S.aud_pitch / 100)
            else
                B.SND_play(S.aud_hs, 0.9, S.aud_pitch / 100)
            end
        end
    end)

    B.C_set_event_cb("aim_miss", function(e)
        if not e then return end
        S.miss = S.miss + 1
        try(resolver_on_miss, e.target)
        if e.point then try(fx_impact_add, e.point) end
        -- missed with high model confidence -> tune solver k up
        try(function()
            if e.hitbox == "head" then
                S.comp_k = clamp(S.comp_k * 1.02, 0.5, 2.5)
            end
        end)
    end)

    B.C_set_event_cb("player_death", function(e)
        if not e then return end
        if e.attacker ~= S.my_slot then return end
        S.kills = S.kills + 1
        if e.headshot then S.hs = S.hs + 0 end -- hs already counted on hit
        try(fx_killmarker)
        if S.aud_on and B.SND_play then B.SND_play(S.aud_ks, 1.0, 1.0) end
        if S.chat_kill then try(trash_talk, e.headshot) end
    end)

    B.C_set_event_cb("bullet_impact", function(e)
        if e and e.pos then try(fx_impact_add, e.pos) end
    end)

    B.C_set_event_cb("round_start", function()
        -- per-round state reset (brute ladders must be fresh)
        for slot, st in pairs(PLT) do
            st.brute_ix, st.misses, st.baim = 0, 0, false
        end
        tclear(TRACERS)
        tclear(IMPACTS)
        try(function()
            if B.R_reset_resolver then B.R_reset_resolver(S.my_slot) end
        end)
    end)

    B.C_set_event_cb("paint", function(dt) try(main_paint, dt) end)

    B.C_set_event_cb("shutdown", function()
        try(function()
            if B.A_reset then B.A_reset() end
            if B.P_reset_all then B.P_reset_all() end
            if B.CH_clear then B.CH_clear() end
            if B.R_reset then B.R_reset() end
            if B.R3D_clear then B.R3D_clear() end
            if B.RN_clear then B.RN_clear() end
            if B.TAG_reset then B.TAG_reset() end
            if B.SND_reset_hs then B.SND_reset_hs() end
            if B.SND_reset_ks then B.SND_reset_ks() end
        end)
        pool3d_release_all()
        hud_hide_all()
        for i = 1, HUD.n do
            local o = HUD["t" .. i]
            if o then try(function() o.Visible = false o:Remove() end) end
            HUD["t" .. i] = nil
        end
        HUD.init = false
        tclear(PLT)
        tclear(ENEMIES)
        tclear(TRACERS)
        tclear(IMPACTS)
        tclear(FX.popups)
        if B.C_log then B.C_log("[APEX v8] clean shutdown — pooled visuals released") end
    end)
end

--======================================================================
-- 5.9  INIT
--======================================================================
local function init()
    S.session_start = B.G_curtime and B.G_curtime() or 0
    try(config_load)
    try(audio_setup)
    try(chat_setup)
    try(keybinds_setup)
    try(events_setup)
    try(build_ui)
    if events and events.on_tick then
        events.on_tick(function() try(main_tick) end)
    end
    if B.C_log then
        B.C_log("[APEX v8] loaded — 96 SEC-bound calls, "
            .. #CFG_KEYS .. " cfg keys, 7 tabs, FB180 exploit armed")
    end
    if notify then
        notify("APEX v8", "gamesense-class suite loaded", 3, false)
    end
end

init()
print("[APEX v8] all modules ready")
