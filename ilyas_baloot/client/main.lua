-- One slow loop looks for tables. The fast one only lives while a table is close.

local running = false

local function closest()
    local best, gap = nil, Config.ShowGame
    for _, set in pairs(Sets.near) do
        local far = Sets.distance(set.data)
        if far < gap then best, gap = set, far end
    end
    return best
end

local function night()
    local hour = GetClockHours()
    return hour >= 19 or hour < 7
end

-- Returns how long the next picture can wait.
local function frame(dt)
    local busy = false
    if Seat.on and Stage.seat then
        busy = true
        local fine, why = pcall(Seat.update, dt)
        if not fine then -- nobody stays stuck on the cushion because of an error
            print('^1[ilyas_baloot] ' .. tostring(why) .. '^0')
            TriggerServerEvent('ilyas_baloot:stand')
            Seat.leave(true)
        end
    elseif Target.key() then
        busy = true
    elseif not Placing() then
        Hint(nil)
    end
    if Stage.ready then
        Stage.clock()
        if Stage.running and (Stage.seat or Stage.beside) then
            busy = true
            People.update(Stage.set, Stage.left)
            if Config.Lamp and Stage.dark then
                local f = Stage.set.f
                DrawLightWithRangeAndShadow(f.x, f.y, f.z + 1.75, 255, 214, 160, 4.0, 1.6, 6.0)
            end
        end
    end
    return (Props.update() or busy) and 0 or 150
end

local function run()
    if running then return end
    running = true
    CreateThread(function()
        local last = GetGameTimer()
        while Stage.set or Props.busy() do
            local time = GetGameTimer()
            local wait = frame(math.min(0.1, (time - last) / 1000))
            last = time
            Wait(wait)
        end
        if not Placing() then Hint(nil) end
        running = false
    end)
end

CreateThread(function()
    while true do
        Sets.refresh()
        for _, set in pairs(Sets.near) do Target.add(set) end
        if Seat.on then
            People.keep()
        elseif not Stage.seat then
            local set = closest()
            if set and Stage.set ~= set then
                Stage.watch(set)
            elseif not set and Stage.set and Sets.distance(Stage.set.data) > Config.ShowGame + 3.0 then
                Stage.close(true)
                TriggerServerEvent('ilyas_baloot:watch', nil)
            end
        end
        if Stage.set then
            Stage.beside, Stage.dark = Sets.distance(Stage.set.data) < 9.0, night()
            run()
        end
        Wait(next(Sets.near) and 800 or 1600)
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if Seat.on then Seat.leave(true) end
    for _, set in pairs(Sets.near) do Target.forget(set) end
    Stage.close(true)
    Props.clear()
end)
