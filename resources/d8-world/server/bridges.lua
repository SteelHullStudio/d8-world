-- What the bridges of the roads look like. The world keeps for each bridge its line, height and lanes; the server puts
-- plain blocks there, and this lays the bridge you see over them: smooth at every angle, seen from far, with walls that
-- keep a car on it. Every size is a setting: Config.Bridges. false: the plain blocks stay as they are.

local min, max, abs, ceil, floor, sqrt, sin, cos, atan2, deg = math.min, math.max, math.abs, math.ceil, math.floor, math.sqrt,
    math.sin, math.cos, math.atan2 or math.atan, math.deg

local STANDARD = {
    Over = 2.5,        -- metres of deck past both ends, on the road
    Skin = 0.04,       -- the lanes lie so far above the blocks
    Wall = 0.8,        -- height of the concrete wall on both sides; 0: none
    Rail = 1.15,       -- height of the steel rail over it
    Posts = 2.5,       -- metres between its posts
    Pier = 1.5,        -- how thick the pillars are, along the road
    Lamps = 32,        -- metres between two lamp posts, on bridges longer than 60 m; 0: none
    LampHeight = 7,
    Dash = 9,          -- metres from one white dash to the next
    -- the path for walkers comes down to the ground at both ends, in steps at most this high; 0: it just ends there
    Step = 0.07,
}
-- what a band of the road is made of, and how high it lies over the lanes
local BANDS = {
    lane = { 'asphalt', 0 }, shoulder = { 'asphalt', 0 }, cycle = { 'red', 0.02 }, pavement = { 'concrete', 0.12 },
    verge = { 'concrete', 0.14 },
}

local set = Own.Over('Bridges', STANDARD, { none = { Step = true, Lamps = true },
        least = { Step = 0.01, Lamps = 5, Posts = 0.5, Dash = 1, Pier = 0.2, LampHeight = 1 } })
if not set.Enabled then return end

