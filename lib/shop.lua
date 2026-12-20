-- Fuel shop --

SMODS.Atlas({ key = "ShopLogo", path = "ShopLogo.png", px = 64, py = 80 })

local ITEMS = Stellarity.ITEMS
local ENGINE_POS = 5

local state = {
    open = false,
    panel = nil,
    area = nil,
    sign = nil,
    icon = nil,
    icon_major = nil,
    rest_y = -5.3,
    broken = false,
}

local function ui_colour(name, fallback)
    return (G.C.DYN_UI and G.C.DYN_UI[name]) or fallback
end

local function sprite(pos, size)
    return {
        n = G.UIT.O,
        config = { object = Sprite(0, 0, size, size, G.ASSET_ATLAS["stellarity_Items"], { x = pos, y = 0 }) },
    }
end

-- Harga --
local function base_price(item)
    if item.creative then
        if not G.GAME.stellarity_creative_price then
            G.GAME.stellarity_creative_price = pseudorandom("stellarity_creative_price", 20, 30)
        end
        return G.GAME.stellarity_creative_price
    end
    return item.price
end

local function price(item)
    local discount = G.GAME.discount_percent or 0
    return math.max(1, math.floor(base_price(item) * (100 - discount) / 100 + 0.5))
end

local function can_buy(card)
    local item = card and card.config and card.config.center and Stellarity.ITEM_BY_KEY[card.config.center.key]
    if not item or G.CONTROLLER.locked then
        return false
    end
    if G.GAME.dollars - (G.GAME.bankrupt_at or 0) < price(item) then
        return false
    end
    return Stellarity.has_room(item.key)
end

G.FUNCS.stellarity_can_buy = function(e)
    local active = can_buy(e.config.ref_table)
    e.config.colour = active and G.C.ORANGE or G.C.UI.BACKGROUND_INACTIVE
    e.config.button = active and "stellarity_buy" or nil
end

G.FUNCS.stellarity_buy = function(e)
    local card = e.config.ref_table
    if not can_buy(card) then
        return
    end
    local item = Stellarity.ITEM_BY_KEY[card.config.center.key]
    ease_dollars(-price(item))
    Stellarity.add_item(item.key, 1)
    card:juice_up(0.6, 0.4)
    play_sound("coin3", 0.9 + math.random() * 0.1, 0.6)
    play_sound("timpani")
end

-- Buy button --
local base_buttons = G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    if state.area and card.area == state.area then
        return {
            n = G.UIT.ROOT,
            config = { padding = 0, colour = G.C.CLEAR },
            nodes = {
                {
                    n = G.UIT.R,
                    config = {
                        ref_table = card,
                        align = "cm",
                        r = 0.08,
                        padding = 0.1,
                        minw = 1.2,
                        minh = 0.8,
                        hover = true,
                        shadow = true,
                        colour = G.C.UI.BACKGROUND_INACTIVE,
                        button = "stellarity_buy",
                        func = "stellarity_can_buy",
                    },
                    nodes = {
                        {
                            n = G.UIT.T,
                            config = { text = "Buy", colour = G.C.UI.TEXT_LIGHT, scale = 0.5, shadow = true },
                        },
                    },
                },
            },
        }
    end
    return base_buttons(card)
end

local function attach_price(card, item)
    local view = { text = "$" .. price(item) }
    card.stellarity_price_view = view
    card.stellarity_item = item
    card.children.stellarity_price = UIBox({
        definition = {
            n = G.UIT.ROOT,
            config = { align = "cm", colour = darken(G.C.BLACK, 0.2), shadow = true, r = 0.05, padding = 0.05 },
            nodes = {
                {
                    n = G.UIT.R,
                    config = {
                        align = "cm",
                        colour = lighten(G.C.BLACK, 0.1),
                        r = 0.1,
                        minw = 0.9,
                        minh = 0.5,
                        padding = 0.04,
                    },
                    nodes = {
                        {
                            n = G.UIT.T,
                            config = {
                                ref_table = view,
                                ref_value = "text",
                                scale = 0.42,
                                colour = G.C.MONEY,
                                shadow = true,
                            },
                        },
                    },
                },
            },
        },
        config = { align = "tm", offset = { x = 0, y = 0.05 }, major = card, bond = "Weak", parent = card },
    })
