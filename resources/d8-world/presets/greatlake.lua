Presets = Presets or {}
Presets['greatlake'] = {
    -- How often each biome is chosen. Only what is more than 0 exists; the strip below is laid over it.
    biomes = { forest = 100, burnt_forest = 0, desert = 0, snow = 0, wasteland = 0 },
    land = { plains = 5, hills = 4, mountains = 0 },         -- the game's mountains are loose lumps; the real ones are below
    water = { rivers = 0, lakes = 0, craters = 0, canyons = 0 },     -- the game's loose pieces; the real ones are below
    borders = { north = 'land', east = 'land', south = 'land', west = 'land' },     -- no sea anywhere

    island = { on = false, relief = 7 },    -- relief: metres the plains go gently up and down

    -- The land comes from a drawing instead of from chance: the same world for everybody. Made by tools/land.py out of tools/sketch.py.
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
            { closed = true, points = { { -3230, -60 }, { -3270, -760 }, { -3502, -2028 }, { -2888, -3011 }, { -1720, -3130 }, { -123, -2330 }, { 1229, -3180 }, { 2580, -3256 }, { 3564, -2642 }, { 3880, -1229 }, { 3500, 430 }, { 3480, 1760 }, { 2860, 2930 }, { 1597, 3790 }, { 246, 3256 }, { -1229, 3072 }, { -2642, 3195 }, { -3502, 2458 }, { -3686, 1229 } } },
            { points = { { 1350, 3690 }, { 1130, 3350 }, { 1000, 2720 }, { 840, 2450 }, { 560, 2350 }, { 400, 2130 }, { 340, 1780 }, { 120, 1390 }, { -10, 983 }, { -20, 123 }, { -20, -860 }, { 60, -1500 }, { 210, -1950 }, { 460, -2450 }, { 800, -2960 } } },
        },
        stations = {
            { name = 'Hoofdstad', x = -123, z = -2888 },
            { name = 'Havenstad', x = -350, z = 2980 },
            { name = 'Weststad', x = -3625, z = -246 },
            { name = 'Ooststad', x = 3871, z = 369 },
            { name = 'Spoordorp', x = -1782, z = -3379 },
            { name = 'Rivierdorp', x = 3502, z = -3011 },
            { name = 'Bergdorp', x = 3133, z = 3133 },
            { name = 'Meerdorp', x = -2458, z = 3342 },
            { name = 'Meerzicht', x = 150, z = 1560 },
        },
        -- Places at the water, each once. shape = how the building stands to the water (Docks in shared/buildings.lua); without it: on the bank.
        -- Left out until we have our own building for it: jachthaven, badplaats met boulevard, vuurtoren, zwemmeer, smokkelaarseiland (no road, by boat),
        -- boothuizen, watermolen, gestrand vrachtschip, scheepswerf.
        places = {
            { place = 'haven met kade en loodsen', x = 553, z = 2028, name = 'docks_03', shape = 'docks_03' },
            { place = 'vissersdorp', x = -2765, z = 922, name = 'docks_02', shape = 'docks_02' },
            { place = 'hengelsportwinkel', x = -4030, z = 0, name = 'docks_01', shape = 'docks_01' },
            { place = 'veerhuis en aanlegsteiger', x = 369, z = -799, name = 'docks_05', shape = 'docks_05' },
            { place = 'visstek met steigers', x = 3871, z = -3379, name = 'docks_04', shape = 'docks_04' },
            { place = 'meerhotel', x = 2359, z = 307, name = 'lodge_01' },
            { place = 'waterzuivering', x = 2519, z = -2765, name = 'utility_waterworks_01' },
            { place = 'legerpost bij de rivier', x = 4977, z = -2114, name = 'army_camp_08' },
            { place = 'camping aan het meer', x = -3011, z = -1536, name = 'site_camp_01' },
            { place = 'camping aan het meer', x = -3011, z = -1536, name = 'site_camp_05' },
            { place = 'camping aan het meer', x = -3011, z = -1536, name = 'site_camp_09' },
            { place = 'blokhutten met steiger', x = -860, z = 860, name = 'cabin_06' },
            { place = 'blokhutten met steiger', x = -860, z = 860, name = 'cabin_10' },
            { place = 'berghut aan het bergmeer', x = -3957, z = 3539, name = 'cabin_20' },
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
            { x = 1720, z = 4116, radius = 260, kind = 'countrytown' },
            { x = 2642, z = -246, radius = 260, kind = 'countrytown' },
            { x = 1229, z = -3625, radius = 260, kind = 'countrytown' },
            { x = -1413, z = -1659, radius = 260, kind = 'countrytown' },
            { x = -3256, z = -1659, radius = 260, kind = 'forest_countrytown' },
            { x = -3011, z = -4485, radius = 260, kind = 'forest_countrytown' },
            { x = 4424, z = -2703, radius = 260, kind = 'forest_countrytown' },
            { x = -4669, z = -369, radius = 260, kind = 'forest_countrytown' },
            { x = -4301, z = 3932, radius = 260, kind = 'forest_countrytown' },
            { x = 3081, z = 4431, radius = 260, kind = 'forest_countrytown' },
            { x = 4178, z = -1352, radius = 260, kind = 'countrytown' },
        },
        -- the roads as drawn; kinds in world/land.lua
        roads = {
            { kind = 'highway', closed = true, points = { { -3686, -123 }, { -3932, 1229 }, { -3809, 2580 }, { -2703, 3502 }, { -1229, 3256 }, { 246, 3011 }, { 1720, 4116 }, { 3195, 3011 }, { 3342, 2089 }, { 3994, 369 }, { 4116, -1352 }, { 3686, -2765 }, { 2580, -3502 }, { 1229, -3686 }, { -123, -3072 }, { -1720, -3564 }, { -3011, -2703 }, { -3256, -1229 } } },
            { kind = 'highway', points = { { 246, 3011 }, { 61, 1966 }, { -307, 983 }, { -307, 123 }, { -307, -860 }, { -123, -1966 }, { -123, -3072 } } },
            { kind = 'provincial', points = { { -123, -1475 }, { -983, -2028 }, { -1597, -1413 }, { -2580, -1044 }, { -3686, -123 } } },
            { kind = 'provincial', points = { { 3994, 369 }, { 3379, 430 }, { 3158, 0 }, { 2642, -307 }, { 2949, -1475 }, { 3686, -2765 } } },
            { kind = 'village', points = { { 246, 2826 }, { -860, 2089 }, { -1167, 1413 }, { -676, 1229 }, { -270, 1229 } } },
            { kind = 'provincial', points = { { -123, -3072 }, { 123, -4055 }, { 1475, -4424 }, { 2580, -3502 } } },
            { kind = 'provincial', points = { { -1720, -3564 }, { -1536, -4301 }, { -3011, -4485 }, { -3379, -3686 }, { -3011, -2703 } } },
            { kind = 'village', points = { { 4116, -1352 }, { 4608, -1475 }, { 4424, -2703 }, { 4608, -3133 }, { 4178, -3256 }, { 3686, -2765 } } },
            { kind = 'village', points = { { -3686, -123 }, { -4669, -369 }, { -4915, 614 }, { -4669, 1475 }, { -3932, 1229 } } },
            { kind = 'village', points = { { 1720, 4116 }, { 2212, 4669 }, { 3081, 4431 }, { 3379, 3809 }, { 3195, 3011 } } },
            { kind = 'village', points = { { -3809, 2580 }, { -4301, 3318 }, { -4301, 3932 } } },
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
            forest_countrytown = { least = 4, most = 5 },    -- from 4 on the generator tries again with less room instead of leaving it out
        },
    },
    repeats = 'last',           -- no building twice before all others that fit were used
    buildings = 'by place',     -- which ones belong where: shared/buildings.lua
    traders = 'everywhere',     -- all five: the game gives every biome one trader of its own
}
