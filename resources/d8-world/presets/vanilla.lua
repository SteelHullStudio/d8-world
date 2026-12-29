Presets = Presets or {}
Presets['vanilla'] = {      -- nothing asked: the game's own world
    -- What an island, an edge and a rim would be like when somebody turns them on.
    island = { on = false, margin = 600, rough = 0.5, bays = 3, capes = 2, islets = 6, least = 150, most = 380, green = 4,
        relief = 7, buildings = 5 },
    rivers = { count = 0, width = 16, mouth = 40, bends = 0.5, brooks = 3, lakes = 1 },
    coast = { beach = true, least = 15, most = 60, cliffs = 0.25 },
    lakes = { count = 0, least = 280, most = 420, rough = 0.6 },
    edge = { on = false, place = 'map', width = 250, deadly = 0.5, rough = 60, water = 350, roads = false, oil = true },
    rim = { on = false, chunks = 8, warning = 6, warn = true, seconds = 10, recover = 2, harm = 7, rise = 0 },
    traders = 'own biome',
}
