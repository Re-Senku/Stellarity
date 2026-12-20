table.pack, table.unpack = nil, nil
-- Smoke test --
local ROOT = "/home/claude/m/Stellarity/"
local calls = {}
local function noop() end
local function obj(t)
    return setmetatable(t or {}, {
        __index = function()
            return noop
        end,
    })
end
local cur_canvas
local function canvas(w, h)
    local c
    c = obj({
        getDimensions = function()
            return w, h
        end,
        getWidth = function()
            return w
        end,
        getHeight = function()
            return h
        end,
    })
    return c
end
G = {
    FUNCS = {},
    STATES = { SHOP = 5 },
    STATE = 5,
    GAME = {},
    C = { MONEY = { 0, 1, 0, 1 }, RED = { 1, 0, 0, 1 } },
    CANVAS = canvas(1920, 1080),
    shop = { REMOVED = false },
    ASSET_ATLAS = {},
    LANG = {},
    E_MANAGER = {},
}
local font = obj({
    getHeight = function()
        return 32
    end,
    getWidth = function(_, t)
        return #t * 16
    end,
})
G.ASSET_ATLAS["stellarity_ItemAnimations"] = { image = obj({
    getDimensions = function()
        return 549, 976
    end,
}), px = 61 }
love = {
    graphics = {},
    timer = {},
    mouse = {},
    filesystem = {},
    keypressed = function()
        calls.base_key = true
    end,
    mousepressed = function()
        calls.base_mouse = true
    end,
}
local T = 0
love.timer.getTime = function()
    return T
end
love.mouse.getPosition = function()
    return mx or 0, my or 0
end
love.filesystem.newFileData = function()
    return {}
end
local g = love.graphics
g.getLineWidth = function()
    return 1
end
for _, n in ipairs({
    "setLineWidth",
    "setColor",
    "setBlendMode",
    "setShader",
    "setFont",
    "push",
    "pop",
    "origin",
    "draw",
    "rectangle",
    "print",
    "clear",
    "setFilter",
    "setScissor",
    "setStencilTest",
    "translate",
    "scale",
    "polygon",
}) do
    g[n] = noop
end
g.getColor = function()
    return 1, 1, 1, 1
end
g.getShader = function()
    return nil
end
g.getFont = function()
    return font
end
g.getDimensions = function()
    return 1920, 1080
end
g.newImage = function()
    return obj({
        getDimensions = function()
            return 128, 128
        end,
        getWidth = function()
            return 128
        end,
    })
end
g.newCanvas = function(w, h)
    return canvas(w, h)
end
g.newShader = function()
    return obj()
end
g.newQuad = function()
    return {}
end
g.newMesh = function()
    return obj()
end
g.getCanvas = function()
    return cur_canvas
end
g.setCanvas = function(c)
    if type(c) == "table" and c[1] then
        cur_canvas = c[1]
    else
        cur_canvas = c
    end
end
NFS = {
    newFileData = function()
        return {}
    end,
    read = function()
        return ""
    end,
}
SMODS = {
    current_mod = { path = ROOT },
    load_file = function(p)
        return loadfile(ROOT .. p)
    end,
    Mods = { Stellarity = { config = { wandering_chance = 100 } } },
}
play_sound = noop
sendDebugMessage = function(m)
    print("LOG", m)
end
pseudorandom = function()
    return 0.3
end
Game = { update = noop, delete_run = noop, draw = noop }
G.FUNCS.toggle_shop = function(e)
    calls.toggled = e
end
dofile(ROOT .. "lib/render3d.lua")
dofile(ROOT .. "lib/trader_face.lua")
local K = "c_stellarity_stellar_greatsword"
Stellarity.SPECIAL_BY_KEY = {
    [K] = {
        key = K,
        name = "Stellar Greatsword",
        price = 50,
        atlas = "ItemAnimations",
        frames = 7,
        fps = 12.5,
        passive = true,
        text = { "{X:stellarity_stellar,C:white}X2{} value all Jokers" },
    },
}
Stellarity.ITEM_BY_KEY = {
    c_stellarity_coal = {
        key = "c_stellarity_coal",
        name = "Coal",
        price = 3,
        pos = 0,
        text = { "{C:attention}Fuel{}" },
    },
    c_stellarity_lava_bucket = {
        key = "c_stellarity_lava_bucket",
        name = "Lava Bucket",
        price = 6,
        pos = 2,
        text = { "Fuel" },
    },
}
G.ASSET_ATLAS["stellarity_Items"] = { image = obj({
    getDimensions = function()
        return 204, 34
    end,
}), px = 34 }
local owned, room = false, true
Stellarity.has_sword = function()
    return owned
