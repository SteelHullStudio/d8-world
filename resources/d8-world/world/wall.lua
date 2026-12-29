-- The wall round the middle of the capital (shared/city.lua: wall): shipping containers in a row, one or two high, with
-- a gate where the main streets go through, the other streets shut, and everything people dragged there to keep it that
-- way. The step 'towns' settles where it runs and keeps its ground free (world/streets.lua asks for that), the step
-- 'ground' builds it (world/furniture.lua asks for that), all of it blocks of the game; from afar server/wall.lua shows
-- it. Its plan goes along in the file of the streets: walls.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min, math.pi
local T = 150                       -- metres of a square
local NAMES, DX, DZ = { [0] = 'north', 'east', 'south', 'west' }, { [0] = 0, 1, 0, -1 }, { [0] = 1, 0, -1, 0 }

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end
local function Place(list, what) for i = 1, #(list or {}) do if list[i] == what then return i end end end

Wall = {}
--- The settings of it; nothing when there is to be none.
function Wall.Rules() local C = City.Rules() return C and C.wall or nil end

-- A side is a straight stretch of it. Everything along one is measured as you stand before the wall and look at it: i
-- metres to the right from where it begins, k metres in from its line (the line is where two squares of the town meet;
-- below 0 is outside), h metres up. d: the side of the squares it stands on (0 north, 1 east, 2 south, 3 west).
local function At(s, i, k) return s.x + s.uz * i + s.ux * k, s.z - s.ux * i + s.uz * k end
local function Frame(s) s.ux, s.uz = 0 - DX[s.d], 0 - DZ[s.d] return s end
Wall.At = At

local walls = {}                    -- of this world
--- All walls; with a list: those out of the file of the streets.
function Wall.All(list)
    if list then
        walls = list
        for _, wall in ipairs(walls) do for _, s in ipairs(wall.sides) do Frame(s) end end
    end
    return walls
end
--- What goes along in the file of the streets: only what cannot be worked out again.
function Wall.File()
    local out = {}
    for n, wall in ipairs(walls) do
        local sides = {}
        for i, s in ipairs(wall.sides) do
            local marks = {}
            for k, m in ipairs(s.marks) do marks[k] = { i = m.i, what = m.what, how = m.how, kind = m.kind, hand = m.hand } end
            sides[i] = { d = s.d, x = s.x, z = s.z, long = s.long, turn = s.turn, marks = marks }
        end
        out[n] = { y = wall.y, squares = wall.squares, sides = sides }
    end
    return out[1] and out or nil
end

-- ---- where it runs (the step 'towns') ----

