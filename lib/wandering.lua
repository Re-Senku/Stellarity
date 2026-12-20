-- Wandering Shop --

Stellarity = Stellarity or {}

local Face = Stellarity.TraderFace
local W = { state = "closed", active = false, broken = false }
Stellarity.Wandering = W

-- Angka yang gampang di-tweak --
local CFG = {
    tint = { 0.50, 0.30, 0.14 },
    tint_alpha = 0.40,
    blur_passes = 2,
    dur_in = 0.8,
    dur_out = 0.45,
    trader_x = 0.85,
    trader_h = 0.66,
    trader_cut = 11,
    trader_yaw = -6,
    look_smooth = 8,
    wave_delay = 0.7,
    wave_len = 2.6,
    greet = { "Hello, traveler!", "Care to browse my wares?" },
    greet_cps = 26,
    greet_hold = 2.6,
    chat_first = { 6, 9 },
    chat_gap = { 10, 16 },
    hover_talk_delay = 1.1,
    hover_cooldown = 14,
    blink_gap = { 2.4, 5.2 },
    expr_blend = 0.16,
    bag_y = 0.49,
    bag_h = 0.66,
    canvas = 768,
    msaa = 4,
}
W.CFG = CFG

local mod_path = (SMODS.current_mod and SMODS.current_mod.path)
    or (SMODS.Mods and SMODS.Mods.Stellarity and SMODS.Mods.Stellarity.path)
local layout = assert(SMODS.load_file("lib/wandering_layout.lua"))()
local model_def = assert(SMODS.load_file("lib/trader_model.lua"))()

local function clamp(x, a, b)
    return math.max(a, math.min(b, x))
end
local function ease_out_cubic(p)
    return 1 - (1 - p) ^ 3
end
local function ease_out_back(p)
    local c1 = 1.15
    local c3 = c1 + 1
    return 1 + c3 * (p - 1) ^ 3 + c1 * (p - 1) ^ 2
end

local base_set_canvas = love.graphics.setCanvas
local base_toggle_shop = G.FUNCS.toggle_shop

-- Asset --
local A

local function read_image(rel)
    local path = mod_path .. "assets/" .. rel
    local ok, data = pcall(NFS.newFileData, path)
    if not ok or not data then
        data = love.filesystem.newFileData(NFS.read(path), rel)
    end
    return love.graphics.newImage(data)
end

local BLUR_SRC = [[
extern vec2 dir;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
    vec4 s = Texel(tex, uv) * 0.2270270270;
    s += Texel(tex, uv + dir * 1.3846153846) * 0.3162162162;
    s += Texel(tex, uv - dir * 1.3846153846) * 0.3162162162;
    s += Texel(tex, uv + dir * 3.2307692308) * 0.0702702703;
    s += Texel(tex, uv - dir * 3.2307692308) * 0.0702702703;
    return s * color;
}
]]

local function ensure_assets()
    if A then
        return true
    end
    if W.broken then
        return false
    end
    local ok, err = pcall(function()
        local a = {}
        a.bag = read_image("shop/bag.png")
        a.bag:setFilter("linear", "linear")
        local tex = read_image("trader/trader.png")
        a.trader = Stellarity.R3D.new(
            Face.extend(Stellarity.R3D.add_wave_arm(model_def, 1)),
            { yaw = CFG.trader_yaw, size = CFG.canvas, fit = 40 }
        )
        a.trader:init_gpu(tex, CFG.msaa)
        a.leave = read_image("shop/leave_button.png")
        a.leave:setFilter("linear", "linear")
        local logo_ok, logo = pcall(read_image, "shop/shop_logo.png")
        if logo_ok and logo then
            logo:setFilter("linear", "linear")
            a.logo = logo
        end
        a.shader = love.graphics.newShader(BLUR_SRC)
        a.quads = {}
        A = a
    end)
    if not ok then
        W.broken = true
        return false
    end
    return true
end

-- Blur --
local function ensure_blur(w, h)
    local B = A.blur
    if B and B.w == w and B.h == h then
        return B
    end
    B = { w = w, h = h }
    local function make(div)
        local c = love.graphics.newCanvas(math.max(1, math.floor(w / div)), math.max(1, math.floor(h / div)))
        c:setFilter("linear", "linear")
        return c
    end
    B.half = make(2)
    B.a, B.b = B.half, make(2)
    A.blur = B
    return B
end

local function draw_blur(fade, w, h)
    local B = ensure_blur(w, h)
    local src = G.AA_CANVAS or G.CANVAS
    love.graphics.push()
    love.graphics.origin()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode("replace")
    base_set_canvas(B.half)
    love.graphics.draw(src, 0, 0, 0, B.half:getWidth() / w, B.half:getHeight() / h)
    if B.a ~= B.half then
        base_set_canvas(B.a)
        love.graphics.draw(B.half, 0, 0, 0, B.a:getWidth() / B.half:getWidth(), B.a:getHeight() / B.half:getHeight())
    end
    -- blur 2 arah
    love.graphics.setShader(A.shader)
    local bw, bh = B.a:getWidth(), B.a:getHeight()
    for _ = 1, CFG.blur_passes do
        base_set_canvas(B.b)
        A.shader:send("dir", { 1 / bw, 0 })
        love.graphics.draw(B.a)
        base_set_canvas(B.a)
        A.shader:send("dir", { 0, 1 / bh })
        love.graphics.draw(B.b)
    end
    love.graphics.setShader()
    love.graphics.pop()
    base_set_canvas()
    love.graphics.setScissor()
    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(1, 1, 1, fade)
    love.graphics.draw(B.a, 0, 0, 0, w / bw, h / bh)
    -- filter coklat
    local t = CFG.tint
    love.graphics.setColor(t[1], t[2], t[3], CFG.tint_alpha * fade)
    love.graphics.rectangle("fill", 0, 0, w, h)
end

-- Mouse --
local function mouse_canvas()
    local mx, my = love.mouse.getPosition()
    local ww, wh = love.graphics.getDimensions()
    local cw, ch = G.CANVAS:getDimensions()
    local s = math.min(ww / cw, wh / ch)
    return (mx - (ww - cw * s) / 2) / s, (my - (wh - ch * s) / 2) / s
end

local function inside(x, y, rx, ry, rw, rh)
    return x >= rx and x <= rx + rw and y >= ry and y <= ry + rh
end

