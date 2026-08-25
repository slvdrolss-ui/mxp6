local drops = {}

RegisterNetEvent('mxp6:syncDrops', function(payload)
    drops = payload or {}
end)

--- Id of the closest ground drop within interaction range, if any.
function GetNearbyDropId()
    local coords = GetEntityCoords(PlayerPedId())
    local closest, closestDist = nil, Config.MaxInteractDistance

    for id, drop in pairs(drops) do
        local dist = #(coords - vector3(drop.coords.x, drop.coords.y, drop.coords.z))
        if dist < closestDist then
            closest, closestDist = id, dist
        end
    end

    return closest
end

--- Marker + prompt for nearby drops.
CreateThread(function()
    while true do
        local sleep = 800
        local coords = GetEntityCoords(PlayerPedId())

        for _, drop in pairs(drops) do
            local pos = vector3(drop.coords.x, drop.coords.y, drop.coords.z)
            if #(coords - pos) < 12.0 then
                sleep = 0
                DrawMarker(2, pos.x, pos.y, pos.z - 0.85, 0.0, 0.0, 0.0, 0.0, 180.0, 0.0,
                    0.22, 0.22, 0.16, 255, 91, 26, 160, false, false, 2, nil, nil, false)
            end
        end

        Wait(sleep)
    end
end)

--- Nearby stash prompt.
CreateThread(function()
    while true do
        local sleep = 1000
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)

        for id, stash in pairs(Config.Stashes) do
            if stash.coords and #(coords - stash.coords) < 1.6 then
                sleep = 0
                BeginTextCommandDisplayHelp('STRING')
                AddTextComponentSubstringPlayerName(('Press ~INPUT_CONTEXT~ to open %s'):format(stash.label))
                EndTextCommandDisplayHelp(0, false, true, -1)

                if IsControlJustReleased(0, 38) and not IsInventoryOpen() then
                    TriggerServerEvent('mxp6:openContainer', 'stash', id)
                end
            end
        end

        Wait(sleep)
    end
end)
