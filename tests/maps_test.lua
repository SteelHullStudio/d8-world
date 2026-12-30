-- luajit tests/maps_test.lua resources/d8-world: the maps of d8-world as resources of their own (resources/d8-world-*),
-- as the World generator of the Day8 Launcher 0.6.36 reads their resource.lua and as d8-world makes and plays their
-- map.lua. The example in d8-world-example is the same map as presets/example.lua.
local folder = arg[1] or 'resources/d8-world'
local top = folder:match('^(.*)/[^/]+$') or '.'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
local said = {}
local function say(s) said[#said + 1] = s end
local function told() return said[1] and ': ' .. said[1] or '' end
-- settings: what the Settings line holds (nil: no line, as when the launcher plays a world); note: what d8-world noted
-- in the world (nil: not a script of the server, false: a world without a note); maps: the resources that bring a map,
-- in the order they started.
local function fresh(settings, note, maps)
    Presets, Options, Docks, Config = nil, nil, {}, nil
    GetWorldFile = nil
    if note ~= nil then GetWorldFile = function(k) if k == 'd8world' and note then return note end return nil end end
    GetProvided = maps and function(key) return key == 'world_map' and maps or {} end or nil
    json = { decode = function() return settings end }
    dofile(folder .. '/config.default.lua')
    dofile(folder .. '/shared/own.lua')
    dofile(folder .. '/shared/options.lua')
    for _, p in ipairs{ 'greatlake', 'green-island', 'heartland', 'vanilla', 'example' } do dofile(folder .. '/presets/' .. p .. '.lua') end
    Config.Settings, said = settings and '{}' or '', {}
    return WorldSettings(say)
end
-- A resource.lua read as the launcher reads it: every line is a call with one value.
local function manifest(path)
    local got, f = {}, assert(loadfile(path))
    setfenv(f, setmetatable({}, { __index = function(_, k) return function(v) got[k] = v end end }))
    f()
    return got
end
local function same(a, b, path)
    if type(a) ~= type(b) then return false, path end
    if type(a) ~= 'table' then return a == b, path end
    for k, v in pairs(a) do local ok, p = same(v, b[k], path .. '.' .. tostring(k)) if not ok then return false, p end end
    for k in pairs(b) do if a[k] == nil then return false, path .. '.' .. tostring(k) end end
    return true
end
local function map(m) return { resource = 'd8-world-' .. m, file = 'map.lua', data = dofile(top .. '/d8-world-' .. m .. '/map.lua') } end
local VANILLA = { preset = 'vanilla' }   -- what launcher 0.6.36 writes for the start of every resource
local OFFERED = { [4096] = true, [6144] = true, [8192] = true, [10240] = true, [12288] = true }
local version = manifest(folder .. '/resource.lua').version

-- 1. What the launcher reads, and that each is the map of d8-world.Preset with that name
for _, m in ipairs{ 'heartland', 'greatlake', 'example' } do
    local r = manifest(top .. '/d8-world-' .. m .. '/resource.lua')
    local g = type(r.world_generator) == 'table' and r.world_generator or {}
    local s = type(g.presets) == 'table' and g.presets[1] or {}
    local who = 'd8-world-' .. m .. ': '
    check(r.name == 'd8-world-' .. m and r.version == version and r.dependency == 'd8-world' and r.world_map == 'map.lua',
        who .. 'its own name, the version of d8-world (' .. tostring(version) .. '), dependency d8-world and world_map map.lua')
    local fields = true
    for k in pairs(g) do fields = fields and (k == 'title' or k == 'about' or k == 'switch' or k == 'kind' or k == 'options' or k == 'presets') end
    for k in pairs(s) do fields = fields and (k == 'id' or k == 'name' or k == 'about' or k == 'set') end
    check(fields, who .. 'only fields that Day8Core 0.7.260 takes (a start: id, name, about, set): with another one the resource does not start')
    check(g.kind == 'map' and #g.presets == 1 and type(g.title) == 'string' and #g.title <= 60 and type(g.about) == 'string' and #g.about <= 300
        and type(s.id) == 'string' and s.id:match('^[a-z0-9_-]+$') and #s.id <= 41 and type(s.name) == 'string' and #s.name <= 40
        and type(s.about) == 'string' and #s.about <= 200 and s.set == nil and s.about:find('Switch d8-world on', 1, true),
        who .. 'one start of kind map, its texts within what launcher 0.6.36 shows, and it says to switch d8-world on: ' .. tostring(s.name))
    local P, got = fresh(VANILLA, nil, { map(m) })
    check(got == 'd8-world-' .. m and #said == 0, who .. 'its start in launcher 0.6.36 makes the world with it' .. told())
    local Q = fresh(nil)
    Config.Preset = m
    Q = WorldSettings(function() end)
    local ok, where = same(P, Q, 'settings')
    check(ok, who .. 'the same settings as d8-world.Preset ' .. m .. (ok and '' or ', not at ' .. tostring(where)))
    local low, high = (s.name or ''):match('%(size (%d+) to (%d+)%)$')
    if not low then low = (s.name or ''):match('%(size (%d+)%)$') high = low end
    low, high = tonumber(low) or 0, tonumber(high) or 0
    check(OFFERED[low] and OFFERED[high] and s.about:find('(' .. low .. ')', 1, true) and s.about:find('(' .. high .. ')', 1, true),
        who .. 'the name and the text of its start say its size, one the launcher offers: ' .. tostring(s.name))
    if P.size then check(low == P.size and high == P.size, who .. 'its start is for the size the map is drawn for: ' .. P.size)
    else check(low == 4096 and high == 10240, who .. 'a map without a drawing: from 4096 to 10240, as the table of maps in README says') end
end

-- 2. The example to copy is the whole map, the same as presets/example.lua
local env = { Presets = {} }
local f = assert(loadfile(folder .. '/presets/example.lua'))
setfenv(f, env)
f()
local ok, where = same(dofile(top .. '/d8-world-example/map.lua'), env.Presets.example, 'map')
check(ok, 'd8-world-example/map.lua and presets/example.lua are the same map' .. (ok and '' or ': they differ at ' .. tostring(where)))
local P, got = fresh(VANILLA, nil, { map('greatlake') })
check(got == 'd8-world-greatlake' and P.size == 12288 and #P.drawing.towns == 19, 'Great lake chosen in launcher 0.6.36: the drawn map of 12288, with its 19 towns')

-- 3. More maps at once: one line says which one is made
P, got = fresh(VANILLA, nil, { map('example'), map('greatlake') })
check(got == 'd8-world-example' and #said == 1 and said[1]:find("2 maps are started ('d8-world-example', 'd8-world-greatlake'): 'd8-world-example' is used, the one that started first", 1, true),
    'two maps started at once: the first is made, and one line says so' .. told())
P, got = fresh(nil, nil, { map('example'), map('greatlake') })
Config.Preset, said = 'd8-world-greatlake', {}
P, got = WorldSettings(say)
check(got == 'd8-world-greatlake' and #said == 0, 'on a server d8-world.Preset says which of them, without a line' .. told())
P, got = fresh({ preset = 'green-island' }, nil, { map('example') })
check(got == 'green-island' and #said == 1 and said[1]:find("the map 'd8-world-example' is started as well, but 'green-island' is made: the launcher chose it", 1, true),
    'Green island chosen while the card of the example is still on: Green island is made, and one line says so' .. told())
P, got = fresh({ preset = 'vanilla', change = { rim = { harm = 9 }, edge = { seconds = 300 } } }, nil, { map('example') })
check(got == 'd8-world-example' and P.rim.harm == 9 and P.rim.seconds == 300, 'what was changed under Advanced still counts, old names too')

-- 4. Play: no Settings line, and launcher 0.6.36 starts every resource in its folder. The world note says which map it
-- was, so the rim and the towns are those of that map, without a line about the other maps.
local note = function(m, size, towns) return { version = 1, preset = m, size = size, towns = towns or {}, done = true } end
local all = function() return { map('example'), map('greatlake'), map('heartland') } end
P, got = fresh(nil, note('d8-world-example', 6144), all())
local names = {}
for i, t in ipairs(P.drawing.towns) do names[i] = t.name end
check(got == 'd8-world-example' and DeadlyWidth(P, 6144) == 224 and table.concat(names, ' ') == 'Lakewood Millbrook Pinehill Northgate Ferndale' and #said == 0,
    'an Example map world that is played: rim at 224 m and its five towns (' .. table.concat(names, ', ') .. ')' .. told())
P, got = fresh(nil, note('d8-world-heartland', 4096), all())
check(got == 'd8-world-heartland' and DeadlyWidth(P, 4096) == 192 and #said == 0, 'a Heartland world that is played: rim at 192 m' .. told())
P, got = fresh(nil, note('d8-world-greatlake', 12288), all())
check(got == 'd8-world-greatlake' and DeadlyWidth(P, 12288) == 320 and #said == 0, 'a Great lake world that is played: rim at 320 m' .. told())
P, got = fresh(nil, note('green-island', 4096), all())
check(got == 'green-island' and DeadlyWidth(P, 4096) == 128 and #said == 0, 'a Green island world that is played stays Green island' .. told())
P, got = fresh(nil, false, all())
check(#said == 0, 'a world of the game itself that is played: no line about the maps in the folder' .. told())

print(bad == 0 and 'ALL PASSED' or bad .. ' FAILED')
os.exit(bad == 0 and 0 or 1)
