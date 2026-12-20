SMODS.Atlas({
    key = "modicon",
    path = "modicon.png",
    px = 34,
    py = 34,
})

SMODS.Atlas({ key = "Logo", path = "Logo.png", px = 174, py = 58 })

SMODS.Atlas({ key = "JokersWide", path = "Jokers.png", px = 105, py = 95 })

SMODS.Atlas({
    key = "Jokers",
    path = "Jokers.png",
    px = 71,
    py = 95,
})

assert(SMODS.load_file("items/jokers.lua"))()
assert(SMODS.load_file("items/items.lua"))()
assert(SMODS.load_file("lib/value.lua"))()
assert(SMODS.load_file("lib/render3d.lua"))()
assert(SMODS.load_file("lib/trader_face.lua"))()
assert(SMODS.load_file("lib/sky.lua"))()
assert(SMODS.load_file("lib/flight.lua"))()
assert(SMODS.load_file("lib/shop.lua"))()
assert(SMODS.load_file("lib/wandering.lua"))()
assert(SMODS.load_file("lib/malice.lua"))()
assert(SMODS.load_file("lib/malice_fx.lua"))()
assert(SMODS.load_file("lib/totem.lua"))()
assert(SMODS.load_file("lib/vignette.lua"))()
assert(SMODS.load_file("lib/branding.lua"))()
assert(SMODS.load_file("lib/dappled_forest.lua"))()
assert(SMODS.load_file("lib/femme_soule.lua"))()
