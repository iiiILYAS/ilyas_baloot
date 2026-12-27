-- The table from the inventory: a see-through set follows the eyes until E puts it down.

local placing = false

local function look()
    local cam, rot = GetFinalRenderedCamCoord(), GetFinalRenderedCamRot(2)
    local x, z = math.rad(rot.x), math.rad(rot.z)
    local dx, dy, dz = -math.sin(z) * math.cos(x), math.cos(z) * math.cos(x), math.sin(x)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(cam.x, cam.y, cam.z, cam.x + dx * 14.0, cam.y + dy * 14.0, cam.z + dz * 14.0, 17, PlayerPedId(), 4)
    local _, hit, at = GetShapeTestResult(ray)
    return (hit == 1 or hit == true) and at or nil
end

local function place()
    if placing or Stage.seat then return end
    placing = true
    CreateThread(function()
        local start, heading, ghosts, at = GetEntityCoords(PlayerPedId()), GetEntityHeading(PlayerPedId()), {}, nil
        local parts = { { 'bl_rug', Frame.at(0, 0, 0) }, { 'bl_table', Frame.at(0, 0, 0.012) } }
        for seat = 1, 4 do parts[#parts + 1] = { 'bl_seat', Frame.mul(Frame.at(0, 0, 0, 0, 0, (seat - 1) * 90), Frame.at(0, -1.10, 0.012)) } end
        for i, part in ipairs(parts) do
            ghosts[i] = Props.new(part[1], Frame.at(start.x, start.y, start.z - 40.0))
            SetEntityAlpha(ghosts[i].entity, 190, false)
        end
        Hint(Text.place)
        while true do
            Wait(0)
            for _, control in ipairs({ 14, 15, 16, 17, 24, 25, 73 }) do DisableControlAction(0, control, true) end
            at = look() or at
            local step = IsControlPressed(0, 21) and 15.0 or 5.0
            if IsDisabledControlJustPressed(0, 15) then heading = heading + step end
            if IsDisabledControlJustPressed(0, 14) then heading = heading - step end
            if at then
                local base = Frame.at(at.x, at.y, at.z, 0, 0, heading)
                for i, part in ipairs(parts) do Props.put(ghosts[i], Frame.mul(base, part[2])) end
            end
            if IsDisabledControlJustPressed(0, 73) or IsEntityDead(PlayerPedId()) then break end
            if at and IsControlJustPressed(0, 38) then
                TriggerServerEvent('ilyas_baloot:place', at.x, at.y, at.z, heading % 360.0)
                break
            end
        end
        for _, ghost in ipairs(ghosts) do Props.drop(ghost) end
        Hint(nil)
        placing = false
    end)
end

RegisterNetEvent('ilyas_baloot:place', place)

-- For ox_inventory: client = { export = 'ilyas_baloot.useTable' }
exports('useTable', place)

function Placing() return placing end
