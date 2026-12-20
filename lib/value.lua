-- Value --

Stellarity = Stellarity or {}

local SKIP = {
    odds = true,
    chance = true,
    prob = true,
    probability = true,
    rounds = true,
    round = true,
    require = true,
    requirement = true,
    threshold = true,
    count = true,
    hand_size = true,
    h_size = true,
    d_size = true,
    discards = true,
    hands = true,
}
local TOP_KEYS = { "mult", "x_mult", "t_mult", "t_chips", "p_dollars" }

local function scale(tbl, key, factor)
    local v = tbl[key]
    if type(v) ~= "number" or v == 0 or SKIP[key] then
        return false
    end
    if key == "x_mult" and v == 1 then
        return false
    end
    local new = v * factor
    if key == "x_mult" and factor < 1 and new < 1 then
        new = 1
    end
    tbl[key] = new
    return true
end

Stellarity.double_value = function(card, factor)
    factor = factor or 2
    local ability = card and card.ability
    local center = card and card.config and card.config.center
    if not ability or not center then
        return false
    end
    local changed = false
    local keys = center.stellarity_value_keys
    local extra = ability.extra
    if keys then
        for _, key in ipairs(keys) do
            if type(extra) == "table" and scale(extra, key, factor) then
                changed = true
            end
        end
    else
        for _, key in ipairs(TOP_KEYS) do
            if scale(ability, key, factor) then
                changed = true
            end
        end
        if type(extra) == "number" then
            if extra ~= 0 then
                ability.extra = extra * factor
                changed = true
            end
        elseif type(extra) == "table" then
            for key in pairs(extra) do
                if scale(extra, key, factor) then
                    changed = true
                end
            end
        end
    end
    if changed then
        ability.stellarity_value_mult = (ability.stellarity_value_mult or 1) * factor
    end
    return changed
end

Stellarity.double_all_jokers = function(factor)
    factor = factor or 2
    if not (G.jokers and G.jokers.cards) then
        return 0
    end
    local changed = 0
    for _, joker in ipairs(G.jokers.cards) do
        if Stellarity.double_value(joker, factor) then
            changed = changed + 1
            local order = changed
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.25,
                func = function()
                    if joker and not joker.REMOVED then
                        card_eval_status_text(
                            joker,
                            "extra",
                            nil,
                            nil,
                            nil,
                            { message = "X" .. factor .. " Value!", colour = G.C.FILTER }
                        )
                        joker:juice_up(0.7, 0.5)
                        play_sound("multhit2", 0.9 + order * 0.05, 0.7)
                    end
                    return true
                end,
            }))
        end
    end
    return changed
end

local SWORD_KEY = "c_stellarity_stellar_greatsword"

local function has_sword()
    if not (G.stellarity_items and G.stellarity_items.cards) then
        return false
    end
    for _, card in ipairs(G.stellarity_items.cards) do
        if card.config and card.config.center and card.config.center.key == SWORD_KEY then
            return true
        end
    end
    return false
end
Stellarity.has_sword = has_sword

Stellarity.sync_sword = function()
    if not (G.jokers and G.jokers.cards and G.stellarity_items) then
        return
    end
    local on = has_sword()
    for _, joker in ipairs(G.jokers.cards) do
        local ability = joker.ability
        if ability then
            if on and not ability.stellarity_sword then
                ability.stellarity_sword = true
                ability.stellarity_sword_changed = Stellarity.double_value(joker, 2)
                if ability.stellarity_sword_changed then
                    local ref = joker
                    G.E_MANAGER:add_event(Event({
                        trigger = "after",
                        delay = 0.15,
                        func = function()
                            if ref and not ref.REMOVED then
                                card_eval_status_text(
                                    ref,
                                    "extra",
                                    nil,
                                    nil,
                                    nil,
                                    { message = "X2 Value!", colour = G.C.FILTER }
                                )
                                ref:juice_up(0.6, 0.4)
                            end
                            return true
                        end,
                    }))
                end
            elseif not on and ability.stellarity_sword then
                if ability.stellarity_sword_changed then
                    Stellarity.double_value(joker, 0.5)
                end
                ability.stellarity_sword, ability.stellarity_sword_changed = nil, nil
            end
        end
    end
end

local base_update = Game.update
function Game:update(dt)
    base_update(self, dt)
    if G.STAGE == G.STAGES.RUN then
        pcall(Stellarity.sync_sword)
    end
end
