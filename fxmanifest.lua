fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'mxp6_inventory'
author 'mxp6'
version '1.0.0'
description 'Grid based NUI inventory (standalone, with ESX/QBCore bridge)'

shared_scripts {
    'shared/config.lua',
    'shared/items.lua',
    'shared/utils.lua'
}

client_scripts {
    'bridge/client.lua',
    'client/main.lua',
    'client/weapons.lua',
    'client/drops.lua'
}

server_scripts {
    'bridge/server.lua',
    'server/storage.lua',
    'server/inventory.lua',
    'server/main.lua'
}

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js',
    'web/images/*.png',
    'web/images/*.webp'
}
