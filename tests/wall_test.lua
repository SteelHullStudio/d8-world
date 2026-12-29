-- luajit tests/wall_test.lua resources/d8-world: the wall round the middle of the capital (shared/city.lua: wall, world/wall.lua), in made-up cities with a middle of all kinds of
-- shapes. No two of its blocks want the same metre (the game leaves one of them out then, and there is a hole); nobody gets in but through a gate or one of the hidden ways, and
-- through each of those one does get in; a truck fits through every gate; every square of the town can still be reached; nothing of it stands in a building; what it costs; and all of
-- it can be taken out or changed.
local root = arg[1] or 'resources/d8-world'
local abs, floor, ceil, max, min, sqrt, pi = math.abs, math.floor, math.ceil, math.max, math.min, math.sqrt, math.pi
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
local HERE = arg[0]:match('^(.*)/[^/]*$') or 'tests'
local Town, Make = dofile(HERE .. '/towns.lua')(root)
local T = 150
local function Again(city) Config.City = city for _, f in ipairs{ 'shared/city', 'world/city', 'world/wall' } do dofile(root .. '/' .. f .. '.lua') end end
local said = {}
local function Quiet(f, ...)
    local p = print
    said = {}
    print = function(s) said[#said + 1] = tostring(s) end
    local good, r = pcall(f, ...)
    print = p
    if not good then error(r, 0) end
    return r
end

--- A city with a middle of these squares: { column, row } each.
local function Capital(columns, rows, roads, middle, seed)
    local w = Town('citybig', columns, rows, roads, seed)
    local x0, z0 = 1e9, 1e9
    for _, q in ipairs(w.town.squares) do x0, z0 = min(x0, q.x), min(z0, q.z) end
    for _, q in ipairs(w.town.squares) do
        if q.district == 'downtown' then q.district = 'commercial' end
        for _, m in ipairs(middle) do if q.x == x0 + m[1] * T and q.z == z0 + m[2] * T then q.district = 'downtown' end end
    end
    return w
end
local function Rows(text)       -- a map of the middle: # is one of its squares; the first line is the north
    local list, rows = {}, {}
    for line in text:gmatch('[^ ]+') do rows[#rows + 1] = line end
    for r, line in ipairs(rows) do for c = 1, #line do if line:sub(c, c) == '#' then list[#list + 1] = { c - 1, #rows - r } end end end
    return list, #rows[1], #rows
end

local L = dofile(HERE .. '/wall_look.lua')(HERE)
local Metres, all = L.Metres, L.all
local function Look(name, world, older)
    local out = Quiet(Make, world, older)
    return L.Look(name, out, world.town.squares, said)
end

Again(nil)
local TOWNS = {
    { 'three by three', '........ ........ ..###... ..###... ..###... ........ ........', { { 'provincial', 'south', 3 }, { 'provincial', 'east', 3 } } },
    { 'two by two', '....... ....... ..##... ..##... ....... .......', { { 'provincial', 'west', 3 }, { 'provincial', 'north', 3 } } },
    { 'a corner', '........ ........ ...##... ..####.. ..####.. ........ ........', { { 'provincial', 'south', 3 }, { 'provincial', 'east', 3 } } },
    { 'a cross', '......... ......... ...##.... ..#####.. ..#####.. ....##... ......... .........', { { 'provincial', 'south', 4 }, { 'provincial', 'west', 4 }, { 'provincial', 'north', 3 } } },
    { 'a hole', '......... ......... ..####... ..#..#... ..####... ......... .........', { { 'provincial', 'south', 4 }, { 'provincial', 'east', 3 } } },
    { 'at the edge', '....... ....... ..###.. ..###.. ..###..', { { 'provincial', 'south', 3 }, { 'provincial', 'north', 3 } } },
    { 'two lots', '......... ......... ..###..#. ..###..#. ......... .........', { { 'provincial', 'south', 3 } } },
}
local first
for n, t in ipairs(TOWNS) do for seed = 1, 3 do
    local middle, columns, rows = Rows(t[2])
    local out = Look(t[1], Capital(columns, rows, t[3], middle, seed * 97 + n))
    first = first or out
    check(out.files.streets.walls ~= nil, t[1] .. ' ' .. seed .. ': a wall')
end end
local bad, told, list = L.Bad(), {}, {}
for _, why in ipairs(bad) do if not told[why] then told[why] = true list[#list + 1] = why end end
check(#bad == 0, ('%d cities: no two blocks in one metre, no way in but the gates and the hidden ones, a truck through every gate, every square within reach'):format(#TOWNS * 3)
    .. (bad[1] and (', but %d times not: '):format(#bad) .. table.concat(list, '; ', 1, min(#list, tonumber(os.getenv('MORE') or 6))) or ''))
check(all.gate >= #TOWNS * 3 * 3 and all.doors > 5 and all.hole > 5 and all.bus > 5 and all.tall > 5, ('%d gates, %d streets shut (%d with doors, %d with a hole, %d with a bus, %d with a tall row)'):format(all.gate, all.shut, all.doors, all.hole, all.bus, all.tall))
check(all.look > 60 and all.scaffold > 5 and all.inside > 5, ('%d places to look out from (%d up from inside, %d from outside, %d by a scaffold)'):format(all.look, all.inside, all.outside, all.scaffold))
check(all.posts >= all.gate * 0.7, ('%d parts of the game with it, a post before %d of %d gates'):format(all.parts, all.posts, all.gate))
check(all.blocks / all.long < 4 and all.most < 12000, ('%.1f km of wall, %.1f blocks a metre, %d at most for one city'):format(all.long / 1000, all.blocks / all.long, all.most))

-- what is behind it is harder (server/danger.lua): a danger zone over the squares it goes round, no other ones, with what the settings say
local function Danger(out, city, older, biome)
    Again(city)
    local zones = {}
    GetBiomeAt = function(x, z) return biome or 'pine_forest' end
    GetWorldFile = function(name) return out.files[name] end
    AddDangerZone = not older and function(name, parts, options)
        if options.many and options.many > 10 then error('AddDangerZone: many is a number from 0 to 10', 0) end
        zones[#zones + 1] = { name = name, parts = parts, options = options }
        return true
    end or nil
    Quiet(function() dofile(root .. '/server/danger.lua') end)
    Again(nil)
    return zones, said
end
do
    local zones = Danger(first)
    local z, at, wrong = zones[1], {}, 0
    for _, p in ipairs(z and z.parts or {}) do
        at[p.min.x .. ',' .. p.min.z] = true
        if p.type ~= 'box' or p.max.x - p.min.x ~= T or p.max.z - p.min.z ~= T then wrong = wrong + 1 end
    end
    local s = first.files.streets.walls[1].squares
    for i = 1, #s, 2 do if not at[s[i] .. ',' .. s[i + 1]] then wrong = wrong + 1 end end
    local o = z and z.options or {}
    check(#zones == 1 and wrong == 0 and #z.parts == #s / 2 and #s >= 8, ('one danger zone over the %d squares behind the wall'):format(#s / 2))
    check(o.stage == 40 and o.many == 2 and o.run == true and o.most == 60 and o.group == 'ZombiesDowntown', 'with what shared/city.lua says')
    o = (Danger(first, { danger = { many = 0, run = false, group = false } })[1] or { options = {} }).options
    check(o.stage == 40 and o.many == 0 and o.run == nil and o.group == nil and o.most == 60, 'and with what an owner lays over it')
    local function Group(city, biome) return ((Danger(first, city, false, biome)[1] or {}).options or {}).group end
    check(Group(nil, 'wasteland') == nil and Group({ danger = { group = 'Mine' } }, 'wasteland') == 'Mine' and Group({ danger = { group = { wasteland = 'Worse' } } }, 'wasteland') == 'Worse'
        and Group({ danger = { group = { wasteland = 'Worse' } } }, 'pine_forest') == 'ZombiesDowntown', 'which dead walk there goes by the biome: in the wasteland they are worse than that already')
    local none, quiet = Danger(first, { danger = false })
    check(#none == 0 and #quiet == 0 and #Danger(first, false) == 0, 'none with danger = false or without anything of the city')
    none, quiet = Danger({ files = { streets = { walls = {} } } })
    check(#none == 0 and #quiet == 0 and #Danger({ files = {} }) == 0, 'and none in a world without a wall')
    none, quiet = Danger(first, { danger = { many = 11 } })
    check(#none == 1 and none[1].options.many == 2 and #quiet > 1 and quiet[1]:find('City.danger.many must be a number up to 10', 1, true), 'a wrong number: one line that says which, and it stays what it was')
end

-- how it looks from afar (server/wall.lua): a box in every container, just inside its walls, and none with a Day8Core that cannot leave it out close by
local function Afar(out, old)
    local made, threads = {}, {}
    GetWorldFile = function(name) return out.files[name] end
    CreateThread = function(f) threads[#threads + 1] = f end
    Wait, GetPlayers, GetGameTimer = function() end, function() return {} end, function() return os.clock() * 1000 end
    GetGameSurfaces = function() return { { name = 'Corrugated_metal' }, { name = 'Blue_metal_roof' }, { name = 'Orange_metal_roof' }, { name = 'Green_metal_roof' }, { name = 'metal_roof' } } end
    PlaceTrackLine = function(places, o)
        if o.near and o.near < 0 and not old then error('PlaceTrackLine: near is from 0 to 1200') end
        if #places < 8 then return nil, 'a line needs two places' end
        made[#made + 1] = { places = places, o = o }
        return #made
    end
    dofile(root .. '/shared/pause.lua')
    Quiet(function() dofile(root .. '/server/wall.lua') for _, f in ipairs(threads) do f() end end)
    return made
end
local far, boxes, wrong, metres = Afar(first), 0, 0, {}
local w0 = first.files.wall
for _, b in ipairs(first.blocks) do if b.y and b.name:find('^shippingContainer') and not b.turn then Metres(b, function(x, z, high) for h = b.y - w0.y, b.y - w0.y + high - 1 do metres[x * 16777216 + z * 256 + h] = true end end) end end
for n, l in ipairs(far) do
    local p, s = l.places, w0.lines[n]
    local dx, dz = (p[5] - p[1]) / s.long, (p[7] - p[3]) / s.long
    local yaw = math.atan2(dx, dz)
    if abs((p[4] - yaw * 180 / pi + 180) % 360 - 180) > 0.01 then wrong = wrong + 1 end
    for _, b in ipairs(l.o.build) do
        boxes = boxes + 1
        if b.material ~= 'metal_roof' then
            -- a metre outside of each of its long faces, in the middle of its height, something of the wall stands there, or in the metre just inside it (one that is turned round)
            for i = b.from + 1.4, b.to - 1.4, 3 do for side = -1, 1, 2 do
                local got = false
                for _, out in ipairs{ 0.5, -0.4 } do
                    local a = b.x + side * (b.width / 2 + out)
                    local x, z = p[1] + dx * i + math.cos(yaw) * a, p[3] + dz * i - math.sin(yaw) * a
                    got = got or metres[floor(x) * 16777216 + floor(z) * 256 + floor(b.top - 1.5)]
                end
                if not got then wrong = wrong + 1 end
            end end
        end
    end
    if l.o.near ~= 30 or l.o.range ~= 1200 or l.o.track ~= false then wrong = wrong + 1 end
end
-- the last three metres at a corner have no back of their own: the next side stands against them
local corners = 0
for _, s in ipairs(first.files.streets.walls[1].sides) do if s.turn == 'out' then corners = corners + 2 end end
check(#far == #w0.lines and boxes > 100 and wrong <= corners, ('from afar: %d lines with %d boxes, each of them inside its container (%d of %d ends at a corner)'):format(#far, boxes, wrong, corners))
check(#Afar(first, true) == 0, 'an older Day8Core shows nothing from afar')

-- a railway right through it: an opening of its own at both sides, wide enough for a train, with nothing in it; and one that runs beside a gate opens that one further
local function Rail(at)
    local middle, columns, rows = Rows(TOWNS[1][2])
    local world = Capital(columns, rows, TOWNS[1][3], middle, 98)
    local x0, z0 = 1e9, 1e9
    for _, q in ipairs(world.town.squares) do if q.district == 'downtown' then x0, z0 = min(x0, q.x), min(z0, q.z) end end
    local places = {}
    for i = -20, 65 do places[#places + 1] = x0 - 60 + (i + 20) * 0.5 + at places[#places + 1] = 0 places[#places + 1] = z0 + i * 10 places[#places + 1] = 3 end
    world.rails = { lines = { { places = places } } }
    local out = Quiet(Make, world)
    local touched, holes = 0, 0
    local taken = {}
    for _, b in ipairs(out.blocks) do if b.y then Metres(b, function(x, z, high) for h = b.y - Wall.All()[1].y, b.y - Wall.All()[1].y + high - 1 do taken[x * 16777216 + z * 256 + h] = b.name end end) end end
    local text = {}
    for i = -20, 64 do for f = 0, 0.95, 0.05 do
        local x, z = x0 - 60 + (i + f + 20) * 0.5 + at, z0 + (i + f) * 10
        for a = -1.7, 1.7, 0.4 do for h = 0, 4 do
            local n = taken[floor(x + a) * 16777216 + floor(z) * 256 + h]
            if n then touched = touched + 1 text[n] = true end
        end end
    end end
    for _, line in ipairs(said) do if line:find('no room') then touched = touched + 1 text[line] = true end end
    local names = {}
    for n in pairs(text) do names[#names + 1] = n end
    return touched, table.concat(names, ', '), out
end
local touched, what = 0, ''
for at = 60, 460, 25 do local n, t = Rail(at) if n > 0 then touched, what = touched + n, what .. (' at %d: %s;'):format(at, t) end end
check(touched == 0, 'a railway through it, at 17 places: a train never touches the wall' .. (touched > 0 and ', but ' .. what:sub(1, 600) or ''))

-- the same city twice, with none, with other settings, with a block that the game does not have, and out of the file of a world
local function One() local middle, columns, rows = Rows(TOWNS[3][2]) return Capital(columns, rows, TOWNS[3][3], middle, 12) end
local a, b = Quiet(Make, One()), Quiet(Make, One())
local same = #a.blocks == #b.blocks and #a.plots == #b.plots
for i, p in ipairs(a.blocks) do local o = b.blocks[i] if not o or o.x ~= p.x or o.z ~= p.z or o.name ~= p.name or o.y ~= p.y or o.yaw ~= p.yaw then same = false end end
check(same, 'the same seed gives the same wall')
Again{ wall = false }
local none = Quiet(Make, One())
local n = 0
for _, p in ipairs(none.blocks) do if p.y then n = n + 1 end end
check(n == 0 and not none.files.streets.walls and not none.files.wall, 'wall = false: none')
all.look, all.doors, all.hole = 0, 0, 0
Again{ wall = { gates = 1, holes = 0, lookouts = 0, high = 0, gap = 1000, askew = 0, wire = 0, signs = 0, before = false, behind = false, tent = false, tower = false, power = false, posts = false } }
Look('bare', One())
bad = L.Bad()
check(#bad == 0 and all.look + all.doors + all.hole == 0, 'with everything taken out that can be: still shut, with a gate' .. (bad[1] and ', but ' .. bad[1] or ''))
-- the example in config.default.lua: more gates, and two high but for the odd bit too short to carry another
Again(nil)
local gates, long, two = all.gate, 0, 0
Look('as it is', One())
local few = all.gate - gates
Again{ wall = { gates = 6, high = 1 } }
gates = all.gate
local six = One()
Look('six gates', six)
for _, l in ipairs(Quiet(Make, six).files.wall.lines) do for q = 1, #l.boxes, 6 do local m = l.boxes[q + 1] - l.boxes[q] if l.boxes[q + 3] == 0 then long = long + m else two = two + m end end end
bad = L.Bad()
check(#bad == 0 and all.gate - gates > few and all.gate - gates <= 6 + 2 and two > 0.93 * long, ('gates = 6, high = 1: %d gates instead of %d, %d of %d m of containers two high%s'):format(all.gate - gates, few, two, long, bad[1] and ', but ' .. bad[1] or ''))
Again(nil)
local world, lines, real = One(), {}, print
world.lacks = City.Rules().wall.blocks.bag
print = function(s) lines[#lines + 1] = tostring(s) end
local less = Make(world)
print = real
local told = {}
for _, s in ipairs(lines) do if s:find('left out', 1, true) then told[#told + 1] = s end end
check(type(world.lacks) == 'string' and #less.blocks > 1000 and #told == 1 and told[1] == "City.wall: the game has no block '" .. world.lacks .. "'. It is left out",
    'a block the game does not have is told once and stops nothing: ' .. tostring(told[1]))
print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
