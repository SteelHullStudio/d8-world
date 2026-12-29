-- What the end of the world left on the drawn roads: wrecks of the game on the shoulder and now and then in a lane,
-- tyres and boxes beside them, a lorry at an exit, a jam before the bridges of a highway, more of it near towns. Every
-- one is a block of the game (w:block): players loot it, break it and build on it, and it comes with the world, so it
-- is the same for everybody.
-- Never on a cycle path, a pavement, a crossing, a roundabout, a level crossing, a bridge or its first 30 m, at
-- roadworks, nor on the extra lane of an exit. One lane each way always stays open: only on a highway does a wreck
-- stand in a lane, the outer one. The small litter is not here but in shared/roadside.lua (props). Settings: Config.Wrecks.
local C = {
    Enabled = true,
    Wild = 650,             -- metres of open road, a side, for one wreck (on average)
    Town = 140,             -- the same near a town end
    Near = 700,             -- metres from a town end that count as near
    InLane = 0.08,          -- of the wrecks on a highway, so many stand in the outer lane instead of on the shoulder
    -- before a highway bridge over Bridge m, for who comes to it: a jam
    Jam = { Long = 90, Every = 7, Fill = 0.6, Lane = 0.2, Bridge = 100 },
    Lorry = true,           -- a lorry on the hard shoulder before every exit that leaves a highway
    Bits = 1.4,             -- tyres and boxes beside a wreck, on average
    -- degrees a wreck may stand off the road (a block turns a quarter at a time). Its near side always stays off the
    -- lanes; where it does not fit on the shoulder like that it is left out
    Askew = { highway = 20, provincial = 35, lane = 20 },
    KeepFree = 30,          -- metres past a bridge, a junction, a level crossing and the extra lane of an exit without wrecks
}
C = Own.Over('Wrecks', C, { least = { Wild = 15, Town = 15, ['Jam.Every'] = 6 },
        most = { InLane = 1, Bits = 20, ['Jam.Fill'] = 1, ['Jam.Lane'] = 1, ['Jam.Long'] = 1000 } })

-- the game's own: a helper lets the game pick one of its list when the chunk is made
local CAR, WIDE, LORRY = 'carsRandomHelper', 'cars3WideRandomHelper', 'cntSemiTruck01RandomHelper'
local BURNT = { 'carWrecksRandomHelper', 'burntSedan01' }
local BITS = { 'decoCarTireFlat', 'decoCarTireFlat02', 'decoCarTirePile', 'decoCarWheelFlat', 'decoCarWheelOffset01',
    'cntCardboardBox', 'decoCarTireSmallFlat' }

-- metres from the line of the road, for who goes along it (back: for who comes the other way, when that is another
-- number): from where a wreck may stand, off the lanes, and how far it may reach, half in the grass; the same for one in
-- the outer lane, where the inner one stays free. rail: how far where a guard rail stands
local PLACES = {
    highway = { side = { 10.1, 15.5 }, lane = { 5.8, 12.5 }, rail = 13.6 },
    -- on the left the cycle path is behind the verge
    provincial = { side = { 5.6, 10.5 }, back = { 0.6, 4.6 }, rail = 8.6 },
}

local sqrt, abs, floor, max, min, atan2, deg = math.sqrt, math.abs, math.floor, math.max, math.min, math.atan2 or math.atan, math.deg

--- What a road comes to at its first (1) or last end (2): 'town', 'lights', 'round' or nothing. A road that goes on as
-- it is in a town's own streets has no first or last there, but begins or ends says so (as in shared/signs.lua).
local function comes(r, e)
    local town = r.begins
    if e == 2 then town = r.ends end
    if town == 'town' then return 'town' end
    if e == 1 then return r.first end
    return r.last
end

--- The same numbers for everybody: from a place, not from the order things are made in.
local function Chance(x, z, salt)
    local n = floor(abs(x * 73.1 + z * 19.7 + salt * 7919.3)) % 2147483646 + 1
    for _ = 1, 3 do n = n * 48271 % 2147483647 end
    return n / 2147483647
end

