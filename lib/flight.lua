-- Atlases --
SMODS.Atlas({ key = "Bar", path = "Bar.png", px = 92, py = 5 })

local SKIPPER = "j_stellarity_cloud_skipper"
local BAR_STEPS = 46
local config = SMODS.current_mod.config

-- Fuel --
local function ensure(extra)
    if not extra.coals then
        extra.coals = (extra.pending or 0) > 0 and { extra.pending } or {}
        extra.pending, extra.fuel = nil, nil
    end
    extra.burn = extra.burn or 0
    extra.last = extra.last or 0
    extra.creative = extra.creative or 0
end

local function creative_active(extra)
    return (extra.creative or 0) > 0 and G.GAME and extra.creative == G.GAME.round_resets.ante
end

local function has_fuel(extra)
    return #extra.coals > 0 or creative_active(extra)
end

Stellarity.is_flying = function(card)
    local extra = card and card.ability and card.ability.extra
    if not extra or not extra.coals then
        return false
    end
    return extra.flying and not card.debuff and has_fuel(extra) and true or false
end

local function meters_left(extra)
    local total = 0
    for _, meters in ipairs(extra.coals) do
        total = total + meters
    end
    return total
end

local function seconds_per_meter()
    return math.max(1, config.seconds_per_meter or 5)
end

local function in_round()
    local state = G.STATE
    return not G.SETTINGS.paused
        and not G.OVERLAY_MENU
        and (
            state == G.STATES.SELECTING_HAND
            or state == G.STATES.HAND_PLAYED
            or state == G.STATES.DRAW_TO_HAND
            or state == G.STATES.PLAY_TAROT
        )
end

