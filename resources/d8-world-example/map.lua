-- A small map to start your own from: a lake with a river, a mountain, five towns, roads and a railway. How it works,
-- step by step: docs/MAKE_A_MAP.md in the download.
--
-- Copy this folder to make a map of your own. The map is what this file returns, and it has the name of its folder.
-- Places are in metres from the middle of the world: { x, z }, x to the east, z to the north.
-- This map is made for world_size 6144: x and z go from -3072 to 3072. The outer 460 m are wasteland, and the outer half
-- of that is deadly.
-- (The same map is presets/example.lua in d8-world, for d8-world.Preset example; tests/maps_test.lua keeps them the same.)
return {
    size = 6144,                -- the world_size this map is drawn for
    -- everything this file does not say is as that preset has it: biomes, rim, streets, which building belongs where
    base = 'greatlake',

    drawing = {
        -- THE LAND. Leave any of these out and it is not there.
        land = {
            level = 60,         -- metres: how high all water stands. The land begins just above it
            depth = 20,         -- metres of water in the middle of the lakes and wide rivers
            hills = 0.8,        -- 0 = flat, 1 = plateaus and valleys up to some 45 m high, 3 = as wild as it gets
            wander = 120,       -- so many metres a shore goes to and fro from the line you draw, or it would look drawn
            woods = 0.5,        -- how much of the land is wood: 0 = all open grass, 1 = wood everywhere
            -- Rivers: points on the way, width in metres. A third number at a point is how wide it is just there.
            -- Let one begin and end outside the world (3200), then it runs from edge to edge.
            rivers = {
                { width = 50, points = { { -3200, 500 }, { -1900, 650 }, { -900, 350 }, { 0, 500 }, { 1000, 250 },
                        { 2000, 450, 70 }, { 3200, 300, 80 } } },
                { width = 16, points = { { 2300, 2300 }, { 2250, 1300 }, { 2200, 430 } } },     -- a brook that ends in the river
            },
            lakes = { { 0, 500, 420 } },                -- { x, z, metres from the middle to the shore }
            islands = { { 60, 560, 110 } },             -- the same, for land in a lake
            -- A mountain is a ridge: one point for a single top, more for a chain. radius = metres from the ridge to the foot.
            mountains = { { height = 130, radius = 650, points = { { -1700, 1950 }, { -1050, 2200 } } } },
            forests = { { 2000, -1700, 450 } },         -- here it is dense wood, whatever woods says
            fields = { { -1500, -1500, 500 } },         -- and here open grass
            -- An island: outside this line it is sea.
            -- outline = { { -2000, -2000 }, { 2000, -2000 }, { 2000, 2000 }, { -2000, 2000 } },
        },
        snow = 168,             -- metres: snow lies only above this, so on the tops of the mountains. Leave it out for none
        ragged = 9,             -- metres its border goes up and down

        -- THE TOWNS. The ground under each is made level. kind: citybig, city, town, countrytown or forest_countrytown,
        -- from large to small. radius = metres in which its streets may lie: about 830, 400, 260, 260, 260. Keep them
        -- 300 m from water and from each other. The names are on the road signs: letters A to Z, digits, a space, - . ' and &.
        towns = {
            { name = 'Lakewood', x = -300, z = -900, radius = 400, kind = 'city' },
            { name = 'Millbrook', x = 1650, z = 1250, radius = 260, kind = 'town' },
            { name = 'Pinehill', x = -1900, z = -300, radius = 260, kind = 'countrytown' },
            { name = 'Northgate', x = 100, z = 1850, radius = 260, kind = 'countrytown' },
            { name = 'Ferndale', x = 1700, z = -850, radius = 260, kind = 'forest_countrytown' },
        },

        -- THE ROADS. Points on the way; bridges come by themselves where one crosses water. A road that begins or ends
        -- in a town goes in at its edge. kind: highway (2 x 2 lanes), provincial (two lanes and a cycle path), village
        -- (one lane, cycle lanes and pavements).
        roads = {
            { kind = 'highway', points = { { -300, -900 }, { 700, -1050 }, { 1700, -850 }, { 1850, 200 }, { 1650, 1250 } } },
            { kind = 'provincial', points = { { -300, -900 }, { -1100, -700 }, { -1900, -300 }, { -1700, 600 }, { -1250, 1150 },
                    { -500, 1600 }, { 100, 1850 } } },
            { kind = 'village', points = { { 100, 1850 }, { 850, 1700 }, { 1650, 1250 } } },
        },
        -- An exit of a highway, at a place on it; how that works is in the guide (Roads):
        -- crossings = { { x = 1000, z = -1000, near = 'round', far = 'lights' } },

        -- THE RAILWAY, for d8-rails; without that resource there is none. It finds its own way over water, through
        -- hills and across roads. closed = true: the last point is joined to the first. Keep it 150 m outside the
        -- radius of a town, or the town moves.
        rails = {
            { closed = true, points = { { -300, -1500 }, { 700, -1500 }, { 1150, -900 }, { 1200, 0 }, { 1150, 800 },
                    { 700, 1200 }, { 0, 1250 }, { -700, 1050 }, { -1100, 500 }, { -1150, -200 }, { -1000, -1100 } } },
        },
        stations = {
            { name = 'Lakewood', x = -300, z = -1500 },
            { name = 'Millbrook', x = 1150, z = 700 },
            { name = 'Northgate', x = 100, z = 1250 },
        },

        -- PLACES AT THE WATER: a building of the game by name, near a place at a shore. shape: how it stands to the
        -- water (shared/buildings.lua).
        places = {
            { place = 'harbour', x = -100, z = 90, name = 'docks_03', shape = 'docks_03' },
            { place = 'cabin at the lake', x = 200, z = 930, name = 'cabin_06' },
        },
    },

    -- How many towns of each kind the generator plans: as many as you drew.
    towns = { count = { citybig = 0, city = 1, town = 1, countrytown = 2, forest_countrytown = 1, roadside = 0 } },
}
