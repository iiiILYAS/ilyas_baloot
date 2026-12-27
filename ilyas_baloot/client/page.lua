-- The written paper and the names on the brass plates are one live picture. Sounds come from the hidden page.

Page = {}

local dui, name, ready
local last, count = nil, 0

function Page.send(message)
    last = message.type == 'all' and message or last
    if ready then SendDuiMessage(dui, json.encode(message)) end
end

function Page.open()
    if dui then return end
    count = count + 1
    name = 'ilyas_baloot_live' .. count
    dui = CreateDui(('https://cfx-nui-%s/web/paper.html?%s'):format(GetCurrentResourceName(), Config.Digits), 1024, 1024)
    local mine = dui
    CreateThread(function()
        local limit = GetGameTimer() + 8000
        while not IsDuiAvailable(mine) and GetGameTimer() < limit do Wait(50) end
        Wait(700) -- the page runs its scripts first
        if dui ~= mine then return end
        CreateRuntimeTextureFromDuiHandle(CreateRuntimeTxd(name), 'live', GetDuiHandle(dui))
        AddReplaceTexture('ilyas_baloot', 'bl_live', name, 'live')
        ready = true
        if last then Page.send(last) end
    end)
end

function Page.close()
    if not dui then return end
    RemoveReplaceTexture('ilyas_baloot', 'bl_live')
    DestroyDui(dui)
    dui, ready = nil, nil
end

function Page.forget() last = nil end

-- How many recordings there are of every sound. The same one is never heard twice in a row.
local TAKES = { deal = 8, place = 4, slide = 4, fan = 2, shuffle = 1, click = 3, knock = 1, cloth = 1, slam = 3 }
local heard = {}

-- Plays web/sounds/<sound><take>.ogg, quieter with the distance to `f`.
function Sound(sound, volume, f, rate)
    volume = (volume or 1.0) * Config.SoundVolume
    if f then
        local cam = GetFinalRenderedCamCoord()
        local near = 1.0 - math.sqrt((cam.x - f.x) ^ 2 + (cam.y - f.y) ^ 2 + (cam.z - f.z) ^ 2) / 18.0
        if near <= 0 then return end
        volume = volume * near * near
    end
    local take = math.random(TAKES[sound])
    if take == heard[sound] then take = take % TAKES[sound] + 1 end
    heard[sound] = take
    SendNUIMessage({ type = 'sound', name = sound .. take, volume = volume, rate = rate or 1.0 })
end

local shown
function Hint(text)
    if text == shown then return end
    shown = text
    SendNUIMessage({ type = 'hint', text = text or false })
end

RegisterNetEvent('ilyas_baloot:notify', function(text, kind) Notify(text, kind) end)