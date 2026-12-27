-- Everything that depends on the framework is in this folder. Own framework or inventory? Change it here.

Bridge = {}

-- Also true for a resource that stands in for another one (provide 'ox_inventory' and so on)
function Bridge.running(name)
    if GetResourceState(name) == 'started' then return true end
    for i = 0, GetNumResources() - 1 do
        local other = GetResourceByFindIndex(i)
        if other and GetResourceState(other) == 'started' then
            for n = 0, (GetNumResourceMetadata(other, 'provide') or 0) - 1 do
                if GetResourceMetadata(other, 'provide', n) == name then return true end
            end
        end
    end
    return false
end

local function qb() return exports['qb-core']:GetCoreObject() end
local function esx() return exports.es_extended:getSharedObject() end

-- name: the character, usable: what happens when the item is used, count / take / give: the item itself
local FRAMEWORKS = {
    { 'qbx_core', {
        name = function(src)
            local info = exports.qbx_core:GetPlayer(src).PlayerData.charinfo
            return info.firstname .. ' ' .. info.lastname
        end,
        usable = function(item, work)
            local fine = pcall(function() exports.qbx_core:CreateUseableItem(item, work) end)
            if not fine then qb().Functions.CreateUseableItem(item, work) end -- cores that only know the old way
        end,
    } },
    { 'qb-core', {
        name = function(src)
            local info = qb().Functions.GetPlayer(src).PlayerData.charinfo
            return info.firstname .. ' ' .. info.lastname
        end,
        usable = function(item, work) qb().Functions.CreateUseableItem(item, work) end,
        count = function(src, item)
            local found = qb().Functions.GetPlayer(src).Functions.GetItemByName(item)
            return found and (found.amount or found.count) or 0
        end,
        take = function(src, item) return qb().Functions.GetPlayer(src).Functions.RemoveItem(item, 1) end,
        give = function(src, item) return qb().Functions.GetPlayer(src).Functions.AddItem(item, 1) end,
    } },
    { 'es_extended', {
        name = function(src) return esx().GetPlayerFromId(src).getName() end,
        usable = function(item, work) esx().RegisterUsableItem(item, work) end,
        count = function(src, item)
            local found = esx().GetPlayerFromId(src).getInventoryItem(item)
            return found and found.count or 0
        end,
        take = function(src, item) esx().GetPlayerFromId(src).removeInventoryItem(item, 1) return true end,
        give = function(src, item)
            local player = esx().GetPlayerFromId(src)
            if player.canCarryItem and not player.canCarryItem(item, 1) then return false end
            player.addInventoryItem(item, 1)
            return true
        end,
    } },
    { 'ox_core', { name = function(src) return exports.ox_core:CallPlayer(src, 'get', 'name') end } },
    { 'ND_Core', {
        name = function(src)
            local player = exports.ND_Core:getPlayer(src)
            return player.firstname .. ' ' .. player.lastname
        end,
    } },
}

local OX = {
    count = function(src, item) return exports.ox_inventory:GetItemCount(src, item) end,
    take = function(src, item) return exports.ox_inventory:RemoveItem(src, item, 1) end,
    give = function(src, item) return exports.ox_inventory:CanCarryItem(src, item, 1) and exports.ox_inventory:AddItem(src, item, 1) end,
}

local framework, items = {}, {}

function Bridge.find()
    framework, items = {}, {}
    for _, one in ipairs(FRAMEWORKS) do
        if Bridge.running(one[1]) then framework = one[2] break end
    end
    items = Bridge.running('ox_inventory') and OX or framework.take and framework or {}
end

local function try(work, ...)
    if not work then return end
    local fine, result = pcall(work, ...)
    if fine then return result end
    print(('^3[ilyas_baloot] bridge: %s^0'):format(result))
end

function Bridge.usable(item, work) try(framework.usable, item, work) end
function Bridge.take(src, item) return (try(items.count, src, item) or 0) > 0 and try(items.take, src, item) and true or false end
function Bridge.give(src, item) return try(items.give, src, item) and true or false end

function Bridge.name(src)
    local fine, name = pcall(framework.name or error, src)
    return fine and type(name) == 'string' and name:find('%S') and name or GetPlayerName(src) or '?'
end
