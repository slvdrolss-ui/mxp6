--- Persistence layer. Two backends: oxmysql or json files inside the resource.
Storage = {}

local FILE_DIR = 'data'

local function fileName(key)
    return ('%s/%s.json'):format(FILE_DIR, (key:gsub('[^%w_%-]', '_')))
end

local function useSql()
    return Config.Persistence == 'oxmysql' and GetResourceState('oxmysql') == 'started'
end

function Storage.load(key)
    if useSql() then
        local row = MySQL.single.await('SELECT data FROM mxp6_inventories WHERE owner = ?', { key })
        if row and row.data then
            return json.decode(row.data)
        end
        return nil
    end

    local raw = LoadResourceFile(GetCurrentResourceName(), fileName(key))
    if not raw or raw == '' then return nil end

    local ok, decoded = pcall(json.decode, raw)
    return ok and decoded or nil
end

function Storage.save(key, items)
    local encoded = json.encode(items or {})

    if useSql() then
        MySQL.prepare.await(
            'INSERT INTO mxp6_inventories (owner, data) VALUES (?, ?) ON DUPLICATE KEY UPDATE data = VALUES(data)',
            { key, encoded }
        )
        return
    end

    SaveResourceFile(GetCurrentResourceName(), fileName(key), encoded, -1)
end
