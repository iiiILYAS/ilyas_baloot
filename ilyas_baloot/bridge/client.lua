-- Messages and targets of the server. Change them here if you use something else.

local function started(name) return GetResourceState(name) == 'started' end

function Notify(text, kind)
    kind = kind or 'inform'
    if started('ox_lib') then
        TriggerEvent('ox_lib:notify', { title = Text.title, description = text, type = kind })
    elseif started('qb-core') then
        TriggerEvent('QBCore:Notify', text, kind == 'inform' and 'primary' or kind)
    elseif started('es_extended') then
        TriggerEvent('esx:showNotification', text, kind == 'inform' and 'info' or kind)
    else
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandThefeedPostTicker(false, true)
    end
end

-- 'ox_target', 'qb-target' or nil for the E key
function TargetName()
    if Config.Target ~= 'auto' then return Config.Target ~= 'key' and started(Config.Target) and Config.Target or nil end
    return started('ox_target') and 'ox_target' or started('qb-target') and 'qb-target' or nil
end

-- options = { { icon, label, can, use }, ... }. Returns a function that takes the target away.
function AddTarget(name, at, radius, options)
    local list = {}
    if TargetName() == 'ox_target' then
        for i, one in ipairs(options) do
            list[i] = { name = name .. i, icon = one.icon, label = one.label, distance = 2.6, canInteract = function() return one.can() end, onSelect = function() one.use() end }
        end
        local zone = exports.ox_target:addSphereZone({ coords = vec3(at.x, at.y, at.z), radius = radius, debug = false, options = list })
        return function() exports.ox_target:removeZone(zone, true) end
    end
    for i, one in ipairs(options) do
        list[i] = { icon = one.icon, label = one.label, canInteract = function() return one.can() end, action = function() one.use() end }
    end
    exports['qb-target']:AddCircleZone(name, vec3(at.x, at.y, at.z), radius, { name = name, debugPoly = false, useZ = true }, { options = list, distance = 2.6 })
    return function() exports['qb-target']:RemoveZone(name) end
end
