# Proof bots: three players through every kind and size (cloud DB, item 6)

Branch `claude/cloud-db-bots`. Code in `game/world/dungeons/db/` (`delve_bot.gd`, `delve_bot_run.gd`,
`delve_bot_bands.gd`, `bot_world.gd`), numbers in `data/dungeons/db/bots.json`, the CI test
`game/world/dungeons/db/tests/test_db_bots.gd`, the full run `game/world/dungeons/db/tools/run_db_bots.gd`.

## What a bot is

A bot is a player who never touches the game's state except as a player can. For each sample the planner makes the
plan the region would (`SiteDungeonRecord` -> `SiteDungeonPlanner.plan` with the journey's `dungeon.*` knobs), the
plan stands in a dungeon slot as the valley stands it (`ValleySiteDungeons.mount`: the built level, its walk lint,
its occupants, its `DungeonBestiary`), and the bot plays it from the mouth:

- **Walking**: only over the stand cells `SiteDungeonWalk.lint` floods, with every blocker still shut kept shut
  (`SiteDungeonPlay.closed_blockers`), flooded again from his feet after each door he opens. Paths run over a grid of
  those cells (4 x 4 voxels a node, floors joined only where a step or a stair joins them). The dwellers are ticked
  as he walks (every 0.6 m): they hear him and come.
- **Using things**: `ValleySiteDungeons.use_point` (keys, locks, levers, valves, seals, secret walls, one-way doors,
  chests, plates) and `use_s_point` (clues, lore, puzzles: look, then the moves of the puzzle, `force` or `skip`),
  whose effects go over the CommandBus (`site_dungeon_progress`); stairs, drops, shafts and lifts by
  `ValleySiteDungeons.take_link`. A plate he did not see springs as `LivingValley.site_dungeon_trap_tick` springs it.
- **Fighting**: a `RigActor` hero (the journey's own: his quick cells and what he wears, from the one `ItemLedger`,
  so his armour turns blows as `ValleyGear` has it; bots.json `weapon` only when his hand holds no melee weapon)
  against the level's `DungeonBestiary`. His swings are `DungeonFight.perform_swing` (the valley's swing: reach, arc,
  profiles, walls, riposte), their blows land through `RigActor.receive_hit` (block, parry window, dodge i-frames).
  He sees a tell only as the HUD shows it (`get_lock_on_candidates` + `DungeonBestiary.telegraph_shown`).
- **Healing**: the kit in bots.json (two draughts, three rolls of bandages), each healing what `items.json` says,
  as `ValleyGear._body_uses` applies it; with a delve setting in the data, its supplies are found on each level
  (`delve_settings.json` `supplies`, the rule of `DelveLive.on_level`).
- **Falling**: down is a death in the table; he wakes outside the mouth (the delve setting's `found_by_passerby`
  hours when there is one) and goes in again; the place keeps what was done. More than `max_returns` (3) deaths and
  retreats together and he gives up.
- **Clock**: a sim clock (0.05 s fight steps, walking at 2.6 m/s, using a thing 2 s, searching 8 s, reading 6 s, a
  puzzle move 3 s). "Minutes" in the tables are minutes of play in the dungeon, not counting the night outside after
  a fall. Deterministic by seed: each skill plays in its own dungeon slot, the same every time (BT5).

## The three skills (bots.json `skills`)

