Stellarity = Stellarity or {}

local KEY = "j_stellarity_dappled_forest"
local SHEET = "leaves.png"
local FRAME, FRAMES, ROWS = 7, 4, 3

local SPAWN_MIN, SPAWN_MAX = 1.4, 3.0 -- detik antar daun
local MAX_LEAVES = 10
local FALL_SPEED = 14 -- px/detik
local SWAY_ACC = 9 -- seberapa kuat daun goyang kiri-kanan
local WIND_DRAG = 1.4
local WIND_GAIN = 38 -- kekuatan angin
local WIND_THRESHOLD = 0.35
local TRAIL_LIFE = 0.45
local TRAIL_ALPHA = 0.5
local TRAIL_INTERVAL = 0.06
local LEAF_SCALE = 2.2 -- ukuran dasar daun (1 = 7px asli)
local HIT_PAD = 9
local MAX_AGE = 90

local mod_path = (SMODS.current_mod and SMODS.current_mod.path)
    or (SMODS.Mods and SMODS.Mods.Stellarity and SMODS.Mods.Stellarity.path)

local image, quads
local function load_assets()
    if image ~= nil then
        return image
    end
    image = false
    local ok, err = pcall(function()
        local data = NFS.read(mod_path .. "assets/" .. SHEET)
        local img = love.graphics.newImage(love.filesystem.newFileData(data, SHEET))
        img:setFilter("nearest", "nearest")
        quads = {}
        for r = 0, ROWS - 1 do
            for c = 0, FRAMES - 1 do
                quads[r * FRAMES + c] = love.graphics.newQuad(c * FRAME, r * FRAME, FRAME, FRAME, img:getDimensions())
            end
        end
        image = img
    end)
    if not ok then
        image = false
    end
    return image
end

local function wind_at(t, seed)
    return 0.55 * math.sin(t * 0.37 + seed)
        + 0.35 * math.sin(t * 0.91 + seed * 2.3)
        + 0.25 * math.sin(t * 1.7 + seed * 0.7)
end

local function can_count(card)
    return card.area == G.jokers and G.GAME and not (G.SETTINGS and G.SETTINGS.paused)
end

local function catch_leaf(card)
    local e = card.ability and card.ability.extra
    if not e or not can_count(card) then
        return
    end
    e.mult = e.mult + e.mult_gain
    e.chips = e.chips + e.chip_gain
end

-- Reset saat ganti Ante --
local function check_ante(card)
    local e = card.ability and card.ability.extra
    local ante = G.GAME and G.GAME.round_resets and G.GAME.round_resets.ante
    if not (e and ante) then
        return
    end
    if e.ante == nil then
        e.ante = ante
        return
    end
    if e.ante ~= ante then
        e.ante = ante
        if e.mult ~= e.base_mult or e.chips ~= e.base_chips then
            e.mult, e.chips = e.base_mult, e.base_chips
            if card.juice_up and can_count(card) then
                card:juice_up(0.3, 0.3)
                card_eval_status_text(
                    card,
                    "extra",
                    nil,
                    nil,
                    nil,
                    { message = localize("k_reset"), colour = G.C.FILTER }
                )
            end
        end
    end
end

local function rnd(a, b)
    return a + math.random() * (b - a)
end

local function new_leaf(card, fx)
    local depth = rnd(0.75, 1.3) -- deket (gede) atau jauh (kecil)
    return {
        x = card.VT.x + rnd(0.05, 0.95) * card.VT.w,
        y = card.VT.y + card.VT.h - 0.02,
        vx = 0,
        vy = 0,
        born = fx.time,
        tex = math.random(0, ROWS * FRAMES - 1),
        depth = depth,
        phase = rnd(0, 6.28),
        sway_rate = rnd(0.8, 1.7),
        speed = FALL_SPEED * rnd(0.8, 1.3) * (0.85 + 0.25 * (1.3 - depth)),
        a = rnd(0, 6.28),
        wa = rnd(0.9, 2.4) * (math.random() < 0.5 and -1 or 1),
        b = rnd(0, 6.28),
        wb = rnd(0.5, 1.4),
        rot0 = rnd(0, 6.28),
        rot_amp = rnd(0.3, 0.9),
        rot_rate = rnd(0.6, 1.5),
        trail_t = 0,
        fall = 0,
    }
end

