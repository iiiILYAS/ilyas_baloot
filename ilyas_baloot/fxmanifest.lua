fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'ilyas_baloot'
author 'ILYAS'
description 'Majlis Baloot: Saudi baloot on a real table, every card is a 3D piece'
version '1.0.0'

dependencies {
    '/server:7290',
    '/onesync',
}

shared_scripts {
    'config.lua',
    'locales.lua',
    'shared/rules.lua',
    'shared/bot.lua',
    'shared/times.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/frames.lua',
    'client/props.lua',
    'client/page.lua',
    'client/sets.lua',
    'client/view.lua',
    'client/people.lua',
    'client/stage.lua',
    'client/signs.lua',
    'client/seat.lua',
    'client/place.lua',
    'client/main.lua',
}

server_scripts {
    'bridge/server.lua',
    'server/players.lua',
    'server/tables.lua',
    'server/signs.lua',
    'server/main.lua',
}

ui_page 'web/index.html'

files {
    'stream/ilyas_baloot.ytyp',
    'web/*.html',
    'web/*.js',
    'web/*.png',
    'web/*.ttf',
    'web/sounds/*.ogg',
}

data_file 'DLC_ITYP_REQUEST' 'stream/ilyas_baloot.ytyp'

escrow_ignore {
    'config.lua',
    'locales.lua',
    'bridge/*.lua',
    'install/*',
}
