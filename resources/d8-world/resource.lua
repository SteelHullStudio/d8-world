-- d8-world: which world a Day8 server makes, and what lies in it: land, water, towns, streets, roads, bridges, signs
-- and a deadly rim. Settings: config.lua (made from config.default.lua at the first start). All of them: SETTINGS.md in
-- the download.
name 'd8-world'
version '0.15.0'
author 'Steel Hull Studio'
description 'Makes the world of a Day8 server: land and coast, drawn maps, towns with their own streets, highways, bridges and signs'
game_version '3.5'
min_core_version '0.7.260'

config 'config.lua'
-- shared/own.lua and world/start.lua are read before the rest: the first reads your settings, the second looks if a
-- world can be made at all.
world_scripts { 'shared/own.lua', 'shared/*.lua', 'presets/*.lua', 'world/start.lua', 'world/*.lua' }
content_scripts { 'shared/own.lua', 'shared/*.lua', 'presets/*.lua', 'content/*.lua' }
server_scripts { 'shared/own.lua', 'shared/*.lua', 'presets/*.lua', 'server/*.lua' }
-- For other server scripts: exports['d8-world']:HowDeadly(x, z), 0 = safe to 1 = the worst place there is.
client_scripts { 'client/*.lua' }
ui_page 'html/index.html'
files { 'html/index.html' }
