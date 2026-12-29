-- The game's sand is orange desert ground. In a world with beaches of its own the players get it in the colour of Config.Beach.
local tint = Own.Over('Beach', { layer = 7, r = 1.5, g = 1.55, b = 1.3, saturation = 0.32 })
if not tint.Enabled or not GetWorldFile('shore') then return end

RegisterNetEvent('d8-world:ground', function() TriggerClientEvent('d8-world:ground', source, tint.layer, tint) end)
