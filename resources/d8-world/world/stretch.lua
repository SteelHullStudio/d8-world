-- A test stretch of road: a highway with an exit, a road over it on a bridge, a roundabout with a cycle ring on one side and a
-- crossing with traffic lights on the other. Config.Stretch = { x, y, z }: its middle, on open, nearly level land; it takes 560 by
-- 800 m. The ground is made here; what players see is laid by server/roads.lua, from the lines this saves as 'roads'.
local at = Config and Config.Stretch
if type(at) ~= 'table' then return end

local sqrt, sin, cos, pi, max, min, floor, ceil = math.sqrt, math.sin, math.cos, math.pi, math.max, math.min, math.floor, math.ceil
local cx, cz, y0 = at.x, at.z, floor(at.y)
local HIGH, SIDE, FOOT = 8, 215, 165        -- the bridge over the highway; the junctions beside it; where the road is down again

-- u: along the highway (z), v: across it (x)
local function level(points)
    local line = {}
    for _, p in ipairs(points) do line[#line + 1] = cx + p[2] line[#line + 1] = p[3] or y0 line[#line + 1] = cz + p[1] end
    return line
end
local function straight(u1, v1, u2, v2, step, height)
    local d = sqrt((u2 - u1) ^ 2 + (v2 - v1) ^ 2)
    local n, points = max(1, ceil(d / step)), {}
    for i = 0, n do local t = i / n local v = v1 + (v2 - v1) * t points[#points + 1] = { u1 + (u2 - u1) * t, v, height and height(v) } end
    return points
end
local function flowing(p)
    local out = {}
    local function get(i) return p[max(1, min(#p, i))] end
    for i = 1, #p - 1 do
        local a, b, c, d = get(i - 1), get(i), get(i + 1), get(i + 2)
        local n = max(2, floor(sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / 4))
        for j = 0, n - 1 do
            local t = j / n local function f(k) return 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t * t * t) end
            out[#out + 1] = { f(1), f(2) }
        end
    end
    out[#out + 1] = p[#p]
    return out
end
local function ring(v, radius)
    local points, n = {}, ceil(2 * pi * radius / 2)
    for i = 0, n do local a = 2 * pi * i / n points[#points + 1] = { sin(a) * radius, v + cos(a) * radius } end
    return points
end
local function ramp(v)          -- the height of the road over the highway
    local t = max(0, min(1, (math.abs(v) - 22) / (FOOT - 22)))
    return y0 + HIGH * (1 - t * t * (3 - 2 * t))
end

RegisterRoadKind('overpass', { { 'cycle', 2 }, { 'verge', 1 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 1 }, { 'cycle', 2 } }, { radius = 60, climb = 0.06 })
RegisterBridgeKind('overpass', { cover = true, clear = 4, thick = 1, span = 15, between = 16, walk = 1, both = true })

local roads = {}
local function road(kind, points, more)
    local r = more or {}
    r.kind, r.line = kind, level(points)
    roads[#roads + 1] = r
end
road('highway', straight(-395, 0, 395, 0, 20))
for _, u in ipairs({ -1, 1 }) do for _, v in ipairs({ -1, 1 }) do
    local stop = v > 0 and 21.2 or 4.6
    road('slip', flowing({ { u * 385, v * 9.5 }, { u * 330, v * 11 }, { u * 280, v * 22 }, { u * 215, v * 62 }, { u * 150, v * 122 }, { u * 90, v * 180 }, { u * 50, v * 209 }, { u * 34, v * 214 }, { u * stop, v * 215 } }), { finish = v > 0 and 'teeth' or 'lights' })
end end
road('main', straight(0, 24.5, 0, SIDE - 21.6, 4, ramp), { finish = 'teeth', zebra = 'finish' })
road('main', straight(0, 268, 0, SIDE + 21.6, 6), { finish = 'teeth', zebra = 'finish' })
road('main', straight(0, -24.5, 0, -SIDE + 4, 4, ramp), { finish = 'lights', zebra = 'finish' })
road('main', straight(0, -268, 0, -SIDE - 4, 6), { finish = 'lights', zebra = 'finish' })
road('patch', straight(0, -SIDE - 4, 0, -SIDE + 4, 2))
road('ring', ring(SIDE, 18), { closed = true })
road('cycle', ring(SIDE, 30), { closed = true })

AddWorldStep('first', function(w)
    for v = -240, 240, 80 do w:keep{ line = level({ { -395, v }, { 395, v } }), width = 90, every = 5000 } end     -- nothing else comes here
end)

AddWorldStep('ground', function(w)
    for _, v in ipairs({ -180, 180, 0 }) do w:shape{ line = level(straight(-395, v, 395, v, 40)), bed = 200, side = 3, blend = 20 } end
    for _, s in ipairs({ -1, 1 }) do w:shape{ line = level(straight(0, s * 20, 0, s * FOOT, 4, ramp)), bed = 17, side = 1.8, blend = 3 } end
    local wide = { highway = 22, slip = 5.4, main = 6.4, ring = 6.4, patch = 6.4 }
    for _, r in ipairs(roads) do if wide[r.kind] then w:paint{ line = r.line, width = wide[r.kind], surface = 'asphalt', over = true } end end
    w:bridge{ from = { x = cx - 22, y = y0 + HIGH, z = cz }, to = { x = cx + 22, y = y0 + HIGH, z = cz }, kind = 'overpass', road = 'overpass' }
    w:save('roads', { roads = roads })
    print(('the test stretch lies at %d, %d, %d: %d roads'):format(cx, y0, cz, #roads))
end)
