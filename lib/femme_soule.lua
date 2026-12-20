-- Femme Soule --
Stellarity = Stellarity or {}
Stellarity.drink = Stellarity.drink or {}
local D = Stellarity.drink

local JOKER_KEY = "j_stellarity_femme_soule"
local DRINK_KEY = "c_stellarity_drink"

local CFG = {
    plus_mult = 20,
    plus_chips = 120,
    xmult = 1.5,
    xchips = 1.5,
    hand_size = 2,
    hand_drop = 10,
    drink_gap = 3.0,
    delay = 0.5,
    nausea_stage = 5, -- berapa kali nausea sampai sprite ke-2
    good_stage = 5,
}
D.CFG = CFG

D.FORM_COL = { [1] = 5, [2] = 8, [3] = 9 }

SMODS.Atlas({ key = "Drink", path = "Drink.png", px = 71, py = 95 })

SMODS.ConsumableType({
    key = "StellarityDrink",
    primary_colour = HEX("F27AA8"),
    secondary_colour = HEX("C84F82"),
    collection_rows = { 1, 1 },
    shop_rate = 0,
    no_collection = true,
    default = "c_stellarity_drink",
    loc_txt = {
        name = "Drink",
        collection = "Drinks",
        undiscovered = { name = "Unknown Drink", text = { "???" } },
    },
})

SMODS.Consumable({
    key = "drink",
    set = "StellarityDrink",
    atlas = "Drink",
    pos = { x = 0, y = 0 },
    cost = 0,
    discovered = true,
    unlocked = true,
    no_collection = true,
    config = { extra = { effect = "" } },
    loc_txt = {
        name = "Mystery Drink",
        text = { "Effect: {C:attention}???{}", "{C:inactive}Click to drink" },
    },
    can_use = function(self, card)
        return false
    end,
    use = function(self, card) end,
})

-- Daftar efek --
local EFFECTS = {
    { id = "spectral", good = true, w = 1.0 },
    { id = "tarot", good = true, w = 1.6 },
    { id = "plus_mult", good = true, w = 1.4 },
    { id = "plus_chips", good = true, w = 1.4 },
    { id = "xmult", good = true, w = 0.8 },
    { id = "xchips", good = true, w = 0.8 },
    { id = "hand_size", good = false, w = 1.0 },
    { id = "halve_money", good = false, w = 0.9 },
    { id = "debuff", good = false, w = 1.0 },
    { id = "nausea", good = false, w = 0.8 },
}
local EFFECT_BY_ID = {}
for _, fx in ipairs(EFFECTS) do
    EFFECT_BY_ID[fx.id] = fx
end

local function pick_effect(salt)
    local total = 0
    for _, fx in ipairs(EFFECTS) do
        total = total + fx.w
    end
    local roll = pseudorandom(pseudoseed("stellarity_drink" .. tostring(salt))) * total
    for _, fx in ipairs(EFFECTS) do
        roll = roll - fx.w
        if roll <= 0 then
            return fx.id
        end
    end
    return EFFECTS[1].id
end

-- Helper --
local function find_soule()
    if not (G and G.jokers and G.jokers.cards) then
        return nil
    end
    for _, joker in ipairs(G.jokers.cards) do
        local center = joker.config and joker.config.center
        if center and center.key == JOKER_KEY and joker.ability and type(joker.ability.extra) == "table" then
            return joker
        end
    end
end
D.find = find_soule

local function say(joker, text, colour)
    if not (joker and card_eval_status_text) then
        return
    end
    card_eval_status_text(joker, "extra", nil, nil, nil, { message = text, colour = colour or G.C.FILTER })
end

