local playerInventories = {}   -- source -> inventory id
local openWith = {}            -- source -> secondary inventory id
local drops = {}               -- dropId -> { coords, expires }
local dropCounter = 0

local function playerInvId(identifier)
    return ('player:%s'):format(identifier)
end

--- Item definitions sent to the NUI once per open.
local function itemDefinitions()
    local defs = {}
    for name, item in pairs(Items) do
        defs[name] = {
            label = item.label,
            weight = item.weight,
            stack = item.stack,
            image = item.image,
            usable = item.usable or false,
            type = item.type or 'item',
            durability = item.durability or false,
            rarityColor = Config.Rarities[item.rarity or 'common'] or Config.Rarities.common
        }
    end
    return defs
end

local function specialsPayload()
    local specials = {}
    for slot, data in pairs(Config.SpecialSlots) do
        specials[slot] = { label = data.label, hotkey = data.hotkey or false, accepts = data.accepts }
    end
    return specials
end

local function getPlayerInventory(source)
    local id = playerInventories[source]
    return id and Inventory.get(id) or nil
end

local function savePlayer(source)
    local inv = getPlayerInventory(source)
    if inv then Storage.save(inv.id, inv.items) end
end

local function sendUpdate(source)
    local inv = getPlayerInventory(source)
    if not inv then return end

    local other = openWith[source] and Inventory.get(openWith[source])
    TriggerClientEvent('mxp6:refresh', source, Inventory.toPayload(inv), other and Inventory.toPayload(other) or nil)

    -- keep everybody else looking at the same container in sync
    if other then
        for target, id in pairs(openWith) do
            if target ~= source and id == other.id then
                local targetInv = getPlayerInventory(target)
                if targetInv then
                    TriggerClientEvent('mxp6:refresh', target, Inventory.toPayload(targetInv), Inventory.toPayload(other))
                end
            end
        end
    end
end

local function loadPlayer(source)
    local identifier = Bridge.getIdentifier(source)
    if not identifier then return nil end

    local id = playerInvId(identifier)
    local inv = Inventory.get(id)

    if not inv then
        local stored = Storage.load(id) or {}
        local items = {}
        for slot, entry in pairs(stored) do
            items[tonumber(slot) or slot] = entry
        end

        inv = Inventory.register(id, {
            type = 'player',
            label = 'BACKPACK',
            slots = Config.PlayerSlots,
            maxWeight = Config.PlayerMaxWeight,
            owner = identifier,
            items = items
        })
    end

    playerInventories[source] = id
    return inv
end

--- Resolve an inventory id received from the client to a real inventory.
local function resolveInventory(source, id)
    if id == 'player' then return getPlayerInventory(source) end
    if openWith[source] and openWith[source] == id then return Inventory.get(id) end
    return nil
end

AddEventHandler('playerJoining', function()
    loadPlayer(source)
end)

local function openInventory(src, secondaryId)
    local inv = loadPlayer(src)
    if not inv then return end

    local other
    if secondaryId then
        other = Inventory.get(secondaryId)
        if other then
            openWith[src] = secondaryId
        end
    end

    TriggerClientEvent('mxp6:open', src, {
        player = Inventory.toPayload(inv),
        other = other and Inventory.toPayload(other) or nil,
        items = itemDefinitions(),
        specials = specialsPayload(),
        specialOrder = Config.SpecialOrder,
        columns = Config.Columns
    })
end

RegisterNetEvent('mxp6:requestOpen', function(secondaryId)
    openInventory(source, secondaryId)
end)

RegisterNetEvent('mxp6:closed', function()
    local src = source
    savePlayer(src)

    local otherId = openWith[src]
    if otherId then
        local other = Inventory.get(otherId)
        if other and other.type == 'stash' then Storage.save(otherId, other.items) end
        openWith[src] = nil
    end
end)

RegisterNetEvent('mxp6:moveItem', function(data)
    local src = source
    if type(data) ~= 'table' then return end

    local fromInv = resolveInventory(src, data.fromInventory)
    local toInv = resolveInventory(src, data.toInventory)
    if not fromInv or not toInv then return end

    local ok, reason = Inventory.move(fromInv, data.fromSlot, toInv, data.toSlot, data.count)
    if not ok then
        TriggerClientEvent('mxp6:notify', src, reason or 'move_failed')
    elseif fromInv.type == 'drop' or toInv.type == 'drop' then
        TriggerClientEvent('mxp6:syncDrops', -1, drops)
    end

    sendUpdate(src)
end)

RegisterNetEvent('mxp6:useItem', function(slot)
    local src = source
    local inv = getPlayerInventory(src)
    if not inv then return end

    local entry = inv.items[slot] or inv.items[tonumber(slot) or -1]
    if not entry then return end

    local item = GetItem(entry.name)
    if not item or not item.usable then return end

    -- let other resources react, e.g. medical / phone scripts
    TriggerEvent('mxp6:itemUsed', src, entry.name, entry.metadata)
    TriggerClientEvent('mxp6:itemUsed', src, entry.name, entry.metadata)

    if item.consumable ~= false and item.type == 'item' then
        Inventory.removeItem(inv, entry.name, 1, slot)
    end

    sendUpdate(src)
end)

