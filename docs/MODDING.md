# Data packs: a guide for modders

A data pack changes the game's design data: creatures, materials, recipes, quests, dialogue, biomes, cultures,
interface skins. It is a folder of JSON files. It cannot contain or run code. The full rules, and the reasons
for them, are in `docs/prod/packs/DESIGN.md`; this page is what you need to make one.

## 1. Layout

```
my_pack/
  pack.json                     the manifest (required)
  data/                         mirrors the game's data/ folder
    ai/wildlife.json
    themes/fantasy/combat/wounds.json
  README.md, preview.png        allowed, never read
```

Put the folder in the game's `mods` folder and list its id in `mods/enabled.json`:

```json
{ "format": "realm-pack-enabled/1", "enabled": ["my_pack"] }
```

**Where the `mods` folder lies on your disk.** It is made the first time you press **Open the mods folder** on the game's
**Mods** page (Title, **Mods**); that page also shows its path.

| System | Folder |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Realm\mods` (paste it into the address bar of a file window) |
| Linux | `~/.local/share/godot/app_userdata/Realm/mods` (under `$XDG_DATA_HOME` when that is set) |

The environment variable `REALM_MODS_DIR` names another folder instead. The files in this guide call it `user://mods/`.

A pack that is not listed does nothing. `REALM_NO_MODS=1` turns every pack off. Packs are read when the game
starts; restart after changing them.

Players turn packs on and off in the game: Title, **Mods** (the Mod Manager) lists every pack in the mods folder,
valid or not with its reason, and the clashes between packs; turning one on writes `enabled.json` for you. Only the
host can change the list. The change takes effect at the next start.

When a pack that is turned on could not be used, or not all of it, the title says so in one line and the Mods page gives
the reason. The rest of the game, and the rest of the pack, go on without it.

Two worked examples: `tools/mod_lint/examples/example_pack/` shows every merge case on small registries, and
`tools/mod_lint/examples/heathland_kit/` adds a land, a people, a building, a kind of beast, errands, an item, a spell, a
world to begin in, a story and a kind of dungeon (section 8). To see one made, met and taken out again, start with the next page.

## From a copy to a world and back, start to finish

You need the game, a text editor, and Python 3 for the checker. Nothing is compiled.

1. **Copy.** Copy `tools/mod_lint/examples/heathland_kit/` into the `mods` folder (the table above) and give the folder a name
   of your own: lower-case letters, digits and `_`, for example `my_heath`.
2. **Rename.** In `pack.json` set `id` to the folder's name (they must be equal) and `name` to what players shall read.
   Do not turn on the kit and your copy together: both bring the same rows, and the later one would win over the other.
   When you give a thing an id of your own, change it everywhere it stands. For the beast that is `smoulderback` in
   `monsters/species.json`, `creatures/smoulderback.json` (the file name and the `id` in it), `combat/encounter_tuning.json`,
   `monsters[]` of `biomes/ember_heath.json` and the theme's `monsters/species.json`.
3. **Check.** `python3 tools/mod_lint/mod_lint.py path/to/mods/my_heath --strict`. It must end with `0 errors, 0 warnings`.
   A name you missed is told by file and row, with a list of the names there are.
4. **Turn it on.** Title, **Mods**, **Turn on** beside your pack, **Keep these for next start**. Close the game and start it again.
5. **Begin a new world.** New Journey, and among the realms the pack's own card, **The Burnt Moors**. That realm asks for the
   pack's land and people (8.7), so you need not touch a rule. A journey already under way gets the errands and
   the story, but no new land: a country is laid when its journey begins.
6. **Meet it.** With the kit as it is and **World seed** 3:

   | What | Where |
   |---|---|
   | the errands | Belorgard's notice board, by the market: "Take on: ..." |
   | the land | some 300 m south of the town, past the rim of the valley: heather, gorse, peat. The screen names the stretch, *Gorsefold* |
   | the beast | there, at about (-39, 324): two of them in one bed, black, with coals in the crest. They sleep or root about until they see you, and run when they are badly hurt |
   | the kind of dungeon | *The Black Cutting of Quenuven*, "an old peat cutting", at about (-409, -620), north-west, beyond the town of Quenuven |
   | the people | the country's three towns, Varunmar, Quenuven and Fenilven, are the Heathkin's |

   The numbers are metres east and south of the middle of the first town. Another seed lays another country, with its own heaths,
   beds and mouths.
