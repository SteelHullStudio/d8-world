Presets = Presets or {}
Presets['vanilla'] = {      -- nothing asked: the game's own world
    -- What an island, an edge and a rim would be like when somebody turns them on.
    island = { on = false, margin = 600, rough = 0.5, bays = 3, capes = 2, islets = 6, least = 150, most = 380, green = 3, buildings = 5 },
    rivers = { count = 0, width = 16, mouth = 40, bends = 0.5, brooks = 3, lakes = 1 },
    edge = { on = false, place = 'coast', width = 250, rough = 60, water = 350, roads = false, oil = true },
    rim = { on = false, chunks = 5, warning = 5, warn = true, seconds = 15, recover = 2, harm = 10 },
    traders = 'own biome',
}
