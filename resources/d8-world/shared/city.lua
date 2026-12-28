-- What makes the capital more than a large town, and where the largest buildings of the game stand: each once in the world, with what belongs before it, and the tall ones
-- in the middle of the capital. Only for towns with streets of ours (preset: streets = 'own'); world/city.lua makes it, out of blocks and parts of the game.
-- Your own: Config.City in config.lua, or city = { ... } in a preset, in the same form. It is laid over this field by field; a list is replaced as a whole, and
-- Config.City = false takes all of it away. Only counts when the server makes a new world.
CityRules = {
    -- Large buildings. Each gets a square of a town of its own, one with a single way in: a street along its front, its own drives over the pavement, and a court before it.
    --   1       the name of the building in the game
    --   towns   the kinds of town it may stand in, the first the best
    --   near    the parts of a town it wants to be in or beside, the first the best
    --   far     true: as far from the middle of the town as can be, else rather near to it
    --   drives  where its own ways for cars come out at its front, metres from its left as you stand before it (they are in the building itself)
    --   court   what lies before it: one of the courts below; false: only the street
    landmarks = {
        { 'hospital_01', towns = { 'citybig' }, near = { 'commercial', 'residential' }, drives = { 6.5, 92.5 }, court = 'hospital' },
        { 'football_stadium', towns = { 'citybig' }, near = { 'commercial', 'rural' }, drives = { 6.5, 92.5 }, court = 'stadium' },
        { 'factory_01', towns = { 'citybig' }, near = { 'industrial', 'rural' }, drives = { 82.5 }, court = 'works' },
        { 'school_01', towns = { 'citybig' }, near = { 'residential' }, drives = { 27, 38, 92 }, court = 'school' },
        { 'prison_01', towns = { 'citybig' }, near = { 'rural' }, far = true, drives = { 24.5, 64.5, 92.5 }, court = 'prison' },
        { 'base_military_01', towns = { 'citybig' }, near = { 'rural' }, far = true, drives = { 38.5 }, court = 'army' },
        { 'apartments_06', towns = { 'citybig' }, near = { 'residential' }, drives = { 6.5, 92.5 }, court = 'flats' },
        -- the other towns
        { 'soccer_stadium_01', towns = { 'city', 'town' }, near = { 'rural', 'commercial' }, drives = { 6.5, 92.5 }, court = 'stadium' },
        { 'factory_02', towns = { 'city', 'town' }, near = { 'industrial' }, drives = { 16, 34, 66, 94 }, court = 'works' },
        { 'hotel_02', towns = { 'city', 'town' }, near = { 'commercial', 'downtown' }, drives = { 6.5, 92.5 }, court = 'hotel' },
        { 'prison_02', towns = { 'city', 'town' }, near = { 'rural' }, far = true, drives = { 50, 91 }, court = 'prison' },
        { 'school_02', towns = { 'city', 'town' }, near = { 'residential' }, drives = { 19, 81 }, court = 'school' },
        { 'nursing_home_01', towns = { 'city', 'town' }, near = { 'residential' }, drives = { 6.5, 92.5 }, court = 'hospital' },
        { 'utility_refinery_02', towns = { 'city', 'town' }, near = { 'industrial', 'rural' }, far = true, drives = { 20 }, court = 'works' },
        { 'store_grocery_02', towns = { 'city', 'town' }, near = { 'commercial', 'residential' }, drives = { 6.5, 92.5 }, court = 'shop' },
        { 'hotel_03', towns = { 'town', 'city' }, near = { 'commercial', 'rural' }, drives = { 6.5, 92.5 }, court = 'hotel' },
        { 'warehouse_01', towns = { 'town', 'city' }, near = { 'industrial' }, drives = { 5.5, 17, 88 }, court = 'works' },
        { 'store_hardware_03', towns = { 'town', 'city' }, near = { 'commercial', 'industrial' }, drives = { 6.5, 92.5 }, court = 'shop' },
        { 'school_03', towns = { 'town', 'city', 'countrytown' }, near = { 'residential', 'countryresidential' }, drives = { 15, 93 }, court = 'school' },
        { 'store_gun_02', towns = { 'town', 'city', 'countrytown' }, near = { 'commercial', 'rural' }, drives = { 36.5, 73.5 }, court = 'shop' },
        { 'store_gun_01', towns = { 'countrytown', 'town' }, near = { 'rural' }, drives = { 71.5 }, court = 'shop' },
    },
    never = {},         -- names of buildings that stay out of it: they come where the game has them, or not at all
    share = 6,          -- a town gets one of them for every so many squares (of 150 m) that it has
    way = 'village',    -- the kind of street that goes to them, from the first through street on

    -- What lies before a large building: 150 metres wide and 50 deep, with the street that comes in in the middle (12 wide), and the one along the front from 38 metres on. Places are
    -- in whole metres: first to the right of the middle of the street that comes in (below 0: to the left), then away from where it comes in.
    --   parking   a car park at the 'left' or the 'right' side, or both ('carpark' in shared/streets.lua); it takes 6 to 70 metres aside, from 12 to 32
    --   ways      where cars get onto it from the street along the front: metres aside, seven metres wide
    --   ground    { 'asphalt', 'concrete' or 'gravel', from: aside, in, to: aside, in }
    --   rows      { which (things in shared/streets.lua), from: aside, in, to: aside, in, every = metres (1), turn = degrees (0: it looks to who comes in), share = how likely (1) }.
    --             Where a street goes through a row there is an opening
    --   things    { which, aside, in, degrees it is turned, how likely, street = true: also on a street }
    --   parts     { part of the game, aside, in, wide, deep, looks = 'street' (to who comes in), 'building', 'left' or 'right' }: its nearest left corner, and its size as it stands
    --   sides     { which, every = metres }: a row at both sides of the building itself
    courts = {
        hospital = {
            parking = { 'right' }, ways = { -55 }, ground = { { 'asphalt', -64, 28, -46, 38 } }, sides = { 'tree', every = 11 },
            things = { { 'ambulance', -62, 33, 180 }, { 'ambulance', -51, 33, 180 }, { 'ambulance', -47, 33, 180, 0.6 }, { 'flag', -12, 35 }, { 'flag', -15, 35 }, { 'flag', -18, 35 }, { 'bin', 26, 35 },
                { 'lamp', -14, 14 }, { 'lamp', -42, 26 }, { 'lamp', -45, 4 } },
            parts = { { 'part_bus_stop_01', 13, 33, 9, 4, looks = 'building' }, { 'part_sculpture_01', -32, 15, 3, 3, looks = 'street' }, { 'part_helipad_01', -70, 7, 14, 14, looks = 'right' } },
            rows = { { 'hedge', -73, 1, 73, 1 }, { 'tree', -48, 6, -12, 6, every = 12 }, { 'tree', 14, 6, 68, 6, every = 9 }, { 'tree', -40, 30, -22, 30, every = 9 },
                { 'bench', -38, 11, -24, 11, every = 13, turn = 180 }, { 'bench', -38, 23, -24, 23, every = 13 }, { 'tree', 30, 35, 66, 35, every = 9 }, { 'hedge', -43, 36, -21, 36 } },
        },
        stadium = {
            parking = { 'right' }, ways = { -40 }, ground = { { 'concrete', -70, 6, -8, 38 } }, sides = { 'tree', every = 11 },
            things = { { 'bin', -40, 21 }, { 'bin', -24, 21 }, { 'blinker', -10, 10, 90 }, { 'blinker', -10, 26, 90 }, { 'lamp', -52, 20 }, { 'lamp', -28, 20 }, { 'lamp', -12, 34 } },
            parts = { { 'part_kiosk_foodtrailer_01', -66, 9, 11, 7, looks = 'building' }, { 'part_kiosk_foodtrailer_03', -50, 9, 11, 7, looks = 'building' }, { 'part_kiosk_foodtrailer_05', -34, 9, 11, 7, looks = 'building' },
                { 'part_kiosk_01', -20, 28, 6, 5, looks = 'street' } },
            rows = { { 'banner', -66, 35, -10, 35, every = 14 }, { 'parasol', -62, 24, -30, 24, every = 8 }, { 'picnic', -58, 28, -34, 28, every = 8 }, { 'mesh', -73, 2, 73, 2 },
                { 'tree', 14, 6, 68, 6, every = 9 }, { 'tree', 12, 35, 66, 35, every = 9 }, { 'bicycle', -66, 32, -46, 32, every = 3, share = 0.6 } },
        },
        works = {
            ways = { 40, -50 }, ground = { { 'asphalt', 8, 5, 71, 38 }, { 'gravel', -71, 8, -28, 38 } },
            things = { { 'forklift', 52, 30, 90 }, { 'forklift', -34, 26 }, { 'blinker', 9, 4 }, { 'lamp', 10, 20, 90 }, { 'lamp', 50, 5 }, { 'lamp', -26, 20, 270 }, { 'lamp', -52, 5 } },
            parts = { { 'part_semi_truck', 14, 10, 5, 17, looks = 'building' }, { 'part_semi_truck', 24, 10, 5, 17, looks = 'building' }, { 'part_trailer_empty', 34, 12, 11, 5, looks = 'street' },
                { 'part_shipping_container_01', 58, 8, 5, 11, looks = 'street' }, { 'part_shipping_container_03', 64, 8, 5, 14, looks = 'street' }, { 'part_shipping_container_05', -66, 12, 5, 11, looks = 'street' },
                { 'part_pipestack_01', -56, 12, 7, 3, looks = 'street' }, { 'part_pipestack_01', -56, 18, 7, 3, looks = 'street' } },
            rows = { { 'mesh', -73, 2, 73, 2 }, { 'mesh', -73, 3, -73, 48, turn = 90 }, { 'mesh', 73, 3, 73, 48, turn = 90 }, { 'pallet', -44, 12, -32, 12, every = 3, share = 0.7 },
                { 'pallet', -44, 16, -32, 16, every = 3, share = 0.5 }, { 'pallet', 38, 24, 50, 24, every = 3, share = 0.6 }, { 'tree', -23, 6, -11, 6, every = 6 }, { 'tree', -23, 34, -11, 34, every = 6 } },
        },
        school = {
            parking = { 'right' }, ways = { 35 }, ground = { { 'asphalt', -40, 8, -14, 26 }, { 'asphalt', 12, 33, 60, 38 } }, sides = { 'tree', every = 11 },
            things = { { 'hoop', -39, 16, 270 }, { 'hoop', -15, 16, 90 }, { 'swing', -56, 12 }, { 'slide', -56, 20 }, { 'flag', -11, 35 }, { 'picnic', -62, 28 }, { 'picnic', -52, 28 }, { 'bin', -46, 30 },
                { 'lamp', -42, 7 }, { 'lamp', -13, 28 } },
            rows = { { 'mesh', -72, 2, -7, 2 }, { 'mesh', -72, 3, -72, 32, turn = 90 }, { 'mesh', -72, 33, -11, 33 }, { 'mesh', -11, 3, -11, 28, turn = 90 }, { 'hedge', 7, 1, 73, 1 }, { 'schoolbus', 19, 35, 51, 35, every = 16, turn = 90 },
                { 'bicycle', -60, 35, -20, 35, every = 2, share = 0.45 }, { 'tree', -66, 6, -46, 6, every = 10 }, { 'tree', 14, 6, 68, 6, every = 9 }, { 'bench', -44, 10, -44, 24, every = 7, turn = 270 } },
        },
        prison = {
            parking = { 'right' }, ways = { -40 }, ground = { { 'gravel', -58, 8, -26, 38 } },
            things = { { 'concrete', -3, 8, street = true }, { 'concrete', 2, 16, street = true }, { 'concrete', -3, 24, street = true }, { 'blinker', 8, 5 }, { 'bus', -53, 20 }, { 'bus', -47, 20 },
                { 'police', -36, 18 }, { 'police', -32, 18 }, { 'police', -28, 18, 0, 0.6 }, { 'lamp', -42, 9 }, { 'lamp', -60, 30 }, { 'lamp', -24, 30 } },
            parts = { { 'part_tower_guard_modern_01', -71, 4, 11, 9, looks = 'street' }, { 'part_tower_guard_modern_01', -20, 4, 11, 9, looks = 'street' } },
            rows = { { 'wire', -73, 2, 73, 2 }, { 'wire', -73, 3, -73, 48, turn = 90 }, { 'wire', 73, 3, 73, 48, turn = 90 }, { 'wire', -73, 49, -52, 49 }, { 'wire', 52, 49, 73, 49 }, { 'tree', 14, 6, 68, 6, every = 9 } },
        },
        army = {
            ways = { -30, 40 }, ground = { { 'gravel', -70, 7, -12, 38 }, { 'gravel', 12, 7, 70, 38 } },
            things = { { 'concrete', -3, 7, street = true }, { 'concrete', 2, 15, street = true }, { 'concrete', -3, 23, street = true }, { 'concrete', 2, 31, street = true }, { 'blinker', 8, 4 }, { 'stars', 9, 34 },
                { 'army', 34, 13, 90 }, { 'army', 34, 18, 90 }, { 'army', 34, 23, 90, 0.7 }, { 'lamp', -24, 24 }, { 'lamp', 26, 30 }, { 'lamp', 66, 30 } },
            parts = { { 'part_military_camp', -66, 9, 18, 21, looks = 'building' }, { 'part_quonset_small', -43, 10, 7, 9, looks = 'building' }, { 'part_quonset_small', -33, 10, 7, 9, looks = 'building' },
                { 'part_helipad_01', 53, 9, 14, 14, looks = 'left' }, { 'part_tower_guard_modern_01', 12, 5, 11, 9, looks = 'street' }, { 'part_generator_02', -20, 14, 5, 6, looks = 'left' } },
            rows = { { 'wire', -73, 2, 73, 2 }, { 'wire', -73, 3, -73, 48, turn = 90 }, { 'wire', 73, 3, 73, 48, turn = 90 }, { 'wire', -73, 49, -52, 49 }, { 'wire', 52, 49, 73, 49 },
                { 'sandbag', -10, 5, -10, 13, turn = 270 }, { 'sandbag', -22, 35, -12, 35 }, { 'sandbag', 24, 4, 32, 4 } },
        },
        flats = {
            parking = { 'left', 'right' }, sides = { 'tree', every = 11 }, things = { { 'slide', -40, 6 }, { 'lamp', -44, 4 }, { 'lamp', 44, 4 } },
            rows = { { 'hedge', -73, 1, 73, 1 }, { 'tree', -66, 6, -12, 6, every = 9 }, { 'tree', 14, 6, 68, 6, every = 9 }, { 'tree', -66, 35, -12, 35, every = 9 }, { 'tree', 14, 35, 68, 35, every = 9 },
                { 'bicycle', -62, 34, -46, 34, every = 2, share = 0.5 } },
        },
        hotel = {
            parking = { 'right' }, sides = { 'tree', every = 11 }, things = { { 'banner', -12, 35 }, { 'flag', -15, 35 }, { 'banner', -18, 35 }, { 'lamp', -22, 20, 90 }, { 'lamp', -52, 30 }, { 'lamp', -52, 5 } },
            parts = { { 'part_sculpture_02', -38, 18, 3, 3, looks = 'street' }, { 'part_bus_stop_01', 13, 33, 9, 4, looks = 'building' } },
            rows = { { 'hedge', -73, 1, 73, 1 }, { 'tree', -66, 7, -14, 7, every = 13 }, { 'tree', -66, 32, -27, 32, every = 13 }, { 'tree', 14, 6, 68, 6, every = 9 }, { 'tree', 30, 35, 66, 35, every = 9 },
                { 'parasol', -58, 13, -46, 13, every = 6 }, { 'parasol', -58, 24, -46, 24, every = 6 }, { 'bench', -44, 18, -30, 18, every = 14, turn = 90 }, { 'planter', -26, 12, -26, 27, every = 5 } },
        },
        shop = {
            parking = { 'left', 'right' }, sides = { 'tree', every = 14 }, parts = { { 'part_bus_stop_01', 13, 33, 9, 4, looks = 'building' } }, things = { { 'banner', -12, 35 }, { 'lamp', -44, 4 }, { 'lamp', 44, 4 } },
            rows = { { 'hedge', -73, 1, 73, 1 }, { 'tree', -66, 6, -12, 6, every = 13 }, { 'tree', 14, 6, 68, 6, every = 13 }, { 'tree', -66, 35, -20, 35, every = 9 }, { 'tree', 30, 35, 66, 35, every = 9 } },
        },
    },

    -- The tall ones: these stand in the middle of the capital, each on the best plot there is, in this order. size: metres of the plot (60). near: 'green' for as near as can be
    -- to the square with trees, else to the middle of the town. apart: metres to all that were put there before it, as far as that goes.
    middle = {
        towns = { 'citybig' }, districts = { 'downtown' },
        buildings = {
            { 'skyscraper_01' },
            { 'skyscraper_03', apart = 190 },
            { 'hotel_ostrich', apart = 190 },
            { 'courthouse_med_01', near = 'green', apart = 75 },
            { 'church_01', near = 'green', apart = 75 },
            { 'skyscraper_04', apart = 100 },
            { 'theater_stage_01', apart = 100 },
            { 'skyscraper_02', size = 42, apart = 90 },
        },
    },
}

City = {}
local rules
--- The rules above, those of the preset over them, and the owner's own over that; false when there is nothing of it.
function City.Rules()
    if rules == nil then
        rules = CityRules
        local preset, own = WorldSettings(function() end).city, Config.City
        if preset ~= nil then rules = preset and Street.Over(rules, preset) end
        if own ~= nil then rules = own and rules and Street.Over(rules, own) end
        rules = rules or false
    end
    return rules
end
