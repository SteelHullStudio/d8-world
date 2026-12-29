-- luajit tests/signs_test.lua <folder of d8-world>: the road signs of shared/signs.lua on a few roads of a stand-in world.
local root = arg[1] or 'resources/d8-world'
function GetGameSurfaces() return { { name = 'Concrete_blue' }, { name = 'Concrete_green' }, { name = 'Concrete_white' }, { name = 'Concrete_red' }, { name = 'Rust_black' }, { name = 'Concrete_yellow' } } end
dofile(root .. '/shared/own.lua') dofile(root .. '/shared/signs.lua')
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 print('FAIL ' .. what) else print('ok   ' .. what) end end

local function straight(x0, z0, x1, z1, step)
    local l, d = {}, math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
    for i = 0, math.floor(d / step) do local t = i * step / d l[#l + 1] = x0 + (x1 - x0) * t l[#l + 1] = 40 l[#l + 1] = z0 + (z1 - z0) * t end
    return l
end
-- a provincial road from a town to lights with a bend of 90 degrees half way
local bendy = {}
for i = 0, 100 do bendy[#bendy + 1] = 0 bendy[#bendy + 1] = 40 bendy[#bendy + 1] = i * 10 end                 -- 1000 m north
for i = 1, 30 do local a = math.rad(i * 3) bendy[#bendy + 1] = 60 - 60 * math.cos(a) bendy[#bendy + 1] = 40 bendy[#bendy + 1] = 1000 + 60 * math.sin(a) end   -- right, r 60
for i = 1, 100 do bendy[#bendy + 1] = 60 + i * 10 bendy[#bendy + 1] = 40 bendy[#bendy + 1] = 1060 end       -- 1000 m east
local file = { roads = {
    { kind = 'provincial', line = bendy, first = 'town', last = 'lights' },
    { kind = 'highway', line = straight(-3000, -2000, 3000, -2000, 20), exits = { { at = 2710, side = 1, way = -1, off = true }, { at = 3290, side = 1, way = 1, off = false } } },
    { kind = 'village', line = straight(1200, 1060, 1200, 3000, 10), first = 'town', last = 'town' },
    { kind = 'village', line = straight(1200, 3000, -400, 3000, 10), begins = 'town', last = 'lights' },
    { kind = 'provincial', line = straight(-400, 5000, -200, 5000, 10), begins = 'town', ends = 'town' },
} }
file.roads[1].line[2] = 40

local t = Signs.Towns(file)
check(#t == 4, 'four towns, from the ends of roads in a town: ' .. #t)
local names = {} for _, v in ipairs(t) do names[v.name] = true end
check(#t == 0 or (function() local n = 0 for _ in pairs(names) do n = n + 1 end return n == #t end)(), 'every town has its own name')
Signs.Towns(file)
check(Signs.Towns(file)[1].name == t[1].name, 'the same names the next time')

local function kinds(list) local k = {} for _, s in ipairs(list) do k[s.kind] = (k[s.kind] or 0) + 1 end return k end
local p = Signs.Of(file, file.roads[1])
local k = kinds(p)
check(k.place == 1, 'provincial: one place name, coming into the town')
check(k.ahead and k.ahead >= 3, 'provincial: the bend both ways and the lights ahead: ' .. tostring(k.ahead))
check(k.zebra == 1 and k.cycle == 2 and k.speed and k.speed >= 1, ('provincial: zebra, cycle path both ways, speed after the town (%s %s %s)'):format(tostring(k.zebra), tostring(k.cycle), tostring(k.speed)))
for _, s in ipairs(p) do if s.kind == 'ahead' and (s.picture == 'right' or s.picture == 'left') then
    check((s.way == 1 and s.picture == 'right' and s.m < 1000) or (s.way == -1 and s.picture == 'left' and s.m > 1100), ('the bend at %d m for way %d is %s'):format(s.m, s.way, s.picture)) end end
for i, a in ipairs(p) do for j, b in ipairs(p) do if i < j and a.way == b.way and (a.kind == 'cycle') == (b.kind == 'cycle') then assert(math.abs(a.m - b.m) >= Signs.Config.Apart, 'too close') end end end
check(true, 'no two signs for one way within ' .. Signs.Config.Apart .. ' m')

-- a road that goes on as it is in the streets of its town (begins, no first) and ends at lights
local own = Signs.Of(file, file.roads[4])
local o = kinds(own)
check(o.place == 1 and o.speed and o.speed >= 1, ('a road into streets of our own: its place name and the speed after it (%s %s)'):format(tostring(o.place), tostring(o.speed)))
check(o.zebra == 1 and o.ahead == 1, ('and nothing of the lights at its other end (%s %s)'):format(tostring(o.zebra), tostring(o.ahead)))
for _, s in ipairs(own) do if s.kind == 'place' then check(s.way == -1 and s.m == Signs.Config.PlaceAtGate, 'the place name looks at who comes into town, where the houses begin') end end
for _, s in ipairs(p) do if s.kind == 'place' then check(s.way == -1 and s.m == Signs.Config.PlaceBefore, 'and before a road that narrows for a town') end end
local short = Signs.Of(file, file.roads[5])
check(kinds(short).place == 2 and short[1].m == 16 and short[2].m == 184, 'a road of 200 m between two gates has a name at both')

local h = Signs.Of(file, file.roads[2])
local gore = 0 for _, s in ipairs(h) do if s.kind == 'gore' then gore = gore + 1 end end
check(gore == 1, 'one EXIT board where the slip road leaves')
for _, v in ipairs(h) do if v.kind == 'gore' then check(v.m == 2710 + 50 and v.x == 16, ('it stands in the nose behind the slip road\'s beginning, not on its asphalt (%d, %.1f)'):format(v.m, v.x)) end end
local ex = 0 for _, s in ipairs(h) do if s.kind == 'exit' then ex = ex + 1 check(s.way == 1 and s.m < 2710, ('exit board %d m before, way %d'):format(2710 - s.m, s.way)) end end
check(ex == 2, 'two exit boards for the exit that leaves, none for the one that comes on')

-- boxes: one stretch over the whole road, metres as they are
local b = {}
local n = Signs.Stretch(file, file.roads[1], 0, 2200, function(m) return m end, b)
check(n == #p, ('every sign of the provincial road is laid: %d of %d'):format(n, #p))
local mats, bad = {}, 0
for _, v in ipairs(b) do mats[v.material] = true if not (v.width > 0 and v.height > 0 and v.top >= v.height - 1e-6 and v.long > 0) then bad = bad + 1 end end
check(bad == 0, 'every box has a size and stands on or over the ground')
local ml = 0 for _ in pairs(mats) do ml = ml + 1 end
check(ml <= 8, 'few paints: ' .. ml)
print(('%d boxes and %d of the game\'s signs for %d signs of the provincial road'):format(#b, #(b.things or {}), n))
local hb = {} Signs.Stretch(file, file.roads[2], 0, 6000, function(m) return m end, hb)
print(('%d boxes for the highway\'s exit boards'):format(#hb))
-- wide boards stand off the pavement, the shoulder and the guard rail, on both sides and with the longest name
for _, kind in ipairs{ 'village', 'highway' } do
    local r = { kind = kind, line = { 0, 50, 0, 0, 50, 900 }, begins = 'town', ends = 'town', rails = {}, bridges = {}, exits = kind == 'highway' and { { at = 760, way = -1, side = 1, off = true } } or nil }
    local v, nearest, wide = {}, 1e9, 0
    local n = Signs.Stretch({ roads = { r } }, r, 0, 900, function(m) return m end, v)
    for _, q in ipairs(v) do nearest = math.min(nearest, math.abs(q.x) - q.width / 2) wide = math.max(wide, q.width) end
    check(n > 2 and wide > 2 and nearest >= (kind == 'village' and 6 or 13), ('%s: %d signs, the widest board %.1f m, nothing of them nearer to the middle than %.2f m'):format(kind, n, wide, nearest))
end
local rows = Signs.Text('Hogeveen', 'w')
check(#rows == 7 and #rows[1] == 8 * 6 - 1, 'a text of 8 letters is 47 cells wide and 7 high')
for _, r in ipairs(Signs.Triangle('right')) do print('      ' .. r) end
-- our own streets: ends of roads in streets that touch are one town with one name, and two towns near each other keep their own
local wide = { roads = {
    { kind = 'provincial', line = straight(0, -3000, 0, -900, 10), ends = 'town' }, { kind = 'provincial', line = straight(0, 900, 0, 3000, 10), begins = 'town' },
    { kind = 'provincial', line = straight(300, 900, 3000, 900, 10), begins = 'town' },
} }
function GetWorldFile(name) return name == 'streets' and { streets = {
    { kind = 'main', curve = { 0, -900, 0, 0 }, mouths = { { at = 100, side = 1, street = 3 } }, first = { gate = true } }, { kind = 'main', curve = { 0.01, 0, 0, 900 }, mouths = {}, last = { gate = true } },
    { kind = 'lane', curve = { 0, -800, 60, -800 }, mouths = {} }, { kind = 'main', curve = { 300, 900, 300, 500 }, mouths = {}, first = { gate = true } },
} } or nil end
dofile(root .. '/shared/own.lua') dofile(root .. '/shared/signs.lua')
local two, at = Signs.Towns(wide), {}
for i, r in ipairs(wide.roads) do for _, s in ipairs(Signs.Of(wide, r)) do if s.kind == 'place' then at[i] = s.name end end end
check(#two == 2 and at[1] and at[1] == at[2] and at[3] and at[3] ~= at[1], ('%d towns; the same name 1800 m apart in one town (%s, %s), another one 300 m further (%s)'):format(#two, tostring(at[1]), tostring(at[2]), tostring(at[3])))
GetWorldFile = nil
-- the names of the drawing, when the owner wants the stations and the signs to say the same
function WorldSettings() return { drawing = { towns = { { name = 'Weststad', x = 100, z = 40 }, { x = 1200, z = 3000 } } } } end
Config = { Signs = { Drawn = true } }
dofile(root .. '/shared/own.lua') dofile(root .. '/shared/signs.lua')
local drawn = {} for _, v in ipairs(Signs.Towns(file)) do drawn[v.name] = true end
check(drawn.Weststad and #Signs.Towns(file) == 4, 'Drawn = true: a town with a name in the drawing has that one, the others one of the list')
print(fails == 0 and 'ALL PASSED' or (fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
