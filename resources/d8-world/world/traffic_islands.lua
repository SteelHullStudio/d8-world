-- What stands in the middle of a roundabout: a low mound with an old tree, a monument, or what was left there when the
-- world ended. Every roundabout gets another one until all have been used. Everything is a block of the game (w:block):
-- players loot it, break it and build on it, and it comes with the world, so it is the same for everybody. For the
-- roundabouts outside the towns (world/roads.lua) and those in our own streets (world/streets.lua). Settings:
-- Config.Rounds. The scripts of a step run by the alphabet: this one has to come after streets.lua, which levels the
-- ground beside every street.
local C = {
    Enabled = true,
    Hill = true,            -- false: no mounds, all of it on level ground
    -- What a word below stands for: one of these by chance, or a list for each biome. Of trees only one whose crown
    -- stays off the lanes round it (shared/sizes.lua); when none of them does, nothing stands there.
    Words = {
        big = { forest = { 'treeOakLrg01', 'treeOakMed02' }, desert = { 'treeCactus01' }, snow = { 'treeWinterPine28m' },
            burnt_forest = { 'treeMountainPineDry21m' }, wasteland = { 'treeBurntMaple02' } },
        tree = { forest = { 'treeOakMed01' }, desert = { 'treeCactus02' }, snow = { 'treeWinterPine13m' },
            burnt_forest = { 'treeDeadTree01' }, wasteland = { 'treeBurntMaple02', 'treeDeadTree01' } },
        small = { forest = { 'treeOakSml01' }, desert = { 'treeCactus03' }, snow = { 'treeWinterEverGreen' },
            burnt_forest = { 'treeDeadTree01' }, wasteland = { 'treeBurntMaple01' } },
        shrub = { forest = { 'plantShrub' }, desert = { 'plantShrubDead' }, snow = { 'plantShrubSnow' },
            burnt_forest = { 'plantShrubDead' }, wasteland = { 'plantShrubDead' } },
        hedge = { forest = { 'plantHedge', 'plantHedge', 'plantHedge', 'plantHedge', 'plantHedge', 'plantHedgeDead' },
            desert = { 'plantHedgeDead' }, snow = { 'plantHedgeSnow' }, burnt_forest = { 'plantHedgeDead' },
            wasteland = { 'plantHedgeDead' } },
        flower = { forest = { 'treeAzalea', 'forestFlower' }, desert = { 'plantShrubDead' }, snow = { 'plantShrubSnow' },
            burnt_forest = { 'plantShrubDead' }, wasteland = { 'plantShrubDead' } },
        rock = { 'rock01', 'rock05', 'rock06', 'rock07' },
        grave = { 'graveStone01', 'graveStone02', 'graveStone03', 'graveStone04', 'graveStone05', 'graveStone06', 'graveStone07',
            'graveStone08' },
        squashed = { 'crushedCars01RandomHelper', 'crushedCars02RandomHelper' },
    },
    -- { block or word, metres to the right of the middle, metres ahead of it, degrees, metres up }; all of it is turned
    -- by a quarter, a half or three quarters by chance. hill = metres the ground comes up (0: level), flat = so many
    -- metres round the middle are level: what is no tree, plant, stone or car has to stand there. only = 'town' or
    -- 'land'; lit = true: lamps in it burn. false in place of a list: never that one. Yours in Config.Rounds.Pieces
    -- come beside these.
    Pieces = {
        oak = { hill = 1, flat = 3.5, { 'big', 0, 0 }, { 'rock', -2, 1, 45 }, { 'rock', 2, -1, 135 }, { 'rock', 1, 3, 90 },
            { 'shrub', -1, -3 }, { 'shrub', 3, 2 }, { 'shrub', -3, -1 } },
        grove = { hill = 1, flat = 4, { 'tree', 1, 2 }, { 'small', -3, 0 }, { 'small', 3, -3 }, { 'shrub', 0, -1 },
            { 'shrub', -2, 3 }, { 'shrub', 4, 1 }, { 'shrub', -1, -4 }, { 'driftwood', 0, -3, 45 } },
        wagon = { hill = 1, flat = 4.5, { 'decoWildWestWagon', 0, 0 }, { 'decoWildWestWagonWheelBack', 3, -1, 90 },
            { 'hayBaleRound', -3, 2 }, { 'hayBaleSquare', 3, 3 }, { 'hayBaleSquare', -2, -3 },
            { 'flower', -1, -2 }, { 'flower', 0, -2 }, { 'flower', 1, -2 }, { 'flower', 2, 1 }, { 'flower', -2, 1 },
            { 'flower', 0, 1 } },
        tractor = { hill = 0, flat = 6, only = 'land', { 'tractorRed', 0, 0 }, { 'hayBaleRound', 3, 2 },
            { 'hayBaleRound', -3, 3, 90 }, { 'hayBaleRound', 4, -2, 90 }, { 'hayBaleSquare', -3, -3 },
            { 'hayBaleSquare', 1, -4, 90 }, { 'hayBaleRound', 2, 4 } },
        crash = { hill = 1, flat = 3, { 'tree', 0, 0 }, { 'cntCar03SedanDamage2RandomHelper', 1, -3 },
            { 'cntSedan01RandomHelper', 4, 2, 90 }, { 'decoCarTireFlat', -2, -3 }, { 'decoCarTireFlat02', 3, -1 },
            { 'rock', -2, 1, 90 }, { 'shrub', -3, -1 } },
        army = { hill = 1, flat = 5.5, { 'cntArmyTruckClosed', 0, 0 }, { 'sandbagStraight01', -2, 5 },
            { 'sandbagStraight01', -1, 5 }, { 'sandbagStraight01', 0, 5 }, { 'sandbagStraight01', 1, 5 },
            { 'sandbagStraight01', 2, 5 },
            { 'sandbagStraight01', -2, -5 }, { 'sandbagStraight01', -1, -5 }, { 'sandbagStraight01', 0, -5 },
            { 'sandbagStraight01', 1, -5 }, { 'sandbagStraight01', 2, -5 },
            { 'barrierConcrete', 4, 0, 90 }, { 'barrierConcrete', -4, 0, 90 }, { 'burningBarrel', 3, 3 },
            { 'sandbagPile01', -3, 3 }, { 'sandbagPile02', 3, -3 } },
        works = { hill = 0, flat = 7, lit = true, { 'excavatorOrange', 0, 0 }, { 'coneConstruction', 5, 4 },
            { 'coneConstruction', -5, 5 }, { 'coneConstruction', 6, -3 }, { 'coneConstruction', -5, -4 },
            { 'barrierPlasticOrange', 1, 5 },
            { 'barrierPlasticWhite', 0, -5 }, { 'barrierPlasticOrange', -5, 1, 90 }, { 'portaPottyBlue', -3, 4 },
            { 'palletBagConcreteBaseMed', 4, -4 }, { 'palletBagConcreteBaseMed', 3, -4 }, { 'rubblePileCement', -4, -3 },
            { 'workLightPOI', 4, 4, 180 } },
        cars = { hill = 1, flat = 4, { 'squashed', 0, 0 }, { 'squashed', 0, 0, 90, 1 }, { 'squashed', 0, 0, 0, 2 },
            { 'squashed', 0, 0, 90, 3 }, { 'squashed', 0, 0, 0, 4 }, { 'decoCarTireStack', 3, 2 },
            { 'decoCarTireStack02', -3, -3 }, { 'shrub', 3, -3 } },
        memorial = { hill = 1, flat = 5, only = 'town', { 'flagPoleWhiteRiver', 0, 0 }, { 'grave', 0, 3, 0 },
            { 'grave', 2, 2, 45 }, { 'grave', 3, 0, 90 }, { 'grave', 2, -2, 135 }, { 'grave', 0, -3, 180 },
            { 'grave', -2, -2, 225 }, { 'grave', -3, 0, 270 }, { 'grave', -2, 2, 315 },
            { 'hedge', 4, 4 }, { 'hedge', 5, 3 }, { 'hedge', 3, 5 }, { 'hedge', -4, 4 }, { 'hedge', -5, 3 }, { 'hedge', -3, 5 },
            { 'hedge', 4, -4 }, { 'hedge', 5, -3 }, { 'hedge', 3, -5 }, { 'hedge', -4, -4 }, { 'hedge', -5, -3 },
            { 'hedge', -3, -5 } },
        needle = { hill = 1, flat = 4.5, only = 'town', { 'cobblestoneShapes:cube', -1, -1 },
            { 'cobblestoneShapes:cube', 0, -1 }, { 'cobblestoneShapes:cube', 1, -1 }, { 'cobblestoneShapes:cube', -1, 0 },
            { 'cobblestoneShapes:cube', 0, 0 }, { 'cobblestoneShapes:cube', 1, 0 },
            { 'cobblestoneShapes:cube', -1, 1 }, { 'cobblestoneShapes:cube', 0, 1 }, { 'cobblestoneShapes:cube', 1, 1 },
            { 'concreteShapes:cube', 0, 0, 0, 1 }, { 'concreteShapes:cube', 0, 0, 0, 2 }, { 'concreteShapes:cube', 0, 0, 0, 3 },
            { 'concreteShapes:cube', 0, 0, 0, 4 },
            { 'concreteShapes:cube', 0, 0, 0, 5 }, { 'concreteShapes:pyramid', 0, 0, 0, 6 }, { 'planter', 3, 3 },
            { 'planter', -3, 3 }, { 'planter', 3, -3 }, { 'planter', -3, -3 } },
        bell = { hill = 1, flat = 4.5, only = 'town', { 'brickShapes:cube', -1, -1 }, { 'brickShapes:cube', 0, -1 },
            { 'brickShapes:cube', -1, 0 }, { 'brickShapes:cube', 0, 0 }, { 'churchBell', 0, 0, 0, 1 },
            { 'cobblestoneShapes:cubeHalf', -2, -2 }, { 'cobblestoneShapes:cubeHalf', -1, -2 },
            { 'cobblestoneShapes:cubeHalf', 0, -2 }, { 'cobblestoneShapes:cubeHalf', 1, -2 },
            { 'cobblestoneShapes:cubeHalf', -2, 1 }, { 'cobblestoneShapes:cubeHalf', -1, 1 },
            { 'cobblestoneShapes:cubeHalf', 0, 1 }, { 'cobblestoneShapes:cubeHalf', 1, 1 },
            { 'cobblestoneShapes:cubeHalf', -2, -1 }, { 'cobblestoneShapes:cubeHalf', -2, 0 },
            { 'cobblestoneShapes:cubeHalf', 1, -1 }, { 'cobblestoneShapes:cubeHalf', 1, 0 },
            { 'planter', -1, 3 }, { 'planter', 0, 3 }, { 'planter', -1, -4 }, { 'planter', 0, -4 }, { 'hedge', 3, -1 },
            { 'hedge', 3, 0 }, { 'hedge', -4, -1 }, { 'hedge', -4, 0 } },
        fire = { hill = 0, flat = 6, only = 'town', { 'cntFireTruck01Red', 0, 0 }, { 'coneConstruction', 3, 4 },
            { 'coneConstruction', -3, 4 }, { 'coneConstruction', 3, -5 }, { 'coneConstruction', -3, -5 },
            { 'fireHydrant', 3, 0 }, { 'decoCarTireFlat', -3, -1 }, { 'burningBarrel', -4, 2 } },
        bus = { hill = 0, flat = 6, only = 'town', { 'cntBusCity', 0, 0 }, { 'decoCarTireFlat', 3, 1 },
            { 'decoCarTireFlat02', -3, -2, 45 }, { 'coneConstruction', 3, -4 }, { 'rubblePileConcreteSmall', -3, 3 },
            { 'shrub', 4, 3 }, { 'shrub', -4, 0 } },
        garden = { hill = 1, flat = 5, only = 'town', { 'small', 0, 0 }, { 'birdBathPlanter', 3, 0 },
            { 'birdBathPlanter', -3, 0 }, { 'planter', 0, 3 }, { 'planter', 0, -3 }, { 'flower', 2, 2 }, { 'flower', -2, 2 },
            { 'flower', 2, -2 }, { 'flower', -2, -2 },
            { 'hedge', 4, 4 }, { 'hedge', 3, 4 }, { 'hedge', 2, 4 }, { 'hedge', 4, 3 }, { 'hedge', 4, 2 }, { 'hedge', -4, 4 },
            { 'hedge', -3, 4 }, { 'hedge', -2, 4 }, { 'hedge', -4, 3 }, { 'hedge', -4, 2 },
            { 'hedge', 4, -4 }, { 'hedge', 3, -4 }, { 'hedge', 2, -4 }, { 'hedge', 4, -3 }, { 'hedge', 4, -2 },
            { 'hedge', -4, -4 }, { 'hedge', -3, -4 }, { 'hedge', -2, -4 }, { 'hedge', -4, -3 }, { 'hedge', -4, -2 } },
    },
}
-- its lists get those of the owner beside what is in them
C = Own.Over('Rounds', C, { open = { Words = true, Pieces = true }, off = { ['Pieces.?'] = true } })

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max