end
Stellarity.has_room = function()
    return room
end
Stellarity.add_item = function(k, n)
    owned = true
    calls.added = k
end
ease_dollars = function(d)
    G.GAME.dollars = G.GAME.dollars + d
end
G.GAME.dollars = 20
dofile(ROOT .. "lib/wandering.lua")
local W = Stellarity.Wandering
G.FUNCS.toggle_shop("E")
assert(W.state == "entering" and not calls.toggled, "harus buka overlay dan tahan toggle_shop")
local function frame(dt)
    T = T + dt
    Game.update(G, dt)
    Game.draw(G)
end
for i = 1, 60 do
    frame(1 / 60)
end
print("state setelah 1s:", W.state, "broken:", W.broken)
assert(W.state == "open" and not W.broken)
mx, my = 10, 10
love.mousepressed(10, 10, 1)
frame(1 / 60)
assert(W.state == "open" and not calls.base_mouse, "klik harus diswallow")
local lay = dofile(ROOT .. "lib/wandering_layout.lua")
local sb = 0.66 * 1080 / lay.h
local bx = (1920 - lay.w * sb) / 2
local by = 0.49 * 1080 - lay.h * sb / 2
local s1 = lay.slots[1]
local cx, cy = bx + (s1.x + s1.w / 2) * sb, by + (s1.y + s1.h / 2) * sb
mx, my = cx, cy
frame(1 / 60)
love.mousepressed(cx, cy, 1)
frame(1 / 60)
assert(not calls.added and W.msg and W.msg.text == "Not enough money!", "harus gagal: uang kurang")
G.GAME.dollars = 100
room = false
love.mousepressed(cx, cy, 1)
frame(1 / 60)
assert(not calls.added and W.msg.text == "Inventory full!")
room = true
love.mousepressed(cx, cy, 1)
frame(1 / 60)
assert(
    calls.added == K and G.GAME.dollars == 50 and W.stock[1] == nil and G.GAME.stellarity_wandering.sold[K],
    "harus kebeli"
)
print("beli OK, sisa uang:", G.GAME.dollars)
assert(W.stock[2] and Stellarity.ITEM_BY_KEY[W.stock[2]], "slot 2 harus fuel")
do
    local s2 = lay.slots[2]
    local tx, ty = bx + (s2.x + s2.w / 2) * sb, by + (s2.y + s2.h / 2) * sb
    mx, my = tx, ty
    local before, key = G.GAME.dollars, W.stock[2]
    love.mousepressed(tx, ty, 1, true)
    frame(1 / 60)
    assert(W.selected == 2 and G.GAME.dollars == before, "tap pertama harus cuma pilih")
    love.mousepressed(tx, ty, 1, true)
    frame(1 / 60)
    assert(G.GAME.dollars == before - Stellarity.ITEM_BY_KEY[key].price and W.stock[2] == nil, "tap kedua harus beli")
    print("touch 2-tap OK")
end
local h = 1080
mx, my = 960, 0.845 * h + 10
love.mousepressed(mx, my, 1)
frame(1 / 60)
assert(W.state == "leaving", "state: " .. W.state)
for i = 1, 40 do
    frame(1 / 60)
end
print("state akhir:", W.state, "toggled:", calls.toggled, "active:", W.active)
assert(W.state == "closed" and calls.toggled == "E")
-- ESC
G.FUNCS.toggle_shop("E2")
for i = 1, 60 do
    frame(1 / 60)
end
love.keypressed("escape")
assert(W.state == "leaving")
print("SMOKE TEST OK")
do
    Game.draw = noop
    Game.draw = noop
    local W2 = Stellarity.Wandering
    for i = 1, 60 do
        T = T + 1 / 60
        Game.update(G, 1 / 60)
    end
    W2.broken = false
    W2.active = false
    W2.state = "closed"
    calls.toggled = nil
    G.FUNCS.toggle_shop("E3")
    assert(W2.active)
    for i = 1, 120 do
        T = T + 1 / 60
        Game.update(G, 1 / 60)
    end
    assert(not W2.active and calls.toggled == "E3", "failsafe harus lepas pemain dari toko")
    print("FAILSAFE OK")
end
