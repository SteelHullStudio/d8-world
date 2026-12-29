-- The look of drawn roads: smooth asphalt with worn lines, kerbs, cycle paths, pavements, guard rails, exits,
-- roundabouts and traffic lights, laid as models along the lines the world was made with (GetWorldFile('roads'), saved
-- by world/roads.lua). The ground under them is the game's own: that is what you walk and drive on.
--
-- A road is thought of from its line: x metres to the right of it. How wide its bands are and how they get narrow in
-- front of a town is worked out the way the ground was painted.
local file = GetWorldFile('roads')
if not file or (Config and Config.Roads == false) then return end
if (file.version or 1) < 2 then print('roads: this world is from an older version of d8-world, its roads stay as they are painted') return end

local sin, cos, rad, deg, sqrt, atan2 = math.sin, math.cos, math.rad, math.deg, math.sqrt, math.atan2 or math.atan
local max, min, abs, ceil, floor, pi = math.max, math.min, math.abs, math.ceil, math.floor, math.pi
local unpack = table.unpack or unpack
local UP, LINE = 0.05, 0.062                -- metres the asphalt and the lines lie over the ground
-- in front of a town: over so many metres, to a street so wide, with paths at most so wide beside it
local NARROWS, STREET, PATH = 70, 9, 3
-- metres a cycle path ends before a roundabout (at its own ring) and before traffic lights
local ROUND, BLOCKS = 9.6, 7

-- things of the game itself
local RAIL = 'game:Entities/OutdoorDecor/guardRailStraightLongPrefab.prefab'
-- A lamp on an arm of 3.75 m to its left, for a pole of our own. It lights 40 m of road. The lantern that stands by
-- itself (lightStreetClassicPrefab) is off in the game's own model and lights 5 m, and the head with two arms
-- (lightStreetLamp02Prefab) has a lamp in one of them only.
local LAMP = 'game:Entities/Lighting/lightStreetLamp01Prefab.prefab'
local SIGNAL = 'game:Entities/StreetSigns/trafficLightPrefab.prefab'
-- Where the lamps stand (Config.Lamps; false: none): where people need light, never along a whole road through the land.
local LIGHT = {
    -- metres between two along a village road, in turns left and right, and along a highway at its exits (0: none)
    Village = 36, Exits = 46,
    Gate = 3,                       -- so many in a row where a provincial road comes into a town,
    -- and on every road that comes to a roundabout or to traffic lights (a slip road gets one of them),
    Arms = 2,
    Apart = 36,                     -- with so many metres between them
    Ring = 4,                       -- round a roundabout
    Corners = true,                 -- two at a crossing with traffic lights
    Rails = true,                   -- one at both sides of a level crossing
    High = 7, Away = 260,           -- metres to the lamp, and from how far players see it
}
LIGHT = Own.Over('Lamps', LIGHT, { none = { Village = true, Exits = true },
        least = { Village = 5, Exits = 5, Apart = 5, High = 1, Away = 50 }, most = { Gate = 20, Arms = 20, Ring = 40 } })
local dark = not LIGHT.Enabled

-- Metres of asphalt beyond the shoulders of a highway. The ground is level for a metre beyond them and rises or falls
-- from there, and the game draws it slanting from the middle of one metre to the middle of the next: wider than this
-- the soil would lie on the road where it runs through a hill.
local OUT = 0.2

local PROFILES = {                          -- from left to right
    highway = { { 'shoulder', 3 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 4 }, { 'lane', 4 }, { 'lane', 4 },
        { 'shoulder', 3 } },
    provincial = { { 'cycle', 4 }, { 'verge', 4 }, { 'lane', 3 }, { 'lane', 3 }, { 'verge', 3 } },
    village = { { 'pavement', 2 }, { 'cycle', 2 }, { 'lane', 4 }, { 'cycle', 2 }, { 'pavement', 2 } },
}

-- ---- boxes ----

--- A band from x1 to x2 (left to right) over the metres m1 to m2; at m2 it may lie elsewhere (x3 to x4).
local function band(b, material, x1, x2, top, m1, m2, x3, x4, height)
    if m2 - m1 < 0.05 then return end
    x3, x4 = x3 or x1, x4 or x2
    if x2 - x1 < 0.04 and x4 - x3 < 0.04 then return end
    local wide, wide2 = max(0.04, x2 - x1), max(0.04, x4 - x3)
    local x, far = (x1 + x2) / 2, (x3 + x4) / 2
    b[#b + 1] = { material = material, x = x, width = wide, x2 = far ~= x and far or nil, width2 = wide2 ~= wide and wide2
        or nil, top = top or UP, height = height or (top or UP) + 0.15, from = m1, to = m2 }
end
--- Paint on the road: a line, or dashes of `long` metres every `every`.
local function paint(b, x, width, m1, m2, every, long, x2)
    if m2 - m1 < (long or 0.05) then return end
    b[#b + 1] = { material = 'white', x = x, x2 = x2 and x2 ~= x and x2 or nil, width = width, top = LINE, height = 0.02,
        from = m1, to = m2, every = every, long = long }
