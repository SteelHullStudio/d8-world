-- The game's sand is orange desert ground. In a world with beaches of its own the players get it in the colour of Config.Beach.
local tint = Config.Beach
if type(tint) ~= 'table' or not GetWorldFile('shore') then return end

RegisterNetEvent('d8-world:ground', function() TriggerClientEvent('d8-world:ground', source, tint.layer or 7, tint) end)
