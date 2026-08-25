--- Framework bridge (client). Only used to know when the player is loaded.
Bridge = { framework = 'standalone', loaded = false }

CreateThread(function()
    if GetResourceState('es_extended') == 'started' then
        Bridge.framework = 'esx'
    elseif GetResourceState('qb-core') == 'started' then
        Bridge.framework = 'qb'
    end
end)

RegisterNetEvent('esx:playerLoaded', function() Bridge.loaded = true end)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() Bridge.loaded = true end)
RegisterNetEvent('esx:onPlayerLogout', function() Bridge.loaded = false end)

AddEventHandler('onClientResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    if Bridge.framework == 'standalone' then
        Bridge.loaded = true
    end
end)

function Bridge.isReady()
    return Bridge.loaded or Bridge.framework == 'standalone'
end