--- The squares it goes round: those of the middle of such a town that lie side by side, the largest lot of them, with
-- what they enclose. One with a roundabout at the edge of them
--- stays outside: that is the place before a gate. Nothing when this town gets no wall.
local function Core(W, town, Square)
    if not Place(W.towns, town.type) then return end
    local function Beside(q, d) return Square(q.mx + DX[d] * T, q.mz + DZ[d] * T) end
    local inside = {}
    for _, q in ipairs(town.squares) do
        if Place(W.districts, q.district) then
            local stays = true
            for d = 0, 3 do
                local o = Beside(q, d)
                if q.on and q.on.kind == 'round' and not (o and Place(W.districts, o.district)) then stays = false end
            end
            inside[q] = stays or nil
        end
    end
    local list, again
    for _ = 1, 40 do
        local seen = {}
        list, again = {}, false
        for _, q in ipairs(town.squares) do if inside[q] and not seen[q] then
            local lot, i = { q }, 1
            seen[q] = true
            while lot[i] do
                for d = 0, 3 do
                    local o = Beside(lot[i], d)
                    if o and inside[o] and not seen[o] then seen[o] = true lot[#lot + 1] = o end
                end
                i = i + 1
            end
            if #lot > #list then list = lot end
        end end
        if #list < max(1, W.least or 1) then return end
        inside = {}
        for _, q in ipairs(list) do inside[q] = true end
        -- what lies within it: from where nobody gets out of the town but through it
        local open, queue, i = {}, {}, 1
        local function Go(q) if q and not inside[q] and not open[q] then open[q] = true queue[#queue + 1] = q end end
        for _, q in ipairs(town.squares) do for d = 0, 3 do if not Beside(q, d) then Go(q) end end end
        while queue[i] do for d = 0, 3 do Go(Beside(queue[i], d)) end i = i + 1 end
        for _, q in ipairs(town.squares) do if not inside[q] and not open[q] then inside[q], again = true, true end end
        -- two that touch at a corner only: it would go through that point twice
        for _, q in ipairs(list) do for d = 0, 3 do
            local e = (d + 1) % 4
            local o, a, b = Square(q.mx + (DX[d] + DX[e]) * T, q.mz + (DZ[d] + DZ[e]) * T), Beside(q, d), Beside(q, e)
            if not again and o and inside[o] and not (a and inside[a]) and not (b and inside[b]) then
                local far = (q.mx - town.x) ^ 2 + (q.mz - town.z) ^ 2 > (o.mx - town.x) ^ 2 + (o.mz - town.z) ^ 2
                inside[far and q or o], again = nil, true
            end
        end end
        if not again then break end
    end
    if again then return end
    return list, inside
end

--- Its sides, one after the other with the squares at your left as you walk along them, and how long all of it is.
-- turn: how it goes on after a side: 'out' round a corner of what is
--- inside, or 'in'.
local function Sides(list, inside, Square)
    local edges, sides, begins = {}, {}, {}
    for _, q in ipairs(list) do for d = 0, 3 do
        local o = Square(q.mx + DX[d] * T, q.mz + DZ[d] * T)
        if not (o and inside[o]) then
            local e = Frame{ d = d, long = T, marks = {} }
            local x, z = q.mx + DX[d] * T / 2, q.mz + DZ[d] * T / 2
            e.across, e.at = x * e.ux + z * e.uz, x * e.uz - z * e.ux - T / 2
            edges[#edges + 1] = e
        end
    end end
    table.sort(edges, function(a, b)
        if a.d ~= b.d then return a.d < b.d end
        if a.across ~= b.across then return a.across < b.across end
        return a.at < b.at
    end)
    for _, e in ipairs(edges) do
        local s = sides[#sides]
        if s and s.d == e.d and s.across == e.across and s.at + s.long == e.at then s.long = s.long + T else sides[#sides + 1] = e end
    end
    for _, s in ipairs(sides) do
        s.x, s.z = s.ux * s.across + s.uz * s.at, s.uz * s.across - s.ux * s.at
        begins[s.x * 65536 + s.z] = s
    end
    local ring, s, total = {}, sides[1], 0
    while s and #ring < #sides do
        ring[#ring + 1], s.from = s, total
        total = total + s.long
        local x, z = At(s, s.long, 0)
        local n = begins[x * 65536 + z]
        if not n then return end
        s.turn = n.ux == 0 - s.uz and n.uz == s.ux and 'out' or 'in'
        s.across, s.at = nil, nil
        if n == sides[1] then break end
        s = n
    end
    return #ring == #sides and ring or nil, total
end

--- The wall of a town, once its streets are drawn: where it runs, which streets get a gate and which are shut, and
-- where one can look out from it. edges: the ways between squares,
--- gates: the ways into the town (world/streets.lua). Nothing when it gets none.
function Wall.Plan(town, y, Square, edges, gates)
    local W = Wall.Rules()
    if not W then return end
    local list, inside = Core(W, town, Square)
    local sides, total
    if list then sides, total = Sides(list, inside, Square) end
    if not sides then return end
    local wall = { y = y, squares = {}, sides = sides, inside = inside, total = total }
    for n, q in ipairs(list) do wall.squares[2 * n - 1], wall.squares[2 * n] = q.x, q.z end

    -- where a street goes through it
    local ways = {}
    local function Cross(q, o, d, x, z, kind, through)
        for _, s in ipairs(sides) do
            local i = (x - s.x) * s.uz - (z - s.z) * s.ux
            if s.d == d and abs((x - s.x) * s.ux + (z - s.z) * s.uz) < 2 and i > 0 and i < s.long then
                local c = { side = s, i = floor(i + 0.5), s = s.from + i, q = q, o = o, kind = kind,
                    rank = Street.Kind(kind).rank, what = through and 'gate' or nil }
                ways[#ways + 1] = c
                return c
            end
        end
    end
    for _, e in ipairs(edges) do
        if not e.closed and (inside[e.a] or false) ~= (inside[e.b] or false) then
            if inside[e.a] then e.wall = Cross(e.a, e.b, e.d, e.x, e.z, e.kind, e.through) else e.wall = Cross(e.b, e.a, (e.d + 2) % 4, e.x, e.z, e.kind, e.through) end
        end
    end
    for _, q in ipairs(list) do for _, a in ipairs(q.arms or {}) do if a.gate then Cross(q, nil, a.d, a.x, a.z, a.kind, true) end end end

    local function Apart(a, b) local d = abs(a - b) return min(d, total - d) end
    --- The one that is furthest along the wall from all that have been settled; a better street counts for some metres more.
    local function Furthest()
        local best, most = nil, -1
        for _, c in ipairs(ways) do if not c.what then
            local far = total
            for _, o in ipairs(ways) do if o.what then far = min(far, Apart(c.s, o.s)) end end
            far = far + c.rank * 60
            if far > most then best, most = c, far end
        end end
        return best
    end
    local n = 0
    for _, c in ipairs(ways) do if c.what then n = n + 1 end end
    while n < (W.gates or 0) do
        local c = Furthest()
        if not c then break end
        c.what, n = 'gate', n + 1
    end
    -- nobody is shut in or out: where a part of the town can only be reached through a shut street, that one gets its
    -- gate after all
    for _ = 1, #ways do
        local seen, queue, i, best = {}, {}, 1, nil
        local function Go(q) if q and not seen[q] then seen[q] = true queue[#queue + 1] = q end end
        for _, g in ipairs(gates) do Go(g.q) end
        if not queue[1] then for _, c in ipairs(ways) do if c.what then Go(c.q) end end end
        while queue[i] do
            for _, e in ipairs(edges) do
                if not e.closed and (e.a == queue[i] or e.b == queue[i]) and not (e.wall and e.wall.what ~= 'gate') then Go(e.a == queue[i] and e.b or e.a) end
            end
            i = i + 1
        end
        for _, c in ipairs(ways) do
            if c.what ~= 'gate' and c.o and (seen[c.q] or false) ~= (seen[c.o] or false) and (not best or c.rank > best.rank) then best = c end
        end
        if not best then break end
        best.what = 'gate'
    end
    for q = 1, W.holes or 0 do
        local c = Furthest()
        if c then c.what, c.how = 'shut', q % 2 == 1 and 'doors' or 'hole' end
    end
    local bus = true
    for _, c in ipairs(ways) do if not c.what then c.what, c.how, bus = 'shut', bus and 'bus' or 'tall', not bus end end
    local random = Random(town.x * 13 + town.z * 7 + 5)
    for _, c in ipairs(ways) do c.hand = random() < 0.5 and -1 or 1 c.side.marks[#c.side.marks + 1] = c end

    -- places to look out from, as evenly along it as they go
    local looks, hows = {}, { 'outside', 'scaffold', 'inside' }
    for q = 1, W.lookouts or 0 do
        local best, most = nil, 45
        for _, s in ipairs(sides) do for i = 25, s.long - 25, 5 do
            local at, far, free = s.from + i, 1e9, true
            for _, c in ipairs(ways) do
                local d = Apart(at, c.s)
                if d < (c.what == 'gate' and 45 or 24) then free = false elseif c.what == 'gate' then far = min(far, d * 1.5) end
            end
            for _, o in ipairs(looks) do far = min(far, Apart(at, o.s)) end
            if free and far > most then best, most = { side = s, i = i, s = at }, far end
        end end
        if not best then break end
        best.what, best.how, best.hand = 'look', hows[(q - 1) % 3 + 1], 1
        looks[q] = best
        best.side.marks[#best.side.marks + 1] = best
    end
    for _, s in ipairs(sides) do table.sort(s.marks, function(a, b) return a.i < b.i end) end
    walls[#walls + 1] = wall
    return wall
end

--- Its ground is taken: no house comes there and no alley goes through. each(x, z): a place where nothing may come.
function Wall.Taken(wall, each)
    local W = Wall.Rules()
    local out, deep = W.room[1], W.room[2]
    for _, s in ipairs(wall.sides) do
        for i = -4, s.long + 4, 4 do each(At(s, i, -out)) each(At(s, i, 0)) each(At(s, i, deep)) end
        for _, m in ipairs(s.marks) do
            if m.what == 'gate' then
                for i = m.i - 36, m.i + 36, 8 do for k = -14, -7, 7 do each(At(s, i, k)) end end
                for i = m.i - 14, m.i + 14, 7 do for k = 6, 14, 8 do each(At(s, i, k)) end end
            elseif m.how == 'scaffold' then for i = m.i - 4, m.i + 4, 4 do each(At(s, i, -9)) end end
        end
    end
end

--- The posts that want a plot of 60 metres before a gate: { x, z, name }, the place it is to be near.
function Wall.Posts(wall)
    local W, C, out, n = Wall.Rules(), City.Rules(), {}, 0
    for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do
        if m.what == 'gate' then
            n = n + 1
            local name = (W.posts or {})[n]
            local x, z = At(s, m.i, -50)
            if name and not Place(C.never, name) then out[#out + 1] = { x = x, z = z, name = name } end
        end
    end end
    return out
end

--- What there is of it as parts of the game: they go into the squares they stand in.
function Wall.Parts(wall, Square)
    local W = Wall.Rules()
    --- One with its nearest left corner at i, k; turned so many quarters clockwise from looking out.
    local function Part(p, s, i, k, turn, up)
        if not p then return false end
        local wide, deep = p[2], p[3]
        if turn % 2 == 1 then wide, deep = deep, wide end
        local ax, az = At(s, i, k)
        local bx, bz = At(s, i + wide, k + deep)
        local x, z = min(ax, bx), min(az, bz)
        local q = Square((ax + bx) / 2, (az + bz) / 2)
        if not q or x < q.x or z < q.z or max(ax, bx) > q.x + T or max(az, bz) > q.z + T or #q.parts >= 90 then return false end
        q.parts[#q.parts + 1] = { name = p[1], x = x, z = z, up = up, front = NAMES[(s.d + turn) % 4] }
        return true
    end
    for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do
        if m.what == 'gate' then
            local tower, power = W.tower or nil, W.power or nil
            if tower then for side = -1, 1, 2 do Part(tower, s, side > 0 and m.i + 12 or m.i - 12 - tower[2], -4 - tower[3], 0, tower.up) end end
            if power then Part(power, s, m.hand < 0 and m.i + 25 or m.i - 25 - power[2], -13, 0, power.up) end
        elseif m.how == 'scaffold' then        -- the lower one of its two against the wall, with the open side to it
            if not W.scaffold or not Part(W.scaffold, s, m.i - floor(W.scaffold[3] / 2), -2 - W.scaffold[2], 3, W.scaffold.up) then m.how = 'outside' end
        end
    end end
end

-- ---- its ground (the step 'ground') ----

--- No wild plants and boulders there, trodden gravel before it and bare earth behind it, now wide and now narrow.
-- Before the streets get theirs, for they go over it.
function Wall.Ground(w)
    local W = Wall.Rules()
    if not W then return end
    for _, wall in ipairs(walls) do
        local random = Random(wall.sides[1].x * 3 + wall.sides[1].z + 11)
        for _, s in ipairs(wall.sides) do
            local function Line(i0, i1, k)
                local ax, az = At(s, i0, k)
                local bx, bz = At(s, i1, k)
                return { ax, wall.y, az, bx, wall.y, bz }
            end
            local out, deep = W.room[1], W.room[2]
            if w.clear then w:clear{ line = Line(-3, s.long + 3, (deep - out) / 2), width = out + deep, beside = 1 } end
            local strips = {}
            for _, side in ipairs{ -1, 1 } do
                local i, was = 0, random(2, side < 0 and out or deep)
                while i < s.long do
                    local long, now = min(s.long - i, floor(random(7, 19))), random(1.5, side < 0 and out or deep)
                    if s.long - i - long < 4 then long = s.long - i end
                    -- to the right of a line that runs along the wall is outside
                    strips[#strips + 1] = { surface = side < 0 and 'gravel' or 'dirt', x = -side * was / 2, width = was,
                        x2 = -side * now / 2, width2 = now, from = i, to = i + long }
                    i, was = i + long, now
                end
            end
            for _, m in ipairs(s.marks) do
                if m.what == 'gate' then
                    if w.clear then w:clear{ line = Line(m.i - 37, m.i + 37, -9), width = 14,
                            beside = 1 } w:clear{ line = Line(m.i - 14, m.i + 14, 9), width = 12, beside = 1 } end
                    strips[#strips + 1] = { surface = 'gravel', x = 7, width = 14, from = max(0, m.i - 36),
                        to = min(s.long, m.i + 36) }
                    strips[#strips + 1] = { surface = 'gravel', x = -6, width = 12, from = max(0, m.i - 12),
                        to = min(s.long, m.i + 12) }
                elseif m.how == 'scaffold' then strips[#strips + 1] = { surface = 'gravel', x = 5, width = 10, from = m.i - 5,
                    to = m.i + 5 } end
            end
            w:paint{ line = Line(0, s.long, 0), strips = strips }
        end
    end
end

-- ---- building it (the step 'ground') ----

-- Metres wide, high and deep, as it stands, of what the names in shared/city.lua (wall.blocks) stand for.
local SIZE = {
    side = { 3, 3, 1 }, text = { 3, 3, 1 }, cap = { 3, 3, 1 }, torn = { 3, 3, 1 }, shut = { 3, 3, 1 }, left = { 3, 3, 1 },
    right = { 3, 3, 1 }, behind = { 3, 3, 1 },
    patch = { 2, 3, 1 }, sliver = { 1, 3, 1 }, board = { 3, 2, 1 }, coil = { 3, 1, 1 }, concrete = { 3, 1, 1 },
    blinker = { 3, 2, 1 }, bus = { 3, 3, 9 }, light = { 1, 2, 1 },
    body = { 1, 1, 2 }, bodies = { 1, 1, 2 },
}
local ONE = { 1, 1, 1 }
local WIDE = { patch = 2, sliver = 1, board = 3, bus = 9, low = 9 }         -- of what closes a gap
local EXTRA = { 'board', 'low', 'board', 'bus' }                            -- the larger gaps, in turn
-- What lies before the wall and behind it: { which, metres to the right, metres away from it, metres up, quarters it is
-- turned, how likely }; with a * a thing of shared/streets.lua.
local BEFORE = {
    { { 'cube', 0, 2 }, { 'cube', 1, 2 }, { 'cube', 2, 2 }, { 'cube', 4, 1, 0, 0, 0.5 }, { 'tape', 0, 3 }, { 'tape', 1, 3 },
        { 'sign', 2, 3 } },
    { { 'coil', 0, 1 }, { 'coil', 3, 1 }, { 'coil', 1, 3, 0, 0, 0.5 } },
    { { 'concrete', 0, 2 }, { 'concrete', 4, 3 }, { 'tires', 3, 1, 0, 0, 0.6 } },
    { { 'tires', 0, 1 }, { 'tires', 1, 1 }, { 'tires', 0, 2 }, { 'tires', 3, 1, 0, 0, 0.6 }, { 'bag', 4, 2, 0, 1 },
        { 'bag', 5, 2 } },
    { { 'body', 0, 3 }, { 'body', 1, 3 }, { 'body', 2, 3, 0, 0, 0.7 }, { 'bodies', 4, 2 }, { 'body', 6, 3, 0, 0, 0.5 } },
    { { 'bag', 0, 3 }, { 'bag', 1, 3 }, { 'bag', 2, 3 }, { 'bag', 3, 3 }, { 'bag', 0, 2, 0, 1 }, { 'bag', 3, 2, 0, 1 },
        { 'light', 1, 1 }, { 'loot', 2, 1, 0, 0, 0.5 } },
    { { '*wreck', 0, 1 } },
    { { '*pallet', 0, 2 }, { '*pallet', 2, 1 }, { 'loot', 4, 1, 0, 0, 0.3 } },
}
local BEHIND = {
    { { 'barrel', 1, 2 }, { 'seat', 0, 1 }, { 'seat', 2, 1, 0, 1 }, { 'loot', 4, 1, 0, 0, 0.6 }, { 'bag', 3, 2 } },
    { { 'body', 0, 1 }, { 'body', 1, 1 }, { 'body', 2, 1, 0, 0, 0.7 }, { 'bodies', 4, 1 } },
    { { 'bag', 0, 2 }, { 'bag', 1, 2 }, { 'bag', 2, 2 }, { 'bag', 3, 2 }, { 'loot', 1, 1, 0, 0, 0.6 },
        { 'light', 3, 1, 0, 0, 0.6 } },
    { { 'tires', 0, 1 }, { 'tires', 1, 1 }, { 'tires', 0, 2, 0, 0, 0.6 }, { 'body', 3, 1 } },
    { { 'cube', 0, 1 }, { 'cube', 1, 1 }, { 'cube', 2, 1 }, { 'tape', 0, 2, 0, 2 }, { 'tape', 2, 2, 0, 2 },
        { 'sign', 1, 2, 0, 2 } },
    { { '*wreck', 0, 1 } },
    { { '*pallet', 0, 1 }, { '*pallet', 2, 1, 0, 0, 0.6 }, { 'loot', 1, 2, 0, 0, 0.5 } },
}

--- Builds all walls of the world. Set, Free, Take: as in world/furniture.lua, which calls this before it puts down
-- anything itself. all: the streets. Gives how many blocks.
function Wall.Build(w, all, Set, Free, Take)
    local W = Wall.Rules()
    if not W or not walls[1] then return 0 end
    local B, random = W.blocks, Random(w.seed * 11 + 31)
    -- flat: this Day8Core cannot lay a block on its back, so nothing gets a roof
    local cells, columns, lanes, count, missed, flat = {}, {}, {}, 0, {}, false
    local why                       -- what stood where the last block had no room: a 1 is the way of a train

    -- ---- one block ----

    local function Key(x, z, h) return (x + 8192) * 16777216 + (z + 8192) * 256 + h + 8 end
    local function Took(x, z) local c = x * 65536 + z if not columns[c] then columns[c] = true Take(x, z) end end
    --- A block with its own metre at i, k, h; t: quarters it is turned (0: it looks out); lies: the number the game has
    -- for how it lies. loose: metres it keeps from buildings, for
    --- what need not stand just there; it does not come on the lanes of a gate either. The game leaves out a block of
    -- which one metre is taken: so it is asked here, and false says that
    --- something stands there.
    local function Block(name, size, s, y, i, k, h, t, lies, lit, loose)
        if not name then return false end
        local wide, high, deep = size[1], size[2], size[3]
        local x0, z0 = -floor(wide / 2), -floor(deep / 2)
        if lies then high, deep, z0 = deep, high, 0 end
        local keys, n, xs, zs = {}, 0, {}, {}
        for a = x0, x0 + wide - 1 do for b = z0, z0 + deep - 1 do
            local ri, rk = a, b
            if t == 1 then ri, rk = b, -a elseif t == 2 then ri, rk = -a, -b elseif t == 3 then ri, rk = -b, a end
            local x, z = At(s, i + ri + 0.5, k + rk + 0.5)
            x, z = floor(x), floor(z)
            for up = h, h + high - 1 do
                n = n + 1
                keys[n] = Key(x, z, up)
                why = cells[keys[n]]
                if why then return false end
            end
            if loose and (not Free(x + 0.5, z + 0.5, loose, 0) or lanes[x * 65536 + z]) then return false end
            xs[#xs + 1], zs[#zs + 1] = x, z
        end end
        local x, z = At(s, i + 0.5, k + 0.5)
        local b = { name = name, x = floor(x), z = floor(z), y = y + h, yaw = (s.d * 90 + 180 + t * 90) % 360, turn = lies,
            lit = lit }
        if lies then
            -- a Day8Core from before 0.7.259 lays nothing down
            if flat or not pcall(w.block, w, b) then flat = true return false end
        else w:block(b) end
        for q = 1, n do cells[keys[q]] = true end
        for q = 1, #xs do Took(xs[q], zs[q]) end
        count = count + 1
        return true
    end
    local function Name(role, colour)
        local b = B[role]
        if type(b) == 'table' then b = b[floor(random() * #b) + 1] end
        return b and b:format(colour or 'White')
    end

    for number, wall in ipairs(walls) do
        local y, sides = wall.y, wall.sides
        --- What a word of the settings stands for, with its lowest metres at i, k, h. o = { colour, lies, lit, loose }.
        local function Put(role, s, i, k, h, t, o)
            local size = SIZE[role] or ONE
            local wide, deep = size[1], size[3]
            local x0, z0 = -floor(wide / 2), -floor(deep / 2)
            local x1, z1 = x0 + wide - 1, z0 + deep - 1
            t, o = t or 0, o or {}
            if o.lies then z0, z1 = 0, size[2] - 1 end
            if t == 0 then i, k = i - x0, k - z0 elseif t == 1 then i, k = i - z0, k + x1 elseif t == 2 then i, k = i + x1, k + z1 else i, k = i + z1, k - x0 end
            return Block(Name(role, o.colour), size, s, y, i, k, h or 0, t, o.lies, o.lit, o.loose)
        end
        local function Miss(what) if why ~= 1 then missed[what] = (missed[what] or 0) + 1 end end
        --- A vehicle with its middle at x, z that looks that way (radians), square to the world; false when it has no
        -- room. None of them takes more than 3 by 7 metres.
        local function Car(what, x, z, way)
            local q = floor(way / (pi / 2) + 0.5) % 4
            local a, b = q % 2 == 1 and 3 or 1, q % 2 == 1 and 1 or 3
            local x0, z0 = floor(x), floor(z)
            for cx = x0 - a, x0 + a do for cz = z0 - b, z0 + b do
                if cells[Key(cx, cz, 0)] or lanes[cx * 65536 + cz] or not Free(cx + 0.5, cz + 0.5, 0.3, 0) then return false end
            end end
            if not Set(what, x, z, q * pi / 2) then return false end
            for cx = x0 - a, x0 + a do for cz = z0 - b, z0 + b do
                for h = 0, 3 do cells[Key(cx, cz, h)] = true end
                Took(cx, cz)
            end end
            return true
        end

        -- ---- what stands along each side: containers, and what closes the gaps between them ----

        -- a railway: nothing of the wall stands in the way of a train, and where one goes through it there is an
        -- opening of its own
        local ok, rails = pcall(w.load, w, 'rails')
        rails = ok and type(rails) == 'table' and rails.lines or {}
        local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
        for _, s in ipairs(sides) do x0, z0, x1, z1 = min(x0, s.x - 50), min(z0, s.z - 50), max(x1, s.x + 50), max(z1, s.z + 50) end
        for _, l in ipairs(rails) do
            local p = l.places or {}
            for q = 1, #p - 6, 4 do
                local x, z, dx, dz = p[q], p[q + 2], p[q + 4] - p[q], p[q + 6] - p[q + 2]
                local long = sqrt(dx * dx + dz * dz)
                if x > x0 and x < x1 and z > z0 and z < z1 and long > 0 and long < 60 then
                    for on = 0, long, 0.5 do for a = -2.1, 2.1, 0.7 do
                        local cx, cz = floor(x + dx * on / long + dz / long * a), floor(z + dz * on / long - dx / long * a)
                        if not cells[Key(cx, cz, 0)] then for h = -1, 6 do cells[Key(cx, cz, h)] = 1 end end
                    end end
                end
            end
        end
        for _, s in ipairs(sides) do
            local lines = {}
            s.all = {}
            for _, l in ipairs(rails) do
                local p, was, i0 = l.places or {}, nil, nil
                for q = 1, #p - 2, 4 do
                    local dx, dz = p[q] - s.x, p[q + 2] - s.z
                    local i, k = dx * s.uz - dz * s.ux, dx * s.ux + dz * s.uz
                    if was and (was < 0) ~= (k < 0) then
                        local at = i0 + (i - i0) * was / (was - k)
                        -- nearer to a corner only what stands in its way is left out
                        if at > 25 and at < s.long - 25 then lines[#lines + 1] = at end
                    end
                    was, i0 = k, i
                end
            end
            table.sort(lines)
            for _, at in ipairs(lines) do
                local last = s.all[#s.all]
                if last and at - 4 < last.b + 18 then last.b = floor(at + 4.5) else
                    s.all[#s.all + 1] = { what = 'rail', i = floor(at + 0.5), a = floor(at - 3.5), b = floor(at + 4.5),
                        hand = 1 } end
            end
            for _, m in ipairs(s.marks) do
                local gate, half, room = m.what == 'gate', W.opening or 4, true
                local a, b = m.i - (gate and half or 6), m.i + (gate and half or 6)
                for _, r in ipairs(s.all) do
                    if r.what == 'rail' and a - 9 < r.b + 9 and b + 9 > r.a - 9 then
                        if gate then r.a, r.b = min(r.a, a), max(r.b, b) end          -- beside a gate: one opening for both
                        room = false
                    end
                end
                if room then s.all[#s.all + 1] = { what = m.what, how = m.how, i = m.i, kind = m.kind, hand = m.hand or 1,
                        a = gate and a or nil, b = gate and b or nil } end
            end
            table.sort(s.all, function(a, b) return a.i < b.i end)
        end

        local extra, colours, sum = 0, W.colours, 0
        for _, c in ipairs(colours) do sum = sum + c[2] end
        --- A colour that those beside it, under it and on top of it do not have, if there is one.
        local function Colour(s, a, b, layer)
            local best, least = colours[1][1], 1e9
            for _, c in ipairs(colours) do
                local cost = -(random() ^ (sum / c[2]))
                for _, o in ipairs(s.boxes) do if o.colour == c[1] and o.a <= b and o.b >= a and (o.layer == layer or o.a < b and o.b > a) then cost = cost + 1 end end
                if cost < least then best, least = c[1], cost end
            end
            return best
        end
        --- A container from a to b along a side: layer 0 on the ground, 1 on top of another; off: metres it stands further in.
        local function Box(s, layer, a, b, off, what, mark)
            local c = { a = a, b = b, layer = layer, off = off, what = what, mark = mark, front = {}, back = {},
                colour = Colour(s, a, b, layer) }
            local n = (b - a) / 3
            for q = 1, n do c.front[q], c.back[q] = 'side', 'side' end
            if random() < 0.35 then c.front[floor((n + 1) / 2)] = 'text' end
            if random() < 0.35 then c.back[floor((n + 1) / 2)] = 'text' end
            s.boxes[#s.boxes + 1] = c
            return c
        end
        local function Gap(s, a, b, what, mark) s.gaps[#s.gaps + 1] = { a = a, b = b, what = what, mark = mark } end
        --- So many times three metres of containers from a on, with some more on top of them.
        local function Run(s, a, n)
            local off = random() < (W.askew or 0) and (random() < 0.5 and -1 or 1) or 0
            -- beside one that people go through: its ends and its ceiling have to fit
            if s.straight[a] or s.straight[a + 3 * n] then off = 0 end
            local at = 0
            while at < n do
                local c = min(n - at, 2 + floor(random() * 3))
                if n - at - c == 1 then c = c == 2 and 3 or c - 1 end
                local box = Box(s, 0, a + 3 * at, a + 3 * (at + c), off)
                at = at + c
                if random() < 0.07 then         -- torn open, at one side only
                    local side = random() < 0.5 and 'front' or 'back'
                    box[side][1 + floor(random() * c)], box.torn = 'torn', side
                end
            end
            at = 0
            while at < n do
                local c = min(n - at, 2 + floor(random() * 3))
                if n - at - c == 1 then c = c == 2 and 3 or c - 1 end
                if c > 1 and random() < (W.high or 0) then Box(s, 1, a + 3 * at, a + 3 * (at + c), off) end
                at = at + c
            end
        end
        --- Everything between two things that have their place.
        local function Fill(s, a, b)
            local R = b - a
            if R < 1 then return end
            if R == 1 then Gap(s, a, b, 'sliver') return end
            -- so many gaps of two metres at least, or the rest is no whole number of containers
            local few = 2 * R % 3
            local many = few + 3 * max(0, floor((R / (W.gap or 30) - few) / 3 + 0.5))
            while many > few and (R - 2 * many) / 3 < 2 * (many + 1) do many = many - 3 end
            local units, between = floor((R - 2 * many) / 3 + 0.5), {}
            for q = 1, many do between[q] = 'patch' end
            for _ = 1, floor(units / 14 + random()) do      -- now and then a larger one
                local what = EXTRA[extra % #EXTRA + 1]
                local u = WIDE[what] / 3
                if units - u >= 2 * (#between + 2) then units, extra = units - u, extra + 1 table.insert(between, 1 + floor(random() * (#between + 1)), what) end
            end
            local left, at = units, a
            for q = 1, #between + 1 do
                local rest = #between + 1 - q
                local n = rest == 0 and left or floor(left / (rest + 1) * random(0.6, 1.4) + 0.5)
                n = max(min(n, left - 2 * rest), min(2, left))
                if left - n == 1 then n = left end
                if n > 0 then Run(s, at, n) at, left = at + 3 * n, left - n end
                local what = between[q]
                if what then Gap(s, at, at + WIDE[what], what) at = at + WIDE[what] end
            end
        end
        for n, s in ipairs(sides) do
            s.boxes, s.gaps, s.straight = {}, {}, {}
            for _, m in ipairs(s.all) do if m.how == 'doors' or m.how == 'hole' then s.straight[m.i - 5], s.straight[m.i + 4] = true, true end end
            local before = sides[n == 1 and #sides or n - 1]
            local from, to = before.turn == 'out' and 2 or -2, s.turn == 'out' and s.long + 1 or s.long - 3
            local at
            local function Two(a, b, what, mark) return Box(s, 0, a, b, 0, what, mark), Box(s, 1, a, b, 0, what, mark) end
            local function Up(a) if at then Fill(s, at, a) end end
            local low, top = Two(from, from + 9, 'corner')
            low.first, top.first, at = before.turn, before.turn, from + 9
            for _, m in ipairs(s.all) do
                if m.a then
                    Up(m.a - 9)
                    Two(m.a - 9, m.a, 'gate', m) Two(m.b, m.b + 9, 'gate', m)
                    Gap(s, m.a, m.b, 'open', m)
                    at = m.b + 9
                elseif m.how == 'bus' then
                    Up(m.i - 5)
                    Gap(s, m.i - 5, m.i + 4, 'bus', m)
                    at = m.i + 4
                elseif m.how == 'tall' then
                    Up(m.i - 6)
                    Two(m.i - 6, m.i + 6, 'tall', m)
                    at = m.i + 6
                else
                    Up(m.i - 5)
                    local c, up = Two(m.i - 5, m.i + 4, m.what == 'look' and 'look' or 'way', m)
                    if m.how == 'doors' then c.front[1], c.back[3], c.enter = 'right', 'right', true
                    elseif m.how == 'hole' then c.front[1], c.back[3], c.enter = 'torn', 'torn', true
                    elseif m.how == 'inside' then c.back[1] = 'left'
                    elseif m.how == 'outside' then c.front[1] = 'right' end
                    if m.how == 'inside' or m.how == 'outside' then c.climb, up.climb = true, true end
                    at = m.i + 4
                end
            end
            Up(to - 9)
            low, top = Two(to - 9, to, 'corner')
            low.last, top.last = s.turn, s.turn
            if s.turn == 'in' then Gap(s, s.long - 3, s.long - 1, 'notch') end
            local function Order(a, b) if a.layer ~= b.layer then return (a.layer or 0) < (b.layer or 0) end return a.a < b.a end
            table.sort(s.boxes, Order)
            table.sort(s.gaps, Order)
            -- a warning on some of those with another on top of them: their middle stands with its face a metre further
            -- in then, so there is a metre before it to hang one in
            for _, c in ipairs(s.boxes) do
                local mid = c.b - c.a >= 9 and c.layer == 0 and c.a + 3 * floor((c.b - c.a) / 6)
                if mid and c.what ~= 'corner' and c.what ~= 'way' and not c.climb and not c.torn and random() < (W.signs or 0) then
                    for _, o in ipairs(s.boxes) do if o.layer == 1 and o.off == c.off and o.a <= mid and o.b >= mid + 3 then c.sign = mid end end
                end
            end
        end
        --- The container on a side that covers it there, one further up, all of it.
        local function Above(s, c, a)
            for _, o in ipairs(s.boxes) do if o.layer == c.layer + 1 and o.off == c.off and o.a <= a and o.b >= a + 3 then return o end end
        end
        --- What stands on the ground beside a gap, at its left and its right; and whether another gap begins right
        -- where it ends: then it has to be shut at both sides, or one walks from
        --- the one into the other.
        local function Beside(s, g)
            local left, right, next
            local function Look(c)
                if c.b <= g.a and (not left or c.b > left.b) then left = c end
                if c.a >= g.b and (not right or c.a < right.a) then right = c end
            end
            for _, c in ipairs(s.boxes) do if c.layer == 0 then Look(c) end end
            for _, o in ipairs(s.gaps) do
                if o.what == 'bus' or o.what == 'low' then o.off = 0 Look(o) end
                if o ~= g and (o.b == g.a or o.a == g.b) then next = true end
            end
            return left or right, right or left, next
        end

        -- ---- the walls of the containers: first all fronts and backs, then what closes the gaps, then their ends and
        -- their roofs, those on the ground first, as each leaves room for the next ----

        for _, s in ipairs(sides) do for _, c in ipairs(s.boxes) do
            local h, colour = 3 * c.layer, { colour = c.colour }
            for q = 1, #c.front do
                local a = c.a + 3 * (q - 1)
                if a == c.sign then
                    if Put('side', s, a, -1 + c.off, h, 2, colour) then Put('sign', s, a + 1, -2 + c.off, h + 1, 0) else Miss('front') end
                elseif not Put(c.front[q], s, a, -2 + c.off, h, 0, colour) then Miss('front') end
                if c.last == 'out' and q == #c.front then -- the next side begins there, with its end against this one
                elseif not Put(c.back[q], s, a, 2 + c.off, h, 2, colour) and not Put('side', s, a, 1 + c.off, h, 0, colour) then Miss('back') end
            end
        end end
        for _, s in ipairs(sides) do for _, g in ipairs(s.gaps) do
            local l, r, tight = Beside(s, g)
            -- its front no further out than either of those beside it, its back no further in
            local front, back = -2 + max(l.off, r.off), 2 + min(l.off, r.off)
            local function Niche(k)             -- what lies in it, at the open side
                local what = floor(random() * 5)
                if what == 0 then Put('tires', s, g.a, k) Put('tires', s, g.b - 1, k) elseif what == 1 then
                    Put('body', s, g.a, k) elseif what == 2 then Put('bag', s, g.a, k) Put('bag', s, g.b - 1, k)
                elseif what == 3 then Put('loot', s, g.a, k) end
            end
            if g.what == 'patch' then
                local which = tight and 0.5 or random()
                local done = true
                if which < 0.7 then done = Put('patch', s, g.a, front, 0, 0) end
                if which >= 0.4 then done = Put('patch', s, g.a, back, 0, 2) and done end
                if not done then Miss('gap') end
                if which < 0.4 then Niche(0) elseif which >= 0.7 then Niche(-1) end
                -- one more on top of it
                if random() < 0.5 then if which < 0.7 then Put('patch', s, g.a, front, 3, 0) else Put('patch', s, g.a, back, 3, 2) end end
            elseif g.what == 'sliver' then
                if not Put('sliver', s, g.a, front, 0, 0) or not Put('sliver', s, g.a, back, 0, 2) then Miss('gap') end
            elseif g.what == 'board' then
                if not Put('behind', s, g.a, back, 0, 2) then Miss('gap') end
                Put('board', s, g.a, front, 0, 0) Put('coil', s, g.a, front, 2, 0)
            elseif g.what == 'bus' then
                if not Put('bus', s, g.a, -1, 0, random() < 0.5 and 1 or 3) then Miss('gap') end
            elseif g.what == 'low' then
                for q = 0, 6, 3 do if not Put('concrete', s, g.a + q, 0, 0, 0) then Miss('gap') end end
                for i = g.a, g.b - 1 do for h = 1, 2 do if not Put('fence', s, i, 0, h, 0) then Miss('gap') end end Put('top', s, i, 0, 3, 0) end
                Put('coil', s, g.a, -2) Put('coil', s, g.a + 5, -2)
            elseif g.what == 'notch' then
                for h = 0, 3, 3 do if not Put('patch', s, g.a, 2, h, 2) then Miss('gap') end end
                Niche(-1)
            end
        end end
        local tops = {}                 -- what one can stand on: side, a, metres up, how far in
        for layer = 0, 1 do
        for _, s in ipairs(sides) do for q, c in ipairs(s.boxes) do if c.layer == layer then
            local h, colour, p, n = 3 * c.layer, { colour = c.colour }, s.boxes[q - 1], s.boxes[q + 1]
            if p and p.layer ~= c.layer then p = nil end
            if n and n.layer ~= c.layer then n = nil end
            --- The end at one side of it: outside it if there is room, for that is how it looks best, else within (one
            -- on top without a roof has nothing to hold it but its own front).
            local function End(right, role)
                local at, t = right and c.b or c.a - 1, right and 3 or 1
                local function Out() return Put(role, s, at, -1 + c.off, h, t, colour) end
                local function In() return Put('side', s, right and c.b - 1 or c.a, -1 + c.off, h, right and 1 or 3, colour) end
                if flat and layer > 0 then Out, In = In, Out end
                if not Out() and not In() and not (flat and layer > 0) then Miss('end') end
            end
            local doors = random() < 0.5
            if c.first == 'out' then End(false, 'side')
            elseif not (p and p.b == c.a) then End(false, doors and 'shut' or 'cap')
            elseif p.off ~= c.off then End(false, 'side') end            -- else that one has it already
            End(true, n and n.a == c.b and 'side' or doors and 'cap' or 'shut')
        end end end
        for _, s in ipairs(sides) do for _, c in ipairs(s.boxes) do if c.layer == layer then
            local h = 3 * c.layer + 2
            for a = c.a, c.b - 3, 3 do
                local above = Above(s, c, a)
                if c.climb and (above or a == c.b - 3) then
                    -- the hatch over the ladder: plates in the upper edge of the container, held by its walls
                    if not above then
                        for i = a, a + 2 do for k = -1, 1 do if i ~= a + 1 or k ~= 1 then
                            if not Put('plate', s, i, k, h, 0, { lies = 4 }) and not flat then Put('plate', s, i, k, h + 1) end
                        end end end
                    end
                elseif not above or c.enter then
                    if Put('side', s, a, -1 + c.off, h, 0, { colour = c.colour, lies = 8 }) then
                        if not above then tops[#tops + 1] = { s = s, a = a, h = h + 1, off = c.off, c = c } end
                    elseif not flat and not Put('side', s, a, -1 + c.off, h + 1, 0, { colour = c.colour, lies = 10 }) and not flat then Miss('roof') end
                end
            end
        end end end
        end

        -- ---- the gates ----

        --- The street that comes to a place of the wall: a function that gives the place so many metres in from the
        -- wall along it (below 0: outside), so many to the right as you come
        --- in, and the way in there.
        local function Road(s, m)
            local x0, z0 = At(s, m.i, 0)
            local roads = {}
            for _, st in ipairs(all) do
                local l, best, far = st.line, nil, 3
                local i, apart = 1, Street.Apart(l)
                while i <= l.n do
                    local dx, dz = abs(l.x[i] - x0), abs(l.z[i] - z0)
                    if dx + dz < far then best, far = l.s[i], dx + dz end
                    i = i + max(1, floor((max(dx, dz) - 3) / apart))        -- so many metres of it are too far away as well
                end
                for way = -1, best and 1 or -2, 2 do
                    local on = best + way * 9
                    if on > 0 and on < l.length then
                        local x, z = Street.At(l, on)
                        local k = (x - s.x) * s.ux + (z - s.z) * s.uz
                        if abs(k) > 4 then roads[k > 0] = { l = l, s = best, way = way } end
                    end
                end
            end
            return function(deep, aside)
                local r = roads[deep >= 0]
                if not r then
                    local x, z = At(s, m.i + aside, deep)
                    return x, z, math.atan2(s.ux, s.uz)
                end
                local x, z, h = Street.At(r.l, max(0, min(r.l.length, r.s + r.way * abs(deep))))
                if (r.way > 0) ~= (deep >= 0) then h = h + pi end
                return x + cos(h) * aside, z - sin(h) * aside, h
            end
        end
        local LOOSE, LIT = { loose = 0.3 }, { loose = 0.3, lit = true }
        local function Gate(s, m)
            local g, on = m.i, Road(s, m)
            -- who drives has to go left and right before it, but four metres stay free all the way, and behind it as
            -- well: a truck gets through, and nobody was at work on the road there
            for q, k in ipairs{ -10, -20, -30 } do Put('concrete', s, q % 2 == 1 and m.a or m.b - 3, k, 0, 0, LOOSE) end
            for deep = -42, 46, 0.5 do for aside = -1.6, 1.6, 0.8 do
                local x, z = on(deep, aside)
                x, z = floor(x), floor(z)
                lanes[x * 65536 + z] = true
                Took(x, z)
            end end
            if m.b - m.a <= 11 and not flat then        -- a container across it, with lights on it
                local long = 3 * math.ceil((m.b - m.a + 2) / 3)
                local a = m.a - floor((long - (m.b - m.a)) / 2)
                local colour = { colour = Colour(s, a, a + long, 2) }
                for i = a, a + long - 3, 3 do
                    if not Put(i == a + 3 and 'text' or 'side', s, i, -2, 6, 0, colour) or not Put('side', s, i, 2, 6, 2, colour) then Miss('front') end
                    Put('side', s, i, -1, 8, 0, { colour = colour.colour, lies = 8 })
                end
                if not Put('cap', s, a - 1, -1, 6, 1, colour) or not Put('shut', s, a + long, -1, 6, 3, colour) then Miss('end') end
                for i = m.a, m.b - 1, 3 do Put('side', s, i, -1, 6, 0, { colour = colour.colour, lies = 10 }) end
                for i = a + 1, a + long - 2, max(1, floor((long - 3) / 2)) do Put('lamp', s, i, -1, 9, 2, { lit = true }) end
                Put('lamp', s, g, 1, 9, 0, { lit = true })
                m.over = { a, a + long, colour.colour }
            end
            -- before it: barriers with a lamp, and cubes of concrete over the pavements
            local kind = Street.Kind(m.kind)
            local edge = max(9, floor(max(-kind.left, kind.right) + 0.5))
            for side = -1, 1, 2 do
                -- from so many metres beside the middle of the lanes on
                local function I(from, wide) return side > 0 and g + from or g - from - wide end
                Put('blinker', s, I(5, 3), -33, 0, 0, LOOSE)
                for j = 5, edge - 1 do
                    if Put('cube', s, I(j, 1), -6, 0, 0, LOOSE) then
                        if j == 5 or random() < 0.2 then Put('sign', s, I(j, 1), -7, 0, 0, LOOSE) elseif random() < 0.6 then Put('tape', s, I(j, 1), -7, 0, 0, LOOSE) end
                    end
                end
                Put('light', s, I(5, 1), -4, 0, 0, LIT)
                Put('coil', s, I(7, 3), -4, 0, 0, LOOSE)
                -- inside: sandbags against what is in there, and who kept watch
                for j = 5, 9 do if random() < 0.85 then Put('bag', s, I(j, 1), 10, 0, 0, LOOSE) end end
                Put('bag', s, I(9, 1), 9, 0, 1, LOOSE)
                Put('barrel', s, I(7, 1), 6, 0, 0, LOOSE)
                Put('seat', s, I(6, 1), 5, 0, 1, LOOSE) Put('seat', s, I(8, 1), 5, 0, 3, LOOSE)
                Put('loot', s, I(9, 1), 7, 0, 0, LOOSE)
                Put('body', s, I(11, 1), 8, 0, 0, LOOSE) Put('body', s, I(12, 1), 8, 0, 0, LOOSE)
                Put(random() < 0.5 and 'bodies' or 'body', s, I(11, 1), 5, 0, 0, LOOSE)
            end
            -- a tent of the medics at one side, with what they could not help; at the other an open container beside
            -- the generator
            local side = m.hand or 1
            local function I(from, wide) return side > 0 and g + from or g - from - wide end
            if W.tent then
                local i0, k0, room = I(25, 9), -13, true
                for i = i0, i0 + 8 do for k = k0, k0 + 7 do
                    local x, z = At(s, i + 0.5, k + 0.5)
                    if cells[Key(floor(x), floor(z), 0)] or not Free(floor(x) + 0.5, floor(z) + 0.5, 0.3, 0) then room = false end
                end end
                if room then
                    for _, t in ipairs(W.tent) do if not Block(t[1], { t[6], t[7], t[8] }, s, y, i0 + t[2], k0 + t[4], t[3], t[5]) then Miss('tent') end end
                    for _, t in ipairs{ { 'light', 6, 5, LIT }, { 'loot', 2, 2 }, { 'loot', 6, 2 }, { 'body', 2, 4 },
                        { 'body', 3, 4 } } do Put(t[1], s, i0 + t[2], k0 + t[3], 0, 0, t[4] or LOOSE) end
                end
                for i = i0, i0 + 8 do if random() < 0.75 then Put(random() < 0.2 and 'bodies' or 'body', s, i, -5, 0, 0, LOOSE) end end
            end
            side = -side
            local a, k0, colour = I(33, 3), -13, { colour = Colour(s, -99, -99, 0), loose = 0.3 }
            local under = { colour = colour.colour, lies = 8 }
            if Put('right', s, a, k0 - 1, 0, 0, colour) then
                Put('cap', s, a, k0 + 6, 0, 2, colour)
                for k = k0, k0 + 3, 3 do Put('side', s, a - 1, k, 0, 1, colour) Put('side', s, a + 3, k, 0, 3, colour) Put('side', s, a, k, 2, 0, under) end
                Put('loot', s, a, k0 + 4) Put('loot', s, a + 2, k0 + 5) Put('body', s, a, k0 + 1)
            end
            -- inside: who tried to get out, left and right of the way
            local turn = m.hand or 1
            for q, what in ipairs{ kind.rank > 1 and 'police' or 'wreck', 'wreck', kind.rank > 2 and 'army' or 'wreck', 'wreck' } do
                local askew = random() < 0.3 and pi / 2 or random() < 0.5 and pi or 0
                for aside = 2.5, 6, 0.5 do      -- as near to the middle of the street as the lanes leave it
                    local x, z, h = on(5 + 8 * q, turn * aside)
                    if Car(what, x, z, h + askew) then break end
                end
                turn = -turn
            end
        end

        -- ---- the streets that are shut, and the places to look out from ----

        local function Shut(s, m)
            local g, on, kind = m.i, Road(s, m), Street.Kind(m.kind)
            local open = m.how == 'doors' or m.how == 'hole'
            for _, i in ipairs{ -5, -1, 3 } do Put('concrete', s, g + i, -8, 0, 0, LOOSE) end
            Put('blinker', s, g - 4, -11, 0, 0, LOOSE) Put('blinker', s, g + 1, -11, 0, 0, LOOSE)
            for _, i in ipairs{ -8, 7 } do if Put('cube', s, g + i, -8, 0, 0, LOOSE) then Put('sign', s, g + i, -9, 0, 0, LOOSE) end end
            if not open then Put('coil', s, g - 4, -5, 0, 0, LOOSE) Put('coil', s, g + 1, -5, 0, 0, LOOSE) end
            Put('bodies', s, g + 5, -6, 0, 0, LOOSE) Put('body', s, g + 6, -6, 0, 0, LOOSE)
            local turn = m.hand or 1
            for q, deep in ipairs{ -16, -24, 9, 17, 26 } do
                local what = q == 1 and m.how == 'tall' and 'army' or q == 3 and kind.rank > 1 and 'police' or 'wreck'
                if q ~= 3 or not open then
                    local x, z, h = on(deep, turn * random(1.2, 2.4))
                    Car(what, x, z, h + (random() < 0.4 and pi / 2 or random() < 0.5 and pi or 0))
                end
                turn = -turn
            end
            for _, i in ipairs{ -6, -4, 3, 5 } do if random() < 0.7 then
                    Put(random() < 0.3 and 'bodies' or 'body', s, g + i, 4 + floor(random() * 3), 0, 0, LOOSE) end end
            Put('barrel', s, g + 7, 5, 0, 0, LOOSE)
            if open then        -- in the dark of the container
                Put('body', s, g - 1, -1) Put('body', s, g, -1) Put('loot', s, g + 1, -1) Put('loot', s, g - 5, 1)
            end
        end
        local function Look(s, m)
            local a = m.i - 5
            if m.how == 'scaffold' then
                for i = m.i - 1, m.i + 1 do Put('plate', s, i, -2, 6, 0) end
            else for h = 0, 6 do if not Put('ladder', s, a + 7, 1, h, 2) then Miss('ladder') end end end
            if flat then return end
            for i = a, a + 8 do if m.how ~= 'scaffold' and i < a + 6 or m.how == 'scaffold' and abs(i - m.i) > 1 then Put('bag', s, i, -1, 6, 0) end end
            Put('light', s, a, 1, 6, 0, { lit = true })
            Put('seat', s, a + 2, 0, 6, 2) Put('loot', s, a + 4, 1, 6, 0)
        end
        for _, s in ipairs(sides) do for _, m in ipairs(s.all) do
            if m.what == 'gate' then Gate(s, m) elseif m.what == 'shut' then Shut(s, m) elseif m.what == 'look' then Look(s, m) end
        end end

        -- ---- on top of it, before it and behind it ----

        local last, wire = nil, nil
        for _, t in ipairs(tops) do
            if t.c ~= last then last, wire = t.c, random() end
            if t.c.what ~= 'look' and wire < (W.wire or 0) then Put('coil', t.s, t.a, -1 + t.off, t.h, 0)
            elseif t.c.what ~= 'look' and wire < (W.wire or 0) + 0.2 then
                local r = random()
                if r < 0.3 then for i = 0, 2 do Put('bag', t.s, t.a + i, -1 + t.off, t.h, 0) end
                elseif r < 0.5 then Put('tires', t.s, t.a + 1, t.off, t.h) elseif r < 0.6 then
                Put('loot', t.s, t.a + 1, t.off, t.h) elseif r < 0.7 then Put('seat', t.s, t.a, t.off, t.h, 2) end
            end
        end
        for _, s in ipairs(sides) do for _, side in ipairs{ -1, 1 } do
            local list, was = side < 0 and BEFORE or BEHIND, 0
            local every = side < 0 and W.before or W.behind
            local at = every and random(6, 6 + every) or 1e9
            while at < s.long - 8 do
                local i, free = floor(at), true
                for _, m in ipairs(s.all) do
                    local room = m.what == 'gate' and (side < 0 and 38 or 16) or m.what == 'rail' and 8 or m.what == 'look' and 6 or 10
                    if i + 7 > m.i - room and i < m.i + room then free = false end
                end
                if free then
                    local n = 1 + floor(random() * #list)
                    if n == was then n = n % #list + 1 end
                    was = n
                    for _, t in ipairs(list[n]) do if not t[6] or random() < t[6] then
                        local k = side < 0 and -3 - t[3] or 3 + t[3]
                        if t[1] == '*wreck' then
                            local x, z = At(s, i + 3.5, side < 0 and -4.5 or 5.5)
                            Car('wreck', x, z, math.atan2(s.uz, -s.ux) + (random() < 0.5 and pi or 0))
                        elseif t[1]:sub(1, 1) == '*' then
                            local x, z = At(s, i + t[2] + 0.5, k + 0.5)
                            if not cells[Key(floor(x), floor(z), 0)] and Free(x, z, 0.3, 0)
                                and Set(t[1]:sub(2), x, z, floor(random() * 4) * pi / 2) then cells[Key(floor(x), floor(z), 0)] = true Took(floor(x), floor(z)) end
                        else Put(t[1], s, i + t[2], k, t[4] or 0, t[5] or 0, t[1] == 'light' and LIT or LOOSE) end
                    end end
                end
                at = at + every * random(0.7, 1.3) + 4
            end
        end end

        -- ---- how it looks from afar (server/wall.lua), and nothing with a crown against it ----

        local index, names, lines = {}, {}, {}
        local function Index(colour) if not index[colour] then names[#names + 1] = colour index[colour] = #names end return index[colour] end
        for n, s in ipairs(sides) do
            local b = {}
            local function Add(a, e, k, high, h, colour) local c = #b b[c + 1], b[c + 2], b[c + 3], b[c + 4], b[c + 5], b[c + 6] = a, e, k, h, high, Index(colour) end
            for _, c in ipairs(s.boxes) do Add(c.a, c.b, -1 + c.off, 3, 3 * c.layer, c.colour) end
            for _, g in ipairs(s.gaps) do if g.what == 'patch' or g.what == 'board' or g.what == 'sliver'
                or g.what == 'notch' then Add(g.a, g.b, -1, 3, 0, 'other') end end
            for _, m in ipairs(s.all) do if m.over then Add(m.over[1], m.over[2], -1, 3, 6, m.over[3]) end end
            lines[n] = { x = s.x, z = s.z, d = s.d, long = s.long, boxes = b }
            for _, m in ipairs(s.all) do if m.what ~= 'look' then for i = m.i - 12, m.i + 12,
                    2 do for _, k in ipairs{ -4, 4 } do local x, z = At(s, i + 0.5, k + 0.5) Took(floor(x),
                                floor(z)) end end end end
        end
        w:save(number == 1 and 'wall' or 'wall' .. number, { version = 1, y = y, colours = names, lines = lines })
        local gates, shut, looks, high = 0, 0, 0, 0
        for _, s in ipairs(sides) do
            for _, m in ipairs(s.all) do if m.what == 'gate' then gates = gates + 1 elseif m.what == 'shut' then
                    shut = shut + 1 elseif m.what == 'look' then looks = looks + 1 end end
            for _, c in ipairs(s.boxes) do if c.layer == 1 then high = high + c.b - c.a end end
            s.all, s.boxes, s.gaps, s.straight = nil, nil, nil, nil
        end
        local long = 0
        for _, s in ipairs(sides) do long = long + s.long end
        print(('capital: a wall of %d m round its middle, with %d gates and %d places to look out from'):format(long, gates, looks))
        Own.Detail(('wall: round %d squares, %d m of it two high; %d streets shut; %d blocks'):format(#wall.squares / 2, high, shut, count))
        for what, n in pairs(missed) do Own.Detail(('wall: %d times no room for %s'):format(n, what)) end
    end
    return count
end
