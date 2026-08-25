--- Framework bridge (server). Detects ESX / QBCore, falls back to standalone.
Bridge = { framework = 'standalone', core = nil }

CreateThread(function()
    if GetResourceState('es_extended') == 'started' then
        Bridge.framework = 'esx'
        Bridge.core = exports['es_extended']:getSharedObject()
    elseif GetResourceState('qb-core') == 'started' then
        Bridge.framework = 'qb'
        Bridge.core = exports['qb-core']:GetCoreObject()
    end
end)

--- Stable identifier used as the inventory owner key.
function Bridge.getIdentifier(source)
    if Bridge.framework == 'esx' then
        local player = Bridge.core.GetPlayerFromId(source)
        return player and player.identifier
    elseif Bridge.framework == 'qb' then
        local player = Bridge.core.Functions.GetPlayer(source)
        return player and player.PlayerData.citizenid
    end

    local license = GetPlayerIdentifierByType(source, 'license')
    return license or ('src:' .. source)
end

function Bridge.getMoney(source)
    if Bridge.framework == 'esx' then
        local player = Bridge.core.GetPlayerFromId(source)
        return player and player.getMoney() or 0
    elseif Bridge.framework == 'qb' then
        local player = Bridge.core.Functions.GetPlayer(source)
        return player and player.PlayerData.money.cash or 0
    end
    return 0
end
