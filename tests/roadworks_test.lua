-- luajit tests/roadworks_test.lua resources/d8-world [<streets.lua> <roads.lua> [<railcrossings.lua>]]: the places where people were at work, in a small made-up town and on a road, or in
-- the files of a real world written as Lua. Is one lane always free, does nothing stand in anything else, do the signs look at who comes, are they away from side streets, crossings,
-- bridges and exits, is what was dug up inside what is shut, does nothing else of the street stand there, do wrecks keep away, and is it the same for the same seed?
-- `names` prints the blocks that are used. Sizes: tests/block_sizes.lua.
local root, streetfile, roadfile, railfile = arg[1] or 'resources/d8-world', arg[2], arg[3], arg[4]
local here = arg[0]:match('^(.*)/') or '.'
local abs, max, min, sqrt, floor, sin, cos = math.abs, math.max, math.min, math.sqrt, math.floor, math.sin, math.cos
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end

if streetfile == 'names' then
    Config = {} function WorldSettings() return { streets = 'own' } end function AddWorldStep() end
    dofile(root .. '/shared/own.lua') dofile(root .. '/shared/sizes.lua')
    dofile(root .. '/world/roadworks.lua')
    local seen, list = {}, {}
    for _, p in pairs(Roadworks.Settings.Pieces) do for _, b in ipairs(p) do for _, n in ipairs(Roadworks.Settings.Words[b[1]] or { b[1] }) do if not seen[n] then seen[n] = true list[#list + 1] = n end end end end
    table.sort(list) print(table.concat(list, ' ')) os.exit(0)
end
local size = dofile(here .. '/block_sizes.lua')        -- { x0, x1, z0, z1, high, stands on a slope, may stand askew }

-- ---- a world for the scripts ----

local steps
function AddWorldStep(name, f) steps[name] = steps[name] or {} table.insert(steps[name], f) end
local quiet = print
local function Load(names, config)
    steps = {}
    dofile(root .. '/config.default.lua') dofile(root .. '/shared/own.lua') dofile(root .. '/shared/options.lua')
    for _, p in ipairs{ 'greatlake', 'green-island', 'heartland', 'vanilla' } do dofile(root .. '/presets/' .. p .. '.lua') end
    Config.Preset = 'greatlake'
    if config ~= nil then Config.Roadworks = config end
    Street, StreetRules, Roadworks = nil, nil, nil
    for _, f in ipairs(names) do dofile(root .. '/' .. f .. '.lua') end
end
local SCRIPTS = { 'shared/city', 'shared/sizes', 'shared/streets', 'shared/strips', 'world/city', 'world/furniture', 'world/roadworks', 'world/wrecks' }

local streets, roads, rails
if streetfile then
    streets, roads, rails = function() return dofile(streetfile) end, function() return dofile(roadfile) end, railfile and function() return dofile(railfile) end or nil
else        -- two towns of 5 x 5 squares, and one of each kind of road
    Load{ 'shared/city', 'shared/streets', 'shared/strips', 'world/city', 'world/streets' }
    local T, squares, file, town = 150, nil, nil, {}
    local w = { seed = 77 }
    for n = 0, 1 do
        local at, X, Z = {}, -300 + n * 3000, 450
        squares = {}
        for i = 0, 4 do for j = 0, 4 do local q = { x = X + i * T, y = 60, z = Z + j * T, own = true, district = (i == 2 and j == 2) and 'downtown' or 'residential' } at[i .. ',' .. j] = q squares[#squares + 1] = q end end
        for i = 0, 4 do for j = 0, 4 do for name, o in pairs{ north = at[i .. ',' .. j + 1] or false, south = at[i .. ',' .. j - 1] or false, east = at[i + 1 .. ',' .. j] or false, west = at[i - 1 .. ',' .. j] or false } do if o then at[i .. ',' .. j][name] = 'street' end end end end
        town[n + 1] = { id = n + 1, type = 'town', x = X + 2.5 * T, z = Z + 2.5 * T, squares = squares }
    end
    function w:laid() return {} end function w:towns() return town end function w:tile() return true end function w:save(name, t) if name == 'streets' then file = t end end
    function w:load() return file end function w:buildings() return {} end function w:shape() end function w:paint() end function w:clear() end function w:biome() return 'forest' end
    print = function() end for _, f in ipairs(steps.towns) do f(w) end print = quiet
    local function Long(kind, n, x, z, more) local r = { kind = kind, line = {} } for k = 0, n do r.line[#r.line + 1], r.line[#r.line + 2], r.line[#r.line + 3] = x + k * 0.4, 61.1, z + k * 8 end for k, v in pairs(more or {}) do r[k] = v end return r end
    streets = function() return file end
    roads = function() return { version = 2, lane = 150, taper = 40, roads = { Long('highway', 1500, 3000, 9000, { exits = { { at = 2000, way = 1, side = 1 }, { at = 5000, way = -1, side = -1 } }, bridges = { { from = 7000, to = 7200 } } }),
        Long('provincial', 1500, 3400, 9000, { first = 'town', last = 'round' }), Long('village', 500, 3800, 9000) } } end
end

--- Runs the step 'ground' of furniture, roadworks and wrecks: { blocks, the saved file, streets, roads }.
local function World(seed, config)
    Load(SCRIPTS, config)
    local s, r, made, saved = streets(), roads(), {}, nil
    if not s.ready then s.ready = true Street.Ready(s.streets) end
    local file = s
    function Street.Plan() return file.streets, file.greens end
    local w = { seed = seed }
    function w:load(name) if name == 'roads' then return r elseif name == 'railcrossings' then return rails and rails() or error('not there') end end
    function w:save(name, t) assert(name == 'roadworks') saved = t end
    function w:block(o) made[#made + 1] = o return 1 end
    function w:buildings() return {} end
    function w:biome() return 'forest' end
    print = function(...) if tostring((...)):find('^roadworks:') and config == nil then quiet('     ' .. tostring((...)):sub(1, 400)) end end
    for _, f in ipairs(steps.ground) do f(w) end
    print = quiet
    return made, saved, s.streets, r
end
local made, saved, all, file = World(77)
local C = Roadworks.Settings
check(saved and #saved.streets > 0 and #saved.roads > 0, ('%d places in towns and %d on roads'):format(saved and #saved.streets or 0, saved and #saved.roads or 0))
if not saved then os.exit(1) end

-- ---- every place ----

local function Cells(b)         -- the metres a block takes: x0, x1, z0, z1
    local s = size[b.name]
    if not s then return end
    local q = floor(b.yaw / 90 + 0.5) % 4
    local x0, x1, z0, z1 = s[1], s[2], s[3], s[4]
    for _ = 1, q do x0, x1, z0, z1 = z0, z1, -x1, -x0 end
    return b.x + x0, b.x + x1 + 1, b.z + z0, b.z + z1 + 1
end
local at = {}
for _, b in ipairs(made) do local k = floor(b.x / 64) * 65536 + floor(b.z / 64) at[k] = at[k] or {} table.insert(at[k], b) end
local function Near(x, z, r) local out = {} for cx = floor((x - r) / 64), floor((x + r) / 64) do for cz = floor((z - r) / 64), floor((z + r) / 64) do for _, b in ipairs(at[cx * 65536 + cz] or {}) do if abs(b.x - x) < r and abs(b.z - z) < r then out[#out + 1] = b end end end end return out end

local EDGE = { highway = { [1] = 13, [-1] = -13 }, provincial = { [1] = 5.5, [-1] = -0.5 } }
local FREE = { highway = { 2, 13 }, provincial = { -0.5, 5.5 } }        -- what cars drive on, in the way of who drives there
local unknown, narrow, least, inside, wrongway, strips, beyond, strange, count, used = {}, 0, 99, 0, 0, 0, 0, 0, 0, {}
local first = {}
local function One(o, At, edge, lanes, long, what)
    local piece = C.Pieces[o.piece]
    used[o.piece] = (used[o.piece] or 0) + 1
    local x, z, h = At(o.at)
    local mine, others = {}, {}
    -- the blocks of this place: those of the piece at their metres
    local wants = {}
    -- on a narrow road it lies further over the kerb, so a truck gets past
    local over = max(0, (piece.wide or 3) + Sizes.Free + 0.3 - (lanes[2] - lanes[1]))
    for _, b in ipairs(piece) do
        local px, pz, ph = At(o.at + o.way * b[3])
        local side = edge - o.way * (b[2] > 0 and b[2] - over or b[2])
        wants[#wants + 1] = { b, floor(px + cos(ph) * side), floor(pz - sin(ph) * side), ph, px, pz }
    end
    for _, b in ipairs(Near(x, z, 90)) do
        local hit
        for _, q in ipairs(wants) do if q[2] == b.x and q[3] == b.z and not q.done then
            for _, n in ipairs(C.Words[q[1][1]] or { q[1][1] }) do if n == b.name then hit = q end end
            if hit then break end
        end end
        if hit then hit.done = true mine[#mine + 1] = { b, hit } else others[#others + 1] = b end
    end
    if #mine ~= #piece then strange = strange + 1 first.strange = first.strange or ('%s at %d, %d: %d of %d blocks'):format(o.piece, x, z, #mine, #piece) end
    count = count + #mine
    -- where the metres of a block lie: metres to the right of the line and along it
    local function Aside(b)
        local x0, x1, z0, z1 = Cells(b)
        if not x0 then unknown[b.name] = true return 0, 0, 0, 0 end
        local a0, a1, m0, m1 = 1e9, -1e9, 1e9, -1e9
        for _, p in ipairs{ { x0, z0 }, { x1, z0 }, { x0, z1 }, { x1, z1 } } do
            local dx, dz = p[1] - x, p[2] - z
            local a, m = dx * cos(h) - dz * sin(h), dx * sin(h) + dz * cos(h)
            a0, a1, m0, m1 = min(a0, a), max(a1, a), min(m0, m), max(m1, m)
        end
        return a0, a1, m0, m1
    end
    -- a free lane beside it, at every half metre
    local free = {}
    for _, t in ipairs(mine) do
        local _, _, m0, m1 = Aside(t[1])
        -- as wide as its model is (shared/sizes.lua), from the middle of its own metre
        -- and across the road as it runs there
        local ph = t[2][4]
        local dx, dz = t[1].x + 0.5 - t[2][5], t[1].z + 0.5 - t[2][6]
        local a0, a1 = Sizes.Across(t[1].name, t[1].yaw, ph)
        local mid = dx * cos(ph) - dz * sin(ph)
        a0, a1 = mid + a0, mid + a1
        for m = floor(m0 * 2), floor(m1 * 2) do
            local v = o.way > 0 and a0 - lanes[1] or lanes[2] - a1              -- from the far side of the lanes to the first thing
            if t[2][1][2] > 0 then free[m] = min(free[m] or 99, v) end
        end
        for _, u in ipairs(mine) do if u ~= t then
            local p0, p1, p2, p3 = Cells(t[1]) local q0, q1, q2, q3 = Cells(u[1])
            if p0 and q0 and p0 < q1 and p1 > q0 and p2 < q3 and p3 > q2 then inside = inside + 1 first.inside = first.inside or ('%s: %s in %s at %d, %d'):format(o.piece, t[1].name, u[1].name, t[1].x, t[1].z) end
        end end
        -- it looks at who comes: against the way of who drives there
        local want = (math.deg(t[2][4]) + (o.way > 0 and 180 or 0) + (t[2][1][4] or 0)) % 360
        if abs((t[1].yaw - want + 180) % 360 - 180) > 9 then wrongway = wrongway + 1 first.wrongway = first.wrongway or ('%s: %s at %d, %d: %d and not %d'):format(o.piece, t[1].name, t[1].x, t[1].z, t[1].yaw, want) end
    end
    for m, v in pairs(free) do least = min(least, v) if v < Sizes.Free - 0.02 then narrow = narrow + 1 first.narrow = first.narrow or ('%s at %d, %d: %.2f m'):format(o.piece, x, z, v) end end
    -- nothing else of the street between its first and last block, on what is shut
    for _, b in ipairs(others) do
        local dx, dz = b.x + 0.5 - x, b.z + 0.5 - z
        local a, m = dx * cos(h) - dz * sin(h), dx * sin(h) + dz * cos(h)
        if m > o.from - o.at - 0.5 and m < o.to - o.at + 0.5 and o.way * (edge - a) > 0 and o.way * (edge - a) < (piece.wide or 3) + 0.5 then beyond = beyond + 1 first.beyond = first.beyond or ('%s at %d, %d in %s'):format(b.name, b.x, b.z, o.piece) end
    end
    -- what was dug up: inside what is shut, in metres of the line
    for _, s in ipairs(o.strips) do
        local a, b = o.way * (edge - s[4]), o.way * (edge - s[5])
        if min(a, b) < 0 or max(a, b) > (piece.wide or 3) or s[2] < o.from - 0.01 or s[3] > o.to + 0.01 or s[2] >= s[3] or s[4] >= s[5] or o.from < 0 or o.to > long then strips = strips + 1 first.strips = first.strips or o.piece end
    end
end
local mouths, humps = 0, 0
for _, o in ipairs(saved.streets) do
    local st = all[o.street]
    local inner = st.k.side[o.way].inner
    One(o, function(m) return Street.At(st.line, m) end, o.way * inner, { -st.k.side[-1].inner, st.k.side[1].inner }, st.line.length, 'street')
    for _, m in ipairs(st.mouths) do if o.to > m.from and o.from < m.to then mouths = mouths + 1 end end
    for _, s in ipairs(Street.Humps(st)) do if s > o.from and s < o.to then humps = humps + 1 end end
end
local close, level = 0, 0
for _, o in ipairs(saved.roads) do
    local r = file.roads[o.road]
    local line, n, s = r.line, floor(#r.line / 3), { 0 }
    for i = 2, n do s[i] = s[i - 1] + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
    local function At(m)
        for i = 2, n do if s[i] >= m or i == n then
            local t, dx, dz = (m - s[i - 1]) / (s[i] - s[i - 1]), line[i * 3 - 2] - line[i * 3 - 5], line[i * 3] - line[i * 3 - 3]
            return line[i * 3 - 5] + dx * t, line[i * 3 - 3] + dz * t, math.atan2(dx, dz), line[i * 3 - 4] + (line[i * 3 - 1] - line[i * 3 - 4]) * t
        end end
    end
    local lanes = FREE[r.kind]
    if r.kind == 'highway' and o.way < 0 then lanes = { -13, -2 } end
    One(o, At, EDGE[r.kind][o.way], lanes, s[n], r.kind)
    for _, b in ipairs(r.bridges or {}) do if o.to > b.from - 40 and o.from < b.to + 40 then close = close + 1 end end
    for _, e in ipairs(r.exits or {}) do if o.to > min(e.at, e.at + e.way * file.lane) - 60 and o.from < max(e.at, e.at + e.way * file.lane) + 60 then close = close + 1 end end
    if o.from < 40 or o.to > s[n] - 40 then close = close + 1 end
    local _, _, _, y = At(o.at) if abs(y - floor(y + 0.5)) > 0.25 then level = level + 1 end
    -- wrecks near it
    for _, b in ipairs(Near(o.x, o.z, 100)) do if b.name:find('cars') or b.name:find('Wreck') or b.name:find('burnt') or b.name:find('Truck') then
        local best = 1e9 for m = o.from, o.to, 2 do local x, z = At(m) best = min(best, sqrt((b.x - x) ^ 2 + (b.z - z) ^ 2)) end
        if best < 28 then close = close + 1 first.close = first.close or ('%s at %d, %d'):format(b.name, b.x, b.z) end
    end end
end
local t = {} for name, k in pairs(used) do t[#t + 1] = name .. ' ' .. k end table.sort(t)
local u = {} for name in pairs(unknown) do u[#u + 1] = name end
check(#u == 0, 'the size of every block is known ' .. table.concat(u, ' '))
check(strange == 0, ('%d blocks, all in their place: %s; first: %s'):format(count, table.concat(t, ', '), first.strange or '-'))
check(narrow == 0, ('always %.2f m or more of the lanes free beside it; first: %s'):format(least, first.narrow or '-'))
check(inside == 0, ('%d stand in each other; first: %s'):format(inside, first.inside or '-'))
check(wrongway == 0, ('%d look the wrong way; first: %s'):format(wrongway, first.wrongway or '-'))
check(beyond == 0, ('%d other things stand where it is shut; first: %s'):format(beyond, first.beyond or '-'))
check(strips == 0, ('%d strips outside what is shut; first: %s'):format(strips, first.strips or '-'))
check(mouths == 0 and humps == 0, ('%d over a side street, %d over a hump'):format(mouths, humps))
check(close == 0 and level == 0, ('%d too near a bridge, an exit, an end or a wreck, %d where the ground is not at a whole metre; first: %s'):format(close, level, first.close or '-'))

-- ---- settings ----

local function Text(list) local t = {} for _, b in ipairs(list) do t[#t + 1] = ('%s %d %d %d'):format(b.name, b.x, b.z, floor(b.yaw or 0)) end return table.concat(t, '\n') end
check(Text(made) == Text((World(77))), 'the same seed gives the same')
check(Text(made) ~= Text((World(78))), 'another seed gives another')
local off, nofile = World(77, false)
local cones = 0 for _, b in ipairs(off) do if b.name == 'coneConstruction' or b.name == 'signRoadWork' then cones = cones + 1 end end
check(not nofile and cones == 0, 'Config.Roadworks = false: none, and no file')
local _, none = World(77, { Town = 0, Land = 0 })
check(not none, 'Town = 0 and Land = 0: none')
local _, more = World(77, { Town = 1000, Pieces = { trench = false, own = { on = { 'main', 'village', 'residential' }, wide = 2, { 'cone', 1, 0 } } } })
local own, trench = 0, 0 for _, o in ipairs(more and more.streets or {}) do if o.piece == 'own' then own = own + 1 elseif o.piece == 'trench' then trench = trench + 1 end end
check(more and #more.streets > #saved.streets and own > 0 and trench == 0, ('Town = 1000 and a piece of your own: %d places in towns, %d of them that one, none of the one that is off'):format(more and #more.streets or 0, own))

print(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
