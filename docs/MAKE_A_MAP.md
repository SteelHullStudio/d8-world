# Make a map of your own

A map is one Lua file: where the lake is, where the river runs, which towns there are, how the roads and the railway go. No pictures, no editor, no C#. Day8 makes the world out of it when the server starts: hills, woods, beaches, bridges, streets, buildings, level crossings and road signs come by themselves.

You need the resource `d8-world` and Day8Core 0.7.260 or newer: on a server ([how to install it](../README.md#install-it-on-a-server)), or in singleplayer the Day8 Launcher ([below](#in-singleplayer-with-the-day8-launcher)). For the railway also `d8-rails`; without it the map simply has none.

## 1. Copy the example

Your map is a small resource of its own, so it stays yours when `d8-world` gets an update, and you can give it to others. The download has one to start from: the folder `d8-world-example`, the example map as a resource of its own.

1. Copy the folder `resources/d8-world-example` and call the copy `my-map`. The name is yours to choose: small letters, digits and `-`. Your map gets that name.
2. `map.lua` in it is the map itself; how to change it is told below, from [How places are written](#3-how-places-are-written) on. In `resource.lua` beside it, put your own name, version and texts:

```lua
name 'my-map'
version '1.0.0'
author 'Your name'
description 'A lake, five towns and a railway'

dependency 'd8-world'
world_map 'map.lua'

world_generator {
    kind = 'map',
    title = 'My map',
    about = 'A lake, five towns and a railway, drawn for a world of 6 km.',
    presets = {
        { id = 'my-map', name = 'My map (size 6144)',
          about = 'Switch d8-world on as well, and choose 6 km (6144): the map is drawn for that size. In another size the game makes its own world, without d8-world.' },
    },
}
```

   `world_map 'map.lua'` makes it a map. `world_generator` shows it in the World generator of the Day8 Launcher ([below](#in-singleplayer-with-the-day8-launcher)); on a server it changes nothing.

On a server:

3. In `day8.cfg`:

```
world       RWG
world_size  6144
world_seed  anything
game_name   MyMap
day8_worldPictures  1
d8-rails.World.Enabled  true
```

4. In `resources/resources.cfg`, in this order:

```
ensure d8-rails
ensure d8-world
ensure my-map
```

   No `d8-rails`? Then leave out its two lines, the one in `day8.cfg` and the one here.

5. Start the server. A world of this size takes one to three minutes.

That is all: `d8-world` sees that your resource brings a map and makes the world with it. There is nothing to set in its `config.lua`.

You now have a map with a lake, a river, a mountain with snow on top, five towns, roads and a railway. From here on you change it. This is what the example looks like in the game:

| | |
|---|---|
| ![The lake with its island and the harbour building on the beach](images/example-lake.jpg) | ![Lakewood, the city](images/example-city.jpg) |
| ![The highway between two towns, with old wrecks](images/example-highway.jpg) | ![A village street with cycle lanes and pavements](images/example-village.jpg) |

### In singleplayer, with the Day8 Launcher

With the `world_generator` block in its `resource.lua`, your map stands as a start of its own in the **World generator** of every player with the [Day8 Launcher](https://day8.steelhullstudio.nl/launcher/) 0.6.36 or newer. No server is needed for it.

1. In the launcher, choose **World generator**, press **Open the resources folder** and put the folder `my-map` in it, beside `d8-world`. Press **Check again**.
2. Choose the start **My map (size 6144)**, and switch **d8-world** on as well, on its card. Choose the size **6 km (6144)** and a seed, press **Make world**, and **Play** when it is ready.

- The launcher switches on only the resource of the start you choose, and the map is made by `d8-world`: so that one has to be on too. Without `d8-world` in the folder the card of your map says *Needs d8-world first*: that is what `dependency 'd8-world'` is for. On a server it changes nothing.
- `kind = 'map'`: of the resources with that kind one at a time is on, so two maps never stand in each other's way. Choosing a start switches its resource on, but Classic switches nothing off: for the game's own world, first switch your map off on its card.
- The launcher does not know for which size a map is drawn, so say it in the name and in `about`. In another size the game makes its own world, without the deadly rim; the launcher only says that the world is made, and the log says why.
- The launcher shows at most 40 letters of a name and 200 of its `about`; of `title` 60, and 300 of the `about` beside it, on the card of your resource.
- A start has only `id`, `name`, `about` and `set`. Day8Core 0.7.260 does not start a resource with another field in it, and its log says which.

## 2. Look at it before you play

With `day8_worldPictures 1` the server writes pictures of the world into its folder `worldstage`. `<name>` is the name that the game gives the world, such as *Caxoli County*:

| Picture | What you see |
|---|---|
| `<name> land.png` | only the land: water, hills, the deadly rim in dark red |
| `<name> first.png` | the land with the railway (red), the places where a road may cross it (yellow) and where you asked a town (white circles). Only with a railway |
| `<name> ready.png` | everything: roads (white), streets and railway (red), buildings (dark) |

The log of the server says the rest: how many of your towns stand where you asked them, how long the longest bridge is, and what did not fit. With `Config.Details = true` in the `config.lua` of `d8-world` it also says where everything stands: every exit, every roundabout, the ends of the streets.

## 3. How places are written

Every place is `{ x, z }` in metres from the middle of the world: x to the east, z to the north. In a world of 6144 m both go from -3072 to 3072.

```
              z = 3072
                 |
                 |      { 1000, 2000 } is here: 1000 m east, 2000 m north
                 |
 x = -3072 ----- 0 ----- x = 3072
                 |
                 |
              z = -3072
```

In the game the map shows the same numbers: `1000 E 2000 N` is `{ 1000, 2000 }`, `500 W 300 S` is `{ -500, -300 }`.

The outer 460 m of a world of 6144 m are the wasteland, and the outer half of that is deadly. Keep towns and roads out of it; rivers may run through.

## 4. The land

```lua
land = {
    level = 60, depth = 20,         -- how high the water stands, and how deep it is in the middle
    hills = 0.8,                    -- 0 = flat, 1 = hills and plateaus, 3 = wild
    woods = 0.5,                    -- 0 = all grass, 1 = all wood
    rivers = { { width = 50, points = { { -3200, 500 }, { 0, 500 }, { 3200, 300 } } } },
    lakes = { { 0, 500, 420 } },
    mountains = { { height = 130, radius = 650, points = { { -1700, 1950 }, { -1050, 2200 } } } },
},
```

- **River**: points on its way. Begin and end it outside the world, and it runs from edge to edge. A small one ends in a large one when its last point lies in it.
- **Lake**: middle and size. Two or three that overlap make one lake with bays.
- **Mountain**: one point is one top, more points are a ridge.
- **An island in the sea**: give `outline`, a line all round. What is outside it is sea.
- The ground under every town is made level for you.
- Another `world_seed` gives other hills and woods, with your rivers, lakes and mountains in the same places.

Every field, with what it may be, is in the Day8 documentation under *The world stage*, *Land in numbers*.

## 5. Towns

```lua
towns = {
    { name = 'Lakewood', x = -300, z = -900, radius = 400, kind = 'city' },
},
```

| kind | How large | radius |
|---|---|---|
| `citybig` | 24 to 32 squares of 150 m: a real city with tall buildings | 830 |
| `city` | 11 to 16 | 400 |
| `town` | 6 to 9 | 260 |
| `countrytown`, `forest_countrytown` | 4 to 6: a village | 260 |

![Millbrook, a town, from the air](images/example-town.jpg)

- Keep a town 300 m from water, and two towns at least the sum of their radius apart.
- Set `towns = { count = { ... } }` at the bottom of the file to as many of each kind as you drew.
- Which building stands where follows from the place: farms in the fields, petrol stations along the highway, offices in the middle of a city. No building comes twice before all others were used.
- Every town and village gets a trader near a way in, a city gets two. How many is a setting: `traders` in `shared/streets.lua`.

## 6. Roads

```lua
roads = {
    { kind = 'highway', points = { { -300, -900 }, { 700, -1050 }, { 1700, -850 } } },
},
```

| kind | What it is |
|---|---|
| `highway` | two lanes each way, a median, guard rails, signs |
| `provincial` | two lanes and a cycle path beside them |
| `village` | one lane, cycle lanes and a pavement on both sides |

- Let a road begin and end in the middle of a town: it goes in at the edge, at the street that suits it best. It may run through towns on its way.
- Give a point every 500 to 1000 m. The core makes one flowing line through them; a highway needs wide bends.
- Bridges come by themselves where a road crosses water. Cross a river straight, not along its length.
- **An exit of a highway**: `crossings = { { x = , z = , near = 'round', far = 'lights' } }`, with a place on the highway. `near` is the side a road comes from: let that road end 244 m beside the highway. `'round'` is a roundabout, `'lights'` a crossing with traffic lights. `resources/d8-world/presets/greatlake.lua` has four of them.

## 7. The railway

```lua
rails = { { closed = true, points = { { -300, -1500 }, { 700, -1500 }, { 1150, -900 } } } },     -- and so on, back to the first
stations = { { name = 'Lakewood', x = -300, z = -1500 } },
```

- `closed = true` makes a ring. A line without it that begins and ends on the ring joins it.
- Pass a town 150 m outside its `radius` or more, or the town has to move.
- Bridges, tunnels, level crossings with barriers, signals and overhead lines come by themselves.

## 8. Again and again

A world that exists is never changed, and the game knows a world by its seed and its size. So to see what you changed, make a new one. There are two ways:

- Give another `world_seed`. That is the quickest, but the hills and woods between your lakes and towns are other ones too.
- Keep the seed, stop the server, and throw away two folders: that of the world in `GeneratedWorlds`, and that of its save game in `Saves`. The log says where they are; mostly in `~/.local/share/7DaysToDie` on Linux and in `%APPDATA%\7DaysToDie` on Windows.

Do it before players build on the map: what they built goes with it.

Change one thing at a time, and look at the pictures.

## 9. Share it

Zip the folder `my-map`: that is your map. Whoever puts it in `resources`, writes `ensure my-map` (or chooses it in the launcher) and uses the same `world_seed` and `world_size`, with the same versions of the game, Day8, `d8-world` and `d8-rails`, gets the very same world.

- `size` in the map says which `world_size` it is drawn for. A server with another size says so in its log.
- Players download nothing extra for it: the server makes the world and hands it out, as with every world.
- A server can have more than one map resource. `Preset = 'my-map'` in the `config.lua` of `d8-world` then says which one is made; without that it is the first one that is started, and the log says so in one line.
- Does your map use pictures of its own for the land (`height`, `water`, `trees` in `drawing`)? Put them in your resource and write their place in it: `height = 'land/height.png'`.

## When something is wrong

| You see | What it is |
|---|---|
| `my-map: world_map: @my-map/map.lua:23: ...` in the log | a mistake in the file, in that line or the one before it. Often a comma or a `}` that is missing. The server makes its usual world instead: repair the file and make the world again |
| `land: rivers, number 1: width must be from 12 to 2000` | a number that cannot be; the text says which one and what it may be |
| a town stands somewhere else | it was too near to water, a railway or another town. The log says how far it lies from the place you asked |
| a road stops before a town | give it a last point in the middle of the town |
| the map is another one than you wanted | the world was already there, or the line `ensure my-map` is missing (in the launcher: the card of your map is off, or another map is on) |
| `my-map: world_map 'map.lua': there is no such file` | the file has another name or lies in another folder than `resource.lua` says |
| `the map 'my-map' is for a world of 6144 m and this one is 8192 m: the game makes its own world` | set that `world_size` in `day8.cfg` (in the launcher: choose that size) and make the world again |
| `this world is not finished: making it was cut off` | your computer needed more time for a step than it may take. Put `day8_worldStepSeconds  600` in `day8.cfg` and make the world again |
| `no railway: this map has one, and for that the resource d8-rails is needed` | `d8-rails.World.Enabled  true` is missing in `day8.cfg`, or `ensure d8-rails` is missing or stands below `ensure d8-world`. You want no railway? Then leave `rails` and `stations` out of your map |
