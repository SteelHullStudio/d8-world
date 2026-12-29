-- luajit tests/bridges_test.lua <folder of d8-world>: both ends of a bridge, with a stand-in for the server. The path for walkers comes down to the ground there.
local root = arg[1] or 'resources/d8-world'
local good = 0
local function check(ok, what) if not ok then error('FAIL ' .. what, 0) end good = good + 1 print('ok ' .. what) end
local function Load(config)
    Config = { Bridges = config }
    CreateThread, GetWorldFile = function(f) f() end, function() end
    dofile(root .. '/shared/own.lua')
    dofile(root .. '/server/bridges.lua')
end
local HIGHWAY = { { 'shoulder', 3 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 4 }, { 'lane', 4 }, { 'lane', 4 }, { 'shoulder', 3 } }
local OVER = { { 'cycle', 2 }, { 'verge', 1 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 1 }, { 'cycle', 2 } }
--- The boxes of a straight bridge of 100 m to the north, its road at 60 m; ground(aside, z) is what you see of the land there, counted from the road.
local function Build(profile, walk, both, ground)
    local bridge = { kind = 'a', top = 60, line = { 0, 0, 0, 100 }, profile = profile }
    local kind = { thick = 2, span = 24, between = 13, walk = walk, both = both }
    local places, length = BridgePlaces(bridge.line, bridge.top, 2.5)
    return BridgeBoxes(bridge, kind, length, function(m) return BridgeAt(places, m) end, function(x, z) return 59 + ground(x, z) end), length + 5
end
--- What lies highest at a place of the deck, x metres to the right of its middle, without walls, rails and beams.
local function Top(boxes, x, m)
    local top
    for _, b in ipairs(boxes) do
        if not b.every and not b.foot and b.top < 0.5 and b.top > -1 and b.width > 0.6 and math.abs(x - b.x) < b.width / 2 and m > b.from and m < b.to and (not top or b.top > top) then top = b.top end
    end
    return top
end
--- The highest step on the way over the path, from the ground at one end to the ground at the other, and how high it is halfway.
local function Walk(boxes, all, x, low1, low2)
    local at, most = low1, 0
    for m = 0.027, all, 0.05 do
        local top = Top(boxes, x, m)
        if not top then return nil, 'nothing lies at ' .. m end
        if math.abs(top - at) > most then most = math.abs(top - at) end
        at = top
    end
    return math.max(most, math.abs(at - low2)), Top(boxes, x, all / 2)
end

Load(nil)
local flat, all = Build(HIGHWAY, 3, false, function() return 0 end)
local step, high = Walk(flat, all, 14.5, 0, 0)
check(step and step < 0.0701 and math.abs(high - 0.16) < 1e-6, ('level land: no step of more than 7 cm (%.3f), the path itself at 16 cm'):format(step or 9))
local fall = Build(HIGHWAY, 3, false, function(x) return x > 14 and -(x - 14) * 0.12 or 0 end)
step = Walk(fall, all, 14.5, -0.06, -0.06)
check(step and step < 0.0901, ('land that falls beside the road: %.3f'):format(step or 9))
local hole = Build(HIGHWAY, 3, false, function() return -5 end)
local last = Top(hole, 14.5, 0.05)
check(last and last > -0.42, 'over a hole the treads stop, they do not go down into it')
for _, b in ipairs(flat) do if b.from < -1e-6 or b.to > all + 1e-6 then check(false, 'a box runs past the end of its line') end end
for x = -12.9, 12.9, 0.7 do local a = Top(flat, x, 0.1) if not a or a < 0.03 then check(false, 'the lanes run to the end of the deck, at ' .. x) end end
check(true, 'the lanes run to the end of the deck')
local two = Build(OVER, 1, true, function(x) return x < 0 and -0.1 or 0 end)
local left, right = Walk(two, all, -7.6, -0.1, -0.1), Walk(two, all, 7.6, 0, 0)
check(left and right and left < 0.0701 and right < 0.0701, ('a path on both sides comes down on both (%.3f, %.3f)'):format(left or 9, right or 9))
local n = #flat
Load({ Step = 0 })
local plain = Build(HIGHWAY, 3, false, function() return 0 end)
check(Top(plain, 14.5, 0.05) == Top(plain, 14.5, 50) and #plain < n, ('Step = 0: the path just ends (%d boxes, %d with treads)'):format(#plain, n))
Load(false)
print(good .. ' checks')
