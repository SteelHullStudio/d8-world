# The settings of d8-world

For the owner of a server, and for programs such as the Day8 launcher that write them. In `config.lua` of the resource you set the same things by hand: `Preset` and `Change`.

## How to write them
One line in `day8.cfg`:
```
d8-world.Settings "eyJwcmVzZXQiOiJncmVlbi1pc2xhbmQiLCJjaGFuZ2UiOnsid2F0ZXIiOnsicml2ZXJzIjo1fX19"
```
- The value is **JSON in base64** (UTF-8, the normal alphabet; the URL one is read as well). **Always between double quotes**: base64 can hold `//`,
  and outside quotes that begins a comment. Plain JSON cannot be used here: day8.cfg takes the double quotes out and has no way to escape one.
- The JSON: `{ "preset": "green-island", "change": { "water": { "rivers": 5 }, "edge": { "place": "beyond" } } }`. Both parts may be left out.
  `change` is nested as the paths below: `water.rivers` is `{ "water": { "rivers": 5 } }`. A list (`mountains`, `towns.allow.*`) replaces the whole list.
- Order: the preset, then `Change` in the owner's config.lua, then this line. So write only what the owner changed in the launcher, not every setting.
- The name of the line is the usual `<resource>.<field>` of day8.cfg; the core needed no change. An empty value or no line = no changes.
- Wrong or unknown: a line in the server log that names the setting, what it may be and what was given; the value that was there stays. Checking
  before writing is still better: the list below says what each may be.
- `number`: whole unless it says it may have a fraction. `names`: a list of names; `[]` = none. "the game's" = d8-world asks nothing.

## When they count
Only when the server makes a **new** world. For a world that is there already just `rim.*` and `edge.deadly` change
something (after a restart), and `edge.oil` in places where nobody has been yet. The size and the seed are not here: those are `world_size` and `world_seed` in day8.cfg.

