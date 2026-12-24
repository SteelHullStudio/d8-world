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
    for _, k in ipairs{ 'biomes', 'land', 'water', 'borders' } do if P[k] then ask[k] = P[k] end end
    if P.towns then
        local tiles = {}
        for kind, t in pairs(P.towns.tiles or {}) do tiles[kind] = { t.least or 1, t.most or math.max(t.least or 1, 8) } end
        ask.towns = { allow = P.towns.allow, count = P.towns.count, tiles = tiles }
    end
    local buildings = edge and (edge.buildings or edge.place == 'beyond' and island and 8)
    if buildings then
        ask.towns = ask.towns or {}
        ask.towns.wild = { wasteland = buildings }
    end
    if P.traders == 'everywhere' then ask.prefabs = { { match = 'trader_*', biomes = 'any', min = 2 } } end
    w:set(ask)
end)

AddWorldStep('land', function(w)
    print('this world is made as ' .. name)
    for _, m in ipairs(P.mountains or {}) do w:mountain(m) end
    if not island then return end
    local most = math.floor(w.size / 4)                  -- more sea than this leaves no island
    if island.margin > most then print(('island.margin %d is too much for a world of %d m: %d'):format(island.margin, w.size, most)) end
    local shape = { margin = math.min(island.margin, most), rough = island.rough, bays = island.bays, capes = island.capes, islets = island.islets }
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
        if not edge.roads then w:avoid{ { avoid = 'roads', coast = { false, 30 } } } end
    else
        first, last = -edge.swim, edge.width
        w:island(shape)
        w:biomes(laid{ biome = 'wasteland', coast = { false, edge.width }, rough = edge.rough })
        if not edge.roads then w:avoid{ { avoid = 'roads', coast = { false, edge.width }, rough = edge.rough } } end
    end
    w:danger{ { danger = 1, coast = { false, first } }, { danger = 0.5, coast = { first, last } } }
end)

-- The city in the middle of the island, where most room is, and villages near the coast, far from each other.
if island then
    AddWorldStep('first', function(w)
        local strip = edge and edge.place ~= 'beyond' and edge.width + edge.rough or 30
        local middle, most, near = nil, 0, {}
        for x = -w.size / 2 + 75, w.size / 2, 150 do
            for z = -w.size / 2 + 75, w.size / 2, 150 do
                local inland = w:toCoast(x, z)
                if inland > strip + 200 and not w:water(x, z) then
                    for _, m in ipairs(w:mountains()) do inland = math.min(inland, math.sqrt((m.x - x) ^ 2 + (m.z - z) ^ 2) - m.length / 2 - m.radius) end
                    if inland > most then middle, most = { x = x, z = z }, inland end
                    if w:toCoast(x, z) < strip + 450 then near[#near + 1] = { x = x, z = z, free = 1e9 } end
                end
            end
        end
        if middle then w:town{ x = middle.x, z = middle.z, radius = 700, kind = 'citybig' } end
        local last = near[1] and near[math.random(#near)]
        for _ = 1, P.towns and P.towns.coastal or 0 do
            if not last then break end
            w:town{ x = last.x, z = last.z, radius = 450, kind = 'forest_countrytown' }
            local from = last
            last = nil
            for _, p in ipairs(near) do
                p.free = math.min(p.free, (p.x - from.x) ^ 2 + (p.z - from.z) ^ 2)
                if p.free > 900 ^ 2 and (not last or p.free > last.free) then last = p end
            end
        end
    end)
end
