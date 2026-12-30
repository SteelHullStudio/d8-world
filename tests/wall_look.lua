-- What tests/wall_test.lua asks of a wall round the middle of a city, for the made-up cities there and for the one of a real world alike:
-- local L = dofile('tests/wall_look.lua')(tests) gives Metres(block, each) (the metres a block takes) and Look(name, out, squares, said) (every check, faults go to Bad and counts to all).
-- out: { blocks, plots, parts, streets, files = { streets, wall } } as tests/towns.lua gives it; squares: those of the town; said: what the scripts printed.
return function(HERE)
local ffi = require('ffi')
local abs, floor, ceil, max, min, sqrt, pi = math.abs, math.floor, math.ceil, math.max, math.min, math.sqrt, math.pi
local BLOCKS = dofile(HERE .. '/block_sizes.lua')
local T = 150

--- The metres a block takes: the same rule as the game's.
local function Metres(b, each)
    local s = BLOCKS[b.name] or error('no size of ' .. b.name)
    local t = floor((b.yaw or 0) / 90 + 0.5) % 4
    local x0, x1, z0, z1, high = s[1], s[2], s[3], s[4], s[5]
    if b.turn and b.turn ~= 4 then assert(b.turn == 8 or b.turn == 10) assert(z0 == 0 and z1 == 0) z1, high = high - 1, 1 end
    for a = x0, x1 do for c = z0, z1 do
        local x, z = a, c
        if t == 1 then x, z = c, -a elseif t == 2 then x, z = -a, -c elseif t == 3 then x, z = -c, a end
        each(b.x + x, b.z + z, high)
    end end
end

-- What stops somebody on foot, in metres from the south-west corner of the block's own metre: { from, to, near, far } each. Measured from the game's own models.
local STOPS = {
    { '^shippingContainerDoorRightOpen', { -1, 0.5, 0.92, 1 }, { 1.9, 2, 0.92, 1 } },
    { '^shippingContainerDoorLeftOpen', { -1, -0.9, 0.92, 1 }, { 0.5, 2, 0.92, 1 } },
    { '^shippingContainerSideHole', { -1, -0.5, 0.92, 1 }, { 1.1, 2, 0.92, 1 }, hole = true },
    { '^shippingContainer', { -1, 2, 0.92, 1 } },
    { '^banditWallCorrugated2x3', { -1, 1, 0.95, 1.05 } }, { '^banditWallCorrugated1x3', { 0, 1, 0.95, 1.05 } }, { '^banditWall', { -1, 2, 0.95, 1.05 } },
    { '^chainlinkFence', { 0, 1, 0, 0.06 }, up = 1 }, { '^cntBusCity', { -0.94, 1.94, -3.61, 4.67 } }, { '^barrierConcrete', { -0.94, 1.94, 0.19, 0.81 } },
}
local STEP = 0.25
--- A map in squares of 25 cm on which one can walk: Box(x0, z0, x1, z1) shuts what lies within `wide` metres of it, Walk(places) gives a function that tells where one gets from there.
local function Map(x0, z0, x1, z1, wide)
    local nx, nz = ceil((x1 - x0) / STEP), ceil((z1 - z0) / STEP)
    local shut = ffi.new('uint8_t[?]', nx * nz)
    local m = {}
    function m.Box(a0, b0, a1, b1)
        for i = max(0, ceil((a0 - wide - x0) / STEP - 0.5)), min(nx - 1, floor((a1 + wide - x0) / STEP - 0.5)) do
            for j = max(0, ceil((b0 - wide - z0) / STEP - 0.5)), min(nz - 1, floor((b1 + wide - z0) / STEP - 0.5)) do shut[i * nz + j] = 1 end
        end
    end
    function m.Block(b, y, kind)
        for _, s in ipairs(STOPS) do if b.name:find(s[1]) then
            if b.turn or b.y ~= y + (s.up or 0) then return end
            local t = floor(b.yaw / 90 + 0.5) % 4
            for q = 2, #s do
                local xa, xb, za, zb = s[q][1] - 0.5, s[q][2] - 0.5, s[q][3] - 0.5, s[q][4] - 0.5
                if t == 1 then xa, xb, za, zb = za, zb, -xb, -xa elseif t == 2 then xa, xb, za, zb = -xb, -xa, -zb, -za elseif t == 3 then xa, xb, za, zb = -zb, -za, xa, xb end
                m.Box(b.x + 0.5 + xa, b.z + 0.5 + za, b.x + 0.5 + xb, b.z + 0.5 + zb)
            end
            if s.hole and kind == 'shut' then m.Block({ name = 'shippingContainerSide', x = b.x, y = b.y, z = b.z, yaw = b.yaw }, y) end
            return
        end end
    end
    function m.At(x, z) local i, j = floor((x - x0) / STEP), floor((z - z0) / STEP) return i >= 0 and j >= 0 and i < nx and j < nz and i * nz + j or nil end
    function m.Free(x, z) local k = m.At(x, z) return k and shut[k] == 0 end
    function m.Walk(places)
        local seen, queue, head, tail = ffi.new('uint8_t[?]', nx * nz), ffi.new('int32_t[?]', nx * nz + 1), 0, 0
        local function Go(k) if shut[k] == 0 and seen[k] == 0 then seen[k] = 1 queue[tail] = k tail = tail + 1 end end
        for _, p in ipairs(places) do local k = m.At(p[1], p[2]) if k then Go(k) end end
        while head < tail do
            local k = queue[head]
            head = head + 1
            local j = k % nz
            if j > 0 then Go(k - 1) end
            if j < nz - 1 then Go(k + 1) end
            if k >= nz then Go(k - nz) end
            if k < (nx - 1) * nz then Go(k + nz) end
        end
        return function(x, z) local k = m.At(x, z) return k and seen[k] == 1 end
    end
    return m
