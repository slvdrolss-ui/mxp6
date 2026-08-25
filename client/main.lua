local isOpen = false
local itemDefs = {}
local playerData = { items = {} }

function IsInventoryOpen()
    return isOpen
end

function GetItemDefs()
    return itemDefs
end

function GetPlayerItems()
    return playerData.items or {}
end

local function setNuiOpen(open)
    isOpen = open
    SetNuiFocus(open, open)
    SetNuiFocusKeepInput(false)
    if not open then
        SendNUIMessage({ action = 'close' })
    end
end

local function closeInventory()
    if not isOpen then return end
    setNuiOpen(false)
    TriggerServerEvent('mxp6:closed')
end

RegisterNetEvent('mxp6:open', function(payload)
    if not payload or not payload.player then return end

    itemDefs = payload.items or itemDefs
    playerData = payload.player

    setNuiOpen(true)
    SendNUIMessage({
        action = 'open',
        player = payload.player,
        other = payload.other,
        items = payload.items,
        specials = payload.specials,
        specialOrder = payload.specialOrder,
        columns = payload.columns
    })
end)

RegisterNetEvent('mxp6:refresh', function(player, other)
    playerData = player or playerData
    if not isOpen then return end

    SendNUIMessage({ action = 'update', player = player, other = other })
end)

RegisterNetEvent('mxp6:notify', function(reason)
    local messages = {
        too_heavy = 'Not enough space (weight).',
        no_space = 'No free slots.',
        invalid_slot = 'This item does not fit in that slot.',
        stack_limit = 'Stack limit reached.',
        cannot_split_swap = 'Cannot split onto an occupied slot.',
        not_enough = 'You do not have enough of this item.'
    }

    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(messages[reason] or 'Action failed.')
    EndTextCommandThefeedPostTicker(false, true)
end)

--- NUI callbacks ---------------------------------------------------------------

RegisterNUICallback('moveItem', function(data, cb)
    TriggerServerEvent('mxp6:moveItem', data)
    cb('ok')
end)

RegisterNUICallback('useItem', function(data, cb)
    TriggerServerEvent('mxp6:useItem', data.slot)
    cb('ok')
end)

RegisterNUICallback('equipWeapon', function(data, cb)
    EquipFromSlot(data.slot)
    cb('ok')
end)

RegisterNUICallback('dropItem', function(data, cb)
    TriggerServerEvent('mxp6:dropItem', data.slot, data.count)
    cb('ok')
end)

RegisterNUICallback('closeInventory', function(_, cb)
    closeInventory()
    cb('ok')
end)

--- keybinds ------------------------------------------------------------------

RegisterCommand('mxp6_inventory', function()
    if isOpen then
        closeInventory()
        return
    end
    if IsPauseMenuActive() or not Bridge.isReady() then return end

    local nearbyDrop = GetNearbyDropId()
    if nearbyDrop then
        TriggerServerEvent('mxp6:openContainer', 'drop', nearbyDrop)
    else
        TriggerServerEvent('mxp6:requestOpen')
    end
end, false)

RegisterKeyMapping('mxp6_inventory', 'Open inventory', 'keyboard', Config.OpenKey)

RegisterCommand('mxp6_dropitem', function(_, args)
    local slot = tonumber(args[1])
    if not slot then return end
    TriggerServerEvent('mxp6:dropItem', slot, tonumber(args[2]))
end, false)

-- close on death / pause
CreateThread(function()
    while true do
        Wait(500)
        if isOpen and (IsEntityDead(PlayerPedId()) or IsPauseMenuActive()) then
            closeInventory()
        end
    end
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == GetCurrentResourceName() and isOpen then
        SetNuiFocus(false, false)
    end
end)
