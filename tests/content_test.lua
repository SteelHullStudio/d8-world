-- luajit tests/content_test.lua resources/d8-world: what the content scripts change in the game's own lists: with our own streets the game strews nothing over them, every other map keeps the game as it is.
local root = arg[1] or 'resources/d8-world'
local good, bad = 0, 0
local function check(ok, text) if ok then good = good + 1 print('ok   ' .. text) else bad = bad + 1 print('FAIL ' .. text) end end
local real, STREWN = print, '/worldgeneration/pois/poi/blockontop'
--- All content scripts, in the order of resource.lua, with these settings. Gives back what they changed: { file, what, where }, and what they said.
local function Content(preset, change)
    for _, g in ipairs{ 'Presets', 'Options', 'Own', 'City', 'Street', 'StreetRules', 'Wear', 'Signs', 'Roadside', 'AddWorldStep', 'CreateThread' } do _G[g] = nil end
    local done, said = {}, {}
    dofile(root .. '/config.default.lua')
    Config.Preset = preset
    if change then change() end
    function PatchXml(file, what, where) done[#done + 1] = { file, what, where } end
    print = function(s) said[#said + 1] = tostring(s) end
    local ok, why = pcall(function()
        for _, f in ipairs{ 'shared/own', 'shared/buildings', 'shared/city', 'shared/options', 'shared/pause', 'shared/roadside', 'shared/signs', 'shared/sizes', 'shared/streets', 'shared/strips', 'shared/wear',
            'presets/example', 'presets/greatlake', 'presets/green-island', 'presets/heartland', 'presets/vanilla', 'content/oil', 'content/streets' } do dofile(root .. '/' .. f .. '.lua') end
    end)
    print = real
    if not ok then said[#said + 1] = tostring(why) end
    local strewn = 0
    for _, d in ipairs(done) do if d[1] == 'biomes.xml' and d[2] == 'remove' and d[3] == STREWN then strewn = strewn + 1 end end
    return strewn, #done, said
end
for _, map in ipairs{ 'greatlake', 'example' } do
    local strewn, _, said = Content(map)
    check(strewn == 1 and #said == 0, ('%s: the game strews nothing over our streets (%s)'):format(map, said[1] or 'and says nothing'))
    strewn, _, said = Content(map, function() Config.Streets = { strewn = true } end)
    check(strewn == 0 and #said == 0, ('%s with strewn = true: as the game has it (%s)'):format(map, said[1] or 'and says nothing'))
end
for _, map in ipairs{ 'heartland', 'green-island', 'vanilla' } do
    local strewn, _, said = Content(map)
    check(strewn == 0 and #said == 0, ('%s has the streets of the game: they stay as they are (%s)'):format(map, said[1] or 'and says nothing'))
end
local strewn = Content('heartland', function() Config.Streets = { strewn = false } end)
check(strewn == 0, 'and a setting for our own streets does not change that')
print(('%d good, %d wrong'):format(good, bad)) os.exit(bad == 0 and 0 or 1)