local function Measure(line)
    local at, n = { 0 }, floor(#line / 3)
    for i = 2, n do at[i] = at[i - 1] + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
    return at
end
--- x, z and heading (degrees, 0 = north) of metre m, `aside` metres to the right.
local function Place(line, at, m, aside)
    local lo, hi = 2, #at                       -- the first point at or past m, by halves
    while lo < hi do local mid = floor((lo + hi) / 2) if at[mid] >= m then hi = mid else lo = mid + 1 end end
    for i = lo, #at do
        if at[i] >= m or i == #at then
            local s = at[i] - at[i - 1]
            local t = s > 0 and max(0, min(1, (m - at[i - 1]) / s)) or 0
            local dx, dz = line[i * 3 - 2] - line[i * 3 - 5], line[i * 3] - line[i * 3 - 3]
            local l = sqrt(dx * dx + dz * dz)
            if l == 0 then l = 1 end
            dx, dz = dx / l, dz / l
            return line[i * 3 - 5] + (line[i * 3 - 2] - line[i * 3 - 5]) * t + dz * aside,
                line[i * 3 - 3] + (line[i * 3] - line[i * 3 - 3]) * t - dx * aside, deg(atan2(dx, dz))
        end
    end
end
--- The metre of a road nearest to x, z, and how far it is.
local function Nearest(line, at, x, z)
    local best, where = 1e18, 0
    for i = 2, #at do
        local ax, az = line[i * 3 - 5], line[i * 3 - 3]
        local dx, dz = line[i * 3 - 2] - ax, line[i * 3] - az
        local l = dx * dx + dz * dz
        local t = l > 0 and max(0, min(1, ((x - ax) * dx + (z - az) * dz) / l)) or 0
        local d = (ax + dx * t - x) ^ 2 + (az + dz * t - z) ^ 2
        if d < best then best, where = d, at[i - 1] + sqrt(l) * t end
    end
    return where, sqrt(best)
end

--- Every wreck of the world, without w: { name, x, z, yaw }; also for a test.
function WreckPlan(file, crossings, busy)
    local out, lane = {}, file.lane or 150
    if not C.Enabled then return out end
    for index, r in ipairs(file.roads or {}) do
        local spot = PLACES[r.kind]
        if spot and #r.line >= 6 then
            local line, at = r.line, Measure(r.line)
            local total = at[#at]
            local holes = {}                                -- { from, to, side or nil = both }
            local function hole(a, b, side) holes[#holes + 1] = { a - C.KeepFree, b + C.KeepFree, side } end
            for _, b in ipairs(r.bridges or {}) do hole(b.from, b.to) end
            for e = 1, 2 do
                local what = comes(r, e)
                if what == 'round' or what == 'lights' then if e == 1 then hole(0, 40) else hole(total - 40, total) end end
                -- where it narrows into the streets
                if what == 'town' then if e == 1 then hole(0, 60) else hole(total - 60, total) end end
            end
            for _, o in ipairs(r.works or {}) do hole(o.from, o.to) end          -- roadworks: a lane is shut there already
            for _, e in ipairs(r.exits or {}) do hole(min(e.at, e.at + e.way * lane), max(e.at, e.at + e.way * lane), e.side) end
            local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9          -- the box round the road: crossings outside it are not looked at
            for i = 1, #line, 3 do x0, x1, z0, z1 = min(x0, line[i]), max(x1, line[i]), min(z0, line[i + 2]), max(z1, line[i + 2]) end
            for _, c in ipairs(crossings or {}) do
                local q = type(c) == 'table' and c.road
                if type(q) == 'table' and #q >= 3 and q[1] > x0 - 30 and q[1] < x1 + 30 and q[3] > z0 - 30 and q[3] < z1 + 30 then
                    local m, d = Nearest(line, at, q[1], q[3])
                    if d < 30 then hole(m - 15, m + 15) end
                end
            end
            local function free(m, side)
                if m < 5 or m > total - 5 then return false end
                for _, h in ipairs(holes) do if m > h[1] and m < h[2] and (not h[3] or h[3] == side) then return false end end
                return true
            end
            local function near(m)
                return (comes(r, 1) == 'town' and m < C.Near) or (comes(r, 2) == 'town' and m > total - C.Near)
            end
            --- Is there a guard rail beside metre m at that side?
            local function railed(m, side)
                for _, t in ipairs(r.rails or {}) do if t.x * side > 0 and m > t.from - 6 and m < t.to + 6 then return true end end
                return false
            end
            --- A wreck with its near side `from` metres from the line, or as little more as whole metres give, and its far
            -- side at most `to`: turned or not, and with its middle where its model has it (shared/sizes.lua).
            local function put(name, m, place, way, askew, bits)
                local _, _, h = Place(line, at, m, 0)
                local yaw = h + (way < 0 and 180 or 0)
                local q = floor(yaw / 90 + 0.5) * 90
                if abs(((yaw - q) + 180) % 360 - 180) > askew then return false end
                local c, s = math.cos(math.rad(h)), math.sin(math.rad(h))
                local a1, a2 = Sizes.Across(name, q, math.rad(h))
                local near, wide = way > 0 and a1 or -a2, a2 - a1
                local to = railed(m, way) and spot.rail or place[2]
                for k = 0, 3 do
                    local aside = place[1] - near + 0.1 + k * 0.4
                    local x, z = Place(line, at, m, aside * way)
                    local mx, mz = Place(line, at, m, 0)
                    local first = ((floor(x) + 0.5 - mx) * c - (floor(z) + 0.5 - mz) * s) * way + near
                    if first >= place[1] and first + wide <= to then
                        if busy and busy(x, z) then return false end
                        out[#out + 1] = { name = name, x = floor(x), z = floor(z), yaw = q % 360 }
                        for k = 1, bits or 0 do       -- tyres and boxes beside it, outward, a little askew
                            local bx, bz = Place(line, at, m + (Chance(x, z, 20 + k) - 0.5) * 8,
                                way * min(place[2] - 0.5, first + wide / 2 + 1.6 + Chance(x, z, 30 + k) * 1.5))
                            out[#out + 1] = { name = BITS[1 + floor(Chance(x, z, 40 + k) * #BITS)], x = floor(bx), z = floor(bz),
                                yaw = floor(Chance(x, z, 50 + k) * 8) * 45 }
                        end
                        return true
                    end
                end
                return false
            end
            for way = 1, -1, -2 do
                local side = way                                -- the side of the road this traffic drives on
                local shoulder = way < 0 and spot.back or spot.side
                local askew = C.Askew[r.kind] or 15
                -- the open road and near towns: a wreck now and then
                local m = 40
                while m < total - 40 do
                    local step = near(m) and C.Town or C.Wild
                    m = m + step * (0.4 + 1.2 * Chance(index * 13.7 + way, m, 1))
                    if free(m, side) then
                        local x, z = Place(line, at, m, 0)
                        local lanes = spot.lane and Chance(x, z, 2) < C.InLane
                        local name = Chance(x, z, 3) < 0.25 and BURNT[1 + floor(Chance(x, z, 4) * #BURNT)] or CAR
                        local bits = floor(C.Bits * 2 * Chance(x, z, 5) + 0.5)
                        -- one of the large ones that finds no room there leaves it to a small one
                        for _, n in ipairs{ name, BURNT[1 + floor(Chance(x, z, 12) * #BURNT)] } do
                            if put(n, m + (Chance(x, z, 6) - 0.5) * 6, lanes and spot.lane or shoulder, way, lanes and C.Askew.lane
                                or askew, lanes and 0 or bits) then break end
                        end
                    end
                end
                -- a jam before every bridge of a highway
                if r.kind == 'highway' then
                    for _, b in ipairs(r.bridges or {}) do
                        if b.to - b.from >= C.Jam.Bridge then
                            local stop = way > 0 and b.from - C.KeepFree - 1 or b.to + C.KeepFree + 1
                            for k = 0, floor(C.Jam.Long / C.Jam.Every) do
                                local mm = stop - way * k * C.Jam.Every
                                local x, z = Place(line, at, mm, 0)
                                mm = mm - way * Chance(x, z, 9) * 2         -- a little further from the bridge, never nearer
                                if Chance(x, z, 7) < C.Jam.Fill and free(mm, side) then
                                    local l = Chance(x, z, 10) < C.Jam.Lane
                                    for _, n in ipairs{ Chance(x, z, 8) < 0.5 and WIDE or CAR, BURNT[1 + floor(Chance(x, z, 12) * #BURNT)] } do
                                        if put(n, mm, l and spot.lane or shoulder, way, l and C.Askew.lane or askew,
                                            not l and Chance(x, z, 11) < 0.3 and 1 or 0) then break end
                                    end
                                end
                            end
                        end
                    end
                    -- a lorry before an exit that leaves, on the hard shoulder before its extra lane
                    if C.Lorry then
                        for _, e in ipairs(r.exits or {}) do
                            -- on the hard shoulder before the extra lane: the slip road stays free
                            if e.off and e.side == side then put(LORRY, e.at + e.way * (lane + 45), shoulder, way, 12, 2) end
                        end
                    end
                end
            end
        end
    end
    return out
end

AddWorldStep('ground', function(w)
    if not C.Enabled or not w.block or not w.load then return end
    local file = w:load('roads')
    if type(file) ~= 'table' or not file.roads then return end
    local ok, rc = pcall(w.load, w, 'railcrossings')
    local crossings = ok and type(rc) == 'table' and rc.crossings or {}
    for _, o in ipairs(Roadworks and Roadworks.roads or {}) do
        local r = file.roads[o.road]
        r.works = r.works or {}
        r.works[#r.works + 1] = o
    end
    -- buildings by squares of 16 metres: nothing on a plot
    local busy = {}
    for _, b in ipairs(w.buildings and w:buildings() or {}) do
        for cx = floor(b.x / 16), floor((b.x + b.width) / 16) do for cz = floor(b.z / 16), floor((b.z + b.depth) / 16) do
            local k = cx * 65536 + cz
            busy[k] = busy[k] or {}
            local t = busy[k]
            t[#t + 1] = { b.x - 3, b.z - 3, b.x + b.width + 3, b.z + b.depth + 3 }
        end end
    end
    local function taken(x, z)
        for _, q in ipairs(busy[floor(x / 16) * 65536 + floor(z / 16)] or {}) do
            if x > q[1] and x < q[3] and z > q[2] and z < q[4] then return true end end
        return false
    end
    local plan, put, kinds = WreckPlan(file, crossings, taken), 0, {}
    for _, b in ipairs(plan) do
        local good = pcall(w.block, w, { name = b.name, x = b.x, z = b.z, yaw = b.yaw })
        if good then put = put + 1 kinds[b.name] = (kinds[b.name] or 0) + 1 end
    end
    local cars = (kinds[CAR] or 0) + (kinds[WIDE] or 0) + (kinds[LORRY] or 0)
    for _, n in ipairs(BURNT) do cars = cars + (kinds[n] or 0) end
    print(('roads: %d wrecks and lorries along them'):format(cars))
    Own.Detail(('roads: %d tyres and boxes beside the wrecks'):format(put - cars))
end)