Stellarity.load_fuel = function(item_card, joker)
    local def = Stellarity.ITEM_BY_KEY and Stellarity.ITEM_BY_KEY[item_card.config.center.key]
    if not def then
        return
    end
    local extra = joker.ability.extra
    ensure(extra)
    local count = item_card.ability.extra.count
    if def.creative then
        if creative_active(extra) then
            card_eval_status_text(joker, "extra", nil, nil, nil, { message = "Already active", colour = G.C.RED })
            item_card:juice_up(0.6, 0.4)
            return
        end
        extra.creative = G.GAME.round_resets.ante
        item_card.ability.extra.count = count - 1
        card_eval_status_text(joker, "extra", nil, nil, nil, { message = "Creative Fuel!", colour = G.C.FILTER })
        play_sound("tarot1")
        if item_card.ability.extra.count <= 0 then
            item_card:start_dissolve()
        end
        return
    end
    for _ = 1, count do
        extra.coals[#extra.coals + 1] = pseudorandom("stellarity_flight", def.min, def.max)
    end
    item_card.ability.extra.count = 0
    card_eval_status_text(
        joker,
        "extra",
        nil,
        nil,
        nil,
        { message = "+" .. count .. " " .. def.name, colour = G.C.FILTER }
    )
    play_sound("tarot1")
    item_card:start_dissolve()
end

-- Flight view --
local function refresh(card)
    local extra = card.ability.extra
    ensure(extra)
    local view = card.stellarity_view or {}
    card.stellarity_view = view
    local left = meters_left(extra)
    local creative = creative_active(extra)
    local fuel = has_fuel(extra)
    view.fuel = creative and "Fuel: Creative" or ("Fuel: " .. #extra.coals .. " Item")
    view.estimate = creative and "Est: Unlimited" or ("Est: " .. left .. " m")
    view.value = 0
    if extra.flying then
        local burning = left > 0 and extra.burn / seconds_per_meter() or 0
        local total = extra.meters + left
        view.value = creative and 1 or (total > 0 and math.min(1, (extra.meters + burning) / total) or 0)
        view.status = fuel and "Flying" or "Out of fuel"
        view.detail = fuel and (extra.meters .. " m flown") or (extra.meters .. " m - add Fuel")
    else
        view.status = fuel and "Ready to fly" or "Docked"
        view.detail = extra.last > 0 and ("Last flight: " .. extra.last .. " m") or "No flight yet"
        view.value = creative and 1 or ((left == 0 and extra.last > 0) and 1 or 0)
    end
    return view
end

local bars = {}

local function bar_node(view)
    local sprite = Sprite(0, 0, 2.3, 2.3 * 5 / 92, G.ASSET_ATLAS["stellarity_Bar"], { x = 0, y = 0 })
    bars[#bars + 1] = { sprite = sprite, view = view, step = 0 }
    return { n = G.UIT.O, config = { object = sprite } }
end

local function update_bars()
    for i = #bars, 1, -1 do
        local bar = bars[i]
        if bar.sprite.REMOVED then
            table.remove(bars, i)
        else
            local step = math.floor(bar.view.value * BAR_STEPS + 0.5)
            if step ~= bar.step then
                bar.step = step
                bar.sprite:set_sprite_pos({ x = 0, y = step })
            end
        end
    end
end

-- Flight button --
local function can_flight(card)
    local extra = card.ability.extra
    ensure(extra)
    return (G.STATE == G.STATES.SHOP or G.STATE == G.STATES.BLIND_SELECT)
        and has_fuel(extra)
        and not extra.flying
        and not card.debuff
        and not G.CONTROLLER.locked
end

G.FUNCS.stellarity_can_flight = function(e)
    local active = can_flight(e.config.ref_table)
    e.config.colour = active and G.C.BLUE or G.C.UI.BACKGROUND_INACTIVE
    e.config.button = active and "stellarity_flight" or nil
end

G.FUNCS.stellarity_flight = function(e)
    local card = e.config.ref_table
    if not can_flight(card) then
        return
    end
    card.ability.extra.flying = true
    card:juice_up(0.8, 0.5)
    play_sound("whoosh1", 0.7, 0.8)
    card_eval_status_text(card, "extra", nil, nil, nil, { message = "Take off!", colour = G.C.BLUE })
end

local function flight_row(card)
    return {
        n = G.UIT.R,
        config = { align = "cl" },
        nodes = {
            {
                n = G.UIT.C,
                config = {
                    ref_table = card,
                    align = "cm",
                    padding = 0.1,
                    r = 0.08,
                    minw = 1.25,
                    minh = 0.6,
                    hover = true,
                    shadow = true,
                    colour = G.C.UI.BACKGROUND_INACTIVE,
                    button = "stellarity_flight",
                    func = "stellarity_can_flight",
                },
                nodes = {
                    {
                        n = G.UIT.T,
                        config = { text = "FLIGHT", colour = G.C.UI.TEXT_LIGHT, scale = 0.4, shadow = true },
                    },
                },
            },
        },
    }
end

local base_buttons = G.UIDEF.use_and_sell_buttons
function G.UIDEF.use_and_sell_buttons(card)
    local t = base_buttons(card)
    local center = card and card.config and card.config.center
    if center and center.key == SKIPPER and card.area == G.jokers and type(t) == "table" then
        local column = t.nodes and t.nodes[1]
        if column and column.nodes then
            table.insert(column.nodes, math.min(2, #column.nodes + 1), flight_row(card))
        end
    end
    return t
end

local base_highlight = Card.highlight
function Card:highlight(is_highlighted)
    base_highlight(self, is_highlighted)
    local center = self.config and self.config.center
    if not center or center.key ~= SKIPPER then
        return
    end
    if self.area == G.jokers and self.children.use_button then
        local offset = self.children.use_button.alignment.offset
        offset.x = offset.x - (self.T.w - G.CARD_W) / 2
    end
end

-- Animasi goyang saat terbang --
local base_align = CardArea.align_cards
function CardArea:align_cards(...)
    local result = base_align(self, ...)
    if self ~= G.jokers then
        return result
    end
    local dt = G.real_dt or 0.016
    local time = G.TIMERS.REAL
    for _, card in ipairs(self.cards) do
        local center = card.config and card.config.center
        if center and center.key == SKIPPER and card.ability and type(card.ability.extra) == "table" then
            local extra = card.ability.extra
            local wob = card.stellarity_wobble
            if not wob then
                wob = { amp = 0, tilted = false }
                card.stellarity_wobble = wob
            end
            local active = extra.flying
                and extra.coals
                and has_fuel(extra)
                and not card.debuff
                and not card.states.drag.is
                and not G.SETTINGS.paused
            wob.amp = wob.amp + ((active and 1 or 0) - wob.amp) * math.min(1, dt * 4)
            if wob.amp < 0.01 then
                wob.amp = 0
            end
            if wob.amp > 0 then
                local phase = (card.sort_id or 0) % 7
                card.T.y = card.T.y + (math.sin(time * 3.0 + phase) * 0.07 - 0.05) * wob.amp
                card.T.x = card.T.x + math.sin(time * 1.6 + phase) * 0.05 * wob.amp
                card.T.r = (math.sin(time * 2.2 + phase) * 0.06 + math.sin(time * 5.3) * 0.012) * wob.amp
                wob.tilted = true
            elseif wob.tilted then
                card.T.r = 0
                wob.tilted = false
            end
        end
    end
    return result
end

local base_load = Card.load
function Card:load(...)
    base_load(self, ...)
    local center = self.config.center
    if center and center.key == SKIPPER then
        self.T.w = G.CARD_W * center.display_size.w / 71
        self.T.h = G.CARD_H * center.display_size.h / 95
        self.VT.w, self.VT.h = self.T.w, self.T.h
    end
end

-- Tooltips --
local function text_row(text, colour, scale)
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.015 },
        nodes = {
            { n = G.UIT.T, config = { text = text, scale = scale or 0.28, colour = colour or G.C.UI.TEXT_DARK } },
        },
    }
end

local function live_row(view, key, colour, scale)
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.015 },
        nodes = {
            {
                n = G.UIT.T,
                config = {
                    ref_table = view,
                    ref_value = key,
                    scale = scale or 0.28,
                    colour = colour or G.C.UI.TEXT_DARK,
                },
            },
        },
    }
end

local function tip_box(header, rows)
    return {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.04 },
        nodes = {
            {
                n = G.UIT.C,
                config = {
                    align = "cm",
                    padding = 0.05,
                    r = 0.12,
                    colour = lighten(G.C.JOKER_GREY, 0.5),
                    emboss = 0.07,
                },
                nodes = {
                    {
                        n = G.UIT.R,
                        config = {
                            align = "cm",
                            padding = 0.07,
                            r = 0.1,
                            minw = 2.4,
                            colour = adjust_alpha(G.C.BLACK, 0.8),
                        },
                        nodes = {
                            header,
                            {
                                n = G.UIT.R,
                                config = { align = "cm", padding = 0.07, r = 0.08, minw = 2.3, colour = G.C.WHITE },
                                nodes = rows,
                            },
                        },
                    },
                },
            },
        },
    }
