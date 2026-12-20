-- Branding --
local config = SMODS.current_mod.config

local ATLAS_KEY = "stellarity_Logo"
local LOGO_RATIO = 3
local MENU_LOGO_WIDTH = 4.8
local MENU_LOGO_TOP = 0.65
local POP_DELAY = 0.2
local POP_DURATION = 0.5
local POP_FALLBACK = 6
local SHINE_FIRST = 0.35
local SHINE_SWEEP = 0.8
local SHINE_PERIOD = 3.4
local MENU_LOGO_GAP = 0.1
local TAB_LOGO_WIDTH = 4.5
local FALLBACK_LEFT = 0.065
local ALPHA_THRESHOLD = 0.1

local MOD_AUTHOR = "by SenkuMC"
local MOD_TAGLINE = { "Adds anything that makes the game", "more fun to play" }

local function logo_atlas()
    return G.ASSET_ATLAS[ATLAS_KEY]
end

local function load_image_data(atlas)
    if atlas.image_data then
        return atlas.image_data
    end
    local scale = G.SETTINGS.GRAPHICS.texture_scaling or 1
    local paths = {}
    if atlas.path then
        paths[#paths + 1] = atlas.path
    end
    for _, entry in ipairs(G.asset_atli or {}) do
        if entry.name == atlas.name then
            paths[#paths + 1] = entry.path
        end
    end
    paths[#paths + 1] = ("resources/textures/%dx/%s.png"):format(scale, atlas.name)
    for _, path in ipairs(paths) do
        local ok, data = pcall(love.image.newImageData, path)
        if ok and data then
            return data
        end
    end
end

local function scan_left_edge(data)
    local width, height = data:getDimensions()
    for x = 0, width - 1 do
        for y = 0, height - 1 do
            local _, _, _, alpha = data:getPixel(x, y)
            if alpha > ALPHA_THRESHOLD then
                return x / width
            end
        end
    end
end

local left_edge

local function get_left_edge(logo)
    if left_edge then
        return left_edge
    end
    local ok, edge = pcall(function()
        local data = load_image_data(logo.atlas)
        return data and scan_left_edge(data)
    end)
    left_edge = ok and edge or FALLBACK_LEFT
    return left_edge
end

local menu_logo

local function remove_menu_logo()
    if menu_logo and not menu_logo.REMOVED then
        menu_logo:remove()
    end
    menu_logo = nil
end

local function ensure_menu_logo()
    if menu_logo and not menu_logo.REMOVED then
        return menu_logo
    end
    local atlas = logo_atlas()
    if not atlas then
        return nil
    end
    menu_logo = Sprite(0, 0, MENU_LOGO_WIDTH, MENU_LOGO_WIDTH / LOGO_RATIO, atlas, { x = 0, y = 0 })
    menu_logo.states.drag.can = false
    menu_logo.states.hover.can = false
    menu_logo.states.click.can = false
    return menu_logo
end

local SHINE_CODE = [[
extern float shine;

vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    vec4 t = Texel(tex, tc);
    if (t.a < 0.05) { return vec4(0.0); }
    float d = tc.x * 3.0 + (1.0 - tc.y) * 0.9;
    d = floor(d * 58.0) / 58.0;
    float p = mix(-0.7, 4.6, shine);
    float g = step(abs(d - p), 0.2) * 0.85 + step(abs(d - (p - 0.42)), 0.06) * 0.6;
    g = min(g, 1.0);
    if (g <= 0.0) { return vec4(0.0); }
    return vec4(1.0, 0.98, 0.92, t.a * g);
}
]]

local shine_shader, shine_failed
local glint

local function get_shine_shader()
    if shine_shader or shine_failed then
        return shine_shader
    end
    local ok, result = pcall(love.graphics.newShader, SHINE_CODE)
    if ok then
        shine_shader = result
    else
        shine_failed = true
    end
    return shine_shader
end

local function draw_glint(info, prev_draw, drawable, ...)
    local sh = get_shine_shader()
    if not sh then
        return
    end
    local old_shader = love.graphics.getShader()
    local blend, alpha_mode = love.graphics.getBlendMode()
    sh:send("shine", info.progress)
    love.graphics.setShader(sh)
    love.graphics.setBlendMode("alpha", "alphamultiply")
    local ok, err = pcall(prev_draw, drawable, ...)
    love.graphics.setBlendMode(blend, alpha_mode)
    love.graphics.setShader(old_shader)
    if not ok then
        error(err, 0)
    end
end

local prev_graphics_draw = love.graphics.draw
love.graphics.draw = function(drawable, ...)
    prev_graphics_draw(drawable, ...)
    local info = glint
    if info and drawable == info.image then
        glint = nil
        local ok, err = pcall(draw_glint, info, prev_graphics_draw, drawable, ...)
    end
end

local function ease_out_back(p)
    local c1 = 2.2
    local q = p - 1
    return 1 + (c1 + 1) * q * q * q + c1 * q * q
end

local function draw_menu_logo(logo)
    if G.STAGE == G.STAGES.RUN or logo.REMOVED then
        return
    end
    local now = love.timer.getTime()
    local dissolve = tonumber(logo.dissolve) or 0
    logo.stellarity_seen = logo.stellarity_seen or now
    if not logo.stellarity_t0 then
        if dissolve > 0.02 and now - logo.stellarity_seen < POP_FALLBACK then
            return
        end
        logo.stellarity_t0 = now + POP_DELAY
    end
    local age = now - logo.stellarity_t0
    if age < 0 then
        return
    end

    local sprite = ensure_menu_logo()
    if not sprite then
        return
    end
    local vt = logo.VT or logo.T
    local base_x = vt.x + get_left_edge(logo) * vt.w
    local w0, h0 = MENU_LOGO_WIDTH, MENU_LOGO_WIDTH / LOGO_RATIO
    local cx, cy = base_x + w0 / 2, MENU_LOGO_TOP + h0 / 2

    local p = math.min(1, age / POP_DURATION)
    local s = math.max(0.001, ease_out_back(p))
    local rot = math.sin(p * math.pi * 2) * 0.07 * (1 - p)
    local w, h = w0 * s, h0 * s
    local x, y = cx - w / 2, cy - h / 2
    sprite.T.x, sprite.T.y, sprite.T.w, sprite.T.h, sprite.T.r = x, y, w, h, rot
    sprite.VT.x, sprite.VT.y, sprite.VT.w, sprite.VT.h, sprite.VT.r = x, y, w, h, rot
    sprite.dissolve = 0
    sprite.states.visible = true

    local since = age - POP_DURATION - SHINE_FIRST
    if since >= 0 and sprite.atlas and sprite.atlas.image then
        local phase = since % SHINE_PERIOD
        if phase < SHINE_SWEEP then
            glint = { image = sprite.atlas.image, progress = phase / SHINE_SWEEP }
        end
    end
    sprite:draw()
    glint = nil
end

local function hook_logo(logo)
    if logo.stellarity_hooked then
        return
    end
    logo.stellarity_hooked = true
    local base_draw = logo.draw
    logo.draw = function(self, ...)
        local ret = base_draw(self, ...)
        local ok, err = pcall(draw_menu_logo, self)
        return ret
    end
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if G.STAGE == G.STAGES.RUN then
        if menu_logo then
            remove_menu_logo()
        end
        return
    end
    local logo = G.SPLASH_LOGO
    if logo and not logo.REMOVED and not logo.stellarity_hooked then
        local ok, err = pcall(hook_logo, logo)
    end
end

local function text_row(text, scale)
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.03 },
        nodes = {
            { n = G.UIT.T, config = { text = text, scale = scale, colour = G.C.UI.TEXT_LIGHT, shadow = true } },
        },
    }
