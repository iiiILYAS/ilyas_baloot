-- Names, titles and wins of the players.

Players = {}

-- No colour codes, not too long, and no half letter at the end
function Players.name(src)
    local name = Bridge.name(src):gsub('%^%d', ''):gsub('~.-~', ''):sub(1, 40)
    name = name:gsub('[\194-\244][\128-\191]*$', function(last)
        local size = last:byte() < 224 and 2 or last:byte() < 240 and 3 or 4
        return #last == size and last or ''
    end)
    return name
end

function Players.key(src)
    return GetPlayerIdentifierByType(src, 'license2') or GetPlayerIdentifierByType(src, 'license')
end

local function load(src)
    local license = Players.key(src)
    local id = license and 'player:' .. license
    local text = id and GetResourceKvpString(id)
    local ok, data = pcall(json.decode, text or '')
    return ok and type(data) == 'table' and data or { wins = 0, games = 0, kaboots = 0 }, id
end

function Players.title(src)
    local wins, title = load(src).wins, ''
    for _, one in ipairs(Config.Titles) do if wins >= one.wins then title = one.name end end
    return title
end

function Players.record(src, won, kaboots)
    local data, id = load(src)
    if not id then return end
    data.games = data.games + 1
    data.wins = data.wins + (won and 1 or 0)
    data.kaboots = data.kaboots + kaboots
    SetResourceKvp(id, json.encode(data))
end