end

local function icon(atlas, x, size)
    return { n = G.UIT.O, config = { object = Sprite(0, 0, size, size, G.ASSET_ATLAS[atlas], { x = x, y = 0 }) } }
end

local FUEL_FRAMES = { 2, 3, 4, 0 }
local FUEL_STEP = 1.5
local cyclers = {}

local function fuel_frame()
    return FUEL_FRAMES[math.floor(G.TIMERS.REAL / FUEL_STEP) % #FUEL_FRAMES + 1]
end

local function cycle_icon(size)
    local frame = fuel_frame()
    local spr = Sprite(0, 0, size, size, G.ASSET_ATLAS["stellarity_Items"], { x = frame, y = 0 })
    cyclers[#cyclers + 1] = { sprite = spr, frame = frame }
    return { n = G.UIT.O, config = { object = spr } }
end

local function update_cyclers()
    local frame = fuel_frame()
    for i = #cyclers, 1, -1 do
        local c = cyclers[i]
        if c.sprite.REMOVED then
            table.remove(cyclers, i)
        elseif c.frame ~= frame then
            c.frame = frame
            c.sprite:set_sprite_pos({ x = frame, y = 0 })
        end
    end
end

local function fuel_tip(view)
    return tip_box(text_row("Fuel", G.C.UI.TEXT_LIGHT, 0.34), {
        {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.02 },
            nodes = {
                { n = G.UIT.T, config = { text = "Requires ", scale = 0.28, colour = G.C.UI.TEXT_DARK } },
                cycle_icon(0.4),
                { n = G.UIT.T, config = { text = " Fuel", scale = 0.28, colour = G.C.FILTER } },
            },
        },
        live_row(view, "fuel"),
        live_row(view, "estimate"),
    })
end

local function progress_tip(view)
    return tip_box(live_row(view, "status", G.C.UI.TEXT_LIGHT, 0.34), {
        { n = G.UIT.R, config = { align = "cm", padding = 0.03 }, nodes = { bar_node(view) } },
        live_row(view, "detail"),
    })
end

local function physics_box()
    return {
        n = G.UIT.R,
        config = { align = "cm", colour = G.C.WHITE, r = 0.1, padding = 0.06, minw = 2.9 },
        nodes = {
            { n = G.UIT.C, config = { align = "cm" }, nodes = { icon("stellarity_Items", 1, 0.6) } },
            {
                n = G.UIT.C,
                config = { align = "cm", padding = 0.06 },
                nodes = {
                    { n = G.UIT.T, config = { text = "Physics Object", scale = 0.42, colour = G.C.UI.TEXT_DARK } },
                },
            },
        },
    }
end

local base_popup = G.UIDEF.card_h_popup
function G.UIDEF.card_h_popup(card)
    local t = base_popup(card)
    local center = card and card.config and card.config.center
    local extra = card and card.ability and card.ability.extra
    if center and center.key == SKIPPER and type(extra) == "table" and card.facing ~= "back" then
        local outer = t.nodes[1] and t.nodes[1].nodes and t.nodes[1].nodes[1]
        local inner = outer and outer.nodes and outer.nodes[1] and outer.nodes[1].nodes
        if inner then
            table.insert(inner, math.max(1, #inner), physics_box())
        end
        local view = refresh(card)
        Stellarity.apply_sky(t, card)
        table.insert(
            t.nodes,
            {
                n = G.UIT.C,
                config = { align = "cm", padding = 0.04 },
                nodes = {
                    fuel_tip(view),
                    progress_tip(view),
                },
            }
        )
    end
    return t
end

-- Landing report --
local reports = {}

local function show_report(card, meters, per_meter)
    local report = { meters = meters, per_meter = per_meter, time = 0, value = 0, distance = "0 m", result = " " }
    report.box = UIBox({
        definition = {
            n = G.UIT.ROOT,
            config = {
                align = "cm",
                padding = 0.15,
                r = 0.12,
                colour = adjust_alpha(G.C.BLACK, 0.9),
                outline = 1.5,
                outline_colour = lighten(G.C.JOKER_GREY, 0.5),
            },
            nodes = {
                text_row("Cloud Skipper has docked", G.C.WHITE, 0.4),
                { n = G.UIT.R, config = { align = "cm", padding = 0.08 }, nodes = { bar_node(report) } },
                live_row(report, "distance", HEX("90EE90"), 0.4),
                live_row(report, "result", G.C.CHIPS, 0.4),
            },
        },
        config = { align = "bm", offset = { x = 0, y = 0.2 }, major = card, bond = "Weak", instance_type = "POPUP" },
    })
    reports[#reports + 1] = report
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    for i = #reports, 1, -1 do
        local report = reports[i]
        report.time = report.time + dt
        report.value = math.min(1, report.time / 2)
        report.distance = math.floor(report.meters * report.value + 0.5) .. " m"
        if report.value >= 1 and report.result == " " then
            report.result = report.meters
                .. " m x "
                .. report.per_meter
                .. " = +"
                .. report.meters * report.per_meter
                .. " Chips"
            report.box:recalculate()
            play_sound("chips1")
        end
        if report.time > 5 then
            report.box:remove()
            table.remove(reports, i)
        end
    end
    update_bars()
    update_cyclers()
end

local base_delete_run = Game.delete_run
function Game:delete_run(...)
    for _, report in ipairs(reports) do
        report.box:remove()
    end
    reports = {}
    return base_delete_run(self, ...)
end

Stellarity.flight = {
    ensure = ensure,
    has_fuel = has_fuel,
    creative_active = creative_active,
    seconds_per_meter = seconds_per_meter,
    in_round = in_round,
    refresh = refresh,
    show_report = show_report,
}