--- The places of the deck (x, y, z, yaw, ...), a little past both ends, and how long the bridge itself is.
function BridgePlaces(line, top, over)
    local n, p, length = #line / 2, {}, 0
    for i = 1, n do p[i] = { line[i * 2 - 1], line[i * 2] } end
    for i = 2, n do length = length + sqrt((p[i][1] - p[i - 1][1]) ^ 2 + (p[i][2] - p[i - 1][2]) ^ 2) end
    local function past(a, b) -- from b on through a
        local dx, dz = a[1] - b[1], a[2] - b[2]
        local l = sqrt(dx * dx + dz * dz)
        return { a[1] + dx / l * over, a[2] + dz / l * over }
    end
    if over > 0 then
        table.insert(p, 1, past(p[1], p[2]))
        p[#p + 1] = past(p[#p], p[#p - 1])
    end
    local out = {}
    for i = 1, #p do
        local a, b = p[max(1, i - 1)], p[min(#p, i + 1)]
        local k = #out
        out[k + 1], out[k + 2], out[k + 3], out[k + 4] = p[i][1], top, p[i][2], deg(atan2(b[1] - a[1], b[2] - a[2]))
    end
    return out, length
end

--- All that is built along one bridge. height(x, z): the ground there.
function BridgeBoxes(bridge, kind, length, at, height)
    local boxes, over, skin = {}, set.Over, set.Skin
    local all = length + 2 * over
    local function box(b)
        b.from, b.to = b.from or 0, b.to or all
        boxes[#boxes + 1] = b
    end
    local road = 0
    for _, band in ipairs(bridge.profile) do road = road + band[2] end
    local left, right = -road / 2 - (kind.both and kind.walk or 0), road / 2 + kind.walk
    local wide, middle, thick = right - left, (left + right) / 2, kind.thick

    -- the deck from below: a slab round the blocks, edge beams, and girders under it
    box({ material = 'concrete', x = middle, top = -thick - 0.02, width = wide, height = 0.3 })
    for _, x in ipairs({ left, right }) do
        box({ material = 'concrete', x = x, top = 0.22, width = 0.5, height = thick + 0.75 })
    end
    local girders = max(2, floor(wide / 5))
    for i = 1, girders do
        box({ material = 'concrete', x = left + wide * (i - 0.5) / girders, top = -thick - 0.3, width = 0.6, height = 0.9, from = over, to = all - over })
    end

    -- the lanes, side by side, and the lines between them
    local bands, x = {}, -road / 2
    if kind.both and kind.walk > 0 then bands[1] = { 'pavement', left, x } end
    for _, band in ipairs(bridge.profile) do
        bands[#bands + 1] = { band[1], x, x + band[2] }
        x = x + band[2]
    end
    if kind.walk > 0 then bands[#bands + 1] = { 'pavement', x, right } end
    --- The road goes on where the bridge ends, the path for walkers beside it does not: on the last metres of the deck,
    -- that lie on the land, it comes down to the ground.
    --- Gives the metres of the deck the path itself takes. x1 is its side at the road, x2 the outer one.
    local function down(x1, x2)
        -- beside the asphalt of the road outside, not over it
        local top, near, first, last = skin + BANDS.pavement[2], x1 + (x2 > x1 and 0.25 or -0.25), 0, all
        for far = 0, 1 do
            local px, pz, h = at(far * all)
            --- The ground there, counted from the road: what you see of it lies a metre over the height of its blocks.
            local function ground(part)
                local side = x1 + (x2 - x1) * part
                return (height(px + cos(h) * side, pz - sin(h) * side) or bridge.top - 1) + 1 - bridge.top
            end
            local low = max(ground(0.85), ground(0.5) - 0.06) + 0.02            -- beside a road the land falls outwards
            local n = set.Step > 0 and over >= 1 and top > low and min(8, ceil((top - low) / set.Step)) or 0
            local long = n > 0 and min(0.6, (over - 0.1) / n) or 0
            low = max(low, top - n * set.Step)
            for i = 1, n do
                local m = far == 0 and (i - 1) * long or all - i * long
                box({ material = 'concrete', x = (near + x2) / 2, top = low + (top - low) * (i - 1) / n, width = abs(x2 - near), height = 0.3, from = m, to = m + long })
            end
            if far == 0 then first = n * long else last = all - n * long end
        end
        return first, last
    end
    local line = skin + 0.012
    local function paint(at_, dashed)
        if dashed then
            box({ material = 'white', x = at_, top = line, width = 0.15, height = 0.02, every = set.Dash, long = set.Dash / 3, from = set.Dash / 2, to = all - 1 })
        else
            box({ material = 'white', x = at_, top = line, width = 0.2, height = 0.02 })
        end
    end
    for i, band in ipairs(bands) do
        local look = BANDS[band[1]] or BANDS.lane
        local from, to
        if kind.walk > 0 and i == #bands then from, to = down(band[2], band[3]) elseif kind.walk > 0 and kind.both and i == 1 then from, to = down(band[3], band[2]) end
        box({ material = look[1], x = (band[2] + band[3]) / 2, top = skin + look[2], width = band[3] - band[2], height = skin + look[2] + 0.05, from = from, to = to })
        local before = bands[i - 1] and bands[i - 1][1]
        if band[1] == 'lane' and before == 'lane' then paint(band[2], true)
        elseif band[1] == 'lane' and before == 'shoulder' or band[1] == 'shoulder' and before == 'lane' then paint(band[2], false)
        elseif band[1] == 'lane' and before and before ~= 'cycle' then paint(band[2] + 0.35, false)
        elseif before == 'lane' and band[1] ~= 'cycle' then paint(band[2] - 0.35, false) end
        -- between the two directions of a highway stands a wall
        if band[1] == 'verge' and before == 'lane' and bands[i + 1] and bands[i + 1][1] == 'lane' and road >= 20 then
            box({ material = 'concrete', x = (band[2] + band[3]) / 2, top = 0.95, width = 0.5, height = 0.95 })
        end
    end
    -- the joints at both ends
    for _, m in ipairs({ over, all - over }) do box({ material = 'metal', x = middle, top = line, width = wide - 0.6, height = 0.02, from = m - 0.2, to = m + 0.2 }) end

    -- walls and rails
    for side, x in pairs({ [-1] = left, [1] = right }) do
        if set.Wall > 0 then box({ material = 'concrete', x = x, top = set.Wall, width = 0.3, height = set.Wall }) end
        if set.Rail > set.Wall then
            box({ material = 'metal', x = x, top = set.Rail, width = 0.12, height = 0.1 })
            box({ material = 'metal', x = x, top = set.Rail - 0.05, width = 0.1, height = set.Rail - set.Wall, every = set.Posts, long = 0.1, from = 0.5, to = all })
        end
        if set.Lamps > 0 and length > 60 then
            local from = over + set.Lamps / 2 + (side > 0 and set.Lamps / 2 or 0)
            box({ material = 'metal', x = x, top = set.LampHeight, width = 0.2, height = set.LampHeight, every = set.Lamps * 2,
                    long = 0.2, from = from, to = all - over })
            box({ material = 'metal', x = x - side * 1.1, top = set.LampHeight, width = 2.2, height = 0.12,
                    every = set.Lamps * 2, long = 0.14, from = from, to = all - over })
            box({ material = 'white', x = x - side * 2.1, top = set.LampHeight - 0.1, width = 0.8, height = 0.08,
                    every = set.Lamps * 2, long = 0.3, from = from, to = all - over })
        end
    end

    -- pillars where the blocks have theirs, one beam over each row; and a wall of concrete under both ends
    local edge = 2.5
    local spans, count = max(1, ceil(length / kind.span)), max(2, ceil((wide - 2 * edge) / kind.between) + 1)
    if kind.odd and spans % 2 == 0 then spans = spans + 1 end           -- none in the middle: something goes under it there
    local under = -thick - 0.32
    for row = 1, spans - 1 do
        local m = over + length * row / spans
        local px, pz, h = at(m)
        box({ material = 'concrete', x = middle, top = under - 0.5, width = wide - 1.5, height = 1, from = m - set.Pier * 0.7, to = m + set.Pier * 0.7 })
        for i = 0, count - 1 do
            local side = left + edge + (wide - 2 * edge) * i / (count - 1)
            local ground = height(px + cos(h) * side, pz - sin(h) * side) or bridge.top - 20
            box({ material = 'concrete', x = side, top = under - 0.6, width = 1.5, long = set.Pier, from = m, to = m, foot = min(ground, bridge.top - 3) - 2 })
        end
    end
    for _, m in ipairs({ over - 0.9, all - over + 0.9 }) do
        local px, pz, h = at(m)
        local low = bridge.top - thick - 4
        for _, side in ipairs({ left, middle, right }) do low = min(low, height(px + cos(h) * side, pz - sin(h) * side) or low) end
        box({ material = 'concrete', x = middle, top = -0.1, width = wide, long = 1.8, from = m, to = m, foot = max(low, bridge.top - 30) - 1 })
    end
    return boxes
end

--- Where a place m metres along the places is, and the direction there (radians).
-- the metres of every place, once for each bridge: a long one is asked for hundreds of places
local along = setmetatable({}, { __mode = 'k' })
function BridgeAt(places, m)
    local at, n = along[places], #places / 4
    if not at then
        at = { 0 }
        for i = 2, n do
            local dx, dz = places[i * 4 - 3] - places[i * 4 - 7], places[i * 4 - 1] - places[i * 4 - 5]
            at[i] = at[i - 1] + sqrt(dx * dx + dz * dz)
        end
        along[places] = at
    end
    local a, b = 1, n
    while b - a > 1 do
        local c = floor((a + b) / 2)
        if at[c] >= m then b = c else a = c end
    end
    local p, q = (a - 1) * 4, a * 4
    local dx, dz, l = places[q + 1] - places[p + 1], places[q + 3] - places[p + 3], at[a + 1] - at[a]
    m = m - at[a]
    return places[p + 1] + dx / l * m, places[p + 3] + dz / l * m, atan2(dx, dz)
end

CreateThread(function()
    local file = GetWorldFile('bridges')
    if not file then return end
    local laid, metres = 0, 0
    for i, bridge in ipairs(file.bridges or {}) do
        local kind = file.kinds[bridge.kind]
        if kind and kind.cover then
            local places, length = BridgePlaces(bridge.line, bridge.top, set.Over)
            local boxes = BridgeBoxes(bridge, kind, length, function(m) return BridgeAt(places, m) end,
                function(x, z) return tonumber((GetTerrainHeight(x, z))) end)
            local pieces, wrong = PlaceTrackLine(places, { track = false, tolerance = 0.03, build = boxes })
            if pieces then laid, metres = laid + 1, metres + length else
                print(('^1bridges: number %d is not there: %s'):format(i, tostring(wrong))) end
            Wait(0)
        end
    end
    if laid > 0 then print(('bridges: %d laid, %d m together'):format(laid, metres)) end
end)
