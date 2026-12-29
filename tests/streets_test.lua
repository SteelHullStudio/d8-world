-- luajit tests/streets_test.lua resources/d8-world: the streets of made-up towns, with a stand-in for the world step. They meet, square to each other; from every way
-- into a town you get to every other; houses stand beside the streets and not on them, nor on each other; what stands along a street keeps off its lanes and its cycle
-- path; every line runs on without a kink in its height, and no two
-- surfaces that look different lie at one height; the ground of the road outside stays as it was; and the same seed gives the same town. Measured with arithmetic of its own, not with that of the scripts.
local root = arg[1] or 'resources/d8-world'
local sin, cos, sqrt, abs, floor, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min, math.pi
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end

local Town, Make, Pieces = dofile((arg[0]:match('^(.*)/[^/]*$') or 'tests') .. '/towns.lua')(root)

-- ---- measuring ----

local HARD = { lane = true, brick = true, cycle = true, pavement = true, parking = true, kerb = true }
local ON = { lane = true, brick = true, cycle = true }
--- What lies at one height: square metres where the two highest surfaces of the streets look different and lie less than 1.5 mm apart, and where; by cells of half a metre.
local function Level(out)
    local first, second, C = {}, {}, 0.5
    for _, l in ipairs(out.lines) do
        local p, at = l[1], 0
        for i = 1, #p - 7, 4 do
            local dx, dz = p[i + 4] - p[i], p[i + 6] - p[i + 2]
            local long = sqrt(dx * dx + dz * dz)
            dx, dz = dx / long, dz / long
            for _, b in ipairs(l[2]) do
                local from, to = max(b.from, at), min(b.to, at + long)
                if not b.every and to - from > 0.01 then
                    local wide = max(abs(b.x) + b.width / 2, abs(b.x2 or b.x) + (b.width2 or b.width) / 2)
                    local x1, z1, x2, z2 = p[i] + dx * (from - at), p[i + 2] + dz * (from - at), p[i] + dx * (to - at), p[i + 2] + dz * (to - at)
                    local ox, oz = abs(dz) * wide, abs(dx) * wide
                    for cx = floor((min(x1, x2) - ox) / C), floor((max(x1, x2) + ox) / C) do for cz = floor((min(z1, z2) - oz) / C), floor((max(z1, z2) + oz) / C) do
                        local x, z = (cx + 0.37) * C - p[i], (cz + 0.41) * C - p[i + 2]
                        local m, aside = x * dx + z * dz + at, x * dz - z * dx
                        if m >= from and m < to then
                            local u = (m - b.from) / max(1e-6, b.to - b.from)
                            local mid, w = b.x + ((b.x2 or b.x) - b.x) * u, b.width + ((b.width2 or b.width) - b.width) * u
                            if abs(aside - mid) < w / 2 then
                                local y, k = p[i + 1] + (p[i + 5] - p[i + 1]) * (m - at) / long + b.top, cx * 1048576 + cz
                                local a = first[k]
                                if not a or y > a[1] then first[k], second[k] = { y, b.what }, a elseif not second[k] or y > second[k][1] then second[k] = { y, b.what } end
                            end
                        end
                    end end
                end
            end
            at = at + long
        end
    end
    local all, where = 0, nil
    for k, a in pairs(second) do
        local b = first[k]
        if b[2] ~= a[2] and b[1] - a[1] < 0.0015 then all = all + C * C where = where or ('%s and %s at %.1f, %.1f'):format(b[2], a[2], (floor(k / 1048576 + 0.5) + 0.37) * C, ((k + 524288) % 1048576 - 524288 + 0.41) * C) end
    end
    return all, where
