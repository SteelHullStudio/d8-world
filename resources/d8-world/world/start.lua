-- The first file of this folder: what has to be right before anything of a world is made. When it is not, one line says
-- why and the game makes its own world. A world is never half ours: everything the other files do goes through the
-- AddWorldStep below.
local add, off = AddWorldStep, false

-- 0.7.257 is the first Day8Core that knows how rough a bank is; what came after that has no word here to ask for
-- (min_core_version in resource.lua says what is needed).
local knows = GetProvided and RegisterRoadKind and pcall(RegisterRoadKind, 'village', { { 'lane', 4 } }, { radius = 40, climb = 0.08, rough = 0 })
if not knows then
    add('setup', function()
        print('d8-world needs Day8Core 0.7.260 or newer and this server has an older one: the game makes its own world. '
            .. 'Update Day8Core, then make the world again')
    end)
    AddWorldStep, RegisterRoadKind = function() end, nil           -- the files after this one find nothing to do
    return
end

-- When the last piece of work of the last step is done, the world gets a note that it is finished. A step that fails or
-- takes too long is cut off by Day8Core and everything it did is taken back: then that note is not there, and the server
-- says so at every start (server/edge.lua).
local P, name = WorldSettings(function() end)
local last = 0
function AddWorldStep(step, work)
    if step == 'ground' then last = last + 1 end
    add(step, function(w)
        if off then return end
        work(w)
        if step ~= 'ground' then return end
        last = last - 1
        if last > 0 then return end
        if P.drawing and P.drawing.rails and not w:load('rails') then
            print('no railway: this map has one, and for that the resource d8-rails is needed, with  ensure d8-rails  above  '
                .. 'ensure d8-world  and  d8-rails.World.Enabled true  in day8.cfg, before the world is made')
        end
        local made = w:load('d8world')
        if made then made.done = true w:save('d8world', made) end
    end)
end

-- A drawn map only fits a world of its own size.
add('setup', function(w)
    if not P.size or P.size == w.size then return end
    off = true
    print(("the map '%s' is for a world of %d m and this one is %d m: the game makes its own world. "
        .. 'Put  world_size %d  in day8.cfg, or choose that size in the launcher, and make the world again'):format(name, P.size, w.size, P.size))
end)
