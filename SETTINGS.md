# The settings of d8-world

All settings are in `resources/d8-world/config.lua`. The server makes that file at its first start, as a copy of `config.default.lua`, and an update never touches it. You may keep the whole table in it, or only the lines you want otherwise:

```lua
Config.Preset = 'greatlake'
Config.Wrecks = { Wild = 1500, Town = 400 }
```

What you leave out stays as it is. For a single value that `config.default.lua` has, one line in `day8.cfg` works too: `d8-world.Preset greatlake`, or `d8-world.Wrecks.Wild 1500`. It goes over `config.lua`.

A mistake never breaks anything: the log names it in one line, says what the setting may be, and what was there stays.

## All settings

`config.default.lua` explains every one of them on the spot, with examples. In short:

| Setting | What it is for | When it counts |
|---|---|---|
| `Preset` | which map: `'heartland'`, `'green-island'`, `'greatlake'`, `'example'`, `'vanilla'`, or one of your own | new world |
| `Change` | settings of that map: the lists below | new world; `rim` at every start |
| `Names` | your own names for the towns of a drawn map | every start |
| `Streets` | our own streets in the towns of a drawn map: how wide, what stands along them, how they end | new world; `look`, `range`, `slant` and `strewn` at every start |
| `City` | the largest buildings, the wall of the capital, how dangerous it is behind it | new world; `danger` and `wall.sight` at every start |
| `Rounds` | what stands in the middle of a roundabout | new world |
| `Wrecks` | wrecks and lorries along drawn roads | new world |
| `Roadworks` | places where people were at work on the road | new world |
| `Sizes` | how large trees, cars and blocks are, so that nothing hangs or stands in the way of a truck | new world |
| `Buildings`, `Quarters` | which building belongs where, and which part of a town is what. Not there: the lists in `shared/buildings.lua`. Copy a list from there and change it | new world |
| `Signs` | road signs | every start |
| `Roads` | the models of drawn roads and streets | every start |
| `Bridges` | how bridges look | every start |
| `Lamps` | street lamps along drawn roads | every start |
| `Wear` | dirt, moss, little plants and leaves | every start |
| `Roadside` | litter along drawn roads | every start |
| `Beach` | the colour of the beaches | every start |
| `Texts` | what players read at the deadly rim | every start |
| `Details` | `true`: the log also says where everything stands. For who makes a map | every start |
| `Settings` | for programs: see [the end](#for-programs) | new world; `rim` at every start |

"New world" means: only when the server makes one. A world that exists keeps what it has. The size and the seed are not here: those are `world_size` and `world_seed` in `day8.cfg`.

## Change: the settings of a map

A name with dots is a table in a table: `rivers.count` is

```lua
Config.Change = { rivers = { count = 5 } }
```

An empty place means that the preset does not say it, and then it is as the game has it. A number is a whole one, unless it says that a fraction is good too.

**On a drawn map** (`greatlake`, `example`, or your own) the land, the water, and where the towns and roads lie come from the map itself. Of these lists only the strip along the edge, the deadly rim, the towns, and which buildings, streets and traders count there.

<!-- list: luajit tools/settings.lua resources/d8-world -->

### Mountains, lakes and rivers

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `mountains` | a list, 10 at most, of { height 20 to 190, radius 100 to 1500, length 0 to 4000, across true or false } | `{ { height = 180, length = 1000, radius = 650 }, { height = 100, length = 700, radius = 480 }, { height = 70, length = 900, radius = 380 } }` | `{ { across = true, height = 180, length = 1000, radius = 650 }, { height = 100, length = 700, radius = 480 }, { height = 70, length = 900, radius = 380 } }` | Real mountains on top of the hills, 10 at most. The place is looked for |
| `lakes.count` | 0 to 6 | `2` |  | Large lakes in a world without an island. Rivers end in them |
| `lakes.least` | 100 to 800 | `280` |  | Metres from the middle of the smallest of them to its shore |
| `lakes.most` | 100 to 800 | `420` |  | The same for the largest |
| `lakes.rough` | 0 to 1, also a fraction | `0.6` |  | How ragged their shores are: 0 = an oval |
| `rivers.count` | 0 to 10 | `2` | `2` | Rivers from the foot of a mountain to the sea or to a large lake. Needs an island or lakes. (water.rivers are the loose pieces of river the game has) |
| `rivers.width` | 6 to 60 | `22` | `22` | Metres from bank to bank near the end |
| `rivers.mouth` | 6 to 200 | `55` | `55` | The same where it reaches the sea |
| `rivers.bends` | 0 to 1, also a fraction | `0.5` | `0.5` | How much they wind on flat land |
| `rivers.brooks` | 0 to 12 | `3` | `3` | Brooks that join each river, if there is room |
| `rivers.lakes` | 0 to 5 | `1` | `1` | Lakes on the way of each river, if there is room |
| `coast.beach` | `true`, `false` | `true` | `true` | Sand at the sea, at lakes and at the mouths of rivers |
| `coast.least` | 0 to 150 | `10` | `15` | Metres of sand at capes |
| `coast.most` | 0 to 150 | `45` | `60` | Metres of sand in bays |
| `coast.cliffs` | 0 to 1, also a fraction | `0.2` | `0.25` | How much of the coast is steep, without a beach |

### An island

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `island.on` | `true`, `false` | `false` | `true` | The world is one island |
| `island.margin` | 100 to 1500 |  | `600` | Metres of sea there is at least at the edge of the world |
| `island.rough` | 0 to 1, also a fraction |  | `0.5` | How ragged the coast is: 0 = round, 1 = very ragged |
| `island.bays` | 0 to 12 |  | `3` | Large bays |
| `island.capes` | 0 to 12 |  | `2` | Points of land that stick out into the sea |
| `island.islets` | 0 to 12 |  | `6` | Smaller islands in the sea around it, near enough for a boat or a long swim. Not with the edge beyond the water |
| `island.relief` | 0 to 20 | `7` | `7` | Metres the plains go gently up and down. Also in a world with large lakes in place of an island |
| `island.least` | 100 to 800 |  | `150` | Metres from the middle of the smallest of them to its coast |
| `island.most` | 100 to 800 |  | `380` | The same for the largest. One that finds no room gets smaller |
| `island.green` | 0 to 12 |  | `4` | How many of them are green. The others are wasteland, with oil shale |
| `island.buildings` | 0 to 12 |  | `5` | On how many of them a building is tried |

### The strip along the edge

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `edge.on` | `true`, `false` | `true` | `true` | A strip of wasteland around the green. It does no harm by itself. Needs an island, but for border |
| `edge.place` | `'map'`, `'coast'`, `'beyond'`, `'border'` | `'border'` | `'map'` | border = no sea: a strip along the four edges of the map, an island is not needed. map = green to the sea, wasteland only on some of the small islands. coast = the coast itself is the strip. beyond = green to the beach, dead land across the water |
| `edge.width` | 50 to 1500 | `700` | `250` | Metres of strip. border: on a world of 8192 m, on a smaller one less in proportion |
| `edge.deadly` | 0 to 1, also a fraction | `0.5` |  | border: this part of the strip, the outer one, is deadly, in place of rim.chunks. 0 = rim.chunks counts |
| `edge.rough` | 0 to 200 | `170` | `60` | coast, border: how many metres the border of the strip goes to and fro |
| `edge.water` | 100 to 1000 |  | `350` | beyond: metres of water between the island and the dead land |
| `edge.roads` | `true`, `false` | `false` | `false` | Highways and towns may lie in the strip too. false = only single buildings and gravel tracks |
| `edge.buildings` | 0 to 300 | `12` |  | How many single buildings are tried in the strip (and in all other wasteland). Not given: as the game has it at the coast, 8 beyond the water |
| `edge.oil` | `true`, `false` | `true` | `true` | Oil shale in the ground of the strip (and of all other wasteland there is) |

### The deadly rim

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `rim.on` | `true`, `false` | `true` | `true` | The outermost chunks of the world are deadly, all the way round |
| `rim.anywhere` | `true`, `false` |  |  | Also in a world that was not made by d8-world. Left out: only in its own worlds |
| `rim.chunks` | 5 to 60 | `22` | `8` | How many chunks of 16 m are deadly. The game itself stops vehicles 66 m and walkers about 54 m from the edge, so less than 5 would never be reached |
| `rim.warning` | 1 to 60 | `4` | `6` | How many chunks before that the warning comes. No building or small island lies in these or in the deadly ones |
| `rim.warn` | `true`, `false` | `true` | `true` | Players get the warning and see the seconds that are left |
| `rim.seconds` | 0 to 3600 | `10` | `10` | Seconds a player can stay in the deadly chunks before it does harm |
| `rim.recover` | 0.1 to 20, also a fraction | `2` | `2` | Outside them that time comes back this many times as fast |
| `rim.harm` | 0 to 100 | `4` | `7` | Health a player loses each second when the time is up. 0 = only the warning |
| `rim.rise` | 0 to 10, also a fraction | `2` |  | How much more harm it does further out and the longer it takes: 0 = the same everywhere, 2 = three times as much at the end, and as much again after 20 seconds |

### Which buildings, streets and traders

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `buildings` | `'by place'`, `'game'` |  |  | by place = farms in the fields, cabins in the woods, petrol stations along the highway, towns with quarters and landmarks: the lists in shared/buildings.lua, or your own in Config.Buildings. game = as the game has it |
| `repeats` | `'last'`, `'game'` |  |  | last = a building comes back only when all others that fit the plot were used, and then far away. On street tiles of the game that counts for traders too: most worlds then have one of each. game = the way of the game itself, which only keeps two of the same 1 km apart |
| `streets` | `'own'`, `'game'` |  |  | own = streets of ours: they bend, with cycle paths, pavements, greens and roundabouts, laid as models; what they look like is in shared/streets.lua, or your own in Config.Streets. game = the street tiles of the game |
| `traders` | `'everywhere'`, `'own biome'` | `'everywhere'` | `'everywhere'` | everywhere = all five traders in every biome. own biome = as the game has it, one kind of trader for each biome. With streets of ours every town and village has one and a city two: traders in shared/streets.lua |

### What the game makes itself

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `biomes.forest` | 0 to 1000 | `100` | `100` | How often this biome is chosen. 0 = never |
| `biomes.burnt_forest` | 0 to 1000 | `0` | `0` | How often this biome is chosen. 0 = never |
| `biomes.desert` | 0 to 1000 | `0` | `0` | How often this biome is chosen. 0 = never |
| `biomes.snow` | 0 to 1000 | `0` | `0` | How often this biome is chosen. 0 = never |
| `biomes.wasteland` | 0 to 1000 | `0` | `0` | How often this biome is chosen. 0 = never |
| `land.plains` | 0 to 1000 | `5` | `5` | How often this kind of land is chosen. 0 = never |
| `land.hills` | 0 to 1000 | `4` | `4` | How often this kind of land is chosen. 0 = never |
| `land.mountains` | 0 to 1000 | `0` | `0` | How often this kind of land is chosen. 0 = never |
| `water.rivers` | 0 to 100 | `0` | `0` | How many of them |
| `water.lakes` | 0 to 100 | `0` | `0` | How many of them |
| `water.craters` | 0 to 100 | `0` | `0` | How many of them |
| `water.canyons` | 0 to 100 | `0` | `0` | How many of them |
| `water.height` | 10 to 33 |  |  | Height of the sea and the lakes in metres. The land begins at 35 |
| `borders.north` | `'sea'`, `'land'`, `'any'` | `'land'` |  | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.east` | `'sea'`, `'land'`, `'any'` | `'land'` |  | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.south` | `'sea'`, `'land'`, `'any'` | `'land'` |  | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.west` | `'sea'`, `'land'`, `'any'` | `'land'` |  | What is at this side of the world. any = the seed decides. An island makes its own |

### Towns

`towns.count.<kind>`, 0 to 100: how many of a kind are tried. What finds no room is left out or gets smaller. `towns.tiles.<kind>.least` and `.most`, 1 to 100: its size in squares of 150 by 150 m, without the farms around it. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets.

| Kind | heartland: how many, size | green-island: how many, size |
|---|---|---|
| `forest_countrytown` | 6, 2 to 3 | 6, 2 to 3 |
| `bforest_countrytown` |  |  |
| `bforest_town` |  |  |
| `countrytown` | 3, 4 to 6 | 3, 4 to 6 |
| `town` | 3, 6 to 9 | 3, 6 to 9 |
| `city` | 2, 11 to 16 | 2, 11 to 16 |
| `wasteland_city` |  |  |
| `citybig` | 1, 24 to 32 | 1, 24 to 32 |
| `oldwest` |  |  |

| Setting | May be | heartland | green-island | What it does |
|---|---|---|---|---|
| `towns.allow.forest` | a list of kinds of town | `{ 'forest_countrytown', 'countrytown', 'town', 'city', 'citybig' }` | `{ 'forest_countrytown', 'countrytown', 'town', 'city', 'citybig' }` | Kinds of town the forest may have. The game itself only allows forest_countrytown |
| `towns.allow.burnt_forest` | a list of kinds of town |  |  | Kinds of town the burnt forest may have |
| `towns.allow.desert` | a list of kinds of town |  |  | Kinds of town the desert may have |
| `towns.allow.snow` | a list of kinds of town |  |  | Kinds of town the snow may have |
| `towns.allow.wasteland` | a list of kinds of town | `{}` | `{}` | Kinds of town the wasteland may have |
| `towns.count.roadside` | 0 to 100 | `6` | `6` | Single street tiles along a highway |
| `towns.coastal` | 0 to 20 |  | `4` | How many of the villages (forest_countrytown) are looked a place for near the coast. Needs an island |

<!-- end of the list -->

## Presets of your own

Any file in `presets/` adds a map, and so does a small resource of its own: [docs/MAKE_A_MAP.md](docs/MAKE_A_MAP.md). The last is better, for an update of d8-world replaces its own folder. A preset may say `base = 'heartland'`: what it does not say itself is then as that one has it.

A map that is a resource of its own is the map, whatever `Preset` says. With more than one of them `Preset` says which.

## For programs

A program such as the Day8 Launcher writes one line in `day8.cfg` instead of `config.lua`:

```
d8-world.Settings "eyJwcmVzZXQiOiJncmVlbi1pc2xhbmQiLCJjaGFuZ2UiOnsicml2ZXJzIjp7ImNvdW50Ijo1fX19"
```

- The value is JSON in base64 (UTF-8; the alphabet for addresses is read as well), always between double quotes: base64 can hold `//`, and outside quotes that begins a remark.
- The JSON of that line: `{ "preset": "green-island", "change": { "rivers": { "count": 5 } } }`. Both parts may be left out, and `change` has the same form as `Change`. A list replaces the whole list.
- The order: the preset, then `Change` in `config.lua`, then this line. So write only what somebody changed, not every setting.
- What is wrong or unknown gets a line in the log, and what was there stays. Checking it before you write it is still better: `luajit tools/settings.lua resources/d8-world json` gives the lists above as JSON, with what each may be.
- An empty value, or no line, changes nothing.
