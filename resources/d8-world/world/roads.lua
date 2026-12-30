-- The drawn roads, once the world has laid them: the exits of the highways (a bridge, four slip roads, a roundabout or traffic
-- lights on both sides) and everything server/roads.lua has to know to lay the asphalt, the lines and the rails you see.
-- Where: drawing.crossings in the preset. A road that ends 244 m beside a highway comes to its exit there.
local P = WorldSettings(function() end)
local drawing = P.drawing
if not drawing or not drawing.roads or not RegisterRoadKind then return end

local sqrt, sin, cos, pi, max, min, floor, ceil, abs, atan2, asin = math.sqrt, math.sin, math.cos, math.pi, math.max, math.min,
    math.floor, math.ceil, math.abs, math.atan2 or math.atan, math.asin
local SIDE = 220            -- metres from the middle of the highway to the junction on both sides
local PAD = 34              -- the level ground round a junction: its radius
local BRIDGE = 23           -- half the bridge over the highway: one row of pillars, in its middle
local FREE = 6.6            -- the deck lies at least so high over the highway
local LEAVE = 290           -- a slip road leaves the highway so far from the bridge
-- where a guard rail stands, from the middle
local RAIL = { highway = 13.9, provincial = 8.9, village = 6.6, main = 8.5, lane = 8.5, slip = 3.8 }
local LANE, TAPER = 150, 40 -- the extra lane before that, and how long it takes to get its width
-- metres from the lanes without wild trees, so no crown hangs in the road (shared/streets.lua: wild); half: from the
-- middle of a road to where its lanes end
local WILD, HALF = Street.Rules().wild, { highway = 10, provincial = 5.5, village = 6, main = 3.3, lane = 3.3, slip = 2.5 }
local BESIDE = 11.75        -- the middle of the extra lane, from the middle of the highway
local STEEP = 9             -- a junction lies at most so much higher or lower than the bridge
local MIDDLE = { provincial = 2.5 }     -- the middle of the lanes, metres to the right of the line of a road
local GRADE = 0.055         -- metres up or down per metre: the end of the road that comes to a junction

RegisterRoadKind('overpass', { { 'cycle', 2 }, { 'verge', 1 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 1 }, { 'cycle', 2 } }, { radius = 60, climb = 0.06 })
RegisterBridgeKind('overpass', { cover = true, clear = 4, thick = 1, span = 24, between = 16, walk = 1, both = true })

-- ---- lines ----

--- A line as { x, y, z, ... } with the metres to every point; most = the longest piece between two of them.
local function measured(line)
    local n = floor(#line / 3)
    local at, most = { 0 }, 0.01
    for i = 2, n do
        local d = sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2)
        at[i] = at[i - 1] + d
        if d > most then most = d end
    end
    return { line = line, at = at, n = n, length = at[n], most = most }
end
--- Place, height and direction (radians, 0 = north) so many metres along it.
local function on(r, m)
    local at, n = r.at, r.n
    -- the last point before it: mostly the next one or the one after that, seen from the last time
    local a = r.was or 1
    if a >= n or at[a] > m then a = 1 end
    local b, more = a + 1, 1
    while b < n and at[b] <= m do a, b, more = b, min(n, b + more), more * 2 end
    while b - a > 1 do local c = floor((a + b) / 2) if at[c] <= m then a = c else b = c end end
    b, r.was = min(n, b), a
    local l, i, j = r.line, a * 3 - 2, b * 3 - 2
    local t = at[b] > at[a] and max(0, min(1, (m - at[a]) / (at[b] - at[a]))) or 0
    local p, q = max(1, a - 2) * 3 - 2, min(r.n, b + 2) * 3 - 2
    return l[i] + (l[j] - l[i]) * t, l[i + 1] + (l[j + 1] - l[i + 1]) * t, l[i + 2] + (l[j + 2] - l[i + 2]) * t, atan2(l[q] - l[p], l[q + 2] - l[p + 2])
end
--- How far x, z is from the piece of a line after point i, where on that piece (0 to 1), and how far from point i; both
-- distances squared.
local function apart(l, i, x, z)
    local ax, az = l[i * 3 - 2], l[i * 3]
    local dx, dz, px, pz = l[i * 3 + 1] - ax, l[i * 3 + 3] - az, x - ax, z - az
    local q = dx * dx + dz * dz
    local t = q > 0 and max(0, min(1, (px * dx + pz * dz) / q)) or 0
    return (ax + dx * t - x) ^ 2 + (az + dz * t - z) ^ 2, t, px * px + pz * pz
