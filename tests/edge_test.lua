-- luajit tests/edge_test.lua <folder of d8-world>: the rim over time, with a stand-in for the server.
local root = arg[1] or 'resources/d8-world'
local rim = { on = true, warn = true, seconds = 3, recover = 1, harm = 10, rise = 0, warning = 2 }
local said, hurt, handlers, thread = {}, 0, {}, nil
local depth, to, place = 0, 500, { x = 0, y = 50, z = 0 }
local biomes
function WorldSettings() return { rim = rim, biomes = biomes }, 'heartland' end
function HowDeadly() return depth end
function ToRim() return to end
Config = { Texts = { near = 'near', deadly = 'deadly {seconds}', late = 'late' } }
function GetPlayers() return { 7, 1 } end
function GetPlayer(s) return s == 1 and { source = 1, position = place } or { source = s } end   -- 7 is still coming in
function GetPlayerSteamId(s) return 'steam' .. s end
function IsPlayerDowned() return false end
function DamagePlayer(s, n) assert(s == 1) hurt = hurt + n end
function Notify(s, text) said[#said + 1] = text end
function TriggerClientEvent() end function RegisterNetEvent() end
function AddEventHandler(n, f) handlers[n] = f end
function CreateThread(f) thread = coroutine.create(f) end
function Wait() coroutine.yield() end
local real, told = print, {}
local function Start() told, thread, print = {}, nil, function(s) told[#told + 1] = s end dofile(root .. '/shared/own.lua') dofile(root .. '/server/edge.lua') print = real end
local made
function MadeHere() return made end
Start() assert(not thread and #told == 0, 'FAIL a world of somebody else: ' .. tostring(told[1]))
biomes, rim.anywhere = {}, true
Start() assert(thread and #told == 1 and told[1]:find('only the deadly rim', 1, true), 'FAIL the rim in a world of somebody else, when it is asked: ' .. tostring(told[1]))
rim.anywhere = nil
Start() assert(not thread and #told == 1 and told[1]:find('stays as it is', 1, true), 'FAIL a world of somebody else says so: ' .. tostring(told[1]))
print('ok a world that was made without d8-world stays as it is')
made = { version = 1, preset = 'heartland', towns = {} }
Start() assert(thread and #told == 1 and told[1]:find('not finished', 1, true) and told[1]:find('day8_worldStepSeconds 600', 1, true), 'FAIL a world whose making was cut off says so: ' .. tostring(told[1]))
made.done = true
Start() assert(thread and #told == 0, 'FAIL a finished world says nothing: ' .. tostring(told[1]))
print('ok a world whose making was cut off says so at every start, a finished one says nothing')
made = {}
Start() assert(thread and #told == 0)
local function seconds(n) for _ = 1, n do assert(coroutine.resume(thread)) assert(coroutine.status(thread) == 'suspended', 'the rim stopped') end end
local function check(ok, what) if not ok then error('FAIL ' .. what, 0) end print('ok ' .. what) end
seconds(3) check(#said == 0 and hurt == 0, 'nothing is said or done far from the rim')
to = 20 seconds(2) check(said[1] == 'near' and #said == 1, 'one warning near the rim')
depth = 0.5 seconds(3) check(said[2] == 'deadly 3' and hurt == 0, 'the time runs, no harm yet')
seconds(2) check(said[3] == 'late' and hurt == 20, 'harm every second when the time is up')
depth, to = 0, 500 seconds(3) check(hurt == 20, 'no harm outside the rim')
local was = GetPlayer; GetPlayer = function(s) if s == 7 then error('trouble') end return was(s) end
depth = 0.5 seconds(8) check(hurt > 20, 'trouble with one player leaves the rim working for the others')