end

-- Sign --
local function dyna(text, colour, scale, maxw)
    return {
        n = G.UIT.O,
        config = {
            object = DynaText({
                string = { text },
                colours = { colour },
                shadow = true,
                float = true,
                silent = true,
                pop_in = 0,
                scale = scale,
                pop_in_rate = 1,
                maxw = maxw,
            }),
        },
    }
end

local function sign_definition()
    local logo = Sprite(0, 0, 2.56, 3.2, G.ASSET_ATLAS["stellarity_ShopLogo"], { x = 0, y = 0 })
    return {
        n = G.UIT.ROOT,
        config = { align = "cm", padding = 0.05, minw = 3.3, minh = 3.3, colour = G.C.CLEAR },
        nodes = {
            { n = G.UIT.R, config = { align = "cm" }, nodes = { { n = G.UIT.O, config = { object = logo } } } },
            {
                n = G.UIT.R,
                config = { align = "cm", padding = 0.04 },
                nodes = { dyna("Fuel up your flight!", G.C.WHITE, 0.4, 3.0) },
            },
        },
    }
end

local function reorder(box, after, ...)
    local anchors = { ... }
    pcall(function()
        local list = G.I.UIBOX
        for i = #list, 1, -1 do
            if list[i] == box then
                table.remove(list, i)
            end
        end
        local index
        for i, v in ipairs(list) do
            for _, anchor in pairs(anchors) do
                if v == anchor then
                    index = after and i + 1 or i
                end
            end
        end
        table.insert(list, index or #list + 1, box)
    end)
end

local function swap_sign(to_fuel, immediate)
    if to_fuel then
        if G.SHOP_SIGN then
            G.SHOP_SIGN.alignment.offset.y = -15
        end
        local anchor = G.HUD and G.HUD:get_UIE_by_ID("row_blind")
        if anchor then
            local sign = UIBox({
                definition = sign_definition(),
                config = { align = "cm", offset = { x = 0, y = -15 }, major = anchor, bond = "Weak" },
            })
            state.sign = sign
            reorder(sign, true, G.HUD, G.HUD_blind)
            G.E_MANAGER:add_event(Event({
                func = function()
                    if not sign.REMOVED then
                        sign.alignment.offset.y = 0
                    end
                    return true
                end,
            }))
        end
    else
        local sign = state.sign
        state.sign = nil
        if sign then
            if immediate then
                pcall(function()
                    sign:remove()
                end)
            else
                sign.alignment.offset.y = -15
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.5,
                    blockable = false,
                    func = function()
                        pcall(function()
                            sign:remove()
                        end)
                        return true
                    end,
                }))
            end
        end
        if G.SHOP_SIGN and not G.SHOP_SIGN.REMOVED then
            G.SHOP_SIGN.alignment.offset.y = 0
        end
    end
end

-- Panel shop --
local function guide_rows()
    local rows = {
        {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.06 },
            nodes = {
                {
                    n = G.UIT.T,
                    config = { text = "Fuel Guide", scale = 0.42, colour = G.C.UI.TEXT_LIGHT, shadow = true },
                },
            },
        },
    }
    for _, item in ipairs(ITEMS) do
        rows[#rows + 1] = {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.03 },
            nodes = {
                { n = G.UIT.C, config = { align = "cm" }, nodes = { sprite(item.pos, 0.5) } },
                {
                    n = G.UIT.C,
                    config = { align = "cm", padding = 0.1 },
                    nodes = {
                        { n = G.UIT.T, config = { text = item.name, scale = 0.36, colour = G.C.WHITE, shadow = true } },
                    },
                },
                {
                    n = G.UIT.C,
                    config = { align = "cm" },
                    nodes = {
                        {
                            n = G.UIT.T,
                            config = { text = item.range, scale = 0.36, colour = G.C.FILTER, shadow = true },
                        },
                    },
                },
            },
        }
    end
    return rows
