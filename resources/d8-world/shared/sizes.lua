-- How large the things of the game are that stand beside a road or in the middle of a roundabout, measured in the models
-- of game version 3.5. The world scripts ask it before they choose a tree, put a wreck beside the road or shut half of
-- it, so a truck always gets through: a crown that hangs in the road stops one, and so does a car that stands across it.
-- Yours in Config.Sizes, for blocks that are not here. Counts when a world is made.
local C = {
    -- Metres of a road that stay open beside roadworks and parked cars. The 4x4 truck of the game is 3.3 metres wide.
    Free = 3.5,
    -- Metres a crown may hang over a cycle path or a pavement, up to 2.5 metres high. Over a lane it never does, up to
    -- 4.5 metres high.
    Over = 0.5,
    -- { metres the crown reaches from the trunk up to 4.5 metres high, the same up to 2.5 metres high }. A tree that is
    -- not here counts as one that reaches 5 metres.
    Trees = {
        treeAzalea = { 1.11, 1.11 }, treeBurntMaple01 = { 2.04, 0.79 }, treeBurntMaple02 = { 4.11, 2.53 },
        treeBurntMaple03 = { 7.93, 2.27 }, treeBurntMaple04 = { 7.93, 2.27 }, treeCactus01 = { 1.44, 1.33 },
        treeCactus02 = { 1.12, 1.12 }, treeCactus03 = { 0.8, 0.8 }, treeDeadTree01 = { 2.29, 1.55 },
        treeDeadTree02 = { 4.78, 4.09 }, treeFirLrg01 = { 8.13, 7.72 }, treeJuniper4m = { 1.25, 1.25 },
        treeMountainPine12m = { 6.34, 6.34 }, treeMountainPine19m = { 4.71, 4.23 },
        treeMountainPine27m = { 0.54, 0.54 }, treeMountainPine31m = { 4.14, 4.07 },
        treeMountainPine41m = { 5.98, 0.69 }, treeMountainPine48m = { 1, 0.81 },
        treeMountainPineDry21m = { 1.07, 0.48 }, treeOakLrg01 = { 1.28, 1.28 }, treeOakMed01 = { 8.33, 0.59 },
        treeOakMed02 = { 7.55, 6.06 }, treeOakSml01 = { 5.01, 4.9 }, treePineBurntFullMed = { 4.06, 4.04 },
        treePineBurntLrg = { 3.05, 0.48 }, treePineBurntMed = { 1.9, 1.83 }, treePlainsTree = { 1.33, 1.33 },
        treePlainsTree2 = { 3.12, 0.69 }, treeStump = { 0.56, 0.56 }, treeWinterEverGreen = { 1.95, 1.95 },
        treeWinterEverGreenLarge = { 3.9, 3.68 }, treeWinterPine13m = { 2.86, 2.86 },
        treeWinterPine19m = { 4.28, 4.18 }, treeWinterPine28m = { 6.97, 6.96 },
    },
    -- { left, right, back, front }: metres from the middle of its own metre to its sides, for a block that looks north.
    -- What is not here is one metre wide and long.
    Blocks = {
        cntSedan01RandomHelper = { -1.5, 0.5, -2.52, 2.36 }, cntMinivan01RandomHelper = { -1.92, 0.9, -3.7, 2.29 },
        cntSUV01RandomHelper = { -1.92, 0.94, -3.57, 2.5 },
        cntCar03SedanDamage1RandomHelper = { -1.56, 0.57, -3.26, 2.3 },
        cntCar03SedanDamage2RandomHelper = { -1.56, 0.56, -3.13, 2.29 },
        cntPickupTruck01RandomHelper = { -1.9, 0.94, -3.66, 2.46 }, cntPoliceCar01 = { -1.5, 0.5, -2.52, 2.48 },
        cntBusShuttleRandomHelper = { -1.58, 1.58, -3.75, 3.7 }, carsRandomHelper = { -2.77, 0.97, -4.04, 2.74 },
        cars3WideRandomHelper = { -2.27, 1.47, -4.04, 2.74 },
        cntSemiTruck01RandomHelper = { -1.49, 1.49, -4.51, 3.42 },
        carWrecksRandomHelper = { -1.56, 0.56, -3.13, 2.29 }, burntSedan01 = { -1.52, 0.52, -2.54, 2.29 },
        cntAmbulanceTruck01 = { -1.3, 1.39, -3.14, 3.3 }, cntArmyTruckClosed = { -1.23, 1.25, -2.77, 3.69 },
        cntArmyTruckOpen = { -1.54, 1.08, -2.77, 3.69 }, cntBusCity = { -1.44, 1.44, -4.11, 4.17 },
        cntBusSchool = { -1.62, 1.62, -5.98, 4.98 }, cntFireTruck01Red = { -1.64, 1.64, -5.64, 4.55 },
        tractorRed = { -1.53, 0.53, -2.52, 1.58 }, excavatorOrange = { -8.89, 3.5, -2.45, 2.45 },
        coneConstruction = { -0.25, 0.25, -0.25, 0.25 }, barrierPlasticOrange = { -1.5, 1.5, -0.25, 0.25 },
        barrierPlasticWhite = { -1.5, 1.5, -0.25, 0.25 }, barrierPlasticRed = { -1.5, 1.5, -0.25, 0.25 },
        barrierConcrete = { -1.5, 1.49, -0.29, 0.29 }, roadBarricadeLight = { -1.5, 1.5, -0.64, 0.53 },
        palletBricksBaseBrown = { -0.5, 0.5, -0.51, 0.5 }, palletBricksPartial1Brown = { -0.5, 0.5, -0.51, 0.5 },
        palletBricksPartial2Brown = { -0.51, 0.5, -0.5, 0.5 },
        palletBricksLooseBrown = { -0.51, 0.5, -0.48, 0.48 },
        palletBagConcreteBaseMed = { -0.55, 0.54, -0.51, 0.52 }, palletBagSandBaseMed = { -0.5, 0.5, -0.5, 0.49 },
        cntToolBoxOffsetRandomLootHelperRed = { -0.36, 0.36, -0.5, -0.05 },
        metalPipeStack = { -0.49, 0.49, -1.96, 1.96 }, metalPipeStackLoose = { -0.48, 0.48, -2, 2 },
        rubblePileCement = { -3.16, 3.22, -2.04, 2.4 }, rubblePileConcreteSmall = { -0.63, 0.56, -0.65, 0.61 },
        workLightPOI = { -0.45, 0.45, -0.37, 0.42 }, portaPottyBlue = { -0.5, 0.5, -0.5, 0.5 },
        cntStreetRandomLootHelper = { -0.49, 0.49, -0.6, 0.66 }, decoCarTireFlat = { -0.51, 0.5, -0.5, 0.51 },
        decoCarTirePile = { -0.99, 0.99, -0.54, 0.6 }, cntCardboardBox = { -0.5, 0.5, -0.5, 0.5 },
        decoCarWheelFlat = { -0.5, 0.5, -0.5, 0.5 },
    },
}
C = Own.Over('Sizes', C, { open = { Trees = true, Blocks = true }, least = { Free = 2, ['Blocks.*'] = -20 },
        most = { Free = 6, Over = 3, ['Trees.*'] = 30, ['Blocks.*'] = 20 } })

