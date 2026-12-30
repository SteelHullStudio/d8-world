-- luajit tests/gaps_test.lua resources/d8-world: no holes where a street goes under the pavement of another. The streets of made-up towns are drawn on
-- squares of 10 cm. A square with nothing on it, between two surfaces less than 60 cm apart, is a place where you look through the street at the ground;
-- where it is open to a strip of grass it is a wedge between a pavement and its kerb, and no hole. Measured with arithmetic of its own.
local root = arg[1] or 'resources/d8-world'
local ffi = require('ffi')
local floor, max, min, sqrt, sin, cos, pi = math.floor, math.max, math.min, math.sqrt, math.sin, math.cos, math.pi
local fails = 0
local function check(ok, what) if ok then print('ok   ' .. what) else fails = fails + 1 print('FAIL ' .. what) end end
local Town, Make = dofile((arg[0]:match('^(.*)/[^/]*$') or 'tests') .. '/towns.lua')(root)

local C, T, WIDE, NEAR = 0.1, 640, 0.6, 12          -- metres of a square, squares of a tile, metres a hole is wide at most, metres round a mouth to look
local tiles
local function Set(ix, iz)
    local tx, tz = floor(ix / T), floor(iz / T)
    local k = tx * 65536 + tz
    if not tiles[k] then tiles[k] = ffi.new('uint8_t[?]', T * T) end
    tiles[k][(iz - tz * T) * T + ix - tx * T] = 1
end
local function Get(ix, iz) local t = tiles[floor(ix / T) * 65536 + floor(iz / T)] return t and t[(iz % T) * T + ix % T] or 0 end

--- A shape of four corners, filled: every square with its middle in it, and 3 cm more, so that two that touch leave nothing between them.
local function Fill(q)
    local z0, z1 = 1e9, -1e9
    for i = 2, 8, 2 do z0, z1 = min(z0, q[i]), max(z1, q[i]) end
    for iz = floor(z0 / C), floor(z1 / C) do
        local z, a, b = (iz + 0.5) * C, 1e9, -1e9
        for i = 1, 4 do
            local n = i % 4 + 1
            local xa, za, xb, zb = q[2 * i - 1], q[2 * i], q[2 * n - 1], q[2 * n]
            if za > zb then xa, za, xb, zb = xb, zb, xa, za end
            if z >= za - 0.03 and z <= zb + 0.03 then
                local x = zb - za < 1e-6 and xb or xa + (xb - xa) * max(0, min(1, (z - za) / (zb - za)))
                a, b = min(a, x), max(b, x)
                if zb - za < 1e-6 then a, b = min(a, xa), max(b, xa) end
            end
        end
        for ix = floor((a - 0.03) / C + 0.5), floor((b + 0.03) / C - 0.5) do Set(ix, iz) end
    end
end