-- Stok --
local FILL_CHANCE = 0.6
local EXTRA_STOCK = {
    { key = "c_stellarity_suspicious_potion", chance = 0.5 },
    { key = "c_stellarity_book_of_knowledge", chance = 0.4 },
    { key = "c_stellarity_belt", chance = 0.3 },
    { key = "c_stellarity_jellyfish_necklace", chance = 0.3 },
    { key = "c_stellarity_reflection_necklace", chance = 0.3 },
    { key = "c_stellarity_golden_apple", chance = 0.45 },
    { key = "c_stellarity_enchanted_golden_apple", chance = 0.2 },
    { key = "c_stellarity_moonlight_sword", chance = 0.2 },
    { key = "c_stellarity_heros_sword", chance = 0.2 },
    { key = "c_stellarity_voidstone_ring", chance = 0.25 },
    { key = "c_stellarity_watchers_ring", chance = 0.25 },
    { key = "c_stellarity_emberheart_ring", chance = 0.25 },
    { key = "c_stellarity_bloodpact_gauntlet", chance = 0.25 },
    { key = "c_stellarity_permafrost_gauntlet", chance = 0.25 },
    { key = "c_stellarity_pyre_gauntlet", chance = 0.25 },
    { key = "c_stellarity_void_balls", chance = 0.25 },
    { key = "c_stellarity_c_m_ult", chance = 0.05 },
    { key = "c_stellarity_entangled_rings", chance = 0.3 },
    { key = "c_stellarity_siphon_necklace", chance = 0.25 },
    { key = "c_stellarity_evergreen_ring", chance = 0.25 },
    { key = "c_stellarity_music_disc", chance = 0.2 },
    { key = "c_stellarity_suspicious_mushroom", chance = 0.4 },
    { key = "c_stellarity_bruteskin_belt", chance = 0.12 },
    { key = "c_stellarity_box_of_chocolate", chance = 0.4 },
    { key = "c_stellarity_target_dice", chance = 0.2 },
    { key = "c_stellarity_permafrost_cube", chance = 0.2 },
    { key = "c_stellarity_rock_candy_ring", chance = 0.3 },
    { key = "c_stellarity_ring_of_chips", chance = 0.3 },
    { key = "c_stellarity_gamblers_chain", chance = 0.2 },
    { key = "c_stellarity_anklet_imprisoned", chance = 0.2 },
    { key = "c_stellarity_bloodstones", chance = 0.1 },
    { key = "c_stellarity_power_of_malice", chance = 0.08 },
    { key = "c_stellarity_totem_of_undying", chance = 0.15 },
    { key = "c_stellarity_blood_chalice", chance = 0.1 },
    { key = "c_stellarity_echo_chamber", chance = 0.3 },
    { key = "c_stellarity_devils_eye", chance = 0.2 },
}

local TAG_PREFIX = "tag:"
local TAG_PRICE = {
    tag_negative = 9,
    tag_polychrome = 7,
    tag_holo = 6,
    tag_foil = 5,
    tag_double = 8,
    tag_boss = 6,
    tag_voucher = 7,
    tag_investment = 6,
    tag_buffoon = 6,
    tag_ethereal = 6,
    tag_meteor = 5,
    tag_standard = 5,
    tag_charm = 5,
    tag_rare = 6,
    tag_uncommon = 5,
    tag_top_up = 5,
    tag_orbital = 6,
    tag_d_six = 4,
    tag_juggle = 5,
}
local TAG_DEFAULT_PRICE = 4
local tag_defs = {}

local function tag_vars(tag_key, proto)
    local c = proto.config or {}
    local g = G.GAME or {}
    local v
    if proto.name == "Investment Tag" then
        v = { c.dollars }
    elseif proto.name == "Handy Tag" then
        v = { c.dollars_per_hand, (g.hands_played or 0) * (c.dollars_per_hand or 0) }
    elseif proto.name == "Garbage Tag" then
        v = { c.dollars_per_discard, (g.unused_discards or 0) * (c.dollars_per_discard or 0) }
    elseif proto.name == "Juggle Tag" then
        v = { c.h_size }
    elseif proto.name == "Skip Tag" then
        v = { c.skip_bonus, (g.skips or 0) * (c.skip_bonus or 0) }
    elseif proto.name == "Economy Tag" then
        v = { c.max }
    elseif proto.name == "Top-up Tag" then
        v = { c.spawn_jokers }
    elseif proto.name == "Orbital Tag" then
        v = { "[poker hand]", c.levels }
    end
    if not v and proto.loc_vars then
        local ok, res = pcall(proto.loc_vars, proto, {}, { config = c, ability = {}, key = tag_key, name = proto.name })
        if ok and type(res) == "table" and res.vars then
            v = res.vars
        end
    end
    return v or {}
end

