-- The rules of Saudi baloot. Nothing in here knows about the game world, so it can be tested on its own.
-- Cards are 1..32: suit = 1 spades, 2 hearts, 3 diamonds, 4 clubs; rank = 1..8 for 7 8 9 10 J Q K A.
-- Seats are 1..4. The next seat sits on the right hand, partners are 1+3 and 2+4.

Rules = {}

local SEVEN, EIGHT, NINE, TEN, JACK, QUEEN, KING, ACE = 1, 2, 3, 4, 5, 6, 7, 8
local PLAIN_POINTS = { [SEVEN] = 0, [EIGHT] = 0, [NINE] = 0, [JACK] = 2, [QUEEN] = 3, [KING] = 4, [TEN] = 10, [ACE] = 11 }
local TRUMP_POINTS = { [SEVEN] = 0, [EIGHT] = 0, [QUEEN] = 3, [KING] = 4, [TEN] = 10, [ACE] = 11, [NINE] = 14, [JACK] = 20 }
local PLAIN_POWER = { [SEVEN] = 1, [EIGHT] = 2, [NINE] = 3, [JACK] = 4, [QUEEN] = 5, [KING] = 6, [TEN] = 7, [ACE] = 8 }
local TRUMP_POWER = { [SEVEN] = 1, [EIGHT] = 2, [QUEEN] = 3, [KING] = 4, [TEN] = 5, [ACE] = 6, [NINE] = 7, [JACK] = 8 }

Rules.TARGET = 152

function Rules.suit(card) return math.floor((card - 1) / 8) + 1 end
function Rules.rank(card) return (card - 1) % 8 + 1 end
function Rules.card(suit, rank) return (suit - 1) * 8 + rank end
function Rules.right(seat) return seat % 4 + 1 end
function Rules.partner(seat) return (seat + 1) % 4 + 1 end
function Rules.team(seat) return (seat - 1) % 2 + 1 end

local suitOf, rankOf, right, partner, team = Rules.suit, Rules.rank, Rules.right, Rules.partner, Rules.team

function Rules.points(card, trump)
    return (suitOf(card) == trump and TRUMP_POINTS or PLAIN_POINTS)[rankOf(card)]
end

-- How strong a card is inside its own suit.
function Rules.power(card, trump)
    return (suitOf(card) == trump and TRUMP_POWER or PLAIN_POWER)[rankOf(card)]
end

-- Does `card` take the trick from `best`? `trump` is nil in sun.
function Rules.beats(card, best, trump)
    if suitOf(card) == suitOf(best) then return Rules.power(card, trump) > Rules.power(best, trump) end
    return suitOf(card) == trump
end

-- The play that wins so far: { seat, card }
function Rules.winning(trick, trump)
    local best = trick[1]
    for i = 2, #trick do
        if Rules.beats(trick[i].card, best.card, trump) then best = trick[i] end
    end
    return best
end

