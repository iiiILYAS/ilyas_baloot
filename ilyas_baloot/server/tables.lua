-- One object for every table: who sits there, the running match and the clock. The server decides everything;
-- a player only ever gets the cards of his own hand.

Tables = { all = {} } -- all: id -> table
Seated = {}          -- player -> { table, seat }
Watching = {}        -- player -> table

local Table = {}
Table.__index = Table

function Tables.add(id, pos)
    Tables.all[id] = setmetatable({ id = id, pos = pos, seats = {}, watchers = {}, signs = {}, clock = 0, kaboots = { 0, 0 } }, Table)
    return Tables.all[id]
end

-- What everybody around the table may know about the seats.
function Table:people()
    local list = {}
    for seat = 1, 4 do
        local one = self.seats[seat]
        list[seat] = one and { name = one.name, title = one.title, src = one.src, bot = one.bot } or false
    end
    return list
end

function Table:tell(name, ...)
    for src in pairs(self.watchers) do TriggerClientEvent('ilyas_baloot:' .. name, src, self.id, ...) end
end

function Table:tellPeople() self:tell('people', self:people(), self.match ~= nil) end

function Table:count()
    local people = 0
    for seat = 1, 4 do if self.seats[seat] and self.seats[seat].src then people = people + 1 end end
    return people
end

-- Whose turn it is. The choices only go to the one who has them.
local function turnFor(self, seat)
    local match, turn = self.match, self.turn
    if not turn then return end
    local out = { seat = turn.seat, phase = match.phase, left = math.max(0, turn.ends - GetGameTimer()), full = turn.full }
    if seat == turn.seat then
        out.options, out.legal = match:options(seat), match:legal(seat)
        out.up, out.ekka = match.up, match.ekka
    end
    return out
end

