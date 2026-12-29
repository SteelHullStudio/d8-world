-- Docks: how the game's own docks stand to the water, for the places of a drawing (drawing.places) and your own w:poi.
-- BuildingRules: which buildings belong where, for presets with buildings = 'by place'. Your own list: Config.Buildings
-- in config.lua, in the same form (docs of Day8Core, WORLD_STAGE.md, "Buildings that belong"). Only counts when the
-- server makes a new world.
-- A name is the beginning of the name of a building. The first rule that holds goes first; a building named here comes
-- only where its rule holds.
Docks = {
    -- below = blocks of it under the water, land = metres of the ground behind it above the water, over = the part of
    -- it that stands over water, front = where its front door looks. Measured where the game itself has them.
    docks_01 = { below = 9, land = 2, over = 0.5, front = 'land' },     -- bait shop with a pier
    docks_02 = { below = 1, land = 3, over = 0.35, front = 'land' },    -- fishing village
    docks_03 = { below = 6, land = 4, over = 0.45, front = 'land' },    -- fishery and sheds at a quay
    docks_04 = { below = 13, over = 1, road = false },                  -- a hut on poles in the water
    docks_05 = { below = 6, land = 1, over = 0.55, front = 'water' },   -- boats
}

BuildingRules = {
    -- outside the towns
    { at = 'wild', biome = 'snow', take = { 'lodge', 'cabin', 'ranger_station', 'site_camp', 'cave' } },
    { at = 'wild', road = 170, most = 26, take = { 'gas_station', 'motel', 'rest_area', 'roadside_restaurant', 'roadside_park',
            'roadside_strip', 'roadside_truckstop', 'weigh_station',
        'diner', 'site_vendor', 'radio_station', 'utility_substation' } },
    { at = 'wild', steep = 35, take = { 'quarry', 'mine', 'cave', 'bunker', 'bombshelter' } },
    { at = 'wild', water = 130, take = { 'cabin', 'site_camp', 'site_shack', 'survivor_camp' } },
    { at = 'wild', trees = { 0, 0.4 }, flat = 30, take = { 'farm', 'barn', 'remnant_farm', 'abandoned_house', 'house_old_ranch',
            'house_old_victorian', 'rural_', 'field_concert', 'water_tower' } },
    { at = 'wild', trees = { 0.4, 1 }, take = { 'cabin', 'ranger_station', 'site_camp', 'site_shack', 'sawmill', 'survivor_camp',
            'lot_film', 'bombshelter' } },
    -- in the towns the game keeps shops, offices, factories and houses apart itself. Villages have far more plots than
    -- there are houses for them.
    { at = 'countryresidential', also = 'residential', never = 'house_modern' },
    { at = 'residential', also = 'countryresidential', never = 'trailer' },
    -- A village in the forest calls this quarter forest_rural. The game has few buildings for a small plot here, and half of
    -- them are water towers and masts: one kind of each here and one in the middle of a village, or they stand in a row.
    { at = { 'rural', 'forest_rural' }, also = 'countryresidential',
        never = { 'trailer', 'water_tower_02', 'water_tower_03', 'utility_celltower_01', 'utility_celltower_02' } },
    { at = 'countrytown', never = { 'water_tower_01', 'water_tower_03', 'utility_celltower_01', 'utility_celltower_03' } },
    { at = 'commercial', also = 'countrytown' },
    -- The capital: every landmark once and only here, the tallest in the middle, and harder the nearer the middle (tier).
    { at = 'downtown', towns = 'citybig', centre = { 0, 235 }, most = 1, take = 'skyscraper_01' },
    { at = 'downtown', towns = 'citybig', centre = { 0, 235 }, most = 1, take = 'skyscraper_03' },
    { at = 'downtown', towns = 'citybig', centre = { 0, 235 }, most = 4,
        take = { 'skyscraper_04', 'hotel_ostrich', 'skyscraper_02', 'theater_stage' } },
    { at = 'downtown', towns = 'citybig', centre = { 235, 5000 }, most = 2, take = { 'courthouse', 'church_01' } },
    { at = 'downtown', towns = 'citybig', centre = { 0, 235 }, tier = { 4, 5 } },
    { at = 'downtown', towns = 'citybig', centre = { 235, 5000 }, tier = { 3, 4 } },
    { at = 'commercial', towns = 'citybig', most = 3, take = { 'hospital', 'football_stadium', 'apartments_06' } },
    { at = 'commercial', towns = 'citybig', centre = { 0, 480 }, tier = { 3, 5 } },
    { at = 'industrial', towns = 'citybig', most = 2, take = { 'factory_01', 'factory_02' } },
    { at = 'rural', towns = 'citybig', most = 2, take = { 'prison', 'school_01' } },
    { at = 'residential', towns = 'citybig', centre = { 400, 5000 }, tier = { 0, 2 } },
}

-- Which part of a town is what: { towns = kinds of town, district = ..., where }. The first rule that holds takes a
-- street tile (150 m), what is left becomes the district of the last rule. centre = metres from the middle, side =
-- degrees (0 north, 90 east), near = a line, here the railway. Your own: Config.Quarters.
QuarterRules = {
    { towns = 'citybig', district = 'downtown', centre = { 0, 235 } },                          -- the towers
    { towns = 'citybig', district = 'industrial', centre = { 235, 5000 }, side = { 78, 138 } },   -- east, at the railway
    -- north: the station and the hospital
    { towns = 'citybig', district = 'commercial', centre = { 235, 640 }, side = { 338, 78 } },
    -- south-west: the prison and the school at the edge
    { towns = 'citybig', district = 'rural', centre = { 400, 5000 }, side = { 180, 236 }, most = 2 },
    { towns = 'citybig', district = 'downtown', centre = { 235, 480 }, side = { 222, 270 } },     -- west: courthouse and offices
    { towns = 'citybig', district = 'residential' },
    { towns = 'city', district = 'downtown', centre = { 0, 120 }, most = 3 },
    { towns = { 'city', 'town' }, district = 'industrial', near = { 'rail', 400 }, centre = { 120, 5000 }, most = 3 },
    { towns = { 'city', 'town' }, district = 'commercial', centre = { 0, 260 }, most = 4 },
    { towns = { 'city', 'town' }, district = 'residential' },
}
