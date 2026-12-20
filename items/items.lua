do
    -- Atlases --
    SMODS.Atlas({ key = "Items", path = "Items.png", px = 34, py = 34 })
    SMODS.Atlas({ key = "ItemAnimations", path = "item_animations.png", px = 61, py = 61 })

    Stellarity = Stellarity or {}
    Stellarity.ANIM_COLS = 13

    local MAX_STACK = 64
    local SLOTS = 5
    local COL_W = 0.8
    local BELT_SLOT_KEY = "c_stellarity_bruteskin_belt"
    local BELT_SLOT_BONUS = 5
    local ITEM_SIZE = 24
    local SHOW_SIZE = 60

    Stellarity = Stellarity or {}

    -- Item category --
    SMODS.ConsumableType({
        key = "StellarityItem",
        primary_colour = HEX("8A6B4A"),
        secondary_colour = HEX("6E5238"),
        collection_rows = { 4, 4 },
        shop_rate = 0,
        default = "c_stellarity_coal",
        loc_txt = {
            name = "Item",
            collection = "Items",
            undiscovered = { name = "Unknown Item", text = { "Find this item", "in a run" } },
        },
    })

    SMODS.Gradient({
        key = "stellar",
        colours = { HEX("8E3FD6"), HEX("5A2FA8"), HEX("1B2A78"), HEX("5A2FA8") },
        cycle = 6,
    })

    SMODS.Gradient({
        key = "suspicious",
        colours = { HEX("FF8EB6"), HEX("C3AAE4"), HEX("9BAAE4"), HEX("BBFFF9"), HEX("9BAAE4"), HEX("C3AAE4") },
        cycle = 5,
    })

    -- Fuel list --
    Stellarity.ITEMS = {
        {
            id = "coal",
            name = "Coal",
            pos = 0,
            min = 1,
            max = 5,
            price = 3,
            range = "1-5 m",
            text = { "{C:attention}Fuel{}", "Range: {C:attention}1-5{} meters" },
        },
        {
            id = "lava_bucket",
            name = "Lava Bucket",
            pos = 2,
            min = 3,
            max = 10,
            price = 6,
            range = "3-10 m",
            text = { "{C:attention}Fuel{}", "Range: {C:attention}3-10{} meters" },
        },
        {
            id = "blaze_cake",
            name = "Blaze Cake",
            pos = 3,
            min = 8,
            max = 20,
            price = 10,
            range = "8-20 m",
            text = { "{C:attention}Fuel{}", "Range: {C:attention}8-20{} meters" },
        },
        {
            id = "creative_blaze_cake",
            name = "Creative Blaze Cake",
            pos = 4,
            creative = true,
            price = 25,
            range = "1 Ante",
            text = { "{C:attention}Fuel{}", "Lasts {C:attention}1 Ante{}", "Other Fuel is not used up" },
        },
    }
    Stellarity.ITEM_BY_KEY = {}
    for _, item in ipairs(Stellarity.ITEMS) do
        item.key = "c_stellarity_" .. item.id
        Stellarity.ITEM_BY_KEY[item.key] = item
    end

    Stellarity.SPECIAL_ITEMS = {
        {
            id = "stellar_greatsword",
            name = "Stellar Greatsword",
            price = 50,
            atlas = "ItemAnimations",
            col = 0,
            frames = 7,
            fps = 12.5,
            text = { "{X:stellarity_stellar,C:white}X2{} value all Jokers" },
            passive = true,
        },
        {
            id = "suspicious_potion",
            name = "Suspicious Potion",
            price = 7,
            pos = 6,
            text = { "{C:stellarity_suspicious}Random effect{} on use", "{C:attention}1{} use only" },
            effect_names = true,
            can_use = function(card)
                return Stellarity.potion_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.potion_use(card)
            end,
        },
        {
            id = "belt",
            name = "Belt",
            price = 12,
            passive = true,
            atlas = "ItemAnimations",
            col = 1,
            frames = 9,
            fps = 10,
            text = { "{C:dark_edition}+3{} Joker slots" },
        },
        {
            id = "jellyfish_necklace",
            name = "Jellyfish Necklace",
            price = 10,
            passive = true,
            atlas = "ItemAnimations",
            col = 2,
            frames = 6,
            fps = 10,
            text = {
                "Gains {C:chips}+2{} Chips every time",
                "Chips are triggered",
                "Resets at end of {C:attention}Ante{}",
                "{C:inactive}(Currently {C:chips}+#1#{C:inactive} Chips)",
            },
            vars = function(card)
                return { card.ability.extra.jelly_chips or 0 }
            end,
        },
        {
            id = "reflection_necklace",
            name = "Reflection Necklace",
            price = 10,
            passive = true,
            atlas = "ItemAnimations",
            col = 3,
            frames = 14,
            fps = 10,
            text = { "{X:chips,C:white}X3{} Chips when", "playing a {C:attention}Two Pair{}" },
        },
        {
            id = "voidstone_ring",
            name = "Voidstone Ring",
            price = 9,
            passive = true,
            pos = 14,
            text = {
                "{C:attention}First discard{} each round is",
                "swallowed by the void:",
                "discarded cards are {C:red}destroyed{}",
                "and give {C:money}$2{} each",
            },
        },
        {
            id = "watchers_ring",
            name = "Watcher's Ring",
            price = 10,
            passive = true,
            shop_var = "?",
            pos = 15,
            text = {
                "The eye locks onto a random",
                "{C:attention}rank{} each round. Scoring cards",
                "of that rank give {C:chips}+25{} Chips",
                "and {C:mult}+3{} Mult",
                "{C:inactive}(Watching: {C:attention}#1#{C:inactive})",
            },
            vars = function(card)
                return { Stellarity.watched_rank(card) }
            end,
        },
        {
            id = "emberheart_ring",
            name = "Emberheart Ring",
            price = 10,
            passive = true,
            pos = 16,
            text = { "Retrigger all scoring cards", "in the {C:attention}final hand{} of the round" },
        },
        {
            id = "bloodpact_gauntlet",
            name = "Bloodpact Gauntlet",
            price = 14,
            passive = true,
            pos = 17,
            text = { "{C:red}-1{} Hand each round", "{X:mult,C:white}X1.5{} Mult" },
        },
        {
            id = "permafrost_gauntlet",
            name = "Permafrost Gauntlet",
            price = 12,
            passive = true,
            pos = 18,
            info = "m_stellarity_freeze",
            text = { "Retrigger all {C:chips}Freeze{} cards", "{C:attention}held in hand{}" },
        },
        {
            id = "pyre_gauntlet",
            name = "Pyre Gauntlet",
            price = 12,
            passive = true,
            pos = 19,
            text = {
                "First hand of each round:",
                "first scoring card is {C:red}burned{},",
                "adding its value as {C:mult}Mult{}",
            },
        },
        {
            id = "golden_apple",
            name = "Golden Apple",
            price = 10,
            stackable = true,
            pos = 8,
            text = {
                "{C:blue}+1{} Hand and {C:red}+1{} Discard",
                "{C:chips}+100{} Chips and {C:mult}+100{} Mult",
                "{C:inactive}Lasts 1 round{}",
            },
            can_use = function(card)
                return Stellarity.golden_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.golden_use(card)
            end,
        },
        {
            id = "enchanted_golden_apple",
            name = "Enchanted Golden Apple",
            price = 25,
            stackable = true,
            pos = 9,
            text = {
                "{C:blue}+3{} Hands and {C:red}+3{} Discards",
                "{C:chips}+500{} Chips and {C:mult}+300{} Mult",
                "{C:inactive}Lasts 1 Ante{}",
            },
            can_use = function(card)
                return Stellarity.enchanted_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.enchanted_use(card)
            end,
        },
        {
            id = "moonlight_sword",
            name = "Moonlight Sword",
            price = 35,
            passive = true,
            pos = 10,
            text = {
                "Scoring cards become {C:spades}Spades{}",
                "Retrigger last scoring card",
                "{C:attention}5{} times if it is a {C:spades}Spade{}",
            },
        },
        {
            id = "heros_sword",
            name = "Hero's Sword",
            price = 30,
            passive = true,
            pos = 11,
            text = { "{C:attention}Disables{} Boss Blind ability", "Shop prices are {C:red}10%{} higher" },
        },
        {
            id = "void_balls",
            name = "Void Balls",
            price = 35,
            passive = true,
            atlas = "ItemAnimations",
            col = 4,
            frames = 14,
            fps = 10,
            text = {
                "{C:attention}Destroyed{} cards give their",
                "{C:chips}Chips{} to the void",
                "Gives all stored {C:chips}Chips{} when scoring",
                "{C:inactive}(Currently {C:chips}+#1#{C:inactive} Chips)",
            },
            vars = function(card)
                return { card.ability.extra.void_chips or 0 }
            end,
        },
        {
            id = "c_m_ult",
            name = "C(M)ult",
            price = 50,
            passive = true,
            atlas = "ItemAnimations",
            col = 5,
            frames = 8,
            fps = 10,
            text = {
                "Each owned {C:attention}Joker{} gives {X:mult,C:white}X1.5{} Mult",
                "Each owned {C:attention}Consumable{} gives {X:chips,C:white}X1.5{} Chips",
                "Each owned {C:attention}Item{} gives {C:chips}+15{} Chips and {C:mult}+15{} Mult",
            },
        },
        {
            id = "entangled_rings",
            name = "Entangled Rings",
            price = 12,
            passive = true,
            atlas = "ItemAnimations",
            col = 6,
            frames = 16,
            fps = 10,
            text = { "Scoring cards of the {C:attention}same rank{}", "are retriggered {C:attention}4{} times" },
        },
        {
            id = "siphon_necklace",
            name = "Siphon Necklace",
            price = 14,
            passive = true,
            pos = 12,
            text = {
                "Discarded cards pour half",
                "their {C:chips}Chips{} as {C:attention}permanent{}",
                "{C:chips}Chips{} into a random card",
                "{C:attention}held in hand{}",
            },
        },
        {
            id = "evergreen_ring",
            name = "Evergreen Ring",
            price = 16,
            passive = true,
            atlas = "ItemAnimations",
            col = 7,
            frames = 12,
            fps = 6.7,
            shop_var = "0.1-5",
            text = { "Adds {C:green}+#1#{} Probabilities" },
            vars = function(card)
                return { Stellarity.evergreen_bonus() }
            end,
        },
        {
            id = "music_disc",
            name = "Music Disc",
            price = 20,
            passive = true,
            pos = 13,
            badge = "Lena Raine - Pigstep",
            shop_var = "0",
            text = {
                "Gains {C:mult}+20{} Mult every time",
                "the song {C:attention}loops{} back to the start",
                "{C:inactive}(Currently {C:mult}+#1#{C:inactive} Mult)",
                "{s:0.8,C:inactive}Poor quality, for some reason",
            },
            vars = function(card)
                return { card.ability.extra.disc_mult or 0 }
            end,
        },
        {
            id = "suspicious_mushroom",
            name = "Suspicious Mushroom",
            price = 8,
            pos = 20,
            text = { "{C:attention}Level up{} a random", "poker hand by {C:attention}2{}", "{C:attention}1{} use only" },
            can_use = function(card)
                return Stellarity.mushroom_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.mushroom_use(card)
            end,
        },
        {
            id = "bruteskin_belt",
            name = "Bruteskin Belt",
            price = 60,
            passive = true,
            pos = 21,
            text = { "{C:dark_edition}+5{} Inventory slots" },
        },
        {
            id = "box_of_chocolate",
            name = "Box of Chocolate",
            price = 6,
            pos = 22,
            text = { "{C:red}+1{} Discard" },
            can_use = function(card)
                return Stellarity.chocolate_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.chocolate_use(card)
            end,
        },
        {
            id = "target_dice",
            name = "Target Dice",
            price = 35,
            passive = true,
            pos = 23,
            shop_var = "0",
            text = {
                "{C:green}Probabilities{} increase by the",
                "number of {C:red}discards{} left",
                "{C:inactive}(Currently {C:green}+#1#{C:inactive})",
            },
            vars = function(card)
                return { Stellarity.dice_bonus() }
            end,
        },
        {
            id = "permafrost_cube",
            name = "Permafrost Cube",
            price = 25,
            passive = true,
            pos = 24,
            info = "m_stellarity_freeze",
            text = {
                "Every time you play a hand,",
                "a random card {C:attention}held in hand{}",
                "becomes {C:chips}Freeze{}",
            },
        },
        {
            id = "rock_candy_ring",
            name = "Rock Candy Ring",
            price = 14,
            passive = true,
            pos = 25,
            text = { "Each scoring card gives a", "random {C:chips}2-50{} Chips" },
        },
        {
            id = "ring_of_chips",
            name = "Ring of Chips",
            price = 10,
            passive = true,
            pos = 26,
            shop_var = "0",
            text = {
                "Gains {C:chips}+2{} Chips every time",
                "a {C:attention}High Card{} is played",
                "{C:inactive}(Currently {C:chips}+#1#{C:inactive} Chips)",
            },
            vars = function(card)
                return { card.ability.extra.ring_chips or 0 }
            end,
        },
        {
            id = "gamblers_chain",
            name = "Gambler's Chain",
            price = 16,
            passive = true,
            pos = 27,
            shop_var = "1",
            text = {
                "{C:green}#1# in 5{} chance for scoring cards",
                "to turn their {C:chips}Chips{} into {C:money}${}",
                "instead of giving Chips",
            },
            vars = function(card)
                return { Stellarity.gambler_numerator() }
            end,
        },
        {
            id = "anklet_imprisoned",
            name = "Anklet of The Imprisoned",
            price = 12,
            passive = true,
            pos = 28,
            text = {
                "Every scoring card that triggers",
                "costs you {C:red}-$1{}",
                "End of round payout is {C:money}X3{}",
            },
        },
        {
            id = "bloodstones",
            name = "Bloodstones",
            price = 50,
            passive = true,
            shop_var = "1",
            atlas = "ItemAnimations",
            col = 8,
            frames = 8,
            fps = 10,
            text = {
                "{C:green}#1# in 2{} chance at the start of a round:",
                "all scoring {C:chips}Chips{}, {X:chips,C:white}XChips{} and {X:mult,C:white}XMult{}",
                "turn into {C:mult}+Mult{} of the same number",
            },
            vars = function(card)
                return { Stellarity.gambler_numerator() }
            end,
        },
        {
            id = "power_of_malice",
            name = "The Power of Malice",
            price = 50,
            passive = true,
            atlas = "ItemAnimations",
            col = 9,
            frames = 10,
            fps = 10,
            info = "e_stellarity_burning",
            text = {
                "Gains {C:stellarity_malice}Malice{} Powers",
                "{C:red}This item is too dangerous,{}",
                "{C:red}you can't keep it forever{}",
                "{s:0.8,C:inactive}Crumbles at the end of the Ante",
            },
        },
        {
            id = "totem_of_undying",
            name = "Totem of Undying",
            price = 50,
            stackable = true,
            pos = 29,
            big_title = "Prevents death",
            text = {
                "{C:attention}Prevents death{}",
                "If you run out of {C:blue}Hands{} and the",
                "score is not reached, you {C:attention}win{} the round",
                "{C:red}Consumed{} when it saves you",
            },
        },
        {
            id = "book_of_knowledge",
            name = "Book of Knowledge",
            price = 10,
            pos = 7,
            text = {
                "{C:attention}2{} selected cards",
                "gain permanent",
                "{X:chips,C:white}X2{} Chips",
                "{C:attention}1{} use only",
            },
            can_use = function(card)
                return Stellarity.book_can_use(card)
            end,
            on_use = function(card)
                return Stellarity.book_use(card)
            end,
        },
        {
            id = "blood_chalice",
            name = "Blood Chalice",
            price = 20,
            passive = true,
            atlas = "ItemAnimations",
            col = 10,
            frames = 10,
            fps = 10,
            text = {
                "{C:attention}Retrigger{} all {C:attention}Jokers{} that give",
                "{X:mult,C:white}XMult{} {C:attention}2{} times",
            },
        },
        {
            id = "echo_chamber",
            name = "Echo Chamber",
            price = 7,
            passive = true,
            shop_var = "1",
            atlas = "ItemAnimations",
            col = 11,
            frames = 41,
            fps = 20,
            text = {
                "{X:chips,C:white}+X0.5{} Chips per remaining {C:blue}Hand{}",
                "{C:inactive}(Currently {X:chips,C:white}X#1#{C:inactive} Chips)",
            },
            vars = function(card)
                return { string.format("%g", Stellarity.echo_value()) }
            end,
        },
        {
            id = "devils_eye",
            name = "Devil's Eye",
            price = 15,
            passive = true,
            atlas = "ItemAnimations",
            col = 12,
            frames = 40,
            fps = 10,
            text = {
                "{C:attention}All cards{} in the {C:attention}first discard{}",
                "each round gain permanent",
                "{X:mult,C:white}X1.1{} Mult",
            },
        },
    }
    Stellarity.SPECIAL_BY_KEY = {}
    for _, item in ipairs(Stellarity.SPECIAL_ITEMS) do
        item.key = "c_stellarity_" .. item.id
        Stellarity.SPECIAL_BY_KEY[item.key] = item
    end

    local function item_def(card)
        local center = card and card.config and card.config.center
        return center and (Stellarity.ITEM_BY_KEY[center.key] or Stellarity.SPECIAL_BY_KEY[center.key])
    end
    Stellarity.item_def = item_def

    local function open_stack(key)
        local special = Stellarity.SPECIAL_BY_KEY[key]
        if not (Stellarity.ITEM_BY_KEY[key] or (special and special.stackable)) then
            return
        end
        for _, card in ipairs(G.stellarity_items and G.stellarity_items.cards or {}) do
            if card.config.center.key == key and card.ability.extra.count < MAX_STACK then
                return card
            end
        end
    end

    Stellarity.item_slots = function()
        local total = SLOTS
        for _, card in ipairs(G.stellarity_items and G.stellarity_items.cards or {}) do
            if card.config.center.key == BELT_SLOT_KEY then
                total = total + BELT_SLOT_BONUS * (card.ability.extra.count or 1)
            end
        end
        return total
    end

    local function has_slot()
        return G.stellarity_items and #G.stellarity_items.cards < Stellarity.item_slots()
    end

    local function new_stack(key, count)
        local card =
            SMODS.create_card({ set = "StellarityItem", key = key, area = G.stellarity_items, no_edition = true })
        card.ability.extra.count = count
        card:add_to_deck()
        G.stellarity_items:emplace(card)
        return card
    end

    Stellarity.has_room = function(key)
        return (open_stack(key) or has_slot()) and true or false
    end

    Stellarity.add_item = function(key, count)
        if not G.stellarity_items then
            return false
        end
        count = count or 1
        for _ = 1, count do
            local stack = open_stack(key)
            if stack then
                stack.ability.extra.count = stack.ability.extra.count + 1
                stack:juice_up()
            elseif has_slot() then
                new_stack(key, 1)
            else
                return false
            end
        end
        return true
    end

    local function item_update(self, card)
        if G.stellarity_items and card.area == G.stellarity_items and not card.children.stellarity_count then
            card.children.stellarity_count = UIBox({
                definition = {
                    n = G.UIT.ROOT,
                    config = { colour = G.C.CLEAR },
                    nodes = {
                        {
                            n = G.UIT.T,
                            config = {
                                ref_table = card.ability.extra,
                                ref_value = "count",
                                scale = 0.28,
                                colour = G.C.WHITE,
                                shadow = true,
                            },
                        },
                    },
                },
                config = { align = "br", offset = { x = -0.02, y = -0.12 }, parent = card },
            })
        end
    end

    for _, item in ipairs(Stellarity.ITEMS) do
        SMODS.Consumable({
            key = item.id,
            set = "StellarityItem",
            atlas = "Items",
            pos = { x = item.pos, y = 0 },
            display_size = { w = SHOW_SIZE, h = SHOW_SIZE },
            cost = 0,
            discovered = true,
            unlocked = true,
            config = { extra = { count = 1 } },
            loc_txt = { name = item.name, text = item.text },
            can_use = function(self, card)
                return false
            end,
            use = function(self, card) end,
            update = item_update,
        })
    end

    local function animate_item(def, card)
        local sprite = card.children and card.children.center
        if not (sprite and sprite.set_sprite_pos) then
            return
        end
        local frame = math.floor(love.timer.getTime() * def.fps) % def.frames
        if card.stellarity_frame ~= frame then
            card.stellarity_frame = frame
            sprite:set_sprite_pos({ x = def.col or 0, y = frame })
        end
    end

    for _, item in ipairs(Stellarity.SPECIAL_ITEMS) do
        SMODS.Consumable({
            key = item.id,
            set = "StellarityItem",
            atlas = item.atlas or "Items",
            pos = { x = item.frames and (item.col or 0) or (item.pos or 0), y = 0 },
            display_size = { w = SHOW_SIZE, h = SHOW_SIZE },
            cost = item.price,
            discovered = true,
            unlocked = true,
            config = { extra = { count = 1 } },
            loc_txt = { name = item.name, text = item.text },
            set_badges = item.badge and function(self, card, badges)
                badges[#badges + 1] = create_badge(item.badge, HEX("6B2F35"), G.C.WHITE, 1.0)
            end or nil,
            generate_ui = item.big_title
                    and function(self, info_queue, card, desc_nodes, specific_vars, full_UI_table)
                        desc_nodes[#desc_nodes + 1] = Stellarity.shaky_title(item.big_title)
                    end
                or nil,
            loc_vars = (item.effect_names or item.vars or item.info) and function(self, info_queue, card)
                local res = {}
                if item.info and G.P_CENTERS[item.info] then
                    info_queue[#info_queue + 1] = G.P_CENTERS[item.info]
                end
                if item.effect_names then
                    res.main_end = Stellarity.potion_tooltip()
                end
                if item.vars then
                    res.vars = item.vars(card)
                end
                return res
            end or nil,
            can_use = function(self, card)
                return false
            end,
            use = function(self, card) end,
            update = function(self, card, dt)
                item_update(self, card)
                if item.frames then
                    animate_item(item, card)
                end
            end,
        })
    end

    -- Inventory --
    local function place_items_area()
        if not (G.stellarity_items and G.jokers and G.consumeables) then
            return
        end
        local width = G.stellarity_items.T.w
        G.consumeables.stellarity_w = G.consumeables.stellarity_w or G.consumeables.T.w
        G.consumeables.T.w = G.consumeables.stellarity_w - width - 0.2
        G.stellarity_items.T.x = G.consumeables.T.x + G.consumeables.T.w + 0.2
        G.stellarity_items.T.y = G.consumeables.T.y
        G.consumeables:hard_set_VT()
        G.stellarity_items:hard_set_VT()
    end

    local function resize_item(card, size)
        local w, h = G.CARD_W * size / 71, G.CARD_H * size / 95
        if math.abs(card.T.w - w) < 0.001 then
            return
        end
        card.T.w, card.T.h = w, h
        card.VT.w, card.VT.h = w, h
        for _, key in ipairs({ "center", "back", "front" }) do
            local sprite = card.children[key]
            if sprite and sprite.scale then
                sprite.scale_mag = math.min(sprite.scale.x / w, sprite.scale.y / h)
            end
        end
    end

    local function align_items(area)
        local slot = area.T.h / SLOTS
        for i, card in ipairs(area.cards) do
            resize_item(card, ITEM_SIZE)
            if not card.states.drag.is then
                local col = math.floor((i - 1) / SLOTS)
                local row = (i - 1) % SLOTS
                card.T.r = 0
                card.T.x = area.T.x + col * COL_W + (COL_W - card.T.w) / 2
                card.T.y = area.T.y + row * slot + (slot - card.T.h) / 2
            end
        end
    end

    local base_items_update = Game.update
    function Game:update(dt)
        base_items_update(self, dt)
        local area = G.stellarity_items
        if G.STAGE ~= G.STAGES.RUN or not area then
            return
        end
        local total = Stellarity.item_slots()
        area.config.card_limit = total
        local want_w = math.ceil(total / SLOTS) * COL_W
        if math.abs(area.T.w - want_w) > 0.001 then
            area.T.w = want_w
            place_items_area()
        end
    end

    local base_positions = set_screen_positions
    function set_screen_positions(...)
        base_positions(...)
        if G.STAGE == G.STAGES.RUN then
            place_items_area()
        end
    end

    local base_start_run = Game.start_run
    function Game:start_run(args)
        base_start_run(self, args)
        local slot = G.CARD_W * ITEM_SIZE / 71 + 0.06
        G.stellarity_items =
            CardArea(0, 0, 0.8, slot * SLOTS, { card_limit = SLOTS, type = "joker", highlight_limit = 1 })
        G.stellarity_items.align_cards = align_items
        if G.load_stellarity_items then
            G.stellarity_items:load(G.load_stellarity_items)
            G.stellarity_items.config.card_limit = Stellarity.item_slots()
            G.load_stellarity_items = nil
        end
        place_items_area()
    end

    local base_delete_run = Game.delete_run
    function Game:delete_run(...)
        if G.stellarity_items then
            G.stellarity_items:remove()
            G.stellarity_items = nil
        end
        return base_delete_run(self, ...)
    end

    local base_load = Card.load
    function Card:load(...)
        base_load(self, ...)
        local center = self.config.center
        if center and (Stellarity.ITEM_BY_KEY[center.key] or Stellarity.SPECIAL_BY_KEY[center.key]) then
            resize_item(self, SHOW_SIZE)
        end
    end

    -- Drag coal --
    local base_stop_drag = Card.stop_drag
    function Card:stop_drag(...)
        if base_stop_drag then
            base_stop_drag(self, ...)
        end
        if not (G.jokers and G.stellarity_items and self.area == G.stellarity_items) then
            return
        end
        local x, y = self.T.x + self.T.w / 2, self.T.y + self.T.h / 2
        for _, joker in ipairs(G.jokers.cards) do
            local t = joker.T
            if
                joker.config
                and joker.config.center
                and joker.config.center.key == "j_stellarity_cloud_skipper"
                and x >= t.x
                and x <= t.x + t.w
                and y >= t.y
                and y <= t.y + t.h
            then
                Stellarity.load_fuel(self, joker)
                return
            end
        end
    end

    -- Split --
    local function can_split(card)
        return card.area == G.stellarity_items
            and card.ability.extra.count > 1
            and has_slot()
            and not G.CONTROLLER.locked
    end

    G.FUNCS.stellarity_can_split = function(e)
        local active = can_split(e.config.ref_table)
        e.config.colour = active and G.C.BLUE or G.C.UI.BACKGROUND_INACTIVE
        e.config.button = active and "stellarity_split" or nil
    end

    G.FUNCS.stellarity_split = function(e)
        local card = e.config.ref_table
        if not can_split(card) then
            return
        end
        local half = math.floor(card.ability.extra.count / 2)
        card.ability.extra.count = card.ability.extra.count - half
        G.stellarity_items:unhighlight_all()
        new_stack(card.config.center.key, half)
        play_sound("cardSlide2")
    end

    local base_buttons = G.UIDEF.use_and_sell_buttons
    function G.UIDEF.use_and_sell_buttons(card)
        if item_def(card) and card.area == G.stellarity_items then
            return { n = G.UIT.ROOT, config = { colour = G.C.CLEAR }, nodes = {} }
        end
        return base_buttons(card)
    end

    local function can_use_item(card)
        local def = item_def(card)
        if not (def and def.on_use) or card.area ~= G.stellarity_items or G.CONTROLLER.locked then
            return false
        end
        return (not def.can_use or def.can_use(card)) and true or false
    end

    G.FUNCS.stellarity_can_use = function(e)
        local active = can_use_item(e.config.ref_table)
        e.config.colour = active and G.C.RED or G.C.UI.BACKGROUND_INACTIVE
        e.config.button = active and "stellarity_use" or nil
    end

    G.FUNCS.stellarity_use = function(e)
        local card = e.config.ref_table
        if not can_use_item(card) then
            return
        end
        local def = item_def(card)
        G.stellarity_items:unhighlight_all()
        if def.on_use(card) == false then
            return
        end
        play_sound("timpani")
        card:juice_up(0.6, 0.4)
        if card.ability.extra.count > 1 then
            card.ability.extra.count = card.ability.extra.count - 1
        else
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.2,
                func = function()
                    if not card.REMOVED then
                        card:start_dissolve()
                    end
                    return true
                end,
            }))
        end
    end

    local function sell_value(card)
        local def = item_def(card)
        return math.max(1, math.floor(((def and def.price) or 0) / 2))
    end

    local function can_sell(card)
        if
            not (item_def(card) and card.area == G.stellarity_items and not G.CONTROLLER.locked and not card.REMOVED)
        then
            return false
        end
        if card.config.center.key == BELT_SLOT_KEY then
            local remaining = #G.stellarity_items.cards - ((card.ability.extra.count or 1) > 1 and 0 or 1)
            if remaining > Stellarity.item_slots() - BELT_SLOT_BONUS then
                return false
            end
        end
        return true
    end

    G.FUNCS.stellarity_can_sell = function(e)
        local active = can_sell(e.config.ref_table)
        e.config.colour = active and G.C.GOLD or G.C.UI.BACKGROUND_INACTIVE
        e.config.button = active and "stellarity_sell" or nil
    end

    G.FUNCS.stellarity_sell = function(e)
        local card = e.config.ref_table
        if not can_sell(card) then
            return
        end
        G.stellarity_items:unhighlight_all()
        ease_dollars(sell_value(card))
        play_sound("coin2")
        card:juice_up(0.3, 0.4)
        if card.ability.extra.count > 1 then
            card.ability.extra.count = card.ability.extra.count - 1
        else
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.2,
                func = function()
                    if not card.REMOVED then
                        card:start_dissolve()
                    end
                    return true
                end,
            }))
        end
    end

    local function item_button(card, text, colour, button, func)
        return {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.03 },
            nodes = {
                {
                    n = G.UIT.C,
                    config = {
                        ref_table = card,
                        align = "cm",
                        padding = 0.1,
                        r = 0.08,
                        minw = 1.2,
                        minh = 0.6,
                        hover = true,
                        shadow = true,
                        colour = colour,
                        button = button,
                        func = func,
                    },
                    nodes = {
                        {
                            n = G.UIT.T,
                            config = { text = text, colour = G.C.UI.TEXT_LIGHT, scale = 0.4, shadow = true },
                        },
                    },
                },
            },
        }
    end

    local base_highlight = Card.highlight
    function Card:highlight(is_highlighted)
        base_highlight(self, is_highlighted)
        local def = item_def(self)
        if not def or self.area ~= G.stellarity_items or not G.stellarity_items then
            return
        end
        if self.children.use_button then
            self.children.use_button:remove()
            self.children.use_button = nil
        end
        if not self.highlighted then
            return
        end
        local rows = {}
        if def.on_use then
            rows[#rows + 1] = item_button(self, "USE", G.C.RED, "stellarity_use", "stellarity_can_use")
        end
        if self.ability.extra.count > 1 then
            rows[#rows + 1] = item_button(self, "SPLIT", G.C.BLUE, "stellarity_split", "stellarity_can_split")
        end
        rows[#rows + 1] =
            item_button(self, "SELL $" .. sell_value(self), G.C.GOLD, "stellarity_sell", "stellarity_can_sell")
        self.children.use_button = UIBox({
            definition = { n = G.UIT.ROOT, config = { padding = 0, colour = G.C.CLEAR }, nodes = rows },
            config = { align = "cl", offset = { x = -0.15, y = 0 }, parent = self },
        })
    end
end

do
    Stellarity = Stellarity or {}

    -- Warna --
    local PALETTE = {
        { 1, 0.557, 0.714 },
        { 0.765, 0.667, 0.894 },
        { 0.608, 0.667, 0.894 },
        { 0.733, 1, 0.976 },
        { 0.608, 0.667, 0.894 },
        { 0.765, 0.667, 0.894 },
    }

    Stellarity.rainbow = function(t)
        local n = #PALETTE
        local p = t % n
        local i = math.floor(p)
        local f = p - i
        local a, b = PALETTE[i % n + 1], PALETTE[(i + 1) % n + 1]
        return { a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f, 1 }
    end

    -- Efek --
    local function jokers_where(fn)
        local out = {}
        for _, joker in ipairs(G.jokers and G.jokers.cards or {}) do
            if fn(joker) then
                out[#out + 1] = joker
            end
        end
        return out
    end

    local function pick(list)
        return (pseudorandom_element(list, pseudoseed("stellarity_potion_pick")))
    end

    local function say(target, text, colour)
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.3,
            func = function()
                if target and not target.REMOVED then
                    card_eval_status_text(
                        target,
                        "extra",
                        nil,
                        nil,
                        nil,
                        { message = text, colour = colour or G.C.FILTER }
                    )
                    target:juice_up(0.6, 0.4)
                end
                return true
            end,
        }))
    end

    local function not_debuffed(joker)
        return not joker.debuff
    end
    local function can_eternal(joker)
        return not joker.ability.eternal
            and not joker.ability.perishable
            and joker.config.center.eternal_compat ~= false
    end
    local function can_rental(joker)
        return not joker.ability.rental
    end

    local function visible_hands()
        local list = {}
        for name, hand in pairs(G.GAME.hands) do
            if hand.visible then
                list[#list + 1] = name
            end
        end
        table.sort(list)
        return list
    end

    local function has_held_cards()
        return G.hand and G.hand.cards and #G.hand.cards > 0 and G.STATE == G.STATES.SELECTING_HAND
    end

    local EFFECTS = {
        {
            label = "Debuffed!",
            colour = "RED",
            ok = function()
                return #jokers_where(not_debuffed) > 0
            end,
            run = function()
                local joker = pick(jokers_where(not_debuffed))
                if SMODS.debuff_card then
                    SMODS.debuff_card(joker, true, "stellarity_suspicious_potion")
                else
                    joker.debuff = true
                end
                say(joker, "Debuffed!", G.C.RED)
            end,
        },
        {
            label = "Card Destroyed!",
            colour = "RED",
            ok = has_held_cards,
            run = function()
                local target = pick(G.hand.cards)
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.3,
                    func = function()
                        if target.REMOVED then
                            return true
                        end
                        if SMODS.destroy_cards then
                            SMODS.destroy_cards({ target })
                        else
                            target:start_dissolve()
                            SMODS.calculate_context({ remove_playing_cards = true, removed = { target } })
                        end
                        return true
                    end,
                }))
            end,
        },
        {
            label = "Eternal!",
            colour = "ORANGE",
            ok = function()
                return #jokers_where(can_eternal) > 0
            end,
            run = function()
                local joker = pick(jokers_where(can_eternal))
                joker:set_eternal(true)
                say(joker, "Eternal!", G.C.ORANGE)
            end,
        },
        {
            label = "Rental!",
            colour = "ORANGE",
            ok = function()
                return #jokers_where(can_rental) > 0
            end,
            run = function()
                local joker = pick(jokers_where(can_rental))
                joker:set_rental(true)
                say(joker, "Rental!", G.C.ORANGE)
            end,
        },
        {
            label = "Level Up!",
            colour = "FILTER",
            ok = function()
                return #visible_hands() > 0
            end,
            run = function(card)
                local hand = pick(visible_hands())
                local amount = pseudorandom(pseudoseed("stellarity_potion_level"), 1, 5)
                local data = G.GAME.hands[hand]
                update_hand_text(
                    { sound = "button", volume = 0.7, pitch = 0.8, delay = 0.3 },
                    {
                        handname = localize(hand, "poker_hands"),
                        chips = data.chips,
                        mult = data.mult,
                        level = data.level,
                    }
                )
                level_up_hand(card, hand, false, amount)
                update_hand_text(
                    { sound = "button", volume = 0.7, pitch = 1.1, delay = 0 },
                    { mult = 0, chips = 0, handname = "", level = "" }
                )
            end,
        },
        {
            label = "Copied!",
            colour = "FILTER",
            ok = function()
                return #G.jokers.cards > 0 and #G.jokers.cards < G.jokers.config.card_limit
            end,
            run = function()
                local source = pick(G.jokers.cards)
                G.E_MANAGER:add_event(Event({
                    trigger = "after",
                    delay = 0.3,
                    func = function()
                        if source.REMOVED or #G.jokers.cards >= G.jokers.config.card_limit then
                            return true
                        end
                        local copy = copy_card(source, nil, nil, nil, source.edition and source.edition.negative)
                        copy:add_to_deck()
                        G.jokers:emplace(copy)
                        copy:juice_up(0.6, 0.4)
                        return true
                    end,
                }))
            end,
        },
        {
            label = "Triple Money!",
            colour = "MONEY",
            ok = function()
                return G.GAME.dollars > 0
            end,
            run = function()
                ease_dollars(G.GAME.dollars * 2, true)
            end,
        },
        {
            label = "Sell Value Up!",
            colour = "MONEY",
            ok = function()
                return #G.jokers.cards > 0
            end,
            run = function()
                local joker = pick(G.jokers.cards)
                local amount = pseudorandom(pseudoseed("stellarity_potion_sell"), 1, 100)
                joker.ability.extra_value = (joker.ability.extra_value or 0) + amount
                joker:set_cost()
                say(joker, "+$" .. amount .. " Sell Value", G.C.MONEY)
            end,
        },
        {
            label = "Next Shop $0!",
            colour = "MONEY",
            ok = function()
                return true
            end,
            run = function()
                G.GAME.stellarity_zero_shop = { min_round = (G.STATE == G.STATES.SHOP) and (G.GAME.round + 1) or 0 }
            end,
        },
    }

    local function valid_effects()
        local list = {}
        for _, effect in ipairs(EFFECTS) do
            if effect.ok() then
                list[#list + 1] = effect
            end
        end
        return list
    end

    Stellarity.potion_can_use = function(card)
        return G.GAME and G.jokers and #valid_effects() > 0
    end

    Stellarity.potion_use = function(card)
        local valid = valid_effects()
        if #valid == 0 then
            return false
        end
        local effect = pseudorandom_element(valid, pseudoseed("stellarity_potion_effect"))
        effect.run(card)
        say(card, effect.label, G.C[effect.colour] or G.C.FILTER)
        return true
    end

    -- Tooltip --
    Stellarity.POTION_NAMES = {
        "Debuff a random Joker",
        "Destroy a held card",
        "Eternal on a Joker",
        "Rental on a Joker",
        "Level up a hand 1-5",
        "Copy a random Joker",
        "Triple your money",
        "Joker sell value +$1-100",
        "Next shop all $0",
    }

    Stellarity.potion_tooltip = function()
        local colour = G.C.stellarity_suspicious or G.C.WHITE
        return {
            {
                n = G.UIT.O,
                config = {
                    object = DynaText({
                        string = Stellarity.POTION_NAMES,
                        colours = { colour },
                        random_element = true,
                        pop_in_rate = 9999999,
                        silent = true,
                        pop_delay = 0.5,
                        scale = 0.32,
                        min_cycle_time = 0,
                    }),
                },
            },
        }
    end

    -- Free shop --
    local base_update = Game.update
    function Game:update(dt)
        base_update(self, dt)
        local zero = G.GAME and G.GAME.stellarity_zero_shop
        if not zero or G.STAGE ~= G.STAGES.RUN then
            return
        end
        if G.STATE ~= G.STATES.SHOP then
            if zero.active then
                G.GAME.stellarity_zero_shop = nil
            end
            return
        end
        if G.GAME.round < zero.min_round then
            return
        end
        zero.active = true
        for _, area in ipairs({ G.shop_jokers, G.shop_booster, G.shop_vouchers }) do
            for _, shop_card in ipairs(area and area.cards or {}) do
                if not shop_card.ability.couponed then
                    shop_card.ability.couponed = true
                    shop_card:set_cost()
                end
            end
        end
    end
end

do
    Stellarity = Stellarity or {}

    -- Inventory --
    local function count_of(key)
        local n = 0
        for _, card in ipairs(G.stellarity_items and G.stellarity_items.cards or {}) do
            if card.config.center.key == key then
                n = n + card.ability.extra.count
            end
        end
        return n
    end

    local function owned(key)
        for _, card in ipairs(G.stellarity_items and G.stellarity_items.cards or {}) do
            if card.config.center.key == key then
                return card
            end
        end
    end
    Stellarity.owned_item = owned

    -- Belt --
    local BELT_KEY = "c_stellarity_belt"
    local BELT_SLOTS = 3

    local base_update = Game.update
    function Game:update(dt)
        base_update(self, dt)
        if G.STAGE ~= G.STAGES.RUN or not (G.GAME and G.jokers and G.stellarity_items) then
            return
        end
        local want = BELT_SLOTS * count_of(BELT_KEY)
        local have = G.GAME.stellarity_belt or 0
        if want ~= have then
            G.jokers.config.card_limit = G.jokers.config.card_limit + (want - have)
            G.GAME.stellarity_belt = want
        end
    end

    -- Scoring --
    local handlers = {}
    Stellarity.add_calc = function(fn)
        handlers[#handlers + 1] = fn
    end

    local function merge(list)
        local first, last
        for _, effect in ipairs(list) do
            if first and effect.repetitions and first.repetitions then
                first.repetitions = first.repetitions + effect.repetitions
            elseif last then
                while last.extra do
                    last = last.extra
                end
                last.extra = effect
                last = effect
            else
                first, last = effect, effect
            end
        end
        return first
    end

    local function run_handlers(context)
        local effects = {}
        for _, handler in ipairs(handlers) do
            local ok, effect = pcall(handler, context)
            if not ok then
            -- handler error diabaikan
            elseif effect then
                effects[#effects + 1] = effect
            end
        end
        return merge(effects)
    end

    if SMODS.current_mod then
        SMODS.current_mod.calculate = function(self, context)
            if context.main_scoring and not context.cardarea and not context.other_card and context.scoring_name then
                return run_handlers(setmetatable({ joker_main = true }, { __index = context }))
            end
            return run_handlers(context)
        end
    end

    -- Jellyfish Necklace --
    local JELLY_KEY = "c_stellarity_jellyfish_necklace"
    local JELLY_GAIN = 2

    Stellarity.add_calc(function(context)
        local necklace = owned(JELLY_KEY)
        if not necklace then
            return
        end
        local extra = necklace.ability.extra
        if context.individual and context.cardarea == G.play and context.other_card then
            extra.jelly_chips = (extra.jelly_chips or 0) + JELLY_GAIN
            return { message = "+" .. JELLY_GAIN, colour = G.C.CHIPS, card = necklace }
        end
        if context.joker_main and (extra.jelly_chips or 0) > 0 then
            return { chips = extra.jelly_chips, card = necklace }
        end
        if
            context.end_of_round
            and not context.individual
            and not context.repetition
            and G.GAME.blind
            and G.GAME.blind.boss
            and (extra.jelly_chips or 0) > 0
        then
            extra.jelly_chips = 0
            return { message = localize("k_reset"), colour = G.C.CHIPS, card = necklace }
        end
    end)

    -- Reflection Necklace --
    local REFLECTION_KEY = "c_stellarity_reflection_necklace"

    local HAND_ORDER = {
        "Flush Five",
        "Flush House",
        "Five of a Kind",
        "Straight Flush",
        "Four of a Kind",
        "Full House",
        "Flush",
        "Straight",
        "Three of a Kind",
        "Two Pair",
        "Pair",
        "High Card",
    }

    local function hand_candidates(context)
        local list = {}
        if type(Stellarity.before_hand) == "string" then
            list[#list + 1] = Stellarity.before_hand
        end
        if type(context.scoring_name) == "string" then
            list[#list + 1] = context.scoring_name
        end
        local poker_hands = context.poker_hands
        if type(poker_hands) == "table" then
            for _, name in ipairs(G.handlist or HAND_ORDER) do
                if type(poker_hands[name]) == "table" and next(poker_hands[name]) then
                    list[#list + 1] = name
                    break
                end
            end
        end
        local cards = context.full_hand
        if not (cards and #cards > 0) then
            cards = G.play and G.play.cards
        end
        if cards and #cards > 0 and G.FUNCS and G.FUNCS.get_poker_hand_info then
            local ok, name = pcall(G.FUNCS.get_poker_hand_info, cards)
            if ok and type(name) == "string" then
                list[#list + 1] = name
            end
        end
        if #list == 0 and G.GAME and type(G.GAME.last_hand_played) == "string" then
            list[#list + 1] = G.GAME.last_hand_played
        end
        return list
    end

    Stellarity.add_calc(function(context)
        if context.before and type(context.scoring_name) == "string" then
            Stellarity.before_hand = context.scoring_name
        end
        if context.after or context.end_of_round or context.setting_blind then
            Stellarity.before_hand = nil
        end
    end)

    Stellarity.played_hand_is = function(context, target)
        local list = hand_candidates(context)
        local hit = false
        for _, name in ipairs(list) do
            if name == target then
                hit = true
            end
        end
        return hit
    end

    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local necklace = owned(REFLECTION_KEY)
        if not necklace then
            return
        end
        if not Stellarity.played_hand_is(context, "Two Pair") then
            return
        end
        return { x_chips = 3, card = necklace }
    end)
end

do
    Stellarity = Stellarity or {}

    -- Syarat --
    Stellarity.book_can_use = function()
        return G.hand and G.STATE == G.STATES.SELECTING_HAND and #G.hand.highlighted == 2
    end

    -- Pakai --
    Stellarity.book_use = function(card)
        if not Stellarity.book_can_use() then
            return false
        end
        local targets = {}
        for _, target in ipairs(G.hand.highlighted) do
            targets[#targets + 1] = target
        end
        for i, target in ipairs(targets) do
            target.ability.stellarity_x_chips = (target.ability.stellarity_x_chips or 1) * 2
            G.E_MANAGER:add_event(Event({
                trigger = "after",
                delay = 0.3,
                func = function()
                    if not target.REMOVED then
                        card_eval_status_text(
                            target,
                            "extra",
                            nil,
                            nil,
                            nil,
                            { message = "X2 Chips!", colour = G.C.CHIPS }
                        )
                        target:juice_up(0.6, 0.4)
                        play_sound("chips2", 0.9 + i * 0.1, 0.7)
                    end
                    return true
                end,
            }))
        end
        G.hand:unhighlight_all()
        return true
    end

    local function add_tip_line(main, value, label, colour)
        if not (type(value) == "number" and value > 1) then
            return
        end
        main[#main + 1] = {
            {
                n = G.UIT.C,
                config = { align = "m", colour = colour, r = 0.05, padding = 0.03, res = 0.15 },
                nodes = {
                    {
                        n = G.UIT.T,
                        config = { text = "X" .. string.format("%.4g", value), colour = G.C.WHITE, scale = 0.32 },
                    },
                },
            },
            { n = G.UIT.T, config = { text = " " .. label, colour = G.C.UI.TEXT_DARK, scale = 0.32 } },
        }
    end

    local base_ability_table = Card.generate_UIBox_ability_table
    function Card:generate_UIBox_ability_table(vars_only, ...)
        local ret = base_ability_table(self, vars_only, ...)
        if vars_only or type(ret) ~= "table" or type(ret.main) ~= "table" then
            return ret
        end
        local ok, err = pcall(function()
            if not (self.ability and self.playing_card) then
                return
            end
            add_tip_line(ret.main, self.ability.stellarity_x_chips, "Chips", G.C.CHIPS)
            add_tip_line(ret.main, self.ability.stellarity_x_mult, "Mult", G.C.MULT)
        end)
        return ret
    end

    -- Scoring --
    Stellarity.add_calc(function(context)
        local other = context.other_card
        if
            context.individual
            and context.cardarea == G.play
            and other
            and (other.ability.stellarity_x_chips or 1) > 1
        then
            return { x_chips = other.ability.stellarity_x_chips, card = other }
        end
    end)
end

do
    Stellarity = Stellarity or {}

    local function owned(key)
        return Stellarity.owned_item(key)
    end

    local RANK_NAMES = {
        [2] = "2",
        [3] = "3",
        [4] = "4",
        [5] = "5",
        [6] = "6",
        [7] = "7",
        [8] = "8",
        [9] = "9",
        [10] = "10",
        [11] = "Jack",
        [12] = "Queen",
        [13] = "King",
        [14] = "Ace",
    }

    Stellarity.watched_rank = function(card)
        return RANK_NAMES[card.ability.extra.watch_id or 0] or "None"
    end

    -- Voidstone Ring --
    local VOID_KEY = "c_stellarity_voidstone_ring"
    Stellarity.add_calc(function(context)
        if not (context.discard and G.GAME.current_round.discards_used <= 0) then
            return
        end
        local ring = owned(VOID_KEY)
        if ring then
            return { remove = true, dollars = 2, card = ring }
        end
    end)

    -- Watcher's Ring --
    local WATCHER_KEY = "c_stellarity_watchers_ring"
    Stellarity.add_calc(function(context)
        local ring = owned(WATCHER_KEY)
        if not ring then
            return
        end
        local extra = ring.ability.extra
        if context.setting_blind then
            extra.watch_id = pseudorandom(pseudoseed("stellarity_watcher"), 2, 14)
            return { message = Stellarity.watched_rank(ring) .. "!", colour = G.C.GREEN, card = ring }
        end
        local other = context.other_card
        if
            context.individual
            and context.cardarea == G.play
            and other
            and extra.watch_id
            and other:get_id() == extra.watch_id
        then
            return { chips = 25, mult = 3, card = other }
        end
    end)

    -- Emberheart Ring --
    local EMBER_KEY = "c_stellarity_emberheart_ring"
    Stellarity.add_calc(function(context)
        if not (context.repetition and context.cardarea == G.play and G.GAME.current_round.hands_left == 0) then
            return
        end
        local ring = owned(EMBER_KEY)
        if ring then
            return { repetitions = 1, card = ring }
        end
    end)

    -- Bloodpact Gauntlet --
    local BLOOD_KEY = "c_stellarity_bloodpact_gauntlet"
    Stellarity.add_calc(function(context)
        local gauntlet = owned(BLOOD_KEY)
        if not gauntlet then
            return
        end
        if context.setting_blind and G.GAME.current_round.hands_left > 1 then
            ease_hands_played(-1)
            return { message = "-1 Hand", colour = G.C.RED, card = gauntlet }
        end
        if context.joker_main then
            return { x_mult = 1.5, card = gauntlet }
        end
    end)

    -- Permafrost Gauntlet --
    local FROST_KEY = "c_stellarity_permafrost_gauntlet"
    Stellarity.add_calc(function(context)
        if
            not (context.repetition and context.cardarea == G.hand and not context.end_of_round and context.other_card)
        then
            return
        end
        local other = context.other_card
        if other.config.center.key ~= "m_stellarity_freeze" or other.debuff then
            return
        end
        local gauntlet = owned(FROST_KEY)
        if gauntlet then
            return { repetitions = 1, card = gauntlet }
        end
    end)

    -- Pyre Gauntlet --
    local PYRE_KEY = "c_stellarity_pyre_gauntlet"
    Stellarity.add_calc(function(context)
        if G.GAME.current_round.hands_played ~= 0 then
            return
        end
        if
            context.individual
            and context.cardarea == G.play
            and context.other_card
            and context.other_card == context.scoring_hand[1]
            and owned(PYRE_KEY)
        then
            local value = context.other_card.base and context.other_card.base.nominal or 0
            if value > 0 then
                return { mult = value, card = context.other_card }
            end
        end
        if
            context.destroy_card
            and context.cardarea == G.play
            and context.destroy_card == context.scoring_hand[1]
            and owned(PYRE_KEY)
        then
            return { remove = true }
        end
    end)
end

do
    Stellarity = Stellarity or {}

    -- State --
    local function state()
        G.GAME.stellarity_apples = G.GAME.stellarity_apples or {}
        return G.GAME.stellarity_apples
    end

    local function golden_active(b)
        return (b.golden_n or 0) > 0 and b.golden_round == G.GAME.round
    end

    local function enchanted_active(b)
        return (b.ench_n or 0) > 0 and b.ench_ante == G.GAME.round_resets.ante
    end

    local function in_blind()
        return G.GAME.blind and G.GAME.blind.in_blind
    end

    -- Golden Apple --
    Stellarity.golden_can_use = function()
        return G.GAME and G.STATE == G.STATES.SELECTING_HAND
    end

    Stellarity.golden_use = function(card)
        if not Stellarity.golden_can_use() then
            return false
        end
        local b = state()
        if b.golden_round ~= G.GAME.round then
            b.golden_round = G.GAME.round
            b.golden_n = 0
        end
        b.golden_n = b.golden_n + 1
        ease_hands_played(1)
        ease_discard(1)
        Stellarity.apple_feedback(card, "+100 Chips +100 Mult")
        return true
    end

    -- Enchanted Golden Apple --
    Stellarity.enchanted_can_use = function()
        return G.GAME
            and (G.STATE == G.STATES.SELECTING_HAND or G.STATE == G.STATES.SHOP or G.STATE == G.STATES.BLIND_SELECT)
    end

    Stellarity.enchanted_use = function(card)
        if not Stellarity.enchanted_can_use() then
            return false
        end
        local b = state()
        if b.ench_ante ~= G.GAME.round_resets.ante then
            b.ench_ante = G.GAME.round_resets.ante
            b.ench_n = 0
        end
        b.ench_n = b.ench_n + 1
        if in_blind() then
            ease_hands_played(3)
            ease_discard(3)
            b.ench_applied = G.GAME.round
        end
        Stellarity.apple_feedback(card, "+500 Chips +300 Mult")
        return true
    end

    -- Bonus base --
    Stellarity.apple_bonus = function()
        local b = G.GAME and G.GAME.stellarity_apples
        if not b then
            return 0, 0
        end
        local chips, mult = 0, 0
        if golden_active(b) then
            chips, mult = chips + 100 * b.golden_n, mult + 100 * b.golden_n
        end
        if enchanted_active(b) then
            chips, mult = chips + 500 * b.ench_n, mult + 300 * b.ench_n
        end
        return chips, mult
    end

    Stellarity.apple_feedback = function(card, text)
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.2,
            func = function()
                if card and not card.REMOVED then
                    card_eval_status_text(card, "extra", nil, nil, nil, { message = text, colour = G.C.CHIPS })
                end
                if G.hand and G.hand.highlighted and #G.hand.highlighted > 0 and G.STATE == G.STATES.SELECTING_HAND then
                    G.hand:parse_highlighted()
                end
                return true
            end,
        }))
    end

    local function with_apple_bonus(fn, ...)
        local chips, mult = Stellarity.apple_bonus()
        if chips == 0 and mult == 0 or not (G.GAME and G.GAME.hands) then
            return fn(...)
        end
        for _, hand in pairs(G.GAME.hands) do
            hand.chips = hand.chips + chips
            hand.mult = hand.mult + mult
        end
        local ok, r1, r2, r3 = pcall(fn, ...)
        for _, hand in pairs(G.GAME.hands) do
            hand.chips = hand.chips - chips
            hand.mult = hand.mult - mult
        end
        if not ok then
            error(r1)
        end
        return r1, r2, r3
    end

    if CardArea and CardArea.parse_highlighted then
        local base_parse = CardArea.parse_highlighted
        function CardArea:parse_highlighted(...)
            if self ~= G.hand then
                return base_parse(self, ...)
            end
            return with_apple_bonus(base_parse, self, ...)
        end
    end

    if G.FUNCS.evaluate_play then
        local base_evaluate_play = G.FUNCS.evaluate_play
        G.FUNCS.evaluate_play = function(...)
            return with_apple_bonus(base_evaluate_play, ...)
        end
        Stellarity.apple_hooked = true
    end

    -- Scoring --
    Stellarity.add_calc(function(context)
        local b = G.GAME.stellarity_apples
        if not b then
            return
        end
        if context.setting_blind and enchanted_active(b) and b.ench_applied ~= G.GAME.round then
            b.ench_applied = G.GAME.round
            ease_hands_played(3 * b.ench_n)
            ease_discard(3 * b.ench_n)
            return
        end
        if not context.joker_main or Stellarity.apple_hooked then
            return
        end
        local chips, mult = Stellarity.apple_bonus()
        if chips > 0 then
            return { chips = chips, mult = mult, card = context.scoring_hand and context.scoring_hand[1] }
        end
    end)
end

do
    Stellarity = Stellarity or {}

    -- Moonlight Sword --
    local MOON_KEY = "c_stellarity_moonlight_sword"

    Stellarity.add_calc(function(context)
        local sword = Stellarity.owned_item(MOON_KEY)
        if not sword then
            return
        end
        if context.before and context.scoring_hand then
            local changed = false
            for _, card in ipairs(context.scoring_hand) do
                local no_suit = (SMODS.has_no_suit and SMODS.has_no_suit(card)) or card.config.center.key == "m_stone"
                if not no_suit and card.base.suit ~= "Spades" then
                    if SMODS.change_base then
                        SMODS.change_base(card, "Spades")
                    else
                        card:change_suit("Spades")
                    end
                    changed = true
                    G.E_MANAGER:add_event(Event({
                        trigger = "after",
                        delay = 0.1,
                        func = function()
                            card:juice_up(0.5, 0.5)
                            return true
                        end,
                    }))
                end
            end
            if changed then
                return { message = "Moonlit!", colour = G.C.SUITS.Spades, card = sword }
            end
            return
        end
        if context.repetition and context.cardarea == G.play and context.scoring_hand then
            local last = context.scoring_hand[#context.scoring_hand]
            if context.other_card == last and last:is_suit("Spades") then
                return { repetitions = 5, card = sword }
            end
        end
    end)

    -- Hero's Sword --
    local HERO_KEY = "c_stellarity_heros_sword"
    local HERO_MARKUP = 1.1

    Stellarity.add_calc(function(context)
        if not (context.setting_blind and G.GAME.blind and G.GAME.blind.boss) then
            return
        end
        local sword = Stellarity.owned_item(HERO_KEY)
        if not sword then
            return
        end
        G.E_MANAGER:add_event(Event({
            func = function()
                G.GAME.blind:disable()
                play_sound("timpani")
                delay(0.4)
                return true
            end,
        }))
        return { message = localize("ph_boss_disabled"), colour = G.C.GOLD, card = sword }
    end)

    local base_set_cost = Card.set_cost
    function Card:set_cost(...)
        base_set_cost(self, ...)
        if self.ability and self.ability.stellarity_hero and self.cost > 0 and Stellarity.owned_item(HERO_KEY) then
            self.cost = math.max(1, math.floor(self.cost * HERO_MARKUP + 0.5))
        end
    end

    local base_update = Game.update
    function Game:update(dt)
        base_update(self, dt)
        if G.STAGE ~= G.STAGES.RUN or G.STATE ~= G.STATES.SHOP or not Stellarity.owned_item(HERO_KEY) then
            return
        end
        for _, area in ipairs({ G.shop_jokers, G.shop_booster, G.shop_vouchers }) do
            for _, shop_card in ipairs(area and area.cards or {}) do
                if not shop_card.ability.stellarity_hero then
                    shop_card.ability.stellarity_hero = true
                    shop_card:set_cost()
                end
            end
        end
    end
end

do
    Stellarity = Stellarity or {}

    local VOID_KEY = "c_stellarity_void_balls"

    local function card_chips(card)
        local was_debuffed = card.debuff
        card.debuff = false
        local chips = card:get_chip_bonus() or 0
        card.debuff = was_debuffed
        return math.max(0, chips)
    end

    local function absorb(card)
        if not (card and card.playing_card) or card.stellarity_void_taken then
            return
        end
        local balls = Stellarity.owned_item(VOID_KEY)
        if not balls then
            return
        end
        card.stellarity_void_taken = true
        local chips = card_chips(card)
        if chips <= 0 then
            return
        end
        local extra = balls.ability.extra
        extra.void_chips = (extra.void_chips or 0) + chips
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.3,
            func = function()
                if not balls.REMOVED then
                    balls:juice_up(0.6, 0.4)
                    card_eval_status_text(balls, "extra", nil, nil, nil, { message = "+" .. chips, colour = G.C.CHIPS })
                end
                return true
            end,
        }))
    end

    local base_dissolve = Card.start_dissolve
    function Card:start_dissolve(...)
        absorb(self)
        return base_dissolve(self, ...)
    end

    local base_shatter = Card.shatter
    function Card:shatter(...)
        absorb(self)
        return base_shatter(self, ...)
    end

    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local balls = Stellarity.owned_item(VOID_KEY)
        local chips = balls and balls.ability.extra.void_chips or 0
        if chips > 0 then
            return { chips = chips, card = balls }
        end
    end)
end

do
    Stellarity = Stellarity or {}

    local CMULT_KEY = "c_stellarity_c_m_ult"
    local ITEM_CHIPS = 15
    local ITEM_MULT = 15
    local X_FACTOR = 1.5

    local function card_count(area)
        return area and area.cards and #area.cards or 0
    end

    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local item = Stellarity.owned_item(CMULT_KEY)
        if not item then
            return
        end
        local items = card_count(G.stellarity_items)
        local jokers = card_count(G.jokers)
        local consumables = card_count(G.consumeables)
        local effect = { card = item }
        if items > 0 then
            effect.chips = ITEM_CHIPS * items
            effect.mult = ITEM_MULT * items
        end
        local tail = effect
        if consumables > 0 then
            tail.extra = { x_chips = X_FACTOR ^ consumables, card = item }
            tail = tail.extra
        end
        if jokers > 0 then
            tail.extra = { x_mult = X_FACTOR ^ jokers, card = item }
        end
        return effect
    end)
end

do
    Stellarity = Stellarity or {}

    local SIPHON_KEY = "c_stellarity_siphon_necklace"
    local RING_KEY = "c_stellarity_evergreen_ring"

    local function card_chips(card)
        local was_debuffed = card.debuff
        card.debuff = false
        local chips = card:get_chip_bonus() or 0
        card.debuff = was_debuffed
        return math.max(0, chips)
    end

    local RINGS_KEY = "c_stellarity_entangled_rings"
    Stellarity.add_calc(function(context)
        local other = context.other_card
        if not (context.repetition and context.cardarea == G.play and other and context.scoring_hand) then
            return
        end
        local id = other:get_id()
        if not id or id <= 0 then
            return
        end
        local match = false
        for _, card in ipairs(context.scoring_hand) do
            if card ~= other and card:get_id() == id then
                match = true
                break
            end
        end
        if not match then
            return
        end
        local ring = Stellarity.owned_item(RINGS_KEY)
        if ring then
            return { repetitions = 4, card = ring }
        end
    end)

    Stellarity.add_calc(function(context)
        if not (context.discard and context.other_card) then
            return
        end
        local siphon = Stellarity.owned_item(SIPHON_KEY)
        if not siphon then
            return
        end
        local picked = {}
        for _, card in ipairs(G.hand.highlighted) do
            picked[card] = true
        end
        local candidates = {}
        for _, card in ipairs(G.hand.cards) do
            if not picked[card] and card ~= context.other_card then
                candidates[#candidates + 1] = card
            end
        end
        if #candidates == 0 then
            return
        end
        local gain = math.max(1, math.floor(card_chips(context.other_card) / 2))
        local target = candidates[pseudorandom(pseudoseed("stellarity_siphon"), 1, #candidates)]
        target.ability.perma_bonus = (target.ability.perma_bonus or 0) + gain
        return { message = "+" .. gain, colour = G.C.CHIPS, card = target }
    end)

    -- Evergreen Ring --
    local function roll_evergreen()
        return pseudorandom(pseudoseed("stellarity_evergreen_roll"), 1, 50) / 10
    end

    Stellarity.evergreen_bonus = function()
        local ring = Stellarity.owned_item(RING_KEY)
        if not ring then
            return 0
        end
        local extra = ring.ability.extra
        if not extra.evergreen_prob then
            extra.evergreen_prob = roll_evergreen()
        end
        return extra.evergreen_prob
    end

    Stellarity.add_calc(function(context)
        if not context.setting_blind then
            return
        end
        local ring = Stellarity.owned_item(RING_KEY)
        if not ring then
            return
        end
        local value = roll_evergreen()
        ring.ability.extra.evergreen_prob = value
        return { message = "+" .. value, colour = G.C.GREEN, card = ring }
    end)
end

do
    Stellarity = Stellarity or {}

    local DISC_KEY = "c_stellarity_music_disc"
    local LOOP_MULT = 20
    local MUSIC_FILE = "assets/sounds/pigstep.ogg"
    local MOD_PATH = SMODS.current_mod and SMODS.current_mod.path

    local player = { source = nil, last = 0, failed = false }

    local function build_source()
        if player.failed or not MOD_PATH then
            return nil
        end
        local ok, source = pcall(function()
            local data = NFS.read(MOD_PATH .. MUSIC_FILE)
            local file = love.filesystem.newFileData(data, "pigstep.ogg")
            local src = love.audio.newSource(file, "stream")
            src:setLooping(true)
            return src
        end)
        if not ok then
            player.failed = true
            return nil
        end
        return source
    end

    local function stop_player()
        if player.source then
            player.source:stop()
            player.source = nil
        end
        player.last = 0
    end

    local function music_volume()
        local sound = G.SETTINGS and G.SETTINGS.SOUND
        if not sound then
            return 1
        end
        return (sound.volume or 100) * (sound.music_volume or 100) / 10000
    end

    local function playing_disc()
        if G.STAGE ~= G.STAGES.RUN or not G.stellarity_items then
            return nil
        end
        return Stellarity.owned_item(DISC_KEY)
    end

    Stellarity.music_disc_active = function()
        return player.source ~= nil
    end

    local base_update = Game.update
    function Game:update(dt)
        base_update(self, dt)
        local disc = playing_disc()
        if not disc then
            if player.source then
                stop_player()
            end
            return
        end
        if not player.source then
            player.source = build_source()
            if not player.source then
                return
            end
            player.last = 0
            player.source:play()
        end
        local source = player.source
        source:setVolume(music_volume())
        if not source:isPlaying() and not G.SETTINGS.paused then
            source:play()
        end
        local now = source:tell("seconds")
        if now + 1 < player.last then
            local extra = disc.ability.extra
            extra.disc_mult = (extra.disc_mult or 0) + LOOP_MULT
            disc:juice_up(0.6, 0.4)
            card_eval_status_text(
                disc,
                "extra",
                nil,
                nil,
                nil,
                { message = "+" .. LOOP_MULT .. " Mult", colour = G.C.MULT }
            )
        end
        player.last = now
    end

    local base_modulate = modulate_sound
    if base_modulate then
        function modulate_sound(...)
            if not player.source then
                return base_modulate(...)
            end
            local sound = G.SETTINGS.SOUND
            local saved = sound.music_volume
            sound.music_volume = 0
            local ok, result = pcall(base_modulate, ...)
            sound.music_volume = saved
            if not ok then
                error(result)
            end
            return result
        end
    end

    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local disc = Stellarity.owned_item(DISC_KEY)
        local mult = disc and disc.ability.extra.disc_mult or 0
        if mult > 0 then
            return { mult = mult, card = disc }
        end
    end)
end

do
    Stellarity = Stellarity or {}

    -- Atlas dan Enhancement Freeze --
    local FREEZE_KEY = "m_stellarity_freeze"
    local CUBE_KEY = "c_stellarity_permafrost_cube"
    local DICE_KEY = "c_stellarity_target_dice"
    local FREEZE_X_CHIPS = 1.5
    local KEEP_FIELDS = { "stellarity_x_chips", "stellarity_x_mult", "stellarity_link", "stellarity_ripe" }

    SMODS.Atlas({ key = "Freeze", path = "Freeze.png", px = 71, py = 95 })

    SMODS.Enhancement({
        key = "freeze",
        atlas = "Freeze",
        pos = { x = 0, y = 0 },
        config = {},
        weight = 0,
        discovered = true,
        unlocked = true,
        loc_txt = {
            name = "Freeze",
            text = { "{X:chips,C:white}X1.5{} Chips", "while this card stays", "{C:attention}in hand{}" },
        },
    })

    Stellarity.add_calc(function(context)
        local other = context.other_card
        if
            context.individual
            and context.cardarea == G.hand
            and not context.end_of_round
            and other
            and other.config.center.key == FREEZE_KEY
            and not other.debuff
        then
            return { x_chips = FREEZE_X_CHIPS, card = other }
        end
    end)

    -- Permafrost Cube --
    Stellarity.add_calc(function(context)
        if not (context.before and G.hand and G.hand.cards) then
            return
        end
        local cube = Stellarity.owned_item(CUBE_KEY)
        if not cube then
            return
        end
        local list = {}
        for _, card in ipairs(G.hand.cards) do
            if card.config.center.key ~= FREEZE_KEY then
                list[#list + 1] = card
            end
        end
        if #list == 0 then
            return
        end
        local target = pseudorandom_element(list, pseudoseed("stellarity_permafrost_cube"))
        local saved = {}
        for _, field in ipairs(KEEP_FIELDS) do
            saved[field] = target.ability[field]
        end
        target:set_ability(G.P_CENTERS[FREEZE_KEY])
        for field, value in pairs(saved) do
            target.ability[field] = value
        end
        G.E_MANAGER:add_event(Event({
            trigger = "after",
            delay = 0.2,
            func = function()
                if not target.REMOVED then
                    target:juice_up(0.6, 0.4)
                    play_sound("glass" .. math.random(1, 6), 0.9 + math.random() * 0.2, 0.6)
                end
                return true
            end,
        }))
        return { message = "Frozen!", colour = G.C.CHIPS, card = cube }
    end)

    -- Suspicious Mushroom --
    local function visible_hands()
        local list = {}
        for name, hand in pairs(G.GAME.hands) do
            if hand.visible then
                list[#list + 1] = name
            end
        end
        table.sort(list)
        return list
    end

    Stellarity.mushroom_can_use = function()
        return G.GAME and G.GAME.hands and #visible_hands() > 0
    end

    Stellarity.mushroom_use = function(card)
        if not Stellarity.mushroom_can_use() then
            return false
        end
        local hand = pseudorandom_element(visible_hands(), pseudoseed("stellarity_mushroom_hand"))
        local data = G.GAME.hands[hand]
        update_hand_text(
            { sound = "button", volume = 0.7, pitch = 0.8, delay = 0.3 },
            { handname = localize(hand, "poker_hands"), chips = data.chips, mult = data.mult, level = data.level }
        )
        level_up_hand(card, hand, false, 2)
        update_hand_text(
            { sound = "button", volume = 0.7, pitch = 1.1, delay = 0 },
            { mult = 0, chips = 0, handname = "", level = "" }
        )
        return true
    end

    -- Box of Chocolate --
    Stellarity.chocolate_can_use = function()
        return G.GAME and G.STATE == G.STATES.SELECTING_HAND
    end

    Stellarity.chocolate_use = function(card)
        if not Stellarity.chocolate_can_use() then
            return false
        end
        ease_discard(1)
        card_eval_status_text(card, "extra", nil, nil, nil, { message = "+1 Discard", colour = G.C.RED })
        return true
    end

    -- Target Dice --
    Stellarity.dice_bonus = function()
        if not (G.GAME and G.GAME.blind and G.GAME.blind.in_blind and G.GAME.current_round) then
            return 0
        end
        if not Stellarity.owned_item(DICE_KEY) then
            return 0
        end
        return math.max(0, G.GAME.current_round.discards_left or 0)
    end

    local base_dice_update = Game.update
    function Game:update(dt)
        base_dice_update(self, dt)
        if G.STAGE ~= G.STAGES.RUN or not (G.GAME and G.GAME.probabilities) then
            return
        end
        local want = Stellarity.dice_bonus() + Stellarity.evergreen_bonus()
        local have = G.GAME.stellarity_dice_bonus or 0
        if math.abs(want - have) > 0.0001 then
            local value = (G.GAME.probabilities.normal or 1) + (want - have)
            G.GAME.probabilities.normal = math.floor(value * 10000 + 0.5) / 10000
            G.GAME.stellarity_dice_bonus = want
        end
    end
end

do
    Stellarity = Stellarity or {}

    local CANDY_KEY = "c_stellarity_rock_candy_ring"
    local CHIPS_RING_KEY = "c_stellarity_ring_of_chips"
    local CHAIN_KEY = "c_stellarity_gamblers_chain"
    local ANKLET_KEY = "c_stellarity_anklet_imprisoned"
    local CHIPS_RING_GAIN = 2
    local CHAIN_ODDS = 5
    local ANKLET_COST = 1
    local ANKLET_PAYOUT = 3

    Stellarity.candy_rolls = {}
    Stellarity.cash_cards = {}

    local base_get_chip_bonus = Card.get_chip_bonus
    function Card:get_chip_bonus(...)
        if G.STATE == G.STATES.HAND_PLAYED and Stellarity.cash_cards[self] then
            return 0
        end
        return base_get_chip_bonus(self, ...)
    end

    local function clear_scoring_state()
        Stellarity.candy_rolls = {}
        Stellarity.cash_cards = {}
    end

    local function live_cards(context)
        local list = {}
        for _, card in ipairs(context.scoring_hand or {}) do
            if not card.debuff then
                list[#list + 1] = card
            end
        end
        return list
    end

    -- Reset --
    Stellarity.add_calc(function(context)
        if context.before or context.after or context.end_of_round or context.setting_blind then
            clear_scoring_state()
        end
    end)

    -- Rock Candy Ring --
    Stellarity.add_calc(function(context)
        if not (context.before and context.scoring_hand) then
            return
        end
        if not Stellarity.owned_item(CANDY_KEY) then
            return
        end
        for _, card in ipairs(live_cards(context)) do
            Stellarity.candy_rolls[card] = pseudorandom(pseudoseed("stellarity_rock_candy"), 2, 50)
        end
    end)

    Stellarity.add_calc(function(context)
        local other = context.other_card
        if not (context.individual and context.cardarea == G.play and other) then
            return
        end
        local value = Stellarity.candy_rolls[other]
        if not value or Stellarity.cash_cards[other] then
            return
        end
        local ring = Stellarity.owned_item(CANDY_KEY)
        if ring then
            return { chips = value, card = other }
        end
    end)

    -- Gambler's Chain --
    Stellarity.gambler_numerator = function()
        local normal = G.GAME and G.GAME.probabilities and G.GAME.probabilities.normal or 1
        return string.format("%g", normal)
    end

    Stellarity.add_calc(function(context)
        if not (context.before and context.scoring_hand) then
            return
        end
        local chain = Stellarity.owned_item(CHAIN_KEY)
        if not chain then
            return
        end
        local normal = G.GAME.probabilities and G.GAME.probabilities.normal or 1
        if pseudorandom(pseudoseed("stellarity_gamblers_chain")) >= normal / CHAIN_ODDS then
            return
        end
        local any = false
        for _, card in ipairs(live_cards(context)) do
            local value = math.floor((base_get_chip_bonus(card) or 0) + (Stellarity.candy_rolls[card] or 0))
            if value > 0 then
                Stellarity.cash_cards[card] = value
                any = true
            end
        end
        if any then
            return { message = "Cashed Out!", colour = G.C.MONEY, card = chain }
        end
    end)

    Stellarity.add_calc(function(context)
        local other = context.other_card
        if not (context.individual and context.cardarea == G.play and other) then
            return
        end
        local value = Stellarity.cash_cards[other]
        if value and value > 0 then
            return { dollars = value, card = other }
        end
    end)

    -- Ring of Chips --
    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local ring = Stellarity.owned_item(CHIPS_RING_KEY)
        if not ring then
            return
        end
        local extra = ring.ability.extra
        local effect
        if Stellarity.played_hand_is(context, "High Card") then
            extra.ring_chips = (extra.ring_chips or 0) + CHIPS_RING_GAIN
            effect = { message = "+" .. CHIPS_RING_GAIN, colour = G.C.CHIPS, card = ring }
        end
        if (extra.ring_chips or 0) > 0 then
            local give = { chips = extra.ring_chips, card = ring }
            if effect then
                effect.extra = give
            else
                effect = give
            end
        end
        return effect
    end)

    -- Anklet of The Imprisoned --
    Stellarity.add_calc(function(context)
        local other = context.other_card
        if not (context.individual and context.cardarea == G.play and other) then
            return
        end
        if not Stellarity.owned_item(ANKLET_KEY) then
            return
        end
        return { dollars = -ANKLET_COST, card = other }
    end)

    local base_eval_row = add_round_eval_row
    if base_eval_row then
        function add_round_eval_row(config)
            if
                config
                and type(config.dollars) == "number"
                and config.dollars > 0
                and Stellarity.owned_item(ANKLET_KEY)
            then
                config.dollars = config.dollars * ANKLET_PAYOUT
                if config.name == "bottom" then
                    Stellarity.anklet_total = config.dollars
                end
            end
            return base_eval_row(config)
        end
    end

    local base_cash_out = G.FUNCS.cash_out
    if base_cash_out then
        G.FUNCS.cash_out = function(e)
            if Stellarity.anklet_total and G.GAME and G.GAME.current_round then
                G.GAME.current_round.dollars = Stellarity.anklet_total
            end
            Stellarity.anklet_total = nil
            return base_cash_out(e)
        end
    end
end

do
    Stellarity = Stellarity or {}

    local BLOOD_KEY = "c_stellarity_bloodstones"
    local BLOOD_ODDS = 2

    local TO_MULT = {
        chips = "mult",
        h_chips = "h_mult",
        chip_mod = "mult_mod",
        x_chips = "mult",
        xchips = "mult",
        Xchip_mod = "mult_mod",
        h_x_chips = "h_mult",
        x_mult = "mult",
        xmult = "mult",
        Xmult = "mult",
        Xmult_mod = "mult_mod",
        x_mult_mod = "mult_mod",
        h_x_mult = "h_mult",
    }
    local MULTIPLICATIVE = {
        x_chips = true,
        xchips = true,
        Xchip_mod = true,
        h_x_chips = true,
        x_mult = true,
        xmult = true,
        Xmult = true,
        Xmult_mod = true,
        x_mult_mod = true,
        h_x_mult = true,
    }

    Stellarity.bloodstones_active = function()
        return G.GAME and G.GAME.stellarity_bloodstones_active and Stellarity.owned_item(BLOOD_KEY) and true or false
    end

    Stellarity.add_calc(function(context)
        if context.end_of_round and not context.individual and not context.repetition then
            if G.GAME then
                G.GAME.stellarity_bloodstones_active = false
            end
            return
        end
        if not context.setting_blind then
            return
        end
        G.GAME.stellarity_bloodstones_active = false
        local stones = Stellarity.owned_item(BLOOD_KEY)
        if not stones then
            return
        end
        local normal = G.GAME.probabilities and G.GAME.probabilities.normal or 1
        if pseudorandom(pseudoseed("stellarity_bloodstones")) < normal / BLOOD_ODDS then
            G.GAME.stellarity_bloodstones_active = true
            return { message = "Bloodstones!", colour = G.C.RED, card = stones }
        end
        return { message = "Dormant", colour = G.C.UI and G.C.UI.TEXT_INACTIVE or G.C.WHITE, card = stones }
    end)

    if SMODS and SMODS.calculate_individual_effect then
        local base_individual = SMODS.calculate_individual_effect
        function SMODS.calculate_individual_effect(effect, scored_card, key, amount, ...)
            local target = TO_MULT[key]
            if target and Stellarity.bloodstones_active() and not (MULTIPLICATIVE[key] and amount == 1) then
                key = target
            end
            return base_individual(effect, scored_card, key, amount, ...)
        end
    end
end

do
    Stellarity = Stellarity or {}

    local function owned(key)
        return Stellarity.owned_item(key)
    end

    local CHALICE_KEY = "c_stellarity_blood_chalice"
    local CHALICE_RETRIGGERS = 2
    local XMULT_KEYS = { "x_mult", "xmult", "Xmult", "Xmult_mod", "x_mult_mod" }

    local function has_xmult(effect, depth)
        depth = depth or 0
        if type(effect) ~= "table" or depth > 10 then
            return false
        end
        for _, key in ipairs(XMULT_KEYS) do
            local v = effect[key]
            if type(v) == "number" and v ~= 1 then
                return true
            end
        end
        return has_xmult(effect.extra, depth + 1)
    end

    local base_calculate_joker = Card.calculate_joker
    local retriggering = false
    function Card:calculate_joker(context)
        local ret, trig = base_calculate_joker(self, context)
        if retriggering or type(ret) ~= "table" or not context or context.blueprint or not has_xmult(ret) then
            return ret, trig
        end
        if not owned(CHALICE_KEY) then
            return ret, trig
        end
        retriggering = true
        local ok, err = pcall(function()
            local tail = ret
            while type(tail.extra) == "table" do
                tail = tail.extra
            end
            for _ = 1, CHALICE_RETRIGGERS do
                local again = base_calculate_joker(self, context)
                if type(again) ~= "table" or again == ret then
                    break
                end
                local mark = { message = localize("k_again_ex"), colour = G.C.RED, message_card = self }
                tail.extra = mark
                mark.extra = again
                tail = again
                while type(tail.extra) == "table" do
                    tail = tail.extra
                end
            end
        end)
        retriggering = false
        return ret, trig
    end

    local ECHO_KEY = "c_stellarity_echo_chamber"
    local ECHO_PER_HAND = 0.5

    Stellarity.echo_value = function()
        local hands = G.GAME and G.GAME.current_round and G.GAME.current_round.hands_left or 0
        return 1 + ECHO_PER_HAND * math.max(0, hands)
    end

    Stellarity.add_calc(function(context)
        if not context.joker_main then
            return
        end
        local item = owned(ECHO_KEY)
        if not item then
            return
        end
        local x = Stellarity.echo_value()
        if x <= 1 then
            return
        end
        return { x_chips = x, card = item }
    end)

    local EYE_KEY = "c_stellarity_devils_eye"
    local EYE_GAIN = 1.1

    local PERSIST_FIELDS = { "stellarity_x_chips", "stellarity_x_mult", "stellarity_link", "stellarity_ripe" }
    local base_set_ability = Card.set_ability
    function Card:set_ability(center, initial, ...)
        local saved
        if not initial and self.playing_card and self.ability then
            for _, field in ipairs(PERSIST_FIELDS) do
                local value = self.ability[field]
                if value ~= nil then
                    saved = saved or {}
                    saved[field] = value
                end
            end
        end
        local ret = base_set_ability(self, center, initial, ...)
        if saved and self.ability then
            for field, value in pairs(saved) do
                self.ability[field] = value
            end
        end
        return ret
    end

    local base_discard = G.FUNCS.discard_cards_from_highlighted
    G.FUNCS.discard_cards_from_highlighted = function(e, hook)
        local ok, err = pcall(function()
            if hook or not (G.GAME and G.hand and G.hand.highlighted and #G.hand.highlighted > 0) then
                return
            end
            if (G.GAME.current_round.discards_left or 0) <= 0 then
                return
            end
            local eye = G.GAME.stellarity_eye or {}
            G.GAME.stellarity_eye = eye
            if not owned(EYE_KEY) then
                return
            end
            if eye.round == G.GAME.round then
                return
            end
            eye.round = G.GAME.round
            local count = #G.hand.highlighted
            if G.discard and G.discard.config and G.play then
                count = math.min(count, G.discard.config.card_limit - #G.play.cards)
            end
            for i = 1, count do
                local target = G.hand.highlighted[i]
                if target and target.ability then
                    local perma = target.ability.perma_x_mult or 0
                    local total = (perma + 1) * EYE_GAIN - 1
                    if type(total) == "number" then
                        total = math.floor(total * 1e6 + 0.5) / 1e6
                    end
                    target.ability.perma_x_mult = total
                    G.E_MANAGER:add_event(Event({
                        trigger = "after",
                        delay = 0.1,
                        func = function()
                            if not target.REMOVED then
                                card_eval_status_text(
                                    target,
                                    "extra",
                                    nil,
                                    nil,
                                    nil,
                                    { message = "X" .. EYE_GAIN .. " Mult", colour = G.C.MULT }
                                )
                                target:juice_up(0.5, 0.4)
                            end
                            return true
                        end,
                    }))
                end
            end
        end)
        return base_discard(e, hook)
    end

    Stellarity.add_calc(function(context)
        local other = context.other_card
        if
            context.individual
            and context.cardarea == G.play
            and other
            and (other.ability.stellarity_x_mult or 1) > 1
        then
            return { x_mult = other.ability.stellarity_x_mult, card = other }
        end
    end)
end
