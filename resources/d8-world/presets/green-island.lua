Presets = Presets or {}
Presets['green-island'] = {
    -- How often each biome is chosen. Only what is more than 0 exists; the edge below is laid over it.
    biomes = { forest = 100, burnt_forest = 0, desert = 0, snow = 0, wasteland = 0 },
    -- How often each kind of land is chosen.
    land = { plains = 5, hills = 4, mountains = 1 },
    -- How many of each. What is left out stays as the size of the world has it.
    water = { rivers = 3, lakes = 3, craters = 0, canyons = 0 },

    island = {
        on = true,
        margin = 500,       -- metres of sea there is at least at the edge of the world
        rough = 0.5,        -- 0 = a round coast, 1 = very ragged
        bays = 3,           -- large bays
        capes = 2,          -- points of land that stick out into the sea
        islets = 2,         -- small islands just off the coast, part of the strip
    },

    -- Real mountains, on top of the hills. height: metres above the land around it, radius: from the ridge to its foot,
    -- length: of the ridge. The place is looked for, away from water and the coast; x and z choose it. {} = none.
    mountains = {
        { height = 150, radius = 600, length = 1000, across = true },   -- from the coast inland: a railway round the island needs a tunnel
        { height = 110, radius = 450, length = 400 },
    },

    -- How far you can go. Three belts: the green, the strip (dead land, for a while), and too far (deadly).
    edge = {
        on = true,
        place = 'coast',    -- 'coast': the coast itself is the strip. 'beyond': green to the beach, dead land across the water
        width = 250,        -- metres of strip
        rough = 60,         -- how many metres the border of the strip goes to and fro
        swim = 80,          -- 'coast': this far into the sea is still the strip
        water = 350,        -- 'beyond': metres of water between the island and the dead land
        roads = false,      -- true: highways and towns may lie in the strip too. false: only single buildings and gravel tracks
        -- buildings = 40,  -- single buildings in the strip. Not given: as the game has it at the coast, only 8 beyond the water
        oil = true,         -- oil shale in the ground of the strip
        -- For players. These also count for a world that is there already.
        warn = true,        -- a warning at the border, and how long you can stay
        seconds = 120,      -- so long you can stay in the strip before it does harm
        recover = 2,        -- in the green that time comes back this many times as fast
        harm = 5,           -- health a player loses each second when the time is up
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
