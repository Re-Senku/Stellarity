-- Totem of Undying --
Stellarity = Stellarity or {}

local KEY = "c_stellarity_totem_of_undying"
local SHEET = "totem_anim.png"
local SOUND = "sounds/totem_of_undying.ogg"
local FRAMES, COLS, FRAME_PX = 59, 8, 200
local ANIM_LEN = 2.0
local TOTEM_H = 0.62 -- tinggi totem, rasio tinggi layar
local PARTICLE_COLOURS = {
    { 0.18, 0.62, 0.20 },
    { 0.30, 0.78, 0.24 },
    { 0.45, 0.85, 0.22 },
    { 0.72, 0.88, 0.22 },
    { 0.90, 0.86, 0.26 },
    { 0.96, 0.76, 0.20 },
}
local SHAPES = {
    { -- diamond besar dengan ujung memanjang
        "....#....",
        "....#....",
        "...###...",
        "..#####..",
        ".#######.",
        "..#####..",
        "...###...",
        "....#....",
        "....#....",
    },
    { -- diamond sedang
        "...#...",
        "..###..",
        ".#####.",
        "#######",
        ".#####.",
        "..###..",
        "...#...",
    },
    { -- diamond kecil
        "..#..",
        ".###.",
        "#####",
        ".###.",
        "..#..",
    },
    { -- bintik bulat kecil
        ".##.",
        "####",
        "####",
        ".##.",
    },
}
local SHAPE_WEIGHTS = { 0.22, 0.34, 0.30, 0.14 }
local SPREAD_COUNT = 110
local SPREAD_TIME = 1.7 -- detik, partikel muncul selama ini

local T = { active = false, particles = {}, assets_failed = false }
Stellarity.totem = T

local mod_path = (SMODS.current_mod and SMODS.current_mod.path)
    or (SMODS.Mods and SMODS.Mods.Stellarity and SMODS.Mods.Stellarity.path)

local function load_assets()
    if T.image and T.quads then
        return true
    end
    if T.assets_failed or not mod_path then
        return false
    end
    local ok, err = pcall(function()
        local path = mod_path .. "assets/" .. SHEET
        local data = NFS.read(path)
        local image = love.graphics.newImage(love.filesystem.newFileData(data, SHEET))
        image:setFilter("nearest", "nearest")
        local iw, ih = image:getDimensions()
        local quads = {}
        for i = 0, FRAMES - 1 do
            quads[i] = love.graphics.newQuad(
                (i % COLS) * FRAME_PX,
                math.floor(i / COLS) * FRAME_PX,
                FRAME_PX,
                FRAME_PX,
                iw,
                ih
            )
        end
        T.image, T.quads = image, quads
    end)
    if not ok then
        T.assets_failed = true
        return false
    end
    return true
end

local function play_totem_sound()
    local ok, err = pcall(function()
        local data = NFS.read(mod_path .. "assets/" .. SOUND)
        local source = love.audio.newSource(love.filesystem.newFileData(data, "totem_of_undying.ogg"), "static")
        local s = G.SETTINGS and G.SETTINGS.SOUND or {}
        local vol = ((s.volume or 50) / 100) * ((s.game_sounds_volume or 100) / 100)
        source:setVolume(math.max(0, math.min(1, vol)))
        source:play()
        T.source = source
    end)
end

local function pick_shape()
    local r, acc = math.random(), 0
    for i, w in ipairs(SHAPE_WEIGHTS) do
        acc = acc + w
        if r <= acc then
            return i
        end
    end
    return #SHAPE_WEIGHTS
end