end

local function panel_definition(area, width)
    return {
        n = G.UIT.ROOT,
        config = { align = "cl", colour = G.C.CLEAR },
        nodes = {
            UIBox_dyn_container({
                {
                    n = G.UIT.C,
                    config = {
                        align = "cm",
                        padding = 0.1,
                        emboss = 0.05,
                        r = 0.1,
                        colour = ui_colour("BOSS_MAIN", G.C.L_BLACK),
                    },
                    nodes = {
                        {
                            n = G.UIT.R,
                            config = { align = "cm" },
                            nodes = {
                                {
                                    n = G.UIT.C,
                                    config = { align = "cm", padding = 0.15 },
                                    nodes = {
                                        {
                                            n = G.UIT.R,
                                            config = {
                                                align = "cm",
                                                minw = 2.8,
                                                minh = 1.5,
                                                r = 0.15,
                                                colour = G.C.RED,
                                                button = "stellarity_next_round",
                                                hover = true,
                                                shadow = true,
                                            },
                                            nodes = {
                                                {
                                                    n = G.UIT.R,
                                                    config = { align = "cm", padding = 0.07 },
                                                    nodes = {
                                                        {
                                                            n = G.UIT.R,
                                                            config = { align = "cm", maxw = 1.3 },
                                                            nodes = {
                                                                {
                                                                    n = G.UIT.T,
                                                                    config = {
                                                                        text = "Next",
                                                                        scale = 0.4,
                                                                        colour = G.C.WHITE,
                                                                        shadow = true,
                                                                    },
                                                                },
                                                            },
                                                        },
                                                        {
                                                            n = G.UIT.R,
                                                            config = { align = "cm", maxw = 1.3 },
                                                            nodes = {
                                                                {
                                                                    n = G.UIT.T,
                                                                    config = {
                                                                        text = "Round",
                                                                        scale = 0.4,
                                                                        colour = G.C.WHITE,
                                                                        shadow = true,
                                                                    },
                                                                },
                                                            },
                                                        },
                                                    },
                                                },
                                            },
                                        },
                                        {
                                            n = G.UIT.R,
                                            config = {
                                                align = "cm",
                                                minw = 2.8,
                                                minh = 1.6,
                                                r = 0.15,
                                                colour = G.C.BLUE,
                                                button = "stellarity_toggle_fuel",
                                                hover = true,
                                                shadow = true,
                                            },
                                            nodes = {
                                                {
                                                    n = G.UIT.T,
                                                    config = {
                                                        text = "Back",
                                                        scale = 0.5,
                                                        colour = G.C.WHITE,
                                                        shadow = true,
                                                    },
                                                },
                                            },
                                        },
                                    },
                                },
                                {
                                    n = G.UIT.C,
                                    config = {
                                        align = "cm",
                                        padding = 0.15,
                                        r = 0.2,
                                        colour = G.C.L_BLACK,
                                        emboss = 0.05,
                                    },
                                    nodes = {
                                        { n = G.UIT.O, config = { object = area } },
                                    },
                                },
                            },
                        },
                        { n = G.UIT.R, config = { align = "cm", minh = 0.2 }, nodes = {} },
                        {
                            n = G.UIT.R,
                            config = {
                                align = "cm",
                                padding = 0.15,
                                r = 0.2,
                                colour = G.C.L_BLACK,
                                emboss = 0.05,
                                minw = width + 3.1,
                                minh = 2.6,
                            },
                            nodes = {
                                { n = G.UIT.C, config = { align = "cm" }, nodes = guide_rows() },
                            },
                        },
                    },
                },
            }, false),
        },
    }
