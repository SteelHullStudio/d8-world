-- luajit tests/settings_test.lua resources/d8-world [<part of all>/<number of parts> [<pattern>]]: every setting there is, one at a time, as somebody could write it by mistake or to try: false, nothing, very small,
-- very large, another kind of thing. With each of them a made-up town, some roads and a bridge are made and laid by all scripts together. None may stop, and what is not used is told.
local root, share = arg[1] or 'resources/d8-world', arg[2] or '1/1'
local part, parts = share:match('^(%d+)/(%d+)$')
local HERE = arg[0]:match('^(.*)/[^/]*$') or 'tests'
local real, floor, ceil, sqrt, sin, cos, pi = print, math.floor, math.ceil, math.sqrt, math.sin, math.cos, math.pi
io.stdout:setvbuf('line')
local loaded = {}
local plain = dofile
function dofile(f) if not loaded[f] then loaded[f] = assert(loadfile(f)) end return loaded[f]() end          -- every script is read once and run many times

-- ---- a made-up piece of land ----

local function Straight(x0, z0, x1, z1)
    local l, n = {}, ceil(sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2) / 6)
    for i = 0, n do local t = i / n l[#l + 1] = x0 + (x1 - x0) * t l[#l + 1] = 60 l[#l + 1] = z0 + (z1 - z0) * t end
    return l
end
local function Circle(x, z, r) local l, n = {}, ceil(2 * pi * r / 2) for i = 0, n do local a = -2 * pi * i / n l[#l + 1] = x + sin(a) * r l[#l + 1] = 60 l[#l + 1] = z + cos(a) * r end return l end
local function Roads() return { version = 2, leave = 290, lane = 150, taper = 40, roads = {
    { kind = 'main', line = Straight(3197, 0, 3021.6, 0), bridge = 'first', finish = 'round' },
    { kind = 'ring', line = Circle(3000, 0, 18), closed = true }, { kind = 'cycle', line = Circle(3000, 0, 30), closed = true },
    { kind = 'slip', line = Straight(3060, 260, 3000, 21.6), finish = 'round', off = true }, { kind = 'slip', line = Straight(3000, -21.6, 3060, -260), off = false },
    { kind = 'provincial', line = Straight(2000, 2.5, 2978.4, 2.5), begins = 'town', last = 'round', bridges = { { from = 300, to = 360 } }, rails = { { from = 220, to = 299, x = 8.9 } } },
    { kind = 'main', line = Straight(5180, 0, 5004.6, 0), bridge = 'first', finish = 'lights' }, { kind = 'patch', line = { 5004, 60, 0, 4996, 60, 0 }, arms = 4 },
    { kind = 'village', line = Straight(2000, 1000, 2700, 1000), begins = 'town', ends = 'town', bridges = {}, rails = {} },
    { kind = 'highway', line = Straight(3200, -1500, 3200, 1500), exits = { { at = 1210, side = -1, way = -1, off = false, clear = 60 }, { at = 1790, side = -1, way = 1, off = true, clear = 60 } }, bridges = { { from = 600, to = 720 } }, rails = {} },
} } end
local BRIDGES = { kinds = { highway = { cover = true, thick = 2, span = 24, between = 13, walk = 3 } }, bridges = { { kind = 'highway', top = 70, line = { 3200, 0, 3200, 90 },
    profile = { { 'shoulder', 3 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 4 }, { 'lane', 4 }, { 'lane', 4 }, { 'shoulder', 3 } } } } }

-- ---- the game, as far as the scripts ask for it ----

json = { decode = function() error('not here') end }
exports = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return function() end end }) end, __call = function() end })
function GetGameTimer() return 0 end
function Wait() end
function GetPlayers() return {} end
function GetBiomeAt() return 'pine_forest' end
function GetTerrainHeight() return 58 end
function GetTerrainHeightAt() return 58 end
function GetMapInfo() return { minX = -3072, maxX = 3072, minZ = -3072, maxZ = 3072 } end
function GetGameSurfaces() local t = {} for _, s in ipairs{ 'Asphalt', 'Dirt', 'Sand', 'Snow', 'Rubble', 'Concrete_trim', 'Brick_pavers', 'Flagstone', 'Concrete_blue', 'Concrete_white', 'Concrete_red', 'Rust_black' } do t[#t + 1] = { name = s } end return t end
function RegisterNetEvent() end function AddEventHandler() end function TriggerClientEvent() end function TriggerEvent() end
function GetProvided() return {} end function RegisterRoadKind() end function RegisterBridgeKind() end function GetCurrentResourceName() return 'd8-world' end
local laid, zones
function PlaceTrackLine(p, o) if o.near == -1 then error('near must be 0 or more') end laid = laid + 1 return { laid } end
function AddDangerZone(o) zones = zones + 1 return zones end

local Town, Make
do local make = plain(HERE .. '/towns.lua') print = function() end Town, Make = make(root) print = real end
local function Capital()
    local town = Town('citybig', 7, 6, { { 'provincial', 'south', 3 }, { 'village', 'east', 2 } }, 77)
    for _, q in ipairs(town.town.squares) do if math.abs(q.x + 75 - town.town.x) < 230 and math.abs(q.z + 75 - town.town.z) < 230 then q.district = 'downtown' end end
    return town
end

local FILES = { 'shared/own', 'shared/buildings', 'shared/city', 'shared/options', 'shared/pause', 'shared/roadside', 'shared/signs', 'shared/sizes', 'shared/streets', 'shared/strips', 'shared/wear',
    'presets/example', 'presets/greatlake', 'presets/green-island', 'presets/heartland', 'presets/vanilla' }
local WORLD = { 'world/start', 'world/city', 'world/ends', 'world/furniture', 'world/roadworks', 'world/streets', 'world/traffic_islands', 'world/wall', 'world/wrecks' }
local SERVER = { 'server/bridges', 'server/danger', 'server/edge', 'server/ground', 'server/rim', 'server/roads', 'server/streets', 'server/wall' }

--- All of it with this in config.lua: what was said, how much was made, or why it stopped. what: only 'town' or only 'land' (a town takes the longest).
local function Run(change, what)
    local said, steps, files, blocks = {}, {}, { roads = Roads(), bridges = BRIDGES }, 0
    laid, zones = 0, 0
    local town = Capital()
    print = function(s) said[#said + 1] = tostring(s) end
    local where = 'config'
    local ok, why = xpcall(function()
        dofile(root .. '/config.default.lua')
        Config.Preset = 'greatlake'
        change(Config)
        function AddWorldStep(name, f) steps[name] = steps[name] or {} table.insert(steps[name], f) end
        CreateThread = nil
        for _, f in ipairs(FILES) do where = f dofile(root .. '/' .. f .. '.lua') end
        for _, f in ipairs(WORLD) do where = f dofile(root .. '/' .. f .. '.lua') end
        local w = { seed = 77, size = 12288 }
        function w:laid() return what == 'land' and {} or town.laid end
        function w:towns() return what == 'land' and {} or { town.town } end
        local plots = {}
        function w:tile(t) for _, p in ipairs(t.plots or {}) do plots[#plots + 1] = { kind = 'building', x = p.x, z = p.z, width = p.size or p.width, depth = p.size or p.depth } end return true end
        function w:save(name, t) files[name] = t end
        function w:load(name) return files[name] end
        function w:buildings() return plots end
        -- as strict as Day8Core
        function w:block(o)
            if type(o.name) ~= 'string' or #o.name < 3 then error("block: the game has no block '" .. tostring(o.name) .. "'") end
            for _, k in ipairs{ 'x', 'z', 'y', 'up' } do local v = o[k] if v ~= nil and (type(v) ~= 'number' or v ~= floor(v) or math.abs(v) > 6100) or v == nil and (k == 'x' or k == 'z') then
                    error('block: ' .. k .. ' of ' .. o.name .. ' is ' .. tostring(v)) end end
            if o.yaw and not (math.abs(o.yaw) <= 1e6) then error('block: yaw is ' .. tostring(o.yaw)) end
            blocks = blocks + 1
        end
        function w:biome() return 'forest' end
        function w:height() return 60 end function w:water() end
        function w:shape() end function w:paint() end function w:clear() end
        for _, name in ipairs{ 'towns', 'ground' } do for i, f in ipairs(steps[name] or {}) do where = name .. ' ' .. i f(w) end end
        AddWorldStep = nil
        function CreateThread(f) f() end
        function GetWorldFile(name) return files[name] end
        for _, f in ipairs(FILES) do where = f dofile(root .. '/' .. f .. '.lua') end
        for _, f in ipairs(SERVER) do if not (f == 'server/edge') then where = f dofile(root .. '/' .. f .. '.lua') end end
    end, function(e) return tostring(e):gsub('^.*/resources/d8%-world/', '') .. ' <' .. tostring((debug.traceback('', 2):match('d8%-world/([%w_/]+%.lua:%d+)') or '')) .. '>' end)
    print = real
    return said, blocks, laid, not ok and where .. ': ' .. tostring(why) or nil
end

-- ---- every setting ----

-- the standard of every part, as its own script has it
local standard = {}
do
    local over = nil
    Run(function(c) for _, k in ipairs{ 'Streets', 'City', 'Rounds', 'Wrecks', 'Roadworks', 'Signs', 'Bridges', 'Lamps', 'Wear', 'Roadside', 'Beach', 'Texts' } do c[k] = nil end end)
    for name, f in pairs{ Streets = function() return Street.Rules() end, City = function() return City.Rules() end } do standard[name] = f() end
    Run(function(c) end, 'land')
    local was = Own.Over
    local names = { Wear = 1, Signs = 1, Roadside = 1, Rounds = 1, Wrecks = 1, Roadworks = 1, Bridges = 1, Lamps = 1, Beach = 1 }
    -- each part hands its own table to Own.Over: caught there
    local own = loadfile(root .. '/shared/own.lua')
    loaded[root .. '/shared/own.lua'] = function() own() local over_ = Own.Over function Own.Over(name, C, ...) if names[name] then standard[name] = standard[name] or C end return over_(name, C, ...) end end
    Run(function(c) end)
    loaded[root .. '/shared/own.lua'] = own
end
--- A list with all numbers in it so many times as large.
local function Times(v, by) if type(v) == 'number' then return v * by elseif type(v) ~= 'table' then return v end local t = {} for k, x in pairs(v) do t[k] = Times(x, by) end return t end
local function Text(v)
    if type(v) ~= 'table' then return tostring(v) end
    local t = {}
    for i, x in ipairs(v) do if i > 3 then t[#t + 1] = '...' break end t[i] = Text(x) end
    return '{ ' .. table.concat(t, ', ') .. ' }'
end
local trials = {}
local function Walk(name, t, path)
    for _, k in ipairs(Own.Sorted(t)) do
        local v = t[k]
        if type(k) == 'string' and not (#path == 0 and k == 'Enabled') then
            local p = {} for i, s in ipairs(path) do p[i] = s end p[#p + 1] = k
            local try = type(v) == 'number' and { 0, 0.4, 1, 1e4, -5, 'x', false } or type(v) == 'table' and { false, 'x', {}, 3 } or type(v) == 'boolean' and { not v, 'x', 3 } or { 'x', false, 3 }
            if type(v) == 'table' and v[1] ~= nil then for _, l in ipairs{ { 'x' }, { 0, 0, 0 }, { 1e4, 1e4, 1e4 }, { { 'x' } }, { { 'x', 1, 1, 1, 1 } }, Times(v, 0), Times(v, 100), Times(v, -1) } do try[#try + 1] = l end end
            for i = 1, #try do trials[#trials + 1] = { name, p, try[i] } end
            if type(v) == 'table' and v[1] == nil then Walk(name, v, p) end
        end
    end
end
for _, name in ipairs(Own.Sorted(standard)) do trials[#trials + 1] = { name, {}, false } trials[#trials + 1] = { name, {}, {} } trials[#trials + 1] = { name, {}, 'x' } Walk(name, standard[name], {}) end

local _, blocks, lines, why = Run(function() end)
real(('without a mistake: %d blocks, %d lines%s'):format(blocks, lines, why and ', STOPPED: ' .. why or ''))
assert(not why and blocks > 500 and lines > 50, why)
local fails, told, used, begin = 0, 0, 0, os.clock()
local now = os.getenv('NOW') and io.open(os.getenv('NOW') .. part, 'w')         -- what is being tried, for when it never ends
local some = {}
for _, t in ipairs(trials) do
    local name, path, value = t[1], t[2], t[3]
    t.text = name .. (path[1] and '.' or '') .. table.concat(path, '.') .. ' = ' .. Text(value)
    if not arg[3] or t.text:find(arg[3]) then some[#some + 1] = t end
end
trials = some
for i = tonumber(part), #trials, tonumber(parts) do
    local name, path, value, text = trials[i][1], trials[i][2], trials[i][3], trials[i].text
    if now then now:seek('set', 0) now:write(text, (' '):rep(200), '\n') now:flush() end
    local from = os.clock()
    local said, b, l, stopped = Run(function(c)
        if not path[1] then c[name] = value return end
        local t = {} local at = t
        for k = 1, #path - 1 do at[path[k]] = {} at = at[path[k]] end
        at[path[#path]] = value
        c[name] = t
    end)
    local mention = false
    for _, s in ipairs(said) do if s:find('config.lua: ', 1, true) or s:find('It is left out', 1, true) then mention = true end end
    if not stopped and (os.clock() - from > 6 or b > 60000 or l > 6000) then stopped = ('too much work: %.0f s, %d blocks, %d lines'):format(os.clock() - from, b, l) end
    if stopped then
        fails = fails + 1
        real('FAIL ' .. text .. ': ' .. stopped:sub(1, 230))
    elseif mention then told = told + 1 else used = used + 1 end
end
real(('%s: %d settings tried, %d used, %d told as a mistake, %d stopped something (%.0f s)'):format(share, used + told + fails, used, told, fails, os.clock() - begin))
real(fails == 0 and 'ALL PASSED' or 'FAILED')
os.exit(fails == 0 and 0 or 1)
