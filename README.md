# d8-world

Better worlds for 7 Days to Die: real mountains, lakes with beaches, rivers that reach the sea, a deadly wasteland all round, and maps you draw yourself in one text file, with towns, highways, bridges and a railway. For [Day8](https://day8.steelhullstudio.nl/) servers and for your own singleplayer game. Everything is Lua, and every number can be changed.

![A gate in the wall of the capital at night, in the rain](docs/images/gate.jpg)

## What it does

- **Land.** Mountains with a ridge, lakes with beaches, rivers that begin as a brook and end in a lake or in the sea, coasts with bays and cliffs.
- **An end to the world.** A strip of wasteland all round, and its outer half is deadly. Players get a warning first, then a countdown.
- **Drawn maps.** A map is one Lua file that says where the water is, which towns there are and how the roads run. It is the same land for everybody. One of 12 by 12 km is ready to play, a small one is there to make your own from.
- **Roads and streets on those maps.** Highways with exits, provincial roads with a cycle path, village streets with cycle lanes and pavements, roundabouts, traffic lights, bridges, lamps, signs with the names of the towns, wrecks, and asphalt that has seen better days. No tree hangs in the road, and a truck gets through everywhere.
- **Towns with a middle.** Streets that bend, greens, alleys and car parks. Every town and village has its trader, a city has two. The largest buildings of the game stand there once each, with what belongs in front of them. The capital of the large map has a wall of containers round its centre: get in by a gate, and it is far more dangerous behind it.

The server makes the world once, and hands it out to who joins, as with every world. Players need nothing but the Day8 Launcher. The roads and the towns add nothing to download: they are made of what the game already has.

## What you need

- 7 Days to Die. Tested with version 3.5.
- On a server: Day8Core **0.7.260** or newer. With an older one the log says so in one line, and the game makes its own world.
- For singleplayer: the [Day8 Launcher](https://day8.steelhullstudio.nl/launcher/) 0.6.36 or newer.
- For the railway on a drawn map: the newest [d8-rails](https://github.com/SteelHullStudio/d8-rails). Without it there is simply no railway.

## Install it on a server

1. Download d8-world from [Nexus Mods](https://www.nexusmods.com/7daystodie/mods/3123) or from the [releases](https://github.com/SteelHullStudio/d8-world/releases), and copy all folders in `resources` from it into the folder `resources` of your server: `d8-world`, and beside it `d8-world-heartland`, `d8-world-greatlake` and `d8-world-example`, its maps as resources of their own.
2. Add this line to `resources/resources.cfg`:

   ```
   ensure d8-world
   ```

3. Say in `day8.cfg` which world you want:

   ```
   world       RWG              # a world of its own, made by the server
   world_size  8192             # see the table of maps below
   world_seed  my-first-world   # any word. Another word gives another world
   game_name   MyWorld
   d8-world.Preset  heartland   # which map: heartland, green-island, greatlake, example or vanilla
   ```

   Or start the map as a resource: `ensure d8-world-greatlake` below `ensure d8-world` (or `d8-world-heartland`, `d8-world-example`). That is the same map, and a map of somebody else comes in the same way ([docs/MAKE_A_MAP.md](docs/MAKE_A_MAP.md)). A map that is started goes before `d8-world.Preset`; with two of them the first one is made, and the log says so.

4. Start the server. It makes the world first, which takes a few minutes (see [below](#how-long-it-takes)). When the log says `StartGame done`, you can join.

The log says what became of it: `this world is made with 'heartland'`, how many towns there are, and in one line each what did not fit or what is wrong in your settings.

**With a railway:** put `d8-rails` beside it, write `ensure d8-rails` above `ensure d8-world`, and add this to `day8.cfg` before the world is made:

```
d8-rails.World.Enabled  true
```

**A world that exists is never made again.** The game knows a world by its seed and its size. To get a new one, change `world_seed`, or stop the server and delete the folder of the world in `GeneratedWorlds` together with its save game.

## Use it in singleplayer

1. Open the Day8 Launcher and choose **World generator**.
2. Press **Open the resources folder**, copy all folders in `resources` from the [download](https://www.nexusmods.com/7daystodie/mods/3123) into it (`d8-world` and its three maps, each with a `resource.lua`), and press **Check again**.
3. Switch **d8-world** on, on its card, and choose a start with the size it says:
   - **Heartland (size 4096 to 10240)**: from 4 km to 10 km.
   - **Great lake (size 12288)**: 12 km.
   - **Example map (size 6144)**: 6 km.
   - **Green island**: from 6 km to 10 km.

   Choose a seed, and change what you like under Advanced.
4. Press **Make world**. When it is ready, press **Play**.

The launcher does not check the size. Great lake and Example map are drawn for one size: in another one the game makes its own world, without d8-world and without the deadly rim, and the launcher only says that the world is made. One map is on at a time. **Classic** switches nothing off: for the game's own world, switch the card of the map off first.

The game has to be closed while the launcher makes the world. A world you like can go to your server too: **Use on my server** makes a zip of it.

## The maps

| Map | | `world_size` | What it is |
|---|---|---|---|
| `heartland` | ![A map of heartland](resources/d8-world/presets/heartland.jpg) | 4096 to 10240 | Green land to the edge: mountains, two large lakes, rivers, one real city and towns down to hamlets. Wasteland all round, its outer half deadly. The one you get when you choose nothing. [The whole map](docs/images/map-heartland.jpg) |
| `green-island` | ![A map of green-island](resources/d8-world/presets/green-island.jpg) | 6144 to 10240 | One green island with mountains, rivers and beaches, and smaller islands around it. No snow, no desert. [The whole map](docs/images/map-green-island.jpg) |
| `greatlake` | ![The map of greatlake](resources/d8-world/presets/greatlake.jpg) | 12288 | Our own drawn map: a great river with a lake, snow on the tops, a walled capital, 18 more towns, highways with exits, and a railway. [The whole map](docs/images/map-greatlake.jpg) |
| `example` | ![The map of example](resources/d8-world/presets/example.jpg) | 6144 | A small drawn map to make your own from: a lake, a mountain, five towns, roads and a railway. [The whole map](docs/images/map-example.jpg) |
| `vanilla` | | any | Nothing is asked: the world the game makes by itself. Only the edges of its roads are softer |

`heartland` and `green-island` come out of the seed: these are one of each, and another word gives another one. The drawn maps have their water, towns and roads where the map says; only the hills and woods between them follow the seed.

On the pictures the roads and streets are white and red, the thin red line through the land is the railway, the dark squares are buildings, and the striped rim is the deadly part.

A drawn map only fits the size it was drawn for. With another `world_size` the log says so, and the game makes its own world.

`heartland`, `greatlake` and `example` are also resources of their own: `d8-world-heartland`, `d8-world-greatlake` and `d8-world-example`. They are the starts in the World generator of the launcher, and on a server `ensure d8-world-greatlake` makes the same map as `d8-world.Preset greatlake`.

A map can also be a small resource of your own, or of somebody else: [docs/MAKE_A_MAP.md](docs/MAKE_A_MAP.md) shows how, step by step, from a copy of `d8-world-example`.

| | |
|---|---|
| ![The capital after dark](docs/images/city.jpg) | ![In the headlights on the highway](docs/images/highway.jpg) |
| ![A village street with cycle lanes and pavements](docs/images/village.jpg) | ![The large church of the capital](docs/images/church.jpg) |
| ![A camp at the water, with the highway bridge](docs/images/lake.jpg) | ![On that bridge](docs/images/bridge.jpg) |

All of it was photographed in the game, on the maps `greatlake` and `example`.

## How long it takes

Once, when the world is made. Measured on a server with an Intel i7-8700 (six cores, from 2017), from starting the server until players can join:

| Map | `world_size` | Ready after | Memory it needs |
|---|---|---|---|
| `heartland` | 4096 | 1¼ minutes | 2.5 GB |
| `example` | 6144 | 2 minutes, with a railway 2¼ | 3 GB |
| `green-island` | 6144 | 1½ minutes | 3 GB |
| `green-island` | 8192 | 2¼ minutes | 4 GB |
| `heartland` | 8192 | 2½ minutes | 4.5 GB |
| `heartland` | 10240 | 2½ minutes | 5.5 GB |
| `green-island` | 10240 | 3½ minutes | 5.5 GB |
| `greatlake`, with its railway | 12288 | 4¾ minutes | 8 GB |

That is the memory of the server alone. Give it 12 GB for `greatlake`, or your system may stop it halfway.

After that a start takes as long as with any other world of that size.

One step of the work may take 120 seconds at most, and the longest one of the largest map takes 30 on that server. Is yours far slower? Then put this in `day8.cfg` before you make the world:

```
day8_worldStepSeconds  600
```

A world whose making was cut off says so in the log at every start.

## What can still change in a world that exists

A world is made once. What is in the ground, where the water is, the towns, the streets and what stands in them never change after that, not by a setting and not by an update of d8-world.

This is laid again at every start of the server, so you can change it at any time:

- the names of the towns (`Names`) and the road signs (`Signs`);
- the models of the roads and streets (`Roads`, and `look`, `range` and `slant` in `Streets`), the bridges (`Bridges`), lamps (`Lamps`), wear (`Wear`) and litter (`Roadside`);
- whether the game strews loose stones, bricks and cars over the streets (`strewn` in `Streets`), where no player has been before;
- the deadly rim: `rim` in `Change`, and what players read there (`Texts`);
- how dangerous it is behind the wall of the capital (`danger` in `City`);
- the colour of the beaches (`Beach`).

Worlds that were made without d8-world are left alone. Take d8-world away, and its worlds stay playable: the land, the towns and the painted ground are part of them. The models of the roads, the signs, the lamps and the deadly rim are gone then.

## The settings people change most

`resources/d8-world/config.lua` holds the settings. The server makes that file at its first start, and an update never touches it. For a single value one line in `day8.cfg` works too: `d8-world.Preset greatlake`.

```lua
-- Another map (for a new world)
Config.Preset = 'greatlake'

-- Your own names for the towns of a drawn map
Config.Names = { Hoofdstad = 'Kingsport', Havenstad = 'Port Mercy' }

-- Some settings of the map: more rivers, two large cities, no deadly rim (for a new world, but for rim)
Config.Change = { rivers = { count = 5 }, towns = { count = { citybig = 2 } }, rim = { on = false } }

-- The capital without a wall
Config.City = { wall = false }

-- Fewer wrecks on the roads: one every 1500 metres in the land, every 400 near a town (for a new world)
Config.Wrecks = { Wild = 1500, Town = 400 }

-- For slower computers: no moss, dirt and leaves on the streets, and no litter along the roads
Config.Wear = false
Config.Roadside = false
```

A mistake never breaks anything. The log names it in one line, and what was there stays:

```
config.lua: Wrecks.Wild must be a number from 15, not 'many': it stays 650
```

Every setting, with what it may be: [SETTINGS.md](SETTINGS.md).

## What is not good yet

This is the first public version. What we know:

- The drawn maps are young. Here and there a street ends a few centimetres too high, or a kerb runs a metre too far.
- The large bridges of the roads can't be destroyed yet. The next version makes them break and fall like everything else in the game.
- How many frames per second the capital costs is not measured yet. Slow there? Switch off `Wear` and `Roadside` first.
- `heartland` and `green-island` have the streets of the game. Our own streets and roads are only on drawn maps.
- The launcher offers the maps above. A map of your own shows there as a start too: [docs/MAKE_A_MAP.md](docs/MAKE_A_MAP.md#in-singleplayer-with-the-day8-launcher).
- The road signs know A to Z, digits, a space and `- . ' &`. A letter with an accent becomes the plain one, other letters stay empty.
- While a world is made, the game itself may write warnings in the log, such as `HighwayPlanner gateway has only 1 connections` and `Tile starting with rwg_tile_corner not found!`. They are harmless.

## Questions, ideas, something wrong?

Ask on the [Day8 forum](https://day8.steelhullstudio.nl/forum/), or open an [issue](https://github.com/SteelHullStudio/d8-world/issues). For something wrong in a world, say which map, size and seed, and where you stand: the map of the game shows it.

## What is in here

- `resources/d8-world`: the resource itself. This is all a server needs.
- `resources/d8-world-heartland`, `resources/d8-world-greatlake`, `resources/d8-world-example`: three maps of it as resources of their own, the starts in the launcher. The example is the one to copy for a map of your own.
- [docs/MAKE_A_MAP.md](docs/MAKE_A_MAP.md): make a map of your own.
- [SETTINGS.md](SETTINGS.md): every setting. `luajit tools/settings.lua resources/d8-world` writes its list.
- [CHANGELOG.md](CHANGELOG.md): what is new.
- `tools/check_world.py`: reads a finished world and tells which buildings stand where, and which ones twice. For who makes a map.
- `tools/sketch.py` and `tools/land.py`: how the land of `greatlake` was drawn. A map of your own does not need them.
- `tests`: `luajit tests/<name>_test.lua resources/d8-world` runs one without a game (`wrecks_test.lua` also asks for the roads of a finished world). `python3 tests/release_zips_test.py` checks the download.
- `tools/release_zips.py`: makes the download of a release from what is committed.

Open source under the [MIT licence](LICENSE). Made by Steel Hull Studio.
