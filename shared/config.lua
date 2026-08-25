Config = {}

-- Player inventory grid. The reference layout is 5 columns x 6 rows.
Config.Columns = 5
Config.Rows = 6
Config.PlayerSlots = Config.Columns * Config.Rows
Config.PlayerMaxWeight = 100.0

-- Special (non grid) slots rendered in the middle column of the UI.
-- The keys are also the slot ids used by the server.
Config.SpecialSlots = {
    primary = { label = 'PRIMARY', hotkey = 1, accepts = 'weapon' },
    secondary = { label = 'SECONDARY', hotkey = 2, accepts = 'weapon' },
    quick1 = { label = 'QUICK USE', hotkey = 3, accepts = 'any' },
    quick2 = { label = 'QUICK USE', hotkey = 4, accepts = 'any' },
    quick3 = { label = 'QUICK USE', hotkey = 5, accepts = 'any' },
    gear = { label = 'GEAR', hotkey = false, accepts = 'gear' }
}

-- Order matters, it is the render order of the middle column.
Config.SpecialOrder = { 'primary', 'secondary', 'quick1', 'quick2', 'quick3', 'gear' }

Config.OpenKey = 'i'          -- default keybind to open the inventory
Config.UseHotkeys = true      -- 1..5 use / equip the mapped slot
Config.DropKeepTime = 15      -- minutes a ground drop stays in the world
Config.DropSlots = 30
Config.DropMaxWeight = 500.0
Config.MaxInteractDistance = 2.5

-- Persistence backend: 'oxmysql' (requires oxmysql + sql/inventory.sql) or 'kvp'
-- (server side file storage, works with zero dependencies).
Config.Persistence = 'kvp'

-- Stashes / containers keyed by id. Opened with exports or the /stash command.
Config.Stashes = {
    ['police_locker'] = { label = 'POLICE LOCKER', slots = 30, maxWeight = 200.0, coords = vector3(452.6, -980.0, 30.68) },
    ['trunk_default'] = { label = 'TRUNK', slots = 30, maxWeight = 150.0 }
}

Config.Rarities = {
    common = '#8d8d8d',
    green = '#37d67a',
    blue = '#2f80ed',
    red = '#eb5757',
    orange = '#f2994a'
}
