-- The running game as pieces on the table. The server sends what happened, this file plays it one after the other.

Stage = { hands = { {}, {}, {}, {} }, trick = {}, piles = {}, deck = {}, people = {}, left = {} }

local PAD, TOP = Sets.PAD, Sets.TOP
local queue, working = {}, false
local serial = 0 -- grows with every new table picture, so old waits do nothing

local function after(time, work)
    local mine = serial
    SetTimeout(math.floor(time), function() if serial == mine and Stage.set then work() end end)
end

-- Stops everything that was still going to happen, also the words in the air and the shown projects.
local flying = {}
local function reset()
    serial = serial + 1
    queue = {}
    for prop in pairs(flying) do Props.drop(prop) end
    flying = {}
end

local function around(amount) return (math.random() - 0.5) * 2 * amount end
local function from(seat, ...) return Sets.from(Stage.set, seat, ...) end
local BIG = 1.4 -- cards on the table are a little bigger than in the hand, so everybody can read them
local function face(card) return ('bl_card_%02d'):format(card) end

-- ── Places on the table ──────────────────────────────────────────────────────

-- The corner of a seat for the deck and the won cards. The front right corner of the viewer belongs to the paper.
local function corner(seat, i, loose)
    local x = (seat - Stage.view) % 4 == 1 and 0.265 or -0.265
    return from(seat, x, -0.262, PAD + 0.001 + i * 0.0008, 0, 180, around(loose))
end
local function deckAt(seat, i) return corner(seat, i, 1.5) end
local function pileAt(seat, i) return corner(Rules.team(seat) == Rules.team(Stage.view) and Stage.view or seat, i, 7) end
local function playAt(seat, n) return from(seat, around(0.006), -0.112 + around(0.006), PAD + 0.0012 + n * 0.0013, 0, 0, around(7)) end

-- The fan in the left hand of somebody else, the backs towards the table. The last card stays between the fingers of the right hand.
local function fanAt(seat, i, n)
    local angle = 22 - (n - i) * math.min(7.5, 50 / math.max(n, 1))
    local f = Frame.mul(from(seat, 0, -0.81, 0.515, 62), Frame.at(0, 0, 0, 0, 0, -angle))
    return Frame.mul(f, Frame.at(0, 0.11, i * 0.0011))
end

local function holdAt(item)
    return function()
        if not View.f then return item.prop.f end
        if View.outside() then return fanAt(Stage.seat, item.i, item.n) end
        return View.hold(item.i, item.n, item.raise, item.close)
    end
end

-- ── Hands ────────────────────────────────────────────────────────────────────

local BY_COLOUR = { 1, 2, 4, 3 } -- black, red, black, red

local function sorted(items, trump)
    local place = {}
    for i, suit in ipairs(BY_COLOUR) do place[suit] = suit == trump and 0 or i end
    table.sort(items, function(a, b)
        local x, y = Rules.suit(a.card or 1), Rules.suit(b.card or 1)
        if x ~= y then return place[x] < place[y] end
        return Rules.power(a.card or 1, trump) > Rules.power(b.card or 1, trump)
    end)
end