local function give_consumable(joker, set, label, colour)
    if
        G.consumeables
        and (#G.consumeables.cards + (G.GAME.consumeable_buffer or 0)) < G.consumeables.config.card_limit
    then
        G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
        G.E_MANAGER:add_event(Event({
            trigger = "before",
            delay = 0.0,
            func = function()
                local created = create_card(set, G.consumeables, nil, nil, nil, nil, nil, "stellarity_drink")
                created:add_to_deck()
                G.consumeables:emplace(created)
                G.GAME.consumeable_buffer = 0
                return true
            end,
        }))
        say(joker, label, colour)
        return label .. " Card"
    end
    say(joker, "No room!", G.C.RED)
    return label .. " (no room)"
end

-- Tahap sprite --
local function register_result(joker, good)
    local e = joker.ability.extra
    e.drinks = (e.drinks or 0) + 1
    if good then
        e.streak = (e.streak or 0) + 1
        if e.streak >= CFG.good_stage and e.form ~= 3 then
            e.form = 3
            e.nausea = 0
            e.drinks = 0
            e.nausea_round = false
            say(joker, "Tipsy Queen!", G.C.GREEN)
        end
    else
        e.streak = 0
        if e.form == 3 then
            e.form = 1
            say(joker, "Sobered up...", G.C.RED)
        end
    end
end

local EFFECT_APPLY = {}

EFFECT_APPLY.spectral = function(joker, e)
    e.cur_text = give_consumable(joker, "Spectral", "Spectral", G.C.SECONDARY_SET.Spectral)
end

EFFECT_APPLY.tarot = function(joker, e)
    e.cur_text = give_consumable(joker, "Tarot", "Tarot", G.C.SECONDARY_SET.Tarot)
end

EFFECT_APPLY.plus_mult = function(joker, e)
    e.buff_kind, e.buff_val = "mult", CFG.plus_mult
    e.cur_text = "+" .. CFG.plus_mult .. " Mult"
    say(joker, e.cur_text, G.C.MULT)
end

EFFECT_APPLY.plus_chips = function(joker, e)
    e.buff_kind, e.buff_val = "chips", CFG.plus_chips
    e.cur_text = "+" .. CFG.plus_chips .. " Chips"
    say(joker, e.cur_text, G.C.CHIPS)
end

EFFECT_APPLY.xmult = function(joker, e)
    e.buff_kind, e.buff_val = "xmult", CFG.xmult
    e.cur_text = "X" .. CFG.xmult .. " Mult"
    say(joker, e.cur_text, G.C.MULT)
end

EFFECT_APPLY.xchips = function(joker, e)
    e.buff_kind, e.buff_val = "xchips", CFG.xchips
    e.cur_text = "X" .. CFG.xchips .. " Chips"
    say(joker, e.cur_text, G.C.CHIPS)
end

EFFECT_APPLY.hand_size = function(joker, e)
    if G.hand then
        G.hand:change_size(-CFG.hand_size)
        e.hs = (e.hs or 0) + CFG.hand_size
    end
    e.cur_text = "-" .. CFG.hand_size .. " Hand Size"
    say(joker, e.cur_text, G.C.RED)
end

EFFECT_APPLY.halve_money = function(joker, e)
    local half = math.floor((G.GAME.dollars or 0) / 2)
    if half > 0 then
        ease_dollars(-half)
    end
    e.cur_text = "Money halved"
    say(joker, e.cur_text, G.C.RED)
end

EFFECT_APPLY.debuff = function(joker, e)
    local pool = {}
    for _, other in ipairs(G.jokers.cards) do
        if other ~= joker and not other.debuff then
            pool[#pool + 1] = other
        end
    end
    local target = pseudorandom_element(pool, pseudoseed("stellarity_drink_debuff"))
    if target and SMODS.debuff_card then
        SMODS.debuff_card(target, true, "stellarity_drink")
        e.deb_id = target.sort_id
        e.cur_text = "Joker debuffed"
        say(target, "Debuffed!", G.C.RED)
    else
        e.cur_text = "Joker debuffed (no target)"
        say(joker, "No target", G.C.RED)
    end
end

EFFECT_APPLY.nausea = function(joker, e)
    e.nausea = (e.nausea or 0) + 1
    e.nausea_round = true
    if e.nausea >= CFG.nausea_stage and e.form ~= 3 then
        if e.form ~= 2 then
            say(joker, "Wasted!", G.C.RED)
        end
        e.form = 2
    end
    e.cur_text = "Nausea"
    say(joker, "Nausea...", G.C.RED)
end

local function apply_effect(joker, id)
    local e = joker and joker.ability and joker.ability.extra
    local fx = EFFECT_BY_ID[id]
    if type(e) ~= "table" or not fx then
        return
    end
    D.expire(joker)
    e.cur_good = fx.good
    register_result(joker, fx.good)
    EFFECT_APPLY[id](joker, e)
    joker:juice_up(0.6, 0.5)
end

-- Reset efek di akhir ronde --
function D.expire(joker)
    local e = joker and joker.ability and joker.ability.extra
    if type(e) ~= "table" then
        return
    end
    if (e.hs or 0) > 0 and G.hand then
        G.hand:change_size(e.hs)
        e.hs = 0
    end
    if (e.deb_id or 0) ~= 0 and G.jokers then
        for _, other in ipairs(G.jokers.cards) do
            if other.sort_id == e.deb_id and SMODS.debuff_card then
                SMODS.debuff_card(other, false, "stellarity_drink")
            end
        end
        e.deb_id = 0
    end
    e.buff_kind, e.buff_val, e.cur_text, e.nausea_round = "", 0, "", false
end

local function slide_down()
    if D.slide then
        return
    end
    D.slide = { hand_y = G.hand.T.y, deck_y = G.deck and G.deck.T.y }
    G.hand.T.y = D.slide.hand_y + CFG.hand_drop
    if G.deck and D.slide.deck_y then
        G.deck.T.y = D.slide.deck_y + CFG.hand_drop
    end
end

local function slide_up()
    local sl = D.slide
    if not sl then
        return
    end
    D.slide = nil
    if G.hand then
        G.hand.T.y = sl.hand_y
    end
    if G.deck and sl.deck_y then
        G.deck.T.y = sl.deck_y
    end
    local b = sl.btn
    if b and not b.REMOVED and b.alignment and b.alignment.offset and sl.btn_y then
        b.alignment.offset.y = sl.btn_y
    end
end

local function enforce_slide()
    local sl = D.slide
    if not sl then
        return
    end
    if G.hand then
        G.hand.T.y = sl.hand_y + CFG.hand_drop
    end
    if G.deck and sl.deck_y then
        G.deck.T.y = sl.deck_y + CFG.hand_drop
    end
    local b = G.buttons
    if b and not b.REMOVED and b.alignment and b.alignment.offset then
        if sl.btn ~= b then
            sl.btn, sl.btn_y = b, b.alignment.offset.y
        end
        b.alignment.offset.y = sl.btn_y + CFG.hand_drop
    end
end

local mod_path = (SMODS.current_mod and SMODS.current_mod.path)
local GULP_FILE = "assets/sounds/gulp.ogg"
local gulp_data
D.gulp = nil -- { t0, dur }
local GULP_FADE = 0.8

local function play_gulp()
    local dur = 0.6
    local ok = pcall(function()
        if not gulp_data then
            gulp_data = love.filesystem.newFileData(NFS.read(mod_path .. GULP_FILE), "gulp.ogg")
        end
        local source = love.audio.newSource(gulp_data, "static")
        local snd = G.SETTINGS and G.SETTINGS.SOUND or {}
        local vol = ((snd.volume or 50) / 100) * ((snd.game_sounds_volume or 100) / 100)
        source:setVolume(math.max(0, math.min(1, vol)))
        dur = source:getDuration() or dur
        source:play()
        D.gulp_source = source
    end)
    if not ok then
        play_sound("glass1", 1.0, 0.6)
    end
    D.gulp = { t0 = love.timer.getTime(), dur = dur }
    return dur
end

local function gulp_level()
    local g = D.gulp
    if not g then
        return 0
    end
    local t = love.timer.getTime() - g.t0
    if t < 0 then
        return 0
    end
    if t > g.dur + GULP_FADE then
        D.gulp = nil
        return 0
    end
    if t <= g.dur then
        local rise = math.min(1, t / (g.dur * 0.2))
        return rise * (0.7 + 0.3 * math.abs(math.sin(t / g.dur * math.pi * 3)))
    end
    local f = 1 - (t - g.dur) / GULP_FADE
    return f * f * 0.7
end
D.gulp_level = gulp_level

-- UI pilih minuman --
local function cleanup(chosen)
    local area, label = D.area, D.label
    if area then
        for _, c in ipairs(area.cards) do
            pcall(function()
                c:start_dissolve(nil, c ~= chosen)
            end)
        end
    end
    pcall(function()
        if label then
            label:remove()
        end
    end)
    D.label = nil
    G.E_MANAGER:add_event(
        Event({
            trigger = "after",
            delay = 1.0,
            blocking = false,
            func = function()
                pcall(function()
                    if area and not area.REMOVED then
                        area:remove()
                    end
                end)
                slide_up()
                D.area = nil
                D.choosing, D.active = false, false
                return true
            end,
        }),
        "other"
    )
end

function D.choose(card)
    if D.choosing or not D.area then
        return
    end
    D.choosing = true
    local effect = card.ability and card.ability.extra and card.ability.extra.effect
    local joker = D.joker
    local gulp_dur = play_gulp()
    card:juice_up(0.7, 0.6)
    for _, c in ipairs(D.area.cards) do
        c.states.click.can = false
        c.states.hover.can = false
    end
    G.E_MANAGER:add_event(
        Event({
            trigger = "after",
            delay = math.max(0.5, gulp_dur),
            blocking = false,
            func = function()
                pcall(apply_effect, joker, effect)
                cleanup(card)
                return true
            end,
        }),
        "other"
    )
end

local function bubble_layer(colour, radius, padding, nodes)
    return { n = G.UIT.R, config = { align = "cm", colour = colour, r = radius, padding = padding }, nodes = nodes }
end

local function build_bubble(joker)
    local text = DynaText({
        string = { "Pick a drink, Darling!" },
        colours = { { 1.0, 0.83, 0.92, 1 } },
        shadow = true,
        bump = true,
        spacing = 1,
        scale = 0.5,
        pop_in = 0.25,
    })
    text.stellarity_shake = true
    local core = bubble_layer({ 0.02, 0.0, 0.03, 1 }, 0.22, 0.14, {
        { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.O, config = { object = text } } } },
    })
    local rim = bubble_layer({ 0.24, 0.04, 0.13, 1 }, 0.26, 0.06, { core })
    local outline = bubble_layer({ 1.0, 0.37, 0.66, 1 }, 0.3, 0.05, { rim })
    local glow1 = bubble_layer({ 1.0, 0.37, 0.66, 0.22 }, 0.36, 0.09, { outline })
    local glow2 = bubble_layer({ 1.0, 0.37, 0.66, 0.10 }, 0.42, 0.10, { glow1 })
    D.label = UIBox({
        definition = { n = G.UIT.ROOT, config = { align = "cm", colour = G.C.CLEAR }, nodes = { glow2 } },
        config = { align = "bm", offset = { x = 0, y = 0.05 }, major = joker, bond = "Weak" },
    })
    pcall(function()
        D.label:juice_up(0.3, 0.3)
    end)