end

local function logo_row()
    local atlas = logo_atlas()
    if not atlas then
        return nil
    end
    local sprite = Sprite(0, 0, TAB_LOGO_WIDTH, TAB_LOGO_WIDTH / LOGO_RATIO, atlas, { x = 0, y = 0 })
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.05 },
        nodes = { { n = G.UIT.O, config = { object = sprite } } },
    }
end

-- Mod page --
SMODS.current_mod.custom_ui = function(mod_nodes)
    for i = #mod_nodes, 1, -1 do
        mod_nodes[i] = nil
    end
    local logo = logo_row()
    if logo then
        mod_nodes[#mod_nodes + 1] = logo
    end
    mod_nodes[#mod_nodes + 1] = text_row(MOD_AUTHOR, 0.5)
    for _, line in ipairs(MOD_TAGLINE) do
        mod_nodes[#mod_nodes + 1] = text_row(line, 0.35)
    end
end

-- Config --
SMODS.current_mod.config_tab = function()
    local nodes = {
        {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.15 },
            nodes = {
                create_slider({
                    label = "Seconds per Meter",
                    w = 4,
                    h = 0.4,
                    ref_table = config,
                    ref_value = "seconds_per_meter",
                    min = 1,
                    max = 15,
                }),
            },
        },
        {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.1 },
            nodes = {
                create_slider({
                    label = "Wandering Shop Chance (%)",
                    w = 4,
                    h = 0.4,
                    decimal_places = 0,
                    ref_table = config,
                    ref_value = "wandering_chance",
                    min = 0,
                    max = 100,
                }),
            },
        },
    }
    return {
        n = G.UIT.ROOT,
        config = { align = "cm", padding = 0.2, r = 0.1, colour = G.C.BLACK, minw = 6, minh = 3 },
        nodes = nodes,
    }
end
