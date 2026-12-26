RegisterNetEvent('d8-world:ground', function(layer, tint)
    if SetGroundTint then SetGroundTint(layer, { tint.r or 1, tint.g or 1, tint.b or 1, saturation = tint.saturation or 1 }) end
end)
TriggerServerEvent('d8-world:ground')
