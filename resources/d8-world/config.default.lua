-- On the first start Day8Core copies this file to config.lua. The world is made with it when the server makes a NEW world. Of a
-- world that is there already only these change:
-- edge.warn, edge.seconds, edge.recover, edge.harm, and edge.oil in places where nobody has been yet.
Config = {
    -- 'green-island': one green island, no snow, and an edge you cannot live in
    -- 'vanilla':      the world the game makes by itself
    Preset = 'green-island',

    -- Anything here goes over the preset, field by field. All settings are in shared/options.lua, with what they may be.
    -- Change = { edge = { place = 'beyond' }, water = { rivers = 5 } },
    Change = {},

    -- For the launcher, which writes the line  d8-world.Settings "..."  in day8.cfg: { "preset": ..., "change": { ... } }
    -- as JSON in base64. It goes over everything above.
    Settings = '',

    -- What players read at the edge. {seconds} is the time that is left.
    Texts = {
        title = 'TURN BACK',
        strip = 'Dead land. You can stay here for {seconds} seconds.',
        late = 'Your time is up. This land is killing you.',
        far = 'Too far. Nobody lives out here.',
    },
}
