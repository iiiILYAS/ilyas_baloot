-- Signs between partners. The others can call one out while it is still fresh.

local CAUGHT, FINE = 8, 4

local function beside(seat) return { seat % 4 + 1, (seat + 2) % 4 + 1 } end

-- The newest sign of the other side that can still be called out
local function fresh(self, seat)
    local best
    for _, other in ipairs(beside(seat)) do
        local sign = self.signs[other]
        if sign and GetGameTimer() - sign.at < Config.Signs.catch * 1000 and (not best or sign.at > self.signs[best].at) then best = other end
    end
    return best
end

local function catch(self, seat, other)
    local sign = self.signs[other]
    self.signs[other] = nil
    local one = self.seats[other]
    if one then one.quiet = GetGameTimer() + Config.Signs.silence * 1000 end
    self:tell('caught', seat, other, sign.sign)
end

-- Bots answer their partner now and then, and sometimes they have good eyes.
local function answer(self, seat)
    local sign, partner = self.signs[seat], (seat + 1) % 4 + 1
    for _, other in ipairs(beside(seat)) do
        if self.seats[other] and not self.seats[other].src and math.random() < Config.Signs.botEyes then
            SetTimeout(1600, function() if self.signs[seat] == sign and self.seats[other] and not self.seats[other].src then catch(self, other, seat) end end)
            return
        end
    end
    if self.seats[partner] and not self.seats[partner].src and math.random(2) == 1 then
        SetTimeout(1300, function() if self.seats[partner] and not self.seats[partner].src then self:tell('sign', partner, FINE) end end)
    end
end

function Tables.sign(src, sign)
    if not Config.Signs.on or type(sign) ~= 'number' or sign % 1 ~= 0 or sign < 1 or sign > CAUGHT then return end
    local mine, now = Seated[src], GetGameTimer()
    local self, seat = mine.table, mine.seat
    local one = self.seats[seat]
    if now < (one.quiet or 0) then return end
    one.quiet = now + Config.Signs.wait * 1000 - 250

    if sign == CAUGHT then
        local other = fresh(self, seat)
        if other then return catch(self, seat, other) end
        one.quiet = now + Config.Signs.wrong * 1000
        return self:tell('sign', seat, CAUGHT)
    end
    self.signs[seat] = { at = now, sign = sign }
    self:tell('sign', seat, sign)
    answer(self, seat)
end
