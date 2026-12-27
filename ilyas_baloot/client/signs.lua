-- Signs for the partner (G): eight cards in front of the eyes, one gesture that everybody at the table can see.

Signs = { on = false, CAUGHT = 8 }

local UPPER = 49 -- upper body only, over the sitting

local GESTURES = {
    { dict = 'gestures@m@standing@casual', clips = { 'gesture_nod_yes_hard' }, face = 'mood_happy_1' },         -- wink
    { dict = 'anim@mp_player_intuppernose_pick', clips = { 'idle_a', 'exit' }, face = 'mood_normal_1' },       -- nose
    { dict = 'anim@mp_player_intuppershush', clips = { 'idle_a', 'idle_a_fp' }, face = 'mood_normal_1' },      -- wait
    { dict = 'anim@mp_player_intupperthumbs_up', clips = { 'idle_a' }, face = 'mood_happy_1' },                -- fine
    { dict = 'anim@mp_player_intupperface_palm', clips = { 'idle_a' }, face = 'mood_stressed_1' },             -- bad hand
    { dict = 'gestures@m@standing@casual', clips = { 'gesture_shrug_hard' }, face = 'mood_normal_1' },         -- what do you have?
    { dict = 'anim@mp_player_intuppersalute', clips = { 'idle_a' }, face = 'mood_happy_1' },                   -- you got it
    { dict = 'gestures@f@standing@casual', clips = { 'gesture_point' }, face = 'mood_angry_1' },               -- caught!
}
local NUMBERS = { 157, 158, 160, 164, 165, 159, 161, 162 } -- keys 1 to 8

local cards = {}
local ready = 0

local function held(i, card)
    return function()
        if not View.f then return card.prop.f end
        local x, y = ((i - 1) % 4 - 1.5) * 0.080, i <= 4 and 0.112 or 0.014
        return Frame.mul(View.f, Frame.mul(Frame.at(0, 0, 0, 90), Frame.at(x, y, -0.40 + 0.022 * card.up, 0, 0, (2.5 - ((i - 1) % 4 + 1)) * 1.2)))
    end
end

function Signs.open()
    if Signs.on or not Config.Signs.on or GetGameTimer() < ready then return end
    Signs.on = true
    Sound('fan', 0.5)
    for i = 1, #GESTURES do
        local card = { up = 0.0 }
        card.prop = Props.new('bl_sign_' .. i, Frame.mul(View.f, Frame.at(0, 0.40, -0.30, 90)), 0.05)
        cards[i] = card
        Props.go(card.prop, held(i, card), { time = 240, delay = (i - 1) * 22, ease = Ease.back, scale = { 0.3, 1.0 }, stay = true })
    end
end

function Signs.close(picked)
    if not Signs.on then return end
    Signs.on = false
    for i, card in ipairs(cards) do
        local goal = picked == i and Sets.from(Stage.set, Stage.seat, 0, 0.35, 0.55, 90) or Frame.mul(View.f or card.prop.f, Frame.at(0, 0.40, -0.35, 90))
        Props.go(card.prop, goal, { time = picked == i and 380 or 150, ease = Ease.into, scale = { 1.0, 0.05 }, done = Props.drop })
    end
    cards = {}
end

-- After a sign, or for longer when the others caught it
function Signs.rest(seconds) ready = math.max(ready, GetGameTimer() + math.floor(seconds * 1000)) end

local function pick(i)
    Signs.close(i)
    Signs.rest(Config.Signs.wait)
    TriggerServerEvent('ilyas_baloot:sign', i)
end

-- Every frame while the cards are up
function Signs.update(dt, mx, my)
    local x, y, z, dx, dy, dz = View.ray(mx, my)
    local over
    for i, card in ipairs(cards) do
        local a, b = Frame.hit(card.prop.f, x, y, z, dx, dy, dz)
        if a and math.abs(a) < 0.036 and math.abs(b) < 0.044 then over = i end
    end
    for i, card in ipairs(cards) do card.up = card.up + ((i == over and 1.0 or 0.0) - card.up) * (1.0 - math.exp(-dt * 16)) end
    for i, key in ipairs(NUMBERS) do if IsDisabledControlJustPressed(0, key) then return pick(i) end end
    if IsDisabledControlJustPressed(0, 24) then
        if over then pick(over) else Signs.close() end
    end
end

-- ── The bodies ───────────────────────────────────────────────────────────────

local function loadDict(dict)
    if not DoesAnimDictExist(dict) then return false end
    RequestAnimDict(dict)
    local limit = GetGameTimer() + 1500
    while not HasAnimDictLoaded(dict) and GetGameTimer() < limit do Wait(0) end
    return HasAnimDictLoaded(dict)
end

function Signs.gesture(seat, sign)
    local ped, mine = People.body(seat)
    local one = GESTURES[sign]
    if not ped or not one then return end
    People.rest(seat, 1700)
    CreateThread(function()
        local faces = IsPedMale(ped) and 'facials@gen_male@variations@normal' or 'facials@gen_female@variations@normal'
        if mine and DoesAnimDictExist(one.dict) then RequestAnimDict(one.dict) end -- both at the same time
        if loadDict(faces) and DoesEntityExist(ped) then
            PlayFacialAnim(ped, one.face, faces)
            RemoveAnimDict(faces)
        end
        -- a player moves himself and the game shows it to the others, bots are only on this screen
        if not mine or not loadDict(one.dict) or not DoesEntityExist(ped) then return end
        for _, clip in ipairs(one.clips) do
            if GetAnimDuration(one.dict, clip) > 0 then
                TaskPlayAnim(ped, one.dict, clip, 6.0, 6.0, 1600, UPPER, 0.0, false, false, false)
                break
            end
        end
        RemoveAnimDict(one.dict)
    end)
end

RegisterNetEvent('ilyas_baloot:sign', function(id, seat, sign)
    if not Stage.ready or Stage.set.id ~= id then return end
    Signs.gesture(seat, sign)
    Sound('cloth', 0.35, Sets.from(Stage.set, seat, 0, -1.0, 0.6)) -- a good ear notices it too
    if Stage.seat and seat ~= Stage.seat and Rules.team(seat) == Rules.team(Stage.seat) then Stage.sign(seat, sign, 2200) end
end)

RegisterNetEvent('ilyas_baloot:caught', function(id, seat, other, sign)
    if not Stage.ready or Stage.set.id ~= id then return end
    Signs.gesture(seat, Signs.CAUGHT)
    Stage.word(seat, 'caught', 1.1, 1500)
    Stage.sign(other, sign, 2000)
    Sound('slam', 0.6, Stage.set.f)
    if other == Stage.seat then
        Signs.close()
        Signs.rest(Config.Signs.silence)
        Notify(Text.caught:format(Config.Signs.silence), 'error')
    end
end)
