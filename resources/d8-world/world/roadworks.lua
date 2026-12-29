-- Where people were at work on the road when it happened: a lane shut with the game's own cones, barriers and lamps, a
-- strip that is dug up, a pallet of bricks, a digger on a highway. Here and there: one for so many metres of street or
-- road, never twice the same in a row, and so much stays open that a truck gets past (Free in shared/sizes.lua). What stands there are blocks of the game
-- (w:block): players loot them, break them and take them along, and they come with the world, so they are the same for
-- everybody. The dug-up strips are laid by the server together with the road (server/streets.lua, server/roads.lua),
-- out of the world's file day8_roadworks.json. In towns world/furniture.lua asks for them, before it puts anything else
-- along a street; wrecks keep away from them (world/wrecks.lua). Settings: Config.Roadworks.
local C = {
    Enabled = true,
    Town = 3000,            -- metres of street in towns for one of them (0: none)
    Land = 9000,            -- metres of highway and provincial road for one of them (0: none)
    Square = 8,             -- degrees the road may be off north, east, south or west there: blocks stand square to the world
    Level = 0.2,            -- metres the ground may be off a whole metre there: blocks stand at whole metres
    -- What a word below stands for: one of these by chance.
    Words = {
        cone = { 'coneConstruction' },
        barrier = { 'barrierPlasticOrange', 'barrierPlasticWhite', 'barrierPlasticRed' },
        bricks = { 'palletBricksBaseBrown', 'palletBricksPartial1Brown', 'palletBricksPartial2Brown' },
        bags = { 'palletBagConcreteBaseMed', 'palletBagSandBaseMed' },
        tools = { 'cntToolBoxOffsetRandomLootHelperRed', 'cntToolBoxOffsetRandomLootHelperYellow',
            'cntToolBoxOffsetRandomLootHelperBlue' },
    },
    -- on = the kinds of street (shared/streets.lua) or road for it, wide = metres from the kerb that are shut; on a
    -- narrow one all of it moves so far over the kerb that enough stays open.
    -- { block or word, metres from the kerb into the road (less than 0: beside it), metres further along the way of who
    -- drives there, degrees }: at 0 degrees it looks at who comes. strips = what is dug up: { surface of the game, from
    -- and to along that way, from and to metres from the kerb, a colour over it }.
    -- square = { from, to } where it needs a straight and level road (all of it when left out). false in place of a
    -- list: never that one. Yours in Config.Roadworks.Pieces come beside these.
    Pieces = {
        trench = { on = { 'main', 'village' }, wide = 3, strips = { { 'Sand', -4.4, 4.4, 0.35, 2.45 },
                { 'Dirt', -3.7, 3.7, 1.05, 1.75, '#a0a0a0' } },
            { 'signRoadWork', -0.6, -12 }, { 'cone', 0.5, -10 }, { 'cone', 1.5, -9 }, { 'cone', 2.5, -8 },
            { 'roadBarricadeLight', 1.5, -6 },
            { 'cone', 2.6, -3 }, { 'cone', 2.6, 0 }, { 'cone', 2.6, 3 }, { 'bags', 0.5, -4 }, { 'tools', 0.5, -1, 90 },
            { 'rubblePileConcreteSmall', 0.6, 2 }, { 'barrier', 1.5, 6 } },
        pipes = { on = { 'main', 'village' }, wide = 3, strips = { { 'Sand', -7.4, 7.4, 0.35, 2.45 },
                { 'Dirt', -6.6, 3.2, 1.25, 1.85, '#a0a0a0' } },
            { 'signRoadWork', -0.6, -15 }, { 'cone', 0.5, -13 }, { 'cone', 1.5, -12 }, { 'cone', 2.5, -11 },
            { 'roadBarricadeLight', 1.5, -9 }, { 'cone', 2.6, -6 }, { 'cone', 2.6, -2 }, { 'cone', 2.6, 2 }, { 'cone', 2.6, 6 },
            { 'metalPipeStack', 0.6, -4 }, { 'metalPipeStackLoose', 1.5, 5 }, { 'workLightPOI', 0.5, 1 },
            { 'portaPottyBlue', -1.5, 3, 90 }, { 'barrier', 1.5, 9 } },
        hatch = { on = { 'main', 'village' }, wide = 3, strips = { { 'Dirt', -1.4, 1.4, 0.5, 2.3 } },
            { 'signRoadRoughSurface', -0.6, -8 }, { 'cone', 0.5, -6 }, { 'cone', 1.5, -5 }, { 'barrier', 1.5, -3 },
            { 'cone', 2.6, -1 }, { 'cone', 2.6, 1 }, { 'rubblePileConcreteSmall', 0.5, 0 }, { 'tools', 1.5, 2, 180 },
            { 'barrier', 1.5, 4 } },
        paving = { on = { 'residential' }, wide = 2, strips = { { 'Sand', -4.2, 4.2, 0.05, 1.95 } },
            { 'signRoadWork', -0.6, -8 }, { 'cone', 0.6, -7 }, { 'cone', 1.5, -6 }, { 'cone', 1.8, -3 }, { 'cone', 1.8, 0 },
            { 'cone', 1.8, 3 }, { 'cone', 1.2, 6 }, { 'bricks', 0.5, -5 }, { 'bricks', 0.5, -4 },
            { 'palletBricksLooseBrown', 0.5, -1 }, { 'palletBagSandBaseMed', 0.5, 2 }, { 'tools', 0.5, 4, 180 },
            { 'bricks', 0.5, 5 } },
        cable = { on = { 'provincial' }, wide = 3, square = { -11, 11 },
            strips = { { 'Sand', -7.4, 7.4, 0.3, 2.45 }, { 'Dirt', -6.4, 6.4, 1.05, 1.75, '#a0a0a0' } },
            { 'signRoadWork', -1, -34 }, { 'signRoadRoughSurface', -1, -24 }, { 'cone', 0.4, -18 }, { 'cone', 1, -16 },
            { 'cone', 1.7, -14 }, { 'cone', 2.5, -12 }, { 'roadBarricadeLight', 1.5, -10 },
            { 'cone', 2.6, -7 }, { 'cone', 2.6, -3 }, { 'cone', 2.6, 1 }, { 'cone', 2.6, 5 }, { 'bags', 0.5, -8 },
            { 'bags', 1.5, -8 }, { 'tools', 0.5, -5, 90 }, { 'metalPipeStack', 0.6, 1 }, { 'rubblePileConcreteSmall', 0.6, 6 },
            { 'workLightPOI', 0.5, 8, 180 }, { 'portaPottyBlue', -0.9, 4, 90 }, { 'barrier', 1.5, 10 } },
        surface = { on = { 'highway' }, wide = 7, square = { -15, 23 }, strips = { { 'Asphalt', -12, 21, 3.1, 6.85, '#8f8f8f' } },
            { 'signRoadWork', 0.6, -62 }, { 'signRoadRoughSurface', 0.6, -48 }, { 'cone', 0.6, -36 }, { 'cone', 1.5, -33 },
            { 'cone', 2.4, -30 }, { 'cone', 3.3, -27 }, { 'cone', 4.2, -24 }, { 'cone', 5.1, -21 }, { 'cone', 6, -18 },
            { 'roadBarricadeLight', 1.6, -14 }, { 'roadBarricadeLight', 5, -14 }, { 'cone', 6.6, -10 }, { 'cone', 6.6, -5 },
            { 'cone', 6.6, 0 }, { 'cone', 6.6, 5 }, { 'cone', 6.6, 10 }, { 'cone', 6.6, 15 }, { 'cone', 6.6, 20 },
            { 'excavatorOrange', 3.6, 0, 90 }, { 'workLightPOI', 0.6, -9 }, { 'portaPottyBlue', 0.8, 8, 90 },
            { 'bags', 0.8, 11 }, { 'bags', 0.8, 12 }, { 'tools', 1.8, 11, 90 }, { 'rubblePileCement', 2.6, 13 },
            { 'workLightPOI', 0.6, 18, 180 },
            { 'barrier', 1.6, 22 }, { 'barrier', 5, 22 } },
    },
}
-- its lists get those of the owner beside what is in them
C = Own.Over('Roadworks', C, { off = { ['Pieces.?'] = true }, none = { Town = true, Land = true }, least = { Town = 200, Land = 500 },
        open = { Words = true, Pieces = true } })