end
--- The place on it nearest to x, z: how far, and the metre there. around, within: look only there.
local function nearest(r, x, z, around, within)
    local best, far, where = 1e18, 1e9, 0
    local l, at, first, last = r.line, r.at, 1, r.n - 1
    if around then          -- a highway has thousands of points: halve it until the first of these
        local a, b = 0, r.n
        while b - a > 1 do local c = floor((a + b) / 2) if at[c] > around - within then b = c else a = c end end
        first = b
    end
    -- What was nearest the last time is mostly near this time too: the rest only counts where it can be nearer than
    -- that. And a point so many metres away has nothing within them, so those metres of the line are left out.
    local i = r.found
    if i and i >= first and not (around and at[i] >= around + within) then best = apart(l, i, x, z) * 1.000001 + 1e-6 far = sqrt(best) end
    i = first
    while i <= last and not (around and at[i] >= around + within) do
        local d, t, from = apart(l, i, x, z)
        if d < best then best, far, where, r.found = d, sqrt(d), at[i] + (at[i + 1] - at[i]) * t, i end
        i = i + max(1, floor((sqrt(from) - far) / r.most - 1e-6))
    end
    return sqrt(best), where
end
local function round(v) return floor(v * 100 + 0.5) / 100 end
local function push(line, x, y, z) local k = #line line[k + 1], line[k + 2], line[k + 3] = round(x), round(y), round(z) end
local function backwards(line)
    local out = {}
    for i = #line - 2, 1, -3 do local k = #out out[k + 1], out[k + 2], out[k + 3] = line[i], line[i + 1], line[i + 2] end
    return out
end
--- From 0 to 1, evenly steep with a round begin and end.
local function climb(t)
    t = max(0, min(1, t))
    local p = 0.2
    if t < p then return t * t / (2 * p * (1 - p)) end
    if t > 1 - p then return 1 - (1 - t) ^ 2 / (2 * p * (1 - p)) end
    return (t - p / 2) / (1 - p)
