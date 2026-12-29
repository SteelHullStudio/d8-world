-- luajit tests/wrecks_test.lua <folder of d8-world> <roads.lua> [railcrossings.lua]: the wrecks of world/wrecks.lua and the litter of
-- shared/roadside.lua on the roads of a real world (day8_roads.json as a Lua table), with a stand-in for the world step.
if jit then jit.off() jit.flush() end
local root, roadsFile, crossFile = arg[1] or 'resources/d8-world', arg[2], arg[3]
if not roadsFile then print('This one needs a world: the day8_roads.json of a finished world, written as a Lua table. Nothing was tested.') return end
local step
function AddWorldStep(name, f) if name == 'ground' then step = f end end
dofile(root .. '/shared/own.lua') dofile(root .. '/shared/sizes.lua') dofile(root .. '/world/wrecks.lua')
dofile(root .. '/shared/roadside.lua')
local file = dofile(roadsFile)
local crossings = crossFile and dofile(crossFile) or {}
local placed = {}
local w = { seed = 1, block = function(_, b) placed[#placed + 1] = b return 0 end, load = function(_, name) return name == 'roads' and file or name == 'railcrossings' and crossings or nil end, buildings = function() return {} end }
step(w)
local fails = 0
local function check(ok, what) if not ok then fails = fails + 1 print('FAIL ' .. what) else print('ok   ' .. what) end end

-- every road: its metres, to find where each block lies
local function measure(line) local at, n = { 0 }, math.floor(#line / 3) for i = 2, n do at[i] = at[i - 1] + math.sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end return at end
local function where(r, at, x, z)
    local best, m, side = 1e18, 0, 0
    for i = 2, #at do
        local ax, az = r.line[i * 3 - 5], r.line[i * 3 - 3]
        local dx, dz = r.line[i * 3 - 2] - ax, r.line[i * 3] - az
        local l = dx * dx + dz * dz
        local t = l > 0 and math.max(0, math.min(1, ((x - ax) * dx + (z - az) * dz) / l)) or 0
        local d = (ax + dx * t - x) ^ 2 + (az + dz * t - z) ^ 2
        if d < best then best, m = d, at[i - 1] + math.sqrt(l) * t side = (x - ax) * dz - (z - az) * dx end
    end
    return m, math.sqrt(best) * (side >= 0 and 1 or -1)
end
local cars, bits, onBridge, inBoth, lanes = 0, 0, 0, 0, 0
local measured = {}
for _, r in ipairs(file.roads) do measured[r] = measure(r.line) end
for _, b in ipairs(placed) do
    local big = b.name:find('Helper') or b.name:find('Sedan') or b.name:find('Semi')
    if big then cars = cars + 1 else bits = bits + 1 end
    if big then
        local cx, cz = b.x + 0.5, b.z + 0.5
        local seenLanes = {}
        for _, r in ipairs(file.roads) do
            if r.kind == 'highway' or r.kind == 'provincial' then
                local m, x = where(r, measured[r], cx, cz)
                if math.abs(x) < 20 then
                    for _, br in ipairs(r.bridges or {}) do if m > br.from - 30 and m < br.to + 30 then onBridge = onBridge + 1 end end
                    -- the lanes of each way: highway 2..10 right / -10..-2 left, provincial -0.5..2.5 and 2.5..5.5
                    if r.kind == 'highway' and math.abs(x) > 2.2 and math.abs(x) < 9.8 then lanes = lanes + 1 seenLanes[(x > 0 and 1 or -1) * (math.abs(x) < 6 and 1 or 2)] = true end
                    if r.kind == 'provincial' and x > -0.3 and x < 5.3 then lanes = lanes + 1 seenLanes[x < 2.5 and -1 or 1] = true end
                end
            end
        end
        if (seenLanes[1] and seenLanes[2]) or (seenLanes[-1] and seenLanes[-2]) or (seenLanes[-1] and seenLanes[1] and not seenLanes[2]) then inBoth = inBoth + 1 end
    end
end
local km = 0
for _, r in ipairs(file.roads) do if r.kind == 'highway' or r.kind == 'provincial' then km = km + measured[r][#measured[r]] / 1000 end end
print(('%d blocks: %d wrecks and lorries, %d tyres and boxes, on %.1f km of highway and provincial road (%.1f wrecks a km); %d in a lane'):format(#placed, cars, bits, km, cars / km, lanes))
check(#placed > 0 and #placed < 60000 * 0.1, 'a tenth or less of the 60,000 blocks a world may have')
check(onBridge == 0, 'no wreck on a bridge or within 30 m of it: ' .. onBridge)
check(inBoth == 0, 'no wreck closes every lane of one way: ' .. inBoth)
-- the lorries: one before every exit that leaves, never near a slip road
local lorries, offs, blocked = 0, 0, 0
for _, r in ipairs(file.roads) do for _, e in ipairs(r.exits or {}) do if e.off then offs = offs + 1 end end end
for _, b in ipairs(placed) do
    if b.name:find('Semi') then
        lorries = lorries + 1
        for _, r in ipairs(file.roads) do
            if r.kind == 'slip' then
                local _, x = where(r, measure(r.line), b.x + 0.5, b.z + 0.5)
                if math.abs(x) < 6 then blocked = blocked + 1 end
            end
        end
    end
end
print(('lorries: %d for %d exits that leave'):format(lorries, offs))
check(lorries > 0 and lorries <= offs, 'a lorry at most at every exit that leaves')
check(blocked == 0, 'no lorry within 6 m of a slip road: ' .. blocked)
local again = {} w.block = function(_, b) again[#again + 1] = b return 0 end step(w)
local same = #again == #placed
for i = 1, math.min(#again, #placed) do if again[i].x ~= placed[i].x or again[i].z ~= placed[i].z or again[i].name ~= placed[i].name then same = false end end
check(same, 'the same blocks every time (from the place, not from chance)')
-- litter: props a km, the way a game counts them
local props, rows, good = 0, 0, true
for _, r in ipairs(file.roads) do
    for _, t in ipairs(Roadside.Of(r)) do
        rows = rows + 1
        local gaps = 0 for _, m in ipairs(t.models) do if m == '' then gaps = gaps + 1 end end
        props = props + ((t.to - t.from) / t.every + 1) * (1 - gaps / #t.models)
        if not (#t.models <= 16 and t.every >= 0.5 and t.scatter.aside <= 50) then good = false end
    end
end
check(good, 'every row of litter is one PlaceTrackLine takes')
print(('litter: %d rows, about %.0f pieces in the world'):format(rows, props))
-- how much work: Lua instructions (with the compiler off, a hook every 1000), the most for one stretch of Roadside.Stretch
if jit then jit.off() end
local count = 0
local function counted(f) count = 0 debug.sethook(function() count = count + 1000 end, '', 1000) f() debug.sethook() return count end
local worst, all = 0, 0
for _, r in ipairs(file.roads) do
    local total = 0 for i = 4, #r.line - 2, 3 do total = total + math.sqrt((r.line[i] - r.line[i - 3]) ^ 2 + (r.line[i + 2] - r.line[i - 1]) ^ 2) end
    local n = counted(function() Roadside.Stretch(file, r, 0, total, function(m) return m end, {}) end)
    worst, all = math.max(worst, n), all + n
end
local plan = counted(function() WreckPlan(file, crossings.crossings or crossings) end)
print(('instructions: Roadside.Stretch at most %d for one road (all roads %d), WreckPlan %d for the whole world'):format(worst, all, plan))
check(worst < 200000, 'one road of litter stays far under the 2,000,000 instructions a script may run without Wait')
check(plan < 1500000, 'the wrecks of the whole world stay under 2,000,000 instructions (a world step cannot wait)')
print(fails == 0 and 'ALL PASSED' or (fails .. ' FAILED'))
os.exit(fails == 0 and 0 or 1)