7. **Save**, and leave the game.
8. **Take it out.** Title, **Mods**, **Turn off**, **Keep these for next start**, start again (or take the folder away: that is the same).
   **Continue** opens the journey and says:

   > The mod "Heathland kit" is off. Gone with it: its beasts, deep places, errands, stories, spells, finds. This journey goes on
   > without them.

   Nothing is broken and nothing is lost that was not the mod's. The beasts, the beds and the peat cuttings are gone; where a
   cutting was, that place is one of the game's own kinds. The heath is there as ground, in the looks of the land it is most like.
   The towns and their people stay. An errand you had taken stays in the journal and says that it waits for the mod. What you were
   given stays in your pack. You can go on, save, and open that save again. A new journey knows nothing of the mod.
9. **Put it back**, and the same save has it all again: the errand has its own words and can be handed in.

All of this is walked by `game/tests/modkit/test_pack_whole_e2e.gd`, each part in a new start of the game.

## 2. The manifest, `pack.json`

```json
{
  "format": "realm-pack/1",
  "id": "my_pack",
  "name": "My pack",
  "version": "1.0.0",
  "priority": 100,
  "themes": ["fantasy"],
  "remove_files": ["biomes/fen.json"]
}
```

| Key | Required | Meaning |
|---|---|---|
| `format` | yes | `"realm-pack/1"` |
| `id` | yes | 3 to 32 characters: lower-case letters, digits, `_`, starting with a letter. Must equal the folder name exactly. |
| `name` | yes | Shown to the player. 1 to 80 characters. |
| `version` | yes | `1.0.0` form. |
| `priority` | no | 0 to 1000, default 100. Higher loads later and wins. |
| `themes` | no | Theme ids the pack is for. Under any other theme it is skipped. |
| `remove_files` | no | Files under `data/` to delete, e.g. `"biomes/fen.json"`. |
| `description`, `authors`, `homepage`, `license` | no | Free text. |

## 3. Add, override, remove

A file in your pack at `data/<path>` is merged onto the game's file at the same path. You write only what you
change.

**Add a row.** Rows are found by their id (`id` in most files; `name`, `key`, `tag` or `poi` in a few). A row
with a new id is added at the end:

```json
{ "animals": [ { "id": "hare", "spook_dist": 9 } ] }
```

**Override part of a row.** Give the id and the fields you change. The rest of the row stays:

```json
{ "animals": [ { "id": "deer", "spook_dist": 16 } ] }
```

**Replace a row whole.** Add `"$pack": "replace"`:

```json
{ "group_types": [ { "id": "traveller", "$pack": "replace", "size": [1, 2], "pace": "walk" } ] }
```

**Remove a row.** Add `"$pack": "remove"`:

```json
{ "animals": [ { "id": "crow", "$pack": "remove" } ] }
```

Where the rows are an object keyed by id instead of a list, the key is the id:
`"classes": { "drove": { ... }, "lane": { "$pack": "remove" } }`.

**Change a setting.** Plain numbers and text are replaced: `{ "wary_at_flee_mult": 1.8 }`. A list whose rows
have no ids is replaced whole.

