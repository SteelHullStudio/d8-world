-- Streets of towns and villages: which kinds there are, which town gets which, which houses stand along them, and the
-- geometry the other scripts share.
-- world/streets.lua plans them (step 'towns') and lets them into the ground (step 'ground'), shared/strips.lua says
-- what they are made of, server/streets.lua lays that as models.
-- For another country, or your own taste: Config.Streets in config.lua, in the same form. It is laid over this field by
-- field; a list (bands, sizes) is replaced as a whole. Only counts when the server makes a new world, but for look,
-- range, slant and strewn: those work at every start.
StreetRules = {
    -- What a street is made of, from left to right in metres: pavement, cycle, trees (a strip of grass), lane, brick (a
    -- lane of bricks), parking.
    -- The line of a street is the middle of its lanes. rank: where two streets meet the higher one runs on, and the
    -- lower one ends on it; pavement and cycle path
    -- of a higher street go on over the mouth. flat: no kerbs, everybody shares it. humps: metres from one to the next.
    -- along: what stands along it (things, below): { which, every = metres, at = where }, and turns = true for one side
    -- and then the other. at: kerb (on the pavement, near the lanes), back (behind the pavement), trees (in the strip
    -- of grass), gutter (beside the lanes, behind their kerb), aside (a wreck beside the lanes, whichever way it stands),
    -- lane (in a lane itself: a truck may not get past it), or parking; gaps: one on every piece of pavement between
    -- two rows of places. share: how many of the places are taken, 0 to 1. bays: { metres of a place along the street, how many in a
    -- row, metres of pavement after them }, { 5.5, 4, 2.5 } when left out; a place that is deeper than it is long is
    -- one that cars stand square in.
    kinds = {
        main = { rank = 3, corner = 8, bands = { { 'pavement', 2 }, { 'cycle', 2 }, { 'trees', 3 }, { 'lane', 3 }, { 'lane', 3 },
                { 'trees', 3 }, { 'cycle', 2 }, { 'pavement', 2 } },
            along = { { 'tall', every = 30, at = 'trees', turns = true }, { 'young', every = 12, at = 'trees', share = 0.9 },
                { 'bench', every = 75, at = 'back' }, { 'bin', every = 70, at = 'kerb' }, { 'bicycle', every = 60, at = 'back' },
                { 'hydrant', every = 160, at = 'kerb' }, { 'mail', every = 300, at = 'kerb' },
                { 'news', every = 220, at = 'back' }, { 'box', every = 200, at = 'back' }, { 'wreck', every = 130, at = 'aside' },
                { 'litter', every = 45, at = 'gutter' } } },
        village = { rank = 2, corner = 8, bands = { { 'pavement', 2 }, { 'cycle', 2 }, { 'lane', 4 }, { 'cycle', 2 },
                { 'pavement', 2 } },
            along = { { 'lamp', every = 32, at = 'kerb', turns = true }, { 'tree', every = 24, at = 'back' },
                { 'bench', every = 110, at = 'back' }, { 'bin', every = 110, at = 'kerb' },
                { 'hydrant', every = 220, at = 'kerb' },
                { 'mail', every = 400, at = 'kerb' }, { 'bicycle', every = 130, at = 'back' },
                { 'wreck', every = 200, at = 'aside' }, { 'litter', every = 80, at = 'gutter' } } },
        residential = { rank = 1, corner = 5, humps = 55, bands = { { 'pavement', 2 }, { 'parking', 2 }, { 'brick', 5 },
                { 'pavement', 2 } },
            along = { { 'lamp', every = 36, at = 'kerb', turns = true }, { 'car', at = 'parking', share = 0.18 },
                { 'tree', every = 30, at = 'back' }, { 'bin', every = 150, at = 'kerb' }, { 'hydrant', every = 260, at = 'kerb' },
                { 'box', every = 280, at = 'back' }, { 'bicycle', every = 120, at = 'back' },
                { 'litter', every = 90, at = 'gutter' } } },
        lane = { rank = 0, corner = 4, flat = true, bands = { { 'brick', 4 } },
            along = { { 'lamp', every = 40, at = 'back', turns = true }, { 'tree', every = 35, at = 'back' } } },
        -- before a large building (shared/city.lua): a car park with trees between the places, and where the building's
        -- own drive crosses the pavement
        carpark = { rank = 0, corner = 4, bays = { 2.5, 8, 2.5 }, bands = { { 'pavement', 1.5 }, { 'parking', 5 }, { 'lane', 6 },
                { 'parking', 5 }, { 'pavement', 1.5 } },
            along = { { 'car', at = 'parking', share = 0.22 }, { 'tree', at = 'gaps' },
                { 'lamp', every = 24, at = 'back', turns = true }, { 'litter', every = 40, at = 'gutter' } } },
        drive = { rank = 0, corner = 4, flat = true, bands = { { 'lane', 7 } } },
        -- a roundabout, its middle at the left (what stands there: world/traffic_islands.lua)
        round = { rank = 4, corner = 7, radius = 14, bands = { { 'apron', 1.5 }, { 'lane', 5.5 }, { 'trees', 3 }, { 'cycle', 2 },
                { 'pavement', 2.5 } },
            along = { { 'tall', at = 'trees', between = 30 } } },
    },
    -- What each kind of town gets (w:town{ kind }). through: from every way in to the middle; side: all others; farm:
    -- to the farms at the edge.
    -- bend: metres a street goes left and right of the middle of its 150 m. radius: of its corners, from the least to
    -- the most. green: metres of the green in the middle, along the street and away from it; courts: how often (0 to 1)
    -- an empty block gets an alley with houses; shut: how often two squares get no way between them; rounds: from how
    -- many through streets on they meet at a roundabout (9: never). traders: how many it gets, up to 4 (below).
    towns = {
        default = { through = 'village', side = 'residential', farm = 'lane', bend = 13, radius = { 22, 42 }, green = { 40, 34 },
            courts = 0.8, rounds = 9, traders = 1 },
        town = { through = 'main', side = 'residential', farm = 'lane', bend = 12, radius = { 24, 45 }, green = { 44, 36 },
            courts = 0.8, rounds = 3 },
        city = { through = 'main', side = 'residential', farm = 'residential', bend = 9, radius = { 26, 45 }, green = { 50, 40 },
            courts = 0.8, shut = 0.12, rounds = 3, traders = 2 },
        citybig = { through = 'main', side = 'residential', farm = 'residential', bend = 8, radius = { 26, 45 },
            green = { 54, 42 }, courts = 0.8, shut = 0.12, rounds = 3, traders = 2 },
    },
    -- The traders: each on the plot of 60 metres nearest to a way into its town, outside the wall when there is one. With
    -- traders = 'everywhere' in the preset they come in turn, as far from their own kind as can be; with 'own biome' it
    -- is the one named here for the biome. A building of your own, of 60 by 60 metres: traders = { mine = 'its_name' }.
    -- When no kind of town gets any (traders = 0), the game says where they come.
    traders = { forest = 'trader_rekt', burnt_forest = 'trader_jen', desert = 'trader_bob', snow = 'trader_hugh',
        wasteland = 'trader_joel' },
    -- The ground for buildings, for every kind of square (district). sizes: metres of the plot and how often, as the
    -- game's buildings need them (25, 42, 60, 100); tags: only buildings with these. back: metres from the pavement to
    -- the plot; apart: from one plot to the next, at least and at most; most: of one size a square.
    plots = {
        default = { sizes = { { 42, 3 }, { 25, 1 } }, back = 2, apart = { 1, 3 } },
        countrytown = { sizes = { { 42, 5, tags = 'nodiagonal' }, { 25, 3, tags = 'nodiagonal' },
                { 60, 1, tags = 'nodiagonal', most = 1 } }, back = 2, apart = { 0, 2 } },
        countryresidential = { sizes = { { 42, 4 }, { 25, 3 } }, back = 2, apart = { 1, 5 } },
        rural = { sizes = { { 60, 4 }, { 100, 2, most = 1 }, { 42, 1 }, { 25, 1 } }, back = 4, apart = { 6, 20 } },
        residential = { sizes = { { 42, 1 } }, back = 4, apart = { 0, 3 } },
        commercial = { sizes = { { 42, 5 }, { 60, 2, most = 2 }, { 100, 1, most = 1 } }, back = 1, apart = { 0, 1 } },
        industrial = { sizes = { { 42, 4 }, { 25, 2 }, { 60, 2, most = 2 }, { 100, 1, most = 1 } }, back = 2, apart = { 1, 4 } },
        downtown = { sizes = { { 42, 4 }, { 25, 4 }, { 60, 2, most = 2 } }, back = 0, apart = { 0, 0 } },
        -- the square where a highway comes in
        gateway = { sizes = { { 60, 1, most = 1, tags = 'nocheckpoint' } }, back = 3, apart = { 4, 12 } },
    },
    -- metres there are at most between a front door and its street more than back says: a street that bends leaves some
    gap = 9,
    askew = 27,         -- degrees a street may turn away from the houses along it, which only stand north, east, south or west
    lower = 0.08,       -- metres the lanes lie below the pavement; pavement and houses are at the level of the town
    -- degrees the side of a kerb leans back from the lanes; 0: upright, and nearly black in its own shadow. Works at
    -- every start
    slant = 45,
    -- metres from the lanes without trees, boulders and wrecks of the wild: the widest of its trees reaches 8.3 as high as
    -- a truck, and 9.8 when it stands a metre lower than the lanes
    wild = 10,
    -- squares without any of them between the houses
    bare = { downtown = true, commercial = true, industrial = true },
    -- What the roads outside are made of (world/land.lua and Day8Core), so a street goes on where they end
    outside = {
        provincial = { { 'cycle', 4 }, { 'verge', 4 }, { 'lane', 3 }, { 'lane', 3 }, { 'verge', 3 } },
        village = { { 'pavement', 2 }, { 'cycle', 2 }, { 'lane', 4 }, { 'cycle', 2 }, { 'pavement', 2 } },
        highway = { { 'shoulder', 3 }, { 'lane', 4 }, { 'lane', 4 }, { 'verge', 4 }, { 'lane', 4 }, { 'lane', 4 },
            { 'shoulder', 3 } },
    },
    -- What stands along the streets: blocks of the game, so players loot and break them, and no download is needed.
    -- false: nothing.
    -- blocks: one of these by chance, { name, how often } when not all are as likely; or a list like that for each
    -- biome. front: where its front looks as the game has the block, in degrees (0 north, 90 east): counted in the
    -- game's own streets. A front looks to the lanes. wide: metres, for a block of two. pole: a block and how many of
    -- it it stands on. lit: how many of the lamps still burn, 0 to 1.
    things = {
        lamp = { blocks = { 'streetLightClassic' }, lit = 0.5 },
        tall = { blocks = { { 'streetLight01', 9 }, { 'streetLightBroken', 2 } }, front = 270,
            pole = { 'corrugatedMetalShapes:pillar50', 9 }, lit = 0.5 },
        -- trees: of these only one whose crown has room where it comes (shared/sizes.lua). young: the small ones in the
        -- strip beside the lanes; tree: behind the pavement what is slim, on a green also the wide ones
        young = { blocks = {
                forest = { { 'treeJuniper4m', 7 }, { 'treeAzalea', 1 }, { 'plantShrub', 1 } },
                desert = { { 'treeCactus03', 3 }, { 'treeCactus02', 3 }, { 'treeJuniper4m', 3 }, { 'treePlainsTree', 1 },
                    { 'plantShrubDead', 1 } },
                snow = { { 'treeJuniper4m', 7 }, { 'plantShrubSnow', 2 } },
                burnt_forest = { { 'treeBurntMaple01', 7 }, { 'treeMountainPineDry21m', 1 }, { 'treeStump', 1 },
                    { 'plantShrubDead', 1 } },
                wasteland = { { 'treeBurntMaple01', 7 }, { 'treeMountainPineDry21m', 1 }, { 'treeStump', 1 },
                    { 'plantShrubDead', 1 } } } },
        tree = { blocks = {
                forest = { { 'treeOakMed01', 9 }, { 'treeOakSml01', 9 }, { 'treePlainsTree2', 6 }, { 'treeJuniper4m', 5 },
                    { 'treeMountainPine27m', 1 }, { 'treeAzalea', 1 }, { 'plantShrub', 1 } },
                desert = { { 'treeOakSml01', 3 }, { 'treeCactus01', 3 }, { 'treeCactus02', 3 }, { 'treeCactus03', 2 },
                    { 'treeJuniper4m', 2 }, { 'treePlainsTree', 1 }, { 'plantShrubDead', 1 } },
                snow = { { 'treeWinterPine19m', 6 }, { 'treeWinterPine13m', 6 }, { 'treeWinterEverGreen', 6 },
                    { 'treeJuniper4m', 3 }, { 'treeMountainPine27m', 1 }, { 'treeMountainPineDry21m', 0.5 }, { 'plantShrubSnow', 1 } },
                burnt_forest = { { 'treeDeadTree02', 5 }, { 'treePineBurntLrg', 4 }, { 'treeDeadTree01', 4 },
                    { 'treePineBurntMed', 3 }, { 'treeBurntMaple01', 4 }, { 'treeMountainPineDry21m', 1 }, { 'plantShrubDead', 1 } },
                wasteland = { { 'treeBurntMaple02', 5 }, { 'treeDeadTree02', 3 }, { 'treeDeadTree01', 4 }, { 'treeBurntMaple01', 5 },
                    { 'treeMountainPineDry21m', 1 }, { 'treeStump', 0.5 }, { 'plantShrubDead', 1 } } } },
        bench = { blocks = { 'parkBenchA', 'parkBenchB' }, front = 0, wide = 2 },
        bin = { blocks = { 'cntDomedTrashCanRandomLootHelper', { 'cntBruteStyleTrashCanRandomLootHelper', 2 } } },
        bollard = { blocks = { { 'decoMetalBollard', 9 }, { 'decoMetalBollardDestroyed01', 1 } } },
        hydrant = { blocks = { { 'fireHydrant', 3 }, 'fireHydrantYellow' }, front = 0 },
        mail = { blocks = { 'cntPostMailbox' }, front = 270 },
        news = { blocks = { 'cntNewspaperDispenserStandBlue', 'cntNewspaperDispenserStandYellow' }, front = 270 },
        box = { blocks = { 'electricalBox01', 'electricalBox02' }, front = 0 },
        bicycle = { blocks = { 'bicycleStatic' }, wide = 2 },
        car = { blocks = { { 'cntSedan01RandomHelper', 5 }, { 'cntMinivan01RandomHelper', 2 }, { 'cntSUV01RandomHelper', 1 },
                { 'cntCar03SedanDamage1RandomHelper', 2 }, { 'cntCar03SedanDamage2RandomHelper', 2 } }, long = 5.5 },
        wreck = { blocks = { { 'cntSedan01RandomHelper', 3 }, { 'cntCar03SedanDamage2RandomHelper', 3 },
                { 'cntPickupTruck01RandomHelper', 1 }, { 'cntPoliceCar01', 1 }, { 'cntBusShuttleRandomHelper', 1 } }, long = 6 },
        litter = { blocks = { 'cntStreetRandomLootHelper' } },
        hedge = { blocks = { forest = { 'plantHedge' }, desert = { 'plantHedgeDead' }, snow = { 'plantHedgeSnow' },
                burnt_forest = { 'plantHedgeDead' }, wasteland = { 'plantHedgeDead' } } },
        picket = { blocks = { { 'woodShapes:fencePicketFull', 12 }, 'woodShapes:fencePicketBroken01',
                'woodShapes:fencePicketBroken03' }, front = 0 },
        rail = { blocks = { { 'woodShapes:fence', 14 }, 'woodShapes:fenceBroken1', 'woodShapes:fenceBroken2' }, front = 0 },
        gate = { blocks = { 'metalRailing' }, front = 0 },
        planter = { blocks = { 'planter' } },
        rock = { blocks = { 'rock01', 'rock05', 'rock06', 'rock07' } },
        picnic = { blocks = { 'decoPicnicTable' } },
        hay = { blocks = { 'hayBaleRound' }, wide = 2 },
        tractor = { blocks = { 'tractorRed' }, long = 4 },
        -- what belongs before large buildings (shared/city.lua). over: blocks on top of it, from below
        flag = { blocks = { 'flagPoleWhiteRiver' } }, stars = { blocks = { 'flagPoleAmerican' } },
        banner = { blocks = { 'flagPoleWhiteRiver', 'flagPoleTrader' } },
        ambulance = { blocks = { 'cntAmbulanceTruck01' }, long = 7 }, police = { blocks = { 'cntPoliceCar01' }, long = 5.5 },
        army = { blocks = { 'cntArmyTruckClosed', 'cntArmyTruckOpen' }, long = 8 },
        bus = { blocks = { 'cntBusCity' }, long = 11 }, schoolbus = { blocks = { 'cntBusSchool' }, long = 11 },
        mesh = { blocks = { 'chainlinkFenceTopPlainRail' }, front = 0, over = { 'chainlinkFenceTopPlainRail' } },
        wire = { blocks = { 'chainlinkFenceTopPlainRail' }, front = 0, over = { 'chainlinkFenceTopPlainRail',
                'barbedWireSheet' } },
        concrete = { blocks = { 'barrierConcrete' }, front = 0, wide = 3 },
        blinker = { blocks = { 'roadBarricadeLight' }, front = 0, wide = 3 },
        sandbag = { blocks = { 'sandbagStraight01' }, front = 0 },
        swing = { blocks = { 'decoSwingSet' } }, slide = { blocks = { 'decoMetalSlide' } },
        hoop = { blocks = { 'decoBasketBallHoop' } },
        parasol = { blocks = { 'umbrellaTableUpRed', 'umbrellaTableUpOrange', 'umbrellaTableUpBlue' } },
        forklift = { blocks = { 'forkliftYellow', 'forkliftOrange' } },
        pallet = { blocks = { 'palletBrownBoxesBase', 'palletTarpBaseBlue', 'palletTarpBaseGreen', 'palletBricksBase',
                'palletEmptyStack' } },
    },
    mouths = 'bollard',         -- one at each side where a street comes out on another, so nobody cuts the corner; false: none
    -- Round the green in the middle of a town, and round those of the courts: how many
    green = { main = { tree = 7, bench = 4, bin = 2, bicycle = 3, bollard = 26 }, court = { tree = 3, bench = 1, bin = 1 } },
    -- Where a street goes nowhere it ends at a yard of bricks, 10 metres wide and 5 deep. beside: what stands at every
    -- one, { which, metres beyond the end, metres to the right }; house, street: so many metres behind it a house or
    -- another street still counts as right behind it; reach: the longest path to another street; steep: metres such a
    -- path may climb in one; apart: ends nearer to each other than that never look the same. false: nothing stands at
    -- any of them, whatever its kind
    yard = { beside = { { 'lamp', 2.5, 6 } }, house = 16, street = 12, reach = 90, steep = 0.25, apart = 250 },
    -- What becomes of such an end: one of these, by what lies behind it, and another one than its neighbours have. Take
    -- one out with false, change it, or add your own.
    -- (Chosen when a world is made, in world/ends.lua; its bricks are laid at every start.) Metres: first beyond the
    -- end of the street, then to the right as you drive out there; half of the ends are the other way round.
    --   behind     what it is for: 'house' (a house right behind it), 'street' (another street near enough for a path)
    --              or 'field' (open ground); or a list of them
    --   often      how often it is taken, next to the others (1); 0: only where another rule asks for it. districts:
    --              only in these parts of a town
    --   circle     { radius, green middle } of a turning circle, in the place of the yard
    --   parking    a place to park at one side of the yard, so many metres wide
    --   drive      { metres wide, what of } from the yard on to the house or the street right behind it; what of: one
    --              of those in look below
    --   path       { metres wide, from, to metres long, 'gravel' or 'dirt' } into the field, or to a street that can be
    --              reached. track: the same for a tractor, with grass in the middle
    --   rows       { which, metres beyond the end, from, to metres away from its middle, side }: a fence or a hedge
    --              across it, at both sides or only at one (1 right, -1 left). Only where the street lies square to the
    --              world, as blocks do
    --   things     { which, beyond, to the right, degrees it is turned (0: it looks to the street), how likely (1) }.
    --              goal: the same, from where its path or track stops in the field
    --   beside     in the place of the one of yard
    ends = {
        -- a house looks down the street
        garden = { behind = 'house', often = 3, drive = { 1.6, 'pavement' }, rows = { { 'hedge', 5.6, 0.9, 5.4 } } },
        picket = { behind = 'house', often = 2, drive = { 4, 'brick' }, rows = { { 'picket', 5.6, 2.1, 5.4 } },
            things = { { 'bin', 4.4, -4.4 } } },
        farm = { behind = 'house', often = 2, districts = { 'rural', 'countryresidential' }, drive = { 4, 'brick' },
            rows = { { 'rail', 5.6, 2.1, 7.4 } }, things = { { 'hay', 4.2, 3.6, 0, 0.6 } } },
        bay = { behind = 'house', often = 3, drive = { 4, 'brick' }, parking = 2.6,
            things = { { 'car', 2.4, 3.7, 0, 0.7 }, { 'planter', 4.4, -4.4 }, { 'bicycle', 1.5, -4.4, 90, 0.6 } } },
        planters = { behind = 'house', often = 2, drive = { 4, 'brick' },
            things = { { 'planter', 4.4, -2.8 }, { 'planter', 4.4, 2.8 }, { 'bench', 4.4, -4.4 } } },
        trees = { behind = 'house', often = 2, drive = { 1.6, 'pavement' },
            things = { { 'tree', 6.3, -4 }, { 'tree', 6.3, 4 }, { 'bench', 5.6, 2.3 }, { 'bin', 5.6, -2 } } },
        -- another street close by: on foot or by bicycle you get there, by car you do not
        posts = { behind = { 'street', 'field' }, often = 3, drive = { 2.4, 'cycle' }, path = { 2, 20, 45, 'gravel' },
            rows = { { 'hedge', 5.6, 1.6, 5.4 } },
            things = { { 'bollard', 4.4, -1.5 }, { 'bollard', 4.4, 0 }, { 'bollard', 4.4, 1.5 } },
            goal = { { 'bench', 1.5, 0 }, { 'tree', 3, -2.5 }, { 'bin', 1.5, 2 } } },
        chicane = { behind = { 'street', 'field' }, often = 2, drive = { 2.4, 'cycle' }, path = { 2, 20, 45, 'gravel' },
            rows = { { 'gate', 5.6, -0.6, 1.6, 1 }, { 'gate', 7.2, -0.6, 1.6, -1 }, { 'rail', 5.6, 1.6, 5.4 } },
            goal = { { 'picnic', 3, 0 }, { 'tree', 4, 3.5 } } },
        -- open ground
        circle = { behind = { 'field', 'house' }, often = 3, circle = { 6.5, 2.5 }, drive = { 4, 'brick' },
            things = { { 'tree', 6, 0 } }, beside = { { 'lamp', 2.2, 7.2 } } },
        gate = { behind = 'field', often = 2, track = { 3, 10, 25, 'dirt' },
            rows = { { 'gate', 5.6, -1, 2.1 }, { 'rail', 5.6, 2.1, 7.4 } } },
        track = { behind = 'field', often = 2, districts = { 'rural', 'countryresidential', 'countrytown' },
            track = { 3, 30, 70, 'dirt' }, things = { { 'rock', 5.9, -2.9 }, { 'rock', 5.9, 2.9 } },
            goal = { { 'hay', 2, 2.5 }, { 'hay', 4.5, -1.5, 90 }, { 'tractor', 0, -4, 0, 0.4 } } },
        carpark = { often = 0, rows = { { 'hedge', 5.6, -1, 9 } } },         -- of a car park: bricks to turn on
        rest = { behind = 'field', things = { { 'bench', 6.6, 0 }, { 'tree', 7.6, -4 }, { 'tree', 7.6, 4 },
                { 'bin', 6.4, 2.5 } } },
    },
    -- Parts of the game; false: none
    stop = 'part_bus_stop_01',
    -- a blue sign where a road comes into a town, in a world without road signs (those have the name on it:
    -- shared/signs.lua)
    sign = true,
    middle = { 'part_well_01', 'part_sculpture_01', 'part_street_clock' },      -- one of these stands on the green
    -- Loose stones, bricks, tires, rubbish and cars that the game itself strews over the streets, also in the lanes.
    -- false: none, so only what is named above stands there. Works at every start, where no player has been before.
    strewn = false,
    -- What the models are made of: a surface of the game (GetGameSurfaces), and one of Day8's own for when that is not
    -- there. Works at every start.
    look = {
        lane = { 'Asphalt', 'asphalt' }, cycle = { 'red', 'red' }, pavement = { 'Sidewalk_wasteland', 'concrete' },
        kerb = { 'Concrete_trim', 'concrete' },
        brick = { 'Brick_pavers', 'red' }, parking = { 'Flagstone', 'concrete' }, hump = { 'Brick_pavers', 'red' },
        line = { 'white', 'white' }, sign = { 'Concrete_blue', 'metal' }, post = { 'metal' },
    },
    -- What the ground under each of them looks like: that is what players see of a street from far away, where its
    -- models are not drawn, and at its edges near by. asphalt, concrete or gravel (w:paint); left out or false: the
    -- ground stays as it is, as between the trees.
    paint = { lane = 'asphalt', brick = 'asphalt', cycle = 'asphalt', pavement = 'concrete', parking = 'concrete',
        kerb = 'concrete' },
    -- From how many metres (50 to 1200) players see the model of each of them; further away they see the ground, with
    -- the same look. What has the same number is drawn as one thing, so rather a few different numbers than many.
    -- small: the most for round corners, ramps and humps.
    range = { lane = 800, brick = 800, cycle = 800, pavement = 800, parking = 800, line = 800, kerb = 200, sign = 200,
        post = 200, hump = 150, small = 150 },
}

