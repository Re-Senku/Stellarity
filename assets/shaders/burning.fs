#if defined(VERTEX) || __VERSION__ > 100 || defined(GL_FRAGMENT_PRECISION_HIGH)
	#define MY_HIGHP_OR_MEDIUMP highp
#else
	#define MY_HIGHP_OR_MEDIUMP mediump
#endif

extern MY_HIGHP_OR_MEDIUMP vec2 burning;
extern MY_HIGHP_OR_MEDIUMP number dissolve;
extern MY_HIGHP_OR_MEDIUMP number time;
extern MY_HIGHP_OR_MEDIUMP vec4 texture_details;
extern MY_HIGHP_OR_MEDIUMP vec2 image_details;
extern bool shadow;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_1;
extern MY_HIGHP_OR_MEDIUMP vec4 burn_colour_2;

vec4 dissolve_mask(vec4 tex, vec2 texture_coords, vec2 uv)
{
    if (dissolve < 0.001) {
        return vec4(shadow ? vec3(0.,0.,0.) : tex.xyz, shadow ? tex.a*0.3: tex.a);
    }

    float adjusted_dissolve = (dissolve*dissolve*(3. - 2.*dissolve))*1.02 - 0.01;

    float t = time * 10.0 + 2003.;
    vec2 floored_uv = (floor((uv*texture_details.ba)))/max(texture_details.b, texture_details.a);
    vec2 uv_scaled_centered = (floored_uv - 0.5) * 2.3 * max(texture_details.b, texture_details.a);

    vec2 field_part1 = uv_scaled_centered + 50.*vec2(sin(-t / 143.6340), cos(-t / 375.6040));
    vec2 field_part2 = uv_scaled_centered + 50.*vec2(cos( t / 673.6340), sin( t / 835.6040));

    float field = (1.+ (
        cos(length(field_part1) / 19.483) + sin(length(field_part2) / 33.155) * cos(field_part2.y / 15.73) +
        cos(length(field_part1) / 5.5) * sin(length(field_part2) / 12.5) ) / 2.);
    float res = (.5 + .5* cos( (adjusted_dissolve) / 82.612 + ( field + -.5 ) *3.14));

    if (tex.a > 0.01 && burn_colour_1.a > 0.01 && !shadow && res < adjusted_dissolve + 0.8*(0.5-abs(adjusted_dissolve-0.5)) && res > adjusted_dissolve) {
        if (!shadow && res < adjusted_dissolve + 0.5*(0.5-abs(adjusted_dissolve-0.5)) && res > adjusted_dissolve) {
            tex.rgba = burn_colour_1.rgba;
        } else if (burn_colour_2.a > 0.01) {
            tex.rgba = burn_colour_2.rgba;
        }
    }

    return vec4(shadow ? vec3(0.,0.,0.) : tex.xyz, res > adjusted_dissolve ? (shadow ? tex.a*0.3: tex.a) : .0);
}

float hash21(vec2 p)
{
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p)
{
    return vnoise(p) * 0.68 + vnoise(p * 2.07 + vec2(5.3, 1.7)) * 0.27
         + vnoise(p * 4.1 + vec2(2.9, 8.1)) * 0.05;
}

float bayer4(vec2 p)
{
    vec2 q = mod(floor(p), 4.0);
    float x0 = mod(q.x, 2.0);
    float x1 = mod(floor(q.x / 2.0), 2.0);
    float y0 = mod(q.y, 2.0);
    float y1 = mod(floor(q.y / 2.0), 2.0);
    return (abs(x0 - y0) * 8.0 + y0 * 4.0 + abs(x1 - y1) * 2.0 + y1) / 16.0;
}

const vec2 GRID = vec2(36.0, 48.0);
const float FLAME_H = 0.17;

vec4 flame(vec2 cp, float t)
{
    float db = GRID.y - cp.y - 0.5;
    if (db > GRID.y * 0.5) { return vec4(0.0); }
    float u = (cp.x + 0.5) / GRID.x;
    float e = abs(u - 0.5) * 2.0;

    float flick = 0.80 + 0.40 * vnoise(vec2(cp.x * 0.25 + 3.0, t * 7.0));
    float pulse = 1.0 + 0.06 * sin(t * 9.0);
    float h = max(1.0, GRID.y * FLAME_H * (0.88 + 0.24 * e * e) * flick * pulse);
    float g = db / h;

    vec2 p = vec2(cp.x * 0.28 + sin(db * 0.40 + t * 6.0) * 0.6, db * 0.33 - t * 5.5);
    float n = fbm(p);
    float d = (1.0 - g) + (n - 0.5) * 1.25 - 0.12;

    float bd = (bayer4(cp) - 0.5) * 0.05;
    float ln = vnoise(vec2(cp.x * 0.40, db * 0.40 - t * 4.0));
    float dd = d + bd;

    if (d > 0.0) { return vec4(0.0, 0.0, 0.012, 1.0); }
    if (dd > -0.07 + (ln - 0.5) * 0.10) { return vec4(1.0, 0.55, 0.74, 1.0); }
    if (dd > -0.19) { return vec4(0.92, 0.30, 0.52, 1.0); }
    if (dd > -0.33) { return vec4(0.76, 0.11, 0.39, 1.0); }
    if (dd > -0.47) { return vec4(0.52, 0.04, 0.27, 0.95); }
    if (d > -0.74) {
        float k = (d + 0.74) / 0.27;
        if (bayer4(cp + vec2(1.0, 2.0)) < k * k * 0.6) { return vec4(0.62, 0.07, 0.33, 0.50); }
    }
    return vec4(0.0);
}

vec4 effect( vec4 colour, Image texture, vec2 texture_coords, vec2 screen_coords )
{
    vec4 tex = Texel(texture, texture_coords);
    vec2 uv = (((texture_coords)*(image_details)) - texture_details.xy*texture_details.ba)/texture_details.ba;

    float t = burning.y;
    vec2 cell = floor(uv * GRID);

    // faint heat glow above the flames
    float heat = smoothstep(0.30, 0.0, abs((1.0 - uv.y) - 0.5));
    tex.rgb = mix(tex.rgb, vec3(0.55, 0.04, 0.28), 0.14 * heat);

    vec4 f = flame(cell, t);
    tex.rgb = mix(tex.rgb, f.rgb, f.a);

    return dissolve_mask(tex*colour, texture_coords, uv);
}

extern MY_HIGHP_OR_MEDIUMP vec2 mouse_screen_pos;
extern MY_HIGHP_OR_MEDIUMP float hovering;
extern MY_HIGHP_OR_MEDIUMP float screen_scale;

#ifdef VERTEX
vec4 position( mat4 transform_projection, vec4 vertex_position )
{
    if (hovering <= 0.){
        return transform_projection * vertex_position;
    }
    float mid_dist = length(vertex_position.xy - 0.5*love_ScreenSize.xy)/length(love_ScreenSize.xy);
    vec2 mouse_offset = (vertex_position.xy - mouse_screen_pos.xy)/screen_scale;
    float scale = 0.2*(-0.03 - 0.3*max(0., 0.3-mid_dist))
                *hovering*(length(mouse_offset)*length(mouse_offset))/(2. -mid_dist);

    return transform_projection * vertex_position + vec4(0,0,0,scale);
}
#endif