-- The whole table for somebody who just came near or sat down.
function Table:snapshot(src)
    local match, mine = self.match, Seated[src]
    local seat = mine and mine.table == self and mine.seat or nil
    local out = { people = self:people(), running = match ~= nil, seat = seat, mine = MayTake(src, self) }
    if match and match.hands then
        out.state = {
            phase = match.phase, dealer = match.dealer, up = match.up, trump = match.trump, mode = match.mode, declarer = match.declarer,
            level = match.level, trick = match.trick, tricks = match.tricks, played = {}, left = {}, score = match.score, sheet = match.sheet,
        }
        for card in pairs(match.played) do out.state.played[#out.state.played + 1] = card end
        for s = 1, 4 do out.state.left[s] = #match.hands[s] end
        out.hand = seat and match.hands[seat] or nil
        out.turn = turnFor(self, seat)
    end
    return out
end

-- Runs `work` later, unless something else was started in between.
function Table:later(time, work)
    self.clock = self.clock + 1
    local clock = self.clock
    SetTimeout(math.floor(time), function()
        if self.clock == clock and Tables.all[self.id] == self then work() end
    end)
end

-- Sends what happened and starts the clock of the next one.
function Table:flush()
    local match = self.match
    local events, busy = match:take(), 0
    for _, event in ipairs(events) do
        busy = busy + TimeOf(event)
        if event.type == 'result' and event.kaboot then self.kaboots[event.kaboot] = self.kaboots[event.kaboot] + 1 end
        if event.type == 'over' then self:record(event.winner) end
    end
    local seat = match.turn
    local active = match.phase ~= 'done' and match.phase ~= 'over'
    local who = active and self.seats[seat]
    if active then
        local full = (match.phase == 'play' and Config.Time.play or match.phase == 'raise' and Config.Time.raise or Config.Time.bid) * 1000
        self.turn = { seat = seat, ends = GetGameTimer() + busy + full, full = full }
    else
        self.turn = nil
    end
    for src in pairs(self.watchers) do
        local mine = Seated[src]
        local own = mine and mine.table == self and mine.seat
        TriggerClientEvent('ilyas_baloot:events', src, self.id, events, own and match.hands[own] or nil, turnFor(self, own))
    end

    if match.phase == 'over' then
        self:later(busy, function() self:stop() end)
    elseif match.phase == 'done' then
        self:later(busy, function()
            match:deal()
            self:flush()
        end)
    elseif who.src then
        self:later(busy + self.turn.full + 400, function() self:slept(seat) end)
    else
        local think = match.phase == 'play' and math.random(500, 1300) or math.random(900, 1900)
        self:later(busy + think, function() self:robot(seat) end)
    end
end

-- A bot, or the hand of somebody who fell asleep.
function Table:robot(seat)
    local match = self.match
    local view = match:view(seat)
    local ok, done = pcall(function()
        if match.phase == 'play' then
            return match:act(seat, 'card', Bot.card(view), math.random(8) == 1 and #match.hands[seat] < 5 and 0.9 or 0.0)
        end
        return match:act(seat, Bot.say(view))
    end)
    if not ok or not done then -- whatever happens, the game goes on
        if match.phase == 'play' then match:act(seat, 'card', match:legal(seat)[1], 0.0) else match:act(seat, 'pass') end
    end
    self:flush()
end

function Table:slept(seat)
    local one = self.seats[seat]
    if one and one.src and self.match.phase ~= 'raise' then
        one.misses = (one.misses or 0) + 1
        if one.misses >= Config.Misses then
            TriggerClientEvent('ilyas_baloot:notify', one.src, Text.slept, 'error')
            self:stand(one.src, true)
            if not self.match then return end
        end
    end
    if self.match then self:robot(seat) end
end

local function bot(self)
    local used, free = {}, {}
    for seat = 1, 4 do if self.seats[seat] then used[self.seats[seat].name] = true end end
    for i, one in ipairs(Config.Bots) do if not used[one.name] then free[#free + 1] = i end end
    local i = #free > 0 and free[math.random(#free)] or math.random(#Config.Bots)
    return { name = Config.Bots[i].name, bot = i, title = '' }
end

function Table:start()
    if self.match or self:count() == 0 then return end
    for seat = 1, 4 do if not self.seats[seat] then self.seats[seat] = bot(self) end end
    self.kaboots = { 0, 0 }
    self.match = Rules.new(math.random)
    self:tellPeople()
    self.match:deal()
    self:flush()
end

function Table:stop()
    self.clock = self.clock + 1
    self.match, self.turn = nil, nil
    for seat = 1, 4 do
        local one = self.seats[seat]
        if one and not one.src then self.seats[seat] = nil elseif one then one.misses, one.title = 0, Players.title(one.src) end
    end
    self:tell('stop')
    self:tellPeople()
end

function Table:record(winner)
    local sides = { 0, 0 }
    for seat = 1, 4 do if self.seats[seat].src then sides[Rules.team(seat)] = sides[Rules.team(seat)] + 1 end end
    if Config.TitlesNeedPeople and (sides[1] == 0 or sides[2] == 0) then return end
    for seat = 1, 4 do
        local one, side = self.seats[seat], Rules.team(seat)
        if one.src then Players.record(one.src, side == winner, self.kaboots[side]) end
    end
end

function Table:sit(src, seat)
    local old = self.seats[seat]
    if Seated[src] or old and old.src then return false end
    self.seats[seat] = { src = src, name = Players.name(src), title = Players.title(src), misses = 0 }
    Seated[src] = { table = self, seat = seat }
    Tables.watch(src, self)
    self:tellPeople()
    TriggerClientEvent('ilyas_baloot:snapshot', src, self.id, self:snapshot(src))
    -- he took the place of a bot that was just thinking: now it is his turn
    if self.turn and self.turn.seat == seat then
        self.turn.ends = GetGameTimer() + self.turn.full
        self:later(self.turn.full + 400, function() self:slept(seat) end)
        self:tellTurn()
    end
    return true
end

function Table:tellTurn()
    for src in pairs(self.watchers) do
        local mine = Seated[src]
        TriggerClientEvent('ilyas_baloot:turn', src, self.id, turnFor(self, mine and mine.table == self and mine.seat))
    end
end

function Table:stand(src, quiet)
    local mine = Seated[src]
    if not mine or mine.table ~= self then return end
    Seated[src] = nil
    self.signs[mine.seat] = nil
    self.seats[mine.seat] = self.match and bot(self) or nil
    TriggerClientEvent('ilyas_baloot:stood', src, self.id)
    if self.match and self:count() == 0 then return self:stop() end
    self:tellPeople()
    if self.turn and self.turn.seat == mine.seat and not quiet then self:later(1200, function() self:robot(mine.seat) end) end
end

-- The only door for what a player does in the game.
function Table:act(src, what, value, extra)
    local mine = Seated[src]
    if not self.match or not self.turn or self.turn.seat ~= mine.seat then return end
    if what == 'card' then
        extra = type(extra) == 'number' and extra == extra and math.min(1.0, math.max(0.0, extra)) or 0.0
        if type(value) ~= 'number' then return end
    end
    if self.match:act(mine.seat, what, value, extra) then
        self.seats[mine.seat].misses = 0
        self:flush()
    end
end

function Tables.watch(src, one)
    local old = Watching[src]
    if old == one then return end
    if old then old.watchers[src] = nil end
    Watching[src] = one
    if one then one.watchers[src] = true end
end

function Tables.drop(id)
    local one = Tables.all[id]
    if not one then return end
    for seat = 1, 4 do if one.seats[seat] and one.seats[seat].src then one:stand(one.seats[seat].src, true) end end
    for src in pairs(one.watchers) do Watching[src] = nil end
    one.clock = one.clock + 1
    Tables.all[id] = nil
end