-- Vignette Bloodstones --
Stellarity = Stellarity or {}

local FADE_SPEED = 4
local MIN_CELL = 4
local MALICE_CELL_DIV = 115

local SHADER_CODE = [[
extern float time;
extern float intensity;
extern vec2 screen;
extern float cell;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float bayer4(vec2 p) {
    vec2 q = mod(floor(p), 4.0);
    float x0 = mod(q.x, 2.0);
    float x1 = mod(floor(q.x / 2.0), 2.0);
    float y0 = mod(q.y, 2.0);
    float y1 = mod(floor(q.y / 2.0), 2.0);
    return (abs(x0 - y0) * 8.0 + y0 * 4.0 + abs(x1 - y1) * 2.0 + y1) / 16.0;
}

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec2 cp = floor(sc / cell);
    vec2 res = screen / cell;
    vec2 uv = (cp + 0.5) / res;
    vec2 e = abs(uv - 0.5) * 2.0;
    float d = pow(pow(e.x, 3.0) + pow(e.y, 3.0), 1.0 / 3.0);
    float edge = smoothstep(0.55, 1.15, d);
    float n = vnoise(cp * 0.22 + vec2(0.0, time * 0.6)) * 0.55
            + vnoise(cp * 0.6 - vec2(time * 0.35, 0.0)) * 0.45;
    float pulse = 0.88 + 0.12 * sin(time * 2.2);
    float value = edge * (0.6 + 0.8 * n) * pulse * intensity;
    float level = value + (bayer4(cp) - 0.5) * 0.30;
    if (level < 0.18) { return vec4(0.0); }
    vec3 col;
    float a;
    if (level < 0.38) { col = vec3(0.20, 0.01, 0.03); a = 0.55; }
    else if (level < 0.60) { col = vec3(0.42, 0.02, 0.05); a = 0.70; }
    else if (level < 0.85) { col = vec3(0.62, 0.03, 0.06); a = 0.82; }
    else { col = vec3(0.80, 0.07, 0.09); a = 0.90; }
    return vec4(col, a * min(1.0, intensity * 1.5));
}
]]

local MALICE_CODE = [[
extern float time;
extern float intensity;
extern vec2 screen;
extern float cell;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash(i);
    float b = hash(i + vec2(1.0, 0.0));
    float c = hash(i + vec2(0.0, 1.0));
    float d = hash(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    return vnoise(p) * 0.68 + vnoise(p * 2.07 + vec2(5.3, 1.7)) * 0.27
         + vnoise(p * 4.1 + vec2(2.9, 8.1)) * 0.05;
}

float bayer4(vec2 p) {
    vec2 q = mod(floor(p), 4.0);
    float x0 = mod(q.x, 2.0);
    float x1 = mod(floor(q.x / 2.0), 2.0);
    float y0 = mod(q.y, 2.0);
    float y1 = mod(floor(q.y / 2.0), 2.0);
    return (abs(x0 - y0) * 8.0 + y0 * 4.0 + abs(x1 - y1) * 2.0 + y1) / 16.0;
}

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec2 cp = floor(sc / cell);
    vec2 res = screen / cell;
    float t = time;

    // jarak ke dasar layar (dalam cell), api cuma tumbuh dari bawah
    float db = res.y - cp.y - 0.5;
    float u = (cp.x + 0.5) / res.x;
    float e = abs(u - 0.5) * 2.0;

    // pojok kiri/kanan paling tinggi, tengah paling pendek
    float prof = pow(e, 1.9);
    float hmax = res.y * 0.36;
    float hmin = res.y * 0.03;
    float flick = 0.80 + 0.40 * vnoise(vec2(cp.x * 0.10 + 3.0, t * 7.0));
    float pulse = 1.0 + 0.06 * sin(t * 9.0);
    float h = max(1.0, (hmin + (hmax - hmin) * prof) * flick * pulse * intensity);
    float g = db / h;

    // noise naik ke atas cepet + goyang ke samping
    vec2 p = vec2(cp.x * 0.115 + sin(db * 0.17 + t * 6.0) * 0.6, db * 0.14 - t * 5.5);
    float n = fbm(p);
    float body = (1.0 - g) + (n - 0.5) * 1.25;
    float d = body - 0.12;

    float fade = min(1.0, intensity * 1.5);

    // bayer dither tipis cuma buat pinggir antar warna, biar gradasi nyambung (bukan titik acak)
    float bd = (bayer4(cp) - 0.5) * 0.05;
    // bercak pink muda: noise halus, nyatu jadi gumpalan (bukan per-pixel)
    float ln = vnoise(vec2(cp.x * 0.16, db * 0.16 - t * 4.0));
    float dd = d + bd;

    if (d > 0.0) {
        return vec4(0.0, 0.0, 0.012, fade);
    }
    if (dd > -0.07 + (ln - 0.5) * 0.10) {
        return vec4(1.0, 0.55, 0.74, fade);
    }
    if (dd > -0.19) {
        return vec4(0.92, 0.30, 0.52, fade);
    }
    if (dd > -0.33) {
        return vec4(0.76, 0.11, 0.39, fade);
    }
    if (dd > -0.47) {
        return vec4(0.52, 0.04, 0.27, 0.95 * fade);
    }
    if (d > -0.74) {
        // halo pixel kecil: tipis, cuma nempel di sekitar api
        float k = (d + 0.74) / 0.27;
        if (bayer4(cp + vec2(1.0, 2.0)) < k * k * 0.6) {
            return vec4(0.62, 0.07, 0.33, 0.50 * fade);
        }
    }

    // kabut merah tipis di pinggir kiri, kanan, dan atas layar
    float sx = min(u, 1.0 - u) / 0.17;
    float sy = (cp.y + 0.5) / res.y / 0.15;
    float amt = max(1.0 - smoothstep(0.0, 1.0, sx), 1.0 - smoothstep(0.0, 1.0, sy));
    float sm = fbm(vec2(cp.x * 0.05 + t * 0.20, cp.y * 0.05 - t * 0.30));
    float sa = amt * (0.35 + 1.0 * sm) * 0.34 * fade;
    sa = floor(sa * 14.0) / 14.0;
    if (sa < 0.02) { return vec4(0.0); }
    return vec4(0.60, 0.04, 0.20, sa);
}
]]

