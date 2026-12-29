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

function AddWorldStep(step, work) add(step, function(w) if not off then work(w) end end) end

-- A drawn map only fits a world of its own size.
local P, name = WorldSettings(function() end)
add('setup', function(w)
    if not P.size or P.size == w.size then return end
    off = true
    print(("the map '%s' is for a world of %d m and this one is %d m: the game makes its own world. "
        .. 'Put  world_size %d  in day8.cfg and make the world again'):format(name, P.size, w.size, P.size))
end)
