-- The look of the streets in towns: asphalt and bricks, kerbs, pavements, cycle paths, places to park, humps, round corners, roundabouts and the way into a town,
-- laid as models along the lines world/streets.lua made (GetWorldFile('streets')). In the heights of the roads outside (server/roads.lua), so one goes on in the other.
-- What a street is made of, its surfaces and how far it is seen: shared/streets.lua, Config.Streets.
local file = GetWorldFile('streets')
if not file or (Config and Config.Roads == false) then return end

local sin, cos, sqrt, abs, floor, ceil, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil, math.max, math.min, math.pi
local atan2, asin = math.atan2 or math.atan, math.asin
local UP, LINE, WALK, KERB, FLAT = 0.05, 0.055, 0.138, 0.14, 0.04      -- metres over the ground of the lanes; FLAT: a street without kerbs, over its own ground
local THIN = 0.003       -- how thick paint is: a side of a centimetre always lies in its own shadow, a black edge along every line
local rules, all, lower = Street.Rules(), file.streets, file.lower or 0.08

-- the surfaces of the game, when this Day8Core knows them
local names = { concrete = true, metal = true, wood = true, asphalt = true, white = true, red = true, yellow = true }
if GetGameSurfaces then for _, s in ipairs(GetGameSurfaces()) do names[s.name] = true end end
local function Surface(what)
    local list = rules.look[what]
    for _, name in ipairs(type(list) == 'table' and list or { list }) do if names[name] then return name end end
    return 'concrete'
end
local ASPHALT, RED, PAVE, EDGE, BRICK, PARK, HUMP, WHITE, SIGN = Surface('lane'), Surface('cycle'), Surface('pavement'), Surface('kerb'), Surface('brick'), Surface('parking'), Surface('hump'), Surface('line'), Surface('sign')

-- ---- boxes ----