--- The settings, for a test.
function RoundRules() return C end

--- Which piece stands at each of these places { x, z, room, town }, and how it is turned: { name, quarter turns }. The
-- same seed gives the same answer.
function RoundPlan(places, seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    local function random(most) n = n * 48271 % 2147483647 return n % most + 1 end
    local names, used, out = {}, {}, {}
    for name, p in pairs(C.Pieces) do if p then names[#names + 1] = name end end
    table.sort(names)
    for i = #names, 2, -1 do local k = random(i) names[i], names[k] = names[k], names[i] end
    for i, place in ipairs(places) do
        local best, score
        for order, name in ipairs(names) do
            local p = C.Pieces[name]
            if (not p.only or p.only == (place.town and 'town' or 'land')) and (p.flat or 3) + 1 <= place.room then
                -- the least used, and first what fits nowhere else
                local s = (used[name] or 0) * 1000 + (p.only and 0 or 100) + order
                if not score or s < score then best, score = name, s end
            end
        end
        if best then used[best] = (used[best] or 0) + 1 out[i] = { best, random(4) - 1 } end
    end
    return out
end

--- The blocks of a piece in the metre x, z: { name, x, z, yaw, up }. pick(list, far) chooses one, by biome where the
-- list has them; far: metres from the middle.
function RoundBlocks(piece, x, z, turn, pick)
    local out = {}
    for _, b in ipairs(piece) do
        local dx, dz = b[2], b[3]
        for _ = 1, turn do dx, dz = dz, -dx end
        local word = C.Words[b[1]]
        local name = word and pick(word, sqrt(dx * dx + dz * dz)) or not word and b[1]
        if name then out[#out + 1] = { name, x + dx, z + dz, (b[4] or 0) + turn * 90, b[5] or 0 } end
    end
    return out
end

--- Every roundabout of the world: { x, z, y = height of its road, room = metres from the middle to where the road begins, town }.
function RoundPlaces(file, streets)
    local out = {}
    for _, r in ipairs(file and file.roads or {}) do if r.kind == 'ring' then
        local x, z, n = 0, 0, floor(#r.line / 3) - 1          -- its last place is the first again
        for i = 1, n do x, z = x + r.line[i * 3 - 2] / n, z + r.line[i * 3] / n end
        -- its lane and the red kerb inside it: server/roads.lua
        out[#out + 1] = { x = x, z = z, y = r.line[2], room = sqrt((r.line[1] - x) ^ 2 + (r.line[3] - z) ^ 2) - 5.5 }
    end end
    for _, st in ipairs(streets or {}) do if st.k and st.k.ring then
        local l, x0, x1, z0, z1 = st.line, 1e9, -1e9, 1e9, -1e9
        for i = 1, l.n do x0, x1, z0, z1 = min(x0, l.x[i]), max(x1, l.x[i]), min(z0, l.z[i]), max(z1, l.z[i]) end
        -- its middle is at the left
        out[#out + 1] = { x = (x0 + x1) / 2, z = (z0 + z1) / 2, y = st.y, room = (x1 - x0) / 2 + st.k.left - 0.3, town = true }
    end end
    return out
end

AddWorldStep('ground', function(w)
    if not C.Enabled then return end
    local ok, file = pcall(w.load, w, 'roads')
    local places = RoundPlaces(ok and type(file) == 'table' and file or nil, Street and Street.Plan and Street.Plan(w) or nil)
    local n = floor(abs(w.seed)) * 7 % 2147483646 + 1
    local function random() n = n * 48271 % 2147483647 return n / 2147483647 end
    local said, count = {}, 0
    for i, p in ipairs(RoundPlan(places, w.seed + 5)) do
        local at, piece = places[i], C.Pieces[p[1]]
        local x, z = floor(at.x), floor(at.z)
        -- blocks stand at whole metres, so what they stand on does too
        local flat, top = piece.flat or 3, floor(at.y + 0.5) + (C.Hill and piece.hill or 0)
        local rise, room = abs(top - at.y), at.room - 0.6 - flat
        if rise > 0.05 and w.shape then
            w:shape{ line = { x + 0.2, top, z + 0.5, x + 0.8, top, z + 0.5 }, bed = flat * 2, side = max(1, min(4, room / rise)),
                blend = 1, reach = room }
        end
        -- no wild tree through it; the grass may grow
        if w.clear then w:clear{ line = { x - at.room, top, z, x + at.room, top, z }, width = 0, beside = at.room } end
        local biome = w:biome(x, z) or 'forest'
        local function pick(list, far)
            if list[1] == nil then list = list[biome] or list.forest or {} end
            local fit = {}
            -- its middle lies up to 0.7 m from that of the roundabout: it stands at whole metres
            for _, name in ipairs(list) do if Sizes.Fits(name, at.room - far - 0.7, 99) then fit[#fit + 1] = name end end
            return fit[floor(random() * #fit) + 1]
        end
        for _, b in ipairs(RoundBlocks(piece, x, z, p[2], pick)) do
            if Own.Block(w, { name = b[1], x = b[2], z = b[3], yaw = b[4], up = b[5], lit = piece.lit and true or nil }, 'Rounds') then
                count = count + 1 end
        end
        said[#said + 1] = ('%s at %d, %d'):format(p[1], x, z)
    end
    if #said > 0 then Own.Detail(('roundabouts: %d blocks in the middle of %d: %s'):format(count, #said,
                table.concat(said, '; '))) end
end)
