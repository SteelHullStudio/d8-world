-- luajit tests/pause_test.lua resources/d8-world: do the server scripts pause in time while they lay the roads and streets of a large map, also when the clock says that no time went by?
-- (Day8 stops a script at 2,000,000 instructions without a Wait. A fast server does those in a few milliseconds.)
local root = arg[1] or 'resources/d8-world'
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
if jit then jit.off() end          -- else the instructions are not counted
local sin, cos, sqrt, floor, pi = math.sin, math.cos, math.sqrt, math.floor, math.pi
local tell = print

-- the pause itself
local now, waits, asked = 0, 0, 0
function GetGameTimer() return now end
function Wait() waits = waits + 1 end
dofile(root .. '/shared/pause.lua')
local rest = Pause(8)
rest(0) waits = 0
for _ = 1, 8 do rest(99) end
check(waits == 1, 'it waits when enough was done, on a clock that stands still')
rest = Pause(function() asked = asked + 1 return 8 end)
rest(0) waits = 0
rest(1) now = now + 7 rest(1)
local before = waits
now = now + 2 rest(1)
check(before == 0 and waits == 1 and asked == 2, 'it waits when enough time went by, and asks then how long the next piece may be')

-- a large map: six towns, a highway of 30 km with its exits, and winding roads with their signs
local Town, Make = dofile((arg[0]:match('^(.*)/[^/]*$') or 'tests') .. '/towns.lua')(root)
print = function() end
local file = Make(Town('town', 5, 5, { { 'provincial', 'west', 2 }, { 'provincial', 'east', 2, true }, { 'highway', 'north', 1 } }, 7)).files.streets
print = tell
local streets, each = {}, #file.streets
for k = 0, 5 do for _, s in ipairs(file.streets) do
    local t = {}
    for key, v in pairs(s) do t[key] = v end
    t.curve, t.mouths, t.line = {}, {}, nil
    for i, v in ipairs(s.curve) do t.curve[i] = i % 2 == 1 and v + k * 3000 or v end
    for i, m in ipairs(s.mouths or {}) do t.mouths[i] = { street = m.street + k * each, at = m.at, side = m.side, over = m.over } end
    for _, e in ipairs{ 'first', 'last' } do if s[e] then
        t[e] = {}
        for key, v in pairs(s[e]) do t[e][key] = v end
        if s[e].on then t[e].on = s[e].on + k * each end
        if type(s[e].path) == 'table' then t[e].path = nil end
    end end
    streets[#streets + 1] = t
end end
file.streets = streets
local function Winding(x, z, long, swing)
    local l = {}
    for m = 0, long, 5 do l[#l + 1], l[#l + 2], l[#l + 3] = x + m, 60, z + sin(m / 400) * swing end
    return l
end
local exits, roads = {}, {}
for m = 1500, 28500, 1500 do exits[#exits + 1] = { at = m, side = 1, way = 1, off = true, clear = 60 } exits[#exits + 1] = { at = m + 600, side = -1, way = -1, off = true, clear = 60 } end
roads[1] = { kind = 'highway', line = Winding(0, -3000, 30000, 200), exits = exits, bridges = {}, rails = {} }
for k = 0, 11 do roads[#roads + 1] = { kind = k % 3 == 2 and 'village' or 'provincial', line = Winding(k * 1500, 4000 + k * 200, 7000, 120), begins = 'town', ends = 'town', bridges = {}, rails = {} } end
local land = { version = 2, leave = 290, lane = 150, taper = 40, roads = roads }

function GetWorldFile(name) if name == 'streets' then return file elseif name == 'roads' then return land end end
function GetPlayers() return {} end
function GetGameSurfaces() return {} end
function GetBiomeAt() return 'pine_forest' end
function GetTerrainHeight() return 60 end
local lines = 0
function PlaceTrackLine() lines = lines + 1 return { 1 } end
local STEP, MOST = 1000, 1000000
for _, script in ipairs{ 'roads', 'streets' } do
    local since, worst, all, where, thread = 0, 0, 0, '', nil
    function CreateThread(f) thread = coroutine.create(f) end
    function Wait() since = 0 coroutine.yield() end
    lines = 0
    for _, f in ipairs{ 'own', 'pause', 'streets', 'strips', 'wear', 'roadside', 'signs' } do dofile(root .. '/shared/' .. f .. '.lua') end
    dofile(root .. '/server/' .. script .. '.lua')
    print = function() end
    debug.sethook(function()
        since, all = since + STEP, all + STEP
        if since > worst then worst = since local at = debug.getinfo(2, 'Sl') where = at and at.short_src:match('[^/]*$') .. ':' .. (at.currentline or 0) or '' end
    end, '', STEP)
    local ok, wrong = true, nil
    while ok and coroutine.status(thread) ~= 'dead' do ok, wrong = coroutine.resume(thread) end
    debug.sethook()
    print = tell
    check(ok and lines > 10, ('server/%s.lua lays %d lines%s'):format(script, lines, ok and '' or ': ' .. tostring(wrong)))
    check(worst < MOST, ('and does at most %d instructions without a Wait, of %.1f million in all (%s)'):format(worst, all / 1e6, where))
end
print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
