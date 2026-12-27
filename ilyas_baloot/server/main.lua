-- Where the tables stand, the item, and everything that comes in from the players.

local function publish()
    local list = {}
    for id, one in pairs(Tables.all) do list[#list + 1] = { id = id, x = one.pos.x, y = one.pos.y, z = one.pos.z, h = one.pos.w } end
    GlobalState.ilyas_baloot = list
end

local function save()
    local list = {}
    for id, one in pairs(Tables.all) do
        if not one.fixed then list[#list + 1] = { id = id, x = one.pos.x, y = one.pos.y, z = one.pos.z, h = one.pos.w, owner = one.owner, free = one.free } end
    end
    SetResourceKvp('tables', json.encode(list))
end

for i, pos in ipairs(Config.Tables) do Tables.add('config' .. i, { x = pos.x, y = pos.y, z = pos.z, w = pos.w }).fixed = true end
local ok, saved = pcall(json.decode, GetResourceKvpString('tables') or '[]')
for _, one in ipairs(ok and saved or {}) do
    local new = Tables.add(one.id, { x = one.x, y = one.y, z = one.z, w = one.h })
    new.owner, new.free = one.owner, one.free
end
publish()

local function near(src, pos, most)
    local at = GetEntityCoords(GetPlayerPed(src))
    local x, y, z = at.x - pos.x, at.y - pos.y, at.z - pos.z
    return x * x + y * y + z * z < most * most
end

local function tell(src, text, kind) TriggerClientEvent('ilyas_baloot:notify', src, text, kind) end

-- A few messages a second are enough for everybody.
local budget = {}
local function calm(src)
    local now, own = GetGameTimer(), budget[src]
    if not own or now - own.at > 1000 then
        budget[src] = { at = now, count = 1 }
        return true
    end
    own.count = own.count + 1
    return own.count <= 12
end

local function on(name, work)
    RegisterNetEvent('ilyas_baloot:' .. name, function(...)
        local src = source
        if calm(src) then work(src, ...) end
    end)
end

local function known(id) return type(id) == 'string' and Tables.all[id] or nil end

-- ── At the table ─────────────────────────────────────────────────────────────

on('watch', function(src, id)
    if Seated[src] then return end
    local one = known(id)
    Tables.watch(src, one and near(src, one.pos, Config.ShowGame + 25.0) and one or nil)
    if Watching[src] then TriggerClientEvent('ilyas_baloot:snapshot', src, id, one:snapshot(src)) end
end)

on('sit', function(src, id, seat)
    local one = known(id)
    if not one or type(seat) ~= 'number' or seat % 1 ~= 0 or seat < 1 or seat > 4 or not near(src, one.pos, 6.0) then return end
    if not one:sit(src, seat) then tell(src, Text.taken, 'error') end
end)

on('stand', function(src) if Seated[src] then Seated[src].table:stand(src) end end)
on('start', function(src) if Seated[src] then Seated[src].table:start() end end)
on('act', function(src, what, value, extra) if Seated[src] then Seated[src].table:act(src, what, value, extra) end end)
on('sign', function(src, sign) if Seated[src] then Tables.sign(src, sign) end end)

-- ── The item ─────────────────────────────────────────────────────────────────

local gift = {} -- players who may put one table down without the item (command or export)

function MayTake(src, one)
    if one.fixed then return false end
    return one.owner ~= nil and one.owner == Players.key(src) or IsPlayerAceAllowed(src, Config.Admin)
end

on('place', function(src, x, y, z, h)
    for _, number in ipairs({ x or false, y or false, z or false, h or false }) do
        if type(number) ~= 'number' or number ~= number or math.abs(number) > 20000 then return end
    end
    local pos, owner, own = { x = x, y = y, z = z, w = h % 360.0 }, Players.key(src), 0
    if not owner or not near(src, pos, 20.0) then return end
    for _, one in pairs(Tables.all) do
        if one.owner == owner then own = own + 1 end
        if (one.pos.x - x) ^ 2 + (one.pos.y - y) ^ 2 + (one.pos.z - z) ^ 2 < 16.0 then return tell(src, Text.close, 'error') end
    end
    local free = gift[src]
    if not free and own >= Config.TablesEach then return tell(src, Text.limit, 'error') end
    gift[src] = nil
    if not free and not Bridge.take(src, Config.Item) then return tell(src, Text.noitem, 'error') end

    local new = Tables.add(('t%d%03d'):format(os.time(), math.random(0, 999)), pos)
    new.owner, new.free = owner, free
    save()
    publish()
    tell(src, Text.placed, 'success')
end)

on('pickup', function(src, id)
    local one = known(id)
    if not one or one.leaving or not near(src, one.pos, 6.0) or not MayTake(src, one) then return end
    if one:count() > 0 then return tell(src, Text.busy, 'error') end
    one.leaving = true -- the item only comes back once
    if not one.free and not Bridge.give(src, Config.Item) then
        one.leaving = nil
        return tell(src, Text.full, 'error')
    end
    Tables.drop(id)
    save()
    publish()
    tell(src, one.free and Text.gone or Text.removed, 'success')
end)

local function use(src) TriggerClientEvent('ilyas_baloot:place', src) end

local function hook()
    Bridge.find()
    Bridge.usable(Config.Item, use)
end
CreateThread(hook)

-- The framework was started later, or again
AddEventHandler('onResourceStart', function(name)
    if name == 'qbx_core' or name == 'qb-core' or name == 'es_extended' or name == 'ox_inventory' then SetTimeout(1000, hook) end
end)

local function grant(src)
    gift[src] = true
    use(src)
end
exports('giveTable', grant)
if Config.Command then
    RegisterCommand(Config.Command, function(src) if src ~= 0 and IsPlayerAceAllowed(src, Config.Admin) then grant(src) end end, false)
end

AddEventHandler('playerDropped', function()
    local src = source
    if Seated[src] then Seated[src].table:stand(src) end
    Tables.watch(src, nil)
    budget[src], gift[src] = nil, nil
end)

print(('^2ilyas_baloot %s^0 by ILYAS'):format(GetResourceMetadata(GetCurrentResourceName(), 'version', 0) or ''))
