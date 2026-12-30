-- Streets of towns (preset: streets = 'own'). Step 'towns': every square of a town, 150 by 150 m, gets streets of ours
-- in place of a piece of the game: one that runs on through the towns squares, others that end on it, a green in the
-- middle, courts and farms at the edge, and plots along all of them (w:tile). Step 'ground': the lanes are let into the
-- ground and painted. The models that lie over them come from server/streets.lua, out of the file 'streets'. What there
-- is to choose is in shared/streets.lua.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, ceil, max, min, pi, tan, acos = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil,
    math.max, math.min, math.pi, math.tan, math.acos
local T = 150
local NAMES, DX, DZ = { [0] = 'north', 'east', 'south', 'west' }, { [0] = 0, 1, 0, -1 }, { [0] = 1, 0, -1, 0 }

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end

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

--- The rules for the plots of a district, and whether small ones are among them; put together once, for they are asked
-- every few metres.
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
    local x0, y, z0 = town.squares[1].x, town.squares[1].y, town.squares[1].z
    for _, q in ipairs(town.squares) do
        q.arms, q.plots, q.parts, q.count, q.mx, q.mz = {}, {}, {}, {}, q.x + T / 2, q.z + T / 2
        at[(q.x - x0) / T * 4096 + (q.z - z0) / T] = q
    end
    --- The square of the town a place lies in. (v - v % 1 is floor(v), only quicker: this is asked tens of thousands of times.)
    local function Square(x, z)
        x, z = (x - x0) / T, (z - z0) / T
        return at[(x - x % 1) * 4096 + (z - z % 1)]
    end

    -- the ways in: a street begins exactly where the lanes of the road outside end
    local gates = {}
    for _, q in ipairs(town.squares) do
        for d = 0, 3 do
            if q[NAMES[d]] == 'road' then
                local sx, sz = q.mx + DX[d] * T / 2, q.mz + DZ[d] * T / 2
                local gate, best = { x = sx, z = sz, y = y }, 9
                for _, r in ipairs(laid) do
                    local l, n = r.line, #r.line
                    -- the begin and the end: its place and the one beside it
                    for _, e in ipairs{ { 1, 4, 1 }, { n - 2, n - 5, -1 } } do
                        local far = max(abs(l[e[1]] - sx), abs(l[e[1] + 2] - sz))
                        if n > 6 and far < best then
                            best = far
                            -- the way the road runs
                            local hx, hz = (l[e[2]] - l[e[1]]) * e[3], (l[e[2] + 2] - l[e[1] + 2]) * e[3]
                            local long, bands = sqrt(hx * hx + hz * hz), rules.outside[r.kind] and Street.Bands(rules.outside[r.kind])
                            -- the line of a road is the middle of all of it, ours the middle of its lanes
                            local aside = bands and -(bands.left + bands.right) / 2 or 0
                            gate = { x = l[e[1]] + hz / long * aside, z = l[e[1] + 2] - hx / long * aside, y = l[e[1] + 1],
                                road = r.kind, out = e[3] > 0 }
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
            local o = q[NAMES[d]] == 'street' and Square(q.mx + DX[d] * T, q.mz + DZ[d] * T)
            if o then
                local off = floor(random(-R.bend, R.bend) + 0.5)
                -- straight to the door of a large building (world/city.lua)
                if q.landmark or o.landmark then off = 0 end
                local e = { a = q, b = o, x = q.mx + DX[d] * T / 2 + DZ[d] * off, z = q.mz + DZ[d] * T / 2 + DX[d] * off,
                ends = {}, d = d, closed = q.shut and q.shut[d] }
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
    local busy, middle, best = { downtown = 0, commercial = 260, countrytown = 0, countryresidential = 320, residential = 420,
        industrial = 700, rural = 900, gateway = 1500 }, nil, 1e9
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
    for _, q in ipairs(town.squares) do         -- a better street goes to a large building, from the first through street on
        local o = q.landmark and q
        while o and back[o] and not back[o].through do
            local e = back[o]
            e.way = true
            o = e.a == o and e.b or e.a
        end
    end
    for _, e in ipairs(edges) do        -- some ways between squares stay shut, so there are ends and courts
        if not e.through and random() < (R.shut or 0) and not e.way and not e.closed then
            local seen, list = Reach(middle, e)
            if #list == #order then e.closed = true end
        end
        if not e.closed then
            local farm = e.a.district == 'rural' or e.b.district == 'rural'
            local kind = e.through and R.through or e.way and City.Rules().way or farm and R.farm or R.side
            e.kind = kind
            e.a.arms[#e.a.arms + 1] = { d = e.d, x = e.x, z = e.z, ux = -DX[e.d], uz = -DZ[e.d], edge = e, kind = kind }
            e.b.arms[#e.b.arms + 1] = { d = e.d + 2, x = e.x, z = e.z, ux = DX[e.d], uz = DZ[e.d], edge = e, kind = kind }
        end
    end

    -- pieces of street, one square at a time. An end is { edge = }, { gate = }, { on = piece, s =, side = } or { yard = true }
    local function Add(q, kind, curve, from, to, closed)
        local p = { q = q, kind = kind, k = Street.Kind(kind), curve = curve, first = from, last = to, closed = closed,
            line = Street.Line(curve, 3), joins = {} }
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
                local tx, tz, dx, dz = l.d[i], l.c[i], x - l.x[i], z - l.z[i]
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
        if #arms == 1 and q.landmark then City.Streets(q, arms[1], y, Add, End)
        elseif #arms == 1 then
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
                -- in the middle of what comes in
                x, z = ways[1] > 0 and x / ways[1] or q.mx, ways[2] > 0 and z / ways[2] or q.mz
                local k = radius * 0.5523
                on = Add(q, 'round', { x + radius, z, x + radius, z + k, x + k, z + radius, x, z + radius, x - k, z + radius, x - radius, z + k, x - radius, z,
                    x - radius, z - k, x - k, z - radius, x, z - radius, x + k, z - radius, x + radius, z - k, x + radius, z },
                nil, nil, true)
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
    -- the wall round the middle of the capital (world/wall.lua): where it goes, now that the streets are there
    local wall = Wall and Wall.Plan(town, y, Square, edges, gates)
    local function Within(q) return wall and q and wall.inside[q] or false end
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
                        for a = -1, wall and 1 or -2, 2 do        -- nor right through the wall
                            local r = a * (long / 2 + 8)
                            if Within(Square(x + nx * (deep + 10) + nz * r, z + nz * (deep + 10) - nx * r)) ~= Within(q) then c = c + 1000 end
                        end
                        if c < least then least, place = c, { q = q, on = on, s = s, side = side, x = x, z = z, nx = nx, nz = nz, long = long, deep = deep } end
                    end
                end
            end
        end
    end
    if place then
        local g, q, on = place, place.q, place.on
        -- each end leaves the street square to it, also where that one bends; a little further on both run side by side
        -- to the back of the green
        local edge, near, legs = on.k.side[g.side].far, 0, {}
        for i, s in ipairs{ g.s, g.s + g.long } do
            local x, z, h = Street.At(on.line, s)
            local cx, cz = x + cos(h) * g.side * (edge + 4), z - sin(h) * g.side * (edge + 4)
            local more = g.deep - (cx - g.x) * g.nx - (cz - g.z) * g.nz
            near = max(near, (x - g.x) * g.nx + (z - g.z) * g.nz)
            legs[i] = { from = { x, z }, turn = { cx, cz, 16 }, back = { cx + g.nx * more, cz + g.nz * more },
                at = (cx - g.x) * g.nz - (cz - g.z) * g.nx }
        end
        local a, b = legs[1], legs[2]
        Add(q, 'lane', Rounded({ a.from, a.turn, a.back, b.back, b.turn, b.from }, 9), { on = on, s = g.s, side = g.side }, { on = on, s = g.s + g.long, side = g.side })
        -- the green itself: away from the street, and along it
        local from, to, aside = edge + 1 + near, g.deep - 3, (a.at + b.at) / 2
        greens[#greens + 1] = { x = g.x + g.nx * (from + to) / 2 + g.nz * aside, z = g.z + g.nz * (from + to) / 2 - g.nx * aside,
            nx = g.nx, nz = g.nz,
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
            local st = { kind = p.kind, k = p.k, y = y, closed = p.closed, first = forward and begin.first or begin.last,
                mouths = {}, curve = nil }
            local here, onward = begin, forward
            while true do
                local c = onward and here.curve or Backwards(here.curve)
                here.street, here.onward = st, onward
                if not st.curve then st.curve = {} for i = 1, #c do st.curve[i] = c[i] end else for i = 3,
                    #c do st.curve[#st.curve + 1] = c[i] end end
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
    local function Near(l, x, z, from, to, closed)
        local X, Z, L, best, k = l.x, l.z, l.s, 1e18, 1
        local function Look(a, b, step)
            best = 1e18
            for i = a, b, step do
                local dx, dz = X[i] - x, Z[i] - z
                local d = dx * dx + dz * dz
                if d < best and L[i] >= from and L[i] <= to then best, k = d, i end
            end
        end
        if closed then Look(1, l.n, 1) else
            Look(1, l.n, 5)                                 -- a place on the line itself: roughly first, then beside that one
            Look(max(1, k - 5), min(l.n, k + 5), 1)
        end
        return L[k] + (x - X[k]) * l.d[k] + (z - Z[k]) * l.c[k]
    end
    --- The pavement and the cycle path of a street go on over the mouth of a lower one; two of a kind get round
    -- corners, and so do lanes of asphalt on a roundabout.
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
                local s = max(0, min(long, Near(on.line, x, z, own and name == 'first' and 40 or 0, own and name == 'last' and long - 40 or long, on.closed)))
                local side = e.on.onward and e.side or -e.side
                on.mouths[#on.mouths + 1] = { at = s, side = side, street = i, over = Over(on.k, st.k) }
                st[name] = { on = on.index, at = s, side = side, over = Over(on.k, st.k) }
            elseif e and e.edge then
                local o
                for _, x in ipairs(e.edge.ends) do if x[1].street ~= st then o = x[1].street end end
                -- the lower one gets from its profile to its own; turn: they run against each other
                if o and o.k.rank > st.k.rank then
                    local begins = abs(o.line.x[1] - e.edge.x) + abs(o.line.z[1] - e.edge.z) < 1
                    st[name] = { into = o.kind, turn = begins == (name == 'first') or nil }
                else st[name] = o and {} or { yard = true } end
            elseif e and e.gate then
                st[name] = { road = e.gate.road, y = e.gate.y, out = e.gate.out, gate = true }
            end
        end
    end
    -- where the streets and the greens are: places every few metres, x, z, x, z, by squares of 16 m
    local cells = {}
    local function Point(x, z)
        local key = floor(x / 16) * 65536 + floor(z / 16)
        local c = cells[key]
        if not c then c = { n = 0 } cells[key] = c end
        c[c.n + 1] = x c[c.n + 2] = z c.n = c.n + 2
    end
    --- A street: every four metres a place at both its edges, for nothing that is asked here fits between them; every
    -- two in a bend.
    local function Cover(st)
        local l, k = st.line, st.k
        local X, Z, C, D, n = l.x, l.z, l.c, l.d, l.n
        for q = 1, 2 do
            local a, last, c = q == 1 and k.left or k.right, nil, nil
            for i = 1, n do
                local cos, sin = C[i], D[i]
                if i % 2 == 1 or i == n or (cos > 0.05 or cos < -0.05) and (sin > 0.05 or sin < -0.05) then
                    local x, z = X[i] + cos * a, Z[i] - sin * a
                    local key = (x - x % 16) * 4096 + (z - z % 16) / 16         -- floor(x / 16) * 65536 + floor(z / 16)
                    if key ~= last then
                        c, last = cells[key], key
                        if not c then c = { n = 0 } cells[key] = c end
                    end
                    local m = c.n
                    c[m + 1] = x c[m + 2] = z c.n = m + 2
                end
            end
        end
        -- at a way in it is as wide as the road outside at first (Street.Ready): no house there either
        for q = 1, 2 do
            local e = q == 1 and st.first or q == 2 and st.last
            local outside = e and e.gate and (rules.outside or {})[e.road]
            if outside then
                outside = Street.Bands(outside)
                local left, right, long = outside.left, outside.right, min(30, l.length * 0.4)
                if (e.out or false) == (q == 1) then left, right = -right, -left end        -- that one runs the other way round
                for t = 0, long - 1, 3 do
                    local x, z, h = Street.At(l, q == 1 and t or l.length - t)
                    -- half of it as wide as outside: cyclists may cross to the other side there
                    local f = max(0, 2 * t / long - 1)
                    local a, b = left + (k.left - left) * f, right + (k.right - right) * f
                    if a < k.left - 0.5 then Point(x + cos(h) * a, z - sin(h) * a) end
                    if b > k.right + 0.5 then Point(x + cos(h) * b, z - sin(h) * b) end
                end
            end
        end
        for name, s in pairs{ first = 0, last = l.length } do
            if st[name] and st[name].yard then
                local x, z, h = Street.At(l, s)
                local way, c, d = s == 0 and -1 or 1, cos(h), sin(h)
                for _, q in ipairs{ min(-5, k.left), 0, max(5, k.right) } do for p = 0, 5, 5 do Point(x + d * p * way + c * q, z + c * p * way - d * q) end end
            end
        end
    end
    for i = first + 1, #streets do Cover(streets[i]) end
    for i = green0 + 1, #greens do
        local g = greens[i]
        for a = -g.long, g.long, g.long / 4 do for b = -g.wide, g.wide, g.wide / 3 do Point(g.x + g.nz * a + g.nx * b, g.z - g.nx * a + g.nz * b) end end
    end
    for _, q in ipairs(order) do if q.site then City.Taken(q, Point) end end
    if wall then Wall.Taken(wall, Point) end
    -- alleys: a lane into an empty block, with room for houses at both sides behind those along the street
    --- Asks whether a box beside a street is empty, from .. to metres out of its edge and `wide` metres to both sides.
    -- town: it must be ground of the town. What was in
    --- the way the last time comes first: six metres further on it mostly still is.
    local function Box(from, to, wide, town)
        -- streets lie on whole metres: what is right at its edge is not in the way, nor over the edge of the town
        from, to, wide = from + 0.01, to - 0.01, wide - 0.01
        local bx, bz, middle, half, corner, bad = 1e9, 1e9, (from + to) / 2, (to - from) / 2, { from, -wide, from, wide, to, -wide, to, wide }, 1
        return function(x, z, ox, oz, edge)
            local mx, mz = x + ox * (edge + middle), z + oz * (edge + middle)
            local dx, dz = bx - mx, bz - mz
            local a, b = dx * ox + dz * oz, dx * oz - dz * ox
            if a < half and a > -half and b < wide and b > -wide then return false end
            if town then
                for i = bad, bad + 6, 2 do          -- the corner that was outside the last time first
                    local k = i > 8 and i - 8 or i
                    a, b = edge + corner[k], corner[k + 1]
                    if not Square(x + ox * a + oz * b, z + oz * a - ox * b) then bad = k return false end
                end
            end
            local ex, ez = abs(ox) * half + abs(oz) * wide, abs(oz) * half + abs(ox) * wide
            local xa, xb, za, zb = mx - ex, mx + ex, mz - ez, mz + ez
            local z1, z2 = floor(za / 16), floor(zb / 16)
            for kx = floor(xa / 16) * 65536, floor(xb / 16) * 65536, 65536 do
                for k = kx + z1, kx + z2 do
                    local c = cells[k]
                    if c then for i = 1, c.n, 2 do
                        local px = c[i]
                        if px > xa and px < xb then
                            local pz = c[i + 1]
                            if pz > za and pz < zb then
                                dx, dz = px - mx, pz - mz
                                a, b = dx * ox + dz * oz, dx * oz - dz * ox
                                if a < half and a > -half and b < wide and b > -wide then bx, bz = px, pz return false end
                            end
                        end
                    end end
                end
            end
            return true
        end
    end
    -- the lane itself, its houses, beyond them those of the next streets, and one at its head that looks down it; and
    -- the same for small houses
    local Lane, Houses, Beyond, Head = Box(1, 44, 4, true), Box(46, 90, 46, true), Box(44, 130, 82), Box(91, 135, 16, true)
    local Small, Next, Front = Box(46, 74, 29, true), Box(44, 112, 64), Box(75, 102, 9, true)
    for i = first + 1, #streets do
        local st = streets[i]
        local l, k = st.line, st.k
        if k.rank > 0 and not st.closed then
            for side = -1, 1, 2 do
                local edge, s, till = side > 0 and k.right or -k.left, 26 + random(0, 20), l.length - 26
                while s < till do
                    local x, z, h = Street.At(l, s)
                    local ox, oz = cos(h) * side, -sin(h) * side
                    local q = Square(x + ox * (edge + 59.9), z + oz * (edge + 59.9))
                    local go = 6
                    if q and q.district ~= 'rural' and q.district ~= 'gateway' and max(abs(ox), abs(oz)) > 0.94 then
                        local clear = true
                        for n = 1, #st.mouths do
                            local m = st.mouths[n]
                            local off, room = m.at - s, m.side == side and 30 or 9
                            if off < room and off > -room then clear = false end
                        end
                        -- with no room for a house at its head, at the edge of a town, it stops between the front doors
                        -- of the last two
                        local deep = clear and (Houses(x, z, ox, oz, edge) and Beyond(x, z, ox, oz, edge) and (Head(x, z, ox, oz, edge) and 84 or 72)
                            or PlotRules(q.district).small and Small(x, z, ox, oz, edge) and Next(x, z, ox, oz, edge)
                                and (Front(x, z, ox, oz, edge) and 68 or 61))
                        if deep and Lane(x, z, ox, oz, edge) and random() < R.courts then
                            local far = edge + deep
                            local n = #streets + 1
                            local alley = { kind = 'lane', alley = true, k = Street.Kind('lane'), y = y, mouths = {},
                                town = town, index = n, last = { yard = true },
                                first = { on = i, at = s, side = side, over = true },
                                curve = { x, z, x + ox * far / 3, z + oz * far / 3, x + ox * far * 2 / 3, z + oz * far * 2 / 3,
                                    x + ox * far, z + oz * far } }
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
    return { R = R, random = random, middle = middle, order = order, Square = Square, first = first + 1, gates = gates, x = x0,
        y = y, z = z0, cells = cells, town = town, green = place and greens[#greens], wall = wall }
end

-- ---- plots ----

local OUT = { 0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6 }        -- from the middle to both ends
local FRONTS = { [true] = { [1] = 'west', [-1] = 'east' }, [false] = { [1] = 'south', [-1] = 'north' } }

--- The towns of the world. The game calls the edge of a village in the forest forest_rural: here it is rural, as elsewhere,
-- so it gets its farms and lanes.
function Street.Towns(w)
    local towns = w:towns()
    for _, town in ipairs(towns) do for _, q in ipairs(town.squares or {}) do
        if q.district == 'forest_rural' then q.district = 'rural' end
    end end
    return towns
end

local traded       -- where the traders of this world stand: [name] = { { x, z }, ... }
--- The trader for a place: of those there are fewest of the one whose nearest like is furthest away, or that of the biome.
local function Trader(w, random, x, z)
    local rules, names, best, least, far = Street.Rules().traders, {}, nil, nil, nil
    if P.traders ~= 'everywhere' then best = rules[w:biome(x, z) or ''] end
    for _, k in ipairs(best and {} or Own.Sorted(rules)) do names[#names + 1] = rules[k] end
    local turn = floor(random(0, #names))
    for i = 1, #names do
        local name, near = names[(i + turn) % #names + 1], 1e18
        local there = traded[name] or {}
        for _, p in ipairs(there) do near = min(near, (p[1] - x) ^ 2 + (p[2] - z) ^ 2) end
        if not best or #there < least or #there == least and near > far then best, least, far = name, #there, near end
    end
    if best then traded[best] = traded[best] or {} table.insert(traded[best], { x, z }) end
    return best
end

local function Plots(w, plan, streets)
    local rules, random, Square, cells = Street.Rules(), plan.random, plan.Square, plan.cells
    local least, taken, made, rows = cos(rules.askew * pi / 180), {}, 0, {}
    -- Where houses can stand in a row: a side of a street as long as it looks the same way. Along the row it is counted
    -- in whole metres, u, from 1 to hi; v[u] is how far out the street comes there, and grows away from it. across: the
    -- row runs north and v is x, else it runs east and v is z; sign: 1 when v grows with it, -1 when against it; base:
    -- what u is counted from. turns: where v goes up before and not after, or down before and not after.
    local function Row(st, across, sign, x, z, n)
        local r = { street = st, across = across, sign = sign, front = FRONTS[across][sign], v = {}, turns = {}, hi = 0 }
        r.far = sqrt((x / n - plan.middle.mx) ^ 2 + (z / n - plan.middle.mz) ^ 2) - st.k.rank * 150 - (st.alley and 1e6 or 0)
        r.x, r.z = x / n, z / n
        rows[#rows + 1] = r
        return r
    end
    --- One side of a stretch of street, from place a to place b of its line, where it runs about north (way 1), south
    -- (2), east (3) or west (4).
    local function Side(st, side, way, a, b)
        local l, edge = st.line, side > 0 and st.k.right or st.k.left
        local X, Z, C, D, step = l.x, l.z, l.c, l.d, 1
        local across, sign = way < 3, (way == 1 or way == 4) and side or -side
        if way == 2 or way == 4 then a, b, step = b, a, -1 end          -- u grows
        local v, turns, m, base, u0, v0, from, was, sx, sz = {}, {}, 0, nil, nil, nil, 1, 0, 0, 0
        for n = a, b, step do
            local x, z = X[n] + C[n] * edge, Z[n] - D[n] * edge
            sx, sz = sx + x, sz + z
            local u, e = x, z * sign
            if across then u, e = z, x * sign end
            if not base then
                base = ceil(u) - 1
                u = u - base
            else
                u = u - base
                local rise = (e - v0) / (u - u0)
                for k = from, u do v[k] = v0 + (k - u0) * rise end
                if was > 1e-9 and rise <= 1e-9 or was < -1e-9 and rise >= -1e-9 then turns[m + 1] = u0 - u0 % 1 turns[m + 2] = u0 - u0 % 1 + 1 m = m + 2 end
                from, was = u - u % 1 + 1, rise
            end
            u0, v0 = u, e
        end
        if from < 2 then return end
        local r = Row(st, across, sign, sx, sz, abs(b - a) + 1)
        r.v, r.turns, r.hi, r.base = v, turns, from - 1, base
    end
    for i = plan.first, #streets do
        local st = streets[i]
        local l, k = st.line, st.k
        local a, b = st.first and st.first.trim or 0, l.length - (st.last and st.last.trim or 0)
        if st.alley then a = a + 45 end         -- the houses of the street stand there
        local C, D, L, way, from = l.c, l.d, l.s, nil, 1
        for n = 1, l.n + 1 do
            local now
            if n <= l.n and L[n] >= a and L[n] <= b then
                local c, d = C[n], D[n]
                if c >= least then now = 1 elseif c <= -least then now = 2 elseif d >= least then now = 3 elseif d <= -least then now = 4 end
            end
            if now ~= way then
                if way then Side(st, -1, way, from, n - 1) Side(st, 1, way, from, n - 1) end
                way, from = now, n
            end
        end
        for _, e2 in ipairs{ st.first or false, st.last or false } do      -- a yard at its end: a house looks down the street
            if e2 and e2.yard then
                local x, z, h = Street.At(l, e2 == st.last and l.length or 0)
                if e2 ~= st.last then h = h + pi end
                local ox, oz = sin(h), cos(h)
                local across = abs(ox) > abs(oz)
                if max(abs(ox), abs(oz)) >= least then
                    local r = Row(st, across, (across and ox or oz) > 0 and 1 or -1, 2 * (x + ox * 5), 2 * (z + oz * 5), 2)
                    -- ten metres right across the end of the street
                    local u, e, lean = across and z + oz * 5 or x + ox * 5, (across and x + ox * 5 or z + oz * 5) * r.sign,
                        across and -oz / ox * r.sign or -ox / oz * r.sign
                    local half = 5 * (across and abs(ox) or abs(oz))
                    r.base, r.hi, r.yard, r.far = ceil(u - half) - 1, floor(u + half) - ceil(u - half) + 1, e2, r.far - 200
                    for q = 1, r.hi do r.v[q] = e + (r.base + q - u) * lean end
                end
            end
        end
    end
    table.sort(rows, function(p, q) if p.far ~= q.far then return p.far < q.far end if p.x ~= q.x then return p.x < q.x end return p.z < q.z end)

    --- The nearest and the furthest edge of the street from u = a to u = b.
    local function Range(r, a, b)
        local v, turns = r.v, r.turns
        local low, high = v[a], v[b]
        if low > high then low, high = high, low end
        for n = 1, #turns do
            local k = turns[n]
            if k > a and k < b then
                local e = v[k]
                if e < low then low = e elseif e > high then high = e end
            end
        end
        return low, high
    end
    --- What is in the way of a plot: the sides of a plot that has the place already, of a square that is not of the
    -- town, or of a place on a street. Nothing when it is free.
    local function InTheWay(x0, z0, x1, z1, across, home)
        local a0, a1, b0, b1 = (x0 - x0 % 50) / 50, (x1 - x1 % 50) / 50, (z0 - z0 % 50) / 50, (z1 - z1 % 50) / 50
        for a = a0, a1 do for b = b0, b1 do
            local list = taken[a * 65536 + b]
            if list then for i = 1, list.n do
                local p = list[i]
                if p[1] < x1 and x0 < p[3] and p[2] < z1 and z0 < p[4] then return p[1], p[2], p[3], p[4] end
            end end
        end end
        if x0 < home.x or x1 > home.x + T or z0 < home.z or z1 > home.z + T then for a = x0, x1 - 1, x1 - x0 - 1 do for b = z0, z1 - 1, z1 - z0 - 1 do
            if not Square(a, b) then
                a, b = a - (a - plan.x) % T, b - (b - plan.z) % T
                return a, b, a + T, b + T
            end
        end end end
        -- the places on the streets: from the end of the row back and from the middle of the plot out, so what is found
        -- is in the way for as long as can be
        a0, a1, b0, b1 = (x0 - x0 % 16) / 16, (x1 - x1 % 16) / 16, (z0 - z0 % 16) / 16, (z1 - z1 % 16) / 16
        local ka, kb = 65536, 1
        if across then a0, a1, b0, b1, ka, kb = b0, b1, a0, a1, 1, 65536 end
        x0, z0, x1, z1 = x0 - 0.5, z0 - 0.5, x1 + 0.5, z1 + 0.5
        local middle = b0 + floor((b1 - b0) / 2)
        for a = a1, a0, -1 do for i = 1, b1 - b0 + 1 do
            local c = cells[a * ka + (middle + OUT[i]) * kb]
            if c then for n = 1, c.n, 2 do
                local x = c[n]
                if x > x0 and x < x1 then
                    local z = c[n + 1]
                    if z > z0 and z < z1 then return x - 0.5, z - 0.5, x + 0.5, z + 0.5 end
                end
            end end
        end end
    end
    --- The sizes of a district, the likeliest mostly first.
    local function Order(sizes)
        local out, by = {}, {}
        for i = 1, #sizes do
            local s, k = sizes[i], i
            local e = random() ^ (1 / s[2])
            while k > 1 and by[k - 1] < e do out[k], by[k] = out[k - 1], by[k - 1] k = k - 1 end
            out[k], by[k] = s, e
        end
        return out
    end
    local function Build(home, x, z, wide, front, tags, name)
        home.plots[#home.plots + 1] = { x = x, z = z, size = wide, front = front, tags = tags, name = name }
        home.count[wide] = (home.count[wide] or 0) + 1
        made = made + 1
        local p = { x, z, x + wide, z + wide }
        for a = floor(x / 50), floor((x + wide) / 50) do for b = floor(z / 50), floor((z + wide) / 50) do
            local list = taken[a * 65536 + b]
            if not list then list = { n = 0 } taken[a * 65536 + b] = list end
            list.n = list.n + 1
            list[list.n] = p
        end end
    end
    --- Where a plot stands with its front at a street, `wide` metres from u on: x, z, its square and how far its front
    -- lies from the middle of that street's edge. Nothing past the row.
    local function Spot(r, u, wide, back)
        local m, hi = u + floor(wide / 2), r.hi
        if m < 1 or m > hi then return end
        local _, far = Range(r, u < 1 and 1 or u, u + wide > hi and hi or u + wide)
        local front = ceil(far + back - 0.01)
        local x, z = r.base + u, r.sign > 0 and front or -front - wide
        if r.across then x, z = z, x end
        return x, z, Square(x + wide / 2, z + wide / 2), front - r.v[m] - back
    end
    --- The free plot of 60 metres nearest to one of these places and less than `most` metres from it, outside the wall:
    -- its square, x, z, front. Good: which ones will do.
    local function Nearest(places, most, Good)
        local back, home, bx, bz, front = PlotRules('gateway').back, nil, nil, nil, nil
        local function Far(x, z)
            local far = 1e9
            for _, p in ipairs(places) do far = min(far, sqrt((x - p.x) ^ 2 + (z - p.z) ^ 2)) end
            return far
        end
        for _, r in ipairs(rows) do if r.hi > 0 and not r.yard and not r.street.alley and Far(r.x, r.z) - r.hi - 90 < most then for u = -14, r.hi, 3 do
            local x, z, q, gap = Spot(r, u, 60, back)
            if q and gap <= rules.gap and not (plan.wall and plan.wall.inside[q]) and (not Good or Good(q, x, z)) then
                local far = Far(x + 30, z + 30)
                if far < most and not InTheWay(x, z, x + 60, z + 60, r.across, q) then home, bx, bz, front, most = q, x, z, r.front, far end
            end
        end end end
        return home, bx, bz, front
    end
    -- the tall ones of the middle choose first (world/city.lua)
    local tall, parts = {}, {}
    if City.Middle then tall, parts = City.Middle(plan.town) end
    if tall[1] then
        local can, sizes = {}, {}
        for _, b in ipairs(tall) do
            local size, known = b.size or 60, false
            for _, s in ipairs(sizes) do if s == size then known = true end end
            if not known then sizes[#sizes + 1] = size end
        end
        for _, r in ipairs(rows) do if r.hi > 0 and not r.yard and not r.street.alley then
            for _, size in ipairs(sizes) do for u = -14, r.hi, 3 do
                local x, z, home, gap = Spot(r, u, size, PlotRules(parts[1]).back)
                if home and gap <= rules.gap then
                    for _, d in ipairs(parts) do
                        if home.district == d and not InTheWay(x, z, x + size, z + size, r.across, home) then
                            can[#can + 1] = { x = x, z = z, size = size, front = r.front, across = r.across, home = home,
                                more = r.street.k.rank * -25 }
                        end
                    end
                end
            end end
        end end
        City.Seats(plan.town, plan.green, tall, can, function(p) return not InTheWay(p.x, p.z, p.x + p.size, p.z + p.size, p.across, p.home) end,
            function(p, name) Build(p.home, p.x, p.z, p.size, p.front, nil, name) end)
    end
    -- and a post before every gate of the wall, on the nearest place there is for one (world/wall.lua)
    for _, o in ipairs(plan.wall and Wall.Posts(plan.wall) or {}) do
        local home, x, z, front = Nearest({ o }, Wall.Rules().postFar or 150)
        if home then Build(home, x, z, 60, front, nil, o.name) else Own.Detail(('wall: no place for %s before a gate'):format(o.name)) end
    end
    -- and its traders, not in one another's street
    local doors, own = plan.gates[1] and plan.gates or { { x = plan.middle.mx, z = plan.middle.mz } }, {}
    for _ = 1, Street.Of(rules.towns, plan.town.type).traders or 0 do
        local function Good(home, x, z)
            for _, o in ipairs(own) do if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < 300 ^ 2 then return false end end
            return home.district ~= 'downtown'
        end
        local home, x, z, front = Nearest(doors, 1e9, function(home, x, z) return home.district == 'gateway' and Good(home, x, z) end)
        if not home then home, x, z, front = Nearest(doors, 1e9, Good) end
        local name = home and Trader(w, random, x, z)
        if not name then break end
        own[#own + 1] = { x, z }
        Build(home, x, z, 60, front, nil, name)
    end
    local smallest = 1e9
    for _, D in pairs(rules.plots) do for _, p in ipairs(D.sizes or {}) do smallest = min(smallest, p[1]) end end
    --- Houses along a row, every three metres a try; fill: what is left behind and between those of the first time.
    local function March(r, fill)
        local v, hi, across, sign, base = r.v, r.hi, r.across, r.sign, r.base
        local start = across and plan.z or plan.x
        local u, order, of, wait = 1 - (r.yard and 60 or 15), nil, nil, {}
        local used, next = r.used or {}, 1
        if fill then u = used[1][2] end         -- before its first house nothing fitted, and there is not more room now
        r.used = used
        while u <= hi do
            if fill then
                while used[next] and u > used[next][1] - smallest do u = max(u, used[next][2]) next = next + 1 end
                if u > hi then break end
            end
            local go, at = 3, u + 18
            local out = v[at < 1 and 1 or at > hi and hi or at] + 20
            local q
            if across then q = Square(out * sign, base + at) else q = Square(base + at, out * sign) end
            if q then
                local D = PlotRules(q.district)
                if of ~= D or not order then of, order = D, Order(D.sizes) end
                local soon = u + T - (base + at - start) % T            -- up to the next square, for that may be of another kind
                for i = 1, #order do
                    local size = order[i]
                    if (wait[size] or u) <= u then
                        local wide, past = size[1], u + 3
                        local m = u + floor(wide / 2)
                        if m > hi or fill and wide > 42 then past = 1e9
                        elseif m >= 1 then
                            local x, z, home, gap = Spot(r, u, wide, D.back)
                            if gap <= rules.gap then
                                local x0, z0, x1, z1
                                local deep, near = 0, wide
                                if not home or home.district ~= q.district or (home.count[wide] or 0) >= (size.most or 99) then
                                    -- as long as its middle is in that square
                                    x0, z0 = x + wide / 2, z + wide / 2
                                    x0, z0 = x0 - (x0 - plan.x) % T, z0 - (z0 - plan.z) % T
                                    x1, z1, deep, near = x0 + T, z0 + T, wide / 2, wide / 2
                                else x0, z0, x1, z1 = InTheWay(x, z, x + wide, z + wide, across, home) end
                                if not x0 then
                                    Build(home, x, z, wide, r.front, size.tags)
                                    if r.yard then r.yard.door = true end          -- its front looks down the street
                                    if not fill then used[#used + 1] = { u, u + wide } end
                                    go, order = wide + floor(random(D.apart[1], D.apart[2]) + 0.5), nil
                                    break
                                end
                                -- what is in the way stays there until the row is past it: sure when that is so for the
                                -- nearest and for the furthest a house can stand on the way there
                                local till, c, d = (across and z1 or x1) - base - deep, across and x0 or z0, across and x1 or z1
                                if till > past then
                                    if sign < 0 then c, d = -d, -c end
                                    local low, high = Range(r, past < 1 and 1 or past > hi and hi or past, till + wide > hi and hi or floor(till + wide))
                                    if c < low + D.back - 0.01 + near and d > high + D.back + 1 + deep then past = till end
                                end
                            end
                        end
                        wait[size] = past
                    end
                    soon = min(soon, wait[size])
                end
                if order then go = max(3, 3 * ceil((soon - u) / 3)) end
            end
            u = u + go
        end
    end
    for _, r in ipairs(rows) do if r.hi > 0 then March(r) end end
    for _, r in ipairs(rows) do if r.hi > 0 and r.used[1] then March(r, true) end end
    return made
end

-- ---- what stands along the streets ----

local function Furniture(plan, streets, greens)
    -- everything of one block comes in the step 'ground', in world/furniture.lua
    local rules, random = Street.Rules(), plan.random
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

--- The file for the server: only what cannot be worked out again.
local function Save(w)
    local out = { version = 1, lower = Street.Rules().lower, streets = {}, greens = {}, sites = City.Sites and City.Sites(),
        walls = Wall and Wall.File() }
    for i, st in ipairs(all) do
        local s = { kind = st.kind, y = st.y, closed = st.closed, curve = {}, mouths = {} }
        for k = 1, #st.curve do s.curve[k] = Round(st.curve[k]) end
        for k, m in ipairs(st.mouths) do s.mouths[k] = { at = Round(m.at), side = m.side, street = m.street, over = m.over } end
        for _, name in ipairs{ 'first', 'last' } do
            local e = st[name]
            s[name] = e and { on = e.on, at = e.at and Round(e.at), side = e.side, over = e.over, into = e.into, turn = e.turn,
                yard = e.yard, road = e.road, gate = e.gate, out = e.out, y = e.y and Round(e.y),
                door = e.door, kind = e.kind, hand = e.hand, long = e.long, path = e.path, goal = e.goal } or nil
        end
        out.streets[i] = s
    end
    for i, g in ipairs(green) do out.greens[i] = { x = Round(g.x), z = Round(g.z), long = Round(g.long), wide = Round(g.wide),
            nx = Round(g.nx), nz = Round(g.nz), main = g.main } end
    w:save('streets', out)
end

AddWorldStep('towns', function(w)
    all, green, traded = {}, {}, {}
    local laid, plots, squares, towns = w:laid(), 0, 0, Street.Towns(w)
    if City.Choose then City.Sites({}) City.Choose(towns) end           -- where the largest buildings of the game come
    if Wall then Wall.All({}) end
    for _, town in ipairs(towns) do
        if town.type and #town.squares > 0 then
            local plan = Plan(w, town, laid, all, green)
            plots = plots + Plots(w, plan, all)
            Furniture(plan, all, green)
            if plan.wall then Wall.Parts(plan.wall, plan.Square) end
            for _, q in ipairs(town.squares) do
                local function Lay() w:tile{ x = q.x, z = q.z, plots = q.plots, parts = q.parts } end
                local named = false
                for _, p in ipairs(q.plots) do named = named or p.name ~= nil end
                if not named then Lay()
                    -- a Day8Core from before 0.7.259 knows no names here: those buildings come where the game puts them
                elseif not pcall(Lay) then
                    for _, p in ipairs(q.plots) do p.name = nil end
                    Lay()
                end
                squares = squares + 1
            end
        end
    end
    Save(w)
    local long = 0
    for _, st in ipairs(all) do long = long + st.line.length end
    print(('streets: %.1f km in the towns, with room for %d buildings'):format(long / 1000, plots))
    Own.Detail(('streets: %d of them in %d squares'):format(#all, squares))
end)

--- The streets and the greens of this world, ready to measure; nothing when it has none of ours.
function Street.Plan(w)
    if not all then         -- a world that was made before: out of its file
        local file = w:load('streets')
        if not file then return end
        all, green = file.streets, file.greens
        if City.Sites then City.Sites(file.sites or {}) end
        if Wall then Wall.All(file.walls or {}) end
        Street.Ready(all)
    end
    if Street.Decide and Street.Decide(w, all, green) then Save(w) end         -- how those end that go nowhere (world/ends.lua)
    return all, green
end

AddWorldStep('ground', function(w)
    if not Street.Plan(w) then return end
    local rules = Street.Rules()
    local lower = rules.lower
    --- No plants on a strip that wide, and no trees, boulders and wrecks of the wild so many metres further at both sides.
    local function Clear(line, width, beside) if w.clear and line[4] then
            w:clear{ line = line, width = width, beside = beside } end end
    for _, g in ipairs(green) do
        local x, z = g.nz * g.long, -g.nx * g.long
        Clear({ g.x - x, 0, g.z - z, g.x + x, 0, g.z + z }, 0, g.wide)
    end
    for _, town in ipairs(Street.Towns(w)) do for _, q in ipairs(town.squares or {}) do
        if q.own and (rules.bare or {})[q.district] then for n = 1, 3, 2 do
                Clear({ q.x, q.y, q.z + n * T / 4, q.x + T, q.y, q.z + n * T / 4 }, 0, T / 4) end end
    end end
    for _, st in ipairs(all) do
        local l, k = st.line, st.k
        local first = st.first and (st.first.yard and -Street.Deep(st.first) or st.first.reach) or 0
        local last = l.length - (st.last and (st.last.yard and -Street.Deep(st.last) or st.last.reach) or 0)
        -- everything but the strips with trees: those stay the grass that was there, a little of it under the kerbs
        local from = k.left
        local function Bed(left, right, beside) Clear(Street.Places(l, first, last, (left + right) / 2, st.y), right - left,
                beside) end
        for _, p in ipairs(k) do if p[1] == 'trees' then Bed(from, p[2] + 0.3, 0) from = p[3] - 0.3 end end
        Bed(from, k.right, from == k.left and 2 or 0)
        -- where it ends it is wider, and a path may go on from there
        for _, e in ipairs{ st.first or false, st.last or false } do if e and e.yard then
            local kind = Street.End(e)
            local deep, half = Street.Room(kind)
            local x, z = Street.Beyond(st, e, 0, 0)
            local x2, z2 = Street.Beyond(st, e, deep, 0)
            Clear({ x, st.y, z, x2, st.y, z2 }, 2 * half, 2)
            -- no crown of the wild over the bricks
            local x3, z3 = Street.Beyond(st, e, Street.Deep(e) + rules.wild, 0)
            Clear({ x, st.y, z, x3, st.y, z3 }, 0, (kind.circle and kind.circle[1] or max(5, -k.left, k.right)) + rules.wild)
            local way = e.path and (kind.path or kind.track)
            if way then
                local curve = Street.Line(e.path, 2)
                local line, wide = Street.Places(curve, 0, curve.length, 0, st.y), way[1]
                Clear(line, wide + 0.5, 1.5)
                local strips = kind.path and { { surface = way[4], x = 0, width = wide, from = 0, to = curve.length } }
                    or { { surface = way[4], x = 0.5 - wide / 2, width = 1, from = 0, to = curve.length },
                        { surface = way[4], x = wide / 2 - 0.5, width = 1, from = 0, to = curve.length } }
                w:paint{ line = line, strips = strips }
            end
        end end
        if from ~= k.left then Clear(Street.Places(l, first, last, (k.left + k.right) / 2, st.y), 0,
                (k.right - k.left) / 2 + 2) end
        -- and no crown of the wild over what people drive on
        local a, b = k.lanes[1], k.lanes[2]
        if k.low then a, b = -k.side[-1].inner, k.side[1].inner end
        Clear(Street.Places(l, first, last, (a + b) / 2, st.y), 0, (b - a) / 2 + rules.wild)
        -- where a road comes in from outside the lanes are as wide as those of that road
        for _, e in ipairs{ st.first or false, st.last or false } do if e and e.from and e.from.side then
            local x, z = Street.Beyond(st, e, rules.wild, 0)
            local x2, z2 = Street.Beyond(st, e, -(e.start or 0) - 1, 0)
            Clear({ x, st.y, z, x2, st.y, z2 }, 0, max(e.from.side[-1].lanes, e.from.side[1].lanes) + rules.wild)
        end end
        -- the same height all along it, but for a way in and the end of a street without kerbs
        local e1, e2 = st.first or {}, st.last or {}
        local function high(s) return Street.Height(st, s, lower) end
        local height = (e1.gate or e1.into or e2.gate or e2.into) and high or high(0)
        for _, p in ipairs(lower > 0 and Street.Lows(st, all) or {}) do
            -- never the hill beside the town, nor the road that comes in
            w:shape{ line = Street.Places(l, p[1], p[2], (p[3] + p[4]) / 2, height), bed = p[4] - p[3] + 1, side = 1 / lower,
                blend = 0, reach = 6, ends = 'flat' }
        end
    end
    if Wall then Wall.Ground(w) end        -- first the ground of the wall, for the streets go through it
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
    if City.Ground then City.Ground(w) end
end)
