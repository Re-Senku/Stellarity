Stellarity = Stellarity or {}

-- Cukurukuk --
SMODS.Joker({
    key = "cukurukuk",
    loc_txt = {
        name = "Cukurukuk",
        text = {
            "This Joker gains {C:chips}+#1#{} Chips",
            "whenever anything triggers",
            "{C:inactive}(Currently {C:chips}+#2#{C:inactive} Chips)",
        },
    },
    atlas = "Jokers",
    pos = { x = 0, y = 0 },
    rarity = 1,
    cost = 4,
    blueprint_compat = true,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { chip_gain = 0.1, chips = 0 } },
    stellarity_value_keys = { "chip_gain", "chips" },
    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                string.format("%.2f", card.ability.extra.chip_gain),
                string.format("%.2f", card.ability.extra.chips),
            },
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main and card.ability.extra.chips > 0 then
            return {
                chips = card.ability.extra.chips,
            }
        end
    end,
})

local ignored_keys = {
    message = true,
    sound = true,
    focus = true,
    colour = true,
    card = true,
    extra = true,
    juice_card = true,
    message_card = true,
    playing_card = true,
    delay = true,
    volume = true,
    pitch = true,
    no_juice = true,
    instant = true,
    silent = true,
    remove_default_message = true,
    func = true,
}

local base_calculate_individual_effect = SMODS.calculate_individual_effect

function SMODS.calculate_individual_effect(effect, scored_card, key, amount, from_edition)
    local ret = base_calculate_individual_effect(effect, scored_card, key, amount, from_edition)
    if ret and not ignored_keys[key] and G.jokers and G.jokers.cards then
        for _, joker in ipairs(G.jokers.cards) do
            if joker ~= scored_card and joker.ability and joker.config.center.key == "j_stellarity_cukurukuk" then
                joker.ability.extra.chips = joker.ability.extra.chips + joker.ability.extra.chip_gain
            end
        end
    end
    return ret
end

-- Train Station on a Mountain --
local function random_tag(forced_key)
    local key = forced_key
    if not key then
        local pool, pool_key = get_current_pool("Tag")
        key = pseudorandom_element(pool, pseudoseed(pool_key))
        local tries = 1
        while key == "UNAVAILABLE" do
            tries = tries + 1
            key = pseudorandom_element(pool, pseudoseed(pool_key .. "_resample" .. tries))
        end
    end
    local tag = Tag(key)
    if key == "tag_orbital" then
        local hands = {}
        for _, name in ipairs(G.handlist) do
            local visible
            if SMODS.is_poker_hand_visible then
                visible = SMODS.is_poker_hand_visible(name)
            else
                visible = G.GAME.hands[name].visible
            end
            if visible then
                hands[#hands + 1] = name
            end
        end
        tag.ability.orbital_hand = pseudorandom_element(hands, pseudoseed("stellarity_orbital"))
    end
    add_tag(tag)
    play_sound("generic1", 0.9 + math.random() * 0.1, 0.8)
    play_sound("holo1", 1.2 + math.random() * 0.1, 0.4)
end

Stellarity.random_tag = random_tag

SMODS.Joker({
    key = "train_station",
    loc_txt = {
        name = "Train Station on a Mountain",
        text = {
            "{C:green}#1# in #2#{} chance for each",
            "scoring {C:attention}Wild Card{}",
            "to create a random {C:attention}Tag{}",
        },
    },
    atlas = "Jokers",
    pos = { x = 1, y = 0 },
    rarity = 1,
    cost = 4,
    blueprint_compat = true,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { odds = 2 } },
    stellarity_value_keys = {},
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_wild
        local num, den = G.GAME and G.GAME.probabilities.normal or 1, card.ability.extra.odds
        if SMODS.get_probability_vars then
            num, den = SMODS.get_probability_vars(card, 1, den, "stellarity_train_station")
        end
        return { vars = { num, den } }
    end,
    calculate = function(self, card, context)
        if
            context.individual
            and context.cardarea == G.play
            and SMODS.has_enhancement(context.other_card, "m_wild")
        then
            local success
            if SMODS.pseudorandom_probability then
                success = SMODS.pseudorandom_probability(card, "stellarity_train_station", 1, card.ability.extra.odds)
            else
                success = pseudorandom("stellarity_train_station")
                    < G.GAME.probabilities.normal / card.ability.extra.odds
            end
            if success then
                return {
                    message = "+Tag",
                    colour = G.C.GREEN,
                    message_card = context.blueprint_card or card,
                    func = function()
                        G.E_MANAGER:add_event(Event({
                            func = function()
                                random_tag()
                                return true
                            end,
                        }))
                    end,
                }
            end
        end
    end,
})

