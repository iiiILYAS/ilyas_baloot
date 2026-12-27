-- Bodies at the table: how the player sits, the bots and their clothes, and the hands that hold and play the cards.

People = { bots = {}, reach = {}, resting = {}, moving = {}, now = {} }

-- Where the left wrist is while it holds the fan. It stays there while the right arm makes a sign.
local WRIST = { -0.098, -0.781, 0.48 }

local sitting

local function anim()
    for _, one in ipairs(Config.Sit) do
        if DoesAnimDictExist(one.dict) then
            RequestAnimDict(one.dict)
            local limit = GetGameTimer() + 3000
            while not HasAnimDictLoaded(one.dict) and GetGameTimer() < limit do Wait(0) end
            if HasAnimDictLoaded(one.dict) then return one end
        end
    end
end

function People.load() sitting = sitting or anim() end

-- With cards they are in the hands, without cards the hands lie on the knees. `from`: where in the clip it starts, 0.0 to 1.0
local function rest(ped, seat, from)
    local clip = (Stage.left[seat] or 0) == 0 and sitting.idle or sitting.clip
    People.now[ped] = clip
    TaskPlayAnim(ped, sitting.dict, clip, 3.0, 3.0, -1, 1, from or 0.0, false, false, false)
end

local function place(ped, set, seat)
    local f = Sets.from(set, seat, 0, -1.08, 0.10)
    SetEntityCoordsNoOffset(ped, f.x, f.y, f.z + 1.0 + (sitting and sitting.z or 0.0), false, false, false)
    SetEntityHeading(ped, (set.data.h + (seat - 1) * 90.0) % 360.0)
    FreezeEntityPosition(ped, true)
    if sitting then rest(ped, seat, math.random() * 0.9) end -- not everybody breathes at the same time
end

function People.sit(set, seat)
    local ped = PlayerPedId()
    SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
    SetEntityCollision(ped, false, false)
    place(ped, set, seat)
end

function People.stand(set, seat)
    local ped = PlayerPedId()
    ClearPedTasksImmediately(ped)
    if set then
        local f = Sets.from(set, seat, 0, -1.95, 0.0)
        SetEntityCoordsNoOffset(ped, f.x, f.y, f.z + 1.0, false, false, false)
    end
    SetEntityCollision(ped, true, true)
    FreezeEntityPosition(ped, false)
end

-- Another script can end the sitting (hands up, emotes): sit down again.
function People.keep()
    local ped = PlayerPedId()
    if sitting and not People.moving[ped] and not IsEntityPlayingAnim(ped, sitting.dict, People.now[ped] or sitting.clip, 3) then rest(ped, Stage.seat) end
end

-- The hand takes a card out of the fan and puts it down, or slams it. A player moves himself, the game shows it to the others.
function People.throw(seat, prop, slam)
    local ped, mine = People.body(seat)
    if not ped or ped == 0 then return end
    local clip = sitting and (slam and sitting.slam or sitting.play)
    if not clip then People.follow(seat, prop, 520) return end
    if not mine then return end
    local time = math.floor(GetAnimDuration(sitting.dict, clip) * 1000)
    if time < 100 then return end
    local token = (People.moving[ped] or 0) + 1
    People.moving[ped] = token
    TaskPlayAnim(ped, sitting.dict, clip, 10.0, 4.0, -1, 2, 0.0, false, false, false)
    SetTimeout(time - 60, function()
        if People.moving[ped] ~= token then return end
        People.moving[ped] = nil
        if DoesEntityExist(ped) and People.body(seat) == ped then rest(ped, seat) end
    end)
end

local function dismiss(seat)
    local bot = People.bots[seat]
    People.bots[seat] = nil
    if bot and DoesEntityExist(bot.ped) then DeleteEntity(bot.ped) end
end

local FREEMODE = 'mp_m_freemode_01'
local CLOTHES = { arms = 3, legs = 4, shoes = 6, shirt = 8, top = 11 }