Street = {}
local sin, cos, sqrt, abs, floor, ceil, max, min, pi = math.sin, math.cos, math.sqrt, math.abs, math.floor, math.ceil, math.max, math.min, math.pi
local atan2 = math.atan2 or math.atan

local function Over(under, over)
    if type(under) ~= 'table' or type(over) ~= 'table' or over[1] ~= nil or under[1] ~= nil then return over end
    local t = {}
    for k, v in pairs(under) do t[k] = v end
    for k, v in pairs(over) do t[k] = Over(t[k], v) end
    return t
end
Street.Over = Over         -- a table of settings with another one over it, field by field; a list is replaced as a whole
local rules
-- What one of each may have in it: a new one in config.lua gets a name of its own beside those above.
local PARTS = {
    kinds = { 'rank', 'corner', 'humps', 'flat', 'bands', 'along', 'bays', 'radius' },
    towns = { 'through', 'side', 'farm', 'bend', 'radius', 'green', 'courts', 'shut', 'rounds', 'traders' },
    plots = { 'sizes', 'back', 'apart' },
    things = { 'blocks', 'front', 'wide', 'long', 'pole', 'lit', 'over' },
    ends = { 'behind', 'often', 'districts', 'circle', 'parking', 'drive', 'path', 'track', 'rows', 'things', 'goal', 'beside' },
    bare = true, look = true, paint = true, range = true, traders = true, ['green.main'] = true, ['green.court'] = true,
}
-- How far each of them goes (Own.Over in shared/own.lua).
local HOW = {
    open = PARTS, each = { every = { 1, 5000 }, share = { 0, 1 }, between = { 5, 5000 } },
    off = { ['kinds.*.along'] = true, things = true, ['things.?'] = true, ['things.*.over'] = true, mouths = true, green = true,
        ['green.?'] = true, yard = true, ['yard.beside'] = true, ['ends.?'] = true,
        ['ends.*.?'] = true, stop = true, middle = true, bare = true, ['paint.?'] = true },
    least = { gap = 1, ['kinds.*.corner'] = 1, ['kinds.*.bands'] = 0.5, ['kinds.*.bays'] = 0.5, ['kinds.*.humps'] = 15,
        ['kinds.*.radius'] = 8, ['towns.*.radius'] = 6, ['towns.*.green'] = 12, ['plots.*.sizes'] = 1, ['range.*'] = 50,
        ['ends.*.path'] = 1, ['ends.*.track'] = 1, ['ends.*.drive'] = 1 },
    none = { ['kinds.*.humps'] = true },
    most = { ['kinds.*.rank'] = 9, ['kinds.*.corner'] = 20, ['kinds.*.bands'] = 12, ['kinds.*.bays'] = 12,
        ['kinds.*.radius'] = 24, ['towns.*.bend'] = 30, ['towns.*.radius'] = 60, ['towns.*.green'] = 80, ['towns.*.courts'] = 1,
        ['towns.*.shut'] = 1, ['towns.*.traders'] = 4, ['plots.*.sizes'] = 150, ['plots.*.back'] = 30, ['plots.*.apart'] = 60, gap = 60, askew = 45,
        lower = 0.3, slant = 80, wild = 40, ['things.*.lit'] = 1, ['range.*'] = 1200,
        ['ends.*.path'] = 150, ['ends.*.track'] = 150, ['ends.*.drive'] = 8, ['ends.*.circle'] = 20, ['ends.*.parking'] = 8 },
}
-- What a band of a street can be.
local BANDS = { pavement = true, cycle = true, trees = true, verge = true, lane = true, brick = true, parking = true,
    shoulder = true, apron = true }
