-- The furniture of every table nearby: carpet, table, cushions, coffee. Also where everything lies on it.

Sets = { near = {} } -- id -> { data, f, props, loose, seats }

-- The list of the server is only read again when it changes.
local list = GlobalState.ilyas_baloot or {}
AddStateBagChangeHandler('ilyas_baloot', 'global', function(_, _, value) list = value or {} end)

local RUG, TOP, PAD = 0.012, 0.212, 0.257 -- heights: on the carpet, on the wood, on the velvet
Sets.TOP, Sets.PAD = TOP, PAD

function Sets.seat(set, seat) return set.seats[seat] end

-- A place seen from a seat: x to the right, y to the middle of the table, z up from the ground.
function Sets.from(set, seat, x, y, z, rx, ry, rz) return Frame.mul(set.seats[seat], Frame.at(x, y, z, rx, ry, rz)) end

local function build(data)
    local f = Frame.at(data.x + 0.0, data.y + 0.0, data.z + 0.0, 0, 0, data.h + 0.0)
    local set = { id = data.id, data = data, f = f, props = {}, loose = {}, seats = {} }
    for seat = 1, 4 do set.seats[seat] = Frame.mul(f, Frame.at(0, 0, 0, 0, 0, (seat - 1) * 90)) end
    local function add(model, place, loose)
        local prop = Props.new(model, Frame.mul(f, place), nil, model == 'bl_table')
        prop.home = prop.f
        set.props[#set.props + 1] = prop
        if loose then set.loose[#set.loose + 1] = prop end
    end
    add('bl_rug', Frame.at(0, 0, 0))
    add('bl_table', Frame.at(0, 0, RUG))
    add('bl_ashtray', Frame.at(-0.43, -0.38, TOP), true)
    add('bl_ashtray', Frame.at(0.43, 0.43, TOP), true)
    add('bl_dallah', Frame.at(-0.42, 0.43, TOP, 0, 0, 140), true)
    for seat = 1, 4 do
        local turn = Frame.at(0, 0, 0, 0, 0, (seat - 1) * 90)
        add('bl_seat', Frame.mul(turn, Frame.at(0, -1.10, RUG)))
        add('bl_cup', Frame.mul(turn, Frame.at(0.27, -0.44, TOP, 0, 0, seat * 47)), true)
    end
    return set
end

local function remove(set)
    for _, prop in ipairs(set.props) do Props.drop(prop) end
    Sets.near[set.id] = nil
end

function Sets.distance(data)
    local at = GetEntityCoords(PlayerPedId())
    return math.sqrt((at.x - data.x) ^ 2 + (at.y - data.y) ^ 2 + (at.z - data.z) ^ 2)
end

-- Makes the world match the list of the server.
function Sets.refresh()
    local keep = {}
    for _, data in ipairs(list) do
        if Sets.distance(data) < Config.ShowTable then
            keep[data.id] = true
            if not Sets.near[data.id] then Sets.near[data.id] = build(data) end
        end
    end
    for id, set in pairs(Sets.near) do
        if not keep[id] then
            if Stage.set == set then Stage.close(true) end
            Target.forget(set)
            remove(set)
        end
    end
end

-- The table shakes: everything that stands loose on it jumps a little.
function Sets.shake(set, power)
    for i, prop in ipairs(set.loose) do
        local home, time = prop.home, 150 + power * 130 + i % 3 * 25
        local tilt = Frame.at(0, 0, 0, (math.random() - 0.5) * 26 * power, (math.random() - 0.5) * 26 * power, (math.random() - 0.5) * 20 * power)
        Props.go(prop, Frame.mul(home, tilt), { time = time, arc = 0.020 * power * (0.7 + math.random() * 0.6), ease = Ease.out, done = function()
            Props.go(prop, home, { time = 130, arc = 0.005 * power })
        end })
    end
end