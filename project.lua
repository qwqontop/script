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
    wallbang_max_walls = 3,
    wallbang_min_pen = 0.5,
    wallbang_min_dmg_ratio = 0.5,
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
    anti_peek_detect_frames = 3,
    anti_peek_last_switch = 0,
    anti_peek_state = "idle",
    anti_peek_detect_score = 0,
    anti_peek_enemy_slot = nil,
    anti_aimbot = true,
    anti_aimbot_score = 0,
    grenade_helper = true,
    bullet_helper = true,
    terrain_helper = true,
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
    wep_ts = 0, wep_cache = nil,
    tick_interval = 0.015,
    native_sync = true,
    peek_pred_fire = true,
    vis3d = true,
    chams_on = false,
    peek_predicted = false,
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
local HELPER_CACHE = {}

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
    for i = 1, 8 do HUD["t" .. i] = Drawing.new("Text") end
    HUD_INIT = true
    for i = 1, 8 do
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

local HB_RADIUS = { head = 4.0, chest = 9.0, pelvis = 9.5 }
local function compute_exact_spread(local_ctx, wep, dist)
    local _, _, total = wep_spread_ctx(wep)
    local d = math.max(dist or 0, 1)
    local strength = clamp(S.comp_strength, 10, 200) / 100
    local k = S.comp_k or 1
    local sigma = (total / 2) * k / strength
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
    local hc_eff = clamp(hc_avail * 0.65, 0.25, 1.0)
    local dist_factor = clamp(1 - ((dist - 400) / 1600), 0, 1)
    local spd_factor = clamp(1 - (local_ctx.spd or 0) / 400, 0.4, 1)
    return clamp(hc_eff * dist_factor * spd_factor, 0.25, 1.0)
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
            last_mp_scale=0.5,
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
    if tr.invisible_frames >= 2 and tr.visible_frames >= 1 then
        peeking = true
        if enemy_spd > 30 then peeking_dir = math.deg(math.atan2(enemy_vel.X, enemy_vel.Z)) end
    end
    if los_visible and enemy_spd > 80 and tr.visible_frames >= 2 then
        peeking = true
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
                if enemy_spd > 30 then peeking_dir = math.deg(math.atan2(enemy_vel.X, enemy_vel.Z)) end
            end
        end
    end
    tr.peeking = peeking
    tr.peeking_dir = peeking_dir
    tr.predicted_peek = predict_peek
    if peeking then tr.exposed_score = math.min(tr.exposed_score + 1, 10)
    else tr.exposed_score = math.max(tr.exposed_score - 0.5, 0) end
    tr.last_update = now
    return tr
end
local function check_any_enemy_peeking(local_ctx)
    local enemies = entity.get_enemies()
    local best = nil
    local best_score = 0
    for _, enemy in ipairs(enemies) do
        if entity.is_alive(enemy) then
            local slot = get_slot(enemy)
            local tr = peek_track_update(slot, enemy, local_ctx)
            if tr.peeking then
                local d = dist3(local_ctx.pos, tr.last_pos or Vector3.new())
                local score = tr.exposed_score
                if tr.predicted_peek then score = score * 1.5 end
                if score > best_score then
                    best_score = score
                    best = { enemy = enemy, slot = slot, track = tr, dist = d, predicted = tr.predicted_peek }
                end
            end
        end
    end
    if best and best_score >= S.anti_peek_detect_frames then
        S.anti_peek_state = "danger"
        S.anti_peek_detect_score = best_score
        S.anti_peek_enemy_slot = best.slot
        return best
    else
        if S.anti_peek_state == "danger" then
            local now = globals.curtime()
            if now - (S.anti_peek_last_switch or 0) > 0.8 then
                S.anti_peek_state = "idle"
                S.anti_peek_detect_score = 0
                S.anti_peek_enemy_slot = nil
            end
        end
        return nil
    end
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