end
--- How far a line lies from straight, in height: the game lets it run on without a kink, so what is bent in this list lies somewhere else there. Humps are round.
local function Bent(out)
    local most, where = 0, nil
    for _, l in ipairs(out.lines) do
        local p, long = l[1], 0
        for i = 5, #p, 4 do long = long + sqrt((p[i] - p[i - 4]) ^ 2 + (p[i + 2] - p[i - 2]) ^ 2) end
        local at, y1, y2 = 0, p[2], p[#p - 2]
        for i = 5, #p, 4 do
            at = at + sqrt((p[i] - p[i - 4]) ^ 2 + (p[i + 2] - p[i - 2]) ^ 2)
            local d = l[2][1].what == 'hump' and 0 or abs(p[i + 1] - y1 - (y2 - y1) * at / long)
            if d > most then most, where = d, ('%.1f, %.1f'):format(p[i], p[i + 2]) end
        end
    end
    return most, where
end
--- Metres of asphalt that go on beyond a kerb, and where: a kerb stands at the edge of it, or in the middle as an island.
local function Beyond(out)
    local all, where = 0, nil
    for _, l in ipairs(out.lines) do for _, b in ipairs(l[2]) do if b.what == 'kerb' and not b.every and abs(b.x) > 1 then for _, a in ipairs(l[2]) do if a.what == 'lane' then
        local from, to, side = max(a.from, b.from), min(a.to, b.to), b.x > 0 and 1 or -1
        for m = from + 0.5, to - 0.4, 0.5 do
            local u, v = (m - a.from) / (a.to - a.from), (m - b.from) / (b.to - b.from)
            local edge = side * (a.x + ((a.x2 or a.x) - a.x) * u) + (a.width + ((a.width2 or a.width) - a.width) * u) / 2
            local kerb = side * (b.x + ((b.x2 or b.x) - b.x) * v) + (b.width + ((b.width2 or b.width) - b.width) * v) / 2
            if edge > kerb + 0.02 then
                all = all + 0.5
                if not where then
                    local p, at = l[1], 0
                    for i = 5, #p, 4 do
                        local long = sqrt((p[i] - p[i - 4]) ^ 2 + (p[i + 2] - p[i - 2]) ^ 2)
                        if at + long >= m or i > #p - 4 then where = ('%.1f m of it at %.0f, %.0f'):format(edge - kerb, p[i], p[i + 2]) break end
                        at = at + long
                    end
                end
            end
        end
    end end end end end
    return all, where
end
--- The sides of kerbs that slant: metres of them, metres that do not look to lanes (or to what lies as low), and metres of a high kerb that stands upright.
local function Slanting(out)
    local C, low, all, wrong, upright, where = 0.25, {}, 0, 0, 0, nil
    local function Key(x, z) return floor(x / C) * 1048576 + floor(z / C) end
    Pieces(out, { lane = true, brick = true, parking = true, cycle = true, hump = true }, function(_, x, z, dx, dz, from, to, x1, w1, x2, w2)
        for m = from, to, 0.2 do
            local u = (m - from) / (to - from)
            local mid, w = x1 + (x2 - x1) * u, w1 + (w2 - w1) * u
            for a = mid - w / 2, mid + w / 2, 0.2 do low[Key(x + dx * m + dz * a, z + dz * m - dx * a)] = true end
        end
    end)
    for _, l in ipairs(out.lines) do for _, b in ipairs(l[2]) do if b.what == 'kerb' and b.top >= 0.1 then
        if not b.lean then upright = upright + b.to - b.from else
            local side = b.lean[2] > 0 and 1 or -1
            Pieces({ lines = { { l[1], { b } } } }, { kerb = true }, function(_, x, z, dx, dz, from, to, x1, w1, x2, w2)
                local m, a = (from + to) / 2, (x1 + x2) / 2 + side * ((w1 + w2) / 4 + 0.35)
                local px, pz = x + dx * m + dz * a, z + dz * m - dx * a
                all = all + to - from
                if not low[Key(px, pz)] then wrong = wrong + to - from where = where or ('%.1f, %.1f'):format(px, pz) end
            end)
        end
    end end end
    return all, wrong, upright, where
end
--- Ends of cycle paths where a cyclist finds nothing to go on: no lane, bricks or other cycle path half a metre further, nor beside the last metre of it.
local function Loose(out, world)
    local C, on, all, where = 0.5, {}, 0, nil
    local function Key(x, z) return floor(x / C) * 1048576 + floor(z / C) end
    Pieces(out, ON, function(_, x, z, dx, dz, from, to, x1, w1, x2, w2)
        for m = from + 0.1, to, 0.25 do
            local u = (m - from) / (to - from)
            local mid, w = x1 + (x2 - x1) * u, w1 + (w2 - w1) * u
            for a = mid - w / 2 + 0.05, mid + w / 2, 0.25 do on[Key(x + dx * m + dz * a, z + dz * m - dx * a)] = true end
        end
    end)
    --- At the side of the town, where the path of the road outside goes on.
    local function Outside(x, z)
        for _, r in ipairs(world.laid) do for _, i in ipairs{ 1, #r.line - 2 } do if abs(r.line[i] - x) < 9 and abs(r.line[i + 2] - z) < 9 and (abs(r.line[i] - x) < 0.6 or abs(r.line[i + 2] - z) < 0.6) and r.kind ~= 'highway' then return true end end end
    end
    local count = 0
    for _, l in ipairs(out.lines) do for _, b in ipairs(l[2]) do if b.what == 'cycle' and not b.every then for n = -1, 1, 2 do
        local m = n < 0 and b.from or b.to
        --- A place m metres along the line and a metres to the right of the path.
        local function At(m, a)
            local p, at = l[1], 0
            for i = 1, #p - 7, 4 do
                local dx, dz = p[i + 4] - p[i], p[i + 6] - p[i + 2]
                local long = sqrt(dx * dx + dz * dz)
                if m <= at + long or i > #p - 11 then
                    dx, dz, a = dx / long, dz / long, a + (n < 0 and b.x or b.x2 or b.x)
                    local x, z = p[i] + dx * (m - at) + dz * a, p[i + 2] + dz * (m - at) - dx * a
                    return on[Key(x, z)], x, z
                end
                at = at + long
            end
        end
        count = count + 1
        local side = b.width / 2 + 0.7
        local _, x, z = At(m, 0)
        if not (At(m + n * 0.6, 0) or At(m + n * 0.6, -0.5) or At(m + n * 0.6, 0.5) or At(m - n * 0.8, side) or At(m - n * 0.8, -side) or Outside(x, z)) then
            all, where = all + 1, (where and where .. '; ' or '') .. ('%.0f, %.0f'):format(x, z)
        end
    end end end end
    return all, where, count
end
local function Curve(c)        -- a street as places a metre or so apart
    local out = {}
    for i = 1, #c - 7, 6 do
        for k = i == 1 and 0 or 1, 40 do
            local t = k / 40 local u = 1 - t
            out[#out + 1] = { u ^ 3 * c[i] + 3 * u * u * t * c[i + 2] + 3 * u * t * t * c[i + 4] + t ^ 3 * c[i + 6], u ^ 3 * c[i + 1] + 3 * u * u * t * c[i + 3] + 3 * u * t * t * c[i + 5] + t ^ 3 * c[i + 7] }
        end
    end
    return out
end
local function Near(l, x, z)
    local best, way = 1e9, 0
    for i = 1, #l - 1 do
        local ax, az, dx, dz = l[i][1], l[i][2], l[i + 1][1] - l[i][1], l[i + 1][2] - l[i][2]
        local n = max(1e-9, dx * dx + dz * dz)
        local t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / n))
        local d = sqrt((ax + dx * t - x) ^ 2 + (az + dz * t - z) ^ 2)
        if d < best then best, way = d, math.atan2(dx, dz) end
    end
    return best, way
end
local function Text(t)
    if type(t) ~= 'table' then return tostring(t) end
    local keys = {} for k in pairs(t) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for i, k in ipairs(keys) do keys[i] = tostring(k) .. '=' .. Text(t[k]) end
    return '{' .. table.concat(keys, ',') .. '}'
end

-- what may stand on a lane: cars, wrecks and what people left
local loose, stands = {}, {}
for what, t in pairs(Street.Rules().things) do
    local function Names(list) for _, b in pairs(list) do if type(b) == 'table' and type(b[1]) == 'string' and type(b[2]) == 'number' then stands[b[1]] = what elseif type(b) == 'table' then Names(b) else stands[b] = what end end end
    if what == 'car' or what == 'wreck' or what == 'litter' then for _, b in ipairs(t.blocks) do loose[type(b) == 'table' and b[1] or b] = true end else Names(t.blocks) end
end

local function Look(name, world)
    local out = Make(world)
    local plots, n = out.plots, 0
    -- houses
    local on, over, away, grid = {}, 0, 0, {}
    for i, p in ipairs(plots) do
        for a = floor(p.x / 25), floor((p.x + p.width) / 25) do for b = floor(p.z / 25), floor((p.z + p.depth) / 25) do local k = a * 65536 + b grid[k] = grid[k] or {} table.insert(grid[k], p) end end
        for q = i + 1, #plots do local o = plots[q] if p.x < o.x + o.width and o.x < p.x + p.width and p.z < o.z + o.depth and o.z < p.z + p.depth then over = over + 1 end end
    end
    Pieces(out, HARD, function(what, x, z, dx, dz, from, to, c1, w1, c2, w2)
        local steps = max(1, math.ceil(to - from))
        for i = 0, steps do
            local t = i / steps local m, c, w = from + (to - from) * t, c1 + (c2 - c1) * t, w1 + (w2 - w1) * t
            for _, o in ipairs{ c - w / 2 + 0.3, c, c + w / 2 - 0.3 } do
                local px, pz = x + dx * m + dz * o, z + dz * m - dx * o
                for _, p in ipairs(grid[floor(px / 25) * 65536 + floor(pz / 25)] or {}) do
                    if min(px - p.x, p.x + p.width - px, pz - p.z, p.z + p.depth - pz) > 0.3 and w > 0.5 then on[p] = ('%s at %.0f, %.0f in the plot of %d m at %d, %d'):format(what, px, pz, p.width, p.x, p.z) end
                end
            end
        end
    end)
    local first for _, t in pairs(on) do n = n + 1 first = first or t end
    check(n == 0, ('%s: %d plots along %d streets, none on a street%s'):format(name, #plots, #out.streets, first and ': ' .. n .. ' are, ' .. first or ''))
    check(over == 0 and #plots > 3 * out.tiles, name .. ': no plot on another, more than three a square' .. (over > 0 and ': ' .. over .. ' are' or ''))
    -- what stands along the streets; not on the bricks of a yard where one ends (tests/ends_test.lua)
    local yards = {}
    for _, st in ipairs(out.streets) do for _, e in ipairs{ st.first or false, st.last or false } do if e and e.yard then yards[#yards + 1] = { st, e } end end end
    local function AtYard(x, z)
        for _, y in ipairs(yards) do
            local ax, az, h = Street.Beyond(y[1], y[2], 0, 0)
            local t, a = (x - ax) * sin(h) + (z - az) * cos(h), (x - ax) * cos(h) - (z - az) * sin(h)
            if t > 0 and t < 14 and abs(a) < 7 then return true end
        end
    end
    local things, deep, bad = {}, {}, nil
    for _, b in ipairs(out.blocks) do if stands[b.name] and not loose[b.name] and not AtYard(b.x + 0.5, b.z + 0.5) then things[#things + 1] = b end end
    local cells = {}
    for i, b in ipairs(things) do local k = floor((b.x + 0.5) / 16) * 65536 + floor((b.z + 0.5) / 16) cells[k] = cells[k] or {} table.insert(cells[k], i) end
    Pieces(out, ON, function(what, x, z, dx, dz, from, to, c1, w1, c2, w2)
        local mx, mz, r = x + dx * (from + to) / 2, z + dz * (from + to) / 2, (to - from) / 2 + 12
        for a = floor((mx - r) / 16), floor((mx + r) / 16) do for b = floor((mz - r) / 16), floor((mz + r) / 16) do for _, i in ipairs(cells[a * 65536 + b] or {}) do
            local px, pz = things[i].x + 0.5 - x, things[i].z + 0.5 - z
            local m, o = px * dx + pz * dz, px * dz - pz * dx
            if m >= from and m <= to then
                local t = (m - from) / max(1e-6, to - from)
                local d = (w1 + (w2 - w1) * t) / 2 - abs(o - c1 - (c2 - c1) * t)
                if d > (deep[i] or 0.02) then deep[i] = d bad = ('%s %.2f m on the %s at %d, %d'):format(stands[things[i].name], d, what, things[i].x, things[i].z) end
            end
        end end end
    end)
    n = 0 for _ in pairs(deep) do n = n + 1 end
    check(n == 0 and #things > 20, ('%s: %d things stand along them, none with its foot on a lane or a cycle path%s'):format(name, #things, bad and ': ' .. n .. ' do, ' .. bad or ''))
    -- how the streets meet
    local lines, group, joined, off, gap, gates = {}, {}, 0, 0, 0, {}
    local file = out.files.streets.streets
    for i, s in ipairs(file) do lines[i], group[i] = Curve(s.curve), i end
    local function Root(a) while group[a] ~= a do a = group[a] end return a end
    for i, s in ipairs(file) do for _, e in ipairs{ s.first and { s.first, 1, 2 } or false, s.last and { s.last, #lines[i], #lines[i] - 1 } or false } do
        if e then
            local p, q = lines[i][e[2]], lines[i][e[3]]
            if e[1].on and e[1].on ~= i then
                local d, way = Near(lines[e[1].on], p[1], p[2])
                local turn = abs((math.atan2(q[1] - p[1], q[2] - p[2]) - way + pi / 2) % pi - pi / 2) * 180 / pi
                joined, off, gap = joined + 1, max(off, 90 - turn), max(gap, d)
                group[Root(i)] = Root(e[1].on)
            elseif e[1].gate then gates[#gates + 1] = i
            elseif not e[1].on then
                for k, o in ipairs(lines) do if k ~= i then for _, r in ipairs{ o[1], o[#o] } do if abs(r[1] - p[1]) + abs(r[2] - p[2]) < 0.1 then group[Root(i)] = Root(k) end end end end
            end
        end
    end end
    check(joined > 0 and gap < 0.35 and off < 10, ('%s: %d streets end on another, %.2f m from its middle at most and %.0f degrees askew'):format(name, joined, gap, off))
    local parts = {} for _, g in ipairs(gates) do parts[Root(g)] = true end
    n = 0 for _ in pairs(parts) do n = n + 1 end
    check(#gates == #world.laid and n == 1, ('%s: %d ways in, from each you get to all others'):format(name, #gates))
    -- the ground outside a way in: a bed goes on past an end of its line that is not flat, half as far as it is wide, and slopes on from there
    local moved, asked = nil, 0
    for _, r in ipairs(world.laid) do
        local l, k = r.line, #r.line
        local here = abs(l[1] - world.town.x) + abs(l[3] - world.town.z) < abs(l[k - 2] - world.town.x) + abs(l[k] - world.town.z)
        local x, z, u, v = l[1], l[3], l[4], l[6]
        if not here then x, z, u, v = l[k - 2], l[k], l[k - 5], l[k - 3] end
        local long = sqrt((u - x) ^ 2 + (v - z) ^ 2)
        u, v = (u - x) / long, (v - z) / long
        for _, far in ipairs{ 1, 5, 15 } do for aside = -12, 12, 3 do
            local px, pz = x + u * far + v * aside, z + v * far - u * aside
            asked = asked + 1
            for _, s in ipairs(out.shapes) do
                local q, m, best, past = s.line, #s.line, 1e9, false           -- the place on its line nearest to this one
                for i = 1, m - 5, 3 do
                    local dx, dz = q[i + 3] - q[i], q[i + 5] - q[i + 2]
                    local at = ((px - q[i]) * dx + (pz - q[i + 2]) * dz) / max(1e-9, dx * dx + dz * dz)
                    local c = max(0, min(1, at))
                    local d = sqrt((q[i] + dx * c - px) ^ 2 + (q[i + 2] + dz * c - pz) ^ 2)
                    if d < best then best, past = d, i == 1 and at < 0 or i == m - 5 and at > 1 end
                end
                if best < s.bed / 2 + (s.reach or 1e9) and not (past and s.ends == 'flat') then moved = moved or ('%.0f m outside, at %.0f, %.0f'):format(far, px, pz) end
            end
        end end
    end
    check(not moved and #out.shapes > 0, ('%s: the ground 1, 5 and 15 m outside every way in stays as it was (%d places)%s'):format(name, asked, moved and ', but not ' .. moved or ''))
    local bent, there = Bent(out)
    check(bent < 0.002, ('%s: %d lines, none with a kink in its height%s'):format(name, #out.lines, bent < 0.002 and '' or (', but one of %.0f mm at %s'):format(bent * 1000, there)))
    local level, spot = Level(out)
    check(level < 1, ('%s: %.1f m2 of two surfaces that look different at one height%s'):format(name, level, spot and ', the first: ' .. spot or ''))
    local beyond, spot2 = Beyond(out)
    check(beyond == 0, ('%s: no asphalt behind a kerb%s'):format(name, spot2 and (', but along %.0f m, the first: %s'):format(beyond, spot2) or ''))
    local slant, away, upright, spot4 = Slanting(out)
    check(slant > 100 and away < slant * 0.02 and upright < 0.01, ('%s: %.0f m of kerb slants, %.1f m of it not to the lanes, %.1f m stands upright%s'):format(name, slant, away, upright, spot4 and ', the first: ' .. spot4 or ''))
    local loose, spot3, asked2 = Loose(out, world)
    check(loose == 0, ('%s: %d ends of cycle paths, each on lanes or on another path%s'):format(name, asked2, spot3 and (', but %d in the grass, at %s'):format(loose, spot3) or ''))
    check(Text(Make(world).files) == Text(out.files), name .. ': the same seed gives the same town')
end

local quiet = print
print = function(s) if not tostring(s):match('^streets: ') then quiet(s) end end       -- not what the scripts themselves tell
Look('a village', Town('countrytown', 2, 2, { { 'provincial', 'west', 0, true }, { 'village', 'north', 1 } }, 11))
Look('a town', Town('town', 3, 4, { { 'provincial', 'west', 1 }, { 'provincial', 'east', 2, true }, { 'highway', 'south', 1, true } }, 5))
Look('a city', Town('citybig', 5, 5, { { 'highway', 'west', 2, true }, { 'highway', 'east', 1 }, { 'provincial', 'north', 3 }, { 'provincial', 'south', 1, true }, { 'village', 'north', 0 } }, 77))
-- the game has a name of its own for the edge of a village in the forest: it gets the same farms and lanes there
local function Village(edge)
    local world, west, south = Town('countrytown', 4, 3, { { 'provincial', 'east', 1, true }, { 'village', 'north', 2 } }, 23), 1e9, 1e9
    for _, q in ipairs(world.town.squares) do west, south = math.min(west, q.x), math.min(south, q.z) end
    for _, q in ipairs(world.town.squares) do if q.x == west or q.z == south then q.district = edge end end
    local out, farms = Make(world), 0
    for _, p in ipairs(out.plots) do if p.width == 60 and not p.name then farms = farms + 1 end end
    return Text(out.plots) .. Text(out.files), farms
end
local field, farms = Village('rural')
local forest, same = Village('forest_rural')
check(field == forest and farms == same and farms > 0, ('a village in the forest is laid out as any other, with %d plots for a farm (%d)'):format(same, farms))
quiet(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