--- Names in them that stand for something else in them: what is not there is told, and as it was in the rules above (or
-- nothing stands there).
local function Names(r)
    local function Thing(name, at) if r.things then Own.Known(r.things, name, 'Streets.' .. at, 'thing') end end
    --- The bands of a street: each of them known, and a lane among them. If not, those above.
    local function Bands(bands, at, standard)
        local lanes, good = false, true
        for _, b in ipairs(bands) do
            good = Own.Known(BANDS, b[1], 'Streets.' .. at, 'band') and good
            lanes = lanes or b[1] == 'lane' or b[1] == 'brick'
        end
        if good and not lanes then Own.Say('config.lua: Streets.' .. at .. ': a street needs a lane or brick to drive on') end
        return good and lanes and bands or standard
    end
    for name, k in pairs(r.kinds) do
        k.bands = Bands(k.bands, 'kinds.' .. name .. '.bands', (StreetRules.kinds[name] or StreetRules.kinds.residential).bands)
        for _, t in ipairs(k.along or {}) do Thing(t[1], 'kinds.' .. name .. '.along') end
    end
    for name, bands in pairs(r.outside) do r.outside[name] = Bands(bands, 'outside.' .. name, StreetRules.outside[name]) end
    for name, t in pairs(r.towns) do for _, way in ipairs{ 'through', 'side', 'farm' } do
        if not Own.Known(r.kinds, t[way], 'Streets.towns.' .. name .. '.' .. way, 'kind of street') then
            t[way] = (StreetRules.towns[name] or StreetRules.towns.default)[way] end
    end end
    for name, e in pairs(r.ends or {}) do for _, list in ipairs(e and { 'rows', 'things', 'goal', 'beside' } or {}) do
        for _, t in ipairs(e[list] or {}) do Thing(t[1], 'ends.' .. name .. '.' .. list) end
    end end
    for name, list in pairs(r.green or {}) do for thing in pairs(list or {}) do Thing(thing, 'green.' .. name) end end
    Thing(r.mouths, 'mouths')
    return r