-- Cloud Skipper --
SMODS.Joker({
    key = "cloud_skipper",
    loc_txt = {
        name = "Cloud Skipper",
        text = {
            "Gains {C:chips}+#1#{} Chips per meter flown",
            "Drag {C:attention}Fuel{} here, then use {C:blue}Flight{}",
            "{C:inactive}(Currently {C:chips}+#2#{C:inactive} Chips)",
        },
    },
    atlas = "JokersWide",
    pos = { x = 0, y = 1 },
    display_size = { w = 105, h = 95 },
    rarity = 3,
    cost = 8,
    blueprint_compat = true,
    eternal_compat = true,
    perishable_compat = false,
    config = {
        extra = { per_meter = 2, chips = 0, meters = 0, last = 0, burn = 0, flying = false, report = 0, creative = 0 },
    },
    stellarity_value_keys = { "per_meter", "chips" },
    loc_vars = function(self, info_queue, card)
        return { vars = { card.ability.extra.per_meter, card.ability.extra.chips } }
    end,
    calculate = function(self, card, context)
        local extra = card.ability.extra
        if context.joker_main and extra.chips > 0 then
            return { chips = extra.chips }
        end
        if
            context.end_of_round
            and context.cardarea == G.jokers
            and not context.individual
            and not context.repetition
            and not context.blueprint
            and extra.flying
        then
            extra.chips = extra.chips + extra.meters * extra.per_meter
            extra.report = extra.meters
            extra.last = extra.meters
            extra.meters = 0
            extra.burn = 0
            extra.flying = false
            return { message = "Docked!", colour = G.C.GREEN }
        end
    end,
    update = function(self, card, dt)
        local extra = card.ability and card.ability.extra
        if not extra or not G.jokers or card.area ~= G.jokers then
            return
        end
        Stellarity.flight.ensure(extra)
        if extra.flying and not card.debuff and Stellarity.flight.has_fuel(extra) and Stellarity.flight.in_round() then
            extra.burn = extra.burn + (G.real_dt or dt)
            while extra.burn >= Stellarity.flight.seconds_per_meter() and Stellarity.flight.has_fuel(extra) do
                extra.burn = extra.burn - Stellarity.flight.seconds_per_meter()
                extra.meters = extra.meters + 1
                if not Stellarity.flight.creative_active(extra) then
                    extra.coals[1] = extra.coals[1] - 1
                    if extra.coals[1] <= 0 then
                        table.remove(extra.coals, 1)
                    end
                end
                card:juice_up(0.08, 0.08)
            end
            if not Stellarity.flight.has_fuel(extra) then
                extra.burn = 0
                card_eval_status_text(card, "extra", nil, nil, nil, { message = "Out of fuel!", colour = G.C.RED })
            end
        end
        if card.stellarity_view then
            Stellarity.flight.refresh(card)
        end
        if extra.report > 0 and G.STATE == G.STATES.ROUND_EVAL then
            Stellarity.flight.show_report(card, extra.report, extra.per_meter)
            extra.report = 0
        end
    end,
})

SMODS.Font({
    key = "blackclover",
    path = "BlackCloverFont.otf",
    render_scale = 200,
    TEXT_HEIGHT_SCALE = 0.9,
    TEXT_OFFSET = { x = 0, y = 0 },
    FONTSCALE = 0.1,
    squish = 1,
    DESCSCALE = 1,
})