end

local base_area_draw = CardArea.draw
function CardArea:draw(...)
    if self.stellarity_bare and not self.children.area_uibox then
        self.children.area_uibox = UIBox({
            definition = {
                n = G.UIT.ROOT,
                config = { colour = G.C.CLEAR },
                nodes = {
                    { n = G.UIT.B, config = { w = 0.1, h = 0.1 } },
                },
            },
            config = { align = "cm", offset = { x = 0, y = 0 }, major = self, parent = self },
        })
    end
    return base_area_draw(self, ...)
end

local function build_panel()
    local shop_area = G.shop_jokers
    local width = math.max(shop_area and shop_area.T.w or 0, G.CARD_W * 4.4)
    local height = math.max(shop_area and shop_area.T.h or 0, G.CARD_H * 1.05)
    local area =
        CardArea(G.hand.T.x, G.hand.T.y, width, height, { card_limit = #ITEMS, type = "joker", highlight_limit = 1 })
    state.area = area
    Stellarity.fuel_area = area
    area.stellarity_bare = true
    for _, item in ipairs(ITEMS) do
        local card = SMODS.create_card({
            set = "StellarityItem",
            key = item.key,
            area = area,
            no_edition = true,
            skip_materialize = true,
        })
        card.states.drag.can = false
        area:emplace(card)
        attach_price(card, item)
    end
    local config = G.shop.config or {}
    state.panel = UIBox({
        definition = panel_definition(area, width),
        config = {
            align = config.align or "tmi",
            offset = { x = 0, y = G.ROOM.T.y + 11 },
            major = config.major or G.hand,
            bond = "Weak",
        },
    })
    local panel = state.panel
    G.E_MANAGER:add_event(Event({
        func = function()
            if not panel.REMOVED then
                panel.alignment.offset.y = state.rest_y
                panel.alignment.offset.x = 0
            end
            return true
        end,
    }))
end

local function dispose(panel, area)
    if panel then
        pcall(function()
            panel:remove()
        end)
    end
    if area and not area.REMOVED then
        pcall(function()
            area:remove()
        end)
    end
end

local function close_fuel(immediate, foreign)
    if not state.open then
        return
    end
    state.open = false
    local panel, area = state.panel, state.area
    state.panel, state.area = nil, nil
    Stellarity.fuel_area = nil
    if not foreign and G.shop and not G.shop.REMOVED then
        G.shop.alignment.offset.y = state.rest_y
    end
    if foreign then
        local sign = state.sign
        state.sign = nil
        if sign then
            pcall(function()
                sign:remove()
            end)
        end
    else
        swap_sign(false, immediate)
    end
    if immediate then
        dispose(panel, area)
    else
        if area then
            pcall(function()
                area:unhighlight_all()
            end)
            for _, card in ipairs(area.cards) do
                card.states.click.can = false
                card.states.hover.can = false
            end
        end
        if panel then
            panel.alignment.offset.y = G.ROOM.T.y + 29
        end
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.6,
            blockable = false,
            func = function()
                dispose(panel, area)
                return true
            end,
        }))
    end
end

local function open_fuel()
    if state.open or not G.shop or G.shop.REMOVED then
        return
    end
    local y = G.shop.alignment.offset.y
    state.rest_y = (y and y < 0) and y or -5.3
    state.open = true
    state.hidden_y = G.ROOM.T.y + 30
    G.shop.alignment.offset.y = state.hidden_y
    local ok, err = pcall(build_panel)
    if not ok then
        state.broken = true
        close_fuel(true)
        return
    end
    swap_sign(true)
    play_sound("cardFan2", 1, 0.6)
end

-- Icon Portable Engine --
local function remove_icon()
    if state.icon then
        pcall(function()
            state.icon:remove()
        end)
    end
    state.icon, state.icon_major = nil, nil
end