local shader, failed
local malice_shader, malice_failed
local fade = 0
local malice_fade = 0

local function get_shader()
    if shader or failed then
        return shader
    end
    local ok, result = pcall(love.graphics.newShader, SHADER_CODE)
    if ok then
        shader = result
    else
        failed = true
    end
    return shader
end

local function get_malice_shader()
    if malice_shader or malice_failed then
        return malice_shader
    end
    local ok, result = pcall(love.graphics.newShader, MALICE_CODE)
    if ok then
        malice_shader = result
    else
        malice_failed = true
    end
    return malice_shader
end

local function canvas_size(c)
    if type(c) == "table" and not c.getDimensions and not c.getPixelDimensions then
        c = c[1]
    end
    if c == nil or type(c) == "boolean" then
        return nil
    end
    local ok, w, h
    if c.getPixelDimensions then
        ok, w, h = pcall(c.getPixelDimensions, c)
        if ok and w and h then
            return w, h
        end
    end
    if c.getDimensions then
        ok, w, h = pcall(c.getDimensions, c)
        if ok and w and h then
            return w, h
        end
    end
    return nil
end

local function target_size()
    local cur = love.graphics.getCanvas and love.graphics.getCanvas()
    local w, h = canvas_size(cur)
    if w then
        return w, h
    end
    w, h = canvas_size(G and G.CANVAS)
    if w then
        return w, h
    end
    if love.graphics.getPixelDimensions then
        return love.graphics.getPixelDimensions()
    end
    return love.graphics.getDimensions()
end

local function draw_pass(sh, amount, pw, ph, div)
    sh:send("time", love.timer.getTime())
    sh:send("intensity", amount)
    sh:send("screen", { pw, ph })
    sh:send("cell", math.max(MIN_CELL, math.floor(ph / (div or 150))))
    love.graphics.push("all")
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setStencilTest()
    love.graphics.setBlendMode("alpha")
    love.graphics.setShader(sh)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", 0, 0, pw, ph)
    love.graphics.pop()
end

local function draw_vignette()
    local active = G.STAGE == G.STAGES.RUN and Stellarity.bloodstones_active and Stellarity.bloodstones_active()
    local dt = love.timer.getDelta()
    if G.stellarity_vignette_frame ~= G.FRAMES.DRAW then
        G.stellarity_vignette_frame = G.FRAMES.DRAW
        fade = fade + ((active and 1 or 0) - fade) * math.min(1, dt * FADE_SPEED)
    end
    if fade < 0.01 then
        return
    end
    local sh = get_shader()
    if not sh then
        return
    end
    local pw, ph = target_size()
    if not pw or pw <= 0 or ph <= 0 then
        return
    end
    draw_pass(sh, fade, pw, ph)
end

local malice_draw_warned

local function draw_malice()
    local active = G.STAGE == G.STAGES.RUN and Stellarity.malice_active and Stellarity.malice_active()
    local dt = love.timer.getDelta()
    if G.stellarity_malice_frame ~= G.FRAMES.DRAW then
        G.stellarity_malice_frame = G.FRAMES.DRAW
        malice_fade = malice_fade + ((active and 1 or 0) - malice_fade) * math.min(1, dt * FADE_SPEED)
    end
    if malice_fade < 0.01 then
        return
    end
    local sh = get_malice_shader()
    if not sh then
        return
    end
    local pw, ph = target_size()
    if not pw or pw <= 0 or ph <= 0 then
        return
    end
    draw_pass(sh, malice_fade, pw, ph, MALICE_CELL_DIV)
end

local function hook_background()
    local back = G and G.SPLASH_BACK
    if not back or back.stellarity_vignette then
        return
    end
    local base = back.draw
    if type(base) ~= "function" then
        return
    end
    back.stellarity_vignette = true
    back.draw = function(self, ...)
        local ret = base(self, ...)
        local ok, err = pcall(draw_vignette)
        if not ok then
            failed = true
        end
        pcall(draw_malice)
        return ret
    end
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    hook_background()
end
