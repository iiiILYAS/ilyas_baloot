-- The player at the table: his cards, the tiles he can press, the mouse and the keys.

Seat = { on = false, teach = false }

local tiles = {}            -- { prop, what, value, base, up }
local turn                  -- what the server allows right now
local chosen                -- card under the mouse (or picked with the arrows)
local keys = false          -- the arrows were used last
local press, sent = nil, false
local busy = false
local advice, tip           -- teaching mode: the card and the call it would choose

-- ── Sitting down and getting up ──────────────────────────────────────────────

Target = {}

local function free()
    local ped = PlayerPedId()
    return not Stage.seat and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not IsPedRagdoll(ped)
end

local function open(set, seat)
    if not free() or Stage.set ~= set or not Stage.ready then return false end
    local one = Stage.people[seat]
    return not one or not one.src
end

-- Nobody sits there and it is the own table (or staff looks at it)
local function mayPick(set)
    if not Stage.mine or not free() or Stage.set ~= set or not Stage.ready then return false end
    for seat = 1, 4 do if Stage.people[seat] and Stage.people[seat].src then return false end end
    return true
end

local function pick(set) TriggerServerEvent('ilyas_baloot:pickup', set.id) end

function Target.add(set)
    if set.targets or not TargetName() then return end
    set.targets = {}
    for seat = 1, 4 do
        set.targets[seat] = AddTarget(('ilyas_baloot_%s_%d'):format(set.id, seat), Sets.from(set, seat, 0, -1.1, 0.35), 0.6, { {
            icon = 'fa-solid fa-chair', label = Label.sit,
            can = function() return open(set, seat) end,
            use = function() TriggerServerEvent('ilyas_baloot:sit', set.id, seat) end,
        } })
    end
    set.targets[5] = AddTarget(('ilyas_baloot_%s_table'):format(set.id), Sets.from(set, 1, 0, 0, 0.25), 0.5, { {
        icon = 'fa-solid fa-hand', label = Label.pickup,
        can = function() return mayPick(set) end,
        use = function() pick(set) end,
    } })
end

function Target.forget(set)
    for _, remove in ipairs(set.targets or {}) do pcall(remove) end
    set.targets = nil
end

-- Without a target script: E at the closest free cushion, G picks the table up. Returns true while the hint is there.
function Target.key()
    if TargetName() or not Stage.set or not free() then return false end
    local at, best, gap = GetEntityCoords(PlayerPedId()), nil, 1.3
    for seat = 1, 4 do
        local f = Sets.from(Stage.set, seat, 0, -1.1, 0)
        local far = math.sqrt((at.x - f.x) ^ 2 + (at.y - f.y) ^ 2)
        if far < gap and math.abs(at.z - f.z) < 2.5 and open(Stage.set, seat) then best, gap = seat, far end
    end
    if not best then return false end
    local own = mayPick(Stage.set)
    Hint('E   ' .. Label.sit .. (own and '   ·   G   ' .. Label.pickup or ''))
    if IsControlJustPressed(0, 38) then
        TriggerServerEvent('ilyas_baloot:sit', Stage.set.id, best)
    elseif own and IsControlJustPressed(0, 47) then
        pick(Stage.set)
    end
    return true
end

function Seat.enter()
    if not Stage.seat or Seat.on then return end
    Seat.on = true
    View.start(Stage.set, Stage.seat) -- the camera is first, everything else looks through it
    People.sit(Stage.set, Stage.seat)
    Sound('cloth', 0.6)
    busy = LocalPlayer.state.invBusy or false
    LocalPlayer.state:set('invBusy', true, false) -- TAB belongs to the paper now, not to the inventory
    LocalPlayer.state:set('inv_busy', true, true) -- the same for the inventory of QB
    Hint(Text.keys)
    SetTimeout(9000, function() if Seat.on then Hint(nil) end end)
end

local function clearTiles()
    for _, tile in ipairs(tiles) do
        tile.prop.scale = 1.0
        Props.go(tile.prop, tile.prop.f, { time = 140, scale = { 1.0, 0.02 }, done = Props.drop })
    end
    tiles = {}
end

function Seat.leave(fast)
    if not Seat.on then return end
    Seat.on, turn, press, advice = false, nil, nil, nil
    Hint(nil)
    clearTiles()
    Signs.close()
    LocalPlayer.state:set('invBusy', busy, false)
    LocalPlayer.state:set('inv_busy', busy, true)
    View.stop(fast)
    People.stand(Stage.set, Stage.seat or 1)
end

RegisterNetEvent('ilyas_baloot:stood', function()
    Seat.leave()
    local set = Stage.set
    Stage.seat = nil
    if set then Stage.watch(set) end
end)

-- ── Tiles ────────────────────────────────────────────────────────────────────