| | novice | steady | expert |
|---|---|---|---|
| reads a tell | 35% | 70% | 92% |
| answers it | block late, dodge sometimes, never parries | block, parry 30%, dodge 20% | parry 70% (riposte), block, dodge 15% |
| next room | at random (nearer likelier), 20% wanders back to a room seen | the nearest not seen | the main way first (the mission's spine), nearest otherwise |
| dead ends | walks into them | looks in from the door half the time | looks in from the door 90% |
| drinks / binds | drinks at 20%, never binds | drinks at 33%, binds below 70% after a fight | drinks at 40%, binds below 80% |
| catches breath before a known fight | no | yes | yes |
| goes back up | never (fights to the fall) | at 12% with nothing left to drink | at 20% with nothing left |
| clues | reads 30% | reads 80% | reads all |
| puzzles | forces, else skips | solves (shortest logic way <= 6 moves, clues seen), else forces, else skips | solves by its logic, else forces, else skips |
| walls with a tell / plates | searches 10% / sees 20% | 50% / 60% | 90% / 90% |
| chests | opens 80% | all | all |
| weapon | the journey's own | 60%: from the arsenal by the dwellers' weakness (the mouth's signs, the town's talk) | always by their weakness |

Every skill plays the journey's own hero (slot 0 of a booted New Journey session: his quick cells and worn armour from
the `ItemLedger`). For a deeper place he is a hero fit for it (bots.json `fit`: Vigor 50 at tier 1, 65 from tier 3,
80 from tier 5, by the vitals rule max health 100 x (0.7 + 0.006 x Vigor); one and two more draughts and bandages).
The weapon choice reads the species' `weak` / `resist` tables (MonsterData) over the plan's packs and takes the
`arsenal` weapon whose damage type (DungeonBestiary._dtype_of) they fear most, when it beats what he holds.

## What is measured (per kind x size x skill)

Time (minutes of play), deaths, times he went back up, supplies used and found, dead ends walked into and the
longest dead end of the plan (a room with one way in and nothing in it, with the empty rooms in a row that lead only
to it), rooms entered again over rooms seen, the most empty rooms entered one after another, puzzles solved, forced and
skipped, boss reached and slain, loot (chests and puzzle rewards from the save; kills that rolled a hoard), blows
taken, blocked and parried, blows that landed with no tell on screen, hp lost to no blow (venom, a spit, a drop).

Faults (bots.json `faults`): **unfair** = a death by a blow with no tell; a steady bot that cannot clear it
(unwinnable for most players); nothing left to do and not cleared (stuck). **dull** = a dead end of more than 2
empty rooms; more than 3 empty rooms in a row; a steady bot entering rooms again more than 1.5 times the rooms seen.

## How to run

- CI (registered in `tools/ci/run_godot_headless_ci.ps1`, `test_db_bots`, about 8 minutes):
  `godot --headless --path game --script res://world/dungeons/db/tests/test_db_bots.gd`. It plays bots.json
  `sample.ci` (the first four kinds at the `den` and `hold` sizes that exist, every skill) and checks the bands.
- Full: `godot --headless --path game --script res://world/dungeons/db/tools/run_db_bots.gd -- --mode=full
  --out=rows.jsonl --md=../docs/cloud/db/BOTS.md [--setting=<delve setting>] [--kinds=..] [--sizes=..]`
  (one process, about two and a half hours for 13 kinds x 3 sizes x 3 skills); `--from=rows.jsonl` renders a run
  already made.
- Coverage comes from data: kinds from the theme's `kinds.json`, sizes from `site_rules.json` `size_bands` (a record
  asks for its band, `SiteSize.band_of`), else bots.json `sizes_fallback` (hold = tiers 1-2, delve 3-4, deep delve
  5-6); delve settings from `data/dungeons/db/delve_settings.json` and the `dungeon.delve_setting` knob when they
  exist (`--setting=`). The twelve new kinds, the den and the settings of the other DB parts are picked up with no
  code change once merged (BT1 plants a kind and a den band to prove it).

## The bands (CI pass/fail, `DelveBotBands`, each with a planted fault in BT2)

| band | rule | planted fault |
|---|---|---|
| B1 | steady clears every tier-1 sample | a steady tier-1 row that gave up |
| B2 | an expert dies at most once in a run | an expert row with 2 deaths |
| B3 | experts die at most twice over the sample | three expert rows with a death each |
| B4 | no death by a blow with no tell | a row with an untold death |
| B5 | no dead end longer than 3 empty rooms | a row with a 4-room dead end |
| B6 | no more than 4 empty rooms in a row | a row with 5 |
| B7 | a steady bot enters rooms again at most 2.5 times the rooms seen | 13 re-entries for 5 rooms |
| B8 | no run stuck (nothing to do, not cleared) | a stuck row |
| B9 | a steady clear takes at most 2.5 x the size band's longest minutes | 76 minutes in a 10-30 minute hold |

## Results

<!-- bots:results -->
(filled by the full run)
<!-- /bots:results -->