local floor, abs, max, min, sqrt, pi = math.floor, math.abs, math.max, math.min, math.sqrt, math.pi
local DEG = 180 / pi

--- What was made, as it goes into the file of the world: { street or road = its number, at = metres along it, way, x,
-- z, from, to, strips = { { surface, from, to, x1, x2, colour } } },
--- metres along that street or road and to the right of its line.
Roadworks = { Settings = C, streets = {}, roads = {} }

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end
--- How far a piece goes along the road: from its first block to its last.
local function Reach(piece)
    if not piece.from then
        piece.from, piece.to = 0, 0
        for _, b in ipairs(piece) do piece.from, piece.to = min(piece.from, b[3] - 0.5), max(piece.to, b[3] + 0.5) end
        for _, s in ipairs(piece.strips or {}) do piece.from, piece.to = min(piece.from, s[2]), max(piece.to, s[3]) end
    end
    return piece.from, piece.to
end
local function Off(degrees) return abs((degrees + 45) % 90 - 45) end          -- how far a way is off north, east, south or west

--- The pieces for a kind of street or road, the least used first and then by chance.
local function For(kind, used, random)
    local list = {}
    for name, p in pairs(C.Pieces) do if p then for _, k in ipairs(p.on or {}) do if k == kind then list[#list + 1] = name end end end end
    table.sort(list)
    for i = #list, 2, -1 do local k = floor(random() * i) + 1 list[i], list[k] = list[k], list[i] end
    local place = {}
    for i, name in ipairs(list) do place[name] = (used[name] or 0) * 100 + i end
    table.sort(list, function(a, b) return place[a] < place[b] end)
    return list
end

--- The blocks of a piece that lies at metre `at`: { name, x, z, yaw, metres from the kerb, metres along }, and how many
-- metres from the kerb they reach over the road, as wide as they are and at the whole metres where they come. edge:
-- metres from the line to the kerb it lies at, way: 1 along the line, -1 against it; At(m, aside) gives x, z and the way
-- of the road (degrees) there; over: metres that all of it moves over the kerb.
function Roadworks.Blocks(piece, at, way, edge, At, random, over)
    local out, shut = {}, 0
    for _, b in ipairs(piece) do
        local word = C.Words[b[1]]
        local name = word and word[floor(random() * #word) + 1] or not word and b[1]
        local off = b[2] > 0 and b[2] - (over or 0) or b[2]
        local x, z, h = At(at + way * b[3], edge - way * off)
        if name then
            local yaw = (h + (way < 0 and 0 or 180) + (b[4] or 0)) % 360
            out[#out + 1] = { name, floor(x), floor(z), yaw, off, b[3] }
            local a1, a2 = Sizes.Across(name, floor(yaw + 0.5), h / DEG)
            local more = (floor(x) + 0.5 - x) * math.cos(h / DEG) - (floor(z) + 0.5 - z) * math.sin(h / DEG)      -- to the right of where it should be
            shut = max(shut, off + (way > 0 and -(more + a1) or more + a2))
        end
    end
    return out, shut
end
--- How far a piece moves over the kerb of a road with so many metres between its kerbs, so that enough stays open.
local function Over(piece, room) return max(0, (piece.wide or 3) + Sizes.Free + 0.3 - room) end
local function Strips(piece, at, way, edge, over)
    local out = {}
    for _, s in ipairs(piece.strips or {}) do
        local a, b, c, d = at + way * s[2], at + way * s[3], edge - way * max(0.05, s[4] - over), edge - way * max(0.1, s[5] - over)
        out[#out + 1] = { s[1], min(a, b), max(a, b), min(c, d), max(c, d), s[6] }
    end
    return out
end
local function Put(w, blocks)
    local n = 0
    for _, b in ipairs(blocks) do
        local o = { name = b[1], x = b[2], z = b[3], yaw = floor(b[4] + 0.5), lit = (b[1]:find('Light') ~= nil) or nil }
        if Own.Block(w, o, 'Roadworks') then n = n + 1 end
    end
    return n
end

-- ---- in towns ----

--- Roadworks in the streets `all` of the towns; world/furniture.lua calls it before it puts anything there: Free(x, z,
-- r, apart), OnWay(x, z, street) and Take(x, z) are its own.
function Roadworks.Streets(w, all, Free, OnWay, Take)
    Roadworks.streets = {}
    if not C.Enabled or (C.Town or 0) <= 0 then return 0 end
    local random, used, count = Random(w.seed * 5 + 31), {}, 0
    local left = C.Town * random(0.2, 0.8)
    for i, st in ipairs(all) do
        local k, l = st.k, st.line
        local e1, e2 = st.first or {}, st.last or {}
        local list = not st.closed and For(st.kind, used, random) or {}
        if list[1] then left = left - l.length end
        local a, b = (e1.start or 0) + ((e1.swell or 0) > 0 and 18 or 8), l.length - (e2.start or 0) - ((e2.swell or 0) > 0 and 18 or 8)
        local function At(m, aside) local x, z, h = Street.At(l, m) return x + math.cos(h) * aside, z - math.sin(h) * aside, h * DEG end
        --- Where it fits: no street comes out there, no hump, and straight.
        local function Fits(piece, s, q)
            local from, to = Reach(piece)
            local s1, s2 = q > 0 and s + from or s - to, q > 0 and s + to or s - from
            if s1 < a or s2 > b then return end
            for _, m in ipairs(st.mouths) do if s2 > m.from - (m.side == q and 4 or 1) and s1 < m.to + (m.side == q and 4 or 1) then return end end
            for _, h in ipairs(Street.Humps(st)) do if h > s1 - 2 and h < s2 + 2 then return end end
            for m = s1, s2, 4 do local _, _, h = At(m, 0) if Off(h) > C.Square then return end end
            local room = k.side[1].inner + k.side[-1].inner
            local blocks, shut = Roadworks.Blocks(piece, s, q, q * k.side[q].inner, At, random, Over(piece, room))
            if room - shut < Sizes.Free then return end
            for _, t in ipairs(blocks) do
                local x, z = t[2] + 0.5, t[3] + 0.5
                if not Free(x, z, 0.4, 0.5) or t[5] < 0 and OnWay(x, z, st) then return end
            end
            return blocks, s1, s2
        end
        for _, name in ipairs(left <= 0 and list or {}) do
            local piece, done = C.Pieces[name], false
            local first, begin = random() < 0.5 and -1 or 1, random()
            for n = 1, 2 do
                local q = n == 1 and first or -first
                if not k.side[q].parking and not done then
                    for step = 0, floor((b - a) / 3) do
                        local s = a + (begin * (b - a) + step * 3) % (b - a)
                        local blocks, s1, s2 = Fits(piece, s, q)
                        if blocks then
                            count = count + Put(w, blocks)
                            for _, t in ipairs(blocks) do Take(t[2], t[3]) end
                            for m = s1, s2, 0.8 do for out = 1.3, piece.wide or 3, 0.8 do local x, z = At(m, q * (k.side[q].inner - out)) Take(floor(x), floor(z)) end end
                            local x, z = At(s, 0)
                            Roadworks.streets[#Roadworks.streets + 1] = { street = i, at = s, way = q, x = x, z = z, from = s1,
                                to = s2, piece = name, strips = Strips(piece, s, q, q * k.side[q].inner, Over(piece, k.side[1].inner + k.side[-1].inner)) }
                            used[name], left, done = (used[name] or 0) + 1, left + C.Town, true
                            break
                        end
                    end
                end
            end
            if done then break end
        end
    end
    return count
end

-- ---- on the drawn roads ----

-- metres from the line to the edge of the asphalt that people drive on, at both sides; room: how wide it is, on a
-- highway up to the grass in its middle
local EDGES = { highway = { [1] = 13, [-1] = -13, room = 11 }, provincial = { [1] = 5.5, [-1] = -0.5, room = 6 } }

--- Roadworks on the drawn roads of a world, without w: the list for its file, each with its blocks; also for a test.
function Roadworks.Plan(file, crossings, seed)
    local out = {}
    if not C.Enabled or (C.Land or 0) <= 0 then return out end
    local random, used, lane = Random(seed * 7 + 53), {}, file.lane or 150
    local left = C.Land * random(0.2, 0.8)
    for index, r in ipairs(file.roads or {}) do
        local edges = EDGES[r.kind]
        local line, n = r.line, floor(#r.line / 3)
        if edges and n > 2 then
            local s = { 0 }
            for i = 2, n do s[i] = s[i - 1] + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
            local total = s[n]
            local function At(m, aside)
                local lo, hi = 2, n
                while lo < hi do local mid = floor((lo + hi) / 2) if s[mid] >= m then hi = mid else lo = mid + 1 end end
                local i, long = lo, max(1e-6, s[lo] - s[lo - 1])
                local dx, dz, t = (line[i * 3 - 2] - line[i * 3 - 5]) / long, (line[i * 3] - line[i * 3 - 3]) / long, m - s[i - 1]
                return line[i * 3 - 5] + dx * t + dz * aside, line[i * 3 - 3] + dz * t - dx * aside,
                    (math.atan2 or math.atan)(dx, dz) * DEG, line[i * 3 - 4] + (line[i * 3 - 1] - line[i * 3 - 4]) * t / long
            end
            -- not there: near its ends, an exit, a bridge or a level crossing
            local holes = {}
            local function Hole(a, b) holes[#holes + 1] = { a, b } end
            local function End(what) return what == 'town' and 160 or what and 90 or 40 end
            Hole(-1e9, End(r.first or r.begins)) Hole(total - End(r.last or r.ends), 1e9)
            for _, b in ipairs(r.bridges or {}) do Hole(b.from - 40, b.to + 40) end
            for _, e in ipairs(r.exits or {}) do Hole(min(e.at, e.at + e.way * lane) - 70, max(e.at, e.at + e.way * lane) + 70) end
            for _, c in ipairs(crossings or {}) do
                local q = type(c) == 'table' and c.road
                if type(q) == 'table' and #q >= 3 then for i = 1, n do if abs(line[i * 3 - 2] - q[1]) < 40
                        and abs(line[i * 3] - q[3]) < 40 then Hole(s[i] - 60, s[i] + 60) break end end end
            end
            table.sort(holes, function(p, q) return p[1] < q[1] end)
            local function Fits(piece, at, way)
                local from, to = Reach(piece)
                local a, b = way > 0 and at + from or at - to, way > 0 and at + to or at - from
                for _, h in ipairs(holes) do if b > h[1] and a < h[2] then return end end
                from, to = piece.square and piece.square[1] or from, piece.square and piece.square[2] or to
                for m = from, to, 3 do
                    local _, _, h, y = At(at + way * m, 0)
                    if Off(h) > C.Square or abs(y - floor(y + 0.5)) > C.Level then return end
                end
                return a, b
            end
            left = left - total
            local more = 0
            while left <= 0 and more < 4 do
                local made
                for _, name in ipairs(For(r.kind, used, random)) do
                    local piece, first, begin = C.Pieces[name], random() < 0.5 and -1 or 1, random()
                    for step = 0, floor(total / 5) do
                        local at = (begin * total + step * 5) % total
                        for n = 1, 2 do
                            local way = n == 1 and first or -first
                            local a, b = Fits(piece, at, way)
                            local over, blocks, shut = Over(piece, edges.room), nil, nil
                            if a and not made then blocks, shut = Roadworks.Blocks(piece, at, way, edges[way], At, random, over) end
                            if blocks and edges.room - shut >= Sizes.Free then
                                local x, z = At(at, 0)
                                made = { road = index, at = at, way = way, x = x, z = z, from = a, to = b, piece = name,
                                    strips = Strips(piece, at, way, edges[way], over), blocks = blocks }
                                out[#out + 1] = made
                                Hole(a - 800, b + 800)          -- the next one is not in sight
                                used[name] = (used[name] or 0) + 1
                            end
                        end
                        if made then break end
                    end
                    if made then break end
                end
                if not made then break end          -- the next road gets it
                left, more = left + C.Land, more + 1
            end
        end
    end
    return out
end

AddWorldStep('ground', function(w)
    if not C.Enabled then return end
    local ok, file = pcall(w.load, w, 'roads')
    local good, rails = pcall(w.load, w, 'railcrossings')
    local count, where = 0, {}
    Roadworks.roads = {}
    if ok and type(file) == 'table' then
        for _, o in ipairs(Roadworks.Plan(file, good and type(rails) == 'table' and rails.crossings or nil, w.seed)) do
            count = count + Put(w, o.blocks)
            o.blocks = nil
            Roadworks.roads[#Roadworks.roads + 1] = o
        end
    end
    for _, list in ipairs{ Roadworks.streets, Roadworks.roads } do for _,
        o in ipairs(list) do where[#where + 1] = ('%s at %d, %d'):format(o.piece, o.x, o.z) end end
    if #where > 0 then w:save('roadworks', { streets = Roadworks.streets, roads = Roadworks.roads }) end
    Own.Detail(('roadworks: %d in towns, %d on roads: %s'):format(#Roadworks.streets, #Roadworks.roads,
            table.concat(where, '; ')))
end)