--- All that lies flat along a line of places { x, y, z, heading, ... }.
local function Draw(p, boxes)
    local n, at = #p / 4, { 0 }
    for i = 2, n do at[i] = at[i - 1] + sqrt((p[4 * i - 3] - p[4 * i - 7]) ^ 2 + (p[4 * i - 1] - p[4 * i - 5]) ^ 2) end
    for _, b in ipairs(boxes) do if not b.every and not b.foot and b.width > 0.03 then
        for i = 1, n - 1 do
            local from, to, long = max(b.from, at[i]), min(b.to, at[i + 1]), at[i + 1] - at[i]
            if to > from + 1e-4 and long > 1e-6 then
                local q = {}
                for e = 0, 1 do
                    local m = e == 0 and from or to
                    local t, u = (m - at[i]) / long, max(0, min(1, (m - b.from) / max(1e-6, b.to - b.from)))
                    local c, w = b.x + ((b.x2 or b.x) - b.x) * u, b.width + ((b.width2 or b.width) - b.width) * u
                    local h1, h2 = p[4 * i] * pi / 180, p[4 * i + 4] * pi / 180
                    local s, k = sin(h1) + (sin(h2) - sin(h1)) * t, cos(h1) + (cos(h2) - cos(h1)) * t
                    local x, z = p[4 * i - 3] + (p[4 * i + 1] - p[4 * i - 3]) * t, p[4 * i - 1] + (p[4 * i + 3] - p[4 * i - 1]) * t
                    local l, r = c - w / 2, c + w / 2
                    if e == 1 then l, r = r, l end
                    q[#q + 1], q[#q + 2], q[#q + 3], q[#q + 4] = x + k * l, z - s * l, x + k * r, z - s * r
                end
                Fill(q)
            end
        end
    end end
end

--- The holes round a place: square metres, and where the largest is.
local function Holes(x, z)
    local half, most, open = floor(NEAR / C), floor(WIDE / C + 0.5), {}
    local mx, mz = floor(x / C), floor(z / C)
    local function Key(ix, iz) return (ix - mx + half + 50) * 4096 + iz - mz + half + 50 end
    for iz = mz - half, mz + half do for ix = mx - half, mx + half do if Get(ix, iz) ~= 0 then
        for d = 0, 1 do
            local dx, dz = 1 - d, d
            if Get(ix + dx, iz + dz) == 0 then
                for k = 2, most + 1 do if Get(ix + dx * k, iz + dz * k) ~= 0 then
                    for m = 1, k - 1 do open[Key(ix + dx * m, iz + dz * m)] = true end
                    break
                end end
            end
        end
    end end end
    local sum, large, lx, lz = 0, 0, x, z
    for k in pairs(open) do if open[k] == true then
        local todo, n, wedge, px, pz = { k }, 0, 0, 0, 0
        open[k] = 1
        while #todo > 0 do
            local c = table.remove(todo)
            local ix, iz = floor(c / 4096) + mx - half - 50, c % 4096 + mz - half - 50
            n, px, pz = n + 1, px + ix, pz + iz
            for dx = -1, 1 do for dz = -1, 1 do
                local o = Key(ix + dx, iz + dz)
                if open[o] == true then open[o] = 1 todo[#todo + 1] = o
                elseif not open[o] and Get(ix + dx, iz + dz) == 0 then wedge = wedge + 1 end
            end end
        end
        if wedge < 2 and n > 3 then
            sum = sum + n * C * C
            if n * C * C > large then large, lx, lz = n * C * C, (px / n + 0.5) * C, (pz / n + 0.5) * C end
        end
    end end
    return sum, large, lx, lz
end

local function Look(name, world)
    local out = Make(world)
    tiles = {}
    for _, l in ipairs(out.lines) do Draw(l[1], l[2]) end
    local mouths, bent, sum, bad, most, where = 0, 0, 0, 0, 0, ''
    for _, st in ipairs(out.streets) do for _, m in ipairs(st.mouths) do if m.over then
        local x, z, h = Street.At(st.line, m.at)
        local _, _, h2 = Street.At(st.line, min(st.line.length, m.at + 6))
        mouths = mouths + 1
        if math.abs((h2 - h + pi) % (2 * pi) - pi) > 0.05 then bent = bent + 1 end
        local s, large, lx, lz = Holes(x, z)
        sum = sum + s
        if s > 0.1 then bad = bad + 1 end
        if large > most then most, where = large, (', the largest %.2f m2 at %.1f, %.1f'):format(large, lx, lz) end
    end end end
    check(mouths > 0 and bad == 0 and most < 0.1, ('%s: %d streets go under a pavement, %d of them in a bend, with %.2f m2 of holes%s'):format(name, mouths, bent, sum, bad > 0 and where or ''))
end

local quiet = print
print = function(s) if not tostring(s):match('^streets: ') then quiet(s) end end       -- not what the scripts themselves tell
Look('a village', Town('countrytown', 4, 3, { { 'provincial', 'east', 1, true }, { 'village', 'north', 2 } }, 23))
Look('another village', Town('countrytown', 3, 3, { { 'provincial', 'west', 0, true }, { 'village', 'north', 1 } }, 11))
Look('a town', Town('town', 3, 4, { { 'provincial', 'west', 1 }, { 'provincial', 'east', 2, true }, { 'highway', 'south', 1, true } }, 5))
Look('a city', Town('citybig', 5, 5, { { 'highway', 'west', 2, true }, { 'highway', 'east', 1 }, { 'provincial', 'north', 3 }, { 'provincial', 'south', 1, true } }, 77))
quiet(fails == 0 and 'ALL PASSED' or fails .. ' FAILED')
os.exit(fails == 0 and 0 or 1)