end

local function build_area()
    local w = G.CARD_W * 3 + CFG.drink_gap
    local h = G.CARD_H
    local x = G.ROOM.T.w / 2 - w / 2
    local y = G.ROOM.T.h / 2 - h / 2 + 0.2
    local area = CardArea(x, y, w, h, { card_limit = 3, type = "joker", highlight_limit = 0 })
    area.stellarity_bare = true -- tanpa angka 3/3
    area.stellarity_nobg = true -- tanpa kotak background
    D.area = area
    for i = 1, 3 do
        local drink = Card(
            area.T.x + area.T.w / 2 - G.CARD_W / 2,
            -G.CARD_H * 1.5,
            G.CARD_W,
            G.CARD_H,
            nil,
            G.P_CENTERS[DRINK_KEY],
            { bypass_discovery_center = true, bypass_discovery_ui = true }
        )
        drink.stellarity_drink = true
        drink.ability.extra = { effect = pick_effect(i) }
        drink.states.drag.can = false
        area:emplace(drink)
        G.E_MANAGER:add_event(
            Event({
                trigger = "after",
                delay = 0.15 * i,
                blocking = false,
                func = function()
                    play_sound("cardSlide" .. (i % 2 + 1), 0.9 + i * 0.05, 0.6)
                    if drink and not drink.REMOVED then
                        drink:juice_up(0.3, 0.3)
                    end
                    return true
                end,
            }),
            "other"
        )
    end
    pcall(build_bubble, D.joker)
