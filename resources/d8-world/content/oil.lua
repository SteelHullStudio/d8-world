-- Oil shale in the strip: patches of it in the wasteland, as the game has them in the desert, with the same rocks on top.
local edge = WorldSettings(function() end).edge       -- what is wrong in the settings is told by the server script

if edge and edge.on and edge.oil then
    PatchXml('biomes.xml', 'insertAfter', "/worldgeneration/biomes/biome[@name='wasteland']/subbiome[last()]", {
        'subbiome', noise = '.04, 0, .3', noiseoffset = '5000, 555',
        { 'layers',
            { 'layer', depth = '2', blockname = 'terrDestroyedStone' },
            { 'layer', depth = '2', blockname = 'terrDirt' },
            { 'layer', depth = '1', blockname = 'terrStone', { 'resource', blockname = 'terrGravel', prob = '.75',
                    rwgGenerationType = 'all' } },
            { 'layer', depth = '*', blockname = 'terrStone',
                { 'resource', blockname = 'terrOreOilDeposit', prob = '.7', rwgGenerationType = 'all' },
                { 'resource', blockname = 'terrGravel', prob = '1', rwgGenerationType = 'all' } },
            { 'layer', depth = '3', blockname = 'terrBedrock' } },
        { 'decorations',
            { 'decoration', type = 'prefab', name = 'deco_shale_vein', checkresource = '-7', onslopes = 'true', prob = '.01',
                rotatemax = '3' },
            { 'decoration', type = 'block', blockname = 'rock01', prob = '.001', rotatemax = '3' },
            { 'decoration', type = 'block', blockname = 'rock02', prob = '.001', rotatemax = '3' } },
    })
end
