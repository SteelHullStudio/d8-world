-- Great lake of d8-world as a map of its own
-- In singleplayer: the World generator of the Day8 Launcher shows it as a start, with d8-world switched on as well.
-- On a server: ensure d8-world-greatlake below ensure d8-world.
name 'd8-world-greatlake'
version '0.15.0'
author 'Steel Hull Studio'
description 'Great lake of d8-world as a map of its own'

dependency 'd8-world'
world_map 'map.lua'

world_generator {
    kind = 'map',
    title = 'Great lake',
    about = 'Our own drawn map of 12 by 12 km: a great river with a lake, snow on the tops, a walled capital, 18 more towns, highways with exits, and a railway with d8-rails. Made by d8-world.',
    presets = {
        { id = 'greatlake', name = 'Great lake (size 12288)',
          about = 'Switch d8-world on as well, and choose 12 km (12288): the map is drawn for that size. In another size the game makes its own world, without d8-world.' },
    },
}
