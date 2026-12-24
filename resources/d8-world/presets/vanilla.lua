Presets = Presets or {}
Presets['vanilla'] = {      -- nothing asked: the game's own world
    -- What an island and an edge would be like when somebody turns them on.
    island = { on = false, margin = 500, rough = 0.5, bays = 3 },
    edge = { on = false, place = 'coast', width = 250, rough = 60, swim = 30, water = 350, oil = true, warn = true, seconds = 120, recover = 2, harm = 5 },
    traders = 'own biome',
}