local function step(card, dt)
    local fx = card.stellarity_fx
    if not fx then
        fx = {
            time = math.random() * 50,
            leaves = {},
            trails = {},
            spawn = math.random() * 1.5,
            seed = math.random() * 100,
        }
        card.stellarity_fx = fx
    end
    local frame_id = G.FRAMES and G.FRAMES.DRAW or love.timer.getTime()
    if fx.last_frame == frame_id then
        return
    end
    fx.last_frame = frame_id
    dt = math.min(dt, 0.1)
    fx.time = fx.time + dt
    local unit = card.VT.w / 71

    fx.spawn = fx.spawn - dt
    if fx.spawn <= 0 and #fx.leaves < MAX_LEAVES then
        fx.leaves[#fx.leaves + 1] = new_leaf(card, fx)
        fx.spawn = rnd(SPAWN_MIN, SPAWN_MAX)
    end

    local wind = wind_at(fx.time, fx.seed)
    local gust = math.max(0, math.abs(wind) - WIND_THRESHOLD) / (1 - WIND_THRESHOLD)
    local dir = wind >= 0 and 1 or -1

    local ox = (G.ROOM and G.ROOM.T.x) or 0
    local oy = (G.ROOM and G.ROOM.T.y) or 0
    local left = -ox - 3
    local right = (G.TILE_W or 20) - ox + 3
    local bottom = (G.TILE_H or 11.5) - oy + 3

    for i = #fx.leaves, 1, -1 do
        local l = fx.leaves[i]
        if gust > 0.05 and not l.carry then
            l.carry = dir
        end
        local target
        if l.carry then
            target = l.carry * (0.5 + 0.5 * gust) * WIND_GAIN
        else
            target = dir * gust * WIND_GAIN
        end
        local sway = math.sin(fx.time * l.sway_rate + l.phase) * SWAY_ACC
        l.vx = l.vx + (target + sway - l.vx * WIND_DRAG) * dt
        local fall_mod = 1 - 0.6 * math.min(1, gust * 1.4)
        local vy_target = l.speed * fall_mod * (1 + 0.15 * math.sin(fx.time * 1.9 + l.phase))
        l.vy = l.vy + (vy_target - l.vy) * math.min(1, dt * 3) -- ngejar pelan, jadi mulus
        l.x = l.x + l.vx * unit * dt
        l.y = l.y + l.vy * unit * dt
        l.fall = l.fall + l.vy * dt
        l.a = l.a + l.wa * dt
        l.b = l.b + l.wb * dt

        if math.abs(l.vx) > 6 then
            l.trail_t = l.trail_t - dt
            if l.trail_t <= 0 then
                l.trail_t = TRAIL_INTERVAL
                local ldir = l.vx >= 0 and 1 or -1
                fx.trails[#fx.trails + 1] = {
                    x = l.x - ldir * unit * 2,
                    y = l.y + rnd(-3, 3) * unit,
                    dir = ldir,
                    len = 3 + math.random(0, 3),
                    born = fx.time,
                    curl = math.random() < 0.5,
                }
            end
        end

        if l.x < left or l.x > right or l.y > bottom or fx.time - l.born > MAX_AGE then
            table.remove(fx.leaves, i)
        end
    end

    for i = #fx.trails, 1, -1 do
        if fx.time - fx.trails[i].born > TRAIL_LIFE then
            table.remove(fx.trails, i)
        end
    end
end

local function draw_trail(t, age, unit_px)
    local a = TRAIL_ALPHA * (1 - age / TRAIL_LIFE)
    if a <= 0 then
        return
    end
    love.graphics.setColor(1, 1, 1, a)
    for i = 0, t.len - 1 do
        local py = t.py
        if t.curl and i >= t.len - 2 then
            py = py - unit_px
        end
        love.graphics.rectangle("fill", t.px - t.dir * i * unit_px, py, unit_px, unit_px)
    end
end

local function draw_leaves(card)
    local fx = card.stellarity_fx
    if not fx or not load_assets() then
        return
    end
    local T = G.TILESIZE
    local unit = card.VT.w / 71
    local s = unit * T -- pixel layar per pixel sprite

    prep_draw(card, 1)
    fx.pushed = true
    love.graphics.scale(1 / T)
    local cx, cy = card.VT.w * T / 2, card.VT.h * T / 2
    love.graphics.translate(cx, cy)
    love.graphics.rotate(-(card.VT.r or 0))
    love.graphics.translate(-cx, -cy)

    local old_shader = love.graphics.getShader()
    love.graphics.setShader()

    for _, t in ipairs(fx.trails) do
        local tt = {
            px = (math.floor((t.x - card.VT.x) / unit + 0.5)) * s,
            py = (math.floor((t.y - card.VT.y) / unit + 0.5)) * s,
            dir = t.dir,
            len = t.len,
            curl = t.curl,
        }
        draw_trail(tt, fx.time - t.born, s)
    end

    for _, l in ipairs(fx.leaves) do
        local age = fx.time - l.born
        local alpha = math.min(1, age / 0.4)
        local shade = 0.78 + 0.22 * math.min(1, l.depth) -- yang jauh sedikit lebih gelap
        love.graphics.setColor(shade, shade, shade, alpha)
        local sx = math.cos(l.a)
        if math.abs(sx) < 0.18 then
            sx = (sx < 0 and -1 or 1) * 0.18
        end
        local sy = 0.72 + 0.28 * math.cos(l.b)
        local rot = l.rot0 + math.sin(fx.time * l.rot_rate + l.phase) * l.rot_amp + l.vx * 0.012
        local k = s * LEAF_SCALE * l.depth
        love.graphics.draw(
            image,
            quads[l.tex],
            (l.x - card.VT.x) * T,
            (l.y - card.VT.y) * T,
            rot,
            k * sx,
            k * sy,
            FRAME / 2,
            FRAME / 2
        )
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setShader(old_shader)
    love.graphics.pop()
    fx.pushed = false
end

SMODS.DrawStep({
    key = "stellarity_dappled_forest",
    order = 45,
    func = function(card, layer)
        if not (card.config and card.config.center and card.config.center.key == KEY) then
            return
        end
        if card.facing == "back" then
            return
        end
        local ok, err = pcall(function()
            step(card, G.real_dt or love.timer.getDelta())
            check_ante(card)
            draw_leaves(card)
        end)
        if not ok then
            if card.stellarity_fx and card.stellarity_fx.pushed then
                card.stellarity_fx.pushed = false
                pcall(love.graphics.pop)
            end
        end
    end,
    conditions = { vortex = false, facing = "front" },
})

-- Klik atau sentuh daun buat nangkep --
local function press_points(ctrl, x, y)
    local pts = {}
    local ts = (G.TILESCALE or 1) * (G.TILESIZE or 1)
    local ox = (G.ROOM and G.ROOM.T.x) or 0
    local oy = (G.ROOM and G.ROOM.T.y) or 0
    local function add(px, py)
        if type(px) == "number" and type(py) == "number" then
            pts[#pts + 1] = { px, py }
            if ox ~= 0 or oy ~= 0 then
                pts[#pts + 1] = { px - ox, py - oy }
            end
        end
    end
    local down = ctrl.cursor_down and ctrl.cursor_down.T
    if down then
        add(down.x, down.y)
    end
    if type(x) == "number" and type(y) == "number" then
        add(x / ts, y / ts)
    end
    local hover = ctrl.cursor_hover and ctrl.cursor_hover.T
    if hover then
        add(hover.x, hover.y)
    end
    return pts
end

local function try_catch_click(ctrl, x, y)
    if not (G.jokers and G.jokers.cards) or (G.SETTINGS and G.SETTINGS.paused) then
        return false
    end
    local pts = press_points(ctrl, x, y)
    if #pts == 0 then
        return false
    end
    for _, card in ipairs(G.jokers.cards) do
        local fx = card.stellarity_fx
        if fx and card.config and card.config.center and card.config.center.key == KEY then
            local unit = card.VT.w / 71
            for i = #fx.leaves, 1, -1 do
                local l = fx.leaves[i]
                local half = (3.5 * LEAF_SCALE * l.depth + HIT_PAD) * unit
                for _, p in ipairs(pts) do
                    if math.abs(p[1] - l.x) <= half and math.abs(p[2] - l.y) <= half then
                        table.remove(fx.leaves, i)
                        catch_leaf(card)
                        card:juice_up(0.25, 0.2)
                        play_sound("chips1", 1.1 + math.random() * 0.3, 0.45)
                        return true
                    end
                end
            end
        end
    end
    return false
end

local base_press = Controller.L_cursor_press
function Controller:L_cursor_press(x, y, ...)
    local ret = base_press(self, x, y, ...)
    local ok, hit = pcall(try_catch_click, self, x, y)
    if ok and hit and self.cursor_down then
        self.cursor_down.handled = true
    end
    return ret
end
