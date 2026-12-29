-- How the streets of our towns end (preset: streets = 'own'). Every end that goes nowhere becomes one of the kinds in
-- shared/streets.lua (ends), by what lies behind it:
--   house   a house right behind it: a garden path or a drive goes on to it
--   street  another street, right behind it or near enough for a path: a way through on foot or by bicycle
--   field   open ground: a turning circle, a gate with a farm track, a path to a bench
-- Chosen in the step 'ground', when the houses stand there, by the first script that asks for the streets
-- (Street.Plan), and kept in their file. The server lays the bricks (shared/strips.lua), world/furniture.lua puts there
-- what stands at it, and world/streets.lua gives the ground its paths.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min, math.pi
local SQUARE = 8            -- degrees a street may lie askew where a fence stands across its end

local function Random(seed)
    local n = floor(abs(seed)) % 2147483646 + 1
    return function(a, b) n = n * 48271 % 2147483647 local r = n / 2147483647 return a and a + (b - a) * r or r end
end
--- Is it that one, or one of that list? Nothing given: always.
local function Has(list, what)
    if type(list) ~= 'table' then return list == nil or list == what end
    for i = 1, #list do if list[i] == what then return true end end
    return false
end
--- Things by squares of 100 metres: put one in, and get all within a square or two of a place.
local function Cells()
    local cells = {}
    local function Put(x, z, thing)
        local k = floor(x / 100) * 65536 + floor(z / 100)
        local c = cells[k]
        if not c then c = {} cells[k] = c end
        c[#c + 1] = thing
    end
    local function Near(x, z, far, each)
        for i = floor(x / 100) - far, floor(x / 100) + far do for j = floor(z / 100) - far, floor(z / 100) + far do
            local c = cells[i * 65536 + j]
            if c then for n = 1, #c do each(c[n]) end end
        end end
    end
    return Put, Near
end

--- Gives every end without a kind one of them. all: the streets, ready to measure; greens: the squares between them.
-- True when there was one to give.
function Street.Decide(w, all, greens)
    local rules, list = Street.Rules(), {}
    for _, st in ipairs(all) do for _, e in ipairs{ st.first or false, st.last or false } do
        if e and e.yard and e.kind == nil then
            local x, z, h = Street.Beyond(st, e, 0, 0)
            list[#list + 1] = { st = st, e = e, n = #list + 1, x = x, z = z, h = h, can = {} }
        end
    end end
    local kinds, yard = rules.ends, rules.yard or {}
    if not kinds or not list[1] then return false end
    local HOUSE, BEHIND, REACH, STEEP, APART = yard.house or 16, yard.street or 12, yard.reach or 90, yard.steep or 0.25, yard.apart or 250
    local AROUND = max(REACH, 80) + 15          -- so far around an end is looked
    local names, random = {}, Random(w.seed * 5 + 77)
    for name, kind in pairs(kinds) do if kind and (kind.often or 1) > 0 then names[#names + 1] = name end end
    table.sort(names)

    -- what is in the way: the buildings, and (only looked up when an end lies at open ground) the roads outside, the
    -- railways and the greens, as squares round their places
    local PutHouse, Houses = Cells()
    for _, b in ipairs(w:buildings()) do
        if b.kind ~= 'tile' then PutHouse(b.x + b.width / 2, b.z + b.depth / 2, { b.x, b.z, b.x + b.width, b.z + b.depth }) end
    end
    local Others
    local function Outside()
        local Put
        Put, Others = Cells()
        local function Line(p, step, r) for i = 1, #p, step do Put(p[i], p[i + (step == 2 and 1 or 2)],
                    { p[i] - r, p[i + (step == 2 and 1 or 2)] - r, p[i] + r, p[i + (step == 2 and 1 or 2)] + r }) end end
        for _, r in ipairs(w:laid() or {}) do
            local wide = 0
            for _, p in ipairs(rules.outside[r.kind] or {}) do wide = wide + p[2] end
            Line(r.line, 3, (wide > 0 and wide or 12) / 2 + 2)
        end
        local ok, rails = pcall(w.load, w, 'rails')
        for _, l in ipairs(ok and type(rails) == 'table' and rails.lines or {}) do Line(l.places or {}, 4, 8) end
        -- no path through the wall of the capital
        for _, wall in ipairs(Wall and Wall.All() or {}) do for _, s in ipairs(wall.sides) do for i = 0, s.long, 3 do
            local x, z = Wall.At(s, i, 0)
            Put(x, z, { x - 4, z - 4, x + 4, z + 4 })
        end end end
        for _, g in ipairs(greens or {}) do
            local nx, nz = g.nx or 0, g.nz or 1
            local a, b = abs(nz) * g.long + abs(nx) * g.wide, abs(nx) * g.long + abs(nz) * g.wide
            Put(g.x, g.z, { g.x - a, g.z - b, g.x + a, g.z + b })
        end
    end
    for _, st in ipairs(all) do         -- the box each street lies in
        local l, x0, z0, x1, z1 = st.line, 1e9, 1e9, -1e9, -1e9
        for i = 1, l.n, 3 do local x, z = l.x[i], l.z[i] x0, z0, x1, z1 = min(x0, x), min(z0, z), max(x1, x), max(z1, z) end
        st.box, st.apart = { x0 - AROUND, z0 - AROUND, x1 + AROUND, z1 + AROUND }, Street.Apart(l)
    end
    local squares = {}
    for _, town in ipairs(Street.Towns(w)) do for _, q in ipairs(town.squares or {}) do squares[#squares + 1] = q end end

    --- What lies behind an end, and all kinds that fit there: o.can.
    local function Look(o)
        local st, e, x, z = o.st, o.e, o.x, o.z
        -- t metres straight on from the end and a metres to the right
        local ox, oz = sin(o.h), cos(o.h)
        local function At(t, a) return x + ox * t + oz * a, z + oz * t - ox * a end
        local askew = abs((o.h * 180 / pi + 45) % 90 - 45)
        local inx, inz = Street.Beyond(st, e, -5, 0)
        for _, q in ipairs(squares) do
            if inx >= q.x and inx < q.x + 150 and inz >= q.z and inz < q.z + 150 then o.district = q.district break end
        end
        local houses = {}
        Houses(x, z, 2, function(b) if b[1] < x + AROUND and b[3] > x - AROUND and b[2] < z + AROUND and b[4] > z - AROUND then houses[#houses + 1] = b end end)
        --- A line that is from + step * t after t metres: from where to where it lies between low and high.
        local function Between(from, step, low, high)
            if abs(step) < 1e-9 then if from > low and from < high then return -1e9, 1e9 end return 1e9, -1e9 end
            local a, b = (low - from) / step, (high - from) / step
            return min(a, b), max(a, b)
        end
        --- The first tenth of a metre from 4.6 on that lies past t.
        local function Tenth(t) return t < 4.6 and 4.6 or 4.6 + (floor((t - 4.6) * 10 + 1e-6) + 1) / 10 end
        --- Metres to the first house on a strip that wide, if it is not further than `most`: on three lines along it.
        local function House(half, most)
            local first
            for i = 1, #houses do
                local b = houses[i]
                for a = -half, half, half do
                    local t1, t2 = Between(x + oz * a, ox, b[1], b[3])
                    local t3, t4 = Between(z - ox * a, oz, b[2], b[4])
                    local t = Tenth(max(t1, t3))
                    if t < min(t2, t4) and t <= most and (not first or t < first) then first = t end
                end
            end
            return first
        end
        -- the places of the other streets around, and of its own: street, number
        local ways, m = {}, 0
        for _, s in ipairs(all) do
            local box, l = s.box, s.line
            if x > box[1] and x < box[3] and z > box[2] and z < box[4] then
                local i, apart = 1, s.apart
                while i <= l.n do
                    local dx, dz = l.x[i] - x, l.z[i] - z
                    local far = sqrt(dx * dx + dz * dz)
                    -- one that is too far away is followed by others that are, so many metres long
                    if far < AROUND then ways[m + 1], ways[m + 2] = s, i m, i = m + 2, i + 1 else i = i + max(1, floor((far - AROUND) / apart)) end
                end
            end
        end
        --- Metres to the first other street straight on.
        local function Across()
            local first
            for n = 1, m, 2 do
                local s, l, i = ways[n], ways[n].line, ways[n + 1]
                local dx, dz = x - l.x[i], z - l.z[i]
                if s ~= st and abs(dx) < BEHIND + 12 and abs(dz) < BEHIND + 12 then
                    -- where straight on lies beside this place of it, and where on it
                    local c, d = l.c[i], l.d[i]
                    local t1, t2 = Between(dx * d + dz * c, ox * d + oz * c, -1.2, 1.2)
                    local t3, t4 = Between(dx * c - dz * d, ox * c - oz * d, s.k.left, s.k.right)
                    local t = Tenth(max(t1, t3))
                    if t < min(t2, t4) and t <= BEHIND and (not first or t < first) then first = t end
                end
            end
            return first
        end
        o.far = House(2, HOUSE)
        o.straight = o.far ~= nil
        o.far = o.far or House(4.5, 10)           -- one that is only half behind it
        o.behind = o.far and 'house' or nil
        local across = Across()
        if across and (not o.far or across < o.far) then o.far, o.behind = across, 'street' end
        o.behind = o.behind or 'field'

        -- around an end at open ground: squares of two metres that are taken
        local taken, y = {}, st.y
        local function Key(px, pz) return floor(px / 2) * 65536 + floor(pz / 2) end
        if o.behind == 'field' or o.behind == 'house' and o.far > 12 then
            if not Others then Outside() end
            -- only what lies ahead counts, for no path goes back past the end: the box round that
            local ax, az, bx, bz = x - AROUND, z - AROUND, x + AROUND, z + AROUND
            local besideX, besideZ = min(AROUND, abs(oz) * AROUND + 8), min(AROUND, abs(ox) * AROUND + 8)
            if ox > 0 then ax = x - besideX else bx = x + besideX end
            if oz > 0 then az = z - besideZ else bz = z + besideZ end
            local function Mark(x0, z0, x1, z1)
                x0, z0, x1, z1 = max(x0, ax), max(z0, az), min(x1, bx), min(z1, bz)
                if (x0 + x1 - 2 * x) * ox + (z0 + z1 - 2 * z) * oz + (x1 - x0) * abs(ox) + (z1 - z0) * abs(oz) < 0 then return end
                local from, to = floor(z0 / 2), floor(z1 / 2)
                for i = floor(x0 / 2) * 65536, floor(x1 / 2) * 65536, 65536 do for j = i + from, i + to do taken[j] = true end end
            end
            for _, b in ipairs(houses) do Mark(b[1] - 1, b[2] - 1, b[3] + 1, b[4] + 1) end
            Others(x, z, 1, function(b) Mark(b[1], b[2], b[3], b[4]) end)
            for n = 1, m, 2 do
                local s, l, i = ways[n], ways[n].line, ways[n + 1]
                local px, pz, c, d = l.x[i], l.z[i], l.c[i], l.d[i]
                if (px - x) * ox + (pz - z) * oz > -16 then
                    for a = s.k.left - 1.2, s.k.right + 1.2, 1.5 do
                        taken[floor((px + c * a) / 2) * 65536 + floor((pz - d * a) / 2)] = true end
                end
            end
        end
        local function High(px, pz) return w.height and w:height(px, pz) or y end
        --- Is the ground free and level from there on, to both sides of the end?
        local function Open(deep, half)
            for t = 5.5, deep, 1.5 do for a = -half, half, 1.5 do
                local px, pz = At(t, a)
                if taken[Key(px, pz)] or abs(High(px, pz) - y) > 0.3 then return false end
            end end
            return true
        end
        --- A curve a path can follow, but for its last metres: nothing in the way, dry, and not steep.
        local function Good(curve, last)
            local l, was, at = Street.Line(curve, 2), nil, 0
            for i = 1, l.n do
                local px, pz, s = l.x[i], l.z[i], l.s[i]
                if s <= l.length - last and taken[Key(px, pz)] or w.water and w:water(px, pz) then return false end
                local up = High(px, pz)
                if was and abs(up - was) > STEEP * (s - at) + 0.1 then return false end
                was, at = up, s
            end
            return true
        end
        --- A path to another street, square to it at the end; the shortest that can be.
        local through
        local function Through()
            if through ~= nil then return through end
            local found, px, pz = {}, At(5.2, 0)
            for n = 1, m, 6 do
                local s, l, i = ways[n], ways[n].line, ways[n + 1]
                if s ~= st and l.s[i] > 4 and l.s[i] < l.length - 4 then for q = -1, 1, 2 do
                    local far, nx, nz = q > 0 and s.k.right or -s.k.left, l.c[i] * q, -l.d[i] * q
                    local ex, ez = l.x[i] + nx * far, l.z[i] + nz * far
                    local dx, dz = ex - px, ez - pz
                    local d = sqrt(dx * dx + dz * dz)
                    if d > 8 and d < REACH and (dx * ox + dz * oz) / d > 0.3 and -(dx * nx + dz * nz) / d > 0.5 then
                        found[#found + 1] = { d * (2.6 - (dx * ox + dz * oz) / d + (dx * nx + dz * nz) / d), n,
                            { px, pz, px + ox * d / 3, pz + oz * d / 3, ex + nx * d / 3, ez + nz * d / 3, ex - nx * 0.3,
                                ez - nz * 0.3 } }
                    end
                end end
            end
            table.sort(found, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
            through = false
            for i = 1, min(12, #found) do if Good(found[i][3], 4.5) then through = found[i][3] break end end
            return through
        end
        --- A path or a track into the field, between `least` and `most` metres long: no two with the same length and
        -- bend. Shorter where there is no room.
        local random = Random(floor(x) * 73856093 + floor(z) * 19349663 + w.seed)     -- its own: another end changes nothing here
        local hand = random() < 0.5 and 1 or -1
        local function Into(from, least, most)
            local wide = (0.14 + 0.22 * random()) * hand
            for long = least + (most - least) * (0.35 + 0.65 * random()), least, -4 do for _, bend in ipairs{ wide, -wide, 0.08 * hand, -0.08 * hand } do
                local x0, z0 = At(from, 0)
                local x1, z1 = At(from + long * 0.4, 0)
                local x2, z2 = At(from + long * 0.7, bend * long * 0.5)
                local x3, z3 = At(from + long, bend * long)
                local room = true          -- round the end of it
                for a = -3, 3, 3 do for b = -3, 3, 3 do if taken[Key(x3 + a, z3 + b)] then room = false end end end
                if room and Good({ x0, z0, x1, z1, x2, z2, x3, z3 }, 0) then return { x0, z0, x1, z1, x2, z2, x3, z3 } end
            end end
        end

        o.hand, o.ways, o.lean = hand, {}, math.tan(askew * pi / 180)
        for _, name in ipairs(names) do
            local kind = kinds[name]
            local deep, half = Street.Room(kind)
            local fits = Has(kind.districts, o.district) and (not kind.rows or askew <= SQUARE)
            if not fits then -- not here
            elseif o.behind == 'house' then
                fits = Has(kind.behind, 'house') and deep <= o.far + 0.1 and (not kind.circle or Open(min(deep, o.far - 1.6), half))
            elseif o.behind == 'street' then
                fits = Has(kind.behind, 'street')
            else
                local range, path = kind.path or kind.track, nil
                if kind.path and Has(kind.behind, 'street') and Through() then path = through o.ways[name] = { path }
                else
                    fits = Has(kind.behind, 'field') and Open(deep + 0.5, kind.circle and half or 2)
                    if fits and range then
                        path = Into(5.2, range[2], range[3])
                        o.ways[name], fits = { path, true }, path ~= nil
                    end
                end
            end
            if fits then o.can[#o.can + 1] = name end
        end
    end
    for _, o in ipairs(list) do Look(o) end

    -- those with the least to choose from first; then the kind that is there the least, and never that of the nearest
    -- end that has one
    table.sort(list, function(a, b) if #a.can ~= #b.can then return #a.can < #b.can end return a.n < b.n end)
    local used, done, counts = {}, {}, {}
    for _, o in ipairs(list) do
        local near, best, by = {}, 1e9, nil
        local first, who = 1e9, nil
        for _, d in ipairs(done) do
            local far = sqrt((d.x - o.x) ^ 2 + (d.z - o.z) ^ 2)
            if far < APART then near[d.e.kind] = (near[d.e.kind] or 0) + 2 - far / APART end
            if far < first then first, who = far, d.e.kind end
        end
        for _, name in ipairs(o.can) do
            local score = (used[name] or 0) / (kinds[name].often or 1) + (near[name] or 0) * 20 + (name == who and first < 2 * APART and 1000 or 0) + random() * 0.5
            if score < best then best, by = score, name end
        end
        if by then
            local e, kind, way = o.e, kinds[by], o.ways[by]
            e.kind, e.hand = by, o.hand
            if o.behind == 'street' and kind.drive then e.long = floor((o.far + 0.2 + kind.drive[1] / 2 * o.lean) * 100) / 100
                -- all of its end at the house, a hand in it at most
            elseif o.behind == 'house' and kind.drive and e.door and o.straight then e.long = floor((o.far + min(0.18, kind.drive[1] * o.lean)) * 100) / 100 end
            if way then
                e.path, e.goal = {}, way[2]
                for i, v in ipairs(way[1]) do e.path[i] = floor(v * 100 + 0.5) / 100 end
            end
            used[by], done[#done + 1] = (used[by] or 0) + 1, o
        else o.e.kind, counts[('only a yard at %d, %d'):format(o.x, o.z)] = false, 1 end
    end
    for name, n in pairs(used) do counts[name] = n end
    local words = {}
    for name, n in pairs(counts) do words[#words + 1] = n .. ' ' .. name end
    table.sort(words, function(a, b) local p, q = tonumber(a:match('%d+')), tonumber(b:match('%d+')) if p ~= q then return p > q end return a < b end)
    Own.Detail(('streets: %d ends that go nowhere: %s'):format(#list, table.concat(words, ', ')))
    return true
end
