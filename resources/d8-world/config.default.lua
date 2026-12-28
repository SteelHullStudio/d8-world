-- On the first start Day8Core copies this file to config.lua. The world is made with it when the server makes a NEW world. Of a
-- world that is there already only these change:
-- everything of rim, and edge.oil in places where nobody has been yet.
Config = {
    -- 'heartland':    land to the edge of the map: green inside, wasteland all round, and its outer half is deadly
    -- 'green-island': one green island with smaller ones around it, no snow, and a deadly rim
    -- 'vanilla':      the world the game makes by itself
    -- 'greatlake':    our own drawn map, for a world of 12288 m: a great lake and river, a capital, towns, highways, a railway
    -- 'example':      a small drawn map to make your own from, for a world of 6144 m: see docs/MAKE_A_MAP.md
    -- A map that is a resource of its own (ensure my-map in day8.cfg) goes before this; with more of them this says which one.
    Preset = 'heartland',

    -- Anything here goes over the preset, field by field. All settings are in shared/options.lua, with what they may be.
    -- Change = { edge = { place = 'beyond' }, water = { rivers = 5 } },
    Change = {},

    -- For the launcher, which writes the line  d8-world.Settings "..."  in day8.cfg: { "preset": ..., "change": { ... } }
    -- as JSON in base64. It goes over everything above.
    Settings = '',

    -- How the bridges of the roads look (server/bridges.lua). Change them whenever you like: they are laid again at every start.
    -- Over = metres of deck past both ends, Wall and Rail = heights at the sides, Posts and Lamps = metres between two of them (Lamps 0: none),
    -- Pier = thickness of the pillars, Dash = metres from one white dash to the next, Step = the most a step is high where the path for walkers comes down at both ends (0: it just
    -- ends there). Bridges = false when the world is made: plain blocks.
    Bridges = { Over = 2.5, Wall = 0.8, Rail = 1.15, Posts = 2.5, Lamps = 32, LampHeight = 7, Pier = 1.5, Dash = 9, Step = 0.07 },

    -- The colour of the beaches, in worlds that have them: what the game's orange desert ground (layer 7) is multiplied with. false: as the game has it.
    Beach = { layer = 7, r = 1.5, g = 1.55, b = 1.3, saturation = 0.32 },

    -- The smooth models of drawn roads (asphalt, lines, kerbs, cycle paths, guard rails, lights). false: only the ground.
    Roads = true,
    -- Street lamps where people need light. false: none. Village and Exits = metres between two along village roads and at the exits of highways (0: none).
    -- On a provincial road only at its ends: Gate = so many before a town, Arms = before a roundabout or traffic lights, Apart = metres between two of those.
    -- Ring = so many round a roundabout, Corners and Rails = true for those at traffic lights and at level crossings.
    Lamps = { Village = 36, Exits = 46, Gate = 3, Arms = 2, Apart = 36, Ring = 4, Corners = true, Rails = true },

    -- The middle of every roundabout gets something else, when the world is made (world/traffic_islands.lua): an old oak, a cart, a memorial, a stranded bus. false: nothing.
    -- Hill = false: no mounds. Pieces: a name with false is never used; one of your own is { hill, flat, { block, metres to the right, metres ahead, degrees, metres up }, ... }.
    Rounds = { Hill = true, Pieces = {} },

    -- Our own streets in towns (streets = 'own'): what you want otherwise than shared/streets.lua has it, in the same form and laid over it field by field. This one, for
    -- instance, ends no street in a turning circle or a farm track, and more of them at posts with a path for bicycles:
    -- Streets = { ends = { circle = false, track = false, posts = { often = 12 } } },
    Streets = {},
    -- The largest buildings of the game (hospital, stadium, prison, army base, ...), each once in the world on a square of its own with what belongs before it, and the tall ones in the
    -- middle of the capital: in towns with our own streets, when the world is made. What you want otherwise than shared/city.lua has it, in the same form and laid over it field by
    -- field. false: none of it, the game spreads its buildings by itself. This one, for instance, leaves one of them out and gives a town one for every ten squares it has:
    -- City = { never = { 'prison_01' }, share = 10 },
    -- Round the middle of the capital stands a wall of shipping containers (wall): gates where the main streets go through, the other streets shut, places to look out from. This one,
    -- for instance, gives it six gates and stacks it two high nearly everywhere; wall = false: no wall.
    -- City = { wall = { gates = 6, high = 1 } },
    -- Inside the wall the game is harder (danger): a higher game stage, twice as many dead in the street, and they run by day. That comes at every start and not when the world is made, so
    -- it can be changed at any time. This one makes it milder; danger = false: as it is elsewhere.
    -- City = { danger = { stage = 20, many = 1.5, run = false } },
    City = {},
    -- Wrecks of the game along the drawn roads, when the world is made (world/wrecks.lua): blocks that players loot and break. false: none.
    -- Wild and Town = metres of road a side for one wreck, InLane = how many of them stand in the outer lane, Jam = before highway bridges.
    Wrecks = { Wild = 650, Town = 140, InLane = 0.08, Jam = { Long = 90, Every = 7, Fill = 0.6, Lane = 0.2, Bridge = 100 }, Lorry = true, Bits = 1.4 },
    -- Where people were at work on the road, when the world is made (world/roadworks.lua): a lane shut with cones and barriers, a strip dug up. false: none.
    -- Town and Land = metres of street in towns, and of highway and provincial road, for one of them (0: none there). Pieces: a name with false is never used.
    Roadworks = { Town = 3000, Land = 9000, Pieces = {} },
    -- Wear of streets and roads (shared/wear.lua), laid again at every start. false: none. For every kind three numbers from 0 (nowhere) to 1 (everywhere):
    -- mended and cracked asphalt, dirt and moss along the edges, old leaves and paper along the kerb. Weeds = metres between two little plants there (0: none).
    Wear = {
        main = { 1, 0.7, 1 }, village = { 0.8, 0.7, 0.7 }, residential = { 0, 0.7, 0.5 }, lane = { 0, 1, 0 }, round = { 0.6, 0.6, 0 },
        highway = { 0.3, 0.3, 0 }, provincial = { 0.35, 0.35, 0 }, Weeds = 9,
    },
    -- Litter along the drawn roads (shared/roadside.lua), laid again at every start: a piece every Every metres near towns and in the wild. false: none.
    Roadside = { Town = { Near = 700, Every = 13, Gaps = 5 }, Wild = { Every = 60, Gaps = 6 }, Parts = { Every = 150, Gaps = 9 } },

    -- What players read at the rim of the world. {seconds} is the time that is left.
    Texts = {
        title = 'TURN BACK',
        near = 'The air gets deadly just ahead.',
        deadly = 'Deadly air. You have {seconds} seconds to get out.',
        late = 'This air is killing you. Get out now.',
    },
}