local function asta_font()
    return SMODS.Fonts and SMODS.Fonts["stellarity_blackclover"]
end

local base_dynatext_init = DynaText.init
function DynaText:init(config)
    if config and not config.font then
        local name = type(config.string) == "table" and config.string[1] or config.string
        local font = asta_font()
        if name == "Asta" and font and font.FONT then
            config.font = font
        end
    end
    return base_dynatext_init(self, config)
end

local function is_club(card)
    return card:is_suit("Clubs", true)
end

local function destroy_cards(cards)
    if SMODS.destroy_cards then
        SMODS.destroy_cards(cards)
        return
    end
    for _, card in ipairs(cards) do
        card:start_dissolve(nil, true)
    end
    SMODS.calculate_context({ remove_playing_cards = true, removed = cards })
end

-- Asta --
SMODS.Joker({
    key = "asta",
    loc_txt = {
        name = "Asta",
        text = {
            "Scored {C:clubs}Club{} cards permanently",
            "gain {C:mult}+#1#{} Mult",
            "Gains {C:mult}+#2#{} for every {C:attention}non-Club{}",
            "card destroyed",
            "Destroys {C:attention}non-Club{} cards held in",
            "hand at end of round",
        },
    },
    atlas = "Jokers",
    pos = { x = 2, y = 0 },
    rarity = 3,
    cost = 8,
    blueprint_compat = false,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { mult_gain = 1, increase = 0.5 } },
    stellarity_value_keys = { "mult_gain", "increase" },
    loc_vars = function(self, info_queue, card)
        return {
            vars = {
                string.format("%g", card.ability.extra.mult_gain),
                string.format("%g", card.ability.extra.increase),
            },
        }
    end,
    calculate = function(self, card, context)
        if
            context.individual
            and context.cardarea == G.play
            and not context.blueprint
            and is_club(context.other_card)
        then
            context.other_card.ability.perma_mult = (context.other_card.ability.perma_mult or 0)
                + card.ability.extra.mult_gain
            return {
                extra = { message = localize("k_upgrade_ex"), colour = G.C.MULT },
                colour = G.C.MULT,
            }
        end
        if context.remove_playing_cards and not context.blueprint then
            local count = 0
            for _, removed in ipairs(context.removed) do
                if not is_club(removed) then
                    count = count + 1
                end
            end
            if count > 0 then
                card.ability.extra.mult_gain = card.ability.extra.mult_gain + card.ability.extra.increase * count
                return {
                    message = "+" .. string.format("%g", card.ability.extra.increase * count) .. " Mult",
                    colour = G.C.MULT,
                }
            end
        end
        if
            context.end_of_round
            and context.cardarea == G.jokers
            and not context.individual
            and not context.repetition
            and not context.blueprint
        then
            local doomed = {}
            for _, held in ipairs(G.hand.cards) do
                if not is_club(held) then
                    doomed[#doomed + 1] = held
                end
            end
            if #doomed > 0 then
                destroy_cards(doomed)
            end
        end
    end,
})

-- GTX 1080Ti --
local function current_fps(extra)
    return math.min(love.timer.getFPS(), extra.max_fps)
end

SMODS.Joker({
    key = "gtx_1080ti",
    loc_txt = {
        name = "GTX 1080Ti",
        text = {
            "{C:chips}+#1#{} Chips and {C:mult}+#2#{} Mult",
            "per current {C:attention}FPS{} (up to {C:attention}#3#{})",
            "{C:inactive}(Currently {C:chips}+#4#{C:inactive} Chips and {C:mult}+#5#{C:inactive} Mult)",
        },
    },
    atlas = "Jokers",
    pos = { x = 3, y = 0 },
    rarity = 3,
    cost = 8,
    blueprint_compat = true,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { chips_per_fps = 1, mult_per_fps = 0.1, max_fps = 240 } },
    stellarity_value_keys = { "chips_per_fps", "mult_per_fps" },
    loc_vars = function(self, info_queue, card)
        local extra = card.ability.extra
        local fps = current_fps(extra)
        return {
            vars = {
                string.format("%g", extra.chips_per_fps),
                string.format("%g", extra.mult_per_fps),
                extra.max_fps,
                string.format("%g", fps * extra.chips_per_fps),
                string.format("%g", fps * extra.mult_per_fps),
            },
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            local extra = card.ability.extra
            local fps = current_fps(extra)
            return {
                chips = fps * extra.chips_per_fps,
                mult = fps * extra.mult_per_fps,
            }
        end
    end,
})