end
--- The rules above with those of config.lua over them.
function Street.Rules()
    if not rules then rules = Own.Over('Streets', StreetRules, HOW) if rules ~= StreetRules then Names(rules) end end
    return rules
end
--- The option lean of a kerb that high whose left (way -1) or right side (1) looks to the lanes: an upright side of 9
-- cm lies in its own shadow, a black line along
--- every street. All of one height share it.
local slants = {}
function Street.Slant(high, way)
    local key = high * way
    if slants[key] == nil then
        local out = high * math.tan(math.rad(min(70, Street.Rules().slant or 0)))
        slants[key] = out > 0 and (way < 0 and { out, 0 } or { 0, out }) or false
    end
    return slants[key] or nil
end
--- What a kind of town or square gets: its own over the default.
function Street.Of(list, name) return Over(list.default or {}, list[name] or {}) end

--- The bands of a profile with where they lie: { what, from, to, low }, metres to the right of the middle of the lanes.
-- Also left and right (its edges) and, when
--- the lanes lie deeper, low = { from, to }.
function Street.Bands(profile, flat)
    local out, at, a, b = {}, 0, nil, nil
    for i, p in ipairs(profile) do
        out[i] = { p[1], at, at + p[2] }
        if p[1] == 'lane' or p[1] == 'brick' then a, b = a or at, at + p[2] end
        at = at + p[2]
    end
    local middle = ((a or 0) + (b or at)) / 2
    for _, p in ipairs(out) do p[2], p[3] = p[2] - middle, p[3] - middle end
    out.left, out.right, out.lanes = out[1][2], out[#out][3], { (a or 0) - middle, (b or at) - middle }
    if not flat then
        -- what touches the lanes lies as deep as they do: a cycle lane, places to park; behind grass or a pavement nothing does
        local from, to
        for i, p in ipairs(out) do if p[1] == 'lane' or p[1] == 'brick' then from, to = from or i, i end end
        while out[from - 1] and (out[from - 1][1] == 'cycle' or out[from - 1][1] == 'parking') do from = from - 1 end
        while out[to + 1] and (out[to + 1][1] == 'cycle' or out[to + 1][1] == 'parking') do to = to + 1 end
        for i = from, to do out[i].low = true end
        out.low = { out[from][2], out[to][3] }
    end
    return out
end
local known = {}
--- The same for a kind of street.
function Street.Kind(name)
    if not known[name] then
        local kind = Street.Rules().kinds[name]
        if not kind then error("there is no kind of street '" .. tostring(name) .. "' (Config.Streets.kinds)") end
        known[name] = Street.Bands(kind.bands, kind.flat)
        local k = known[name]
        k.rank, k.flat, k.corner, k.name = kind.rank or 0, kind.flat, kind.corner or 5, name
        k.side = { [-1] = Street.Side(k, -1), [1] = Street.Side(k, 1) }
        k.ring = k.side[-1].apron ~= nil or k.side[1].apron ~= nil or nil
        k.radius = kind.radius
    end
    return known[name]
end

local function Turn(a) return (a + pi) % (2 * pi) - pi end

--- Called now and then in long work: n = about how many thousand instructions that was. The world steps leave it empty;
-- a server script puts a pause here, so the game
--- goes on in the meantime (server/streets.lua, shared/pause.lua).
function Street.Rest(n) end

--- Places along a curve about every `step` metres, closer together in a tight bend. curve: x, z of its first point,
-- then for each piece two handles and its last
--- point (x, z, x, z, x, z). Gives x, z, h (the heading, radians clockwise from north), c and d (its cosine and sine)
-- and s (metres from the begin) of every place,
--- n (how many) and length. A whole map has 50,000 of them, so all that is the same for a piece is worked out before.
function Street.Line(curve, step)
    local X, Z, H, C, D, L, n, s = {}, {}, {}, {}, {}, {}, 0, 0
    local ax, az = curve[1], curve[2]
    local ox, oz, from, first = ax, az, 0, 0          -- ox, oz: the place before
    for i = 3, #curve, 6 do
        local bx, bz, cx, cz, dx, dz = curve[i], curve[i + 1], curve[i + 2], curve[i + 3], curve[i + 4], curve[i + 5]
        local long = (sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) + sqrt((cx - bx) ^ 2 + (cz - bz) ^ 2)
            + sqrt((dx - cx) ^ 2 + (dz - cz) ^ 2) + sqrt((dx - ax) ^ 2 + (dz - az) ^ 2)) / 2
        local count = max(1, ceil(long / step), ceil(abs(Turn(atan2(dx - cx, dz - cz) - atan2(bx - ax, bz - az))) / 0.13))
        -- the curve as powers of t, 0 to 1 over the piece, and the way it runs there
        local x1, z1 = 3 * (bx - ax), 3 * (bz - az)
        local x2, z2 = 3 * (cx - bx) - x1, 3 * (cz - bz) - z1
        local x3, z3 = dx - ax - x1 - x2, dz - az - z1 - z2
        local u2, u3, v2, v3 = 2 * x2, 3 * x3, 2 * z2, 3 * z3
        if long < 0.001 then count = -1 else from, first = 1, from end       -- two corners that touch have nothing between them
        for k = first, count do
            local t = k / count
            local x, z, u, v = ((x3 * t + x2) * t + x1) * t + ax, ((z3 * t + z2) * t + z1) * t + az, (u3 * t + u2) * t + x1, (v3 * t + v2) * t + z1
            local q = sqrt(u * u + v * v)
            n = n + 1
            X[n], Z[n], H[n], C[n], D[n] = x, z, atan2(u, v), v / q, u / q
            ox, oz = x - ox, z - oz
            s = s + sqrt(ox * ox + oz * oz)
            L[n] = s
            ox, oz = x, z
        end
        ax, az = dx, dz
        Street.Rest(1 + count / 7)
    end
    return { x = X, z = Z, h = H, c = C, d = D, s = L, n = n, length = s }