local function tag_def(key)
    local tag_key = key:sub(#TAG_PREFIX + 1)
    local cached = tag_defs[key]
    if cached then
        return cached
    end
    local proto = G.P_TAGS and G.P_TAGS[tag_key]
    if not proto then
        return nil
    end
    local name = proto.name or tag_key
    local ok, loc_name = pcall(localize, { type = "name_text", set = "Tag", key = tag_key })
    if ok and type(loc_name) == "string" and loc_name ~= "ERROR" then
        name = loc_name
    end
    local lines = {}
    local entry = G.localization
        and G.localization.descriptions
        and G.localization.descriptions.Tag
        and G.localization.descriptions.Tag[tag_key]
    local vars = tag_vars(tag_key, proto)
    for _, t in ipairs(entry and entry.text or {}) do
        local line = t:gsub("{[^}]*}", ""):gsub("#(%d)#", function(n)
            return tostring(vars[tonumber(n)] or "?")
        end)
        lines[#lines + 1] = line
    end
    if #lines == 0 then
        lines[1] = "Gives this Tag"
    end
    local def = {
        key = key,
        name = name,
        price = TAG_PRICE[tag_key] or TAG_DEFAULT_PRICE,
        is_tag = true,
        tag_key = tag_key,
        tag_pos = proto.pos or { x = 0, y = 0 },
        atlas_full = proto.atlas or "tags",
        plain = lines,
        text = lines,
    }
    tag_defs[key] = def
    return def
end

local function pick_tag_key(seed, used)
    for attempt = 1, 12 do
        local pool, pool_key = get_current_pool("Tag")
        local key = pseudorandom_element(pool, pseudoseed(seed .. attempt))
        local guard = 0
        while key == "UNAVAILABLE" and guard < 30 do
            guard = guard + 1
            key = pseudorandom_element(pool, pseudoseed(pool_key .. seed .. attempt .. "_r" .. guard))
        end
        if key and key ~= "UNAVAILABLE" and not used[key] then
            used[key] = true
            return TAG_PREFIX .. key
        end
    end
    return nil
end

local function def_of(key)
    if type(key) == "string" and key:sub(1, #TAG_PREFIX) == TAG_PREFIX then
        return tag_def(key)
    end
    return key
        and (
            (Stellarity.SPECIAL_BY_KEY and Stellarity.SPECIAL_BY_KEY[key])
            or (Stellarity.ITEM_BY_KEY and Stellarity.ITEM_BY_KEY[key])
        )
end

local function shuffle(list, seed)
    for i = #list, 2, -1 do
        local j = pseudorandom(pseudoseed(seed .. i), 1, i)
        list[i], list[j] = list[j], list[i]
    end
    return list
end

local function build_stock()
    G.GAME.stellarity_wandering = G.GAME.stellarity_wandering or {}
    local sold = G.GAME.stellarity_wandering.sold or {}
    local luck = 0.5 + pseudorandom("stellarity_wandering_luck") * 1.1
    local tag_chance = 0.25 + pseudorandom("stellarity_wandering_tag_chance") * 0.55
    local entries = {}
    if
        def_of("c_stellarity_stellar_greatsword")
        and not sold.c_stellarity_stellar_greatsword
        and pseudorandom("stellarity_wandering_sword") < 0.55 * luck
    then
        entries[#entries + 1] = "c_stellarity_stellar_greatsword"
    end
    for _, extra in ipairs(EXTRA_STOCK) do
        if
            def_of(extra.key)
            and not sold[extra.key]
            and pseudorandom("stellarity_wandering_" .. extra.key) < extra.chance * luck
        then
            entries[#entries + 1] = extra.key
        end
    end
    shuffle(entries, "stellarity_wandering_entry_")
    local order = {}
    for i = 1, #layout.slots do
        order[i] = i
    end
    shuffle(order, "stellarity_wandering_slot_")
    local stock = {}
    local used_tags = {}
    tag_defs = {}
    for n, slot in ipairs(order) do
        if entries[n] then
            stock[slot] = entries[n]
        elseif pseudorandom("stellarity_wandering_fill" .. slot) < tag_chance then
            stock[slot] = pick_tag_key("stellarity_wandering_tag" .. slot, used_tags)
        end
    end
    if next(stock) == nil then
        stock[order[1]] = pick_tag_key("stellarity_wandering_tag_fallback", used_tags)
    end
    W.stock = stock
end

local function get_font()
    return (G.LANG and G.LANG.font and G.LANG.font.FONT) or love.graphics.getFont()
end

local function item_quad(def, image)
    local q = A.quads[def.key]
    if not q then
        local iw, ih = image:getDimensions()
        q = {}
        if def.tag_pos then
            local atlas = G.ASSET_ATLAS[def.atlas_full]
            local tw, th = (atlas and atlas.px) or 34, (atlas and atlas.py) or 34
            q[0] = love.graphics.newQuad(def.tag_pos.x * tw, def.tag_pos.y * th, tw, th, iw, ih)
            q.fw, q.fh = tw, th
        elseif def.frames then
            local fs = iw / Stellarity.ANIM_COLS
            local col = def.col or 0
            for f = 0, def.frames - 1 do
                q[f] = love.graphics.newQuad(col * fs, f * fs, fs, fs, iw, ih)
            end
            q.fw, q.fh = fs, fs
        else
            q[0] = love.graphics.newQuad((def.pos or 0) * ih, 0, ih, ih, iw, ih)
            q.fw, q.fh = ih, ih
        end
        A.quads[def.key] = q
    end
    return q
end

-- Harga --
local function price_of(def)
    local discount = G.GAME.discount_percent or 0
    return math.max(1, math.floor(def.price * (100 - discount) / 100 + 0.5))
end

local function say(text, colour)
    W.msg = { text = text, t = love.timer.getTime(), colour = colour or { 1, 1, 1, 1 } }
end

local function plain_lines(def)
    if def.plain then
        return def.plain
    end
    local lines = {}
    for _, t in ipairs(def.text or {}) do
        lines[#lines + 1] = (t:gsub("{[^}]*}", ""):gsub("#%d#", def.shop_var or "0"))
    end
    def.plain = lines
    return lines
end

local function rainbow_text(def, font)
    local now = love.timer.getTime()
    local slot = math.floor(now / 0.35)
    if def.name_slot ~= slot then
        def.name_slot = slot
        def.cur_name = Stellarity.POTION_NAMES[math.random(#Stellarity.POTION_NAMES)]
    end
    local parts = {}
    for i = 1, #def.cur_name do
        parts[#parts + 1] = Stellarity.rainbow(now * 1.4 + i * 0.22)
        parts[#parts + 1] = def.cur_name:sub(i, i)
    end
    return parts
end

local function print_malice(text, x, y, s, fh, alpha)
    local o = fh * s * 0.05
    local R, G_, B = 1.0, 0.2, 0.46
    for _, ring in ipairs({ { 3.2, 0.09 }, { 2.0, 0.2 } }) do
        love.graphics.setColor(R, G_, B, alpha * ring[2])
        for k = 0, 11 do
            local ang = k * math.pi / 6
            love.graphics.print(text, x + math.cos(ang) * o * ring[1], y + math.sin(ang) * o * ring[1], 0, s, s)
        end
    end
    love.graphics.setColor(R, G_, B, alpha)
    for dx = -1, 1 do
        for dy = -1, 1 do
            if dx ~= 0 or dy ~= 0 then
                love.graphics.print(text, x + dx * o, y + dy * o, 0, s, s)
            end
        end
    end
    love.graphics.setColor(0.05, 0, 0.07, alpha)
    love.graphics.print(text, x - o * 0.35, y, 0, s, s)
    love.graphics.print(text, x + o * 0.35, y, 0, s, s)
end

local function draw_tooltip(def, mx, my, w, h, font, alpha)
    local lines = plain_lines(def)
    local dynamic = def.effect_names and Stellarity.POTION_NAMES
    local ts, bs = (h * 0.034) / font:getHeight(), (h * 0.027) / font:getHeight()
    local pad, gap = h * 0.016, h * 0.008
    local fh = font:getHeight()
    local tw = font:getWidth(def.name) * ts
    for _, l in ipairs(lines) do
        tw = math.max(tw, font:getWidth(l) * bs)
    end
    for _, l in ipairs(dynamic or {}) do
        tw = math.max(tw, font:getWidth(l) * bs)
    end
    if def.badge then
        tw = math.max(tw, font:getWidth(def.badge) * bs + pad * 2)
    end
    local bw = tw + pad * 2
    local bh = fh * ts + gap * 2 + (#lines + (dynamic and 1 or 0)) * (fh * bs + gap * 0.5) + pad * 2
    local badge_h = def.badge and (fh * bs + pad) or 0
    local x = math.max(4, math.min(mx + h * 0.025, w - bw - 4))
    local y = math.max(4, math.min(my + h * 0.025, h - bh - badge_h - gap * 2 - 4))
    love.graphics.setColor(0.08, 0.06, 0.05, 0.92 * alpha)
    love.graphics.rectangle("fill", x, y, bw, bh, pad * 0.6, pad * 0.6)
    love.graphics.setColor(0.54, 0.42, 0.29, alpha)
    local lw = love.graphics.getLineWidth()
    love.graphics.setLineWidth(math.max(1, h * 0.003))
    love.graphics.rectangle("line", x, y, bw, bh, pad * 0.6, pad * 0.6)
    love.graphics.setLineWidth(lw)
    love.graphics.setColor(1, 1, 1, alpha)
    if Stellarity.has_malice and Stellarity.has_malice(def.name) then
        print_malice(def.name, x + pad, y + pad, ts, fh, alpha)
    else
        love.graphics.print(def.name, x + pad, y + pad, 0, ts, ts)
    end
    local cy = y + pad + fh * ts + gap * 2
    love.graphics.setColor(0.85, 0.85, 0.85, alpha)
    for _, l in ipairs(lines) do
        if Stellarity.has_malice and Stellarity.has_malice(l) then
            print_malice(l, x + pad, cy, bs, fh, alpha)
            love.graphics.setColor(0.85, 0.85, 0.85, alpha)
        else
            love.graphics.print(l, x + pad, cy, 0, bs, bs)
        end
        cy = cy + fh * bs + gap * 0.5
    end
    if dynamic then
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.print(rainbow_text(def, font), x + pad, cy, 0, bs, bs)
    end
    if def.badge then
        local tag_w = font:getWidth(def.badge) * bs + pad * 2
        local tag_x = x + (bw - tag_w) / 2
        local tag_y = y + bh + gap * 2
        love.graphics.setColor(0.42, 0.18, 0.21, alpha)
        love.graphics.rectangle("fill", tag_x, tag_y, tag_w, badge_h, pad * 0.6, pad * 0.6)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.print(def.badge, tag_x + pad, tag_y + pad * 0.5, 0, bs, bs)
    end
end

local TALK = {
    c_stellarity_stellar_greatsword = {
        { expr = "excited", text = { "This blade fell from the sky!", "Every Joker's worth doubles." } },
        { expr = "sly", text = { "A greatsword of stars...", "Doubles all your Jokers." } },
        { expr = "wink", text = { "Shh... this one's special.", "Only one per traveler." } },
    },
    c_stellarity_golden_apple = {
        { expr = "happy", text = { "Solid gold, and still", "crisp. Don't ask how." } },
    },
    c_stellarity_enchanted_golden_apple = {
        { expr = "excited", text = { "It glows on its own!", "One bite lasts an Ante." } },
        { expr = "wink", text = { "Rarest fruit in the", "land. Handle with care." } },
    },
    c_stellarity_moonlight_sword = {
        { expr = "thinking", text = { "It only shines at night,", "and your cards will too." } },
        { expr = "sly", text = { "Every card it touches", "turns to spades." } },
    },
    c_stellarity_heros_sword = {
        { expr = "pleased", text = { "A hero's blade. Bosses", "lose their tricks." } },
        { expr = "wink", text = { "Heroes aren't cheap,", "traveler. Neither is peace." } },
    },
    c_stellarity_voidstone_ring = {
        { expr = "worried", text = { "It hums when you", "get close to it..." } },
        { expr = "sly", text = { "The void is hungry,", "traveler. Feed it." } },
    },
    c_stellarity_watchers_ring = {
        { expr = "surprised", text = { "Did that gem just", "blink at me?" } },
        { expr = "thinking", text = { "It never looks away.", "Quite useful, really." } },
    },
    c_stellarity_emberheart_ring = {
        { expr = "pleased", text = { "Still warm. It burns", "brightest at the end." } },
    },
    c_stellarity_bloodpact_gauntlet = {
        { expr = "sly", text = { "Power has a price.", "This one takes a hand." } },
        { expr = "worried", text = { "Sign nothing you", "can't afford to lose." } },
    },
    c_stellarity_permafrost_gauntlet = {
        { expr = "thinking", text = { "Cold to the touch.", "Frozen cards ring twice." } },
    },
    c_stellarity_pyre_gauntlet = {
        { expr = "excited", text = { "Forged in a dying fire!", "It wants a sacrifice." } },
    },
    c_stellarity_entangled_rings = {
        { expr = "thinking", text = { "Matching cards, matching fate.", "They ring four times." } },
        { expr = "pleased", text = { "Twins always find each", "other. Then they echo." } },
    },
    c_stellarity_siphon_necklace = {
        { expr = "sly", text = { "Nothing you throw away", "is ever truly wasted." } },
        { expr = "pleased", text = { "It drinks what you", "discard. Feeds the rest." } },
    },
    c_stellarity_evergreen_ring = {
        { expr = "happy", text = { "Patience, traveler.", "Luck grows with time." } },
        { expr = "thinking", text = { "Every round, the odds", "bend a little more." } },
    },
    c_stellarity_music_disc = {
        { expr = "happy", text = { "Found it in a bastion.", "It never stops playing." } },
        { expr = "excited", text = { "Put it on and feel", "the whole shop dance!" } },
    },
    c_stellarity_suspicious_mushroom = {
        { expr = "sly", text = { "Found it growing in the", "dark. Eat it, I dare you." } },
        { expr = "surprised", text = { "It's... glowing a little.", "Your hands will thank you." } },
    },
    c_stellarity_bruteskin_belt = {
        { expr = "pleased", text = { "Cut from a brute's hide.", "Room for five more things." } },
        { expr = "excited", text = { "Tighten it up and your", "bag grows bigger!" } },
    },
    c_stellarity_box_of_chocolate = {
        { expr = "happy", text = { "Sweet! One bite and", "you can throw away more." } },
        { expr = "wink", text = { "You never know what", "you're gonna get." } },
    },
    c_stellarity_target_dice = {
        { expr = "thinking", text = { "Roll it with fewer", "discards, aim even better." } },
        { expr = "sly", text = { "The luck is in the", "cards you hold back." } },
    },
    c_stellarity_permafrost_cube = {
        { expr = "worried", text = { "Brrr... don't hold it", "for too long." } },
        { expr = "thinking", text = { "Whatever stays in your", "hand turns to ice." } },
    },
    c_stellarity_rock_candy_ring = {
        { expr = "happy", text = { "Sweet and crunchy! Every", "card tastes different." } },
        { expr = "wink", text = { "Two chips? Fifty? Who", "knows. Lick it and see." } },
    },
    c_stellarity_ring_of_chips = {
        { expr = "thinking", text = { "It feeds on the weakest", "hands. Humble, but it grows." } },
        { expr = "pleased", text = { "Play a High Card, and", "it only gets better." } },
    },
    c_stellarity_gamblers_chain = {
        { expr = "sly", text = { "Chips or cash? Let the", "chain decide for you." } },
        { expr = "excited", text = { "One in five, traveler!", "Feeling lucky?" } },
    },
    c_stellarity_anklet_imprisoned = {
        { expr = "worried", text = { "It chafes. Every step", "costs you a coin." } },
        { expr = "sly", text = { "Pay a little now, and", "collect triple later." } },
    },
    c_stellarity_bloodstones = {
        { expr = "worried", text = { "They're still warm...", "Everything turns to Mult." } },
        { expr = "sly", text = { "Half the time, the stones", "thirst. Hold on tight." } },
    },
    c_stellarity_totem_of_undying = {
        { expr = "pleased", text = { "Death comes for all.", "This one sends it away." } },
        { expr = "sly", text = { "One life, no refunds.", "Hold it close, traveler." } },
    },
    c_stellarity_power_of_malice = {
        { expr = "worried", text = { "Don't hold it too long.", "It wants to hold you." } },
        { expr = "sly", text = { "Fifty coins for a", "power that won't stay." } },
    },
    c_stellarity_c_m_ult = {
        { expr = "excited", text = { "Everything you own", "gets stronger. Everything!" } },
        { expr = "sly", text = { "Rare as a shooting star.", "Priced like one, too." } },
    },
    c_stellarity_void_balls = {
        { expr = "worried", text = { "They whisper when", "no one is looking..." } },
        { expr = "sly", text = { "Whatever you destroy,", "the void keeps." } },
    },
    c_stellarity_book_of_knowledge = {
        { expr = "thinking", text = { "Two cards, doubled chips.", "Forever. Read it well." } },
        { expr = "pleased", text = { "Ancient pages, fresh ink.", "Knowledge never fades." } },
    },
    c_stellarity_suspicious_potion = {
        { expr = "sly", text = { "Don't ask what's inside.", "Drink at your own risk." } },
        { expr = "wink", text = { "Might make you rich.", "Might not. Who knows?" } },
        { expr = "surprised", text = { "It changes every time", "I look at it..." } },
    },
    stellarity_random_tag = {
        { expr = "sly", text = { "A tag, picked blindly.", "Surprise is half the fun." } },
        { expr = "wink", text = { "Could be great.", "Could be a dud. Who knows?" } },
    },
    c_stellarity_coal = {
        { expr = "thinking", text = { "Coal. Plain, but it burns", "longer than you'd think." } },
        { expr = "pleased", text = { "Never underestimate", "a good lump of coal." } },
    },
    c_stellarity_lava_bucket = {
        { expr = "surprised", text = { "Careful! The bucket's", "still bubbling!" } },
        { expr = "excited", text = { "Lava! Burns hotter", "than anything here." } },
    },
    c_stellarity_blaze_cake = {
        { expr = "happy", text = { "Baked by the blazes", "themselves. Delicious!" } },
        { expr = "pleased", text = { "Warm, sweet, and", "dangerously hot." } },
    },
    c_stellarity_creative_blaze_cake = {
        { expr = "sly", text = { "That cake... is a bit", "unfair, if you ask me." } },
        { expr = "wink", text = { "The finest fuel money", "can buy. Don't tell." } },
    },
}
local BUY_TALK = {
    generic = {
        { expr = "happy", text = { "Pleasure doing business!" } },
        { expr = "pleased", text = { "A fine choice!" } },
        { expr = "wink", text = { "You have a good eye,", "traveler." } },
    },
    c_stellarity_stellar_greatsword = {
        { expr = "excited", text = { "The stars are yours now!", "Wield it well." } },
    },
    c_stellarity_book_of_knowledge = {
        { expr = "happy", text = { "A wise purchase!" } },
    },
    c_stellarity_suspicious_potion = {
        { expr = "sly", text = { "Heh heh... no refunds.", "Good luck!" } },
    },
}
local BROKE_TALK = {
    { expr = "annoyed", text = { "Come back when you", "have more coin." } },
    { expr = "sly", text = { "Hmm... your purse", "looks a bit light." } },
}
local FULL_TALK = { { expr = "worried", text = { "Your bag looks full,", "traveler." } } }
local OWNED_TALK = { { expr = "thinking", text = { "You already carry one", "of those." } } }
local SOLD_OUT_TALK = { { expr = "excited", text = { "You've cleaned me out!" } } }

local function pick(list)
    return list[math.random(1, #list)]
end
local function rand_between(r)
    return r[1] + math.random() * (r[2] - r[1])
end

local function face_params(now)
    local F = W.face
    if not F then
        return Face.NEUTRAL
    end
    if F.until_t and now >= F.until_t and F.name ~= "neutral" then
        W.face = { from = F.cur or Face.NEUTRAL, to = Face.EXPR.neutral, t0 = now, name = "neutral" }
        F = W.face
    end
    local k = clamp((now - F.t0) / CFG.expr_blend, 0, 1)
    k = k * k * (3 - 2 * k)
    F.cur = Face.mix(F.from, F.to, k)
    return F.cur
end

local function set_expr(name, hold, now)
    local from = (W.face and W.face.cur) or Face.NEUTRAL
    W.face = {
        from = from,
        to = Face.EXPR[name] or Face.EXPR.neutral,
        t0 = now,
        name = name,
        until_t = hold and (now + hold) or nil,
        cur = from,
    }
end

local function blink_value(now)
    if not W.next_blink then
        W.next_blink = now + rand_between(CFG.blink_gap)
    end
    local dt = now - W.next_blink
    if dt < 0 then
        return 0
    end
    if dt > 0.16 then
        W.next_blink = now + rand_between(CFG.blink_gap)
        if math.random() < 0.15 then
            W.next_blink = now + 0.25
        end
        return 0
    end
    return 1 - math.abs(dt / 0.08 - 1)
end

local function begin_talk(entry, t0, pitch)
    local lines = entry.text
    local flat = table.concat(lines)
    local total = #flat / CFG.greet_cps
    W.talk = { lines = lines, flat = flat, t0 = t0, spoken = 0, pitch = pitch or 0 }
    set_expr(entry.expr, (t0 - love.timer.getTime()) + total + CFG.greet_hold * 0.8, love.timer.getTime())
    if t0 > love.timer.getTime() then
        W.face_start = t0
    end
    W.next_chat = t0 + total + CFG.greet_hold + rand_between(CFG.chat_gap)
end

local function react(list, pitch)
    begin_talk(pick(list), love.timer.getTime(), pitch)
end

local function chat_about(key, pitch)
    local list = TALK[key]
        or (type(key) == "string" and key:sub(1, #TAG_PREFIX) == TAG_PREFIX and TALK.stellarity_random_tag)
    if list then
        begin_talk(pick(list), love.timer.getTime(), pitch)
    end
end

local function try_buy(i)
    local key = W.stock and W.stock[i]
    local def = def_of(key)
    if not def then
        return
    end
    local red = { 1, 0.35, 0.3, 1 }
    if key == "c_stellarity_stellar_greatsword" and Stellarity.has_sword and Stellarity.has_sword() then
        play_sound("cancel", 1, 0.6)
        react(OWNED_TALK)
        return say("You already own this!", red)
    end
    local price = price_of(def)
    if G.GAME.dollars - (G.GAME.bankrupt_at or 0) < price then
        play_sound("cancel", 1, 0.6)
        react(BROKE_TALK, -0.1)
        return say("Not enough money!", red)
    end
    if not def.is_tag and not Stellarity.has_room(key) then
        play_sound("cancel", 1, 0.6)
        react(FULL_TALK)
        return say("Inventory full!", red)
    end
    ease_dollars(-price)
    if def.is_tag then
        if Stellarity.random_tag then
            local ok, err = pcall(Stellarity.random_tag, def.tag_key)
        end
    else
        Stellarity.add_item(key, 1)
    end
    W.stock[i] = nil
    if def.passive then
        G.GAME.stellarity_wandering = G.GAME.stellarity_wandering or {}
        G.GAME.stellarity_wandering.sold = G.GAME.stellarity_wandering.sold or {}
        G.GAME.stellarity_wandering.sold[key] = true
    end
    W.selected = nil
    play_sound("coin3", 0.9 + math.random() * 0.1, 0.6)
    play_sound("timpani")
    say("Bought " .. def.name .. "!", { 0.55, 0.9, 0.5, 1 })
    local left = false
    for j = 1, #layout.slots do
        if W.stock[j] then
            left = true
        end
    end
    if left then
        react(BUY_TALK[key] or BUY_TALK.generic, 0.1)
    else
        react(SOLD_OUT_TALK, 0.12)
    end
end

-- Layout --
local function geometry(w, h, p_bag)
    local sb = CFG.bag_h * h / layout.h
    local bw, bh = layout.w * sb, layout.h * sb
    local bx = (w - bw) / 2
    local by = CFG.bag_y * h - bh / 2 + (1 - ease_out_cubic(p_bag)) * 0.35 * h
    local lw = 0.27 * h
    local lh = lw * 150 / 480
    return {
        sb = sb,
        bx = bx,
        by = by,
        bw = bw,
        bh = bh,
        lx = (w - lw) / 2,
        ly = by + bh + 0.025 * h,
        lw = lw,
        lh = lh,
    }
end

local function slot_rect(g, i)
    local s = layout.slots[i]
    return g.bx + s.x * g.sb, g.by + s.y * g.sb, s.w * g.sb, s.h * g.sb
end

-- Progres animasi --
local function progress(now)
    if W.state == "entering" then
        return clamp((now - W.t0) / CFG.dur_in, 0, 1)
    end
    if W.state == "leaving" then
        return clamp((now - W.t0) / CFG.dur_out, 0, 1)
    end
    return 1
end

local function fade_value(now)
    local p = progress(now)
    if W.state == "entering" then
        return ease_out_cubic(p)
    end
    if W.state == "leaving" then
        return 1 - p
    end
    return 1
end

-- Bubble ucapan --
local function draw_bubble(w, h, font, now)
    local t = W.talk
    if not t or not W.head_top then
        return
    end
    local age = now - t.t0
    if age < 0 then
        return
    end
    local total = #t.flat / CFG.greet_cps
    local life = total + CFG.greet_hold
    local pop = clamp(age / 0.25, 0, 1)
    local scale_k
    if W.state == "leaving" then
        local lp = progress(now)
        scale_k = 1 - clamp(lp / 0.5, 0, 1)
    elseif age > life then
        scale_k = 1 - clamp((age - life) / 0.2, 0, 1)
        if scale_k <= 0 then
            W.talk = nil
            return
        end
    else
        scale_k = ease_out_back(pop)
    end
    if scale_k <= 0.01 then
        return
    end

    local fh = font:getHeight()
    local ts = (h * 0.034) / fh
    local lines = t.lines
    local tw = 0
    for _, l in ipairs(lines) do
        tw = math.max(tw, font:getWidth(l) * ts)
    end
    local pad = h * 0.022
    local lh = fh * ts * 1.05
    local bw, bh = tw + pad * 2, #lines * lh + pad * 2
    local ax = W.head_x
    local ay = W.head_top - h * 0.012
    local bx = clamp(ax - bw * 0.62, 8, w - bw - 8)
    local by = ay - h * 0.04 - bh

    love.graphics.push()
    love.graphics.translate(ax, ay)
    love.graphics.scale(scale_k, scale_k)
    love.graphics.translate(-ax, -ay)
    local r = pad * 0.55
    local ox = math.max(1, h * 0.004)
    -- bayangan
    love.graphics.setColor(0, 0, 0, 0.3)
    love.graphics.rectangle("fill", bx, by + ox * 1.5, bw, bh, r, r)
    -- ekor
    local tailw = h * 0.02
    local tcx = clamp(ax, bx + r + tailw, bx + bw - r - tailw)
    local function tail(cr, cg, cb, grow)
        love.graphics.setColor(cr, cg, cb, 1)
        love.graphics.polygon("fill", tcx - tailw - grow, by + bh - 1, tcx + tailw + grow, by + bh - 1, ax, ay + grow)
    end
    love.graphics.setColor(0.18, 0.2, 0.24, 1)
    love.graphics.rectangle("fill", bx - ox, by - ox, bw + ox * 2, bh + ox * 2, r + ox, r + ox)
    tail(0.18, 0.2, 0.24, ox)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", bx, by, bw, bh, r, r)
    tail(1, 1, 1, 0)
    local shown = math.min(#t.flat, math.floor(age * CFG.greet_cps))
    local remain = shown
    love.graphics.setColor(0.17, 0.19, 0.22, 1)
    for i, l in ipairs(lines) do
        local n = math.min(#l, remain)
        if n > 0 then
            love.graphics.print(l:sub(1, n), bx + pad, by + pad + (i - 1) * lh, 0, ts, ts)
        end
        remain = remain - #l
        if remain <= 0 then
            break
        end
    end
    love.graphics.pop()
end

-- Suara ngomong --
local function talk_update(now)
    local t = W.talk
    if not t then
        return
    end
    local shown = math.min(#t.flat, math.max(0, math.floor((now - t.t0) * CFG.greet_cps)))
    while t.spoken < shown do
        t.spoken = t.spoken + 1
        local ch = t.flat:sub(t.spoken, t.spoken)
        if ch:match("%S") and t.spoken % 2 == 1 then
            pcall(play_sound, "voice" .. math.random(1, 11), 0.72 + (t.pitch or 0) + math.random() * 0.2, 0.45)
        end
    end
end

local function start_greeting(now)
    begin_talk({ expr = "pleased", text = CFG.greet }, now, 0)
    W.next_chat = now + rand_between(CFG.chat_first)
end

-- Gambar overlay --
local function draw_overlay()
    if not ensure_assets() then
        return
    end
    local now = love.timer.getTime()
    local w, h = G.CANVAS:getDimensions()
    local fade = fade_value(now)
    if fade <= 0 then
        return
    end
    local p = progress(now)

    -- simpan state graphics
    local prev_shader = love.graphics.getShader()
    local pr, pg, pb, pa = love.graphics.getColor()
    local prev_font = love.graphics.getFont()
    love.graphics.push()
    love.graphics.setBlendMode("alpha")

    draw_blur(fade, w, h)

    local slide
    if W.state == "entering" then
        slide = 1 - ease_out_back(p)
    elseif W.state == "leaving" then
        slide = ease_out_cubic(p)
    else
        slide = 0
    end
    local trader = A.trader
    local ppu = trader.size / trader.fit
    local scale = (CFG.trader_h * h) / (34 * ppu)
    local unit = CFG.trader_h * h / 34
    local tx = CFG.trader_x * w
    local ty = h + (CFG.trader_cut - 17) * unit
    ty = ty + slide * 0.6 * h
    local mxs, mys = mouse_canvas()
    local head_x, head_y = tx, ty - (29 - 17) * unit
    local tlx = clamp((mxs - head_x) / (0.5 * w), -1, 1)
    local tly = clamp((mys - head_y) / (0.5 * h), -1, 1)
    local dt = clamp(now - (W.last_t or now), 0, 0.1)
    W.last_t = now
    local k = 1 - math.exp(-CFG.look_smooth * dt)
    W.lx = (W.lx or 0) + (tlx - (W.lx or 0)) * k
    W.ly = (W.ly or 0) + (tly - (W.ly or 0)) * k
    local wp, wt = 0, 0
    if W.wave_t0 then
        wt = now - W.wave_t0
        if wt >= 0 and wt <= CFG.wave_len then
            wp = clamp(math.min(wt / 0.35, (CFG.wave_len - wt) / 0.35), 0, 1)
            wp = wp * wp * (3 - 2 * wp)
        end
    end
    local fp = face_params(now)
    local nod, turn, tilt = Face.apply(trader, fp, blink_value(now))
    trader:idle(now, W.lx, W.ly, wp, wt, nod, turn, tilt)
    trader:draw(tx, ty, scale, 1)
    W.head_x, W.head_top = head_x, ty - (35 - 17) * unit

    -- tas
    local pbag
    if W.state == "entering" then
        pbag = clamp((p - 0.3) / 0.7, 0, 1)
    elseif W.state == "leaving" then
        pbag = 1 - clamp(p / 0.7, 0, 1)
    else
        pbag = 1
    end
    local alpha = clamp(pbag * 1.5, 0, 1)
    local g = geometry(w, h, pbag)
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.draw(A.bag, g.bx, g.by, 0, g.sb, g.sb)

    if A.logo and layout.logo then
        local L = layout.logo
        local k = (L.w / 135) * g.sb
        local lx = g.bx + L.cx * g.sb - 81.5 * (L.w / 135) * g.sb
        local ly = g.by + L.cy * g.sb - 38 * (L.w / 135) * g.sb
        love.graphics.setColor(0, 0, 0, 0.35 * alpha)
        love.graphics.draw(A.logo, lx + 3 * g.sb, ly + 4 * g.sb, 0, k, k)
        love.graphics.setColor(1, 1, 1, alpha)
        love.graphics.draw(A.logo, lx, ly, 0, k, k)
    end

    -- slot + item
    local mx, my = mouse_canvas()
    local interactive = W.state == "open"
    local font = get_font()
    love.graphics.setFont(font)
    local hover_def
    for i = 1, #layout.slots do
        local sx, sy, sw, sh = slot_rect(g, i)
        local hover = interactive and inside(mx, my, sx, sy, sw, sh)
        local key = W.stock and W.stock[i]
        local def = def_of(key)
        if W.selected == i and def then
            hover = true
        end
        if hover and def then
            hover_def = def
        end
        if hover then
            love.graphics.setColor(1, 1, 1, 0.13 * alpha)
            love.graphics.rectangle("fill", sx, sy, sw, sh, sh * 0.15, sh * 0.15)
        end
        if def then
            local atlas = G.ASSET_ATLAS[def.atlas_full or ("stellarity_" .. (def.atlas or "Items"))]
            local image = atlas and atlas.image
            if image then
                local q = item_quad(def, image)
                local frame = def.frames and (math.floor(now * def.fps) % def.frames) or 0
                local size = sh * 0.88
                local k = size / q.fw
                local cx, cy = sx + sw * 0.38, sy + sh / 2 + (hover and -sh * 0.04 or 0)
                love.graphics.setColor(1, 1, 1, alpha)
                love.graphics.draw(image, q[frame], cx - size / 2, cy - size / 2, 0, k, k)
            end
            -- harga
            local text = "$" .. tostring(price_of(def))
            local ts = (sh * 0.34) / font:getHeight()
            local tx = sx + sw * 0.62
            local ty = sy + sh / 2 - font:getHeight() * ts / 2
            love.graphics.setColor(0, 0, 0, 0.6 * alpha)
            love.graphics.print(text, tx + sh * 0.025, ty + sh * 0.025, 0, ts, ts)
            local m = G.C.MONEY or { 0.3, 0.8, 0.4, 1 }
            love.graphics.setColor(m[1], m[2], m[3], alpha)
            love.graphics.print(text, tx, ty, 0, ts, ts)
        end
    end

    W.hover_key = hover_def and hover_def.key or nil

    local lhover = interactive and inside(mx, my, g.lx, g.ly, g.lw, g.lh)
    local br = lhover and 1.14 or 1
    local lift = lhover and -g.lh * 0.04 or 0
    local lk = g.lw / A.leave:getWidth()
    love.graphics.setColor(0, 0, 0, 0.35 * alpha)
    love.graphics.draw(A.leave, g.lx, g.ly + g.lh * 0.1 + lift, 0, lk, lk)
    love.graphics.setColor(math.min(1, br), math.min(1, br * 0.98), math.min(1, br * 0.95), alpha)
    love.graphics.draw(A.leave, g.lx, g.ly + lift, 0, lk, lk)
    local label = "Leave"
    local ts = (g.lh * 0.46) / font:getHeight()
    local lx0 = g.lx + (g.lw - font:getWidth(label) * ts) / 2
    local ly0 = g.ly + lift + (g.lh - font:getHeight() * ts) / 2
    love.graphics.setColor(0.25, 0.11, 0.04, 0.85 * alpha)
    love.graphics.print(label, lx0 + g.lh * 0.03, ly0 + g.lh * 0.04, 0, ts, ts)
    love.graphics.setColor(1, 0.93, 0.78, alpha)
    love.graphics.print(label, lx0, ly0, 0, ts, ts)

    local fh = font:getHeight()
    local money = "$" .. tostring(G.GAME and G.GAME.dollars or 0)
    local ms = (h * 0.05) / fh
    local m = G.C.MONEY or { 0.3, 0.8, 0.4, 1 }
    local mxp = g.bx + (g.bw - font:getWidth(money) * ms) / 2
    local myp = g.by - h * 0.012 - fh * ms
    love.graphics.setColor(0, 0, 0, 0.6 * alpha)
    love.graphics.print(money, mxp + h * 0.004, myp + h * 0.004, 0, ms, ms)
    love.graphics.setColor(m[1], m[2], m[3], alpha)
    love.graphics.print(money, mxp, myp, 0, ms, ms)
    if W.msg then
        local age = now - W.msg.t
        if age > 1.8 then
            W.msg = nil
        else
            local a = clamp((1.8 - age) / 0.4, 0, 1) * alpha
            local ns = (h * 0.036) / fh
            local nx = g.bx + (g.bw - font:getWidth(W.msg.text) * ns) / 2
            local ny = myp - h * 0.045 + math.min(age, 0.15) * -h * 0.05
            local c = W.msg.colour
            love.graphics.setColor(0, 0, 0, 0.6 * a)
            love.graphics.print(W.msg.text, nx + h * 0.003, ny + h * 0.003, 0, ns, ns)
            love.graphics.setColor(c[1], c[2], c[3], a)
            love.graphics.print(W.msg.text, nx, ny, 0, ns, ns)
        end
    end

    -- bubble ucapan
    draw_bubble(w, h, font, now)

    -- tooltip paling atas
    if hover_def then
        draw_tooltip(hover_def, mx, my, w, h, font, alpha)
    end

    -- balikin state graphics
    love.graphics.pop()
    love.graphics.setShader(prev_shader)
    love.graphics.setColor(pr, pg, pb, pa)
    if prev_font then
        love.graphics.setFont(prev_font)
    end
end

-- Overlay --
local function draw_on_screen()
    base_set_canvas()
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
local function after_game_draw(...)
    if W.active and not W.broken and G.CANVAS then
        local ok, err = pcall(draw_on_screen)
        if ok then
            W.drawn = true
        else
            W.broken = true
            pcall(base_set_canvas)
        end
    end
    return ...
end
function Game:draw(...)
    return after_game_draw(base_game_draw(self, ...))
end

-- State --
local function finalize_leave()
    local e = W.pending
    W.pending, W.active, W.state = nil, false, "closed"
    if e and G.STATE == G.STATES.SHOP then
        local ok, err = pcall(base_toggle_shop, e)
    end
end

local function force_close()
    W.pending, W.active, W.state = nil, false, "closed"
end

W.update = function()
    if not W.active then
        return
    end
    if W.broken or G.STATE ~= G.STATES.SHOP or not G.shop or G.shop.REMOVED then
        if W.broken and W.pending and G.STATE == G.STATES.SHOP then
            finalize_leave()
        else
            force_close()
        end
        return
    end
    local now = love.timer.getTime()
    if not W.drawn and now - W.t0 > 1.5 then
        W.broken = true
        if W.pending then
            finalize_leave()
        else
            force_close()
        end
        return
    end
    talk_update(now)
    if W.state == "open" then
        local pitch = 0
        if W.hover_key and Stellarity.ITEM_BY_KEY then
            if W.hover_key ~= W.hover_seen then
                W.hover_seen, W.hover_since = W.hover_key, now
            elseif now - W.hover_since > CFG.hover_talk_delay and (not W.talk or now - W.talk.t0 > 1.5) then
                W.hover_cool = W.hover_cool or {}
                if not W.hover_cool[W.hover_key] or now - W.hover_cool[W.hover_key] > CFG.hover_cooldown then
                    W.hover_cool[W.hover_key] = now
                    chat_about(W.hover_key, pitch)
                end
            end
        else
            W.hover_seen = nil
        end
        if not W.talk and W.next_chat and now >= W.next_chat then
            local keys = {}
            for i = 1, #layout.slots do
                if W.stock and W.stock[i] then
                    keys[#keys + 1] = W.stock[i]
                end
            end
            if #keys > 0 then
                chat_about(pick(keys), pitch)
            else
                W.next_chat = now + rand_between(CFG.chat_gap)
            end
        end
    end
    local p = progress(now)
    if W.state == "entering" and p >= 1 then
        W.state = "open"
    elseif W.state == "leaving" and p >= 1 then
        finalize_leave()
    end
end

W.open = function(e)
    if W.active or W.broken then
        return false
    end
    if not (G.GAME and G.STATE == G.STATES.SHOP) then
        return false
    end
    if not ensure_assets() then
        return false
    end
    build_stock()
    W.selected, W.drawn = nil, false
    W.lx, W.ly, W.last_t = 0, 0, nil
    W.face, W.talk, W.next_blink, W.hover_seen, W.hover_cool, W.next_chat = nil, nil, nil, nil, nil, nil
    do
        local t0 = love.timer.getTime()
        W.wave_t0 = t0 + CFG.wave_delay
        start_greeting(t0 + CFG.wave_delay)
    end
    W.pending = e
    W.msg = nil
    W.state, W.t0, W.active = "entering", love.timer.getTime(), true
    play_sound("cardFan2", 0.8, 0.6)
    return true
end

W.leave = function()
    if W.state ~= "open" then
        return
    end
    W.selected = nil
    set_expr("happy", 2, love.timer.getTime())
    W.state, W.t0 = "leaving", love.timer.getTime()
    play_sound("cardFan2", 1.1, 0.5)
end

W.click = function(button, istouch)
    if W.state ~= "open" or button ~= 1 or not G.CANVAS then
        return
    end
    local w, h = G.CANVAS:getDimensions()
    local g = geometry(w, h, 1)
    local mx, my = mouse_canvas()
    if inside(mx, my, g.lx, g.ly, g.lw, g.lh) then
        return W.leave()
    end
    for i = 1, #layout.slots do
        local sx, sy, sw, sh = slot_rect(g, i)
        if inside(mx, my, sx, sy, sw, sh) then
            if istouch and W.stock and W.stock[i] and W.selected ~= i then
                W.selected = i
                play_sound("paper1", 1.1, 0.4)
                return
            end
            return try_buy(i)
        end
    end
    W.selected = nil
end

-- Trigger pas keluar shop --
local function should_trigger()
    if W.active or W.broken or not G.GAME then
        return false
    end
    if G.STATE ~= G.STATES.SHOP then
        return false
    end
    local chance = 100
    pcall(function()
        local c = (SMODS.Mods.Stellarity.config or {}).wandering_chance
        if c ~= nil then
            chance = math.floor(c + 0.5)
        end
    end)
    if chance <= 0 then
        return false
    end
    return chance >= 100 or pseudorandom("stellarity_wandering") * 100 < chance
end

G.FUNCS.toggle_shop = function(e)
    if should_trigger() and W.open(e) then
        return
    end
    return base_toggle_shop(e)
end

-- Blok input --
local base_mousepressed = love.mousepressed
love.mousepressed = function(x, y, button, istouch, ...)
    if W.active then
        W.click(button, istouch)
        return
    end
    if base_mousepressed then
        return base_mousepressed(x, y, button, istouch, ...)
    end
end

local base_mousereleased = love.mousereleased
love.mousereleased = function(...)
    if W.active then
        return
    end
    if base_mousereleased then
        return base_mousereleased(...)
    end
end

local base_keypressed = love.keypressed
love.keypressed = function(key, ...)
    if W.active then
        if key == "escape" then
            W.leave()
        end
        return
    end
    if base_keypressed then
        return base_keypressed(key, ...)
    end
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if W.active then
        local ok, err = pcall(W.update)
        if not ok then
            force_close()
        end
    end
end

local base_delete_run = Game.delete_run
function Game:delete_run(...)
    force_close()
    return base_delete_run(self, ...)
end
