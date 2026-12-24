-- The look of drawn roads: smooth asphalt with lines, kerbs, cycle paths, guard rails and traffic lights, laid as models along the
-- lines the world was made with (GetWorldFile('roads')). The ground under them is the game's own: that is what you walk and drive on.
local Look = {}
local file = GetWorldFile('roads')
if not file or (Config and Config.Roads == false) then return end

local sin, cos, rad, deg, sqrt, atan2, max = math.sin, math.cos, math.rad, math.deg, math.sqrt, math.atan2 or math.atan, math.max
local UP, LINE = 0.05, 0.062                -- metres the asphalt and the lines lie over the ground

local function band(b, material, from, to, top, m1, m2) b[#b + 1] = { material = material, x = (from + to) / 2, width = to - from, top = top or UP, height = 0.2, from = m1 or 0, to = m2 } end
local function paint(b, x, width, m1, m2, dash) b[#b + 1] = { material = 'white', x = x, width = width, top = LINE, height = 0.02, from = m1 or 0, to = m2, every = dash, long = dash and dash / 3 } end
local function kerb(b, x, m1, m2) band(b, 'concrete', x - 0.1, x + 0.1, 0.14, m1, m2) end
local function guard(b, x, m1, m2)
    b[#b + 1] = { material = 'metal', x = x, width = 0.22, top = 0.78, height = 0.32, from = m1, to = m2 }
    b[#b + 1] = { material = 'metal', x = x, width = 0.12, top = 0.7, height = 0.8, from = m1 + 0.5, to = m2, every = 4, long = 0.12 }
end

function Look.highway(b, l)
    band(b, 'asphalt', -11.5, -1, UP, 0, l) band(b, 'asphalt', 1, 11.5, UP, 0, l) band(b, 'concrete', -1, 1, 0.1, 0, l)
    b[#b + 1] = { material = 'concrete', x = 0, width = 0.5, top = 0.95, height = 0.9, from = 0, to = l }
    for s = -1, 1, 2 do
        paint(b, s * 1.4, 0.2, 0, l) paint(b, s * 5.1, 0.15, 6, l, 12) paint(b, s * 8.9, 0.2, 0, l)
        guard(b, s * 12.1, 150, l - 150)     -- open where the exits leave
    end
end
function Look.slip(b, l) band(b, 'asphalt', -3, 3, UP - 0.006, 0, l) paint(b, -2.7, 0.2, 60, l) paint(b, 2.7, 0.2, 60, l) end
function Look.main(b, l)
    band(b, 'asphalt', -3.5, 3.5, UP, 0, l) paint(b, 0, 0.15, 3, l - 14, 9)
    for s = -1, 1, 2 do
        paint(b, s * 3.25, 0.15, 0, l - 9) kerb(b, s * 3.65, 0, l - 9)
        band(b, 'red', s > 0 and 4.6 or -6.8, s > 0 and 6.8 or -4.6, UP, 0, l - 12)       -- cycle path
        band(b, 'concrete', s > 0 and 6.9 or -8.3, s > 0 and 8.3 or -6.9, 0.12, 0, l - 12)   -- pavement
    end
end
function Look.patch(b, l) band(b, 'asphalt', -5, 5, UP, -0.0, l) end
function Look.ring(b, l)
    band(b, 'asphalt', -3.6, 3.6, UP - 0.005, 0, l)
    -- the circle runs the way the traffic goes, so its middle is on the left: a red rim for long vehicles, then the kerb
    band(b, 'red', -5, -3.6, 0.1, 0, l) kerb(b, -5.1, 0, l) paint(b, 3.3, 0.15, 0, l, 2) paint(b, -3.4, 0.15, 0, l)
end
function Look.cycle(b, l) band(b, 'red', -1.2, 1.2, UP + 0.008, 0, l) paint(b, -1.1, 0.1, 0, l, 1.5) paint(b, 1.1, 0.1, 0, l, 1.5) end

local function places(line)
    local out, length, n = {}, 0, #line / 3
    for i = 1, n do
        local a, c = max(1, i - 1), i < n and i + 1 or n
        local dx, dz = line[c * 3 - 2] - line[a * 3 - 2], line[c * 3] - line[a * 3]
        local k = #out out[k + 1], out[k + 2], out[k + 3], out[k + 4] = line[i * 3 - 2], line[i * 3 - 1], line[i * 3], deg(atan2(dx, dz))
        if i > 1 then length = length + sqrt((line[i * 3 - 2] - line[i * 3 - 5]) ^ 2 + (line[i * 3 - 1] - line[i * 3 - 4]) ^ 2 + (line[i * 3] - line[i * 3 - 3]) ^ 2) end
    end
    return out, length
end
local function lay(p, boxes, closed) return PlaceTrackLine(p, { track = false, tolerance = 0.03, closed = closed or nil, build = boxes }) end

-- a pole on the right with an arm over the lane, for who comes along the line
local function lights(p, half, back)
    local k = #p - 3
    local h = rad(p[k + 3]) local x, z = p[k] - sin(h) * back, p[k + 2] - cos(h) * back
    local short = { x, p[k + 1], z, p[k + 3], x + sin(h) * 0.6, p[k + 1], z + cos(h) * 0.6, p[k + 3] }
    local b, pole = {}, half + 0.9
    local function box(m, x_, w, top, tall, long) b[#b + 1] = { material = m, x = x_, width = w, top = top, height = tall, from = 0.3, to = 0.3, every = 1, long = long } end
    box('metal', pole, 0.18, 5.6, 5.6, 0.18) box('metal', pole - 2, 4, 5.6, 0.14, 0.14)
    for _, at in ipairs({ { pole, 3.4 }, { pole - 3.4, 5.5 } }) do
        box('metal', at[1], 0.42, at[2], 1.15, 0.3)
        box('red', at[1], 0.24, at[2] - 0.1, 0.24, 0.36) box('yellow', at[1], 0.24, at[2] - 0.45, 0.24, 0.36) box('metal', at[1], 0.24, at[2] - 0.8, 0.24, 0.36)
    end
    return lay(short, b)
end

-- the four round corners of a crossing, 6 m, along the short line over its middle
local function corners(line)
    local n = #line
    local mx, y, mz = (line[1] + line[n - 2]) / 2, line[2], (line[3] + line[n]) / 2
    local h = atan2(line[n - 2] - line[1], line[n] - line[3])
    local fx, fz, rx, rz = sin(h), cos(h), cos(h), -sin(h)
    for _, f in ipairs({ -1, 1 }) do for _, r in ipairs({ -1, 1 }) do
        local x, z = mx + fx * f * 9.5 + rx * r * 9, mz + fz * f * 9.5 + rz * r * 9
        local middle, p = atan2(mz - z, mx - x), {}
        for i = 0, 8 do
            local a = middle + rad(-50 + i * 12.5)
            local k = #p p[k + 1], p[k + 2], p[k + 3], p[k + 4] = x + cos(a) * 7.4, y, z + sin(a) * 7.4, deg(atan2(-sin(a), cos(a)))
        end
        local b, l = {}, 7.4 * rad(100)
        band(b, 'asphalt', -1.4, 1.4, UP - 0.012, 0, l) kerb(b, -1.4, 0.6, l - 0.6)
        lay(p, b)
    end end
end

CreateThread(function()
    local laid, metres = 0, 0
    for i, r in ipairs(file.roads or {}) do
        local p, l = places(r.line)
        local b = {}
        if Look[r.kind] then
            Look[r.kind](b, l)
            local half = r.kind == 'main' and 3.5 or 3
            if r.zebra then for x = -half + 0.5, half - 0.4, 1 do paint(b, x, 0.5, l - 8, l - 5) end end
            local stop = r.zebra and l - 9.5 or l - 5.5
            if r.finish == 'lights' then paint(b, half / 2 + 0.05, half - 0.4, stop, stop + 0.4)
            elseif r.finish == 'teeth' then for x = 0.4, half - 0.3, 0.6 do paint(b, x, 0.35, l - 1.4, l - 0.7) end end
            local pieces, wrong = lay(p, b, r.closed)
            if pieces then laid, metres = laid + 1, metres + l else print(('road %d (%s) is not there: %s'):format(i, r.kind, tostring(wrong))) end
            if r.finish == 'lights' then
                local ok, why = lights(p, half, l - stop + 0.6)
                if not ok then print(('no traffic light at road %d: %s'):format(i, tostring(why))) end
            end
            if r.kind == 'patch' then corners(r.line) end
            Wait(0)
        end
    end
    print(('%d roads with a model, %d m'):format(laid, metres))
end)
