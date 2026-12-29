-- luajit tests/roads_test.lua <folder of d8-world> [<roads.lua> <railcrossings.lua> [<blocks.lua>]]: what server/roads.lua lays along drawn roads. Without files on
-- a few roads of a stand-in world, else on those of a world (its day8_roads.json, day8_railcrossings.json and day8_placedblocks.json as Lua tables).
local root = arg[1] or 'resources/d8-world'
local sin, cos, rad, sqrt, floor, abs, min, max, pi = math.sin, math.cos, math.rad, math.sqrt, math.floor, math.abs, math.min, math.max, math.pi
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end

-- ---- a world ----

local function Straight(x0, z0, x1, z1, y)
    local l, n = {}, math.ceil(sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 4)
    for i = 0, n do local t = i / n l[#l + 1] = x0 + (x1 - x0) * t l[#l + 1] = y or 40 l[#l + 1] = z0 + (z1 - z0) * t end
    return l
end
local function Circle(x, z, r) local l, n = {}, math.ceil(2 * pi * r / 2) for i = 0, n do local a = -2 * pi * i / n l[#l + 1] = x + sin(a) * r l[#l + 1] = 40 l[#l + 1] = z + cos(a) * r end return l end
-- a roundabout at 0, 0 with a main road from the east, a provincial road from a town in the west and two slip roads; traffic lights at 2000, 0 the same way
local file, crossings, blocks = { version = 2, leave = 290, lane = 150, taper = 40, roads = {
    { kind = 'main', line = Straight(197, 0, 21.6, 0), bridge = 'first', finish = 'round' },
    { kind = 'ring', line = Circle(0, 0, 18), closed = true }, { kind = 'cycle', line = Circle(0, 0, 30), closed = true },
    { kind = 'slip', line = Straight(60, 260, 0, 21.6), finish = 'round', off = true }, { kind = 'slip', line = Straight(0, -21.6, 60, -260), off = false },
    { kind = 'provincial', line = Straight(-1500, 2.5, -21.6, 2.5), begins = 'town', last = 'round', bridges = {}, rails = {} },
    { kind = 'main', line = Straight(2180, 0, 2004.6, 0), bridge = 'first', finish = 'lights' }, { kind = 'patch', line = { 2004, 40, 0, 1996, 40, 0 }, arms = 4 },
    { kind = 'provincial', line = Straight(1000, 602.5, 1995.4, 2.5), begins = 'town', last = 'lights', bridges = {}, rails = {} },
    { kind = 'village', line = Straight(-1500, 1000, -700, 1000), begins = 'town', ends = 'town', bridges = {}, rails = {} },
    { kind = 'highway', line = Straight(200, -2000, 200, 2000), exits = { { at = 1710, side = -1, way = -1, off = false, clear = 60 }, { at = 2290, side = -1, way = 1, off = true, clear = 60 } }, bridges = {}, rails = {} },
} }, { crossings = { { road = { -800, 40, 2.5, -778, 40, 2.5 } } } }, nil
local real = arg[2] ~= nil
if real then file, crossings, blocks = dofile(arg[2]), arg[3] and dofile(arg[3]) or {}, arg[4] and dofile(arg[4]) or nil end

-- ---- the game, as far as the scripts ask for it ----

local lines
function GetWorldFile(name) if name == 'roads' then return file elseif name == 'railcrossings' then return crossings end end
function GetGameTimer() return os.clock() * 1000 end
function Wait() end
function GetPlayers() return {} end
function GetGameSurfaces() return { { name = 'Concrete_blue' }, { name = 'Concrete_green' }, { name = 'Concrete_white' }, { name = 'Concrete_red' }, { name = 'Rust_black' }, { name = 'Concrete_yellow' } } end
function PlaceTrackLine(places, o) lines[#lines + 1] = { places = places, build = o.build or {}, props = o.props or {} } return { true } end
function CreateThread(f) f() end
local said, tell = nil, print
local function Lay(config)
    Config, lines, Signs, Roadside, Street, StreetRules = config, {}, nil, nil, nil, nil
    print = function(s) said = tostring(s) end
    for _, f in ipairs{ 'shared/own.lua', 'shared/pause.lua', 'shared/roadside.lua', 'shared/signs.lua', 'shared/streets.lua', 'server/roads.lua' } do dofile(root .. '/' .. f) end
    print = tell
    return lines
end

-- ---- where everything lies ----

--- Every stretch of a line between two of its places: each(x, z, dx, dz, at, long).
local function Stretches(p, each)
    local at = 0
    for i = 1, #p - 7, 4 do
        local dx, dy, dz = p[i + 4] - p[i], p[i + 5] - p[i + 1], p[i + 6] - p[i + 2]
        local flat, long = sqrt(dx * dx + dz * dz), sqrt(dx * dx + dy * dy + dz * dz)
        if long > 0 then each(p[i], p[i + 1], p[i + 2], dx / flat, dz / flat, at, long, dy) at = at + long end
    end
end
local LAMP = 'lightStreetLamp01'
local function Lamps(lines)
    local out = {}
    for n, l in ipairs(lines) do for _, t in ipairs(l.props) do if (t.model or ''):find(LAMP, 1, true) then
        for m = t.from, t.to + 0.001, t.every do
            Stretches(l.places, function(x, y, z, dx, dz, at, long, dy)
                if m >= at and m < at + long then
                    local a, h = (m - at) / long, rad(t.yaw)
                    local px, pz = x + dx * (m - at) + dz * t.x, z + dz * (m - at) - dx * t.x
                    -- the arm reaches to its left: the light hangs 3.75 m that way
                    local side = -cos(h)
                    out[#out + 1] = { x = px, z = pz, y = y + dy * a, up = t.up, lx = px + dz * 3.75 * side, lz = pz - dx * 3.75 * side, lit = t.lit, line = n, row = t }
                end
            end)
        end
    end end end
    return out
end
--- What of the road lies on top at a place: a lane, a cycle path, or something else (nil). any: whether one lies there at all, under something or not.
local HARD = { asphalt = 'lane', red = 'cycle' }
local function At(lines, x, z, near, any)
    local best, what = -1e9, nil
    for _, l in ipairs(lines) do
        local p = l.places
        Stretches(p, function(ax, y, az, dx, dz, at, long)
            if abs(ax - x) < long + 20 and abs(az - z) < long + 20 then
                local m, aside = (x - ax) * dx + (z - az) * dz, (x - ax) * dz - (z - az) * dx
                if m > -near and m < long + near then
                    for _, b in ipairs(l.build) do if not b.every and at + m > b.from - near and at + m < b.to + near then
                        local u = max(0, min(1, (at + m - b.from) / max(0.01, b.to - b.from)))
                        local mid, w = b.x or 0, b.width
                        mid, w = mid + ((b.x2 or mid) - mid) * u, w + ((b.width2 or w) - w) * u
                        if abs(aside - mid) < w / 2 + near and b.top > best and b.material ~= 'white' and (not any or HARD[b.material]) then best, what = b.top, HARD[b.material] end
                    end end
                end
            end
        end)
    end
    return what
end
local function Kinds() local n = {} for _, r in ipairs(file.roads) do n[r.kind] = (n[r.kind] or 0) + 1 end return n end

-- ---- lamps ----

local all = Lamps(Lay({}))
local on, dark, where = 0, 0, nil
for _, l in ipairs(all) do
    if At(lines, l.x, l.z, 0.15) then on = on + 1 where = where or ('%.0f, %.0f'):format(l.x, l.z) end
    if not At(lines, l.lx, l.lz, 1.2, true) then dark = dark + 1 where = where or ('%.0f, %.0f'):format(l.lx, l.lz) end
end
check(#all > 0 and on == 0, ('%d lamps, %d with their pole on a lane or a cycle path%s'):format(#all, on, on > 0 and ', the first at ' .. where or ''))
check(dark == 0, ('every lamp hangs over a lane or within a metre of one (%d do not%s)'):format(dark, dark > 0 and ', the first at ' .. where or ''))
local lit = true for _, l in ipairs(all) do lit = lit and l.lit == 'night' end
check(lit, 'all of them burn at night only')
local near, least = 0, 1e9
for i = 1, #all do for k = i + 1, #all do local d = sqrt((all[i].x - all[k].x) ^ 2 + (all[i].z - all[k].z) ^ 2) if d > 0.01 then least = min(least, d) if d < 9 then near = near + 1 end end end end
check(near == 0, ('no two of them stand within 9 m of each other (the nearest %.1f m)'):format(least))
local function Around(x, z, r) local n = 0 for _, l in ipairs(all) do if (l.x - x) ^ 2 + (l.z - z) ^ 2 < r * r then n = n + 1 end end return n end
for _, r in ipairs(file.roads) do
    local l = r.line
    if r.kind == 'ring' then
        local x, z = (l[1] + l[floor(#l / 6) * 3 + 1]) / 2, (l[3] + l[floor(#l / 6) * 3 + 3]) / 2
        check(Around(x, z, 26) == 4, ('roundabout at %.0f, %.0f: %d lamps round it, %d within 45 m'):format(x, z, Around(x, z, 26), Around(x, z, 45)))
    elseif r.kind == 'patch' then
        local x, z = (l[1] + l[#l - 2]) / 2, (l[3] + l[#l]) / 2
        check(Around(x, z, 12) == 2, ('traffic lights at %.0f, %.0f: %d lamps on the corners, %d within 30 m'):format(x, z, Around(x, z, 12), Around(x, z, 30)))
    elseif r.kind == 'provincial' then
        for e = 1, 2 do
            local town = r.begins
            if e == 2 then town = r.ends end
            local x, z = e == 1 and l[1] or l[#l - 2], e == 1 and l[3] or l[#l]
            local rail = 0          -- a level crossing takes the place of one of them
            for _, c in ipairs(crossings.crossings or {}) do local q = c.road if q and ((q[1] + q[#q - 2]) / 2 - x) ^ 2 + ((q[3] + q[#q]) / 2 - z) ^ 2 < 84 ^ 2 then rail = 1 end end
            if town == 'town' then check(Around(x, z, 84) >= 3 - rail and Around(x, z, 11) >= 1, ('way into the town at %.0f, %.0f: %d lamps in the last 84 m'):format(x, z, Around(x, z, 84))) end
        end
    end
end
for _, c in ipairs(crossings.crossings or {}) do
    local q = c.road
    if q then
        local x, z, one = (q[1] + q[#q - 2]) / 2, (q[3] + q[#q]) / 2, false
        for _, r in ipairs(file.roads) do if r.kind == 'provincial' then for i = 1, #r.line, 3 do if (r.line[i] - x) ^ 2 + (r.line[i + 2] - z) ^ 2 < 100 then one = true end end end end
        local far = sqrt((q[1] - x) ^ 2 + (q[3] - z) ^ 2) + 8          -- the railway lays the road itself so far to both sides
        -- one at each side; where a lamp before a town stands near enough that is the one
        if one then check(Around(x, z, far) >= 1 and Around(x, z, far) <= 2 and Around(x, z, far + 22) >= 2, ('level crossing at %.0f, %.0f: %d lamps within %.0f m'):format(x, z, Around(x, z, far), far)) end
    end
end
-- the blocks of the world: wrecks beside the road, and what stands along the streets
if blocks then
    local cells, hit, spot = {}, 0, nil
    for _, b in ipairs(blocks) do local k = floor(b[1] / 8) * 65536 + floor(b[2] / 8) cells[k] = cells[k] or {} cells[k][#cells[k] + 1] = b end
    for _, l in ipairs(all) do
        local bad
        for cx = floor(l.x / 8) - 1, floor(l.x / 8) + 1 do for cz = floor(l.z / 8) - 1, floor(l.z / 8) + 1 do for _, b in ipairs(cells[cx * 65536 + cz] or {}) do
            local r = b[3]:find('^cnt') and not b[3]:find('Street') and 2.6 or 0.8
            if abs(b[1] + 0.5 - l.x) < r and abs(b[2] + 0.5 - l.z) < r then bad = b[3] end
        end end end
        if bad then hit = hit + 1 spot = (spot and spot .. '; ' or '') .. ('%.0f, %.0f in %s'):format(l.x, l.z, bad) end
    end
    check(hit == 0, ('%d lamps stand in a wreck or another block%s'):format(hit, spot and ': ' .. spot:sub(1, 300) or ''))
end
local boxes, rows = 0, 0
for _, l in ipairs(lines) do boxes, rows = boxes + #l.build, rows + #l.props end
local count = #lines
check(#Lamps(Lay({ Lamps = false })) == 0, 'Lamps = false: none')
local boxes0, rows0 = 0, 0
for _, l in ipairs(lines) do boxes0, rows0 = boxes0 + #l.build, rows0 + #l.props end
print(('     the lamps cost %d lines, %d boxes and %d rows of things'):format(count - #lines, boxes - boxes0, rows - rows0))
if not real then
    local few = Lamps(Lay({ Lamps = { Gate = 1, Arms = 0, Ring = 0, Corners = false, Rails = false, Village = 0, Exits = 0 } }))
    check(#few == 2, 'every place has a setting of its own: with only one at a gate there are ' .. #few .. ' at two gates')
end

print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
