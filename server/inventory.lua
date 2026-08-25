--- In memory inventory registry and all mutations.
Inventory = {}

local inventories = {}

--- Create (or return) an inventory.
-- @param id string        unique id, e.g. 'player:license:xxx' or 'stash:police_locker'
-- @param data table       { label, slots, maxWeight, owner, type }
function Inventory.register(id, data)
    if inventories[id] then return inventories[id] end

    local inv = {
        id = id,
        type = data.type or 'stash',
        label = data.label or 'CONTAINER',
        slots = data.slots or Config.PlayerSlots,
        maxWeight = data.maxWeight or Config.PlayerMaxWeight,
        owner = data.owner,
        items = data.items or {},
        weight = 0.0
    }

    inv.weight = Utils.calculateWeight(inv.items)
    inventories[id] = inv
    return inv
end

function Inventory.get(id)
    return inventories[id]
end

function Inventory.remove(id)
    inventories[id] = nil
end

function Inventory.all()
    return inventories
end

function Inventory.refreshWeight(inv)
    inv.weight = Utils.calculateWeight(inv.items)
    return inv.weight
end

local function firstFreeSlot(inv)
    for slot = 1, inv.slots do
        if not inv.items[slot] then return slot end
    end
    return nil
end

--- Find a slot holding `name` with room left in its stack.
local function stackableSlot(inv, name, metadata)
    local max = Utils.maxStack(name)
    if max <= 1 then return nil end

    for slot = 1, inv.slots do
        local entry = inv.items[slot]
        if entry and entry.name == name and entry.count < max then
            -- items with metadata never merge (serials, durability, ...)
            local hasMeta = (entry.metadata and next(entry.metadata) ~= nil) or (metadata and next(metadata) ~= nil)
            if not hasMeta then return slot end
        end
    end
    return nil
end

function Inventory.canCarry(inv, name, count)
    local item = GetItem(name)
    if not item then return false end
    return (inv.weight + (item.weight * count)) <= inv.maxWeight
end

--- Add an item. Returns true, or false + reason.
function Inventory.addItem(inv, name, count, metadata, slot)
    local item = GetItem(name)
    if not item then return false, 'invalid_item' end

    count = math.max(1, math.floor(count or 1))
    if not Inventory.canCarry(inv, name, count) then return false, 'too_heavy' end

    local remaining = count
    local max = Utils.maxStack(name)

    if slot then
        local entry = inv.items[slot]
        if entry and entry.name ~= name then return false, 'slot_taken' end
        if not Utils.canPlace(slot, name) then return false, 'invalid_slot' end

        local current = entry and entry.count or 0
        if current + remaining > max then return false, 'stack_limit' end

        inv.items[slot] = { name = name, count = current + remaining, metadata = metadata or (entry and entry.metadata) or {} }
        Inventory.refreshWeight(inv)
        return true
    end

    while remaining > 0 do
        local target = stackableSlot(inv, name, metadata)
        if target then
            local entry = inv.items[target]
            local room = max - entry.count
            local moved = math.min(room, remaining)
            entry.count = entry.count + moved
            remaining = remaining - moved
        else
            local free = firstFreeSlot(inv)
            if not free then
                Inventory.refreshWeight(inv)
                return false, 'no_space'
            end
            local moved = math.min(max, remaining)
            inv.items[free] = { name = name, count = moved, metadata = metadata or {} }
            remaining = remaining - moved
        end
    end

    Inventory.refreshWeight(inv)
    return true
end

--- Remove `count` of an item, optionally from a specific slot.
function Inventory.removeItem(inv, name, count, slot)
    count = math.max(1, math.floor(count or 1))

    if slot then
        local entry = inv.items[slot]
        if not entry or entry.name ~= name or entry.count < count then return false, 'not_enough' end

        entry.count = entry.count - count
        if entry.count <= 0 then inv.items[slot] = nil end
        Inventory.refreshWeight(inv)
        return true
    end

    if Inventory.getItemCount(inv, name) < count then return false, 'not_enough' end

    local remaining = count
    for key, entry in pairs(inv.items) do
        if entry.name == name then
            local taken = math.min(entry.count, remaining)
            entry.count = entry.count - taken
            remaining = remaining - taken
            if entry.count <= 0 then inv.items[key] = nil end
            if remaining <= 0 then break end
        end
    end

    Inventory.refreshWeight(inv)
    return true
end

function Inventory.getItemCount(inv, name)
    local total = 0
    for _, entry in pairs(inv.items) do
        if entry.name == name then total = total + entry.count end
    end
    return total
end

--- Move / swap / split between two inventories (or inside one).
function Inventory.move(fromInv, fromSlot, toInv, toSlot, count)
    local source = fromInv.items[fromSlot]
    if not source then return false, 'empty_slot' end

    count = math.max(1, math.min(math.floor(count or source.count), source.count))
    if not Utils.canPlace(toSlot, source.name) then return false, 'invalid_slot' end

    local target = toInv.items[toSlot]
    local item = GetItem(source.name)
    if not item then return false, 'invalid_item' end

    -- weight check only matters when crossing inventories
    if fromInv.id ~= toInv.id then
        local incoming = item.weight * count
        local outgoing = target and (GetItem(target.name) and GetItem(target.name).weight * target.count) or 0
        if (toInv.weight + incoming - (target and count == source.count and outgoing or 0)) > toInv.maxWeight then
            return false, 'too_heavy'
        end
    end

    if not target then
        toInv.items[toSlot] = { name = source.name, count = count, metadata = source.metadata }
        source.count = source.count - count
        if source.count <= 0 then fromInv.items[fromSlot] = nil end
    elseif target.name == source.name and Utils.maxStack(source.name) > 1
        and (target.metadata == nil or next(target.metadata) == nil)
        and (source.metadata == nil or next(source.metadata) == nil) then
        local room = Utils.maxStack(source.name) - target.count
        local moved = math.min(room, count)
        if moved <= 0 then return false, 'stack_limit' end
        target.count = target.count + moved
        source.count = source.count - moved
        if source.count <= 0 then fromInv.items[fromSlot] = nil end
    else
        -- swap, only valid when moving the whole stack and the target fits the source slot
        if count ~= source.count then return false, 'cannot_split_swap' end
        if not Utils.canPlace(fromSlot, target.name) then return false, 'invalid_slot' end
        fromInv.items[fromSlot] = target
        toInv.items[toSlot] = source
    end

    Inventory.refreshWeight(fromInv)
    Inventory.refreshWeight(toInv)
    return true
end

--- Payload sent to the NUI. Slot keys are stringified so json.encode always
--- produces an object instead of a (1 based) array.
function Inventory.toPayload(inv)
    local items = {}
    for slot, entry in pairs(inv.items) do
        items[tostring(slot)] = entry
    end

    return {
        id = inv.id,
        label = inv.label,
        slots = inv.slots,
        maxWeight = inv.maxWeight,
        weight = inv.weight,
        items = items
    }
end
