-- What the streets of towns are made of: asphalt and bricks, kerbs, pavements, cycle paths, places to park, humps,
-- round corners, roundabouts and the way into a town, as boxes along lines (shared/streets.lua says which kinds there
-- are). server/streets.lua lays them as models, and world/streets.lua gives the ground under them the same look: one
-- description, so the ground is never wider than the street on it.
local sin, cos, sqrt, abs, floor, ceil, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil, math.max, math.min, math.pi
local atan2, asin = math.atan2 or math.atan, math.asin
-- Metres over the ground of the lanes; RED_ON: a cycle path that crosses lanes, PATH: one beside them; FLAT: a street
-- without kerbs, over its own ground. What looks different lies most of a centimetre apart: at the same height the two
-- would flicker. A line in the game runs on without a kink, in height too, so where a street or a path comes to another
-- height a new line begins (as one line a path would sag under the lanes it crosses).
local UP, LINE, RED_ON, WALK, KERB, PATH, TRIM, FLAT = 0.05, 0.055, 0.058, 0.138, 0.14, 0.132, 0.012, 0.04
-- how thick paint is: a side of a centimetre always lies in its own shadow, a black edge along every line
local THIN = 0.003
-- what a box can be (StreetRules.look and StreetRules.paint)
local ASPHALT, RED, PAVE, EDGE, BRICK, PARK, HUMP, WHITE, SIGN, POST = 'lane', 'cycle', 'pavement', 'kerb', 'brick', 'parking', 'hump', 'line', 'sign', 'post'
local all, lower, lay, worn  -- of the call that runs (Street.Boxes)

-- ---- boxes ----

--- A band from x1 to x2 over the metres m1 to m2; at m2 it lies from x3 to x4. way: which side of a kerb looks to the
-- lanes, -1 the left, 1 the right.
local function Band(b, what, x1, x2, top, m1, m2, x3, x4, way)
    x3, x4 = x3 or x1, x4 or x2
    if m2 - m1 < 0.03 or x2 - x1 < 0.03 and x4 - x3 < 0.03 then return end
    local x, far, wide, wide2 = (x1 + x2) / 2, (x3 + x4) / 2, max(0.03, x2 - x1), max(0.03, x4 - x3)
    b[#b + 1] = { what = what, x = x, x2 = far ~= x and far or nil, width = wide, width2 = wide2 ~= wide and wide2 or nil,
        top = top, height = what == WHITE and THIN or 0.2, from = m1, to = m2, lean = way and top >= 0.1
            and Street.Slant(0.2, way) or nil }
end
local function Dashes(b, x, width, m1, m2, every, long)
    if m2 - m1 > long then b[#b + 1] = { what = WHITE, x = x, width = width, top = LINE, height = THIN, from = m1 + long / 2,
            to = m2 - long / 2, every = every, long = long } end
end
--- What is left of m1 to m2 without the holes { from, to }; round: metres of a street that ends where it begins.
local function Without(m1, m2, holes, round, each)
    local list = {}
    for _, h in ipairs(holes) do for n = round and -1 or 0, round and 1 or 0 do list[#list + 1] = { h[1] + n * (round or 0),
                h[2] + n * (round or 0) } end end
    table.sort(list, function(p, q) return p[1] < q[1] end)
    for _, h in ipairs(list) do
        if h[2] > m1 and h[1] < m2 then
            if h[1] - m1 > 0.05 then each(m1, h[1]) end
            m1 = max(m1, h[2])
        end
    end
    if m2 - m1 > 0.05 then each(m1, m2) end
end

