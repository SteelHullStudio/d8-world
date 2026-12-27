# d8-world

What kind of world a Day8 server makes. `heartland`, the one a new server starts with: green land with mountains, lakes and rivers, and wasteland all round whose outer half is deadly. `green-island`: one green island in the sea with smaller ones around it. `greatlake`: our own drawn map of 12 km, with a capital, towns, highways and a railway. `example`: a small drawn map to make your own from.
It works once, when the server makes its world. A world that exists is never touched.

- `resources/d8-world`: the resource. Its settings are in `config.lua`, made from `config.default.lua` on the first start.
- `docs/MAKE_A_MAP.md`: make a map of your own, step by step. A map is one Lua file in a small resource of its own, to share with others.
- `SETTINGS.md`: every option, and how to give them in one line of `day8.cfg`.

Not released yet: it needs a Day8Core with the world steps (branch `werk/world-stage`). Open source (MIT).