local function helper_build_grenade_spots(local_ctx)
    if not S.grenade_helper then return end
    local now = globals.curtime()
    if now - (HELPER_CACHE.grenade_last or 0) < 0.5 then return end
    HELPER_CACHE.grenade_last = now
    local spots = {}
    local wep = get_wep()
    local weapon_type = wep and tostring(wep.type or "") or ""
    if string.find(weapon_type, "Grenade") then
        local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
        local pitch_deg = local_ctx.pitch or 0
        local yaw_deg = local_ctx.yaw or 0
        local dir = Vector3.new(
            math.sin(math.rad(yaw_deg)) * math.cos(math.rad(pitch_deg)),
            math.sin(math.rad(pitch_deg)),
            math.cos(math.rad(yaw_deg)) * math.cos(math.rad(pitch_deg))
        )
        for i = 1, 20 do
            local step = i * 5
            local pos = eye + dir * step
            local f = trace.line(eye, pos)
            if f and f < 0.999 then
                table.insert(spots, { pos = pos, step = step, hit_fraction = f, ["type"] = "grenade_impact" })
                break
            end
            if i % 5 == 0 then
                table.insert(spots, { pos = pos, step = step, ["type"] = "grenade_marker" })
            end
        end
    end
    HELPER_CACHE.grenade_spots = spots
end
local function helper_build_bullet_spot(local_ctx)
    if not S.bullet_helper then S.bullet_helper_current = nil return end
    local enemies = entity.get_enemies()
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local target = nil
    local best_d = 99999
    for _, e in ipairs(enemies) do
        if entity.is_alive(e) then
            local head = hitbox_pos(e, "head")
            if head then
                local d = dist3(eye, head)
                if d < best_d then best_d = d target = { enemy = e, pos = head } end
            end
        end
    end
    if not target then S.bullet_helper_current = nil return end
    local wep = get_wep()
    local pen_power = wep_pen_power(wep)
    local dmg, wb, walls = rage.get_damage(eye, target.enemy, "head")
    local f = trace.line(eye, target.pos)
    S.bullet_helper_current = {
        enemy = target.enemy,
        pos = target.pos,
        dist = best_d,
        dmg = dmg or 0,
        wb = wb or false,
        walls = walls or 0,
        clear = f and f >= 0.999,
        pen_power = pen_power,
    }
end
local function helper_build_terrain_spots(local_ctx)
    if not S.terrain_helper then return end
    local now = globals.curtime()
    if now - (HELPER_CACHE.terrain_last or 0) < 1.0 then return end
    HELPER_CACHE.terrain_last = now
    local spots = {}
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local yaw_deg = local_ctx.yaw or 0
    for _, offset in ipairs({ -90, -45, 0, 45, 90 }) do
        local test_yaw = norm_angle(yaw_deg + offset)
        local dir = Vector3.new(math.sin(math.rad(test_yaw)), 0, math.cos(math.rad(test_yaw)))
        local start = eye + dir * 1.0
        local finish = start + dir * 60
        local f = trace.line(start, finish)
        if f and f < 0.999 then
            table.insert(spots, { pos = start + dir * (f * 60), yaw = test_yaw, dist = f * 60, ["type"] = "terrain_wall" })
        end
    end
    HELPER_CACHE.terrain_spots = spots
end

local function compute_freestanding_angle(enemy_pos, local_ctx, info_cached)
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local to_enemy = enemy_pos - eye
    local base_yaw = math.deg(math.atan2(to_enemy.X, to_enemy.Z))
    local enemy_eye = enemy_pos + Vector3.new(0, 1.5, 0)
    local best_yaw = base_yaw + 180
    local best_score = -99999
    local best_cover = 0
    local best_enemy_sees = false
    local best_side = 0
    for deg = -180, 170, 15 do
        local cand_yaw = norm_angle(base_yaw + deg)
        local dir = Vector3.new(math.sin(math.rad(cand_yaw)), 0, math.cos(math.rad(cand_yaw)))
        local cover_score = 0
        local start = eye + Vector3.new(0, 0.2, 0) + dir * 0.5
        local finish = start + dir * 40
        local f = trace.line(start, finish)
        if f and f < 0.999 then cover_score = (1.0 - f) * 40 end
        local enemy_sees = false
        local check_head = eye + dir * 1.5 + Vector3.new(0, 0.5, 0)
        local f_enemy = trace.line(enemy_eye, check_head)
        if f_enemy and f_enemy >= 0.999 then enemy_sees = true end
        local facing_enemy = math.abs(angle_diff(cand_yaw, base_yaw)) < 45
        local facing_away = math.abs(angle_diff(cand_yaw, base_yaw + 180)) < 45
        local facing_side = not facing_enemy and not facing_away
        local score = cover_score * 3.0
        if enemy_sees then score = score - 200.0 end
        if facing_enemy then score = score - 50.0 end
        if facing_away then score = score + 20.0 end
        if facing_side then score = score + 25.0 end
        if info_cached then
            local enemy_eye_y = info_cached.eye_y or 0
            local rel = math.abs(angle_diff(cand_yaw, enemy_eye_y))
            if rel < 30 then score = score - 40 end
            if rel > 150 then score = score + 15 end
            if info_cached.duck and info_cached.duck > 0.7 then score = score + cover_score * 1.5 end
        end
        if score > best_score then
            best_score = score
            best_yaw = cand_yaw
            best_cover = cover_score
            best_enemy_sees = enemy_sees
            best_side = deg
        end
    end
    return best_yaw, best_score, best_cover, best_enemy_sees, best_side