end

local bad = {}
local function Bad(why) bad[#bad + 1] = why end
local all = { gate = 0, shut = 0, look = 0, doors = 0, hole = 0, bus = 0, tall = 0, inside = 0, outside = 0, scaffold = 0, long = 0, blocks = 0, turned = 0, parts = 0, posts = 0, missed = 0, most = 0 }

local function Look(name, out, squares, said)
    for _, line in ipairs(said) do if line:find('no room') then all.missed = all.missed + 1 Bad(name .. ': ' .. line) end end
    local file = out.files.streets
    if not file.walls then return out end
    local W = CityRules.wall
    local wall = Wall.All()[1]
    local y = wall.y
    -- its own blocks: those at a height that was asked for
    local own, taken, roofs = {}, {}, false
    for _, b in ipairs(out.blocks) do
        local up = b.y and b.y - y or b.up or 0
        if b.y then own[#own + 1] = b if b.turn then all.turned, roofs = all.turned + 1, true end end
        Metres(b, function(x, z, high) for h = up, up + high - 1 do
            local k = (x + 8192) * 16777216 + (z + 8192) * 256 + h
            if taken[k] and b.y then Bad(('%s: %s and %s both want %d, %d, %d up'):format(name, taken[k].name, b.name, x, z, h)) end
            taken[k] = b
        end end)
        if b.y then for _, p in ipairs(out.parts) do Metres(b, function(x, z) if x >= p.x and x < p.x + p.width and z >= p.z and z < p.z + p.depth then Bad(name .. ': ' .. b.name .. ' stands in ' .. p.name) end end) end end
    end
    for _, p in ipairs(out.plots) do for _, b in ipairs(own) do
        if b.x > p.x - 2 and b.x < p.x + p.width + 1 and b.z > p.z - 2 and b.z < p.z + p.depth + 1 then Metres(b, function(x, z) if x >= p.x and x < p.x + p.width and z >= p.z and z < p.z + p.depth then Bad(name .. ': ' .. b.name .. ' stands on a plot') end end) end
    end end
    all.blocks, all.most = all.blocks + #own, max(all.most, #own)
    -- the parts that belong to it lie in a square of the town and in nothing else
    for _, p in ipairs(out.parts) do if p.name == W.tower[1] or p.name == W.scaffold[1] or p.name == W.power[1] then
        all.parts = all.parts + 1
        for _, q in ipairs(out.plots) do if p.x < q.x + q.width and q.x < p.x + p.width and p.z < q.z + q.depth and q.z < p.z + p.depth then Bad(name .. ': ' .. p.name .. ' on a plot') end end
    end end
    for _, p in ipairs(out.plots) do if p.name and p.name:find('checkpoint') then all.posts = all.posts + 1 end end

    -- who gets in: on a map of the whole middle
    local x0, z0, x1, z1, inside = 1e9, 1e9, -1e9, -1e9, {}
    for i = 1, #wall.squares, 2 do
        local x, z = wall.squares[i], wall.squares[i + 1]
        inside[x * 65536 + z] = true
        x0, z0, x1, z1 = min(x0, x), min(z0, z), max(x1, x + T), max(z1, z + T)
    end
    local function In(x, z) return inside[floor((x - x0) / T) * T * 65536 + x0 * 65536 + floor((z - z0) / T) * T + z0] or false end
    x0, z0, x1, z1 = x0 - 12, z0 - 12, x1 + 12, z1 + 12
    x0, z0 = x0 + 12, z0 + 12
    local ways = {}
    for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do
        all[m.what] = all[m.what] + 1
        if m.how then all[m.how] = all[m.how] + 1 end
        if m.what == 'gate' or m.how == 'doors' or m.how == 'hole' then ways[#ways + 1] = { s = s, m = m } end
    end end
    local function Ground(open)
        local map = Map(x0 - 12, z0 - 12, x1, z1, 0.2)
        for _, b in ipairs(own) do map.Block(b, y, open and open.m.how == 'hole' and 'open' or 'shut') end
        for _, o in ipairs(ways) do
            if o ~= open then       -- shut by us
                local ax, az = Wall.At(o.s, o.m.i - 6, 0.4)
                local bx, bz = Wall.At(o.s, o.m.i + 6, 0.6)
                map.Box(min(ax, bx), min(az, bz), max(ax, bx), max(az, bz))
            end
        end
        return map
    end
    local begin, goals = {}, {}
    for _, s in ipairs(wall.sides) do for i = 3, s.long - 3, 24 do
        local x, z = Wall.At(s, i, -8)
        if not In(x, z) then begin[#begin + 1] = { x, z } end
        x, z = Wall.At(s, i, 9)
        goals[#goals + 1] = { x, z }
    end end
    local function Got(map)
        local at, n, all = map.Walk(begin), 0, 0
        for _, g in ipairs(goals) do if map.Free(g[1], g[2]) then all = all + 1 if at(g[1], g[2]) then n = n + 1 end end end
        return n, at, all
    end
    local n, at = Got(Ground())
    if n > 0 then
        -- where: along the wall, the place where both sides of it can be reached
        local hole = '?'
        for d, s in ipairs(wall.sides) do for i = 0, s.long - 1 do
            local ax, az = Wall.At(s, i + 0.5, -0.5)
            if at(ax, az) then hole = ('side %d (%d, %d looking %d) at %d m'):format(d, s.x, s.z, s.d, i) end
        end end
        Bad(name .. ': one gets in where there is no way, ' .. hole)
    end
    -- nothing of it hangs in the air: it stands on the ground or on something, or is held by what is beside it, the way the game counts that (one less for every metre sideways)
    local held, queue, from = {}, {}, 1
    local function Hold(k, v) if v > 0 and taken[k] and taken[k].y and (held[k] or 0) < v then held[k] = v queue[#queue + 1] = k end end
    for k in pairs(taken) do if k % 256 == 0 then Hold(k, 15) end end
    while queue[from] do
        local k = queue[from]
        local v = held[k]
        from = from + 1
        Hold(k + 1, v)
        for _, o in ipairs{ k + 256, k - 256, k + 16777216, k - 16777216, k - 1 } do Hold(o, v - 1) end
    end
    local loose = {}
    for k, b in pairs(taken) do if b.y and (held[k] or 0) < 3 and not loose[b] then loose[b] = true Bad(('%s: %s at %d, %d hangs in the air'):format(name, b.name, b.x, b.z)) end end

    -- the places to look out from: one walks to the foot of the ladder from the side it is meant for, and up there is a floor with one hole in it
    local shutmap = Ground()
    local out0, in0 = shutmap.Walk(begin), shutmap.Walk(goals)
    local function What(s, i, k, h) local x, z = Wall.At(s, i + 0.5, k + 0.5) local b = taken[(floor(x) + 8192) * 16777216 + (floor(z) + 8192) * 256 + h] return b and b.name end
    for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do if m.what == 'look' and roofs then
        local a, fine = m.i - 5, true
        if m.how == 'scaffold' then
            for i = m.i - 1, m.i + 1 do fine = fine and What(s, i, -2, 6) == W.blocks.plate end
        else
            local x, z = Wall.At(s, a + 7.5, 1.4)
            fine = (m.how == 'inside' and in0 or out0)(x, z) and not (m.how == 'inside' and out0 or in0)(x, z)
            for h = 0, 6 do fine = fine and What(s, a + 7, 1, h) == W.blocks.ladder end
            for h = 7, 8 do fine = fine and not What(s, a + 7, 1, h) end
            for i = a + 6, a + 8 do for k = -1, 1 do if i ~= a + 7 or k ~= 1 then fine = fine and (What(s, i, k, 5) == W.blocks.plate and not What(s, i, k, 6) or What(s, i, k, 6) == W.blocks.plate) end end end
        end
        if not fine then Bad(('%s: nobody gets up to the lookout (%s) of the side looking %d at %d m'):format(name, m.how, s.d, m.i)) end
    end end end
    for _, o in ipairs(ways) do
        local got, _, most = Got(Ground(o))
        if got < most or most < #goals * 0.9 then Bad(('%s: through the %s of side looking %d at %d m one does not get in (%d of %d)'):format(name, o.m.how or o.m.what, o.s.d, o.m.i, got, most)) end
    end
    for _, s in ipairs(wall.sides) do all.long = all.long + s.long end

    -- the 4x4 truck of the game, 3.3 metres wide, through every gate: from 38 metres before it to 40 behind it, along the street, with everything that stands there in the way
    for _, o in ipairs(ways) do if o.m.what == 'gate' then
        local s, g = o.s, o.m.i
        -- along the street that goes through it, 42 metres in and out, or as far as that street goes
        local mx, mz = Wall.At(s, g, 0)
        local from, goal = {}, {}
        for _, st in ipairs(out.streets) do
            local l, best, far = st.line, nil, 3
            for i = 1, l.n do local d = abs(l.x[i] - mx) + abs(l.z[i] - mz) if d < far then best, far = l.s[i], d end end
            if best then for way = -1, 1, 2 do
                local at = max(0, min(l.length, best + way * 42))
                local x, z = Street.At(l, at)
                local bx, bz = Street.At(l, max(0, min(l.length, best + way * 9)))
                local k = (bx - s.x) * s.ux + (bz - s.z) * s.uz
                if abs(k) > 4 then local list = k > 0 and goal or from for a = -2, 2, 0.5 do for b = -2, 2, 0.5 do list[#list + 1] = { x + a, z + b } end end end
            end end
        end
        for a = -3, from[1] and -4 or 3 do from[#from + 1] = { Wall.At(s, g + a, -42) } end         -- where it is the edge of the town the road comes from there
        local ax, az, bx, bz = mx - 52, mz - 52, mx + 52, mz + 52
        local map = Map(ax, az, bx, bz, 1.65)
        for _, b in ipairs(out.blocks) do if b.x > ax - 8 and b.x < bx + 8 and b.z > az - 8 and b.z < bz + 8 then
            local up = b.y and b.y - y or b.up or 0
            if up < 3 and not b.turn then Metres(b, function(x, z) map.Box(x + 0.1, z + 0.1, x + 0.9, z + 0.9) end) end
        end end
        for _, p in ipairs(out.plots) do map.Box(p.x, p.z, p.x + p.width, p.z + p.depth) end
        local there, reach = map.Walk(from), 0
        for _, p in ipairs(goal) do if there(p[1], p[2]) then reach = reach + 1 end end
        if reach == 0 then
            local far = -44
            for k = -44, 45 do for a = -9, 9 do local x, z = Wall.At(s, g + a, k) if there(x, z) then far = k end end end
            Bad(('%s: no truck gets through the gate looking %d at %d, %d: it stops at %d m'):format(name, s.d, s.x, s.z, far))
        end
    end end

    -- every square can be reached from a way in without a shut street
    local beside, list = {}, {}
    local function Square(x, z) for _, q in ipairs(squares) do if x > q.x and x < q.x + T and z > q.z and z < q.z + T then return q end end end
    for _, st in ipairs(out.streets) do
        local was, l = nil, st.line
        for i = 1, l.n do
            local q = Square(l.x[i], l.z[i])
            if q and was and q ~= was then
                local shut = false
                for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do if m.what == 'shut' then
                    local x, z = Wall.At(s, m.i, 0)
                    if abs(x - l.x[i]) + abs(z - l.z[i]) < 6 then shut = true end
                end end end
                if not shut then beside[q], beside[was] = beside[q] or {}, beside[was] or {} beside[q][was], beside[was][q] = true, true end
            end
            was = q or was
            if q and not list[1] and (st.first and st.first.gate and i < 3 or st.last and st.last.gate and i > l.n - 3) then list[1] = q end
        end
        -- a street that ends at the side of a square goes on in the next as another one
        for _, e in ipairs{ { st.first, 1, 2 }, { st.last, l.n, l.n - 1 } } do if e[1] and not e[1].yard and not e[1].on and not e[1].gate then
            local x, z = l.x[e[2]], l.z[e[2]]
            local dx, dz = x - l.x[e[3]], z - l.z[e[3]]
            local f = 3 / sqrt(dx * dx + dz * dz)
            local a, b, shut = Square(x - dx * f, z - dz * f), Square(x + dx * f, z + dz * f), false
            for _, s in ipairs(wall.sides) do for _, m in ipairs(s.marks) do if m.what == 'shut' then
                local mx, mz = Wall.At(s, m.i, 0)
                if abs(mx - x) + abs(mz - z) < 6 then shut = true end
            end end end
            if a and b and a ~= b and not shut then beside[a], beside[b] = beside[a] or {}, beside[b] or {} beside[a][b], beside[b][a] = true, true end
        end end
    end
    local seen, i = { [list[1] or 0] = true }, 1
    while list[i] do for q in pairs(beside[list[i]] or {}) do if not seen[q] then seen[q] = true list[#list + 1] = q end end i = i + 1 end
    if #list ~= #squares then Bad(('%s: %d of %d squares can be reached'):format(name, #list, #squares)) end
    -- the picture from afar covers what stands there
    local f = out.files.wall
    for n, l in ipairs(f and f.lines or {}) do
        if #l.boxes % 6 ~= 0 then Bad(name .. ': a broken list for the view from afar') end
        for q = 1, #l.boxes, 6 do if l.boxes[q + 1] <= l.boxes[q] or l.boxes[q] < -4 or l.boxes[q + 1] > l.long + 4 or not f.colours[l.boxes[q + 5]] then Bad(name .. ': a wrong box in the view from afar') end end
    end
    return out
end
return { Metres = Metres, Map = Map, Look = Look, all = all, Bad = function() local list = bad bad = {} return list end }
end
