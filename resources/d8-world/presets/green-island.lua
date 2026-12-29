Presets = Presets or {}
Presets['green-island'] = {
    -- How often each biome is chosen. Only what is more than 0 exists; the edge below is laid over it.
    biomes = { forest = 100, burnt_forest = 0, desert = 0, snow = 0, wasteland = 0 },
    -- How often each kind of land is chosen.
    land = { plains = 5, hills = 4, mountains = 0 },         -- the game's mountains are loose lumps; the real ones are below
    -- How many of each. What is left out stays as the size of the world has it.
    -- The game's rivers and lakes are finished pictures it puts anywhere; those of this world are below.
    water = { rivers = 0, lakes = 0, craters = 0, canyons = 0 },

    island = {
        on = true,
        margin = 600,       -- metres of sea there is at least at the edge of the world
        relief = 7,         -- metres the plains go gently up and down
        rough = 0.5,        -- 0 = a round coast, 1 = very ragged
        bays = 3,           -- large bays
        capes = 2,          -- points of land that stick out into the sea
        islets = 6,         -- smaller islands in the sea around it, for a boat or a long swim
        least = 150,        -- metres from the middle of the smallest to its coast
        most = 380,         -- and of the largest
        green = 4,          -- so many of them are green, the others are wasteland: more dangerous, with oil shale
        buildings = 5,      -- so many of them have a building, if one fits
    },

    coast = {
        beach = true,       -- sand at the sea, at lakes and at the mouths of rivers
        least = 15,         -- metres of it at capes
        most = 60,          -- and in bays
        cliffs = 0.25,      -- so much of the coast is steep, without a beach
    },

    -- Real mountains, on top of the hills. height: metres above the land around it, radius: from the ridge to its foot,
    -- length: of the ridge. The place is looked for, away from water and the coast; x and z choose it. {} = none.
    mountains = {
        -- the high one, from the coast inland: a railway round the island needs a tunnel
        { height = 180, radius = 650, length = 1000, across = true },
        { height = 100, radius = 480, length = 700 },
        { height = 70, radius = 380, length = 900 },
    },

    -- Rivers from the foot of a mountain to the sea. Highways go round the spring: the game cannot build a road over water.
    rivers = {
        count = 2,
        width = 22,         -- metres near the end; it begins as a dry bed and a brook of 4 m
        mouth = 55,         -- metres where it reaches the sea
        bends = 0.5,        -- 0 = hardly any, 1 = many
        brooks = 3,         -- that join each river, if there is room
        lakes = 1,          -- on the way of each river, if there is room
    },

    -- Where there is wasteland, with its weather and its zombies. It does no harm by itself.
    edge = {
        on = true,
        place = 'map',      -- 'map': green to the beach, wasteland only on small islands. 'coast': a strip along the coast.
                            -- 'beyond': dead land across the water, all the way round
        width = 250,        -- 'coast', 'beyond': metres of strip
        rough = 60,         -- how many metres the border of the strip goes to and fro
        water = 350,        -- 'beyond': metres of water between the island and the dead land
        roads = false,      -- true: highways and towns may lie in the strip too. false: only single buildings and gravel tracks
        -- buildings = 40,  -- single buildings in the strip. Not given: as the game has it at the coast, only 8 beyond the water
        oil = true,         -- oil shale in the ground of the strip
    },

    -- The outermost chunks of the world, all the way round: first a warning, then a countdown, then harm.
    -- These also count for a world that is there already.
    rim = {
        on = true,
        chunks = 8,         -- so many chunks of 16 m are deadly, from the edge of the map. The game itself stops a walker at 54 m
                            -- and a vehicle at 66 m, so with less than 5 nobody ever gets there
        warning = 6,        -- and so many before them give the warning
        warn = true,
        seconds = 10,       -- so long you can stay in the deadly chunks before it does harm
        recover = 2,        -- outside them that time comes back this many times as fast
        harm = 7,           -- health a player loses each second when the time is up: 15 seconds for a healthy one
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
        coastal = 4,        -- so many of the villages (forest_countrytown) near the coast, if there is room
    },
    traders = 'everywhere',     -- all five: the game gives every biome one trader of its own
}
