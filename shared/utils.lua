Utils = {}

function Utils.round(value, decimals)
    local mult = 10 ^ (decimals or 2)
    return math.floor(value * mult + 0.5) / mult
end

--- Total weight of an inventory table ({ [slot] = { name, count } }).
function Utils.calculateWeight(items)
    local weight = 0.0
    for _, slot in pairs(items or {}) do
        local item = GetItem(slot.name)
        if item then
            weight = weight + (item.weight * slot.count)
        end
    end
    return Utils.round(weight, 2)
end

--- Whether a slot id belongs to the special (middle column) slots.
function Utils.isSpecialSlot(slot)
    return type(slot) == 'string' and Config.SpecialSlots[slot] ~= nil
end

--- Validate that an item may be placed in a slot.
function Utils.canPlace(slot, itemName)
    local special = type(slot) == 'string' and Config.SpecialSlots[slot]
    if not special then return true end

    local item = GetItem(itemName)
    if not item then return false end

    if special.accepts == 'any' then return true end
    if special.accepts == 'weapon' then return item.type == 'weapon' end
    if special.accepts == 'gear' then return item.type == 'gear' end
    return false
end

function Utils.maxStack(itemName)
    local item = GetItem(itemName)
    return item and item.stack or 1
end
