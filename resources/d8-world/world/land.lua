local P, name = WorldSettings(print)
local drawing = P.drawing
local island = not drawing and P.island and P.island.on and P.island
local edge = P.edge and P.edge.on and P.edge
local rim = P.rim and P.rim.on and P.rim
local lakes = not island and not drawing and P.lakes and P.lakes.count > 0 and P.lakes
local asked = false  -- nothing asked: the game makes its own world
local kept = 0       -- metres at the edge of the world where nothing is: the deadly rim and its warning, set in 'land'

-- Which of the small islands are green, and which have a building: the largest first, every other one green.
local function islands(w)
    local all = w:islands()
    local green = 0
    for start = 1, 2 do for i = start, #all, 2 do if green < (island.green or 0) then green = green + 1; all[i].green = true end end end
    for i = 1, math.min(#all, island.buildings or 0) do w:building{ x = all[i].x, z = all[i].z } end
    return all
end

local function around(i) return { x = i.x, z = i.z, radius = i.radius * 1.2 + 40 } end

-- The strip lies over everything but the small islands. When the forest is the only biome, say so for every place; else the
-- generator's own stay.
local function laid(strip, small)
    local only = true
    for _, b in ipairs{ 'burnt_forest', 'desert', 'snow', 'wasteland' } do if not P.biomes or P.biomes[b] ~= 0 then only = false end end
    local rules = {}
    for _, i in ipairs(small) do rules[#rules + 1] = { biome = i.green and 'forest' or 'wasteland', place = around(i),
            coast = { -30, false } } end
    rules[#rules + 1] = strip       -- the first rule that fits counts: the strip goes before the snow
    if drawing and drawing.snow then rules[#rules + 1] = { biome = 'snow', above = drawing.snow, rough = drawing.ragged } end
    if only or #rules == 0 then rules[#rules + 1] = { biome = 'forest' } end
    return rules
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
    asked = next(ask) ~= nil or P.repeats == 'last' or P.buildings == 'by place' or P.streets == 'own'
    if next(ask) then w:set(ask) end
    if P.repeats == 'last' then w:set{ repeats = 'last' } end
    if P.buildings == 'by place' then
        local done, why = pcall(w.set, w, { buildings = Config.Buildings or BuildingRules })
        if not done then print('config.lua: Buildings is not used, the game chooses which building stands where: '
                .. tostring(why)) end
        done, why = pcall(w.set, w, { quarters = Config.Quarters or QuarterRules })
        if not done then print('config.lua: Quarters is not used, the game chooses the quarters of the towns: '
                .. tostring(why)) end
    end
end)

-- The land of a drawing: described in the preset itself (drawing.land), or three pictures beside it.
local function drawn(w)
    if drawing.land then
        local how = { flat = {} }
        for k, v in pairs(drawing.land) do if k ~= 'flat' then how[k] = v end end
        for _, f in ipairs(drawing.land.flat or {}) do how.flat[#how.flat + 1] = f end
        -- a town needs level ground
        for _, t in ipairs(drawing.towns or {}) do how.flat[#how.flat + 1] = { t.x, t.z, t.radius + 60 } end
        how.densest = how.densest or drawing.densest
        w:land(how)
    elseif drawing.height then w:land{ height = drawing.height, water = drawing.water, trees = drawing.trees, densest = drawing.densest } end
end

AddWorldStep('land', function(w)
    if not (asked or drawing or island or lakes or edge or rim or P.mountains and P.mountains[1]) then
        print("nothing asked: the game makes its own world (Preset '" .. name .. "')") return end
    print(("this world is made with '%s'"):format(name))
    local towns = {}
    for i, t in ipairs(drawing and drawing.towns or {}) do towns[i] = { name = t.name, x = t.x, z = t.z } end
    w:save('d8world', { version = 1, preset = name, size = w.size, towns = towns })
    Own.CheckNames(name, towns, drawing and drawing.stations)
    if drawing then drawn(w) end
    for _, p in ipairs(drawing and drawing.places or {}) do
        local how = { name = p.name, x = p.x, z = p.z, reach = p.reach or 350, at = 'shore' }
        for k, v in pairs(p.shape and Docks[p.shape] or {}) do how[k] = v end
        local done, why = pcall(w.poi, w, how)
        if not done then print(('%s (%s) is left out: %s'):format(tostring(p.place), tostring(p.name), tostring(why))) end
    end
    if drawing and drawing.rails then          -- d8-rails lays them, when it is there
        for _, r in ipairs(drawing.rails) do
            local line = {}
            for _, p in ipairs(r.points) do line[#line + 1] = p[1]; line[#line + 1] = p[2] end
            if r.closed then line[#line + 1] = r.points[1][1]; line[#line + 1] = r.points[1][2] end
            w:mark{ name = 'rail', line = line }
        end
        w:save('raillines', { lines = drawing.rails, stations = Own.Named(drawing.stations), roads = drawing.roads,
                over = drawing.over })
    end
    for _, m in ipairs(P.mountains or {}) do w:mountain(m) end
    local avoid = {}
    local strip, deadly = StripWidth(P, w.size), rim and DeadlyWidth(P, w.size) or 0
    if rim then
        kept = deadly + rim.warning * 16
        avoid[1] = { avoid = 'everything', border = { 0, kept } }
        -- Not a full 1: that is the game's own radiation, which has no warning. What the rim does is in server/edge.lua.
        w:danger{ { danger = 0.99, border = { 0, deadly } } }
    end
    if island then
        local most = math.floor(w.size / 4)                  -- more sea than this leaves no island
        if island.margin > most then
            print(('island.margin %d is too much for a world of %d m: it is made %d'):format(island.margin, w.size, most)) end
        local margin = math.min(most, math.max(island.margin, kept + 100))
        local shape = { margin = margin, rough = island.rough, bays = island.bays, capes = island.capes, islets = island.islets,
            isletSize = { math.min(island.least, island.most), island.most }, free = math.min(margin, kept + 30) }
        local coast = P.coast or {}
        if coast.beach then shape.beach = { math.min(coast.least, coast.most), coast.most } end
        shape.relief = island.relief
        shape.cliffs = coast.cliffs
        if edge and edge.place == 'beyond' then
            local water, width = edge.water, edge.width
            local more = math.max(kept, 150)
            local needs = water * 1.25 + width + more        -- the water is a quarter wider or narrower here and there
            if needs > most then
                local less = (most - more) / (needs - more); water, width = math.floor(water * less), math.floor(width * less)
                print(('edge.water %d and edge.width %d are too much for a world of %d m: they are made %d and %d'):format(edge.water, edge.width, w.size, water, width))
            end
            shape.margin, shape.beyond = math.min(most, math.max(shape.margin, math.ceil(water * 1.25 + width + more))), water
            shape.free = nil
            w:island(shape)
            w:biomes(laid({ biome = 'wasteland', coast = { false, -water / 2 } }, {}))
            if not edge.roads then avoid[#avoid + 1] = { avoid = 'roads', coast = { false, 30 } } end
        else
            w:island(shape)
            local all = islands(w)
            -- no road leads to a small island, so no town either
            for _, i in ipairs(all) do avoid[#avoid + 1] = { avoid = 'roads', place = around(i) } end
            if edge and edge.place == 'map' then
                w:biomes(laid(nil, all))
                if not edge.roads then avoid[#avoid + 1] = { avoid = 'roads', coast = { false, 80 } } end
            elseif edge then
                w:biomes(laid({ biome = 'wasteland', coast = { false, edge.width }, rough = edge.rough }, all))
                if not edge.roads then avoid[#avoid + 1] = { avoid = 'roads', coast = { false, edge.width },
                        rough = edge.rough } end
            end
        end
    end
    if strip > 0 and not island then
        if strip > deadly then w:biomes(laid({ biome = 'wasteland', border = { 0, strip },
                        rough = math.min(edge.rough, (strip - deadly) / 2) }, {})) else
            w:biomes(laid({ biome = 'wasteland', border = { 0, strip } }, {})) end
        if not edge.roads then avoid[#avoid + 1] = { avoid = 'roads', border = { 0, strip + 80 } } end
    end
    -- For whoever lets something come in from there: metres from the edge of the world.
    if rim or strip > 0 then w:rim{ inner = math.max(strip, kept), deadly = deadly, rough = strip > 0 and edge.rough or 0 } end
    if lakes then
        local coast = P.coast or {}
        w:lakes{ count = lakes.count, least = math.min(lakes.least, lakes.most), most = lakes.most, rough = lakes.rough,
            keep = math.min(math.max(strip + 100, kept), w.size / 4),
            beach = coast.beach and { math.min(coast.least, coast.most), coast.most } or nil, cliffs = coast.cliffs,
            relief = P.island and P.island.relief }
    end
    local rivers = P.rivers
    if (island or lakes) and rivers then
        for _ = 1, rivers.count do w:river{ width = rivers.width, mouth = math.max(rivers.width, rivers.mouth),
                bends = rivers.bends, brooks = rivers.brooks, lakes = rivers.lakes } end
    end
    if #avoid > 0 then w:avoid(avoid) end
end)

-- The Dutch way: a village street has a cycle lane and a pavement on both sides. 'highway' and 'provincial' come with the core.
if drawing and drawing.roads and RegisterRoadKind then
    -- plain blocks only, inside the bridge that server/bridges.lua lays over them; with Bridges = false in config.lua
    -- the bridges of the core
    if Config.Bridges ~= false then
        RegisterBridgeKind('highway', { cover = true, clear = 4, thick = 2, span = 24, between = 13, walk = 3 })
        RegisterBridgeKind('provincial', { cover = true, clear = 4, thick = 1, span = 20, between = 16, walk = 2 })
        RegisterBridgeKind('low', { cover = true, clear = 1, thick = 1, span = 14, between = 16, walk = 1 })
        -- over a railway: no pillars in the middle, where the track is
        RegisterBridgeKind('over_rails', { cover = true, clear = 6, thick = 2, span = 26, between = 13, walk = 3, odd = true })
    end
    -- the first two are those of the core, said again here to give them their banks. beside: metres from their edge
    -- without trees, boulders and wrecks of the wild; no crown hangs in a lane (shared/streets.lua: wild)
    local wild = Street.Rules().wild
    local kinds = {
        highway = { { { 'shoulder', 3 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 4 }, { 'lane', 4 }, { 'lane', 4 },
                { 'shoulder', 3 } }, { radius = 250, climb = 0.05, beside = math.max(7, wild - 3) } },
        provincial = { { { 'cycle', 4 }, { 'verge', 4 }, { 'lane', 3 }, { 'lane', 3 }, { 'verge', 3 } },
            { radius = 120, climb = 0.06, beside = math.max(2, wild - 3) } },
        village = { { { 'pavement', 2 }, { 'cycle', 2 }, { 'lane', 4 }, { 'cycle', 2 }, { 'pavement', 2 } },
            { radius = 40, climb = 0.08, beside = math.max(2, wild - 2) } },
    }
    local banks = drawing.banks
    for _, name in ipairs({ 'highway', 'provincial', 'village' }) do
        local profile, o = kinds[name][1], kinds[name][2]
        local own, done = banks and banks[name] or banks, false
        if own then
            local with = { radius = o.radius, climb = o.climb, beside = o.beside, rough = own.rough or banks.rough,
                banks = own.cover or banks.cover }
            local why
            done, why = pcall(RegisterRoadKind, name, profile, with)
            BankCover = done and banks.cover or nil                 -- for the slopes at the exits (world/roads.lua)
            if not done then banks = nil print('drawing.banks of the map is not used, the slopes beside its roads are straight: ' .. tostring(why)) end
        end
        if not done then RegisterRoadKind(name, profile, o) end
    end
end

-- A drawn world has its towns where the drawing has them.
if drawing and drawing.towns then
    AddWorldStep('first', function(w)
        for _, t in ipairs(drawing.towns) do w:town{ x = t.x, z = t.z, radius = t.radius, kind = t.kind } end
        -- its own roads take the place of the generator's
        for _, r in ipairs(drawing.roads or {}) do w:road{ kind = r.kind, points = r.points, closed = r.closed } end
    end)
end

-- The city in the middle of the island, where most room is, and villages near the coast, far from each other.
if island then
    -- Dry and level enough for the first streets of a town.
    local function flat(w, x, z)
        local low, high = 1e9, 0
        for dx = -150, 150, 75 do
            for dz = -150, 150, 75 do
                if w:water(x + dx, z + dz) then return false end
                local h = w:height(x + dx, z + dz)
                low, high = math.min(low, h), math.max(high, h)
            end
        end
        return high - low < 14
    end

    AddWorldStep('first', function(w)
        local strip = edge and edge.place == 'coast' and edge.width + edge.rough or 80
        local middle, most, near = nil, 0, {}
        for x = -w.size / 2 + 75, w.size / 2, 150 do
            for z = -w.size / 2 + 75, w.size / 2, 150 do
                local inland = w:toCoast(x, z)
                if inland > strip + 200 and not w:water(x, z) then
                    for _, m in ipairs(w:mountains()) do inland = math.min(inland,
                            math.sqrt((m.x - x) ^ 2 + (m.z - z) ^ 2) - m.length / 2 - m.radius) end
                    if inland > most then middle, most = { x = x, z = z }, inland end
                    if w:toCoast(x, z) < strip + 450 and flat(w, x, z) then near[#near + 1] = { x = x, z = z, free = 1e9 } end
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
