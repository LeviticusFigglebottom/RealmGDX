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

**Changed 2026-12-22, so older tables do not compare:** the bots now step the whole boss fight (they never had: no
phases, tells or room); their luck is drawn by place (every steady bot had drawn the same weapon choice); one who goes
back up by choice buys his starting kit again, as a player in town would (one who *falls* does not); and he gives up
after two trips a level (at least three), not after three whatever the size.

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

- CI (registered in `tools/ci/run_godot_headless_ci.ps1`, `test_db_bots`, about 7 minutes):
  `godot --headless --path game --script res://world/dungeons/db/tests/test_db_bots.gd`. It plays bots.json
  `sample.ci` (the first four kinds at the `den` and `hold` sizes that exist, every skill) and checks the bands.
- Full: `godot --headless --path game --script res://world/dungeons/db/tools/run_db_bots.gd -- --mode=full
  --out=rows.jsonl --md=../docs/cloud/db/BOTS.md [--setting=<delve setting>] [--kinds=..] [--sizes=..]`
  (one process a group of kinds; about four hours for 25 kinds x 4 sizes x 3 skills, most of it in deep delves);
  `--from=rows.jsonl` renders a run already made; `--replay=1 [--replay_skills=steady]` plays the rows again in new
  places and prints every field that differs (none: a run is the same run by seed, whatever was played before it).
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

## Run status (handoff)