end
--- The longest piece between two places of a line. From a place too far away one can go on so many of them at once.
function Street.Apart(line)
    if not line.apart then
        local L, most = line.s, 0.01
        for i = 2, line.n do if L[i] - L[i - 1] > most then most = L[i] - L[i - 1] end end
        line.apart = most
    end
    return line.apart
end
--- The place `s` metres along a line: x, z and heading.
function Street.At(line, s)
    local X, Z, H, L, n, long = line.x, line.z, line.h, line.s, line.n, line.length
    if s <= 0 then return X[1] + line.d[1] * s, Z[1] + line.c[1] * s, H[1] end
    if s >= long then return X[n] + line.d[n] * (s - long), Z[n] + line.c[n] * (s - long), H[n] end
    -- they lie about as far from each other everywhere, so it is this one or one near it
    local a = floor(s / long * (n - 1)) + 1
    while L[a] > s do a = a - 1 end
    local b = a + 1
    while L[b] <= s do a, b = b, b + 1 end
    local t, x, z, h = (s - L[a]) / (L[b] - L[a]), X[a], Z[a], H[a]
    local turn = H[b] - h
    if turn > pi then turn = turn - 2 * pi elseif turn < -pi then turn = turn + 2 * pi end
    return x + (X[b] - x) * t, z + (Z[b] - z) * t, h + turn * t, a
