-- How the wall round the middle of the capital (world/wall.lua) looks from afar. It is made of blocks of the game, and
-- those stop being drawn a few tens of metres away. So just inside every container hangs a plain box in its colour,
-- which a player's game draws from `near` metres on and nobody bumps into: closer by it is not there at all. What
-- people broke out of the wall still shows as whole from that far. Settings: wall.sight in shared/city.lua,
-- Config.City; sight = false: the wall is only seen from close by.
local rules = City.Rules()
local sight = rules and rules.wall and rules.wall.sight
if not sight then return end

CreateThread(function()
    local names, rest, lines, boxes = { metal = true }, Pause(function() return 4 end), 0, 0
    for n = 1, 9 do
        local file = GetWorldFile(n == 1 and 'wall' or 'wall' .. n)
        if not file then break end
        if n == 1 then
            -- a Day8Core from before 0.7.259 does not know the word near, and would draw it in front of everybody's nose
            local ok, why = pcall(PlaceTrackLine, {}, { track = false, near = -1 })
            if ok or not tostring(why):find('near') then return end
            if GetGameSurfaces then for _, s in ipairs(GetGameSurfaces()) do names[s.name] = true end end
        end
        local look = {}
        for i, colour in ipairs(file.colours) do
            local l = sight.look[colour] or sight.look.other or 'metal'
            if type(l) ~= 'table' then l = { l } end
            look[i] = { material = names[l[1]] and l[1] or 'metal', color = l[2], thin = colour == 'other' }
        end
        for _, side in ipairs(file.lines) do
            -- metres in from its line are metres to the left of it: outside is to the right
            local dx, dz = ({ [0] = 0, 1, 0, -1 })[side.d], ({ [0] = 1, 0, -1, 0 })[side.d]
            local yaw, b, build = (side.d * 90 + 270) % 360, side.boxes, {}
            for i = 1, #b, 6 do
                local l = look[b[i + 5]]
                local deep, off = l.thin and 2.2 or 2.86, 0.07
                build[#build + 1] = { material = l.material, color = l.color, x = -(b[i + 2] + 1.5), width = deep,
                    top = b[i + 3] + b[i + 4] - off, height = b[i + 4] - off, from = b[i] + off, to = b[i + 1] - off }
            end
            local places = { side.x, file.y, side.z, yaw, side.x - dz * side.long, file.y, side.z + dx * side.long, yaw }
            local made, why = PlaceTrackLine(places, { track = false, near = sight.near or 30, range = sight.far or 1200,
                    piece = 24, build = build })
            if made then lines, boxes = lines + 1, boxes + #build else print('^1wall: a piece of it is only seen from close by: '
                    .. tostring(why)) end
            rest(6)
        end
    end
    if lines > 0 then Own.Detail(('wall: seen from afar by %d lines with %d boxes'):format(lines, boxes)) end
end)
