-- luajit tests/launcher_test.lua resources/d8-world: what the Day8 Launcher 0.6.36 sends is taken as it is meant. Its
-- old edge names count as rim, its vanilla does not beat a map that was started, and a world that is played (then
-- there is no Settings line) keeps the map it was made with, and the rim of that map.
local folder = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
local said = {}
local function say(s) said[#said + 1] = s end
local function told() return said[1] and ': ' .. said[1] or '' end
-- settings: what the Settings line holds (nil: no line); note: what d8-world noted in the world (nil: not a server
-- script, false: a world without a note); maps: resources that bring a map.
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
local own = function() return { size = 6144, base = 'example', drawing = { towns = {} } } end
local P, got

-- 1. The names of the deadly rim in launcher 0.6.36 (edge.seconds, harm, warn, recover, swim)
P, got = fresh({ preset = 'green-island', change = { edge = { seconds = 300, harm = 9, warn = false, recover = 3, swim = 50, on = false } } })
check(got == 'green-island' and P.rim.seconds == 300 and P.rim.harm == 9 and P.rim.warn == false and P.rim.recover == 3 and #said == 0,
    'the old names of launcher 0.6.36 count as rim.seconds, rim.harm, rim.warn and rim.recover, without a word' .. told())
check(P.edge.seconds == nil and P.edge.harm == nil and P.edge.swim == nil and P.edge.on == false and P.rim.chunks == 8 and P.rim.on == true,
    'edge.swim is left out without a word, edge.on stays edge, and the rest of the rim is the map its own')
P, got = fresh({ preset = 'green-island', change = { edge = { seconds = 300 }, rim = { seconds = 20 } } })
check(P.rim.seconds == 20 and #said == 0, 'with the new name as well the new one counts' .. told())
P, got = fresh({ preset = 'green-island', change = { edge = { harm = 500 } } })
check(P.rim.harm == 7 and #said == 1 and said[1]:find('rim.harm must be', 1, true), 'a wrong value under an old name is told under its new name' .. told())
P, got = fresh(nil)
Config.Change = { edge = { harm = 11, width = 300 } }
said = {}
P, got = WorldSettings(say)
check(got == 'heartland' and P.rim.harm == 11 and P.edge.width == 300 and #said == 0 and Config.Change.edge.harm == 11 and Config.Change.rim == nil,
    'the old names count in Change of an older config.lua too, and Change itself stays as it is' .. told())

-- 2. vanilla from the launcher, which 0.6.36 says for Classic and for the start of every pack
P, got = fresh({ preset = 'vanilla' }, nil, { { resource = 'my-map', file = 'map.lua', data = own() } })
check(got == 'my-map' and P.size == 6144 and #said == 0, 'vanilla does not beat a map that was started: its start in the launcher made the world with it' .. told())
P, got = fresh({ preset = 'vanilla', change = { rim = { harm = 9 } } }, nil, { { resource = 'my-map', file = 'map.lua', data = own() } })
check(got == 'my-map' and P.rim.harm == 9, 'and what was changed under Advanced still counts')
P, got = fresh({ preset = 'vanilla' })
check(got == 'vanilla' and P.drawing == nil and #said == 0, 'without a map that was started vanilla stays the game its own world, as Classic asks')
P, got = fresh({ preset = 'green-island' }, nil, { { resource = 'my-map', file = 'map.lua', data = own() } })
check(got == 'green-island' and #said == 1 and said[1]:find("the map 'my-map' is started as well, but 'green-island' is made: the launcher chose it", 1, true),
    'a map of ours that the launcher names (Green island) still goes before a started one, and one line says so' .. told())

-- 3. Play: the launcher writes no Settings line, so the world note says which map it is
local _, base = fresh(nil, false)
local H = select(1, fresh(nil, false))
check(base == 'heartland' and DeadlyWidth(H, 4096) == 192 and DeadlyWidth(H, 6144) == 256, 'a world without a note: Preset counts (heartland, rim at 192 m on 4096 and 256 m on 6144)')
P, got = fresh(nil, { version = 1, preset = 'green-island', size = 4096, towns = {}, done = true })
check(got == 'green-island' and DeadlyWidth(P, 4096) == 128 and P.rim.harm == 7 and P.rim.warning == 6 and #said == 0,
    'a Green island world that is played keeps its rim: 128 m, not 192 m of Preset heartland' .. told())
P, got = fresh(nil, { version = 1, preset = 'example', size = 6144, towns = { { name = 'Ashby', x = 0, z = 0 } }, done = true })
check(got == 'example' and DeadlyWidth(P, 6144) == 224 and P.drawing and #P.drawing.towns == 5 and #said == 0,
    'an Example map world that is played: rim at 224 m, and its drawing for the stations' .. told())
P, got = fresh(nil, { version = 1, preset = 'greatlake', size = 12288, towns = {}, done = true })
check(got == 'greatlake' and DeadlyWidth(P, 12288) == 320, 'a Great lake world that is played: rim at 320 m (Preset heartland would say ' .. DeadlyWidth(H, 12288) .. ' m)')
P, got = fresh(nil, { version = 1, preset = 'my-map', size = 6144, towns = {}, done = true }, { { resource = 'my-map', file = 'map.lua', data = own() } })
check(got == 'my-map' and #said == 0, 'a world of a map resource that is played keeps that map' .. told())
P, got = fresh(nil, { version = 1, preset = 'my-map', size = 6144, towns = {}, done = true })
check(got == 'heartland' and #said == 1 and said[1]:find("made with the map 'my-map', which is not there now", 1, true),
    'a world whose map resource is not started any more: told in one line, and the rim goes by Preset' .. told())
P, got = fresh({ preset = 'heartland', change = { rim = { harm = 9 } } }, { version = 1, preset = 'green-island', size = 4096, towns = {}, done = true })
check(got == 'green-island' and P.rim.harm == 9 and DeadlyWidth(P, 4096) == 128, 'a Settings line that stays in day8.cfg: the world keeps its map, and the rim settings of the line count at every start')
P, got = fresh(nil, {})
check(got == 'heartland' and #said == 0, 'a world from before 0.15.0 (a note without a map) goes by Preset as before')

print(bad == 0 and 'ALL PASSED' or bad .. ' FAILED')
os.exit(bad == 0 and 0 or 1)