RegisterNetEvent('mxp6:dropItem', function(slot, count)
    local src = source
    local inv = getPlayerInventory(src)
    if not inv then return end

    local entry = inv.items[slot]
    if not entry then return end

    count = math.max(1, math.min(count or entry.count, entry.count))
    local coords = GetEntityCoords(GetPlayerPed(src))
    dropCounter = dropCounter + 1
    local dropId = ('drop:%d'):format(dropCounter)

    local drop = Inventory.register(dropId, {
        type = 'drop',
        label = 'GROUND',
        slots = Config.DropSlots,
        maxWeight = Config.DropMaxWeight
    })

    local ok = Inventory.addItem(drop, entry.name, count, entry.metadata)
    if not ok then
        Inventory.remove(dropId)
        return
    end

    Inventory.removeItem(inv, entry.name, count, slot)
    drops[dropId] = { coords = { x = coords.x, y = coords.y, z = coords.z }, expires = os.time() + (Config.DropKeepTime * 60) }

    TriggerClientEvent('mxp6:syncDrops', -1, drops)
    sendUpdate(src)
end)

--- Open a nearby drop / stash from the client.
RegisterNetEvent('mxp6:openContainer', function(kind, id)
    local src = source

    if kind == 'drop' then
        if not drops[id] or not Inventory.get(id) then return end
    elseif kind == 'stash' then
        local stash = Config.Stashes[id]
        if not stash then return end

        local invId = ('stash:%s'):format(id)
        if not Inventory.get(invId) then
            local stored = Storage.load(invId) or {}
            local items = {}
            for slot, entry in pairs(stored) do
                items[tonumber(slot) or slot] = entry
            end
            Inventory.register(invId, {
                type = 'stash',
                label = stash.label,
                slots = stash.slots,
                maxWeight = stash.maxWeight,
                items = items
            })
        end
        id = invId
    else
        return
    end

    openWith[src] = id
    openInventory(src, id)
end)

AddEventHandler('playerDropped', function()
    local src = source
    savePlayer(src)
    playerInventories[src] = nil
    openWith[src] = nil
end)

-- periodic autosave + drop cleanup
CreateThread(function()
    while true do
        Wait(60000)

        for src in pairs(playerInventories) do savePlayer(src) end

        local now = os.time()
        local changed = false
        for id, drop in pairs(drops) do
            if drop.expires <= now then
                drops[id] = nil
                Inventory.remove(id)
                changed = true
            end
        end
        if changed then TriggerClientEvent('mxp6:syncDrops', -1, drops) end
    end
end)

--- exports for other resources -------------------------------------------------

exports('addItem', function(source, name, count, metadata, slot)
    local inv = getPlayerInventory(source) or loadPlayer(source)
    if not inv then return false end

    local ok, reason = Inventory.addItem(inv, name, count, metadata, slot)
    if ok then sendUpdate(source) end
    return ok, reason
end)

exports('removeItem', function(source, name, count, slot)
    local inv = getPlayerInventory(source)
    if not inv then return false end

    local ok, reason = Inventory.removeItem(inv, name, count, slot)
    if ok then sendUpdate(source) end
    return ok, reason
end)

exports('getItemCount', function(source, name)
    local inv = getPlayerInventory(source)
    return inv and Inventory.getItemCount(inv, name) or 0
end)

exports('canCarryItem', function(source, name, count)
    local inv = getPlayerInventory(source)
    return inv and Inventory.canCarry(inv, name, count) or false
end)

exports('openStash', function(source, stashId)
    local stash = Config.Stashes[stashId]
    if not stash then return false end

    local invId = ('stash:%s'):format(stashId)
    if not Inventory.get(invId) then
        local stored = Storage.load(invId) or {}
        local items = {}
        for slot, entry in pairs(stored) do
            items[tonumber(slot) or slot] = entry
        end
        Inventory.register(invId, {
            type = 'stash',
            label = stash.label,
            slots = stash.slots,
            maxWeight = stash.maxWeight,
            items = items
        })
    end

    openInventory(source, invId)
    return true
end)

--- admin helpers ---------------------------------------------------------------

RegisterCommand('giveitem', function(source, args)
    if source ~= 0 and not IsPlayerAceAllowed(source, 'command.giveitem') then return end

    local target = tonumber(args[1])
    local name = args[2]
    local count = tonumber(args[3]) or 1
    if not target or not name then return end

    local inv = getPlayerInventory(target) or loadPlayer(target)
    if not inv then return end

    local ok, reason = Inventory.addItem(inv, name, count)
    print(('[mxp6] giveitem %s x%s -> %s : %s'):format(name, count, target, ok and 'ok' or reason))
    if ok then sendUpdate(target) end
end, true)

RegisterCommand('clearinv', function(source, args)
    if source ~= 0 and not IsPlayerAceAllowed(source, 'command.clearinv') then return end

    local target = tonumber(args[1]) or source
    local inv = getPlayerInventory(target)
    if not inv then return end

    inv.items = {}
    Inventory.refreshWeight(inv)
    savePlayer(target)
    sendUpdate(target)
end, true)
