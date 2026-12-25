-- Which buildings belong where, for presets with buildings = 'by place'. Your own list: Config.Buildings in config.lua, in the same form
-- (docs of Day8Core, WORLD_STAGE.md, "Buildings that belong"). Only counts when the server makes a new world.
-- A name is the beginning of the name of a building. The first rule that holds goes first; a building named here comes only where its rule holds.
BuildingRules = {
    -- outside the towns
    { at = 'wild', biome = 'snow', take = { 'lodge', 'cabin', 'ranger_station', 'site_camp', 'cave' } },
    { at = 'wild', road = 170, most = 26, take = { 'gas_station', 'motel', 'rest_area', 'roadside_restaurant', 'roadside_park', 'roadside_strip', 'roadside_truckstop', 'weigh_station',
        'diner', 'site_vendor', 'radio_station', 'utility_substation' } },
    { at = 'wild', steep = 35, take = { 'quarry', 'mine', 'cave', 'bunker', 'bombshelter' } },
    { at = 'wild', water = 130, take = { 'cabin', 'site_camp', 'site_shack', 'survivor_camp' } },
    { at = 'wild', trees = { 0, 0.4 }, flat = 30, take = { 'farm', 'barn', 'remnant_farm', 'abandoned_house', 'house_old_ranch', 'house_old_victorian', 'rural_', 'field_concert', 'water_tower' } },
    { at = 'wild', trees = { 0.4, 1 }, take = { 'cabin', 'ranger_station', 'site_camp', 'site_shack', 'sawmill', 'survivor_camp', 'lot_film', 'bombshelter' } },
    -- in the towns the game keeps shops, offices, factories and houses apart itself. Villages have far more plots than there are houses for them.
    { at = 'countryresidential', also = 'residential', never = 'house_modern' },
    { at = 'residential', also = 'countryresidential', never = 'trailer' },
    { at = 'rural', also = 'countryresidential', never = { 'prison', 'trailer' } },
    { at = 'commercial', also = 'countrytown' },
}
