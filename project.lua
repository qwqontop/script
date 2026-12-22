-- ============================================================
-- HvH Auto v11 - BHop Touch + Auto Adaptive NoRecoil/NoSpread
-- ============================================================

local TRASH = {
    "1","sit","shut up","cfg issue","penablox on top","nice try","ez",
    "get clapped","stay mad","resolver diff","lua > cfg","gg",
    "hold this L","too easy","next","unlucky","skill issue","outplayed",
    "free","delete game","uninstall","cope","seethe","mald","skill diff",
    "brain diff","aim diff","config diff","who asked","get good","0-10",
    "gg ez","you're ass","stay down","don't respawn","stay dead",
    "cry about it","ratio","L","Lmao","LOL","L bozo","too slow","cooked",
    "relegated","dismantled","bodybagged","wiped","clipped","folded",
    "trolled","destroyed","obliterated","annihilated","skillless","washed",
    "past your prime","fix your cfg","fix your aim","fix your brain",
    "not even close","free kill","free head","free frag","bot","you're a bot",
    "bot cfg","0 skill","0 aim","0 brain","0 iq","negative iq","no iq",
    "GG","GG ez","GG no re","GG L","GG L bozo","GG stay mad","cya",
    "cya kid","cya noob","cya trash","cya scrub","scrub","trash",
    "trash player","trash aim","mad cuz bad","mad cuz trash","stay free",
    "stay ez","stay trash","stay bot","get bodied","get destroyed",
    "get clapped","get cooked","get rekt","get rolled","get farmed",
    "get deleted","get wiped","get folded","imagine losing","imagine dying",
    "imagine missing","imagine being you","couldn't be me","never been me",
    "l + ratio","L + ratio","L + bozo","L + scrub","L + trash","L + bot",
    "L + skill issue","hold this L","hold this L kid","hold this L bozo",
    "hold this L noob","hold this L scrub","back to menu","back to lobby",
    "back to launcher","back to uninstall","back to the void","skill issue+",
    "bot+","trash+","scrub+","lmao imagine","lmao ez","lmao free","lmao rekt",
    "go touch grass","touch grass","go outside","go back to school",
    "go back to tutorial","go play minecraft","go play with your config",
    "cope harder","cope more","cope + seethe","cope + mald","cope + ratio",
    "seethe harder","seethe more","mald harder","mald more","ratio",
    "ratio + L","ratio + ez","ratio + skill issue","ez ez ez","free free free",
    "1","sit","penablox on top","penablox 1v9","penablox god","lua > cfg",
    "L","L","L","L",
}

local S = {
    res_on = true,
    res_mode = "Auto",
    baim_after = 2,
    auto_baim = true,
    auto_safe = true,
    auto_dmg = true,
    auto_hitbox = true,
    auto_hc = true,
    auto_multipoint = true,
    force_hs = false,
    force_hc = false,
    wallbang = true,
    wallbang_max_walls = 6,
    wallbang_min_pen = 0.25,
    wallbang_min_dmg_ratio = 0.25,
    wallbang_prefer_lethal = true,
    wallbang_thin_prefer = true,
    wallbang_smart_score = true,
    wallbang_multi_ray = true,
    wallbang_scan_rays = 8,
    wallbang_thickness_penalty = 0.6,
    base_hc = 65,
    base_min_dmg_ratio = 0.7,
    spread_comp = true,
    comp_strength = 100,
    comp_k = 1,
    comp_boost_ts = 0,
    comp_last_spread = 0,
    comp_last_sigma = 0,
    comp_last_p_head = 1,
    comp_last_p_body = 1,
    comp_last_cone_ratio = 0,
    comp_shot_p_head = 1,
    comp_shot_sigma = 0,
    nospread_srv = false,
    aa_on = true,
    aa_pitch_mode = "Auto",
    aa_yaw_mode = "Auto",
    aa_desync = 86,
    aa_lag = 12,
    aa_var = 35,
    aa_jitter = true,
    aa_def = true,
    aa_inv = false,
    anti_peek = true,
    anti_peek_angle_deg = 180,
    anti_peek_choke_boost = true,
    anti_peek_detect_frames = 2,
    anti_peek_last_switch = 0,
    anti_peek_state = "idle",
    anti_peek_state_timer = 0,
    anti_peek_detect_score = 0,
    anti_peek_enemy_slot = nil,
    anti_peek_peeker_info = nil,
    anti_aimbot = true,
    anti_aimbot_score = 0,
    lag_comp = true,
    lag_comp_backtrack_ticks = 8,
    lag_comp_min_hc_boost = 12,
    lag_comp_trust_timeout = 0.3,
    lag_comp_history = {},
    multi_target = true,
    multi_target_max = 4,
    multi_target_priority = "score",
    revert_guard = true,
    revert_guard_cooldown = 0.4,
    aud_on = true,
    aud_hs = "skeet",
    aud_ks = "fatality",
    aud_spatial = true,
    aud_pitch = 100,
    chat_on = true,
    chat_kill = true,
    tag_on = true,
    tag_text = "penablox",
    tag_anim = "Marquee",
    tag_speed = 300,
    last_say = 0,
    last_flick = 0,
    last_wep = nil,
    last_ammo = 0,
    last_reload = 0,
    last_seed = 0,
    shots = 0, hits = 0, miss = 0, hs = 0, body = 0, wb = 0,
    cur_mode = "Auto", cur_hc = 65, cur_dmg = 40,
    cur_angle = 0, cur_hitbox = "head", cur_mp_scale = 0.5,
    cur_wb = false, cur_wb_walls = 0, cur_side = 1,
    cur_block = false, cur_block_reason = "",
    cur_multi_count = 0,
    wep_ts = 0, wep_cache = nil,
    tick_interval = 0.015,
    native_sync = true,
    peek_pred_fire = true,
    vis3d = true,
    chams_on = false,
    peek_predicted = false,
    exploit_on = true,
    exploit_no_recoil = true,
    exploit_no_spread = false,
    exploit_silent_aim = false,
    exploit_freecam = false,
    exploit_auto_reload = true,
    exploit_auto_scope = false,
    exploit_force_fire = false,
    exploit_bhop = false,
    exploit_bhop_mode = "auto",
    exploit_bhop_touch = true,
    exploit_bhop_key = "Space",
    exploit_bhop_threshold = 0.15,
    exploit_bhop_last_jump = 0,
    exploit_bhop_hit_times = {},
    exploit_silent_target = nil,
    exploit_silent_mode = "all",
    exploit_freecam_ax = 0,
    exploit_freecam_ay = 0,
    exploit_freecam_last = 0,
    last_exploit_ts = 0,
    exploit_wait_ts = 0,
    exploit_no_recoil_last = 0,
    exploit_no_recoil_k = 1.0,
    exploit_no_recoil_k_min = 1.0,
    exploit_no_recoil_k_max = 4.0,
    exploit_no_recoil_attempts = 0,
    exploit_no_recoil_success = 0,
    exploit_no_spread_last = 0,
    exploit_no_spread_k = 1.0,
    exploit_no_spread_k_min = 1.0,
    exploit_no_spread_k_max = 4.0,
    exploit_no_spread_attempts = 0,
    exploit_no_spread_success = 0,
    exploit_bhop_auto_hold = false,
    exploit_bhop_auto_hold_ts = 0,
    exploit_bhop_auto_hold_enabled = true,
    exploit_bhop_auto_hold_grace = 0.5,
}
if database then
    local ok, cfg = pcall(database.read, "hvh_overdrive_cfg")
    if ok and type(cfg) == "table" then
        for k, v in pairs(cfg) do if S[k] ~= nil then S[k] = v end end
    end