end
--- A place beyond an end of a street that goes nowhere: t metres past it and a metres to the right of who drives out
-- there. Gives x, z and that way (radians).
function Street.Beyond(st, e, t, a)
    local x, z, h = Street.At(st.line, e.way > 0 and -t or st.line.length + t)
    if e.way > 0 then h = h + pi end
    return x + cos(h) * a, z - sin(h) * a, h
end
local NOTHING = {}
--- What such an end is like: the rules of its kind. A yard and no more where it has none, or one the owner took out since.
function Street.End(e) return e.kind and (Street.Rules().ends or NOTHING)[e.kind] or NOTHING end
--- How far its bricks go, in metres beyond the end of the street.
function Street.Deep(e)
    local ring = Street.End(e).circle
    return ring and 2 * ring[1] - 0.5 or max(5, e.long or 5)
end
--- How far all of a kind goes with what stands there, but for a path: metres beyond the end, and to both sides.
function Street.Room(kind)
    local deep, half = 5, 5
    if kind.circle then deep, half = 2 * kind.circle[1] - 0.5, kind.circle[1] end
    for _, r in ipairs(kind.rows or NOTHING) do deep, half = max(deep, r[2] + 0.7), max(half, r[4]) end
    for _, t in ipairs(kind.things or NOTHING) do deep, half = max(deep, t[2] + 0.7), max(half, abs(t[3]) + 0.5) end
    return deep, half
end
--- What lies at one side of a street (1: right, -1: left), metres away from the middle of its lanes. low: all that lies
-- as deep as the lanes; inner: that without
--- places to park, which stop before a corner; beside: the pavement lies right beside it. bands: what Street.Bands gave.
function Street.Side(bands, side)
    local q = side > 0 and 2 or 1
    local out = { lanes = bands.lanes[q] * side, low = (bands.low or bands.lanes)[q] * side,
        far = side > 0 and bands.right or -bands.left }
    for _, p in ipairs(bands) do
        if (p[2] + p[3]) * side > 0 and p[1] ~= 'lane' and p[1] ~= 'brick' then
            local a, b = p[2], p[3]
            if side < 0 then a, b = -b, -a end
            out[p[1]] = { a, b, low = p.low, middle = (a + b) / 2, wide = b - a }
        end
    end
    out.inner = out.parking and out.parking.low and out.parking[2] == out.low and out.parking[1] or out.low
    out.beside = out.pavement ~= nil and out.pavement[1] - out.low < 0.01
    out.track = out.cycle and not out.cycle.low and out.cycle or nil
    return out
end

-- ---- how streets meet. An end of a street has its own metres: t, from the middle of the street it ends on (or from
-- its last point) into the street itself ----

local function Along(st, e, t) return e.way > 0 and t or st.line.length - t end
Street.Along = Along
--- A place seen from an end of street B: t, and metres to the right of its line.
local function Seen(B, e, x, z, t)
    local bx, bz, bh
    for _ = 1, 4 do
        bx, bz, bh = Street.At(B.line, Along(B, e, t))
        local more = (x - bx) * sin(bh) + (z - bz) * cos(bh)
        t = t + more * e.way
        if abs(more) < 0.0002 then break end
    end
    return t, (x - bx) * cos(bh) - (z - bz) * sin(bh)
end
--- Where the line x metres to the right of street A comes `aside` metres to the right of street B, near the end e of B
-- that lies on A: metres along A, and t.
local function Meet(A, x, B, e, aside)
    local s, t, l = e.at, abs(x), A.line.length
    Street.Rest(5)
    local function Miss(p)
        local ax, az, ah = Street.At(A.line, A.closed and p % l or p)
        local lateral
        t, lateral = Seen(B, e, ax + cos(ah) * x, az - sin(ah) * x, t)
        return lateral - aside
    end
    for _ = 1, 8 do
        local miss = Miss(s)
        if abs(miss) < 0.004 then break end
        local grow = (Miss(s + 0.2) - miss) / 0.2
        if abs(grow) < 0.05 then break end
        s = s - max(-4, min(4, miss / grow))
    end
    Miss(s)
    return s, t
end
Street.Meet = Meet
--- How much wider a mouth is than its street, t metres from the other one, at its left (-1) or right.
function Street.Flare(e, side, t)
    local c = e.corner[side]
    local d = min(c.t - max(t, c.t0), c.r)
    return d > 0 and c.r - sqrt(c.r * c.r - d * d) or 0
