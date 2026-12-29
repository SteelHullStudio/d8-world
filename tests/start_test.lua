-- luajit tests/start_test.lua resources/d8-world: an older Day8Core or a world of the wrong size gets one clear line and the world of the game, never half of ours.
local root = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
local real = print
json = { decode = function() error('not here') end }
--- All world scripts, in the order of resource.lua, in a core that knows the steps and words given; then every step runs in a world of that size. Gives back what was said and asked.
local function World(core, preset, size)
    local said, asked, steps = {}, {}, {}
    for _, g in ipairs{ 'Presets', 'Options', 'Docks', 'Own', 'City', 'Street', 'Wear', 'Signs', 'Roadside', 'Roadworks', 'BankCover' } do _G[g] = nil end
    print = function(s) said[#said + 1] = tostring(s) end
    dofile(root .. '/config.default.lua')
    Config.Preset = preset
    function AddWorldStep(step, f)
        if not core.steps[step] then error("there is no step '" .. step .. "'") end
        steps[#steps + 1] = { step, f }
    end
    GetProvided = core.provided and function() return {} end or nil
    RegisterBridgeKind = core.bridges and function() end or nil
    RegisterRoadKind = core.roads and function(_, _, o) for k in pairs(o or {}) do if not core.roads[k] then error("there is no '" .. k .. "'") end end end or nil
    local ok, why = pcall(function()
        for _, f in ipairs{ 'shared/own', 'shared/city', 'shared/buildings', 'shared/options', 'shared/pause', 'shared/roadside', 'shared/signs', 'shared/streets', 'shared/strips', 'shared/wear',
            'presets/example', 'presets/greatlake', 'presets/green-island', 'presets/heartland', 'presets/vanilla', 'world/start', 'world/city', 'world/ends', 'world/furniture', 'world/land', 'world/roads',
            'world/roadworks', 'world/streets', 'world/traffic_islands', 'world/wall', 'world/wrecks' } do dofile(root .. '/' .. f .. '.lua') end
        local w = setmetatable({ size = size, seed = 5 }, { __index = function(_, k) return function(_, a) if k ~= 'load' then asked[#asked + 1] = k end if k == 'islands' or k == 'towns' then return {} end end end })
        for _, s in ipairs(steps) do if s[1] == 'setup' or s[1] == 'land' or core.all then s[2](w) end end
    end)
    print = real
    return said, asked, ok and #steps or 0, why
end
local NEW = { steps = { setup = true, land = true, first = true, towns = true, plan = true, ground = true }, provided = true, bridges = true, roads = { radius = true, climb = true, beside = true, rough = true, banks = true } }
local OLD = { -- what older ones have: 0.7.247 knows no roads, 0.7.250 no step for towns, 0.7.255 no rough banks
    ['0.7.247'] = { steps = { setup = true, land = true, first = true, plan = true, ground = true } },
    ['0.7.250'] = { steps = { setup = true, land = true, first = true, plan = true, ground = true }, roads = { radius = true, climb = true, beside = true }, bridges = true },
    ['0.7.255'] = { steps = NEW.steps, provided = true, bridges = true, roads = { radius = true, climb = true, beside = true } },
}
for version, core in pairs(OLD) do for _, map in ipairs{ { 'greatlake', 12288 }, { 'heartland', 8192 } } do
    core.all = true
    local said, asked, steps, why = World(core, map[1], map[2])
    check(steps == 1 and #said == 1 and said[1]:find('needs Day8Core 0.7.260 or newer', 1, true) and #asked == 0, ('Day8Core %s, %s: one line and nothing of ours (%s)'):format(version, map[1], tostring(why or said[2] or said[1])))
end end
for _, map in ipairs{ { 'greatlake', 8192, 12288 }, { 'example', 8192, 6144 } } do
    local said, asked, steps, why = World(NEW, map[1], map[2])
    check(steps > 1 and #said == 1 and said[1]:find('world_size ' .. map[3], 1, true) and #asked == 0, ('%s in a world of %d m: one line with the right size and nothing of ours (%s)'):format(map[1], map[2], tostring(why or said[2] or said[1])))
end
for _, map in ipairs{ { 'greatlake', 12288 }, { 'example', 6144 }, { 'heartland', 8192 }, { 'heartland', 4096 }, { 'green-island', 8192 } } do
    local said, asked, _, why = World(NEW, map[1], map[2])
    check(#said == 1 and said[1] == "this world is made with '" .. map[1] .. "'" and #asked > 3, ('%s in a world of %d m is made, with one line (%s)'):format(map[1], map[2], tostring(why or said[2] or said[1])))
end
-- the note that a world is finished comes with the last piece of work, and only then
do
    local saved, steps = {}, {}
    for _, stop in ipairs{ false, 2 } do
        saved, steps = {}, {}
        function AddWorldStep(step, f) steps[#steps + 1] = { step, f } end
        GetProvided, RegisterRoadKind = function() return {} end, function() end
        print = function() end
        dofile(root .. '/shared/own.lua') dofile(root .. '/config.default.lua') Config.Preset = 'heartland'
        for _, f in ipairs{ 'shared/buildings', 'shared/options', 'presets/heartland', 'world/start' } do dofile(root .. '/' .. f .. '.lua') end
        AddWorldStep('land', function(w) w:save('d8world', { version = 1 }) end)
        for n = 1, 3 do AddWorldStep('ground', function() if n == stop then error('it took longer than 120 seconds') end end) end
        local w = { size = 8192, seed = 5, save = function(_, name, t) saved[name] = t end, load = function(_, name) return saved[name] end }
        local early = false
        for i, s in ipairs(steps) do if not pcall(s[2], w) then break end early = early or i < #steps and saved.d8world and saved.d8world.done or false end
        print = real
        check(not early and saved.d8world and (saved.d8world.done == true) == not stop, stop and 'a world whose last step is cut off has no note that it is finished' or 'a finished world has the note, and only at the end')
    end
end
-- a map with a railway in a world where nobody laid one: one line that says what it needs
for _, laid in ipairs{ false, true } do
    local said, steps = {}, {}
    function AddWorldStep(step, f) steps[#steps + 1] = { step, f } end
    GetProvided, RegisterRoadKind = function() return {} end, function() end
    print = function(s) said[#said + 1] = tostring(s) end
    dofile(root .. '/shared/own.lua') dofile(root .. '/config.default.lua') Config.Preset = 'example'
    for _, f in ipairs{ 'shared/buildings', 'shared/options', 'presets/greatlake', 'presets/example', 'world/start' } do dofile(root .. '/' .. f .. '.lua') end
    AddWorldStep('ground', function() end) AddWorldStep('ground', function() end)
    local w = { size = 6144, seed = 5, save = function() end, load = function(_, k) return laid and k == 'rails' and {} or nil end }
    for _, s in ipairs(steps) do s[2](w) end
    print = real
    check(#said == (laid and 0 or 1) and (laid or said[1]:find('d8-rails.World.Enabled true', 1, true)), (laid and 'a map with its railway says nothing about it (%s)' or 'a map without its railway says once what it needs (%s)'):format(tostring(said[1])))
end
NEW.all = true
local said, asked, _, why = World(NEW, 'vanilla', 8192)
check(#asked == 0 and #said == 1 and said[1]:find('the game makes its own world', 1, true), ('vanilla asks nothing at all, in no step (%s)'):format(tostring(why or asked[1] or said[2] or said[1])))
real((bad == 0 and 'ALL PASSED' or 'FAILED') .. (' (%d good, %d bad)'):format(good, bad))
os.exit(bad == 0 and 0 or 1)