local function emit(count, cw, ch)
    for _ = 1, count do
        local shape = pick_shape()
        local big = shape == 1 and 1.15 or 1
        local x, y
        if math.random() < 0.7 then
            x, y = math.random() * cw, math.random() * ch
        else
            x = cw / 2 + (math.random() + math.random() - 1) * 0.5 * cw * 0.7
            y = ch / 2 + (math.random() + math.random() - 1) * 0.5 * ch * 0.8
        end
        T.particles[#T.particles + 1] = {
            x = x,
            y = y,
            vx = (math.random() - 0.5) * 0.10 * ch,
            vy = (math.random() - 0.5) * 0.10 * ch - 0.03 * ch,
            unit = ch * (0.0045 + math.random() * 0.0055) * big,
            life = 0,
            max = 0.8 + math.random() * 0.8,
            c = PARTICLE_COLOURS[math.random(#PARTICLE_COLOURS)],
            shape = shape,
        }
    end
end

local function update_particles(dt, cw, ch)
    local list = T.particles
    for i = #list, 1, -1 do
        local p = list[i]
        p.life = p.life + dt
        if p.life >= p.max then
            table.remove(list, i)
        else
            p.vy = p.vy + 0.22 * ch * dt
            p.vx = p.vx * (1 - 0.6 * dt)
            p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
        end
    end
end

local function draw_particle(p)
    local k = p.life / p.max
    local a = math.min(1, k / 0.15) * (1 - math.max(0, (k - 0.55) / 0.45) ^ 2)
    if a <= 0.01 then
        return
    end
    local rows = SHAPES[p.shape]
    local h, w = #rows, #rows[1]
    local u = math.max(1, math.floor(p.unit + 0.5))
    local ox, oy = math.floor(p.x - w * u / 2), math.floor(p.y - h * u / 2)
    local c = p.c
    for ry = 1, h do
        local row = rows[ry]
        for rx = 1, w do
            if row:sub(rx, rx) == "#" then
                local dist = math.abs(rx - (w + 1) / 2) + math.abs(ry - (h + 1) / 2)
                local lift = dist <= 1 and 0.18 or 0
                love.graphics.setColor(
                    math.min(1, c[1] + lift),
                    math.min(1, c[2] + lift),
                    math.min(1, c[3] + lift * 0.5),
                    a
                )
                love.graphics.rectangle("fill", ox + (rx - 1) * u, oy + (ry - 1) * u, u, u)
            end
        end
    end
end

-- Mulai animasi --
T.start = function()
    T.active = true
    T.t0 = love.timer.getTime()
    T.last = T.t0
    T.particles = {}
    T.spawned, T.spawn_acc = 0, 0
    load_assets()
    play_totem_sound()
end

T.finished = function()
    return not T.active or (love.timer.getTime() - T.t0) >= ANIM_LEN
end

local function draw_overlay()
    local cw, ch = G.CANVAS:getDimensions()
    local now = love.timer.getTime()
    local t = now - T.t0
    local dt = math.min(0.1, now - (T.last or now))
    T.last = now

    if t < SPREAD_TIME and T.spawned < SPREAD_COUNT then
        local k = t / SPREAD_TIME
        local want = math.floor(SPREAD_COUNT * (1 - (1 - k) ^ 2) + 0.5)
        if t >= 0.03 then
            want = math.max(want, 24)
        end
        if want > T.spawned then
            emit(want - T.spawned, cw, ch)
            T.spawned = want
        end
    end
    update_particles(dt, cw, ch)

    -- partikel digambar di belakang totem
    for _, p in ipairs(T.particles) do
        draw_particle(p)
    end

    -- totem (frame GIF asli)
    if T.image and T.quads and t < ANIM_LEN then
        local frame = math.min(FRAMES - 1, math.floor(t / ANIM_LEN * FRAMES))
        local size = TOTEM_H * ch
        local sc = size / FRAME_PX
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(T.image, T.quads[frame], cw / 2 - size / 2, ch / 2 - size / 2, 0, sc, sc)
    end
    love.graphics.setColor(1, 1, 1, 1)

    if t >= ANIM_LEN and #T.particles == 0 then
        T.active = false
    end
end

local function draw_on_screen()
    love.graphics.setCanvas()
    love.graphics.setShader()
    love.graphics.setScissor()
    love.graphics.setStencilTest()
    love.graphics.push()
    love.graphics.origin()
    local ww, wh = love.graphics.getDimensions()
    local cw, ch = G.CANVAS:getDimensions()
    local sc = math.min(ww / cw, wh / ch)
    love.graphics.translate((ww - cw * sc) / 2, (wh - ch * sc) / 2)
    love.graphics.scale(sc, sc)
    draw_overlay()
    love.graphics.pop()
end

local base_game_draw = Game.draw
function Game:draw(...)
    local ret = { base_game_draw(self, ...) }
    if T.active and G.CANVAS then
        local ok, err = pcall(draw_on_screen)
        if not ok then
            T.active = false
            pcall(love.graphics.setCanvas)
        end
    end
    return unpack(ret)
end

local base_delete_run = Game.delete_run
function Game:delete_run(...)
    T.active, T.particles, T.saving, T.started = false, {}, false, false
    return base_delete_run(self, ...)
end

local function consume(card)
    local extra = card.ability and card.ability.extra
    if extra and (extra.count or 1) > 1 then
        extra.count = extra.count - 1
        card:juice_up(0.8, 0.5)
    elseif not card.REMOVED then
        card:start_dissolve()
    end
end

local base_end_round = end_round
if base_end_round then
    function end_round(...)
        local args = { ... }
        local ok, saved = pcall(function()
            if T.saving or not (G.GAME and G.GAME.blind and G.GAME.chips) then
                return false
            end
            if G.GAME.chips >= G.GAME.blind.chips then
                return false
            end
            return Stellarity.owned_item and Stellarity.owned_item(KEY) or false
        end)
        if not (ok and saved) then
            return base_end_round(unpack(args))
        end

        local card = saved
        T.saving = true
        card_eval_status_text(card, "extra", nil, nil, nil, { message = "Saved!", colour = G.C.GREEN })
        consume(card)

        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            blocking = true,
            blockable = false,
            func = function()
                if not T.started then
                    T.started = true
                    T.start()
                end
                if T.finished() then
                    T.started = false
                    return true
                end
                return false
            end,
        }))
        G.E_MANAGER:add_event(Event({
            trigger = "immediate",
            func = function()
                G.GAME.chips = G.GAME.blind.chips
                local shown = pcall(function()
                    G.GAME.chips_text = number_format(G.GAME.chips)
                end)
                T.saving = false
                base_end_round(unpack(args))
                return true
            end,
        }))
    end
