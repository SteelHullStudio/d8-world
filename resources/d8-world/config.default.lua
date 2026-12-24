-- On the first start Day8Core copies this file to config.lua. The world is made with it when the server makes a NEW world. Of a
-- world that is there already only these change:
-- everything of rim, and edge.oil in places where nobody has been yet.
Config = {
    -- 'heartland':    land to the edge of the map: green inside, wasteland all round, and its outer half is deadly
    -- 'green-island': one green island with smaller ones around it, no snow, and a deadly rim
    -- 'vanilla':      the world the game makes by itself
    Preset = 'heartland',

    -- Anything here goes over the preset, field by field. All settings are in shared/options.lua, with what they may be.
    -- Change = { edge = { place = 'beyond' }, water = { rivers = 5 } },
    Change = {},

    -- For the launcher, which writes the line  d8-world.Settings "..."  in day8.cfg: { "preset": ..., "change": { ... } }
    -- as JSON in base64. It goes over everything above.
    Settings = '',

    -- How the bridges of the roads look (server/bridges.lua). Change them whenever you like: they are laid again at every start.
    -- Over = metres of deck past both ends, Wall and Rail = heights at the sides, Posts and Lamps = metres between two of them (Lamps 0: none),
    -- Pier = thickness of the pillars, Dash = metres from one white dash to the next. Bridges = false when the world is made: plain blocks.
    Bridges = { Over = 2.5, Wall = 0.8, Rail = 1.15, Posts = 2.5, Lamps = 32, LampHeight = 7, Pier = 1.5, Dash = 9 },

    -- The colour of the beaches, in worlds that have them: what the game's red desert ground is multiplied with. false: as the game has it.
    Beach = { layer = 8, r = 1.35, g = 1.7, b = 1.9, saturation = 0.6 },

    -- The smooth models of drawn roads (asphalt, lines, kerbs, cycle paths, guard rails, lights). false: only the ground.
    Roads = true,
    -- A test stretch with an exit, a bridge, a roundabout and traffic lights: { x = , y = , z = } is its middle, 560 by 800 m of open land. Before the world is made.
    Stretch = false,

    -- What players read at the rim of the world. {seconds} is the time that is left.
    Texts = {
        title = 'TURN BACK',
        near = 'The air gets deadly just ahead.',
        deadly = 'Deadly air. You have {seconds} seconds to get out.',
        late = 'This air is killing you. Get out now.',
    },
}