--- A band from x1 to x2 over the metres m1 to m2; at m2 it lies from x3 to x4.
local function Band(b, material, x1, x2, top, m1, m2, x3, x4)
    x3, x4 = x3 or x1, x4 or x2
    if m2 - m1 < 0.03 or x2 - x1 < 0.03 and x4 - x3 < 0.03 then return end
    local x, far, wide, wide2 = (x1 + x2) / 2, (x3 + x4) / 2, max(0.03, x2 - x1), max(0.03, x4 - x3)
    b[#b + 1] = { material = material, x = x, x2 = far ~= x and far or nil, width = wide, width2 = wide2 ~= wide and wide2 or nil, top = top, height = material == WHITE and THIN or 0.2, from = m1, to = m2 }
end
local function Dashes(b, x, width, m1, m2, every, long)
    if m2 - m1 > long then b[#b + 1] = { material = WHITE, x = x, width = width, top = LINE, height = THIN, from = m1 + long / 2, to = m2 - long / 2, every = every, long = long } end
end
--- What is left of m1 to m2 without the holes { from, to }; round: metres of a street that ends where it begins.
local function Without(m1, m2, holes, round, each)
    local list = {}
    for _, h in ipairs(holes) do for n = round and -1 or 0, round and 1 or 0 do list[#list + 1] = { h[1] + n * (round or 0), h[2] + n * (round or 0) } end end
    table.sort(list, function(p, q) return p[1] < q[1] end)
    for _, h in ipairs(list) do
        if h[2] > m1 and h[1] < m2 then
            if h[1] - m1 > 0.05 then each(m1, h[1]) end
            m1 = max(m1, h[2])
        end
    end
    if m2 - m1 > 0.05 then each(m1, m2) end
end

-- All streets of a map are seconds of work: it is done in small pieces, so the game goes on. Nobody there yet: longer ones.
local busy, slice = 0, 0.004
function Street.Rest()
    if (os.clock() or 0) - busy < slice then return end
    Wait(0)
    slice = #GetPlayers() == 0 and 0.025 or 0.004
    busy = os.clock() or 0
end

local lines, boxes = 0, 0
local function Lay(places, b, range, closed)
    if #b == 0 or #places < 8 then return end
    local made, why = PlaceTrackLine(places, { track = false, tolerance = 0.02, closed = closed or nil, range = range, build = b })
    if not made then print('streets: a line cannot be laid: ' .. tostring(why)) return end
    lines, boxes = lines + 1, boxes + #b
    Street.Rest()
end
--- A short straight line from a place in a direction (h, radians), climbing from y1 to y2.
local function Short(x, z, h, long, y1, y2, b)
    local yaw = (h * 180 / pi) % 360
    Lay({ x, y1, z, yaw, x + sin(h) * long, y2, z + cos(h) * long, yaw }, b, rules.range[3])
end
local function Lanes(k) for _, p in ipairs(k) do if p[1] == 'brick' then return BRICK end end return ASPHALT end

--- How much wider a ramp over the grass beside a street is at the lanes, at both sides; side: what Street.Side gave of that street.
local function Slope(side) return side.trees and side.trees[1] >= side.low - 0.01 and min(1.5, side.trees.wide) or 0 end
--- The kerb of a mouth from t1 to t2: none where the cycle path of the other street crosses, and level with the lanes where its pavement does. each(t1, t2, top)
local function Curb(e, t1, t2, each)
    local a = not e.bend and all[e.on].k.side[e.side] or {}
    local cuts = { { t1, KERB } }
    if a.track then cuts[2] = { a.track[1] - 0.12, false } cuts[3] = { a.track[2] + 0.12, a.pavement and UP + 0.012 or KERB } end
    if a.pavement then cuts[#cuts + 1] = { a.pavement[2] + 0.1, KERB } end
    for i, c in ipairs(cuts) do
        local p, q = max(t1, c[1]), min(t2, cuts[i + 1] and cuts[i + 1][1] or 1e9)
        if c[2] and q - p > 0.05 then each(p, q, c[2]) end
    end
end

-- ---- a street: all of it that lies along its own line ----

local NONE = { way = 1, start = 0, reach = 0, trim = 0 }

local function Own(st)
    local k, l, long, b = st.k, st.line, st.line.length, {}
    local ends = st.closed and {} or { st.first or NONE, st.last or NONE }
    local top, made, under = k.flat and FLAT or UP, Lanes(k), 0.0015 * (4 - min(4, k.rank))       -- where two pavements overlap the lower street lies a little lower
    local begin, finish = 0, long
    for i, e in ipairs(ends) do
        local t = e.corner and min(e.corner[-1].t0, e.corner[1].t0) - 0.3 or e.yard and -5 or e.reach
        if i == 1 then begin = t else finish = long - t end
    end
    --- In metres along the street, and in metres t of one of its ends; q (-1 left, 1 right) with metres away from the middle.
    local function Put(material, x1, x2, high, s1, s2, x3, x4) Band(b, material, x1, x2, high, s1 - begin, s2 - begin, x3, x4) end
    local function PutSide(material, q, p1, p2, high, s1, s2) if q > 0 then Put(material, p1, p2, high, s1, s2) else Put(material, -p2, -p1, high, s1, s2) end end
    local function End(e, material, x1, x2, high, t1, t2, x3, x4)
        if e.way > 0 then Put(material, x1, x2, high, t1, t2, x3, x4) else Put(material, x3 or x1, x4 or x2, high, long - t2, long - t1, x1, x2) end
    end
    local function EndSide(e, material, q, p1, p2, high, t1, t2, p3, p4)
        p3, p4 = p3 or p1, p4 or p2
        if q > 0 then End(e, material, p1, p2, high, t1, t2, p3, p4) else End(e, material, -p2, -p1, high, t1, t2, -p4, -p3) end
    end
    --- White blocks beside each other over the lanes: a zebra, or the teeth of who gives way.
    local function Blocks(e, q, p1, p2, t1, t2, every, wide) for p = p1 + wide / 2, p2 - wide / 2 + 0.01, every do EndSide(e, WHITE, q, p - wide / 2, p + wide / 2, LINE, t1, t2) end end

    -- where every part begins, from both ends: [1] and [2], and what is special there
    local lanes, reds, dashes = { 0, 0 }, { 0, 0 }, { 0, 0 }
    local kerbs, walks = { [-1] = { 0, 0 }, [1] = { 0, 0 } }, { [-1] = { 0, 0 }, [1] = { 0, 0 } }
    for i, e in ipairs(ends) do
        local function Both(list, t) list[-1][i], list[1][i] = t, t end
        lanes[i], reds[i], dashes[i] = e.start, e.start, e.start + 2
        Both(kerbs, e.start) Both(walks, e.start)
        if e.yard then
            End(e, BRICK, -5, 5, k.low and FLAT + lower - 0.004 or FLAT - 0.004, -5, 0.6)
        elseif e.over then
            lanes[i], reds[i] = e.reach, e.trim
            Both(kerbs, e.trim - 0.03) Both(walks, e.reach)
        elseif e.corner then
            local A = all[e.on]
            local a, t0 = A.k.side[e.side], min(e.corner[-1].t0, e.corner[1].t0)
            local function Wide(t) return e.x[-1] - Street.Flare(e, -1, t) - 0.12, e.x[1] + Street.Flare(e, 1, t) + 0.12 end       -- a little under the kerb
            local x1, x2 = Wide(t0)
            local last = t0
            End(e, made, x1, x2, UP - 0.008, t0 - 0.3, t0)
            for _, f in ipairs{ 0.03, 0.1, 0.22, 0.4, 0.65, 1 } do
                local t = t0 + (e.start - t0) * f
                local x3, x4 = Wide(t)
                End(e, made, x1, x2, UP - 0.008, last, t, x3, x4)
                x1, x2, last = x3, x4, t
            end
            for q = -1, 1, 2 do
                kerbs[q][i] = e.corner[q].t
                if e.swell == 0 and not e.bend and e.trim + 0.2 > e.corner[q].t then
                    local w = abs(e.x[q])
                    Curb(e, e.corner[q].t, e.trim + 0.2, function(t1, t2, high) EndSide(e, EDGE, q, w, w + 0.2, high, t1, t2) end)
                    kerbs[q][i] = e.trim + 0.2
                end
                walks[q][i] = e.bend and e.corner[q].t or e.reach
            end
            reds[i] = e.edge + 1.2
            if e.swell > 0 then
                local far = e.trim + 16
                End(e, made, e.x[-1], e.x[1], UP, e.start, e.trim + 4)
                End(e, made, e.x[-1], e.x[1], UP, e.trim + 4, far, k.lanes[1], k.lanes[2])
                lanes[i], dashes[i] = far, e.trim + 10
                for q = -1, 1, 2 do
                    local w = abs(e.x[q])
                    Curb(e, e.corner[q].t, e.trim + 4, function(t1, t2, high) EndSide(e, EDGE, q, w, w + 0.2, high, t1, t2) end)
                    EndSide(e, EDGE, q, w, w + 0.2, KERB, e.trim + 4, far, k.side[q].low, k.side[q].low + 0.2)
                    kerbs[q][i] = far
                    EndSide(e, EDGE, q, 0, 0.9, KERB, e.trim + 1.7, e.trim + 5)
                    EndSide(e, EDGE, q, 0, 0.9, KERB, e.trim + 5, e.trim + 9, 0, 0.3)
                end
            end
            if not e.bend and a.pavement then         -- cyclists and walkers of the other street cross here
                local come = -e.way                    -- the side of who drives towards the other street
                Blocks(e, -1, 0.25, -e.x[-1] - 0.25, a.pavement[1] + 0.15, a.pavement[2] - 0.15, 1, 0.5)
                Blocks(e, 1, 0.25, e.x[1] - 0.25, a.pavement[1] + 0.15, a.pavement[2] - 0.15, 1, 0.5)
                Blocks(e, come, e.swell > 0 and 1 or 0.2, abs(e.x[come]) - 0.2, e.trim + 0.5, e.trim + 1.2, 0.6, 0.36)
                if a.track and a.track[1] - e.edge > 1.8 then
                    Blocks(e, come, 0.2, abs(e.x[come]) + 0.4, e.edge + 0.4, e.edge + 1.1, 0.6, 0.36)
                    Blocks(e, -come, 0.2, abs(e.x[-come]) - 0.1, a.track[1] - 1, a.track[1] - 0.3, 0.6, 0.36)
                end
            end
        elseif e.cross then
            -- the way into a town: lanes apart round an island, where the cyclists of a path for both directions cross to their own side
            local f, W, c1, c2, far = e.from, e.wide, e.cross[1], e.cross[2], e.start
            local w1, w2 = f.side[-1].lanes + 0.4, f.side[1].lanes + 0.4
            local merge = k.side[-1].cycle.low or k.side[1].cycle.low
            End(e, made, -w1, w2, UP, 0, 7, -W, W)
            End(e, made, -W, W, UP, 7, 21)
            End(e, made, -W, W, UP, 21, far, -k.side[-1].inner, k.side[1].inner)
            for q = -1, 1, 2 do
                local w, n = q < 0 and w1 or w2, k.side[q]
                EndSide(e, EDGE, q, w + (W - w) * 5 / 7, w + (W - w) * 5 / 7 + 0.2, KERB, 5, 7, W, W + 0.2)
                EndSide(e, EDGE, q, W, W + 0.2, KERB, 7, c1 - 0.2)
                EndSide(e, EDGE, q, W, W + 0.2, KERB, c2 + 0.2, 21)
                if not merge then EndSide(e, EDGE, q, W, W + 0.2, KERB, 21, far, n.inner, n.inner + 0.2) end
                kerbs[q][i], walks[q][i] = merge and far + 1 or far, merge and far + 1 or q == e.path and 21 or c2 + 0.5
                EndSide(e, EDGE, q, 0, 0.3, KERB, 7.4, 8.4, 0, 0.85) EndSide(e, EDGE, q, 0, 0.85, KERB, 8.4, c1 - 0.3)
                EndSide(e, EDGE, q, 0, 0.85, KERB, c2 + 0.3, 19) EndSide(e, EDGE, q, 0, 0.85, KERB, 19, 20, 0, 0.3)
                EndSide(e, RED, q, 0, merge and W + 0.9 or n.track[1] + 0.3, UP + 0.003, c1, c2)
                Blocks(e, q, 0.3, W - 0.2, c2 + 0.6, c2 + 1.3, 0.6, 0.36)
            end
            dashes[i] = far
        elseif e.from and e.start > 0 then
            -- from one profile to another
            local f, far = e.from, e.start
            End(e, made, f.lanes[1], f.lanes[2], top, 0, far, k.lanes[1], k.lanes[2])
            for q = -1, 1, 2 do
                local o, n = f.side[q], k.side[q]
                local late = far * 0.4
                if o.cycle and o.cycle.low then
                    if n.cycle and n.cycle.low then EndSide(e, RED, q, o.cycle[1], o.cycle[2], UP, 0, far, n.cycle[1], n.cycle[2])
                    elseif not n.track then EndSide(e, RED, q, o.cycle[1], o.cycle[2], UP, 0, far, n.lanes, n.lanes) end
                end
                if k.low then
                    local open = o.track and not n.track or o.cycle and o.cycle.low and n.track         -- cyclists cross the kerb
                    if o.pavement and not open then EndSide(e, EDGE, q, o.low, o.low + 0.2, KERB, 0, far, n.inner, n.inner + 0.2)
                    elseif not open then EndSide(e, EDGE, q, n.inner, n.inner + 0.2, KERB, late, far) end
                    if n.pavement then
                        local p = n.parking and n.inner or n.pavement[1]
                        if o.pavement then EndSide(e, PAVE, q, o.pavement[1] + (o.beside and 0.2 or 0), o.pavement[2], WALK - under, 0, far, p + (n.beside and 0.2 or 0), n.pavement[2])
                        else EndSide(e, PAVE, q, p + (n.beside and 0.2 or 0), n.pavement[2], WALK - under, late, far) end
                    end
                end
            end
        end
        if e.gate and rules.sign then           -- a town sign: blue with a white edge, for who comes in
            local q, o = e.way, e.from and e.from.side[e.way]
            local x = max(e.wide or k.side[q].low, o and (o.shoulder and o.far or o.low) or 0) + 1.4       -- beside the asphalt of the road outside too
            local function Board(material, wide, high, tall, t) local m = e.way > 0 and t or long - t b[#b + 1] = { material = material, x = q * x, width = wide, top = high, height = tall, from = m - begin, to = m - begin, every = 1, long = 0.05 } end
            for _, p in ipairs{ -0.6, 0.6 } do b[#b + 1] = { material = 'metal', x = q * x + p, width = 0.07, top = 2.1, height = 2.2, from = (e.way > 0 and 3.6 or long - 3.6) - begin, to = (e.way > 0 and 3.6 or long - 3.6) - begin, every = 1, long = 0.07 } end
            Board(WHITE, 1.7, 2.3, 0.62, 3.53) Board(SIGN, 1.62, 2.26, 0.54, 3.5)
        end
    end

    -- what goes on from one end to the other
    Put(made, k.lanes[1], k.lanes[2], top, lanes[1], long - lanes[2])
    local before
    for _, p in ipairs(k) do             -- between two lanes
        if p[1] == 'lane' and before and not st.closed then Dashes(b, p[2], 0.14, dashes[1] - begin, long - dashes[2] - begin, 9, 3) end
        before = p[1] == 'lane'
    end
    local round = st.closed and long or nil
    for q = -1, 1, 2 do
        local d, over, curb, path = k.side[q], {}, {}, {}
        for _, m in ipairs(st.mouths) do
            if m.side == q then
                if m.over then
                    local more = Slope(d)
                    over[#over + 1] = { m.from, m.to } curb[#curb + 1] = { m.from - more, m.to + more }
                else curb[#curb + 1] = { m.from, m.to } path[#path + 1] = m.walk end
            end
        end
        local s1, s2 = kerbs[q][1], long - kerbs[q][2]
        if d.cycle and d.cycle.low then
            PutSide(RED, q, d.cycle[1], d.cycle[2], UP, reds[1], long - reds[2])
            Dashes(b, q * d.cycle[1], 0.12, reds[1] - begin, long - reds[2] - begin, 3, 1.5)
        end
        if d.apron then
            PutSide(BRICK, q, d.apron[1], d.apron[2], 0.1, 0, long) PutSide(EDGE, q, d.apron[2], d.apron[2] + 0.2, 0.2, 0, long)
        elseif k.low then
            local bays = {}
            if d.parking and d.parking.low then
                -- places to park, and between them the pavement comes up to the lanes
                bays = Street.Bays(st, q)
                for _, p in ipairs(bays) do
                    PutSide(PARK, q, d.parking[1], d.parking[2], UP, p[1], p[2])
                    PutSide(EDGE, q, d.low, d.low + 0.2, KERB, p[1], p[2])
                    if p[2] - p[1] > 8 then b[#b + 1] = { material = WHITE, x = q * d.parking.middle, width = d.parking.wide, top = LINE, height = THIN, from = p[1] + 5.5 - begin, to = p[2] - 3 - begin, every = 5.5, long = 0.1 } end
                end
                for _, m in ipairs(over) do PutSide(made, q, d.parking[1], d.parking[2], UP - 0.002, m[1], m[2]) end
            end
            local holes = {}
            for _, h in ipairs(curb) do holes[#holes + 1] = h end
            for _, h in ipairs(bays) do holes[#holes + 1] = h end
            Without(s1, s2, holes, round, function(m1, m2)
                PutSide(EDGE, q, d.inner, d.inner + 0.2, KERB, m1, m2)
                if d.inner < d.low then PutSide(PAVE, q, d.inner + 0.2, d.low + 0.2, WALK - under - 0.001, m1, m2) end
            end)
        end
        if d.pavement then
            local p1, p2, w1, w2 = d.pavement[1], d.pavement[2], walks[q][1], long - walks[q][2]
            if d.beside then       -- the kerb takes the first of it, and at a mouth there is a ramp
                Without(w1, w2, path, round, function(m1, m2) PutSide(PAVE, q, p1 + 0.6, p2, WALK - under, m1, m2) end)
                local holes = {}
                for _, h in ipairs(path) do holes[#holes + 1] = h end
                for _, h in ipairs(over) do holes[#holes + 1] = h end
                Without(w1, w2, holes, round, function(m1, m2) PutSide(PAVE, q, p1 + 0.2, p1 + 0.6, WALK - under, m1, m2) end)
            else Without(w1, w2, path, round, function(m1, m2) PutSide(PAVE, q, p1, p2, WALK - under, m1, m2) end) end
        end
    end
    local function high(s) return Street.Height(st, s, lower) end
    local flat = true            -- the ground under it goes up or down only at a way in and where the kind of street changes
    for _, e in ipairs(ends) do if e.gate or e.into then flat = false end end
    Lay(Street.Places(l, begin, finish, 0, flat and high(long / 2) or high, true), b, k.rank >= 2 and rules.range[1] or rules.range[2], st.closed)
end

-- ---- cycle paths beside a street: a line of their own, for they come down to the lanes where they cross a mouth and bend where the profile changes ----

--- knots: { s, x, wide }, in order of s: metres along the street, to its right, and how wide; high(s): 0 where the path lies on the lanes, 1 where it lies beside them.
local function Track(st, knots, high)
    local l, stops = st.line, {}
    local s1, s2 = knots[1][1], knots[#knots][1]
    if s2 - s1 < 0.6 then return end
    local function Shape(s)
        local i = 1
        while i < #knots - 1 and knots[i + 1][1] <= s do i = i + 1 end
        local a, c = knots[i], knots[i + 1]
        local t = max(0, min(1, (s - a[1]) / max(1e-6, c[1] - a[1])))
        return a[2] + (c[2] - a[2]) * t * t * (3 - 2 * t), a[3] + (c[3] - a[3]) * t
    end
    local function Stop(s) if s >= s1 and s <= s2 then stops[#stops + 1] = s end end
    Stop(s1) Stop(s2)
    for i = 1, l.n do Stop(l.s[i]) end
    for i, p in ipairs(knots) do
        Stop(p[1])
        local c = knots[i + 1]
        if c and abs(c[2] - p[2]) > 0.05 then for n = 1, floor(c[1] - p[1]) do Stop(p[1] + n) end end
    end
    for _, m in ipairs(st.mouths) do if m.track then for _, s in ipairs{ m.track[1] - 1.5, m.track[1], m.track[2], m.track[2] + 1.5 } do Stop(st.closed and s % l.length or s) end end end
    table.sort(stops)
    local places, metres, m, px, pz, last = {}, {}, 0, nil, nil, -1e9
    for i, s in ipairs(stops) do
        if i % 8 == 0 then Street.Rest() end
        if s - last > 0.3 or i == #stops then
            if i == #stops and s - last <= 0.3 and #places > 4 then for _ = 1, 4 do places[#places] = nil end metres[#metres] = nil m = metres[#metres] and metres[#metres][2] or 0 px, pz = places[#places - 3], places[#places - 1] end
            local x, z, h = Street.At(l, s)
            local aside = Shape(s)
            local bend = (Shape(min(s2, s + 0.2)) - Shape(max(s1, s - 0.2))) / (min(s2, s + 0.2) - max(s1, s - 0.2))
            x, z = x + cos(h) * aside, z - sin(h) * aside
            if px then m = m + sqrt((x - px) ^ 2 + (z - pz) ^ 2) end
            local n = #places
            places[n + 1], places[n + 2], places[n + 3], places[n + 4] = x, high(s), z, ((h + atan2(bend, 1)) * 180 / pi) % 360
            metres[#metres + 1] = { s, m }
            px, pz, last = x, z, s
        end
    end
    local function Metre(s)
        for i = 2, #metres do if metres[i][1] >= s then local a, c = metres[i - 1], metres[i] return a[2] + (c[2] - a[2]) * (s - a[1]) / max(1e-6, c[1] - a[1]) end end
        return m
    end
    local b, from = {}, 1
    for i = 2, #knots do
        if i == #knots or abs(knots[i + 1][3] - knots[i][3]) > 0.01 or abs(knots[i][3] - knots[from][3]) > 0.01 then
            local w1, w2, m1, m2 = knots[from][3] / 2, knots[i][3] / 2, Metre(knots[from][1]), Metre(knots[i][1])
            Band(b, RED, -w1, w1, 0, m1, m2, -w2, w2)
            Band(b, EDGE, -w1 - 0.12, -w1, 0.012, m1, m2, -w2 - 0.12, -w2) Band(b, EDGE, w1, w1 + 0.12, 0.012, m1, m2, w2, w2 + 0.12)
            from = i
        end
    end
    Lay(places, b, rules.range[1], st.closed)
end

local function Tracks(st)
    local k, long = st.k, st.line.length
    local ends = st.closed and {} or { st.first or NONE, st.last or NONE }
    for q = -1, 1, 2 do
        local n = k.side[q]
        local mine = n.track
        local first, last, lift = {}, {}, {}        -- its knots at both ends; lift: where it lies over a pavement
        for i, e in ipairs(ends) do
            local list, o = {}, e.from and e.from.side[q]
            local function Knot(t, p, wide) list[#list + 1] = { Street.Along(st, e, t), q * p, wide } end
            if e.cross then
                local W, own = e.wide, mine or nil
                local p = own and own.middle or W + 1.6           -- beside the lanes, until it comes to them in a street with lanes for cyclists
                if q == e.path then Knot(0, o.track.middle, o.track.wide) Knot(10.5, p + 0.4, 2.8) Knot(e.cross[2] + 0.5, p + 0.3, 2.6) Knot(20, p, 2)
                else Knot(e.cross[1], p, 2) end
                if not own then
                    if q ~= e.path then Knot(19, p, 2) end
                    Knot(e.start, n.cycle.middle, n.cycle.wide)
                end
            elseif o and e.start > 0 then
                if o.track then Knot(0, o.track.middle, o.track.wide) elseif mine and o.cycle then Knot(0, o.cycle.middle, o.cycle.wide) elseif mine then Knot(e.start * 0.4, mine.middle, mine.wide) end
                if mine then Knot(e.start, mine.middle, mine.wide)
                elseif o.track then Knot(e.start, n.cycle and n.cycle.middle or max(0.8, n.lanes - o.track.wide / 2), n.cycle and n.cycle.wide or o.track.wide) end
            elseif mine then
                local a = e.corner and all[e.on].k.side[e.side]
                if a and a.track then
                    Knot(a.track[2] - 0.05, mine.middle, mine.wide)
                    lift[#lift + 1] = { min(Street.Along(st, e, 0), Street.Along(st, e, e.trim + 0.4)), max(Street.Along(st, e, 0), Street.Along(st, e, e.trim + 0.4)) }
                else Knot(e.over and e.reach or e.bend and e.start or e.trim, mine.middle, mine.wide) end
            end
            if i == 1 then first = list else for n = #list, 1, -1 do last[#last + 1] = list[n] end end
        end
        --- How high it lies: beside the lanes a little under the pavement, on them just over the asphalt.
        local dips = {}
        for _, m in ipairs(st.mouths) do
            if m.side == q and m.track then for turn = st.closed and -1 or 0, st.closed and 1 or 0 do dips[#dips + 1] = { m.track[1] + turn * long, m.track[2] + turn * long } end end
        end
        local function High(s)
            local up = 1
            for i = 1, #dips do
                local a, c = dips[i][1] - s, s - dips[i][2]
                if a < 1.5 and c < 1.5 then up = min(up, max(0, max(a, c) / 1.5)) end
            end
            local base = Street.Height(st, s, lower)
            local on, beside = base + LINE, st.y - lower + WALK - 0.006
            for i, e in ipairs(ends) do
                local t = i == 1 and s or long - s
                if e.gate and e.y and t < 20 then beside = e.y + UP + 0.004 + (beside - e.y - UP - 0.004) * max(0, t) / 20 end
                if e.from and not mine and t < e.start then up = min(up, max(0, min(1, (e.start - 4 - t) / 3))) end       -- down to the lanes
                if e.from and mine and not e.cross and e.from.side[q].cycle and e.from.side[q].cycle.low and t < e.start then up = min(up, max(0, min(1, (t - e.start + 6) / 3))) end
            end
            for _, p in ipairs(lift) do if s > p[1] and s < p[2] then beside = beside + 0.012 end end
            return on + (beside - on) * up
        end
        if st.closed then
            if mine then Track(st, { { 0, q * mine.middle, mine.wide }, { long, q * mine.middle, mine.wide } }, High) end
        elseif mine then
            local knots = {}
            for _, p in ipairs(first) do knots[#knots + 1] = p end
            for _, p in ipairs(last) do knots[#knots + 1] = p end
            Track(st, knots, High)
        else
            if #first > 1 then Track(st, first, High) end
            if #last > 1 then Track(st, last, High) end
        end
    end
end

-- ---- where streets meet ----

--- The round corners of a mouth: the kerb goes round, and in a street with the pavement right beside the lanes that does too.
local function Corners(st, e)
    local on = all[e.on]
    for q = -1, 1, 2 do
        local c = e.corner[q]
        local a1, a2 = atan2(c.ax - c.x, c.az - c.z), atan2(c.bx - c.x, c.bz - c.z)
        local turn = (a2 - a1 + pi) % (2 * pi) - pi
        local n, places = max(2, ceil(abs(turn) / 0.25)), {}
        for i = 0, n do
            local a = a1 + turn * i / n
            local m = #places
            places[m + 1], places[m + 2], places[m + 3], places[m + 4] = c.x + sin(a) * c.r, on.y - lower, c.z + cos(a) * c.r, ((a + (turn > 0 and pi / 2 or -pi / 2)) * 180 / pi) % 360
        end
        local b, long, side = {}, abs(turn) * c.r, turn > 0 and 1 or -1           -- the middle of the corner lies at that side
        local function Beside(material, p1, p2, top, p3, m1, m2) if side > 0 then Band(b, material, p1, p2, top, m1 or 0, m2 or long, p1, p3 or p2) else Band(b, material, -p2, -p1, top, m1 or 0, m2 or long, -(p3 or p2), -p1) end end
        --- The metres round the corner at t from the other street: it comes to its own kerb where t is most.
        local function Metre(t) return t <= c.t0 and 0 or max(0, min(long, long - c.r * asin(max(0, min(1, (c.t - t) / c.r))))) end
        Curb(e, c.t0, c.t, function(t1, t2, high) Beside(EDGE, 0, 0.2, high, nil, Metre(t1), Metre(t2)) end)
        if e.bend then
            local a, o = on.k.side[e.side], st.k.side[q]
            Beside(PAVE, 0.2, min(a.pavement[2] - a.inner, c.r - 0.6), WALK - 0.008, min(o.pavement[2] - o.inner, c.r - 0.6))
        end
        Lay(places, b, rules.range[3])
    end
end

--- Where a street comes up to the pavement of a higher one, and where its lanes go down from there to those of that one.
local function Ramps(st, e)
    local on, k = all[e.on], st.k
    local a = on.k.side[e.side]
    local function At(t) local x, z, h = Street.At(st.line, Street.Along(st, e, t)) if e.way < 0 then h = h + pi end return x, z, h end      -- h: away from the other street
    local x1, x2 = -k.side[-1].inner * e.way, k.side[1].inner * e.way
    if x1 > x2 then x1, x2 = x2, x1 end
    if k.low then
        local x, z, h = At(e.trim - 0.02)
        local b = {}
        Band(b, HUMP, x1, x2, 0, 0, 1.2)
        Short(x, z, h, 1.2, on.y + (on.k.flat and FLAT or WALK - lower) - 0.004, st.y - lower + UP + 0.002, b)
    end
    if on.k.low then
        local wide = a.trees and a.trees[1] >= a.low - 0.01 and a.trees.wide or 0.6
        local x, z, h = At(a.low)
        local b, more = {}, Slope(a)
        Band(b, wide > 1 and Lanes(k) or HUMP, x1 - more, x2 + more, 0, 0, wide, x1, x2)
        Short(x, z, h, wide, on.y - lower + UP + 0.002, on.y - lower + WALK - 0.004, b)
    end
end

local function Humps(st)
    for _, s in ipairs(Street.Humps(st)) do
        local b, places = {}, {}
        Band(b, HUMP, st.k.lanes[1] + 0.05, st.k.lanes[2] - 0.05, UP + 0.006, 0, 3.6)
        for i = 0, 6 do
            local x, z, h = Street.At(st.line, s - 1.8 + i * 0.6)
            local n = #places
            places[n + 1], places[n + 2], places[n + 3], places[n + 4] = x, st.y - lower + 0.09 * sin(pi * i / 6), z, (h * 180 / pi) % 360
        end
        Lay(places, b, rules.range[3])
    end
end

CreateThread(function()
    busy = os.clock() or 0
    Street.Ready(all)
    for _, st in ipairs(all) do
        Own(st) Tracks(st) Humps(st)
        for _, e in ipairs{ st.first or false, st.last or false } do
            if e and e.corner then Corners(st, e) elseif e and e.over then Ramps(st, e) end
        end
    end
    print(('streets: %d streets, %d lines, %d boxes'):format(#all, lines, boxes))
end)
