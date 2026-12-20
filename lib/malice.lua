-- The Power of Malice --
Stellarity = Stellarity or {}

local MALICE_KEY = "c_stellarity_power_of_malice"
local BURNING_KEY = "e_stellarity_burning"
local BURNING_XMULT = 6
local LIFETIME_ANTES = 1
local PINK = HEX("FF5CD0")

SMODS.Gradient({
    key = "malice",
    colours = { HEX("FF5CD0"), HEX("FF8DE2"), HEX("FF5CD0") },
    cycle = 2,
})

SMODS.Shader({ key = "burning", path = "burning.fs" })

SMODS.Atlas({ key = "MalicePop", path = "MalicePop.png", px = 88, py = 44 })

SMODS.Edition({
    key = "burning",
    shader = "burning",
    config = {},
    weight = 0,
    in_shop = false,
    extra_cost = 0,
    discovered = true,
    unlocked = true,
    badge_colour = HEX("D4145A"),
    loc_txt = {
        name = "Burning",
        label = "Burning",
        text = { "{X:mult,C:white}X" .. BURNING_XMULT .. "{} Mult when scored" },
    },
})

local function owned()
    return Stellarity.owned_item and Stellarity.owned_item(MALICE_KEY)
end

local function is_burning(card)
    local edition = card and card.edition
    return edition and (edition.key == BURNING_KEY or edition.stellarity_burning) and true or false
end
Stellarity.is_burning = is_burning

Stellarity.malice_active = function()
    return G.GAME and owned() and true or false
end

-- Scoring --
Stellarity.add_calc(function(context)
    if context.before and context.scoring_hand and owned() then
        local list = {}
        for _, card in ipairs(context.scoring_hand) do
            if not is_burning(card) then
                list[#list + 1] = card
            end
        end
        if #list == 0 then
            return
        end
        local target = pseudorandom_element(list, pseudoseed("stellarity_malice"))
        target:set_edition({ stellarity_burning = true }, true)
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.15,
            func = function()
                if not target.REMOVED then
                    target:juice_up(0.6, 0.4)
                end
                return true
            end,
        }))
        return { message = "Malice!", colour = PINK, card = owned() }
    end

    local other = context.other_card
    if context.individual and context.cardarea == G.play and other and is_burning(other) and not other.debuff then
        return { x_mult = BURNING_XMULT, card = other }
    end

    if context.destroy_card and context.cardarea == G.play and owned() and not is_burning(context.destroy_card) then
        context.destroy_card.stellarity_malice_shatter = true
        return { remove = true }
    end
end)

if SMODS and SMODS.shatters then
    local base_shatters = SMODS.shatters
    function SMODS.shatters(card, ...)
        if card and card.stellarity_malice_shatter then
            return true
        end
        return base_shatters(card, ...)
    end
end

-- Lifetime --
local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if G.STAGE ~= G.STAGES.RUN or not (G.GAME and G.stellarity_items) then
        return
    end
    local ante = G.GAME.round_resets and G.GAME.round_resets.ante
    if not ante then
        return
    end
    for _, card in ipairs(G.stellarity_items.cards) do
        if card.config.center.key == MALICE_KEY and not card.REMOVED and not card.stellarity_fading then
            local extra = card.ability.extra
            if not extra.malice_ante then
                extra.malice_ante = ante
            elseif
                ante >= extra.malice_ante + LIFETIME_ANTES
                and (G.STATE == G.STATES.SHOP or G.STATE == G.STATES.BLIND_SELECT or G.STATE == G.STATES.SELECTING_HAND)
            then
                card.stellarity_fading = true
                card_eval_status_text(card, "extra", nil, nil, nil, { message = "Malice faded", colour = PINK })
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.6,
                    func = function()
                        if not card.REMOVED then
                            card:start_dissolve()
                        end
                        return true
                    end,
                }))
            end
        end
    end
end