end
local function compute_desync_target_yaw(enemy, enemy_pos, local_ctx, info_cached)
    local eye = local_ctx.eye or (local_ctx.pos + Vector3.new(0, 1.5, 0))
    local to_enemy = enemy_pos - eye
    local look_yaw = math.deg(math.atan2(to_enemy.X, to_enemy.Z))
    local lby = info_cached.lby or 0
    local twist = info_cached.twist or 0
    local desync = info_cached.desync or 0
    local eye_y = info_cached.eye_y or 0
    local goal = info_cached.goal or 0
    local torso = info_cached.torso or 0
    local duck = info_cached.duck or 0
    local spd = info_cached.spd or 0
    local vel = info_cached.vel or Vector3.new()
    local hp = info_cached.hp or 100
    local candidates = {}
    local function add(a)
        for _, v in ipairs(candidates) do
            if math.abs(angle_diff(a, v)) < 5 then return end
        end
        table.insert(candidates, norm_angle(a))
    end
    add(lby) add(lby+58) add(lby-58) add(lby+86) add(lby-86)
    add(lby+twist) add(eye_y) add(goal) add(torso)
    add(look_yaw+180) add(look_yaw+90) add(look_yaw-90) add(look_yaw)
    add(0) add(90) add(-90) add(180)
    if desync > 0 then add(lby+desync) end
    if desync < 0 then add(lby+desync) end
    if spd > 100 and vel.Magnitude > 50 then
        local move_yaw = math.deg(math.atan2(vel.X, vel.Z))
        add(move_yaw) add(move_yaw+90) add(move_yaw-90) add(move_yaw+180)
    end
    if duck > 0.5 then add(lby+60) add(lby-60) end
    local best = candidates[1]
    local best_score = -99999
    local best_reason = "default"
    for _, cand in ipairs(candidates) do
        local score = 0
        local reasons = {}
        local cand_dir = Vector3.new(math.sin(math.rad(cand)), 0, math.cos(math.rad(cand)))
        local head_world = eye + cand_dir * 1.5
        local enemy_eye = enemy_pos + Vector3.new(0, 1.6, 0)
        local f = trace.line(enemy_eye, head_world)
        if f and f < 0.999 then score = score + 100 table.insert(reasons, "occluded") end
        score = score + math.abs(angle_diff(cand, lby)) * 1.2
        score = score + math.abs(angle_diff(cand, lby + twist)) * 0.8
        score = score - math.abs(angle_diff(cand, goal)) * 1.5
        if desync > 5 and cand > lby then score = score + 8 table.insert(reasons, "desync_pos") end
        if desync < -5 and cand < lby then score = score + 8 table.insert(reasons, "desync_neg") end
        if duck > 0.7 then score = score + 6 table.insert(reasons, "duck") end
        if spd > 250 then
            local moving_dir = math.deg(math.atan2(vel.X, vel.Z))
            if math.abs(angle_diff(cand, moving_dir)) > 90 then score = score + 10 table.insert(reasons, "backpedal") end
        end
        local hist = H[get_slot(enemy)] or {}
        if hist[cand] then score = score - hist[cand] * 4 end
        if math.abs(angle_diff(cand, look_yaw)) < 10 then score = score + 5 table.insert(reasons, "facing") end
        if hp < 30 then score = score + 5 end
        if score > best_score then
            best_score = score
            best = cand
            best_reason = reasons[1] or "default"
        end
    end
    return best, best_score, best_reason
end
local function is_valid_wallbang(dmg, wb, walls, dist, min_dmg, pen_power)
    if not S.wallbang then return false end
    if not wb then return false end
    if walls and walls > S.wallbang_max_walls then return false end
    if pen_power < S.wallbang_min_pen then return false end
    if dmg < min_dmg then return false end
    return true
end
local function calc_dynamic_hc(hb, base_hc, comp, enemy_hp, dist, wep)
    local p = comp and comp.p[hb] or 1
    local ceiling = math.floor(p * 100)
    local hc = math.min(base_hc, ceiling)
    if enemy_hp and enemy_hp < 40 then hc = hc - 5 end
    if enemy_hp and enemy_hp < 20 then hc = hc - 10 end
    if dist and dist > wep_max_dist(wep) * 0.8 then hc = hc + 5 end
    return clamp(hc, 5, 99)