--- What of boxes along a line lies between the metres m1 and m2 of it, counted from m1; the same for the things along it.
local function Between(b, m1, m2)
    local out = {}
    Street.Rest(1 + #b * 0.12)
    for _, t in ipairs(b.things or {}) do
        local first, last = t.from + max(0, ceil((m1 - t.from) / t.every)) * t.every, min(t.to, m2)
        if first < last then
            local c = {}
            for k, v in pairs(t) do c[k] = v end
            c.from, c.to = first - m1, last - m1
            out.things = out.things or {}
            out.things[#out.things + 1] = c
        end
    end
    local function Add(x, from, to, every, long)
        local a, c = 0, 1
        if x.to > x.from then a, c = (from - x.from) / (x.to - x.from), (to - x.from) / (x.to - x.from) end
        local function On(p, q) return p + (q - p) * a, q and p + (q - p) * c end
        local x1, x2 = x.x, x.x
        if x.x2 then x1, x2 = On(x.x, x.x2) end
        local w1, w2 = x.width, x.width
        if x.width2 then w1, w2 = On(x.width, x.width2) end
        out[#out + 1] = { what = x.what, with = x.with, material = x.material, color = x.color, x = x1, x2 = x2 ~= x1 and x2
            or nil, width = w1, width2 = w2 ~= w1 and w2 or nil, top = x.top, height = x.height, from = from - m1, to = to - m1,
                every = every, long = long, lean = x.lean, grown = x.grown }
    end
    for _, x in ipairs(b) do
        if x.every then          -- one with its middle at from, from + every, ... to
            local half, n = x.long / 2, floor((x.to - x.from) / x.every + 0.001)
            -- those that lie in it whole
            local k1, k2 = max(0, ceil((m1 + half - 0.001 - x.from) / x.every)), min(n, floor((m2 - half + 0.001 - x.from) / x.every))
            local function Part(k)          -- one that the end of it cuts through
                local m = x.from + k * x.every
                local from, to = max(m - half, m1), min(m + half, m2)
                if k >= 0 and k <= n and to - from > 0.05 then Add(x, from, to) out[#out].x2, out[#out].width2 = nil, nil end
            end
            if k1 <= k2 then
                Part(k1 - 1)
                Add(x, x.from + k1 * x.every, x.from + k2 * x.every, x.every, x.long)
                Part(k2 + 1)
            else for k = max(0, k2 + 1), min(n, k1 - 1) do Part(k) end end
        elseif min(x.to, m2) - max(x.from, m1) > 0.03 then Add(x, max(x.from, m1), min(x.to, m2)) end
    end
    return out
end

local function Lay(places, b, part, closed) if #b > 0 and #places >= 8 then lay(places, b, part, closed) end end
--- A short straight line from a place in a direction (h, radians), climbing from y1 to y2.
local function Short(x, z, h, long, y1, y2, b)
    local yaw = (h * 180 / pi) % 360
    Lay({ x, y1, z, yaw, x + sin(h) * long, y2, z + cos(h) * long, yaw }, b, 'small')
end
local function Lanes(k) for _, p in ipairs(k) do if p[1] == 'brick' then return BRICK end end return ASPHALT end

--- How much wider a ramp over the grass beside a street is at the lanes, at both sides; side: what Street.Side gave of
-- that street.
local function Slope(side) return side.trees and side.trees[1] >= side.low - 0.01 and min(1.5, side.trees.wide) or 0 end
--- The kerb of a mouth from t1 to t2: none where the cycle path of the other street crosses, and level with the lanes
-- where its pavement does. each(t1, t2, top)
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

--- Where the cycle paths of the street that comes out at mouth m lie over the pavement of street A: { from, to }, metres along A.
local function Crossed(A, m)
    local B, a, out = all[m.street], A.k.side[m.side], {}
    for r = -1, 1, 2 do
        local p = B.k.side[r].track
        if p and m.e and m.e.corner then
            local s1, s2 = 1e9, -1e9
            for _, x in ipairs(a.pavement) do for _, t in ipairs{ p[1] - 0.12, p[2] + 0.12 } do
                local s = Street.Meet(A, m.side * x, B, m.e, r * t)
                s1, s2 = min(s1, s), max(s2, s)
            end end
            out[#out + 1] = { s1 - 0.05, s2 + 0.05 }
        end
    end
    return out
end

--- Half the width of a round with n corners, one of them on its axis, so many metres from its middle along that axis.
local function Round(radius, n, d)
    d = abs(d)
    if d >= radius then return 0 end
    local a = 2 * pi / n
    local i = floor(math.acos(d / radius) / a)
    local d1, w1, d2, w2 = radius * cos(i * a), radius * sin(i * a), radius * cos(i * a + a), radius * sin(i * a + a)
    return w1 + (w2 - w1) * (d1 - d) / (d1 - d2)
end
--- The bricks where a street goes nowhere, by the kind of its end (Street.End). End(material, x1, x2, top, t1, t2, x3,
-- x4): t is in metres of the street, so below 0 beyond it.
local function Yard(e, k, End)
    local kind, top, x1, x2 = Street.End(e), k.low and FLAT + lower - 0.004 or FLAT - 0.004, -5, 5
    -- as wide as its street (a world of before has houses nearer to it)
    if e.kind ~= nil then x1, x2 = min(x1, k.left), max(x2, k.right) end
    if k.low and e.kind ~= nil then         -- up from the lanes in low steps, as the slanted stones in front of a pavement
        for i = 1, 2 do End(EDGE, -k.side[-1].low, k.side[1].low, top + (UP - top) * i / 3, 0.3 + 0.2 * i, 0.5 + 0.2 * i) end
    end
    local right = -e.way * (e.hand or 1)            -- which side of the line is the right hand of who drives out
    if kind.circle then
        local radius, green = kind.circle[1], kind.circle[2] or 0
        local middle, cuts = 0.5 - radius, {}
        for n, r in pairs{ [16] = radius, [8] = green } do for i = 0, n / 2 do cuts[#cuts + 1] = r * cos(2 * pi * i / n) end end
        table.sort(cuts)
        local d1 = cuts[1]
        for i = 2, #cuts do
            local d2 = cuts[i]
            if d2 - d1 > 0.06 and (i == #cuts or cuts[#cuts] - d2 > 0.06) or i == #cuts then
                local w1, w2, v1, v2 = Round(radius, 16, d1), Round(radius, 16, d2), Round(green, 8, d1), Round(green, 8, d2)
                if max(v1, v2) < 0.05 then End(BRICK, -w1, w1, top, middle + d1, middle + d2, -w2, w2)
                else
                    End(BRICK, v1, w1, top, middle + d1, middle + d2, v2, w2)
                    End(BRICK, -w1, -v1, top, middle + d1, middle + d2, -w2, -v2)
                end
                d1 = d2
            end
        end
        return
    end
    local bay = kind.parking or 0
    -- a plot may begin half a metre from the end of the street
    End(BRICK, right > 0 and x1 or x1 + bay, right > 0 and x2 - bay or x2, top, -5, 0.5)
    if bay > 0 then End(PARK, right > 0 and x2 - bay or x1, right > 0 and x2 or x1 + bay, top, -5, 0.5) end
    if kind.drive and (e.long or 0) > 5.05 then End(kind.drive[2] or BRICK, -kind.drive[1] / 2, kind.drive[1] / 2, top, -e.long, -5) end
end

local function Own(st)
    local k, l, long, b = st.k, st.line, st.line.length, {}
    local ends = st.closed and {} or { st.first or NONE, st.last or NONE }
    -- where two pavements overlap the lower street lies a little lower
    local top, made, under = k.flat and FLAT or UP, Lanes(k), 0.0015 * (4 - min(4, k.rank))
    local begin, finish = 0, long
    for i, e in ipairs(ends) do
        local t = e.corner and min(e.corner[-1].t0, e.corner[1].t0) - 0.3 or e.yard and -Street.Deep(e) or e.reach
        if i == 1 then begin = t else finish = long - t end
    end
    --- In metres along the street, and in metres t of one of its ends; q (-1 left, 1 right) with metres away from the middle.
    local function Put(material, x1, x2, high, s1, s2, x3, x4, way) Band(b, material, x1, x2, high, s1 - begin, s2 - begin, x3, x4, way) end
    local function PutSide(material, q, p1, p2, high, s1, s2)
        local way = material == EDGE and -q or nil
        if q > 0 then Put(material, p1, p2, high, s1, s2, nil, nil, way) else Put(material, -p2, -p1, high, s1, s2, nil, nil, way) end
    end
    local function End(e, material, x1, x2, high, t1, t2, x3, x4, way)
        if e.way > 0 then Put(material, x1, x2, high, t1, t2, x3, x4, way) else Put(material, x3 or x1, x4 or x2, high, long - t2, long - t1, x1, x2, way) end
    end
    --- island: the lanes are at its far side, not between it and the middle of the street.
    local function EndSide(e, material, q, p1, p2, high, t1, t2, p3, p4, island)
        p3, p4 = p3 or p1, p4 or p2
        local way = material == EDGE and (island and q or -q) or nil
        if q > 0 then End(e, material, p1, p2, high, t1, t2, p3, p4, way) else End(e, material, -p2, -p1, high, t1, t2, -p4, -p3, way) end
    end
    --- White blocks beside each other over the lanes: a zebra, or the teeth of who gives way.
    local function Blocks(e, q, p1, p2, t1, t2, every, wide) for p = p1 + wide / 2, p2 - wide / 2 + 0.01,
        every do EndSide(e, WHITE, q, p - wide / 2, p + wide / 2, LINE, t1, t2) end end

    -- where every part begins, from both ends: [1] and [2], and what is special there
    local lanes, reds, dashes = { 0, 0 }, { 0, 0 }, { 0, 0 }
    local kerbs, walks = { [-1] = { 0, 0 }, [1] = { 0, 0 } }, { [-1] = { 0, 0 }, [1] = { 0, 0 } }
    for i, e in ipairs(ends) do
        local function Both(list, t) list[-1][i], list[1][i] = t, t end
        lanes[i], reds[i], dashes[i] = e.start, e.start, e.start + 2
        Both(kerbs, e.start) Both(walks, e.start)
        if e.yard then
            Yard(e, k, function(...) End(e, ...) end)
        elseif e.over then
            lanes[i], reds[i] = e.reach, e.trim
            Both(walks, e.reach)
            -- each kerb from where it comes out from under the pavement of the other street
            local a = all[e.on].k.side[e.side]
            for q = -1, 1, 2 do local _, t = Street.Meet(all[e.on], e.side * a.far, st, e, q * (k.side[q].inner + 0.1)) kerbs[q][i] = t - 0.03 end
        elseif e.corner then
            local A = all[e.on]
            local a, t0 = A.k.side[e.side], min(e.corner[-1].t0, e.corner[1].t0)
            -- a little under the kerb
            local function Wide(t) return e.x[-1] - Street.Flare(e, -1, t) - 0.12, e.x[1] + Street.Flare(e, 1, t) + 0.12 end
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
                    EndSide(e, EDGE, q, 0, 0.9, KERB, e.trim + 1.7, e.trim + 5, nil, nil, true)
                    EndSide(e, EDGE, q, 0, 0.9, KERB, e.trim + 5, e.trim + 9, 0, 0.3, true)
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
            -- the way into a town: lanes apart round an island, where the cyclists of a path for both directions cross
            -- to their own side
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
                EndSide(e, EDGE, q, 0, 0.3, KERB, 7.4, 8.4, 0, 0.85, true) EndSide(e, EDGE, q, 0, 0.85, KERB, 8.4, c1 - 0.3, nil, nil, true)
                EndSide(e, EDGE, q, 0, 0.85, KERB, c2 + 0.3, 19, nil, nil, true) EndSide(e, EDGE, q, 0, 0.85, KERB, 19, 20, 0, 0.3, true)
                EndSide(e, RED, q, 0, merge and W + 0.9 or n.track[1] + 0.3, RED_ON, c1, c2)
                Blocks(e, q, 0.3, W - 0.2, c2 + 0.6, c2 + 1.3, 0.6, 0.36)
            end
            dashes[i] = far
        elseif e.from and e.start > 0 then
            -- from one profile to another
            local f, far, near = e.from, e.start, e.near
            -- the lanes as far as the kerb, where no cycle lane comes in from outside
            local function Inner(q) return near < far and k.side[q].inner or k.side[q].lanes end
            End(e, made, f.lanes[1], f.lanes[2], top, 0, near, -Inner(-1), Inner(1))
            End(e, made, -Inner(-1), Inner(1), top, near, far)
            for q = -1, 1, 2 do
                local o, n, late = f.side[q], k.side[q], e.late[q]
                local more = near < far and max(0, o.lanes - n.inner) or 0          -- how much wider the lanes are at first
                if o.cycle and o.cycle.low then
                    if n.cycle and n.cycle.low then EndSide(e, RED, q, o.cycle[1], o.cycle[2], UP, 0, far, n.cycle[1], n.cycle[2])
                    elseif not n.track then EndSide(e, RED, q, o.cycle[1], o.cycle[2], RED_ON, 0, far, n.lanes, n.lanes) end
                end
                if k.low then
                    local open = o.track and not n.track or o.cycle and o.cycle.low and n.track         -- cyclists cross the kerb
                    if o.pavement and not open then EndSide(e, EDGE, q, o.low, o.low + 0.2, KERB, 0, far, n.inner, n.inner + 0.2)
                    elseif not open and more > 0 then
                        -- past the cycle path that comes from the lanes
                        local from = e.join[q] and far * 0.235 or 0.3
                        local w = n.inner + more * (1 - from / near)
                        EndSide(e, EDGE, q, w, w + 0.2, KERB, from, near, n.inner, n.inner + 0.2)
                        EndSide(e, EDGE, q, n.inner, n.inner + 0.2, KERB, near, far)
                    elseif not open then EndSide(e, EDGE, q, n.inner, n.inner + 0.2, KERB, late, far) end
                    if n.pavement then
                        local p = (n.parking and n.inner or n.pavement[1]) + (n.beside and 0.2 or n.track and 0.09 or 0)
                        if o.pavement then EndSide(e, PAVE, q, o.pavement[1] + (o.beside and 0.2 or 0), o.pavement[2], WALK - under, 0, far, p, n.pavement[2])
                        elseif n.beside and more > 0 then
                            EndSide(e, PAVE, q, p + more * (1 - late / near), n.pavement[2], WALK - under, late, near, p, n.pavement[2])
                            EndSide(e, PAVE, q, p, n.pavement[2], WALK - under, near, far)
                        else EndSide(e, PAVE, q, p, n.pavement[2], WALK - under, late, far) end
                    end
                end
            end
        end
        -- a town sign: blue with a white edge, for who comes in; with road signs (shared/signs.lua) there is one with a
        -- name
        if e.gate and Street.Rules().sign and not (Signs and Signs.Config.Enabled) then
            local q, o = e.way, e.from and e.from.side[e.way]
            -- beside the asphalt of the road outside too
            local x = max(e.wide or k.side[q].low, o and (o.shoulder and o.far or o.low) or 0) + 1.4
            local function Board(material, wide, high, tall, t) local m = e.way > 0 and t
                or long - t b[#b + 1] = { what = material, x = q * x, width = wide, top = high, height = tall, from = m - begin,
                    to = m - begin, every = 1, long = 0.05 } end
            for _, p in ipairs{ -0.6, 0.6 } do b[#b + 1] = { what = POST, x = q * x + p, width = 0.07, top = 2.1, height = 2.2,
                    from = (e.way > 0 and 3.6 or long - 3.6) - begin, to = (e.way > 0 and 3.6 or long - 3.6) - begin, every = 1,
                    long = 0.07 } end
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
    local round, edges, place = st.closed and long or nil, {}, Street.Park(st.kind)[1]
    for q = -1, 1, 2 do
        local d, over, curb, path, under_ = k.side[q], {}, {}, {}, {}
        for _, m in ipairs(st.mouths) do
            if m.side == q then
                if m.over then
                    local more = Slope(d)
                    over[#over + 1] = { m.from, m.to } curb[#curb + 1] = { m.from - more, m.to + more }
                else curb[#curb + 1] = { m.from, m.to } path[#path + 1] = m.walk end
                if d.track and m.track then
                    -- its cycle path lies on the lanes where it crosses the mouth
                    local function On(material, p1, p2, top)
                        for n = round and -1 or 0, round and 1 or 0 do PutSide(material, q, p1, p2, top,
                                max(0, m.track[1] - 0.05 + n * long), min(long, m.track[2] + 0.05 + n * long)) end
                    end
                    On(RED, d.track[1], d.track[2], RED_ON)
                    On(EDGE, d.track[1] - 0.12, d.track[1], RED_ON + TRIM) On(EDGE, d.track[2], d.track[2] + 0.12, RED_ON + TRIM)
                end
                for _, p in ipairs(d.track and d.pavement and Crossed(st, m) or {}) do under_[#under_ + 1] = p end
            end
        end
        --- Pavement; where the cycle path of another street comes over it, it lies lower. Beside its own cycle path it
        -- begins at the edge of that one, hardly under it: the path
        --- goes down at a mouth, and at a way in the pavement does, with the lanes.
        local function Pave(p1, p2, m1, m2)
            if d.track and p1 < d.track[2] + 0.09 then p1 = d.track[2] + 0.09 end
            Without(m1, m2, under_, round, function(s1, s2) PutSide(PAVE, q, p1, p2, WALK - under, s1, s2) end)
            for _, h in ipairs(under_) do for n = round and -1 or 0, round and 1 or 0 do
                local s1, s2 = max(m1, h[1] + n * long), min(m2, h[2] + n * long)
                if s2 - s1 > 0.05 then PutSide(PAVE, q, p1, p2, PATH - 0.012 - under, s1, s2) end
            end end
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
                    if p[2] - p[1] > 1.5 * place then b[#b + 1] = { what = WHITE, x = q * d.parking.middle,
                            width = d.parking.wide, top = LINE, height = THIN, from = p[1] + place - begin,
                            to = p[2] - place / 2 - 0.25 - begin, every = place, long = 0.1 } end
                end
                for _, m in ipairs(over) do PutSide(made, q, d.parking[1], d.parking[2], UP - 0.002, m[1], m[2]) end
            end
            local holes = {}
            for _, h in ipairs(curb) do holes[#holes + 1] = h end
            for _, h in ipairs(bays) do holes[#holes + 1] = h end
            Without(s1, s2, holes, round, function(m1, m2)
                PutSide(EDGE, q, d.inner, d.inner + 0.2, KERB, m1, m2)
                edges[#edges + 1] = { q, d.inner, m1 - begin, m2 - begin }
            end)
            -- where nobody parks the pavement comes up to the lanes; it begins and ends under that of the other street
            if d.inner < d.low then
                local w1, w2 = min(s1, walks[q][1]), max(s2, long - walks[q][2])
                Without(w1, w2, holes, round, function(m1, m2) PutSide(PAVE, q, d.inner + 0.2, d.low + 0.2, WALK - under - 0.001, m1, m2) end)
            end
        end
        if d.pavement then
            local p1, p2, w1, w2 = d.pavement[1], d.pavement[2], walks[q][1], long - walks[q][2]
            if d.beside then       -- the kerb takes the first of it, and at a mouth there is a ramp
                Without(w1, w2, path, round, function(m1, m2) Pave(p1 + 0.6, p2, m1, m2) end)
                local holes = {}
                for _, h in ipairs(path) do holes[#holes + 1] = h end
                for _, h in ipairs(over) do holes[#holes + 1] = h end
                Without(w1, w2, holes, round, function(m1, m2) Pave(p1 + 0.2, p1 + 0.6, m1, m2) end)
            else Without(w1, w2, path, round, function(m1, m2) Pave(p1, p2, m1, m2) end) end
        end
    end
    if worn then
        local n = #b
        worn.Street(st, b, { lanes = k.lanes, m1 = lanes[1] - begin, m2 = long - lanes[2] - begin, top = top, brick = made == BRICK, flat = k.flat, edges = edges })
        Street.Rest(2 + (#b - n) * 0.5)
    end
    if st.works and Wear then Wear.Dug(st.works, function(m) return m - begin end, b, top, 'kerb') end
    -- the ground under it goes up or down only at a way in and where the kind of street changes: that part is a line of its own
    local function high(s) return Street.Height(st, s, lower) end
    local turns = Street.Turns(st, lower)
    turns[#turns + 1] = finish
    local from = begin
    for _, s in ipairs(turns) do
        local to = finish - s < 1 and finish or s
        if to - from >= 1 then
            local level = abs(high(from) - high(to)) < 0.0005 and high((from + to) / 2)
            Lay(Street.Places(l, from, to, 0, level or high, true), #turns == 1 and b or Between(b, from - begin, to - begin), 'street', st.closed)
            from = to
        end
    end
end

-- ---- cycle paths beside a street: lines of their own, for they come down to the lanes where they cross them and bend
-- where the profile changes ----

--- One line of a cycle path, over the metres s1 to s2 of its street, at height y1 there and y2 at the end. shape(s):
-- how far it lies to the right of the street, and how wide
--- it is; knots: where that changes; holes: { from, to } that another line has.
local function Track(st, knots, shape, s1, s2, y1, y2, part, holes)
    local l, stops, closed = st.line, { s1, s2 }, st.closed and s2 - s1 > st.line.length - 0.1
    local function Stop(s) if s > s1 + 0.3 and s < s2 - 0.3 then stops[#stops + 1] = s end end
    if s2 - s1 > 2 then for i = 1, l.n do Stop(l.s[i]) end end
    for i, p in ipairs(knots) do
        Stop(p[1])
        local c = knots[i + 1]
        if c and abs(c[2] - p[2]) > 0.05 then for n = 1, floor(c[1] - p[1]) do Stop(p[1] + n) end end
    end
    table.sort(stops)
    local places, metres, m, px, pz, last = {}, {}, 0, nil, nil, -1e9
    for i, s in ipairs(stops) do
        if i % 8 == 0 then Street.Rest(6) end
        if s - last > 0.3 or s == s2 then
            local x, z, h = Street.At(l, st.closed and s ~= l.length and s % l.length or s)
            local aside, a, c = shape(s), max(knots[1][1], s - 0.2), min(knots[#knots][1], s + 0.2)
            local bend = (shape(c) - shape(a)) / (c - a)
            x, z = x + cos(h) * aside, z - sin(h) * aside
            if px then m = m + sqrt((x - px) ^ 2 + (z - pz) ^ 2) end
            local n = #places
            places[n + 1], places[n + 2], places[n + 3], places[n + 4] = x, y1 + (y2 - y1) * (s - s1) / (s2 - s1), z, ((h + atan2(bend, 1)) * 180 / pi) % 360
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
            Without(max(s1, knots[from][1]), min(s2, knots[i][1]), holes or {}, closed and l.length or nil, function(p1, p2)
                local _, w1 = shape(p1) local _, w2 = shape(p2) local m1, m2 = Metre(p1), Metre(p2)
                w1, w2 = w1 / 2, w2 / 2
                Band(b, RED, -w1, w1, 0, m1, m2, -w2, w2)
                Band(b, EDGE, -w1 - 0.12, -w1, TRIM, m1, m2, -w2 - 0.12, -w2) Band(b, EDGE, w1, w1 + 0.12, TRIM, m1, m2, w2,
                    w2 + 0.12)
            end)
            from = i
        end
    end
    Lay(places, b, part, closed)
end

--- A cycle path along its knots { s, x, wide }, in order of s: metres along the street, to its right, and how wide. on:
-- { from, to, theirs } where it lies on lanes, with a ramp of
--- so many metres before and after; theirs: the line of the street has it there. high(s): the ground of the lanes
-- there; level: how high the path lies beside them.
local function Path(st, knots, on, high, level)
    local first, last = knots[1][1], knots[#knots][1]
    if st.closed then first, last = 0, st.line.length end
    if last - first < 0.6 then return end
    local was, most = 1, #knots - 1
    local function Shape(s)
        local i = was < most and knots[was][1] <= s and was or 1          -- from where it was the last time
        while i < most and knots[i + 1][1] <= s do i = i + 1 end
        was = i
        local a, c = knots[i], knots[i + 1]
        local t = max(0, min(1, (s - a[1]) / max(1e-6, c[1] - a[1])))
        return a[2] + (c[2] - a[2]) * t * t * (3 - 2 * t), a[3] + (c[3] - a[3]) * t
    end
    table.sort(on, function(p, q) return p.from < q.from end)
    local s1, holes, turns = first, {}, Street.Turns(st, lower)
    --- Beside the lanes: one line from s1 on, with a hole for all that lies lower.
    local function Beside(s2)
        for i, h in ipairs(holes) do holes[i] = { h[1] + 0.04, h[2] - 0.04 } end
        if s2 - s1 > 0.6 then Track(st, knots, Shape, s1, s2, level, level, 'track', holes) end
        holes = {}
    end
    for i, p in ipairs(on) do
        local a, c, up, down = p.from, p.to, p.up or 1.5, p.down or 1.5
        local before, after = on[i - 1], on[i + 1]
        -- too near to the last one to come up in between
        if before and before.to + (before.up or 1.5) + 0.6 > a - down then a, down = before.to, 0 end
        if after and c + up + 0.6 > after.from - (after.down or 1.5) then up = 0 end
        local open, shut = not st.closed and a - down <= first + 0.6, not st.closed and c + up >= last - 0.6
        if open then a, down = max(first, a), a - first > 0.6 and a - first or 0 end
        if shut then c, up = min(last, c), last - c > 0.6 and last - c or 0 end
        if down > 0 then Track(st, knots, Shape, a - down, a, level, high(a) + RED_ON, 'small') end
        if up > 0 then Track(st, knots, Shape, c, c + up, high(c) + RED_ON, level, 'small') end
        if not p.theirs then
            -- its own line, a new one where the ground of the lanes comes to another height
            local from = a
            for n = 1, #turns + 1 do
                local to = min(c, turns[n] or c)
                if to - from > 0.3 then Track(st, knots, Shape, from, to, high(from) + RED_ON, high(to) + RED_ON, 'track') from = to end
            end
        end
        holes[#holes + 1] = { a - down, c + up }
    end
    if st.closed then Beside(last) return end
    -- what lies on the lanes at its very begin or end is no hole, but where the path beside them begins or ends
    while holes[1] and holes[1][1] <= first + 0.6 do s1 = max(s1, holes[1][2]) table.remove(holes, 1) end
    while holes[#holes] and holes[#holes][2] >= last - 0.6 do last = min(last, holes[#holes][1]) holes[#holes] = nil end
    Beside(last)
end

local function Tracks(st)
    local k, long = st.k, st.line.length
    local ends = st.closed and {} or { st.first or NONE, st.last or NONE }
    local function high(s) return Street.Height(st, s, lower) end
    for q = -1, 1, 2 do
        local n = k.side[q]
        local mine = n.track
        local first, last = {}, {}        -- its knots at both ends
        local on = { {}, {} }             -- where it lies on lanes: at the first end and all that is no end, and at the last end
        for i, e in ipairs(ends) do
            local list, o = {}, e.from and e.from.side[q]
            local function Knot(t, p, wide) list[#list + 1] = { Street.Along(st, e, t), q * p, wide } end
            --- On the lanes from t1 to t2 metres from this end; before and after: how long its ramps are.
            local function On(t1, t2, before, after)
                local a, c = Street.Along(st, e, t1), Street.Along(st, e, t2)
                if a > c then a, c, before, after = c, a, after, before end
                on[i][#on[i] + 1] = { from = a, to = c, down = before, up = after }
            end
            if e.cross then
                local W, own = e.wide, mine or nil
                -- beside the lanes, until it comes to them in a street with lanes for cyclists
                local p = own and own.middle or W + 1.6
                if q == e.path then Knot(0, o.track.middle, o.track.wide) Knot(10.5, p + 0.4, 2.8) Knot(e.cross[2] + 0.5, p + 0.3, 2.6) Knot(20, p, 2)
                else Knot(e.cross[1], p, 2) end
                On(e.cross[1], e.cross[2])
                if not own then
                    if q ~= e.path then Knot(19, p, 2) end
                    Knot(e.start, n.cycle.middle, n.cycle.wide)
                    On(e.start - 4, e.start, 3)
                end
            elseif o and e.start > 0 then
                if o.track then Knot(0, o.track.middle, o.track.wide) elseif mine and o.cycle then Knot(0, o.cycle.middle, o.cycle.wide) 
                elseif mine and e.join[q] then
                    local far = e.start
                    Knot(0.3, e.join[q], mine.wide) Knot(far * 0.23, e.join[q], mine.wide) Knot(far * 0.83, mine.middle, mine.wide)
                    On(0.3, far * 0.08, nil, far * 0.125)
                elseif mine then Knot(e.late[q], mine.middle, mine.wide) end
                if mine then
                    Knot(e.start, mine.middle, mine.wide)
                    if o.cycle and o.cycle.low then On(0, e.start - 6, nil, 3) end
                elseif o.track then
                    Knot(e.start, n.cycle and n.cycle.middle or max(0.8, n.lanes - o.track.wide / 2), n.cycle and n.cycle.wide or o.track.wide)
                    On(e.start - 4, e.start, 3)
                end
            elseif mine then
                local A = e.corner and all[e.on]
                local a = A and A.k.side[e.side].track
                --- As far as the cycle path of the other street, that bends away from it at a roundabout.
                local function Till(x) local _, t = Street.Meet(A, e.side * a[2], st, e, q * x) return t - 0.05 end
                Knot(a and min(Till(mine[1]), Till(mine[2])) or e.over and e.reach or e.bend and e.start or e.trim, mine.middle, mine.wide)
            end
            if i == 1 then first = list else for n = #list, 1, -1 do last[#last + 1] = list[n] end end
        end
        -- beside the lanes a little under the pavement; where two paths meet that of the lower street lies a little lower
        local level = st.y - lower + PATH - 0.0015 * (4 - min(4, k.rank))
        if mine then
            for _, m in ipairs(st.mouths) do if m.side == q and m.track then on[1][#on[1] + 1] = { from = m.track[1],
                        to = m.track[2], theirs = true } end end
            for _, p in ipairs(on[2]) do on[1][#on[1] + 1] = p end
            local knots = {}
            -- a crossing can lie over its begin
            if st.closed then knots = { { -long, q * mine.middle, mine.wide }, { 2 * long, q * mine.middle, mine.wide } } end
            for _, p in ipairs(first) do knots[#knots + 1] = p end
            for _, p in ipairs(last) do knots[#knots + 1] = p end
            Path(st, knots, on[1], high, level)
        else
            if #first > 1 then Path(st, first, on[1], high, level) end
            if #last > 1 then Path(st, last, on[2], high, level) end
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
            places[m + 1], places[m + 2], places[m + 3], places[m + 4] = c.x + sin(a) * c.r, on.y - lower, c.z + cos(a) * c.r,
                ((a + (turn > 0 and pi / 2 or -pi / 2)) * 180 / pi) % 360
        end
        local b, long, side = {}, abs(turn) * c.r, turn > 0 and 1 or -1           -- the middle of the corner lies at that side
        local function Beside(material, p1, p2, top, p3, m1, m2)
            local way = material == EDGE and -side or nil
            if side > 0 then Band(b, material, p1, p2, top, m1 or 0, m2 or long, p1, p3 or p2, way) else
                Band(b, material, -p2, -p1, top, m1 or 0, m2 or long, -(p3 or p2), -p1, way) end
        end
        --- The metres round the corner at t from the other street: it comes to its own kerb where t is most.
        local function Metre(t) return t <= c.t0 and 0 or max(0, min(long, long - c.r * asin(max(0, min(1, (c.t - t) / c.r))))) end
        Curb(e, c.t0, c.t, function(t1, t2, high) Beside(EDGE, 0, 0.2, high, nil, Metre(t1), Metre(t2)) end)
        if e.bend then
            local a, o = on.k.side[e.side], st.k.side[q]
            Beside(PAVE, 0.2, min(a.pavement[2] - a.inner, c.r - 0.6), WALK - 0.008, min(o.pavement[2] - o.inner, c.r - 0.6))
        end
        Lay(places, b, 'small')
    end
end

--- A slab between two edges, each { x, z, x, z }: one at height y1, the other at y2.
local function Slab(what, p, q, y1, y2)
    local places, half = {}, {}
    local mx, mz = (q[1] + q[3] - p[1] - p[3]) / 2, (q[2] + q[4] - p[2] - p[4]) / 2          -- from the one to the other
    for i, e in ipairs{ p, q } do
        local dx, dz = e[3] - e[1], e[4] - e[2]
        if mx * -dz + mz * dx < 0 then dx, dz = -dx, -dz end        -- its right as seen on the way there
        local n = #places
        places[n + 1], places[n + 2], places[n + 3], places[n + 4] = (e[1] + e[3]) / 2, i == 1 and y1 or y2, (e[2] + e[4]) / 2, (atan2(-dz, dx) * 180 / pi) % 360
        half[i] = sqrt(dx * dx + dz * dz) / 2
    end
    local b = {}
    Band(b, what, -half[1], half[1], 0, 0, sqrt(mx * mx + mz * mz), -half[2], half[2])
    Lay(places, b, 'small')
end

--- Where a street comes up to the pavement of a higher one, and where its lanes go down from there to those of that
-- one. Each begins and ends most of a centimetre over or under what lies there: at the same height the two would
-- flicker. Both lie along the edge of the higher street, however that bends or slants.
local function Ramps(st, e)
    local on, k = all[e.on], st.k
    local a, m = on.k.side[e.side], e.mouth
    local function On(s, x) local ax, az, ah = Street.At(on.line, on.closed and s % on.line.length or s) return ax + cos(ah) * x, az - sin(ah) * x end
    --- The edge of the higher street x metres from its middle, from s1 to s2 metres along it; out: moved so far that no
    -- bend of it sticks out, away from the lanes (1) or towards them (-1), and `over` metres more.
    local function Edge(s1, s2, x, out, over)
        local x1, z1 = On(s1, e.side * x) local x2, z2 = On(s2, e.side * x)
        local mx, mz = On((s1 + s2) / 2, e.side * x)
        local ux, uz = On((s1 + s2) / 2, e.side * (x + 1))
        ux, uz = (ux - mx) * out, (uz - mz) * out
        local d = max(0, (mx - (x1 + x2) / 2) * ux + (mz - (z1 + z2) / 2) * uz) + over
        return { x1 + ux * d, z1 + uz * d, x2 + ux * d, z2 + uz * d }
    end
    if k.low then
        -- from the pavement down to the lanes of this street
        local s1, s2 = Street.Meet(on, e.side * a.far, st, e, -k.side[-1].inner), Street.Meet(on, e.side * a.far, st, e, k.side[1].inner)
        local x, z, h = Street.At(st.line, Street.Along(st, e, e.trim + 1.2))
        local l, r = -k.side[-1].inner, k.side[1].inner
        Slab(HUMP, Edge(s1, s2, a.far, -1, 0.02), { x + cos(h) * l, z - sin(h) * l, x + cos(h) * r, z - sin(h) * r },
            on.y + (on.k.flat and FLAT or WALK - lower) - 0.012, st.y - lower + UP + 0.006)
    end
    if on.k.low then
        local wide = a.trees and a.trees[1] >= a.low - 0.01 and a.trees.wide or 0.6
        local s1, s2 = Street.Meet(on, e.side * (a.low + wide), st, e, -k.side[-1].inner), Street.Meet(on, e.side * (a.low + wide), st, e, k.side[1].inner)
        local more = Slope(a)
        Slab(wide > 1 and Lanes(k) or HUMP, Edge(m.from - more, m.to + more, a.low, -1, 0.02), Edge(s1, s2, a.low + wide, 1, 0.02),
            on.y - lower + UP + 0.006, on.y - lower + WALK - 0.012)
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
        Lay(places, b, 'small')
    end
end

--- Every street, in boxes along lines: each(places, boxes, part, closed). places: x, y, z, yaw, ... (degrees), the
-- ground of the lanes. boxes: as build of
--- PlaceTrackLine wants them, but with what they are (StreetRules.look) in place of a material. part: 'street' for all
-- along the line of a street, 'track' for a
--- cycle path beside it, 'small' for a corner, a ramp or a hump. closed: it ends where it begins. deep: metres the
-- lanes lie below the pavement. wear: what puts the wear of a
--- street on it (shared/wear.lua), only for the models: those boxes have a material of their own and say with which
-- other ones they are seen, and boxes.things are rows of props.
function Street.Boxes(streets, deep, each, wear)
    all, lower, lay, worn = streets, deep, each, wear
    for _, st in ipairs(all) do
        Own(st) Tracks(st) Humps(st)
        for _, e in ipairs{ st.first or false, st.last or false } do
            if e and e.corner then Corners(st, e) elseif e and e.over then Ramps(st, e) end
        end
    end
end