end

local SHAKE_AMOUNT = 0.07
local SHAKE_RATE = 28 -- ganti arah getar per detik
local TITLE_SCALE = 0.62

local function shake_noise(seed)
    local v = math.sin(seed * 12.9898) * 43758.5453
    return v - math.floor(v) - 0.5
end

local function make_shaky(dyna, phase)
    local base_draw = dyna.draw
    dyna.draw = function(self, ...)
        local vt = self.VT
        if not vt then
            return base_draw(self, ...)
        end
        local step = math.floor(love.timer.getTime() * SHAKE_RATE)
        local ox, oy = vt.x, vt.y
        vt.x = ox + shake_noise(step * 1.37 + phase) * SHAKE_AMOUNT
        vt.y = oy + shake_noise(step * 2.11 + phase + 7.7) * SHAKE_AMOUNT
        local ret = base_draw(self, ...)
        vt.x, vt.y = ox, oy
        return ret
    end
    return dyna
end

Stellarity.shaky_title = function(text)
    local colour = G.C.GOLD or G.C.FILTER
    local nodes = {}
    local i = 0
    for ch in text:gmatch(".") do
        i = i + 1
        if ch == " " then
            nodes[#nodes + 1] = { n = G.UIT.B, config = { w = 0.22, h = 0.1 } }
        else
            local ok, dyna = pcall(function()
                return make_shaky(
                    DynaText({
                        string = { ch },
                        colours = { colour },
                        scale = TITLE_SCALE,
                        shadow = true,
                        pop_in_rate = 9999999,
                        silent = true,
                        pop_delay = 0.5,
                        min_cycle_time = 0,
                    }),
                    i * 5.31
                )
            end)
            if ok then
                nodes[#nodes + 1] = { n = G.UIT.O, config = { object = dyna } }
            else
                nodes[#nodes + 1] =
                    { n = G.UIT.T, config = { text = ch, colour = colour, scale = TITLE_SCALE, shadow = true } }
            end
        end
    end
    return nodes
end