end

local function give_up()
    slide_up()
    D.active = false
end

function D.start(joker)
    if D.active or not (G.hand and G.ROOM and G.jokers) then
        return
    end
    D.active, D.choosing, D.joker = true, false, joker
    local began = love.timer.getTime()
    local ready_at
    G.E_MANAGER:add_event(
        Event({
            trigger = "immediate",
            blocking = false,
            blockable = false,
            func = function()
                if not D.active or D.choosing then
                    return true
                end
                local now = love.timer.getTime()
                local played = G.GAME and G.GAME.current_round and G.GAME.current_round.hands_played or 0
                if played > 0 or now - began > 60 or G.STAGE ~= G.STAGES.RUN then
                    give_up()
                    return true
                end
                if G.STATE == G.STATES.SELECTING_HAND and G.hand and #G.hand.cards > 0 then
                    ready_at = ready_at or (now + CFG.delay)
                    if now >= ready_at then
                        local ok = pcall(function()
                            G.hand:unhighlight_all()
                            slide_down()
                            build_area()
                        end)
                        if not ok then
                            give_up()
                        end
                        return true
                    end
                else
                    ready_at = nil
                end
                return false
            end,
        }),
        "other"
    )
end

-- Klik minuman --
local base_click = Card.click
function Card:click(...)
    if self.stellarity_drink then
        D.choose(self)
        return
    end
    return base_click(self, ...)
