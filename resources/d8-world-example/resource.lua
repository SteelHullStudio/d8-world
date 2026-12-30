-- The example map of d8-world as a resource of its own, to copy for a map of yours
-- In singleplayer: the World generator of the Day8 Launcher shows it as a start, with d8-world switched on as well.
-- On a server: ensure d8-world-example below ensure d8-world.
name 'd8-world-example'
version '0.15.0'
author 'Steel Hull Studio'
description 'The example map of d8-world as a resource of its own, to copy for a map of yours'

dependency 'd8-world'
world_map 'map.lua'

world_generator {
    kind = 'map',
    title = 'Example map',
    about = 'A small drawn map of 6 by 6 km to make your own from: a lake, a mountain, five towns, roads and a railway. Copy this folder for a map of your own (docs/MAKE_A_MAP.md). Made by d8-world.',
    presets = {
        { id = 'example', name = 'Example map (size 6144)',
          about = 'Switch d8-world on as well, and choose 6 km (6144): the map is drawn for that size. In another size the game makes its own world, without d8-world.' },
    },
}