## Presets
`heartland` (the default: land to the edge, wasteland all round, its outer half deadly), `green-island` (an island in the sea), `vanilla` (the game's own world, nothing asked).

Two more are **drawn maps**: the seed only decides the details, the lakes, towns, roads and railway lie where the file says.

| Preset | `world_size` | What it is |
|---|---|---|
| `greatlake` | 12288 | our own map: a great river with a lake, a capital, 18 towns and villages, highways and a railway |
| `example` | 6144 | a small map in one file, to make your own from: `docs/MAKE_A_MAP.md` |

A map can also be a **resource of its own** (`docs/MAKE_A_MAP.md`): `world_map 'map.lua'` in its `resource.lua` and `ensure my-map` in `day8.cfg`. A map that is started this way is the map, whatever `Preset` says; a preset that the launcher's line names goes before it. With more than one of them `Preset` says which.

Any file in `presets/` adds one as well. It may say `base = 'the name of another preset'`: what it does not say itself is then as that one has it. The columns below are of the presets that are not drawn.

## The list
Made from `d8-world/shared/options.lua`, which also does the checking.

| Path | Kind | May be | heartland | green-island | vanilla | What it does |
|---|---|---|---|---|---|---|
| `biomes.forest` | number | 0 to 1000 | `100` | `100` | the game's | How often this biome is chosen. 0 = never |
| `biomes.burnt_forest` | number | 0 to 1000 | `0` | `0` | the game's | How often this biome is chosen. 0 = never |
| `biomes.desert` | number | 0 to 1000 | `0` | `0` | the game's | How often this biome is chosen. 0 = never |
| `biomes.snow` | number | 0 to 1000 | `0` | `0` | the game's | How often this biome is chosen. 0 = never |
| `biomes.wasteland` | number | 0 to 1000 | `0` | `0` | the game's | How often this biome is chosen. 0 = never |
| `land.plains` | number | 0 to 1000 | `5` | `5` | the game's | How often this kind of land is chosen. 0 = never |
| `land.hills` | number | 0 to 1000 | `4` | `4` | the game's | How often this kind of land is chosen. 0 = never |
| `land.mountains` | number | 0 to 1000 | `0` | `0` | the game's | How often this kind of land is chosen. 0 = never |
| `water.rivers` | number | 0 to 100 | `0` | `0` | the game's | How many of them |
| `water.lakes` | number | 0 to 100 | `0` | `0` | the game's | How many of them |
| `water.craters` | number | 0 to 100 | `0` | `0` | the game's | How many of them |
| `water.canyons` | number | 0 to 100 | `0` | `0` | the game's | How many of them |
| `water.height` | number | 10 to 33 | the game's | the game's | the game's | Height of the sea and the lakes in metres. The land begins at 35 |
| `borders.north` | choice | sea, land, any | `"land"` | the game's | the game's | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.east` | choice | sea, land, any | `"land"` | the game's | the game's | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.south` | choice | sea, land, any | `"land"` | the game's | the game's | What is at this side of the world. any = the seed decides. An island makes its own |
| `borders.west` | choice | sea, land, any | `"land"` | the game's | the game's | What is at this side of the world. any = the seed decides. An island makes its own |
| `island.on` | yes | true, false | `false` | `true` | `false` | The world is one island |
| `island.margin` | number | 100 to 1500 | the game's | `600` | `600` | Metres of sea there is at least at the edge of the world |
| `island.rough` | number | 0 to 1, may have a fraction | the game's | `0.5` | `0.5` | How ragged the coast is: 0 = round, 1 = very ragged |
| `island.bays` | number | 0 to 12 | the game's | `3` | `3` | Large bays |
| `island.capes` | number | 0 to 12 | the game's | `2` | `2` | Points of land that stick out into the sea |
| `island.islets` | number | 0 to 12 | the game's | `6` | `6` | Smaller islands in the sea around it, near enough for a boat or a long swim. Not with the edge beyond the water |
| `island.relief` | number | 0 to 20 | `7` | `7` | `7` | Metres the plains go gently up and down. Also in a world with large lakes in place of an island |
| `lakes.count` | number | 0 to 6 | `2` | the game's | `0` | Large lakes in a world without an island. Rivers end in them |
| `lakes.least` | number | 100 to 800 | `280` | the game's | `280` | Metres from the middle of the smallest of them to its shore |
| `lakes.most` | number | 100 to 800 | `420` | the game's | `420` | The same for the largest |
| `lakes.rough` | number | 0 to 1, may have a fraction | `0.6` | the game's | `0.6` | How ragged their shores are: 0 = an oval |
| `coast.beach` | yes | true, false | `true` | `true` | `true` | Sand at the sea, at lakes and at the mouths of rivers |
| `coast.least` | number | 0 to 150 | `10` | `15` | `15` | Metres of sand at capes |
| `coast.most` | number | 0 to 150 | `45` | `60` | `60` | Metres of sand in bays |
| `coast.cliffs` | number | 0 to 1, may have a fraction | `0.2` | `0.25` | `0.25` | How much of the coast is steep, without a beach |
| `island.least` | number | 100 to 800 | the game's | `150` | `150` | Metres from the middle of the smallest of them to its coast |
| `island.most` | number | 100 to 800 | the game's | `380` | `380` | The same for the largest. One that finds no room gets smaller |
| `island.green` | number | 0 to 12 | the game's | `4` | `4` | How many of them are green. The others are wasteland, with oil shale |
| `island.buildings` | number | 0 to 12 | the game's | `5` | `5` | On how many of them a building is tried |
| `mountains` | list | list of { height 20-190, radius 100-1500, length 0-4000, across true/false }, 10 at most | `[{"height":180,"radius":650,"length":1000},{"height":100,"radius":480,"length":700},{"height":70,"radius":380,"length":900}]` | `[{"height":180,"radius":650,"length":1000,"across":true},{"height":100,"radius":480,"length":700},{"height":70,"radius":380,"length":900}]` | the game's | Real mountains on top of the hills, 10 at most. The place is looked for |
| `rivers.count` | number | 0 to 10 | `2` | `2` | `0` | Rivers from the foot of a mountain to the sea or to a large lake. Needs an island or lakes. (water.rivers are the loose pieces of river the game has) |
| `rivers.width` | number | 6 to 60 | `22` | `22` | `16` | Metres from bank to bank near the end |
| `rivers.mouth` | number | 6 to 200 | `55` | `55` | `40` | The same where it reaches the sea |
| `rivers.bends` | number | 0 to 1, may have a fraction | `0.5` | `0.5` | `0.5` | How much they wind on flat land |
| `rivers.brooks` | number | 0 to 12 | `3` | `3` | `3` | Brooks that join each river, if there is room |
| `rivers.lakes` | number | 0 to 5 | `1` | `1` | `1` | Lakes on the way of each river, if there is room |
| `edge.on` | yes | true, false | `true` | `true` | `false` | A strip of wasteland around the green. It does no harm by itself. Needs an island, but for border |
| `edge.place` | choice | map, coast, beyond, border | `"border"` | `"map"` | `"map"` | border = no sea: a strip along the four edges of the map, an island is not needed. map = green to the sea, wasteland only on some of the small islands. coast = the coast itself is the strip. beyond = green to the beach, dead land across the water |
| `edge.width` | number | 50 to 1500 | `700` | `250` | `250` | Metres of strip. border: on a world of 8192 m, on a smaller one less in proportion |
| `edge.deadly` | number | 0 to 1, may have a fraction | `0.5` | the game's | `0.5` | border: this part of the strip, the outer one, is deadly, in place of rim.chunks. 0 = rim.chunks counts |
| `edge.rough` | number | 0 to 200 | `170` | `60` | `60` | coast, border: how many metres the border of the strip goes to and fro |
| `edge.water` | number | 100 to 1000 | the game's | `350` | `350` | beyond: metres of water between the island and the dead land |
| `edge.roads` | yes | true, false | `false` | `false` | `false` | Highways and towns may lie in the strip too. false = only single buildings and gravel tracks |
| `edge.buildings` | number | 0 to 300 | `12` | the game's | the game's | How many single buildings are tried in the strip (and in all other wasteland). Not given: as the game has it at the coast, 8 beyond the water |
| `edge.oil` | yes | true, false | `true` | `true` | `true` | Oil shale in the ground of the strip (and of all other wasteland there is) |
| `rim.on` | yes | true, false | `true` | `true` | `false` | The outermost chunks of the world are deadly, all the way round |
| `rim.chunks` | number | 5 to 60 | `22` | `8` | `8` | How many chunks of 16 m are deadly. The game itself stops vehicles 66 m and walkers about 54 m from the edge, so less than 5 would never be reached |
| `rim.warning` | number | 1 to 60 | `4` | `6` | `6` | How many chunks before that the warning comes. No building or small island lies in these or in the deadly ones |
| `rim.warn` | yes | true, false | `true` | `true` | `true` | Players get the warning and see the seconds that are left |
| `rim.seconds` | number | 0 to 3600 | `10` | `10` | `10` | Seconds a player can stay in the deadly chunks before it does harm |
| `rim.recover` | number | 0.1 to 20, may have a fraction | `2` | `2` | `2` | Outside them that time comes back this many times as fast |
| `rim.harm` | number | 0 to 100 | `4` | `7` | `7` | Health a player loses each second when the time is up. 0 = only the warning |
| `rim.rise` | number | 0 to 10, may have a fraction | `2` | the game's | `0` | How much more harm it does further out and the longer it takes: 0 = the same everywhere, 2 = three times as much at the end, and as much again after 20 seconds |
| `towns.allow.forest` | names | forest_countrytown, bforest_countrytown, bforest_town, countrytown, town, city, wasteland_city, citybig, oldwest | `["forest_countrytown","countrytown","town","city","citybig"]` | `["forest_countrytown","countrytown","town","city","citybig"]` | the game's | Kinds of town the forest may have. The game itself only allows forest_countrytown |
| `towns.allow.burnt_forest` | names | forest_countrytown, bforest_countrytown, bforest_town, countrytown, town, city, wasteland_city, citybig, oldwest | the game's | the game's | the game's | Kinds of town the burnt forest may have |
| `towns.allow.desert` | names | forest_countrytown, bforest_countrytown, bforest_town, countrytown, town, city, wasteland_city, citybig, oldwest | the game's | the game's | the game's | Kinds of town the desert may have |
| `towns.allow.snow` | names | forest_countrytown, bforest_countrytown, bforest_town, countrytown, town, city, wasteland_city, citybig, oldwest | the game's | the game's | the game's | Kinds of town the snow may have |
| `towns.allow.wasteland` | names | forest_countrytown, bforest_countrytown, bforest_town, countrytown, town, city, wasteland_city, citybig, oldwest | `[]` | `[]` | the game's | Kinds of town the wasteland may have |
| `towns.count.forest_countrytown` | number | 0 to 100 | `6` | `6` | the game's | How many of this kind of town are tried |
| `towns.tiles.forest_countrytown.least` | number | 1 to 100 | `2` | `2` | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.forest_countrytown.most` | number | 1 to 100 | `3` | `3` | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.bforest_countrytown` | number | 0 to 100 | the game's | the game's | the game's | How many of this kind of town are tried |
| `towns.tiles.bforest_countrytown.least` | number | 1 to 100 | the game's | the game's | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.bforest_countrytown.most` | number | 1 to 100 | the game's | the game's | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.bforest_town` | number | 0 to 100 | the game's | the game's | the game's | How many of this kind of town are tried |
| `towns.tiles.bforest_town.least` | number | 1 to 100 | the game's | the game's | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.bforest_town.most` | number | 1 to 100 | the game's | the game's | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.countrytown` | number | 0 to 100 | `3` | `3` | the game's | How many of this kind of town are tried |
| `towns.tiles.countrytown.least` | number | 1 to 100 | `4` | `4` | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.countrytown.most` | number | 1 to 100 | `6` | `6` | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.town` | number | 0 to 100 | `3` | `3` | the game's | How many of this kind of town are tried |
| `towns.tiles.town.least` | number | 1 to 100 | `6` | `6` | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.town.most` | number | 1 to 100 | `9` | `9` | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.city` | number | 0 to 100 | `2` | `2` | the game's | How many of this kind of town are tried |
| `towns.tiles.city.least` | number | 1 to 100 | `11` | `11` | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.city.most` | number | 1 to 100 | `16` | `16` | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.wasteland_city` | number | 0 to 100 | the game's | the game's | the game's | How many of this kind of town are tried |
| `towns.tiles.wasteland_city.least` | number | 1 to 100 | the game's | the game's | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.wasteland_city.most` | number | 1 to 100 | the game's | the game's | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.citybig` | number | 0 to 100 | `1` | `1` | the game's | How many of this kind of town are tried |
| `towns.tiles.citybig.least` | number | 1 to 100 | `24` | `24` | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.citybig.most` | number | 1 to 100 | `32` | `32` | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.oldwest` | number | 0 to 100 | the game's | the game's | the game's | How many of this kind of town are tried |
| `towns.tiles.oldwest.least` | number | 1 to 100 | the game's | the game's | the game's | Its smallest size, in street tiles of 150 by 150 m, without the farms around it |
| `towns.tiles.oldwest.most` | number | 1 to 100 | the game's | the game's | the game's | Its largest size. From 10 on the size is always in the upper half; from 17 on the middle is a full block of streets |
| `towns.count.roadside` | number | 0 to 100 | `6` | `6` | the game's | Single street tiles along a highway |
| `towns.coastal` | number | 0 to 20 | the game's | `4` | the game's | How many of the villages (forest_countrytown) are looked a place for near the coast. Needs an island |
| `repeats` | choice | last, game | the game's | the game's | the game's | last = a building comes back only when all others that fit the plot were used, and then far away. game = the way of the game itself, which only keeps two of the same 1 km apart |
| `buildings` | choice | by place, game | the game's | the game's | the game's | by place = farms in the fields, cabins in the woods, petrol stations along the highway, towns with quarters and landmarks: the lists in shared/buildings.lua, or your own in Config.Buildings. game = as the game has it |
| `streets` | choice | own, game | the game's | the game's | the game's | own = streets of ours: they bend, with cycle paths, pavements, greens and roundabouts, laid as models; what they look like is in shared/streets.lua, or your own in Config.Streets. game = the street tiles of the game |
| `traders` | choice | everywhere, own biome | `"everywhere"` | `"everywhere"` | `"own biome"` | everywhere = all five traders in every biome. own biome = as the game has it, one kind of trader for each biome |
