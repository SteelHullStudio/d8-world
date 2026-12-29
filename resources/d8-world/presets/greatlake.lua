Presets = Presets or {}
Presets['greatlake'] = {
    size = 12288,       -- the world_size this map is drawn for
    -- How often each biome is chosen. Only what is more than 0 exists; the strip below is laid over it.
    biomes = { forest = 100, burnt_forest = 0, desert = 0, snow = 0, wasteland = 0 },
    land = { plains = 5, hills = 4, mountains = 0 },         -- the game's mountains are loose lumps; the real ones are below
    water = { rivers = 0, lakes = 0, craters = 0, canyons = 0 },     -- the game's loose pieces; the real ones are below
    borders = { north = 'land', east = 'land', south = 'land', west = 'land' },     -- no sea anywhere

    island = { on = false, relief = 7 },    -- relief: metres the plains go gently up and down

    -- The land comes from a drawing instead of from chance: the same world for everybody. Made by tools/land.py out of
    -- tools/sketch.py.
    drawing = {
        height = 'land/height.png',     -- metres x 256, 16 bit; under water it is the bed
        water = 'land/water.png',       -- the surface, the same way; 0 = dry
        trees = 'land/trees.png',       -- the woods: white = dense, black = open grass
        densest = 1,                    -- 0 to 1: lower makes every wood thinner, for slower PCs
        snow = 168,                     -- metres: the snow biome lies only above this
        ragged = 9,                     -- metres its border goes up and down
        -- The railway, for d8-rails: a ring past the towns, and the line from Havenstad to Hoofdstad that joins it.
        -- They pass beside the towns: a town finds no room where a railway runs, and then stands somewhere else.
        rails = {
            { closed = true, points = { { -3230, -60 }, { -3225, -560 }, { -3080, -1020 }, { -2880, -1500 }, { -2790, -2000 },
                    { -2560, -2480 }, { -2150, -2850 }, { -1720, -3060 }, { -1250, -2850 }, { -700, -2380 }, { -100, -2210 },
                    { 450, -2300 }, { 1229, -3130 }, { 2100, -3190 }, { 2700, -3130 }, { 3480, -2640 }, { 3800, -1900 },
                    { 3850, -1229 }, { 3560, -300 }, { 3480, 430 }, { 3400, 900 }, { 3230, 1400 }, { 3040, 2000 },
                    { 2850, 2500 }, { 2560, 2870 }, { 2150, 3080 }, { 1650, 3180 }, { 1300, 3330 }, { 1050, 3410 },
                    { 770, 3430 }, { 480, 3530 }, { 100, 3600 }, { -180, 3540 }, { -480, 3390 }, { -690, 3080 }, { -960, 2870 },
                    { -1500, 2900 }, { -2100, 3060 }, { -2642, 3170 }, { -3250, 2850 }, { -3502, 2300 }, { -3580, 1229 } } },
            { points = { { 1520, 3225 }, { 1250, 3090 }, { 1040, 2720 }, { 840, 2450 }, { 560, 2350 }, { 400, 2130 },
                    { 340, 1780 }, { 120, 1390 }, { -10, 983 }, { -20, 123 }, { 20, -700 }, { 190, -1100 }, { 280, -1500 },
                    { 380, -1950 }, { 560, -2420 } } },
        },
        stations = {
            { name = 'Hoofdstad', x = -830, z = -2700 },
            { name = 'Havenstad', x = 130, z = 3560 },
            { name = 'Weststad', x = -3625, z = -246 },
            { name = 'Ooststad', x = 3871, z = 369 },
            { name = 'Spoordorp', x = -1782, z = -3379 },
            { name = 'Rivierdorp', x = 3502, z = -3011 },
            { name = 'Bergdorp', x = 3133, z = 3133 },
            { name = 'Meerdorp', x = -2458, z = 3342 },
            { name = 'Meerzicht', x = 150, z = 1560 },
        },
        -- Where a highway lies high enough to go over the railway on a bridge; everywhere else the line goes over the highway.
        over = { { x = 842, z = 3448, kind = 'over_rails' }, { x = -820, z = 3155, kind = 'over_rails' } },
        -- Places at the water, each once. shape = how the building stands to the water (Docks in shared/buildings.lua);
        -- without it: on the bank.
        places = {
            { place = 'harbour with a quay and sheds', x = 553, z = 2028, name = 'docks_03', shape = 'docks_03' },
            { place = 'fishing village', x = -2765, z = 922, name = 'docks_02', shape = 'docks_02' },
            { place = 'tackle shop', x = -4030, z = 0, name = 'docks_01', shape = 'docks_01' },
            { place = 'ferry house and landing', x = 369, z = -799, name = 'docks_05', shape = 'docks_05' },
            { place = 'fishing spot with jetties', x = 3871, z = -3379, name = 'docks_04', shape = 'docks_04' },
            { place = 'hotel at the lake', x = 2359, z = 307, name = 'lodge_01' },
            { place = 'waterworks', x = 2519, z = -2765, name = 'utility_waterworks_01' },
            { place = 'army post at the river', x = 4977, z = -2114, name = 'army_camp_08' },
            { place = 'campsite at the lake', x = -3011, z = -1536, name = 'site_camp_01' },
            { place = 'campsite at the lake', x = -3011, z = -1536, name = 'site_camp_05' },
            { place = 'campsite at the lake', x = -3011, z = -1536, name = 'site_camp_09' },
            { place = 'log cabins with a jetty', x = -860, z = 860, name = 'cabin_06' },
            { place = 'log cabins with a jetty', x = -860, z = 860, name = 'cabin_10' },
            { place = 'hut at the mountain lake', x = -3957, z = 3539, name = 'cabin_20' },
        },
        towns = {
            { name = 'Hoofdstad', x = -123, z = -2888, radius = 830, kind = 'citybig' },
            { name = 'Havenstad', x = 246, z = 2826, radius = 399, kind = 'city' },
            { name = 'Weststad', x = -3625, z = -246, radius = 399, kind = 'city' },
            { name = 'Ooststad', x = 3871, z = 369, radius = 384, kind = 'city' },
            { name = 'Spoordorp', x = -1782, z = -3379, radius = 260, kind = 'town' },
            { name = 'Rivierdorp', x = 3502, z = -3011, radius = 260, kind = 'town' },
            { name = 'Bergdorp', x = 3133, z = 3133, radius = 260, kind = 'town' },
            { name = 'Meerdorp', x = -2458, z = 3342, radius = 260, kind = 'town' },
            { name = 'Noordermond', x = 1720, z = 4116, radius = 260, kind = 'countrytown' },
            { name = 'Oudewaard', x = 2642, z = -246, radius = 260, kind = 'countrytown' },
            { name = 'Lindenhorst', x = 1229, z = -3625, radius = 260, kind = 'countrytown' },
            { name = 'Beekdal', x = -1413, z = -1659, radius = 260, kind = 'countrytown' },
            { name = 'Vosseveld', x = -3256, z = -1659, radius = 260, kind = 'forest_countrytown' },
            { name = 'Ravensloot', x = -3011, z = -4485, radius = 260, kind = 'forest_countrytown' },
            { name = 'Duinhof', x = 4424, z = -2703, radius = 260, kind = 'forest_countrytown' },
            { name = 'Westermond', x = -4669, z = -369, radius = 260, kind = 'forest_countrytown' },
            { name = 'Hogerveld', x = -4301, z = 3932, radius = 260, kind = 'forest_countrytown' },
            { name = 'Grasholt', x = 3081, z = 4431, radius = 260, kind = 'forest_countrytown' },
            { name = 'Zandrade', x = 4178, z = -1352, radius = 260, kind = 'countrytown' },
        },
        -- The banks and cuttings of the roads. rough: 0 = straight slopes, up to 0.6 = like land, up and down and with
        -- a foot that wanders. cover: stones on ground steeper than 1 : steep on slopes higher than high m, bare earth
        -- on a part of the rest, mud along water (wide m). The banks of a road go 1 m up in 2 m at most, so steep
        -- stands just over 2. A kind of road can have its own: village = { rough = 0.2 }
        banks = {
            rough = 0.4,
            cover = { stones = 0.4, steep = 2.3, high = 5, bare = 0.12, wet = 'dirt', wide = 2.5 },
            village = { rough = 0.3, cover = { stones = 0.25, steep = 2.3, high = 5, bare = 0.08, wet = 'dirt', wide = 2 } },
        },
        -- the roads as drawn; kinds in world/land.lua. One that ends 244 m beside a highway gets an exit there, see crossings
        roads = {
            { kind = 'highway', closed = true, points = { { -3686, -123 }, { -3932, 1229 }, { -3809, 2580 }, { -2703, 3502 },
                    { -1229, 3256 }, { 246, 3011 }, { 1720, 4116 }, { 3195, 3011 }, { 3342, 2089 }, { 3994, 369 },
                    { 4116, -1352 }, { 3686, -2765 }, { 2580, -3502 }, { 1229, -3686 }, { -123, -3072 }, { -1720, -3564 },
                    { -3011, -2703 }, { -3256, -1229 } } },
            { kind = 'highway', points = { { 246, 3011 }, { 61, 1966 }, { -307, 983 }, { -307, 123 }, { -307, -860 },
                    { -123, -1966 }, { -123, -3072 } } },
            { kind = 'provincial', points = { { -499, -1232 }, { -613, -1254 }, { -1000, -1480 }, { -1597, -1413 },
                    { -2580, -1044 }, { -3686, -123 } } },
            { kind = 'provincial', points = { { 3994, 369 }, { 3379, 430 }, { 3158, 0 }, { 2642, -307 }, { 2949, -1475 },
                    { 3330, -1720 }, { 3750, -1600 }, { 4116, -1352 } } },
            { kind = 'village', points = { { 246, 2826 }, { -860, 2089 }, { -1130, 1640 }, { -860, 1500 }, { -610, 1740 },
                    { -404, 1749 }, { -298, 1702 } } },
            { kind = 'provincial', points = { { -123, -3072 }, { 123, -4055 }, { 1475, -4424 }, { 2300, -4200 }, { 2457, -3923 },
                    { 2424, -3811 } } },
            { kind = 'provincial', points = { { -1720, -3564 }, { -1536, -4301 }, { -3011, -4485 }, { -3379, -3750 },
                    { -2977, -3292 }, { -2898, -3207 } } },
            { kind = 'village', points = { { 4116, -1352 }, { 4608, -1475 }, { 4424, -2703 }, { 4608, -3133 }, { 4178, -3256 },
                    { 3850, -3220 } } },
            { kind = 'village', points = { { -3686, -123 }, { -4669, -369 }, { -4915, 614 }, { -4720, 1230 }, { -4289, 1166 },
                    { -4173, 1173 } } },
            { kind = 'village', points = { { 1720, 4116 }, { 2212, 4669 }, { 3081, 4431 }, { 3379, 3809 }, { 3195, 3011 } } },
            { kind = 'village', points = { { -4301, 3932 }, { -4250, 3620 }, { -3950, 3420 }, { -3600, 3450 }, { -3250, 3530 },
                    { -2700, 3530 }, { -2458, 3420 } } },
        },
        -- Where a road meets a highway (a place on the highway): what stands on the side the road comes from, and on
        -- the other side. 'round' = a roundabout, 'lights' = traffic lights. to = { x, z }: no exit, the road goes over
        -- the highway to that place.
        crossings = {
            { x = -259, z = -1187, near = 'round', far = 'lights' },
            { x = 2354, z = -3578, near = 'lights', far = 'round' },
            { x = -2731, z = -3028, near = 'round', far = 'round' },
            { x = -3929, z = 1186, near = 'lights', far = 'lights' },
            { x = -75, z = 1603, to = { 172, 1655 } },      -- to station Meerzicht
        },
    },
    coast = { beach = true, least = 10, most = 45, cliffs = 0.2 },      -- their shores

    -- The strip: wasteland along the four edges of the map. The dead come from there.
    edge = {
        on = true,
        place = 'border',
        width = 610,        -- metres of it on a world of 8192 m, on a smaller one less in proportion
        deadly = 0.5,       -- the outer half is deadly
        rough = 170,        -- how many metres its border goes to and fro
        roads = false,      -- true: highways and towns may lie in it too. false: only lone ruins, with a track to them
        buildings = 12,     -- so many ruins are tried
        oil = true,
    },
    -- What the deadly part does. Who turns round at once is out before the time is up.
    rim = {
        on = true,
        chunks = 22,        -- only counts when edge.deadly is 0
        warning = 4,        -- so many chunks of 16 m before it give the warning
        warn = true,
        seconds = 10,       -- so long you can stay before it does harm
        recover = 2,        -- outside it that time comes back this many times as fast
        harm = 4,           -- health a player loses each second when the time is up, at the inner side
        rise = 2,           -- further out up to three times as much, and more the longer it takes
    },

    towns = {
        -- The game only allows the smallest kind of town in the forest, so without this there is no city.
        allow = { forest = { 'forest_countrytown', 'countrytown', 'town', 'city', 'citybig' }, wasteland = {} },
        -- From one real city down to hamlets. The largest are planned first; what finds no room is left out or gets smaller.
        count = { citybig = 1, city = 3, town = 4, countrytown = 5, forest_countrytown = 6, roadside = 0 },
        -- Street tiles of 150 by 150 m, without the farms around it.
        tiles = {
            citybig = { least = 24, most = 32 },
            city = { least = 11, most = 16 },
            town = { least = 6, most = 9 },
            countrytown = { least = 4, most = 6 },
            -- from 4 on the generator tries again with less room instead of leaving it out
            forest_countrytown = { least = 4, most = 5 },
        },
    },
    streets = 'own',            -- in towns and villages: shared/streets.lua
    repeats = 'last',           -- no building twice before all others that fit were used
    buildings = 'by place',     -- which ones belong where: shared/buildings.lua
    traders = 'everywhere',     -- all five: the game gives every biome one trader of its own
}