-- Dr.Doom --
local DOOM_ABILITIES = { "mult", "chips", "money" }
local DOOM_FALLBACK_SUITS = { "Spades", "Hearts", "Clubs", "Diamonds" }

local function doom_suit_list()
    local list = {}
    local buffer = SMODS and SMODS.Suit and SMODS.Suit.obj_buffer
    if buffer then
        for _, key in ipairs(buffer) do
            if not (SMODS.Suits[key] and SMODS.Suits[key].hidden) then
                list[#list + 1] = key
            end
        end
    end
    if #list == 0 then
        list = DOOM_FALLBACK_SUITS
    end
    return list
end

local function doom_pick(list, old, seed)
    if #list <= 1 then
        return list[1]
    end
    local choices = {}
    for _, v in ipairs(list) do
        if v ~= old then
            choices[#choices + 1] = v
        end
    end
    if #choices == 0 then
        choices = list
    end
    return (pseudorandom_element(choices, pseudoseed(seed)))
end

Stellarity.doom_roll = function()
    if not G.GAME then
        return
    end
    local old = G.GAME.stellarity_doom
    local round = G.GAME.round or 0
    G.GAME.stellarity_doom = {
        round = round,
        suit = doom_pick(doom_suit_list(), old and old.suit, "stellarity_doom_suit" .. round),
        ability = doom_pick(DOOM_ABILITIES, old and old.ability, "stellarity_doom_ability" .. round),
    }
    return G.GAME.stellarity_doom
end

local function doom_state()
    if not G.GAME then
        return nil
    end
    local st = G.GAME.stellarity_doom
    if not st or st.round ~= (G.GAME.round or 0) then
        local ok, result = pcall(Stellarity.doom_roll)
        if not ok then
            return st
        end
        return result
    end
    return st
end

local function doom_multiply_money(rate)
    local pending = G.GAME.stellarity_doom_pending or 0
    local base = G.GAME.dollars + pending
    if base <= 0 then
        return
    end
    local gain = math.floor(base * rate + 0.5) - base
    if gain <= 0 then
        return
    end
    G.GAME.stellarity_doom_pending = pending + gain
    ease_dollars(gain)
    G.E_MANAGER:add_event(Event({
        trigger = "immediate",
        func = function()
            G.GAME.stellarity_doom_pending = math.max(0, (G.GAME.stellarity_doom_pending or 0) - gain)
            return true
        end,
    }))
end

SMODS.Joker({
    key = "dr_doom",
    loc_txt = {
        name = "Dr.Doom",
        text = {
            "Scored {V:1}#1#{} cards trigger",
            "{V:2}#2#{}",
            "{C:inactive}Suit and effect change every round",
        },
    },
    atlas = "Jokers",
    pos = { x = 4, y = 0 },
    rarity = 3,
    cost = 8,
    blueprint_compat = false,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { mult = 2, chips = 2, money_x = 1.5 } },
    stellarity_value_keys = { "mult", "chips" },
    loc_vars = function(self, info_queue, card)
        local extra = card.ability.extra
        local st = doom_state()
        if not st then
            return { vars = { "???", "???", colours = { G.C.UI.TEXT_INACTIVE, G.C.UI.TEXT_INACTIVE } } }
        end
        local text, colour
        if st.ability == "mult" then
            text, colour = "+" .. string.format("%g", extra.mult) .. " Mult permanently", G.C.MULT
        elseif st.ability == "chips" then
            text, colour = "+" .. string.format("%g", extra.chips) .. " Chips permanently", G.C.CHIPS
        else
            text, colour = "Your $ is multiplied by X" .. string.format("%g", extra.money_x), G.C.MONEY
        end
        return {
            vars = {
                localize(st.suit, "suits_singular"),
                text,
                colours = { G.C.SUITS[st.suit] or G.C.FILTER, colour },
            },
        }
    end,
    calculate = function(self, card, context)
        if not (context.individual and context.cardarea == G.play and not context.blueprint) then
            return
        end
        local other = context.other_card
        local st = doom_state()
        if not (other and st and other:is_suit(st.suit)) then
            return
        end
        local extra = card.ability.extra
        if st.ability == "mult" then
            other.ability.perma_mult = (other.ability.perma_mult or 0) + extra.mult
            return {
                message = "+" .. string.format("%g", extra.mult) .. " Mult",
                colour = G.C.MULT,
                message_card = other,
            }
        elseif st.ability == "chips" then
            other.ability.perma_bonus = (other.ability.perma_bonus or 0) + extra.chips
            return {
                message = "+" .. string.format("%g", extra.chips) .. " Chips",
                colour = G.C.CHIPS,
                message_card = other,
            }
        end
        return {
            message = "X" .. string.format("%g", extra.money_x) .. "$",
            colour = G.C.GREEN,
            message_card = other,
            func = function()
                doom_multiply_money(extra.money_x)
            end,
        }
    end,
})

-- Medusa --
SMODS.Joker({
    key = "medusa",
    loc_txt = {
        name = "Medusa",
        text = {
            "{C:green}#1# in #2#{} chance to turn all",
            "{C:attention}scoring cards{} into {C:attention}Stone Cards{}",
            "before scoring",
        },
    },
    atlas = "Jokers",
    pos = { x = 7, y = 0 },
    rarity = 2,
    cost = 6,
    blueprint_compat = false,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { odds = 5 } },
    stellarity_value_keys = {},
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
        local num, den = G.GAME and G.GAME.probabilities.normal or 1, card.ability.extra.odds
        if SMODS.get_probability_vars then
            num, den = SMODS.get_probability_vars(card, 1, den, "stellarity_medusa")
        end
        return { vars = { num, den } }
    end,
    calculate = function(self, card, context)
        if context.before and not context.blueprint and context.scoring_hand then
            local success
            if SMODS.pseudorandom_probability then
                success = SMODS.pseudorandom_probability(card, "stellarity_medusa", 1, card.ability.extra.odds)
            else
                success = pseudorandom("stellarity_medusa") < G.GAME.probabilities.normal / card.ability.extra.odds
            end
            if success then
                local stone = G.P_CENTERS.m_stone
                local changed = {}
                for _, c in ipairs(context.scoring_hand) do
                    if c.config.center ~= stone then
                        c:set_ability(stone)
                        changed[#changed + 1] = c
                    end
                end
                if #changed > 0 then
                    G.E_MANAGER:add_event(Event({
                        func = function()
                            card:juice_up(0.5, 0.4)
                            for _, c in ipairs(changed) do
                                c:juice_up(0.3, 0.3)
                            end
                            play_sound("tarot2", 0.6, 0.7)
                            card_eval_status_text(
                                card,
                                "extra",
                                nil,
                                nil,
                                nil,
                                { message = "Petrified!", colour = G.C.GREEN }
                            )
                            return true
                        end,
                    }))
                end
            end
        end
    end,
})

-- Dappled Forest --
SMODS.Joker({
    key = "dappled_forest",
    loc_txt = {
        name = "Dappled Forest",
        text = {
            "{C:mult}+#1#{} Mult and {C:chips}+#2#{} Chips",
            "Click a falling leaf to catch it:",
            "{C:mult}+#3#{} Mult and {C:chips}+#4#{} Chips",
            "{s:0.8,C:inactive}Resets when {s:0.8,C:attention}Ante{s:0.8,C:inactive} changes",
            "Sell this card to level up",
            "a random {C:attention}poker hand{} by {C:attention}1{}",
        },
    },
    atlas = "Jokers",
    pos = { x = 6, y = 0 },
    rarity = 2,
    cost = 6,
    discovered = true,
    blueprint_compat = true,
    eternal_compat = false,
    perishable_compat = true,
    config = { extra = { base_mult = 1, base_chips = 1, mult = 1, chips = 1, mult_gain = 0.10, chip_gain = 0.10 } },
    stellarity_value_keys = { "base_mult", "base_chips", "mult", "chips", "mult_gain", "chip_gain" },
    loc_vars = function(self, info_queue, card)
        local e = card.ability.extra
        return {
            vars = {
                string.format("%.2f", e.mult),
                string.format("%.2f", e.chips),
                string.format("%.2f", e.mult_gain),
                string.format("%.2f", e.chip_gain),
            },
        }
    end,
    calculate = function(self, card, context)
        if context.joker_main then
            return { mult = card.ability.extra.mult, chips = card.ability.extra.chips }
        end
        if context.selling_self and not context.blueprint then
            local hands = {}
            for _, name in ipairs(G.handlist) do
                local visible
                if SMODS.is_poker_hand_visible then
                    visible = SMODS.is_poker_hand_visible(name)
                else
                    visible = G.GAME.hands[name].visible
                end
                if visible then
                    hands[#hands + 1] = name
                end
            end
            local hand = pseudorandom_element(hands, pseudoseed("stellarity_dappled_forest"))
            if hand then
                level_up_hand(card, hand, false, 1)
            end
        end
    end,
})

-- Femme Soule --
SMODS.Joker({
    key = "femme_soule",
    loc_txt = {
        name = "Femme Soule",
        text = {
            "Each round, sip {C:attention}1 of 3{} mystery drinks",
            "{C:green}Buff{}: {C:tarot}Tarot{}, {C:spectral}Spectral{} or a scoring boost",
            "{C:red}Reflux{}: lose Hand Size, Money,",
            "a Joker's power, or get {C:red}Nausea{}",
            "{s:0.85,C:inactive}The more you drink, the dizzier you get",
            "{s:0.85,C:inactive}5 good sips in a row sobers you up",
            "Drunk level: {C:attention}#1#{} ({C:attention}#2#{})",
            "Current buff/reflux: {V:1}#3#{}",
        },
    },
    atlas = "Jokers",
    pos = { x = 5, y = 0 },
    rarity = 4,
    cost = 20,
    discovered = true,
    blueprint_compat = true,
    eternal_compat = true,
    perishable_compat = false,
    config = {
        extra = {
            nausea = 0,
            drinks = 0,
            streak = 0,
            form = 1,
            buff_kind = "",
            buff_val = 0,
            cur_text = "",
            cur_good = false,
            hs = 0,
            deb_id = 0,
            nausea_round = false,
        },
    },
    stellarity_value_keys = {},
    loc_vars = function(self, info_queue, card)
        return Stellarity.drink.loc_vars(card)
    end,
    calculate = function(self, card, context)
        local e = card.ability.extra
        if context.setting_blind and not context.blueprint then
            Stellarity.drink.start(card)
        end
        if context.joker_main then
            if e.buff_kind == "mult" then
                return { mult = e.buff_val }
            end
            if e.buff_kind == "chips" then
                return { chips = e.buff_val }
            end
            if e.buff_kind == "xmult" then
                return { xmult = e.buff_val }
            end
            if e.buff_kind == "xchips" then
                return { xchips = e.buff_val }
            end
        end
        if
            context.end_of_round
            and context.cardarea == G.jokers
            and not context.individual
            and not context.repetition
            and not context.blueprint
        then
            Stellarity.drink.expire(card)
        end
    end,
    remove_from_deck = function(self, card, from_debuff)
        if not from_debuff then
            Stellarity.drink.expire(card)
        end
    end,
    update = function(self, card, dt)
        if Stellarity.drink and Stellarity.drink.update_sprite then
            Stellarity.drink.update_sprite(card)
        end
    end,
})