function Stage.arrange(seat, time)
    local hand = Stage.hands[seat]
    local own = seat == Stage.seat
    if own then sorted(hand, Stage.trump) end
    for i, item in ipairs(hand) do
        item.i, item.n = i, #hand
        Props.go(item.prop, own and holdAt(item) or fanAt(seat, i, #hand), { time = time or 260, stay = own })
    end
    Stage.left[seat] = #hand
end

local function hold(seat, card, f)
    local item = { card = card, prop = Props.new(card and face(card) or 'bl_card_00', f), raise = 0, close = 0, i = 1, n = 1 }
    local hand = Stage.hands[seat]
    hand[#hand + 1] = item
    return item
end

-- ── Words and lights ─────────────────────────────────────────────────────────

local function towardsEye(f)
    local eye = GetFinalRenderedCamCoord()
    return { x = f.x, y = f.y, z = f.z, q = Frame.at(0, 0, 0, 0, 0, math.deg(math.atan(eye.x - f.x, f.y - eye.y))).q }
end

-- Something that jumps up, always looks at the one who watches, and goes again.
local function rise(model, f, big, time, tilt)
    local function at(up)
        local turned = towardsEye({ x = f.x, y = f.y, z = f.z + up })
        return tilt and Frame.mul(turned, Frame.at(0, 0, 0, tilt)) or turned
    end
    local prop = Props.new(model, at(0), 0.05)
    flying[prop] = true
    Props.go(prop, function() return at(0.09) end, { time = 340, ease = Ease.back, scale = { 0.05, big }, stay = true })
    after(340 + time, function()
        Props.go(prop, at(0.14), { time = 200, ease = Ease.into, scale = { big, 0.02 }, done = function()
            flying[prop] = nil
            Props.drop(prop)
        end })
    end)
end

-- A big brass word over a seat (or over the middle).
function Stage.word(seat, name, big, time)
    local f = seat and seat ~= Stage.view and from(seat, 0, -0.44, 0.47) or from(Stage.view, 0, seat and 0.02 or 0.05, seat and 0.40 or 0.46)
    rise('bl_w_' .. name, f, (big or 1.0) * (seat and 1.75 or 1.0), time or 900)
end

-- The card of a sign beside the one who made it.
function Stage.sign(seat, sign, time)
    rise('bl_sign_' .. sign, seat == Stage.view and from(seat, -0.20, 0.06, 0.38) or from(seat, 0.24, -0.62, 0.52), 2.4, time, 90)
end

local function flash(r, g, b, time)
    local ends, f = GetGameTimer() + time, Stage.set.f
    CreateThread(function()
        while GetGameTimer() < ends do
            DrawLightWithRangeAndShadow(f.x, f.y, f.z + 0.7, r, g, b, 2.2, 6.0 * (ends - GetGameTimer()) / time, 8.0)
            Wait(0)
        end
    end)
end

local function sparks()
    local f = from(1, 0, 0, 0.9)
    CreateThread(function()
        RequestNamedPtfxAsset('scr_xs_celebration')
        local limit = GetGameTimer() + 1500
        while not HasNamedPtfxAssetLoaded('scr_xs_celebration') and GetGameTimer() < limit do Wait(20) end
        if not HasNamedPtfxAssetLoaded('scr_xs_celebration') then return end
        UseParticleFxAsset('scr_xs_celebration')
        StartParticleFxNonLoopedAtCoord('scr_xs_confetti_burst', f.x, f.y, f.z, 0.0, 0.0, 0.0, 0.35, false, false, false)
        RemoveNamedPtfxAsset('scr_xs_celebration')
    end)
end

local function mark(seat, trump)
    Props.drop(Stage.marker)
    Stage.marker = nil
    if not seat then return end
    local f = from(seat, -0.180, -0.185, PAD, 0, 0, 0)
    local prop = Props.new('bl_suit_' .. (trump or 5), from(Stage.view, 0, 0, 0.62), 0.05)
    -- the front of the piece looks at the one who watches
    f.q = Stage.set.seats[Stage.view].q
    Props.go(prop, f, { time = 650, arc = 0.10, spin = 540, scale = { 0.3, 1.0 }, done = function() Sound('click', 0.8, f) end })
    Stage.marker = prop
end

-- ── The paper ────────────────────────────────────────────────────────────────

local function pencilRest() return from(Stage.view, 0.300, -0.300, PAD + 0.0125, -90, 0, 20) end

function Stage.write(animate)
    if not Stage.set then return end
    local mine, plates = Rules.team(Stage.view), {}
    local rows = {}
    for i, row in ipairs(Stage.sheet or {}) do rows[i] = { row[mine], row[3 - mine] } end
    for seat = 1, 4 do
        local one = Stage.people[seat]
        plates[seat] = one and { name = one.name, title = one.title or '' } or { name = '', title = '' }
    end
    local total = Stage.score or { 0, 0 }
    Page.send({ type = 'all', rows = rows, total = { total[mine], total[3 - mine] }, plates = plates, us = Text.us, them = Text.them, hint = Stage.seat and Text.hints or '', animate = animate or false })
end

local function scribble(row)
    local start = GetGameTimer()
    local time = 1900
    Props.go(Stage.pencil, function()
        local t = math.min(1, (GetGameTimer() - start) / time)
        local x = t < 0.5 and 0.034 or -0.034
        local wave = GetGameTimer() * 0.03
        return Frame.mul(from(Stage.view, 0.255, -0.235, PAD + 0.0072, 0, 0, -8), Frame.at(x + math.sin(wave) * 0.007, 0.048 - math.min(row, 10) * 0.0112 + math.cos(wave * 1.7) * 0.0035, 0, -28, 32, 0))
    end, { time = 260, stay = true })
    after(time + 250, function() Props.go(Stage.pencil, pencilRest(), { time = 400, arc = 0.03 }) end)
end

-- ── What the server tells, one after the other ───────────────────────────────

local Play = {}

local function clearCards()
    for seat = 1, 4 do
        for _, item in ipairs(Stage.hands[seat]) do Props.drop(item.prop) end
        Stage.hands[seat], Stage.left[seat] = {}, 0
    end
    for _, one in ipairs(Stage.trick) do Props.drop(one.prop) end
    for _, pile in pairs(Stage.piles) do for _, prop in ipairs(pile.props) do Props.drop(prop) end end
    for _, prop in ipairs(Stage.deck) do Props.drop(prop) end
    Props.drop(Stage.up)
    Stage.trick, Stage.piles, Stage.deck, Stage.up = {}, {}, {}, nil
end

-- The cards leave the deck in packets. `sizes(seat, round)` = how many this seat gets in this round.
local function deal(rounds, sizes, dealer, own, delay)
    local seat, time, next = dealer, delay, 0
    for round = 1, rounds do
        for _ = 1, 4 do
            seat = Rules.right(seat)
            local target = seat
            local cards = {}
            for i = 1, sizes(seat, round) do
                if seat == Stage.seat then
                    next = next + 1
                    cards[i] = own[next]
                end
            end
            local count = sizes(seat, round)
            after(time, function()
                for i = 1, count do
                    local item = hold(target, cards[i], deckAt(dealer, #Stage.deck + i))
                    local top = table.remove(Stage.deck)
                    if top and #Stage.deck > 0 then Props.drop(top) end
                    if top and #Stage.deck == 0 then Stage.deck[1] = top end
                    item.fresh = true
                end
                if target == Stage.seat then sorted(Stage.hands[target], Stage.trump) end
                local hand = Stage.hands[target]
                for i, item in ipairs(hand) do
                    item.i, item.n = i, #hand
                    local mine = target == Stage.seat
                    Props.go(item.prop, mine and holdAt(item) or fanAt(target, i, #hand), { time = item.fresh and 360 or 220, arc = item.fresh and 0.09 or 0, spin = item.fresh and 160 or nil, stay = mine })
                    item.fresh = nil
                end
                Stage.left[target] = #hand
                Sound('deal', 0.55, Stage.set.f, 0.94 + math.random() * 0.12)
            end)
            time = time + 185
        end
    end
    return time
end

function Play.deal(event, message)
    clearCards()
    mark(nil)
    Stage.trump, Stage.dealer, Stage.phase = nil, event.dealer, 'bid1'
    Stage.declarer, Stage.mode, Stage.level, Stage.played, Stage.tricks = nil, nil, 1, {}, { 0, 0 }
    -- the shuffle: five times a packet comes out of the deck and falls on top, exactly when the recording is heard
    local dealer, order = event.dealer, {}
    local function stack(i, back, up) return from(dealer, back and around(0.012) or 0, -0.20 - (back or 0), PAD + 0.001 + i * 0.0008 + (up or 0), 0, 180, around(back and 5 or 1.2)) end
    for i = 1, 18 do
        order[i] = Props.new('bl_card_00', stack(i))
        Stage.deck[i] = order[i]
    end
    for _, land in ipairs({ 250, 640, 1070, 1480, 1940 }) do
        after(land - 210, function()
            local packet = {}
            for i = 1, math.random(5, 8) do packet[i] = table.remove(order, 1) end
            for i, prop in ipairs(order) do Props.go(prop, stack(i), { time = 150, delay = 60 }) end
            for i, prop in ipairs(packet) do
                order[#order + 1] = prop
                local home = stack(#order)
                Props.go(prop, stack(i, 0.085, 0.045), { time = 120, ease = Ease.out, done = function() Props.go(prop, home, { time = 90, ease = Ease.into }) end })
            end
        end)
    end
    after(2080, function()
        Stage.deck = order
        for i, prop in ipairs(order) do Props.go(prop, deckAt(dealer, i), { time = 230 }) end
    end)
    Sound('shuffle', 0.8, Stage.set.f)
    local ends = deal(2, function(_, round) return round == 1 and 3 or 2 end, dealer, message.hand or {}, 2360)
    after(ends + 120, function()
        Stage.up = Props.new(face(event.up), deckAt(dealer, #Stage.deck + 1))
        Props.go(Stage.up, from(Stage.view, 0, 0.055, PAD + 0.002, 0, 0, around(4)), { time = 520, arc = 0.15, scale = { 1.0, BIG } })
        Sound('slide', 0.7, Stage.set.f)
        after(500, function() Sound('place', 0.6, Stage.set.f) end)
    end)
end

function Play.bid(event)
    Stage.word(event.seat, event.what, event.what == 'pass' and 0.7 or 1.15, event.what == 'pass' and 320 or 560)
    if event.what == 'hokm' and event.round == 2 then after(200, function() mark(event.seat, event.suit) end) end
end

function Play.second() Stage.phase = 'bid2' end

function Play.thrown()
    for seat = 1, 4 do
        for i, item in ipairs(Stage.hands[seat]) do Props.go(item.prop, from(1, around(0.10), around(0.10), PAD + 0.002 + i * 0.001 + seat * 0.005, 0, 180, around(90)), { time = 520, arc = 0.10, delay = i * 25 }) end
    end
    Sound('slide', 0.8, Stage.set.f)
    after(1500, clearCards)
end

function Play.contract(event)
    Stage.trump, Stage.mode, Stage.declarer, Stage.phase = event.trump, event.mode, event.seat, 'raise'
    if not Stage.marker or event.mode == 'sun' then mark(event.seat, event.trump) end
end

function Play.rest(event, message)
    local taker = event.taker
    local fresh, have = {}, {}
    for _, item in ipairs(Stage.hands[Stage.seat] or {}) do have[item.card] = true end
    local up = Stage.up
    Stage.up = nil
    local shown = up and tonumber(up.model:sub(-2))
    for _, card in ipairs(message.hand or {}) do if not have[card] and card ~= shown then fresh[#fresh + 1] = card end end
    if up then
        up.scale = 1.0
        local item = { card = taker == Stage.seat and shown or nil, prop = up, raise = 0, close = 0, i = 1, n = 1 }
        if taker ~= Stage.seat then after(300, function() Props.swap(up, 'bl_card_00') end) end
        table.insert(Stage.hands[taker], item)
        Stage.arrange(taker, 420)
        Sound('slide', 0.6, Stage.set.f)
    end
    local ends = deal(1, function(seat) return seat == taker and 2 or 3 end, Stage.dealer, fresh, 420)
    after(ends + 200, function()
        for _, prop in ipairs(Stage.deck) do Props.drop(prop) end
        Stage.deck = {}
        if Stage.seat then Stage.arrange(Stage.seat, 300) end
    end)
end

function Play.raise(event)
    Stage.level = event.level
    Stage.word(event.seat, event.what, 1.35, 800)
    flash(255, 90, 40, 900)
    Sound('slam', 0.7, Stage.set.f)
    View.shake(0.5)
end

function Play.open() Stage.phase = 'play' end

function Play.play(event)
    local seat, hand = event.seat, Stage.hands[event.seat]
    local index = seat == Stage.seat and nil or math.max(1, math.ceil(#hand / 2))
    for i, item in ipairs(hand) do if item.card == event.card then index = i end end
    local item = index and table.remove(hand, index) or { prop = Props.new(face(event.card), fanAt(seat, 1, 1)) }
    local prop = item.prop
    SetEntityDrawOutline(prop.entity, false)
    Props.swap(prop, face(event.card))
    Stage.trick[#Stage.trick + 1] = { seat = seat, card = event.card, prop = prop }
    Stage.arrange(seat, 220)

    local target, power = playAt(seat, event.n), event.slam or 0
    if power > 0.5 then
        -- الضربة: up over the table, a short stop, then down with everything
        local up = seat == Stage.seat and from(seat, 0.02, -0.20, 0.62, 40, 0, -12) or from(seat, 0.18, -0.65, 1.13, 70, 0, -12) -- in the hand
        Props.go(prop, up, { time = 190, ease = Ease.out, scale = { 1.0, BIG }, done = function()
            Props.go(prop, target, { time = 105, ease = Ease.into, done = function()
                Sound('slam', 0.6 + 0.4 * power, target)
                Sets.shake(Stage.set, power)
                View.shake(power)
                for _, one in ipairs(Stage.trick) do
                    if one.prop ~= prop and not one.prop.gone then
                        local f = one.prop.f
                        Props.go(one.prop, Frame.mul(f, Frame.at(around(0.006), around(0.006), 0, 0, 0, around(9))), { time = 170, arc = 0.022 * power })
                    end
                end
            end })
        end })
    else
        Props.go(prop, target, { time = 330, arc = 0.075, spin = 35, scale = { 1.0, BIG }, done = function() Sound('place', 0.7, target, 0.95 + math.random() * 0.1) end })
    end
    People.throw(seat, prop, power > 0.5)
    for i, word in ipairs(event.words) do after(330 + (i - 1) * 550, function() Stage.word(seat, word, word == 'baloot' and 1.4 or 1.0, 520) end) end
end

function Play.trick(event)
    local side = Rules.team(event.seat)
    local pile = Stage.piles[side] or { seat = event.seat, props = {} }
    Stage.piles[side] = pile
    local trick = Stage.trick
    Stage.trick, Stage.tricks = {}, event.tricks
    local under = #pile.props
    for i, one in ipairs(trick) do
        Stage.played[one.card] = true
        pile.props[under + i] = one.prop
    end
    after(430, function()
        for i, one in ipairs(trick) do
            Props.go(one.prop, pileAt(pile.seat, under + i), { time = 380, delay = i * 28, arc = 0.05, scale = { BIG, 1.0 } })
        end
        Sound('slide', 0.7, Stage.set.f)
    end)
end

function Play.show(event)
    local cards = {}
    for i, one in ipairs(event.projects) do
        for _, card in ipairs(one.cards) do cards[#cards + 1] = { card = card, gap = i } end
        after(200 + (i - 1) * 900, function() Stage.word(event.seat, one.kind, 1.15, 650) end)
    end
    if #cards > 0 then Sound('fan', 0.8, Stage.set.f) end
    for i, one in ipairs(cards) do
        local x = (i - (#cards + 1) / 2) * 0.056 + (one.gap - 1) * 0.03
        local prop = Props.new(face(one.card), from(event.seat, 0, -0.72, 0.60, 62))
        flying[prop] = true
        Props.go(prop, from(event.seat, x, -0.225, PAD + 0.0015 + i * 0.0014, 0, 0, 0), { time = 380, delay = i * 40, arc = 0.05, scale = { 1.0, BIG } })
        after(2350 + i * 25, function() Props.go(prop, from(event.seat, 0, -0.72, 0.60, 62), { time = 330, arc = 0.04, done = Props.drop }) end)
    end
end

function Play.result(event)
    local wait = 0
    if event.kaboot then
        wait = 4200
        View.orbit(3900)
        Stage.word(nil, 'kaboot', 2.0, 2900)
        flash(255, 190, 90, 2600)
        sparks()
        Sound('slam', 1.0, Stage.set.f)
        Sets.shake(Stage.set, 1.0)
    end
    Stage.score = event.score
    Stage.sheet = Stage.sheet or {}
    Stage.sheet[#Stage.sheet + 1] = { event.gained[1], event.gained[2] }
    after(wait + 500, function()
        View.go('paper')
        after(650, function()
            scribble(#Stage.sheet)
            Stage.write(true)
        end)
    end)
    after(wait + 4700, function()
        View.go('seat')
        for _, pile in pairs(Stage.piles) do for i, prop in ipairs(pile.props) do Props.go(prop, deckAt(Rules.right(Stage.dealer or 1), i), { time = 420, delay = i * 6, arc = 0.05 }) end end
        mark(nil)
        Sound('slide', 0.7, Stage.set.f)
    end)
end

function Play.over(event)
    local mine = Rules.team(Stage.view)
    local won = not Stage.seat or event.winner == mine
    Stage.word(nil, won and 'win' or 'lose', 2.0, 5200)
    if won then sparks() end
    View.orbit(7200)
end

-- ── From the server ──────────────────────────────────────────────────────────

local function setTurn(turn, at)
    Stage.turn = turn
    if turn then turn.ends = at + turn.left end
    Seat.turn(turn)
end

-- If anything went missing on the way, the own hand is put right here.
local function check(hand)
    if not Stage.seat or not hand then return end
    local count, have = 0, {}
    for _, item in ipairs(Stage.hands[Stage.seat]) do have[item.card or 0] = true count = count + 1 end
    local fine = count == #hand
    for _, card in ipairs(hand) do fine = fine and have[card] end
    if fine then return end
    for _, item in ipairs(Stage.hands[Stage.seat]) do Props.drop(item.prop) end
    Stage.hands[Stage.seat] = {}
    for _, card in ipairs(hand) do hold(Stage.seat, card, from(Stage.seat, 0, -0.6, 0.5)) end
    Stage.arrange(Stage.seat, 200)
end

local function work()
    if working then return end
    working = true
    CreateThread(function()
        while #queue > 0 do
            local message = table.remove(queue, 1)
            local mine = serial
            Seat.turn(nil)
            Stage.turn = nil
            for _, event in ipairs(message.events) do
                if serial ~= mine then break end
                Play[event.type](event, message)
                Wait(math.floor(TimeOf(event) * (#queue > 1 and 0.3 or 1.0)))
            end
            if serial == mine and Stage.set then
                check(message.hand)
                setTurn(message.turn, message.at)
            end
        end
        working = false
    end)
end

RegisterNetEvent('ilyas_baloot:events', function(id, events, hand, turn)
    if not Stage.set or Stage.set.id ~= id or not (Stage.ready or Stage.loading) then return end
    queue[#queue + 1] = { events = events, hand = hand, turn = turn, at = GetGameTimer() }
    if not Stage.loading then work() end -- what comes while the table is being built waits for it
end)

RegisterNetEvent('ilyas_baloot:turn', function(id, turn)
    if Stage.set and Stage.set.id == id and #queue == 0 and not working then setTurn(turn, GetGameTimer()) end
end)

local function plates()
    local own = Stage.set.seats[Stage.view]
    for seat = 1, 4 do
        local f = from(seat, 0, -0.425, TOP)
        f.q = Frame.mul(own, Frame.at(0, 0, 0, 0, 0, ({ [0] = 0, 0 - 49, 0, 49 })[(seat - Stage.view) % 4])).q
        local prop = Stage.plates[seat]
        if prop then Props.put(prop, f) else Stage.plates[seat] = Props.new('bl_plate_' .. seat, f) end
    end
end

local function showPeople(people, running)
    Stage.people, Stage.running = people, running
    local anybody = false
    for seat = 1, 4 do anybody = anybody or people[seat] and true end
    if anybody then Page.open() else Page.close() end -- an empty table needs no live picture
    for seat = 1, 4 do
        local plate = Stage.plates[seat]
        if plate then SetEntityVisible(plate.entity, people[seat] and seat ~= Stage.seat or false, false) end
    end
    local set = Stage.set
    CreateThread(function() People.show(set, people) end)
    Stage.write(false)
    Seat.people()
end

RegisterNetEvent('ilyas_baloot:people', function(id, people, running)
    if Stage.set and Stage.set.id == id and Stage.ready then showPeople(people, running) end
end)

RegisterNetEvent('ilyas_baloot:stop', function(id)
    if not Stage.set or Stage.set.id ~= id then return end
    reset()
    clearCards()
    mark(nil)
    Stage.sheet, Stage.score, Stage.turn, Stage.phase = {}, { 0, 0 }, nil, nil
    Seat.turn(nil)
    View.go('seat')
    Stage.write(false)
end)

-- Builds everything as it is right now, without movement.
function Stage.load(snapshot)
    reset()
    local mine = serial
    Stage.loading = true
    clearCards()
    mark(nil)
    Stage.seat = snapshot.seat
    if not Stage.seat then
        local at, best = GetEntityCoords(PlayerPedId()), nil
        for seat = 1, 4 do
            local f = from(seat, 0, -1.1, 0)
            local far = (at.x - f.x) ^ 2 + (at.y - f.y) ^ 2
            if not best or far < best then best, Stage.view = far, seat end
        end
    else
        Stage.view = Stage.seat
    end
    plates()
    local paper = from(Stage.view, 0.255, -0.235, PAD - 0.002, 0, 0, -8)
    if Stage.paper then
        Props.put(Stage.paper, paper)
        Props.put(Stage.pencil, pencilRest())
    else
        Stage.paper, Stage.pencil = Props.new('bl_paper', paper), Props.new('bl_pencil', pencilRest())
        for i = 1, 10 do Stage.beads[i] = Props.new('bl_bead', from(1, (i - 5.5) * 0.030, -0.262, PAD - 0.002), 0.01) end
    end
    Seat.enter()
    if serial ~= mine then return end

    local state = snapshot.state
    Stage.sheet, Stage.score = state and state.sheet or {}, state and state.score or { 0, 0 }
    Stage.played, Stage.tricks, Stage.turn = {}, { 0, 0 }, nil
    if state then
        Stage.phase, Stage.dealer, Stage.trump, Stage.mode, Stage.declarer, Stage.level = state.phase, state.dealer, state.trump, state.mode, state.declarer, state.level
        for _, card in ipairs(state.played) do Stage.played[card] = true end
        Stage.tricks = state.tricks
        for seat = 1, 4 do
            for i = 1, state.left[seat] do hold(seat, seat == Stage.seat and snapshot.hand[i] or nil, fanAt(seat, i, state.left[seat])) end
            Stage.arrange(seat, 1)
        end
        for i, one in ipairs(state.trick) do Stage.trick[i] = { seat = one.seat, card = one.card, prop = Props.new(face(one.card), playAt(one.seat, i), BIG) } end
        for side = 1, 2 do
            if state.tricks[side] > 0 then
                Stage.piles[side] = { seat = side, props = {} }
                for i = 1, state.tricks[side] * 4 do Stage.piles[side].props[i] = Props.new('bl_card_00', pileAt(side, i)) end
            end
        end
        if state.up then Stage.up = Props.new(face(state.up), from(Stage.view, 0, 0.055, PAD + 0.002), BIG) end
        if state.declarer then mark(state.declarer, state.trump) end
    end
    if serial ~= mine then return end
    Stage.ready, Stage.loading = true, false
    showPeople(snapshot.people, snapshot.running)
    setTurn(snapshot.turn, GetGameTimer())
    if #queue > 0 then work() end
end

RegisterNetEvent('ilyas_baloot:snapshot', function(id, snapshot)
    local set = Sets.near[id]
    if not set then return end
    if Stage.set ~= set then
        Stage.close()
        Stage.set = set
    end
    Stage.mine = snapshot.mine
    Stage.load(snapshot)
end)

-- Every model is loaded before the first hand, so nothing pops in late.
local loaded = false
local function preload()
    if loaded then return end
    for _, name in ipairs({ 'bl_paper', 'bl_pencil', 'bl_bead', 'bl_plate_1', 'bl_plate_2', 'bl_plate_3', 'bl_plate_4' }) do Props.load(name) end
    People.load()
    for card = 0, 32 do Props.load(face(card)) end
    for suit = 1, 5 do Props.load('bl_suit_' .. suit) end
    for suit = 1, 4 do Props.load('bl_t_suit' .. suit) end
    if Config.Signs.on then for sign = 1, 8 do Props.load('bl_sign_' .. sign) end end
    for _, name in ipairs({ 'pass', 'hokm', 'sun', 'ashkal', 'double', 'triple', 'four', 'gahwa', 'open', 'locked', 'start' }) do Props.load('bl_t_' .. name) end
    for _, name in ipairs({ 'pass', 'hokm', 'sun', 'ashkal', 'double', 'triple', 'four', 'gahwa', 'baloot', 'kaboot', 'ekka', 'sira', 'fifty', 'hundred', 'fourhundred', 'win', 'lose', 'caught' }) do Props.load('bl_w_' .. name) end
    loaded = true
end

function Stage.watch(set)
    Stage.close()
    Stage.set, Stage.ready, Stage.plates, Stage.beads = set, false, {}, {}
    SendNUIMessage({ type = 'load' })
    preload()
    if Stage.set == set then TriggerServerEvent('ilyas_baloot:watch', set.id) end
end

-- `far`: the player went away, the models can leave the memory too.
function Stage.close(far)
    reset()
    if Stage.set then
        clearCards()
        Props.drop(Stage.marker)
        for _, prop in pairs(Stage.plates) do Props.drop(prop) end
        for _, prop in pairs(Stage.beads) do Props.drop(prop) end
        Props.drop(Stage.paper)
        Props.drop(Stage.pencil)
        People.clear()
        Page.close()
        Page.forget()
    end
    if far then
        Props.release()
        loaded = false
    end
    Stage.loading = false
    Stage.set, Stage.ready, Stage.seat, Stage.turn, Stage.marker, Stage.paper, Stage.pencil = nil, false, nil, nil, nil, nil, nil
    Stage.plates, Stage.beads, Stage.people = {}, {}, {}
end

-- The row of lights in front of the one who has to act: one goes out every tenth of the time.
local lit, litSeat = 0, nil
function Stage.clock()
    local turn, count = Stage.turn, 0
    if turn then count = math.max(0, math.min(10, math.ceil((turn.ends - GetGameTimer()) / turn.full * 10))) end
    local seat = turn and turn.seat
    if seat == litSeat and count == lit then return end
    if seat == Stage.seat and seat and count < lit and count == 3 then Sound('knock', 0.5) end
    for i, prop in ipairs(Stage.beads) do
        local on = i <= count
        if seat and seat ~= litSeat then
            Props.go(prop, from(seat, (i - 5.5) * 0.030, seat == Stage.seat and -0.200 or -0.262, PAD - 0.002), { time = 1, scale = { 0.01, on and 0.02 or 0.01 }, done = function()
                if on then Props.go(prop, prop.f, { time = 180, delay = i * 18, scale = { 0.02, 1.0 }, ease = Ease.back }) end
            end })
        elseif on ~= (i <= lit) then
            Props.go(prop, prop.f, { time = 220, scale = { prop.scale or 1.0, on and 1.0 or 0.01 } })
        end
    end
    lit, litSeat = count, seat
end