end

local DB = {}
local H = {}
local WEP_INFO = {}
local local_player = nil
local HUD = {}
local HUD_INIT = false
local LAST_TICK = 0
local PEEK_TRACK = {}

local function clamp(v,a,b) if v<a then return a end if v>b then return b end return v end
local function lerp(a,b,t) return a+(b-a)*t end
local function norm_angle(a) a=a%360 if a>180 then a=a-360 end if a<-180 then a=a+360 end return a end
local function angle_diff(a,b) return norm_angle(a-b) end
local function dist3(a,b) local dx,dy,dz=a.X-b.X,a.Y-b.Y,a.Z-b.Z return math.sqrt(dx*dx+dy*dy+dz*dz) end
local function get_slot(e) if type(e) == "number" then return e end if not e then return -1 end return entity.get_player_slot(e) or e end
local function try(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end
local function mod(m, k) if type(m) == "table" then return m[k] end return nil end
local function rgb(r, g, b, a) if color then return color(r, g, b, a) end return Color3.fromRGB(r, g, b) end
local function vec2(x, y) if vector then return vector(x, y) end return Vector2.new(x, y) end

local V3D = { box = nil }
local function v3d_ensure()
    if V3D.box or not mod(render3d, "create") then return end
    try(function() V3D.box = render3d.create("box", { Size = Vector3.new(1.2, 1.2, 1.2), Color = rgb(255, 40, 40), Transparency = 0.3, AlwaysOnTop = true }) end)
end
local HB_NUM = { head = 1, chest = 2, pelvis = 3 }
local function hitbox_pos(target, hb)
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
local function update_local_player()
    local p = entity.get_local_player()
    if p then local_player = p end
    return local_player
end
local function init_hud()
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
local function set_hud(line, text, r, g, b)
    local o = HUD["t" .. line]
    if not o then return end
    o.Text = text
    o.Color = rgb(r or 255, g or 255, b or 255)
end
local function get_wep()
    local now = globals.curtime()
    if now - S.wep_ts < 0.1 and S.wep_cache then return S.wep_cache end
    local w = weapon.get_active()
    if w then
        S.wep_cache = w
        S.wep_ts = now
        if not WEP_INFO[w.id] then
            local ok, info = pcall(weapon.get_info, w.id)
            if ok and info then WEP_INFO[w.id] = info end
        end
    end
    return w
end
local function wep_pen_power(wep)
    if not wep then return 1.0 end
    local info = WEP_INFO[wep.id]
    if info and info.penetration_power then return info.penetration_power end
    return 1.0
end
local function wep_max_dist(wep)
    local pp = wep_pen_power(wep)
    if pp < 0.5 then return 900 end
    if pp < 0.75 then return 1800 end
    if pp < 0.95 then return 2800 end
    return 4000
end
local function wep_spread_ctx(wep)
    if not wep then return 0, 0, 0 end
    local sp = weapon.get_spread() or 0
    local inacc = weapon.get_inaccuracy() or 0
    local scope = weapon.get_scope_level() or 0
    local total = sp + inacc
    if scope > 0 then total = total * 0.35 end
    return sp, inacc, total
end
local function wep_armor_pen(wep)
    if not wep then return 1.0 end
    local info = WEP_INFO[wep.id]
    if info and info.armor_penetration then return info.armor_penetration end
    return 1.0
end

local function is_touch_input()
    return input.is_touch and input.is_touch() or false
end
local function is_jump_pressed()
    if S.exploit_bhop_touch and is_touch_input() then
        local p = input.is_pointer_down and input.is_pointer_down(1)
        if p then return true end
        local x, y = input.get_pointer_position and input.get_pointer_position()
        if x and y then
            local sw, sh = render.screen_size and render.screen_size() or 1280, 720
            if x and y and (y or 0) > sh * 0.6 then
                return true
            end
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

local function adaptive_bhop_tick(local_ctx)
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

local function adaptive_no_recoil_tick(local_ctx, wep)
    if not S.exploit_on or not S.exploit_no_recoil then return end
    local now = globals.curtime()
    if now - S.exploit_no_recoil_last < 0.05 then return end
    S.exploit_no_recoil_last = now
    local r = weapon.get_recoil() or {}
    local angle_var = r.angle_variance or 0
    local mag_var = r.magnitude_variance or 0
    local base_pen = angle_var + mag_var
    local min_factor = clamp(1 - base_pen * 0.06, 0.3, 1.0)
    S.exploit_no_recoil_k = clamp(S.exploit_no_recoil_k * 0.96 + min_factor * 0.04, S.exploit_no_recoil_k_min, S.exploit_no_recoil_k_max)
end
local function adaptive_no_spread_tick(local_ctx, wep)
    if not S.exploit_on or not S.exploit_no_spread then return end
    local now = globals.curtime()
    if now - S.exploit_no_spread_last < 0.05 then return end
    S.exploit_no_spread_last = now
    local sp, inacc, total = wep_spread_ctx(wep)
    local min_factor = clamp(1 - total * 1.2, 0.2, 1.0)
    S.exploit_no_spread_k = clamp(S.exploit_no_spread_k * 0.96 + min_factor * 0.04, S.exploit_no_spread_k_min, S.exploit_no_spread_k_max)
end

local function exploit_tick()
    if not S.exploit_on then return end
    local now = globals.curtime()
    if now - S.last_exploit_ts < 0.05 then return end
    S.last_exploit_ts = now
    local local_ctx = get_local_ctx()
    local lp = local_ctx.player
    local wep = get_wep()
    adaptive_bhop_tick(local_ctx)
    adaptive_no_recoil_tick(local_ctx, wep)
    adaptive_no_spread_tick(local_ctx, wep)
    if S.exploit_auto_reload and wep then
        local ammo = weapon.get_ammo() or 0
        if ammo == 0 and not weapon.is_reloading() then
            if now - S.last_reload > 0.5 then
                S.last_reload = now
                if S.aud_on then sounds.play("bip", 0.3, 1.8) end
            end
        end
    end
    if S.exploit_silent_aim then
        local enemies = entity.get_enemies()
        for _, enemy in ipairs(enemies) do
            if entity.is_alive(enemy) then
                local enemy_pos = entity.get_player_position(enemy)
                if enemy_pos then
                    local to_local = local_ctx.pos - enemy_pos
                    local yaw = math.deg(math.atan2(to_local.X, to_local.Z))
                    plist.set(enemy, "Force body yaw value", yaw)
                    plist.set(enemy, "Override yaw offset", 0)
                    S.exploit_silent_target = get_slot(enemy)
                end
            end
        end
    end
    if S.exploit_freecam then
        if not input.is_cursor_unlocked() then input.unlock_cursor() end
        local mx, my = input.get_mouse_position and input.get_mouse_position() or nil, nil
        if mx and my then
            local ax, ay = mx, my
            if S.exploit_freecam_last > 0 then
                local dx = ax - (S.exploit_freecam_ax or ax)
                local dy = ay - (S.exploit_freecam_ay or ay)
                if math.abs(dx) > 0.5 or math.abs(dy) > 0.5 then
                    local new_yaw = norm_angle((local_ctx.yaw or 0) - dx * 0.1)
                    aa.override_yaw(new_yaw, "camera")
                end
            end
            S.exploit_freecam_ax = ax
            S.exploit_freecam_ay = ay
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
        local ct = rage.get_target()
        if ct and ct.slot and wep then
            local d = dist3(local_ctx.pos, ct.aim_point or ct.point or Vector3.new())
            if d > 800 and (wep.scope_level or 0) == 0 then
                if now - S.exploit_wait_ts > 0.5 then
                    S.exploit_wait_ts = now
                    if S.aud_on then sounds.play("bip", 0.2, 1.6) end
                end
            end
        end
    end
end

local function compute_exact_spread(local_ctx, wep, dist)
    local _, _, total = wep_spread_ctx(wep)
    local d = math.max(dist or 0, 1)
    local strength = clamp(S.comp_strength, 10, 200) / 100
    local k = S.comp_k or 1
    local sigma = (total / 2) * k / strength
    if S.exploit_no_spread then sigma = sigma / S.exploit_no_spread_k end
    if S.nospread_srv then sigma = sigma * 0.25 end
    S.comp_last_spread = total
    S.comp_last_sigma = sigma
    local sig_rad = math.rad(sigma)
    local p = {}
    for hb, r in pairs(HB_RADIUS) do
        local R_ang = math.atan(r / d)
        local prob
        if sig_rad <= 1e-6 then prob = 1
        else prob = 1 - math.exp(-(R_ang * R_ang) / (2 * sig_rad * sig_rad)) end
        p[hb] = prob
    end
    S.comp_last_p_head = p.head
    S.comp_last_p_body = math.max(p.chest, p.pelvis)
    S.comp_last_cone_ratio = (sig_rad > 1e-6) and (math.atan(HB_RADIUS.head / d) / sig_rad) or 99
    return { sigma = sigma, p = p, total = total }
end
local function exact_hc_requirement(hb, base_hc, comp)
    local ceiling = math.floor(((comp and comp.p[hb]) or 1) * 100)
    return math.min(base_hc, ceiling)
end
local function calc_multipoint_scale(hb, local_ctx, wep, dist, comp)
    if not S.auto_multipoint then return nil end
    local hc_avail = comp and comp.p[hb] or 1
    local hc_eff = clamp(hc_avail * 0.75, 0.15, 1.0)
    local dist_factor = clamp(1 - ((dist - 400) / 1800), 0, 1)
    local spd_factor = clamp(1 - (local_ctx.spd or 0) / 450, 0.35, 1)
    local wb_factor = S.cur_wb and 0.85 or 1.0
    return clamp(hc_eff * dist_factor * spd_factor * wb_factor, 0.15, 1.0)
end
local function get_info_cached(slot, enemy)
    local now = globals.curtime()
    local c = DB[slot]
    if c and c.cache and now - c.ts < 0.1 then return c.cache end
    local info = entity.get_info(enemy) or {}
    local anim = entity.get_anim_state(enemy) or {}
    local pos = entity.get_player_position(enemy) or Vector3.new()
    local vel = entity.get_player_velocity(enemy) or Vector3.new()
    local hp = entity.get_player_health(enemy) or 100
    local armor = entity.get_player_armor(enemy) or 0
    local spd = entity.get_player_speed(enemy) or 0
    local lby = entity.get_player_lby_deg(enemy) or 0
    local twist = entity.get_player_twist_deg(enemy) or 0
    local eye_y = anim.eye_angles_y or 0
    local eye_x = anim.eye_angles_x or 0
    local goal = anim.goal_feet_yaw or 0
    local torso = anim.torso_yaw or 0
    local duck = anim.duck_amount or 0
    local desync = anim.desync or 0
    local cache = {ts=now, info=info, anim=anim, pos=pos, vel=vel,
        hp=hp, armor=armor, spd=spd, lby=lby, twist=twist,
        eye_y=eye_y, eye_x=eye_x, goal=goal, torso=torso,
        duck=duck, desync=desync}
    if not DB[slot] then
        DB[slot] = {tdb = {
            misses=0, hits=0, last_yaw=0, last_stage=1, last_mode="Auto",
            miss_by_angle={}, hit_by_angle={},
            last_shot_ts=0, last_hit_ts=0, last_dist=0,
            last_reason="default", last_hc=0, last_dmg=0, last_hb="head",
            last_cover=0, last_enemy_sees=false, last_side=0, last_score=0,
            last_wb=false, last_wb_walls=0, last_block=false, last_block_reason="",
            last_mp_scale=0.5, last_hc_boost=0, last_revert_ts=0,
            last_peek_state="idle", last_peek_score=0,
        }}
    end
    DB[slot].cache = cache
    DB[slot].ts = now
    return cache
end
local function get_local_ctx()
    local lp = update_local_player()
    if not lp then return {pos=Vector3.new(),eye=Vector3.new(0,1.5,0),vel=Vector3.new(),spd=0,hp=100,pitch=0,yaw=0} end
    local lpos = entity.get_player_position(lp) or Vector3.new()
    local lvel = entity.get_player_velocity(lp) or Vector3.new()
    local lspd = entity.get_player_speed(lp) or 0
    local lhp = entity.get_player_health(lp) or 100
    local pitch, yaw = client.get_pitch_yaw()
    local p_deg = math.deg(pitch or 0)
    local y_deg = math.deg(yaw or 0)
    local eye = try(client.eye_position) or (lpos + Vector3.new(0, 1.5, 0))
    return {player=lp, pos=lpos, eye=eye, vel=lvel, spd=lspd, hp=lhp, pitch=p_deg, yaw=y_deg}
end
local function is_enemy_dangerous(enemy, local_ctx)
    if not entity.is_alive(enemy) then return false, 0 end
    local enemy_pos = entity.get_player_position(enemy) or Vector3.new()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local head = hitbox_pos(enemy, "head") or (enemy_pos + Vector3.new(0, 1.5, 0))
    local f = trace.line(eye, head)
    if f and f >= 0.999 then return true, dist3(eye, head) end
    return false, 99999
end

local function peek_track_update(slot, enemy, local_ctx)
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
    local enemy_pos = entity.get_player_position(enemy) or Vector3.new()
    local enemy_vel = entity.get_player_velocity(enemy) or Vector3.new()
    local enemy_spd = entity.get_player_speed(enemy) or 0
    tr.last_pos = enemy_pos
    tr.last_ts = now
    table.insert(tr.pos_history, { pos = enemy_pos, ts = now, vel = enemy_vel })
    while #tr.pos_history > 8 do table.remove(tr.pos_history, 1) end
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local head = hitbox_pos(enemy, "head") or (enemy_pos + Vector3.new(0, 1.5, 0))
    local chest = hitbox_pos(enemy, "chest") or (enemy_pos + Vector3.new(0, 0.6, 0))
    local f_head = trace.line(eye, head) or 1.0
    local f_chest = trace.line(eye, chest) or 1.0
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
    local peeking = false
    local peeking_dir = nil
    local peak_reason = nil
    if tr.invisible_frames >= 2 and tr.visible_frames >= 1 then
        peeking = true
        peak_reason = "emerged"
        if enemy_spd > 30 then peeking_dir = math.deg(math.atan2(enemy_vel.X, enemy_vel.Z)) end
    end
    if los_visible and enemy_spd > 80 and tr.visible_frames >= 2 then
        peeking = true
        if not peak_reason then peak_reason = "moving_visible" end
        if enemy_spd > 30 then peeking_dir = math.deg(math.atan2(enemy_vel.X, enemy_vel.Z)) end
    end
    local predict_peek = false
    if not los_visible and enemy_spd > 100 then
        local time_since_invis = now - (tr.last_exposure or now)
        if time_since_invis < 0.6 and time_since_invis > 0.05 then
            local predict_pos = enemy_pos + enemy_vel * 0.4
            local f_pred_head = trace.line(eye, predict_pos + Vector3.new(0, 1.5, 0))
            local f_pred_chest = trace.line(eye, predict_pos + Vector3.new(0, 0.6, 0))
            if (f_pred_head and f_pred_head >= 0.999) or (f_pred_chest and f_pred_chest >= 0.999) then
                predict_peek = true
                peeking = true
                if not peak_reason then peak_reason = "predicted" end
                if enemy_spd > 30 then peeking_dir = math.deg(math.atan2(enemy_vel.X, enemy_vel.Z)) end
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
        if tr.state == "detected" and now - tr.state_timer > 0.8 then
            tr.state = "idle"
        end
    end
    tr.last_update = now
    return tr
end
local function check_any_enemy_peeking(local_ctx)
    local enemies = entity.get_enemies()
    local best = nil
    local best_score = 0
    local any_detected = false
    local detected_slot = nil
    for _, enemy in ipairs(enemies) do
        if entity.is_alive(enemy) then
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
local function compute_anti_aimbot_score(local_ctx)
    if not S.anti_aimbot then return 0 end
    local score = 0
    local enemies = entity.get_enemies()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    for _, enemy in ipairs(enemies) do
        if entity.is_alive(enemy) then
            local enemy_eye = hitbox_pos(enemy, "head")
            if enemy_eye then
                local enemy_eye_angles_y = try(entity.get_prop, enemy, "eye_angles_y") or 0
                local to_local = local_ctx.pos - enemy_eye
                local local_yaw = math.deg(math.atan2(to_local.X, to_local.Z))
                local aim_diff = math.abs(angle_diff(enemy_eye_angles_y, local_yaw))
                local dist = dist3(local_ctx.pos, enemy_eye)
                local weight = 1.0
                if dist < 600 then weight = 1.8
                elseif dist < 1200 then weight = 1.3 end
                if aim_diff < 10 then score = score + 2.0 * weight
                elseif aim_diff < 25 then score = score + 1.0 * weight
                elseif aim_diff < 45 then score = score + 0.5 * weight end
                local f = trace.line(enemy_eye, eye)
                if f and f >= 0.999 then score = score + 1.5 * weight
                else score = score + 0.3 * weight end
            end
        end
    end
    return score
end

local function measure_wall_thickness(eye, target_pos)
    if not S.wallbang_smart_score then return 1, 1 end
    local dx = target_pos.X - eye.X
    local dy = target_pos.Y - eye.Y
    local dz = target_pos.Z - eye.Z
    local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
    if dist < 1 then return 1, 1 end
    local dir = Vector3.new(dx/dist, dy/dist, dz/dist)
    local origin = eye
    local remaining = dist
    local walls = 0
    local total_thickness = 0
    for _ = 1, S.wallbang_max_walls + 2 do
        local step = math.min(remaining, 5)
        local probe = origin + dir * step
        local f, hit_ent, hit_pos = trace.line(origin, probe)
        if f and f < 0.999 and hit_pos then
            walls = walls + 1
            local seg_start = hit_pos
            local seg_dist = 0
            local probe2 = seg_start + dir * 0.5
            while seg_dist < 200 do
                local f2 = trace.line(seg_start, probe2)
                if f2 and f2 >= 0.999 then break end
                probe2 = probe2 + dir * 0.5
                seg_dist = seg_dist + 0.5
            end
            total_thickness = total_thickness + seg_dist
            origin = probe2
            remaining = remaining - step - seg_dist
            if remaining <= 0 then break end
        else
            origin = probe
            remaining = remaining - step
        end
    end
    local avg_thickness = walls > 0 and (total_thickness / walls) or 0
    return walls, avg_thickness
end
local function calc_dynamic_min_dmg(hb, base_ratio, enemy_hp, enemy_armor, dist, wep, wb, valid_wb, wall_thickness)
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
local function calc_dynamic_hc(hb, base_hc, comp, enemy_hp, dist, wep, lag_comp_boost)
    local p = comp and comp.p[hb] or 1
    local ceiling = math.floor(p * 100)
    local hc = math.min(base_hc, ceiling)
    if enemy_hp and enemy_hp < 40 then hc = hc - 5 end
    if enemy_hp and enemy_hp < 20 then hc = hc - 10 end
    if dist and dist > wep_max_dist(wep) * 0.8 then hc = hc + 5 end
    if lag_comp_boost then hc = hc + S.lag_comp_min_hc_boost end
    return clamp(hc, 5, 99)
end
local function is_valid_wallbang(dmg, wb, walls, dist, min_dmg, pen_power)
    if not S.wallbang then return false end
    if not wb then return false end
    if walls and walls > S.wallbang_max_walls then return false end
    if pen_power < S.wallbang_min_pen then return false end
    if dmg < min_dmg then return false end
    return true
end
local function record_lag_history(enemy, c)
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
local function check_lag_backtrack(enemy, c)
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
local function handle_revert_guard(e)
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
local function eval_target_hitboxes(enemy, c, local_ctx, wep, lag_boost)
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
    if S.force_hs then hb_pool = {"head"}
    elseif S.comp_last_cone_ratio >= 1.5 then hb_pool = {"chest", "pelvis", "head"}
    elseif c.duck > 0.7 then hb_pool = {"head", "chest"}
    elseif enemy_hp < 40 then hb_pool = {"head", "chest", "pelvis"}
    else hb_pool = {"head", "chest", "pelvis"} end
    local best = nil
    for _, hb in ipairs(hb_pool) do
        local dmg, wb, walls = rage.get_damage(eye, enemy, hb)
        dmg = dmg or 0 wb = wb or false walls = walls or 0
        if dmg > 0 then
            local hchk = rage.get_hitchance(enemy, hb) or 0
            local wall_thickness = 0
            local wall_count = walls
            if wb and S.wallbang_smart_score then
                local hb_world = hitbox_pos(enemy, hb) or c.pos
                wall_count, wall_thickness = measure_wall_thickness(eye, hb_world)
            end
            local dynamic_min_dmg = calc_dynamic_min_dmg(hb, S.base_min_dmg_ratio, enemy_hp, enemy_armor, d, wep, wb, nil, wall_thickness)
            local valid_wb = is_valid_wallbang(dmg, wb, wall_count, d, dynamic_min_dmg, pen_power)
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
                        if wall_thickness and wall_thickness < 4 then smart_mult = 2.2
                        elseif wall_thickness and wall_thickness < 10 then smart_mult = 1.8
                        else smart_mult = 1.2 end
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
                best = {hitbox=hb, dmg=dmg, hc=hchk, wb=wb, walls=wall_count,
                    dist=d, score=score, hc_needed=hc_needed,
                    valid_wb=valid_wb, min_dmg=dynamic_min_dmg, p=p,
                    wall_thickness=wall_thickness,
                    lag_comp_boosted=lag_boost or false}
            end
        end
    end
    return best
end
local function resolve_one_target(enemy, slot, local_ctx, wep, priority_boost)
    local c = get_info_cached(slot, enemy)
    local tdb = DB[slot].tdb
    record_lag_history(enemy, c)
    local lag_boost = check_lag_backtrack(enemy, c)
    plist.set(enemy, "Force body yaw", true)
    local chosen_yaw = 0
    local chosen_mode = S.res_mode
    local chosen_score = 0
    local chosen_reason = "default"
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
            local baim_candidates = {86, -86, 90, -90, 0}
            local best_b = 86
            local best_bs = -99999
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
            local avg_miss_angle = 0
            local total_miss = 0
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
        local brute = {58, -58, 0, 86, -86}
        local stage = tdb.last_stage
        chosen_yaw = brute[((stage - 1) % #brute) + 1]
        chosen_mode = "Brute"
        chosen_reason = "brute_stage"
    end
    chosen_yaw = clamp(chosen_yaw, -86, 86)
    plist.set(enemy, "Override yaw offset", chosen_yaw)
    if c.info and c.info.pitch then
        plist.set(enemy, "Force pitch", true)
        plist.set(enemy, "Force pitch value", clamp(c.info.pitch, -89, 89))
    end
    if S.auto_baim and tdb.misses >= S.baim_after then
        local base_baim = 0
        if tdb.misses >= 5 then base_baim = 0.9
        elseif tdb.misses >= 3 then base_baim = 0.7
        elseif tdb.misses >= 2 then base_baim = 0.5
        else base_baim = 0.3 end
        if math.random() < base_baim then
            plist.set(enemy, "Override prefer body aim", "Force")
        else
            plist.set(enemy, "Override prefer body aim", "-")
        end
    else
        plist.set(enemy, "Override prefer body aim", "-")
    end
    if S.auto_safe then
        if tdb.misses >= 2 or c.hp < 50 then
            local safe_chance = 0
            if tdb.misses >= 4 then safe_chance = 0.9
            elseif tdb.misses >= 2 then safe_chance = 0.6
            else safe_chance = 0.3 end
            if math.random() < safe_chance then
                plist.set(enemy, "Override safe point", "Force")
            else
                plist.set(enemy, "Override safe point", "-")
            end
        else
            plist.set(enemy, "Override safe point", "-")
        end
    end
    local eval = eval_target_hitboxes(enemy, c, local_ctx, wep, lag_boost)
    local comp = compute_exact_spread(local_ctx, wep, eval and eval.dist or nil)
    if eval then
        tdb.last_dist = eval.dist
        tdb.last_dmg = eval.dmg
        tdb.last_hc = eval.hc
        tdb.last_hb = eval.hitbox
        tdb.last_wb = eval.wb
        tdb.last_wb_walls = eval.walls or 0
        tdb.last_wall_thickness = eval.wall_thickness or 0
        tdb.last_hc_boosted = eval.lag_comp_boosted
        if S.auto_dmg and eval.min_dmg then
            plist.set(enemy, "Override min damage", eval.min_dmg)
            S.cur_dmg = eval.min_dmg
        end
        if S.auto_hc then
            local hc_apply = S.base_hc
            if eval.hc_needed and eval.hc_needed > hc_apply then hc_apply = eval.hc_needed end
            if eval.wb and eval.valid_wb then hc_apply = hc_apply * 0.85 end
            if tdb.last_hc_boost then hc_apply = hc_apply + tdb.last_hc_boost end
            if S.exploit_no_recoil then
                local r = weapon.get_recoil() or {}
                local angle_var = r.angle_variance or 0
                local mag_var = r.magnitude_variance or 0
                local recoil_boost = clamp((angle_var + mag_var) * 2 * S.exploit_no_recoil_k, 0, 15)
                hc_apply = hc_apply + recoil_boost
            end
            if S.exploit_no_spread then
                local sp, inacc, total_sp = wep_spread_ctx(wep)
                hc_apply = hc_apply + clamp(total_sp * 20 / S.exploit_no_spread_k, 0, 20)
            end
            hc_apply = clamp(exact_hc_requirement(eval.hitbox, hc_apply, comp), 5, 99)
            for _, hb in ipairs({"head", "chest", "pelvis"}) do
                rage.override_hitbox_hitchance(hb, hc_apply)
            end
            S.cur_hc = hc_apply
        end
        if S.auto_hitbox then
            if eval.hitbox == "head" then
                plist.set(enemy, "Override hitboxes", {"head"})
            elseif eval.hitbox == "chest" then
                plist.set(enemy, "Override hitboxes", {"head", "chest"})
            else
                plist.set(enemy, "Override hitboxes", {"head", "chest", "pelvis"})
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
    end
    if c.hp and c.hp <= 25 then
        plist.set(enemy, "High priority", true)
    else
        plist.set(enemy, "High priority", false)
    end
    tdb.last_yaw = chosen_yaw
    tdb.last_mode = chosen_mode
    tdb.last_reason = chosen_reason
    tdb.last_score = chosen_score + (priority_boost or 0)
    S.cur_mode = chosen_mode
    S.cur_angle = chosen_yaw
    S.cur_hitbox = tdb.last_hb
    S.cur_wb = tdb.last_wb
    S.cur_wb_walls = tdb.last_wb_walls
    return tdb.last_score
end
local function resolver_tick()
    if not S.res_on then plist.reset_all() return end
    local local_ctx = get_local_ctx()
    local enemies = entity.get_enemies()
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
        try(mod(rage, "override_hitbox_priority"), {"head", "chest", "pelvis"})
    end
    if S.anti_peek then
        check_any_enemy_peeking(local_ctx)
    end
    if S.anti_aimbot then
        S.anti_aimbot_score = compute_anti_aimbot_score(local_ctx)
    end
    if S.lag_comp then
        for _, enemy in ipairs(enemies) do
            if entity.is_alive(enemy) then
                local slot = get_slot(enemy)
                local c = get_info_cached(slot, enemy)
                record_lag_history(enemy, c)
            end
        end
    end
    local candidates = {}
    for _, enemy in ipairs(enemies) do
        if entity.is_alive(enemy) then
            local slot = get_slot(enemy)
            local c = get_info_cached(slot, enemy)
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
            resolve_one_target(c.enemy, c.slot, local_ctx, wep, boost)
        end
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
        if not entity.is_alive(enemy) then
            DB[slot] = nil
            H[slot] = nil
            PEEK_TRACK[slot] = nil
            S.lag_comp_history[slot] = nil
        elseif not targeted_slots[slot] then
            if not DB[slot] then get_info_cached(slot, enemy) end
            try(mod(plist, "reset"), enemy)
        end
    end
    rage.override_enabled(true)
end
local function get_relative_yaw_to(enemy, local_ctx)
    local enemy_pos = entity.get_player_position(enemy)
    if not enemy_pos then return nil end
    local diff = enemy_pos - local_ctx.pos
    return math.deg(math.atan2(diff.X, diff.Z))
end
local function anti_aim_tick()
    if not S.aa_on then aa.reset() return end
    local local_ctx = get_local_ctx()
    local anti_peek_active = S.anti_peek and S.anti_peek_state == "detected"
    local anti_aimbot_active = S.anti_aimbot and (S.anti_aimbot_score or 0) >= 3.0
    if S.aa_pitch_mode == "Auto" then
        local ct = rage.get_target()
        if ct and ct.point then
            local diff = ct.point - local_ctx.pos
            local pitch = math.deg(math.atan2(diff.Y, math.sqrt(diff.X * diff.X + diff.Z * diff.Z)))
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
        local ct = rage.get_target()
        if ct and ct.slot then
            local e = entity.get_player(ct.slot)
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
        aa.override_yaw_modifier(function(tick, base)
            return math.sin(tick * 0.4) * 35 + math.cos(tick * 0.7) * 20 + (math.random() - 0.5) * 12
        end)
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
    aa.override_extended_angles_enabled(true)
    aa.override_extended_angles(math.sin(globals.curtime() * 2.2) * 30)
    aa.override_fake_lag(true)
    if anti_peek_active or anti_aimbot_active then
        local now = globals.curtime()
        local peeker_slot = S.anti_peek_enemy_slot
        local peeker_enemy = nil
        if peeker_slot then
            for _, e in ipairs(entity.get_enemies()) do
                if get_slot(e) == peeker_slot and entity.is_alive(e) then
                    peeker_enemy = e
                    break
                end
            end
        end
        if peeker_enemy then
            local peeker_pos = entity.get_player_position(peeker_enemy) or Vector3.new()
            local to_peeker = peeker_pos - local_ctx.pos
            local peeker_yaw = math.deg(math.atan2(to_peeker.X, to_peeker.Z))
            local peeker_vel = entity.get_player_velocity(peeker_enemy) or Vector3.new()
            local peeker_spd = entity.get_player_speed(peeker_enemy) or 0
            local bias = S.anti_peek_angle_deg
            if peeker_spd > 80 then
                local move_yaw = math.deg(math.atan2(peeker_vel.X, peeker_vel.Z))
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
            local enemies = entity.get_enemies()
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
    end
    if S.aa_def then
        local enemies = entity.get_enemies()
        local in_danger = false
        local closest_e = nil
        local closest_d = 99999
        for _, e in ipairs(enemies) do
            local danger, d = is_enemy_dangerous(e, local_ctx)
            if danger then
                in_danger = true
                if d < closest_d then closest_d = d closest_e = e end
            end
        end
        if in_danger and rage.is_double_tap_charged() then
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
local function weapon_tick()
    local wep = get_wep()
    if not wep then return end
    if S.last_wep and wep.id ~= S.last_wep then
        client.log(`[HvH] Switched to {wep.name}`)
        if S.aud_on then sounds.play("click", 0.4, 1.2) end
    end
    S.last_wep = wep.id
    local ammo = weapon.get_ammo() or 0
    local max_ammo = weapon.get_max_ammo() or 0
    if ammo == 0 and not weapon.is_reloading() then
        local now = globals.curtime()
        if now - S.last_reload > 1.0 then
            S.last_reload = now
            if S.aud_on then sounds.play("bip", 0.5, 1.5) end
        end
    end
    if ammo == max_ammo and max_ammo > 0 and S.last_ammo > 0 and S.last_ammo < max_ammo then
        if S.aud_on then sounds.play("ding", 0.3, 1.0) end
    end
    local seed = weapon.get_seed() or 0
    if seed ~= S.last_seed then S.last_seed = seed end
    S.last_ammo = ammo
end
local function setup_events()
    client.set_event_callback("aim_fire", function(e)
        S.shots = S.shots + 1
        local slot = e.target or 0
        local c = DB[slot]
        if c and c.tdb then c.tdb.last_shot_ts = globals.curtime() end
        S.comp_shot_spread = S.comp_last_spread
        S.comp_shot_p_head = S.comp_last_p_head
        S.comp_shot_sigma = S.comp_last_sigma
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
        if e.wb then S.wb = S.wb + 1 end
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
                if pos then sounds.play_spatial(S.aud_hs, pos, 0.8, S.aud_pitch / 100)
                else sounds.play(S.aud_hs, 0.8, S.aud_pitch / 100) end
            else
                sounds.play(S.aud_hs, 0.8, S.aud_pitch / 100)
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
            if e.reason == "occlusion" then
                handle_revert_guard(e)
            end
        end
        if e.reason == "spread" then
            local p_shot = S.comp_shot_p_head or 1
            local residual = 1 - p_shot
            local k = S.comp_k or 1
            S.comp_k = clamp(k * (1 + math.max(residual, 0.05)), 1, 3)
            S.comp_boost_ts = globals.curtime()
        end
    end)
    client.set_event_callback("round_start", function(e)
        for k, c in pairs(DB) do if c.tdb then c.tdb.misses = 0 end end
        table.clear(H)
        table.clear(PEEK_TRACK)
        table.clear(S.lag_comp_history)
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
                chat.say(msg)
            end
        end
        if S.aud_on then sounds.play(S.aud_ks, 0.9, 1.0) end
    end)
    client.set_event_callback("shutdown", function()
        aa.reset()
        plist.reset_all()
        try(mod(chams, "clear_overrides"))
        try(mod(rage, "reset"))
        try(function() if V3D.box then V3D.box:Destroy() V3D.box = nil end end)
        try(mod(render, "clear"))
        clantag.reset()
        sounds.reset_hitsound()
        sounds.reset_killsound()
        for i = 1, 10 do
            if HUD["t" .. i] then HUD["t" .. i]:Remove() end
        end
        HUD_INIT = false
        table.clear(DB)
        table.clear(H)
        table.clear(WEP_INFO)
        table.clear(PEEK_TRACK)
        table.clear(S.lag_comp_history)
        client.log("[HvH] Clean shutdown")
    end)
end
local function chat_setup()
    chat.on_message(function(sender, text, isTeam, channel)
        if not S.chat_on then return end
        if sender == client.get_local_player_name() then return end
        if text == "!stats" then
            local total = S.hits + S.miss
            local acc = total > 0 and math.floor(S.hits / total * 100) or 0
            chat.say(string.format("HvH Stats: %d hits / %d miss (%d%%) | HS: %d | WB: %d",
                S.hits, S.miss, acc, S.hs, S.wb))
        elseif text == "!mode" then
            chat.say(string.format("Mode: %s | HC: %d%% | DMG: %d | HB: %s | MP: %.2f | MT: %d",
                S.cur_mode, math.floor(S.cur_hc), math.floor(S.cur_dmg),
                S.cur_hitbox, S.cur_mp_scale or 0.5, S.cur_multi_count or 1))
        elseif text == "!peek" then
            chat.say(string.format("AntiPeek: %s | Score %.1f | Slot %s",
                S.anti_peek_state, S.anti_peek_detect_score or 0,
                tostring(S.anti_peek_enemy_slot or "none")))
        elseif text == "!help" then
            chat.say("!stats !mode !peek !help")
        end
    end)
end
local function build_ui()
    local tab = menu.new_tab("HvH Auto", "rbxassetid://10734975692")
    local res_sec = tab:new_section("Resolver", "Left")
    local aa_sec = tab:new_section("Anti-Aim", "Left")
    local multi_sec = tab:new_section("Multi & Lag", "Left")
    local exp_sec = tab:new_section("Exploit", "Right")
    local aud_sec = tab:new_section("Audio", "Right")
    local misc_sec = tab:new_section("Misc", "Right")
    local res_on = res_sec:new_toggle("Enable Resolver", S.res_on, function(v) S.res_on = v end)
    local res_mode = res_sec:new_combobox("Mode", {"Auto", "Freestanding", "Adaptive", "Brute"}, S.res_mode, function(v) S.res_mode = v end)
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
    local wallbang = res_sec:new_toggle("Wallbang", S.wallbang, function(v) S.wallbang = v end)
    local wb_walls = res_sec:new_slider("Max Walls", 1, 10, S.wallbang_max_walls, 0, "", function(v) S.wallbang_max_walls = v end)
    local wb_pen = res_sec:new_slider("Min Pen Power", 0, 100, S.wallbang_min_pen * 100, 0, "%", function(v) S.wallbang_min_pen = v / 100 end)
    local wb_lethal = res_sec:new_toggle("WB Prefer Lethal", S.wallbang_prefer_lethal, function(v) S.wallbang_prefer_lethal = v end)
    local wb_thin = res_sec:new_toggle("WB Smart Thin", S.wallbang_thin_prefer, function(v) S.wallbang_thin_prefer = v end)
    local wb_smart = res_sec:new_toggle("WB Smart Score", S.wallbang_smart_score, function(v) S.wallbang_smart_score = v end)
    local wb_penalty = res_sec:new_slider("WB Thick Penalty", 0, 100, S.wallbang_thickness_penalty * 100, 0, "%", function(v) S.wallbang_thickness_penalty = v / 100 end)
    local spread_comp = res_sec:new_toggle("Spread Comp", S.spread_comp, function(v) S.spread_comp = v end)
    local comp_strength = res_sec:new_slider("Comp Strength", 10, 200, S.comp_strength, 0, "%", function(v) S.comp_strength = v end)
    local native_sync = res_sec:new_toggle("Native Resolver Sync", S.native_sync, function(v) S.native_sync = v end)
    local aa_on = aa_sec:new_toggle("Enable AA", S.aa_on, function(v) S.aa_on = v end)
    local aa_pitch = aa_sec:new_combobox("Pitch", {"Auto", "Down", "Up", "Zero"}, S.aa_pitch_mode, function(v) S.aa_pitch_mode = v end)
    local aa_yaw = aa_sec:new_combobox("Yaw", {"Auto", "Back", "Side", "Random"}, S.aa_yaw_mode, function(v) S.aa_yaw_mode = v end)
    local aa_desync = aa_sec:new_slider("Desync Limit", 0, 86, S.aa_desync, 0, "°", function(v) S.aa_desync = v end)
    local aa_lag = aa_sec:new_slider("Fake Lag Ticks", 0, 14, S.aa_lag, 0, "t", function(v) S.aa_lag = v end)
    local aa_var = aa_sec:new_slider("Lag Variability", 0, 100, S.aa_var, 0, "%", function(v) S.aa_var = v end)
    local aa_jitter = aa_sec:new_toggle("Jitter", S.aa_jitter, function(v) S.aa_jitter = v end)
    local aa_def = aa_sec:new_toggle("Defensive DT", S.aa_def, function(v) S.aa_def = v end)
    local aa_inv = aa_sec:new_toggle("Invert Side", S.aa_inv, function(v)
        S.aa_inv = v
        aa.override_inverter(v)
    end)
    local anti_peek = aa_sec:new_toggle("Anti-Peek", S.anti_peek, function(v) S.anti_peek = v end)
    local anti_peek_angle = aa_sec:new_slider("Anti-Peek Angle", 30, 180, S.anti_peek_angle_deg, 0, "°", function(v) S.anti_peek_angle_deg = v end)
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
        if not v then clantag.reset() end
    end)
    local tag_text = misc_sec:new_textbox("Tag Text", "text", S.tag_text, function(v) S.tag_text = v end)
    local tag_anim = misc_sec:new_combobox("Animation", {"Static", "Marquee", "Typewriter"}, S.tag_anim, function(v) S.tag_anim = v end)
    local tag_speed = misc_sec:new_slider("Tag Speed", 100, 1000, S.tag_speed, 0, "ms", function(v) S.tag_speed = v end)
    local aud_on = aud_sec:new_toggle("Enable Audio", S.aud_on, function(v) S.aud_on = v end)
    local aud_hs = aud_sec:new_combobox("Hitsound", sounds.get_hitsound_names(), S.aud_hs, function(v)
        S.aud_hs = v
        sounds.override_hitsound(v, 1.0, S.aud_pitch / 100)
    end)
    local aud_ks = aud_sec:new_combobox("Killsound", sounds.get_hitsound_names(), S.aud_ks, function(v)
        S.aud_ks = v
        sounds.override_killsound(v, 1.0, 1.0)
    end)
    local aud_spatial = aud_sec:new_toggle("Spatial Hit", S.aud_spatial, function(v) S.aud_spatial = v end)
    local aud_pitch = aud_sec:new_slider("Pitch", 50, 200, S.aud_pitch, 0, "%", function(v) S.aud_pitch = v end)
    local chat_kill = misc_sec:new_toggle("Kill Say", S.chat_kill, function(v) S.chat_kill = v end)
    local reset_btn = misc_sec:new_button("Reset Resolver State", function()
        plist.reset_all()
        table.clear(H)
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
        chat.say(string.format("HvH: %d hits / %d miss (%d%%) | HS: %d | WB: %d",
            S.hits, S.miss, acc, S.hs, S.wb))
    end)
    local tag_test = misc_sec:new_button("Apply Clantag", function()
        if S.tag_on and S.tag_text ~= "" then
            clantag.set(S.tag_text, string.lower(S.tag_anim), S.tag_speed / 1000)
            notify("Clantag", "Applied: " .. S.tag_text, 1.5, false)
        end
    end)
    return {
        res_on=res_on, res_mode=res_mode, baim_after=baim_after,
        auto_baim=auto_baim, auto_safe=auto_safe, auto_dmg=auto_dmg,
        auto_hitbox=auto_hitbox, auto_hc=auto_hc, auto_mp=auto_mp,
        force_hs=force_hs, force_hc=force_hc, base_hc=base_hc, base_min_dmg=base_min_dmg,
        wallbang=wallbang, wb_walls=wb_walls, wb_pen=wb_pen, wb_lethal=wb_lethal,
        wb_thin=wb_thin, wb_smart=wb_smart, wb_penalty=wb_penalty,
        spread_comp=spread_comp, comp_strength=comp_strength,
        native_sync=native_sync,
        aa_on=aa_on, aa_pitch=aa_pitch, aa_yaw=aa_yaw, aa_desync=aa_desync,
        aa_lag=aa_lag, aa_var=aa_var, aa_jitter=aa_jitter, aa_def=aa_def, aa_inv=aa_inv,
        anti_peek=anti_peek, anti_peek_angle=anti_peek_angle, anti_peek_frames=anti_peek_frames,
        anti_peek_choke=anti_peek_choke, anti_aimbot=anti_aimbot,
        multi_t=multi_t, multi_n=multi_n,
        lag_comp=lag_comp, lag_ticks=lag_ticks, lag_hc=lag_hc, lag_timeout=lag_timeout,
        rev_guard=rev_guard,
        exp_on=exp_on, exp_norecoil=exp_norecoil, exp_nospread=exp_nospread,
        exp_silent=exp_silent, exp_freecam=exp_freecam,
        exp_autoscope=exp_autoscope, exp_autoreload=exp_autoreload,
        exp_bhop=exp_bhop, exp_bhop_touch=exp_bhop_touch,
        exp_bhop_key=exp_bhop_key, exp_bhop_thresh=exp_bhop_thresh,
        tag_on=tag_on, tag_text=tag_text, tag_anim=tag_anim, tag_speed=tag_speed,
        aud_on=aud_on, aud_hs=aud_hs, aud_ks=aud_ks, aud_spatial=aud_spatial, aud_pitch=aud_pitch,
        chat_kill=chat_kill, reset_btn=reset_btn, stats_btn=stats_btn, tag_test=tag_test,
    }
end
local function keybind_setup(ui)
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
local function update_tag()
    if not S.tag_on then clantag.reset() return end
    if not S.tag_text or S.tag_text == "" then clantag.reset() return end
    clantag.set(S.tag_text, string.lower(S.tag_anim), S.tag_speed / 1000)
end
local function main_tick()
    local now = globals.curtime()
    if now - LAST_TICK < S.tick_interval then return end
    LAST_TICK = now
    S.peek_predicted = false
    do
        local leye = try(client.eye_position)
        if leye then
            local enemies = entity.get_enemies()
            for _, e in ipairs(enemies) do
                if entity.is_alive(e) then
                    local fut = try(mod(movement, "predict_position"), e, 12)
                    if fut then
                        local cur = entity.get_player_position(e)
                        local f_frac = try(trace.line, leye, fut)
                        local c_frac = cur and try(trace.line, leye, cur)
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
end
local function paint_tick(dt)
    init_hud()
    local ct = rage.get_target()
    local line1 = ""
    local line2 = ""
    if ct and ct.slot then
        local c = DB[ct.slot]
        if c and c.tdb then
            local tdb = c.tdb
            line1 = string.format("TGT %s | YAW %d° | %s | MISS %d | DMG %d | HC %d%% | HB %s | MP %.2f",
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
        local choke = aa.is_fake_lag_choking()
        local info = try(mod(aa, "get_info")) or {}
        local mode_aa = S.anti_peek_state == "detected" and "ANTI-PEEK" or (S.anti_aimbot_score >= 3 and "ANTI-AIM" or "NORMAL")
        set_hud(3, string.format("AA %d° [%s] %s | CHOKE %s | RE %d FA %d",
            S.aa_desync, S.aa_inv and "R" or "L", mode_aa,
            choke and "Y" or "N",
            math.floor(info.real_yaw or 0), math.floor(info.fake_yaw or 0)), 240, 60, 70)
    else
        set_hud(3, "AA OFF", 120, 120, 120)
    end
    set_hud(4, string.format("SHOTS %d | HITS %d | MISS %d | HS %d | WB %d | SP %.2f",
        S.shots, S.hits, S.miss, S.hs, S.wb, S.comp_last_spread or 0), 255, 200, 80)
    set_hud(5, string.format("SIGMA %.3f° | P(H) %.1f%% | P(B) %.1f%% | CONE %.2f | K %.3f | NR %.2f NS %.2f",
        S.comp_last_sigma or 0, (S.comp_last_p_head or 1) * 100,
        (S.comp_last_p_body or 1) * 100, S.comp_last_cone_ratio or 99, S.comp_k or 1,
        S.exploit_no_recoil_k, S.exploit_no_spread_k), 120, 220, 255)
    set_hud(6, string.format("CHOKE %d | NSPREAD %s | SHOT-SP %.2f",
        globals.choke_ticks and globals.choke_ticks() or 0,
        S.nospread_srv and "Y" or "N", S.comp_shot_spread or 0), 160, 160, 160)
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
    set_hud(7, string.format("PEEK %s | AIMBOT %.1f | MP %.2f | MIN %.0f",
        peeker_str, S.anti_aimbot_score or 0, S.cur_mp_scale or 0.5, S.cur_dmg or 0), 0, 255, 160)
    set_hud(8, string.format("MULTI %d/%d | LAGCOMP %s | REVGUARD %s | BHOP %s",
        S.cur_multi_count or 1, S.multi_target_max or 1,
        S.lag_comp and "ON" or "OFF",
        S.revert_guard and "ON" or "OFF",
        S.exploit_bhop and (is_touch_input() and "TOUCH" or "KB") or "OFF"), 200, 150, 255)
    set_hud(9, string.format("EXP NR=%.2f NS=%.2f SILENT=%s FREECAM=%s AUTOSCOPE=%s AUTORELOAD=%s",
        S.exploit_no_recoil_k, S.exploit_no_spread_k,
        S.exploit_silent_aim and "Y" or "N",
        S.exploit_freecam and "Y" or "N",
        S.exploit_auto_scope and "Y" or "N",
        S.exploit_auto_reload and "Y" or "N"), 255, 200, 120)
    if S.vis3d and ct and ct.aim_point then
        v3d_ensure()
        try(function() if V3D.box then V3D.box.CFrame = CFrame.new(ct.aim_point) V3D.box.Transparency = 0.3 end end)
    elseif V3D.box then
        try(function() V3D.box.Transparency = 1 end)
    end
end
local ERR_SHOWN = false
client.set_event_callback("paint", function(dt)
    local ok, err = pcall(paint_tick, dt)
    if not ok and not ERR_SHOWN then
        ERR_SHOWN = true
        client.log("[HvH] paint error: " .. tostring(err))
    end
end)
update_local_player()
local ui = build_ui()
setup_events()
chat_setup()
keybind_setup(ui)
local TICK_ERR = false
events.on_tick(function(...)
    local ok, err = pcall(main_tick, ...)
    if not ok and not TICK_ERR then
        TICK_ERR = true
        client.log("[HvH] tick error: " .. tostring(err))
    end
end)
update_tag()
try(mod(sounds, "override_hitsound"), S.aud_hs, 1.0, S.aud_pitch / 100)
try(mod(sounds, "override_killsound"), S.aud_ks, 1.0, 1.0)
notify({
    Title = "HvH Auto v11 Loaded",
    Text = "BHop Touch + Auto Adaptive NoRecoil/NoSpread",
    Duration = 3,
    Sound = true,
})
client.log("[HvH] v11 Loaded. BHop touch support + Adaptive auto-min NoRecoil/NoSpread (uses k factors).")
client.log("[HvH] Keys: Insert AA, Delete Res, X BAim, C Safe, V DT, H HS, J HC, B WB, F Invert, N SpreadComp, L LagComp, U MultiTarget, P SilentAim, K Freecam")