The measured run on the merged lane (`claude/cloud-db-all` merged in, 25 kinds, den/hold/delve/deep_delve, setting
`wayfarer`) finished groups g1-g3 and 11 rows of g4 (191 runs: barrow, beast_nest, catacomb, cave, crypt,
cult_shrine, delve_hold, dragon_roost, fey_hollow, flooded_depth, haunted_manor, ice_cavern, insect_hive, lair,
lava_depth, and mine's first rows). Rows: `docs/cloud/db/bots_rows.jsonl`. Not run: the rest of g4 and g5 (mine,
oubliette, ruin_hideout, sewer, siege_tunnel, smugglers_cove, spire, sunken_temple, vault_library, warren) and the
three other delve settings. To resume (one Godot process at a time, from `game/`; about 75 minutes a group, 30 a
setting):

    godot --headless --path . --script res://world/dungeons/db/tools/run_db_bots.gd -- --mode=full       --kinds=mine,oubliette,ruin_hideout,sewer,siege_tunnel --out=/tmp/g4.jsonl
    ... --kinds=smugglers_cove,spire,sunken_temple,vault_library,warren --out=/tmp/g5.jsonl
    ... --sizes=den,hold --skills=steady,expert --setting=lantern_lit --out=/tmp/s1.jsonl   (old_blood, no_quarter)
    cat ../docs/cloud/db/bots_rows.jsonl /tmp/g4.jsonl ... > all.jsonl   (drop mine's 11 rows already there first)
    ... --from=all.jsonl --md=../docs/cloud/db/BOTS.md

## Results

<!-- bots:results -->
Run: mode `full`, 191 runs, delve setting `wayfarer`, 25 kinds, sizes den, hold, delve, deep_delve.

### Per skill

| skill | runs | cleared | deaths | mean min | supplies used | puzzles skipped | bosses slain | untold deaths |
|---|---|---|---|---|---|---|---|---|
| novice | 64 | 8 | 231 | 1.4 | 311 | 9 | 10 of 64 | 0 |
| steady | 64 | 19 | 132 | 3.5 | 496 | 4 | 21 of 64 | 0 |
| expert | 63 | 31 | 37 | 5.5 | 449 | 3 | 35 of 63 | 0 |

### Bands (the CI rules, applied to this run)

- B2 bot_beast_nest_delve_t3_s11_expert: expert died 3 times
- B1 bot_crypt_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_cult_shrine_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_delve_hold_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B2 bot_delve_hold_delve_t3_s11_expert: expert died 2 times
- B1 bot_dragon_roost_den_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_dragon_roost_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B2 bot_dragon_roost_hold_t1_s11_expert: expert died 2 times
- B2 bot_dragon_roost_delve_t3_s11_expert: expert died 3 times
- B1 bot_fey_hollow_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_flooded_depth_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_ice_cavern_den_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B2 bot_ice_cavern_den_t1_s11_expert: expert died 3 times
- B1 bot_ice_cavern_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B2 bot_ice_cavern_hold_t1_s11_expert: expert died 3 times
- B2 bot_ice_cavern_delve_t3_s11_expert: expert died 4 times
- B1 bot_lair_den_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_lair_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B2 bot_lair_delve_t3_s11_expert: expert died 3 times
- B1 bot_lava_depth_hold_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B1 bot_mine_den_t1_s11_steady: steady did not clear a tier-1 sample (gave_up)
- B3 *: experts died 37 times over the sample
- B8 *: 2 runs stuck (nothing to do, not cleared)

### Every run

| kind | size | tier | skill | cleared | min | deaths | back up | supplies used/found | dead ends (longest) | revisits/seen | empty in a row | puzzles solved/forced/skipped | boss reached/slain | loot (chests + kills) | untold hits |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| barrow | den | 1 | novice | no (gave_up) | 0.8 | 4 | 0 | 5/2 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 2 | 0 |
| barrow | den | 1 | steady | yes | 2.1 | 1 | 0 | 6/2 | 0 (0) | 7/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| barrow | den | 1 | expert | yes | 1.5 | 0 | 0 | 5/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| barrow | hold | 1 | novice | no (gave_up) | 1.0 | 4 | 0 | 6/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| barrow | hold | 1 | steady | no (gave_up) | 2.7 | 4 | 0 | 7/2 | 0 (0) | 14/4 | 0 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| barrow | hold | 1 | expert | yes | 3.3 | 0 | 1 | 7/2 | 0 (0) | 9/6 | 0 | 0/0/0 of 0 | yes/yes | 1 + 9 | 0 |
| barrow | delve | 3 | novice | no (gave_up) | 0.7 | 4 | 0 | 8/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| barrow | delve | 3 | steady | no (gave_up) | 2.3 | 3 | 1 | 8/1 | 0 (0) | 6/3 | 0 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| barrow | delve | 3 | expert | no (gave_up) | 7.8 | 0 | 4 | 11/4 | 0 (0) | 20/9 | 0 | 0/0/0 of 0 | yes/no | 2 + 13 | 0 |
| barrow | deep_delve | 5 | novice | no (gave_up) | 0.9 | 4 | 0 | 10/1 | 0 (1) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| barrow | deep_delve | 5 | steady | no (gave_up) | 1.9 | 2 | 2 | 10/1 | 0 (1) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| barrow | deep_delve | 5 | expert | no (gave_up) | 5.6 | 0 | 4 | 10/1 | 0 (1) | 26/7 | 1 | 0/0/0 of 0 | no/no | 0 + 18 | 0 |
| beast_nest | den | 1 | novice | no (gave_up) | 0.9 | 4 | 0 | 4/2 | 0 (0) | 7/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| beast_nest | den | 1 | steady | yes | 2.4 | 3 | 0 | 7/2 | 0 (0) | 9/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| beast_nest | den | 1 | expert | yes | 1.8 | 0 | 0 | 4/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| beast_nest | hold | 1 | novice | no (gave_up) | 0.4 | 4 | 0 | 1/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| beast_nest | hold | 1 | steady | no (gave_up) | 1.3 | 4 | 0 | 7/2 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/no | 1 + 1 | 0 |
| beast_nest | hold | 1 | expert | yes | 2.2 | 0 | 0 | 5/2 | 0 (0) | 2/4 | 0 | 0/0/0 of 0 | yes/yes | 2 + 4 | 0 |
| beast_nest | delve | 3 | novice | no (gave_up) | 1.3 | 4 | 0 | 7/1 | 0 (0) | 6/3 | 0 | 0/0/0 of 0 | no/no | 0 + 7 | 0 |
| beast_nest | delve | 3 | steady | no (gave_up) | 3.8 | 3 | 1 | 9/2 | 0 (0) | 12/5 | 0 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| beast_nest | delve | 3 | expert | no (gave_up) | 6.4 | 3 | 1 | 10/4 | 0 (0) | 12/7 | 0 | 1/0/0 of 1 | yes/no | 0 + 15 | 0 |
| beast_nest | deep_delve | 5 | novice | no (gave_up) | 1.7 | 4 | 0 | 8/1 | 0 (0) | 15/4 | 2 | 0/0/0 of 0 | no/no | 0 + 3 | 0 |
| beast_nest | deep_delve | 5 | steady | no (gave_up) | 4.2 | 2 | 2 | 10/1 | 0 (0) | 20/6 | 2 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| beast_nest | deep_delve | 5 | expert | no (gave_up) | 6.1 | 1 | 3 | 11/2 | 0 (0) | 21/10 | 2 | 0/0/0 of 0 | no/no | 0 + 16 | 0 |
| catacomb | den | 1 | novice | no (gave_up) | 0.6 | 4 | 0 | 5/2 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| catacomb | den | 1 | steady | yes | 2.4 | 2 | 2 | 7/2 | 0 (0) | 6/2 | 0 | 0/0/0 of 0 | yes/yes | 1 + 3 | 0 |
| catacomb | den | 1 | expert | yes | 1.2 | 0 | 0 | 4/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| catacomb | hold | 1 | novice | yes | 1.9 | 0 | 0 | 0/2 | 0 (0) | 8/6 | 0 | 0/0/1 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | hold | 1 | steady | yes | 2.4 | 0 | 0 | 0/2 | 0 (0) | 8/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | hold | 1 | expert | yes | 2.4 | 0 | 0 | 1/2 | 0 (0) | 8/6 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| catacomb | delve | 3 | novice | no (gave_up) | 0.4 | 4 | 0 | 0/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| catacomb | delve | 3 | steady | no (gave_up) | 1.3 | 3 | 1 | 8/1 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| catacomb | delve | 3 | expert | no (gave_up) | 3.4 | 0 | 4 | 8/1 | 0 (0) | 18/7 | 0 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| catacomb | deep_delve | 5 | novice | no (gave_up) | 0.9 | 4 | 0 | 8/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| catacomb | deep_delve | 5 | steady | no (gave_up) | 4.6 | 1 | 3 | 10/1 | 0 (0) | 12/6 | 0 | 0/0/0 of 0 | no/no | 0 + 10 | 0 |
| catacomb | deep_delve | 5 | expert | no (gave_up) | 7.8 | 0 | 5 | 10/1 | 0 (0) | 11/3 | 0 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| cave | den | 1 | novice | no (gave_up) | 0.5 | 4 | 0 | 1/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| cave | den | 1 | steady | no (gave_up) | 0.6 | 4 | 0 | 4/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| cave | den | 1 | expert | yes | 1.7 | 0 | 0 | 3/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| cave | hold | 1 | novice | no (gave_up) | 1.7 | 4 | 0 | 4/2 | 0 (0) | 11/5 | 0 | 0/0/1 of 1 | yes/no | 1 + 4 | 0 |
| cave | hold | 1 | steady | yes | 2.4 | 0 | 0 | 7/2 | 0 (0) | 2/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
| cave | hold | 1 | expert | yes | 2.4 | 0 | 0 | 2/2 | 0 (0) | 4/5 | 0 | 1/0/0 of 1 | yes/yes | 1 + 6 | 0 |
| cave | delve | 3 | novice | yes | 6.4 | 0 | 0 | 3/4 | 0 (0) | 15/21 | 0 | 0/0/1 of 1 | yes/yes | 4 + 41 | 0 |
| cave | delve | 3 | steady | yes | 8.5 | 0 | 0 | 7/4 | 0 (0) | 14/22 | 0 | 1/0/1 of 2 | yes/yes | 5 + 41 | 0 |
| cave | delve | 3 | expert | yes | 9.3 | 0 | 0 | 6/4 | 0 (0) | 18/22 | 0 | 1/0/1 of 2 | yes/yes | 5 + 41 | 0 |
| cave | deep_delve | 5 | novice | no (gave_up) | 2.6 | 4 | 0 | 10/1 | 0 (0) | 19/5 | 0 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| cave | deep_delve | 5 | steady | no (gave_up) | 10.3 | 1 | 3 | 10/1 | 0 (0) | 27/12 | 0 | 1/0/0 of 1 | no/no | 3 + 25 | 0 |
| cave | deep_delve | 5 | expert | no (gave_up) | 22.2 | 0 | 4 | 11/2 | 0 (0) | 117/19 | 1 | 1/0/0 of 1 | no/no | 3 + 45 | 0 |
| crypt | den | 1 | novice | yes | 0.9 | 3 | 0 | 6/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 1 | 0 |
| crypt | den | 1 | steady | yes | 1.4 | 0 | 0 | 7/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 1 | 0 |
| crypt | den | 1 | expert | yes | 1.2 | 0 | 0 | 3/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| crypt | hold | 1 | novice | no (gave_up) | 1.0 | 4 | 0 | 5/2 | 0 (0) | 5/4 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| crypt | hold | 1 | steady | no (gave_up) | 4.5 | 4 | 0 | 7/2 | 0 (0) | 14/5 | 0 | 0/0/0 of 0 | yes/no | 0 + 5 | 0 |
| crypt | hold | 1 | expert | yes | 2.7 | 0 | 0 | 4/2 | 0 (0) | 5/5 | 0 | 0/0/0 of 0 | yes/yes | 0 + 6 | 0 |
| crypt | delve | 3 | novice | no (gave_up) | 0.8 | 4 | 0 | 6/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| crypt | delve | 3 | steady | no (gave_up) | 2.7 | 2 | 2 | 8/1 | 0 (0) | 6/2 | 0 | 0/0/0 of 0 | no/no | 0 + 3 | 0 |
| crypt | delve | 3 | expert | no (gave_up) | 4.5 | 1 | 3 | 8/1 | 0 (0) | 19/7 | 0 | 0/0/0 of 0 | no/no | 1 + 11 | 0 |
| crypt | deep_delve | 5 | novice | no (gave_up) | 0.7 | 4 | 0 | 3/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 3 | 0 |
| crypt | deep_delve | 5 | steady | no (gave_up) | 2.2 | 3 | 1 | 10/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 3 | 0 |
| crypt | deep_delve | 5 | expert | no (gave_up) | 4.1 | 1 | 3 | 10/1 | 0 (0) | 18/5 | 0 | 0/0/0 of 0 | no/no | 0 + 14 | 0 |
| cult_shrine | den | 1 | novice | no (gave_up) | 0.9 | 4 | 0 | 7/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 2 | 0 |
| cult_shrine | den | 1 | steady | yes | 1.9 | 1 | 0 | 7/2 | 0 (0) | 2/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| cult_shrine | den | 1 | expert | yes | 1.7 | 0 | 0 | 4/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| cult_shrine | hold | 1 | novice | no (gave_up) | 0.3 | 4 | 0 | 4/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 1 | 0 |
| cult_shrine | hold | 1 | steady | no (gave_up) | 3.2 | 0 | 4 | 7/2 | 0 (0) | 8/4 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| cult_shrine | hold | 1 | expert | no (gave_up) | 7.4 | 1 | 3 | 7/2 | 0 (0) | 8/4 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| cult_shrine | delve | 3 | novice | no (gave_up) | 1.2 | 4 | 0 | 8/1 | 0 (0) | 7/4 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| cult_shrine | delve | 3 | steady | no (gave_up) | 3.4 | 1 | 3 | 8/1 | 0 (0) | 13/5 | 0 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| cult_shrine | delve | 3 | expert | no (gave_up) | 4.9 | 0 | 4 | 8/1 | 0 (0) | 13/4 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| cult_shrine | deep_delve | 5 | novice | no (gave_up) | 1.0 | 4 | 0 | 7/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| cult_shrine | deep_delve | 5 | steady | no (gave_up) | 7.2 | 1 | 3 | 10/1 | 0 (0) | 30/11 | 1 | 0/0/0 of 0 | no/no | 0 + 22 | 0 |
| cult_shrine | deep_delve | 5 | expert | no (gave_up) | 15.3 | 0 | 4 | 13/4 | 0 (0) | 44/18 | 1 | 0/0/0 of 0 | yes/no | 1 + 32 | 0 |
| delve_hold | den | 1 | novice | yes | 0.5 | 0 | 0 | 1/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| delve_hold | den | 1 | steady | yes | 1.4 | 0 | 0 | 5/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| delve_hold | den | 1 | expert | yes | 1.1 | 0 | 0 | 0/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| delve_hold | hold | 1 | novice | no (gave_up) | 1.3 | 4 | 0 | 7/2 | 0 (0) | 10/4 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| delve_hold | hold | 1 | steady | no (gave_up) | 4.1 | 3 | 1 | 7/2 | 0 (0) | 16/6 | 0 | 1/0/0 of 1 | yes/no | 1 + 7 | 0 |
| delve_hold | hold | 1 | expert | yes | 4.5 | 1 | 1 | 7/2 | 0 (0) | 11/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 8 | 0 |
| delve_hold | delve | 3 | novice | no (gave_up) | 1.2 | 4 | 0 | 3/1 | 0 (0) | 6/3 | 0 | 0/0/0 of 0 | no/no | 0 + 7 | 0 |
| delve_hold | delve | 3 | steady | no (gave_up) | 2.0 | 2 | 2 | 8/1 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| delve_hold | delve | 3 | expert | no (gave_up) | 3.6 | 2 | 2 | 8/1 | 0 (0) | 13/5 | 0 | 0/1/0 of 1 | no/no | 2 + 11 | 0 |
| delve_hold | deep_delve | 5 | novice | no (gave_up) | 4.0 | 4 | 0 | 6/1 | 0 (0) | 28/11 | 1 | 0/1/0 of 1 | no/no | 0 + 11 | 0 |
| delve_hold | deep_delve | 5 | steady | no (gave_up) | 13.8 | 0 | 4 | 13/4 | 0 (1) | 50/21 | 1 | 1/0/1 of 2 | yes/yes | 2 + 30 | 0 |
| delve_hold | deep_delve | 5 | expert | no (stuck) | 19.6 | 0 | 2 | 13/4 | 0 (1) | 76/33 | 2 | 3/0/1 of 4 | yes/yes | 4 + 48 | 0 |
| dragon_roost | den | 1 | novice | no (gave_up) | 0.9 | 4 | 0 | 4/2 | 0 (0) | 7/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| dragon_roost | den | 1 | steady | no (gave_up) | 1.8 | 4 | 0 | 7/2 | 0 (0) | 7/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| dragon_roost | den | 1 | expert | no (gave_up) | 2.0 | 1 | 3 | 7/2 | 0 (0) | 7/3 | 0 | 0/0/0 of 0 | yes/no | 1 + 1 | 0 |
| dragon_roost | hold | 1 | novice | no (gave_up) | 0.5 | 4 | 0 | 0/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| dragon_roost | hold | 1 | steady | no (gave_up) | 1.0 | 4 | 0 | 7/2 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| dragon_roost | hold | 1 | expert | no (gave_up) | 2.0 | 2 | 2 | 7/2 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/no | 1 + 0 | 0 |
| dragon_roost | delve | 3 | novice | no (gave_up) | 0.5 | 4 | 0 | 0/1 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| dragon_roost | delve | 3 | steady | no (gave_up) | 1.0 | 4 | 0 | 8/1 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| dragon_roost | delve | 3 | expert | no (gave_up) | 2.5 | 3 | 1 | 8/1 | 0 (0) | 10/3 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| dragon_roost | deep_delve | 5 | novice | no (gave_up) | 0.3 | 4 | 0 | 6/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| dragon_roost | deep_delve | 5 | steady | no (gave_up) | 0.2 | 4 | 0 | 4/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| dragon_roost | deep_delve | 5 | expert | no (gave_up) | 6.7 | 1 | 3 | 10/1 | 0 (0) | 30/6 | 0 | 1/1/0 of 2 | no/no | 2 + 3 | 0 |
| fey_hollow | den | 1 | novice | no (gave_up) | 0.6 | 4 | 0 | 3/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| fey_hollow | den | 1 | steady | yes | 2.3 | 1 | 0 | 7/2 | 0 (0) | 2/2 | 0 | 0/0/0 of 0 | yes/yes | 1 + 2 | 0 |
| fey_hollow | den | 1 | expert | yes | 1.8 | 0 | 0 | 4/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| fey_hollow | hold | 1 | novice | no (gave_up) | 1.2 | 4 | 0 | 2/2 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 2 | 0 |
| fey_hollow | hold | 1 | steady | no (gave_up) | 2.5 | 4 | 0 | 7/2 | 0 (0) | 8/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 2 | 0 |
| fey_hollow | hold | 1 | expert | yes | 2.9 | 0 | 0 | 5/2 | 0 (0) | 3/5 | 0 | 1/0/0 of 1 | yes/yes | 3 + 5 | 0 |
| fey_hollow | delve | 3 | novice | yes | 7.1 | 2 | 0 | 10/4 | 0 (0) | 15/14 | 0 | 0/0/2 of 2 | yes/yes | 1 + 25 | 0 |
| fey_hollow | delve | 3 | steady | yes | 10.9 | 0 | 2 | 11/4 | 0 (0) | 21/14 | 0 | 2/0/0 of 2 | yes/yes | 2 + 25 | 0 |
| fey_hollow | delve | 3 | expert | yes | 12.6 | 1 | 0 | 11/4 | 0 (0) | 20/15 | 0 | 2/0/0 of 2 | yes/yes | 3 + 26 | 0 |
| fey_hollow | deep_delve | 5 | novice | no (gave_up) | 2.1 | 4 | 0 | 10/1 | 0 (0) | 11/4 | 1 | 0/0/0 of 0 | no/no | 0 + 5 | 0 |
| fey_hollow | deep_delve | 5 | steady | no (gave_up) | 3.5 | 1 | 3 | 10/1 | 0 (0) | 14/5 | 1 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| fey_hollow | deep_delve | 5 | expert | no (gave_up) | 8.3 | 1 | 3 | 10/1 | 0 (0) | 25/11 | 1 | 0/1/0 of 1 | no/no | 0 + 20 | 0 |
| flooded_depth | den | 1 | novice | no (gave_up) | 0.3 | 4 | 0 | 4/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 1 | 0 |
| flooded_depth | den | 1 | steady | yes | 2.1 | 1 | 0 | 7/2 | 0 (0) | 5/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| flooded_depth | den | 1 | expert | yes | 1.8 | 0 | 0 | 2/2 | 0 (0) | 1/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| flooded_depth | hold | 1 | novice | no (gave_up) | 2.0 | 4 | 0 | 7/2 | 0 (0) | 15/4 | 0 | 0/0/0 of 0 | yes/no | 0 + 5 | 0 |
| flooded_depth | hold | 1 | steady | no (gave_up) | 3.7 | 4 | 0 | 7/2 | 0 (0) | 14/5 | 0 | 1/0/0 of 1 | yes/no | 1 + 6 | 0 |
| flooded_depth | hold | 1 | expert | yes | 3.9 | 0 | 1 | 7/2 | 0 (0) | 11/5 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| flooded_depth | delve | 3 | novice | no (gave_up) | 2.0 | 4 | 0 | 7/1 | 0 (1) | 18/5 | 0 | 0/1/0 of 1 | no/no | 0 + 4 | 0 |
| flooded_depth | delve | 3 | steady | no (gave_up) | 4.7 | 1 | 3 | 9/2 | 0 (1) | 13/7 | 0 | 1/0/0 of 1 | no/no | 0 + 7 | 0 |
| flooded_depth | delve | 3 | expert | no (gave_up) | 10.5 | 0 | 4 | 9/2 | 0 (1) | 32/10 | 0 | 1/0/0 of 1 | no/no | 1 + 18 | 0 |
| flooded_depth | deep_delve | 5 | novice | no (gave_up) | 0.5 | 4 | 0 | 9/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| flooded_depth | deep_delve | 5 | steady | no (gave_up) | 0.7 | 3 | 1 | 10/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| flooded_depth | deep_delve | 5 | expert | no (gave_up) | 2.4 | 1 | 3 | 10/1 | 0 (0) | 6/6 | 1 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| haunted_manor | den | 1 | novice | no (gave_up) | 0.4 | 4 | 0 | 5/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| haunted_manor | den | 1 | steady | yes | 1.3 | 1 | 0 | 7/2 | 0 (0) | 1/2 | 0 | 0/0/0 of 0 | no/yes | 0 + 3 | 0 |
| haunted_manor | den | 1 | expert | yes | 1.7 | 0 | 0 | 2/2 | 0 (0) | 3/3 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| haunted_manor | hold | 1 | novice | no (gave_up) | 2.3 | 4 | 0 | 5/2 | 0 (0) | 14/6 | 0 | 0/0/1 of 1 | yes/no | 1 + 5 | 0 |
| haunted_manor | hold | 1 | steady | yes | 3.1 | 0 | 0 | 6/2 | 0 (0) | 5/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| haunted_manor | hold | 1 | expert | yes | 3.0 | 0 | 0 | 2/2 | 0 (0) | 5/6 | 0 | 1/0/0 of 1 | yes/yes | 2 + 7 | 0 |
| haunted_manor | delve | 3 | novice | no (gave_up) | 0.4 | 4 | 0 | 4/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| haunted_manor | delve | 3 | steady | no (gave_up) | 1.1 | 2 | 2 | 8/1 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | no/no | 0 + 3 | 0 |
| haunted_manor | delve | 3 | expert | no (gave_up) | 4.7 | 0 | 4 | 8/1 | 0 (0) | 22/6 | 1 | 1/0/0 of 1 | no/no | 1 + 11 | 0 |
| haunted_manor | deep_delve | 5 | novice | no (gave_up) | 1.6 | 4 | 0 | 5/1 | 0 (1) | 13/4 | 0 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| haunted_manor | deep_delve | 5 | steady | no (gave_up) | 12.8 | 1 | 3 | 13/4 | 0 (1) | 42/23 | 3 | 0/1/0 of 1 | yes/no | 1 + 19 | 0 |
| haunted_manor | deep_delve | 5 | expert | no (gave_up) | 19.8 | 0 | 4 | 13/4 | 0 (1) | 60/33 | 3 | 1/0/0 of 1 | yes/yes | 2 + 32 | 0 |
| ice_cavern | den | 1 | novice | no (gave_up) | 0.3 | 4 | 0 | 3/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | den | 1 | steady | no (gave_up) | 1.3 | 4 | 0 | 7/2 | 0 (0) | 5/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 2 | 0 |
| ice_cavern | den | 1 | expert | no (gave_up) | 1.6 | 3 | 1 | 7/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| ice_cavern | hold | 1 | novice | no (gave_up) | 0.3 | 4 | 0 | 3/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | hold | 1 | steady | no (gave_up) | 3.2 | 3 | 1 | 7/2 | 0 (0) | 8/4 | 0 | 1/0/0 of 1 | no/no | 2 + 4 | 0 |
| ice_cavern | hold | 1 | expert | no (gave_up) | 2.2 | 3 | 1 | 7/2 | 0 (0) | 6/4 | 0 | 0/0/0 of 0 | no/no | 1 + 3 | 0 |
| ice_cavern | delve | 3 | novice | no (gave_up) | 0.2 | 4 | 0 | 2/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | delve | 3 | steady | no (gave_up) | 0.3 | 4 | 0 | 3/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | delve | 3 | expert | no (gave_up) | 0.5 | 4 | 0 | 5/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | deep_delve | 5 | novice | no (gave_up) | 0.3 | 4 | 0 | 2/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 0 | 0 |
| ice_cavern | deep_delve | 5 | steady | no (gave_up) | 2.7 | 3 | 1 | 10/1 | 0 (0) | 4/7 | 2 | 2/0/0 of 2 | no/no | 0 + 5 | 0 |
| ice_cavern | deep_delve | 5 | expert | no (gave_up) | 11.2 | 1 | 3 | 13/4 | 0 (0) | 28/17 | 1 | 2/0/0 of 2 | yes/yes | 0 + 21 | 0 |
| insect_hive | den | 1 | novice | yes | 0.4 | 0 | 0 | 0/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| insect_hive | den | 1 | steady | yes | 0.6 | 0 | 0 | 0/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| insect_hive | den | 1 | expert | yes | 0.6 | 0 | 0 | 0/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| insect_hive | hold | 1 | novice | no (gave_up) | 2.2 | 4 | 0 | 5/2 | 0 (0) | 11/5 | 0 | 0/1/0 of 1 | no/no | 0 + 4 | 0 |
| insect_hive | hold | 1 | steady | yes | 2.7 | 0 | 1 | 7/2 | 0 (0) | 6/7 | 0 | 1/0/0 of 1 | yes/yes | 1 + 7 | 0 |
| insect_hive | hold | 1 | expert | yes | 3.0 | 1 | 0 | 5/2 | 0 (0) | 10/6 | 0 | 1/0/0 of 1 | yes/yes | 0 + 7 | 0 |
| insect_hive | delve | 3 | novice | no (gave_up) | 3.6 | 4 | 0 | 9/2 | 0 (0) | 22/9 | 1 | 0/0/1 of 1 | no/no | 1 + 9 | 0 |
| insect_hive | delve | 3 | steady | no (gave_up) | 6.8 | 1 | 3 | 9/2 | 0 (0) | 25/9 | 1 | 0/0/1 of 1 | no/no | 1 + 13 | 0 |
| insect_hive | delve | 3 | expert | yes | 16.8 | 0 | 3 | 11/4 | 0 (0) | 56/22 | 1 | 3/0/0 of 3 | yes/yes | 4 + 37 | 0 |
| insect_hive | deep_delve | 5 | novice | no (gave_up) | 1.1 | 4 | 0 | 10/1 | 0 (0) | 9/3 | 0 | 0/0/0 of 0 | no/no | 0 + 4 | 0 |
| insect_hive | deep_delve | 5 | steady | no (gave_up) | 2.5 | 2 | 2 | 10/1 | 0 (0) | 9/3 | 0 | 0/0/0 of 0 | no/no | 0 + 7 | 0 |
| insect_hive | deep_delve | 5 | expert | no (gave_up) | 3.0 | 1 | 3 | 10/1 | 0 (0) | 14/3 | 0 | 0/0/0 of 0 | no/no | 0 + 10 | 0 |
| lair | den | 1 | novice | yes | 0.3 | 0 | 0 | 1/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 2 | 0 |
| lair | den | 1 | steady | no (gave_up) | 1.4 | 4 | 0 | 7/2 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 1 | 0 |
| lair | den | 1 | expert | yes | 1.2 | 0 | 0 | 4/2 | 0 (0) | 0/2 | 0 | 0/0/0 of 0 | yes/yes | 0 + 3 | 0 |
| lair | hold | 1 | novice | no (gave_up) | 1.2 | 4 | 0 | 0/2 | 0 (0) | 10/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| lair | hold | 1 | steady | no (gave_up) | 2.3 | 4 | 0 | 7/2 | 0 (0) | 10/3 | 0 | 0/0/0 of 0 | yes/no | 0 + 1 | 0 |
| lair | hold | 1 | expert | yes | 2.7 | 0 | 0 | 3/2 | 0 (0) | 0/4 | 0 | 0/0/0 of 0 | yes/yes | 1 + 4 | 0 |
| lair | delve | 3 | novice | no (gave_up) | 6.3 | 4 | 0 | 5/4 | 0 (0) | 15/6 | 0 | 0/1/0 of 1 | yes/yes | 0 + 6 | 0 |
| lair | delve | 3 | steady | yes | 10.3 | 2 | 1 | 11/4 | 0 (0) | 13/11 | 0 | 0/1/0 of 1 | yes/yes | 1 + 16 | 0 |
| lair | delve | 3 | expert | yes | 11.0 | 3 | 0 | 11/4 | 0 (0) | 16/11 | 0 | 0/1/0 of 1 | yes/yes | 1 + 16 | 0 |
| lair | deep_delve | 5 | novice | no (gave_up) | 1.9 | 4 | 0 | 10/1 | 0 (0) | 12/4 | 0 | 0/0/0 of 0 | no/no | 0 + 10 | 0 |
| lair | deep_delve | 5 | steady | no (gave_up) | 5.4 | 1 | 3 | 10/1 | 0 (0) | 26/8 | 0 | 0/0/1 of 1 | no/no | 2 + 23 | 0 |
| lair | deep_delve | 5 | expert | no (stuck) | 16.7 | 0 | 3 | 13/4 | 0 (0) | 33/19 | 0 | 2/0/1 of 3 | no/no | 6 + 52 | 0 |
| lava_depth | den | 1 | novice | yes | 1.3 | 2 | 0 | 3/2 | 0 (0) | 9/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lava_depth | den | 1 | steady | yes | 1.6 | 0 | 0 | 6/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lava_depth | den | 1 | expert | yes | 1.5 | 0 | 0 | 3/2 | 0 (0) | 0/3 | 0 | 0/0/0 of 0 | yes/yes | 0 + 4 | 0 |
| lava_depth | hold | 1 | novice | no (gave_up) | 1.3 | 4 | 0 | 2/2 | 0 (0) | 7/4 | 0 | 0/0/1 of 1 | no/no | 1 + 3 | 0 |
| lava_depth | hold | 1 | steady | no (gave_up) | 2.2 | 4 | 0 | 7/2 | 0 (0) | 14/4 | 0 | 0/0/0 of 0 | yes/no | 0 + 4 | 0 |
| lava_depth | hold | 1 | expert | yes | 3.1 | 0 | 1 | 7/2 | 0 (0) | 6/5 | 0 | 0/0/0 of 0 | yes/yes | 1 + 7 | 0 |
| lava_depth | delve | 3 | novice | no (gave_up) | 1.1 | 4 | 0 | 3/1 | 0 (0) | 4/3 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| lava_depth | delve | 3 | steady | no (gave_up) | 3.5 | 3 | 1 | 8/1 | 0 (0) | 13/6 | 0 | 0/0/0 of 0 | no/no | 0 + 6 | 0 |
| lava_depth | delve | 3 | expert | no (gave_up) | 9.3 | 1 | 3 | 11/4 | 0 (0) | 19/9 | 0 | 2/0/0 of 2 | yes/no | 2 + 12 | 0 |
| lava_depth | deep_delve | 5 | novice | no (gave_up) | 1.7 | 4 | 0 | 10/1 | 0 (0) | 8/3 | 0 | 0/0/1 of 1 | no/no | 0 + 1 | 0 |
| lava_depth | deep_delve | 5 | steady | no (gave_up) | 2.0 | 2 | 2 | 10/1 | 0 (0) | 8/2 | 0 | 0/0/0 of 0 | no/no | 0 + 2 | 0 |
| lava_depth | deep_delve | 5 | expert | no (gave_up) | 8.0 | 0 | 4 | 10/1 | 0 (0) | 24/13 | 1 | 2/0/0 of 2 | no/no | 2 + 13 | 0 |
| mine | den | 1 | novice | no (gave_up) | 0.6 | 4 | 0 | 2/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| mine | den | 1 | steady | no (gave_up) | 1.2 | 4 | 0 | 7/2 | 0 (0) | 4/2 | 0 | 0/0/0 of 0 | yes/no | 0 + 0 | 0 |
| mine | den | 1 | expert | yes | 1.9 | 0 | 1 | 7/2 | 0 (0) | 2/2 | 0 | 0/0/0 of 0 | yes/yes | 1 + 2 | 0 |
| mine | hold | 1 | novice | no (gave_up) | 2.0 | 4 | 0 | 3/2 | 0 (0) | 14/5 | 0 | 0/0/0 of 0 | yes/no | 0 + 4 | 0 |
| mine | hold | 1 | steady | yes | 4.6 | 2 | 0 | 7/2 | 0 (0) | 16/6 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| mine | hold | 1 | expert | yes | 4.0 | 0 | 0 | 3/2 | 0 (0) | 7/6 | 0 | 0/0/0 of 0 | yes/yes | 1 + 6 | 0 |
| mine | delve | 3 | novice | no (gave_up) | 0.6 | 4 | 0 | 6/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 1 | 0 |
| mine | delve | 3 | steady | no (gave_up) | 0.9 | 4 | 0 | 8/1 | 0 (0) | 4/1 | 0 | 0/0/0 of 0 | no/no | 0 + 1 | 0 |
| mine | delve | 3 | expert | no (gave_up) | 9.0 | 0 | 4 | 11/4 | 0 (0) | 23/9 | 0 | 2/0/0 of 2 | yes/no | 2 + 14 | 0 |
| mine | deep_delve | 5 | novice | no (gave_up) | 1.6 | 4 | 0 | 8/1 | 0 (1) | 13/6 | 0 | 0/0/0 of 0 | no/no | 0 + 9 | 0 |
| mine | deep_delve | 5 | steady | no (gave_up) | 13.9 | 0 | 4 | 13/4 | 1 (1) | 48/24 | 1 | 1/0/0 of 1 | yes/no | 0 + 28 | 0 |

### Faults found by the bots

- **unfair** barrow hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** barrow delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** barrow deep_delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** beast_nest hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** beast_nest delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** beast_nest deep_delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** catacomb delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** catacomb deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** cave den (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** cave deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** crypt hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** crypt delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** crypt deep_delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** cult_shrine hold (steady): steady could not clear it (gave_up, 0 deaths)
- **unfair** cult_shrine delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** cult_shrine deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** delve_hold hold (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** delve_hold delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** delve_hold deep_delve (steady): steady could not clear it (gave_up, 0 deaths)
- **unfair** delve_hold deep_delve (expert): nothing left to do and not cleared (a pack or the boss out of reach)
- **unfair** dragon_roost den (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** dragon_roost hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** dragon_roost delve (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** dragon_roost deep_delve (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** fey_hollow hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** fey_hollow deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** flooded_depth hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** flooded_depth delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** flooded_depth deep_delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** haunted_manor delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** haunted_manor deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** ice_cavern den (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** ice_cavern hold (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** ice_cavern delve (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** ice_cavern deep_delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** insect_hive delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** insect_hive deep_delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** lair den (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** lair hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** lair deep_delve (steady): steady could not clear it (gave_up, 1 deaths)
- **unfair** lair deep_delve (expert): nothing left to do and not cleared (a pack or the boss out of reach)
- **unfair** lava_depth hold (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** lava_depth delve (steady): steady could not clear it (gave_up, 3 deaths)
- **unfair** lava_depth deep_delve (steady): steady could not clear it (gave_up, 2 deaths)
- **unfair** mine den (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** mine delve (steady): steady could not clear it (gave_up, 4 deaths)
- **unfair** mine deep_delve (steady): steady could not clear it (gave_up, 0 deaths)
<!-- /bots:results -->

## Faults the bots found, and what was done

**Fixed here.**

1. *A guard's fall counted as the boss's* (unfair; `ValleySiteDungeons._on_site_hit`). A kill was put to the first pack
   of its species in plan order: in a site whose boss and guards are one species, the first guard down marked "boss
   slain" (and "cleared" could come before the boss fell). The bosses part fixed the same thing on its own branch
   (bodies keyed by pack); after the merge theirs stands and BT7 keeps it from coming back.
2. *Dwellers stronger than the place* (unfair; DB tier rules). Tier-3 and tier-4 bodies stood guard in tier-1 sites
   (barrow lords: draugr, barrow wights, kurgan guardians in a seven-room barrow); a steady bot fell four times in two
   minutes. Now `site_rules.json` `tier_rules.species_tier` (guard and lair at most one tier over the site, a boss at
   most two; the species' own tier, else its archetype's) and `SiteDungeonPlanner.species_within` in `_occupants`.
   A faction whose every choice is stronger keeps its weakest; a list nothing is cut from plans as before.
3. *The bots themselves* (found on the way, so the numbers mean something): fights that never ended against a foe
   behind a shut door, a flood from the level's entry when a lift had set him down past a shut door, a lift taken
   before the stair, and runs that could not be replayed (the hero's armour wore across runs in the shared ledger).

**Listed for their owner** (numbers in the results above):

- *Bosses in dens and tier-1 holds* (kinds / bosses parts; data `tier_rules.species_tier.boss_over`). A den is "one or
  two chambers, a few minutes", but at tier 1 it holds a boss of up to tier 3 (a barrow wight, a cave troll, a
  werewolf, a hag, a cave bear) with its escort; the journey's hero (a dagger, starting armour) loses it as a steady
  player in several kinds while the expert, who brings a mace and parries, clears it. `boss_over: 1` at tier 1 would
  keep the first boss a player meets within reach; the bosses part should say which bosses it wants seen first.
- *The weakness has to be known* (bosses / difficulty parts). Against the restless dead (skeletons: crush 1.8, pierce
  0.4) the starting dagger does a quarter of a mace's harm; the expert who brings the mace clears, the steady one
  who does not, falls. The mouth's signs and the town's talk should name the weakness, not only the danger.
- *Every room holds a pack* (planner `_occupants`): a seven-room hold fields six or seven packs (guards on halls,
  keys, levers, rewards, half the spine, a third of the rest wandering). Nothing is dull (no dead end longer than one
  empty room, never more than two empty rooms in a row), but there is no breath between fights at tier 1.
- *Shortcuts ride before they are earned* (site dungeon play: `ValleySiteDungeons.nearest_use` / `link_target`). A
  shortcut lift between the deepest level and the first can be taken down from the first level at once, before its
  mechanism is worked from below: the first bot went straight to the boss. Links of the mission's shortcut should
  wait for `shortcut_opened`.
- *Delves and deep delves are beyond a fresh hero* (difficulty / progression): even fit for the tier (Vigor 65 / 80,
  more draughts), steady bots rarely clear tier 3 and never tier 5; where they do, a delve took 6 to 12 minutes
  against the band's 30 to 90 (the size band's minutes overstate a delve that is fought straight through).
- *Liches that cannot be fought in melee*: in spire and sunken temple delves the lich boss stood after every other
  pack fell and no blow passed either way; the bots let it be (stuck). Either it needs a way to reach it (bosses part)
  or its arena needs a melee way in.