G.FUNCS.stellarity_next_round = function(e)
    if G.CONTROLLER.locked then
        return
    end
    local real = G.shop and G.shop.get_UIE_by_ID and G.shop:get_UIE_by_ID("next_round_button")
    pcall(close_fuel, true)
    pcall(remove_icon)
    return G.FUNCS.toggle_shop(real or e)
end

G.FUNCS.stellarity_can_toggle = function(e)
    e.config.button = (not G.CONTROLLER.locked and not G.OVERLAY_MENU and not state.broken) and "stellarity_toggle_fuel"
        or nil
end

G.FUNCS.stellarity_toggle_fuel = function(e)
    if G.CONTROLLER.locked or state.broken then
        return
    end
    local ok, err = pcall(function()
        if state.open then
            close_fuel(false)
        else
            open_fuel()
        end
    end)
    if not ok then
        state.broken = true
        pcall(close_fuel, true)
    end
end

local function make_icon(major)
    local half_h = (major.T and major.T.h or 8) / 2
    state.icon = UIBox({
        definition = {
            n = G.UIT.ROOT,
            config = { align = "cm", colour = G.C.CLEAR },
            nodes = {
                {
                    n = G.UIT.C,
                    config = {
                        align = "cm",
                        padding = 0.08,
                        r = 0.12,
                        minw = 1.15,
                        colour = G.C.BLACK,
                        outline = 1.5,
                        outline_colour = G.C.RED,
                        hover = true,
                        shadow = true,
                        button = "stellarity_toggle_fuel",
                        func = "stellarity_can_toggle",
                    },
                    nodes = {
                        { n = G.UIT.R, config = { align = "cm" }, nodes = { sprite(ENGINE_POS, 0.95) } },
                    },
                },
            },
        },
        config = { align = "cr", offset = { x = -0.15, y = -half_h + 1.0 }, major = major, bond = "Weak" },
    })
    state.icon_major = major
    reorder(state.icon, false, major)
end

-- Per-frame manager --
local function manage()
    local in_shop = G.STATE == G.STATES.SHOP and G.shop and not G.shop.REMOVED
    if not in_shop then
        if state.open then
            close_fuel(true)
        end
        if state.icon then
            remove_icon()
        end
        return
    end
    if state.open and (not state.panel or state.panel.REMOVED) then
        close_fuel(true)
    end
    if state.open and G.shop.alignment.offset.y ~= state.hidden_y then
        if G.shop.alignment.offset.y > 0 then
            close_fuel(true, true)
            remove_icon()
            return
        end
        G.shop.alignment.offset.y = state.hidden_y
    end
    local major = state.open and state.panel or G.shop
    if not major or major.REMOVED then
        return
    end
    if not state.open and not (G.shop.alignment.offset.y and G.shop.alignment.offset.y < 0) then
        return
    end
    if not state.icon or state.icon.REMOVED or state.icon_major ~= major then
        remove_icon()
        make_icon(major)
    end
    if state.area then
        for _, card in ipairs(state.area.cards) do
            if card.stellarity_price_view and card.stellarity_item then
                card.stellarity_price_view.text = "$" .. price(card.stellarity_item)
            end
        end
    end
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if state.broken then
        return
    end
    local ok, err = pcall(manage)
    if not ok then
        state.broken = true
        pcall(close_fuel, true)
        pcall(remove_icon)
    end
end

-- Keluar shop / akhir run --
local base_toggle_shop = G.FUNCS.toggle_shop
G.FUNCS.toggle_shop = function(e)
    pcall(close_fuel, true)
    pcall(remove_icon)
    if G.GAME then
        G.GAME.stellarity_creative_price = nil
    end
    return base_toggle_shop(e)
end

local base_delete_run = Game.delete_run
function Game:delete_run(...)
    pcall(close_fuel, true)
    pcall(remove_icon)
    state.broken = false
    return base_delete_run(self, ...)
end