end
--- What the file does not say, for the streets from `from` on. On an end: way (1 along the street, -1 against it), trim
-- (where its pavement begins), reach (where it lies
--- under that of the other street), start (where the street is as its kind says). On an end with round corners also x
-- (its edges there), swell and corner; on a mouth
--- from, to (the hole in the kerb), walk and track (where pavement and cycle path cross it).
function Street.Ready(all, from)
    local rules = Street.Rules()
    for i = from or 1, #all do
        local st = all[i]
        st.k, st.line, st.index, st.mouths = Street.Kind(st.kind), st.line or Street.Line(st.curve, 2), i, st.mouths or {}
        if st.first then st.first.way = 1 st.first.trim, st.first.start, st.first.reach = 0, 0, 0 end
        if st.last then st.last.way = -1 st.last.trim, st.last.start, st.last.reach = 0, 0, 0 end
    end
    for i = from or 1, #all do
        local A = all[i]
        for _, m in ipairs(A.mouths) do
            local B, a, e = all[m.street], A.k.side[m.side], nil
            for _, x in ipairs{ B.first or false, B.last or false } do if x and x.on == i and x.side == m.side and abs(x.at - m.at) < 0.1 then e = x end end
            m.e, e.edge, e.trim, e.reach = e, a.inner, a.far, a.far
            for q = -1, 1, 2 do local _, t = Meet(A, m.side * a.far, B, e, q * B.k.side[q].far) e.reach = min(e.reach, t) end
            if m.over then
                -- the hole is as wide as the street at the kerb itself: in a bend that is not as many metres along the middle
                local s1, s2 = Meet(A, m.side * a.low, B, e, -B.k.side[-1].inner), Meet(A, m.side * a.low, B, e, B.k.side[1].inner)
                m.from, m.to = min(s1, s2), max(s1, s2)
                e.start, e.mouth = a.far, m
            else
                -- two lanes with grass beside them get wide in front of a roundabout, with an island between them
                local grass = true
                for q = -1, 1, 2 do local b = B.k.side[q] if b.low > b.lanes or not b.trees or b.trees.wide < 1.5 then grass = false end end
                e.swell = A.k.ring and grass and 1 or 0
                e.x, e.corner = {}, {}
                local r, found = min(A.k.corner, B.k.corner), { {}, {}, {} }
                for q = -1, 1, 2 do
                    local x = q * (B.k.side[q].inner + e.swell)
                    local out = m.side * (a.inner + r)
                    local s, t = Meet(A, out, B, e, x + q * r)
                    local ax, az, ah = Street.At(A.line, A.closed and s % A.line.length or s)
                    local bx, bz, bh = Street.At(B.line, Along(B, e, t))
                    -- the middle of the corner, where it leaves the kerb of A and where it comes to that of B
                    local c = { s = s, t = t, r = r, x = ax + cos(ah) * out, z = az - sin(ah) * out, bx = bx + cos(bh) * x,
                        bz = bz - sin(bh) * x }
                    c.ax, c.az = ax + cos(ah) * m.side * a.inner, az - sin(ah) * m.side * a.inner
                    c.t0 = Seen(B, e, c.ax, c.az, t)
                    e.x[q], e.corner[q] = x, c
                    found[1][#found[1] + 1] = s
                    if a.pavement then found[2][#found[2] + 1] = Meet(A, m.side * a.pavement.middle, B, e, x + q * (Street.Flare(e, q, a.pavement[1]) + 0.1)) end
                    if a.track then found[3][#found[3] + 1] = Meet(A, m.side * a.track.middle, B, e, x + q * (Street.Flare(e, q, a.track[1]) + 0.3)) end
                end
                local function Hole(list) return list[1] and { min(list[1], list[2]), max(list[1], list[2]) } or nil end
                local kerb = Hole(found[1])
                m.from, m.to, m.track = kerb[1], kerb[2], Hole(found[3])
                -- the pavement goes round the corner; else it crosses the mouth
                m.bend = a.beside and B.k.side[-1].beside and B.k.side[1].beside or nil
                m.walk = m.bend and kerb or Hole(found[2])
                e.bend = m.bend
                e.start = max(e.corner[-1].t, e.corner[1].t)
            end
        end
    end
    -- the ways in, and where a street of another kind goes on
    for i = from or 1, #all do
        Street.Rest(1)
        for _, e in ipairs{ all[i].first or false, all[i].last or false } do
            local profile = e and (e.gate and rules.outside[e.road] or e.into and rules.kinds[e.into].bands)
            if profile then
                -- that one runs the other way round: its left is our right
                if e.gate and (e.out or false) == (e.way > 0) or e.turn then
                    local turned = {}
                    for n, p in ipairs(profile) do turned[#profile + 1 - n] = p end
                    profile = turned
                end
                local k, f = all[i].k, Street.Bands(profile, e.into and rules.kinds[e.into].flat)
                f.side = { [-1] = Street.Side(f, -1), [1] = Street.Side(f, 1) }
                f.flat = e.into and rules.kinds[e.into].flat
                e.from = f
                -- a cycle path for both directions at one side, and both sides in town: cyclists cross at an island
                if e.gate and (f.side[-1].track == nil) ~= (f.side[1].track == nil)
                    and not (f.side[-1].cycle and f.side[1].cycle) and k.side[-1].cycle and k.side[1].cycle then
                    local lane = k.side[-1].cycle.low or k.side[1].cycle.low
                    -- metres from the middle to the kerb beside the island
                    e.wide = max(4, k.side[-1].inner, k.side[1].inner)
                    e.cross, e.path, e.start = { 12, 15 }, f.side[1].track and 1 or -1, lane and 27 or 30
                else
                    local same = true
                    for q = -1, 1, 2 do for _, what in ipairs{ 'lanes', 'low', 'far' } do if abs(f.side[q][what] - k.side[q][what]) > 0.05 then same = false end end end
                    e.start = same and 0 or min(e.gate and 24 or 12, all[i].line.length * 0.4)
                    -- near: where the lanes are as narrow as those of the street; late: where the cycle path and the
                    -- pavement of that side begin, if the road outside has none. A road without pavements can be far
                    -- wider (a highway): there the kerb goes along the edge of the asphalt, and the rest begins where
                    -- there is room beside it. join: metres from the middle where a cycle path begins on those wide
                    -- lanes, at their side; it comes to its own place past the kerb
                    e.near, e.late, e.join = e.start, { [-1] = e.start * 0.4, [1] = e.start * 0.4 }, {}
                    if not f.side[-1].pavement and not f.side[1].pavement then
                        e.near = e.start * 0.6
                        for q = -1, 1, 2 do
                            local n = k.side[q]
                            local more, room = f.side[q].lanes - n.inner, (n.track and n.track[1] - 0.45 or n.pavement and n.pavement[2] - 0.8 or n.inner) - n.inner
                            if n.track and f.side[q].lanes - n.track.wide / 2 - 0.2 >= n.track.middle then
                                e.join[q], e.late[q] = f.side[q].lanes - n.track.wide / 2 - 0.2, e.start * 0.85
                            elseif more > 0 then e.late[q] = e.near * max(0, min(1, 1 - room / more)) end
                        end
                    end
                end
            end
        end
    end
end

--- Where the humps of a street lie, metres from its begin: away from its ends and from other streets.
function Street.Humps(st)
    local every, out = Street.Rules().kinds[st.kind].humps, {}
    if not every or every <= 0 or st.closed then return out end      -- 0: none
    local a, b = (st.first and st.first.start or 0) + 18, st.line.length - (st.last and st.last.start or 0) - 18
    local n = floor((b - a) / every)
    if b - a > 12 and n < 1 then n = 1 end
    for i = 1, n do
        local s, clear = a + (b - a) * (i - 0.5) / n, true
        for _, m in ipairs(st.mouths) do if s > m.from - 9 and s < m.to + 9 then clear = false end end
        if clear then out[#out + 1] = s end
    end
    return out
end
local PLACES = { 5.5, 4, 2.5 }
--- The places to park along a kind of street: metres of one along it, how many in a row, and metres of pavement after them.
function Street.Park(name) local kind = Street.Rules().kinds[name] return kind and kind.bays or PLACES end
--- Where cars can park at one side of a street: { { from, to }, ... } in metres from its begin, four places at most and
-- then a piece of pavement (or as `bays` of its kind says).
function Street.Bays(st, side)
    local place, out = st.k.side[side].parking, {}
    if not place or not place.low or st.closed then return out end
    if st.k.side[side].inner == st.k.side[side].low then return { { st.first and st.first.start or 0, st.line.length - (st.last and st.last.start or 0) } } end
    local a, stops = (st.first and st.first.start or 0) + 5, {}
    for _, m in ipairs(st.mouths) do if m.side == side then stops[#stops + 1] = { m.from - 5, m.to + 5 } end end
    stops[#stops + 1] = { st.line.length - (st.last and st.last.start or 0) - 5, 1e9 }
    table.sort(stops, function(p, q) return p[1] < q[1] end)
    local bays = Street.Park(st.kind)
    local long, most, gap = bays[1], bays[2], bays[3]
    for _, p in ipairs(stops) do
        local m = a
        while p[1] - m >= 2 * long do
            local n = min(most, floor((p[1] - m) / long))
            out[#out + 1] = { m, m + n * long }
            m = m + n * long + gap
        end
        a = max(a, p[2])
    end
    return out
end
--- How high the ground under a street lies, s metres along it: `lower` under the town, at a way in from the road
-- outside down to that, and where a street without kerbs
--- goes on from one with them up from that.
function Street.Height(st, s, lower)
    local h, l = st.k.flat and st.y or st.y - lower, st.line.length
    for _, e in ipairs{ st.first or false, st.last or false } do
        if e and (e.gate or e.into) then
            local t = e.way > 0 and s or l - s
            if e.gate and e.y and t < 20 then h = e.y + (h - e.y) * max(0, t) / 20
            elseif e.into and st.k.flat and not e.from.flat and t < 6 then h = h - lower * (1 - max(0, t) / 6) end
        end
    end
    return h
end
--- Where that comes to another slope, metres along the street and in order: between two of them it goes straight.
function Street.Turns(st, lower)
    local out, l = {}, st.line.length
    for _, e in ipairs{ st.first or false, st.last or false } do
        local t = e and (e.gate and e.y and 20 or e.into and st.k.flat and not e.from.flat and 6)
        if t and abs(Street.Height(st, e.way > 0 and 0 or l, lower) - Street.Height(st, l / 2, lower)) > 0.0005 then out[#out + 1] = e.way > 0 and t or l - t end
    end
    table.sort(out)
    return out
end
--- Where the ground of a street lies as deep as its lanes: { from, to, left, right }, metres along it and to the right
-- of its line.
function Street.Lows(st, all)
    local k, l, out = st.k, st.line.length, {}
    local e1, e2 = st.first or { start = 0 }, st.last or { start = 0 }
    if not k.low then
        if e1.into and not e1.from.flat then out[1] = { 0, 6, k.left, k.right } end
        if e2.into and not e2.from.flat then out[#out + 1] = { l - 6, l, k.left, k.right } end
        return out
    end
    local left, right = -k.side[-1].inner, k.side[1].inner
    out[1] = { e1.start, l - e2.start, left, right }
    if st.closed then return out end
    for _, e in ipairs{ e1, e2 } do
        local function Add(t1, t2, a, b)
            local s1, s2 = Along(st, e, t1), Along(st, e, t2)
            if t2 - t1 > 0.25 then out[#out + 1] = { min(s1, s2), max(s1, s2), a, b } end     -- less is not worth a line
        end
        if e.corner then
            local a, b, t0 = e.corner[-1], e.corner[1], min(e.corner[-1].t0, e.corner[1].t0)
            for n = 1, 3 do
                local t1, t2 = t0 + (e.start - t0) * (n - 1) / 3, t0 + (e.start - t0) * n / 3
                Add(t1, t2, e.x[-1] - Street.Flare(e, -1, t1), e.x[1] + Street.Flare(e, 1, t1))
            end
            local on = all[e.on].k.side[e.side]
            if on.track then Add(on.track[1] - 0.4, on.track[2] + 0.4, e.x[-1] - Street.Flare(e, -1, on.track[1]) - 2, e.x[1] + Street.Flare(e, 1, on.track[1]) + 2) end
            if e.swell > 0 then Add(e.start, e.trim + 16, e.x[-1], e.x[1]) end
        elseif e.cross then
            Add(0, 21, -e.wide, e.wide) Add(e.cross[1] - 0.5, e.cross[2] + 0.5, -e.wide - 4, e.wide + 4) Add(21, e.start,
                -max(k.side[-1].inner, e.wide - 0.5), max(k.side[1].inner, e.wide - 0.5))
        elseif e.on then Add(e.reach, e.start, left, right)
        elseif e.start > 0 then
            for n = 1, 3 do
                local w = (n - 1) / 3
                Add(e.near * w, e.near * n / 3, -(e.from.side[-1].low * (1 - w) + k.side[-1].low * w), e.from.side[1].low * (1 - w) + k.side[1].low * w)
            end
            Add(e.near, e.start, left, right)
        end
    end
    for side = -1, 1, 2 do
        local p = k.side[side].parking
        if p and p.low then
            local a, b = p[1] * side, p[2] * side
            for _, s in ipairs(Street.Bays(st, side)) do out[#out + 1] = { s[1], s[2], min(a, b), max(a, b) } end
            for _, m in ipairs(st.mouths) do if m.side == side then out[#out + 1] = { m.from, m.to, min(a, b), max(a, b) } end end
        end
    end
    return out
end

--- A flat list x, y, z, yaw, ... of a line from s1 to s2, `aside` metres to its right, for w:shape and PlaceTrackLine;
-- height is a number or a function of s.
function Street.Places(line, s1, s2, aside, height, yaw)
    Street.Rest(2 + (s2 - s1) / 20)
    local X, Z, H, C, D, L, n = line.x, line.z, line.h, line.c, line.d, line.s, line.n
    local out, high, near = {}, type(height) == 'function' and height, 0.15        -- none nearer to the next than that
    local x, z, h, i = Street.At(line, s1)
    out[1], out[2], out[3] = x + cos(h) * aside, high and high(s1) or height, z - sin(h) * aside
    local o, last = 3, s1
    if yaw then out[4] = h * 180 / pi % 360 o = 4 end
    i = i or s1 <= 0 and 1 or n + 1
    while i <= n and L[i] <= s1 + near do i = i + 1 end
    while i <= n do
        local s = L[i]
        if s >= s2 - near then break end
        out[o + 1], out[o + 2], out[o + 3] = X[i] + C[i] * aside, high and high(s) or height, Z[i] - D[i] * aside
        o = o + 3
        if yaw then o = o + 1 out[o] = H[i] * 180 / pi % 360 end
        last, i = s, i + 1
    end
    if s2 - last >= near then
        x, z, h = Street.At(line, s2)
        out[o + 1], out[o + 2], out[o + 3] = x + cos(h) * aside, high and high(s2) or height, z - sin(h) * aside
        if yaw then out[o + 4] = h * 180 / pi % 360 end
    end
    return out
end