local function lay(list, y)
    clearTiles()
    if not Seat.on then return end
    for i, one in ipairs(list) do
        local base = Sets.from(Stage.set, Stage.seat, (i - (#list + 1) / 2) * (one.wide or 0.116) - (#list > 3 and 0.052 or 0), y or -0.135, Sets.PAD + 0.024, 38)
        local prop = Props.new('bl_t_' .. one.model, Sets.from(Stage.set, Stage.seat, 0, -0.34, Sets.PAD - 0.03, 0), 0.05)
        Props.go(prop, base, { time = 300, delay = i * 45, ease = Ease.back, scale = { 0.2, 1.0 } })
        tiles[i] = { prop = prop, what = one.what, value = one.value, more = one.more, base = base, up = 0, wide = one.wide and 0.029 or 0.052, tall = 0.029 }
    end
end

local function act(what, value, extra)
    if sent then return end
    sent = true
    clearTiles()
    TriggerServerEvent('ilyas_baloot:act', what, value, extra)
    -- no answer: the choice comes back
    local mine = Stage.turn
    SetTimeout(2500, function() if sent and mine and Stage.turn == mine then Seat.turn(mine) end end)
end

local function suits()
    local list = {}
    for suit = 1, 4 do
        if suit ~= Rules.suit(turn.up) then list[#list + 1] = { model = 'suit' .. suit, what = 'hokm', value = suit, wide = 0.074 } end
    end
    lay(list)
end

local function locks(what)
    lay({ { model = 'open', what = what, value = false }, { model = 'locked', what = what, value = true } })
end

local function use(tile)
    Sound('click', 0.6)
    if tile.what == 'start' then
        clearTiles()
        TriggerServerEvent('ilyas_baloot:start')
    elseif tile.more then
        tile.more()
    else
        act(tile.what, tile.value)
    end
end

-- Shows the start tile while nobody plays.
function Seat.people()
    if not Seat.on or Stage.running then return end
    if not tiles[1] then lay({ { model = 'start', what = 'start' } }, -0.06) end
end

-- What the teaching mode would do with this card game.
local function think()
    advice, tip = nil, nil
    if not Seat.teach or not turn then return end
    local hand, trick = {}, {}
    for _, item in ipairs(Stage.hands[Stage.seat]) do hand[#hand + 1] = item.card end
    for i, one in ipairs(Stage.trick) do trick[i] = { seat = one.seat, card = one.card } end
    if turn.options and #turn.options > 0 then
        local ok, what = pcall(Bot.say, { hand = hand, phase = turn.phase, options = turn.options, up = turn.up, trump = Stage.trump, mode = Stage.mode, level = Stage.level or 1 })
        tip = ok and what or nil
    end
    if not turn.legal or #turn.legal == 0 then return end
    local ok, card = pcall(Bot.card, { seat = Stage.seat, hand = hand, trump = Stage.trump, declarer = Stage.declarer, trick = trick, played = Stage.played, legal = turn.legal })
    advice = ok and card or nil
end

local function outline()
    for _, item in ipairs(Stage.seat and Stage.hands[Stage.seat] or {}) do SetEntityDrawOutline(item.prop.entity, item.card == advice) end
    for _, tile in ipairs(tiles) do SetEntityDrawOutline(tile.prop.entity, tip ~= nil and tile.what == tip and not tile.prop.gone) end
    SetEntityDrawOutlineColor(Config.Accent[1], Config.Accent[2], Config.Accent[3], 255)
end

function Seat.turn(new)
    turn, sent, press, chosen, keys = nil, false, nil, nil, false
    if not Seat.on then return end
    if new and new.seat == Stage.seat then turn = new end
    if turn and View.mode == 'side' then View.go('seat') end -- cards can only be chosen from the seat
    if turn and turn.options and #turn.options > 0 then
        local list = {}
        for i, option in ipairs(turn.options) do
            local more
            if option == 'hokm' and turn.phase == 'bid2' then more = suits end
            if (option == 'double' or option == 'four') and Stage.trump then more = function() locks(option) end end
            list[i] = { model = option, what = option, more = more }
        end
        lay(list)
    elseif Stage.running then
        clearTiles()
    end
    if turn and turn.legal then
        turn.may = {}
        for _, card in ipairs(turn.legal) do turn.may[card] = true end
    end
    think()
    outline()
end

-- ── Every frame ──────────────────────────────────────────────────────────────

local ALLOWED = { 199, 200, 245, 249 } -- pause, chat, voice

local function under(mx, my)
    local x, y, z, dx, dy, dz = View.ray(mx, my)
    for i, tile in ipairs(tiles) do
        local a, b = Frame.hit(tile.prop.f, x, y, z, dx, dy, dz)
        if a and math.abs(a) < tile.wide and math.abs(b) < tile.tall then return nil, i end
    end
    local hand = Stage.hands[Stage.seat]
    for i = #hand, 1, -1 do
        local a, b = Frame.hit(hand[i].prop.f, x, y, z, dx, dy, dz)
        if a and math.abs(a) < 0.035 and math.abs(b) < 0.050 then return hand[i].card end
    end
end

local function throw(power)
    local card = chosen
    press = nil
    if turn and turn.may and turn.may[card] then act('card', card, power) end
end

function Seat.update(dt)
    DisableAllControlActions(0)
    for _, control in ipairs(ALLOWED) do EnableControlAction(0, control, true) end
    HideHudAndRadarThisFrame()
    if not View.outside() then SetEntityLocallyInvisible(PlayerPedId()) end
    local mx, my = GetDisabledControlNormal(0, 239) * 2 - 1, GetDisabledControlNormal(0, 240) * 2 - 1
    local around = IsDisabledControlPressed(0, 25)
    if not around then SetMouseCursorThisFrame() end
    View.update(dt, mx, my, around)

    local hand = Stage.hands[Stage.seat]
    local playing = turn and turn.may and not sent
    local over, tile
    local signing = Signs.on
    if signing then
        press = nil
        if not around then Signs.update(dt, mx, my) end
    elseif not around and View.lower < 0.3 then
        over, tile = under(mx, my)
    end

    -- the mouse wins as soon as it touches something, the arrows win when they are pressed
    if over or tile then keys = false end
    if not keys and not press then chosen = over end
    local step = (IsDisabledControlJustPressed(0, 175) and 1 or 0) - (IsDisabledControlJustPressed(0, 174) and 1 or 0)
    if step ~= 0 and playing and #hand > 0 then
        local at = step > 0 and 0 or #hand + 1
        for i, item in ipairs(hand) do if item.card == chosen then at = i end end
        for _ = 1, #hand do
            at = (at + step - 1) % #hand + 1
            if turn.may[hand[at].card] then break end
        end
        chosen, keys = hand[at].card, true
    end
    SetMouseCursorStyle((tile or playing and over and turn.may[over]) and 5 or 1)

    -- hold the button (or Enter) to lift the card, let go to throw it. The longer, the harder it hits.
    local click = not signing and IsDisabledControlJustPressed(0, 24)
    local down = IsDisabledControlPressed(0, 24) or IsDisabledControlPressed(0, 191)
    if tile and click then
        use(tiles[tile])
    elseif playing and chosen and turn.may[chosen] and not press and not signing and (click and over or IsDisabledControlJustPressed(0, 191)) then
        press = GetGameTimer()
    elseif press and not playing then
        press = nil
    elseif press and not down then
        throw(math.min(1.0, math.max(0.0, (GetGameTimer() - press - 160) / 620)))
    end
    for i, control in ipairs({ 157, 158, 160, 164, 165 }) do
        if not signing and tiles[i] and IsDisabledControlJustPressed(0, control) then use(tiles[i]) break end
    end

    -- the cards answer to all of that
    local power = press and math.min(1.0, (GetGameTimer() - press) / 780) or 0
    local soft = 1.0 - math.exp(-dt * 16)
    for _, item in ipairs(hand) do
        local raise, close = 0.0, 0.0
        if playing then raise = turn.may[item.card] and 0.012 or -0.016 end
        if item.card == advice then raise = raise + 0.012 end
        if item.card == chosen and (not playing or turn.may[item.card]) then
            raise, close = raise + (playing and 0.024 or 0.008), 0.012
            if press then raise, close = raise + 0.045 * power + math.sin(GetGameTimer() * 0.09) * 0.0016 * power, close + 0.03 * power end
        end
        item.raise, item.close = item.raise + (raise - item.raise) * soft, item.close + (close - item.close) * soft
    end
    for i, one in ipairs(tiles) do
        local up = i == tile and 1.0 or 0.0
        one.up = one.up + (up - one.up) * soft
        if not one.prop.move then Props.put(one.prop, Frame.mul(one.base, Frame.at(0, 0.004 * one.up, 0.016 * one.up))) end
    end

    if IsDisabledControlJustPressed(0, 47) then -- G
        if Signs.on then Signs.close() else Signs.open() end
    end
    if IsDisabledControlJustPressed(0, 74) then -- H
        Seat.teach = not Seat.teach
        Sound('click', 0.5)
        think()
        outline()
    end
    if IsDisabledControlJustPressed(0, 0) then -- V
        View.go(View.mode == 'seat' and 'top' or View.mode == 'top' and 'side' or 'seat')
    end
    if IsDisabledControlJustPressed(0, 37) then View.go('paper') elseif IsDisabledControlJustReleased(0, 37) then View.go('seat') end -- TAB
    if IsDisabledControlJustPressed(0, 23) or IsEntityDead(PlayerPedId()) then TriggerServerEvent('ilyas_baloot:stand') end -- F
end