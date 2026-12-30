fx_version 'cerulean'
game 'gta5'

description 'qbx_vehiclesales'
repository 'https://github.com/Qbox-project/qbx_vehiclesales'
version '1.2.0'

ox_lib 'locale'

shared_scripts {
    '@ox_lib/init.lua',
    '@qbx_core/modules/lib.lua',
}

client_scripts {
    '@qbx_core/modules/playerdata.lua',
    'mri/client/main.lua',
    'mri/client/panel.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
    'mri/server.lua',
}

ui_page 'html/ui.html'

files {
    'config/client.lua',
    'locales/*.json',
    'html/logo.svg',
    'html/ui.css',
    'html/ui.html',
    'html/vue.min.js',
    'html/ui.js',
    'mri/client/*.lua',
    'mri/locales/*.json',
    'mri/html/**/*',
}

lua54 'yes'
use_experimental_fxv2_oal 'yes'