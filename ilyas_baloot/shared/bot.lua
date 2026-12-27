-- Plays for an empty seat and gives the hints of the teaching mode. It only knows what a player at that seat knows.

Bot = {}

local suitOf, rankOf = Rules.suit, Rules.rank
local ACE, KING, TEN, NINE, JACK = 8, 7, 4, 3, 5

local function split(cards)
    local suits = { {}, {}, {}, {} }
    for _, card in ipairs(cards) do
        local list = suits[suitOf(card)]
        list[#list + 1] = card
    end
    return suits
end

local function has(cards, rank)
    for _, card in ipairs(cards) do if rankOf(card) == rank then return true end end
    return false
end

-- ── Bidding ──────────────────────────────────────────────────────────────────

-- How good is this hand with `trump`? About 1 for every trick it should make.
local function hokmValue(cards, trump)
    local suits, value = split(cards), 0
    local mine = suits[trump]
    if has(mine, JACK) then value = value + 1.7 end
    if has(mine, NINE) then value = value + (has(mine, JACK) and 1.2 or 0.7) end
    if has(mine, ACE) then value = value + 0.6 end
    value = value + math.max(0, #mine - 2) * 0.75
    for suit = 1, 4 do
        if suit ~= trump then
            local list = suits[suit]
            if has(list, ACE) then value = value + 0.9 end
            if has(list, TEN) and (has(list, ACE) or #list >= 2) then value = value + 0.35 end
            if #list == 0 and #mine >= 3 then value = value + 0.4 end
        end
    end
    return #mine >= 3 and value or value - 1.5
end

local function sunValue(cards)
    local suits, value = split(cards), 0
    for suit = 1, 4 do
        local list = suits[suit]
        if has(list, ACE) then
            value = value + 1.1 + (has(list, TEN) and 0.9 or 0) + math.max(0, #list - 2) * 0.3
        elseif has(list, TEN) then
            value = value + (#list >= 2 and 0.5 or 0.2)
        end
        if has(list, KING) then value = value + 0.25 end
    end
    for _, one in ipairs(Rules.projects(cards, nil)) do value = value + one.points / 10 end
    return value
end

function Bot.say(view)
    local can = {}
    for _, option in ipairs(view.options) do can[option] = true end
    if view.phase == 'raise' then
        if view.mode == 'sun' then return sunValue(view.hand) > 4.4 and view.options[2] or 'pass' end
        local value, need = hokmValue(view.hand, view.trump), ({ 4.1, 6.4, 5.6, 8.2 })[view.level]
        return value > need and view.options[2] or 'pass', value > need and #split(view.hand)[view.trump] < 3
    end
    local with = { view.up }
    for _, card in ipairs(view.hand) do with[#with + 1] = card end
    if can.sun and sunValue(with) >= 3.7 then return 'sun' end
    if can.ashkal and rankOf(view.up) == ACE and sunValue(view.hand) >= 2.9 then return 'ashkal' end
    if can.hokm then
        if view.phase == 'bid1' then
            if hokmValue(with, suitOf(view.up)) >= 3.0 then return 'hokm' end
        else
            local best, suit = 0, nil
            for one = 1, 4 do
                local value = one ~= suitOf(view.up) and hokmValue(with, one) or 0
                if value > best then best, suit = value, one end
            end
            if best >= 2.7 then return 'hokm', suit end
        end
    end
    return 'pass'
end

-- ── Playing ──────────────────────────────────────────────────────────────────

local function pick(cards, rate)
    local best, top
    for _, card in ipairs(cards) do
        local value = rate(card)
        if not top or value > top then best, top = card, value end
    end
    return best
end

function Bot.card(view)
    local legal, trump, trick, me = view.legal, view.trump, view.trick, view.seat
    if #legal == 1 then return legal[1] end
    local mine, suits = {}, split(view.hand)
    for _, card in ipairs(view.hand) do mine[card] = true end
    local onTable = {}
    for _, one in ipairs(trick) do onTable[one.card] = true end
    local function points(card) return Rules.points(card, trump) end
    -- cards that could still beat this one inside its suit, held by somebody else
    local function above(card)
        local count = 0
        for rank = 1, 8 do
            local other = Rules.card(suitOf(card), rank)
            if other ~= card and not mine[other] and not view.played[other] and not onTable[other] and Rules.power(other, trump) > Rules.power(card, trump) then count = count + 1 end
        end
        return count
    end
    local function outside(suit)
        local count = 0
        for rank = 1, 8 do
            local card = Rules.card(suit, rank)
            if not mine[card] and not view.played[card] and not onTable[card] then count = count + 1 end
        end
        return count
    end

    if #trick == 0 then
        local ours = Rules.team(view.declarer) == Rules.team(me)
        local danger = trump and outside(trump) or 0
        return pick(legal, function(card)
            local suit, sure = suitOf(card), above(card) == 0
            if trump and suit == trump then
                if not ours or danger == 0 then return -20 - points(card) end
                return sure and 40 + danger * 3 or 6 - points(card)
            end
            if sure then
                if not trump then return 60 + points(card) + #suits[suit] * 2 end
                -- an ace only runs while the others still have to follow
                return (outside(suit) >= 3 or danger == 0) and 34 + points(card) or 4
            end
            local value = 12 - points(card) * 1.4 + #suits[suit] * (trump and -0.5 or 1.6)
            if rankOf(card) == TEN then value = value - 14 end
            return value
        end)
    end

    local best = Rules.winning(trick, trump)
    local last = #trick == 3
    local mate = best.seat == Rules.partner(me)
    local wins, rest = {}, {}
    for _, card in ipairs(legal) do
        local list = Rules.beats(card, best.card, trump) and wins or rest
        list[#list + 1] = card
    end
    -- what is thrown away: few points first, never the guard of a ten, keep sure cards
    local function waste(card)
        local value = -points(card) * 2 - Rules.power(card, trump)
        if trump and suitOf(card) == trump then value = value - 12 end
        if above(card) == 0 then value = value - 14 end
        if #suits[suitOf(card)] == 2 and has(suits[suitOf(card)], TEN) and rankOf(card) ~= TEN then value = value - 6 end
        return value
    end
    -- what is given to the partner: many points, but not a card that still wins by itself
    local function feed(card)
        local value = points(card) * 2
        if trump and suitOf(card) == trump then value = value - 40 end
        if above(card) == 0 and #view.hand > 2 and suitOf(card) ~= suitOf(trick[1].card) then value = value - 16 end
        return value
    end

    if mate then
        local safe = last or above(best.card) == 0 and (not trump or suitOf(best.card) == trump or outside(trump) == 0)
        if safe then return pick(#rest > 0 and rest or legal, feed) end
        if not last and #wins > 0 and not trump then
            local sure = pick(wins, function(card) return above(card) == 0 and points(card) or -100 end)
            if above(sure) == 0 and points(best.card) < 10 then return sure end
        end
        return pick(#rest > 0 and rest or legal, waste)
    end
    if #wins > 0 then
        if last then
            return pick(wins, function(card)
                if trump and suitOf(card) == trump then return -Rules.power(card, trump) end
                return points(card)
            end)
        end
        local sum = 0
        for _, one in ipairs(trick) do sum = sum + points(one.card) end
        local sure = pick(wins, function(card)
            local value = above(card) == 0 and 50 or 0
            if trump and suitOf(card) == trump then return value - Rules.power(card, trump) end
            return value - (above(card) > 0 and points(card) * 3 or 0)
        end)
        if above(sure) == 0 or trump and suitOf(sure) == trump or sum >= 10 and points(sure) < 10 then return sure end
    end
    return pick(#rest > 0 and rest or legal, waste)
end