end
local function calc_dynamic_min_dmg(hb, base_ratio, enemy_hp, enemy_armor, dist, wep, wb, valid_wb)
    if not enemy_hp then return 20 end
    local needed = enemy_hp
    if enemy_armor and enemy_armor > 0 then
        needed = math.ceil(enemy_hp * (1 + enemy_armor / 200))
    end
    if wb and valid_wb then
        return math.max(1, math.floor(needed * S.wallbang_min_dmg_ratio))
    end
    if hb == "head" then
        return math.max(1, math.floor(needed * 0.5))
    end
    local d = dist or 0
    local max_d = wep_max_dist(wep)
    local dist_ratio = clamp(d / max_d, 0, 1)
    local dmg_req = needed * base_ratio * (1 - dist_ratio * 0.4)
    if dist > max_d * 0.85 then
        dmg_req = needed * 0.4
    end
    return math.max(1, math.floor(dmg_req))
end
local function eval_target_hitboxes(enemy, c, local_ctx, wep)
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
            local dynamic_min_dmg = calc_dynamic_min_dmg(hb, S.base_min_dmg_ratio, enemy_hp, enemy_armor, d, wep, wb, nil)
            local valid_wb = is_valid_wallbang(dmg, wb, walls, d, dynamic_min_dmg, pen_power)
            local base_hc = S.base_hc
            if S.force_hc then base_hc = math.max(base_hc, 85) end
            if S.auto_hc and base_hc < 70 then base_hc = 70 end
            local hc_needed = calc_dynamic_hc(hb, base_hc, comp, enemy_hp, d, wep)
            local p = comp.p[hb] or 1
            local score = dmg * p * (0.05 + hchk / 100) * (hb == "head" and 1.4 or 1.0)
            if wb then
                if valid_wb then score = score * 1.5
                else score = score * 0.1 end
            end
            if S.peek_pred_fire and S.peek_predicted then score = score * 3 end
            if S.anti_peek and S.anti_peek_state == "danger" and S.anti_peek_enemy_slot == get_slot(enemy) then
                score = score * 2.5
            end
            if not best or score > best.score then
                best = {hitbox=hb, dmg=dmg, hc=hchk, wb=wb, walls=walls,
                    dist=d, score=score, hc_needed=hc_needed,
                    valid_wb=valid_wb, min_dmg=dynamic_min_dmg, p=p}
            end
        end
    end
    return best