local function dress(ped, look)
    SetPedDefaultComponentVariation(ped)
    if look.father then
        local mother, mix = look.mother or 21, (look.mix or 0.5) + 0.0
        SetPedHeadBlendData(ped, look.father, mother, 0, look.father, mother, 0, mix, mix, 0.0, false)
        if look.eyes then SetPedEyeColor(ped, look.eyes) end
        SetPedHeadOverlay(ped, 2, look.brows or 1, 1.0)
        SetPedHeadOverlayColor(ped, 2, 1, look.hair and look.hair[2] or 0, 0)
    end
    if look.hair then
        SetPedComponentVariation(ped, 2, look.hair[1], 0, 0)
        SetPedHairColor(ped, look.hair[2] or 0, look.hair[2] or 0)
    end
    if look.beard then
        SetPedHeadOverlay(ped, 1, look.beard[1], 0.95)
        SetPedHeadOverlayColor(ped, 1, 1, look.beard[2] or 0, 0)
    end
    for part, slot in pairs(CLOTHES) do
        if look[part] then SetPedComponentVariation(ped, slot, look[part][1], look[part][2] or 0, 0) end
    end
end

-- Makes the bodies match the seats.
function People.show(set, people)
    for seat = 1, 4 do
        local one, bot = people[seat], People.bots[seat]
        local id = one and not one.src and one.bot or nil
        local look = id and Config.Bots[id]
        if bot and bot.id ~= id then dismiss(seat) end
        if look and not People.bots[seat] then
            local hash = Props.load(look.model or FREEMODE)
            if hash and Stage.set == set then
                local f = Sets.from(set, seat, 0, -1.08, 0.10)
                local ped = CreatePed(4, hash, f.x, f.y, f.z, 0.0, false, false)
                People.bots[seat] = { ped = ped, id = id }
                dress(ped, look)
                SetEntityInvincible(ped, true)
                SetBlockingOfNonTemporaryEvents(ped, true)
                SetPedCanRagdoll(ped, false)
                SetEntityCollision(ped, false, false)
                place(ped, set, seat)
                if not (sitting and sitting.play) then TaskLookAtCoord(ped, set.f.x, set.f.y, set.f.z + 0.3, -1, 0, 2) end
            end
        end
    end
end

function People.clear()
    for seat = 1, 4 do dismiss(seat) end
    People.reach, People.resting, People.moving, People.now = {}, {}, {}, {}
end

-- The body on a seat, and true when this computer moves it.
function People.body(seat)
    if People.bots[seat] then return People.bots[seat].ped, true end
    local one = Stage.people[seat]
    if not one or not one.src then return end
    local player = GetPlayerFromServerId(one.src)
    if player == -1 then return end
    return GetPlayerPed(player), seat == Stage.seat
end

-- The right hand goes along with a piece for a moment.
function People.follow(seat, prop, time) People.reach[seat] = { prop = prop, ends = GetGameTimer() + time } end

-- The arms are free for a gesture.
function People.rest(seat, time) People.resting[seat] = GetGameTimer() + time end

local look = 0

-- Every frame. Our own clips hold the cards by themselves, only the sitting of the game needs help with the arms.
function People.update(set, left)
    local time = GetGameTimer()
    if sitting and sitting.play then
        if time > look then
            look = time + 250
            for seat = 1, 4 do
                local ped, mine = People.body(seat)
                local want = (left[seat] or 0) == 0 and sitting.idle or sitting.clip
                if mine and ped ~= 0 and People.now[ped] and People.now[ped] ~= want and not People.moving[ped] then rest(ped, seat) end
            end
        end
        for seat, ends in pairs(People.resting) do
            if time > ends then
                People.resting[seat] = nil
            elseif (left[seat] or 0) > 0 then
                local ped = People.body(seat)
                local f = Sets.from(set, seat, WRIST[1], WRIST[2], WRIST[3])
                if ped and ped ~= 0 and DoesEntityExist(ped) then SetIkTarget(ped, 3, 0, 0, f.x, f.y, f.z, 0, 180, 250) end
            end
        end
        return
    end
    for seat = 1, 4 do
        local ped = People.body(seat)
        if ped and ped ~= 0 and DoesEntityExist(ped) and time > (People.resting[seat] or 0) then
            if (left[seat] or 0) > 0 then
                local f = Sets.from(set, seat, -0.03, -0.80, 0.55)
                SetIkTarget(ped, 3, 0, 0, f.x, f.y, f.z, 0, 250, 250)
            end
            local reach = People.reach[seat]
            if reach and time < reach.ends and reach.prop.f then
                SetIkTarget(ped, 4, 0, 0, reach.prop.f.x, reach.prop.f.y, reach.prop.f.z + 0.03, 0, 120, 260)
            elseif reach then
                People.reach[seat] = nil
            end
        end
    end
end