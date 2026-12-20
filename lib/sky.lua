-- Sky --
local CODE = [[
#ifdef GL_ES
    #ifdef GL_FRAGMENT_PRECISION_HIGH
        #define PREC highp
    #else
        #define PREC mediump
    #endif
#else
    #define PREC
#endif

varying PREC vec2 lp;

#ifdef VERTEX
vec4 position(mat4 transform_projection, vec4 vertex_position) {
    lp = vertex_position.xy;
    return transform_projection * vertex_position;
}
#endif

#ifdef PIXEL
extern PREC number time;
extern PREC number unit;
extern PREC vec2 size;
extern PREC number seed;

PREC float hash(PREC vec2 p) {
    PREC vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

PREC float vnoise(PREC vec2 p) {
    PREC vec2 i = floor(p);
    PREC vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
               mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// satu lapis kubus 3D: muka depan + sisi yang menjorok ke titik hilang (perspektif)
vec3 sky_layer(vec3 col, PREC vec2 uv, PREC float cell, PREC float speed, PREC float thr, float alpha, PREC float off) {
    PREC float drift = time * speed;
    PREC vec2 p = (uv + vec2(drift, 0.0)) / cell;
    PREC vec2 base = floor(p);
    float soft = clamp(1.2 / (unit * cell), 0.01, 0.25);
    PREC vec2 vanish = vec2(size.x * 0.5, size.y * 1.5) / unit;
    // baris bawah (lebih jauh) digambar dulu
    for (int j = 1; j >= -2; j--) {
        for (int i = -1; i <= 1; i++) {
            PREC vec2 c = base + vec2(float(i), float(j));
            PREC vec2 k = c + vec2(off + seed, off);
            float half_size = 0.42 + 0.32 * hash(k + 47.7);
            PREC vec2 center = c + 0.5 + (vec2(hash(k), hash(k + 19.19)) - 0.5) * 0.6;
            PREC vec2 d = p - center;
            vec2 ext = half_size * vec2(1.15, 0.7);   // agak gepeng
            if (abs(d.x) < half_size + 1.0 && abs(d.y) < half_size + 1.0) {
                PREC vec2 to = vanish - (center * cell - vec2(drift, 0.0));
                PREC vec2 v = to / max(length(to), 0.001) * half_size * 1.05;
                v.y *= 0.72;
                if (abs(v.x) < 0.002) v.x = 0.002;
                if (abs(v.y) < 0.002) v.y = 0.002;
                // t = kedalaman; cari bagian kubus pertama yang kena pixel ini
                PREC vec2 ta = (d - ext) / v;
                PREC vec2 tb = (d + ext) / v;
                PREC vec2 lo = min(ta, tb);
                PREC vec2 hi = max(ta, tb);
                float t0 = max(max(lo.x, lo.y), 0.0);
                float t1 = min(min(hi.x, hi.y), 1.0);
                if (t1 > t0) {
                    // noise frekuensi rendah: kubus ngumpul jadi awan besar
                    PREC float n = vnoise(c * vec2(0.17, 0.34) + off + seed) * 0.72 + vnoise(c * 0.5 + off) * 0.28;
                    float present = smoothstep(thr, thr + 0.05, n);
                    if (present > 0.0) {
                        float cover = clamp((t1 - t0) * length(v) / soft, 0.0, 1.0);
                        vec3 face;
                        if (t0 <= 0.0) {
                            // muka depan, atasnya lebih terang
                            face = mix(vec3(0.91, 0.955, 1.0), vec3(1.0), clamp(0.5 - d.y / ext.y * 0.5, 0.0, 1.0));
                        } else if (lo.y > lo.x) {
                            face = vec3(0.70, 0.82, 0.965);   // sisi bawah
                        } else {
                            face = vec3(0.81, 0.895, 0.99);   // sisi samping
                        }
                        // tiap kubus beda ketebalan: ada yang tipis, ada yang pekat
                        float power = mix(0.3, 1.3, hash(k + 83.1));
                        col = mix(col, face, cover * present * alpha * power);
                    }
                }
            }
        }
    }
    return col;
}

vec4 effect(vec4 colour, Image tex, vec2 texture_coords, vec2 screen_coords) {
    PREC vec2 uv = lp / unit;
    float h = clamp(lp.y / size.y, 0.0, 1.0);
    vec3 col = mix(vec3(0.518, 0.765, 0.976), vec3(0.690, 0.878, 0.996), h);

    col = sky_layer(col, uv, 0.07, 0.022, 0.57, 0.44 * smoothstep(0.35, 0.8, h), 3.0);
    col = sky_layer(col, uv, 0.14, 0.05, 0.59, 0.52, 11.0);
    col = sky_layer(col, uv, 0.26, 0.095, 0.645, 0.54, 27.0);

    return vec4(col, colour.a);
}
#endif
]]

local shader, failed
local function get_shader()
    if not shader and not failed then
        local ok, result = pcall(love.graphics.newShader, CODE)
        if ok then
            shader = result
        else
            failed = true
        end
    end
    return shader
end

local function send(s, name, value)
    if s:hasUniform(name) then
        s:send(name, value)
    end
end

local IDLE_SPEED, FLY_SPEED = 1, 10

local function cloud_time(card)
    local now = G.TIMERS.REAL
    local target = Stellarity.is_flying(card) and FLY_SPEED or IDLE_SPEED
    local clock = card.stellarity_clock
    if not clock then
        clock = { t = 0, last = now, speed = target }
        card.stellarity_clock = clock
    end
    local dt = now - clock.last
    clock.last = now
    if dt > 0.2 then
        clock.speed = target
        dt = 0
    end
    clock.speed = clock.speed + (target - clock.speed) * math.min(1, dt * 3)
    clock.t = (clock.t + dt * clock.speed) % 3600
    return clock.t
end

local base_draw_self = UIElement.draw_self
function UIElement:draw_self()
    base_draw_self(self)
    if not (self.config and self.config.stellarity_sky and self.states.visible) then
        return
    end
    local s = get_shader()
    if not s then
        return
    end

    local w, h = self.VT.w * G.TILESIZE, self.VT.h * G.TILESIZE
    local radius = (self.config.r or 0.1) * G.TILESIZE * 0.8
    send(s, "time", cloud_time(self.config.stellarity_sky_card))
    send(s, "unit", G.TILESIZE)
    send(s, "size", { w, h })
    send(s, "seed", self.config.stellarity_sky)

    local old_shader = love.graphics.getShader()
    local r, g, b, a = love.graphics.getColor()
    prep_draw(self, 1)
    love.graphics.scale(1 / G.TILESIZE)
    love.graphics.setShader(s)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", 0, 0, w, h, radius, radius)
    love.graphics.setShader(old_shader)
    love.graphics.setColor(r, g, b, a)
    love.graphics.pop()
end

local function is_white(c)
    if type(c) ~= "table" then
        return false
    end
    local white = G.C.UI.BACKGROUND_WHITE
    return c == G.C.WHITE or c == white or (c[1] == 1 and c[2] == 1 and c[3] == 1 and (c[4] or 1) == 1)
end

Stellarity.apply_sky = function(node, card)
    local count = 0
    local function walk(n)
        if type(n) ~= "table" then
            return
        end
        if (n.n == G.UIT.R or n.n == G.UIT.C) and n.config and is_white(n.config.colour) then
            count = count + 1
            n.config.stellarity_sky = count * 13
            n.config.stellarity_sky_card = card
        end
        for _, child in ipairs(n.nodes or {}) do
            walk(child)
        end
    end
    walk(node)
end
