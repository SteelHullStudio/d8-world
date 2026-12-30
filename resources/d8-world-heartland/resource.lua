-- Heartland of d8-world as a map of its own
-- In singleplayer: the World generator of the Day8 Launcher shows it as a start, with d8-world switched on as well.
-- On a server: ensure d8-world-heartland below ensure d8-world.
name 'd8-world-heartland'
version '0.15.0'
author 'Steel Hull Studio'
description 'Heartland of d8-world as a map of its own'

dependency 'd8-world'
world_map 'map.lua'

world_generator {
    kind = 'map',
    title = 'Heartland',
    about = 'Green land to the edge: mountains, two large lakes, rivers, one real city and towns down to hamlets. Wasteland all round, its outer half deadly. Made by d8-world.',
    presets = {
        { id = 'heartland', name = 'Heartland (size 4096 to 10240)',
          about = 'Switch d8-world on as well, and choose a size from 4 km (4096) to 10 km (10240). Another seed gives another land.' },
    },
}