end
local function resolve_one_target(enemy, slot, local_ctx, wep)
    local c = get_info_cached(slot, enemy)
    local tdb = DB[slot].tdb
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
    local eval = eval_target_hitboxes(enemy, c, local_ctx, wep)
    local comp = compute_exact_spread(local_ctx, wep, eval and eval.dist or nil)
    if eval then
        tdb.last_dist = eval.dist
        tdb.last_dmg = eval.dmg
        tdb.last_hc = eval.hc
        tdb.last_hb = eval.hitbox
        tdb.last_wb = eval.wb
        tdb.last_wb_walls = eval.walls or 0
        if S.auto_dmg and eval.min_dmg then
            plist.set(enemy, "Override min damage", eval.min_dmg)
            S.cur_dmg = eval.min_dmg
        end
        if S.auto_hc then
            local hc_apply = S.base_hc
            if eval.hc_needed and eval.hc_needed > hc_apply then hc_apply = eval.hc_needed end
            if eval.wb and eval.valid_wb then hc_apply = hc_apply * 0.85 end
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
    tdb.last_score = chosen_score
    S.cur_mode = chosen_mode
    S.cur_angle = chosen_yaw
    S.cur_hitbox = tdb.last_hb
    S.cur_wb = tdb.last_wb
    S.cur_wb_walls = tdb.last_wb_walls
    return false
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
    end
    if S.anti_peek then
        local peeker = check_any_enemy_peeking(local_ctx)
        if peeker then
            S.anti_peek_state = "danger"
            S.anti_peek_detect_score = peeker.track.exposed_score
            S.anti_peek_enemy_slot = peeker.slot
        end
    end
    if S.anti_aimbot then
        S.anti_aimbot_score = compute_anti_aimbot_score(local_ctx)
    end
    helper_build_grenade_spots(local_ctx)
    helper_build_bullet_spot(local_ctx)
    helper_build_terrain_spots(local_ctx)
    local ct = rage.get_target()
    local target_enemy = nil
    if ct and ct.slot then
        for _, e in ipairs(enemies) do
            if get_slot(e) == ct.slot and entity.is_alive(e) then
                target_enemy = e
                break
            end
        end
    end
    if not target_enemy and #enemies > 0 then
        local best_d = 99999
        for _, e in ipairs(enemies) do
            if entity.is_alive(e) then
                local pos = entity.get_player_position(e)
                if pos then
                    local d = dist3(local_ctx.pos, pos)
                    if d < best_d then best_d = d target_enemy = e end
                end
            end
        end
    end
    for _, enemy in ipairs(enemies) do
        local slot = get_slot(enemy)
        if not entity.is_alive(enemy) then
            DB[slot] = nil
            H[slot] = nil
            PEEK_TRACK[slot] = nil
        else
            if enemy == target_enemy then
                resolve_one_target(enemy, slot, local_ctx, wep)
            else
                if not DB[slot] then get_info_cached(slot, enemy) end
                try(mod(plist, "reset"), enemy)
            end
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
    local anti_peek_active = S.anti_peek and S.anti_peek_state == "danger"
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
        update_local_player()
    end)
    client.set_event_callback("player_spawn", function(e)
        local slot = e.slot or 0
        if DB[slot] and DB[slot].tdb then DB[slot].tdb.misses = 0 end
        PEEK_TRACK[slot] = nil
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
        for i = 1, 8 do
            if HUD["t" .. i] then HUD["t" .. i]:Remove() end
        end
        HUD_INIT = false
        table.clear(DB)
        table.clear(H)
        table.clear(WEP_INFO)
        table.clear(PEEK_TRACK)
        table.clear(HELPER_CACHE)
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
            chat.say(string.format("Mode: %s | HC: %d%% | DMG: %d | HB: %s | MP: %.2f",
                S.cur_mode, math.floor(S.cur_hc), math.floor(S.cur_dmg),
                S.cur_hitbox, S.cur_mp_scale or 0.5))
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
    local extra_sec = tab:new_section("Helpers", "Right")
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
    local wb_walls = res_sec:new_slider("Max Walls", 1, 5, S.wallbang_max_walls, 0, "", function(v) S.wallbang_max_walls = v end)
    local wb_pen = res_sec:new_slider("Min Pen Power", 0, 100, S.wallbang_min_pen * 100, 0, "%", function(v) S.wallbang_min_pen = v / 100 end)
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
    local anti_aimbot = aa_sec:new_toggle("Anti-Aimbot", S.anti_aimbot, function(v) S.anti_aimbot = v end)
    local extra_grenade = extra_sec:new_toggle("Grenade Helper", S.grenade_helper, function(v) S.grenade_helper = v end)
    local extra_bullet = extra_sec:new_toggle("Bullet Helper", S.bullet_helper, function(v) S.bullet_helper = v end)
    local extra_terrain = extra_sec:new_toggle("Terrain Helper", S.terrain_helper, function(v) S.terrain_helper = v end)
    local tag_on = extra_sec:new_toggle("Enable Clantag", S.tag_on, function(v)
        S.tag_on = v
        if not v then clantag.reset() end
    end)
    local tag_text = extra_sec:new_textbox("Tag Text", "text", S.tag_text, function(v) S.tag_text = v end)
    local tag_anim = extra_sec:new_combobox("Animation", {"Static", "Marquee", "Typewriter"}, S.tag_anim, function(v) S.tag_anim = v end)
    local tag_speed = extra_sec:new_slider("Tag Speed", 100, 1000, S.tag_speed, 0, "ms", function(v) S.tag_speed = v end)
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
        wallbang=wallbang, wb_walls=wb_walls, wb_pen=wb_pen,
        spread_comp=spread_comp, comp_strength=comp_strength,
        native_sync=native_sync,
        aa_on=aa_on, aa_pitch=aa_pitch, aa_yaw=aa_yaw, aa_desync=aa_desync,
        aa_lag=aa_lag, aa_var=aa_var, aa_jitter=aa_jitter, aa_def=aa_def, aa_inv=aa_inv,
        anti_peek=anti_peek, anti_peek_angle=anti_peek_angle, anti_aimbot=anti_aimbot,
        extra_grenade=extra_grenade, extra_bullet=extra_bullet, extra_terrain=extra_terrain,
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
    input.on_key_press("G", function()
        S.grenade_helper = not S.grenade_helper
        if ui and ui.extra_grenade then ui.extra_grenade:set(S.grenade_helper, true) end
        notify("Grenade Helper", S.grenade_helper and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("T", function()
        S.bullet_helper = not S.bullet_helper
        if ui and ui.extra_bullet then ui.extra_bullet:set(S.bullet_helper, true) end
        notify("Bullet Helper", S.bullet_helper and "ON" or "OFF", 1.5, false)
    end)
    input.on_key_press("Y", function()
        S.terrain_helper = not S.terrain_helper
        if ui and ui.extra_terrain then ui.extra_terrain:set(S.terrain_helper, true) end
        notify("Terrain Helper", S.terrain_helper and "ON" or "OFF", 1.5, false)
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
            line2 = string.format("REASON %s | SCORE %d | COVER %d | WB %s(%d)",
                tdb.last_reason or "?", math.floor(tdb.last_score or 0),
                math.floor(tdb.last_cover or 0),
                tdb.last_wb and "YES" or "NO", tdb.last_wb_walls or 0)
        end
    end
    set_hud(1, line1, 0, 255, 160)
    set_hud(2, line2, 180, 200, 255)
    if S.aa_on then
        local choke = aa.is_fake_lag_choking()
        local info = try(mod(aa, "get_info")) or {}
        local mode_aa = S.anti_peek_state == "danger" and "ANTI-PEEK" or (S.anti_aimbot_score >= 3 and "ANTI-AIM" or "NORMAL")
        set_hud(3, string.format("AA %d° [%s] %s | CHOKE %s | RE %d FA %d",
            S.aa_desync, S.aa_inv and "R" or "L", mode_aa,
            choke and "Y" or "N",
            math.floor(info.real_yaw or 0), math.floor(info.fake_yaw or 0)), 240, 60, 70)
    else
        set_hud(3, "AA OFF", 120, 120, 120)
    end
    set_hud(4, string.format("SHOTS %d | HITS %d | MISS %d | HS %d | WB %d | SP %.2f",
        S.shots, S.hits, S.miss, S.hs, S.wb, S.comp_last_spread or 0), 255, 200, 80)
    set_hud(5, string.format("SIGMA %.3f° | P(H) %.1f%% | P(B) %.1f%% | CONE %.2f | K %.3f",
        S.comp_last_sigma or 0, (S.comp_last_p_head or 1) * 100,
        (S.comp_last_p_body or 1) * 100, S.comp_last_cone_ratio or 99, S.comp_k or 1), 120, 220, 255)
    set_hud(6, string.format("CHOKE %d | NSPREAD %s | SHOT-SP %.2f",
        globals.choke_ticks and globals.choke_ticks() or 0,
        S.nospread_srv and "Y" or "N", S.comp_shot_spread or 0), 160, 160, 160)
    set_hud(7, string.format("PEEK %s | AIMBOT %.1f | MP %.2f | MIN %.0f",
        S.anti_peek_state, S.anti_aimbot_score or 0, S.cur_mp_scale or 0.5, S.cur_dmg or 0), 0, 255, 160)
    local hs = S.bullet_helper_current
    local helper_str = "HELP NONE"
    if hs then
        helper_str = string.format("BULLET %s | %.0fdmg | WB %s(%d) | %s",
            hs.enemy and "E" or "?",
            math.floor(hs.dmg or 0),
            hs.wb and "Y" or "N", hs.walls or 0,
            hs.clear and "CLEAR" or "BLOCKED")
    elseif HELPER_CACHE.grenade_spots and #HELPER_CACHE.grenade_spots > 0 then
        helper_str = string.format("GRENADE %d spots", #HELPER_CACHE.grenade_spots)
    elseif HELPER_CACHE.terrain_spots and #HELPER_CACHE.terrain_spots > 0 then
        helper_str = string.format("TERRAIN %d walls", #HELPER_CACHE.terrain_spots)
    end
    set_hud(8, helper_str, 200, 150, 255)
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
    Title = "HvH Auto v6 FULL Precision Loaded",
    Text = "Dynamic-Multipoint + Anti-Peek + Anti-Aimbot + Helpers",
    Duration = 3,
    Sound = true,
})
client.log("[HvH] v6 Loaded. All values enemy-driven. Multipoint auto-scale + Anti-Peek + Helpers.")
client.log("[HvH] Keys: Insert AA, Delete Res, X BAim, C Safe, V DT, H HS, J HC, B WB, F Invert, N SpreadComp, G Grenade, T Bullet, Y Terrain")
