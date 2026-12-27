-- Streets of towns (preset: streets = 'own'). Step 'towns': every square of a town, 150 by 150 m, gets streets of ours in place of a piece of the game: one that
-- runs on through the towns squares, others that end on it, a green in the middle, courts and farms at the edge, and plots along all of them (w:tile).
-- Step 'ground': the lanes are let into the ground and painted. The models that lie over them come from server/streets.lua, out of the file 'streets'.
-- What there is to choose is in shared/streets.lua.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, ceil, max, min, pi, tan, acos = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil, math.max, math.min, math.pi, math.tan, math.acos
local T = 150
local NAMES, DX, DZ = { [0] = 'north', 'east', 'south', 'west' }, { [0] = 0, 1, 0, -1 }, { [0] = 1, 0, -1, 0 }

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end
local function Key(x, z) return x * 65536 + z end

-- ---- curves ----

local function Straight(c, x, z)
    local n = #c
    local ax, az = c[n - 1], c[n]
    c[n + 1], c[n + 2], c[n + 3], c[n + 4], c[n + 5], c[n + 6] = ax + (x - ax) / 3, az + (z - az) / 3, ax + (x - ax) * 2 / 3, az + (z - az) * 2 / 3, x, z
end
--- From place to place, { x, z } each, round at every corner; { x, z, radius } for one of its own.
local function Rounded(points, radius)
    local c = { points[1][1], points[1][2] }
    for i = 2, #points - 1 do
        local a, b, d = points[i - 1], points[i], points[i + 1]
        local ux, uz, vx, vz = b[1] - a[1], b[2] - a[2], d[1] - b[1], d[2] - b[2]
        local la, lb = sqrt(ux * ux + uz * uz), sqrt(vx * vx + vz * vz)
        ux, uz, vx, vz = ux / la, uz / la, vx / lb, vz / lb
        local turn = acos(max(-1, min(1, ux * vx + uz * vz)))
        if turn > 0.02 then
            local cut = min((b[3] or radius) * tan(turn / 2), i == 2 and la - 4 or la / 2, i == #points - 1 and lb - 4 or lb / 2)
            local k = 4 / 3 * tan(turn / 4) * cut / tan(turn / 2)
            Straight(c, b[1] - ux * cut, b[2] - uz * cut)
            local n = #c
            c[n + 1], c[n + 2], c[n + 3], c[n + 4] = c[n - 1] + ux * k, c[n] + uz * k, b[1] + vx * (cut - k), b[2] + vz * (cut - k)
            c[n + 5], c[n + 6] = b[1] + vx * cut, b[2] + vz * cut
        end
    end
    Straight(c, points[#points][1], points[#points][2])
    return c
end
--- From a in the direction u to b, where it arrives in the direction v.
local function Sway(ax, az, ux, uz, bx, bz, vx, vz)
    local k = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) * 0.42
    return { ax, az, ax + ux * k, az + uz * k, bx - vx * k, bz - vz * k, bx, bz }
end
local function Backwards(c)
    local out, n = {}, #c
    for i = 1, n, 2 do out[i], out[i + 1] = c[n - i], c[n - i + 1] end
    return out
end

--- The rules for the plots of a district, and whether small ones are among them; put together once, for they are asked every few metres.
local plotrules = {}
local function PlotRules(district)
    local D = plotrules[district]
    if not D then
        D = Street.Of(Street.Rules().plots, district)
        for _, p in ipairs(D.sizes) do if p[1] == 25 then D.small = true end end
        plotrules[district] = D
    end
    return D
end

-- ---- one town ----

local function Plan(w, town, laid, streets, greens)
    local rules = Street.Rules()
    local R, random = Street.Of(rules.towns, town.type), Random(w.seed * 7 + town.x * 31 + town.z * 17)
    local at, edges, pieces, first, green0 = {}, {}, {}, #streets, #greens
    local y = town.squares[1].y
    for _, q in ipairs(town.squares) do q.arms, q.plots, q.parts, q.count, q.mx, q.mz = {}, {}, {}, {}, q.x + T / 2, q.z + T / 2 at[Key(q.x, q.z)] = q end
    local function Square(x, z) return at[Key(floor((x - town.squares[1].x) / T) * T + town.squares[1].x, floor((z - town.squares[1].z) / T) * T + town.squares[1].z)] end

    -- the ways in: a street begins exactly where the lanes of the road outside end
    local gates = {}
    for _, q in ipairs(town.squares) do
        for d = 0, 3 do
            if q[NAMES[d]] == 'road' then
                local sx, sz = q.mx + DX[d] * T / 2, q.mz + DZ[d] * T / 2
                local gate, best = { x = sx, z = sz, y = y }, 9
                for _, r in ipairs(laid) do
                    local l, n = r.line, #r.line
                    for _, e in ipairs{ { 1, 4, 1 }, { n - 2, n - 5, -1 } } do      -- the begin and the end: its place and the one beside it
                        local far = max(abs(l[e[1]] - sx), abs(l[e[1] + 2] - sz))
                        if n > 6 and far < best then
                            best = far
                            local hx, hz = (l[e[2]] - l[e[1]]) * e[3], (l[e[2] + 2] - l[e[1] + 2]) * e[3]      -- the way the road runs
                            local long, bands = sqrt(hx * hx + hz * hz), rules.outside[r.kind] and Street.Bands(rules.outside[r.kind])
                            -- the line of a road is the middle of all of it, ours the middle of its lanes
                            local aside = bands and -(bands.left + bands.right) / 2 or 0
                            gate = { x = l[e[1]] + hz / long * aside, z = l[e[1] + 2] - hx / long * aside, y = l[e[1] + 1], road = r.kind, out = e[3] > 0 }
                        end
                    end
                end
                gate.q = q
                gates[#gates + 1] = gate
                q.arms[#q.arms + 1] = { d = d, x = gate.x, z = gate.z, ux = -DX[d], uz = -DZ[d], gate = gate, kind = R.through }
            end
        end
    end
    -- the ways from square to square
    for _, q in ipairs(town.squares) do
        for d = 0, 1 do
            local o = q[NAMES[d]] == 'street' and at[Key(q.x + DX[d] * T, q.z + DZ[d] * T)]
            if o then
                local off = floor(random(-R.bend, R.bend) + 0.5)
                local e = { a = q, b = o, x = q.mx + DX[d] * T / 2 + DZ[d] * off, z = q.mz + DZ[d] * T / 2 + DX[d] * off, ends = {}, d = d }
                edges[#edges + 1] = e
            end
        end
    end
    local function Reach(from, without)
        local seen, list = { [from] = false }, { from }
        local i = 1
        while list[i] do
            local q = list[i]
            for _, e in ipairs(edges) do
                if e ~= without and not e.closed then
                    local o = e.a == q and e.b or e.b == q and e.a
                    if o and seen[o] == nil then seen[o] = e list[#list + 1] = o end
                end
            end
            i = i + 1
        end
        return seen, list
    end
    -- the middle: the busiest kind of square nearest to the middle of the town
    local busy, middle, best = { downtown = 0, commercial = 260, countrytown = 0, countryresidential = 320, residential = 420, industrial = 700, rural = 900, gateway = 1500 }, nil, 1e9
    for _, q in ipairs(town.squares) do
        local far = (busy[q.district] or 500) + sqrt((q.mx - town.x) ^ 2 + (q.mz - town.z) ^ 2)
        if far < best then middle, best = q, far end
    end
    local back, order = Reach(middle)
    local function Walk(q) while back[q] do local e = back[q] e.through = true q = e.a == q and e.b or e.a end end
    for _, g in ipairs(gates) do Walk(g.q) end
    if #gates < 2 then      -- one way in: the street goes on to the other end of the houses
        for i = #order, 1, -1 do
            local q = order[i]
            if q.district ~= 'rural' and q.district ~= 'gateway' and q ~= middle then
                local near = false
                for _, g in ipairs(gates) do if g.q == q then near = true end end
                if not near then Walk(q) break end
            end
        end
    end
    for _, e in ipairs(edges) do        -- some ways between squares stay shut, so there are ends and courts
        if not e.through and random() < (R.shut or 0) then
            local seen, list = Reach(middle, e)
            if #list == #order then e.closed = true end
        end
        if not e.closed then
            local farm = e.a.district == 'rural' or e.b.district == 'rural'
            local kind = e.through and R.through or farm and R.farm or R.side
            e.kind = kind
            e.a.arms[#e.a.arms + 1] = { d = e.d, x = e.x, z = e.z, ux = -DX[e.d], uz = -DZ[e.d], edge = e, kind = kind }
            e.b.arms[#e.b.arms + 1] = { d = e.d + 2, x = e.x, z = e.z, ux = DX[e.d], uz = DZ[e.d], edge = e, kind = kind }
        end
    end

    -- pieces of street, one square at a time. An end is { edge = }, { gate = }, { on = piece, s =, side = } or { yard = true }
    local function Add(q, kind, curve, from, to, closed)
        local p = { q = q, kind = kind, k = Street.Kind(kind), curve = curve, first = from, last = to, closed = closed, line = Street.Line(curve, 3), joins = {} }
        pieces[#pieces + 1] = p
        for _, e in ipairs{ from or false, to or false } do
            if e and e.edge then e.edge.ends[#e.edge.ends + 1] = { p, e } end
            if e and e.on then e.on.joins[#e.on.joins + 1] = e end
        end
        return p
    end
    local function End(arm) return arm.gate and { gate = arm.gate } or { edge = arm.edge } end
    --- The best place on a street for one that comes from (x, z) in the direction (ux, uz): square to it and away from others.
    local function Mouth(on, x, z, ux, uz, shift)
        local l, found, cost = on.line, nil, 1e9
        for i = 1, l.n do
            local s = l.s[i]
            if on.closed or s > 22 and s < l.length - 22 then
                local tx, tz = sin(l.h[i]), cos(l.h[i])
                local dx, dz = x - l.x[i], z - l.z[i]
                local side = dx * tz - dz * tx > 0 and 1 or -1
                local nx, nz = tz * side, -tx * side
                local along = dx * tx + dz * tz - shift
                local c = along * along * 0.08 + (1 + ux * nx + uz * nz) * 90 + sqrt(dx * dx + dz * dz) * 0.4
                for _, j in ipairs(on.joins) do
                    local gap = abs(j.s - s)
                    if on.closed then gap = min(gap, l.length - gap) end
                    local need = on.closed and 14 or j.side == side and 46 or 36
                    if gap < need then c = c + 300 + (need - gap) * 12 end
                end
                if c < cost then cost, found = c, { on = on, s = s, side = side, x = l.x[i], z = l.z[i], nx = nx, nz = nz } end
            end
        end
        return found, cost
    end
    local function Ends(q, arm, on, shift)
        local m = Mouth(on, arm.x, arm.z, arm.ux, arm.uz, shift or on.closed and 0 or random(-9, 9))
        return Add(q, arm.kind, Sway(arm.x, arm.z, arm.ux, arm.uz, m.x, m.z, -m.nx, -m.nz), End(arm), m)
    end
    --- A lane round a green: its middle, half its size, and a radius for the corners.
    local function Loop(q, x, z, a, b, r)
        return Add(q, 'lane', Rounded({ { x + a, z }, { x + a, z + b }, { x - a, z + b }, { x - a, z - b }, { x + a, z - b }, { x + a, z } }, r), nil, nil, true)
    end
    local function Rank(kind) return Street.Kind(kind).rank end

    for _, q in ipairs(order) do
        local arms, busiest = q.arms, 0
        for _, a in ipairs(arms) do if a.kind == R.through then busiest = busiest + 1 end end
        if #arms == 1 then
            local a = arms[1]
            local green = Rank(a.kind) > 0 and q.district ~= 'rural' and q.district ~= 'gateway'
            if green then
                local far, aside = random(60, 68), random(-9, 9)
                local x, z = a.x + a.ux * far + a.uz * aside, a.z + a.uz * far - a.ux * aside
                local long, wide = random(17, 21), random(14, 17)
                if a.ux ~= 0 then long, wide = wide, long end
                Ends(q, a, Loop(q, x, z, long, wide, 9), 0)
                greens[#greens + 1] = { x = x, z = z, nx = 0, nz = 1, long = long - 3, wide = wide - 3, q = q }
            else        -- to a farm, or out of the houses: it stops at a yard
                local far, aside = random(66, 88), random(-14, 14)
                Add(q, a.kind, Sway(a.x, a.z, a.ux, a.uz, a.x + a.ux * far + a.uz * aside, a.z + a.uz * far - a.ux * aside, a.ux, a.uz), End(a), { yard = true })
            end
        elseif #arms > 1 then
            local on, one, two
            if busiest >= R.rounds then
                local x, z, radius, ways = 0, 0, Street.Kind('round').radius or 14, { 0, 0 }
                for _, a in ipairs(arms) do if a.ux == 0 then x, ways[1] = x + a.x, ways[1] + 1 else z, ways[2] = z + a.z, ways[2] + 1 end end
                x, z = ways[1] > 0 and x / ways[1] or q.mx, ways[2] > 0 and z / ways[2] or q.mz       -- in the middle of what comes in
                local k = radius * 0.5523
                on = Add(q, 'round', { x + radius, z, x + radius, z + k, x + k, z + radius, x, z + radius, x - k, z + radius, x - radius, z + k, x - radius, z,
                    x - radius, z - k, x - k, z - radius, x, z - radius, x + k, z - radius, x + radius, z - k, x + radius, z }, nil, nil, true)
            else
                -- which two make the street that runs on: the busiest, straight on rather than round the corner
                local score = -1
                for i = 1, #arms do
                    for k = i + 1, #arms do
                        local a, b = arms[i], arms[k]
                        local v = (Rank(a.kind) + Rank(b.kind)) * 10 + ((b.d - a.d) % 4 == 2 and 6 or 0) + random()
                        if v > score then score, one, two = v, a, b end
                    end
                end
                local kind = Rank(one.kind) >= Rank(two.kind) and one.kind or two.kind
                local curve
                if (two.d - one.d) % 4 == 2 then
                    curve = Sway(one.x, one.z, one.ux, one.uz, two.x, two.z, -two.ux, -two.uz)
                else
                    local x, z = one.ux == 0 and one.x or two.x, one.ux == 0 and two.z or one.z
                    curve = Rounded({ { one.x, one.z }, { x, z }, { two.x, two.z } }, random(R.radius[1], R.radius[2]))
                    end
                on = Add(q, kind, curve, End(one), End(two))
            end
            q.on = on
            for _, a in ipairs(arms) do if a ~= one and a ~= two then Ends(q, a, on) end end
        end
    end
    -- the green in the middle of the town: a lane round it, both ends on the street
    local place, least = nil, 900
    for _, q in ipairs(R.green and order or {}) do
        local on = q.on
        if on and not on.closed and (busy[q.district] or 500) < 500 then
            local l, deep, long, away = on.line, R.green[2] + on.k.right, R.green[1], sqrt((q.mx - middle.mx) ^ 2 + (q.mz - middle.mz) ^ 2)
            for i = 1, l.n, 2 do
                local s = l.s[i]
                if s > 16 and s + long < l.length - 16 then
                    local x, z, h = Street.At(l, s + long / 2)
                    local _, _, h1 = Street.At(l, s)
                    local _, _, h2 = Street.At(l, s + long)
                    for side = -1, 1, 2 do
                        local nx, nz = cos(h) * side, -sin(h) * side
                        local c = away + abs(s + long / 2 - l.length / 2) * 0.5 + abs((h2 - h1 + pi) % (2 * pi) - pi) * 250 - on.k.rank * 60
                        for _, j in ipairs(on.joins) do
                            if j.side == side then if j.s > s - 30 and j.s < s + long + 30 then c = c + 1000 end
                            elseif min(abs(j.s - s), abs(j.s - s - long)) < 14 then c = c + 60 end
                        end
                        if not Square(x + nx * (deep + 46), z + nz * (deep + 46)) then c = c + 120 end
                        if not Square(x + nx * (deep + 5), z + nz * (deep + 5)) then c = c + 1000 end
                        if c < least then least, place = c, { q = q, on = on, s = s, side = side, x = x, z = z, nx = nx, nz = nz, long = long, deep = deep } end
                    end
                end
            end
        end
    end
    if place then
        local g, q, on = place, place.q, place.on
        -- each end leaves the street square to it, also where that one bends; a little further on both run side by side to the back of the green
        local edge, near, legs = on.k.side[g.side].far, 0, {}
        for i, s in ipairs{ g.s, g.s + g.long } do
            local x, z, h = Street.At(on.line, s)
            local cx, cz = x + cos(h) * g.side * (edge + 4), z - sin(h) * g.side * (edge + 4)
            local more = g.deep - (cx - g.x) * g.nx - (cz - g.z) * g.nz
            near = max(near, (x - g.x) * g.nx + (z - g.z) * g.nz)
            legs[i] = { from = { x, z }, turn = { cx, cz, 16 }, back = { cx + g.nx * more, cz + g.nz * more }, at = (cx - g.x) * g.nz - (cz - g.z) * g.nx }
        end
        local a, b = legs[1], legs[2]
        Add(q, 'lane', Rounded({ a.from, a.turn, a.back, b.back, b.turn, b.from }, 9), { on = on, s = g.s, side = g.side }, { on = on, s = g.s + g.long, side = g.side })
        local from, to, aside = edge + 1 + near, g.deep - 3, (a.at + b.at) / 2          -- the green itself: away from the street, and along it
        greens[#greens + 1] = { x = g.x + g.nx * (from + to) / 2 + g.nz * aside, z = g.z + g.nz * (from + to) / 2 - g.nx * aside, nx = g.nx, nz = g.nz,
            long = abs(b.at - a.at) / 2 - 3, wide = (to - from) / 2, q = q, main = true }
    end
    -- pieces that go on in the next square make one street
    local function Other(e, p, mine)     -- the piece on the other side of the way between two squares, and its end there
        for _, x in ipairs(e.edge.ends) do if x[2] ~= mine then return x[1], x[2] end end
    end
    for _, p in ipairs(pieces) do
        if not p.street then
            local begin, forward, seen = p, true, { [p] = true }
            while not begin.closed do      -- back to where it begins
                local mine = forward and begin.first or begin.last
                if not mine.edge then break end
                local o, e = Other(mine, begin, mine)
                if not o or o.kind ~= begin.kind or o.street or seen[o] then break end
                begin, forward = o, o.last == e
                seen[o] = true
            end
            local st = { kind = p.kind, k = p.k, y = y, closed = p.closed, first = forward and begin.first or begin.last, mouths = {}, curve = nil }
            local here, onward = begin, forward
            while true do
                local c = onward and here.curve or Backwards(here.curve)
                here.street, here.onward = st, onward
                if not st.curve then st.curve = {} for i = 1, #c do st.curve[i] = c[i] end else for i = 3, #c do st.curve[#st.curve + 1] = c[i] end end
                local mine = onward and here.last or here.first
                st.last = mine
                if here.closed or not mine.edge then break end
                local o, e = Other(mine, here, mine)
                if not o or o.kind ~= here.kind or o.street then break end
                here, onward = o, o.first == e
            end
            st.line = Street.Line(st.curve, 2)
            st.town = town
            streets[#streets + 1] = st
            st.index = #streets
        end
    end
    -- where one ends on another
    local function Near(l, x, z, from, to)
        local best, k = 1e18, 1
        for i = 1, l.n do
            local d = (l.x[i] - x) ^ 2 + (l.z[i] - z) ^ 2
            if d < best and l.s[i] >= from and l.s[i] <= to then best, k = d, i end
        end
        return l.s[k] + (x - l.x[k]) * sin(l.h[k]) + (z - l.z[k]) * cos(l.h[k])
    end
    --- The pavement and the cycle path of a street go on over the mouth of a lower one; two of a kind get round corners, and so do lanes of asphalt on a roundabout.
    local function Over(on, k)
        local paved = false
        for _, p in ipairs(k) do if p[1] == 'lane' then paved = true end end
        return on.flat or k.flat or k.rank < on.rank and not (on.ring and paved) or nil
    end
    for i = first + 1, #streets do
        local st = streets[i]
        for _, name in ipairs{ 'first', 'last' } do
            local e = st[name]
            if e and e.on then
                local on, x, z = e.on.street, Street.At(e.on.line, e.s)
                local long, own = on.line.length, on == st         -- one that goes round and ends on itself: not at that very end
                local s = max(0, min(long, Near(on.line, x, z, own and name == 'first' and 40 or 0, own and name == 'last' and long - 40 or long)))
                local side = e.on.onward and e.side or -e.side
                on.mouths[#on.mouths + 1] = { at = s, side = side, street = i, over = Over(on.k, st.k) }
                st[name] = { on = on.index, at = s, side = side, over = Over(on.k, st.k) }
            elseif e and e.edge then
                local o
                for _, x in ipairs(e.edge.ends) do if x[1].street ~= st then o = x[1].street end end
                if o and o.k.rank > st.k.rank then       -- the lower one gets from its profile to its own; turn: they run against each other
                    local begins = abs(o.line.x[1] - e.edge.x) + abs(o.line.z[1] - e.edge.z) < 1
                    st[name] = { into = o.kind, turn = begins == (name == 'first') or nil }
                else st[name] = o and {} or { yard = true } end
            elseif e and e.gate then
                st[name] = { road = e.gate.road, y = e.gate.y, out = e.gate.out, gate = true }
            end
        end
    end
    -- where the streets and the greens are, in squares of 16 m
    local cells = {}
    local function Point(x, z)
        local k = floor(x / 16) * 65536 + floor(z / 16)
        local c = cells[k]
        if not c then c = {} cells[k] = c end
        local n = #c
        c[n + 1], c[n + 2] = x, z
    end
    local function Cover(st)
        local l, k = st.line, st.k
        local step = (k.right - k.left) / ceil((k.right - k.left) / 6)
        for n = 1, l.n do
            local c, s = cos(l.h[n]), sin(l.h[n])
            if n % 2 == 1 or n == l.n or min(abs(c), abs(s)) > 0.05 then for x = k.left, k.right + 0.01, step do Point(l.x[n] + c * x, l.z[n] - s * x) end end
        end
        for name, s in pairs{ first = 0, last = l.length } do
            if st[name] and st[name].yard then
                local x, z, h = Street.At(l, s)
                if s == 0 then h = h + pi end
                local ox, oz = sin(h), cos(h)
                for q = -5, 5, 5 do for p = 0, 5, 5 do Point(x + ox * p + oz * q, z + oz * p - ox * q) end end
            end
        end
    end
    for i = first + 1, #streets do Cover(streets[i]) end
    for i = green0 + 1, #greens do
        local g = greens[i]
        for a = -g.long, g.long, g.long / 4 do for b = -g.wide, g.wide, g.wide / 3 do Point(g.x + g.nz * a + g.nx * b, g.z - g.nx * a + g.nz * b) end end
    end
    -- alleys: a lane into an empty block, with room for houses at both sides behind those along the street
    local function Empty(x, z, ox, oz, from, to, wide, town)      -- from, to: metres out of the street; wide: to both sides; town: it must be ground of the town
        for _, p in ipairs(town and { { from, -wide }, { from, wide }, { to, -wide }, { to, wide } } or {}) do if not Square(x + ox * p[1] + oz * p[2], z + oz * p[1] - ox * p[2]) then return false end end
        local mx, mz, a, b = x + ox * (from + to) / 2, z + oz * (from + to) / 2, (to - from) / 2, wide
        local ex, ez = abs(ox) * a + abs(oz) * b, abs(oz) * a + abs(ox) * b
        for cx = floor((mx - ex) / 16), floor((mx + ex) / 16) do
            for cz = floor((mz - ez) / 16), floor((mz + ez) / 16) do
                local c = cells[cx * 65536 + cz]
                if c then for i = 1, #c, 2 do
                    local dx, dz = c[i] - mx, c[i + 1] - mz
                    if abs(dx * ox + dz * oz) < a and abs(dx * oz - dz * ox) < b then return false end
                end end
            end
        end
        return true
    end
    for i = first + 1, #streets do
        local st = streets[i]
        local l, k = st.line, st.k
        if k.rank > 0 and not st.closed then
            for side = -1, 1, 2 do
                local edge, s, till = side > 0 and k.right or -k.left, 26 + random(0, 20), l.length - 26
                while s < till do
                    local x, z, h = Street.At(l, s)
                    local ox, oz = cos(h) * side, -sin(h) * side
                    local q = Square(x + ox * (edge + 60), z + oz * (edge + 60))
                    local go = 6
                    if q and q.district ~= 'rural' and q.district ~= 'gateway' and max(abs(ox), abs(oz)) > 0.94 then
                        local clear = true
                        for _, m in ipairs(st.mouths) do if abs(m.at - s) < (m.side == side and 30 or 9) then clear = false end end
                        local small = PlotRules(q.district).small
                        -- its houses, and beyond them those of the next streets
                        local deep = clear and Empty(x, z, ox, oz, edge + 1, edge + 44, 4, true) and (Empty(x, z, ox, oz, edge + 46, edge + 90, 46, true) and Empty(x, z, ox, oz, edge + 44, edge + 130, 82) and 84
                            or small and Empty(x, z, ox, oz, edge + 46, edge + 74, 29, true) and Empty(x, z, ox, oz, edge + 44, edge + 112, 64) and 68)
                        if deep and random() < R.courts then
                            local far = edge + deep
                            local n = #streets + 1
                            local alley = { kind = 'lane', alley = true, k = Street.Kind('lane'), y = y, mouths = {}, town = town, index = n, last = { yard = true }, first = { on = i, at = s, side = side, over = true },
                                curve = { x, z, x + ox * far / 3, z + oz * far / 3, x + ox * far * 2 / 3, z + oz * far * 2 / 3, x + ox * far, z + oz * far } }
                            alley.line = Street.Line(alley.curve, 2)
                            streets[n] = alley
                            st.mouths[#st.mouths + 1] = { at = s, side = side, street = n, over = true }
                            Cover(alley)
                            go = 60
                        end
                    end
                    s = s + go
                end
            end
        end
    end
    Street.Ready(streets, first + 1)
    return { R = R, random = random, middle = middle, order = order, Square = Square, first = first + 1, gates = gates, y = y, cells = cells }
end

-- ---- plots ----

local function Plots(town, plan, streets, w)
    local rules, random = Street.Rules(), plan.random
    local least, Square = cos(rules.askew * pi / 180), plan.Square
    local cells, taken, made = plan.cells, {}, 0
    -- where houses can stand in a row: a side of a street as long as it looks the same way. u runs along the row, v away from the street
    local runs = {}
    local function Run(front, st)
        local r = { front = front, street = st, lo = 1e9, hi = -1e9, v = {}, n = 0, x = 0, z = 0 }
        runs[#runs + 1] = r
        return r
    end
    local function Edge(r, x, z)
        local f, u, v = r.front, nil, nil
        if f == 'west' then u, v = z, x elseif f == 'east' then u, v = z, -x elseif f == 'south' then u, v = x, z else u, v = x, -z end
        if r.u then
            local a, b, va, vb = r.u, u, r.w, v
            if a > b then a, b, va, vb = b, a, vb, va end
            for k = ceil(a), floor(b) do
                local e = b - a > 1e-6 and va + (vb - va) * (k - a) / (b - a) or max(va, vb)
                if not r.v[k] or r.v[k] < e then r.v[k] = e end
                if k < r.lo then r.lo = k end
                if k > r.hi then r.hi = k end
            end
        end
        r.u, r.w = u, v
        r.x, r.z, r.n = r.x + x, r.z + z, r.n + 1
    end
    for i = plan.first, #streets do
        local st = streets[i]
        local l, k = st.line, st.k
        local a, b = st.first and st.first.trim or 0, l.length - (st.last and st.last.trim or 0)
        if st.alley then a = a + 45 end         -- the houses of the street stand there
        for side = -1, 1, 2 do
            local edge, run = side > 0 and k.right or k.left, nil
            for n = 1, l.n do
                local c, s, front = cos(l.h[n]), sin(l.h[n]), nil
                if l.s[n] >= a and l.s[n] <= b then
                    local nx, nz = c * side, -s * side
                    if abs(nx) >= least then front = nx > 0 and 'west' or 'east' elseif abs(nz) >= least then front = nz > 0 and 'south' or 'north' end
                end
                if not front then run = nil elseif not run or run.front ~= front then run = Run(front, st) end
                if run then Edge(run, l.x[n] + c * edge, l.z[n] - s * edge) end
            end
        end
        for _, e in ipairs{ st.first or false, st.last or false } do       -- a yard at its end: a house looks down the street
            if e and e.yard then
                local s = e == st.last and l.length or 0
                local x, z, h = Street.At(l, s)
                if s == 0 then h = h + pi end
                local ox, oz = sin(h), cos(h)
                local front = abs(ox) > abs(oz) and (ox > 0 and 'west' or 'east') or (oz > 0 and 'south' or 'north')
                if max(abs(ox), abs(oz)) >= least then local r = Run(front, st) r.yard = true Edge(r, x + ox * 5 + oz * 5, z + oz * 5 - ox * 5) Edge(r, x + ox * 5 - oz * 5, z + oz * 5 + ox * 5) end
            end
        end
    end
    for _, r in ipairs(runs) do
        r.x, r.z = r.x / max(1, r.n), r.z / max(1, r.n)
        r.far = sqrt((r.x - plan.middle.mx) ^ 2 + (r.z - plan.middle.mz) ^ 2) - r.street.k.rank * 150 - (r.yard and 200 or 0) - (r.street.alley and 1e6 or 0)
    end
    table.sort(runs, function(p, q) if p.far ~= q.far then return p.far < q.far end if p.x ~= q.x then return p.x < q.x end return p.z < q.z end)

    local function Free(x0, z0, x1, z1)
        for cx = floor(x0 / 50), floor(x1 / 50) do
            for cz = floor(z0 / 50), floor(z1 / 50) do
                local list = taken[cx * 65536 + cz]
                if list then for i = 1, #list do local p = list[i] if p.x0 < x1 and x0 < p.x1 and p.z0 < z1 and z0 < p.z1 then return false end end end
            end
        end
        for cx = floor(x0 / 16), floor(x1 / 16) do
            for cz = floor(z0 / 16), floor(z1 / 16) do
                local c = cells[cx * 65536 + cz]
                if c then for i = 1, #c, 2 do local x, z = c[i], c[i + 1] if x > x0 - 0.5 and x < x1 + 0.5 and z > z0 - 0.5 and z < z1 + 0.5 then return false end end end
            end
        end
        return Square(x0, z0) and Square(x1 - 1, z0) and Square(x0, z1 - 1) and Square(x1 - 1, z1 - 1) and true or false
    end
    --- The sizes of a district, the likeliest mostly first.
    local function Order(sizes)
        local out = {}
        for i, s in ipairs(sizes) do out[i] = { s, random() ^ (1 / s[2]) } end
        table.sort(out, function(p, q) return p[2] > q[2] end)
        return out
    end
    --- The furthest edge of the street from u1 to u2 along a row; asked for every size at every place, so out of the furthest over 16 and 32 metres from each metre on.
    local function Furthest(r, u1, u2)
        local v, n, most = r.v, u2 - u1 + 1, -1e9
        if n < 16 then
            for k = u1, u2 do local e = v[k] if e and e > most then most = e end end
            return most
        end
        if not r.far32 then
            local a, step = v, 1
            for _ = 1, 5 do
                local b = {}
                for k = r.lo, r.hi do
                    local p, q = a[k] or -1e9, a[k + step]
                    b[k] = q and q > p and q or p
                end
                a, step = b, step * 2
                if step == 16 then r.far16 = a end
            end
            r.far32 = a
        end
        local list, long = r.far32, 32
        if n < 32 then list, long = r.far16, 16 end
        for k = u1, u2 - long, long do local e = list[k] if e > most then most = e end end
        local e = list[u2 - long + 1]
        return e > most and e or most
    end
    local smallest = 1e9
    for _, D in pairs(rules.plots) do for _, p in ipairs(D.sizes or {}) do smallest = min(smallest, p[1]) end end
    local function March(r, fill)
        local u, order, of = r.lo - (r.yard and 60 or 15), nil, nil
        local used, next = r.used or {}, 1        -- the second time only what is left between the houses of the first
        r.used = used
        while u <= r.hi do
            if fill then
                while used[next] and u > used[next][1] - smallest do u = max(u, used[next][2]) next = next + 1 end
                if u > r.hi then break end
            end
            local go = 3
            local probe = r.v[max(r.lo, min(r.hi, u + 18))]
            local f = r.front
            local q = f == 'west' and Square(probe + 20, u + 18) or f == 'east' and Square(-probe - 20, u + 18) or f == 'south' and Square(u + 18, probe + 20) or f == 'north' and Square(u + 18, -probe - 20)
            if q then
                local D = PlotRules(q.district)
                if of ~= q.district or not order then of, order = q.district, Order(D.sizes) end
                for _, o in ipairs(order) do
                    local size = o[1]
                    local wide = size[1]
                    local m = floor(u + wide / 2)
                    if m >= r.lo and m <= r.hi and (not fill or wide <= 42) then
                        local front = ceil(Furthest(r, max(u, r.lo), min(u + wide, r.hi)) + D.back - 0.01)
                        if front - r.v[m] - D.back <= rules.gap then
                            local x, z
                            if f == 'west' then x, z = front, u elseif f == 'east' then x, z = -front - wide, u elseif f == 'south' then x, z = u, front else x, z = u, -front - wide end
                            local home = Square(x + wide / 2, z + wide / 2)
                            if home and home.district == q.district and (home.count[wide] or 0) < (size.most or 99) and Free(x, z, x + wide, z + wide) then
                                home.plots[#home.plots + 1] = { x = x, z = z, size = wide, front = f, tags = size.tags }
                                home.count[wide] = (home.count[wide] or 0) + 1
                                made = made + 1
                                local p = { x0 = x, z0 = z, x1 = x + wide, z1 = z + wide }
                                for cx = floor(p.x0 / 50), floor(p.x1 / 50) do for cz = floor(p.z0 / 50), floor(p.z1 / 50) do
                                    local key = cx * 65536 + cz
                                    taken[key] = taken[key] or {}
                                    taken[key][#taken[key] + 1] = p
                                end end
                                if not fill then used[#used + 1] = { u, u + wide } end
                                go, order = wide + floor(random(D.apart[1], D.apart[2]) + 0.5), nil
                                break
                            end
                        end
                    end
                end
            end
            u = u + go
        end
    end
    for _, r in ipairs(runs) do if r.hi >= r.lo then March(r) end end
    for _, r in ipairs(runs) do if r.hi >= r.lo then March(r, true) end end
    return made
end

-- ---- what stands along the streets ----

local function Furniture(plan, streets, greens)
    local rules, random = Street.Rules(), plan.random        -- everything of one block comes in the step 'ground', in world/furniture.lua
    local function Put(name, x, z, ox, oz, wide, deep)     -- its middle, and where it looks
        local front = abs(ox) > abs(oz) and (ox > 0 and 'east' or 'west') or (oz > 0 and 'north' or 'south')
        if front == 'east' or front == 'west' then wide, deep = deep, wide end
        x, z = floor(x - wide / 2 + 0.5), floor(z - deep / 2 + 0.5)
        local q = plan.Square(x, z)
        if q and #q.parts < 90 then q.parts[#q.parts + 1] = { name = name, x = x, z = z, front = front } end
    end
    for _, g in ipairs(greens) do
        if g.q and not g.done then
            g.done = true
            if rules.middle then Put(rules.middle[floor(random() * #rules.middle) + 1], g.x, g.z, 0, 1, 3, 3) end
            if g.main and rules.stop then Put(rules.stop, g.x - g.nx * (g.wide - 3), g.z - g.nz * (g.wide - 3), -g.nx, -g.nz, 9, 4) end
        end
    end
end

-- ---- the steps ----

local all, green        -- the streets, for the step 'ground'
local function Round(v) return floor(v * 100 + 0.5) / 100 end

local good, why = pcall(AddWorldStep, 'towns', function(w)
    all, green = {}, {}
    local laid, plots, squares = w:laid(), 0, 0
    for _, town in ipairs(w:towns()) do
        if town.type and #town.squares > 0 then
            local plan = Plan(w, town, laid, all, green)
            plots = plots + Plots(town, plan, all, w)
            Furniture(plan, all, green)
            for _, q in ipairs(town.squares) do w:tile{ x = q.x, z = q.z, plots = q.plots, parts = q.parts } squares = squares + 1 end
        end
    end
    -- the file for the server: only what cannot be worked out again
    local out = { version = 1, lower = Street.Rules().lower, streets = {}, greens = {} }
    for i, st in ipairs(all) do
        local s = { kind = st.kind, y = st.y, closed = st.closed, curve = {}, mouths = {} }
        for k = 1, #st.curve do s.curve[k] = Round(st.curve[k]) end
        for k, m in ipairs(st.mouths) do s.mouths[k] = { at = Round(m.at), side = m.side, street = m.street, over = m.over } end
        for _, name in ipairs{ 'first', 'last' } do
            local e = st[name]
            s[name] = e and { on = e.on, at = e.at and Round(e.at), side = e.side, over = e.over, into = e.into, turn = e.turn, yard = e.yard, road = e.road, gate = e.gate, out = e.out, y = e.y and Round(e.y) } or nil
        end
        out.streets[i] = s
    end
    for i, g in ipairs(green) do out.greens[i] = { x = Round(g.x), z = Round(g.z), long = Round(g.long), wide = Round(g.wide), nx = Round(g.nx), nz = Round(g.nz), main = g.main } end
    w:save('streets', out)
    local long = 0
    for _, st in ipairs(all) do long = long + st.line.length end
    print(('streets: %d in %d squares, %.1f km, %d plots'):format(#all, squares, long / 1000, plots))
end)
if not good then print('streets: this Day8Core has no step for them, the towns get the streets of the game (' .. tostring(why) .. ')') return end

--- The streets and the greens of this world, ready to measure; nothing when it has none of ours.
function Street.Plan(w)
    if not all then         -- a world that was made before: out of its file
        local file = w:load('streets')
        if not file then return end
        all, green = file.streets, file.greens
        Street.Ready(all)
    end
    return all, green
end

AddWorldStep('ground', function(w)
    if not Street.Plan(w) then return end
    local rules = Street.Rules()
    local lower = rules.lower
    --- No plants on a strip that wide, and no trees, boulders and wrecks of the wild so many metres further at both sides.
    local function Clear(line, width, beside) if w.clear then w:clear{ line = line, width = width, beside = beside } end end
    for _, g in ipairs(green) do
        local x, z = g.nz * g.long, -g.nx * g.long
        Clear({ g.x - x, 0, g.z - z, g.x + x, 0, g.z + z }, 0, g.wide)
    end
    for _, town in ipairs(w:towns()) do for _, q in ipairs(town.squares or {}) do
        if q.own and (rules.bare or {})[q.district] then for n = 1, 3, 2 do Clear({ q.x, q.y, q.z + n * T / 4, q.x + T, q.y, q.z + n * T / 4 }, 0, T / 4) end end
    end end
    for _, st in ipairs(all) do
        local l, k = st.line, st.k
        local first = st.first and (st.first.yard and -5 or st.first.reach) or 0
        local last = l.length - (st.last and (st.last.yard and -5 or st.last.reach) or 0)
        local function height(s) return Street.Height(st, s, lower) end
        -- everything but the strips with trees: those stay the grass that was there, a little of it under the kerbs
        local from = k.left
        local function Bed(left, right) Clear(Street.Places(l, first, last, (left + right) / 2, st.y), right - left, 0) end
        for _, p in ipairs(k) do if p[1] == 'trees' then Bed(from, p[2] + 0.3) from = p[3] - 0.3 end end
        Bed(from, k.right)
        Clear(Street.Places(l, first, last, (k.left + k.right) / 2, st.y), 0, (k.right - k.left) / 2 + 2)
        for _, p in ipairs(lower > 0 and Street.Lows(st, all) or {}) do
            w:shape{ line = Street.Places(l, p[1], p[2], (p[3] + p[4]) / 2, height), bed = p[4] - p[3] + 1, side = 1 / lower, blend = 0 }
        end
    end
    -- the ground gets the look of what lies on it, box by box: no wider than the street, and right where two of them meet
    Street.Boxes(all, lower, function(places, boxes)
        local line, strips, n = {}, {}, 0
        for _, b in ipairs(boxes) do
            b.surface = rules.paint[b.what]
            if b.surface then n = n + 1 strips[n] = b end
        end
        if n == 0 then return end
        n = 0
        for i = 1, #places, 4 do line[n + 1], line[n + 2], line[n + 3] = places[i], places[i + 1], places[i + 2] n = n + 3 end
        w:paint{ line = line, strips = strips, over = true }
    end)
end)
