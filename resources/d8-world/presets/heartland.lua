Presets = Presets or {}
Presets['heartland'] = {
    -- How often each biome is chosen. Only what is more than 0 exists; the strip below is laid over it.
    biomes = { forest = 100, burnt_forest = 0, desert = 0, snow = 0, wasteland = 0 },
    land = { plains = 5, hills = 4, mountains = 0 },         -- the game's mountains are loose lumps; the real ones are below
    water = { rivers = 0, lakes = 0, craters = 0, canyons = 0 },     -- the game's loose pieces; the real ones are below
    borders = { north = 'land', east = 'land', south = 'land', west = 'land' },     -- no sea anywhere

    island = { on = false, relief = 7 },    -- relief: metres the plains go gently up and down

    -- Large lakes with beaches. Every river ends in one of them.
    lakes = {
        count = 2,
        least = 280,        -- metres from the middle of the smallest to its shore
        most = 420,         -- and of the largest
        rough = 0.6,        -- 0 = an oval, 1 = very ragged
    },
    coast = { beach = true, least = 10, most = 45, cliffs = 0.2 },      -- their shores

    mountains = {
        { height = 180, radius = 650, length = 1000 },
        { height = 100, radius = 480, length = 700 },
        { height = 70, radius = 380, length = 900 },
    },
    rivers = { count = 2, width = 22, mouth = 55, bends = 0.5, brooks = 3, lakes = 1 },

    -- The strip: wasteland along the four edges of the map. The dead come from there.
    edge = {
        on = true,
        place = 'border',
        width = 700,        -- metres of it on a world of 8192 m, on a smaller one less in proportion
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
        count = { citybig = 1, city = 2, town = 3, countrytown = 3, forest_countrytown = 6, roadside = 6 },
        -- Street tiles of 150 by 150 m, without the farms around it.
        tiles = {
            citybig = { least = 24, most = 32 },
            city = { least = 11, most = 16 },
            town = { least = 6, most = 9 },
            countrytown = { least = 4, most = 6 },
            forest_countrytown = { least = 2, most = 3 },
        },
    },
    traders = 'everywhere',     -- all five: the game gives every biome one trader of its own
}
