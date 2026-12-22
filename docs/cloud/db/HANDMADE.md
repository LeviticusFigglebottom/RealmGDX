# Six whole dungeons laid out by hand (INBOX_DB 2026-12-22 12:35 and 12:45 ET)

The planner fills most mouths of a region. Six dungeons are laid out by hand, room by room, on the same system: one
document each in `data/themes/fantasy/dungeons/handmade/<id>.json`, turned into the planner's own plan format. Building,
lints, puzzle solver, furnishing, secrets, loot, judge, bosses, save and lights read them like any other plan. There is no
second engine.

| id | name | kind | size | tier | levels | rooms | boss | relic |
|---|---|---|---|---|---|---|---|---|
| `borrowed_supper` | The Borrowed Supper | fey_hollow | den | 1 | 1 | 6 | thorn_queen | The Lender's Spoon |
| `widows_light` | The Widow's Light | smugglers_cove | hold | 2 | 2 | 14 | smuggler_queen | The Widow's Lens |
| `house_that_counts` | The House That Counts Its Dead | crypt | hold | 2 | 2 | 14 | house_founder | The Founder's Signet |
| `last_shift` | Last Shift at Karrow Deep | delve_hold | delve | 3 | 3 | 22 | forge_thrall | The Shift-Whistle of Karrow |
| `tower_downward` | The Tower Built Downward | spire | delve | 4 | 4 | 29 | bone_lich | The Unread Page |
| `drowned_choir` | The Drowned Choir | sunken_temple | deep delve | 5 | 5 | 37 | bog_hag | The Cantor's Bell |

## How it works

- `game/world/dungeons/site/site_preset.gd` (`SitePreset`): `plan(record, ...)` reads the document named by the record's
  `preset` and returns the plan. `SiteDungeonPlanner.plan` asks it first, in one branch; a record without a preset, or
  with one the theme lacks, is planned as before (same digest, test P5b). Pure, typed, safe on a worker (test P5a).
- The author fixes: rooms (place, half size, floor, ceiling, shape, role, purpose, own label), ways (sides, offsets,
  corners, width), locks, keys and levers, hidden doors, puzzles down to their layout and answer, set pieces, views, packs,
  the boss, traps, rewards, notes, clues and every word. The seed of the site only draws the dressing.
- Three things are new in a level, and every reader treats them as data:
  - `views`: an opening one room is seen through from another. `well`: a shaft in the floor with a kerb and a grate;
    a way that crosses it lower down goes over on a plank deck. `window`: a barred hole through the rock with a sill.
    Built by `SiteDungeonBuilder._view`.
  - `entries`: rooms a stair sets you down in beside the level's own entry. Level 0 holds both the beginning and the end;
    the levels between are the way round. The walk lint and the clue check start from them as well.
  - `name` on a room: the author's name for it, used by documents, tests and the drawings below.
- In these dungeons a lever or key held by a puzzle is given by solving it. Taking the lever without the puzzle is refused
  ("It will not move. The mechanism in this room holds it."). Forcing, skill, magic and the priced skip still work.
- Relics are `uniques` rows of `loot.json` with `laid_in: <id>`. The boss hoard of that dungeon gives it first; no
  generated dungeon can roll it. It goes through `SiteLootGrant` and the ItemLedger like every find.

### How one is written
Write the document, add its id to `handmade/index.json`, then
`godot --headless --path game --script res://world/dungeons/tools/preset_check.gd -- --ids=<id> --draw`. It draws each level
and names every fault. `--lint` leaves out the voxels, `--seeds=7:taiga,55:deepwood` proves other dressings.
Coordinates are voxels, 16 to the metre: x to the east, z to the south, floors at multiples of 4.

## Where they stand and who speaks of them

`SitePreset.choose` runs over the region's entrances in slot order (`SiteDungeonRoster.from_region_plan`). A preset fits an
entrance by the entrance's POI, the depth the world gave the site and what the nearest settlement's own reasons are
(`near_reasons`). A draw on the site's own seed decides: 45 to 50 in a hundred, 35 more where the settlement's reason is the
story's. It stands at the first entrance that takes it and never twice. A choice never depends on a later site, so slots and
earlier dungeons stay put. The region plan is not touched: its digest is the same (test P6a). Generated dungeons fill the rest.

| id | entrances | site depth |
|---|---|---|
| `borrowed_supper` | cave mouth, sinkhole, fairy ring, giant tree, witch hut, mushroom hollow | 1-2 |
| `widows_light` | smugglers' cove, wreckers' light, sinkhole, cave mouth, waterfall grotto, drowned village | 1-3 |
| `house_that_counts` | haunted manor, crypt, mausoleum row, ossuary, buried city | 1-3 |
| `last_shift` | abandoned mine, tor, hillfort, cliff dwellings, obsidian quarry | 2 and deeper |
| `tower_downward` | ruined tower, necromancer tower, resonance spire | 2 and deeper |
| `drowned_choir` | sunken temple, overgrown ziggurat, drowned village, oracle cave, sinkhole, buried city | 3 and deeper |

The preset brings its own tier. A region only draws depths 1 to 3, so the tier 4 and 5 dungeons stand at its deepest
mouths. The town and the mouth say how dangerous that is, as they do for any place (`DelveDanger`).

The people of the nearest settlement speak of it: `DelveLive.seed_rumours` gives the author's three lines and the usual
reading of size and danger. Until this player has heard of it, taken its errand or stood in it, it is on no list, not in the
atlas count, and no chart points at it (`SitePreset.known`). What he has heard is saved with his charts.

@@PLACES@@

## The six

@@SIX@@

## Proof

`test_site_presets` (in `tools/ci/run_godot_headless_ci.ps1`):

| check | what |
|---|---|
| P0 | six documents, the sizes asked for, six kinds |
| P1 | plan lint, judge, way sizes (main 48-72 x 48, side 36 x 40, one crawl a level at most), a loop for every pack, solver, fair clues, the boss meant, the relic in the hoard, every room furnished, words; four seeds and biomes |
| P2 | every level builds; walk lint; `DungeonSpace.check` after dressing (disc 64, +3 a foe past the third, boss 96, 44 clear); the boss's place seen by an eye standing in the first room |
| P3 | played from the mouth to the boss and out with every door shut until opened, puzzles by their own moves, no secret needed; then every secret; save and load; one door from the boss to the way in |
| P4 | no two alike in plan (nearest pair 0.13, limit 0.35) |
| P5 | same record, same plan, on workers too; other records untouched |
| P6 | at most one of each a world, only where it fits, deterministic, prefix-stable, region digest unmoved |
| P7 | on no list before it is spoken of, spoken of, saved, relic hooks, own words |
| F1-F12 | a planted fault for each, all caught |

`test_foes_come` and `DungeonPaths` (the PC's `claude/fix-foes-come`) are **outstanding**: not merged here on purpose. The
loops for every pack are checked in the plan (P1), not yet with that branch's paths.

## The bots

Proof bots (`run_preset_bots.gd`: steady and expert, the four delve settings, seed 11). "Minutes" is the bot's play clock;
it does not look about, so a first visit by a person takes longer.

@@BOTS@@

## Photo list for the PC

@@PHOTOS@@

## What differs from the ideas

@@DIFF@@