end

local base_start_run = Game.start_run
function Game:start_run(...)
    D.active, D.choosing, D.area, D.label, D.slide = false, false, nil, nil, nil
    return base_start_run(self, ...)
end

-- Tooltip --
local STAGES =
    { { 0, "Sober" }, { 5, "Tipsy" }, { 10, "Buzzed" }, { 15, "Drunk" }, { 20, "Hammered" }, { 25, "Wasted" } }

local function stage_name(drinks)
    local name = STAGES[1][2]
    for _, st in ipairs(STAGES) do
        if drinks >= st[1] then
            name = st[2]
        end
    end
    return name
end

function D.loc_vars(card)
    local e = card.ability.extra
    local drinks = e.drinks or 0
    local has = e.cur_text and e.cur_text ~= ""
    local colour = G.C.UI.TEXT_INACTIVE
    if has then
        colour = e.cur_good and G.C.GREEN or G.C.RED
    end
    return {
        vars = {
            tostring(drinks),
            stage_name(drinks),
            has and e.cur_text or "None",
            colours = { colour },
        },
    }
end

-- Sprite sesuai tahap --
function D.update_sprite(card)
    local e = card.ability and card.ability.extra
    if type(e) ~= "table" or not e.form then
        return
    end
    local sprite = card.children and card.children.center
    if sprite and sprite.set_sprite_pos and card.stellarity_form ~= e.form then
        card.stellarity_form = e.form
        sprite:set_sprite_pos({ x = D.FORM_COL[e.form] or 5, y = 0 })
    end
end

-- Pusing layar (nausea) --
local amp_now = 0

local AMP_STEPS = { { 0, 0 }, { 4, 0 }, { 5, 0.18 }, { 10, 0.5 }, { 15, 1.0 }, { 20, 1.8 }, { 25, 3.0 }, { 40, 3.6 } }