local function filter(cards, test)
    local out = {}
    for _, card in ipairs(cards) do if test(card) then out[#out + 1] = card end end
    return out
end

-- Every card that may be played now.
-- `ekka`: the partner led the highest card left of its suit. `locked`: trumps may not be led.
function Rules.legal(hand, trick, trump, seat, ekka, locked)
    local function isTrump(card) return suitOf(card) == trump end
    if #trick == 0 then
        if trump and locked then
            local plain = filter(hand, function(card) return not isTrump(card) end)
            if #plain > 0 then return plain end
        end
        return filter(hand, function() return true end)
    end

    local led = suitOf(trick[1].card)
    local same = filter(hand, function(card) return suitOf(card) == led end)
    if not trump then return #same > 0 and same or filter(hand, function() return true end) end

    local best = Rules.winning(trick, trump)
    local mate = best.seat == partner(seat)
    local function higher(cards) return filter(cards, function(card) return Rules.beats(card, best.card, trump) end) end

    if #same > 0 then
        if led ~= trump or mate then return same end
        local over = higher(same)
        return #over > 0 and over or same
    end

    local trumps = filter(hand, isTrump)
    local any = filter(hand, function() return true end)
    if #trumps == 0 then return any end
    if mate then
        if #trick == 3 or ekka or rankOf(best.card) == ACE then return any end
        return trumps
    end
    local over = higher(trumps)
    return #over > 0 and over or any
end

-- ── Projects ─────────────────────────────────────────────────────────────────

-- kind -> { points in hokm, points in sun, order when two are compared }
local WORTH = { fourhundred = { 0, 40, 4 }, hundred = { 10, 20, 3 }, fifty = { 5, 10, 2 }, sira = { 2, 4, 1 } }

local function apart(a, b)
    for _, x in ipairs(a.cards) do for _, y in ipairs(b.cards) do if x == y then return false end end end
    return true
end

-- Is project a better than b? 0 = the same.
local function compare(a, b)
    local x, y = WORTH[a.kind][3], WORTH[b.kind][3]
    if x ~= y then return x - y end
    if a.four ~= b.four then return a.four and 1 or -1 end
    return a.top - b.top
end

-- The best one or two projects of a hand: { kind, points, cards, four, top }
function Rules.projects(hand, trump)
    local has, all = {}, {}
    for _, card in ipairs(hand) do has[card] = true end
    local function add(kind, cards, four, top)
        all[#all + 1] = { kind = kind, points = WORTH[kind][trump and 1 or 2], cards = cards, four = four, top = top }
    end
    for rank = TEN, ACE do
        local cards = {}
        for suit = 1, 4 do if has[Rules.card(suit, rank)] then cards[#cards + 1] = Rules.card(suit, rank) end end
        if #cards == 4 then add(rank == ACE and not trump and 'fourhundred' or 'hundred', cards, true, rank) end
    end
    for suit = 1, 4 do
        for from = SEVEN, QUEEN do
            local cards = {}
            for rank = from, math.min(ACE, from + 4) do
                if not has[Rules.card(suit, rank)] then break end
                cards[#cards + 1] = Rules.card(suit, rank)
                local kind = ({ [3] = 'sira', [4] = 'fifty', [5] = 'hundred' })[#cards]
                if kind then
                    local copy = {}
                    for i, card in ipairs(cards) do copy[i] = card end
                    add(kind, copy, false, rank)
                end
            end
        end
    end
    -- the pair (or the single one) with the most points; with equal points the one whose best is better
    local best, sum = {}, -1
    local function try(list)
        table.sort(list, function(a, b) return compare(a, b) > 0 end)
        local points = 0
        for _, one in ipairs(list) do points = points + one.points end
        if points > sum or points == sum and compare(list[1], best[1]) > 0 then best, sum = list, points end
    end
    for i, one in ipairs(all) do
        try({ one })
        for j = i + 1, #all do if apart(one, all[j]) then try({ one, all[j] }) end end
    end
    return best
end

-- ── Counting ─────────────────────────────────────────────────────────────────

-- hand = { trump (nil in sun), declarer, level (1 none, 2 double, 3 triple, 4 four, 5 gahwa), raiser (seat of the last raise),
--          points = { a, b }, tricks = { a, b }, projects = { a, b }, baloot = { a, b } }
function Rules.count(hand)
    local sun = not hand.trump
    local buyer = team(hand.declarer)
    local result = { gained = { 0, 0 }, cards = { 0, 0 }, projects = hand.projects, baloot = hand.baloot, points = hand.points, buyer = buyer }
    local times = math.min(hand.level, 4)
    local doubled = hand.level > 1

    for side = 1, 2 do
        if hand.tricks[side] == 8 then
            result.kaboot = side
            result.winner = side
            result.cards[side] = (sun and 44 or 25) * times
            result.gained[side] = result.cards[side] + hand.projects[side] * (doubled and 2 or 1) + hand.baloot[side]
            result.match = hand.level == 5 and side or nil
            return result
        end
    end

    local claim = doubled and team(hand.raiser) or buyer -- the side that has to prove it
    local other = 3 - claim
    local raw = hand.points[other]
    local unit = raw % 10
    local full = sun and 26 or 16
    if sun then
        result.cards[other] = (unit == 5 and raw or math.floor(raw / 10 + 0.5) * 10) / 5
    else
        result.cards[other] = math.floor(raw / 10) + (unit > 5 and 1 or 0)
    end
    result.cards[claim] = full - result.cards[other]

    local function total(side) return result.cards[side] + hand.projects[side] + hand.baloot[side] end
    local winner
    if total(claim) ~= total(other) then
        winner = total(claim) > total(other) and claim or other
    elseif sun then
        winner = unit >= 1 and unit <= 4 and other or claim
    else
        winner = unit >= 2 and unit <= 5 and other or claim
    end
    result.winner = winner

    local projects, baloot = hand.projects[1] + hand.projects[2], hand.baloot[1] + hand.baloot[2]
    if doubled then
        result.gained[winner] = full * times + projects * 2 + baloot
        result.match = hand.level == 5 and winner or nil
    elseif winner == buyer then
        result.gained[1], result.gained[2] = total(1), total(2)
    else
        result.gained[winner] = full + projects + baloot
        result.lost = true
    end
    return result
end

-- ── One match ────────────────────────────────────────────────────────────────

local Match = {}
Match.__index = Match

-- `random(n)` gives a whole number from 1 to n.
function Rules.new(random, dealer)
    return setmetatable({ random = random, dealer = dealer or random(4), score = { 0, 0 }, sheet = {}, phase = 'idle', hand = 0 }, Match)
end

local function say(self, kind, data)
    data = data or {}
    data.type = kind
    self.events[#self.events + 1] = data
end

local function order(self)
    local list, seat = {}, self.dealer
    for i = 1, 4 do
        seat = right(seat)
        list[i] = seat
    end
    return list
end

local function give(self, seat, count)
    for _ = 1, count do self.hands[seat][#self.hands[seat] + 1] = table.remove(self.deck) end
end

function Match:deal()
    self.events = self.events or {}
    self.hand = self.hand + 1
    self.deck, self.hands = {}, { {}, {}, {}, {} }
    for card = 1, 32 do self.deck[card] = card end
    for i = 32, 2, -1 do
        local j = self.random(i)
        self.deck[i], self.deck[j] = self.deck[j], self.deck[i]
    end
    self.order = order(self)
    for _, count in ipairs({ 3, 2 }) do for _, seat in ipairs(self.order) do give(self, seat, count) end end
    self.up = table.remove(self.deck)
    self.trump, self.declarer, self.mode, self.taker = nil, nil, nil, nil
    self.level, self.raiser, self.locked = 1, nil, false
    self.trick, self.played, self.turns = {}, {}, 0
    self.points, self.tricks = { 0, 0 }, { 0, 0 }
    self.projects, self.shown, self.baloot = {}, nil, { 0, 0 }
    self.half, self.ekka = {}, false
    self.phase, self.at, self.turn = 'bid1', 1, self.order[1]
    say(self, 'deal', { dealer = self.dealer, up = self.up, hand = self.hand })
end

-- What the seat may say now, outside of playing cards.
function Match:options(seat)
    if seat ~= self.turn then return {} end
    if self.phase == 'bid1' then
        return self.at >= 3 and { 'pass', 'hokm', 'sun', 'ashkal' } or { 'pass', 'hokm', 'sun' }
    elseif self.phase == 'bid2' then
        return { 'pass', 'hokm', 'sun' }
    elseif self.phase == 'over1' then
        return { 'pass', 'sun' }
    elseif self.phase == 'raise' then
        return { 'pass', ({ 'double', 'triple', 'four', 'gahwa' })[self.level] }
    end
    return {}
end

-- Everybody has spoken: the rest of the cards go out.
local function settle(self)
    local bid = self.bid
    self.mode = bid.trump and 'hokm' or 'sun'
    self.trump, self.declarer = bid.trump, bid.ashkal and partner(bid.seat) or bid.seat
    self.taker = self.declarer
    say(self, 'contract', { seat = self.declarer, by = bid.seat, mode = self.mode, trump = self.trump, ashkal = bid.ashkal })
    self.hands[self.taker][#self.hands[self.taker] + 1] = self.up
    for _, seat in ipairs(self.order) do give(self, seat, seat == self.taker and 2 or 3) end
    self.up = nil
    say(self, 'rest', { taker = self.taker })

    -- who may double: in sun only the side that is still under 100 while the other one is over it
    self.ask = {}
    local foe = 3 - team(self.declarer)
    if self.trump or self.score[foe] < 100 and self.score[3 - foe] > 100 then
        for _, seat in ipairs(self.order) do if team(seat) == foe then self.ask[#self.ask + 1] = seat end end
    end
    if #self.ask > 0 then self.phase, self.turn = 'raise', self.ask[1] else self:open() end
end

function Match:open()
    self.phase, self.turn, self.lead = 'play', self.order[1], self.order[1]
    for seat = 1, 4 do self.projects[seat] = Rules.projects(self.hands[seat], self.trump) end
    say(self, 'open', {})
end

-- The next one who may still take it over with sun.
local function askNext(self)
    table.remove(self.ask, 1)
    if #self.ask == 0 then return settle(self) end
    self.turn = self.ask[1]
end

local function contest(self, seats)
    self.ask = seats
    if #seats == 0 then return settle(self) end
    self.phase, self.turn = 'over1', seats[1]
end

function Match:bidding(seat, what, suit)
    if what == 'hokm' then
        local shown = suitOf(self.up)
        if self.phase == 'bid1' then suit = shown elseif type(suit) ~= 'number' or suit < 1 or suit > 4 or suit % 1 ~= 0 or suit == shown then return false end
    else
        suit = nil
    end
    say(self, 'bid', { seat = seat, what = what, suit = suit, round = self.phase == 'bid2' and 2 or 1 })

    if self.phase == 'over1' then
        if what == 'sun' then
            self.bid = { seat = seat }
            settle(self)
        else
            askNext(self)
        end
        return true
    end

    local at, second = self.at, self.phase == 'bid2'
    if what == 'pass' then
        if at < 4 then
            self.at, self.turn = at + 1, self.order[at + 1]
        elseif not second then
            self.phase, self.at, self.turn = 'bid2', 1, self.order[1]
            say(self, 'second', {})
        else
            say(self, 'thrown', {})
            self.dealer = right(self.dealer)
            self.phase = 'done'
        end
        return true
    end

    self.bid = { seat = seat, trump = suit, ashkal = what == 'ashkal' or nil }
    local ask = {}
    if what == 'hokm' then
        -- round one: everybody else may still say sun, from the right of the dealer on. Round two: only who comes after.
        for i, other in ipairs(self.order) do if other ~= seat and (not second or i > at) then ask[#ask + 1] = other end end
    elseif not second then
        -- sun: only who sits before him
        for i = 1, at - 1 do ask[#ask + 1] = self.order[i] end
    end
    contest(self, ask)
    return true
end

function Match:raising(seat, what, locked)
    if what == 'pass' then
        if self.level == 1 and self.ask[2] then
            table.remove(self.ask, 1)
            self.turn = self.ask[1]
        else
            self:open()
        end
        return true
    end
    self.level, self.raiser = self.level + 1, seat
    self.locked = (what == 'double' or what == 'four') and self.trump ~= nil and locked == true
    say(self, 'raise', { seat = seat, what = what, level = self.level, locked = self.locked })
    if not self.trump or self.level == 5 then
        self:open()
    elseif self.level == 2 or self.level == 4 then
        self.doubler = seat
        self.turn = self.declarer
    else
        self.turn = self.doubler
    end
    return true
end

function Match:legal(seat)
    if self.phase ~= 'play' or seat ~= self.turn then return {} end
    return Rules.legal(self.hands[seat], self.trick, self.trump, seat, self.ekka, self.locked)
end

-- The highest card that is left of its suit?
local function master(self, card)
    for rank = SEVEN, ACE do
        local other = Rules.card(suitOf(card), rank)
        if other ~= card and Rules.power(other, self.trump) > Rules.power(card, self.trump) and not self.played[other] then return false end
    end
    return true
end

-- After the first trick only the side with the best project may show what it has.
local function showProjects(self)
    local best, owner
    for _, seat in ipairs(self.order) do
        local mine = self.projects[seat][1]
        if mine and (not best or compare(mine, best) > 0) then best, owner = mine, team(seat) end
    end
    self.shown = { sum = { 0, 0 } }
    if not best then return end
    for _, seat in ipairs(self.order) do
        if team(seat) == owner and #self.projects[seat] > 0 then
            for _, one in ipairs(self.projects[seat]) do self.shown.sum[owner] = self.shown.sum[owner] + one.points end
            say(self, 'show', { seat = seat, projects = self.projects[seat] })
        end
    end
    self.shown.team = owner
end

-- King and queen of trump in one hand. Lost when they already count inside a shown hundred.
local function baloot(self, seat, card)
    if not self.trump or suitOf(card) ~= self.trump then return end
    local rank = rankOf(card)
    if rank ~= KING and rank ~= QUEEN then return end
    if self.half[self.trump] ~= seat then
        self.half[self.trump] = self.half[self.trump] or seat
        return
    end
    if self.shown and self.shown.team == team(seat) then
        for _, one in ipairs(self.projects[seat]) do
            if one.kind == 'hundred' then
                local king, queen = false, false
                for _, c in ipairs(one.cards) do
                    king, queen = king or c == Rules.card(self.trump, KING), queen or c == Rules.card(self.trump, QUEEN)
                end
                if king and queen or one.four and (king or queen) then return end
            end
        end
    end
    self.baloot[team(seat)] = 2
    return true
end

local function finish(self)
    local result = Rules.count({
        trump = self.trump, declarer = self.declarer, level = self.level, raiser = self.raiser,
        points = self.points, tricks = self.tricks, projects = self.shown.sum, baloot = self.baloot,
    })
    self.score[1], self.score[2] = self.score[1] + result.gained[1], self.score[2] + result.gained[2]
    self.sheet[#self.sheet + 1] = { result.gained[1], result.gained[2] }
    result.score = { self.score[1], self.score[2] }
    result.mode, result.trump, result.declarer, result.level = self.mode, self.trump, self.declarer, self.level
    say(self, 'result', result)
    self.dealer = right(self.dealer)
    self.phase = 'done'
    local winner = result.match
    if not winner and self.score[1] ~= self.score[2] and math.max(self.score[1], self.score[2]) >= Rules.TARGET then
        winner = self.score[1] > self.score[2] and 1 or 2
    end
    if winner then
        self.phase, self.winner = 'over', winner
        say(self, 'over', { winner = winner, score = { self.score[1], self.score[2] } })
    end
end

function Match:playing(seat, card, slam)
    local ok = false
    for _, one in ipairs(self:legal(seat)) do ok = ok or one == card end
    if not ok then return false end
    local hand = self.hands[seat]
    for i, one in ipairs(hand) do if one == card then table.remove(hand, i) break end end

    local first = #self.trick == 0
    if first then self.ekka = self.trump ~= nil and suitOf(card) ~= self.trump and rankOf(card) ~= ACE and master(self, card) end
    self.trick[#self.trick + 1] = { seat = seat, card = card }
    local words = {}
    if self.turns < 4 then for _, one in ipairs(self.projects[seat]) do words[#words + 1] = one.kind end end
    if first and self.ekka then words[#words + 1] = 'ekka' end
    if baloot(self, seat, card) then words[#words + 1] = 'baloot' end
    self.turns = self.turns + 1
    say(self, 'play', { seat = seat, card = card, slam = slam, words = words, n = #self.trick, left = #hand })

    if #self.trick < 4 then
        self.turn = right(seat)
        return true
    end
    local best = Rules.winning(self.trick, self.trump)
    local side, sum = team(best.seat), self.turns == 32 and 10 or 0
    for _, one in ipairs(self.trick) do
        sum = sum + Rules.points(one.card, self.trump)
        self.played[one.card] = true
    end
    self.points[side], self.tricks[side] = self.points[side] + sum, self.tricks[side] + 1
    say(self, 'trick', { seat = best.seat, points = sum, tricks = { self.tricks[1], self.tricks[2] }, last = self.turns == 32 })
    self.trick, self.ekka, self.turn, self.lead = {}, false, best.seat, best.seat
    if self.turns == 4 then showProjects(self) end
    if self.turns == 32 then finish(self) end
    return true
end

-- The one door for everything a seat does. Returns true when it was allowed.
function Match:act(seat, what, value, extra)
    if seat ~= self.turn then return false end
    if self.phase == 'play' then
        return what == 'card' and self:playing(seat, value, extra) or false
    end
    local allowed = false
    for _, option in ipairs(self:options(seat)) do allowed = allowed or option == what end
    if not allowed then return false end
    if self.phase == 'raise' then return self:raising(seat, what, value) end
    return self:bidding(seat, what, value)
end

-- What happened since the last time.
function Match:take()
    local events = self.events or {}
    self.events = {}
    return events
end

-- Only what this seat is allowed to know.
function Match:view(seat)
    return {
        seat = seat, hand = self.hands[seat], phase = self.phase, trump = self.trump, mode = self.mode, declarer = self.declarer,
        trick = self.trick, played = self.played, up = self.up, legal = self:legal(seat), options = self:options(seat),
        level = self.level, score = self.score, order = self.order,
    }
end
