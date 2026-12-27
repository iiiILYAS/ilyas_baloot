-- The pieces on the table: props that only this player sees, and their movement.

Props = { all = {} }

local wanted = {}
local moving = {} -- only what moves is touched every frame

-- Loads a model once and keeps it until the player is away from the table.
function Props.load(name)
    local hash = joaat(name)
    if wanted[hash] and HasModelLoaded(hash) then return hash end
    if not IsModelInCdimage(hash) then
        if wanted[hash] == nil then
            wanted[hash] = false
            print(('^1[ilyas_baloot] %s is not there. Restart the server and join again.^0'):format(name))
        end
        return
    end
    RequestModel(hash)
    local limit = GetGameTimer() + 6000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > limit then return end
        Wait(0)
    end
    wanted[hash] = true
    return hash
end

function Props.release()
    for hash, loaded in pairs(wanted) do if loaded then SetModelAsNoLongerNeeded(hash) end end
    wanted = {}
end

local function show(prop, f)
    prop.f = f
    if not DoesEntityExist(prop.entity) then return end
    local s = prop.scale or 1.0
    local rx, ry, rz, fx, fy, fz, ux, uy, uz = Frame.axes(f)
    SetEntityMatrix(prop.entity, fx * s, fy * s, fz * s, rx * s, ry * s, rz * s, ux * s, uy * s, uz * s, f.x + 0.0, f.y + 0.0, f.z + 0.0)
end

-- `solid` keeps the collision of the model.
function Props.new(model, f, scale, solid)
    local hash = Props.load(model)
    if not hash then return { model = model, entity = 0, f = f, scale = scale } end
    local entity = CreateObjectNoOffset(hash, f.x + 0.0, f.y + 0.0, f.z + 0.0, false, false, false)
    local prop = { model = model, entity = entity, scale = scale }
    FreezeEntityPosition(entity, true)
    if not solid then SetEntityCollision(entity, false, false) end
    show(prop, f)
    Props.all[prop] = true
    return prop
end

function Props.drop(prop)
    if not prop then return end
    prop.move, prop.gone = nil, true
    Props.all[prop] = nil
    if DoesEntityExist(prop.entity) then DeleteEntity(prop.entity) end
end

-- The same piece with another model, at the same place.
function Props.swap(prop, model)
    if prop.model == model then return end
    local hash, old = Props.load(model), prop.entity
    if not hash then return end
    prop.model = model
    prop.entity = CreateObjectNoOffset(hash, prop.f.x + 0.0, prop.f.y + 0.0, prop.f.z + 0.0, false, false, false)
    FreezeEntityPosition(prop.entity, true)
    SetEntityCollision(prop.entity, false, false)
    show(prop, prop.f)
    if DoesEntityExist(old) then DeleteEntity(old) end
end

-- Moves a piece. `to` is a place, or a function that gives one (for a place that moves itself).
-- how = { time, delay, arc = height of the way, ease, spin = degrees around the own up axis, scale = { from, to }, done }
function Props.go(prop, to, how)
    if prop.gone then return end
    how = how or {}
    if how.scale then prop.scale = how.scale[1] end
    if not prop.listed then
        prop.listed = true
        moving[#moving + 1] = prop
    end
    prop.move = { from = prop.f, to = to, start = GetGameTimer() + (how.delay or 0), time = math.max(1, how.time or 400), arc = how.arc or 0, ease = how.ease or Ease.soft, spin = how.spin, scale = how.scale, done = how.done, stay = how.stay }
end

function Props.put(prop, f)
    prop.move = nil
    show(prop, f)
end

local function step(prop, move, now)
    local t = math.min(1.0, (now - move.start) / move.time)
    local e = move.ease(t)
    local to = type(move.to) == 'function' and move.to() or move.to
    local f = Frame.mix(move.from, to, e)
    if move.arc ~= 0 then f.z = f.z + move.arc * 4 * t * (1 - t) end
    if move.spin and t < 1 then f = Frame.mul(f, Frame.at(0, 0, 0, 0, 0, move.spin * (1 - e))) end
    if move.scale then prop.scale = move.scale[1] + (move.scale[2] - move.scale[1]) * e end
    show(prop, f)
    if t < 1 then return end
    if not move.stay then prop.move = nil end
    if move.done and not move.told then
        move.told = true
        move.done(prop)
    end
end

-- Called every frame. Returns true while something moves.
function Props.update()
    local now, i = GetGameTimer(), 1
    while i <= #moving do
        local prop = moving[i]
        if prop.move and now >= prop.move.start then step(prop, prop.move, now) end
        if prop.move and not prop.gone then
            i = i + 1
        else -- the last one takes its place
            prop.listed = nil
            moving[i] = moving[#moving]
            moving[#moving] = nil
        end
    end
    return #moving > 0
end

function Props.busy() return #moving > 0 end

function Props.clear() for prop in pairs(Props.all) do Props.drop(prop) end end