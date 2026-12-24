-- d8-world: what kind of world a server makes, and how far players can go in it. The world is made once; one that exists is never touched.
name 'd8-world'
version '0.11.0'
author 'Steel Hull Studio'
description 'What kind of world a Day8 server makes: biomes, land, water, coast, towns and how far you can go'
game_version '3.5'

config 'config.lua'
world_scripts { 'shared/*.lua', 'presets/*.lua', 'world/*.lua' }
content_scripts { 'shared/*.lua', 'presets/*.lua', 'content/*.lua' }
server_scripts { 'shared/*.lua', 'presets/*.lua', 'server/*.lua' }
-- For other server scripts: exports['d8-world']:HowDeadly(x, z), 0 = safe to 1 = the worst place there is.
client_scripts { 'client/*.lua' }
ui_page 'html/index.html'
files { 'html/index.html' }
