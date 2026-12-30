-- For the tests: made-up towns, and both steps of the streets for one of them with a stand-in for the world step.
-- local Town, Make, Pieces = dofile('tests/towns.lua')(root)          with settings of config.lua: (root, { Streets = { ... } })
return function(root, own)
local sin, cos, sqrt, abs, floor, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.max, math.min, math.pi

local steps = {}
function AddWorldStep(name, f) steps[name] = steps[name] or {} table.insert(steps[name], f) end
dofile(root .. '/config.default.lua')
dofile(root .. '/shared/own.lua')
dofile(root .. '/shared/options.lua')
for _, p in ipairs{ 'greatlake', 'green-island', 'heartland', 'vanilla' } do dofile(root .. '/presets/' .. p .. '.lua') end
Config = Config or {}
Config.Preset = 'greatlake'
for k, v in pairs(own or {}) do Config[k] = v end
for _, f in ipairs{ 'shared/city', 'shared/sizes', 'shared/streets', 'shared/strips', 'world/city', 'world/ends', 'world/streets', 'world/furniture', 'world/wall' } do dofile(root .. '/' .. f .. '.lua') end
local T = 150

--- A town of columns by rows squares with a road from outside at each of its sides: { kind, side, column or row, begins there }.
local function Town(kind, columns, rows, roads, seed)
    local at, squares, laid = {}, {}, {}
    local X, Z = -300, 450
    for i = 0, columns - 1 do for j = 0, rows - 1 do
        local edge = i == 0 or j == 0 or i == columns - 1 or j == rows - 1
        local middle = i == floor(columns / 2) and j == floor(rows / 2)
        local q = { x = X + i * T, y = 60, z = Z + j * T, own = true, district = middle and (kind == 'countrytown' and 'countrytown' or 'downtown') or edge and (kind == 'countrytown' and 'countryresidential' or 'residential') or 'commercial' }
        at[i .. ',' .. j] = q squares[#squares + 1] = q
    end end
    for i = 0, columns - 1 do for j = 0, rows - 1 do
        local q = at[i .. ',' .. j]
        for name, o in pairs{ north = at[i .. ',' .. j + 1] or false, south = at[i .. ',' .. j - 1] or false, east = at[i + 1 .. ',' .. j] or false, west = at[i - 1 .. ',' .. j] or false } do if o then q[name] = 'street' end end
    end end
    local WAY = { north = { 0, 1 }, south = { 0, -1 }, east = { 1, 0 }, west = { -1, 0 } }
    for _, r in ipairs(roads) do
        local dx, dz = WAY[r[2]][1], WAY[r[2]][2]
        local i, j = dx > 0 and columns - 1 or dx < 0 and 0 or r[3], dz > 0 and rows - 1 or dz < 0 and 0 or r[3]
        local q = at[i .. ',' .. j]
        q[r[2]] = 'road'
        local x, z, l = q.x + T / 2 + dx * T / 2, q.z + T / 2 + dz * T / 2, {}
        for k = 0, 40 do local m = (r[4] and k or 40 - k) * 5 l[#l + 1], l[#l + 2], l[#l + 3] = x + dx * m, 60, z + dz * m end
        laid[#laid + 1] = { kind = r[1], line = l }
    end
    return { town = { id = 1, type = kind, x = X + columns * T / 2, z = Z + rows * T / 2, squares = squares }, laid = laid, seed = seed }
end

--- Both steps for one town: what they asked for. older: a Day8Core that knows no names of buildings in w:tile.
local function Make(world, older)
    local out = { plots = {}, parts = {}, blocks = {}, files = {}, shapes = {}, paths = {}, tiles = 0 }
    local size = {}         -- of the parts before large buildings, as they stand with their front to the north or south
    for _, court in pairs(City.Rules() and City.Rules().courts or {}) do for _, p in ipairs(court.parts or {}) do size[p[1]] = { p[4], p[5] } end end
    local w = { seed = world.seed }
    function w:laid() return world.laid end
    function w:towns() return world.towns or { world.town } end
    function w:tile(t)
        for _, p in ipairs(older and t.plots or {}) do if p.name then error('tile: a plot has no field name') end end
        out.tiles = out.tiles + 1
        for _, p in ipairs(t.plots or {}) do out.plots[#out.plots + 1] = { x = p.x, z = p.z, width = p.size or p.width, depth = p.size or p.depth, front = p.front, name = p.name } end
        for _, p in ipairs(t.parts or {}) do
            local s = size[p.name] or { 3, 3 }
            if p.front == 'east' or p.front == 'west' then s = { s[2], s[1] } end
            out.parts[#out.parts + 1] = { name = p.name, x = p.x, z = p.z, width = s[1], depth = s[2], front = p.front }
        end
    end
    function w:save(name, t) out.files[name] = t end
    function w:load(name) return out.files[name] or name == 'rails' and world.rails or nil end
    function w:buildings()
        local list = {}
        for i, p in ipairs(out.plots) do list[i] = { kind = 'building', x = p.x, z = p.z, width = p.width, depth = p.depth } end
        for _, p in ipairs(out.parts) do list[#list + 1] = { kind = 'part', x = p.x, z = p.z, width = p.width, depth = p.depth } end
        return list
    end
    function w:block(b)
        if world.lacks and b.name == world.lacks then error("world/x.lua:(1,2): block: the game has no block '" .. b.name .. "'") end
        out.blocks[#out.blocks + 1] = b
    end
    function w:biome(x, z) return world.biome and world.biome(x, z) or 'forest' end
    function w:shape(s) out.shapes[#out.shapes + 1] = s end
    function w:paint(p) if p.strips and p.strips[1].surface ~= 'asphalt' and p.strips[1].surface ~= 'concrete' then out.paths[#out.paths + 1] = p end end
    --- Level under the town and 20 metres around it; from there a hill in the east, and a lake in the south.
    local x0, z0, x1, z1 = 1e9, 1e9, -1e9, -1e9
    for _, q in ipairs(world.town.squares) do x0, z0, x1, z1 = min(x0, q.x), min(z0, q.z), max(x1, q.x + 150), max(z1, q.z + 150) end
    function w:height(x) return 60 + max(0, x - x1 - 20) * 0.6 end
    function w:water(_, z) return z < z0 - 25 and 59 or nil end
    function w:clear() end
    for _, name in ipairs{ 'towns', 'ground' } do for _, f in ipairs(steps[name]) do f(w) end end
    out.streets = Street.Plan(w)
    out.lines = {}
    Street.Boxes(out.streets, Street.Rules().lower, function(places, boxes) out.lines[#out.lines + 1] = { places, boxes } end)
    return out
end

--- Every piece of those kinds over every stretch of its line: each(what, x, z of its begin, its way, from, to in metres from there, its middle and width at both)
local function Pieces(out, kinds, each)
    for _, l in ipairs(out.lines) do
        local p, at = l[1], 0
        for i = 1, #p - 7, 4 do
            local dx, dz = p[i + 4] - p[i], p[i + 6] - p[i + 2]
            local long = sqrt(dx * dx + dz * dz)
            for _, b in ipairs(l[2]) do
                if kinds[b.what] then
                    local from, to = max(b.from, at), min(b.to, at + long)
                    if to - from > 0.01 then
                        local function mix(a, c, m) return a + ((c or a) - a) * (m - b.from) / max(1e-6, b.to - b.from) end
                        each(b.what, p[i], p[i + 2], dx / long, dz / long, from - at, to - at, mix(b.x, b.x2, from), mix(b.width, b.width2, from), mix(b.x, b.x2, to), mix(b.width, b.width2, to))
                    end
                end
            end
            at = at + long
        end
    end
end

return Town, Make, Pieces
end
