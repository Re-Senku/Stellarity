-- Efek teks dan popup Malice --
Stellarity = Stellarity or {}

local FILL = { 0.05, 0.0, 0.07, 1 }
local OUTLINE = { 1.0, 0.2, 0.46, 1 }
local GLOW_RINGS = { { r = 2.0, a = 0.20 }, { r = 3.2, a = 0.09 } }
local GLOW_DIRS = 12
local INNER_GLOW = 0.9
local POP_W, POP_H = 3.2, 1.6
local POP_FRAMES, POP_FPS = 6, 12
local DIRS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }

local function has_malice(text)
    return type(text) == "string" and text:lower():find("malice", 1, true) ~= nil
end
Stellarity.has_malice = has_malice

local INNER_CODE = [[
#pragma language glsl3
uniform vec3 glow;
uniform float rt;
uniform float strength;

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 px = Texel(tex, tc);
    if (px.a <= 0.0) { return vec4(0.0); }
    vec2 ts = 1.0 / vec2(textureSize(tex, 0));
    float acc = 0.0;
    for (int i = 0; i < 8; i++) {
        float ang = float(i) * 0.785398;
        vec2 d = vec2(cos(ang), sin(ang)) * rt * ts;
        acc += 1.0 - Texel(tex, tc + d).a;
        acc += 1.0 - Texel(tex, tc + d * 0.5).a;
    }
    float e = clamp(acc / 16.0 * 1.8, 0.0, 1.0);
    vec3 col = mix(color.rgb, glow, e * strength);
    return vec4(col, px.a * color.a);
}
]]

local inner_shader, inner_failed
local function get_inner_shader()
    if inner_shader or inner_failed then
        return inner_shader
    end
    local ok, result = pcall(love.graphics.newShader, INNER_CODE)
    if ok then
        inner_shader = result
    else
        inner_failed = true
    end
    return inner_shader
end

local outline_on = false
local base_draw = love.graphics.draw

love.graphics.draw = function(drawable, ...)
    if outline_on and drawable and drawable.typeOf and drawable:typeOf("Text") then
        local cr, cg, cb, ca = love.graphics.getColor()
        if cr + cg + cb > 0.02 then
            local x, y, r, sx, sy, ox, oy, kx, ky = ...
            local px, py = x or 0, y or 0
            local scale_y = math.abs(sy or sx or 1)
            local th = drawable:getHeight()
            local o = th * scale_y * 0.05

            -- glow luar
            love.graphics.setColor(OUTLINE[1], OUTLINE[2], OUTLINE[3], 1)
            for _, ring in ipairs(GLOW_RINGS) do
                love.graphics.setColor(OUTLINE[1], OUTLINE[2], OUTLINE[3], ca * ring.a)
                for k = 0, GLOW_DIRS - 1 do
                    local ang = k * math.pi * 2 / GLOW_DIRS
                    base_draw(
                        drawable,
                        px + math.cos(ang) * o * ring.r,
                        py + math.sin(ang) * o * ring.r,
                        r,
                        sx,
                        sy,
                        ox,
                        oy,
                        kx,
                        ky
                    )
                end
            end

            -- outline solid
            love.graphics.setColor(OUTLINE[1], OUTLINE[2], OUTLINE[3], ca)
            for _, d in ipairs(DIRS) do
                base_draw(drawable, px + d[1] * o, py + d[2] * o, r, sx, sy, ox, oy, kx, ky)
            end

            love.graphics.setColor(cr, cg, cb, ca)
            local sh = get_inner_shader()
            local prev = love.graphics.getShader()
            local use = sh and not prev
            if use then
                local ok = pcall(function()
                    sh:send("glow", { OUTLINE[1], OUTLINE[2], OUTLINE[3] })
                    sh:send("rt", math.max(2, th * 0.06))
                    sh:send("strength", INNER_GLOW)
                end)
                if ok then
                    love.graphics.setShader(sh)
                else
                    use = false
                end
            end
            base_draw(drawable, px - o * 0.35, py, r, sx, sy, ox, oy, kx, ky)
            base_draw(drawable, px + o * 0.35, py, r, sx, sy, ox, oy, kx, ky)
            base_draw(drawable, px, py, r, sx, sy, ox, oy, kx, ky)
            if use then
                love.graphics.setShader()
            end
            return
        end
    end
    return base_draw(drawable, ...)
end

local function with_outline(fn, ...)
    outline_on = true
    local ok, err = pcall(fn, ...)
    outline_on = false
    if not ok then
        error(err, 0)
    end
end

if UIElement and UIElement.draw_self then
    local base_draw_self = UIElement.draw_self
    function UIElement:draw_self(...)
        local cfg = self.config
        if cfg and type(cfg.text) == "string" then
            if cfg.stellarity_text ~= cfg.text then
                cfg.stellarity_text = cfg.text
                cfg.stellarity_malice = has_malice(cfg.text)
            end
            if cfg.stellarity_malice then
                local old = cfg.colour
                local fill = cfg.stellarity_fill or { FILL[1], FILL[2], FILL[3], 1 }
                cfg.stellarity_fill = fill
                fill[4] = (old and old[4]) or 1
                cfg.colour = fill
                local args = { ... }
                with_outline(function()
                    return base_draw_self(self, unpack(args))
                end)
                cfg.colour = old
                return
            end
        end
        return base_draw_self(self, ...)
    end