Sizes = { Free = C.Free, Over = C.Over }
local sin, cos, floor, min, max, rad = math.sin, math.cos, math.floor, math.min, math.max, math.rad
local WIDE, METRE = { 5, 5 }, { -0.5, 0.5, -0.5, 0.5 }

--- How far the crown of a tree reaches up to 4.5 and up to 2.5 metres high; nothing for what is no tree.
function Sizes.Tree(name)
    local t = C.Trees[name] or name:find('^tree') and WIDE
    if t then return t[1], t[2] end
end
--- Does a tree fit where a lane is so many metres away, and a cycle path or a pavement so many? What is no tree always does.
function Sizes.Fits(name, lane, path)
    local reach, low = Sizes.Tree(name)
    return not reach or reach <= lane and low <= path + C.Over
end
-- the sides of a block with that yaw, as the game turns it: a quarter at a time
local function Turned(name, yaw)
    local b, h = C.Blocks[name] or METRE, rad(floor(yaw / 90 + 0.5) * 90)
    return b, sin(h), cos(h)
end
--- Where the middle of a block with that yaw really lies: metres east and north of the middle of its metre.
function Sizes.Middle(name, yaw)
    local b, s, c = Turned(name, yaw)
    local x, z = (b[1] + b[2]) / 2, (b[3] + b[4]) / 2
    return x * c + z * s, z * c - x * s
end
--- What a block with that yaw takes of a road that goes that way (h, radians): from and to in metres to the right of
-- the middle of its metre, and from and to along the road.
function Sizes.Across(name, yaw, h)
    local b, s, c = Turned(name, yaw)
    local rs, rc, a1, a2, l1, l2 = sin(h), cos(h), 1e9, -1e9, 1e9, -1e9
    for i = 1, 2 do for k = 3, 4 do
        local x, z = b[i] * c + b[k] * s, b[k] * c - b[i] * s
        local a, l = x * rc - z * rs, x * rs + z * rc
        a1, a2, l1, l2 = min(a1, a), max(a2, a), min(l1, l), max(l2, l)
    end end
    return a1, a2, l1, l2
end
