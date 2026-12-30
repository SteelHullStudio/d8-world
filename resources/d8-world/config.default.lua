-- What most people want to change:
--   Preset   which map a NEW world gets
--   Names    what the towns of a drawn map are called
--   Change   one or more settings of that map; all of them are in SETTINGS.md
--
-- On the first start Day8Core copies this file to config.lua. Change that one: an update never touches it.
-- It may hold the whole table below, or only what you want otherwise, one line each:
--   Config.Preset = 'greatlake'
-- A mistake never breaks anything: the server's log names it in one line, and what is wrong is left out.
Config = {

    -- =============================================================================================================
    --  1. FOR A NEW WORLD
    --     This counts once, when the server makes a world. A world that is there keeps what it has.
    -- =============================================================================================================

    -- 'heartland'      land to the edge of the map: green inside, wasteland all round, the outer half of that deadly
    -- 'green-island'   one green island with smaller ones around it, no snow, and a deadly rim
    -- 'greatlake'      our own drawn map, for world_size 12288: a great lake and river, a walled capital,
    --                  18 more towns, highways, and a railway when d8-rails is there
    -- 'example'        a small drawn map, for world_size 6144, to make your own from: docs/MAKE_A_MAP.md
    -- 'vanilla'        the world the game makes by itself
    -- A map that is a resource of its own (ensure my-map in day8.cfg) goes before this. With more than one of them
    -- this says which.
    Preset = 'heartland',

    -- Goes over the preset, field by field. For instance five rivers, two large cities and no deadly rim:
    --   Change = { rivers = { count = 5 }, towns = { count = { citybig = 2 } }, rim = { on = false } },
    -- Two things in here count at every start: all of rim, and edge.oil in places where nobody has been yet.
    Change = {},

    -- For the Day8 Launcher, which writes the line  d8-world.Settings "..."  in day8.cfg. It goes over the two above.
    Settings = '',

    -- Our own streets in towns, as on the drawn maps. Here comes what you want otherwise than shared/streets.lua has
    -- it, in the same form. This one ends no street in a turning circle or a farm track, and more of them at posts
    -- with a cycle path behind:
    --   Streets = { ends = { circle = false, track = false, posts = { often = 12 } } },
    -- And this one gives every town two traders and the villages none:
    --   Streets = { towns = { default = { traders = 2 }, countrytown = { traders = 0 }, forest_countrytown = { traders = 0 } } },
    -- look, range, slant (what streets are made of, how far they are seen) and strewn count at every start.
    --   Streets = { strewn = true },      the game strews its loose stones, bricks and cars over the streets again
    Streets = {},

    -- For towns with our own streets: the largest buildings of the game, each once in the world with what belongs
    -- before it; the wall of containers round the middle of the capital; how dangerous it is behind that wall.
    -- Here comes what you want otherwise than shared/city.lua has it, in the same form. false: none of it.
    --   City = { never = { 'prison_01' }, share = 10 },               without that prison; one for every ten squares
    --   City = { wall = { gates = 6, high = 1 } },                    six gates, two containers high nearly everywhere
    --   City = { wall = false },                                      no wall
    --   City = { danger = { stage = 20, many = 1.5, run = false } },  milder behind the wall
    --   City = { danger = false },                                    as dangerous there as elsewhere
    -- danger, and wall.sight (how far the wall is seen), count at every start.
    City = {},

    -- What stands in the middle of a roundabout: another thing on each (world/traffic_islands.lua). false: nothing.
    -- Hill = false: no mounds. Pieces: a name with false is never used, one of your own comes beside those in the file.
    Rounds = { Hill = true, Pieces = {} },

    -- Wrecks of the game along drawn roads (world/wrecks.lua): blocks that players loot and break. false: none.
    --   Wild, Town   metres of road a side for one wreck, out in the land and near a town
    --   InLane       how many of them stand in the outer lane, from 0 to 1
    --   Lorry, Bits  a lorry at every exit; how many tyres and boxes lie about
    --   Jam          a row of cars before a highway bridge of Bridge metres or more
    Wrecks = {
        Wild = 650, Town = 140, InLane = 0.08, Lorry = true, Bits = 1.4,
        Jam = { Long = 90, Every = 7, Fill = 0.6, Lane = 0.2, Bridge = 100 },
    },

    -- Places where people were at work on the road (world/roadworks.lua): a lane shut with cones and barriers, a strip
    -- dug up. false: none at all. Town, Land = metres of street, and of road through the land, for one of them (0: none).
    Roadworks = { Town = 3000, Land = 9000, Pieces = {} },

    -- How large trees, cars and what else stands beside a road are (shared/sizes.lua): a tree comes only where its crown
    -- has room, and a truck gets through everywhere. Give a tree or a block of your own its size here before you use it:
    --   Trees = { myTree = { 2.5, 1 } }     metres its crown reaches up to 4.5 metres high, and up to 2.5 metres high
    --   Free, Over                          metres of road that stay open; metres a crown may hang over a pavement
    Sizes = {},

    -- =============================================================================================================
    --  2. AT EVERY START
    --     This is laid again each time the server starts, so you can change it whenever you like.
    --     Only in a world that was made with d8-world.
    -- =============================================================================================================

    -- What the towns are called, on the signs along the roads. Left the name on the map, right yours:
    --   Names = { Hoofdstad = 'Kingsport', ['Meerdorp'] = 'Lake View' },
    -- 'greatlake' has: Hoofdstad (the capital), Havenstad, Weststad, Ooststad, Spoordorp, Rivierdorp, Bergdorp,
    --   Meerdorp, Noordermond, Oudewaard, Lindenhorst, Beekdal, Vosseveld, Ravensloot, Duinhof, Westermond, Hogerveld,
    --   Grasholt, Zandrade, and Meerzicht, a halt of the railway.
    -- 'example' has: Lakewood, Millbrook, Pinehill, Northgate, Ferndale.
    -- The stations of a railway get theirs when the world is made: change those before that.
    Names = {},

    -- Signs along drawn roads: place names, exits, speed, bends, crossings (shared/signs.lua). false: none.
    --   Drawn = false   the towns do not get the names of the map, but each one of the list Names in that file
    --   Speed           what the signs say: 25, 35, 45, 55 or 65, the ones the game has
    Signs = { Drawn = true, Speed = { highway = 65, provincial = 55, village = 35 } },

    -- The models of drawn roads and streets: asphalt, lines, kerbs, cycle paths, guard rails, lights.
    -- false: only the painted ground.
    Roads = true,

    -- How the bridges of the roads look (server/bridges.lua). false: plain blocks; then set it before the world is made.
    --   Over           metres of deck past both ends
    --   Wall, Rail     heights at the sides
    --   Posts, Lamps   metres between two of them (Lamps 0: none); LampHeight = how high those are
    --   Pier, Dash     thickness of the pillars; metres from one white dash to the next
    --   Step           how high a step is at most where the path for walkers comes down at both ends (0: it just ends)
    Bridges = {
        Over = 2.5, Wall = 0.8, Rail = 1.15, Posts = 2.5, Lamps = 32, LampHeight = 7,
        Pier = 1.5, Dash = 9, Step = 0.07,
    },

    -- Street lamps along drawn roads, where people need light. false: none.
    --   Village, Exits   metres between two, along village roads and at the exits of highways (0: none)
    --   Gate, Arms       provincial roads have them at their ends only: so many before a town, so many before a
    --                    roundabout or traffic lights, with Apart metres between two
    --   Ring             so many round a roundabout
    --   Corners, Rails   at traffic lights, at level crossings
    Lamps = { Village = 36, Exits = 46, Gate = 3, Arms = 2, Apart = 36, Ring = 4, Corners = true, Rails = true },

    -- Wear of streets and roads (shared/wear.lua). false: none. For every kind three numbers from 0 (nowhere) to 1
    -- (everywhere): mended and cracked asphalt, dirt and moss along the edges, old leaves and paper along the kerb.
    -- Weeds = metres between two little plants there (0: none).
    Wear = {
        main = { 1, 0.7, 1 }, village = { 0.8, 0.7, 0.7 }, residential = { 0, 0.7, 0.5 }, lane = { 0, 1, 0 },
        round = { 0.6, 0.6, 0 }, highway = { 0.3, 0.3, 0 }, provincial = { 0.35, 0.35, 0 }, Weeds = 9,
    },

    -- Litter along drawn roads (shared/roadside.lua): a piece every so many metres near a town (nearer than Near) and
    -- in the wild, and parts of cars. Gaps: the more, the fewer lie there. false: none.
    Roadside = {
        Town = { Near = 700, Every = 13, Gaps = 5 },
        Wild = { Every = 60, Gaps = 6 },
        Parts = { Every = 150, Gaps = 9 },
    },

    -- The colour of the beaches: what the game's orange desert ground (layer 7) is multiplied with.
    -- false: as the game has it.
    Beach = { layer = 7, r = 1.5, g = 1.55, b = 1.3, saturation = 0.32 },

    -- What players read at the deadly rim of the world. {seconds} is the time that is left.
    Texts = {
        title = 'TURN BACK',
        near = 'The air gets deadly just ahead.',
        deadly = 'Deadly air. You have {seconds} seconds to get out.',
        late = 'This air is killing you. Get out now.',
    },

    -- true: the log also says where everything stands: every exit, every roadworks, what lies along the streets.
    -- For who makes a map.
    Details = false,
}
