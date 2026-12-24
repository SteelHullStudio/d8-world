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

    -- What players read at the rim of the world. {seconds} is the time that is left.
    Texts = {
        title = 'TURN BACK',
        near = 'The air gets deadly just ahead.',
        deadly = 'Deadly air. You have {seconds} seconds to get out.',
        late = 'This air is killing you. Get out now.',
    },
}
