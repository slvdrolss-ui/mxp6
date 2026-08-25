-- name = {
--   label, weight (kg), stack (max in one slot, 1 = not stackable),
--   rarity (border colour, see Config.Rarities), image (web/images/<file>),
--   usable, type ('item' | 'weapon' | 'gear' | 'ammo'),
--   durability = true -> the slot shows a timer/condition bar
-- }
Items = {
    cash = { label = 'Cash', weight = 0.0, stack = 1000000, rarity = 'green', image = 'cash.png', type = 'item' },
    radio = { label = 'Radio', weight = 0.5, stack = 1, rarity = 'green', image = 'radio.png', usable = true, type = 'item' },
    phone = { label = 'Phone', weight = 0.3, stack = 1, rarity = 'blue', image = 'phone.png', usable = true, type = 'item' },
    burner_phone = { label = 'Burner Phone', weight = 0.3, stack = 1, rarity = 'blue', image = 'burner_phone.png', usable = true, type = 'item' },
    tablet = { label = 'Tablet', weight = 0.8, stack = 1, rarity = 'blue', image = 'tablet.png', usable = true, type = 'item' },
    crowbar = { label = 'Crowbar', weight = 2.0, stack = 1, rarity = 'common', image = 'crowbar.png', usable = true, type = 'item' },
    lockpick = { label = 'Lockpick', weight = 0.2, stack = 5, rarity = 'common', image = 'lockpick.png', usable = true, type = 'item' },
    oxygen_tank = { label = 'Oxygen Tank', weight = 6.0, stack = 1, rarity = 'blue', image = 'oxygen_tank.png', usable = true, type = 'gear' },
    armour = { label = 'Body Armour', weight = 5.0, stack = 1, rarity = 'green', image = 'armour.png', usable = true, type = 'gear' },
    radio_scanner = { label = 'Radio Scanner', weight = 1.5, stack = 1, rarity = 'common', image = 'scanner.png', usable = true, type = 'item' },
    speaker = { label = 'Speaker', weight = 4.0, stack = 1, rarity = 'common', image = 'speaker.png', usable = true, type = 'item' },
    duct_tape = { label = 'Duct Tape', weight = 0.4, stack = 10, rarity = 'common', image = 'duct_tape.png', usable = true, type = 'item' },
    flashlight = { label = 'Flashlight', weight = 0.5, stack = 1, rarity = 'common', image = 'flashlight.png', usable = true, type = 'item' },
    firstaid = { label = 'First Aid Kit', weight = 2.5, stack = 3, rarity = 'common', image = 'firstaid.png', usable = true, type = 'item' },
    bandage = { label = 'Bandage', weight = 0.1, stack = 20, rarity = 'common', image = 'bandage.png', usable = true, type = 'item' },
    painkillers = { label = 'Painkillers', weight = 0.1, stack = 20, rarity = 'common', image = 'painkillers.png', usable = true, type = 'item' },
    camera = { label = 'Camera', weight = 1.8, stack = 1, rarity = 'common', image = 'camera.png', usable = true, type = 'item' },
    gps = { label = 'GPS', weight = 0.4, stack = 1, rarity = 'common', image = 'gps.png', usable = true, type = 'item' },
    handcuffs = { label = 'Handcuffs', weight = 0.6, stack = 1, rarity = 'common', image = 'handcuffs.png', usable = true, type = 'item' },
    water = { label = 'Water', weight = 0.5, stack = 12, rarity = 'common', image = 'water.png', usable = true, type = 'item' },
    thermite = { label = 'Thermite', weight = 1.0, stack = 5, rarity = 'orange', image = 'thermite.png', usable = true, type = 'item' },
    drill = { label = 'Drill', weight = 8.0, stack = 1, rarity = 'common', image = 'drill.png', usable = true, type = 'item' },
    screwdriver = { label = 'Screwdriver', weight = 0.5, stack = 5, rarity = 'common', image = 'screwdriver.png', usable = true, type = 'item' },
    hammer = { label = 'Hammer', weight = 1.5, stack = 1, rarity = 'orange', image = 'hammer.png', usable = true, type = 'item' },
    zipties = { label = 'Zipties', weight = 0.2, stack = 10, rarity = 'common', image = 'zipties.png', usable = true, type = 'item' },

    -- ammo / attachments
    ammo_pistol = { label = 'Pistol Mag', weight = 0.6, stack = 5, rarity = 'blue', image = 'ammo_pistol.png', type = 'ammo', durability = true },
    ammo_smg = { label = 'SMG Mag', weight = 0.9, stack = 5, rarity = 'blue', image = 'ammo_smg.png', type = 'ammo', durability = true },
    ammo_rifle = { label = 'Rifle Mag', weight = 1.2, stack = 5, rarity = 'blue', image = 'ammo_rifle.png', type = 'ammo', durability = true },

    -- weapons
    weapon_pistol = { label = 'Pistol', weight = 1.5, stack = 1, rarity = 'blue', image = 'weapon_pistol.png', type = 'weapon', ammo = 'ammo_pistol', weaponName = 'WEAPON_PISTOL' },
    weapon_stungun = { label = 'Stun Gun', weight = 1.2, stack = 1, rarity = 'blue', image = 'weapon_stungun.png', type = 'weapon', weaponName = 'WEAPON_STUNGUN' },
    weapon_smg = { label = 'SMG', weight = 3.0, stack = 1, rarity = 'blue', image = 'weapon_smg.png', type = 'weapon', ammo = 'ammo_smg', weaponName = 'WEAPON_SMG' },
    weapon_knife = { label = 'Knife', weight = 0.8, stack = 1, rarity = 'common', image = 'weapon_knife.png', type = 'weapon', weaponName = 'WEAPON_KNIFE' }
}

function GetItem(name)
    return name and Items[name] or nil
end
