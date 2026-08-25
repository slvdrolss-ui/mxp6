local equipped = nil   -- currently equipped special slot ('primary' | 'secondary')
local UNARMED = GetHashKey('WEAPON_UNARMED')

--- Equip / holster the weapon stored in a special slot.
function EquipFromSlot(slot)
    local entry = GetPlayerItems()[slot]
    local ped = PlayerPedId()

    if not entry then
        if equipped == slot then
            SetCurrentPedWeapon(ped, UNARMED, true)
            equipped = nil
        end
        return
    end

    local def = GetItemDefs()[entry.name]
    if not def or def.type ~= 'weapon' then return end

    local item = Items[entry.name]
    if not item or not item.weaponName then return end

    local hash = GetHashKey(item.weaponName)

    if equipped == slot then
        SetCurrentPedWeapon(ped, UNARMED, true)
        equipped = nil
        return
    end

    local ammo = (entry.metadata and entry.metadata.ammo) or 0
    GiveWeaponToPed(ped, hash, ammo, false, true)
    SetPedAmmo(ped, hash, ammo)
    equipped = slot
end

--- Use the item mapped to a quick use slot.
local function useQuickSlot(slot)
    local entry = GetPlayerItems()[slot]
    if not entry then return end

    local def = GetItemDefs()[entry.name]
    if not def then return end

    if def.type == 'weapon' then
        EquipFromSlot(slot)
    elseif def.usable then
        TriggerServerEvent('mxp6:useItem', slot)
    end
end

if Config.UseHotkeys then
    local hotkeySlots = {}
    for slot, data in pairs(Config.SpecialSlots) do
        if data.hotkey then hotkeySlots[data.hotkey] = slot end
    end

    for key, slot in pairs(hotkeySlots) do
        local command = ('mxp6_hotkey_%d'):format(key)
        RegisterCommand(command, function()
            if IsInventoryOpen() or IsPauseMenuActive() then return end
            if slot == 'primary' or slot == 'secondary' then
                EquipFromSlot(slot)
            else
                useQuickSlot(slot)
            end
        end, false)
        RegisterKeyMapping(command, ('Use slot %d'):format(key), 'keyboard', tostring(key))
    end
end

--- Drop weapons that are no longer in a hand slot after an inventory refresh.
RegisterNetEvent('mxp6:refresh', function(player)
    if not equipped or not player then return end
    if not player.items[equipped] then
        SetCurrentPedWeapon(PlayerPedId(), UNARMED, true)
        RemoveAllPedWeapons(PlayerPedId(), true)
        equipped = nil
    end
end)