end

-- Nama item (DynaText) --
if DynaText and DynaText.init and DynaText.draw then
    local base_init = DynaText.init
    function DynaText:init(config)
        local flagged = false
        local strings = config and config.string
        if type(strings) == "table" then
            for _, s in ipairs(strings) do
                if has_malice(type(s) == "table" and s.string or s) then
                    flagged = true
                end
            end
        elseif has_malice(strings) then
            flagged = true
        end
        if flagged then
            config.colours = { { FILL[1], FILL[2], FILL[3], 1 } }
        end
        base_init(self, config)
        self.stellarity_malice = flagged
    end

    local base_dyna_draw = DynaText.draw
    function DynaText:draw(...)
        if self.stellarity_malice then
            local args = { ... }
            return with_outline(function()
                return base_dyna_draw(self, unpack(args))
            end)
        end
        return base_dyna_draw(self, ...)
    end
end

local function is_burning_pop(args)
    local major = args and args.major
    if not (major and major.edition and Stellarity.is_burning and Stellarity.is_burning(major)) then
        return false
    end
    return type(args.text) == "string" and args.text:find("^X%s?6") ~= nil
end

local POP_IN, POP_OUT = 0.14, 0.2
local ATTACH_TIMEOUT = 2

local function clamp(x, lo, hi)
    if x < lo then
        return lo
    end
    if x > hi then
        return hi
    end
    return x
end

local function ease_out_back(p)
    local c1 = 2.2
    local q = p - 1
    return 1 + (c1 + 1) * q * q * q + c1 * q * q
end

if DynaText and DynaText.pop_out then
    local base_pop_out = DynaText.pop_out
    function DynaText:pop_out(...)
        local state = self.stellarity_pop
        if state and not state.out_t then
            state.out_t = love.timer.getTime()
        end
        return base_pop_out(self, ...)
    end
end

local function draw_backdrop(at, args, state)
    if at.REMOVED then
        return
    end
    local atlas = G.ASSET_ATLAS and G.ASSET_ATLAS["stellarity_MalicePop"]
    if not atlas then
        return
    end
    local text = args.text
    local is_text = type(text) == "table"
    if is_text and text.stellarity_pop ~= state then
        text.stellarity_pop = state
    end

    local now = love.timer.getTime()
    local speed = math.max(1, G.SPEEDFACTOR or 1)
    state.t0 = state.t0 or now
    local s = ease_out_back(clamp((now - state.t0) * speed / POP_IN, 0, 1))
    if state.out_t then
        local k = clamp((now - state.out_t) * speed / POP_OUT, 0, 1)
        if k >= 1 then
            return
        end
        s = s * (1 - k * k)
    end
    if s <= 0.02 then
        return
    end

    local ref = at
    if is_text and text.VT and (text.VT.w or 0) > 0.05 and (text.VT.h or 0) > 0.05 then
        ref = text
    end
    local vt = ref.VT
    if not vt or (vt.w or 0) <= 0 then
        return
    end

    if not state.sprite then
        state.sprite = Sprite(0, 0, POP_W, POP_H, atlas, { x = 0, y = 0 })
        state.sprite.states.drag.can = false
        state.sprite.states.hover.can = false
        state.sprite.states.click.can = false
    end
    local sprite = state.sprite
    local frame = math.floor((now - state.t0) * POP_FPS) % POP_FRAMES
    if frame ~= state.frame then
        state.frame = frame
        sprite:set_sprite_pos({ x = 0, y = frame })
    end

    local base_w = math.max(POP_W * (args.scale or 1), vt.w * 1.55)
    local base_h = math.max(base_w / 2, vt.h * 2.2)
    local w, h = base_w * s, base_h * s
    local x, y = vt.x + vt.w / 2 - w / 2, vt.y + vt.h / 2 - h / 2
    sprite.T.x, sprite.T.y, sprite.T.w, sprite.T.h = x, y, w, h
    sprite.VT.x, sprite.VT.y, sprite.VT.w, sprite.VT.h = x, y, w, h
    sprite.states.visible = true
    sprite:draw()
end

local function finish(state)
    state.done = true
    if state.sprite and not state.sprite.REMOVED then
        state.sprite:remove()
    end
    state.sprite = nil
end

local function attach_backdrop(args)
    local state = {}
    local started = love.timer.getTime()
    G.E_MANAGER:add_event(Event({
        trigger = "immediate",
        blocking = false,
        blockable = false,
        func = function()
            if state.done then
                return true
            end
            local at = args.AT
            if not state.attached then
                if at then
                    state.attached = true
                    local base_draw = at.draw
                    at.draw = function(self, ...)
                        local ok, err = pcall(draw_backdrop, self, args, state)
                        return base_draw(self, ...)
                    end
                elseif love.timer.getTime() - started > ATTACH_TIMEOUT then
                    finish(state)
                    return true
                end
                return false
            end
            if at.REMOVED or G.STAGE ~= G.STAGES.RUN then
                finish(state)
                return true
            end
            return false
        end,
    }))
end

if attention_text then
    local base_attention_text = attention_text
    function attention_text(args)
        local ok, burning = pcall(is_burning_pop, args)
        if ok and burning then
            args.backdrop_colour = nil
            local ret = base_attention_text(args)
            local made, err = pcall(attach_backdrop, args)
            return ret
        end
        return base_attention_text(args)
    end
end
