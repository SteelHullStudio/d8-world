-- The largest buildings of the game, each once in the world on a square of a town of its own, with the street along its
-- front and the court before it; and the tall ones in the middle of the capital. What there is to choose is in
-- shared/city.lua. world/streets.lua calls this while it plans the towns, world/furniture.lua while it puts things
-- down.
local P = WorldSettings(function() end)     -- world/land.lua says what is wrong with them
if P.streets ~= 'own' then return end

local sin, cos, sqrt, abs, floor, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min, math.pi
local T, PLOT, DEEP = 150, 100, 50           -- metres of a square, of the plot of a large building, and of what lies before it
local NAMES, DX, DZ = { [0] = 'north', 'east', 'south', 'west' }, { [0] = 0, 1, 0, -1 }, { [0] = 1, 0, -1, 0 }

--- Which place something has in a list (0 for the first), or nil.
local function Place(list, what) for i = 1, #(list or {}) do if list[i] == what then return i - 1 end end end

-- ---- which square gets which building ----

--- Gives squares a large building: q.landmark = its rule, and q.shut[side] = true for ways that must go, so that one is
-- left. Each building once in the world.
function City.Choose(towns)
    local C, places = City.Rules(), {}
    if not C or not C.landmarks then return end
    for n, town in ipairs(towns) do
        local squares, at, x, z = town.type and town.squares or {}, {}, 0, 0
        for _, q in ipairs(squares) do
            q.landmark, q.shut, q.site = nil, nil, nil
            at[q.x * 65536 + q.z] = q
            x, z = x + q.x + T / 2, z + q.z + T / 2
        end
        x, z = x / max(1, #squares), z / max(1, #squares)
        local of = { n = n, town = town, at = at, squares = squares, most = floor(#squares / (C.share or 6)), has = 0, shut = {} }
        --- The square beside one, when a street goes there.
        of.Beside = function(q, d) return q[NAMES[d]] == 'street' and at[(q.x + DX[d] * T) * 65536 + q.z + DZ[d] * T] or nil end
        for _, q in ipairs(squares) do
            local ways, road = {}, false
            for d = 0, 3 do
                if q[NAMES[d]] == 'road' then road = true elseif of.Beside(q, d) then ways[#ways + 1] = d end
            end
            if not road and (#ways == 1 or #ways == 2) and q.district ~= 'downtown' and q.district ~= 'gateway' and q.district ~= 'countrytown' and of.most > 0 then
                places[#places + 1] = { of = of, q = q, ways = ways, far = sqrt((q.x + T / 2 - x) ^ 2 + (q.z + T / 2 - z) ^ 2) }
            end
        end
    end
    --- Is the town in one piece without the way from q to side d (and those that are shut already)?
    local function Whole(of, q, d)
        local skip = of.Beside(q, d)
        local seen, list, i = { [of.squares[1]] = true }, { of.squares[1] }, 1
        while list[i] do
            local a = list[i]
            for k = 0, 3 do
                local b = of.Beside(a, k)
                if b and not seen[b] and not (of.shut[a] or {})[k] and not (a == q and b == skip or a == skip and b == q) then seen[b] = true list[#list + 1] = b end
            end
            i = i + 1
        end
        return #list == #of.squares
    end
    for _, rule in ipairs(C.landmarks) do
        local best, least, close = nil, 1e9, nil
        for _, p in ipairs(Place(C.never, rule[1]) == nil and places or {}) do
            local of, q = p.of, p.q
            local kind = Place(rule.towns, of.town.type)
            if kind and not q.landmark and of.has < of.most then
                local near = 300
                for d = -1, 3 do            -- where it is itself, and what lies beside it, with a street there or not
                    local o = d < 0 and q or of.at[(q.x + DX[d] * T) * 65536 + q.z + DZ[d] * T]
                    local k = o and Place(rule.near, o.district)
                    if k then near = min(near, k * 50 + (d < 0 and 0 or 25)) end
                end
                local score = kind * 1000 + near + p.far * (rule.far and -0.15 or 0.1) + of.has * 40 + (#p.ways - 1) * 80
                if score < least then
                    local shut, good = nil, nil
                    --- Its back lies at the edge of its square: never against the middle of the town, for the wall runs
                    -- there (world/wall.lua).
                    local function Against(way)
                        local o = of.at[(q.x - DX[way] * T) * 65536 + q.z - DZ[way] * T]
                        return o and C.wall and Place(C.wall.towns, of.town.type) and Place(C.wall.districts, o.district)
                    end
                    -- the way that goes: the one to the square further out, when the town stays in one piece
                    if p.ways[2] then
                        local a, b = of.Beside(q, p.ways[1]), of.Beside(q, p.ways[2])
                        local function Far(o) return (o.x - of.town.x) ^ 2 + (o.z - of.town.z) ^ 2 end
                        local first, second = p.ways[1], p.ways[2]
                        if Far(a) < Far(b) then first, second = second, first end
                        shut = Whole(of, q, first) and not Against(second) and first or Whole(of, q, second) and not Against(first) and second or nil
                        good = shut ~= nil
                    else good = not Against(p.ways[1]) end
                    if good then best, least, close = p, score, shut end
                end
            end
        end
        if best then
            local of, q = best.of, best.q
            q.landmark, of.has = rule, of.has + 1
            if close then
                local o = of.Beside(q, close)
                for _, e in ipairs{ { q, close }, { o, (close + 2) % 4 } } do
                    of.shut[e[1]] = of.shut[e[1]] or {}
                    of.shut[e[1]][e[2]], e[1].shut = true, of.shut[e[1]]
                end
            end
        end
    end
end

-- ---- its square ----

--- A place in the square of a large building: metres to the right of the middle of the street that comes in, and metres
-- in from there.
local function At(l, aside, deep) return l.x + l.uz * aside + l.ux * deep, l.z - l.ux * aside + l.uz * deep end
City.At = At

local sites = {}                    -- the squares with a large building, for the step 'ground': kept in the file of the streets
function City.Sites(list) if list then sites = list end return sites end

--- The streets of such a square: the one that comes in, the one along the front of the building, its drives, and the
-- car parks. Add, End: as in world/streets.lua.
function City.Streets(q, a, y, Add, End)
    local C, rule = City.Rules(), q.landmark
    local l = { x = q.mx - a.ux * T / 2, z = q.mz - a.uz * T / 2, ux = a.ux, uz = a.uz, y = y, name = rule[1],
        court = rule.court or nil }
    local way = Street.Kind(C.way)
    -- its line, so that its pavement ends where the plot begins, and how far it goes to both sides
    local front, half = DEEP + way.left, 65
    local function Line(r1, s1, r2, s2)
        local x1, z1 = At(l, r1, s1)
        local x2, z2 = At(l, r2, s2)
        return { x1, z1, x1 + (x2 - x1) / 3, z1 + (z2 - z1) / 3, x1 + (x2 - x1) * 2 / 3, z1 + (z2 - z1) * 2 / 3, x2, z2 }
    end
    local along = Add(q, C.way, Line(-half, front, half, front), { yard = true }, { yard = true })
    local comes = Add(q, a.kind, Line(0, 0, 0, front), End(a), { on = along, s = half, side = 1 })
    for _, u in ipairs(rule.drives or {}) do
        local r = u - PLOT / 2
        Add(q, 'drive', Line(r, front, r, DEEP), { on = along, s = half + r, side = -1 }, {})
    end
    local park, court = Street.Kind('carpark'), C.courts[rule.court] or {}
    for _, r in ipairs(court.ways or {}) do Add(q, 'drive', Line(r, front, r, front - way.right), { on = along, s = half + r, side = 1 }, {}) end
    -- six metres and a half of green between it and the street along the front
    local deep = front - way.right - 6.5 - park.right
    for _, side in ipairs(court.parking or {}) do
        local w = side == 'left' and -1 or 1
        Add(q, 'carpark', Line(0, deep, w * 64, deep), { on = comes, s = deep, side = w },
            { yard = true, kind = (Street.Rules().ends or {}).carpark and 'carpark' or nil })
    end
    local x1, z1 = At(l, -PLOT / 2, DEEP)
    local x2, z2 = At(l, PLOT / 2, DEEP + PLOT)
    q.plots[1] = { x = min(x1, x2), z = min(z1, z2), size = PLOT, front = NAMES[a.d], name = rule[1] }
    q.count[PLOT] = 1
    for _, p in ipairs(court.parts or {}) do
        local wide, long = p[4], p[5]
        -- that is its own size: here it lies on its side
        if p.looks == 'left' or p.looks == 'right' then wide, long = long, wide end
        local ax, az = At(l, p[2], p[3])
        local bx, bz = At(l, p[2] + wide, p[3] + long)
        local turn = ({ street = 0, left = 1, building = 2, right = 3 })[p.looks or 'street']
        q.parts[#q.parts + 1] = { name = p[1], x = min(ax, bx), z = min(az, bz), up = p.up, front = NAMES[(a.d + turn) % 4] }
    end
    q.site = l
    sites[#sites + 1] = l
end

--- Its ground is taken: no other house, and no alley. each(x, z): a place where nothing may come.
function City.Taken(q, each)
    local l = q.site
    for s = 0, DEEP - 4, 6 do for r = -72, 72, 6 do each(At(l, r, max(1, s))) end end
    for s = DEEP, DEEP + PLOT, 4 do
        local edge = s == DEEP or s > DEEP + PLOT - 4
        for r = -PLOT / 2, PLOT / 2, (edge or s % 8 ~= 2) and PLOT or 10 do each(At(l, r, min(s, DEEP + PLOT))) end
        if edge then for r = -PLOT / 2, PLOT / 2, 4 do each(At(l, r, min(s, DEEP + PLOT))) end end
    end
end

-- ---- the tall ones in the middle ----

--- The buildings that want a place in the middle of this town: { name, size, near, apart }; none when it is no such town.
function City.Middle(town)
    local C = City.Rules()
    local m = C and C.middle
    if not m or not Place(m.towns, town.type) then return {} end
    local out = {}
    for _, b in ipairs(m.buildings or {}) do if Place(C.never, b[1]) == nil then out[#out + 1] = b end end
    return out, m.districts
end

--- The best place for each of them. can: { x, z, size, ... } places where a house can stand; Free(place): is it still
-- free; Put(place, name): it stands there now.
function City.Seats(town, green, wanted, can, Free, Put)
    local seats, left = {}, {}
    for _, b in ipairs(wanted) do
        local size, best, least = b.size or 60, nil, 1e9
        local x, z = town.x, town.z
        if b.near == 'green' and green then x, z = green.x, green.z end
        for _, p in ipairs(can) do
            if p.size == size then
                local cx, cz = p.x + size / 2, p.z + size / 2
                local score = sqrt((cx - x) ^ 2 + (cz - z) ^ 2) + (p.more or 0)
                for _, s in ipairs(seats) do
                    local d = sqrt((cx - s[1]) ^ 2 + (cz - s[2]) ^ 2)
                    if d < (b.apart or 0) then score = score + 400 + (b.apart - d) * 3 end
                end
                if score < least and Free(p) then best, least = p, score end
            end
        end
        if best then
            Put(best, b[1])
            seats[#seats + 1] = { best.x + size / 2, best.z + size / 2 }
        else left[#left + 1] = b[1] end
    end
    if left[1] then Own.Detail('capital: no place in its middle for ' .. table.concat(left, ', ')) end
    return #seats
end

-- ---- the step 'ground': what lies and stands before the large buildings ----

--- No wild plants and boulders on it, and the grounds of asphalt and gravel.
function City.Ground(w)
    local C = City.Rules()
    for _, l in ipairs(sites) do
        for side = -1, 1, 2 do
            local x1, z1 = At(l, side * T / 4, 0)
            local x2, z2 = At(l, side * T / 4, DEEP)
            if w.clear then w:clear{ line = { x1, l.y, z1, x2, l.y, z2 }, width = 0, beside = T / 4 } end
        end
        for _, g in ipairs(C and (C.courts[l.court] or {}).ground or {}) do
            local ax, az = At(l, (g[2] + g[4]) / 2, g[3])
            local bx, bz = At(l, (g[2] + g[4]) / 2, g[5])
            -- strips end square
            w:paint{ line = { ax, l.y, az, bx, l.y, bz }, strips = { { surface = g[1], x = 0, width = g[4] - g[2], from = 0,
                        to = g[5] - g[3] } } }
        end
    end
end

--- Everything of one block. Set(what, x, z, way): puts it there; Free(x, z, r, apart), OnStreet(x, z): is there a
-- building, another thing, a street. Gives how many.
function City.Furnish(Set, Free, OnStreet, random)
    local C, n, missed = City.Rules(), 0, 0
    for _, l in ipairs(C and sites or {}) do
        local court, heading = C.courts[l.court] or {}, math.atan2(-l.ux, -l.uz)            -- to who comes in
        local function One(what, r, s, turn, street)
            local x, z = At(l, r + 0.5, s + 0.5)            -- the middle of that metre
            if (street or not OnStreet(x, z)) and Free(x, z, 0.4, 0) and Set(what, x, z, heading + (turn or 0) * pi / 180) then n = n + 1 return true end
        end
        for _, t in ipairs(court.things or {}) do
            if (not t[5] or random() < t[5]) and not One(t[1], t[2], t[3], t[4], t.street) then missed = missed + 1 end
        end
        for _, t in ipairs(court.rows or {}) do
            local dr, ds = t[4] - t[2], t[5] - t[3]
            local long = max(abs(dr), abs(ds))
            for m = 0, long, t.every or 1 do
                if not t.share or random() < t.share then One(t[1], t[2] + floor(dr * m / max(1, long) + 0.5), t[3] + floor(ds * m / max(1, long) + 0.5), t.turn) end
            end
        end
        local beside = court.sides
        for s = DEEP + 6, beside and DEEP + PLOT - 6 or 0, beside and beside.every or 1 do for side = -1, 1, 2 do One(beside[1], side * 62, s) end end
    end
    if missed > 0 then Own.Detail(('towns: %d things before large buildings are left out, there is no room for them'):format(missed)) end
    return n
end