**Add a file.** A file the game does not have is added as it is (a new biome, culture or skin). One-file-per-id
folders (`biomes/`, `cultures/`, a theme's `cultures/`) need the file name to equal the id inside.

**Replace a file whole.** Put `"$pack": "replace"` at the top of the file. **Remove a file** with
`remove_files` in the manifest.

Removing a row removes only that row. If something else in the game still names it, `mod_lint` tells you;
fix those rows in the same pack.

### Rows you cannot remove

Materials, quest kinds, situation kinds, clock ladders, predicate fields and building types are stored by
position in saves or in the game's built-in tables. You can add to them and change them, but not remove or
reorder them. The report says so when you try.

### New data looks like the game's data

A row you add or change must look like the rows beside it: where they have a number you give a number, where
they have a list of text you give a list of text, at every depth. The same holds for a new file (compared with
the game's other files of that kind), for a file or a value you replace whole (compared with what it replaces),
and for a new theme's document (compared with the default theme's copy). A key the game's rows do not have is
yours to use. The report names the place:

```
pack:my_pack  ai/wildlife.json animals  hare: 'flee_m.sneak' is text; the rows already there have number
```

The rule knows nothing about what a key means, so it does not care what kind of model, sound or text a row
describes; it only stops a value of one kind from standing where the game reads another.

### A theme's documents

A theme's words live in `data/themes/<theme>/<area>/<file>.json`. A pack patches them like any other file, and
can ship documents for a theme of its own (`"themes": ["my_theme"]` in the manifest keeps the pack off under
other themes). The game looks for each document in the active theme first and takes the default theme's copy
when the active theme has none, file by file, so a theme can start with one file.

## 4. Load order

```
1  the game's own data
2  the active theme's overrides
3  packs, lowest priority first; equal priorities in id order
```

A later layer wins. The order never depends on the order of `enabled.json` or of the folders on disk. When
two packs change the same row, the later one wins field by field, and the report lists it under
"Conflicts between packs".

**When another pack removed the row you change.** The row is gone by the time your pack loads, so what you wrote
for it arrives as a new row: it goes to the end of the list, it must hold everything a new row must hold, and
the report lists it under "Conflicts between packs" (`pack:yours wins over pack:theirs (add)`). If you wrote only
the fields you wanted to change, you get a warning naming the fields every other row has and yours lacks, or a
refusal where the game requires them. Write the whole row if your pack must work beside one that removes it.
Removing and adding the same id inside one pack is allowed and moves the row to the end; use
`"$pack": "replace"` to keep its place.

**Ids are case-sensitive.** `Deer` beside the game's `deer` is a second row, never an override. It is almost
always a typing mistake, so the report warns about it.

**Animals.** `data/creatures/<id>.json` is one species per file; `bones`, `parts` and `legs` are lists merged by
`name`. A new file adds a species; a file with the id of one of the game's changes it.

## 5. What is refused

The whole pack is refused when:

- `pack.json` is missing or wrong, or the folder name is not the id;
- it holds a script, scene, resource, shader, archive or program (`.gd`, `.tscn`, `.tres`, `.res`,
  `.gdextension`, `.pck`, `.dll`, `.so`, `.exe`, `.py`, `.zip` and the like), anywhere;
- it holds a symbolic link, or a file name with characters other than letters, digits, `_`, `-`, `.`;
- it is too big: more than 1,024 data files, 16 MiB of data, or 4,096 files and folders in all;
- another enabled folder uses the same id (both are refused).

One file is rejected (the rest of the pack still loads) when:

- it is not valid UTF-8 JSON, is over 2 MiB, or nests deeper than 16 levels;
- its path is not lower case, or lies in a closed folder (`config/` but for `config/presets/`, `input/`, `l10n/`, `packs/`);
- any text in it holds a resource path (`res://`, `user://`, `uid://`, `file://`), an `[img` or `[font`
  tag, a `..` path step, or an absolute path such as `/home/...` or `C:\...`. The one exception is a font
  the game ships, written exactly as `res://fonts/<name>.ttf`.

One row is rejected (the rest of the file still loads) when it loses its id, lacks a key its registry
requires, tries to remove a row that cannot be removed, or names something that is not there: an errand for a good no
market sells, a reward hoard or spell nobody made, a hoard with an unknown item, a beast with a way of living, a lair or a loot item there is
not, a land that names an unknown beast, a piece of the second setting's work, a
place or an offer for a good that setting has not, an errand of a kind there is not, a people or a land listed without its
own file. The report says which name and lists what there is:

```
pack:my_pack  quests/errands.json errands  horn: there is no good 'unicorn' (goal.good); there are: grain, meat_fish, ...
```

What your own pack (or another that is turned on) brings counts as there.

## 6. Check your pack

```
python3 tools/mod_lint/mod_lint.py path/to/my_pack
python3 tools/mod_lint/mod_lint.py --mods-dir path/to/mods      every enabled pack, as the game loads them
```

It applies the same rules as the game, prints what your pack adds, overrides and removes and over whom,
lists conflicts with other packs, and runs the game's own data checks over the merged result. Exit code 0
means the game will load it. `--strict` also fails on warnings; `--emit-merged DIR` writes the merged data so
you can read exactly what the game will see.

It also warns of an errand that pays less than its goods cost at the base price and of a beast nobody would ever meet (no body,
or no land that names it), and tells you ("Good to know") which of your rows are met out in the country.

## 7. Scaffold a starter pack (M13 SDK)

```
python3 -I -B tools/mod_lint/scaffold_pack.py --id my_pack --name "My Pack" --kind all --out path/to/mods --enable
```

`--kind` accepts `wildlife`, `biome`, `theme`, `rules`, or `all`. The generated pack carries a valid `pack.json`,
starter JSON overrides conforming to `data/packs/registries.json`, and passes `mod_lint.py --strict` out of the box.

## 8. Add content, step by step

**Where a player meets each kind.** The game begins in one town and its valley, with a country round it: other towns, their
lands and peoples, the deep places out there. Every new journey has that country. A journey begun before there was one stays in
the valley, and so does the second setting's camp.

| Kind of row | Where it is met |
|---|---|
| a quest (8.4), an item (8.5), a spell (8.6) | in the first town |
| a preset (8.7) | New Journey |
| a story (8.8) | in the first town |
| a biome (8.1), a culture (8.2), a building of your own (8.3), a kind of dungeon (8.9), a kind of beast (8.11) | out in the country, in a journey begun with the pack on. A preset that asks for your land and people (8.7) makes sure of them |

`mod_lint` says this of every pack that has rows of the last line.

Every step is a JSON file in your pack's `data/` folder; no step needs code. The finished pack is
`tools/mod_lint/examples/heathland_kit/`; copy it and rename. Words a player reads go in the theme's files
(`data/themes/<theme>/...`); the core rows carry ids, tags and numbers. Run `mod_lint --strict` after each step.

### 8.1 A biome

1. `data/biomes/<id>.json`: a whole biome file; the file name is the id. Start from a game biome
   (`data/biomes/temperate_meadow.json`) and change `id`, `name`, `tagline`, `placement` (temperature, rainfall,
   height the biome likes: a land that likes 7 to 15 degrees lies nowhere in a warm realm, whatever its weight), `palette`
   (your own colour groups; a group with the same colours as another biome is reported) and `settlement` (walls, roofs, `economy`, `layout_bias`). `settlement.special_buildings` names only
   types the structure variation matrix maps; `[]` is fine.
2. `data/biomes/_index.json`: `{ "biomes": [ { "id": "<id>", "name": "...", "family": "temperate", "rollout": "v1",
   "overlay": false, "layer": "surface" } ] }` (a new row; rows of the index cannot be removed).

3. How the ground looks and what grows on it (each a map `{ "biomes": { "<id>": { ... } } }`; copy the row of the game's
   land most like yours): `data/themes/fantasy/lands/biome_looks.json` (the ground's colours, strata, water, air),
   `biome_flora.json` (trees, bushes, rocks) and `ground_plants.json` (grass, flowers, heather) in the same folder,
   `data/world/region_country.json` (how wooded, rocky, dry, rough). A table you leave out is filled from the first
   land in your `placement.adjacency.prefers` that has a row, and the log says so.
4. `data/world/region_names.json`, the same shape with a list of names: what the banner calls its stretches of country.
   Without a list the banner says the land's own `name`.

Where it shows: the biome registry, New Journey's **Biomes** rules (`biomes.enabled`, `biomes.weights`), and the
country round the arrival town. The world history (the Chronicle) knows your biome when the
realm is drawn by the second hand (`world.generator` = `v2`); the classic one plans its history on the game's own.

### 8.2 A culture

1. `data/cultures/<id>.json`: a whole culture (start from `hearthfolk.json`): `seeding`, `architecture`,
   `settlement.layout`, `holidays` (a `core: true` season holiday sets the opening's start day), `names`, `faith`, ...
2. `data/cultures/_index.json`: a row `{ "id": "<id>", "kind": "people", "playable_origin": true,
   "default_weight": 1.0, "top_biomes": ["<biome ids it lives in>"], ... }`.
3. `data/themes/fantasy/cultures/<id>.json`: its words (`culture` = the id, `display` {name, adjective, plural,
   homeland, language}, `names`, `holidays` text, ...).

Where it shows: the origin list of New Journey's settlement picker, the opening's holiday, and the world history, which
founds towns of your people:

- with `world.generator` = `v2` they are drawn like the game's peoples, by `seeding` (home biomes, tolerated and avoided
  families, `default_weight`), for one of the `culture.count` homelands. `culture.enabled` and `culture.weights` take
  your id; a preset of your pack (8.7) can set them, for example `"culture.weights": { "<id>": 8 }`;
- the classic generator knows no lands' likings, only `culture.count` seats (5): the peoples of the mods that are on
  take the last ones, in the order of their ids.

Their towns stand out in the country (section 8's table). There the families have the names of your `names`
rules, the clothes of `dress` and the houses of `architecture`. What your files leave out is filled in the plain way of
the game's first people, and the log says which people lacks what.

A journey keeps the peoples it was begun with. Turn your pack off and the journey still opens: the towns, their names
and their people stay, in plain clothes and houses, and the player is told which mod is off. Turning a pack on later
adds nobody to a journey that is under way. No number the game gives its own cultures ever moves.

### 8.3 A building

1. `data/structures/types/<group>.json`: a type row `{ "id": "<id>", "group": "rural", "role": "storage",
   "rollout": "M3", "model": "<existing type>", ... }`. `model` names a building type the game can raise
   (`barn`, `granary`, `cottage`, ...): yours is built as that model under its own id, role and tags.
2. `data/structures/_index.json`: a `registry` row with the same id, group, role, setting, rollout.
3. `data/themes/fantasy/structures/types.json`: `{ "types": { "<id>": { "name": "...", "blurb": "..." } } }`.
4. To have settlements build it: `data/world/settlement_rules.json`, a trade's `work` list
   (`{ "trades": [ { "id": "grain", "work": ["granary", "<id>"] } ] }`; a list of plain text is replaced whole,
   so repeat the game's entries).

### 8.4 A quest (an errand)

`data/quests/errands.json`: `{ "errands": [ { "id", "title", "offer", "objective", "done_line", "days",
"settlement" (optional valley hamlet key), "goal": { ... },
"reward": { "pay": n, "hoard": "<loot hoard id>", "spell": "<spell id>" } } ] }`. `id`, `title`, `objective`,
`goal` and `reward` are required. The errand is posted on the arrival town's notice board; the player takes it
into the journal, does it, and hands it in at the board for the reward. The goal is of one of four kinds, and of no other:

| `kind` | It needs | It is done when |
|---|---|---|
| `bring` (or no `kind`) | `good`, `count` | the goods are in the player's pack; the board takes them. Goods: `grain`, `meat_fish`, `timber`, `stone`, `iron`, `tools_weapons`, `cloth`, `luxury` |
| `word` | `to`: a townsman's key (`data/ai/belorgard_residents.json`, e.g. `orin_forge`); `say`: what they answer | the player has spoken to them since taking it |
| `look` | `place`: `wayshrine`, `standing_stones`, `waterfall_grotto` or `bandit_camp`, the places that stand in every valley | the player has found the place, now or before |
| `clear` | `den`: `deepwood_wolf_den` or `alder_boar_wallow` (`data/surfacing/wild_nests.json`) | the den is empty, whoever emptied it |

Any other kind, a kind that lacks what it needs, or a townsman, place or den that is not there is refused, by `mod_lint`
and by the game. Killing a named person, or carrying a thing to someone, is not a goal: nothing in the game would see it done.
The board's card shows five notices, so do not post more than a few at once.

A row with a `giver` (a resident's key) is asked by that person in talk instead, with two `ways` to end it and what comes
of each days later; the game's own ten in that file show the shape (`goal` and `reward` stay, empty).

**Let it pay.** The player buys the goods. At the base price one load costs: grain 12, meat_fish 16, timber 12, stone 16,
iron 28, tools_weapons 48, cloth 24, luxury 80; a market that is short of them asks several times that (two timber were
seen at 95). `mod_lint` warns when `reward.pay` is below the base price of the goods. The kit's errand asks two timber
and pays 120.

### 8.5 An item

1. `data/monsters/loot.json`: `{ "items": { "<id>": { "tags": [...], "value": 3.0, "uses": [...], "doc": "...",
   "stack": 1, "unique": true } }, "hoards": { "<hoard id>": { "rolls": [1, 1], "table": [ { "item": "<id>",
   "weight": 1, "count": [1, 1] } ] } } }`. A `unique` item is a single item with its own history; otherwise it is a
   stack of goods.
2. `data/themes/fantasy/monsters/items.json`: `{ "items": { "<id>": { "name": "...", "desc": "..." } } }`.
3. Give it to players: name the hoard in an errand's `reward.hoard`.

### 8.6 A spell

1. `data/magic/spells.json`: a row (start from a game spell of the same form, e.g. `ember_dart`): `id`,
   `substance`, `school`, `form`, `rank`, `ops` (the matter operations the game already has: `paint`, `add_heat`,
   ...), `will_cost`, `legality_class`, `act_tag`.
2. `data/themes/fantasy/magic/spells.json`: `{ "spells": { "<id>": { "name": "...", "flavour": "...",
   "incantation": "..." } } }`.
3. Teach it: name it in an errand's `reward.spell`. A player who finished the errand finds it on the spell key's
   cycle, after the three spells every player has. The game's casting rules (will, rank, cell caps) apply.

### 8.7 A world to begin in (a preset)

`config/presets/<id>.json` in your pack stands on New Journey's page after the game's six. It is the one thing under
`config/` a pack may bring, and only as a new file: the game's own presets stay as they are.

```json
{"format": "realm-config-preset", "schema_version": 2, "id": "burnt_moors", "label": "The Burnt Moors",
 "inherits": "dark_age", "pitch": "One line under the name.", "overrides": {"world.climate": "warm"}}
```

`id` is the file's name. `inherits` names a preset of the game or of your pack; `overrides` lists only what differs, by
the rules in `data/config/schema.json`. A preset that cannot be read, names a rule that does not exist, or gives a value
that is not allowed is not offered, and the page says which and why. It may ask for what your pack brings, and a mod's own realm should:
`"biomes.weights": {"<land>": 6.0}` and `"culture.enabled": ["<people>"]`, both with `"world.generator": "v2"`, as the kit's does. A pack with `"themes"` offers it under those
settings only, and only when the default setting is one of them (the page is drawn before another is chosen).
`mod_lint` checks the file's shape; which rules exist and what they may be is checked by the game's page.
A journey begun in your preset does not need the pack to go on: its save keeps the preset whole. With the pack off the
journey opens by the rules it kept and says so; with the pack on it follows the pack, also when you have changed it since.

### 8.8 A story line

`data/stories/lines/<id>.json` in your pack is a story told by people of the town, like the game's seven great ones.
The kit's is `last_dry_peat.json`: four meetings, three endings and one for a death.

- `roles`: who is in it, each picked from the living world by a `rule` (`elder`, `labourer`, `merchant`, ...; the list is
  `PERSON_RULES` in `game/world/stories/story_cast.gd`), with a `fallback` figure when nobody fits.
- `stages`: each is one meeting: `at` (a place from `data/stories/stories.json` `anchors`), `who` (a role), `title`,
  `body`, `journal` (one line for the journal) and `choices`. A choice goes to a stage (`"next": "s3"`), to an ending
  (`"next": "end:warm"`) or stays (`"stay": true`); it may `set` something and another may `needs` it.
- `endings`: `title`, `text`, `later`, `effects`, and `after`: what one of them says a week later.
- `{old}` in a text is the name of the role `old`; `{home}` is the town. Never write he or she for a role: you do not
  know who the game will pick.

A pack's story needs at least two stages and one ending; the first stage must have a way to say no (`end:refused`), and
every stage must lead to an ending. A line with a mistake is left out whole and the game's log says what is wrong with it.
`lead.priority` decides when the town mentions it (lower is sooner); a player hears of it at the Flagon.
If the pack is switched off in the middle, the story sleeps: the journal says so, and it goes on when the pack is on again.

### 8.9 A kind of dungeon

A kind is a row under `kinds` in `data/themes/fantasy/dungeons/kinds.json` (start from the game kind it is most like and
keep the row's shape), and rows of the same id beside it:

| File (`data/themes/fantasy/dungeons/`) | Says |
|---|---|
| `kinds.json` | layout style, sizes, room purposes, who lives there, traps; `poi_kind` and `origin_kind`: which places become it, and how often |
| `site_text.json` | its name, its line, the words its names are made of |
| `moods.json` | light, fog, colours |
| `loot.json` (`boss_hoards`, `dwellers.by_kind`), `judge.json`, `after.json`, `puzzles.json` (`kind_weights`) | what is found, how it ends, who moves in after, which puzzles |
| `blueprints/<id>.json` | rooms of its own (optional; a purpose without one is dressed by the game's rules) |

The kit's is `peat_cutting`. Dungeons of a kind stand out in the country, some eighteen mouths in all, and `poi_kind` and
`origin_kind` say which of them become yours, and how often. Not every country has one: another seed, another deal of the places.

### 8.10 What stays closed, and what to do instead

- **The game's own menu words** (`l10n/`). They are read by two loaders as whole files, before any pack, and a language is
  checked against the English file key by key; a pack's half table would have to be merged, checked and offered as a
  language in Settings. Words of the world (goods, notices, talk, settlement and quest texts) are in
  `data/themes/<theme>/...` and are open.
- **The rules' defaults** (`config/schema.json`). The compiled world history reads that file itself and refuses one that
  does not match it. Other defaults for a new journey are a preset (8.7): a card of its own in New Journey, with any rule set.

### 8.11 A kind of beast

A beast is a row, a body and a place to live. The kit's is the smoulderback, a heath boar that lies in burning turf.

1. **What it is**: `data/monsters/species.json`, `{ "species": { "<id>": { "archetype", "tone", "family", "lairs", "loot",
   "weak", "resist", "habitat", "night_only" } } }`. `archetype` is its way of living: one of the game's 39
   (`data/monsters/archetypes.json`: `pack_hunter`, `great_beast`, ...) or one of your own, as the kit's `heath_smoulderer`.
   `family` is what New Journey's rule on monsters asks for (`beast`, `undead`, `spirit`, ...).
2. **How it lives and fights**: your own row in `data/monsters/archetypes.json` (copy the nearest one). `social` `solitary` keeps it alone;
   `stats` are its health, blow, armour and senses; `morale` below 60 makes it run when it is badly hurt; `attacks[]` gives reach,
   wind-up and weight of each blow; `behaviours` name rows of `behaviours.json` (`hunt_pack` circles).
   Then a row in `data/combat/encounter_tuning.json` at `encounters.barrow.species.<id>`: `hp`, `damage`, `windup_s`, `recover_s` (how long it
   stands open after a blow), `poise`, and `lunge_m`, from how far beyond its reach it rushes in. These win over the archetype's.
3. **Its body**: `data/creatures/<id>.json`; the file name is the species' id. The short way is `"extends"`: take one of the game's
   hundred bodies and write only what differs: `size`, `colors`, `coats`, single `parts` by name (another `mat`, `"drop": true`),
   `stature` (height, radius and length in metres: what a blow must reach), `voice`. The kit's is the great boar, smaller, peat-black, with
   glowing bristles. A body of your own needs bones, legs, parts and twelve clips (`docs/prod/creatures/README.md`). Without this file
   the game passes over the beast in silence; `mod_lint` warns.
4. **Where it sleeps**: a row in `data/monsters/lairs.json` (`class`, `terrain`, `hoard`); the hoard (`loot.json`, 8.5) is what is found on the dead.
5. **Where it lives**: `monsters[]` of a land's file: `{ "species": "<id>", "weight": 8, "family": "beast", "lair": "<lair>", "matter_hook": "...",
   "night_only": false }`. `weight` is against the other rows of that land. `"n": [1, 3]` says how many keep one lair; without it the
   size decides. For one of the game's lands write just that: `data/biomes/temperate_meadow.json` with only your row in `monsters` adds it to the rest.
6. **Its words**: `data/themes/fantasy/monsters/species.json` (`name`, `plural`, `collective`, `blurb`, `rumours`) and `lairs.json` (`name`).

The country is cut in cells of 176 m, and each may hold one lair, drawn from the rows of the land it lies in
(`data/monsters/wilds.json`); **monsters.pressure** in New Journey says how many cells do. None lies within 300 m of the first town, on a
road or beside another town. A lair that was emptied stays empty while the journey is being played; opened again, it may be lived in again.

Not to be had from data: a spell or fire that the beast throws in the open, a beast among the farm animals or the game a hunter
stalks, and an errand to kill one kind of beast (8.4's `clear` takes the two dens of the valley). Tell of it instead: the kit's errand
`word_of_the_fires` sends the player to the smith with word of the smoulderbacks.

## 9. Conflicts, refusals and load order in practice

- Two packs that change the same row: both load, the later one (higher `priority`, then id) wins field by field,
  `mod_lint` lists the pair under "Conflicts between packs", and the Mod Manager shows the clash. Give your pack a
  priority that says which one should win.
- `mod_lint` refuses (exit code not 0): a wrong `pack.json` (format, id, name, version), a folder name that is not
  the id, any script or program file, a row that loses its id or lacks a required key (for example an errand with
  no `reward`). An unknown manifest key is a warning, and `--strict` makes every warning fail.
- The game applies the same rules when it starts and skips what `mod_lint` refuses; nothing in a pack runs.
- The planted cases are tested in `tools/mod_lint/tests/test_heathland_kit.py`; the whole path, from the Mod Manager
  to the kinds in the world, in `game/tests/modkit/test_modkit_pack_e2e.gd`; the page at the top, in `test_pack_whole_e2e.gd`.
- A journey remembers the mods it was played with. Opened without one of them it says which mod is off, and what went with it, by kind.

## 10. Change a theme's small world (its camp, its days)

The second theme's start is a small world written in data alone, and a pack changes it row by row like any other
document. The worked example is `tools/mod_lint/examples/shore_traders`: no code, six files.

| You want | File (under `data/` in your pack) | Row |
|---|---|---|
| a building of your own shape | `themes/<theme>/structures/ops.json` | `ops.<id>.steps`: box, disc, ring, posts, line, light, cone, dome, gable, lean, arch, scatter, clear, flame, anchor. Coordinates are 1/16 m; `role` is a material of the theme's palette |
| the type that uses it | `themes/<theme>/theme.json` | `structures.types.<id>` (`lot_size`, `ops`, and `door` and `size` when it stands in the town plan) |
| a place in the world with somebody at it | `themes/<theme>/structures/world_sites.json` | `sites[]`: `offset` in metres from the anchor, `use` (exchange, work, gather, eat, sleep, look), `spot` where the keeper stands, `prompt`, `lines`, `says` |
| another building where one of the town's stands | `themes/<theme>/structures/town.json` | `sites[]` by `id`: `type`, `with` (its numbers), or `absent` |
| the person | `ai/belorgard_residents.json`, `ai/belorgard_places.json` | `residents[]` (key, `speaker`, home, hours) and the `zones` they stand in |
| a good told anew, a trade at the ring | `themes/<theme>/theme.json` `goods.items[]`, `themes/<theme>/economy/exchange.json` `offers[]` | by `id`; `when` shuts an offer until something is done |
| work with a choice | `themes/<theme>/quests/work.json` | `works[]`: `giver` (a site), `need`, and `ends[]`, each with what it takes, gives and marks (`flags`) |
| what a night or a place costs, a wrong and its price | `themes/<theme>/structures/world_sites.json` | `sleep.pay`, `free`, `owe`; `acts[]` (`take`: the first price the player can pay, `give`, `flags`, `unflags`) |
| when nobody trades | `themes/<theme>/economy/exchange.json` | `closed` (`when`, `text`) |
| what people say of it later | the same file | `mentions[]` (`when`, `text`, `own`, `bark`), `talk[]` (questions a person can be asked) |
| what people say of their own days | the same file | `chat[]` (`who`, `when`, `text`, `bark`): their work, the weather, the night, one another |
| what the clan has put by | the same file | `store` (`start`, `max`, `words`); ends and acts change it with `"store": n`; `{store}` in a text is the word for it |
| what each morning brings | the same file | `mornings[]` (`when`, `once`, `store`, `flags`, `line`): what is eaten, what the weather takes, who comes home |
| a thing put into his hands | an act, an end or a morning | `"gear": [["wpn.thrown.javelin", {"plain": true, "name": "throwing-spear"}]]`; `plain` is made without a forge |
| a place that is found | `themes/<theme>/structures/world_sites.json` | `sites[].found` {`m`, `line`, `flags`}: told once when he first comes that near; `found:<site>` is a flag |
| what a beast he brings down is worth | the same file | `quarry.kinds.<wolf or stag>`: `names`, `prompt`, `give`, `gear`, `minutes`, `flags`, `lines`, `all` (when the last has fallen); `quarry.back_days`. `felled:<kind>` is a flag |
| what follows a blow or a killing | `themes/<theme>/quests/work.json` | `wrongs.Assault`, `wrongs.Kill`: `flags`, `line` ({name}). `no_work` on a site: a condition while its keeper asks for nothing |
| what hangs in a low doorway | `themes/<theme>/structures/ops.json` | `door_hide` (a role) beside `door` of a cone or a dome; without it a player may push in and be caught |
| the sounds of a trade, the bell | `themes/<theme>/overrides/audio/people.json` | the game's `audio/people.json`, row by row |
| the camp's feasts and small days | `themes/<theme>/cultures/<culture>.json`, `_observances.json` | `holidays.<id>.name`; with `"layer": "over_default"` a theme names only what it changes |

`when` reads the player's own days: `{"has": [flags], "not": [flags], "any": [flags], "days": {flag: n}, "until": {flag: n},
"hours": {flag: n}, "weather": [..], "night": [..], "season": [..], "store": {"min": n, "max": n}, "carries": {good: n}}`.
`days` counts mornings since the flag was set, `hours` the hours. A line that says "yesterday", "all night" or "for a day"
must wait for them: people are talked to minutes after the deed too. `weather` is the sky now and `night` the worst of last
night (`clear`, `overcast`, `fog`, `rain`, `storm`, `snow`, `blizzard`, `heatwave`, `sandstorm`).

`text` and `bark` may be a list, and `own` gives one person their own words (`{"<resident key>": text}`): nobody says to the
player what he has already heard that day, so a line that many may say needs several texts, or most people keep silent. `not_who` names people who never say it (the
one it is about).
A repeated work (`"repeat": true`) should be bounded: `"every": 3` (mornings), or a `when` on the store.

Besides your own flags there are `arrived`, `taken:<work>`, `done:<work>`, `met:<site>`, `gathered:<good>`, `ate`, `slept`. A site, a
person, an offer, a line and a piece of work may all carry one, so what the player chose changes what stands.

How a player turns it on: put the pack's folder in the mods folder (`user://mods/<id>/`), then in the game
**Mods** on the title, **Turn on** beside the pack, **Keep these for next start**, and start the game again. The page
works by keyboard and pad (arrows and Enter). `"themes": ["<theme>"]` in `pack.json` keeps it out of every other setting.
Check it with `python3 -I tools/mod_lint/mod_lint.py <folder> --theme <theme> --strict`. The whole path is proved by
`game/themes/tests/test_camp_mod_e2e.gd`: turned on by keys, its shelter, its woman, her work, her offer, what is said.