end
--- way: the lanes lie to its left (-1) or to its right (1), and that side slants.
local function kerb(b, x, m1, m2, way, x2)
    local n = #b
    band(b, 'concrete', x - 0.1, x + 0.1, 0.14, m1, m2, x2 and x2 - 0.1, x2 and x2 + 0.1)
    if #b > n then b[#b].lean = Street.Slant(b[#b].height, way) end
end
--- The game's own things along the road: every player's game puts them there itself, near that player.
local function thing(b, t) b.things = b.things or {} b.things[#b.things + 1] = t end
local function guard(b, g)
    local s = g.x > 0 and 1 or -1
    -- the beam on the side of the road, the posts behind it
    thing(b, { model = RAIL, x = g.x, x2 = g.x2, yaw = s * -90, from = g.from, to = g.to, away = 300 })
end
--- Street lamps on poles of our own, x metres to the right, from metre `from` to `to`; way: the side their arm reaches
-- to, -1 left or 1 right.
local lamped = 0
local function poles(b, x, way, from, to, every)
    if dark or to < from then return end
    every = max(1, every or 1)
    b[#b + 1] = { material = 'metal', x = x, width = 0.16, top = LIGHT.High, height = LIGHT.High + 0.2, from = from, to = to,
        every = every, long = 0.16 }
    thing(b, { model = LAMP, x = x, up = LIGHT.High, yaw = way < 0 and 0 or 180, from = from, to = to + 0.01, every = every, away = LIGHT.Away, lit = 'night' })
    lamped = lamped + floor((to - from) / every + 0.001) + 1
end
--- So many of them in a row where a road comes to something at metre `stop`; way: 1 when that is at its end, -1 at its
-- begin. first: metres before it.
local function row(b, x, stop, way, first, n, from, to)
    local a = stop - way * first
    local c = a - way * (n - 1) * LIGHT.Apart
    if a > c then a, c = c, a end
    while a < from + 1 do a = a + LIGHT.Apart end           -- only what lies on this piece of the road
    while c > to - 1 do c = c - LIGHT.Apart end
    if n > 0 then poles(b, x, -1, a, c, LIGHT.Apart) end
    return a, n > 0 and c or a - 1
end
--- What is left of m1 to m2 without the holes { { from, to }, ... }.
local function without(m1, m2, holes, each)
    table.sort(holes, function(p, q) return p[1] < q[1] end)
    for _, h in ipairs(holes) do
        if h[2] > m1 and h[1] < m2 then
            if h[1] - m1 > 0.5 then each(m1, h[1]) end
            m1 = max(m1, h[2])
        end
    end
    if m2 - m1 > 0.5 then each(m1, m2) end
end

-- ---- the bands of a road ----

--- The left and right edge of every band; near: 0 in the open, 1 at a town.
local function edges(profile, near)
    local lanes, before, any, at = 0, 0, false, 0
    for _, p in ipairs(profile) do at = at - p[2] / 2 if p[1] == 'lane' then lanes = lanes + p[2] end end
    local function kept(p) return p[1] == 'lane' and p[2] * STREET / lanes or (p[1] == 'cycle' or p[1] == 'pavement') and min(p[2], PATH) or 0 end
    for _, p in ipairs(profile) do if p[1] == 'lane' then any = true end if not any then before = before + kept(p) end end
    local out, to = {}, -STREET / 2 - before
    for i, p in ipairs(profile) do
        local wide = kept(p)
        out[i] = { at + (to - at) * near, at + p[2] + (to + wide - at - p[2]) * near }
        at, to = at + p[2], to + wide
    end
    return out
end

--- A pause when it has worked for a while: the server goes on, and a long road is not too much at once (shared/pause.lua).
local breathe = Pause(8)

--- Every kind of road: what lies on it from m1 to m2, p and q are its bands at both ends (the same but in front of a town).
-- cut: the metres where the paths beside it end, at a junction
local Look = {}
function Look.highway(b, p, q, m1, m2, near, cut, road)
    local open = near == 0
    band(b, 'asphalt', p[1][1] - OUT, p[3][2], UP, m1, m2, q[1][1] - OUT, q[3][2])
    band(b, 'asphalt', p[5][1], p[7][2] + OUT, UP, m1, m2, q[5][1], q[7][2] + OUT)
    band(b, 'concrete', p[4][1], p[4][2], 0.1, m1, m2, q[4][1], q[4][2])
    if open then -- the wall between both directions, wider at its foot
        band(b, 'concrete', -0.35, 0.35, 0.32, m1, m2)
        band(b, 'concrete', -0.15, 0.15, 0.92, m1, m2)
    end
    for side = -1, 1, 2 do
        local i, o, l = side < 0 and 3 or 5, side < 0 and 2 or 6, side < 0 and 2 or 5
        local e = side < 0 and 2 or 1                                      -- the edge of the inner lane at the median
        paint(b, p[i][e] + side * 0.35, 0.2, m1, m2, nil, nil, q[i][e] + side * 0.35)
        if near < 0.5 then paint(b, p[l][2], 0.15, m1 + (open and 3 or 0), m2, 12, 3, q[l][2]) end
        local edge, far = p[o][side < 0 and 1 or 2], q[o][side < 0 and 1 or 2]
        local holes = {}
        if open then for _, x in ipairs(road.exits) do if x.side == side then
                    holes[#holes + 1] = { min(x.at, x.at + x.way * file.lane), max(x.at, x.at + x.way * file.lane) } end end end
        without(m1, m2, holes, function(m3, m4) paint(b, open and edge or edge - side * 0.2, 0.2, m3, m4, nil, nil, open and far or far - side * 0.2) end)
    end
end
function Look.provincial(b, p, q, m1, m2, near, cut)
    band(b, 'asphalt', p[3][1] - 0.4, p[4][2] + 0.4, UP, m1, m2, q[3][1] - 0.4, q[4][2] + 0.4)
    paint(b, p[3][2], 0.15, m1 + 1, m2, 12, 3, q[3][2])
    paint(b, p[3][1] + 0.1, 0.12, m1, m2, 6, 3, q[3][1] + 0.1)
    paint(b, p[4][2] - 0.1, 0.12, m1, m2, 6, 3, q[4][2] - 0.1)
    -- the cycle path, for both directions, between two rows of concrete
    local a, c = max(m1, cut[1]), min(m2, cut[2])
    if c > a then
        band(b, 'red', p[1][1], p[1][2], UP + 0.004, a, c, q[1][1], q[1][2])
        band(b, 'concrete', p[1][1] - 0.14, p[1][1], 0.075, a, c, q[1][1] - 0.14, q[1][1])
        band(b, 'concrete', p[1][2], p[1][2] + 0.14, 0.075, a, c, q[1][2], q[1][2] + 0.14)
        paint(b, (p[1][1] + p[1][2]) / 2, 0.1, a, c, 3, 0.9, (q[1][1] + q[1][2]) / 2)
        -- where hardly any grass is left between them there is a kerb
        if p[2][2] - p[2][1] < 1.6 and q[2][2] - q[2][1] < 1.6 then band(b, 'concrete', p[2][1], p[2][2], 0.14, a, c, q[2][1], q[2][2]) end
    end
end
function Look.village(b, p, q, m1, m2, near, cut)
    band(b, 'asphalt', p[3][1], p[3][2], UP, m1, m2, q[3][1], q[3][2])
    for side = -1, 1, 2 do
        local c, w, inner, outer = side < 0 and 2 or 4, side < 0 and 1 or 5, side < 0 and 2 or 1, side < 0 and 1 or 2
        band(b, 'red', p[c][1], p[c][2], UP, m1, m2, q[c][1], q[c][2])
        paint(b, p[c][inner], 0.12, m1, m2, 3, 1.5, q[c][inner])
        local a, d = max(m1, cut[1]), min(m2, cut[2])
        if d > a then
            kerb(b, p[c][outer], a, d, -side, q[c][outer])
            local x1, x2, x3, x4 = p[w][1], p[w][2], q[w][1], q[w][2]
            if side < 0 then x2, x4 = x2 - 0.1, x4 - 0.1 else x1, x3 = x1 + 0.1, x3 + 0.1 end
            band(b, 'concrete', x1, x2, 0.12, a, d, x3, x4)
        end
    end
end

--- What a road does in front of a junction, for who comes along the line: from metre `stop` on. x1 to x2: the lanes
-- that come there.
local function arrival(b, kind, stop, way, x1, x2, all1, all2)
    local function across(material, xa, xb, m1, m2, every, wide)
        local a, c = stop - way * m1, stop - way * m2
        if a > c then a, c = c, a end
        if every then for x = xa + wide / 2, xb - wide / 2 + 0.01, every do paint(b, x, wide, a, c) end else paint(b, (xa + xb) / 2, xb - xa, a, c) end
    end
    if kind == 'round' then
        -- teeth before the ring and before the cyclists, and a zebra behind those
        across('white', x1 + 0.2, x2 - 0.2, 0.5, 1.2, 0.6, 0.36)
        across('white', x1 + 0.2, x2 - 0.2, ROUND + 0.4, ROUND + 1.1, 0.6, 0.36)
        across('white', all1 + 0.3, all2 - 0.3, ROUND + 2.4, ROUND + 5.4, 1, 0.5)
    else
        across('white', all1 + 0.3, all2 - 0.3, 3, 6, 1, 0.5)
        across('white', x1 + 0.1, x2 - 0.1, 7.2, 7.6)
    end
end

-- ---- the parts of an exit ----

function Look.slip(b, r, l)
    band(b, 'asphalt', -3.1, 3.1, UP - 0.006, 0, l)
    local a, c = 0, l
    if r.finish then c = l - 1 end
    -- on the side of the highway the line begins where the two come apart
    paint(b, r.off and 2.7 or -2.7, 0.2, a, c) paint(b, r.off and -2.7 or 2.7, 0.2, r.off and 58 or a, r.off and c or l - 58)
    if r.finish then arrival(b, r.finish, l, 1, -3, 3, -3, 3) end
    -- at the junction; behind the guard rail
    row(b, 4.4, r.finish and l or 0, r.finish and 1 or -1, 18, min(1, LIGHT.Arms), 0, l)
end
function Look.main(b, r, l)
    local cut = r.finish == 'round' and l - ROUND or r.finish == 'lights' and l - BLOCKS or l
    band(b, 'asphalt', -4.1, 4.1, UP, 0, l) paint(b, 0, 0.15, 3, cut - 8, 9, 3)
    for s = -1, 1, 2 do
        paint(b, s * 3.65, 0.15, 0, cut) kerb(b, s * 4.2, 0, cut, -s)
        local function side(material, x1, x2, top) band(b, material, s > 0 and x1 or -x2, s > 0 and x2 or -x1, top, 0, cut) end
        side('red', 5, 7, UP) side('concrete', 4.86, 5, 0.075) side('concrete', 7, 8.2, 0.12)
    end
    if r.finish then
        arrival(b, r.finish, l, 1, 0, 3.6, -4, 4)
        row(b, 4.58, l, 1, 18, LIGHT.Arms, 0, l)                    -- in the strip between the kerb and the cycle path
    end
end
Look.lane = Look.main
function Look.ring(b, r, l)
    band(b, 'asphalt', -3.7, 3.7, UP - 0.004, 0, l)
    -- the circle runs the way the traffic goes, so its middle is on the left: a red rim for long vehicles, then the kerb
    band(b, 'red', -5, -3.6, 0.1, 0, l) kerb(b, -5.1, 0, l, 1) paint(b, 3.3, 0.15, 0, l, 2, 0.7) paint(b, -3.4, 0.15, 0, l)
    -- lamps between the roads that come here: the first halfway from the main road to the next
    if LIGHT.Ring > 0 then
        local step = l / LIGHT.Ring
        poles(b, 4.6, -1, ((r.arm or 0) / (2 * pi) * l + step / 2) % step, l - 0.5, step)
    end
end
function Look.cycle(b, r, l)
    band(b, 'red', -1.2, 1.2, UP + 0.008, 0, l) paint(b, -1.1, 0.1, 0, l, 1.5, 0.5) paint(b, 1.1, 0.1, 0, l, 1.5, 0.5)
end
function Look.patch(b, r, l) band(b, 'asphalt', -5.7, 5.7, UP - 0.003, 0, l) end
function Look.square(b, r, l)
    band(b, 'concrete', -9.6, 9.6, 0.07, 0, l) kerb(b, -9.7, 0, l, 1) kerb(b, 9.7, 0, l, -1)
    for s = -1, 1, 2 do -- parking places on both sides
        b[#b + 1] = { material = 'white', x = s * 7, width = 5, top = 0.08, height = 0.02, from = 0.6, to = l, every = 2.7,
            long = 0.12 }
    end
end

-- ---- lines ----

--- A road cut into its stretches of land: { places = { x, y, z, yaw, ... }, from, to, metre = function(m) }. gaps: { {
-- from, to }, ... } in metres.
local function stretches(line, gaps, closed)
    local n, at = floor(#line / 3), { 0 }
    for i = 2, n do at[i] = at[i - 1] + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
    breathe(n / 30)
    local out = {}
    without(0, at[n], gaps, function(a, b)
        local points = {}
        local function point(m)
            local i = 1
            while i < n - 1 and at[i + 1] < m do i = i + 1 end
            local t = at[i + 1] > at[i] and (m - at[i]) / (at[i + 1] - at[i]) or 0
            local q = i * 3
            points[#points + 1] = { line[q - 2] + (line[q + 1] - line[q - 2]) * t, line[q - 1] + (line[q + 2] - line[q - 1]) * t,
                line[q] + (line[q + 3] - line[q]) * t, m }
        end
        if a == 0 and b == at[n] then for i = 1, n do points[i] = { line[i * 3 - 2], line[i * 3 - 1], line[i * 3], at[i] } end
        else
            point(a)
            for i = 1, n do if at[i] > a + 0.3 and at[i] < b - 0.3 then
                    points[#points + 1] = { line[i * 3 - 2], line[i * 3 - 1], line[i * 3], at[i] } end end
            point(b)
        end
        breathe(n / 25)
        local places, long = {}, { 0 }
        for i, p in ipairs(points) do
            if i % 300 == 0 then breathe(45) end
            local u, v = points[max(1, i - 1)], points[min(#points, i + 1)]
            if closed and i == 1 then u = points[#points - 1] elseif closed and i == #points then v = points[2] end
            local k = #places
            places[k + 1], places[k + 2], places[k + 3], places[k + 4] = p[1], p[2], p[3], deg(atan2(v[1] - u[1], v[3] - u[3]))
            if i > 1 then
                local w = points[i - 1] long[i] = long[i - 1] + sqrt((p[1] - w[1]) ^ 2 + (p[2] - w[2]) ^ 2 + (p[3] - w[3]) ^ 2) end
        end
        --- metres along the drawing of the road to metres along this piece, which climbs
        local function metre(m)
            if m <= a then return 0 elseif m >= b then return long[#points] end
            local lo, hi = 1, #points
            while hi - lo > 1 do local c = floor((lo + hi) / 2) if points[c][4] <= m then lo = c else hi = c end end
            local d = points[hi][4] - points[lo][4]
            return long[lo] + (d > 0 and (m - points[lo][4]) / d or 0) * (long[hi] - long[lo])
        end
        out[#out + 1] = { places = places, from = a, to = b, metre = metre }
    end)
    return out, at[n]
end

local laid, metres, count, signs = 0, 0, 0, 0
local MOST = 16                              -- rows of things along one line
local function lay(places, boxes, closed)
    local things = boxes.things or {}
    -- a circle is a little longer than the straight bits it was measured with: what goes all the way round has no end
    if closed then for _, v in ipairs(boxes) do if not v.every then v.to = v.to + 1 end end end
    boxes.things = nil
    if #places < 8 or #boxes == 0 and #things == 0 then return true end
    local pieces, wrong
    for k = 1, max(1, ceil(#things / MOST)) do
        local rows = {}
        for i = (k - 1) * MOST + 1, min(#things, k * MOST) do rows[#rows + 1] = things[i] end
        pieces, wrong = PlaceTrackLine(places, { track = false, tolerance = 0.03, closed = closed or nil, build = k == 1
                and #boxes > 0 and boxes or nil, props = #rows > 0 and rows or nil })
        if not pieces then return pieces, wrong end
    end
    laid, count = laid + 1, count + #boxes
    return pieces
end

-- a pole on the right with an arm over the lane and two lights of the game on it, for who comes along the line; x, y,
-- z, yaw: the place of the stop line
local function lights(x, y, z, yaw, half)
    local h = rad(yaw)
    local short = { x, y, z, yaw, x + sin(h) * 0.6, y, z + cos(h) * 0.6, yaw }
    local b, pole = {}, half + 0.9
    local function box(m, x_, w, top, tall, long) b[#b + 1] = { material = m, x = x_, width = w, top = top, height = tall,
            from = 0.3, to = 0.3, every = 1, long = long } end
    box('metal', pole, 0.18, 5.9, 5.9, 0.18) box('metal', pole - 1.8, 3.6, 5.9, 0.14, 0.14)
    for _, at in ipairs({ { pole, 2.5 }, { pole - 3.4, 4.8 } }) do
        thing(b, { model = SIGNAL, x = at[1], up = at[2], yaw = 180, every = 1, from = 0.22, to = 0.3, away = 220 })
    end
    return lay(short, b)
end

-- the corners of a crossing: a kerb that goes round from the one road to the other, with pavement behind it up to the
-- zebras. line: the short line over its middle, the way the road from the highway comes; arms: 3 or 4; ahead: what the
-- fourth is, and on which side of it its cycle path lies (1: right, seen along the line)
-- metres from the middle to the kerbs of both roads, their round, where they begin and end
local SIDE, ASIDE, TURN, BEGIN, END = 4.2, 3.5, 6, 11.7, 10.9
local function corners(line, arms, ahead, cycles)
    local n = #line
    local mx, y, mz = (line[1] + line[n - 2]) / 2, line[2], (line[3] + line[n]) / 2
    local h = atan2(line[n - 2] - line[1], line[n] - line[3])
    local fx, fz, rx, rz = sin(h), cos(h), cos(h), -sin(h)
    local function along(points, wide, left, lamp)
        local p, l = {}, 0
        for i, v in ipairs(points) do
            local a, c = points[max(1, i - 1)], points[min(#points, i + 1)]
            local dx, dz = fx * (c[1] - a[1]) + rx * (c[2] - a[2]), fz * (c[1] - a[1]) + rz * (c[2] - a[2])
            local k = #p
            p[k + 1], p[k + 2], p[k + 3], p[k + 4] = mx + fx * v[1] + rx * v[2], y, mz + fz * v[1] + rz * v[2], deg(atan2(dx, dz))
            if i > 1 then l = l + sqrt((v[1] - points[i - 1][1]) ^ 2 + (v[2] - points[i - 1][2]) ^ 2) end
        end
        local b = {}
        band(b, 'asphalt', left and -0.1 or -2.2, left and 2.2 or 0.1, UP - 0.012, 0, l) kerb(b, 0, 0, l, left and 1 or -1)
        if left then band(b, 'concrete', -wide, -0.1, 0.12, 0, l) else band(b, 'concrete', 0.1, wide, 0.12, 0, l) end
        -- on the pavement, over the crossing
        if lamp and LIGHT.Corners then poles(b, left and -0.75 or 0.75, left and 1 or -1, l / 2, l / 2) end
        lay(p, b)
    end
    for _, f in ipairs({ -1, 1 }) do
        -- nothing ahead: straight on
        if f > 0 and arms == 3 then along({ { ASIDE, -END }, { ASIDE, 0 }, { ASIDE, END } }, 1.9, true, true)
        else
            for _, r in ipairs({ -1, 1 }) do
                local points = { { f * BEGIN, r * SIDE } }
                for i = 0, 8 do
                    local a = rad(i * 11.25)
                    points[#points + 1] = { f * (ASIDE + TURN - TURN * sin(a)), r * (SIDE + TURN - TURN * cos(a)) }
                end
                points[#points + 1] = { f * ASIDE, r * END }
                along(points, f < 0 and 4 or ahead == 'provincial' and (cycles == r and 5.8 or 1.5) or 1.9, f * r > 0, f == r)
            end
        end
    end
end
--- What comes to a crossing from the other side: its kind and the side of its cycle path.
local function fourth(line)
    local n = #line
    local mx, mz = (line[1] + line[n - 2]) / 2, (line[3] + line[n]) / 2
    for _, r in ipairs(file.roads) do
        if PROFILES[r.kind] then
            local l = r.line
            if r.last == 'lights' and (l[#l - 2] - mx) ^ 2 + (l[#l] - mz) ^ 2 < 64 then return r.kind, 1 end
            if r.first == 'lights' and (l[1] - mx) ^ 2 + (l[3] - mz) ^ 2 < 64 then return r.kind, -1 end
        end
    end
end

--- The metres of a road that something else lays: a level crossing of the railway (d8-rails saves them with the world).
local crossings = GetWorldFile('railcrossings')
-- Where a road was dug up when it happened (world/roadworks.lua).
local works = GetWorldFile('roadworks')
for _, o in ipairs(type(works) == 'table' and works.roads or {}) do
    local r = file.roads[o.road]
    if r then r.works = r.works or {} r.works[#r.works + 1] = o end
end
local function railway(line)
    local out, n = {}, floor(#line / 3)
    -- most crossings are nowhere near this road: only look closer at those that are
    local x1, x2, z1, z2 = 1e9, -1e9, 1e9, -1e9
    for i = 1, #line - 2, 3 do x1, x2, z1, z2 = min(x1, line[i]), max(x2, line[i]), min(z1, line[i + 2]), max(z2, line[i + 2]) end
    local function around(x, z) return x > x1 - 4 and x < x2 + 4 and z > z1 - 4 and z < z2 + 4 end
    for _, c in ipairs(type(crossings) == 'table' and crossings.crossings or {}) do
        local q = type(c) == 'table' and c.road
        if type(q) == 'table' and #q >= 6 and around(q[1], q[3]) and around(q[#q - 2], q[#q]) then
            breathe(n / 20)
            local found = {}
            for e = 1, 2 do
                local x, z, best, where, at = q[e == 1 and 1 or #q - 2], q[e == 1 and 3 or #q], 4, nil, 0
                for i = 1, n - 1 do
                    local ax, az = line[i * 3 - 2], line[i * 3]
                    local dx, dz = line[i * 3 + 1] - ax, line[i * 3 + 3] - az
                    local l = dx * dx + dz * dz
                    local t = l > 0 and max(0, min(1, ((x - ax) * dx + (z - az) * dz) / l)) or 0
                    local d = (ax + dx * t - x) ^ 2 + (az + dz * t - z) ^ 2
                    if d < best then best, where = d, at + sqrt(l) * t end
                    at = at + sqrt(l)
                end
                found[e] = where
            end
            if found[1] and found[2] then out[#out + 1] = { min(found[1], found[2]), max(found[1], found[2]) } end
        end
    end
    return out
end

--- Street lamps on a piece of a drawn road: along a village road on both sides in turns, along a highway at its exits
-- (two arms on a pole in the median), and on a
--- provincial road only where it comes into a town, to a junction or to the railway: on the right of it, so the cycle
-- path on the left has the light too.
--- total: metres of the whole road; rails: the metres a level crossing lays.
local function lamps(b, r, s, M, road, total, rails)
    if dark then return end
    local long = M(s.to)
    if r.kind == 'village' and LIGHT.Village > 0 and long > 60 then
        for side = -1, 1, 2 do poles(b, side * 6.5, -side, side < 0 and 12 or 12 + LIGHT.Village, long - 6, LIGHT.Village * 2) end
    elseif r.kind == 'highway' and LIGHT.Exits > 0 and road.exits[1] then
        local a, c = long, 0
        for _, e in ipairs(road.exits) do a, c = min(a, e.at, e.at + e.way * file.lane), max(c, e.at, e.at + e.way * file.lane) end
        a, c = max(6, a - 100), min(long - 6, c + 100)
        b[#b + 1] = { material = 'metal', x = 0, width = 0.2, top = 9, height = 8.2, from = a, to = c, every = LIGHT.Exits,
            long = 0.2 }
        for yaw = 0, 180, 180 do thing(b, { model = LAMP, x = 0, up = 9, yaw = yaw, from = a, to = c, every = LIGHT.Exits, away = 420, lit = 'night' }) end
        lamped = lamped + floor((c - a) / LIGHT.Exits) + 1
    elseif r.kind == 'provincial' then
        -- metres of the road to those of this piece, nearly: it climbs a little
        local function at(m) return m - s.from end
        local stands = {}
        local function set(...)
            local a, c = row(b, 6.6, ...)
            for m = a, c + 0.01, LIGHT.Apart do stands[#stands + 1] = m end
        end
        local function lit(m) for _, o in ipairs(stands) do if abs(o - m) < LIGHT.Apart * 0.6 then return true end end return false end
        for e = 1, 2 do
            local town, what = r.begins, r.first
            if e == 2 then town, what = r.ends, r.last end
            local n = (what == 'round' or what == 'lights') and LIGHT.Arms or (what or town) == 'town' and LIGHT.Gate or 0
            set(e == 1 and at(0) or total - s.to < 0.5 and long or at(total), e == 1 and -1 or 1, (what == 'round' or what == 'lights') and 18 or 4, n, 0, long)
        end
        for _, g in ipairs(LIGHT.Rails and rails or {}) do
            -- not where one of the lamps before a town stands near enough
            if abs(g[1] - s.to) < 1 and not lit(long - 1.2) then set(long, 1, 1.2, 1, 0, long) elseif abs(g[2] - s.from) < 1
                and not lit(1.2) then set(0, -1, 1.2, 1, 0, long) end
        end
    end
end

--- One drawn road: every stretch of land, with the narrow ends in front of towns.
local function drawn(r)
    local profile, look = PROFILES[r.kind], Look[r.kind]
    local gaps, total = railway(r.line), 0
    local rails = { unpack(gaps) }
    for i = 4, #r.line - 2, 3 do total = total + sqrt((r.line[i] - r.line[i - 3]) ^ 2 + (r.line[i + 2] - r.line[i - 1]) ^ 2) end
    local first, last = total, 0                                        -- the first and last bridge: it narrows behind them
    for _, b in ipairs(r.bridges or {}) do
        gaps[#gaps + 1] = { b.from - 2.2, b.to + 2.2 }                  -- the deck lies on the road a little way
        first, last = min(first, b.from), max(last, b.to)
    end
    local long1, long2 = r.first == 'town' and min(NARROWS, first) or 0, r.last == 'town' and min(NARROWS, total - last) or 0
    local function near(m)
        local t = 0
        if long1 > 1 then t = max(t, 1 - m / long1) end
        if long2 > 1 then t = max(t, 1 - (total - m) / long2) end
        return t * t * (3 - 2 * t)
    end
    local function ends(kind) return kind == 'round' and ROUND or kind == 'lights' and BLOCKS or 0 end
    local cut = { ends(r.first), total - ends(r.last) }
    breathe(#r.line / 40)
    for _, s in ipairs(stretches(r.line, gaps)) do
        breathe(#s.places / 25)
        local b, stops = {}, { s.from }
        local function stop(m) if m > s.from + 0.5 and m < s.to - 0.5 then stops[#stops + 1] = m end end
        if long1 > 1 then for k = 1, 7 do stop(long1 * k / 7) end end
        if long2 > 1 then for k = 7, 1, -1 do stop(total - long2 * k / 7) end end
        table.sort(stops)
        stops[#stops + 1] = s.to
        local M = s.metre
        local road = { exits = {} }
        for _, e in ipairs(r.exits or {}) do if e.at > s.from and e.at < s.to then road.exits[#road.exits + 1] = { at = M(e.at),
                    way = e.way, side = e.side } end end
        local cuts = { cut[1] > 0 and M(cut[1]) or 0, M(cut[2]) }
        for i = 1, #stops - 1 do
            local n1, n2 = near(stops[i]), near(stops[i + 1])
            look(b, edges(profile, n1), edges(profile, n2), M(stops[i]), M(stops[i + 1]), max(n1, n2) < 1e-6 and 0 or max(0.001, max(n1, n2)), cuts, road)
        end
        -- the extra lane at an exit: more asphalt, blocks between the lanes, its own edge line
        for _, e in ipairs(road.exits) do
            local s0, tap, far = e.side, file.lane - file.taper, file.lane
            local function part(m1, m2, x1, x2, how)
                local a, c = e.at + e.way * m1, e.at + e.way * m2
                if a > c then a, c, x1, x2 = c, a, x2, x1 end
                how(max(0, a), min(M(s.to), c), x1, x2)
            end
            local function wide(a, c, x1, x2) if s0 > 0 then band(b, 'asphalt', 13, x1, UP - 0.002, a, c, 13, x2) else
                    band(b, 'asphalt', -x1, -13, UP - 0.002, a, c, -x2, -13) end end
            local function edge(a, c, x1, x2) paint(b, s0 * x1, 0.2, a, c, nil, nil, s0 * x2) end
            part(-20, tap, 14.8, 14.8, wide) part(tap, far, 14.8, 13 + OUT, wide)
            part(0, tap, 13.6, 13.6, edge) part(tap, far, 13.6, 10, edge)
            part(0, far - 12, 10, 10, function(a, c) paint(b, s0 * 10, 0.35, a, c, 4, 1.4) end)
        end
        for _, g in ipairs(r.rails or {}) do
            local a, c = max(g.from, s.from, long1 > 1 and long1 + 2 or 0), min(g.to, s.to, long2 > 1 and total - long2 - 2 or total)
            if c - a > 6 then guard(b, { from = M(a), to = M(c), x = g.x, x2 = g.x2 }) end
        end
        lamps(b, r, s, M, road, total, rails)
        breathe(10 + #b / 3)
        if Signs then signs = signs + Signs.Stretch(file, r, s.from, s.to, M, b, breathe) end
        if Roadside then Roadside.Stretch(file, r, s.from, s.to, M, b) end
        if Wear then
            Wear.Stretch(r, s.from, s.to, M, b, total, UP, file.lane or 0, breathe)
            for _, o in ipairs(r.works or {}) do if o.from > s.from and o.to < s.to then Wear.Dug({ o }, M, b, UP) end end
        end
        breathe()
        local p = edges(profile, 0)
        local i1, i2 = 0, 0
        for i, v in ipairs(profile) do if v[1] == 'lane' then i1 = i1 == 0 and i or i1 i2 = i end end
        local x1, x2 = p[i1][1], p[i2][2]
        local mid = (x1 + x2) / 2
        if s.from == 0 and ends(r.first) > 0 then arrival(b, r.first, 0, -1, x1, i1 == i2 and x2 or mid, x1, x2) end
        if s.to > total - 0.1 and ends(r.last) > 0 then arrival(b, r.last, M(total), 1, i1 == i2 and x1 or mid, x2, x1, x2) end
        local ok, wrong = lay(s.places, b)
        if not ok then print(('^1roads: a %s road of %d m is not there: %s'):format(r.kind, total, tostring(wrong))) end
        breathe()
    end
    metres = metres + total
    -- the traffic lights of the road that comes from the land
    for e = 1, 2 do
        if e == 2 and r.last == 'lights' then
            local k = #r.line
            local h = atan2(r.line[k - 2] - r.line[k - 5], r.line[k] - r.line[k - 3])
            local x = PROFILES[r.kind] and r.kind == 'provincial' and 5.5 or 4
            lights(r.line[k - 2] - sin(h) * 7.9, r.line[k - 1], r.line[k] - cos(h) * 7.9, deg(h), x)
        elseif e == 1 and r.first == 'lights' then
            local l = r.line
            local h = atan2(l[1] - l[4], l[3] - l[6])
            lights(l[1] - sin(h) * 7.9, l[2], l[3] - cos(h) * 7.9, deg(h), r.kind == 'provincial' and 0.5 or 4)
        end
    end
end

--- From which side the main road comes to a roundabout: metres round its circle, as an angle from where that begins.
local function arms(roads)
    for _, r in ipairs(roads) do if r.kind == 'ring' then
        local x, z, n = 0, 0, floor(#r.line / 3) - 1          -- its last place is the first again
        for i = 1, n do x, z = x + r.line[i * 3 - 2] / n, z + r.line[i * 3] / n end
        for _, m in ipairs(roads) do if m.kind == 'main' and m.finish == 'round' then
            local dx, dz = m.line[#m.line - 2] - x, m.line[#m.line] - z
            -- the circle begins in the north and runs anticlockwise
            if dx * dx + dz * dz < 900 then r.arm = -atan2(dx, dz) % (2 * pi) end
        end end
    end end
end

CreateThread(function()
    arms(file.roads or {})
    for i, r in ipairs(file.roads or {}) do
        local ok, wrong = true, nil
        if PROFILES[r.kind] then drawn(r)
        elseif Look[r.kind] then
            local gaps, total = {}, 0
            for k = 4, #r.line - 2,
            3 do total = total + sqrt((r.line[k] - r.line[k - 3]) ^ 2 + (r.line[k + 2] - r.line[k - 1]) ^ 2) end
            if r.bridge == 'first' then gaps[1] = { -1, 2.2 } elseif r.bridge == 'last' then
                gaps[1] = { total - 2.2, total + 1 } end
            local line = r.line
            if r.kind == 'patch' then -- it reaches a little way under the roads that come to it
                local l, n = r.line, #r.line
                local k = 0.7 / max(1, total)
                local dx, dz = (l[n - 2] - l[1]) * k, (l[n] - l[3]) * k
                line = { l[1] - dx, l[2], l[3] - dz, l[n - 2] + dx, l[n - 1], l[n] + dz }
            end
            for _, s in ipairs(stretches(line, gaps, r.closed)) do
                local b, M = {}, s.metre
                Look[r.kind](b, r, M(s.to))
                for _, g in ipairs(r.rails or {}) do
                    local a, c = max(g.from, s.from), min(g.to, s.to - (r.finish and 16 or 0))
                    if c - a > 6 then guard(b, { from = M(a), to = M(c), x = g.x, x2 = g.x2 }) end
                end
                ok, wrong = lay(s.places, b, r.closed)
                breathe()
            end
            metres = metres + total
            if r.finish == 'lights' then
                local k = #r.line
                local h = atan2(r.line[k - 2] - r.line[k - 5], r.line[k] - r.line[k - 3])
                lights(r.line[k - 2] - sin(h) * 7.9, r.line[k - 1], r.line[k] - cos(h) * 7.9, deg(h), r.kind == 'slip' and 3 or 4)
            end
            if r.kind == 'patch' then corners(r.line, r.arms, fourth(r.line)) end
        end
        if not ok then print(('^1roads: number %d (%s) is not there: %s'):format(i, r.kind, tostring(wrong))) end
        breathe()
    end
    print(('roads: %.1f km laid, with %d signs and %d lamps'):format(metres / 1000, signs, lamped))
    Own.Detail(('roads: %d pieces with %d parts'):format(laid, count))
end)
