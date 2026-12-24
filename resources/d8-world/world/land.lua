local P, name = WorldSettings(print)
local island = P.island and P.island.on and P.island
local edge = P.edge and P.edge.on and P.edge

-- The strip lies over everything. When the forest is the only biome, say so for every place; else the generator's own stay.
local function laid(strip)
    local only = true
    for _, b in ipairs{ 'burnt_forest', 'desert', 'snow', 'wasteland' } do if not P.biomes or P.biomes[b] ~= 0 then only = false end end
    return only and { strip, { biome = 'forest' } } or { strip }
end

AddWorldStep('setup', function(w)
    local ask = {}
    for _, k in ipairs{ 'biomes', 'land', 'water', 'borders', 'towns' } do if P[k] then ask[k] = P[k] end end
    if P.traders == 'everywhere' then ask.prefabs = { { match = 'trader_*', biomes = 'any', min = 2 } } end
    w:set(ask)
end)

AddWorldStep('land', function(w)
    print('this world is made as ' .. name)
    for _, m in ipairs(P.mountains or {}) do w:mountain(m) end
    if not island then return end
    local most = math.floor(w.size / 4)                  -- more sea than this leaves no island
    if island.margin > most then print(('island.margin %d is too much for a world of %d m: %d'):format(island.margin, w.size, most)) end
    local shape = { margin = math.min(island.margin, most), rough = island.rough, bays = island.bays }
    if not edge then w:island(shape) return end
    local first, last                                    -- the strip, in metres inland (below 0: outside the coast)
    if edge.place == 'beyond' then
        local water, width = edge.water, edge.width
        local needs = water * 1.25 + width + 150         -- the water is a quarter wider or narrower here and there
        if needs > most then
            local less = (most - 150) / (needs - 150); water, width = math.floor(water * less), math.floor(width * less)
            print(('edge: %d m of water and %d m of strip are too much for a world of %d m: %d and %d'):format(edge.water, edge.width, w.size, water, width))
        end
        first, last = -water * 1.25 - width, -water * 0.75
        shape.margin, shape.beyond = math.min(most, math.max(shape.margin, math.ceil(water * 1.25 + width + 150))), water
        w:island(shape)
        w:biomes(laid{ biome = 'wasteland', coast = { false, -water / 2 } })
    else
        first, last = -edge.swim, edge.width
        w:island(shape)
        w:biomes(laid{ biome = 'wasteland', coast = { false, edge.width }, rough = edge.rough })
    end
    w:danger{ { danger = 1, coast = { false, first } }, { danger = 0.5, coast = { first, last } } }
end)