local function drink_amp(n)
    for i = 2, #AMP_STEPS do
        local lo, hi = AMP_STEPS[i - 1], AMP_STEPS[i]
        if n <= hi[1] then
            local f = (n - lo[1]) / math.max(1, hi[1] - lo[1])
            return lo[2] + (hi[2] - lo[2]) * f
        end
    end
    return AMP_STEPS[#AMP_STEPS][2]
end

local function target_amp()
    local joker = find_soule()
    if not joker then
        return 0
    end
    local e = joker.ability.extra
    local amp = drink_amp(e.drinks or 0)
    if e.nausea_round then
        amp = amp + 0.4 + 0.1 * (e.nausea or 1)
    end
    if e.form == 2 then
        amp = math.max(amp, 1.6)
    end
    return amp
end

local function scramble_on()
    local joker = find_soule()
    return joker ~= nil and joker.ability.extra.form == 2
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if D.slide then
        pcall(enforce_slide)
    end
    if G.STAGE == G.STAGES.RUN then
        local ok, target = pcall(target_amp)
        amp_now = amp_now + ((ok and target or 0) - amp_now) * math.min(1, (dt or 0.016) * 2)
        if amp_now < 0.005 then
            amp_now = 0
        end
        local ok2, on = pcall(scramble_on)
        D.scramble = ok2 and on or false
    else
        amp_now, D.scramble = 0, false
    end
end

local base_gfx_draw = love.graphics.draw
love.graphics.draw = function(drawable, ...)
    local g = (D.gulp and gulp_level()) or 0
    if (amp_now > 0 or g > 0.01) and G and G.CANVAS and drawable == G.CANVAS then
        local w, h = love.graphics.getDimensions()
        local t = love.timer.getTime()
        local a = amp_now
        local args = { n = select("#", ...), ... }
        local function pass(phase, alpha, dx, dy, sc, rot)
            local r, gr, b, al = love.graphics.getColor()
            love.graphics.push()
            love.graphics.translate(
                w / 2 + math.sin(t * 1.3 + phase) * w * 0.012 * a + (dx or 0),
                h / 2 + math.cos(t * 1.7 + phase) * h * 0.012 * a + (dy or 0)
            )
            love.graphics.rotate(math.sin(t * 0.9 + phase) * 0.035 * a + (rot or 0))
            love.graphics.shear(math.sin(t * 0.7 + phase) * 0.03 * a, math.cos(t * 0.8 + phase) * 0.02 * a)
            local s = (1 + 0.045 * a + math.sin(t * 1.1 + phase) * 0.02 * a) * (sc or 1)
            love.graphics.scale(s, s)
            love.graphics.translate(-w / 2, -h / 2)
            if alpha then
                love.graphics.setColor(r, gr, b, al * alpha)
            end
            local ret = base_gfx_draw(drawable, unpack(args, 1, args.n))
            love.graphics.pop()
            love.graphics.setColor(r, gr, b, al)
            return ret
        end
        local sx = (math.random() - 0.5) * w * 0.028 * g
        local sy = (math.random() - 0.5) * h * 0.028 * g
        local sr = (math.random() - 0.5) * 0.03 * g
        local ret = pass(0, nil, sx, sy, 1 + 0.025 * g, sr)
        local ghost = math.max(a > 1.2 and math.min(0.45, (a - 1.2) * 0.25) or 0, 0.55 * g)
        if ghost > 0.01 then
            local spread = w * (0.012 + 0.03 * g) * (0.6 + 0.4 * math.sin(t * 8))
            pass(1.7 + math.sin(t) * 0.5, ghost, sx - spread, sy + h * 0.004 * g, 1 + 0.03 * g, sr)
            pass(-1.3 + math.cos(t) * 0.5, ghost * 0.8, sx + spread, sy - h * 0.004 * g, 1 + 0.015 * g, -sr)
        end
        return ret
    end
    return base_gfx_draw(drawable, ...)
end

local function scramble(text, sec, id)
    local n = 0
    return (
        text:gsub("%d", function()
            n = n + 1
            return tostring((sec * 7919 + n * 104729 + id * 31 + n * n * 13) % 10)
        end)
    )
end

if UIElement and UIElement.draw_self then
    local base_draw_self = UIElement.draw_self
    function UIElement:draw_self(...)
        local cfg = self.config
        if cfg and cfg.text_drawable and cfg.text ~= nil then
            if D.scramble then
                local text = tostring(cfg.text)
                if text:find("%d") then
                    local sec = math.floor(G.TIMERS.REAL)
                    if cfg.stellarity_sec ~= sec or cfg.stellarity_src ~= text then
                        cfg.stellarity_sec, cfg.stellarity_src = sec, text
                        pcall(function()
                            cfg.text_drawable:set(scramble(text, sec, self.ID or 0))
                        end)
                    end
                end
            elseif cfg.stellarity_sec then
                cfg.stellarity_sec, cfg.stellarity_src = nil, nil
                pcall(function()
                    cfg.text_drawable:set(tostring(cfg.text))
                end)
            end
        end
        return base_draw_self(self, ...)
    end
end

local function scramble_dynatext(self)
    if not D.scramble and not self.stellarity_scr_used then
        return
    end
    local sec = math.floor(G.TIMERS.REAL)
    for _, entry in ipairs(self.strings or {}) do
        for _, letter in ipairs(entry.letters or {}) do
            local ch = letter.char
            if type(ch) == "string" and letter.letter and letter.letter.set then
                if D.scramble and ch:match("^%d$") then
                    if letter.stellarity_sec ~= sec then
                        letter.stellarity_sec = sec
                        self.stellarity_scr_used = true
                        letter.letter:set(
                            tostring((sec * 7919 + (letter.stellarity_n or 0) * 31 + math.random(0, 9)) % 10)
                        )
                    end
                elseif letter.stellarity_sec then
                    letter.stellarity_sec = nil
                    letter.letter:set(ch)
                end
            end
        end
    end
    if not D.scramble then
        self.stellarity_scr_used = nil
    end
end

local NAME_STYLES = { ["Femme Soule"] = "femme", ["Asta"] = "asta" }

local function name_style(config)
    local s = config and config.string
    if type(s) == "table" then
        s = s[1]
    end
    if type(s) == "table" then
        s = s.string
    end
    return NAME_STYLES[s]
end

local base_dyna_init = DynaText.init
function DynaText:init(config, ...)
    local style = name_style(config)
    if style == "asta" then
        config.colours = { { 0.02, 0.0, 0.01, 1 } }
        config.shadow = false
    end
    local ret = base_dyna_init(self, config, ...)
    if style then
        self.stellarity_fx = style
    end
    return ret
end

local function draw_name_fx(self, base, ...)
    local args = { n = select("#", ...), ... }
    local vt, cfg, cols = self.VT, self.config, self.colours
    if not (vt and cfg and cols) then
        return false
    end
    local style = self.stellarity_fx
    local ox, oy, shadow = vt.x, vt.y, cfg.shadow
    local saved = {}
    for i = 1, #cols do
        saved[i] = cols[i]
    end
    local t = G.TIMERS.REAL
    local pulse = 0.55 + 0.45 * math.sin(t * 3.0)

    local function pass(dx, dy, colour)
        for i = 1, #cols do
            cols[i] = colour
        end
        vt.x, vt.y = ox + dx, oy + dy
        base(self, unpack(args, 1, args.n))
    end

    local function ring(r, colour)
        for k = 0, 7 do
            local ang = k * math.pi / 4
            pass(math.cos(ang) * r, math.sin(ang) * r, colour)
        end
    end

    local ok = pcall(function()
        cfg.shadow = false
        if style == "asta" then
            ring(0.17, { 1.0, 0.08, 0.12, 0.08 * (0.7 + 0.3 * pulse) })
            ring(0.12, { 1.0, 0.08, 0.12, 0.16 * (0.7 + 0.3 * pulse) })
            ring(0.07, { 1.0, 0.1, 0.14, 0.30 * (0.7 + 0.3 * pulse) })
            ring(0.028, { 1.0, 0.12, 0.16, 1 })
        else
            for r = 1, 2 do
                local rad = 0.05 + r * 0.06
                ring(rad, { 1, 1, 1, (r == 1 and 0.22 or 0.10) * (0.6 + 0.4 * pulse) })
            end
            ring(0.032, { 1.0, 0.36, 0.66, 1 })
        end
    end)
    for i = 1, #saved do
        cols[i] = saved[i]
    end
    vt.x, vt.y, cfg.shadow = ox, oy, shadow
    return ok
end

local base_dyna_draw = DynaText.draw
function DynaText:draw(...)
    pcall(scramble_dynatext, self)
    if self.stellarity_shake and self.VT then
        local vt = self.VT
        local ox, oy = vt.x, vt.y
        vt.x, vt.y = ox + (math.random() - 0.5) * 0.035, oy + (math.random() - 0.5) * 0.035
        local ret = base_dyna_draw(self, ...)
        vt.x, vt.y = ox, oy
        return ret
    end
    if self.stellarity_fx then
        pcall(draw_name_fx, self, base_dyna_draw, ...)
    end
    return base_dyna_draw(self, ...)
end

local base_bounding = CardArea.draw_boundingrect
if base_bounding then
    function CardArea:draw_boundingrect(...)
        if self.stellarity_nobg then
            return
        end
        return base_bounding(self, ...)
    end
end

local LIQUID_SHADER = "stellarity_liquid"
local liquid_ok

local function ensure_liquid_shader()
    if liquid_ok ~= nil then
        return liquid_ok
    end
    liquid_ok = false
    pcall(function()
        local code = NFS.read(mod_path .. "assets/shaders/stellarity_liquid.fs")
        G.SHADERS[LIQUID_SHADER] = love.graphics.newShader(code)
        liquid_ok = G.SHADERS[LIQUID_SHADER] ~= nil
    end)
    return liquid_ok
end

local base_card_draw = Card.draw
function Card:draw(layer, ...)
    local ret = base_card_draw(self, layer, ...)
    if
        self.stellarity_drink
        and layer ~= "shadow"
        and not self.REMOVED
        and self.states
        and self.states.visible
        and self.children
        and self.children.center
        and ensure_liquid_shader()
    then
        local ok = pcall(function()
            local t = G.TIMERS.REAL
            self.children.center:draw_shader(LIQUID_SHADER, nil, { t, t }, nil, self.children.center)
        end)
        if not ok then
            love.graphics.setShader()
            liquid_ok = false
        end
    end
    return ret
end