end
--- A flowing way from one place and direction to another that first turns to one side (turn 1 = right) and then back:
-- two bends and a
--- straight, with the widest bends that fit. Gives x, z, x, z, ... every 4 m.
local function swing(x0, z0, h0, x1, z1, h1, turn)
    for radius = 150, 40, -5 do
        local ax, az = x0 + cos(h0) * turn * radius, z0 - sin(h0) * turn * radius
        local bx, bz = x1 - cos(h1) * turn * radius, z1 + sin(h1) * turn * radius
        local d = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
        if d >= 2 * radius + 1 then
            local straight = sqrt(d * d - 4 * radius * radius)
            local way = atan2(bx - ax, bz - az) + turn * atan2(2 * radius, straight)
            local first, last = (turn * (way - h0)) % (2 * pi), (turn * (way - h1)) % (2 * pi)
            if first < 1.75 and last < 1.75 then
                local p = {}
                local total = (first + last) * radius + straight
                local n = ceil(total / 4)
                for i = 0, n do
                    local m = total * i / n
                    if m <= first * radius then
                        local h = h0 + turn * m / radius
                        p[#p + 1] = { ax - cos(h) * turn * radius, az + sin(h) * turn * radius }
                    elseif m <= first * radius + straight then
                        local s = m - first * radius
                        p[#p + 1] = { ax - cos(way) * turn * radius + sin(way) * s, az + sin(way) * turn * radius + cos(way) * s }
                    else
                        local h = h1 + turn * (total - m) / radius
                        p[#p + 1] = { bx + cos(h) * turn * radius, bz - sin(h) * turn * radius }
                    end
                end
                -- no bend begins at once
                local X, Z, last = {}, {}, #p
                for i = 1, last do X[i], Z[i] = p[i][1], p[i][2] end
                for _ = 1, 24 do
                    local x, z = X[2], Z[2]         -- the point before, as it was
                    for i = 3, last - 2 do
                        local a, b = X[i], Z[i]
                        X[i], Z[i], x, z = (x + 2 * a + X[i + 1]) / 4, (z + 2 * b + Z[i + 1]) / 4, a, b
                    end
                end
                for i = 1, last do p[i] = { X[i], Z[i] } end
                return p, radius
            end
        end
    end
end
local function circle(x, y, z, radius)       -- the way the traffic goes round: anticlockwise, seen from above
    local line, n = {}, ceil(2 * pi * radius / 2)
    for i = 0, n do local a = -2 * pi * i / n push(line, x + sin(a) * radius, y, z + cos(a) * radius) end
    return line
end

-- ---- what is asked in the drawing ----

--- The drawn end that belongs to a crossing.
local function drawnEnd(c)
    local best, end_ = 330, nil
    for _, r in ipairs(drawing.roads) do
        if r.kind ~= 'highway' and not r.closed then
            for _, p in ipairs({ r.points[1], r.points[#r.points] }) do
                local d = sqrt((p[1] - c.x) ^ 2 + (p[2] - c.z) ^ 2)
                if d < best then best, end_ = d, p end
            end
        end
    end
    return end_
end

-- Nothing else comes where an exit will be. The strips do not count for the height of the roads (cross = false).
AddWorldStep('first', function(w)
    if not w.keep then return end
    for _, c in ipairs(drawing.crossings or {}) do
        local e = drawnEnd(c)
        if e then
            local d = sqrt((e[1] - c.x) ^ 2 + (e[2] - c.z) ^ 2)
            local ax, az = (e[1] - c.x) / d, (e[2] - c.z) / d
            if c.to then
                w:keep{ line = { c.x, 0, c.z, c.to[1], 0, c.to[2] }, width = 60, every = 5000, cross = false }
            else
                for v = -250, 250, 100 do w:keep{ line = { c.x + ax * v - az * 430, 0, c.z + az * v + ax * 430,
                            c.x + ax * v + az * 430, 0, c.z + az * v - ax * 430 }, width = 100, every = 5000, cross = false } end
            end
        end
    end
end)

-- ---- the exits ----

local lines             -- all roads for server/roads.lua
local function add(kind, line, more)
    local r = more or {}
    r.kind, r.line = kind, line
    lines[#lines + 1] = r
    return r
end

--- The part of a road between two of its bridges that has this metre.
local function stretch(road, m)
    local a, b = 0, road.length
    for _, g in ipairs(road.bridges or {}) do
        local _, from = nearest(road, g.from.x, g.from.z)
        local _, to = nearest(road, g.to.x, g.to.z)
        if to <= m then a = max(a, to) elseif from >= m then b = min(b, from) end
    end
    local line = {}
    for i = 1, road.n do if road.at[i] >= a - 0.1 and road.at[i] <= b + 0.1 then
            local k = #line line[k + 1], line[k + 2], line[k + 3] = road.line[i * 3 - 2], road.line[i * 3 - 1], road.line[i * 3] end end
    return line
end

--- How high the ground lies on average round a place.
local function ground(w, x, z)
    local sum = 0
    for i = 0, 23 do local r, a = 34 * sqrt((i + 0.5) / 24), i * 2.39996 sum = sum + w:height(x + sin(a) * r, z + cos(a) * r) end
    return sum / 24
end

--- The heights of the bridge and of both junctions that cost the least earth.
local function heights(highway, near, far)
    local least, best = 1e9, nil
    for deck = ceil(highway + FREE - 0.01), ceil(highway + FREE) + 9 do
        local a, b = max(deck - STEEP, min(deck + STEEP, near)), max(deck - STEEP, min(deck + STEEP, far))
        local cost = abs(a - near) ^ 1.5 + abs(b - far) ^ 1.5 + (deck - highway - FREE) * 0.7 + max(0, abs(a - highway) - 13) * 4 + max(0, abs(b - highway) - 13) * 4
        if cost < least then least, best = cost, { deck, a, b } end
    end
    return best[1], best[2], best[3]
end

--- One crossing. highway: the measured line it lies on; m: the metre; side: the road that comes there, from: at which end.
local function exit_(w, c, highway, m, road, from, shapes)
    local x, y, z, h = on(highway, m)
    local ex, ey, ez, eh = on(road, from == 1 and 0 or road.length)
    -- its lanes are not in its middle: the cycle path lies on the left
    local shift = MIDDLE[road.kind] or 0
    local lx, lz = ex, ez                                                -- the end of its line, and the middle of its lanes there
    ex, ez = ex + cos(eh) * shift, ez - sin(eh) * shift
    local away = sqrt((ex - x) ^ 2 + (ez - z) ^ 2)
    local ax, az = (ex - x) / away, (ez - z) / away                      -- from the highway to the road
    local near = ax * cos(h) - az * sin(h) > 0 and 1 or -1               -- 1: the road comes from the right of the highway's line
    local function place(v) return x + ax * v, z + az * v end
    -- how far from the middle of the junction its line ends: its cycle path stops at the ring for cyclists, 30 m from the middle
    local gap = not c.to and (c.near or 'round') == 'round' and 32 or 24
    local jx, jz = place(away - gap)
    local kx, kz = place(-SIDE)
    local deck, ny, fy
    if c.to then
        local tx, tz = c.to[1], c.to[2]
        deck, ny, fy = heights(y, ey, ground(w, tx, tz))
        ny, fy = ey, c.to[3] or fy
    else deck, ny, fy = heights(y, ground(w, jx, jz), ground(w, kx, kz)) end

    -- the end of the road that comes here goes up or down to the junction
    if not c.to then
        local r = measured(road.line)
        local was, want, last = {}, {}, r.n
        for i = 1, r.n do
            local y = road.line[i * 3 - 1]
            local d = max(0, (from == 1 and r.at[i] or r.length - r.at[i]) - 10)
            was[i], want[i] = y, max(ny - d * GRADE, min(ny + d * GRADE, y))      -- no steeper than this from the junction on
        end
        -- not on a bridge, and rounded where the slope changes
        local wet = {}
        for _, g in ipairs(road.bridges or {}) do
            local _, a = nearest(r, g.from.x, g.from.z)
            local _, b = nearest(r, g.to.x, g.to.z)
            for i = 1, r.n do if r.at[i] > min(a, b) - 20 and r.at[i] < max(a, b) + 20 then wet[i] = true end end
        end
        for i = 1, r.n do
            local sum, n = 0, 0
            for k = max(1, i - 8), min(r.n, i + 8) do sum, n = sum + want[k] - was[k], n + 1 end
            local d = (from == 1 and r.at[i] or r.length - r.at[i]) - 10
            if not wet[i] then road.line[i * 3 - 1] = round(d <= 0 and ny or was[i] + (d < 40 and (want[i] - was[i]) * (1 - d / 40) + sum / n * d / 40 or sum / n)) end
        end
        shapes[2][#shapes[2] + 1] = { line = stretch(road, from == 1 and 0 or r.length), bed = road.width + 2, side = 2,
            blend = 6 }
    end

    -- the road over the highway: from the junction (or the end of the road) to the bridge, and down on the other side
    local function over(v0, y0, v1, level, sign)
        local line, n = {}, ceil((v0 - v1) / 4)
        for i = 0, n do
            local v = v0 + (v1 - v0) * i / n
            local px, pz = place(sign * v)
            push(line, px, y0 + (deck - y0) * climb((v0 - level - v) / (v0 - level - BRIDGE - 4)), pz)
        end
        return line
    end
    local name = c.to and 'lane' or 'main'
    local function build(line, bed) shapes[1][#shapes[1] + 1] = { line = line, bed = bed or 17, side = 1.8, blend = 3 } end
    local bx, bz = place(BRIDGE)
    local cx, cz = place(-BRIDGE)
    w:bridge{ from = { x = bx, y = deck, z = bz }, to = { x = cx, y = deck, z = cz }, kind = 'overpass', road = 'overpass' }

    if c.to then
        local a = over(away, ny, BRIDGE, 0, 1)
        build(a) add(name, a, { bridge = 'last' })
        -- and in one flowing bend to where it goes
        local tx, tz = c.to[1], c.to[2]
        local far = sqrt((tx - cx) ^ 2 + (tz - cz) ^ 2)
        local hx, hz = c.to[4] or ax * -1, c.to[5] or az * -1            -- its direction there
        local b, n = {}, ceil(far / 4)
        for i = 0, n do
            local t = i / n
            local p, q, r, s = 2 * t ^ 3 - 3 * t ^ 2 + 1, t ^ 3 - 2 * t ^ 2 + t, -2 * t ^ 3 + 3 * t ^ 2, t ^ 3 - t ^ 2
            push(b, p * cx - q * ax * far + r * tx + s * hx * far, deck + (fy - deck) * climb((t * far - 4) / (far - 24)), p * cz - q * az * far + r * tz + s * hz * far)
        end
        build(b) add(name, b, { bridge = 'first' })
        shapes[1][#shapes[1] + 1] = { line = { tx, fy, tz, tx + 0.5, fy, tz }, bed = 40, side = 2.5, blend = 6 }
        add('square', { tx - hx * 14, fy, tz - hz * 14, tx + hx * 14, fy, tz + hz * 14 })
        shapes[3][#shapes[3] + 1] = { highway = highway, m = m }
        Own.Detail(('roads: over the highway at %d, %d: deck %d m, down to %.1f m at %d, %d'):format(x, z, deck, fy, tx, tz))
        return
    end

    local exits = highway.exits or {}
    highway.exits = exits
    for _, side in ipairs({ { near, jx, jz, ny, c.near or 'round', 1, away - gap }, { -near, kx, kz, fy, c.far or 'round', -1, SIDE } }) do
        local right, px, pz, py, kind, sign, far = side[1], side[2], side[3], side[4], side[5], side[6], side[7]
        local circleHere = kind == 'round'
        local stop = circleHere and 21.6 or 4.6
        table.insert(shapes[1], 1, { line = { px, py, pz, px + 0.5, py, pz }, bed = PAD * 2 + 2, side = 2.5, blend = 10 })
        -- the main road, up to the bridge
        local main = over(far - stop, py, BRIDGE, PAD - stop, sign)
        build(main) add('main', backwards(main), { bridge = 'first', finish = circleHere and 'round' or 'lights' })
        -- and the road that comes from the land goes on to the edge of the junction, in one bend
        if sign == 1 then
            local a, b = place(far + stop)
            local way = from == 1 and -1 or 1                            -- which way its line runs: 1 = to the highway
            a, b = a + az * way * shift, b - ax * way * shift            -- the line lies left of the lanes, seen the way it runs
            local back = max(0, min(36, road.length / 3))
            local qx, _, qz, qh = on(road, from == 1 and back or road.length - back)
            local ux, uz = sin(qh) * way, cos(qh) * way                  -- there, towards the highway
            local long = sqrt((a - qx) ^ 2 + (b - qz) ^ 2)
            local more, n = {}, max(2, ceil(long / 4))
            for i = 0, n do
                local s = i / n
                local e, f, g, k = 2 * s ^ 3 - 3 * s ^ 2 + 1, s ^ 3 - 2 * s ^ 2 + s, -2 * s ^ 3 + 3 * s ^ 2, s ^ 3 - s ^ 2
                local mx, mz = e * qx + f * ux * long + g * a - k * ax * long, e * qz + f * uz * long + g * b - k * az * long
                local d = min(1, s * long / max(1, back))
                local my = d < 1 and select(2, on(road, from == 1 and back * (1 - d) or road.length - back * (1 - d))) or py
                push(more, mx, my, mz)
            end
            road.ends = road.ends or {}
            road.ends[from == 1 and 1 or 2] = { back = back, line = more, way = way,
                finish = kind == 'round' and 'round' or 'lights' }
            local mid = {}
            for i = #more - 2, max(1, #more - 23), -3 do push(mid, more[i] - az * way * shift, more[i + 1], more[i + 2] + ax * way * shift) end
            add('end', mid)
        end
        if circleHere then
            add('ring', circle(px, py, pz, 18), { closed = true })
            add('cycle', circle(px, py, pz, 30), { closed = true })
        else
            local a, b = place(sign * (far - 4))
            local d, e = place(sign * (far + 4))
            add('patch', { round(a), round(py), round(b), round(d), round(py), round(e) }, { arms = sign == 1 and 4 or 3 })
        end
        -- two slip roads: to the junction and away from it
        for u = -1, 1, 2 do
            local begin = m + u * LEAVE
            local sx, _, sz, sh = on(highway, begin)
            sx, sz = sx + cos(sh) * right * BESIDE, sz - sin(sh) * right * BESIDE
            local go = u < 0 and sh or sh + pi                          -- along the highway, to the bridge
            local tx, tz, th = sin(h), cos(h), u < 0 and h or h + pi
            local turn = right * -u
            local p, radius = swing(sx, sz, go, px + tx * u * stop, pz + tz * u * stop, th, turn)
            if p then
                local line, length, leave = {}, 0, nil
                local run = { 0 }
                for i = 2, #p do run[i] = run[i - 1] + sqrt((p[i][1] - p[i - 1][1]) ^ 2 + (p[i][2] - p[i - 1][2]) ^ 2) end
                length = run[#p]
                local beside, clear = {}, nil
                for i = 1, #p do
                    local d, where = nearest(highway, p[i][1], p[i][2], m, 460)
                    if not clear and d > 18 then clear = abs(where - begin) end
                    local _, hy = on(highway, where)
                    beside[i] = hy
                    if not leave and d > 20 then leave = run[i] end
                end
                leave = leave or 0
                local steep = 0
                local y0
                for i = 1, #p do
                    local s = climb((run[i] - leave) / (length - (PAD - stop) - leave))
                    local y1 = beside[i] * (1 - s) + py * s
                    if y0 then steep = max(steep, abs(y1 - y0) / max(0.1, run[i] - run[i - 1])) end
                    y0 = y1
                    push(line, p[i][1], y1, p[i][2])
                end
                shapes[1][#shapes[1] + 1] = { line = line, bed = 9, side = 1.8, blend = 3 }
                -- the traffic on this side comes from there: this one leaves the highway
                local off_ = u * right < 0
                add('slip', off_ and line or backwards(line), { finish = off_ and (circleHere and 'round' or 'lights') or nil, off = off_ })
                exits[#exits + 1] = { at = round(begin), side = right, way = u, off = off_, clear = round(clear or 80) }
                if steep > 0.085 or radius < 60 then
                    Own.Detail(('exit at %d, %d: one of its slip roads climbs %.1f %% and has a bend of %d m. '
                        .. 'Move the crossing along the highway for a better one'):format(x, z, steep * 100, radius))
                end
            else print(('exit at %d, %d: no room for one of its slip roads, it is left out'):format(x, z)) end
        end
    end
    shapes[3][#shapes[3] + 1] = { highway = highway, m = m, lanes = true }
    Own.Detail(('roads: exit at %d, %d: highway %.1f m, bridge %d m, junctions %.1f and %.1f m'):format(x, z, y, deck, ny, fy))
end

AddWorldStep('ground', function(w)
    if not w.laid then return end
    lines = {}
    local highways, others = {}, {}
    for _, r in ipairs(w:laid()) do
        local road = measured(r.line)
        road.kind, road.width, road.bridges = r.kind, r.width, r.bridges
        table.insert(r.kind == 'highway' and highways or others, road)
    end
    -- the ends that go into a town
    local towns = w:towns()
    --- is this in a town, and does it get narrow there: at streets of ours (w:tile) it goes on as it is
    local function gate(x, z)
        for _, t in ipairs(towns) do for _, q in ipairs(t.squares) do
            local a, b = x - q.x, z - q.z
            if a > -4 and a < 154 and b > -4 and b < 154 then return true, not q.own end
        end end
        return false
    end

    local shapes = { {}, {}, {} }
    for _, c in ipairs(drawing.crossings or {}) do
        local highway, m, best = nil, 0, 400
        for _, r in ipairs(highways) do local d, at = nearest(r, c.x, c.z) if d < best then highway, m, best = r, at, d end end
        local road, from, least = nil, 1, 420
        for _, r in ipairs(others) do
            for e = 1, 2 do
                local i = e == 1 and 1 or #r.line - 2
                local d = sqrt((r.line[i] - c.x) ^ 2 + (r.line[i + 2] - c.z) ^ 2)
                if d < least and not gate(r.line[i], r.line[i + 2]) then road, from, least = r, e, d end
            end
        end
        if highway and road then
            local i = from == 1 and 1 or #road.line - 2
            local d, at = nearest(highway, road.line[i], road.line[i + 2], m, 400)
            local room = c.to and 60 or LEAVE + LANE
            if d < 200
                or d > 300 then
                    print(('crossing at %d, %d: no exit there. The road ends %d m from the highway and it has to be 200 to 300 (244 is best)'):format(c.x, c.z, d))
            elseif at < room
                or at > highway.length - room then
                    print(('crossing at %d, %d: no exit there. It is too close to the end of the highway: %d m is the least'):format(c.x, c.z, room))
            else exit_(w, c, highway, at, road, from, shapes) end
        else print(('crossing at %d, %d: no exit there. %s'):format(c.x, c.z, highway and 'No road ends within 300 m of it'
                or 'There is no highway at that place')) end
    end

    -- the ground: room for the extra lanes, the junctions, the ramps and slip roads, the ends of the roads, and last the highway
    -- itself, so no bank lies on it
    local function lane(r, e, from, to, off)
        local line = {}
        for k = 0, floor((to - from) / 4) do
            local x, y, z, h = on(r, e.at + e.way * (from + k * 4))
            push(line, x + cos(h) * e.side * off, y, z - sin(h) * e.side * off)
        end
        return line
    end
    for _, r in ipairs(highways) do for _, e in ipairs(r.exits or {}) do
            w:shape{ line = lane(r, e, -40, LANE, 13), bed = 9, side = 2, blend = 4, banks = BankCover } end end
    -- smooth slopes at an exit, with the same cover
    for k = 1, 2 do for _, s in ipairs(shapes[k]) do s.banks = BankCover w:shape(s) end end
    local done = {}
    for _, e in ipairs(shapes[3]) do
        local line = stretch(e.highway, e.m)
        local key = e.highway.kind .. line[1] .. '/' .. line[3]
        if not done[key] then done[key] = true w:shape{ line = line, bed = e.highway.width + 2, side = 0.7, blend = 0 } end
    end

    -- the paint of the game under the new roads, a little narrower than what lies over it
    local wide = { slip = 5, main = 6.6, lane = 6.6, ring = 6.2, square = 18, patch = 6.6, ['end'] = 5 }
    for _, r in ipairs(lines) do
        if wide[r.kind] then
            local l = r.line
            -- a crossing without a road on the far side: no paint behind its pavement
            if r.kind == 'patch' and r.arms == 3 then l = { l[1], l[2], l[3], l[4] - (l[4] - l[1]) * 0.4, l[5],
                    l[6] - (l[6] - l[3]) * 0.4 } end
            w:paint{ line = l, width = wide[r.kind], surface = 'asphalt', over = true }
        end
    end
    for _, r in ipairs(highways) do
        for _, e in ipairs(r.exits or {}) do
            w:paint{ line = lane(r, e, 0, LANE - 10, 12.6), width = 3.4, surface = 'asphalt', over = true }
        end
    end
    -- nothing grows through them, and trees and wrecks stay beside them; the drawn roads themselves have this from the
    -- game (RegisterRoadKind)
    if w.clear then
        local bare = { slip = 8, main = 17.4, lane = 17.4, ring = 11.4, cycle = 3.4, square = 20.6, patch = 12.4, ['end'] = 6 }
        local out = { slip = max(2, WILD - 1.5), ring = 9, square = max(2, WILD - 1.3) }
        --- Where the land beside a road lies lower the oldest oaks down there would hang in it: their crown begins 6
        -- metres up and reaches 22. There they stay as far away as that.
        local function deep(r)
            local half = HALF[r.kind]
            for side = -1, 1, 2 do
                local run, was, x, y, z = {}, false, nil, nil, nil
                for k = 0, half and ceil(r.length / 12) or -1 do
                    local px, py, pz, h = on(r, min(r.length, k * 12))
                    local c, s, low = cos(h) * side, sin(h) * side, false
                    for off = half + 9, half + 23, 7 do low = low or py - w:height(px + c * off, pz - s * off) > 1.2 end
                    local ax, az = px + c * (half + 12), pz - s * (half + 12)
                    -- from the place before the first low one to the place after the last
                    if low and not was and x then push(run, x, y, z) end
                    if low or was then push(run, ax, py, az) end
                    if run[4] and (not low or k * 12 >= r.length) then
                        w:clear{ line = run, width = 0, beside = 11.5 }
                        run = {}
                    end
                    was, x, y, z = low, ax, py, az
                end
            end
        end
        if WILD > 0 then
            for _, list in ipairs{ highways, others } do for _, r in ipairs(list) do deep(r) end end
            for _, l in ipairs(lines) do if HALF[l.kind] then local r = measured(l.line) r.kind = l.kind deep(r) end end
        end
        for _, r in ipairs(lines) do
            if r.kind == 'patch' then -- with the pavement round its corners
                local l = r.line
                local dx, dz = l[4] - l[1], l[6] - l[3]
                w:clear{ line = { l[1] - dx, l[2], l[3] - dz, l[4] + dx, l[5], l[6] + dz }, width = 22, beside = 4 }
            elseif bare[r.kind] then w:clear{ line = r.line, width = bare[r.kind], beside = out[r.kind] or 6 } end
        end
        for _, r in ipairs(highways) do for _, e in ipairs(r.exits or {}) do
                w:clear{ line = lane(r, e, -8, LANE, 14.5), width = 6, beside = 6 } end end
        -- the last bit of a road from the land has a line of its own: its cycle path too stays bare
        for _, r in ipairs(others) do
            for _, e in pairs(r.ends or {}) do
                if r.kind == 'provincial' then
                    local p = {}
                    for i = 1, #e.line - 2, 3 do
                        local j, k = max(1, i - 3), min(#e.line - 2, i + 3)
                        local h = atan2(e.line[k] - e.line[j], e.line[k + 2] - e.line[j + 2])
                        push(p, e.line[i] - cos(h) * 6.5 * e.way, e.line[i + 1], e.line[i + 2] + sin(h) * 6.5 * e.way)
                    end
                    w:clear{ line = p, width = 5, beside = 5 }
                else w:clear{ line = e.line, width = 13, beside = 5 } end
            end
        end
    end

    -- guard rails where the land beside a road lies low, and before and after a bridge
    local function guards(r, bridges)
        local x, out = RAIL[r.kind], {}
        if not x then return out end
        for side = -1, 1, 2 do
            local need, n = {}, floor(r.length / 8)
            for k = 0, n do
                local px, py, pz, h = on(r, k * 8)
                local low = 1e9
                for off = x + 5, x + 8, 3 do low = min(low, w:height(px + cos(h) * side * off, pz - sin(h) * side * off)) end
                need[k] = py - low > 1.8 and not w:water(px, pz)
            end
            for _, b in ipairs(bridges) do for k = max(0, floor((b.from - 34) / 8)),
                min(n, ceil((b.to + 34) / 8)) do need[k] = true end end
            local list, last = {}, nil
            for k = 0, n do if need[k] then
                if last and k * 8 - last[2] < 48 then last[2] = k * 8 else last = { k * 8, k * 8 } list[#list + 1] = last end
            end end
            -- not where a bridge has its own, and open where a slip road leaves; beside an extra lane it stands further out
            local holes = {}
            for _, b in ipairs(bridges) do holes[#holes + 1] = { b.from - 1, b.to + 1 } end
            for _, e in ipairs(r.exits or {}) do if e.side == side then
                local a, b = e.at - e.way * e.clear, e.at + e.way * LANE
                holes[#holes + 1] = { min(a, b), max(a, b), e }
            end end
            table.sort(holes, function(p, q) return p[1] < q[1] end)
            for _, s in ipairs(list) do if s[2] - s[1] >= 16 then
                local from, to = max(0, s[1] - 12), min(r.length, s[2] + 12)
                for _, g in ipairs(holes) do
                    if g[2] > from and g[1] < to then
                        if g[1] - from > 8 then out[#out + 1] = { from = round(from), to = round(g[1]), x = side * x } end
                        if g[3] then
                            local e = g[3]
                            local function piece(m1, m2, x1, x2) -- metres from where the slip road leaves
                                local a, b = e.at + e.way * m1, e.at + e.way * m2
                                if a > b then a, b, x1, x2 = b, a, x2, x1 end
                                if a >= from - 40 and b <= to + 40 then
                                    out[#out + 1] = { from = round(a), to = round(b), x = side * x1, x2 = side * x2 } end
                            end
                            piece(4, LANE - TAPER, x + 1.5, x + 1.5) piece(LANE - TAPER, LANE, x + 1.5, x)
                        end
                        from = max(from, g[2])
                    end
                end
                if to - from > 8 then out[#out + 1] = { from = round(from), to = round(to), x = side * x } end
            end end
        end
        return out
    end

    -- the roads as they were laid, with their bridges, the ends in a town and the extra lanes
    local count = #lines
    for _, list in ipairs({ highways, others }) do
        for _, r in ipairs(list) do
            local line, bridges = {}, {}
            for i = 1, #r.line do line[i] = round(r.line[i]) end
            for _, b in ipairs(r.bridges or {}) do
                local _, from = nearest(r, b.from.x, b.from.z)
                local _, to = nearest(r, b.to.x, b.to.z)
                bridges[#bridges + 1] = { from = round(from), to = round(to) }
            end
            -- first, last: what is there that changes the road itself ('town': it gets narrow); begins, ends: it goes
            -- into a town, narrow or not
            local town1, narrow1 = gate(line[1], line[3])
            local town2, narrow2 = gate(line[#line - 2], line[#line])
            local one = { bridges = bridges, exits = r.exits, rails = guards(r, bridges), first = narrow1 and 'town' or nil,
                last = narrow2 and 'town' or nil,
                begins = town1 and 'town' or nil, ends = town2 and 'town' or nil }
            -- the bend to the junction in place of its last metres; what is told in metres shifts with it
            for at, e in pairs(r.ends or {}) do
                local cut, new = {}, {}
                local long = measured(e.line).length - e.back
                for i = 1, r.n do local m = at == 1 and r.at[i] or r.length - r.at[i]
                    if m > e.back + 0.5 then push(cut, r.line[i * 3 - 2], r.line[i * 3 - 1], r.line[i * 3]) end end
                local bend = at == 1 and backwards(e.line) or e.line
                for _, v in ipairs(at == 1 and bend or cut) do new[#new + 1] = v end
                for _, v in ipairs(at == 1 and cut or bend) do new[#new + 1] = v end
                line = new
                if at == 1 then
                    one.first = e.finish
                    for _, b in ipairs(bridges) do b.from, b.to = round(b.from + long), round(b.to + long) end
                    for _, g in ipairs(one.rails) do g.from, g.to = round(g.from + long), round(g.to + long) end
                else one.last = e.finish end
            end
            add(r.kind, line, one)
        end
    end
    for i = count, 1, -1 do
        local l = lines[i]
        if l.kind == 'end' then table.remove(lines, i) count = count - 1       -- only paint
        elseif RAIL[l.kind] then local m = measured(l.line) m.kind = l.kind l.rails = guards(m, {}) end
    end
    w:save('roads', { version = 2, leave = LEAVE, lane = LANE, taper = TAPER, roads = lines })
    Own.Detail(('roads: %d drawn roads and %d lines at exits'):format(#lines - count, count))
end)
